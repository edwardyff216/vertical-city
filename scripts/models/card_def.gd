class_name CardDef
extends RefCounted
## 卡牌静态定义（只读模板，对应 DataRegistry.cards）。

var id: String = ""
var name_cn: String = ""
var name_en: String = ""
var element: String = ""
var attack_type: String = ""
var styles: PackedStringArray = []
var prototype_pool: bool = false
var color: int = STS.CardColor.RED
var type: int = STS.CardType.ATTACK
var rarity: int = STS.CardRarity.COMMON
var target: int = STS.CardTarget.ENEMY

## 基础费用：-1 表示 X 费，-2 表示无法打出。
var cost: int = 1
## 升级后费用：-99（STS.COST_UNCHANGED）表示费用不变。
var upgraded_cost: int = STS.COST_UNCHANGED

var base_damage: int = 0
var up_damage: int = 0
var base_block: int = 0
var up_block: int = 0
var base_magic: int = 0
var up_magic: int = 0
var base_magic2: int = 0
var up_magic2: int = 0
var hits: int = 1
var up_hits: int = 0

var exhaust: bool = false
var _has_up_exhaust: bool = false
var up_exhaust: bool = false:
	set(value):
		up_exhaust = value
		_has_up_exhaust = true

var ethereal: bool = false
var _has_up_ethereal: bool = false
var up_ethereal: bool = false:
	set(value):
		up_ethereal = value
		_has_up_ethereal = true

var innate: bool = false
var _has_up_innate: bool = false
var up_innate: bool = false:
	set(value):
		up_innate = value
		_has_up_innate = true

var retain: bool = false
var _has_up_retain: bool = false
var up_retain: bool = false:
	set(value):
		up_retain = value
		_has_up_retain = true

var unplayable: bool = false
var multi_upgrade: bool = false

## 描述文本，支持 !D! !B! !M! !M2! !H! 动态占位符。
var description_cn: String = ""
var upgraded_description_cn: String = ""
var flavor_cn: String = ""

## 效果指令列表（详见 ARCHITECTURE.md 效果指令 Schema）。
var effects: Array[Dictionary] = []
var upgraded_effects: Array[Dictionary] = []

## 特殊标签，如 strike / healing / starter / shiv / playable_cond:only_attacks 等。
var special_tags: PackedStringArray = PackedStringArray()

var art_id: String = ""
var flavor_color: Color = Color(0.55, 0.15, 0.13, 1.0)


func get_cost(upgrade_level: int = 0) -> int:
	if unplayable or cost == STS.COST_UNPLAYABLE:
		return STS.COST_UNPLAYABLE
	if upgrade_level > 0 and upgraded_cost != STS.COST_UNCHANGED:
		return upgraded_cost
	return cost


func get_damage(upgrade_level: int = 0) -> int:
	if upgrade_level <= 0:
		return base_damage
	if multi_upgrade:
		if id == "searing_blow":
			# 1:1 灼热攻击公式：12 + n * (n + 7) / 2
			@warning_ignore("integer_division")
			return base_damage + (upgrade_level * (upgrade_level + 7)) / 2
		return base_damage + up_damage * upgrade_level
	return base_damage + up_damage


func get_block(upgrade_level: int = 0) -> int:
	if upgrade_level <= 0:
		return base_block
	if multi_upgrade:
		return base_block + up_block * upgrade_level
	return base_block + up_block


func get_magic(upgrade_level: int = 0) -> int:
	if upgrade_level <= 0:
		return base_magic
	if multi_upgrade:
		return base_magic + up_magic * upgrade_level
	return base_magic + up_magic


func get_magic2(upgrade_level: int = 0) -> int:
	if upgrade_level <= 0:
		return base_magic2
	if multi_upgrade:
		return base_magic2 + up_magic2 * upgrade_level
	return base_magic2 + up_magic2


func get_hits(upgrade_level: int = 0) -> int:
	if upgrade_level <= 0:
		return hits
	return maxi(1, hits + up_hits)


func is_exhaust(upgrade_level: int = 0) -> bool:
	if upgrade_level > 0 and _has_up_exhaust:
		return up_exhaust
	return exhaust


func is_ethereal(upgrade_level: int = 0) -> bool:
	if upgrade_level > 0 and _has_up_ethereal:
		return up_ethereal
	return ethereal


func is_innate(upgrade_level: int = 0) -> bool:
	if upgrade_level > 0 and _has_up_innate:
		return up_innate
	return innate


func is_retain(upgrade_level: int = 0) -> bool:
	if upgrade_level > 0 and _has_up_retain:
		return up_retain
	return retain


func get_effects(upgrade_level: int = 0) -> Array[Dictionary]:
	if upgrade_level > 0 and not upgraded_effects.is_empty():
		return upgraded_effects
	return effects


func get_raw_description(upgrade_level: int = 0) -> String:
	if upgrade_level > 0 and not upgraded_description_cn.is_empty():
		return upgraded_description_cn
	return description_cn


