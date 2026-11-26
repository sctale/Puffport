class_name PuffRunHud
extends Control

signal pause_pressed
signal back_pressed
signal fire_changed(held)
signal jump_pressed
signal switch_pressed
signal tool_pressed

var sim: PuffRunSim
var world: PuffWorldView
var font: Font
var font_bold: Font
var enabled := false
var paused := false
var bag_open := false
var range_mode := false
var move_value := 0.0
var move_vector := Vector2.ZERO

var fire_touch := false
var fire_effective := false
var fire_finger := -1
var joy_finger := -1
var joy_active := false
var joy_center := Vector2.ZERO
var joy_knob := Vector2.ZERO
var joy_radius := 88.0

var weapon_icon: PuffWeaponIcon
var last_weapon_id := ""
var toast_text := ""
var toast_color := "#FFF3D6"
var toast_time := 0.0
var _style_dark: StyleBoxFlat
var _style_cream: StyleBoxFlat
var _style_coral: StyleBoxFlat
var _style_toast: StyleBoxFlat
var _style_map: StyleBoxFlat
var _style_objective: StyleBoxFlat
var _style_pursuit: StyleBoxFlat
var _style_pursuit_urgent: StyleBoxFlat
var _style_bag: StyleBoxFlat
var _style_slot_empty: StyleBoxFlat
var _slot_style_cache: Dictionary = {}
var _safe := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
var _range_back_rect := Rect2()
var _pause_center := Vector2.ZERO
var _pause_radius := 30.0
var _pulse := 0.0


func _ready() -> void:
	font = PuffTheme.font()
	font_bold = PuffTheme.font_bold()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_bottom = 1.0
	_style_dark = PuffTheme.stylebox("163E3B", "", 0, 24, true, 0)
	_style_cream = PuffTheme.stylebox("#FFF7E4", "", 0, 20, true, 0)
	_style_coral = PuffTheme.stylebox("#E47A68", "", 0, 20, true, 0)
	_style_toast = PuffTheme.stylebox("183F3D", "", 0, 20, true, 0)
	_style_map = PuffTheme.stylebox("173E3B", "315E57", 1, 16, true, 0)
	_style_objective = PuffTheme.stylebox("173E3B", "315E57", 1, 14, false, 0)
	_style_pursuit = PuffTheme.stylebox("3B3526", "#FFC24A", 1, 16, true, 0)
	_style_pursuit_urgent = PuffTheme.stylebox("4A2B23", "#FFC24A", 2, 16, true, 0)
	_style_bag = PuffTheme.stylebox("163E3B", "", 0, 16, false, 0)
	_style_bag.bg_color.a = 0.74
	_style_slot_empty = PuffTheme.stylebox("FFF6E1", "D8C9AC", 1, 7, false, 0)
	_style_toast.shadow_size = 5
	weapon_icon = PuffWeaponIcon.new()
	weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weapon_icon.custom_minimum_size = Vector2(150, 46)
	weapon_icon.size = Vector2(150, 46)
	add_child(weapon_icon)
	resized.connect(_on_resized)
	_on_resized()


func _on_resized() -> void:
	_safe = PuffPlatformInfo.safe_insets(size)
	queue_redraw()


func attach(run_sim: PuffRunSim, run_world: PuffWorldView) -> void:
	sim = run_sim
	world = run_world
	last_weapon_id = ""
	toast_time = 0.0
	fire_touch = false
	fire_effective = false
	fire_finger = -1
	joy_finger = -1
	joy_active = false
	move_value = 0.0
	move_vector = Vector2.ZERO
	queue_redraw()


func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled:
		_release_all()
	queue_redraw()


func set_paused(value: bool) -> void:
	paused = value
	if paused:
		_release_all()
	queue_redraw()


func set_bag_open(value: bool) -> void:
	bag_open = value
	if bag_open:
		_release_all()
	queue_redraw()


func set_range_mode(value: bool) -> void:
	range_mode = value
	queue_redraw()


func _release_all() -> void:
	if fire_effective:
		fire_effective = false
		fire_changed.emit(false)
	fire_touch = false
	fire_finger = -1
	joy_active = false
	joy_finger = -1
	move_value = 0.0
	move_vector = Vector2.ZERO
	queue_redraw()


func push_toast(text: String, color: String = "#FFF3D6", duration: float = 3.4) -> void:
	toast_text = text
	toast_color = color
	toast_time = duration
	queue_redraw()


