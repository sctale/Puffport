class_name PuffRunSim
extends RefCounted

# 固定步长、无 Node 依赖的玩法真值。表现层只读取状态和事件。
# 任何会影响战斗、碰撞、计时的逻辑都必须写在这里，view 不允许反向修改。

var tuning: Dictionary = {}
var level_data: Dictionary = {}
var geometry: PuffLevelGeometry
var loadout: PuffLoadout
var weapons: Dictionary = {}
var items: Dictionary = {}
var robots: Dictionary = {}
var tools: Dictionary = {}

var player: Dictionary = {}
var partner: Dictionary = {}
var enemies: Array[Dictionary] = []
var loot: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var ammo_drops: Array[Dictionary] = []

var inventory: PuffInventory
var partner_inventory: PuffInventory
var weapon_states: Array[Dictionary] = []
var current_weapon := 0
var switch_timer := 0.0
var tool_cooldown := 0.0
var partner_net_timer := 0.0
var nav_rebuild_timer := 0.0
var emergency_dry_time := 0.0

var state := "playing"
var finish_reason := ""
var time_left := 240.0
var elapsed := 0.0
var gate_hold := 0.0
var gate_blocked_shown := false
var gate_inside := false
var gate_reentry_pending := false
var pursuit_active := false
var pursuit_duration := 40.0
var pursuit_time := 0.0
var pursuit_low_announced := false

var input_move := 0.0
var input_move_y := 0.0
var input_vector := Vector2.ZERO
var input_strength := 0.0
var input_speed_scale := 1.0
var aim_override := Vector2.ZERO
var fire_hold_time := 0.0
# 与萌兽峡谷一致：逻辑位置和渲染位置分离，表现层只读取插值结果。
var interp_alpha := 0.0
var fire_held := false
var fire_pressed := false
var fire_released := false
var switch_requested := false
var tool_requested := false
var paused := false
var awaiting_choice := false
var pending_pickup: Dictionary = {}

var hints_shown: Dictionary = {}
var events: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var seed_value := 7070
var _next_projectile_uid := 1
var _next_dropped_loot_uid := 1

var kills := 0
var shots_fired := 0
var shots_hit := 0
var damage_taken := 0
var result: Dictionary = {}
var is_range := false


func _init(seed_override: int = -1, loadout_data: Dictionary = {}, level_id: String = "level_01", range_mode: bool = false) -> void:
	is_range = range_mode
	tuning = PuffData.tuning()
	level_data = PuffData.level(level_id)
	weapons = PuffData.weapons()
	items = PuffData.items()
	robots = PuffData.robots()
	tools = PuffData.tools()
	loadout = PuffLoadout.new(loadout_data, weapons, PuffData.modules(), tools)
	geometry = PuffLevelGeometry.new(level_data)
	seed_value = int(tuning.get("seed", 7070)) if seed_override < 0 else seed_override
	rng.seed = seed_value
	inventory = PuffInventory.new(int(tuning.get("bag_slots", 6)))
	partner_inventory = PuffInventory.new(int(tuning.get("partner_slots", 2)))
	_setup()


func _setup() -> void:
	time_left = float(tuning.get("run_time", 240.0))
	player = {
		"x": geometry.spawn.x,
		"y": geometry.spawn.y,
		"prev_x": geometry.spawn.x,
		"prev_y": geometry.spawn.y,
		"vx": 0.0,
		"vy": 0.0,
		"actual_speed": 0.0,
		"prev_actual_speed": 0.0,
		"walk_time": 0.0,
		"prev_walk_time": 0.0,
		"step_distance": 0.0,
		"facing": 1,
		"dir": Vector2(1.0, 0.0),
		"aim_angle": 0.0,
		"face_angle": 0.0,
		"dash_time": 0.0,
		"dash_cd": 0.0,
		"dash_dir": Vector2(1.0, 0.0),
		"on_ground": true,
		"shields": int(tuning.get("shields", 5)),
		"invuln": 0.0,
		"hit_flash": 0.0,
		"jump_buffer": 0.0,
		"coyote": 0.0,
		"last_safe": geometry.spawn,
		"knockback_timer": 0.0,
		"knockback_vx": 0.0,
		"knockback_vy": 0.0,
		"rescues": 0,
		"aim_target": "",
		"aim_x": geometry.spawn.x + 2.0,
		"aim_y": geometry.spawn.y + 0.2,
		"move_ratio": 0.0
	}
	partner = {
		"x": float(player["x"]) - 1.5,
		"y": float(player["y"]),
		"prev_x": float(player["x"]) - 1.5,
		"prev_y": float(player["y"]),
		"vx": 0.0,
		"vy": 0.0,
		"bob": 0.0,
		"auto_net_ready": true
	}
	for raw in level_data.get("loot", []):
		var entry: Dictionary = raw.duplicate(true)
		var template: Dictionary = items.get(str(entry.get("item", "")), {}).duplicate(true)
		if template.is_empty():
			continue
		entry["template"] = template
		entry["alive"] = true
		entry["ignored"] = false
		loot.append(entry)
	for raw in level_data.get("enemies", []):
		var template: Dictionary = robots.get(str(raw.get("type", "")), {})
		if template.is_empty():
			continue
		var elite := bool(raw.get("elite", false))
		var elite_health := float(tuning.get("elite_health_mult", 1.35)) if elite else 1.0
		var elite_speed := float(tuning.get("elite_speed_mult", 1.05)) if elite else 1.0
		var elite_interval := float(tuning.get("elite_interval_mult", 1.0)) if elite else 1.0
		var enemy := {
			"id": str(raw.get("id", "enemy")),
			"type": str(raw.get("type", "")),
			"name": str(template.get("name", "机器人")),
			"elite": elite,
			"x": float(raw.get("x", 0.0)),
			"y": float(raw.get("y", 0.0)),
			"prev_x": float(raw.get("x", 0.0)),
			"prev_y": float(raw.get("y", 0.0)),
			"base_y": float(raw.get("y", 0.0)),
			"facing": -1,
			"health": float(template.get("health", 1.0)) * elite_health,
			"max_health": float(template.get("health", 1.0)) * elite_health,
			"width": float(template.get("width", 0.8)),
			"height": float(template.get("height", 1.0)),
			"depth": float(template.get("depth", 0.6)),
			"speed": float(template.get("speed", 1.0)) * elite_speed,
			"behavior": str(template.get("behavior", "charger")),
			"detect_range": float(template.get("detect_range", 8.0)),
			"attack_range": float(template.get("attack_range", 1.2)),
			"attack_interval": float(template.get("attack_interval", 1.5)) * elite_interval,
			"damage": int(template.get("damage", 1)),
			"ammo_drop": int(template.get("ammo_drop", 3)),
			"color": str(template.get("color", "#F28C7A")),
			"accent": "#FFD166" if elite else str(template.get("accent", "#FFD166")),
			"patrol_center": float(raw.get("x", 0.0)),
			"patrol_center_y": float(raw.get("y", 0.0)),
			"patrol_range": float(raw.get("patrol", 2.0)),
			"patrol_max_y": float(raw.get("patrol_max_y", INF)),
			"face_angle": 0.0,
			"alive": true,
			"dying": 0.0,
			"stun": 0.0,
			"hit_flash": 0.0,
			"attack_cd": float(rng.randf_range(0.2, 1.0)),
			"shield_broken": 0.0,
			"shield_reduction": float(template.get("shield_reduction", 0.0)),
			"shield_angle": 0.0,
			"hover": float(template.get("hover", 0.0)),
			"actual_speed": 0.0,
			"prev_actual_speed": 0.0,
			"walk_time": 0.0,
			"prev_walk_time": 0.0,
			"anim_phase": float(rng.randf_range(0.0, TAU)),
			"last_damage": 0,
			"respawn": 0.0,
			"alerted": false,
			"alert_memory": 0.0,
			"threat": false
		}
		enemies.append(enemy)
	for i in 2:
		var stats := loadout.effective_weapon(i)
		var starting_reserve := int(stats.get("reserve", 0))
		if is_range and starting_reserve >= 0:
			starting_reserve = 999
		weapon_states.append({
			"id": str(stats["id"]),
			"stats": stats,
			"mag": int(stats.get("mag", 1)),
			"reserve": starting_reserve,
			"cooldown": 0.0,
			"reload_left": 0.0,
			"charge": 0.0
		})
	partner_net_timer = float(tuning.get("partner_interval", 15.0))
	tool_cooldown = 0.0
	player["on_ground"] = true


