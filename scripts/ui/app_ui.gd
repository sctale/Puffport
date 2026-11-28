class_name PuffAppUI
extends CanvasLayer

signal start_requested
signal prep_back_requested
signal launch_requested(loadout: Dictionary)
signal test_range_requested(loadout: Dictionary)
signal range_back_requested
signal pause_requested
signal resume_requested
signal home_requested
signal retry_requested
signal bag_choice(mode: String)
signal sound_toggle_requested
signal fire_changed(held: bool)
signal jump_requested
signal switch_requested
signal tool_requested
signal ui_click_requested
signal reduced_motion_changed(enabled: bool)
signal large_text_changed(enabled: bool)
signal exit_run_confirmed
signal bag_back_requested

const DESIGN := Vector2(1280, 720)

var root: Control
var design_root: Control
var overlay_host: Control
var overlay_design: Control
var overlay_dim: ColorRect
var run_hud: PuffRunHud

var home_screen: Control
var prep_screen: Control
var home_best_label: Label
var home_runs_label: Label
var home_sound_button: Button
var home_motion_button: Button
var home_text_button: Button
var home_primary_button: Button
var home_collection_button: Button
var home_settings_button: Button
var settings_panel: PanelContainer
var settings_sound_button: Button
var settings_motion_button: Button
var settings_text_button: Button
var collection_panel: PanelContainer
var collection_grid: GridContainer
var collection_progress_label: Label
var collection_progress_bar: ProgressBar
var home_save_data: Dictionary = {}
var prep_best_label: Label
var prep_title_label: Label
var prep_back_button: Button
var prep_slot_tabs: Array[Button] = []
var prep_summary_label: Label
var prep_stats_label: Label
var prep_weapon_icon: PuffWeaponIcon
var prep_details_box: VBoxContainer
var prep_details_button: Button
var prep_role_label: Label
var prep_desc_label: Label
var prep_hint_label: Label
var prep_mode_chip: Label
var prep_cards: Array[PuffWeaponCard] = []
var prep_module_buttons: Array[Dictionary] = []
var prep_tool_buttons: Array[Dictionary] = []
var prep_grid: GridContainer
var prep_grid_hint_label: Label
var prep_active_slot := 0
var current_loadout: Dictionary = {}

var pause_panel: PanelContainer
var pause_sound_button: Button
var pause_motion_button: Button
var pause_text_button: Button
var exit_confirm_panel: PanelContainer
var bag_panel: PanelContainer
var bag_icon: PuffItemIcon
var bag_name_label: Label
var bag_value_label: Label
var bag_desc_label: Label
var bag_inventory_label: Label
var bag_slot_nodes: Array[PanelContainer] = []
var bag_partner_slot_nodes: Array[PanelContainer] = []
var bag_swap_detail: Label
var bag_swap_button: Button
var bag_partner_button: Button
var info_panel: PanelContainer
var result_panel: PanelContainer
var result_title: Label
var result_message: Label
var result_score: Label
var result_stars: Label
var result_grade: Label
var result_stat_values: Array[Label] = []
var result_stats: Label
var result_new_label: Label
var _result_fx_layer: Control
var result_note: Label
var result_badge: Label
var result_badge_panel: PanelContainer
var result_items: GridContainer
var result_items_title: Label
var result_empty: Label
var overlay_panels: Array[Control] = []
var _overlay_stack: Array[Dictionary] = []
var _focus_backup: Dictionary = {}
var sound_enabled := true
var pending_bag_sim: PuffRunSim
var _last_root_size := Vector2.ZERO


func _ready() -> void:
	root = Control.new()
	root.name = "UIRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	PuffTheme.apply_theme(root)
	var vignette := ColorRect.new()
	vignette.name = "Vignette"
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vignette_shader := load("res://assets/shaders/vignette.gdshader") as Shader
	if vignette_shader != null:
		var vignette_material := ShaderMaterial.new()
		vignette_material.shader = vignette_shader
		vignette.material = vignette_material
	root.add_child(vignette)
	design_root = Control.new()
	design_root.name = "DesignRoot"
	design_root.size = DESIGN
	design_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(design_root)
	run_hud = PuffRunHud.new()
	run_hud.name = "RunHud"
	run_hud.visible = false
	root.add_child(run_hud)
	overlay_host = Control.new()
	overlay_host.name = "OverlayHost"
	overlay_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_host.visible = false
	root.add_child(overlay_host)
	overlay_dim = ColorRect.new()
	overlay_dim.color = Color(0.04, 0.13, 0.12, 0.55)
	overlay_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_host.add_child(overlay_dim)
	overlay_design = Control.new()
	overlay_design.size = DESIGN
	overlay_design.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_host.add_child(overlay_design)
	current_loadout = PuffData.default_loadout()
	_build_home()
	_build_prep()
	_build_pause_panel()
	_build_settings_panel()
	_build_exit_confirm_panel()
	_build_bag_panel()
	_build_info_panel()
	_build_result_panel()
	_build_collection_panel()
	_connect_hud()
	_connect_buttons()
	show_home({})
	call_deferred("_relayout")
	get_viewport().size_changed.connect(_relayout)


func _process(_delta: float) -> void:
	if root.size != _last_root_size:
		_relayout()


func _relayout() -> void:
	if root == null:
		return
	_last_root_size = root.size
	var unsafe := PuffPlatformInfo.safe_insets(root.size)
	var left := float(unsafe.get("left", 0.0))
	var top := float(unsafe.get("top", 0.0))
	var right := float(unsafe.get("right", 0.0))
	var bottom := float(unsafe.get("bottom", 0.0))
	var available := Vector2(maxf(1.0, root.size.x - left - right), maxf(1.0, root.size.y - top - bottom))
	var factor := minf(available.x / DESIGN.x, available.y / DESIGN.y)
	factor = maxf(0.1, factor)
	var offset := Vector2(left, top) + (available - DESIGN * factor) * 0.5
	design_root.scale = Vector2(factor, factor)
	design_root.position = offset
	overlay_design.scale = Vector2(factor, factor)
	overlay_design.position = offset
	for panel in overlay_panels:
		panel.reset_size()
		panel.size = panel.custom_minimum_size
		panel.position = (DESIGN - panel.size) * 0.5


func _connect_buttons() -> void:
	for node in root.find_children("*", "Button", true, false):
		var button := node as Button
		if button == null:
			continue
		if button.accessibility_name.is_empty():
			button.accessibility_name = button.text.replace("\n", " ").strip_edges()
		if button.accessibility_description.is_empty():
			button.accessibility_description = "按下“%s”按钮" % button.accessibility_name
		button.focus_mode = Control.FOCUS_ALL
		button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, PuffDesignTokens.touch_min())
		if not button.pressed.is_connected(_on_any_button):
			button.pressed.connect(_on_any_button)


func _on_any_button() -> void:
	ui_click_requested.emit()


func _connect_hud() -> void:
	run_hud.fire_changed.connect(func(v: bool) -> void: fire_changed.emit(v))
	run_hud.jump_pressed.connect(func() -> void: jump_requested.emit())
	run_hud.switch_pressed.connect(func() -> void: switch_requested.emit())
	run_hud.tool_pressed.connect(func() -> void: tool_requested.emit())
	run_hud.pause_pressed.connect(_on_hud_pause)
	run_hud.back_pressed.connect(_on_hud_back)


func _on_hud_pause() -> void:
	if run_hud.range_mode:
		range_back_requested.emit()
		return
	open_pause_overlay()
	pause_requested.emit()


func open_pause_overlay() -> void:
	if not run_hud.visible or run_hud.range_mode:
		return
	run_hud.set_enabled(false)
	run_hud.set_paused(true)
	_show_overlay(pause_panel, "pause", 0.6)


func _on_hud_back() -> void:
	range_back_requested.emit()


func handle_system_back() -> bool:
	# 返回键只操作最上层；暂停返回继续，退出本局必须经过 main 的确认流程。
	if not _overlay_stack.is_empty():
		var top: Dictionary = _overlay_stack.back()
		var panel := top.get("panel") as Control
		var kind := str(top.get("kind", ""))
		if kind == "pause":
			_resume_from_pause()
			return true
		if kind == "bag":
			# 返回等于“先放着并继续”，避免同一选择面板反复打开。
			_bag_pick("drop")
			return true
		if kind == "result":
			return false
		_close_top_overlay()
		return true
	if run_hud.visible:
		if run_hud.range_mode:
			range_back_requested.emit()
		else:
			open_pause_overlay()
			pause_requested.emit()
		return true
	return false


func _full_screen_control() -> Control:
	var control := Control.new()
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return control


func _label(text: String, size_value: Variant, ink: String = PuffTheme.INK, bold: bool = false) -> Label:
	return PuffTheme.make_label(text, size_value, ink, bold)


func _rarity_ink(hex: String) -> String:
	return PuffTheme.accessible_ink(hex, PuffDesignTokens.color("surface"), 4.5)


func _spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, height)
	return spacer


func _expander() -> Control:
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return spacer


func _pill(text: String, bg: String, ink: String = PuffTheme.INK) -> PanelContainer:
	var panel := PanelContainer.new()
	var box := PuffTheme.stylebox(bg, "", 0, PuffDesignTokens.radius("full", 999), false, 0)
	box.content_margin_left = int(PuffDesignTokens.spacing("sm", 12))
	box.content_margin_right = int(PuffDesignTokens.spacing("sm", 12))
	box.content_margin_top = int(PuffDesignTokens.spacing("xxs", 4))
	box.content_margin_bottom = int(PuffDesignTokens.spacing("xxs", 4))
	panel.add_theme_stylebox_override("panel", box)
	var label := _label(text, "caption", ink, false)
	panel.add_child(label)
	return panel


func _translucent_style(hex: String, alpha: float, border: String = "", border_width: int = 1, radius: int = 28, shadow: bool = true) -> StyleBoxFlat:
	var box := PuffTheme.stylebox(hex, border, border_width, radius, shadow, 0)
	box.bg_color.a = alpha
	return box


