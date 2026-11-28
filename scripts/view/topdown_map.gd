class_name PuffTopdownMap
extends RefCounted

# 2.5D 斜俯视回收港：地板、墙体、门洞、道具与房间标记。
# 纯表现层；阻挡数据在 PuffLevelGeometry。

const CREAM := "#FFF0CE"
const TEAL := "#2F5F5A"
const GOLD := "#FFC24A"
const MINT := "#7FE3D4"
const CORAL := "#F06B52"
const PIPE := "#7A9AA6"
static var _shadow_mat: StandardMaterial3D
static var blocker_visual_count := 0


static func build(parent: Node3D, level: Dictionary, font: Font) -> Node3D:
	var root := Node3D.new()
	root.name = "TopdownMap"
	root.set_meta("label_walls", level.get("walls", []))
	parent.add_child(root)
	blocker_visual_count = 0
	var width := float(level.get("width", 72.0))
	var height := float(level.get("height", 52.0))
	_build_island_base(root, width, height)
	for zone in level.get("zones", []):
		_build_floor(root, zone)
		_build_floor_language(root, zone)
	for wall in level.get("walls", []):
		_build_wall(root, wall)
	for prop in level.get("props", []):
		if str(prop.get("type", "")) == "gate":
			continue
		_build_prop(root, prop, font)
	PuffMapDressing.build(root, level)
	# 区名交给 HUD；地面只保留低对比色块与贴花，不再漂浮大字。
	_configure_shadows(root)
	return root


