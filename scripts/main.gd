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
var cli_large_text := false
var cli_reduced_motion := false
var _shot_running := false
var demo_mode := false
var demo_quit := false
var demo_last_x := 0.0
var demo_stuck := 0
var demo_move := 0.0
var demo_move_vec := Vector2.ZERO
var demo_route_index := 0
var demo_had_core := false
var demo_report := 0.0


func _ready() -> void:
	_parse_cli()
	if OS.has_feature("mobile"):
		get_viewport().scaling_3d_scale = clampf(float(PuffData.tuning().get("mobile_3d_scale", 0.85)), 0.6, 1.0)
	save = PuffSaveStore.new()
	PuffAccessibility.reduced_motion = bool(save.data.get("reduced_motion", false)) or cli_reduced_motion
	PuffAccessibility.large_text = bool(save.data.get("large_text", false)) or cli_large_text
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
	ui.bag_back_requested.connect(_on_bag_back_requested)
	ui.sound_toggle_requested.connect(_toggle_sound)
	ui.reduced_motion_changed.connect(_on_reduced_motion_changed)
	ui.large_text_changed.connect(_on_large_text_changed)
	ui.exit_run_confirmed.connect(open_home)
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
		elif arg == "--large-text":
			cli_large_text = true
		elif arg == "--reduced-motion":
			cli_reduced_motion = true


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
		sim._update_aim()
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
	if audio != null:
		audio.set_music_intensity(0.0)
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


func _on_reduced_motion_changed(value: bool) -> void:
	PuffAccessibility.reduced_motion = value
	_save_accessibility()
	ui.refresh_accessibility_ui()


func _on_large_text_changed(value: bool) -> void:
	PuffAccessibility.large_text = value
	_save_accessibility()
	ui.refresh_accessibility_ui()


func _save_accessibility() -> void:
	save.set_accessibility(PuffAccessibility.reduced_motion, PuffAccessibility.large_text)


func _process(delta: float) -> void:
	if _shot_running:
		if world != null:
			world.update_view(delta)
		return
	if state in ["run", "range"] and sim != null:
		if state == "range":
			sim.is_range = true
		var music_intensity := 1.0 if sim.pursuit_active else (0.35 if sim.inventory.has_core() or sim.partner_inventory.has_core() else 0.0)
		audio.set_music_intensity(music_intensity)
		# 只有界面输入处于活动状态时才接受摇杆。
		if demo_mode and state == "run" and not sim.paused:
			_demo_control()
		if not sim.paused and not sim.awaiting_choice:
			if demo_mode:
				sim.set_move_vec(demo_move_vec)
			else:
				sim.set_move_vec(ui.run_hud.move_vector)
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
		# 先完成本帧模拟，再用余量在前后逻辑位置之间插值，避免先画旧状态。
		sim.interp_alpha = 1.0 if sim.paused or sim.awaiting_choice else clampf(accumulator / STEP, 0.0, 1.0)
		if sim.awaiting_choice and not bag_open:
			if demo_mode:
				var auto_mode := "partner" if sim.can_partner_take_pending() else ("swap" if sim.can_swap_pending() else "drop")
				var auto_dropped: Array[Dictionary] = sim.resolve_pending(auto_mode)
				if not auto_dropped.is_empty():
					print("DEMO_BAG dropped=%d mode=%s" % [auto_dropped.size(), auto_mode])
				_handle_events(sim.drain_events())
				bag_open = false
			else:
				bag_open = true
				ui.show_bag_prompt(sim)
		if sim.state != "playing":
			ui.set_hud_enabled(false)
			sim.set_fire(false)
			if result_delay < 0.0:
				result_delay = 0.95
			result_delay -= delta
			if result_delay <= 0.0 and state == "run":
				_finish_run()
	if world != null:
		world.update_view(delta)


