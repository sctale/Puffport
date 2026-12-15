class_name PuffPrepScreen
extends Control

signal back_requested
signal launch_requested(loadout: Dictionary)
signal test_range_requested(loadout: Dictionary)
signal level_toggle_requested
signal loadout_changed(loadout: Dictionary, active_slot: int)

var back_button: Button
var title_label: Label
var best_label: Label
var slot_tabs: Array[Button] = []
var summary_label: Label
var stats_label: Label
var weapon_icon: PuffWeaponIcon
var details_box: VBoxContainer
var details_button: Button
var details_overlay: Control
var details_modal: PanelContainer
var details_close_button: Button
var role_label: Label
var desc_label: Label
var hint_label: Label
var mode_chip: Label
var cards: Array[PuffWeaponCard] = []
var module_buttons: Array[Dictionary] = []
var tool_buttons: Array[Dictionary] = []
var grid: GridContainer
var library_scroll: ScrollContainer
var scroll_hint: Control
var level_button: Button
var level_id := "level_01"
var current_loadout: Dictionary = {}
var active_slot := 0
var outer_panel: PanelContainer
var left_column: VBoxContainer
var _stage_width := 1280.0
var _scroll_finger := -1
var _scroll_last_y := 0.0
var _scroll_dragged := false
var _scroll_start_y := 0.0
var _suppress_click := false


