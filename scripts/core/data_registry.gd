extends Node
## 全局静态数据注册表（Autoload: DataRegistry，严禁声明同名 class_name）。
## 启动时动态检测并加载 scripts/data/*.gd，缺失任何数据文件均不会报错崩溃。

const DATA_DIR: String = "res://scripts/data"
const KNOWN_DATA_SCRIPTS: PackedStringArray = [
	"powers_data.gd",
	"cards_ironclad.gd",
	"cards_silent.gd",
	"cards_defect.gd",
	"cards_watcher.gd",
	"chassis_s01_cards.gd",
	"runner_01_cards.gd",
	"runner_02_cards.gd",
	"runner_03_cards.gd",
	"chassis_m21_cards.gd",
	"chassis_s07_cards.gd",
	"cards_colorless.gd",
	"cards_curse_status.gd",
	"element_cards.gd",
	"cards_data.gd",
	"relics_data.gd",
	"relics_starter_common.gd",
	"relics_uncommon_rare.gd",
	"relics_boss_shop.gd",
	"potions_data.gd",
	"enemies_data.gd",
	"enemies_act1.gd",
	"enemies_act2.gd",
	"enemies_act3.gd",
	"enemies_act4.gd",
	"encounters_data.gd",
	"tower_encounters_f01_f04.gd",
	"tower_encounters_f05_f08.gd",
	"tower_encounters_f09_f12.gd",
	"events_data.gd",
	"floor_event_catalog.gd",
	"slope_believer.gd",
	"neow_data.gd",
]

const SPECIAL_CURSE_IDS: PackedStringArray = [
	"ascenders_bane",
	"curse_of_the_bell",
	"necronomicurse",
	"pride",
]

var cards: Dictionary = {}        # id -> CardDef
var relics: Dictionary = {}       # id -> RelicDef
var potions: Dictionary = {}      # id -> PotionDef
var powers: Dictionary = {}       # id -> PowerDef
var enemies: Dictionary = {}      # id -> EnemyDef
var encounters: Dictionary = {}   # id -> Dictionary
var events: Dictionary = {}       # id -> EventDef
var neow_options: Dictionary = {} # id -> Dictionary
var keywords: Dictionary = {}     # keyword_cn -> {"title": String, "body": String}

var loaded_scripts: PackedStringArray = PackedStringArray()


func _ready() -> void:
	reload_all()


func reload_all() -> void:
	cards.clear()
	relics.clear()
	potions.clear()
	powers.clear()
	enemies.clear()
	encounters.clear()
	events.clear()
	neow_options.clear()
	loaded_scripts = PackedStringArray()
	_register_default_keywords()

	for script_file: String in KNOWN_DATA_SCRIPTS:
		var path: String = DATA_DIR.path_join(script_file)
		if ResourceLoader.exists(path):
			_load_data_script(path)

	# 额外扫描 res://scripts/data/ 目录下未在 KNOWN_DATA_SCRIPTS 中的脚本
	var dir: DirAccess = DirAccess.open(DATA_DIR)
	if dir != null:
		dir.list_dir_begin()
		var file_name: String = dir.get_next()
		while not file_name.is_empty():
			if not dir.current_is_dir() and file_name.ends_with(".gd"):
				var full_path: String = DATA_DIR.path_join(file_name)
				if not loaded_scripts.has(full_path) and ResourceLoader.exists(full_path):
					_load_data_script(full_path)
			file_name = dir.get_next()
		dir.list_dir_end()


