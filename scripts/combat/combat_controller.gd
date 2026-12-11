class_name CombatController
extends Node

const Elements = preload("res://scripts/combat/element_rules.gd")
## A battle owns its action queue, including UI choices. Only the current turn may accept input.

const Encounters = preload("res://scripts/data/encounters_data.gd")
const RoomEncounters = preload("res://scripts/combat/room_encounters.gd")

const RunnerCheckpoint = preload("res://scripts/combat/runner_checkpoint.gd")
const Dialogue = preload("res://scripts/combat/dialogue_encounter.gd")
const Rules = preload("res://scripts/combat/runner_rules.gd")
const RULE_SCRIPTS = {
	"r01": preload("res://scripts/combat/runner_01.gd"),
	"r02": preload("res://scripts/combat/runner_02.gd"),
	"r03": preload("res://scripts/combat/runner_03.gd"),
}
var _preflight_choice: bool = false
var runner_rules: Dictionary = {}
var state: CombatState
var actions := ActionManager.new()
var cards := CardExecutor.new()
var powers := PowerManager.new()
var orbs := OrbManager.new()
var stances := StanceManager.new()
var piles := PileManager.new()
var relics := RelicHooks.new()
var potions := PotionExecutor.new()
var _finished: bool = false


func _exit_tree() -> void:
	actions.clear()


func _ready() -> void:
	get_node("/root/EventBus").connect("card_choice_resolved", _on_choice)


func start_combat(run: RunState, encounter_id: String, instant_mode: bool = false, burning_elite: bool = false) -> bool:
	if run == null or (state != null and not _finished):
		return false
	var registry: Node = get_node("/root/DataRegistry")
	var encounter: Dictionary = registry.call("get_encounter", encounter_id)
	if encounter.is_empty() or run.hp <= 0:
		return false
	state = CombatState.new(run)
	state.instant_mode = instant_mode
	state.on_draw_effects = _execute
	state.on_auto_play = _auto_play
	state.encounter_id = encounter_id
	state.is_elite = str(encounter.get("pool", "")) == "elite"
	state.is_boss = str(encounter.get("pool", "")) == "boss"
	state.is_burning_elite = burning_elite
	_finished = false
	actions.clear()
	actions.instant_mode = instant_mode
	runner_rules.clear()
	if run.uses_runner_cards():
		state.runner_host = self
		var primary: String = {STS.CharacterClass.IRONCLAD:"r01", STS.CharacterClass.DEFECT:"r02", STS.CharacterClass.SILENT:"r03"}.get(run.character_class, "")
		for prefix: String in RULE_SCRIPTS:
			var rule: Rules = RULE_SCRIPTS[prefix].new()
			rule.host = self
			rule.state = state
			rule.data = {}
			runner_rules[prefix] = rule
			state.runner_states[prefix] = rule.data
			if primary == prefix:
				state.runner_data = rule.data
			rule.initialize()
		if RunnerCheckpoint.restore(state, run.current_room_data.get("runner_checkpoint", {})):
			state.emit_bus("combat_started", [encounter_id, state.enemies])
			piles.emit_piles_changed(state)
			state.emit_bus("combat_state_changed")
			return true
	var ids: Array[String] = Encounters.resolve_enemy_list(encounter, run.rng.monster if run.rng != null else state.ai_rng)
	RoomEncounters.prepare(encounter, state, ids)
	var offsets: Array = encounter.get("offsets", [])
	var configs: Array = encounter.get("enemy_configs", [])
	var burning_buff: String = str(state.misc_rng.pick(["strength", "hp", "metallicize", "regen"])) if burning_elite else ""
	for i: int in range(ids.size()):
		var enemy: EnemyCombatant = cards._create_enemy_instance(ids[i], i, state, powers)
		RoomEncounters.configure_enemy(enemy, state)
		var config: Dictionary = configs[i] if i < configs.size() else {}
		enemy.block = int(config.get("starting_block", 0))
		if i < offsets.size() and offsets[i] is Vector2:
			enemy.world_pos = Vector2(1380, 620) + Vector2(offsets[i])
		enemy.is_minion = bool(config.get("is_minion", enemy.is_minion))
		if bool(config.get("start_awake", false)):
			enemy.is_asleep = false
			powers.remove_power(enemy, "metallicize", state)
		if bool(config.get("hard_mode_bellow", false)):
			enemy.block = 9 if run.ascension >= 17 else 6
			powers.apply_power(enemy, "strength", 5 if run.ascension >= 17 else 3, state, enemy, true)
		if burning_elite:
			enemy.is_burning_elite = true
			enemy.burning_buff_type = burning_buff
			match burning_buff:
				"hp":
					enemy.max_hp = roundi(enemy.max_hp * 1.25)
					enemy.hp = enemy.max_hp
				"strength": powers.apply_power(enemy, burning_buff, run.act + 1, state, enemy, true)
				"metallicize": powers.apply_power(enemy, burning_buff, run.act * 2 + 2, state, enemy, true)
				"regen": powers.apply_power(enemy, burning_buff, run.act * 2 + 1, state, enemy, true)
		state.enemies.append(enemy)
		EnemyAI.set_intent(enemy, state, str(config.get("initial_move", "")))
	if ids.has("spire_spear") and ids.has("spire_shield"):
		powers.apply_power(state.player, "surrounded", 1, state, state.player, true)
	piles.init_piles_from_deck(state)
	if run.uses_runner_cards():
		var primary: String = {STS.CharacterClass.DEFECT:"r02", STS.CharacterClass.SILENT:"r03"}.get(run.character_class, "")
		var guaranteed: String = {"r02":"r02_03", "r03":"r03_04"}.get(primary, "")
		for opening: CardInstance in state.draw_pile:
			if opening.def_id == guaranteed:
				state.draw_pile.erase(opening)
				state.draw_pile.push_front(opening)
				break
	state.player.max_energy += relics.get_starting_energy_bonus(state)
	relics.on_combat_start(state, powers, orbs, stances, piles)
	state.emit_bus("combat_started", [encounter_id, state.enemies])
	_start_turn()
	_drain()
	return true


