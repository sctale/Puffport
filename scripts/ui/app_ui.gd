class_name PuffAppUI
extends CanvasLayer

signal start_requested
signal prep_back_requested
signal launch_requested(loadout: Dictionary)
signal test_range_requested(loadout: Dictionary)
signal level_toggle_requested
signal range_back_requested
signal pause_requested
signal resume_requested
signal home_requested
signal retry_requested
signal bag_choice(mode: String)
signal sound_toggle_requested
signal bag_back_requested
signal ui_click_requested
signal fire_changed(held)
signal jump_requested
signal switch_requested
signal tool_requested
signal reduced_motion_changed(enabled: bool)
signal large_text_changed(enabled: bool)
signal exit_run_confirmed

const DESIGN := Vector2(1280, 720)
const AccessibilityBridge = preload("res://scripts/ui/accessibility_bridge.gd")

var root: Control
var design_root: Control
var overlay_host: Control
var overlay_design: Control
var overlay_dim: ColorRect
var accessibility_bridge: Control
var run_hud: PuffRunHud

var home_component: PuffHomeScreen
var prep_component: PuffPrepScreen
var pause_component: PuffPausePanel
var exit_component: PuffExitConfirmPanel
var bag_component: PuffBagPanel
var info_component: PuffInfoPanel
var result_component: PuffResultPanel
var collection_component: PuffCollectionPanel

# 兼容 main.gd 与既有测试的公共别名。
var home_screen: Control
var prep_screen: Control
var home_primary_button: Button
var home_collection_button: Button
var home_sound_button: Button
var home_motion_button: Button
var home_text_button: Button
var home_best_label: Label
var home_runs_label: Label
var prep_back_button: Button
var prep_title_label: Label
var prep_best_label: Label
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
var prep_active_slot := 0
var current_loadout: Dictionary = {}
var home_save_data: Dictionary = {}

var pause_panel: PanelContainer
var pause_sound_button: Button
var pause_motion_button: Button
var pause_text_button: Button
var exit_confirm_panel: PanelContainer
var bag_panel: PanelContainer
var info_panel: PanelContainer
var result_panel: PanelContainer
var collection_panel: PanelContainer
var collection_grid: GridContainer
var collection_progress_label: Label
var collection_progress_bar: ProgressBar

var overlay_panels: Array[Control] = []
var _overlay_stack: Array[Dictionary] = []
var _focus_backup: Dictionary = {}
var sound_enabled := true
var pending_bag_sim: PuffRunSim
var _result_fx_layer: Control
var _last_root_size := Vector2.ZERO
var _stage_width := 1280.0


func _ready() -> void:
	root = Control.new()
	root.name = "UIRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	accessibility_bridge = AccessibilityBridge.new()
	accessibility_bridge.name = "AccessibilityBridge"
	accessibility_bridge.mouse_filter = Control.MOUSE_FILTER_PASS
	accessibility_bridge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(accessibility_bridge)
	accessibility_bridge.update_requested.connect(_flush_accessibility_elements)
	PuffTheme.apply_theme(root)
	_build_vignette()
	design_root = Control.new()
	design_root.name = "DesignRoot"
	design_root.size = DESIGN
	design_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(design_root)
	_build_screens()
	run_hud = PuffRunHud.new()
	run_hud.name = "RunHud"
	run_hud.visible = false
	root.add_child(run_hud)
	_build_overlay_host()
	_connect_components()
	_connect_buttons()
	show_home({})
	call_deferred("_relayout")
	get_viewport().size_changed.connect(_relayout)