func tick() -> void:
	if state != "playing" or paused:
		fire_pressed = false
		fire_released = false
		switch_requested = false
		tool_requested = false
		return
	if awaiting_choice:
		# 满包面板只冻结操作输入；世界时钟、敌人、弹丸与追逐压力继续推进。
		input_vector = Vector2.ZERO
		input_move = 0.0
		input_move_y = 0.0
		fire_held = false
		fire_pressed = false
		fire_released = false
		fire_hold_time = 0.0
		switch_requested = false
		tool_requested = false
	# 每个固定步先保存旧位置；渲染帧再在前后位置之间插值。
	player["prev_x"] = float(player["x"])
	player["prev_y"] = float(player["y"])
	player["prev_actual_speed"] = float(player.get("actual_speed", 0.0))
	player["prev_walk_time"] = float(player.get("walk_time", 0.0))
	partner["prev_x"] = float(partner["x"])
	partner["prev_y"] = float(partner["y"])
	for enemy in enemies:
		enemy["prev_x"] = float(enemy["x"])
		enemy["prev_y"] = float(enemy["y"])
		enemy["prev_actual_speed"] = float(enemy.get("actual_speed", 0.0))
		enemy["prev_walk_time"] = float(enemy.get("walk_time", 0.0))
	var dt := float(tuning.get("fixed_dt", 0.0166666667))
	elapsed += dt
	if fire_held:
		fire_hold_time += dt
	if not is_range:
		time_left = maxf(0.0, time_left - dt)
	player["invuln"] = maxf(0.0, float(player["invuln"]) - dt)
	player["hit_flash"] = maxf(0.0, float(player["hit_flash"]) - dt)
	player["jump_buffer"] = maxf(0.0, float(player["jump_buffer"]) - dt)
	player["coyote"] = maxf(0.0, float(player["coyote"]) - dt)
	for weapon_state in weapon_states:
		weapon_state["cooldown"] = maxf(0.0, float(weapon_state["cooldown"]) - dt)
		if float(weapon_state["reload_left"]) > 0.0:
			weapon_state["reload_left"] = maxf(0.0, float(weapon_state["reload_left"]) - dt)
			if float(weapon_state["reload_left"]) <= 0.0:
				_finish_reload(weapon_state)
	tool_cooldown = maxf(0.0, tool_cooldown - dt)
	switch_timer = maxf(0.0, switch_timer - dt)
	partner_net_timer = maxf(0.0, partner_net_timer - dt)
	_update_emergency_ammo(dt)
	player["dash_time"] = maxf(0.0, float(player["dash_time"]) - dt)
	player["dash_cd"] = maxf(0.0, float(player["dash_cd"]) - dt)

	_update_player(dt)
	_update_partner(dt)
	if switch_requested:
		_switch_weapon()
	if tool_requested:
		_use_tool()
	_update_weapon(dt)
	_update_projectiles(dt)
	_update_enemies(dt)
	_update_ammo_drops(dt)
	if not is_range:
		_update_loot()
		_update_gate(dt)
		_update_hints()
		_update_pursuit(dt)
		_check_failure()
	_leave_phase_inputs()


func _leave_phase_inputs() -> void:
	fire_pressed = false
	fire_released = false
	switch_requested = false
	tool_requested = false


func render_position(entity: Dictionary) -> Vector2:
	var alpha := clampf(interp_alpha, 0.0, 1.0)
	var previous := Vector2(float(entity.get("prev_x", entity["x"])), float(entity.get("prev_y", entity["y"])))
	var current := Vector2(float(entity["x"]), float(entity["y"]))
	return previous.lerp(current, alpha)


func render_scalar(entity: Dictionary, key: String) -> float:
	var alpha := clampf(interp_alpha, 0.0, 1.0)
	return lerpf(float(entity.get("prev_" + key, entity.get(key, 0.0))), float(entity.get(key, 0.0)), alpha)


func sync_render_position(entity: Dictionary) -> void:
	# 复活、关卡重置等真实瞬移必须同步前后位置，不能画出一道拖影。
	entity["prev_x"] = float(entity["x"])
	entity["prev_y"] = float(entity["y"])


func set_move(value: float, vertical: float = 0.0) -> void:
	set_move_vec(Vector2(value, vertical))


func set_move_vec(value: Vector2) -> void:
	if state != "playing" or paused or awaiting_choice:
		_clear_move_input()
		return
	var length := value.length()
	if length <= 0.000001:
		_clear_move_input()
		return
	_set_move_input(value / length, length, 1.0)


func set_move_screen(screen_vec: Vector2, vertical_scale: float) -> void:
	# 触屏/键盘：屏幕向量先按相机 pitch 反投影到地面，再补偿屏幕速度，
	# 让 45° 摇杆在屏幕上也是 45°，上下与左右看起来一样快。
	if state != "playing" or paused or awaiting_choice:
		_clear_move_input()
		return
	var strength := screen_vec.length()
	if strength <= 0.000001:
		_clear_move_input()
		return
	var vertical := maxf(0.2, vertical_scale)
	var world := Vector2(screen_vec.x, screen_vec.y / vertical)
	var direction := world.normalized()
	var projected := Vector2(direction.x, direction.y * vertical).length()
	var speed_scale := 1.0 / maxf(0.2, projected)
	_set_move_input(direction, strength, clampf(speed_scale, 1.0, 1.55))


func _set_move_input(direction: Vector2, strength: float, speed_scale: float) -> void:
	var deadzone := float(tuning.get("move_input_deadzone", 0.12))
	if strength <= deadzone or direction.length_squared() <= 0.000001:
		_clear_move_input()
		return
	var magnitude := clampf((strength - deadzone) / maxf(0.0001, 1.0 - deadzone), 0.0, 1.0)
	input_vector = direction.normalized()
	input_strength = magnitude
	input_speed_scale = maxf(1.0, speed_scale)
	input_move = input_vector.x
	input_move_y = input_vector.y


func _clear_move_input() -> void:
	input_vector = Vector2.ZERO
	input_strength = 0.0
	input_speed_scale = 1.0
	input_move = 0.0
	input_move_y = 0.0


func set_fire(held: bool) -> void:
	if state != "playing" or paused or awaiting_choice:
		fire_held = false
		fire_pressed = false
		fire_released = false
		fire_hold_time = 0.0
		return
	if held and not fire_held:
		fire_pressed = true
		fire_hold_time = 0.0
	if not held and fire_held:
		fire_released = true
		fire_hold_time = 0.0
	fire_held = held


func set_aim_override(value: Vector2) -> void:
	# 只在按住开火拖动时生效；零向量表示回到“移动/最后朝向”的手动瞄准。
	aim_override = value.normalized() if value.length() > 0.08 else Vector2.ZERO


func request_jump() -> void:
	request_dash()


func request_dash() -> void:
	if state != "playing" or paused or awaiting_choice:
		return
	if float(player["dash_cd"]) > 0.0:
		return
	var dir := input_vector
	if dir.length_squared() < 0.04:
		dir = Vector2(float(player["dir"].x), float(player["dir"].y))
	if dir.length_squared() < 0.001:
		dir = Vector2(float(player["facing"]), 0.0)
	player["dash_dir"] = dir.normalized()
	player["dash_time"] = float(tuning.get("dash_time", 0.16))
	player["dash_cd"] = float(tuning.get("dash_cooldown", 1.1))
	events.append({"type": "dash", "x": float(player["x"]), "y": float(player["y"]), "dir": player["dash_dir"]})


func request_switch() -> void:
	if state != "playing" or paused or awaiting_choice:
		return
	switch_requested = true


func request_tool() -> void:
	if state != "playing" or paused or awaiting_choice:
		return
	tool_requested = true


func request_reload() -> void:
	if state == "playing" and not paused and not awaiting_choice:
		_start_reload(_current_state())


func _player_rect(pos: Vector2 = Vector2(NAN, NAN)) -> Rect2:
	var p := Vector2(float(player["x"]), float(player["y"])) if is_nan(pos.x) else pos
	var w := float(tuning.get("player_width", 0.62))
	var h := float(tuning.get("player_depth", 0.52))
	return Rect2(p.x - w * 0.5, p.y - h * 0.5, w, h)


func _enemy_rect(enemy: Dictionary, expand: float = 0.0) -> Rect2:
	var w := float(enemy["width"]) + expand * 2.0
	# height 是模型竖直高度；地面碰撞只使用独立的平面 depth。
	var h := float(enemy.get("depth", 0.6)) + expand * 2.0
	return Rect2(float(enemy["x"]) - w * 0.5, float(enemy["y"]) - h * 0.5, w, h)


func _update_emergency_ammo(dt: float) -> void:
	if is_range or state != "playing":
		return
	var all_dry := true
	for weapon_state in weapon_states:
		if int(weapon_state["mag"]) > 0 or int(weapon_state["reserve"]) > 0:
			all_dry = false
			break
	if not all_dry:
		emergency_dry_time = 0.0
		return
	emergency_dry_time += dt
	if emergency_dry_time < float(tuning.get("emergency_ammo_delay", 5.0)):
		return
	emergency_dry_time = 0.0
	var current := _current_state()
	var mag_size := maxi(1, int(current["stats"].get("mag", 1)))
	var amount := maxi(1, int(ceil(float(mag_size) * float(tuning.get("emergency_ammo_ratio", 0.35)))))
	current["mag"] = mini(mag_size, int(current["mag"]) + amount)
	events.append({"type": "emergency_ammo", "amount": amount, "slot": current_weapon})


