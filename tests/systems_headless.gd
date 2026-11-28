extends SceneTree

# 门槛/伙伴/工具/满包核心行为。
# 验收 token：SYSTEMS_OK checks=N

var checks := 0
var errors: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_gate_success()
	_test_gate_blocked()
	_test_partner_net()
	_test_tools()
	_test_grenade_wall_block()
	_test_navigation_around_wall()
	_test_aim_directions()
	_test_movement_animation_state()
	_test_direct_movement()
	_test_pending_pickup()
	_test_repair_keeps_when_full()
	_test_emergency_ammo()
	_test_elite_enemy()
	_test_ignored_reset()
	_test_pursuit()
	_test_visual_regressions()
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
	_check(not sonic.geometry.point_blocked(Vector2(float(shield["x"]), float(shield["y"])), 0.0), "声波推把机器人推进了墙里")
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
	var behind: Dictionary = bubble.enemies[1]
	behind["alive"] = true
	behind["health"] = behind["max_health"]
	behind["x"] = float(bubble.player["x"]) - 1.0
	behind["y"] = float(bubble.player["y"])
	bubble.player["x"] = float(can["x"]) - 1.0
	bubble.tool_cooldown = 0.0
	bubble.request_tool()
	bubble.tick()
	_check(float(behind["stun"]) <= 0.0, "泡泡网错误地罩住了身后机器人")
	# 磁力钩：正前方有空地，应吸到脚边并拾取
	var magnet_loadout := PuffData.default_loadout()
	magnet_loadout["tool"] = "magnet"
	var magnet := PuffRunSim.new(9406, magnet_loadout)
	var core_entry: Dictionary = {}
	for entry in magnet.loot:
		if str(entry["item"]) == "core":
			core_entry = entry
		else:
			entry["alive"] = false
	core_entry["x"] = float(magnet.player["x"]) + 3.0
	core_entry["y"] = float(magnet.player["y"])
	magnet.request_tool()
	magnet.tick()
	_check(absf(float(core_entry["x"]) - float(magnet.player["x"])) < 1.2, "磁力钩没有吸动物资")
	_check(magnet.inventory.used_slots() >= 1 and magnet.inventory.has_core(), "吸到身边的物资没有自动拾取")
	# 磁力钩不能隔墙吸
	var blocked := PuffRunSim.new(9410, magnet_loadout)
	_disable_enemies(blocked)
	blocked.player["x"] = 16.0
	blocked.player["y"] = 5.0
	var behind_wall: Dictionary = {}
	for entry in blocked.loot:
		if str(entry["item"]) != "core":
			behind_wall = entry
			break
	for entry in blocked.loot:
		if entry != behind_wall:
			entry["alive"] = false
	behind_wall["x"] = 19.0
	behind_wall["y"] = 5.0
	blocked.request_tool()
	blocked.tick()
	_check(is_equal_approx(float(behind_wall["x"]), 19.0), "磁力钩隔着玻璃把物资吸走了")


func _test_grenade_wall_block() -> void:
	var loadout := PuffData.default_loadout()
	loadout["weapons"][0]["id"] = "launcher"
	var sim := PuffRunSim.new(9419, loadout, "level_01", true)
	_disable_enemies(sim)
	var target: Dictionary = sim.enemies[0]
	target["alive"] = true
	target["health"] = target["max_health"]
	target["x"] = 19.0
	target["y"] = 5.0
	sim.player["x"] = 16.0
	sim.player["y"] = 5.0
	sim.player["dir"] = Vector2.RIGHT
	sim.set_fire(true)
	for i in 90:
		sim.tick()
	sim.set_fire(false)
	_check(is_equal_approx(float(target["health"]), float(target["max_health"])), "榴弹穿过玻璃墙伤害了墙后机器人")


