extends SceneTree

# 无头 UI/状态机回归：首页 → 准备 → 关卡 → 满包 → 成功/失败 → 范围 → 返回。
# 验收 token：FLOW_OK steps=N


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var checks := 0
	var failures := 0
	root.size = Vector2i(1280, 720)
	var scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	# QA fixture 默认开启辅助功能；流程断言从确定的标准状态开始，避免依赖存档历史。
	scene.ui.set_sound_enabled(true)
	if PuffAccessibility.reduced_motion:
		scene.ui._on_motion_pressed()
	if PuffAccessibility.large_text:
		scene.ui._on_text_pressed()

	checks += 1
	if scene.state != "home" or not scene.ui.home_screen.visible:
		failures += 1
		push_error("FLOW first screen is not home")
	checks += 1
	if scene.ui.home_primary_button.focus_mode == Control.FOCUS_NONE or scene.ui.home_primary_button.accessibility_name.is_empty():
		failures += 1
		push_error("FLOW primary action is not keyboard/readscreen accessible")
	var accessible_buttons := true
	for node in scene.ui.root.find_children("*", "Button", true, false):
		var button := node as Button
		if button.focus_mode == Control.FOCUS_NONE or button.accessibility_name.is_empty() or button.custom_minimum_size.y < PuffDesignTokens.touch_min():
			accessible_buttons = false
	checks += 1
	if not accessible_buttons:
		failures += 1
		push_error("FLOW button accessibility or touch target contract failed")
	scene.ui.home_motion_button.pressed.emit()
	checks += 1
	if not PuffAccessibility.reduced_motion or not bool(scene.save.data.get("reduced_motion", false)):
		failures += 1
		push_error("FLOW reduced motion setting did not persist")
	checks += 1
	if scene.ui.home_motion_button.text != "减少动画：开 ●" or scene.ui.home_motion_button.get_theme_stylebox("normal").bg_color != PuffDesignTokens.color("surface_mint"):
		failures += 1
		push_error("FLOW reduced-motion switch text/style does not match true bool")
	checks += 1
	if scene.ui.home_sound_button.text != "声音：开 ●" or scene.ui.home_text_button.text != "大字模式：关 ○":
		failures += 1
		push_error("FLOW setting switch grammar is inconsistent")
	scene.ui.home_motion_button.pressed.emit()
	scene.ui.home_text_button.pressed.emit()
	checks += 1
	if not PuffAccessibility.large_text or not bool(scene.save.data.get("large_text", false)):
		failures += 1
		push_error("FLOW large text setting did not persist")
	scene.ui.home_text_button.pressed.emit()
	PuffAccessibility.reduced_motion = true
	var pulse_before: float = scene.ui.run_hud._pulse
	scene.ui.run_hud._process(0.5)
	checks += 1
	if scene.ui.run_hud._pulse != pulse_before:
		failures += 1
		push_error("FLOW reduced motion still advances HUD pulse")
	PuffAccessibility.reduced_motion = false
	var readable_label := PuffTheme.make_label("测试", "caption")
	var readable_button := PuffTheme.make_button("测试", PuffTheme.TEAL, false, "button_md", 40)
	checks += 1
	if readable_label.get_theme_font_size("font_size") < 18 or readable_button.get_theme_font_size("font_size") < 20 or readable_button.custom_minimum_size.y < 56.0:
		failures += 1
		push_error("FLOW child-readable UI minimum sizes not enforced")
	readable_label.free()
	readable_button.free()

	scene.open_prep()
	await process_frame
	checks += 1
	if scene.state != "prep" or not scene.ui.prep_screen.visible:
		failures += 1
		push_error("FLOW cannot open prep")
	checks += 1
	if scene.ui.prep_cards.size() != 8:
		failures += 1
		push_error("FLOW weapon cards != 8")
	checks += 1
	if scene.ui.prep_module_buttons.size() != 6 or scene.ui.prep_tool_buttons.size() != 3:
		failures += 1
		push_error("FLOW module/tool chips count mismatch")
	checks += 1
	if scene.ui.prep_component.details_overlay.visible:
		failures += 1
		push_error("FLOW prep details should start collapsed")
	scene.ui.prep_details_button.pressed.emit()
	checks += 1
	if not scene.ui.prep_component.details_overlay.visible or not scene.ui.prep_details_box.visible:
		failures += 1
		push_error("FLOW prep details toggle did not open")
	var module_entry: Dictionary = scene.ui.prep_module_buttons[0]
	var module_button: Button = module_entry["button"]
	var module_data: Dictionary = module_entry["module"]
	module_button.pressed.emit()
	checks += 1
	if str(scene.ui.current_loadout["weapons"][0][str(module_data.get("slot", "part"))]) != str(module_data.get("id", "")):
		failures += 1
		push_error("FLOW module selection did not update public loadout")
	var tool_entry: Dictionary = scene.ui.prep_tool_buttons[0]
	var tool_button: Button = tool_entry["button"]
	var tool_data: Dictionary = tool_entry["tool"]
	tool_button.pressed.emit()
	checks += 1
	if str(scene.ui.current_loadout.get("tool", "")) != str(tool_data.get("id", "")):
		failures += 1
		push_error("FLOW tool selection did not update public loadout")
	scene.ui.prep_details_button.pressed.emit()
	scene.ui.prep_cards[0].pressed.emit()
	checks += 1
	if str(scene.ui.current_loadout["weapons"][0]["id"]) != "pistol" or scene.ui.prep_cards[0].selected_slot != "主":
		failures += 1
		push_error("FLOW primary weapon card selection failed")
	scene.ui.prep_slot_tabs[1].pressed.emit()
	scene.ui.prep_cards[1].pressed.emit()
	checks += 1
	if str(scene.ui.current_loadout["weapons"][1]["id"]) != "smg" or scene.ui.prep_cards[1].selected_slot != "副":
		failures += 1
		push_error("FLOW secondary weapon card selection failed")
	scene.ui.prep_slot_tabs[0].pressed.emit()
	scene.ui.prep_cards[1].pressed.emit()
	checks += 1
	if str(scene.ui.current_loadout["weapons"][0]["id"]) != "smg" or str(scene.ui.current_loadout["weapons"][1]["id"]) != "pistol":
		failures += 1
		push_error("FLOW selecting equipped secondary weapon did not swap slots")
	checks += 1
	if str(scene.ui.current_loadout["weapons"][0]["id"]) == str(scene.ui.current_loadout["weapons"][1]["id"]):
		failures += 1
		push_error("FLOW primary and secondary duplicated")

	scene.start_run(PuffData.default_loadout(), false)
	await process_frame
	checks += 1
	if scene.state != "run" or scene.sim == null or not scene.ui.run_hud.visible:
		failures += 1
		push_error("FLOW cannot enter run")
	checks += 1
	if not scene.ui.run_hud.enabled or scene.ui.run_hud.range_mode:
		failures += 1
		push_error("FLOW run HUD input state wrong")
	checks += 1
	var loot_height_ok: bool = not scene.world.loot_nodes.is_empty()
	for data in scene.world.loot_nodes.values():
		var root: Node3D = data["root"]
		if root.position.y < -0.1 or root.position.y > 0.2:
			loot_height_ok = false
	if not loot_height_ok:
		failures += 1
		push_error("FLOW loot nodes are not grounded near the play plane")
	var hud: PuffRunHud = scene.ui.run_hud
	hud._update_accessibility_status()
	checks += 1
	if hud.accessibility_name.is_empty() or hud.accessibility_live != AccessibilityServer.LIVE_POLITE:
		failures += 1
		push_error("FLOW HUD accessibility status is not exposed")
	checks += 1
	if hud.action_buttons.size() != 4:
		failures += 1
		push_error("FLOW HUD does not expose four real action buttons")
	for key in hud.action_buttons:
		var button: Button = hud.action_buttons[key]
		if not (button is Button) or button.custom_minimum_size.x < 68.0 or button.custom_minimum_size.y < 68.0 or button.focus_mode == Control.FOCUS_NONE or button.accessibility_name.is_empty():
			failures += 1
			push_error("FLOW HUD action button contract failed: %s" % key)
	scene.sim.gate_inside = true
	scene.sim.gate_hold = 1.0
	hud._process(0.016)
	scene.sim.gate_hold = 0.0
	scene.sim.gate_inside = false
	hud._process(0.016)
	checks += 1
	if hud.toast_text != "被撞开了，重新站好":
		failures += 1
		push_error("FLOW gate interruption HUD feedback missing")
	scene.sim.paused = true
	scene.ui.open_pause_overlay()
	checks += 1
	if scene.ui.pause_sound_button.text != "声音：开 ●" or scene.ui.pause_motion_button.text != "减少动画：关 ○" or scene.ui.pause_text_button.text != "大字模式：关 ○":
		failures += 1
		push_error("FLOW pause switch labels do not match real booleans")
	checks += 1
	if not scene.ui.handle_system_back() or scene.ui.overlay_host.visible or scene.sim.paused:
		failures += 1
		push_error("FLOW back from pause did not resume safely")
	scene.sim.paused = true
	scene.ui.open_pause_overlay()
	scene.ui._home_from_pause()
	checks += 1
	if not scene.ui.handle_system_back() or not scene.ui.pause_panel.visible or scene.state != "run":
		failures += 1
		push_error("FLOW back from exit confirmation lost the run")
	scene.ui.handle_system_back()
	# 主循环必须先推进模拟再插值渲染；角色与相机必须落在同一个位置。
	hud.move_vector = Vector2.RIGHT
	scene._process(1.0 / 15.0)
	var render_pos: Vector2 = scene.sim.render_position(scene.sim.player)
	checks += 1
	if scene.sim.interp_alpha < 0.0 or scene.sim.interp_alpha > 1.0:
		failures += 1
		push_error("FLOW interpolation alpha out of range")
	checks += 1
	if absf(scene.world.player_rig.global_position.x - render_pos.x) > 0.001:
		failures += 1
		push_error("FLOW player rig is not using interpolated position")
	checks += 1
	if absf(scene.world.cam_target_x - render_pos.x) > 0.001 or absf(scene.world.cam_target_y - render_pos.y) > 0.001:
		failures += 1
		push_error("FLOW camera and player interpolation positions differ")
	hud.move_vector = Vector2.ZERO
	scene.sim.set_move_vec(Vector2.ZERO)
	scene.sim.paused = true
	scene._process(0.0)
	checks += 1
	if scene.sim.interp_alpha != 1.0:
		failures += 1
		push_error("FLOW pause did not settle on latest simulation position")
	scene.sim.paused = false
	# 键盘也必须遵守“屏幕上 = 地图 y-”，不能只在触屏上正确。
	var keyboard_up: Vector2 = hud._keyboard_vector(true, false, false, false)
	var keyboard_down: Vector2 = hud._keyboard_vector(false, true, false, false)
	var keyboard_diag: Vector2 = hud._keyboard_vector(true, false, true, false)
	checks += 1
	if keyboard_up.y >= -0.9 or keyboard_down.y <= 0.9:
		failures += 1
		push_error("FLOW keyboard vertical direction inverted")
	checks += 1
	if absf(keyboard_diag.length() - 1.0) > 0.01:
		failures += 1
		push_error("FLOW keyboard diagonal is not normalized")
	await _screen_touch(hud.action_buttons["fire"], true, 101)
	await process_frame
	checks += 1
	if not scene.sim.fire_held:
		failures += 1
		push_error("FLOW real ScreenTouch fire did not reach sim")
	await _screen_touch(hud.action_buttons["fire"], false, 101)
	await process_frame
	checks += 1
	if scene.sim.fire_held:
		failures += 1
		push_error("FLOW real ScreenTouch fire release did not reach sim")
	var switch_count := [0]
	var tool_count := [0]
	var switch_down := [0]
	var switch_up := [0]
	var tool_down := [0]
	var tool_up := [0]
	hud.switch_pressed.connect(func() -> void: switch_count[0] += 1)
	hud.tool_pressed.connect(func() -> void: tool_count[0] += 1)
	hud.action_buttons["switch"].button_down.connect(func() -> void: switch_down[0] += 1)
	hud.action_buttons["switch"].button_up.connect(func() -> void: switch_up[0] += 1)
	hud.action_buttons["tool"].button_down.connect(func() -> void: tool_down[0] += 1)
	hud.action_buttons["tool"].button_up.connect(func() -> void: tool_up[0] += 1)
	await _screen_touch(hud.action_buttons["switch"], true, 1)
	await _screen_touch(hud.action_buttons["switch"], false, 1)
	await _screen_touch(hud.action_buttons["tool"], true, 2)
	await _screen_touch(hud.action_buttons["tool"], false, 2)
	await process_frame
	checks += 1
	if switch_count[0] != 1 or tool_count[0] != 1:
		failures += 1
		push_error("FLOW real ScreenTouch switch/tool activation failed switch=%d tool=%d down=%d/%d up=%d/%d enabled=%s paused=%s bag=%s switch_disabled=%s tool_disabled=%s switch_rect=%s tool_rect=%s" % [switch_count[0], tool_count[0], switch_down[0], tool_down[0], switch_up[0], tool_up[0], str(hud.enabled), str(hud.paused), str(hud.bag_open), str(hud.action_buttons["switch"].disabled), str(hud.action_buttons["tool"].disabled), str(hud.action_buttons["switch"].get_global_rect()), str(hud.action_buttons["tool"].get_global_rect())])
		for point in [hud.action_buttons["switch"].get_global_rect().get_center(), hud.action_buttons["tool"].get_global_rect().get_center(), hud.action_buttons["jump"].get_global_rect().get_center(), hud.action_buttons["fire"].get_global_rect().get_center()]:
			var hits: Array[String] = []
			_collect_controls_at(scene.ui.root, point, hits)
			push_error("FLOW touch point %s controls=%s" % [str(point), str(hits)])
	checks += 1
	if hud.nearest_action_center(hud.action_buttons["switch"].get_global_rect().get_center()) != "switch":
		failures += 1
		push_error("FLOW nearest action center compatibility failed")
	# 弹道特效必须沿 2.5D 地面方向旋转，而不是只会在 X 轴横着画。
	var tracer_z: MeshInstance3D = scene.world.spawn_tracer(Vector2(30.0, 14.0), Vector2(30.0, 20.0), "#FFF3D6", 0.03)
	await process_frame
	checks += 1
	if tracer_z == null or absf(tracer_z.global_basis.z.normalized().z) < 0.9:
		failures += 1
		push_error("FLOW tracer not oriented along vertical map axis")
	var tracer_x: MeshInstance3D = scene.world.spawn_tracer(Vector2(30.0, 14.0), Vector2(36.0, 14.0), "#FFF3D6", 0.03)
	checks += 1
	if tracer_x == null or absf(tracer_x.global_basis.z.normalized().x) < 0.9:
		failures += 1
		push_error("FLOW tracer not oriented along horizontal map axis")
	# 拿到核心后必须点亮返航路线，且路线不是空的。
	scene.sim.inventory.add_item(PuffData.items()["core"], "flow_path_core")
	scene.world.update_view(0.0)
	checks += 1
	if scene.world.return_path_root == null or not scene.world.return_path_root.visible or scene.world.return_path_root.get_child_count() < 10:
		failures += 1
		push_error("FLOW return path missing after core pickup")
	scene.sim.inventory.clear()
	scene.world.update_view(0.0)
	hud._handle_touch_down(Vector2(220, 520), 102)
	hud._handle_drag(Vector2(280, 520), 102)
	await process_frame
	checks += 1
	if scene.sim.input_move < 0.2:
		failures += 1
		push_error("FLOW joystick did not reach sim")
	hud._handle_touch_up(102)
	# 浮动摇杆：触点即底座；向上拖 = 屏幕上方（地图 y 减小）
	var expected_base := Vector2(220, 520)
	hud._handle_touch_down(expected_base, 104)
	await process_frame
	checks += 1
	if hud.joy_center.distance_to(expected_base) > 1.0:
		failures += 1
		push_error("FLOW joystick base did not follow touch")
	checks += 1
	if hud.stick_vector.length() > 0.001:
		failures += 1
		push_error("FLOW joystick moved on touch-down without drag")
	hud._handle_drag(Vector2(220, 460), 104)
	await process_frame
	checks += 1
	if scene.sim.input_move_y >= -0.2:
		failures += 1
		push_error("FLOW vertical joystick direction inverted")
	hud._handle_touch_up(104)
	await _screen_touch(hud.action_buttons["jump"], true, 103)
	await _screen_touch(hud.action_buttons["jump"], false, 103)
	await process_frame
	checks += 1
	if float(scene.sim.player["dash_time"]) <= 0.0:
		failures += 1
		push_error("FLOW real ScreenTouch dash did not reach sim")
	scene.sim.paused = true
	scene.ui.run_hud.set_enabled(false)

	# 满包面板
	for item_id in ["star_seed", "gear_flower", "glass_shard", "spring_ball", "bubble_gum", "magnet_fish"]:
		scene.sim.inventory.add_item(PuffData.items()[item_id], "flow_" + item_id)
	scene.sim.partner_inventory.add_item(PuffData.items()["bubble_gum"], "flow_partner")
	var template: Dictionary = PuffData.items()["fan"]
	scene.sim.pending_pickup = {"entry": {"id": "flow_fan", "x": 20.0, "y": 0.5}, "template": template, "source": "flow_fan"}
	scene.sim.awaiting_choice = true
	scene.ui.show_bag_prompt(scene.sim)
	await process_frame
	checks += 1
	if not scene.ui.bag_panel.visible or not scene.ui.overlay_host.visible:
		failures += 1
		push_error("FLOW bag overlay missing")
	checks += 1
	if scene.ui.run_hud.enabled:
		failures += 1
		push_error("FLOW HUD still accepts input behind bag")
	scene._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	checks += 1
	if not scene.bag_open or scene.sim.paused or not scene.ui.bag_panel.visible:
		failures += 1
		push_error("FLOW back request lost the active bag choice")
	# 满包面板只冻结操作，不冻结世界时钟与追逐倒计时。
	scene.bag_open = true
	scene.sim.paused = false
	scene.sim.pursuit_active = true
	scene.sim.pursuit_time = 10.0
	for i in 300:
		scene._process(1.0 / 60.0)
	checks += 1
	if scene.sim.pursuit_time > 5.2 or scene.sim.pursuit_time < 4.7:
		failures += 1
		push_error("FLOW bag choice froze pursuit timer: %.3f" % scene.sim.pursuit_time)
	scene.sim.pursuit_active = false
	scene.ui.hide_overlay_only()
	scene.sim.awaiting_choice = false
	scene.sim.pending_pickup = {}

	# 成功结算走真实 finish 路径
	var success_result := {
		"success": true, "reason": "return", "score": 200, "items": [
			PuffData.items()["core"].duplicate(true), PuffData.items()["star_seed"].duplicate(true)
		], "kept": [], "kills": 9, "shots": 100, "hits": 40, "time_left": 31.0,
		"has_core": true, "bonus": 10
	}
	scene.sim.result = success_result
	scene.sim.state = "success"
	scene._finish_run()
	await process_frame
	checks += 1
	if scene.state != "result" or not scene.ui.result_panel.visible:
		failures += 1
		push_error("FLOW success result missing")
	checks += 1
	if scene.ui.run_hud.visible:
		failures += 1
		push_error("FLOW HUD not hidden behind result")

	# 失败路径
	scene.start_run(PuffData.default_loadout(), false)
	checks += 1
	if scene.sim.interp_alpha != 0.0 or not Vector2(float(scene.sim.player["prev_x"]), float(scene.sim.player["prev_y"])).is_equal_approx(Vector2(float(scene.sim.player["x"]), float(scene.sim.player["y"]))):
		failures += 1
		push_error("FLOW restarted run has stale interpolation state")
	await process_frame
	if not check_touch_targets(scene):
		failures += 1
	var fail_result := {
		"success": false, "reason": "time", "score": 18, "items": [],
		"kept": [PuffData.items()["star_seed"].duplicate(true)], "kills": 2,
		"shots": 30, "hits": 9, "time_left": 0.0, "has_core": false, "bonus": 0
	}
	scene.sim.result = fail_result
	scene.sim.state = "failed"
	scene._finish_run()
	await process_frame
	checks += 1
	if scene.state != "result" or not scene.ui.result_panel.visible:
		failures += 1
		push_error("FLOW failure result missing")

	# 范围练习
	scene.open_prep()
	await process_frame
	scene.start_run(PuffData.default_loadout(), true)
	await process_frame
	checks += 1
	if scene.state != "range" or scene.sim == null or not scene.sim.is_range:
		failures += 1
		push_error("FLOW range mode not entered")
	checks += 1
	if not scene.ui.run_hud.range_mode:
		failures += 1
		push_error("FLOW range HUD flag missing")
	scene.leave_range()
	await process_frame
	checks += 1
	if scene.state != "prep" or not scene.ui.prep_screen.visible:
		failures += 1
		push_error("FLOW range did not return to prep")

	scene.open_home()
	await process_frame
	checks += 1
	if scene.state != "home" or not scene.ui.home_screen.visible:
		failures += 1
		push_error("FLOW did not return home")

	checks += 1
	if scene.ui.design_root.size != Vector2(1280, 720):
		failures += 1
		push_error("FLOW design root size changed")

	# 图鉴入口与面板
	checks += 1
	if scene.ui.home_collection_button == null or not scene.ui.home_collection_button.text.begins_with("图鉴"):
		failures += 1
		push_error("FLOW collection button missing")
	scene.ui.show_collection()
	await process_frame
	checks += 1
	if not scene.ui.collection_panel.visible or scene.ui.collection_grid.get_child_count() != PuffData.items().size():
		failures += 1
		push_error("FLOW collection panel/grid missing")
	scene.ui.hide_overlay_only()

	scene.audio.stop_music()
	await create_timer(0.15).timeout
	scene.queue_free()
	await process_frame
	await process_frame
	if failures == 0:
		print("FLOW_OK steps=%d checks=%d" % [checks, checks])
		quit(0)
	else:
		print("FLOW_FAIL steps=%d failures=%d" % [checks, failures])
		quit(1)


