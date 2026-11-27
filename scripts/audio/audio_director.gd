class_name PuffAudioDirector
extends Node

# 运行时音频导演：BGM + 事件音效池。音频文件全部为项目自制。

var music_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor := 0
var _streams: Dictionary = {}
var music_level := 0.62
var sfx_level := 0.78
var sound_enabled := true
var _last_event_time := 0.0
var _event_counts := {}
var _music_intensity := 0.0
var _music_intensity_target := 0.0


func _ready() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.name = "PortMusic"
	music_player.bus = "Master"
	add_child(music_player)
	for i in 10:
		var player := AudioStreamPlayer.new()
		player.name = "Sfx%d" % i
		add_child(player)
		sfx_players.append(player)
	_load_streams()


func _load_streams() -> void:
	var files := {
		"music": "res://assets/audio/bgm_port.wav",
		"pistol": "res://assets/audio/shot_pistol.wav",
		"smg": "res://assets/audio/shot_smg.wav",
		"rifle": "res://assets/audio/shot_rifle.wav",
		"shotgun": "res://assets/audio/shot_shotgun.wav",
		"marksman": "res://assets/audio/shot_marksman.wav",
		"lmg": "res://assets/audio/shot_lmg.wav",
		"launcher": "res://assets/audio/shot_launcher.wav",
		"rail": "res://assets/audio/shot_rail.wav",
		"hit": "res://assets/audio/hit.wav",
		"pop": "res://assets/audio/pop.wav",
		"pickup": "res://assets/audio/pickup.wav",
		"repair": "res://assets/audio/repair.wav",
		"jump": "res://assets/audio/jump.wav",
		"step": "res://assets/audio/step.wav",
		"hurt": "res://assets/audio/hurt.wav",
		"gate": "res://assets/audio/gate.wav",
		"success": "res://assets/audio/success.wav",
		"fail": "res://assets/audio/fail.wav",
		"explosion": "res://assets/audio/explosion.wav",
		"tool": "res://assets/audio/tool.wav",
		"ui": "res://assets/audio/ui.wav",
		"reload": "res://assets/audio/reload.wav",
		"ammo": "res://assets/audio/ammo.wav"
	}
	for key in files.keys():
		var path := str(files[key])
		if ResourceLoader.exists(path):
			_streams[key] = load(path)


func apply_settings(save: PuffSaveStore) -> void:
	music_level = float(save.data.get("music", 0.62))
	sfx_level = float(save.data.get("sfx", 0.78))
	_update_levels()


func set_sound_enabled(value: bool) -> void:
	sound_enabled = value
	_update_levels()


func set_levels(music: float, sfx: float) -> void:
	music_level = clampf(music, 0.0, 1.0)
	sfx_level = clampf(sfx, 0.0, 1.0)
	_update_levels()


func _update_levels() -> void:
	if music_player != null:
		var base_db := linear_to_db(maxf(0.0001, music_level))
		music_player.volume_db = base_db + _music_intensity * 1.5 if sound_enabled else -80.0
		music_player.pitch_scale = 1.0 + _music_intensity * 0.035
		music_player.stream_paused = not sound_enabled


func set_music_intensity(value: float) -> void:
	_music_intensity_target = clampf(value, 0.0, 1.0)


func _process(delta: float) -> void:
	if absf(_music_intensity_target - _music_intensity) < 0.001:
		return
	_music_intensity = lerpf(_music_intensity, _music_intensity_target, 1.0 - exp(-2.2 * delta))
	_update_levels()


func _exit_tree() -> void:
	# 先停播放再释放流，避免无头测试退出时 AudioStreamPlaybackWAV 泄漏。
	if music_player != null:
		if music_player.finished.is_connected(_on_music_finished):
			music_player.finished.disconnect(_on_music_finished)
		music_player.stop()
		music_player.stream = null
	for player in sfx_players:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	_streams.clear()


func _on_music_finished() -> void:
	if sound_enabled:
		music_player.play()


func play_music() -> void:
	if not _streams.has("music") or music_player == null:
		return
	var stream: AudioStream = _streams["music"] as AudioStream
	if stream == null:
		return
	if music_player.stream != stream:
		music_player.stream = stream
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		var bytes_per_frame := 1 if wav.format == AudioStreamWAV.FORMAT_8_BITS else 2
		if wav.stereo:
			bytes_per_frame *= 2
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.data.size() / maxi(1, bytes_per_frame))
	if not music_player.finished.is_connected(_on_music_finished):
		music_player.finished.connect(_on_music_finished)
	if not music_player.playing:
		music_player.play()


func stop_music() -> void:
	if music_player != null:
		music_player.stop()


func play_event(ev: Dictionary) -> void:
	var kind := str(ev.get("type", ""))
	match kind:
		"shot":
			_play(str(ev.get("sfx", "rifle")), 0.0, 1.0)
		"launch":
			_play("launcher", 0.0, 0.9)
			if randf() < 0.4:
				_play("hit", -12.0, 0.5)
		"hit":
			_play("hit", -2.0, 0.65)
		"enemy_down":
			_play("pop", 0.0, 0.95)
		"explosion":
			_play("explosion", 0.0, 0.9)
		"pickup", "partner_item":
			var rarity := str(ev.get("rarity", "common"))
			_play("pickup", 0.0, 0.9)
			if rarity == "legend":
				_play("gate", -5.0, 1.2)
				_play("success", -10.0, 1.0)
			elif rarity == "epic":
				_play("repair", -6.0, 1.2)
			elif rarity == "rare":
				_play("pop", -5.0, 1.1)
		"repair":
			_play("repair", 0.0, 0.85)
		"footstep":
			_play("step", -11.0, 0.9)
		"jump", "dash":
			_play("jump", -5.0, 0.65)
		"player_hit":
			_play("hurt", 0.0, 0.9)
		"gate_enter":
			_play("gate", 0.0, 0.8)
		"success":
			_play("success", 0.0, 0.95)
		"failed":
			_play("fail", -2.0, 0.85)
		"tool_used", "sonic_burst", "partner_net", "stun_burst", "magnet_pull":
			_play("tool", 0.0, 0.8)
		"ammo_pickup", "emergency_ammo":
			_play("ammo", -3.0, 0.7)
		"reload_start":
			_play("reload", -5.0, 0.6)
		"pursuit_start":
			_play("gate", -3.0, 0.72)
			_play("explosion", -10.0, 0.85)
		"pursuit_low":
			_play("gate", -7.0, 1.25)
		"giant_stomp":
			_play("explosion", -12.0, 0.78)


func play_ui_click() -> void:
	_play("ui", -4.0, 0.55)


func _play(key: String, volume_offset: float = 0.0, pitch_jitter: float = 1.0) -> void:
	if not sound_enabled or not _streams.has(key):
		return
	if sfx_players.is_empty():
		return
	# 同一个音效 40ms 内重复触发只保留一次，避免散弹枪爆音。
	var now := Time.get_ticks_msec()
	var last_key := "%s_last" % key
	if _event_counts.has(last_key) and now - int(_event_counts[last_key]) < 38:
		return
	_event_counts[last_key] = now
	var player := sfx_players[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % sfx_players.size()
	player.stream = _streams[key]
	player.volume_db = linear_to_db(maxf(0.0001, sfx_level)) + volume_offset
	player.pitch_scale = clampf(pitch_jitter + randf_range(-0.045, 0.045), 0.8, 1.2)
	player.play()
