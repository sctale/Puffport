extends SceneTree

# 门槛/伙伴/工具/满包核心行为。
# 验收 token：SYSTEMS_OK checks=N

var checks := 0
var errors: Array[String] = []


func _init() -> void:
	_test_gate_success()
	_test_gate_blocked()
	_test_partner_net()
	_test_tools()
	_test_pending_pickup()
	_test_pursuit()
	if errors.is_empty():
		print("SYSTEMS_OK checks=%d" % checks)
		quit(0)
	else:
		for error in errors:
			push_error(error)
		print("SYSTEMS_FAIL checks=%d failures=%d" % [checks, errors.size()])
		quit(1)


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		errors.append(message)


func _disable_enemies(sim: PuffRunSim) -> void:
	for enemy in sim.enemies:
		enemy["alive"] = false
		enemy["health"] = 0.0


func _put_player_at_gate(sim: PuffRunSim) -> void:
	var gate: Dictionary = sim.level_data.get("return_gate", {})
	sim.player["x"] = float(gate.get("x", 6.0))
	sim.player["y"] = float(gate.get("y", 10.0))
	sim.player["vx"] = 0.0
	sim.player["vy"] = 0.0
	sim.player["last_safe"] = Vector2(float(sim.player["x"]), float(sim.player["y"]))
	sim.player["on_ground"] = true


func _test_gate_success() -> void:
	var sim := PuffRunSim.new(9401, PuffData.default_loadout())
	_disable_enemies(sim)
	sim.inventory.add_item(PuffData.items()["core"], "core_gate")
	_put_player_at_gate(sim)
	for i in 170:
		sim.tick()
	_check(sim.state == "success", "有核心在返航门驻留后未成功")
	_check(sim.result.get("score", 0) >= 60, "返航结算分数未计入能量核心")
	_check(bool(sim.result.get("success", false)), "返航 result.success 应为 true")


func _test_gate_blocked() -> void:
	var sim := PuffRunSim.new(9402, PuffData.default_loadout())
	_disable_enemies(sim)
	_put_player_at_gate(sim)
	for i in 170:
		sim.tick()
	_check(sim.state == "playing", "无核心时返航门不应完成")
	_check(sim.gate_hold == 0.0, "无核心时返航进度不应累积")


func _test_partner_net() -> void:
	var sim := PuffRunSim.new(9403, PuffData.default_loadout())
	_disable_enemies(sim)
	for enemy in sim.enemies:
		if str(enemy["id"]) == "e01":
			enemy["alive"] = true
			enemy["health"] = enemy["max_health"]
			enemy["x"] = float(sim.player["x"]) + 1.4
			enemy["y"] = float(sim.player["y"])
			enemy["patrol_center"] = enemy["x"]
			enemy["patrol_center_y"] = enemy["y"]
			enemy["patrol_range"] = 0.0
	sim.partner_net_timer = 0.0
	sim.tick()
	var stunned := false
	for enemy in sim.enemies:
		if str(enemy["id"]) == "e01" and float(enemy["stun"]) > 0.0:
			stunned = true
	_check(stunned, "豆豆没有自动放出泡泡网")


func _test_tools() -> void:
	# 声波破盾
	var sonic_loadout := PuffData.default_loadout()
	sonic_loadout["tool"] = "sonic"
	var sonic := PuffRunSim.new(9404, sonic_loadout, "range", true)
	var shield: Dictionary = {}
	for enemy in sonic.enemies:
		if str(enemy["type"]) == "shield":
			shield = enemy
	sonic.player["x"] = float(shield["x"]) - 2.4
	sonic.player["y"] = float(shield["y"])
	sonic.player["on_ground"] = true
	sonic.request_tool()
	sonic.tick()
	_check(float(shield["shield_broken"]) > 0.0, "声波推没有破盾")
	# 泡泡网
	var bubble_loadout := PuffData.default_loadout()
	bubble_loadout["tool"] = "bubble"
	var bubble := PuffRunSim.new(9405, bubble_loadout, "range", true)
	var can: Dictionary = bubble.enemies[0]
	bubble.player["x"] = float(can["x"]) - 1.0
	bubble.player["y"] = float(can["y"])
	bubble.player["on_ground"] = true
	bubble.request_tool()
	bubble.tick()
	_check(float(can["stun"]) > 0.0, "泡泡网没有罩住罐罐")
	# 磁力钩
	var magnet_loadout := PuffData.default_loadout()
	magnet_loadout["tool"] = "magnet"
	var magnet := PuffRunSim.new(9406, magnet_loadout)
	var core_entry: Dictionary = {}
	for entry in magnet.loot:
		if str(entry["item"]) == "core":
			core_entry = entry
	core_entry["x"] = float(magnet.player["x"]) + 3.0
	core_entry["y"] = float(magnet.player["y"])
	magnet.request_tool()
	magnet.tick()
	_check(absf(float(core_entry["x"]) - float(magnet.player["x"])) < 1.2, "磁力钩没有吸动物资")
	_check(magnet.inventory.used_slots() >= 1 and magnet.inventory.has_core(), "吸到身边的物资没有自动拾取")


func _test_pursuit() -> void:
	var sim := PuffRunSim.new(9408, PuffData.default_loadout())
	_disable_enemies(sim)
	var core_pos := Vector2(58.0, 41.0)
	for entry in sim.loot:
		if str(entry.get("item", "")) == "core":
			core_pos = Vector2(float(entry["x"]), float(entry["y"]))
			break
	sim.player["x"] = core_pos.x
	sim.player["y"] = core_pos.y
	sim.player["on_ground"] = true
	sim.player["last_safe"] = core_pos
	for i in 3:
		sim.tick()
	_check(sim.inventory.has_core() or sim.partner_inventory.has_core(), "拿到核心未进入背包")
	_check(sim.pursuit_active, "拿到核心未唤醒回收巨像")
	_check(float(sim.pursuit_time) > 0.0, "巨像追逐计时无效")
	sim.pursuit_time = 0.01
	for i in 3:
		sim.tick()
	_check(sim.state == "failed", "巨像追逐超时未失败")
	_check(sim.finish_reason == "pursuit", "巨像失败原因不是 pursuit")
	_check(str(sim.result.get("reason", "")) == "pursuit", "巨像失败 result.reason 错误")


func _test_pending_pickup() -> void:
	var sim := PuffRunSim.new(9407, PuffData.default_loadout())
	_disable_enemies(sim)
	for item_id in ["star_seed", "gear_flower", "glass_shard", "spring_ball", "bubble_gum", "magnet_fish"]:
		sim.inventory.add_item(PuffData.items()[item_id], "full_test_" + item_id)
	sim.pending_pickup = {
		"entry": {"id": "pending_fan", "x": 6.0, "y": 0.6},
		"template": PuffData.items()["fan"],
		"source": "pending_fan"
	}
	sim.awaiting_choice = true
	var dropped := sim.resolve_pending("partner")
	_check(dropped.is_empty(), "选择交给豆豆却换下了背包物资")
	_check(sim.partner_inventory.used_slots() == 2, "豆豆未接受两格小风扇")
	_check(not sim.awaiting_choice, "满包选择后仍处于等待状态")
