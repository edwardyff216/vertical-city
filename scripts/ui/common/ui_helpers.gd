class_name UIHelpers
extends RefCounted

## 全局共享 UI 静态工具类：
## - 关键字扫描提取（对接 DataRegistry.keywords）
## - 卡牌/遗物/针剂 BBCode 描述高亮着色
## - 职业/稀有度/遗物/针剂中文名与配色映射
## - 遗物计数器就绪/耗尽状态查询（1:1 杀戮尖塔阈值）
## - 按钮悬停/按下弹性缩放 Tween 与音效绑定（attach_button_juice）

const ElementCards = preload("res://scripts/data/element_cards.gd")

const KEYWORD_COLOR_HEX: String = "#f5d061"
const NUM_UP_HEX: String = "#6be675"
const NUM_DOWN_HEX: String = "#f26d6d"
const ENERGY_HEX: String = "#ffd166"
const MUTED_HEX: String = "#a8adb8"

const EXTRA_KEYWORDS: Dictionary = {
	"打击类": {"title": "打击类", "body": "计入统计打击类牌数量的效果。"},
	"无法打出": {"title": "无法打出", "body": "此牌无法主动打出。"},
	"壁垒": {"title": "壁垒", "body": "你的回合开始时，格挡不会被清空。"},
	"缠绕": {"title": "缠绕", "body": "本回合内你无法打出攻击牌。"},
	"功率爬升": {"title": "功率爬升", "body": "回合结束时获得等同于层数的力量。"},
	"驱动增压": {"title": "驱动增压", "body": "每回合开始时获得力量。"},
	"惯性缓存": {"title": "惯性缓存", "body": "下回合开始时格挡不会被清空。"},
	"受力标记": {"title": "受力标记", "body": "标记薄点会令所有带有受力标记的敌人失去等同于受力标记层数的生命值。"},
	"活力": {"title": "活力", "body": "你的下一张攻击牌伤害增加等同于层数的数值。"},
	"执法令": {"title": "执法令", "body": "1 费攻击牌，保留，造成 12 点伤害（升级后 16 点），消耗。"},
	"隔离板": {"title": "隔离板", "body": "1 费技能牌，保留，获得 12 点格挡（升级后 16 点），消耗。"},
	"灼伤": {"title": "灼伤", "body": "无法打出的状态牌。回合结束时若仍在手中，受到 2 点伤害（灼伤+ 为 4 点）。"},
	"伤口": {"title": "伤口", "body": "无法打出的状态牌，占用手牌空间。"},
	"停机震荡": {"title": "停机震荡", "body": "无法打出的状态牌，易失。"},
	"污油": {"title": "污油", "body": "1 费状态牌，消耗。"},
	"系统过载": {"title": "系统过载", "body": "无法打出的状态牌，易失。抽到时失去 1 点能量。"},
	"蜕变": {"title": "蜕变", "body": "将随机牌洗入抽牌堆。"},
	"锁死": {"title": "锁定", "body": "电弧与蓄压充能模块对其造成的伤害提高 50%。"},
	"锁定": {"title": "锁定", "body": "电弧与蓄压充能模块对其造成的伤害提高 50%。"},
	"格挡": {"title": "格挡", "body": "在下回合开始前，阻挡敌人造成的攻击伤害。"},
	"易伤": {"title": "易伤", "body": "受到的攻击伤害提高 50%。"},
	"虚弱": {"title": "虚弱", "body": "造成的攻击伤害降低 25%。"},
	"脆弱": {"title": "脆弱", "body": "从卡牌获得的格挡降低 25%。"},
	"力量": {"title": "力量", "body": "增加攻击牌造成的伤害。"},
	"敏捷": {"title": "敏捷", "body": "增加从卡牌获得的格挡。"},
	"集中": {"title": "集中", "body": "提高已生成充能模块的被动与激发效果。"},
	"消耗": {"title": "消耗", "body": "在本场战斗结束前移除该牌。"},
	"易失": {"title": "易失", "body": "若回合结束时此牌仍在手中，则将其消耗。"},
	"固有": {"title": "固有", "body": "每场战斗开始时必定位于起始手牌中。"},
	"保留": {"title": "保留", "body": "回合结束时不会被弃置。"},
	"不能被打出": {"title": "无法打出", "body": "此牌无法主动打出。"},
	"中毒": {"title": "中毒", "body": "中毒目标在其回合开始时失去等同于层数的生命值，随后层数减 1。"},
	"防错保险": {"title": "防错保险", "body": "抵消下一次受到的负面效果。"},
	"反击装甲": {"title": "反击装甲", "body": "受到攻击伤害时，向攻击者反击等同于层数的伤害。"},
	"多层护甲": {"title": "多层护甲", "body": "回合结束时获得等同于层数的格挡。受到未被格挡的攻击伤害时层数减 1。"},
	"滚压装甲": {"title": "滚压装甲", "body": "回合结束时获得等同于层数的格挡。"},
	"相位偏移": {"title": "相位偏移", "body": "将所有受到的伤害与生命流失降为 1。"},
	"再生": {"title": "再生", "body": "回合结束时回复等同于层数的生命值，随后层数减 1。"},
	"缓冲": {"title": "缓冲", "body": "阻止下一次生命值损失。"},
	"电弧": {"title": "电弧充能模块", "body": "被动：回合结束时对随机敌人造成 3 点伤害。激发：对随机敌人造成 8 点伤害。"},
	"冷凝": {"title": "冷凝充能模块", "body": "被动：回合结束时获得 2 点格挡。激发：获得 5 点格挡。"},
	"蓄压": {"title": "蓄压充能模块", "body": "被动：回合结束时伤害增加 6。激发：对生命值最低的敌人造成累积伤害。"},
	"等离子": {"title": "等离子充能模块", "body": "被动：回合开始时获得 1 点能量。激发：获得 2 点能量。不受集中影响。"},
	"激发": {"title": "激发", "body": "触发最右侧充能模块的激发效果并移除该充能模块。"},
	"生成": {"title": "生成", "body": "在空槽位生成一个充能模块；若槽位已满，先激发最右侧的充能模块。"},
	"待机": {"title": "待机姿态", "body": "退出此姿态时获得 2 点能量。"},
	"强攻": {"title": "强攻姿态", "body": "你造成和受到的攻击伤害均翻倍。"},
	"超限": {"title": "超限姿态", "body": "进入时获得 3 点能量，攻击伤害变为 3 倍。在下回合开始时退出。"},
	"授权码": {"title": "授权码", "body": "累计获得 10 点授权码时，消耗 10 点并进入超限姿态。"},
	"预读": {"title": "预读", "body": "检视抽牌堆顶部的 X 张牌，你可以弃置其中任意数量。"},
	"致命": {"title": "致命", "body": "若此牌击杀了一名非爪牙敌人，则触发额外效果。"},
	"袖刃": {"title": "袖刃", "body": "0 费攻击牌，造成 4 点伤害（升级后 6 点），消耗。"},
	"应急电源": {"title": "应急电源", "body": "0 费技能牌，保留，获得 1 点能量（升级后 2 点），消耗。"},
	"扫描记录": {"title": "扫描记录", "body": "0 费技能牌，保留，抽 2 张牌（升级后 3 张），消耗。"},
	"升级": {"title": "升级", "body": "强化一张卡牌，提升其数值或效果。"},
	"变化": {"title": "变化", "body": "将一张牌随机替换为同色系的其他卡牌。"},
}

