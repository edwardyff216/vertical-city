extends Node

## 纯代码程序化 16-bit PCM 音效管理器（无外部音频依赖，作为 Autoload `SfxManager` 使用）
## 注意：按 Godot 4 规范不声明同名 class_name。

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 16
const MIN_RETRIGGER_SEC: float = 0.024
const TAU_VAL: float = 6.283185307179586

var volume: float = 0.82
var master_volume: float = 1.0
var muted: bool = false

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0
var _last_play_time: Dictionary = {}
var _pitch_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _is_ready_audio: bool = false
var _initialized: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pitch_rng.randomize()
	_init_audio_pool()
	_build_all_sfx()
	_initialized = true
	_bind_optional_singletons()


func _bind_optional_singletons() -> void:
	var bus_node: Node = get_node_or_null("/root/EventBus")
	if bus_node != null:
		if bus_node.has_signal("sfx_requested"):
			var cb_sfx: Callable = _on_sfx_requested
			if not bus_node.is_connected("sfx_requested", cb_sfx):
				bus_node.connect("sfx_requested", cb_sfx)
		if bus_node.has_signal("settings_changed"):
			var cb_cfg: Callable = _sync_from_game_settings
			if not bus_node.is_connected("settings_changed", cb_cfg):
				bus_node.connect("settings_changed", cb_cfg)
	_sync_from_game_settings()


func _on_sfx_requested(sfx_id: String, params: Dictionary) -> void:
	var p_var: float = float(params.get("pitch_variance", 0.06))
	var v_scale: float = float(params.get("volume_scale", 1.0))
	play(sfx_id, p_var, v_scale)


func _sync_from_game_settings() -> void:
	if AudioServer.get_bus_index("SFX") >= 0:
		set_volume(1.0)
		return
	var gs: Node = get_node_or_null("/root/GameSettings")
	if gs == null:
		return
	var sv: Variant = gs.get("sfx_volume")
	if sv != null:
		set_volume(float(sv))