func _process(delta: float) -> void:
	if state != null and not _finished and actions.is_busy() and not actions.is_waiting_for_choice:
		if not actions.step(delta): state.emit_bus("combat_state_changed")
		_reconcile()


func _on_choice(id: String, selected: Array) -> void:
	if actions.resolve_choice(id, selected):
		_drain()


func _drain() -> void:
	if actions.instant_mode:
		actions.flush_instant()
	elif actions.is_busy():
		actions.step(0)
	_reconcile()
	state.emit_bus("combat_state_changed")


func prepare_save() -> bool:
	if state == null or not state.run.uses_runner_cards() or _finished:
		return true
	if not _input_available() and not _preflight_choice:
		return false
	state.run.current_room_data["runner_checkpoint"] = RunnerCheckpoint.capture(state)
	return true


func _input_available() -> bool:
	return state != null and state.is_player_turn and not state.combat_over and not actions.is_busy() and not actions.is_processing


func can_negotiate(option_id: String) -> bool:
	if not _input_available() or _preflight_choice or not Dialogue.OPTIONS.has(option_id):
		return false
	var progress: Dictionary = Dialogue.progress(state.run)
	return (not progress.is_empty() and int(progress.player) > 0 and int(progress.turn) != state.turn_num
		and state.player.energy >= Dialogue.ENERGY_COST and state.get_first_alive_enemy() != null)


func negotiate(option_id: String) -> bool:
	if not can_negotiate(option_id):
		return false
	var option: Dictionary = Dialogue.OPTIONS[option_id]
	var progress: Dictionary = Dialogue.progress(state.run)
	progress.turn = state.turn_num
	progress.player = maxi(0, int(progress.player) - int(option.reply))
	state.player.energy -= Dialogue.ENERGY_COST
	state.player.energy_spent_this_combat += Dialogue.ENERGY_COST
	if int(progress.player) > 0:
		progress.opponent = maxi(0, int(progress.opponent) - int(option.pressure))
		progress.line = str(option.response)
	else:
		progress.line = "你被反质询打断。只能用卡牌继续应对。"
	if int(progress.opponent) == 0:
		var outcome: String = "mixed" if state.total_damage_dealt > 0 else "negotiation"
		_finish(outcome)
	else:
		state.emit_bus("energy_changed", [state.player.energy, state.player.max_energy])
		state.emit_bus("combat_state_changed")
	return true


func _rule(card: CardInstance) -> Rules:
	return runner_rules.get(card.def_id.get_slice("_", 0)) if card != null else null


func get_ready_parts() -> Array[CardInstance]:
	if runner_rules.has("r01") and (state.run.character_class == STS.CharacterClass.IRONCLAD or state.runner_states.r01.get("foreign_workbench", false)):
		return runner_rules.r01.ready_parts()
	return []


func previews_thermal(card: CardInstance, target: EnemyCombatant) -> bool:
	if target == null or not runner_rules.has("r01") or card.def_id.begins_with("r01_"):
		return false
	var gear: Dictionary = state.runner_states.r01
	return (gear.installed.sight == "r01_part_03_sight"
		and not gear.turn.get("attack_intent_hit", false)
		and card.get_def().type == STS.CardType.ATTACK and not target.has_power("artifact")
		and target.current_intent != null and target.current_intent.is_attack())