## 遗物“下一次即触发”的脉冲金光阈值（counter == threshold）
const RELIC_READY_THRESHOLDS: Dictionary = {
	"pen_nib": 9,
	"nunchaku": 9,
	"ink_bottle": 9,
	"incense_burner": 5,
	"happy_flower": 2,
	"sundial": 2,
	"ornamental_fan": 2,
	"shuriken": 2,
	"kunai": 2,
	"letter_opener": 2,
	"stone_calendar": 6,
	"inserter": 1,
	"tiny_chest": 3,
}

## 次数耗尽后显示灰化的遗物（counter == 0）
const RELIC_CHARGE_DEPLETE_IDS: PackedStringArray = [
	"neows_lament",
	"omamori",
	"wing_boots",
	"matryoshka",
]

static var _bbcode_regex: RegEx = null
static var _sorted_kw_cache: PackedStringArray = PackedStringArray()
static var _sorted_kw_count: int = -1


# ==============================================================================
# 安全 Autoload 访问器（兼容独立/headless 单元测试）
# ==============================================================================
static func _get_root_node(node_name: String) -> Node:
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree:
		var tree: SceneTree = loop as SceneTree
		if tree.root != null:
			return tree.root.get_node_or_null(node_name)
	return null


static func get_registry() -> Node:
	return _get_root_node("DataRegistry")


static func get_event_bus() -> Node:
	return _get_root_node("EventBus")


static func get_run_manager() -> Node:
	return _get_root_node("RunManager")


static func get_game_settings() -> Node:
	return _get_root_node("GameSettings")


static func get_anim_duration(base_sec: float) -> float:
	var gs: Node = get_game_settings()
	if gs != null and gs.has_method("get_anim_scale"):
		var sc: float = float(gs.call("get_anim_scale"))
		return maxf(0.015, base_sec * sc)
	return base_sec


static func emit_sfx(sfx_id: String, pitch_variance: float = 0.06, volume_scale: float = 1.0) -> void:
	var bus: Node = get_event_bus()
	if bus != null and bus.has_signal("sfx_requested"):
		bus.sfx_requested.emit(sfx_id, {
			"pitch_variance": pitch_variance,
			"volume_scale": volume_scale,
		})


