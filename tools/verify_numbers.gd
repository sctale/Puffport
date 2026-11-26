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
	for item in items:
		_check(float(item.get("value", 0)) > 0, "物资价值无效: " + str(item.get("id", "")))
		_check(int(item.get("slots", 0)) in [1, 2], "物资格数无效: " + str(item.get("id", "")))
		if int(item.get("slots", 0)) == 2:
			saw_two_slot = true
		if str(item.get("id", "")) == "core":
			saw_core += 1
	_check(saw_core == 1, "物资表应恰有 1 个能量核心")
	_check(saw_two_slot, "物资表应至少有一个 2 格物品")
	var level := PuffData.level("level_01")
	var length := float(level.get("length", 0.0))
	_check(is_equal_approx(length, 240.0), "关卡长度应为 240m")
	var gate: Dictionary = level.get("return_gate", {})
	_check(float(gate.get("x", 0.0)) > length - 15.0 and float(gate.get("x", 0.0)) < length, "返航门位置异常")
	var platforms: Array = level.get("platforms", [])
	_check(platforms.size() >= 6, "基础平台数量过少")
	var geometry := PuffLevelGeometry.new(level)
	_check(geometry.platforms.size() >= 30, "含楼梯后的碰撞平台数量过少")
	var ground_covers := false
	for platform in platforms:
		var width := float(platform.get("x1", 0.0)) - float(platform.get("x0", 0.0))
		_check(width > 0.0, "平台宽度无效: " + str(platform.get("id", "")))
		_check(float(platform.get("thickness", 0.0)) > 0.0, "平台厚度无效: " + str(platform.get("id", "")))
		if is_equal_approx(float(platform.get("y", 0.0)), 0.0) and float(platform.get("x0", 0.0)) <= 0.01 and float(platform.get("x1", 0.0)) >= length - 0.01:
			ground_covers = true
	_check(ground_covers, "主路线必须是一块连续地面，不允许跳沟")
	var stairs: Array = geometry.stairs
	_check(stairs.size() >= 6, "立体温室至少需要 6 段楼梯")
	var max_step_up := float(PuffData.tuning().get("max_step_up", 0.0))
	var stair_rises_ok := true
	for stair in stairs:
		var count := int(stair.get("count", 0))
		if count < 2:
			stair_rises_ok = false
			continue
		var rise := absf(float(stair.get("h1", 0.0)) - float(stair.get("h0", 0.0))) / float(count)
		if rise > max_step_up + 0.001:
			stair_rises_ok = false
	_check(stair_rises_ok, "楼梯单级高度超过可自动迈步上限")
	var loot: Array = level.get("loot", [])
	_check(loot.size() == 14, "关卡物资点应为 14")
	var level_core := 0
	for entry in loot:
		var item_id := str(entry.get("item", ""))
		_check(PuffData.items().has(item_id), "关卡物资引用不存在: " + item_id)
		_check(_has_support(geometry.platforms, float(entry.get("x", 0.0)), float(entry.get("y", 0.0))), "物资悬空: " + str(entry.get("id", "")))
		if item_id == "core":
			level_core += 1
	_check(level_core == 1, "关卡应只有 1 个能量核心")
	var enemies: Array = level.get("enemies", [])
	_check(enemies.size() >= 16 and enemies.size() <= 20, "敌人数量应在 16–20")
	for enemy in enemies:
		var robot: Dictionary = PuffData.robots().get(str(enemy.get("type", "")), {})
		_check(not robot.is_empty(), "敌人类型不存在: " + str(enemy.get("type", "")))
		_check(float(enemy.get("x", 0.0)) > 0.0 and float(enemy.get("x", 0.0)) < length, "敌人越界")
		if str(enemy.get("type", "")) != "flyer":
			_check(_has_support(geometry.platforms, float(enemy.get("x", 0.0)), float(enemy.get("y", 0.0)) - float(robot.get("height", 1.0)) * 0.5), "地面敌人悬空: " + str(enemy.get("id", "")))
	_check(PuffData.robots().size() == 4, "机器人种类应为 4")


func _has_support(platforms: Array, x: float, y_center: float) -> bool:
	var feet := y_center - 0.5
	for platform in platforms:
		if x >= float(platform["x0"]) - 0.6 and x <= float(platform["x1"]) + 0.6:
			if absf(feet - float(platform["y"])) <= 0.85:
				return true
	return false


func _verify_tuning_and_simulation() -> void:
	var tuning := PuffData.tuning()
	var jump_v := float(tuning.get("jump_velocity", 0.0))
	var gravity := float(tuning.get("gravity", 1.0))
	var speed := float(tuning.get("move_speed", 0.0))
	var jump_height := jump_v * jump_v / (2.0 * gravity)
	var air_time := 2.0 * jump_v / gravity
	var jump_distance := speed * air_time
	_check(jump_height >= 1.25, "跳跃高度不足 %.2fm" % jump_height)
	_check(jump_distance >= 3.3, "跳跃距离不足 %.2fm" % jump_distance)
	_check(int(tuning.get("bag_slots", 0)) == 6, "玩家背包应 6 格")
	_check(int(tuning.get("partner_slots", 0)) == 2, "豆豆应 2 格")
	_check(int(tuning.get("bag_slots", 0)) + int(tuning.get("partner_slots", 0)) < 14, "容量与物资数量无法形成取舍")
	_check(int(tuning.get("shields", 0)) >= 6, "护盾数量过少")
	_check(not is_equal_approx(float(tuning.get("extract_hold", 0.0)), 0.0), "返航驻留时间不能为 0")

	var sim_a := PuffRunSim.new(9001, PuffData.default_loadout())
	var sim_b := PuffRunSim.new(9001, PuffData.default_loadout())
	for i in 180:
		sim_a.tick()
		sim_b.tick()
	_check(sim_a.snapshot_hash() == sim_b.snapshot_hash(), "相同 seed 的无输入模拟不一致")
	_check(bool(sim_a.player["on_ground"]), "出生点不在平台")
	_check(not is_nan(float(sim_a.player["x"])) and not is_nan(float(sim_a.player["y"])), "玩家坐标出现 NaN")
	_check(sim_a.enemies.size() == PuffData.level("level_01").get("enemies", []).size(), "模拟生成敌人数不一致")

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
