class_name CardArtDrawer
extends Control

## 卡面插画绘制器。专属画稿和程序化插画共用牌组预览与战斗的绘制入口。
## 内置 50+ 专属主题插画图案 + 职业/稀有度渐变背景 + 描边高光 + 确定性细节微变。

const ElementCards = preload("res://scripts/data/element_cards.gd")
const RunnerArt = preload("res://scripts/visuals/runner_card_illustrations.gd")
const ELEMENT_ART: Dictionary = {
	"element_fire": ["inferno", Color("#ff873d")],
	"element_ice": ["orb_frost", Color("#81dffc")],
	"element_lightning": ["orb_lightning", Color("#e6d462")],
	"element_blast": ["blast_wave", Color("#ff744f")],
	"element_void": ["status_void", Color("#b28ef3")],
	"element_arcane": ["echo_prism", Color("#6ef1d0")],
}

## 牌 ID 对应 illustrations/ 下的角色目录和画稿。升级、重铸共用原画。
const ILLUSTRATIONS: Dictionary[String, String] = {
	"barrier": "s_01/barrier", "defend_r": "s_01/barrier", "s01_cover": "s_01/barrier",
	"aimed_shot": "s_01/aimed_shot", "aimed_shot_plus": "s_01/aimed_shot", "strike_r": "s_01/aimed_shot",
	"s01_burst": "s_01/aimed_shot", "s01_tag": "s_01/aimed_shot",
	"reload": "s_01/reload", "s01_hasty_rack": "s_01/reload",
	"pulse": "s_01/pulse", "bash": "s_01/pulse", "s01_trace_breaker": "s_01/pulse",
	"s01_last_shelter": "s_01/hood",
	"s01_sliding_baffle": "s_01/petting",
	"s01_spent_catch": "s_01/sorting",
	"s01_shock_brace": "s_01/protect",
	"m21_resonance_sweep": "m_21/salvo",
	"m21_screen": "m_21/embrace",
	"m21_coil_exchange": "m_21/repair",
	"m21_archive_switch": "m_21/overclock",
	"s07_cut": "s_07/slash",
}

# The six illustrations in each sheet are arranged in two columns, in reading order.
const CHASSIS_SHEETS: Dictionary[String, Array] = {
	"s_01/redesign_01": [
		"s01_tag", "s01_cold_corner", "s01_chalk_sight",
		"s01_trace_breaker", "s01_mill_blackout", "s01_cold_reserve",
	],
	"s_01/redesign_02": [
		"s01_pressure_hatch", "s01_return_shot", "s01_yard_sweep",
		"s01_loading_well", "s01_heat_exchange", "s01_blast_valve",
	],
	"s_01/redesign_03": [
		"s01_burst", "s01_spent_catch", "s01_dry_rack",
		"s01_hasty_rack", "s01_shift_log", "s01_recommission",
	],
	"s_01/redesign_04": [
		"s01_red_casing", "s01_skip_arc", "s01_shift_counter",
		"s01_thermal_plate", "s01_stutter_rail", "s01_ration_throughput",
	],
	"s_01/redesign_05": [
		"s01_cover", "s01_sliding_baffle", "s01_break_signal",
		"s01_frost_lining", "s01_shock_brace", "s01_last_shelter",
	],
	"m_21/redesign_01": [
		"m21_probe", "m21_screen", "m21_relay",
		"m21_dual_feeler", "m21_kiln_fan", "m21_scrap_harpoon",
	],
	"m_21/redesign_02": [
		"m21_foreman_ping", "m21_coolant_lug", "m21_heat_sink",
		"m21_load_buffer", "m21_socket_fork", "m21_salvage_signal",
	],
	"m_21/redesign_03": [
		"m21_impact_weave", "m21_static_sheet", "m21_overrun_link",
		"m21_bridge_mux", "m21_resonance_sweep", "m21_clutch_guard",
	],
	"m_21/redesign_04": [
		"m21_coil_exchange", "m21_pressure_meter", "m21_phase_jump",
		"m21_null_bell", "m21_crossfeed", "m21_gasket_memory",
	],
	"m_21/redesign_05": [
		"m21_foundry_network", "m21_archive_switch", "m21_vacuum_forge",
		"m21_brownout_basket", "m21_full_shift", "m21_ground_line",
	],
	"s_07/redesign_01": [
		"s07_cut", "s07_step", "s07_guard",
		"s07_heel_spark", "s07_cold_edge", "s07_jump_wire",
	],
	"s_07/redesign_02": [
		"s07_latch_wedge", "s07_return_hook", "s07_chalk_score",
		"s07_string_step", "s07_catwalk_sweep", "s07_strap_shift",
	],
	"s_07/redesign_03": [
		"s07_lace_brace", "s07_crowded_landing", "s07_stair_drill",
		"s07_joint_parry", "s07_cutting_route", "s07_burst_seam",
	],
	"s_07/redesign_04": [
		"s07_turnstile_knee", "s07_sleeve_crease", "s07_winter_guard",
		"s07_common_bandage", "s07_counted_breath", "s07_hinge_lining",
	],
	"s_07/redesign_05": [
		"s07_lightwell_drop", "s07_cinder_crosscut", "s07_clamp_release",
		"s07_safety_glass", "s07_borrowed_platform", "s07_salvage_stays",
	],
}
const CHASSIS_CROP_POSITION: Dictionary[String, float] = {
	"s07_sleeve_crease": 0.8, # The lime eye is off-center near the doorway.
}
static var _sheet_prints: Dictionary[String, Array] = _index_sheet_prints()
static var _illustration_textures: Dictionary[String, Texture2D] = {}
static var _card_prints: Dictionary[String, Texture2D] = {}


static func get_art_id(card: CardDef, element: String) -> String:
	if _has_authored_print(card.id) or card.art_id.is_empty():
		return card.id
	if card.art_id.begins_with("element_") and ELEMENT_ART.has("element_" + element):
		return "element_" + element
	return card.art_id


static func draw_illustration(canvas: CanvasItem, window: Rect2, card_id: String) -> bool:
	var texture: Texture2D = get_card_print(card_id)
	if texture == null:
		return false
	var size_ratio: Vector2 = window.size / texture.get_size()
	var fitted: Vector2 = texture.get_size() * minf(size_ratio.x, size_ratio.y)
	canvas.draw_rect(window, Color("#0D0F13"))
	canvas.draw_texture_rect(texture, Rect2(window.get_center() - fitted * 0.5, fitted), false)
	return true


static func _index_sheet_prints() -> Dictionary[String, Array]:
	var by_card_id: Dictionary[String, Array] = {}
	for sheets: Dictionary in [CHASSIS_SHEETS, RunnerArt.STORYBOARDS]:
		for sheet: String in sheets:
			var ids: Array = sheets[sheet]
			for index: int in ids.size():
				by_card_id[ids[index]] = [sheet, index, ceilf(ids.size() / 2.0)]
	return by_card_id


static func _has_authored_print(card_id: String) -> bool:
	return (_sheet_prints.has(card_id) or ILLUSTRATIONS.has(card_id)
		or RunnerArt.REUSED_PRINTS.has(card_id) or RunnerArt.PRINTS.has(card_id))


static func get_card_print(card_id: String) -> Texture2D:
	var print_id: String = RunnerArt.REUSED_PRINTS.get(card_id, card_id)
	if _card_prints.has(print_id):
		return _card_prints[print_id]
	if _sheet_prints.has(print_id):
		var print_spec: Array = _sheet_prints[print_id]
		var sheet: Texture2D = load_print("res://assets/cards/illustrations/%s.png" % print_spec[0])
		if sheet != null:
			var rows: float = print_spec[2]
			var tile_size: Vector2 = sheet.get_size() / Vector2(2.0, rows)
			var index: int = print_spec[1]
			var tile := Vector2(index % 2, floori(index / 2.0))
			var inset: float = 18.0 if rows == 2.0 else 6.0
			var region: Rect2 = Rect2(tile * tile_size, tile_size).grow(-inset)
			# Keep extra-wide source panels legible in the same card window.
			var width: float = minf(region.size.x, region.size.y * 1.65)
			var crop_position: float = CHASSIS_CROP_POSITION.get(print_id, 0.5)
			region.position.x += (region.size.x - width) * crop_position
			region.size.x = width
			var print_texture := AtlasTexture.new()
			print_texture.atlas = sheet
			print_texture.region = region
			print_texture.filter_clip = true
			_card_prints[print_id] = print_texture
			return print_texture
	var path: String = RunnerArt.PRINTS.get(print_id, ILLUSTRATIONS.get(print_id, ""))
	if not path.is_empty():
		return load_print("res://assets/cards/illustrations/%s.png" % path)
	return null


