class_name PuffRobotRig
extends Node3D

var enemy_id := ""
var robot_type := "can"
var model_root: Node3D
var body_group: Node3D
var face_group: Node3D
var rotor: Node3D
var stun_bubble: MeshInstance3D
var stun_z: PuffWorldLabel
var flash: MeshInstance3D
var health_root: Node3D
var health_fill: MeshInstance3D
var health_width := 1.0
var bar_fill_mat: StandardMaterial3D
var bob_time := 0.0
var shadow: MeshInstance3D
var alert_ring: MeshInstance3D
var behavior := "charger"
var local_height := 1.0
var elite := false


func setup(enemy: Dictionary) -> void:
	enemy_id = str(enemy.get("id", ""))
	robot_type = str(enemy.get("type", "can"))
	behavior = str(enemy.get("behavior", "charger"))
	local_height = float(enemy.get("height", 1.0))
	elite = bool(enemy.get("elite", false))
	_build(str(enemy.get("color", "#F28C7A")), str(enemy.get("accent", "#FFD166")))


func _ready() -> void:
	if body_group == null:
		setup({"id": "can", "type": "can", "color": "#F28C7A", "accent": "#FFD166"})


func _build(hex: String, accent: String) -> void:
	model_root = Node3D.new()
	model_root.name = "Model"
	model_root.scale = Vector3.ONE * 1.08
	add_child(model_root)
	body_group = Node3D.new()
	body_group.name = "BodyGroup"
	model_root.add_child(body_group)
	match robot_type:
		"can":
			_build_can(hex, accent)
		"sprinkler":
			_build_sprinkler(hex, accent)
		"shield":
			_build_shield(hex, accent)
		"flyer":
			_build_flyer(hex, accent)
		_:
			_build_can(hex, accent)
	shadow = PuffMeshKit.shadow_blob(self, Vector3(0, 0.018, 0), 0.42)
	alert_ring = PuffMeshKit.cylinder(self, Vector3(0, 0.025, 0), 0.52, 0.02, "#FF8E6B", 18, Vector3.ZERO, 0.0, "AlertRing")
	alert_ring.material_override = PuffMeshKit.material("#FF8E6B", 0.6, true)
	alert_ring.visible = false
	alert_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_build_health_bar(hex)
	if elite:
		PuffMeshKit.cylinder(self, Vector3(0, local_height + 0.62, 0), 0.2, 0.035, "#FFD166", 14, Vector3.ZERO, 1.4, "EliteHalo")
		PuffMeshKit.ico(self, Vector3(0, local_height + 0.86, 0), 0.075, "#FFF3D6", 2.0, "EliteStar")
	stun_bubble = PuffMeshKit.sphere(self, Vector3(0, local_height * 0.55, 0), local_height * 0.68, "#9EE7D6", 9, 5, 0.0, "StunBubble")
	stun_bubble.material_override = PuffMeshKit.material("#9EE7D6", 0.25, true)
	stun_bubble.visible = false
	stun_z = PuffWorldLabel.new()
	stun_z.name = "StunLabel"
	stun_z.setup("z z", Vector3(0.1, local_height + 0.42, 0.2), null, "#FFF3D6", 34, 0.005, [])
	stun_z.visible = false
	add_child(stun_z)
	flash = PuffMeshKit.ico(self, Vector3(0, local_height * 0.5, 0), local_height * 0.55, "#FFFFFF", 0.0, "Flash")
	flash.material_override = PuffMeshKit.material("#FFFFFF", 2.0, true)
	flash.visible = false
	PuffMeshKit.heroify(self)


