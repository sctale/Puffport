class_name PuffWorldView
extends Node3D

const CREAM := "#FFF3D6"
const PEACH := "#FFB894"
const CORAL := "#F28C7A"
const MINT := "#9EE7D6"
const TEAL := "#2E7D7A"
const GOLD := "#FFD166"
const INK := "#214B4A"
const SKY_BLUE := "#82C4F4"
const MAX_ACTIVE_VFX := 128
const MAX_POOL_PER_KIND := 24
const MAX_PROJECTILE_NODES := 64
const MAX_PROJECTILE_POOL := 12

var camera: Camera3D
var world_env: WorldEnvironment
var sky_mat: ProceduralSkyMaterial
var sun_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var scene_root: Node3D
var bg_root: Node3D
var level_root: Node3D
var entity_root: Node3D
var fx_root: Node3D
var ui_font: Font
var far_ridge: MeshInstance3D
var cloud_band: MeshInstance3D
var backdrop_sun: MeshInstance3D
var sky_zone_id := ""
var sky_transition_active := false
var sky_transition_time := 0.0
var sky_from: Array[Color] = []
var sky_to: Array[Color] = []
var sky_write_count := 0

var sim: PuffRunSim
var sim_prev_x := 0.0
var sim_prev_y := 0.0
var mode := "boot"
var world_time := 0.0
var home_time := 0.0
var player_rig: PuffPlayerRig
var partner_rig: PuffPartnerRig
var pursuit_giant: PuffPursuitGiant
var enemy_rigs: Dictionary = {}
var loot_nodes: Dictionary = {}
var ammo_nodes: Dictionary = {}
var projectile_nodes: Dictionary = {}
var projectile_pool: Dictionary = {}
var gate_root: Node3D
var gate_portal_mat: StandardMaterial3D
var gate_beam_mat: StandardMaterial3D
var gate_beam: MeshInstance3D
var gate_progress := 0.0
var return_path_root: Node3D
var return_path_built := false
var core_beam: MeshInstance3D
var rotators: Array[Dictionary] = []
var level_zones: Array = []
var current_zone_index := 0
var camera_initialized := false
var cam_x := 0.0
var cam_y := 2.2
var cam_target_x := 0.0
var cam_target_y := 2.2
var shake_amount := 0.0
var home_balloon: Node3D
var motes_root: Node3D
var motes: Array[Dictionary] = []
var vfx_rng := RandomNumberGenerator.new()
var vfx_pools: Dictionary = {}
var vfx_active: Array[Dictionary] = []
var death_fragment_queue: Array[Dictionary] = []
var rail_charge_root: Node3D


func _ready() -> void:
	vfx_rng.seed = 7741
	_build_environment()
	ui_font = _load_font()
	_ensure_scene_root()


func _load_font() -> Font:
	if ResourceLoader.exists("res://assets/fonts/NotoSansSC-Subset.ttf"):
		return load("res://assets/fonts/NotoSansSC-Subset.ttf") as Font
	if ResourceLoader.exists("res://assets/fonts/NotoSansSC-VF.ttf"):
		return load("res://assets/fonts/NotoSansSC-VF.ttf") as Font
	return null


func _build_environment() -> void:
	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#F6B98E")
	sky_mat.sky_horizon_color = Color("#FFE0BC")
	sky_mat.ground_horizon_color = Color("#FFE0BC")
	sky_mat.ground_bottom_color = Color("#75B8B5")
	sky_mat.sky_curve = 0.18
	sky_mat.ground_curve = 0.08
	sky_mat.sun_angle_max = 14.0
	sky_mat.sun_curve = 0.08
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_energy_multiplier = 1.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color("#FFF0D8")
	env.ambient_light_energy = 0.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.94
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.08
	env.adjustment_brightness = 1.01
	env.fog_enabled = true
	env.fog_light_color = Color("#E8D5B8")
	env.fog_light_energy = 0.28
	env.fog_density = 0.0016
	env.fog_aerial_perspective = 0.35
	env.fog_sky_affect = 0.15
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.name = "SunLight"
	sun_light.rotation_degrees = Vector3(-44, -32, 0)
	sun_light.light_color = Color("#FFE2BE")
	sun_light.light_energy = 1.05
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 26.0
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun_light.shadow_bias = 0.04
	sun_light.shadow_normal_bias = 1.0
	# Compatibility 渲染器使用 1024 定向阴影图集，控制低端 Android 显存与填充。
	ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", 1024)
	add_child(sun_light)

	fill_light = DirectionalLight3D.new()
	fill_light.name = "FillLight"
	fill_light.rotation_degrees = Vector3(22, 148, 0)
	fill_light.light_color = Color("#9EE7D6")
	fill_light.light_energy = 0.34
	fill_light.shadow_enabled = false
	add_child(fill_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.name = "RimLight"
	rim_light.rotation_degrees = Vector3(-18, 135, 0)
	rim_light.light_color = Color("#FFF3D6")
	rim_light.light_energy = 0.16
	rim_light.shadow_enabled = false
	add_child(rim_light)

	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = float(PuffWorldLabel.budget().get("camera", {}).get("fov", 38.0))
	camera.near = 0.08
	camera.far = 140.0
	camera.current = true
	add_child(camera)


func _ensure_scene_root() -> void:
	if scene_root != null:
		return
	scene_root = Node3D.new()
	scene_root.name = "Scene"
	add_child(scene_root)
	bg_root = Node3D.new()
	bg_root.name = "Background"
	scene_root.add_child(bg_root)
	level_root = Node3D.new()
	level_root.name = "Level"
	scene_root.add_child(level_root)
	entity_root = Node3D.new()
	entity_root.name = "Entities"
	scene_root.add_child(entity_root)
	fx_root = Node3D.new()
	fx_root.name = "VFX"
	scene_root.add_child(fx_root)


func _reset_scene() -> void:
	if scene_root != null:
		remove_child(scene_root)
		scene_root.queue_free()
	scene_root = null
	bg_root = null
	level_root = null
	entity_root = null
	fx_root = null
	player_rig = null
	partner_rig = null
	pursuit_giant = null
	enemy_rigs.clear()
	loot_nodes.clear()
	ammo_nodes.clear()
	projectile_nodes.clear()
	projectile_pool.clear()
	vfx_pools.clear()
	vfx_active.clear()
	death_fragment_queue.clear()
	rail_charge_root = null
	gate_root = null
	core_beam = null
	return_path_root = null
	return_path_built = false
	gate_portal_mat = null
	gate_beam_mat = null
	gate_beam = null
	gate_progress = 0.0
	far_ridge = null
	cloud_band = null
	backdrop_sun = null
	sky_zone_id = ""
	sky_transition_active = false
	sky_transition_time = 0.0
	sky_from.clear()
	sky_to.clear()
	rotators.clear()
	motes.clear()
	motes_root = null
	camera_initialized = false
	shake_amount = 0.0
	_ensure_scene_root()


func show_home() -> void:
	_reset_scene()
	mode = "home"
	sim = null
	home_time = 0.0
	level_zones = [_home_zone()]
	_build_backdrop(34.0, 2.0)
	_build_home_diorama()
	_add_home_player()
	_build_atmosphere_motes()
	_set_home_camera(true)


func show_prep(last_loadout: Dictionary = {}) -> void:
	if mode != "home":
		show_home()
	# 准备界面继续使用港口背景；如果玩家刚试射回来，重建同样镜头。
	if player_rig != null:
		player_rig.setup_weapons(PuffLoadout.new(last_loadout if not last_loadout.is_empty() else PuffData.default_loadout()))
	_set_home_camera(false)


func start_run(run_sim: PuffRunSim, is_range: bool = false) -> void:
	_reset_scene()
	mode = "range" if is_range else "run"
	sim = run_sim
	level_zones = sim.level_data.get("zones", [])
	home_time = 0.0
	sim_prev_x = float(sim.player["x"])
	sim_prev_y = float(sim.player["y"])
	_build_topdown_backdrop()
	PuffTopdownMap.build(level_root, sim.level_data, ui_font)
	PuffMeshKit.batch_static_meshes(level_root)
	_build_topdown_gate()
	_build_core_plinth()
	_spawn_run_entities()
	_setup_run_camera()


func _build_topdown_backdrop() -> void:
	# 两层相机幕布：远山/吊车剪影 + 云带，加一枚太阳，共 3 个 draw call。
	far_ridge = MeshInstance3D.new()
	far_ridge.name = "FarRidgeBackdrop"
	far_ridge.mesh = _make_ridge_mesh()
	var ridge_mat := PuffMeshKit.material("#66847E", 0.0, false, true)
	ridge_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	far_ridge.material_override = ridge_mat
	far_ridge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bg_root.add_child(far_ridge)
	cloud_band = MeshInstance3D.new()
	cloud_band.name = "CloudBandBackdrop"
	cloud_band.mesh = _make_cloud_mesh()
	var cloud_mat := PuffMeshKit.material("#FFE9D2", 0.0, false, true)
	cloud_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloud_band.material_override = cloud_mat
	cloud_band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bg_root.add_child(cloud_band)
	backdrop_sun = PuffMeshKit.sphere(bg_root, Vector3(18.0, 2.0, 0.0), 1.05, "#FFE2A8", 12, 6, 0.0, "BackdropSun")
	var sun_mat := PuffMeshKit.material("#FFE2A8", 0.8, false, true)
	backdrop_sun.material_override = sun_mat
	backdrop_sun.scale = Vector3(1.0, 1.0, 0.12)
	backdrop_sun.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_update_backdrop()


func _make_ridge_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width := 140.0
	var segments := 20
	for i in segments:
		var x0 := -width * 0.5 + width * float(i) / float(segments)
		var x1 := -width * 0.5 + width * float(i + 1) / float(segments)
		var h0 := 2.2 + sin(float(i) * 0.83) * 0.9 + sin(float(i) * 0.31) * 0.7
		var h1 := 2.2 + sin(float(i + 1) * 0.83) * 0.9 + sin(float(i + 1) * 0.31) * 0.7
		_append_rect(st, x0, -0.12, x1, h0)
		_append_rect(st, x0, h0, x1, h1)
	# 吊车剪影与远山同网格，避免额外 draw call。
	for data in [{"x": -44.0, "h": 4.6}, {"x": -5.0, "h": 5.4}, {"x": 34.0, "h": 4.2}, {"x": 61.0, "h": 5.0}]:
		var x := float(data["x"])
		var h := float(data["h"])
		_append_rect(st, x, 0.0, x + 0.28, h)
		_append_rect(st, x - 1.0, h - 0.22, x + 5.2, h)
		_append_rect(st, x + 4.5, h - 1.8, x + 4.58, h)
		_append_rect(st, x + 3.9, h - 1.8, x + 5.2, h - 1.8)
	return st.commit() as ArrayMesh


func _make_cloud_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var clouds := [
		{"x": -52.0, "y": 1.65, "rx": 8.0, "ry": 0.72},
		{"x": -27.0, "y": 1.95, "rx": 6.0, "ry": 0.58},
		{"x": -4.0, "y": 1.55, "rx": 9.0, "ry": 0.78},
		{"x": 22.0, "y": 1.85, "rx": 7.0, "ry": 0.66},
		{"x": 48.0, "y": 1.50, "rx": 8.5, "ry": 0.74}
	]
	for cloud in clouds:
		var center := Vector2(float(cloud["x"]), float(cloud["y"]))
		var rx := float(cloud["rx"])
		var ry := float(cloud["ry"])
		for i in 16:
			var a0 := TAU * float(i) / 16.0
			var a1 := TAU * float(i + 1) / 16.0
			var p0 := center + Vector2(cos(a0) * rx, sin(a0) * ry)
			var p1 := center + Vector2(cos(a1) * rx, sin(a1) * ry)
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(center.x, center.y, 0.0))
			st.add_vertex(Vector3(p0.x, p0.y, 0.0))
			st.add_vertex(Vector3(p1.x, p1.y, 0.0))
	return st.commit() as ArrayMesh


func _append_rect(st: SurfaceTool, x0: float, y0: float, x1: float, y1: float) -> void:
	st.set_normal(Vector3.BACK)
	st.add_vertex(Vector3(x0, y0, 0.0))
	st.add_vertex(Vector3(x1, y0, 0.0))
	st.add_vertex(Vector3(x1, y1, 0.0))
	st.add_vertex(Vector3(x0, y0, 0.0))
	st.add_vertex(Vector3(x1, y1, 0.0))
	st.add_vertex(Vector3(x0, y1, 0.0))


func _update_backdrop() -> void:
	if far_ridge == null or cloud_band == null or backdrop_sun == null:
		return
	var cfg: Dictionary = PuffWorldLabel.budget().get("backdrop", {})
	var distance := float(cfg.get("distance", 11.5))
	far_ridge.position = Vector3(cam_x * float(cfg.get("far_parallax", 0.82)), 0.0, cam_y - distance)
	cloud_band.position = Vector3(cam_x * float(cfg.get("near_parallax", 0.88)), 0.0, cam_y - distance - 0.18)
	backdrop_sun.position = Vector3(cam_x * 0.90 + 18.0, 2.0, cam_y - distance - 0.10)


func _build_core_plinth() -> void:
	var core_pos := Vector2.ZERO
	for entry in sim.loot:
		if str(entry.get("item", "")) == "core":
			core_pos = Vector2(float(entry["x"]), float(entry["y"]))
	var root := Node3D.new()
	root.name = "CorePlinth"
	root.position = Vector3(core_pos.x, 0.0, core_pos.y)
	level_root.add_child(root)
	PuffMeshKit.cylinder(root, Vector3(0, 0.08, 0), 1.8, 0.16, "#4D6B60", 12, Vector3.ZERO, 0.0, "PlinthBase")
	PuffMeshKit.cylinder(root, Vector3(0, 0.17, 0), 1.35, 0.08, "#8FB29F", 12, Vector3.ZERO, 0.2, "PlinthTop")
	for i in 4:
		var a := TAU * float(i) / 4.0 + PI * 0.25
		PuffMeshKit.ico(root, Vector3(cos(a) * 1.45, 0.2, sin(a) * 1.45), 0.09, GOLD, 1.3, "PlinthLight")
	PuffMeshKit.cylinder(root, Vector3(0, 0.26, 0), 0.55, 0.04, MINT, 16, Vector3.ZERO, 0.7, "CoreHalo")
	var core_sky := StandardMaterial3D.new()
	core_sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_sky.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_sky.albedo_color = Color(1.0, 0.76, 0.3, 0.12)
	core_sky.emission_enabled = true
	core_sky.emission = Color("#FFC24A")
	core_sky.emission_energy_multiplier = 0.8
	core_sky.cull_mode = BaseMaterial3D.CULL_BACK
	core_beam = PuffMeshKit.cylinder(root, Vector3(0, 2.2, 0), 0.12, 4.0, GOLD, 10, Vector3.ZERO, 0.0, "CoreSkyBeam")
	core_beam.material_override = core_sky


func _is_topdown() -> bool:
	return mode == "run" or mode == "range"


func _home_zone() -> Dictionary:
	return {
		"id": "home",
		"name": "泡泡港",
		"x0": 0.0,
		"x1": 80.0,
		"sky_top": "#FFC9A8",
		"sky_bottom": "#A8E6CF",
		"ground": "#C79062",
		"accent": "#FFD166"
	}


func _zone_at(x: float) -> Dictionary:
	if level_zones.is_empty():
		return _home_zone()
	for zone in level_zones:
		if x >= float(zone.get("x0", 0.0)) and x < float(zone.get("x1", 1000.0)):
			return zone
	return level_zones[level_zones.size() - 1]


func _build_home_diorama() -> void:
	var deck := {
		"id": "home_deck",
		"x0": -6.0,
		"x1": 22.0,
		"y": 0.0,
		"thickness": 2.2,
		"kind": "deck"
	}
	_build_visual_platform(deck, _home_zone())
	var upper := {
		"id": "home_upper",
		"x0": 12.0,
		"x1": 21.0,
		"y": 1.9,
		"thickness": 0.8,
		"kind": "roof"
	}
	_build_visual_platform(upper, _home_zone())
	# 中央的港口牌与暖灯
	_add_sign(Vector3(4.2, 2.0, 0.1), "泡泡港", 84, 0.95)
	_add_planter(Vector3(0.8, 0.0, -1.0), 1.3)
	_add_planter(Vector3(15.2, 1.9, -1.2), 1.0)
	_add_crate(Vector3(20.1, 0.0, 0.9), 1.0)
	_add_crate(Vector3(13.5, 0.0, 1.2), 0.82)
	_add_lantern(Vector3(11.2, 0.0, -1.3), 2.2)
	_add_lantern(Vector3(2.3, 0.0, -1.2), 1.9)
	_add_home_balloon()
	_add_midground_landmarks(true)
	# 小桌与补给箱
	var table := Node3D.new()
	table.position = Vector3(6.7, 0.0, -0.9)
	bg_root.add_child(table)
	PuffMeshKit.box(table, Vector3(0, 0.5, 0), Vector3(1.4, 0.12, 0.75), CREAM, Vector3.ZERO, 0.0, "TableTop")
	for x in [-0.5, 0.5]:
		for z in [-0.25, 0.25]:
			PuffMeshKit.box(table, Vector3(x, 0.24, z), Vector3(0.09, 0.48, 0.09), "#8A6F5B", Vector3.ZERO, 0.0, "TableLeg")
	PuffMeshKit.cylinder(table, Vector3(-0.3, 0.61, 0), 0.12, 0.14, "#F7B2D9", 8, Vector3.ZERO, 0.2, "Mug")
	PuffMeshKit.ico(table, Vector3(0.28, 0.62, 0), 0.13, MINT, 1.4, "Sample")
	# 远处的指示屏
	PuffMeshKit.box(bg_root, Vector3(18.5, 2.2, -0.5), Vector3(0.2, 2.2, 1.4), "#3A3E52", Vector3.ZERO, 0.0, "ScreenPost")
	PuffMeshKit.box(bg_root, Vector3(18.5, 3.1, -0.5), Vector3(0.25, 1.2, 1.8), TEAL, Vector3.ZERO, 0.0, "Screen")
	PuffMeshKit.quad(bg_root, Vector3(18.36, 3.1, -0.5), Vector2(1.35, 0.85), MINT, true, false, "ScreenGlow")


