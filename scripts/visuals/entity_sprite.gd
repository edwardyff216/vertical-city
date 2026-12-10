class_name EntitySprite
extends Node2D

## 多层轮廓 + 阴影 + 高光程序化角色与怪物精灵（零外部图片依赖）
## 坐标原点 (0, 0) 位于角色脚底地面中心，支持呼吸待机、飘浮、姿态光环、形态切换与受击白闪着色器。

const HIT_FLASH_SHADER_PATH: String = "res://shaders/hit_flash.gdshader"
const TowerEnemyArt = preload("res://scripts/visuals/tower_enemy_art.gd")

@export var sprite_id: String = "ironclad":
	set(value):
		sprite_id = value.strip_edges().to_lower().replace(" ", "_").replace("-", "_")
		queue_redraw()

@export var facing_right: bool = true:
	set(value):
		facing_right = value
		queue_redraw()

@export var entity_scale: float = 1.0:
	set(value):
		entity_scale = clampf(value, 0.25, 3.0)
		queue_redraw()

var stance_visual: String = "none"
var form_name: String = "default"
var flame_count: int = 6
var is_dead_visual: bool = false
var tower_enemy_category: int = STS.EnemyCategory.NORMAL

var _time: float = 0.0
var _phase_offset: float = 0.0
var _flash_mat: ShaderMaterial = null
var _flash_amount: float = 0.0
var _intangible_visual: bool = false

# 动作动画状态
var _anim_offset: Vector2 = Vector2.ZERO
var _anim_scale: Vector2 = Vector2.ONE
var _anim_rot: float = 0.0
var _anim_alpha: float = 1.0
var _block_pulse: float = 0.0
var _buff_pulse: float = 0.0
var _active_tween: Tween = null


func _ready() -> void:
	_phase_offset = fmod(float(sprite_id.hash() & 0x7FFFFFFF) * 0.137, TAU)
	_init_hit_flash_material()
	queue_redraw()


func _init_hit_flash_material() -> void:
	if ResourceLoader.exists(HIT_FLASH_SHADER_PATH):
		var sh: Shader = load(HIT_FLASH_SHADER_PATH) as Shader
		if sh != null:
			_flash_mat = ShaderMaterial.new()
			_flash_mat.shader = sh
			_flash_mat.set_shader_parameter("flash_amount", 0.0)
			material = _flash_mat


## 配置精灵 ID、朝向与缩放
func set_sprite(p_sprite_id: String, p_facing_right: bool = true, p_scale: float = 1.0) -> void:
	sprite_id = p_sprite_id
	facing_right = p_facing_right
	entity_scale = p_scale
	_phase_offset = fmod(float(sprite_id.hash() & 0x7FFFFFFF) * 0.137, TAU)
	is_dead_visual = false
	_anim_alpha = 1.0
	_anim_offset = Vector2.ZERO
	_anim_scale = Vector2.ONE
	_anim_rot = 0.0
	queue_redraw()


func set_facing(p_facing_right: bool) -> void:
	facing_right = p_facing_right


## 设置观者姿态或角色光环视觉（"none", "calm", "wrath", "divinity"）
func set_stance_visual(p_stance: String) -> void:
	stance_visual = p_stance.strip_edges().to_lower()
	queue_redraw()


## 设置怪物形态（如守护者 "offensive"/"defensive"、觉醒者 "unawakened"/"awakened"、乐加维林 "sleeping"/"awake"、异鸟 "flying"/"grounded"、虱子 "curled"、第一勇士 "phase2"、天罚 "intangible"）
func set_form(p_form_name: String) -> void:
	form_name = p_form_name.strip_edges().to_lower()
	_intangible_visual = (form_name == "intangible")
	queue_redraw()


## 设置六火亡魂点亮的鬼火数量（0..6）
func set_flame_count(count: int) -> void:
	flame_count = clampi(count, 0, 6)
	queue_redraw()


func set_intangible(enabled: bool) -> void:
	_intangible_visual = enabled
	queue_redraw()


func reset_visual_state() -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	is_dead_visual = false
	_anim_offset = Vector2.ZERO
	_anim_scale = Vector2.ONE
	_anim_rot = 0.0
	_anim_alpha = 1.0
	_flash_amount = 0.0
	_block_pulse = 0.0
	_buff_pulse = 0.0
	_apply_flash(0.0)
	queue_redraw()


func get_hit_center_local() -> Vector2:
	return Vector2(0.0, -92.0 * entity_scale * _size_variant_mult())


