class_name IconDrawer
extends Control

## 清晰锐利的纯矢量图标绘制器（零外部 PNG 依赖）
## 既可作为静态工具类调用 `IconDrawer.draw_*_icon(canvas_item, ...)`，
## 也可直接实例化作为 `Control` 节点嵌入任意容器（调用 `configure(...)`）。

var icon_category: String = ""
var icon_id: String = ""
var primary_color: Color = Color.WHITE
var secondary_color: Color = Color(0.85, 0.85, 0.92)
var extra_flag: bool = false
var extra_int: int = 0
var extra_int_b: int = 1
var shape_hint: String = "auto"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## 实例模式配置（category: "intent", "map", "power", "relic", "potion", "topbar", "orb"）
func configure(
	category: String,
	p_icon_id: String,
	p_color: Color = Color.WHITE,
	p_secondary: Color = Color(0.88, 0.88, 0.96),
	p_flag: bool = false,
	p_int: int = 0,
	p_int_b: int = 1,
	p_shape: String = "auto"
) -> void:
	icon_category = category.to_lower()
	icon_id = p_icon_id
	primary_color = p_color
	secondary_color = p_secondary
	extra_flag = p_flag
	extra_int = p_int
	extra_int_b = p_int_b
	shape_hint = p_shape
	queue_redraw()


func _draw() -> void:
	if icon_category == "":
		return
	var c: Vector2 = size * 0.5
	var sz: float = minf(size.x, size.y) * 0.86
	if sz <= 2.0:
		return
	match icon_category:
		"intent":
			draw_intent_icon(self, c, sz, icon_id, extra_int, extra_int_b)
		"map":
			draw_map_icon(self, c, sz, icon_id, primary_color, extra_flag)
		"power":
			draw_power_icon(self, c, sz, icon_id, extra_flag)
		"relic":
			draw_relic_icon(self, c, sz, icon_id, primary_color, shape_hint)
		"potion":
			draw_potion_icon(self, c, sz, icon_id, primary_color, secondary_color, shape_hint)
		"topbar":
			draw_topbar_icon(self, c, sz, icon_id, primary_color)
		"orb":
			draw_orb_icon(self, c, sz, icon_id, 0.0)


# ==============================================================================
# 1. 敌人意图图标 (Intent Icons)
# ==============================================================================
static func draw_intent_icon(ci: CanvasItem, center: Vector2, sz: float, intent_id: String, dmg_hint: int = 0, hits: int = 1) -> void:
	var id: String = intent_id.to_lower()
	var r: float = sz * 0.5
	var total_dmg: int = maxi(0, dmg_hint) * maxi(1, hits)
	match id:
		"attack":
			_draw_attack_weapon(ci, center, r, total_dmg, hits)
		"attack_defend":
			_draw_shield_glyph(ci, center + Vector2(r * 0.24, r * 0.14), r * 0.66, Color(0.42, 0.76, 1.0))
			_draw_attack_weapon(ci, center + Vector2(-r * 0.14, -r * 0.08), r * 0.84, total_dmg, hits)
		"attack_buff":
			_draw_buff_arrows(ci, center + Vector2(r * 0.30, -r * 0.18), r * 0.56, Color(0.98, 0.82, 0.28))
			_draw_attack_weapon(ci, center + Vector2(-r * 0.14, r * 0.08), r * 0.84, total_dmg, hits)
		"attack_debuff":
			_draw_debuff_swirl(ci, center + Vector2(r * 0.28, -r * 0.14), r * 0.52, Color(0.76, 0.34, 0.98))
			_draw_attack_weapon(ci, center + Vector2(-r * 0.14, r * 0.08), r * 0.84, total_dmg, hits)
		"defend":
			_draw_shield_glyph(ci, center, r * 0.86, Color(0.42, 0.78, 1.0))
		"defend_buff":
			_draw_shield_glyph(ci, center + Vector2(-r * 0.14, r * 0.08), r * 0.76, Color(0.42, 0.78, 1.0))
			_draw_buff_arrows(ci, center + Vector2(r * 0.32, -r * 0.22), r * 0.52, Color(0.98, 0.84, 0.30))
		"defend_debuff":
			_draw_shield_glyph(ci, center + Vector2(-r * 0.14, r * 0.08), r * 0.76, Color(0.42, 0.78, 1.0))
			_draw_debuff_swirl(ci, center + Vector2(r * 0.32, -r * 0.20), r * 0.48, Color(0.76, 0.34, 0.98))
		"buff":
			_draw_buff_arrows(ci, center, r * 0.86, Color(0.46, 0.94, 0.58))
		"debuff":
			_draw_debuff_swirl(ci, center, r * 0.82, Color(0.74, 0.34, 0.98))
		"strong_debuff":
			ci.draw_circle(center, r * 0.86, Color(0.54, 0.16, 0.78, 0.28))
			_draw_skull_glyph(ci, center, r * 0.78, Color(0.90, 0.80, 0.98), Color(0.58, 0.12, 0.86))
		"magic":
			_draw_star_glyph(ci, center, r * 0.84, 4, Color(0.68, 0.48, 1.0), Color(0.94, 0.92, 1.0))
			ci.draw_arc(center, r * 0.58, 0.0, TAU, 20, Color(0.42, 0.92, 0.98, 0.75), maxf(1.5, r * 0.09), true)
		"sleep":
			_draw_sleep_z(ci, center + Vector2(-r * 0.34, r * 0.28), r * 0.28, Color(0.62, 0.84, 1.0))
			_draw_sleep_z(ci, center + Vector2(0.0, -r * 0.04), r * 0.36, Color(0.74, 0.90, 1.0))
			_draw_sleep_z(ci, center + Vector2(r * 0.36, -r * 0.38), r * 0.44, Color(0.90, 0.97, 1.0))
		"stun":
			ci.draw_arc(center, r * 0.54, 0.0, TAU, 22, Color(0.98, 0.84, 0.32, 0.65), maxf(1.5, r * 0.09), true)
			for i: int in range(3):
				var a: float = -PI * 0.5 + TAU * (float(i) / 3.0)
				_draw_star_glyph(ci, center + Vector2(cos(a), sin(a)) * (r * 0.56), r * 0.32, 5, Color(1.0, 0.86, 0.24), Color(1.0, 0.98, 0.82))
		"escape":
			var door_c: Color = Color(0.74, 0.56, 0.34)
			var arch: Rect2 = Rect2(center.x - r * 0.58, center.y - r * 0.45, r * 0.78, r * 1.05)
			ci.draw_rect(arch, Color(0.14, 0.11, 0.16))
			ci.draw_rect(arch, door_c, false, maxf(1.8, r * 0.12))
			var arr: PackedVector2Array = PackedVector2Array([
				center + Vector2(-r * 0.12, -r * 0.10), center + Vector2(r * 0.44, -r * 0.10),
				center + Vector2(r * 0.44, -r * 0.34), center + Vector2(r * 0.88, r * 0.08),
				center + Vector2(r * 0.44, r * 0.48), center + Vector2(r * 0.44, r * 0.24),
				center + Vector2(-r * 0.12, r * 0.24)
			])
			ci.draw_colored_polygon(arr, Color(0.96, 0.82, 0.36))
		_:
			_draw_question_glyph(ci, center, r * 0.82, Color(0.96, 0.82, 0.40))


static func _draw_attack_weapon(ci: CanvasItem, c: Vector2, r: float, total_dmg: int, hits: int) -> void:
	var blade_col: Color = Color(0.92, 0.93, 0.96)
	var aura_col: Color = Color(0.95, 0.38, 0.24, 0.0)
	if total_dmg >= 30:
		blade_col = Color(1.0, 0.36, 0.30)
		aura_col = Color(1.0, 0.22, 0.20, 0.34)
	elif total_dmg >= 20:
		blade_col = Color(1.0, 0.62, 0.28)
		aura_col = Color(1.0, 0.48, 0.16, 0.28)
	elif total_dmg >= 10:
		blade_col = Color(1.0, 0.86, 0.42)
		aura_col = Color(1.0, 0.72, 0.22, 0.22)

	if aura_col.a > 0.01:
		ci.draw_circle(c, r * 0.84, aura_col)

	if total_dmg >= 20:
		# 重型战斧 / 巨刃
		_draw_sword_rot(ci, c, r * 0.96, -0.78, blade_col, Color(0.62, 0.46, 0.22), true)
		var axe: PackedVector2Array = PackedVector2Array([
			c + Vector2(-r * 0.05, -r * 0.48),
			c + Vector2(r * 0.56, -r * 0.72),
			c + Vector2(r * 0.78, -r * 0.18),
			c + Vector2(r * 0.42, r * 0.18),
			c + Vector2(r * 0.08, -r * 0.12)
		])
		ci.draw_colored_polygon(axe, blade_col.darkened(0.1))
		_draw_closed_outline(ci, axe, Color(0.12, 0.06, 0.06), maxf(1.4, r * 0.08))
	elif hits >= 2:
		# 交叉双剑表示多段攻击
		_draw_sword_rot(ci, c, r * 0.88, -0.78, blade_col, Color(0.72, 0.54, 0.24), false)
		_draw_sword_rot(ci, c, r * 0.88, 0.78, blade_col.lightened(0.08), Color(0.72, 0.54, 0.24), false)
	else:
		_draw_sword_rot(ci, c, r * 0.94, -0.78, blade_col, Color(0.74, 0.54, 0.24), false)


