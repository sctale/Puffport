class_name PuffWeaponCard
extends Button

var weapon: Dictionary = {}
var selected_slot := ""
var weapon_icon: PuffWeaponIcon
var name_label: Label
var class_label: Label
var mode_label: Label
var damage_label: Label
var rate_label: Label
var damage_value_text := ""
var rate_value_text := ""
var badge: PanelContainer
var badge_label: Label
var content: VBoxContainer
var accent_bar: ColorRect


func _ready() -> void:
	custom_minimum_size = Vector2(170, 180)
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_base_style()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	puff_margins(margin, 8, 4, 8, 4)
	add_child(margin)
	content = VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 0)
	margin.add_child(content)
	accent_bar = ColorRect.new()
	accent_bar.custom_minimum_size = Vector2(0, 5)
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(accent_bar)
	weapon_icon = PuffWeaponIcon.new()
	weapon_icon.custom_minimum_size = Vector2(132, 38)
	weapon_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(weapon_icon)
	name_label = PuffTheme.make_label("", "body_sm", "", true)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if PuffAccessibility.large_text else TextServer.AUTOWRAP_OFF
	name_label.clip_text = true
	name_label.custom_minimum_size = Vector2(0, 60 if PuffAccessibility.large_text else 30)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(name_label)
	class_label = PuffTheme.make_label("", "caption", PuffDesignTokens.color("ink_soft").to_html())
	class_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	class_label.clip_text = true
	class_label.custom_minimum_size = Vector2(0, 26)
	class_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(class_label)
	content.add_child(_stat_row("威力", false))
	content.add_child(_stat_row("射速", true))
	mode_label = PuffTheme.make_label("", "caption", PuffDesignTokens.color("primary").to_html(), true)
	mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mode_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode_label.visible = false
	content.add_child(mode_label)
	badge = PanelContainer.new()
	badge.position = Vector2(112, 10)
	badge.size = Vector2(48, 30)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_label = PuffTheme.make_label("", "caption", "", true)
	badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_child(badge_label)
	add_child(badge)
	badge.visible = false
	refresh()
	call_deferred("refresh_layout")