func _ready() -> void:
	name = "Prep"
	size = Vector2(1280, 720)
	visible = false
	_build()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.15, 0.14, 0.42)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var outer := PanelContainer.new()
	outer_panel = outer
	outer.position = Vector2(28, 4)
	outer.size = Vector2(1224, 700)
	outer.add_theme_stylebox_override("panel", _translucent_style(PuffDesignTokens.color("surface_warm").to_html(), 0.98, PuffDesignTokens.color("border_warm").to_html(), 1, PuffDesignTokens.radius("xl", 32), true))
	add_child(outer)
	var margin := MarginContainer.new()
	PuffUIParts.margin(margin, 24, 14, 24, 14)
	outer.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	box.add_child(header)
	back_button = PuffUIParts.button("‹ 港口", PuffDesignTokens.color("primary").to_html(), false, "button_md", 68)
	back_button.custom_minimum_size.x = 116
	back_button.accessibility_description = "返回港口首页"
	back_button.pressed.connect(func() -> void: back_requested.emit())
	header.add_child(back_button)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 0)
	header.add_child(title_box)
	title_label = PuffUIParts.label("选择武器", "heading_md", PuffDesignTokens.color("ink").to_html(), true)
	title_box.add_child(title_label)
	title_box.add_child(PuffUIParts.label("先选主武器，再切副武器；同枪自动交换", "body_sm", PuffDesignTokens.color("ink_soft").to_html()))
	header.add_child(PuffUIParts.h_expander())
	best_label = PuffUIParts.label("最佳 0 分", "caption", PuffDesignTokens.color("success").to_html(), true)
	level_button = PuffUIParts.button("关卡 · 旧码头", PuffDesignTokens.color("surface_soft").to_html(), false, "button_sm", 68)
	level_button.accessibility_description = "切换关卡：旧码头 / 夜航回收港"
	level_button.pressed.connect(func() -> void: level_toggle_requested.emit())
	header.add_child(level_button)
	best_label = PuffUIParts.label("最佳 0 分", "caption", PuffDesignTokens.color("success").to_html(), true)
	best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	best_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(best_label)

	var main_scroll := PuffUIParts.scroll()
	library_scroll = main_scroll
	# 准备页只纵向滚动：内容宽度必须吃进纵向滚动条，否则右侧“当前配装”会被裁
	# 并出现横向拖动（手机上表现为“右边显示不全 + 滑动乱跳”）。
	main_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_scroll.scroll_deadzone = 10
	# 点击武器卡后不要把滚动位置强行拉回焦点卡，否则手机上滑到一半会被弹回。
	main_scroll.follow_focus = false
	box.add_child(main_scroll)
	scroll_hint = Control.new()
	scroll_hint.name = "LibraryScrollHint"
	scroll_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	scroll_hint.offset_top = -24.0
	scroll_hint.offset_bottom = 0.0
	scroll_hint.custom_minimum_size.y = 24.0
	add_child(scroll_hint)
	for i in 3:
		var fade := ColorRect.new()
		fade.color = Color(PuffDesignTokens.color("surface_warm"), 0.18 * float(i + 1))
		fade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		fade.offset_top = -8.0 * float(3 - i)
		fade.offset_bottom = 0.0
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scroll_hint.add_child(fade)
	var scroll_label := PuffUIParts.label("↓ 滑动查看", "caption", PuffDesignTokens.color("primary").to_html(), true)
	scroll_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	scroll_label.position = Vector2(-56, -27)
	scroll_label.custom_minimum_size = Vector2(112, 27)
	scroll_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll_hint.add_child(scroll_label)
	var main_row := HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 20)
	main_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_scroll.add_child(main_row)

	var left := VBoxContainer.new()
	left_column = left
	left.custom_minimum_size = Vector2(720, 0)
	left.size_flags_horizontal = Control.SIZE_FILL
	left.add_theme_constant_override("separation", 8)
	main_row.add_child(left)
	var library_header := HBoxContainer.new()
	library_header.add_theme_constant_override("separation", 10)
	left.add_child(library_header)
	library_header.add_child(PuffUIParts.label("武器库", "heading_md", PuffDesignTokens.color("ink").to_html(), true))
	library_header.add_child(PuffUIParts.chip("8 把", PuffDesignTokens.color("surface_soft").to_html(), PuffDesignTokens.color("ink_soft").to_html()))
	library_header.add_child(PuffUIParts.h_expander())
	var recommend := PuffUIParts.button("推荐配装", PuffDesignTokens.color("mint").to_html(), false, "button_sm", 68)
	recommend.accessibility_description = "恢复推荐的主副武器与模块"
	recommend.pressed.connect(_apply_recommended)
	library_header.add_child(recommend)
	grid = GridContainer.new()
	grid.columns = 3 if PuffAccessibility.large_text else 4
	grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 10)
	left.add_child(grid)
	for weapon in PuffData.weapon_list():
		var card := PuffWeaponCard.new()
		grid.add_child(card)
		card.setup(weapon)
		var weapon_id := str(weapon.get("id", ""))
		card.pressed.connect(_select_weapon.bind(weapon_id))
		cards.append(card)
	left.add_child(PuffUIParts.spacer(4))
	var tip := PuffUIParts.panel_style(PuffDesignTokens.color("surface_soft").to_html(), PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("md", 16), false, 0)
	var tip_panel := PanelContainer.new()
	tip_panel.add_theme_stylebox_override("panel", tip)
	left.add_child(tip_panel)
	var tip_margin := MarginContainer.new()
	PuffUIParts.margin(tip_margin, 14, 10, 14, 10)
	tip_panel.add_child(tip_margin)
	var tip_label := PuffUIParts.label("手枪备弹无限；不确定时可以先进靶场试射。", "caption", PuffDesignTokens.color("ink_soft").to_html())
	tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_margin.add_child(tip_label)

	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(400, 0)
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", PuffUIParts.panel_style(PuffDesignTokens.color("surface_mint").to_html(), PuffDesignTokens.color("border_strong").to_html(), 1, PuffDesignTokens.radius("lg", 24), false, 0))
	main_row.add_child(right_panel)
	var right_margin := MarginContainer.new()
	PuffUIParts.margin(right_margin, 18, 14, 18, 14)
	right_panel.add_child(right_margin)
	var right_box := VBoxContainer.new()
	right_box.add_theme_constant_override("separation", 8)
	right_margin.add_child(right_box)
	right_box.add_child(PuffUIParts.label("当前配装", "heading_md", PuffDesignTokens.color("ink").to_html(), true))
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 8)
	tabs.add_theme_constant_override("v_separation", 8)
	right_box.add_child(tabs)
	for i in 2:
		var tab := PuffUIParts.button("主武器" if i == 0 else "副武器", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.accessibility_description = "切换到主武器槽" if i == 0 else "切换到副武器槽"
		tab.pressed.connect(_select_active_slot.bind(i))
		tabs.add_child(tab)
		slot_tabs.append(tab)
	mode_chip = PuffUIParts.label("当前：主武器", "caption", PuffDesignTokens.color("success").to_html(), true)
	right_box.add_child(mode_chip)
	summary_label = PuffUIParts.label("", "body_md", PuffDesignTokens.color("ink").to_html(), true)
	right_box.add_child(summary_label)
	var icon_card := PanelContainer.new()
	icon_card.add_theme_stylebox_override("panel", PuffUIParts.panel_style(PuffDesignTokens.color("surface").to_html(), PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("md", 16), false, 10))
	right_box.add_child(icon_card)
	weapon_icon = PuffWeaponIcon.new()
	weapon_icon.custom_minimum_size = Vector2(300, 116)
	weapon_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon_card.add_child(weapon_icon)
	role_label = PuffUIParts.label("", "body_sm", PuffDesignTokens.color("primary").to_html(), true)
	right_box.add_child(role_label)
	desc_label = PuffUIParts.label("", "caption", PuffDesignTokens.color("ink_soft").to_html())
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_box.add_child(desc_label)
	details_button = PuffUIParts.button("改装与工具", PuffDesignTokens.color("primary").to_html(), false, "button_md", 68)
	details_button.accessibility_description = "展开或收起模块与随身工具"
	details_button.pressed.connect(_toggle_details_overlay)
	right_box.add_child(details_button)
	details_box = VBoxContainer.new()
	details_box.add_theme_constant_override("separation", 6)
	details_box.visible = false
	details_box.add_child(PuffUIParts.label("瞄具", "body_sm", PuffDesignTokens.color("ink").to_html(), true))
	var optic_row := HFlowContainer.new()
	optic_row.add_theme_constant_override("h_separation", 6)
	optic_row.add_theme_constant_override("v_separation", 6)
	details_box.add_child(optic_row)
	for module in PuffData.module_list():
		if str(module.get("slot", "")) != "optic":
			continue
		var button := _make_module_button(module)
		button.pressed.connect(_select_module.bind(str(module.get("id", ""))))
		optic_row.add_child(button)
		module_buttons.append({"button": button, "module": module})
	details_box.add_child(PuffUIParts.label("机件", "body_sm", PuffDesignTokens.color("ink").to_html(), true))
	var part_row := HFlowContainer.new()
	part_row.add_theme_constant_override("h_separation", 6)
	part_row.add_theme_constant_override("v_separation", 6)
	details_box.add_child(part_row)
	for module in PuffData.module_list():
		if str(module.get("slot", "")) != "part":
			continue
		var button := _make_module_button(module)
		button.pressed.connect(_select_module.bind(str(module.get("id", ""))))
		part_row.add_child(button)
		module_buttons.append({"button": button, "module": module})
	details_box.add_child(PuffUIParts.label("随身工具", "body_sm", PuffDesignTokens.color("ink").to_html(), true))
	var tool_row := HFlowContainer.new()
	tool_row.add_theme_constant_override("h_separation", 6)
	tool_row.add_theme_constant_override("v_separation", 6)
	details_box.add_child(tool_row)
	for tool in PuffData.tool_list():
		var button := _make_tool_button(tool)
		button.pressed.connect(_select_tool.bind(str(tool.get("id", ""))))
		tool_row.add_child(button)
		tool_buttons.append({"button": button, "tool": tool})
	var stats_card := PanelContainer.new()
	stats_card.add_theme_stylebox_override("panel", PuffUIParts.panel_style(PuffDesignTokens.color("surface").to_html(), PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("md", 16), false, 0))
	details_box.add_child(stats_card)
	var stats_margin := MarginContainer.new()
	PuffUIParts.margin(stats_margin, 12, 8, 12, 8)
	stats_card.add_child(stats_margin)
	var stats_box := VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 2)
	stats_margin.add_child(stats_box)
	stats_box.add_child(PuffUIParts.label("枪械数据", "caption", PuffDesignTokens.color("success").to_html(), true))
	stats_label = PuffUIParts.label("", "caption", PuffDesignTokens.color("ink_soft").to_html())
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_box.add_child(stats_label)
	right_box.add_child(PuffUIParts.expander())
	var goal_card := PanelContainer.new()
	goal_card.add_theme_stylebox_override("panel", PuffUIParts.panel_style(PuffDesignTokens.color("surface").to_html(), "", 0, PuffDesignTokens.radius("md", 16), false, 0))
	right_box.add_child(goal_card)
	var goal_margin := MarginContainer.new()
	PuffUIParts.margin(goal_margin, 12, 8, 12, 8)
	goal_card.add_child(goal_margin)
	var goal_label := PuffUIParts.label("拿核心后回码头；失败保住普通物资。", "caption", PuffDesignTokens.color("ink_soft").to_html())
	goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_margin.add_child(goal_label)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 14)
	footer.custom_minimum_size.y = 68
	box.add_child(footer)
	var test := PuffUIParts.button("试射", PuffDesignTokens.color("mint").to_html(), false, "button_md", 68)
	test.custom_minimum_size.x = 150
	test.accessibility_description = "进入靶场试射，不消耗物资"
	test.pressed.connect(_request_test_range)
	footer.add_child(test)
	hint_label = PuffUIParts.label("", "body_sm", PuffDesignTokens.color("ink_soft").to_html())
	hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(hint_label)
	var launch := PuffUIParts.button("出发 →", PuffDesignTokens.color("coral_action").to_html(), true, "button_md", 68)
	launch.custom_minimum_size.x = 190
	launch.accessibility_description = "使用当前主副武器、模块和工具开始回收"
	launch.pressed.connect(_request_launch)
	footer.add_child(launch)
	_build_details_overlay()