static func emit_tooltip_single(title: String, body: String, screen_pos: Vector2, accent: Color = ThemeFactory.BORDER_GOLD) -> void:
	var bus: Node = get_event_bus()
	if bus != null and bus.has_signal("tooltip_show_requested"):
		bus.tooltip_show_requested.emit(title, body, screen_pos, accent)


static func item_detail(mechanics: String, flavor: String) -> String:
	return mechanics if flavor.is_empty() else "%s\n\n“%s”" % [mechanics, flavor]


static func emit_tooltip_multi(entries: Array, screen_pos: Vector2) -> void:
	var bus: Node = get_event_bus()
	if bus != null and bus.has_signal("tooltip_multi_show_requested"):
		bus.tooltip_multi_show_requested.emit(entries, screen_pos)


static func emit_tooltip_hide() -> void:
	var bus: Node = get_event_bus()
	if bus != null and bus.has_signal("tooltip_hide_requested"):
		bus.tooltip_hide_requested.emit()


# ==============================================================================
# 关键字词典与扫描提取
# ==============================================================================
static func _get_merged_keywords() -> Dictionary:
	var merged: Dictionary = EXTRA_KEYWORDS.duplicate(false)
	var reg: Node = get_registry()
	if reg != null:
		var raw_kw: Variant = reg.get("keywords")
		if raw_kw is Dictionary:
			var kd: Dictionary = raw_kw as Dictionary
			for k: Variant in kd.keys():
				var v: Variant = kd[k]
				if v is Dictionary:
					merged[str(k)] = v as Dictionary
	return merged


static func _get_sorted_keyword_keys(kw_map: Dictionary) -> PackedStringArray:
	if _sorted_kw_count == kw_map.size() and not _sorted_kw_cache.is_empty():
		return _sorted_kw_cache
	var keys_arr: Array[String] = []
	for k: Variant in kw_map.keys():
		var ks: String = str(k)
		if not ks.is_empty():
			keys_arr.append(ks)
	keys_arr.sort_custom(func(a: String, b: String) -> bool:
		if a.length() != b.length():
			return a.length() > b.length()
		return a < b
	)
	var packed: PackedStringArray = PackedStringArray()
	for ks: String in keys_arr:
		packed.append(ks)
	_sorted_kw_cache = packed
	_sorted_kw_count = kw_map.size()
	return _sorted_kw_cache


static func strip_bbcode(text: String) -> String:
	if text.find("[") == -1:
		return text
	if _bbcode_regex == null:
		_bbcode_regex = RegEx.new()
		_bbcode_regex.compile("\\[/?[a-zA-Z0-9_=#,-]+\\]")
	return _bbcode_regex.sub(text, "", true)


## 从中文描述文本中按出现顺序提取关键字 Tooltip 条目（读取 DataRegistry.keywords 并补充扩展词条）
static func extract_keywords(text: String, max_count: int = 8) -> Array[Dictionary]:
	var plain: String = strip_bbcode(text)
	var kw_map: Dictionary = _get_merged_keywords()
	var keys: PackedStringArray = _get_sorted_keyword_keys(kw_map)

	var hits: Array[Dictionary] = []
	var seen_titles: Dictionary = {}
	var occupied: PackedByteArray = PackedByteArray()
	occupied.resize(plain.length())

	for kw: String in keys:
		var pos: int = plain.find(kw)
		while pos != -1:
			var overlap: bool = false
			for j: int in range(pos, pos + kw.length()):
				if occupied[j] != 0:
					overlap = true
					break
			if not overlap:
				for j: int in range(pos, pos + kw.length()):
					occupied[j] = 1
				var raw_entry: Variant = kw_map.get(kw, {})
				if raw_entry is Dictionary:
					var ed: Dictionary = raw_entry as Dictionary
					var title: String = str(ed.get("title", kw))
					var body: String = str(ed.get("body", ""))
					if not seen_titles.has(title) and not body.is_empty():
						seen_titles[title] = true
						hits.append({
							"pos": pos,
							"title": title,
							"body": body,
							"accent": get_keyword_accent_color(kw),
						})
				break
			pos = plain.find(kw, pos + 1)

	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("pos", 0)) < int(b.get("pos", 0))
	)

	var out: Array[Dictionary] = []
	for h: Dictionary in hits:
		out.append({
			"title": str(h.get("title", "")),
			"body": str(h.get("body", "")),
			"accent": h.get("accent", ThemeFactory.BORDER_GOLD),
		})
		if out.size() >= max_count:
			break
	return out


static func card_attack_label(def: CardDef, upgrade_level: int = 0) -> String:
	var labels: Array[String] = []
	var weapon: String = str({"firearm": "枪械", "mechanical": "机械", "blade": "冷兵器", "mimic": "拟态", "device": "通用装置"}.get(def.attack_type, ""))
	if not weapon.is_empty():
		labels.append(weapon)
	if def.type == STS.CardType.ATTACK:
		match def.target:
			STS.CardTarget.ENEMY, STS.CardTarget.SELF_AND_ENEMY: labels.append("单体")
			STS.CardTarget.ALL_ENEMIES: labels.append("全体")
			STS.CardTarget.RANDOM_ENEMY: labels.append("随机目标")
		if def.get_hits(upgrade_level) > 1:
			labels.append("多段")
	return " · ".join(labels)


