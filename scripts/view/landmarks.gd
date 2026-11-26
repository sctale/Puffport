class_name PuffLandmarks
extends RefCounted

# 背景地标全部是原创 procedural low-poly，只做构图，不参与碰撞。
const MINT_COLOR := "#9EE7D6"


static func add_sun(parent: Node3D, pos: Vector3, size_value: float) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var sun_mat := StandardMaterial3D.new()
	sun_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sun_mat.albedo_color = Color("#FFE2A8")
	sun_mat.emission_enabled = true
	sun_mat.emission = Color("#FFD592")
	sun_mat.emission_energy_multiplier = 0.9
	var sun := PuffMeshKit.sphere(root, Vector3.ZERO, size_value, "#FFE2A8", 12, 6, 0.0, "Sun")
	sun.material_override = sun_mat
	sun.scale = Vector3(1.0, 1.0, 0.14)
	sun.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var halo := PuffMeshKit.sphere(root, Vector3(0, 0, -0.3), size_value * 1.18, "#FFD59B", 12, 6, 0.0, "SunHalo")
	halo.scale = Vector3(1.0, 1.0, 0.08)
	var halo_mat := StandardMaterial3D.new()
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.albedo_color = Color(1.0, 0.83, 0.6, 0.16)
	halo.material_override = halo_mat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func add_greenhouse(parent: Node3D, pos: Vector3, scale_value: float, zone: Dictionary, font: Font) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_value
	parent.add_child(root)
	var accent := str(zone.get("accent", "#FFD166"))
	PuffMeshKit.cylinder(root, Vector3(0, 0.2, 0), 3.1, 0.4, "#B99670", 10, Vector3.ZERO, 0.0, "GHBase")
	PuffMeshKit.cylinder(root, Vector3(0, 0.45, 0), 2.55, 0.14, "#4B7B68", 10, Vector3.ZERO, 0.0, "GHSoil")
	var dome_mesh := SphereMesh.new()
	dome_mesh.radius = 2.9
	dome_mesh.height = 2.3
	dome_mesh.radial_segments = 12
	dome_mesh.rings = 5
	dome_mesh.is_hemisphere = true
	var dome := MeshInstance3D.new()
	dome.mesh = dome_mesh
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.43, 0.82, 0.72, 0.27)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass_mat.roughness = 0.24
	glass_mat.metallic = 0.08
	glass_mat.emission_enabled = true
	glass_mat.emission = Color("#6BD8C4")
	glass_mat.emission_energy_multiplier = 0.08
	dome.material_override = glass_mat
	dome.position = Vector3(0, 0.48, 0)
	root.add_child(dome)
	for z in [-1.9, -0.65, 0.65, 1.9]:
		var previous := Vector3(-2.9, 0.5, z)
		for i in range(1, 8):
			var angle := PI * float(i) / 7.0
			var next := Vector3(cos(angle) * 2.9, 0.5 + sin(angle) * 2.0, z)
			PuffMeshKit.box_between(root, previous, next, 0.075, "#396A60", 0.0, "GHRib")
			previous = next
	PuffMeshKit.box(root, Vector3(0, 2.5, 0), Vector3(5.5, 0.09, 0.09), "#396A60", Vector3.ZERO, 0.0, "GHTopBeam")
	# 温室内部的暖灯与彩色种植箱，让玻璃棚成为有内容的视觉中心。
	for i in 3:
		var lx2 := -1.6 + i * 1.6
		PuffMeshKit.ico(root, Vector3(lx2, 1.55, 0.6), 0.075, "#FFD166", 1.6, "GHLantern")
		PuffMeshKit.box(root, Vector3(lx2, 0.58, -0.4), Vector3(0.9, 0.38, 0.6), "#8A5B44", Vector3.ZERO, 0.0, "GHPlanter")
		var bush := PuffMeshKit.ico(root, Vector3(lx2, 0.85, -0.4), 0.28, "#4F8F7D" if i % 2 == 0 else "#7FB89A", 0.0, "GHBush")
		bush.scale = Vector3(0.8, 1.0, 0.8)
	PuffMeshKit.ico(root, Vector3(0, 2.58, 0), 0.13, "#FFD166", 1.8, "GHBeacon")
	for i in 4:
		var lx := -1.5 + i * 1.0
		PuffMeshKit.cylinder(root, Vector3(lx, 0.95, -0.2), 0.05, 1.0, "#4F8F7D", 5, Vector3(0, 0, (i - 1.5) * 3), 0.0, "GHStem")
		var leaf := PuffMeshKit.ico(root, Vector3(lx, 1.5, -0.2), 0.36, "#4F8F7D" if i % 2 == 0 else "#74A98F", 0.0, "GHLeaf")
		leaf.scale = Vector3(0.7, 1.3, 0.7)
	# 温室小门：深绿框、薄荷玻璃和小圆窗，避免变成一块空白色卡。
	PuffMeshKit.box(root, Vector3(0, 0.8, 2.8), Vector3(1.02, 1.12, 0.15), "#355F57", Vector3.ZERO, 0.0, "GHDoorFrame")
	PuffMeshKit.box(root, Vector3(0, 0.8, 2.9), Vector3(0.78, 0.9, 0.035), "#9EE7D6", Vector3.ZERO, 0.15, "GHDoorGlass")
	PuffMeshKit.cylinder(root, Vector3(0, 0.92, 2.93), 0.2, 0.04, "#FFF3D6", 12, Vector3(90, 0, 0), 0.5, "GHPorthole")
	PuffMeshKit.cylinder(root, Vector3(0, 0.92, 2.96), 0.13, 0.03, "#355F57", 12, Vector3(90, 0, 0), 0.0, "GHPortholeInner")
	PuffMeshKit.box(root, Vector3(0, 1.23, 2.89), Vector3(0.9, 0.06, 0.05), "#355F57", Vector3.ZERO, 0.0, "GHDoorTopBar")
	PuffMeshKit.box(root, Vector3(0, 0.32, 2.89), Vector3(0.9, 0.08, 0.05), "#355F57", Vector3.ZERO, 0.0, "GHDoorBottomBar")
	PuffMeshKit.ico(root, Vector3(0.32, 0.72, 2.96), 0.045, accent, 0.6, "GHDoorHandle")
	_shadows_off(root)