func _build_can(hex: String, accent: String) -> void:
	PuffMeshKit.cylinder(body_group, Vector3(0, 0.48, 0), 0.35, 0.58, hex, 9, Vector3.ZERO, 0.0, "CanBody")
	PuffMeshKit.cylinder(body_group, Vector3(0, 0.78, 0), 0.37, 0.07, accent, 9, Vector3.ZERO, 0.15, "Lid")
	PuffMeshKit.box(body_group, Vector3(0.365, 0.58, 0), Vector3(0.07, 0.2, 0.22), "#173C46", Vector3.ZERO, 0.0, "Face")
	for z in [-0.065, 0.065]:
		var eye := PuffMeshKit.sphere(body_group, Vector3(0.405, 0.6, z), 0.052, "#FFF3D6", 7, 4, 1.4, "Eye")
		eye.scale = Vector3(0.5, 1.0, 1.0)
		PuffMeshKit.box(body_group, Vector3(0.414, 0.67, z), Vector3(0.025, 0.045, 0.075), "#173C46", Vector3(0, 0, 12 if z < 0.0 else -12), 0.0, "Brow")
	PuffMeshKit.box(body_group, Vector3(0.414, 0.535, 0), Vector3(0.025, 0.028, 0.085), "#173C46", Vector3.ZERO, 0.0, "Mouth")
	_add_top_identity(0.828, 0.25, hex, accent, "round")
	PuffMeshKit.box(body_group, Vector3(-0.02, 0.92, 0), Vector3(0.045, 0.24, 0.045), "#3A3E52", Vector3(0, 0, 14), 0.0, "Stem")
	PuffMeshKit.ico(body_group, Vector3(-0.05, 1.06, 0), 0.06, accent, 0.9, "Bulb")
	for z in [-0.2, 0.2]:
		PuffMeshKit.capsule(body_group, Vector3(0, 0.19, z), 0.08, 0.22, "#3A3E52", Vector3.ZERO, 0.0, "Leg")
		PuffMeshKit.box(body_group, Vector3(0.08, 0.04, z), Vector3(0.24, 0.1, 0.14), "#3A3E52", Vector3.ZERO, 0.0, "Foot")
	PuffMeshKit.box(body_group, Vector3(-0.18, 0.22, 0), Vector3(0.08, 0.18, 0.24), "#FFF3D6", Vector3.ZERO, 0.0, "Bumper")


func _build_sprinkler(hex: String, accent: String) -> void:
	PuffMeshKit.cylinder(body_group, Vector3(0, 0.12, 0), 0.4, 0.2, "#3A3E52", 10, Vector3.ZERO, 0.0, "WheelBase")
	PuffMeshKit.box(body_group, Vector3(0, 0.4, 0), Vector3(0.44, 0.55, 0.5), hex, Vector3.ZERO, 0.0, "Tank")
	PuffMeshKit.cylinder(body_group, Vector3(0, 0.75, 0), 0.2, 0.42, accent, 8, Vector3.ZERO, 0.0, "Neck")
	PuffMeshKit.cylinder(body_group, Vector3(0, 0.98, 0), 0.31, 0.16, hex, 9, Vector3.ZERO, 0.0, "Head")
	PuffMeshKit.cylinder(body_group, Vector3(0.33, 0.98, 0), 0.08, 0.32, "#3A3E52", 7, Vector3(0, 0, 90), 0.0, "Nozzle")
	PuffMeshKit.box(body_group, Vector3(0.315, 1.02, 0), Vector3(0.05, 0.16, 0.24), "#173C46", Vector3.ZERO, 0.0, "FacePlate")
	PuffMeshKit.sphere(body_group, Vector3(0.35, 1.045, -0.06), 0.045, "#FFF3D6", 7, 4, 1.2, "FaceEye")
	PuffMeshKit.sphere(body_group, Vector3(0.35, 1.045, 0.06), 0.045, "#FFF3D6", 7, 4, 1.2, "FaceEye2")
	PuffMeshKit.box(body_group, Vector3(0.365, 1.10, 0), Vector3(0.025, 0.035, 0.2), "#173C46", Vector3(0, 0, -8), 0.0, "Brow")
	_add_top_identity(1.072, 0.21, hex, accent, "square")
	PuffMeshKit.box(body_group, Vector3(0, 0.41, 0.27), Vector3(0.14, 0.28, 0.04), accent, Vector3.ZERO, 0.2, "Gauge")
	PuffMeshKit.box(body_group, Vector3(-0.2, 0.88, 0.16), Vector3(0.05, 0.55, 0.05), "#3A3E52", Vector3(0, 0, 13), 0.0, "Antenna")
	PuffMeshKit.ico(body_group, Vector3(-0.26, 1.16, 0.16), 0.06, accent, 1.4, "AntennaTip")
	for x in [-0.13, 0.13]:
		PuffMeshKit.cylinder(body_group, Vector3(x, 0.23, 0), 0.12, 0.06, "#FFF3D6", 8, Vector3(0, 0, 90), 0.0, "Wheel")