func format_description(
	upgrade_level: int = 0,
	dyn_damage: int = -9999,
	dyn_block: int = -9999,
	dyn_magic: int = -9999,
	dyn_magic2: int = -9999,
	use_bbcode: bool = false
) -> String:
	var base_d: int = get_damage(upgrade_level)
	var base_b: int = get_block(upgrade_level)
	var base_m: int = get_magic(upgrade_level)
	var base_m2: int = get_magic2(upgrade_level)
	var base_h: int = get_hits(upgrade_level)

	var d_val: int = base_d if dyn_damage == -9999 else dyn_damage
	var b_val: int = base_b if dyn_block == -9999 else dyn_block
	var m_val: int = base_m if dyn_magic == -9999 else dyn_magic
	var m2_val: int = base_m2 if dyn_magic2 == -9999 else dyn_magic2

	var text: String = get_raw_description(upgrade_level)
	text = text.replace("!D!", _fmt_num(d_val, base_d, use_bbcode))
	text = text.replace("!B!", _fmt_num(b_val, base_b, use_bbcode))
	text = text.replace("!M!", _fmt_num(m_val, base_m, use_bbcode))
	text = text.replace("!M2!", _fmt_num(m2_val, base_m2, use_bbcode))
	text = text.replace("!H!", str(base_h))
	return text


static func _fmt_num(val: int, base_val: int, use_bbcode: bool) -> String:
	if not use_bbcode or val == base_val:
		return str(val)
	if val > base_val:
		return "[color=#6be675]%d[/color]" % val
	return "[color=#f26d6d]%d[/color]" % val


func has_tag(tag: String) -> bool:
	return special_tags.has(tag)


func get_playable_condition() -> String:
	for tag: String in special_tags:
		if tag.begins_with("playable_cond:"):
			return tag.substr(14)
	return ""


func to_text_contract(upgrade_level: int = 0) -> Dictionary:
	return {"name": name_cn, "effectText": format_description(upgrade_level).replace("\n", " "), "flavorText": flavor_cn}


static func from_dict(d: Dictionary) -> CardDef:
	var c: CardDef = CardDef.new()
	c.id = str(d.get("id", ""))
	c.name_cn = str(d.get("name", d.get("name_cn", c.id)))
	c.name_en = str(d.get("name_en", ""))
	c.element = str(d.get("element", ""))
	c.attack_type = str(d.get("attack_type", ""))
	c.styles = PackedStringArray(d.get("styles", []))
	c.prototype_pool = bool(d.get("prototype_pool", false))
	c.color = int(d.get("color", STS.CardColor.RED))
	c.type = int(d.get("type", STS.CardType.ATTACK))
	c.rarity = int(d.get("rarity", STS.CardRarity.COMMON))
	c.target = int(d.get("target", STS.CardTarget.ENEMY))
	c.cost = int(d.get("cost", 1))
	c.upgraded_cost = int(d.get("upgraded_cost", STS.COST_UNCHANGED))
	c.base_damage = int(d.get("base_damage", 0))
	c.up_damage = int(d.get("up_damage", 0))
	c.base_block = int(d.get("base_block", 0))
	c.up_block = int(d.get("up_block", 0))
	c.base_magic = int(d.get("base_magic", 0))
	c.up_magic = int(d.get("up_magic", 0))
	c.base_magic2 = int(d.get("base_magic2", 0))
	c.up_magic2 = int(d.get("up_magic2", 0))
	c.hits = int(d.get("hits", 1))
	c.up_hits = int(d.get("up_hits", 0))

	c.exhaust = bool(d.get("exhaust", false))
	if d.has("up_exhaust"):
		c.up_exhaust = bool(d.get("up_exhaust", c.exhaust))
	c.ethereal = bool(d.get("ethereal", false))
	if d.has("up_ethereal"):
		c.up_ethereal = bool(d.get("up_ethereal", c.ethereal))
	c.innate = bool(d.get("innate", false))
	if d.has("up_innate"):
		c.up_innate = bool(d.get("up_innate", c.innate))
	c.retain = bool(d.get("retain", false))
	if d.has("up_retain"):
		c.up_retain = bool(d.get("up_retain", c.retain))

	c.unplayable = bool(d.get("unplayable", c.cost == STS.COST_UNPLAYABLE))
	c.multi_upgrade = bool(d.get("multi_upgrade", false))
	c.description_cn = str(d.get("effectText", d.get("description_cn", "")))
	c.upgraded_description_cn = str(d.get("upgraded_description_cn", ""))
	c.flavor_cn = str(d.get("flavorText", d.get("flavor_cn", "")))

	var raw_eff: Variant = d.get("effects", [])
	if raw_eff is Array:
		for item: Variant in raw_eff as Array:
			if item is Dictionary:
				c.effects.append((item as Dictionary).duplicate(true))

	var raw_up_eff: Variant = d.get("upgraded_effects", [])
	if raw_up_eff is Array:
		for item: Variant in raw_up_eff as Array:
			if item is Dictionary:
				c.upgraded_effects.append((item as Dictionary).duplicate(true))

	var raw_tags: Variant = d.get("special_tags", PackedStringArray())
	if raw_tags is PackedStringArray:
		c.special_tags = (raw_tags as PackedStringArray).duplicate()
	elif raw_tags is Array:
		var tags: PackedStringArray = PackedStringArray()
		for t: Variant in raw_tags as Array:
			tags.append(str(t))
		c.special_tags = tags

	c.art_id = str(d.get("art_id", c.id))
	var raw_col: Variant = d.get("flavor_color", null)
	if raw_col is Color:
		c.flavor_color = raw_col as Color
	elif raw_col is String:
		c.flavor_color = Color.from_string(raw_col as String, STS.get_card_color_bg(c.color))
	else:
		c.flavor_color = STS.get_card_color_bg(c.color)
	return c