static func card_style_label(def: CardDef) -> String:
	var labels: Array[String] = []
	for style: String in def.styles:
		if ElementCards.STYLES.has(style):
			labels.append(ElementCards.STYLES[style].name)
	return " / ".join(labels)


## 提取一张卡牌的完整关键字列表（含描述文本 + 词条标记 + 瓶装标记）
static func extract_card_keywords(def: CardDef, upgrade_level: int = 0, card: CardInstance = null, formatted_text: String = "") -> Array[Dictionary]:
	if def == null:
		return []
	var src: String = formatted_text if not formatted_text.is_empty() else def.format_description(upgrade_level)
	var out: Array[Dictionary] = extract_keywords(src, 8)
	var seen: Dictionary = {}
	for entry: Dictionary in out:
		seen[str(entry.get("title", ""))] = true

	var kw_map: Dictionary = _get_merged_keywords()
	var trait_checks: Array[String] = []
	var element: String = card.get_element() if card else def.element
	var info: Dictionary = ElementCards.ELEMENTS.get(element, {})
	if not info.is_empty():
		trait_checks.append(str(info.name) + "·" + str(info.keyword))
	if def.has_tag("strike"):
		trait_checks.append("打击类")
	var is_exh: bool = card.is_exhaust() if card != null else def.is_exhaust(upgrade_level)
	var is_eth: bool = card.is_ethereal() if card != null else def.is_ethereal(upgrade_level)
	var is_inn: bool = card.is_innate() if card != null else def.is_innate(upgrade_level)
	var is_ret: bool = card.is_retain() if card != null else def.is_retain(upgrade_level)
	var is_unp: bool = card.is_unplayable() if card != null else (def.unplayable or def.get_cost(upgrade_level) == STS.COST_UNPLAYABLE)
	if is_inn:
		trait_checks.append("固有")
	if is_ret:
		trait_checks.append("保留")
	if is_eth:
		trait_checks.append("易失")
	if is_exh:
		trait_checks.append("消耗")
	if is_unp:
		trait_checks.append("无法打出")

	for kw: String in trait_checks:
		var raw: Variant = kw_map.get(kw, {})
		if raw is Dictionary:
			var ed: Dictionary = raw as Dictionary
			var title: String = str(ed.get("title", kw))
			if not seen.has(title):
				seen[title] = true
				out.append({
					"title": title,
					"body": str(ed.get("body", "")),
					"accent": get_keyword_accent_color(kw),
				})

	if card != null and not card.bottled_type.is_empty():
		var b_title: String = get_bottle_name_cn(card.bottled_type)
		if not seen.has(b_title):
			out.append({
				"title": b_title,
				"body": "此牌已预载，每场战斗开始时必定位于起始手牌中。",
				"accent": get_bottle_color(card.bottled_type),
			})
	return out


static func get_keyword_accent_color(kw: String) -> Color:
	match kw:
		"易伤", "虚弱", "脆弱", "中毒", "缠绕", "灼伤", "伤口", "系统过载":
			return Color(0.88, 0.44, 0.94, 1.0)
		"电弧":
			return Color(0.98, 0.88, 0.30, 1.0)
		"冷凝", "待机", "格挡", "惯性缓存", "壁垒", "缓冲":
			return Color(0.45, 0.86, 1.0, 1.0)
		"蓄压", "消耗", "易失":
			return Color(0.76, 0.46, 0.98, 1.0)
		"等离子":
			return Color(0.32, 0.96, 0.88, 1.0)
		"强攻", "力量", "驱动增压", "致命", "活力":
			return Color(0.98, 0.44, 0.32, 1.0)
		"超限", "授权码", "应急电源", "升级", "固有", "保留":
			return ThemeFactory.BORDER_GOLD_BRIGHT
		"敏捷", "再生", "反击装甲", "袖刃":
			return Color(0.46, 0.92, 0.56, 1.0)
	return ThemeFactory.BORDER_GOLD


# ==============================================================================
# BBCode 描述着色格式化（保留已有 [color=...] 动态数值高亮，不破坏标签）
# ==============================================================================
static func format_card_description_bbcode(text: String, center_align: bool = true) -> String:
	var prepared: String = text.replace(" NL ", "\n").replace("NL", "\n")
	var kw_map: Dictionary = _get_merged_keywords()
	var keys: PackedStringArray = _get_sorted_keyword_keys(kw_map)

	var result: String = ""
	var i: int = 0
	var length: int = prepared.length()
	var buf_start: int = 0

	while i < length:
		var ch: String = prepared[i]
		if ch == "[":
			var close_idx: int = prepared.find("]", i + 1)
			if close_idx != -1:
				var token: String = prepared.substr(i, close_idx - i + 1)
				if _is_energy_token(token):
					if i > buf_start:
						result += _highlight_plain_keywords(prepared.substr(buf_start, i - buf_start), keys)
					result += "[b][color=%s]◆[/color][/b]" % ENERGY_HEX
					i = close_idx + 1
					buf_start = i
					continue
				if _is_bbcode_tag(token):
					if i > buf_start:
						result += _highlight_plain_keywords(prepared.substr(buf_start, i - buf_start), keys)
					result += token
					i = close_idx + 1
					buf_start = i
					continue
		i += 1

	if buf_start < length:
		result += _highlight_plain_keywords(prepared.substr(buf_start, length - buf_start), keys)

	if center_align:
		return "[center]%s[/center]" % result
	return result


