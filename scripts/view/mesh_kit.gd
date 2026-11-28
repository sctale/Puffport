class_name PuffMeshKit
extends RefCounted

# 原创 low-poly 几何与材质工具。所有模型都由基础体组合，不依赖第三方资产。

const PHI := 1.61803398875
static var _materials: Dictionary = {}
static var _meshes: Dictionary = {}
static var _box_meshes: Dictionary = {}
static var _quad_meshes: Dictionary = {}
static var _hero_materials: Dictionary = {}
static var _shadow_material: StandardMaterial3D
static var _shadow_meshes: Dictionary = {}
static var _overlay_materials: Dictionary = {}
static var last_batch_count := 0
static var last_batched_instances := 0
static var last_static_draw_calls := 0
const SHADOW_GROUND_DIR := Vector3(0.530, 0.0, -0.848)
const CONTACT_STRETCH := 1.65


static func color_of(hex: String, fallback: Color = Color.WHITE) -> Color:
	return Color.from_string(hex, fallback)


static func _quantized_color(col: Color) -> Color:
	# 6 级量化足以合并低模场景里肉眼难分的色差，显著减少材质变体。
	return Color(roundf(col.r * 5.0) / 5.0, roundf(col.g * 5.0) / 5.0, roundf(col.b * 5.0) / 5.0, col.a)


static func material(hex: String, emission: float = 0.0, transparent: bool = false, unshaded: bool = false, family: String = "painted") -> StandardMaterial3D:
	var color_key := _quantized_color(color_of(hex)).to_html(false)
	var key := "%s|%.3f|%s|%s|%s" % [color_key, emission, transparent, unshaded, family]
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	var col := color_of(hex)
	mat.albedo_color = col
	# 材质参数以设计 token 为单一来源，family 同时供 heroify 保留语义。
	var preset: Dictionary = PuffDesignTokens.material(family)
	mat.roughness = float(preset.get("roughness", 0.7))
	mat.metallic = float(preset.get("metallic", 0.12))
	mat.metallic_specular = float(preset.get("specular", 0.3))
	mat.set_meta("family", family)
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = col.a if col.a < 1.0 else 0.55
		# 封闭透明壳只画外侧，避免玻璃正反面重复叠加。
		mat.cull_mode = BaseMaterial3D.CULL_BACK
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = emission
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.set_meta("base_hex", hex)
	_materials[key] = mat
	return mat


static func overlay_material(hex: String, alpha: float = 1.0) -> StandardMaterial3D:
	# HUD 感的 3D 血条/标记共用材质；不再每台机器人新建两份。
	var col := color_of(hex)
	col.a = alpha
	var key := "%s|%.3f" % [_quantized_color(col).to_html(false), alpha]
	if _overlay_materials.has(key):
		return _overlay_materials[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	_overlay_materials[key] = mat
	return mat


static func tinted_material(hex: String) -> StandardMaterial3D:
	return material(hex)


static func metal(hex: String, emission: float = 0.0) -> StandardMaterial3D:
	return material(hex, emission, false, false, "metal")


static func fabric(hex: String, emission: float = 0.0) -> StandardMaterial3D:
	return material(hex, emission, false, false, "fabric")


static func glass(hex: String, emission: float = 0.0) -> StandardMaterial3D:
	return material(hex, emission, true, false, "glass")


static func rubber(hex: String, emission: float = 0.0) -> StandardMaterial3D:
	return material(hex, emission, false, false, "rubber")


static func _finish(mesh: ArrayMesh, mat: StandardMaterial3D) -> ArrayMesh:
	mesh.surface_set_material(0, mat)
	return mesh


static func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, center: Vector3 = Vector3.ZERO) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var midpoint := (a + b + c) / 3.0
	if normal.dot(midpoint - center) < 0.0:
		var tmp := b
		b = c
		c = tmp
		normal = -normal
	st.set_normal(normal)
	st.add_vertex(a)
	st.set_normal(normal)
	st.add_vertex(b)
	st.set_normal(normal)
	st.add_vertex(c)