func _update_player(dt: float) -> void:
	var speed := float(tuning.get("move_speed", 5.6))
	var move_ratio := clampf(input_strength, 0.0, 1.0)
	player["move_ratio"] = move_ratio
	var direction := input_vector if move_ratio > 0.001 else Vector2.ZERO
	if move_ratio > 0.02:
		player["dir"] = direction
		player["facing"] = 1 if direction.x >= 0.0 else -1
	var speed_factor := 0.0
	if move_ratio > 0.001:
		var floor_factor := float(tuning.get("move_curve_floor", 0.25))
		speed_factor = floor_factor + (1.0 - floor_factor) * pow(move_ratio, 1.1)
	var target_velocity := direction * speed * speed_factor * input_speed_scale
	# 起步/停下/转向用有限加速度；贴墙的受阻轴仍在下面立即归零。
	var current := Vector2(float(player["vx"]), float(player["vy"]))
	var rate := float(tuning.get("move_decel", 75.0)) if target_velocity.length_squared() < current.length_squared() else float(tuning.get("move_accel", 55.0))
	player["vx"] = move_toward(current.x, target_velocity.x, rate * dt)
	player["vy"] = move_toward(current.y, target_velocity.y, rate * dt)
	var dash_time := float(player["dash_time"])
	if dash_time > 0.0:
		var dash_dir: Vector2 = player["dash_dir"]
		player["vx"] = dash_dir.x * float(tuning.get("dash_speed", 12.0))
		player["vy"] = dash_dir.y * float(tuning.get("dash_speed", 12.0))
		player["dir"] = dash_dir
	if float(player["knockback_timer"]) > 0.0:
		player["knockback_timer"] = maxf(0.0, float(player["knockback_timer"]) - dt)
		player["vx"] = float(player["knockback_vx"])
		player["vy"] = float(player["knockback_vy"])
		player["knockback_vx"] = move_toward(float(player["knockback_vx"]), 0.0, 18.0 * dt)
		player["knockback_vy"] = move_toward(float(player["knockback_vy"]), 0.0, 18.0 * dt)
	var delta := Vector2(float(player["vx"]), float(player["vy"])) * dt
	var actual := geometry.resolve_rect_move(_player_rect(), delta, 0.0)
	# 碰撞只阻挡对应轴；把受阻速度同步归零，避免贴墙后缓存爆冲、转向发黏。
	if absf(actual.x - delta.x) > 0.000001:
		player["vx"] = 0.0
	if absf(actual.y - delta.y) > 0.000001:
		player["vy"] = 0.0
	player["x"] = float(player["x"]) + actual.x
	player["y"] = float(player["y"]) + actual.y
	player["actual_speed"] = actual.length() / maxf(0.001, dt)
	player["walk_time"] = float(player.get("walk_time", 0.0)) + actual.length() * float(tuning.get("gait_distance_scale", 1.85))
	player["step_distance"] = float(player.get("step_distance", 0.0)) + actual.length()
	var footstep_distance := float(tuning.get("footstep_distance", 1.35))
	if float(player["step_distance"]) >= footstep_distance:
		player["step_distance"] = fmod(float(player["step_distance"]), footstep_distance)
		events.append({"type": "footstep", "position": Vector2(float(player["x"]), float(player["y"]))})
	player["on_ground"] = true
	player["last_safe"] = Vector2(float(player["x"]), float(player["y"]))
	_update_aim()


func _rescue_player() -> void:
	# 旧关卡的重生入口保留为空壳；俯视地图没有坠落。
	pass


func _update_partner(dt: float) -> void:
	var dir := Vector2(float(player["dir"].x), float(player["dir"].y))
	if dir.length_squared() < 0.01:
		dir = Vector2(float(player["facing"]), 0.0)
	dir = dir.normalized()
	var target_x := float(player["x"]) - dir.x * 1.15 + dir.y * 0.55
	var target_y := float(player["y"]) - dir.y * 1.15 - dir.x * 0.55
	var spring := 1.0 - exp(-7.5 * dt)
	var follow_pos := Vector2(float(partner["x"]), float(partner["y"]))
	var follow_delta := (Vector2(target_x, target_y) - follow_pos) * spring
	var half_w := float(tuning.get("partner_width", 0.42)) * 0.5
	var half_h := float(tuning.get("partner_depth", 0.42)) * 0.5
	var follow_rect := Rect2(follow_pos - Vector2(half_w, half_h), Vector2(half_w, half_h) * 2.0)
	var actual := geometry.resolve_rect_move(follow_rect, follow_delta, 0.0)
	partner["x"] = follow_pos.x + actual.x
	partner["y"] = follow_pos.y + actual.y
	partner["bob"] = float(partner["bob"]) + dt
	if partner_net_timer <= 0.0:
		partner_net_timer = float(tuning.get("partner_interval", 15.0))
		var best: Dictionary = {}
		var best_d := INF
		for enemy in enemies:
			if not bool(enemy["alive"]) or float(enemy["dying"]) > 0.0:
				continue
			var enemy_pos := Vector2(float(enemy["x"]), float(enemy["y"]))
			var d := enemy_pos.distance_to(Vector2(float(player["x"]), float(player["y"])))
			var partner_pos := Vector2(float(partner["x"]), float(partner["y"]))
			if d < float(tuning.get("partner_net_range", 2.5)) and d < best_d \
				and geometry.has_line_of_sight(partner_pos, enemy_pos, 0.2) \
				and geometry.has_line_of_sight(Vector2(float(player["x"]), float(player["y"])), enemy_pos, 0.2):
				best = enemy
				best_d = d
		if not best.is_empty():
			best["stun"] = maxf(float(best["stun"]), float(tuning.get("partner_net_stun", 4.0)))
			events.append({"type": "partner_net", "x": float(best["x"]), "y": float(best["y"]), "target": str(best["id"])})


func _update_aim() -> void:
	var origin := Vector2(float(player["x"]), float(player["y"]))
	var moving := input_strength > 0.02
	var base_direction := aim_override if aim_override.length_squared() > 0.001 else (input_vector if moving else Vector2(float(player["dir"].x), float(player["dir"].y)))
	if base_direction.length_squared() < 0.001:
		base_direction = Vector2(float(player["facing"]), 0.0)
	base_direction = base_direction.normalized()
	# 前方 30° 扇形自动锁定：只锁定基准朝向前方 ±15°、12 m 内、有视线的最近机器人。
	var target := _find_auto_target(origin, base_direction)
	var direction := base_direction
	if not target.is_empty():
		var target_pos := Vector2(float(target["x"]), float(target["y"]))
		direction = (target_pos - origin).normalized()
		player["aim_target"] = str(target["id"])
		player["aim_x"] = target_pos.x
		player["aim_y"] = target_pos.y
	else:
		player["aim_target"] = ""
		player["aim_x"] = origin.x + base_direction.x * float(tuning.get("manual_aim_distance", 12.0))
		player["aim_y"] = origin.y + base_direction.y * float(tuning.get("manual_aim_distance", 12.0))
	player["aim_angle"] = atan2(direction.y, direction.x)
	player["face_angle"] = float(player["aim_angle"])
	player["facing"] = 1 if direction.x >= 0.0 else -1


func _find_auto_target(origin: Vector2, base_direction: Vector2) -> Dictionary:
	var cone_half := deg_to_rad(float(tuning.get("auto_aim_cone_deg", 30.0)) * 0.5)
	var max_range := float(tuning.get("auto_aim_range", 12.0))
	var best: Dictionary = {}
	var best_distance := max_range
	for enemy in enemies:
		if not bool(enemy["alive"]) or float(enemy["dying"]) > 0.0:
			continue
		var ep := Vector2(float(enemy["x"]), float(enemy["y"]))
		var to_enemy := ep - origin
		var distance := to_enemy.length()
		if distance < 0.01 or distance > best_distance:
			continue
		if absf(base_direction.angle_to(to_enemy / distance)) > cone_half:
			continue
		if not geometry.has_line_of_sight(origin, ep, 0.5):
			continue
		best = enemy
		best_distance = distance
	return best


func _aim_origin() -> Vector2:
	return Vector2(float(player["x"]), float(player["y"]))


func _aim_direction() -> Vector2:
	var target := Vector2(float(player["aim_x"]), float(player["aim_y"]))
	var dir := target - _aim_origin()
	if dir.length_squared() < 0.0001:
		return Vector2(float(player["facing"]), 0.0)
	return dir.normalized()


func _switch_weapon() -> void:
	current_weapon = 1 - current_weapon
	switch_timer = float(tuning.get("weapon_switch_time", 0.22))
	for weapon_state in weapon_states:
		weapon_state["charge"] = 0.0
	events.append({"type": "weapon_switch", "slot": current_weapon, "id": str(weapon_states[current_weapon]["id"])})