func _process(delta: float) -> void:
	if sim == null:
		return
	_pulse += delta
	toast_time = maxf(0.0, toast_time - delta)
	# 自动换枪后同步 HUD 里的枪械剪影。
	var weapon := sim.current_stats()
	var weapon_id := str(weapon.get("id", ""))
	if weapon_id != last_weapon_id:
		last_weapon_id = weapon_id
		weapon_icon.set_weapon(weapon)
	if enabled and not paused and not bag_open:
		var keyboard_move := _keyboard_vector(
			Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP),
			Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN),
			Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT),
			Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
		)
		if not joy_active:
			move_vector = keyboard_move
			move_value = move_vector.x
		var key_fire := Input.is_key_pressed(KEY_J)
		var wants_fire := fire_touch or key_fire
		if wants_fire != fire_effective:
			fire_effective = wants_fire
			fire_changed.emit(fire_effective)
	else:
		if move_vector != Vector2.ZERO:
			move_vector = Vector2.ZERO
			move_value = 0.0
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not enabled or paused or bag_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				pause_pressed.emit()
				get_viewport().set_input_as_handled()
			KEY_SPACE, KEY_K:
				jump_pressed.emit()
				get_viewport().set_input_as_handled()
			KEY_Q:
				switch_pressed.emit()
				get_viewport().set_input_as_handled()
			KEY_E:
				tool_pressed.emit()
				get_viewport().set_input_as_handled()
			KEY_R:
				if sim != null:
					sim.request_reload()
				get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_handle_touch_down(event.position, event.index)
		else:
			_handle_touch_up(event.index)
	elif event is InputEventScreenDrag:
		_handle_drag(event.position, event.index)


func _handle_touch_down(pos: Vector2, finger: int) -> void:
	if range_mode:
		if _range_back_rect.has_point(pos):
			back_pressed.emit()
			get_viewport().set_input_as_handled()
			return
	if _near(pos, _pause_center, _pause_radius + 8.0):
		pause_pressed.emit()
		get_viewport().set_input_as_handled()
		return
	var layout := _button_layout()
	if _near(pos, layout["fire"], layout["fire_r"] + 8.0):
		fire_finger = finger
		fire_touch = true
		get_viewport().set_input_as_handled()
		return
	if _near(pos, layout["jump"], layout["jump_r"] + 10.0):
		jump_pressed.emit()
		get_viewport().set_input_as_handled()
		return
	if _near(pos, layout["switch"], layout["switch_r"] + 10.0):
		switch_pressed.emit()
		get_viewport().set_input_as_handled()
		return
	if _near(pos, layout["tool"], layout["tool_r"] + 10.0):
		tool_pressed.emit()
		get_viewport().set_input_as_handled()
		return
	if joy_finger == -1 and pos.x < size.x * 0.42 and pos.y > size.y * 0.38:
		joy_finger = finger
		joy_active = true
		# 固定轮盘：触摸只决定方向，不把底座搬到手指下面。
		joy_center = _joystick_base()
		joy_radius = _joystick_radius_value()
		var delta := pos - joy_center
		if delta.length() > joy_radius:
			delta = delta.normalized() * joy_radius
		joy_knob = joy_center + delta
		_apply_joystick_delta(delta)
		get_viewport().set_input_as_handled()


func _handle_touch_up(finger: int) -> void:
	if finger == joy_finger:
		joy_finger = -1
		joy_active = false
		move_value = 0.0
		move_vector = Vector2.ZERO
	if finger == fire_finger:
		fire_finger = -1
		fire_touch = false


func _handle_drag(pos: Vector2, finger: int) -> void:
	if finger != joy_finger:
		return
	joy_center = _joystick_base()
	joy_radius = _joystick_radius_value()
	var delta := pos - joy_center
	if delta.length() > joy_radius:
		delta = delta.normalized() * joy_radius
	joy_knob = joy_center + delta
	_apply_joystick_delta(delta)


func _joystick_radius_value() -> float:
	return clampf(size.y * 0.12, 80.0, 118.0)


func _joystick_base() -> Vector2:
	var r := _joystick_radius_value()
	return Vector2(float(_safe.get("left", 0.0)) + r + 30.0, size.y - float(_safe.get("bottom", 0.0)) - r - 34.0)


func _apply_joystick_delta(delta: Vector2) -> void:
	var raw := delta / maxf(1.0, joy_radius)
	var length := raw.length()
	# 和萌兽峡谷一致：超过死区后归一化为全速方向，斜向不会更快。
	if length < 0.12:
		move_vector = Vector2.ZERO
	else:
		move_vector = raw / length
	move_value = move_vector.x


