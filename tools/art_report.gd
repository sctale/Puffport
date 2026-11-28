extends SceneTree

# 美术资产规模、构图、投影与性能预算验收。只统计/断言，不自动砍内容。
# 验收 token：ART_OK


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	await process_frame
	var budget := PuffWorldLabel.budget()
	var home_world := PuffWorldView.new()
	root.add_child(home_world)
	await process_frame
	home_world.show_home()
	await process_frame
	var home_stats := _measure(home_world)
	home_world.queue_free()
	await process_frame

	var sim := PuffRunSim.new(777, PuffData.default_loadout())
	sim.player["x"] = 30.0
	sim.player["y"] = 18.5
	sim.player["last_safe"] = Vector2(30.0, 18.5)
	sim.sync_render_position(sim.player)
	var run_world := PuffWorldView.new()
	root.add_child(run_world)
	await process_frame
	run_world.start_run(sim, false)
	for i in 60:
		run_world.update_view(1.0 / 60.0)
	await process_frame
	var run_stats := _measure(run_world)
	var viewport_size := root.get_visible_rect().size
	var camera_pitch := _camera_pitch(run_world.camera)
	var backdrop_calls := run_world.bg_root.find_children("*", "MeshInstance3D", true, false).size()
	var backdrop_cfg: Dictionary = budget.get("backdrop", {})
	var backdrop_base := run_world.camera.unproject_position(Vector3(run_world.cam_x, 0.0, run_world.cam_y - float(backdrop_cfg.get("distance", 8.5))))
	var backdrop_band := backdrop_base.y / maxf(1.0, viewport_size.y)
	var player_bounds := _projected_bounds(run_world.player_rig.get_node("VisualRoot"), run_world.camera)
	var player_px := player_bounds.size.y
	var gun: PuffWeaponVisual = run_world.player_rig.gun_nodes[run_world.player_rig.current_weapon]
	var gun_bounds := _projected_bounds(gun, run_world.camera)
	var gun_px := maxf(gun_bounds.size.x, gun_bounds.size.y)
	var gun_ratio := gun_px / maxf(1.0, player_px)
	var shadow_dot := _shadow_direction_dot(run_world)
	var sky_writes_before := run_world.sky_write_count
	for i in 10:
		run_world.update_view(1.0 / 60.0)
	var sky_writes_stable := run_world.sky_write_count - sky_writes_before
	var top_materials := _robot_top_materials(run_world)
	var label_metrics := _label_metrics(run_world)
	var seam_spacing := _minimum_main_seam_spacing(run_world)
	var static_metrics := _static_batch_metrics(run_world)
	var shot_metrics := _shot_metrics("res://docs/shots/ui_run.png")

	sim.inventory.add_item(PuffData.items()["core"], "art_core")
	sim._start_pursuit()
	for i in 90:
		run_world.update_view(1.0 / 60.0)
	await process_frame
	var boss_bounds := run_world.pursuit_giant.get_screen_bounds(run_world.camera)
	var boss_ratio := boss_bounds.get_area() / maxf(1.0, viewport_size.x * viewport_size.y)
	var boss_height_ratio := boss_bounds.size.y / maxf(1.0, viewport_size.y)
	var overlap := boss_bounds.intersection(player_bounds)
	var player_overlap := overlap.get_area() / maxf(1.0, player_bounds.get_area())
	var boss_player_dy := player_bounds.get_center().y - boss_bounds.get_center().y

	var checks := 0
	var fails := 0
	checks += 1
	if home_stats["meshes"] < 60 or home_stats["tris"] < 4000:
		fails += 1
		print("ART_FAIL home geometry too sparse: ", home_stats)
	checks += 1
	if run_stats["meshes"] < 100 or run_stats["tris"] < 8000:
		fails += 1
		print("ART_FAIL run geometry too sparse: ", run_stats)
	checks += 1
	if home_stats["missing_meshes"] > 0 or run_stats["missing_meshes"] > 0:
		fails += 1
		print("ART_FAIL mesh instances without mesh")
	checks += 1
	if home_stats["tris"] > 260000 or run_stats["tris"] > 300000 or run_stats["tris"] > 60000:
		fails += 1
		print("ART_FAIL triangle budget exceeded: ", run_stats)
	checks += 1
	if home_stats["materials"] <= 0 or run_stats["materials"] <= 0:
		fails += 1
		print("ART_FAIL no materials counted")
	checks += 1
	if run_stats["meshes"] > 1200:
		fails += 1
		print("ART_FAIL run mesh node budget exceeded: ", run_stats)
	checks += 1
	var material_max := int(budget.get("performance", {}).get("materials_max", 199))
	if run_stats["materials"] > material_max:
		fails += 1
		print("ART_FAIL run material budget exceeded: materials=%d max=%d" % [run_stats["materials"], material_max])
	checks += 1
	var cam_cfg: Dictionary = budget.get("camera", {})
	if absf(camera_pitch - float(cam_cfg.get("pitch_deg", 40.0))) > float(cam_cfg.get("pitch_tolerance", 0.6)):
		fails += 1
		print("ART_FAIL camera pitch: ", camera_pitch)
	checks += 1
	if backdrop_calls > int(backdrop_cfg.get("max_draw_calls", 6)):
		fails += 1
		print("ART_FAIL backdrop draw calls: ", backdrop_calls)
	checks += 1
	if backdrop_band < float(backdrop_cfg.get("top_band_min", 0.12)) or backdrop_band > float(backdrop_cfg.get("top_band_max", 0.15)):
		fails += 1
		print("ART_FAIL backdrop top band: ", backdrop_band)
	checks += 1
	if shot_metrics["top_nonfloor_ratio"] < 0.65:
		fails += 1
		print("ART_FAIL screenshot top row is floor-like: ", shot_metrics)
	checks += 1
	if seam_spacing < 7.99:
		fails += 1
		print("ART_FAIL main seam spacing: ", seam_spacing)
	checks += 1
	if shot_metrics["line_pixel_ratio"] > float(budget.get("ground", {}).get("line_pixel_ratio_max", 0.03)):
		fails += 1
		print("ART_FAIL floor line pixel ratio: ", shot_metrics["line_pixel_ratio"])
	checks += 1
	if not run_world.sun_light.shadow_enabled or shadow_dot < float(budget.get("lighting", {}).get("direction_dot_min", 0.8)):
		fails += 1
		print("ART_FAIL shadow direction/enabled: dot=", shadow_dot)
	checks += 1
	for type_id in ["can", "sprinkler", "shield", "flyer"]:
		if int(top_materials.get(type_id, 0)) < 2:
			fails += 1
			print("ART_FAIL robot top identity materials: ", type_id, " ", top_materials)
	checks += 1
	if label_metrics["contrast"] < float(budget.get("labels", {}).get("min_contrast", 4.5)) or label_metrics["depth_fail"] > 0:
		fails += 1
		print("ART_FAIL world label contract: ", label_metrics)
	checks += 1
	var screen_cfg: Dictionary = budget.get("screen", {})
	if player_px < float(screen_cfg.get("player_px_height_min", 86.0)) or player_px > float(screen_cfg.get("player_px_height_max", 101.0)):
		fails += 1
		print("ART_FAIL player pixel height: ", player_px)
	checks += 1
	if gun_ratio > float(screen_cfg.get("gun_px_ratio_max", 0.9)):
		fails += 1
		print("ART_FAIL gun/player pixel ratio: ", gun_ratio)
	checks += 1
	if boss_ratio > float(screen_cfg.get("boss_px_ratio_max", 0.35)) or boss_height_ratio > float(screen_cfg.get("boss_px_ratio_max", 0.35)) or player_overlap > 0.001:
		fails += 1
		print("ART_FAIL boss screen ratio/player overlap: ", boss_ratio, " height=", boss_height_ratio, " overlap=", player_overlap)
	checks += 1
	if boss_player_dy < float(screen_cfg.get("boss_player_dy_min", 150.0)) or boss_player_dy > float(screen_cfg.get("boss_player_dy_max", 220.0)):
		fails += 1
		print("ART_FAIL boss vertical offset: ", boss_player_dy)
	checks += 1
	if sky_writes_stable != 0:
		fails += 1
		print("ART_FAIL sky writes while zone stable: ", sky_writes_stable)
	checks += 1
	if static_metrics["reduction"] < float(budget.get("performance", {}).get("static_draw_call_reduction_min", 0.5)):
		fails += 1
		print("ART_FAIL static draw call reduction: ", static_metrics)

	if fails == 0:
		print("ART_OK checks=%d home_meshes=%d home_tris=%d run_meshes=%d run_instances=%d run_tris=%d materials=%d camera_pitch=%.2f backdrop_calls=%d backdrop_band=%.3f top_nonfloor=%.3f line_px=%.4f seam_step=%.1f shadow_dot=%.3f player_px=%.1f gun_px=%.1f gun_ratio=%.3f boss_ratio=%.3f boss_h=%.3f boss_dy=%.1f player_overlap=%.3f label_contrast=%.2f sky_stable_writes=%d static_reduction=%.3f" % [
			checks, home_stats["meshes"], home_stats["tris"], run_stats["meshes"], run_stats["instances"], run_stats["tris"], run_stats["materials"],
			camera_pitch, backdrop_calls, backdrop_band, shot_metrics["top_nonfloor_ratio"], shot_metrics["line_pixel_ratio"], seam_spacing, shadow_dot,
			player_px, gun_px, gun_ratio, boss_ratio, boss_height_ratio, boss_player_dy, player_overlap, label_metrics["contrast"], sky_writes_stable, static_metrics["reduction"]
		])
		print("PERF_OK count=1 meshes=%d instances=%d materials=%d static_reduction=%.3f backdrop_calls=%d" % [
			int(run_stats["meshes"]), int(run_stats["instances"]), int(run_stats["materials"]), float(static_metrics["reduction"]), int(backdrop_calls)
		])
		quit(0)
	else:
		print("ART_FAIL checks=%d failures=%d materials=%d player_px=%.1f gun_ratio=%.3f boss_ratio=%.3f boss_dy=%.1f line_px=%.4f static_reduction=%.3f" % [
			checks, fails, run_stats["materials"], player_px, gun_ratio, boss_ratio, boss_player_dy, shot_metrics["line_pixel_ratio"], static_metrics["reduction"]
		])
		quit(1)