func _current_state() -> Dictionary:
	return weapon_states[current_weapon]


func _start_reload(weapon_state: Dictionary) -> void:
	var stats: Dictionary = weapon_state["stats"]
	var mag_size := int(stats.get("mag", 1))
	var reserve := int(weapon_state["reserve"])
	if int(weapon_state["mag"]) >= mag_size or reserve == 0 or float(weapon_state["reload_left"]) > 0.0:
		return
	weapon_state["reload_left"] = float(stats.get("reload", 1.0))
	events.append({"type": "reload_start", "slot": weapon_states.find(weapon_state), "duration": float(stats.get("reload", 1.0))})


func _finish_reload(weapon_state: Dictionary) -> void:
	var stats: Dictionary = weapon_state["stats"]
	var mag_size := int(stats.get("mag", 1))
	var missing := mag_size - int(weapon_state["mag"])
	if missing <= 0:
		return
	var reserve := int(weapon_state["reserve"])
	if reserve < 0:
		weapon_state["mag"] = mag_size
	else:
		var take := mini(missing, reserve)
		weapon_state["mag"] = int(weapon_state["mag"]) + take
		weapon_state["reserve"] = reserve - take
	events.append({"type": "reload_end", "slot": weapon_states.find(weapon_state)})


func _update_weapon(dt: float) -> void:
	if awaiting_choice:
		return
	var weapon_state := _current_state()
	var stats: Dictionary = weapon_state["stats"]
	var slot := current_weapon
	if switch_timer > 0.0:
		return
	var charge_time := float(stats.get("charge", 0.0))
	if charge_time > 0.0:
		# 蓄力松手也必须遵守射击冷却，不能靠连点绕过 fire_interval。
		if float(weapon_state["cooldown"]) > 0.0:
			weapon_state["charge"] = 0.0
			return
		if fire_held and float(weapon_state["reload_left"]) <= 0.0:
			weapon_state["charge"] = minf(1.0, float(weapon_state["charge"]) + dt / charge_time)
			if fire_pressed:
				events.append({"type": "charge_start", "slot": slot, "weapon": str(stats.get("id", ""))})
		if fire_released:
			if float(weapon_state["mag"]) > 0 and float(weapon_state["reload_left"]) <= 0.0:
				_fire_weapon(weapon_state, slot, clampf(float(weapon_state["charge"]), 0.0, 1.0))
			weapon_state["charge"] = 0.0
		return
	var wants_fire := fire_held if bool(stats.get("auto", false)) else (fire_pressed or (fire_held and fire_hold_time >= float(tuning.get("semi_hold_delay", 0.22))))
	if not wants_fire:
		return
	if float(weapon_state["reload_left"]) > 0.0:
		return
	if int(weapon_state["mag"]) <= 0:
		_start_reload(weapon_state)
		if int(weapon_state["mag"]) <= 0:
			_try_auto_switch()
			if fire_pressed:
				events.append({"type": "dry_fire", "slot": slot})
		return
	if float(weapon_state["cooldown"]) > 0.0:
		return
	_fire_weapon(weapon_state, slot, 1.0)


func _try_auto_switch() -> void:
	var other := 1 - current_weapon
	var other_state: Dictionary = weapon_states[other]
	if int(other_state["mag"]) > 0 or int(other_state["reserve"]) != 0:
		current_weapon = other
		switch_timer = float(tuning.get("weapon_switch_time", 0.22))
		events.append({"type": "auto_switch", "slot": current_weapon, "id": str(other_state["id"])})


func _fire_weapon(weapon_state: Dictionary, slot: int, charge_ratio: float) -> void:
	var stats: Dictionary = weapon_state["stats"]
	weapon_state["mag"] = maxi(0, int(weapon_state["mag"]) - 1)
	weapon_state["cooldown"] = float(stats.get("fire_interval", 0.2))
	shots_fired += 1
	var moving := input_vector.length() > 0.12
	var spread := float(stats.get("spread_deg", 0.0))
	if moving:
		spread *= float(stats.get("move_spread_mult", 1.0)) * 1.25
	var min_charge_damage := float(stats.get("charge_min_damage_mult", 0.55))
	var max_charge_damage := float(stats.get("charge_max_damage_mult", 1.0))
	var damage := float(stats.get("damage", 1.0)) * lerpf(min_charge_damage, max_charge_damage, clampf(charge_ratio, 0.0, 1.0))
	var range_value := float(stats.get("range", 10.0))
	var pierce := int(stats.get("pierce", 0))
	var projectile := str(stats.get("projectile", "hitscan"))
	var aim := _aim_direction()
	var origin := _aim_origin() + aim * 0.32
	var traces: Array = []
	if projectile == "arc":
		var vel := aim * 10.0
		projectiles.append({
			"uid": _next_projectile_uid,
			"owner": "player",
			"pos": origin,
			"start": origin,
			"vel": vel,
			"gravity": 0.0,
			"age": 0.0,
			"duration": clampf(range_value / 10.0, 0.25, 0.8),
			"radius": 0.25,
			"aoe": float(stats.get("aoe", 2.0)),
			"damage": damage,
			"life": 2.5,
			"color": str(stats.get("color", "#82C4F4")),
			"kind": "grenade",
			"weapon": str(stats.get("id", ""))
		})
		_next_projectile_uid += 1
	else:
		var pellets := int(stats.get("pellets", 1))
		for pellet_index in pellets:
			var angle_jitter := deg_to_rad(rng.randf_range(-spread * 0.5, spread * 0.5))
			var dir := aim.rotated(angle_jitter)
			var end := origin + dir * range_value
			var wall_t := geometry.segment_block_t(origin, end, 0.5)
			if wall_t > 1.0:
				wall_t = 1.0
			var hits: Array[Dictionary] = []
			for enemy in enemies:
				if not bool(enemy["alive"]) or float(enemy["dying"]) > 0.0:
					continue
				var hit_t := geometry.segment_rect_t(origin, end, _enemy_rect(enemy, 0.08))
				if hit_t >= 0.0 and hit_t <= wall_t:
					hits.append({"t": hit_t, "enemy": enemy})
			hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))
			var applied := 0
			var end_t := wall_t
			for hit in hits:
				if applied > pierce:
					break
				var enemy: Dictionary = hit["enemy"]
				var dist_ratio := clampf((float(hit["t"]) * range_value) / maxf(0.1, range_value), 0.0, 1.0)
				var falloff := lerpf(1.0, 0.62, dist_ratio)
				var shield_forward := Vector2(cos(float(enemy.get("shield_angle", 0.0))), sin(float(enemy.get("shield_angle", 0.0))))
				var ignore_shield := bool(stats.get("shield_pierce", false))
				var shielded := not ignore_shield and bool(enemy["behavior"] == "shield" and float(enemy["shield_broken"]) <= 0.0 and dir.dot(shield_forward) < -0.15)
				var final_damage := damage * falloff
				if shielded:
					final_damage *= 1.0 - float(enemy["shield_reduction"])
				_damage_enemy(enemy, final_damage, origin + dir * (float(hit["t"]) * range_value), shielded, str(stats.get("id", "")), dir)
				applied += 1
				end_t = minf(end_t, float(hit["t"]))
			if applied == 0:
				end_t = wall_t
			elif pierce > 0 and applied > 1:
				end_t = maxf(float(hits[mini(applied - 1, hits.size() - 1)]["t"]), 0.0)
				end_t = minf(end_t, wall_t)
			traces.append({"from": origin, "to": origin + dir * range_value * end_t, "hit": applied > 0})
	if not traces.is_empty():
		var shot_hit := false
		for trace in traces:
			if bool(trace.get("hit", false)):
				shot_hit = true
				break
		if shot_hit:
			shots_hit += 1
		events.append({
			"type": "shot",
			"slot": slot,
			"weapon": str(stats.get("id", "")),
			"color": str(stats.get("color", "#FFD166")),
			"traces": traces,
			"recoil": float(stats.get("recoil", 1.0)),
			"charge": charge_ratio,
			"sfx": str(stats.get("sfx", "rifle"))
		})
	else:
		events.append({
			"type": "launch",
			"slot": slot,
			"weapon": str(stats.get("id", "")),
			"color": str(stats.get("color", "#82C4F4")),
			"recoil": float(stats.get("recoil", 1.0)),
			"position": origin,
			"sfx": str(stats.get("sfx", "launcher"))
		})
	if int(weapon_state["mag"]) <= 0:
		_start_reload(weapon_state)
		if int(weapon_state["mag"]) <= 0:
			_try_auto_switch()


