extends Node

## 纯代码程序化循环暗黑奇幻氛围 BGM 管理器（无外部音频依赖，作为 Autoload `BgmManager` 使用）
## 采用整数周期频率对齐算法确保无缝循环，支持双通道平滑淡入淡出与按需缓存合成。
## 注意：按 Godot 4 规范不声明同名 class_name。

const SAMPLE_RATE: int = 16000
const LOOP_SEC: float = 8.0
const TAU_VAL: float = 6.283185307179586
const TRACK_LIST: PackedStringArray = [
	"title", "act1", "act2", "act3", "act4", "boss", "shop", "rest", "victory"
]

var volume: float = 0.52
var master_volume: float = 1.0
var muted: bool = false

var _cache: Dictionary = {}
var _player_a: AudioStreamPlayer = null
var _player_b: AudioStreamPlayer = null
var _active_slot: int = 0
var _gain_a: float = 0.0
var _gain_b: float = 0.0
var _fade_rate: float = 1.25
var _stopping: bool = false
var _current_track: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var target_bus: String = "BGM" if AudioServer.get_bus_index("BGM") >= 0 else "Master"
	_player_a = AudioStreamPlayer.new()
	_player_a.name = "BgmPlayerA"
	_player_a.bus = target_bus
	add_child(_player_a)

	_player_b = AudioStreamPlayer.new()
	_player_b.name = "BgmPlayerB"
	_player_b.bus = target_bus
	add_child(_player_b)
	_bind_optional_singletons()


func _bind_optional_singletons() -> void:
	var bus_node: Node = get_node_or_null("/root/EventBus")
	if bus_node != null:
		if bus_node.has_signal("bgm_requested"):
			var cb_bgm: Callable = _on_bgm_requested
			if not bus_node.is_connected("bgm_requested", cb_bgm):
				bus_node.connect("bgm_requested", cb_bgm)
		if bus_node.has_signal("settings_changed"):
			var cb_cfg: Callable = _sync_from_game_settings
			if not bus_node.is_connected("settings_changed", cb_cfg):
				bus_node.connect("settings_changed", cb_cfg)
	_sync_from_game_settings()


func _on_bgm_requested(track_id: String, fade_sec: float) -> void:
	var tid: String = track_id.strip_edges().to_lower()
	if tid == "" or tid == "stop" or tid == "none":
		stop(fade_sec)
	else:
		play_track(tid, fade_sec)


func _sync_from_game_settings() -> void:
	if AudioServer.get_bus_index("BGM") >= 0:
		set_volume(1.0)
		return
	var gs: Node = get_node_or_null("/root/GameSettings")
	if gs == null:
		return
	var bv: Variant = gs.get("bgm_volume")
	if bv != null:
		set_volume(float(bv))


func _process(delta: float) -> void:
	if _player_a == null or _player_b == null:
		return
	var target_a: float = 0.0
	var target_b: float = 0.0
	if not muted and not _stopping and _current_track != "":
		target_a = 1.0 if _active_slot == 0 else 0.0
		target_b = 1.0 if _active_slot == 1 else 0.0

	var step: float = delta * _fade_rate
	_gain_a = move_toward(_gain_a, target_a, step)
	_gain_b = move_toward(_gain_b, target_b, step)

	var base_vol: float = clampf(volume * master_volume, 0.0, 1.0)
	_update_player(_player_a, _gain_a * base_vol)
	_update_player(_player_b, _gain_b * base_vol)

	if _stopping and _gain_a <= 0.0005 and _gain_b <= 0.0005:
		_current_track = ""
		_stopping = false


func _update_player(player: AudioStreamPlayer, linear_vol: float) -> void:
	if linear_vol <= 0.0004:
		if player.playing:
			player.stop()
		player.volume_db = -80.0
	else:
		player.volume_db = linear_to_db(linear_vol)