func _keyboard_vector(up: bool, down: bool, left: bool, right: bool) -> Vector2:
	# 屏幕方向上 = 地图 y-；键盘只做调试输入，契约必须和触屏一致。
	var value := Vector2.ZERO
	if left:
		value.x -= 1.0
	if right:
		value.x += 1.0
	if up:
		value.y -= 1.0
	if down:
		value.y += 1.0
	return value.limit_length(1.0)


func _near(pos: Vector2, center: Vector2, radius: float) -> bool:
	return pos.distance_to(center) <= radius


func _button_layout() -> Dictionary:
	var fire_r: float = clampf(minf(size.x, size.y) * 0.095, 58.0, 72.0)
	var fire := Vector2(size.x - _safe.right - fire_r - 34.0, size.y - _safe.bottom - fire_r - 34.0)
	return {
		"fire": fire,
		"fire_r": fire_r,
		"jump": Vector2(fire.x - fire_r - 58.0, fire.y + fire_r * 0.4),
		"jump_r": 43.0,
		"switch": Vector2(fire.x - fire_r - 52.0, fire.y - fire_r * 0.92),
		"switch_r": 35.0,
		"tool": Vector2(fire.x - fire_r - 148.0, fire.y - 12.0),
		"tool_r": 37.0
	}


func _draw() -> void:
	if sim == null:
		return
	_update_layout()
	_draw_weapon_panel()
	if not range_mode:
		_draw_timer()
		_draw_shields()
		_draw_inventory()
		_draw_minimap()
		_draw_pursuit()
	_draw_pause_or_back()
	_draw_aim_reticle()
	_draw_joystick()
	_draw_buttons()
	_draw_toast()
	_draw_range_hint()


func _update_layout() -> void:
	_pause_radius = 28.0
	_pause_center = Vector2(size.x - _safe.right - 46.0, _safe.top + 46.0)
	_range_back_rect = Rect2(_safe.left + 24.0, _safe.top + 22.0, 154.0, 44.0)
	var layout := _button_layout()
	weapon_icon.size = Vector2(134, 38)
	if range_mode:
		weapon_icon.position = Vector2(size.x - float(_safe.get("right", 0.0)) - 396.0, float(_safe.get("top", 0.0)) + 68.0)
	else:
		weapon_icon.position = Vector2(size.x - float(_safe.get("right", 0.0)) - 396.0, size.y - float(_safe.get("bottom", 0.0)) - 330.0)
	weapon_icon.visible = true


func _draw_timer() -> void:
	var rect := Rect2(_safe.left + 24.0, _safe.top + 20.0, 176.0, 62.0)
	var low := sim.time_left <= 30.0
	draw_style_box(_style_coral if low else _style_dark, rect)
	var pulse := 1.0 + sin(_pulse * 4.0) * 0.04 if low else 1.0
	var icon_center := Vector2(rect.position.x + 31.0, rect.position.y + 31.0)
	draw_colored_polygon(PackedVector2Array([
		icon_center + Vector2(-9, -13), icon_center + Vector2(9, -13), icon_center + Vector2(3, -1), icon_center + Vector2(3, 8), icon_center + Vector2(9, 13), icon_center + Vector2(-9, 13), icon_center + Vector2(-3, 8), icon_center + Vector2(-3, -1)
	]), Color("#FFF3D6"))
	var time_color := Color("#FFF3D6")
	draw_string(font_bold, Vector2(rect.position.x + 53.0, rect.position.y + 41.0), PuffTheme.format_time(sim.time_left), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, time_color)
	draw_string(font, Vector2(rect.position.x + 55.0, rect.position.y + 57.0), "返航倒计时", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.88, 0.95, 0.9, 0.82))


