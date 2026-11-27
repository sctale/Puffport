extends SceneTree

# 移动手感量化探针：输入响应、斜向速度、碰撞恢复、低帧率插值与十轮验收 token。

var checks := 0
var failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_input_contract()
	_test_start_stop()
	_test_turn_response()
	_test_wall_recovery()
	_test_dash_recovery()
	_test_gait_response()
	_test_touch_contract()
	_test_low_fps_interpolation()
	if failures.is_empty():
		print("MOVEMENT_OK checks=%d" % checks)
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		print("MOVEMENT_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)


func _sim() -> PuffRunSim:
	var value := PuffRunSim.new(12010, PuffData.default_loadout(), "range", true)
	for enemy in value.enemies:
		enemy["alive"] = false
		enemy["health"] = 0.0
	return value


func _pos(sim: PuffRunSim) -> Vector2:
	return Vector2(float(sim.player["x"]), float(sim.player["y"]))


func _vel(sim: PuffRunSim) -> Vector2:
	return Vector2(float(sim.player["vx"]), float(sim.player["vy"]))


func _put(sim: PuffRunSim, pos: Vector2) -> void:
	sim.player["x"] = pos.x
	sim.player["y"] = pos.y
	sim.player["vx"] = 0.0
	sim.player["vy"] = 0.0
	sim.sync_render_position(sim.player)


func _test_input_contract() -> void:
	var diagonal := _sim()
	diagonal.set_move_vec(Vector2(0.7, -0.7))
	_check(diagonal.input_vector.is_equal_approx(Vector2(0.7071068, -0.7071068)), "模拟层没有把斜向输入归一化")
	var cardinal := _sim()
	cardinal.set_move_vec(Vector2(1.0, 0.4))
	_check(cardinal.input_vector.is_equal_approx(Vector2(0.9284767, 0.3713907)), "模拟层没有限制并归一化超长输入")
	var dead := _sim()
	dead.set_move_vec(Vector2(0.05, 0.0))
	_check(dead.input_vector.is_equal_approx(Vector2.ZERO), "模拟层没有统一输入死区")


func _test_start_stop() -> void:
	var sim := _sim()
	_put(sim, Vector2(16.0, 20.0))
	var speed := float(sim.tuning.get("move_speed", 5.2))
	sim.set_move_vec(Vector2.RIGHT)
	sim.tick()
	var first_speed := _vel(sim).length()
	print("MOVE_START first_speed=%.4f target=%.4f" % [first_speed, speed])
	_check(absf(first_speed - speed) < speed * 0.01, "普通移动首帧没有直接达到目标速度")
	for i in range(30):
		sim.tick()
	_check(absf(_vel(sim).length() - speed) < 0.01, "普通移动稳定速度偏离目标")
	sim.set_move_vec(Vector2.ZERO)
	var before := _pos(sim)
	sim.tick()
	print("MOVE_STOP first_distance=%.6f" % _pos(sim).distance_to(before))
	_check(_pos(sim).distance_to(before) < 0.000001, "松开输入首帧仍有位移")
	_check(_vel(sim).length() < 0.000001, "松开输入首帧仍缓存速度")


func _test_turn_response() -> void:
	var sim := _sim()
	_put(sim, Vector2(16.0, 20.0))
	sim.set_move_vec(Vector2.RIGHT)
	for i in range(20):
		sim.tick()
	sim.set_move_vec(Vector2.UP)
	var before := _pos(sim)
	sim.tick()
	var delta := _pos(sim) - before
	print("MOVE_TURN delta=(%.4f, %.4f)" % [delta.x, delta.y])
	_check(delta.x < 0.000001 and delta.y < -0.05, "90 度转向没有在下一模拟步切到新方向")


func _test_wall_recovery() -> void:
	var sim := _sim()
	# 试射台上边界墙在 y=1.2；玩家半深 0.26，贴墙后中心 y=1.46。
	_put(sim, Vector2(16.0, 1.9))
	sim.set_move_vec(Vector2.UP)
	for i in range(20):
		sim.tick()
	var wall_pos := _pos(sim)
	sim.set_move_vec(Vector2.RIGHT)
	var before := _pos(sim)
	sim.tick()
	var delta := _pos(sim) - before
	print("MOVE_WALL pos=(%.3f, %.3f) cached=(%.3f, %.3f) turn_delta=(%.4f, %.4f)" % [wall_pos.x, wall_pos.y, _vel(sim).x, _vel(sim).y, delta.x, delta.y])
	_check(delta.x > 0.05 and absf(delta.y) < 0.000001, "贴墙后转向仍被受阻轴速度拖住")
	_check(absf(_vel(sim).y) < 0.000001, "贴墙后仍缓存受阻轴速度")


func _test_dash_recovery() -> void:
	var sim := _sim()
	_put(sim, Vector2(16.0, 20.0))
	sim.set_move_vec(Vector2.RIGHT)
	sim.request_dash()
	sim.tick()
	_check(_vel(sim).is_equal_approx(Vector2.RIGHT * float(sim.tuning.get("dash_speed", 12.0))), "冲刺没有保持冲刺速度")
	for i in range(12):
		sim.tick()
	_check(float(sim.player["dash_time"]) <= 0.0, "冲刺未在配置时间内结束")
	for i in range(2):
		sim.tick()
	_check(absf(_vel(sim).length() - float(sim.tuning.get("move_speed", 5.2))) < 0.01, "冲刺结束后没有恢复普通移动速度")
	sim.set_move_vec(Vector2.ZERO)
	sim.tick()
	_check(_vel(sim).length() < 0.000001, "冲刺后松手仍残留速度")


func _test_gait_response() -> void:
	var sim := _sim()
	_put(sim, Vector2(16.0, 20.0))
	var rig := PuffPlayerRig.new()
	root.add_child(rig)
	rig.setup_weapons(sim.loadout)
	PuffAccessibility.reduced_motion = false
	sim.set_move_vec(Vector2.RIGHT)
	sim.tick()
	sim.interp_alpha = 1.0
	rig.update_from_sim(sim, 1.0 / 60.0)
	var start_strength := rig.gait_strength
	_check(start_strength > 0.25, "直接移动后步幅起峰仍然过慢")
	sim.set_move_vec(Vector2.ZERO)
	sim.tick()
	for i in range(12):
		rig.update_from_sim(sim, 1.0 / 60.0)
	print("MOVE_GAIT start=%.3f stop=%.3f" % [start_strength, rig.gait_strength])
	_check(rig.gait_strength < 0.02, "停步后步幅收尾仍然过慢")
	rig.free()


func _test_touch_contract() -> void:
	var sim := _sim()
	var hud := PuffRunHud.new()
	root.add_child(hud)
	hud.attach(sim, null)
	hud.set_enabled(true)
	hud.joy_radius = 100.0
	hud._apply_joystick_delta(Vector2(10.0, 0.0))
	_check(hud.move_vector.is_equal_approx(Vector2.ZERO), "摇杆死区与模拟层不一致")
	hud._apply_joystick_delta(Vector2(50.0, -50.0))
	_check(hud.move_vector.is_equal_approx(Vector2(0.7071068, -0.7071068)), "摇杆斜向没有归一化")
	hud._apply_joystick_delta(Vector2(200.0, 0.0))
	_check(hud.move_vector.is_equal_approx(Vector2.RIGHT), "摇杆越界后方向错误")
	hud.set_enabled(false)
	_check(hud.move_vector.is_equal_approx(Vector2.ZERO), "HUD 禁用后仍保留摇杆输入")
	hud.free()


func _test_low_fps_interpolation() -> void:
	var sim := _sim()
	_put(sim, Vector2(10.0, 20.0))
	sim.set_move_vec(Vector2.RIGHT)
	for i in range(12):
		sim.tick()
	sim.interp_alpha = 0.0
	var frame_acc := 0.0
	var frame_dt := 1.0 / 15.0
	var step_dt := float(sim.tuning.get("fixed_dt", 1.0 / 60.0))
	var previous := sim.render_position(sim.player)
	var expected := float(sim.tuning.get("move_speed", 5.2)) * frame_dt
	var max_error := 0.0
	var monotonic := true
	for frame_index in range(8):
		frame_acc += frame_dt
		var steps := 0
		while frame_acc >= step_dt and steps < 6:
			frame_acc -= step_dt
			steps += 1
			sim.tick()
		sim.interp_alpha = clampf(frame_acc / step_dt, 0.0, 1.0)
		var current := sim.render_position(sim.player)
		if frame_index > 0:
			var distance := current.distance_to(previous)
			max_error = maxf(max_error, absf(distance - expected))
			monotonic = monotonic and current.x > previous.x
		previous = current
	print("MOVE_15FPS max_error=%.6f monotonic=%s" % [max_error, str(monotonic)])
	_check(max_error < 0.005, "15fps 下渲染位移不等距")
	_check(monotonic, "15fps 下渲染位置发生回跳")
