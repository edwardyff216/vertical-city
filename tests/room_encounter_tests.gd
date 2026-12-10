extends Node

const Rooms = preload("res://scripts/combat/room_encounters.gd")
const EncounterTable = preload("res://scripts/data/encounters_data.gd")
var problems: Array[String] = []


func check(condition: bool, message: String) -> void:
	if not condition:
		problems.append(message)


func _fight(id: String, boss: bool = false, legacy: bool = false) -> CombatController:
	var run: RunState = RunManager.start_new_run(0, 0, "ROOMMECHANICS", false)
	run.hp = 500
	run.max_hp = 500
	var entry: MapNodeData = run.get_grid_entrance()
	run.current_node_pos = run.get_boss_node().get_pos() if boss else entry.get_pos()
	run.current_room_type = STS.RoomType.BOSS if boss else STS.RoomType.MONSTER
	if legacy:
		entry.room_grid_version = 0
	var controller := CombatController.new()
	add_child(controller)
	check(controller.start_combat(run, id, true), "start encounter %s" % id)
	return controller


func _play(c: CombatController, id: String, target: int = -1, upgrade: int = 0) -> void:
	var card: CardInstance = DataRegistry.create_card_instance(id, upgrade)
	c.state.hand.append(card)
	c.state.player.energy = 3
	check(c.play_card(card, target), "play %s on index %d" % [id, target])


func tower_encounters() -> bool:
	var scene: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var game: Control = scene.instantiate() as Control
	add_child(game)
	var run: RunState = RunManager.start_new_run(STS.CharacterClass.IRONCLAD, 20, "TOWER_FIGHTS", false)
	var tower_entries: int = 0
	for encounter: Dictionary in DataRegistry.encounters.values():
		if int(encounter.get("tower_floor", 0)) > 0:
			tower_entries += 1
	check(tower_entries == 51, "four encounters per floor and three alternate F12 boss encounters")
	for number: int in range(1, RunState.TowerFloors.COUNT + 1):
		var prefix: String = "f%02d" % number
		var expected_boss: String = "f12_second_boss" if number == 12 else prefix + "_boss"
		check(run.tower_floor == number and run.boss_id == expected_boss, "the floor supplies its own boss")
		run.current_room_type = STS.RoomType.MONSTER
		check(game.call("_choose_encounter", run) == prefix + "_patrol", "first fight is the floor's patrol")
		check(game.call("_choose_encounter", run) == prefix + "_squad", "second fight is the floor's squad")
		run.current_room_type = STS.RoomType.ELITE
		check(game.call("_choose_encounter", run) == prefix + "_elite", "elite uses the same floor's pool")
		var handoff: RunState = RunState.from_dict(run.to_dict())
		check(handoff.boss_id == run.boss_id and handoff.recent_monsters == run.recent_monsters, "encounter progress survives save/load")
		var boss: Dictionary = DataRegistry.get_encounter(run.boss_id)
		check(not str(boss.get("hint_cn", "")).is_empty(), "floor boss has a hint")
		run.hp = 500
		run.max_hp = 500
		var battle := CombatController.new()
		add_child(battle)
		if battle.start_combat(run, run.boss_id, true):
			var leader: EnemyCombatant = battle.state.get_alive_enemies().filter(func(enemy: EnemyCombatant) -> bool: return enemy.category == STS.EnemyCategory.BOSS).front()
			check(leader.current_intent.move_id == leader.def.move_cycle[0], "the floor boss starts its own cycle")
			if number < 12:
				leader.hp = floori(leader.max_hp * 0.5)
				battle.end_turn()
				check(leader.phase == 2 and leader.current_intent.move_id == leader.def.phase_cycle[0], "below half health the next intent starts a new cycle")
		else:
			check(false, "start floor boss " + run.boss_id)
		battle.free()
		if run.can_advance_act():
			check(RunManager.advance_to_next_act(false), "advance after inspecting encounter sets")
	check(run.second_boss_id == "f12_public_audience", "Ascension 20 has a distinct second boss on F12")
	for id: String in ["f12_boss", "f12_second_boss", "f12_public_audience", RunState.TOWER_FINALE_ID]:
		var encounter: Dictionary = DataRegistry.get_encounter(id)
		check(encounter.get("tower_floor") == 12 and encounter.get("pool") == "boss", "extra F12 encounter registered")
	check(DataRegistry.get_boss_ids_for_act(3).all(func(id: String) -> bool: return not id.begins_with("f")), "legacy pools exclude tower encounters")
	_check_contractor(game)
	for difficulty: int in [0, 20]:
		for keys: bool in [false, true]:
			_check_pontiff_route(game, difficulty, keys)
	_check_old_finale_save(game)
	game.free()
	await get_tree().process_frame
	return true


