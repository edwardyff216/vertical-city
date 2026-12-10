extends RefCounted
## One rules instance per participating runner, scoped to a single combat.
var host: Node
var state: CombatState
var data: Dictionary


func initialize() -> void:
	pass


func start_turn() -> void:
	pass


func end_turn() -> void:
	pass


func before_card(_card: CardInstance) -> void:
	pass


func after_card(_card: CardInstance) -> void:
	pass


func resolve_card(_card: CardInstance, _target: EnemyCombatant, _picks: Dictionary) -> void:
	pass


func choice(_card: CardInstance, _target: EnemyCombatant, _picks: Dictionary) -> Dictionary:
	return {}


func blocked_reason(_card: CardInstance, _target: EnemyCombatant) -> String:
	return ""


func preview(_card: CardInstance, _target: EnemyCombatant, _picks: Dictionary = {}) -> Dictionary:
	return {}


func live_cost(_card: CardInstance, normal_cost: int) -> int:
	return normal_cost


func on_draw(_card: CardInstance, _opening_draw: bool) -> void:
	pass


func ready_parts() -> Array[CardInstance]:
	return []


func hit(card: CardInstance, target: EnemyCombatant, base: int, bypass: int = 0, vulnerability: float = 0.0) -> int:
	if target == null or not target.is_alive():
		return 0
	var amount := DamageCalc.calculate_player_attack_damage(base, card, state, target, 1, vulnerability)
	return _deliver(target, amount, true, bypass)


func direct_hit(target: EnemyCombatant, amount: int) -> int:
	if target == null or not target.is_alive():
		return 0
	return _deliver(target, amount, false, 0)


func _deliver(target: EnemyCombatant, amount: int, attack: bool, bypass: int) -> int:
	var result: Dictionary = host.cards._deliver_damage(state.player, target, amount, state, attack, false,
		false, host.powers, host.orbs, host.piles, host.relics, host.actions, bypass)
	return int(result.hp_lost)


func block(amount: int, card: CardInstance = null) -> int:
	return host.powers.gain_block(state.player, amount, state, card == null)


func draw(amount: int) -> void:
	host.piles.draw_cards(amount, state, host.powers, host.actions)


func energy(amount: int) -> void:
	state.player.energy = maxi(0, state.player.energy + amount)
	state.emit_bus("energy_changed", [state.player.energy, state.player.max_energy])


func power(target: CombatEntity, id: String, amount: int) -> void:
	host.powers.apply_power(target, id, amount, state, state.player)


func effect(card: CardInstance, target: EnemyCombatant, ops: Array) -> void:
	host._execute(ops, {"source":state.player, "target":target, "card":card})