func _measure(world: Node) -> Dictionary:
	var meshes := 0
	var instances := 0
	var tris := 0
	var missing := 0
	var materials := {}
	for node in world.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		meshes += 1
		instances += 1
		if mesh_instance.mesh == null:
			missing += 1
			continue
		var mesh := mesh_instance.mesh
		tris += mesh.get_faces().size() / 3.0
		if mesh_instance.material_override != null:
			materials[mesh_instance.material_override.get_instance_id()] = true
		else:
			for surface_index in mesh.get_surface_count():
				var mat := mesh.surface_get_material(surface_index)
				if mat != null:
					materials[mat.get_instance_id()] = true
	for node in world.find_children("*", "MultiMeshInstance3D", true, false):
		var multi := node as MultiMeshInstance3D
		meshes += 1
		instances += multi.multimesh.instance_count
		if multi.multimesh.mesh == null:
			missing += 1
			continue
		tris += multi.multimesh.mesh.get_faces().size() / 3.0 * float(multi.multimesh.instance_count)
		if multi.material_override != null:
			materials[multi.material_override.get_instance_id()] = true
		else:
			for surface_index in multi.multimesh.mesh.get_surface_count():
				var mat := multi.multimesh.mesh.surface_get_material(surface_index)
				if mat != null:
					materials[mat.get_instance_id()] = true
	return {"meshes": meshes, "instances": instances, "tris": tris, "materials": materials.size(), "missing_meshes": missing}


