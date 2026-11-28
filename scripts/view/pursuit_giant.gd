class_name PuffPursuitGiant
extends Node3D

# 原创“回收巨像”：一台漂浮的港口大扫除吊舱。
# 只做追逐压力与构图，不参与碰撞，也不是可攻击单位。

const RUST := "#B85C43"
const RUST_DARK := "#7E3D33"
const CREAM := "#FFE9C2"
const TEAL_DARK := "#1D3C43"
const GOLD := "#FFC24A"
const MINT := "#7FE3D4"

var body_root: Node3D
var hull: MeshInstance3D
var _occlusion_outline: MeshInstance3D
var _body_meshes: Array[MeshInstance3D] = []
var _body_visibility: Dictionary = {}
var claw: Node3D
var beacon: Node3D
var eye_glow: MeshInstance3D
var ground_root: Node3D
var follow_dir := Vector2.RIGHT
var search_disc: MeshInstance3D
var jets: Array[MeshInstance3D] = []
var bob_time := 0.0
var was_active := false
var _camera: Camera3D
var _player_rig: Node3D


func _ready() -> void:
	_build()
	visible = false


func _build() -> void:
	body_root = Node3D.new()
	body_root.name = "Body"
	add_child(body_root)
	# 长条回收舱
	hull = PuffMeshKit.cylinder(body_root, Vector3.ZERO, 1.42, 4.8, RUST, 10, Vector3(0, 0, 90), 0.0, "Hull")
	hull.scale = Vector3(1.0, 0.9, 0.88)
	PuffMeshKit.ico(body_root, Vector3(2.28, 0.0, 0), 1.24, RUST, 0.0, "Nose")
	PuffMeshKit.ico(body_root, Vector3(-2.28, 0.0, 0), 1.1, RUST_DARK, 0.0, "Tail")
	PuffMeshKit.box(body_root, Vector3(0.2, -0.72, 0), Vector3(4.0, 0.5, 1.7), TEAL_DARK, Vector3.ZERO, 0.0, "Belly")
	PuffMeshKit.box(body_root, Vector3(-0.3, 0.16, 1.22), Vector3(3.2, 0.18, 0.06), CREAM, Vector3.ZERO, 0.0, "SideStripe")
	# 侧舷警示条
	for i in 3:
		PuffMeshKit.box(body_root, Vector3(-1.2 + i * 1.0, -0.18, 1.24), Vector3(0.36, 0.16, 0.04), GOLD, Vector3(0, 0, 18), 0.25, "WarningStripe")
	# 侧舷回收标志：让“回收”身份一眼看懂，不再依赖会被 HUD 压住的 3D 文字。
	PuffMeshKit.cylinder(body_root, Vector3(-0.8, 0.28, 1.3), 0.42, 0.04, "#173C46", 16, Vector3(90, 0, 0), 0.0, "RecycleBadge")
	for i in 3:
		var angle := TAU * float(i) / 3.0 - PI * 0.5
		var cx := -0.8 + cos(angle) * 0.18
		var cy := 0.28 + sin(angle) * 0.18
		PuffMeshKit.box(body_root, Vector3(cx, cy, 1.335), Vector3(0.22, 0.055, 0.025), CREAM, Vector3(0, 0, rad_to_deg(angle) + 28.0), 0.5, "RecycleArrow")
	# 两只大眼 + 眉檐 + 格栅嘴：让孩子一眼认出这是“回收巨像”，而不是橙色长条。
	for eye in [{"x": 0.58, "r": 0.38}, {"x": 1.28, "r": 0.31}]:
		var ex := float(eye["x"])
		var er := float(eye["r"])
		PuffMeshKit.cylinder(body_root, Vector3(ex, 0.52, 1.16), er, 0.12, TEAL_DARK, 12, Vector3(90, 0, 0), 0.0, "EyeRim")
		PuffMeshKit.cylinder(body_root, Vector3(ex, 0.52, 1.24), er * 0.72, 0.06, "#0E252B", 12, Vector3(90, 0, 0), 0.0, "EyeGlass")
		eye_glow = PuffMeshKit.ico(body_root, Vector3(ex, 0.52, 1.3), er * 0.38, GOLD, 2.4, "EyeGlow")
		PuffMeshKit.ico(body_root, Vector3(ex + 0.04, 0.52, 1.36), er * 0.14, CREAM, 2.8, "EyePupil")
		PuffMeshKit.box(body_root, Vector3(ex, 0.52 + er + 0.12, 1.3), Vector3(er * 1.8, 0.12, 0.06), RUST_DARK, Vector3(0, 0, 9), 0.0, "Brow")
	PuffMeshKit.box(body_root, Vector3(0.92, 0.1, 1.31), Vector3(1.65, 0.28, 0.05), TEAL_DARK, Vector3.ZERO, 0.0, "MouthGrille")
	for i in 5:
		PuffMeshKit.box(body_root, Vector3(0.28 + i * 0.32, 0.1, 1.345), Vector3(0.06, 0.2, 0.02), CREAM, Vector3.ZERO, 0.15, "MouthBar")
	# 顶部信标与回收标志
	PuffMeshKit.cylinder(body_root, Vector3(-0.2, 1.36, 0), 0.22, 0.16, TEAL_DARK, 8, Vector3.ZERO, 0.0, "BeaconBase")
	beacon = Node3D.new()
	beacon.name = "Beacon"
	beacon.position = Vector3(-0.2, 1.55, 0)
	body_root.add_child(beacon)
	PuffMeshKit.cone(beacon, Vector3(0, 0, 0), 0.18, 0.38, GOLD, 6, Vector3.ZERO, 1.8, "BeaconLight")
	for i in 2:
		PuffMeshKit.box(beacon, Vector3(0, 0.32, 0), Vector3(0.06, 0.1, 0.8 if i == 0 else 0.06), "#FFE7A8", Vector3(0, i * 90, 0), 1.2, "BeaconWing")
	# 尾部推进器
	for z in [-0.55, 0.55]:
		PuffMeshKit.cylinder(body_root, Vector3(-2.35, -0.2, z), 0.3, 0.34, TEAL_DARK, 8, Vector3(0, 0, 90), 0.0, "JetPod")
		var jet := PuffMeshKit.cone(body_root, Vector3(-2.62, -0.2, z), 0.2, 0.65, MINT, 7, Vector3(0, 0, 90), 1.4, "JetFlame")
		jets.append(jet)
	# 回收钳爪
	PuffMeshKit.cylinder(body_root, Vector3(2.15, -1.0, 0.35), 0.12, 0.7, TEAL_DARK, 6, Vector3(0, 0, 90), 0.0, "ClawArm")
	claw = Node3D.new()
	claw.name = "Claw"
	claw.position = Vector3(2.45, -1.3, 0.35)
	body_root.add_child(claw)
	PuffMeshKit.cylinder(claw, Vector3(0, -0.28, 0), 0.18, 0.55, TEAL_DARK, 6, Vector3.ZERO, 0.0, "ClawWrist")
	PuffMeshKit.box(claw, Vector3(-0.18, -0.74, 0), Vector3(0.18, 0.62, 0.28), RUST_DARK, Vector3(0, 0, -18), 0.0, "PincerA")
	PuffMeshKit.box(claw, Vector3(0.18, -0.74, 0), Vector3(0.18, 0.62, 0.28), RUST_DARK, Vector3(0, 0, 18), 0.0, "PincerB")
	PuffMeshKit.box(claw, Vector3(0.0, -0.42, 0), Vector3(0.36, 0.16, 0.3), GOLD, Vector3.ZERO, 0.3, "ClawBand")
	# 底部吊网
	for i in 3:
		PuffMeshKit.box(body_root, Vector3(-0.65 + i * 0.65, -1.28, 0.7), Vector3(0.05, 0.5, 0.05), TEAL_DARK, Vector3(0, 0, 8 - i * 8), 0.0, "NetRope")
	# 地面元素不随漂浮身体升降；根 y=3.4 时局部 -3.38 正好贴地。
	ground_root = Node3D.new()
	ground_root.name = "GroundContact"
	ground_root.position.y = -3.38
	add_child(ground_root)
	var shadow := PuffMeshKit.shadow_blob(ground_root, Vector3(0, 0.01, 0), 2.0)
	shadow.scale = Vector3(2.0, 1.0, 1.3)
	search_disc = PuffMeshKit.cylinder(ground_root, Vector3(0, 0.02, 0), 1.25, 0.012, GOLD, 18, Vector3.ZERO, 0.0, "SearchDisc")
	var light_mat := StandardMaterial3D.new()
	light_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light_mat.albedo_color = Color(1.0, 0.78, 0.25, 0.10)
	light_mat.cull_mode = BaseMaterial3D.CULL_BACK
	search_disc.material_override = light_mat
	search_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PuffMeshKit.heroify(self)
	# Compatibility 渲染器忽略 GeometryInstance3D.transparency；遮挡时切换为线框轮廓。
	for node in body_root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		_body_meshes.append(mesh)
		_body_visibility[mesh] = mesh.visible
	_occlusion_outline = MeshInstance3D.new()
	_occlusion_outline.name = "PlayerOcclusionOutline"
	_occlusion_outline.mesh = hull.mesh
	_occlusion_outline.transform = hull.transform
	_occlusion_outline.scale = hull.scale * 1.04
	var outline_mat := StandardMaterial3D.new()
	outline_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outline_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outline_mat.albedo_color = Color(GOLD, 0.55)
	outline_mat.wireframe = true
	_occlusion_outline.material_override = outline_mat
	_occlusion_outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body_root.add_child(_occlusion_outline)
	_occlusion_outline.visible = false