func _test_navigation_around_wall() -> void:
	var sim := PuffRunSim.new(9420, PuffData.default_loadout(), "level_01", true)
	var target := Vector2(20.0, 5.0)
	var pos := Vector2(16.0, 5.0)
	sim.geometry.rebuild_navigation(target)
	var rect := Rect2(pos - Vector2(0.31, 0.26), Vector2(0.62, 0.52))
	for i in 600:
		if pos.distance_to(target) < 0.8:
			break
		var dir := sim.geometry.navigation_direction(pos, target)
		var actual := sim.geometry.resolve_rect_move(rect, dir * 0.06, 0.0)
		pos += actual
		rect.position = pos - rect.size * 0.5
	_check(pos.distance_to(target) < 1.2, "共享导航无法绕玻璃墙追到目标")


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
	var left_player: Dictionary = sim.player.duplicate(true)
	left_player["dir"] = Vector2.LEFT
	left_player["vx"] = -5.0
	left_player["vy"] = 0.0
	left_player["actual_speed"] = 5.0
	_check(PuffPursuitGiant.follow_offset(left_player).x > 0.0, "向左返航时巨像没有留在后方")
	left_player["dir"] = Vector2.RIGHT
	left_player["vx"] = 5.0
	_check(PuffPursuitGiant.follow_offset(left_player).x < 0.0, "向右移动时巨像没有留在后方")
	_check(float(sim.pursuit_time) > 0.0, "巨像追逐计时无效")
	sim.pursuit_time = 0.01
	for i in 3:
		sim.tick()
	_check(sim.state == "failed", "巨像追逐超时未失败")
	_check(sim.finish_reason == "pursuit", "巨像失败原因不是 pursuit")
	_check(str(sim.result.get("reason", "")) == "pursuit", "巨像失败 result.reason 错误")
	var core_fail := PuffRunSim.new(9417, PuffData.default_loadout())
	_disable_enemies(core_fail)
	core_fail.partner_inventory.add_item(PuffData.items()["core"], "fail_core")
	core_fail._finish_failure("pursuit")
	_check(not bool(core_fail.result.get("has_core", true)), "失败时豆豆不应把核心算作带回")
	var kept_has_core := false
	for entry in (core_fail.result.get("kept", []) as Array):
		if str(entry.get("id", "")) == "core":
			kept_has_core = true
	_check(not kept_has_core, "失败保留清单里仍有核心")


func _test_aim_directions() -> void:
	var sim := PuffRunSim.new(9414, PuffData.default_loadout())
	for enemy in sim.enemies:
		enemy["alive"] = false
		enemy["health"] = 0.0
	# 敌人放在右侧，验证手动瞄准不会被附近敌人吸引。
	sim.enemies[0]["alive"] = true
	sim.enemies[0]["health"] = sim.enemies[0]["max_health"]
	sim.player["x"] = 20.0
	sim.player["y"] = 16.0
	sim.player["dir"] = Vector2.RIGHT
	sim.enemies[0]["x"] = 24.0
	sim.enemies[0]["y"] = 16.0
	sim.enemies[0]["patrol_range"] = 0.0
	sim._update_aim()
	_check(str(sim.player["aim_target"]) == "", "手动瞄准仍然锁定敌人")
	_check(absf(float(sim.player["aim_angle"])) < 0.01, "静止时没有保持最后朝向")

	sim.set_move_vec(Vector2.UP)
	sim._update_aim()
	_check(str(sim.player["aim_target"]) == "", "向上移动时仍然锁定敌人")
	_check(float(sim.player["aim_y"]) < 15.5, "向上移动时瞄准点没有向上")
	sim.set_fire(true)
	sim.tick()
	var events := sim.drain_events()
	var trace_y := 0.0
	var saw_shot := false
	for ev in events:
		if str(ev.get("type", "")) == "shot" and not (ev.get("traces", []) as Array).is_empty():
			var trace: Dictionary = ev["traces"][0]
			var from_point: Vector2 = trace["from"]
			var to_point: Vector2 = trace["to"]
			trace_y = to_point.y - from_point.y
			saw_shot = true
			break
	_check(saw_shot and trace_y < -0.5, "向上移动时实际弹道没有向上")

	sim.set_fire(false)
	sim.set_move_vec(Vector2.ZERO)
	sim._update_aim()
	_check(float(sim.player["aim_y"]) < 15.5, "停步后没有保持最后移动方向")
	sim.set_move_vec(Vector2.RIGHT)
	sim.tick()
	sim._update_aim()
	_check(absf(float(sim.player["aim_angle"])) < 0.01, "向右移动时瞄准角度不是 0")