func _input(event: InputEvent) -> void:
	# 准备页触摸滚动：不依赖 ScrollContainer 的触摸分支，直接在输入层拖滚动；
	# 起点落在卡片按钮上也能滚，且拖动结束后吞掉 release，避免误选武器。
	if not is_visible_in_tree() or (details_overlay != null and details_overlay.visible):
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _scroll_finger == -1 and library_scroll != null and library_scroll.get_global_rect().has_point(touch.position):
				_scroll_finger = touch.index
				_scroll_start_y = touch.position.y
				_scroll_last_y = touch.position.y
				_scroll_dragged = false
		elif touch.index == _scroll_finger:
			if _scroll_dragged:
				# 不吞 release：让按钮正常复位；下一帧前忽略卡片 pressed，避免拖动误选。
				_suppress_click = true
				call_deferred("_clear_suppress_click")
			_scroll_finger = -1
			_scroll_dragged = false
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _scroll_finger and library_scroll != null:
			if not _scroll_dragged and absf(drag.position.y - _scroll_start_y) > 8.0:
				_scroll_dragged = true
				_scroll_last_y = drag.position.y
			if _scroll_dragged:
				var delta_y := drag.position.y - _scroll_last_y
				_scroll_last_y = drag.position.y
				var bar := library_scroll.get_v_scroll_bar()
				var max_scroll := maxf(0.0, bar.max_value - library_scroll.size.y)
				library_scroll.scroll_vertical = int(clampf(float(library_scroll.scroll_vertical) - delta_y, 0.0, max_scroll))
				get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if library_scroll == null or scroll_hint == null:
		return
	var bar: VScrollBar = library_scroll.get_v_scroll_bar()
	scroll_hint.global_position = library_scroll.global_position + Vector2(0, library_scroll.size.y - 24.0)
	scroll_hint.size = Vector2(library_scroll.size.x, 24.0)
	scroll_hint.visible = bar.max_value > bar.min_value + 1.0 and library_scroll.scroll_vertical < bar.max_value - library_scroll.size.y - 1.0


