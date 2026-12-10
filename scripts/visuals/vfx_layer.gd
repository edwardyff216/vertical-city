class_name VfxLayer
extends Control

## 全屏非阻塞战斗视觉特效层（MOUSE_FILTER_IGNORE，零外部依赖）
## 支持斩击、撞击、护盾格挡/碎盾、中毒、闪电链、治疗、增益/减益光环、飘字、消耗灰烬、火环与屏幕震动。

var shake_enabled: bool = true
var custom_font: Font = null

var _effects: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# 屏幕震动状态
var _shake_target: CanvasItem = null
var _shake_base_pos: Vector2 = Vector2.ZERO
var _shake_has_base: bool = false
var _shake_strength: float = 0.0
var _shake_duration: float = 0.0
var _shake_elapsed: float = 0.0
var _shake_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()


func set_font(font: Font) -> void:
	custom_font = font


func set_shake_enabled(enabled: bool) -> void:
	shake_enabled = enabled
	if not enabled:
		_reset_shake()


## 绑定需要随屏幕震动偏移的根节点（如 CombatArena / ScreenRoot）；也可直接轮询 get_shake_offset()
func set_shake_target(node: CanvasItem) -> void:
	_reset_shake()
	_shake_target = node
	_shake_has_base = false


func get_shake_offset() -> Vector2:
	return _shake_offset


func clear_all() -> void:
	_effects.clear()
	_reset_shake()
	queue_redraw()


func get_active_effect_count() -> int:
	return _effects.size()


func _reset_shake() -> void:
	if _shake_target != null and is_instance_valid(_shake_target) and _shake_has_base:
		if _shake_target is Control:
			(_shake_target as Control).position = _shake_base_pos
		elif _shake_target is Node2D:
			(_shake_target as Node2D).position = _shake_base_pos
	_shake_strength = 0.0
	_shake_duration = 0.0
	_shake_elapsed = 0.0
	_shake_offset = Vector2.ZERO
	_shake_has_base = false


func _process(delta: float) -> void:
	var dirty: bool = false

	# 更新屏幕震动
	if _shake_duration > 0.0:
		_shake_elapsed += delta
		if _shake_elapsed >= _shake_duration or not shake_enabled:
			_reset_shake()
		else:
			var decay: float = 1.0 - (_shake_elapsed / _shake_duration)
			var mag: float = _shake_strength * decay * decay
			_shake_offset = Vector2(_rng.randf_range(-mag, mag), _rng.randf_range(-mag, mag))
			if _shake_target != null and is_instance_valid(_shake_target):
				if _shake_target is Control:
					(_shake_target as Control).position = _shake_base_pos + _shake_offset
				elif _shake_target is Node2D:
					(_shake_target as Node2D).position = _shake_base_pos + _shake_offset

	# 更新粒子与特效
	var i: int = _effects.size() - 1
	while i >= 0:
		var fx: Dictionary = _effects[i]
		var age: float = float(fx.get("age", 0.0)) + delta
		var dur: float = float(fx.get("dur", 0.3))
		if age >= dur:
			_effects.remove_at(i)
			dirty = true
		else:
			fx["age"] = age
			var kind: String = str(fx.get("kind", ""))
			if kind == "spark" or kind == "shard" or kind == "ash" or kind == "bubble":
				var pos: Vector2 = fx["pos"]
				var vel: Vector2 = fx["vel"]
				var grav: float = float(fx.get("grav", 0.0))
				var drag: float = float(fx.get("drag", 0.0))
				vel.y += grav * delta
				if drag > 0.0:
					vel *= maxf(0.0, 1.0 - drag * delta)
				if kind == "ash":
					var ph: float = float(fx.get("phase", 0.0))
					pos.x += sin(age * 6.5 + ph) * 32.0 * delta
				pos += vel * delta
				fx["pos"] = pos
				fx["vel"] = vel
				fx["rot"] = float(fx.get("rot", 0.0)) + float(fx.get("rot_v", 0.0)) * delta
			dirty = true
		i -= 1

	if dirty:
		queue_redraw()