func _test_movement_animation_state() -> void:
	var sim := PuffRunSim.new(9418, PuffData.default_loadout(), "level_01", true)
	# 玻璃墙左缘是 17.6，玩家半宽 0.31；贴住后不应继续推进步态。
	sim.player["x"] = 17.2
	sim.player["y"] = 5.0
	sim.set_move_vec(Vector2.RIGHT)
	for i in 4:
		sim.tick()
	var stopped_x := float(sim.player["x"])
	var stopped_walk := float(sim.player["walk_time"])
	sim.tick()
	_check(is_equal_approx(float(sim.player["x"]), stopped_x), "贴墙后玩家仍发生位移")
	_check(is_equal_approx(float(sim.player["actual_speed"]), 0.0), "贴墙后仍报告移动速度")
	_check(is_equal_approx(float(sim.player["walk_time"]), stopped_walk), "贴墙后步态相位仍前进")
	# 停止输入后实际速度归零，但相位保留，表现层可衰减步幅而不倒转。
	sim.set_move_vec(Vector2.ZERO)
	sim.tick()
	_check(is_equal_approx(float(sim.player["actual_speed"]), 0.0), "松开输入后实际速度没有归零")
	_check(is_equal_approx(float(sim.player["walk_time"]), stopped_walk), "停止时步态相位被重置")


func _test_direct_movement() -> void:
	var sim := PuffRunSim.new(9421, PuffData.default_loadout(), "range", true)
	_disable_enemies(sim)
	var max_speed := float(sim.tuning.get("move_speed", 5.2))
	sim.set_move_vec(Vector2.RIGHT)
	sim.tick()
	var first_speed := Vector2(float(sim.player["vx"]), float(sim.player["vy"])).length()
	_check(absf(first_speed - max_speed) < 0.01, "普通移动首帧没有直接达到目标速度")
	for i in range(20):
		sim.tick()
	var run_speed := Vector2(float(sim.player["vx"]), float(sim.player["vy"])).length()
	_check(absf(run_speed - max_speed) < 0.01, "普通移动稳定速度偏离目标")
	sim.set_move_vec(Vector2.ZERO)
	var stop_x := float(sim.player["x"])
	var stop_walk := float(sim.player["walk_time"])
	sim.tick()
	_check(is_equal_approx(float(sim.player["x"]), stop_x), "松开输入首帧仍有位移")
	_check(Vector2(float(sim.player["vx"]), float(sim.player["vy"])).length() < 0.01, "松开输入首帧仍缓存速度")
	_check(is_equal_approx(float(sim.player["walk_time"]), stop_walk), "停止时步态相位被重置")
	# 模拟层统一归一化，键盘/触屏/bot 的斜向速度一致。
	sim.set_move_vec(Vector2(0.7, -0.7))
	sim.tick()
	var diagonal_speed := Vector2(float(sim.player["vx"]), float(sim.player["vy"])).length()
	_check(absf(diagonal_speed - max_speed) < 0.01, "斜向移动速度与四向不一致")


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

	# 换包必须真的腾出 2 格，不能只看“换下 1 件”
	var swap_sim := PuffRunSim.new(9409, PuffData.default_loadout())
	_disable_enemies(swap_sim)
	for item_id in ["star_seed", "gear_flower", "glass_shard", "spring_ball", "bubble_gum"]:
		swap_sim.inventory.add_item(PuffData.items()[item_id], "swap_test_" + item_id)
	swap_sim.inventory.add_item(PuffData.items()["core"], "swap_core")
	swap_sim.pending_pickup = {
		"entry": {"id": "swap_fan", "x": 6.0, "y": 0.6},
		"template": PuffData.items()["fan"],
		"source": "swap_fan"
	}
	swap_sim.awaiting_choice = true
	var swap_dropped := swap_sim.resolve_pending("swap")
	_check(swap_sim.inventory.used_slots() <= swap_sim.inventory.capacity, "换包后背包超容量")
	_check(swap_sim.inventory.has_core(), "换包时丢掉了能量核心")
	_check(swap_dropped.size() >= 2, "两格物资只腾出了一格")

	# 只有 1 格且全是核心时，换不下就不能硬塞
	var tight := PuffRunSim.new(9411, PuffData.default_loadout())
	_disable_enemies(tight)
	tight.inventory = PuffInventory.new(1)
	tight.inventory.add_item(PuffData.items()["core"], "tight_core")
	tight.pending_pickup = {
		"entry": {"id": "tight_fan", "x": 6.0, "y": 0.6},
		"template": PuffData.items()["fan"],
		"source": "tight_fan"
	}
	tight.awaiting_choice = true
	_check(not tight.can_swap_pending(), "1 格核心背包不应允许换入 2 格物资")
	var tight_dropped := tight.resolve_pending("swap")
	_check(tight_dropped.is_empty(), "换不下时不应丢核心")
	_check(tight.inventory.used_slots() == 1 and tight.inventory.has_core(), "换不下时破坏了核心背包")
	_check(not tight.awaiting_choice, "换不下时没有结束选择")