func _ensure_overlay_element(panel: Control) -> RID:
	var element_id := panel.get_meta("accessibility_element_id", RID()) as RID
	if element_id.is_valid():
		return element_id
	if not AccessibilityServer.is_supported():
		return RID()
	var window_root := AccessibilityServer.get_window_root(get_viewport().get_window_id())
	if not window_root.is_valid():
		return RID()
	element_id = AccessibilityServer.create_sub_element(window_root, AccessibilityServer.ROLE_DIALOG, -1)
	if element_id.is_valid():
		panel.set_meta("accessibility_element_id", element_id)
		panel.set_meta("accessibility_element_pending", false)
		panel.set_meta("accessibility_element_pending_free", false)
		# 名称/描述/边界只能在 NOTIFICATION_ACCESSIBILITY_UPDATE 内更新，
		# 这里只创建元素，属性更新交给 bridge 驱动的 _flush_accessibility_elements。
		print("A11Y_ELEMENT %s id=%s" % [panel.name, element_id])
	return element_id


func _flush_accessibility_elements() -> void:
	if not AccessibilityServer.is_supported():
		return
	for panel in overlay_panels:
		if panel == null:
			continue
		var element_id := panel.get_meta("accessibility_element_id", RID()) as RID
		if not panel.is_visible_in_tree():
			if element_id.is_valid() and bool(panel.get_meta("accessibility_element_pending_free", false)):
				AccessibilityServer.free_element(element_id)
				panel.set_meta("accessibility_element_id", RID())
				panel.set_meta("accessibility_element_pending", false)
				panel.set_meta("accessibility_element_pending_free", false)
			continue
		if bool(panel.get_meta("accessibility_element_pending", false)) and not element_id.is_valid():
			element_id = _ensure_overlay_element(panel)
		if not element_id.is_valid():
			continue
		panel.set_meta("accessibility_element_pending", false)
		panel.set_meta("accessibility_element_pending_free", false)
		AccessibilityServer.update_set_role(element_id, AccessibilityServer.ROLE_DIALOG)
		AccessibilityServer.update_set_name(element_id, panel.accessibility_name)
		AccessibilityServer.update_set_description(element_id, panel.accessibility_description)
		AccessibilityServer.update_set_bounds(element_id, panel.get_global_rect())


func _build_vignette() -> void:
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


func _build_screens() -> void:
	home_component = PuffHomeScreen.new()
	design_root.add_child(home_component)
	home_screen = home_component
	home_primary_button = home_component.primary_button
	home_collection_button = home_component.collection_button
	home_sound_button = home_component.sound_button
	home_motion_button = home_component.motion_button
	home_text_button = home_component.text_button
	home_best_label = home_component.best_label
	home_runs_label = home_component.runs_label

	prep_component = PuffPrepScreen.new()
	design_root.add_child(prep_component)
	prep_screen = prep_component
	prep_back_button = prep_component.back_button
	prep_title_label = prep_component.title_label
	prep_best_label = prep_component.best_label
	prep_slot_tabs = prep_component.slot_tabs
	prep_summary_label = prep_component.summary_label
	prep_stats_label = prep_component.stats_label
	prep_weapon_icon = prep_component.weapon_icon
	prep_details_box = prep_component.details_box
	prep_details_button = prep_component.details_button
	prep_role_label = prep_component.role_label
	prep_desc_label = prep_component.desc_label
	prep_hint_label = prep_component.hint_label
	prep_mode_chip = prep_component.mode_chip
	prep_cards = prep_component.cards
	prep_module_buttons = prep_component.module_buttons
	prep_tool_buttons = prep_component.tool_buttons
	prep_grid = prep_component.grid
	current_loadout = PuffData.default_loadout()


