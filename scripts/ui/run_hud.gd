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
var pursuit_seen := false
var pursuit_alert := 0.0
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
var _a11y_status := ""
var action_buttons: Dictionary = {}


func _ready() -> void:
	font = PuffTheme.font()
	font_bold = PuffTheme.font_bold()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_bottom = 1.0
	_style_dark = PuffTheme.stylebox(PuffDesignTokens.color("overlay").to_html(), "", 0, PuffDesignTokens.radius("lg", 24), true, 0)
	_style_cream = PuffTheme.stylebox(PuffDesignTokens.color("surface").to_html(), "", 0, PuffDesignTokens.radius("lg", 24), true, 0)
	_style_coral = PuffTheme.stylebox(PuffDesignTokens.color("coral_action").to_html(), "", 0, PuffDesignTokens.radius("lg", 24), true, 0)
	_style_toast = PuffTheme.stylebox(PuffDesignTokens.color("overlay").to_html(), "", 0, PuffDesignTokens.radius("lg", 24), true, 0)
	_style_map = PuffTheme.stylebox(PuffDesignTokens.color("overlay").to_html(), PuffDesignTokens.color("success").to_html(), 1, PuffDesignTokens.radius("md", 16), true, 0)
	_style_objective = PuffTheme.stylebox(PuffDesignTokens.color("overlay").to_html(), PuffDesignTokens.color("success").to_html(), 1, PuffDesignTokens.radius("sm", 12), false, 0)
	_style_pursuit = PuffTheme.stylebox(PuffDesignTokens.color("overlay").to_html(), PuffDesignTokens.color("gold_action").to_html(), 1, PuffDesignTokens.radius("md", 16), true, 0)
	_style_pursuit_urgent = PuffTheme.stylebox(PuffDesignTokens.color("danger").to_html(), PuffDesignTokens.color("gold_action").to_html(), 2, PuffDesignTokens.radius("md", 16), true, 0)
	_style_bag = PuffTheme.stylebox(PuffDesignTokens.color("overlay").to_html(), "", 0, PuffDesignTokens.radius("md", 16), false, 0)
	_style_bag.bg_color.a = 0.86
	_style_slot_empty = PuffTheme.stylebox(PuffDesignTokens.color("surface").to_html(), PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("xs", 8), false, 0)
	_style_toast.shadow_size = int(PuffDesignTokens.data().get("elevation", {}).get("shadow_size", 5))
	weapon_icon = PuffWeaponIcon.new()
	weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weapon_icon.custom_minimum_size = Vector2(150, 46)
	weapon_icon.size = Vector2(150, 46)
	add_child(weapon_icon)
	_build_action_buttons()
	accessibility_live = AccessibilityServer.LIVE_POLITE
	resized.connect(_on_resized)
	_on_resized()


func _on_resized() -> void:
	_safe = PuffPlatformInfo.safe_insets(size)
	_update_action_button_layout()
	queue_redraw()


func _build_action_buttons() -> void:
	action_buttons["pause"] = _make_action_button("暂停", "暂停当前回收行动")
	action_buttons["pause"].pressed.connect(func() -> void: pause_pressed.emit())
	action_buttons["back"] = _make_action_button("返回准备", "离开试射台，返回准备页")
	action_buttons["back"].pressed.connect(func() -> void: back_pressed.emit())
	action_buttons["fire"] = _make_action_button("开火", "按住开火，松手停止")
	action_buttons["fire"].button_down.connect(func() -> void: fire_changed.emit(true))
	action_buttons["fire"].button_up.connect(func() -> void: fire_changed.emit(false))
	action_buttons["jump"] = _make_action_button("冲刺", "向移动方向冲刺")
	action_buttons["jump"].pressed.connect(func() -> void: jump_pressed.emit())
	action_buttons["switch"] = _make_action_button("换枪", "切换主武器和副武器")
	action_buttons["switch"].pressed.connect(func() -> void: switch_pressed.emit())
	action_buttons["tool"] = _make_action_button("工具", "使用当前随身工具")
	action_buttons["tool"].pressed.connect(func() -> void: tool_pressed.emit())


func _make_action_button(label: String, description: String) -> Button:
	var button := Button.new()
	button.text = ""
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.custom_minimum_size = Vector2(PuffDesignTokens.touch_min(), PuffDesignTokens.touch_min())
	button.accessibility_name = label
	button.accessibility_description = description
	var empty := StyleBoxFlat.new()
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", empty)
	button.add_theme_stylebox_override("pressed", empty)
	button.add_theme_stylebox_override("disabled", empty)
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.border_color = PuffDesignTokens.color("focus")
	focus.set_border_width_all(4)
	focus.set_corner_radius_all(40)
	button.add_theme_stylebox_override("focus", focus)
	add_child(button)
	return button


func _update_action_button_layout() -> void:
	if action_buttons.is_empty():
		return
	var layout := _button_layout()
	_place_action_button("pause", _pause_center, _pause_radius + 10.0)
	var back_button := action_buttons["back"] as Button
	back_button.position = _range_back_rect.position
	back_button.size = _range_back_rect.size
	_place_action_button("fire", layout["fire"], float(layout["fire_r"]) + 10.0)
	_place_action_button("jump", layout["jump"], float(layout["jump_r"]) + 10.0)
	_place_action_button("switch", layout["switch"], float(layout["switch_r"]) + 10.0)
	_place_action_button("tool", layout["tool"], float(layout["tool_r"]) + 10.0)
	action_buttons["pause"].visible = not range_mode
	action_buttons["back"].visible = range_mode