static func format_tooltip_body_bbcode(text: String) -> String:
	return format_card_description_bbcode(text, false)


static func format_card_for_display(
	def: CardDef,
	upgrade_level: int = 0,
	card: CardInstance = null,
	preview: Dictionary = {},
	center_align: bool = true
) -> String:
	if def == null:
		return ""
	var desc: String = ""
	if preview.has("description_cn") and not str(preview.get("description_cn", "")).is_empty():
		desc = str(preview.get("description_cn", ""))
	else:
		var base_d: int = def.get_damage(upgrade_level)
		var base_b: int = def.get_block(upgrade_level)
		var base_m: int = def.get_magic(upgrade_level)
		var base_m2: int = def.get_magic2(upgrade_level)

		var dyn_d: int = base_d
		var dyn_b: int = base_b
		var dyn_m: int = base_m
		var dyn_m2: int = base_m2
		if card != null:
			dyn_d += card.combat_damage_bonus
			dyn_b += card.combat_block_bonus
			dyn_m += card.combat_magic_bonus
			if def.id == "ritual_dagger" and card.misc_value > 0:
				dyn_d = maxi(base_d, card.misc_value) + card.combat_damage_bonus
			elif def.id == "genetic_algorithm" and card.misc_value > 0:
				dyn_b = maxi(base_b, card.misc_value) + card.combat_block_bonus

		if preview.has("damage"):
			dyn_d = int(preview.get("damage", dyn_d))
		if preview.has("block"):
			dyn_b = int(preview.get("block", dyn_b))
		if preview.has("magic"):
			dyn_m = int(preview.get("magic", dyn_m))
		if preview.has("magic2"):
			dyn_m2 = int(preview.get("magic2", dyn_m2))

		desc = def.format_description(upgrade_level, dyn_d, dyn_b, dyn_m, dyn_m2, true)
		if preview.has("hits"):
			var h_val: int = int(preview.get("hits", def.get_hits(upgrade_level)))
			desc = desc.replace("!H!", str(h_val))

	if card != null:
		desc = desc.replace("!MISC!", str(card.misc_value))
	else:
		desc = desc.replace("!MISC!", str(def.get_block(upgrade_level) if def.base_block > 0 else def.get_damage(upgrade_level)))

	# 若卡牌具备战斗内临时词条，在底部补充提示
	if card != null:
		var extra_tags: PackedStringArray = PackedStringArray()
		if card.retain_this_turn and not def.is_retain(upgrade_level) and desc.find("保留") == -1:
			extra_tags.append("保留")
		if card.ethereal_this_turn and not def.is_ethereal(upgrade_level) and desc.find("易失") == -1:
			extra_tags.append("易失")
		if card.exhaust_this_turn and not def.is_exhaust(upgrade_level) and desc.find("消耗") == -1:
			extra_tags.append("消耗")
		if not extra_tags.is_empty():
			desc += "\n" + "，".join(extra_tags) + "。"

	if def.has_tag("shared_element"):
		var element: String = card.get_element() if card else def.element
		if ElementCards.ELEMENTS.has(element):
			desc += "\n" + str(ElementCards.ELEMENTS[element].brief)
	return format_card_description_bbcode(desc, center_align)


static func _is_energy_token(token: String) -> bool:
	return token in ["[E]", "[R]", "[G]", "[B]", "[W]", "[C]"]


static func _is_bbcode_tag(token: String) -> bool:
	if token.length() < 3:
		return false
	var inner: String = token.substr(1, token.length() - 2)
	if inner.begins_with("/"):
		inner = inner.substr(1)
	var lowered: String = inner.to_lower()
	return (
		lowered == "b"
		or lowered == "i"
		or lowered == "u"
		or lowered == "s"
		or lowered == "center"
		or lowered == "left"
		or lowered == "right"
		or lowered == "color"
		or lowered.begins_with("color=")
		or lowered == "font_size"
		or lowered.begins_with("font_size=")
		or lowered == "outline_size"
		or lowered.begins_with("outline_size=")
		or lowered == "outline_color"
		or lowered.begins_with("outline_color=")
	)