func _load_data_script(path: String) -> void:
	var res: Resource = load(path)
	if not (res is Script):
		return
	var scr: Script = res as Script
	loaded_scripts.append(path)

	var methods: Array[Dictionary] = scr.get_script_method_list()
	var method_flags: Dictionary = {}
	for m: Dictionary in methods:
		var m_name: String = str(m.get("name", ""))
		method_flags[m_name] = int(m.get("flags", 0))

	if method_flags.has("register"):
		_invoke_script_method(scr, "register", int(method_flags["register"]), [self])
		return
	if method_flags.has("register_all"):
		_invoke_script_method(scr, "register_all", int(method_flags["register_all"]), [self])
		return

	# 兼容只暴露 get_*() 静态或实例方法的模块
	if method_flags.has("get_cards"):
		var data: Variant = _invoke_script_method(scr, "get_cards", int(method_flags["get_cards"]), [])
		if data is Array:
			register_cards(data as Array)
	if method_flags.has("get_relics"):
		var data: Variant = _invoke_script_method(scr, "get_relics", int(method_flags["get_relics"]), [])
		if data is Array:
			register_relics(data as Array)
	if method_flags.has("get_potions"):
		var data: Variant = _invoke_script_method(scr, "get_potions", int(method_flags["get_potions"]), [])
		if data is Array:
			register_potions(data as Array)
	if method_flags.has("get_powers"):
		var data: Variant = _invoke_script_method(scr, "get_powers", int(method_flags["get_powers"]), [])
		if data is Array:
			register_powers(data as Array)
	if method_flags.has("get_enemies"):
		var data: Variant = _invoke_script_method(scr, "get_enemies", int(method_flags["get_enemies"]), [])
		if data is Array:
			register_enemies(data as Array)
	if method_flags.has("get_encounters"):
		var data: Variant = _invoke_script_method(scr, "get_encounters", int(method_flags["get_encounters"]), [])
		register_encounters(data)
	if method_flags.has("get_events"):
		var data: Variant = _invoke_script_method(scr, "get_events", int(method_flags["get_events"]), [])
		if data is Array:
			register_events(data as Array)
	if method_flags.has("get_neow_options"):
		var data: Variant = _invoke_script_method(scr, "get_neow_options", int(method_flags["get_neow_options"]), [])
		register_neow_options(data)


func _invoke_script_method(scr: Script, method_name: String, flags: int, args: Array) -> Variant:
	var is_static: bool = (flags & METHOD_FLAG_STATIC) != 0
	if is_static:
		return scr.callv(method_name, args)
	if scr is GDScript and scr.can_instantiate():
		var gds: GDScript = scr as GDScript
		var inst: Variant = gds.new()
		if inst is Object:
			var obj: Object = inst as Object
			var ret: Variant = obj.callv(method_name, args)
			if obj is Node:
				(obj as Node).free()
			return ret
	return null


# ==============================================================================
# 注册 API（同时接受 *Def 实例或 raw Dictionary）
# ==============================================================================
func register_card(item: Variant) -> void:
	var def: CardDef = null
	if item is CardDef:
		def = item as CardDef
	elif item is Dictionary:
		var row: Dictionary = item
		if row.has("effectText") and cards.has(row.get("id")) and row.keys().all(func(key: Variant) -> bool: return key in ["id", "name", "effectText", "flavorText"]):
			apply_card_text(str(row.id), row)
			return
		def = CardDef.from_dict(row)
	if def != null and not def.id.is_empty():
		cards[def.id] = def


## Overlay a text-table row without replacing costs, upgrade rules, or executable effects.
func apply_card_text(card_id: String, row: Dictionary) -> bool:
	var card := get_card(card_id)
	if card == null or not (row.get("name") is String and row.get("effectText") is String and row.get("flavorText") is String):
		return false
	# A snapshot contains resolved display numbers. Keep its original dynamic template on reimport.
	if card.to_text_contract().effectText != row.effectText:
		card.description_cn = row.effectText
	card.name_cn = row.name
	card.flavor_cn = row.flavorText
	return true


func register_cards(list: Array) -> void:
	for item: Variant in list:
		register_card(item)


func register_relic(item: Variant) -> void:
	var def: RelicDef = null
	if item is RelicDef:
		def = item as RelicDef
	elif item is Dictionary:
		def = RelicDef.from_dict(item as Dictionary)
	if def != null and not def.id.is_empty():
		relics[def.id] = def


func register_relics(list: Array) -> void:
	for item: Variant in list:
		register_relic(item)


func register_potion(item: Variant) -> void:
	var def: PotionDef = null
	if item is PotionDef:
		def = item as PotionDef
	elif item is Dictionary:
		def = PotionDef.from_dict(item as Dictionary)
	if def != null and not def.id.is_empty():
		potions[def.id] = def


func register_potions(list: Array) -> void:
	for item: Variant in list:
		register_potion(item)


func register_power(item: Variant) -> void:
	var def: PowerDef = null
	if item is PowerDef:
		def = item as PowerDef
	elif item is Dictionary:
		def = PowerDef.from_dict(item as Dictionary)
	if def != null and not def.id.is_empty():
		powers[def.id] = def