func _place_action_button(key: String, center: Vector2, radius: float) -> void:
	var button := action_buttons[key] as Button
	var diameter := maxf(PuffDesignTokens.touch_min(), radius * 2.0)
	button.position = center - Vector2(diameter, diameter) * 0.5
	button.size = Vector2(diameter, diameter)


func attach(run_sim: PuffRunSim, run_world: PuffWorldView) -> void:
	sim = run_sim
	world = run_world
	last_weapon_id = ""
	toast_time = 0.0
	pursuit_seen = false
	pursuit_alert = 0.0
	fire_touch = false
	fire_effective = false
	fire_finger = -1
	joy_finger = -1
	joy_active = false
	move_value = 0.0
	move_vector = Vector2.ZERO
	queue_redraw()


func _update_accessibility_status() -> void:
	if sim == null:
		return
	var stats: Dictionary = sim.current_stats()
	var state := sim.current_weapon_state()
	var objective := "返航门" if sim.inventory.has_core() or sim.partner_inventory.has_core() else "能量核心"
	var status := "目标：%s。护盾 %d/%d。当前武器 %s，弹药 %d，备用 %s。背包 %d/%d。" % [
		objective, int(sim.player["shields"]), int(sim.tuning.get("shields", 6)),
		str(stats.get("name", "")), int(state["mag"]), "无限" if int(state["reserve"]) < 0 else str(state["reserve"]),
		sim.inventory.used_slots(), sim.inventory.capacity
	]
	if status != _a11y_status:
		_a11y_status = status
		accessibility_name = status
		accessibility_description = status


func set_enabled(value: bool) -> void:
	enabled = value
	for key in action_buttons:
		var button := action_buttons[key] as Button
		button.disabled = not value
		button.focus_mode = Control.FOCUS_ALL if value else Control.FOCUS_NONE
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
	if not PuffAccessibility.reduced_motion:
		_pulse += delta
	toast_time = maxf(0.0, toast_time - delta)
	if sim.pursuit_active:
		if not pursuit_seen:
			pursuit_seen = true
			pursuit_alert = 2.2
		pursuit_alert = maxf(0.0, pursuit_alert - delta)
	elif pursuit_seen:
		pursuit_seen = false
		pursuit_alert = 0.0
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
	# 与模拟层共用同一死区；超过死区后归一化为全速方向，斜向不会更快。
	var deadzone := float(sim.tuning.get("move_input_deadzone", 0.12)) if sim != null else 0.12
	if length <= deadzone:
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
	var touch := PuffDesignTokens.touch_min()
	var fire_r: float = clampf(minf(size.x, size.y) * 0.095, touch, 72.0)
	var fire := Vector2(size.x - _safe.right - fire_r - 34.0, size.y - _safe.bottom - fire_r - 34.0)
	return {
		"fire": fire,
		"fire_r": fire_r,
		"jump": Vector2(fire.x - fire_r - 60.0, fire.y + fire_r * 0.38),
		"jump_r": maxf(46.0, touch * 0.5),
		"switch": Vector2(fire.x - fire_r - 54.0, fire.y - fire_r * 0.94),
		"switch_r": maxf(38.0, touch * 0.5),
		"tool": Vector2(fire.x - fire_r - 154.0, fire.y - 12.0),
		"tool_r": maxf(40.0, touch * 0.5)
	}


func _draw() -> void:
	if sim == null:
		return
	_update_accessibility_status()
	_update_layout()
	_update_action_accessibility()
	_draw_hit_flash()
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
	_draw_pursuit_pressure()


func _update_layout() -> void:
	_pause_radius = PuffDesignTokens.touch_min() * 0.5
	_pause_center = Vector2(size.x - _safe.right - 46.0, _safe.top + 46.0)
	_range_back_rect = Rect2(_safe.left + 24.0, _safe.top + 18.0, 190.0, PuffDesignTokens.touch_min())
	var layout := _button_layout()
	weapon_icon.size = Vector2(134, 38)
	if range_mode:
		weapon_icon.position = Vector2(size.x - float(_safe.get("right", 0.0)) - 396.0, float(_safe.get("top", 0.0)) + 68.0)
	else:
		weapon_icon.position = Vector2(size.x - float(_safe.get("right", 0.0)) - 396.0, size.y - float(_safe.get("bottom", 0.0)) - 330.0)
	weapon_icon.visible = true
	_update_action_button_layout()


func _update_action_accessibility() -> void:
	if action_buttons.is_empty() or sim == null:
		return
	var state: Dictionary = sim.current_weapon_state()
	var stats: Dictionary = sim.current_stats()
	var fire_desc := "开火，当前弹药 %d" % int(state["mag"])
	if sim.is_reloading():
		fire_desc = "换弹中，进度 %d%%" % int(sim.reload_progress() * 100.0)
	elif sim.charge_ratio() > 0.01:
		fire_desc = "蓄力 %d%%" % int(sim.charge_ratio() * 100.0)
	action_buttons["fire"].accessibility_description = fire_desc
	var dash_cd := float(sim.player.get("dash_cd", 0.0))
	action_buttons["jump"].accessibility_description = "冲刺，冷却 %.1f 秒" % dash_cd if dash_cd > 0.0 else "冲刺，可以使用"
	var tool: Dictionary = sim.current_tool()
	action_buttons["tool"].accessibility_name = str(tool.get("short", "工具"))
	action_buttons["tool"].accessibility_description = "%s，冷却 %.1f 秒" % [str(tool.get("name", "工具")), sim.tool_cooldown] if sim.tool_cooldown > 0.0 else "%s，可以使用" % str(tool.get("name", "工具"))
	var other: Dictionary = sim.weapon_states[1 - sim.current_weapon]["stats"]
	action_buttons["switch"].accessibility_description = "换枪，当前 %s，下一把 %s" % [str(stats.get("name", "")), str(other.get("name", ""))]