## 播放突进攻击动画
func play_attack(is_right_facing: bool = true) -> void:
	if is_dead_visual:
		return
	var dir: float = 1.0 if is_right_facing else -1.0
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	if not is_inside_tree():
		return
	_active_tween = create_tween()
	_active_tween.set_parallel(false)
	_active_tween.tween_property(self, "_anim_offset", Vector2(-18.0 * dir, 4.0), 0.07).set_ease(Tween.EASE_OUT)
	_active_tween.parallel().tween_property(self, "_anim_scale", Vector2(0.92, 1.07), 0.07)
	_active_tween.tween_property(self, "_anim_offset", Vector2(74.0 * dir, -10.0), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_active_tween.parallel().tween_property(self, "_anim_scale", Vector2(1.16, 0.90), 0.09)
	_active_tween.parallel().tween_property(self, "_anim_rot", 0.14 * dir, 0.09)
	_active_tween.tween_property(self, "_anim_offset", Vector2.ZERO, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_active_tween.parallel().tween_property(self, "_anim_scale", Vector2.ONE, 0.22)
	_active_tween.parallel().tween_property(self, "_anim_rot", 0.0, 0.22)


## 播放受击震退 + 白红闪动画
func play_hit() -> void:
	if is_dead_visual:
		return
	var recoil: float = -1.0 if facing_right else 1.0
	_flash_amount = 1.0
	_apply_flash(1.0)
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	if not is_inside_tree():
		return
	_active_tween = create_tween()
	_active_tween.tween_property(self, "_anim_offset", Vector2(26.0 * recoil, -4.0), 0.05)
	_active_tween.parallel().tween_property(self, "_anim_scale", Vector2(0.86, 1.14), 0.05)
	_active_tween.parallel().tween_property(self, "_anim_rot", 0.10 * recoil, 0.05)
	_active_tween.tween_property(self, "_anim_offset", Vector2(-10.0 * recoil, 2.0), 0.06)
	_active_tween.parallel().tween_property(self, "_anim_scale", Vector2(1.08, 0.94), 0.06)
	_active_tween.tween_property(self, "_anim_offset", Vector2.ZERO, 0.16).set_ease(Tween.EASE_OUT)
	_active_tween.parallel().tween_property(self, "_anim_scale", Vector2.ONE, 0.16)
	_active_tween.parallel().tween_property(self, "_anim_rot", 0.0, 0.16)


## 播放举盾格挡动画
func play_block() -> void:
	if is_dead_visual:
		return
	_block_pulse = 1.0
	if not is_inside_tree():
		return
	var tw: Tween = create_tween()
	tw.tween_property(self, "_anim_scale", Vector2(1.10, 0.92), 0.08)
	tw.tween_property(self, "_anim_scale", Vector2.ONE, 0.20).set_ease(Tween.EASE_OUT)


## 播放增益/施法蓄力动画
func play_buff() -> void:
	if is_dead_visual:
		return
	_buff_pulse = 1.0
	if not is_inside_tree():
		return
	var tw: Tween = create_tween()
	tw.tween_property(self, "_anim_offset", Vector2(0.0, -18.0), 0.14).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "_anim_scale", Vector2(1.07, 1.10), 0.14)
	tw.tween_property(self, "_anim_offset", Vector2.ZERO, 0.24).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(self, "_anim_scale", Vector2.ONE, 0.24)


## 播放死亡倒下与消散动画
func play_death() -> void:
	is_dead_visual = true
	_flash_amount = 0.85
	_apply_flash(0.85)
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	if not is_inside_tree():
		_anim_alpha = 0.0
		return
	var fall_dir: float = -1.0 if facing_right else 1.0
	_active_tween = create_tween()
	_active_tween.tween_property(self, "_anim_offset", Vector2(28.0 * fall_dir, 26.0), 0.42).set_ease(Tween.EASE_IN)
	_active_tween.parallel().tween_property(self, "_anim_rot", 0.48 * fall_dir, 0.42)
	_active_tween.parallel().tween_property(self, "_anim_scale", Vector2(0.95, 0.65), 0.42)
	_active_tween.parallel().tween_property(self, "_anim_alpha", 0.0, 0.48)


func _apply_flash(val: float) -> void:
	if _flash_mat != null:
		_flash_mat.set_shader_parameter("flash_amount", clampf(val, 0.0, 1.0))


func _process(delta: float) -> void:
	_time += delta
	if _flash_amount > 0.0:
		_flash_amount = maxf(0.0, _flash_amount - delta * 4.8)
		_apply_flash(_flash_amount)
	if _block_pulse > 0.0:
		_block_pulse = maxf(0.0, _block_pulse - delta * 2.8)
	if _buff_pulse > 0.0:
		_buff_pulse = maxf(0.0, _buff_pulse - delta * 2.4)
	var target_a: float = _anim_alpha * (0.48 if _intangible_visual and not is_dead_visual else 1.0)
	modulate.a = target_a
	queue_redraw()


func _size_variant_mult() -> float:
	if sprite_id.ends_with("_s") or "small" in sprite_id:
		return 0.68
	if sprite_id.ends_with("_m") or "medium" in sprite_id:
		return 0.86
	if sprite_id.ends_with("_l") or "large" in sprite_id:
		return 1.08
	return 1.0


func _draw() -> void:
	if _anim_alpha <= 0.01:
		return
	var s: float = entity_scale * _size_variant_mult()
	var t: float = _time + _phase_offset

	# 地面椭圆投影（保持贴地）
	_draw_ellipse(Vector2(_anim_offset.x * 0.4, 4.0), 66.0 * s, 16.0 * s, Color(0.0, 0.0, 0.0, 0.42))

	# 呼吸与飘浮位移
	var is_floater: bool = _is_floating_entity(sprite_id)
	var bob_y: float = sin(t * 2.4) * (10.0 if is_floater else 0.0)
	var breathe_y: float = 1.0 + sin(t * 2.6) * (0.015 if is_floater else 0.032)
	var breathe_x: float = 1.0 - (breathe_y - 1.0) * 0.65

	# 姿态与增益背后光环
	if stance_visual != "" and stance_visual != "none":
		_draw_stance_aura(Vector2(_anim_offset.x, -86.0 * s + bob_y), s, t)
	if _buff_pulse > 0.01:
		draw_arc(Vector2(_anim_offset.x, -86.0 * s), (78.0 + (1.0 - _buff_pulse) * 32.0) * s, 0.0, TAU, 32, Color(1.0, 0.86, 0.34, _buff_pulse * 0.65), 4.0 * s, true)

	var flip_x: float = 1.0 if facing_right else -1.0
	draw_set_transform(_anim_offset + Vector2(0.0, bob_y), _anim_rot, Vector2(flip_x * s * _anim_scale.x * breathe_x, s * _anim_scale.y * breathe_y))

	_draw_entity_by_id(sprite_id, t)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 格挡前闪蓝盾弧
	if _block_pulse > 0.01:
		var bx: float = (44.0 if facing_right else -44.0) * s
		draw_arc(Vector2(bx, -82.0 * s), 68.0 * s, -0.95 if facing_right else PI - 0.95, 0.95 if facing_right else PI + 0.95, 18, Color(0.45, 0.84, 1.0, _block_pulse * 0.85), 8.0 * s, true)


func _is_floating_entity(id: String) -> bool:
	for k: String in ["sentry", "hexaghost", "byrd", "chosen", "spheric", "book", "bronze_orb", "collector", "torch_head", "transient", "maw", "giant_head", "nemesis", "dagger", "donu", "deca", "spear", "shield", "orb_walker", "repulsor", "exploder"]:
		if k in id:
			if k == "byrd" and form_name == "grounded":
				return false
			return true
	return false


func _draw_stance_aura(c: Vector2, s: float, t: float) -> void:
	match stance_visual:
		"calm":
			for k: int in range(3):
				var r: float = (72.0 + float(k) * 14.0 + sin(t * 2.0 + float(k)) * 5.0) * s
				draw_arc(c, r, t * (0.7 if k % 2 == 0 else -0.5), t * (0.7 if k % 2 == 0 else -0.5) + PI * 1.3, 28, Color(0.28, 0.84, 1.0, 0.36 - float(k) * 0.08), 3.5 * s, true)
			draw_circle(c, 68.0 * s, Color(0.18, 0.64, 0.92, 0.14))
		"wrath":
			draw_circle(c, 82.0 * s, Color(0.98, 0.18, 0.14, 0.22))
			for i: int in range(10):
				var a: float = TAU * (float(i) / 10.0) + sin(t * 7.0 + float(i)) * 0.14
				var d: Vector2 = Vector2(cos(a), sin(a))
				var p: Vector2 = Vector2(-d.y, d.x)
				var len_f: float = (94.0 + sin(t * 11.0 + float(i) * 1.9) * 18.0) * s
				draw_colored_polygon(PackedVector2Array([c + d * 56.0 * s - p * 12.0 * s, c + d * len_f, c + d * 56.0 * s + p * 12.0 * s]), Color(1.0, 0.36, 0.12, 0.45))
		"divinity":
			draw_circle(c, 92.0 * s, Color(0.86, 0.42, 1.0, 0.20))
			for i: int in range(12):
				var a: float = t * 0.45 + TAU * (float(i) / 12.0)
				var r_out: float = (112.0 if i % 2 == 0 else 84.0) * s
				draw_line(c + Vector2(cos(a), sin(a)) * 46.0 * s, c + Vector2(cos(a), sin(a)) * r_out, Color(1.0, 0.88, 0.36, 0.62), 3.6 * s)
			draw_arc(c, 74.0 * s, 0.0, TAU, 36, Color(1.0, 0.90, 0.42, 0.72), 3.2 * s, true)


func _draw_entity_by_id(id: String, t: float) -> void:
	if TowerEnemyArt.draw_unit(self, id, tower_enemy_category, t):
		return
	# 4 位主角
	if id == "ironclad" or id == "warrior" or id == "red":
		_draw_ironclad(t)
		return
	if id == "silent" or id == "the_silent" or id == "rogue" or id == "green":
		_draw_silent(t)
		return
	if id == "defect" or id == "robot" or id == "blue":
		_draw_defect(t)
		return
	if id == "watcher" or id == "monk" or id == "purple":
		_draw_watcher(t)
		return

	# 终幕 Boss / 精英
	if "heart" in id:
		_draw_corrupt_heart(t)
	elif "spire_spear" in id or id == "spear":
		_draw_spire_spear(t)
	elif "spire_shield" in id or id == "shield":
		_draw_spire_shield(t)
	# Act 1 怪物 / 精英 / Boss
	elif "jaw_worm" in id or "jawworm" in id:
		_draw_jaw_worm(t)
	elif "cultist" in id:
		_draw_cultist(t)
	elif "louse" in id:
		_draw_louse("green" in id, t)
	elif "slime_boss" in id:
		_draw_slime(Color(0.28, 0.78, 0.34), false, true, t)
	elif "spike_slime" in id:
		_draw_slime(Color(0.36, 0.42, 0.56), true, false, t)
	elif "acid_slime" in id or "slime" in id:
		_draw_slime(Color(0.34, 0.84, 0.30), false, false, t)
	elif "gremlin_nob" in id or id == "nob":
		_draw_gremlin_nob(t)
	elif "gremlin_leader" in id:
		_draw_gremlin_leader(t)
	elif "gremlin" in id:
		_draw_gremlin(id, t)
	elif "fungi" in id or "mushroom" in id:
		_draw_fungi_beast(t)
	elif "taskmaster" in id:
		_draw_slaver(Color(0.58, 0.14, 0.16), true, t)
	elif "slaver" in id:
		_draw_slaver(Color(0.68, 0.18, 0.18) if "red" in id else Color(0.20, 0.44, 0.68), false, t)
	elif "looter" in id or "mugger" in id:
		_draw_looter("mugger" in id, t)
	elif "sentr" in id:
		_draw_sentry(t)
	elif "lagavulin" in id:
		_draw_lagavulin(t)
	elif "spheric" in id:
		_draw_spheric_guardian(t)
	elif "guardian" in id:
		_draw_guardian(t)
	elif "hexaghost" in id:
		_draw_hexaghost(t)
	# Act 2 怪物 / 精英 / Boss
	elif "snecko" in id:
		_draw_snecko(t)
	elif "byrd" in id:
		_draw_byrd(t)
	elif "shelled" in id or "parasite" in id:
		_draw_shelled_parasite(t)
	elif "centurion" in id or "knight" in id:
		_draw_centurion(t)
	elif "mystic" in id or "healer" in id:
		_draw_mystic(t)
	elif "chosen" in id:
		_draw_chosen(t)
	elif "snake_plant" in id:
		_draw_snake_plant(t)
	elif "book" in id or "stabbing" in id:
		_draw_book_of_stabbing(t)
	elif "bronze_orb" in id:
		_draw_bronze_orb(t)
	elif "automaton" in id:
		_draw_bronze_automaton(t)
	elif "torch_head" in id:
		_draw_torch_head(t)
	elif "collector" in id:
		_draw_collector(t)
	elif "champ" in id:
		_draw_champ(t)
	# Act 3 怪物 / 精英 / Boss
	elif "darkling" in id:
		_draw_darkling(t)
	elif "spire_growth" in id or "growth" in id:
		_draw_spire_growth(t)
	elif "transient" in id:
		_draw_transient(t)
	elif "writhing" in id:
		_draw_writhing_mass(t)
	elif "maw" in id:
		_draw_maw(t)
	elif "giant_head" in id:
		_draw_giant_head(t)
	elif "nemesis" in id:
		_draw_nemesis(t)
	elif "reptomancer" in id:
		_draw_reptomancer(t)
	elif "dagger" in id:
		_draw_floating_dagger(t)
	elif "orb_walker" in id or "spiker" in id or "repulsor" in id or "exploder" in id:
		_draw_ancient_construct(id, t)
	elif "awakened" in id:
		_draw_awakened_one(t)
	elif "time_eater" in id or "timeeater" in id:
		_draw_time_eater(t)
	elif "donu" in id:
		_draw_donu(t)
	elif "deca" in id:
		_draw_deca(t)
	else:
		_draw_fallback_creature(id, t)


# ==============================================================================
# 4 位主角 (Heroes)
# ==============================================================================
func _draw_ironclad(t: float) -> void:
	var ink: Color = Color(0.07, 0.03, 0.04)
	var cape_sway: float = sin(t * 3.1) * 9.0
	# 破损暗红披风
	var cape: PackedVector2Array = PackedVector2Array([
		Vector2(-16, -130), Vector2(-62 + cape_sway, -42),
		Vector2(-74 + cape_sway * 1.2, -6), Vector2(-42 + cape_sway * 0.6, -18),
		Vector2(-24 + cape_sway * 0.4, -4), Vector2(-4, -38)
	])
	_poly_fill_out(cape, Color(0.46, 0.08, 0.09), ink, 3.0)
	# 双腿护胫
	_poly_fill_out(PackedVector2Array([Vector2(-22, -52), Vector2(-6, -52), Vector2(-12, 0), Vector2(-30, 0)]), Color(0.24, 0.22, 0.26), ink, 2.5)
	_poly_fill_out(PackedVector2Array([Vector2(6, -52), Vector2(24, -52), Vector2(30, 0), Vector2(12, 0)]), Color(0.30, 0.28, 0.34), ink, 2.5)
	# 红铁重甲胸膛
	var torso: PackedVector2Array = PackedVector2Array([
		Vector2(-32, -128), Vector2(32, -128), Vector2(24, -50), Vector2(-24, -50)
	])
	_poly_fill_out(torso, Color(0.72, 0.14, 0.14), ink, 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -124), Vector2(28, -124), Vector2(21, -54), Vector2(0, -54)]), Color(0.86, 0.22, 0.18))
	draw_rect(Rect2(-24, -64, 48, 12), Color(0.28, 0.18, 0.10))
	draw_rect(Rect2(-7, -65, 14, 14), Color(0.92, 0.74, 0.26))
	# 厚重尖刺肩甲
	_poly_fill_out(PackedVector2Array([Vector2(-48, -118), Vector2(-26, -142), Vector2(-8, -122), Vector2(-28, -100)]), Color(0.54, 0.12, 0.14), ink, 2.8)
	_poly_fill_out(PackedVector2Array([Vector2(10, -122), Vector2(32, -144), Vector2(52, -118), Vector2(30, -98)]), Color(0.76, 0.18, 0.18), ink, 2.8)
	# 恶魔角面具头盔
	var head: PackedVector2Array = PackedVector2Array([
		Vector2(-20, -162), Vector2(0, -172), Vector2(22, -160),
		Vector2(24, -134), Vector2(4, -122), Vector2(-18, -132)
	])
	_poly_fill_out(head, Color(0.84, 0.78, 0.72), ink, 2.8)
	# 暗红战纹与双角
	_poly_fill_out(PackedVector2Array([Vector2(-16, -158), Vector2(-40, -196), Vector2(-6, -168)]), Color(0.68, 0.14, 0.12), ink, 2.4)
	_poly_fill_out(PackedVector2Array([Vector2(10, -162), Vector2(38, -202), Vector2(20, -154)]), Color(0.82, 0.20, 0.16), ink, 2.4)
	draw_colored_polygon(PackedVector2Array([Vector2(2, -150), Vector2(18, -154), Vector2(14, -145)]), Color(1.0, 0.78, 0.18))
	draw_colored_polygon(PackedVector2Array([Vector2(-12, -150), Vector2(-2, -146), Vector2(-8, -143)]), Color(1.0, 0.62, 0.14))
	# 巨型锯齿大剑（高举斜握）
	var sw_bob: float = sin(t * 2.6 + 0.5) * 3.0
	var hilt: Vector2 = Vector2(34, -84 + sw_bob)
	var tip: Vector2 = Vector2(96, -186 + sw_bob)
	var dir: Vector2 = (tip - hilt).normalized()
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var blade: PackedVector2Array = PackedVector2Array([
		hilt + perp * 11.0, tip - dir * 24.0 + perp * 14.0, tip,
		tip - dir * 20.0 - perp * 11.0, hilt - perp * 11.0
	])
	_poly_fill_out(blade, Color(0.76, 0.80, 0.86), ink, 2.6)
	draw_line(hilt, tip - dir * 6.0, Color(0.96, 0.98, 1.0, 0.85), 3.5)
	draw_line(hilt - perp * 22.0, hilt + perp * 22.0, Color(0.86, 0.66, 0.24), 7.0)
	draw_line(hilt, hilt - dir * 26.0, Color(0.38, 0.18, 0.10), 6.0)
	draw_circle(hilt + Vector2(-2, 2), 9.0, Color(0.62, 0.14, 0.14))


