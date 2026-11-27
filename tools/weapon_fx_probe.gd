extends SceneTree

# 8 把枪的固定机位 VFX 探针：输出 docs/shots/weapon_fx_<id>.png。


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var world := PuffWorldView.new()
	root.add_child(world)
	await process_frame
	var ids := ["pistol", "smg", "rifle", "shotgun", "marksman", "lmg", "launcher", "rail"]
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
		target["x"] = 36.0
		target["y"] = 14.0
		target["patrol_center"] = 36.0
		target["patrol_center_y"] = 14.0
		target["patrol_range"] = 0.0
		sim.player["x"] = 30.0
		sim.player["y"] = 14.0
		sim.player["last_safe"] = Vector2(30.0, 14.0)
		sim._update_aim()
		world.start_run(sim, true)
		await process_frame
		sim.set_fire(true)
		var shot_seen := false
		for i in 90:
			sim.tick()
			for ev in sim.drain_events():
				world.handle_event(ev)
				if str(ev.get("type", "")) in ["shot", "launch"]:
					shot_seen = true
			if shot_seen:
				break
		sim.set_fire(false)
		if weapon_id == "launcher":
			for i in 10:
				sim.tick()
				for ev in sim.drain_events():
					world.handle_event(ev)
				await process_frame
		else:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var path := "res://docs/shots/weapon_fx_%s.png" % weapon_id
		var err := image.save_png(path)
		print("WEAPON_FX %s err=%d" % [weapon_id, err])
	world.queue_free()
	await process_frame
	quit(0)