func _draw_timer() -> void:
	var rect := Rect2(_safe.left + 24.0, _safe.top + 20.0, 190.0, 70.0)
	var low := sim.time_left <= 30.0
	draw_style_box(_style_coral if low else _style_dark, rect)
	var icon_center := Vector2(rect.position.x + 31.0, rect.position.y + 31.0)
	draw_colored_polygon(PackedVector2Array([
		icon_center + Vector2(-9, -13), icon_center + Vector2(9, -13), icon_center + Vector2(3, -1), icon_center + Vector2(3, 8), icon_center + Vector2(9, 13), icon_center + Vector2(-9, 13), icon_center + Vector2(-3, 8), icon_center + Vector2(-3, -1)
	]), PuffDesignTokens.color("surface"))
	var time_color := PuffDesignTokens.color("surface")
	draw_string(font_bold, Vector2(rect.position.x + 53.0, rect.position.y + 41.0), PuffTheme.format_time(sim.time_left), HORIZONTAL_ALIGNMENT_LEFT, -1, PuffTheme.font_size("heading_md"), time_color)
	draw_string(font, Vector2(rect.position.x + 55.0, rect.position.y + 62.0), "返航倒计时", HORIZONTAL_ALIGNMENT_LEFT, -1, PuffTheme.font_size("caption"), PuffDesignTokens.color("mint"))