static func load_print(path: String) -> Texture2D:
	if _illustration_textures.has(path):
		return _illustration_textures[path]
	var source: Image
	if ResourceLoader.exists(path):
		var imported: Texture2D = load(path) as Texture2D
		if imported != null:
			source = imported.get_image()
	if source == null and FileAccess.file_exists(path):
		source = Image.load_from_file(path)
	if source == null or source.is_empty():
		return null
	if not source.has_mipmaps():
		source.generate_mipmaps()
	_illustration_textures[path] = ImageTexture.create_from_image(source)
	return _illustration_textures[path]

var art_id: String = "strike"
var card_type: String = "ATTACK"
var card_color: String = "RED"
var rarity: String = "COMMON"
var upgraded: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## 设置卡牌插画参数（零外部类依赖，仅基础类型）
func set_card_art(p_art_id: String, p_card_type: String = "ATTACK", p_card_color: String = "RED", p_rarity: String = "COMMON", p_upgraded: bool = false) -> void:
	art_id = p_art_id
	card_type = p_card_type.to_upper()
	card_color = p_card_color.to_upper()
	rarity = p_rarity.to_upper()
	upgraded = p_upgraded
	queue_redraw()


func set_upgraded(is_upgraded: bool) -> void:
	upgraded = is_upgraded
	queue_redraw()


## 便捷字典配置入口（兼容 id/art_id, type/card_type, color/card_color）
func configure(data: Dictionary) -> void:
	var id: String = str(data.get("id", "strike"))
	var aid: String = id if _has_authored_print(id) else str(data.get("art_id", id))
	var ctype: String = str(data.get("card_type", data.get("type", "ATTACK")))
	var ccol: String = str(data.get("card_color", data.get("color", "RED")))
	var crar: String = str(data.get("rarity", "COMMON"))
	var upg: bool = bool(data.get("upgraded", false))
	set_card_art(aid, ctype, ccol, crar, upg)


func _draw() -> void:
	if size.x <= 2.0 or size.y <= 2.0:
		return
	draw_card_art(self, Rect2(Vector2.ZERO, size), art_id, card_type, card_color, rarity, upgraded)


## 静态绘制入口，供外部任意 CanvasItem 直接绘制卡面插画
static func draw_card_art(
	ci: CanvasItem,
	rect: Rect2,
	p_art_id: String,
	p_card_type: String = "ATTACK",
	p_card_color: String = "RED",
	p_rarity: String = "COMMON",
	p_upgraded: bool = false
) -> void:
	var id: String = p_art_id.to_lower().replace(" ", "_")
	if draw_illustration(ci, rect, id):
		return
	var col_key: String = p_card_color.to_upper()
	var type_key: String = p_card_type.to_upper()
	var rar_key: String = p_rarity.to_upper()
	var h_val: int = id.hash() & 0x7FFFFFFF

	var pal: Dictionary = _get_palette(col_key, h_val)
	var bg_top: Color = pal["top"]
	var bg_bot: Color = pal["bot"]
	var accent: Color = pal["accent"]
	var glow: Color = pal["glow"]
	if ELEMENT_ART.has(id):
		accent = ELEMENT_ART[id][1]
		glow = accent.lightened(0.25)
		bg_top = accent.darkened(0.76)
		bg_bot = Color("#0d111b")

	if rar_key == "RARE":
		glow = glow.lerp(Color(1.0, 0.86, 0.36), 0.38)
	elif rar_key == "UNCOMMON":
		glow = glow.lerp(Color(0.54, 0.86, 1.0), 0.22)

	# 1. 渐变背景底色
	var x0: float = rect.position.x
	var y0: float = rect.position.y
	var w: float = rect.size.x
	var h: float = rect.size.y
	var c: Vector2 = rect.get_center()
	var u: float = minf(w / 180.0, h / 120.0)

	ci.draw_polygon(
		PackedVector2Array([Vector2(x0, y0), Vector2(x0 + w, y0), Vector2(x0 + w, y0 + h), Vector2(x0, y0 + h)]),
		PackedColorArray([bg_top, bg_top.lightened(0.06), bg_bot, bg_bot.darkened(0.08)])
	)

	# 2. 氛围光晕与斜射光束
	for k: int in range(4, 0, -1):
		var kt: float = float(k) / 4.0
		ci.draw_circle(c + Vector2(sin(float(h_val % 11)) * 10.0 * u, -4.0 * u), 66.0 * u * kt, Color(glow.r, glow.g, glow.b, 0.16 * (1.2 - kt)))

	var beam_x: float = x0 + w * (0.28 + float(h_val % 5) * 0.11)
	var beam_poly: PackedVector2Array = PackedVector2Array([
		Vector2(beam_x - 24.0 * u, y0), Vector2(beam_x + 18.0 * u, y0),
		Vector2(beam_x + 56.0 * u, y0 + h), Vector2(beam_x + 2.0 * u, y0 + h)
	])
	ci.draw_colored_polygon(beam_poly, Color(glow.r, glow.g, glow.b, 0.08))

	# 3. 确定性背景几何纹理（按类型区分：攻击速度线 / 技能圆弧 / 能力符文环）
	if type_key == "ATTACK":
		for i: int in range(5):
			var sy: float = y0 + h * (0.16 + float(i) * 0.17)
			ci.draw_line(Vector2(x0, sy + 12.0 * u), Vector2(x0 + w, sy - 14.0 * u), Color(accent.r, accent.g, accent.b, 0.11), 2.0 * u)
	elif type_key == "POWER":
		ci.draw_arc(c, 48.0 * u, 0.0, TAU, 36, Color(glow.r, glow.g, glow.b, 0.24), 1.6 * u, true)
		ci.draw_arc(c, 36.0 * u, 0.0, TAU, 28, Color(accent.r, accent.g, accent.b, 0.18), 1.2 * u, true)
	elif type_key == "CURSE" or type_key == "STATUS":
		for i: int in range(6):
			var ang: float = float(i) * (TAU / 6.0) + float(h_val % 7) * 0.2
			ci.draw_line(c + Vector2(cos(ang), sin(ang)) * 18.0 * u, c + Vector2(cos(ang), sin(ang)) * 78.0 * u, Color(0.04, 0.01, 0.06, 0.34), 2.5 * u)

	# 4. 专属主题插画绘制（50+ 辨识度图案）
	var motif: String = ELEMENT_ART[id][0] if ELEMENT_ART.has(id) else _resolve_motif(id, type_key, h_val)
	_draw_motif(ci, c, u, motif, accent, glow, col_key, h_val)

	# 5. 确定性微粒星点装饰
	for i: int in range(7):
		var px: float = x0 + fmod(absf(sin(float(h_val + i * 37) * 12.9898) * 43758.5453), 1.0) * w
		var py: float = y0 + fmod(absf(sin(float(h_val + i * 53) * 78.233) * 19384.231), 1.0) * h
		var pr: float = (1.1 + float((h_val + i) % 3) * 0.7) * u
		var p_col: Color = Color(1.0, 0.92, 0.56, 0.55) if p_upgraded else Color(glow.r, glow.g, glow.b, 0.36)
		ci.draw_circle(Vector2(px, py), pr, p_col)

	# 6. 内框暗角与稀有/升级金边角饰
	ci.draw_rect(rect, Color(0.03, 0.02, 0.04, 0.65), false, 3.0 * u)
	if rar_key == "RARE" or p_upgraded:
		var fc: Color = Color(0.42, 0.98, 0.54, 0.72) if (p_upgraded and rar_key != "RARE") else Color(1.0, 0.84, 0.30, 0.82)
		var cl: float = 12.0 * u
		ci.draw_line(Vector2(x0 + 2.0, y0 + 2.0), Vector2(x0 + cl, y0 + 2.0), fc, 2.2 * u)
		ci.draw_line(Vector2(x0 + 2.0, y0 + 2.0), Vector2(x0 + 2.0, y0 + cl), fc, 2.2 * u)
		ci.draw_line(Vector2(x0 + w - 2.0, y0 + 2.0), Vector2(x0 + w - cl, y0 + 2.0), fc, 2.2 * u)
		ci.draw_line(Vector2(x0 + w - 2.0, y0 + 2.0), Vector2(x0 + w - 2.0, y0 + cl), fc, 2.2 * u)
		ci.draw_line(Vector2(x0 + 2.0, y0 + h - 2.0), Vector2(x0 + cl, y0 + h - 2.0), fc, 2.2 * u)
		ci.draw_line(Vector2(x0 + 2.0, y0 + h - 2.0), Vector2(x0 + 2.0, y0 + h - cl), fc, 2.2 * u)
		ci.draw_line(Vector2(x0 + w - 2.0, y0 + h - 2.0), Vector2(x0 + w - cl, y0 + h - 2.0), fc, 2.2 * u)
		ci.draw_line(Vector2(x0 + w - 2.0, y0 + h - 2.0), Vector2(x0 + w - 2.0, y0 + h - cl), fc, 2.2 * u)