func _build_shield(hex: String, accent: String) -> void:
	PuffMeshKit.box(body_group, Vector3(0, 0.55, 0), Vector3(0.75, 0.76, 0.78), hex, Vector3.ZERO, 0.0, "Block")
	PuffMeshKit.box(body_group, Vector3(0.365, 0.58, 0), Vector3(0.12, 0.42, 0.56), "#173C46", Vector3.ZERO, 0.0, "VisorSlot")
	for z in [-0.13, 0.13]:
		PuffMeshKit.sphere(body_group, Vector3(0.435, 0.58, z), 0.07, "#FFF3D6", 8, 4, 1.6, "Eye")
		PuffMeshKit.box(body_group, Vector3(0.445, 0.66, z), Vector3(0.025, 0.05, 0.12), "#173C46", Vector3(0, 0, 10 if z < 0.0 else -10), 0.0, "Brow")
	var shield := PuffMeshKit.make_mesh_instance(PuffMeshKit.shield_mesh(), PuffMeshKit.material(accent, 0.1), "ShieldPlate")
	shield.position = Vector3(0.50, 0.56, 0)
	shield.rotation_degrees.z = -12
	body_group.add_child(shield)
	PuffMeshKit.box(body_group, Vector3(0.625, 0.88, 0), Vector3(0.035, 0.065, 0.82), "#9EE7D6", Vector3(0, 0, -12), 1.3, "ShieldEdge")
	PuffMeshKit.box(body_group, Vector3(0.635, 0.55, 0), Vector3(0.025, 0.26, 0.42), "#9EE7D6", Vector3(0, 0, -12), 1.0, "ShieldCore")
	for z in [-0.24, 0.24]:
		PuffMeshKit.cylinder(body_group, Vector3(0, 0.18, z), 0.16, 0.09, "#3A3E52", 8, Vector3(0, 0, 90), 0.0, "Wheel")
	PuffMeshKit.box(body_group, Vector3(-0.28, 0.9, 0), Vector3(0.2, 0.2, 0.58), "#FFF3D6", Vector3.ZERO, 0.0, "BackPack")
	PuffMeshKit.cylinder(body_group, Vector3(-0.45, 0.98, 0.2), 0.04, 0.55, "#3A3E52", 5, Vector3(0, 0, 18), 0.0, "Antenna")
	_add_top_identity(0.946, 0.27, hex, accent, "shield")


func _build_flyer(hex: String, accent: String) -> void:
	PuffMeshKit.sphere(body_group, Vector3(0, 0.36, 0), 0.34, hex, 8, 5, 0.0, "Balloon")
	PuffMeshKit.cylinder(body_group, Vector3(0, 0.66, 0), 0.21, 0.08, accent, 8, Vector3.ZERO, 0.15, "Hat")
	PuffMeshKit.box(body_group, Vector3(0.345, 0.34, 0), Vector3(0.06, 0.22, 0.23), "#173C46", Vector3.ZERO, 0.0, "Face")
	for z in [-0.07, 0.07]:
		PuffMeshKit.sphere(body_group, Vector3(0.38, 0.36, z), 0.045, "#FFF3D6", 7, 4, 1.5, "Eye")
	PuffMeshKit.box(body_group, Vector3(0.385, 0.285, 0), Vector3(0.02, 0.022, 0.08), "#173C46", Vector3.ZERO, 0.0, "Smile")
	_add_top_identity(0.712, 0.17, hex, accent, "round")
	PuffMeshKit.ico(body_group, Vector3(0, 0.1, 0), 0.08, accent, 1.8, "BottomLight")
	rotor = Node3D.new()
	rotor.position = Vector3(0, 0.81, 0)
	body_group.add_child(rotor)
	PuffMeshKit.cylinder(rotor, Vector3(0, 0, 0), 0.04, 0.32, "#3A3E52", 5, Vector3(0, 0, 90), 0.0, "RotorBar")
	PuffMeshKit.sphere(rotor, Vector3(0.24, 0, 0), 0.08, "#FFF3D6", 6, 3, 0.0, "RotorTipA")
	PuffMeshKit.sphere(rotor, Vector3(-0.24, 0, 0), 0.08, "#9EE7D6", 6, 3, 0.0, "RotorTipB")
	for z in [-0.26, 0.26]:
		PuffMeshKit.box(body_group, Vector3(-0.12, 0.22, z), Vector3(0.18, 0.05, 0.2), accent, Vector3(0, 0, 14), 0.2, "Fin")