static func _build_island_base(root: Node3D, width: float, height: float) -> void:
	var base := PuffMeshKit.box(root, Vector3(width * 0.5, -0.52, height * 0.5), Vector3(width + 5.0, 1.0, height + 5.0), "#466A61", Vector3.ZERO, 0.0, "IslandBase")
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PuffMeshKit.box(root, Vector3(width * 0.5, -0.16, height * 0.5), Vector3(width + 0.8, 0.1, height + 0.8), "#8FB29F", Vector3.ZERO, 0.0, "IslandRim")
	# 岛底露出一圈旧码头石块
	for i in 9:
		var x := 4.0 + i * (width - 8.0) / 8.0
		var rock := PuffMeshKit.ico(root, Vector3(x, -0.9, -1.2), 1.4 + (i % 3) * 0.35, "#6D8176", 0.0, "IslandRock")
		rock.scale = Vector3(1.2, 0.7, 1.0)
	# 外圈云团，只在镜头贴近边界时露一点
	for i in 8:
		var t := float(i) / 7.0
		var x := lerpf(-4.0, width + 4.0, t)
		var puff := PuffMeshKit.ico(root, Vector3(x, -1.4, height + 3.5), 2.4, "#FFE9D2", 0.0, "EdgeCloud")
		puff.scale = Vector3(1.9, 0.4, 1.0)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _build_floor(root: Node3D, zone: Dictionary) -> void:
	var x0 := float(zone.get("x0", 0.0))
	var x1 := float(zone.get("x1", 1.0))
	var y0 := float(zone.get("y0", 0.0))
	var y1 := float(zone.get("y1", 1.0))
	var cx := (x0 + x1) * 0.5
	var cz := (y0 + y1) * 0.5
	var w := x1 - x0
	var d := y1 - y0
	var ground := str(zone.get("ground", "#6F9E7A"))
	var floor_col := PuffMeshKit.color_of(ground)
	var budget: Dictionary = PuffWorldLabel.budget().get("ground", {})
	PuffMeshKit.box(root, Vector3(cx, -0.08, cz), Vector3(w - 0.08, 0.16, d - 0.08), "#" + floor_col.lightened(0.06).to_html(false), Vector3.ZERO, 0.0, "ZoneFloor")
	# 三档随机色块代替高密度直线网格；同材质盒体随后统一合批。
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261128 + int(hash(str(zone.get("id", "")))) % 997
	var patch_count := maxi(6, int(w * d / 18.0))
	var patch_colors := [
		"#" + floor_col.darkened(0.035).to_html(false),
		"#" + floor_col.to_html(false),
		"#" + floor_col.lightened(0.035).to_html(false)
	]
	for i in patch_count:
		var pw := rng.randf_range(1.2, 3.2)
		var pd := rng.randf_range(0.9, 2.4)
		var px := rng.randf_range(x0 + 0.35, maxf(x0 + 0.35, x1 - pw - 0.35))
		var pz := rng.randf_range(y0 + 0.35, maxf(y0 + 0.35, y1 - pd - 0.35))
		PuffMeshKit.box(root, Vector3(px + pw * 0.5, 0.003, pz + pd * 0.5), Vector3(pw, 0.006, pd), patch_colors[i % 3], Vector3(0, rng.randf_range(-4.0, 4.0), 0), 0.0, "FloorColorPatch")
	# 只有 8 m 主缝，宽度与色差都明显降权。
	var step := float(budget.get("main_seam_spacing", 8.0))
	var seam_width := float(budget.get("seam_width", 0.02))
	var seam := "#" + floor_col.darkened(float(budget.get("seam_darken", 0.055))).to_html(false)
	var seam_transforms: Array[Transform3D] = []
	var nx := int(floor(w / step))
	for i in range(1, nx + 1):
		var px := x0 + float(i) * step
		if px < x1 - 0.2:
			seam_transforms.append(Transform3D(Basis.from_scale(Vector3(seam_width, 0.012, d - 0.4)), Vector3(px, 0.006, cz)))
	var nz := int(floor(d / step))
	for i in range(1, nz + 1):
		var pz := y0 + float(i) * step
		if pz < y1 - 0.2:
			seam_transforms.append(Transform3D(Basis.from_scale(Vector3(w - 0.4, 0.012, seam_width)), Vector3(cx, 0.006, pz)))
	var seam_node := PuffMeshKit.multimesh_boxes(root, seam_transforms, seam, 0.0, "FloorMainSeams")
	if seam_node != null:
		seam_node.set_meta("main_seam_spacing", step)
		seam_node.set_meta("seam_width", seam_width)
		seam_node.set_meta("seam_darken", float(budget.get("seam_darken", 0.055)))
	# 低对比污渍贴花，避免地板只剩“缝”这一种结构信号。
	for i in 2:
		var stain := PuffMeshKit.ico(root, Vector3(rng.randf_range(x0 + 1.0, x1 - 1.0), 0.012, rng.randf_range(y0 + 1.0, y1 - 1.0)), 0.55 + i * 0.18, "#554B3E", 0.0, "FloorStainDecal")
		stain.material_override = PuffMeshKit.material("#554B3E", 0.0, true, true)
		stain.scale = Vector3(1.6 + i * 0.4, 0.025, 0.8 + i * 0.25)
		stain.rotation.y = rng.randf_range(0.0, TAU)