static func _highlight_plain_keywords(segment: String, sorted_keys: PackedStringArray) -> String:
	if segment.is_empty():
		return ""
	var n: int = segment.length()
	var out: String = ""
	var pos: int = 0
	while pos < n:
		var matched: String = ""
		for kw: String in sorted_keys:
			var kl: int = kw.length()
			if pos + kl <= n and segment.substr(pos, kl) == kw:
				matched = kw
				break
		if not matched.is_empty():
			out += "[b][color=%s]%s[/color][/b]" % [KEYWORD_COLOR_HEX, matched]
			pos += matched.length()
		else:
			out += segment[pos]
			pos += 1
	return out


# ==============================================================================
# 枚举名称与配色映射
# ==============================================================================
static func card_color_to_art_key(card_color: int) -> String:
	match card_color:
		STS.CardColor.RED:
			return "RED"
		STS.CardColor.GREEN:
			return "GREEN"
		STS.CardColor.BLUE:
			return "BLUE"
		STS.CardColor.PURPLE:
			return "PURPLE"
		STS.CardColor.COLORLESS:
			return "COLORLESS"
		STS.CardColor.CURSE:
			return "CURSE"
		STS.CardColor.STATUS:
			return "STATUS"
	return "COLORLESS"


static func card_type_to_art_key(card_type: int) -> String:
	match card_type:
		STS.CardType.ATTACK:
			return "ATTACK"
		STS.CardType.SKILL:
			return "SKILL"
		STS.CardType.POWER:
			return "POWER"
		STS.CardType.STATUS:
			return "STATUS"
		STS.CardType.CURSE:
			return "CURSE"
	return "SKILL"


static func card_rarity_to_art_key(rarity: int) -> String:
	match rarity:
		STS.CardRarity.BASIC:
			return "BASIC"
		STS.CardRarity.SPECIAL:
			return "SPECIAL"
		STS.CardRarity.COMMON:
			return "COMMON"
		STS.CardRarity.UNCOMMON:
			return "UNCOMMON"
		STS.CardRarity.RARE:
			return "RARE"
		STS.CardRarity.CURSE:
			return "CURSE"
	return "COMMON"


static func get_card_color_name_cn(card_color: int) -> String:
	return str(STS.CARD_COLOR_NAMES_CN.get(card_color, "无色"))


static func get_card_type_name_cn(card_type: int) -> String:
	return STS.get_card_type_name_cn(card_type)


static func get_card_rarity_name_cn(rarity: int) -> String:
	return STS.get_card_rarity_name_cn(rarity)


static func get_character_name_cn(char_class: int) -> String:
	return STS.get_character_name_cn(char_class)


static func get_character_color(char_class: int) -> Color:
	return STS.get_character_color(char_class)


static func get_relic_tier_name_cn(tier: int) -> String:
	return STS.get_relic_tier_name_cn(tier)


static func get_relic_tier_color(tier: int) -> Color:
	return STS.get_relic_tier_color(tier)


static func get_potion_rarity_name_cn(rarity: int) -> String:
	return str(STS.POTION_RARITY_NAMES_CN.get(rarity, "针剂"))


static func get_potion_rarity_color(rarity: int) -> Color:
	match rarity:
		STS.PotionRarity.COMMON:
			return Color(0.80, 0.82, 0.86, 1.0)
		STS.PotionRarity.UNCOMMON:
			return Color(0.36, 0.82, 0.98, 1.0)
		STS.PotionRarity.RARE:
			return Color(0.98, 0.80, 0.28, 1.0)
	return Color(0.80, 0.82, 0.86, 1.0)


static func get_bottle_name_cn(bottled_type: String) -> String:
	var registry: Node = get_registry()
	if registry != null:
		var fixture: RelicDef = registry.call("get_relic", "bottled_" + bottled_type.to_lower())
		if fixture != null:
			return fixture.name_cn
	return "起手预载"


static func reward_tooltip(item: Dictionary, run: RunState) -> String:
	var registry: Node = get_registry()
	match str(item.get("kind", "")):
		"relic":
			var relic: RelicDef = registry.call("get_relic", str(item.get("relic_id", "")))
			if relic != null:
				return item_detail(relic.description_cn, relic.flavor_cn)
		"potion":
			var dose: PotionDef = registry.call("get_potion", str(item.get("potion_id", "")))
			if dose != null:
				return item_detail(dose.get_formatted_description(run != null and run.has_relic("sacred_bark")), dose.flavor_cn)
	return ""


static func reward_label_cn(item: Dictionary) -> String:
	# Pending rewards in pre-migration saves have stable IDs but stale captions.
	var registry: Node = get_registry()
	match str(item.get("kind", "")):
		"gold":
			return "%d CR" % int(item.get("amount", 0))
		"stolen_gold":
			return "夺回 %d CR" % int(item.get("amount", 0))
		"relic":
			var relic: RelicDef = registry.call("get_relic", str(item.get("relic_id", "")))
			return relic.name_cn if relic != null else "遗物"
		"potion":
			var dose: PotionDef = registry.call("get_potion", str(item.get("potion_id", "")))
			return dose.name_cn if dose != null else "工业针剂"
		"card":
			return "选择一张牌加入牌组"
		"emerald_key", "sapphire_key":
			return STS.get_key_name_cn(int(item.get("key_type", STS.KeyType.EMERALD if item["kind"] == "emerald_key" else STS.KeyType.SAPPHIRE)))
	return "领取物资"