func _draw_silent(t: float) -> void:
	var ink: Color = Color(0.04, 0.06, 0.05)
	var sway: float = sin(t * 3.6) * 11.0
	# 飘动围巾与绿色破旧斗篷
	var scarf: PackedVector2Array = PackedVector2Array([
		Vector2(-10, -124), Vector2(-58 + sway, -112), Vector2(-88 + sway * 1.4, -86),
		Vector2(-68 + sway * 1.1, -78), Vector2(-36 + sway * 0.6, -98)
	])
	_poly_fill_out(scarf, Color(0.18, 0.56, 0.32), ink, 2.5)
	var cloak: PackedVector2Array = PackedVector2Array([
		Vector2(-24, -126), Vector2(22, -124), Vector2(36, -10),
		Vector2(14, -22), Vector2(0, -4), Vector2(-18, -20),
		Vector2(-44 + sway * 0.5, -6), Vector2(-38 + sway * 0.3, -72)
	])
	_poly_fill_out(cloak, Color(0.12, 0.36, 0.24), ink, 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -120), Vector2(20, -120), Vector2(30, -18), Vector2(4, -24)]), Color(0.18, 0.48, 0.32))
	# 兜帽
	var hood: PackedVector2Array = PackedVector2Array([
		Vector2(-26, -126), Vector2(-30, -162), Vector2(-4, -176),
		Vector2(24, -158), Vector2(20, -124)
	])
	_poly_fill_out(hood, Color(0.14, 0.42, 0.28), ink, 2.8)
	# 标志性苍白兽骨头骨面具
	var skull: PackedVector2Array = PackedVector2Array([
		Vector2(-10, -164), Vector2(18, -162), Vector2(34, -142),
		Vector2(18, -126), Vector2(-8, -134)
	])
	_poly_fill_out(skull, Color(0.92, 0.89, 0.80), ink, 2.4)
	# 骨角
	_poly_fill_out(PackedVector2Array([Vector2(-4, -162), Vector2(-28, -190), Vector2(6, -166)]), Color(0.84, 0.78, 0.66), ink, 2.2)
	_poly_fill_out(PackedVector2Array([Vector2(8, -162), Vector2(-2, -194), Vector2(16, -158)]), Color(0.90, 0.86, 0.76), ink, 2.2)
	draw_circle(Vector2(14, -147), 5.2, ink)
	draw_circle(Vector2(15, -147), 2.2, Color(0.56, 1.0, 0.46))
	# 双持翠刃匕首
	var d_bob: float = sin(t * 3.0) * 4.0
	_draw_dagger_world(Vector2(30, -82 + d_bob), Vector2(82, -104 + d_bob), Color(0.56, 0.98, 0.62))
	_draw_dagger_world(Vector2(-18, -72 - d_bob), Vector2(32, -52 - d_bob), Color(0.82, 0.96, 0.90))


func _draw_defect(t: float) -> void:
	var ink: Color = Color(0.05, 0.08, 0.14)
	# 背后的悬浮充能环
	draw_arc(Vector2(0, -106), 64.0, 0.0, TAU, 36, Color(0.28, 0.84, 1.0, 0.32), 2.5, true)
	var orb_cols: Array[Color] = [Color(1.0, 0.88, 0.30), Color(0.42, 0.86, 1.0), Color(0.76, 0.38, 1.0)]
	for k: int in range(3):
		var a: float = t * 1.4 + float(k) * (TAU / 3.0)
		var op: Vector2 = Vector2(cos(a) * 64.0, -106.0 + sin(a) * 28.0)
		var ocol: Color = orb_cols[k]
		draw_circle(op, 7.5, ocol)
		draw_circle(op, 3.5, Color.WHITE)
	# 机械双腿
	_poly_fill_out(PackedVector2Array([Vector2(-20, -48), Vector2(-6, -48), Vector2(-14, 0), Vector2(-26, 0)]), Color(0.32, 0.42, 0.56), ink, 2.5)
	_poly_fill_out(PackedVector2Array([Vector2(6, -48), Vector2(20, -48), Vector2(28, 0), Vector2(14, 0)]), Color(0.38, 0.50, 0.66), ink, 2.5)
	# 蓝铜机械躯干与裂纹核心
	var chest: PackedVector2Array = PackedVector2Array([
		Vector2(-32, -126), Vector2(30, -126), Vector2(22, -48), Vector2(-22, -48)
	])
	_poly_fill_out(chest, Color(0.18, 0.44, 0.68), ink, 3.0)
	draw_rect(Rect2(-34, -126, 66, 14), Color(0.74, 0.54, 0.28))
	# 发光核心（带裂纹）
	var pulse: float = 0.86 + 0.14 * sin(t * 5.0)
	draw_circle(Vector2(4, -88), 19.0, Color(0.10, 0.18, 0.28))
	draw_circle(Vector2(4, -88), 14.0 * pulse, Color(0.28, 0.92, 1.0))
	draw_circle(Vector2(4, -88), 7.0 * pulse, Color.WHITE)
	draw_line(Vector2(-4, -98), Vector2(12, -78), Color(0.08, 0.14, 0.22), 2.2)
	# 破损蓝色围巾
	var sway: float = sin(t * 3.0) * 7.0
	_poly_fill_out(PackedVector2Array([Vector2(-18, -126), Vector2(-56 + sway, -96), Vector2(-46 + sway, -76), Vector2(-12, -110)]), Color(0.68, 0.48, 0.24), ink, 2.2)
	# 圆顶机械头与明亮发光独眼
	draw_circle(Vector2(2, -148), 26.0, Color(0.22, 0.50, 0.76))
	draw_arc(Vector2(2, -148), 26.0, 0.0, TAU, 24, ink, 3.0, true)
	draw_line(Vector2(-10, -172), Vector2(-18, -190), Color(0.74, 0.54, 0.28), 4.0)
	draw_circle(Vector2(-18, -192), 4.5, Color(0.36, 0.96, 1.0))
	draw_circle(Vector2(12, -148), 12.0, Color(0.08, 0.10, 0.16))
	draw_circle(Vector2(13, -148), 8.2 * pulse, Color(1.0, 0.88, 0.28))
	draw_circle(Vector2(15, -150), 3.0, Color.WHITE)
	# 机械爪臂
	draw_line(Vector2(26, -110), Vector2(54, -82), Color(0.72, 0.54, 0.28), 8.0)
	draw_circle(Vector2(56, -80), 8.0, Color(0.32, 0.88, 1.0))


func _draw_watcher(t: float) -> void:
	var ink: Color = Color(0.08, 0.03, 0.12)
	var sway: float = sin(t * 2.5) * 10.0
	# 背后莲华淡光环
	var lc: Vector2 = Vector2(0, -118)
	for i: int in range(7):
		var a: float = -PI * 0.5 + (float(i) - 3.0) * 0.42
		var pet: PackedVector2Array = PackedVector2Array([
			lc, lc + Vector2(-10, -34).rotated(a),
			lc + Vector2(0, -64).rotated(a), lc + Vector2(10, -34).rotated(a)
		])
		draw_colored_polygon(pet, Color(0.86, 0.48, 1.0, 0.22))
	# 飘逸金紫飘带
	var sash: PackedVector2Array = PackedVector2Array([
		Vector2(-14, -98), Vector2(-58 + sway, -66), Vector2(-78 + sway * 1.2, -26),
		Vector2(-58 + sway, -24), Vector2(-30 + sway * 0.5, -62)
	])
	_poly_fill_out(sash, Color(0.94, 0.76, 0.28), ink, 2.2)
	# 紫金僧袍
	var robe: PackedVector2Array = PackedVector2Array([
		Vector2(-24, -126), Vector2(24, -126), Vector2(36, 0),
		Vector2(-34, 0)
	])
	_poly_fill_out(robe, Color(0.42, 0.16, 0.54), ink, 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -124), Vector2(14, -124), Vector2(18, 0), Vector2(-6, 0)]), Color(0.62, 0.26, 0.72))
	draw_rect(Rect2(-26, -78, 52, 12), Color(0.96, 0.78, 0.26))
	# 头部 + 蒙眼白布 + 发光第三只眼
	draw_circle(Vector2(2, -148), 21.0, Color(0.88, 0.78, 0.70))
	draw_arc(Vector2(2, -148), 21.0, 0.0, TAU, 22, ink, 2.6, true)
	draw_rect(Rect2(-19, -157, 42, 14), Color(0.96, 0.94, 0.98))
	draw_line(Vector2(-18, -152), Vector2(-42 + sway * 0.7, -142), Color(0.96, 0.94, 0.98), 6.0)
	draw_circle(Vector2(10, -150), 4.2, Color(0.84, 0.36, 1.0))
	draw_circle(Vector2(10, -150), 1.8, Color(1.0, 0.92, 0.42))
	# 僧冠发髻
	draw_circle(Vector2(-2, -172), 10.0, Color(0.18, 0.10, 0.24))
	# 紫金新月法杖
	var staff_b: Vector2 = Vector2(44, 0)
	var staff_t: Vector2 = Vector2(56, -182 + sin(t * 2.2) * 3.0)
	draw_line(staff_b, staff_t, Color(0.88, 0.70, 0.26), 6.5)
	draw_arc(staff_t + Vector2(0, -10), 18.0, -0.3, PI + 0.3, 18, Color(0.98, 0.82, 0.32), 5.0, true)
	draw_circle(staff_t + Vector2(0, -12), 7.5, Color(0.86, 0.48, 1.0))
	draw_circle(staff_t + Vector2(0, -12), 3.2, Color.WHITE)


# ==============================================================================
# Act 1 怪物 / 精英 / Boss
# ==============================================================================
func _draw_jaw_worm(t: float) -> void:
	var ink: Color = Color(0.08, 0.06, 0.05)
	var chomp: float = absf(sin(t * 3.2)) * 12.0
	var body: PackedVector2Array = PackedVector2Array([
		Vector2(-58, -4), Vector2(-62, -44), Vector2(-34, -84), Vector2(18, -90),
		Vector2(56, -54), Vector2(44, -4)
	])
	_poly_fill_out(body, Color(0.48, 0.45, 0.34), ink, 3.0)
	# 背部甲壳分节
	for k: int in range(3):
		var x: float = -34.0 + float(k) * 24.0
		draw_arc(Vector2(x, -46), 34.0, -PI * 0.85, -PI * 0.15, 10, Color(0.32, 0.30, 0.22), 5.0, true)
	# 巨大獠牙上下颌（朝向 +X）
	draw_colored_polygon(PackedVector2Array([Vector2(18, -56), Vector2(68, -62 - chomp), Vector2(64, -18 + chomp * 0.5), Vector2(16, -24)]), Color(0.34, 0.08, 0.10))
	for i: int in range(4):
		var tx: float = 28.0 + float(i) * 10.0
		draw_colored_polygon(PackedVector2Array([Vector2(tx - 4, -56 - chomp * 0.6), Vector2(tx + 4, -56 - chomp * 0.6), Vector2(tx, -38 - chomp * 0.3)]), Color(0.95, 0.92, 0.82))
		draw_colored_polygon(PackedVector2Array([Vector2(tx - 4, -22 + chomp * 0.3), Vector2(tx + 4, -22 + chomp * 0.3), Vector2(tx, -36)]), Color(0.95, 0.92, 0.82))
	draw_circle(Vector2(28, -72), 6.5, Color(0.98, 0.84, 0.24))
	draw_circle(Vector2(30, -72), 2.8, ink)


func _draw_cultist(t: float) -> void:
	var ink: Color = Color(0.04, 0.05, 0.10)
	var flap: float = sin(t * 4.5) * 14.0
	# 标志性深蓝羽翼袖袍
	var lwing: PackedVector2Array = PackedVector2Array([Vector2(-18, -112), Vector2(-68, -78 + flap), Vector2(-46, -42 + flap * 0.5), Vector2(-14, -76)])
	var rwing: PackedVector2Array = PackedVector2Array([Vector2(18, -112), Vector2(68, -82 - flap), Vector2(46, -44 - flap * 0.5), Vector2(14, -76)])
	_poly_fill_out(lwing, Color(0.14, 0.24, 0.48), ink, 2.6)
	_poly_fill_out(rwing, Color(0.18, 0.30, 0.56), ink, 2.6)
	_poly_fill_out(PackedVector2Array([Vector2(-26, -118), Vector2(26, -118), Vector2(36, 0), Vector2(-36, 0)]), Color(0.15, 0.26, 0.50), ink, 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-24, -124), Vector2(0, -166), Vector2(24, -124)]), Color(0.18, 0.32, 0.58))
	# 乌鸦头骨面具与亮黄眼
	var beak: PackedVector2Array = PackedVector2Array([
		Vector2(-14, -156), Vector2(16, -156), Vector2(46, -138), Vector2(14, -128), Vector2(-12, -132)
	])
	_poly_fill_out(beak, Color(0.94, 0.91, 0.84), ink, 2.4)
	draw_circle(Vector2(10, -145), 6.0, Color(1.0, 0.88, 0.22))
	draw_circle(Vector2(12, -145), 2.4, ink)


