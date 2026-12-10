extends Node

const Catalog = preload("res://scripts/data/runner_03_cards.gd")
var problems: Array[String] = []


func check(ok: bool, message: String) -> void:
	if not ok:
		problems.append(message)


func battle(encounter: String = "f01_squad") -> CombatController:
	var run := RunState.new()
	run.character_class = STS.CharacterClass.SILENT
	run.flags = {"chassis_cards":true, "runner_edition":2}
	run.max_hp = 100
	run.hp = 100
	run.rng = RunRngSuite.new("MIMIC")
	for id: String in STS.get_runner_starting_deck_ids(run.character_class, 0):
		run.master_deck.append(DataRegistry.create_card_instance(id))
	var ctrl := CombatController.new()
	add_child(ctrl)
	check(ctrl.start_combat(run, encounter, true), "start " + encounter)
	for enemy: EnemyCombatant in ctrl.state.enemies:
		enemy.hp = 350
		enemy.max_hp = 350
		enemy.block = 0
		enemy.powers.clear()
	return ctrl


func play(ctrl: CombatController, id: String, index: int = 0, level: int = 0, picks: Dictionary = {}) -> CardInstance:
	var card: CardInstance = DataRegistry.create_card_instance(id, level)
	ctrl.state.hand.append(card)
	ctrl.state.player.energy = 20
	check(ctrl.play_card(card, index, picks), "play " + id)
	return card


func form_rules() -> void:
	var ctrl: CombatController = battle()
	var s: CombatState = ctrl.state
	var first: EnemyCombatant = s.enemies[0]
	check(s.hand.size() == 5 and s.hand.any(func(c: CardInstance) -> bool: return c.def_id == "r03_04"), "normal opening includes steal")
	s.hand.clear()
	play(ctrl, "r03_02")
	check(s.player.block == 8 and s.runner_data.visited.has("door"), "door entry block")
	var blade: CardInstance = DataRegistry.create_card_instance("r03_18")
	check(ctrl.preview_runner_card(blade, first).damage == 13, "door to blade preview")
	var hp: int = first.hp
	play(ctrl, "r03_18")
	check(hp - first.hp == 13, "door to blade damage")
	hp = first.hp
	play(ctrl, "r03_01")
	check(hp - first.hp == 6, "cannot collect same form twice")
	play(ctrl, "r03_02")
	check(s.player.block == 13, "returning to door does not award double entry")
	play(ctrl, "r03_14")
	play(ctrl, "r03_25")
	var guard: int = s.player.block
	hp = first.hp
	DamageCalc.apply_damage_to_entity(first, s.player, 9, s)
	DamageCalc.apply_damage_to_entity(first, s.player, 9, s)
	check(s.player.block == guard - 15 and first.hp == hp - 4, "incoming reduction and retaliation each trigger on first hit")
	var form: String = s.runner_data.form
	ctrl.end_turn()
	check(s.runner_data.visited.is_empty() and s.runner_data.form == form, "turn preserves form and refreshes rewards")
	ctrl.free()


