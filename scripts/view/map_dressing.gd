class_name PuffMapDressing
extends RefCounted

# 俯视地图的布景层：货箱、油桶、桌子、管线架、水渍与地面油漆。
# 只做视觉，不参与碰撞；主要沿墙/角落摆放，避免挡住主路线。

const CREAM := "#FFF0CE"
const GOLD := "#FFC24A"
const MINT := "#7FE3D4"
const PIPE := "#7A9AA6"


static func build(root: Node3D, level: Dictionary) -> void:
	for zone in level.get("zones", []):
		_dress_zone(root, zone, level)
	# 大型地标
	_container_stack(root, Vector3(3.8, 0.0, 19.0), 0.0)
	_container_stack(root, Vector3(16.2, 0.0, 4.0), PI * 0.5)
	_container_stack(root, Vector3(49.0, 0.0, 17.0), 0.0)
	_container_stack(root, Vector3(67.0, 0.0, 38.0), PI * 0.5)
	_container_stack(root, Vector3(5.0, 0.0, 47.0), 0.0)
	_work_table(root, Vector3(34.0, 0.0, 42.0), 0.0)
	_work_table(root, Vector3(9.0, 0.0, 33.0), PI * 0.5)
	_pipe_rack(root, Vector3(68.0, 0.0, 17.0), 0.0)
	_pipe_rack(root, Vector3(46.0, 0.0, 6.0), PI * 0.5)
	_cable_reel(root, Vector3(69.0, 0.0, 25.0), 0.0)
	_cable_reel(root, Vector3(47.0, 0.0, 30.0), 0.0)
	_atrium_canopy(root)
	_pipe_manifold(root)
	_loft_dressing(root)
	_atrium_benches(root)
	_central_planter(root)
	_tower_sorting_line(root)
	_dock_lamp_string(root)
	for pos in [Vector3(9.5, 0.02, 18.0), Vector3(30.0, 0.02, 36.0), Vector3(54.0, 0.02, 12.0), Vector3(11.0, 0.02, 28.0), Vector3(60.0, 0.02, 23.0)]:
		_puddle(root, pos)
	for pos in [Vector3(7.0, 0.02, 12.0), Vector3(24.0, 0.02, 3.0), Vector3(46.0, 0.02, 15.0), Vector3(66.0, 0.02, 31.0)]:
		_grate(root, pos)
	_hazard_border(root, level)


static func _dress_zone(root: Node3D, zone: Dictionary, level: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261126 + int(hash(str(zone.get("id", "")))) % 977
	var id := str(zone.get("id", ""))
	var x0 := float(zone.get("x0", 0.0)); var x1 := float(zone.get("x1", 1.0))
	var y0 := float(zone.get("y0", 0.0)); var y1 := float(zone.get("y1", 1.0))
	var points: Array[Vector2] = [
		Vector2(x0 + 2.0, y0 + 2.0), Vector2(x1 - 2.2, y0 + 2.0),
		Vector2(x0 + 2.2, y1 - 2.2), Vector2(x1 - 2.2, y1 - 2.2)
	]
	for corner in points:
		var pos: Vector2 = corner + Vector2(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.7, 0.7))
		if not _near_special(pos, level):
			_prop(root, pos, id, int(pos.x + pos.y) % 4)
	for i in 3:
		var t := rng.randf_range(0.25, 0.75)
		var pos: Vector2 = Vector2(x0 + 1.6, lerpf(y0, y1, t)) if i % 2 == 0 else Vector2(x1 - 1.6, lerpf(y0, y1, t))
		if not _near_special(pos, level):
			_prop(root, pos, id, i)


static func _near_special(pos: Vector2, level: Dictionary) -> bool:
	var gate: Dictionary = level.get("return_gate", {})
	if pos.distance_to(Vector2(float(gate.get("x", 6.0)), float(gate.get("y", 8.0)))) < 4.8:
		return true
	for entry in level.get("loot", []):
		if str(entry.get("item", "")) == "core":
			if pos.distance_to(Vector2(float(entry.get("x", 0.0)), float(entry.get("y", 0.0)))) < 3.0:
				return true
	return false


