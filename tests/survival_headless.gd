extends SceneTree

# 真实生存回归：复用 SIM bot，但不注入无敌，并验证满护盾的连续受击预算。
# 验收 token：SURVIVE_OK runs=N success=M hard_cover_s=%.1f

const SimBot = preload("res://tests/sim_headless.gd")
const RUNS := 20
const MIN_SUCCESS := 12


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var success_count := 0
	var reasons: Dictionary = {}
	for run_index in RUNS:
		var seed_value := 8100 + run_index
		var outcome := SimBot._run_once(seed_value)
		if bool(outcome["ok"]):
			success_count += 1
		else:
			reasons[str(outcome["reason"])] = int(reasons.get(str(outcome["reason"]), 0)) + 1
		print("SURVIVE_RUN seed=%d state=%s reason=%s shields_left=%d repairs=%d damage_taken=%d" % [
			seed_value, outcome["state"], outcome["reason"], outcome["shields"],
			outcome["repairs"], outcome["damage_taken"]
		])
	var hard_cover := _test_full_shield_budget()
	var budget_ok := hard_cover >= _hard_cover_budget() - 0.15
	if success_count >= MIN_SUCCESS and budget_ok:
		print("SURVIVE_OK runs=%d success=%d hard_cover_s=%.2f budget_s=%.2f" % [RUNS, success_count, hard_cover, _hard_cover_budget()])
		quit(0)
	else:
		print("SURVIVE_FAIL runs=%d success=%d reasons=%s hard_cover_s=%.2f budget_s=%.2f" % [RUNS, success_count, str(reasons), hard_cover, _hard_cover_budget()])
		quit(1)


func _hard_cover_budget() -> float:
	# 连续挨打的最短死亡时间 = (护盾格数 - 1) × 受击无敌帧；第一下发生在 t=0。
	var shields := int(PuffData.tuning().get("shields", 6))
	var invuln := float(PuffData.tuning().get("invuln", 1.35))
	return float(maxi(0, shields - 1)) * invuln


func _test_full_shield_budget() -> float:
	var sim := PuffRunSim.new(8500, PuffData.default_loadout())
	for enemy in sim.enemies:
		enemy["alive"] = false
		enemy["health"] = 0.0
	var starting_shields := int(PuffData.tuning().get("shields", 6))
	if int(sim.player["shields"]) != starting_shields:
		push_error("满护盾硬吃用例要求 %d 格护盾，实际 %d" % [starting_shields, int(sim.player["shields"])])
		return 0.0
	for tick_index in 1200:
		if sim.state != "playing":
			break
		if float(sim.player["invuln"]) <= 0.0:
			var source := Vector2(float(sim.player["x"]) + 1.0, float(sim.player["y"]))
			sim._damage_player(1, source)
		sim.tick()
	print("SURVIVE_HARD_COVER shields=%d survived_s=%.2f budget_s=%.2f damage_taken=%d" % [starting_shields, float(sim.elapsed), _hard_cover_budget(), sim.damage_taken])
	return float(sim.elapsed)
