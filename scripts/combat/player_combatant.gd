class_name PlayerCombatant
extends CombatEntity
## 玩家战斗实体：能量、姿态/真言、充能球、单回合/单场计数器与遗物触发状态。

var character_class: int = STS.CharacterClass.IRONCLAD
var energy: int = STS.BASE_ENERGY
var max_energy: int = STS.BASE_ENERGY
var base_draw: int = STS.BASE_DRAW

## 观者姿态与真言。
var stance: int = STS.StanceType.NONE
var mantra: int = 0
var total_mantra_gained: int = 0

## 故障机器人充能球（orbs[0] 为最右侧/最早生成、下次优先激发的球）。
var orb_slots: int = 0
var orbs: Array[Dictionary] = []

## 本回合出牌与动作计数。
var cards_played_this_turn: int = 0
var attacks_played_this_turn: int = 0
var skills_played_this_turn: int = 0
var powers_played_this_turn: int = 0
var last_card_type_played: int = -1
var last_card_played_id: String = ""
var cards_discarded_this_turn: int = 0
var cards_exhausted_this_turn: int = 0
var orbs_channeled_this_turn: int = 0
var stances_entered_this_turn: int = 0
var block_gained_this_turn: int = 0
var hp_loss_count_turn: int = 0
var damaged_this_turn: bool = false
var damaged_last_turn: bool = false

## 本场战斗累计计数。
var cards_played_this_combat: int = 0
var attacks_played_this_combat: int = 0
var skills_played_this_combat: int = 0
var powers_played_this_combat: int = 0
var cards_exhausted_this_combat: int = 0
var hp_loss_count_combat: int = 0
var energy_spent_this_combat: int = 0
var orbs_channeled_this_combat: Array[int] = []
var frost_channeled_combat: int = 0
var lightning_channeled_combat: int = 0
var dark_channeled_combat: int = 0
var plasma_channeled_combat: int = 0
var claw_bonus: int = 0
var gold_gained_this_combat: int = 0
var cards_played_last_turn: int = 0
var attacked_last_turn: bool = false

## 回合/战斗特殊控制标志。
var skip_enemy_turn_flag: bool = false
var end_turn_forced: bool = false
var retain_hand_this_turn: bool = false
var bullet_time_active: bool = false
var pen_nib_active: bool = false
var necronomicon_used_this_turn: bool = false
var hovering_kite_used_this_turn: bool = false
var centennial_puzzle_triggered: bool = false
var red_skull_active: bool = false
var echo_form_used_this_turn: int = 0
var orange_pellets_types: Dictionary = {}

## 局内三牌计数遗物（每回合清零）。
var shuriken_counter: int = 0
var kunai_counter: int = 0
var ornamental_fan_counter: int = 0
var letter_opener_counter: int = 0
var panache_counter: int = 0
var panache_damage: int = 0

## 延迟到下回合的效果。
var pending_nightmare_entries: Array[Dictionary] = []
var pending_next_turn_energy: int = 0
var pending_next_turn_draw: int = 0
var pending_next_turn_block: int = 0
var the_bomb_timers: Array[Dictionary] = []


func _init() -> void:
	entity_id = "player"
	is_player = true
	world_pos = Vector2(460.0, 620.0)


func sync_from_run(run: RunState) -> void:
	if run == null:
		return
	var experiment: Dictionary = run.flags.get("grid_experiment", {})
	base_draw = STS.BASE_DRAW - (1 if experiment.get("rule") == "draw" else 0)
	max_energy = STS.BASE_ENERGY - (1 if experiment.get("rule") == "energy" else 0)
	character_class = run.character_class
	display_name = STS.get_character_name_cn(character_class)
	max_hp = maxi(1, run.max_hp)
	hp = clampi(run.hp, 0, max_hp)
	block = 0
	is_dead = hp <= 0
	is_escaped = false
	half_dead = false
	orb_slots = STS.get_starting_orb_slots(character_class)
	orbs.clear()
	stance = STS.StanceType.NONE
	mantra = 0
	total_mantra_gained = 0
	powers.clear()
	just_applied.clear()
	power_meta.clear()


func sync_to_run(run: RunState) -> void:
	if run == null:
		return
	run.max_hp = maxi(1, max_hp)
	run.hp = clampi(hp, 0, run.max_hp)


func begin_turn_reset() -> void:
	cards_played_last_turn = cards_played_this_turn
	attacked_last_turn = attacks_played_this_turn > 0
	damaged_last_turn = damaged_this_turn
	damaged_this_turn = false

	cards_played_this_turn = 0
	attacks_played_this_turn = 0
	skills_played_this_turn = 0
	powers_played_this_turn = 0
	last_card_type_played = -1
	last_card_played_id = ""
	cards_discarded_this_turn = 0
	cards_exhausted_this_turn = 0
	orbs_channeled_this_turn = 0
	stances_entered_this_turn = 0
	block_gained_this_turn = 0
	hp_loss_count_turn = 0

	end_turn_forced = false
	retain_hand_this_turn = false
	bullet_time_active = false
	necronomicon_used_this_turn = false
	hovering_kite_used_this_turn = false
	echo_form_used_this_turn = 0
	orange_pellets_types.clear()

	shuriken_counter = 0
	kunai_counter = 0
	ornamental_fan_counter = 0
	letter_opener_counter = 0
	if has_power("panache"):
		panache_counter = 5
	reset_entity_turn_damage()