func apply_stage_width(stage_width: float) -> void:
	# 宽屏把整张准备页横向铺开：左侧武器库与右侧当前配装同时变宽。
	_stage_width = stage_width
	size = Vector2(stage_width, 720.0)
	if outer_panel != null:
		outer_panel.position.x = 28.0
		outer_panel.size.x = maxf(1224.0, stage_width - 56.0)
	if left_column != null:
		left_column.custom_minimum_size.x = maxf(720.0, stage_width - 56.0 - 48.0 - 20.0 - 400.0 - 24.0)
	if grid != null and not PuffAccessibility.large_text:
		grid.columns = 5 if stage_width >= 1560.0 else 4
	if details_modal != null:
		details_modal.position = Vector2((stage_width - details_modal.size.x) * 0.5, (720.0 - details_modal.size.y) * 0.5)


func refresh_text_scale() -> void:
	if grid != null:
		grid.columns = 3 if PuffAccessibility.large_text else (5 if _stage_width >= 1560.0 else 4)
	for card in cards:
		if card != null:
			card.refresh_layout()


func set_loadout(data: Dictionary, save_data: Dictionary) -> void:
	current_loadout = PuffLoadout.new(data).to_dict()
	active_slot = 0
	best_label.text = "本机最佳 %d 分" % int(save_data.get("best_score", 0))
	level_id = str(save_data.get("level_id", "level_01"))
	_update_level_button()
	if details_overlay != null:
		details_overlay.visible = false
	if details_box != null:
		details_box.visible = true
	if details_button != null:
		details_button.text = "改装与工具"
	_refresh()
	call_deferred("_reset_scroll")


