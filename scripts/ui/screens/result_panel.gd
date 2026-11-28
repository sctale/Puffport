class_name PuffResultPanel
extends PanelContainer

signal retry_requested
signal home_requested
signal result_ready

var title_label: Label
var message_label: Label
var score_label: Label
var stars_label: Label
var grade_label: Label
var badge_panel: PanelContainer
var badge_label: Label
var stat_values: Array[Label] = []
var stats_label: Label
var new_label: Label
var note_label: Label
var items_title: Label
var items_grid: GridContainer
var empty_label: Label


func _ready() -> void:
	visible = false
	_build()


func _build() -> void:
	add_theme_stylebox_override("panel", PuffUIParts.panel_style("#FFF8E8", "#E3CAAB", 1, 30, true, 0))
	var margin := MarginContainer.new()
	PuffUIParts.margin(margin, 28, 24, 28, 22)
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)
	var main_scroll := PuffUIParts.scroll()
	box.add_child(main_scroll)
	var main_row := HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 22)
	main_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_scroll.add_child(main_row)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(380, 0)
	left.add_theme_constant_override("separation", 4)
	main_row.add_child(left)
	title_label = PuffUIParts.label("返航成功", "heading_lg", PuffDesignTokens.color("success").to_html(), true)
	left.add_child(title_label)
	message_label = PuffUIParts.label("", "body_sm", PuffDesignTokens.color("ink_soft").to_html())
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.custom_minimum_size = Vector2(380, 52)
	left.add_child(message_label)
	score_label = PuffUIParts.label("0", "display_lg", PuffDesignTokens.color("coral_text").to_html(), true)
	left.add_child(score_label)
	var grade_row := HBoxContainer.new()
	grade_row.add_theme_constant_override("separation", 10)
	left.add_child(grade_row)
	stars_label = PuffUIParts.label("★★★", "heading_md", PuffDesignTokens.color("gold_text").to_html(), true)
	grade_row.add_child(stars_label)
	grade_label = PuffUIParts.label("", "body_md", PuffDesignTokens.color("success").to_html(), true)
	grade_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	grade_row.add_child(grade_label)
	var badge_row := HBoxContainer.new()
	badge_row.add_theme_constant_override("separation", 8)
	left.add_child(badge_row)
	badge_panel = PanelContainer.new()
	badge_panel.add_theme_stylebox_override("panel", PuffUIParts.panel_style("#E7F7EF", "#B7D8C4", 1, 12))
	var badge_margin := MarginContainer.new()
	PuffUIParts.margin(badge_margin, 10, 3, 10, 3)
	badge_panel.add_child(badge_margin)
	badge_label = PuffUIParts.label("新纪录", "caption", PuffDesignTokens.color("success").to_html(), true)
	badge_margin.add_child(badge_label)
	badge_row.add_child(badge_panel)
	var stat_row := HBoxContainer.new()
	stat_row.add_theme_constant_override("separation", 6)
	left.add_child(stat_row)
	for caption in ["击败", "命中率", "剩余", "带回"]:
		var stat_pill := PanelContainer.new()
		stat_pill.custom_minimum_size = Vector2(87, 58)
		stat_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat_pill.add_theme_stylebox_override("panel", PuffUIParts.panel_style("#F2E9D6", "#E2D4B9", 1, 14))
		var stat_margin := MarginContainer.new()
		PuffUIParts.margin(stat_margin, 8, 5, 8, 5)
		stat_pill.add_child(stat_margin)
		var stat_box := VBoxContainer.new()
		stat_box.add_theme_constant_override("separation", 0)
		stat_margin.add_child(stat_box)
		var stat_value := PuffUIParts.label("-", "body_md", PuffDesignTokens.color("ink").to_html(), true)
		stat_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stat_box.add_child(stat_value)
		var stat_caption := PuffUIParts.label(caption, "caption", PuffDesignTokens.color("ink_soft").to_html())
		stat_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stat_box.add_child(stat_caption)
		stat_row.add_child(stat_pill)
		stat_values.append(stat_value)
	stats_label = PuffUIParts.label("", "caption", PuffDesignTokens.color("ink_soft").to_html())
	left.add_child(stats_label)
	new_label = PuffUIParts.label("", "caption", PuffTheme.accessible_ink(PuffTheme.YELLOW, PuffDesignTokens.color("surface"), 4.5), true)
	new_label.visible = false
	left.add_child(new_label)
	left.add_child(PuffUIParts.spacer(2))
	var best_note := PanelContainer.new()
	best_note.add_theme_stylebox_override("panel", PuffUIParts.panel_style("#E7F7EF", "", 0, 16))
	left.add_child(best_note)
	var best_margin := MarginContainer.new()
	PuffUIParts.margin(best_margin, 14, 10, 14, 10)
	best_note.add_child(best_margin)
	note_label = PuffUIParts.label("", "caption", PuffDesignTokens.color("ink").to_html())
	note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	best_margin.add_child(note_label)
	left.add_child(PuffUIParts.expander())
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	main_row.add_child(right)
	items_title = PuffUIParts.label("带回清单", "body_md", PuffDesignTokens.color("ink").to_html(), true)
	right.add_child(items_title)
	items_grid = GridContainer.new()
	items_grid.columns = 2
	items_grid.add_theme_constant_override("h_separation", 8)
	items_grid.add_theme_constant_override("v_separation", 7)
	items_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(items_grid)
	empty_label = PuffUIParts.label("背包空空的，但人回来了。", "caption", PuffDesignTokens.color("ink_soft").to_html())
	empty_label.visible = false
	right.add_child(empty_label)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	box.add_child(footer)
	var retry := PuffUIParts.button("再来一次", PuffDesignTokens.color("coral_action").to_html(), true, "button_md", 68)
	retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retry.accessibility_description = "使用相同配装再开始一局"
	retry.pressed.connect(func() -> void: retry_requested.emit())
	footer.add_child(retry)
	var home := PuffUIParts.button("回港口", PuffDesignTokens.color("primary").to_html(), false, "button_md", 68)
	home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home.accessibility_description = "返回港口首页"
	home.pressed.connect(func() -> void: home_requested.emit())
	footer.add_child(home)


