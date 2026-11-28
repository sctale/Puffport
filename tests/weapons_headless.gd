extends SceneTree

# 8 把武器逐一在试射台实际开火并命中，验证不是只换外观。
# 验收 token：WEAPONS_OK count=8


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var hit_signatures: Dictionary = {}
	var world := PuffWorldView.new()
	root.add_child(world)
	var rig := PuffPlayerRig.new()
	world.entity_root.add_child(rig)
	rig.setup_weapons(PuffLoadout.new(PuffData.default_loadout()))
	world.player_rig = rig
	var weapons := PuffData.weapon_list()
	for i in weapons.size():
		var weapon: Dictionary = weapons[i]
		var id := str(weapon.get("id", ""))
		var loadout := PuffData.default_loadout()
		loadout["weapons"][0]["id"] = id
		loadout["weapons"][1]["id"] = "pistol" if id != "pistol" else "smg"
		var sim := PuffRunSim.new(9200 + i, loadout, "range", true)
		for enemy in sim.enemies:
			enemy["speed"] = 0.0
			enemy["patrol_range"] = 0.0
			enemy["attack_cd"] = 999.0
		_aim_at_nearest(sim)
		sim.set_fire(true)
		for tick in 360:
			sim.tick()
		sim.set_fire(false)
		for tick in 40:
			sim.tick()
		sim.drain_events()
		var ok := sim.shots_fired > 0 and sim.shots_hit > 0 and sim.shots_hit <= sim.shots_fired
		print("WEAPON %-9s shots/6s=%d hits=%d ammo=%d" % [
			id, sim.shots_fired, sim.shots_hit, int(sim.current_weapon_state()["mag"])
		])
		# 视觉接缝：每把枪都必须产生自己的弹道、枪口与命中签名。
		world.handle_event({"type": "charge_start", "weapon": id})
		world.handle_event({"type": "shot", "weapon": id, "color": str(weapon.get("color", "#FFD166")), "recoil": 1.0, "traces": [{"from": Vector2(2, 2), "to": Vector2(7, 2)}]})
		world.handle_event({"type": "hit", "weapon": id, "position": Vector2(7, 2), "color": str(weapon.get("color", "#FFD166")), "dir": Vector2.RIGHT})
		for effect in world.vfx_active:
			var signature := str((effect["root"] as Node3D).get_meta("hit_signature", ""))
			if not signature.is_empty():
				hit_signatures[signature] = true
		world._update_transient_fx(2.0)
		if not ok:
			print("WEAPON_FAIL %s shots=%d hits=%d" % [id, sim.shots_fired, sim.shots_hit])
			failures.append(id)
	var pool_ok := await _test_vfx_pool_limits(world)
	var projectile_ok := _test_projectile_and_direction(world)
	world.free()
	print("VFX_SIGNATURES_OK count=%d pool=%s projectile=%s" % [hit_signatures.size(), str(pool_ok), str(projectile_ok)])
	if hit_signatures.size() < 8 or not pool_ok or not projectile_ok:
		failures.append("vfx_regression")
	if failures.is_empty():
		print("WEAPONS_OK count=%d" % weapons.size())
		quit(0)
	else:
		print("WEAPONS_FAIL %s" % ",".join(PackedStringArray(failures)))
		quit(1)


func _aim_at_nearest(sim: PuffRunSim) -> void:
	var origin := Vector2(float(sim.player["x"]), float(sim.player["y"]))
	var target: Dictionary = {}
	var best := INF
	for enemy in sim.enemies:
		if not bool(enemy.get("alive", false)):
			continue
		var distance := origin.distance_to(Vector2(float(enemy["x"]), float(enemy["y"])))
		if distance < best:
			best = distance
			target = enemy
	if target.is_empty():
		return
	# 手动瞄准：先朝目标移动一步更新最后朝向，再停步开火。
	sim.set_move_vec(Vector2(float(target["x"]), float(target["y"])) - origin)
	sim.tick()
	sim.set_move_vec(Vector2.ZERO)


func _test_vfx_pool_limits(world: PuffWorldView) -> bool:
	var ok := true
	var weapon_ids := ["smg", "lmg"]
	for weapon_id in weapon_ids:
		for burst in 2:
			for i in 600:
				world.handle_event({"type": "shot", "weapon": weapon_id, "color": "#FFD166", "recoil": 1.0, "traces": [{"from": Vector2(0, 0), "to": Vector2(5, 0)}]})
			if world.vfx_active_count() > 128:
				ok = false
			world._update_transient_fx(2.0)
			await process_frame
			await process_frame
			if burst == 0:
				world.set_meta("settled_vfx_nodes", world.vfx_node_count())
		if world.vfx_node_count() != int(world.get_meta("settled_vfx_nodes", -1)):
			ok = false
	if world.get_tree().get_processed_tweens().size() != 0:
		ok = false
	print("VFX_POOL %s active_cap=%d smg_lmg_nodes=%d tweens=%d" % ["OK" if ok else "FAIL", 128, world.vfx_node_count(), world.get_tree().get_processed_tweens().size()])
	return ok


func _test_projectile_and_direction(world: PuffWorldView) -> bool:
	var ok := true
	world.sim = PuffRunSim.new(9299, PuffData.default_loadout(), "range", true)
	var projectile := {
		"uid": 9001, "owner": "player", "kind": "grenade", "weapon": "launcher",
		"pos": Vector2(8.0, 14.0), "vel": Vector2.RIGHT * 10.0, "age": 0.0,
		"duration": 0.8, "color": "#82C4F4"
	}
	world.sim.projectiles = [projectile]
	world._sync_projectiles()
	var node: Node3D = world.projectile_nodes.get("9001")
	ok = ok and node != null and bool(node.get_meta("whale_trail", false))
	ok = ok and (node.get_meta("trail_segments", []) as Array).size() == 10
	projectile["pos"] = Vector2(8.2, 14.0)
	world._sync_projectiles()
	var visible_segments := 0
	for segment in node.get_meta("trail_segments", []):
		if (segment as Node3D).visible:
			visible_segments += 1
	ok = ok and visible_segments == 1
	world.sim.projectiles = []
	world._sync_projectiles()
	ok = ok and not node.visible and world.projectile_pool.size() == 1
	projectile["uid"] = 9002
	projectile["pos"] = Vector2(9.0, 14.0)
	world.sim.projectiles = [projectile]
	world._sync_projectiles()
	ok = ok and world.projectile_nodes.get("9002") == node
	ok = ok and (node.get_meta("trail_samples", []) as Array).size() == 1
	world.sim.projectiles = []
	world._sync_projectiles()
	world.handle_event({"type": "enemy_shoot", "position": Vector2(10, 10), "dir": Vector2.UP, "color": "#F28C7A"})
	var direction_ok := false
	for effect in world.vfx_active:
		var root := effect["root"] as Node3D
		if str(root.get_meta("vfx_kind", "")) == "trace:line":
			direction_ok = root.basis.z.normalized().distance_to(Vector3(0.0, 0.0, -1.0)) < 0.001
	ok = ok and direction_ok
	print("VFX_PROJECTILE_OK reused=%s trail_segments=%d enemy_dir=%s" % [str(world.projectile_pool.size() == 1), 10, str(direction_ok)])
	return ok
