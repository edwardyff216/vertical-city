extends RefCounted
## The main boss keeps its ordinary AI between the announced room-specific moves.

const MIRROR_BEAM: String = "room_mirror_beam"
const HEAVY: String = "room_heavy"
const BOSS_MODULES: Dictionary = {
	"slime_boss":"charge", "the_guardian":"parry", "hexaghost":"relay",
	"bronze_automaton":"charge", "the_champ":"parry", "the_collector":"relay",
	"time_eater":"charge", "awakened_one":"parry", "donu_and_deca":"relay", "corrupt_heart":"relay",
}
const HINTS: Dictionary = {
	"charge":"两组蓄能镜维持聚焦。击破任意一组即可中断蓄力，首领将失去聚焦光束。",
	"parry":"白菱形重击出现时，打出防反牌或带基础格挡的牌可抵消并反击。下个回合核心受到双倍伤害。",
	"relay":"护盾中继每两回合为首领补充格挡。中继可以单独攻击，击破后供盾中止。",
}


static func boss_hint(encounter_id: String) -> String:
	return HINTS.get(BOSS_MODULES.get(encounter_id, ""), "")


static func prepare(encounter: Dictionary, state: CombatState, ids: Array[String]) -> void:
	state.pending_room_wave.assign(encounter.get("reinforcements", []))
	var run: RunState = state.run
	var node: MapNodeData = run.get_map_node(run.current_node_pos)
	if not state.is_boss or not run.uses_typed_rooms() or node == null or node.room_type != STS.RoomType.BOSS:
		return
	state.room_module = BOSS_MODULES.get(state.encounter_id, "")
	match state.room_module:
		"charge": ids.append_array(["room_mirror", "room_mirror"])
		"relay": ids.append("room_relay")


static func configure_enemy(enemy: EnemyCombatant, state: CombatState) -> void:
	if enemy.def != null:
		if not enemy.def.charge_moves.is_empty():
			enemy.custom_state["charge_moves"] = enemy.def.charge_moves
		if enemy.def.has_parry_moves:
			enemy.custom_state["parry_moves"] = enemy.def.parry_moves
	if enemy.enemy_id.begins_with("room_"):
		enemy.max_hp += 4 * (state.act - 1)
		enemy.hp = enemy.max_hp
	if enemy.enemy_id == "room_marksman":
		enemy.custom_state.charge_moves = ["charging", "room_snipe"]
	if enemy.category == STS.EnemyCategory.BOSS:
		match state.room_module:
			"charge": enemy.custom_state.charge_moves = [MIRROR_BEAM]
			"parry": enemy.custom_state.parry_moves = [HEAVY]


static func boss_intent(enemy: EnemyCombatant, state: CombatState, native_move: String) -> IntentData:
	if state.room_module.is_empty() or enemy.category != STS.EnemyCategory.BOSS:
		return null
	if enemy.is_stunned or enemy.half_dead or enemy.split_triggered or enemy.should_trigger_split():
		return null
	if native_move in ["anger", "execute", "haste", "dark_echo", "hyper_beam", "stunned", "twin_slam"]:
		return null
	if enemy.turn_count % 3 != 1:
		return null
	if state.room_module == "charge" and mirrors_powered(state):
		return IntentData.from_dict({"type":STS.IntentType.ATTACK, "move_id":MIRROR_BEAM,
			"move_name_cn":"镜组聚焦光束", "base_damage":16 + state.act * 4})
	if state.room_module == "parry":
		return IntentData.from_dict({"type":STS.IntentType.ATTACK, "move_id":HEAVY,
			"move_name_cn":"暴露核心的重击", "base_damage":13 + state.act * 3})
	return null


static func mirrors_powered(state: CombatState) -> bool:
	var intact: int = 0
	for enemy: EnemyCombatant in state.enemies:
		if enemy.enemy_id == "room_mirror" and enemy.is_alive():
			intact += 1
	return intact == 2


static func interrupt_broken_mirrors(state: CombatState) -> void:
	if state.room_module != "charge" or mirrors_powered(state):
		return
	for enemy: EnemyCombatant in state.get_alive_enemies():
		if enemy.current_intent.move_id == MIRROR_BEAM:
			enemy.current_intent = IntentData.from_dict({"type":STS.IntentType.STUN, "move_id":"room_interrupted", "move_name_cn":"镜组离线"})
			state.emit_bus("enemy_intent_changed", [enemy.index, enemy.current_intent])


static func defend_window(card: CardInstance, state: CombatState) -> void:
	if state.room_module != "parry" or card.get_def().get_block(card.upgrade_level) <= 0:
		return
	for enemy: EnemyCombatant in state.get_alive_enemies():
		if enemy.current_intent.move_id == HEAVY:
			enemy.custom_state.parried_move = HEAVY
			enemy.custom_state.parry_damage = maxi(int(enemy.custom_state.get("parry_damage", 0)), 6)


static func shield_allies(source: EnemyCombatant, intent: IntentData, state: CombatState, powers: PowerManager) -> void:
	for ally: EnemyCombatant in state.get_alive_enemies():
		if ally != source and (intent.move_id == "room_cover" or ally.category == STS.EnemyCategory.BOSS):
			powers.gain_block(ally, intent.block, state, true)