func _stat_row(caption: String, rate: bool) -> Control:
	if PuffAccessibility.large_text:
		# 大字模式横向放不下“威力 + 数值”，改为上下两行，避免被裁成单字。
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_theme_constant_override("separation", 0)
		var caption_label := PuffTheme.make_label(caption, "caption", PuffDesignTokens.color("ink_soft").to_html())
		caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(caption_label)
		var value_big := PuffTheme.make_label("", "caption", PuffDesignTokens.color("ink").to_html(), true)
		value_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(value_big)
		if rate:
			rate_label = value_big
		else:
			damage_label = value_big
		return column
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	var label := PuffTheme.make_label(caption, "caption", PuffDesignTokens.color("ink_soft").to_html())
	label.clip_text = true
	label.custom_minimum_size = Vector2(34, 0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	var expander := Control.new()
	expander.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	expander.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(expander)
	var value := PuffTheme.make_label("", "caption", PuffDesignTokens.color("ink").to_html(), true)
	value.clip_text = true
	value.custom_minimum_size = Vector2(96 if rate else 56, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(value)
	if rate:
		rate_label = value
	else:
		damage_label = value
	return row


func puff_margins(container: MarginContainer, left: int, top: int, right: int, bottom: int) -> void:
	container.add_theme_constant_override("margin_left", left)
	container.add_theme_constant_override("margin_top", top)
	container.add_theme_constant_override("margin_right", right)
	container.add_theme_constant_override("margin_bottom", bottom)


func refresh_layout() -> void:
	if content == null:
		return
	# 使用固定设计高度，避免容器当前尺寸反馈进 minimum 导致每帧增高。
	# 标准两排必须同时落在可视区（196×2 + 10 间距 = 402）；大字加一行射击模式。
	custom_minimum_size = Vector2(216 if PuffAccessibility.large_text else 170, 280.0 if PuffAccessibility.large_text else 196.0)
	queue_redraw()


func setup(data: Dictionary) -> void:
	weapon = data
	if is_inside_tree():
		refresh()
		call_deferred("refresh_layout")


func refresh() -> void:
	if weapon.is_empty() or weapon_icon == null:
		return
	weapon_icon.set_weapon(weapon)
	var auto_mode := bool(weapon.get("auto", false))
	name_label.text = str(weapon.get("name", "")) + ("" if PuffAccessibility.large_text else ("·连" if auto_mode else "·单"))
	class_label.text = str(weapon.get("class", "")) + (" · 连发" if auto_mode and PuffAccessibility.large_text else (" · 单发" if PuffAccessibility.large_text else ""))
	mode_label.text = "自动" if auto_mode else "半自动"
	var pellets := int(weapon.get("pellets", 1))
	var damage := float(weapon.get("damage", 1.0)) * float(pellets)
	var fire_rate := 1.0 / maxf(0.03, float(weapon.get("fire_interval", 1.0)))
	var accent := str(weapon.get("color", PuffTheme.CORAL))
	damage_value_text = "%.1f" % damage
	rate_value_text = PuffTheme.format_rate(fire_rate)
	damage_label.text = damage_value_text
	rate_label.text = rate_value_text
	accent_bar.color = PuffTheme.color(accent)
	_update_accessibility()
	_apply_selection()
	call_deferred("refresh_layout")


func set_selected(slot_text: String) -> void:
	selected_slot = slot_text
	if badge == null:
		return
	badge.visible = slot_text != ""
	if slot_text != "":
		badge_label.text = "✓ %s" % slot_text
		var badge_color := PuffDesignTokens.color("coral_action") if slot_text == "主" else PuffDesignTokens.color("mint")
		badge.add_theme_stylebox_override("panel", PuffTheme.stylebox(badge_color.to_html(), PuffDesignTokens.color("border_strong").to_html(), 1, PuffDesignTokens.radius("sm", 12), false, int(PuffDesignTokens.spacing("xxs", 4))))
	_update_accessibility()
	_apply_selection()


func _update_accessibility() -> void:
	var weapon_name := str(weapon.get("name", "武器"))
	accessibility_name = weapon_name
	accessibility_description = "%s，%s，威力 %s，射速 %s，%s。%s" % [
		weapon_name, str(weapon.get("class", "")), damage_value_text, rate_value_text,
		"自动" if bool(weapon.get("auto", false)) else "半自动",
		("已选为%s武器" % selected_slot) if selected_slot != "" else "按下装入当前槽位"
	]


func _apply_base_style() -> void:
	add_theme_stylebox_override("normal", PuffTheme.stylebox(PuffDesignTokens.color("surface_elevated").to_html(), PuffDesignTokens.color("border").to_html(), 2, PuffDesignTokens.radius("lg", 24), true, 0))
	add_theme_stylebox_override("hover", PuffTheme.stylebox(PuffDesignTokens.color("surface").to_html(), PuffDesignTokens.color("primary").to_html(), 2, PuffDesignTokens.radius("lg", 24), true, 0))
	add_theme_stylebox_override("pressed", PuffTheme.stylebox(PuffDesignTokens.color("surface_mint").to_html(), PuffDesignTokens.color("primary").to_html(), 2, PuffDesignTokens.radius("lg", 24), false, 0))
	add_theme_stylebox_override("disabled", PuffTheme.stylebox(PuffDesignTokens.color("border").to_html(), "", 0, PuffDesignTokens.radius("lg", 24), false, 0))
	add_theme_stylebox_override("focus", PuffTheme._focus_style())


func _apply_selection() -> void:
	if selected_slot == "主":
		add_theme_stylebox_override("normal", PuffTheme.stylebox("#FDE4DC", PuffDesignTokens.color("coral_action").to_html(), 3, PuffDesignTokens.radius("lg", 24), true, 0))
		add_theme_stylebox_override("hover", PuffTheme.stylebox("#FFEDE7", PuffDesignTokens.color("coral_text").to_html(), 3, PuffDesignTokens.radius("lg", 24), true, 0))
	elif selected_slot == "副":
		add_theme_stylebox_override("normal", PuffTheme.stylebox("#DDF5EC", PuffDesignTokens.color("success").to_html(), 3, PuffDesignTokens.radius("lg", 24), true, 0))
		add_theme_stylebox_override("hover", PuffTheme.stylebox("#EAFBF5", PuffDesignTokens.color("primary").to_html(), 3, PuffDesignTokens.radius("lg", 24), true, 0))
	else:
		_apply_base_style()
	queue_redraw()
