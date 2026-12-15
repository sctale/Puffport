extends SceneTree

# 大字/标准模式布局探针：验证关键按钮可见、弹窗不越界、滚动内容可到达。

var failures: Array[String] = []
var checks := 0
var layout_size := Vector2i(1280, 720)


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--layout-size="):
			var parts := arg.trim_prefix("--layout-size=").split("x")
			if parts.size() == 2:
				layout_size = Vector2i(int(parts[0]), int(parts[1]))
	call_deferred("_run")


func _run() -> void:
	root.size = layout_size
	PuffAccessibility.large_text = false
	PuffAccessibility.reduced_motion = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	await _audit_mode(main, false)
	PuffAccessibility.large_text = true
	main.ui.refresh_accessibility_ui()
	await process_frame
	await process_frame
	await _audit_mode(main, true)
	main._stop_simulation()
	main.audio.stop_music()
	await create_timer(0.15).timeout
	main.queue_free()
	await process_frame
	await process_frame
	if failures.is_empty():
		print("LAYOUT_OK size=%dx%d checks=%d" % [layout_size.x, layout_size.y, checks])
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		print("LAYOUT_FAIL size=%dx%d checks=%d failures=%d" % [layout_size.x, layout_size.y, checks, failures.size()])
		quit(1)


func _audit_mode(main: Node, large_text: bool) -> void:
	var mode_name := "large" if large_text else "normal"
	var before := failures.size()
	await _audit_screen(main, mode_name + "/home", main.open_home, [])
	await _audit_screen(main, mode_name + "/prep", main.open_prep, ["试射", "出发 →"])
	await _audit_screen(main, mode_name + "/prep_details", func() -> void:
		main.open_prep()
		main.ui.prep_details_button.pressed.emit()
	, ["试射", "出发 →"])
	await _audit_screen(main, mode_name + "/run", func() -> void: main.start_run(PuffData.default_loadout(), false), [])
	await _audit_screen(main, mode_name + "/bag", main._shot_bag, ["换下 2 件，腾 2 格", "豆豆没空位", "先放着"])
	await _audit_screen(main, mode_name + "/info", func() -> void:
		main.open_home()
		main.ui.show_info()
	, ["知道了"])
	await _audit_screen(main, mode_name + "/result", func() -> void: main._shot_result(true), ["再来一次", "回港口"])
	await _audit_screen(main, mode_name + "/fail", func() -> void: main._shot_result(false), ["再来一次", "回港口"])
	await _audit_screen(main, mode_name + "/pause", func() -> void:
		main.start_run(PuffData.default_loadout(), false)
		main.sim.paused = true
		main.ui.open_pause_overlay()
	, ["继续", "回港口"])
	await _audit_screen(main, mode_name + "/exit_confirm", func() -> void:
		main.start_run(PuffData.default_loadout(), false)
		main.sim.paused = true
		main.ui.open_pause_overlay()
		main.ui._show_overlay(main.ui.exit_confirm_panel, "exit_confirm", 0.66)
	, ["继续本局", "结束本局"])
	await _audit_screen(main, mode_name + "/collection", func() -> void:
		main.open_home()
		main.ui.show_collection()
	, ["关闭"])
	print("LAYOUT_MODE %s size=%dx%d ok=%s" % [mode_name, layout_size.x, layout_size.y, str(failures.size() == before)])