func _test_repair_keeps_when_full() -> void:
	var sim := PuffRunSim.new(9412, PuffData.default_loadout())
	_disable_enemies(sim)
	var cap := int(sim.tuning.get("shields", 6))
	sim.player["shields"] = cap
	sim.ammo_drops = [{
		"id": "repair_test", "x": float(sim.player["x"]), "y": float(sim.player["y"]),
		"amount": 0, "alive": true, "bob": 0.0, "repair": true
	}]
	sim.tick()
	_check(sim.ammo_drops.size() == 1, "护盾满时修理包被吃掉了")
	_check(int(sim.player["shields"]) == cap, "护盾满时修理包改变了护盾")
	sim.player["shields"] = cap - 1
	sim.tick()
	_check(sim.ammo_drops.is_empty(), "受伤后修理包没有被拾取")
	_check(int(sim.player["shields"]) == cap, "修理包没有补回 1 格护盾")


func _test_emergency_ammo() -> void:
	var sim := PuffRunSim.new(9415, PuffData.default_loadout())
	_disable_enemies(sim)
	for weapon_state in sim.weapon_states:
		weapon_state["mag"] = 0
		weapon_state["reserve"] = 0
	var got_event := false
	for i in 330:
		sim.tick()
		for ev in sim.drain_events():
			if str(ev.get("type", "")) == "emergency_ammo":
				got_event = true
		if got_event:
			break
	_check(got_event, "双枪打空后没有应急弹药")
	_check(int(sim.current_weapon_state()["mag"]) > 0, "应急弹药没有装进当前弹匣")


func _test_elite_enemy() -> void:
	var sim := PuffRunSim.new(9416, PuffData.default_loadout())
	var found := false
	for enemy in sim.enemies:
		if bool(enemy.get("elite", false)):
			found = true
			var base := float(PuffData.robots()[str(enemy["type"])]["health"])
			_check(float(enemy["max_health"]) > base * 1.2, "精英敌人生命没有提升")
			_check(str(enemy.get("accent", "")) == "#FFD166", "精英敌人没有金色强调色")
			break
	_check(found, "关卡没有精英敌人")


func _test_ignored_reset() -> void:
	var sim := PuffRunSim.new(9413, PuffData.default_loadout())
	_disable_enemies(sim)
	var entry: Dictionary = sim.loot[0]
	entry["x"] = 30.0
	entry["y"] = 30.0
	entry["ignored"] = true
	sim.player["x"] = 4.0
	sim.player["y"] = 4.0
	sim._update_loot()
	_check(not bool(entry["ignored"]), "离开拾取圈后“先放着”没有恢复")


