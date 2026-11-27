class_name PuffWeaponIcon
extends Control

# 8 把原创枪械的 2D 剪影。统一：深色描边 + 主色枪身 + 强调色枪口 + 小罐/叶片记忆点。
# 只用于 UI 图标，不参与 3D 逻辑。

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
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(size.x / 200.0, size.y / 70.0))
	var body := PuffTheme.color(color)
	var acc := PuffTheme.color(accent)
	var ink := Color("#1D383F")
	var metal := Color("#4B6268")
	var cream := PuffTheme.color("#FFF3D6")
	# 底影
	draw_rect(Rect2(26, 47, 148, 12), Color(0.06, 0.14, 0.14, 0.13))
	match weapon_id:
		"pistol":
			_outlined_rect(Rect2(76, 23, 62, 19), body, ink, 3)
			_outlined_rect(Rect2(92, 17, 25, 6), metal, ink, 2)
			_outlined_rect(Rect2(134, 28, 30, 9), acc, ink, 2)
			_grip(Vector2(86, 41), Vector2(104, 41), Vector2(98, 62), Vector2(80, 59), metal, ink)
			_canister(Vector2(67, 35), 10.0, acc, ink)
			_muzzle(Vector2(166, 32), acc)
			draw_line(Vector2(84, 30), Vector2(126, 30), cream, 2)
		"smg":
			_outlined_rect(Rect2(22, 27, 28, 16), body, ink, 3)
			_outlined_rect(Rect2(46, 21, 82, 26), body, ink, 3)
			_outlined_rect(Rect2(126, 27, 35, 11), acc, ink, 2)
			_grip(Vector2(62, 44), Vector2(80, 44), Vector2(76, 63), Vector2(58, 60), metal, ink)
			_outlined_rect(Rect2(84, 45, 15, 21), metal, ink, 2)
			_outlined_rect(Rect2(100, 15, 22, 6), metal, ink, 2)
			_canister(Vector2(52, 31), 7.0, acc, ink)
			draw_colored_polygon(PackedVector2Array([Vector2(24, 31), Vector2(12, 23), Vector2(10, 39), Vector2(24, 40)]), ink)
			_muzzle(Vector2(163, 32), acc)
		"rifle":
			_outlined_rect(Rect2(16, 29, 44, 17), body, ink, 3)
			_outlined_rect(Rect2(54, 21, 94, 25), body, ink, 3)
			_outlined_rect(Rect2(146, 28, 39, 10), acc, ink, 2)
			_grip(Vector2(74, 44), Vector2(92, 44), Vector2(88, 64), Vector2(70, 61), metal, ink)
			_outlined_rect(Rect2(94, 44, 16, 21), metal, ink, 2)
			_outlined_rect(Rect2(86, 12, 36, 7), metal, ink, 2)
			_outlined_rect(Rect2(94, 9, 14, 5), acc, ink, 2)
			_canister(Vector2(46, 33), 7.0, acc, ink)
			draw_colored_polygon(PackedVector2Array([Vector2(18, 33), Vector2(7, 23), Vector2(12, 45), Vector2(30, 42)]), body)
			draw_line(Vector2(19, 25), Vector2(34, 18), ink, 3)
			_muzzle(Vector2(187, 32), acc)
		"shotgun":
			_outlined_rect(Rect2(16, 28, 42, 18), body, ink, 3)
			_outlined_rect(Rect2(52, 23, 52, 23), body, ink, 3)
			_outlined_rect(Rect2(98, 24, 88, 8), acc, ink, 2)
			_outlined_rect(Rect2(98, 34, 88, 8), acc, ink, 2)
			_outlined_rect(Rect2(92, 42, 38, 9), metal, ink, 2)
			_grip(Vector2(58, 42), Vector2(76, 42), Vector2(72, 62), Vector2(54, 59), metal, ink)
			_canister(Vector2(42, 33), 7.0, acc, ink)
			_muzzle(Vector2(188, 28), acc)
			_muzzle(Vector2(188, 38), acc)
		"marksman":
			_outlined_rect(Rect2(14, 31, 40, 15), body, ink, 3)
			_outlined_rect(Rect2(50, 24, 96, 20), body, ink, 3)
			_outlined_rect(Rect2(142, 29, 50, 7), acc, ink, 2)
			_outlined_rect(Rect2(78, 10, 60, 8), metal, ink, 2)
			_outlined_rect(Rect2(84, 7, 16, 4), acc, ink, 2)
			_outlined_rect(Rect2(94, 43, 13, 19), metal, ink, 2)
			_grip(Vector2(66, 42), Vector2(82, 42), Vector2(78, 62), Vector2(62, 59), metal, ink)
			_canister(Vector2(42, 34), 6.0, acc, ink)
			_outlined_rect(Rect2(184, 26, 14, 13), metal, ink, 2)
			draw_line(Vector2(188, 29), Vector2(194, 29), acc, 2)
			_muzzle(Vector2(199, 32), acc)
		"lmg":
			_outlined_rect(Rect2(14, 27, 36, 20), body, ink, 3)
			_outlined_rect(Rect2(46, 19, 98, 31), body, ink, 3)
			_outlined_rect(Rect2(140, 27, 45, 11), acc, ink, 2)
			_outlined_rect(Rect2(72, 49, 13, 18), metal, ink, 2)
			_outlined_circle(Vector2(98, 52), 18.0, metal, ink, 3.0)
			_outlined_circle(Vector2(98, 52), 10.0, acc, ink, 2.0)
			draw_line(Vector2(50, 46), Vector2(54, 64), ink, 4)
			draw_line(Vector2(64, 46), Vector2(62, 64), ink, 3)
			draw_line(Vector2(166, 47), Vector2(168, 63), ink, 4)
			_outlined_rect(Rect2(126, 13, 24, 6), acc, ink, 2)
			for belt_x in [112.0, 124.0, 136.0]:
				_outlined_circle(Vector2(belt_x, 49), 4.0, acc, ink, 1.0)
			_muzzle(Vector2(187, 32), acc)
		"launcher":
			_outlined_rect(Rect2(20, 28, 34, 18), body, ink, 3)
			_outlined_rect(Rect2(50, 21, 94, 27), body, ink, 3)
			_outlined_rect(Rect2(140, 16, 32, 37), acc, ink, 3)
			_outlined_rect(Rect2(146, 22, 25, 25), metal, ink, 2)
			_outlined_circle(Vector2(82, 52), 16.0, metal, ink, 3.0)
			_outlined_circle(Vector2(82, 52), 9.0, acc, ink, 2.0)
			_outlined_rect(Rect2(76, 11, 28, 7), acc, ink, 2)
			_grip(Vector2(60, 42), Vector2(78, 42), Vector2(74, 62), Vector2(56, 59), metal, ink)
			draw_colored_polygon(PackedVector2Array([Vector2(145, 20), Vector2(133, 8), Vector2(151, 15)]), acc)
			draw_colored_polygon(PackedVector2Array([Vector2(151, 49), Vector2(139, 62), Vector2(157, 53)]), acc)
			_muzzle(Vector2(175, 4), acc)
		"rail":
			_outlined_rect(Rect2(20, 30, 30, 16), body, ink, 3)
			_outlined_rect(Rect2(48, 27, 96, 14), body, ink, 3)
			_outlined_rect(Rect2(142, 20, 44, 6), acc, ink, 2)
			_outlined_rect(Rect2(142, 44, 44, 6), acc, ink, 2)
			for coil_x in [92.0, 108.0, 124.0]:
				_outlined_rect(Rect2(coil_x, 22, 4, 24), acc, ink, 1)
			_outlined_rect(Rect2(106, 41, 11, 22), metal, ink, 2)
			_grip(Vector2(70, 43), Vector2(88, 43), Vector2(84, 63), Vector2(66, 60), metal, ink)
			_outlined_circle(Vector2(60, 34), 7.0, acc, ink, 2.0)
			draw_line(Vector2(168, 22), Vector2(190, 14), acc, 5)
			draw_line(Vector2(168, 44), Vector2(190, 52), acc, 5)
			_muzzle(Vector2(193, 34), acc)
		_:
			_outlined_rect(Rect2(36, 24, 124, 25), body, ink, 3)
	# 统一小叶片标记，让 8 把枪像同一套“泡泡港工具”。
	draw_colored_polygon(PackedVector2Array([Vector2(178, 54), Vector2(190, 49), Vector2(186, 62)]), ink)
	draw_colored_polygon(PackedVector2Array([Vector2(179, 54), Vector2(187, 51), Vector2(184, 59)]), acc)