func _audit_screen(main: Node, screen_name: String, setup: Callable, required_buttons: Array) -> void:
	var before := failures.size()
	setup.call()
	await process_frame
	await process_frame
	await process_frame
	var viewport_rect: Rect2 = main.ui.root.get_global_rect()
	for panel in main.ui.overlay_panels:
		if not panel.is_visible_in_tree():
			continue
		var rect: Rect2 = panel.get_global_rect()
		checks += 1
		if rect.position.x < -1.0 or rect.position.y < -1.0 or rect.end.x > viewport_rect.end.x + 1.0 or rect.end.y > viewport_rect.end.y + 1.0:
			failures.append("%s 弹窗越界 rect=%s viewport=%s" % [screen_name, str(rect), str(viewport_rect)])
	for text in required_buttons:
		var button := _find_button(main.ui.root, str(text))
		checks += 1
		if button == null:
			failures.append("%s 缺少按钮 %s" % [screen_name, text])
			continue
		if not button.is_visible_in_tree():
			failures.append("%s 按钮不可见 %s" % [screen_name, text])
			continue
		var requires_fixed := false
		for marker in ["/prep", "/bag", "/info", "/result", "/fail", "/collection"]:
			if screen_name.contains(marker):
				requires_fixed = true
				break
		if requires_fixed and _inside_scroll(button):
			failures.append("%s 关键按钮仍在滚动区内 %s" % [screen_name, text])
			continue
		var rect: Rect2 = button.get_global_rect()
		if rect.position.x < -1.0 or rect.position.y < -1.0 or rect.end.x > viewport_rect.end.x + 1.0 or rect.end.y > viewport_rect.end.y + 1.0:
			failures.append("%s 关键按钮越界 %s rect=%s viewport=%s" % [screen_name, text, str(rect), str(viewport_rect)])
		if button.size.y + 1.0 < button.get_combined_minimum_size().y:
			failures.append("%s 按钮高度不足 %s size=%s min=%s" % [screen_name, text, str(button.size), str(button.get_combined_minimum_size())])
		var scroll_rect := _scroll_clip_rect(button)
		if scroll_rect != Rect2() and not scroll_rect.grow(1.0).encloses(rect):
			failures.append("%s 按钮被滚动区裁切 %s rect=%s clip=%s" % [screen_name, text, str(rect), str(scroll_rect)])
	_audit_visible_controls(main.ui.root, screen_name, viewport_rect)
	if screen_name.contains("/prep"):
		_audit_weapon_cards(main, screen_name)
		checks += 1
		var prep_scroll: ScrollContainer = main.ui.prep_component.library_scroll
		if prep_scroll.get_h_scroll_bar().max_value > prep_scroll.size.x + 1.0:
			failures.append("%s 准备页出现横向溢出（右侧当前配装会被裁） max=%.1f width=%.1f" % [screen_name, prep_scroll.get_h_scroll_bar().max_value, prep_scroll.size.x])
	if screen_name.contains("/run"):
		_audit_hud(main, screen_name)
	if screen_name.contains("/collection"):
		checks += 1
		if not _inside_scroll(main.ui.collection_grid):
			failures.append("%s 图鉴清单不可滚动" % screen_name)
	if screen_name.contains("/exit_confirm"):
		_audit_exit_size(main, screen_name)
	if screen_name.contains("/result") or screen_name.contains("/fail"):
		_audit_result_tokens(main, screen_name)
	if main.ui.overlay_host.visible:
		_audit_focus_trap(main, screen_name)
	print("LAYOUT_SCREEN %s ok=%s" % [screen_name, str(failures.size() == before)])


func _audit_weapon_cards(main: Node, screen_name: String) -> void:
	var clip: Rect2 = main.ui.prep_component.library_scroll.get_global_rect()
	var large := screen_name.begins_with("large")
	var details_screen := screen_name.contains("prep_details")
	var first_row_count := int(main.ui.prep_component.grid.columns) if main.ui.prep_component.grid != null else 4
	if details_screen:
		var overlay: Control = main.ui.prep_component.details_overlay
		var modal: Control = main.ui.prep_component.details_modal
		var details: Control = main.ui.prep_component.details_box
		checks += 1
		var first_row: Control = details.get_child(0) as Control if details != null and details.get_child_count() > 0 else null
		if overlay == null or not overlay.is_visible_in_tree() or modal == null or first_row == null or not modal.get_global_rect().grow(1.0).encloses(first_row.get_global_rect()):
			failures.append("%s 展开后的改装弹窗/首排不在可视区" % screen_name)
	var clipped_second_row := false
	for index in main.ui.prep_cards.size():
		var card: PuffWeaponCard = main.ui.prep_cards[index]
		if not card.is_visible_in_tree():
			continue
		var card_rect: Rect2 = card.get_global_rect()
		checks += 1
		if card_rect.size.y + 1.0 < card.content.get_combined_minimum_size().y + 8.0:
			failures.append("%s 武器卡内容高度不足 %s" % [screen_name, str(card.weapon.get("name", ""))])
		for child in card.content.get_children():
			if child is Control and child.is_visible_in_tree():
				checks += 1
				if not card_rect.grow(1.0).encloses(child.get_global_rect()):
					failures.append("%s 武器卡内容被裁切 %s %s" % [screen_name, str(card.weapon.get("name", "")), child.name])
		checks += 1
		if not large or index < first_row_count:
			if not clip.grow(1.0).encloses(card_rect):
				failures.append("%s 首排武器卡未完整落在可视区 %s" % [screen_name, str(card.weapon.get("name", ""))])
		elif not clip.grow(1.0).encloses(card_rect):
			clipped_second_row = true
	if large and clipped_second_row:
		checks += 1
		if not main.ui.prep_component.scroll_hint.is_visible_in_tree():
			failures.append("%s 大字模式第二排可滚动但缺少有效提示" % screen_name)
		checks += 1
		if not main.ui.prep_component.library_scroll.get_global_rect().grow(1.0).encloses(main.ui.prep_component.scroll_hint.get_global_rect()):
			failures.append("%s 滚动提示越出武器库可视区" % screen_name)


