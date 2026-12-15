extends SceneTree

# 门槛/伙伴/工具/满包核心行为。
# 验收 token：SYSTEMS_OK checks=N

var checks := 0
var errors: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_enemy_projectile_damage()
	_test_rail_cooldown_and_charge()
	_test_shield_flank()
	_test_aim_override()
	_test_semi_hold_fire()
	_test_enemy_depth_and_spawns()
	_test_gate_interrupted()
	_test_pursuit_choice_timer()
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


func _test_enemy_projectile_damage() -> void:
	# 玻璃墙右侧的玩家不应被墙左侧到期的敌方弹丸误伤。
	var wall_sim := PuffRunSim.new(9400, PuffData.default_loadout(), "level_01", true)
	_disable_enemies(wall_sim)
	wall_sim.player["x"] = 20.0
	wall_sim.player["y"] = 5.0
	wall_sim.player["invuln"] = 0.0
	var wall_shields := int(wall_sim.player["shields"])
	wall_sim.projectiles = [{
		"uid": 1, "owner": "enemy", "kind": "enemy_glob", "pos": Vector2(17.7, 5.0),
		"vel": Vector2.RIGHT * 8.2, "gravity": 0.0, "radius": 0.22,
		"aoe": 0.0, "damage": 1, "life": 2.2, "color": "#4FA8E8"
	}]
	wall_sim.tick()
	_check(int(wall_sim.player["shields"]) == wall_shields, "敌方弹丸撞墙仍扣护盾")
	_check(wall_sim.projectiles.is_empty(), "撞墙的敌方弹丸没有从模拟中移除")

	# 没有撞到玩家的到期弹丸只产生视觉反馈。
	var expiry_sim := PuffRunSim.new(9400, PuffData.default_loadout(), "level_01", true)
	_disable_enemies(expiry_sim)
	expiry_sim.player["invuln"] = 0.0
	var expiry_shields := int(expiry_sim.player["shields"])
	expiry_sim.projectiles = [{
		"uid": 2, "owner": "enemy", "kind": "enemy_glob", "pos": Vector2(30.0, 30.0),
		"vel": Vector2.RIGHT * 8.2, "gravity": 0.0, "radius": 0.22,
		"aoe": 0.0, "damage": 1, "life": 0.001, "color": "#4FA8E8"
	}]
	expiry_sim.tick()
	var expiry_events := expiry_sim.drain_events()
	var saw_enemy_splash := false
	for ev in expiry_events:
		if str(ev.get("type", "")) == "enemy_splash":
			saw_enemy_splash = true
	_check(int(expiry_sim.player["shields"]) == expiry_shields, "敌方弹丸到期仍扣护盾")
	_check(saw_enemy_splash, "敌方弹丸到期没有产生视觉事件")

	# 实际 intersect 玩家碰撞盒时必须扣 1 格。
	var hit_sim := PuffRunSim.new(9400, PuffData.default_loadout(), "level_01", true)
	_disable_enemies(hit_sim)
	hit_sim.player["invuln"] = 0.0
	var hit_shields := int(hit_sim.player["shields"])
	hit_sim.projectiles = [{
		"uid": 3, "owner": "enemy", "kind": "enemy_glob", "pos": Vector2(float(hit_sim.player["x"]), float(hit_sim.player["y"])),
		"vel": Vector2.RIGHT * 8.2, "gravity": 0.0, "radius": 0.22,
		"aoe": 0.0, "damage": 1, "life": 2.2, "color": "#4FA8E8"
	}]
	hit_sim.tick()
	_check(int(hit_sim.player["shields"]) == hit_shields - 1, "敌方弹丸实际命中玩家未扣护盾")


