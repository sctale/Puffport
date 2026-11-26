extends SceneTree

# 固定种子的无头玩法回归：机器人一路向右、按需跳跃、持续射击并处理满包。
# 验收 token：SIM_OK runs=N

const RUNS := 20


func _init() -> void:
	var failures: Array[String] = []
	for run_index in RUNS:
		var seed_value := 8100 + run_index
		var outcome := _run_once(seed_value)
		if not outcome["ok"]:
			failures.append("seed=%d reason=%s x=%.2f time=%.1f shields=%d" % [
				seed_value, outcome["reason"], outcome["x"], outcome["time"], outcome["shields"]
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
	var last_x := float(sim.player["x"])
	var stuck_ticks := 0
	for tick_index in max_ticks:
		if sim.state != "playing":
			break
		if sim.awaiting_choice:
			if sim.can_partner_take_pending():
				sim.resolve_pending("partner")
			else:
				sim.resolve_pending("swap")
		var target := _aim_target(sim)
		var stop_range := float(sim.current_stats().get("range", 10.0)) * 0.78
		var gate: Dictionary = sim.level_data.get("return_gate", {})
		var has_core: bool = sim.inventory.has_core() or sim.partner_inventory.has_core()
		var at_gate := has_core and absf(float(sim.player["x"]) - float(gate.get("x", 999.0))) <= 1.05
		if not bool(sim.player["on_ground"]):
			sim.set_move(1.0)
		elif at_gate:
			sim.set_move(0.0)
		elif target.is_empty() or float(target.get("dist", 99.0)) > stop_range:
			sim.set_move(1.0)
			if bool(sim.player["on_ground"]):
				var feet := float(sim.player["y"]) - float(sim.tuning.get("player_height", 1.4)) * 0.5
				var edge := sim.geometry.next_gap_edge(float(sim.player["x"]), feet)
				if edge < INF and edge - float(sim.player["x"]) < 0.55:
					sim.request_jump()
		else:
			sim.set_move(0.0)
		sim.set_fire(true)
		if sim.tool_cooldown <= 0.0:
			for enemy in sim.enemies:
				if bool(enemy["alive"]) and str(enemy["behavior"]) == "shield":
					if Vector2(float(enemy["x"]), float(enemy["y"])).distance_to(Vector2(float(sim.player["x"]), float(sim.player["y"]))) < 4.5:
						sim.request_tool()
						break
		sim.tick()
		sim.drain_events()
		if absf(float(sim.player["x"]) - last_x) < 0.0005:
			stuck_ticks += 1
			if stuck_ticks > 45 and bool(sim.player["on_ground"]) and not at_gate and target.is_empty():
				sim.request_jump()
				stuck_ticks = 0
		else:
			stuck_ticks = 0
		last_x = float(sim.player["x"])
	var ok := str(sim.state) == "success"
	return {
		"ok": ok,
		"state": sim.state,
		"reason": sim.finish_reason,
		"x": float(sim.player["x"]),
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
