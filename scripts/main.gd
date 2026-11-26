extends Node

# 泡泡港回收队 — Android 垂直切片主控制器。

const STEP := 1.0 / 60.0

var save: PuffSaveStore
var world: PuffWorldView
var ui: PuffAppUI
var audio: PuffAudioDirector
var sim: PuffRunSim
var state := "boot"
var range_mode := false
var last_loadout: Dictionary = {}
var accumulator := 0.0
var result_delay := -1.0
var bag_open := false
var best_before := 0
var runtime_seed := 7070
var shot_name := ""
var cli_seed := -1
var _shot_running := false
var demo_mode := false
var demo_quit := false
var demo_last_x := 0.0
var demo_stuck := 0
var demo_move := 0.0
var demo_report := 0.0


func _ready() -> void:
	save = PuffSaveStore.new()
	last_loadout = PuffLoadout.new(save.data.get("last_loadout", PuffData.default_loadout())).to_dict()
	best_before = int(save.data.get("best_score", 0))
	world = PuffWorldView.new()
	world.name = "World"
	add_child(world)
	ui = PuffAppUI.new()
	ui.name = "UI"
	add_child(ui)
	audio = PuffAudioDirector.new()
	audio.name = "Audio"
	add_child(audio)
	audio.apply_settings(save)
	ui.set_sound_enabled(bool(save.data.get("sound_enabled", true)))
	audio.set_sound_enabled(bool(save.data.get("sound_enabled", true)))
	_connect_ui()
	_parse_cli()
	if shot_name != "":
		_shot_running = true
		call_deferred("_run_shot")
	elif demo_mode:
		call_deferred("_start_demo")
	else:
		open_home()


func _connect_ui() -> void:
	ui.start_requested.connect(open_prep)
	ui.prep_back_requested.connect(open_home)
	ui.launch_requested.connect(func(loadout: Dictionary) -> void: start_run(loadout, false))
	ui.test_range_requested.connect(func(loadout: Dictionary) -> void: start_run(loadout, true))
	ui.range_back_requested.connect(leave_range)
	ui.pause_requested.connect(_pause_game)
	ui.resume_requested.connect(_resume_game)
	ui.home_requested.connect(open_home)
	ui.retry_requested.connect(_retry)
	ui.bag_choice.connect(_resolve_bag)
	ui.sound_toggle_requested.connect(_toggle_sound)
	ui.ui_click_requested.connect(func() -> void: audio.play_ui_click())
	ui.fire_changed.connect(_on_fire_changed)
	ui.jump_requested.connect(func() -> void:
		if sim != null and state in ["run", "range"]:
			sim.request_jump()
	)
	ui.switch_requested.connect(func() -> void:
		if sim != null and state in ["run", "range"]:
			sim.request_switch()
	)
	ui.tool_requested.connect(func() -> void:
		if sim != null and state in ["run", "range"]:
			sim.request_tool()
	)


func _parse_cli() -> void:
	var args: Array = []
	args.append_array(OS.get_cmdline_args())
	args.append_array(OS.get_cmdline_user_args())
	for i in args.size():
		var arg: String = str(args[i])
		if arg == "-shot" or arg == "--shot":
			if i + 1 < args.size():
				shot_name = args[i + 1]
		elif arg.begins_with("-shot="):
			shot_name = arg.trim_prefix("-shot=")
		elif arg.begins_with("--shot="):
			shot_name = arg.trim_prefix("--shot=")
		elif arg.begins_with("--screen="):
			shot_name = arg.trim_prefix("--screen=")
		elif arg.begins_with("--seed="):
			cli_seed = int(arg.trim_prefix("--seed="))
		elif arg == "--demo":
			demo_mode = true
		elif arg == "--demo-quit":
			demo_quit = true


func open_home() -> void:
	_stop_simulation()
	state = "home"
	world.show_home()
	ui.show_home(save.data)
	audio.play_music()