func _init_audio_pool() -> void:
	_players.clear()
	if DisplayServer.get_name() == "headless" and Engine.get_write_movie_path().is_empty():
		return
	var target_bus: String = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	for i: int in range(POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "SfxPlayer_%d" % i
		player.bus = target_bus
		add_child(player)
		_players.append(player)
	_is_ready_audio = not _players.is_empty()


## 播放指定名称的音效；headless / 无音频设备下安全静默运行
func play(sfx_name: String, pitch_variance: float = 0.06, volume_scale: float = 1.0) -> void:
	if muted or not _initialized or not _is_ready_audio or not is_inside_tree():
		return
	var eff_vol: float = clampf(volume * master_volume * volume_scale, 0.0, 1.5)
	if eff_vol <= 0.0005:
		return
	if not _streams.has(sfx_name):
		return

	var now_sec: float = float(Time.get_ticks_msec()) * 0.001
	var prev_sec: float = float(_last_play_time.get(sfx_name, -10.0))
	if now_sec - prev_sec < MIN_RETRIGGER_SEC:
		return
	_last_play_time[sfx_name] = now_sec

	var stream_obj: AudioStreamWAV = _streams[sfx_name] as AudioStreamWAV
	if stream_obj == null:
		return

	var player: AudioStreamPlayer = _acquire_player()
	if player == null:
		return

	player.stream = stream_obj
	player.volume_db = linear_to_db(maxf(eff_vol, 0.0001))
	if pitch_variance > 0.0:
		var jitter: float = _pitch_rng.randf_range(-pitch_variance, pitch_variance)
		player.pitch_scale = clampf(1.0 + jitter, 0.5, 2.0)
	else:
		player.pitch_scale = 1.0
	player.play()


func set_volume(linear: float) -> void:
	volume = clampf(linear, 0.0, 1.0)
	_apply_active_volumes()


func get_volume() -> float:
	return volume


func set_master_volume(linear: float) -> void:
	master_volume = clampf(linear, 0.0, 1.0)
	_apply_active_volumes()


func set_muted(value: bool) -> void:
	muted = value
	if muted:
		stop_all()


func is_muted() -> bool:
	return muted


func has_sfx(sfx_name: String) -> bool:
	return _streams.has(sfx_name)


func get_sfx_names() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for k: Variant in _streams.keys():
		result.append(str(k))
	result.sort()
	return result


func stop_all() -> void:
	for player: AudioStreamPlayer in _players:
		if is_instance_valid(player) and player.playing:
			player.stop()


func _apply_active_volumes() -> void:
	var eff: float = clampf(volume * master_volume, 0.0, 1.0)
	var db: float = linear_to_db(maxf(eff, 0.0001))
	for player: AudioStreamPlayer in _players:
		if is_instance_valid(player) and player.playing:
			player.volume_db = db


func _acquire_player() -> AudioStreamPlayer:
	for i: int in range(_players.size()):
		var idx: int = (_next_player_idx + i) % _players.size()
		var candidate: AudioStreamPlayer = _players[idx]
		if is_instance_valid(candidate) and not candidate.playing:
			_next_player_idx = (idx + 1) % _players.size()
			return candidate
	var fallback: AudioStreamPlayer = _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % _players.size()
	return fallback


func _build_all_sfx() -> void:
	_streams.clear()
	# 卡牌类
	_streams["card_hover"] = _synth_card_hover()
	_streams["card_draw"] = _synth_card_draw()
	_streams["card_play"] = _synth_card_play()
	_streams["card_shuffle"] = _synth_card_shuffle()
	_streams["card_exhaust"] = _synth_card_exhaust()
	_streams["card_upgrade"] = _synth_card_upgrade()
	# 攻击与防御类
	_streams["slash_light"] = _synth_slash(false)
	_streams["slash_heavy"] = _synth_slash(true)
	_streams["blunt_hit"] = _synth_blunt_hit()
	_streams["block_gain"] = _synth_block_gain()
	_streams["block_break"] = _synth_block_break()
	# 状态与恢复类
	_streams["buff"] = _synth_buff()
	_streams["debuff"] = _synth_debuff()
	_streams["poison"] = _synth_poison()
	_streams["heal"] = _synth_heal()
	# 物品与奖励类
	_streams["gold"] = _synth_gold()
	_streams["potion"] = _synth_potion()
	_streams["relic"] = _synth_relic()
	_streams["chest_open"] = _synth_chest_open()
	_streams["key_pickup"] = _synth_key_pickup()
	# 故障机器人充能球
	_streams["orb_lightning"] = _synth_orb_lightning()
	_streams["orb_frost"] = _synth_orb_frost()
	_streams["orb_dark"] = _synth_orb_dark()
	_streams["orb_plasma"] = _synth_orb_plasma()
	_streams["orb_evoke"] = _synth_orb_evoke()
	# 观者姿态
	_streams["stance_calm"] = _synth_stance_calm()
	_streams["stance_wrath"] = _synth_stance_wrath()
	_streams["stance_divinity"] = _synth_stance_divinity()
	# 回合与界面
	_streams["turn_player"] = _synth_turn_player()
	_streams["turn_enemy"] = _synth_turn_enemy()
	_streams["button_click"] = _synth_button_click()
	_streams["map_step"] = _synth_map_step()
	_streams["error"] = _synth_error()
	# 场景与结算
	_streams["campfire"] = _synth_campfire()
	_streams["victory"] = _synth_victory()
	_streams["defeat"] = _synth_defeat()
	_streams["heart_beat"] = _synth_heart_beat()
	_streams["boss_intro"] = _synth_boss_intro()


func _pack_samples(samples: PackedFloat32Array, peak_gain: float = 0.88) -> AudioStreamWAV:
	var count: int = samples.size()
	var peak: float = 0.0001
	for i: int in range(count):
		var a: float = absf(samples[i])
		if a > peak:
			peak = a
	var norm: float = peak_gain / peak if peak > 0.001 else 0.0
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	for i: int in range(count):
		var v: float = samples[i] * norm
		# 柔和饱和防止硬削波
		v = v / (1.0 + 0.15 * absf(v))
		var s16: int = clampi(int(roundf(v * 32767.0)), -32768, 32767)
		data.encode_s16(i * 2, s16)

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = data
	return wav


func _new_buf(duration: float) -> PackedFloat32Array:
	var n: int = maxi(1, int(roundf(duration * float(SAMPLE_RATE))))
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	return buf


func _lcg_next(state: int) -> int:
	return (state * 1664525 + 1013904223) & 0x7FFFFFFF


func _lcg_float(state: int) -> float:
	return (float(state) / 1073741823.5) - 1.0


func _synth_card_hover() -> AudioStreamWAV:
	var dur: float = 0.055
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 1013
	var lp: float = 0.0
	var hp_prev: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0)) * exp(-t * 36.0)
		seed_val = _lcg_next(seed_val)
		var white: float = _lcg_float(seed_val)
		var hp: float = white - hp_prev * 0.72
		hp_prev = white
		lp = lp * 0.55 + hp * 0.45
		var tick: float = sin(TAU_VAL * (1450.0 + t * 2200.0) * t) * exp(-t * 95.0) * 0.25
		buf[i] = (lp * 0.65 + tick) * env
	return _pack_samples(buf, 0.34)