static func _draw_sword_rot(ci: CanvasItem, c: Vector2, r: float, rot: float, blade: Color, guard: Color, broad: bool) -> void:
	var bw: float = r * (0.23 if broad else 0.16)
	var b_pts: PackedVector2Array = PackedVector2Array([
		c + Vector2(0.0, -r * 0.98).rotated(rot),
		c + Vector2(bw, -r * 0.58).rotated(rot),
		c + Vector2(bw * 0.82, r * 0.36).rotated(rot),
		c + Vector2(-bw * 0.82, r * 0.36).rotated(rot),
		c + Vector2(-bw, -r * 0.58).rotated(rot)
	])
	ci.draw_colored_polygon(b_pts, blade)
	# 亮面剑脊
	var hi: PackedVector2Array = PackedVector2Array([b_pts[0], b_pts[1], b_pts[2], c + Vector2(0.0, r * 0.36).rotated(rot)])
	ci.draw_colored_polygon(hi, blade.lightened(0.24))
	_draw_closed_outline(ci, b_pts, Color(0.08, 0.06, 0.08), maxf(1.3, r * 0.07))
	# 护手与剑柄
	ci.draw_line(c + Vector2(-r * 0.38, r * 0.36).rotated(rot), c + Vector2(r * 0.38, r * 0.36).rotated(rot), guard, maxf(2.4, r * 0.16))
	ci.draw_line(c + Vector2(0.0, r * 0.38).rotated(rot), c + Vector2(0.0, r * 0.82).rotated(rot), Color(0.38, 0.22, 0.12), maxf(2.2, r * 0.15))
	ci.draw_circle(c + Vector2(0.0, r * 0.86).rotated(rot), r * 0.13, guard)


# ==============================================================================
# 2. 地图节点图标 (Map Node Icons)
# ==============================================================================
static func draw_map_icon(ci: CanvasItem, center: Vector2, sz: float, room_type: String, color: Color = Color(0.18, 0.14, 0.12), is_burning_elite: bool = false) -> void:
	var id: String = room_type.to_lower()
	var r: float = sz * 0.5
	if is_burning_elite:
		for k: int in range(8):
			var a: float = TAU * (float(k) / 8.0) - PI * 0.5
			var dir: Vector2 = Vector2(cos(a), sin(a))
			var perp: Vector2 = Vector2(-dir.y, dir.x)
			var flame: PackedVector2Array = PackedVector2Array([
				center + dir * (r * 0.72) - perp * (r * 0.24),
				center + dir * (r * 1.28),
				center + dir * (r * 0.72) + perp * (r * 0.24)
			])
			ci.draw_colored_polygon(flame, Color(0.18, 0.92, 0.44, 0.78) if k % 2 == 0 else Color(0.68, 1.0, 0.38, 0.7))
		ci.draw_arc(center, r * 0.92, 0.0, TAU, 24, Color(0.32, 0.98, 0.52, 0.9), maxf(2.0, r * 0.12), true)

	match id:
		"monster", "m", "combat":
			_draw_skull_glyph(ci, center, r * 0.84, color, Color(0.92, 0.86, 0.74))
		"elite", "e":
			# 双角精英头骨
			for side: int in [-1, 1]:
				var s: float = float(side)
				var horn: PackedVector2Array = PackedVector2Array([
					center + Vector2(s * r * 0.34, -r * 0.42),
					center + Vector2(s * r * 0.86, -r * 0.96),
					center + Vector2(s * r * 0.66, -r * 0.12)
				])
				ci.draw_colored_polygon(horn, color)
			_draw_skull_glyph(ci, center + Vector2(0.0, r * 0.08), r * 0.80, color, Color(0.96, 0.34, 0.26))
		"boss", "b":
			# 宏伟王冠尖刺首领徽章
			var spikes: PackedVector2Array = PackedVector2Array()
			for i: int in range(16):
				var a: float = TAU * (float(i) / 16.0)
				var rad: float = r * (1.02 if i % 2 == 0 else 0.74)
				spikes.append(center + Vector2(cos(a), sin(a)) * rad)
			ci.draw_colored_polygon(spikes, color.darkened(0.25))
			_draw_skull_glyph(ci, center + Vector2(0.0, r * 0.12), r * 0.64, Color(0.94, 0.86, 0.72), color)
			var crown: PackedVector2Array = PackedVector2Array([
				center + Vector2(-r * 0.44, -r * 0.34), center + Vector2(-r * 0.50, -r * 0.76),
				center + Vector2(-r * 0.18, -r * 0.52), center + Vector2(0.0, -r * 0.88),
				center + Vector2(r * 0.18, -r * 0.52), center + Vector2(r * 0.50, -r * 0.76),
				center + Vector2(r * 0.44, -r * 0.34)
			])
			ci.draw_colored_polygon(crown, Color(0.94, 0.74, 0.24))
		"rest", "r", "campfire":
			# 交叉木柴 + 火焰
			ci.draw_line(center + Vector2(-r * 0.68, r * 0.48), center + Vector2(r * 0.68, r * 0.72), color.darkened(0.1), maxf(2.4, r * 0.18))
			ci.draw_line(center + Vector2(r * 0.68, r * 0.48), center + Vector2(-r * 0.68, r * 0.72), color.darkened(0.1), maxf(2.4, r * 0.18))
			_draw_flame_glyph(ci, center + Vector2(0.0, r * 0.48), r * 0.72, r * 1.25, color, Color(1.0, 0.72, 0.22))
		"shop", "$", "merchant", "trade":
			# 钱袋
			ci.draw_circle(center + Vector2(0.0, r * 0.22), r * 0.62, color)
			var top_frill: PackedVector2Array = PackedVector2Array([
				center + Vector2(-r * 0.36, -r * 0.68), center + Vector2(r * 0.36, -r * 0.68),
				center + Vector2(r * 0.22, -r * 0.26), center + Vector2(-r * 0.22, -r * 0.26)
			])
			ci.draw_colored_polygon(top_frill, color)
			ci.draw_line(center + Vector2(-r * 0.28, -r * 0.28), center + Vector2(r * 0.28, -r * 0.28), Color(0.98, 0.82, 0.28), maxf(2.0, r * 0.14))
			ci.draw_circle(center + Vector2(0.0, r * 0.24), r * 0.26, Color(0.98, 0.82, 0.28))
		"experiment":
			draw_potion_icon(ci, center, sz, "experiment", color, Color("83af8f"), "flask")
		"wager":
			ci.draw_rect(Rect2(center - Vector2.ONE * r * 0.68, Vector2.ONE * r * 1.36), color)
			for pip: float in [-0.38, 0.0, 0.38]:
				ci.draw_circle(center + Vector2(pip, pip) * r, r * 0.12, Color("cfbc8f"))
		"reforge":
			ci.draw_line(center + Vector2(-0.56, 0.76) * r, center + Vector2(0.34, -0.40) * r, color, r * 0.25, true)
			ci.draw_line(center + Vector2(-0.19, -0.82) * r, center + Vector2(0.77, -0.08) * r, color, r * 0.52, true)
		"challenge":
			_draw_sword_rot(ci, center, r * 0.92, -0.68, color, Color("c99d60"), false)
			_draw_sword_rot(ci, center, r * 0.92, 0.68, color, Color("c99d60"), false)
		"graft":
			ci.draw_line(center + Vector2(0, r * 0.86), center - Vector2(0, r * 0.34), color, r * 0.14, true)
			for side: float in [-1.0, 1.0]:
				var junction: Vector2 = center + Vector2(0, r * (0.28 if side < 0 else -0.1))
				ci.draw_colored_polygon(PackedVector2Array([
					junction, junction + Vector2(side * 0.54, -0.08) * r,
					junction + Vector2(side * 0.82, -0.72) * r, junction + Vector2(side * 0.2, -0.54) * r,
				]), color)
		"treasure", "t", "chest":
			# 宝箱
			var box: Rect2 = Rect2(center.x - r * 0.72, center.y - r * 0.14, r * 1.44, r * 0.76)
			ci.draw_rect(box, color)
			var lid: PackedVector2Array = PackedVector2Array([
				center + Vector2(-r * 0.78, -r * 0.14), center + Vector2(-r * 0.60, -r * 0.62),
				center + Vector2(r * 0.60, -r * 0.62), center + Vector2(r * 0.78, -r * 0.14)
			])
			ci.draw_colored_polygon(lid, color.lightened(0.14))
			ci.draw_line(center + Vector2(-r * 0.76, -r * 0.14), center + Vector2(r * 0.76, -r * 0.14), Color(0.96, 0.78, 0.26), maxf(2.0, r * 0.12))
			ci.draw_rect(Rect2(center.x - r * 0.16, center.y - r * 0.28, r * 0.32, r * 0.34), Color(0.98, 0.82, 0.28))
		"neow":
			for side: int in [-1, 1]:
				for k: int in range(3):
					ci.draw_circle(center + Vector2(float(side) * (0.28 + float(k) * 0.22) * r, (float(k) * 0.18 - 0.12) * r), r * 0.12, Color(0.36, 0.92, 0.96))
		_:
			# 未知事件问号
			_draw_question_glyph(ci, center, r * 0.9, color)


## 手绘风格已访问圆圈标记
static func draw_map_visited_mark(ci: CanvasItem, center: Vector2, radius: float, color: Color = Color(0.68, 0.16, 0.14, 0.88)) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(28):
		var a: float = TAU * (float(i) / 26.0) + 0.3
		var wobble: float = 1.0 + 0.06 * sin(float(i) * 1.9)
		pts.append(center + Vector2(cos(a), sin(a)) * (radius * wobble))
	ci.draw_polyline(pts, color, maxf(2.2, radius * 0.14), true)