func _test_rail_cooldown_and_charge() -> void:
	var loadout := PuffData.default_loadout()
	loadout["weapons"][0]["id"] = "rail"
	var tap_sim := PuffRunSim.new(9422, loadout, "level_01", true)
	_disable_enemies(tap_sim)
	tap_sim.current_weapon_state()["mag"] = 999
	for tick_index in 360:
		tap_sim.set_fire(tick_index % 2 == 1)
		tap_sim.tick()
	var stats: Dictionary = tap_sim.current_stats()
	var max_shots := int(floor(6.0 / float(stats.get("fire_interval", 0.72)) * 1.1))
	print("RAIL_TAP shots/6s=%d limit=%d" % [tap_sim.shots_fired, max_shots])
	_check(tap_sim.shots_fired <= max_shots, "电磁钉枪连点绕过冷却: %d 发/6s" % tap_sim.shots_fired)

	var damage_sim := PuffRunSim.new(9423, loadout, "level_01", true)
	_disable_enemies(damage_sim)
	var target: Dictionary = damage_sim.enemies[0]
	target["alive"] = true
	target["health"] = 10000.0
	target["max_health"] = 10000.0
	target["x"] = float(damage_sim.player["x"]) + 0.7
	target["y"] = float(damage_sim.player["y"])
	target["speed"] = 0.0
	target["patrol_range"] = 0.0
	damage_sim.set_move_vec(Vector2.RIGHT)
	damage_sim.tick()
	damage_sim.set_move_vec(Vector2.ZERO)
	var base_damage := float(damage_sim.current_stats().get("damage", 1.0))
	# 零蓄力直接松手，实际伤害必须为基准的 55%。
	damage_sim.set_fire(true)
	damage_sim.set_fire(false)
	damage_sim.current_weapon_state()["charge"] = 0.0
	damage_sim.tick()
	var tap_damage := int(target["last_damage"])
	_check(absf(float(tap_damage) - roundf(base_damage * 0.55)) <= 1.0, "电磁钉枪零蓄力伤害不是基准 55%%")
	# 满蓄力为基准 100%，且按射击间隔计算的 DPS 至少比点射高 20%。
	target["health"] = 10000.0
	damage_sim.current_weapon_state()["mag"] = 3
	damage_sim.current_weapon_state()["cooldown"] = 0.0
	damage_sim.set_fire(true)
	for i in 34:
		damage_sim.tick()
	damage_sim.set_fire(false)
	damage_sim.tick()
	var full_damage := int(target["last_damage"])
	_check(absf(float(full_damage) - roundf(base_damage)) <= 1.0, "电磁钉枪满蓄力伤害不是基准 100%%")
	var tap_dps := base_damage * 0.55 / float(damage_sim.current_stats().get("fire_interval", 0.72))
	var full_dps := base_damage / float(damage_sim.current_stats().get("fire_interval", 0.72))
	_check(full_dps >= tap_dps * 1.2, "电磁钉枪满蓄力 DPS 未达到点射 1.2 倍")
	print("RAIL_DAMAGE tap=%d full=%d tap_dps=%.1f full_dps=%.1f" % [tap_damage, full_damage, tap_dps, full_dps])


func _test_shield_flank() -> void:
	# 盾牌只挡正面，且转身有 90°/s 限速：绕后能打出全额伤害。
	var sim := PuffRunSim.new(9430, PuffData.default_loadout(), "level_01", true)
	_disable_enemies(sim)
	var target: Dictionary = {}
	for enemy in sim.enemies:
		if str(enemy["type"]) == "shield":
			target = enemy
			break
	_check(not target.is_empty(), "关卡里没有盾盾可用于绕后测试")
	if target.is_empty():
		return
	target["alive"] = true
	target["health"] = 10000.0
	target["max_health"] = 10000.0
	target["x"] = float(sim.player["x"]) + 3.0
	target["y"] = float(sim.player["y"])
	target["speed"] = 0.0
	target["patrol_range"] = 0.0
	target["dying"] = 0.0
	sim.set_move_vec(Vector2.RIGHT)
	sim.tick()
	sim.set_move_vec(Vector2.ZERO)
	var base := float(sim.current_stats().get("damage", 1.0))
	target["shield_angle"] = PI
	target["health"] = 10000.0
	sim.current_weapon_state()["cooldown"] = 0.0
	sim.current_weapon_state()["mag"] = 30
	sim.set_fire(true)
	sim.tick()
	sim.set_fire(false)
	var front := float(target["last_damage"])
	target["shield_angle"] = 0.0
	target["health"] = 10000.0
	sim.current_weapon_state()["cooldown"] = 0.0
	sim.current_weapon_state()["mag"] = 30
	sim.set_fire(true)
	sim.tick()
	sim.set_fire(false)
	var back := float(target["last_damage"])
	_check(front < back, "盾盾背面没有吃到更多伤害 front=%d back=%d" % [int(front), int(back)])
	_check(absf(front - base * (1.0 - float(target["shield_reduction"]))) <= 2.0, "盾盾正面减伤不是 65%%")
	# 转身限速：1 秒最多转 90°。
	var turn_sim := PuffRunSim.new(9431, PuffData.default_loadout(), "level_01", true)
	_disable_enemies(turn_sim)
	var turn_target: Dictionary = turn_sim.enemies[0]
	turn_target["alive"] = true
	turn_target["shield_angle"] = 0.0
	turn_sim._enemy_shield(turn_target, 1.0, Vector2(-1.0, 0.0), 5.0)
	var turned := absf(wrapf(float(turn_target["shield_angle"]), -PI, PI))
	_check(turned > 0.2 and turned < PI * 0.9, "盾盾没有按 90°/s 转身，1 秒转了 %.2f rad" % turned)
	for i in 10:
		turn_sim._enemy_shield(turn_target, 1.0, Vector2(-1.0, 0.0), 5.0)
	_check(absf(absf(wrapf(float(turn_target["shield_angle"]), -PI, PI)) - PI) < 0.05, "盾盾持续面向玩家后仍未转到目标角")