func _add_top_identity(top_y: float, radius: float, hex: String, accent: String, shape: String) -> void:
	# 顶面识别层压到 0.02 m 高，不改变碰撞与身体轮廓。
	var dark := "#" + PuffMeshKit.color_of(hex).darkened(0.24).to_html(false)
	var plate := PuffMeshKit.cylinder(body_group, Vector3(0, top_y, 0), radius, 0.02, dark, 10, Vector3.ZERO, 0.0, "TopPlate")
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var marker: MeshInstance3D
	match shape:
		"square":
			marker = PuffMeshKit.box(body_group, Vector3(0.08, top_y + 0.018, 0), Vector3(radius * 0.85, 0.022, 0.11), accent, Vector3(0, 18, 0), 0.0, "TopArrow")
		"shield":
			marker = PuffMeshKit.make_mesh_instance(PuffMeshKit.shield_mesh(), PuffMeshKit.material(accent), "TopArrow")
			marker.scale = Vector3(0.42, 0.022, 0.42)
			marker.position = Vector3(0.02, top_y + 0.025, 0)
			marker.rotation_degrees.z = 90
			body_group.add_child(marker)
		_:
			marker = PuffMeshKit.cone(body_group, Vector3(0.10, top_y + 0.02, 0), radius * 0.42, 0.026, accent, 3, Vector3(0, 90, 90), 0.0, "TopArrow")
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.set_meta("top_identity", true)
	marker.set_meta("top_identity", true)


func _build_health_bar(hex: String) -> void:
	health_root = Node3D.new()
	health_root.name = "HealthBar"
	health_root.position = Vector3(0, local_height + 0.28, 0.3)
	add_child(health_root)
	health_width = 0.95
	var back_mat := PuffMeshKit.overlay_material("#102E2C", 0.8)
	var back_mesh := BoxMesh.new()
	back_mesh.size = Vector3(health_width + 0.06, 0.11, 0.015)
	var back := MeshInstance3D.new()
	back.mesh = back_mesh
	back.material_override = back_mat
	health_root.add_child(back)
	bar_fill_mat = PuffMeshKit.overlay_material(hex, 1.0)
	var fill_mesh := BoxMesh.new()
	fill_mesh.size = Vector3(health_width, 0.07, 0.02)
	health_fill = MeshInstance3D.new()
	health_fill.mesh = fill_mesh
	health_fill.material_override = bar_fill_mat
	health_fill.position = Vector3(0, 0, 0.012)
	health_root.add_child(health_fill)
	health_root.visible = false


