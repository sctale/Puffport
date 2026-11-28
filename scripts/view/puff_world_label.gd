class_name PuffWorldLabel
extends Node3D

# 统一的世界标签：深色胶囊底、深度遮挡、安全区裁剪与距离淡出。
# 只做表现层；屏幕外提示由 HUD 负责，本组件不绘制 HUD 箭头。

var label: Label3D
var backdrop: Sprite3D
var opacity := 1.0
var base_color := Color("#FFF9E9")
var background_color := Color("#102E2C")
var fade_start := 18.0
var fade_end := 34.0
var margin := 40.0
var hud_insets := Vector4(190.0, 165.0, 190.0, 175.0)
var occluders: Array = []
var world_width := 1.0
var world_height := 0.3
var _fade := 1.0
var _camera: Camera3D
static var _capsule_texture: ImageTexture
static var _budget_cache: Dictionary = {}


static func budget() -> Dictionary:
	if not _budget_cache.is_empty():
		return _budget_cache
	if FileAccess.file_exists("res://data/art_budget.json"):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/art_budget.json"))
		if parsed is Dictionary:
			_budget_cache = parsed
			return _budget_cache
	_budget_cache = {"loaded": true}
	return _budget_cache


func setup(text: String, pos: Vector3, font: Font, hex: String = "#FFF9E9", font_size: int = 44, pixel_size: float = 0.005, walls: Array = []) -> void:
	position = pos
	base_color = Color(hex)
	occluders = walls
	var cfg: Dictionary = budget().get("labels", {})
	fade_start = float(cfg.get("fade_start", fade_start))
	fade_end = float(cfg.get("fade_end", fade_end))
	margin = float(cfg.get("margin", margin))
	background_color = Color(str(cfg.get("background", "#102E2C")))
	var raw_insets: Array = cfg.get("hud_insets", [190.0, 165.0, 190.0, 175.0])
	if raw_insets.size() == 4:
		hud_insets = Vector4(float(raw_insets[0]), float(raw_insets[1]), float(raw_insets[2]), float(raw_insets[3]))
	label = Label3D.new()
	label.name = "Text"
	label.text = text
	label.font = font
	label.font_size = font_size
	label.pixel_size = pixel_size
	label.modulate = base_color
	label.outline_modulate = Color(0.02, 0.08, 0.08, 0.95)
	label.outline_size = 6
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = false
	label.render_priority = 4
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position.z = 0.018
	add_child(label)
	backdrop = Sprite3D.new()
	backdrop.name = "Capsule"
	backdrop.texture = _get_capsule_texture()
	backdrop.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	backdrop.no_depth_test = false
	backdrop.render_priority = 3
	backdrop.shaded = false
	backdrop.pixel_size = 0.004
	backdrop.modulate = background_color
	add_child(backdrop)
	_fit_background()


func _fit_background() -> void:
	if label == null or backdrop == null:
		return
	var glyphs := maxf(1.0, float(label.text.length()))
	world_width = maxf(0.72, glyphs * float(label.font_size) * float(label.pixel_size) * 1.12)
	world_height = float(label.font_size) * float(label.pixel_size) * 1.7
	backdrop.scale = Vector3(world_width / 1.024, world_height / 0.256, 1.0)


func _get_capsule_texture() -> ImageTexture:
	if _capsule_texture != null:
		return _capsule_texture
	var image := Image.create(128, 64, false, Image.FORMAT_RGBA8)
	var radius := 28.0
	for y in 64:
		for x in 128:
			var cx := clampf(float(x), radius, 128.0 - radius)
			var distance := Vector2(float(x) - cx, float(y) - 31.5).length()
			var inside := distance <= radius
			var border := inside and distance >= radius - 3.0
			var col := Color(0.22, 0.43, 0.40, 0.96) if border else background_color
			image.set_pixel(x, y, col if inside else Color.TRANSPARENT)
	_capsule_texture = ImageTexture.create_from_image(image)
	return _capsule_texture


func _process(_delta: float) -> void:
	_camera = get_viewport().get_camera_3d()
	if _camera == null or label == null or backdrop == null:
		visible = false
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var screen := _camera.unproject_position(global_position)
	var distance := _camera.global_position.distance_to(global_position)
	_fade = clampf((fade_end - distance) / maxf(0.001, fade_end - fade_start), 0.0, 1.0)
	var safe := PuffPlatformInfo.safe_insets(viewport_size)
	var ui_scale := viewport_size / Vector2(1280.0, 720.0)
	var safe_rect := Rect2(
		Vector2(safe.left + hud_insets.x * ui_scale.x + margin, safe.top + hud_insets.y * ui_scale.y + margin),
		Vector2(
			maxf(0.0, viewport_size.x - safe.left - safe.right - (hud_insets.x + hud_insets.z) * ui_scale.x - margin * 2.0),
			maxf(0.0, viewport_size.y - safe.top - safe.bottom - (hud_insets.y + hud_insets.w) * ui_scale.y - margin * 2.0)
		)
	)
	var right_edge := _camera.unproject_position(global_position + _camera.global_transform.basis.x * world_width * 0.5)
	var top_edge := _camera.unproject_position(global_position + _camera.global_transform.basis.y * world_height * 0.5)
	var half_size := Vector2(absf(right_edge.x - screen.x), absf(top_edge.y - screen.y))
	var label_rect := Rect2(screen - half_size, half_size * 2.0)
	var in_safe := safe_rect.encloses(label_rect)
	visible = in_safe and _fade > 0.001 and not _is_occluded(_camera, global_position)
	label.modulate = Color(base_color.r, base_color.g, base_color.b, base_color.a * opacity * _fade)
	backdrop.modulate = Color(background_color.r, background_color.g, background_color.b, background_color.a * opacity * _fade)


func _is_occluded(camera: Camera3D, anchor: Vector3) -> bool:
	if occluders.is_empty():
		return false
	var origin := camera.global_position
	for wall in occluders:
		if not wall is Dictionary:
			continue
		var x0 := float(wall.get("x0", 0.0))
		var y0 := float(wall.get("y0", 0.0))
		var x1 := float(wall.get("x1", x0))
		var y1 := float(wall.get("y1", y0))
		var h := float(wall.get("height", 1.7))
		if h < 1.1:
			continue
		var box := AABB(Vector3(x0, 0.0, y0), Vector3(maxf(0.01, x1 - x0), h, maxf(0.01, y1 - y0)))
		var hit := _segment_aabb(origin, anchor, box)
		if hit > 0.01 and hit < 0.985:
			return true
	return false


static func _segment_aabb(a: Vector3, b: Vector3, box: AABB) -> float:
	var delta := b - a
	var tmin := 0.0
	var tmax := 1.0
	for axis in 3:
		var origin := a[axis]
		var step := delta[axis]
		var lo := box.position[axis]
		var hi := box.end[axis]
		if absf(step) < 0.000001:
			if origin < lo or origin > hi:
				return -1.0
		else:
			var inv := 1.0 / step
			var t1 := (lo - origin) * inv
			var t2 := (hi - origin) * inv
			if t1 > t2:
				var tmp := t1
				t1 = t2
				t2 = tmp
			tmin = maxf(tmin, t1)
			tmax = minf(tmax, t2)
			if tmin > tmax:
				return -1.0
	return tmin


static func contrast_ratio(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _luminance(col: Color) -> float:
	var rgb := [col.r, col.g, col.b]
	var linear: Array[float] = []
	for value in rgb:
		linear.append(value if value <= 0.04045 else pow((value + 0.055) / 1.055, 2.4))
	return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
