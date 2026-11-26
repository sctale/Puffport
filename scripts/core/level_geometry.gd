class_name PuffLevelGeometry
extends RefCounted

var platforms: Array[Dictionary] = []
var stairs: Array[Dictionary] = []
var length := 240.0
var spawn := Vector2(2.2, 0.7)


func _init(level_data: Dictionary) -> void:
	length = float(level_data.get("length", 240.0))
	var spawn_data: Dictionary = level_data.get("spawn", {})
	spawn = Vector2(float(spawn_data.get("x", 2.2)), float(spawn_data.get("y", 0.0)) + 0.7)
	for raw in level_data.get("platforms", []):
		var p: Dictionary = raw.duplicate(true)
		var x0 := float(p["x0"])
		var x1 := float(p["x1"])
		var top := float(p["y"])
		var thickness := float(p.get("thickness", 2.0))
		p["rect"] = Rect2(x0, top - thickness, x1 - x0, thickness)
		platforms.append(p)
	_build_stairs(level_data.get("stairs", []))


func _build_stairs(raw_stairs: Array) -> void:
	for raw in raw_stairs:
		var stair: Dictionary = raw.duplicate(true)
		var x0 := float(stair.get("x0", 0.0))
		var x1 := float(stair.get("x1", x0))
		var h0 := float(stair.get("h0", 0.0))
		var h1 := float(stair.get("h1", h0))
		var step_height := float(stair.get("step_height", 0.22))
		var count := maxi(1, int(ceil(absf(h1 - h0) / maxf(0.08, step_height))))
		var tread := (x1 - x0) / float(count)
		var rise := (h1 - h0) / float(count)
		var base_y := minf(h0, h1) - 0.28
		var step_list: Array[Dictionary] = []
		for i in count:
			var sx0 := x0 + i * tread
			var sx1 := sx0 + tread
			var top := h0 + (i + 1) * rise
			var platform := {
				"id": str(stair.get("id", "stair")) + "_%02d" % i,
				"stair_id": str(stair.get("id", "stair")),
				"x0": sx0,
				"x1": sx1,
				"y": top,
				"thickness": top - base_y,
				"kind": "stair",
				"stair_kind": str(stair.get("kind", "stone")),
				"rect": Rect2(sx0, base_y, sx1 - sx0, top - base_y)
			}
			platforms.append(platform)
			step_list.append({"x0": sx0, "x1": sx1, "top": top, "base": base_y})
		stair["count"] = count
		stair["base_y"] = base_y
		stair["steps"] = step_list
		stairs.append(stair)


func top_at(x: float, feet_y: float, tolerance: float = 0.18) -> float:
	var best := NAN
	for p in platforms:
		if x >= float(p["x0"]) - 0.01 and x <= float(p["x1"]) + 0.01:
			var top := float(p["y"])
			if feet_y >= top - tolerance and (is_nan(best) or top > best):
				best = top
	return best


func highest_platform_below(x: float, y: float) -> Dictionary:
	var result := {}
	var best := -INF
	for p in platforms:
		if x >= float(p["x0"]) and x <= float(p["x1"]):
			if float(p["y"]) <= y + 0.05 and float(p["y"]) > best:
				best = float(p["y"])
				result = p
	return result


func nearest_safe(x: float, y: float) -> Vector2:
	var max_x := length - 1.0
	x = clampf(x, 0.5, max_x)
	var p := highest_platform_below(x, maxf(y, 2.0))
	if not p.is_empty():
		return Vector2(x, float(p["y"]) + 0.71)
	# 找不到平台时寻找最近平台。
	var best_distance := INF
	var best_point := spawn
	for candidate in platforms:
		var center := (float(candidate["x0"]) + float(candidate["x1"])) * 0.5
		var distance := absf(center - x)
		if distance < best_distance:
			best_distance = distance
			best_point = Vector2(clampf(x, float(candidate["x0"]) + 0.4, float(candidate["x1"]) - 0.4), float(candidate["y"]) + 0.71)
	return best_point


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


func segment_block_t(a: Vector2, b: Vector2) -> float:
	var best := 2.0
	for p in platforms:
		var t := segment_rect_t(a, b, p["rect"])
		if t >= 0.0 and t < best:
			best = t
	return best


func has_line_of_sight(a: Vector2, b: Vector2) -> bool:
	return segment_block_t(a, b) >= 1.0


func next_gap_edge(x: float, feet_y: float, tolerance: float = 0.35) -> float:
	var current := {}
	for p in platforms:
		if x >= float(p["x0"]) and x <= float(p["x1"]):
			var top := float(p["y"])
			if absf(feet_y - top) <= tolerance:
				if current.is_empty() or top > float(current["y"]):
					current = p
	if current.is_empty():
		return INF
	return float(current["x1"])
