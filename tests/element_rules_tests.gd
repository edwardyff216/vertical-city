extends Node

const Elements = preload("res://scripts/combat/element_rules.gd")
var problems: Array[String] = []


func check(ok: bool, message: String) -> void:
	if not ok:
		problems.append(message)


func battle(style: String = "", encounter: String = "two_louse") -> CombatController:
	var run := RunState.new()
	run.flags["card_style"] = style
	run.max_hp = 100
	run.hp = 72
	run.rng = RunRngSuite.new("ELEMENTS")
	for i: int in range(10):
		run.master_deck.append(DataRegistry.create_card_instance("strike_r"))
	var ctrl := CombatController.new()
	add_child(ctrl)
	check(ctrl.start_combat(run, encounter, true), "element encounter")
	for enemy: EnemyCombatant in ctrl.state.enemies:
		enemy.hp = 200
		enemy.max_hp = 200
		enemy.powers.clear()
		enemy.current_intent = IntentData.from_dict({"move_id":"probe", "type":STS.IntentType.ATTACK, "base_damage":10})
	return ctrl


func play(ctrl: CombatController, id: String, index: int = 0) -> CardInstance:
	var card: CardInstance = DataRegistry.create_card_instance(id)
	ctrl.state.player.energy = 12
	ctrl.state.hand.append(card)
	check(ctrl.play_card(card, index), "could not play " + id)
	return card


func element_rules() -> bool:
	var ctrl := battle()
	var s: CombatState = ctrl.state
	var front: EnemyCombatant = s.enemies[0]
	var back: EnemyCombatant = s.enemies[1]
	play(ctrl, "ember_round")
	var hp: int = front.hp
	ctrl.end_turn()
	check(front.hp == hp - 2 and front.element_stacks.fire == 1, "burn ticks and decays")
	play(ctrl, "cold_snap_round")
	check(Elements.effective_intent(front).base_damage == maxi(0, front.current_intent.base_damage - 2), "freeze modifies preview and action")
	play(ctrl, "cold_snap_round")
	play(ctrl, "cold_snap_round")
	back.current_intent = IntentData.from_dict({"move_id":"idle", "type":STS.IntentType.STUN})
	hp = s.player.hp
	ctrl.end_turn()
	check(s.player.hp == hp and not front.element_stacks.has("ice"), "freeze cancels action at three")
	front.current_intent = IntentData.from_dict({"move_id":"hyper_beam", "type":STS.IntentType.ATTACK, "base_damage":27})
	back.current_intent = IntentData.from_dict({"move_id":"idle", "type":STS.IntentType.STUN})
	hp = back.hp
	for i: int in range(3):
		play(ctrl, "chain_probe")
	check(back.hp == hp - 9 and Elements.interruption(front) == "麻痹", "lightning arcs and interrupts charged intent")
	hp = s.player.hp
	ctrl.end_turn()
	check(s.player.hp == hp, "charge attack cancelled")
	front.block = 20
	hp = front.hp
	play(ctrl, "breach_charge")
	check(front.block == 0 and front.hp == hp - 5 and s.formation().back() == front, "break and push")
	play(ctrl, "void_line")
	check(s.formation().front() == front and s.get_enemy(0) == front, "pull preserves target identity")
	var retrieved: CardInstance = DataRegistry.create_card_instance("bash")
	s.hand.clear()
	s.discard_pile.append(retrieved)
	play(ctrl, "void_line")
	check(s.hand.has(retrieved), "front pull retrieves discard")
	play(ctrl, "arcane_trace")
	hp = front.hp
	play(ctrl, "mark_detonator")
	check(hp - front.hp == 15 and not front.element_stacks.has("arcane"), "mark detonation consumes all four marks")
	var rewritten: CardInstance = CardInstance.from_dict(DataRegistry.create_card_instance("ember_round").to_dict())
	rewritten.element_override = "arcane"
	var copy: CardInstance = CardInstance.from_dict(rewritten.to_dict()).duplicate_for_combat()
	s.hand.append(copy)
	check(copy.get_element() == "arcane" and ctrl.play_card(copy, 0) and front.element_stacks.arcane == 2, "reforge survives save/combat copy and changes effect")
	# A repeated play retargets if the first copy killed its original target.
	front.hp = 1
	s.player.set_power_raw("duplication", 1)
	play(ctrl, "arcane_trace")
	check(front.is_dead and back.element_stacks.get("arcane", 0) == 2, "repeat applies element to the surviving target")
	s.hand.clear()
	s.hand.append(rewritten)
	play(ctrl, "dual_wield", -1)
	check(s.hand.size() == 2 and s.hand[1].element_override == "arcane", "in-battle duplicate carries the reforge")
	ctrl.free()
	for key: String in Elements.Cards.STYLES:
		ctrl = battle(key)
		s = ctrl.state
		var kit: Dictionary = Elements.Cards.STYLES[key]
		check(s.style_charge == (1 if key == "charge" else 0), "charge style opening")
		check(s.player.block == (2 if key == "counter" else 0), "counter style opening")
		hp = s.player.hp
		for i: int in range(4):
			play(ctrl, "defend_r")
			if key == "combo" and i == 2:
				check(s.player.energy == 12, "combo refunds third card")
		if key == "support":
			check(s.player.hp == hp + 2, "support heals twice")
		var ultimate: CardInstance = play(ctrl, kit.ultimate)
		check(s.style_charge == 0 and s.exhaust_pile.has(ultimate), "consume charged ultimate " + key)
		if key == "counter":
			var enemy: EnemyCombatant = s.enemies[0]
			check(Elements.interruption(enemy) == "防反", "parry arms against displayed attack")
			hp = enemy.hp
			ctrl.end_turn()
			check(enemy.hp == hp - 14, "parry counterattack at enemy action")
		ctrl.free()
	for color: int in range(4):
		var available: Dictionary = {}
		for card: CardDef in DataRegistry.get_reward_card_pool(color):
			if card.has_tag("shared_element"):
				available[card.element] = true
		check(available.size() == 6, "all six elements in ordinary rewards")
	var run := RunState.new()
	run.flags["card_style"] = "counter"
	run.rng = RunRngSuite.new("ELEMENT-REWARDS")
	for i: int in 30:
		var pack: Array[CardInstance] = RewardGenerator.generate_card_reward(run)
		if pack.any(func(c: CardInstance) -> bool: return c.get_def().rarity != STS.CardRarity.RARE):
			check(pack.any(func(c: CardInstance) -> bool: return c.get_def().has_tag("shared_element")), "ordinary packs offer a build option")
	return problems.is_empty()