# ==============================================================================
# 3. 状态 / 能力图标 (Power / Status Icons — 40+ 专属矢量图案)
# ==============================================================================
static func draw_power_icon(ci: CanvasItem, center: Vector2, sz: float, power_id: String, is_debuff: bool = false) -> void:
	var id: String = power_id.to_lower().replace(" ", "_")
	var r: float = sz * 0.5
	var bg_col: Color = Color(0.28, 0.11, 0.20, 0.90) if is_debuff else Color(0.11, 0.20, 0.28, 0.90)
	var rim_col: Color = Color(0.86, 0.30, 0.42) if is_debuff else Color(0.54, 0.82, 0.96)

	# 根据常见状态微调底徽色
	if id in ["strength", "demon_form", "brutality", "rupture", "berserk", "enrage", "angry", "vigor", "double_tap", "combust", "burn", "beat_of_death", "flame_barrier", "fire_breathing", "painful_stabs"]:
		bg_col = Color(0.34, 0.09, 0.09, 0.92)
		rim_col = Color(0.98, 0.42, 0.26)
	elif id in ["dexterity", "poison", "noxious_fumes", "envenom", "after_image", "regen", "regeneration", "infinite_blades", "accuracy", "blur", "thorns", "caltrops", "burst", "flight"]:
		bg_col = Color(0.08, 0.26, 0.14, 0.92)
		rim_col = Color(0.42, 0.94, 0.48)
	elif id in ["vulnerable", "weak", "frail", "hex", "confused", "entangled", "constricted", "slow", "fading", "no_draw", "corruption", "dark_embrace", "mark", "shackled", "bias"]:
		bg_col = Color(0.26, 0.10, 0.34, 0.92)
		rim_col = Color(0.82, 0.42, 0.98)
	elif id in ["artifact", "plated_armor", "barricade", "devotion", "mantra", "deva", "nirvana", "omega", "ritual", "establishment", "battle_hymn", "energized", "pen_nib", "time_warp", "retain"]:
		bg_col = Color(0.28, 0.22, 0.08, 0.92)
		rim_col = Color(0.98, 0.82, 0.32)

	# 盾徽/圆角六边形底框
	var hex: PackedVector2Array = _regular_poly(center, r * 0.96, 6, -PI * 0.5)
	ci.draw_colored_polygon(hex, bg_col)
	_draw_closed_outline(ci, hex, rim_col, maxf(1.4, r * 0.10))

	var s: float = r * 0.62
	match id:
		"strength", "vigor", "gain_strength":
			# 肌肉拳臂
			var arm: PackedVector2Array = PackedVector2Array([
				center + Vector2(-s * 0.72, s * 0.58), center + Vector2(-s * 0.68, -s * 0.10),
				center + Vector2(-s * 0.22, -s * 0.58), center + Vector2(s * 0.12, -s * 0.45),
				center + Vector2(-s * 0.08, -s * 0.08), center + Vector2(s * 0.48, -s * 0.32),
				center + Vector2(s * 0.78, s * 0.08), center + Vector2(s * 0.54, s * 0.62)
			])
			ci.draw_colored_polygon(arm, Color(1.0, 0.46, 0.32))
			ci.draw_circle(center + Vector2(-s * 0.04, -s * 0.52), s * 0.24, Color(1.0, 0.68, 0.50))
		"dexterity", "flight":
			# 翠绿飞羽/飞翼
			var wing: PackedVector2Array = PackedVector2Array([
				center + Vector2(-s * 0.76, s * 0.55), center + Vector2(-s * 0.42, -s * 0.58),
				center + Vector2(s * 0.80, -s * 0.72), center + Vector2(s * 0.56, -s * 0.10),
				center + Vector2(s * 0.68, s * 0.18), center + Vector2(s * 0.22, s * 0.35),
				center + Vector2(s * 0.28, s * 0.60)
			])
			ci.draw_colored_polygon(wing, Color(0.42, 0.96, 0.60))
			ci.draw_line(center + Vector2(-s * 0.65, s * 0.48), center + Vector2(s * 0.66, -s * 0.58), Color(0.88, 1.0, 0.92), maxf(1.4, s * 0.12))
		"focus", "lock_on":
			ci.draw_arc(center, s * 0.78, 0.0, TAU, 20, Color(0.36, 0.92, 1.0), maxf(1.6, s * 0.16), true)
			ci.draw_circle(center, s * 0.32, Color(0.88, 0.99, 1.0))
			for k: int in range(4):
				var a: float = float(k) * PI * 0.5
				ci.draw_line(center + Vector2(cos(a), sin(a)) * s * 0.48, center + Vector2(cos(a), sin(a)) * s * 0.96, Color(0.36, 0.92, 1.0), maxf(1.3, s * 0.12))
		"vulnerable":
			_draw_shield_glyph(ci, center, s * 0.95, Color(0.96, 0.34, 0.34))
			ci.draw_polyline(PackedVector2Array([
				center + Vector2(-s * 0.1, -s * 0.68), center + Vector2(s * 0.18, -s * 0.14),
				center + Vector2(-s * 0.18, s * 0.24), center + Vector2(s * 0.08, s * 0.72)
			]), Color(0.12, 0.02, 0.04), maxf(2.0, s * 0.18))
		"weak":
			# 断裂弯折之剑
			ci.draw_line(center + Vector2(-s * 0.62, s * 0.62), center + Vector2(-s * 0.06, -s * 0.02), Color(0.84, 0.88, 0.52), maxf(2.2, s * 0.22))
			ci.draw_line(center + Vector2(s * 0.08, -s * 0.18), center + Vector2(s * 0.66, -s * 0.10), Color(0.84, 0.88, 0.52), maxf(2.2, s * 0.22))
			ci.draw_line(center + Vector2(-s * 0.54, s * 0.18), center + Vector2(-s * 0.16, s * 0.58), Color(0.72, 0.56, 0.26), maxf(2.0, s * 0.18))
		"frail":
			# 碎裂紫蓝护甲片
			for side: int in [-1, 1]:
				var sf: float = float(side)
				var half: PackedVector2Array = PackedVector2Array([
					center + Vector2(sf * s * 0.16, -s * 0.72),
					center + Vector2(sf * s * 0.82, -s * 0.36),
					center + Vector2(sf * s * 0.68, s * 0.42),
					center + Vector2(sf * s * 0.18, s * 0.76)
				])
				ci.draw_colored_polygon(half, Color(0.62, 0.54, 0.94))
		"poison", "envenom", "noxious_fumes":
			# 发光毒液滴/毒云
			if id == "noxious_fumes":
				ci.draw_circle(center + Vector2(-s * 0.34, s * 0.16), s * 0.44, Color(0.36, 0.86, 0.28))
				ci.draw_circle(center + Vector2(s * 0.34, s * 0.16), s * 0.42, Color(0.28, 0.78, 0.22))
				ci.draw_circle(center + Vector2(0.0, -s * 0.22), s * 0.52, Color(0.56, 0.98, 0.34))
			else:
				_draw_droplet(ci, center, s * 0.92, Color(0.48, 0.98, 0.28))
				ci.draw_circle(center + Vector2(-s * 0.20, s * 0.12), s * 0.16, Color(0.90, 1.0, 0.78))
		"metallicize", "feel_no_pain", "curl_up":
			var ingot: PackedVector2Array = PackedVector2Array([
				center + Vector2(-s * 0.84, s * 0.38), center + Vector2(-s * 0.52, -s * 0.42),
				center + Vector2(s * 0.52, -s * 0.42), center + Vector2(s * 0.84, s * 0.38)
			])
			ci.draw_colored_polygon(ingot, Color(0.76, 0.82, 0.90))
			ci.draw_line(ingot[1], ingot[2], Color.WHITE, maxf(1.5, s * 0.14))
		"plated_armor", "malleable":
			for row: int in range(3):
				var y: float = center.y + (float(row) - 1.0) * s * 0.48
				ci.draw_rect(Rect2(center.x - s * 0.68, y - s * 0.20, s * 1.36, s * 0.38), Color(0.92, 0.76, 0.34).darkened(float(row) * 0.12))
		"barricade", "mental_fortress":
			# 城垛堡垒
			var wall: PackedVector2Array = PackedVector2Array([
				center + Vector2(-s * 0.76, s * 0.68), center + Vector2(-s * 0.76, -s * 0.64),
				center + Vector2(-s * 0.36, -s * 0.64), center + Vector2(-s * 0.36, -s * 0.26),
				center + Vector2(-s * 0.14, -s * 0.26), center + Vector2(-s * 0.14, -s * 0.64),
				center + Vector2(s * 0.14, -s * 0.64), center + Vector2(s * 0.14, -s * 0.26),
				center + Vector2(s * 0.36, -s * 0.26), center + Vector2(s * 0.36, -s * 0.64),
				center + Vector2(s * 0.76, -s * 0.64), center + Vector2(s * 0.76, s * 0.68)
			])
			ci.draw_colored_polygon(wall, Color(0.86, 0.74, 0.44) if id == "barricade" else Color(0.78, 0.54, 0.98))
		"thorns", "caltrops", "sharp_hide":
			var spikes: PackedVector2Array = PackedVector2Array()
			for i: int in range(12):
				var a: float = TAU * (float(i) / 12.0)
				spikes.append(center + Vector2(cos(a), sin(a)) * (s * (0.98 if i % 2 == 0 else 0.38)))
			ci.draw_colored_polygon(spikes, Color(0.86, 0.90, 0.96) if id != "thorns" else Color(0.56, 0.94, 0.44))
		"artifact", "invincible":
			var inner_h: PackedVector2Array = _regular_poly(center, s * 0.78, 6, 0.0)
			ci.draw_colored_polygon(inner_h, Color(1.0, 0.86, 0.36) if id == "artifact" else Color(0.86, 0.36, 0.48))
			ci.draw_circle(center, s * 0.30, bg_col)
		"intangible", "wraith_form":
			var ghost: PackedVector2Array = PackedVector2Array([
				center + Vector2(-s * 0.56, s * 0.68), center + Vector2(-s * 0.56, -s * 0.18),
				center + Vector2(0.0, -s * 0.78), center + Vector2(s * 0.56, -s * 0.18),
				center + Vector2(s * 0.56, s * 0.68), center + Vector2(s * 0.22, s * 0.38),
				center + Vector2(0.0, s * 0.68), center + Vector2(-s * 0.22, s * 0.38)
			])
			ci.draw_colored_polygon(ghost, Color(0.78, 0.94, 0.98, 0.88))
			ci.draw_circle(center + Vector2(-s * 0.2, -s * 0.12), s * 0.11, Color(0.1, 0.14, 0.2))
			ci.draw_circle(center + Vector2(s * 0.2, -s * 0.12), s * 0.11, Color(0.1, 0.14, 0.2))
		"ritual":
			_draw_star_glyph(ci, center, s * 0.92, 6, Color(0.38, 0.96, 0.88), Color(1.0, 0.94, 0.58))
		"regen", "regeneration", "beat_of_death":
			var hc: Color = Color(0.38, 0.96, 0.52) if id != "beat_of_death" else Color(0.98, 0.22, 0.34)
			_draw_heart_glyph(ci, center, s * 0.88, hc)
			if id != "beat_of_death":
				ci.draw_line(center + Vector2(-s * 0.30, 0.0), center + Vector2(s * 0.30, 0.0), Color.WHITE, maxf(1.5, s * 0.16))
				ci.draw_line(center + Vector2(0.0, -s * 0.30), center + Vector2(0.0, s * 0.30), Color.WHITE, maxf(1.5, s * 0.16))
		"entangled", "constricted", "shackled":
			ci.draw_arc(center, s * 0.68, 0.0, TAU, 16, Color(0.84, 0.64, 0.38), maxf(1.6, s * 0.16), true)
			ci.draw_line(center + Vector2(-s * 0.65, -s * 0.65), center + Vector2(s * 0.65, s * 0.65), Color(0.84, 0.64, 0.38), maxf(1.6, s * 0.16))
			ci.draw_line(center + Vector2(s * 0.65, -s * 0.65), center + Vector2(-s * 0.65, s * 0.65), Color(0.84, 0.64, 0.38), maxf(1.6, s * 0.16))
		"combust", "burn", "flame_barrier", "fire_breathing", "explosive":
			_draw_flame_glyph(ci, center + Vector2(0.0, s * 0.68), s * 0.78, s * 1.48, Color(1.0, 0.40, 0.12), Color(1.0, 0.88, 0.32))
		"demon_form", "enrage", "angry", "berserk":
			for side: int in [-1, 1]:
				var sf: float = float(side)
				var horn: PackedVector2Array = PackedVector2Array([
					center + Vector2(sf * s * 0.24, s * 0.45),
					center + Vector2(sf * s * 0.88, -s * 0.72),
					center + Vector2(sf * s * 0.56, s * 0.52)
				])
				ci.draw_colored_polygon(horn, Color(1.0, 0.28, 0.22))
			ci.draw_circle(center + Vector2(-s * 0.24, s * 0.10), s * 0.15, Color(1.0, 0.86, 0.24))
			ci.draw_circle(center + Vector2(s * 0.24, s * 0.10), s * 0.15, Color(1.0, 0.86, 0.24))
		"blur", "after_image", "buffer", "next_turn_block", "juggernaut":
			_draw_shield_glyph(ci, center + Vector2(-s * 0.18, -s * 0.10), s * 0.72, Color(0.42, 0.88, 0.96, 0.52))
			_draw_shield_glyph(ci, center + Vector2(s * 0.14, s * 0.10), s * 0.76, Color(0.46, 0.92, 1.0) if id != "after_image" else Color(0.46, 0.96, 0.64))
		"dark_embrace", "corruption":
			for side: int in [-1, 1]:
				var sf: float = float(side)
				var wing: PackedVector2Array = PackedVector2Array([
					center + Vector2(0.0, s * 0.32),
					center + Vector2(sf * s * 0.88, -s * 0.58),
					center + Vector2(sf * s * 0.72, s * 0.48)
				])
				ci.draw_colored_polygon(wing, Color(0.64, 0.24, 0.92))
			ci.draw_rect(Rect2(center.x - s * 0.26, center.y - s * 0.36, s * 0.52, s * 0.72), Color(0.92, 0.82, 1.0))
		"accuracy", "infinite_blades", "thousand_cuts", "brutality", "painful_stabs", "phantasmal", "battle_hymn":
			_draw_sword_rot(ci, center, s * 0.95, -0.78, Color(0.88, 0.96, 0.98), Color(0.82, 0.66, 0.28), false)
		"electrodynamics", "storm", "static_discharge", "energized":
			var bolt: PackedVector2Array = PackedVector2Array([
				center + Vector2(s * 0.18, -s * 0.86), center + Vector2(-s * 0.48, s * 0.04),
				center + Vector2(0.0, s * 0.04), center + Vector2(-s * 0.22, s * 0.86),
				center + Vector2(s * 0.52, -s * 0.10), center + Vector2(s * 0.04, -s * 0.10)
			])
			ci.draw_colored_polygon(bolt, Color(1.0, 0.92, 0.32) if id != "electrodynamics" else Color(0.42, 0.96, 1.0))
		"echo_form", "loop", "creative_ai", "machine_learning", "heatsinks", "repair", "mode_shift":
			var tri: PackedVector2Array = _regular_poly(center, s * 0.84, 3, -PI * 0.5)
			_draw_closed_outline(ci, tri, Color(0.42, 0.92, 1.0), maxf(1.8, s * 0.18))
			ci.draw_circle(center + Vector2(0.0, s * 0.12), s * 0.26, Color(0.88, 0.98, 1.0))
		"double_tap", "burst", "amplify":
			_draw_star_glyph(ci, center + Vector2(-s * 0.26, -s * 0.18), s * 0.52, 4, rim_col, Color.WHITE)
			_draw_star_glyph(ci, center + Vector2(s * 0.28, s * 0.22), s * 0.52, 4, rim_col, Color.WHITE)
		"foresight", "curiosity", "hex", "mark", "devotion", "mantra":
			# 神秘之眼
			var eye: PackedVector2Array = PackedVector2Array([
				center + Vector2(-s * 0.86, 0.0), center + Vector2(-s * 0.32, -s * 0.48),
				center + Vector2(s * 0.32, -s * 0.48), center + Vector2(s * 0.86, 0.0),
				center + Vector2(s * 0.32, s * 0.48), center + Vector2(-s * 0.32, s * 0.48)
			])
			ci.draw_colored_polygon(eye, Color(0.95, 0.92, 1.0))
			ci.draw_circle(center, s * 0.34, rim_col)
			ci.draw_circle(center, s * 0.14, Color(0.06, 0.04, 0.10))
		"nirvana", "deva", "like_water", "rushdown":
			_draw_lotus_glyph(ci, center + Vector2(0.0, s * 0.16), s * 0.86, Color(0.98, 0.82, 0.36) if id != "like_water" else Color(0.42, 0.84, 1.0))
		"omega":
			ci.draw_arc(center + Vector2(0.0, -s * 0.06), s * 0.56, PI * 0.72, PI * 2.28, 22, Color(1.0, 0.86, 0.32), maxf(2.0, s * 0.20), true)
			ci.draw_line(center + Vector2(-s * 0.72, s * 0.52), center + Vector2(-s * 0.24, s * 0.52), Color(1.0, 0.86, 0.32), maxf(2.0, s * 0.20))
			ci.draw_line(center + Vector2(s * 0.24, s * 0.52), center + Vector2(s * 0.72, s * 0.52), Color(1.0, 0.86, 0.32), maxf(2.0, s * 0.20))
		"time_warp", "slow", "fading":
			ci.draw_arc(center, s * 0.74, 0.0, TAU, 22, Color(0.96, 0.84, 0.46), maxf(1.8, s * 0.15), true)
			ci.draw_line(center, center + Vector2(0.0, -s * 0.48), Color.WHITE, maxf(1.6, s * 0.14))
			ci.draw_line(center, center + Vector2(s * 0.40, s * 0.20), Color(0.98, 0.46, 0.42), maxf(1.6, s * 0.14))
		"confused":
			_draw_question_glyph(ci, center, s * 0.88, Color(0.92, 0.62, 1.0))
		"split", "spore_cloud":
			ci.draw_circle(center + Vector2(-s * 0.34, s * 0.08), s * 0.40, Color(0.46, 0.90, 0.38))
			ci.draw_circle(center + Vector2(s * 0.34, -s * 0.04), s * 0.36, Color(0.34, 0.78, 0.54))
		"well_laid_plans", "establishment", "draw_card", "no_draw", "retain", "evolve", "tools_of_the_trade":
			ci.draw_rect(Rect2(center.x - s * 0.44, center.y - s * 0.60, s * 0.88, s * 1.20), Color(0.94, 0.88, 0.72))
			ci.draw_line(center + Vector2(-s * 0.28, -s * 0.24), center + Vector2(s * 0.28, -s * 0.24), bg_col, maxf(1.4, s * 0.12))
			ci.draw_line(center + Vector2(-s * 0.28, s * 0.12), center + Vector2(s * 0.28, s * 0.12), bg_col, maxf(1.4, s * 0.12))
			if id == "no_draw":
				ci.draw_line(center + Vector2(-s * 0.68, -s * 0.68), center + Vector2(s * 0.68, s * 0.68), Color(0.98, 0.24, 0.24), maxf(2.2, s * 0.22))
		"thievery":
			ci.draw_circle(center + Vector2(0.0, s * 0.14), s * 0.56, Color(0.98, 0.82, 0.28))
			ci.draw_arc(center + Vector2(0.0, s * 0.14), s * 0.32, 0.0, TAU, 14, Color(0.58, 0.40, 0.08), maxf(1.4, s * 0.12), true)
		"life_link":
			ci.draw_arc(center + Vector2(-s * 0.28, 0.0), s * 0.40, 0.0, TAU, 16, Color(0.84, 0.52, 1.0), maxf(1.8, s * 0.15), true)
			ci.draw_arc(center + Vector2(s * 0.28, 0.0), s * 0.40, 0.0, TAU, 16, Color(0.46, 0.92, 1.0), maxf(1.8, s * 0.15), true)
		"unawakened":
			var f_pts: PackedVector2Array = _regular_poly(center, s * 0.72, 4, 0.0)
			ci.draw_colored_polygon(f_pts, Color(0.34, 0.78, 0.96))
			ci.draw_circle(center, s * 0.24, Color(0.08, 0.10, 0.18))
		"choke", "rupture":
			for k: int in range(-1, 2):
				var ox: float = float(k) * s * 0.34
				ci.draw_line(center + Vector2(ox - s * 0.18, -s * 0.62), center + Vector2(ox + s * 0.18, s * 0.62), Color(0.98, 0.28, 0.32), maxf(1.8, s * 0.16))
		_:
			# 确定性兜底符文（保证任意扩展 power_id 均有辨识度）
			var h_val: int = id.hash() & 0x7FFFFFFF
			var sides: int = 3 + (h_val % 4)
			var rot_a: float = float(h_val % 8) * (PI * 0.25)
			var poly: PackedVector2Array = _regular_poly(center, s * 0.76, sides, rot_a)
			ci.draw_colored_polygon(poly, rim_col)
			ci.draw_circle(center, s * 0.28, bg_col)