func open_prep() -> void:
	_stop_simulation()
	state = "prep"
	last_loadout = PuffLoadout.new(last_loadout).to_dict()
	world.show_prep(last_loadout)
	ui.show_prep(last_loadout, save.data)
	audio.play_music()


func start_run(loadout: Dictionary, is_range: bool) -> void:
	last_loadout = PuffLoadout.new(loadout).to_dict()
	runtime_seed = (Time.get_ticks_msec() % 90000) + 1000 if cli_seed < 0 else cli_seed
	if is_range:
		sim = PuffRunSim.new(runtime_seed, last_loadout, "range", true)
		state = "range"
		range_mode = true
		world.start_run(sim, true)
		ui.show_run_hud(sim, world, true)
		audio.play_music()
	else:
		sim = PuffRunSim.new(runtime_seed, last_loadout)
		state = "run"
		range_mode = false
		world.start_run(sim, false)
		ui.show_run_hud(sim, world, false)
		audio.play_music()
		bag_open = false
	accumulator = 0.0
	result_delay = -1.0
	best_before = int(save.data.get("best_score", 0))


func leave_range() -> void:
	_stop_simulation()
	state = "prep"
	world.show_prep(last_loadout)
	ui.show_prep(last_loadout, save.data)


func _retry() -> void:
	start_run(last_loadout, false)


func _stop_simulation() -> void:
	if sim != null:
		sim.set_fire(false)
	sim = null
	range_mode = false
	bag_open = false
	result_delay = -1.0
	accumulator = 0.0
	ui.hide_overlay_only()


func _pause_game() -> void:
	if sim == null or state != "run":
		return
	sim.paused = true
	sim.set_fire(false)
	ui.set_hud_enabled(false)


func _resume_game() -> void:
	if sim == null or state != "run":
		return
	sim.paused = false
	ui.set_hud_enabled(true)


func _on_fire_changed(held: bool) -> void:
	if sim != null and state in ["run", "range"]:
		sim.set_fire(held)


func _toggle_sound() -> void:
	audio.set_sound_enabled(ui.sound_enabled)
	save.data["sound_enabled"] = ui.sound_enabled
	save.save_to_disk()


func _process(delta: float) -> void:
	if world != null:
		world.update_view(delta)
	if _shot_running:
		return
	if state not in ["run", "range"] or sim == null:
		return
	if state == "range":
		sim.is_range = true
	# 只有界面输入处于活动状态时才接受摇杆。
	if demo_mode and state == "run" and sim != null and not sim.paused:
		_demo_control()
	if not sim.paused and not sim.awaiting_choice:
		sim.set_move(demo_move if demo_mode else ui.run_hud.move_value)
		accumulator = minf(accumulator + delta, STEP * 6.0)
		var steps := 0
		while accumulator >= STEP and steps < 6:
			accumulator -= STEP
			steps += 1
			sim.tick()
			var events := sim.drain_events()
			if not events.is_empty():
				_handle_events(events)
			if sim.awaiting_choice or sim.state != "playing":
				break
	if sim.awaiting_choice and not bag_open:
		if demo_mode:
			var auto_mode := "partner" if sim.can_partner_take_pending() else "swap"
			var dropped: Dictionary = sim.resolve_pending(auto_mode)
			_handle_events(sim.drain_events())
			bag_open = false
		else:
			bag_open = true
			ui.show_bag_prompt(sim)
	if sim.state != "playing" and state in ["run", "range"]:
		ui.set_hud_enabled(false)
		sim.set_fire(false)
		if result_delay < 0.0:
			result_delay = 0.95
		result_delay -= delta
		if result_delay <= 0.0 and state == "run":
			_finish_run()