func _add_home_balloon() -> void:
	var balloon := Node3D.new()
	balloon.name = "HomeBalloon"
	balloon.position = Vector3(14.0, 7.2, -9.0)
	bg_root.add_child(balloon)
	PuffMeshKit.sphere(balloon, Vector3.ZERO, 2.4, CORAL, 9, 5, 0.06, "Balloon")
	PuffMeshKit.sphere(balloon, Vector3(-0.6, 0.2, 0.15), 2.25, "#FFB894", 9, 5, 0.0, "BalloonStripe")
	PuffMeshKit.box(balloon, Vector3(0, -2.45, 0), Vector3(2.2, 0.7, 1.2), "#8A6F5B", Vector3.ZERO, 0.0, "Gondola")
	PuffMeshKit.box(balloon, Vector3(0, -2.05, 0), Vector3(1.9, 0.12, 1.0), CREAM, Vector3.ZERO, 0.0, "GondolaDeck")
	for x in [-0.9, 0.9]:
		PuffMeshKit.box_between(balloon, Vector3(x, -1.95, 0), Vector3(x * 0.55, -0.6, 0), 0.035, "#3A3E52", 0.0, "Rope")
	PuffMeshKit.box(balloon, Vector3(0, 0.1, 2.35), Vector3(1.1, 0.7, 0.1), TEAL, Vector3.ZERO, 0.0, "BalloonBadge")
	PuffMeshKit.ico(balloon, Vector3(0, 0.1, 2.43), 0.22, GOLD, 0.7, "BalloonCore")
	home_balloon = balloon
	rotators.append({"node": balloon, "kind": "hover", "phase": 0.5, "base_y": balloon.position.y})


func _add_home_player() -> void:
	player_rig = PuffPlayerRig.new()
	player_rig.name = "HomePlayer"
	entity_root.add_child(player_rig)
	player_rig.setup_weapons(PuffLoadout.new(PuffData.default_loadout()))
	player_rig.position = Vector3(9.3, 0.0, 0.0)
	partner_rig = PuffPartnerRig.new()
	partner_rig.name = "HomePartner"
	entity_root.add_child(partner_rig)
	partner_rig.position = Vector3(7.6, 1.8, 0.18)


func _set_home_camera(snap: bool) -> void:
	cam_target_x = 7.0
	cam_target_y = 2.35
	cam_x = cam_target_x
	cam_y = cam_target_y
	camera_initialized = true
	camera.fov = 29.0
	camera.position = Vector3(cam_x, 5.35, 14.8)
	camera.look_at(Vector3(cam_x, cam_y, 0.0), Vector3.UP)


func _build_backdrop(width: float, focus_x: float) -> void:
	# 天空远景：浮岛、云、温室、热气球。只做构图，不参与碰撞。
	var home := mode == "home"
	var start_x := -22.0 if home else -24.0
	var end_x := width + 26.0
	var bg_rng := RandomNumberGenerator.new()
	bg_rng.seed = 3301
	var x := start_x
	var index := 0
	while x < end_x:
		var zone := _zone_at(clampf(x, 0.0, width)) if not home else _home_zone()
		var z := -39.0 - bg_rng.randf_range(0.0, 12.0)
		var y := 4.4 + bg_rng.randf_range(-0.6, 3.4)
		_add_floating_island(Vector3(x, y, z), bg_rng.randf_range(1.7, 3.6), zone, index)
		if index % 2 == 0:
			_add_cloud_cluster(Vector3(x + 7.0, 6.4 + bg_rng.randf_range(-0.5, 2.2), z - 5.0), bg_rng.randf_range(1.3, 2.4))
		if index % 3 == 1:
			for bird_i in 3:
				var bird := Node3D.new()
				bird.position = Vector3(x + 4.0 + bird_i * 2.5, 7.2 + (bird_i % 2) * 0.6, z - 7.0)
				bg_root.add_child(bird)
				PuffMeshKit.box(bird, Vector3(0, 0, 0), Vector3(0.34, 0.035, 0.03), "#5B747D", Vector3(0, 0, 22), 0.0, "WingA")
				PuffMeshKit.box(bird, Vector3(0.28, 0, 0), Vector3(0.34, 0.035, 0.03), "#5B747D", Vector3(0, 0, -22), 0.0, "WingB")
				rotators.append({"node": bird, "kind": "bird", "phase": float(index + bird_i)})
		if index % 4 == 1 and not home:
			_add_distant_greenhouse(Vector3(x + 5.0, 0.0, -15.0), zone)
		x += bg_rng.randf_range(18.0, 27.0)
		index += 1
	# 云海，填满坠落区域以下的视野。
	for i in 18:
		var px := start_x + float(i) * 19.0
		var cloud := Node3D.new()
		cloud.position = Vector3(px, -5.8 - (i % 2) * 0.7, -12.0)
		bg_root.add_child(cloud)
		for j in 3:
			var puff := PuffMeshKit.ico(cloud, Vector3(j * 1.4 - 1.4, sin(j * 1.7) * 0.4, -j * 0.5), 1.15 + (j % 2) * 0.3, "#FFEBD8", 0.0, "CloudPuff")
			puff.scale = Vector3(1.8, 0.42, 1.0)
	# 云层上方的小飞鸟
	if home:
		for i in 4:
			var bird := Node3D.new()
			bird.position = Vector3(6.0 + i * 3.2, 8.5 + (i % 2) * 0.8, -18.0)
			bg_root.add_child(bird)
			PuffMeshKit.box(bird, Vector3(0, 0, 0), Vector3(0.35, 0.035, 0.03), "#3A3E52", Vector3(0, 0, 22), 0.0, "WingA")
			PuffMeshKit.box(bird, Vector3(0.3, 0, 0), Vector3(0.35, 0.035, 0.03), "#3A3E52", Vector3(0, 0, -22), 0.0, "WingB")
			rotators.append({"node": bird, "kind": "bird", "phase": i})
	_disable_shadows(bg_root)


func _add_floating_island(pos: Vector3, radius: float, zone: Dictionary, index: int) -> void:
	var island := Node3D.new()
	island.name = "BGIsland%d" % index
	island.position = pos
	bg_root.add_child(island)
	var top_color := str(zone.get("ground", "#8CBF9E"))
	var pale := PuffMeshKit.color_of(top_color).lightened(0.18).to_html(false)
	var pale_dark := PuffMeshKit.color_of(top_color).darkened(0.18).to_html(false)
	var disk := PuffMeshKit.cylinder(island, Vector3.ZERO, radius, 0.7, "#" + pale, 7, Vector3.ZERO, 0.0, "IslandTop")
	disk.scale = Vector3(1.0, 1.0, 0.65)
	var underside := PuffMeshKit.cone(island, Vector3(0, -radius * 0.9, 0), radius * 0.9, radius * 1.7, "#" + pale_dark, 7, Vector3(0, 0, 180), 0.0, "IslandRock")
	underside.scale = Vector3(1.0, 1.0, 0.65)
	var foliage_count := 2 + (index % 3)
	for f in foliage_count:
		var fx := (float(f) - foliage_count * 0.5) * radius * 0.55
		var leaf := PuffMeshKit.ico(island, Vector3(fx, 0.65, (f % 2) * 0.5 - 0.2), 0.55 + (f % 2) * 0.2, "#5E9F8A" if f % 2 == 0 else "#7FB89A", 0.0, "BGLeaf")
		leaf.scale = Vector3(0.8, 1.3, 0.8)
	if index % 4 == 2:
		PuffMeshKit.cylinder(island, Vector3(radius * 0.2, 1.7, 0), 0.035, 1.5, "#3A3E52", 5, Vector3.ZERO, 0.0, "BGPole")
		PuffMeshKit.box(island, Vector3(radius * 0.2 + 0.38, 2.1, 0), Vector3(0.75, 0.48, 0.06), "#D9916E", Vector3.ZERO, 0.0, "BGSail")
	if index % 5 == 1:
		PuffMeshKit.cone(island, Vector3(-radius * 0.3, radius * 2.0, 0), 0.52, 1.8, "#6EA78E", 7, Vector3(0, 0, -12), 0.0, "BGTree")
		PuffMeshKit.cylinder(island, Vector3(-radius * 0.3, radius * 1.1, 0), 0.09, 1.0, "#8A6F5B", 5, Vector3.ZERO, 0.0, "BGTrunk")
	rotators.append({"node": island, "kind": "drift", "phase": index * 0.7, "base_x": island.position.x})


func _add_cloud_cluster(pos: Vector3, scale_value: float) -> void:
	var cloud := Node3D.new()
	cloud.position = pos
	bg_root.add_child(cloud)
	for i in 4:
		var offset := Vector3(float(i) * scale_value * 0.75 - scale_value * 1.1, sin(float(i) * 1.4) * scale_value * 0.14, (i % 2) * 0.45)
		var puff := PuffMeshKit.ico(cloud, offset, scale_value * (0.55 + (i % 2) * 0.15), "#FFE6CE", 0.0, "Cloud")
		puff.scale = Vector3(1.7, 0.55, 0.9)
	rotators.append({"node": cloud, "kind": "drift", "phase": pos.x * 0.03, "base_x": cloud.position.x})


func _add_distant_greenhouse(pos: Vector3, zone: Dictionary) -> void:
	var dome_root := Node3D.new()
	dome_root.position = pos
	bg_root.add_child(dome_root)
	var mesh := SphereMesh.new()
	mesh.radius = 3.2
	mesh.height = 2.3
	mesh.radial_segments = 12
	mesh.rings = 5
	mesh.is_hemisphere = true
	var dome := MeshInstance3D.new()
	dome.mesh = mesh
	dome.material_override = PuffMeshKit.material("#C7E8CA", 0.0, true)
	dome_root.add_child(dome)
	for i in 4:
		var angle := -0.6 + i * 0.4
		var arc := PuffMeshKit.box(dome_root, Vector3(cos(angle) * 2.9, 0.95, 0.0), Vector3(0.07, 2.0, 0.07), "#7C9A86", Vector3(0, 0, -18 + i * 12), 0.0, "Frame")
		arc.scale = Vector3(1.0, 1.0, 0.5)
	PuffMeshKit.cylinder(dome_root, Vector3(0, -0.05, 0), 3.5, 0.25, str(zone.get("accent", "#FFD166")), 10, Vector3.ZERO, 0.0, "DomeBase")


func _build_level_platforms() -> void:
	for platform in sim.geometry.platforms:
		if str(platform.get("kind", "")) == "stair":
			continue
		var zone := _zone_at((float(platform["x0"]) + float(platform["x1"])) * 0.5)
		_build_visual_platform(platform, zone)
		if float(platform["x1"]) - float(platform["x0"]) > 40.0:
			_build_ground_zone_bands(platform)
	for stair in sim.geometry.stairs:
		_build_stair_visual(stair)


func _build_ground_zone_bands(platform: Dictionary) -> void:
	# 主地面横跨整个关卡：按区域分段上色，让走过每个温室时脚下发生颜色变化。
	var top := float(platform["y"])
	var x0 := float(platform["x0"])
	var x1 := float(platform["x1"])
	for zone in level_zones:
		var zx0 := maxf(x0, float(zone.get("x0", x0)))
		var zx1 := minf(x1, float(zone.get("x1", x1)))
		var width := zx1 - zx0
		if width <= 0.2:
			continue
		var mid := (zx0 + zx1) * 0.5
		var ground := str(zone.get("ground", "#8CBF9E"))
		var accent := str(zone.get("accent", "#FFD166"))
		var top_col := "#" + PuffMeshKit.color_of(ground).lightened(0.1).to_html(false)
		var seam_col := "#" + PuffMeshKit.color_of(ground).darkened(0.24).to_html(false)
		PuffMeshKit.box(level_root, Vector3(mid, top + 0.022, 0.18), Vector3(maxf(0.4, width - 0.08), 0.02, 3.35), top_col, Vector3.ZERO, 0.0, "ZoneDeck")
		PuffMeshKit.box(level_root, Vector3(mid, top - 0.015, 2.04), Vector3(maxf(0.4, width - 0.12), 0.075, 0.1), accent, Vector3.ZERO, 0.35, "ZoneTrim")
		# 区域交界处的拼缝与铆钉，避免一块颜色无缝滑过去。
		PuffMeshKit.box(level_root, Vector3(zx0 + 0.03, top + 0.035, 0.18), Vector3(0.07, 0.03, 3.4), seam_col, Vector3.ZERO, 0.0, "ZoneSeam")
		var studs := maxi(1, int(width / 5.0))
		for i in studs:
			var sx := zx0 + (float(i) + 0.65) * width / float(studs)
			PuffMeshKit.ico(level_root, Vector3(sx, top + 0.045, 1.72), 0.045, seam_col, 0.0, "DeckStud")
		# 局部喷漆导向块，吸引孩子沿主路前进。
		if absf(mid - 130.0) < 100.0 and int(width) % 2 == 0:
			PuffMeshKit.box(level_root, Vector3(mid + width * 0.18, top + 0.045, -0.4), Vector3(minf(2.4, width * 0.2), 0.02, 0.16), accent, Vector3.ZERO, 0.25, "DeckStripe")


func _build_visual_platform(platform: Dictionary, zone: Dictionary) -> void:
	var group := Node3D.new()
	group.name = "Platform_%s" % str(platform.get("id", "p"))
	level_root.add_child(group)
	var x0 := float(platform["x0"])
	var x1 := float(platform["x1"])
	var width := x1 - x0
	var center := (x0 + x1) * 0.5
	var top := float(platform["y"])
	var thickness := float(platform.get("thickness", 2.0))
	var kind := str(platform.get("kind", "deck"))
	var ground := str(zone.get("ground", "#8CBF9E"))
	var accent := str(zone.get("accent", "#FFD166"))
	var top_color := PuffMeshKit.color_of(ground).lightened(0.03).to_html(false)
	var body_color := PuffMeshKit.color_of(ground).darkened(0.22).to_html(false)
	match kind:
		"metal":
			top_color = PuffMeshKit.color_of("#9FBBC5").to_html(false)
			body_color = PuffMeshKit.color_of("#587480").to_html(false)
		"dock":
			top_color = PuffMeshKit.color_of("#D2A273").to_html(false)
			body_color = PuffMeshKit.color_of("#7B5845").to_html(false)
		"roof", "raft":
			top_color = PuffMeshKit.color_of("#A8D3BB").to_html(false)
			body_color = PuffMeshKit.color_of("#5E8E78").to_html(false)
	# 主台面
	PuffMeshKit.box(group, Vector3(center, top - 0.11, 0), Vector3(width, 0.22, 4.0), "#" + top_color, Vector3.ZERO, 0.0, "Top")
	PuffMeshKit.box(group, Vector3(center, top - thickness * 0.5 - 0.16, -0.05), Vector3(maxf(0.2, width - 0.22), maxf(0.15, thickness - 0.22), 3.6), "#" + body_color, Vector3.ZERO, 0.0, "Body")
	PuffMeshKit.box(group, Vector3(center, top - 0.05, 2.03), Vector3(width - 0.12, 0.08, 0.12), accent, Vector3.ZERO, 0.5, "TrimFront")
	PuffMeshKit.box(group, Vector3(center, top - 0.18, -2.03), Vector3(width - 0.16, 0.1, 0.12), "#" + body_color, Vector3.ZERO, 0.0, "TrimBack")
	# 正面检修板、灯带与舱门，让厚平台不是一块纯色
	var facade_count := clampi(int(width / 6.0), 1, 4)
	var facade_color := "#" + PuffMeshKit.color_of("#" + body_color).darkened(0.1).to_html(false)
	for i in facade_count:
		var fw := maxf(0.8, width / float(facade_count) - 0.55)
		var fx := x0 + (float(i) + 0.5) * width / float(facade_count)
		PuffMeshKit.box(group, Vector3(fx, top - thickness * 0.52, 2.03), Vector3(fw, maxf(0.25, thickness * 0.32), 0.035), facade_color, Vector3.ZERO, 0.0, "FacadePanel")
		PuffMeshKit.box(group, Vector3(fx, top - thickness * 0.52 + 0.13, 2.055), Vector3(minf(fw, 0.6), 0.045, 0.025), accent, Vector3.ZERO, 0.4, "FacadeLight")
	PuffMeshKit.box(group, Vector3(center, top - 0.52, 2.035), Vector3(minf(width - 0.5, 2.2), 0.18, 0.04), "#" + PuffMeshKit.color_of("#" + body_color).lightened(0.22).to_html(false), Vector3.ZERO, 0.0, "FacadeBelt")
	# 两端包边
	for x in [x0 + 0.12, x1 - 0.12]:
		PuffMeshKit.box(group, Vector3(x, top - thickness * 0.45, 0), Vector3(0.14, maxf(0.2, thickness - 0.2), 4.04), "#" + PuffMeshKit.color_of("#" + body_color).darkened(0.15).to_html(false), Vector3.ZERO, 0.0, "Edge")
	# 台面拼板与前沿细节
	var panels := clampi(int(width / 4.0), 2, 8)
	for i in panels:
		var px := x0 + (float(i) + 0.5) * width / float(panels)
		var shade_color := PuffMeshKit.color_of("#" + top_color)
		shade_color = shade_color.darkened(0.045) if i % 2 == 0 else shade_color.lightened(0.025)
		var shade := shade_color.to_html(false)
		PuffMeshKit.box(group, Vector3(px, top + 0.006, 0.2), Vector3(width / float(panels) - 0.08, 0.012, 3.3), "#" + shade, Vector3.ZERO, 0.0, "DeckPanel")
		if i > 0:
			PuffMeshKit.box(group, Vector3(x0 + float(i) * width / float(panels), top + 0.018, 0.1), Vector3(0.028, 0.018, 3.45), "#" + PuffMeshKit.color_of("#" + body_color).darkened(0.18).to_html(false), Vector3.ZERO, 0.0, "DeckSeam")
	for i in range(2, int(width / 3.0) + 1, 2):
		var bx := x0 + float(i) * 3.0
		if bx < x1 - 0.4:
			PuffMeshKit.ico(group, Vector3(bx, top - 0.18, 2.08), 0.045, GOLD, 0.4, "Bolt")
	# 后侧栏杆，增加纵深
	if kind in ["deck", "dock", "soil", "floor"] and width > 4.0:
		var posts := clampi(int(width / 4.0), 2, 5)
		for i in posts:
			var rx := x0 + 0.7 + (float(i) / float(maxi(1, posts - 1))) * maxf(0.2, width - 1.4)
			PuffMeshKit.cylinder(group, Vector3(rx, top + 0.42, -1.62), 0.035, 0.85, "#426D69", 5, Vector3.ZERO, 0.0, "RailPost")
		PuffMeshKit.box(group, Vector3(center, top + 0.84, -1.62), Vector3(width - 1.2, 0.06, 0.06), "#426D69", Vector3.ZERO, 0.0, "RailTop")
		PuffMeshKit.box(group, Vector3(center, top + 0.51, -1.62), Vector3(width - 1.2, 0.035, 0.04), "#7FAE9A", Vector3.ZERO, 0.0, "RailMid")
	# 支撑横梁与检修面板
	if width > 3.0:
		PuffMeshKit.box(group, Vector3(center, top - 0.32, 2.02), Vector3(width - 0.2, 0.08, 0.1), "#" + PuffMeshKit.color_of("#" + body_color).darkened(0.16).to_html(false), Vector3.ZERO, 0.0, "BellyBeam")
		PuffMeshKit.box(group, Vector3(center, top - thickness + 0.25, 2.02), Vector3(width - 0.4, 0.08, 0.08), "#" + PuffMeshKit.color_of("#" + body_color).darkened(0.22).to_html(false), Vector3.ZERO, 0.0, "BellyBeamLow")
		var braces := clampi(int(width / 5.0), 1, 4)
		for i in braces:
			var bx := x0 + (float(i) + 0.5) * width / float(braces)
			PuffMeshKit.box(group, Vector3(bx, top - thickness * 0.52, 2.01), Vector3(0.06, maxf(0.25, thickness * 0.6), 0.07), "#" + PuffMeshKit.color_of("#" + body_color).darkened(0.2).to_html(false), Vector3.ZERO, 0.0, "Brace")
	# 浮岛底部
	var rock_count := clampi(int(width / 5.0), 2, 6)
	for i in rock_count:
		var rx := x0 + (float(i) + 0.5) * width / float(rock_count)
		var rock := PuffMeshKit.ico(group, Vector3(rx, top - thickness - 0.6 - (i % 2) * 0.28, -0.3 + (i % 3) * 0.5), 0.85 + (i % 3) * 0.22, "#8A6F5B" if kind == "dock" else "#7FAE9A", 0.0, "UnderRock")
		rock.scale = Vector3(0.9, 1.7, 1.0)
		rock.rotation_degrees = Vector3(i * 11.0, i * 24.0, i * 7.0)
	if kind in ["roof", "raft"]:
		# 高空平台挂下的藤蔓和吊索
		for i in 3:
			var vx := x0 + 0.8 + i * (width - 1.6) / 2.0
			PuffMeshKit.cylinder(group, Vector3(vx, top - thickness - 0.9, 1.2), 0.03, 1.8, "#6EA78E", 5, Vector3(0, 0, 4), 0.0, "Vine")
			for j in 2:
				var leaf := PuffMeshKit.ico(group, Vector3(vx + 0.18 * (j + 1), top - thickness - 0.3 - j * 0.5, 1.2), 0.18, "#5E9F8A", 0.0, "VineLeaf")
				leaf.scale = Vector3(0.6, 1.0, 0.6)
	if kind == "crate":
		for i in 2:
			var box_x := x0 + 0.5 + i * (width - 1.0)
			PuffMeshKit.box(group, Vector3(box_x, top + 0.25, 0.7), Vector3(0.8, 0.5, 0.9), "#C99A6B", Vector3(0, 12, 0), 0.0, "CrateTop")
	# 边缘草与花
	var grass_colors := ["#5E9F8A", "#7FB89A", "#C7E8CA"]
	for i in 7:
		var gx := x0 + 0.45 + (float(i) / 6.0) * (width - 0.9)
		var leaf_small := PuffMeshKit.cone(group, Vector3(gx, top + 0.08, 1.45), 0.09, 0.3 + (i % 3) * 0.06, grass_colors[i % 3], 5, Vector3(0, 0, -8 + (i % 2) * 16), 0.0, "Grass")
	if width > 3.0:
		for i in 2:
			var flower_x := x0 + 0.8 + i * (width - 1.6)
			PuffMeshKit.ico(group, Vector3(flower_x, top + 0.1, 1.55), 0.09, CORAL if i == 0 else GOLD, 0.4, "Flower")
	_disable_shadows_for_under(body_color, group)