static func ico_mesh(radius: float = 0.5) -> ArrayMesh:
	var key := "ico|%.4f" % radius
	if _meshes.has(key):
		return _meshes[key]
	var verts: Array[Vector3] = [
		Vector3(-1, PHI, 0), Vector3(1, PHI, 0), Vector3(-1, -PHI, 0), Vector3(1, -PHI, 0),
		Vector3(0, -1, PHI), Vector3(0, 1, PHI), Vector3(0, -1, -PHI), Vector3(0, 1, -PHI),
		Vector3(PHI, 0, -1), Vector3(PHI, 0, 1), Vector3(-PHI, 0, -1), Vector3(-PHI, 0, 1)
	]
	for i in verts.size():
		verts[i] = verts[i].normalized() * radius
	var faces: Array = [
		[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11],
		[1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in faces:
		_add_tri(st, verts[face[0]], verts[face[1]], verts[face[2]])
	var mesh := st.commit() as ArrayMesh
	_meshes[key] = mesh
	return mesh


static func faceted_cylinder(radius: float, height: float, sides: int = 8) -> ArrayMesh:
	var key := "cyl|%.4f|%.4f|%d" % [radius, height, sides]
	if _meshes.has(key):
		return _meshes[key]
	var top_ring: Array[Vector3] = []
	var bottom_ring: Array[Vector3] = []
	for i in sides:
		var angle := TAU * float(i) / float(sides)
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		top_ring.append(dir * radius + Vector3(0, height * 0.5, 0))
		bottom_ring.append(dir * radius + Vector3(0, -height * 0.5, 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in sides:
		var n := (i + 1) % sides
		_add_tri(st, bottom_ring[i], bottom_ring[n], top_ring[n])
		_add_tri(st, bottom_ring[i], top_ring[n], top_ring[i])
		_add_tri(st, Vector3(0, height * 0.5, 0), top_ring[i], top_ring[n])
		_add_tri(st, Vector3(0, -height * 0.5, 0), bottom_ring[n], bottom_ring[i])
	var mesh := st.commit() as ArrayMesh
	_meshes[key] = mesh
	return mesh


static func faceted_cone(radius: float, height: float, sides: int = 7) -> ArrayMesh:
	var key := "cone|%.4f|%.4f|%d" % [radius, height, sides]
	if _meshes.has(key):
		return _meshes[key]
	var apex := Vector3(0, height * 0.5, 0)
	var base_center := Vector3(0, -height * 0.5, 0)
	var ring: Array[Vector3] = []
	for i in sides:
		var angle := TAU * float(i) / float(sides)
		ring.append(Vector3(cos(angle) * radius, -height * 0.5, sin(angle) * radius))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in sides:
		var n := (i + 1) % sides
		_add_tri(st, ring[i], ring[n], apex, Vector3(0, 0, 0))
		_add_tri(st, base_center, ring[n], ring[i])
	var mesh := st.commit() as ArrayMesh
	_meshes[key] = mesh
	return mesh


static func box_mesh(size: Vector3) -> BoxMesh:
	var key := "%.3f|%.3f|%.3f" % [size.x, size.y, size.z]
	if _box_meshes.has(key):
		return _box_meshes[key] as BoxMesh
	var mesh := BoxMesh.new()
	mesh.size = size
	_box_meshes[key] = mesh
	return mesh


static func shield_mesh() -> ArrayMesh:
	var key := "shield_wedge_v1"
	if _meshes.has(key):
		return _meshes[key]
	# 前窄后宽的斜面装甲，替代独立 1.5 m 薄板。
	var verts: Array[Vector3] = [
		Vector3(-0.10, -0.45, -0.52), Vector3(-0.10, 0.45, -0.52),
		Vector3(-0.10, 0.45, 0.52), Vector3(-0.10, -0.45, 0.52),
		Vector3(0.12, -0.30, -0.42), Vector3(0.12, 0.30, -0.42),
		Vector3(0.12, 0.30, 0.42), Vector3(0.12, -0.30, 0.42)
	]
	var faces: Array = [
		[0, 2, 1], [0, 3, 2], [4, 5, 6], [4, 6, 7],
		[0, 1, 5], [0, 5, 4], [3, 7, 6], [3, 6, 2],
		[1, 2, 6], [1, 6, 5], [0, 4, 7], [0, 7, 3]
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in faces:
		_add_tri(st, verts[face[0]], verts[face[1]], verts[face[2]])
	var mesh := st.commit() as ArrayMesh
	_meshes[key] = mesh
	return mesh


static func quad_mesh(size: Vector2) -> QuadMesh:
	var key := "%.3f|%.3f" % [size.x, size.y]
	if _quad_meshes.has(key):
		return _quad_meshes[key] as QuadMesh
	var mesh := QuadMesh.new()
	mesh.size = size
	_quad_meshes[key] = mesh
	return mesh


static func multimesh_boxes(parent: Node3D, transforms: Array[Transform3D], hex: String, emission: float = 0.0, name: String = "BoxBatch") -> MultiMeshInstance3D:
	if transforms.is_empty():
		return null
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = box_mesh(Vector3.ONE)
	multi.instance_count = transforms.size()
	for i in transforms.size():
		multi.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.name = name
	node.multimesh = multi
	node.material_override = material(hex, emission)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


static func make_mesh_instance(mesh: Mesh, mat: StandardMaterial3D, name: String = "Mesh") -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = name
	node.mesh = mesh
	node.material_override = mat
	return node


static func box(parent: Node3D, pos: Vector3, size: Vector3, hex: String, rot: Vector3 = Vector3.ZERO, emission: float = 0.0, name: String = "Box") -> MeshInstance3D:
	var node := make_mesh_instance(box_mesh(size), material(hex, emission), name)
	node.position = pos
	node.rotation_degrees = rot
	parent.add_child(node)
	return node


static func cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, hex: String, sides: int = 8, rot: Vector3 = Vector3.ZERO, emission: float = 0.0, name: String = "Cylinder") -> MeshInstance3D:
	var node := make_mesh_instance(faceted_cylinder(radius, height, sides), material(hex, emission), name)
	node.position = pos
	node.rotation_degrees = rot
	parent.add_child(node)
	return node


static func cone(parent: Node3D, pos: Vector3, radius: float, height: float, hex: String, sides: int = 7, rot: Vector3 = Vector3.ZERO, emission: float = 0.0, name: String = "Cone") -> MeshInstance3D:
	var node := make_mesh_instance(faceted_cone(radius, height, sides), material(hex, emission), name)
	node.position = pos
	node.rotation_degrees = rot
	parent.add_child(node)
	return node


static func ico(parent: Node3D, pos: Vector3, radius: float, hex: String, emission: float = 0.0, name: String = "Ico") -> MeshInstance3D:
	var node := make_mesh_instance(ico_mesh(radius), material(hex, emission), name)
	node.position = pos
	parent.add_child(node)
	return node


static func sphere(parent: Node3D, pos: Vector3, radius: float, hex: String, radial: int = 8, rings: int = 4, emission: float = 0.0, name: String = "Sphere") -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = radial
	mesh.rings = rings
	var node := make_mesh_instance(mesh, material(hex, emission), name)
	node.position = pos
	parent.add_child(node)
	return node


static func capsule(parent: Node3D, pos: Vector3, radius: float, height: float, hex: String, rot: Vector3 = Vector3.ZERO, emission: float = 0.0, name: String = "Capsule") -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 3
	var node := make_mesh_instance(mesh, material(hex, emission), name)
	node.position = pos
	node.rotation_degrees = rot
	parent.add_child(node)
	return node


static func quad(parent: Node3D, pos: Vector3, size: Vector2, hex: String, unshaded: bool = true, transparent: bool = true, name: String = "Quad") -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = name
	node.mesh = quad_mesh(size)
	var mat := material(hex, 0.0, transparent, unshaded)
	node.material_override = mat
	node.position = pos
	parent.add_child(node)
	return node


static func box_between(parent: Node3D, a: Vector3, b: Vector3, thickness: float, hex: String, emission: float = 0.0, name: String = "Beam") -> MeshInstance3D:
	var delta := b - a
	var length := delta.length()
	if length <= 0.001:
		return null
	var node := make_mesh_instance(box_mesh(Vector3(thickness, thickness, length)), material(hex, emission), name)
	node.position = (a + b) * 0.5
	var up := Vector3.UP
	if absf(delta.normalized().dot(up)) > 0.999:
		up = Vector3.RIGHT
	node.basis = Basis.looking_at(delta.normalized(), up)
	parent.add_child(node)
	return node


static func label3d(parent: Node3D, text: String, pos: Vector3, size: int, hex: String, outline: bool = true, font: Font = null) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position = pos
	label.font_size = size
	label.pixel_size = 0.005
	label.modulate = color_of(hex)
	label.outline_modulate = Color(0.08, 0.16, 0.17, 0.9) if outline else Color.TRANSPARENT
	label.outline_size = 8 if outline else 0
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.no_depth_test = false
	if font != null:
		label.font = font
	parent.add_child(label)
	return label


static func shadow_blob(parent: Node3D, pos: Vector3, radius: float) -> MeshInstance3D:
	# 几何按半径缓存，材质全场景共用；长轴始终跟随太阳水平投影。
	var key := "blob|%.3f" % radius
	var mesh: CylinderMesh
	if _shadow_meshes.has(key):
		mesh = _shadow_meshes[key]
	else:
		mesh = CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius * 0.9
		mesh.height = 0.02
		mesh.radial_segments = 12
		_shadow_meshes[key] = mesh
	if _shadow_material == null:
		_shadow_material = StandardMaterial3D.new()
		_shadow_material.albedo_color = Color(0.12, 0.2, 0.18, 0.25)
		_shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var node := MeshInstance3D.new()
	node.name = "ContactShadow"
	node.mesh = mesh
	node.material_override = _shadow_material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.scale = Vector3(1.0, 1.0, CONTACT_STRETCH)
	node.rotation.y = atan2(SHADOW_GROUND_DIR.x, SHADOW_GROUND_DIR.z)
	node.position = pos + SHADOW_GROUND_DIR * radius * (CONTACT_STRETCH - 1.0) * 0.22
	parent.add_child(node)
	return node


static func hero_material(hex: String, emission: float = 0.0) -> StandardMaterial3D:
	var color_key := _quantized_color(color_of(hex)).to_html(false)
	var key := "hero|%s|%.3f" % [color_key, emission]
	if _hero_materials.has(key):
		return _hero_materials[key]
	var mat := StandardMaterial3D.new()
	var col := color_of(hex)
	mat.albedo_color = col
	mat.roughness = 0.68
	mat.metallic = 0.08
	mat.metallic_specular = 0.4
	mat.rim_enabled = true
	mat.rim = 0.28
	mat.rim_tint = 0.38
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = emission * 0.6
	mat.set_meta("base_hex", hex)
	mat.set_meta("heroified", true)
	_hero_materials[key] = mat
	return mat


static func heroify(root: Node) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var original := mesh.material_override as StandardMaterial3D
		if original == null or original.get_meta("heroified", false):
			continue
		if original.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		if original.cull_mode == BaseMaterial3D.CULL_DISABLED:
			continue
		# 已有材质语义直接保留，不能把金属、织物、玻璃统一改成塑料英雄材质。
		if str(original.get_meta("family", "painted")) != "painted":
			continue
		var hex := str(original.get_meta("base_hex", "#FFFFFF"))
		var energy := 0.0
		if original.emission_enabled:
			energy = maxf(0.1, original.emission_energy_multiplier * 0.5)
		mesh.material_override = hero_material(hex, energy)


static func batch_static_meshes(root: Node3D, minimum_instances: int = 3) -> int:
	# 静态盒体统一归一到单位立方体；尺寸进实例 transform，同材质墙/箱/地贴可合批。
	last_batch_count = 0
	last_batched_instances = 0
	last_static_draw_calls = 0
	var groups: Dictionary = {}
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null or mesh.get_child_count() > 0:
			continue
		var mat := mesh.material_override as StandardMaterial3D
		if mat == null:
			mat = mesh.mesh.surface_get_material(0) as StandardMaterial3D
		if mat == null or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var is_box := mesh.mesh is BoxMesh
		var mesh_id := 0 if is_box else mesh.mesh.get_instance_id()
		var key := "%d|%d|%d" % [mesh_id, mat.get_instance_id(), mesh.cast_shadow]
		if not groups.has(key):
			groups[key] = {"mesh": mesh.mesh, "material": mat, "nodes": [], "box": is_box, "shadow": mesh.cast_shadow}
		(groups[key] as Dictionary)["nodes"].append(mesh)
	var batched := 0
	for key in groups:
		var group: Dictionary = groups[key]
		var nodes: Array = group["nodes"]
		if nodes.size() < minimum_instances:
			continue
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = box_mesh(Vector3.ONE) if group["box"] else group["mesh"]
		multi.instance_count = nodes.size()
		for i in nodes.size():
			var mesh := nodes[i] as MeshInstance3D
			var transform := root.global_transform.affine_inverse() * mesh.global_transform
			if group["box"]:
				transform = transform * Transform3D(Basis.from_scale((mesh.mesh as BoxMesh).size), Vector3.ZERO)
			multi.set_instance_transform(i, transform)
		var instance := MultiMeshInstance3D.new()
		instance.name = "StaticBatch_%d" % last_batch_count
		instance.multimesh = multi
		instance.material_override = group["material"]
		instance.cast_shadow = int(group["shadow"])
		root.add_child(instance)
		for mesh in nodes:
			mesh.get_parent().remove_child(mesh)
			mesh.free()
		batched += nodes.size()
		last_batch_count += 1
	last_batched_instances = batched
	last_static_draw_calls = last_batch_count
	return batched


static func clear_children(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()