func _handle_events(events: Array[Dictionary]) -> void:
	if sim == null:
		return
	for ev in events:
		world.handle_event(ev)
		audio.play_event(ev)
		match str(ev.get("type", "")):
			"hint":
				ui.push_toast(str(ev.get("text", "")), "#FFF3D6", 4.6)
			"pickup":
				ui.push_toast("拾取「%s」" % str(ev.get("name", "物资")), "#FFD166", 1.5)
			"partner_item":
				ui.push_toast("豆豆收好「%s」" % str(ev.get("name", "物资")), "#9EE7D6", 1.8)
			"dropped":
				ui.push_toast("换下了「%s」" % str(ev.get("name", "物资")), "#FFF3D6", 1.6)
			"loot_ignored":
				ui.push_toast("物资留在原地了", "#FFF3D6", 1.4)
			"repair":
				ui.push_toast("修好 1 格护盾", "#9EE7D6", 1.7)
			"rescue":
				ui.push_toast("豆豆把滑下去的你拉回来了 · -1 护盾", "#FFD166", 2.3)
			"core_found":
				ui.push_toast("拿到能量核心！去码头返航", "#8FF5CF", 4.0)
			"gate_blocked":
				ui.push_toast("返航门需要至少 1 枚能量核心", "#FFD166", 2.8)
			"gate_enter":
				ui.push_toast("返航门开始工作，站住别动", "#9EE7D6", 1.8)
			"player_hit":
				ui.push_toast("护盾抵挡了一次冲击", "#FFD166", 1.0)
			"tool_empty":
				ui.push_toast("附近没有目标", "#FFF3D6", 1.2)
			"dry_fire":
				ui.push_toast("没弹药了，去找补给", "#FFD166", 1.5)
			"auto_switch":
				ui.push_toast("自动换到副武器", "#FFF3D6", 1.0)
			"bag_prompt":
				if demo_mode:
					pass
				elif not bag_open:
					bag_open = true
					ui.show_bag_prompt(sim)
			"success":
				result_delay = 0.95
			"failed":
				result_delay = 0.95


func _resolve_bag(mode: String) -> void:
	if sim == null:
		return
	var dropped: Dictionary = sim.resolve_pending(mode)
	bag_open = false
	ui.resume_after_choice()
	_handle_events(sim.drain_events())
	if not dropped.is_empty():
		ui.push_toast("背包满，换下了「%s」" % str(dropped.get("name", "")), "#FFD166", 2.0)


func _finish_run() -> void:
	if sim == null:
		return
	var result: Dictionary = sim.result
	if result.is_empty():
		result = {
			"success": sim.state == "success",
			"score": 0,
			"items": [],
			"kept": [],
			"kills": sim.kills,
			"time_left": sim.time_left,
			"shots": sim.shots_fired,
			"hits": sim.shots_hit,
			"has_core": false,
			"bonus": 0
		}
	save.record_result(result, last_loadout)
	state = "result"
	ui.show_result(result, best_before)
	result_delay = -1.0
	if demo_mode:
		print("DEMO_RESULT success=%s score=%d x=%.2f time=%.1f shields=%d kills=%d" % [
			str(result.get("success", false)), int(result.get("score", 0)), float(sim.player["x"]),
			float(sim.time_left), int(sim.player["shields"]), int(sim.kills)
		])
	if demo_mode and demo_quit:
		await get_tree().create_timer(6.0).timeout
		get_tree().quit(0)


func _run_shot() -> void:
	audio.set_sound_enabled(false)
	await get_tree().process_frame
	await get_tree().process_frame
	match shot_name:
		"home":
			open_home()
		"prep":
			open_prep()
		"range":
			var lo := PuffLoadout.new(PuffData.default_loadout()).to_dict()
			start_run(lo, true)
		"run":
			start_run(PuffData.default_loadout(), false)
		"combat":
			_shot_combat()
		"bag":
			_shot_bag()
		"result":
			_shot_result(true)
		"fail":
			_shot_result(false)
		_:
			open_home()
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "res://docs/shots/ui_%s.png" % shot_name
	var err := image.save_png(path)
	print("SHOT_SAVED %s err=%d size=%s" % [path, err, str(image.get_size())])
	_shot_running = false
	get_tree().quit(0)