# ==============================================================================
# 4. 遗物矢量图标 (Relic Icons)
# ==============================================================================
static func draw_relic_icon(ci: CanvasItem, center: Vector2, sz: float, item_icon_id: String, color: Color = Color(0.92, 0.74, 0.28), shape: String = "auto") -> void:
	var id: String = item_icon_id.to_lower()
	var resolved: String = shape.to_lower()
	if resolved == "" or resolved == "auto":
		resolved = _infer_relic_shape(id)
	var r: float = sz * 0.46
	var outline: Color = Color(0.07, 0.05, 0.08)
	var lw: float = maxf(1.5, r * 0.11)

	# 柔和背光投影
	ci.draw_circle(center + Vector2(0.0, r * 0.12), r * 0.88, Color(0.0, 0.0, 0.0, 0.32))

	match resolved:
		"blood", "droplet":
			var col: Color = Color(0.88, 0.16, 0.18) if color == Color.WHITE else color
			_draw_droplet(ci, center, r * 0.96, col)
			ci.draw_circle(center + Vector2(-r * 0.22, r * 0.16), r * 0.18, Color(1.0, 0.74, 0.62, 0.85))
		"ring":
			ci.draw_arc(center + Vector2(0.0, r * 0.08), r * 0.62, 0.0, TAU, 24, color, maxf(3.0, r * 0.26), true)
			ci.draw_arc(center + Vector2(0.0, r * 0.08), r * 0.62, -PI * 0.9, -PI * 0.2, 10, color.lightened(0.35), maxf(1.5, r * 0.10), true)
			ci.draw_circle(center + Vector2(0.0, -r * 0.56), r * 0.24, Color(0.32, 0.96, 0.52) if "snake" in id else color.lightened(0.3))
		"core", "orb":
			ci.draw_circle(center, r * 0.80, color)
			ci.draw_circle(center + Vector2(-r * 0.22, -r * 0.22), r * 0.34, color.lightened(0.45))
			ci.draw_arc(center, r * 0.80, 0.0, TAU, 24, outline, lw, true)
			if "crack" in id:
				ci.draw_polyline(PackedVector2Array([
					center + Vector2(-r * 0.35, -r * 0.52), center + Vector2(r * 0.08, -r * 0.04),
					center + Vector2(-r * 0.14, r * 0.24), center + Vector2(r * 0.34, r * 0.60)
				]), Color(0.95, 0.98, 1.0), maxf(1.5, r * 0.10))
		"lotus", "flower":
			_draw_lotus_glyph(ci, center + Vector2(0.0, r * 0.16), r * 0.95, color)
		"skull":
			_draw_skull_glyph(ci, center, r * 0.86, color.lightened(0.22), Color(0.18, 0.06, 0.08))
		"lantern":
			var body: Rect2 = Rect2(center.x - r * 0.44, center.y - r * 0.34, r * 0.88, r * 0.86)
			ci.draw_rect(body, Color(1.0, 0.84, 0.34))
			ci.draw_rect(body, color.darkened(0.35), false, lw * 1.4)
			ci.draw_arc(center + Vector2(0.0, -r * 0.38), r * 0.36, PI, TAU, 12, color.darkened(0.25), lw * 1.2, true)
			ci.draw_circle(center + Vector2(0.0, r * 0.12), r * 0.22, Color(1.0, 0.98, 0.84))
		"egg":
			var pts: PackedVector2Array = PackedVector2Array()
			for i: int in range(20):
				var a: float = TAU * (float(i) / 20.0)
				var rx: float = r * (0.66 - 0.14 * sin(a))
				pts.append(center + Vector2(cos(a) * rx, sin(a) * r * 0.88))
			ci.draw_colored_polygon(pts, color)
			ci.draw_circle(center + Vector2(-r * 0.18, -r * 0.28), r * 0.16, color.lightened(0.45))
			_draw_closed_outline(ci, pts, outline, lw)
		"key":
			draw_topbar_icon(ci, center, sz * 0.92, "key_custom", color)
		"coin":
			ci.draw_circle(center, r * 0.80, color)
			ci.draw_arc(center, r * 0.56, 0.0, TAU, 20, color.darkened(0.35), lw, true)
			_draw_star_glyph(ci, center, r * 0.36, 4, color.lightened(0.42), Color.WHITE)
		"crown":
			var cr: PackedVector2Array = PackedVector2Array([
				center + Vector2(-r * 0.78, r * 0.52), center + Vector2(-r * 0.88, -r * 0.42),
				center + Vector2(-r * 0.36, r * 0.02), center + Vector2(0.0, -r * 0.68),
				center + Vector2(r * 0.36, r * 0.02), center + Vector2(r * 0.88, -r * 0.42),
				center + Vector2(r * 0.78, r * 0.52)
			])
			ci.draw_colored_polygon(cr, color)
			_draw_closed_outline(ci, cr, outline, lw)
			ci.draw_circle(center + Vector2(0.0, r * 0.24), r * 0.15, Color(0.95, 0.22, 0.30))
		"eye":
			var ep: PackedVector2Array = PackedVector2Array([
				center + Vector2(-r * 0.92, 0.0), center + Vector2(-r * 0.35, -r * 0.54),
				center + Vector2(r * 0.35, -r * 0.54), center + Vector2(r * 0.92, 0.0),
				center + Vector2(r * 0.35, r * 0.54), center + Vector2(-r * 0.35, r * 0.54)
			])
			ci.draw_colored_polygon(ep, Color(0.96, 0.92, 0.78))
			ci.draw_circle(center, r * 0.40, color)
			ci.draw_rect(Rect2(center.x - r * 0.07, center.y - r * 0.32, r * 0.14, r * 0.64), outline)
			_draw_closed_outline(ci, ep, outline, lw)
		"pyramid":
			var py: PackedVector2Array = PackedVector2Array([
				center + Vector2(0.0, -r * 0.82), center + Vector2(r * 0.88, r * 0.66),
				center + Vector2(-r * 0.88, r * 0.66)
			])
			ci.draw_colored_polygon(py, color)
			ci.draw_colored_polygon(PackedVector2Array([py[0], py[1], center + Vector2(0.0, r * 0.66)]), color.darkened(0.24))
			_draw_closed_outline(ci, py, outline, lw)
		"shield", "anchor":
			_draw_shield_glyph(ci, center, r * 0.88, color)
		"sword", "blade":
			_draw_sword_rot(ci, center, r * 0.95, -0.78, color.lightened(0.2), Color(0.76, 0.56, 0.22), false)
		"bell":
			var bp: PackedVector2Array = PackedVector2Array([
				center + Vector2(-r * 0.22, -r * 0.72), center + Vector2(r * 0.22, -r * 0.72),
				center + Vector2(r * 0.58, -r * 0.12), center + Vector2(r * 0.82, r * 0.48),
				center + Vector2(-r * 0.82, r * 0.48), center + Vector2(-r * 0.58, -r * 0.12)
			])
			ci.draw_colored_polygon(bp, color)
			_draw_closed_outline(ci, bp, outline, lw)
			ci.draw_circle(center + Vector2(0.0, r * 0.62), r * 0.18, color.darkened(0.25))
		"book":
			var bk: Rect2 = Rect2(center.x - r * 0.62, center.y - r * 0.76, r * 1.24, r * 1.52)
			ci.draw_rect(bk, color)
			ci.draw_rect(Rect2(bk.position.x, bk.position.y, r * 0.26, bk.size.y), color.darkened(0.32))
			ci.draw_rect(bk, outline, false, lw)
			_draw_star_glyph(ci, center + Vector2(r * 0.10, 0.0), r * 0.30, 4, Color(0.98, 0.86, 0.38), Color.WHITE)
		"feather", "fan":
			var ft: PackedVector2Array = PackedVector2Array([
				center + Vector2(-r * 0.70, r * 0.70), center + Vector2(-r * 0.28, -r * 0.44),
				center + Vector2(r * 0.74, -r * 0.76), center + Vector2(r * 0.44, r * 0.26)
			])
			ci.draw_colored_polygon(ft, color)
			ci.draw_line(ft[0], ft[2], color.lightened(0.42), lw)
		"bottle", "cup":
			draw_potion_icon(ci, center, sz * 0.92, id, color, color.lightened(0.3), "round")
		"box", "bag":
			var bx: Rect2 = Rect2(center.x - r * 0.68, center.y - r * 0.54, r * 1.36, r * 1.12)
			ci.draw_rect(bx, color)
			ci.draw_rect(bx, outline, false, lw)
			ci.draw_line(Vector2(bx.position.x, center.y), Vector2(bx.end.x, center.y), Color(0.96, 0.82, 0.34), lw * 1.2)
		"hourglass", "clock":
			var top_t: PackedVector2Array = PackedVector2Array([center + Vector2(-r * 0.56, -r * 0.72), center + Vector2(r * 0.56, -r * 0.72), center])
			var bot_t: PackedVector2Array = PackedVector2Array([center, center + Vector2(r * 0.56, r * 0.72), center + Vector2(-r * 0.56, r * 0.72)])
			ci.draw_colored_polygon(top_t, color.lightened(0.2))
			ci.draw_colored_polygon(bot_t, color)
			ci.draw_line(top_t[0], top_t[1], Color(0.84, 0.68, 0.28), lw * 1.6)
			ci.draw_line(bot_t[1], bot_t[2], Color(0.84, 0.68, 0.28), lw * 1.6)
		"gear":
			ci.draw_circle(center, r * 0.58, color)
			for i: int in range(8):
				var a: float = TAU * (float(i) / 8.0)
				ci.draw_line(center + Vector2(cos(a), sin(a)) * r * 0.48, center + Vector2(cos(a), sin(a)) * r * 0.86, color, maxf(2.4, r * 0.22))
			ci.draw_circle(center, r * 0.24, outline)
		"shuriken":
			_draw_star_glyph(ci, center, r * 0.92, 4, color, color.lightened(0.38))
			ci.draw_circle(center, r * 0.20, outline)
		_:
			# 刻面宝石/护符
			var gem: PackedVector2Array = _regular_poly(center, r * 0.84, 8, PI * 0.125)
			ci.draw_colored_polygon(gem, color)
			var inner_g: PackedVector2Array = _regular_poly(center + Vector2(-r * 0.08, -r * 0.08), r * 0.48, 8, PI * 0.125)
			ci.draw_colored_polygon(inner_g, color.lightened(0.34))
			_draw_closed_outline(ci, gem, outline, lw)


