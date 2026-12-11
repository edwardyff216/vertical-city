class_name STS
extends RefCounted
## 全局枚举、常量、官方简体中文名称映射、角色配色与进阶 0-20 规则查询。

# ==============================================================================
# 通用数值常量
# ==============================================================================
const SAVE_VERSION: int = 1
const SETTINGS_VERSION: int = 1
const COST_UNCHANGED: int = -99
const COST_X: int = -1
const COST_UNPLAYABLE: int = -2

const BASE_ENERGY: int = 3
const BASE_DRAW: int = 5
const BASE_GOLD: int = 99
const BASE_POTION_SLOTS: int = 3
const A11_POTION_SLOTS: int = 2
const MAX_HAND_SIZE: int = 10
const MAX_ORB_SLOTS: int = 10
const MAX_ASCENSION: int = 20

const MAP_COLS: int = 7
const MAP_ROWS: int = 15
const BOSS_ROW: int = 15
const ACT4_ROWS: int = 3 # 营火 -> 商店 -> 矛与盾 -> 腐化之心 (row 0..3)

const CARD_RARITY_OFFSET_MIN: int = -5
const CARD_RARITY_OFFSET_MAX: int = 40
const BASE_POTION_CHANCE: int = 40
const POTION_CHANCE_STEP: int = 10

const BASE_CARD_REMOVE_COST: int = 75
const CARD_REMOVE_COST_STEP: int = 25
const SMILING_MASK_REMOVE_COST: int = 50

const MANTRA_DIVINITY_THRESHOLD: int = 10

# ==============================================================================
# 核心枚举
# ==============================================================================
enum CharacterClass {
	IRONCLAD = 0,
	SILENT = 1,
	DEFECT = 2,
	WATCHER = 3,
}

enum CardColor {
	RED = 0,
	GREEN = 1,
	BLUE = 2,
	PURPLE = 3,
	COLORLESS = 4,
	CURSE = 5,
	STATUS = 6,
}

enum CardType {
	ATTACK = 0,
	SKILL = 1,
	POWER = 2,
	STATUS = 3,
	CURSE = 4,
}

enum CardRarity {
	BASIC = 0,
	SPECIAL = 1,
	COMMON = 2,
	UNCOMMON = 3,
	RARE = 4,
	CURSE = 5,
}

enum CardTarget {
	NONE = 0,
	SELF = 1,
	ENEMY = 2,
	ALL_ENEMIES = 3,
	RANDOM_ENEMY = 4,
	SELF_AND_ENEMY = 5,
}

enum RelicTier {
	STARTER = 0,
	COMMON = 1,
	UNCOMMON = 2,
	RARE = 3,
	BOSS = 4,
	SHOP = 5,
	SPECIAL = 6,
}

enum PotionRarity {
	COMMON = 0,
	UNCOMMON = 1,
	RARE = 2,
}

enum RoomType {
	MONSTER = 0,
	ELITE = 1,
	BOSS = 2,
	REST = 3,
	SHOP = 4,
	TREASURE = 5,
	EVENT = 6,
	NEOW = 7,
}

enum IntentType {
	ATTACK = 0,
	ATTACK_BUFF = 1,
	ATTACK_DEBUFF = 2,
	ATTACK_DEFEND = 3,
	BUFF = 4,
	DEBUFF = 5,
	STRONG_DEBUFF = 6,
	DEFEND = 7,
	DEFEND_BUFF = 8,
	DEFEND_DEBUFF = 9,
	ESCAPE = 10,
	MAGIC = 11,
	SLEEP = 12,
	STUN = 13,
	UNKNOWN = 14,
}

enum OrbType {
	LIGHTNING = 0,
	FROST = 1,
	DARK = 2,
	PLASMA = 3,
}

enum StanceType {
	NONE = 0,
	CALM = 1,
	WRATH = 2,
	DIVINITY = 3,
}

enum PowerType {
	BUFF = 0,
	DEBUFF = 1,
}

enum KeyType {
	RUBY = 0,
	EMERALD = 1,
	SAPPHIRE = 2,
}

enum EnemyCategory {
	NORMAL = 0,
	ELITE = 1,
	BOSS = 2,
	MINION = 3,
}

