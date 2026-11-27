class_name PuffPartnerRig
extends Node3D

const MINT := "#9EE7D6"
const TEAL := "#2E7D7A"
const CREAM := "#FFF3D6"
const GOLD := "#FFD166"

var body: Node3D
var ring: Node3D
var eye: MeshInstance3D
var glow: MeshInstance3D
var cargo_nodes: Array[MeshInstance3D] = []
var bob_time := 0.0


func _ready() -> void:
	_build()


func _build() -> void:
	scale = Vector3.ONE * 1.3
	body = Node3D.new()
	body.name = "Body"
	add_child(body)
	PuffMeshKit.sphere(body, Vector3(0, 0.18, 0), 0.19, MINT, 8, 5, 0.2, "Shell")
	PuffMeshKit.cylinder(body, Vector3(0, 0.35, 0), 0.13, 0.09, CREAM, 8, Vector3.ZERO, 0.0, "Cap")
	PuffMeshKit.cone(body, Vector3(0.02, 0.46, 0), 0.07, 0.12, TEAL, 6, Vector3.ZERO, 0.0, "Hat")
	PuffMeshKit.box(body, Vector3(0.15, 0.21, 0), Vector3(0.06, 0.16, 0.2), TEAL, Vector3.ZERO, 0.0, "FacePlate")
	var eye_mesh := PuffMeshKit.sphere(body, Vector3(0.195, 0.22, 0), 0.045, CREAM, 7, 4, 1.8, "Eye")
	eye = eye_mesh
	PuffMeshKit.box(body, Vector3(-0.09, 0.16, 0.18), Vector3(0.12, 0.22, 0.035), TEAL, Vector3(0, 0, 14), 0.0, "FinA")
	PuffMeshKit.box(body, Vector3(-0.09, 0.16, -0.18), Vector3(0.12, 0.22, 0.035), TEAL, Vector3(0, 0, -14), 0.0, "FinB")
	glow = PuffMeshKit.ico(body, Vector3(0, -0.03, 0), 0.095, GOLD, 2.6, "CoreGlow")
	ring = Node3D.new()
	ring.name = "Ring"
	ring.position = Vector3(0, 0.08, 0)
	body.add_child(ring)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.23
	torus.outer_radius = 0.27
	torus.rings = 14
	torus.ring_segments = 4
	var ring_mesh := MeshInstance3D.new()
	ring_mesh.mesh = torus
	ring_mesh.material_override = PuffMeshKit.material(CREAM, 0.35)
	ring.add_child(ring_mesh)
	# 载物小晶体
	for i in 2:
		var gem := PuffMeshKit.ico(body, Vector3(-0.22, 0.0, 0.13 - i * 0.26), 0.075, "#FFD166" if i == 0 else "#F7B2D9", 1.4, "Cargo%d" % i)
		gem.visible = false
		cargo_nodes.append(gem)
	var shadow := PuffMeshKit.shadow_blob(self, Vector3(0, -0.86, 0), 0.22)
	shadow.visible = true
	PuffMeshKit.heroify(self)


func update_from_sim(sim: PuffRunSim, delta: float) -> void:
	bob_time += delta
	var reduced := PuffAccessibility.reduced_motion
	var p := sim.partner
	var render_pos := sim.render_position(p)
	var player_pos := sim.render_position(sim.player)
	global_position = Vector3(render_pos.x, 0.86 + (0.0 if reduced else sin(bob_time * 3.2) * 0.06), render_pos.y)
	var to_player := player_pos - render_pos
	if to_player.length_squared() > 0.01:
		var turn := 1.0 - exp(-float(sim.tuning.get("unit_turn_response", 10.0)) * delta)
		body.rotation.y = lerp_angle(body.rotation.y, -atan2(to_player.y, to_player.x), turn)
	if not reduced:
		ring.rotation.x += delta * 0.7
		ring.rotation.y += delta * 0.35
		glow.scale = Vector3.ONE * (1.0 + sin(bob_time * 4.5) * 0.08)
		eye.rotation.z = sin(bob_time * 2.0) * 0.1
	else:
		glow.scale = Vector3.ONE
		eye.rotation.z = 0.0
	for i in cargo_nodes.size():
		cargo_nodes[i].visible = i < sim.partner_inventory.items.size()
		cargo_nodes[i].position.y = 0.0 if reduced else sin(bob_time * 3.0 + i) * 0.03


func update_home(delta: float) -> void:
	bob_time += delta
	body.position.y = sin(bob_time * 2.6) * 0.06 + 0.04
	ring.rotation.x += delta * 0.55
	ring.rotation.y += delta * 0.28
	glow.scale = Vector3.ONE * (1.0 + sin(bob_time * 3.7) * 0.07)
	eye.rotation.z = sin(bob_time * 1.5) * 0.06
	for cargo in cargo_nodes:
		cargo.visible = false