static func _prop(root: Node3D, pos: Vector2, zone_id: String, variant: int) -> void:
	match zone_id:
		"atrium", "loft":
			if variant % 2 == 0:
				_small_planter(root, pos)
			else:
				_barrel(root, Vector3(pos.x, 0.0, pos.y), "#B87D5C")
		"pipe", "tower":
			if variant % 2 == 0:
				_barrel(root, Vector3(pos.x, 0.0, pos.y), "#5C8A93")
			else:
				_crate(root, Vector3(pos.x, 0.0, pos.y))
		_:
			if variant % 2 == 0:
				_pallet(root, Vector3(pos.x, 0.0, pos.y))
			else:
				_barrel(root, Vector3(pos.x, 0.0, pos.y), "#C98A62")


static func _barrel(root: Node3D, pos: Vector3, hex: String) -> void:
	PuffMeshKit.cylinder(root, pos + Vector3(0, 0.42, 0), 0.32, 0.84, hex, 10, Vector3.ZERO, 0.0, "Barrel")
	PuffMeshKit.cylinder(root, pos + Vector3(0, 0.22, 0), 0.34, 0.06, "#4B5C54", 10, Vector3.ZERO, 0.0, "BarrelBandA")
	PuffMeshKit.cylinder(root, pos + Vector3(0, 0.62, 0), 0.34, 0.06, "#4B5C54", 10, Vector3.ZERO, 0.0, "BarrelBandB")
	PuffMeshKit.ico(root, pos + Vector3(0, 0.86, 0), 0.09, GOLD, 0.8, "BarrelCap")
	PuffMeshKit.shadow_blob(root, pos + Vector3(0, 0.012, 0), 0.4)


static func _crate(root: Node3D, pos: Vector3) -> void:
	PuffMeshKit.box(root, pos + Vector3(0, 0.32, 0), Vector3(0.7, 0.64, 0.7), "#C69A70", Vector3(0, 18, 0), 0.0, "CrateSmall")
	PuffMeshKit.box(root, pos + Vector3(0, 0.32, 0), Vector3(0.74, 0.06, 0.74), "#8A6F5B", Vector3.ZERO, 0.0, "CrateBand")
	PuffMeshKit.shadow_blob(root, pos + Vector3(0, 0.012, 0), 0.42)


static func _pallet(root: Node3D, pos: Vector3) -> void:
	for i in 3:
		PuffMeshKit.box(root, pos + Vector3(0, 0.08, -0.35 + i * 0.35), Vector3(1.3, 0.1, 0.22), "#B98A5E", Vector3.ZERO, 0.0, "PalletSlat")
	PuffMeshKit.box(root, pos + Vector3(-0.5, 0.02, 0), Vector3(0.18, 0.06, 1.0), "#8A6048", Vector3.ZERO, 0.0, "PalletFoot")
	PuffMeshKit.box(root, pos + Vector3(0.5, 0.02, 0), Vector3(0.18, 0.06, 1.0), "#8A6048", Vector3.ZERO, 0.0, "PalletFoot")
	PuffMeshKit.shadow_blob(root, pos + Vector3(0, 0.006, 0), 0.65)


static func _small_planter(root: Node3D, pos: Vector2) -> void:
	PuffMeshKit.box(root, Vector3(pos.x, 0.28, pos.y), Vector3(1.25, 0.56, 0.7), "#A97155", Vector3.ZERO, 0.0, "SmallPlanter")
	PuffMeshKit.box(root, Vector3(pos.x, 0.56, pos.y), Vector3(1.1, 0.05, 0.56), "#5D4335", Vector3.ZERO, 0.0, "SmallSoil")
	for i in 3:
		var leaf := PuffMeshKit.ico(root, Vector3(pos.x - 0.35 + i * 0.35, 0.74 + (i % 2) * 0.1, pos.y), 0.2, "#78B394", 0.0, "SmallLeaf")
		leaf.scale = Vector3(0.8, 1.4, 0.8)
	PuffMeshKit.shadow_blob(root, Vector3(pos.x, 0.012, pos.y), 0.65)


