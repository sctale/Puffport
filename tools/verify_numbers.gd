extends SceneTree

# 数据契约门禁：武器/模块/物资/关卡/碰撞/保留规则。
# 验收 token：VERIFY_OK checks=N

var checks := 0
var errors: Array[String] = []


func _init() -> void:
	_verify_weapons()
	_verify_modules_and_tools()
	_verify_items_and_level()
	_verify_tuning_and_simulation()
	if errors.is_empty():
		print("VERIFY_OK checks=%d" % checks)
		quit(0)
	else:
		for error in errors:
			push_error(error)
		print("VERIFY_FAIL checks=%d failures=%d" % [checks, errors.size()])
		quit(1)


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		errors.append(message)


func _verify_weapons() -> void:
	var list := PuffData.weapon_list()
	_check(list.size() == 8, "武器数量应为 8，实际 %d" % list.size())
	var ids := {}
	var classes := {}
	for weapon in list:
		var id := str(weapon.get("id", ""))
		_check(not ids.has(id), "武器 id 重复: " + id)
		ids[id] = true
		classes[str(weapon.get("class", ""))] = true
		_check(not str(weapon.get("name", "")).is_empty(), "武器缺少名称: " + id)
		_check(str(weapon.get("model", "")) == id, "武器模型 id 不匹配: " + id)
		_check(float(weapon.get("damage", 0.0)) > 0.0, "武器伤害无效: " + id)
		_check(float(weapon.get("fire_interval", 0.0)) >= 0.035, "武器射速间隔无效: " + id)
		_check(float(weapon.get("range", 0.0)) >= 6.0, "武器射程过短: " + id)
		_check(int(weapon.get("mag", 0)) > 0, "武器弹匣为空: " + id)
		_check(float(weapon.get("reload", 0.0)) > 0.0, "武器换弹时间无效: " + id)
		_check(not str(weapon.get("sfx", "")).is_empty(), "武器缺少音效键: " + id)
		_check(not str(weapon.get("vfx", "")).is_empty(), "武器缺少 VFX 风格: " + id)
		_check(float(weapon.get("tracer_width", -1.0)) >= 0.0, "武器拖尾宽度无效: " + id)
		_check(float(weapon.get("muzzle_scale", 0.0)) > 0.0, "武器枪口缩放无效: " + id)
		var dps := float(weapon.get("damage", 0.0)) * float(weapon.get("pellets", 1)) / maxf(0.035, float(weapon.get("fire_interval", 0.1)))
		_check(dps >= 30.0 and dps <= 115.0, "武器 DPS 超出儿童向区间: %s %.1f" % [id, dps])
		if int(weapon.get("reserve", 0)) >= 0:
			_check(int(weapon.get("reserve", 0)) >= int(weapon.get("mag", 1)) * 2, "武器备弹过少: " + id)
	var required := ["手枪", "冲锋枪", "突击步枪", "霰弹枪", "精确射手步枪", "轻机枪", "榴弹发射器", "电磁钉枪"]
	for name in required:
		_check(classes.has(name), "缺少枪种: " + name)
	var pistol: Dictionary = PuffData.weapons()["pistol"]
	_check(int(pistol.get("reserve", 0)) < 0, "手枪应为无限备弹")