func _collect_controls_at(node: Node, point: Vector2, hits: Array[String]) -> void:
	if node is Control:
		var control := node as Control
		if control.is_visible_in_tree() and control.get_global_rect().has_point(point):
			hits.append("%s(%s filter=%d)" % [str(control.name), control.get_class(), control.mouse_filter])
	for child in node.get_children():
		_collect_controls_at(child, point, hits)


func _screen_touch(button: Button, pressed: bool, finger: int) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = button.get_global_rect().get_center()
	event.pressed = pressed
	Input.parse_input_event(event)
	await process_frame


func check_touch_targets(scene: Node) -> bool:
	var rects: Array[Rect2] = scene.ui.run_hud.action_rects()
	var ok := rects.size() == 4
	for i in rects.size():
		if rects[i].size.x < 68.0 or rects[i].size.y < 68.0:
			push_error("FLOW HUD touch target < 68")
			ok = false
		for j in range(i + 1, rects.size()):
			if rects[i].intersects(rects[j]):
				push_error("FLOW HUD touch targets overlap")
				ok = false
			var gap := maxf(maxf(rects[i].position.y - rects[j].end.y, rects[j].position.y - rects[i].end.y), maxf(rects[i].position.x - rects[j].end.x, rects[j].position.x - rects[i].end.x))
			if gap < 23.5:
				push_error("FLOW HUD touch target gap < 24")
				ok = false
	return ok