static func _container_stack(root: Node3D, pos: Vector3, yaw: float) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = yaw
	root.add_child(holder)
	for i in 2:
		PuffMeshKit.box(holder, Vector3(0, 0.7 + i * 1.25, 0), Vector3(2.7, 1.15, 1.55), "#5C7A6D" if i == 0 else "#B88B65", Vector3.ZERO, 0.0, "Container")
		PuffMeshKit.box(holder, Vector3(0, 0.7 + i * 1.25, 0.79), Vector3(2.45, 1.0, 0.04), "#456055", Vector3.ZERO, 0.0, "ContainerDoor")
		PuffMeshKit.box(holder, Vector3(0, 0.7 + i * 1.25, 0.815), Vector3(2.2, 0.05, 0.02), GOLD, Vector3.ZERO, 0.35, "ContainerBand")
	PuffMeshKit.ico(holder, Vector3(-0.8, 2.48, 0), 0.1, GOLD, 1.2, "ContainerLight")
	PuffMeshKit.shadow_blob(holder, Vector3(0, 0.012, 0), 1.8)


static func _work_table(root: Node3D, pos: Vector3, yaw: float) -> void:
	var holder := Node3D.new(); holder.position = pos; holder.rotation.y = yaw; root.add_child(holder)
	PuffMeshKit.box(holder, Vector3(0, 0.48, 0), Vector3(2.0, 0.12, 0.85), CREAM, Vector3.ZERO, 0.0, "TableTop")
	for x in [-0.75, 0.75]:
		for z in [-0.28, 0.28]:
			PuffMeshKit.box(holder, Vector3(x, 0.24, z), Vector3(0.08, 0.48, 0.08), "#8A6F5B", Vector3.ZERO, 0.0, "TableLeg")
	PuffMeshKit.cylinder(holder, Vector3(-0.45, 0.6, 0), 0.12, 0.16, "#F7B2D9", 8, Vector3.ZERO, 0.2, "Mug")
	PuffMeshKit.ico(holder, Vector3(0.35, 0.6, 0), 0.13, MINT, 1.0, "Sample")
	PuffMeshKit.shadow_blob(holder, Vector3(0, 0.012, 0), 1.2)


static func _pipe_rack(root: Node3D, pos: Vector3, yaw: float) -> void:
	var holder := Node3D.new(); holder.position = pos; holder.rotation.y = yaw; root.add_child(holder)
	for i in 3:
		PuffMeshKit.cylinder(holder, Vector3(0, 0.28 + i * 0.28, -0.55 + i * 0.55), 0.16, 3.0, PIPE, 8, Vector3(0, 0, 90), 0.0, "RackPipe")
	PuffMeshKit.box(holder, Vector3(-1.25, 0.5, 0), Vector3(0.12, 1.0, 1.8), "#4C6B72", Vector3.ZERO, 0.0, "RackPost")
	PuffMeshKit.box(holder, Vector3(1.25, 0.5, 0), Vector3(0.12, 1.0, 1.8), "#4C6B72", Vector3.ZERO, 0.0, "RackPost")
	PuffMeshKit.shadow_blob(holder, Vector3(0, 0.012, 0), 1.6)


static func _cable_reel(root: Node3D, pos: Vector3, yaw: float) -> void:
	var holder := Node3D.new(); holder.position = pos; holder.rotation.y = yaw; root.add_child(holder)
	PuffMeshKit.cylinder(holder, Vector3(0, 0.45, 0), 0.9, 0.3, "#B98A5E", 14, Vector3(90, 0, 0), 0.0, "Reel")
	PuffMeshKit.cylinder(holder, Vector3(0, 0.45, 0), 0.3, 0.9, "#4C6B72", 10, Vector3(90, 0, 0), 0.0, "ReelHub")
	PuffMeshKit.shadow_blob(holder, Vector3(0, 0.012, 0), 1.1)