## 触发屏幕震动
func trigger_screen_shake(strength: float = 10.0, duration: float = 0.22) -> void:
	if not shake_enabled or strength <= 0.0 or duration <= 0.0:
		return
	if _shake_target != null and is_instance_valid(_shake_target) and not _shake_has_base:
		if _shake_target is Control:
			_shake_base_pos = (_shake_target as Control).position
			_shake_has_base = true
		elif _shake_target is Node2D:
			_shake_base_pos = (_shake_target as Node2D).position
			_shake_has_base = true
	_shake_strength = maxf(_shake_strength, strength)
	_shake_duration = maxf(_shake_duration - _shake_elapsed, duration)
	_shake_elapsed = 0.0


## 斩击弧光（heavy = true 时生成双交叉重斩 + 冲击环 + 火花）
func spawn_slash(pos: Vector2, color: Color = Color(1.0, 0.92, 0.78), heavy: bool = false) -> void:
	var base_angle: float = _rng.randf_range(-0.68, -0.25)
	_effects.append({
		"kind": "slash",
		"pos": pos,
		"color": color,
		"angle": base_angle,
		"radius": 112.0 if heavy else 76.0,
		"width": 26.0 if heavy else 15.0,
		"age": 0.0,
		"dur": 0.28 if heavy else 0.21
	})
	if heavy:
		_effects.append({
			"kind": "slash",
			"pos": pos + Vector2(6.0, -4.0),
			"color": color.lerp(Color(1.0, 0.42, 0.22), 0.35),
			"angle": base_angle + 1.52,
			"radius": 104.0,
			"width": 22.0,
			"age": -0.045,
			"dur": 0.30
		})
		_effects.append({
			"kind": "ring",
			"pos": pos,
			"color": color,
			"r0": 18.0,
			"r1": 136.0,
			"w": 8.0,
			"age": 0.0,
			"dur": 0.28
		})
		trigger_screen_shake(11.0, 0.20)
	else:
		trigger_screen_shake(4.5, 0.11)

	var spark_cnt: int = 16 if heavy else 9
	for i: int in range(spark_cnt):
		var a: float = base_angle + _rng.randf_range(-0.9, 0.9) + (PI if i % 2 == 0 else 0.0)
		var spd: float = _rng.randf_range(160.0, 480.0 if heavy else 310.0)
		_effects.append({
			"kind": "spark",
			"pos": pos + Vector2(_rng.randf_range(-16.0, 16.0), _rng.randf_range(-16.0, 16.0)),
			"vel": Vector2(cos(a), sin(a)) * spd,
			"grav": 280.0,
			"drag": 4.2,
			"size": _rng.randf_range(3.0, 7.0 if heavy else 5.0),
			"color": color.lightened(_rng.randf_range(0.0, 0.35)),
			"rot": a,
			"rot_v": 0.0,
			"age": 0.0,
			"dur": _rng.randf_range(0.18, 0.36)
		})
	queue_redraw()


## 钝击/命中爆发
func spawn_impact(pos: Vector2, color: Color = Color(1.0, 0.62, 0.28), strength: float = 1.0) -> void:
	var s: float = clampf(strength, 0.5, 2.5)
	_effects.append({
		"kind": "impact",
		"pos": pos,
		"color": color,
		"radius": 68.0 * s,
		"seed": _rng.randi(),
		"age": 0.0,
		"dur": 0.24
	})
	_effects.append({
		"kind": "ring",
		"pos": pos,
		"color": color,
		"r0": 10.0,
		"r1": 94.0 * s,
		"w": 6.5 * s,
		"age": 0.0,
		"dur": 0.26
	})
	for i: int in range(int(10 * s)):
		var a: float = _rng.randf_range(0.0, TAU)
		var spd: float = _rng.randf_range(140.0, 380.0) * s
		_effects.append({
			"kind": "spark",
			"pos": pos,
			"vel": Vector2(cos(a), sin(a)) * spd,
			"grav": 360.0,
			"drag": 4.5,
			"size": _rng.randf_range(3.0, 6.2),
			"color": color.lerp(Color.WHITE, 0.3),
			"rot": a,
			"rot_v": 0.0,
			"age": 0.0,
			"dur": _rng.randf_range(0.16, 0.32)
		})
	queue_redraw()


## 获得格挡护盾脉冲
func spawn_block_shield(pos: Vector2, color: Color = Color(0.42, 0.78, 1.0)) -> void:
	_effects.append({
		"kind": "shield",
		"pos": pos,
		"color": color,
		"size": 58.0,
		"age": 0.0,
		"dur": 0.44
	})
	_effects.append({
		"kind": "ring",
		"pos": pos,
		"color": color,
		"r0": 24.0,
		"r1": 96.0,
		"w": 5.0,
		"age": 0.0,
		"dur": 0.34
	})
	queue_redraw()