func _build_level_props() -> void:
	for prop in sim.level_data.get("props", []):
		var pos := Vector3(float(prop.get("x", 0.0)), float(prop.get("y", 0.0)), clampf(float(prop.get("z", 0.0)) * 0.55 - 1.1, -2.0, -0.45))
		match str(prop.get("type", "")):
			"sign":
				_add_sign(pos + Vector3(0, -0.4, -0.2), str(prop.get("text", "回收港")), 64, 0.78)
			"planter":
				_add_planter(pos, 1.0)
			"crate":
				_add_crate(pos + Vector3(0, 0, 0.4), 1.0)
			"lantern":
				_add_lantern(Vector3(pos.x, pos.y, pos.z), 1.35)
			"fan":
				_add_fan(pos + Vector3(0, 0.1, 0))
			"pipe":
				_add_pipe(pos)
			"menu":
				_add_menu(pos)
			"gate":
				pass


func _build_gate() -> void:
	var gate_data: Dictionary = sim.level_data.get("return_gate", {})
	var gate_x := float(gate_data.get("x", 999.0))
	if gate_x > 900.0:
		return
	var gate_y := float(gate_data.get("y", 4.5))
	gate_root = Node3D.new()
	gate_root.name = "ReturnGate"
	gate_root.position = Vector3(gate_x, 0.0, gate_y)
	level_root.add_child(gate_root)
	# 底座与门柱
	PuffMeshKit.cylinder(gate_root, Vector3(0, 0.1, 0), 1.7, 0.2, "#3E7E7A", 10, Vector3.ZERO, 0.3, "GateBase")
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 1.35
	ring_mesh.outer_radius = 1.55
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 6
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.position = Vector3(0, 0.2, 0)
	ring.material_override = PuffMeshKit.material(MINT, 1.6)
	gate_root.add_child(ring)
	for x in [-1.7, 1.7]:
		PuffMeshKit.box(gate_root, Vector3(x, 1.55, 0), Vector3(0.32, 3.1, 0.52), CREAM, Vector3.ZERO, 0.0, "GatePillar")
		PuffMeshKit.box(gate_root, Vector3(x, 3.0, 0.05), Vector3(0.52, 0.25, 0.72), CORAL, Vector3.ZERO, 0.1, "GateCap")
		PuffMeshKit.ico(gate_root, Vector3(x, 2.35, 0.34), 0.11, GOLD, 2.0, "GateLight")
	PuffMeshKit.box(gate_root, Vector3(0, 3.1, 0), Vector3(3.8, 0.36, 0.6), "#3E7E7A", Vector3.ZERO, 0.0, "GateArch")
	PuffMeshKit.box(gate_root, Vector3(0, 3.1, -0.2), Vector3(2.1, 0.24, 0.1), GOLD, Vector3.ZERO, 0.5, "GateArchInset")
	PuffMeshKit.label3d(gate_root, "返 航", Vector3(0, 3.45, 0.48), 78, CREAM, true, ui_font)
	gate_portal_mat = StandardMaterial3D.new()
	gate_portal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gate_portal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gate_portal_mat.albedo_color = Color(0.62, 0.95, 0.86, 0.18)
	gate_portal_mat.emission_enabled = true
	gate_portal_mat.emission = Color("#9EE7D6")
	gate_portal_mat.emission_energy_multiplier = 0.8
	gate_portal_mat.cull_mode = BaseMaterial3D.CULL_BACK
	var portal_mesh := QuadMesh.new()
	portal_mesh.size = Vector2(3.05, 2.75)
	var portal := MeshInstance3D.new()
	portal.mesh = portal_mesh
	portal.position = Vector3(0, 1.72, 0.3)
	portal.material_override = gate_portal_mat
	gate_root.add_child(portal)
	var beam := PuffMeshKit.cylinder(gate_root, Vector3(0, 1.9, 0.15), 0.9, 3.6, MINT, 10, Vector3.ZERO, 0.0, "GateBeam")
	gate_beam = beam
	gate_beam_mat = StandardMaterial3D.new()
	gate_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gate_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gate_beam_mat.albedo_color = Color(0.62, 0.95, 0.86, 0.075)
	gate_beam_mat.emission_enabled = true
	gate_beam_mat.emission = Color("#9EE7D6")
	gate_beam_mat.emission_energy_multiplier = 0.4
	gate_beam_mat.cull_mode = BaseMaterial3D.CULL_BACK
	beam.material_override = gate_beam_mat
	rotators.append({"node": ring, "kind": "spin_y", "speed": 0.55})
	rotators.append({"node": portal, "kind": "pulse_scale", "phase": 0.0})


