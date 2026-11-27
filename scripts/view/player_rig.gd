class_name PuffPlayerRig
extends Node3D

# 小泡 —— 收集品比例的低模角色：大头、短腿、厚靴、泡泡罐背包。
# 所有部件都是原创几何；轮廓线让角色在浅色场景里保持可读。

const SUIT := "#3D5E9E"
const SUIT_DARK := "#294273"
const CORAL := "#F06B52"
const CORAL_DARK := "#C75043"
const CREAM := "#FFF0C8"
const CREAM_DEEP := "#EAC98F"
const MINT := "#68DACC"
const MINT_DEEP := "#39B9B2"
const TEAL_DARK := "#16343C"
const TEAL := "#2F6662"
const GOLD := "#FFC24A"
const BLUSH := "#FF8A72"
const SHADOW := "#3A3E52"
const VISOR := "#153741"

var visual_root: Node3D
var bounce: Node3D
var torso: Node3D
var head_group: Node3D
var leg_left: Node3D
var leg_right: Node3D
var arm_left: Node3D
var arm_right: Node3D
var weapon_pivot: Node3D
var gun_nodes: Array[PuffWeaponVisual] = []
var shield_bubble: MeshInstance3D
var flash_overlay: MeshInstance3D
var shadow: MeshInstance3D
var backpack: Node3D
var bubble_globe: MeshInstance3D
var antenna: Node3D
var scarf: Array[Node3D] = []
var inner_bubbles: Array[Dictionary] = []
var near_eye: MeshInstance3D

var gait := 0.0
var gait_strength := 0.0
var dash_blend := 0.0
var recoil := 0.0
var recoil_age := 1.0
var recoil_power := 1.0
var action_charge := 0.0
var action_reload := 0.0
var aim_angle := 0.0
var current_weapon := 0
var facing := 1
var last_hit_flash := 0.0
var home_mode := false
var last_on_ground := true
var land_press := 0.0
var dash_prev := false
var breath_time := 0.0
var blink_time := 0.0


func _ready() -> void:
	_build()