func _synth_card_draw() -> AudioStreamWAV:
	var dur: float = 0.13
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 2027
	var lp: float = 0.0
	var prev: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = t / dur
		var env: float = pow(sin(PI * u), 0.75) * exp(-t * 10.0)
		seed_val = _lcg_next(seed_val)
		var w: float = _lcg_float(seed_val)
		var bp_in: float = w - prev * (0.86 - 0.32 * u)
		prev = w
		var cutoff: float = 0.22 + 0.52 * u
		lp += (bp_in - lp) * cutoff
		var flick: float = 0.0
		if t > 0.065:
			var ft: float = t - 0.065
			flick = sin(TAU_VAL * (680.0 - ft * 1800.0) * ft) * exp(-ft * 65.0) * 0.38
		buf[i] = lp * env * 0.85 + flick
	return _pack_samples(buf, 0.62)


func _synth_card_play() -> AudioStreamWAV:
	var dur: float = 0.16
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 3037
	var lp: float = 0.0
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var freq: float = 210.0 * exp(-t * 18.0) + 75.0
		phase += TAU_VAL * freq / float(SAMPLE_RATE)
		var thump: float = sin(phase) * exp(-t * 28.0) * 0.75
		var snap: float = sin(TAU_VAL * 1120.0 * t) * exp(-t * 85.0) * 0.42
		seed_val = _lcg_next(seed_val)
		lp += (_lcg_float(seed_val) - lp) * 0.42
		var whoosh: float = lp * exp(-t * 22.0) * 0.55
		buf[i] = thump + snap + whoosh
	return _pack_samples(buf, 0.78)


func _synth_card_shuffle() -> AudioStreamWAV:
	var dur: float = 0.34
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 4049
	var lp: float = 0.0
	var prev: float = 0.0
	var taps: int = 6
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		seed_val = _lcg_next(seed_val)
		var w: float = _lcg_float(seed_val)
		var hp: float = w - prev * 0.78
		prev = w
		lp += (hp - lp) * 0.45
		var env: float = 0.0
		for k: int in range(taps):
			var start_t: float = float(k) * 0.044
			if t >= start_t:
				var dt: float = t - start_t
				if dt < 0.048:
					env += sin(PI * dt / 0.048) * exp(-dt * 42.0) * (0.75 + 0.05 * float(k))
		buf[i] = lp * env
	return _pack_samples(buf, 0.66)


func _synth_card_exhaust() -> AudioStreamWAV:
	var dur: float = 0.42
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 5059
	var lp: float = 0.0
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = t / dur
		var f: float = 520.0 * exp(-t * 3.8) + 95.0
		phase += TAU_VAL * f / float(SAMPLE_RATE)
		var ghost: float = (sin(phase) + 0.4 * sin(phase * 1.498)) * exp(-t * 5.2) * 0.42
		seed_val = _lcg_next(seed_val)
		var w: float = _lcg_float(seed_val)
		lp += (w - lp) * (0.38 * (1.0 - u * 0.72) + 0.06)
		var crackle: float = w * 1.4 if absf(w) > 0.965 else 0.0
		var env: float = minf(t * 25.0, 1.0) * exp(-t * 4.5)
		buf[i] = ghost + (lp * 0.85 + crackle * 0.35) * env
	return _pack_samples(buf, 0.78)


func _synth_card_upgrade() -> AudioStreamWAV:
	var dur: float = 0.56
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 6067
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		# 铁砧清脆一击
		var strike: float = (
			sin(TAU_VAL * 1320.0 * t) * 0.45
			+ sin(TAU_VAL * 2790.0 * t) * 0.28
			+ sin(TAU_VAL * 4160.0 * t) * 0.16
		) * exp(-t * 9.5)
		seed_val = _lcg_next(seed_val)
		var transient: float = _lcg_float(seed_val) * exp(-t * 140.0) * 0.4
		# 上行金色光芒分解和弦
		var chime: float = 0.0
		var notes: PackedFloat32Array = PackedFloat32Array([587.33, 880.0, 1174.66, 1760.0])
		for k: int in range(4):
			var st: float = 0.055 + float(k) * 0.06
			if t >= st:
				var dt: float = t - st
				chime += (sin(TAU_VAL * notes[k] * dt) + 0.3 * sin(TAU_VAL * notes[k] * 2.0 * dt)) * exp(-dt * 6.8) * 0.26
		buf[i] = strike + transient + chime
	return _pack_samples(buf, 0.84)


