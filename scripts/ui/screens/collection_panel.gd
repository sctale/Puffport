class_name PuffCollectionPanel
extends PanelContainer

signal close_requested

var grid: GridContainer
var progress_label: Label
var progress_bar: ProgressBar
var badge_labels: Dictionary = {}
var save_data: Dictionary = {}


func _ready() -> void:
	visible = false
	_build()


func _build() -> void:
	add_theme_stylebox_override("panel", PuffUIParts.panel_style("#FFF8E8", "#E3CAAB", 1, 30, true, 0))
	var margin := MarginContainer.new()
	PuffUIParts.margin(margin, 28, 20, 28, 18)
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	box.add_child(header)
	header.add_child(PuffUIParts.label("回收图鉴", "heading_lg", PuffDesignTokens.color("ink").to_html(), true))
	header.add_child(PuffUIParts.h_expander())
	progress_label = PuffUIParts.label("", "body_sm", PuffDesignTokens.color("success").to_html(), true)
	header.add_child(progress_label)
	box.add_child(PuffUIParts.label("带回港口才会登记；豆豆护住的也算。", "caption", PuffDesignTokens.color("ink_soft").to_html()))
	progress_bar = ProgressBar.new()
	progress_bar.custom_minimum_size = Vector2(0, 12)
	progress_bar.show_percentage = false
	progress_bar.add_theme_stylebox_override("background", PuffUIParts.panel_style("#E8DCC6", "", 0, 6))
	progress_bar.add_theme_stylebox_override("fill", PuffUIParts.panel_style(PuffTheme.TEAL, "", 0, 6))
	box.add_child(progress_bar)
	# 长线徽章：只记次数，不做数值成长。
	var badges_row := HBoxContainer.new()
	badges_row.add_theme_constant_override("separation", 14)
	box.add_child(badges_row)
	for spec in [["full_haul", "满载 8 件"], ["steady", "全程不掉盾"], ["fast_return", "20 秒返航"]]:
		var badge := PuffUIParts.label("", "caption", PuffDesignTokens.color("ink_soft").to_html())
		badge.add_theme_constant_override("outline_size", 0)
		badges_row.add_child(badge)
		badge_labels[str(spec[0])] = {"label": badge, "text": str(spec[1])}
	box.add_child(PuffUIParts.spacer(2))
	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 7)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := PuffUIParts.scroll()
	box.add_child(scroll)
	scroll.add_child(grid)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	box.add_child(footer)
	footer.add_child(PuffUIParts.label("拿到核心就返航。", "caption", PuffDesignTokens.color("ink_soft").to_html()))
	footer.add_child(PuffUIParts.h_expander())
	var close := PuffUIParts.button("关闭", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
	close.custom_minimum_size.x = 120
	close.accessibility_description = "关闭回收图鉴"
	close.pressed.connect(func() -> void: close_requested.emit())
	footer.add_child(close)


func set_data(data: Dictionary) -> void:
	save_data = data.duplicate(true)
	refresh()


func refresh() -> void:
	if grid == null:
		return
	for child in grid.get_children():
		child.queue_free()
	var collection: Dictionary = save_data.get("collection", {})
	var found_total := 0
	var found_count := 0
	var items: Array = PuffData.items_doc().get("items", [])
	for item in items:
		var count := int(collection.get(str(item.get("id", "")), 0))
		if count > 0:
			found_total += 1
			found_count += count
		var card := _card(item, count)
		grid.add_child(card)
		if PuffAccessibility.reduced_motion:
			card.modulate = Color.WHITE
			card.scale = Vector2.ONE
			continue
		card.modulate = Color(1, 1, 1, 0)
		card.scale = Vector2(0.94, 0.94)
		card.pivot_offset = Vector2(210, 38)
		var card_tween := create_tween().set_parallel(true)
		card_tween.tween_property(card, "modulate:a", 1.0, PuffDesignTokens.motion("quick", 0.22)).set_delay(float(grid.get_child_count() - 1) * 0.035)
		card_tween.tween_property(card, "scale", Vector2.ONE, PuffDesignTokens.motion("standard", 0.24)).set_delay(float(grid.get_child_count() - 1) * 0.035).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	progress_label.text = "已收集 %d/%d · 共带回 %d 件" % [found_total, items.size(), found_count]
	progress_bar.max_value = items.size()
	progress_bar.value = found_total
	var badges: Dictionary = save_data.get("badges", {})
	for key in badge_labels.keys():
		var entry: Dictionary = badge_labels[key]
		var count := int(badges.get(key, 0))
		var label: Label = entry["label"]
		label.text = ("● %s ×%d" % [str(entry["text"]), count]) if count > 0 else ("○ %s" % str(entry["text"]))
		label.add_theme_color_override("font_color", PuffDesignTokens.color("success" if count > 0 else "ink_soft"))


func _card(item: Dictionary, count: int) -> PanelContainer:
	var found := count > 0
	var rarity_color := str(item.get("rarity_color", "#A8C7B5"))
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(425, 76)
	card.add_theme_stylebox_override("panel", PuffUIParts.panel_style("#F4EAD6", rarity_color if found else "#D9CCB2", 2 if found else 1, 16))
	var margin := MarginContainer.new()
	PuffUIParts.margin(margin, 10, 6, 10, 6)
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
		unknown.add_theme_stylebox_override("panel", PuffUIParts.panel_style("#E8DCC6", "#D1C3A8", 1, 14))
		var q := PuffUIParts.label("?", "heading_md", PuffDesignTokens.color("ink_soft").to_html(), true)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		unknown.add_child(q)
		row.add_child(unknown)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(PuffUIParts.label(str(item.get("name", "")) if found else "未发现", "body_sm", PuffDesignTokens.color("ink").to_html() if found else PuffDesignTokens.color("ink_soft").to_html(), true))
	if found:
		var rarity_text := "NEW · 第一次带回" if count == 1 else "%s · 已带回 %d 次" % [str(item.get("rarity_name", "普通")), count]
		if count >= 3:
			rarity_text += " · ★"
		info.add_child(PuffUIParts.label(rarity_text, "caption", PuffTheme.accessible_ink(rarity_color, PuffDesignTokens.color("surface"), 4.5)))
		info.add_child(PuffUIParts.label(str(item.get("desc", "")), "caption", PuffDesignTokens.color("ink_soft").to_html()))
	else:
		info.add_child(PuffUIParts.label("继续探索回收港", "caption", PuffDesignTokens.color("ink_soft").to_html()))
	var value := PuffUIParts.label(("%d 分" % int(item.get("value", 0))) if found else "?", "body_sm", PuffDesignTokens.color("success").to_html() if found else PuffDesignTokens.color("ink_soft").to_html(), true)
	value.custom_minimum_size.x = 58
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	return card
