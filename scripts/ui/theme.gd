class_name PuffTheme
extends RefCounted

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


static func color(hex: String, fallback: Color = Color.WHITE) -> Color:
	var value := hex.strip_edges()
	if value.is_empty():
		return fallback
	if not value.begins_with("#") and (value.length() == 3 or value.length() == 4 or value.length() == 6 or value.length() == 8):
		value = "#" + value
	return Color.from_string(value, fallback)


static func stylebox(bg_hex: String, border_hex: String = "", border_width: int = 0, radius: int = 18, shadow: bool = false, padding: int = 16) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color(bg_hex)
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	if border_width > 0 and border_hex != "":
		box.border_width_left = border_width
		box.border_width_right = border_width
		box.border_width_top = border_width
		box.border_width_bottom = border_width
		box.border_color = color(border_hex)
	if shadow:
		box.shadow_color = Color(0.08, 0.17, 0.16, 0.18)
		box.shadow_size = 8
		box.shadow_offset = Vector2(0, 4)
	return box


static func apply_theme(control: Control) -> void:
	if _theme == null:
		_theme = Theme.new()
		_theme.default_font = font()
		_theme.default_font_size = 24
		_theme.set_color("font_color", "Label", color(INK))
		_theme.set_color("font_color", "Button", color(INK))
		_theme.set_font("font", "Button", font())
		_theme.set_font("font", "Label", font())
		_theme.set_font_size("font_size", "Button", 24)
		_theme.set_font_size("font_size", "Label", 24)
		_theme.set_stylebox("normal", "Button", _button_style(TEAL, 1.0, false))
		_theme.set_stylebox("hover", "Button", _button_style(TEAL, 1.08, false))
		_theme.set_stylebox("pressed", "Button", _button_style(TEAL, 0.9, false))
		_theme.set_stylebox("disabled", "Button", _button_style("#8FA7A2", 1.0, false))
	control.theme = _theme


static func _button_style(accent: String, brightness: float, filled: bool) -> StyleBoxFlat:
	var accent_color := color(accent)
	if filled:
		var bg := accent_color.lightened(0.04) if brightness >= 1.0 else accent_color.darkened(0.08)
		var box := stylebox(bg.to_html(), "", 0, 18, true, 18)
		box.content_margin_top = 12
		box.content_margin_bottom = 12
		return box
	var box := stylebox(PAPER, accent, 2, 18, false, 16)
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	return box


static func make_label(text: String, font_size: int = 24, ink: String = INK, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", maxi(18, font_size))
	label.add_theme_font_override("font", font_bold() if bold else font())
	label.add_theme_color_override("font_color", color(ink))
	label.add_theme_constant_override("outline_size", 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


static func make_rich(text: String, font_size: int = 20, ink: String = INK_SOFT, bold: bool = false) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.text = text
	label.fit_content = true
	label.scroll_active = false
	label.add_theme_font_size_override("normal_font_size", maxi(18, font_size))
	label.add_theme_font_override("normal_font", font_bold() if bold else font())
	label.add_theme_color_override("default_color", color(ink))
	return label


static func is_light(hex: String) -> bool:
	var c := color(hex)
	return c.get_luminance() > 0.55


static func text_on(hex: String) -> String:
	return INK if is_light(hex) else CREAM


static func make_button(text: String, accent: String = CORAL, filled: bool = true, font_size: int = 24, min_height: float = 58.0) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = maxf(56.0, min_height)
	button.add_theme_font_override("font", font_bold())
	button.add_theme_font_size_override("font_size", maxi(20, font_size))
	button.add_theme_color_override("font_color", color(text_on(accent)) if filled else color(INK))
	button.add_theme_color_override("font_hover_color", color(text_on(accent)) if filled else color(TEAL))
	button.add_theme_color_override("font_pressed_color", color(text_on(accent)) if filled else color(TEAL))
	button.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.65) if filled else Color(0.35, 0.45, 0.43, 0.7))
	button.add_theme_stylebox_override("normal", _button_style(accent, 1.0, filled))
	button.add_theme_stylebox_override("hover", _button_style(accent, 1.08, filled))
	button.add_theme_stylebox_override("pressed", _button_style(accent, 0.9, filled))
	var disabled := _button_style(accent, 1.0, filled)
	disabled.bg_color = color(accent).darkened(0.15) if filled else color("#ECE6D6")
	button.add_theme_stylebox_override("disabled", disabled)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button


static func make_panel(bg: String = PAPER, border: String = "#E5D8BE", border_width: int = 1, radius: int = 24, shadow: bool = true) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", stylebox(bg, border, border_width, radius, shadow, 0))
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
