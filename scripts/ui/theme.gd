class_name PuffTheme
extends RefCounted

# 旧色名保留给第三方表现脚本兼容；新增 UI 一律从 token 取色。
const CREAM := "#FFF3D6"
const PAPER := "#FFF9E9"
const INK := "#214B4A"
const INK_SOFT := "#466B68"
const TEAL := "#2E7D7A"
const MINT := "#9EE7D6"
const CORAL := "#F28C7A"
const YELLOW := "#FFD166"
const SKY := "#82C4F4"
const PINK := "#F7B2D9"
const PURPLE := "#B7A6E8"
const DANGER_SOFT := "#D96C5F"

static var _font: Font
static var _font_bold: Font
static var _theme: Theme
static var _theme_large_text := false


static func font() -> Font:
	if _font == null:
		if ResourceLoader.exists("res://assets/fonts/NotoSansSC-VF.ttf"):
			_font = load("res://assets/fonts/NotoSansSC-VF.ttf") as Font
		else:
			_font = ThemeDB.fallback_font
	return _font


static func font_bold() -> Font:
	if _font_bold == null:
		var variation := FontVariation.new()
		variation.base_font = font()
		variation.variation_embolden = 0.55
		_font_bold = variation
	return _font_bold


static func token_color(role: String, fallback: Color = Color.WHITE) -> Color:
	return PuffDesignTokens.color(role, fallback)


static func color(hex: String, fallback: Color = Color.WHITE) -> Color:
	var value := hex.strip_edges()
	if value.is_empty():
		return fallback
	if not value.begins_with("#") and (value.length() == 3 or value.length() == 4 or value.length() == 6 or value.length() == 8):
		value = "#" + value
	return Color.from_string(value, fallback)


static func font_size(value: Variant, fallback_role: String = "body_md") -> int:
	var requested: float = float(PuffDesignTokens.font_size(fallback_role, 24.0, PuffAccessibility.large_text))
	if value is String:
		requested = float(PuffDesignTokens.font_size(str(value), requested, PuffAccessibility.large_text))
	else:
		# 旧调用传入具体字号时，仍优先匹配最近的字号 token；未登记的小字号只做大字缩放。
		var base := float(value)
		var typography: Dictionary = PuffDesignTokens.data().get("typography", {})
		var matched_role := ""
		var matched_distance := INF
		for role in typography:
			var distance := absf(float(typography[role]) - base)
			if distance < matched_distance:
				matched_distance = distance
				matched_role = str(role)
		if matched_role != "" and matched_distance <= 2.0:
			requested = float(PuffDesignTokens.font_size(matched_role, base, PuffAccessibility.large_text))
		elif PuffAccessibility.large_text:
			requested *= 1.25
	var minimum := int(PuffDesignTokens.font_size("caption", 20, PuffAccessibility.large_text))
	return maxi(minimum, int(round(requested)))