func _verify_modules_and_tools() -> void:
	var modules := PuffData.module_list()
	_check(modules.size() == 6, "模块应为 6 个")
	var optic := 0
	var part := 0
	var ids := {}
	for module in modules:
		var slot := str(module.get("slot", ""))
		if slot == "optic":
			optic += 1
		elif slot == "part":
			part += 1
		_check(not str(module.get("name", "")).is_empty(), "模块缺少名称")
		_check(not str(module.get("desc", "")).is_empty(), "模块缺少说明")
		_check(not ids.has(str(module.get("id", ""))), "模块 id 重复")
		ids[str(module.get("id", ""))] = true
	_check(optic == 3 and part == 3, "瞄具/机件模块应各 3 个")
	var tools := PuffData.tool_list()
	_check(tools.size() == 3, "工具应为 3 个")
	for tool in tools:
		_check(float(tool.get("cooldown", 0.0)) > 0.0, "工具冷却无效")
		_check(not str(tool.get("desc", "")).is_empty(), "工具缺少说明")
		var tool_id := str(tool.get("id", ""))
		if tool_id == "bubble":
			_check(float(tool.get("radius", 0.0)) > 0.0 and float(tool.get("stun", 0.0)) > 0.0, "泡泡网数值缺失")
		elif tool_id == "sonic":
			_check(float(tool.get("radius", 0.0)) > 0.0 and float(tool.get("push", 0.0)) > 0.0, "声波推数值缺失")
		elif tool_id == "magnet":
			_check(float(tool.get("range", 0.0)) > 0.0, "磁力钩范围缺失")
	var loadout := PuffLoadout.new(PuffData.default_loadout())
	var stats0 := loadout.effective_weapon(0)
	var stats1 := loadout.effective_weapon(1)
	_check(str(loadout.weapon_slots[0]["id"]) != str(loadout.weapon_slots[1]["id"]), "默认配装两把武器重复")
	_check(int(stats0.get("mag", 0)) > 0 and int(stats1.get("mag", 0)) > 0, "默认配装弹匣无效")
	_check(str(loadout.tool().get("id", "")) == "bubble", "默认工具应为泡泡网")
	var modded := PuffData.default_loadout()
	modded["weapons"][0]["part"] = "part_mag"
	var modded_loadout := PuffLoadout.new(modded)
	var base_mag := int(PuffData.weapons()[str(modded["weapons"][0]["id"])]["mag"])
	_check(int(modded_loadout.effective_weapon(0).get("mag", 0)) > base_mag, "扩容弹匣没有提升弹匣")


