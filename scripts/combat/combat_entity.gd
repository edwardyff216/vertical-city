class_name CombatEntity
extends RefCounted
## 战斗实体基类（玩家与敌人共享 HP / MaxHP / Block / Powers / 存活标记）。

var entity_id: String = ""
var display_name: String = ""
var is_player: bool = false

var hp: int = 1
var max_hp: int = 1
var block: int = 0

var is_dead: bool = false
var is_escaped: bool = false
## 半死状态（暗影团生命连接 / 觉醒者一阶段等待复活）。
var half_dead: bool = false

## 状态/能力字典：power_id -> int 层数。
var powers: Dictionary = {}
## 刚刚施加标记：防止敌方回合施加的易伤/虚弱/脆弱在同一回合末立刻衰减。
var just_applied: Dictionary = {}
## 能力附加运行时数据（如 the_bomb 计时列表、invincible_remaining、malleable_current、deva_energy 等）。
var power_meta: Dictionary = {}

## 统计字段。
var hp_lost_this_combat: int = 0
var hp_lost_this_turn: int = 0
var unblocked_hits_this_turn: int = 0
var damage_taken_this_turn: int = 0
var world_pos: Vector2 = Vector2.ZERO


func is_alive() -> bool:
	return not is_dead and not is_escaped and not half_dead and hp > 0


func is_targetable() -> bool:
	return is_alive()


func has_power(power_id: String) -> bool:
	return powers.has(power_id) and int(powers[power_id]) != 0


func get_power(power_id: String) -> int:
	if not powers.has(power_id):
		return 0
	return int(powers[power_id])


func set_power_raw(power_id: String, amount: int, remove_at_zero: bool = true) -> void:
	if amount == 0 and remove_at_zero:
		powers.erase(power_id)
		just_applied.erase(power_id)
		return
	powers[power_id] = amount


func remove_power_raw(power_id: String) -> void:
	powers.erase(power_id)
	just_applied.erase(power_id)


func get_power_ids_sorted() -> Array[String]:
	var ids: Array[String] = []
	for k: Variant in powers.keys():
		ids.append(str(k))
	ids.sort()
	return ids


func get_hp_ratio() -> float:
	if max_hp <= 0:
		return 0.0
	return clampf(float(hp) / float(max_hp), 0.0, 1.0)


func reset_entity_turn_damage() -> void:
	hp_lost_this_turn = 0
	unblocked_hits_this_turn = 0
	damage_taken_this_turn = 0