func _check_contractor(game: Control) -> void:
	var run: RunState = RunManager.start_new_run(0, 0, "CONTRACTOR", false)
	run.current_room_type = STS.RoomType.BOSS
	run.current_node_pos = run.get_boss_node().get_pos()
	run.max_hp = 500
	run.hp = 500
	game.call("_enter_room", run)
	var foyer: Control = game.get("screen")
	check(game.get("screen_name") == "boss_foyer", "contractor appears in the normal foyer")
	for tag: String in ["NOSE", "TONGUE", "HAND"]:
		var voice: Label = foyer.find_child("Voice_" + tag, true, false)
		check(voice != null and voice.is_visible_in_tree(), "contractor foyer displays " + tag)
	var enter: Button = foyer.find_child("Choice1", true, false)
	enter.pressed.emit()
	var battle: CombatController = game.get("controller")
	var boss: EnemyCombatant = battle.state.get_first_alive_enemy()
	check(boss.display_name == "体面的总包商", "the foyer starts the contractor fight")
	var contracts: Array[String] = []
	var on_created: Callable = func(card: CardInstance, pile: int) -> void:
		if card.get_def().type == STS.CardType.STATUS and pile == STS.CardPile.DISCARD:
			contracts.append(card.def_id)
	EventBus.card_created_in_combat.connect(on_created)
	for turn: int in 3:
		battle.end_turn()
	EventBus.card_created_in_combat.disconnect(on_created)
	check(contracts == ["deferred_allowance", "safety_waiver", "forced_overtime"], "the three moves actually deal their contracts into discard")
	battle.end_turn() # 宣读安全免责协议 is now announced.
	boss.hp = floori(boss.max_hp * 0.5)
	battle.end_turn()
	check(boss.phase == 2 and boss.block == 0 and boss.get_power("vulnerable") == 2, "oil ruins the suit, strips its contract block and exposes the boss")
	var hp: int = boss.hp
	_play(battle, "strike_r", 0)
	check(hp - boss.hp == 9, "vulnerable actually increases damage")
	battle.state.hand.clear()
	battle.state.hand.append(DataRegistry.create_card_instance("forced_overtime"))
	battle.state.hand.append(DataRegistry.create_card_instance("deferred_allowance"))
	battle.state.player.block = 0
	battle.state.player.skip_enemy_turn_flag = true
	hp = battle.state.player.hp
	battle.end_turn()
	check(hp - battle.state.player.hp == 2, "holding the overtime contract costs two damage")
	check(battle.state.exhaust_pile.any(func(card: CardInstance) -> bool: return card.def_id == "deferred_allowance"), "deferred allowance vanishes at end of turn")
	var waiver: CardInstance = DataRegistry.create_card_instance("safety_waiver")
	battle.state.hand.append(waiver)
	var energy: int = battle.state.player.energy
	check(battle.play_card(waiver) and battle.state.player.energy == energy - 1 and battle.state.exhaust_pile.has(waiver), "pay one energy to clear the waiver")
	check(run.master_deck.all(func(card: CardInstance) -> bool: return not contracts.has(card.def_id)), "contracts do not enter the permanent deck")
	game.call("show_screen", "main_menu")


