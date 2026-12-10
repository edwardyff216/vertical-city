class_name BgRenderer
extends Control

## 高氛围感程序化暗黑奇幻场景背景渲染器（零外部图片依赖）
## 支持按 Act (1..4) 与场景模式 ("combat", "boss", "rest", "shop", "treasure", "event", "title", "map", "neow") 切换。

const PARTICLE_COUNT: int = 58
const VIGNETTE_SHADER_PATH: String = "res://shaders/vignette_fog.gdshader"
const HEART_SHADER_PATH: String = "res://shaders/heart_pulse.gdshader"

var current_act: int = 1
var current_mode: String = "combat"
var dim_amount: float = 0.0

var _time: float = 0.0
var _heart_boost: float = 0.0
var _p_pos: PackedVector2Array = PackedVector2Array()
var _p_vel: PackedVector2Array = PackedVector2Array()
var _p_size: PackedFloat32Array = PackedFloat32Array()
var _p_phase: PackedFloat32Array = PackedFloat32Array()
var _p_kind: PackedInt32Array = PackedInt32Array()

var _fog_rect: ColorRect = null
var _fog_mat: ShaderMaterial = null
var _heart_rect: ColorRect = null
var _heart_mat: ShaderMaterial = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_init_shader_layers()
	_init_particles()
	_sync_shader_params()
	queue_redraw()


func _init_shader_layers() -> void:
	if ResourceLoader.exists(HEART_SHADER_PATH):
		var h_shader: Shader = load(HEART_SHADER_PATH) as Shader
		if h_shader != null:
			_heart_rect = ColorRect.new()
			_heart_rect.name = "HeartPulseBackdrop"
			_heart_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_heart_rect.show_behind_parent = true
			_heart_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			_heart_rect.color = Color.WHITE
			_heart_mat = ShaderMaterial.new()
			_heart_mat.shader = h_shader
			_heart_rect.material = _heart_mat
			_heart_rect.visible = false
			add_child(_heart_rect)

	if ResourceLoader.exists(VIGNETTE_SHADER_PATH):
		var v_shader: Shader = load(VIGNETTE_SHADER_PATH) as Shader
		if v_shader != null:
			_fog_rect = ColorRect.new()
			_fog_rect.name = "VignetteFogOverlay"
			_fog_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_fog_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			_fog_rect.color = Color.WHITE
			_fog_mat = ShaderMaterial.new()
			_fog_mat.shader = v_shader
			_fog_rect.material = _fog_mat
			add_child(_fog_rect)


func _init_particles() -> void:
	_p_pos.resize(PARTICLE_COUNT)
	_p_vel.resize(PARTICLE_COUNT)
	_p_size.resize(PARTICLE_COUNT)
	_p_phase.resize(PARTICLE_COUNT)
	_p_kind.resize(PARTICLE_COUNT)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 47471
	for i: int in range(PARTICLE_COUNT):
		_p_pos[i] = Vector2(rng.randf(), rng.randf())
		_p_vel[i] = Vector2(rng.randf_range(-0.016, 0.016), rng.randf_range(-0.048, -0.010))
		_p_size[i] = rng.randf_range(1.4, 4.4)
		_p_phase[i] = rng.randf_range(0.0, TAU)
		_p_kind[i] = i % 3


## 切换场景 Act (1..4) 与模式 ("combat", "boss", "rest", "shop", "treasure", "event", "title", "map", "neow")
func set_scene_mode(act: int, mode: String) -> void:
	current_act = clampi(act, 1, 4)
	current_mode = mode.to_lower()
	_sync_shader_params()
	queue_redraw()


func get_scene_mode() -> Dictionary:
	return {"act": current_act, "mode": current_mode}


func set_dim(amount: float) -> void:
	dim_amount = clampf(amount, 0.0, 0.9)
	queue_redraw()


## 终幕腐化之心心跳脉冲增强（供心脏攻击/回合心跳同步调用）
func trigger_heart_pulse(boost: float = 0.85) -> void:
	_heart_boost = maxf(_heart_boost, clampf(boost, 0.0, 1.5))


func _sync_shader_params() -> void:
	var is_act4_scene: bool = current_act == 4 and (current_mode == "combat" or current_mode == "boss")
	if _heart_rect != null:
		_heart_rect.visible = is_act4_scene
		if _heart_mat != null:
			_heart_mat.set_shader_parameter("pulse_speed", 1.05 if current_mode == "boss" else 0.85)
			_heart_mat.set_shader_parameter("pulse_intensity", 1.2 if current_mode == "boss" else 0.9)

	if _fog_mat != null:
		_fog_mat.set_shader_parameter("act_index", current_act)
		match current_mode:
			"title":
				_fog_mat.set_shader_parameter("use_custom_colors", 1.0)
				_fog_mat.set_shader_parameter("fog_color", Color(0.14, 0.22, 0.30, 1.0))
				_fog_mat.set_shader_parameter("fog_accent", Color(0.38, 0.28, 0.18, 1.0))
				_fog_mat.set_shader_parameter("vignette_color", Color(0.02, 0.03, 0.05, 1.0))
				_fog_mat.set_shader_parameter("fog_density", 0.32)
				_fog_mat.set_shader_parameter("vignette_strength", 0.56)
			"rest":
				_fog_mat.set_shader_parameter("use_custom_colors", 1.0)
				_fog_mat.set_shader_parameter("fog_color", Color(0.30, 0.16, 0.08, 1.0))
				_fog_mat.set_shader_parameter("fog_accent", Color(0.48, 0.26, 0.10, 1.0))
				_fog_mat.set_shader_parameter("vignette_color", Color(0.03, 0.018, 0.012, 1.0))
				_fog_mat.set_shader_parameter("fog_density", 0.26)
				_fog_mat.set_shader_parameter("vignette_strength", 0.72)
			"shop":
				_fog_mat.set_shader_parameter("use_custom_colors", 1.0)
				_fog_mat.set_shader_parameter("fog_color", Color(0.14, 0.16, 0.32, 1.0))
				_fog_mat.set_shader_parameter("fog_accent", Color(0.34, 0.20, 0.42, 1.0))
				_fog_mat.set_shader_parameter("vignette_color", Color(0.02, 0.018, 0.04, 1.0))
				_fog_mat.set_shader_parameter("fog_density", 0.24)
				_fog_mat.set_shader_parameter("vignette_strength", 0.68)
			"map":
				_fog_mat.set_shader_parameter("use_custom_colors", 0.0)
				_fog_mat.set_shader_parameter("fog_density", 0.18)
				_fog_mat.set_shader_parameter("vignette_strength", 0.58)
			"boss":
				_fog_mat.set_shader_parameter("use_custom_colors", 0.0)
				_fog_mat.set_shader_parameter("fog_density", 0.38)
				_fog_mat.set_shader_parameter("vignette_strength", 0.72)
			_:
				_fog_mat.set_shader_parameter("use_custom_colors", 0.0)
				_fog_mat.set_shader_parameter("fog_density", 0.30)
				_fog_mat.set_shader_parameter("vignette_strength", 0.62)


func _process(delta: float) -> void:
	_time += delta
	if _heart_boost > 0.0:
		_heart_boost = maxf(0.0, _heart_boost - delta * 2.2)
		if _heart_mat != null:
			_heart_mat.set_shader_parameter("beat_boost", _heart_boost)

	var speed_mult: float = 1.65 if current_mode == "rest" else (1.25 if current_mode == "boss" else 1.0)
	for i: int in range(PARTICLE_COUNT):
		var p: Vector2 = _p_pos[i]
		var v: Vector2 = _p_vel[i]
		var sway: float = sin(_time * 1.4 + _p_phase[i]) * 0.012
		if current_mode == "rest" and _p_kind[i] == 0:
			# 营火火星从中央底部升腾
			p.y += v.y * delta * 2.4
			p.x += (sway * 2.6 + (0.5 - p.x) * 0.05) * delta
			if p.y < 0.08 or p.x < 0.1 or p.x > 0.9:
				p = Vector2(0.5 + sin(_time * 17.0 + float(i)) * 0.065, 0.72 + fmod(float(i) * 0.013, 0.06))
		else:
			p.x += (v.x + sway) * delta * speed_mult
			p.y += v.y * delta * speed_mult
			if p.y < -0.04:
				p.y = 1.04
				p.x = fmod(absf(sin(float(i) * 12.9898 + _time * 0.31) * 43758.5453), 1.0)
			if p.x < -0.04:
				p.x = 1.04
			elif p.x > 1.04:
				p.x = -0.04
		_p_pos[i] = p

	queue_redraw()


func _draw() -> void:
	var sz: Vector2 = size
	if sz.x <= 2.0 or sz.y <= 2.0:
		return

	match current_mode:
		"title":
			_draw_title(sz)
		"rest":
			_draw_rest(sz)
		"shop":
			_draw_shop(sz)
		"treasure":
			_draw_treasure(sz)
		"event", "neow":
			_draw_event(sz, current_mode == "neow")
		"map":
			_draw_map_bg(sz)
		_:
			var is_boss: bool = current_mode == "boss"
			match current_act:
				1:
					_draw_act1(sz, is_boss)
				2:
					_draw_act2(sz, is_boss)
				3:
					_draw_act3(sz, is_boss)
				4:
					_draw_act4(sz, is_boss)
				_:
					_draw_act1(sz, is_boss)

	_draw_ambient_particles(sz)

	if dim_amount > 0.001:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.01, 0.01, 0.02, dim_amount))