func _synth_slash(heavy: bool) -> AudioStreamWAV:
	var dur: float = 0.29 if heavy else 0.18
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 7079 if heavy else 7001
	var lp: float = 0.0
	var prev: float = 0.0
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = t / dur
		seed_val = _lcg_next(seed_val)
		var w: float = _lcg_float(seed_val)
		var hp: float = w - prev * (0.55 if heavy else 0.82)
		prev = w
		var sweep: float = (0.12 + 0.65 * sin(PI * minf(u * 1.4, 1.0)))
		lp += (hp - lp) * sweep
		var whoosh_env: float = minf(t * 48.0, 1.0) * exp(-t * (10.5 if heavy else 18.0))
		# 锋利刀刃高频啸叫
		var start_f: float = 980.0 if heavy else 1820.0
		var end_f: float = 135.0 if heavy else 380.0
		var f: float = lerpf(start_f, end_f, pow(u, 0.52))
		phase += TAU_VAL * f / float(SAMPLE_RATE)
		var blade: float = sin(phase) * exp(-t * (14.0 if heavy else 22.0)) * 0.45
		var impact: float = 0.0
		if heavy and t >= 0.035:
			var it: float = t - 0.035
			impact = sin(TAU_VAL * (120.0 * exp(-it * 14.0) + 46.0) * it) * exp(-it * 13.0) * 0.95
			impact += sin(TAU_VAL * 2180.0 * it) * exp(-it * 18.0) * 0.22
		buf[i] = lp * whoosh_env * 0.9 + blade + impact
	return _pack_samples(buf, 0.9 if heavy else 0.78)


func _synth_blunt_hit() -> AudioStreamWAV:
	var dur: float = 0.22
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 8087
	var lp: float = 0.0
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var f: float = 165.0 * exp(-t * 24.0) + 42.0
		phase += TAU_VAL * f / float(SAMPLE_RATE)
		var punch: float = tanh(sin(phase) * 1.8) * exp(-t * 17.0) * 0.92
		seed_val = _lcg_next(seed_val)
		lp += (_lcg_float(seed_val) - lp) * 0.28
		var crunch: float = lp * exp(-t * 36.0) * 0.65
		buf[i] = punch + crunch
	return _pack_samples(buf, 0.92)


func _synth_block_gain() -> AudioStreamWAV:
	var dur: float = 0.26
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 9091
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var body: float = sin(TAU_VAL * (195.0 * exp(-t * 12.0) + 115.0) * t) * exp(-t * 16.0) * 0.65
		# 金属盾牌清脆共鸣
		var clang: float = (
			sin(TAU_VAL * 540.0 * t) * 0.48
			+ sin(TAU_VAL * 812.0 * t) * 0.36
			+ sin(TAU_VAL * 1345.0 * t) * 0.25
			+ sin(TAU_VAL * 2190.0 * t) * 0.14
		) * exp(-t * 14.5)
		seed_val = _lcg_next(seed_val)
		var click: float = _lcg_float(seed_val) * exp(-t * 120.0) * 0.32
		buf[i] = body + clang + click
	return _pack_samples(buf, 0.82)


func _synth_block_break() -> AudioStreamWAV:
	var dur: float = 0.34
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 10099
	var prev: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		seed_val = _lcg_next(seed_val)
		var w: float = _lcg_float(seed_val)
		var hp: float = w - prev * 0.65
		prev = w
		var shatter: float = hp * exp(-t * 11.0) * 0.72
		var crack: float = sin(TAU_VAL * (135.0 * exp(-t * 16.0) + 48.0) * t) * exp(-t * 15.0) * 0.65
		# 碎片叮当声
		var shards: float = 0.0
		var freqs: PackedFloat32Array = PackedFloat32Array([1940.0, 2630.0, 1480.0, 3210.0, 1120.0])
		for k: int in range(5):
			var st: float = float(k) * 0.028
			if t >= st:
				var dt: float = t - st
				shards += sin(TAU_VAL * freqs[k] * dt) * exp(-dt * 26.0) * 0.24
		buf[i] = shatter + crack + shards
	return _pack_samples(buf, 0.88)


func _synth_buff() -> AudioStreamWAV:
	var dur: float = 0.38
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var notes: PackedFloat32Array = PackedFloat32Array([440.0, 554.37, 659.25, 880.0])
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = 0.0
		for k: int in range(4):
			var st: float = float(k) * 0.048
			if t >= st:
				var dt: float = t - st
				var env: float = minf(dt * 80.0, 1.0) * exp(-dt * 7.8)
				var f: float = notes[k]
				s += (sin(TAU_VAL * f * dt) + 0.32 * sin(TAU_VAL * f * 2.0 * dt) + 0.1 * sin(TAU_VAL * f * 3.0 * dt)) * env * 0.28
		buf[i] = s
	return _pack_samples(buf, 0.76)