static func _infer_relic_shape(id: String) -> String:
	if "blood" in id or "vial" in id or "water" in id or "teardrop" in id:
		return "blood"
	if "ring" in id or "collar" in id or "choker" in id or "bracelet" in id or "torii" in id:
		return "ring"
	if "core" in id or "orb" in id or "marble" in id or "pearl" in id or "sphere" in id or "astrolabe" in id or "stone" in id:
		return "core"
	if "lotus" in id or "flower" in id or "bloom" in id or "clover" in id:
		return "lotus"
	if "skull" in id or "mask" in id or "head" in id or "idol" in id or "face" in id or "lament" in id:
		return "skull"
	if "lantern" in id or "lamp" in id or "candle" in id or "burner" in id or "brazi" in id:
		return "lantern"
	if "egg" in id:
		return "egg"
	if "key" in id:
		return "key"
	if "coin" in id or "gold" in id or "bank" in id or "ectoplasm" in id or "card" in id:
		return "coin"
	if "crown" in id or "tiara" in id:
		return "crown"
	if "eye" in id or "lens" in id:
		return "eye"
	if "pyramid" in id or "prism" in id or "cone" in id:
		return "pyramid"
	if "shield" in id or "anchor" in id or "cleat" in id or "wheel" in id or "caliper" in id or "armor" in id or "cloak" in id or "scale" in id:
		return "shield"
	if "sword" in id or "kunai" in id or "blade" in id or "knife" in id or "hammer" in id or "vajra" in id or "spear" in id or "rod" in id or "pen" in id or "shovel" in id or "needle" in id:
		return "sword"
	if "shuriken" in id or "star" in id or "ninja" in id:
		return "shuriken"
	if "bell" in id or "gong" in id:
		return "bell"
	if "book" in id or "codex" in id or "necronomicon" in id or "tome" in id or "scroll" in id or "manual" in id or "enoch" in id:
		return "book"
	if "feather" in id or "wing" in id or "fan" in id or "quill" in id or "branch" in id:
		return "feather"
	if "bottle" in id or "potion" in id or "dripper" in id or "sozu" in id or "cup" in id or "chalice" in id or "bowl" in id or "tea" in id:
		return "bottle"
	if "box" in id or "bag" in id or "chest" in id or "kit" in id or "belt" in id or "pouch" in id or "case" in id:
		return "box"
	if "hourglass" in id or "watch" in id or "clock" in id or "sundial" in id or "abacus" in id:
		return "hourglass"
	if "gear" in id or "capacitor" in id or "battery" in id or "cable" in id or "disk" in id or "inserter" in id or "clockwork" in id or "gyro" in id:
		return "gear"
	return "gem"