func _draw_vgrad(rect: Rect2, top_col: Color, mid_col: Color, bot_col: Color, mid_t: float = 0.55) -> void:
	var x0: float = rect.position.x
	var x1: float = rect.end.x
	var y0: float = rect.position.y
	var ym: float = lerpf(rect.position.y, rect.end.y, mid_t)
	var y1: float = rect.end.y
	var pts1: PackedVector2Array = PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, ym), Vector2(x0, ym)])
	var col1: PackedColorArray = PackedColorArray([top_col, top_col, mid_col, mid_col])
	draw_polygon(pts1, col1)
	var pts2: PackedVector2Array = PackedVector2Array([Vector2(x0, ym), Vector2(x1, ym), Vector2(x1, y1), Vector2(x0, y1)])
	var col2: PackedColorArray = PackedColorArray([mid_col, mid_col, bot_col, bot_col])
	draw_polygon(pts2, col2)


func _draw_radial_glow(center: Vector2, radius: float, color: Color, rings: int = 5) -> void:
	for i: int in range(rings, 0, -1):
		var t: float = float(i) / float(rings)
		var r: float = radius * t
		var a: float = color.a * pow(1.0 - t + 1.0 / float(rings), 2.1) * 0.42
		draw_circle(center, r, Color(color.r, color.g, color.b, a))


func _draw_torch(pos: Vector2, scale_f: float, phase: float, flame_col: Color = Color(1.0, 0.52, 0.14)) -> void:
	var flicker: float = 0.88 + 0.12 * sin(_time * 11.3 + phase) + 0.06 * sin(_time * 23.7 + phase * 1.9)
	var sway: float = sin(_time * 7.8 + phase) * 3.8 * scale_f
	# 暖光晕
	_draw_radial_glow(pos + Vector2(sway * 0.4, -18.0 * scale_f), 118.0 * scale_f * flicker, Color(flame_col.r, flame_col.g, flame_col.b, 0.46), 6)
	# 铁制壁灯托架
	var iron: Color = Color(0.11, 0.10, 0.10)
	var iron_hi: Color = Color(0.26, 0.22, 0.19)
	draw_rect(Rect2(pos.x - 5.0 * scale_f, pos.y, 10.0 * scale_f, 34.0 * scale_f), iron)
	var cup: PackedVector2Array = PackedVector2Array([
		pos + Vector2(-13.0, -4.0) * scale_f,
		pos + Vector2(13.0, -4.0) * scale_f,
		pos + Vector2(7.0, 8.0) * scale_f,
		pos + Vector2(-7.0, 8.0) * scale_f
	])
	draw_colored_polygon(cup, iron)
	draw_line(pos + Vector2(-12.0, -4.0) * scale_f, pos + Vector2(12.0, -4.0) * scale_f, iron_hi, 2.0 * scale_f)
	# 外焰 / 中焰 / 白芯
	var h1: float = 38.0 * scale_f * flicker
	var outer: PackedVector2Array = PackedVector2Array([
		pos + Vector2(-10.0, -3.0) * scale_f,
		pos + Vector2(-12.0 * scale_f + sway * 0.35, -h1 * 0.45),
		pos + Vector2(sway, -h1),
		pos + Vector2(11.0 * scale_f + sway * 0.35, -h1 * 0.42),
		pos + Vector2(10.0, -3.0) * scale_f
	])
	draw_colored_polygon(outer, Color(flame_col.r, flame_col.g * 0.68, flame_col.b * 0.4, 0.92))
	var inner: PackedVector2Array = PackedVector2Array([
		pos + Vector2(-6.5, -3.0) * scale_f,
		pos + Vector2(-7.0 * scale_f + sway * 0.25, -h1 * 0.4),
		pos + Vector2(sway * 0.72, -h1 * 0.74),
		pos + Vector2(7.0 * scale_f + sway * 0.25, -h1 * 0.38),
		pos + Vector2(6.5, -3.0) * scale_f
	])
	draw_colored_polygon(inner, Color(1.0, 0.84, 0.28, 0.96))
	draw_circle(pos + Vector2(sway * 0.22, -10.0 * scale_f), 4.6 * scale_f * flicker, Color(1.0, 0.98, 0.86, 0.95))


func _draw_stone_arch(cx: float, bottom_y: float, half_w: float, arch_h: float, col: Color, outline: Color = Color(0, 0, 0, 0)) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	var spring_y: float = bottom_y - arch_h * 0.56
	pts.append(Vector2(cx - half_w, bottom_y))
	pts.append(Vector2(cx - half_w, spring_y))
	var segs: int = 16
	for i: int in range(segs + 1):
		var a: float = PI + PI * (float(i) / float(segs))
		var rx: float = cx + cos(a) * half_w
		var ry: float = spring_y + sin(a) * (arch_h * 0.44)
		pts.append(Vector2(rx, ry))
	pts.append(Vector2(cx + half_w, bottom_y))
	draw_colored_polygon(pts, col)
	if outline.a > 0.01:
		draw_polyline(pts, outline, 2.0, true)