func _synth_debuff() -> AudioStreamWAV:
	var dur: float = 0.38
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var ph1: float = 0.0
	var ph2: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var f1: float = 310.0 * exp(-t * 1.9) + 108.0
		var f2: float = f1 * 1.4142  # 减五度/三全音不安和声
		ph1 += TAU_VAL * f1 / float(SAMPLE_RATE)
		ph2 += TAU_VAL * f2 / float(SAMPLE_RATE)
		var env: float = minf(t * 35.0, 1.0) * exp(-t * 5.8)
		var wobble: float = 0.8 + 0.2 * sin(TAU_VAL * 19.0 * t)
		var v: float = (tanh(sin(ph1) * 1.5) * 0.55 + sin(ph2) * 0.42 + sin(ph1 * 0.5) * 0.3) * env * wobble
		buf[i] = v
	return _pack_samples(buf, 0.76)


func _synth_poison() -> AudioStreamWAV:
	var dur: float = 0.36
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 12011
	var prev: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		seed_val = _lcg_next(seed_val)
		var w: float = _lcg_float(seed_val)
		var hiss: float = (w - prev * 0.88) * minf(t * 25.0, 1.0) * exp(-t * 6.5) * 0.55
		prev = w
		var bubbles: float = 0.0
		var b_times: PackedFloat32Array = PackedFloat32Array([0.02, 0.09, 0.14, 0.21, 0.26])
		var b_freqs: PackedFloat32Array = PackedFloat32Array([320.0, 480.0, 390.0, 560.0, 440.0])
		for k: int in range(5):
			var dt: float = t - b_times[k]
			if dt >= 0.0 and dt < 0.065:
				var bf: float = b_freqs[k] + dt * 6200.0
				bubbles += sin(TAU_VAL * bf * dt) * sin(PI * dt / 0.065) * 0.38
		buf[i] = hiss + bubbles
	return _pack_samples(buf, 0.72)


func _synth_heal() -> AudioStreamWAV:
	var dur: float = 0.52
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var notes: PackedFloat32Array = PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.5])
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = 0.0
		for k: int in range(5):
			var st: float = float(k) * 0.062
			if t >= st:
				var dt: float = t - st
				var env: float = minf(dt * 55.0, 1.0) * exp(-dt * 5.6)
				var vib: float = 1.0 + 0.004 * sin(TAU_VAL * 6.0 * dt)
				var f: float = notes[k] * vib
				s += (sin(TAU_VAL * f * dt) + 0.25 * sin(TAU_VAL * f * 2.0 * dt)) * env * 0.26
		buf[i] = s
	return _pack_samples(buf, 0.72)


func _synth_gold() -> AudioStreamWAV:
	var dur: float = 0.30
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var starts: PackedFloat32Array = PackedFloat32Array([0.0, 0.055, 0.105])
	var bases: PackedFloat32Array = PackedFloat32Array([2380.0, 2960.0, 3520.0])
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = 0.0
		for k: int in range(3):
			var dt: float = t - starts[k]
			if dt >= 0.0:
				var f: float = bases[k]
				var env: float = exp(-dt * 18.0)
				s += (sin(TAU_VAL * f * dt) + 0.45 * sin(TAU_VAL * f * 1.38 * dt) + 0.25 * sin(TAU_VAL * f * 2.12 * dt)) * env * 0.34
		buf[i] = s
	return _pack_samples(buf, 0.74)


func _synth_potion() -> AudioStreamWAV:
	var dur: float = 0.36
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		# 瓶塞啵的一声
		var pop: float = 0.0
		if t < 0.055:
			pop = sin(TAU_VAL * (280.0 + t * 5200.0) * t) * sin(PI * t / 0.055) * 0.65
		# 药水咕嘟 + 魔法星光
		var glug: float = 0.0
		for k: int in range(3):
			var dt: float = t - (0.06 + float(k) * 0.06)
			if dt >= 0.0 and dt < 0.055:
				glug += sin(TAU_VAL * (420.0 + float(k) * 140.0 + dt * 3600.0) * dt) * sin(PI * dt / 0.055) * 0.42
		var magic: float = 0.0
		if t > 0.12:
			var mt: float = t - 0.12
			magic = (sin(TAU_VAL * 1174.66 * mt) + 0.5 * sin(TAU_VAL * 1760.0 * mt)) * exp(-mt * 9.5) * 0.3
		buf[i] = pop + glug + magic
	return _pack_samples(buf, 0.76)