func runner_cost(card: CardInstance, normal_cost: int) -> int:
	var rule := _rule(card)
	return rule.live_cost(card, normal_cost) if rule != null else normal_cost


func runner_on_draw(card: CardInstance, opening_draw: bool) -> void:
	for rule: Rules in runner_rules.values():
		rule.on_draw(card, opening_draw)


func runner_retaliate(source: EnemyCombatant, amount: int) -> void:
	runner_rules.r03.direct_hit(source, amount)


func preview_runner_card(card: CardInstance, target: EnemyCombatant = null, picks: Dictionary = {}) -> Dictionary:
	var rule := _rule(card)
	return rule.preview(card, target, picks) if rule != null else {}


func get_runner_choices(card: CardInstance, target_index: int = -1, picks: Dictionary = {}) -> Dictionary:
	var rule := _rule(card)
	return rule.choice(card, state.get_enemy(target_index), picks) if rule != null else {}


func can_play_card(card: CardInstance, target_index: int = -1) -> Dictionary:
	if not _input_available() or (not state.hand.has(card) and (card == null or not card.def_id.begins_with("r01_part_") or not get_ready_parts().has(card))):
		return {"ok": false, "reason": "请等待当前行动结算"}
	var target: EnemyCombatant = state.get_enemy(target_index)
	if target_index >= 0 and (target == null or not target.is_alive()):
		return {"ok": false, "reason": "目标已失效"}
	var rule := _rule(card)
	if rule != null:
		var reason := rule.blocked_reason(card, target if target != null else state.get_first_alive_enemy())
		if not reason.is_empty():
			return {"ok":false, "reason":reason}
	return cards.can_play_card(card, state, target, relics)


## Preflight choices run before energy, piles and combat RNG change.
func play_card(card: CardInstance, target_index: int = -1, selections: Dictionary = {}) -> bool:
	if not bool(can_play_card(card, target_index).ok):
		return false
	var target := state.get_enemy(target_index)
	if target == null and card.get_def().target in [STS.CardTarget.ENEMY, STS.CardTarget.SELF_AND_ENEMY]:
		target = state.get_first_alive_enemy()
	return _prepare_play(card, target, selections, {})


func _prepare_play(card: CardInstance, target: EnemyCombatant, provided: Dictionary, accepted: Dictionary) -> bool:
	var target_index := state.enemies.find(target) if target != null else -1
	if target != null and (target_index < 0 or not target.is_alive()):
		return false
	var spec := get_runner_choices(card, target_index, accepted)
	if spec.is_empty():
		for key: Variant in provided:
			if not accepted.has(key):
				return false
		return _commit_play(card, target_index, accepted)
	var key: String = spec.key
	if accepted.has(key):
		return false
	var options: Array = spec.options
	var minimum: int = int(spec.get("min", 1))
	var maximum: int = int(spec.get("max", 1))
	if provided.has(key) or state.instant_mode:
		var selected: Variant = provided.get(key)
		if not provided.has(key):
			selected = state.get_default_auto_choice({"cards":options, "min_select":minimum, "max_select":maximum, "action_type":"option"})
		if not (selected is Array) or not _accept_options(spec, selected, accepted):
			return false
		return _prepare_play(card, target, provided, accepted)
	var displayed: Array = options.duplicate()
	if minimum == 0:
		displayed.append({"id":"__skip__", "name_cn":"跳过此项并打出"})
	_preflight_choice = true
	cards._request_choice("option", spec.title, displayed, maxi(1, minimum), maxi(1, maximum), true, false, state, actions,
		func(selected: Array) -> void:
			_preflight_choice = false
			if selected.is_empty(): return
			if selected.size() == 1 and selected[0] is Dictionary and selected[0].id == "__skip__":
				selected = []
			if _accept_options(spec, selected, accepted):
				_prepare_play(card, target, provided, accepted))
	return true


func _accept_options(spec: Dictionary, selected: Array, accepted: Dictionary) -> bool:
	if selected.size() < int(spec.min) or selected.size() > int(spec.max):
		return false
	var ids: Array[String] = []
	for item: Variant in selected:
		var id: String = str(item.get("id", "")) if item is Dictionary else str(item)
		if ids.has(id) or not spec.options.any(func(option: Dictionary) -> bool: return str(option.id) == id):
			return false
		ids.append(id)
	accepted[spec.key] = ids
	return true