## Act 1：塔底（苔藓石拱门、裂柱、远景尖塔通道、摇曳暖橙火把与幽绿雾光）
func _draw_act1(sz: Vector2, is_boss: bool) -> void:
	var w: float = sz.x
	var h: float = sz.y
	var floor_y: float = h * 0.67

	# 天花板与远景幽绿褐渐变
	var top_c: Color = Color(0.055, 0.085, 0.072) if not is_boss else Color(0.085, 0.065, 0.055)
	var mid_c: Color = Color(0.11, 0.19, 0.155) if not is_boss else Color(0.17, 0.145, 0.105)
	var low_c: Color = Color(0.17, 0.25, 0.20) if not is_boss else Color(0.24, 0.19, 0.13)
	_draw_vgrad(Rect2(0.0, 0.0, w, floor_y), top_c, mid_c, low_c, 0.58)

	# 远景透视尖塔通道（层叠石拱）
	var cx: float = w * 0.5
	_draw_radial_glow(Vector2(cx, floor_y * 0.66), w * 0.24, Color(0.30, 0.56, 0.42, 0.42) if not is_boss else Color(0.68, 0.42, 0.18, 0.46), 6)
	for depth: int in range(4):
		var t: float = float(depth) / 3.0
		var aw: float = lerpf(w * 0.42, w * 0.12, t)
		var ah: float = lerpf(h * 0.62, h * 0.25, t)
		var ay: float = lerpf(floor_y + 12.0, floor_y - 26.0, t)
		var col: Color = Color(0.08, 0.12, 0.10).lerp(Color(0.20, 0.32, 0.25), t * 0.85)
		if is_boss:
			col = Color(0.10, 0.09, 0.08).lerp(Color(0.28, 0.22, 0.14), t * 0.85)
		# 绘制厚石拱框架（左右壁+顶拱外遮罩）
		_draw_stone_arch(cx, ay, aw + 32.0 * (1.0 - t * 0.5), ah + 28.0 * (1.0 - t * 0.5), col.darkened(0.28))
		_draw_stone_arch(cx, ay, aw, ah, col.lightened(0.08), Color(0.28, 0.42, 0.34, 0.24))

	# 远景石墙砖缝纹理
	var brick_col: Color = Color(0.04, 0.065, 0.055, 0.38)
	for row: int in range(7):
		var by: float = float(row) * (floor_y / 7.0)
		draw_line(Vector2(0.0, by), Vector2(w, by), brick_col, 1.5)
		var offset: float = 48.0 if (row % 2 == 0) else 0.0
		for col_i: int in range(14):
			var bx: float = float(col_i) * (w / 13.0) + offset
			draw_line(Vector2(bx, by), Vector2(bx, by + floor_y / 7.0), brick_col, 1.2)

	# 地面碎石板
	_draw_vgrad(Rect2(0.0, floor_y, w, h - floor_y), Color(0.13, 0.145, 0.12), Color(0.085, 0.095, 0.08), Color(0.04, 0.045, 0.04), 0.45)
	draw_line(Vector2(0.0, floor_y), Vector2(w, floor_y), Color(0.25, 0.34, 0.27, 0.55), 3.0)
	# 透视地砖接缝
	for i: int in range(-6, 7):
		var top_x: float = cx + float(i) * (w * 0.075)
		var bot_x: float = cx + float(i) * (w * 0.165)
		draw_line(Vector2(top_x, floor_y), Vector2(bot_x, h), Color(0.035, 0.045, 0.04, 0.62), 2.0)
	for r: int in range(1, 5):
		var rt: float = pow(float(r) / 5.0, 1.45)
		var ry: float = lerpf(floor_y, h, rt)
		draw_line(Vector2(0.0, ry), Vector2(w, ry), Color(0.035, 0.045, 0.04, 0.52), 1.8)

	# 地面柔光池（玩家与怪物站位区）
	_draw_radial_glow(Vector2(w * 0.28, floor_y + 24.0), w * 0.16, Color(0.45, 0.35, 0.20, 0.24), 4)
	_draw_radial_glow(Vector2(w * 0.72, floor_y + 24.0), w * 0.19, Color(0.28, 0.48, 0.36, 0.25), 4)

	# 裂纹石柱 + 苔藓垂藤
	var pillar_xs: PackedFloat32Array = PackedFloat32Array([0.07, 0.21, 0.79, 0.93])
	var pillar_ws: PackedFloat32Array = PackedFloat32Array([92.0, 62.0, 62.0, 92.0])
	var sx: float = w / 1920.0
	for i: int in range(4):
		var px: float = w * pillar_xs[i]
		var pw: float = pillar_ws[i] * sx
		var is_outer: bool = i == 0 or i == 3
		var base_y: float = floor_y + (34.0 if is_outer else 8.0)
		var pcol: Color = Color(0.075, 0.095, 0.082) if is_outer else Color(0.095, 0.125, 0.105)
		draw_rect(Rect2(px - pw * 0.5, 0.0, pw, base_y), pcol)
		# 受光边缘高光（朝向火把/中心）
		var side_sign: float = 1.0 if px < cx else -1.0
		var edge_x: float = px + side_sign * (pw * 0.44)
		draw_line(Vector2(edge_x, 0.0), Vector2(edge_x, base_y), Color(0.42, 0.34, 0.22, 0.35), 4.0 * sx)
		# 柱础与柱头
		draw_rect(Rect2(px - pw * 0.64, base_y - 24.0, pw * 1.28, 28.0), pcol.darkened(0.25))
		draw_rect(Rect2(px - pw * 0.62, 0.0, pw * 1.24, 42.0), pcol.darkened(0.2))
		# 裂纹
		var crack: PackedVector2Array = PackedVector2Array([
			Vector2(px - pw * 0.2, base_y * 0.28),
			Vector2(px + pw * 0.08, base_y * 0.36),
			Vector2(px - pw * 0.12, base_y * 0.44),
			Vector2(px + pw * 0.18, base_y * 0.51)
		])
		draw_polyline(crack, Color(0.025, 0.035, 0.03, 0.8), 2.0)
		# 苔藓块
		var moss_c: Color = Color(0.14, 0.27, 0.16, 0.78)
		draw_circle(Vector2(px - pw * 0.28, base_y - 26.0), pw * 0.26, moss_c)
		draw_circle(Vector2(px + pw * 0.22, base_y - 16.0), pw * 0.2, moss_c.darkened(0.15))

	# 垂吊藤蔓（轻微摇曳）
	var vine_xs: PackedFloat32Array = PackedFloat32Array([0.13, 0.30, 0.43, 0.61, 0.71, 0.86])
	for i: int in range(vine_xs.size()):
		var vx: float = w * vine_xs[i]
		var vlen: float = h * (0.14 + fmod(float(i) * 0.073, 0.14))
		var vpts: PackedVector2Array = PackedVector2Array()
		for s: int in range(7):
			var st: float = float(s) / 6.0
			var sw: float = sin(_time * 1.3 + float(i) * 1.7 + st * 2.2) * (10.0 * st)
			vpts.append(Vector2(vx + sw, st * vlen))
		draw_polyline(vpts, Color(0.11, 0.21, 0.13, 0.75), 3.0, true)

	# 摇曳暖橙火把
	var torch_s: float = clampf(sx, 0.65, 1.3)
	_draw_torch(Vector2(w * 0.21, h * 0.38), torch_s * 1.05, 0.3)
	_draw_torch(Vector2(w * 0.79, h * 0.38), torch_s * 1.05, 2.4)
	_draw_torch(Vector2(w * 0.365, h * 0.44), torch_s * 0.72, 4.1)
	_draw_torch(Vector2(w * 0.635, h * 0.44), torch_s * 0.72, 5.6)
	if is_boss:
		# Boss 战额外仪式旗帜与中央双火盆
		for side: int in [-1, 1]:
			var bx: float = cx + float(side) * w * 0.16
			var banner: PackedVector2Array = PackedVector2Array([
				Vector2(bx - 28.0 * sx, 0.0), Vector2(bx + 28.0 * sx, 0.0),
				Vector2(bx + 24.0 * sx, h * 0.26), Vector2(bx, h * 0.32),
				Vector2(bx - 24.0 * sx, h * 0.26)
			])
			draw_colored_polygon(banner, Color(0.32, 0.12, 0.11, 0.9))
			draw_polyline(banner, Color(0.68, 0.50, 0.22, 0.6), 2.0, true)
			_draw_torch(Vector2(bx, floor_y - 22.0), torch_s * 0.92, float(side) * 1.9, Color(1.0, 0.44, 0.10))