func _shot_combat() -> void:
	var loadout := PuffLoadout.new(PuffData.default_loadout()).to_dict()
	var run_sim := PuffRunSim.new(8200, loadout)
	run_sim.player["x"] = 62.0
	run_sim.player["y"] = 0.7
	run_sim.player["last_safe"] = Vector2(62.0, 0.7)
	run_sim.player["invuln"] = 0.0
	run_sim.inventory.add_item(PuffData.items()["star_seed"], "shot_star")
	run_sim.inventory.add_item(PuffData.items()["gear_flower"], "shot_gear")
	# 为宣传截图把三种机器人放到同一段可视区域，玩法逻辑不变。
	for enemy in run_sim.enemies:
		match str(enemy["id"]):
			"e02":
				enemy["x"] = 59.0
				enemy["patrol_center"] = 59.0
				enemy["patrol_range"] = 0.0
			"e03":
				enemy["x"] = 66.0
				enemy["patrol_center"] = 66.0
				enemy["patrol_range"] = 0.0
			"e06":
				enemy["x"] = 64.0
				enemy["y"] = 3.9
				enemy["patrol_center"] = 64.0
				enemy["patrol_range"] = 0.0
	run_sim._update_aim()
	sim = run_sim
	state = "run"
	range_mode = false
	world.start_run(sim, false)
	ui.show_run_hud(sim, world, false)


func _shot_bag() -> void:
	var loadout := PuffLoadout.new(PuffData.default_loadout()).to_dict()
	var run_sim := PuffRunSim.new(8201, loadout)
	run_sim.player["x"] = 114.0
	run_sim.player["y"] = 0.7
	run_sim.player["last_safe"] = Vector2(114.0, 0.7)
	for id in ["star_seed", "gear_flower", "glass_shard", "spring_ball", "bubble_gum", "magnet_fish"]:
		run_sim.inventory.add_item(PuffData.items()[id], "shot_" + id)
	run_sim.partner_inventory.add_item(PuffData.items()["bubble_gum"], "shot_partner")
	var template: Dictionary = PuffData.items()["fan"]
	run_sim.pending_pickup = {"entry": {"id": "shot_fan", "x": 115.0, "y": 0.55}, "template": template, "source": "shot_fan"}
	run_sim.awaiting_choice = true
	sim = run_sim
	state = "run"
	range_mode = false
	world.start_run(sim, false)
	ui.show_run_hud(sim, world, false)
	bag_open = true
	ui.show_bag_prompt(sim)


func _shot_result(success: bool) -> void:
	var loadout := PuffLoadout.new(PuffData.default_loadout()).to_dict()
	var run_sim := PuffRunSim.new(8202, loadout)
	run_sim.player["x"] = 204.0
	run_sim.player["y"] = 0.7
	run_sim.player["last_safe"] = Vector2(204.0, 0.7)
	sim = run_sim
	state = "run"
	range_mode = false
	world.start_run(sim, false)
	ui.show_run_hud(sim, world, false)
	var entries: Array = []
	for id in ["core", "star_seed", "magnet_fish", "solar_plate", "radio", "fan"]:
		entries.append(PuffData.items()[id].duplicate(true))
	var kept_entries: Array = [entries[1], entries[2], entries[3]]
	var kept_score := 0
	for kept_entry in kept_entries:
		kept_score += int(kept_entry.get("value", 0))
	var item_score := 0
	for entry in entries:
		item_score += int(entry.get("value", 0))
	var result := {
		"success": success,
		"reason": "return" if success else "time",
		"score": item_score + 10 if success else kept_score,
		"items": entries,
		"kept": kept_entries,
		"kills": 15,
		"shots": 386,
		"hits": 112,
		"time_left": 38.0 if success else 0.0,
		"has_core": success,
		"bonus": 10 if success else 0
	}
	ui.show_result(result, 0)
	state = "result"


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if demo_mode or _shot_running:
			return
		if state == "run" and sim != null and not sim.paused and not ui.overlay_host.visible:
			sim.paused = true
			ui.open_pause_overlay()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if state in ["run", "range"]:
			if state == "range":
				leave_range()
			elif sim != null and sim.paused:
				open_home()
			else:
				sim.paused = true
				ui.open_pause_overlay()
		elif state in ["result", "prep"]:
			open_home()