func _commit_play(card: CardInstance, target_index: int, picks: Dictionary) -> bool:
	if not bool(can_play_card(card, target_index).ok):
		return false
	var p: PlayerCombatant = state.player
	var target: EnemyCombatant = state.get_enemy(target_index)
	var def: CardDef = card.get_def()
	if def.target in [STS.CardTarget.ENEMY, STS.CardTarget.SELF_AND_ENEMY]:
		if target == null: target = state.get_first_alive_enemy()
		if target != null and p.has_power("surrounded"):
			for enemy: EnemyCombatant in state.get_alive_enemies():
				enemy.is_behind_player = enemy != target
	if def.has_tag("style_ultimate"):
		state.style_charge = 0
	var cost: int = DamageCalc.get_live_card_cost(card, state)
	var x: int = p.energy
	var spent: int = (0 if card.free_to_play_once else x) if cost == STS.COST_X else cost
	if cost == STS.COST_X and state.has_relic("chemical_x"): x += 2
	p.energy -= spent
	p.energy_spent_this_combat += spent
	card.free_to_play_once = false
	state.hand.erase(card)
	state.limbo.append(card)
	var ctx: Dictionary = {"source":p, "target":target, "card":card, "x_value":x, "picks":picks, "spent":spent}
	var repeats: int = _repeats(def, spent)
	if p.has_power("rebound"):
		ctx["rebound"] = true
		_consume(p, "rebound")
	if def.type == STS.CardType.ATTACK: _consume(p, "free_attack")
	state.emit_bus("energy_changed", [p.energy, p.max_energy])
	for i: int in range(repeats + 1):
		actions.add_to_bottom(_resolve_card.bind(card, ctx), "card")
		actions.add_to_bottom(_after_card.bind(card), "card_hooks")
	actions.add_to_bottom(_move_played_card.bind(card, ctx), "card_pile")
	_drain()
	return true


## Autoplay inserts its complete lifecycle ahead of the action that triggered it.
func _auto_play(card: CardInstance, target: EnemyCombatant, exhaust: bool, plays: int) -> void:
	if _finished: return
	var def: CardDef = card.get_def()
	if def == null: return
	var ctx: Dictionary = {"source":state.player, "card":card, "target":target,
		"x_value":state.player.energy + (2 if state.has_relic("chemical_x") else 0)}
	state.limbo.append(card)
	if exhaust: card.exhaust_this_turn = true
	card.free_to_play_once = false
	actions.add_to_top(_move_played_card.bind(card, ctx), "auto_pile")
	if DamageCalc.get_live_card_cost(card, state) == STS.COST_UNPLAYABLE: return
	if def.has_tag("style_ultimate"):
		if state.style_charge < Elements.Cards.MAX_CHARGE:
			return
		state.style_charge = 0
	var rule := _rule(card)
	if rule != null:
		if not rule.blocked_reason(card, target).is_empty(): return
		var picks: Dictionary = {}
		var spec := rule.choice(card, target, picks)
		while not spec.is_empty():
			if picks.has(spec.key) or not _accept_options(spec, spec.options.slice(0, int(spec.min)), picks):
				return
			spec = rule.choice(card, target, picks)
		ctx["picks"] = picks
	var copies: int = plays + _repeats(def, 0)
	for i: int in range(copies):
		actions.add_to_top(_after_card.bind(card), "auto_hooks")
		actions.add_to_top(_resolve_card.bind(card, ctx), "auto_card")


func _repeats(def: CardDef, spent: int) -> int:
	var p: PlayerCombatant = state.player
	var count: int = 0
	var type_power: String = {STS.CardType.ATTACK:"double_tap", STS.CardType.SKILL:"burst", STS.CardType.POWER:"amplify"}.get(def.type, "")
	for pid: String in ["duplication", type_power]:
		if p.has_power(pid):
			count += 1
			_consume(p, pid)
	if p.echo_form_used_this_turn < p.get_power("echo_form"):
		p.echo_form_used_this_turn += 1
		count += 1
	if def.type == STS.CardType.ATTACK and spent >= 2 and state.has_relic("necronomicon") and not p.necronomicon_used_this_turn:
		p.necronomicon_used_this_turn = true
		count += 1
	return count


func _consume(entity: CombatEntity, id: String) -> void:
	if entity.has_power(id):
		entity.set_power_raw(id, entity.get_power(id) - 1)
		if not entity.has_power(id): state.emit_bus("power_removed", [entity.entity_id, id])