func register_powers(list: Array) -> void:
	for item: Variant in list:
		register_power(item)


func register_enemy(item: Variant) -> void:
	var def: EnemyDef = null
	if item is EnemyDef:
		def = item as EnemyDef
	elif item is Dictionary:
		def = EnemyDef.from_dict(item as Dictionary)
	if def != null and not def.id.is_empty():
		enemies[def.id] = def


func register_enemies(list: Array) -> void:
	for item: Variant in list:
		register_enemy(item)


func register_encounter(enc_id: String, data: Dictionary) -> void:
	if enc_id.is_empty():
		return
	var copy: Dictionary = data.duplicate(true)
	copy["id"] = enc_id
	encounters[enc_id] = copy


func register_encounters(map_or_list: Variant) -> void:
	if map_or_list is Dictionary:
		var md: Dictionary = map_or_list as Dictionary
		for k: Variant in md.keys():
			var v: Variant = md[k]
			if v is Dictionary:
				register_encounter(str(k), v as Dictionary)
	elif map_or_list is Array:
		for item: Variant in map_or_list as Array:
			if item is Dictionary:
				var d: Dictionary = item as Dictionary
				register_encounter(str(d.get("id", "")), d)


func register_event(item: Variant) -> void:
	var def: EventDef = null
	if item is EventDef:
		def = item as EventDef
	elif item is Dictionary:
		def = EventDef.from_dict(item as Dictionary)
	if def != null and not def.id.is_empty():
		if item is Dictionary and item.has("eventId") and events.has(def.id):
			# Wire rows carry dialogue and choices. Keep the client's typeset notices and scenery.
			var previous: EventDef = events[def.id]
			for field: String in ["art_id", "name_en", "acts", "is_shrine", "one_time_only", "min_floor", "max_floor", "required_gold", "required_hp_pct", "max_hp_pct", "required_relic", "forbidden_relic"]:
				def.set(field, previous.get(field))
			for key: String in def.pages:
				var old_page: Dictionary = previous.pages.get(key, {})
				for field: String in ["location_cn", "notice_cn", "notice_title_cn", "notice_stamp_cn", "notice_visible"]:
					if old_page.has(field):
						def.pages[key][field] = old_page[field]
		events[def.id] = def


func register_events(list: Array) -> void:
	for item: Variant in list:
		register_event(item)


func register_neow_option(opt_id: String, data: Dictionary) -> void:
	if opt_id.is_empty():
		return
	var copy: Dictionary = data.duplicate(true)
	copy["id"] = opt_id
	neow_options[opt_id] = copy


func register_neow_options(map_or_list: Variant) -> void:
	if map_or_list is Dictionary:
		var md: Dictionary = map_or_list as Dictionary
		for k: Variant in md.keys():
			var v: Variant = md[k]
			if v is Dictionary:
				register_neow_option(str(k), v as Dictionary)
	elif map_or_list is Array:
		for item: Variant in map_or_list as Array:
			if item is Dictionary:
				var d: Dictionary = item as Dictionary
				register_neow_option(str(d.get("id", "")), d)


func register_keyword(keyword_cn: String, title: String, body: String) -> void:
	keywords[keyword_cn] = {"title": title, "body": body}


# ==============================================================================
# 查询与工厂 API
# ==============================================================================
func has_card(id: String) -> bool:
	return cards.has(id)


func get_card(id: String) -> CardDef:
	var raw: Variant = cards.get(id, null)
	return raw as CardDef if raw is CardDef else null


func create_card_instance(id: String, upgrade_level: int = 0) -> CardInstance:
	var inst: CardInstance = CardInstance.new(id, upgrade_level)
	var def: CardDef = get_card(id)
	if def != null:
		inst.set_def_cache(def)
		if id == "genetic_algorithm" and inst.misc_value == 0:
			inst.misc_value = maxi(1, def.base_block)
		elif id == "ritual_dagger" and inst.misc_value == 0:
			inst.misc_value = maxi(15, def.base_damage)
	return inst