func _build_return_path() -> void:
	if return_path_root != null or level_root == null:
		return
	return_path_built = true
	return_path_root = Node3D.new()
	return_path_root.name = "ReturnPath"
	level_root.add_child(return_path_root)
	var points: Array[Vector2] = []
	var core_pos := Vector2(58.0, 41.0)
	for entry in sim.loot:
		if str(entry.get("item", "")) == "core":
			core_pos = Vector2(float(entry["x"]), float(entry["y"]))
			break
	points.append(core_pos)
	for point in sim.geometry.bot_route_gate:
		if points.is_empty() or points[points.size() - 1].distance_to(point) > 0.4:
			points.append(point)
	var gate: Dictionary = sim.level_data.get("return_gate", {})
	var gate_pos := Vector2(float(gate.get("x", 6.0)), float(gate.get("y", 10.0)))
	if points[points.size() - 1].distance_to(gate_pos) > 0.4:
		points.append(gate_pos)
	for i in maxi(0, points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var length := a.distance_to(b)
		if length < 0.3:
			continue
		var dir := (b - a).normalized()
		var line := PuffMeshKit.box_between(return_path_root, Vector3(a.x, 0.035, a.y), Vector3(b.x, 0.035, b.y), 0.12, "#9EE7D6", 1.5, "ReturnLine")
		if line != null:
			line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var count := maxi(1, int(length / 3.2))
		for j in count:
			var p := a + dir * (length * (float(j) + 0.5) / float(count))
			var back := p - dir * 0.55
			var perp := Vector2(-dir.y, dir.x) * 0.26
			for side in [-1.0, 1.0]:
				var wing: Vector2 = back + perp * side
				var bar := PuffMeshKit.box_between(return_path_root, Vector3(wing.x, 0.05, wing.y), Vector3(p.x, 0.05, p.y), 0.11, "#FFD166", 2.0, "ReturnArrow")
				if bar != null:
					bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return_path_root.visible = false


func _build_topdown_gate() -> void:
	var gate_data: Dictionary = sim.level_data.get("return_gate", {})
	var gate_pos := Vector2(float(gate_data.get("x", 6.0)), float(gate_data.get("y", 8.0)))
	gate_root = Node3D.new()
	gate_root.name = "ReturnGate"
	gate_root.position = Vector3(gate_pos.x, 0.0, gate_pos.y)
	level_root.add_child(gate_root)
	PuffMeshKit.cylinder(gate_root, Vector3(0, 0.06, 0), 2.55, 0.12, "#335F5A", 16, Vector3.ZERO, 0.2, "GatePad")
	PuffMeshKit.cylinder(gate_root, Vector3(0, 0.13, 0), 1.95, 0.06, "#8FB29F", 16, Vector3.ZERO, 0.0, "GatePadInner")
	gate_portal_mat = StandardMaterial3D.new()
	gate_portal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gate_portal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gate_portal_mat.albedo_color = Color(0.62, 0.95, 0.86, 0.18)
	gate_portal_mat.emission_enabled = true
	gate_portal_mat.emission = Color("#9EE7D6")
	gate_portal_mat.emission_energy_multiplier = 0.7
	gate_portal_mat.cull_mode = BaseMaterial3D.CULL_BACK
	var portal := PuffMeshKit.cylinder(gate_root, Vector3(0, 0.17, 0), 1.55, 0.02, MINT, 24, Vector3.ZERO, 0.0, "GatePortal")
	portal.material_override = gate_portal_mat
	gate_beam_mat = StandardMaterial3D.new()
	gate_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gate_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gate_beam_mat.albedo_color = Color(0.62, 0.95, 0.86, 0.07)
	gate_beam_mat.emission_enabled = true
	gate_beam_mat.emission = Color("#9EE7D6")
	gate_beam_mat.emission_energy_multiplier = 0.4
	gate_beam_mat.cull_mode = BaseMaterial3D.CULL_BACK
	var beam := PuffMeshKit.cylinder(gate_root, Vector3(0, 1.25, 0), 1.05, 2.5, MINT, 16, Vector3.ZERO, 0.0, "GateBeam")
	gate_beam = beam
	# 空闲时只保留门面与高空信标，中层透明壳按需显示，降低 overdraw。
	beam.visible = false
	beam.material_override = gate_beam_mat
	var sky_mat := StandardMaterial3D.new()
	sky_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sky_mat.albedo_color = Color(0.62, 0.95, 0.86, 0.13)
	sky_mat.emission_enabled = true
	sky_mat.emission = Color("#9EE7D6")
	sky_mat.emission_energy_multiplier = 0.6
	sky_mat.cull_mode = BaseMaterial3D.CULL_BACK
	var sky_beam := PuffMeshKit.cylinder(gate_root, Vector3(0, 3.4, 0), 0.28, 6.2, MINT, 12, Vector3.ZERO, 0.0, "GateSkyBeam")
	sky_beam.material_override = sky_mat
	for x in [-1.8, 1.8]:
		PuffMeshKit.box(gate_root, Vector3(x, 0.8, 0), Vector3(0.24, 1.6, 0.24), CREAM, Vector3.ZERO, 0.0, "GatePylon")
		PuffMeshKit.box(gate_root, Vector3(x, 1.66, 0), Vector3(0.4, 0.18, 0.4), CORAL, Vector3.ZERO, 0.1, "GateCap")
		PuffMeshKit.ico(gate_root, Vector3(x, 1.5, 0.2), 0.1, GOLD, 1.6, "GateLight")
	var ring := Node3D.new()
	ring.position = Vector3(0, 1.15, 0)
	gate_root.add_child(ring)
	var torus := TorusMesh.new()
	torus.inner_radius = 1.3
	torus.outer_radius = 1.5
	torus.rings = 24
	torus.ring_segments = 6
	var ring_mesh := MeshInstance3D.new()
	ring_mesh.mesh = torus
	ring_mesh.material_override = PuffMeshKit.material(MINT, 1.4, true)
	ring.add_child(ring_mesh)
	rotators.append({"node": ring, "kind": "spin_y", "speed": 0.45})
	PuffMeshKit.ico(gate_root, Vector3(0, 1.95, 0), 0.16, MINT, 2.0, "GateBeacon")
	var label := PuffWorldLabel.new()
	label.name = "GateWorldLabel"
	label.setup("返 航", Vector3(0, 2.45, 0), ui_font, "#FFF9E9", 44, 0.005, sim.geometry.blockers)
	gate_root.add_child(label)
	for i in 4:
		var a := TAU * float(i) / 4.0
		PuffMeshKit.ico(gate_root, Vector3(cos(a) * 2.1, 0.22, sin(a) * 2.1), 0.07, GOLD, 1.1, "PadLight")


func _add_sign(pos: Vector3, text: String, font_size: int, visual_scale: float = 0.85) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * visual_scale
	bg_root.add_child(root)
	PuffMeshKit.cylinder(root, Vector3(0, -1.2, 0), 0.07, 1.7, "#5A4338", 5, Vector3.ZERO, 0.0, "Post")
	PuffMeshKit.box(root, Vector3(0, 0.4, 0), Vector3(2.1, 0.85, 0.14), "#C98A62", Vector3.ZERO, 0.0, "Board")
	PuffMeshKit.box(root, Vector3(0, 0.4, 0.09), Vector3(1.88, 0.62, 0.04), "#F4D6B2", Vector3.ZERO, 0.0, "Panel")
	PuffMeshKit.label3d(root, text, Vector3(0, 0.38, 0.13), font_size, INK, false, ui_font)
	PuffMeshKit.ico(root, Vector3(-0.8, 0.9, 0), 0.08, GOLD, 0.6, "SignPin")


func _add_planter(pos: Vector3, scale_value: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_value
	bg_root.add_child(root)
	PuffMeshKit.box(root, Vector3(0, 0.24, 0), Vector3(1.0, 0.48, 0.9), "#B87D5C", Vector3.ZERO, 0.0, "Pot")
	PuffMeshKit.box(root, Vector3(0, 0.5, 0), Vector3(0.86, 0.06, 0.76), "#6A4C3B", Vector3.ZERO, 0.0, "Soil")
	for i in 3:
		var leaf := PuffMeshKit.ico(root, Vector3(-0.3 + i * 0.3, 0.78 + (i % 2) * 0.12, 0), 0.24, ["#5E9F8A", "#7FB89A", "#C7E8CA"][i], 0.0, "Leaf")
		leaf.scale = Vector3(0.8, 1.4, 0.8)
		leaf.rotation_degrees = Vector3(0, i * 34, -10 + i * 8)
	PuffMeshKit.ico(root, Vector3(0.2, 1.0, 0.1), 0.075, CORAL, 0.3, "Flower")
	PuffMeshKit.ico(root, Vector3(-0.22, 0.92, -0.1), 0.05, GOLD, 0.3, "Flower2")
	_disable_shadows(root)


func _add_crate(pos: Vector3, scale_value: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_value
	bg_root.add_child(root)
	PuffMeshKit.box(root, Vector3(0, 0.45, 0), Vector3(1.0, 0.9, 1.0), "#C69A70", Vector3(0, 12, 0), 0.0, "Crate")
	PuffMeshKit.box(root, Vector3(0, 0.45, 0.51), Vector3(0.86, 0.08, 0.03), "#8A6F5B", Vector3(0, 12, 0), 0.0, "BandA")
	PuffMeshKit.box(root, Vector3(0, 0.45, 0.51), Vector3(0.08, 0.74, 0.03), "#8A6F5B", Vector3(0, 12, 0), 0.0, "BandB")
	PuffMeshKit.ico(root, Vector3(0.28, 0.9, 0), 0.13, MINT, 0.2, "Sticker")


func _add_lantern(pos: Vector3, height: float) -> void:
	var root := Node3D.new()
	root.position = pos
	bg_root.add_child(root)
	PuffMeshKit.cylinder(root, Vector3(0, height * 0.5, 0), 0.055, height, "#4C6B62", 5, Vector3.ZERO, 0.0, "Pole")
	PuffMeshKit.box(root, Vector3(0, height, 0), Vector3(0.5, 0.05, 0.05), "#4C6B62", Vector3.ZERO, 0.0, "Arm")
	var glow := PuffMeshKit.ico(root, Vector3(0.28, height - 0.16, 0), 0.18, GOLD, 2.6, "Lantern")
	PuffMeshKit.cone(root, Vector3(0.28, height + 0.05, 0), 0.22, 0.18, "#C98A62", 6, Vector3(0, 0, 180), 0.0, "LampCap")
	rotators.append({"node": glow, "kind": "pulse", "phase": pos.x * 0.2, "base_scale": 1.0})


func _add_fan(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	bg_root.add_child(root)
	PuffMeshKit.cylinder(root, Vector3(0, 0.09, 0), 0.3, 0.18, "#3E7E7A", 8, Vector3.ZERO, 0.0, "FanBase")
	PuffMeshKit.cylinder(root, Vector3(0, 0.5, 0), 0.08, 0.9, "#F4D6B2", 6, Vector3.ZERO, 0.0, "FanPole")
	var rotor := Node3D.new()
	rotor.position = Vector3(0, 0.98, 0)
	root.add_child(rotor)
	for i in 3:
		var blade := PuffMeshKit.box(rotor, Vector3(0, 0, 0), Vector3(0.72, 0.1, 0.05), GOLD, Vector3(0, 0, i * 120), 0.0, "Blade")
		blade.position = Vector3(cos(deg_to_rad(i * 120.0)) * 0.32, sin(deg_to_rad(i * 120.0)) * 0.32, 0)
		blade.rotation.z = deg_to_rad(i * 120.0 + 90)
	PuffMeshKit.cylinder(rotor, Vector3(0, 0, 0.04), 0.1, 0.08, CORAL, 7, Vector3(0, 0, 90), 0.0, "FanHub")
	rotators.append({"node": rotor, "kind": "spin_y", "speed": 1.1})


func _add_pipe(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	bg_root.add_child(root)
	PuffMeshKit.cylinder(root, Vector3(0, 0, 0), 0.17, 2.8, "#7E9AA7", 8, Vector3(0, 0, 90), 0.0, "Pipe")
	PuffMeshKit.cylinder(root, Vector3(0, 0, 0), 0.23, 0.18, "#D9B56A", 8, Vector3(0, 0, 90), 0.0, "Joint")
	PuffMeshKit.box(root, Vector3(0.3, 0.35, 0), Vector3(0.35, 0.55, 0.35), "#7E9AA7", Vector3.ZERO, 0.0, "Valve")
	PuffMeshKit.cylinder(root, Vector3(-1.1, 0, 0), 0.11, 0.2, "#D9B56A", 6, Vector3(0, 0, 90), 0.0, "Cap")


func _add_menu(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	bg_root.add_child(root)
	PuffMeshKit.box(root, Vector3(0, 0.85, 0), Vector3(1.4, 1.5, 0.8), "#3E7E7A", Vector3.ZERO, 0.0, "Kiosk")
	PuffMeshKit.box(root, Vector3(0, 1.25, 0.43), Vector3(1.0, 0.48, 0.05), "#173C46", Vector3.ZERO, 0.0, "Screen")
	PuffMeshKit.quad(root, Vector3(0, 1.25, 0.47), Vector2(0.85, 0.33), MINT, true, false, "ScreenGlow")
	PuffMeshKit.cylinder(root, Vector3(0.38, 0.65, 0.44), 0.08, 0.05, CORAL, 6, Vector3(0, 0, 90), 0.0, "Knob")
	PuffMeshKit.cone(root, Vector3(0, 1.8, 0), 1.0, 0.45, GOLD, 6, Vector3.ZERO, 0.0, "Awning")
	PuffMeshKit.box(root, Vector3(0, 0.05, 0), Vector3(1.7, 0.1, 1.0), "#8A6F5B", Vector3.ZERO, 0.0, "Base")


func _spawn_run_entities() -> void:
	player_rig = PuffPlayerRig.new()
	player_rig.name = "Player"
	entity_root.add_child(player_rig)
	player_rig.setup_weapons(sim.loadout)
	# 玩法页枪体侧持并缩短约 15%，避免枪口特效吞掉角色轮廓。
	player_rig.weapon_pivot.scale = Vector3.ONE * 0.70
	player_rig.weapon_pivot.rotation.y = -0.16
	for gun in player_rig.gun_nodes:
		gun.position = Vector3(0.0, -0.035, 0.08)
		_tune_gameplay_gun(gun)
	partner_rig = PuffPartnerRig.new()
	partner_rig.name = "Partner"
	entity_root.add_child(partner_rig)
	pursuit_giant = PuffPursuitGiant.new()
	pursuit_giant.name = "PursuitGiant"
	entity_root.add_child(pursuit_giant)
	pursuit_giant.visible = false
	for enemy in sim.enemies:
		var rig := PuffRobotRig.new()
		rig.name = "Robot_%s" % str(enemy["id"])
		rig.setup(enemy)
		entity_root.add_child(rig)
		enemy_rigs[str(enemy["id"])] = rig
		if sim.is_range:
			var label := PuffWorldLabel.new()
			label.name = "RobotNameLabel"
			label.setup(str(enemy["name"]), Vector3(0, float(enemy["height"]) + 0.55, 0.15), ui_font, "#FFF9E9", 36, 0.005, sim.geometry.blockers)
			rig.add_child(label)
	for entry in sim.loot:
		if bool(entry["alive"]):
			_create_loot_node(entry)
	_sync_ammo_drops()
	_update_run_views(0.0)


func _tune_gameplay_gun(gun: PuffWeaponVisual) -> void:
	# 枪身去饱和，发光件保持原色，视觉焦点只留在枪口。
	for node in gun.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var mat := mesh.material_override as StandardMaterial3D
		if mat == null or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or mat.emission_enabled:
			continue
		if str(mat.get_meta("family", "painted")) != "painted":
			continue
		var col := mat.albedo_color
		var gray := col.r * 0.2126 + col.g * 0.7152 + col.b * 0.0722
		var muted := col.lerp(Color(gray, gray, gray, col.a), 0.35)
		mesh.material_override = PuffMeshKit.material("#" + muted.to_html(false))


func _create_loot_node(entry: Dictionary) -> void:
	var template: Dictionary = entry["template"]
	var item_id := str(entry["id"])
	var root := Node3D.new()
	root.name = "Loot_%s" % item_id
	root.position = Vector3(float(entry["x"]), 0.02, float(entry["y"]))
	if bool(entry.get("dropped", false)):
		root.set_meta("drop_age", 0.0)
	entity_root.add_child(root)
	var holder := Node3D.new()
	holder.name = "Holder"
	root.add_child(holder)
	var color := str(template.get("color", "#FFD166"))
	var shape := str(template.get("shape", "ball"))
	match shape:
		"core":
			var core := PuffMeshKit.ico(holder, Vector3(0, 0.18, 0), 0.26, "#8FF5CF", 2.1, "EnergyCore")
			core.scale = Vector3(0.65, 1.45, 0.65)
			PuffMeshKit.box(holder, Vector3(0, 0.18, 0), Vector3(0.06, 0.52, 0.06), "#DFFFF4", Vector3(0, 0, 0), 2.8, "CoreBeam")
			PuffMeshKit.cylinder(holder, Vector3(0, -0.03, 0), 0.34, 0.05, GOLD, 10, Vector3.ZERO, 0.4, "CoreRing")
		"star":
			PuffMeshKit.ico(holder, Vector3(0, 0.15, 0), 0.23, color, 0.9, "StarSeed")
			for i in 5:
				var angle := TAU * float(i) / 5.0
				PuffMeshKit.ico(holder, Vector3(cos(angle) * 0.22, 0.15 + sin(angle) * 0.22, 0), 0.11, color, 0.9, "StarPoint")
		"flower":
			PuffMeshKit.cylinder(holder, Vector3(0, 0.08, 0), 0.12, 0.15, GOLD, 8, Vector3.ZERO, 0.3, "PetalHub")
			for i in 6:
				var angle := TAU * float(i) / 6.0
				var petal := PuffMeshKit.ico(holder, Vector3(cos(angle) * 0.2, 0.12, sin(angle) * 0.2), 0.09, CORAL, 0.2, "Petal")
				petal.scale = Vector3(1.5, 0.5, 0.7)
			PuffMeshKit.cylinder(holder, Vector3(0, -0.08, 0), 0.035, 0.36, "#6EA78E", 5, Vector3.ZERO, 0.0, "Stem")
		"shard":
			var shard := PuffMeshKit.cone(holder, Vector3(0, 0.12, 0), 0.16, 0.5, color, 4)
			shard.rotation_degrees = Vector3(0, 45, 18)
			var shard2 := PuffMeshKit.cone(holder, Vector3(0.1, 0.1, 0), 0.08, 0.3, "#DFFFF4", 4)
			shard2.rotation_degrees = Vector3(0, 30, -20)
		"jar":
			PuffMeshKit.cylinder(holder, Vector3(0, 0.11, 0), 0.18, 0.35, color, 8, Vector3.ZERO, 0.1, "Jar")
			PuffMeshKit.cylinder(holder, Vector3(0, 0.31, 0), 0.12, 0.06, GOLD, 8, Vector3.ZERO, 0.3, "JarLid")
			for i in 3:
				PuffMeshKit.sphere(holder, Vector3(-0.08 + i * 0.08, 0.08, 0.1), 0.06, "#FFF3D6", 6, 3, 0.3, "Bubble")
		"fish":
			var body := PuffMeshKit.ico(holder, Vector3(0, 0.14, 0), 0.2, color, 0.5, "Fish")
			body.scale = Vector3(1.5, 0.9, 0.7)
			PuffMeshKit.cone(holder, Vector3(-0.3, 0.14, 0), 0.13, 0.26, GOLD, 5, Vector3(0, 0, -90), 0.2, "Tail")
			PuffMeshKit.box(holder, Vector3(0, 0.14, 0), Vector3(0.1, 0.1, 0.4), "#3A3E52", Vector3.ZERO, 0.0, "Magnet")
		"fan":
			PuffMeshKit.box(holder, Vector3(0, 0.16, 0), Vector3(0.4, 0.3, 0.4), TEAL, Vector3.ZERO, 0.0, "FanBox")
			var rotor := Node3D.new()
			rotor.position = Vector3(0, 0.34, 0)
			holder.add_child(rotor)
			for i in 3:
				var blade := PuffMeshKit.box(rotor, Vector3.ZERO, Vector3(0.38, 0.04, 0.13), GOLD, Vector3(0, 0, i * 120), 0.0, "Blade")
				blade.position = Vector3(cos(deg_to_rad(i * 120)) * 0.14, 0, sin(deg_to_rad(i * 120)) * 0.14)
			rotators.append({"node": rotor, "kind": "spin_y", "speed": 3.0})
		"panel":
			PuffMeshKit.box(holder, Vector3(0, 0.18, 0), Vector3(0.72, 0.46, 0.07), "#3E7E7A", Vector3(0, 0, -8), 0.0, "PanelFrame")
			PuffMeshKit.quad(holder, Vector3(0, 0.18, 0.045), Vector2(0.58, 0.34), color, true, false, "PanelGlass")
			PuffMeshKit.box(holder, Vector3(0, 0.18, 0.045), Vector3(0.55, 0.025, 0.02), "#DFFFF4", Vector3(0, 0, 0), 2.0, "PanelLineA")
			PuffMeshKit.box(holder, Vector3(0, 0.18, 0.046), Vector3(0.025, 0.3, 0.02), "#DFFFF4", Vector3(0, 0, 0), 2.0, "PanelLineB")
		"radio":
			PuffMeshKit.box(holder, Vector3(0, 0.15, 0), Vector3(0.55, 0.32, 0.25), "#C98A62", Vector3.ZERO, 0.0, "Radio")
			PuffMeshKit.cylinder(holder, Vector3(-0.15, 0.15, 0.14), 0.07, 0.04, "#173C46", 8, Vector3(0, 0, 90), 0.0, "Speaker")
			PuffMeshKit.cylinder(holder, Vector3(0.16, 0.15, 0.14), 0.05, 0.04, GOLD, 7, Vector3(0, 0, 90), 0.3, "Knob")
			PuffMeshKit.cylinder(holder, Vector3(0.25, 0.35, 0), 0.02, 0.4, "#3A3E52", 5, Vector3(0, 0, 22), 0.0, "Antenna")
		_:
			PuffMeshKit.ico(holder, Vector3(0, 0.15, 0), 0.22, color, 0.7, "DefaultItem")
	PuffMeshKit.cylinder(root, Vector3(0, 0.01, 0), 0.34, 0.03, MINT, 10, Vector3.ZERO, 0.3, "GlowRing")
	var ring := PuffMeshKit.cylinder(root, Vector3(0, 0.02, 0), 0.42, 0.025, color, 12, Vector3.ZERO, 0.4, "Halo")
	ring.material_override = PuffMeshKit.material(color, 0.5, true)
	rotators.append({"node": holder, "kind": "spin_y", "speed": 1.1})
	loot_nodes[item_id] = {"root": root, "holder": holder, "entry": entry}


func _sync_loot_nodes() -> void:
	if sim == null:
		return
	for entry in sim.loot:
		var item_id := str(entry.get("id", ""))
		if item_id.is_empty() or not bool(entry.get("alive", false)):
			continue
		if not loot_nodes.has(item_id):
			_create_loot_node(entry)


func _sync_ammo_drops() -> void:
	var alive := {}
	for drop in sim.ammo_drops:
		var drop_id := str(drop.get("id", ""))
		if not bool(drop.get("alive", true)):
			continue
		alive[drop_id] = true
		if not ammo_nodes.has(drop_id):
			ammo_nodes[drop_id] = _create_ammo_node(drop)
		if ammo_nodes.has(drop_id):
			(ammo_nodes[drop_id] as Node3D).visible = true
	for drop_id in ammo_nodes.keys():
		if not alive.has(drop_id) and is_instance_valid(ammo_nodes[drop_id]):
			(ammo_nodes[drop_id] as Node3D).visible = false


func _sync_projectiles() -> void:
	var active := {}
	for projectile in sim.projectiles:
		var uid := str(projectile.get("uid", ""))
		if uid == "":
			continue
		active[uid] = true
		var node: Node3D = projectile_nodes.get(uid)
		if node == null or not is_instance_valid(node):
			if projectile_nodes.size() >= MAX_PROJECTILE_NODES:
				continue
			node = _acquire_projectile_node(projectile)
			if node != null:
				projectile_nodes[uid] = node
		if node == null:
			continue
		var height := 0.62
		if str(projectile.get("kind", "")) == "grenade":
			var duration := maxf(0.01, float(projectile.get("duration", 0.5)))
			var progress := clampf(float(projectile.get("age", 0.0)) / duration, 0.0, 1.0)
			height += sin(progress * PI) * 1.1
		node.position = Vector3(float(projectile["pos"].x), height, float(projectile["pos"].y))
		var velocity: Vector2 = projectile.get("vel", Vector2.ZERO)
		if velocity.length_squared() > 0.001:
			node.rotation.y = -atan2(velocity.y, velocity.x)
		if node.get_meta("whale_trail", false):
			_update_whale_trail(node)
	for uid in projectile_nodes.keys():
		if not active.has(uid):
			var old = projectile_nodes[uid]
			if is_instance_valid(old):
				old.visible = false
				var pool_key := str(old.get_meta("pool_key", ""))
				if not projectile_pool.has(pool_key):
					projectile_pool[pool_key] = []
				if (projectile_pool[pool_key] as Array).size() < MAX_PROJECTILE_POOL:
					(projectile_pool[pool_key] as Array).append(old)
				else:
					old.queue_free()
			projectile_nodes.erase(uid)


func _projectile_pool_key(projectile: Dictionary) -> String:
	return "%s|%s|%s" % [str(projectile.get("owner", "player")), str(projectile.get("kind", "")), str(projectile.get("color", ""))]


func _acquire_projectile_node(projectile: Dictionary) -> Node3D:
	var pool_key := _projectile_pool_key(projectile)
	if projectile_pool.has(pool_key):
		var pool: Array = projectile_pool[pool_key]
		while not pool.is_empty():
			var reused := pool.pop_back() as Node3D
			if is_instance_valid(reused):
				reused.visible = true
				reused.set_meta("trail_samples", [])
				for segment in reused.get_meta("trail_segments", []):
					(segment as Node3D).visible = false
				return reused
	return _create_projectile_node(projectile, pool_key)


func _create_projectile_node(projectile: Dictionary, pool_key: String = "") -> Node3D:
	var root := Node3D.new()
	entity_root.add_child(root)
	var color := str(projectile.get("color", "#FFD166"))
	if str(projectile.get("owner", "player")) == "player":
		if str(projectile.get("kind", "")) == "grenade":
			PuffMeshKit.sphere(root, Vector3.ZERO, 0.16, color, 8, 4, 1.4, "WhaleGrenade")
			PuffMeshKit.cone(root, Vector3(-0.2, 0, 0), 0.12, 0.22, color, 7, Vector3(0, 0, 90), 0.8, "WhaleTail")
			PuffMeshKit.cylinder(root, Vector3(0.02, 0, 0), 0.22, 0.035, "#FFF3D6", 12, Vector3(0, 0, 90), 1.2, "WhaleRing")
			PuffMeshKit.box(root, Vector3(0, -0.16, 0), Vector3(0.22, 0.03, 0.08), "#3A3E52", Vector3.ZERO, 0.0, "GrenadeFin")
		else:
			PuffMeshKit.ico(root, Vector3.ZERO, 0.08, color, 2.2, "Projectile")
	else:
		PuffMeshKit.sphere(root, Vector3.ZERO, 0.12, color, 7, 4, 1.4, "EnemyOrb")
		PuffMeshKit.ico(root, Vector3.ZERO, 0.19, color, 0.35, "EnemyOrbHalo")
	root.position = Vector3(float(projectile["pos"].x), 0.62, float(projectile["pos"].y))
	root.set_meta("pool_key", pool_key)
	root.set_meta("whale_trail", false)
	root.set_meta("trail_samples", [])
	if str(projectile.get("owner", "player")) == "player" and str(projectile.get("kind", "")) == "grenade":
		# 固定数量的线段连接真实抛物线采样，不按帧新建拖尾节点。
		var trail: Array[MeshInstance3D] = []
		for i in 10:
			var segment := PuffMeshKit.box_between(root, Vector3.ZERO, Vector3(0, 0, 1), 0.035, color, 1.0, "WhaleTrail")
			segment.visible = false
			segment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			trail.append(segment)
		root.set_meta("trail_segments", trail)
		root.set_meta("whale_trail", true)
	return root


func _update_whale_trail(root: Node3D) -> void:
	var segments: Array = root.get_meta("trail_segments", [])
	if segments.is_empty():
		return
	var samples: Array = root.get_meta("trail_samples", [])
	var point := root.position
	if samples.is_empty() or (samples.back() as Vector3).distance_to(point) > 0.015:
		samples.append(point)
	if samples.size() > segments.size() + 1:
		samples.pop_front()
	root.set_meta("trail_samples", samples)
	for i in segments.size():
		var segment := segments[i] as MeshInstance3D
		if i + 1 >= samples.size():
			segment.visible = false
			continue
		var a := samples[i] as Vector3
		var b := samples[i + 1] as Vector3
		var delta := b - a
		var length := delta.length()
		segment.visible = length > 0.01
		if not segment.visible:
			continue
		segment.position = (a + b) * 0.5 - root.position
		segment.basis = Basis.looking_at(delta.normalized(), Vector3.UP)
		segment.scale = Vector3(1.0 - float(i) / float(segments.size() + 1), 1.0 - float(i) / float(segments.size() + 1), length)


func _create_ammo_node(drop: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(float(drop["x"]), 0.18, float(drop["y"]))
	entity_root.add_child(root)
	if bool(drop.get("repair", false)):
		PuffMeshKit.sphere(root, Vector3.ZERO, 0.17, MINT, 8, 4, 1.4, "RepairBubble")
		PuffMeshKit.box(root, Vector3.ZERO, Vector3(0.25, 0.07, 0.25), "#FFF3D6", Vector3.ZERO, 1.2, "RepairA")
		PuffMeshKit.box(root, Vector3.ZERO, Vector3(0.07, 0.25, 0.25), "#FFF3D6", Vector3.ZERO, 1.2, "RepairB")
	else:
		PuffMeshKit.box(root, Vector3.ZERO, Vector3(0.17, 0.3, 0.17), GOLD, Vector3(0, 0, -14), 0.7, "AmmoCan")
		PuffMeshKit.box(root, Vector3(0, 0.16, 0), Vector3(0.2, 0.06, 0.2), "#3A3E52", Vector3.ZERO, 0.0, "AmmoLid")
	PuffMeshKit.shadow_blob(root, Vector3(0, 0.01, 0), 0.16)
	rotators.append({"node": root, "kind": "hover", "phase": float(drop.get("bob", 0.0)), "base_y": root.position.y})
	return root


static func camera_center_for(pos: Vector2, map_w: float, map_h: float, margin: float = 4.0) -> Vector2:
	# 让返航门与地图边缘也能尽量把玩家留在画面中心；4 m 内允许相机贴边。
	var safe := maxf(0.5, margin)
	return Vector2(clampf(pos.x, safe, maxf(safe, map_w - safe)), clampf(pos.y, safe, maxf(safe, map_h - safe)))


func _setup_run_camera() -> void:
	var margin := float(sim.tuning.get("camera_safe_margin", 4.0))
	var center := camera_center_for(Vector2(float(sim.player["x"]), float(sim.player["y"])), float(sim.level_data.get("width", 72.0)), float(sim.level_data.get("height", 52.0)), margin)
	cam_x = center.x
	cam_y = center.y
	cam_target_x = cam_x
	cam_target_y = cam_y
	camera.fov = float(PuffWorldLabel.budget().get("camera", {}).get("fov", 38.0))
	camera_initialized = true
	_apply_camera(0.0, true)


func _current_zone_for_player() -> Dictionary:
	if sim == null:
		return _home_zone()
	return sim.geometry.zone_at(Vector2(float(sim.player["x"]), float(sim.player["y"])))


func _update_environment_blend(delta: float) -> void:
	if mode == "home" or mode == "prep":
		return
	var zone := _current_zone_for_player()
	var zone_id := str(zone.get("id", ""))
	if zone_id == sky_zone_id and not sky_transition_active:
		return
	var top := PuffMeshKit.color_of(str(zone.get("sky_top", "#FFC9A8")))
	var horizon := PuffMeshKit.color_of(str(zone.get("sky_bottom", "#A8E6CF")))
	var target_colors: Array[Color] = [top, horizon.lightened(0.18), horizon.lightened(0.18), horizon.darkened(0.2)]
	if zone_id != sky_zone_id:
		sky_zone_id = zone_id
		sky_from.assign([sky_mat.sky_top_color, sky_mat.sky_horizon_color, sky_mat.ground_horizon_color, sky_mat.ground_bottom_color])
		sky_to = target_colors
		sky_transition_time = 0.0
		sky_transition_active = true
	if not sky_transition_active:
		return
	sky_transition_time += delta
	var duration := float(PuffWorldLabel.budget().get("performance", {}).get("sky_transition_seconds", 0.6))
	var t := clampf(sky_transition_time / maxf(0.01, duration), 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	sky_mat.sky_top_color = sky_from[0].lerp(sky_to[0], t)
	sky_mat.sky_horizon_color = sky_from[1].lerp(sky_to[1], t)
	sky_mat.ground_horizon_color = sky_from[2].lerp(sky_to[2], t)
	sky_mat.ground_bottom_color = sky_from[3].lerp(sky_to[3], t)
	sky_write_count += 1
	if t >= 1.0:
		sky_transition_active = false


func update_view(delta: float) -> void:
	world_time += delta
	if mode == "home" or mode == "prep":
		home_time += delta
		_update_home(delta)
	else:
		_update_run_views(delta)
	_update_transient_fx(delta)
	_update_rail_charge(delta)
	_update_rotators(delta)
	_update_motes(delta)
	_update_environment_blend(delta)
	_apply_camera(delta, false)


func _update_home(delta: float) -> void:
	if player_rig != null:
		player_rig.update_home(delta, home_time)
	if partner_rig != null and not PuffAccessibility.reduced_motion:
		partner_rig.update_home(delta)
	if home_balloon != null:
		home_balloon.rotation.y = sin(home_time * 0.3) * 0.04 if not PuffAccessibility.reduced_motion else 0.0
	# 镜头轻缓呼吸，让首页不僵。
	cam_target_x = 7.0 + (sin(home_time * 0.23) * 0.15 if not PuffAccessibility.reduced_motion else 0.0)
	cam_target_y = 2.35 + (sin(home_time * 0.45) * 0.06 if not PuffAccessibility.reduced_motion else 0.0)
	cam_x = cam_target_x
	cam_y = cam_target_y


func _update_run_views(delta: float) -> void:
	if sim == null:
		return
	_update_deferred_deaths(delta)
	if player_rig != null:
		player_rig.update_from_sim(sim, delta)
	if partner_rig != null:
		partner_rig.update_from_sim(sim, delta)
	if pursuit_giant != null:
		pursuit_giant.update_from_sim(sim, delta, camera, player_rig)
	for enemy in sim.enemies:
		var id := str(enemy["id"])
		if enemy_rigs.has(id):
			(enemy_rigs[id] as PuffRobotRig).update_from_sim(enemy, delta, sim)
	_sync_loot_nodes()
	for item_id in loot_nodes.keys():
		var data: Dictionary = loot_nodes[item_id]
		var entry: Dictionary = data["entry"]
		var root: Node3D = data["root"]
		if not is_instance_valid(root):
			continue
		root.visible = bool(entry.get("alive", true)) and not bool(entry.get("ignored", false))
		if root.visible:
			var base_y := 0.02
			if bool(entry.get("dropped", false)):
				var age := float(root.get_meta("drop_age", 0.0)) + delta
				root.set_meta("drop_age", age)
				base_y += absf(sin(age * 10.0)) * 0.55 * exp(-age * 3.2)
			root.position.y = base_y + (sin(world_time * 2.8 + float(entry["x"])) * 0.06 if not PuffAccessibility.reduced_motion else 0.0)
	_sync_ammo_drops()
	_sync_projectiles()
	var has_core: bool = sim.inventory.has_core() or sim.partner_inventory.has_core()
	if has_core and not return_path_built:
		_build_return_path()
	if return_path_root != null:
		return_path_root.visible = has_core
	if core_beam != null:
		core_beam.visible = not has_core
	# 飞船/远景风扇等旋转
	gate_progress = sim.gate_hold / maxf(0.001, float(sim.tuning.get("extract_hold", 2.5)))
	if gate_root != null:
		if gate_portal_mat != null:
			var active := sim.gate_inside
			gate_portal_mat.albedo_color = Color(0.62, 0.95, 0.86, 0.16 + (0.22 if active else 0.0) + gate_progress * 0.12)
			gate_portal_mat.emission_energy_multiplier = 0.6 + gate_progress * 1.8 + (0.4 if active else 0.0)
		if gate_beam_mat != null:
			gate_beam_mat.emission_energy_multiplier = 0.3 + gate_progress * 1.2 + (0.9 if sim.pursuit_active else 0.0)
		if gate_beam != null:
			gate_beam.visible = sim.gate_inside or sim.pursuit_active
		gate_root.rotation.z = sin(world_time * 1.8) * 0.003 if not PuffAccessibility.reduced_motion else 0.0
	# 相机与玩家共用同一个插值位置，不再二次阻尼，避免角色在屏幕里前后滑动。
	var map_w := float(sim.level_data.get("width", 72.0))
	var map_h := float(sim.level_data.get("height", 52.0))
	var player_render_pos := sim.render_position(sim.player)
	var margin := float(sim.tuning.get("camera_safe_margin", 4.0))
	var center := camera_center_for(player_render_pos, map_w, map_h, margin)
	cam_target_x = center.x
	cam_target_y = center.y
	if player_render_pos.distance_to(Vector2(sim_prev_x, sim_prev_y)) > 9.0:
		cam_x = cam_target_x
		cam_y = cam_target_y
	sim_prev_x = player_render_pos.x
	sim_prev_y = player_render_pos.y


func _update_rotators(delta: float) -> void:
	if PuffAccessibility.reduced_motion:
		return
	for entry in rotators:
		var node: Node3D = entry.get("node")
		if node == null or not is_instance_valid(node):
			continue
		match str(entry.get("kind", "")):
			"spin_y":
				node.rotation.y += float(entry.get("speed", 1.0)) * delta
			"pulse":
				var s := 1.0 + sin(world_time * 2.4 + float(entry.get("phase", 0.0))) * 0.1
				node.scale = Vector3.ONE * s * float(entry.get("base_scale", 1.0))
			"hover":
				var base_y := float(entry.get("base_y", 0.0))
				node.position.y = base_y + sin(world_time * 1.7 + float(entry.get("phase", 0.0))) * 0.08
			"drift":
				var base_x := float(entry.get("base_x", 0.0))
				node.position.x = base_x + sin(world_time * 0.08 + float(entry.get("phase", 0.0))) * 1.2
			"bird":
				node.position.y += sin(world_time * 2.0 + float(entry.get("phase", 0.0))) * delta * 0.18
				node.rotation.y = sin(world_time * 0.3 + float(entry.get("phase", 0.0))) * 0.08


func _apply_camera(delta: float, snap: bool) -> void:
	if _is_topdown():
		# 顶视相机直接锁定玩家渲染位置；任何二次阻尼都会让角色相对画面滑动。
		cam_x = cam_target_x
		cam_y = cam_target_y
		var shake_x := 0.0
		var shake_y := 0.0
		if shake_amount > 0.005:
			shake_x = sin(world_time * 72.3) * shake_amount
			shake_y = cos(world_time * 63.7) * shake_amount * 0.65
			shake_amount = lerpf(shake_amount, 0.0, 1.0 - exp(-9.0 * delta))
		var cfg: Dictionary = PuffWorldLabel.budget().get("camera", {})
		camera.fov = float(cfg.get("fov", 38.0))
		var cam_height := float(cfg.get("height", 13.0))
		var cam_back := float(cfg.get("back", 15.5))
		var target_y := float(cfg.get("target_y", 0.25))
		camera.position = Vector3(cam_x + shake_x, cam_height, cam_y + cam_back + shake_y)
		camera.look_at(Vector3(cam_x + shake_x * 0.35, target_y, cam_y + shake_y * 0.4), Vector3.UP)
		_update_backdrop()
		return
	if not camera_initialized:
		cam_x = cam_target_x
		cam_y = cam_target_y
	var speed := 1.0 if snap else 1.0 - exp(-5.2 * delta)
	cam_x = lerpf(cam_x, cam_target_x, speed)
	cam_y = lerpf(cam_y, cam_target_y, speed)
	var shake_x := 0.0
	var shake_y := 0.0
	if shake_amount > 0.005:
		shake_x = sin(world_time * 72.3) * shake_amount
		shake_y = cos(world_time * 63.7) * shake_amount * 0.65
		shake_amount = lerpf(shake_amount, 0.0, 1.0 - exp(-9.0 * delta))
	var cam_pos := Vector3(cam_x + shake_x, cam_y + 3.22 + shake_y, 15.8)
	var target := Vector3(cam_x + shake_x * 0.55, cam_y + shake_y * 0.35, 0.0)
	if mode == "home" or mode == "prep":
		cam_pos = Vector3(cam_x, cam_y + 3.1, 14.8)
		target = Vector3(cam_x, cam_y, 0.0)
	camera.position = cam_pos
	camera.look_at(target, Vector3.UP)


func screen_position_of(world_xy: Vector2) -> Vector2:
	if camera == null:
		return Vector2(-100, -100)
	if _is_topdown():
		return camera.unproject_position(Vector3(world_xy.x, 0.7, world_xy.y))
	return camera.unproject_position(Vector3(world_xy.x, world_xy.y, 0.15))


func shake_camera(amount: float) -> void:
	if PuffAccessibility.reduced_motion:
		return
	shake_amount = maxf(shake_amount, amount)


func handle_event(ev: Dictionary) -> void:
	match str(ev.get("type", "")):
		"shot":
			var vib := float(ev.get("recoil", 1.0))
			shake_camera(0.015 + vib * 0.008)
			var weapon_id := str(ev.get("weapon", ""))
			var weapon_data: Dictionary = PuffData.weapons().get(weapon_id, {})
			var vfx_style := str(weapon_data.get("vfx", "line"))
			var tracer_width := float(weapon_data.get("tracer_width", 0.028))
			for trace in ev.get("traces", []):
				var from := Vector2(trace["from"])
				var to := Vector2(trace["to"])
				_spawn_weapon_trace(from, to, str(ev.get("color", GOLD)), vfx_style, tracer_width)
			_spawn_player_muzzle(str(ev.get("color", GOLD)), weapon_id, float(weapon_data.get("muzzle_scale", 1.0)))
			if weapon_id == "rail" and rail_charge_root != null:
				rail_charge_root.set_meta("release_age", 0.0)
			if player_rig != null:
				player_rig.fire_feedback(vib)
		"charge_start":
			if str(ev.get("weapon", "")) == "rail":
				_show_rail_charge()
		"launch":
			shake_camera(0.025)
			var weapon_id := str(ev.get("weapon", "launcher"))
			var weapon_data: Dictionary = PuffData.weapons().get(weapon_id, {})
			_spawn_player_muzzle(str(ev.get("color", SKY_BLUE)), weapon_id, float(weapon_data.get("muzzle_scale", 1.2)))
			if player_rig != null:
				player_rig.fire_feedback(2.0)
		"hit":
			_spawn_hit_burst(Vector2(ev["position"]), str(ev.get("color", GOLD)), bool(ev.get("shielded", false)), bool(ev.get("core", false)), str(ev.get("weapon", "")), ev.get("dir", Vector2.ZERO))
			shake_camera(0.008)
		"enemy_down":
			# 等机器人完成收缩再爆碎片，避免模型尚在眼前就提前散架。
			death_fragment_queue.append({"position": Vector2(ev["position"]), "color": str(ev.get("color", CORAL)), "accent": str(ev.get("accent", GOLD)), "age": 0.0, "delay": float(PuffDesignTokens.motion("slow", 0.28))})
			shake_camera(0.02)
		"explosion":
			_spawn_explosion(Vector2(ev["position"]), float(ev.get("radius", 2.0)), str(ev.get("color", GOLD)), str(ev.get("weapon", "launcher")))
			shake_camera(0.065)
		"enemy_splash":
			_spawn_hit_burst(Vector2(ev["position"]), str(ev.get("color", SKY_BLUE)), false, false)
		"pickup", "partner_item":
			_spawn_pickup_sparkle(Vector2(ev["position"]), str(ev.get("color", GOLD)))
			_spawn_loot_reveal(Vector2(ev["position"]), ev)
		"dropped":
			_sync_loot_nodes()
			_spawn_pickup_sparkle(Vector2(float(ev.get("x", sim.player["x"])), float(ev.get("y", sim.player["y"]))), "#9EE7D6")
		"core_found":
			shake_camera(0.075)
			_spawn_core_ceremony(Vector2(float(ev.get("x", 0.0)), float(ev.get("y", 10.0))))
		"pursuit_start":
			shake_camera(0.09)
			_spawn_pursuit_alert(Vector2(float(ev.get("x", 0.0)), float(ev.get("y", 10.0))))
		"pursuit_low":
			shake_camera(0.035)
		"giant_stomp":
			shake_camera(0.055)
			_spawn_giant_stomp(Vector2(float(ev.get("x", 0.0)), float(ev.get("y", 0.2))))
		"footstep":
			_spawn_footstep_puff(Vector2(float(ev.get("position", Vector2.ZERO).x), float(ev.get("position", Vector2.ZERO).y)))
		"dash":
			shake_camera(0.018)
			_spawn_dash_trail(Vector2(float(ev.get("x", 0.0)), float(ev.get("y", 0.0))), Vector2(ev.get("dir", Vector2.RIGHT)))
		"player_hit":
			shake_camera(0.11)
			_spawn_player_hit(Vector2(ev["position"]))
		"rescue":
			shake_camera(0.08)
		"partner_net":
			_spawn_bubble(Vector2(ev["position"]))
		"stun_burst":
			_spawn_bubble(Vector2(ev["position"]))
		"sonic_burst":
			_spawn_sonic(Vector2(ev["position"]))
		"magnet_pull":
			_spawn_magnet_pull(Vector2(ev["position"]), str(ev.get("target", "")))
		"ammo_pickup":
			_spawn_ammo_pickup(Vector2(ev["position"]))
		"emergency_ammo":
			_spawn_ammo_pickup(Vector2(float(sim.player["x"]), float(sim.player["y"])))
		"repair":
			_spawn_repair_burst(Vector2(ev["position"]))
		"gate_enter":
			shake_camera(0.035)
		"success":
			shake_camera(0.02)
		"enemy_shoot":
			var origin := Vector2(ev["position"])
			var shot_dir: Vector2 = ev.get("dir", Vector2.ZERO)
			if shot_dir.length_squared() < 0.001 and sim != null:
				shot_dir = Vector2(float(sim.player["x"]), float(sim.player["y"])) - origin
			shot_dir = shot_dir.normalized() if shot_dir.length_squared() > 0.001 else Vector2.RIGHT
			spawn_tracer(origin, origin + shot_dir * 1.4, str(ev.get("color", CORAL)), 0.018)


func _update_deferred_deaths(delta: float) -> void:
	var remaining: Array[Dictionary] = []
	for entry in death_fragment_queue:
		entry["age"] = float(entry["age"]) + delta
		if float(entry["age"]) >= float(entry["delay"]):
			_spawn_enemy_fragments(entry["position"], entry["color"], entry["accent"])
		else:
			remaining.append(entry)
	death_fragment_queue = remaining


func _spawn_loot_reveal(pos: Vector2, ev: Dictionary) -> void:
	if fx_root == null:
		return
	var rarity := str(ev.get("rarity", "common"))
	if rarity == "common":
		return
	var rarity_color := str(ev.get("rarity_color", GOLD))
	var is_legend := rarity == "legend"
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.95, pos.y)
	fx_root.add_child(root)
	var world_label := PuffWorldLabel.new()
	world_label.name = "LootWorldLabel"
	world_label.setup("%s · %s" % [str(ev.get("rarity_name", "稀有")), str(ev.get("name", "物资"))], Vector3.ZERO, ui_font, rarity_color, 52 if is_legend else 42, 0.005, sim.geometry.blockers if sim != null else [])
	root.add_child(world_label)
	var ring := PuffMeshKit.cylinder(root, Vector3(0, -0.2, 0), 0.25, 0.035, rarity_color, 16, Vector3.ZERO, 1.5, "LootRing")
	var ring_tw := create_tween()
	ring_tw.tween_property(ring, "scale", Vector3(3.2 if is_legend else 2.2, 1.0, 3.2 if is_legend else 2.2), 0.45)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(world_label, "position:y", 0.9 if is_legend else 0.65, 1.15)
	tw.tween_property(world_label, "opacity", 0.0, 0.5).set_delay(0.7)
	tw.tween_property(root, "scale", Vector3(0.92, 0.92, 0.92), 0.4).set_delay(0.4)
	tw.chain().tween_callback(root.queue_free)
	if is_legend:
		for i in 14:
			var angle := TAU * float(i) / 14.0
			var star := PuffMeshKit.ico(root, Vector3(0, 0.2, 0), 0.045, GOLD if i % 2 == 0 else CREAM, 2.0, "LegendSpark")
			var target := Vector3(cos(angle) * vfx_rng.randf_range(0.8, 1.7), sin(angle) * 0.7 + 0.35, 0.0)
			var st := create_tween()
			st.set_parallel(true)
			st.tween_property(star, "position", target, 0.7)
			st.tween_property(star, "scale", Vector3(0.01, 0.01, 0.01), 0.7)


func _spawn_core_ceremony(pos: Vector2) -> void:
	if fx_root == null:
		return
	var root := Node3D.new()
	root.name = "CoreCeremony"
	root.position = Vector3(pos.x, 0.06, pos.y)
	fx_root.add_child(root)
	for i in 3:
		var ring := PuffMeshKit.cylinder(root, Vector3(0, float(i) * 0.03, 0), 0.45 + i * 0.2, 0.035, GOLD if i % 2 == 0 else MINT, 22, Vector3.ZERO, 0.0, "CoreRing")
		ring.material_override = PuffMeshKit.material(GOLD if i % 2 == 0 else MINT, 1.8, true)
		var tw := create_tween()
		tw.tween_property(ring, "scale", Vector3(3.0 + i * 0.7, 3.0 + i * 0.7, 1.0), 0.5 + i * 0.12)
		tw.parallel().tween_property(ring, "transparency", 1.0, 0.55 + i * 0.1)
	var beam := PuffMeshKit.cylinder(root, Vector3(0, 1.5, 0), 0.18, 3.0, GOLD, 12, Vector3.ZERO, 0.0, "CoreSky")
	beam.material_override = PuffMeshKit.material(GOLD, 1.4, true)
	var bt := create_tween()
	bt.tween_property(beam, "scale", Vector3(2.2, 1.2, 2.2), 0.32)
	bt.parallel().tween_property(beam, "transparency", 1.0, 0.5)
	var cleanup := create_tween()
	cleanup.tween_interval(0.95)
	cleanup.tween_callback(root.queue_free)


func _spawn_footstep_puff(pos: Vector2) -> void:
	if fx_root == null:
		return
	var root := Node3D.new()
	root.name = "FootstepDust"
	root.position = Vector3(pos.x, 0.04, pos.y)
	fx_root.add_child(root)
	for i in 2:
		var puff := PuffMeshKit.ico(root, Vector3((float(i) - 0.5) * 0.18, 0.02, 0.0), 0.055, "#E7C9A5", 0.0, "Dust")
		puff.material_override = PuffMeshKit.material("#E7C9A5", 0.0, true)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(puff, "position:y", 0.16, 0.22)
		tw.tween_property(puff, "scale", Vector3(2.4, 1.2, 2.4), 0.22)
		tw.chain().tween_property(puff, "scale", Vector3(0.01, 0.01, 0.01), 0.16)
		if i == 1:
			tw.chain().tween_callback(root.queue_free)


func _spawn_dash_trail(pos: Vector2, dir: Vector2) -> void:
	if fx_root == null:
		return
	var root := Node3D.new()
	root.name = "DashTrail"
	root.position = Vector3(pos.x, 0.16, pos.y)
	fx_root.add_child(root)
	var back := -dir.normalized()
	var side := Vector2(-back.y, back.x)
	for i in 4:
		var puff := PuffMeshKit.ico(root, Vector3(0, 0.12 + float(i % 2) * 0.12, 0), 0.12 + 0.03 * i, MINT if i % 2 == 0 else CREAM, 0.0, "DashPuff")
		puff.material_override = PuffMeshKit.material(MINT if i % 2 == 0 else CREAM, 0.35, true)
		var target := Vector3(back.x * (0.45 + 0.18 * i) + side.x * (i - 1.5) * 0.15, 0.18, back.y * (0.45 + 0.18 * i) + side.y * (i - 1.5) * 0.15)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(puff, "position", target, 0.26)
		tw.tween_property(puff, "scale", Vector3(0.01, 0.01, 0.01), 0.3)
		if i == 3:
			tw.chain().tween_callback(root.queue_free)


func _spawn_pursuit_alert(pos: Vector2) -> void:
	if fx_root == null:
		return
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.65, pos.y)
	fx_root.add_child(root)
	for i in 3:
		var ring := PuffMeshKit.cylinder(root, Vector3(0, 0, float(i) * 0.02), 0.5, 0.025, GOLD, 18, Vector3.ZERO, 0.8, "AlertRing")
		var tw := create_tween()
		tw.tween_property(ring, "scale", Vector3(4.0 + i * 1.2, 4.0 + i * 1.2, 1.0), 0.55 + i * 0.12)
		tw.parallel().tween_property(ring, "position:y", 0.3, 0.55 + i * 0.12)
	var cleanup := create_tween()
	cleanup.tween_interval(0.95)
	cleanup.tween_callback(root.queue_free)


func _spawn_giant_stomp(pos: Vector2) -> void:
	if fx_root == null:
		return
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.32, pos.y)
	fx_root.add_child(root)
	var ring := PuffMeshKit.cylinder(root, Vector3.ZERO, 0.3, 0.04, "#D7B183", 18, Vector3.ZERO, 0.2, "StompRing")
	var tw := create_tween()
	tw.tween_property(ring, "scale", Vector3(4.2, 4.2, 1.0), 0.35)
	for i in 7:
		var angle := TAU * float(i) / 7.0
		var puff := PuffMeshKit.ico(root, Vector3.ZERO, vfx_rng.randf_range(0.12, 0.24), "#E7C9A5", 0.0, "Dust")
		puff.material_override = PuffMeshKit.material("#E7C9A5", 0.0, true)
		var target := Vector3(cos(angle) * vfx_rng.randf_range(1.0, 2.1), sin(angle) * 0.7 + 0.4, 0.0)
		var pt := create_tween()
		pt.set_parallel(true)
		pt.tween_property(puff, "position", target, 0.55)
		pt.tween_property(puff, "scale", Vector3(0.01, 0.01, 0.01), 0.55).set_delay(0.2)
	var cleanup := create_tween()
	cleanup.tween_interval(0.9)
	cleanup.tween_callback(root.queue_free)


func _activate_transient(kind: String, pos: Vector3, duration: float, config: Dictionary = {}) -> Node3D:
	if fx_root == null:
		return null
	if vfx_active.size() >= MAX_ACTIVE_VFX:
		# 上限内优先回收最旧特效；高压连射只损失旧特效，不无限创建节点。
		_release_transient(0)
	var pool: Array = vfx_pools.get(kind, [])
	var root: Node3D = null
	while not pool.is_empty():
		var candidate := pool.pop_back() as Node3D
		if is_instance_valid(candidate):
			root = candidate
			break
	if root == null:
		root = Node3D.new()
		root.name = "VFX_" + kind
		fx_root.add_child(root)
		_build_transient(root, kind, config)
	root.visible = true
	root.position = pos
	var angle := float(config.get("angle", 0.0))
	# trace 网格沿局部 Z，其它武器特效沿局部 X；分别映射到地图 XZ 方向。
	root.rotation = Vector3(0.0, PI * 0.5 - angle if kind.begins_with("trace:") else -angle, 0.0)
	root.scale = Vector3.ONE
	root.set_meta("vfx_kind", kind)
	root.set_meta("angle", float(config.get("angle", 0.0)))
	root.set_meta("age", 0.0)
	root.set_meta("duration", maxf(0.04, float(PuffDesignTokens.motion("quick", 0.08))) if PuffAccessibility.reduced_motion else duration)
	root.set_meta("config", config.duplicate())
	root.set_meta("core", bool(config.get("core", false)))
	_paint_transient(root, str(config.get("hex", GOLD)))
	for child in root.get_children():
		if child is Node3D:
			(child as Node3D).transform = child.get_meta("rest_transform", Transform3D.IDENTITY)
	vfx_active.append({"root": root, "age": 0.0, "duration": float(root.get_meta("duration"))})
	return root


func _release_transient(index: int) -> void:
	var effect: Dictionary = vfx_active[index]
	var root := effect["root"] as Node3D
	vfx_active.remove_at(index)
	if not is_instance_valid(root):
		return
	root.visible = false
	var kind := str(root.get_meta("vfx_kind", "unknown"))
	var pool: Array = vfx_pools.get(kind, [])
	if pool.size() < MAX_POOL_PER_KIND:
		pool.append(root)
		vfx_pools[kind] = pool
	else:
		root.queue_free()


func _update_transient_fx(delta: float) -> void:
	var index := vfx_active.size() - 1
	while index >= 0:
		var effect: Dictionary = vfx_active[index]
		var root := effect["root"] as Node3D
		effect["age"] = float(effect["age"]) + delta
		if not is_instance_valid(root):
			vfx_active.remove_at(index)
			index -= 1
			continue
		var t := clampf(float(effect["age"]) / maxf(0.01, float(effect["duration"])), 0.0, 1.0)
		var kind := str(root.get_meta("vfx_kind", ""))
		var config: Dictionary = root.get_meta("config", {})
		if kind.begins_with("trace:"):
			root.scale = Vector3.ONE * maxf(0.01, 1.0 - t)
		elif kind.begins_with("muzzle:"):
			var envelope := lerpf(0.2, 1.5, t / 0.3) if t < 0.3 else lerpf(1.5, 0.01, (t - 0.3) / 0.7)
			root.scale = Vector3.ONE * envelope * float(config.get("scale_value", 1.0))
		elif kind.begins_with("accent:"):
			var envelope := lerpf(0.3, 1.3, t / 0.35) if t < 0.35 else lerpf(1.3, 0.01, (t - 0.35) / 0.65)
			root.scale = Vector3.ONE * envelope
			if kind == "accent:shield":
				root.scale = Vector3(1.0 + t * 1.8, 1.0, 1.0 + t * 1.8)
		elif kind.begins_with("chain:"):
			for child_index in root.get_child_count():
				var child := root.get_child(child_index) as Node3D
				var delay := float(child.get_meta("fx_order", 0.0)) * 0.035
				var local_t := clampf((t - delay) / maxf(0.01, 1.0 - delay), 0.0, 1.0)
				child.scale = Vector3.ONE * maxf(0.01, 1.0 - local_t)
		elif kind.begins_with("hit:"):
			for child in root.get_children():
				if not child is Node3D:
					continue
				var node := child as Node3D
				var rest: Transform3D = node.get_meta("rest_transform", Transform3D.IDENTITY)
				if bool(node.get_meta("fx_ring", false)):
					node.scale = rest.basis.get_scale() * Vector3(1.0 + t * 2.2, 1.0, 1.0 + t * 2.2)
				elif bool(node.get_meta("fx_flash", false)):
					node.scale = rest.basis.get_scale() * maxf(0.01, 1.0 - t)
				else:
					var velocity: Vector3 = node.get_meta("velocity", Vector3.ZERO)
					node.position = rest.origin + (velocity * t if not PuffAccessibility.reduced_motion else Vector3.ZERO)
					node.scale = rest.basis.get_scale() * maxf(0.01, 1.0 - t)
		elif kind == "label:shield":
			var world_label := root.get_child(0) as PuffWorldLabel
			world_label.position.y = t * 0.55
			world_label.opacity = 1.0 - t
		if t >= 1.0:
			_release_transient(index)
		index -= 1


func _build_transient(root: Node3D, kind: String, config: Dictionary) -> void:
	var family := kind.get_slice(":", 0)
	var style := kind.get_slice(":", 1)
	if family == "trace":
		PuffMeshKit.box_between(root, Vector3.ZERO, Vector3(0, 0, float(config.get("length", 1.0))), float(config.get("width", 0.03)), GOLD, 2.8, "Tracer")
	elif family == "chain":
		var length := float(config.get("length", 1.0))
		PuffMeshKit.box_between(root, Vector3.ZERO, Vector3(length, 0, 0), 0.045, GOLD, 3.0, "ContinuousBeam")
		for i in 7:
			var x0 := length * float(i) / 7.0
			var x1 := length * float(i + 1) / 7.0
			var z0 := 0.0 if i % 2 == 0 else 0.09 * (1.0 if i % 3 == 0 else -1.0)
			var z1 := -z0
			var arc := PuffMeshKit.box_between(root, Vector3(x0, 0.03 * (i % 2), z0), Vector3(x1, -0.02 * (i % 2), z1), 0.022, GOLD, 2.8, "Arc")
			arc.set_meta("fx_order", float(i) / 7.0)
		for branch_i in 3:
			var start := Vector3(length * (0.22 + float(branch_i) * 0.25), 0.0, 0.0)
			var end := start + Vector3(length * 0.16, 0.08 * (branch_i % 2), 0.28 * (1.0 if branch_i % 2 == 0 else -1.0))
			var branch := PuffMeshKit.box_between(root, start, end, 0.018, GOLD, 2.6, "BranchArc")
			branch.set_meta("fx_order", 0.2 + float(branch_i) * 0.2)
	elif family == "accent":
		_build_accent(root, style)
	elif family == "muzzle":
		_build_muzzle(root, style)
	elif family == "hit":
		_build_hit(root, style)
	elif family == "label":
		var world_label := PuffWorldLabel.new()
		world_label.name = "WorldLabel"
		world_label.setup("被挡下", Vector3.ZERO, ui_font, MINT, 40, 0.005, sim.geometry.blockers if sim != null else [])
		root.add_child(world_label)
	_tag_transient_children(root)


func _build_accent(root: Node3D, style: String) -> void:
	match style:
		"drop":
			var drop := PuffMeshKit.sphere(root, Vector3.ZERO, 0.07, GOLD, 7, 4, 1.8, "DewDrop")
			drop.scale = Vector3(0.7, 1.5, 0.7)
		"cross":
			PuffMeshKit.box(root, Vector3.ZERO, Vector3(0.3, 0.022, 0.022), GOLD, Vector3.ZERO, 2.0, "NeedleCrossA")
			PuffMeshKit.box(root, Vector3.ZERO, Vector3(0.022, 0.022, 0.3), GOLD, Vector3.ZERO, 2.0, "NeedleCrossB")
		"feather":
			var leaf := PuffMeshKit.ico(root, Vector3.ZERO, 0.12, GOLD, 2.0, "Feather")
			leaf.scale = Vector3(1.8, 0.28, 0.65)
		"ring", "lance":
			PuffMeshKit.cylinder(root, Vector3.ZERO, 0.16 if style == "ring" else 0.24, 0.02, GOLD, 16, Vector3.ZERO, 1.4, "LanceRing")
		"dot", "pod":
			PuffMeshKit.ico(root, Vector3.ZERO, 0.06, GOLD, 1.8, "PodDot")
		"spark":
			var spark := PuffMeshKit.ico(root, Vector3.ZERO, 0.055, GOLD, 1.6, "FanSpark")
			spark.scale = Vector3(1.8, 0.3, 0.45)
		"shield":
			PuffMeshKit.cylinder(root, Vector3.ZERO, 0.28, 0.02, GOLD, 16, Vector3.ZERO, 0.8, "ShieldHit")
		_:
			PuffMeshKit.ico(root, Vector3.ZERO, 0.07, GOLD, 1.8, "Accent")


func _build_muzzle(root: Node3D, style: String) -> void:
	match style:
		"dew":
			PuffMeshKit.ico(root, Vector3(0.12, 0, 0), 0.09, GOLD, 2.8, "DewFlash")
			PuffMeshKit.cone(root, Vector3(0.22, 0, 0), 0.06, 0.22, GOLD, 6, Vector3(0, 0, -90), 2.2, "DewTip")
		"needle":
			PuffMeshKit.box(root, Vector3(0.16, 0, 0), Vector3(0.36, 0.035, 0.035), GOLD, Vector3.ZERO, 3.0, "NeedleFlash")
			PuffMeshKit.box(root, Vector3(0.12, 0, 0), Vector3(0.03, 0.22, 0.03), GOLD, Vector3.ZERO, 2.4, "NeedleCross")
		"feather":
			for i in 2:
				var leaf := PuffMeshKit.ico(root, Vector3(0.16, 0.04 if i == 0 else -0.04, 0), 0.12, GOLD, 2.4, "Feather")
				leaf.scale = Vector3(1.8, 0.28, 0.65)
				leaf.rotation.z = 0.35 if i == 0 else -0.35
		"fan":
			PuffMeshKit.cone(root, Vector3(0.18, 0, 0), 0.18, 0.38, GOLD, 7, Vector3(0, 0, -90), 2.6, "FanFlash")
			PuffMeshKit.cylinder(root, Vector3(0.05, 0, 0), 0.2, 0.03, GOLD, 12, Vector3(0, 0, 90), 1.8, "FanRing")
		"lance":
			PuffMeshKit.box(root, Vector3(0.24, 0, 0), Vector3(0.52, 0.045, 0.045), GOLD, Vector3.ZERO, 3.2, "LanceFlash")
			PuffMeshKit.cylinder(root, Vector3(0.46, 0, 0), 0.12, 0.025, GOLD, 12, Vector3(0, 0, 90), 2.2, "LanceRing")
		"pod":
			for i in 3:
				PuffMeshKit.ico(root, Vector3(0.1 + i * 0.1, 0, 0), 0.09 - i * 0.015, GOLD, 2.4 - i * 0.2, "BeltRound")
		"whale":
			PuffMeshKit.cylinder(root, Vector3(0.1, 0, 0), 0.22, 0.08, GOLD, 12, Vector3(0, 0, 90), 2.4, "WhaleRing")
			PuffMeshKit.ico(root, Vector3(0.18, 0, 0), 0.13, GOLD, 2.8, "WhaleFlash")
		"rail":
			for i in 3:
				PuffMeshKit.box(root, Vector3(0.1 + i * 0.12, (i - 1) * 0.06, 0), Vector3(0.16, 0.025, 0.025), GOLD, Vector3(0, 0, (i - 1) * 22), 3.0, "RailArc")
		_:
			PuffMeshKit.ico(root, Vector3(0.12, 0, 0), 0.1, GOLD, 2.8, "MuzzleFlash")


func _build_hit(root: Node3D, style: String) -> void:
	var counts := {"dew": 4, "needle": 3, "feather": 7, "fan": 10, "lance": 5, "pod": 6, "rail": 8, "whale": 6}
	var count := int(counts.get(style, 6))
	var forward := Vector3(cos(float(root.get_meta("angle", 0.0))), 0.0, sin(float(root.get_meta("angle", 0.0))))
	for i in count:
		var angle := TAU * float(i) / float(count)
		var radial := Vector3(cos(angle), sin(angle) * 0.65, sin(angle))
		var shard: MeshInstance3D
		match style:
			"dew":
				shard = PuffMeshKit.sphere(root, Vector3.ZERO, 0.055, GOLD, 7, 4, 1.0, "DewDrop")
				shard.scale = Vector3(0.7, 1.5, 0.7)
			"needle":
				shard = PuffMeshKit.box(root, Vector3.ZERO, Vector3(0.32, 0.025, 0.025), GOLD, Vector3.ZERO, 1.6, "NeedleStitch")
				shard.rotation.y = -angle
			"feather":
				shard = PuffMeshKit.ico(root, Vector3.ZERO, 0.08, GOLD, 1.0, "FeatherLeaf")
				shard.scale = Vector3(1.8, 0.25, 0.55)
				shard.rotation.y = -angle
			"fan":
				shard = PuffMeshKit.box(root, Vector3.ZERO, Vector3(0.08, 0.045, 0.18), GOLD, Vector3.ZERO, 0.8, "FanShard")
				shard.rotation.y = -angle
			"lance":
				shard = PuffMeshKit.cone(root, Vector3.ZERO, 0.045, 0.3, GOLD, 5, Vector3(0, 0, -90), 1.4, "LanceShard")
			"pod":
				shard = PuffMeshKit.ico(root, Vector3.ZERO, 0.06, GOLD, 1.2, "BeltFragment")
			"whale":
				shard = PuffMeshKit.sphere(root, Vector3.ZERO, 0.07, GOLD, 8, 4, 0.8, "WhaleBubble")
			_:
				shard = PuffMeshKit.ico(root, Vector3.ZERO, 0.05, GOLD, 1.4, "ArcSpark")
		var velocity := radial * (0.55 + float(i % 3) * 0.18)
		if style in ["needle", "feather", "lance"]:
			velocity = forward * 1.1 + radial * 0.28
		elif style == "pod":
			velocity = forward * (0.5 + float(i) * 0.08) + Vector3(0, 0.08 * (i % 2), 0.12 * (i % 3 - 1))
		shard.set_meta("velocity", velocity)
	if style != "needle":
		var ring := PuffMeshKit.cylinder(root, Vector3.ZERO, 0.22 if style != "whale" else 0.34, 0.02, GOLD, 16, Vector3.ZERO, 1.4, "HitRing")
		ring.set_meta("fx_ring", true)
	if style == "rail":
		var flash := PuffMeshKit.box_between(root, Vector3(-0.65, 0, 0), Vector3(0.65, 0, 0), 0.06, GOLD, 3.0, "PierceFlash")
		flash.set_meta("fx_flash", true)
		for i in 3:
			var arc := PuffMeshKit.ico(root, Vector3((float(i) - 1.0) * 0.22, 0.12 * (i % 2), 0), 0.055, GOLD, 2.4, "HitArc")
			arc.scale = Vector3(1.8, 0.45, 0.45)
	root.set_meta("hit_signature", style)


func _tag_transient_children(root: Node3D) -> void:
	for child in root.get_children():
		if child is Node3D:
			var node := child as Node3D
			node.set_meta("rest_transform", node.transform)
			node.set_meta("fx_order", float(node.get_meta("fx_order", 0.0)))
			if node is MeshInstance3D:
				var mat := (node as MeshInstance3D).material_override as StandardMaterial3D
				if mat != null:
					node.set_meta("fx_emission", mat.emission_energy_multiplier if mat.emission_enabled else 0.0)


func _paint_transient(root: Node3D, hex: String) -> void:
	var color := GOLD if bool(root.get_meta("core", false)) else hex
	for child in root.get_children():
		if child is MeshInstance3D:
			var mesh := child as MeshInstance3D
			mesh.material_override = PuffMeshKit.material(color, float(mesh.get_meta("fx_emission", 0.0)))


func vfx_active_count() -> int:
	return vfx_active.size()


func vfx_node_count() -> int:
	var count := 0
	if fx_root != null:
		count = fx_root.get_child_count()
	for pool in vfx_pools.values():
		count += (pool as Array).size()
	return count


func _show_rail_charge() -> void:
	if fx_root == null or player_rig == null:
		return
	if rail_charge_root == null:
		rail_charge_root = Node3D.new()
		rail_charge_root.name = "RailCharge"
		fx_root.add_child(rail_charge_root)
		for i in 4:
			var arc := PuffMeshKit.box_between(rail_charge_root, Vector3(i * 0.07, -0.08, 0), Vector3(i * 0.07 + 0.12, 0.08 * (1.0 if i % 2 == 0 else -1.0), 0), 0.022, MINT, 2.4, "ChargeArc")
			arc.set_meta("phase", float(i))
	rail_charge_root.visible = true
	rail_charge_root.set_meta("age", 0.0)
	rail_charge_root.set_meta("release_age", -1.0)


func _update_rail_charge(delta: float) -> void:
	if rail_charge_root == null or not is_instance_valid(rail_charge_root) or not rail_charge_root.visible:
		return
	rail_charge_root.set_meta("age", float(rail_charge_root.get_meta("age", 0.0)) + delta)
	var release_age := float(rail_charge_root.get_meta("release_age", -1.0))
	if release_age >= 0.0:
		rail_charge_root.set_meta("release_age", release_age + delta)
		if release_age > 0.12:
			rail_charge_root.visible = false
			return
	if player_rig == null or sim == null:
		rail_charge_root.visible = false
		return
	rail_charge_root.position = player_rig.get_muzzle_global()
	rail_charge_root.rotation.y = -player_rig.visual_root.rotation.y
	var charge := sim.charge_ratio()
	var pulse := sin(float(rail_charge_root.get_meta("age", 0.0)) * 18.0) if not PuffAccessibility.reduced_motion else 0.0
	rail_charge_root.scale = Vector3.ONE * (0.7 + charge * 0.5 + pulse * 0.04)
	for child in rail_charge_root.get_children():
		child.rotation.x = pulse * 0.2 * float(child.get_meta("phase", 0.0))


func spawn_tracer(from: Vector2, to: Vector2, hex: String, thickness: float = 0.03) -> MeshInstance3D:
	if fx_root == null or from.distance_to(to) < 0.01:
		return null
	var delta := to - from
	var root := _activate_transient("trace:line", Vector3(from.x, 0.62, from.y), 0.16, {"hex": hex, "length": delta.length(), "width": thickness, "angle": atan2(delta.y, delta.x)})
	if root == null:
		return null
	return root.get_child(0) as MeshInstance3D


func _spawn_weapon_trace(from: Vector2, to: Vector2, hex: String, style: String, width: float) -> void:
	if style == "rail":
		_spawn_chain_trace(from, to, hex)
		return
	spawn_tracer(from, to, hex, width)
	var delta := to - from
	var dir := delta.normalized()
	var angle := atan2(dir.y, dir.x)
	match style:
		"dew":
			_activate_transient("accent:drop", Vector3(to.x, 0.64, to.y), 0.2, {"hex": hex, "angle": angle})
		"needle":
			_activate_transient("accent:cross", Vector3(to.x, 0.64, to.y), 0.18, {"hex": hex, "angle": angle})
		"feather":
			var side := Vector2(-dir.y, dir.x)
			for side_sign in [-1.0, 1.0]:
				_activate_transient("accent:feather", Vector3(to.x - dir.x * 0.55 + side.x * 0.14 * side_sign, 0.65, to.y - dir.y * 0.55 + side.y * 0.14 * side_sign), 0.22, {"hex": hex, "angle": angle + side_sign * 0.32})
		"lance":
			_activate_transient("accent:ring", Vector3(to.x, 0.64, to.y), 0.24, {"hex": hex})
		"pod":
			# 弹链弹药在中段留下成串圆头，而不是一颗散粒。
			for i in 3:
				var point := from.lerp(to, 0.42 + float(i) * 0.08)
				_activate_transient("accent:dot", Vector3(point.x, 0.64, point.y), 0.2, {"hex": hex})
		"fan":
			for i in 3:
				var spread := (float(i) - 1.0) * 0.22
				_activate_transient("accent:spark", Vector3(to.x, 0.64, to.y), 0.18, {"hex": hex, "angle": angle + spread})
		"whale":
			# 飞行主体与连续抛物线由 projectile pool 负责。
			pass


func _spawn_tracer_accent(pos: Vector2, hex: String, kind: String) -> void:
	_activate_transient("accent:" + kind, Vector3(pos.x, 0.64, pos.y), 0.2, {"hex": hex})


func _spawn_chain_trace(from: Vector2, to: Vector2, hex: String) -> void:
	if fx_root == null:
		return
	var delta := to - from
	# 主梁始终连续，分叉只在峰值附近出现；整条电弧作为单个池节点回收。
	_activate_transient("chain:rail", Vector3(from.x, 0.66, from.y), 0.24, {"hex": hex, "length": delta.length(), "angle": atan2(delta.y, delta.x)})


func _spawn_player_muzzle(hex: String, weapon_id: String = "", scale_value: float = 1.0) -> void:
	if player_rig == null or fx_root == null:
		return
	var data: Dictionary = PuffData.weapons().get(weapon_id, {})
	var style := str(data.get("vfx", "line"))
	_activate_transient("muzzle:" + style, player_rig.get_muzzle_global(), 0.16, {"hex": hex, "angle": -player_rig.visual_root.rotation.y, "scale_value": scale_value})


func _spawn_hit_burst(pos: Vector2, hex: String, shielded: bool, core: bool, weapon_id: String = "", direction: Vector2 = Vector2.ZERO) -> void:
	if fx_root == null:
		return
	var data: Dictionary = PuffData.weapons().get(weapon_id, {})
	var style := str(data.get("vfx", "line"))
	var angle := atan2(direction.y, direction.x) if direction.length_squared() > 0.001 else 0.0
	_activate_transient("hit:" + style, Vector3(pos.x, 0.55, pos.y), 0.36, {"hex": hex, "style": style, "angle": angle, "core": core})
	if shielded:
		_activate_transient("accent:shield", Vector3(pos.x, 0.57, pos.y), 0.24, {"hex": MINT})
		var root := _activate_transient("label:shield", Vector3(pos.x, 0.6, pos.y), 0.45, {"hex": MINT})
		if root != null and root.get_child_count() > 0:
			(root.get_child(0) as PuffWorldLabel).opacity = 1.0


func _spawn_enemy_fragments(pos: Vector2, hex: String, accent: String) -> void:
	if fx_root == null:
		return
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.5, pos.y)
	fx_root.add_child(root)
	var colors := [hex, accent, CREAM, "#3A3E52", "#9EE7D6"]
	for i in 9:
		var angle := TAU * float(i) / 9.0 + vfx_rng.randf_range(-0.25, 0.25)
		var speed := vfx_rng.randf_range(0.8, 2.2)
		var shard := PuffMeshKit.box(root, Vector3.ZERO, Vector3(vfx_rng.randf_range(0.08, 0.2), vfx_rng.randf_range(0.08, 0.2), vfx_rng.randf_range(0.06, 0.15)), colors[i % colors.size()], Vector3(vfx_rng.randf_range(-40, 40), vfx_rng.randf_range(-40, 40), vfx_rng.randf_range(-60, 60)), 0.0, "Part")
		var target := Vector3(cos(angle) * speed, sin(angle) * speed - 0.4, vfx_rng.randf_range(-0.5, 0.7))
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(shard, "position", target, vfx_rng.randf_range(0.35, 0.6))
		tween.tween_property(shard, "rotation", shard.rotation + Vector3(vfx_rng.randf_range(-4.0, 4.0), vfx_rng.randf_range(-4.0, 4.0), vfx_rng.randf_range(-4.0, 4.0)), 0.6)
		tween.tween_property(shard, "scale", Vector3(0.01, 0.01, 0.01), 0.6).set_delay(0.25)
	var puff := PuffMeshKit.sphere(root, Vector3.ZERO, 0.35, hex, 8, 4, 0.8, "Puff")
	puff.material_override = PuffMeshKit.material(hex, 0.8, true)
	var tween2 := create_tween()
	tween2.tween_property(puff, "scale", Vector3(3.5, 3.5, 3.5), 0.3)
	tween2.parallel().tween_property(puff, "position:y", 0.5, 0.3)
	tween2.tween_callback(root.queue_free)


func _spawn_explosion(pos: Vector2, radius: float, hex: String, weapon_id: String = "launcher") -> void:
	if fx_root == null:
		return
	var root := Node3D.new()
	root.name = "Explosion"
	root.position = Vector3(pos.x, 0.55, pos.y)
	fx_root.add_child(root)
	var whale := weapon_id == "launcher"
	var ring := PuffMeshKit.cylinder(root, Vector3.ZERO, 0.3 if not whale else 0.42, 0.035, hex, 14, Vector3.ZERO, 2.0, "ShockRing")
	var tween := create_tween()
	tween.tween_property(ring, "scale", Vector3(radius * 2.2, radius * 2.2, 1.0), 0.28)
	for i in 12:
		var angle := TAU * float(i) / 12.0
		var shard: MeshInstance3D
		if whale:
			shard = PuffMeshKit.sphere(root, Vector3.ZERO, vfx_rng.randf_range(0.05, 0.11), hex if i % 2 == 0 else CREAM, 8, 4, 1.0, "WhaleBubble")
		else:
			shard = PuffMeshKit.ico(root, Vector3.ZERO, vfx_rng.randf_range(0.04, 0.11), hex, 1.0, "Spark")
		var target := Vector3(cos(angle) * vfx_rng.randf_range(0.7, 1.8), sin(angle) * vfx_rng.randf_range(0.7, 1.8), 0.0)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(shard, "position", target, 0.32)
		tw.tween_property(shard, "scale", Vector3(0.01, 0.01, 0.01), 0.32)
	if whale:
		var whale_body := PuffMeshKit.ico(root, Vector3.ZERO, 0.32, hex, 2.0, "WhaleImpact")
		whale_body.scale = Vector3(1.5, 0.8, 0.65)
		PuffMeshKit.cone(root, Vector3(-0.46, 0, 0), 0.18, 0.3, hex, 6, Vector3(0, 0, 90), 1.2, "WhaleTail")
	var flash := PuffMeshKit.ico(root, Vector3.ZERO, 0.45, CREAM, 3.0, "ExplosionFlash")
	var t2 := create_tween()
	t2.tween_property(flash, "scale", Vector3(3.0, 3.0, 3.0), 0.08)
	t2.tween_property(flash, "scale", Vector3(0.01, 0.01, 0.01), 0.2)
	# 所有闪光都随同一个根回收，避免第一个粒子先释放根、其余 Tween 失去目标。
	var cleanup := create_tween()
	cleanup.tween_interval(0.42)
	cleanup.tween_callback(root.queue_free)


func _spawn_pickup_sparkle(pos: Vector2, hex: String) -> void:
	if fx_root == null:
		return
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.55, pos.y)
	fx_root.add_child(root)
	for i in 8:
		var angle := TAU * float(i) / 8.0
		var shard := PuffMeshKit.ico(root, Vector3.ZERO, 0.045, hex if i % 2 == 0 else CREAM, 1.6, "Sparkle")
		var target := Vector3(cos(angle) * 0.5, sin(angle) * 0.5 + 0.25, 0)
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(shard, "position", target, 0.35)
		tween.tween_property(shard, "scale", Vector3(0.01, 0.01, 0.01), 0.35)
		if i == 7:
			tween.chain().tween_callback(root.queue_free)


func _spawn_player_hit(pos: Vector2) -> void:
	if fx_root == null:
		return
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.55, pos.y)
	fx_root.add_child(root)
	var ring := PuffMeshKit.cylinder(root, Vector3.ZERO, 0.4, 0.02, CORAL, 14, Vector3.ZERO, 1.8, "HitRing")
	ring.material_override = PuffMeshKit.material(CORAL, 1.3, true)
	var tween := create_tween()
	tween.tween_property(ring, "scale", Vector3(2.6, 2.6, 1.0), 0.32)
	tween.tween_callback(root.queue_free)


func _spawn_bubble(pos: Vector2) -> void:
	if fx_root == null:
		return
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.55, pos.y)
	fx_root.add_child(root)
	var bubble := PuffMeshKit.sphere(root, Vector3.ZERO, 0.3, MINT, 12, 6, 0.0, "Bubble")
	bubble.material_override = PuffMeshKit.material(MINT, 0.4, true)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(bubble, "scale", Vector3(2.3, 2.3, 2.3), 0.25)
	tween.tween_property(bubble, "position:y", 0.25, 0.7)
	tween.tween_property(bubble, "scale", Vector3(0.01, 0.01, 0.01), 0.45).set_delay(0.3)
	tween.chain().tween_callback(root.queue_free)


func _spawn_drop_poof(pos: Vector2) -> void:
	if fx_root == null:
		return
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.5, pos.y)
	fx_root.add_child(root)
	for i in 5:
		var angle := TAU * float(i) / 5.0
		var puff := PuffMeshKit.ico(root, Vector3.ZERO, 0.09, "#E7C9A5" if i % 2 == 0 else "#F7B2D9", 0.0, "DropPuff")
		puff.material_override = PuffMeshKit.material("#E7C9A5" if i % 2 == 0 else "#F7B2D9", 0.0, true)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(puff, "position", Vector3(cos(angle) * 0.6, 0.25 + randf_range(0.0, 0.25), sin(angle) * 0.6), 0.32)
		tw.tween_property(puff, "scale", Vector3(0.01, 0.01, 0.01), 0.34)
	var cleanup := create_tween()
	cleanup.tween_interval(0.55)
	cleanup.tween_callback(root.queue_free)