enum CardPile {
	DRAW = 0,
	HAND = 1,
	DISCARD = 2,
	EXHAUST = 3,
	MASTER = 4,
}

# ==============================================================================
# 名称映射（官方风格简体中文）
# ==============================================================================
const CHARACTER_NAMES_CN: Dictionary = {
	CharacterClass.IRONCLAD: "S-01",
	CharacterClass.SILENT: "S-07",
	CharacterClass.DEFECT: "M-21",
	CharacterClass.WATCHER: "检修机体",
}

const CHARACTER_IDS: Dictionary = {
	CharacterClass.IRONCLAD: "ironclad",
	CharacterClass.SILENT: "silent",
	CharacterClass.DEFECT: "defect",
	CharacterClass.WATCHER: "watcher",
}

const CHARACTER_TITLES_CN: Dictionary = {
	CharacterClass.IRONCLAD: "枪械型合成体。换装配件，管理弹量和后坐，在连续射击间回收余热。",
	CharacterClass.SILENT: "万象拟态合成体。在本体、刃、门和兽之间变形，把借来的招式存进相册。",
	CharacterClass.DEFECT: "无人机型合成体。部署三机编队，用巡航追击或切换护盾。",
	CharacterClass.WATCHER: "旧型检修机体。用待机回收能量，在强攻或超限模式下释放。",
}

const CHARACTER_COLORS: Dictionary = {
	CharacterClass.IRONCLAD: Color(0.76, 0.21, 0.17, 1.0),
	CharacterClass.SILENT: Color(0.22, 0.58, 0.30, 1.0),
	CharacterClass.DEFECT: Color(0.20, 0.49, 0.78, 1.0),
	CharacterClass.WATCHER: Color(0.57, 0.28, 0.69, 1.0),
}

const CHARACTER_ACCENT_COLORS: Dictionary = {
	CharacterClass.IRONCLAD: Color(0.95, 0.52, 0.24, 1.0),
	CharacterClass.SILENT: Color(0.55, 0.88, 0.44, 1.0),
	CharacterClass.DEFECT: Color(0.45, 0.85, 0.98, 1.0),
	CharacterClass.WATCHER: Color(0.96, 0.78, 0.36, 1.0),
}

const CHARACTER_BASE_HP: Dictionary = {
	CharacterClass.IRONCLAD: 80,
	CharacterClass.SILENT: 70,
	CharacterClass.DEFECT: 75,
	CharacterClass.WATCHER: 72,
}

const CHARACTER_A14_HP_PENALTY: Dictionary = {
	CharacterClass.IRONCLAD: 5,
	CharacterClass.SILENT: 4,
	CharacterClass.DEFECT: 4,
	CharacterClass.WATCHER: 4,
}

const CHARACTER_STARTING_RELIC: Dictionary = {
	CharacterClass.IRONCLAD: "burning_blood",
	CharacterClass.SILENT: "ring_of_the_snake",
	CharacterClass.DEFECT: "cracked_core",
	CharacterClass.WATCHER: "pure_water",
}

const CHARACTER_STARTING_ORB_SLOTS: Dictionary = {
	CharacterClass.IRONCLAD: 0,
	CharacterClass.SILENT: 0,
	CharacterClass.DEFECT: 3,
	CharacterClass.WATCHER: 0,
}

const CARD_COLOR_NAMES_CN: Dictionary = {
	CardColor.RED: "S-01 · 枪械",
	CardColor.GREEN: "S-07 · 冷兵器",
	CardColor.BLUE: "M-21 · 机械",
	CardColor.PURPLE: "检修机体",
	CardColor.COLORLESS: "无色",
	CardColor.CURSE: "思想钢印",
	CardColor.STATUS: "状态",
}

const CARD_COLOR_PALETTE: Dictionary = {
	CardColor.RED: Color(0.55, 0.15, 0.13, 1.0),
	CardColor.GREEN: Color(0.15, 0.42, 0.21, 1.0),
	CardColor.BLUE: Color(0.14, 0.35, 0.56, 1.0),
	CardColor.PURPLE: Color(0.41, 0.19, 0.50, 1.0),
	CardColor.COLORLESS: Color(0.38, 0.40, 0.44, 1.0),
	CardColor.CURSE: Color(0.16, 0.13, 0.19, 1.0),
	CardColor.STATUS: Color(0.32, 0.34, 0.36, 1.0),
}