## Act 2：城市（哥特高架桥、彩绘玻璃残窗、金色雾霾与吊灯）
func _draw_act2(sz: Vector2, is_boss: bool) -> void:
	var w: float = sz.x
	var h: float = sz.y
	var floor_y: float = h * 0.68
	var sx: float = w / 1920.0

	# 金灰蓝哥特雾霾天空
	_draw_vgrad(
		Rect2(0.0, 0.0, w, floor_y),
		Color(0.09, 0.12, 0.18),
		Color(0.21, 0.24, 0.29),
		Color(0.42, 0.35, 0.22) if not is_boss else Color(0.49, 0.33, 0.18),
		0.56
	)

	# 远景城市尖塔群与时钟塔剪影
	var skyline_c: Color = Color(0.11, 0.13, 0.18, 0.78)
	var towers: PackedFloat32Array = PackedFloat32Array([0.08, 0.17, 0.29, 0.41, 0.52, 0.64, 0.75, 0.87, 0.95])
	for i: int in range(towers.size()):
		var tx: float = w * towers[i]
		var tw: float = (58.0 + fmod(float(i) * 37.0, 48.0)) * sx
		var th: float = h * (0.28 + fmod(float(i) * 0.11, 0.24))
		draw_rect(Rect2(tx - tw * 0.5, floor_y - th, tw, th), skyline_c)
		var spire: PackedVector2Array = PackedVector2Array([
			Vector2(tx - tw * 0.55, floor_y - th),
			Vector2(tx, floor_y - th - tw * 1.35),
			Vector2(tx + tw * 0.55, floor_y - th)
		])
		draw_colored_polygon(spire, skyline_c)

	# 远景哥特高架桥
	var bridge_y: float = h * 0.44
	var bridge_c: Color = Color(0.13, 0.145, 0.19, 0.88)
	draw_rect(Rect2(0.0, bridge_y, w, h * 0.05), bridge_c)
	var span_cnt: int = 8
	var span_w: float = w / float(span_cnt)
	for i: int in range(span_cnt + 1):
		var px: float = float(i) * span_w
		draw_rect(Rect2(px - 18.0 * sx, bridge_y, 36.0 * sx, floor_y - bridge_y), bridge_c)
		if i < span_cnt:
			var mid_x: float = px + span_w * 0.5
			var arch_pts: PackedVector2Array = PackedVector2Array([
				Vector2(px, bridge_y + 18.0),
				Vector2(px + span_w, bridge_y + 18.0),
				Vector2(px + span_w, bridge_y + 74.0),
				Vector2(mid_x + span_w * 0.25, bridge_y + 38.0),
				Vector2(mid_x, bridge_y + 28.0),
				Vector2(mid_x - span_w * 0.25, bridge_y + 38.0),
				Vector2(px, bridge_y + 74.0)
			])
			draw_colored_polygon(arch_pts, bridge_c)

	# 大教堂背景墙与三扇彩绘玻璃残窗
	var wall_c: Color = Color(0.085, 0.095, 0.13, 0.92)
	draw_rect(Rect2(0.0, 0.0, w, h * 0.11), wall_c)
	var win_xs: PackedFloat32Array = PackedFloat32Array([0.24, 0.50, 0.76])
	for i: int in range(3):
		var wx: float = w * win_xs[i]
		var ww: float = (86.0 if i == 1 else 62.0) * sx
		var wh: float = (h * 0.45 if i == 1 else h * 0.36)
		var wy: float = floor_y - h * 0.07
		# 彩绘玻璃暖金+蓝紫发光背板
		var glass_col: Color = Color(0.76, 0.62, 0.30, 0.52) if i == 1 else Color(0.46, 0.56, 0.70, 0.42)
		_draw_stone_arch(wx, wy, ww + 14.0 * sx, wh + 14.0 * sx, Color(0.06, 0.07, 0.10))
		_draw_stone_arch(wx, wy, ww, wh, glass_col, Color(0.88, 0.74, 0.42, 0.45))
		# 彩窗色块拼接
		var pane_cols: Array[Color] = [
			Color(0.28, 0.44, 0.68, 0.55),
			Color(0.72, 0.54, 0.22, 0.55),
			Color(0.55, 0.22, 0.28, 0.48)
		]
		for p: int in range(3):
			var py: float = wy - wh * (0.22 + float(p) * 0.20)
			draw_rect(Rect2(wx - ww * 0.72, py - 24.0, ww * 1.44, 38.0), pane_cols[(i + p) % 3])
		# 窗棂铅条
		draw_line(Vector2(wx, wy - wh), Vector2(wx, wy), Color(0.07, 0.08, 0.11), 3.5 * sx)
		draw_line(Vector2(wx - ww * 0.5, wy - wh * 0.8), Vector2(wx - ww * 0.5, wy), Color(0.07, 0.08, 0.11), 2.0 * sx)
		draw_line(Vector2(wx + ww * 0.5, wy - wh * 0.8), Vector2(wx + ww * 0.5, wy), Color(0.07, 0.08, 0.11), 2.0 * sx)
		for bar: int in range(1, 5):
			var by: float = wy - wh * (float(bar) * 0.19)
			draw_line(Vector2(wx - ww, by), Vector2(wx + ww, by), Color(0.07, 0.08, 0.11), 2.2 * sx)
		# 斜射金色丁达尔光束
		var beam: PackedVector2Array = PackedVector2Array([
			Vector2(wx - ww * 0.85, wy - wh * 0.7),
			Vector2(wx + ww * 0.85, wy - wh * 0.7),
			Vector2(wx + ww * 2.4, h * 0.96),
			Vector2(wx - ww * 0.2, h * 0.96)
		])
		var b_alpha: float = (0.09 if i == 1 else 0.055) * (0.9 + 0.1 * sin(_time * 0.8 + float(i)))
		var b_top: Color = Color(0.95, 0.80, 0.45, b_alpha)
		var b_bot: Color = Color(0.95, 0.80, 0.45, 0.0)
		draw_polygon(beam, PackedColorArray([b_top, b_top, b_bot, b_bot]))

	# 磨损大理石方格地面
	_draw_vgrad(Rect2(0.0, floor_y, w, h - floor_y), Color(0.18, 0.185, 0.21), Color(0.11, 0.115, 0.14), Color(0.055, 0.06, 0.075), 0.45)
	draw_line(Vector2(0.0, floor_y), Vector2(w, floor_y), Color(0.62, 0.54, 0.36, 0.48), 3.0)
	var cx: float = w * 0.5
	for i: int in range(-7, 8):
		draw_line(Vector2(cx + float(i) * w * 0.068, floor_y), Vector2(cx + float(i) * w * 0.15, h), Color(0.05, 0.055, 0.075, 0.58), 1.8)
	for r: int in range(1, 5):
		var ry: float = lerpf(floor_y, h, pow(float(r) / 5.0, 1.4))
		draw_line(Vector2(0.0, ry), Vector2(w, ry), Color(0.05, 0.055, 0.075, 0.52), 1.8)

	# 悬垂铁艺吊灯（柔和摆动）
	var chand_xs: PackedFloat32Array = PackedFloat32Array([0.16, 0.50, 0.84])
	for i: int in range(3):
		var sway_x: float = sin(_time * 0.85 + float(i) * 1.9) * 8.0 * sx
		var top_p: Vector2 = Vector2(w * chand_xs[i], 0.0)
		var base_p: Vector2 = Vector2(w * chand_xs[i] + sway_x, h * (0.20 if i == 1 else 0.26))
		draw_line(top_p, base_p, Color(0.08, 0.08, 0.10), 3.0 * sx)
		var ring_w: float = (98.0 if i == 1 else 70.0) * sx
		draw_line(base_p + Vector2(-ring_w, 12.0), base_p + Vector2(ring_w, 12.0), Color(0.12, 0.11, 0.10), 5.0 * sx)
		draw_line(base_p, base_p + Vector2(-ring_w * 0.82, 12.0), Color(0.12, 0.11, 0.10), 2.0 * sx)
		draw_line(base_p, base_p + Vector2(ring_w * 0.82, 12.0), Color(0.12, 0.11, 0.10), 2.0 * sx)
		for c_i: int in range(-2, 3):
			var cp: Vector2 = base_p + Vector2(float(c_i) * ring_w * 0.44, 6.0)
			var flick: float = 0.88 + 0.12 * sin(_time * 10.0 + float(i * 5 + c_i))
			_draw_radial_glow(cp + Vector2(0.0, -8.0), 42.0 * sx * flick, Color(1.0, 0.78, 0.34, 0.36), 4)
			draw_circle(cp + Vector2(0.0, -6.0), 3.8 * sx * flick, Color(1.0, 0.94, 0.70))

	# 左右哥特扶壁柱
	for side: int in [-1, 1]:
		var px: float = w * 0.045 if side == -1 else w * 0.955
		draw_rect(Rect2(px - 44.0 * sx, 0.0, 88.0 * sx, h), Color(0.06, 0.068, 0.095))
		draw_line(Vector2(px - float(side) * 44.0 * sx, 0.0), Vector2(px - float(side) * 44.0 * sx, h), Color(0.55, 0.48, 0.32, 0.32), 3.0)
		if is_boss:
			var bx: float = cx + float(side) * w * 0.34
			var flag: PackedVector2Array = PackedVector2Array([
				Vector2(bx - 30.0 * sx, 0.0), Vector2(bx + 30.0 * sx, 0.0),
				Vector2(bx + 26.0 * sx, h * 0.34), Vector2(bx, h * 0.41), Vector2(bx - 26.0 * sx, h * 0.34)
			])
			draw_colored_polygon(flag, Color(0.42, 0.11, 0.14, 0.92))
			draw_polyline(flag, Color(0.88, 0.72, 0.30, 0.75), 2.5, true)


## Act 3：深处（扭曲几何巨石、漂浮发光符文环、异界青紫星云）
func _draw_act3(sz: Vector2, is_boss: bool) -> void:
	var w: float = sz.x
	var h: float = sz.y
	var floor_y: float = h * 0.69
	var cx: float = w * 0.5
	var sx: float = w / 1920.0

	# 异界青紫星云背景
	_draw_vgrad(Rect2(0.0, 0.0, w, h), Color(0.045, 0.025, 0.095), Color(0.14, 0.08, 0.24), Color(0.04, 0.12, 0.16), 0.55)
	_draw_radial_glow(Vector2(w * 0.32, h * 0.28), w * 0.34, Color(0.44, 0.16, 0.66, 0.34), 6)
	_draw_radial_glow(Vector2(w * 0.68, h * 0.36), w * 0.32, Color(0.12, 0.58, 0.64, 0.32), 6)
	_draw_radial_glow(Vector2(cx, h * 0.38), w * (0.28 if is_boss else 0.20), Color(0.38, 0.82, 0.88, 0.22), 5)

	# 闪烁远景星点
	for i: int in range(36):
		var st_x: float = fmod(absf(sin(float(i) * 78.233) * 43758.5453), 1.0) * w
		var st_y: float = fmod(absf(sin(float(i) * 19.191) * 19283.123), 1.0) * (floor_y * 0.92)
		var tw: float = 0.35 + 0.65 * (0.5 + 0.5 * sin(_time * (1.8 + fmod(float(i), 3.0)) + float(i)))
		var scol: Color = Color(0.75, 0.95, 1.0, tw * 0.75) if (i % 2 == 0) else Color(0.92, 0.72, 1.0, tw * 0.7)
		draw_circle(Vector2(st_x, st_y), (1.3 + fmod(float(i), 2.2)) * sx, scol)

	# 巨大旋转发光符文环（星盘）
	var ring_center: Vector2 = Vector2(cx, h * 0.35)
	var base_r: float = (210.0 if is_boss else 155.0) * sx
	for r_idx: int in range(3):
		var rr: float = base_r * (0.58 + float(r_idx) * 0.26)
		var dir: float = 1.0 if (r_idx % 2 == 0) else -1.0
		var rot: float = _time * (0.22 - float(r_idx) * 0.04) * dir
		var rcol: Color = Color(0.32, 0.92, 0.96, 0.42 - float(r_idx) * 0.08) if r_idx != 1 else Color(0.84, 0.42, 0.98, 0.38)
		draw_arc(ring_center, rr, 0.0, TAU, 56, rcol, 2.2 * sx, true)
		var marks: int = 8 + r_idx * 4
		for m: int in range(marks):
			var ang: float = rot + TAU * (float(m) / float(marks))
			var p1: Vector2 = ring_center + Vector2(cos(ang), sin(ang)) * (rr - 9.0 * sx)
			var p2: Vector2 = ring_center + Vector2(cos(ang), sin(ang)) * (rr + 9.0 * sx)
			draw_line(p1, p2, rcol.lightened(0.25), 2.0 * sx)
			if m % 2 == 0:
				var gem: Vector2 = ring_center + Vector2(cos(ang), sin(ang)) * rr
				draw_circle(gem, 3.8 * sx, Color(0.85, 0.98, 1.0, 0.65))

	# 漂浮扭曲几何巨石（八面体/方尖碑）
	var mono_x: PackedFloat32Array = PackedFloat32Array([0.11, 0.25, 0.39, 0.62, 0.77, 0.90])
	var mono_y: PackedFloat32Array = PackedFloat32Array([0.36, 0.24, 0.42, 0.40, 0.25, 0.38])
	var mono_s: PackedFloat32Array = PackedFloat32Array([1.15, 0.78, 0.62, 0.68, 0.85, 1.18])
	for i: int in range(6):
		var bob: float = sin(_time * (0.7 + float(i) * 0.13) + float(i) * 1.6) * 14.0
		var mc: Vector2 = Vector2(w * mono_x[i], h * mono_y[i] + bob)
		var ms: float = mono_s[i] * sx
		var tilt: float = sin(float(i) * 2.1) * 0.22
		var local: Array[Vector2] = [
			Vector2(0.0, -145.0),
			Vector2(42.0, -35.0),
			Vector2(30.0, 115.0),
			Vector2(0.0, 155.0),
			Vector2(-36.0, 95.0),
			Vector2(-46.0, -25.0)
		]
		var poly: PackedVector2Array = PackedVector2Array()
		for lp: Vector2 in local:
			poly.append(mc + lp.rotated(tilt) * ms)
		draw_colored_polygon(poly, Color(0.08, 0.065, 0.14))
		# 亮面刻面
		var facet: PackedVector2Array = PackedVector2Array([poly[0], poly[1], poly[2], poly[3]])
		draw_colored_polygon(facet, Color(0.14, 0.12, 0.24, 0.85))
		var rune_col: Color = Color(0.28, 0.92, 0.96, 0.55) if i % 2 == 0 else Color(0.84, 0.38, 0.98, 0.52)
		draw_polyline(poly, rune_col, 1.8, true)
		# 巨石中央发光符文刻线
		draw_line(mc + Vector2(0.0, -70.0).rotated(tilt) * ms, mc + Vector2(0.0, 72.0).rotated(tilt) * ms, rune_col, 2.2 * ms)
		draw_circle(mc + Vector2(0.0, -12.0).rotated(tilt) * ms, 7.0 * ms, rune_col.lightened(0.3))

	# 悬浮异界碎石平台地面
	var plat: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, floor_y + 18.0),
		Vector2(w * 0.14, floor_y - 6.0),
		Vector2(w * 0.86, floor_y - 6.0),
		Vector2(w, floor_y + 18.0),
		Vector2(w, h),
		Vector2(0.0, h)
	])
	draw_colored_polygon(plat, Color(0.08, 0.08, 0.13))
	draw_polyline(PackedVector2Array([plat[0], plat[1], plat[2], plat[3]]), Color(0.32, 0.86, 0.92, 0.58), 3.0, true)
	# 地面六边形几何能量刻线
	for i: int in range(-5, 6):
		var tx: float = cx + float(i) * w * 0.09
		var bx: float = cx + float(i) * w * 0.17
		draw_line(Vector2(tx, floor_y), Vector2(bx, h), Color(0.32, 0.72, 0.82, 0.16), 1.6)