# ==============================================================================
# 5. 药水瓶矢量图标 (Potion Icons)
# ==============================================================================
static func draw_potion_icon(
	ci: CanvasItem,
	center: Vector2,
	sz: float,
	item_icon_id: String,
	primary_col: Color,
	secondary_col: Color = Color(1.0, 1.0, 1.0, 0.0),
	shape: String = "auto"
) -> void:
	var id: String = item_icon_id.to_lower()
	var resolved: String = shape.to_lower()
	if resolved == "" or resolved == "auto":
		if "fairy" in id or "ambrosia" in id or "heart" in id or "fruit" in id or "blood" in id:
			resolved = "heart"
		elif "fire" in id or "explosive" in id or "fear" in id or "attack" in id or "strength" in id or "flex" in id:
			resolved = "flask"
		elif "energy" in id or "speed" in id or "swift" in id or "focus" in id or "capacity" in id or "stance" in id:
			resolved = "diamond"
		elif "poison" in id or "smoke" in id or "ghost" in id or "snecko" in id or "weak" in id:
			resolved = "jar"
		elif "block" in id or "steel" in id or "dex" in id or "metal" in id:
			resolved = "tall"
		else:
			resolved = "round"

	var r: float = sz * 0.46
	var glass_rim: Color = Color(0.84, 0.92, 0.98, 0.88)
	var dark_edge: Color = Color(0.08, 0.07, 0.11)
	var lw: float = maxf(1.5, r * 0.11)
	var has_sec: bool = secondary_col.a > 0.05

	# 软木塞 + 瓶颈
	var cork: Rect2 = Rect2(center.x - r * 0.22, center.y - r * 0.96, r * 0.44, r * 0.28)
	ci.draw_rect(cork, Color(0.68, 0.46, 0.26))
	ci.draw_rect(cork, dark_edge, false, lw * 0.8)
	var neck: Rect2 = Rect2(center.x - r * 0.26, center.y - r * 0.72, r * 0.52, r * 0.34)
	ci.draw_rect(neck, Color(0.75, 0.85, 0.94, 0.36))
	ci.draw_rect(neck, glass_rim, false, lw * 0.9)
	ci.draw_line(center + Vector2(-r * 0.34, -r * 0.72), center + Vector2(r * 0.34, -r * 0.72), glass_rim, lw * 1.4)

	match resolved:
		"flask":
			# 锥形炼金烧瓶
			var body: PackedVector2Array = PackedVector2Array([
				center + Vector2(-r * 0.24, -r * 0.40), center + Vector2(r * 0.24, -r * 0.40),
				center + Vector2(r * 0.78, r * 0.66), center + Vector2(r * 0.58, r * 0.86),
				center + Vector2(-r * 0.58, r * 0.86), center + Vector2(-r * 0.78, r * 0.66)
			])
			ci.draw_colored_polygon(body, Color(0.14, 0.18, 0.24, 0.55))
			var liq: PackedVector2Array = PackedVector2Array([
				center + Vector2(-r * 0.46, r * 0.04), center + Vector2(r * 0.46, r * 0.04),
				body[2], body[3], body[4], body[5]
			])
			ci.draw_colored_polygon(liq, primary_col)
			if has_sec:
				ci.draw_colored_polygon(PackedVector2Array([center + Vector2(0.0, r * 0.04), liq[1], body[2], body[3], center + Vector2(0.0, r * 0.86)]), secondary_col.lerp(primary_col, 0.35))
			_draw_closed_outline(ci, body, glass_rim, lw)
		"diamond":
			var body: PackedVector2Array = PackedVector2Array([
				center + Vector2(0.0, -r * 0.46), center + Vector2(r * 0.72, r * 0.20),
				center + Vector2(0.0, r * 0.88), center + Vector2(-r * 0.72, r * 0.20)
			])
			ci.draw_colored_polygon(body, primary_col)
			if has_sec:
				ci.draw_colored_polygon(PackedVector2Array([center, body[1], body[2]]), secondary_col)
			_draw_closed_outline(ci, body, glass_rim, lw)
		"tall":
			var rect: Rect2 = Rect2(center.x - r * 0.44, center.y - r * 0.40, r * 0.88, r * 1.24)
			ci.draw_rect(rect, Color(0.14, 0.18, 0.24, 0.5))
			ci.draw_rect(Rect2(rect.position.x + 2.0, center.y - r * 0.06, rect.size.x - 4.0, r * 0.88), primary_col)
			ci.draw_rect(rect, glass_rim, false, lw)
		"heart":
			_draw_heart_glyph(ci, center + Vector2(0.0, r * 0.22), r * 0.78, primary_col)
			ci.draw_circle(center + Vector2(0.0, r * 0.18), r * 0.22, Color(1.0, 0.98, 0.82, 0.78) if "fairy" in id else primary_col.lightened(0.4))
		"jar":
			var body: Rect2 = Rect2(center.x - r * 0.58, center.y - r * 0.36, r * 1.16, r * 1.18)
			ci.draw_rect(body, primary_col)
			if has_sec:
				ci.draw_circle(center + Vector2(r * 0.18, r * 0.34), r * 0.28, secondary_col)
			ci.draw_rect(body, glass_rim, false, lw)
		_:
			var bc: Vector2 = center + Vector2(0.0, r * 0.22)
			ci.draw_circle(bc, r * 0.66, primary_col)
			if has_sec:
				ci.draw_arc(bc, r * 0.42, 0.2, PI * 1.1, 14, secondary_col, r * 0.22, true)
			ci.draw_arc(bc, r * 0.66, 0.0, TAU, 24, glass_rim, lw, true)

	# 玻璃高光与气泡
	ci.draw_circle(center + Vector2(-r * 0.26, r * 0.06), r * 0.14, Color(1.0, 1.0, 1.0, 0.72))
	ci.draw_circle(center + Vector2(r * 0.18, r * 0.42), r * 0.10, Color(1.0, 1.0, 1.0, 0.48))