const CARD_TYPE_NAMES_CN: Dictionary = {
	CardType.ATTACK: "攻击",
	CardType.SKILL: "技能",
	CardType.POWER: "能力",
	CardType.STATUS: "状态",
	CardType.CURSE: "思想钢印",
}

const CARD_RARITY_NAMES_CN: Dictionary = {
	CardRarity.BASIC: "初始",
	CardRarity.SPECIAL: "特殊",
	CardRarity.COMMON: "普通",
	CardRarity.UNCOMMON: "罕见",
	CardRarity.RARE: "稀有",
	CardRarity.CURSE: "思想钢印",
}

const CARD_RARITY_COLORS: Dictionary = {
	CardRarity.BASIC: Color(0.68, 0.68, 0.70, 1.0),
	CardRarity.SPECIAL: Color(0.75, 0.75, 0.78, 1.0),
	CardRarity.COMMON: Color(0.74, 0.74, 0.76, 1.0),
	CardRarity.UNCOMMON: Color(0.34, 0.78, 0.94, 1.0),
	CardRarity.RARE: Color(0.98, 0.79, 0.25, 1.0),
	CardRarity.CURSE: Color(0.48, 0.32, 0.58, 1.0),
}

const RELIC_TIER_NAMES_CN: Dictionary = {
	RelicTier.STARTER: "初始遗物",
	RelicTier.COMMON: "普通遗物",
	RelicTier.UNCOMMON: "罕见遗物",
	RelicTier.RARE: "稀有遗物",
	RelicTier.BOSS: "首领遗物",
	RelicTier.SHOP: "黑市遗物",
	RelicTier.SPECIAL: "特殊遗物",
}

const RELIC_TIER_COLORS: Dictionary = {
	RelicTier.STARTER: Color(0.76, 0.74, 0.70, 1.0),
	RelicTier.COMMON: Color(0.78, 0.78, 0.80, 1.0),
	RelicTier.UNCOMMON: Color(0.36, 0.78, 0.94, 1.0),
	RelicTier.RARE: Color(0.98, 0.78, 0.24, 1.0),
	RelicTier.BOSS: Color(0.92, 0.34, 0.28, 1.0),
	RelicTier.SHOP: Color(0.45, 0.85, 0.68, 1.0),
	RelicTier.SPECIAL: Color(0.84, 0.56, 0.96, 1.0),
}

const POTION_RARITY_NAMES_CN: Dictionary = {
	PotionRarity.COMMON: "普通针剂",
	PotionRarity.UNCOMMON: "罕见针剂",
	PotionRarity.RARE: "稀有针剂",
}

const ROOM_TYPE_NAMES_CN: Dictionary = {
	RoomType.MONSTER: "敌人",
	RoomType.ELITE: "精英",
	RoomType.BOSS: "首领",
	RoomType.REST: "维修工作台",
	RoomType.SHOP: "拾荒黑市",
	RoomType.TREASURE: "物资箱",
	RoomType.EVENT: "未知",
	RoomType.NEOW: "西西弗斯的通讯",
}

const ROOM_TYPE_SYMBOLS: Dictionary = {
	RoomType.MONSTER: "M",
	RoomType.ELITE: "E",
	RoomType.BOSS: "B",
	RoomType.REST: "R",
	RoomType.SHOP: "$",
	RoomType.TREASURE: "T",
	RoomType.EVENT: "?",
	RoomType.NEOW: "N",
}

const INTENT_NAMES_CN: Dictionary = {
	IntentType.ATTACK: "攻击",
	IntentType.ATTACK_BUFF: "攻击并强化",
	IntentType.ATTACK_DEBUFF: "攻击并施加负面效果",
	IntentType.ATTACK_DEFEND: "攻击并格挡",
	IntentType.BUFF: "强化",
	IntentType.DEBUFF: "施加负面效果",
	IntentType.STRONG_DEBUFF: "施加严重负面效果",
	IntentType.DEFEND: "格挡",
	IntentType.DEFEND_BUFF: "格挡并强化",
	IntentType.DEFEND_DEBUFF: "格挡并施加负面效果",
	IntentType.ESCAPE: "逃跑",
	IntentType.MAGIC: "未知策略",
	IntentType.SLEEP: "沉睡",
	IntentType.STUN: "击晕",
	IntentType.UNKNOWN: "未知",
}