func _draw_shields() -> void:
	var count := int(sim.tuning.get("shields", 6))
	var current := int(sim.player["shields"])
	var total_width := count * 40.0
	var start_x := size.x * 0.5 - total_width * 0.5
	var label := "护盾 %d/%d" % [current, count]
	var label_size := PuffTheme.font_size("body_sm")
	var label_width := font_bold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x
	draw_string(font_bold, Vector2(size.x * 0.5 - label_width * 0.5 + 1.0, float(_safe.get("top", 0.0)) + 27.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size, PuffDesignTokens.color("overlay"))
	draw_string(font_bold, Vector2(size.x * 0.5 - label_width * 0.5, float(_safe.get("top", 0.0)) + 26.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size, PuffDesignTokens.color("surface"))
	var y: float = float(_safe.get("top", 0.0)) + 56.0
	for i in count:
		var center := Vector2(start_x + i * 40.0 + 17.0, y)
		var filled := i < current
		var shadow := PuffDesignTokens.color("overlay")
		shadow.a = 0.35
		draw_circle(center, 13.0, shadow)
		if filled:
			draw_circle(center, 11.0, PuffDesignTokens.color("surface"))
			draw_circle(center + Vector2(-3, -3), 4.0, PuffDesignTokens.color("mint"))
			draw_arc(center, 11.0, 0, TAU, 20, PuffDesignTokens.color("success"), 2.0)
		else:
			var empty := PuffDesignTokens.color("surface")
			empty.a = 0.32
			draw_arc(center, 10.5, 0, TAU, 20, empty, 2.0)
			draw_line(center + Vector2(-6, -6), center + Vector2(6, 6), empty, 2.0)
	# 目标胶囊只保留当前目标和一句短提示。
	var has_core := sim.inventory.has_core() or sim.partner_inventory.has_core()
	var has_any_loot: bool = not sim.inventory.items.is_empty() or not sim.partner_inventory.items.is_empty()
	var objective := "① 核心"
	var next_step := "靠近发光物资"
	if has_core:
		var gate: Dictionary = sim.level_data.get("return_gate", {})
		var gate_pos := Vector2(float(gate.get("x", 6.0)), float(gate.get("y", 10.0)))
		var pv := Vector2(float(sim.player["x"]), float(sim.player["y"]))
		var gd := gate_pos - pv
		if sim.gate_inside:
			objective = "③ 返航中"
			next_step = "站住，等进度完成"
		else:
			objective = "③ 返航 %dm %s" % [int(round(gd.length())), _map_arrow(gd)]
			next_step = "沿箭头回码头"
	else:
		var core_pos := Vector2(58.0, 41.0)
		for entry in sim.loot:
			if str(entry.get("item", "")) == "core":
				core_pos = Vector2(float(entry.get("x", core_pos.x)), float(entry.get("y", core_pos.y)))
				break
		var delta := core_pos - Vector2(float(sim.player["x"]), float(sim.player["y"]))
		objective = "%s 核心 %dm %s" % ["②" if has_any_loot else "①", int(round(delta.length())), _map_arrow(delta)]
		next_step = "核心在右下塔" if has_any_loot else "靠近发光物资"
	var chip_rect := _objective_chip_rect()
	draw_style_box(_style_objective, chip_rect)
	draw_string(font_bold, Vector2(chip_rect.position.x + 18.0, chip_rect.position.y + 30.0), objective, HORIZONTAL_ALIGNMENT_LEFT, chip_rect.size.x - 36.0, PuffTheme.font_size("body_sm"), PuffDesignTokens.color("surface"))
	draw_string(font, Vector2(chip_rect.position.x + 18.0, chip_rect.position.y + 59.0), next_step, HORIZONTAL_ALIGNMENT_LEFT, chip_rect.size.x - 36.0, PuffTheme.font_size("caption"), PuffDesignTokens.color("mint"))
	if has_core and sim.gate_inside:
		var gp := sim.gate_hold / maxf(0.001, float(sim.tuning.get("extract_hold", 2.5)))
		draw_rect(Rect2(chip_rect.position.x + 12.0, chip_rect.end.y + 4.0, chip_rect.size.x - 24.0, 4.0), PuffDesignTokens.color("ink_soft"))
		draw_rect(Rect2(chip_rect.position.x + 12.0, chip_rect.end.y + 4.0, (chip_rect.size.x - 24.0) * clampf(gp, 0.0, 1.0), 4.0), PuffDesignTokens.color("mint"))


func _objective_chip_rect() -> Rect2:
	return Rect2(size.x * 0.5 - 200.0, float(_safe.get("top", 0.0)) + 74.0, 400.0, 72.0)


func _pursuit_top() -> float:
	return _objective_chip_rect().end.y + PuffDesignTokens.spacing("md", 16)


func _draw_minimap() -> void:
	var map_w := float(sim.level_data.get("width", 72.0))
	var map_h := float(sim.level_data.get("height", 52.0))
	var pw := 210.0
	var ph := 160.0
	var px := size.x - float(_safe.get("right", 0.0)) - pw - 24.0
	var py := float(_safe.get("top", 0.0)) + 88.0
	draw_style_box(_style_map, Rect2(px, py, pw, ph))
	var area := Rect2(px + 10.0, py + 28.0, pw - 20.0, ph - 38.0)
	var sc := minf(area.size.x / map_w, area.size.y / map_h)
	var ox := area.position.x + (area.size.x - map_w * sc) * 0.5
	var oy := area.position.y + (area.size.y - map_h * sc) * 0.5
	var map_rect := Rect2(ox, oy, map_w * sc, map_h * sc)
	var map_background := PuffDesignTokens.color("overlay")
	map_background.a = 0.86
	draw_rect(map_rect, map_background)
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
		var wall_color := PuffDesignTokens.color("mint" if str(wall.get("kind", "wall")) == "glass" else "border")
		wall_color.a = 0.42 if str(wall.get("kind", "wall")) == "glass" else 0.72
		draw_rect(wr, wall_color)
	# 核心与返航门
	var core_pos := Vector2(58.0, 41.0)
	for entry in sim.loot:
		if str(entry.get("item", "")) == "core":
			core_pos = Vector2(float(entry.get("x", core_pos.x)), float(entry.get("y", core_pos.y)))
			break
	var core_screen := Vector2(ox + core_pos.x * sc, oy + core_pos.y * sc)
	var has_core := sim.inventory.has_core() or sim.partner_inventory.has_core()
	if not has_core:
		var r := 4.5 if PuffAccessibility.reduced_motion else 4.5 + sin(_pulse * 4.0) * 0.8
		draw_colored_polygon(PackedVector2Array([core_screen + Vector2(0, -r), core_screen + Vector2(r, 0), core_screen + Vector2(0, r), core_screen + Vector2(-r, 0)]), PuffDesignTokens.color("gold_action"))
	else:
		var collected := PuffDesignTokens.color("gold_action")
		collected.a = 0.55
		draw_circle(core_screen, 2.2, collected)
	var gate: Dictionary = sim.level_data.get("return_gate", {})
	var gate_screen := Vector2(ox + float(gate.get("x", 6.0)) * sc, oy + float(gate.get("y", 8.0)) * sc)
	var gate_glow := PuffDesignTokens.color("success")
	gate_glow.a = 0.38
	draw_circle(gate_screen, 5.4, gate_glow)
	draw_circle(gate_screen, 3.2, PuffDesignTokens.color("mint"))
	# 玩家
	var pv := Vector2(float(sim.player["x"]), float(sim.player["y"]))
	var player_screen := Vector2(ox + pv.x * sc, oy + pv.y * sc)
	if has_core:
		# 返航线沿真实可达路线绘制，不能直接穿墙误导孩子。
		var route: Array[Vector2] = sim.geometry.bot_route_gate
		var route_index := 0
		var best_distance := INF
		for i in route.size():
			var route_point := route[i]
			var distance := pv.distance_to(route_point)
			if distance < best_distance and sim.geometry.has_line_of_sight(pv, route_point, 0.2):
				best_distance = distance
				route_index = i
		var previous_screen := player_screen
		var route_color := PuffDesignTokens.color("mint")
		route_color.a = 0.68
		if route_index < route.size():
			for i in range(route_index, route.size()):
				var route_point := route[i]
				var route_screen := Vector2(ox + route_point.x * sc, oy + route_point.y * sc)
				draw_line(previous_screen, route_screen, route_color, 2.0, true)
				previous_screen = route_screen
		else:
			draw_line(player_screen, gate_screen, route_color, 2.0, true)
		var gate_highlight := PuffDesignTokens.color("mint")
		gate_highlight.a = 0.24
		draw_circle(gate_screen, 6.8, gate_highlight)
	draw_circle(player_screen, 4.6, PuffDesignTokens.color("overlay"))
	draw_circle(player_screen, 3.3, PuffDesignTokens.color("surface"))
	var zone := sim.geometry.zone_at(pv)
	draw_string(font_bold, Vector2(px + 12.0, py + 26.0), str(zone.get("name", "回收港")), HORIZONTAL_ALIGNMENT_LEFT, -1, PuffTheme.font_size("caption"), PuffDesignTokens.color("surface"))
	var map_line := PuffDesignTokens.color("surface")
	map_line.a = 0.16
	draw_rect(Rect2(px + 10.0, py + ph - 8.0, pw - 20.0, 2.0), map_line)


func _draw_pursuit() -> void:
	if sim == null or not sim.pursuit_active:
		return
	var urgent := float(sim.pursuit_time) <= 8.0
	var bg := _style_pursuit_urgent if urgent else _style_pursuit
	if urgent:
		_style_pursuit_urgent.border_color = PuffDesignTokens.color("danger" if PuffAccessibility.reduced_motion else "gold_action")
	var heading_color := PuffDesignTokens.color("surface") if urgent else PuffDesignTokens.color("gold_action")
	var progress_color := PuffDesignTokens.color("coral_action") if urgent else PuffDesignTokens.color("gold_action")
	var progress := clampf(float(sim.pursuit_time) / maxf(0.001, float(sim.pursuit_duration)), 0.0, 1.0)
	if pursuit_alert > 0.0:
		var rect := Rect2(size.x * 0.5 - 220.0, _pursuit_top(), 440.0, 66.0)
		draw_style_box(bg, rect)
		var icon_center := Vector2(rect.position.x + 27.0, rect.position.y + 26.0)
		draw_colored_polygon(PackedVector2Array([
			icon_center + Vector2(0, -13), icon_center + Vector2(13, 0),
			icon_center + Vector2(0, 13), icon_center + Vector2(-13, 0)
		]), PuffDesignTokens.color("gold_action"))
		draw_string(font_bold, icon_center + Vector2(-4.0, 7.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, PuffTheme.font_size("caption"), PuffDesignTokens.color("overlay"))
		draw_string(font_bold, Vector2(rect.position.x + 50.0, rect.position.y + 27.0), "巨像醒了", HORIZONTAL_ALIGNMENT_LEFT, -1, PuffTheme.font_size("body_sm"), heading_color)
		draw_string(font, Vector2(rect.position.x + 50.0, rect.position.y + 53.0), "沿箭头返航", HORIZONTAL_ALIGNMENT_LEFT, -1, PuffTheme.font_size("caption"), PuffDesignTokens.color("surface"))
		draw_string(font_bold, Vector2(rect.end.x - 112.0, rect.position.y + 32.0), PuffTheme.format_time(float(sim.pursuit_time)), HORIZONTAL_ALIGNMENT_RIGHT, 88.0, PuffTheme.font_size("body_sm"), heading_color)
		var bar := Rect2(rect.position.x + 16.0, rect.end.y - 8.0, rect.size.x - 32.0, 4.0)
		var track := PuffDesignTokens.color("surface")
		track.a = 0.2
		draw_rect(bar, track)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * progress, bar.size.y)), progress_color)
	else:
		var compact := Rect2(size.x * 0.5 - 150.0, _pursuit_top(), 300.0, 44.0)
		draw_style_box(bg, compact)
		var icon_center := Vector2(compact.position.x + 20.0, compact.position.y + 17.0)
		draw_colored_polygon(PackedVector2Array([
			icon_center + Vector2(0, -8), icon_center + Vector2(8, 0),
			icon_center + Vector2(0, 8), icon_center + Vector2(-8, 0)
		]), PuffDesignTokens.color("gold_action"))
		draw_string(font_bold, Vector2(compact.position.x + 38.0, compact.position.y + 29.0), "巨像逼近", HORIZONTAL_ALIGNMENT_LEFT, -1, PuffTheme.font_size("body_sm"), heading_color)
		draw_string(font_bold, Vector2(compact.end.x - 100.0, compact.position.y + 29.0), PuffTheme.format_time(float(sim.pursuit_time)), HORIZONTAL_ALIGNMENT_RIGHT, 84.0, PuffTheme.font_size("body_sm"), heading_color)
		var bar := Rect2(compact.position.x + 12.0, compact.end.y - 6.0, compact.size.x - 24.0, 3.0)
		var track := PuffDesignTokens.color("surface")
		track.a = 0.2
		draw_rect(bar, track)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * progress, bar.size.y)), progress_color)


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
	var slot_w := 34.0
	var gap := 4.0
	var group_gap := 16.0
	var slots_y := start.y + 22.0
	draw_style_box(_style_bag, Rect2(start.x - 10.0, start.y - 19.0, 390.0, 82.0))
	draw_string(font_bold, start, "背包 %d/%d" % [sim.inventory.used_slots(), sim.inventory.capacity], HORIZONTAL_ALIGNMENT_LEFT, -1, PuffTheme.font_size("caption"), PuffDesignTokens.color("surface"))
	_draw_inventory_group(sim.inventory, Vector2(start.x, slots_y), 6, slot_w, gap)
	var partner_x := start.x + 6 * (slot_w + gap) + group_gap
	draw_string(font_bold, Vector2(partner_x, start.y), "豆豆 %d/%d" % [sim.partner_inventory.used_slots(), sim.partner_inventory.capacity], HORIZONTAL_ALIGNMENT_LEFT, -1, PuffTheme.font_size("caption"), PuffDesignTokens.color("surface"))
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
			draw_circle(rect.position + rect.size * 0.5, 6.0, PuffDesignTokens.color("surface"))
		else:
			draw_circle(rect.position + rect.size * 0.5, 4.5, color.lightened(0.25))
		cursor += slots