func _synth_relic() -> AudioStreamWAV:
	var dur: float = 0.58
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(t * 70.0, 1.0) * exp(-t * 4.4)
		var bell: float = (
			sin(TAU_VAL * 587.33 * t) * 0.42
			+ sin(TAU_VAL * 880.0 * t) * 0.35
			+ sin(TAU_VAL * 1174.66 * t) * 0.25
			+ sin(TAU_VAL * 1760.0 * t) * 0.18
			+ sin(TAU_VAL * 2637.0 * t) * 0.10
		) * env
		var sub: float = sin(TAU_VAL * 293.66 * t) * exp(-t * 6.0) * 0.32
		buf[i] = bell + sub
	return _pack_samples(buf, 0.8)


func _synth_chest_open() -> AudioStreamWAV:
	var dur: float = 0.62
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 15151
	var chord: PackedFloat32Array = PackedFloat32Array([523.25, 659.25, 783.99, 1046.5])
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var latch: float = 0.0
		if t < 0.09:
			seed_val = _lcg_next(seed_val)
			latch = (sin(TAU_VAL * 310.0 * t) * 0.5 + _lcg_float(seed_val) * 0.35) * exp(-t * 36.0)
		var fanfare: float = 0.0
		for k: int in range(4):
			var dt: float = t - (0.09 + float(k) * 0.055)
			if dt >= 0.0:
				var f: float = chord[k]
				var env: float = minf(dt * 45.0, 1.0) * exp(-dt * 4.2)
				fanfare += (sin(TAU_VAL * f * dt) + 0.35 * sin(TAU_VAL * f * 2.0 * dt)) * env * 0.28
		buf[i] = latch + fanfare
	return _pack_samples(buf, 0.82)


func _synth_key_pickup() -> AudioStreamWAV:
	var dur: float = 0.45
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var freqs: PackedFloat32Array = PackedFloat32Array([987.77, 1318.5, 1975.53])
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = 0.0
		for k: int in range(3):
			var dt: float = t - float(k) * 0.055
			if dt >= 0.0:
				s += (sin(TAU_VAL * freqs[k] * dt) + 0.3 * sin(TAU_VAL * freqs[k] * 2.0 * dt)) * exp(-dt * 6.5) * 0.32
		buf[i] = s
	return _pack_samples(buf, 0.78)


func _synth_orb_lightning() -> AudioStreamWAV:
	var dur: float = 0.28
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 16001
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		seed_val = _lcg_next(seed_val)
		var w: float = _lcg_float(seed_val)
		var zap_f: float = 1900.0 * exp(-t * 11.0) + 180.0 + w * 260.0
		phase += TAU_VAL * zap_f / float(SAMPLE_RATE)
		var arc: float = signf(sin(phase)) * 0.45 * exp(-t * 13.0)
		var crack: float = w * exp(-t * 22.0) * (1.2 if absf(w) > 0.75 else 0.35)
		buf[i] = arc + crack * 0.65
	return _pack_samples(buf, 0.82)


func _synth_orb_frost() -> AudioStreamWAV:
	var dur: float = 0.34
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var partials: PackedFloat32Array = PackedFloat32Array([1567.98, 2349.32, 3135.96, 3951.07])
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = 0.0
		for k: int in range(4):
			var dt: float = t - float(k) * 0.022
			if dt >= 0.0:
				var f: float = partials[k]
				var mod: float = sin(TAU_VAL * f * 2.71 * dt) * exp(-dt * 24.0) * 1.4
				s += sin(TAU_VAL * f * dt + mod) * exp(-dt * 9.8) * 0.26
		buf[i] = s
	return _pack_samples(buf, 0.74)


func _synth_orb_dark() -> AudioStreamWAV:
	var dur: float = 0.42
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var ph: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = t / dur
		var f: float = 78.0 + 55.0 * sin(PI * u)
		ph += TAU_VAL * f / float(SAMPLE_RATE)
		var env: float = pow(sin(PI * u), 1.3)
		var fm: float = sin(ph * 1.498) * 1.2
		buf[i] = (sin(ph + fm * 0.5) * 0.68 + sin(ph * 2.0) * 0.25 + sin(ph * 0.5) * 0.4) * env
	return _pack_samples(buf, 0.8)


func _synth_orb_plasma() -> AudioStreamWAV:
	var dur: float = 0.38
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var ph: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = t / dur
		var f: float = 240.0 + 480.0 * pow(u, 0.7)
		ph += TAU_VAL * f / float(SAMPLE_RATE)
		var env: float = minf(t * 28.0, 1.0) * exp(-t * 5.2)
		buf[i] = (sin(ph) * 0.55 + sin(ph * 1.5) * 0.32 + sin(ph * 2.0) * 0.25) * env
	return _pack_samples(buf, 0.78)


