class_name EnemyCombatant
extends CombatEntity
## 敌人战斗实体：意图、招式历史、多形态/睡眠/击晕/分裂/复活/被盗金币/火焰精英状态。

var enemy_id: String = ""
var index: int = 0
var formation_rank: int = 0
var element_stacks: Dictionary = {}
var def: EnemyDef = null
var category: int = STS.EnemyCategory.NORMAL

var current_intent: IntentData = null
var move_history: Array[String] = []
var turn_count: int = 0

## 形态与特殊状态。
var phase: int = 1
var is_asleep: bool = false
var sleep_turns: int = 0
var is_stunned: bool = false
var is_minion: bool = false
var is_burning_elite: bool = false
var burning_buff_type: String = ""

## 分裂（史莱姆老大 / 大型史莱姆）。
var can_split: bool = false
var split_triggered: bool = false
var split_spawn_ids: Array[String] = []

## 复活（暗影团 / 觉醒者）。
var revive_turns: int = 0

## 守护者模式切换累计伤害与阈值。
var mode_shift_damage: int = 0
var mode_shift_threshold: int = 30

## 偷窃金币与青铜球凝滞偷牌。
var stolen_gold: int = 0
var stasis_card: CardInstance = null

## 终幕矛与盾背击标记。
var is_behind_player: bool = false

## 各怪物专属 AI 状态字典。
var custom_state: Dictionary = {}


func core_exposed(turn_num: int) -> bool:
	return int(custom_state.get("exposed_turn", -1)) == turn_num


func _init(p_enemy_id: String = "", p_index: int = 0) -> void:
	enemy_id = p_enemy_id
	index = p_index
	formation_rank = p_index
	entity_id = "enemy_%d" % p_index
	is_player = false
	current_intent = IntentData.new()


static func from_enemy_def(
	edef: EnemyDef,
	slot_index: int,
	ascension: int,
	rng: SpireRng
) -> EnemyCombatant:
	var e: EnemyCombatant = EnemyCombatant.new(edef.id, slot_index)
	e.def = edef
	e.display_name = edef.name_cn if not edef.name_cn.is_empty() else edef.id
	e.category = edef.category
	e.is_minion = edef.is_minion or edef.category == STS.EnemyCategory.MINION
	var rolled_hp: int = maxi(1, edef.roll_max_hp(ascension, rng))
	e.max_hp = rolled_hp
	e.hp = rolled_hp
	e.world_pos = Vector2(1280.0 + float(slot_index) * 210.0, 610.0 + edef.offset_y)
	_init_special_flags(e, ascension)
	return e


static func create_fallback(
	p_enemy_id: String,
	slot_index: int,
	p_max_hp: int = 40,
	p_category: int = STS.EnemyCategory.NORMAL
) -> EnemyCombatant:
	var e: EnemyCombatant = EnemyCombatant.new(p_enemy_id, slot_index)
	e.display_name = p_enemy_id
	e.category = p_category
	e.is_minion = p_category == STS.EnemyCategory.MINION
	e.max_hp = maxi(1, p_max_hp)
	e.hp = e.max_hp
	e.world_pos = Vector2(1280.0 + float(slot_index) * 210.0, 610.0)
	_init_special_flags(e, 0)
	return e


static func _init_special_flags(e: EnemyCombatant, ascension: int) -> void:
	match e.enemy_id:
		"slime_boss":
			e.can_split = true
			e.split_spawn_ids = ["acid_slime_l", "spike_slime_l"]
		"acid_slime_l":
			e.can_split = true
			e.split_spawn_ids = ["acid_slime_m", "acid_slime_m"]
		"spike_slime_l":
			e.can_split = true
			e.split_spawn_ids = ["spike_slime_m", "spike_slime_m"]
		"the_guardian":
			e.phase = 1
			if ascension >= 19:
				e.mode_shift_threshold = 40
			elif ascension >= 9:
				e.mode_shift_threshold = 35
			else:
				e.mode_shift_threshold = 30
			e.mode_shift_damage = 0
		"lagavulin":
			e.is_asleep = true
			e.sleep_turns = 3
			e.phase = 0
		"awakened_one":
			e.phase = 1
		"the_champ":
			e.phase = 1
		"time_eater":
			e.phase = 1
		"book_of_stabbing":
			e.custom_state["stab_count"] = 1
		"giant_head":
			e.custom_state["count"] = 4 if ascension >= 18 else 5
			e.custom_state["slow_attack_bonus"] = 0
		"corrupt_heart":
			e.custom_state["buff_count"] = 0
			e.custom_state["cycle_step"] = 0
			e.custom_state["first_attack"] = ""
		"spire_shield":
			e.is_behind_player = false
		"spire_spear":
			e.is_behind_player = true


func last_move(move_id: String) -> bool:
	if move_history.is_empty():
		return false
	return move_history[move_history.size() - 1] == move_id


func last_move_before(move_id: String) -> bool:
	if move_history.size() < 2:
		return false
	return move_history[move_history.size() - 2] == move_id


func last_two_moves(move_id: String) -> bool:
	if move_history.size() < 2:
		return false
	var n: int = move_history.size()
	return move_history[n - 1] == move_id and move_history[n - 2] == move_id


func count_consecutive_move(move_id: String) -> int:
	var c: int = 0
	for i: int in range(move_history.size() - 1, -1, -1):
		if move_history[i] == move_id:
			c += 1
		else:
			break
	return c


func record_move(move_id: String) -> void:
	if not move_id.is_empty():
		move_history.append(move_id)


func should_trigger_split() -> bool:
	if not can_split or split_triggered or not is_alive():
		return false
	@warning_ignore("integer_division")
	var half_hp: int = max_hp / 2
	return hp <= half_hp