func get_cards_filtered(
	color: int = -1,
	rarity: int = -1,
	card_type: int = -1,
	exclude_special: bool = false,
	exclude_healing: bool = false
) -> Array[CardDef]:
	var out: Array[CardDef] = []
	for key: Variant in cards.keys():
		var def: CardDef = cards[key] as CardDef
		if def == null:
			continue
		if color != -1 and def.color != color:
			continue
		if rarity != -1 and def.rarity != rarity:
			continue
		if card_type != -1 and def.type != card_type:
			continue
		if exclude_special and (def.rarity == STS.CardRarity.SPECIAL or def.rarity == STS.CardRarity.BASIC):
			continue
		if exclude_healing and def.has_tag("healing"):
			continue
		out.append(def)
	out.sort_custom(func(a: CardDef, b: CardDef) -> bool: return a.id < b.id)
	return out


func get_reward_card_pool(char_class: int, rarity: int = -1, chassis_cards: bool = false, runner_cards: bool = false) -> Array[CardDef]:
	var color: int = STS.get_character_card_color(char_class)
	var out: Array[CardDef] = []
	for key: Variant in cards.keys():
		var def: CardDef = cards[key] as CardDef
		if def == null or (def.color != color and not def.has_tag("shared_element")):
			continue
		if def.color == color and (def.prototype_pool != chassis_cards or def.has_tag("runner_v2") != runner_cards):
			continue
		if def.rarity == STS.CardRarity.BASIC or def.rarity == STS.CardRarity.SPECIAL or def.rarity == STS.CardRarity.CURSE:
			continue
		if rarity != -1 and def.rarity != rarity:
			continue
		out.append(def)
	out.sort_custom(func(a: CardDef, b: CardDef) -> bool: return a.id < b.id)
	return out


func get_colorless_pool(rarity: int = -1, exclude_special: bool = true, chassis_cards: bool = false) -> Array[CardDef]:
	var pool: Array[CardDef] = get_cards_filtered(STS.CardColor.COLORLESS, rarity, -1, exclude_special)
	if chassis_cards:
		return pool.filter(func(card: CardDef) -> bool: return card.has_tag("shared_element"))
	return pool


func get_curse_pool(exclude_special: bool = true) -> Array[CardDef]:
	var out: Array[CardDef] = []
	for key: Variant in cards.keys():
		var def: CardDef = cards[key] as CardDef
		if def == null or def.type != STS.CardType.CURSE:
			continue
		if exclude_special and (SPECIAL_CURSE_IDS.has(def.id) or def.rarity == STS.CardRarity.SPECIAL):
			continue
		out.append(def)
	out.sort_custom(func(a: CardDef, b: CardDef) -> bool: return a.id < b.id)
	return out


func get_relic(id: String) -> RelicDef:
	var raw: Variant = relics.get(id, null)
	return raw as RelicDef if raw is RelicDef else null


func get_relics_by_tier(
	tier: int,
	char_class: int = -1,
	act: int = -1,
	exclude_ids: Array[String] = [],
	owned_relics: Array[String] = []
) -> Array[RelicDef]:
	var out: Array[RelicDef] = []
	for key: Variant in relics.keys():
		var def: RelicDef = relics[key] as RelicDef
		if def == null or def.tier != tier:
			continue
		if char_class != -1 and not def.matches_character(char_class):
			continue
		if act != -1 and not def.can_spawn_in_act(act):
			continue
		if exclude_ids.has(def.id):
			continue
		if not def.replaces_relic.is_empty() and not owned_relics.is_empty():
			if not owned_relics.has(def.replaces_relic):
				continue
		out.append(def)
	out.sort_custom(func(a: RelicDef, b: RelicDef) -> bool: return a.id < b.id)
	return out


func get_potion(id: String) -> PotionDef:
	var raw: Variant = potions.get(id, null)
	return raw as PotionDef if raw is PotionDef else null


func get_potions_filtered(rarity: int = -1, char_class: int = -1) -> Array[PotionDef]:
	var out: Array[PotionDef] = []
	for key: Variant in potions.keys():
		var def: PotionDef = potions[key] as PotionDef
		if def == null:
			continue
		if rarity != -1 and def.rarity != rarity:
			continue
		if char_class != -1 and not def.matches_character(char_class):
			continue
		out.append(def)
	out.sort_custom(func(a: PotionDef, b: PotionDef) -> bool: return a.id < b.id)
	return out


func get_power(id: String) -> PowerDef:
	var raw: Variant = powers.get(id, null)
	return raw as PowerDef if raw is PowerDef else null