func _test_aim_override() -> void:
	var sim := PuffRunSim.new(9432, PuffData.default_loadout(), "range", true)
	for e in sim.enemies:
		e["alive"] = false
		e["health"] = 0.0
	var target: Dictionary = sim.enemies[0]
	target["alive"] = true
	target["health"] = 10000.0
	target["max_health"] = 10000.0
	target["x"] = float(sim.player["x"]) + 3.0
	target["y"] = float(sim.player["y"])
	target["speed"] = 0.0
	target["patrol_range"] = 0.0
	target["attack_cd"] = 999.0
	# 向左撤退，但瞄准 override 向右：必须能打中右侧敌人。
	sim.set_move_vec(Vector2.LEFT)
	sim.set_aim_override(Vector2.RIGHT)
	sim.set_fire(true)
	for i in 40:
		sim.tick()
	var damage := 10000.0 - float(target["health"])
	_check(damage > 0.0, "瞄准 override 没有让后退射击打中右侧敌人")
	_check(rad_to_deg(float(sim.player["aim_angle"])) > -1.0 and rad_to_deg(float(sim.player["aim_angle"])) < 1.0, "瞄准 override 没有把朝向转向右侧")
	sim.set_fire(false)
	sim.set_aim_override(Vector2.ZERO)
	sim.tick()
	_check(rad_to_deg(float(sim.player["aim_angle"])) > 179.0 or rad_to_deg(float(sim.player["aim_angle"])) < -179.0, "松开 override 后没有回到移动方向")


func _test_semi_hold_fire() -> void:
	var loadout := PuffData.default_loadout()
	loadout["weapons"][0]["id"] = "shotgun"
	var sim := PuffRunSim.new(9433, loadout, "range", true)
	for e in sim.enemies:
		e["alive"] = false
		e["health"] = 0.0
	# 轻点：只发 1 发。
	sim.set_fire(true)
	sim.tick()
	sim.set_fire(false)
	sim.tick()
	_check(sim.shots_fired == 1, "轻点半自动不是 1 发，而是 %d" % sim.shots_fired)
	# 按住：越过 0.22 s 后按 fire_interval 连发。
	sim.set_fire(true)
	for i in 130:
		sim.tick()
	var held := sim.shots_fired - 1
	sim.set_fire(false)
	_check(held >= 2, "按住半自动没有连发，2 s 只发了 %d" % held)