## 格挡碎裂飞溅碎片
func spawn_block_break(pos: Vector2, color: Color = Color(0.50, 0.82, 1.0)) -> void:
	for i: int in range(10):
		var a: float = _rng.randf_range(0.0, TAU)
		var spd: float = _rng.randf_range(140.0, 360.0)
		_effects.append({
			"kind": "shard",
			"pos": pos + Vector2(_rng.randf_range(-18.0, 18.0), _rng.randf_range(-20.0, 20.0)),
			"vel": Vector2(cos(a), sin(a)) * spd + Vector2(0.0, -90.0),
			"grav": 640.0,
			"drag": 1.6,
			"size": _rng.randf_range(7.0, 14.0),
			"color": color.lerp(Color.WHITE, _rng.randf_range(0.0, 0.35)),
			"rot": _rng.randf_range(0.0, TAU),
			"rot_v": _rng.randf_range(-11.0, 11.0),
			"age": 0.0,
			"dur": _rng.randf_range(0.32, 0.54)
		})
	trigger_screen_shake(6.0, 0.14)
	queue_redraw()


## 中毒毒雾与酸液气泡爆发
func spawn_poison_burst(pos: Vector2) -> void:
	var c_dark: Color = Color(0.22, 0.72, 0.24)
	var c_bright: Color = Color(0.56, 0.98, 0.32)
	for i: int in range(14):
		var a: float = _rng.randf_range(0.0, TAU)
		var dist: float = _rng.randf_range(8.0, 48.0)
		_effects.append({
			"kind": "bubble",
			"pos": pos + Vector2(cos(a), sin(a)) * dist,
			"vel": Vector2(_rng.randf_range(-55.0, 55.0), _rng.randf_range(-155.0, -55.0)),
			"grav": -24.0,
			"drag": 1.8,
			"size": _rng.randf_range(6.0, 18.0),
			"color": c_bright if (i % 2 == 0) else c_dark,
			"hollow": i % 3 == 0,
			"rot": 0.0,
			"rot_v": 0.0,
			"age": 0.0,
			"dur": _rng.randf_range(0.42, 0.76)
		})
	_effects.append({
		"kind": "ring",
		"pos": pos,
		"color": c_bright,
		"r0": 14.0,
		"r1": 84.0,
		"w": 5.0,
		"age": 0.0,
		"dur": 0.36
	})
	queue_redraw()


## 锯齿分叉闪电链
func spawn_lightning_bolt(from_pos: Vector2, to_pos: Vector2, color: Color = Color(0.48, 0.92, 1.0)) -> void:
	var pts: PackedVector2Array = _build_jagged_line(from_pos, to_pos, 10, 32.0)
	var branches: Array[PackedVector2Array] = []
	for b: int in range(2):
		var idx: int = _rng.randi_range(2, maxi(2, pts.size() - 3))
		var start_p: Vector2 = pts[idx]
		var dir: Vector2 = (to_pos - from_pos).normalized().rotated(_rng.randf_range(-0.95, 0.95))
		var len_b: float = from_pos.distance_to(to_pos) * _rng.randf_range(0.16, 0.28)
		branches.append(_build_jagged_line(start_p, start_p + dir * len_b, 4, 14.0))

	_effects.append({
		"kind": "lightning",
		"pts": pts,
		"branches": branches,
		"color": color,
		"age": 0.0,
		"dur": 0.26
	})
	spawn_impact(to_pos, color, 0.85)
	trigger_screen_shake(6.5, 0.14)
	queue_redraw()


