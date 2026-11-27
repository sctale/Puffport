extends SceneTree

# 美术资产规模与空网格检查。只统计，不自动砍内容；用于防止场景构建退化。
# 验收 token：ART_OK


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var home_world := PuffWorldView.new()
	root.add_child(home_world)
	await process_frame
	home_world.show_home()
	await process_frame
	var home_stats := _measure(home_world)
	home_world.queue_free()
	await process_frame

	var sim := PuffRunSim.new(777, PuffData.default_loadout())
	sim.player["x"] = 62.0
	sim.player["y"] = 0.7
	sim.player["last_safe"] = Vector2(62.0, 0.7)
	var run_world := PuffWorldView.new()
	root.add_child(run_world)
	await process_frame
	run_world.start_run(sim, false)
	await process_frame
	var run_stats := _measure(run_world)
	run_world.queue_free()
	await process_frame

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
	if home_stats["tris"] > 260000 or run_stats["tris"] > 300000:
		fails += 1
		print("ART_FAIL triangle budget unexpectedly high: ", run_stats)
	checks += 1
	if home_stats["materials"] <= 0 or run_stats["materials"] <= 0:
		fails += 1
		print("ART_FAIL no materials counted")
	checks += 1
	if run_stats["tris"] > 60000:
		fails += 1
		print("ART_FAIL run triangle budget exceeded: ", run_stats)
	checks += 1
	if run_stats["meshes"] > 1200:
		fails += 1
		print("ART_FAIL run mesh node budget exceeded: ", run_stats)
	checks += 1
	if run_stats["materials"] > 320:
		fails += 1
		print("ART_FAIL run material budget exceeded: ", run_stats)
	if fails == 0:
		print("ART_OK checks=%d home_meshes=%d home_tris=%d run_meshes=%d run_instances=%d run_tris=%d materials=%d" % [
			checks, home_stats["meshes"], home_stats["tris"], run_stats["meshes"], run_stats["instances"], run_stats["tris"], run_stats["materials"]
		])
		quit(0)
	else:
		print("ART_FAIL checks=%d failures=%d" % [checks, fails])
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
		var faces := mesh.get_faces()
		tris += faces.size() / 3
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
		var faces := multi.multimesh.mesh.get_faces()
		tris += faces.size() / 3.0 * float(multi.multimesh.instance_count)
		if multi.material_override != null:
			materials[multi.material_override.get_instance_id()] = true
		else:
			for surface_index in multi.multimesh.mesh.get_surface_count():
				var mat := multi.multimesh.mesh.surface_get_material(surface_index)
				if mat != null:
					materials[mat.get_instance_id()] = true
	return {"meshes": meshes, "instances": instances, "tris": tris, "materials": materials.size(), "missing_meshes": missing}