func _spawn_magnet_pull(origin: Vector2, target_id: String) -> void:
	if fx_root == null:
		return
	var target := origin + Vector2(0.0, 0.6)
	for entry in sim.loot:
		if str(entry.get("id", "")) == target_id:
			target = Vector2(float(entry["x"]), float(entry["y"]))
			break
	var line := PuffMeshKit.box_between(fx_root, Vector3(target.x, 0.5, target.y), Vector3(origin.x, 0.5, origin.y), 0.055, MINT, 2.2, "MagnetLine")
	if line == null:
		return
	var tw := create_tween().set_parallel(true)
	tw.tween_property(line, "scale", Vector3(0.02, 0.02, 0.02), 0.26)
	tw.chain().tween_callback(line.queue_free)
	var spark := PuffMeshKit.ico(fx_root, Vector3(target.x, 0.55, target.y), 0.12, MINT, 1.8, "MagnetSpark")
	var st := create_tween().set_parallel(true)
	st.tween_property(spark, "position", Vector3(origin.x, 0.55, origin.y), 0.3)
	st.tween_property(spark, "scale", Vector3(0.01, 0.01, 0.01), 0.3)
	st.chain().tween_callback(spark.queue_free)


func _spawn_sonic(pos: Vector2) -> void:
	if fx_root == null:
		return
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.55, pos.y)
	fx_root.add_child(root)
	for i in 3:
		var ring := PuffMeshKit.cylinder(root, Vector3(0, 0, 0.02 * i), 0.25 + i * 0.18, 0.02, MINT if i % 2 == 0 else GOLD, 16, Vector3.ZERO, 0.7, "Wave")
		ring.material_override = PuffMeshKit.material(MINT if i % 2 == 0 else GOLD, 0.5, true)
		var tw := create_tween()
		tw.tween_property(ring, "scale", Vector3(3.2, 3.2, 1.0), 0.3).set_delay(0.05 * i)
		tw.parallel().tween_property(ring, "position:y", 0.4, 0.3)
		tw.tween_callback(ring.queue_free)
	var tw2 := create_tween()
	tw2.tween_interval(0.5)
	tw2.tween_callback(root.queue_free)