func _build_jagged_line(a: Vector2, b: Vector2, segs: int, jitter: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	var dir: Vector2 = (b - a)
	var perp: Vector2 = Vector2(-dir.y, dir.x).normalized()
	for i: int in range(segs + 1):
		var t: float = float(i) / float(segs)
		var p: Vector2 = a.lerp(b, t)
		if i > 0 and i < segs:
			var env: float = sin(t * PI)
			p += perp * _rng.randf_range(-jitter, jitter) * env
		pts.append(p)
	return pts


## 治疗星光上升粒子
func spawn_heal_sparkles(pos: Vector2, color: Color = Color(0.36, 0.96, 0.56)) -> void:
	for i: int in range(14):
		_effects.append({
			"kind": "star",
			"pos": pos + Vector2(_rng.randf_range(-52.0, 52.0), _rng.randf_range(-20.0, 38.0)),
			"vy": _rng.randf_range(-130.0, -68.0),
			"size": _rng.randf_range(6.0, 13.0),
			"color": color.lerp(Color(0.95, 1.0, 0.72), _rng.randf_range(0.0, 0.45)),
			"plus": i % 3 == 0,
			"age": -float(i) * 0.018,
			"dur": _rng.randf_range(0.52, 0.84)
		})
	_effects.append({
		"kind": "aura",
		"pos": pos,
		"color": color,
		"upward": true,
		"radius": 62.0,
		"age": 0.0,
		"dur": 0.56
	})
	queue_redraw()


## 增益上升光环
func spawn_buff_aura(pos: Vector2, color: Color = Color(1.0, 0.84, 0.34)) -> void:
	_effects.append({
		"kind": "aura",
		"pos": pos,
		"color": color,
		"upward": true,
		"radius": 72.0,
		"age": 0.0,
		"dur": 0.55
	})
	for i: int in range(10):
		_effects.append({
			"kind": "star",
			"pos": pos + Vector2(_rng.randf_range(-58.0, 58.0), _rng.randf_range(-10.0, 40.0)),
			"vy": _rng.randf_range(-160.0, -85.0),
			"size": _rng.randf_range(5.0, 10.0),
			"color": color.lightened(0.2),
			"plus": false,
			"age": -float(i) * 0.02,
			"dur": 0.52
		})
	queue_redraw()


## 减益下压暗环
func spawn_debuff_aura(pos: Vector2, color: Color = Color(0.74, 0.30, 0.96)) -> void:
	_effects.append({
		"kind": "aura",
		"pos": pos,
		"color": color,
		"upward": false,
		"radius": 76.0,
		"age": 0.0,
		"dur": 0.52
	})
	queue_redraw()


## 飘动战斗数值/提示文字
func spawn_floating_text(pos: Vector2, text: String, color: Color = Color.WHITE, text_scale: float = 1.0) -> void:
	_effects.append({
		"kind": "text",
		"pos": pos + Vector2(_rng.randf_range(-18.0, 18.0), -10.0),
		"drift_x": _rng.randf_range(-28.0, 28.0),
		"text": text,
		"color": color,
		"scale": clampf(text_scale, 0.5, 2.8),
		"age": 0.0,
		"dur": 0.92
	})
	queue_redraw()


## 卡牌消耗紫焰灰烬飘散
func spawn_exhaust_ash(pos: Vector2, color: Color = Color(0.72, 0.28, 0.98)) -> void:
	for i: int in range(22):
		var is_ember: bool = i % 3 == 0
		_effects.append({
			"kind": "ash",
			"pos": pos + Vector2(_rng.randf_range(-56.0, 56.0), _rng.randf_range(-74.0, 74.0)),
			"vel": Vector2(_rng.randf_range(-38.0, 38.0), _rng.randf_range(-165.0, -58.0)),
			"grav": -18.0,
			"drag": 0.9,
			"size": _rng.randf_range(3.5, 8.5),
			"color": color.lightened(0.25) if is_ember else Color(0.18, 0.16, 0.22),
			"phase": _rng.randf_range(0.0, TAU),
			"rot": _rng.randf_range(0.0, TAU),
			"rot_v": _rng.randf_range(-6.0, 6.0),
			"age": -_rng.randf_range(0.0, 0.12),
			"dur": _rng.randf_range(0.55, 0.95)
		})
	_effects.append({
		"kind": "ring",
		"pos": pos,
		"color": color,
		"r0": 18.0,
		"r1": 115.0,
		"w": 6.0,
		"age": 0.0,
		"dur": 0.38
	})
	queue_redraw()


## 烈焰冲击火环
func spawn_fire_ring(pos: Vector2, color: Color = Color(1.0, 0.42, 0.14), radius: float = 128.0) -> void:
	_effects.append({
		"kind": "fire_ring",
		"pos": pos,
		"color": color,
		"max_r": radius,
		"seed": _rng.randi(),
		"age": 0.0,
		"dur": 0.46
	})
	for i: int in range(18):
		var a: float = TAU * (float(i) / 18.0) + _rng.randf_range(-0.15, 0.15)
		var spd: float = _rng.randf_range(160.0, 320.0)
		_effects.append({
			"kind": "spark",
			"pos": pos + Vector2(cos(a), sin(a)) * 18.0,
			"vel": Vector2(cos(a), sin(a)) * spd,
			"grav": -90.0,
			"drag": 3.4,
			"size": _rng.randf_range(4.0, 8.0),
			"color": color.lerp(Color(1.0, 0.92, 0.38), _rng.randf()),
			"rot": a,
			"rot_v": 0.0,
			"age": 0.0,
			"dur": _rng.randf_range(0.28, 0.48)
		})
	trigger_screen_shake(8.0, 0.18)
	queue_redraw()


## 充能球激发爆发
func spawn_orb_burst(pos: Vector2, color: Color = Color(0.45, 0.88, 1.0)) -> void:
	_effects.append({
		"kind": "ring",
		"pos": pos,
		"color": color,
		"r0": 8.0,
		"r1": 78.0,
		"w": 6.0,
		"age": 0.0,
		"dur": 0.28
	})
	for i: int in range(10):
		var a: float = TAU * (float(i) / 10.0)
		_effects.append({
			"kind": "spark",
			"pos": pos,
			"vel": Vector2(cos(a), sin(a)) * _rng.randf_range(120.0, 260.0),
			"grav": 0.0,
			"drag": 4.2,
			"size": _rng.randf_range(4.0, 7.0),
			"color": color.lightened(0.25),
			"rot": a,
			"rot_v": 0.0,
			"age": 0.0,
			"dur": 0.26
		})
	queue_redraw()


func _draw() -> void:
	for fx: Dictionary in _effects:
		var age: float = float(fx.get("age", 0.0))
		if age < 0.0:
			continue
		var dur: float = maxf(float(fx.get("dur", 0.3)), 0.001)
		var t: float = clampf(age / dur, 0.0, 1.0)
		var kind: String = str(fx.get("kind", ""))

		match kind:
			"slash":
				_draw_slash(fx, t)
			"ring":
				_draw_ring(fx, t)
			"impact":
				_draw_impact(fx, t)
			"spark":
				_draw_spark(fx, t)
			"shield":
				_draw_shield(fx, t)
			"shard":
				_draw_shard(fx, t)
			"bubble":
				_draw_bubble(fx, t)
			"lightning":
				_draw_lightning(fx, t)
			"star":
				_draw_star(fx, t)
			"aura":
				_draw_aura(fx, t)
			"ash":
				_draw_ash(fx, t)
			"fire_ring":
				_draw_fire_ring(fx, t)
			"text":
				_draw_floating_text(fx, t)


func _draw_slash(fx: Dictionary, t: float) -> void:
	var pos: Vector2 = fx["pos"]
	var col: Color = fx["color"]
	var base_a: float = float(fx["angle"])
	var rad: float = float(fx["radius"])
	var width: float = float(fx["width"]) * (1.0 - t * 0.62)
	var alpha: float = (1.0 - pow(t, 1.8))

	# 沿弧线快速扫过的新月形刀光
	var head: float = lerpf(-1.05, 1.12, pow(t, 0.42))
	var tail: float = lerpf(-1.18, 0.62, pow(t, 1.35))
	var segs: int = 16
	var outer: PackedVector2Array = PackedVector2Array()
	var inner: PackedVector2Array = PackedVector2Array()
	var center_off: Vector2 = Vector2(cos(base_a + PI * 0.5), sin(base_a + PI * 0.5)) * (rad * 0.36)
	var arc_c: Vector2 = pos - center_off

	for i: int in range(segs + 1):
		var u: float = float(i) / float(segs)
		var ang: float = base_a + PI * 0.5 + lerpf(tail, head, u)
		var taper: float = sin(u * PI)
		var dir: Vector2 = Vector2(cos(ang), sin(ang))
		outer.append(arc_c + dir * (rad + width * taper * 0.65))
		inner.append(arc_c + dir * (rad - width * taper * 0.55))

	var poly: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in outer:
		poly.append(p)
	for i: int in range(segs, -1, -1):
		poly.append(inner[i])

	draw_colored_polygon(poly, Color(col.r, col.g, col.b, alpha * 0.88))

	# 亮白刀芯
	var core_line: PackedVector2Array = PackedVector2Array()
	for i: int in range(segs + 1):
		core_line.append(outer[i].lerp(inner[i], 0.42))
	draw_polyline(core_line, Color(1.0, 1.0, 0.96, alpha * 0.96), maxf(2.0, width * 0.24), true)


func _draw_ring(fx: Dictionary, t: float) -> void:
	var pos: Vector2 = fx["pos"]
	var col: Color = fx["color"]
	var ease_t: float = 1.0 - pow(1.0 - t, 3.0)
	var r: float = lerpf(float(fx["r0"]), float(fx["r1"]), ease_t)
	var w: float = maxf(1.0, float(fx["w"]) * (1.0 - t))
	draw_arc(pos, r, 0.0, TAU, 36, Color(col.r, col.g, col.b, (1.0 - t) * 0.82), w, true)


func _draw_impact(fx: Dictionary, t: float) -> void:
	var pos: Vector2 = fx["pos"]
	var col: Color = fx["color"]
	var rad: float = float(fx["radius"]) * (0.35 + 0.85 * (1.0 - pow(1.0 - t, 3.0)))
	var seed_v: int = int(fx["seed"])
	var alpha: float = 1.0 - t * t
	var spikes: int = 8
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(spikes * 2):
		var ang: float = TAU * (float(i) / float(spikes * 2)) + float(seed_v % 13) * 0.1
		var is_tip: bool = (i % 2 == 0)
		var len_r: float = rad * (1.0 if is_tip else 0.34)
		pts.append(pos + Vector2(cos(ang), sin(ang)) * len_r)
	draw_colored_polygon(pts, Color(col.r, col.g, col.b, alpha * 0.85))
	draw_circle(pos, rad * 0.36 * (1.0 - t * 0.5), Color(1.0, 0.98, 0.92, alpha))


func _draw_spark(fx: Dictionary, t: float) -> void:
	var pos: Vector2 = fx["pos"]
	var vel: Vector2 = fx["vel"]
	var col: Color = fx["color"]
	var sz: float = float(fx["size"]) * (1.0 - t * 0.7)
	var alpha: float = 1.0 - t
	var dir: Vector2 = vel.normalized() if vel.length_squared() > 1.0 else Vector2.RIGHT
	draw_line(pos - dir * sz * 2.4, pos + dir * sz * 1.4, Color(col.r, col.g, col.b, alpha), maxf(1.5, sz * 0.65), true)
	draw_circle(pos, sz * 0.55, Color(1.0, 0.99, 0.94, alpha))


func _draw_shield(fx: Dictionary, t: float) -> void:
	var pos: Vector2 = fx["pos"] + Vector2(0.0, lerpf(16.0, -14.0, 1.0 - pow(1.0 - t, 2.0)))
	var col: Color = fx["color"]
	var pop: float = 1.0 + 0.25 * sin(minf(t * 2.5, 1.0) * PI)
	var s: float = float(fx["size"]) * pop
	var alpha: float = sin(clampf(t, 0.0, 1.0) * PI) * 0.92 if t < 0.25 else (1.0 - (t - 0.25) / 0.75) * 0.92
	var pts: PackedVector2Array = PackedVector2Array([
		pos + Vector2(0.0, -s),
		pos + Vector2(s * 0.82, -s * 0.68),
		pos + Vector2(s * 0.72, s * 0.24),
		pos + Vector2(0.0, s * 0.98),
		pos + Vector2(-s * 0.72, s * 0.24),
		pos + Vector2(-s * 0.82, -s * 0.68)
	])
	draw_colored_polygon(pts, Color(col.r, col.g, col.b, alpha * 0.36))
	var closed: PackedVector2Array = pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, Color(col.r, col.g, col.b, alpha), 4.0, true)
	draw_polyline(PackedVector2Array([
		pos + Vector2(-s * 0.35, -s * 0.1),
		pos + Vector2(0.0, s * 0.28),
		pos + Vector2(s * 0.35, -s * 0.1)
	]), Color(0.92, 0.98, 1.0, alpha * 0.9), 3.0, true)