func _damage_enemy(enemy: Dictionary, amount: float, point: Vector2, shielded: bool, weapon_id: String, direction: Vector2 = Vector2.ZERO) -> void:
	if not bool(enemy["alive"]) or float(enemy["dying"]) > 0.0:
		return
	enemy["health"] = float(enemy["health"]) - amount
	enemy["hit_flash"] = 0.09
	enemy["last_damage"] = int(round(amount))
	var core_hit := weapon_id == "marksman" and absf(float(enemy["y"]) - point.y) < 0.42
	events.append({
		"type": "hit",
		"enemy": str(enemy["id"]),
		"position": point,
		"damage": int(round(amount)),
		"shielded": shielded,
		"core": core_hit,
		"weapon": weapon_id,
		"dir": direction,
		"color": str(enemy["color"])
	})
	if float(enemy["health"]) <= 0.0:
		_kill_enemy(enemy)


func _kill_enemy(enemy: Dictionary) -> void:
	if not bool(enemy["alive"]):
		return
	enemy["alive"] = false
	enemy["dying"] = 0.8
	enemy["health"] = 0.0
	enemy["respawn"] = 2.0
	kills += 1
	events.append({
		"type": "enemy_down",
		"enemy": str(enemy["id"]),
		"position": Vector2(float(enemy["x"]), float(enemy["y"])),
		"color": str(enemy["color"]),
		"accent": str(enemy["accent"]),
		"behavior": str(enemy["behavior"])
	})
	if not is_range:
		var stats: Dictionary = _current_state()["stats"]
		# 击杀回补当前枪的备用弹药，回补量按弹匣比例；掉落量按机器人类型，不再由手持枪决定。
		var refill := maxi(1, int(round(float(stats.get("mag", 10)) * 0.06)))
		for weapon_state in weapon_states:
			var reserve := int(weapon_state["reserve"])
			if reserve >= 0:
				var cap := maxi(int(weapon_state["stats"].get("mag", 10)), 1) * 2
				weapon_state["reserve"] = mini(cap, reserve + refill)
		var drop_amount := int(enemy.get("ammo_drop", 3))
		if bool(enemy.get("elite", false)):
			drop_amount *= 2
		ammo_drops.append({"id": "ammo_%s_%d" % [str(enemy["id"]), kills], "x": float(enemy["x"]), "y": float(enemy["y"]), "amount": drop_amount, "alive": true, "bob": float(rng.randf_range(0.0, TAU)), "repair": false})
		if kills % 2 == 0:
			ammo_drops.append({"id": "repair_%s_%d" % [str(enemy["id"]), kills], "x": float(enemy["x"]), "y": float(enemy["y"]) + 0.2, "amount": 0, "alive": true, "bob": float(rng.randf_range(0.0, TAU)), "repair": true})


func _update_projectiles(dt: float) -> void:
	var remaining: Array[Dictionary] = []
	for projectile in projectiles:
		var previous := Vector2(projectile["pos"])
		var next := previous + Vector2(projectile["vel"]) * dt
		projectile["pos"] = next
		projectile["vel"] = Vector2(projectile["vel"]) + Vector2(0.0, -float(projectile["gravity"])) * dt
		projectile["life"] = float(projectile["life"]) - dt
		projectile["age"] = float(projectile.get("age", 0.0)) + dt
		var hit := false
		var hit_player := false
		var point := next
		if float(projectile["life"]) <= 0.0:
			hit = true
		# 榴弹与子弹都在墙面处停下，不能穿墙后在墙后爆炸。
		if geometry.segment_block_t(previous, next, 0.5) < 1.0:
			point = previous
			projectile["pos"] = previous
			hit = true
		elif geometry.point_blocked(point, 0.5):
			hit = true
		if not hit:
			if str(projectile["owner"]) == "player":
				for enemy in enemies:
					if bool(enemy["alive"]) and float(enemy["dying"]) <= 0.0 and _enemy_rect(enemy, 0.1).has_point(point):
						hit = true
						break
			else:
				hit_player = _player_rect().grow(float(projectile["radius"])).has_point(point)
				hit = hit_player
		if hit:
			_detonate_projectile(projectile, hit_player)
		else:
			remaining.append(projectile)
	projectiles = remaining


func _detonate_projectile(projectile: Dictionary, hit_player: bool = false) -> void:
	var point := Vector2(projectile["pos"])
	if str(projectile["owner"]) == "player":
		var radius := float(projectile["aoe"])
		var hit_any := false
		for enemy in enemies:
			if not bool(enemy["alive"]) or float(enemy["dying"]) > 0.0:
				continue
			var ep := Vector2(float(enemy["x"]), float(enemy["y"]))
			var dist := ep.distance_to(point)
			if dist <= radius + 0.4 and geometry.has_line_of_sight(point, ep, 0.5):
				var falloff := clampf(1.0 - dist / maxf(0.1, radius + 0.4), 0.25, 1.0)
				var hit_dir := (ep - point).normalized() if ep.distance_to(point) > 0.001 else Vector2(float(projectile["vel"].x), float(projectile["vel"].y)).normalized()
				_damage_enemy(enemy, float(projectile["damage"]) * falloff, ep, false, str(projectile.get("weapon", "launcher")), hit_dir)
				hit_any = true
		if hit_any:
			shots_hit += 1
		events.append({"type": "explosion", "position": point, "radius": radius, "color": str(projectile["color"]), "weapon": str(projectile.get("weapon", "launcher"))})
	else:
		# 撞墙和寿命耗尽只播放视觉事件；只有本步实际命中玩家才扣护盾。
		if hit_player:
			_damage_player(int(projectile["damage"]), point)
		events.append({"type": "enemy_splash", "position": point, "color": str(projectile["color"])})


func _update_enemies(dt: float) -> void:
	nav_rebuild_timer -= dt
	if nav_rebuild_timer <= 0.0:
		nav_rebuild_timer = float(tuning.get("nav_rebuild_interval", 0.45))
		geometry.rebuild_navigation(Vector2(float(player["x"]), float(player["y"])))
	for enemy in enemies:
		enemy["stun"] = maxf(0.0, float(enemy["stun"]) - dt)
		enemy["hit_flash"] = maxf(0.0, float(enemy["hit_flash"]) - dt)
		enemy["attack_cd"] = maxf(0.0, float(enemy["attack_cd"]) - dt)
		enemy["shield_broken"] = maxf(0.0, float(enemy["shield_broken"]) - dt)
		enemy["anim_phase"] = float(enemy["anim_phase"]) + dt * 2.4
		if float(enemy["dying"]) > 0.0:
			enemy["dying"] = maxf(0.0, float(enemy["dying"]) - dt)
			enemy["actual_speed"] = 0.0
			continue
		if not bool(enemy["alive"]):
			if is_range:
				enemy["respawn"] = float(enemy["respawn"]) - dt
				if float(enemy["respawn"]) <= 0.0:
					enemy["alive"] = true
					enemy["dying"] = 0.0
					enemy["health"] = float(enemy["max_health"])
					enemy["x"] = float(enemy["patrol_center"])
					enemy["y"] = float(enemy["patrol_center_y"])
					sync_render_position(enemy)
					enemy["actual_speed"] = 0.0
					enemy["walk_time"] = 0.0
					enemy["shield_broken"] = 0.0
					events.append({"type": "training_reset", "enemy": str(enemy["id"])})
			continue
		if is_range:
			enemy["facing"] = -1
			enemy["face_angle"] = PI * 0.5
			enemy["actual_speed"] = 0.0
			continue
		var ep := Vector2(float(enemy["x"]), float(enemy["y"]))
		var pp := Vector2(float(player["x"]), float(player["y"]))
		var to_player := pp - ep
		var distance := to_player.length()
		var detects := distance <= float(enemy["detect_range"]) and float(enemy["stun"]) <= 0.0
		var can_see := detects and geometry.has_line_of_sight(ep, pp, 0.5)
		if can_see:
			enemy["alert_memory"] = float(tuning.get("enemy_alert_memory", 3.0))
		else:
			enemy["alert_memory"] = maxf(0.0, float(enemy.get("alert_memory", 0.0)) - dt)
		var chasing := can_see or float(enemy.get("alert_memory", 0.0)) > 0.0
		enemy["alerted"] = chasing
		enemy["threat"] = can_see and distance <= float(enemy["attack_range"]) + 0.7
		if chasing:
			enemy["facing"] = 1 if to_player.x >= 0.0 else -1
			enemy["face_angle"] = atan2(to_player.y, to_player.x)
			match str(enemy["behavior"]):
				"charger":
					_enemy_charger(enemy, dt, to_player, distance)
				"shooter":
					_enemy_shooter(enemy, dt, to_player, distance)
				"shield":
					_enemy_shield(enemy, dt, to_player, distance)
				"flyer":
					_enemy_flyer(enemy, dt, to_player, distance)
		else:
			_enemy_patrol(enemy, dt)
		_sync_enemy_motion(enemy, dt)


