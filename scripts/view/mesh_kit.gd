class_name PuffMeshKit
extends RefCounted

# 原创 low-poly 几何与材质工具。所有模型都由基础体组合，不依赖第三方资产。

const PHI := 1.61803398875
static var _materials: Dictionary = {}
static var _meshes: Dictionary = {}
static var _box_meshes: Dictionary = {}
static var _quad_meshes: Dictionary = {}
static var _hero_materials: Dictionary = {}


static func color_of(hex: String, fallback: Color = Color.WHITE) -> Color:
	return Color.from_string(hex, fallback)


static func _quantized_color(col: Color) -> Color:
	# 8 级量化足以合并低模场景里肉眼难分的色差，显著减少材质变体。
	return Color(roundf(col.r * 7.0) / 7.0, roundf(col.g * 7.0) / 7.0, roundf(col.b * 7.0) / 7.0, col.a)


static func material(hex: String, emission: float = 0.0, transparent: bool = false, unshaded: bool = false, family: String = "painted") -> StandardMaterial3D:
	var color_key := _quantized_color(color_of(hex)).to_html(false)
	var key := "%s|%.3f|%s|%s|%s" % [color_key, emission, transparent, unshaded, family]
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	var col := color_of(hex)
	mat.albedo_color = col
	match family:
		"metal":
			mat.roughness = 0.52
			mat.metallic = 0.34
			mat.metallic_specular = 0.42
		"fabric":
			mat.roughness = 0.94
			mat.metallic = 0.0
			mat.metallic_specular = 0.12
		"glass":
			mat.roughness = 0.2
			mat.metallic = 0.08
			mat.metallic_specular = 0.55
		"rubber":
			mat.roughness = 0.9
			mat.metallic = 0.0
			mat.metallic_specular = 0.1
		_:
			mat.roughness = 0.7
			mat.metallic = 0.12
			mat.metallic_specular = 0.3
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = col.a if col.a < 1.0 else 0.55
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = emission
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.set_meta("base_hex", hex)
	_materials[key] = mat
	return mat


static func tinted_material(hex: String) -> StandardMaterial3D:
	return material(hex)


static func metal(hex: String, emission: float = 0.0) -> StandardMaterial3D:
	return material(hex, emission, false, false, "metal")


static func fabric(hex: String, emission: float = 0.0) -> StandardMaterial3D:
	return material(hex, emission, false, false, "fabric")


static func glass(hex: String, emission: float = 0.0) -> StandardMaterial3D:
	return material(hex, emission, false, false, "glass")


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
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius * 0.9
	mesh.height = 0.02
	mesh.radial_segments = 12
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.2, 0.18, 0.25)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override = mat
	node.position = pos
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
		var hex := str(original.get_meta("base_hex", "#FFFFFF"))
		var energy := 0.0
		if original.emission_enabled:
			energy = maxf(0.1, original.emission_energy_multiplier * 0.5)
		mesh.material_override = hero_material(hex, energy)


static func batch_static_meshes(root: Node3D, minimum_instances: int = 3) -> int:
	# 只合批完全静态、同网格同材质的重复件；透明、带动画引用和带子节点的网格保持原样。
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
		var key := "%d|%d" % [mesh.mesh.get_instance_id(), mat.get_instance_id()]
		if not groups.has(key):
			groups[key] = {"mesh": mesh.mesh, "material": mat, "nodes": []}
		(groups[key] as Dictionary)["nodes"].append(mesh)
	var batched := 0
	for key in groups:
		var group: Dictionary = groups[key]
		var nodes: Array = group["nodes"]
		if nodes.size() < minimum_instances:
			continue
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = group["mesh"]
		multi.instance_count = nodes.size()
		for i in nodes.size():
			var mesh := nodes[i] as MeshInstance3D
			multi.set_instance_transform(i, root.global_transform.affine_inverse() * mesh.global_transform)
		var instance := MultiMeshInstance3D.new()
		instance.name = "StaticBatch_%d" % batched
		instance.multimesh = multi
		instance.material_override = group["material"]
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(instance)
		for mesh in nodes:
			mesh.get_parent().remove_child(mesh)
			mesh.free()
		batched += nodes.size()
	return batched


static func clear_children(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()