func _draw_shard(fx: Dictionary, t: float) -> void:
	var pos: Vector2 = fx["pos"]
	var col: Color = fx["color"]
	var s: float = float(fx["size"])
	var r: float = float(fx["rot"])
	var alpha: float = 1.0 - t * t
	var pts: PackedVector2Array = PackedVector2Array([
		pos + Vector2(0.0, -s).rotated(r),
		pos + Vector2(s * 0.72, s * 0.2).rotated(r),
		pos + Vector2(-s * 0.52, s * 0.75).rotated(r)
	])
	draw_colored_polygon(pts, Color(col.r, col.g, col.b, alpha * 0.88))


func _draw_bubble(fx: Dictionary, t: float) -> void:
	var pos: Vector2 = fx["pos"]
	var col: Color = fx["color"]
	var r: float = float(fx["size"]) * (0.55 + 0.65 * sin(minf(t * 1.4, 1.0) * PI * 0.5))
	var alpha: float = (1.0 - pow(t, 1.6)) * 0.78
	if bool(fx.get("hollow", false)):
		draw_arc(pos, r, 0.0, TAU, 18, Color(col.r, col.g, col.b, alpha), 2.5, true)
		draw_circle(pos + Vector2(-r * 0.3, -r * 0.3), r * 0.2, Color(0.92, 1.0, 0.82, alpha))
	else:
		draw_circle(pos, r, Color(col.r, col.g, col.b, alpha * 0.48))