func _draw_shields() -> void:
	var count := int(sim.tuning.get("shields", 6))
	var current := int(sim.player["shields"])
	var total_width := count * 36.0
	var start_x := size.x * 0.5 - total_width * 0.5
	var y: float = float(_safe.get("top", 0.0)) + 42.0
	for i in count:
		var center := Vector2(start_x + i * 36.0 + 16.0, y)
		var filled := i < current
		draw_circle(center, 13.0, Color(0.08, 0.19, 0.18, 0.35))
		if filled:
			draw_circle(center, 11.0, PuffTheme.color("#D9FFF0"))
			draw_circle(center + Vector2(-3, -3), 4.0, Color(1, 1, 1, 0.75))
			draw_arc(center, 11.0, 0, TAU, 20, PuffTheme.color("#5BC0BE"), 2.0)
		else:
			draw_arc(center, 10.5, 0, TAU, 20, Color(1, 1, 1, 0.22), 2.0)
	# 目标胶囊：给出二维距离和方向，俯视地图也能找到核心/返航门。
	var objective := "能量核心 已拿到"
	var has_core := sim.inventory.has_core() or sim.partner_inventory.has_core()
	if has_core:
		var gate: Dictionary = sim.level_data.get("return_gate", {})
		var gate_pos := Vector2(float(gate.get("x", 6.0)), float(gate.get("y", 10.0)))
		var pv := Vector2(float(sim.player["x"]), float(sim.player["y"]))
		var gd := gate_pos - pv
		if sim.gate_inside:
			objective = "返航门 · 站住别动"
		else:
			objective = "返航门 %d 米 %s" % [int(round(gd.length())), _map_arrow(gd)]
	else:
		var core_pos := Vector2(58.0, 41.0)
		for entry in sim.loot:
			if str(entry.get("item", "")) == "core":
				core_pos = Vector2(float(entry.get("x", core_pos.x)), float(entry.get("y", core_pos.y)))
				break
		var delta := core_pos - Vector2(float(sim.player["x"]), float(sim.player["y"]))
		objective = "核心 %d 米 %s" % [int(round(delta.length())), _map_arrow(delta)]
	var chip_rect := Rect2(size.x * 0.5 - 132.0, y + 25.0, 264.0, 30.0)
	draw_style_box(_style_objective, chip_rect)
	draw_string(font_bold, Vector2(chip_rect.position.x + 16.0, chip_rect.position.y + 21.0), objective, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.87, 0.96, 0.9, 0.98))
	if has_core and sim.gate_inside:
		var gp := sim.gate_hold / maxf(0.001, float(sim.tuning.get("extract_hold", 2.5)))
		draw_rect(Rect2(chip_rect.position.x + 12.0, chip_rect.end.y + 3.0, chip_rect.size.x - 24.0, 4.0), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(chip_rect.position.x + 12.0, chip_rect.end.y + 3.0, (chip_rect.size.x - 24.0) * clampf(gp, 0.0, 1.0), 4.0), PuffTheme.color("#9EE7D6"))


func _draw_minimap() -> void:
	var map_w := float(sim.level_data.get("width", 72.0))
	var map_h := float(sim.level_data.get("height", 52.0))
	var pw := 174.0
	var ph := 132.0
	var px := size.x - float(_safe.get("right", 0.0)) - pw - 24.0
	var py := float(_safe.get("top", 0.0)) + 80.0
	draw_style_box(_style_map, Rect2(px, py, pw, ph))
	var area := Rect2(px + 10.0, py + 28.0, pw - 20.0, ph - 38.0)
	var sc := minf(area.size.x / map_w, area.size.y / map_h)
	var ox := area.position.x + (area.size.x - map_w * sc) * 0.5
	var oy := area.position.y + (area.size.y - map_h * sc) * 0.5
	var map_rect := Rect2(ox, oy, map_w * sc, map_h * sc)
	draw_rect(map_rect, Color(0.05, 0.12, 0.12, 0.72))
	for zone in sim.level_data.get("zones", []):
		var zr := Rect2(
			ox + float(zone.get("x0", 0.0)) * sc,
			oy + float(zone.get("y0", 0.0)) * sc,
			(float(zone.get("x1", 0.0)) - float(zone.get("x0", 0.0))) * sc,
			(float(zone.get("y1", 0.0)) - float(zone.get("y0", 0.0))) * sc
		)
		var col := PuffTheme.color(str(zone.get("ground", "#6F9E7A")))
		col.a = 0.58
		draw_rect(zr, col)
	for wall in sim.level_data.get("walls", []):
		var wr := Rect2(
			ox + float(wall.get("x0", 0.0)) * sc,
			oy + float(wall.get("y0", 0.0)) * sc,
			maxf(1.0, (float(wall.get("x1", 0.0)) - float(wall.get("x0", 0.0))) * sc),
			maxf(1.0, (float(wall.get("y1", 0.0)) - float(wall.get("y0", 0.0))) * sc)
		)
		draw_rect(wr, Color(0.83, 0.93, 0.82, 0.34) if str(wall.get("kind", "wall")) == "glass" else Color(0.88, 0.78, 0.58, 0.62))
	# 核心与返航门
	var core_pos := Vector2(58.0, 41.0)
	for entry in sim.loot:
		if str(entry.get("item", "")) == "core":
			core_pos = Vector2(float(entry.get("x", core_pos.x)), float(entry.get("y", core_pos.y)))
			break
	var core_screen := Vector2(ox + core_pos.x * sc, oy + core_pos.y * sc)
	var has_core := sim.inventory.has_core() or sim.partner_inventory.has_core()
	if not has_core:
		var r := 4.0 + sin(_pulse * 4.0) * 0.8
		draw_colored_polygon(PackedVector2Array([core_screen + Vector2(0, -r), core_screen + Vector2(r, 0), core_screen + Vector2(0, r), core_screen + Vector2(-r, 0)]), Color("#FFC24A"))
	else:
		draw_circle(core_screen, 2.2, Color(0.9, 0.85, 0.55, 0.55))
	var gate: Dictionary = sim.level_data.get("return_gate", {})
	var gate_screen := Vector2(ox + float(gate.get("x", 6.0)) * sc, oy + float(gate.get("y", 8.0)) * sc)
	draw_circle(gate_screen, 5.4, Color(0.25, 0.78, 0.68, 0.38))
	draw_circle(gate_screen, 3.2, Color("#8FF5CF"))
	# 玩家
	var pv := Vector2(float(sim.player["x"]), float(sim.player["y"]))
	var player_screen := Vector2(ox + pv.x * sc, oy + pv.y * sc)
	draw_circle(player_screen, 4.6, Color(0.08, 0.18, 0.17, 0.9))
	draw_circle(player_screen, 3.3, Color("#FFF3D6"))
	var zone := sim.geometry.zone_at(pv)
	draw_string(font_bold, Vector2(px + 12.0, py + 19.0), str(zone.get("name", "回收港")), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.91, 0.97, 0.88, 0.98))
	draw_rect(Rect2(px + 10.0, py + ph - 8.0, pw - 20.0, 2.0), Color(1, 1, 1, 0.08))