func _resolve_card(card: CardInstance, ctx: Dictionary) -> void:
	if _finished: return
	var def: CardDef = card.get_def()
	var target: EnemyCombatant = ctx.target
	if target != null and not target.is_alive():
		if card.def_id in ["r03_04", "r03_17", "r03_30"]:
			return
		target = state.get_first_alive_enemy()
		ctx.target = target
	state.emit_bus("card_played", [card, target.index if target != null else -1])
	if def.type == STS.CardType.CURSE and state.has_relic("blue_candle"):
		DamageCalc.apply_damage_to_entity(state.player, state.player, 1, state, false, true, true)
	state.runner_target = target
	state.runner_paid_cost = int(ctx.get("spent", 0))
	for active: Rules in runner_rules.values():
		active.before_card(card)
	var rule := _rule(card)
	if rule == null or def.type == STS.CardType.ATTACK:
		Elements.before_card(card, target, state, piles)
	RoomEncounters.defend_window(card, state)
	if rule == null:
		_execute(def.get_effects(card.upgrade_level), ctx)
	else:
		if card.def_id.begins_with("r01_"):
			state.runner_states.r01["foreign_workbench"] = true
		rule.resolve_card(card, target, ctx.get("picks", {}))


func _after_card(card: CardInstance) -> void:
	if _finished: return
	var p: PlayerCombatant = state.player
	var def: CardDef = card.get_def()
	for rule: Rules in runner_rules.values():
		rule.after_card(card)
	card.times_played_this_combat += 1
	p.cards_played_this_turn += 1
	p.cards_played_this_combat += 1
	p.last_card_type_played = def.type
	p.last_card_played_id = def.id
	match def.type:
		STS.CardType.ATTACK:
			p.attacks_played_this_turn += 1
			p.attacks_played_this_combat += 1
			powers.remove_power(p, "vigor", state)
			powers.gain_block(p, p.get_power("rage"), state, true)
		STS.CardType.SKILL:
			p.skills_played_this_turn += 1
			p.skills_played_this_combat += 1
		STS.CardType.POWER:
			p.powers_played_this_turn += 1
			p.powers_played_this_combat += 1
			if def.id != "heatsinks": piles.draw_cards(p.get_power("heatsinks"), state, powers, actions)
			if def.id != "storm":
				for i: int in range(p.get_power("storm")):
					orbs.channel_orb(STS.OrbType.LIGHTNING, state, powers)
	Elements.after_play(card, state, powers)
	powers.gain_block(p, p.get_power("after_image"), state, true)
	var all_damage: int = p.get_power("thousand_cuts")
	if p.has_power("panache"):
		p.panache_counter -= 1
		if p.panache_counter <= 0:
			p.panache_counter = 5
			all_damage += p.get_power("panache")
	if def.type != STS.CardType.ATTACK and p.has_power("hex"):
		piles.create_card_in_pile("dazed", STS.CardPile.DRAW, state)
	for hc: CardInstance in state.hand.duplicate():
		if hc.def_id == "pain":
			DamageCalc.apply_damage_to_entity(p, p, 1, state, false, true, true)
	for e: EnemyCombatant in state.get_alive_enemies():
		if e.has_power("choke"): DamageCalc.apply_damage_to_entity(p, e, e.get_power("choke"), state, false, true, true)
		if all_damage > 0: DamageCalc.apply_damage_to_entity(p, e, all_damage, state, false)
		if e.has_power("beat_of_death"): DamageCalc.apply_damage_to_entity(e, p, e.get_power("beat_of_death"), state, false)
		if e.powers.has("slow"): e.powers["slow"] = e.get_power("slow") + 1
		if def.type == STS.CardType.ATTACK and e.has_power("sharp_hide"):
			DamageCalc.apply_damage_to_entity(e, p, e.get_power("sharp_hide"), state, false)
		if def.type == STS.CardType.SKILL and e.has_power("enrage"):
			powers.apply_power(e, "strength", e.get_power("enrage"), state, e)
		if def.type == STS.CardType.POWER and e.has_power("curiosity"):
			powers.apply_power(e, "strength", e.get_power("curiosity"), state, e)
		if e.powers.has("time_warp"):
			e.powers["time_warp"] = (e.get_power("time_warp") + 1) % 12
			if e.get_power("time_warp") == 0:
				powers.apply_power(e, "strength", 2, state, e)
				p.end_turn_forced = true
	relics.on_card_played_after(card, state, powers, piles, actions)


func _move_played_card(card: CardInstance, ctx: Dictionary) -> void:
	state.limbo.erase(card)
	var def: CardDef = card.get_def()
	var exhaust: bool = card.is_exhaust() or (def.type == STS.CardType.SKILL and state.player.has_power("corruption"))
	exhaust = exhaust or def.type == STS.CardType.CURSE or def.type == STS.CardType.STATUS
	if def.type != STS.CardType.POWER:
		if exhaust:
			piles.exhaust_card(card, state, powers, STS.CardPile.MASTER, true, actions)
		elif bool(ctx.get("return_to_draw", false)) or bool(ctx.get("rebound", false)):
			piles.insert_into_draw(card, state, "top" if bool(ctx.get("rebound", false)) else "random")
		else:
			state.discard_pile.append(card)
	card.reset_turn_modifiers()
	piles.emit_piles_changed(state)
	if not _reconcile() and state.is_player_turn and state.player.end_turn_forced:
		_queue_end_turn()