func _check_pontiff_route(game: Control, difficulty: int, keys: bool) -> void:
	var run: RunState = RunManager.start_new_run(0, difficulty, "PONTIFF", false)
	run.tower_floor = 11
	check(RunManager.advance_to_next_act(false), "advance onto the final floor")
	run.has_ruby_key = true
	run.has_sapphire_key = true
	run.has_emerald_key = keys
	var door: Vector2i = run.get_boss_node().get_pos()
	run.current_node_pos = door + Vector2i.UP
	check(RunManager.enter_map_node(door, false) != null, "enter the F12 boss door")
	game.call("_enter_room", run)
	game.get("screen").call("_enter")
	var battle: CombatController = game.get("controller")
	if difficulty == 20:
		var guard: String = "f12_vestry_prefect" if keys else "f12_seal_bailiff"
		check(battle.state.get_first_alive_enemy().enemy_id == guard, "A20 retains an additional court officer")
		_play(battle, "searing_blow", 0, 36)
		battle = game.get("controller")
	var final_id: String = RunState.TOWER_FINALE_ID if keys else "f12_public_audience"
	check(battle.state.encounter_id == final_id, "three permissions open the archive audience")
	var leader: EnemyCombatant = battle.state.get_first_alive_enemy()
	check(leader.enemy_id == "f12_pontiff", "all final paths fight the political ruler")
	leader.hp = floori(leader.max_hp * 0.5)
	battle.end_turn()
	check(leader.phase == 2 and leader.current_intent.move_id == "blind_signature", "the pontiff signs martial law at half health")
	_play(battle, "searing_blow", 0, 36)
	check(game.get("screen_name") == "reward", "the audience ends the sequence and grants normal boss rewards")
	game.call("show_screen", "main_menu")


func _check_old_finale_save(game: Control) -> void:
	var run: RunState = RunManager.start_new_run(0, 20, "OLD_FINALE", false)
	run.tower_floor = 11
	RunManager.advance_to_next_act(false)
	run.current_room_type = STS.RoomType.BOSS
	run.current_node_pos = run.get_boss_node().get_pos()
	run.room_completed = false
	run.boss_id = "f12_boss"
	run.second_boss_id = "f12_second_boss"
	run.defeated_first_a20_boss = true
	run.current_room_data = {"combat_params": {"encounter_id": "f12_second_boss"}}
	RunManager.save_current_run()
	game.call("_continue_game")
	var battle: CombatController = game.get("controller")
	check(battle.state.encounter_id == "f12_public_audience" and RunManager.run.defeated_first_a20_boss, "an older A20 save resumes directly at its political finale")
	game.call("show_screen", "main_menu")