func _draw_pursuit() -> void:
	if sim == null or not sim.pursuit_active:
		return
	var top: float = float(_safe.get("top", 0.0)) + 102.0
	var rect := Rect2(size.x * 0.5 - 160.0, top, 320.0, 48.0)
	var urgent := float(sim.pursuit_time) <= 8.0
	var pulse := 0.5 + 0.5 * sin(_pulse * 7.0)
	var bg := _style_pursuit_urgent if urgent else _style_pursuit
	if urgent:
		_style_pursuit_urgent.border_color = Color("#FFC24A").lerp(Color("#F06B52"), pulse * 0.55)
	draw_style_box(bg, rect)
	# 警示菱形
	var icon_center := Vector2(rect.position.x + 25.0, rect.position.y + 24.0)
	draw_colored_polygon(PackedVector2Array([
		icon_center + Vector2(0, -12), icon_center + Vector2(12, 0),
		icon_center + Vector2(0, 12), icon_center + Vector2(-12, 0)
	]), Color("#FFC24A"))
	draw_string(font_bold, icon_center + Vector2(-4.0, 6.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#3B2A20"))
	draw_string(font_bold, Vector2(rect.position.x + 45.0, rect.position.y + 22.0), "回收巨像醒了", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#FFE8B8"))
	draw_string(font, Vector2(rect.position.x + 45.0, rect.position.y + 40.0), "快回左上码头返航门", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.94, 0.9, 0.78, 0.88))
	draw_string(font_bold, Vector2(rect.position.x + rect.size.x - 102.0, rect.position.y + 27.0), PuffTheme.format_time(float(sim.pursuit_time)), HORIZONTAL_ALIGNMENT_RIGHT, 78.0, 19, Color("#FFF3D6") if not urgent else Color("#FFB08B"))
	var bar := Rect2(rect.position.x + 16.0, rect.end.y - 7.0, rect.size.x - 32.0, 3.0)
	draw_rect(bar, Color(1, 1, 1, 0.16))
	var progress := clampf(float(sim.pursuit_time) / maxf(0.001, float(sim.pursuit_duration)), 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * progress, bar.size.y)), Color("#FFC24A") if not urgent else Color("#FF8E6B"))


func _map_arrow(delta: Vector2) -> String:
	if absf(delta.y) <= 1.2:
		return "→" if delta.x >= 0.0 else "←"
	if absf(delta.x) <= 2.0:
		return "↓" if delta.y >= 0.0 else "↑"
	if delta.y >= 0.0:
		return "↘" if delta.x >= 0.0 else "↙"
	return "↗" if delta.x >= 0.0 else "↖"