func is_shot_mode() -> bool:
	return _shot_running


func _start_demo() -> void:
	audio.set_sound_enabled(false)
	await get_tree().create_timer(1.2).timeout
	if cli_seed < 0:
		cli_seed = 8101
	var demo_loadout := PuffData.default_loadout()
	demo_loadout["weapons"][0]["id"] = "rifle"
	demo_loadout["weapons"][1]["id"] = "lmg"
	demo_loadout["tool"] = "sonic"
	start_run(demo_loadout, false)
	print("DEMO_START seed=%d demo_mode=%s" % [runtime_seed, str(demo_mode)])


func _demo_control() -> void:
	if sim == null or sim.state != "playing":
		demo_move = 0.0
		return
	demo_report += get_process_delta_time()
	if demo_report >= 5.0:
		demo_report = 0.0
		print("DEMO_PROGRESS x=%.1f time=%.1f shields=%d target=%s move=%.1f onground=%s state=%s fps=%.1f" % [
			float(sim.player["x"]), float(sim.time_left), int(sim.player["shields"]),
			str(sim.player.get("aim_target", "")), demo_move, str(sim.player["on_ground"]), sim.state,
			Engine.get_frames_per_second()
		])
	if str(sim.player.get("aim_target", "")) != "":
		pass
	sim.set_fire(true)
	var gate: Dictionary = sim.level_data.get("return_gate", {})
	var has_core: bool = sim.inventory.has_core() or sim.partner_inventory.has_core()
	var at_gate := has_core and absf(float(sim.player["x"]) - float(gate.get("x", 999.0))) <= 1.05
	var target := _demo_aim_target()
	var stop_range := float(sim.current_stats().get("range", 10.0)) * 0.78
	if not bool(sim.player["on_ground"]):
		demo_move = 1.0
	elif at_gate:
		demo_move = 0.0
	elif target.is_empty() or float(target.get("dist", 99.0)) > stop_range:
		demo_move = 1.0
	else:
		demo_move = 0.0
	if demo_move > 0.0 and bool(sim.player["on_ground"]):
		var feet := float(sim.player["y"]) - float(sim.tuning.get("player_height", 1.4)) * 0.5
		var edge := sim.geometry.next_gap_edge(float(sim.player["x"]), feet)
		if edge < INF and edge - float(sim.player["x"]) < 0.55:
			sim.request_jump()
	if sim.tool_cooldown <= 0.0:
		for enemy in sim.enemies:
			if bool(enemy["alive"]) and str(enemy["behavior"]) == "shield":
				if Vector2(float(enemy["x"]), float(enemy["y"])).distance_to(Vector2(float(sim.player["x"]), float(sim.player["y"]))) < 4.5:
					sim.request_tool()
					break
	if absf(float(sim.player["x"]) - demo_last_x) < 0.0005:
		demo_stuck += 1
		if demo_stuck > 45 and bool(sim.player["on_ground"]) and not at_gate and target.is_empty():
			sim.request_jump()
			demo_stuck = 0
	else:
		demo_stuck = 0
	demo_last_x = float(sim.player["x"])


func _demo_aim_target() -> Dictionary:
	var target_id := str(sim.player.get("aim_target", ""))
	if target_id == "":
		return {}
	var origin := Vector2(float(sim.player["x"]), float(sim.player["y"]))
	for enemy in sim.enemies:
		if str(enemy["id"]) == target_id and bool(enemy["alive"]):
			return {"enemy": enemy, "dist": origin.distance_to(Vector2(float(enemy["x"]), float(enemy["y"])))}
	return {}
