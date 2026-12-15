class_name PuffSaveStore
extends RefCounted

const SAVE_PATH := "user://puffport_save.json"
const SCHEMA_VERSION := 3

var data: Dictionary = {}
var save_path := SAVE_PATH
var _readonly := false


func _init(path_override: String = "") -> void:
	# 默认路径不变；显式路径仅供 headless fixture 隔离，避免测试污染玩家存档。
	if not path_override.is_empty():
		save_path = path_override
	data = _defaults()
	load_from_disk()


func is_readonly() -> bool:
	return _readonly


func _defaults() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"best_score": 0,
		"best_time": 0.0,
		"best_elapsed": 0.0,
		"runs": 0,
		"successes": 0,
		"music": 0.62,
		"sfx": 0.78,
		"last_loadout": PuffData.default_loadout(),
		"tutorial_seen": false,
		"level_id": "level_01",
		"badges": {},
		"sound_enabled": true,
		"reduced_motion": false,
		"large_text": false,
		"collection": {}
	}


func load_from_disk() -> void:
	data = _defaults()
	_readonly = false
	# 主档缺失或损坏时都尝试 .bak；备份是恢复路径，不是装饰。
	for path in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			continue
		var json := JSON.new()
		var parse_err := json.parse(file.get_as_text())
		if parse_err != OK or typeof(json.data) != TYPE_DICTIONARY:
			_backup_corrupt(path)
			continue
		var incoming: Dictionary = json.data
		if not _valid_types(incoming):
			_backup_corrupt(path)
			continue
		var schema := int(incoming.get("schema_version", 0))
		if schema > SCHEMA_VERSION:
			_copy_unsupported(path)
			_readonly = true
			return
		if schema < SCHEMA_VERSION:
			incoming = _migrate(incoming, schema)
		for key in data.keys():
			if incoming.has(key):
				data[key] = incoming[key]
		_validate()
		return


func _migrate(incoming: Dictionary, schema: int) -> Dictionary:
	# v1/v2 与无版本档共用同一套稳定字段；显式升到当前 schema，缺省项由 defaults 补齐。
	var migrated := incoming.duplicate(true)
	migrated["schema_version"] = SCHEMA_VERSION
	if schema <= 1 and not migrated.has("collection"):
		migrated["collection"] = {}
	return migrated


func _valid_types(incoming: Dictionary) -> bool:
	# JSON 数字一律解析为 float，不能按 TYPE_INT 严格判定；统一接受数值，由 _validate 截断。
	for key in ["best_score", "runs", "successes", "schema_version", "best_time", "best_elapsed", "music", "sfx"]:
		if incoming.has(key) and typeof(incoming[key]) not in [TYPE_INT, TYPE_FLOAT]:
			return false
	for key in ["tutorial_seen", "sound_enabled", "reduced_motion", "large_text"]:
		if incoming.has(key) and typeof(incoming[key]) != TYPE_BOOL:
			return false
	if incoming.has("collection"):
		if typeof(incoming["collection"]) != TYPE_DICTIONARY:
			return false
		for value in (incoming["collection"] as Dictionary).values():
			if typeof(value) not in [TYPE_INT, TYPE_FLOAT]:
				return false
	if incoming.has("last_loadout") and typeof(incoming["last_loadout"]) != TYPE_DICTIONARY:
		return false
	if incoming.has("badges") and typeof(incoming["badges"]) != TYPE_DICTIONARY:
		return false
	return true


func _validate() -> void:
	data["best_score"] = maxi(0, int(data.get("best_score", 0)))
	data["best_time"] = maxf(0.0, float(data.get("best_time", 0.0)))
	data["best_elapsed"] = maxf(0.0, float(data.get("best_elapsed", 0.0)))
	data["runs"] = maxi(0, int(data.get("runs", 0)))
	data["successes"] = maxi(0, int(data.get("successes", 0)))
	data["music"] = clampf(float(data.get("music", 0.62)), 0.0, 1.0)
	data["sfx"] = clampf(float(data.get("sfx", 0.78)), 0.0, 1.0)
	data["tutorial_seen"] = bool(data.get("tutorial_seen", false))
	data["sound_enabled"] = bool(data.get("sound_enabled", true))
	data["reduced_motion"] = bool(data.get("reduced_motion", false))
	data["large_text"] = bool(data.get("large_text", false))
	data["schema_version"] = SCHEMA_VERSION
	data["level_id"] = "level_02" if str(data.get("level_id", "level_01")) == "level_02" else "level_01"
	var raw_collection: Variant = data.get("collection", {})
	var clean_collection := {}
	if typeof(raw_collection) == TYPE_DICTIONARY:
		for key in (raw_collection as Dictionary).keys():
			var item_id := str(key)
			if PuffData.items().has(item_id):
				clean_collection[item_id] = maxi(0, int((raw_collection as Dictionary)[key]))
	data["collection"] = clean_collection
	var raw_badges: Variant = data.get("badges", {})
	var clean_badges := {}
	if typeof(raw_badges) == TYPE_DICTIONARY:
		for key in (raw_badges as Dictionary).keys():
			clean_badges[str(key)] = maxi(0, int((raw_badges as Dictionary)[key]))
	data["badges"] = clean_badges
	var loadout: Variant = data.get("last_loadout", {})
	if typeof(loadout) != TYPE_DICTIONARY:
		data["last_loadout"] = PuffData.default_loadout()