static func _build_floor_language(root: Node3D, zone: Dictionary) -> void:
	# 五个分区各自的“地面语言”，避免全图都是一块同色地板。
	var id := str(zone.get("id", ""))
	match id:
		"dock":
			for pos in [Vector3(13.4, 0.03, 16.8), Vector3(7.2, 0.03, 19.2)]:
				var torus := TorusMesh.new()
				torus.inner_radius = 0.34
				torus.outer_radius = 0.5
				torus.rings = 18
				torus.ring_segments = 5
				var coil := MeshInstance3D.new()
				coil.mesh = torus
				coil.material_override = PuffMeshKit.material("#D9B56A", 0.0)
				coil.position = pos
				coil.scale = Vector3(1.0, 0.5, 1.0)
				coil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(coil)
			# 地面油漆：三条暖色引导线，指向中庭门洞。
			for i in 3:
				PuffMeshKit.box(root, Vector3(15.2, 0.016, 11.8 + i * 0.26), Vector3(3.6, 0.012, 0.1), "#F0A15E", Vector3.ZERO, 0.15, "DockPaint")
		"loft":
			PuffMeshKit.cylinder(root, Vector3(9.0, 0.022, 38.6), 2.3, 0.018, "#D9A08C", 24, Vector3.ZERO, 0.0, "LoftPlaymat")
			PuffMeshKit.cylinder(root, Vector3(9.0, 0.026, 38.6), 1.75, 0.012, "#F3D8C3", 24, Vector3.ZERO, 0.0, "LoftPlaymatInner")
			for i in 3:
				PuffMeshKit.box(root, Vector3(13.8 + i * 0.28, 0.08, 40.2), Vector3(0.24, 0.02, 0.32), ["#F7B2D9", "#82C4F4", "#FFD166"][i], Vector3(0, 12 * i, 0), 0.0, "LoftBook")
		"atrium":
			# 玻璃中庭下的圆形马赛克
			PuffMeshKit.cylinder(root, Vector3(30.0, 0.025, 22.0), 3.6, 0.018, "#C9E5D4", 28, Vector3.ZERO, 0.0, "AtriumMosaic")
			PuffMeshKit.cylinder(root, Vector3(30.0, 0.03, 22.0), 2.7, 0.012, "#A6D6C0", 28, Vector3.ZERO, 0.0, "AtriumMosaicInner")
			PuffMeshKit.cylinder(root, Vector3(30.0, 0.034, 22.0), 1.1, 0.01, "#7FC9B8", 20, Vector3.ZERO, 0.2, "AtriumMosaicCore")
		"pipe":
			for i in 3:
				PuffMeshKit.box(root, Vector3(48.0 + i * 1.4, 0.02, 4.2), Vector3(0.7, 0.012, 0.14), "#FFC24A", Vector3(0, -38, 0), 0.3, "PipeHazard")
			var run := PuffMeshKit.cylinder(root, Vector3(58.0, 0.09, 16.4), 0.16, 12.0, "#7A9AA6", 8, Vector3(90, 0, 0), 0.0, "FloorPipe")
			run.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for i in 3:
				PuffMeshKit.cylinder(root, Vector3(53.0 + i * 3.0, 0.12, 16.4), 0.25, 0.2, "#D9B56A", 8, Vector3(90, 0, 0), 0.0, "FloorPipeJoint")
		"tower":
			for i in 3:
				PuffMeshKit.box(root, Vector3(58.0, 0.018, 45.0 + i * 0.35), Vector3(11.0, 0.012, 0.16), "#FFC24A", Vector3.ZERO, 0.35, "TowerWarning")
			# 核心前的传送带线条
			for i in range(1, 5):
				PuffMeshKit.box(root, Vector3(52.0, 0.014, 39.0 - float(i) * 0.7), Vector3(7.0, 0.01, 0.05), "#9AB6A8", Vector3.ZERO, 0.0, "TowerConveyor")
			for i in 4:
				var a := TAU * float(i) / 4.0 + PI * 0.25
				PuffMeshKit.box(root, Vector3(58.0 + cos(a) * 3.0, 0.02, 41.0 + sin(a) * 3.0), Vector3(1.0, 0.012, 0.14), "#F0A15E", Vector3(0, rad_to_deg(a), 0), 0.2, "CoreHazard")


