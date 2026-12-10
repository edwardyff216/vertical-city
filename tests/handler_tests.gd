extends Node
## Every registered custom identifier must reach the interpreter via its owning card or enemy move.

var problems: Array[String] = []


class RecordingExecutor extends CardExecutor:
	var seen: Dictionary = {}

	func _execute_custom(handler: String, params: Dictionary, remaining: Array, ctx: Dictionary,
			s: CombatState, a: ActionManager, p: PowerManager, o: OrbManager,
			st: StanceManager, pi: PileManager, r: RelicHooks) -> bool:
		seen[handler] = true
		return super._execute_custom(handler, params, remaining, ctx, s, a, p, o, st, pi, r)


func run_cases() -> bool:
	var previous: RunState = RunManager.run
	_card_handlers()
	_enemy_handlers()
	_card_lifecycle()
	_potion_lifecycle()
	_encounters()
	RunManager.run = previous
	return problems.is_empty()


func _check(value: bool, message: String) -> void:
	if not value:
		problems.append(message)


func _battle(id: String, executor: CardExecutor, level: int = 19) -> CombatController:
	var run := RunState.new()
	run.max_hp = 10000
	run.hp = run.max_hp
	run.rng = RunRngSuite.new("HANDLERS")
	run.ascension = level
	for i in 8:
		run.master_deck.append(DataRegistry.create_card_instance("strike_r"))
	RunManager.run = run
	var c := CombatController.new()
	c.cards = executor
	add_child(c)
	_check(c.start_combat(run, id, true), "encounter %s" % id)
	return c


func _collect_handlers(node: Variant, out: Array[String]) -> void:
	if node is Array:
		for element: Variant in node: _collect_handlers(element, out)
	elif node is Dictionary:
		if node.get("op", "") == "custom": out.append(str(node.handler))
		for key: String in node: _collect_handlers(node[key], out)


func _card_handlers() -> void:
	var recorded := RecordingExecutor.new()
	var expected: Dictionary = {}
	for def: CardDef in DataRegistry.cards.values():
		for level: int in [0, 1]:
			var required: Array[String] = []
			_collect_handlers(def.get_effects(level), required)
			for id: String in required: expected[id] = true
			if required.is_empty(): continue
			var c := _battle("cultist_1", recorded)
			var card := DataRegistry.create_card_instance(def.id, level)
			if def.id == "lesson_learned": c.state.enemies[0].hp = 1
			if def.id == "deus_ex_machina":
				c.state.draw_pile.push_front(card)
				c.piles.draw_cards(1, c.state, c.powers, c.actions)
			else:
				c.state.hand.append(card)
				c.state.player.energy = 5
				_check(c.play_card(card, 0), "custom card %s" % def.id)
			c.free()
	_check(expected.size() == 64, "card data declares %d custom handlers" % expected.size())
	for id: String in expected:
		_check(recorded.seen.has(id), "card handler never executed: " + id)


func _card_lifecycle() -> void:
	var c := _battle("cultist_1", CardExecutor.new())
	var state: CombatState = c.state
	var p: PlayerCombatant = state.player
	var enemy: EnemyCombatant = state.enemies[0]
	var strike := DataRegistry.create_card_instance("strike_r")
	var forethought := DataRegistry.create_card_instance("forethought")
	state.hand.clear()
	state.hand.append(strike)
	state.hand.append(forethought)
	_check(c.play_card(forethought) and state.draw_pile.back() == strike and strike.free_to_play_once, "Forethought moves its chosen card")
	state.draw_pile.erase(strike)
	state.hand.append(strike)
	c.piles.process_end_of_turn_hand(state, c.powers, c.actions)
	_check(state.discard_pile.has(strike) and strike.get_effective_cost() == 0, "Forethought survives turn-end discard")
	state.discard_pile.erase(strike)
	state.hand.append(strike)
	p.energy = 0
	_check(c.play_card(strike, 0) and not strike.free_to_play_once, "Forethought consumes its discount on play")

	var rampage := DataRegistry.create_card_instance("rampage")
	state.hand.append(rampage)
	p.energy = 5
	var hp: int = enemy.hp
	c.play_card(rampage, 0)
	_check(hp - enemy.hp == rampage.get_def().base_damage and rampage.combat_damage_bonus > 0, "Rampage deals one hit and then increases damage")

	var shackles := DataRegistry.create_card_instance("dark_shackles", 1)
	state.hand.append(shackles)
	enemy.set_power_raw("artifact", 1)
	c.play_card(shackles, 0)
	_check(not enemy.has_power("artifact") and enemy.get_power("strength") == 0 and not enemy.has_power("gain_strength"), "Artifact blocks Dark Shackles and its restoration")
	state.hand.append(DataRegistry.create_card_instance("dark_shackles", 1))
	c.play_card(state.hand.back(), 0)
	_check(enemy.get_power("strength") == -15 and enemy.get_power("gain_strength") == 15, "Dark Shackles applies temporary -15 strength")
	c.end_turn()
	_check(enemy.get_power("strength") == 0 and not enemy.has_power("gain_strength"), "Dark Shackles expires at enemy turn end")
	state.hand.append(DataRegistry.create_card_instance("simmering_fury"))
	c.play_card(state.hand.back())
	c.end_turn()
	_check(p.stance == STS.StanceType.WRATH and state.hand.size() == 7, "Simmering Fury grants Wrath and extra draw next turn")
	c.free()