static func stylebox(bg_hex: String, border_hex: String = "", border_width: int = 0, radius: int = -1, shadow: bool = false, padding: int = -1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color(bg_hex)
	var actual_radius := PuffDesignTokens.radius("lg", 24) if radius < 0 else radius
	var actual_padding := int(PuffDesignTokens.spacing("md", 16)) if padding < 0 else padding
	box.corner_radius_top_left = actual_radius
	box.corner_radius_top_right = actual_radius
	box.corner_radius_bottom_left = actual_radius
	box.corner_radius_bottom_right = actual_radius
	box.content_margin_left = actual_padding
	box.content_margin_right = actual_padding
	box.content_margin_top = actual_padding
	box.content_margin_bottom = actual_padding
	if border_width > 0 and border_hex != "":
		box.border_width_left = border_width
		box.border_width_right = border_width
		box.border_width_top = border_width
		box.border_width_bottom = border_width
		box.border_color = color(border_hex)
	if shadow:
		var elevation: Dictionary = PuffDesignTokens.data().get("elevation", {})
		box.shadow_color = token_color("overlay", color(str(elevation.get("shadow_color", "#102E2C"))))
		box.shadow_color.a = float(elevation.get("shadow_alpha", 0.18))
		box.shadow_size = int(elevation.get("shadow_size", 8))
		box.shadow_offset = Vector2(0, float(elevation.get("shadow_offset_y", 4)))
	return box


static func apply_theme(control: Control) -> void:
	if _theme == null or _theme_large_text != PuffAccessibility.large_text:
		_build_theme()
	control.theme = _theme


static func refresh_accessibility(control: Control) -> void:
	# 已创建的节点不能靠静态变量自动变大；按记录的基础字号重新计算。
	_theme = null
	_build_theme()
	if control == null:
		return
	control.theme = _theme
	for node in control.find_children("*", "", true, false):
		if node is Label and node.has_meta("puff_font_size"):
			node.add_theme_font_size_override("font_size", font_size(node.get_meta("puff_font_size")))
		elif node is Button and node.has_meta("puff_font_size"):
			node.add_theme_font_size_override("font_size", font_size(node.get_meta("puff_font_size"), "button_md"))
		elif node is RichTextLabel and node.has_meta("puff_font_size"):
			node.add_theme_font_size_override("normal_font_size", font_size(node.get_meta("puff_font_size")))
	if control is Label and control.has_meta("puff_font_size"):
		control.add_theme_font_size_override("font_size", font_size(control.get_meta("puff_font_size")))
	elif control is Button and control.has_meta("puff_font_size"):
		control.add_theme_font_size_override("font_size", font_size(control.get_meta("puff_font_size"), "button_md"))
	elif control is RichTextLabel and control.has_meta("puff_font_size"):
		control.add_theme_font_size_override("normal_font_size", font_size(control.get_meta("puff_font_size")))


static func _build_theme() -> void:
	_theme_large_text = PuffAccessibility.large_text
	_theme = Theme.new()
	_theme.default_font = font()
	_theme.default_font_size = font_size("body_md")
	_theme.set_color("font_color", "Label", token_color("ink"))
	_theme.set_color("font_color", "Button", token_color("ink"))
	_theme.set_font("font", "Button", font())
	_theme.set_font("font", "Label", font())
	_theme.set_font_size("font_size", "Button", font_size("button_md"))
	_theme.set_font_size("font_size", "Label", font_size("body_md"))
	_theme.set_stylebox("normal", "Button", _button_style("", 1.0, false))
	_theme.set_stylebox("hover", "Button", _button_style("", 1.08, false))
	_theme.set_stylebox("pressed", "Button", _button_style("", 0.9, false))
	_theme.set_stylebox("disabled", "Button", _button_style("", 1.0, false, true))
	_theme.set_stylebox("focus", "Button", _focus_style())


static func _focus_style() -> StyleBoxFlat:
	var focus := stylebox("", token_color("focus").to_html(), 4, PuffDesignTokens.radius("lg", 24), false, int(PuffDesignTokens.spacing("md", 16)))
	focus.bg_color = Color(0, 0, 0, 0)
	return focus


static func _button_style(accent: String, brightness: float, filled: bool, disabled: bool = false) -> StyleBoxFlat:
	var accent_color := token_color("coral_action") if accent == "" else color(accent)
	if disabled:
		var box := stylebox(token_color("surface").to_html(), token_color("border").to_html(), 1, PuffDesignTokens.radius("lg", 24), false, int(PuffDesignTokens.spacing("md", 16)))
		box.content_margin_top += int(PuffDesignTokens.spacing("sm", 12))
		box.content_margin_bottom += int(PuffDesignTokens.spacing("sm", 12))
		return box
	if filled:
		var bg := accent_color.lightened(0.04) if brightness >= 1.0 else accent_color.darkened(0.08)
		if brightness > 1.0:
			bg = accent_color.lightened(0.08)
		var box := stylebox(bg.to_html(), "", 0, PuffDesignTokens.radius("lg", 24), true, int(PuffDesignTokens.spacing("md", 16)))
		box.content_margin_top += int(PuffDesignTokens.spacing("sm", 12))
		box.content_margin_bottom += int(PuffDesignTokens.spacing("sm", 12))
		if brightness < 1.0:
			# 按压时内容下沉、底色变暗，不依赖颜色单独传达状态。
			box.content_margin_top += int(PuffDesignTokens.spacing("xxs", 4))
			box.content_margin_bottom = maxi(0, box.content_margin_bottom - int(PuffDesignTokens.spacing("xxs", 4)))
		return box
	var box := stylebox(token_color("surface").to_html(), accent_color.darkened(0.12).to_html(), 2, PuffDesignTokens.radius("lg", 24), false, int(PuffDesignTokens.spacing("md", 16)))
	box.content_margin_top += int(PuffDesignTokens.spacing("sm", 12))
	box.content_margin_bottom += int(PuffDesignTokens.spacing("sm", 12))
	if brightness > 1.0:
		box.bg_color = token_color("surface_elevated")
	elif brightness < 1.0:
		box.bg_color = token_color("surface_mint")
		box.content_margin_top += int(PuffDesignTokens.spacing("xxs", 4))
		box.content_margin_bottom = maxi(0, box.content_margin_bottom - int(PuffDesignTokens.spacing("xxs", 4)))
	return box


static func make_label(text: String, font_size: Variant = "body_md", ink: String = "", bold: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.set_meta("puff_font_size", font_size)
	label.add_theme_font_size_override("font_size", PuffTheme.font_size(font_size))
	label.add_theme_font_override("font", font_bold() if bold else font())
	label.add_theme_color_override("font_color", token_color("ink") if ink == "" else color(ink))
	label.add_theme_constant_override("outline_size", 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


static func make_rich(text: String, font_size: Variant = "body_sm", ink: String = "", bold: bool = false) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.text = text
	label.fit_content = true
	label.scroll_active = false
	label.set_meta("puff_font_size", font_size)
	label.add_theme_font_size_override("normal_font_size", PuffTheme.font_size(font_size))
	label.add_theme_font_override("normal_font", font_bold() if bold else font())
	label.add_theme_color_override("default_color", token_color("ink_soft") if ink == "" else color(ink))
	return label


static func is_light(hex: String) -> bool:
	var c := color(hex)
	return c.get_luminance() > 0.55


static func text_on(hex: String) -> String:
	var c := color(hex)
	var dark := token_color("on_action", token_color("ink"))
	var light := token_color("surface")
	return dark.to_html() if contrast_ratio(c, dark) >= contrast_ratio(c, light) else light.to_html()


static func contrast_ratio(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _luminance(c: Color) -> float:
	var values := [c.r, c.g, c.b]
	for i in values.size():
		values[i] = values[i] / 12.92 if values[i] <= 0.04045 else pow((values[i] + 0.055) / 1.055, 2.4)
	return 0.2126 * values[0] + 0.7152 * values[1] + 0.0722 * values[2]


static func accessible_ink(hex: String, background: Color, minimum_ratio: float = 4.5) -> String:
	var candidate := color(hex)
	if contrast_ratio(candidate, background) >= minimum_ratio:
		return hex
	for i in range(10):
		candidate = candidate.darkened(0.08)
		if contrast_ratio(candidate, background) >= minimum_ratio:
			return candidate.to_html()
	return token_color("ink").to_html()


static func sync_button_accessibility(button: Button, description: String = "") -> void:
	if button == null:
		return
	var clean_name := button.text.replace("\n", " ").strip_edges()
	button.accessibility_name = clean_name
	button.accessibility_description = description if not description.is_empty() else "按下“%s”按钮" % clean_name


static func make_button(text: String, accent: String = "", filled: bool = true, font_size: Variant = "button_md", min_height: float = -1.0) -> Button:
	var button := Button.new()
	button.text = text
	button.set_meta("puff_font_size", font_size)
	button.custom_minimum_size.y = maxf(PuffDesignTokens.touch_min(), min_height)
	button.add_theme_font_override("font", font_bold())
	button.add_theme_font_size_override("font_size", PuffTheme.font_size(font_size, "button_md"))
	button.add_theme_color_override("font_color", color(text_on(accent)) if filled and accent != "" else token_color("ink"))
	button.add_theme_color_override("font_hover_color", color(text_on(accent)) if filled and accent != "" else token_color("ink"))
	button.add_theme_color_override("font_pressed_color", color(text_on(accent)) if filled and accent != "" else token_color("ink"))
	button.add_theme_color_override("font_focus_color", color(text_on(accent)) if filled and accent != "" else token_color("ink"))
	button.add_theme_color_override("font_disabled_color", token_color("ink_soft"))
	button.add_theme_stylebox_override("normal", _button_style(accent, 1.0, filled))
	button.add_theme_stylebox_override("hover", _button_style(accent, 1.08, filled))
	button.add_theme_stylebox_override("pressed", _button_style(accent, 0.9, filled))
	button.add_theme_stylebox_override("disabled", _button_style(accent, 1.0, filled, true))
	button.add_theme_stylebox_override("focus", _focus_style())
	sync_button_accessibility(button)
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button


static func make_panel(bg: String = "", border: String = "", border_width: int = 1, radius: int = -1, shadow: bool = true) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", stylebox(
		token_color("surface").to_html() if bg == "" else bg,
		token_color("border").to_html() if border == "" else border,
		border_width, radius, shadow, 0
	))
	return panel


static func margin(container: Control, left: int, top: int, right: int, bottom: int) -> void:
	container.add_theme_constant_override("margin_left", left)
	container.add_theme_constant_override("margin_top", top)
	container.add_theme_constant_override("margin_right", right)
	container.add_theme_constant_override("margin_bottom", bottom)


static func spacer(height: float) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(0, height)
	return node


static func format_time(seconds: float) -> String:
	var total := maxi(0, int(ceil(seconds)))
	return "%02d:%02d" % [total / 60, total % 60]