func _update_level_button() -> void:
	if level_button == null:
		return
	var level_name := "旧码头"
	if level_id == "level_02":
		level_name = "夜航回收港"
	level_button.text = "关卡 · %s" % level_name
	PuffTheme.sync_button_accessibility(level_button, "切换关卡，当前 %s" % level_name)


func _reset_scroll() -> void:
	if library_scroll != null:
		library_scroll.scroll_vertical = 0


func get_loadout() -> Dictionary:
	return PuffLoadout.new(current_loadout).to_dict()


func _select_active_slot(index: int) -> void:
	active_slot = index
	_refresh()


func _apply_recommended() -> void:
	current_loadout = PuffData.default_loadout()
	active_slot = 0
	_refresh()


func _clear_suppress_click() -> void:
	_suppress_click = false


func _select_weapon(weapon_id: String) -> void:
	if _suppress_click:
		return
	var other := 1 - active_slot
	if str(current_loadout["weapons"][other]["id"]) == weapon_id:
		current_loadout["weapons"][other]["id"] = str(current_loadout["weapons"][active_slot]["id"])
	current_loadout["weapons"][active_slot]["id"] = weapon_id
	_refresh()


func _select_module(module_id: String) -> void:
	var module: Dictionary = PuffData.modules().get(module_id, {})
	if module.is_empty():
		return
	current_loadout["weapons"][active_slot][str(module.get("slot", "part"))] = module_id
	_refresh()


func _select_tool(tool_id: String) -> void:
	current_loadout["tool"] = tool_id
	_refresh()