func _build_home() -> void:
	home_screen = _full_screen_control()
	home_screen.name = "Home"
	design_root.add_child(home_screen)
	var panel := PanelContainer.new()
	panel.position = Vector2(44, 34)
	panel.custom_minimum_size = Vector2(636, 648)
	panel.size = Vector2(636, 648)
	panel.add_theme_stylebox_override("panel", _translucent_style(PuffDesignTokens.color("surface").to_html(), 0.945, PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("xl", 32), true))
	home_screen.add_child(panel)
	var margin := MarginContainer.new()
	puff_margins(margin, 28, 20, 28, 20)
	panel.add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	scroll.add_child(box)

	var brand := HBoxContainer.new()
	brand.add_theme_constant_override("separation", 10)
	box.add_child(brand)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(44, 44)
	icon.texture = load("res://assets/icons/app_icon.svg") as Texture2D
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.add_child(icon)
	var brand_text := _label("原创企划 · 8–12 岁", "caption", PuffDesignTokens.color("ink_soft").to_html(), true)
	brand_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand.add_child(brand_text)
	brand.add_child(_expander())
	brand.add_child(_pill("无内购", PuffDesignTokens.color("surface_mint").to_html(), PuffDesignTokens.color("success").to_html()))

	box.add_child(_spacer(4))
	var title := _label("泡泡港回收队", "display_lg", PuffDesignTokens.color("ink").to_html(), true)
	box.add_child(title)
	var subtitle := PuffTheme.make_label("带上豆豆，拿核心，赶在巨像醒来前返航。", "body_sm", PuffDesignTokens.color("ink_soft").to_html(), false)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.custom_minimum_size = Vector2(540, 32)
	box.add_child(subtitle)

	box.add_child(_spacer(4))
	var mission := PanelContainer.new()
	mission.add_theme_stylebox_override("panel", PuffTheme.stylebox(PuffDesignTokens.color("surface_mint").to_html(), PuffDesignTokens.color("border_strong").to_html(), 1, PuffDesignTokens.radius("md", 16), false, 0))
	box.add_child(mission)
	var mission_margin := MarginContainer.new()
	puff_margins(mission_margin, 12, 8, 12, 8)
	mission.add_child(mission_margin)
	var mission_label := _label("目标：拿到能量核心，回左上码头。", "caption", PuffDesignTokens.color("success").to_html(), true)
	mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission_margin.add_child(mission_label)
	box.add_child(_spacer(4))
	home_primary_button = PuffTheme.make_button("开始回收", PuffDesignTokens.color("coral_action").to_html(), true, "button_lg", 68)
	home_primary_button.pressed.connect(func() -> void: start_requested.emit())
	box.add_child(home_primary_button)
	var secondary := HBoxContainer.new()
	secondary.add_theme_constant_override("separation", 10)
	box.add_child(secondary)
	var info_button := PuffTheme.make_button("玩法", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
	info_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_button.accessibility_description = "打开三步玩法与操作说明"
	info_button.pressed.connect(show_info)
	secondary.add_child(info_button)
	home_collection_button = PuffTheme.make_button("图鉴", PuffDesignTokens.color("mint").to_html(), false, "button_sm", 68)
	home_collection_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home_collection_button.pressed.connect(show_collection)
	secondary.add_child(home_collection_button)
	home_settings_button = PuffTheme.make_button("设置", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
	home_settings_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home_settings_button.accessibility_description = "打开声音、减少动画和大字设置"
	home_settings_button.pressed.connect(show_settings)
	secondary.add_child(home_settings_button)
	box.add_child(_expander())

	var best_card := PanelContainer.new()
	best_card.add_theme_stylebox_override("panel", _translucent_style(PuffDesignTokens.color("surface_mint").to_html(), 1.0, PuffDesignTokens.color("border_strong").to_html(), 1, PuffDesignTokens.radius("lg", 24), false))
	box.add_child(best_card)
	var best_margin := MarginContainer.new()
	puff_margins(best_margin, 16, 10, 16, 10)
	best_card.add_child(best_margin)
	var best_box := VBoxContainer.new()
	best_box.add_theme_constant_override("separation", 2)
	best_margin.add_child(best_box)
	best_box.add_child(_label("本机最佳", "caption", PuffDesignTokens.color("ink_soft").to_html(), true))
	home_best_label = _label("0 分", "heading_md", PuffDesignTokens.color("success").to_html(), true)
	best_box.add_child(home_best_label)
	home_runs_label = _label("还没有出发记录", "caption", PuffDesignTokens.color("ink_soft").to_html(), false)
	best_box.add_child(home_runs_label)

	var footer := HBoxContainer.new()
	box.add_child(footer)
	var version := str(ProjectSettings.get_setting("application/config/version", "0.0.1"))
	footer.add_child(_label("v%s · MIT / CC BY 4.0" % version, "caption", PuffDesignTokens.color("ink_soft").to_html(), false))
	footer.add_child(_expander())
	footer.add_child(_label("原创美术与音频", "caption", PuffDesignTokens.color("ink_soft").to_html(), false))
	_refresh_setting_buttons()


func puff_margins(container: MarginContainer, left: int, top: int, right: int, bottom: int) -> void:
	container.add_theme_constant_override("margin_left", left)
	container.add_theme_constant_override("margin_top", top)
	container.add_theme_constant_override("margin_right", right)
	container.add_theme_constant_override("margin_bottom", bottom)


func _build_prep() -> void:
	prep_screen = _full_screen_control()
	prep_screen.name = "Prep"
	prep_screen.visible = false
	design_root.add_child(prep_screen)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.15, 0.14, 0.42)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prep_screen.add_child(dim)
	var outer := PanelContainer.new()
	outer.position = Vector2(28, 4)
	outer.size = Vector2(1224, 700)
	outer.add_theme_stylebox_override("panel", _translucent_style(PuffDesignTokens.color("surface_warm").to_html(), 0.975, PuffDesignTokens.color("border_warm").to_html(), 1, PuffDesignTokens.radius("xl", 32), true))
	prep_screen.add_child(outer)
	var margin := MarginContainer.new()
	puff_margins(margin, 22, 8, 22, 8)
	outer.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)

	# 顶栏
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	header.custom_minimum_size.y = 50
	box.add_child(header)
	prep_back_button = PuffTheme.make_button("‹ 港口", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
	prep_back_button.custom_minimum_size.x = 100
	prep_back_button.accessibility_description = "返回港口首页"
	prep_back_button.pressed.connect(func() -> void: prep_back_requested.emit())
	header.add_child(prep_back_button)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 0)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_box)
	prep_title_label = _label("准备回收", "heading_lg", PuffDesignTokens.color("ink").to_html(), true)
	title_box.add_child(prep_title_label)
	title_box.add_child(_label("日落温室 · 单局 4 分钟", "caption", PuffDesignTokens.color("ink_soft").to_html(), false))
	prep_best_label = _label("最佳 0 分", "caption", PuffDesignTokens.color("success").to_html(), true)
	prep_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	prep_best_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	header.add_child(prep_best_label)

	var main_scroll := ScrollContainer.new()
	main_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	main_scroll.follow_focus = true
	main_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(main_scroll)
	var main_row := HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 18)
	main_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_scroll.add_child(main_row)

	# 左：武器库
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(704, 0)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 4)
	main_row.add_child(left)
	var left_title_row := HBoxContainer.new()
	left_title_row.add_child(_label("武器库", "heading_md", PuffDesignTokens.color("ink").to_html(), true))
	left_title_row.add_child(_expander())
	var recommend := PuffTheme.make_button("推荐", PuffDesignTokens.color("mint").to_html(), false, "button_sm", 68)
	recommend.accessibility_description = "恢复推荐的主副武器与模块"
	recommend.pressed.connect(_apply_recommended)
	left_title_row.add_child(recommend)
	prep_mode_chip = _label("当前：主武器", "caption", PuffDesignTokens.color("success").to_html(), true)
	prep_mode_chip.size_flags_horizontal = Control.SIZE_SHRINK_END
	left_title_row.add_child(prep_mode_chip)
	left.add_child(left_title_row)
	var left_hint := _label("点卡片，装入当前槽位", "body_sm", PuffDesignTokens.color("ink_soft").to_html(), false)
	left.add_child(left_hint)
	prep_grid_hint_label = _label("共 8 把 · 下滑查看更多", "caption", PuffDesignTokens.color("success").to_html(), true)
	left.add_child(prep_grid_hint_label)
	prep_grid = GridContainer.new()
	prep_grid.columns = 4
	prep_grid.add_theme_constant_override("h_separation", 8)
	prep_grid.add_theme_constant_override("v_separation", 8)
	left.add_child(prep_grid)
	for weapon in PuffData.weapon_list():
		var card := PuffWeaponCard.new()
		prep_grid.add_child(card)
		card.setup(weapon)
		var weapon_id := str(weapon.get("id", ""))
		card.pressed.connect(_select_weapon.bind(weapon_id))
		prep_cards.append(card)
	left.add_child(_spacer(2))
	left.add_child(_label("手枪备弹无限；配装可先试射。", "caption", PuffDesignTokens.color("ink_soft").to_html(), false))
	left.add_child(_spacer(4))
	var hero_card := PanelContainer.new()
	hero_card.add_theme_stylebox_override("panel", PuffTheme.stylebox(PuffDesignTokens.color("surface_warm").to_html(), PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("md", 16), false, 0))
	left.add_child(hero_card)
	var hero_margin := MarginContainer.new()
	puff_margins(hero_margin, 16, 10, 16, 10)
	hero_card.add_child(hero_margin)
	var hero_box := VBoxContainer.new()
	hero_box.add_theme_constant_override("separation", 2)
	hero_margin.add_child(hero_box)
	prep_role_label = _label("", "body_sm", PuffTheme.TEAL, true)
	hero_box.add_child(prep_role_label)
	prep_desc_label = _label("", "caption", PuffTheme.INK_SOFT, false)
	prep_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_box.add_child(prep_desc_label)
	left.add_child(_expander())

	# 右：配装
	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(400, 0)
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", _translucent_style(PuffDesignTokens.color("surface_mint").to_html(), 1.0, PuffDesignTokens.color("border_strong").to_html(), 1, PuffDesignTokens.radius("lg", 24), false))
	main_row.add_child(right_panel)
	var right_margin := MarginContainer.new()
	puff_margins(right_margin, 14, 12, 14, 12)
	right_panel.add_child(right_margin)
	var right_box := VBoxContainer.new()
	right_box.add_theme_constant_override("separation", 5)
	right_margin.add_child(right_box)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	right_box.add_child(tabs)
	for i in 2:
		var tab := PuffTheme.make_button("主武器" if i == 0 else "副武器", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.accessibility_description = "切换到主武器槽" if i == 0 else "切换到副武器槽"
		tab.pressed.connect(_select_active_slot.bind(i))
		tabs.add_child(tab)
		prep_slot_tabs.append(tab)
	prep_summary_label = _label("", "caption", PuffDesignTokens.color("ink_soft").to_html(), false)
	right_box.add_child(prep_summary_label)
	var icon_card := PanelContainer.new()
	icon_card.add_theme_stylebox_override("panel", PuffTheme.stylebox(PuffDesignTokens.color("surface_mint").to_html(), PuffDesignTokens.color("border_strong").to_html(), 1, PuffDesignTokens.radius("md", 16), false, 10))
	right_box.add_child(icon_card)
	prep_weapon_icon = PuffWeaponIcon.new()
	prep_weapon_icon.custom_minimum_size = Vector2(300, 104)
	prep_weapon_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon_card.add_child(prep_weapon_icon)
	prep_details_button = PuffTheme.make_button("改装", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
	prep_details_button.accessibility_description = "展开或收起模块与随身工具"
	prep_details_button.pressed.connect(func() -> void:
		prep_details_box.visible = not prep_details_box.visible
		prep_details_button.text = "收起" if prep_details_box.visible else "改装"
		PuffTheme.sync_button_accessibility(prep_details_button, "改装详情已展开，按下收起" if prep_details_box.visible else "改装详情已收起，按下展开")
	)
	right_box.add_child(prep_details_button)
	prep_details_box = VBoxContainer.new()
	prep_details_box.add_theme_constant_override("separation", 5)
	prep_details_box.visible = false
	right_box.add_child(prep_details_box)
	prep_details_box.add_child(_label("瞄具", "body_sm", PuffDesignTokens.color("ink").to_html(), true))
	var optic_row := HBoxContainer.new()
	optic_row.add_theme_constant_override("separation", 6)
	prep_details_box.add_child(optic_row)
	for module in PuffData.module_list():
		if str(module.get("slot", "")) != "optic":
			continue
		var button := _make_module_button(module)
		optic_row.add_child(button)
		prep_module_buttons.append({"button": button, "module": module})
	prep_details_box.add_child(_label("机件", "body_sm", PuffDesignTokens.color("ink").to_html(), true))
	var part_row := HBoxContainer.new()
	part_row.add_theme_constant_override("separation", 6)
	prep_details_box.add_child(part_row)
	for module in PuffData.module_list():
		if str(module.get("slot", "")) != "part":
			continue
		var button := _make_module_button(module)
		part_row.add_child(button)
		prep_module_buttons.append({"button": button, "module": module})
	prep_details_box.add_child(_label("工具 3 选 1", "body_sm", PuffDesignTokens.color("ink").to_html(), true))
	var tool_row := HBoxContainer.new()
	tool_row.add_theme_constant_override("separation", 6)
	prep_details_box.add_child(tool_row)
	for tool in PuffData.tool_list():
		var button := _make_tool_button(tool)
		tool_row.add_child(button)
		prep_tool_buttons.append({"button": button, "tool": tool})
	var stats_card := PanelContainer.new()
	stats_card.add_theme_stylebox_override("panel", PuffTheme.stylebox(PuffDesignTokens.color("surface_warm").to_html(), PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("sm", 12), false, 0))
	prep_details_box.add_child(stats_card)
	var stats_margin := MarginContainer.new()
	puff_margins(stats_margin, 12, 8, 12, 8)
	stats_card.add_child(stats_margin)
	var stats_box := VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 1)
	stats_margin.add_child(stats_box)
	stats_box.add_child(_label("枪械数据", "caption", PuffDesignTokens.color("success").to_html(), true))
	prep_stats_label = _label("", "caption", PuffDesignTokens.color("ink_soft").to_html(), false)
	prep_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_box.add_child(prep_stats_label)
	right_box.add_child(_spacer(2))
	var goal_card := PanelContainer.new()
	goal_card.add_theme_stylebox_override("panel", PuffTheme.stylebox(PuffDesignTokens.color("surface_mint").to_html(), "", 0, PuffDesignTokens.radius("sm", 12), false, 0))
	right_box.add_child(goal_card)
	var goal_margin := MarginContainer.new()
	puff_margins(goal_margin, 12, 7, 12, 7)
	goal_card.add_child(goal_margin)
	var goal_label := _label("拿核心后回码头；失败保住普通物资。", "caption", PuffDesignTokens.color("ink_soft").to_html(), false)
	goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_margin.add_child(goal_label)
	right_box.add_child(_expander())

	# 底栏
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	footer.custom_minimum_size.y = 50
	box.add_child(footer)
	var test := PuffTheme.make_button("试射", PuffDesignTokens.color("mint").to_html(), false, "button_md", 68)
	test.custom_minimum_size.x = 150
	test.accessibility_description = "进入靶场试射，不消耗物资"
	test.pressed.connect(_request_test_range)
	footer.add_child(test)
	prep_hint_label = _label("", "caption", PuffDesignTokens.color("ink_soft").to_html(), false)
	prep_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prep_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(prep_hint_label)
	var launch := PuffTheme.make_button("出发 →", PuffDesignTokens.color("coral_action").to_html(), true, "button_lg", 68)
	launch.custom_minimum_size.x = 180
	launch.accessibility_description = "使用当前主副武器、模块和工具开始回收"
	launch.pressed.connect(_request_launch)
	footer.add_child(launch)


func _make_module_button(module: Dictionary) -> Button:
	var button := PuffTheme.make_button("", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 76)
	button.set_meta("base_text", "%s\n%s" % [str(module.get("name", "")), _short_module_text(str(module.get("id", "")))])
	button.text = str(button.get_meta("base_text"))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	button.accessibility_name = str(module.get("name", "模块"))
	button.accessibility_description = "%s。按下为当前武器安装或取消" % _short_module_text(str(module.get("id", "")))
	return button


func _make_tool_button(tool: Dictionary) -> Button:
	var button := PuffTheme.make_button("", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 80)
	button.set_meta("base_text", "%s\n%s" % [str(tool.get("name", "")), _short_tool_text(str(tool.get("id", "")))])
	button.text = str(button.get_meta("base_text"))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	button.accessibility_name = str(tool.get("name", "工具"))
	button.accessibility_description = "%s。按下选择此工具" % _short_tool_text(str(tool.get("id", "")))
	return button


func _short_module_text(module_id: String) -> String:
	match module_id:
		"optic_steady": return "更稳"
		"optic_focus": return "更远"
		"optic_rapid": return "更快"
		"part_mag": return "弹匣+"
		"part_damper": return "移动更稳"
		"part_core": return "伤害+"
		_: return ""


func _short_tool_text(tool_id: String) -> String:
	match tool_id:
		"bubble": return "泡泡网"
		"sonic": return "推开"
		"magnet": return "吸取"
		_: return ""


func show_home(save_data: Dictionary) -> void:
	_hide_overlay()
	home_save_data = save_data.duplicate(true)
	home_screen.visible = true
	prep_screen.visible = false
	run_hud.visible = false
	run_hud.set_enabled(false)
	var best := int(save_data.get("best_score", 0))
	var runs := int(save_data.get("runs", 0))
	var successes := int(save_data.get("successes", 0))
	home_best_label.text = "%d 分" % best
	home_runs_label.text = "成功返航 %d 次 · 共出发 %d 次" % [successes, runs] if runs > 0 else "还没有出发记录"
	if home_collection_button != null:
		var found := 0
		var collection: Dictionary = save_data.get("collection", {})
		for item_id in PuffData.items().keys():
			if int(collection.get(item_id, 0)) > 0:
				found += 1
		home_collection_button.text = "图鉴"
		home_collection_button.accessibility_description = "打开回收图鉴，已发现 %d/%d" % [found, PuffData.items().size()]
	_refresh_setting_buttons()
	call_deferred("_focus_control", home_primary_button)


func show_prep(loadout_data: Dictionary, save_data: Dictionary) -> void:
	_hide_overlay()
	home_screen.visible = false
	prep_screen.visible = true
	run_hud.visible = false
	run_hud.set_enabled(false)
	current_loadout = PuffLoadout.new(loadout_data).to_dict()
	prep_active_slot = 0
	prep_best_label.text = "本机最佳 %d 分" % int(save_data.get("best_score", 0))
	_refresh_prep()
	call_deferred("_focus_control", prep_back_button)


func _select_active_slot(index: int) -> void:
	prep_active_slot = index
	_refresh_prep()


func _apply_recommended() -> void:
	current_loadout = PuffData.default_loadout()
	prep_active_slot = 0
	_refresh_prep()


func _select_weapon(weapon_id: String) -> void:
	var other := 1 - prep_active_slot
	if str(current_loadout["weapons"][other]["id"]) == weapon_id:
		current_loadout["weapons"][other]["id"] = str(current_loadout["weapons"][prep_active_slot]["id"])
	current_loadout["weapons"][prep_active_slot]["id"] = weapon_id
	_refresh_prep()


func _select_module(module_id: String) -> void:
	var module: Dictionary = PuffData.modules().get(module_id, {})
	if module.is_empty():
		return
	var slot := str(module.get("slot", "part"))
	current_loadout["weapons"][prep_active_slot][slot] = module_id
	_refresh_prep()


func _select_tool(tool_id: String) -> void:
	current_loadout["tool"] = tool_id
	_refresh_prep()


func _refresh_prep() -> void:
	if current_loadout.is_empty():
		current_loadout = PuffData.default_loadout()
	var primary := str(current_loadout["weapons"][0]["id"])
	var secondary := str(current_loadout["weapons"][1]["id"])
	for card in prep_cards:
		var id := str(card.weapon.get("id", ""))
		card.set_selected("主" if id == primary else ("副" if id == secondary else ""))
	var weapons := PuffData.weapons()
	var active_weapon := str(current_loadout["weapons"][prep_active_slot]["id"])
	var wdata: Dictionary = weapons.get(active_weapon, {})
	if prep_weapon_icon != null:
		prep_weapon_icon.set_weapon(wdata)
	for i in prep_slot_tabs.size():
		var id := primary if i == 0 else secondary
		var w: Dictionary = weapons.get(id, {})
		var selected := i == prep_active_slot
		prep_slot_tabs[i].text = ("✓ " if selected else "") + ("主 · " if i == 0 else "副 · ") + str(w.get("name", ""))
		PuffTheme.sync_button_accessibility(prep_slot_tabs[i], "%s，%s，当前武器 %s" % ["主武器槽" if i == 0 else "副武器槽", "已选中" if selected else "按下切换", str(w.get("name", ""))])
		_style_tab(prep_slot_tabs[i], selected)
	prep_mode_chip.text = "当前：主武器" if prep_active_slot == 0 else "当前：副武器"
	prep_summary_label.text = "%s · %s" % [str(wdata.get("name", "")), str(wdata.get("class", ""))]
	if prep_role_label != null:
		prep_role_label.text = "%s · %s" % [str(wdata.get("class", "")), str(wdata.get("role", ""))]
	if prep_desc_label != null:
		prep_desc_label.text = str(wdata.get("desc", ""))
	if prep_stats_label != null:
		var effective := PuffLoadout.new(current_loadout).effective_weapon(prep_active_slot)
		prep_stats_label.text = "伤害 %.1f · 射程 %.0f\n弹匣 %d · 换弹 %.1fs" % [
			float(effective.get("damage", 0.0)) * float(effective.get("pellets", 1)),
			float(effective.get("range", 0.0)), int(effective.get("mag", 0)),
			float(effective.get("reload", 0.0))
		]
		prep_stats_label.accessibility_description = "伤害 %.1f，射程 %.1f 米，弹匣 %d，射击间隔 %.2f 秒，换弹 %.2f 秒" % [
			float(effective.get("damage", 0.0)) * float(effective.get("pellets", 1)),
			float(effective.get("range", 0.0)), int(effective.get("mag", 0)),
			float(effective.get("fire_interval", 0.0)), float(effective.get("reload", 0.0))
		]
	var weapon_slot: Dictionary = current_loadout["weapons"][prep_active_slot]
	for entry in prep_module_buttons:
		var module: Dictionary = entry["module"]
		var button: Button = entry["button"]
		var slot := str(module.get("slot", "part"))
		var selected := str(weapon_slot.get(slot, "")) == str(module.get("id", ""))
		button.text = ("✓ " if selected else "") + str(button.get_meta("base_text", ""))
		PuffTheme.sync_button_accessibility(button, "%s，%s" % [str(module.get("name", "")), "已安装" if selected else "按下安装"])
		_style_chip(button, selected, str(module.get("color", PuffTheme.TEAL)))
	for entry in prep_tool_buttons:
		var tool: Dictionary = entry["tool"]
		var button: Button = entry["button"]
		var selected := str(current_loadout.get("tool", "bubble")) == str(tool.get("id", ""))
		button.text = ("✓ " if selected else "") + str(button.get_meta("base_text", ""))
		PuffTheme.sync_button_accessibility(button, "%s，%s" % [str(tool.get("name", "")), "已选择" if selected else "按下选择"])
		_style_chip(button, selected, str(tool.get("color", PuffTheme.TEAL)))
	var a: Dictionary = weapons.get(primary, {})
	var b: Dictionary = weapons.get(secondary, {})
	prep_hint_label.text = "主 %s · 副 %s" % [str(a.get("name", "")), str(b.get("name", ""))]


func _style_tab(button: Button, selected: bool) -> void:
	var normal: StyleBoxFlat
	if selected:
		normal = PuffTheme.stylebox(PuffDesignTokens.color("primary").to_html(), PuffDesignTokens.color("success").to_html(), 2, PuffDesignTokens.radius("sm", 12), true, 8)
	else:
		normal = PuffTheme.stylebox(PuffDesignTokens.color("surface").to_html(), PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("sm", 12), false, 8)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = normal.bg_color.lightened(0.08)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = normal.bg_color.darkened(0.08)
	pressed.content_margin_top += 4
	pressed.content_margin_bottom = maxi(0, pressed.content_margin_bottom - 4)
	button.add_theme_stylebox_override("pressed", pressed)
	var text_color := PuffDesignTokens.color("surface") if selected else PuffDesignTokens.color("ink")
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", text_color)
	button.add_theme_color_override("font_pressed_color", text_color)
	button.add_theme_color_override("font_focus_color", text_color)


func _style_chip(button: Button, selected: bool, accent_hex: String) -> void:
	var accent := PuffTheme.color(accent_hex)
	var bg_color := accent.lightened(0.48) if selected else PuffDesignTokens.color("surface")
	var border_color := accent.darkened(0.12) if selected else PuffDesignTokens.color("border")
	var normal := PuffTheme.stylebox(bg_color.to_html(), border_color.to_html(), 2 if selected else 1, PuffDesignTokens.radius("sm", 12), selected, 8)
	normal.content_margin_left = 8
	normal.content_margin_right = 8
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg_color.lightened(0.06)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg_color.darkened(0.06)
	pressed.content_margin_top += 4
	pressed.content_margin_bottom = maxi(0, pressed.content_margin_bottom - 4)
	button.add_theme_stylebox_override("pressed", pressed)
	var text_color := PuffDesignTokens.color("ink") if selected else PuffDesignTokens.color("ink_soft")
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", PuffDesignTokens.color("ink"))
	button.add_theme_color_override("font_pressed_color", text_color)
	button.add_theme_color_override("font_focus_color", text_color)


func _request_launch() -> void:
	var normalized := PuffLoadout.new(current_loadout).to_dict()
	current_loadout = normalized
	launch_requested.emit(normalized)


func _request_test_range() -> void:
	var normalized := PuffLoadout.new(current_loadout).to_dict()
	current_loadout = normalized
	test_range_requested.emit(normalized)


func show_run_hud(run_sim: PuffRunSim, world: PuffWorldView, is_range: bool = false) -> void:
	_hide_overlay()
	home_screen.visible = false
	prep_screen.visible = false
	run_hud.visible = true
	run_hud.attach(run_sim, world)
	run_hud.set_range_mode(is_range)
	run_hud.set_paused(false)
	run_hud.set_bag_open(false)
	run_hud.set_enabled(true)


func hide_run_hud() -> void:
	run_hud.visible = false
	run_hud.set_enabled(false)


func resume_after_choice() -> void:
	run_hud.set_bag_open(false)
	run_hud.set_enabled(true)


func set_hud_enabled(value: bool) -> void:
	run_hud.set_enabled(value)


func push_toast(text: String, color: String = "#FFF3D6", duration: float = 3.4) -> void:
	if run_hud.visible:
		run_hud.push_toast(text, color, duration)


func set_sound_enabled(value: bool) -> void:
	sound_enabled = value
	_refresh_setting_buttons()


func _refresh_setting_buttons() -> void:
	var sound_text := "声音：开" if sound_enabled else "声音：关"
	var sound_desc := "声音已开启，按下关闭" if sound_enabled else "声音已关闭，按下开启"
	var motion_text := "减少动画：开" if PuffAccessibility.reduced_motion else "减少动画：关"
	var motion_desc := "减少动画已开启，按下恢复动效" if PuffAccessibility.reduced_motion else "减少动画已关闭，按下关闭脉冲、呼吸和闪烁"
	var text_text := "大字：开" if PuffAccessibility.large_text else "大字：关"
	var text_desc := "大字号已开启，按下恢复" if PuffAccessibility.large_text else "大字号已关闭，按下放大文字"
	if home_sound_button != null:
		home_sound_button.text = sound_text
		PuffTheme.sync_button_accessibility(home_sound_button, sound_desc)
	if pause_sound_button != null:
		pause_sound_button.text = sound_text
		PuffTheme.sync_button_accessibility(pause_sound_button, sound_desc)
	if home_motion_button != null:
		home_motion_button.text = motion_text
		PuffTheme.sync_button_accessibility(home_motion_button, motion_desc)
	if pause_motion_button != null:
		pause_motion_button.text = motion_text
		PuffTheme.sync_button_accessibility(pause_motion_button, motion_desc)
	if home_text_button != null:
		home_text_button.text = text_text
		PuffTheme.sync_button_accessibility(home_text_button, text_desc)
	if pause_text_button != null:
		pause_text_button.text = text_text
		PuffTheme.sync_button_accessibility(pause_text_button, text_desc)


func _on_motion_pressed() -> void:
	PuffAccessibility.reduced_motion = not PuffAccessibility.reduced_motion
	_refresh_setting_buttons()
	reduced_motion_changed.emit(PuffAccessibility.reduced_motion)


func _on_text_pressed() -> void:
	PuffAccessibility.large_text = not PuffAccessibility.large_text
	refresh_accessibility_ui()
	large_text_changed.emit(PuffAccessibility.large_text)


func refresh_accessibility_ui() -> void:
	PuffTheme.refresh_accessibility(root)
	_refresh_setting_buttons()
	if run_hud != null:
		run_hud.queue_redraw()
	for node in root.find_children("*", "", true, false):
		if node is PuffMeter:
			(node as PuffMeter).refresh_layout()
		elif node is PuffWeaponCard:
			(node as PuffWeaponCard).refresh_layout()
	call_deferred("_relayout")


func _on_sound_pressed() -> void:
	sound_enabled = not sound_enabled
	set_sound_enabled(sound_enabled)
	sound_toggle_requested.emit()


func _build_pause_panel() -> void:
	pause_panel = _make_overlay_panel(Vector2(560, 680), PuffDesignTokens.color("surface").to_html())
	var margin := MarginContainer.new()
	puff_margins(margin, 24, 16, 24, 16)
	pause_panel.add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	scroll.add_child(box)
	box.add_child(_label("已暂停", "heading_lg", PuffDesignTokens.color("ink").to_html(), true))
	box.add_child(_label("时间已停止。", "body_sm", PuffDesignTokens.color("ink_soft").to_html(), false))
	box.add_child(_spacer(4))
	var resume := PuffTheme.make_button("继续", PuffDesignTokens.color("coral_action").to_html(), true, "button_md", 68)
	resume.accessibility_description = "继续当前回收行动"
	resume.pressed.connect(_resume_from_pause)
	box.add_child(resume)
	pause_sound_button = PuffTheme.make_button("声音", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
	pause_sound_button.pressed.connect(_on_sound_pressed)
	box.add_child(pause_sound_button)
	pause_motion_button = PuffTheme.make_button("动效", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
	pause_motion_button.pressed.connect(_on_motion_pressed)
	box.add_child(pause_motion_button)
	pause_text_button = PuffTheme.make_button("大字", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
	pause_text_button.pressed.connect(_on_text_pressed)
	box.add_child(pause_text_button)
	var home := PuffTheme.make_button("回港口", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
	home.accessibility_description = "打开结束本局确认"
	home.pressed.connect(_home_from_pause)
	box.add_child(home)
	box.add_child(_expander())
	var hint := _label("返回键继续；结束本局需确认。", "caption", PuffDesignTokens.color("ink_soft").to_html(), false)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	_refresh_setting_buttons()


func _build_settings_panel() -> void:
	settings_panel = _make_overlay_panel(Vector2(560, 520), PuffDesignTokens.color("surface_warm").to_html())
	var margin := MarginContainer.new()
	puff_margins(margin, 28, 24, 28, 24)
	settings_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)
	box.add_child(_label("设置", "heading_lg", PuffDesignTokens.color("ink").to_html(), true))
	box.add_child(_label("声音、动画和字号都只保存在本机。", "body_sm", PuffDesignTokens.color("ink_soft").to_html(), false))
	settings_sound_button = PuffTheme.make_button("声音：开", PuffDesignTokens.color("primary").to_html(), false, "button_md", 68)
	settings_sound_button.pressed.connect(_on_sound_pressed)
	box.add_child(settings_sound_button)
	settings_motion_button = PuffTheme.make_button("减少动画：关", PuffDesignTokens.color("primary").to_html(), false, "button_md", 68)
	settings_motion_button.pressed.connect(_on_motion_pressed)
	box.add_child(settings_motion_button)
	settings_text_button = PuffTheme.make_button("大字：关", PuffDesignTokens.color("primary").to_html(), false, "button_md", 68)
	settings_text_button.pressed.connect(_on_text_pressed)
	box.add_child(settings_text_button)
	box.add_child(_expander())
	var done := PuffTheme.make_button("完成", PuffDesignTokens.color("coral_action").to_html(), true, "button_md", 68)
	done.pressed.connect(_close_top_overlay)
	box.add_child(done)
	home_sound_button = settings_sound_button
	home_motion_button = settings_motion_button
	home_text_button = settings_text_button
	_refresh_setting_buttons()


func show_settings() -> void:
	_show_overlay(settings_panel, "settings", 0.58)


func _build_exit_confirm_panel() -> void:
	exit_confirm_panel = _make_overlay_panel(Vector2(480, 380), PuffDesignTokens.color("surface").to_html())
	var margin := MarginContainer.new()
	puff_margins(margin, 24, 16, 24, 16)
	exit_confirm_panel.add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)
	box.add_child(_label("结束本局？", "heading_md", PuffDesignTokens.color("ink").to_html(), true))
	box.add_child(_label("当前进度不会保存。", "body_sm", PuffDesignTokens.color("ink_soft").to_html(), false))
	box.add_child(_spacer(8))
	var cancel := PuffTheme.make_button("继续本局", PuffDesignTokens.color("coral_action").to_html(), true, "button_md", 68)
	cancel.accessibility_description = "取消结束，回到暂停页"
	cancel.pressed.connect(_cancel_exit)
	box.add_child(cancel)
	var confirm := PuffTheme.make_button("结束", PuffDesignTokens.color("danger").to_html(), false, "button_md", 68)
	confirm.accessibility_description = "确认结束本局并返回港口，当前进度不会保存"
	confirm.pressed.connect(_confirm_exit)
	box.add_child(confirm)


func _resume_from_pause() -> void:
	_hide_overlay()
	run_hud.set_paused(false)
	run_hud.set_enabled(true)
	resume_requested.emit()


func _home_from_pause() -> void:
	_show_overlay(exit_confirm_panel, "exit_confirm", 0.66)


func _cancel_exit() -> void:
	_close_top_overlay()


func _confirm_exit() -> void:
	_hide_overlay()
	run_hud.visible = false
	run_hud.set_enabled(false)
	exit_run_confirmed.emit()


func _build_bag_panel() -> void:
	bag_panel = _make_overlay_panel(Vector2(780, 700), PuffDesignTokens.color("surface").to_html())
	var margin := MarginContainer.new()
	puff_margins(margin, 28, 22, 28, 22)
	bag_panel.add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	scroll.add_child(box)
	box.add_child(_label("背包满了", "heading_md", PuffDesignTokens.color("ink").to_html(), true))
	var preview := HBoxContainer.new()
	preview.add_theme_constant_override("separation", 16)
	box.add_child(preview)
	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(100, 100)
	icon_frame.add_theme_stylebox_override("panel", PuffTheme.stylebox(PuffDesignTokens.color("border").to_html(), PuffDesignTokens.color("border_strong").to_html(), 1, PuffDesignTokens.radius("lg", 24), false, 0))
	preview.add_child(icon_frame)
	var icon_margin := MarginContainer.new()
	puff_margins(icon_margin, 12, 12, 12, 12)
	icon_frame.add_child(icon_margin)
	bag_icon = PuffItemIcon.new()
	icon_margin.add_child(bag_icon)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 3)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.add_child(info)
	bag_name_label = _label("", "heading_md", PuffDesignTokens.color("ink").to_html(), true)
	info.add_child(bag_name_label)
	bag_value_label = _label("", "body_sm", PuffDesignTokens.color("success").to_html(), true)
	info.add_child(bag_value_label)
	bag_desc_label = _label("", "caption", PuffDesignTokens.color("ink_soft").to_html(), false)
	bag_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(bag_desc_label)
	bag_inventory_label = _label("", "caption", PuffDesignTokens.color("ink_soft").to_html(), false)
	bag_inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bag_inventory_label.custom_minimum_size = Vector2(0, 48)
	box.add_child(bag_inventory_label)
	var slot_row := HBoxContainer.new()
	slot_row.add_theme_constant_override("separation", 4)
	box.add_child(slot_row)
	var bag_caption := _label("背包", "caption", PuffTheme.INK_SOFT, true)
	bag_caption.custom_minimum_size.x = 36
	slot_row.add_child(bag_caption)
	for i in 6:
		var slot := _make_bag_slot()
		slot_row.add_child(slot)
		bag_slot_nodes.append(slot)
	var partner_caption := _label("豆豆", "caption", PuffTheme.INK_SOFT, true)
	partner_caption.custom_minimum_size.x = 40
	slot_row.add_child(partner_caption)
	for i in 2:
		var slot := _make_bag_slot()
		slot_row.add_child(slot)
		bag_partner_slot_nodes.append(slot)
	var footer_box := VBoxContainer.new()
	footer_box.add_theme_constant_override("separation", 6)
	layout.add_child(footer_box)
	footer_box.add_child(_spacer(2))
	bag_swap_button = PuffTheme.make_button("换下最低", PuffDesignTokens.color("coral_action").to_html(), true, "button_sm", 68)
	bag_swap_button.accessibility_description = "换下背包中每格价值最低的物资"
	bag_swap_button.pressed.connect(_bag_pick.bind("swap"))
	footer_box.add_child(bag_swap_button)
	bag_swap_detail = _label("", "caption", PuffDesignTokens.color("ink_soft").to_html(), false)
	bag_swap_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer_box.add_child(bag_swap_detail)
	bag_partner_button = PuffTheme.make_button("交给豆豆", PuffDesignTokens.color("mint").to_html(), false, "button_sm", 68)
	bag_partner_button.accessibility_description = "把当前物资放进豆豆的两格背包"
	bag_partner_button.pressed.connect(_bag_pick.bind("partner"))
	footer_box.add_child(bag_partner_button)
	var ignore := PuffTheme.make_button("先放着", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
	ignore.accessibility_description = "不拿当前物资，继续探索"
	ignore.pressed.connect(_bag_pick.bind("drop"))
	footer_box.add_child(ignore)
	var note := _label("核心必须带回；失败保留普通物资。", "caption", PuffDesignTokens.color("ink_soft").to_html(), false)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer_box.add_child(note)


func _make_bag_slot() -> PanelContainer:
	var slot := PanelContainer.new()
	slot.custom_minimum_size = Vector2(31, 27)
	slot.add_theme_stylebox_override("panel", PuffTheme.stylebox(PuffDesignTokens.color("surface_warm").to_html(), PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("xs", 8), false, 0))
	return slot


func _refresh_bag_slots(inv: PuffInventory, partner: PuffInventory) -> void:
	for slot in bag_slot_nodes:
		slot.add_theme_stylebox_override("panel", PuffTheme.stylebox(PuffDesignTokens.color("surface_warm").to_html(), PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("xs", 8), false, 0))
	for slot in bag_partner_slot_nodes:
		slot.add_theme_stylebox_override("panel", PuffTheme.stylebox(PuffDesignTokens.color("surface_warm").to_html(), PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("xs", 8), false, 0))
	var cursor := 0
	for item in inv.items:
		var slots := maxi(1, int(item.get("slots", 1)))
		var col := PuffTheme.color(str(item.get("color", "#FFD166")))
		for i in slots:
			if cursor + i < bag_slot_nodes.size():
				bag_slot_nodes[cursor + i].add_theme_stylebox_override("panel", PuffTheme.stylebox(col.darkened(0.05).to_html(), col.darkened(0.28).to_html(), 2, 7, false, 0))
		cursor += slots
	cursor = 0
	for item in partner.items:
		var slots := maxi(1, int(item.get("slots", 1)))
		var col := PuffTheme.color(str(item.get("color", "#FFD166")))
		for i in slots:
			if cursor + i < bag_partner_slot_nodes.size():
				bag_partner_slot_nodes[cursor + i].add_theme_stylebox_override("panel", PuffTheme.stylebox(col.darkened(0.05).to_html(), col.darkened(0.28).to_html(), 2, 7, false, 0))
		cursor += slots


func _inventory_summary(inv: PuffInventory, capacity: int) -> String:
	var names: Array[String] = []
	for item in inv.items:
		names.append(str(item.get("name", "物资")))
	var lines: Array[String] = []
	for i in range(0, names.size(), 2):
		lines.append("、".join(names.slice(i, mini(names.size(), i + 2))))
	return "背包 %d/%d：%s" % [inv.used_slots(), capacity, "\n".join(lines) if not lines.is_empty() else "空"]


func show_bag_prompt(run_sim: PuffRunSim) -> void:
	pending_bag_sim = run_sim
	if run_sim.pending_pickup.is_empty():
		return
	var template: Dictionary = run_sim.pending_pickup["template"]
	bag_icon.set_item(template)
	bag_name_label.text = str(template.get("name", "物资"))
	var rarity_color := str(template.get("rarity_color", "#5BC0BE"))
	var slots := maxi(1, int(template.get("slots", 1)))
	var value := int(template.get("value", 0))
	bag_value_label.text = "%s · %d 分 · %d 格" % [str(template.get("rarity_name", "普通")), value, slots]
	bag_value_label.add_theme_color_override("font_color", PuffTheme.color(_rarity_ink(rarity_color)))
	bag_desc_label.text = str(template.get("desc", ""))
	bag_inventory_label.text = _inventory_summary(run_sim.inventory, run_sim.inventory.capacity) + "
" + _inventory_summary(run_sim.partner_inventory, run_sim.partner_inventory.capacity).replace("背包", "豆豆")
	_refresh_bag_slots(run_sim.inventory, run_sim.partner_inventory)
	var plan: Dictionary = run_sim.swap_plan_for_pending()
	var plan_entries: Array = plan.get("entries", [])
	bag_swap_button.disabled = not bool(plan.get("fits", false))
	if bag_swap_button.disabled:
		bag_swap_button.text = "还差 %d 格" % int(plan.get("need", 0))
		bag_swap_detail.text = "核心不能丢；放不下就先留着。"
		PuffTheme.sync_button_accessibility(bag_swap_button, "还差 %d 格，核心不能丢，放不下就先留着" % int(plan.get("need", 0)))
	elif plan_entries.is_empty():
		bag_swap_button.text = "收进背包"
		bag_swap_detail.text = "拿后 %d/%d 格。" % [run_sim.inventory.used_slots() + slots, run_sim.inventory.capacity]
		PuffTheme.sync_button_accessibility(bag_swap_button, "收进背包，拿后 %d/%d 格" % [run_sim.inventory.used_slots() + slots, run_sim.inventory.capacity])
	else:
		var names: Array[String] = []
		for item in plan_entries:
			names.append(str(item.get("name", "物资")))
		var freed := int(plan.get("freed", 0))
		bag_swap_button.text = "换下 %d 件，腾 %d 格" % [names.size(), freed]
		bag_swap_detail.text = "会放下：%s" % "、".join(names)
		PuffTheme.sync_button_accessibility(bag_swap_button, "换下 %d 件，腾出 %d 格。会放下：%s" % [names.size(), freed, "、".join(names)])
	bag_partner_button.disabled = not run_sim.can_partner_take_pending()
	if bag_partner_button.disabled:
		bag_partner_button.text = "豆豆没空位"
		PuffTheme.sync_button_accessibility(bag_partner_button, "豆豆没空位，当前物资交给豆豆会超容量")
	else:
		bag_partner_button.text = "交给豆豆 %d/2" % run_sim.partner_inventory.used_slots()
		PuffTheme.sync_button_accessibility(bag_partner_button, "交给豆豆，当前 %d/2 格" % run_sim.partner_inventory.used_slots())
	run_hud.set_bag_open(true)
	run_hud.set_enabled(false)
	_show_overlay(bag_panel, "bag", 0.6)


func _bag_pick(mode: String) -> void:
	_hide_overlay()
	bag_choice.emit(mode)


func _build_info_panel() -> void:
	info_panel = _make_overlay_panel(Vector2(1040, 680), PuffDesignTokens.color("surface_warm").to_html())
	var margin := MarginContainer.new()
	puff_margins(margin, 30, 24, 30, 24)
	info_panel.add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)
	box.add_child(_label("三步玩", "heading_lg", PuffDesignTokens.color("ink").to_html(), true))
	var intro := _label("搜集、取舍，再平安返航。", "body_sm", PuffDesignTokens.color("ink_soft").to_html(), false)
	box.add_child(intro)
	box.add_child(_spacer(4))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	row.add_child(_info_step("1", "探索", "靠近发光物资自动拾取。背包 6 格，豆豆 2 格。", PuffDesignTokens.color("surface").to_html()))
	row.add_child(_info_step("2", "开路", "选 2 把枪。自动瞄准；护盾机器人绕侧或推开。", PuffDesignTokens.color("surface_mint").to_html()))
	row.add_child(_info_step("3", "返航", "核心在右下塔。带回后到左上门站 2.5 秒。", PuffDesignTokens.color("surface").to_html()))
	box.add_child(_spacer(4))
	box.add_child(_label("下滑查看操作说明", "caption", PuffDesignTokens.color("success").to_html(), true))
	var controls := _label("触屏：左摇杆移动，右侧开火、冲刺、换枪、工具。
键盘：WASD/方向键，空格冲刺，J 开火，Q 换枪，E 工具，R 换弹，Esc 暂停。", "caption", PuffDesignTokens.color("ink_soft").to_html(), false)
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(controls)
	box.add_child(_expander())
	var close := PuffTheme.make_button("知道了", PuffDesignTokens.color("coral_action").to_html(), true, "button_md", 68)
	close.accessibility_description = "关闭玩法说明"
	close.pressed.connect(_close_top_overlay)
	layout.add_child(close)


func _info_step(number: String, title: String, body: String, bg: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", PuffTheme.stylebox(bg, PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("md", 16), false, 0))
	var margin := MarginContainer.new()
	puff_margins(margin, 16, 14, 16, 14)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	margin.add_child(box)
	var number_label := _label(number, "heading_md", PuffDesignTokens.color("coral_text").to_html(), true)
	box.add_child(number_label)
	box.add_child(_label(title, "body_md", PuffDesignTokens.color("ink").to_html(), true))
	var body_label := _label(body, "body_sm", PuffDesignTokens.color("ink_soft").to_html(), false)
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.custom_minimum_size = Vector2(0, 84)
	box.add_child(body_label)
	return panel


func show_info() -> void:
	_show_overlay(info_panel, "info", 0.62)


func _build_result_panel() -> void:
	result_panel = _make_overlay_panel(Vector2(1020, 680), PuffDesignTokens.color("surface_warm").to_html())
	var margin := MarginContainer.new()
	puff_margins(margin, 28, 24, 28, 22)
	result_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)
	var main_scroll := ScrollContainer.new()
	main_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	main_scroll.follow_focus = true
	main_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(main_scroll)
	var main_row := HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 22)
	main_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_scroll.add_child(main_row)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(380, 0)
	left.add_theme_constant_override("separation", 4)
	main_row.add_child(left)
	result_title = _label("返航成功", "heading_lg", PuffDesignTokens.color("success").to_html(), true)
	left.add_child(result_title)
	result_message = _label("", "body_sm", PuffDesignTokens.color("ink_soft").to_html(), false)
	result_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_message.custom_minimum_size = Vector2(380, 52)
	left.add_child(result_message)
	result_score = _label("0", "display_lg", PuffDesignTokens.color("coral_text").to_html(), true)
	left.add_child(result_score)
	var grade_row := HBoxContainer.new()
	grade_row.add_theme_constant_override("separation", 10)
	left.add_child(grade_row)
	result_stars = _label("★★★", "heading_md", PuffDesignTokens.color("gold_text").to_html(), true)
	grade_row.add_child(result_stars)
	result_grade = _label("", "body_md", PuffDesignTokens.color("success").to_html(), true)
	result_grade.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	grade_row.add_child(result_grade)
	var badge_row := HBoxContainer.new()
	badge_row.add_theme_constant_override("separation", 8)
	left.add_child(badge_row)
	result_badge_panel = PanelContainer.new()
	result_badge_panel.add_theme_stylebox_override("panel", PuffTheme.stylebox(PuffDesignTokens.color("surface_mint").to_html(), PuffDesignTokens.color("border_strong").to_html(), 1, PuffDesignTokens.radius("sm", 12), false, 0))
	var badge_margin := MarginContainer.new()
	puff_margins(badge_margin, 10, 3, 10, 3)
	result_badge_panel.add_child(badge_margin)
	result_badge = _label("新纪录", "caption", PuffDesignTokens.color("success").to_html(), true)
	badge_margin.add_child(result_badge)
	badge_row.add_child(result_badge_panel)
	var stat_row := GridContainer.new()
	stat_row.columns = 2
	stat_row.add_theme_constant_override("h_separation", 6)
	stat_row.add_theme_constant_override("v_separation", 6)
	left.add_child(stat_row)
	for caption in ["击败", "命中率", "剩余时间", "带回种类"]:
		var stat_pill := PanelContainer.new()
		stat_pill.custom_minimum_size = Vector2(170, 58)
		stat_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat_pill.add_theme_stylebox_override("panel", PuffTheme.stylebox(PuffDesignTokens.color("surface_soft").to_html(), PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("sm", 12), false, 0))
		var stat_margin := MarginContainer.new()
		puff_margins(stat_margin, 8, 5, 8, 5)
		stat_pill.add_child(stat_margin)
		var stat_box := VBoxContainer.new()
		stat_box.add_theme_constant_override("separation", 0)
		stat_margin.add_child(stat_box)
		var stat_value := _label("-", "body_md", PuffDesignTokens.color("ink").to_html(), true)
		stat_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stat_box.add_child(stat_value)
		var stat_caption := _label(caption, "caption", PuffDesignTokens.color("ink_soft").to_html(), false)
		stat_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stat_box.add_child(stat_caption)
		stat_row.add_child(stat_pill)
		result_stat_values.append(stat_value)
	result_stats = _label("", "caption", PuffDesignTokens.color("ink_soft").to_html(), false)
	left.add_child(result_stats)
	result_new_label = _label("", "caption", _rarity_ink(PuffTheme.YELLOW), true)
	result_new_label.visible = false
	left.add_child(result_new_label)
	left.add_child(_spacer(2))
	var best_note := PanelContainer.new()
	best_note.add_theme_stylebox_override("panel", PuffTheme.stylebox(PuffDesignTokens.color("surface_mint").to_html(), "", 0, PuffDesignTokens.radius("md", 16), false, 0))
	left.add_child(best_note)
	var best_margin := MarginContainer.new()
	puff_margins(best_margin, 14, 10, 14, 10)
	best_note.add_child(best_margin)
	result_note = _label("", "caption", PuffDesignTokens.color("ink").to_html(), false)
	result_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	best_margin.add_child(result_note)
	left.add_child(_expander())
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	main_row.add_child(right)
	result_items_title = _label("带回清单", "body_md", PuffDesignTokens.color("ink").to_html(), true)
	right.add_child(result_items_title)
	result_items = GridContainer.new()
	result_items.columns = 2
	result_items.add_theme_constant_override("h_separation", 8)
	result_items.add_theme_constant_override("v_separation", 7)
	result_items.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(result_items)
	result_empty = _label("背包空空的，但人回来了。", "caption", PuffDesignTokens.color("ink_soft").to_html(), false)
	result_empty.visible = false
	right.add_child(result_empty)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	box.add_child(footer)
	var retry := PuffTheme.make_button("再来一次", PuffDesignTokens.color("coral_action").to_html(), true, "button_md", 68)
	retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retry.accessibility_description = "使用相同配装再开始一局"
	retry.pressed.connect(func() -> void: retry_requested.emit())
	footer.add_child(retry)
	var home := PuffTheme.make_button("回港口", PuffDesignTokens.color("primary").to_html(), false, "button_md", 68)
	home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home.accessibility_description = "返回港口首页"
	home.pressed.connect(func() -> void: home_requested.emit())
	footer.add_child(home)


func show_result(result: Dictionary, best_before: int = 0) -> void:
	run_hud.visible = false
	run_hud.set_enabled(false)
	var success := bool(result.get("success", false))
	var reason := str(result.get("reason", "time"))
	result_title.text = "返航成功" if success else ("巨像追上了" if reason == "pursuit" else ("护盾被冲散了" if reason == "shields" else "这次没赶上"))
	result_title.add_theme_color_override("font_color", PuffDesignTokens.color("success" if success else "coral_text"))
	var shots := int(result.get("shots", 0))
	var hits := int(result.get("hits", 0))
	var accuracy := 0 if shots <= 0 else int(round(float(hits) / float(shots) * 100.0))
	var carried_count := (result.get("items", []) as Array).size() if success else (result.get("kept", []) as Array).size()
	var score := int(result.get("score", 0))
	if success:
		result_message.text = "平安返航，物资已登记。"
	elif reason == "pursuit":
		result_message.text = "%d 件普通物资已保住，核心下次再带回来。" % carried_count
	elif reason == "shields":
		result_message.text = "豆豆拉你们返航，保住 %d 件物资。" % carried_count
	else:
		result_message.text = "这次没赶上，保住 %d 件物资。" % carried_count
	result_score.text = "0 分"
	if PuffAccessibility.reduced_motion:
		_set_result_score(float(score))
	else:
		var score_tween := create_tween()
		score_tween.tween_method(_set_result_score, 0.0, float(score), PuffDesignTokens.motion("slow", 0.8))
	var stars := 0
	var grade := "勇气可嘉"
	if success:
		if carried_count >= 6 or score >= 180:
			stars = 3
			grade = "满载而归"
		elif carried_count >= 3 or score >= 120:
			stars = 2
			grade = "稳稳返航"
		else:
			stars = 1
			grade = "安全返航"
	result_stars.text = "★".repeat(stars) + "☆".repeat(3 - stars)
	result_stars.visible = success
	if PuffAccessibility.reduced_motion:
		result_stars.modulate = Color.WHITE
		result_stars.scale = Vector2.ONE
	else:
		result_stars.modulate = Color(1, 1, 1, 0)
		result_stars.scale = Vector2(0.55, 0.55)
		var star_tween := create_tween().set_parallel(true)
		star_tween.tween_property(result_stars, "modulate:a", 1.0, PuffDesignTokens.motion("quick", 0.2)).set_delay(0.3)
		star_tween.tween_property(result_stars, "scale", Vector2.ONE, PuffDesignTokens.motion("standard", 0.36)).set_delay(0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	result_grade.text = grade
	result_grade.add_theme_color_override("font_color", PuffDesignTokens.color("success" if success else "coral_text"))
	if result_stat_values.size() == 4:
		result_stat_values[0].text = "%d" % int(result.get("kills", 0))
		result_stat_values[1].text = "%d%%" % accuracy
		result_stat_values[2].text = PuffTheme.format_time(float(result.get("time_left", 0.0)))
		result_stat_values[3].text = "%d" % carried_count
	var is_record := success and score > best_before
	if result_badge_panel != null:
		result_badge_panel.visible = is_record
	result_badge.text = "新纪录" if is_record else ""
	var collection: Dictionary = result.get("collection", {})
	var collection_suffix := ""
	if not collection.is_empty():
		collection_suffix = "图鉴 %d/%d" % [int(collection.get("found", 0)), int(collection.get("total", 0))]
	result_stats.text = collection_suffix if collection_suffix != "" else "本局分数计入港口记录。"
	result_new_label.visible = int(collection.get("new", 0)) > 0
	result_new_label.text = "NEW · 新发现 %d 种" % int(collection.get("new", 0))
	if success:
		_spawn_result_confetti()
	if bool(result.get("has_core", false)):
		if success:
			result_note.text = "核心已登记。%s" % ("提前返航 +%d 分。" % int(result.get("bonus", 0)) if int(result.get("bonus", 0)) > 0 else "物资计入本局分数。")
		else:
			result_note.text = "核心被豆豆护住，但还没真正返航。"
	elif reason == "pursuit":
		result_note.text = "核心被收走。下次拿到就返航。"
	else:
		result_note.text = "核心没带回。下次先找核心。"
	result_items_title.text = ("带回清单 · %d 件" % carried_count) if success else ("保住的物资 · %d 件" % carried_count)
	for child in result_items.get_children():
		child.queue_free()
	var entries: Array = result.get("items", []) if success else result.get("kept", [])
	for item in entries:
		result_items.add_child(_result_item(item))
	result_empty.visible = entries.is_empty()
	_show_overlay(result_panel, "result", 0.74)


func _set_result_score(value: float) -> void:
	if result_score != null:
		result_score.text = "%d 分" % int(round(value))


func _spawn_result_confetti() -> void:
	if PuffAccessibility.reduced_motion:
		return
	if _result_fx_layer != null and is_instance_valid(_result_fx_layer):
		_result_fx_layer.queue_free()
	_result_fx_layer = Control.new()
	_result_fx_layer.name = "ResultFX"
	_result_fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_design.add_child(_result_fx_layer)
	var colors := [PuffTheme.CORAL, PuffTheme.MINT, PuffTheme.YELLOW, PuffTheme.SKY, PuffTheme.PINK, PuffTheme.PURPLE]
	for i in 30:
		var piece := ColorRect.new()
		piece.color = PuffTheme.color(colors[i % colors.size()])
		piece.size = Vector2(7, 11) if i % 2 == 0 else Vector2(11, 7)
		piece.position = Vector2(320.0 + randf_range(0.0, 620.0), 80.0 + randf_range(-40.0, 40.0))
		piece.rotation = randf_range(-0.8, 0.8)
		piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_result_fx_layer.add_child(piece)
		var tween := create_tween().set_parallel(true)
		tween.tween_property(piece, "position:y", piece.position.y + 480.0 + randf_range(0.0, 80.0), 1.2 + randf_range(0.0, 0.5)).set_delay(randf_range(0.0, 0.25))
		tween.tween_property(piece, "position:x", piece.position.x + randf_range(-80.0, 80.0), 1.2)
		tween.tween_property(piece, "rotation", piece.rotation + randf_range(-2.0, 2.0), 1.2)
		tween.tween_property(piece, "modulate:a", 0.0, 1.4)
		tween.chain().tween_callback(piece.queue_free)


func _result_item(item: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(226, 62)
	var rarity_color := str(item.get("rarity_color", "#E4D3B8"))
	panel.add_theme_stylebox_override("panel", PuffTheme.stylebox(PuffDesignTokens.color("surface_soft").to_html(), rarity_color, 2, PuffDesignTokens.radius("sm", 12), false, 0))
	var margin := MarginContainer.new()
	puff_margins(margin, 10, 7, 10, 7)
	panel.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	margin.add_child(row)
	var icon := PuffItemIcon.new()
	icon.custom_minimum_size = Vector2(38, 38)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.set_item(item)
	row.add_child(icon)
	var text_box := VBoxContainer.new()
	text_box.add_theme_constant_override("separation", 0)
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text_box)
	text_box.add_child(_label(str(item.get("name", "")), "body_sm", PuffTheme.INK, true))
	text_box.add_child(_label("%s · %d 分" % [str(item.get("rarity_name", "普通")), int(item.get("value", 0))], "caption", _rarity_ink(rarity_color), false))
	return panel


func _build_collection_panel() -> void:
	collection_panel = _make_overlay_panel(Vector2(1020, 680), PuffDesignTokens.color("surface_warm").to_html())
	var margin := MarginContainer.new()
	puff_margins(margin, 28, 20, 28, 18)
	collection_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	box.add_child(header)
	header.add_child(_label("回收图鉴", "heading_lg", PuffDesignTokens.color("ink").to_html(), true))
	header.add_child(_expander())
	collection_progress_label = _label("", "body_sm", PuffDesignTokens.color("success").to_html(), true)
	header.add_child(collection_progress_label)
	var subtitle := _label("带回港口才会登记；豆豆护住的也算。", "caption", PuffDesignTokens.color("ink_soft").to_html(), false)
	box.add_child(subtitle)
	collection_progress_bar = ProgressBar.new()
	collection_progress_bar.custom_minimum_size = Vector2(0, 12)
	collection_progress_bar.show_percentage = false
	collection_progress_bar.add_theme_stylebox_override("background", PuffTheme.stylebox(PuffDesignTokens.color("surface_soft").to_html(), "", 0, PuffDesignTokens.radius("xs", 8), false, 0))
	var fill_style := PuffTheme.stylebox(PuffTheme.TEAL, "", 0, 6, false, 0)
	collection_progress_bar.add_theme_stylebox_override("fill", fill_style)
	box.add_child(collection_progress_bar)
	box.add_child(_spacer(2))
	collection_grid = GridContainer.new()
	collection_grid.columns = 2
	collection_grid.add_theme_constant_override("h_separation", 8)
	collection_grid.add_theme_constant_override("v_separation", 7)
	collection_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	scroll.add_child(collection_grid)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	box.add_child(footer)
	footer.add_child(_label("拿到核心就返航。", "caption", PuffDesignTokens.color("ink_soft").to_html(), false))
	footer.add_child(_expander())
	var close := PuffTheme.make_button("关闭", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
	close.custom_minimum_size.x = 120
	close.accessibility_description = "关闭回收图鉴"
	close.pressed.connect(_close_top_overlay)
	footer.add_child(close)


func show_collection() -> void:
	_refresh_collection()
	_show_overlay(collection_panel, "collection", 0.56)


func _refresh_collection() -> void:
	if collection_grid == null:
		return
	for child in collection_grid.get_children():
		child.queue_free()
	var collection: Dictionary = home_save_data.get("collection", {})
	var found_total := 0
	var found_count := 0
	var items: Array = PuffData.items_doc().get("items", [])
	for item in items:
		var count := int(collection.get(str(item.get("id", "")), 0))
		if count > 0:
			found_total += 1
			found_count += count
		var card := _collection_card(item, count)
		collection_grid.add_child(card)
		if PuffAccessibility.reduced_motion:
			card.modulate = Color.WHITE
			card.scale = Vector2.ONE
			continue
		card.modulate = Color(1, 1, 1, 0)
		card.scale = Vector2(0.94, 0.94)
		card.pivot_offset = Vector2(210, 38)
		var card_tween := create_tween().set_parallel(true)
		card_tween.tween_property(card, "modulate:a", 1.0, PuffDesignTokens.motion("quick", 0.22)).set_delay(float(collection_grid.get_child_count() - 1) * 0.035)
		card_tween.tween_property(card, "scale", Vector2.ONE, PuffDesignTokens.motion("standard", 0.24)).set_delay(float(collection_grid.get_child_count() - 1) * 0.035).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	collection_progress_label.text = "已收集 %d/%d · 共带回 %d 件" % [found_total, items.size(), found_count]
	if collection_progress_bar != null:
		collection_progress_bar.max_value = items.size()
		collection_progress_bar.value = found_total


func _collection_card(item: Dictionary, count: int) -> PanelContainer:
	var found := count > 0
	var rarity_color := str(item.get("rarity_color", "#A8C7B5"))
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(425, 76)
	card.add_theme_stylebox_override("panel", PuffTheme.stylebox(PuffDesignTokens.color("surface_soft").to_html(), rarity_color if found else PuffDesignTokens.color("border").to_html(), 2 if found else 1, PuffDesignTokens.radius("md", 16), false, 0))
	var margin := MarginContainer.new()
	puff_margins(margin, 10, 6, 10, 6)
	card.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	margin.add_child(row)
	if found:
		var icon := PuffItemIcon.new()
		icon.custom_minimum_size = Vector2(48, 48)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.set_item(item)
		row.add_child(icon)
	else:
		var unknown := PanelContainer.new()
		unknown.custom_minimum_size = Vector2(48, 48)
		unknown.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		unknown.add_theme_stylebox_override("panel", PuffTheme.stylebox(PuffDesignTokens.color("surface_soft").to_html(), PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("sm", 12), false, 0))
		var q := _label("?", "heading_md", PuffDesignTokens.color("ink_soft").to_html(), true)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		unknown.add_child(q)
		row.add_child(unknown)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(_label(str(item.get("name", "")) if found else "未发现", "body_sm", PuffDesignTokens.color("ink").to_html() if found else PuffDesignTokens.color("ink_soft").to_html(), true))
	if found:
		info.add_child(_label(("NEW · 第一次带回" if count == 1 else "%s · 已带回 %d 次" % [str(item.get("rarity_name", "普通")), count]), "caption", _rarity_ink(rarity_color), false))
		info.add_child(_label(str(item.get("desc", "")), "caption", PuffDesignTokens.color("ink_soft").to_html(), false))
	else:
		info.add_child(_label("继续探索回收港", "caption", PuffDesignTokens.color("ink_soft").to_html(), false))
	var value := _label(("%d 分" % int(item.get("value", 0))) if found else "", "body_sm", PuffDesignTokens.color("success").to_html() if found else PuffDesignTokens.color("ink_soft").to_html(), true)
	value.custom_minimum_size.x = 58
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	return card


func _make_overlay_panel(panel_size: Vector2, bg: String) -> PanelContainer:
	var safe_size := Vector2(minf(panel_size.x, DESIGN.x - 32.0), minf(panel_size.y, DESIGN.y - 24.0))
	var panel := PanelContainer.new()
	panel.visible = false
	panel.custom_minimum_size = safe_size
	panel.size = safe_size
	panel.position = (DESIGN - safe_size) * 0.5
	panel.add_theme_stylebox_override("panel", _translucent_style(bg, 0.985, PuffDesignTokens.color("border_warm").to_html(), 1, PuffDesignTokens.radius("xl", 32), true))
	overlay_design.add_child(panel)
	overlay_panels.append(panel)
	return panel


func _show_overlay(panel: Control, kind: String = "", dim_alpha: float = 0.6) -> void:
	if panel == null:
		return
	if _overlay_stack.is_empty() or (_overlay_stack.back().get("panel") as Control) != panel:
		_overlay_stack.append({"panel": panel, "kind": kind, "focus": get_viewport().gui_get_focus_owner()})
	for item in overlay_panels:
		item.visible = item == panel
	overlay_dim.color = Color(0.04, 0.13, 0.12, dim_alpha)
	overlay_host.visible = true
	panel.pivot_offset = panel.size * 0.5
	if PuffAccessibility.reduced_motion:
		overlay_dim.modulate = Color.WHITE
		panel.modulate = Color.WHITE
		panel.scale = Vector2.ONE
	else:
		overlay_dim.modulate = Color(1, 1, 1, 0)
		var dim_tween := create_tween()
		dim_tween.tween_property(overlay_dim, "modulate:a", 1.0, PuffDesignTokens.motion("quick", 0.14))
		panel.modulate = Color(1, 1, 1, 0)
		panel.scale = Vector2(0.95, 0.95)
		var panel_tween := create_tween().set_parallel(true)
		panel_tween.tween_property(panel, "modulate:a", 1.0, PuffDesignTokens.motion("standard", 0.16))
		panel_tween.tween_property(panel, "scale", Vector2.ONE, PuffDesignTokens.motion("standard", 0.16)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if kind == "result":
		run_hud.visible = false
	elif run_hud.visible:
		run_hud.set_enabled(false)
	_disable_background_focus()
	call_deferred("_relayout")
	call_deferred("_finalize_overlay_layout", panel)
	call_deferred("_focus_first_button", panel)


func _finalize_overlay_layout(panel: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(panel):
		return
	panel.size = panel.custom_minimum_size
	panel.position = (DESIGN - panel.size) * 0.5


func _close_top_overlay() -> void:
	if _overlay_stack.is_empty():
		_hide_overlay()
		return
	var entry: Dictionary = _overlay_stack.pop_back()
	var panel := entry.get("panel") as Control
	if panel != null:
		panel.visible = false
	if _overlay_stack.is_empty():
		overlay_host.visible = false
		_restore_background_focus()
		_restore_focus(entry.get("focus") as Control)
	else:
		var top: Dictionary = _overlay_stack.back()
		var top_panel := top.get("panel") as Control
		top_panel.visible = true
		call_deferred("_focus_first_button", top_panel)


func _hide_overlay() -> void:
	var restore := get_viewport().gui_get_focus_owner() as Control
	if not _overlay_stack.is_empty():
		restore = _overlay_stack[0].get("focus") as Control
	overlay_host.visible = false
	for panel in overlay_panels:
		panel.visible = false
	_overlay_stack.clear()
	_restore_background_focus()
	if _result_fx_layer != null and is_instance_valid(_result_fx_layer):
		_result_fx_layer.queue_free()
		_result_fx_layer = null
	_restore_focus(restore)


func _disable_background_focus() -> void:
	if root == null or overlay_host == null:
		return
	for node in root.find_children("*", "Button", true, false):
		var button := node as Button
		if button == null or overlay_host.is_ancestor_of(button):
			continue
		if not _focus_backup.has(button):
			_focus_backup[button] = button.focus_mode
		button.focus_mode = Control.FOCUS_NONE


func _restore_background_focus() -> void:
	for key in _focus_backup:
		var button := key as Button
		if is_instance_valid(button):
			button.focus_mode = int(_focus_backup[key])
	_focus_backup.clear()


func _focus_first_button(container: Node) -> void:
	if not is_instance_valid(container) or not container.is_visible_in_tree():
		return
	for node in container.find_children("*", "Button", true, false):
		var button := node as Button
		if button != null and button.is_visible_in_tree() and not button.disabled and button.focus_mode != Control.FOCUS_NONE:
			_focus_control(button)
			return


func _focus_control(control: Control) -> void:
	if is_instance_valid(control) and control.is_visible_in_tree() and control.focus_mode != Control.FOCUS_NONE:
		control.grab_focus()


func _restore_focus(control: Control) -> void:
	if is_instance_valid(control) and control.is_visible_in_tree() and control.focus_mode != Control.FOCUS_NONE:
		control.grab_focus()
		return
	if home_screen != null and home_screen.visible:
		_focus_control(home_primary_button)
	elif prep_screen != null and prep_screen.visible:
		_focus_control(prep_back_button)


func hide_overlay_only() -> void:
	_hide_overlay()


func reset_to_home_ui(save_data: Dictionary) -> void:
	show_home(save_data)


func current_weapon_loadout() -> Dictionary:
	return PuffLoadout.new(current_loadout).to_dict()