func _verify_items_and_level() -> void:
	var items: Array = PuffData.items_doc().get("items", [])
	_check(items.size() == 10, "物资种类应为 10")
	var saw_core := 0
	var saw_two_slot := false
	var rarities := {"common": true, "rare": true, "epic": true, "legend": true}
	var saw_rare := false
	var saw_legend := false
	for item in items:
		_check(float(item.get("value", 0)) > 0, "物资价值无效: " + str(item.get("id", "")))
		_check(int(item.get("slots", 0)) in [1, 2], "物资格数无效: " + str(item.get("id", "")))
		var rarity := str(item.get("rarity", ""))
		_check(rarities.has(rarity), "物资稀有度无效: " + str(item.get("id", "")))
		_check(not str(item.get("rarity_name", "")).is_empty(), "物资缺少稀有度名称: " + str(item.get("id", "")))
		_check(str(item.get("rarity_color", "")).begins_with("#"), "物资缺少稀有度颜色: " + str(item.get("id", "")))
		if rarity in ["rare", "epic"]:
			saw_rare = true
		if rarity == "legend":
			saw_legend = true
		if int(item.get("slots", 0)) == 2:
			saw_two_slot = true
		if str(item.get("id", "")) == "core":
			saw_core += 1
	_check(saw_core == 1, "物资表应恰有 1 个能量核心")
	_check(saw_two_slot, "物资表应至少有一个 2 格物品")
	_check(saw_rare and saw_legend, "物资表缺少稀有/传说层级")

	var level := PuffData.level("level_01")
	var map_w := float(level.get("width", 0.0))
	var map_h := float(level.get("height", 0.0))
	_check(is_equal_approx(map_w, 72.0) and is_equal_approx(map_h, 52.0), "地图应为 72×52m")
	var geometry := PuffLevelGeometry.new(level)
	_check(geometry.platforms.is_empty() and geometry.stairs.is_empty(), "2.5D 地图不应再生成侧视平台/楼梯")
	_check(geometry.walls.size() >= 20, "地图墙体/门洞数量过少")
	_check(geometry.zones.size() == 5, "地图应有 5 个区域")
	var has_outer := {"west": false, "east": false, "south": false, "north": false}
	for wall in geometry.walls:
		_check(float(wall.get("height", 0.0)) > 0.0, "墙体高度无效")
		_check(not str(wall.get("kind", "")).is_empty(), "墙体缺少类型")
		var wr: Rect2 = wall["rect"]
		if wr.position.x <= 0.01 and wr.size.y > map_h * 0.8:
			has_outer["west"] = true
		if wr.end.x >= map_w - 0.01 and wr.size.y > map_h * 0.8:
			has_outer["east"] = true
		if wr.position.y <= 0.01 and wr.size.x > map_w * 0.8:
			has_outer["south"] = true
		if wr.end.y >= map_h - 0.01 and wr.size.x > map_w * 0.8:
			has_outer["north"] = true
	for side in has_outer.keys():
		_check(has_outer[side], "地图缺少外墙: " + str(side))
	var gate: Dictionary = level.get("return_gate", {})
	var gate_pos := Vector2(float(gate.get("x", 0.0)), float(gate.get("y", 0.0)))
	_check(gate_pos.x > 0.0 and gate_pos.x < map_w and gate_pos.y > 0.0 and gate_pos.y < map_h, "返航门越界")
	_check(geometry.spawn.x > 0.0 and geometry.spawn.x < map_w and geometry.spawn.y > 0.0 and geometry.spawn.y < map_h, "出生点越界")
	_check(_walkable(geometry, geometry.spawn), "出生点被墙体占据")
	_check(_walkable(geometry, gate_pos), "返航门被墙体占据")

	var loot: Array = level.get("loot", [])
	_check(loot.size() == 14, "关卡物资点应为 14")
	var level_core := 0
	var core_pos := Vector2.ZERO
	for entry in loot:
		var item_id := str(entry.get("item", ""))
		var pos := Vector2(float(entry.get("x", 0.0)), float(entry.get("y", 0.0)))
		_check(PuffData.items().has(item_id), "关卡物资引用不存在: " + item_id)
		_check(not geometry.rect_blocked(Rect2(pos - Vector2(0.2, 0.2), Vector2(0.4, 0.4))), "物资占地与墙体相交: " + str(entry.get("id", "")))
		if item_id == "core":
			level_core += 1
			core_pos = pos
	_check(level_core == 1, "关卡应只有 1 个能量核心")
	_check(_walkable(geometry, core_pos), "核心被墙体占据")

	var enemies: Array = level.get("enemies", [])
	_check(enemies.size() == 20, "敌人数量应为 20")
	var elite_count := 0
	for enemy in enemies:
		if bool(enemy.get("elite", false)):
			elite_count += 1
	_check(elite_count >= 1 and elite_count <= 4, "精英敌人数量应为 1–4，实际 %d" % elite_count)
	for enemy in enemies:
		var robot: Dictionary = PuffData.robots().get(str(enemy.get("type", "")), {})
		_check(not robot.is_empty(), "敌人类型不存在: " + str(enemy.get("type", "")))
		var pos := Vector2(float(enemy.get("x", 0.0)), float(enemy.get("y", 0.0)))
		_check(pos.x > 0.0 and pos.x < map_w and pos.y > 0.0 and pos.y < map_h, "敌人越界")
		var footprint := Vector2(float(robot.get("width", 0.8)), float(robot.get("depth", 0.6)))
		_check(not geometry.rect_blocked(Rect2(pos - footprint * 0.5, footprint)), "敌人出生 AABB 与墙体相交: " + str(enemy.get("id", "")))
	var route_core: Array[Vector2] = geometry.bot_route_core
	var route_gate: Array[Vector2] = geometry.bot_route_gate
	_check(route_core.size() >= 5 and route_gate.size() >= 5, "机器人的核心/返航路线缺失")
	for pnt in route_core:
		_check(not geometry.point_blocked(pnt, 0.0), "核心路线点落在墙体里: " + str(pnt))
	for pnt in route_gate:
		_check(not geometry.point_blocked(pnt, 0.0), "返航路线点落在墙体里: " + str(pnt))
	_check(_reachable(geometry, geometry.spawn, gate_pos, 0.5), "出生点到返航门不连通（检查门洞）")
	_check(_reachable(geometry, geometry.spawn, core_pos, 0.5), "出生点到能量核心不连通（检查门洞）")
	_check(PuffData.robots().size() == 4, "机器人种类应为 4")
	var early_threats := 0
	for enemy in enemies:
		var robot: Dictionary = PuffData.robots().get(str(enemy.get("type", "")), {})
		var pos := Vector2(float(enemy.get("x", 0.0)), float(enemy.get("y", 0.0)))
		if pos.distance_to(geometry.spawn) <= float(robot.get("detect_range", 0.0)):
			early_threats += 1
	_check(early_threats <= 1, "出生点附近同时有超过 1 个敌人，儿童开局会被围殴")
	var near_spawn_loot := 0
	for entry in loot:
		var pos := Vector2(float(entry.get("x", 0.0)), float(entry.get("y", 0.0)))
		if pos.distance_to(geometry.spawn) <= 3.2:
			near_spawn_loot += 1
	_check(near_spawn_loot >= 1, "出生点 3.2m 内没有第一件物资，开局 60 秒太干")
	var hints: Array = level.get("hints", [])
	_check(hints.size() >= 6, "地图缺少提示点")
	for hint in hints:
		_check(float(hint.get("radius", 0.0)) > 0.0, "提示点缺少触发半径: " + str(hint.get("id", "")))


