class_name PotionExecutor
extends RefCounted


static func use_outside_combat(slot_index: int) -> bool:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return false
	var manager: Node = tree.root.get_node("RunManager")
	var run: RunState = manager.get("run") as RunState
	if run == null or slot_index < 0 or slot_index >= run.potions.size():
		return false
	var pid: String = run.potions[slot_index]
	var potion: PotionDef = tree.root.get_node("DataRegistry").call("get_potion", pid)
	if potion == null or not potion.can_use_out_of_combat or pid not in ["blood_potion", "fruit_juice", "entropic_brew"]:
		return false
	var potency: int = potion.get_potency(run.has_relic("sacred_bark"))
	manager.call("remove_potion", slot_index)
	match pid:
		"blood_potion":
			manager.call("heal_player", floori(run.max_hp * potency / 100.0))
		"fruit_juice":
			manager.call("increase_max_hp", potency)
		"entropic_brew":
			fill_empty_slots(CombatState.new(run))
	if run.has_relic("toy_ornithopter"):
		manager.call("heal_player", 5)
	run.stats["potions_used"] = int(run.stats.get("potions_used", 0)) + 1
	Signal(tree.root.get_node("EventBus"), &"potion_used").emit(slot_index, pid, -1)
	manager.call("save_current_run")
	return true


static func fill_empty_slots(state: CombatState) -> void:
	var run: RunState = state.run
	if run == null or run.has_relic("sozu"):
		return
	for i: int in range(run.potions.size()):
		if run.potions[i].is_empty():
			var id: String = RewardGenerator.roll_random_potion(run, state.misc_rng)
			if not id.is_empty():
				run.potions[i] = id
				state.emit_bus("potion_added", [i, id])


func use(slot: int, target_index: int, state: CombatState, executor: CardExecutor,
		actions: ActionManager, powers: PowerManager, orbs: OrbManager, stances: StanceManager,
		piles: PileManager, relics: RelicHooks) -> bool:
	if state.run == null or slot < 0 or slot >= state.run.potions.size() or state.combat_over:
		return false
	var pid: String = state.run.potions[slot]
	var potion: PotionDef = state.get_data_registry().call("get_potion", pid)
	if potion == null or not potion.can_use_in_combat or pid == "fairy_in_a_bottle":
		return false
	var target: EnemyCombatant = state.get_enemy(target_index)
	if potion.target == STS.CardTarget.ENEMY and (target == null or not target.is_alive()):
		return false
	if pid == "smoke_bomb" and (state.is_boss or (state.player.has_power("surrounded") and state.get_alive_enemies().size() > 1)):
		return false
	state.run.potions[slot] = ""
	state.emit_bus("potion_removed", [slot, pid])
	var ctx := {"source": state.player, "target": target, "is_potion": true,
		"potency": potion.get_potency(state.has_relic("sacred_bark"))}
	executor.execute_effects(potion.effects, ctx, state, actions, powers, orbs, stances, piles, relics)
	relics.on_potion_use(state, powers)
	state.run.stats["potions_used"] = int(state.run.stats.get("potions_used", 0)) + 1
	state.emit_bus("potion_used", [slot, pid, target_index])
	return true