const ORB_NAMES_CN: Dictionary = {
	OrbType.LIGHTNING: "电弧",
	OrbType.FROST: "冷凝",
	OrbType.DARK: "蓄压",
	OrbType.PLASMA: "等离子",
}

const ORB_COLORS: Dictionary = {
	OrbType.LIGHTNING: Color(0.98, 0.88, 0.28, 1.0),
	OrbType.FROST: Color(0.48, 0.88, 1.0, 1.0),
	OrbType.DARK: Color(0.58, 0.28, 0.84, 1.0),
	OrbType.PLASMA: Color(0.32, 0.96, 0.90, 1.0),
}

const STANCE_NAMES_CN: Dictionary = {
	StanceType.NONE: "标准模式",
	StanceType.CALM: "待机",
	StanceType.WRATH: "强攻",
	StanceType.DIVINITY: "超限",
}

const STANCE_COLORS: Dictionary = {
	StanceType.NONE: Color(0.60, 0.60, 0.65, 1.0),
	StanceType.CALM: Color(0.28, 0.68, 0.96, 1.0),
	StanceType.WRATH: Color(0.96, 0.24, 0.22, 1.0),
	StanceType.DIVINITY: Color(0.96, 0.72, 0.98, 1.0),
}

const KEY_NAMES_CN: Dictionary = {
	KeyType.RUBY: "红区通行证",
	KeyType.EMERALD: "绿区通行证",
	KeyType.SAPPHIRE: "蓝区通行证",
}

const KEY_COLORS: Dictionary = {
	KeyType.RUBY: Color(0.92, 0.22, 0.24, 1.0),
	KeyType.EMERALD: Color(0.22, 0.86, 0.42, 1.0),
	KeyType.SAPPHIRE: Color(0.26, 0.56, 0.98, 1.0),
}

const ACT_NAMES_CN: Dictionary = {
	1: "第一幕 · 底层",
	2: "第二幕 · 中层",
	3: "第三幕 · 高层",
	4: "高层 · 终产者辖区",
}

const TOWER_FLOORS = preload("res://scripts/data/tower_floors.gd")
static var FLOOR_STYLES: Array[String] = TOWER_FLOORS.strings_for("name_cn")
static var STATION_REPORTS: Array[String] = TOWER_FLOORS.strings_for("report")

const ASCENSION_DESCRIPTIONS_CN: Dictionary = {
	0: "标准难度",
	1: "1. 精英更加频繁地出现。",
	2: "2. 普通敌人更加致命。",
	3: "3. 精英更加致命。",
	4: "4. 首领更加致命。",
	5: "5. 首领战后的生命回复减少。",
	6: "6. 开始游戏时失去10%生命值。",
	7: "7. 普通敌人更加坚韧。",
	8: "8. 精英更加坚韧。",
	9: "9. 首领更加坚韧。",
	10: "10. 开局自带思想钢印牌“进阶限额”。",
	11: "11. 针剂栏位减少1个。",
	12: "12. 升级过的卡牌出现概率降低。",
	13: "13. 首领掉落的信用点减少。",
	14: "14. 最大生命值降低。",
	15: "15. 不利事件增多。",
	16: "16. 黑市价格上涨10%。",
	17: "17. 普通敌人的行动更具挑战性。",
	18: "18. 精英敌人的行动更具挑战性。",
	19: "19. 首领的行动更具挑战性。",
	20: "20. 第三幕需要连续挑战两位首领。",
}

# ==============================================================================
# 辅助查询函数
# ==============================================================================
static func get_character_name_cn(char_class: int) -> String:
	return str(CHARACTER_NAMES_CN.get(char_class, "未知角色"))


static func get_character_id(char_class: int) -> String:
	return str(CHARACTER_IDS.get(char_class, "ironclad"))


static func get_character_color(char_class: int) -> Color:
	var c: Variant = CHARACTER_COLORS.get(char_class, Color.WHITE)
	return c as Color if c is Color else Color.WHITE