func steal_rules() -> void:
	var ctrl: CombatController = battle()
	var s: CombatState = ctrl.state
	s.hand.clear()
	var first: EnemyCombatant = s.enemies[0]
	var second: EnemyCombatant = s.enemies[1]
	EnemyAI.set_intent(first, s, "baffle")
	EnemyAI.set_intent(second, s, "brace")
	var steal: CardInstance = DataRegistry.create_card_instance("r03_04")
	var one: Dictionary = ctrl.preview_runner_card(steal, first).sample
	var two: Dictionary = ctrl.preview_runner_card(steal, second).sample
	check(one.name_cn == "仿·折板顶推" and two.name_cn == "仿·替同伴插入撑板", "two independently named live previews")
	check(s.runner_data.album.is_empty(), "preview leaves album empty")
	var unplayable: CardInstance = DataRegistry.create_card_instance("r03_20")
	s.hand.append(unplayable)
	check(not ctrl.can_play_card(unplayable).ok, "empty replay is blocked")
	s.hand.clear()
	play(ctrl, "r03_04")
	var original: CardInstance = s.hand[0]
	check(original.sample_snapshot == one and original.master_uid == 0 and original.is_exhaust() and original.is_retain(), "generated instance has own snapshot and retention")
	var view := CardView.new()
	add_child(view)
	view.setup(original)
	check(view.get("_title_label").text == one.name_cn, "the hand renders the observed move name")
	view.free()
	var hp: int = second.hp
	play(ctrl, "r03_17", 1)
	check(s.runner_data.album == two and s.player.block == 5, "switch source and reward")
	check(original.get_display_name() == one.name_cn and ctrl.play_card(original, 1) and second.hp == hp - 5 and s.player.block == 9, "old source card remains playable")
	play(ctrl, "r03_02")
	check(s.runner_data.album == two and s.runner_data.form == "door", "ordinary transformation preserves album")
	second.formation_rank = -5
	second.is_dead = true
	play(ctrl, "r03_20")
	var replay: CardInstance = s.hand.back()
	check(replay.sample_snapshot == two and replay.get_effective_cost() == 0, "dead source still replays with a local discount")
	var saved: CardInstance = CardInstance.from_dict(JSON.parse_string(JSON.stringify(replay.to_dict())))
	check(saved.sample_snapshot == two and saved.get_effective_cost() == 0 and saved.master_uid == 0, "sample round-trip")
	check(saved.duplicate_as_new().get_display_name() == replay.get_display_name() and not saved.can_upgrade(), "sample clone and fixed grade")
	check(s.run.master_deck.size() == 10, "generated cards never enter master deck")
	check(ctrl.prepare_save(), "snapshot after replay")
	var restored := CombatController.new()
	add_child(restored)
	var loaded: RunState = RunState.from_dict(JSON.parse_string(JSON.stringify(s.run.to_dict())))
	check(restored.start_combat(loaded, "f01_squad", true), "restore mimic encounter")
	check(restored.state.runner_data.album == two and restored.state.hand.back().sample_snapshot == two, "combat save retains album and hand snapshot")
	check(restored.state.enemies[1].is_dead and restored.state.hand.back().get_effective_cost() == 0, "combat save retains source death and replay price")
	restored.free()
	s.run.relics.append("runic_dome")
	var hidden: Dictionary = ctrl.preview_runner_card(steal, first).sample
	check(hidden.name_cn == "仿·幕布" and hidden.move_name_cn.is_empty() and hidden.move_id.is_empty(), "hidden move metadata remains hidden")
	ctrl.free()


func signatures() -> void:
	var ctrl: CombatController = battle()
	var s: CombatState = ctrl.state
	var steal: CardInstance = DataRegistry.create_card_instance("r03_04")
	for id: String in Catalog.SIGNATURES:
		var def: EnemyDef = DataRegistry.get_enemy(id)
		check(def != null, "signature exists " + id)
		if def == null:
			continue
		var actor: EnemyCombatant = EnemyCombatant.from_enemy_def(def, 0, 0, s.ai_rng)
		s.enemies[0] = actor
		EnemyAI.set_intent(actor, s)
		var preview: Dictionary = ctrl.preview_runner_card(steal, actor).sample
		check(preview.enemy_id == id and preview.card_id == "r03_sample_" + str(Catalog.SIGNATURES[id][0]), "preview signature " + id)
		s.hand.clear()
		play(ctrl, "r03_04")
		var generated: CardInstance = s.hand.back()
		check(generated.sample_snapshot == preview and generated.get_base_cost() == preview.cost, "steal signature " + id)
		check(ctrl.play_card(generated, 1), "execute signature " + id)
		check(s.exhaust_pile.has(generated), "consume signature " + id)
	ctrl.free()


func fallback_templates() -> void:
	var ctrl: CombatController = battle()
	var s: CombatState = ctrl.state
	var enemy: EnemyCombatant = s.enemies[0]
	var steal: CardInstance = DataRegistry.create_card_instance("r03_04")
	for entry: Array in [
		[STS.IntentType.ATTACK, 1, "attack"], [STS.IntentType.ATTACK, 6, "multi"],
		[STS.IntentType.ATTACK_DEFEND, 1, "guarded_attack"], [STS.IntentType.ATTACK_DEBUFF, 1, "weak_attack"],
		[STS.IntentType.DEFEND_DEBUFF, 1, "guard"], [STS.IntentType.BUFF, 1, "buff"],
		[STS.IntentType.STRONG_DEBUFF, 1, "debuff"], [STS.IntentType.ESCAPE, 1, "curtain"],
		[STS.IntentType.MAGIC, 1, "buff", [{"op":"heal","amount":999}]],
		[STS.IntentType.BUFF, 1, "curtain", [{"op":"spawn_minion","enemy_id":"dagger"}]],
	]:
		enemy.current_intent = IntentData.from_dict({"type":entry[0], "hits":entry[1], "move_id":"probe",
			"move_name_cn":"试演", "base_damage":999, "effects":entry[3] if entry.size() > 3 else []})
		var sample: Dictionary = ctrl.preview_runner_card(steal, enemy).sample
		check(sample.card_id == "r03_sample_" + entry[2] and sample.cost == 1, "player-sized intent template " + str(entry))
		check(sample.name_cn == ("仿·幕布" if entry[2] == "curtain" else "仿·试演"), "public move label")
	ctrl.free()