# ==============================================================================
# 6. 顶栏与充能球图标 (TopBar & Orb Icons)
# ==============================================================================
static func draw_topbar_icon(ci: CanvasItem, center: Vector2, sz: float, icon_name: String, color: Color = Color.WHITE) -> void:
	var id: String = icon_name.to_lower()
	var r: float = sz * 0.46
	match id:
		"heart", "hp":
			_draw_heart_glyph(ci, center, r * 0.94, Color(0.92, 0.20, 0.24) if color == Color.WHITE else color)
			ci.draw_circle(center + Vector2(-r * 0.28, -r * 0.26), r * 0.16, Color(1.0, 0.72, 0.74, 0.8))
		"gold", "coin":
			var gc: Color = Color(0.98, 0.80, 0.22) if color == Color.WHITE else color
			ci.draw_circle(center, r * 0.86, gc)
			ci.draw_arc(center, r * 0.86, 0.0, TAU, 24, Color(0.45, 0.28, 0.04), maxf(1.4, r * 0.12), true)
			ci.draw_arc(center, r * 0.56, 0.0, TAU, 18, Color(0.76, 0.52, 0.08), maxf(1.2, r * 0.10), true)
			ci.draw_circle(center + Vector2(-r * 0.24, -r * 0.24), r * 0.16, Color(1.0, 0.98, 0.78, 0.8))
		"key_ruby", "key_emerald", "key_sapphire", "key_slot", "key_custom":
			var kc: Color = color
			if id == "key_ruby":
				kc = Color(0.96, 0.24, 0.30)
			elif id == "key_emerald":
				kc = Color(0.24, 0.92, 0.46)
			elif id == "key_sapphire":
				kc = Color(0.28, 0.68, 1.0)
			elif id == "key_slot":
				kc = Color(0.28, 0.30, 0.36, 0.65)
			var tri: PackedVector2Array = _regular_poly(center + Vector2(0.0, -r * 0.36), r * 0.46, 6, 0.0)
			ci.draw_colored_polygon(tri, kc)
			ci.draw_circle(center + Vector2(0.0, -r * 0.36), r * 0.18, Color(0.08, 0.08, 0.12))
			ci.draw_line(center + Vector2(0.0, r * 0.06), center + Vector2(0.0, r * 0.88), kc, maxf(2.4, r * 0.22))
			ci.draw_line(center + Vector2(0.0, r * 0.52), center + Vector2(r * 0.36, r * 0.52), kc, maxf(2.0, r * 0.18))
			ci.draw_line(center + Vector2(0.0, r * 0.78), center + Vector2(r * 0.28, r * 0.78), kc, maxf(2.0, r * 0.18))
		"deck", "draw_pile", "discard_pile", "exhaust_pile":
			var card_c: Color = Color(0.86, 0.78, 0.60) if color == Color.WHITE else color
			if id == "exhaust_pile":
				card_c = Color(0.66, 0.36, 0.88)
			elif id == "discard_pile":
				card_c = Color(0.68, 0.72, 0.78)
			for i: int in range(2, -1, -1):
				var off: Vector2 = Vector2(float(i - 1) * r * 0.22, float(1 - i) * r * 0.14)
				var cr: Rect2 = Rect2(center.x + off.x - r * 0.46, center.y + off.y - r * 0.62, r * 0.92, r * 1.24)
				ci.draw_rect(cr, card_c.darkened(float(i) * 0.16))
				ci.draw_rect(cr, Color(0.12, 0.10, 0.10), false, maxf(1.2, r * 0.10))
		"map":
			var mc: Color = Color(0.88, 0.78, 0.56) if color == Color.WHITE else color
			var p1: PackedVector2Array = PackedVector2Array([
				center + Vector2(-r * 0.84, -r * 0.58), center + Vector2(-r * 0.28, -r * 0.72),
				center + Vector2(-r * 0.28, r * 0.58), center + Vector2(-r * 0.84, r * 0.72)
			])
			var p2: PackedVector2Array = PackedVector2Array([
				center + Vector2(-r * 0.28, -r * 0.72), center + Vector2(r * 0.28, -r * 0.54),
				center + Vector2(r * 0.28, r * 0.72), center + Vector2(-r * 0.28, r * 0.58)
			])
			var p3: PackedVector2Array = PackedVector2Array([
				center + Vector2(r * 0.28, -r * 0.54), center + Vector2(r * 0.84, -r * 0.70),
				center + Vector2(r * 0.84, r * 0.56), center + Vector2(r * 0.28, r * 0.72)
			])
			ci.draw_colored_polygon(p1, mc)
			ci.draw_colored_polygon(p2, mc.darkened(0.14))
			ci.draw_colored_polygon(p3, mc.lightened(0.06))
			ci.draw_polyline(PackedVector2Array([center + Vector2(-r * 0.52, r * 0.26), center + Vector2(0.0, -r * 0.10), center + Vector2(r * 0.52, -r * 0.24)]), Color(0.68, 0.18, 0.14), maxf(1.5, r * 0.12), true)
		"settings", "gear":
			var sc: Color = Color(0.82, 0.85, 0.90) if color == Color.WHITE else color
			ci.draw_circle(center, r * 0.56, sc)
			for i: int in range(8):
				var a: float = TAU * (float(i) / 8.0)
				ci.draw_line(center + Vector2(cos(a), sin(a)) * r * 0.44, center + Vector2(cos(a), sin(a)) * r * 0.86, sc, maxf(2.4, r * 0.24))
			ci.draw_circle(center, r * 0.24, Color(0.10, 0.12, 0.16))
		"floor", "stairs":
			var fc: Color = Color(0.84, 0.86, 0.90) if color == Color.WHITE else color
			var st: PackedVector2Array = PackedVector2Array([
				center + Vector2(-r * 0.76, r * 0.68), center + Vector2(-r * 0.76, r * 0.24),
				center + Vector2(-r * 0.26, r * 0.24), center + Vector2(-r * 0.26, -r * 0.22),
				center + Vector2(r * 0.24, -r * 0.22), center + Vector2(r * 0.24, -r * 0.68),
				center + Vector2(r * 0.76, -r * 0.68), center + Vector2(r * 0.76, r * 0.68)
			])
			ci.draw_colored_polygon(st, fc)
		"ascension":
			_draw_flame_glyph(ci, center + Vector2(0.0, r * 0.74), r * 0.78, r * 1.54, Color(0.92, 0.34, 0.24), Color(1.0, 0.78, 0.30))
		"energy":
			var ec: Color = Color(0.98, 0.72, 0.22) if color == Color.WHITE else color
			ci.draw_circle(center, r * 0.88, ec)
			ci.draw_arc(center, r * 0.88, 0.0, TAU, 24, ec.lightened(0.4), maxf(1.8, r * 0.14), true)
		_:
			ci.draw_circle(center, r * 0.72, color)