func _draw_lightning(fx: Dictionary, t: float) -> void:
	var pts: PackedVector2Array = fx["pts"]
	var col: Color = fx["color"]
	var flicker: float = 1.0 if int(t * 18.0) % 2 == 0 else 0.72
	var alpha: float = (1.0 - t) * flicker
	draw_polyline(pts, Color(col.r, col.g, col.b, alpha * 0.35), 14.0, true)
	draw_polyline(pts, Color(col.r, col.g, col.b, alpha * 0.88), 6.0, true)
	draw_polyline(pts, Color(0.96, 1.0, 1.0, alpha), 2.6, true)
	var branches: Array = fx["branches"]
	for b_var: Variant in branches:
		var bp: PackedVector2Array = b_var
		draw_polyline(bp, Color(col.r, col.g, col.b, alpha * 0.7), 3.0, true)
		draw_polyline(bp, Color(0.95, 1.0, 1.0, alpha * 0.85), 1.4, true)


func _draw_star(fx: Dictionary, t: float) -> void:
	var base_p: Vector2 = fx["pos"]
	var vy: float = float(fx["vy"])
	var pos: Vector2 = base_p + Vector2(0.0, vy * t * float(fx["dur"]))
	var col: Color = fx["color"]
	var s: float = float(fx["size"]) * sin(clampf(t, 0.0, 1.0) * PI)
	if s <= 0.5:
		return
	var alpha: float = (1.0 - t * 0.65)
	if bool(fx.get("plus", false)):
		draw_line(pos + Vector2(-s, 0.0), pos + Vector2(s, 0.0), Color(col.r, col.g, col.b, alpha), 3.0)
		draw_line(pos + Vector2(0.0, -s), pos + Vector2(0.0, s), Color(col.r, col.g, col.b, alpha), 3.0)
	else:
		var pts: PackedVector2Array = PackedVector2Array([
			pos + Vector2(0.0, -s), pos + Vector2(s * 0.28, -s * 0.28),
			pos + Vector2(s, 0.0), pos + Vector2(s * 0.28, s * 0.28),
			pos + Vector2(0.0, s), pos + Vector2(-s * 0.28, s * 0.28),
			pos + Vector2(-s, 0.0), pos + Vector2(-s * 0.28, -s * 0.28)
		])
		draw_colored_polygon(pts, Color(col.r, col.g, col.b, alpha))