func _camera_pitch(camera: Camera3D) -> float:
	var forward := -camera.global_transform.basis.z.normalized()
	return rad_to_deg(asin(clampf(-forward.y, -1.0, 1.0)))


func _projected_bounds(root: Node3D, camera: Camera3D) -> Rect2:
	var first := true
	var rect := Rect2(Vector2.ZERO, Vector2.ZERO)
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if not mesh.visible:
			continue
		var world_aabb := mesh.global_transform * mesh.get_aabb()
		for i in 8:
			var screen := camera.unproject_position(world_aabb.get_endpoint(i))
			if first:
				rect = Rect2(screen, Vector2.ZERO)
				first = false
			else:
				rect = rect.expand(screen)
	return rect


func _shadow_direction_dot(world: PuffWorldView) -> float:
	var shadow: MeshInstance3D = null
	for node in world.player_rig.find_children("*", "MeshInstance3D", true, false):
		if node.name == "ContactShadow":
			shadow = node as MeshInstance3D
			break
	if shadow == null:
		return -1.0
	var shadow_dir := shadow.global_transform.basis.z
	shadow_dir.y = 0.0
	shadow_dir = shadow_dir.normalized()
	var sun_dir := -world.sun_light.global_transform.basis.z
	sun_dir.y = 0.0
	sun_dir = sun_dir.normalized()
	return shadow_dir.dot(sun_dir)


func _robot_top_materials(world: PuffWorldView) -> Dictionary:
	var result := {"can": {}, "sprinkler": {}, "shield": {}, "flyer": {}}
	for rig in world.enemy_rigs.values():
		var robot := rig as PuffRobotRig
		if not result.has(robot.robot_type):
			continue
		for node in robot.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if not bool(mesh.get_meta("top_identity", false)):
				continue
			var mat := mesh.material_override
			if mat != null:
				(result[robot.robot_type] as Dictionary)[mat.get_instance_id()] = true
	var counts := {}
	for type_id in result:
		counts[type_id] = (result[type_id] as Dictionary).size()
	return counts


func _label_metrics(world: PuffWorldView) -> Dictionary:
	var minimum_contrast := 999.0
	var depth_fail := 0
	var count := 0
	for node in world.find_children("*", "PuffWorldLabel", true, false):
		var world_label := node as PuffWorldLabel
		count += 1
		minimum_contrast = minf(minimum_contrast, PuffWorldLabel.contrast_ratio(world_label.base_color, world_label.background_color))
		if world_label.label == null or world_label.label.no_depth_test:
			depth_fail += 1
	return {"count": count, "contrast": minimum_contrast, "depth_fail": depth_fail}