static func _get_palette(col_key: String, h_val: int) -> Dictionary:
	var shift: float = (float(h_val % 11) - 5.0) * 0.014
	match col_key:
		"RED", "IRONCLAD":
			return {
				"top": Color(0.26 + shift, 0.07, 0.08),
				"bot": Color(0.11, 0.03, 0.04),
				"accent": Color(0.95, 0.34, 0.22),
				"glow": Color(1.0, 0.62, 0.28)
			}
		"GREEN", "SILENT":
			return {
				"top": Color(0.06, 0.22 + shift, 0.14),
				"bot": Color(0.03, 0.09, 0.07),
				"accent": Color(0.34, 0.88, 0.44),
				"glow": Color(0.66, 0.98, 0.46)
			}
		"BLUE", "DEFECT":
			return {
				"top": Color(0.06, 0.18, 0.30 + shift),
				"bot": Color(0.03, 0.07, 0.14),
				"accent": Color(0.32, 0.84, 1.0),
				"glow": Color(0.68, 0.96, 1.0)
			}
		"PURPLE", "WATCHER":
			return {
				"top": Color(0.24 + shift, 0.09, 0.30),
				"bot": Color(0.09, 0.03, 0.14),
				"accent": Color(0.86, 0.44, 0.98),
				"glow": Color(1.0, 0.84, 0.38)
			}
		"CURSE":
			return {
				"top": Color(0.12, 0.05, 0.16),
				"bot": Color(0.03, 0.01, 0.05),
				"accent": Color(0.58, 0.22, 0.72),
				"glow": Color(0.76, 0.32, 0.64)
			}
		"STATUS":
			return {
				"top": Color(0.20, 0.18, 0.17),
				"bot": Color(0.08, 0.07, 0.08),
				"accent": Color(0.76, 0.56, 0.44),
				"glow": Color(0.86, 0.78, 0.68)
			}
		_:
			# COLORLESS
			return {
				"top": Color(0.22, 0.22, 0.26 + shift),
				"bot": Color(0.09, 0.09, 0.12),
				"accent": Color(0.88, 0.86, 0.80),
				"glow": Color(0.98, 0.88, 0.56)
			}


static func _resolve_motif(id: String, type_key: String, h_val: int) -> String:
	# 状态与诅咒卡优先精确匹配
	if "burn" in id or "immolate" in id or "fiend_fire" in id or "searing" in id or "combust" in id:
		return "inferno" if ("immolate" in id or "fiend" in id or "searing" in id) else "status_burn"
	if "slimed" in id or "slime" in id:
		return "status_slime"
	if "wound" in id or "hemokinesis" in id or "rupture" in id or "bloodletting" in id or "lacerate" in id:
		return "wound_blood"
	if "void" in id:
		return "status_void"
	if "dazed" in id or "confused" in id or "dizzy" in id:
		return "status_dazed"
	if type_key == "CURSE" or "bane" in id or "curse" in id or "shame" in id or "doubt" in id or "regret" in id or "writhe" in id or "pain" in id or "decay" in id or "parasite" in id or "normality" in id or "injury" in id or "clumsy" in id:
		if "writhe" in id or "shame" in id or "normality" in id:
			return "curse_chains"
		if "parasite" in id or "decay" in id:
			return "curse_thorns"
		if "bell" in id:
			return "bell"
		return "curse_skull"

	# 铁甲战士 / 战士类
	if "demon_form" in id or "berserk" in id or "infernal" in id:
		return "demon_horns"
	if "bash" in id or "bludgeon" in id or "headbutt" in id or "carnage" in id or "uppercut" in id or "dropkick" in id:
		return "hammer"
	if "whirlwind" in id or "cleave" in id or "sweep" in id or "reaper" in id:
		return "whirl_slash"
	if "heavy_blade" in id or "perfected" in id or "smite" in id or "ragnarok" in id or "sword_boomerang" in id or "sunder" in id or "glass_knife" in id or "grand_finale" in id:
		return "greatsword"
	if "body_slam" in id or "juggernaut" in id or "rampage" in id:
		return "ram_shield"
	if "flame_barrier" in id or "fire_breathing" in id:
		return "flame_shield"
	if "barricade" in id or "entrench" in id or "impervious" in id or "metallicize" in id or "fortress" in id:
		return "fortress"
	if "ghostly" in id or "wraith" in id or "intangible" in id or "apparition" in id or "nightmare" in id:
		return "ghost_cloak"
	if "inflame" in id or "flex" in id or "limit_break" in id or "spot_weakness" in id:
		return "muscle_power"
	if "feed" in id or "bite" in id or "choke" in id or "predator" in id:
		return "jaws"
	if "offering" in id or "burning_blood" in id or "blood_for_blood" in id or "brutality" in id or "reaper" in id:
		return "blood_drop"
	if "iron_wave" in id or "dash" in id or "wallop" in id:
		return "sword_shield"
	if "corruption" in id or "dark_embrace" in id or "feel_no_pain" in id or "exhume" in id or "sever_soul" in id or "true_grit" in id:
		return "dark_wings"
	if "shockwave" in id or "intimidate" in id or "disarm" in id or "thunderclap" in id or "terror" in id or "malaise" in id:
		return "skull_debuff"
	if "shrug" in id or "defend" in id or "armaments" in id or "power_through" in id or "second_wind" in id or "safety" in id or "survivor" in id or "protect" in id or "vigilance" in id or "halt" in id:
		return "shield"
	if "pommel" in id or "twin_strike" in id or "anger" in id or "double_tap" in id or "pummel" in id or "flurry" in id or "tantrum" in id or "bowling" in id:
		return "twin_slash"
	if "battle_trance" in id or "warcry" in id or "evolve" in id or "sentinel" in id or "seeing_red" in id:
		return "war_shout"

	# 静默猎手 / 毒 / 匕首 / 敏捷类
	if "poison" in id or "flask" in id or "catalyst" in id or "bane" in id or "envenom" in id or "crippling" in id:
		return "poison_flask"
	if "fumes" in id or "corpse_explosion" in id or "choke" in id:
		return "poison_cloud"
	if "shiv" in id or "blade_dance" in id or "infinite_blades" in id or "storm_of_steel" in id or "accuracy" in id or "finisher" in id or "dying" in id or "flechette" in id or "skewer" in id or "dagger" in id or "eviscerate" in id or "riddle" in id or "thousand_cuts" in id or "die_die_die" in id or "slice" in id or "quick_slash" in id or "neutralize" in id or "sucker" in id or "backstab" in id or "heel_hook" in id or "masterful" in id:
		return "daggers_fan" if ("dance" in id or "storm" in id or "infinite" in id or "fan" in id or "flechette" in id or "die" in id or "thousand" in id) else "dagger"
	if "cloak" in id or "blur" in id or "dodge" in id or "backflip" in id or "escape_plan" in id or "piercing_wail" in id or "smoke" in id or "after_image" in id:
		return "cloak_smoke"
	if "footwork" in id or "acrobatics" in id or "expertise" in id or "reflex" in id or "tactician" in id or "outmaneuver" in id or "burst" in id or "bullet_time" in id:
		return "winged_boot"
	if "alchemize" in id or "adrenaline" in id or "panacea" in id or "purity" in id or "elixir" in id:
		return "potion_vial"
	if "caltrops" in id:
		return "caltrops"
	if "prepared" in id or "well_laid" in id or "calculated" in id or "tools" in id or "concentrate" in id or "setup" in id or "scrawl" in id or "strategy" in id or "secret" in id or "discovery" in id or "study" in id or "establishment" in id:
		return "scroll"
	if "unload" in id or "sneaky" in id or "all_out" in id or "phantasmal" in id:
		return "twin_slash"

	# 故障机器人 / 充能球 / 机械类
	if "lightning" in id or "zap" in id or "thunder" in id or "tempest" in id or "electrodynamics" in id or "storm" in id or "static" in id:
		return "orb_lightning"
	if "frost" in id or "cold_snap" in id or "coolheaded" in id or "glacier" in id or "blizzard" in id or "chill" in id:
		return "orb_frost"
	if "darkness" in id or "doom_and_gloom" in id or "recursion" in id:
		return "orb_dark"
	if "plasma" in id or "fusion" in id or "meteor" in id or "hyperbeam" in id or "multi_cast" in id or "dualcast" in id or "fission" in id:
		return "meteor" if "meteor" in id else "orb_plasma"
	if "capacitor" in id or "defragment" in id or "consume" in id or "loop" in id or "heatsinks" in id or "reboot" in id or "turbo" in id or "overclock" in id or "aggregate" in id or "recycle" in id or "compile" in id or "machine" in id or "creative" in id or "repair" in id or "auto_shields" in id or "charge_battery" in id or "steam" in id or "leap" in id or "reinforced" in id or "genetic" in id or "equilibrium" in id or "hologram" in id or "reprogram" in id or "biased" in id or "core_surge" in id or "amplify" in id or "skim" in id or "seek" in id or "echo" in id or "buffer" in id or "stack" in id:
		return "echo_prism" if ("echo" in id or "hologram" in id or "amplify" in id or "seek" in id) else "gear_core"
	if "claw" in id or "scrape" in id or "rip_and_tear" in id or "go_for_the_eyes" in id:
		return "claw_marks"
	if "beam" in id or "sweeping" in id or "barrage" in id or "ftl" in id or "streamline" in id or "bullseye" in id or "lock_on" in id or "melter" in id or "compile_driver" in id or "rebound" in id:
		return "laser_beam"

	# 观者 / 姿态 / 莲花 / 慧眼 / 神格
	if "tranquility" in id or "inner_peace" in id or "meditate" in id or "like_water" in id or "fear_no_evil" in id or "nirvana" in id or "sanctity" in id or "spirit_shield" in id or "perseverance" in id or "empty" in id:
		return "lotus_calm"
	if "eruption" in id or "crescendo" in id or "indignation" in id or "simmering" in id or "rushdown" in id or "wrath" in id or "conclude" in id or "carve_reality" in id or "reach_heaven" in id or "wreath" in id:
		return "wrath_flame"
	if "divinity" in id or "blasphemy" in id or "brilliance" in id or "worship" in id or "devotion" in id or "pray" in id or "prostrate" in id or "deva" in id or "deus" in id or "apotheosis" in id or "vault" in id or "omniscience" in id or "wish" in id or "alpha" in id or "beta" in id or "omega" in id:
		return "divinity_sun"
	if "third_eye" in id or "foresight" in id or "cut_through" in id or "just_lucky" in id or "weave" in id or "evaluate" in id or "insight" in id or "nirvana" in id or "pressure" in id or "judgment" in id or "mind_blast" in id or "foreign" in id:
		return "foresight_eye"
	if "miracle" in id or "collect" in id or "master_reality" in id or "fasting" in id or "swivel" in id or "wave_of_the_hand" in id or "talk_to_the_hand" in id or "hand_of_greed" in id:
		return "greed_gold" if "greed" in id else "chalice_miracle"
	if "crush_joints" in id or "sash_whip" in id or "follow_up" in id or "flying_sleeves" in id or "consecrate" in id or "sands_of_time" in id or "signature_move" in id or "wheel_kick" in id or "windmill" in id or "lesson_learned" in id or "expunger" in id:
		return "staff_strike" if ("staff" in id or "lesson" in id or "windmill" in id) else "fist_aura"

	# 通用无色卡与兜底
	if "strike" in id:
		return "sword_slash"
	if "gold" in id or "greed" in id or "transmutation" in id:
		return "greed_gold"
	if "bandage" in id or "heal" in id or "good_instincts" in id:
		return "heal_cross"
	if "bomb" in id:
		return "bomb"
	if "magnetism" in id or "mayhem" in id or "sadistic" in id or "panache" in id:
		return "star_burst"
	if "dramatic" in id or "flash_of_steel" in id or "swift_strike" in id or "finesse" in id:
		return "dagger"
	if "blind" in id or "trip" in id or "dark_shackles" in id:
		return "curse_chains"

	# 按类型 + 职业哈希兜底，丰富多变
	if type_key == "ATTACK":
		var pool: PackedStringArray = PackedStringArray(["sword_slash", "twin_slash", "greatsword", "whirl_slash", "hammer", "claw_marks"])
		return pool[h_val % pool.size()]
	if type_key == "SKILL":
		var pool: PackedStringArray = PackedStringArray(["shield", "cloak_smoke", "scroll", "potion_vial", "lotus_calm", "chalice_miracle"])
		return pool[h_val % pool.size()]
	if type_key == "POWER":
		var pool: PackedStringArray = PackedStringArray(["divinity_sun", "gear_core", "foresight_eye", "star_burst", "echo_prism", "demon_horns"])
		return pool[h_val % pool.size()]
	return "star_burst"