func _item_slot_style(color: Color) -> StyleBoxFlat:
	var key := color.to_html()
	if not _slot_style_cache.has(key):
		_slot_style_cache[key] = PuffTheme.stylebox(color.darkened(0.12).to_html(), color.lightened(0.25).to_html(), 2, 7, false, 0)
	return _slot_style_cache[key] as StyleBoxFlat


func _draw_weapon_panel() -> void:
	var caption_size := PuffTheme.font_size("caption")
	var panel_height := 128.0 + caption_size * 2.3
	var panel: Rect2
	if range_mode:
		panel = Rect2(size.x - float(_safe.get("right", 0.0)) - 450.0, float(_safe.get("top", 0.0)) + 88.0, 420.0, panel_height)
	else:
		panel = Rect2(size.x - float(_safe.get("right", 0.0)) - 404.0, size.y - float(_safe.get("bottom", 0.0)) - panel_height - 240.0, 380.0, panel_height)
	draw_style_box(_style_dark, panel)
	var state := sim.current_weapon_state()
	var stats: Dictionary = sim.current_stats()
	var mag := int(state["mag"])
	var reserve := int(state["reserve"])
	var mag_size := maxi(1, int(stats.get("mag", 1)))
	var low_ammo := not range_mode and mag <= maxi(1, int(ceil(float(mag_size) * 0.2)))
	var ammo := "%d / %s" % [mag, "∞" if reserve < 0 else str(reserve)]
	var ammo_color := PuffDesignTokens.color("gold_action") if not low_ammo else PuffDesignTokens.color("coral_action")
	draw_string(font_bold, panel.position + Vector2(16, 34), str(stats.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, 206, PuffTheme.font_size("hud_lg"), PuffDesignTokens.color("surface"))
	draw_string(font, panel.position + Vector2(16, 59), str(stats.get("class", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, caption_size, PuffDesignTokens.color("mint"))
	draw_string(font_bold, panel.position + Vector2(panel.size.x - 184, 36), ammo, HORIZONTAL_ALIGNMENT_RIGHT, 168, PuffTheme.font_size("hud_lg"), ammo_color)
	weapon_icon.position = Vector2(panel.position.x + 16.0, panel.position.y + 70.0)
	weapon_icon.size = Vector2(160, 54)
	var bar := Rect2(panel.position.x + 196.0, panel.position.y + 78.0, 168.0, 12.0)
	var track := PuffDesignTokens.color("surface")
	track.a = 0.18
	draw_rect(bar, track)
	var fill_ratio := clampf(float(mag) / float(mag_size), 0.0, 1.0)
	var fill_color := PuffDesignTokens.color("gold_action") if not low_ammo else PuffDesignTokens.color("coral_action")
	var status := "弹少" if low_ammo else "弹药"
	if sim.is_reloading():
		fill_ratio = sim.reload_progress()
		fill_color = PuffDesignTokens.color("gold_action")
		status = "换弹中"
	elif sim.charge_ratio() > 0.01:
		fill_ratio = sim.charge_ratio()
		fill_color = PuffDesignTokens.color("surface")
		status = "蓄力 %d%%" % int(fill_ratio * 100.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * fill_ratio, bar.size.y)), fill_color)
	var status_y := 78.0 + caption_size + 6.0
	draw_string(font, panel.position + Vector2(196, status_y), status, HORIZONTAL_ALIGNMENT_LEFT, 168, caption_size, PuffDesignTokens.color("surface"))
	var damage := float(stats.get("damage", 0.0)) * float(stats.get("pellets", 1))
	var power := clampf(damage / 38.0, 0.08, 1.0)
	var power_bar := Rect2(panel.position.x + 196.0, panel.position.y + status_y + 8.0, 168.0, 12.0)
	draw_rect(power_bar, track)
	draw_rect(Rect2(power_bar.position, Vector2(power_bar.size.x * power, power_bar.size.y)), PuffDesignTokens.color("mint"))
	var damage_y := power_bar.position.y - panel.position.y + caption_size + 8.0
	draw_string(font_bold, panel.position + Vector2(196, damage_y), "威力 %.1f" % damage, HORIZONTAL_ALIGNMENT_LEFT, 168, caption_size, PuffDesignTokens.color("surface"))
	var footer_y := panel.size.y - 12.0
	if not range_mode:
		var other: Dictionary = sim.weapon_states[1 - sim.current_weapon]["stats"]
		draw_string(font, panel.position + Vector2(16, footer_y), "副 · " + str(other.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, 348, caption_size, PuffDesignTokens.color("mint"))
	else:
		draw_string(font, panel.position + Vector2(16, footer_y), "无限试射", HORIZONTAL_ALIGNMENT_LEFT, -1, caption_size, PuffDesignTokens.color("mint"))


func _draw_pause_or_back() -> void:
	if range_mode:
		draw_style_box(_style_cream, _range_back_rect)
		draw_string(font_bold, _range_back_rect.position + Vector2(18, 32), "‹  返回准备", HORIZONTAL_ALIGNMENT_LEFT, -1, PuffTheme.font_size("caption"), PuffDesignTokens.color("ink"))
		return
	var pause_shadow := PuffDesignTokens.color("overlay")
	pause_shadow.a = 0.28
	draw_circle(_pause_center, _pause_radius + 5.0, pause_shadow)
	var pause_fill := PuffDesignTokens.color("overlay")
	pause_fill.a = 0.92
	draw_circle(_pause_center, _pause_radius, pause_fill)
	draw_rect(Rect2(_pause_center + Vector2(-9, -11), Vector2(7, 22)), PuffDesignTokens.color("surface"))
	draw_rect(Rect2(_pause_center + Vector2(3, -11), Vector2(7, 22)), PuffDesignTokens.color("surface"))


func _draw_aim_reticle() -> void:
	var target := str(sim.player.get("aim_target", ""))
	if target == "" or world == null:
		return
	var screen := world.screen_position_of(Vector2(float(sim.player["aim_x"]), float(sim.player["aim_y"])))
	if screen.x < -40 or screen.y < -40 or screen.x > size.x + 40 or screen.y > size.y + 40:
		return
	var color := PuffDesignTokens.color("surface")
	var accent := PuffDesignTokens.color("gold_action")
	var reticle_shadow := PuffDesignTokens.color("overlay")
	reticle_shadow.a = 0.15
	draw_circle(screen, 18.0, reticle_shadow)
	var reticle_ring := PuffDesignTokens.color("surface")
	reticle_ring.a = 0.68
	draw_arc(screen, 22.0, 0, TAU, 32, reticle_ring, 1.5)
	for angle in [0.0, PI * 0.5, PI, PI * 1.5]:
		var dir := Vector2(cos(angle), sin(angle))
		var a := screen + dir * 26.0
		var b := screen + dir * 34.0
		draw_line(a, b, color, 2.2)
	draw_circle(screen, 2.3, accent)


func _draw_joystick() -> void:
	var base := _joystick_base()
	var radius := _joystick_radius_value()
	var outer := PuffDesignTokens.color("overlay")
	outer.a = 0.32 if joy_active else 0.22
	draw_circle(base, radius + 8.0, outer)
	var inner := PuffDesignTokens.color("overlay")
	inner.a = 0.7 if joy_active else 0.55
	draw_circle(base, radius, inner)
	var ring := PuffDesignTokens.color("mint")
	ring.a = 0.72 if joy_active else 0.36
	draw_arc(base, radius - 2.0, 0, TAU, 48, ring, 3.0)
	var knob := joy_knob if joy_active else base + move_vector * 48.0
	var knob_outer := PuffDesignTokens.color("surface")
	knob_outer.a = 0.78
	draw_circle(knob, 35.0, knob_outer)
	draw_circle(knob, 27.0, PuffDesignTokens.color("mint"))
	var knob_shine := PuffDesignTokens.color("surface")
	knob_shine.a = 0.38
	draw_circle(knob + Vector2(-7, -7), 8.0, knob_shine)
	for i in 4:
		var angle := TAU * float(i) / 4.0
		var dir := Vector2(cos(angle), sin(angle))
		var center := base + dir * (radius - 13.0)
		var perp := Vector2(-dir.y, dir.x)
		var arrow := PuffDesignTokens.color("surface")
		arrow.a = 0.45
		draw_colored_polygon(PackedVector2Array([center + dir * 6.0, center - dir * 3.0 + perp * 5.0, center - dir * 3.0 - perp * 5.0]), arrow)
	if not joy_active:
		var hint_pos := base + Vector2(-radius * 0.32, -radius - 16.0)
		var hint_size := PuffTheme.font_size("body_sm")
		draw_string(font_bold, hint_pos + Vector2(1, 1), "移动", HORIZONTAL_ALIGNMENT_LEFT, -1, hint_size, PuffDesignTokens.color("overlay"))
		draw_string(font_bold, hint_pos, "移动", HORIZONTAL_ALIGNMENT_LEFT, -1, hint_size, PuffDesignTokens.color("surface"))


func _draw_buttons() -> void:
	var layout := _button_layout()
	var state := sim.current_weapon_state()
	var stats := sim.current_stats()
	var mag_size := maxi(1, int(stats.get("mag", 1)))
	var low_ammo := not range_mode and int(state["mag"]) <= maxi(1, int(ceil(float(mag_size) * 0.2)))
	var weapon_color := PuffTheme.color(str(stats.get("color", PuffTheme.CORAL)))
	if low_ammo:
		weapon_color = PuffDesignTokens.color("danger") if PuffAccessibility.reduced_motion else weapon_color.lerp(PuffDesignTokens.color("danger"), 0.35 + (0.5 + 0.5 * sin(_pulse * 6.0)) * 0.35)
	# 开火
	var fire_ink := PuffTheme.color(PuffTheme.text_on(weapon_color.to_html()))
	_draw_round_button(layout["fire"], layout["fire_r"], weapon_color, "开火", "button_lg", fire_ink, fire_touch or fire_effective)
	if sim.is_reloading():
		var reload := sim.reload_progress()
		draw_arc(layout["fire"], layout["fire_r"] + 10.0, -PI * 0.5, -PI * 0.5 + TAU * reload, 40, PuffDesignTokens.color("gold_action"), 6.0)
	elif sim.charge_ratio() > 0.01:
		var charge := sim.charge_ratio()
		draw_arc(layout["fire"], layout["fire_r"] + 10.0, -PI * 0.5, -PI * 0.5 + TAU * charge, 40, PuffDesignTokens.color("surface"), 6.0)
	# 冲刺（沿用原跳跃键位，只保留文字，避免图标和字叠在一起）
	var dash_cd := clampf(float(sim.player.get("dash_cd", 0.0)) / maxf(0.01, float(sim.tuning.get("dash_cooldown", 1.1))), 0.0, 1.0)
	_draw_round_button(layout["jump"], layout["jump_r"], PuffDesignTokens.color("mint"), "冲刺", "heading_md", PuffDesignTokens.color("ink"), false)
	if dash_cd > 0.0:
		draw_arc(layout["jump"], layout["jump_r"] + 6.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - dash_cd), 32, PuffDesignTokens.color("surface"), 3.0)
		var dash_text := "%.1fs" % float(sim.player.get("dash_cd", 0.0))
		var dash_size := PuffTheme.font_size("caption")
		var dash_width := font_bold.get_string_size(dash_text, HORIZONTAL_ALIGNMENT_LEFT, -1, dash_size).x
		var dash_pos: Vector2 = layout["jump"] + Vector2(-dash_width * 0.5, float(layout["jump_r"]) + 22.0)
		draw_string(font_bold, dash_pos + Vector2(1, 1), dash_text, HORIZONTAL_ALIGNMENT_LEFT, -1, dash_size, PuffDesignTokens.color("overlay"))
		draw_string(font_bold, dash_pos, dash_text, HORIZONTAL_ALIGNMENT_LEFT, -1, dash_size, PuffDesignTokens.color("surface"))
	# 切枪
	_draw_round_button(layout["switch"], layout["switch_r"], PuffDesignTokens.color("surface"), "换枪", "body_md", PuffDesignTokens.color("ink"), false)
	# 工具
	var tool := sim.current_tool()
	var tool_color := PuffTheme.color(str(tool.get("color", PuffTheme.YELLOW)))
	_draw_round_button(layout["tool"], layout["tool_r"], tool_color, str(tool.get("short", "工具")), "caption", PuffDesignTokens.color("ink"), false)
	var tool_cd := 0.0
	if sim.tool_cooldown > 0.0:
		tool_cd = sim.tool_cooldown / maxf(0.1, float(tool.get("cooldown", 6.0)))
		draw_arc(layout["tool"], layout["tool_r"] + 6.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - tool_cd), 32, PuffDesignTokens.color("surface"), 3.0)
		var cd_text := "%.1fs" % sim.tool_cooldown
		var cd_pos: Vector2 = layout["tool"] + Vector2(-18.0, layout["tool_r"] + 20.0)
		var cd_size := PuffTheme.font_size("caption")
		draw_string(font_bold, cd_pos + Vector2(1, 1), cd_text, HORIZONTAL_ALIGNMENT_LEFT, -1, cd_size, PuffDesignTokens.color("overlay"))
		draw_string(font_bold, cd_pos, cd_text, HORIZONTAL_ALIGNMENT_LEFT, -1, cd_size, PuffDesignTokens.color("surface"))