static func get_bottle_color(bottled_type: String) -> Color:
	match bottled_type.to_lower():
		"flame":
			return Color(0.98, 0.42, 0.18, 1.0)
		"lightning":
			return Color(0.42, 0.88, 1.0, 1.0)
		"tornado":
			return Color(0.56, 0.96, 0.62, 1.0)
	return ThemeFactory.BORDER_GOLD


## 卡牌外框、羊皮纸底纹与能量球色板（1:1 杀戮尖塔质感）
static func get_card_frame_palette(card_color: int) -> Dictionary:
	match card_color:
		STS.CardColor.RED:
			return {
				"frame": Color(0.54, 0.14, 0.12, 1.0),
				"frame_light": Color(0.76, 0.28, 0.21, 1.0),
				"frame_dark": Color(0.24, 0.06, 0.06, 1.0),
				"inner_bg": Color(0.22, 0.11, 0.10, 1.0),
				"desc_bg": Color(0.14, 0.08, 0.08, 0.96),
				"orb_fill": Color(0.80, 0.24, 0.16, 1.0),
				"orb_rim": Color(0.98, 0.72, 0.34, 1.0),
			}
		STS.CardColor.GREEN:
			return {
				"frame": Color(0.14, 0.39, 0.21, 1.0),
				"frame_light": Color(0.28, 0.62, 0.35, 1.0),
				"frame_dark": Color(0.06, 0.18, 0.10, 1.0),
				"inner_bg": Color(0.09, 0.18, 0.13, 1.0),
				"desc_bg": Color(0.07, 0.12, 0.09, 0.96),
				"orb_fill": Color(0.20, 0.62, 0.30, 1.0),
				"orb_rim": Color(0.68, 0.94, 0.56, 1.0),
			}
		STS.CardColor.BLUE:
			return {
				"frame": Color(0.14, 0.33, 0.54, 1.0),
				"frame_light": Color(0.28, 0.58, 0.82, 1.0),
				"frame_dark": Color(0.06, 0.15, 0.26, 1.0),
				"inner_bg": Color(0.09, 0.16, 0.24, 1.0),
				"desc_bg": Color(0.07, 0.11, 0.17, 0.96),
				"orb_fill": Color(0.18, 0.56, 0.82, 1.0),
				"orb_rim": Color(0.58, 0.92, 1.0, 1.0),
			}
		STS.CardColor.PURPLE:
			return {
				"frame": Color(0.40, 0.17, 0.49, 1.0),
				"frame_light": Color(0.66, 0.34, 0.78, 1.0),
				"frame_dark": Color(0.18, 0.07, 0.24, 1.0),
				"inner_bg": Color(0.18, 0.10, 0.22, 1.0),
				"desc_bg": Color(0.12, 0.07, 0.16, 0.96),
				"orb_fill": Color(0.58, 0.26, 0.72, 1.0),
				"orb_rim": Color(0.98, 0.82, 0.38, 1.0),
			}
		STS.CardColor.CURSE:
			return {
				"frame": Color(0.16, 0.11, 0.20, 1.0),
				"frame_light": Color(0.36, 0.22, 0.46, 1.0),
				"frame_dark": Color(0.06, 0.03, 0.08, 1.0),
				"inner_bg": Color(0.09, 0.06, 0.12, 1.0),
				"desc_bg": Color(0.06, 0.04, 0.08, 0.97),
				"orb_fill": Color(0.26, 0.14, 0.34, 1.0),
				"orb_rim": Color(0.62, 0.38, 0.76, 1.0),
			}
		STS.CardColor.STATUS:
			return {
				"frame": Color(0.32, 0.29, 0.26, 1.0),
				"frame_light": Color(0.52, 0.48, 0.43, 1.0),
				"frame_dark": Color(0.14, 0.12, 0.11, 1.0),
				"inner_bg": Color(0.17, 0.15, 0.14, 1.0),
				"desc_bg": Color(0.11, 0.10, 0.09, 0.96),
				"orb_fill": Color(0.46, 0.42, 0.38, 1.0),
				"orb_rim": Color(0.76, 0.72, 0.66, 1.0),
			}
		_:
			# COLORLESS
			return {
				"frame": Color(0.35, 0.37, 0.41, 1.0),
				"frame_light": Color(0.58, 0.60, 0.66, 1.0),
				"frame_dark": Color(0.16, 0.17, 0.20, 1.0),
				"inner_bg": Color(0.18, 0.19, 0.22, 1.0),
				"desc_bg": Color(0.12, 0.13, 0.15, 0.96),
				"orb_fill": Color(0.50, 0.52, 0.58, 1.0),
				"orb_rim": Color(0.88, 0.86, 0.80, 1.0),
			}


