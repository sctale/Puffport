extends SceneTree

# 固定种子的无头玩法回归：机器人沿地图 waypoint 从码头到核心再返航，持续射击并处理满包。
# 验收 token：SIM_OK runs=N

const RUNS := 20
const MIN_SUCCESS := 12


func _init() -> void:
	var success_count := 0
	var reasons: Dictionary = {}
	for run_index in RUNS:
		var seed_value := 8100 + run_index
		var outcome := _run_once(seed_value)
		if bool(outcome["ok"]):
			success_count += 1
		else:
			reasons[str(outcome["reason"])] = int(reasons.get(str(outcome["reason"]), 0)) + 1
		print("SIM_RUN seed=%d state=%s reason=%s score=%d kills=%d time=%.1f shields=%d repairs=%d damage=%d hash=%s" % [
			seed_value, outcome["state"], outcome["reason"], outcome["score"], outcome["kills"], outcome["time"],
			outcome["shields"], outcome["repairs"], outcome["damage_taken"], outcome["hash"]
		])
	if success_count >= MIN_SUCCESS:
		print("SIM_OK runs=%d success=%d" % [RUNS, success_count])
		quit(0)
	else:
		print("SIM_FAIL runs=%d success=%d reasons=%s" % [RUNS, success_count, str(reasons)])
		quit(1)


static func _run_once(seed_value: int) -> Dictionary:
	var loadout := PuffData.default_loadout()
	loadout["weapons"][0]["id"] = "rifle"
	loadout["weapons"][1]["id"] = "lmg"
	loadout["tool"] = "sonic"
	var sim := PuffRunSim.new(seed_value, loadout)
	# 真实生存回归：不注入无敌，护盾、受击无敌帧与修理包都按玩家规则运行。
	sim.set_fire(false)
	var max_ticks := 250 * 60
	var last_pos := Vector2(float(sim.player["x"]), float(sim.player["y"]))
	var stuck_ticks := 0
	var route_index := 0
	var had_core := false
	var repairs := 0
	for tick_index in max_ticks:
		if sim.state != "playing":
			break
		if sim.awaiting_choice:
			if sim.can_partner_take_pending():
				sim.resolve_pending("partner")
			else:
				sim.resolve_pending("swap")
		var has_core: bool = sim.inventory.has_core() or sim.partner_inventory.has_core()
		if has_core and not had_core:
			had_core = true
			route_index = 0
		var route: Array[Vector2] = sim.geometry.bot_route_gate if has_core else sim.geometry.bot_route_core
		var player_pos := Vector2(float(sim.player["x"]), float(sim.player["y"]))
		var gate: Dictionary = sim.level_data.get("return_gate", {})
		var gate_pos := Vector2(float(gate.get("x", 6.0)), float(gate.get("y", 8.0)))
		var at_gate := has_core and player_pos.distance_to(gate_pos) <= float(gate.get("radius", 2.2)) * 0.55
		var move := Vector2.ZERO
		if not at_gate:
			while route_index < route.size() and player_pos.distance_to(route[route_index]) < 0.7:
				route_index += 1
			var target_pos := gate_pos
			if not has_core:
				target_pos = Vector2(58.0, 41.0)
			if route_index < route.size():
				target_pos = route[route_index]
			var delta := target_pos - player_pos
			if delta.length() > 0.15:
				move = delta.normalized()
		var combat := _manual_combat_input(sim, move, player_pos, at_gate)
		move = combat["move"]
		sim.set_move_vec(move)
		sim.set_fire(bool(combat["fire"]))
		if sim.tool_cooldown <= 0.0:
			for enemy in sim.enemies:
				if bool(enemy["alive"]) and str(enemy["behavior"]) == "shield":
					if Vector2(float(enemy["x"]), float(enemy["y"])).distance_to(player_pos) < 4.5:
						sim.request_tool()
						break
		sim.tick()
		for ev in sim.drain_events():
			if str(ev.get("type", "")) == "repair":
				repairs += 1
		var now_pos := Vector2(float(sim.player["x"]), float(sim.player["y"]))
		if now_pos.distance_to(last_pos) < 0.0005 and float(sim.player["dash_time"]) <= 0.0:
			stuck_ticks += 1
			if stuck_ticks > 40 and not at_gate:
				sim.request_dash()
				stuck_ticks = 0
		else:
			stuck_ticks = 0
		last_pos = now_pos
	var ok := str(sim.state) == "success"
	return {
		"ok": ok,
		"state": sim.state,
		"reason": sim.finish_reason,
		"x": float(sim.player["x"]),
		"y": float(sim.player["y"]),
		"time": float(sim.time_left),
		"shields": int(sim.player["shields"]),
		"repairs": repairs,
		"damage_taken": sim.damage_taken,
		"score": int(sim.result.get("score", 0)),
		"kills": sim.kills,
		"hash": sim.snapshot_hash()
	}


static func _manual_combat_input(sim: PuffRunSim, route_move: Vector2, player_pos: Vector2, at_gate: bool) -> Dictionary:
	if at_gate:
		return {"move": Vector2.ZERO, "fire": false}
	var nearest: Dictionary = {}
	var nearest_distance := INF
	for enemy in sim.enemies:
		if not bool(enemy.get("alive", false)) or float(enemy.get("dying", 0.0)) > 0.0:
			continue
		var enemy_pos := Vector2(float(enemy["x"]), float(enemy["y"]))
		var distance := player_pos.distance_to(enemy_pos)
		if distance > 8.0 or distance >= nearest_distance:
			continue
		if not sim.geometry.has_line_of_sight(player_pos, enemy_pos, 0.2):
			continue
		nearest = enemy
		nearest_distance = distance
	if nearest.is_empty():
		return {"move": route_move, "fire": false}
	var to_enemy := Vector2(float(nearest["x"]), float(nearest["y"])) - player_pos
	# 测试 bot 通过走向敌人来手动改变瞄准方向，进入射程后停步保持最后朝向。
	if nearest_distance > 2.5:
		return {"move": to_enemy.normalized(), "fire": true}
	var aim_dir := Vector2(cos(float(sim.player.get("aim_angle", 0.0))), sin(float(sim.player.get("aim_angle", 0.0))))
	if aim_dir.dot(to_enemy.normalized()) < 0.98:
		return {"move": to_enemy.normalized(), "fire": false}
	return {"move": Vector2.ZERO, "fire": true}