func _sync_enemy_motion(enemy: Dictionary, dt: float) -> void:
	# 动画速度取碰撞后的真实位移；贴墙、被推开和急停都不会误播走路。
	var moved := Vector2(float(enemy["x"]) - float(enemy["prev_x"]), float(enemy["y"]) - float(enemy["prev_y"]))
	enemy["actual_speed"] = moved.length() / maxf(0.001, dt)
	enemy["walk_time"] = float(enemy.get("walk_time", 0.0)) + moved.length() * float(tuning.get("gait_distance_scale", 1.85))


func _move_enemy_plane(enemy: Dictionary, delta: Vector2) -> Vector2:
	var actual := geometry.resolve_rect_move(_enemy_rect(enemy), delta, 0.0)
	enemy["x"] = float(enemy["x"]) + actual.x
	enemy["y"] = float(enemy["y"]) + actual.y
	if actual.length_squared() > 0.000001:
		enemy["face_angle"] = atan2(actual.y, actual.x)
		enemy["facing"] = 1 if actual.x >= 0.0 else -1
	return actual


func _enemy_move_direction(enemy: Dictionary, to_player: Vector2) -> Vector2:
	return geometry.navigation_direction(Vector2(float(enemy["x"]), float(enemy["y"])), Vector2(float(enemy["x"]), float(enemy["y"])) + to_player)


func _enemy_charger(enemy: Dictionary, dt: float, to_player: Vector2, distance: float) -> void:
	if distance <= float(enemy["attack_range"]):
		if float(enemy["attack_cd"]) <= 0.0:
			_damage_player(int(enemy["damage"]), Vector2(float(enemy["x"]), float(enemy["y"])))
			enemy["attack_cd"] = float(enemy["attack_interval"])
		return
	var dir := _enemy_move_direction(enemy, to_player)
	_move_enemy_plane(enemy, dir * float(enemy["speed"]) * dt)


func _enemy_shield(enemy: Dictionary, dt: float, to_player: Vector2, distance: float) -> void:
	# 盾牌朝向有转身限速（90°/s）：贴身绕后能打到背面，正面减伤不再是永久状态。
	var target_angle := atan2(to_player.y, to_player.x)
	var shield_angle := float(enemy.get("shield_angle", target_angle))
	var turn := deg_to_rad(90.0) * dt
	var diff := wrapf(target_angle - shield_angle, -PI, PI)
	enemy["shield_angle"] = shield_angle + clampf(diff, -turn, turn)
	if distance <= float(enemy["attack_range"]):
		if float(enemy["attack_cd"]) <= 0.0:
			_damage_player(int(enemy["damage"]), Vector2(float(enemy["x"]), float(enemy["y"])))
			enemy["attack_cd"] = float(enemy["attack_interval"])
		return
	var dir := _enemy_move_direction(enemy, to_player)
	_move_enemy_plane(enemy, dir * float(enemy["speed"]) * dt)


func _enemy_shooter(enemy: Dictionary, dt: float, to_player: Vector2, distance: float) -> void:
	var dir := _enemy_move_direction(enemy, to_player)
	if distance > 6.0:
		_move_enemy_plane(enemy, dir * float(enemy["speed"]) * dt)
	elif distance < 3.2:
		_move_enemy_plane(enemy, -dir * float(enemy["speed"]) * 0.75 * dt)
	if distance <= float(enemy["attack_range"]) and float(enemy["attack_cd"]) <= 0.0 \
		and geometry.has_line_of_sight(Vector2(float(enemy["x"]), float(enemy["y"])), Vector2(float(player["x"]), float(player["y"])), 0.5):
		var start := Vector2(float(enemy["x"]), float(enemy["y"]))
		var shot_dir := (Vector2(float(player["x"]), float(player["y"])) - start).normalized()
		projectiles.append({
			"uid": _next_projectile_uid,
			"owner": "enemy",
			"pos": start,
			"vel": shot_dir * 8.2,
			"gravity": 0.0,
			"radius": 0.22,
			"aoe": 0.0,
			"damage": int(enemy["damage"]),
			"life": 2.2,
			"color": str(enemy["color"]),
			"kind": "enemy_glob"
		})
		_next_projectile_uid += 1
		enemy["attack_cd"] = float(enemy["attack_interval"])
		events.append({"type": "enemy_shoot", "position": start, "dir": shot_dir, "color": str(enemy["color"]), "enemy": str(enemy["id"])})


func _enemy_flyer(enemy: Dictionary, dt: float, to_player: Vector2, distance: float) -> void:
	var dir := _enemy_move_direction(enemy, to_player)
	if distance < 3.8:
		_move_enemy_plane(enemy, -dir * float(enemy["speed"]) * 0.7 * dt)
	elif distance > 8.5:
		_move_enemy_plane(enemy, dir * float(enemy["speed"]) * dt)
	else:
		_move_enemy_plane(enemy, Vector2(-dir.y, dir.x) * float(enemy["speed"]) * 0.25 * dt)
	if distance <= float(enemy["attack_range"]) and float(enemy["attack_cd"]) <= 0.0 \
		and geometry.has_line_of_sight(Vector2(float(enemy["x"]), float(enemy["y"])), Vector2(float(player["x"]), float(player["y"])), 0.5):
		var start := Vector2(float(enemy["x"]), float(enemy["y"]))
		var shot_dir := (Vector2(float(player["x"]), float(player["y"])) - start).normalized()
		projectiles.append({
			"uid": _next_projectile_uid,
			"owner": "enemy",
			"pos": start,
			"vel": shot_dir * 7.5,
			"gravity": 0.0,
			"radius": 0.2,
			"aoe": 0.0,
			"damage": int(enemy["damage"]),
			"life": 2.2,
			"color": str(enemy["color"]),
			"kind": "enemy_orb"
		})
		_next_projectile_uid += 1
		enemy["attack_cd"] = float(enemy["attack_interval"])
		events.append({"type": "enemy_shoot", "position": start, "dir": shot_dir, "color": str(enemy["color"]), "enemy": str(enemy["id"])})


func _enemy_patrol(enemy: Dictionary, dt: float) -> void:
	var hp := Vector2(float(enemy.get("patrol_center", enemy["x"])), float(enemy.get("patrol_center_y", enemy["y"])))
	var radius := float(enemy.get("patrol_range", 2.0))
	var target := hp + Vector2(
		sin(float(enemy["anim_phase"]) * 0.45) * radius,
		cos(float(enemy["anim_phase"]) * 0.33) * radius * 0.55
	)
	target.y = minf(target.y, float(enemy.get("patrol_max_y", INF)))
	var dir := target - Vector2(float(enemy["x"]), float(enemy["y"]))
	if dir.length() > 0.08:
		_move_enemy_plane(enemy, dir.normalized() * float(enemy["speed"]) * 0.35 * dt)


func _damage_player(amount: int, source: Vector2) -> void:
	if float(player["invuln"]) > 0.0 or state != "playing":
		return
	player["shields"] = maxi(0, int(player["shields"]) - amount)
	player["invuln"] = float(tuning.get("invuln", 1.2))
	player["hit_flash"] = 0.18
	player["knockback_timer"] = 0.18
	var kb := (Vector2(float(player["x"]), float(player["y"])) - source)
	if kb.length_squared() < 0.001:
		kb = Vector2(float(player["facing"]), 0.0)
	kb = kb.normalized() * 4.6
	player["knockback_vx"] = kb.x
	player["knockback_vy"] = kb.y
	gate_hold = 0.0
	var interrupted_gate := gate_inside
	gate_inside = false
	if interrupted_gate:
		# 同一段门内停留不再补发 gate_enter；解释一次后从零重新计时。
		gate_reentry_pending = true
		events.append({"type": "gate_interrupted", "position": Vector2(float(player["x"]), float(player["y"]))})
	damage_taken += amount
	var player_pos := Vector2(float(player["x"]), float(player["y"]))
	var hit_dir := (source - player_pos)
	hit_dir = hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector2(float(player["facing"]), 0.0)
	events.append({"type": "player_hit", "shields": int(player["shields"]), "position": player_pos, "dir": hit_dir})
	if int(player["shields"]) <= 0 and not is_range:
		_finish_failure("shields")


func _update_ammo_drops(dt: float) -> void:
	var remaining: Array[Dictionary] = []
	for drop in ammo_drops:
		drop["bob"] = float(drop["bob"]) + dt * 3.0
		if not bool(drop["alive"]):
			continue
		var p := Vector2(float(player["x"]), float(player["y"]))
		if p.distance_to(Vector2(float(drop["x"]), float(drop["y"]))) <= float(tuning.get("ammo_pickup_radius", 1.8)):
			var amount := int(drop["amount"])
			if bool(drop.get("repair", false)):
				var shield_cap := int(tuning.get("shields", 5))
				if int(player["shields"]) >= shield_cap:
					# 护盾满时不要吃掉修理包，留在原地等下次受伤。
					remaining.append(drop)
					continue
				player["shields"] = mini(shield_cap, int(player["shields"]) + 1)
				events.append({"type": "repair", "position": Vector2(float(drop["x"]), float(drop["y"])), "shields": int(player["shields"])})
				continue
			for weapon_state in weapon_states:
				var reserve := int(weapon_state["reserve"])
				if reserve >= 0:
					var stats: Dictionary = weapon_state["stats"]
					var cap := maxi(int(stats.get("mag", 10)), 1) * 2
					weapon_state["reserve"] = mini(cap, reserve + amount)
			events.append({"type": "ammo_pickup", "position": Vector2(float(drop["x"]), float(drop["y"])), "amount": amount})
			continue
		remaining.append(drop)
	ammo_drops = remaining