func _refresh() -> void:
	if current_loadout.is_empty():
		current_loadout = PuffData.default_loadout()
	var primary := str(current_loadout["weapons"][0]["id"])
	var secondary := str(current_loadout["weapons"][1]["id"])
	for card in cards:
		var id := str(card.weapon.get("id", ""))
		card.set_selected("主" if id == primary else ("副" if id == secondary else ""))
	var weapons := PuffData.weapons()
	var active_weapon := str(current_loadout["weapons"][active_slot]["id"])
	var wdata: Dictionary = weapons.get(active_weapon, {})
	weapon_icon.set_weapon(wdata)
	for i in slot_tabs.size():
		var id := primary if i == 0 else secondary
		var w: Dictionary = weapons.get(id, {})
		var selected := i == active_slot
		slot_tabs[i].text = ("✓ " if selected else "") + ("主 · " if i == 0 else "副 · ") + str(w.get("name", ""))
		PuffTheme.sync_button_accessibility(slot_tabs[i], "%s，%s，当前武器 %s" % ["主武器槽" if i == 0 else "副武器槽", "已选中" if selected else "按下切换", str(w.get("name", ""))])
		_style_tab(slot_tabs[i], selected)
	mode_chip.text = "当前：主武器" if active_slot == 0 else "当前：副武器"
	summary_label.text = "%s · %s" % [str(wdata.get("name", "")), str(wdata.get("class", ""))]
	role_label.text = "%s · %s" % [str(wdata.get("class", "")), str(wdata.get("role", ""))]
	desc_label.text = str(wdata.get("desc", ""))
	var effective := PuffLoadout.new(current_loadout).effective_weapon(active_slot)
	stats_label.text = "伤害 %.1f · 射程 %s\n弹匣 %d · 换弹 %.1fs" % [
		float(effective.get("damage", 0.0)) * float(effective.get("pellets", 1)),
		float(effective.get("range", 0.0)), int(effective.get("mag", 0)),
		float(effective.get("reload", 0.0))
	]
	stats_label.accessibility_description = "伤害 %.1f，射程 %.1f 米，弹匣 %d，射击间隔 %.2f 秒，换弹 %.2f 秒" % [
		float(effective.get("damage", 0.0)) * float(effective.get("pellets", 1)),
		float(effective.get("range", 0.0)), int(effective.get("mag", 0)),
		float(effective.get("fire_interval", 0.0)), float(effective.get("reload", 0.0))
	]
	var weapon_slot: Dictionary = current_loadout["weapons"][active_slot]
	for entry in module_buttons:
		var module: Dictionary = entry["module"]
		var button: Button = entry["button"]
		var selected := str(weapon_slot.get(str(module.get("slot", "part")), "")) == str(module.get("id", ""))
		button.text = ("✓ " if selected else "") + str(button.get_meta("base_text", ""))
		PuffTheme.sync_button_accessibility(button, "%s，%s" % [str(module.get("name", "")), "已安装" if selected else "按下安装"])
		_style_chip(button, selected, str(module.get("color", PuffTheme.TEAL)))
	for entry in tool_buttons:
		var tool: Dictionary = entry["tool"]
		var button: Button = entry["button"]
		var selected := str(current_loadout.get("tool", "bubble")) == str(tool.get("id", ""))
		button.text = ("✓ " if selected else "") + str(button.get_meta("base_text", ""))
		PuffTheme.sync_button_accessibility(button, "%s，%s" % [str(tool.get("name", "")), "已选择" if selected else "按下选择"])
		_style_chip(button, selected, str(tool.get("color", PuffTheme.TEAL)))
	var a: Dictionary = weapons.get(primary, {})
	var b: Dictionary = weapons.get(secondary, {})
	hint_label.text = "主 %s · 副 %s" % [str(a.get("name", "")), str(b.get("name", ""))]
	loadout_changed.emit(current_loadout.duplicate(true), active_slot)