func use_potion(slot_index: int, target_index: int = -1) -> bool:
	if not _input_available(): return false
	if not potions.use(slot_index, target_index, state, cards, actions, powers, orbs, stances, piles, relics):
		return false
	_drain()
	return true


func _execute(effects: Array, ctx: Dictionary) -> void:
	cards.execute_effects(effects, ctx, state, actions, powers, orbs, stances, piles, relics)


func _start_turn() -> void:
	if _reconcile(): return
	state.turn_num += 1
	state.is_player_turn = true
	var p: PlayerCombatant = state.player
	p.begin_turn_reset()
	p.energy = p.max_energy + (p.energy if state.turn_num > 1 and state.has_relic("ice_cream") else 0)
	var start: Dictionary = powers.on_player_turn_start(state)
	if _reconcile(): return
	for rule: Rules in runner_rules.values():
		rule.start_turn()
	Elements.style_start(state, powers)
	var bonus: Dictionary = relics.on_player_turn_start(state, powers, orbs)
	p.energy = maxi(0, p.energy + int(start.extra_energy) + int(bonus.energy))
	stances.on_player_turn_start(state, piles, powers)
	if p.has_power("simmering_fury"):
		powers.remove_power(p, "simmering_fury", state)
		stances.change_stance(STS.StanceType.WRATH, state, piles, powers, actions)
	if p.has_power("collect"):
		_consume(p, "collect")
		piles.create_card_in_pile("miracle", STS.CardPile.HAND, state, true)
	for entry: Dictionary in p.pending_nightmare_entries:
		for i: int in range(int(entry.count)):
			piles.create_card_in_pile(str(entry.def_id), STS.CardPile.HAND, state, bool(entry.upgraded), "random", {"element_override":str(entry.get("element_override", "")), "sample_snapshot":entry.get("sample_snapshot", {})})
	p.pending_nightmare_entries.clear()
	for entry: Dictionary in start.add_cards_hand:
		var id: String = str(entry.get("id", ""))
		if id.is_empty(): id = piles.pick_random_card_id(state, str(entry.pool))
		piles.create_card_in_pile(id, STS.CardPile.HAND, state, bool(entry.get("upgraded", false)))
	orbs.trigger_turn_start_passives(state, powers)
	stances.gain_mantra(int(start.mantra), state, piles, powers, actions)
	if int(start.scry) > 0: actions.add_to_bottom(piles.scry_cards.bind(int(start.scry), state, powers, actions))
	var draw: int = p.base_draw + relics.get_turn_draw_bonus(state) + int(start.extra_draw) + int(bonus.draw)
	if state.turn_num == 1:
		draw += relics.get_first_turn_draw_bonus(state)
		var innate_count: int = 0
		for card: CardInstance in state.draw_pile:
			if card.is_innate(): innate_count += 1
		var guaranteed: String = {STS.CharacterClass.DEFECT:"r02_03", STS.CharacterClass.SILENT:"r03_04"}.get(p.character_class, "")
		if state.run.uses_runner_cards() and not state.draw_pile.is_empty() and state.draw_pile[0].def_id == guaranteed and not state.draw_pile[0].is_innate():
			innate_count += 1
		draw = maxi(draw, innate_count)
	actions.add_to_bottom(piles.draw_cards.bind(draw, state, powers, actions, true))
	if int(start.tools_discard) > 0:
		actions.add_to_bottom(_execute.bind([{"op":"discard_choose", "amount":start.tools_discard}], {"source":p}))
	if int(start.play_top_draw) > 0:
		actions.add_to_bottom(_execute.bind([{"op":"play_top_draw", "amount":start.play_top_draw}], {"source":p}))
	actions.add_to_bottom(relics.on_player_turn_start_post_draw.bind(state))
	if state.turn_num == 1:
		actions.add_to_bottom(relics.on_combat_start_post_draw.bind(state, powers, piles, actions))
	state.emit_bus("energy_changed", [p.energy, p.max_energy])
	state.emit_bus("player_turn_started", [state.turn_num])


func end_turn() -> bool:
	if not _input_available(): return false
	_queue_end_turn()
	_drain()
	return true