func _build() -> void:
	visual_root = Node3D.new()
	visual_root.name = "VisualRoot"
	visual_root.scale = Vector3.ONE * 1.18
	add_child(visual_root)
	bounce = Node3D.new()
	bounce.name = "Bounce"
	visual_root.add_child(bounce)

	# 腿：深青短裤 + 奶油长袜 + 厚底靴，脚踝略前倾。
	leg_left = _make_leg(Vector3(0.0, 0.5, 0.145))
	leg_right = _make_leg(Vector3(0.0, 0.5, -0.145))
	bounce.add_child(leg_left)
	bounce.add_child(leg_right)

	# 躯干：短胖的救生员夹克，三道压线，奶油胸兜与金色拉链。
	torso = Node3D.new()
	torso.name = "Torso"
	bounce.add_child(torso)
	var jacket := PuffMeshKit.cylinder(torso, Vector3(0, 0.87, 0), 0.265, 0.48, SUIT, 10, Vector3.ZERO, 0.0, "Jacket")
	jacket.scale = Vector3(1.0, 1.0, 0.84)
	var hem := PuffMeshKit.ico(torso, Vector3(0, 0.64, 0), 0.235, SUIT_DARK, 0.0, "JacketHem")
	hem.scale = Vector3(1.0, 0.7, 0.86)
	var shoulders := PuffMeshKit.ico(torso, Vector3(0, 1.02, 0), 0.24, SUIT, 0.0, "ShoulderPuff")
	shoulders.scale = Vector3(1.08, 0.62, 0.9)
	for i in 3:
		var band := PuffMeshKit.cylinder(torso, Vector3(0, 0.72 + i * 0.13, 0), 0.266, 0.028, SUIT_DARK, 10, Vector3.ZERO, 0.0, "PufferBand")
		band.scale = Vector3(1.0, 1.0, 0.84)
	# 侧向可见的胸兜 / 拉链 / 补丁，全部朝向镜头一侧。
	PuffMeshKit.box(torso, Vector3(0.16, 0.83, 0.228), Vector3(0.14, 0.2, 0.035), CREAM, Vector3(0, -8, 0), 0.0, "ChestPocket")
	PuffMeshKit.box(torso, Vector3(0.165, 0.9, 0.25), Vector3(0.1, 0.025, 0.018), GOLD, Vector3(0, -8, 0), 0.0, "Zipper")
	PuffMeshKit.ico(torso, Vector3(0.05, 0.7, 0.24), 0.052, GOLD, 0.4, "ZipPull")
	var badge := PuffMeshKit.cylinder(torso, Vector3(-0.15, 0.86, 0.235), 0.075, 0.025, MINT, 8, Vector3(90, 0, 0), 0.35, "Badge")
	badge.name = "CrewBadge"
	PuffMeshKit.ico(torso, Vector3(-0.15, 0.86, 0.255), 0.035, CREAM, 0.9, "BadgeStar")
	# 腰带与侧挂包
	PuffMeshKit.box(torso, Vector3(0, 0.59, 0), Vector3(0.46, 0.09, 0.4), TEAL_DARK, Vector3.ZERO, 0.0, "Belt")
	PuffMeshKit.box(torso, Vector3(0.16, 0.59, 0.215), Vector3(0.09, 0.075, 0.04), GOLD, Vector3.ZERO, 0.35, "Buckle")
	var pouch := PuffMeshKit.box(torso, Vector3(0.28, 0.55, 0.15), Vector3(0.13, 0.16, 0.12), CREAM_DEEP, Vector3(0, 0, -8), 0.0, "BeltPouch")
	pouch.scale = Vector3(1.0, 1.0, 0.9)
	# 高领 + 围巾结
	PuffMeshKit.cylinder(torso, Vector3(0, 1.08, 0), 0.17, 0.1, CREAM, 9, Vector3.ZERO, 0.0, "Collar")
	PuffMeshKit.cylinder(torso, Vector3(0, 1.11, 0), 0.12, 0.065, CORAL, 9, Vector3.ZERO, 0.1, "ScarfKnot")

	# 背带与泡泡罐背包
	PuffMeshKit.box(torso, Vector3(0.02, 0.88, 0.23), Vector3(0.055, 0.36, 0.03), CREAM_DEEP, Vector3(0, 0, 10), 0.0, "Strap")
	backpack = Node3D.new()
	backpack.name = "Backpack"
	backpack.position = Vector3(-0.27, 0.9, 0.0)
	torso.add_child(backpack)
	PuffMeshKit.box(backpack, Vector3(-0.04, 0.0, 0), Vector3(0.18, 0.34, 0.3), CREAM, Vector3.ZERO, 0.0, "PackShell")
	PuffMeshKit.box(backpack, Vector3(-0.11, 0.0, 0), Vector3(0.06, 0.27, 0.24), CORAL, Vector3.ZERO, 0.0, "PackBand")
	for z in [-0.2, 0.2]:
		var tank := PuffMeshKit.cylinder(backpack, Vector3(-0.03, 0.02, z), 0.065, 0.26, GOLD, 7, Vector3.ZERO, 0.25, "Tank")
		tank.scale = Vector3(1.0, 1.0, 1.0)
	# 会冒泡的玻璃罐
	var globe_glow := PuffMeshKit.ico(backpack, Vector3(-0.1, 0.03, 0), 0.115, MINT, 1.5, "GlobeGlow")
	globe_glow.scale = Vector3(0.9, 1.05, 0.9)
	bubble_globe = PuffMeshKit.sphere(backpack, Vector3(-0.1, 0.03, 0), 0.15, MINT, 10, 6, 0.0, "GlobeShell")
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.95, 0.9, 0.26)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.emission_enabled = true
	glass.emission = Color(MINT)
	glass.emission_energy_multiplier = 0.32
	glass.cull_mode = BaseMaterial3D.CULL_BACK
	bubble_globe.material_override = glass
	var bubble_rng := RandomNumberGenerator.new()
	bubble_rng.seed = 941
	for i in 3:
		var dot := PuffMeshKit.ico(backpack, Vector3(-0.1 + bubble_rng.randf_range(-0.05, 0.05), bubble_rng.randf_range(-0.08, 0.1), bubble_rng.randf_range(-0.06, 0.06)), bubble_rng.randf_range(0.022, 0.036), CREAM, 1.2, "Bubble")
		inner_bubbles.append({"node": dot, "base": dot.position, "phase": bubble_rng.randf_range(0.0, TAU), "speed": bubble_rng.randf_range(0.7, 1.4)})

	# 头：奶油头盔 + 珊瑚兜帽 + 深色护目镜，始终略微转向镜头。
	head_group = Node3D.new()
	head_group.name = "Head"
	head_group.position = Vector3(0.015, 1.31, 0)
	head_group.rotation.y = -0.34
	head_group.scale = Vector3.ONE * 1.08
	torso.add_child(head_group)
	PuffMeshKit.cylinder(head_group, Vector3(-0.03, -0.12, 0), 0.095, 0.12, CREAM_DEEP, 7, Vector3.ZERO, 0.0, "Neck")
	var head := PuffMeshKit.ico(head_group, Vector3(0.08, 0.01, 0), 0.235, CREAM)
	head.scale = Vector3(1.0, 1.0, 0.94)
	var cheek := PuffMeshKit.ico(head_group, Vector3(0.04, -0.095, 0), 0.135, CREAM, 0.0, "Cheek")
	cheek.scale = Vector3(1.0, 0.8, 0.95)
	PuffMeshKit.ico(head_group, Vector3(0.17, -0.08, 0.15), 0.027, BLUSH, 0.0, "BlushNear")
	PuffMeshKit.ico(head_group, Vector3(0.17, -0.08, -0.15), 0.027, BLUSH, 0.0, "BlushFar")
	var hood := PuffMeshKit.ico(head_group, Vector3(-0.075, 0.075, 0), 0.245, CORAL, 0.0, "Hood")
	hood.scale = Vector3(0.82, 0.9, 1.02)
	PuffMeshKit.ico(head_group, Vector3(-0.13, 0.025, 0), 0.145, CORAL_DARK, 0.0, "HoodBack")
	# 护目镜与眼睛
	var visor := PuffMeshKit.box(head_group, Vector3(0.228, 0.035, 0), Vector3(0.075, 0.175, 0.34), VISOR, Vector3(0, 0, -4), 0.0, "VisorBand")
	visor.scale = Vector3(1.0, 1.0, 1.0)
	PuffMeshKit.box(head_group, Vector3(0.245, 0.118, 0), Vector3(0.04, 0.025, 0.33), GOLD, Vector3.ZERO, 0.25, "VisorTrim")
	var eye := PuffMeshKit.sphere(head_group, Vector3(0.262, 0.038, 0.085), 0.06, CREAM, 7, 4, 1.9, "EyeL")
	eye.scale = Vector3(0.42, 1.0, 1.18)
	near_eye = eye
	var far_eye := PuffMeshKit.sphere(head_group, Vector3(0.262, 0.038, -0.085), 0.046, CREAM, 7, 4, 1.8, "EyeR")
	far_eye.scale = Vector3(0.42, 1.0, 1.18)
	PuffMeshKit.ico(head_group, Vector3(0.268, 0.055, 0.105), 0.014, TEAL_DARK, 0.0, "Pupil")
	# 小围嘴/呼吸口
	# 耳罩 + 天线
	for z in [-0.205, 0.205]:
		PuffMeshKit.cylinder(head_group, Vector3(0.01, 0.0, z), 0.07, 0.04, GOLD, 8, Vector3(90, 0, 0), 0.1, "EarCup")
	antenna = Node3D.new()
	antenna.name = "Antenna"
	antenna.position = Vector3(-0.1, 0.18, 0.09)
	head_group.add_child(antenna)
	PuffMeshKit.cylinder(antenna, Vector3(0, 0.11, 0), 0.018, 0.25, TEAL_DARK, 5, Vector3(0, 0, -12), 0.0, "AntennaRod")
	PuffMeshKit.ico(antenna, Vector3(-0.025, 0.25, 0), 0.045, GOLD, 1.6, "AntennaTip")

	# 围巾：三节拖在身后，跑动时逐节延迟摆动。
	var scarf_root := Node3D.new()
	scarf_root.name = "Scarf"
	scarf_root.position = Vector3(-0.12, 1.03, 0.03)
	torso.add_child(scarf_root)
	var prev := scarf_root
	for i in 3:
		var seg := Node3D.new()
		seg.name = "ScarfSeg%d" % i
		if i > 0:
			seg.position = Vector3(-0.17, 0.0, 0)
		prev.add_child(seg)
		var color := GOLD if i == 0 else (CORAL if i == 1 else CREAM)
		var cloth := PuffMeshKit.capsule(seg, Vector3(-0.085, 0, 0), 0.06 - i * 0.008, 0.19, color, Vector3(0, 0, 90), 0.0, "Cloth")
		cloth.scale = Vector3(1.0, 1.0, 0.45)
		scarf.append(seg)
		prev = seg

	# 手臂：先搭在身前，随后由动画旋转到持枪姿态。
	arm_left = _make_arm(Vector3(0.0, 1.0, 0.285), 0.95)
	arm_right = _make_arm(Vector3(0.0, 1.0, -0.285), 0.9)
	torso.add_child(arm_left)
	torso.add_child(arm_right)
	arm_left.rotation.z = 1.05
	arm_right.rotation.z = 1.12

	# 武器
	weapon_pivot = Node3D.new()
	weapon_pivot.name = "WeaponPivot"
	weapon_pivot.position = Vector3(0.3, 0.94, 0.3)
	torso.add_child(weapon_pivot)
	var loadout := PuffData.default_loadout()
	for i in 2:
		var weapon_id := str(loadout["weapons"][i]["id"])
		var weapon: Dictionary = PuffData.weapons()[weapon_id]
		var gun := PuffWeaponVisual.new()
		gun.name = "Gun%d" % i
		gun.setup(weapon)
		weapon_pivot.add_child(gun)
		gun.visible = i == 0
		gun_nodes.append(gun)
	weapon_pivot.scale = Vector3(0.82, 0.82, 0.82)

	shield_bubble = PuffMeshKit.sphere(self, Vector3(0, 0.82, 0), 0.78, MINT, 10, 5, 0.0, "ShieldBubble")
	var shield_mat := StandardMaterial3D.new()
	shield_mat.albedo_color = Color(0.62, 0.95, 0.86, 0.2)
	shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shield_mat.emission_enabled = true
	shield_mat.emission = Color("#9EE7D6")
	shield_mat.emission_energy_multiplier = 0.25
	shield_mat.cull_mode = BaseMaterial3D.CULL_BACK
	shield_bubble.material_override = shield_mat
	shield_bubble.visible = false
	flash_overlay = PuffMeshKit.ico(self, Vector3(0, 0.85, 0), 0.62, "#FFFFFF", 0.0, "FlashOverlay")
	flash_overlay.material_override = PuffMeshKit.material("#FFFFFF", 2.0, true)
	flash_overlay.visible = false
	shadow = PuffMeshKit.shadow_blob(self, Vector3(0, 0.015, 0), 0.56)
	PuffMeshKit.heroify(self)