static func _build_wall(root: Node3D, wall: Dictionary) -> void:
	var x0 := float(wall.get("x0", 0.0))
	var x1 := float(wall.get("x1", x0))
	var y0 := float(wall.get("y0", 0.0))
	var y1 := float(wall.get("y1", y0))
	var cx := (x0 + x1) * 0.5
	var cz := (y0 + y1) * 0.5
	var sx := maxf(0.1, x1 - x0)
	var sz := maxf(0.1, y1 - y0)
	var h := float(wall.get("height", 1.7))
	var kind := str(wall.get("kind", "wall"))
	if kind == "blocker":
		_step_blocker(root, wall)
		return
	var trim := CREAM
	var body := "#3D5F5B"
	var transparency := 1.0
	if kind == "glass":
		body = "#7FC9B8"
		transparency = 0.34
	elif kind == "metal":
		body = "#587A83"
		trim = "#C7D6D6"
	elif kind == "pipe":
		_step_pipe(root, wall)
		return
	elif kind == "planter":
		_step_planter(root, wall)
		return
	var box := PuffMeshKit.box(root, Vector3(cx, h * 0.5, cz), Vector3(sx, h, sz), body, Vector3.ZERO, 0.0, "Wall")
	if transparency < 1.0:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(PuffMeshKit.color_of(body), transparency)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.2
		mat.metallic = 0.08
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		box.material_override = mat
	PuffMeshKit.box(root, Vector3(cx, h + 0.06, cz), Vector3(sx + 0.1, 0.12, sz + 0.1), trim, Vector3.ZERO, 0.0, "WallCap")
	# 墙脚、接触阴影、立柱和玻璃框，让房间边界在俯视下清楚可读
	PuffMeshKit.box(root, Vector3(cx, 0.16, cz), Vector3(sx + 0.06, 0.32, sz + 0.06), "#2E4B48" if kind != "glass" else "#3B6B61", Vector3.ZERO, 0.0, "WallSkirt")
	var wall_along_x := sx >= sz
	var wall_length := maxf(sx, sz)
	if wall_length > 1.4:
		if _shadow_mat == null:
			_shadow_mat = StandardMaterial3D.new()
			_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_shadow_mat.albedo_color = Color(0.04, 0.12, 0.11, 0.16)
			_shadow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var sh_pos := Vector3(cx, 0.018, cz) + PuffMeshKit.SHADOW_GROUND_DIR * 0.3
		var sh_size := Vector3(sx + 0.6, 0.012, 0.45) if wall_along_x else Vector3(0.45, 0.012, sz + 0.6)
		var sh := MeshInstance3D.new()
		var sh_mesh := BoxMesh.new()
		sh_mesh.size = sh_size
		sh.mesh = sh_mesh
		sh.material_override = _shadow_mat
		sh.position = sh_pos
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(sh)
	var post_count := maxi(2, int(ceil(wall_length / 4.2)) + 1)
	for i in post_count:
		var t := float(i) / float(post_count - 1)
		var px := lerpf(x0, x1, t) if wall_along_x else cx
		var pz := cz if wall_along_x else lerpf(y0, y1, t)
		PuffMeshKit.box(root, Vector3(px, h * 0.55, pz), Vector3(0.15, h + 0.18, 0.15), "#355F57" if kind == "glass" else "#27423F", Vector3.ZERO, 0.0, "WallPost")
	if kind == "glass":
		var rail_y := h * 0.5
		PuffMeshKit.box(root, Vector3(cx, rail_y, cz), Vector3(sx + 0.04, 0.09, sz + 0.04), "#3B6B61", Vector3.ZERO, 0.0, "GlassRail")
	if kind == "wall" and maxf(sx, sz) > 4.0:
		var along_x := sx > sz
		var count := maxi(2, int((sx if along_x else sz) / 4.0))
		for i in count:
			var t := (float(i) + 0.5) / float(count)
			var px := lerpf(x0, x1, t) if along_x else cx
			var pz := cz if along_x else lerpf(y0, y1, t)
			PuffMeshKit.ico(root, Vector3(px, h + 0.15, pz), 0.07, GOLD, 1.2, "WallLight")


