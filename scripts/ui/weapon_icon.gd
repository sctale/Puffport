class_name PuffWeaponIcon
extends Control

var weapon_id := "rifle"
var color := "#FFB870"
var accent := "#FFF3D6"
var detail := "#243C43"


func set_weapon(weapon: Dictionary) -> void:
	weapon_id = str(weapon.get("id", "rifle"))
	color = str(weapon.get("color", "#FFB870"))
	accent = str(weapon.get("accent", "#FFF3D6"))
	queue_redraw()


func _draw() -> void:
	if size.x <= 0 or size.y <= 0:
		return
	var sx := size.x / 200.0
	var sy := size.y / 70.0
	draw_set_transform(Vector2(0, 0), 0.0, Vector2(sx, sy))
	_draw_shadow()
	var body := PuffTheme.color(color)
	var acc := PuffTheme.color(accent)
	var dark := PuffTheme.color(detail)
	match weapon_id:
		"pistol":
			draw_rect(Rect2(72, 28, 62, 14), body)
			draw_rect(Rect2(122, 31, 24, 7), acc)
			draw_colored_polygon(PackedVector2Array([Vector2(78, 40), Vector2(94, 40), Vector2(88, 65), Vector2(73, 62)]), dark)
			draw_rect(Rect2(84, 41, 15, 5), acc)
			draw_rect(Rect2(86, 24, 24, 4), dark)
		"smg":
			draw_rect(Rect2(40, 30, 24, 9), body)
			draw_rect(Rect2(60, 24, 78, 24), body)
			draw_rect(Rect2(135, 30, 34, 9), acc)
			draw_rect(Rect2(80, 47, 12, 17), dark)
			draw_rect(Rect2(102, 30, 22, 4), acc)
			draw_colored_polygon(PackedVector2Array([Vector2(68, 46), Vector2(82, 46), Vector2(79, 66), Vector2(66, 63)]), dark)
		"rifle":
			draw_rect(Rect2(28, 31, 42, 10), body)
			draw_rect(Rect2(66, 24, 86, 22), body)
			draw_rect(Rect2(148, 31, 38, 8), acc)
			draw_rect(Rect2(109, 24, 44, 6), acc)
			draw_rect(Rect2(88, 45, 14, 18), dark)
			draw_colored_polygon(PackedVector2Array([Vector2(76, 44), Vector2(91, 44), Vector2(87, 66), Vector2(73, 63)]), dark)
			draw_rect(Rect2(108, 12, 24, 7), dark)
			draw_rect(Rect2(115, 10, 10, 4), acc)
		"shotgun":
			draw_rect(Rect2(28, 32, 40, 13), body)
			draw_rect(Rect2(64, 25, 78, 20), body)
			draw_rect(Rect2(139, 27, 50, 7), acc)
			draw_rect(Rect2(139, 36, 50, 7), acc)
			draw_rect(Rect2(88, 44, 44, 9), dark)
			draw_rect(Rect2(104, 41, 20, 5), acc)
			draw_colored_polygon(PackedVector2Array([Vector2(72, 43), Vector2(86, 43), Vector2(82, 66), Vector2(68, 63)]), dark)
		"marksman":
			draw_rect(Rect2(22, 32, 38, 12), body)
			draw_rect(Rect2(56, 25, 82, 18), body)
			draw_rect(Rect2(137, 31, 58, 5), acc)
			draw_rect(Rect2(88, 45, 13, 19), dark)
			draw_rect(Rect2(92, 16, 50, 8), dark)
			draw_rect(Rect2(140, 17, 8, 6), acc)
			draw_colored_polygon(PackedVector2Array([Vector2(66, 42), Vector2(80, 42), Vector2(76, 65), Vector2(62, 62)]), dark)
		"lmg":
			draw_rect(Rect2(30, 28, 32, 20), body)
			draw_rect(Rect2(59, 20, 92, 30), body)
			draw_rect(Rect2(150, 28, 34, 9), acc)
			draw_circle(Vector2(92, 53), 19, dark)
			draw_circle(Vector2(92, 53), 11, acc)
			draw_rect(Rect2(74, 48, 12, 19), dark)
			draw_rect(Rect2(140, 24, 34, 5), acc)
			draw_rect(Rect2(154, 49, 3, 16), dark)
		"launcher":
			draw_rect(Rect2(40, 28, 28, 18), body)
			draw_rect(Rect2(62, 24, 84, 24), body)
			draw_circle(Vector2(78, 52), 17, dark)
			draw_circle(Vector2(78, 52), 10, acc)
			draw_rect(Rect2(144, 23, 33, 26), acc)
			draw_rect(Rect2(146, 28, 31, 16), dark)
			draw_rect(Rect2(82, 12, 24, 6), acc)
		"rail":
			draw_rect(Rect2(44, 30, 98, 10), body)
			draw_rect(Rect2(140, 27, 34, 16), body)
			draw_rect(Rect2(68, 22, 52, 4), acc)
			draw_rect(Rect2(104, 38, 11, 23), dark)
			draw_rect(Rect2(72, 25, 4, 18), acc)
			draw_rect(Rect2(112, 25, 4, 18), acc)
			draw_line(Vector2(172, 27), Vector2(191, 20), acc, 5)
			draw_line(Vector2(172, 40), Vector2(191, 47), acc, 5)
			draw_circle(Vector2(174, 34), 5, acc)
		_:
			draw_rect(Rect2(40, 26, 120, 22), body)
	draw_circle(Vector2(192, 34), 3.5, acc)


func _draw_shadow() -> void:
	var shadow := Color(0.08, 0.17, 0.16, 0.12)
	draw_rect(Rect2(44, 41, 118, 25), shadow)