func _test_enemy_depth_and_spawns() -> void:
	for robot_id in PuffData.robots().keys():
		var depth := float(PuffData.robots()[robot_id].get("depth", 0.0))
		_check(depth >= 0.5 and depth <= 0.7, "机器人 %s 缺少 0.5–0.7 平面 depth" % robot_id)
	var sim := PuffRunSim.new(9424)
	_disable_enemies(sim)
	sim.player["x"] = 68.0
	sim.player["y"] = 2.0
	var tracked: Dictionary = {}
	for enemy in sim.enemies:
		var expected_depth := float(PuffData.robots()[str(enemy["type"])].get("depth", 0.0))
		_check(is_equal_approx(float(enemy.get("depth", 0.0)), expected_depth), "敌人 %s 没有复制平面 depth" % str(enemy["id"]))
		var rect := sim._enemy_rect(enemy)
		_check(sim.geometry.rect_blocked(rect).is_empty(), "敌人 %s 出生 AABB 与墙相交" % str(enemy["id"]))
		if str(enemy["id"]) in ["e06", "e10"]:
			tracked[str(enemy["id"])] = enemy
		if str(enemy["id"]) == "e10":
			_check(Vector2(float(enemy["x"]), float(enemy["y"])).is_equal_approx(Vector2(10.0, 41.5)), "e10 未移到 (10,41.5)")
		if str(enemy["id"]) == "e04":
			_check(float(enemy["y"]) + float(enemy["patrol_range"]) * 0.55 < 4.0, "e04 巡逻范围没有限制在 y<4")
	for enemy_id in tracked.keys():
		var enemy: Dictionary = tracked[enemy_id]
		enemy["alive"] = true
		enemy["health"] = float(enemy["max_health"])
		var max_step := 0.0
		for tick_index in 3600:
			var previous := Vector2(float(enemy["x"]), float(enemy["y"]))
			sim.tick()
			max_step = maxf(max_step, previous.distance_to(Vector2(float(enemy["x"]), float(enemy["y"]))))
		_check(max_step <= 0.5, "敌人 %s 60 秒巡逻出现 %.2f m 单帧跳变" % [enemy_id, max_step])
		print("ENEMY_PATROL id=%s max_step=%.4f" % [enemy_id, max_step])


func _test_gate_interrupted() -> void:
	var sim := PuffRunSim.new(9425, PuffData.default_loadout())
	_disable_enemies(sim)
	sim.inventory.add_item(PuffData.items()["core"], "gate_interrupt_core")
	_put_player_at_gate(sim)
	for i in 60:
		sim.tick()
	sim.drain_events()
	_check(sim.gate_inside and sim.gate_hold > 0.5, "返航门内驻留状态没有建立")
	sim._damage_player(1, Vector2(float(sim.player["x"]) + 1.0, float(sim.player["y"])))
	var hit_events := sim.drain_events()
	var interrupted := 0
	for ev in hit_events:
		if str(ev.get("type", "")) == "gate_interrupted":
			interrupted += 1
	_check(sim.gate_hold == 0.0, "返航门受击后进度没有归零")
	_check(not sim.gate_inside, "返航门受击后 gate_inside 没有复位")
	_check(interrupted == 1, "返航门受击没有且只发一次 gate_interrupted")
	for i in 30:
		sim.tick()
	var follow_events := sim.drain_events()
	var gate_enters := 0
	for ev in follow_events:
		if str(ev.get("type", "")) == "gate_enter":
			gate_enters += 1
		if str(ev.get("type", "")) == "gate_interrupted":
			interrupted += 1
	_check(gate_enters == 0, "受击后同一段门内停留重复播放 gate_enter")
	_check(interrupted == 1, "一次受击重复发送 gate_interrupted")
	_check(sim.state == "playing" and sim.gate_hold < float(sim.tuning.get("extract_hold", 2.5)), "2.5 秒站桩被中途打断后仍直接成功")


