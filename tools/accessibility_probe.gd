extends SceneTree

# 真实控件树断言：名称、HUD 四个操作、弹窗语义与模态焦点契约。
# headless 下 AccessibilityServer 无驱动，仅验证接线；--require-native（有窗口时）
# 才强制真实 ROLE_DIALOG 元素，供 build.ps1 的原生无障碍门禁使用。
var failures: Array[String] = []
var checks := 0
var main: Node
var native_supported := false
var require_native := false


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if str(arg) == "--require-native":
			require_native = true
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)


func _run() -> void:
	native_supported = AccessibilityServer.is_supported()
	print("A11Y_NATIVE supported=%s required=%s" % [native_supported, require_native])
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	_audit_buttons(main.ui.root, "boot")
	main.open_home()
	await process_frame
	_audit_buttons(main.ui.root, "home")
	main.open_prep()
	await process_frame
	_audit_buttons(main.ui.root, "prep")
	main.start_run(PuffData.default_loadout(), false)
	await process_frame
	_audit_hud()
	_audit_buttons(main.ui.root, "run")
	main.sim.paused = true
	main.ui.open_pause_overlay()
	await process_frame
	_audit_dialog(main.ui.pause_panel, "pause")
	main.ui._show_overlay(main.ui.exit_confirm_panel, "exit_confirm", 0.66)
	await process_frame
	_audit_dialog(main.ui.exit_confirm_panel, "exit_confirm")
	main._shot_bag()
	await process_frame
	_audit_dialog(main.ui.bag_panel, "bag")
	main.open_home()
	main.ui.show_info()
	await process_frame
	_audit_dialog(main.ui.info_panel, "info")
	main.ui.show_collection()
	await process_frame
	_audit_dialog(main.ui.collection_panel, "collection")
	main._shot_result(true)
	await process_frame
	_audit_dialog(main.ui.result_panel, "result")
	_audit_buttons(main.ui.root, "all-screens")
	main._stop_simulation()
	main.audio.stop_music()
	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("A11Y_OK count=%d" % checks)
		quit(0)
	else:
		for failure in failures:
			push_error("A11Y_FAIL " + failure)
		print("A11Y_FAIL count=%d failures=%d" % [checks, failures.size()])
		quit(1)


func _audit_buttons(node: Node, screen: String) -> void:
	for child in node.get_children():
		if child is Button:
			var button := child as Button
			_check(not button.accessibility_name.strip_edges().is_empty(), "%s Button %s 缺少无障碍名" % [screen, button.name])
			if button.is_visible_in_tree():
				_check(button.focus_mode != Control.FOCUS_NONE, "%s Button %s 不可聚焦" % [screen, button.name])
		_audit_buttons(child, screen)


func _audit_hud() -> void:
	var expected := {"开火": false, "冲刺": false, "换枪": false, "工具": false}
	for child in main.ui.run_hud.get_children():
		if child is Button:
			var button := child as Button
			_check(button.is_visible_in_tree(), "HUD Button %s 不可见" % button.name)
			for action in expected:
				if button.accessibility_name.contains(action):
					expected[action] = true
	for action in expected:
		_check(bool(expected[action]), "HUD 缺少真实 role=BUTTON 操作: " + action)


func _audit_dialog(panel: Control, dialog_name: String) -> void:
	_check(panel.is_visible_in_tree(), "%s 弹窗不可见" % dialog_name)
	_check(not panel.accessibility_name.strip_edges().is_empty(), "%s 弹窗缺少无障碍名" % dialog_name)
	if native_supported or require_native:
		# 必须创建真实 AccessibilityServer 子元素，不能用自写 meta 代替 ROLE_DIALOG。
		var element_id := panel.get_meta("accessibility_element_id", RID()) as RID
		_check(element_id.is_valid() and AccessibilityServer.has_element(element_id), "%s 缺少真实 ROLE_DIALOG 无障碍元素" % dialog_name)
	else:
		_check(int(panel.get_meta("accessibility_role", -1)) == AccessibilityServer.ROLE_DIALOG, "%s 未声明 ROLE_DIALOG 角色" % dialog_name)
	_check(bool(panel.get_meta("accessibility_modal", false)), "%s 弹窗缺少模态标记" % dialog_name)
	var controls: Variant = panel.get("accessibility_controls_nodes")
	_check(not controls.is_empty(), "%s 弹窗未声明 accessibility_controls_nodes" % dialog_name)
	_audit_buttons(panel, dialog_name)