static func _draw_motif(ci: CanvasItem, c: Vector2, u: float, motif: String, accent: Color, glow: Color, col_key: String, h_val: int) -> void:
	var ink: Color = Color(0.06, 0.04, 0.08)
	var steel: Color = Color(0.86, 0.90, 0.96)
	var gold: Color = Color(0.98, 0.80, 0.28)
	var flip: float = -1.0 if (h_val % 5 == 0) else 1.0

	match motif:
		"sword_slash":
			# 经典斜斩剑光 + 钢剑
			ci.draw_arc(c + Vector2(-8.0 * flip, 18.0) * u, 52.0 * u, -PI * 0.85, -PI * 0.12, 22, Color(glow.r, glow.g, glow.b, 0.65), 11.0 * u, true)
			ci.draw_arc(c + Vector2(-8.0 * flip, 18.0) * u, 52.0 * u, -PI * 0.82, -PI * 0.16, 20, Color.WHITE, 3.5 * u, true)
			_draw_blade(ci, c, 46.0 * u, -0.68 * flip, steel, gold, 8.5 * u)
		"twin_slash":
			ci.draw_arc(c + Vector2(-14, 16) * u, 44.0 * u, -PI * 0.9, -PI * 0.2, 18, Color(accent.r, accent.g, accent.b, 0.72), 8.0 * u, true)
			ci.draw_arc(c + Vector2(14, 16) * u, 44.0 * u, -PI * 0.8, -PI * 0.1, 18, Color(glow.r, glow.g, glow.b, 0.72), 8.0 * u, true)
			_draw_blade(ci, c + Vector2(-12, 2) * u, 40.0 * u, -0.72, steel, gold, 6.5 * u)
			_draw_blade(ci, c + Vector2(12, 2) * u, 40.0 * u, 0.72, steel.lightened(0.08), gold, 6.5 * u)
		"greatsword":
			ci.draw_circle(c, 34.0 * u, Color(glow.r, glow.g, glow.b, 0.22))
			_draw_blade(ci, c, 54.0 * u, -0.42 * flip, accent.lerp(steel, 0.55), gold, 13.0 * u)
			for i: int in range(4):
				var a: float = float(i) * PI * 0.5 + 0.4
				ci.draw_line(c + Vector2(cos(a), sin(a)) * 28.0 * u, c + Vector2(cos(a), sin(a)) * 48.0 * u, glow, 2.5 * u)
		"whirl_slash":
			for k: int in range(3):
				var a0: float = float(k) * (TAU / 3.0)
				ci.draw_arc(c, (26.0 + float(k) * 10.0) * u, a0, a0 + PI * 0.95, 22, accent.lerp(Color.WHITE, float(k) * 0.2), (8.5 - float(k) * 1.5) * u, true)
			ci.draw_circle(c, 11.0 * u, Color(1.0, 0.96, 0.86, 0.9))
		"hammer":
			# 重锤 + 地面冲击波
			ci.draw_arc(c + Vector2(0, 34) * u, 44.0 * u, PI * 1.05, PI * 1.95, 18, Color(glow.r, glow.g, glow.b, 0.65), 4.0 * u, true)
			var rot: float = -0.52 * flip
			ci.draw_line(c + Vector2(0, 42).rotated(rot) * u, c + Vector2(0, -34).rotated(rot) * u, Color(0.46, 0.28, 0.14), 8.0 * u)
			var head: PackedVector2Array = PackedVector2Array([
				c + Vector2(-28, -40).rotated(rot) * u, c + Vector2(28, -40).rotated(rot) * u,
				c + Vector2(32, -14).rotated(rot) * u, c + Vector2(-32, -14).rotated(rot) * u
			])
			ci.draw_colored_polygon(head, Color(0.54, 0.56, 0.64))
			ci.draw_line(head[0], head[1], Color(0.92, 0.94, 1.0), 3.0 * u)
			_outline(ci, head, ink, 2.2 * u)
		"shield":
			var sc: Color = Color(0.36, 0.68, 0.96) if col_key != "RED" else Color(0.66, 0.72, 0.80)
			_draw_ornate_shield(ci, c, 42.0 * u, sc, gold)
		"ram_shield":
			for i: int in range(3):
				ci.draw_line(c + Vector2(-62, -20 + i * 20) * u, c + Vector2(-26, -20 + i * 20) * u, glow, 4.0 * u)
			_draw_ornate_shield(ci, c + Vector2(12, 0) * u, 40.0 * u, accent, gold)
		"flame_shield":
			for i: int in range(10):
				var a: float = TAU * (float(i) / 10.0)
				var d: Vector2 = Vector2(cos(a), sin(a))
				var p: Vector2 = Vector2(-d.y, d.x)
				ci.draw_colored_polygon(PackedVector2Array([c + d * 32.0 * u - p * 8.0 * u, c + d * 54.0 * u, c + d * 32.0 * u + p * 8.0 * u]), Color(1.0, 0.44, 0.10))
			_draw_ornate_shield(ci, c, 34.0 * u, Color(0.84, 0.32, 0.16), gold)
		"sword_shield":
			_draw_ornate_shield(ci, c + Vector2(-18, 4) * u, 33.0 * u, Color(0.46, 0.76, 0.98), gold)
			_draw_blade(ci, c + Vector2(18, -2) * u, 42.0 * u, -0.58, steel, gold, 8.0 * u)
		"fortress":
			var wall: PackedVector2Array = PackedVector2Array([
				c + Vector2(-52, 42) * u, c + Vector2(-52, -32) * u, c + Vector2(-28, -32) * u, c + Vector2(-28, -14) * u,
				c + Vector2(-12, -14) * u, c + Vector2(-12, -38) * u, c + Vector2(12, -38) * u, c + Vector2(12, -14) * u,
				c + Vector2(28, -14) * u, c + Vector2(28, -32) * u, c + Vector2(52, -32) * u, c + Vector2(52, 42) * u
			])
			ci.draw_colored_polygon(wall, Color(0.56, 0.60, 0.68))
			_outline(ci, wall, ink, 2.5 * u)
			ci.draw_rect(Rect2(c.x - 14.0 * u, c.y + 8.0 * u, 28.0 * u, 34.0 * u), Color(0.18, 0.14, 0.14))
			ci.draw_line(c + Vector2(-52, 2) * u, c + Vector2(52, 2) * u, gold, 2.6 * u)
		"inferno", "wrath_flame":
			var fc1: Color = Color(0.96, 0.24, 0.08) if motif == "inferno" else Color(0.98, 0.18, 0.34)
			var fc2: Color = Color(1.0, 0.72, 0.18)
			_draw_flame(ci, c + Vector2(-24, 40) * u, 24.0 * u, 68.0 * u, fc1.darkened(0.1), fc2)
			_draw_flame(ci, c + Vector2(24, 40) * u, 24.0 * u, 64.0 * u, fc1.darkened(0.1), fc2)
			_draw_flame(ci, c + Vector2(0, 44) * u, 36.0 * u, 92.0 * u, fc1, Color(1.0, 0.94, 0.62))
		"demon_horns":
			for side: int in [-1, 1]:
				var s: float = float(side)
				var horn: PackedVector2Array = PackedVector2Array([
					c + Vector2(s * 14, 24) * u, c + Vector2(s * 34, -8) * u,
					c + Vector2(s * 62, -46) * u, c + Vector2(s * 54, -22) * u,
					c + Vector2(s * 34, 34) * u
				])
				ci.draw_colored_polygon(horn, Color(0.88, 0.18, 0.16))
				_outline(ci, horn, ink, 2.0 * u)
			ci.draw_circle(c + Vector2(0, 14) * u, 26.0 * u, Color(0.22, 0.05, 0.07))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-18, 4) * u, c + Vector2(-4, 12) * u, c + Vector2(-14, 16) * u]), Color(1.0, 0.88, 0.22))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(18, 4) * u, c + Vector2(4, 12) * u, c + Vector2(14, 16) * u]), Color(1.0, 0.88, 0.22))
		"muscle_power":
			for i: int in range(8):
				var a: float = TAU * (float(i) / 8.0)
				ci.draw_line(c + Vector2(cos(a), sin(a)) * 30.0 * u, c + Vector2(cos(a), sin(a)) * 52.0 * u, Color(1.0, 0.72, 0.24, 0.65), 3.0 * u)
			var arm: PackedVector2Array = PackedVector2Array([
				c + Vector2(-42, 34) * u, c + Vector2(-40, -6) * u, c + Vector2(-12, -38) * u,
				c + Vector2(8, -28) * u, c + Vector2(-4, -2) * u, c + Vector2(28, -22) * u,
				c + Vector2(48, 4) * u, c + Vector2(32, 36) * u
			])
			ci.draw_colored_polygon(arm, Color(0.96, 0.36, 0.24))
			_outline(ci, arm, ink, 2.5 * u)
		"skull_debuff", "curse_skull":
			var bc: Color = Color(0.88, 0.82, 0.94) if motif == "curse_skull" else Color(0.94, 0.86, 0.74)
			var ec: Color = Color(0.76, 0.16, 0.98) if motif == "curse_skull" else Color(0.96, 0.22, 0.18)
			ci.draw_circle(c + Vector2(0, -10) * u, 30.0 * u, bc)
			ci.draw_rect(Rect2(c.x - 19.0 * u, c.y + 8.0 * u, 38.0 * u, 26.0 * u), bc)
			ci.draw_circle(c + Vector2(-12, -8) * u, 8.5 * u, ink)
			ci.draw_circle(c + Vector2(12, -8) * u, 8.5 * u, ink)
			ci.draw_circle(c + Vector2(-12, -8) * u, 4.0 * u, ec)
			ci.draw_circle(c + Vector2(12, -8) * u, 4.0 * u, ec)
			for t: int in range(-1, 2):
				ci.draw_line(c + Vector2(float(t) * 8.0, 18.0) * u, c + Vector2(float(t) * 8.0, 34.0) * u, ink, 2.2 * u)
		"blood_drop":
			_draw_flame(ci, c + Vector2(0, 40) * u, 32.0 * u, 74.0 * u, Color(1.0, 0.45, 0.14, 0.65), Color(1.0, 0.82, 0.28, 0.6))
			var drop: PackedVector2Array = PackedVector2Array([c + Vector2(0, -38) * u])
			for i: int in range(16):
				var a: float = lerpf(-0.4, PI + 0.4, float(i) / 15.0)
				drop.append(c + Vector2(cos(a) * 26.0, 12.0 + sin(a) * 26.0) * u)
			ci.draw_colored_polygon(drop, Color(0.86, 0.10, 0.14))
			_outline(ci, drop, ink, 2.2 * u)
			ci.draw_circle(c + Vector2(-9, 8) * u, 6.0 * u, Color(1.0, 0.72, 0.68, 0.8))
		"jaws":
			for row: int in [-1, 1]:
				var ry: float = c.y + float(row) * 26.0 * u
				var jaw: PackedVector2Array = PackedVector2Array([
					Vector2(c.x - 52.0 * u, ry), Vector2(c.x + 52.0 * u, ry),
					Vector2(c.x + 38.0 * u, ry + float(row) * 18.0 * u), Vector2(c.x - 38.0 * u, ry + float(row) * 18.0 * u)
				])
				ci.draw_colored_polygon(jaw, Color(0.64, 0.14, 0.18))
				for t: int in range(-3, 4):
					var tx: float = c.x + float(t) * 13.0 * u
					var fang: PackedVector2Array = PackedVector2Array([
						Vector2(tx - 5.5 * u, ry), Vector2(tx + 5.5 * u, ry),
						Vector2(tx, ry - float(row) * (18.0 if absi(t) == 2 else 12.0) * u)
					])
					ci.draw_colored_polygon(fang, Color(0.96, 0.94, 0.86))
		"dark_wings":
			for side: int in [-1, 1]:
				var s: float = float(side)
				var wing: PackedVector2Array = PackedVector2Array([
					c + Vector2(0, 16) * u, c + Vector2(s * 68, -36) * u,
					c + Vector2(s * 54, 4) * u, c + Vector2(s * 60, 28) * u,
					c + Vector2(s * 24, 34) * u
				])
				ci.draw_colored_polygon(wing, Color(0.36, 0.12, 0.48))
				_outline(ci, wing, Color(0.84, 0.42, 1.0), 2.0 * u)
			ci.draw_circle(c, 16.0 * u, Color(0.92, 0.62, 1.0))
			ci.draw_circle(c, 9.0 * u, ink)
		"war_shout":
			for r_i: int in range(3):
				ci.draw_arc(c + Vector2(-24, 0) * u, (24.0 + float(r_i) * 18.0) * u, -0.78, 0.78, 16, accent.lerp(glow, float(r_i) * 0.35), (6.0 - float(r_i) * 1.2) * u, true)
			ci.draw_circle(c + Vector2(-34, 0) * u, 16.0 * u, accent)
		"poison_flask":
			var body: PackedVector2Array = PackedVector2Array([
				c + Vector2(-10, -24) * u, c + Vector2(10, -24) * u,
				c + Vector2(34, 28) * u, c + Vector2(22, 40) * u,
				c + Vector2(-22, 40) * u, c + Vector2(-34, 28) * u
			])
			ci.draw_colored_polygon(body, Color(0.12, 0.22, 0.16))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-22, 2) * u, c + Vector2(22, 2) * u, body[2], body[3], body[4], body[5]]), Color(0.38, 0.96, 0.24))
			_outline(ci, body, Color(0.82, 0.98, 0.88), 2.4 * u)
			ci.draw_rect(Rect2(c.x - 10.0 * u, c.y - 40.0 * u, 20.0 * u, 16.0 * u), Color(0.62, 0.44, 0.24))
			ci.draw_circle(c + Vector2(-10, -44) * u, 6.0 * u, Color(0.56, 1.0, 0.34, 0.72))
			ci.draw_circle(c + Vector2(14, -36) * u, 4.5 * u, Color(0.56, 1.0, 0.34, 0.65))
		"poison_cloud":
			var puffs: Array[Vector3] = [
				Vector3(-30, 12, 26), Vector3(30, 14, 24), Vector3(0, -10, 32),
				Vector3(-18, -14, 20), Vector3(20, -12, 22), Vector3(0, 18, 22)
			]
			for pf: Vector3 in puffs:
				ci.draw_circle(c + Vector2(pf.x, pf.y) * u, pf.z * u, Color(0.24, 0.78, 0.24, 0.78))
				ci.draw_circle(c + Vector2(pf.x - 4, pf.y - 4) * u, pf.z * 0.55 * u, Color(0.58, 0.98, 0.34, 0.55))
		"dagger":
			_draw_blade(ci, c, 44.0 * u, -0.86 * flip, Color(0.84, 0.96, 0.90), Color(0.28, 0.62, 0.38), 6.0 * u)
			ci.draw_arc(c, 34.0 * u, -2.2, -0.6, 14, Color(0.46, 0.98, 0.58, 0.72), 4.0 * u, true)
		"daggers_fan":
			for k: int in range(-2, 3):
				var ang: float = float(k) * 0.34
				_draw_blade(ci, c + Vector2(float(k) * 14.0, absf(float(k)) * 5.0) * u, 34.0 * u, ang, steel, Color(0.32, 0.72, 0.44), 4.6 * u)
		"cloak_smoke":
			for i: int in range(5):
				ci.draw_circle(c + Vector2((float(i) - 2.0) * 22.0, 22.0 + sin(float(i)) * 8.0) * u, 22.0 * u, Color(0.26, 0.38, 0.34, 0.55))
			var cloak: PackedVector2Array = PackedVector2Array([
				c + Vector2(0, -40) * u, c + Vector2(36, 36) * u,
				c + Vector2(10, 26) * u, c + Vector2(-12, 38) * u, c + Vector2(-38, 32) * u
			])
			ci.draw_colored_polygon(cloak, Color(0.14, 0.40, 0.28))
			_outline(ci, cloak, Color(0.54, 0.92, 0.68), 2.2 * u)
			ci.draw_circle(c + Vector2(0, -20) * u, 11.0 * u, ink)
			ci.draw_circle(c + Vector2(-4, -20) * u, 2.2 * u, Color(0.76, 1.0, 0.58))
			ci.draw_circle(c + Vector2(4, -20) * u, 2.2 * u, Color(0.76, 1.0, 0.58))
		"ghost_cloak":
			var g: PackedVector2Array = PackedVector2Array([
				c + Vector2(-30, 38) * u, c + Vector2(-28, -10) * u, c + Vector2(0, -44) * u,
				c + Vector2(28, -10) * u, c + Vector2(30, 38) * u, c + Vector2(12, 22) * u,
				c + Vector2(0, 38) * u, c + Vector2(-12, 22) * u
			])
			ci.draw_colored_polygon(g, Color(0.76, 0.94, 0.98, 0.72))
			_outline(ci, g, Color.WHITE, 2.0 * u)
		"winged_boot":
			var wing: PackedVector2Array = PackedVector2Array([
				c + Vector2(-44, 24) * u, c + Vector2(-20, -32) * u,
				c + Vector2(46, -38) * u, c + Vector2(28, -4) * u,
				c + Vector2(38, 12) * u, c + Vector2(8, 28) * u
			])
			ci.draw_colored_polygon(wing, accent)
			ci.draw_line(c + Vector2(-38, 20) * u, c + Vector2(38, -32) * u, Color.WHITE, 2.6 * u)
		"caltrops":
			for off: Vector2 in [Vector2(-32, 16), Vector2(0, -14), Vector2(32, 18)]:
				var p: Vector2 = c + off * u
				for k: int in range(3):
					var a: float = -PI * 0.5 + TAU * (float(k) / 3.0)
					ci.draw_line(p, p + Vector2(cos(a), sin(a)) * 18.0 * u, steel, 4.0 * u)
				ci.draw_circle(p, 5.0 * u, Color(0.45, 0.52, 0.58))
		"orb_lightning":
			ci.draw_circle(c, 32.0 * u, Color(0.22, 0.56, 0.78))
			ci.draw_circle(c, 24.0 * u, Color(0.98, 0.90, 0.30))
			for k: int in range(4):
				var a: float = float(k) * PI * 0.5 + 0.35
				var d: Vector2 = Vector2(cos(a), sin(a))
				var p: Vector2 = Vector2(-d.y, d.x)
				ci.draw_polyline(PackedVector2Array([c + d * 24.0 * u, c + d * 40.0 * u + p * 8.0 * u, c + d * 56.0 * u - p * 4.0 * u]), Color(0.62, 0.98, 1.0), 3.0 * u, true)
			var bolt: PackedVector2Array = PackedVector2Array([
				c + Vector2(6, -24) * u, c + Vector2(-14, 2) * u, c + Vector2(0, 2) * u,
				c + Vector2(-8, 24) * u, c + Vector2(14, -4) * u, c + Vector2(1, -4) * u
			])
			ci.draw_colored_polygon(bolt, Color.WHITE)
		"orb_frost":
			var outer: PackedVector2Array = _poly(c, 38.0 * u, 6, -PI * 0.5)
			ci.draw_colored_polygon(outer, Color(0.32, 0.78, 0.98))
			ci.draw_colored_polygon(_poly(c, 22.0 * u, 6, 0.0), Color(0.84, 0.98, 1.0))
			_outline(ci, outer, Color.WHITE, 2.5 * u)
			for k: int in range(6):
				var a: float = float(k) * (TAU / 6.0)
				ci.draw_line(c, c + Vector2(cos(a), sin(a)) * 46.0 * u, Color(0.88, 0.99, 1.0, 0.72), 2.0 * u)
		"orb_dark":
			ci.draw_circle(c, 40.0 * u, Color(0.46, 0.14, 0.76, 0.45))
			ci.draw_circle(c, 30.0 * u, Color(0.24, 0.06, 0.42))
			ci.draw_circle(c, 19.0 * u, Color(0.04, 0.01, 0.08))
			for k: int in range(3):
				var a: float = float(k) * (TAU / 3.0)
				ci.draw_arc(c, 26.0 * u, a, a + 1.4, 14, Color(0.88, 0.52, 1.0), 3.6 * u, true)
		"orb_plasma":
			ci.draw_circle(c, 38.0 * u, Color(0.18, 0.84, 0.92, 0.42))
			ci.draw_circle(c, 28.0 * u, Color(0.22, 0.88, 0.96))
			ci.draw_circle(c, 18.0 * u, Color(1.0, 0.62, 0.24))
			ci.draw_circle(c, 9.0 * u, Color(1.0, 0.98, 0.88))
			ci.draw_arc(c, 42.0 * u, 0.0, TAU, 32, Color(0.76, 1.0, 0.98, 0.7), 2.0 * u, true)
		"meteor":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(68, -46) * u, c + Vector2(4, -18) * u, c + Vector2(22, 10) * u]), Color(1.0, 0.46, 0.12, 0.72))
			ci.draw_circle(c + Vector2(-10, 12) * u, 28.0 * u, Color(1.0, 0.56, 0.16))
			ci.draw_circle(c + Vector2(-10, 12) * u, 20.0 * u, Color(0.32, 0.22, 0.24))
			ci.draw_arc(c + Vector2(-10, 12) * u, 22.0 * u, 0.8, 3.6, 16, Color(1.0, 0.92, 0.44), 4.0 * u, true)
		"gear_core":
			ci.draw_circle(c, 28.0 * u, Color(0.74, 0.54, 0.28))
			for i: int in range(8):
				var a: float = TAU * (float(i) / 8.0)
				ci.draw_line(c + Vector2(cos(a), sin(a)) * 24.0 * u, c + Vector2(cos(a), sin(a)) * 40.0 * u, Color(0.84, 0.64, 0.34), 8.5 * u)
			ci.draw_circle(c, 18.0 * u, Color(0.08, 0.16, 0.26))
			ci.draw_circle(c, 11.0 * u, accent)
			ci.draw_circle(c, 5.0 * u, Color.WHITE)
		"echo_prism":
			for k: int in range(3):
				var off: float = float(k - 1) * 14.0 * u
				var tri: PackedVector2Array = _poly(c + Vector2(off, 0.0), (36.0 - absf(float(k - 1)) * 6.0) * u, 3, -PI * 0.5)
				_outline(ci, tri, Color(accent.r, accent.g, accent.b, 0.95 - absf(float(k - 1)) * 0.38), 3.0 * u)
			ci.draw_circle(c, 9.0 * u, Color.WHITE)
		"claw_marks":
			for k: int in range(-1, 2):
				var oy: float = float(k) * 16.0 * u
				var pts: PackedVector2Array = PackedVector2Array([
					c + Vector2(-48.0 * u, oy - 22.0 * u),
					c + Vector2(0.0, oy - 2.0 * u),
					c + Vector2(48.0 * u, oy + 24.0 * u)
				])
				ci.draw_polyline(pts, accent, 8.0 * u, true)
				ci.draw_polyline(pts, Color.WHITE, 2.8 * u, true)
		"laser_beam":
			ci.draw_line(c + Vector2(-78, 12) * u, c + Vector2(78, -12) * u, Color(accent.r, accent.g, accent.b, 0.45), 24.0 * u)
			ci.draw_line(c + Vector2(-78, 12) * u, c + Vector2(78, -12) * u, accent, 12.0 * u)
			ci.draw_line(c + Vector2(-78, 12) * u, c + Vector2(78, -12) * u, Color.WHITE, 4.5 * u)
			ci.draw_circle(c + Vector2(-46, 7) * u, 16.0 * u, Color.WHITE)
		"lotus_calm":
			var angles: PackedFloat32Array = PackedFloat32Array([-0.96, -0.48, 0.0, 0.48, 0.96])
			var base: Vector2 = c + Vector2(0, 26) * u
			for i: int in range(5):
				var a: float = angles[i]
				var l: float = (62.0 if i == 2 else (52.0 if i == 1 or i == 3 else 42.0)) * u
				var pc: Color = Color(0.46, 0.88, 1.0) if (i % 2 == 0) else Color(0.76, 0.62, 1.0)
				var pt: PackedVector2Array = PackedVector2Array([
					base, base + Vector2(-14.0 * u, -l * 0.5).rotated(a),
					base + Vector2(0.0, -l).rotated(a), base + Vector2(14.0 * u, -l * 0.5).rotated(a)
				])
				ci.draw_colored_polygon(pt, pc)
				_outline(ci, pt, Color(0.92, 0.98, 1.0, 0.7), 1.6 * u)
			ci.draw_line(c + Vector2(-58, 30) * u, c + Vector2(58, 30) * u, Color(0.56, 0.92, 1.0, 0.55), 2.5 * u)
		"divinity_sun":
			for i: int in range(12):
				var a: float = TAU * (float(i) / 12.0)
				var len_r: float = (52.0 if i % 2 == 0 else 36.0) * u
				ci.draw_line(c, c + Vector2(cos(a), sin(a)) * len_r, gold, (4.0 if i % 2 == 0 else 2.2) * u)
			ci.draw_circle(c, 24.0 * u, Color(0.86, 0.42, 0.98))
			ci.draw_circle(c, 16.0 * u, gold)
			ci.draw_circle(c, 8.0 * u, Color.WHITE)
		"foresight_eye":
			var eye: PackedVector2Array = PackedVector2Array([
				c + Vector2(-56, 0) * u, c + Vector2(-22, -28) * u, c + Vector2(22, -28) * u,
				c + Vector2(56, 0) * u, c + Vector2(22, 28) * u, c + Vector2(-22, 28) * u
			])
			ci.draw_colored_polygon(eye, Color(0.96, 0.92, 1.0))
			_outline(ci, eye, gold, 3.0 * u)
			ci.draw_circle(c, 20.0 * u, Color(0.68, 0.28, 0.96))
			ci.draw_circle(c, 11.0 * u, gold)
			ci.draw_circle(c, 5.5 * u, ink)
		"chalice_miracle":
			var cup: PackedVector2Array = PackedVector2Array([
				c + Vector2(-28, -26) * u, c + Vector2(28, -26) * u,
				c + Vector2(18, 8) * u, c + Vector2(-18, 8) * u
			])
			ci.draw_colored_polygon(cup, gold)
			ci.draw_rect(Rect2(c.x - 5.0 * u, c.y + 8.0 * u, 10.0 * u, 24.0 * u), gold.darkened(0.15))
			ci.draw_rect(Rect2(c.x - 20.0 * u, c.y + 30.0 * u, 40.0 * u, 8.0 * u), gold)
			ci.draw_circle(c + Vector2(0, -34) * u, 12.0 * u, Color(1.0, 0.98, 0.82, 0.85))
		"staff_strike":
			ci.draw_line(c + Vector2(-52, 34) * u, c + Vector2(46, -30) * u, Color(0.76, 0.58, 0.26), 7.0 * u)
			ci.draw_circle(c + Vector2(46, -30) * u, 14.0 * u, gold)
			ci.draw_circle(c + Vector2(46, -30) * u, 7.0 * u, accent)
			ci.draw_arc(c, 42.0 * u, -1.8, 0.4, 18, Color(glow.r, glow.g, glow.b, 0.7), 6.0 * u, true)
		"fist_aura":
			ci.draw_arc(c, 36.0 * u, 0.0, TAU, 24, Color(glow.r, glow.g, glow.b, 0.45), 4.0 * u, true)
			ci.draw_circle(c, 22.0 * u, accent)
			for k: int in range(4):
				ci.draw_circle(c + Vector2((float(k) - 1.5) * 9.5, -16.0) * u, 6.0 * u, accent.lightened(0.25))
		"greed_gold":
			for off: Vector3 in [Vector3(-24, 14, 18), Vector3(22, 16, 17), Vector3(0, -8, 22)]:
				var p: Vector2 = c + Vector2(off.x, off.y) * u
				ci.draw_circle(p, off.z * u, gold)
				ci.draw_arc(p, off.z * 0.68 * u, 0.0, TAU, 18, Color(0.66, 0.44, 0.06), 2.0 * u, true)
		"potion_vial":
			IconDrawer.draw_potion_icon(ci, c, 74.0 * u, "vial", accent, glow, "round")
		"scroll":
			var body: Rect2 = Rect2(c.x - 32.0 * u, c.y - 30.0 * u, 64.0 * u, 60.0 * u)
			ci.draw_rect(body, Color(0.92, 0.84, 0.66))
			ci.draw_rect(Rect2(c.x - 40.0 * u, c.y - 36.0 * u, 80.0 * u, 12.0 * u), Color(0.76, 0.60, 0.36))
			ci.draw_rect(Rect2(c.x - 40.0 * u, c.y + 24.0 * u, 80.0 * u, 12.0 * u), Color(0.76, 0.60, 0.36))
			for row: int in range(3):
				var y: float = c.y + (float(row) - 1.0) * 12.0 * u
				ci.draw_line(Vector2(c.x - 20.0 * u, y), Vector2(c.x + 20.0 * u, y), Color(0.32, 0.24, 0.18), 2.6 * u)
		"heal_cross":
			ci.draw_circle(c, 34.0 * u, Color(0.22, 0.78, 0.38, 0.35))
			ci.draw_rect(Rect2(c.x - 10.0 * u, c.y - 30.0 * u, 20.0 * u, 60.0 * u), Color(0.36, 0.96, 0.52))
			ci.draw_rect(Rect2(c.x - 30.0 * u, c.y - 10.0 * u, 60.0 * u, 20.0 * u), Color(0.36, 0.96, 0.52))
		"blast_wave":
			var burst: PackedVector2Array = _star(c, 44.0 * u, 9)
			ci.draw_colored_polygon(burst, accent)
			_outline(ci, burst, Color("#ffd5a4"), 2.0 * u)
			ci.draw_colored_polygon(_star(c, 25.0 * u, 7), Color("#fff2ad"))
			for i: int in range(3):
				var start: float = TAU * float(i) / 3.0
				ci.draw_arc(c, 50.0 * u, start, start + 0.84, 10, glow, 2.5 * u, true)
		"bomb":
			ci.draw_circle(c + Vector2(0, 8) * u, 28.0 * u, Color(0.16, 0.16, 0.20))
			ci.draw_arc(c + Vector2(0, 8) * u, 28.0 * u, 0.0, TAU, 24, Color(0.42, 0.44, 0.50), 2.2 * u, true)
			ci.draw_line(c + Vector2(8, -18) * u, c + Vector2(24, -36) * u, Color(0.74, 0.58, 0.34), 3.6 * u)
			ci.draw_circle(c + Vector2(26, -38) * u, 9.0 * u, Color(1.0, 0.78, 0.22))
		"bell":
			IconDrawer.draw_relic_icon(ci, c, 74.0 * u, "calling_bell", Color(0.76, 0.52, 0.96), "bell")
		"curse_chains":
			for k: int in range(-2, 3):
				var p1: Vector2 = c + Vector2(float(k) * 20.0, float(k) * 10.0) * u
				var p2: Vector2 = c + Vector2(float(k) * 20.0, -float(k) * 10.0) * u
				ci.draw_arc(p1, 12.0 * u, 0.0, TAU, 16, Color(0.56, 0.48, 0.64), 4.5 * u, true)
				ci.draw_arc(p2, 12.0 * u, 0.0, TAU, 16, Color(0.40, 0.34, 0.48), 4.0 * u, true)
		"curse_thorns":
			var vine: PackedVector2Array = PackedVector2Array([
				c + Vector2(-66, 26) * u, c + Vector2(-28, -14) * u,
				c + Vector2(0, 14) * u, c + Vector2(30, -18) * u, c + Vector2(66, 18) * u
			])
			ci.draw_polyline(vine, Color(0.38, 0.16, 0.46), 7.0 * u, true)
			for p: Vector2 in vine:
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-4, 0) * u, p + Vector2(0, -18) * u, p + Vector2(4, 0) * u]), Color(0.84, 0.28, 0.48))
		"status_burn":
			_draw_flame(ci, c + Vector2(0, 38) * u, 30.0 * u, 78.0 * u, Color(0.96, 0.30, 0.08), Color(1.0, 0.88, 0.32))
		"status_slime":
			var sl: PackedVector2Array = PackedVector2Array([
				c + Vector2(-46, 32) * u, c + Vector2(-42, -8) * u, c + Vector2(-12, -32) * u,
				c + Vector2(22, -26) * u, c + Vector2(44, -2) * u, c + Vector2(48, 32) * u
			])
			ci.draw_colored_polygon(sl, Color(0.28, 0.80, 0.34))
			ci.draw_circle(c + Vector2(-14, -8) * u, 8.0 * u, Color(0.72, 1.0, 0.56, 0.72))
			ci.draw_circle(c + Vector2(18, 12) * u, 6.0 * u, Color(0.14, 0.44, 0.18))
		"wound_blood":
			for k: int in range(-1, 2):
				var ox: float = float(k) * 18.0 * u
				ci.draw_line(c + Vector2(ox - 12.0 * u, -34.0 * u), c + Vector2(ox + 14.0 * u, 34.0 * u), Color(0.88, 0.12, 0.16), 9.0 * u)
				ci.draw_line(c + Vector2(ox - 12.0 * u, -34.0 * u), c + Vector2(ox + 14.0 * u, 34.0 * u), Color(1.0, 0.56, 0.50), 2.5 * u)
		"status_void":
			ci.draw_circle(c, 36.0 * u, Color(0.03, 0.01, 0.06))
			ci.draw_arc(c, 36.0 * u, 0.0, TAU, 28, Color(0.56, 0.24, 0.86), 4.0 * u, true)
			ci.draw_arc(c, 22.0 * u, 0.5, 4.4, 20, Color(0.32, 0.74, 0.92, 0.65), 2.5 * u, true)
		"status_dazed":
			ci.draw_arc(c, 28.0 * u, 0.0, TAU, 24, Color(0.86, 0.78, 0.52, 0.6), 3.0 * u, true)
			for i: int in range(3):
				var a: float = -PI * 0.5 + TAU * (float(i) / 3.0)
				var sp: Vector2 = c + Vector2(cos(a), sin(a)) * 30.0 * u
				ci.draw_colored_polygon(_star(sp, 12.0 * u, 5), Color(1.0, 0.88, 0.34))
		_:
			ci.draw_colored_polygon(_star(c, 42.0 * u, 6), accent)
			ci.draw_colored_polygon(_star(c, 24.0 * u, 6), glow)
			ci.draw_circle(c, 9.0 * u, Color.WHITE)


