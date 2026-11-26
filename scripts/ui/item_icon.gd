class_name PuffItemIcon
extends Control

var item_id := "star_seed"
var color := "#FFD166"
var shape := "star"


func set_item(item: Dictionary) -> void:
	item_id = str(item.get("id", ""))
	color = str(item.get("color", "#FFD166"))
	shape = str(item.get("shape", "ball"))
	queue_redraw()


func _draw() -> void:
	if size.x <= 0 or size.y <= 0:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(size.x / 64.0, size.y / 64.0))
	var c := PuffTheme.color(color)
	var cream := PuffTheme.color(PuffTheme.CREAM)
	var dark := PuffTheme.color("#244247")
	match shape:
		"core":
			draw_colored_polygon(PackedVector2Array([Vector2(32, 5), Vector2(51, 24), Vector2(41, 58), Vector2(23, 58), Vector2(13, 24)]), c)
			draw_colored_polygon(PackedVector2Array([Vector2(32, 13), Vector2(43, 27), Vector2(36, 50), Vector2(27, 48), Vector2(21, 28)]), cream)
			draw_circle(Vector2(32, 30), 7, dark)
			draw_circle(Vector2(32, 30), 3, cream)
		"star":
			var points := PackedVector2Array()
			for i in 10:
				var angle := -PI * 0.5 + TAU * float(i) / 10.0
				var radius := 27.0 if i % 2 == 0 else 12.0
				points.append(Vector2(32, 32) + Vector2(cos(angle), sin(angle)) * radius)
			draw_colored_polygon(points, c)
			draw_circle(Vector2(32, 32), 6, cream)
		"flower":
			for i in 6:
				var a := TAU * float(i) / 6.0
				draw_circle(Vector2(32, 32) + Vector2(cos(a), sin(a)) * 13.0, 10, c)
			draw_circle(Vector2(32, 32), 10, cream)
			draw_circle(Vector2(32, 32), 5, dark)
		"shard":
			draw_colored_polygon(PackedVector2Array([Vector2(22, 6), Vector2(44, 18), Vector2(38, 56), Vector2(18, 41)]), c)
			draw_colored_polygon(PackedVector2Array([Vector2(22, 6), Vector2(28, 30), Vector2(18, 41)]), cream)
		"jar":
			draw_rect(Rect2(17, 20, 30, 34), c)
			draw_circle(Vector2(32, 20), 15, c)
			draw_rect(Rect2(22, 12, 20, 7), cream)
			draw_circle(Vector2(25, 36), 5, cream)
			draw_circle(Vector2(38, 42), 4, cream)
		"fish":
			draw_circle(Vector2(30, 32), 17, c)
			draw_colored_polygon(PackedVector2Array([Vector2(47, 20), Vector2(58, 32), Vector2(47, 44)]), c)
			draw_circle(Vector2(22, 28), 3, dark)
			draw_rect(Rect2(27, 43, 4, 12), dark)
			draw_rect(Rect2(37, 43, 4, 12), dark)
		"fan":
			draw_rect(Rect2(16, 30, 32, 24), c)
			for i in 3:
				var a := TAU * float(i) / 3.0
				draw_line(Vector2(32, 29), Vector2(32, 29) + Vector2(cos(a - 0.5), sin(a - 0.5)) * 20.0, cream, 7)
			draw_circle(Vector2(32, 29), 5, dark)
		"panel":
			draw_colored_polygon(PackedVector2Array([Vector2(12, 22), Vector2(54, 15), Vector2(50, 46), Vector2(15, 53)]), dark)
			draw_colored_polygon(PackedVector2Array([Vector2(16, 25), Vector2(50, 19), Vector2(47, 42), Vector2(19, 48)]), c)
			draw_line(Vector2(18, 33), Vector2(48, 28), cream, 2)
			draw_line(Vector2(32, 22), Vector2(30, 46), cream, 2)
		"radio":
			draw_rect(Rect2(15, 22, 34, 28), c)
			draw_rect(Rect2(19, 26, 16, 12), dark)
			draw_circle(Vector2(42, 35), 5, cream)
			draw_line(Vector2(48, 22), Vector2(55, 8), dark, 3)
		_:
			draw_circle(Vector2(32, 32), 20, c)
			draw_circle(Vector2(25, 27), 5, cream)


func draw_star_at(center: Vector2, radius: float, fill: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var angle := -PI * 0.5 + TAU * float(i) / 10.0
		var r := radius if i % 2 == 0 else radius * 0.44
		points.append(center + Vector2(cos(angle), sin(angle)) * r)
	draw_colored_polygon(points, fill)