func _draw_louse(is_green: bool, _t: float) -> void:
	var ink: Color = Color(0.06, 0.05, 0.06)
	var col: Color = Color(0.32, 0.68, 0.30) if is_green else Color(0.76, 0.26, 0.26)
	if form_name == "curled":
		draw_circle(Vector2(0, -38), 38.0, col)
		draw_arc(Vector2(0, -38), 38.0, 0.0, TAU, 24, ink, 3.0, true)
		draw_arc(Vector2(0, -38), 24.0, 0.4, PI * 1.6, 16, col.darkened(0.35), 4.0, true)
		return
	_draw_ellipse(Vector2(0, -34), 48.0, 32.0, col)
	for k: int in range(-1, 2):
		draw_arc(Vector2(float(k) * 18.0, -30), 28.0, -PI * 0.8, -PI * 0.2, 10, col.darkened(0.32), 3.6, true)
	for l: int in range(4):
		var lx: float = -28.0 + float(l) * 18.0
		draw_line(Vector2(lx, -10), Vector2(lx + 4.0, 2.0), ink, 4.0)
	draw_circle(Vector2(30, -34), 5.0, Color(0.98, 0.94, 0.82))
	draw_circle(Vector2(32, -34), 2.2, ink)
	draw_line(Vector2(36, -46), Vector2(54, -64), col.lightened(0.25), 2.5)


func _draw_slime(col: Color, spiky: bool, is_boss: bool, t: float) -> void:
	var ink: Color = Color(0.05, 0.08, 0.06)
	var sc: float = 1.48 if is_boss else 1.0
	var jiggle: float = sin(t * 4.2) * 5.0
	var pts: PackedVector2Array = PackedVector2Array()
	var segs: int = 18
	for i: int in range(segs + 1):
		var a: float = PI + PI * (float(i) / float(segs))
		var rx: float = (56.0 + jiggle) * sc
		var ry: float = (52.0 - jiggle * 0.7) * sc
		if spiky and i % 3 == 1:
			rx *= 1.24
			ry *= 1.28
		pts.append(Vector2(cos(a) * rx, -4.0 + sin(a) * ry))
	_poly_fill_out(pts, col, ink, 3.0)
	# 半透明高光与内部气泡
	draw_circle(Vector2(-18 * sc, -30 * sc), 11.0 * sc, col.lightened(0.42))
	draw_circle(Vector2(18 * sc, -18 * sc), 7.0 * sc, col.darkened(0.25))
	draw_circle(Vector2(-6 * sc, -16 * sc), 5.0 * sc, col.lightened(0.25))
	# 眼睛与嘴
	draw_circle(Vector2(12 * sc, -28 * sc), 7.0 * sc, ink)
	draw_circle(Vector2(30 * sc, -26 * sc), 6.0 * sc, ink)
	draw_circle(Vector2(13 * sc, -29 * sc), 2.8 * sc, Color(1.0, 0.92, 0.34))
	draw_circle(Vector2(31 * sc, -27 * sc), 2.4 * sc, Color(1.0, 0.92, 0.34))
	if is_boss:
		# 史莱姆老大经典绅士礼帽！
		var hat_y: float = -54.0 * sc
		draw_rect(Rect2(-46.0 * sc, hat_y - 6.0, 92.0 * sc, 12.0), Color(0.14, 0.13, 0.16))
		draw_rect(Rect2(-28.0 * sc, hat_y - 44.0 * sc, 56.0 * sc, 42.0 * sc), Color(0.16, 0.15, 0.20))
		draw_rect(Rect2(-28.0 * sc, hat_y - 16.0, 56.0 * sc, 10.0), Color(0.84, 0.22, 0.22))
		# 凶恶锯齿大嘴
		draw_polyline(PackedVector2Array([Vector2(-4, -12) * sc, Vector2(10, -18) * sc, Vector2(22, -10) * sc, Vector2(36, -16) * sc]), ink, 3.5)


func _draw_gremlin(id: String, t: float) -> void:
	var ink: Color = Color(0.08, 0.04, 0.04)
	var skin: Color = Color(0.76, 0.26, 0.24)
	if "sneaky" in id:
		skin = Color(0.32, 0.56, 0.42)
	elif "fat" in id:
		skin = Color(0.68, 0.52, 0.34)
	elif "shield" in id:
		skin = Color(0.46, 0.54, 0.68)
	elif "wizard" in id:
		skin = Color(0.48, 0.32, 0.68)
	var bw: float = 34.0 if "fat" in id else 22.0
	_draw_ellipse(Vector2(0, -40), bw, 32.0, skin)
	draw_circle(Vector2(4, -78), 18.0, skin)
	# 尖耳朵
	_poly_fill_out(PackedVector2Array([Vector2(-10, -82), Vector2(-36, -96), Vector2(-12, -70)]), skin, ink, 2.2)
	_poly_fill_out(PackedVector2Array([Vector2(14, -84), Vector2(36, -98), Vector2(16, -72)]), skin, ink, 2.2)
	draw_circle(Vector2(10, -78), 4.0, Color(1.0, 0.90, 0.24))
	if "shield" in id:
		_poly_fill_out(PackedVector2Array([Vector2(20, -84), Vector2(50, -68), Vector2(46, -12), Vector2(20, -2)]), Color(0.56, 0.66, 0.78), ink, 3.0)
	elif "wizard" in id:
		_poly_fill_out(PackedVector2Array([Vector2(-20, -90), Vector2(24, -90), Vector2(4, -142)]), Color(0.24, 0.16, 0.48), ink, 2.5)
		draw_line(Vector2(24, 0), Vector2(34, -102), Color(0.52, 0.36, 0.20), 4.5)
		draw_circle(Vector2(34, -106), 9.0 + sin(t * 6.0) * 2.0, Color(0.98, 0.52, 1.0))
	elif "sneaky" in id:
		_draw_dagger_world(Vector2(18, -46), Vector2(56, -64), Color(0.88, 0.96, 0.92))
	else:
		draw_line(Vector2(18, -44), Vector2(48, -96), Color(0.46, 0.28, 0.14), 10.0)


func _draw_gremlin_nob(t: float) -> void:
	var ink: Color = Color(0.08, 0.02, 0.03)
	# 庞大壮硕红色肌肉巨怪
	_poly_fill_out(PackedVector2Array([Vector2(-46, 0), Vector2(-58, -108), Vector2(-28, -162), Vector2(34, -160), Vector2(62, -104), Vector2(48, 0)]), Color(0.76, 0.18, 0.16), ink, 3.6)
	draw_colored_polygon(PackedVector2Array([Vector2(-32, -96), Vector2(36, -96), Vector2(28, -32), Vector2(-26, -32)]), Color(0.86, 0.32, 0.24))
	draw_rect(Rect2(-44, -42, 88, 18), Color(0.32, 0.20, 0.12))
	# 巨大尖角头颅
	draw_circle(Vector2(8, -174), 30.0, Color(0.80, 0.22, 0.18))
	_poly_fill_out(PackedVector2Array([Vector2(-14, -190), Vector2(-54, -228), Vector2(-4, -176)]), Color(0.92, 0.86, 0.72), ink, 2.8)
	_poly_fill_out(PackedVector2Array([Vector2(20, -192), Vector2(62, -230), Vector2(28, -172)]), Color(0.92, 0.86, 0.72), ink, 2.8)
	draw_circle(Vector2(18, -176), 6.5, Color(1.0, 0.86, 0.18))
	# 巨型颅骨钉刺战棒
	var club_s: float = sin(t * 2.2) * 5.0
	_poly_fill_out(PackedVector2Array([Vector2(44, -92), Vector2(96, -198 + club_s), Vector2(126, -182 + club_s), Vector2(62, -82)]), Color(0.42, 0.26, 0.14), ink, 3.0)
	draw_circle(Vector2(108, -188 + club_s), 14.0, Color(0.92, 0.88, 0.78))


func _draw_fungi_beast(t: float) -> void:
	var ink: Color = Color(0.08, 0.05, 0.07)
	_draw_ellipse(Vector2(0, -40), 48.0, 30.0, Color(0.42, 0.34, 0.28))
	for lx: float in [-30.0, -10.0, 12.0, 30.0]:
		draw_line(Vector2(lx, -16), Vector2(lx, 2), Color(0.30, 0.24, 0.20), 8.0)
	# 背部大号红粉蘑菇伞盖
	draw_rect(Rect2(-12, -96, 22, 34), Color(0.90, 0.84, 0.74))
	_poly_fill_out(PackedVector2Array([Vector2(-52, -88), Vector2(-28, -126), Vector2(16, -130), Vector2(46, -90)]), Color(0.84, 0.28, 0.42), ink, 2.8)
	draw_circle(Vector2(-18, -106), 7.0, Color(0.98, 0.90, 0.82))
	draw_circle(Vector2(12, -112), 8.5, Color(0.98, 0.90, 0.82))
	draw_circle(Vector2(28, -98), 5.0, Color(0.98, 0.90, 0.82))
	# 漂浮孢子
	for i: int in range(4):
		var sy: float = -132.0 - fmod(t * 20.0 + float(i) * 14.0, 42.0)
		draw_circle(Vector2(-24.0 + float(i) * 18.0 + sin(t * 2.0 + float(i)) * 6.0, sy), 3.8, Color(0.68, 0.98, 0.56, 0.72))
	draw_circle(Vector2(34, -44), 5.5, Color(1.0, 0.84, 0.32))


func _draw_slaver(tunic_c: Color, is_boss: bool, t: float) -> void:
	var ink: Color = Color(0.06, 0.04, 0.06)
	var sc: float = 1.24 if is_boss else 1.0
	_poly_fill_out(PackedVector2Array([Vector2(-28, -128) * sc, Vector2(28, -128) * sc, Vector2(36, 0) * sc, Vector2(-34, 0) * sc]), tunic_c, ink, 3.0)
	draw_circle(Vector2(4, -148) * sc, 20.0 * sc, tunic_c.darkened(0.25))
	draw_circle(Vector2(12, -148) * sc, 4.2 * sc, Color(1.0, 0.86, 0.28))
	if is_boss:
		# 监工长鞭
		var wp: PackedVector2Array = PackedVector2Array()
		for i: int in range(8):
			var u: float = float(i) / 7.0
			wp.append(Vector2(32.0 + u * 84.0, -96.0 + sin(u * PI * 2.0 + t * 5.0) * 26.0) * sc)
		draw_polyline(wp, Color(0.76, 0.72, 0.68), 5.0, true)
	else:
		# 三叉戟/长矛
		draw_line(Vector2(-12, -44), Vector2(78, -126), Color(0.46, 0.30, 0.16), 5.5)
		draw_line(Vector2(78, -126), Vector2(96, -142), Color(0.86, 0.90, 0.94), 5.0)
		draw_line(Vector2(68, -130), Vector2(88, -152), Color(0.86, 0.90, 0.94), 3.5)
		draw_line(Vector2(82, -116), Vector2(102, -132), Color(0.86, 0.90, 0.94), 3.5)