func _draw_round_button(center: Vector2, radius: float, fill: Color, text: String, font_role: String, ink: Color, pressed: bool) -> void:
	var rr := radius - (4.0 if pressed else 0.0)
	var actual_center := center + Vector2(0, 3.0 if pressed else 0.0)
	var shadow := PuffDesignTokens.color("overlay")
	shadow.a = 0.25
	draw_circle(actual_center + Vector2(0, 5), radius + 3.0, shadow)
	var border := PuffDesignTokens.color("overlay")
	border.a = 0.75
	draw_circle(actual_center, radius + 2.0, border)
	draw_circle(actual_center, rr, fill.darkened(0.08) if pressed else fill)
	draw_arc(actual_center, rr - 2.0, 0, TAU, 42, fill.lightened(0.22), 2.0)
	var text_size := PuffTheme.font_size(font_role, "button_md")
	var text_width := font_bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
	draw_string(font_bold, actual_center + Vector2(-text_width * 0.5, 8.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, ink)


func _draw_hit_flash() -> void:
	if sim == null or PuffAccessibility.reduced_motion:
		return
	var hit := float(sim.player.get("hit_flash", 0.0))
	if hit <= 0.0:
		return
	var flash := PuffDesignTokens.color("danger")
	flash.a = clampf(hit / 0.18, 0.0, 1.0) * 0.10
	draw_rect(Rect2(Vector2.ZERO, size), flash)


func _draw_pursuit_pressure() -> void:
	if sim == null or not sim.pursuit_active or sim.pursuit_time > 12.0:
		return
	var glow := PuffDesignTokens.color("danger")
	glow.a = 0.08 if PuffAccessibility.reduced_motion else 0.05 + 0.05 * (0.5 + 0.5 * sin(_pulse * 7.0))
	var edge := 10.0
	draw_rect(Rect2(0, 0, size.x, edge), glow)
	draw_rect(Rect2(0, size.y - edge, size.x, edge), glow)
	draw_rect(Rect2(0, 0, edge, size.y), glow)
	draw_rect(Rect2(size.x - edge, 0, edge, size.y), glow)


func _draw_toast() -> void:
	if toast_time <= 0.0 or toast_text == "":
		return
	var text_size := PuffTheme.font_size("body_sm")
	var max_width := minf(size.x - 48.0, 820.0)
	var lines := _wrap_text(toast_text, max_width - 48.0, text_size)
	var line_height := text_size + 8
	var content_width := 0.0
	for line in lines:
		content_width = maxf(content_width, font_bold.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x)
	var width := minf(max_width, content_width + 48.0)
	var height := lines.size() * line_height + 24.0
	var top := float(_safe.get("top", 0.0)) + 198.0
	if sim.pursuit_active:
		top = maxf(top, _pursuit_top() + (66.0 if pursuit_alert > 0.0 else 44.0) + PuffDesignTokens.spacing("xs", 8))
	var pos := Vector2(size.x * 0.5 - width * 0.5, top)
	draw_style_box(_style_toast, Rect2(pos, Vector2(width, height)))
	for i in lines.size():
		draw_string(font_bold, pos + Vector2(24, 24 + text_size + i * line_height), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, PuffTheme.color(toast_color))


func _wrap_text(text: String, max_width: float, text_size: int) -> Array[String]:
	var lines: Array[String] = []
	var current := ""
	for character in text:
		var candidate := current + character
		if not current.is_empty() and font_bold.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x > max_width:
			lines.append(current)
			current = character
		else:
			current = candidate
	if not current.is_empty():
		lines.append(current)
	return lines


func _draw_range_hint() -> void:
	if not range_mode:
		return
	var text := "自由试射 · 按住开火"
	var text_size := PuffTheme.font_size("caption")
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x + 40.0
	var pos := Vector2(size.x * 0.5 - width * 0.5, _safe.top + 24.0)
	draw_style_box(_style_dark, Rect2(pos, Vector2(width, 44.0)))
	draw_string(font, pos + Vector2(20, 30), text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, PuffDesignTokens.color("surface"))