func get_enemy(id: String) -> EnemyDef:
	var raw: Variant = enemies.get(id, null)
	return raw as EnemyDef if raw is EnemyDef else null


func get_enemies_by_act(act: int, category: int = -1) -> Array[EnemyDef]:
	var out: Array[EnemyDef] = []
	for key: Variant in enemies.keys():
		var def: EnemyDef = enemies[key] as EnemyDef
		if def == null or def.act != act:
			continue
		if category != -1 and def.category != category:
			continue
		out.append(def)
	out.sort_custom(func(a: EnemyDef, b: EnemyDef) -> bool: return a.id < b.id)
	return out


func get_encounter(id: String) -> Dictionary:
	var raw: Variant = encounters.get(id, {})
	return (raw as Dictionary).duplicate(true) if raw is Dictionary else {}


func get_encounters_by_pool(act: int, pool: String, tower_floor: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: Variant in encounters.keys():
		var raw: Variant = encounters[key]
		if not (raw is Dictionary):
			continue
		var d: Dictionary = raw as Dictionary
		if int(d.get("act", -1)) != act or int(d.get("tower_floor", 0)) != tower_floor:
			continue
		if not pool.is_empty() and str(d.get("pool", "")) != pool:
			continue
		out.append(d.duplicate(true))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("id", "")) < str(b.get("id", "")))
	return out


func get_boss_ids_for_act(act: int) -> Array[String]:
	var boss_encounters: Array[Dictionary] = get_encounters_by_pool(act, "boss")
	var out: Array[String] = []
	for d: Dictionary in boss_encounters:
		var bid: String = str(d.get("id", ""))
		if not bid.is_empty():
			out.append(bid)
	return out


func get_event(id: String) -> EventDef:
	var raw: Variant = events.get(id, null)
	return raw as EventDef if raw is EventDef else null


func get_eligible_events(
	act: int,
	floor_num: int,
	gold: int,
	hp_pct: float,
	owned_relics: Array[String],
	seen_events: Array[String],
	shrine_only: bool = false,
	non_shrine_only: bool = false,
	story_floor: int = 0,
	floor_exclusive: bool = false,
	story_flags: Dictionary = {}
) -> Array[EventDef]:
	var out: Array[EventDef] = []
	for key: Variant in events.keys():
		var def: EventDef = events[key] as EventDef
		if def == null:
			continue
		if floor_exclusive and not def.on_floor(story_floor):
			continue
		if not def.requires_flags.all(func(flag: String) -> bool: return bool(story_flags.get(flag, false))):
			continue
		if shrine_only and not def.is_shrine:
			continue
		if non_shrine_only and def.is_shrine:
			continue
		if def.can_appear(act, floor_num, gold, hp_pct, owned_relics, seen_events, story_floor):
			out.append(def)
	out.sort_custom(func(a: EventDef, b: EventDef) -> bool: return a.id < b.id)
	return out


func get_neow_option(id: String) -> Dictionary:
	var raw: Variant = neow_options.get(id, {})
	return (raw as Dictionary).duplicate(true) if raw is Dictionary else {}


func get_neow_options_by_category(category: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: Variant in neow_options.keys():
		var raw: Variant = neow_options[key]
		if not (raw is Dictionary):
			continue
		var d: Dictionary = raw as Dictionary
		if category.is_empty() or str(d.get("category", "")) == category:
			out.append(d.duplicate(true))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("id", "")) < str(b.get("id", "")))
	return out


func get_keyword_tooltip(keyword_cn: String) -> Dictionary:
	var raw: Variant = keywords.get(keyword_cn, {})
	return (raw as Dictionary).duplicate(true) if raw is Dictionary else {}


