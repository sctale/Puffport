class_name PuffWeaponCard
extends Button

var weapon: Dictionary = {}
var selected_slot := ""
var weapon_icon: PuffWeaponIcon
var name_label: Label
var class_label: Label
var mode_label: Label
var dmg_meter: PuffMeter
var rate_meter: PuffMeter
var badge: PanelContainer
var badge_label: Label
var content: VBoxContainer


func _ready() -> void:
	custom_minimum_size = Vector2(170, 180)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_base_style()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	puff_margins(margin, 8, 6, 8, 6)
	add_child(margin)
	content = VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 2)
	margin.add_child(content)
	weapon_icon = PuffWeaponIcon.new()
	weapon_icon.custom_minimum_size = Vector2(0, 38)
	weapon_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(weapon_icon)
	name_label = PuffTheme.make_label("", "body_sm", "", true)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(name_label)
	class_label = PuffTheme.make_label("", "caption", "", false)
	class_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	class_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	class_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(class_label)
	dmg_meter = PuffMeter.new()
	dmg_meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dmg_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(dmg_meter)
	rate_meter = PuffMeter.new()
	rate_meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rate_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(rate_meter)
	mode_label = PuffTheme.make_label("", "caption", "", false)
	mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mode_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(mode_label)
	badge = PanelContainer.new()
	badge.position = Vector2(119, 8)
	badge.size = Vector2(43, 28)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_label = PuffTheme.make_label("", "caption", "", true)
	badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_child(badge_label)
	add_child(badge)
	badge.visible = false
	refresh()
	call_deferred("refresh_layout")


func puff_margins(container: MarginContainer, left: int, top: int, right: int, bottom: int) -> void:
	container.add_theme_constant_override("margin_left", left)
	container.add_theme_constant_override("margin_top", top)
	container.add_theme_constant_override("margin_right", right)
	container.add_theme_constant_override("margin_bottom", bottom)


func refresh_layout() -> void:
	if content == null:
		return
	var content_size := content.get_combined_minimum_size()
	custom_minimum_size = Vector2(170, maxf(180.0, content_size.y + 12.0))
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
	name_label.text = str(weapon.get("name", ""))
	class_label.text = str(weapon.get("class", ""))
	mode_label.text = "自动" if bool(weapon.get("auto", false)) else "半自动"
	var pellets := int(weapon.get("pellets", 1))
	var damage := float(weapon.get("damage", 1.0)) * float(pellets)
	var fire_rate := 1.0 / maxf(0.03, float(weapon.get("fire_interval", 1.0)))
	var power := clampf(damage / 38.0, 0.08, 1.0)
	var rate := clampf(fire_rate / 14.0, 0.06, 1.0)
	var accent := str(weapon.get("color", PuffTheme.CORAL))
	dmg_meter.set_data("威力", power, accent, "%.1f" % damage)
	rate_meter.set_data("射速", rate, accent, "%.1f/s" % fire_rate)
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
	accessibility_description = "%s，%s，威力 %s，射速 %s。%s" % [
		weapon_name, str(weapon.get("class", "")), dmg_meter.value_text, rate_meter.value_text,
		("已选为%s武器" % selected_slot) if selected_slot != "" else "按下装入当前槽位"
	]


func _apply_base_style() -> void:
	add_theme_stylebox_override("normal", PuffTheme.stylebox(PuffDesignTokens.color("surface").to_html(), PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("md", 16), true, 0))
	add_theme_stylebox_override("hover", PuffTheme.stylebox(PuffDesignTokens.color("surface_elevated").to_html(), PuffDesignTokens.color("border_strong").to_html(), 2, PuffDesignTokens.radius("md", 16), true, 0))
	add_theme_stylebox_override("pressed", PuffTheme.stylebox(PuffDesignTokens.color("surface_mint").to_html(), PuffDesignTokens.color("primary").to_html(), 2, PuffDesignTokens.radius("md", 16), false, 0))
	add_theme_stylebox_override("disabled", PuffTheme.stylebox(PuffDesignTokens.color("border").to_html(), "", 0, PuffDesignTokens.radius("md", 16), false, 0))
	add_theme_stylebox_override("focus", PuffTheme._focus_style())


func _apply_selection() -> void:
	if selected_slot != "":
		add_theme_stylebox_override("normal", PuffTheme.stylebox(PuffDesignTokens.color("surface_mint").to_html(), PuffDesignTokens.color("success").to_html(), 3, PuffDesignTokens.radius("md", 16), true, 0))
		add_theme_stylebox_override("hover", PuffTheme.stylebox(PuffDesignTokens.color("surface_elevated").to_html(), PuffDesignTokens.color("success").to_html(), 3, PuffDesignTokens.radius("md", 16), true, 0))
	else:
		_apply_base_style()
	queue_redraw()