func _draw_aura(fx: Dictionary, t: float) -> void:
	var pos: Vector2 = fx["pos"]
	var col: Color = fx["color"]
	var upward: bool = bool(fx["upward"])
	var rad: float = float(fx["radius"])
	var alpha: float = sin(t * PI) * 0.72
	for k: int in range(3):
		var kt: float = clampf(t * 1.35 - float(k) * 0.18, 0.0, 1.0)
		if kt <= 0.0 or kt >= 1.0:
			continue
		var y_off: float = lerpf(42.0, -78.0, kt) if upward else lerpf(-78.0, 42.0, kt)
		var rx: float = rad * (1.0 - kt * 0.22) if upward else rad * (0.72 + kt * 0.35)
		var ry: float = rx * 0.28
		var epts: PackedVector2Array = PackedVector2Array()
		for s: int in range(25):
			var a: float = TAU * (float(s) / 24.0)
			epts.append(pos + Vector2(cos(a) * rx, y_off + sin(a) * ry))
		draw_polyline(epts, Color(col.r, col.g, col.b, sin(kt * PI) * 0.8), 3.5, true)
	# 柔和光柱
	var rect_w: float = rad * 1.35 * (1.0 - t * 0.25)
	draw_rect(Rect2(pos.x - rect_w * 0.5, pos.y - 95.0, rect_w, 130.0), Color(col.r, col.g, col.b, alpha * 0.16))