func signature_choices_and_hits() -> void:
	var ctrl: CombatController = battle()
	var s: CombatState = ctrl.state
	var enemy: EnemyCombatant = s.enemies[0]
	s.hand.clear()
	enemy.block = 8
	var hp: int = enemy.hp
	play(ctrl, "r03_sample_f10")
	check(enemy.hp == hp - 4 and enemy.block == 5, "seam attack leaves five bypassed guard intact")
	s.discard_pile.clear()
	var eligible := DataRegistry.create_card_instance("r03_01")
	s.discard_pile.append(eligible)
	ctrl.piles.create_card_in_pile("strike_g", STS.CardPile.DISCARD, s)
	var tape := DataRegistry.create_card_instance("r03_sample_f05")
	s.hand.append(tape)
	var choices: Dictionary = ctrl.get_runner_choices(tape)
	check(choices.options.size() == 1 and choices.options[0].id == str(eligible.uid), "rewind excludes generated non-sample cards too")
	check(ctrl.play_card(tape, -1, {"card_uid":[str(eligible.uid)]}) and s.hand.has(eligible), "rewind draws the selected card")
	var status: CardInstance = ctrl.piles.create_card_in_pile("wound", STS.CardPile.HAND, s)
	var count: int = s.hand.size()
	play(ctrl, "r03_sample_f09", -1, 0, {"card_uid":[str(status.uid)]})
	check(s.exhaust_pile.has(status) and s.hand.size() == count + 1, "shedding a status draws two")
	var old_energy: int = 20
	play(ctrl, "r03_sample_f11", -1)
	check(s.player.energy == old_energy, "solar sample repays the energy spent")
	ctrl.free()


func overflow_and_cards() -> void:
	var ctrl: CombatController = battle("f01_boss")
	var s: CombatState = ctrl.state
	s.hand.clear()
	for index: int in STS.MAX_HAND_SIZE - 1:
		s.hand.append(DataRegistry.create_card_instance("r03_02"))
	play(ctrl, "r03_30")
	var held: CardInstance = s.hand.back()
	var overflow: CardInstance
	for card: CardInstance in s.discard_pile:
		if card.def_id == "r03_sample_f01":
			overflow = card
	check(held.def_id == "r03_sample_f01" and overflow != null and held != overflow, "overflow goes to discard")
	check(held.get_effective_cost() == 1 and overflow != null and overflow.get_effective_cost() == 1, "two generated copies discounted independently")
	ctrl.end_turn()
	check(s.hand.has(held) and held.get_effective_cost() == 2 and overflow.get_effective_cost() == 2, "retention and discounts across a turn")
	s.hand.clear()
	play(ctrl, "r03_29")
	var encore: CardInstance = s.hand.back()
	check(encore.get_effective_cost() == 1, "replay discounts its own new sample")
	ctrl.piles.discard_card(encore, s, ctrl.powers)
	check(encore.get_effective_cost() == 1, "sample discount follows a same-turn discard")
	var dupe: CardInstance = ctrl.piles.create_card_in_pile(encore.def_id, STS.CardPile.HAND, s, false, "top", {"sample_snapshot":encore.sample_snapshot})
	check(dupe.get_effective_cost() == 1, "later generated sample receives encore discount")
	ctrl.free()
	for level: int in [0, 1]:
		for number: int in range(1, 31):
			ctrl = battle()
			s = ctrl.state
			s.hand.clear()
			play(ctrl, "r03_04")
			var id: String = "r03_%02d" % number
			var played: CardInstance = play(ctrl, id, 0, level)
			check(played.times_played_this_combat == 1, "complete %s/+%d" % [id, level])
			ctrl.free()


func mimic_rules() -> bool:
	form_rules()
	steal_rules()
	signatures()
	fallback_templates()
	signature_choices_and_hits()
	overflow_and_cards()
	return problems.is_empty()
