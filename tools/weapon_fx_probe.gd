extends SceneTree

# 8 把枪的固定机位 VFX 探针：输出峰值截图与起峰/峰值/收尾证据。


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var world := PuffWorldView.new()
	root.add_child(world)
	await process_frame
	var ids := ["pistol", "smg", "rifle", "shotgun", "marksman", "lmg", "launcher", "rail"]
	var failures := 0
	for weapon_id in ids:
		var loadout := PuffData.default_loadout()
		loadout["weapons"][0]["id"] = weapon_id
		loadout["weapons"][1]["id"] = "pistol" if weapon_id != "pistol" else "smg"
		var sim := PuffRunSim.new(9300 + ids.find(weapon_id), loadout, "range", true)
		for enemy in sim.enemies:
			enemy["alive"] = false
			enemy["health"] = 0.0
		var target: Dictionary = sim.enemies[0]
		target["alive"] = true
		target["health"] = 999.0
		target["max_health"] = 999.0
		target["x"] = 20.0
		target["y"] = 14.0
		target["patrol_center"] = 20.0
		target["patrol_center_y"] = 14.0
		target["patrol_range"] = 0.0
		sim.player["x"] = 8.5
		sim.player["y"] = 14.0
		sim.player["last_safe"] = Vector2(8.5, 14.0)
		sim._update_aim()
		world.start_run(sim, true)
		await process_frame
		var dt := float(sim.tuning.get("fixed_dt", 1.0 / 60.0))
		var shot_seen := false
		var charge_seen := false
		var charge_peak := 0.0
		var rise_nodes := 0
		var peak_nodes := 0
		var flight_peak := 0.0
		var explosion_seen := false
		var peak_saved := false
		sim.set_fire(true)
		# 穿云必须先蓄能再松手；其余枪在按下时立即起峰。
		for i in 120:
			sim.tick()
			for ev in sim.drain_events():
				world.handle_event(ev)
				if str(ev.get("type", "")) == "charge_start":
					charge_seen = true
				if str(ev.get("type", "")) in ["shot", "launch"] and not shot_seen:
					shot_seen = true
					rise_nodes = world.vfx_active_count()
				if str(ev.get("type", "")) == "explosion":
					explosion_seen = true
			world.update_view(dt)
			charge_peak = maxf(charge_peak, sim.charge_ratio())
			for node in world.projectile_nodes.values():
				if is_instance_valid(node):
					flight_peak = maxf(flight_peak, node.position.y)
			peak_nodes = maxi(peak_nodes, world.vfx_active_count())
			if weapon_id == "rail" and i >= 35:
				break
			if shot_seen and i >= 12 and weapon_id != "launcher":
				break
			if weapon_id == "launcher" and explosion_seen:
				break
			if not peak_saved and ((shot_seen and i == 4) or (weapon_id == "launcher" and flight_peak > 1.2)):
				await _capture_peak(weapon_id)
				peak_saved = true
		# 所有枪都继续 tick/drain；穿云松手后仍能产生 shot，云鲸飞行后仍能爆炸。
		sim.set_fire(false)
		for i in 150:
			sim.tick()
			for ev in sim.drain_events():
				world.handle_event(ev)
				if str(ev.get("type", "")) in ["shot", "launch"] and not shot_seen:
					shot_seen = true
					rise_nodes = world.vfx_active_count()
				if str(ev.get("type", "")) == "explosion":
					explosion_seen = true
			world.update_view(dt)
			for node in world.projectile_nodes.values():
				if is_instance_valid(node):
					flight_peak = maxf(flight_peak, node.position.y)
			peak_nodes = maxi(peak_nodes, world.vfx_active_count())
			if i == 4 and not peak_saved:
				await _capture_peak(weapon_id)
				peak_saved = true
		await process_frame
		var tail_nodes := world.vfx_active_count()
		var style := str(PuffData.weapons()[weapon_id].get("vfx", "line"))
		print("WEAPON_FX_EVIDENCE %s style=%s shot=%s charge=%s:%.2f rise=%d peak=%d tail=%d flight_peak=%.2f explosion=%s" % [
			weapon_id, style, str(shot_seen), str(charge_seen), charge_peak,
			rise_nodes, peak_nodes, tail_nodes, flight_peak, str(explosion_seen)
		])
		if not shot_seen or tail_nodes != 0:
			failures += 1
			push_error("VFX 生命周期探针失败: " + weapon_id)
		if weapon_id == "launcher" and (flight_peak <= 1.0 or not explosion_seen):
			failures += 1
			push_error("云鲸探针遗漏飞行峰值或爆炸: " + weapon_id)
		if weapon_id == "rail" and (not charge_seen or charge_peak < 0.9):
			failures += 1
			push_error("穿云探针遗漏蓄能或松手射击: " + weapon_id)
	world.free()
	await process_frame
	if failures == 0:
		print("WEAPON_FX_OK count=%d" % ids.size())
		quit(0)
	else:
		print("WEAPON_FX_FAIL count=%d failures=%d" % [ids.size(), failures])
		quit(1)


func _capture_peak(weapon_id: String) -> void:
	if DisplayServer.get_name() == "headless":
		# 无头模式只输出数值证据；窗口模式才等待真实帧并保存峰值截图。
		print("WEAPON_FX %s render=headless" % weapon_id)
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var peak_image := root.get_texture().get_image()
	var path := "res://docs/shots/weapon_fx_%s.png" % weapon_id
	var err := peak_image.save_png(path)
	print("WEAPON_FX %s err=%d" % [weapon_id, err])