func _minimum_main_seam_spacing(world: PuffWorldView) -> float:
	var minimum := 999.0
	for node in world.find_children("*", "MultiMeshInstance3D", true, false):
		var multi := node as MultiMeshInstance3D
		if node.name != "FloorMainSeams":
			continue
		if multi.has_meta("main_seam_spacing"):
			minimum = minf(minimum, float(multi.get_meta("main_seam_spacing")))
			continue
		var x_positions: Array[float] = []
		var z_positions: Array[float] = []
		for i in multi.multimesh.instance_count:
			var transform := multi.multimesh.get_instance_transform(i)
			if transform.basis.get_scale().x < transform.basis.get_scale().z:
				x_positions.append(transform.origin.x)
			else:
				z_positions.append(transform.origin.z)
		x_positions.sort()
		z_positions.sort()
		for i in range(1, x_positions.size()):
			minimum = minf(minimum, x_positions[i] - x_positions[i - 1])
		for i in range(1, z_positions.size()):
			minimum = minf(minimum, z_positions[i] - z_positions[i - 1])
	return minimum


func _static_batch_metrics(world: PuffWorldView) -> Dictionary:
	var after := 0
	for node in world.level_root.find_children("*", "MeshInstance3D", true, false):
		after += 1
	for node in world.level_root.find_children("*", "MultiMeshInstance3D", true, false):
		after += 1
	var before := after + PuffMeshKit.last_batched_instances - PuffMeshKit.last_batch_count
	var reduction := float(PuffMeshKit.last_batched_instances - PuffMeshKit.last_batch_count) / maxf(1.0, float(before))
	return {"before": before, "after": after, "batched": PuffMeshKit.last_batched_instances, "batches": PuffMeshKit.last_batch_count, "reduction": reduction}


func _shot_metrics(path: String) -> Dictionary:
	var image := Image.new()
	var err := image.load(path)
	if err != OK:
		return {"top_nonfloor_ratio": 0.0, "line_pixel_ratio": 1.0, "top_variance": 0.0}
	var w := image.get_width()
	var h := image.get_height()
	var top_sum := Color(0, 0, 0, 0)
	var top_count := 0
	var top_lum := 0.0
	var top_lum2 := 0.0
	for y in range(0, int(h * 0.15), 3):
		for x in range(0, w, 3):
			var col := image.get_pixel(x, y)
			top_sum += col
			top_count += 1
			var lum := col.r + col.g + col.b
			top_lum += lum
			top_lum2 += lum * lum
	var top_avg := top_sum / maxf(1.0, float(top_count))
	var top_variance := top_lum2 / maxf(1.0, float(top_count)) - pow(top_lum / maxf(1.0, float(top_count)), 2.0)
	var floor_sum := Color(0, 0, 0, 0)
	var floor_count := 0
	for y in range(int(h * 0.30), int(h * 0.62), 4):
		for x in range(int(w * 0.22), int(w * 0.78), 4):
			floor_sum += image.get_pixel(x, y)
			floor_count += 1
	var floor_avg := floor_sum / maxf(1.0, float(floor_count))
	var nonfloor := 0
	var samples := 0
	for y in range(0, int(h * 0.15), 3):
		for x in range(0, w, 3):
			var col := image.get_pixel(x, y)
			var distance := (absf(col.r - floor_avg.r) + absf(col.g - floor_avg.g) + absf(col.b - floor_avg.b)) / 3.0
			if distance > 0.06:
				nonfloor += 1
			samples += 1
	var line_pixels := 0
	var line_samples := 0
	for y in range(int(h * 0.21), int(h * 0.58), 1):
		for x in range(int(w * 0.17), int(w * 0.83), 1):
			var c := image.get_pixel(x, y)
			var left := image.get_pixel(x - 3, y)
			var right := image.get_pixel(x + 3, y)
			var up := image.get_pixel(x, y - 3)
			var down := image.get_pixel(x, y + 3)
			var lum := c.r + c.g + c.b
			var horizontal := lum + 8.0 < left.r + left.g + left.b and lum + 8.0 < right.r + right.g + right.b and absf((left.r + left.g + left.b) - (right.r + right.g + right.b)) < 18.0
			var vertical := lum + 8.0 < up.r + up.g + up.b and lum + 8.0 < down.r + down.g + down.b and absf((up.r + up.g + up.b) - (down.r + down.g + down.b)) < 18.0
			if horizontal or vertical:
				line_pixels += 1
			line_samples += 1
	return {"top_nonfloor_ratio": float(nonfloor) / maxf(1.0, float(samples)), "line_pixel_ratio": float(line_pixels) / maxf(1.0, float(line_samples)), "top_variance": top_variance, "top_avg": top_avg, "floor_avg": floor_avg}
