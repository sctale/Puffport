class_name PuffLevelGeometry
extends RefCounted

# 2.5D 斜俯视地面平面：x/y 都是地面坐标，walls 是阻挡矩形。
# 保留 platforms/stairs 空数组，仅用于旧存档/旧测试读取时不会崩。

var platforms: Array[Dictionary] = []
var stairs: Array[Dictionary] = []
var walls: Array[Dictionary] = []
var blockers: Array[Dictionary] = []
var zones: Array = []
var map_width := 72.0
var map_height := 52.0
var length := 72.0
var spawn := Vector2(10.0, 15.0)
var gate := {}
var bot_route_core: Array[Vector2] = []
var bot_route_gate: Array[Vector2] = []


func _init(level_data: Dictionary) -> void:
	map_width = float(level_data.get("width", level_data.get("length", 72.0)))
	map_height = float(level_data.get("height", 52.0))
	length = map_width
	zones = level_data.get("zones", [])
	var spawn_data: Dictionary = level_data.get("spawn", {})
	spawn = Vector2(float(spawn_data.get("x", 10.0)), float(spawn_data.get("y", 15.0)))
	gate = (level_data.get("return_gate", {}) as Dictionary).duplicate(true)
	bot_route_core = _parse_route(level_data.get("bot_route_core", []))
	bot_route_gate = _parse_route(level_data.get("bot_route_gate", []))
	for raw in level_data.get("walls", []):
		var w: Dictionary = raw.duplicate(true)
		var x0 := float(w.get("x0", 0.0))
		var y0 := float(w.get("y0", 0.0))
		var x1 := float(w.get("x1", x0))
		var y1 := float(w.get("y1", y0))
		w["rect"] = Rect2(x0, y0, maxf(0.01, x1 - x0), maxf(0.01, y1 - y0))
		w["height"] = float(w.get("height", 1.7))
		w["kind"] = str(w.get("kind", "wall"))
		walls.append(w)
		blockers.append(w)


func _parse_route(raw: Array) -> Array[Vector2]:
	var route: Array[Vector2] = []
	for entry in raw:
		if entry is Array and (entry as Array).size() >= 2:
			route.append(Vector2(float(entry[0]), float(entry[1])))
		elif entry is Dictionary:
			route.append(Vector2(float(entry.get("x", 0.0)), float(entry.get("y", 0.0))))
	return route


func zone_at(point: Vector2) -> Dictionary:
	for zone in zones:
		if point.x >= float(zone.get("x0", 0.0)) and point.x <= float(zone.get("x1", map_width)) \
			and point.y >= float(zone.get("y0", 0.0)) and point.y <= float(zone.get("y1", map_height)):
			return zone
	return zones[zones.size() - 1] if not zones.is_empty() else {}


func map_rect() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(map_width, map_height))


func clamp_center(point: Vector2, margin: float = 0.4) -> Vector2:
	return Vector2(
		clampf(point.x, margin, map_width - margin),
		clampf(point.y, margin, map_height - margin)
	)


func point_blocked(point: Vector2, min_height: float = 0.0) -> bool:
	for blocker in blockers:
		if float(blocker.get("height", 1.7)) < min_height:
			continue
		if (blocker["rect"] as Rect2).has_point(point):
			return true
	return false


func rect_blocked(rect: Rect2, min_height: float = 0.0) -> Dictionary:
	for blocker in blockers:
		if float(blocker.get("height", 1.7)) < min_height:
			continue
		if rect.intersects(blocker["rect"]):
			return blocker
	return {}


func resolve_rect_move(rect: Rect2, delta: Vector2, min_height: float = 0.0) -> Vector2:
	# 分轴推回，rect 是左上角+尺寸；返回实际位移。
	var origin := rect.position
	var target := origin + Vector2(delta.x, 0.0)
	target.x = clampf(target.x, 0.0, map_width - rect.size.x)
	var test := Rect2(target, rect.size)
	for blocker in blockers:
		if float(blocker.get("height", 1.7)) < min_height:
			continue
		var wr: Rect2 = blocker["rect"]
		if not test.intersects(wr):
			continue
		if delta.x > 0.0:
			target.x = minf(target.x, wr.position.x - rect.size.x)
		elif delta.x < 0.0:
			target.x = maxf(target.x, wr.end.x)
		test.position.x = target.x
	var target_y := origin.y + delta.y
	target_y = clampf(target_y, 0.0, map_height - rect.size.y)
	test = Rect2(Vector2(target.x, target_y), rect.size)
	for blocker in blockers:
		if float(blocker.get("height", 1.7)) < min_height:
			continue
		var wr: Rect2 = blocker["rect"]
		if not test.intersects(wr):
			continue
		if delta.y > 0.0:
			target_y = minf(target_y, wr.position.y - rect.size.y)
		elif delta.y < 0.0:
			target_y = maxf(target_y, wr.end.y)
		test.position.y = target_y
	return Vector2(target.x, target_y) - origin


func segment_rect_t(a: Vector2, b: Vector2, rect: Rect2) -> float:
	# slab 法，返回进入 t（0..1）；不相交返回 -1。
	var d := b - a
	var tmin := 0.0
	var tmax := 1.0
	for axis in 2:
		var origin := a.x if axis == 0 else a.y
		var delta := d.x if axis == 0 else d.y
		var lo := rect.position.x if axis == 0 else rect.position.y
		var hi := lo + (rect.size.x if axis == 0 else rect.size.y)
		if absf(delta) < 0.000001:
			if origin < lo or origin > hi:
				return -1.0
		else:
			var inv := 1.0 / delta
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


func segment_block_t(a: Vector2, b: Vector2, min_height: float = 1.1) -> float:
	var best := 2.0
	for blocker in blockers:
		if float(blocker.get("height", 1.7)) < min_height:
			continue
		var t := segment_rect_t(a, b, blocker["rect"] as Rect2)
		if t >= 0.0 and t < best:
			best = t
	return best


func has_line_of_sight(a: Vector2, b: Vector2, min_height: float = 1.1) -> bool:
	return segment_block_t(a, b, min_height) >= 1.0
