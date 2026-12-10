extends Node

const Parts = preload("res://scripts/data/runner_01_cards.gd")
var problems: Array[String] = []


func check(ok: bool, context: String) -> void:
	if not ok:
		problems.append(context)


func _battle(run: RunState) -> CombatController:
	var battle := CombatController.new()
	add_child(battle)
	check(battle.start_combat(run, "two_louse", true), "two_louse should start")
	return battle


func _give(battle: CombatController, id: String, upgraded: int = 0) -> CardInstance:
	var card := DataRegistry.create_card_instance(id, upgraded)
	battle.state.hand.append(card)
	return card


func _snapshot(battle: CombatController) -> void:
	var state := battle.state
	state.enemies[0].block = 9
	var floor_rng := state.run.rng.to_dict()
	var before := state.runner_data.duplicate(true)
	var hand: Array = state.hand.map(func(c: CardInstance) -> Array: return [c.uid, c.def_id, c.get_effective_cost(), c.sample_snapshot])
	var player_energy: int = state.player.energy
	check(battle.prepare_save(), "save at a settled input boundary")
	check(SaveManager.save_run(state.run), "write checkpoint with the run")
	var loaded: RunState = SaveManager.load_run()
	check(loaded != null, "read checkpoint with the run")
	if loaded == null:
		return
	var restored := _battle(loaded)
	check(restored.state.runner_data == before, "resume same runner state")
	check(restored.state.player.energy == player_energy and restored.state.enemies[0].block == 9, "resume exact combat position")
	check(restored.state.run.rng.to_dict() == floor_rng, "resume without consuming any random streams")
	var restored_hand := restored.state.hand.map(func(c: CardInstance) -> Array: return [c.uid, c.def_id, c.get_effective_cost(), c.sample_snapshot])
	check(restored_hand == hand, "resume the same cards, choices and costs")
	if state.run.character_class == STS.CharacterClass.IRONCLAD:
		var work := _give(battle, "r01_04")
		var work_again := _give(restored, "r01_04")
		check(battle.get_runner_choices(work, -1, {"slot":["barrel"]}) == restored.get_runner_choices(work_again, -1, {"slot":["barrel"]}), "resume identical part candidates")
	restored.free()


func _gun_catalog(run: RunState) -> void:
	for number: int in range(1, 31):
		for upgrade: int in [0, 1]:
			var battle := _battle(run)
			battle.state.player.energy = 10
			var card := _give(battle, "r01_%02d" % number, upgrade)
			if number == 20:
				check(battle.play_card(battle.get_ready_parts()[0]), "prepare return-to-bench")
			check(battle.play_card(card, 0), "play %s +%d through controller" % [card.def_id, upgrade])
			battle.free()


func _cancel_choice(battle: CombatController) -> void:
	var work := _give(battle, "r01_04")
	var before := battle.state.card_random_rng.to_dict()
	var energy_before := battle.state.player.energy
	var grid := CardGridModal.new()
	add_child(grid)
	battle.state.instant_mode = false
	battle.actions.instant_mode = false
	check(battle.play_card(work) and grid.visible, "open slot choice")
	var request := battle.actions.pending_choice_id
	var slots: Dictionary = grid.get("_controls")
	var confirm: Button = grid.get("_confirm")
	for option: Dictionary in slots:
		if option.id == "barrel":
			(slots[option] as Button).pressed.emit()
			confirm.pressed.emit()
			break
	check(battle.actions.is_waiting_for_choice and request != battle.actions.pending_choice_id, "two-step choice")
	var parts: Dictionary = grid.get("_controls")
	var illustrations: Dictionary = {}
	for option: Dictionary in parts:
		var picture := (parts[option] as Button).get_node_or_null("OptionContent/Illustration") as TextureRect
		if option.id == "skip":
			check(picture == null, "skip remains a text action")
			continue
		var art: Texture2D = CardArtDrawer.get_card_print(option.id)
		check(art != null and picture != null and picture.texture == art,
			"refit candidate shows its own illustration: " + str(option.id))
		illustrations[art] = true
	check(illustrations.size() == 3, "all three refit candidates show distinct art")
	var cancel: Button = grid.get("_close")
	cancel.pressed.emit()
	check(battle.state.hand.has(work) and battle.state.player.energy == energy_before, "cancelling a candidate retains the card and energy")
	check(before == battle.state.card_random_rng.to_dict(), "cancelling retains the RNG")
	grid.free()
	battle.state.instant_mode = true
	battle.actions.instant_mode = true


func edition_and_checkpoints() -> bool:
	for character: int in [STS.CharacterClass.IRONCLAD, STS.CharacterClass.DEFECT, STS.CharacterClass.SILENT]:
		var run := RunManager.start_new_run(character, 0, "RUNNERINTEGRATION", false)
		var pool := DataRegistry.get_reward_card_pool(character, -1, true, true)
		var main_cards: Array = pool.filter(func(card: CardDef) -> bool: return card.has_tag("runner_v2"))
		check(main_cards.size() == 26 and run.master_deck.size() == 10, "26 reward IDs and ten starter copies")
		check(not pool.any(func(card: CardDef) -> bool: return card.has_tag("runner_generated")), "generated cards never enter rewards")
		var old_pool := DataRegistry.get_reward_card_pool(character, -1, true, false)
		check(not old_pool.any(func(card: CardDef) -> bool: return card.has_tag("runner_v2")), "legacy rewards stay on their own edition")
		var battle := _battle(run)
		battle.state.player.energy = 10
		match character:
			STS.CharacterClass.IRONCLAD:
				_cancel_choice(battle)
				check(battle.get_ready_parts().size() == 4 and battle.play_card(battle.get_ready_parts()[0]), "install from independent bench")
				check(battle.play_card(_give(battle, "r01_01"), 0), "shoot with equipped part")
			STS.CharacterClass.DEFECT:
				check(battle.state.hand.any(func(c: CardInstance) -> bool: return c.def_id == "r02_03"), "opening deployment")
				check(battle.state.player.orbs.is_empty(), "no legacy starting lightning")
				check(battle.play_card(_give(battle,"r02_03")), "deploy drone")
				check(battle.state.player.block == 2, "first deployment starter relic")
				check(battle.play_card(_give(battle,"r02_12"), 0, {"drones":["A"]}), "record damaged drone")
			STS.CharacterClass.SILENT:
				check(battle.state.hand.any(func(c: CardInstance) -> bool: return c.def_id == "r03_04"), "opening mimic")
				check(battle.play_card(_give(battle,"r03_04"), 1), "store enemy-specific sample")
		_snapshot(battle)
		battle.free()
		run.current_room_data.erase("runner_checkpoint")
		if character == STS.CharacterClass.IRONCLAD:
			_gun_catalog(run)
			var loadout: Dictionary = Parts.DEFAULT_LOADOUT.duplicate()
			loadout["magazine"] = Parts.part_id(4, "magazine")
			check(run.set_runner_loadout(loadout), "select pre-departure loadout")
		for style: String in ["combo", "charge", "counter", "support"]:
			run.flags["card_style"] = style
			var styled := _battle(run)
			check(styled.play_card(_give(styled, run.master_deck[0].def_id), 0) and styled.end_turn(), "style %s class %s" % [style, character])
			styled.free()
	return true
