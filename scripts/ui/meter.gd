class_name PuffMeter
extends Control

var caption := "伤害"
var value := 0.5
var value_text := ""
var fill := Color.WHITE
var font: Font


func _ready() -> void:
	font = PuffTheme.font()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	refresh_layout()


func refresh_layout() -> void:
	custom_minimum_size.y = maxf(30.0, float(PuffTheme.font_size("caption")) + 12.0)
	queue_redraw()


func set_data(caption_text: String, value_ratio: float, color_value: String, display_value: String = "") -> void:
	caption = caption_text
	value = clampf(value_ratio, 0.0, 1.0)
	value_text = display_value if display_value != "" else "%d%%" % int(round(value * 100.0))
	fill = PuffTheme.color(color_value)
	queue_redraw()


func _draw() -> void:
	var f: Font = font if font != null else PuffTheme.font()
	var text_size := PuffTheme.font_size("caption")
	var ink := PuffDesignTokens.color("ink_soft")
	draw_string(f, Vector2(0, text_size), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, ink)
	var value_width := f.get_string_size(value_text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
	draw_string(f, Vector2(size.x - value_width, text_size), value_text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, ink)
	var left := 42.0
	var right := value_width + 6.0
	var bar := Rect2(left, 6.0, maxf(12.0, size.x - left - right), 12.0)
	draw_style_box(PuffTheme.stylebox(PuffDesignTokens.color("border").to_html(), "", 0, PuffDesignTokens.radius("xs", 8), false, 0), bar)
	var fill_rect := Rect2(bar.position, Vector2(bar.size.x * value, bar.size.y))
	if value > 0.001:
		draw_style_box(PuffTheme.stylebox(fill.to_html(), "", 0, PuffDesignTokens.radius("xs", 8), false, 0), fill_rect)