static func add_crane(parent: Node3D, pos: Vector3, scale_value: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_value
	parent.add_child(root)
	PuffMeshKit.box(root, Vector3(0, 0.3, 0), Vector3(2.3, 0.6, 2.0), "#506C77", Vector3.ZERO, 0.0, "CraneBase")
	PuffMeshKit.box(root, Vector3(0, 3.8, 0), Vector3(0.45, 7.0, 0.45), "#8Fb2BF", Vector3.ZERO, 0.0, "Mast")
	PuffMeshKit.box(root, Vector3(0, 7.2, 0), Vector3(0.28, 0.28, 5.6), "#8FB2BF", Vector3.ZERO, 0.0, "Boom")
	PuffMeshKit.box(root, Vector3(-0.85, 7.2, -1.8), Vector3(0.15, 0.15, 2.2), "#8FB2BF", Vector3.ZERO, 0.0, "BoomBack")
	PuffMeshKit.box(root, Vector3(0.1, 7.55, 0), Vector3(0.7, 0.2, 0.5), "#F28C7A", Vector3.ZERO, 0.0, "Cabin")
	PuffMeshKit.cylinder(root, Vector3(0.2, 8.0, 0), 0.04, 2.3, "#3A3E52", 5, Vector3(0, 0, 35), 0.0, "Cable")
	PuffMeshKit.box(root, Vector3(1.1, 5.9, 0), Vector3(1.2, 1.0, 1.0), "#B98458", Vector3.ZERO, 0.0, "HangingCrate")
	PuffMeshKit.box(root, Vector3(1.1, 5.9, 0), Vector3(1.05, 0.08, 0.56), "#FFD166", Vector3.ZERO, 0.4, "CargoBand")
	PuffMeshKit.ico(root, Vector3(0, 7.75, 0), 0.13, "#F28C7A", 2.0, "CraneLight")
	_shadows_off(root)


static func add_water_tower(parent: Node3D, pos: Vector3, scale_value: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_value
	parent.add_child(root)
	for x in [-0.65, 0.65]:
		for z in [-0.65, 0.65]:
			PuffMeshKit.box(root, Vector3(x, 1.4, z), Vector3(0.14, 2.8, 0.14), "#6C8B98", Vector3.ZERO, 0.0, "TowerLeg")
	PuffMeshKit.cylinder(root, Vector3(0, 3.15, 0), 1.3, 1.4, "#93B3BE", 10, Vector3.ZERO, 0.0, "TowerTank")
	PuffMeshKit.cylinder(root, Vector3(0, 3.85, 0), 1.37, 0.14, "#FFD166", 10, Vector3.ZERO, 0.0, "TowerRim")
	PuffMeshKit.cone(root, Vector3(0, 4.32, 0), 1.2, 0.55, "#506C77", 10, Vector3.ZERO, 0.0, "TowerRoof")
	PuffMeshKit.cylinder(root, Vector3(0.75, 1.9, 0.45), 0.08, 1.7, "#D9B56A", 6, Vector3(0, 0, 90), 0.0, "TowerPipe")
	PuffMeshKit.ico(root, Vector3(0, 4.7, 0), 0.16, "#F28C7A", 1.5, "TowerLight")
	PuffMeshKit.box(root, Vector3(0, 3.0, 1.33), Vector3(1.2, 0.4, 0.05), "#214B4A", Vector3.ZERO, 0.0, "TankSign")
	PuffMeshKit.ico(root, Vector3(-0.3, 3.0, 1.38), 0.1, "#9EE7D6", 1.3, "TankBubble")
	_shadows_off(root)


static func add_foreground_cluster(parent: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	for i in 3:
		var leaf := PuffMeshKit.ico(root, Vector3(i * 0.38 - 0.4, i * 0.22, i * 0.05), 0.46 - i * 0.07, "#3F7C6D", 0.0, "FGLeaf")
		leaf.scale = Vector3(0.55, 1.55, 0.42)
		leaf.rotation_degrees = Vector3(0, i * 40, -12 + i * 8)
	PuffMeshKit.cylinder(root, Vector3(0, -0.2, 0), 0.04, 0.8, "#355F57", 5, Vector3(0, 0, -10), 0.0, "FGStem")
	_shadows_off(root)


static func add_cloud_scale(parent: Node3D, pos: Vector3, scale_value: float) -> void:
	var cloud := Node3D.new()
	cloud.position = pos
	parent.add_child(cloud)
	for i in 4:
		var puff := PuffMeshKit.ico(cloud, Vector3(float(i) * scale_value * 0.75 - scale_value * 1.1, sin(float(i) * 1.4) * scale_value * 0.14, (i % 2) * 0.45), scale_value * (0.55 + (i % 2) * 0.15), "#FFE6CE", 0.0, "Cloud")
		puff.scale = Vector3(1.7, 0.55, 0.9)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _shadows_off(root: Node) -> void:
	var meshes := root.find_children("*", "MeshInstance3D", true, false)
	for mesh in meshes:
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func add_sky_tower(parent: Node3D, pos: Vector3, scale_value: float, zone: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "SkyTower"
	root.position = pos
	root.scale = Vector3.ONE * scale_value
	parent.add_child(root)
	var ground := str(zone.get("ground", "#8CBF9E"))
	var accent := str(zone.get("accent", "#FFD166"))
	var deck := "#" + PuffMeshKit.color_of(ground).darkened(0.18).to_html(false)
	var pale := "#" + PuffMeshKit.color_of(ground).lightened(0.2).to_html(false)
	var metal := "#47706C"
	# 悬浮岛基座与斜拉索
	PuffMeshKit.cylinder(root, Vector3(0, -0.3, 0), 2.2, 0.38, deck, 9, Vector3.ZERO, 0.0, "STBase")
	PuffMeshKit.cone(root, Vector3(0, -2.15, 0), 1.85, 2.9, "#" + PuffMeshKit.color_of(ground).darkened(0.32).to_html(false), 9, Vector3(0, 0, 180), 0.0, "STRock")
	for i in 4:
		var ang := PI * 0.5 + i * PI * 0.5
		var a := Vector3(cos(ang) * 1.65, -0.2, sin(ang) * 1.0)
		PuffMeshKit.box_between(root, a, Vector3(0, 5.2, 0), 0.045, "#6E8A7B", 0.0, "STCable")
	# 主桅杆
	PuffMeshKit.cylinder(root, Vector3(0, 4.7, 0), 0.13, 9.4, metal, 7, Vector3.ZERO, 0.0, "STMast")
	PuffMeshKit.cylinder(root, Vector3(0, 5.4, 0), 0.28, 0.22, accent, 8, Vector3.ZERO, 0.5, "STMastRing")
	# 三层温室平台
	for i in 3:
		var fy := 1.4 + i * 2.55
		var rad := 2.05 - i * 0.2
		PuffMeshKit.cylinder(root, Vector3(0, fy, 0), rad, 0.24, pale, 10, Vector3.ZERO, 0.0, "STDeck")
		PuffMeshKit.cylinder(root, Vector3(0, fy + 0.15, 0), rad + 0.05, 0.07, accent, 10, Vector3.ZERO, 0.35, "STRim")
		var dome_mesh := SphereMesh.new()
		dome_mesh.radius = rad * 0.82
		dome_mesh.height = 0.95
		dome_mesh.radial_segments = 10
		dome_mesh.rings = 4
		dome_mesh.is_hemisphere = true
		var dome := MeshInstance3D.new()
		dome.mesh = dome_mesh
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.55, 0.86, 0.78, 0.2)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		glass.roughness = 0.3
		glass.metallic = 0.06
		dome.material_override = glass
		dome.position = Vector3(0, fy + 0.18, 0)
		root.add_child(dome)
		# 内部植物剪影
		for j in 3:
			var px := (float(j) - 1.0) * rad * 0.45
			var leaf := PuffMeshKit.ico(root, Vector3(px, fy + 0.7 + (j % 2) * 0.15, 0.1), 0.45, "#4F8F7D" if j % 2 == 0 else "#7FB89A", 0.0, "STLeaf")
			leaf.scale = Vector3(0.72, 1.25, 0.72)
		for z in [-rad * 0.8, rad * 0.8]:
			PuffMeshKit.ico(root, Vector3(0, fy + 0.36, z), 0.09, accent, 1.2, "STLamp")
	# 顶部观察舱
	PuffMeshKit.sphere(root, Vector3(0, 9.3, 0), 0.65, MINT_COLOR, 9, 5, 0.2, "STCupola")
	PuffMeshKit.cone(root, Vector3(0, 10.15, 0), 0.92, 0.9, "#4E7A6F", 8, Vector3.ZERO, 0.0, "STRoof")
	PuffMeshKit.ico(root, Vector3(0, 10.75, 0), 0.16, accent, 2.2, "STBeacon")
	PuffMeshKit.box(root, Vector3(0.65, 10.6, 0), Vector3(0.85, 0.28, 0.04), accent, Vector3(0, 0, -14), 0.35, "STFlag")
	# 吊篮
	PuffMeshKit.box(root, Vector3(1.3, 3.7, 0.2), Vector3(0.5, 0.5, 0.42), "#B98458", Vector3.ZERO, 0.0, "STBasket")
	PuffMeshKit.box_between(root, Vector3(1.3, 3.95, 0.2), Vector3(0.15, 5.2, 0), 0.025, "#6E8A7B", 0.0, "STBasketRope")
	_shadows_off(root)


static func add_cloud_bank(parent: Node3D, pos: Vector3, scale_value: float) -> void:
	var root := Node3D.new()
	root.name = "CloudBank"
	root.position = pos
	root.scale = Vector3.ONE * scale_value
	parent.add_child(root)
	var colors := ["#FFE7D2", "#FFDCC4", "#FFF0DE"]
	for i in 4:
		var puff := PuffMeshKit.ico(root, Vector3((float(i) - 1.5) * 1.9, sin(float(i) * 1.8) * 0.25, -float(i) * 0.25), 1.25 + (i % 2) * 0.3, colors[i % 3], 0.0, "CloudPuff")
		puff.scale = Vector3(1.8, 0.38, 1.0)
	_shadows_off(root)


static func add_sky_balloon(parent: Node3D, pos: Vector3, scale_value: float, accent: String = "#F28C7A") -> void:
	var root := Node3D.new()
	root.name = "SkyBalloon"
	root.position = pos
	root.scale = Vector3.ONE * scale_value
	parent.add_child(root)
	PuffMeshKit.sphere(root, Vector3.ZERO, 1.35, accent, 9, 5, 0.06, "Balloon")
	PuffMeshKit.sphere(root, Vector3(-0.38, 0.12, 0.1), 1.25, "#FFF0D2", 9, 5, 0.0, "BalloonStripe")
	PuffMeshKit.box(root, Vector3(0, -1.5, 0), Vector3(1.1, 0.55, 0.7), "#8A6F5B", Vector3.ZERO, 0.0, "Basket")
	PuffMeshKit.cylinder(root, Vector3(0, -1.1, 0), 0.03, 0.85, "#3A3E52", 5, Vector3.ZERO, 0.0, "RopeA")
	PuffMeshKit.cylinder(root, Vector3(0, -1.1, 0.2), 0.03, 0.85, "#3A3E52", 5, Vector3.ZERO, 0.0, "RopeB")
	PuffMeshKit.ico(root, Vector3(0, 0.05, 1.33), 0.12, "#FFD166", 0.6, "BalloonBadge")
	_shadows_off(root)