func _spawn_ammo_pickup(pos: Vector2) -> void:
	if fx_root == null:
		return
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.55, pos.y)
	fx_root.add_child(root)
	for i in 4:
		var piece := PuffMeshKit.box(root, Vector3.ZERO, Vector3(0.05, 0.18, 0.05), GOLD, Vector3.ZERO, 0.8, "Ammo")
		var tw := create_tween()
		tw.tween_property(piece, "position", Vector3((i - 1.5) * 0.18, 0.42, 0), 0.25)
		tw.tween_property(piece, "scale", Vector3(0.01, 0.01, 0.01), 0.2)
	var tw2 := create_tween()
	tw2.tween_interval(0.5)
	tw2.tween_callback(root.queue_free)


func _spawn_repair_burst(pos: Vector2) -> void:
	if fx_root == null:
		return
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.55, pos.y)
	fx_root.add_child(root)
	for i in 3:
		var cross := Node3D.new()
		cross.position = Vector3((i - 1) * 0.22, 0, 0)
		root.add_child(cross)
		PuffMeshKit.box(cross, Vector3.ZERO, Vector3(0.15, 0.045, 0.02), MINT, Vector3.ZERO, 1.5, "RepairA")
		PuffMeshKit.box(cross, Vector3.ZERO, Vector3(0.045, 0.15, 0.02), MINT, Vector3.ZERO, 1.5, "RepairB")
		var tw := create_tween()
		tw.tween_property(cross, "position:y", 0.8, 0.6)
		tw.parallel().tween_property(cross, "scale", Vector3(0.01, 0.01, 0.01), 0.5).set_delay(0.15)
	var tw2 := create_tween()
	tw2.tween_interval(0.8)
	tw2.tween_callback(root.queue_free)


