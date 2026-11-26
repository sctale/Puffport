class_name PuffMeter
extends Control

var caption := "伤害"
var value := 0.5
var fill := Color("#F28C7A")
var font: Font


func _ready() -> void:
	font = PuffTheme.font()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(140, 14)
	queue_redraw()


func set_data(caption_text: String, value_ratio: float, color_value: String) -> void:
	caption = caption_text
	value = clampf(value_ratio, 0.0, 1.0)
	fill = PuffTheme.color(color_value)
	queue_redraw()


func _draw() -> void:
	var f: Font = font if font != null else PuffTheme.font()
	draw_string(f, Vector2(0, 12), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.2, 0.35, 0.33, 0.78))
	var bar := Rect2(38, 4, maxf(10, size.x - 38), 7)
	draw_style_box(PuffTheme.stylebox("E7DDC7", "", 0, 4, false, 0), bar)
	var fill_rect := Rect2(bar.position, Vector2(bar.size.x * value, bar.size.y))
	if value > 0.001:
		draw_style_box(PuffTheme.stylebox(fill.to_html(), "", 0, 4, false, 0), fill_rect)