static func get_character_card_color(char_class: int) -> int:
	match char_class:
		CharacterClass.IRONCLAD:
			return CardColor.RED
		CharacterClass.SILENT:
			return CardColor.GREEN
		CharacterClass.DEFECT:
			return CardColor.BLUE
		CharacterClass.WATCHER:
			return CardColor.PURPLE
	return CardColor.RED


static func get_starting_max_hp(char_class: int, ascension: int) -> int:
	var base_hp: int = int(CHARACTER_BASE_HP.get(char_class, 80))
	if ascension >= 14:
		base_hp -= int(CHARACTER_A14_HP_PENALTY.get(char_class, 4))
	return maxi(1, base_hp)


static func get_starting_hp(char_class: int, ascension: int) -> int:
	var max_hp: int = get_starting_max_hp(char_class, ascension)
	if ascension >= 6:
		return maxi(1, int(floor(float(max_hp) * 0.9 + 0.5)))
	return max_hp


static func get_starting_potion_slots(ascension: int) -> int:
	return A11_POTION_SLOTS if ascension >= 11 else BASE_POTION_SLOTS


static func get_starting_relic_id(char_class: int, runner_cards: bool = false) -> String:
	if runner_cards and char_class == CharacterClass.DEFECT:
		return "r02_calibration_seal"
	return str(CHARACTER_STARTING_RELIC.get(char_class, "burning_blood"))


static func get_starting_orb_slots(char_class: int) -> int:
	return int(CHARACTER_STARTING_ORB_SLOTS.get(char_class, 0))


static func get_runner_starting_deck_ids(char_class: int, ascension: int) -> Array[String]:
	var prefix: String = {CharacterClass.IRONCLAD: "r01", CharacterClass.DEFECT: "r02", CharacterClass.SILENT: "r03"}.get(char_class, "")
	if prefix.is_empty():
		return get_starting_deck_ids(char_class, ascension)
	var deck: Array[String] = []
	for number: int in range(1, 5):
		for _copy: int in range(5 - number):
			deck.append("%s_%02d" % [prefix, number])
	if ascension >= 10:
		deck.append("ascenders_bane")
	return deck


static func get_chassis_starting_deck_ids(char_class: int, ascension: int) -> Array[String]:
	var deck: Array[String] = []
	var lineup: Dictionary
	match char_class:
		CharacterClass.IRONCLAD:
			lineup = {"s01_burst": 4, "s01_cover": 4, "s01_tag": 2}
		CharacterClass.DEFECT:
			lineup = {"m21_probe": 4, "m21_screen": 4, "m21_relay": 2}
		CharacterClass.SILENT:
			lineup = {"s07_cut": 4, "s07_step": 4, "s07_guard": 2}
		_:
			return get_starting_deck_ids(char_class, ascension)
	for card_id: String in lineup:
		for _i: int in int(lineup[card_id]):
			deck.append(card_id)
	if ascension >= 10:
		deck.append("ascenders_bane")
	return deck


static func get_starting_deck_ids(char_class: int, ascension: int) -> Array[String]:
	var deck: Array[String] = []
	match char_class:
		CharacterClass.IRONCLAD:
			for _i: int in range(5):
				deck.append("strike_r")
			for _i: int in range(4):
				deck.append("defend_r")
			deck.append("bash")
		CharacterClass.SILENT:
			for _i: int in range(5):
				deck.append("strike_g")
			for _i: int in range(5):
				deck.append("defend_g")
			deck.append("survivor")
			deck.append("neutralize")
		CharacterClass.DEFECT:
			for _i: int in range(4):
				deck.append("strike_b")
			for _i: int in range(4):
				deck.append("defend_b")
			deck.append("zap")
			deck.append("dualcast")
		CharacterClass.WATCHER:
			for _i: int in range(4):
				deck.append("strike_p")
			for _i: int in range(4):
				deck.append("defend_p")
			deck.append("eruption")
			deck.append("vigilance")
	if ascension >= 10:
		deck.append("ascenders_bane")
	return deck


static func get_act_name_cn(act: int) -> String:
	return str(ACT_NAMES_CN.get(act, "未知层数"))


