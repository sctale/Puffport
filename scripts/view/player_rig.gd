class_name PuffPlayerRig
extends Node3D

const SUIT := "#F28C7A"
const CREAM := "#FFF3D6"
const MINT := "#5BC0BE"
const TEAL_DARK := "#214B4A"
const GOLD := "#FFD166"
const SHADOW := "#3A3E52"
const VISOR := "#173C46"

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

var gait := 0.0
var recoil := 0.0
var aim_angle := 0.0
var current_weapon := 0
var facing := 1
var last_hit_flash := 0.0
var home_mode := false


func _ready() -> void:
	_build()


func _build() -> void:
	visual_root = Node3D.new()
	visual_root.name = "VisualRoot"
	add_child(visual_root)
	bounce = Node3D.new()
	bounce.name = "Bounce"
	visual_root.add_child(bounce)

	# 腿
	leg_left = _make_leg(Vector3(0.0, 0.43, 0.14))
	leg_right = _make_leg(Vector3(0.0, 0.43, -0.14))
	bounce.add_child(leg_left)
	bounce.add_child(leg_right)

	# 躯干
	torso = Node3D.new()
	torso.name = "Torso"
	bounce.add_child(torso)
	var torso_body := PuffMeshKit.cylinder(torso, Vector3(0, 0.82, 0), 0.255, 0.52, SUIT, 8, Vector3.ZERO, 0.0, "SuitBody")
	torso_body.scale = Vector3(1.0, 1.0, 0.85)
	PuffMeshKit.ico(torso, Vector3(0, 0.58, 0), 0.22, SUIT, 0.0, "Hip")
	PuffMeshKit.box(torso, Vector3(0, 0.75, 0.235), Vector3(0.26, 0.28, 0.06), CREAM, Vector3.ZERO, 0.0, "ChestPlate")
	PuffMeshKit.ico(torso, Vector3(0.02, 0.84, 0.277), 0.055, MINT, 2.4, "ChestCore")
	PuffMeshKit.box(torso, Vector3(0, 0.61, 0), Vector3(0.45, 0.08, 0.43), SHADOW, Vector3.ZERO, 0.0, "Belt")
	PuffMeshKit.box(torso, Vector3(0.02, 0.61, 0.225), Vector3(0.12, 0.07, 0.04), GOLD, Vector3.ZERO, 0.2, "Buckle")

	# 背包与泡泡罐
	PuffMeshKit.box(torso, Vector3(-0.28, 0.88, 0), Vector3(0.18, 0.32, 0.3), CREAM, Vector3.ZERO, 0.0, "Pack")
	PuffMeshKit.ico(torso, Vector3(-0.36, 0.92, 0.0), 0.16, MINT, 1.0, "BubbleTank")
	PuffMeshKit.cylinder(torso, Vector3(-0.24, 0.93, 0.2), 0.06, 0.22, GOLD, 7, Vector3.ZERO, 0.3, "TankA")
	PuffMeshKit.cylinder(torso, Vector3(-0.24, 0.93, -0.2), 0.06, 0.22, GOLD, 7, Vector3.ZERO, 0.3, "TankB")

	# 头
	head_group = Node3D.new()
	head_group.name = "Head"
	head_group.position = Vector3(0, 1.27, 0)
	torso.add_child(head_group)
	var head := PuffMeshKit.ico(head_group, Vector3.ZERO, 0.255, CREAM)
	head.scale = Vector3(1.0, 1.0, 0.97)
	PuffMeshKit.ico(head_group, Vector3(-0.02, 0.07, 0), 0.255, CREAM, 0.0, "Helmet")
	var visor := PuffMeshKit.sphere(head_group, Vector3(0.215, -0.005, 0), 0.14, VISOR, 8, 4, 0.3, "Visor")
	visor.scale = Vector3(0.36, 1.0, 1.22)
	PuffMeshKit.box(head_group, Vector3(0.205, 0.075, 0), Vector3(0.04, 0.04, 0.31), TEAL_DARK, Vector3.ZERO, 0.0, "VisorRim")
	PuffMeshKit.ico(head_group, Vector3(0.01, 0.15, 0.19), 0.04, GOLD, 0.8, "EarLight")
	PuffMeshKit.cylinder(head_group, Vector3(-0.08, 0.29, 0), 0.024, 0.2, MINT, 5, Vector3(0, 0, -18), 0.4, "Antenna")
	PuffMeshKit.ico(head_group, Vector3(-0.11, 0.4, 0), 0.045, GOLD, 1.4, "AntennaTip")

	# 手臂
	arm_left = _make_arm(Vector3(0, 1.04, 0.27), 0.95)
	arm_right = _make_arm(Vector3(0, 1.04, -0.27), 0.9)
	torso.add_child(arm_left)
	torso.add_child(arm_right)
	PuffMeshKit.ico(arm_left, Vector3(0.28, 0.06, 0), 0.075, CREAM, 0.0, "Hand")

	# 武器
	weapon_pivot = Node3D.new()
	weapon_pivot.name = "WeaponPivot"
	weapon_pivot.position = Vector3(0.24, 0.93, 0.31)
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
	# 让画出来的枪略小，避免比角色还高。
	weapon_pivot.scale = Vector3(0.74, 0.74, 0.74)

	shield_bubble = PuffMeshKit.sphere(self, Vector3(0, 0.82, 0), 0.72, MINT, 10, 5, 0.0, "ShieldBubble")
	var shield_mat := StandardMaterial3D.new()
	shield_mat.albedo_color = Color(0.62, 0.95, 0.86, 0.2)
	shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shield_mat.emission_enabled = true
	shield_mat.emission = Color("#9EE7D6")
	shield_mat.emission_energy_multiplier = 0.25
	shield_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	shield_bubble.material_override = shield_mat
	shield_bubble.visible = false
	flash_overlay = PuffMeshKit.ico(self, Vector3(0, 0.85, 0), 0.62, "#FFFFFF", 0.0, "FlashOverlay")
	flash_overlay.material_override = PuffMeshKit.material("#FFFFFF", 2.0, true)
	flash_overlay.visible = false
	shadow = PuffMeshKit.shadow_blob(self, Vector3(0, 0.015, 0), 0.48)