func _draw_looter(is_mugger: bool, _t: float) -> void:
	var ink: Color = Color(0.05, 0.05, 0.07)
	var col: Color = Color(0.32, 0.24, 0.42) if is_mugger else Color(0.36, 0.30, 0.24)
	# 鼓鼓的金币袋
	draw_circle(Vector2(-32, -62), 26.0, Color(0.68, 0.54, 0.30))
	draw_arc(Vector2(-32, -62), 26.0, 0.0, TAU, 18, ink, 2.5, true)
	_poly_fill_out(PackedVector2Array([Vector2(-20, -112), Vector2(22, -108), Vector2(28, 0), Vector2(-24, 0)]), col, ink, 2.8)
	draw_circle(Vector2(10, -128), 18.0, Color(0.86, 0.76, 0.66))
	draw_rect(Rect2(-6, -134, 34, 12), Color(0.14, 0.12, 0.16))
	draw_circle(Vector2(18, -128), 3.5, Color(1.0, 0.88, 0.32))
	_draw_dagger_world(Vector2(24, -68), Vector2(74, -92), Color(0.88, 0.90, 0.94))


func _draw_sentry(t: float) -> void:
	var ink: Color = Color(0.06, 0.07, 0.09)
	var body: PackedVector2Array = PackedVector2Array([
		Vector2(0, -186), Vector2(36, -112), Vector2(0, -24), Vector2(-36, -112)
	])
	_poly_fill_out(body, Color(0.26, 0.29, 0.34), ink, 3.0)
	draw_colored_polygon(PackedVector2Array([body[0], body[1], body[2]]), Color(0.42, 0.46, 0.52))
	draw_line(Vector2(-36, -112), Vector2(36, -112), Color(0.86, 0.68, 0.28), 4.0)
	var pulse: float = 0.85 + 0.15 * sin(t * 5.2)
	draw_circle(Vector2(0, -112), 18.0 * pulse, Color(1.0, 0.54, 0.14, 0.35))
	draw_circle(Vector2(0, -112), 10.0 * pulse, Color(1.0, 0.78, 0.24))
	draw_circle(Vector2(0, -112), 4.5, Color.WHITE)


func _draw_lagavulin(t: float) -> void:
	var ink: Color = Color(0.06, 0.02, 0.04)
	var shell: PackedVector2Array = PackedVector2Array([
		Vector2(-68, -4), Vector2(-74, -68), Vector2(-36, -132),
		Vector2(28, -138), Vector2(68, -84), Vector2(66, -4)
	])
	_poly_fill_out(shell, Color(0.32, 0.12, 0.18), ink, 3.6)
	for k: int in range(3):
		draw_arc(Vector2(-4, -56), 34.0 + float(k) * 16.0, PI * 1.1, PI * 1.9, 14, Color(0.56, 0.22, 0.28), 3.5, true)
	if form_name == "sleeping" or form_name == "sleep":
		draw_line(Vector2(18, -48), Vector2(46, -48), Color(0.14, 0.04, 0.08), 4.0)
		var zy: float = -152.0 - fmod(t * 18.0, 28.0)
		draw_polyline(PackedVector2Array([Vector2(12, zy - 8), Vector2(28, zy - 8), Vector2(12, zy + 8), Vector2(28, zy + 8)]), Color(0.66, 0.86, 1.0, 0.85), 3.0)
	else:
		# 苏醒巨钳与发光红眼
		draw_circle(Vector2(26, -68), 8.0, Color(1.0, 0.26, 0.24))
		draw_circle(Vector2(48, -66), 7.0, Color(1.0, 0.26, 0.24))
		var claw_w: float = sin(t * 5.0) * 10.0
		_poly_fill_out(PackedVector2Array([Vector2(48, -32), Vector2(98, -68 - claw_w), Vector2(114, -36 - claw_w), Vector2(78, -28)]), Color(0.58, 0.18, 0.22), ink, 2.8)
		_poly_fill_out(PackedVector2Array([Vector2(48, -22), Vector2(96, -8 + claw_w), Vector2(112, -26 + claw_w), Vector2(76, -24)]), Color(0.46, 0.14, 0.18), ink, 2.8)


func _draw_guardian(t: float) -> void:
	var ink: Color = Color(0.06, 0.07, 0.09)
	if form_name == "defensive" or form_name == "defense":
		# 防御形态：满身尖刺的重装铁球
		var c: Vector2 = Vector2(0, -78)
		for i: int in range(12):
			var a: float = t * 1.4 + TAU * (float(i) / 12.0)
			var d: Vector2 = Vector2(cos(a), sin(a))
			var p: Vector2 = Vector2(-d.y, d.x)
			_poly_fill_out(PackedVector2Array([c + d * 56.0 - p * 12.0, c + d * 94.0, c + d * 56.0 + p * 12.0]), Color(0.74, 0.78, 0.84), ink, 2.4)
		draw_circle(c, 64.0, Color(0.30, 0.34, 0.40))
		draw_arc(c, 64.0, 0.0, TAU, 28, ink, 3.5, true)
		draw_arc(c, 42.0, 0.0, TAU, 24, Color(0.86, 0.62, 0.24), 4.0, true)
		draw_circle(c, 18.0, Color(1.0, 0.56, 0.16))
		return
	# 进攻形态：巍峨青铜机械骑士
	_poly_fill_out(PackedVector2Array([Vector2(-54, -158), Vector2(54, -158), Vector2(36, -54), Vector2(-36, -54)]), Color(0.28, 0.32, 0.38), ink, 3.6)
	_poly_fill_out(PackedVector2Array([Vector2(-40, -54), Vector2(-10, -54), Vector2(-22, 0), Vector2(-50, 0)]), Color(0.22, 0.26, 0.32), ink, 3.0)
	_poly_fill_out(PackedVector2Array([Vector2(10, -54), Vector2(40, -54), Vector2(50, 0), Vector2(22, 0)]), Color(0.22, 0.26, 0.32), ink, 3.0)
	draw_circle(Vector2(0, -106), 24.0, Color(1.0, 0.52, 0.14))
	draw_circle(Vector2(0, -106), 12.0, Color(1.0, 0.90, 0.42))
	# 双臂巨刃
	_poly_fill_out(PackedVector2Array([Vector2(52, -148), Vector2(98, -112), Vector2(78, -22), Vector2(48, -68)]), Color(0.68, 0.52, 0.26), ink, 3.0)
	_poly_fill_out(PackedVector2Array([Vector2(-52, -148), Vector2(-94, -108), Vector2(-74, -28), Vector2(-46, -72)]), Color(0.56, 0.42, 0.22), ink, 3.0)
	# 悬浮尖角头盔
	var head: PackedVector2Array = PackedVector2Array([Vector2(0, -218), Vector2(34, -182), Vector2(24, -154), Vector2(-24, -154), Vector2(-34, -182)])
	_poly_fill_out(head, Color(0.76, 0.58, 0.28), ink, 3.0)
	draw_rect(Rect2(-18, -182, 36, 10), Color(1.0, 0.62, 0.16))


func _draw_hexaghost(t: float) -> void:
	var c: Vector2 = Vector2(0, -122)
	var hex: PackedVector2Array = PackedVector2Array()
	for i: int in range(6):
		var a: float = -PI * 0.5 + TAU * (float(i) / 6.0) + sin(t * 0.8) * 0.08
		hex.append(c + Vector2(cos(a), sin(a)) * 88.0)
	draw_polyline(PackedVector2Array([hex[0], hex[1], hex[2], hex[3], hex[4], hex[5], hex[0]]), Color(0.24, 0.88, 0.92, 0.45), 3.0, true)
	# 核心幽灵鬼火体
	draw_circle(c, 58.0, Color(0.12, 0.56, 0.62, 0.35))
	draw_circle(c, 42.0, Color(0.16, 0.78, 0.80, 0.85))
	draw_circle(c, 26.0, Color(0.72, 1.0, 0.96, 0.92))
	# 幽暗鬼脸眼眶
	draw_colored_polygon(PackedVector2Array([c + Vector2(-20, -10), c + Vector2(-4, -2), c + Vector2(-14, 10)]), Color(0.04, 0.14, 0.18))
	draw_colored_polygon(PackedVector2Array([c + Vector2(20, -10), c + Vector2(4, -2), c + Vector2(14, 10)]), Color(0.04, 0.14, 0.18))
	draw_circle(c + Vector2(0, 14), 8.0, Color(0.04, 0.14, 0.18))
	# 6 团动态环绕鬼火（根据 flame_count 点亮！）
	for i: int in range(6):
		var a: float = -PI * 0.5 + TAU * (float(i) / 6.0) + t * 0.55
		var fp: Vector2 = c + Vector2(cos(a), sin(a)) * 88.0
		var lit: bool = i < flame_count
		var flick: float = 0.85 + 0.15 * sin(t * 10.0 + float(i) * 1.4)
		if lit:
			draw_circle(fp, 24.0 * flick, Color(0.20, 0.96, 0.88, 0.32))
			var fl: PackedVector2Array = PackedVector2Array([
				fp + Vector2(-12, 8), fp + Vector2(-14, -6), fp + Vector2(sin(t * 9.0 + float(i)) * 4.0, -28 * flick),
				fp + Vector2(14, -6), fp + Vector2(12, 8)
			])
			draw_colored_polygon(fl, Color(0.26, 0.98, 0.90))
			draw_circle(fp, 7.0, Color(0.92, 1.0, 0.98))
		else:
			draw_circle(fp, 11.0, Color(0.12, 0.24, 0.28, 0.72))
			draw_arc(fp, 11.0, 0.0, TAU, 14, Color(0.32, 0.62, 0.68, 0.6), 2.0, true)


# ==============================================================================
# Act 2 怪物 / 精英 / Boss
# ==============================================================================
func _draw_snecko(t: float) -> void:
	var ink: Color = Color(0.05, 0.08, 0.04)
	var body: PackedVector2Array = PackedVector2Array()
	for i: int in range(10):
		var u: float = float(i) / 9.0
		body.append(Vector2(sin(u * PI * 2.2 + t * 2.0) * 28.0, -u * 150.0))
	draw_polyline(body, ink, 34.0, true)
	draw_polyline(body, Color(0.34, 0.64, 0.30), 28.0, true)
	# 宽大眼镜蛇兜帽
	_draw_ellipse(Vector2(10, -142), 42.0, 32.0, Color(0.28, 0.56, 0.28))
	draw_circle(Vector2(18, -148), 22.0, Color(0.42, 0.74, 0.34))
	# 催眠螺旋大眼
	draw_circle(Vector2(26, -150), 11.0, Color(1.0, 0.90, 0.24))
	draw_arc(Vector2(26, -150), 7.0, t * 5.0, t * 5.0 + PI * 1.4, 12, Color(0.86, 0.16, 0.26), 2.5, true)
	draw_line(Vector2(38, -140), Vector2(58, -134 + sin(t * 14.0) * 4.0), Color(0.96, 0.24, 0.30), 2.5)


func _draw_byrd(t: float) -> void:
	var ink: Color = Color(0.05, 0.07, 0.10)
	var grounded: bool = form_name == "grounded"
	var y_off: float = -30.0 if grounded else -112.0
	var flap: float = 0.0 if grounded else sin(t * 11.0) * 32.0
	_poly_fill_out(PackedVector2Array([Vector2(-8, y_off), Vector2(-64, y_off - 28 + flap), Vector2(-42, y_off + 12)]), Color(0.24, 0.42, 0.52), ink, 2.5)
	_poly_fill_out(PackedVector2Array([Vector2(4, y_off), Vector2(-28, y_off - 42 - flap), Vector2(-6, y_off - 8)]), Color(0.32, 0.54, 0.66), ink, 2.5)
	_draw_ellipse(Vector2(0, y_off), 28.0, 22.0, Color(0.28, 0.46, 0.56))
	_poly_fill_out(PackedVector2Array([Vector2(20, y_off - 10), Vector2(54, y_off - 2), Vector2(20, y_off + 8)]), Color(0.96, 0.78, 0.28), ink, 2.2)
	draw_circle(Vector2(14, y_off - 8), 5.0, Color(1.0, 0.32, 0.26))