## Act 4：终幕（暗红血管石廊、缓慢跳动的巨型腐化之心剪影与绯红微粒）
func _draw_act4(sz: Vector2, is_boss: bool) -> void:
	var w: float = sz.x
	var h: float = sz.y
	var floor_y: float = h * 0.69
	var cx: float = w * 0.5
	var sx: float = w / 1920.0

	# 若 heart_pulse 着色器不可用，绘制暗红底色；可用时仅轻叠加保留着色器脉动血管
	var bg_alpha: float = 0.24 if (_heart_rect != null and _heart_rect.visible) else 1.0
	_draw_vgrad(
		Rect2(0.0, 0.0, w, h),
		Color(0.055, 0.012, 0.022, bg_alpha),
		Color(0.16, 0.025, 0.045, bg_alpha),
		Color(0.045, 0.008, 0.015, bg_alpha),
		0.48
	)

	# 同步双搏动心跳（lub-dub）
	var cyc: float = fmod(_time * (1.05 if is_boss else 0.85), 1.0)
	var beat: float = exp(-pow((cyc - 0.14) / 0.055, 2.0)) + 0.68 * exp(-pow((cyc - 0.31) / 0.048, 2.0))
	beat += _heart_boost

	# 远景巨型腐化之心剪影（当非Boss战或在远景深处搏动）
	var hc: Vector2 = Vector2(cx, h * 0.39)
	var hs: float = (1.0 + beat * 0.055) * sx * (1.15 if is_boss else 0.92)
	_draw_radial_glow(hc, 310.0 * hs, Color(0.86, 0.12, 0.24, 0.36 + beat * 0.18), 6)
	var heart_poly: PackedVector2Array = PackedVector2Array([
		hc + Vector2(0.0, -142.0) * hs,
		hc + Vector2(88.0, -172.0) * hs,
		hc + Vector2(146.0, -76.0) * hs,
		hc + Vector2(118.0, 48.0) * hs,
		hc + Vector2(14.0, 158.0) * hs,
		hc + Vector2(-18.0, 146.0) * hs,
		hc + Vector2(-124.0, 38.0) * hs,
		hc + Vector2(-140.0, -82.0) * hs,
		hc + Vector2(-72.0, -166.0) * hs
	])
	draw_colored_polygon(heart_poly, Color(0.11, 0.018, 0.035, 0.78))
	draw_polyline(heart_poly, Color(0.78, 0.16, 0.28, 0.35 + beat * 0.28), 3.0, true)

	# 巨型主动脉血管从心脏延伸到四周石柱
	var artery_dirs: Array[Vector2] = [
		Vector2(-0.48, -0.38), Vector2(-0.18, -0.45), Vector2(0.20, -0.44),
		Vector2(0.49, -0.36), Vector2(-0.46, 0.24), Vector2(0.46, 0.26)
	]
	for a_idx: int in range(artery_dirs.size()):
		var end_p: Vector2 = Vector2(cx + artery_dirs[a_idx].x * w, h * 0.42 + artery_dirs[a_idx].y * h)
		var vpts: PackedVector2Array = PackedVector2Array()
		for s: int in range(9):
			var st: float = float(s) / 8.0
			var p: Vector2 = hc.lerp(end_p, st)
			var bend: float = sin(st * PI * 2.0 + float(a_idx)) * (24.0 * sx)
			p += Vector2(-artery_dirs[a_idx].y, artery_dirs[a_idx].x).normalized() * bend
			vpts.append(p)
		draw_polyline(vpts, Color(0.16, 0.025, 0.048, 0.85), 14.0 * sx, true)
		draw_polyline(vpts, Color(0.66, 0.11, 0.20, 0.32 + beat * 0.22), 3.5 * sx, true)

	# 肋骨状暗黑石廊拱柱
	for depth: int in range(3):
		var t: float = float(depth) / 2.0
		var offset_x: float = lerpf(w * 0.45, w * 0.24, t)
		var rib_w: float = lerpf(64.0, 32.0, t) * sx
		var rcol: Color = Color(0.06, 0.018, 0.026).lightened(t * 0.08)
		for side: int in [-1, 1]:
			var rx: float = cx + float(side) * offset_x
			var rib: PackedVector2Array = PackedVector2Array([
				Vector2(rx - float(side) * rib_w * 0.5, floor_y + 20.0),
				Vector2(rx - float(side) * rib_w * 0.7, h * 0.32),
				Vector2(cx + float(side) * offset_x * 0.48, 0.0),
				Vector2(cx + float(side) * (offset_x * 0.48 + rib_w), 0.0),
				Vector2(rx + float(side) * rib_w * 0.5, h * 0.32),
				Vector2(rx + float(side) * rib_w * 0.5, floor_y + 20.0)
			])
			draw_colored_polygon(rib, rcol)
			draw_line(rib[0], rib[1], Color(0.62, 0.14, 0.22, 0.24 + beat * 0.18), 2.5)

	# 黑曜石血纹地面
	_draw_vgrad(Rect2(0.0, floor_y, w, h - floor_y), Color(0.11, 0.028, 0.042), Color(0.055, 0.014, 0.022), Color(0.025, 0.006, 0.01), 0.48)
	draw_line(Vector2(0.0, floor_y), Vector2(w, floor_y), Color(0.75, 0.16, 0.25, 0.52 + beat * 0.25), 3.0)
	for i: int in range(-5, 6):
		draw_line(Vector2(cx + float(i) * w * 0.08, floor_y), Vector2(cx + float(i) * w * 0.16, h), Color(0.45, 0.08, 0.14, 0.24), 1.8)