static func get_rarity_banner_palette(rarity: int) -> Dictionary:
	match rarity:
		STS.CardRarity.RARE:
			return {
				"fill": Color(0.66, 0.49, 0.14, 1.0),
				"fill_hi": Color(0.92, 0.75, 0.26, 1.0),
				"border": Color(1.0, 0.90, 0.48, 1.0),
				"name_cn": "稀有",
			}
		STS.CardRarity.UNCOMMON:
			return {
				"fill": Color(0.18, 0.46, 0.60, 1.0),
				"fill_hi": Color(0.32, 0.72, 0.88, 1.0),
				"border": Color(0.62, 0.92, 1.0, 1.0),
				"name_cn": "罕见",
			}
		STS.CardRarity.CURSE:
			return {
				"fill": Color(0.24, 0.14, 0.30, 1.0),
				"fill_hi": Color(0.38, 0.22, 0.46, 1.0),
				"border": Color(0.62, 0.40, 0.74, 1.0),
				"name_cn": "思想钢印",
			}
		STS.CardRarity.SPECIAL:
			return {
				"fill": Color(0.30, 0.32, 0.38, 1.0),
				"fill_hi": Color(0.46, 0.48, 0.54, 1.0),
				"border": Color(0.74, 0.76, 0.82, 1.0),
				"name_cn": "特殊",
			}
		_:
			# BASIC / COMMON
			return {
				"fill": Color(0.36, 0.35, 0.34, 1.0),
				"fill_hi": Color(0.55, 0.54, 0.52, 1.0),
				"border": Color(0.80, 0.79, 0.76, 1.0),
				"name_cn": "初始" if rarity == STS.CardRarity.BASIC else "普通",
			}


# ==============================================================================
# 遗物计数器状态查询
# ==============================================================================
static func get_relic_ready_threshold(relic_id: String) -> int:
	return int(RELIC_READY_THRESHOLDS.get(relic_id, -1))


static func is_relic_ready(relic_id: String, counter: int) -> bool:
	if counter < 0:
		return false
	var th: int = get_relic_ready_threshold(relic_id)
	if th >= 0 and counter == th:
		return true
	if relic_id == "pocketwatch" and counter <= 3:
		return true
	return false


static func is_relic_spent(relic_id: String, counter: int) -> bool:
	if counter == -2:
		return true
	if RELIC_CHARGE_DEPLETE_IDS.has(relic_id) and counter == 0:
		return true
	return false


# ==============================================================================
# 按钮悬停/按下弹性动效绑定（幂等安全）
# ==============================================================================
static func attach_button_juice(
	btn: BaseButton,
	hover_scale: float = 1.05,
	press_scale: float = 0.96,
	play_sfx: bool = true
) -> void:
	if btn == null or btn.has_meta("_sts_juiced"):
		return
	btn.set_meta("_sts_juiced", true)
	btn.pivot_offset = btn.size * 0.5

	var sync_pivot: Callable = func() -> void:
		if is_instance_valid(btn):
			btn.pivot_offset = btn.size * 0.5

	var tween_to: Callable = func(target_scale: float, base_dur: float) -> void:
		if not is_instance_valid(btn) or not btn.is_inside_tree():
			return
		btn.pivot_offset = btn.size * 0.5
		if btn.has_meta("_sts_juice_tween"):
			var old_var: Variant = btn.get_meta("_sts_juice_tween")
			if old_var is Tween:
				var old_tw: Tween = old_var as Tween
				if old_tw.is_valid():
					old_tw.kill()
		var tw: Tween = btn.create_tween()
		tw.set_trans(Tween.TRANS_BACK if target_scale >= 1.0 else Tween.TRANS_QUAD)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2(target_scale, target_scale), get_anim_duration(base_dur))
		btn.set_meta("_sts_juice_tween", tw)

	btn.resized.connect(sync_pivot)
	btn.mouse_entered.connect(func() -> void:
		if is_instance_valid(btn) and not btn.disabled:
			tween_to.call(hover_scale, 0.11)
			if play_sfx:
				emit_sfx("card_hover", 0.05, 0.45)
	)
	btn.mouse_exited.connect(func() -> void:
		if is_instance_valid(btn):
			tween_to.call(1.0, 0.12)
	)
	btn.button_down.connect(func() -> void:
		if is_instance_valid(btn) and not btn.disabled:
			tween_to.call(press_scale, 0.06)
	)
	btn.button_up.connect(func() -> void:
		if is_instance_valid(btn) and not btn.disabled:
			var over: bool = btn.get_rect().has_point(btn.get_local_mouse_position() + btn.position)
			tween_to.call(hover_scale if over else 1.0, 0.09)
	)
	if play_sfx:
		btn.pressed.connect(func() -> void:
			emit_sfx("button_click", 0.05, 0.85)
		)