func setup_weapons(loadout: PuffLoadout) -> void:
	for i in 2:
		var stats := loadout.effective_weapon(i)
		var gun := gun_nodes[i]
		gun.setup(stats)
	current_weapon = 0
	_refresh_weapon_visibility()
	PuffMeshKit.heroify(self)


func _make_leg(pos: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	var thigh := PuffMeshKit.capsule(pivot, Vector3(0, -0.1, 0), 0.1, 0.3, TEAL_DARK, Vector3.ZERO, 0.0, "Thigh")
	thigh.scale = Vector3(1.05, 1.0, 0.92)
	var knee := PuffMeshKit.ico(pivot, Vector3(0.065, -0.205, 0), 0.085, GOLD, 0.08, "KneePad")
	knee.scale = Vector3(0.75, 0.9, 1.0)
	var sock := PuffMeshKit.capsule(pivot, Vector3(0.01, -0.285, 0), 0.083, 0.24, CREAM, Vector3.ZERO, 0.0, "Sock")
	sock.scale = Vector3(1.0, 1.0, 0.95)
	var boot := PuffMeshKit.box(pivot, Vector3(0.055, -0.425, 0), Vector3(0.27, 0.15, 0.18), CORAL, Vector3(0, 0, -4), 0.0, "Boot")
	boot.scale = Vector3(1.0, 1.0, 1.0)
	PuffMeshKit.ico(pivot, Vector3(0.16, -0.43, 0), 0.095, CREAM, 0.0, "BootToe")
	PuffMeshKit.box(pivot, Vector3(0.06, -0.5, 0), Vector3(0.3, 0.05, 0.2), TEAL_DARK, Vector3.ZERO, 0.0, "Sole")
	return pivot


func _make_arm(pos: Vector3, length_scale: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	PuffMeshKit.ico(pivot, Vector3(0, 0, 0), 0.115, CREAM, 0.0, "ShoulderPad")
	var arm := PuffMeshKit.capsule(pivot, Vector3(0, -0.14, 0), 0.062, 0.28 * length_scale, SUIT, Vector3.ZERO, 0.0, "Arm")
	arm.scale = Vector3(1.0, 1.0, 0.92)
	PuffMeshKit.ico(pivot, Vector3(0.0, -0.245, 0), 0.07, GOLD, 0.05, "ElbowBand")
	PuffMeshKit.ico(pivot, Vector3(0.0, -0.335, 0), 0.088, CREAM, 0.0, "Glove")
	PuffMeshKit.box(pivot, Vector3(0.04, -0.335, 0), Vector3(0.08, 0.07, 0.13), CREAM_DEEP, Vector3.ZERO, 0.0, "Mitt")
	return pivot


func _refresh_weapon_visibility() -> void:
	for i in gun_nodes.size():
		gun_nodes[i].visible = i == current_weapon


func update_from_sim(sim: PuffRunSim, delta: float) -> void:
	home_mode = false
	breath_time += delta
	var reduced := PuffAccessibility.reduced_motion
	var idle_time := 0.0 if reduced else breath_time
	var p := sim.player
	var render_pos := sim.render_position(p)
	global_position = Vector3(render_pos.x, 0.0, render_pos.y)
	facing = int(p["facing"])
	var face_angle := float(p.get("face_angle", 0.0))
	var dash_active := float(p.get("dash_time", 0.0)) > 0.0
	var move_speed := maxf(0.001, float(sim.tuning.get("move_speed", 5.6)))
	var actual_speed := sim.render_scalar(p, "actual_speed")
	var move_ratio := clampf(actual_speed / move_speed, 0.0, 1.0)
	var moving := float(p.get("actual_speed", 0.0)) > float(sim.tuning.get("move_anim_min_speed", 0.12)) or dash_active
	# 步态相位由逻辑位移推进，低帧率不会跳相位；停止只衰减步幅，不把相位倒转回零。
	gait = sim.render_scalar(p, "walk_time")
	var gait_response := float(sim.tuning.get("gait_start_response", 22.0)) if moving else float(sim.tuning.get("gait_stop_response", 18.0))
	gait_strength = lerpf(gait_strength, 1.0 if moving else 0.0, 1.0 - exp(-gait_response * delta))
	var swing := sin(gait) * 0.6 * gait_strength if not reduced else 0.0
	leg_left.rotation.z = swing + 0.04 * (1.0 - gait_strength)
	leg_right.rotation.z = -swing - 0.04 * (1.0 - gait_strength)
	var bob := sin(gait * 2.0) * 0.024 * gait_strength if not reduced else 0.0
	bounce.position.y = bob
	dash_blend = lerpf(dash_blend, 1.0 if dash_active else 0.0, 1.0 - exp(-float(sim.tuning.get("dash_blend_response", 16.0)) * delta))
	if last_on_ground and not bool(p.get("on_ground", true)):
		land_press = 1.0
	if dash_prev and not dash_active:
		land_press = 1.0
	last_on_ground = bool(p.get("on_ground", true))
	dash_prev = dash_active
	land_press = maxf(0.0, land_press - delta * float(sim.tuning.get("dash_land_response", 9.0)))
	var stretch := dash_blend * float(sim.tuning.get("dash_stretch", 0.09)) if not reduced else 0.0
	var squash := land_press * float(sim.tuning.get("dash_land_squash", 0.04)) if not reduced else 0.0
	bounce.scale = Vector3(1.0 + stretch + squash, 1.0 - stretch - squash, 1.0 + stretch + squash)
	visual_root.rotation.y = lerp_angle(visual_root.rotation.y, -face_angle, 1.0 - exp(-float(sim.tuning.get("turn_response", 14.0)) * delta))
	torso.rotation.x = lerpf(torso.rotation.x, -0.12 * dash_blend - 0.04 * gait_strength, 1.0 - exp(-8.0 * delta))
	torso.rotation.z = lerpf(torso.rotation.z, sin(gait) * 0.015 * gait_strength if not reduced else 0.0, 1.0 - exp(-8.0 * delta))
	head_group.rotation.z = lerpf(head_group.rotation.z, sin(gait * 2.0 + 0.5) * 0.022 if not reduced else 0.0, 1.0 - exp(-10.0 * delta))
	head_group.rotation.y = lerpf(head_group.rotation.y, 0.0, 1.0 - exp(-8.0 * delta))
	blink_time += delta
	if near_eye != null:
		near_eye.scale.y = 0.2 if not reduced and fmod(blink_time, 4.6) < 0.10 else 1.0
	antenna.rotation.z = (sin(idle_time * 5.2) * 0.08 - gait_strength * 0.1) if not reduced else 0.0
	for i in scarf.size():
		var target := -0.1 - float(i) * 0.08 + (sin(idle_time * 4.0 - float(i) * 0.7) * 0.05 if not reduced else 0.0)
		if moving:
			target += (-0.26 - move_ratio * 0.12) * gait_strength
		scarf[i].rotation.z = lerpf(scarf[i].rotation.z, target, 1.0 - exp(-(5.5 - float(i) * 0.8) * delta))
	for bubble in inner_bubbles:
		var node: MeshInstance3D = bubble["node"]
		var base: Vector3 = bubble["base"]
		node.position.y = base.y + (sin(idle_time * float(bubble["speed"]) + float(bubble["phase"])) * 0.035 if not reduced else 0.0)
		node.position.x = base.x + (cos(idle_time * float(bubble["speed"]) * 0.7 + float(bubble["phase"])) * 0.018 if not reduced else 0.0)

	# 动作层只读取模拟状态：移动是基础，开火/蓄力/换弹/受击在其上叠加，结束后回到同一基础姿态。
	aim_angle = 0.0
	recoil_age += delta
	recoil = clampf(1.0 - recoil_age / float(sim.tuning.get("fire_feedback_duration", 0.22)), 0.0, 1.0)
	var fire_envelope := 0.0
	if recoil > 0.0 and not reduced:
		fire_envelope = (1.0 - recoil) / 0.25 if recoil > 0.75 else recoil / 0.75
	var recoil_offset := fire_envelope * 0.055 * recoil_power
	var weapon_state: Dictionary = sim.current_weapon_state()
	var stats: Dictionary = weapon_state.get("stats", {})
	action_charge = float(weapon_state.get("charge", 0.0)) if float(stats.get("charge", 0.0)) > 0.0 else 0.0
	var reload_left := float(weapon_state.get("reload_left", 0.0))
	action_reload = sin(sim.reload_progress() * PI) if reload_left > 0.0 else 0.0
	if reduced:
		action_charge = 0.0
		action_reload = 0.0
	arm_left.rotation.z = lerpf(arm_left.rotation.z, 1.03 - recoil_offset * 0.25, 1.0 - exp(-12.0 * delta))
	arm_right.rotation.z = lerpf(arm_right.rotation.z, 1.14 - recoil_offset * 0.45, 1.0 - exp(-12.0 * delta))
	arm_left.rotation.z += action_reload * 0.34 + action_charge * 0.12
	arm_right.rotation.z += action_reload * 0.46 - action_charge * 0.18
	torso.rotation.x += action_reload * 0.08 + action_charge * 0.035
	weapon_pivot.rotation.z = lerpf(weapon_pivot.rotation.z, -recoil_offset * 0.8 - action_charge * 0.08 + action_reload * 0.24, 1.0 - exp(-16.0 * delta))
	weapon_pivot.position = Vector3(0.3 - recoil_offset * 0.7 - action_charge * 0.05, 0.94 - action_reload * 0.16 - action_charge * 0.04, 0.3)
	backpack.rotation.z = sin(gait * 2.0 + 0.6) * 0.025 if not reduced else 0.0
	if current_weapon != sim.current_weapon:
		current_weapon = sim.current_weapon
		_refresh_weapon_visibility()
	var invuln := float(p["invuln"]) > 0.0
	shield_bubble.visible = invuln
	if invuln:
		var pulse := 1.0 + (sin(Time.get_ticks_msec() * 0.018) * 0.035 if not reduced else 0.0)
		shield_bubble.scale = Vector3(pulse, pulse, pulse)
	var hit_flash := float(p["hit_flash"])
	flash_overlay.visible = hit_flash > 0.0
	if hit_flash > 0.0:
		var hit_press := clampf(hit_flash / 0.18, 0.0, 1.0) * float(sim.tuning.get("hit_squash", 0.05)) if not reduced else 0.0
		bounce.scale.x *= 1.0 - hit_press
		bounce.scale.z *= 1.0 - hit_press
		bounce.scale.y *= 1.0 + hit_press * 0.5
		flash_overlay.scale = Vector3.ONE if reduced else Vector3.ONE * (1.0 + hit_flash * 1.5)
		flash_overlay.material_override = PuffMeshKit.material("#FFFFFF", 2.2, true)
	last_hit_flash = hit_flash
	shadow.visible = true


func update_home(delta: float, sim_time: float) -> void:
	home_mode = true
	breath_time += delta
	recoil_age = 1.0
	recoil = 0.0
	action_charge = 0.0
	action_reload = 0.0
	dash_blend = 0.0
	land_press = 0.0
	var reduced := PuffAccessibility.reduced_motion
	var idle_time := 0.0 if reduced else sim_time
	visual_root.rotation.y = 0.0
	var breathe := sin(idle_time * 2.2)
	bounce.position.y = breathe * 0.016
	bounce.scale = Vector3(1.0 + breathe * 0.008, 1.0 - breathe * 0.01, 1.0 + breathe * 0.008)
	leg_left.rotation.z = 0.06 + breathe * 0.01
	leg_right.rotation.z = -0.06 - breathe * 0.01
	arm_left.rotation.z = lerpf(arm_left.rotation.z, 0.08, 1.0 - exp(-6.0 * delta))
	arm_right.rotation.z = lerpf(arm_right.rotation.z, 0.02, 1.0 - exp(-6.0 * delta))
	torso.rotation.z = 0.0
	torso.rotation.x = lerpf(torso.rotation.x, 0.0, 1.0 - exp(-8.0 * delta))
	head_group.rotation.z = breathe * 0.025
	head_group.rotation.y = lerpf(head_group.rotation.y, -0.36, 1.0 - exp(-6.0 * delta))
	blink_time += delta
	if near_eye != null:
		near_eye.scale.y = 0.2 if not reduced and fmod(blink_time, 3.8) < 0.12 else 1.0
	antenna.rotation.z = sin(idle_time * 2.4) * 0.1
	for i in scarf.size():
		scarf[i].rotation.z = lerpf(scarf[i].rotation.z, -0.08 - float(i) * 0.05 + sin(idle_time * 1.6 - float(i) * 0.6) * 0.04, 1.0 - exp(-5.0 * delta))
	for bubble in inner_bubbles:
		var node: MeshInstance3D = bubble["node"]
		var base: Vector3 = bubble["base"]
		node.position.y = base.y + sin(idle_time * float(bubble["speed"]) + float(bubble["phase"])) * 0.03
	backpack.rotation.z = breathe * 0.012
	aim_angle = -0.05
	weapon_pivot.rotation.z = lerpf(weapon_pivot.rotation.z, aim_angle, 1.0 - exp(-6.0 * delta))
	weapon_pivot.position = Vector3(0.3, 0.94, 0.3)
	shield_bubble.visible = false
	flash_overlay.visible = false
	shadow.visible = true


func fire_feedback(power: float) -> void:
	# 从零起峰再回收；连续射击也只重置短包络，不瞬间把枪跳到最大后坐。
	recoil_age = 0.0
	recoil = 1.0
	recoil_power = clampf(power, 0.5, 2.0)


func get_muzzle_global() -> Vector3:
	if current_weapon < gun_nodes.size() and gun_nodes[current_weapon].muzzle != null:
		return gun_nodes[current_weapon].muzzle.global_position
	return global_position + Vector3(facing * 0.5, 0.2, 0.3)