func _draw_shelled_parasite(t: float) -> void:
	var ink: Color = Color(0.07, 0.04, 0.06)
	draw_circle(Vector2(-8, -68), 54.0, Color(0.68, 0.44, 0.26))
	draw_arc(Vector2(-8, -68), 54.0, 0.0, TAU, 24, ink, 3.2, true)
	draw_arc(Vector2(-8, -68), 34.0, 0.5, PI * 1.8, 18, Color(0.46, 0.28, 0.16), 5.0, true)
	for i: int in range(3):
		var ty: float = -54.0 + float(i) * 18.0
		draw_line(Vector2(36, ty), Vector2(74, ty + sin(t * 4.0 + float(i)) * 12.0), Color(0.62, 0.26, 0.68), 9.0)


func _draw_centurion(_t: float) -> void:
	var ink: Color = Color(0.06, 0.06, 0.08)
	_poly_fill_out(PackedVector2Array([Vector2(-32, -138), Vector2(32, -138), Vector2(30, 0), Vector2(-30, 0)]), Color(0.56, 0.58, 0.64), ink, 3.0)
	draw_circle(Vector2(2, -158), 22.0, Color(0.68, 0.70, 0.76))
	_poly_fill_out(PackedVector2Array([Vector2(-24, -176), Vector2(2, -206), Vector2(28, -176)]), Color(0.78, 0.16, 0.16), ink, 2.4)
	_poly_fill_out(PackedVector2Array([Vector2(18, -124), Vector2(62, -108), Vector2(56, -12), Vector2(18, 0)]), Color(0.78, 0.60, 0.28), ink, 3.0)


func _draw_mystic(t: float) -> void:
	var ink: Color = Color(0.05, 0.07, 0.10)
	_poly_fill_out(PackedVector2Array([Vector2(-24, -128), Vector2(24, -128), Vector2(36, 0), Vector2(-36, 0)]), Color(0.20, 0.50, 0.52), ink, 2.8)
	draw_circle(Vector2(0, -148), 20.0, Color(0.88, 0.84, 0.74))
	draw_arc(Vector2(0, -148), 32.0, 0.0, TAU, 24, Color(0.98, 0.84, 0.36, 0.65), 3.0, true)
	draw_circle(Vector2(38, -108 + sin(t * 3.0) * 8.0), 12.0, Color(0.42, 0.96, 0.66))


func _draw_chosen(t: float) -> void:
	var ink: Color = Color(0.07, 0.05, 0.10)
	var flap: float = sin(t * 3.0) * 12.0
	_poly_fill_out(PackedVector2Array([Vector2(-18, -138), Vector2(-88, -178 + flap), Vector2(-66, -102), Vector2(-14, -98)]), Color(0.88, 0.84, 0.92), ink, 2.6)
	_poly_fill_out(PackedVector2Array([Vector2(18, -138), Vector2(88, -178 + flap), Vector2(66, -102), Vector2(14, -98)]), Color(0.88, 0.84, 0.92), ink, 2.6)
	_poly_fill_out(PackedVector2Array([Vector2(-22, -144), Vector2(22, -144), Vector2(28, -18), Vector2(-28, -18)]), Color(0.46, 0.24, 0.62), ink, 3.0)
	draw_circle(Vector2(0, -166), 20.0, Color(0.96, 0.92, 0.84))
	draw_arc(Vector2(0, -166), 34.0, 0.0, TAU, 24, Color(0.82, 0.36, 0.98), 3.0, true)


func _draw_snake_plant(t: float) -> void:
	var ink: Color = Color(0.05, 0.08, 0.05)
	for i: int in range(3):
		var ox: float = (float(i) - 1.0) * 34.0
		var hy: float = -112.0 - (24.0 if i == 1 else 0.0) + sin(t * 3.2 + float(i) * 1.4) * 10.0
		draw_line(Vector2(0, 0), Vector2(ox, hy), Color(0.24, 0.52, 0.26), 12.0)
		draw_circle(Vector2(ox + 8, hy), 24.0, Color(0.58, 0.22, 0.46))
		draw_arc(Vector2(ox + 8, hy), 24.0, 0.0, TAU, 18, ink, 2.5, true)
		draw_colored_polygon(PackedVector2Array([Vector2(ox + 8, hy - 14), Vector2(ox + 34, hy - 18), Vector2(ox + 34, hy + 16), Vector2(ox + 8, hy + 14)]), Color(0.96, 0.92, 0.82))


func _draw_spheric_guardian(t: float) -> void:
	var c: Vector2 = Vector2(0, -104)
	draw_circle(c, 50.0, Color(0.68, 0.54, 0.28))
	draw_arc(c, 50.0, 0.0, TAU, 28, Color(0.08, 0.06, 0.04), 3.5, true)
	draw_arc(c, 62.0, t, t + PI * 1.3, 24, Color(0.36, 0.88, 1.0, 0.8), 4.0, true)
	draw_circle(c + Vector2(14, 0), 14.0, Color(0.28, 0.92, 1.0))


func _draw_book_of_stabbing(t: float) -> void:
	var ink: Color = Color(0.08, 0.02, 0.04)
	var c: Vector2 = Vector2(0, -112)
	var flap: float = sin(t * 6.5) * 14.0
	# 翻飞书页与暗红皮质封面
	_poly_fill_out(PackedVector2Array([c + Vector2(0, -48), c + Vector2(-58, -62 + flap), c + Vector2(-58, 42 + flap), c + Vector2(0, 48)]), Color(0.54, 0.12, 0.16), ink, 3.0)
	_poly_fill_out(PackedVector2Array([c + Vector2(0, -48), c + Vector2(58, -62 - flap), c + Vector2(58, 42 - flap), c + Vector2(0, 48)]), Color(0.68, 0.16, 0.20), ink, 3.0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-4, -40), c + Vector2(-46, -50 + flap), c + Vector2(-46, 34 + flap), c + Vector2(-4, 40)]), Color(0.94, 0.88, 0.74))
	draw_colored_polygon(PackedVector2Array([c + Vector2(4, -40), c + Vector2(46, -50 - flap), c + Vector2(46, 34 - flap), c + Vector2(4, 40)]), Color(0.94, 0.88, 0.74))
	# 悬浮血刃匕首
	var thrust: float = sin(t * 8.0) * 12.0
	_draw_dagger_world(c + Vector2(32 + thrust, 8), c + Vector2(98 + thrust, 18), Color(0.96, 0.30, 0.34))


func _draw_gremlin_leader(_t: float) -> void:
	var ink: Color = Color(0.08, 0.03, 0.05)
	_poly_fill_out(PackedVector2Array([Vector2(-30, -148), Vector2(30, -148), Vector2(44, 0), Vector2(-44, 0)]), Color(0.62, 0.16, 0.22), ink, 3.2)
	draw_circle(Vector2(2, -168), 22.0, Color(0.78, 0.26, 0.24))
	_poly_fill_out(PackedVector2Array([Vector2(-28, -182), Vector2(0, -228), Vector2(28, -182)]), Color(0.96, 0.78, 0.26), ink, 2.5)
	draw_line(Vector2(36, 0), Vector2(56, -206), Color(0.46, 0.28, 0.14), 6.0)
	_poly_fill_out(PackedVector2Array([Vector2(54, -202), Vector2(88, -184), Vector2(72, -152), Vector2(48, -168)]), Color(0.88, 0.90, 0.94), ink, 2.4)


func _draw_bronze_orb(t: float) -> void:
	var c: Vector2 = Vector2(0, -108)
	draw_circle(c, 28.0, Color(0.74, 0.56, 0.28))
	draw_arc(c, 28.0, 0.0, TAU, 20, Color(0.08, 0.06, 0.04), 2.8, true)
	draw_circle(c + Vector2(8, 0), 10.0 + sin(t * 6.0) * 1.5, Color(0.32, 0.94, 1.0))


func _draw_bronze_automaton(t: float) -> void:
	var ink: Color = Color(0.08, 0.06, 0.04)
	# 巨型青铜机械 Boss
	_poly_fill_out(PackedVector2Array([Vector2(-74, -188), Vector2(74, -188), Vector2(52, -62), Vector2(-52, -62)]), Color(0.68, 0.50, 0.24), ink, 4.0)
	draw_rect(Rect2(-52, -62, 34, 62), Color(0.50, 0.36, 0.18))
	draw_rect(Rect2(18, -62, 34, 62), Color(0.50, 0.36, 0.18))
	# 超能射线炉芯
	var p: float = 0.85 + 0.15 * sin(t * 5.0)
	draw_circle(Vector2(0, -124), 32.0, Color(0.16, 0.12, 0.08))
	draw_circle(Vector2(0, -124), 22.0 * p, Color(0.32, 0.94, 1.0))
	draw_circle(Vector2(0, -124), 10.0, Color.WHITE)
	draw_rect(Rect2(-32, -230, 64, 44), Color(0.76, 0.58, 0.28))
	draw_rect(Rect2(-24, -214, 48, 12), Color(1.0, 0.44, 0.16))


func _draw_torch_head(t: float) -> void:
	var c: Vector2 = Vector2(0, -108)
	var fl: float = sin(t * 9.0) * 6.0
	draw_colored_polygon(PackedVector2Array([c + Vector2(-24, 0), c + Vector2(fl, -58), c + Vector2(24, 0)]), Color(0.28, 0.96, 0.48))
	draw_circle(c + Vector2(0, 6), 20.0, Color(0.92, 0.88, 0.80))
	draw_circle(c + Vector2(6, 4), 5.0, Color(0.18, 0.88, 0.42))


func _draw_collector(t: float) -> void:
	var ink: Color = Color(0.05, 0.03, 0.08)
	# 背后绿焰王座光环
	draw_arc(Vector2(0, -148), 96.0, 0.0, TAU, 36, Color(0.28, 0.92, 0.48, 0.45), 6.0, true)
	_poly_fill_out(PackedVector2Array([Vector2(-46, -168), Vector2(46, -168), Vector2(68, -16), Vector2(28, -32), Vector2(0, -8), Vector2(-30, -32), Vector2(-68, -16)]), Color(0.24, 0.12, 0.34), ink, 3.6)
	draw_circle(Vector2(0, -188), 30.0, Color(0.08, 0.05, 0.12))
	draw_circle(Vector2(-10, -188), 6.0, Color(0.36, 1.0, 0.54))
	draw_circle(Vector2(12, -188), 6.0, Color(0.36, 1.0, 0.54))
	# 绿色火焰皇冠
	for k: int in range(-2, 3):
		var fx: float = float(k) * 14.0
		var fh: float = 34.0 + (16.0 if k == 0 else 0.0) + sin(t * 8.0 + float(k)) * 6.0
		draw_colored_polygon(PackedVector2Array([Vector2(fx - 8, -210), Vector2(fx, -210 - fh), Vector2(fx + 8, -210)]), Color(0.32, 0.98, 0.52))