func ordinary_variants() -> bool:
	for act: int in range(1, 4):
		var recent: Array[String] = []
		var rng := SpireRng.new(act)
		for i: int in 3:
			var entry: Dictionary = EncounterTable.roll_encounter(DataRegistry, act, "grid", rng, recent)
			check(not recent.has(entry.id), "first three ordinary grid encounters differ in act %d" % act)
			recent.append(entry.id)
	var c := _fight("grid_pressure_1")
	var shooter: EnemyCombatant = c.state.enemies[1]
	check(shooter.current_intent.move_id == "charging", "marksman signals one round before a shot")
	_play(c, "searing_blow", 0, 36)
	c.end_turn()
	check(shooter.current_intent.move_id == "room_snipe", "marksman announces damage after aiming")
	var hp: int = c.state.player.hp
	c.end_turn()
	check(c.state.player.hp == hp - 14, "charged marksman shot deals its announced damage")
	shooter.element_stacks.lightning = 3
	c.end_turn()
	hp = c.state.player.hp
	c.end_turn()
	check(c.state.player.hp == hp, "lightning during aim interrupts the following shot")
	c.free()

	c = _fight("grid_waves_1")
	_play(c, "searing_blow", 0, 36)
	check(c.state.enemies.size() == 2, "wait for the entire first wave to fall")
	_play(c, "searing_blow", 1, 36)
	check(not c.state.combat_over and c.state.get_alive_enemies().size() == 2, "reinforcements block early victory")
	check(c.state.enemies.size() == 4 and c.state.enemies[2].index == 2, "reinforcements can be individually targeted")
	_play(c, "searing_blow", 2, 36)
	_play(c, "searing_blow", 3, 36)
	check(c.state.victory and c.state.enemies_killed == 4, "both defeated waves count towards one victory")
	c.free()

	c = _fight("grid_guard_1")
	var front: EnemyCombatant = c.state.enemies[0]
	var support: EnemyCombatant = c.state.enemies[1]
	c.end_turn()
	check(front.block == 7 and support.block == 0, "support shields its teammate")
	c.end_turn()
	check(front.block == 0, "support takes a turn between shield pulses")
	_play(c, "searing_blow", 1, 36)
	c.end_turn()
	check(front.block == 0 and not c.state.victory, "killing support cuts the next shield pulse")
	c.free()
	return true


func boss_modules() -> bool:
	var c := _fight("slime_boss", true)
	check(c.state.enemies.size() == 3 and Rooms.mirrors_powered(c.state), "beam boss has two targetable mirror units")
	c.end_turn()
	check(c.state.enemies[0].current_intent.move_id == Rooms.MIRROR_BEAM, "intact mirrors announce the beam")
	var hp: int = c.state.player.hp
	_play(c, "searing_blow", 1, 36)
	check(c.state.enemies[0].current_intent.move_id == "room_interrupted", "breaking one mirror cancels the announced attack")
	c.end_turn()
	check(c.state.player.hp == hp, "cancelled beam does no damage")
	c.free()
	c = _fight("bronze_automaton", true)
	c.end_turn()
	check(c.state.enemies.size() == 5, "mirrors preserve the automaton's two native orb summons")
	hp = c.state.player.hp
	c.end_turn()
	check(c.state.player.hp <= hp - 20, "an uninterrupted beam deals the announced heavy damage")
	c.free()

	c = _fight("the_guardian", true)
	c.end_turn()
	var boss: EnemyCombatant = c.state.enemies[0]
	check(boss.current_intent.move_id == Rooms.HEAVY, "core boss telegraphs a parryable heavy attack")
	hp = c.state.player.hp
	_play(c, "defend_r")
	c.end_turn()
	check(c.state.player.hp == hp and boss.core_exposed(c.state.turn_num), "starter defense cancels the heavy and exposes the core")
	boss.block = 0
	var before: int = boss.hp
	_play(c, "strike_r", 0)
	check(before - boss.hp == 12, "ordinary six-damage Strike deals double during exposure")
	c.end_turn()
	check(not boss.core_exposed(c.state.turn_num), "exposure expires after one player turn")
	c.free()

	c = _fight("hexaghost", true)
	boss = c.state.enemies[0]
	var relay: EnemyCombatant = c.state.enemies[1]
	check(relay.enemy_id == "room_relay", "relay can be individually targeted")
	c.end_turn()
	check(boss.block == 18 and relay.block == 0, "relay sends a shield to the boss")
	c.end_turn()
	check(boss.block == 0, "relay recharges between pulses")
	c.end_turn()
	check(boss.block == 18, "relay periodically restores boss block")
	_play(c, "searing_blow", relay.index, 36)
	c.end_turn()
	c.end_turn()
	check(boss.block == 0 and not c.state.victory, "destroying relay permanently stops supply")
	c.free()
	c = _fight("slime_boss", true, true)
	check(c.state.enemies.size() == 1 and c.state.room_module.is_empty(), "pre-grid saves retain their original boss")
	c.free()
	return true
