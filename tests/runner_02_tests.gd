extends Node

const Rules := preload("res://scripts/combat/runner_02.gd")
const Catalog := preload("res://scripts/data/runner_02_cards.gd")
const Elements := preload("res://scripts/combat/element_rules.gd")
var problems: Array[String] = []
var defs: Dictionary = {}
var ctrl: CombatController
var rules: Rules


func _check(condition: bool, message: String) -> void:
	if not condition:
		problems.append(message)


func _card(number: int, up: int = 0) -> CardInstance:
	var card: CardInstance = CardInstance.new("r02_%02d" % number, up)
	card.set_def_cache(defs[card.def_id])
	return card


func _fresh() -> void:
	if is_instance_valid(ctrl):
		ctrl.free()
	ctrl = CombatController.new()
	ctrl.state = CombatState.new()
	ctrl.state.instant_mode = true
	ctrl.state.turn_num = 1
	ctrl.state.player.max_hp = 100
	ctrl.state.player.hp = 100
	for i: int in 3:
		ctrl.state.enemies.append(EnemyCombatant.create_fallback("练习靶" + str(i), i, 200))
	for i: int in 25:
		ctrl.state.draw_pile.append(_card(1))
	rules = Rules.new()
	rules.host = ctrl
	rules.state = ctrl.state
	rules.data = ctrl.state.runner_data
	rules.initialize()
	rules.start_turn()


func _play(number: int, ids: Array = [], up: int = 0, index: int = 0) -> void:
	var card: CardInstance = _card(number, up)
	var target: EnemyCombatant = ctrl.state.enemies[index]
	if card.get_def().type == STS.CardType.ATTACK:
		Elements.before_card(card, target, ctrl.state, ctrl.piles)
	rules.resolve_card(card, target, {"drones": ids})


func drone_rules() -> bool:
	for row: Dictionary in Catalog.get_cards():
		var def: CardDef = CardDef.from_dict(row)
		defs[def.id] = def
		_check(def.has_tag("runner_v2") and def.prototype_pool and def.styles.size() == 1, "02 metadata " + def.id)
		_check(not def.flavor_cn.is_empty() and not def.format_description(1).contains("!"), "02 text " + def.id)
	_check(defs.size() == 30, "02 unique card count")
	_fresh()
	var target: EnemyCombatant = ctrl.state.enemies[0]
	_check(rules.formation_status().salvo_hits == 0 and not rules.blocked_reason(_card(18), target).is_empty(), "empty formation")
	_play(1)
	_check(target.hp == 194, "empty attack deals six")
	_play(3)
	_play(1)
	_play(1)
	_check(target.hp == 179, "ordinary pursuit once per body")
	_play(4, ["A"])
	_check(ctrl.state.player.block == 4 and rules.formation_status().end_block == 3, "shield after pursuit")
	rules.end_turn()
	_check(ctrl.state.player.block == 7, "shield triggers once at end turn")
	ctrl.state.turn_num += 1
	rules.start_turn()
	_play(12, ["A"])
	_check(rules.formation_status().end_block == 0 and rules.data.drones[0].restart_turn == 3, "shield breaks on overload")
	rules.end_turn()
	_check(rules.data.drones[0].restart_turn == 3, "still broken at overload turn end")
	ctrl.state.turn_num += 1
	rules.start_turn()
	var before_block: int = ctrl.state.player.block
	rules.end_turn()
	_check(rules.data.drones[0].restart_turn == 0 and ctrl.state.player.block == before_block and rules.data.drones[0].mode == "shield", "restart after missing full turn shield")

	_fresh()
	for i: int in 4:
		_play(3)
	_check(rules.formation_status().salvo_hits == 3 and rules.data.drones.size() == 3, "deploy at capacity")
	_play(23)
	_play(1)
	_play(18, ["A"])
	_play(3)
	_check(rules.data.drones[0].fired and rules.data.drones[0].mode == "cruise", "redeploy keeps A identity")
	_play(1)
	_check(ctrl.state.hand.size() == 1, "B is second distinct response")
	_play(10)
	_check(ctrl.state.hand.size() == 1 and rules.data.drones[2].fired, "salvo counts each letter once")
	_play(24, [], 1)
	_play(29)
	_play(17, ["A", "C"])
	_check(ctrl.state.player.block == 12 and rules.formation_status().end_block == 10, "two shield transitions produce ward + uniform")
	var prior_energy: int = ctrl.state.player.energy
	_play(25, ["A", "C"], 1)
	_check(rules.formation_status().salvo_hits == 1 and rules.formation_status().end_block == 0, "selective dual overload")
	_play(28)
	_play(21, [], 1)
	_check(ctrl.state.player.energy == prior_energy + 1 and ctrl.state.hand.size() == 2 and ctrl.state.player.block == 24, "two repairs trigger tea once and restore shield")
	_check(rules.data.drones[0].fired and rules.data.drones[2].fired, "repair keeps response marks")

	# 主段击倒中排，A 的追击击倒前排，之后的旁击与下一段分别排除实际命中对象。
	_fresh()
	_play(3)
	_play(3)
	_play(3)
	var front: EnemyCombatant = ctrl.state.enemies[0]
	var middle: EnemyCombatant = ctrl.state.enemies[1]
	var rear: EnemyCombatant = ctrl.state.enemies[2]
	middle.hp = 6
	front.hp = 5
	rear.hp = 30
	var snapshot: Dictionary = rules.data.duplicate(true)
	var report: Dictionary = rules.preview(_card(20), middle)
	var destinations: Array[int] = []
	for step: Dictionary in report.segments:
		destinations.append(step.target)
	_check(destinations == [0, 2, 1, 0, 2, 2, 2], "salvo preview redirects each hit and each side shot")
	_check(report.salvo_hits == 3 and rules.data == snapshot and middle.hp == 6 and front.hp == 5 and rear.hp == 30, "preview is read-only")
	_play(20, [], 0, 1)
	_check(middle.hp == 0 and front.hp == 0 and rear.hp == 19, "real shot order matches preview")

	_fresh()
	_play(22, [], 1)
	_play(5)
	_check(ctrl.state.hand.size() == 1, "first pursuit draws")
	_play(5)
	_check(ctrl.state.hand.size() == 1, "spent pursuit cannot draw")
	_play(12, ["A"])
	var count: int = ctrl.state.hand.size()
	_play(9, ["A"])
	_check(rules.data.drones[0].restart_turn == 0 and ctrl.state.hand.size() == count, "basic repair vs draw")
	_play(9)
	_check(ctrl.state.hand.size() == count + 1, "fallback repair draw")
	_play(12, ["A"])
	_play(27, ["A"], 1)
	_check(rules.formation_status().slots[0].mode == "empty", "damaged drone can fuel dive")
	ctrl.state.turn_num += 1
	rules.start_turn()
	_check(rules.data.drones[0].mode == "cruise" and not rules.data.drones[0].fired, "escort power restores empty crew next turn")
	_fresh()
	target = ctrl.state.enemies[0]
	_play(30, [], 1)
	_check(target.hp == 186 and ctrl.state.enemies[1].hp == 189 and ctrl.state.enemies[2].hp == 189, "empty finale deploys and attacks all before salvo")
	_play(4, ["A"])
	_play(7)
	_check(target.hp == 179, "shield bonus to folding prism")
	_play(16)
	_check(target.hp == 169, "solo bonus counts shield drone")
	_play(6, ["A"], 1)
	_check(rules.formation_status().salvo_hits == 2 and ctrl.state.player.block == 7, "deploy and switch existing shield back to cruise")
	_play(8, ["A"], 1)
	_play(11)
	_check(ctrl.state.hand.size() == 1 and ctrl.state.player.block == 16, "mixed formation grants draw")
	_play(25, ["A"])
	_play(19, [], 1)
	_check(ctrl.state.hand.size() == 3 and ctrl.state.discard_pile.size() == 1, "faulted draw-three discard-one")
	_play(13, ["A"])
	_play(14)
	_check(rules.data.drones[0].mode == "empty" and ctrl.state.hand.size() == 4, "remove fault and draw from earlier deployment")
	_play(3)
	_play(3)
	_play(17, ["A", "B", "C"])
	var aligned: Dictionary = rules.preview(_card(30), target)
	_check(aligned.salvo_hits == 0 and aligned.end_block == 9, "full shield formation has no vacant slot for finale")
	_play(30)
	_check(rules.formation_status().salvo_hits == 0, "full shield formation preserved")
	ctrl.free()
	_card_entry_points()
	return problems.is_empty()