func _draw_champ(t: float) -> void:
	var ink: Color = Color(0.08, 0.05, 0.04)
	var enraged: bool = form_name == "phase2" or form_name == "enraged"
	if enraged:
		draw_circle(Vector2(0, -112), 104.0, Color(1.0, 0.28, 0.12, 0.24 + 0.08 * sin(t * 7.0)))
	_poly_fill_out(PackedVector2Array([Vector2(-56, -168), Vector2(56, -168), Vector2(46, 0), Vector2(-46, 0)]), Color(0.58, 0.60, 0.68), ink, 3.8)
	draw_rect(Rect2(-50, -76, 100, 18), Color(0.92, 0.72, 0.24))
	# 巨型黄金肩甲与冠冕头盔
	draw_circle(Vector2(-54, -158), 26.0, Color(0.92, 0.74, 0.26))
	draw_circle(Vector2(54, -158), 26.0, Color(0.92, 0.74, 0.26))
	draw_circle(Vector2(0, -192), 28.0, Color(0.74, 0.76, 0.82))
	_poly_fill_out(PackedVector2Array([Vector2(-26, -210), Vector2(-14, -242), Vector2(0, -218), Vector2(14, -246), Vector2(26, -210)]), Color(0.98, 0.80, 0.24), ink, 2.5)
	draw_rect(Rect2(-18, -196, 36, 9), Color(1.0, 0.24, 0.16) if enraged else Color(0.14, 0.14, 0.18))
	# 宽大处决大剑
	_poly_fill_out(PackedVector2Array([Vector2(54, -102), Vector2(124, -218), Vector2(138, -206), Vector2(72, -90)]), Color(0.88, 0.92, 0.96), ink, 3.0)


# ==============================================================================
# Act 3 怪物 / 精英 / Boss
# ==============================================================================
func _draw_darkling(t: float) -> void:
	var ink: Color = Color(0.03, 0.02, 0.06)
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(14):
		var a: float = PI + PI * (float(i) / 13.0)
		var r: float = 48.0 if i % 2 == 0 else 62.0 + sin(t * 5.0 + float(i)) * 4.0
		pts.append(Vector2(cos(a) * r, -4.0 + sin(a) * r * 0.9))
	_poly_fill_out(pts, Color(0.14, 0.10, 0.26), ink, 3.0)
	draw_circle(Vector2(18, -32), 9.0, Color(0.98, 0.28, 0.42))
	draw_circle(Vector2(20, -32), 4.0, Color.WHITE)


func _draw_spire_growth(t: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(12):
		var u: float = float(i) / 11.0
		pts.append(Vector2(sin(u * PI * 2.5 + t * 2.4) * 38.0, -u * 176.0))
	draw_polyline(pts, Color(0.06, 0.02, 0.10), 38.0, true)
	draw_polyline(pts, Color(0.36, 0.18, 0.48), 30.0, true)
	draw_circle(pts[pts.size() - 1], 18.0, Color(0.92, 0.84, 0.72))
	draw_circle(pts[pts.size() - 1] + Vector2(6, 0), 7.0, Color(0.32, 0.96, 0.92))


func _draw_transient(t: float) -> void:
	var c: Vector2 = Vector2(0, -124)
	var face: PackedVector2Array = PackedVector2Array([
		c + Vector2(0, -82), c + Vector2(62, -28), c + Vector2(48, 62),
		c + Vector2(0, 88), c + Vector2(-48, 62), c + Vector2(-62, -28)
	])
	_poly_fill_out(face, Color(0.28, 0.28, 0.36, 0.88), Color(0.68, 0.78, 0.92, 0.6), 3.0)
	draw_circle(c + Vector2(-20, -14), 12.0, Color(0.06, 0.06, 0.10))
	draw_circle(c + Vector2(20, -14), 12.0, Color(0.06, 0.06, 0.10))
	draw_circle(c + Vector2(-20, -14), 4.5, Color(0.76, 0.96, 1.0))
	draw_circle(c + Vector2(20, -14), 4.5, Color(0.76, 0.96, 1.0))
	for i: int in range(5):
		var dy: float = fmod(t * 24.0 + float(i) * 16.0, 62.0)
		draw_circle(c + Vector2((float(i) - 2.0) * 20.0, 74.0 + dy), 4.5, Color(0.58, 0.66, 0.82, 1.0 - dy / 62.0))


func _draw_writhing_mass(t: float) -> void:
	var c: Vector2 = Vector2(0, -82)
	for i: int in range(9):
		var a: float = TAU * (float(i) / 9.0) + sin(t * 2.5 + float(i)) * 0.25
		var end_p: Vector2 = c + Vector2(cos(a), sin(a)) * (68.0 + sin(t * 4.0 + float(i)) * 12.0)
		draw_line(c, end_p, Color(0.46, 0.20, 0.44), 14.0)
	draw_circle(c, 46.0, Color(0.36, 0.14, 0.34))
	for off: Vector2 in [Vector2(-16, -12), Vector2(18, -6), Vector2(2, 16)]:
		draw_circle(c + off, 7.5, Color(1.0, 0.88, 0.26))
		draw_circle(c + off + Vector2(2, 0), 3.0, Color(0.08, 0.02, 0.08))


func _draw_maw(t: float) -> void:
	var c: Vector2 = Vector2(0, -110)
	var gap: float = 16.0 + absf(sin(t * 3.0)) * 14.0
	draw_arc(c + Vector2(0, -gap * 0.5), 56.0, PI, TAU, 20, Color(0.46, 0.34, 0.36), 22.0, true)
	draw_arc(c + Vector2(0, gap * 0.5), 56.0, 0.0, PI, 20, Color(0.42, 0.30, 0.32), 20.0, true)
	for k: int in range(-2, 3):
		var tx: float = float(k) * 18.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(tx - 6, -gap), c + Vector2(tx + 6, -gap), c + Vector2(tx, 2)]), Color(0.96, 0.92, 0.84))


func _draw_giant_head(t: float) -> void:
	var c: Vector2 = Vector2(0, -126)
	var stone: PackedVector2Array = PackedVector2Array([
		c + Vector2(-58, -92), c + Vector2(58, -92), c + Vector2(72, 18),
		c + Vector2(44, 96), c + Vector2(-44, 96), c + Vector2(-72, 18)
	])
	_poly_fill_out(stone, Color(0.38, 0.40, 0.44), Color(0.08, 0.09, 0.12), 4.0)
	# 发光青色远古裂纹与深邃眼窝
	var glow: Color = Color(0.32, 0.92, 0.96, 0.65 + 0.3 * sin(t * 2.4))
	draw_rect(Rect2(c.x - 38, c.y - 28, 28, 16), Color(0.08, 0.09, 0.12))
	draw_rect(Rect2(c.x + 10, c.y - 28, 28, 16), Color(0.08, 0.09, 0.12))
	draw_circle(c + Vector2(-24, -20), 6.0, glow)
	draw_circle(c + Vector2(24, -20), 6.0, glow)
	draw_line(c + Vector2(0, -18), c + Vector2(0, 32), Color(0.24, 0.26, 0.30), 8.0)
	draw_line(c + Vector2(-28, 56), c + Vector2(28, 56), Color(0.14, 0.15, 0.18), 6.0)


func _draw_nemesis(t: float) -> void:
	var ink: Color = Color(0.04, 0.04, 0.08)
	var sway: float = sin(t * 3.0) * 14.0
	_poly_fill_out(PackedVector2Array([Vector2(-32, -162), Vector2(32, -162), Vector2(56 + sway, -12), Vector2(18, -32), Vector2(-6, -4), Vector2(-48 + sway, -18)]), Color(0.12, 0.14, 0.20), ink, 3.0)
	draw_circle(Vector2(6, -182), 22.0, Color(0.92, 0.90, 0.86))
	draw_circle(Vector2(16, -182), 5.5, Color(0.98, 0.24, 0.32))
	# 巨大死神镰刀
	draw_line(Vector2(34, -18), Vector2(72, -214), Color(0.28, 0.22, 0.20), 6.5)
	draw_arc(Vector2(42, -172), 62.0, -PI * 0.78, -0.05, 18, Color(0.84, 0.92, 0.98), 11.0, true)


func _draw_reptomancer(t: float) -> void:
	var ink: Color = Color(0.05, 0.08, 0.06)
	_poly_fill_out(PackedVector2Array([Vector2(-26, -148), Vector2(26, -148), Vector2(44, 0), Vector2(-40, 0)]), Color(0.16, 0.42, 0.34), ink, 3.0)
	draw_circle(Vector2(2, -168), 22.0, Color(0.22, 0.56, 0.42))
	draw_circle(Vector2(10, -168), 5.0, Color(1.0, 0.84, 0.24))
	# 环绕仪式金刃
	for k: int in [-1, 1]:
		var dp: Vector2 = Vector2(float(k) * 58.0, -126.0 + sin(t * 3.5 + float(k)) * 10.0)
		_draw_dagger_world(dp + Vector2(0, 18), dp + Vector2(0, -28), Color(0.96, 0.82, 0.32))


func _draw_floating_dagger(t: float) -> void:
	var tilt: float = sin(t * 4.5) * 0.14
	_draw_dagger_world(Vector2(-30, -96).rotated(tilt), Vector2(44, -96).rotated(tilt), Color(0.98, 0.42, 0.32))


func _draw_ancient_construct(id: String, t: float) -> void:
	var c: Vector2 = Vector2(0, -98)
	var col: Color = Color(0.76, 0.56, 0.26)
	var core: Color = Color(1.0, 0.42, 0.14) if ("exploder" in id or "walker" in id) else (Color(0.82, 0.38, 1.0) if "repulsor" in id else Color(0.42, 0.96, 0.62))
	var sides: int = 8 if "spiker" in id else (4 if "repulsor" in id else 6)
	var poly: PackedVector2Array = PackedVector2Array()
	for i: int in range(sides):
		var a: float = t * 0.6 + TAU * (float(i) / float(sides))
		poly.append(c + Vector2(cos(a), sin(a)) * 46.0)
	_poly_fill_out(poly, col, Color(0.08, 0.06, 0.04), 3.0)
	if "spiker" in id:
		for p: Vector2 in poly:
			draw_line(c, c + (p - c) * 1.45, Color(0.86, 0.92, 0.96), 4.0)
	draw_circle(c, 18.0, core)
	draw_circle(c, 8.0, Color.WHITE)


func _draw_awakened_one(t: float) -> void:
	var ink: Color = Color(0.04, 0.05, 0.10)
	var awake: bool = form_name == "awakened" or form_name == "phase2"
	var wing_spread: float = 152.0 if awake else 78.0
	var flap: float = sin(t * (5.2 if awake else 2.2)) * (22.0 if awake else 6.0)
	var wing_c: Color = Color(0.16, 0.54, 0.72) if awake else Color(0.16, 0.20, 0.32)
	if awake:
		draw_circle(Vector2(0, -132), 118.0, Color(0.22, 0.88, 0.98, 0.22))
	# 巨大乌鸦邪神双翼
	_poly_fill_out(PackedVector2Array([Vector2(-24, -142), Vector2(-wing_spread, -206 + flap), Vector2(-wing_spread * 0.8, -108 + flap * 0.5), Vector2(-24, -84)]), wing_c, ink, 3.2)
	_poly_fill_out(PackedVector2Array([Vector2(24, -142), Vector2(wing_spread, -206 + flap), Vector2(wing_spread * 0.8, -108 + flap * 0.5), Vector2(24, -84)]), wing_c, ink, 3.2)
	# 躯干与胸前古刃
	_poly_fill_out(PackedVector2Array([Vector2(-44, -162), Vector2(44, -162), Vector2(54, 0), Vector2(-54, 0)]), Color(0.14, 0.18, 0.28), ink, 3.6)
	if not awake:
		_draw_dagger_world(Vector2(-32, -114), Vector2(36, -86), Color(0.68, 0.84, 0.94))
	else:
		draw_circle(Vector2(0, -106), 24.0, Color(0.32, 0.98, 1.0))
	# 鸦神头颅与发光青眼
	_poly_fill_out(PackedVector2Array([Vector2(-24, -206), Vector2(22, -206), Vector2(58, -182), Vector2(18, -162), Vector2(-24, -168)]), Color(0.90, 0.88, 0.84), ink, 3.0)
	draw_circle(Vector2(14, -188), 8.0, Color(0.28, 0.98, 1.0) if awake else Color(0.46, 0.72, 0.88))