func _draw_inventory() -> void:
	var start := Vector2(float(_safe.get("left", 0.0)) + 26.0, float(_safe.get("top", 0.0)) + 104.0)
	var slot_w := 31.0
	var gap := 4.0
	var group_gap := 13.0
	var slots_y := start.y + 18.0
	draw_style_box(_style_bag, Rect2(start.x - 10.0, start.y - 17.0, 349.0, 72.0))
	draw_string(font_bold, start, "回收背包", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.96, 1.0, 0.94, 1.0))
	_draw_inventory_group(sim.inventory, Vector2(start.x, slots_y), 6, slot_w, gap)
	var partner_x := start.x + 6 * (slot_w + gap) + group_gap
	draw_string(font_bold, Vector2(partner_x, start.y), "豆豆 %d/2" % sim.partner_inventory.used_slots(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.96, 1.0, 0.94, 1.0))
	_draw_inventory_group(sim.partner_inventory, Vector2(partner_x, slots_y), 2, slot_w, gap)


func _draw_inventory_group(inv: PuffInventory, origin: Vector2, slot_count: int, slot_w: float, gap: float) -> void:
	for i in slot_count:
		var rect := Rect2(origin.x + i * (slot_w + gap), origin.y, slot_w, 28.0)
		draw_style_box(_style_slot_empty, rect)
	var cursor := 0
	for item in inv.items:
		var slots := maxi(1, int(item.get("slots", 1)))
		var color := PuffTheme.color(str(item.get("color", "#FFD166")))
		var width := float(slots) * slot_w + float(slots - 1) * gap
		var rect := Rect2(origin.x + cursor * (slot_w + gap), origin.y + 2.0, width, 24.0)
		draw_style_box(_item_slot_style(color), rect)
		if str(item.get("id", "")) == "core":
			draw_circle(rect.position + rect.size * 0.5, 6.0, Color("#D9FFF0"))
		else:
			draw_circle(rect.position + rect.size * 0.5, 4.5, color.lightened(0.25))
		cursor += slots


func _item_slot_style(color: Color) -> StyleBoxFlat:
	var key := color.to_html()
	if not _slot_style_cache.has(key):
		_slot_style_cache[key] = PuffTheme.stylebox(color.darkened(0.12).to_html(), color.lightened(0.25).to_html(), 2, 7, false, 0)
	return _slot_style_cache[key] as StyleBoxFlat


func _draw_weapon_panel() -> void:
	var panel: Rect2
	if range_mode:
		panel = Rect2(size.x - float(_safe.get("right", 0.0)) - 410.0, float(_safe.get("top", 0.0)) + 20.0, 380.0, 136.0)
	else:
		panel = Rect2(size.x - float(_safe.get("right", 0.0)) - 360.0, size.y - float(_safe.get("bottom", 0.0)) - 350.0, 330.0, 116.0)
	draw_style_box(_style_dark, panel)
	weapon_icon.position = Vector2(panel.position.x + 14.0, panel.position.y + 62.0)
	weapon_icon.size = Vector2(164, 48)
	var state := sim.current_weapon_state()
	var stats: Dictionary = sim.current_stats()
	var ammo := "%d / %s" % [int(state["mag"]), "∞" if int(state["reserve"]) < 0 else str(int(state["reserve"]))]
	var weapon_name := str(stats.get("name", ""))
	var class_label := str(stats.get("class", ""))
	draw_string(font_bold, panel.position + Vector2(16, 31), weapon_name, HORIZONTAL_ALIGNMENT_LEFT, 250, 24, Color("#FFF3D6"))
	draw_string(font, panel.position + Vector2(16, 52), class_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.74, 0.88, 0.84, 0.9))
	draw_string(font_bold, panel.position + Vector2(panel.size.x - 168, 33), ammo, HORIZONTAL_ALIGNMENT_RIGHT, 152, 24, Color("#FFD166"))
	weapon_icon.position = Vector2(panel.position.x + 14.0, panel.position.y + 64.0)
	if sim.is_reloading():
		var p := sim.reload_progress()
		var bar := Rect2(panel.position.x + 190.0, panel.position.y + 68.0, 168.0, 7.0)
		draw_rect(bar, Color(1, 1, 1, 0.15))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * p, bar.size.y)), PuffTheme.color("#FFD166"))
		draw_string(font, panel.position + Vector2(190, 96), "换弹中", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.9, 0.95, 0.88))
	else:
		draw_string(font, panel.position + Vector2(190, 85), "空仓自动换弹", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.72, 0.83, 0.8))
	if not range_mode:
		var other: Dictionary = sim.weapon_states[1 - sim.current_weapon]["stats"]
		draw_string(font, panel.position + Vector2(190, 116), "副 " + str(other.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, 176, 15, Color(0.82, 0.9, 0.85))
	else:
		draw_string(font, panel.position + Vector2(190, 116), "试射弹药无限", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.82, 0.9, 0.85))