static func draw_orb_icon(ci: CanvasItem, center: Vector2, sz: float, orb_type: String, time_sec: float = 0.0) -> void:
	var id: String = orb_type.to_lower()
	var r: float = sz * 0.46
	var pulse: float = 0.92 + 0.08 * sin(time_sec * 4.2)
	match id:
		"lightning":
			ci.draw_circle(center, r * 1.12 * pulse, Color(1.0, 0.88, 0.28, 0.24))
			ci.draw_circle(center, r * 0.88, Color(0.24, 0.56, 0.72))
			ci.draw_circle(center, r * 0.68, Color(0.96, 0.88, 0.30))
			var bolt: PackedVector2Array = PackedVector2Array([
				center + Vector2(r * 0.14, -r * 0.62), center + Vector2(-r * 0.36, r * 0.04),
				center + Vector2(0.0, r * 0.04), center + Vector2(-r * 0.18, r * 0.62),
				center + Vector2(r * 0.38, -r * 0.06), center + Vector2(r * 0.02, -r * 0.06)
			])
			ci.draw_colored_polygon(bolt, Color.WHITE)
			ci.draw_arc(center, r * 0.88, 0.0, TAU, 24, Color(1.0, 0.96, 0.62), maxf(1.5, r * 0.11), true)
		"frost":
			ci.draw_circle(center, r * 1.08 * pulse, Color(0.46, 0.88, 1.0, 0.22))
			var crystal: PackedVector2Array = _regular_poly(center, r * 0.90, 6, time_sec * 0.4)
			ci.draw_colored_polygon(crystal, Color(0.36, 0.78, 0.98))
			var inner_c: PackedVector2Array = _regular_poly(center, r * 0.52, 6, time_sec * 0.4 + PI / 6.0)
			ci.draw_colored_polygon(inner_c, Color(0.84, 0.97, 1.0))
			_draw_closed_outline(ci, crystal, Color(0.94, 0.99, 1.0), maxf(1.5, r * 0.10))
		"dark":
			ci.draw_circle(center, r * 1.12 * pulse, Color(0.56, 0.16, 0.88, 0.28))
			ci.draw_circle(center, r * 0.88, Color(0.28, 0.08, 0.46))
			ci.draw_circle(center, r * 0.58, Color(0.07, 0.02, 0.14))
			ci.draw_arc(center, r * 0.72, time_sec * 2.2, time_sec * 2.2 + PI * 1.25, 16, Color(0.84, 0.46, 1.0, 0.85), maxf(1.8, r * 0.14), true)
		"plasma":
			ci.draw_circle(center, r * 1.14 * pulse, Color(0.26, 0.96, 0.84, 0.28))
			ci.draw_circle(center, r * 0.88, Color(0.16, 0.78, 0.88))
			ci.draw_circle(center, r * 0.56, Color(0.98, 0.62, 0.28))
			ci.draw_circle(center, r * 0.30, Color(1.0, 0.98, 0.84))
			ci.draw_arc(center, r * 0.88, 0.0, TAU, 24, Color(0.76, 1.0, 0.96), maxf(1.5, r * 0.11), true)
		_:
			# 空充能球槽位
			ci.draw_circle(center, r * 0.82, Color(0.08, 0.12, 0.18, 0.45))
			ci.draw_arc(center, r * 0.82, 0.0, TAU, 24, Color(0.46, 0.64, 0.78, 0.55), maxf(1.5, r * 0.10), true)


# ==============================================================================
# 基础几何图元辅助函数
# ==============================================================================
static func _regular_poly(c: Vector2, r: float, sides: int, rot: float = 0.0) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(sides):
		var a: float = rot + TAU * (float(i) / float(sides))
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


static func _draw_closed_outline(ci: CanvasItem, pts: PackedVector2Array, col: Color, width: float) -> void:
	if pts.size() < 2:
		return
	var closed: PackedVector2Array = pts.duplicate()
	closed.append(pts[0])
	ci.draw_polyline(closed, col, width, true)


static func _draw_shield_glyph(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array([
		c + Vector2(0.0, -r * 0.96), c + Vector2(r * 0.82, -r * 0.64),
		c + Vector2(r * 0.72, r * 0.22), c + Vector2(0.0, r * 0.98),
		c + Vector2(-r * 0.72, r * 0.22), c + Vector2(-r * 0.82, -r * 0.64)
	])
	ci.draw_colored_polygon(pts, col)
	var hi: PackedVector2Array = PackedVector2Array([pts[0], pts[4], pts[5]])
	ci.draw_colored_polygon(hi, col.lightened(0.24))
	_draw_closed_outline(ci, pts, Color(0.08, 0.12, 0.18), maxf(1.3, r * 0.10))


static func _draw_buff_arrows(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	for k: int in range(2):
		var oy: float = (float(k) - 0.5) * r * 0.52
		var p: PackedVector2Array = PackedVector2Array([
			c + Vector2(-r * 0.62, oy + r * 0.30),
			c + Vector2(0.0, oy - r * 0.36),
			c + Vector2(r * 0.62, oy + r * 0.30)
		])
		ci.draw_polyline(p, col.lightened(0.18 if k == 0 else 0.0), maxf(2.4, r * 0.26), true)


static func _draw_debuff_swirl(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(26):
		var t: float = float(i) / 25.0
		var a: float = t * TAU * 1.75
		var rad: float = r * (0.14 + 0.78 * t)
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	ci.draw_polyline(pts, col, maxf(2.0, r * 0.20), true)


static func _draw_skull_glyph(ci: CanvasItem, c: Vector2, r: float, bone: Color, eye_col: Color) -> void:
	ci.draw_circle(c + Vector2(0.0, -r * 0.16), r * 0.68, bone)
	ci.draw_rect(Rect2(c.x - r * 0.42, c.y + r * 0.16, r * 0.84, r * 0.52), bone)
	ci.draw_circle(c + Vector2(-r * 0.26, -r * 0.12), r * 0.18, eye_col)
	ci.draw_circle(c + Vector2(r * 0.26, -r * 0.12), r * 0.18, eye_col)
	ci.draw_line(c + Vector2(-r * 0.18, r * 0.42), c + Vector2(-r * 0.18, r * 0.68), eye_col, maxf(1.2, r * 0.10))
	ci.draw_line(c + Vector2(0.0, r * 0.42), c + Vector2(0.0, r * 0.68), eye_col, maxf(1.2, r * 0.10))
	ci.draw_line(c + Vector2(r * 0.18, r * 0.42), c + Vector2(r * 0.18, r * 0.68), eye_col, maxf(1.2, r * 0.10))


static func _draw_star_glyph(ci: CanvasItem, c: Vector2, r: float, tips: int, outer_c: Color, core_c: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(tips * 2):
		var a: float = -PI * 0.5 + TAU * (float(i) / float(tips * 2))
		var rad: float = r if (i % 2 == 0) else r * 0.36
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	ci.draw_colored_polygon(pts, outer_c)
	ci.draw_circle(c, r * 0.22, core_c)


static func _draw_sleep_z(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array([
		c + Vector2(-r, -r * 0.8), c + Vector2(r, -r * 0.8),
		c + Vector2(-r, r * 0.8), c + Vector2(r, r * 0.8)
	])
	ci.draw_polyline(pts, col, maxf(1.8, r * 0.34), true)


static func _draw_question_glyph(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var lw: float = maxf(2.4, r * 0.24)
	ci.draw_arc(c + Vector2(0.0, -r * 0.32), r * 0.38, -PI * 0.92, PI * 0.42, 16, col, lw, true)
	ci.draw_line(c + Vector2(r * 0.08, r * 0.04), c + Vector2(0.0, r * 0.34), col, lw)
	ci.draw_circle(c + Vector2(0.0, r * 0.66), maxf(1.8, r * 0.15), col)


static func _draw_flame_glyph(ci: CanvasItem, base_c: Vector2, half_w: float, h: float, outer_c: Color, inner_c: Color) -> void:
	var outer: PackedVector2Array = PackedVector2Array([
		base_c + Vector2(-half_w * 0.65, 0.0),
		base_c + Vector2(-half_w, -h * 0.38),
		base_c + Vector2(-half_w * 0.35, -h * 0.68),
		base_c + Vector2(0.0, -h),
		base_c + Vector2(half_w * 0.45, -h * 0.60),
		base_c + Vector2(half_w * 0.95, -h * 0.34),
		base_c + Vector2(half_w * 0.62, 0.0)
	])
	ci.draw_colored_polygon(outer, outer_c)
	var inner: PackedVector2Array = PackedVector2Array([
		base_c + Vector2(-half_w * 0.36, -h * 0.04),
		base_c + Vector2(-half_w * 0.45, -h * 0.32),
		base_c + Vector2(0.0, -h * 0.66),
		base_c + Vector2(half_w * 0.42, -h * 0.30),
		base_c + Vector2(half_w * 0.36, -h * 0.04)
	])
	ci.draw_colored_polygon(inner, inner_c)


static func _draw_droplet(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array([c + Vector2(0.0, -r * 0.96)])
	for i: int in range(1, 16):
		var a: float = lerpf(-0.45, PI + 0.45, float(i - 1) / 14.0)
		pts.append(c + Vector2(cos(a) * r * 0.68, r * 0.24 + sin(a) * r * 0.68))
	ci.draw_colored_polygon(pts, col)
	_draw_closed_outline(ci, pts, Color(0.08, 0.04, 0.08), maxf(1.2, r * 0.09))


static func _draw_heart_glyph(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(24):
		var t: float = TAU * (float(i) / 24.0)
		var hx: float = 16.0 * pow(sin(t), 3.0)
		var hy: float = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(c + Vector2(hx, hy) * (r / 17.5))
	ci.draw_colored_polygon(pts, col)


static func _draw_lotus_glyph(ci: CanvasItem, base_c: Vector2, r: float, col: Color) -> void:
	var angles: PackedFloat32Array = PackedFloat32Array([-0.82, -0.40, 0.0, 0.40, 0.82])
	for i: int in range(5):
		var a: float = angles[i]
		var len_f: float = r * (1.0 if i == 2 else (0.86 if (i == 1 or i == 3) else 0.72))
		var p_col: Color = col.lightened(0.24 if i == 2 else 0.06) if (i >= 1 and i <= 3) else col.darkened(0.14)
		var petal: PackedVector2Array = PackedVector2Array([
			base_c,
			base_c + Vector2(-r * 0.24, -len_f * 0.52).rotated(a),
			base_c + Vector2(0.0, -len_f).rotated(a),
			base_c + Vector2(r * 0.24, -len_f * 0.52).rotated(a)
		])
		ci.draw_colored_polygon(petal, p_col)