func _queue_end_turn() -> void:
	state.is_player_turn = false
	state.emit_bus("player_turn_ended", [state.turn_num])
	var retain: int = state.player.get_power("well_laid_plans")
	if retain > 0 and not state.has_relic("runic_pyramid"):
		var pool: Array = state.hand.filter(func(c: CardInstance) -> bool: return not c.is_retain())
		if not pool.is_empty():
			actions.add_to_bottom(cards._request_choice.bind("retain", "选择要保留的牌", pool, 0, mini(retain, pool.size()), true, false, state, actions,
				func(selected: Array) -> void:
					for c: CardInstance in selected: c.retain_this_turn = true))
	actions.add_to_bottom(_close_turn)


func _close_turn() -> void:
	for rule: Rules in runner_rules.values():
		rule.end_turn()
	var ending: Dictionary = powers.on_player_turn_end(state)
	for i: int in range(int(ending.add_insights_draw)): piles.create_card_in_pile("insight", STS.CardPile.DRAW, state)
	orbs.trigger_turn_end_passives(state, powers)
	relics.on_player_turn_end(state, powers, piles, actions)
	piles.process_end_of_turn_hand(state, powers, actions)
	if _reconcile(): return
	if not state.player.skip_enemy_turn_flag:
		state.emit_bus("enemy_turn_started", [state.turn_num])
		for ally: EnemyCombatant in state.get_alive_enemies(): powers.clear_enemy_turn_block(ally, state)
		for e: EnemyCombatant in state.enemies.duplicate():
			if e.is_alive() or e.half_dead: actions.add_to_bottom(_enemy_turn.bind(e), "enemy", 0.12)
	state.player.skip_enemy_turn_flag = false
	actions.add_to_bottom(_close_round)


func _enemy_turn(e: EnemyCombatant) -> void:
	if _reconcile(): return
	if e.half_dead:
		e.revive_turns -= 1
		if e.revive_turns <= 0:
			e.half_dead = false
			e.hp = e.max_hp if e.enemy_id == "awakened_one" else maxi(1, floori(e.max_hp / 2.0))
			e.phase = 2
			e.record_move("rebirth" if e.enemy_id == "awakened_one" else "reincarnate")
			e.turn_count += 1
		return
	if not e.is_alive(): return
	powers.on_enemy_turn_start(e, state, false)
	if _reconcile() or not e.is_alive(): return
	Elements.tick_burn(e, state)
	if _reconcile() or not e.is_alive(): return
	var intent: IntentData = Elements.effective_intent(e)
	var interrupted: String = Elements.interruption(e)
	Elements.consume_intent(e, interrupted, state)
	if intent.move_id == RoomEncounters.HEAVY and interrupted == "防反":
		e.custom_state.exposed_turn = state.turn_num + 1
	if interrupted.is_empty():
		_perform_enemy_intent(e, intent)
	else:
		state.emit_bus("floating_text_requested", [e.world_pos, interrupted, ThemeFactory.TEXT_GOLD, "block"])
	e.record_move(intent.move_id)
	e.turn_count += 1
	if intent.move_id == "anger": e.phase = 2
	if intent.move_id == "stunned": e.is_stunned = false
	if intent.move_id == "sleep" and e.turn_count >= 3:
		e.is_asleep = false
		powers.remove_power(e, "metallicize", state)
	powers.on_enemy_turn_end(e, state)
	if e.enemy_id == "nemesis" and e.turn_count % 2 == 1:
		powers.apply_power(e, "intangible", 1, state, e)
	_reconcile()
	state.emit_bus("combat_state_changed")


func _perform_enemy_intent(e: EnemyCombatant, intent: IntentData) -> void:
	if intent.move_id in ["room_cover", "room_link"]:
		RoomEncounters.shield_allies(e, intent, state, powers)
		return
	var effects: Array = []
	if intent.is_attack():
		effects.append({"op":"damage", "amount":intent.base_damage, "hits":intent.hits, "target":"player"})
	var block_in_effects: bool = false
	for raw: Dictionary in intent.effects:
		var eff: Dictionary = raw.duplicate(true)
		if eff.op == "block" or str(eff.get("handler","")) in ["block_boss_ally", "block_all_other_enemies"]:
			block_in_effects = true
		if eff.op == "block" and str(eff.get("target","")) == "random_enemy":
			var allies: Array = state.get_alive_enemies().filter(func(a: EnemyCombatant) -> bool: return a != e)
			var ally: EnemyCombatant = state.ai_rng.pick(allies) as EnemyCombatant if not allies.is_empty() else e
			powers.gain_block(ally, intent.block, state, true)
			continue
		if eff.op == "spawn_minion":
			var slots: int = 4 if e.enemy_id == "reptomancer" else 2
			var native_allies: int = 0
			for ally: EnemyCombatant in state.get_alive_enemies():
				if ally != e and ally.enemy_id not in ["room_mirror", "room_relay"]:
					native_allies += 1
			eff.count = mini(int(eff.count), slots - native_allies)
			if int(eff.count) <= 0: continue
		if str(eff.get("card_id","")) == "burn" and bool(e.custom_state.get("upgrade_burns",false)): eff.upgraded = true
		effects.append(eff)
	if intent.block > 0 and not block_in_effects:
		effects.append({"op":"block","amount":intent.block,"target":"self"})
	_execute(effects, {"source": e})