func _draw_gate_status() -> void:
	var gate: Dictionary = sim.level_data.get("return_gate", {})
	var gate_pos := Vector2(float(gate.get("x", 999.0)), float(gate.get("y", 10.0)))
	var dist := Vector2(float(sim.player["x"]), float(sim.player["y"])).distance_to(gate_pos)
	if dist > 15.0:
		return
	var has_core: bool = sim.inventory.has_core() or sim.partner_inventory.has_core()
	var rect := Rect2(size.x * 0.5 - 150.0, _safe.top + 86.0, 300.0, 58.0)
	draw_style_box(_style_dark, rect)
	if has_core:
		var p := sim.gate_hold / maxf(0.001, float(sim.tuning.get("extract_hold", 2.5)))
		draw_string(font_bold, rect.position + Vector2(18, 24), "返航门 · 站进去别动", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#FFF3D6"))
		var bar := Rect2(rect.position.x + 18.0, rect.position.y + 36.0, rect.size.x - 36.0, 7.0)
		draw_rect(bar, Color(1, 1, 1, 0.16))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(p, 0.0, 1.0), bar.size.y)), PuffTheme.color("#9EE7D6"))
	else:
		draw_string(font_bold, rect.position + Vector2(18, 23), "还差 1 枚能量核心", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#FFD166"))
		draw_string(font, rect.position + Vector2(18, 42), "在右下方回收塔的最里间", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.82, 0.9, 0.85))


func _draw_pause_or_back() -> void:
	if range_mode:
		draw_style_box(_style_cream, _range_back_rect)
		draw_string(font_bold, _range_back_rect.position + Vector2(18, 28), "‹  返回准备", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, PuffTheme.color(PuffTheme.INK))
		return
	draw_circle(_pause_center, _pause_radius + 5.0, Color(0.07, 0.17, 0.16, 0.28))
	draw_circle(_pause_center, _pause_radius, Color(0.07, 0.17, 0.16, 0.86))
	draw_rect(Rect2(_pause_center + Vector2(-9, -11), Vector2(7, 22)), Color("#FFF3D6"))
	draw_rect(Rect2(_pause_center + Vector2(3, -11), Vector2(7, 22)), Color("#FFF3D6"))


func _draw_aim_reticle() -> void:
	var target := str(sim.player.get("aim_target", ""))
	if target == "" or world == null:
		return
	var screen := world.screen_position_of(Vector2(float(sim.player["aim_x"]), float(sim.player["aim_y"])))
	if screen.x < -40 or screen.y < -40 or screen.x > size.x + 40 or screen.y > size.y + 40:
		return
	var color := Color("#FFF3D6")
	var accent := Color("#FFD166")
	draw_circle(screen, 18.0, Color(0.08, 0.18, 0.17, 0.15))
	draw_arc(screen, 22.0, 0, TAU, 32, Color(0.96, 0.99, 0.92, 0.55), 1.5)
	for angle in [0.0, PI * 0.5, PI, PI * 1.5]:
		var dir := Vector2(cos(angle), sin(angle))
		var a := screen + dir * 26.0
		var b := screen + dir * 34.0
		draw_line(a, b, color, 2.2)
	draw_circle(screen, 2.3, accent)


func _draw_joystick() -> void:
	var base := _joystick_base()
	var radius := _joystick_radius_value()
	draw_circle(base, radius + 8.0, Color(0.06, 0.16, 0.15, 0.22 if not joy_active else 0.32))
	draw_circle(base, radius, Color(0.10, 0.26, 0.24, 0.55 if not joy_active else 0.7))
	draw_arc(base, radius - 2.0, 0, TAU, 48, Color(0.61, 0.9, 0.83, 0.36 if not joy_active else 0.72), 3.0)
	var knob := joy_knob if joy_active else base + move_vector * 48.0
	draw_circle(knob, 35.0, Color(0.95, 1.0, 0.91, 0.78))
	draw_circle(knob, 27.0, PuffTheme.color("#9EE7D6"))
	draw_circle(knob + Vector2(-7, -7), 8.0, Color(1, 1, 1, 0.38))
	for i in 4:
		var angle := TAU * float(i) / 4.0
		var dir := Vector2(cos(angle), sin(angle))
		var center := base + dir * (radius - 13.0)
		var perp := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([center + dir * 6.0, center - dir * 3.0 + perp * 5.0, center - dir * 3.0 - perp * 5.0]), Color(0.85, 0.98, 0.9, 0.45))
	if not joy_active:
		draw_string(font, base + Vector2(-radius * 0.62, -radius - 14.0), "上下左右移动", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.16, 0.3, 0.28, 0.72))