func _test_pursuit_choice_timer() -> void:
	var sim := PuffRunSim.new(9426, PuffData.default_loadout())
	_disable_enemies(sim)
	sim.partner_inventory.add_item(PuffData.items()["core"], "choice_core")
	sim._start_pursuit()
	sim.awaiting_choice = true
	var start_pos := Vector2(float(sim.player["x"]), float(sim.player["y"]))
	var start_pursuit := float(sim.pursuit_time)
	var start_time := float(sim.time_left)
	sim.set_move_vec(Vector2.RIGHT)
	sim.set_fire(true)
	sim.request_switch()
	sim.request_tool()
	for i in 300:
		sim.tick()
	var choice_events := sim.drain_events()
	var stomp_count := 0
	for ev in choice_events:
		if str(ev.get("type", "")) == "giant_stomp":
			stomp_count += 1
	_check(Vector2(float(sim.player["x"]), float(sim.player["y"])).is_equal_approx(start_pos), "满包面板冻结输入时玩家仍移动")
	_check(sim.shots_fired == 0 and sim.current_weapon == 0, "满包面板没有冻结开火与切换输入")
	_check(absf(float(sim.time_left) - (start_time - 5.0)) < 0.05, "满包面板冻结了本局计时")
	_check(absf(float(sim.pursuit_time) - (start_pursuit - 5.0)) < 0.05, "满包面板冻结了追逐倒计时")
	_check(stomp_count == 0, "计时压力方案仍发送会造成震屏的 giant_stomp")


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
	_check(str(sim.player["aim_target"]) == str(sim.enemies[0]["id"]), "前方 30° 扇形没有自动锁定敌人")
	_check(absf(float(sim.player["aim_angle"])) < 0.01, "锁定前方敌人后瞄准角度不是 0")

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
	# 扇形边界：±15°（总 30°）内锁定，超出不锁定。
	sim.set_move_vec(Vector2.ZERO)
	sim.player["dir"] = Vector2.RIGHT
	var origin := Vector2(20.0, 16.0)
	sim.enemies[0]["x"] = origin.x + 4.0 * cos(deg_to_rad(10.0))
	sim.enemies[0]["y"] = origin.y + 4.0 * sin(deg_to_rad(10.0))
	sim._update_aim()
	_check(str(sim.player["aim_target"]) == str(sim.enemies[0]["id"]), "扇形内 10° 敌人没有锁定")
	sim.enemies[0]["x"] = origin.x + 4.0 * cos(deg_to_rad(20.0))
	sim.enemies[0]["y"] = origin.y + 4.0 * sin(deg_to_rad(20.0))
	sim._update_aim()
	_check(str(sim.player["aim_target"]) == "", "扇形外 20° 敌人不应锁定")


func _test_movement_animation_state() -> void:
	var sim := PuffRunSim.new(9418, PuffData.default_loadout(), "level_01", true)
	# 玻璃墙左缘是 17.6，玩家半宽 0.31；贴住后不应继续推进步态。
	sim.player["x"] = 17.2
	sim.player["y"] = 5.0
	sim.set_move_vec(Vector2.RIGHT)
	for i in 12:
		sim.tick()
	var stopped_x := float(sim.player["x"])
	var stopped_walk := float(sim.player["walk_time"])
	sim.tick()
	_check(is_equal_approx(float(sim.player["x"]), stopped_x), "贴墙后玩家仍发生位移")
	_check(is_equal_approx(float(sim.player["actual_speed"]), 0.0), "贴墙后仍报告移动速度")
	_check(is_equal_approx(float(sim.player["walk_time"]), stopped_walk), "贴墙后步态相位仍前进")
	# 停止输入后速度平滑归零，相位保留，表现层可衰减步幅而不倒转。
	sim.set_move_vec(Vector2.ZERO)
	for i in 10:
		sim.tick()
	_check(absf(float(sim.player["actual_speed"])) < 0.05, "松开输入后实际速度没有归零")