func _outlined_rect(rect: Rect2, fill: Color, ink: Color, width: float) -> void:
	draw_rect(rect.grow(width), ink)
	draw_rect(rect, fill)


func _outlined_circle(center: Vector2, radius: float, fill: Color, ink: Color, width: float) -> void:
	draw_circle(center, radius + width, ink)
	draw_circle(center, radius, fill)


func _canister(center: Vector2, radius: float, fill: Color, ink: Color) -> void:
	_outlined_circle(center, radius, fill, ink, 2.5)
	draw_circle(center + Vector2(-2, -3), maxf(2.0, radius * 0.32), Color(1, 1, 1, 0.5))


func _muzzle(pos: Vector2, fill: Color) -> void:
	draw_circle(pos, 5.0, Color(0.1, 0.22, 0.22, 0.9))
	draw_circle(pos, 3.0, fill)


func _grip(a: Vector2, b: Vector2, c: Vector2, d: Vector2, fill: Color, ink: Color) -> void:
	var points := PackedVector2Array([a, b, c, d])
	draw_colored_polygon(points, ink)
	var inner := PackedVector2Array([
		a + (b - a).normalized() * 2.0 + Vector2(1, 2),
		b + (a - b).normalized() * 2.0 + Vector2(-1, 2),
		c + Vector2(-1, -2),
		d + Vector2(1, -2)
	])
	draw_colored_polygon(inner, fill)