func update_from_sim(enemy: Dictionary, delta: float, sim: PuffRunSim) -> void:
	bob_time += delta
	var reduced := PuffAccessibility.reduced_motion
	var alive := bool(enemy["alive"])
	var dying := float(enemy["dying"]) > 0.0
	# 击败时先播放收缩/旋转，碎片延后爆开，最后再隐藏整个机器人。
	visible = alive or dying
	if not visible:
		return
	var hover_height := float(enemy.get("hover", 0.0)) if str(enemy.get("behavior", "charger")) == "flyer" else 0.0
	var render_pos := sim.render_position(enemy)
	global_position = Vector3(render_pos.x, hover_height, render_pos.y)
	var face_angle := float(enemy.get("face_angle", 0.0))
	var turn := 1.0 - exp(-float(sim.tuning.get("unit_turn_response", 10.0)) * delta)
	model_root.rotation.y = lerp_angle(model_root.rotation.y, -face_angle, turn)
	health_root.rotation.x = -0.78
	if shadow != null:
		shadow.position.y = -hover_height + 0.018
	var stun := float(enemy["stun"]) > 0.0
	var windup := clampf(1.0 - float(enemy["attack_cd"]) / float(sim.tuning.get("enemy_attack_windup", 0.38)), 0.0, 1.0)
	var threat := bool(enemy.get("threat", false)) and windup > 0.0
	if alert_ring != null:
		alert_ring.visible = threat and not stun and not dying
		if threat:
			var pulse := 1.0 + (sin(bob_time * 14.0) * 0.12 if not reduced else 0.0)
			alert_ring.scale = Vector3(pulse, 1.0, pulse)
	var speed := sim.render_scalar(enemy, "actual_speed")
	var base_speed := maxf(0.1, float(enemy.get("speed", 1.0)))
	var move_ratio := clampf(speed / base_speed, 0.0, 1.0)
	var walk_phase := sim.render_scalar(enemy, "walk_time")
	var travel := Vector2(float(enemy["x"]) - float(enemy.get("prev_x", enemy["x"])), float(enemy["y"]) - float(enemy.get("prev_y", enemy["y"])))
	var side_velocity := -travel.x * sin(face_angle) + travel.y * cos(face_angle)
	var hover_bob := sin(walk_phase * 2.0 + float(enemy["anim_phase"])) * 0.05 * move_ratio if not reduced else 0.0
	if str(enemy["behavior"]) == "flyer":
		body_group.position.y = 0.08 + hover_bob
		shadow.position.y = -float(enemy["height"]) * 0.5 + 0.02
		if rotor != null and not reduced and not dying:
			rotor.rotation.y += delta * 9.0 * (0.35 + move_ratio)
	else:
		body_group.position.y = absf(sin(walk_phase * 2.0)) * 0.045 * move_ratio if not reduced else 0.0
	var move_tilt := -clampf(side_velocity / maxf(0.01, base_speed), -1.0, 1.0) * 0.09 * move_ratio if not reduced else 0.0
	var attack_lean := -windup * 0.18 if threat and not reduced else 0.0
	var hit_flash := float(enemy["hit_flash"])
	var hit_press := clampf(hit_flash / 0.09, 0.0, 1.0) * 0.08 if not reduced else 0.0
	body_group.scale = Vector3(1.0 + hit_press, 1.0 - hit_press, 1.0 + hit_press)
	if stun:
		stun_bubble.visible = true
		stun_z.visible = true
		body_group.rotation.z = (sin(bob_time * 2.2) * 0.08 if not reduced else 0.0) + move_tilt
		stun_bubble.scale = Vector3.ONE * (1.0 + (sin(bob_time * 3.0) * 0.05 if not reduced else 0.0))
	else:
		stun_bubble.visible = false
		stun_z.visible = false
		body_group.rotation.z = lerpf(body_group.rotation.z, move_tilt + attack_lean, 1.0 - exp(-12.0 * delta))
	body_group.rotation.x = lerpf(body_group.rotation.x, windup * 0.08 if threat and not reduced else 0.0, 1.0 - exp(-12.0 * delta))
	flash.visible = hit_flash > 0.0
	if hit_flash > 0.0:
		flash.scale = Vector3.ONE * (1.0 + hit_flash * 4.0)
	health_root.visible = not dying and float(enemy["health"]) < float(enemy["max_health"])
	stun_bubble.visible = stun_bubble.visible and not dying
	stun_z.visible = stun_z.visible and not dying
	alert_ring.visible = alert_ring.visible and not dying
	if dying:
		var death_duration := maxf(0.01, float(sim.tuning.get("enemy_death_duration", 0.8)))
		var progress := 1.0 if reduced else clampf(1.0 - float(enemy["dying"]) / death_duration, 0.0, 1.0)
		var collapse := 1.0 - progress * 0.72
		model_root.scale = Vector3.ONE * (1.08 * maxf(0.08, collapse))
		model_root.rotation.y += delta * (0.0 if reduced else 7.0) * (1.0 - progress * 0.5)
		body_group.rotation.z += delta * (0.0 if reduced else 4.0)
		shadow.scale = Vector3(1.0, maxf(0.25, collapse), PuffMeshKit.CONTACT_STRETCH * maxf(0.25, collapse))
	else:
		model_root.scale = Vector3.ONE * 1.08
		shadow.scale = Vector3(1.0, 1.0, PuffMeshKit.CONTACT_STRETCH)
	var hp := float(enemy["health"])
	var max_hp := float(enemy["max_health"])
	var ratio := clampf(hp / maxf(0.001, max_hp), 0.0, 1.0)
	health_fill.scale.x = ratio
	health_fill.position.x = -health_width * 0.5 * (1.0 - ratio)
	var fill_hex := "#FFD166" if elite or (behavior == "shield" and float(enemy["shield_broken"]) > 0.0) else str(enemy["color"])
	bar_fill_mat = PuffMeshKit.overlay_material(fill_hex, 1.0)
	health_fill.material_override = bar_fill_mat