## Rest：温暖营火堆、跳动火星、石环与帐篷剪影
func _draw_rest(sz: Vector2) -> void:
	var w: float = sz.x
	var h: float = sz.y
	var floor_y: float = h * 0.69
	var cx: float = w * 0.5
	var sx: float = w / 1920.0
	var flick: float = 0.90 + 0.10 * sin(_time * 9.5) + 0.06 * sin(_time * 19.2)

	# 洞窟暖暗背景（带轻微当前 Act 色调）
	var act_tint: Color = _get_act_tint(current_act)
	_draw_vgrad(Rect2(0.0, 0.0, w, floor_y), act_tint.darkened(0.78), Color(0.11, 0.075, 0.055), Color(0.22, 0.125, 0.075), 0.62)

	# 营火大面积暖光晕
	var fire_pos: Vector2 = Vector2(cx, floor_y + 26.0)
	_draw_radial_glow(fire_pos + Vector2(0.0, -55.0), w * 0.42 * flick, Color(1.0, 0.46, 0.12, 0.34), 7)
	_draw_radial_glow(fire_pos + Vector2(0.0, -35.0), w * 0.19 * flick, Color(1.0, 0.72, 0.24, 0.42), 5)

	# 洞窟拱岩剪影
	_draw_stone_arch(cx, floor_y + 40.0, w * 0.46, h * 0.65, Color(0.09, 0.065, 0.05, 0.45))
	var left_rock: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(w * 0.24, 0.0), Vector2(w * 0.14, h * 0.30),
		Vector2(w * 0.10, floor_y + 30.0), Vector2(0.0, floor_y + 30.0)
	])
	var right_rock: PackedVector2Array = PackedVector2Array([
		Vector2(w, 0.0), Vector2(w * 0.76, 0.0), Vector2(w * 0.85, h * 0.28),
		Vector2(w * 0.90, floor_y + 30.0), Vector2(w, floor_y + 30.0)
	])
	draw_colored_polygon(left_rock, Color(0.05, 0.038, 0.032))
	draw_colored_polygon(right_rock, Color(0.05, 0.038, 0.032))

	# 地面与暖光反照
	_draw_vgrad(Rect2(0.0, floor_y, w, h - floor_y), Color(0.18, 0.11, 0.07), Color(0.09, 0.055, 0.04), Color(0.035, 0.022, 0.018), 0.5)
	_draw_radial_glow(fire_pos + Vector2(0.0, 12.0), 320.0 * sx * flick, Color(1.0, 0.52, 0.16, 0.36), 5)

	# 左侧冒险者帐篷剪影
	var tent_base: Vector2 = Vector2(w * 0.22, floor_y + 22.0)
	var tent: PackedVector2Array = PackedVector2Array([
		tent_base + Vector2(-170.0, 0.0) * sx,
		tent_base + Vector2(-18.0, -172.0) * sx,
		tent_base + Vector2(148.0, 0.0) * sx
	])
	draw_colored_polygon(tent, Color(0.08, 0.06, 0.055))
	# 受火光照亮的右侧帐篷面
	var tent_lit: PackedVector2Array = PackedVector2Array([
		tent_base + Vector2(-18.0, -172.0) * sx,
		tent_base + Vector2(148.0, 0.0) * sx,
		tent_base + Vector2(46.0, 0.0) * sx
	])
	draw_colored_polygon(tent_lit, Color(0.24, 0.135, 0.085, 0.88))
	draw_line(tent_base + Vector2(-18.0, -172.0) * sx, tent_base + Vector2(148.0, 0.0) * sx, Color(0.85, 0.48, 0.20, 0.55), 2.5)

	# 右侧铁砧剪影（呼应锻造升级）
	var ax: float = w * 0.78
	var ay: float = floor_y + 18.0
	var anvil: PackedVector2Array = PackedVector2Array([
		Vector2(ax - 55.0 * sx, ay - 36.0 * sx), Vector2(ax + 52.0 * sx, ay - 36.0 * sx),
		Vector2(ax + 78.0 * sx, ay - 22.0 * sx), Vector2(ax + 34.0 * sx, ay - 14.0 * sx),
		Vector2(ax + 44.0 * sx, ay + 10.0 * sx), Vector2(ax - 44.0 * sx, ay + 10.0 * sx),
		Vector2(ax - 30.0 * sx, ay - 14.0 * sx), Vector2(ax - 62.0 * sx, ay - 22.0 * sx)
	])
	draw_colored_polygon(anvil, Color(0.09, 0.085, 0.09))
	draw_line(anvil[0], anvil[1], Color(0.75, 0.42, 0.18, 0.45), 2.5)

	# 袅袅淡烟
	for s: int in range(5):
		var st: float = fmod(_time * 0.28 + float(s) * 0.2, 1.0)
		var sp: Vector2 = fire_pos + Vector2(sin(_time * 1.6 + float(s) * 2.1) * (24.0 + st * 48.0) * sx, -95.0 * sx - st * 260.0 * sx)
		draw_circle(sp, (22.0 + st * 44.0) * sx, Color(0.32, 0.26, 0.24, (1.0 - st) * 0.11))

	# 交叠焦木与石环
	var logs: Array[PackedVector2Array] = [
		PackedVector2Array([fire_pos + Vector2(-78, 8) * sx, fire_pos + Vector2(68, -22) * sx, fire_pos + Vector2(74, -4) * sx, fire_pos + Vector2(-72, 24) * sx]),
		PackedVector2Array([fire_pos + Vector2(-68, -18) * sx, fire_pos + Vector2(78, 12) * sx, fire_pos + Vector2(72, 28) * sx, fire_pos + Vector2(-74, -2) * sx])
	]
	for lg: PackedVector2Array in logs:
		draw_colored_polygon(lg, Color(0.14, 0.08, 0.05))
		draw_polyline(lg, Color(0.72, 0.26, 0.06, 0.55), 2.0, true)

	# 多层跃动营火火焰
	var sway_a: float = sin(_time * 5.8) * 16.0 * sx
	var sway_b: float = sin(_time * 8.4 + 1.3) * 12.0 * sx
	var flame_outer: PackedVector2Array = PackedVector2Array([
		fire_pos + Vector2(-68, 2) * sx,
		fire_pos + Vector2(-82 * sx + sway_a * 0.3, -68 * sx * flick),
		fire_pos + Vector2(-26 * sx + sway_b * 0.5, -135 * sx * flick),
		fire_pos + Vector2(sway_a, -188 * sx * flick),
		fire_pos + Vector2(36 * sx + sway_b * 0.4, -126 * sx * flick),
		fire_pos + Vector2(78 * sx + sway_a * 0.3, -62 * sx * flick),
		fire_pos + Vector2(64, 2) * sx
	])
	draw_colored_polygon(flame_outer, Color(0.95, 0.28, 0.06, 0.94))
	var flame_mid: PackedVector2Array = PackedVector2Array([
		fire_pos + Vector2(-46, 0) * sx,
		fire_pos + Vector2(-50 * sx + sway_b * 0.35, -56 * sx * flick),
		fire_pos + Vector2(sway_a * 0.75, -136 * sx * flick),
		fire_pos + Vector2(48 * sx + sway_b * 0.35, -52 * sx * flick),
		fire_pos + Vector2(44, 0) * sx
	])
	draw_colored_polygon(flame_mid, Color(1.0, 0.64, 0.12, 0.96))
	var flame_core: PackedVector2Array = PackedVector2Array([
		fire_pos + Vector2(-24, -2) * sx,
		fire_pos + Vector2(-20 * sx + sway_b * 0.2, -38 * sx * flick),
		fire_pos + Vector2(sway_a * 0.45, -82 * sx * flick),
		fire_pos + Vector2(22 * sx + sway_b * 0.2, -36 * sx * flick),
		fire_pos + Vector2(24, -2) * sx
	])
	draw_colored_polygon(flame_core, Color(1.0, 0.96, 0.68, 0.98))

	# 围石环
	for k: int in range(9):
		var a: float = PI * (float(k) / 8.0)
		var rx: float = fire_pos.x + cos(a + PI) * 96.0 * sx
		var ry: float = fire_pos.y + 18.0 * sx + sin(a) * 18.0 * sx
		var sr: float = (18.0 + fmod(float(k) * 5.0, 9.0)) * sx
		draw_circle(Vector2(rx, ry), sr, Color(0.18, 0.14, 0.12))
		draw_arc(Vector2(rx, ry), sr * 0.85, -PI * 0.85, -PI * 0.15, 8, Color(0.92, 0.48, 0.18, 0.48), 2.5)


