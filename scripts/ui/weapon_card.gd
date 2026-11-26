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


func _ready() -> void:
	custom_minimum_size = Vector2(170, 156)
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_base_style()
	weapon_icon = PuffWeaponIcon.new()
	weapon_icon.position = Vector2(10, 8)
	weapon_icon.size = Vector2(150, 42)
	weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(weapon_icon)
	name_label = PuffTheme.make_label("", 18, PuffTheme.INK, true)
	name_label.position = Vector2(8, 49)
	name_label.size = Vector2(154, 25)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(name_label)
	class_label = PuffTheme.make_label("", 11, PuffTheme.INK_SOFT, false)
	class_label.position = Vector2(8, 72)
	class_label.size = Vector2(154, 18)
	class_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	class_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(class_label)
	dmg_meter = PuffMeter.new()
	dmg_meter.position = Vector2(16, 100)
	dmg_meter.size = Vector2(138, 14)
	add_child(dmg_meter)
	rate_meter = PuffMeter.new()
	rate_meter.position = Vector2(16, 119)
	rate_meter.size = Vector2(138, 14)
	add_child(rate_meter)
	mode_label = PuffTheme.make_label("", 10, PuffTheme.INK_SOFT, false)
	mode_label.position = Vector2(8, 133)
	mode_label.size = Vector2(154, 16)
	mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mode_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mode_label)
	badge = PanelContainer.new()
	badge.position = Vector2(128, 8)
	badge.size = Vector2(33, 24)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_label = PuffTheme.make_label("主", 12, PuffTheme.INK, true)
	badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_child(badge_label)
	add_child(badge)
	badge.visible = false
	refresh()


func setup(data: Dictionary) -> void:
	weapon = data
	if is_inside_tree():
		refresh()


func refresh() -> void:
	if weapon.is_empty():
		return
	weapon_icon.set_weapon(weapon)
	name_label.text = str(weapon.get("name", ""))
	class_label.text = str(weapon.get("class", ""))
	mode_label.text = "自动" if bool(weapon.get("auto", false)) else "半自动"
	var pellets := int(weapon.get("pellets", 1))
	var power := clampf(float(weapon.get("damage", 1.0)) * float(pellets) / 38.0, 0.08, 1.0)
	var rate := clampf(1.0 / maxf(0.03, float(weapon.get("fire_interval", 1.0))) / 14.0, 0.06, 1.0)
	var accent := str(weapon.get("color", "#F28C7A"))
	dmg_meter.set_data("威力", power, accent)
	rate_meter.set_data("射速", rate, accent)
	_apply_selection()


func set_selected(slot_text: String) -> void:
	selected_slot = slot_text
	if badge == null:
		return
	badge.visible = slot_text != ""
	if slot_text != "":
		badge_label.text = slot_text
		var badge_color := PuffTheme.CORAL if slot_text == "主" else PuffTheme.MINT
		badge.add_theme_stylebox_override("panel", PuffTheme.stylebox(badge_color, "", 0, 12, false, 4))
	_apply_selection()


func _apply_base_style() -> void:
	add_theme_stylebox_override("normal", PuffTheme.stylebox(PuffTheme.PAPER, "#E4D6BC", 1, 18, true, 0))
	add_theme_stylebox_override("hover", PuffTheme.stylebox("#FFFBEF", PuffTheme.MINT, 2, 18, true, 0))
	add_theme_stylebox_override("pressed", PuffTheme.stylebox("#F7EEDB", PuffTheme.TEAL, 2, 18, false, 0))
	add_theme_stylebox_override("disabled", PuffTheme.stylebox("#EDE5D5", "", 0, 18, false, 0))


func _apply_selection() -> void:
	if selected_slot != "":
		add_theme_stylebox_override("normal", PuffTheme.stylebox("#E9F8EF", PuffTheme.TEAL, 3, 18, true, 0))
		add_theme_stylebox_override("hover", PuffTheme.stylebox("#F1FFF7", PuffTheme.TEAL, 3, 18, true, 0))
	else:
		_apply_base_style()
	queue_redraw()