func _test_visual_regressions() -> void:
	_test_weapon_rebuild()
	_test_player_action_layers()
	_test_enemy_motion_and_direction()
	_test_robot_lifecycle()
	_test_giant_ground_contact()
	_test_partner_reduced_motion()
	_test_material_semantics()


func _test_weapon_rebuild() -> void:
	var visual := PuffWeaponVisual.new()
	for weapon in PuffData.weapon_list():
		var id := str(weapon["id"])
		visual.setup(weapon)
		var parts := visual.get_child_count()
		var first_muzzle := visual.muzzle
		visual.setup(weapon)
		_check(visual.get_child_count() == parts and parts > 2, "枪体重建后部件数变化: " + id)
		_check(visual.muzzle != null and visual.muzzle != first_muzzle, "枪体重建后 muzzle 引用未更新: " + id)
	visual.free()


func _test_player_action_layers() -> void:
	var loadout := PuffData.default_loadout()
	loadout["weapons"][0]["id"] = "rail"
	var sim := PuffRunSim.new(9430, loadout, "range", true)
	_disable_enemies(sim)
	var rig := PuffPlayerRig.new()
	root.add_child(rig)
	rig.setup_weapons(sim.loadout)
	sim.interp_alpha = 1.0
	for i in 40:
		rig.update_from_sim(sim, 1.0 / 60.0)
	var base_position := rig.weapon_pivot.position
	rig.fire_feedback(1.0)
	rig.update_from_sim(sim, 0.0)
	_check(rig.recoil > 0.99 and rig.weapon_pivot.position.is_equal_approx(base_position), "开火瞬间直接跳到最大后坐")
	rig.update_from_sim(sim, 0.055)
	_check(rig.weapon_pivot.position.x < base_position.x - 0.01, "开火短包络没有起峰")
	for i in 30:
		rig.update_from_sim(sim, 1.0 / 60.0)
	_check(rig.weapon_pivot.position.is_equal_approx(base_position), "开火收尾没有回到移动基础姿态")

	sim.set_fire(true)
	for i in 12:
		sim.tick()
	rig.update_from_sim(sim, 1.0 / 60.0)
	_check(rig.action_charge > 0.1 and rig.weapon_pivot.position.distance_to(base_position) > 0.01, "穿云蓄力没有姿态层")
	sim.set_fire(false)
	sim.tick()
	for i in 30:
		rig.update_from_sim(sim, 1.0 / 60.0)
	_check(rig.action_charge == 0.0 and rig.weapon_pivot.position.is_equal_approx(base_position), "蓄力结束没有回到基础姿态")

	var state: Dictionary = sim.current_weapon_state()
	state["mag"] = 0
	state["reserve"] = 10
	sim.request_reload()
	for i in 20:
		sim.tick()
	rig.update_from_sim(sim, 1.0 / 60.0)
	_check(rig.action_reload > 0.1 and rig.weapon_pivot.position.y < base_position.y, "换弹没有独立姿态层")
	for i in 180:
		sim.tick()
	for i in 30:
		rig.update_from_sim(sim, 1.0 / 60.0)
	_check(rig.action_reload == 0.0 and rig.weapon_pivot.position.is_equal_approx(base_position), "换弹收尾没有回到基础姿态")

	sim.player["hit_flash"] = 0.18
	rig.update_from_sim(sim, 1.0 / 60.0)
	_check(rig.bounce.scale.x < 0.99 and rig.bounce.scale.y > 1.0, "玩家受击没有压缩")
	sim.player["hit_flash"] = 0.0
	rig.update_from_sim(sim, 1.0 / 60.0)
	_check(rig.bounce.scale.is_equal_approx(Vector3.ONE), "受击收尾没有恢复体积")
	sim.request_dash()
	sim.tick()
	for i in 8:
		rig.update_from_sim(sim, 1.0 / 60.0)
	_check(rig.dash_blend > 0.5 and rig.bounce.scale.y < 1.0, "冲刺没有 blend/拉伸层")
	for i in 30:
		sim.tick()
	for i in 40:
		rig.update_from_sim(sim, 1.0 / 60.0)
	_check(rig.dash_blend < 0.01 and rig.bounce.scale.is_equal_approx(Vector3.ONE), "冲刺结束没有回到基础姿态")

	PuffAccessibility.reduced_motion = true
	rig.update_from_sim(sim, 1.0 / 60.0)
	var reduced_pose := rig.weapon_pivot.position
	rig.update_from_sim(sim, 1.0 / 60.0)
	_check(rig.weapon_pivot.position.is_equal_approx(reduced_pose) and rig.antenna.rotation.z == 0.0, "减少动画仍播放持续动作")
	PuffAccessibility.reduced_motion = false
	rig.free()