func _handle_events(events: Array[Dictionary]) -> void:
	if sim == null:
		return
	for ev in events:
		world.handle_event(ev)
		audio.play_event(ev)
		match str(ev.get("type", "")):
			"hint":
				ui.push_toast(str(ev.get("text", "")), "#FFF3D6", 4.6)
			"pickup", "partner_item":
				var rarity := str(ev.get("rarity", "common"))
				var rarity_name := str(ev.get("rarity_name", "普通"))
				var rarity_color := str(ev.get("rarity_color", "#FFD166"))
				if str(ev.get("type", "")) == "partner_item":
					ui.push_toast("豆豆收好「%s」" % str(ev.get("name", "物资")), "#9EE7D6", 1.8)
				elif rarity == "legend":
					ui.push_toast("港传说「%s」" % str(ev.get("name", "物资")), rarity_color, 3.0)
				elif rarity == "epic":
					ui.push_toast("史诗回收「%s」" % str(ev.get("name", "物资")), rarity_color, 2.4)
				elif rarity == "rare":
					ui.push_toast("稀有回收「%s」" % str(ev.get("name", "物资")), rarity_color, 2.2)
				else:
					ui.push_toast("拾取「%s」" % str(ev.get("name", "物资")), "#FFD166", 1.5)
			"dropped":
				ui.push_toast("换下了「%s」" % str(ev.get("name", "物资")), "#FFF3D6", 1.6)
			"loot_ignored":
				ui.push_toast("物资留在原地了", "#FFF3D6", 1.4)
			"repair":
				ui.push_toast("修好 1 格护盾", "#9EE7D6", 1.7)
			"rescue":
				ui.push_toast("豆豆把滑下去的你拉回来了 · -1 护盾", "#FFD166", 2.3)
			"core_found":
				ui.push_toast("拿到核心！快回码头", "#8FF5CF", 4.0)
			"pursuit_start":
				ui.push_toast("巨像醒了！沿箭头返航", "#FFC24A", 4.5)
			"pursuit_low":
				ui.push_toast("巨像逼近，别停！", "#F06B52", 2.2)
			"gate_blocked":
				ui.push_toast("返航需要能量核心", "#FFD166", 2.8)
			"gate_enter":
				ui.push_toast("站住，正在返航", "#9EE7D6", 1.8)
			"player_hit":
				ui.push_toast("护盾抵挡了一次冲击", "#FFD166", 1.0)
			"tool_empty":
				ui.push_toast("附近没有目标", "#FFF3D6", 1.2)
			"dry_fire":
				ui.push_toast("没弹药了，去找补给", "#FFD166", 1.5)
			"emergency_ammo":
				ui.push_toast("港口无人机送来应急弹药 +%d" % int(ev.get("amount", 0)), "#9EE7D6", 2.2)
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
	var dropped: Array[Dictionary] = sim.resolve_pending(mode)
	bag_open = false
	ui.resume_after_choice()
	_handle_events(sim.drain_events())
	if not dropped.is_empty():
		var names: Array[String] = []
		for entry in dropped:
			names.append(str(entry.get("name", "物资")))
		ui.push_toast("背包满，换下了「%s」" % "、".join(names), "#FFD166", 2.0)


func _on_bag_back_requested() -> void:
	if sim == null or not sim.awaiting_choice:
		return
	sim.paused = false
	bag_open = true
	ui.show_bag_prompt(sim)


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
	var collection_progress := save.record_result(result, last_loadout)
	result["collection"] = collection_progress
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


func _shot_keyart() -> void:
	var loadout := PuffLoadout.new(PuffData.default_loadout()).to_dict()
	var run_sim := PuffRunSim.new(8500, loadout)
	run_sim.player["x"] = 10.0
	run_sim.player["y"] = 14.0
	run_sim.player["last_safe"] = Vector2(10.0, 14.0)
	run_sim.player["on_ground"] = true
	run_sim.sync_render_position(run_sim.player)
	run_sim._update_aim()
	sim = run_sim
	state = "run"
	range_mode = false
	world.start_run(sim, false)
	ui.show_run_hud(sim, world, false)
	await get_tree().process_frame
	ui.visible = false