static func _puddle(root: Node3D, pos: Vector3) -> void:
	var puddle := PuffMeshKit.cylinder(root, pos, 0.9, 0.015, MINT, 12, Vector3.ZERO, 0.0, "Puddle")
	puddle.scale = Vector3(1.6, 1.0, 0.8)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.83, 0.78, 0.22)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puddle.material_override = mat


static func _grate(root: Node3D, pos: Vector3) -> void:
	PuffMeshKit.box(root, pos + Vector3(0, 0.02, 0), Vector3(1.5, 0.04, 1.1), "#3F5557", Vector3.ZERO, 0.0, "Grate")
	for i in 5:
		PuffMeshKit.box(root, pos + Vector3(-0.55 + i * 0.28, 0.05, 0), Vector3(0.07, 0.03, 0.95), "#A7B8B2", Vector3.ZERO, 0.0, "GrateBar")


static func _hazard_border(root: Node3D, level: Dictionary) -> void:
	for zone in level.get("zones", []):
		var x0 := float(zone.get("x0", 0.0)); var x1 := float(zone.get("x1", 1.0))
		var y0 := float(zone.get("y0", 0.0)); var y1 := float(zone.get("y1", 1.0))
		var accent := str(zone.get("accent", GOLD))
		PuffMeshKit.box(root, Vector3((x0 + x1) * 0.5, 0.012, y0 + 0.55), Vector3(maxf(1.0, x1 - x0 - 1.5), 0.01, 0.09), accent, Vector3.ZERO, 0.2, "ZoneStripeS")
		PuffMeshKit.box(root, Vector3((x0 + x1) * 0.5, 0.012, y1 - 0.55), Vector3(maxf(1.0, x1 - x0 - 1.5), 0.01, 0.09), accent, Vector3.ZERO, 0.2, "ZoneStripeN")


static func _atrium_canopy(root: Node3D) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.9, 0.8, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.2
	glass.metallic = 0.05
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(8.6, 0.05, 8.6)
	var roof := MeshInstance3D.new()
	roof.mesh = roof_mesh
	roof.material_override = glass
	roof.position = Vector3(30.0, 2.6, 22.0)
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(roof)
	for z in [-4.3, 4.3]:
		PuffMeshKit.box(root, Vector3(30.0, 2.62, 22.0 + z), Vector3(8.8, 0.08, 0.1), "#3F6D60", Vector3.ZERO, 0.0, "CanopyBeam")
	for x in [-4.3, 4.3]:
		PuffMeshKit.box(root, Vector3(30.0 + x, 2.62, 22.0), Vector3(0.1, 0.08, 8.8), "#3F6D60", Vector3.ZERO, 0.0, "CanopyBeam")
	for x in [-2.2, 2.2]:
		PuffMeshKit.box(root, Vector3(30.0 + x, 2.64, 22.0), Vector3(0.06, 0.06, 8.6), "#4F806F", Vector3.ZERO, 0.0, "CanopyCross")
	for x in [-4.15, 4.15]:
		for z in [-4.15, 4.15]:
			PuffMeshKit.box(root, Vector3(30.0 + x, 1.3, 22.0 + z), Vector3(0.12, 2.6, 0.12), "#3A6258", Vector3.ZERO, 0.0, "CanopyPost")
	PuffMeshKit.ico(root, Vector3(30.0, 2.9, 22.0), 0.13, GOLD, 1.4, "CanopyLight")