func _test_enemy_motion_and_direction() -> void:
	var sim := PuffRunSim.new(9431)
	_disable_enemies(sim)
	var shooter: Dictionary = {}
	for enemy in sim.enemies:
		if str(enemy["behavior"]) == "shooter":
			shooter = enemy
			break
	_check(not shooter.is_empty(), "关卡缺少射击机器人")
	if shooter.is_empty():
		return
	shooter["alive"] = true
	shooter["health"] = float(shooter["max_health"])
	shooter["x"] = 24.0
	shooter["y"] = 16.0
	shooter["prev_x"] = 24.0
	shooter["prev_y"] = 16.0
	shooter["attack_cd"] = 0.0
	sim.player["x"] = 20.0
	sim.player["y"] = 16.0
	sim.player["vx"] = 0.0
	sim.player["vy"] = 0.0
	sim.tick()
	var saw_direction := false
	for ev in sim.drain_events():
		if str(ev.get("type", "")) == "enemy_shoot":
			var dir: Vector2 = ev.get("dir", Vector2.ZERO)
			_check(dir.x < -0.9 and absf(dir.y) < 0.1, "敌方射击事件没有真实方向")
			saw_direction = true
	_check(saw_direction, "射击机器人没有产生 enemy_shoot")
	shooter["prev_x"] = float(shooter["x"])
	shooter["prev_y"] = float(shooter["y"])
	shooter["walk_time"] = 0.0
	shooter["actual_speed"] = 0.0
	sim._move_enemy_plane(shooter, Vector2.RIGHT * 0.1)
	sim._sync_enemy_motion(shooter, 0.1)
	_check(float(shooter["actual_speed"]) > 0.9 and float(shooter["walk_time"]) > 0.0, "机器人动画没有使用真实位移")


func _test_robot_lifecycle() -> void:
	var sim := PuffRunSim.new(9432, PuffData.default_loadout(), "range", true)
	var enemy: Dictionary = sim.enemies[0].duplicate(true)
	enemy["alive"] = true
	enemy["dying"] = 0.0
	enemy["actual_speed"] = 1.0
	enemy["prev_actual_speed"] = 0.0
	enemy["walk_time"] = 0.5
	enemy["prev_walk_time"] = 0.0
	sim.interp_alpha = 1.0
	var rig := PuffRobotRig.new()
	root.add_child(rig)
	rig.setup(enemy)
	rig.update_from_sim(enemy, 1.0 / 60.0, sim)
	_check(rig.visible and rig.body_group.position.y > 0.0, "机器人移动没有身体起伏")
	enemy["hit_flash"] = 0.09
	rig.update_from_sim(enemy, 1.0 / 60.0, sim)
	_check(rig.body_group.scale.x > 1.0 and rig.flash.visible, "机器人受击没有压缩/闪光")
	enemy["hit_flash"] = 0.0
	enemy["alive"] = false
	enemy["dying"] = 0.8
	rig.update_from_sim(enemy, 0.0, sim)
	var initial_scale := rig.model_root.scale.x
	_check(rig.visible, "机器人 dying 阶段提前隐藏")
	enemy["dying"] = 0.4
	rig.update_from_sim(enemy, 0.1, sim)
	_check(rig.model_root.scale.x < initial_scale, "机器人击败没有收缩")
	enemy["dying"] = 0.0
	rig.update_from_sim(enemy, 0.1, sim)
	_check(not rig.visible, "机器人击败收尾后没有隐藏")
	rig.free()


