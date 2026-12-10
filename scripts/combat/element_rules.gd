extends RefCounted

const Cards = preload("res://scripts/data/element_cards.gd")
const WINDUPS: Array[String] = ["charging", "charging_up", "preparing"]
const DISCHARGES: Array[String] = ["ultimate_blast", "fierce_bash", "hyper_beam"]


static func parryable(enemy: EnemyCombatant) -> bool:
	var intent: IntentData = enemy.current_intent
	if intent == null or not intent.is_attack():
		return false
	if enemy.custom_state.has("parry_moves"):
		return intent.move_id in enemy.custom_state.parry_moves
	return intent.hits == 1


static func charged_intent(enemy: EnemyCombatant) -> bool:
	var move: String = enemy.current_intent.move_id
	return move in WINDUPS or move in DISCHARGES or move in enemy.custom_state.get("charge_moves", []) or (move == "slam" and enemy.last_move("preparing"))


static func interruption(enemy: EnemyCombatant) -> String:
	if int(enemy.element_stacks.get("ice", 0)) >= 3:
		return "冻结"
	if enemy.custom_state.get("parried_move", "") == enemy.current_intent.move_id and parryable(enemy):
		return "防反"
	if int(enemy.element_stacks.get("lightning", 0)) >= 3 and charged_intent(enemy):
		return "麻痹"
	if enemy.custom_state.get("discharged", false) and enemy.current_intent.is_attack():
		return "麻痹"
	return ""


static func effective_intent(enemy: EnemyCombatant) -> IntentData:
	var original: IntentData = enemy.current_intent
	var reduction: int = int(enemy.element_stacks.get("ice", 0)) * 2
	if reduction == 0 or original == null:
		return original
	var result: IntentData = original.duplicate_intent()
	result.base_damage = maxi(0, result.base_damage - reduction)
	result.block = maxi(0, result.block - reduction)
	for eff: Dictionary in result.effects:
		if eff.get("op") in ["block", "apply_power", "heal", "damage"] and eff.get("amount") is int:
			var amount: int = int(eff.amount)
			eff.amount = signi(amount) * maxi(0, absi(amount) - reduction)
	return result


static func style_start(state: CombatState, powers: PowerManager) -> void:
	match str(state.run.flags.get("card_style", "")):
		"charge": state.style_charge = mini(Cards.MAX_CHARGE, state.style_charge + 1)
		"counter": powers.gain_block(state.player, 2, state, true)


static func after_play(card: CardInstance, state: CombatState, powers: PowerManager) -> void:
	var style: String = str(state.run.flags.get("card_style", ""))
	if style.is_empty():
		return
	if not card.get_def().has_tag("style_ultimate"):
		state.style_charge = mini(Cards.MAX_CHARGE, state.style_charge + 1)
	var player: PlayerCombatant = state.player
	if style == "combo" and player.cards_played_this_turn == 3:
		player.energy += 1
		state.emit_bus("energy_changed", [player.energy, player.max_energy])
	elif style == "support" and card.get_def().type == STS.CardType.SKILL and player.skills_played_this_combat <= 2:
		powers.heal_entity(player, 1, state)


static func before_card(card: CardInstance, target: EnemyCombatant, state: CombatState, piles: PileManager) -> void:
	var def: CardDef = card.get_def()
	var element: String = card.get_element()
	if element.is_empty() and not def.has_tag("parry") and not def.has_tag("detonator"):
		return
	if target == null:
		target = state.get_first_alive_enemy()
	if target == null:
		return
	var targets: Array[EnemyCombatant] = [target]
	if def.target == STS.CardTarget.ALL_ENEMIES and not (def.has_tag("runner_v2") or def.has_tag("runner_generated")):
		targets = state.get_alive_enemies()
	for enemy: EnemyCombatant in targets:
		if enemy.is_alive():
			_apply_element(element, enemy, state, piles)
	if def.has_tag("parry") and parryable(target):
		target.custom_state["parried_move"] = target.current_intent.move_id
		var retaliation: int = 14 if def.has_tag("style_ultimate") else 6
		target.custom_state["parry_damage"] = maxi(retaliation, int(target.custom_state.get("parry_damage", 0)))
	if def.has_tag("detonator") and target.element_stacks.has("arcane"):
		var marks: int = target.element_stacks.arcane
		target.element_stacks.erase("arcane")
		DamageCalc.apply_damage_to_entity(state.player, target, marks * 3, state, false)


static func _apply_element(element: String, target: EnemyCombatant, state: CombatState, piles: PileManager) -> void:
	var stacks: Dictionary = target.element_stacks
	match element:
		"fire", "arcane":
			stacks[element] = int(stacks.get(element, 0)) + 2
		"ice":
			stacks.ice = mini(3, int(stacks.get("ice", 0)) + 1)
		"lightning":
			stacks.lightning = mini(3, int(stacks.get("lightning", 0)) + 1)
			var line: Array[EnemyCombatant] = state.formation()
			var index: int = line.find(target)
			for neighbor: int in [index - 1, index + 1]:
				if neighbor >= 0 and neighbor < line.size():
					DamageCalc.apply_damage_to_entity(state.player, line[neighbor], 3, state, false)
		"blast":
			target.block = 0
			var rear: EnemyCombatant = state.formation().back()
			if target != rear:
				target.formation_rank = rear.formation_rank + 1
		"void":
			var front: EnemyCombatant = state.get_first_alive_enemy()
			if target != front:
				target.formation_rank = front.formation_rank - 1
			elif not state.discard_pile.is_empty() and state.hand.size() < STS.MAX_HAND_SIZE:
				state.hand.append(state.discard_pile.pop_back())
				piles.emit_piles_changed(state)


static func tick_burn(enemy: EnemyCombatant, state: CombatState) -> void:
	var burn: int = int(enemy.element_stacks.get("fire", 0))
	if burn > 0:
		DamageCalc.apply_damage_to_entity(state.player, enemy, burn, state, false, true)
		_reduce(enemy, "fire", 1)


static func consume_intent(enemy: EnemyCombatant, reason: String, state: CombatState) -> void:
	if reason == "防反":
		DamageCalc.apply_damage_to_entity(state.player, enemy, int(enemy.custom_state.get("parry_damage", 0)), state, false)
	enemy.custom_state.erase("parry_damage")
	if reason == "冻结":
		_reduce(enemy, "ice", 3)
	else:
		_reduce(enemy, "ice", 1)
	if reason == "麻痹":
		if charged_intent(enemy) and not enemy.current_intent.is_attack():
			enemy.custom_state["discharged"] = true
		elif enemy.current_intent.is_attack():
			enemy.custom_state.erase("discharged")
		_reduce(enemy, "lightning", 3)
	enemy.custom_state.erase("parried_move")


static func _reduce(enemy: EnemyCombatant, id: String, amount: int) -> void:
	var left: int = int(enemy.element_stacks.get(id, 0)) - amount
	if left > 0:
		enemy.element_stacks[id] = left
	else:
		enemy.element_stacks.erase(id)