func _build_details_overlay() -> void:
	details_overlay = Control.new()
	details_overlay.name = "DetailsOverlay"
	details_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	details_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	details_overlay.visible = false
	add_child(details_overlay)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.13, 0.12, 0.58)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	details_overlay.add_child(dim)
	details_modal = PanelContainer.new()
	details_modal.custom_minimum_size = Vector2(780, 600)
	details_modal.size = Vector2(780, 600)
	details_modal.position = (Vector2(1280, 720) - details_modal.size) * 0.5
	details_modal.add_theme_stylebox_override("panel", PuffUIParts.panel_style(PuffDesignTokens.color("surface").to_html(), PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("lg", 24), true, 0))
	details_overlay.add_child(details_modal)
	var margin := MarginContainer.new()
	PuffUIParts.margin(margin, 22, 16, 22, 16)
	details_modal.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	box.add_child(header)
	header.add_child(PuffUIParts.label("改装与工具", "heading_md", PuffDesignTokens.color("ink").to_html(), true))
	header.add_child(PuffUIParts.h_expander())
	details_close_button = PuffUIParts.button("完成", PuffDesignTokens.color("mint").to_html(), false, "button_sm", 68)
	details_close_button.custom_minimum_size.x = 110
	details_close_button.accessibility_description = "收起改装与工具"
	details_close_button.pressed.connect(_close_details_overlay)
	header.add_child(details_close_button)
	var scroll := PuffUIParts.scroll()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	details_box.visible = true
	details_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(details_box)


func _toggle_details_overlay() -> void:
	if details_overlay == null:
		return
	if details_overlay.visible:
		_close_details_overlay()
	else:
		details_overlay.visible = true
		details_button.text = "收起改装"
		PuffTheme.sync_button_accessibility(details_button, "改装详情已展开，按下收起")
		if details_close_button != null:
			details_close_button.grab_focus()


func _close_details_overlay() -> void:
	if details_overlay != null:
		details_overlay.visible = false
	if details_button != null:
		details_button.text = "改装与工具"
		PuffTheme.sync_button_accessibility(details_button, "改装详情已收起，按下展开")
		details_button.grab_focus()


func _make_module_button(module: Dictionary) -> Button:
	var button := PuffUIParts.button("", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 76)
	button.set_meta("base_text", "%s\n%s" % [str(module.get("name", "")), _short_module_text(str(module.get("id", "")))])
	button.text = str(button.get_meta("base_text"))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	PuffTheme.sync_button_accessibility(button, "%s。按下为当前武器安装或取消" % _short_module_text(str(module.get("id", ""))))
	return button


func _make_tool_button(tool: Dictionary) -> Button:
	var button := PuffUIParts.button("", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 80)
	button.set_meta("base_text", "%s\n%s" % [str(tool.get("name", "")), _short_tool_text(str(tool.get("id", "")))])
	button.text = str(button.get_meta("base_text"))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	PuffTheme.sync_button_accessibility(button, "%s。按下选择此工具" % _short_tool_text(str(tool.get("id", ""))))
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
		"bubble": return "护盾"
		"sonic": return "推开"
		"magnet": return "吸取"
		_: return ""


func _request_launch() -> void:
	current_loadout = get_loadout()
	launch_requested.emit(current_loadout)


func _request_test_range() -> void:
	current_loadout = get_loadout()
	test_range_requested.emit(current_loadout)


func _style_tab(button: Button, selected: bool) -> void:
	var normal: StyleBoxFlat
	if selected:
		normal = PuffUIParts.panel_style(PuffDesignTokens.color("primary").to_html(), PuffDesignTokens.color("success").to_html(), 2, PuffDesignTokens.radius("sm", 12), true, 8)
	else:
		normal = PuffUIParts.panel_style(PuffDesignTokens.color("surface").to_html(), PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("sm", 12), false, 8)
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
	var normal := PuffUIParts.panel_style(bg_color.to_html(), border_color.to_html(), 2 if selected else 1, PuffDesignTokens.radius("sm", 12), selected, 8)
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


func _translucent_style(hex: String, alpha: float, border: String = "", border_width: int = 1, radius: int = 28, shadow: bool = true) -> StyleBoxFlat:
	var box := PuffUIParts.panel_style(hex, border, border_width, radius, shadow, 0)
	box.bg_color.a = alpha
	return box