static func follow_offset(player: Dictionary, camera: Camera3D = null) -> Vector2:
	if camera != null:
		# 相机右向侧移，沿相机前向推开，保证巨像留在玩家上方。
		var right := camera.global_transform.basis.x
		var back := camera.global_transform.basis.z
		var right_ground := Vector2(right.x, right.z).normalized()
		var back_ground := Vector2(back.x, back.z).normalized()
		return right_ground * 2.2 - back_ground * 1.8
	var raw_dir: Variant = player.get("dir", Vector2.RIGHT)
	var dir := raw_dir as Vector2 if raw_dir is Vector2 else Vector2(float(player.get("facing", 1.0)), 0.0)
	if float(player.get("actual_speed", 0.0)) > 0.2:
		var velocity := Vector2(float(player.get("vx", 0.0)), float(player.get("vy", 0.0)))
		if velocity.length_squared() > 0.001:
			dir = velocity.normalized()
	if dir.length_squared() < 0.001:
		dir = Vector2(float(player.get("facing", 1.0)), 0.0)
	return -dir.normalized() * 3.0 + Vector2(-dir.y, dir.x) * 2.0


func update_from_sim(sim: PuffRunSim, delta: float, camera: Camera3D = null, player_rig: Node3D = null) -> void:
	_camera = camera if camera != null else get_viewport().get_camera_3d()
	_player_rig = player_rig
	var active := sim.pursuit_active and sim.state == "playing"
	visible = active
	if not active:
		was_active = false
		return
	bob_time += delta
	var reduced := PuffAccessibility.reduced_motion
	var player_pos := sim.render_position(sim.player)
	var desired_dir: Vector2 = sim.player.get("dir", Vector2.RIGHT)
	if float(sim.player.get("actual_speed", 0.0)) > 0.2:
		var velocity := Vector2(float(sim.player["vx"]), float(sim.player["vy"]))
		if velocity.length_squared() > 0.001:
			desired_dir = velocity.normalized()
	if desired_dir.length_squared() < 0.001:
		desired_dir = follow_dir
	# 方向本身也连续插值；停下时保留最后方向，不会在左右偏移之间跳变。
	follow_dir = follow_dir.lerp(desired_dir.normalized(), 1.0 if reduced else 1.0 - exp(-3.0 * delta)).normalized()
	var offset := follow_offset({"dir": follow_dir, "actual_speed": 1.0}, _camera)
	var target := Vector3(player_pos.x + offset.x, 3.4, player_pos.y + offset.y)
	if not was_active:
		global_position = target + Vector3(-0.8, 1.2, 1.0)
		follow_dir = desired_dir.normalized()
		scale = Vector3.ONE * 0.78
		was_active = true
	var speed := 1.0 if reduced else 1.0 - exp(-3.4 * delta)
	global_position = global_position.lerp(target, speed)
	body_root.position.y = sin(bob_time * 2.2) * 0.14 if not reduced else 0.0
	body_root.rotation.z = sin(bob_time * 1.6) * 0.025 if not reduced else 0.0
	if not reduced:
		beacon.rotation.y += delta * 2.8
		claw.rotation.z = -0.08 + sin(bob_time * 2.8) * 0.18
	var pulse := 1.0 + (sin(bob_time * 5.0) * 0.12 if not reduced else 0.0)
	eye_glow.scale = Vector3.ONE * pulse
	for i in jets.size():
		var length := 0.8 + (0.25 * sin(bob_time * 9.0 + i * 1.7) if not reduced else 0.0)
		jets[i].scale = Vector3(1.0, length, 1.0)
	# 接近返航门时收起贴地光斑，给金色返航箭头留出完整可读性。
	var gate: Dictionary = sim.level_data.get("return_gate", {})
	var gate_pos := Vector2(float(gate.get("x", 0.0)), float(gate.get("y", 0.0)))
	ground_root.visible = player_pos.distance_to(gate_pos) > float(sim.tuning.get("pursuit_gate_ground_clear", 7.0))
	_update_player_occlusion_fade()


func get_screen_bounds(camera: Camera3D) -> Rect2:
	return _projected_bounds(body_root, camera)


func _update_player_occlusion_fade() -> void:
	if _camera == null or _player_rig == null:
		return
	var visual := _player_rig.get_node_or_null("VisualRoot") as Node3D
	if visual == null:
		return
	var boss_rect := _projected_bounds(body_root, _camera)
	var player_rect := _projected_bounds(visual, _camera)
	var overlap := boss_rect.intersects(player_rect)
	for mesh in _body_meshes:
		if is_instance_valid(mesh):
			mesh.visible = not overlap and bool(_body_visibility.get(mesh, true))
	if _occlusion_outline != null:
		_occlusion_outline.visible = overlap


func _projected_bounds(root: Node3D, camera: Camera3D) -> Rect2:
	var first := true
	var rect := Rect2(Vector2.ZERO, Vector2.ZERO)
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if not mesh.visible:
			continue
		var world_aabb := mesh.global_transform * mesh.get_aabb()
		for i in 8:
			var corner := world_aabb.get_endpoint(i)
			var screen := camera.unproject_position(corner)
			if first:
				rect = Rect2(screen, Vector2.ZERO)
				first = false
			else:
				rect = rect.expand(screen)
	return rect