func _draw_time_eater(t: float) -> void:
	var ink: Color = Color(0.06, 0.05, 0.12)
	# 背后巨大旋转怀表蜗牛壳
	var sc: Vector2 = Vector2(-26, -124)
	draw_circle(sc, 78.0, Color(0.76, 0.62, 0.28))
	draw_circle(sc, 64.0, Color(0.92, 0.88, 0.78))
	draw_arc(sc, 78.0, 0.0, TAU, 32, ink, 3.6, true)
	draw_line(sc, sc + Vector2(cos(t * 1.4), sin(t * 1.4)) * 46.0, Color(0.14, 0.12, 0.20), 5.0)
	draw_line(sc, sc + Vector2(cos(-t * 0.35), sin(-t * 0.35)) * 32.0, Color(0.72, 0.18, 0.28), 6.0)
	# 紫蓝斗篷蜗牛法师
	_poly_fill_out(PackedVector2Array([Vector2(-24, -158), Vector2(34, -158), Vector2(52, 0), Vector2(-42, 0)]), Color(0.34, 0.30, 0.56), ink, 3.2)
	draw_circle(Vector2(18, -176), 28.0, Color(0.56, 0.62, 0.78))
	draw_circle(Vector2(28, -178), 7.0, Color(1.0, 0.36, 0.48))
	draw_line(Vector2(48, 0), Vector2(74, -192), Color(0.52, 0.38, 0.22), 7.0)
	draw_circle(Vector2(74, -198), 16.0, Color(0.46, 0.92, 1.0))


func _draw_donu(t: float) -> void:
	var c: Vector2 = Vector2(0, -124)
	draw_circle(c, 74.0, Color(0.84, 0.66, 0.38))
	draw_arc(c, 74.0, 0.0, TAU, 32, Color(0.10, 0.07, 0.04), 4.0, true)
	draw_arc(c, 52.0, t, t + PI * 1.2, 24, Color(1.0, 0.86, 0.42), 6.0, true)
	draw_circle(c, 26.0, Color(0.08, 0.06, 0.12))
	draw_arc(c, 26.0, 0.0, TAU, 20, Color(0.10, 0.07, 0.04), 3.0, true)
	draw_circle(c + Vector2(-36, -12), 7.0, Color(1.0, 0.94, 0.52))
	draw_circle(c + Vector2(36, -12), 7.0, Color(1.0, 0.94, 0.52))


func _draw_deca(t: float) -> void:
	var c: Vector2 = Vector2(0, -124)
	var pts: PackedVector2Array = PackedVector2Array([
		c + Vector2(0, -86), c + Vector2(78, 0), c + Vector2(0, 86), c + Vector2(-78, 0)
	])
	_poly_fill_out(pts, Color(0.32, 0.54, 0.62), Color(0.06, 0.09, 0.12), 4.0)
	draw_colored_polygon(PackedVector2Array([pts[0], pts[1], pts[2]]), Color(0.46, 0.72, 0.80))
	draw_arc(c, 32.0, -t, -t + PI * 1.4, 20, Color(0.96, 0.82, 0.36), 4.5, true)
	draw_circle(c + Vector2(-18, -4), 6.5, Color(0.98, 0.94, 0.62))
	draw_circle(c + Vector2(18, -4), 6.5, Color(0.98, 0.94, 0.62))


# ==============================================================================
# Act 4 矛、盾、腐化之心 (The Ending)
# ==============================================================================
func _draw_spire_spear(t: float) -> void:
	var c: Vector2 = Vector2(0, -124)
	var rot: float = -0.35 + sin(t * 2.4) * 0.08
	var pts: PackedVector2Array = PackedVector2Array([
		c + Vector2(0, -118).rotated(rot), c + Vector2(28, -44).rotated(rot),
		c + Vector2(14, 92).rotated(rot), c + Vector2(0, 118).rotated(rot),
		c + Vector2(-14, 92).rotated(rot), c + Vector2(-28, -44).rotated(rot)
	])
	_poly_fill_out(pts, Color(0.34, 0.12, 0.18), Color(0.98, 0.28, 0.36), 3.0)
	draw_line(c + Vector2(0, -98).rotated(rot), c + Vector2(0, 88).rotated(rot), Color(1.0, 0.42, 0.46), 5.0)
	draw_circle(c, 12.0, Color(1.0, 0.82, 0.38))


func _draw_spire_shield(t: float) -> void:
	var c: Vector2 = Vector2(0, -118)
	var pts: PackedVector2Array = PackedVector2Array([
		c + Vector2(0, -96), c + Vector2(72, -62), c + Vector2(62, 34),
		c + Vector2(0, 98), c + Vector2(-62, 34), c + Vector2(-72, -62)
	])
	_poly_fill_out(pts, Color(0.28, 0.10, 0.16), Color(0.86, 0.28, 0.36), 4.0)
	var p: float = 0.85 + 0.15 * sin(t * 4.0)
	draw_circle(c, 26.0 * p, Color(0.96, 0.22, 0.36))
	draw_circle(c, 10.0, Color(1.0, 0.92, 0.72))


func _draw_corrupt_heart(t: float) -> void:
	# 标志性双搏动心跳（lub-dub）
	var cyc: float = fmod(t * 1.05, 1.0)
	var beat: float = exp(-pow((cyc - 0.14) / 0.055, 2.0)) + 0.68 * exp(-pow((cyc - 0.31) / 0.048, 2.0))
	var hs: float = 1.0 + beat * 0.085
	var c: Vector2 = Vector2(0, -148)
	var ink: Color = Color(0.08, 0.01, 0.03)

	# 外围绯红腐化光晕
	draw_circle(c, 152.0 * hs, Color(0.86, 0.10, 0.24, 0.20 + beat * 0.14))
	draw_circle(c, 112.0 * hs, Color(0.98, 0.18, 0.34, 0.24 + beat * 0.16))

	# 顶部主动脉血管柱
	for ox: float in [-46.0, -12.0, 28.0, 62.0]:
		var top_v: PackedVector2Array = PackedVector2Array([
			c + Vector2(ox - 16.0, -82.0) * hs, c + Vector2(ox + 16.0, -82.0) * hs,
			c + Vector2(ox + 22.0, -148.0), c + Vector2(ox - 20.0, -148.0)
		])
		_poly_fill_out(top_v, Color(0.46, 0.06, 0.14), ink, 3.0)

	# 巨型多腔室腐化心脏主体
	var heart_pts: PackedVector2Array = PackedVector2Array([
		c + Vector2(0, -96) * hs, c + Vector2(68, -118) * hs, c + Vector2(118, -42) * hs,
		c + Vector2(98, 48) * hs, c + Vector2(14, 132) * hs, c + Vector2(-22, 122) * hs,
		c + Vector2(-104, 38) * hs, c + Vector2(-114, -52) * hs, c + Vector2(-58, -114) * hs
	])
	_poly_fill_out(heart_pts, Color(0.56, 0.07, 0.16), ink, 4.5)
	# 左心室深紫阴影 + 右心室亮红高光
	draw_colored_polygon(PackedVector2Array([heart_pts[0], heart_pts[1], heart_pts[2], heart_pts[3], c + Vector2(12, 42) * hs]), Color(0.76, 0.12, 0.24))
	draw_colored_polygon(PackedVector2Array([heart_pts[0], heart_pts[7], heart_pts[6], c + Vector2(-12, 42) * hs]), Color(0.38, 0.04, 0.14))

	# 搏动发光血管裂纹
	var vcol: Color = Color(1.0, 0.34, 0.52, 0.55 + beat * 0.42)
	draw_polyline(PackedVector2Array([c + Vector2(-42, -78) * hs, c + Vector2(-12, -16) * hs, c + Vector2(-48, 42) * hs, c + Vector2(-8, 102) * hs]), vcol, 5.0, true)
	draw_polyline(PackedVector2Array([c + Vector2(46, -82) * hs, c + Vector2(18, -8) * hs, c + Vector2(58, 36) * hs, c + Vector2(10, 108) * hs]), vcol, 5.0, true)
	draw_polyline(PackedVector2Array([c + Vector2(-12, -16) * hs, c + Vector2(18, -8) * hs]), Color(1.0, 0.82, 0.88, 0.5 + beat * 0.5), 4.0, true)

	# 腐化三眼核心
	for ep: Vector2 in [Vector2(-30, -24), Vector2(30, -18), Vector2(0, 26)]:
		draw_circle(c + ep * hs, 12.0 * hs, ink)
		draw_circle(c + ep * hs, (6.0 + beat * 3.0) * hs, Color(1.0, 0.72, 0.32))


# ==============================================================================
# 确定性兜底暗黑生物剪影（确保任意未知 sprite_id 绝不空白且极具风格）
# ==============================================================================
func _draw_fallback_creature(id: String, t: float) -> void:
	var h: int = id.hash() & 0x7FFFFFFF
	var ink: Color = Color(0.05, 0.04, 0.07)
	var hue: float = fmod(float(h % 360) / 360.0, 1.0)
	var body_c: Color = Color.from_hsv(hue, 0.48, 0.48)
	var accent_c: Color = Color.from_hsv(fmod(hue + 0.14, 1.0), 0.72, 0.92)
	var has_wings: bool = (h % 2 == 0)
	var has_horns: bool = (((h >> 2) % 2) == 0)
	var eyes: int = 1 + ((h >> 4) % 3)

	if has_wings:
		var fl: float = sin(t * 3.8) * 12.0
		_poly_fill_out(PackedVector2Array([Vector2(-24, -104), Vector2(-86, -142 + fl), Vector2(-64, -74), Vector2(-20, -68)]), body_c.darkened(0.22), ink, 2.8)
		_poly_fill_out(PackedVector2Array([Vector2(24, -104), Vector2(86, -142 + fl), Vector2(64, -74), Vector2(20, -68)]), body_c.darkened(0.22), ink, 2.8)

	var body: PackedVector2Array = PackedVector2Array([
		Vector2(-38, -4), Vector2(-46, -78), Vector2(-26, -138),
		Vector2(26, -138), Vector2(46, -78), Vector2(38, -4)
	])
	_poly_fill_out(body, body_c, ink, 3.2)
	if has_horns:
		_poly_fill_out(PackedVector2Array([Vector2(-20, -134), Vector2(-48, -176), Vector2(-6, -138)]), accent_c.darkened(0.15), ink, 2.4)
		_poly_fill_out(PackedVector2Array([Vector2(20, -134), Vector2(48, -176), Vector2(6, -138)]), accent_c.darkened(0.15), ink, 2.4)

	for e: int in range(eyes):
		var ex: float = 8.0 + (float(e) - float(eyes - 1) * 0.5) * 18.0
		draw_circle(Vector2(ex, -104.0), 6.5, accent_c)
		draw_circle(Vector2(ex + 1.5, -104.0), 2.5, ink)


# ==============================================================================
# 通用绘制辅助
# ==============================================================================
func _poly_fill_out(pts: PackedVector2Array, fill: Color, outline: Color, w: float) -> void:
	draw_colored_polygon(pts, fill)
	if pts.size() >= 2:
		var cl: PackedVector2Array = pts.duplicate()
		cl.append(pts[0])
		draw_polyline(cl, outline, w, true)


func _draw_ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(24):
		var a: float = TAU * (float(i) / 24.0)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _draw_dagger_world(hilt: Vector2, tip: Vector2, blade_col: Color) -> void:
	var dir: Vector2 = (tip - hilt).normalized()
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var poly: PackedVector2Array = PackedVector2Array([
		hilt + perp * 6.0, tip - dir * 10.0 + perp * 5.0, tip,
		tip - dir * 10.0 - perp * 5.0, hilt - perp * 6.0
	])
	_poly_fill_out(poly, blade_col, Color(0.04, 0.06, 0.06), 2.0)
	draw_line(hilt - perp * 11.0, hilt + perp * 11.0, Color(0.76, 0.62, 0.28), 4.0)
	draw_line(hilt, hilt - dir * 14.0, Color(0.28, 0.20, 0.14), 4.0)