static func _step_blocker(root: Node3D, wall: Dictionary) -> void:
	var x0 := float(wall.get("x0", 0.0)); var x1 := float(wall.get("x1", x0))
	var y0 := float(wall.get("y0", 0.0)); var y1 := float(wall.get("y1", y0))
	var sx := maxf(0.1, x1 - x0)
	var sz := maxf(0.1, y1 - y0)
	var h := maxf(0.2, float(wall.get("height", 1.0)))
	var blocker := Node3D.new()
	blocker.name = "BlockerVisual"
	blocker.position = Vector3((x0 + x1) * 0.5, 0.0, (y0 + y1) * 0.5)
	blocker.set_meta("collision_size", Vector2(sx, sz))
	root.add_child(blocker)
	var body := PuffMeshKit.box(blocker, Vector3(0, h * 0.5, 0), Vector3(sx, h, sz), "#C99A6B", Vector3.ZERO, 0.0, "BlockerBody")
	body.material_override = PuffMeshKit.material("#C99A6B", 0.0, false, false, "painted")
	PuffMeshKit.box(blocker, Vector3(0, h + 0.04, 0), Vector3(sx + 0.04, 0.08, sz + 0.04), "#8A6F5B", Vector3.ZERO, 0.0, "BlockerCap")
	if sx >= sz:
		for side in [-1.0, 1.0]:
			PuffMeshKit.box(blocker, Vector3(side * sx * 0.32, h * 0.55, sz * 0.51), Vector3(sx * 0.18, 0.1, 0.025), GOLD, Vector3(0, 0, 18), 0.2, "BlockerStripe")
	else:
		PuffMeshKit.box(blocker, Vector3(0, h * 0.5, sz * 0.51), Vector3(sx * 0.16, h * 0.72, 0.025), "#6C8B98", Vector3.ZERO, 0.0, "BlockerStrap")
		PuffMeshKit.box(blocker, Vector3(sx * 0.2, h * 0.58, sz * 0.52), Vector3(sx * 0.28, h * 0.22, 0.02), "#E7C9A5", Vector3(0, 0, -8), 0.0, "BlockerPatch")
	blocker_visual_count += 1


static func _step_pipe(root: Node3D, wall: Dictionary) -> void:
	var x0 := float(wall.get("x0", 0.0)); var x1 := float(wall.get("x1", x0))
	var y0 := float(wall.get("y0", 0.0)); var y1 := float(wall.get("y1", y0))
	var cx := (x0 + x1) * 0.5
	var cz := (y0 + y1) * 0.5
	var along_x := (x1 - x0) >= (y1 - y0)
	var length := maxf(x1 - x0, y1 - y0)
	var h := float(wall.get("height", 0.9))
	var rot := Vector3(0, 0, 90) if along_x else Vector3(90, 0, 0)
	PuffMeshKit.cylinder(root, Vector3(cx, h * 0.5, cz), 0.22, length, PIPE, 10, rot, 0.0, "PipeObstacle")
	for end_t in [0.15, 0.85]:
		var px := lerpf(x0, x1, end_t) if along_x else cx
		var pz := cz if along_x else lerpf(y0, y1, end_t)
		PuffMeshKit.cylinder(root, Vector3(px, h * 0.5, pz), 0.3, 0.35, "#4C6B72", 10, rot, 0.0, "PipeJoint")
	PuffMeshKit.ico(root, Vector3(cx, h + 0.12, cz), 0.09, GOLD, 0.9, "PipeLamp")


static func _step_planter(root: Node3D, wall: Dictionary) -> void:
	var x0 := float(wall.get("x0", 0.0)); var x1 := float(wall.get("x1", x0))
	var y0 := float(wall.get("y0", 0.0)); var y1 := float(wall.get("y1", y0))
	var cx := (x0 + x1) * 0.5
	var cz := (y0 + y1) * 0.5
	var sx := maxf(0.2, x1 - x0)
	var sz := maxf(0.2, y1 - y0)
	PuffMeshKit.box(root, Vector3(cx, 0.22, cz), Vector3(sx, 0.44, sz), "#8A6048", Vector3.ZERO, 0.0, "PlanterBed")
	PuffMeshKit.box(root, Vector3(cx, 0.44, cz), Vector3(sx - 0.2, 0.06, sz - 0.2), "#5D4335", Vector3.ZERO, 0.0, "PlanterSoil")
	PuffMeshKit.shadow_blob(root, Vector3(cx, 0.012, cz + sz * 0.55 + 0.2), maxf(0.6, sx * 0.7))
	var along_x := sx > sz
	var count := maxi(2, int((sx if along_x else sz) / 1.8))
	for i in count:
		var t := (float(i) + 0.5) / float(count)
		var px := lerpf(x0, x1, t) if along_x else cx
		var pz := cz if along_x else lerpf(y0, y1, t)
		var leaf := PuffMeshKit.ico(root, Vector3(px, 0.66, pz), 0.26, "#5E9F7F" if i % 2 == 0 else "#88C09A", 0.0, "PlanterLeaf")
		leaf.scale = Vector3(0.8, 1.2, 0.8)