func _synth_orb_evoke() -> AudioStreamWAV:
	var dur: float = 0.30
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var ph: float = 0.0
	var seed_val: int = 19001
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var f: float = 820.0 * exp(-t * 7.5) + 180.0
		ph += TAU_VAL * f / float(SAMPLE_RATE)
		var burst: float = (sin(ph) * 0.6 + sin(ph * 1.5) * 0.35) * exp(-t * 10.0)
		var spark: float = sin(TAU_VAL * 1320.0 * t) * exp(-t * 14.0) * 0.28
		seed_val = _lcg_next(seed_val)
		var puff: float = _lcg_float(seed_val) * exp(-t * 32.0) * 0.25
		buf[i] = burst + spark + puff
	return _pack_samples(buf, 0.84)


func _synth_stance_calm() -> AudioStreamWAV:
	var dur: float = 0.56
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(t * 18.0, 1.0) * exp(-t * 4.0)
		# 颂钵泛音（平静青莲）
		var bowl: float = (
			sin(TAU_VAL * 392.0 * t) * 0.50
			+ sin(TAU_VAL * 587.33 * t) * 0.28
			+ sin(TAU_VAL * 784.0 * t) * 0.20 * (0.7 + 0.3 * sin(TAU_VAL * 4.5 * t))
			+ sin(TAU_VAL * 1174.66 * t) * 0.10
		) * env
		buf[i] = bowl
	return _pack_samples(buf, 0.74)


func _synth_stance_wrath() -> AudioStreamWAV:
	var dur: float = 0.42
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 21011
	var lp: float = 0.0
	var ph: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var f: float = 110.0 + 65.0 * exp(-t * 5.0)
		ph += TAU_VAL * f / float(SAMPLE_RATE)
		var env: float = minf(t * 36.0, 1.0) * exp(-t * 5.4)
		var brass: float = tanh((sin(ph) + 0.6 * sin(ph * 2.0) + 0.45 * sin(ph * 3.0)) * 1.9) * 0.6
		seed_val = _lcg_next(seed_val)
		lp += (_lcg_float(seed_val) - lp) * 0.3
		var flame: float = lp * 0.55
		buf[i] = (brass + flame) * env
	return _pack_samples(buf, 0.88)


func _synth_stance_divinity() -> AudioStreamWAV:
	var dur: float = 0.68
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var chord: PackedFloat32Array = PackedFloat32Array([293.66, 440.0, 587.33, 739.99, 880.0, 1174.66])
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(t * 14.0, 1.0) * exp(-t * 3.2)
		var s: float = 0.0
		for k: int in range(6):
			var f: float = chord[k]
			var shimmer: float = 0.82 + 0.18 * sin(TAU_VAL * (3.2 + float(k) * 0.7) * t)
			s += sin(TAU_VAL * f * t) * shimmer * (0.28 / (1.0 + float(k) * 0.22))
		buf[i] = s * env
	return _pack_samples(buf, 0.84)


func _synth_turn_player() -> AudioStreamWAV:
	var dur: float = 0.28
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var n1: float = (sin(TAU_VAL * 440.0 * t) + 0.3 * sin(TAU_VAL * 880.0 * t)) * exp(-t * 14.0) * 0.48
		var n2: float = 0.0
		if t >= 0.075:
			var dt: float = t - 0.075
			n2 = (sin(TAU_VAL * 659.25 * dt) + 0.3 * sin(TAU_VAL * 1318.5 * dt)) * exp(-dt * 11.0) * 0.56
		buf[i] = n1 + n2
	return _pack_samples(buf, 0.68)


func _synth_turn_enemy() -> AudioStreamWAV:
	var dur: float = 0.34
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var ph: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var f: float = 115.0 * exp(-t * 8.0) + 54.0
		ph += TAU_VAL * f / float(SAMPLE_RATE)
		var drum: float = sin(ph) * exp(-t * 8.5) * 0.72
		var toll: float = (sin(TAU_VAL * 207.65 * t) + 0.4 * sin(TAU_VAL * 293.66 * t)) * exp(-t * 9.0) * 0.35
		buf[i] = drum + toll
	return _pack_samples(buf, 0.72)


func _synth_button_click() -> AudioStreamWAV:
	var dur: float = 0.048
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 24001
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = exp(-t * 85.0)
		seed_val = _lcg_next(seed_val)
		var tick: float = sin(TAU_VAL * (820.0 - t * 6500.0) * t) * 0.68 + _lcg_float(seed_val) * 0.25
		buf[i] = tick * env
	return _pack_samples(buf, 0.58)


func _synth_map_step() -> AudioStreamWAV:
	var dur: float = 0.14
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 24555
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		seed_val = _lcg_next(seed_val)
		lp += (_lcg_float(seed_val) - lp) * 0.24
		var step: float = (sin(TAU_VAL * 135.0 * t) * 0.55 + lp * 0.65) * exp(-t * 26.0)
		buf[i] = step
	return _pack_samples(buf, 0.64)