func _run_shot() -> void:
	audio.set_sound_enabled(false)
	await get_tree().process_frame
	await get_tree().process_frame
	match shot_name:
		"home":
			open_home()
		"collection":
			open_home()
			ui.show_collection()
		"settings":
			open_home()
			ui.show_settings()
		"keyart":
			_shot_keyart()
		"prep":
			open_prep()
		"prep_details":
			open_prep()
			ui.prep_details_button.pressed.emit()
		"exit_confirm":
			var exit_loadout := PuffLoadout.new(PuffData.default_loadout()).to_dict()
			start_run(exit_loadout, false)
			sim.paused = true
			ui.open_pause_overlay()
			ui._show_overlay(ui.exit_confirm_panel, "exit_confirm", 0.66)
		"range":
			var lo := PuffLoadout.new(PuffData.default_loadout()).to_dict()
			start_run(lo, true)
		"hud_focus":
			start_run(PuffData.default_loadout(), false)
			ui.run_hud.action_buttons["fire"].grab_focus()
		"hud_low_ammo":
			start_run(PuffData.default_loadout(), false)
			sim.current_weapon_state()["mag"] = 1
		"hud_reload":
			start_run(PuffData.default_loadout(), false)
			sim.current_weapon_state()["mag"] = 0
			sim.current_weapon_state()["reserve"] = 30
			sim.request_reload()
		"hud_charge":
			var charge_loadout := PuffLoadout.new(PuffData.default_loadout()).to_dict()
			charge_loadout["weapons"][0]["id"] = "rail"
			start_run(charge_loadout, false)
			sim.current_weapon_state()["charge"] = 0.65
		"hud_dash":
			start_run(PuffData.default_loadout(), false)
			sim.player["dash_cd"] = 0.65
		"hud_toast":
			start_run(PuffData.default_loadout(), false)
			ui.push_toast("豆豆已收好物资，拿到能量核心后沿箭头返回码头。", "#FFF3D6", 10.0)
		"run":
			start_run(PuffData.default_loadout(), false)
		"chase":
			_shot_chase()
		"atrium":
			_shot_at(Vector2(30.0, 18.5), 8401)
		"tower":
			_shot_at(Vector2(54.0, 28.0), 8402)
		"combat":
			_shot_combat()
		"bag":
			_shot_bag()
		"info":
			open_home()
			ui.show_info()
		"pause":
			var pause_loadout := PuffLoadout.new(PuffData.default_loadout()).to_dict()
			start_run(pause_loadout, false)
			sim.paused = true
			ui.open_pause_overlay()
		"return":
			_shot_return()
		"result":
			_shot_result(true)
		"fail":
			_shot_result(false)
		_:
			open_home()
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var suffix := "_large" if PuffAccessibility.large_text else ""
	if PuffAccessibility.reduced_motion:
		suffix += "_reduced"
	var path := "res://docs/shots/ui_%s%s.png" % [shot_name, suffix]
	var err := image.save_png(path)
	print("SHOT_SAVED %s err=%d size=%s" % [path, err, str(image.get_size())])
	_shot_running = false
	get_tree().quit(0)


func _shot_chase() -> void:
	var loadout := PuffLoadout.new(PuffData.default_loadout()).to_dict()
	var run_sim := PuffRunSim.new(8403, loadout)
	run_sim.player["x"] = 56.0
	run_sim.player["y"] = 24.0
	run_sim.player["last_safe"] = Vector2(56.0, 24.0)
	run_sim.player["on_ground"] = true
	run_sim.sync_render_position(run_sim.player)
	run_sim.inventory.add_item(PuffData.items()["core"], "shot_core")
	run_sim._start_pursuit()
	run_sim.pursuit_time = 31.0
	run_sim._update_aim()
	sim = run_sim
	state = "run"
	range_mode = false
	world.start_run(sim, false)
	ui.show_run_hud(sim, world, false)