func _disable_shadows(root: Node) -> void:
	var meshes := root.find_children("*", "MeshInstance3D", true, false)
	for mesh in meshes:
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _disable_shadows_for_under(_body_color: String, group: Node3D) -> void:
	# 平台下方的石块不参与实时阴影，避免视觉脏。
	var meshes := group.find_children("UnderRock*", "MeshInstance3D", true, false)
	for mesh in meshes:
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_midground_landmarks(home: bool) -> void:
	if home:
		PuffLandmarks.add_greenhouse(bg_root, Vector3(11.0, 0.0, -7.2), 1.15, _home_zone(), ui_font)
		PuffLandmarks.add_crane(bg_root, Vector3(-2.5, 0.0, -10.0), 0.9)
		PuffLandmarks.add_water_tower(bg_root, Vector3(21.0, 0.0, -9.0), 0.8)
		PuffLandmarks.add_sun(bg_root, Vector3(18.0, 5.9, -46.0), 2.1)
		for x in [-4.0, 0.2, 19.0, 22.0]:
			PuffLandmarks.add_foreground_cluster(bg_root, Vector3(x, -0.15, 2.8))
		return
	var length := float(sim.level_data.get("length", 240.0))
	var placements := [
		{"x": 10.5, "type": "crane", "scale": 0.78, "z": -9.5},
		{"x": 12.5, "type": "sky", "scale": 1.0, "z": -25.0},
		{"x": -4.0, "type": "clouds", "scale": 1.5, "z": -28.0, "y": 2.7},
		{"x": 32.0, "type": "clouds", "scale": 1.35, "z": -30.0, "y": 4.9},
		{"x": 58.0, "type": "greenhouse", "scale": 1.0, "z": -7.0},
		{"x": 72.0, "type": "clouds", "scale": 1.25, "z": -27.0, "y": 2.4},
		{"x": 104.0, "type": "water", "scale": 0.78, "z": -8.5},
		{"x": 139.0, "type": "sky", "scale": 1.02, "z": -22.0},
		{"x": 146.0, "type": "greenhouse", "scale": 0.86, "z": -6.5},
		{"x": 160.0, "type": "clouds", "scale": 1.1, "z": -25.0, "y": 3.1},
		{"x": 188.0, "type": "crane", "scale": 0.92, "z": -10.0},
		{"x": 204.0, "type": "balloon", "scale": 0.92, "z": -16.0, "y": 5.4},
		{"x": 224.0, "type": "greenhouse", "scale": 0.9, "z": -7.5},
		{"x": 236.0, "type": "clouds", "scale": 1.2, "z": -24.0, "y": 2.0}
	]
	for entry in placements:
		var px := float(entry["x"])
		if px > length + 5.0:
			continue
		var pos := Vector3(px, float(entry.get("y", 0.0)), float(entry["z"]))
		match str(entry["type"]):
			"crane":
				PuffLandmarks.add_crane(bg_root, pos, float(entry["scale"]))
			"sky":
				PuffLandmarks.add_sky_tower(bg_root, pos, float(entry["scale"]), _zone_at(px))
			"clouds":
				PuffLandmarks.add_cloud_bank(bg_root, pos, float(entry["scale"]))
			"balloon":
				PuffLandmarks.add_sky_balloon(bg_root, pos, float(entry["scale"]), str(_zone_at(px).get("accent", CORAL)))
			"greenhouse":
				PuffLandmarks.add_greenhouse(bg_root, pos, float(entry["scale"]), _zone_at(px), ui_font)
			"water":
				PuffLandmarks.add_water_tower(bg_root, pos, float(entry["scale"]))
	PuffLandmarks.add_sun(bg_root, Vector3(24.0, 6.0, -46.0), 2.35)
	_add_floating_island(Vector3(29.0, 4.3, -24.0), 2.6, _zone_at(29.0), 21)
	_add_floating_island(Vector3(-7.0, 3.3, -27.0), 2.1, _zone_at(0.0), 22)
	_add_floating_island(Vector3(105.0, 5.2, -23.0), 2.2, _zone_at(105.0), 23)
	_add_floating_island(Vector3(197.0, 4.4, -25.0), 2.0, _zone_at(197.0), 24)
	for x in [4.0, 44.0, 88.0, 132.0, 178.0, 222.0]:
		PuffLandmarks.add_foreground_cluster(bg_root, Vector3(x, -0.3, 2.9))



