class_name PuffBagPanel
extends PanelContainer

signal choice_requested(mode: String)

var icon: PuffItemIcon
var name_label: Label
var value_label: Label
var desc_label: Label
var inventory_label: Label
var slot_nodes: Array[PanelContainer] = []
var partner_slot_nodes: Array[PanelContainer] = []
var swap_button: Button
var swap_detail: Label
var partner_button: Button
var pending_sim: PuffRunSim


func _ready() -> void:
	visible = false
	_build()


func _build() -> void:
	add_theme_stylebox_override("panel", PuffUIParts.panel_style(PuffDesignTokens.color("surface").to_html(), "#E3CAAB", 1, 30, true, 0))
	var margin := MarginContainer.new()
	PuffUIParts.margin(margin, 28, 22, 28, 22)
	add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)
	var scroll := PuffUIParts.scroll()
	layout.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	scroll.add_child(box)
	box.add_child(PuffUIParts.label("背包满了", "heading_md", PuffDesignTokens.color("ink").to_html(), true))
	var preview := HBoxContainer.new()
	preview.add_theme_constant_override("separation", 16)
	box.add_child(preview)
	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(100, 100)
	icon_frame.add_theme_stylebox_override("panel", PuffUIParts.panel_style(PuffDesignTokens.color("border").to_html(), PuffDesignTokens.color("border_strong").to_html(), 1, PuffDesignTokens.radius("lg", 24)))
	preview.add_child(icon_frame)
	var icon_margin := MarginContainer.new()
	PuffUIParts.margin(icon_margin, 12, 12, 12, 12)
	icon_frame.add_child(icon_margin)
	icon = PuffItemIcon.new()
	icon_margin.add_child(icon)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 3)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.add_child(info)
	name_label = PuffUIParts.label("", "heading_md", PuffDesignTokens.color("ink").to_html(), true)
	info.add_child(name_label)
	value_label = PuffUIParts.label("", "body_sm", PuffDesignTokens.color("success").to_html(), true)
	info.add_child(value_label)
	desc_label = PuffUIParts.label("", "caption", PuffDesignTokens.color("ink_soft").to_html())
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(desc_label)
	inventory_label = PuffUIParts.label("", "caption", PuffDesignTokens.color("ink_soft").to_html())
	inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inventory_label.custom_minimum_size = Vector2(0, 48)
	box.add_child(inventory_label)
	var slot_row := HBoxContainer.new()
	slot_row.add_theme_constant_override("separation", 4)
	box.add_child(slot_row)
	var bag_caption := PuffUIParts.label("背包", "caption", PuffTheme.INK_SOFT, true)
	bag_caption.custom_minimum_size.x = 36
	slot_row.add_child(bag_caption)
	for i in 6:
		var slot := _make_slot()
		slot_row.add_child(slot)
		slot_nodes.append(slot)
	var partner_caption := PuffUIParts.label("豆豆", "caption", PuffTheme.INK_SOFT, true)
	partner_caption.custom_minimum_size.x = 40
	slot_row.add_child(partner_caption)
	for i in 2:
		var slot := _make_slot()
		slot_row.add_child(slot)
		partner_slot_nodes.append(slot)
	var footer_box := VBoxContainer.new()
	footer_box.add_theme_constant_override("separation", 6)
	layout.add_child(footer_box)
	footer_box.add_child(PuffUIParts.spacer(2))
	swap_button = PuffUIParts.button("换下最低", PuffDesignTokens.color("coral_action").to_html(), true, "button_sm", 68)
	swap_button.accessibility_description = "换下背包中每格价值最低的物资"
	swap_button.pressed.connect(func() -> void: choice_requested.emit("swap"))
	footer_box.add_child(swap_button)
	swap_detail = PuffUIParts.label("", "caption", PuffDesignTokens.color("ink_soft").to_html())
	swap_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer_box.add_child(swap_detail)
	partner_button = PuffUIParts.button("交给豆豆（失败也保住）", PuffDesignTokens.color("mint").to_html(), false, "button_sm", 68)
	partner_button.accessibility_description = "把当前物资放进豆豆的两格背包"
	partner_button.pressed.connect(func() -> void: choice_requested.emit("partner"))
	footer_box.add_child(partner_button)
	var ignore := PuffUIParts.button("先放着", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
	ignore.accessibility_description = "不拿当前物资，继续探索"
	ignore.pressed.connect(func() -> void: choice_requested.emit("drop"))
	footer_box.add_child(ignore)
	var note := PuffUIParts.label("核心必须带回；失败时豆豆会保住它两格里的物资，背包其余清空。", "caption", PuffDesignTokens.color("ink_soft").to_html())
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer_box.add_child(note)


func show_prompt(run_sim: PuffRunSim) -> void:
	pending_sim = run_sim
	if run_sim.pending_pickup.is_empty():
		return
	var template: Dictionary = run_sim.pending_pickup["template"]
	icon.set_item(template)
	name_label.text = str(template.get("name", "物资"))
	var rarity_color := str(template.get("rarity_color", "#5BC0BE"))
	var slots := maxi(1, int(template.get("slots", 1)))
	var value := int(template.get("value", 0))
	value_label.text = "%s · %d 分 · %d 格" % [str(template.get("rarity_name", "普通")), value, slots]
	value_label.add_theme_color_override("font_color", PuffTheme.accessible_ink(rarity_color, PuffDesignTokens.color("surface"), 4.5))
	desc_label.text = str(template.get("desc", ""))
	inventory_label.text = _inventory_summary(run_sim.inventory, run_sim.inventory.capacity) + "\n" + _inventory_summary(run_sim.partner_inventory, run_sim.partner_inventory.capacity).replace("背包", "豆豆")
	_refresh_slots(run_sim.inventory, run_sim.partner_inventory)
	var plan: Dictionary = run_sim.swap_plan_for_pending()
	var plan_entries: Array = plan.get("entries", [])
	swap_button.disabled = not bool(plan.get("fits", false))
	if swap_button.disabled:
		swap_button.text = "还差 %d 格" % int(plan.get("need", 0))
		swap_detail.text = "核心不能丢；放不下就先留着。"
		PuffTheme.sync_button_accessibility(swap_button, "还差 %d 格，核心不能丢，放不下就先留着" % int(plan.get("need", 0)))
	elif plan_entries.is_empty():
		swap_button.text = "收进背包"
		swap_detail.text = "拿后 %d/%d 格。" % [run_sim.inventory.used_slots() + slots, run_sim.inventory.capacity]
		PuffTheme.sync_button_accessibility(swap_button, "收进背包，拿后 %d/%d 格" % [run_sim.inventory.used_slots() + slots, run_sim.inventory.capacity])
	else:
		var names: Array[String] = []
		for item in plan_entries:
			names.append(str(item.get("name", "物资")))
		var freed := int(plan.get("freed", 0))
		swap_button.text = "换下 %d 件，腾 %d 格" % [names.size(), freed]
		swap_detail.text = "会放下：%s" % "、".join(names)
		PuffTheme.sync_button_accessibility(swap_button, "换下 %d 件，腾出 %d 格。会放下：%s" % [names.size(), freed, "、".join(names)])
	partner_button.disabled = not run_sim.can_partner_take_pending()
	if partner_button.disabled:
		partner_button.text = "豆豆没空位"
		PuffTheme.sync_button_accessibility(partner_button, "豆豆没空位，当前物资交给豆豆会超容量")
	else:
		partner_button.text = "交给豆豆 %d/2（失败也保住）" % run_sim.partner_inventory.used_slots()
		PuffTheme.sync_button_accessibility(partner_button, "交给豆豆，当前 %d/2 格" % run_sim.partner_inventory.used_slots())


func _make_slot() -> PanelContainer:
	var slot := PanelContainer.new()
	slot.custom_minimum_size = Vector2(31, 27)
	slot.add_theme_stylebox_override("panel", PuffUIParts.panel_style("#FFF6E1", "#D8C9AC", 1, 7))
	return slot


func _refresh_slots(inv: PuffInventory, partner: PuffInventory) -> void:
	for slot in slot_nodes:
		slot.add_theme_stylebox_override("panel", PuffUIParts.panel_style("#FFF6E1", "#D8C9AC", 1, 7))
	for slot in partner_slot_nodes:
		slot.add_theme_stylebox_override("panel", PuffUIParts.panel_style("#FFF6E1", "#D8C9AC", 1, 7))
	_fill_slots(inv, slot_nodes)
	_fill_slots(partner, partner_slot_nodes)


func _fill_slots(inv: PuffInventory, nodes: Array[PanelContainer]) -> void:
	var cursor := 0
	for item in inv.items:
		var slots := maxi(1, int(item.get("slots", 1)))
		var col := PuffTheme.color(str(item.get("color", "#FFD166")))
		for i in slots:
			if cursor + i < nodes.size():
				nodes[cursor + i].add_theme_stylebox_override("panel", PuffUIParts.panel_style(col.darkened(0.05).to_html(), col.darkened(0.28).to_html(), 2, 7))
		cursor += slots


func _inventory_summary(inv: PuffInventory, capacity: int) -> String:
	var names: Array[String] = []
	for item in inv.items:
		names.append(str(item.get("name", "物资")))
	var lines: Array[String] = []
	for i in range(0, names.size(), 2):
		lines.append("、".join(names.slice(i, mini(names.size(), i + 2))))
	return "背包 %d/%d：%s" % [inv.used_slots(), capacity, "\n".join(lines) if not lines.is_empty() else "空"]