func _shot_at(map_pos: Vector2, seed_value: int) -> void:
	var loadout := PuffLoadout.new(PuffData.default_loadout()).to_dict()
	var run_sim := PuffRunSim.new(seed_value, loadout)
	run_sim.player["x"] = map_pos.x
	run_sim.player["y"] = map_pos.y
	run_sim.player["last_safe"] = map_pos
	run_sim.player["on_ground"] = true
	run_sim.sync_render_position(run_sim.player)
	run_sim._update_aim()
	sim = run_sim
	state = "run"
	range_mode = false
	world.start_run(sim, false)
	ui.show_run_hud(sim, world, false)


func _shot_combat() -> void:
	var loadout := PuffLoadout.new(PuffData.default_loadout()).to_dict()
	var run_sim := PuffRunSim.new(8200, loadout)
	run_sim.player["x"] = 30.0
	run_sim.player["y"] = 14.0
	run_sim.player["last_safe"] = Vector2(30.0, 14.0)
	run_sim.player["on_ground"] = true
	run_sim.sync_render_position(run_sim.player)
	run_sim.inventory.add_item(PuffData.items()["star_seed"], "shot_star")
	run_sim.inventory.add_item(PuffData.items()["gear_flower"], "shot_gear")
	for enemy in run_sim.enemies:
		match str(enemy["id"]):
			"e02":
				enemy["x"] = 27.0
				enemy["y"] = 12.6
				enemy["patrol_center"] = 27.0
				enemy["patrol_center_y"] = 12.6
				enemy["patrol_range"] = 0.0
			"e03":
				enemy["x"] = 34.0
				enemy["y"] = 15.0
				enemy["patrol_center"] = 34.0
				enemy["patrol_center_y"] = 15.0
				enemy["patrol_range"] = 0.0
			"e06":
				enemy["x"] = 31.0
				enemy["y"] = 16.2
				enemy["patrol_center"] = 31.0
				enemy["patrol_center_y"] = 16.2
				enemy["patrol_range"] = 0.0
			"e07":
				enemy["x"] = 33.0
				enemy["y"] = 10.0
				enemy["patrol_center"] = 33.0
				enemy["patrol_center_y"] = 10.0
				enemy["patrol_range"] = 0.0
	for enemy in run_sim.enemies:
		run_sim.sync_render_position(enemy)
	run_sim._update_aim()
	sim = run_sim
	state = "run"
	range_mode = false
	world.start_run(sim, false)
	ui.show_run_hud(sim, world, false)


func _shot_bag() -> void:
	var loadout := PuffLoadout.new(PuffData.default_loadout()).to_dict()
	var run_sim := PuffRunSim.new(8201, loadout)
	run_sim.player["x"] = 30.0
	run_sim.player["y"] = 14.0
	run_sim.player["last_safe"] = Vector2(30.0, 14.0)
	run_sim.player["on_ground"] = true
	run_sim.sync_render_position(run_sim.player)
	for id in ["star_seed", "gear_flower", "glass_shard", "spring_ball", "bubble_gum", "magnet_fish"]:
		run_sim.inventory.add_item(PuffData.items()[id], "shot_" + id)
	run_sim.partner_inventory.add_item(PuffData.items()["bubble_gum"], "shot_partner")
	var template: Dictionary = PuffData.items()["fan"]
	run_sim.pending_pickup = {"entry": {"id": "shot_fan", "x": 31.0, "y": 14.0}, "template": template, "source": "shot_fan"}
	run_sim.awaiting_choice = true
	sim = run_sim
	state = "run"
	range_mode = false
	world.start_run(sim, false)
	ui.show_run_hud(sim, world, false)
	bag_open = true
	ui.show_bag_prompt(sim)


