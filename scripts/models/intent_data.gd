class_name IntentData
extends RefCounted
## 敌人单回合意图数据结构。

var type: int = STS.IntentType.UNKNOWN
var move_id: String = ""
var move_name_cn: String = ""
var base_damage: int = 0
var hits: int = 1
var block: int = 0
var effects: Array[Dictionary] = []
var is_multi_hit: bool = false


func is_attack() -> bool:
	return STS.is_attack_intent(type)


func get_total_base_damage() -> int:
	if not is_attack():
		return 0
	return base_damage * maxi(1, hits)


func duplicate_intent() -> IntentData:
	var copy: IntentData = IntentData.new()
	copy.type = type
	copy.move_id = move_id
	copy.move_name_cn = move_name_cn
	copy.base_damage = base_damage
	copy.hits = hits
	copy.block = block
	copy.is_multi_hit = is_multi_hit
	for eff: Dictionary in effects:
		copy.effects.append(eff.duplicate(true))
	return copy


func to_dict() -> Dictionary:
	var eff_arr: Array = []
	for eff: Dictionary in effects:
		eff_arr.append(eff.duplicate(true))
	return {
		"type": type,
		"move_id": move_id,
		"move_name_cn": move_name_cn,
		"base_damage": base_damage,
		"hits": hits,
		"block": block,
		"effects": eff_arr,
		"is_multi_hit": is_multi_hit,
	}


static func from_dict(d: Dictionary) -> IntentData:
	var intent: IntentData = IntentData.new()
	intent.type = int(d.get("type", STS.IntentType.UNKNOWN))
	intent.move_id = str(d.get("move_id", ""))
	intent.move_name_cn = str(d.get("move_name_cn", ""))
	intent.base_damage = int(d.get("base_damage", 0))
	intent.hits = maxi(1, int(d.get("hits", 1)))
	intent.block = int(d.get("block", 0))
	intent.is_multi_hit = bool(d.get("is_multi_hit", intent.hits > 1))
	var raw_eff: Variant = d.get("effects", [])
	if raw_eff is Array:
		for item: Variant in raw_eff as Array:
			if item is Dictionary:
				intent.effects.append((item as Dictionary).duplicate(true))
	return intent