func _walkable(geometry: PuffLevelGeometry, pos: Vector2, margin: float = 0.31) -> bool:
	var rect := Rect2(pos.x - margin, pos.y - 0.26, margin * 2.0, 0.52)
	return geometry.rect_blocked(rect, 0.0).is_empty() and pos.x > 0.5 and pos.y > 0.5 \
		and pos.x < geometry.map_width - 0.5 and pos.y < geometry.map_height - 0.5


func _reachable(geometry: PuffLevelGeometry, from: Vector2, to: Vector2, step: float = 0.5) -> bool:
	var cols := int(geometry.map_width / step)
	var rows := int(geometry.map_height / step)
	var start := Vector2i(clampi(int(from.x / step), 0, cols - 1), clampi(int(from.y / step), 0, rows - 1))
	var goal := Vector2i(clampi(int(to.x / step), 0, cols - 1), clampi(int(to.y / step), 0, rows - 1))
	var seen := {}
	var queue: Array[Vector2i] = [start]
	seen[start] = true
	var head := 0
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		if cur == goal:
			return true
		for dir in dirs:
			var nxt: Vector2i = cur + dir
			if nxt.x < 0 or nxt.y < 0 or nxt.x >= cols or nxt.y >= rows or seen.has(nxt):
				continue
			var center := Vector2((float(nxt.x) + 0.5) * step, (float(nxt.y) + 0.5) * step)
			if not _walkable(geometry, center, 0.3):
				continue
			seen[nxt] = true
			queue.append(nxt)
	return false