func setup_weapons(loadout: PuffLoadout) -> void:
	for i in 2:
		var stats := loadout.effective_weapon(i)
		var gun := gun_nodes[i]
		gun.setup(stats)
	current_weapon = 0
	_refresh_weapon_visibility()


func _make_leg(pos: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	var thigh := PuffMeshKit.capsule(pivot, Vector3(0, -0.18, 0), 0.075, 0.4, SUIT, Vector3.ZERO, 0.0, "Leg")
	thigh.scale = Vector3(1.05, 1.0, 0.95)
	var foot := PuffMeshKit.box(pivot, Vector3(0.075, -0.38, 0), Vector3(0.25, 0.13, 0.16), SHADOW, Vector3.ZERO, 0.0, "Foot")
	PuffMeshKit.box(pivot, Vector3(0.02, -0.31, 0), Vector3(0.12, 0.06, 0.18), CREAM, Vector3.ZERO, 0.0, "BootBand")
	return pivot


func _make_arm(pos: Vector3, length_scale: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	var arm := PuffMeshKit.capsule(pivot, Vector3(0, -0.15, 0), 0.065, 0.32 * length_scale, SUIT, Vector3.ZERO, 0.0, "Arm")
	PuffMeshKit.ico(pivot, Vector3(0, -0.29, 0), 0.08, CREAM, 0.0, "Glove")
	return pivot


func _refresh_weapon_visibility() -> void:
	for i in gun_nodes.size():
		gun_nodes[i].visible = i == current_weapon


func update_from_sim(sim: PuffRunSim, delta: float) -> void:
	home_mode = false
	var p := sim.player
	global_position = Vector3(float(p["x"]), float(p["y"]) - 0.7, 0.0)
	facing = int(p["facing"])
	visual_root.rotation.y = 0.0 if facing > 0 else PI
	var moving := absf(float(p["move_ratio"])) > 0.08 and bool(p["on_ground"])
	if moving:
		gait += delta * 9.5
	else:
		gait = lerpf(gait, 0.0, 1.0 - exp(-8.0 * delta))
	var ground := bool(p["on_ground"])
	var swing := sin(gait) * 0.62 if ground else 0.6
	leg_left.rotation.z = swing
	leg_right.rotation.z = -swing
	arm_left.rotation.z = 1.05 + aim_angle * 0.28 + sin(gait) * 0.025
	arm_right.rotation.z = 1.16 + aim_angle * 0.28
	var bob := sin(gait * 2.0) * 0.022 if ground else 0.02
	bounce.position.y = bob
	torso.rotation.z = -0.055 * float(p["move_ratio"]) if ground else -0.04
	if not ground:
		leg_left.rotation.z = 0.55
		leg_right.rotation.z = -0.35
		arm_left.rotation.z = 0.75 + aim_angle * 0.3
		arm_right.rotation.z = 1.0 + aim_angle * 0.3
	head_group.rotation.z = sin(Time.get_ticks_msec() * 0.0015) * 0.015
	# 枪械切换与瞄准
	var target := Vector2(float(p["aim_x"]), float(p["aim_y"]))
	var origin := Vector2(float(p["x"]), float(p["y"]) + 0.2)
	var local_dy := target.y - origin.y
	var local_dx := absf(target.x - origin.x)
	aim_angle = atan2(local_dy, maxf(0.12, local_dx))
	weapon_pivot.rotation.z = lerpf(weapon_pivot.rotation.z, aim_angle, 1.0 - exp(-16.0 * delta))
	recoil = maxf(0.0, recoil - delta * 6.5)
	var recoil_offset := sin(recoil * PI) * 0.055
	weapon_pivot.position = Vector3(0.24 - recoil_offset, 0.93 + recoil_offset * 0.35, 0.31)
	if current_weapon != sim.current_weapon:
		current_weapon = sim.current_weapon
		_refresh_weapon_visibility()
	var invuln := float(p["invuln"]) > 0.0
	shield_bubble.visible = invuln
	if invuln:
		var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.018) * 0.035
		shield_bubble.scale = Vector3(pulse, pulse, pulse)
	var hit_flash := float(p["hit_flash"])
	flash_overlay.visible = hit_flash > 0.0
	if hit_flash > 0.0:
		flash_overlay.scale = Vector3.ONE * (1.0 + hit_flash * 1.5)
		flash_overlay.material_override = PuffMeshKit.material("#FFFFFF", 2.2, true)
	last_hit_flash = hit_flash
	shadow.visible = true


func update_home(delta: float, sim_time: float) -> void:
	home_mode = true
	visual_root.rotation.y = 0.0
	bounce.position.y = sin(sim_time * 2.2) * 0.018
	leg_left.rotation.z = 0.06
	leg_right.rotation.z = -0.06
	arm_left.rotation.z = -0.06
	arm_right.rotation.z = 0.03
	torso.rotation.z = 0.0
	head_group.rotation.z = sin(sim_time * 1.2) * 0.025
	aim_angle = -0.05
	weapon_pivot.rotation.z = lerpf(weapon_pivot.rotation.z, aim_angle, 1.0 - exp(-6.0 * delta))
	shield_bubble.visible = false
	flash_overlay.visible = false
	shadow.visible = true


func fire_feedback(power: float) -> void:
	recoil = clampf(recoil + 0.5 + power * 0.08, 0.0, 1.0)


func get_muzzle_global() -> Vector3:
	if current_weapon < gun_nodes.size() and gun_nodes[current_weapon].muzzle != null:
		return gun_nodes[current_weapon].muzzle.global_position
	return global_position + Vector3(facing * 0.5, 0.2, 0.3)