func _synth_error() -> AudioStreamWAV:
	var dur: float = 0.16
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = exp(-t * 20.0)
		buf[i] = (sin(TAU_VAL * 165.0 * t) + 0.6 * sin(TAU_VAL * 155.0 * t)) * env
	return _pack_samples(buf, 0.6)


func _synth_campfire() -> AudioStreamWAV:
	var dur: float = 0.56
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 25013
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = t / dur
		var env: float = sin(PI * u)
		seed_val = _lcg_next(seed_val)
		var w: float = _lcg_float(seed_val)
		lp += (w - lp) * 0.09
		var snap: float = w * 2.1 if absf(w) > 0.986 else 0.0
		buf[i] = (lp * 1.15 + snap * 0.45) * env
	return _pack_samples(buf, 0.68)


func _synth_victory() -> AudioStreamWAV:
	var dur: float = 0.82
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var notes: PackedFloat32Array = PackedFloat32Array([293.66, 369.99, 440.0, 587.33, 739.99, 880.0])
	var starts: PackedFloat32Array = PackedFloat32Array([0.0, 0.08, 0.16, 0.25, 0.25, 0.34])
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = 0.0
		for k: int in range(6):
			var dt: float = t - starts[k]
			if dt >= 0.0:
				var f: float = notes[k]
				var env: float = minf(dt * 38.0, 1.0) * exp(-dt * 3.4)
				s += (sin(TAU_VAL * f * dt) + 0.38 * sin(TAU_VAL * f * 2.0 * dt) + 0.14 * sin(TAU_VAL * f * 3.0 * dt)) * env * 0.25
		buf[i] = s
	return _pack_samples(buf, 0.86)


func _synth_defeat() -> AudioStreamWAV:
	var dur: float = 0.86
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var notes: PackedFloat32Array = PackedFloat32Array([293.66, 261.63, 220.0, 146.83])
	var starts: PackedFloat32Array = PackedFloat32Array([0.0, 0.18, 0.36, 0.50])
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = 0.0
		for k: int in range(4):
			var dt: float = t - starts[k]
			if dt >= 0.0:
				var f: float = notes[k]
				var env: float = minf(dt * 24.0, 1.0) * exp(-dt * 3.1)
				s += (sin(TAU_VAL * f * dt) + 0.42 * sin(TAU_VAL * f * 0.5 * dt) + 0.22 * sin(TAU_VAL * f * 1.5 * dt)) * env * 0.32
		buf[i] = s
	return _pack_samples(buf, 0.84)


func _synth_heart_beat() -> AudioStreamWAV:
	var dur: float = 0.52
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var lub: float = 0.0
		if t < 0.22:
			var f1: float = 78.0 * exp(-t * 14.0) + 34.0
			lub = sin(TAU_VAL * f1 * t) * minf(t * 95.0, 1.0) * exp(-t * 18.0) * 1.0
		var dub: float = 0.0
		if t >= 0.19:
			var dt: float = t - 0.19
			var f2: float = 68.0 * exp(-dt * 16.0) + 31.0
			dub = sin(TAU_VAL * f2 * dt) * minf(dt * 110.0, 1.0) * exp(-dt * 21.0) * 0.72
		buf[i] = tanh((lub + dub) * 1.35)
	return _pack_samples(buf, 0.94)


func _synth_boss_intro() -> AudioStreamWAV:
	var dur: float = 0.92
	var buf: PackedFloat32Array = _new_buf(dur)
	var n: int = buf.size()
	var seed_val: int = 29009
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(t * 16.0, 1.0) * exp(-t * 2.4)
		# 深沉号角 + 铜锣轰鸣
		var horn: float = tanh((sin(TAU_VAL * 73.42 * t) + 0.7 * sin(TAU_VAL * 110.0 * t) + 0.45 * sin(TAU_VAL * 146.83 * t) + 0.3 * sin(TAU_VAL * 207.65 * t)) * 1.55) * 0.58
		var gong: float = (sin(TAU_VAL * 192.0 * t) * 0.28 + sin(TAU_VAL * 268.0 * t) * 0.22 + sin(TAU_VAL * 381.0 * t) * 0.14) * exp(-t * 3.1)
		seed_val = _lcg_next(seed_val)
		lp += (_lcg_float(seed_val) - lp) * 0.11
		var rumble: float = lp * exp(-t * 2.8) * 0.55
		buf[i] = (horn + gong + rumble) * env
	return _pack_samples(buf, 0.92)