func _potion_lifecycle() -> void:
	var c := _battle("cultist_1", CardExecutor.new())
	var state: CombatState = c.state
	state.run.relics.append("sacred_bark")
	state.run.potions[0] = "fruit_juice"
	state.player.hp = 40
	state.player.max_hp = 100
	_check(c.use_potion(0) and state.run.max_hp == 110 and state.run.hp == 50, "Fruit Juice doubles with Bark and synchronizes HP")
	state.run.potions[0] = "regen_potion"
	_check(c.use_potion(0) and state.player.get_power("regen") == 10, "Regen potion doubles potency")
	c.end_turn()
	_check(state.run.hp == 60 and state.player.get_power("regen") == 9, "Regen heals and decrements once")
	state.run.potions[0] = "fairy_in_a_bottle"
	_check(not c.use_potion(0) and state.run.potions[0] == "fairy_in_a_bottle", "Fairy is automatic")
	state.player.hp = 1
	c._execute([{"op":"damage", "amount":5, "hits":3, "target":"player"}], {"source":state.enemies[0]})
	_check(state.run.potions[0].is_empty() and state.player.hp == 56 and state.run.hp == 56, "Fairy revives immediately so remaining hits land")
	state.run.potions[0] = "smoke_bomb"
	_check(c.use_potion(0) and state.escaped and state.combat_over and not state.victory, "Smoke Bomb escapes without victory")
	c.free()
	c = _battle("hexaghost", CardExecutor.new())
	c.state.run.potions[0] = "smoke_bomb"
	_check(not c.use_potion(0) and c.state.run.potions[0] == "smoke_bomb" and not c.state.combat_over, "Boss prevents Smoke Bomb consumption")
	c.free()


func _enemy_handlers() -> void:
	var recorded := RecordingExecutor.new()
	var c := _battle("writhing_mass_1", recorded)
	var e: EnemyCombatant = c.state.enemies[0]
	_move(c, e, "implant")
	_check(c.state.run.master_deck.back().def_id == "parasite", "implant adds Parasite to master deck")
	c.free()

	c = _battle("gremlin_leader_elite", recorded)
	e = c.state.enemies[2]
	_move(c, e, "encourage")
	_check(c.state.enemies[0].block == 10 and c.state.enemies[1].block == 10, "encourage shields both allies")
	_move(c, e, "rally")
	_check(c.state.enemies.size() == 4 and c.state.enemies.back().is_minion, "rally respects the three-minion cap")
	c.free()

	c = _battle("bronze_automaton", recorded)
	e = c.state.enemies[0]
	_move(c, e, "spawn_orbs")
	var orb: EnemyCombatant = c.state.enemies[1]
	_move(c, orb, "stasis")
	_check(orb.stasis_card != null and not c.state.draw_pile.has(orb.stasis_card), "stasis removes and holds its card")
	_move(c, orb, "support_beam")
	_check(e.block == 12, "support beam shields the automaton once")
	c.free()

	c = _battle("the_guardian", recorded)
	e = c.state.enemies[0]
	e.phase = 2
	e.set_power_raw("sharp_hide", 4)
	_move(c, e, "twin_slam")
	_check(e.phase == 1 and e.has_power("mode_shift") and not e.has_power("sharp_hide"), "guardian returns to offense")
	c.free()

	c = _battle("time_eater", recorded)
	e = c.state.enemies[0]
	e.hp = 1
	_move(c, e, "haste")
	_check(e.hp == floori(e.max_hp / 2.0), "Haste heals to exactly half")
	c.free()

	c = _battle("shelled_parasite_1", recorded)
	e = c.state.enemies[0]
	e.hp = 10
	c.state.player.block = 2
	var hp: int = c.state.player.hp
	_move(c, e, "suck")
	_check(e.hp > 10 and e.hp - 10 == hp - c.state.player.hp, "suck heals precisely unblocked damage")
	c.free()

	c = _battle("corrupt_heart", recorded)
	e = c.state.enemies[0]
	for i: int in range(5):
		if i == 0: e.set_power_raw("strength", -9)
		_move(c, e, "buff")
	_check(e.get_power("strength") == 70 and e.has_power("artifact") and e.has_power("painful_stabs") and e.get_power("beat_of_death") == 3, "heart cleanses negative strength and applies all five escalating buffs")
	c.free()

	c = _battle("hexaghost", recorded)
	e = c.state.enemies[0]
	var burn := DataRegistry.create_card_instance("burn")
	c.state.discard_pile.append(burn)
	_move(c, e, "inferno")
	_check(burn.upgrade_level == 1, "Inferno upgrades existing Burns")
	_move(c, e, "sear")
	_check(c.state.discard_pile.back().def_id == "burn" and c.state.discard_pile.back().upgrade_level == 1, "future Burns stay upgraded")
	c.free()

	c = _battle("shield_and_spear", recorded)
	_move(c, c.state.enemies[0], "bash")
	_check(c.state.player.get_power("strength") == -1, "shield debuffs strength with no orb slots")
	c.free()
	_check(recorded.seen.size() == 12, "executed %d enemy custom handlers" % recorded.seen.size())


func _move(c: CombatController, e: EnemyCombatant, id: String) -> void:
	EnemyAI.set_intent(e, c.state, id)
	_check(e.current_intent.move_id == id, "missing move %s/%s" % [e.enemy_id, id])
	c._enemy_turn(e)


func _encounters() -> void:
	var count: int = 0
	for id: String in DataRegistry.encounters:
		var c := _battle(id, CardExecutor.new())
		for i: int in range(24):
			if c.state.combat_over: break
			for e: EnemyCombatant in c.state.get_alive_enemies():
				_check(e.def.moves.has(e.current_intent.move_id), "%s/%s missing intent on turn %d" % [id, e.enemy_id, i])
			_check(c.end_turn(), "could not advance %s turn %d" % [id, i])
		c.free()
		count += 1
	_check(count >= 128, "exercised %d shared, story and tower encounters" % count)