func _card_entry_points() -> void:
	var run: RunState = RunState.new()
	run.character_class = STS.CharacterClass.DEFECT
	run.flags = {"chassis_cards": true, "runner_edition": 2}
	run.hp = 75
	run.max_hp = 75
	run.rng = RunRngSuite.new("DRONE-ENTRY")
	for number: int in [1, 1, 1, 1, 2, 2, 2, 3, 3, 4]:
		run.master_deck.append(_card(number))
	ctrl = CombatController.new()
	add_child(ctrl)
	_check(ctrl.start_combat(run, "two_louse", true), "02 combat starts")
	var s: CombatState = ctrl.state
	_check(s.hand.size() == 5 and s.hand.any(func(c: CardInstance) -> bool: return c.def_id == "r02_03"), "guaranteed deployment occupies a normal draw")
	for enemy: EnemyCombatant in s.enemies:
		enemy.hp = 20000
		enemy.max_hp = enemy.hp
		enemy.powers.clear()
	for up: int in 2:
		for number: int in range(1, 31):
			var card: CardInstance = _card(number, up)
			s.player.energy = 12
			s.hand.clear()
			s.hand.append(card)
			for i: int in 3:
				var drone: Dictionary = s.runner_data.drones[i]
				drone.mode = "shield" if i == 1 else "cruise"
				drone.restart_turn = s.turn_num + 1 if i == 2 else 0
				drone.fired = false
			var picks: Dictionary = {}
			var spec: Dictionary = ctrl.get_runner_choices(card, 0)
			if not spec.is_empty():
				var ids: Array[String] = []
				for option: Dictionary in spec.options.slice(0, spec.max):
					ids.append(option.id)
				picks[spec.key] = ids
			var before: Dictionary = s.runner_data.duplicate(true)
			ctrl.preview_runner_card(card, s.enemies[0], picks)
			_check(s.runner_data == before, card.def_id + " preview changed crew")
			if number == 18:
				_check(not ctrl.play_card(card, 0, {"drones": ["Z"]}) and s.hand.has(card) and s.player.energy == 12, "invalid dive spends nothing")
			_check(ctrl.play_card(card, 0, picks), card.get_display_name() + " normal play")
			_check(card.times_played_this_combat == 1 and not s.hand.has(card), card.get_display_name() + " resolved")
	ctrl.free()
