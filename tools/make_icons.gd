extends SceneTree

# 生成 Android 启动图标：主图标、前景、背景与单色主题图标。


func _init() -> void:
	var tex := load("res://assets/icons/app_icon.svg") as Texture2D
	if tex == null:
		push_error("app_icon.svg not loaded")
		quit(1)
		return
	var base := tex.get_image()
	base.convert(Image.FORMAT_RGBA8)
	base.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	base.save_png("res://assets/icons/app_icon.png")
	var icon192 := base.duplicate() as Image
	icon192.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	icon192.save_png("res://assets/icons/app_icon_192.png")

	var bg := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	bg.fill(Color("#5BC0BE"))
	# 柔和的同心浅色纹理，让自适应背景不是纯色块。
	var teal := Color("#5BC0BE")
	var cream := Color("#FFF3D6")
	for y in 432:
		for x in 432:
			var dx := float(x) - 216.0
			var dy := float(y) - 216.0
			var d := sqrt(dx * dx + dy * dy)
			var t := clampf(0.07 + 0.07 * sin(d * 0.047), 0.0, 0.18) if d < 205.0 else 0.0
			bg.set_pixel(x, y, teal.lerp(cream, t))
	bg.save_png("res://assets/icons/app_icon_background.png")

	var fg := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	fg.fill(Color(0, 0, 0, 0))
	var medallion := base.duplicate() as Image
	medallion.resize(284, 284, Image.INTERPOLATE_LANCZOS)
	# 圆形遮罩，保留探险头盔图标本身。
	for y in 284:
		for x in 284:
			var dx := float(x) - 142.0
			var dy := float(y) - 142.0
			if dx * dx + dy * dy > 142.0 * 142.0:
				var c := medallion.get_pixel(x, y)
				medallion.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))
	fg.blit_rect(medallion, Rect2i(0, 0, 284, 284), Vector2i(74, 74))
	fg.save_png("res://assets/icons/app_icon_foreground.png")

	var mono := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	mono.fill(Color(0, 0, 0, 0))
	for y in 284:
		for x in 284:
			var c2 := medallion.get_pixel(x, y)
			if c2.a <= 0.02:
				continue
			var lum := c2.r * 0.299 + c2.g * 0.587 + c2.b * 0.114
			mono.set_pixel(x + 74, y + 74, Color(1, 1, 1, clampf(0.18 + lum * 0.95, 0.0, 1.0)))
	mono.save_png("res://assets/icons/app_icon_monochrome.png")
	print("ICONS_OK")
	quit(0)