## Shop：华丽蓝紫色商人地毯、挂灯、戴兜帽商人剪影
func _draw_shop(sz: Vector2) -> void:
	var w: float = sz.x
	var h: float = sz.y
	var floor_y: float = h * 0.56
	var cx: float = w * 0.5
	var sx: float = w / 1920.0

	_draw_vgrad(Rect2(0.0, 0.0, w, floor_y), Color(0.06, 0.055, 0.12), Color(0.12, 0.10, 0.20), Color(0.16, 0.13, 0.22), 0.55)
	_draw_vgrad(Rect2(0.0, floor_y, w, h - floor_y), Color(0.14, 0.11, 0.12), Color(0.09, 0.07, 0.085), Color(0.045, 0.035, 0.05), 0.5)

	# 顶部华丽紫蓝天鹅绒帷幔
	var drapes: int = 6
	var dw: float = w / float(drapes)
	for i: int in range(drapes):
		var dpts: PackedVector2Array = PackedVector2Array()
		dpts.append(Vector2(float(i) * dw, 0.0))
		dpts.append(Vector2(float(i + 1) * dw, 0.0))
		for s: int in range(8, -1, -1):
			var u: float = float(s) / 8.0
			var dx: float = float(i) * dw + u * dw
			var dy: float = h * 0.06 + sin(u * PI) * h * 0.08
			dpts.append(Vector2(dx, dy))
		var dcol: Color = Color(0.15, 0.12, 0.30) if (i % 2 == 0) else Color(0.24, 0.11, 0.28)
		draw_colored_polygon(dpts, dcol)
		draw_polyline(dpts.slice(2), Color(0.86, 0.70, 0.28, 0.72), 3.0 * sx, true)

	# 挂灯（暖黄摆动）
	var lanterns: PackedFloat32Array = PackedFloat32Array([0.16, 0.36, 0.64, 0.84])
	for i: int in range(lanterns.size()):
		var lx: float = w * lanterns[i] + sin(_time * 1.1 + float(i) * 1.8) * 6.0 * sx
		var ly: float = h * (0.20 if (i == 1 or i == 2) else 0.25)
		draw_line(Vector2(w * lanterns[i], 0.0), Vector2(lx, ly - 18.0 * sx), Color(0.16, 0.13, 0.10), 2.5 * sx)
		_draw_radial_glow(Vector2(lx, ly), 130.0 * sx * (0.92 + 0.08 * sin(_time * 6.0 + float(i))), Color(1.0, 0.76, 0.32, 0.36), 5)
		draw_rect(Rect2(lx - 13.0 * sx, ly - 16.0 * sx, 26.0 * sx, 34.0 * sx), Color(0.98, 0.80, 0.34, 0.92))
		draw_rect(Rect2(lx - 13.0 * sx, ly - 16.0 * sx, 26.0 * sx, 34.0 * sx), Color(0.24, 0.16, 0.08), false, 3.0 * sx)

	# 戴兜帽的神秘商人剪影（经典《杀戮尖塔》蓝袍蒙面商人）
	var mx: float = w * 0.82
	var my: float = floor_y + 16.0
	var bob: float = sin(_time * 1.8) * 4.0 * sx
	var cloak: PackedVector2Array = PackedVector2Array([
		Vector2(mx - 88.0 * sx, my),
		Vector2(mx - 62.0 * sx, my - 138.0 * sx + bob),
		Vector2(mx, my - 210.0 * sx + bob),
		Vector2(mx + 64.0 * sx, my - 138.0 * sx + bob),
		Vector2(mx + 92.0 * sx, my)
	])
	draw_colored_polygon(cloak, Color(0.11, 0.16, 0.34))
	draw_polyline(cloak, Color(0.82, 0.66, 0.28, 0.68), 3.0 * sx, true)
	# 兜帽阴影与发光双眼
	draw_circle(Vector2(mx, my - 140.0 * sx + bob), 34.0 * sx, Color(0.03, 0.03, 0.06))
	var blink: float = 0.2 if fmod(_time, 4.6) > 4.45 else 1.0
	draw_circle(Vector2(mx - 12.0 * sx, my - 142.0 * sx + bob), 4.2 * sx * blink, Color(1.0, 0.86, 0.38))
	draw_circle(Vector2(mx + 12.0 * sx, my - 142.0 * sx + bob), 4.2 * sx * blink, Color(1.0, 0.86, 0.38))

	# 华丽蓝紫渐变商人地毯（透视梯形 + 金色花纹边框 + 流苏）
	var rug: PackedVector2Array = PackedVector2Array([
		Vector2(w * 0.14, floor_y + 26.0),
		Vector2(w * 0.86, floor_y + 26.0),
		Vector2(w * 0.94, h * 0.95),
		Vector2(w * 0.06, h * 0.95)
	])
	draw_polygon(rug, PackedColorArray([
		Color(0.14, 0.20, 0.44),
		Color(0.24, 0.15, 0.42),
		Color(0.18, 0.11, 0.34),
		Color(0.10, 0.15, 0.36)
	]))
	draw_polyline(PackedVector2Array([rug[0], rug[1], rug[2], rug[3], rug[0]]), Color(0.88, 0.72, 0.30, 0.85), 5.0 * sx, true)
	var inner_rug: PackedVector2Array = PackedVector2Array([
		Vector2(w * 0.165, floor_y + 44.0),
		Vector2(w * 0.835, floor_y + 44.0),
		Vector2(w * 0.905, h * 0.915),
		Vector2(w * 0.095, h * 0.915)
	])
	draw_polyline(PackedVector2Array([inner_rug[0], inner_rug[1], inner_rug[2], inner_rug[3], inner_rug[0]]), Color(0.88, 0.72, 0.30, 0.45), 2.5 * sx, true)
	# 地毯中央菱形徽记
	var rcy: float = lerpf(floor_y + 26.0, h * 0.95, 0.5)
	var diamond: PackedVector2Array = PackedVector2Array([
		Vector2(cx, rcy - 68.0 * sx), Vector2(cx + 128.0 * sx, rcy),
		Vector2(cx, rcy + 68.0 * sx), Vector2(cx - 128.0 * sx, rcy)
	])
	draw_polyline(PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]]), Color(0.92, 0.78, 0.38, 0.35), 2.5 * sx, true)
	# 地毯左右流苏
	for t_i: int in range(12):
		var u: float = float(t_i) / 11.0
		var lp: Vector2 = rug[0].lerp(rug[3], u)
		var rp: Vector2 = rug[1].lerp(rug[2], u)
		draw_line(lp, lp + Vector2(-18.0 * sx, 4.0), Color(0.86, 0.70, 0.30, 0.72), 2.6 * sx)
		draw_line(rp, rp + Vector2(18.0 * sx, 4.0), Color(0.86, 0.70, 0.30, 0.72), 2.6 * sx)


## Treasure：宝库石台与金色天窗光柱
func _draw_treasure(sz: Vector2) -> void:
	var w: float = sz.x
	var h: float = sz.y
	var floor_y: float = h * 0.69
	var cx: float = w * 0.5
	var sx: float = w / 1920.0
	var tint: Color = _get_act_tint(current_act)

	_draw_vgrad(Rect2(0.0, 0.0, w, floor_y), tint.darkened(0.75), tint.darkened(0.45), Color(0.22, 0.19, 0.12), 0.6)
	_draw_stone_arch(cx, floor_y + 18.0, w * 0.28, h * 0.54, Color(0.08, 0.08, 0.10, 0.65), Color(0.72, 0.58, 0.28, 0.3))
	_draw_vgrad(Rect2(0.0, floor_y, w, h - floor_y), Color(0.16, 0.14, 0.11), Color(0.09, 0.08, 0.07), Color(0.04, 0.035, 0.03), 0.5)

	# 天窗倾泻的金色光柱
	var beam: PackedVector2Array = PackedVector2Array([
		Vector2(cx - 110.0 * sx, 0.0), Vector2(cx + 110.0 * sx, 0.0),
		Vector2(cx + 280.0 * sx, floor_y + 70.0), Vector2(cx - 280.0 * sx, floor_y + 70.0)
	])
	var pulse: float = 0.14 + 0.04 * sin(_time * 1.5)
	draw_polygon(beam, PackedColorArray([
		Color(1.0, 0.86, 0.42, pulse), Color(1.0, 0.86, 0.42, pulse),
		Color(1.0, 0.82, 0.32, 0.0), Color(1.0, 0.82, 0.32, 0.0)
	]))
	# 远景金币堆微光
	for side: int in [-1, 1]:
		var gx: float = cx + float(side) * w * 0.22
		var mound: PackedVector2Array = PackedVector2Array([
			Vector2(gx - 120.0 * sx, floor_y + 14.0),
			Vector2(gx - 40.0 * sx, floor_y - 34.0 * sx),
			Vector2(gx + 30.0 * sx, floor_y - 26.0 * sx),
			Vector2(gx + 110.0 * sx, floor_y + 14.0)
		])
		draw_colored_polygon(mound, Color(0.42, 0.32, 0.12, 0.65))
	# 中央石台基座
	draw_rect(Rect2(cx - 180.0 * sx, floor_y - 10.0, 360.0 * sx, 38.0 * sx), Color(0.17, 0.15, 0.13))
	draw_rect(Rect2(cx - 210.0 * sx, floor_y + 24.0 * sx, 420.0 * sx, 26.0 * sx), Color(0.11, 0.10, 0.09))
	_draw_radial_glow(Vector2(cx, floor_y - 30.0), 210.0 * sx, Color(1.0, 0.82, 0.34, 0.30), 5)


## Event / Neow：神秘事件圣殿
func _draw_event(sz: Vector2, is_neow: bool) -> void:
	var w: float = sz.x
	var h: float = sz.y
	var cx: float = w * 0.5
	var sx: float = w / 1920.0
	var tint: Color = Color(0.12, 0.28, 0.34) if is_neow else _get_act_tint(current_act)

	_draw_vgrad(Rect2(0.0, 0.0, w, h), tint.darkened(0.78), tint.darkened(0.42), tint.darkened(0.84), 0.52)
	_draw_radial_glow(Vector2(cx, h * 0.45), w * 0.34, Color(tint.r * 1.4, tint.g * 1.4, tint.b * 1.4, 0.28), 6)
	_draw_stone_arch(cx, h * 0.84, w * 0.38, h * 0.72, Color(0.04, 0.045, 0.06, 0.55), Color(tint.r * 1.7, tint.g * 1.7, tint.b * 1.7, 0.28))

	if is_neow:
		# 涅奥六眼微光剪影（神秘复活之鲸）
		for side: int in [-1, 1]:
			for e: int in range(3):
				var ex: float = cx + float(side) * (290.0 + float(e) * 44.0) * sx
				var ey: float = h * 0.38 + float(e) * 24.0 * sx + sin(_time * 1.4 + float(e)) * 3.0
				_draw_radial_glow(Vector2(ex, ey), 26.0 * sx, Color(0.38, 0.92, 0.96, 0.55), 3)
				draw_circle(Vector2(ex, ey), 5.5 * sx, Color(0.86, 0.99, 1.0, 0.92))