func _close_round() -> void:
	if _reconcile(): return
	powers.decay_round_powers(state)
	for e: EnemyCombatant in state.get_alive_enemies():
		var previous_phase: int = e.phase
		EnemyAI.set_intent(e, state)
		if e.enemy_id == "f01_oil_collector" and previous_phase == 1 and e.phase == 2:
			powers.clear_enemy_turn_block(e, state)
			powers.apply_power(e, "vulnerable", 2, state, e)
			state.emit_bus("floating_text_requested", [e.world_pos, "西装沾油 · 破防", ThemeFactory.TEXT_GOLD, "debuff"])
	state.emit_bus("enemy_turn_ended", [state.turn_num])
	Dialogue.apply_round_pressure(state.run)
	_start_turn()


func _reconcile() -> bool:
	if state == null or _finished: return true
	for e: EnemyCombatant in state.enemies:
		if e.hp <= 0 and not e.is_dead and not e.is_escaped and not e.half_dead:
			cards._handle_enemy_killed(e, state, powers, piles, relics, actions)
		if e.is_alive() and e.phase == 1 and e.hp * 2 <= e.max_hp and e.def != null and not e.def.phase_cycle.is_empty():
			e.custom_state["phase_pending"] = true
		if e.is_alive() and e.is_behind_player and state.get_alive_enemies().size() == 1:
			e.is_behind_player = false
			powers.remove_power(state.player, "surrounded", state)
	var p: PlayerCombatant = state.player
	if p.hp <= 0 and not state.try_revive_player():
		p.is_dead = true
		state.combat_over = true
	RoomEncounters.interrupt_broken_mirrors(state)
	if not state.combat_over and not state.pending_room_wave.is_empty() and state.all_enemies_defeated():
		var wave: Array[String] = state.pending_room_wave
		state.pending_room_wave = []
		for id: String in wave:
			var enemy: EnemyCombatant = cards._create_enemy_instance(id, state.enemies.size(), state, powers)
			RoomEncounters.configure_enemy(enemy, state)
			state.enemies.append(enemy)
			EnemyAI.set_intent(enemy, state)
			state.emit_bus("enemy_spawned", [enemy.index, enemy])
		state.emit_bus("floating_text_requested", [state.enemies.back().world_pos, "第二波增援", ThemeFactory.TEXT_GOLD, "buff"])
	if state.all_enemies_defeated() and not state.combat_over:
		state.victory = true
		state.combat_over = true
	if not state.combat_over: return false
	_finish()
	return true


func _finish(resolution: String = "") -> void:
	_finished = true
	state.combat_over = true
	state.run.current_room_data.erase("runner_checkpoint")
	state.is_player_turn = false
	actions.clear()
	if state.victory: relics.on_victory(state, powers)
	state.player.sync_to_run(state.run)
	_record_stats()
	var summary: Dictionary = state.build_stats_summary()
	summary["dialogue_resolution"] = resolution
	state.emit_bus("combat_ended", [state.victory, state.escaped, summary])


func _record_stats() -> void:
	var stats: Dictionary = state.run.stats
	var deltas: Dictionary = {"enemies_killed":state.enemies_killed, "cards_played":state.player.cards_played_this_combat,
		"total_turns":state.turn_num, "total_damage_dealt":state.total_damage_dealt, "total_damage_taken":state.total_damage_taken}
	if state.victory and state.is_elite:
		deltas["elites_killed"] = 1
		if not state.took_hp_damage_this_combat: deltas["perfect_elites"] = 1
		var by_act: Dictionary = stats["elites_killed_by_act"]
		by_act[str(state.act)] = int(by_act.get(str(state.act), 0)) + 1
	if state.victory and state.is_boss:
		deltas["bosses_killed"] = 1
		if not state.took_hp_damage_this_combat: deltas["perfect_bosses"] = 1
	for key: String in deltas: stats[key] = int(stats.get(key, 0)) + int(deltas[key])
	stats["max_single_hit"] = maxi(int(stats.get("max_single_hit", 0)), state.max_single_hit)
	stats["damage_taken_log"].append({"floor":state.run.floor_num, "damage":state.total_damage_taken, "turns":state.turn_num, "encounter":state.encounter_id})