static func _build_prop(root: Node3D, prop: Dictionary, font: Font) -> void:
	var x := float(prop.get("x", 0.0))
	var y := float(prop.get("y", 0.0))
	match str(prop.get("type", "")):
		"crate":
			PuffMeshKit.box(root, Vector3(x, 0.48, y), Vector3(0.9, 0.96, 0.9), "#C99A6B", Vector3(0, 12, 0), 0.0, "Crate")
			PuffMeshKit.box(root, Vector3(x, 0.48, y), Vector3(0.94, 0.08, 0.94), "#8A6F5B", Vector3.ZERO, 0.0, "CrateBand")
			PuffMeshKit.box(root, Vector3(x - 0.18, 0.56, y + 0.46), Vector3(0.26, 0.2, 0.025), "#E7C9A5", Vector3(0, 0, -8), 0.0, "CratePatch")
			PuffMeshKit.box(root, Vector3(x + 0.18, 0.56, y + 0.46), Vector3(0.05, 0.34, 0.03), "#6C8B98", Vector3.ZERO, 0.0, "CrateStrap")
			PuffMeshKit.ico(root, Vector3(x + 0.2, 0.96, y), 0.12, MINT, 0.2, "CrateSticker")
		"planter":
			PuffMeshKit.box(root, Vector3(x, 0.25, y), Vector3(1.15, 0.5, 1.0), "#B87D5C", Vector3.ZERO, 0.0, "Pot")
			PuffMeshKit.box(root, Vector3(x, 0.5, y), Vector3(1.0, 0.06, 0.86), "#6A4C3B", Vector3.ZERO, 0.0, "Soil")
			for i in 3:
				var leaf := PuffMeshKit.ico(root, Vector3(x - 0.3 + i * 0.3, 0.82 + (i % 2) * 0.13, y), 0.25, ["#5E9F8A", "#7FB89A", "#C7E8CA"][i], 0.0, "Leaf")
				leaf.scale = Vector3(0.8, 1.4, 0.8)
		"lantern":
			PuffMeshKit.cylinder(root, Vector3(x, 0.6, y), 0.06, 1.2, "#4C6B62", 6, Vector3.ZERO, 0.0, "Pole")
			PuffMeshKit.ico(root, Vector3(x, 1.3, y), 0.18, GOLD, 2.4, "Lantern")
			PuffMeshKit.cone(root, Vector3(x, 1.48, y), 0.24, 0.14, CORAL, 6, Vector3.ZERO, 0.0, "LampCap")
		"fan":
			PuffMeshKit.cylinder(root, Vector3(x, 0.35, y), 0.2, 0.7, "#3E7E7A", 8, Vector3.ZERO, 0.0, "FanBase")
			var rotor := Node3D.new(); rotor.position = Vector3(x, 0.85, y); root.add_child(rotor)
			for i in 3:
				var blade := PuffMeshKit.box(rotor, Vector3.ZERO, Vector3(0.7, 0.06, 0.16), GOLD, Vector3(0, i * 60, 0), 0.0, "Blade")
				blade.position = Vector3(0, 0, 0)
			PuffMeshKit.cylinder(rotor, Vector3(0, 0.05, 0), 0.1, 0.08, CORAL, 7, Vector3(0, 0, 90), 0.0, "Hub")
		"pipe":
			PuffMeshKit.cylinder(root, Vector3(x, 0.5, y), 0.18, 2.8, PIPE, 8, Vector3(0, 0, 90), 0.0, "Pipe")
			PuffMeshKit.cylinder(root, Vector3(x, 0.5, y), 0.25, 0.2, "#D9B56A", 8, Vector3(0, 0, 90), 0.0, "Joint")
		"menu":
			PuffMeshKit.box(root, Vector3(x, 0.75, y), Vector3(1.3, 1.5, 0.9), "#3E7E7A", Vector3.ZERO, 0.0, "Kiosk")
			PuffMeshKit.box(root, Vector3(x, 1.2, y + 0.46), Vector3(0.95, 0.45, 0.04), "#173C46", Vector3.ZERO, 0.0, "Screen")
			PuffMeshKit.quad(root, Vector3(x, 1.2, y + 0.49), Vector2(0.8, 0.3), MINT, true, false, "ScreenGlow")
			PuffMeshKit.cone(root, Vector3(x, 1.65, y), 0.95, 0.4, GOLD, 6, Vector3.ZERO, 0.0, "Awning")
		"sign":
			PuffMeshKit.cylinder(root, Vector3(x, 0.55, y), 0.06, 1.1, "#5A4338", 5, Vector3.ZERO, 0.0, "SignPost")
			var board := PuffMeshKit.box(root, Vector3(x, 1.22, y + 0.06), Vector3(1.8, 0.7, 0.12), "#E4B176", Vector3.ZERO, 0.0, "Board")
			board.rotation_degrees.x = -12.0
			var label := PuffWorldLabel.new()
			label.name = "WorldLabel"
			label.setup(str(prop.get("text", "回收港")), Vector3(x, 1.55, y + 0.2), font, CREAM, 40, 0.005, root.get_meta("label_walls", []))
			root.add_child(label)
		_:
			PuffMeshKit.ico(root, Vector3(x, 0.35, y), 0.25, MINT, 0.0, "PropBlob")