static func get_card_type_name_cn(card_type: int) -> String:
	return str(CARD_TYPE_NAMES_CN.get(card_type, "技能"))


static func get_card_rarity_name_cn(rarity: int) -> String:
	return str(CARD_RARITY_NAMES_CN.get(rarity, "普通"))


static func get_card_color_bg(card_color: int) -> Color:
	var c: Variant = CARD_COLOR_PALETTE.get(card_color, Color(0.3, 0.3, 0.34, 1.0))
	return c as Color if c is Color else Color(0.3, 0.3, 0.34, 1.0)


static func get_card_rarity_color(rarity: int) -> Color:
	var c: Variant = CARD_RARITY_COLORS.get(rarity, Color.WHITE)
	return c as Color if c is Color else Color.WHITE


static func get_relic_tier_name_cn(tier: int) -> String:
	return str(RELIC_TIER_NAMES_CN.get(tier, "遗物"))


static func get_relic_tier_color(tier: int) -> Color:
	var c: Variant = RELIC_TIER_COLORS.get(tier, Color.WHITE)
	return c as Color if c is Color else Color.WHITE


static func get_room_name_cn(room_type: int) -> String:
	return str(ROOM_TYPE_NAMES_CN.get(room_type, "未知"))


static func get_orb_name_cn(orb_type: int) -> String:
	return str(ORB_NAMES_CN.get(orb_type, "充能模块"))


static func get_stance_name_cn(stance_type: int) -> String:
	return str(STANCE_NAMES_CN.get(stance_type, "标准模式"))


static func get_key_name_cn(key_type: int) -> String:
	return str(KEY_NAMES_CN.get(key_type, "钥匙"))


# ==============================================================================
# 进阶（Ascension 0-20）规则查询
# ==============================================================================
static func get_ascension_description_cn(level: int) -> String:
	var clamped: int = clampi(level, 0, MAX_ASCENSION)
	return str(ASCENSION_DESCRIPTIONS_CN.get(clamped, ""))


static func get_elite_spawn_multiplier(ascension: int) -> float:
	return 1.6 if ascension >= 1 else 1.0


static func is_enemy_damage_buffed(category: int, ascension: int) -> bool:
	match category:
		EnemyCategory.NORMAL:
			return ascension >= 2
		EnemyCategory.ELITE:
			return ascension >= 3
		EnemyCategory.BOSS:
			return ascension >= 4
		EnemyCategory.MINION:
			return ascension >= 2
	return false


static func is_enemy_hp_buffed(category: int, ascension: int) -> bool:
	match category:
		EnemyCategory.NORMAL:
			return ascension >= 7
		EnemyCategory.ELITE:
			return ascension >= 8
		EnemyCategory.BOSS:
			return ascension >= 9
		EnemyCategory.MINION:
			return ascension >= 7
	return false


static func is_enemy_ai_buffed(category: int, ascension: int) -> bool:
	match category:
		EnemyCategory.NORMAL:
			return ascension >= 17
		EnemyCategory.ELITE:
			return ascension >= 18
		EnemyCategory.BOSS:
			return ascension >= 19
		EnemyCategory.MINION:
			return ascension >= 17
	return false


static func get_boss_heal_missing_ratio(ascension: int) -> float:
	return 0.75 if ascension >= 5 else 1.0


static func get_upgraded_card_chance(act: int, ascension: int) -> float:
	if act <= 1:
		return 0.0
	var base_chance: float = 0.25 if act == 2 else 0.50
	if ascension >= 12:
		base_chance *= 0.5
	return base_chance


static func get_boss_gold_multiplier(ascension: int) -> float:
	return 0.75 if ascension >= 13 else 1.0


static func is_unfavorable_events(ascension: int) -> bool:
	return ascension >= 15


static func get_shop_price_multiplier(ascension: int) -> float:
	return 1.1 if ascension >= 16 else 1.0


static func is_double_act3_boss(ascension: int) -> bool:
	return ascension >= 20


static func is_attack_intent(intent_type: int) -> bool:
	return (
		intent_type == IntentType.ATTACK
		or intent_type == IntentType.ATTACK_BUFF
		or intent_type == IntentType.ATTACK_DEBUFF
		or intent_type == IntentType.ATTACK_DEFEND
	)
