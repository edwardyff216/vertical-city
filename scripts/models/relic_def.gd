class_name RelicDef
extends RefCounted
## 遗物静态定义（对应 DataRegistry.relics）。

var id: String = ""
var name_cn: String = ""
var name_en: String = ""
var tier: int = STS.RelicTier.COMMON
## -1 表示全职业可用，否则对应 STS.CharacterClass。
var character_lock: int = -1
var description_cn: String = ""
var flavor_cn: String = ""
var icon_id: String = ""
var has_counter: bool = false
var default_counter: int = -1
## 若为 Boss 替换初始遗物（如黑暗之血替换燃烧之血），填写被替换遗物 ID。
var replaces_relic: String = ""
## 限定出现的幕数；空表示所有幕均可出现。
var allowed_acts: PackedInt32Array = PackedInt32Array()
## 声明式钩子表，如 {"on_combat_start": [...], "on_victory": [...], "on_card_play": [...]}。
var hooks: Dictionary = {}


func matches_character(char_class: int) -> bool:
	return character_lock == -1 or character_lock == char_class


func can_spawn_in_act(act: int) -> bool:
	if allowed_acts.is_empty():
		return true
	return allowed_acts.has(act)


static func from_dict(d: Dictionary) -> RelicDef:
	var r: RelicDef = RelicDef.new()
	r.id = str(d.get("id", ""))
	r.name_cn = str(d.get("name_cn", r.id))
	r.name_en = str(d.get("name_en", ""))
	r.tier = int(d.get("tier", STS.RelicTier.COMMON))
	r.character_lock = int(d.get("character_lock", -1))
	r.description_cn = str(d.get("description_cn", ""))
	r.flavor_cn = str(d.get("flavor_cn", ""))
	r.icon_id = str(d.get("icon_id", r.id))
	r.has_counter = bool(d.get("has_counter", false))
	r.default_counter = int(d.get("default_counter", 0 if r.has_counter else -1))
	r.replaces_relic = str(d.get("replaces_relic", ""))

	var raw_acts: Variant = d.get("allowed_acts", PackedInt32Array())
	if raw_acts is PackedInt32Array:
		r.allowed_acts = (raw_acts as PackedInt32Array).duplicate()
	elif raw_acts is Array:
		var acts_arr: PackedInt32Array = PackedInt32Array()
		for a: Variant in raw_acts as Array:
			acts_arr.append(int(a))
		r.allowed_acts = acts_arr

	var raw_hooks: Variant = d.get("hooks", {})
	if raw_hooks is Dictionary:
		r.hooks = (raw_hooks as Dictionary).duplicate(true)
	return r