static func _draw_blade(ci: CanvasItem, c: Vector2, half_len: float, rot: float, blade: Color, guard: Color, half_w: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array([
		c + Vector2(0.0, -half_len).rotated(rot),
		c + Vector2(half_w, -half_len * 0.58).rotated(rot),
		c + Vector2(half_w * 0.82, half_len * 0.38).rotated(rot),
		c + Vector2(-half_w * 0.82, half_len * 0.38).rotated(rot),
		c + Vector2(-half_w, -half_len * 0.58).rotated(rot)
	])
	ci.draw_colored_polygon(pts, blade)
	ci.draw_colored_polygon(PackedVector2Array([pts[0], pts[1], pts[2], c + Vector2(0.0, half_len * 0.38).rotated(rot)]), blade.lightened(0.24))
	_outline(ci, pts, Color(0.06, 0.04, 0.08), maxf(1.5, half_w * 0.22))
	ci.draw_line(c + Vector2(-half_w * 2.2, half_len * 0.38).rotated(rot), c + Vector2(half_w * 2.2, half_len * 0.38).rotated(rot), guard, maxf(2.6, half_w * 0.62))
	ci.draw_line(c + Vector2(0.0, half_len * 0.40).rotated(rot), c + Vector2(0.0, half_len * 0.86).rotated(rot), Color(0.36, 0.22, 0.12), maxf(2.4, half_w * 0.56))
	ci.draw_circle(c + Vector2(0.0, half_len * 0.90).rotated(rot), maxf(2.2, half_w * 0.52), guard)


static func _draw_ornate_shield(ci: CanvasItem, c: Vector2, r: float, fill: Color, trim: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array([
		c + Vector2(0.0, -r), c + Vector2(r * 0.86, -r * 0.62),
		c + Vector2(r * 0.74, r * 0.24), c + Vector2(0.0, r),
		c + Vector2(-r * 0.74, r * 0.24), c + Vector2(-r * 0.86, -r * 0.62)
	])
	ci.draw_colored_polygon(pts, fill)
	ci.draw_colored_polygon(PackedVector2Array([pts[0], pts[4], pts[5]]), fill.lightened(0.22))
	_outline(ci, pts, trim, maxf(2.2, r * 0.11))
	ci.draw_line(c + Vector2(0.0, -r * 0.68), c + Vector2(0.0, r * 0.68), trim, maxf(1.8, r * 0.09))
	ci.draw_line(c + Vector2(-r * 0.52, -r * 0.14), c + Vector2(r * 0.52, -r * 0.14), trim, maxf(1.8, r * 0.09))


static func _draw_flame(ci: CanvasItem, base_c: Vector2, hw: float, h: float, c_out: Color, c_in: Color) -> void:
	var outer: PackedVector2Array = PackedVector2Array([
		base_c + Vector2(-hw * 0.68, 0.0), base_c + Vector2(-hw, -h * 0.38),
		base_c + Vector2(-hw * 0.36, -h * 0.68), base_c + Vector2(0.0, -h),
		base_c + Vector2(hw * 0.42, -h * 0.62), base_c + Vector2(hw, -h * 0.34),
		base_c + Vector2(hw * 0.66, 0.0)
	])
	ci.draw_colored_polygon(outer, c_out)
	var inner: PackedVector2Array = PackedVector2Array([
		base_c + Vector2(-hw * 0.38, -h * 0.04), base_c + Vector2(-hw * 0.48, -h * 0.32),
		base_c + Vector2(0.0, -h * 0.66), base_c + Vector2(hw * 0.44, -h * 0.30),
		base_c + Vector2(hw * 0.38, -h * 0.04)
	])
	ci.draw_colored_polygon(inner, c_in)


static func _poly(c: Vector2, r: float, sides: int, rot: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(sides):
		var a: float = rot + TAU * (float(i) / float(sides))
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


static func _star(c: Vector2, r: float, tips: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(tips * 2):
		var a: float = -PI * 0.5 + TAU * (float(i) / float(tips * 2))
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.42))
	return pts


static func _outline(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
	if pts.size() < 2:
		return
	var cl: PackedVector2Array = pts.duplicate()
	cl.append(pts[0])
	ci.draw_polyline(cl, col, w, true)