func _build_atmosphere_motes() -> void:
	motes_root = Node3D.new()
	motes_root.name = "AtmosphereMotes"
	entity_root.add_child(motes_root)
	var mote_rng := RandomNumberGenerator.new()
	mote_rng.seed = 4407
	var colors := ["#FFF3D6", "#9EE7D6", "#FFD166", "#F7B2D9"]
	for i in 26:
		var color: String = str(colors[i % colors.size()])
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = PuffMeshKit.color_of(color)
		mat.albedo_color.a = 0.38
		mat.emission_enabled = true
		mat.emission = PuffMeshKit.color_of(color)
		mat.emission_energy_multiplier = 0.8
		var mesh := SphereMesh.new()
		mesh.radius = mote_rng.randf_range(0.025, 0.07)
		mesh.height = mesh.radius * 2.0
		mesh.radial_segments = 5
		mesh.rings = 3
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position = Vector3(mote_rng.randf_range(-8.0, 8.0), mote_rng.randf_range(-1.0, 6.0), mote_rng.randf_range(0.8, 3.2))
		motes_root.add_child(node)
		motes.append({
			"node": node,
			"base_x": node.position.x,
			"speed": mote_rng.randf_range(0.12, 0.34),
			"drift": mote_rng.randf_range(0.08, 0.35),
			"phase": mote_rng.randf_range(0.0, TAU),
			"scale": node.scale
		})


func _update_motes(delta: float) -> void:
	if motes_root == null or PuffAccessibility.reduced_motion:
		return
	motes_root.position.x = cam_x
	for mote in motes:
		var node: MeshInstance3D = mote["node"]
		node.position.y += float(mote["speed"]) * delta
		node.position.x = float(mote["base_x"]) + sin(world_time * float(mote["drift"]) + float(mote["phase"])) * 0.5
		if node.position.y > 6.8:
			node.position.y = -1.2
			node.position.x = float(mote["base_x"]) * -0.72
		var pulse := 1.0 + sin(world_time * 1.4 + float(mote["phase"])) * 0.12
		node.scale = (mote["scale"] as Vector3) * pulse


func _build_stair_visual(stair: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "Stair_%s" % str(stair.get("id", ""))
	level_root.add_child(root)
	var zone := _zone_at((float(stair.get("x0", 0.0)) + float(stair.get("x1", 0.0))) * 0.5)
	var kind := str(stair.get("kind", "wood"))
	var top_color := "#C69A70"
	var body_color := "#7B5845"
	if kind == "metal":
		top_color = "#A7C4CE"
		body_color = "#57717C"
	elif kind == "soil":
		top_color = "#9FC39C"
		body_color = "#6C8C72"
	var accent := str(zone.get("accent", GOLD))
	var steps: Array = stair.get("steps", [])
	var top_y := -INF
	var low_y := INF
	for step in steps:
		var x0 := float(step["x0"])
		var x1 := float(step["x1"])
		var top := float(step["top"])
		var base := float(step["base"])
		var width := x1 - x0
		var mid_x := (x0 + x1) * 0.5
		top_y = maxf(top_y, top)
		low_y = minf(low_y, top)
		PuffMeshKit.box(root, Vector3(mid_x, (base + top) * 0.5, -0.1), Vector3(width + 0.015, maxf(0.1, top - base), 3.4), body_color, Vector3.ZERO, 0.0, "StepBody")
		PuffMeshKit.box(root, Vector3(mid_x, top - 0.075, 0.05), Vector3(width + 0.04, 0.15, 4.0), top_color, Vector3.ZERO, 0.0, "StepTop")
		PuffMeshKit.box(root, Vector3(mid_x, top - 0.02, 2.04), Vector3(width + 0.03, 0.045, 0.08), accent, Vector3.ZERO, 0.4, "StepLight")
	# 后侧扶手，建立上下方向的视觉引导
	var sx0 := float(stair.get("x0", 0.0))
	var sx1 := float(stair.get("x1", 0.0))
	var h0 := float(stair.get("h0", 0.0))
	var h1 := float(stair.get("h1", 0.0))
	var rail_points := 4
	for i in range(rail_points):
		var t := float(i) / float(rail_points - 1)
		var px := lerpf(sx0, sx1, t)
		var py := lerpf(h0, h1, t)
		PuffMeshKit.cylinder(root, Vector3(px, py + 0.45, -1.82), 0.035, 0.8, "#355F57", 5, Vector3.ZERO, 0.0, "StairPost")
	PuffMeshKit.box_between(root, Vector3(sx0, h0 + 0.86, -1.82), Vector3(sx1, h1 + 0.86, -1.82), 0.055, "#355F57", 0.0, "StairRail")
	# 起步方向的发光箭头
	var ascending := h1 > h0
	var arrow_x := sx0 + 0.45 if ascending else sx1 - 0.45
	var arrow_y := minf(h0, h1) + 1.25
	var arrow := PuffMeshKit.label3d(root, "↑" if ascending else "↓", Vector3(arrow_x, arrow_y, 2.1), 64, "#FFE7A8", true, ui_font)
	if arrow != null:
		arrow.no_depth_test = true
	# 每段楼梯的端头灯
	PuffMeshKit.ico(root, Vector3(sx0 + 0.25, h0 + 0.2, 2.08), 0.075, accent, 1.2, "StairLightLow")
	PuffMeshKit.ico(root, Vector3(sx1 - 0.25, h1 + 0.2, 2.08), 0.075, accent, 1.2, "StairLightHigh")