## 切换并平滑淡入淡出指定主题音轨
func play_track(track_name: String, fade_sec: float = 0.8) -> void:
	if _player_a == null or _player_b == null or not is_inside_tree():
		_current_track = track_name
		return
	var key: String = track_name.to_lower()
	if not TRACK_LIST.has(key):
		key = "act1"
	if key == _current_track and not _stopping:
		return

	if DisplayServer.get_name() == "headless":
		_current_track = key
		return
	var stream: AudioStreamWAV = _get_or_build_track(key)
	if stream == null:
		return

	_current_track = key
	_stopping = false
	_fade_rate = 1.0 / maxf(fade_sec, 0.05)

	_active_slot = 1 - _active_slot
	var incoming: AudioStreamPlayer = _player_a if _active_slot == 0 else _player_b
	incoming.stream = stream

	if fade_sec <= 0.05:
		if _active_slot == 0:
			_gain_a = 1.0
			_gain_b = 0.0
			if _player_b.playing:
				_player_b.stop()
		else:
			_gain_a = 0.0
			_gain_b = 1.0
			if _player_a.playing:
				_player_a.stop()
		var base_vol: float = clampf(volume * master_volume, 0.0, 1.0)
		incoming.volume_db = linear_to_db(maxf(base_vol, 0.0001)) if not muted else -80.0
		if not muted and base_vol > 0.0004:
			incoming.play()
	else:
		if _active_slot == 0:
			_gain_a = 0.001
		else:
			_gain_b = 0.001
		incoming.volume_db = -72.0
		if not muted:
			incoming.play()


## 平滑停止背景音乐
func stop(fade_sec: float = 0.5) -> void:
	_stopping = true
	_fade_rate = 1.0 / maxf(fade_sec, 0.05)
	if fade_sec <= 0.05:
		_gain_a = 0.0
		_gain_b = 0.0
		if _player_a != null and _player_a.playing:
			_player_a.stop()
		if _player_b != null and _player_b.playing:
			_player_b.stop()
		_current_track = ""
		_stopping = false


func set_volume(linear: float) -> void:
	volume = clampf(linear, 0.0, 1.0)
	if not muted and _current_track != "" and not _stopping:
		_ensure_active_playing()


func get_volume() -> float:
	return volume


func set_master_volume(linear: float) -> void:
	master_volume = clampf(linear, 0.0, 1.0)


func set_muted(value: bool) -> void:
	muted = value
	if muted:
		if _player_a != null and _player_a.playing:
			_player_a.stop()
		if _player_b != null and _player_b.playing:
			_player_b.stop()
	elif _current_track != "" and not _stopping:
		_ensure_active_playing()


func is_muted() -> bool:
	return muted


func get_current_track() -> String:
	return _current_track


func get_track_names() -> PackedStringArray:
	return TRACK_LIST


## 可选：主动预热缓存全部主题音轨
func prebuild_all() -> void:
	for key: String in TRACK_LIST:
		_get_or_build_track(key)


func _ensure_active_playing() -> void:
	var active: AudioStreamPlayer = _player_a if _active_slot == 0 else _player_b
	if active != null and active.stream != null and not active.playing and is_inside_tree():
		active.play()


func _get_or_build_track(key: String) -> AudioStreamWAV:
	if _cache.has(key):
		return _cache[key] as AudioStreamWAV
	var wav: AudioStreamWAV = _build_track(key)
	_cache[key] = wav
	return wav


## 将频率对齐到循环时长的整数周期，彻底消除循环接缝爆音
func _snap(freq: float) -> float:
	var cycles: float = maxf(1.0, roundf(freq * LOOP_SEC))
	return cycles / LOOP_SEC


