class_name PuffSaveStore
extends RefCounted

const SAVE_PATH := "user://puffport_save.json"
const SCHEMA_VERSION := 1

var data: Dictionary = {}


func _init() -> void:
	data = _defaults()
	load_from_disk()


func _defaults() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"best_score": 0,
		"best_time": 0.0,
		"runs": 0,
		"successes": 0,
		"music": 0.62,
		"sfx": 0.78,
		"last_loadout": PuffData.default_loadout(),
		"tutorial_seen": false,
		"sound_enabled": true
	}


func load_from_disk() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		_backup_corrupt()
		return
	var incoming: Dictionary = parsed
	if int(incoming.get("schema_version", 0)) != SCHEMA_VERSION:
		return
	for key in data.keys():
		if incoming.has(key):
			data[key] = incoming[key]
	_validate()


func _validate() -> void:
	data["best_score"] = maxi(0, int(data.get("best_score", 0)))
	data["best_time"] = maxf(0.0, float(data.get("best_time", 0.0)))
	data["runs"] = maxi(0, int(data.get("runs", 0)))
	data["successes"] = maxi(0, int(data.get("successes", 0)))
	data["music"] = clampf(float(data.get("music", 0.62)), 0.0, 1.0)
	data["sfx"] = clampf(float(data.get("sfx", 0.78)), 0.0, 1.0)
	data["tutorial_seen"] = bool(data.get("tutorial_seen", false))
	data["sound_enabled"] = bool(data.get("sound_enabled", true))
	var loadout: Variant = data.get("last_loadout", {})
	if typeof(loadout) != TYPE_DICTIONARY:
		data["last_loadout"] = PuffData.default_loadout()


func save_to_disk() -> bool:
	var temp := SAVE_PATH + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_warning("无法写入存档: %s" % temp)
		return false
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(SAVE_PATH))
	if err != OK:
		push_warning("存档替换失败: %s" % err)
		return false
	return true


func _backup_corrupt() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var bad_path := SAVE_PATH + ".bad"
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_PATH), ProjectSettings.globalize_path(bad_path))


func record_result(result: Dictionary, loadout: Dictionary) -> void:
	data["runs"] = int(data.get("runs", 0)) + 1
	data["last_loadout"] = loadout
	if bool(result.get("success", false)):
		data["successes"] = int(data.get("successes", 0)) + 1
		if int(result.get("score", 0)) > int(data.get("best_score", 0)):
			data["best_score"] = int(result.get("score", 0))
			data["best_time"] = float(result.get("time_left", 0.0))
	data["tutorial_seen"] = true
	save_to_disk()


func set_audio(music: float, sfx: float) -> void:
	data["music"] = clampf(music, 0.0, 1.0)
	data["sfx"] = clampf(sfx, 0.0, 1.0)
	save_to_disk()