static func _pipe_manifold(root: Node3D) -> void:
	var base := Vector3(61.5, 0.0, 16.8)
	PuffMeshKit.box(root, base + Vector3(0, 0.16, 0), Vector3(4.6, 0.32, 2.0), "#3B565C", Vector3.ZERO, 0.0, "ManifoldBase")
	for i in 3:
		PuffMeshKit.cylinder(root, base + Vector3(0, 0.65 + i * 0.55, -0.55 + i * 0.55), 0.18, 4.2, PIPE, 9, Vector3(0, 0, 90), 0.0, "ManifoldPipe")
	PuffMeshKit.cylinder(root, base + Vector3(1.6, 0.55, 0), 0.75, 0.16, "#C7D6D6", 16, Vector3(90, 0, 0), 0.0, "ManifoldWheel")
	PuffMeshKit.cylinder(root, base + Vector3(1.6, 0.55, 0.1), 0.28, 0.08, "#4C6B72", 12, Vector3(90, 0, 0), 0.0, "ManifoldHub")
	PuffMeshKit.ico(root, base + Vector3(-1.4, 2.45, 0), 0.12, GOLD, 1.6, "ManifoldLamp")
	PuffMeshKit.shadow_blob(root, base + Vector3(0, 0.012, 0), 2.2)


static func _loft_dressing(root: Node3D) -> void:
	# 地毯
	var rug := PuffMeshKit.box(root, Vector3(9.0, 0.04, 34.0), Vector3(5.4, 0.02, 3.6), "#C98B78", Vector3.ZERO, 0.0, "LoftRug")
	var rug2 := PuffMeshKit.box(root, Vector3(9.0, 0.05, 34.0), Vector3(4.6, 0.015, 2.8), "#E7C5A8", Vector3.ZERO, 0.0, "LoftRugInner")
	rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rug2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 西墙货架
	PuffMeshKit.box(root, Vector3(2.0, 0.9, 33.0), Vector3(0.55, 1.8, 4.0), "#5A6B60", Vector3.ZERO, 0.0, "LoftShelf")
	for i in 3:
		PuffMeshKit.box(root, Vector3(1.68, 0.35 + i * 0.5, 33.0), Vector3(0.08, 0.06, 3.6), "#C69A70", Vector3.ZERO, 0.0, "LoftShelfPlank")
	# 旧沙发角落
	PuffMeshKit.box(root, Vector3(13.5, 0.38, 45.0), Vector3(2.4, 0.55, 1.0), "#7FAE9A", Vector3.ZERO, 0.0, "LoftSofa")
	PuffMeshKit.box(root, Vector3(13.5, 0.72, 45.35), Vector3(2.4, 0.5, 0.25), "#A8C7B5", Vector3.ZERO, 0.0, "SofaBack")


static func _central_planter(root: Node3D) -> void:
	var holder := Node3D.new()
	holder.position = Vector3(30.0, 0.0, 23.4)
	root.add_child(holder)
	PuffMeshKit.cylinder(holder, Vector3(0, 0.18, 0), 1.22, 0.36, "#8A6048", 20, Vector3.ZERO, 0.0, "RoundPlanterBase")
	PuffMeshKit.cylinder(holder, Vector3(0, 0.37, 0), 1.34, 0.12, "#B87D5C", 20, Vector3.ZERO, 0.0, "RoundPlanterRim")
	PuffMeshKit.cylinder(holder, Vector3(0, 0.43, 0), 1.12, 0.06, "#5D4335", 20, Vector3.ZERO, 0.0, "RoundPlanterSoil")
	for i in 3:
		var a := TAU * float(i) / 3.0 + 0.4
		var leaf := PuffMeshKit.ico(holder, Vector3(cos(a) * 0.55, 0.72, sin(a) * 0.55), 0.32, "#5E9F7F" if i % 2 == 0 else "#88C09A", 0.0, "RoundLeaf")
		leaf.scale = Vector3(0.9, 1.5, 0.9)
		leaf.rotation_degrees = Vector3(0, rad_to_deg(a), -8)
		PuffMeshKit.ico(holder, Vector3(cos(a) * 0.52, 0.92, sin(a) * 0.52), 0.09, ["#F7B2D9", "#FFD166", "#F06B52"][i], 0.3, "RoundFlower")
	PuffMeshKit.cylinder(holder, Vector3(0, 0.48, 0), 0.28, 0.04, "#7FC9B8", 16, Vector3.ZERO, 0.5, "PlanterWater")
	PuffMeshKit.shadow_blob(holder, Vector3(0, 0.012, 0.2), 1.5)