func _draw_buttons() -> void:
	var layout := _button_layout()
	var weapon_color := PuffTheme.color(str(sim.current_stats().get("color", "#FFB870")))
	# 开火
	_draw_round_button(layout["fire"], layout["fire_r"], weapon_color, "开火", 30, PuffTheme.INK, fire_touch or fire_effective)
	var charge := sim.charge_ratio()
	if charge > 0.01:
		draw_arc(layout["fire"], layout["fire_r"] + 10.0, -PI * 0.5, -PI * 0.5 + TAU * charge, 40, Color("#FFF3D6"), 5.0)
	# 冲刺（沿用原跳跃键位）
	var dash_cd := clampf(float(sim.player.get("dash_cd", 0.0)) / maxf(0.01, float(sim.tuning.get("dash_cooldown", 1.1))), 0.0, 1.0)
	_draw_round_button(layout["jump"], layout["jump_r"], PuffTheme.color("#9EE7D6"), "冲", 23, PuffTheme.INK, false)
	draw_colored_polygon(PackedVector2Array([
		layout["jump"] + Vector2(-15, -4), layout["jump"] + Vector2(-3, -14), layout["jump"] + Vector2(-3, -7),
		layout["jump"] + Vector2(13, -7), layout["jump"] + Vector2(13, 1), layout["jump"] + Vector2(-3, 1),
		layout["jump"] + Vector2(-3, 8)
	]), PuffTheme.color(PuffTheme.INK))
	if dash_cd > 0.0:
		draw_arc(layout["jump"], layout["jump_r"] + 6.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - dash_cd), 32, Color(1, 1, 1, 0.5), 3.0)
	# 切枪
	_draw_round_button(layout["switch"], layout["switch_r"], PuffTheme.color("#FFF3D6"), "换", 20, PuffTheme.INK, false)
	# 工具
	var tool := sim.current_tool()
	var tool_color := PuffTheme.color(str(tool.get("color", "#FFD166")))
	_draw_round_button(layout["tool"], layout["tool_r"], tool_color, str(tool.get("short", "工具")), 19, PuffTheme.INK, false)
	var tool_cd := 0.0
	if sim.tool_cooldown > 0.0:
		tool_cd = sim.tool_cooldown / maxf(0.1, float(tool.get("cooldown", 6.0)))
		draw_arc(layout["tool"], layout["tool_r"] + 6.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - tool_cd), 32, Color(1, 1, 1, 0.55), 3.0)


func _draw_round_button(center: Vector2, radius: float, fill: Color, text: String, font_size: int, ink: Color, pressed: bool) -> void:
	var rr := radius - (4.0 if pressed else 0.0)
	draw_circle(center + Vector2(0, 5), radius + 3.0, Color(0.05, 0.14, 0.13, 0.25))
	draw_circle(center, radius + 2.0, Color(0.08, 0.18, 0.17, 0.75))
	draw_circle(center, rr, fill)
	draw_arc(center, rr - 2.0, 0, TAU, 42, fill.lightened(0.22), 2.0)
	draw_string(font_bold, center + Vector2(-font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * 0.5, 8.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)


func _draw_toast() -> void:
	if toast_time <= 0.0 or toast_text == "":
		return
	var max_width := minf(size.x - 48.0, 820.0)
	var width := minf(max_width, font_bold.get_string_size(toast_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 64.0)
	var pos := Vector2(size.x * 0.5 - width * 0.5, float(_safe.get("top", 0.0)) + 154.0)
	draw_style_box(_style_toast, Rect2(pos, Vector2(width, 52.0)))
	draw_string(font_bold, pos + Vector2(24, 33), toast_text, HORIZONTAL_ALIGNMENT_LEFT, width - 40.0, 21, PuffTheme.color(toast_color))


func _draw_range_hint() -> void:
	if not range_mode:
		return
	var text := "自由试射 · 不消耗物资 · 按住开火"
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 42.0
	var pos := Vector2(size.x * 0.5 - width * 0.5, _safe.top + 24.0)
	draw_style_box(_style_dark, Rect2(pos, Vector2(width, 38.0)))
	draw_string(font, pos + Vector2(21, 25), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#FFF3D6"))