func _test_giant_ground_contact() -> void:
	var sim := PuffRunSim.new(9433)
	_disable_enemies(sim)
	sim.pursuit_active = true
	sim.player["x"] = 20.0
	sim.player["y"] = 16.0
	sim.sync_render_position(sim.player)
	var giant := PuffPursuitGiant.new()
	root.add_child(giant)
	giant.visible = true
	giant.global_position = Vector3(20.0, 2.6, 16.0)
	_check(absf(giant.ground_root.global_position.y - 0.02) < 0.001, "巨像阴影/探照灯没有贴地")
	var stopped: Dictionary = sim.player.duplicate(true)
	stopped["dir"] = Vector2.LEFT
	stopped["actual_speed"] = 0.0
	giant.was_active = true
	giant.update_from_sim(sim, 1.0 / 60.0)
	_check(giant.ground_root.visible, "远离返航门时不应隐藏巨像地面参照")
	var gate: Dictionary = sim.level_data.get("return_gate", {})
	sim.player["x"] = float(gate.get("x", 6.0))
	sim.player["y"] = float(gate.get("y", 10.0))
	sim.sync_render_position(sim.player)
	giant.update_from_sim(sim, 1.0 / 60.0)
	_check(not giant.ground_root.visible, "巨像贴地光斑压住了返航箭头区域")
	giant.free()


func _test_partner_reduced_motion() -> void:
	var sim := PuffRunSim.new(9434, PuffData.default_loadout(), "range", true)
	_disable_enemies(sim)
	var rig := PuffPartnerRig.new()
	root.add_child(rig)
	PuffAccessibility.reduced_motion = true
	sim.partner["x"] = 12.0
	sim.partner["y"] = 18.0
	sim.sync_render_position(sim.partner)
	sim.interp_alpha = 1.0
	rig.update_from_sim(sim, 1.0 / 60.0)
	_check(absf(rig.global_position.x - 12.0) < 0.001, "减少动画模式把豆豆位置更新整条跳过了")
	_check(absf(rig.global_position.y - 0.86) < 0.001, "减少动画模式豆豆仍在上下漂浮")
	PuffAccessibility.reduced_motion = false
	rig.free()


func _test_material_semantics() -> void:
	var glass := PuffMeshKit.material("#FFFFFF", 0.0, true, false, "glass")
	_check(glass.cull_mode == BaseMaterial3D.CULL_BACK, "透明玻璃没有恢复背面剔除")
	_check(is_equal_approx(glass.roughness, float(PuffDesignTokens.material("glass").get("roughness", -1.0))), "材质 preset 没有读取设计 token")
	var holder := Node3D.new()
	root.add_child(holder)
	var semantic_materials: Array[StandardMaterial3D] = [PuffMeshKit.metal("#FFFFFF"), PuffMeshKit.fabric("#FFFFFF"), PuffMeshKit.glass("#FFFFFF")]
	var nodes: Array[MeshInstance3D] = []
	for i in semantic_materials.size():
		var mesh := PuffMeshKit.box(holder, Vector3.ZERO, Vector3.ONE, "#FFFFFF", Vector3.ZERO, 0.0, "Semantic")
		mesh.material_override = semantic_materials[i]
		nodes.append(mesh)
	PuffMeshKit.heroify(holder)
	for i in nodes.size():
		_check(nodes[i].material_override == semantic_materials[i], "heroify 覆写了已有材质语义")
	holder.free()