func _draw_ash(fx: Dictionary, t: float) -> void:
	var pos: Vector2 = fx["pos"]
	var col: Color = fx["color"]
	var s: float = float(fx["size"]) * (1.0 - t * 0.55)
	var r: float = float(fx["rot"])
	var alpha: float = (1.0 - pow(t, 1.4)) * 0.88
	var pts: PackedVector2Array = PackedVector2Array([
		pos + Vector2(-s, -s * 0.45).rotated(r),
		pos + Vector2(s * 0.8, -s * 0.65).rotated(r),
		pos + Vector2(s, s * 0.5).rotated(r),
		pos + Vector2(-s * 0.7, s * 0.6).rotated(r)
	])
	draw_colored_polygon(pts, Color(col.r, col.g, col.b, alpha))


func _draw_fire_ring(fx: Dictionary, t: float) -> void:
	var pos: Vector2 = fx["pos"]
	var col: Color = fx["color"]
	var ease_t: float = 1.0 - pow(1.0 - t, 2.6)
	var r: float = lerpf(16.0, float(fx["max_r"]), ease_t)
	var alpha: float = 1.0 - pow(t, 1.6)
	draw_arc(pos, r, 0.0, TAU, 40, Color(col.r, col.g, col.b, alpha * 0.9), maxf(2.0, 14.0 * (1.0 - t)), true)
	draw_arc(pos, r * 0.94, 0.0, TAU, 40, Color(1.0, 0.92, 0.45, alpha * 0.85), maxf(1.5, 5.0 * (1.0 - t)), true)
	var tongues: int = 12
	var seed_v: int = int(fx["seed"])
	for i: int in range(tongues):
		var a: float = TAU * (float(i) / float(tongues)) + float(seed_v % 7) * 0.2 + t * 0.9
		var dir: Vector2 = Vector2(cos(a), sin(a))
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		var fh: float = (28.0 + float((i * 11) % 14)) * (1.0 - t * 0.65)
		var tri: PackedVector2Array = PackedVector2Array([
			pos + dir * r - perp * (9.0 * (1.0 - t * 0.4)),
			pos + dir * (r + fh),
			pos + dir * r + perp * (9.0 * (1.0 - t * 0.4))
		])
		draw_colored_polygon(tri, Color(1.0, 0.62, 0.14, alpha * 0.85))


func _draw_floating_text(fx: Dictionary, t: float) -> void:
	var font: Font = custom_font if custom_font != null else ThemeDB.fallback_font
	if font == null:
		return
	var text: String = str(fx["text"])
	var col: Color = fx["color"]
	var base_scale: float = float(fx["scale"])
	var pop: float = 1.0 + 0.36 * sin(minf(t * 5.0, 1.0) * PI)
	var fsize: int = maxi(14, int(roundf(32.0 * base_scale * pop)))
	var rise: float = lerpf(0.0, -78.0, 1.0 - pow(1.0 - t, 2.3))
	var base_pos: Vector2 = fx["pos"]
	var pos: Vector2 = base_pos + Vector2(float(fx["drift_x"]) * t, rise)
	var alpha: float = 1.0 if t < 0.58 else clampf(1.0 - (t - 0.58) / 0.42, 0.0, 1.0)

	var text_sz: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
	var draw_p: Vector2 = Vector2(pos.x - text_sz.x * 0.5, pos.y + text_sz.y * 0.25)
	var outline_size: int = maxi(3, int(roundf(5.0 * base_scale)))

	draw_string_outline(font, draw_p + Vector2(0.0, 2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, outline_size, Color(0.02, 0.02, 0.04, alpha * 0.92))
	draw_string(font, draw_p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(col.r, col.g, col.b, alpha))