func _build_overlay_host() -> void:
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

	pause_component = PuffPausePanel.new()
	pause_component.custom_minimum_size = Vector2(560, 680)
	pause_component.size = Vector2(560, 680)
	overlay_design.add_child(pause_component)
	pause_panel = pause_component
	pause_sound_button = pause_component.sound_button
	pause_motion_button = pause_component.motion_button
	pause_text_button = pause_component.text_button

	exit_component = PuffExitConfirmPanel.new()
	exit_component.custom_minimum_size = Vector2(480, 300)
	exit_component.size = Vector2(480, 300)
	overlay_design.add_child(exit_component)
	exit_confirm_panel = exit_component

	bag_component = PuffBagPanel.new()
	bag_component.custom_minimum_size = Vector2(780, 696)
	bag_component.size = Vector2(780, 696)
	overlay_design.add_child(bag_component)
	bag_panel = bag_component

	info_component = PuffInfoPanel.new()
	info_component.custom_minimum_size = Vector2(1040, 680)
	info_component.size = Vector2(1040, 680)
	overlay_design.add_child(info_component)
	info_panel = info_component

	result_component = PuffResultPanel.new()
	result_component.custom_minimum_size = Vector2(1020, 680)
	result_component.size = Vector2(1020, 680)
	overlay_design.add_child(result_component)
	result_panel = result_component

	collection_component = PuffCollectionPanel.new()
	collection_component.custom_minimum_size = Vector2(1020, 680)
	collection_component.size = Vector2(1020, 680)
	overlay_design.add_child(collection_component)
	collection_panel = collection_component
	collection_grid = collection_component.grid
	collection_progress_label = collection_component.progress_label
	collection_progress_bar = collection_component.progress_bar

	overlay_panels = [pause_panel, exit_confirm_panel, bag_panel, info_panel, result_panel, collection_panel]


func _connect_components() -> void:
	home_component.start_requested.connect(func() -> void: start_requested.emit())
	home_component.info_requested.connect(show_info)
	home_component.collection_requested.connect(show_collection)
	home_component.sound_requested.connect(_on_sound_pressed)
	home_component.motion_requested.connect(_on_motion_pressed)
	home_component.text_requested.connect(_on_text_pressed)

	prep_component.back_requested.connect(func() -> void: prep_back_requested.emit())
	prep_component.launch_requested.connect(func(data: Dictionary) -> void: launch_requested.emit(data))
	prep_component.test_range_requested.connect(func(data: Dictionary) -> void: test_range_requested.emit(data))
	prep_component.loadout_changed.connect(_on_prep_loadout_changed)
	prep_component.level_toggle_requested.connect(func() -> void: level_toggle_requested.emit())

	pause_component.resume_requested.connect(_resume_from_pause)
	pause_component.home_requested.connect(_home_from_pause)
	pause_component.sound_requested.connect(_on_sound_pressed)
	pause_component.motion_requested.connect(_on_motion_pressed)
	pause_component.text_requested.connect(_on_text_pressed)

	exit_component.cancel_requested.connect(_cancel_exit)
	exit_component.confirm_requested.connect(_confirm_exit)
	bag_component.choice_requested.connect(_bag_pick)
	info_component.close_requested.connect(_close_top_overlay)
	result_component.retry_requested.connect(func() -> void: retry_requested.emit())
	result_component.home_requested.connect(func() -> void: home_requested.emit())
	result_component.result_ready.connect(func(success: bool) -> void:
		if success:
			_spawn_result_confetti()
	)
	collection_component.close_requested.connect(_close_top_overlay)

	run_hud.fire_changed.connect(func(v: bool) -> void: fire_changed.emit(v))
	run_hud.jump_pressed.connect(func() -> void: jump_requested.emit())
	run_hud.switch_pressed.connect(func() -> void: switch_requested.emit())
	run_hud.tool_pressed.connect(func() -> void: tool_requested.emit())
	run_hud.pause_pressed.connect(_on_hud_pause)
	run_hud.back_pressed.connect(func() -> void: range_back_requested.emit())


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
	var aspect := available.x / maxf(1.0, available.y)
	var factor := 1.0
	var stage_width := DESIGN.x
	if aspect >= DESIGN.x / DESIGN.y:
		# 宽屏（20:9）：按高度定标，画布横向铺满到 1760 设计像素，页面不再居中留 257px 空白。
		factor = maxf(0.1, available.y / DESIGN.y)
		stage_width = clampf(available.x / factor, DESIGN.x, 1760.0)
	else:
		# 窄屏（4:3 / 平板竖屏）：按宽度定标，保持 16:9 画布等比居中。
		factor = maxf(0.1, minf(available.x / DESIGN.x, available.y / DESIGN.y))
	var stage_size := Vector2(stage_width, DESIGN.y)
	var offset := Vector2(left, top) + (available - stage_size * factor) * 0.5
	_stage_width = stage_width
	design_root.size = stage_size
	design_root.scale = Vector2(factor, factor)
	design_root.position = offset
	overlay_design.size = stage_size
	overlay_design.scale = Vector2(factor, factor)
	overlay_design.position = offset
	for panel in overlay_panels:
		if panel == exit_confirm_panel:
			# 声明尺寸跟随真实内容最小高度，避免大字模式被强制压回 300。
			panel.custom_minimum_size = Vector2(480, 0)
			panel.custom_minimum_size = Vector2(480, maxf(300.0, panel.get_combined_minimum_size().y))
		panel.reset_size()
		panel.size = panel.custom_minimum_size
		panel.position = (stage_size - panel.size) * 0.5
	if home_component != null and home_component.has_method("apply_stage_width"):
		home_component.apply_stage_width(stage_width)
	if prep_component != null and prep_component.has_method("apply_stage_width"):
		prep_component.apply_stage_width(stage_width)
	if home_component != null and home_component.has_method("_update_home_scroll_hint"):
		home_component.call_deferred("_update_home_scroll_hint")