static func _build_navigation(root: Node3D, width: float, height: float) -> void:
	# 地贴箭头：不依赖墙体碰撞，只做方向感。
	var marks := [
		{"x": 12.0, "y": 10.0, "rot": 0.0, "w": 2.4, "d": 0.28},
		{"x": 20.0, "y": 12.0, "rot": 0.0, "w": 2.0, "d": 0.24},
		{"x": 40.0, "y": 12.0, "rot": 0.0, "w": 2.8, "d": 0.28},
		{"x": 54.0, "y": 24.0, "rot": 90.0, "w": 3.2, "d": 0.26},
		{"x": 56.0, "y": 32.0, "rot": 90.0, "w": 2.4, "d": 0.24},
		{"x": 8.0, "y": 12.0, "rot": 0.0, "w": 2.0, "d": 0.26}
	]
	for mark in marks:
		var x := float(mark["x"]); var y := float(mark["y"])
		var rot := deg_to_rad(float(mark["rot"]))
		var w := float(mark["w"]) * 0.52; var d := float(mark["d"]) * 0.55
		PuffMeshKit.box(root, Vector3(x, 0.025, y), Vector3(w, 0.016, d), GOLD, Vector3(0, 0, 0), 0.3, "NavStripe")
		var dir := Vector3(cos(rot), 0.0, -sin(rot))
		var side := Vector3(-dir.z, 0.0, dir.x)
		var tip := Vector3(x, 0.045, y) + dir * (w * 0.55)
		for s in [-1.0, 1.0]:
			var p1: Vector3 = tip
			var p2: Vector3 = tip - dir * 0.55 + side * 0.3 * s
			var mid: Vector3 = (p1 + p2) * 0.5
			var len: float = (p2 - p1).length()
			var bar := PuffMeshKit.box(root, mid, Vector3(len, 0.016, d), GOLD, Vector3(0, 0, 0), 0.3, "NavChevron")
			bar.rotation.y = atan2((p2 - p1).z, (p2 - p1).x)


static func _configure_shadows(root: Node) -> void:
	# 只关闭地板贴花、透明件与岛底石块；墙、箱、道具恢复太阳投影。
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var n := mesh.name
		var mat := mesh.material_override as StandardMaterial3D
		var decorative := n.begins_with("Floor") or n.begins_with("ZoneStripe") or n.contains("Decal") \
			or n.contains("Light") or n.contains("Glow") or n.contains("Sticker") or n == "ContactShadow" \
			or n in ["ZoneFloor", "IslandBase", "IslandRim", "IslandRock", "EdgeCloud", "LoftPlaymat", "LoftPlaymatInner", "LoftRug", "LoftRugInner", "Puddle", "Grate", "GrateBar", "AtriumMosaic", "AtriumMosaicInner", "AtriumMosaicCore"]
		var transparent := mat != null and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if decorative or transparent else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
