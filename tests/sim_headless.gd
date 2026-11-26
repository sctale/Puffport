extends SceneTree

# 固定种子的无头玩法回归：机器人沿地图 waypoint 从码头到核心再返航，持续射击并处理满包。
# 验收 token：SIM_OK runs=N

const RUNS := 20


func _init() -> void:
	var failures: Array[String] = []
	for run_index in RUNS:
		var seed_value := 8100 + run_index
		var outcome := _run_once(seed_value)
		if not outcome["ok"]:
			failures.append("seed=%d reason=%s x=%.2f y=%.2f time=%.1f shields=%d" % [
				seed_value, outcome["reason"], outcome["x"], outcome["y"], outcome["time"], outcome["shields"]
			])
		else:
			print("SIM_RUN seed=%d state=%s score=%d kills=%d time=%.1f hash=%s" % [
				seed_value, outcome["state"], outcome["score"], outcome["kills"], outcome["time"], outcome["hash"]
			])
	if failures.is_empty():
		print("SIM_OK runs=%d" % RUNS)
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		print("SIM_FAIL runs=%d failures=%d" % [RUNS, failures.size()])
		quit(1)


func _run_once(seed_value: int) -> Dictionary:
	var loadout := PuffData.default_loadout()
	loadout["weapons"][0]["id"] = "rifle"
	loadout["weapons"][1]["id"] = "lmg"
	loadout["tool"] = "sonic"
	var sim := PuffRunSim.new(seed_value, loadout)
	sim.set_fire(true)
	var max_ticks := 250 * 60
	var last_pos := Vector2(float(sim.player["x"]), float(sim.player["y"]))
	var stuck_ticks := 0
	var route_index := 0
	var had_core := false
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
		sim.set_move_vec(move)
		sim.set_fire(true)
		if sim.tool_cooldown <= 0.0:
			for enemy in sim.enemies:
				if bool(enemy["alive"]) and str(enemy["behavior"]) == "shield":
					if Vector2(float(enemy["x"]), float(enemy["y"])).distance_to(player_pos) < 4.5:
						sim.request_tool()
						break
		sim.tick()
		sim.drain_events()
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
		"score": int(sim.result.get("score", 0)),
		"kills": sim.kills,
		"hash": sim.snapshot_hash()
	}


func _aim_target(sim: PuffRunSim) -> Dictionary:
	var target_id := str(sim.player.get("aim_target", ""))
	if target_id == "":
		return {}
	var origin := Vector2(float(sim.player["x"]), float(sim.player["y"]))
	for enemy in sim.enemies:
		if str(enemy["id"]) == target_id and bool(enemy["alive"]):
			return {"enemy": enemy, "dist": origin.distance_to(Vector2(float(enemy["x"]), float(enemy["y"])))}
	return {}