func show_result(result: Dictionary, best_before: int = 0) -> void:
	var success := bool(result.get("success", false))
	var reason := str(result.get("reason", "time"))
	title_label.text = "返航成功" if success else ("巨像追上了" if reason == "pursuit" else ("护盾被冲散了" if reason == "shields" else "这次没赶上"))
	title_label.add_theme_color_override("font_color", PuffDesignTokens.color("success" if success else "coral_text"))
	var shots := int(result.get("shots", 0))
	var hits := int(result.get("hits", 0))
	var accuracy := 0 if shots <= 0 else int(round(float(hits) / float(shots) * 100.0))
	var carried_count := (result.get("items", []) as Array).size() if success else (result.get("kept", []) as Array).size()
	var score := int(result.get("score", 0))
	if success:
		message_label.text = "平安返航，物资已登记。"
	elif reason == "pursuit":
		message_label.text = "巨像追上了，保住 %d 件物资。" % carried_count
	elif reason == "shields":
		message_label.text = "豆豆拉你们返航，保住 %d 件物资。" % carried_count
	else:
		message_label.text = "这次没赶上，保住 %d 件物资。" % carried_count
	score_label.text = "0 分"
	if PuffAccessibility.reduced_motion:
		_set_score(float(score))
	else:
		var score_tween := create_tween()
		score_tween.tween_method(_set_score, 0.0, float(score), PuffDesignTokens.motion("slow", 0.8))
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
	stars_label.text = "★".repeat(stars) + "☆".repeat(3 - stars)
	stars_label.visible = success
	if PuffAccessibility.reduced_motion:
		stars_label.modulate = Color.WHITE
		stars_label.scale = Vector2.ONE
	else:
		stars_label.modulate = Color(1, 1, 1, 0)
		stars_label.scale = Vector2(0.55, 0.55)
		var star_tween := create_tween().set_parallel(true)
		star_tween.tween_property(stars_label, "modulate:a", 1.0, PuffDesignTokens.motion("quick", 0.2)).set_delay(0.3)
		star_tween.tween_property(stars_label, "scale", Vector2.ONE, PuffDesignTokens.motion("standard", 0.36)).set_delay(0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	grade_label.text = grade
	grade_label.add_theme_color_override("font_color", PuffDesignTokens.color("success" if success else "coral_text"))
	if stat_values.size() == 4:
		stat_values[0].text = "%d" % int(result.get("kills", 0))
		stat_values[1].text = "%d%%" % accuracy
		stat_values[2].text = PuffTheme.format_time(float(result.get("time_left", 0.0)))
		stat_values[3].text = "%d" % carried_count
	var is_record := success and score > best_before
	badge_panel.visible = is_record
	badge_label.text = "新纪录" if is_record else ""
	var collection: Dictionary = result.get("collection", {})
	var collection_suffix := ""
	if not collection.is_empty():
		collection_suffix = "图鉴 %d/%d" % [int(collection.get("found", 0)), int(collection.get("total", 0))]
	stats_label.text = collection_suffix if collection_suffix != "" else "本局分数计入港口记录。"
	new_label.visible = int(collection.get("new", 0)) > 0
	new_label.text = "NEW · 新发现 %d 种" % int(collection.get("new", 0))
	if bool(result.get("has_core", false)):
		if success:
			note_label.text = "核心已登记。%s" % ("提前返航 +%d 分。" % int(result.get("bonus", 0)) if int(result.get("bonus", 0)) > 0 else "物资计入本局分数。")
		else:
			note_label.text = "核心被豆豆护住，但还没真正返航。"
	elif reason == "pursuit":
		note_label.text = "核心被收走。下次拿到就返航。"
	else:
		note_label.text = "核心没带回。下次先找核心。"
	items_title.text = ("带回清单 · %d 件" % carried_count) if success else ("保住的物资 · %d 件" % carried_count)
	for child in items_grid.get_children():
		child.queue_free()
	var entries: Array = result.get("items", []) if success else result.get("kept", [])
	for item in entries:
		items_grid.add_child(_result_item(item))
	empty_label.visible = entries.is_empty()
	result_ready.emit(success)


func _set_score(value: float) -> void:
	score_label.text = "%d 分" % int(round(value))


func _result_item(item: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(226, 0)
	var rarity_color := str(item.get("rarity_color", "#E4D3B8"))
	panel.add_theme_stylebox_override("panel", PuffUIParts.panel_style("#F2E9D6", rarity_color, 2, 14))
	var margin := MarginContainer.new()
	PuffUIParts.margin(margin, 10, 7, 10, 7)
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
	text_box.add_child(PuffUIParts.label(str(item.get("name", "")), "body_md", PuffTheme.INK, true))
	text_box.add_child(PuffUIParts.label("%s · %d 分" % [str(item.get("rarity_name", "普通")), int(item.get("value", 0))], "caption", PuffTheme.accessible_ink(rarity_color, PuffDesignTokens.color("surface"), 4.5)))
	return panel