func _connect_buttons() -> void:
	for node in root.find_children("*", "Button", true, false):
		var button := node as Button
		if button == null:
			continue
		if button.accessibility_name.is_empty():
			PuffTheme.sync_button_accessibility(button)
		button.focus_mode = Control.FOCUS_ALL
		button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, PuffDesignTokens.touch_min())
		if not button.pressed.is_connected(_on_any_button):
			button.pressed.connect(_on_any_button)


func _on_any_button() -> void:
	ui_click_requested.emit()


func show_home(save_data: Dictionary) -> void:
	_hide_overlay()
	home_save_data = save_data.duplicate(true)
	home_component.set_data(home_save_data)
	home_screen.visible = true
	prep_screen.visible = false
	run_hud.visible = false
	run_hud.set_enabled(false)
	if home_collection_button != null:
		var found := 0
		var collection: Dictionary = home_save_data.get("collection", {})
		for item_id in PuffData.items().keys():
			if int(collection.get(item_id, 0)) > 0:
				found += 1
		home_collection_button.accessibility_description = "打开回收图鉴，已发现 %d/%d" % [found, PuffData.items().size()]
	_refresh_setting_buttons()
	call_deferred("_focus_control", home_primary_button)


func show_prep(loadout_data: Dictionary, save_data: Dictionary) -> void:
	_hide_overlay()
	home_screen.visible = false
	prep_screen.visible = true
	run_hud.visible = false
	run_hud.set_enabled(false)
	prep_component.set_loadout(loadout_data, save_data)
	current_loadout = prep_component.get_loadout()
	prep_active_slot = 0
	call_deferred("_focus_control", prep_back_button)


func _on_prep_loadout_changed(data: Dictionary, active_slot: int) -> void:
	current_loadout = data.duplicate(true)
	prep_active_slot = active_slot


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
	home_component.refresh_settings(sound_enabled, PuffAccessibility.reduced_motion, PuffAccessibility.large_text)
	pause_component.refresh_settings(sound_enabled, PuffAccessibility.reduced_motion, PuffAccessibility.large_text)


func _on_sound_pressed() -> void:
	sound_enabled = not sound_enabled
	set_sound_enabled(sound_enabled)
	sound_toggle_requested.emit()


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
	if prep_component != null and prep_component.has_method("refresh_text_scale"):
		prep_component.refresh_text_scale()
	call_deferred("_relayout")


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


func handle_system_back() -> bool:
	if not _overlay_stack.is_empty():
		var top: Dictionary = _overlay_stack.back()
		var panel := top.get("panel") as Control
		var kind := str(top.get("kind", ""))
		if kind == "pause":
			_resume_from_pause()
			return true
		if kind == "bag":
			_show_overlay(panel, kind, 0.6)
			bag_back_requested.emit()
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


