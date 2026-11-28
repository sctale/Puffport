extends SceneTree

# 存档迁移、备份回读、未来版本保护与最佳成绩独立维护。
# 验收 token：SAVE_MIGRATE_OK checks=N

var checks := 0
var failures: Array[String] = []
var fixture_paths: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_migrations()
	_test_backup_recovery()
	_test_invalid_types()
	_test_future_version_readonly()
	_test_best_elapsed_and_tutorial()
	_test_badges()
	for path in fixture_paths:
		for suffix in ["", ".bak", ".unsupported", ".bad", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	if failures.is_empty():
		print("SAVE_MIGRATE_OK checks=%d" % checks)
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		print("SAVE_MIGRATE_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)


func _fixture(tag: String) -> String:
	var path := "user://puffport_spec0015_%s.json" % tag
	if not fixture_paths.has(path):
		fixture_paths.append(path)
	return path


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("无法写存档 fixture: %s" % path)
		return
	file.store_string(text)
	file.close()


func _write_json(path: String, data: Dictionary) -> void:
	_write(path, JSON.stringify(data, "  "))


func _read(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	return "" if file == null else file.get_as_text()


func _test_migrations() -> void:
	var fixtures := [
		{"schema_version": 1, "best_score": 147, "best_time": 12.5, "runs": 8, "successes": 5, "collection": {"gear_flower": 3}},
		{"schema_version": 2, "best_score": 210, "best_time": 9.75, "runs": 9, "successes": 6, "collection": {"radio": 1}},
		{"best_score": 88, "best_time": 21.0, "runs": 3, "successes": 1, "collection": {"glass_shard": 2}}
	]
	for index in fixtures.size():
		var tag := "migrate_%d" % index
		var path := _fixture(tag)
		var source: Dictionary = fixtures[index]
		source["last_loadout"] = PuffData.default_loadout()
		_write_json(path, source)
		var store := PuffSaveStore.new(path)
		_check(int(store.data.get("schema_version", 0)) == PuffSaveStore.SCHEMA_VERSION, "%s 未迁移到当前 schema" % tag)
		_check(int(store.data.get("best_score", 0)) == int(source["best_score"]), "%s 迁移丢失 best_score" % tag)
		_check(is_equal_approx(float(store.data.get("best_time", 0.0)), float(source["best_time"])), "%s 迁移丢失 best_time" % tag)
		_check(is_equal_approx(float(store.data.get("best_elapsed", -1.0)), 0.0), "%s 旧档 best_elapsed 默认值错误" % tag)
		_check(store.data.get("collection", {}) == source["collection"], "%s 迁移丢失 collection" % tag)
		_check((store.data.get("last_loadout", {}) as Dictionary).get("tool", "") == str(source["last_loadout"]["tool"]), "%s 迁移丢失 last_loadout" % tag)


func _test_backup_recovery() -> void:
	var path := _fixture("backup")
	_write(path, "{损坏的 JSON")
	_write_json(path + ".bak", {
		"schema_version": 2, "best_score": 166, "best_time": 15.0,
		"runs": 7, "successes": 4, "collection": {"spring_ball": 4}
	})
	var store := PuffSaveStore.new(path)
	_check(int(store.data.get("best_score", 0)) == 166, "主存档损坏后没有从 .bak 回读")
	_check((store.data.get("collection", {}) as Dictionary).get("spring_ball", 0) == 4, ".bak 回读丢失 collection")
	_check(FileAccess.file_exists(path + ".bad"), "主存档损坏后没有保留 .bad 证据")


func _test_invalid_types() -> void:
	var path := _fixture("invalid_types")
	_write_json(path, {"schema_version": 3, "best_score": "bad", "runs": 4, "successes": 2, "collection": {}})
	_write_json(path + ".bak", {"schema_version": 3, "best_score": 123, "runs": 3, "successes": 2, "collection": {}})
	var store := PuffSaveStore.new(path)
	_check(int(store.data.get("best_score", 0)) == 123, "字段类型错误的主档没有回退 .bak")
	_check(FileAccess.file_exists(path + ".bad"), "字段类型错误的主档没有保留 .bad")


func _test_future_version_readonly() -> void:
	var path := _fixture("future")
	var future := {
		"schema_version": PuffSaveStore.SCHEMA_VERSION + 1, "best_score": 999,
		"best_time": 1.0, "runs": 50, "successes": 40, "collection": {"radio": 9}
	}
	var original := JSON.stringify(future, "  ")
	_write_json(path, future)
	var store := PuffSaveStore.new(path)
	_check(store.is_readonly(), "未来版本存档没有进入 readonly")
	_check(FileAccess.file_exists(path + ".unsupported"), "未来版本存档没有复制 .unsupported")
	_check(_read(path + ".unsupported") == original, ".unsupported 内容与未来版本原档不一致")
	_check(not store.save_to_disk(), "readonly 未来版本存档仍允许写盘")
	store.record_result({"success": true, "score": 1000, "elapsed": 2.0, "kept": []}, PuffData.default_loadout())
	_check(_read(path) == original, "未来版本原档被结算或设置覆盖")


func _test_best_elapsed_and_tutorial() -> void:
	var path := _fixture("records")
	var store := PuffSaveStore.new(path)
	store.record_result({"success": false, "score": 99, "elapsed": 5.0, "kept": []}, PuffData.default_loadout())
	_check(not bool(store.data.get("tutorial_seen", true)), "失败局不应首次置位 tutorial_seen")
	_check(is_equal_approx(float(store.data.get("best_elapsed", -1.0)), 0.0), "失败局写入了 best_elapsed")
	store.record_result({"success": true, "score": 100, "elapsed": 30.0, "kept": [{"id": "glass_shard"}]}, PuffData.default_loadout())
	_check(bool(store.data.get("tutorial_seen", false)), "成功局没有置位 tutorial_seen")
	_check(is_equal_approx(float(store.data.get("best_elapsed", 0.0)), 30.0), "首个成功局没有记录 best_elapsed")
	store.record_result({"success": true, "score": 90, "elapsed": 20.0, "kept": []}, PuffData.default_loadout())
	_check(int(store.data.get("best_score", 0)) == 100, "低分成功局覆盖了 best_score")
	_check(is_equal_approx(float(store.data.get("best_elapsed", 0.0)), 20.0), "更低耗时没有独立更新 best_elapsed")
	store.record_result({"success": true, "score": 150, "elapsed": 40.0, "kept": []}, PuffData.default_loadout())
	_check(int(store.data.get("best_score", 0)) == 150, "更高分成功局没有更新 best_score")
	_check(is_equal_approx(float(store.data.get("best_elapsed", 0.0)), 20.0), "best_elapsed 仍被绑定到 best_score")
	_check(FileAccess.file_exists(path + ".bak"), "成功写盘后没有保留上一份 .bak")
	var reloaded := PuffSaveStore.new(path)
	_check(int(reloaded.data.get("best_score", 0)) == 150, "重新加载丢失 best_score")
	_check(is_equal_approx(float(reloaded.data.get("best_elapsed", 0.0)), 20.0), "重新加载丢失独立 best_elapsed")
	_check((reloaded.data.get("collection", {}) as Dictionary).get("glass_shard", 0) == 1, "重新加载丢失 collection")


func _test_badges() -> void:
	var path := _fixture("badges")
	var store := PuffSaveStore.new(path)
	var kept: Array[Dictionary] = []
	for i in 8:
		kept.append({"id": "glass_shard", "value": 12})
	store.record_result({"success": true, "score": 160, "elapsed": 12.0, "damage_taken": 0, "pursuit_elapsed": 15.0, "kept": kept}, PuffData.default_loadout())
	var badges: Dictionary = store.data.get("badges", {})
	_check(int(badges.get("full_haul", 0)) == 1, "带回 8 件没有记录满载徽章")
	_check(int(badges.get("steady", 0)) == 1, "无伤返航没有记录徽章")
	_check(int(badges.get("fast_return", 0)) == 1, "20 秒内返航没有记录徽章")
	var reloaded := PuffSaveStore.new(path)
	_check(int((reloaded.data.get("badges", {}) as Dictionary).get("steady", 0)) == 1, "重新加载丢失徽章")
	reloaded.record_result({"success": true, "score": 120, "elapsed": 30.0, "damage_taken": 3, "pursuit_elapsed": 24.0, "kept": [{"id": "glass_shard", "value": 12}]}, PuffData.default_loadout())
	var badges2: Dictionary = reloaded.data.get("badges", {})
	_check(int(badges2.get("steady", 0)) == 1 and int(badges2.get("fast_return", 0)) == 1, "普通返航误加徽章")
