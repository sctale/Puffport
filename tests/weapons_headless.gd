extends SceneTree

# 8 把武器逐一在试射台实际开火并命中，验证不是只换外观。
# 验收 token：WEAPONS_OK count=8


func _init() -> void:
	var failures: Array[String] = []
	var weapons := PuffData.weapon_list()
	for i in weapons.size():
		var weapon: Dictionary = weapons[i]
		var id := str(weapon.get("id", ""))
		var loadout := PuffData.default_loadout()
		loadout["weapons"][0]["id"] = id
		loadout["weapons"][1]["id"] = "pistol" if id != "pistol" else "smg"
		var sim := PuffRunSim.new(9200 + i, loadout, "range", true)
		sim.set_move(0.0)
		sim.set_fire(true)
		for tick in 100:
			sim.tick()
		sim.set_fire(false)
		for tick in 40:
			sim.tick()
		sim.drain_events()
		var ok := sim.shots_fired > 0 and sim.shots_hit > 0 and sim.shots_hit <= sim.shots_fired
		print("WEAPON %-9s shots=%d hits=%d ammo=%d" % [
			id, sim.shots_fired, sim.shots_hit, int(sim.current_weapon_state()["mag"])
		])
		if not ok:
			failures.append(id)
	if failures.is_empty():
		print("WEAPONS_OK count=%d" % weapons.size())
		quit(0)
	else:
		print("WEAPONS_FAIL %s" % ",".join(PackedStringArray(failures)))
		quit(1)