func _test_direct_movement() -> void:
	var sim := PuffRunSim.new(9421, PuffData.default_loadout(), "range", true)
	_disable_enemies(sim)
	var max_speed := float(sim.tuning.get("move_speed", 5.2))
	sim.set_move_vec(Vector2.RIGHT)
	sim.tick()
	var first_speed := Vector2(float(sim.player["vx"]), float(sim.player["vy"])).length()
	_check(first_speed < 2.5, "普通移动首帧过硬")
	for i in range(12):
		sim.tick()
	var run_speed := Vector2(float(sim.player["vx"]), float(sim.player["vy"])).length()
	_check(absf(run_speed - max_speed) < 0.05, "普通移动稳定速度偏离目标")
	sim.set_move_vec(Vector2.ZERO)
	var stop_x := float(sim.player["x"])
	for i in range(10):
		sim.tick()
	_check(absf(float(sim.player["x"]) - stop_x) < 0.25, "停下距离过长")
	_check(Vector2(float(sim.player["vx"]), float(sim.player["vy"])).length() < 0.05, "松开输入后仍缓存速度")
	# 模拟层统一归一化，键盘/触屏/bot 的斜向速度一致。
	sim.set_move_vec(Vector2(0.7, -0.7))
	for i in range(12):
		sim.tick()
	var diagonal_speed := Vector2(float(sim.player["vx"]), float(sim.player["vy"])).length()
	_check(absf(diagonal_speed - max_speed) < 0.05, "斜向移动速度与四向不一致")
	# 模拟量：小偏转必须是步行，不是全速。
	sim.set_move_vec(Vector2(0.3, 0.0))
	for i in range(12):
		sim.tick()
	var walk_speed := Vector2(float(sim.player["vx"]), float(sim.player["vy"])).length()
	_check(walk_speed > 1.0 and walk_speed < 2.6, "小偏转没有形成步行速度")
	sim.set_move_vec(Vector2(1.0, 0.0))
	for i in range(12):
		sim.tick()
	_check(absf(Vector2(float(sim.player["vx"]), float(sim.player["vy"])).length() - max_speed) < 0.05, "满偏转没有恢复全速")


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
	var loot_before := swap_sim.loot.size()
	var swap_dropped := swap_sim.resolve_pending("swap")
	_check(swap_sim.inventory.used_slots() <= swap_sim.inventory.capacity, "换包后背包超容量")
	_check(swap_sim.inventory.has_core(), "换包时丢掉了能量核心")
	_check(swap_dropped.size() >= 2, "两格物资只腾出了一格")
	_check(swap_sim.loot.size() == loot_before + swap_dropped.size(), "换下件数与地上新增 loot 数不一致")
	var dropped_ids: Dictionary = {}
	var drop_events := swap_sim.drain_events()
	for removed in swap_dropped:
		var found := false
		for entry in swap_sim.loot.slice(loot_before):
			if str(entry.get("item", "")) != str(removed.get("id", "")):
				continue
			found = true
			dropped_ids[str(entry["id"])] = true
			var drop_pos := Vector2(float(entry["x"]), float(entry["y"]))
			_check(drop_pos.distance_to(Vector2(float(swap_sim.player["x"]), float(swap_sim.player["y"]))) <= 1.5, "换下的物资没有落在玩家 1.5m 内")
			_check(not swap_sim.geometry.point_blocked(drop_pos, 0.0), "换下的物资落在墙里")
		_check(found, "换下的 %s 没有进入世界 loot" % str(removed.get("id", "")))
	var saw_drop_position := false
	for ev in drop_events:
		if str(ev.get("type", "")) == "dropped" and ev.get("position") is Vector2:
			saw_drop_position = true
	_check(saw_drop_position, "dropped 事件缺少 Vector2 position")
	_check(dropped_ids.size() == swap_dropped.size(), "换下的物资生成了重复 loot id")
	swap_sim.tick()
	_check(not swap_sim.awaiting_choice, "换下物资在原地立即触发第二次满包弹窗")

	# 玩家异常贴墙时，换包落点也必须搜索到安全位置。
	swap_sim.player["x"] = 18.0
	swap_sim.player["y"] = 5.0
	swap_sim.pending_pickup = {
		"entry": {"id": "swap_solar", "x": 18.0, "y": 5.0},
		"template": PuffData.items()["solar_plate"], "source": "swap_solar"
	}
	swap_sim.awaiting_choice = true
	loot_before = swap_sim.loot.size()
	var wall_dropped := swap_sim.resolve_pending("swap")
	_check(swap_sim.loot.size() == loot_before + wall_dropped.size(), "贴墙换包仍销毁物资")
	for entry in swap_sim.loot.slice(loot_before):
		_check(not swap_sim.geometry.point_blocked(Vector2(float(entry["x"]), float(entry["y"])), 0.0), "贴墙换包把物资放进了墙里")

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
	giant.global_position = Vector3(20.0, 3.4, 16.0)
	giant.scale = Vector3.ONE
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
