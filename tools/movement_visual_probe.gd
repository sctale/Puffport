extends SceneTree

# 移动手感视觉探针：固定机位记录起步、直行、转向、停步，并核对玩家屏幕位置不漂移。

const FRAME_LABELS := ["start", "run_06", "run_12", "turn_01", "turn_06", "stop_01", "stop_12"]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var world := PuffWorldView.new()
	root.add_child(world)
	var hud := PuffRunHud.new()
	root.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	var sim := PuffRunSim.new(12060, PuffData.default_loadout())
	for enemy in sim.enemies:
		enemy["alive"] = false
		enemy["health"] = 0.0
	sim.player["x"] = 30.0
	sim.player["y"] = 14.0
	sim.player["last_safe"] = Vector2(30.0, 14.0)
	sim.sync_render_position(sim.player)
	sim._update_aim()
	world.start_run(sim, false)
	hud.attach(sim, world)
	hud.set_enabled(false)
	await process_frame
	var dt := float(sim.tuning.get("fixed_dt", 1.0 / 60.0))
	var base_screen := world.screen_position_of(sim.render_position(sim.player))
	var max_screen_drift := 0.0
	var frame_index := 0
	await _capture(sim, world, hud, FRAME_LABELS[frame_index], base_screen)
	max_screen_drift = maxf(max_screen_drift, world.screen_position_of(sim.render_position(sim.player)).distance_to(base_screen))
	frame_index += 1
	sim.set_move_vec(Vector2.RIGHT)
	for i in range(12):
		sim.tick()
		sim.interp_alpha = 1.0
		world.update_view(dt)
		hud.queue_redraw()
		if i == 5 or i == 11:
			await _capture(sim, world, hud, FRAME_LABELS[frame_index], base_screen)
			max_screen_drift = maxf(max_screen_drift, world.screen_position_of(sim.render_position(sim.player)).distance_to(base_screen))
			frame_index += 1
	sim.set_move_vec(Vector2.UP)
	for i in range(6):
		sim.tick()
		sim.interp_alpha = 1.0
		world.update_view(dt)
		hud.queue_redraw()
		if i == 0 or i == 5:
			await _capture(sim, world, hud, FRAME_LABELS[frame_index], base_screen)
			max_screen_drift = maxf(max_screen_drift, world.screen_position_of(sim.render_position(sim.player)).distance_to(base_screen))
			frame_index += 1
	sim.set_move_vec(Vector2.ZERO)
	for i in range(12):
		sim.tick()
		sim.interp_alpha = 1.0
		world.update_view(dt)
		hud.queue_redraw()
		if i == 0 or i == 11:
			await _capture(sim, world, hud, FRAME_LABELS[frame_index], base_screen)
			max_screen_drift = maxf(max_screen_drift, world.screen_position_of(sim.render_position(sim.player)).distance_to(base_screen))
			frame_index += 1
	print("MOVEMENT_VISUAL frames=%d screen_base=(%.2f, %.2f) max_drift=%.3f" % [frame_index, base_screen.x, base_screen.y, max_screen_drift])
	hud.free()
	world.free()
	await process_frame
	quit(0 if frame_index == FRAME_LABELS.size() and max_screen_drift < 1.0 else 1)


func _capture(sim: PuffRunSim, world: PuffWorldView, hud: PuffRunHud, label: String, base_screen: Vector2) -> void:
	var screen := world.screen_position_of(sim.render_position(sim.player))
	var pos := sim.render_position(sim.player)
	print("MOVEMENT_FRAME %s pos=(%.3f, %.3f) screen=(%.2f, %.2f) drift=%.3f speed=%.3f gait=%.3f" % [
		label, pos.x, pos.y, screen.x, screen.y, screen.distance_to(base_screen),
		float(sim.player["actual_speed"]), float(sim.player["walk_time"])
	])
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var path := "res://docs/shots/movement_061_%02d_%s.png" % [FRAME_LABELS.find(label), label]
		var err := image.save_png(path)
		print("MOVEMENT_SHOT %s err=%d" % [path, err])