func _update_loot() -> void:
	if awaiting_choice:
		return
	var player_pos := Vector2(float(player["x"]), float(player["y"]))
	var pickup_radius := float(tuning.get("pickup_radius", 1.15))
	for entry in loot:
		if not bool(entry["alive"]):
			continue
		var pos := Vector2(float(entry["x"]), float(entry["y"]))
		var distance := player_pos.distance_to(pos)
		if bool(entry.get("ignored", false)):
			# “先放着”只是暂时跳过；离开拾取圈后自动恢复，孩子可以回头再捡。
			if distance > pickup_radius * 1.7:
				entry["ignored"] = false
			continue
		if distance > pickup_radius:
			continue
		var template: Dictionary = entry["template"]
		# 刚换下的物资留在脚下等待空位，不立刻循环弹出满包面板。
		if bool(entry.get("dropped", false)) and not inventory.can_add(template):
			continue
		if inventory.can_add(template):
			inventory.add_item(template, str(entry["id"]))
			entry["alive"] = false
			events.append(_loot_event("pickup", pos, template))
			if str(template.get("id", "")) == "core":
				events.append({"type": "core_found", "x": float(player["x"]), "y": float(player["y"])})
				_start_pursuit()
		else:
			awaiting_choice = true
			pending_pickup = {"entry": entry, "template": template, "source": str(entry["id"])}
			events.append({"type": "bag_prompt", "item": str(template.get("id", "")), "name": str(template.get("name", "")), "value": int(template.get("value", 0)), "color": str(template.get("color", "#FFD166")), "rarity": str(template.get("rarity", "common")), "rarity_name": str(template.get("rarity_name", "普通")), "rarity_color": str(template.get("rarity_color", "#A8C7B5"))})
			return


func swap_plan_for_pending() -> Dictionary:
	if not awaiting_choice or pending_pickup.is_empty():
		return {"fits": false, "entries": [], "indices": [], "freed": 0, "need": 0}
	return inventory.plan_swap(pending_pickup["template"])


func can_swap_pending() -> bool:
	return awaiting_choice and not pending_pickup.is_empty() and bool(inventory.plan_swap(pending_pickup["template"])["fits"])


func resolve_pending(mode: String) -> Array[Dictionary]:
	if not awaiting_choice or pending_pickup.is_empty():
		return []
	var entry: Dictionary = pending_pickup["entry"]
	var template: Dictionary = pending_pickup["template"]
	var dropped: Array[Dictionary] = []
	if mode == "swap":
		var plan: Dictionary = inventory.plan_swap(template)
		if not bool(plan["fits"]):
			# 防御：界面不应允许换不下，但外部调用也不能让背包超容。
			entry["ignored"] = true
			events.append({"type": "loot_ignored", "item": str(template.get("id", "")), "reason": "no_space"})
		else:
			dropped = inventory.apply_swap(template, str(entry["id"]))
			entry["alive"] = false
			events.append(_loot_event("pickup", Vector2(float(entry["x"]), float(entry["y"])), template))
			if str(template.get("id", "")) == "core":
				events.append({"type": "core_found", "x": float(player["x"]), "y": float(player["y"])})
				_start_pursuit()
			for drop_index in dropped.size():
				var removed: Dictionary = dropped[drop_index]
				var drop_pos := _safe_loot_position(Vector2(float(player["x"]), float(player["y"])), drop_index)
				var item_id := str(removed.get("id", ""))
				var dropped_template: Dictionary = items.get(item_id, removed).duplicate(true)
				var loot_id := "dropped_%s_%d" % [str(entry["id"]), _next_dropped_loot_uid]
				_next_dropped_loot_uid += 1
				loot.append({
					"id": loot_id, "item": item_id, "x": drop_pos.x, "y": drop_pos.y,
					"template": dropped_template, "alive": true, "ignored": false, "dropped": true
				})
				events.append({
					"type": "dropped", "item": item_id, "name": str(removed.get("name", "")),
					"position": drop_pos, "x": drop_pos.x, "y": drop_pos.y, "loot_id": loot_id
				})
	elif mode == "partner" and partner_inventory.can_add(template):
		partner_inventory.add_item(template, str(entry["id"]))
		entry["alive"] = false
		events.append(_loot_event("partner_item", Vector2(float(entry["x"]), float(entry["y"])), template))
		if str(template.get("id", "")) == "core":
			events.append({"type": "core_found", "x": float(player["x"]), "y": float(player["y"])})
			_start_pursuit()
	else:
		entry["ignored"] = true
		events.append({"type": "loot_ignored", "item": str(template.get("id", "")), "reason": "later"})
	pending_pickup = {}
	awaiting_choice = false
	return dropped


func _safe_loot_position(player_pos: Vector2, drop_index: int) -> Vector2:
	# 以玩家脚下为起点，依次搜索三层同心圆；贴墙时也能找到可拾取的安全落点。
	var search_radius := float(tuning.get("pickup_radius", 1.15))
	var margin := search_radius * 0.1
	for ring in 4:
		var radius := search_radius * float(ring) / 3.0
		for direction_index in 8:
			var angle := TAU * float(direction_index + drop_index) / 8.0
			var candidate := geometry.clamp_center(player_pos + Vector2(cos(angle), sin(angle)) * radius, margin)
			if geometry.map_rect().has_point(candidate) and not geometry.point_blocked(candidate, 0.0):
				return candidate
	return geometry.clamp_center(player_pos, margin)


func can_partner_take_pending() -> bool:
	if not awaiting_choice or pending_pickup.is_empty():
		return false
	return partner_inventory.can_add(pending_pickup["template"])


func _use_tool() -> void:
	if tool_cooldown > 0.0:
		return
	var tool := loadout.tool()
	var tool_id := str(tool.get("id", "bubble"))
	var origin := Vector2(float(player["x"]), float(player["y"]))
	var cooldown := float(tool.get("cooldown", 6.0))
	if tool_id == "bubble":
		var found := 0
		var bubble_radius := float(tool.get("radius", 4.2))
		var bubble_stun := float(tool.get("stun", 4.0))
		var forward := _aim_direction()
		var cone_cos := cos(deg_to_rad(float(tool.get("cone_deg", 70.0)) * 0.5))
		for enemy in enemies:
			if not bool(enemy["alive"]) or float(enemy["dying"]) > 0.0:
				continue
			var delta := Vector2(float(enemy["x"]), float(enemy["y"])) - origin
			if delta.length() <= bubble_radius and delta.normalized().dot(forward) >= cone_cos \
				and geometry.has_line_of_sight(origin, Vector2(float(enemy["x"]), float(enemy["y"])), 0.5):
				enemy["stun"] = maxf(float(enemy["stun"]), bubble_stun)
				found += 1
				events.append({"type": "stun_burst", "position": Vector2(float(enemy["x"]), float(enemy["y"])), "color": "#9EE7D6"})
		if found == 0:
			events.append({"type": "tool_empty", "tool": tool_id})
			return
		tool_cooldown = cooldown
		events.append({"type": "tool_used", "tool": tool_id, "color": "#9EE7D6"})
	elif tool_id == "sonic":
		var found := 0
		var sonic_radius := float(tool.get("radius", 4.8))
		var sonic_push := float(tool.get("push", 4.2))
		for enemy in enemies:
			if not bool(enemy["alive"]) or float(enemy["dying"]) > 0.0:
				continue
			var delta := Vector2(float(enemy["x"]), float(enemy["y"])) - origin
			var dist := delta.length()
			if dist <= sonic_radius and dist > 0.001:
				# 径向推开，按碰撞推回，避免把机器人塞进墙里。
				_move_enemy_plane(enemy, delta.normalized() * sonic_push)
				enemy["stun"] = maxf(float(enemy["stun"]), float(tool.get("stun", 2.0)))
				enemy["shield_broken"] = maxf(float(enemy["shield_broken"]), float(tool.get("shield_break", 5.0)))
				found += 1
		if found == 0:
			events.append({"type": "tool_empty", "tool": tool_id})
			return
		tool_cooldown = cooldown
		events.append({"type": "sonic_burst", "position": origin, "color": "#F7B2D9"})
	elif tool_id == "magnet":
		var best: Dictionary = {}
		var magnet_range := float(tool.get("range", 6.0))
		var best_dist := magnet_range
		for entry in loot:
			if not bool(entry["alive"]) or bool(entry.get("ignored", false)):
				continue
			var pos := Vector2(float(entry["x"]), float(entry["y"]))
			var d := pos.distance_to(origin)
			if d <= magnet_range and d < best_dist and geometry.has_line_of_sight(origin, pos, 0.5):
				best = entry
				best_dist = d
		if best.is_empty():
			events.append({"type": "tool_empty", "tool": tool_id})
			return
		var to_loot := Vector2(float(best["x"]), float(best["y"])) - origin
		var pull_dir := to_loot.normalized() if to_loot.length_squared() > 0.0001 else _aim_direction()
		var landing := origin + pull_dir * 0.55
		if geometry.point_blocked(landing, 0.0):
			landing = origin + pull_dir * 0.2
		if geometry.point_blocked(landing, 0.0):
			landing = origin
		best["x"] = landing.x
		best["y"] = landing.y
		tool_cooldown = cooldown
		events.append({"type": "magnet_pull", "position": origin, "target": str(best["id"])})