func show_bag_prompt(run_sim: PuffRunSim) -> void:
	pending_bag_sim = run_sim
	bag_component.show_prompt(run_sim)
	run_hud.set_bag_open(true)
	run_hud.set_enabled(false)
	_show_overlay(bag_panel, "bag", 0.6)


func _bag_pick(mode: String) -> void:
	_hide_overlay()
	bag_choice.emit(mode)


func show_result(result: Dictionary, best_before: int = 0) -> void:
	run_hud.visible = false
	run_hud.set_enabled(false)
	result_component.show_result(result, best_before)
	_show_overlay(result_panel, "result", 0.74)


func show_collection() -> void:
	collection_component.set_data(home_save_data)
	_show_overlay(collection_panel, "collection", 0.56)


func show_info() -> void:
	_show_overlay(info_panel, "info", 0.62)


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


func _make_overlay_panel(panel_size: Vector2, bg: String) -> PanelContainer:
	var safe_size := Vector2(minf(panel_size.x, _stage_width - 32.0), minf(panel_size.y, DESIGN.y - 24.0))
	var panel := PanelContainer.new()
	panel.visible = false
	panel.custom_minimum_size = safe_size
	panel.size = safe_size
	panel.position = (Vector2(_stage_width, DESIGN.y) - safe_size) * 0.5
	panel.add_theme_stylebox_override("panel", PuffUIParts.panel_style(bg, "#E3CAAB", 1, 30, true, 0))
	return panel


func _configure_overlay_accessibility(panel: Control, kind: String) -> void:
	var names := {
		"pause": "暂停菜单",
		"exit_confirm": "结束本局确认",
		"bag": "背包满，选择物资",
		"info": "玩法说明",
		"result": "本局结算",
		"collection": "回收图鉴",
	}
	var dialog_name := str(names.get(kind, panel.name))
	panel.accessibility_name = dialog_name
	panel.accessibility_description = dialog_name
	panel.set_meta("accessibility_role", AccessibilityServer.ROLE_DIALOG)
	panel.set_meta("accessibility_modal", true)
	panel.set_meta("accessibility_element_pending", true)
	panel.set_meta("accessibility_element_pending_free", false)
	var controls: Array[NodePath] = []
	for node in panel.find_children("*", "Button", true, false):
		var button := node as Button
		if button != null and button.visible and button.focus_mode != Control.FOCUS_NONE:
			controls.append(panel.get_path_to(button))
	panel.set("accessibility_controls_nodes", controls)
	_ensure_overlay_element(panel)


func _show_overlay(panel: Control, kind: String = "", dim_alpha: float = 0.6) -> void:
	if panel == null:
		return
	_configure_overlay_accessibility(panel, kind)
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
	if panel == exit_confirm_panel:
		exit_component.set_run_data(run_hud.sim)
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
	panel.position = (Vector2(_stage_width, DESIGN.y) - panel.size) * 0.5


func _release_overlay_accessibility(panel: Control) -> void:
	if panel == null:
		return
	panel.set_meta("accessibility_element_pending", false)
	panel.set_meta("accessibility_element_pending_free", true)


func _close_top_overlay() -> void:
	if _overlay_stack.is_empty():
		_hide_overlay()
		return
	var entry: Dictionary = _overlay_stack.pop_back()
	var panel := entry.get("panel") as Control
	if panel != null:
		panel.visible = false
		_release_overlay_accessibility(panel)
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
		_release_overlay_accessibility(panel)
	_overlay_stack.clear()
	_restore_background_focus()
	if _result_fx_layer != null and is_instance_valid(_result_fx_layer):
		_result_fx_layer.queue_free()
		_result_fx_layer = null
	_restore_focus(restore)


func hide_overlay_only() -> void:
	_hide_overlay()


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