func _verify_tuning_and_simulation() -> void:
	var tuning := PuffData.tuning()
	_check(float(tuning.get("move_speed", 0.0)) >= 4.5, "移动速度过低")
	_check(float(tuning.get("move_input_deadzone", 0.0)) > 0.0 and float(tuning.get("move_input_deadzone", 1.0)) < 0.3, "移动输入死区无效")
	_check(float(tuning.get("player_depth", 0.0)) >= 0.4, "玩家地面占用深度过小")
	_check(float(tuning.get("dash_speed", 0.0)) > float(tuning.get("move_speed", 0.0)), "冲刺速度应高于移动速度")
	_check(float(tuning.get("dash_cooldown", 0.0)) > 0.0, "冲刺冷却无效")
	_check(float(tuning.get("manual_aim_distance", 0.0)) >= 6.0, "手动瞄准前方距离过短")
	_check(float(tuning.get("pursuit_seconds", 0.0)) >= 20.0, "巨像追逐时间过短")
	_check(int(tuning.get("bag_slots", 0)) == 6, "玩家背包应 6 格")
	_check(int(tuning.get("partner_slots", 0)) == 2, "豆豆应 2 格")
	_check(int(tuning.get("bag_slots", 0)) + int(tuning.get("partner_slots", 0)) < 14, "容量与物资数量无法形成取舍")
	_check(int(tuning.get("shields", 0)) >= 6, "护盾数量过少")
	_check(not is_equal_approx(float(tuning.get("extract_hold", 0.0)), 0.0), "返航驻留时间不能为 0")
	_check(float(tuning.get("emergency_ammo_delay", 0.0)) > 0.0, "应急弹药延迟无效")
	_check(float(tuning.get("emergency_ammo_ratio", 0.0)) > 0.0, "应急弹药比例无效")
	_check(float(tuning.get("elite_health_mult", 0.0)) > 1.0, "精英敌人加成无效")
	_check(float(tuning.get("fixed_dt", 0.0)) > 0.0 and float(tuning.get("fixed_dt", 0.0)) <= 0.05, "固定步长无效")
	_check(float(tuning.get("turn_response", 0.0)) > 0.0, "转身响应参数无效")
	_check(float(tuning.get("unit_turn_response", 0.0)) > 0.0, "单位转身响应参数无效")
	_check(float(tuning.get("gait_distance_scale", 0.0)) > 0.0, "步态距离参数无效")
	_check(float(tuning.get("gait_start_response", 0.0)) > 0.0, "起步步幅响应参数无效")
	_check(float(tuning.get("gait_stop_response", 0.0)) > 0.0, "停步步幅响应参数无效")
	_check(float(tuning.get("dash_blend_response", 0.0)) > 0.0, "冲刺融合参数无效")
	_check(float(tuning.get("dash_land_response", 0.0)) > 0.0, "冲刺收招参数无效")
	_check(float(tuning.get("move_anim_min_speed", -1.0)) >= 0.0, "移动动画速度阈值无效")
	_check(float(tuning.get("dash_stretch", -1.0)) >= 0.0 and float(tuning.get("dash_stretch", 1.0)) < 0.3, "冲刺拉伸参数越界")
	_check(float(tuning.get("dash_land_squash", -1.0)) >= 0.0 and float(tuning.get("dash_land_squash", 1.0)) < 0.2, "冲刺收招压缩参数越界")

	var sim_a := PuffRunSim.new(9001, PuffData.default_loadout())
	var sim_b := PuffRunSim.new(9001, PuffData.default_loadout())
	for enemy in sim_a.enemies:
		enemy["alive"] = false
	for enemy in sim_b.enemies:
		enemy["alive"] = false
	var spawn := Vector2(float(sim_a.player["x"]), float(sim_a.player["y"]))
	for i in 180:
		sim_a.tick()
		sim_b.tick()
	_check(sim_a.snapshot_hash() == sim_b.snapshot_hash(), "相同 seed 的无输入模拟不一致")
	_check(bool(sim_a.player["on_ground"]), "俯视地图出生后应贴地")
	_check(Vector2(float(sim_a.player["x"]), float(sim_a.player["y"])).distance_to(spawn) < 0.2, "无输入时玩家不应漂移")
	_check(not is_nan(float(sim_a.player["x"])) and not is_nan(float(sim_a.player["y"])), "玩家坐标出现 NaN")
	_check(sim_a.enemies.size() == PuffData.level("level_01").get("enemies", []).size(), "模拟生成敌人数不一致")
	_check(str(sim_a.geometry.zone_at(spawn).get("name", "")) != "", "出生点不在任何区域")
	var map_root := Node3D.new()
	root.add_child(map_root)
	var level_data := PuffData.level("level_01")
	PuffTopdownMap.build(map_root, level_data, null)
	var blocker_count := 0
	for wall in level_data.get("walls", []):
		if str(wall.get("kind", "")) == "blocker":
			blocker_count += 1
	_check(PuffTopdownMap.blocker_visual_count == blocker_count, "隐形碰撞体缺少对应可见表现")
	map_root.queue_free()

	# 输入方向契约：屏幕向上 = 地图 y-，屏幕向右 = x+；斜向不加速。
	var dir_sim := PuffRunSim.new(9010, PuffData.default_loadout())
	for enemy in dir_sim.enemies:
		enemy["alive"] = false
	var start_pos := Vector2(float(dir_sim.player["x"]), float(dir_sim.player["y"]))
	dir_sim.set_move_vec(Vector2(0.0, -1.0))
	for i in 10:
		dir_sim.tick()
	var up_pos := Vector2(float(dir_sim.player["x"]), float(dir_sim.player["y"]))
	_check(up_pos.y < start_pos.y - 0.2, "向上输入没有让玩家向地图 y- 移动")
	_check(absf(up_pos.x - start_pos.x) < 0.05, "向上输入混入横向漂移")
	dir_sim.set_move_vec(Vector2(1.0, 0.0))
	for i in 10:
		dir_sim.tick()
	var right_pos := Vector2(float(dir_sim.player["x"]), float(dir_sim.player["y"]))
	_check(right_pos.x > up_pos.x + 0.2, "向右输入没有让玩家向地图 x+ 移动")

	# 渲染插值契约：alpha=0/0.5/1 分别是前位置/中点/后位置。
	var interp_sim := PuffRunSim.new(9011, PuffData.default_loadout(), "range", true)
	interp_sim.set_move_vec(Vector2.RIGHT)
	interp_sim.tick()
	var interp_prev := Vector2(float(interp_sim.player["prev_x"]), float(interp_sim.player["prev_y"]))
	var interp_now := Vector2(float(interp_sim.player["x"]), float(interp_sim.player["y"]))
	interp_sim.interp_alpha = 0.0
	_check(interp_sim.render_position(interp_sim.player).is_equal_approx(interp_prev), "插值 alpha=0 没有回到前位置")
	interp_sim.interp_alpha = 0.5
	_check(interp_sim.render_position(interp_sim.player).is_equal_approx(interp_prev.lerp(interp_now, 0.5)), "插值 alpha=0.5 不在中点")
	interp_sim.interp_alpha = 1.0
	_check(interp_sim.render_position(interp_sim.player).is_equal_approx(interp_now), "插值 alpha=1 没有到后位置")

	# 15fps 渲染：每帧跨 4 个逻辑步，位置也必须连续、等距，不能整步跳。
	var low_fps := PuffRunSim.new(9012, PuffData.default_loadout(), "range", true)
	low_fps.set_move_vec(Vector2.RIGHT)
	for i in 12:
		low_fps.tick()
	low_fps.interp_alpha = 0.0
	var frame_acc := 0.0
	var frame_dt := 1.0 / 15.0
	var step_dt := float(tuning.get("fixed_dt", 0.0))
	var previous_render_x := low_fps.render_position(low_fps.player).x
	var expected_frame_step := float(tuning.get("move_speed", 0.0)) * frame_dt
	for frame_index in 6:
		frame_acc += frame_dt
		var steps := 0
		while frame_acc >= step_dt and steps < 6:
			frame_acc -= step_dt
			steps += 1
			low_fps.tick()
		low_fps.interp_alpha = clampf(frame_acc / step_dt, 0.0, 1.0)
		var render_x := low_fps.render_position(low_fps.player).x
		if frame_index > 0:
			_check(absf((render_x - previous_render_x) - expected_frame_step) < 0.005, "15fps 下渲染位移不连续或不等距")
		previous_render_x = render_x

	# 背包容量
	var inv := PuffInventory.new(6)
	var one_slot: Dictionary = PuffData.items()["star_seed"]
	for i in 6:
		_check(inv.add_item(one_slot, "cap_%d" % i), "第 %d 个一格物资应能放入" % (i + 1))
	_check(not inv.add_item(one_slot, "overflow"), "满包仍能继续放入一格物资")
	_check(inv.used_slots() == 6, "背包已用格数错误")
	var partner := PuffInventory.new(2)
	_check(partner.add_item(PuffData.items()["bubble_gum"], "p1"), "豆豆第一格放入失败")
	_check(partner.add_item(PuffData.items()["spring_ball"], "p2"), "豆豆第二格放入失败")
	_check(not partner.add_item(PuffData.items()["glass_shard"], "p3"), "豆豆超容量仍能放入")

	# 失败保留豆豆物品
	var fail_sim := PuffRunSim.new(9002, PuffData.default_loadout())
	fail_sim.inventory.add_item(PuffData.items()["star_seed"], "fail_player")
	fail_sim.partner_inventory.add_item(PuffData.items()["gear_flower"], "fail_partner")
	fail_sim._finish_failure("time")
	_check(bool(fail_sim.result.get("success", true)) == false, "失败结算标记错误")
	_check((fail_sim.result.get("kept", []) as Array).size() == 1, "失败应保留豆豆的 1 件物资")
	_check(str(fail_sim.result["kept"][0]["id"]) == "gear_flower", "失败未优先保留豆豆物资")

	# 豆豆为空时保留最低价值
	var fail2 := PuffRunSim.new(9003, PuffData.default_loadout())
	fail2.inventory.add_item(PuffData.items()["star_seed"], "low_high")
	fail2.inventory.add_item(PuffData.items()["spring_ball"], "low_low")
	fail2._finish_failure("shields")
	_check((fail2.result.get("kept", []) as Array).size() == 1, "豆豆为空时仍应保留 1 件")
	_check(str(fail2.result["kept"][0]["id"]) == "spring_ball", "未保留最低价值物资")

	# 失败时不能靠“最低一件”把核心白拿走
	var fail_core := PuffRunSim.new(9004, PuffData.default_loadout())
	fail_core.inventory.add_item(PuffData.items()["core"], "fail_core")
	fail_core._finish_failure("pursuit")
	_check((fail_core.result.get("kept", []) as Array).is_empty(), "失败不能保留核心")
	_check(not bool(fail_core.result.get("has_core", true)), "失败结果不应标记已带回核心")