func _loot_event(kind: String, pos: Vector2, template: Dictionary) -> Dictionary:
	return {
		"type": kind,
		"position": pos,
		"item": str(template.get("id", "")),
		"name": str(template.get("name", "")),
		"color": str(template.get("color", "#FFD166")),
		"value": int(template.get("value", 0)),
		"rarity": str(template.get("rarity", "common")),
		"rarity_name": str(template.get("rarity_name", "普通")),
		"rarity_color": str(template.get("rarity_color", "#A8C7B5"))
	}


func _update_pursuit(dt: float) -> void:
	if not pursuit_active or is_range or state != "playing":
		return
	# 方案 a：巨像只承担倒计时与远景压迫，不再发送带震屏语义的 stomp 事件。
	pursuit_time = maxf(0.0, pursuit_time - dt)
	if not pursuit_low_announced and pursuit_time <= 8.0:
		pursuit_low_announced = true
		events.append({"type": "pursuit_low", "time": pursuit_time})


func _start_pursuit() -> void:
	if is_range or pursuit_active:
		return
	pursuit_active = true
	pursuit_duration = maxf(10.0, float(tuning.get("pursuit_seconds", 40.0)))
	pursuit_time = pursuit_duration
	pursuit_low_announced = false
	events.append({"type": "pursuit_start", "duration": pursuit_duration, "x": float(player["x"]), "y": float(player["y"])})


func _update_gate(dt: float) -> void:
	var gate: Dictionary = level_data.get("return_gate", {})
	var gate_pos := Vector2(float(gate.get("x", geometry.map_width - 8.0)), float(gate.get("y", 5.0)))
	var gate_radius := float(gate.get("radius", float(gate.get("width", 2.8)) * 0.5))
	var inside := Vector2(float(player["x"]), float(player["y"])).distance_to(gate_pos) <= gate_radius
	var has_core := inventory.has_core() or partner_inventory.has_core()
	if inside and has_core:
		gate_inside = true
		if gate_hold <= 0.0 and not gate_reentry_pending:
			events.append({"type": "gate_enter"})
		gate_reentry_pending = false
		gate_hold += dt
		if gate_hold >= float(tuning.get("extract_hold", 2.5)):
			_finish_success()
	elif inside and not has_core:
		gate_hold = 0.0
		if not gate_blocked_shown:
			gate_blocked_shown = true
			events.append({"type": "gate_blocked"})
	else:
		if gate_inside:
			events.append({"type": "gate_leave"})
		gate_hold = 0.0
		gate_inside = false
		gate_reentry_pending = false


func _update_hints() -> void:
	var pp := Vector2(float(player["x"]), float(player["y"]))
	for hint in level_data.get("hints", []):
		var id := str(hint.get("id", ""))
		if hints_shown.has(id):
			continue
		var hp := Vector2(float(hint.get("x", 0.0)), float(hint.get("y", 0.0)))
		if pp.distance_to(hp) <= float(hint.get("radius", 3.0)):
			hints_shown[id] = true
			events.append({"type": "hint", "id": id, "text": str(hint.get("text", ""))})


func _check_failure() -> void:
	if state != "playing":
		return
	if time_left <= 0.0:
		_finish_failure("time")
		return
	if pursuit_active and pursuit_time <= 0.0:
		_finish_failure("pursuit")


func _finish_success() -> void:
	if state != "playing":
		return
	state = "success"
	finish_reason = "return"
	var carried := inventory.copy_entries()
	carried.append_array(partner_inventory.copy_entries())
	# 提前返航奖励按剩余追逐秒数给：剩余 20 s 以上 +30，剩余 10 s 为 0。
	var bonus := 0
	if pursuit_active:
		bonus = clampi(int(round((float(pursuit_time) - 10.0) * 3.0)), 0, 30)
	var item_score := inventory.total_value() + partner_inventory.total_value()
	result = {
		"success": true,
		"reason": "return",
		"time_left": time_left,
		"elapsed": elapsed,
		"items": carried,
		"item_score": item_score,
		"bonus": bonus,
		"score": item_score + bonus,
		"kept": carried,
		"kills": kills,
		"shots": shots_fired,
		"hits": shots_hit,
		"damage_taken": damage_taken,
		"has_core": inventory.has_core() or partner_inventory.has_core(),
		"pursuit": pursuit_active,
		"pursuit_left": pursuit_time,
		"pursuit_elapsed": maxf(0.0, pursuit_duration - pursuit_time) if pursuit_active else -1.0
	}
	events.append({"type": "success", "score": result["score"]})


func _finish_failure(reason: String) -> void:
	if state != "playing":
		return
	state = "failed"
	finish_reason = reason
	var had_core := inventory.has_core() or partner_inventory.has_core()
	var kept: Array[Dictionary] = []
	# 失败时豆豆护住普通物资，但能量核心必须真正返航才算带回。
	for item in partner_inventory.items:
		if str(item.get("id", "")) == "core":
			continue
		kept.append(item.duplicate(true))
	if kept.is_empty():
		var lowest: Dictionary = {}
		for item in inventory.items:
			if str(item.get("id", "")) == "core":
				continue
			if lowest.is_empty() or int(item.get("value", 0)) < int(lowest.get("value", 0)):
				lowest = item
		if not lowest.is_empty():
			kept.append(lowest.duplicate(true))
	var kept_has_core := false
	for entry in kept:
		if str(entry.get("id", "")) == "core":
			kept_has_core = true
	var score := 0
	for entry in kept:
		score += int(entry.get("value", 0))
	result = {
		"success": false,
		"reason": reason,
		"time_left": time_left,
		"elapsed": elapsed,
		"items": inventory.copy_entries(),
		"partner_items": partner_inventory.copy_entries(),
		"kept": kept,
		"item_score": score,
		"bonus": 0,
		"score": score,
		"kills": kills,
		"shots": shots_fired,
		"hits": shots_hit,
		"damage_taken": damage_taken,
		"pursuit": pursuit_active,
		"pursuit_left": pursuit_time,
		"pursuit_elapsed": maxf(0.0, pursuit_duration - pursuit_time) if pursuit_active else -1.0,
		"has_core": kept_has_core,
		"had_core": had_core
	}
	events.append({"type": "failed", "reason": reason, "score": score})


func drain_events() -> Array[Dictionary]:
	var output := events
	events = []
	return output


func current_weapon_state() -> Dictionary:
	return _current_state()


func current_stats() -> Dictionary:
	return _current_state()["stats"]


func current_tool() -> Dictionary:
	return loadout.tool()


func is_reloading() -> bool:
	return float(_current_state()["reload_left"]) > 0.0


func reload_progress() -> float:
	var state_data := _current_state()
	var duration := float(state_data["stats"].get("reload", 1.0))
	if duration <= 0.0:
		return 0.0
	return 1.0 - clampf(float(state_data["reload_left"]) / duration, 0.0, 1.0)


func charge_ratio() -> float:
	return float(_current_state().get("charge", 0.0))


func alive_enemies() -> int:
	var count := 0
	for enemy in enemies:
		if bool(enemy["alive"]):
			count += 1
	return count


func snapshot_hash() -> String:
	var parts: Array = [
		int(round(time_left * 1000.0)),
		int(round(float(player["x"]) * 1000.0)),
		int(round(float(player["y"]) * 1000.0)),
		int(player["shields"]),
		inventory.used_slots(),
		inventory.total_value(),
		partner_inventory.total_value(),
		kills,
		current_weapon
	]
	for enemy in enemies:
		parts.append(str(enemy["id"]))
		parts.append(int(round(float(enemy["health"]) * 100.0)))
		parts.append(int(round(float(enemy["x"]) * 100.0)))
	for weapon_state in weapon_states:
		parts.append(int(weapon_state["mag"]))
		parts.append(int(weapon_state["reserve"]))
	return str(parts.hash())
