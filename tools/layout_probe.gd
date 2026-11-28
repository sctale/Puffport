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
	await _audit_settings(main, mode_name)
	await _audit_screen(main, mode_name + "/prep", main.open_prep, ["试射", "出发 →"])
	await _audit_screen(main, mode_name + "/prep_details", func() -> void:
		main.open_prep()
		main.ui.prep_details_button.pressed.emit()
	, ["试射", "出发 →"])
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
	, ["继续本局", "结束"])
	await _audit_screen(main, mode_name + "/collection", func() -> void:
		main.open_home()
		main.ui.show_collection()
	, ["关闭"])
	await _audit_hud(main, mode_name + "/run_hud", false)
	await _audit_hud(main, mode_name + "/range_hud", true)
	print("LAYOUT_MODE %s size=%dx%d ok=%s" % [mode_name, layout_size.x, layout_size.y, str(failures.size() == before)])


func _audit_settings(main: Node, mode_name: String) -> void:
	var screen_name := mode_name + "/settings"
	var before := failures.size()
	await _audit_screen(main, screen_name, func() -> void:
		main.open_home()
		main.ui.show_settings()
	, ["完成"])
	checks += 1
	if main.ui.home_settings_button.focus_mode != Control.FOCUS_NONE:
		failures.append("%s 弹窗打开时背景按钮仍可聚焦" % screen_name)
	main.ui._close_top_overlay()
	await process_frame
	checks += 1
	if main.ui.home_settings_button.focus_mode == Control.FOCUS_NONE:
		failures.append("%s 弹窗关闭后背景焦点未恢复" % screen_name)
	print("LAYOUT_SCREEN %s ok=%s" % [screen_name, str(failures.size() == before)])


func _audit_hud(main: Node, screen_name: String, range_mode: bool) -> void:
	var before := failures.size()
	main.start_run(PuffData.default_loadout(), range_mode)
	await process_frame
	await process_frame
	await process_frame
	var hud: PuffRunHud = main.ui.run_hud
	var expected := ["fire", "jump", "switch", "tool", "back" if range_mode else "pause"]
	for key in expected:
		checks += 1
		if not hud.action_buttons.has(key):
			failures.append("%s 缺少 HUD 操作 %s" % [screen_name, key])
			continue
		var button := hud.action_buttons[key] as Button
		if not button.is_visible_in_tree() or button.focus_mode == Control.FOCUS_NONE or button.accessibility_name.is_empty():
			failures.append("%s HUD 操作不可聚焦/无名称 %s" % [screen_name, key])
		if button.custom_minimum_size.x < PuffDesignTokens.touch_min() or button.custom_minimum_size.y < PuffDesignTokens.touch_min():
			failures.append("%s HUD 操作热区不足 %s" % [screen_name, key])
		var rect := button.get_global_rect()
		var viewport_rect := hud.get_global_rect()
		if rect.position.x < -1.0 or rect.position.y < -1.0 or rect.end.x > viewport_rect.end.x + 1.0 or rect.end.y > viewport_rect.end.y + 1.0:
			failures.append("%s HUD 操作越界 %s rect=%s" % [screen_name, key, str(rect)])
	var original_safe: Dictionary = hud._safe.duplicate()
	hud._safe = {"left": 40.0, "top": 20.0, "right": 40.0, "bottom": 20.0}
	hud._update_layout()
	await process_frame
	var safe_rect := Rect2(40.0, 20.0, hud.size.x - 80.0, hud.size.y - 40.0)
	for key in expected:
		var button := hud.action_buttons[key] as Button
		checks += 1
		if not safe_rect.encloses(button.get_global_rect()):
			failures.append("%s 安全区遮挡 HUD 操作 %s rect=%s safe=%s" % [screen_name, key, str(button.get_global_rect()), str(safe_rect)])
	hud._safe = original_safe
	hud._on_resized()
	_audit_visible_controls(hud, screen_name, hud.get_global_rect())
	print("LAYOUT_SCREEN %s ok=%s" % [screen_name, str(failures.size() == before)])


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
	print("LAYOUT_SCREEN %s ok=%s" % [screen_name, str(failures.size() == before)])


func _audit_visible_controls(node: Node, screen_name: String, viewport_rect: Rect2) -> void:
	for child in node.get_children():
		if child is Control and child.is_visible_in_tree() and not _inside_scroll(child):
			var control := child as Control
			var rect: Rect2 = control.get_global_rect()
			if rect.size.x > 0.0 and rect.size.y > 0.0:
				checks += 1
				if rect.position.x < -2.0 or rect.position.y < -2.0 or rect.end.x > viewport_rect.end.x + 2.0 or rect.end.y > viewport_rect.end.y + 2.0:
					failures.append("%s 控件越界 %s rect=%s" % [screen_name, child.name, str(rect)])
				if child is Label or child is Button:
					var minimum := control.get_combined_minimum_size()
					if control.size.x + 2.0 < minimum.x or control.size.y + 2.0 < minimum.y:
						failures.append("%s 文本/按钮被裁切 %s size=%s min=%s" % [screen_name, child.name, str(control.size), str(minimum)])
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