## Map：低干扰高可读地图背景
func _draw_map_bg(sz: Vector2) -> void:
	var w: float = sz.x
	var h: float = sz.y
	var tint: Color = _get_act_tint(current_act)
	_draw_vgrad(Rect2(0.0, 0.0, w, h), tint.darkened(0.82), tint.darkened(0.68), tint.darkened(0.86), 0.5)
	var cx: float = w * 0.5
	var cy: float = h * 0.5
	var ring_c: Color = Color(0.78, 0.72, 0.58, 0.055)
	for r: int in range(1, 6):
		draw_arc(Vector2(cx, cy), float(r) * minf(w, h) * 0.14, 0.0, TAU, 64, ring_c, 1.5, true)


## Title：宏伟远景尖塔剪影、云海、浮空尘埃与冷暖天光
func _draw_title(sz: Vector2) -> void:
	var w: float = sz.x
	var h: float = sz.y
	var sx: float = w / 1920.0
	var spire_x: float = w * 0.62

	# 冷暖碰撞天光（深蓝青夜空 -> 幽蓝 -> 地平线琥珀余晖）
	_draw_vgrad(Rect2(0.0, 0.0, w, h), Color(0.025, 0.045, 0.088), Color(0.085, 0.155, 0.225), Color(0.36, 0.24, 0.16), 0.62)
	_draw_radial_glow(Vector2(spire_x, h * 0.66), w * 0.44, Color(0.94, 0.58, 0.26, 0.30), 7)
	_draw_radial_glow(Vector2(spire_x, h * 0.14), w * 0.22, Color(0.34, 0.78, 0.92, 0.26), 5)

	# 繁星与弯月微光
	for i: int in range(52):
		var st_x: float = fmod(absf(sin(float(i) * 91.37) * 43758.5453), 1.0) * w
		var st_y: float = fmod(absf(sin(float(i) * 27.13) * 19384.21), 1.0) * (h * 0.58)
		var tw: float = 0.25 + 0.75 * (0.5 + 0.5 * sin(_time * (1.2 + fmod(float(i), 2.5)) + float(i)))
		draw_circle(Vector2(st_x, st_y), (1.1 + fmod(float(i), 2.1)) * sx, Color(0.88, 0.94, 1.0, tw * 0.78))

	# 远景层叠山脉剪影
	var mtn_far: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, h), Vector2(0.0, h * 0.70), Vector2(w * 0.14, h * 0.57),
		Vector2(w * 0.28, h * 0.66), Vector2(w * 0.44, h * 0.54),
		Vector2(w * 0.60, h * 0.62), Vector2(w * 0.78, h * 0.52),
		Vector2(w * 0.92, h * 0.61), Vector2(w, h * 0.56), Vector2(w, h)
	])
	draw_colored_polygon(mtn_far, Color(0.055, 0.08, 0.12, 0.88))

	# 宏伟通天尖塔剪影（多层扶壁 + 锯齿轮廓 + 塔顶异界光柱）
	var spire_body: PackedVector2Array = PackedVector2Array([
		Vector2(spire_x - 165.0 * sx, h * 0.82),
		Vector2(spire_x - 122.0 * sx, h * 0.56),
		Vector2(spire_x - 142.0 * sx, h * 0.54),
		Vector2(spire_x - 94.0 * sx, h * 0.36),
		Vector2(spire_x - 108.0 * sx, h * 0.34),
		Vector2(spire_x - 56.0 * sx, h * 0.18),
		Vector2(spire_x - 20.0 * sx, h * 0.055),
		Vector2(spire_x, h * 0.015),
		Vector2(spire_x + 22.0 * sx, h * 0.062),
		Vector2(spire_x + 60.0 * sx, h * 0.19),
		Vector2(spire_x + 112.0 * sx, h * 0.35),
		Vector2(spire_x + 96.0 * sx, h * 0.37),
		Vector2(spire_x + 148.0 * sx, h * 0.55),
		Vector2(spire_x + 128.0 * sx, h * 0.57),
		Vector2(spire_x + 178.0 * sx, h * 0.82)
	])
	draw_colored_polygon(spire_body, Color(0.035, 0.045, 0.072))
	# 尖塔受光冷暖边缘轮廓
	draw_polyline(spire_body.slice(0, 8), Color(0.45, 0.78, 0.92, 0.42), 2.5 * sx, true)
	draw_polyline(spire_body.slice(7), Color(0.95, 0.64, 0.34, 0.48), 2.5 * sx, true)
	# 塔身微弱窗火裂隙
	var pulse: float = 0.65 + 0.35 * sin(_time * 2.1)
	for lvl: int in range(6):
		var wy: float = h * (0.14 + float(lvl) * 0.095)
		var ww: float = (4.0 + float(lvl) * 1.2) * sx
		var wcol: Color = Color(0.98, 0.32, 0.38, 0.7 * pulse) if lvl == 0 else Color(0.96, 0.74, 0.34, 0.52)
		draw_rect(Rect2(spire_x - ww * 0.5, wy, ww, 18.0 * sx), wcol)
	_draw_radial_glow(Vector2(spire_x, h * 0.03), 58.0 * sx * (0.9 + 0.15 * pulse), Color(0.92, 0.25, 0.36, 0.55), 4)

	# 缓慢流动的多层云海
	var cloud_cols: Array[Color] = [
		Color(0.26, 0.22, 0.24, 0.36),
		Color(0.14, 0.17, 0.23, 0.48),
		Color(0.07, 0.09, 0.14, 0.78)
	]
	for layer: int in range(3):
		var cy: float = h * (0.68 + float(layer) * 0.095)
		var drift: float = _time * (14.0 + float(layer) * 10.0)
		var c_col: Color = cloud_cols[layer]
		for b: int in range(11):
			var bx: float = fmod(float(b) * (w / 9.0) + drift * (1.0 if layer % 2 == 0 else -0.7) + w * 2.0, w + 320.0 * sx) - 160.0 * sx
			var br: float = (95.0 + fmod(float(b * 29 + layer * 17), 68.0)) * sx
			draw_circle(Vector2(bx, cy + sin(float(b) * 1.4 + _time * 0.4) * 10.0), br, c_col)
		draw_rect(Rect2(0.0, cy + 28.0 * sx, w, h - cy), c_col)

	# 近景悬崖剪影
	var cliff: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, h), Vector2(0.0, h * 0.80), Vector2(w * 0.22, h * 0.86),
		Vector2(w * 0.42, h * 0.94), Vector2(w * 0.78, h * 0.90),
		Vector2(w, h * 0.82), Vector2(w, h)
	])
	draw_colored_polygon(cliff, Color(0.02, 0.025, 0.04))


func _draw_ambient_particles(sz: Vector2) -> void:
	var col_a: Color = Color(0.98, 0.78, 0.42)
	var col_b: Color = Color(0.62, 0.88, 0.74)
	match current_mode:
		"rest":
			col_a = Color(1.0, 0.56, 0.14)
			col_b = Color(1.0, 0.86, 0.38)
		"shop":
			col_a = Color(0.98, 0.82, 0.38)
			col_b = Color(0.64, 0.58, 0.98)
		"title":
			col_a = Color(0.98, 0.78, 0.48)
			col_b = Color(0.58, 0.86, 0.98)
		_:
			match current_act:
				1:
					col_a = Color(0.98, 0.66, 0.28)
					col_b = Color(0.52, 0.82, 0.62)
				2:
					col_a = Color(0.96, 0.84, 0.46)
					col_b = Color(0.74, 0.82, 0.92)
				3:
					col_a = Color(0.38, 0.96, 0.98)
					col_b = Color(0.88, 0.48, 1.0)
				4:
					col_a = Color(0.98, 0.22, 0.32)
					col_b = Color(1.0, 0.52, 0.42)

	var sx: float = clampf(sz.x / 1920.0, 0.65, 1.4)
	for i: int in range(PARTICLE_COUNT):
		var p: Vector2 = Vector2(_p_pos[i].x * sz.x, _p_pos[i].y * sz.y)
		var pulse: float = 0.45 + 0.55 * sin(_time * 2.8 + _p_phase[i])
		var base_c: Color = col_a if (_p_kind[i] != 2) else col_b
		var r: float = _p_size[i] * sx
		var alpha: float = (0.65 if (current_mode == "rest" and _p_kind[i] == 0) else 0.38) * pulse
		draw_circle(p, r * 2.2, Color(base_c.r, base_c.g, base_c.b, alpha * 0.28))
		draw_circle(p, r, Color(base_c.r, base_c.g, base_c.b, alpha))


func _get_act_tint(act: int) -> Color:
	match act:
		1:
			return Color(0.20, 0.34, 0.26)
		2:
			return Color(0.28, 0.32, 0.40)
		3:
			return Color(0.30, 0.18, 0.44)
		4:
			return Color(0.42, 0.08, 0.13)
		_:
			return Color(0.20, 0.34, 0.26)