func _audit_hud(main: Node, screen_name: String) -> void:
	var hud: PuffRunHud = main.ui.run_hud
	var rects := hud.action_rects()
	checks += 1
	if rects.size() != 4 or hud.action_buttons.size() != 4:
		failures.append("%s HUD 真实操作按钮数量不是 4" % screen_name)
	for i in rects.size():
		var button: Button = hud.action_buttons[["fire", "jump", "switch", "tool"][i]]
		checks += 1
		if button.custom_minimum_size.x < 68.0 or button.custom_minimum_size.y < 68.0:
			failures.append("%s HUD 按钮触控下限不足 %s" % [screen_name, button.accessibility_name])
		checks += 1
		if button.focus_mode == Control.FOCUS_NONE or button.accessibility_name.is_empty():
			failures.append("%s HUD 按钮缺少焦点或无障碍名 %s" % [screen_name, button.name])
		for j in range(i + 1, rects.size()):
			checks += 1
			if rects[i].intersects(rects[j]):
				failures.append("%s HUD 按钮热区重叠 %d/%d" % [screen_name, i, j])
			var gap := maxf(maxf(rects[i].position.x - rects[j].end.x, rects[j].position.x - rects[i].end.x), maxf(rects[i].position.y - rects[j].end.y, rects[j].position.y - rects[i].end.y))
			if gap < 23.5:
				failures.append("%s HUD 按钮间距不足 24 px gap=%.1f" % [screen_name, gap])
	checks += 1
	if hud._timer_rect().intersects(hud._inventory_rect()) or hud._inventory_rect().position.y - hud._timer_rect().end.y < 8.0:
		failures.append("%s HUD 顶部面板重叠或间距不足 8 px" % screen_name)
	var weapon_bar := hud._weapon_panel_rect()
	checks += 1
	for rect in rects:
		if rect.intersects(weapon_bar):
			failures.append("%s 武器条与操作按钮重叠" % screen_name)
	checks += 1
	if weapon_bar.end.y > hud.size.y - float(hud._safe.get("bottom", 0.0)) + 1.0:
		failures.append("%s 武器条越出安全区" % screen_name)
	checks += 1
	if hud._ammo_bar_rect().intersects(hud._status_rect()):
		failures.append("%s HUD 状态字与弹药条重叠" % screen_name)
	for rect in rects:
		checks += 1
		if hud._weapon_panel_rect().intersects(rect):
			failures.append("%s HUD 武器面板与操作按钮重叠" % screen_name)


func _audit_exit_size(main: Node, screen_name: String) -> void:
	checks += 1
	if not main.ui.exit_confirm_panel.size.is_equal_approx(main.ui.exit_confirm_panel.custom_minimum_size):
		failures.append("%s 结束确认弹窗实际尺寸与声明不一致 actual=%s declared=%s" % [screen_name, str(main.ui.exit_confirm_panel.size), str(main.ui.exit_confirm_panel.custom_minimum_size)])
	checks += 1
	if main.ui.exit_component.loss_label == null or not main.ui.exit_component.loss_label.text.contains("结束会丢掉"):
		failures.append("%s 结束确认缺少量化损失" % screen_name)


func _audit_result_tokens(main: Node, screen_name: String) -> void:
	checks += 1
	if PuffTheme.font_size("body_md") - PuffTheme.font_size("caption") < 4:
		failures.append("%s 结果清单标题/副行字号差不足 4 px" % screen_name)
	for node in [main.ui.result_component.note_label, main.ui.result_component.new_label, main.ui.result_component.stats_label]:
		checks += 1
		if node.is_visible_in_tree() and not _inside_scroll(node):
			failures.append("%s 结果说明/NEW/图鉴未进入滚动区" % screen_name)


func _audit_focus_trap(main: Node, screen_name: String) -> void:
	for node in main.ui.root.find_children("*", "Button", true, false):
		var button := node as Button
		if button == null or main.ui.overlay_host.is_ancestor_of(button):
			continue
		checks += 1
		if button.focus_mode != Control.FOCUS_NONE:
			failures.append("%s 弹窗背景按钮仍可聚焦 %s" % [screen_name, button.accessibility_name])


func _audit_visible_controls(node: Node, screen_name: String, viewport_rect: Rect2) -> void:
	for child in node.get_children():
		if child is Control and child.is_visible_in_tree() and not _inside_scroll(child):
			var control := child as Control
			var rect: Rect2 = control.get_global_rect()
			if rect.size.x > 0.0 and rect.size.y > 0.0:
				checks += 1
				if rect.position.x < -2.0 or rect.position.y < -2.0 or rect.end.x > viewport_rect.end.x + 2.0 or rect.end.y > viewport_rect.end.y + 2.0:
					failures.append("%s 控件越界 %s rect=%s" % [screen_name, child.name, str(rect)])
		_audit_visible_controls(child, screen_name, viewport_rect)


func _find_button(node: Node, text: String) -> Button:
	for child in node.get_children():
		if child is Button and (child as Button).text == text and child.is_visible_in_tree():
			return child as Button
		var found := _find_button(child, text)
		if found != null:
			return found
	return null


func _scroll_clip_rect(node: Node) -> Rect2:
	var parent := node.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			return (parent as ScrollContainer).get_global_rect()
		parent = parent.get_parent()
	return Rect2()


func _inside_scroll(node: Node) -> bool:
	return _scroll_clip_rect(node) != Rect2()
