class_name PotionDef
extends RefCounted
## 药水静态定义（对应 DataRegistry.potions）。

var id: String = ""
var name_cn: String = ""
var name_en: String = ""
var rarity: int = STS.PotionRarity.COMMON
## -1 表示全职业可用，否则对应 STS.CharacterClass。
var character_lock: int = -1
var target: int = STS.CardTarget.NONE
## 基础效能（受遗物 sacred_bark 圣树皮翻倍）。
var base_potency: int = 0
var scales_with_sacred_bark: bool = true
## 支持 {potency} 或 !P! 动态占位符。
var description_cn: String = ""
var flavor_cn: String = ""
var color_primary: Color = Color(0.85, 0.25, 0.25, 1.0)
var color_secondary: Color = Color(0.98, 0.65, 0.45, 1.0)
var bottle_shape: String = "round"
var can_use_in_combat: bool = true
var can_use_out_of_combat: bool = false
var effects: Array[Dictionary] = []


func matches_character(char_class: int) -> bool:
	return character_lock == -1 or character_lock == char_class


func get_potency(has_sacred_bark: bool = false) -> int:
	if has_sacred_bark and scales_with_sacred_bark:
		return base_potency * 2
	return base_potency


func get_formatted_description(has_sacred_bark: bool = false) -> String:
	var p: int = get_potency(has_sacred_bark)
	var text: String = description_cn
	text = text.replace("{potency}", str(p))
	text = text.replace("!P!", str(p))
	return text


static func from_dict(d: Dictionary) -> PotionDef:
	var p: PotionDef = PotionDef.new()
	p.id = str(d.get("id", ""))
	p.name_cn = str(d.get("name_cn", p.id))
	p.name_en = str(d.get("name_en", ""))
	p.rarity = int(d.get("rarity", STS.PotionRarity.COMMON))
	p.character_lock = int(d.get("character_lock", -1))
	p.target = int(d.get("target", STS.CardTarget.NONE))
	p.base_potency = int(d.get("base_potency", 0))
	p.scales_with_sacred_bark = bool(d.get("scales_with_sacred_bark", true))
	p.description_cn = str(d.get("description_cn", ""))
	p.flavor_cn = str(d.get("flavor_cn", ""))
	p.color_primary = _parse_color(d.get("color_primary", null), Color(0.85, 0.25, 0.25, 1.0))
	p.color_secondary = _parse_color(d.get("color_secondary", null), Color(0.98, 0.65, 0.45, 1.0))
	p.bottle_shape = str(d.get("bottle_shape", "round"))
	p.can_use_in_combat = bool(d.get("can_use_in_combat", true))
	p.can_use_out_of_combat = bool(d.get("can_use_out_of_combat", false))

	var raw_eff: Variant = d.get("effects", [])
	if raw_eff is Array:
		for item: Variant in raw_eff as Array:
			if item is Dictionary:
				p.effects.append((item as Dictionary).duplicate(true))
	return p


static func _parse_color(val: Variant, fallback: Color) -> Color:
	if val is Color:
		return val as Color
	if val is String:
		return Color.from_string(val as String, fallback)
	return fallback