func _build_track(key: String) -> AudioStreamWAV:
	var n: int = int(roundf(LOOP_SEC * float(SAMPLE_RATE)))
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)

	var drone_freqs: PackedFloat32Array = PackedFloat32Array()
	var motif_freqs: PackedFloat32Array = PackedFloat32Array()
	var pulse_bpm: float = 0.0
	var wind_amt: float = 0.06
	var bright: float = 0.25
	var seed_val: int = 31337
	var heart_mode: bool = false
	var crackle_mode: bool = false
	var boss_mode: bool = false
	var pluck_decay: float = 2.6

	match key:
		"title":
			drone_freqs = PackedFloat32Array([73.42, 110.0, 146.83, 174.61, 220.0])  # Dm 宏伟尖塔
			motif_freqs = PackedFloat32Array([293.66, 0.0, 349.23, 329.63, 293.66, 0.0, 220.0, 261.63])
			wind_amt = 0.11
			bright = 0.28
			pluck_decay = 1.9
			seed_val = 1001
		"act1":
			drone_freqs = PackedFloat32Array([65.41, 98.0, 130.81, 155.56])  # Cm 塔底潮湿幽暗
			motif_freqs = PackedFloat32Array([261.63, 0.0, 277.18, 0.0, 311.13, 293.66, 261.63, 196.0])
			pulse_bpm = 60.0
			wind_amt = 0.09
			bright = 0.20
			pluck_decay = 2.5
			seed_val = 2002
		"act2":
			drone_freqs = PackedFloat32Array([82.41, 123.47, 164.81, 196.0, 246.94])  # Em 哥特城市
			motif_freqs = PackedFloat32Array([329.63, 392.0, 369.99, 329.63, 493.88, 0.0, 392.0, 369.99])
			pulse_bpm = 75.0
			wind_amt = 0.06
			bright = 0.34
			pluck_decay = 2.8
			seed_val = 3003
		"act3":
			drone_freqs = PackedFloat32Array([92.50, 130.81, 185.0, 220.0, 277.18])  # F# 异界深处
			motif_freqs = PackedFloat32Array([554.37, 0.0, 622.25, 493.88, 739.99, 0.0, 587.33, 554.37])
			wind_amt = 0.12
			bright = 0.42
			pluck_decay = 1.6
			seed_val = 4004
		"act4":
			drone_freqs = PackedFloat32Array([55.0, 82.41, 110.0, 116.54, 164.81])  # Am/b2 终幕腐化之心
			motif_freqs = PackedFloat32Array([220.0, 0.0, 233.08, 0.0, 207.65, 0.0, 164.81, 0.0])
			wind_amt = 0.08
			bright = 0.18
			heart_mode = true
			pluck_decay = 2.2
			seed_val = 5005
		"boss":
			drone_freqs = PackedFloat32Array([73.42, 110.0, 146.83, 174.61, 220.0])  # Dm 紧张Boss战
			motif_freqs = PackedFloat32Array([146.83, 174.61, 164.81, 146.83, 220.0, 207.65, 174.61, 164.81, 146.83, 174.61, 220.0, 233.08, 220.0, 174.61, 164.81, 130.81])
			pulse_bpm = 120.0
			wind_amt = 0.05
			bright = 0.48
			boss_mode = true
			pluck_decay = 4.6
			seed_val = 6006
		"shop":
			drone_freqs = PackedFloat32Array([98.0, 146.83, 196.0, 233.08])  # Gm Dorian 神秘商人
			motif_freqs = PackedFloat32Array([392.0, 440.0, 466.16, 392.0, 523.25, 466.16, 440.0, 349.23, 392.0, 466.16, 587.33, 523.25, 466.16, 440.0, 392.0, 293.66])
			pulse_bpm = 90.0
			wind_amt = 0.02
			bright = 0.36
			pluck_decay = 5.4
			seed_val = 7007
		"rest":
			drone_freqs = PackedFloat32Array([87.31, 130.81, 174.61, 220.0, 261.63])  # Fmaj 温暖营火
			motif_freqs = PackedFloat32Array([349.23, 0.0, 440.0, 523.25, 0.0, 392.0, 349.23, 261.63])
			wind_amt = 0.05
			bright = 0.22
			crackle_mode = true
			pluck_decay = 2.0
			seed_val = 8008
		"victory":
			drone_freqs = PackedFloat32Array([73.42, 110.0, 146.83, 185.0, 220.0, 293.66])  # Dmaj 凯旋光芒
			motif_freqs = PackedFloat32Array([440.0, 587.33, 739.99, 880.0, 739.99, 659.25, 587.33, 440.0])
			wind_amt = 0.04
			bright = 0.38
			pluck_decay = 1.8
			seed_val = 9009
		_:
			drone_freqs = PackedFloat32Array([65.41, 98.0, 130.81])
			motif_freqs = PackedFloat32Array([261.63, 0.0, 293.66, 0.0])

	# 对齐所有基础频率到整数循环周期
	var snapped_drone: PackedFloat32Array = PackedFloat32Array()
	snapped_drone.resize(drone_freqs.size())
	for d: int in range(drone_freqs.size()):
		snapped_drone[d] = _snap(drone_freqs[d])

	var motif_count: int = motif_freqs.size()
	var step_sec: float = LOOP_SEC / float(maxi(motif_count, 1))
	var inv_sr: float = 1.0 / float(SAMPLE_RATE)
	var beats_per_loop: float = maxf(1.0, roundf((pulse_bpm / 60.0) * LOOP_SEC)) if pulse_bpm > 0.0 else 0.0
	var beat_sec: float = LOOP_SEC / beats_per_loop if beats_per_loop > 0.0 else 1.0

	var lp_noise: float = 0.0
	var st: int = seed_val
	for i: int in range(n):
		var t: float = float(i) * inv_sr
		var lfo_slow: float = 0.78 + 0.22 * sin(TAU_VAL * (1.0 / LOOP_SEC) * t)
		var lfo_mid: float = 0.85 + 0.15 * sin(TAU_VAL * (2.0 / LOOP_SEC) * t + 1.1)

		# 1. 层叠低占用氛围铺底（Drone Pad）
		var pad: float = 0.0
		var d_cnt: int = snapped_drone.size()
		for d: int in range(d_cnt):
			var f: float = snapped_drone[d]
			var w_ang: float = TAU_VAL * f * t
			var breathe: float = 0.8 + 0.2 * sin(TAU_VAL * (float((d % 3) + 1) / LOOP_SEC) * t + float(d) * 1.4)
			var harmonic: float = sin(w_ang) + bright * 0.35 * sin(w_ang * 2.0)
			if boss_mode and d <= 1:
				harmonic = tanh(harmonic * 1.65)
			pad += harmonic * breathe * (0.30 / (1.0 + float(d) * 0.28))
		pad *= lfo_slow

		# 2. 稀疏旋律动机（钟琴 / 鲁特琴 / 竖琴音色）
		var mel: float = 0.0
		if motif_count > 0:
			var idx: int = int(floorf(t / step_sec)) % motif_count
			var mf: float = motif_freqs[idx]
			if mf > 1.0:
				var dt: float = t - float(idx) * step_sec
				var env: float = minf(dt * 42.0, 1.0) * exp(-dt * pluck_decay)
				# 尾音淡出避免音符切换卡嗒声
				var tail_fade: float = clampf((step_sec - dt) * 35.0, 0.0, 1.0)
				env *= tail_fade
				var ang: float = TAU_VAL * mf * dt
				mel = (sin(ang) + bright * 0.45 * sin(ang * 2.0) + bright * 0.16 * sin(ang * 3.0)) * env * (0.28 if not boss_mode else 0.32)

		# 3. 节奏脉动（战鼓 / 钟摆 / 心跳）
		var perc: float = 0.0
		if beats_per_loop > 0.0:
			var b_pos: float = fmod(t, beat_sec)
			var b_idx: int = int(floorf(t / beat_sec))
			var accent: float = 1.0 if (b_idx % 4 == 0) else (0.68 if (b_idx % 2 == 0) else 0.42)
			var drum_f: float = (92.0 if boss_mode else 72.0) * exp(-b_pos * 12.0) + 42.0
			perc = sin(TAU_VAL * drum_f * b_pos) * exp(-b_pos * (11.0 if boss_mode else 9.0)) * accent * (0.36 if boss_mode else 0.18)

		if heart_mode:
			var h_pos: float = fmod(t, 1.0)  # 8 秒恰好 8 次心跳
			if h_pos < 0.18:
				perc += sin(TAU_VAL * (64.0 * exp(-h_pos * 13.0) + 32.0) * h_pos) * exp(-h_pos * 17.0) * 0.48
			elif h_pos >= 0.22 and h_pos < 0.38:
				var hd: float = h_pos - 0.22
				perc += sin(TAU_VAL * (58.0 * exp(-hd * 15.0) + 29.0) * hd) * exp(-hd * 19.0) * 0.34

		# 4. 柔和风声 / 营火噼啪底噪
		st = (st * 1664525 + 1013904223) & 0x7FFFFFFF
		var white: float = (float(st) / 1073741823.5) - 1.0
		lp_noise += (white - lp_noise) * 0.035
		var noise_layer: float = lp_noise * wind_amt * lfo_mid
		if crackle_mode and absf(white) > 0.992:
			noise_layer += white * 0.16

		buf[i] = pad + mel + perc + noise_layer

	# 首尾 0.18 秒交叉平滑，消除底噪环回跳变
	var xf: int = mini(int(0.18 * float(SAMPLE_RATE)), n >> 3)
	for i: int in range(xf):
		var u: float = float(i) / float(xf)
		var head_v: float = buf[i]
		var tail_v: float = buf[n - xf + i]
		buf[i] = lerpf(tail_v, head_v, u)

	# 归一化并编码 16-bit PCM WAV
	var peak: float = 0.0001
	for i: int in range(n):
		var a: float = absf(buf[i])
		if a > peak:
			peak = a
	var scale: float = 0.62 / peak
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	for i: int in range(n):
		var v: float = clampf(buf[i] * scale, -0.99, 0.99)
		data.encode_s16(i * 2, int(roundf(v * 32767.0)))

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	wav.data = data
	return wav