func save_to_disk() -> bool:
	if _readonly:
		push_warning("存档来自未来版本，已拒绝覆盖: %s" % save_path)
		return false
	_validate()
	var temp := save_path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_warning("无法写入存档: %s" % temp)
		return false
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	var save_abs := ProjectSettings.globalize_path(save_path)
	var temp_abs := ProjectSettings.globalize_path(temp)
	var backup_abs := ProjectSettings.globalize_path(save_path + ".bak")
	if FileAccess.file_exists(save_path):
		if FileAccess.file_exists(save_path + ".bak"):
			var remove_backup_err := DirAccess.remove_absolute(backup_abs)
			if remove_backup_err != OK and FileAccess.file_exists(save_path + ".bak"):
				push_warning("旧存档备份删除失败: %s" % remove_backup_err)
				DirAccess.remove_absolute(temp_abs)
				return false
		var copy_err := DirAccess.copy_absolute(save_abs, backup_abs)
		if copy_err != OK:
			push_warning("存档备份失败: %s" % copy_err)
			DirAccess.remove_absolute(temp_abs)
			return false
	# 优先尝试同目录原子替换；目标已存在且平台不支持覆盖时，才在备份保护下删除后重试。
	var err := DirAccess.rename_absolute(temp_abs, save_abs)
	if err != OK and FileAccess.file_exists(save_path):
		var remove_err := DirAccess.remove_absolute(save_abs)
		if remove_err == OK or not FileAccess.file_exists(save_path):
			err = DirAccess.rename_absolute(temp_abs, save_abs)
	if err != OK:
		push_warning("存档替换失败: %s" % err)
		if FileAccess.file_exists(save_path + ".bak"):
			var restore_err := DirAccess.copy_absolute(backup_abs, save_abs)
			if restore_err != OK:
				push_warning("存档恢复失败: %s" % restore_err)
		DirAccess.remove_absolute(temp_abs)
		return false
	# 保留最近一份成功旧档，供下次启动损坏回读。
	return true


func _copy_unsupported(source_path: String) -> void:
	var unsupported_path := source_path + ".unsupported"
	var unsupported_abs := ProjectSettings.globalize_path(unsupported_path)
	if FileAccess.file_exists(unsupported_path):
		DirAccess.remove_absolute(unsupported_abs)
	var err := DirAccess.copy_absolute(ProjectSettings.globalize_path(source_path), unsupported_abs)
	if err != OK:
		push_warning("未来版本存档备份失败: %s" % err)


func _backup_corrupt(source_path: String) -> void:
	var bad_path := source_path + ".bad"
	var bad_abs := ProjectSettings.globalize_path(bad_path)
	if FileAccess.file_exists(bad_path):
		DirAccess.remove_absolute(bad_abs)
	DirAccess.copy_absolute(ProjectSettings.globalize_path(source_path), bad_abs)


func record_result(result: Dictionary, loadout: Dictionary) -> Dictionary:
	if _readonly:
		return {"new": 0, "found": 0, "total": PuffData.items().size()}
	data["runs"] = int(data.get("runs", 0)) + 1
	data["last_loadout"] = loadout
	if bool(result.get("success", false)):
		data["successes"] = int(data.get("successes", 0)) + 1
		data["best_score"] = maxi(int(data.get("best_score", 0)), int(result.get("score", 0)))
		# best_elapsed 是最短成功耗时，与 best_score 完全独立；best_time 保留旧档兼容语义。
		var candidate_time := float(result.get("elapsed", -1.0))
		if candidate_time < 0.0:
			candidate_time = float(PuffData.tuning().get("run_time", 240.0)) - float(result.get("time_left", 0.0))
		var previous_time := float(data.get("best_elapsed", 0.0))
		if candidate_time >= 0.0 and (previous_time <= 0.0 or candidate_time < previous_time):
			data["best_elapsed"] = candidate_time
		data["tutorial_seen"] = true
	var collection: Dictionary = data.get("collection", {})
	var new_finds := 0
	var returned: Array = result.get("kept", [])
	if returned.is_empty() and bool(result.get("success", false)):
		returned = result.get("items", [])
	for entry in returned:
		var item_id := str(entry.get("id", ""))
		if not PuffData.items().has(item_id):
			continue
		if int(collection.get(item_id, 0)) <= 0:
			new_finds += 1
		collection[item_id] = int(collection.get(item_id, 0)) + 1
	data["collection"] = collection
	if bool(result.get("success", false)):
		# 长线徽章只记次数，不做数值成长。
		var badges: Dictionary = data.get("badges", {})
		if returned.size() >= 8:
			badges["full_haul"] = int(badges.get("full_haul", 0)) + 1
		if int(result.get("damage_taken", 0)) == 0:
			badges["steady"] = int(badges.get("steady", 0)) + 1
		var pursuit_elapsed := float(result.get("pursuit_elapsed", -1.0))
		if pursuit_elapsed >= 0.0 and pursuit_elapsed <= 20.0:
			badges["fast_return"] = int(badges.get("fast_return", 0)) + 1
		data["badges"] = badges
	save_to_disk()
	var found := 0
	for item_id in collection.keys():
		if int(collection[item_id]) > 0:
			found += 1
	return {"new": new_finds, "found": found, "total": PuffData.items().size()}


func set_audio(music: float, sfx: float) -> void:
	data["music"] = clampf(music, 0.0, 1.0)
	data["sfx"] = clampf(sfx, 0.0, 1.0)
	save_to_disk()


func set_accessibility(reduced_motion: bool, large_text: bool) -> void:
	data["reduced_motion"] = reduced_motion
	data["large_text"] = large_text
	save_to_disk()