func extract_keywords_from_text(text_cn: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen: Dictionary = {}
	for kw: Variant in keywords.keys():
		var kws: String = str(kw)
		if text_cn.find(kws) != -1 and not seen.has(kws):
			seen[kws] = true
			out.append((keywords[kws] as Dictionary).duplicate(true))
	return out


func get_registry_summary() -> Dictionary:
	return {
		"cards": cards.size(),
		"relics": relics.size(),
		"potions": potions.size(),
		"powers": powers.size(),
		"enemies": enemies.size(),
		"encounters": encounters.size(),
		"events": events.size(),
		"neow_options": neow_options.size(),
		"keywords": keywords.size(),
		"loaded_scripts": loaded_scripts.size(),
	}


func _register_default_keywords() -> void:
	keywords.clear()
	register_keyword("格挡", "格挡", "在下回合开始前，阻挡敌人造成的攻击伤害。")
	register_keyword("易伤", "易伤", "受到的攻击伤害提高 50%。")
	register_keyword("虚弱", "虚弱", "造成的攻击伤害降低 25%。")
	register_keyword("脆弱", "脆弱", "从卡牌获得的格挡降低 25%。")
	register_keyword("力量", "力量", "增加攻击牌造成的伤害。")
	register_keyword("敏捷", "敏捷", "增加从卡牌获得的格挡。")
	register_keyword("集中", "集中", "提高已生成充能模块的被动与激发效果。")
	register_keyword("消耗", "消耗", "在本场战斗结束前移除该牌。")
	register_keyword("易失", "易失", "若回合结束时此牌仍在手中，则将其消耗。")
	register_keyword("固有", "固有", "每场战斗开始时必定位于起始手牌中。")
	register_keyword("保留", "保留", "回合结束时不会被弃置。")
	register_keyword("不能被打出", "无法打出", "此牌无法主动打出。")
	register_keyword("中毒", "中毒", "中毒目标在其回合开始时失去等同于层数的生命值，随后层数减 1。")
	register_keyword("防错保险", "防错保险", "抵消下一次受到的负面效果。")
	register_keyword("反击装甲", "反击装甲", "受到攻击伤害时，向攻击者反击等同于层数的伤害。")
	register_keyword("多层护甲", "多层护甲", "回合结束时获得等同于层数的格挡。受到未被格挡的攻击伤害时层数减 1。")
	register_keyword("滚压装甲", "滚压装甲", "回合结束时获得等同于层数的格挡。")
	register_keyword("相位偏移", "相位偏移", "将所有受到的伤害与生命流失降为 1。")
	register_keyword("再生", "再生", "回合结束时回复等同于层数的生命值，随后层数减 1。")
	register_keyword("缓冲", "缓冲", "阻止下一次生命值损失。")
	register_keyword("电弧", "电弧充能模块", "被动：回合结束时对随机敌人造成 3 点伤害。激发：对随机敌人造成 8 点伤害。")
	register_keyword("冷凝", "冷凝充能模块", "被动：回合结束时获得 2 点格挡。激发：获得 5 点格挡。")
	register_keyword("蓄压", "蓄压充能模块", "被动：回合结束时伤害增加 6。激发：对生命值最低的敌人造成累积伤害。")
	register_keyword("等离子", "等离子充能模块", "被动：回合开始时获得 1 点能量。激发：获得 2 点能量。不受集中影响。")
	register_keyword("激发", "激发", "触发最右侧充能模块的激发效果并移除该充能模块。")
	register_keyword("生成", "生成", "在空槽位生成一个充能模块；若槽位已满，先激发最右侧的充能模块。")
	register_keyword("待机", "待机模式", "退出此模式时获得 2 点能量。")
	register_keyword("强攻", "强攻模式", "你造成和受到的攻击伤害均翻倍。")
	register_keyword("超限", "超限模式", "进入时获得 3 点能量，攻击伤害变为 3 倍。在下回合开始时退出。")
	register_keyword("授权码", "授权码", "累计获得 10 点授权码时，消耗 10 点并进入超限模式。")
	register_keyword("预读", "预读", "检视抽牌堆顶部的 X 张牌，你可以弃置其中任意数量。")
	register_keyword("致命", "致命", "若此牌击杀了一名非爪牙敌人，则触发额外效果。")
	register_keyword("袖刃", "袖刃", "0 费攻击牌，造成 4 点伤害（升级后 6 点），消耗。")
	register_keyword("应急电源", "应急电源", "0 费技能牌，保留，获得 1 点能量（升级后 2 点），消耗。")
	register_keyword("扫描记录", "扫描记录", "0 费技能牌，保留，抽 2 张牌（升级后 3 张），消耗。")
	register_keyword("升级", "升级", "强化一张卡牌，提升其数值或效果。")
	register_keyword("变化", "变化", "将一张牌随机替换为同色系的其他卡牌。")