static func _atrium_benches(root: Node3D) -> void:
	for data in [{"x": 22.8, "z": 16.0, "yaw": 0.0}, {"x": 37.2, "z": 16.0, "yaw": 180.0}]:
		var holder := Node3D.new()
		holder.position = Vector3(float(data["x"]), 0.0, float(data["z"]))
		holder.rotation.y = deg_to_rad(float(data["yaw"]))
		root.add_child(holder)
		PuffMeshKit.box(holder, Vector3(0, 0.46, 0), Vector3(2.0, 0.13, 0.58), "#D9B56A", Vector3.ZERO, 0.0, "BenchSeat")
		PuffMeshKit.box(holder, Vector3(0, 0.72, 0.29), Vector3(2.0, 0.42, 0.1), "#B98A5E", Vector3.ZERO, 0.0, "BenchBack")
		for x in [-0.78, 0.78]:
			for z in [-0.2, 0.2]:
				PuffMeshKit.box(holder, Vector3(x, 0.23, z), Vector3(0.1, 0.46, 0.1), "#4C6B62", Vector3.ZERO, 0.0, "BenchLeg")
		PuffMeshKit.shadow_blob(holder, Vector3(0, 0.012, 0.12), 1.1)


static func _tower_sorting_line(root: Node3D) -> void:
	var holder := Node3D.new()
	holder.position = Vector3(57.0, 0.0, 29.0)
	root.add_child(holder)
	PuffMeshKit.box(holder, Vector3(0, 0.22, 0), Vector3(11.0, 0.22, 1.45), "#3B565C", Vector3.ZERO, 0.0, "SortingBelt")
	for i in 9:
		PuffMeshKit.cylinder(holder, Vector3(-4.6 + i * 1.15, 0.34, 0), 0.17, 1.3, "#7A9AA6", 8, Vector3(90, 0, 0), 0.0, "BeltRoller")
	for i in 4:
		PuffMeshKit.box(holder, Vector3(-3.6 + i * 2.4, 0.55, 0.1), Vector3(0.55, 0.4, 0.55), ["#C69A70", "#5E9F8A", "#B88B65", "#7A9AA6"][i], Vector3(0, 12 * i, 0), 0.0, "SortingCrate")
	for x in [-5.2, 5.2]:
		PuffMeshKit.box(holder, Vector3(x, 0.45, 0), Vector3(0.16, 0.9, 1.6), "#27423F", Vector3.ZERO, 0.0, "BeltPost")
	PuffMeshKit.box(holder, Vector3(0, 0.05, 0.82), Vector3(10.2, 0.02, 0.08), GOLD, Vector3.ZERO, 0.35, "BeltStripe")
	PuffMeshKit.shadow_blob(holder, Vector3(0, 0.012, 0.1), 2.8)


static func _dock_lamp_string(root: Node3D) -> void:
	for x in [2.6, 15.8]:
		PuffMeshKit.cylinder(root, Vector3(x, 1.3, 14.5), 0.045, 2.6, "#4C6B62", 5, Vector3.ZERO, 0.0, "StringPole")
	PuffMeshKit.box_between(root, Vector3(2.6, 2.55, 14.5), Vector3(15.8, 2.55, 14.5), 0.015, "#3A4B45", 0.0, "StringWire")
	for i in 5:
		var x := lerpf(2.6, 15.8, (float(i) + 0.5) / 5.0)
		PuffMeshKit.ico(root, Vector3(x, 2.47, 14.5), 0.07, GOLD, 1.6, "StringLamp")