func _shot_return() -> void:
	var loadout := PuffLoadout.new(PuffData.default_loadout()).to_dict()
	var run_sim := PuffRunSim.new(8404, loadout)
	run_sim.player["x"] = 55.0
	run_sim.player["y"] = 35.5
	run_sim.player["last_safe"] = Vector2(55.0, 35.5)
	run_sim.player["on_ground"] = true
	run_sim.sync_render_position(run_sim.player)
	run_sim.inventory.add_item(PuffData.items()["core"], "shot_return_core")
	run_sim._start_pursuit()
	run_sim._update_aim()
	sim = run_sim
	state = "run"
	range_mode = false
	world.start_run(sim, false)
	ui.show_run_hud(sim, world, false)
	world.update_view(0.0)


func _shot_result(success: bool) -> void:
	var loadout := PuffLoadout.new(PuffData.default_loadout()).to_dict()
	var run_sim := PuffRunSim.new(8202, loadout)
	run_sim.player["x"] = 30.0
	run_sim.player["y"] = 14.0
	run_sim.player["last_safe"] = Vector2(30.0, 14.0)
	run_sim.player["on_ground"] = true
	run_sim.sync_render_position(run_sim.player)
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
		"reason": "return" if success else "pursuit",
		"score": item_score + 10 if success else kept_score,
		"items": entries,
		"kept": kept_entries,
		"kills": 15,
		"shots": 386,
		"hits": 112,
		"time_left": 38.0 if success else 0.0,
		"has_core": success,
		"bonus": 10 if success else 0,
		"collection": {"new": 2, "found": 6, "total": 10}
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
		if ui != null and ui.handle_system_back():
			return
		match state:
			"home":
				get_tree().quit()
			"prep", "result":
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
		demo_move_vec = Vector2.ZERO
		return
	demo_report += get_process_delta_time()
	var has_core: bool = sim.inventory.has_core() or sim.partner_inventory.has_core()
	if has_core and not demo_had_core:
		demo_had_core = true
		demo_route_index = 0
	var route: Array[Vector2] = sim.geometry.bot_route_gate if has_core else sim.geometry.bot_route_core
	if demo_report >= 5.0:
		demo_report = 0.0
		print("DEMO_PROGRESS x=%.1f y=%.1f time=%.1f shields=%d target=%s route=%d move=%.1f state=%s fps=%.1f" % [
			float(sim.player["x"]), float(sim.player["y"]), float(sim.time_left), int(sim.player["shields"]),
			str(sim.player.get("aim_target", "")), demo_route_index, demo_move_vec.length(), sim.state,
			Engine.get_frames_per_second()
		])
	sim.set_fire(true)
	var gate: Dictionary = sim.level_data.get("return_gate", {})
	var gate_pos := Vector2(float(gate.get("x", 6.0)), float(gate.get("y", 8.0)))
	var player_pos := Vector2(float(sim.player["x"]), float(sim.player["y"]))
	var at_gate := has_core and player_pos.distance_to(gate_pos) <= float(gate.get("radius", 2.2)) * 0.55
	if at_gate:
		demo_move_vec = Vector2.ZERO
	else:
		while demo_route_index < route.size() and player_pos.distance_to(route[demo_route_index]) < 0.7:
			demo_route_index += 1
		var target_point := gate_pos
		if demo_route_index < route.size():
			target_point = route[demo_route_index]
		var to_target := target_point - player_pos
		if to_target.length() < 0.2:
			demo_move_vec = Vector2.ZERO
		else:
			demo_move_vec = to_target.normalized()
	demo_move = demo_move_vec.length()
	sim.set_move_vec(demo_move_vec)
	if sim.tool_cooldown <= 0.0:
		for enemy in sim.enemies:
			if bool(enemy["alive"]) and str(enemy["behavior"]) == "shield":
				if Vector2(float(enemy["x"]), float(enemy["y"])).distance_to(player_pos) < 4.5:
					sim.request_tool()
					break
	if absf(float(sim.player["x"]) - demo_last_x) < 0.0005 and float(sim.player["dash_time"]) <= 0.0:
		demo_stuck += 1
		if demo_stuck > 40 and not at_gate:
			sim.request_dash()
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
