extends Node

const Rules = preload("res://scripts/map/grid_event_rules.gd")
var problems: Array[String] = []


func check(condition: bool, message: String) -> void:
	if not condition:
		problems.append(message)


func _main() -> Control:
	var game: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	return game


func _visit(game: Control, subtype: String) -> RunState:
	var run: RunState = RunManager.start_new_run(STS.CharacterClass.IRONCLAD, 0, "GRID_EVENT_" + subtype, false)
	var room: MapNodeData = run.get_grid_entrance()
	room.room_type = STS.RoomType.EVENT
	room.event_subtype = subtype
	run.room_completed = true
	RunManager.enter_map_node(room.get_pos(), false)
	game.call("_enter_room", run)
	return run


func _press(page: Control, prefix: String) -> bool:
	for control: Button in page.find_children("*", "Button", true, false):
		if not control.disabled and str(control.get_meta("action_cn", control.text)).begins_with(prefix):
			control.pressed.emit()
			return true
	return false


func _reload(game: Control) -> RunState:
	game.call("show_screen", "main_menu")
	game.get("screen").continue_pressed.emit()
	return RunManager.run


func event_mechanics() -> bool:
	var game: Control = _main()
	var run: RunState = _visit(game, "trade")
	var page: Control = game.get("screen")
	check(game.get("screen_name") == "shop" and page.get("heading").text == "事件·交易", "advertised trade opens shop")
	var gold: int = run.gold
	var relic: String = run.relics[0]
	check(_press(page, "出售持有的遗物"), "trade offers a buyback")
	page.call("_sell", relic)
	check(not run.has_relic(relic) and run.gold > gold, "selling transfers credits and removes the relic")
	var after_sale: int = run.gold
	page.call("_sell", relic)
	check(run.gold == after_sale, "no repeated sale of a missing relic")
	check(_press(page, STS.get_key_name_cn(STS.KeyType.SAPPHIRE)), "trade offers the blue permit")
	check(run.has_sapphire_key and run.current_room_data.shop.relics[0].sold, "permit replaces the specific stock item")
	run = _reload(game)
	check(run.gold == after_sale and run.has_sapphire_key and run.current_room_data.shop.relics[0].sold, "trade is persistent")

	run = _visit(game, "experiment")
	page = game.get("screen")
	check(_press(page, "抽牌抑制"), "accept experiment")
	check(run.flags.grid_experiment.remaining == 2, "experiment starts at two fights")
	var state: CombatState = CombatState.new(run)
	check(state.player.base_draw == STS.BASE_DRAW - 1, "penalty applies to new battles")
	run = _reload(game)
	check(run.flags.grid_experiment.remaining == 2 and game.get("screen_name") == "grid_event", "experiment survives reload")
	check(_press(game.get("screen"), "返回地图") and game.get("screen_name") == "map", "resolved event returns to map")
	var relic_count: int = run.relics.size()
	run.stats.total_turns += 1
	Rules.record_victory(run)
	Rules.record_victory(run)
	check(run.flags.grid_experiment.remaining == 1, "one fight is credited once")
	run.stats.total_turns += 1
	Rules.record_victory(run)
	check(not run.flags.has("grid_experiment") and run.relics.size() > relic_count, "two wins grant the relic")
	check(CombatState.new(run).player.base_draw == STS.BASE_DRAW, "finished experiment no longer reduces draw")

	run = _visit(game, "graft")
	var old_max: int = run.max_hp
	var old_cards: int = run.master_deck.size()
	check(_press(game.get("screen"), "接受嫁接"), "accept graft")
	run = _reload(game)
	var mutation: CardInstance = run.master_deck.back()
	check(run.max_hp == old_max - 6 and run.master_deck.size() == old_cards + 1, "one permanent graft after resuming")
	check(mutation.def_id == "graft_spine" and mutation.get_element() == "blast", "graft is playable elemental card")
	run = _visit(game, "graft")
	check(_press(game.get("screen"), "接受嫁接 · 植入骨甲"), "alternative graft awards a mutation relic")
	game.call("show_screen", "combat", {"encounter_id": "jaw_worm_1"})
	var mutated_fight: CombatController = game.get("controller")
	check(mutated_fight.state.player.get_power("plated_armor") == 5 and mutated_fight.state.hand.size() == STS.BASE_DRAW - 1, "grafted carapace grants protection with opening-hand drawback")

	run = _visit(game, "reforge")
	var chosen: CardInstance = run.master_deck.front()
	var chosen_uid: int = chosen.uid
	check(_press(game.get("screen"), "选择要重铸的牌"), "open reforge picker")
	await get_tree().process_frame
	var modal: CardGridModal = game.get_node("ModalLayer").get_child(0) as CardGridModal
	check(modal.visible, "normal card picker available in reforge")
	modal.call("_toggle", chosen)
	(modal.get("_confirm") as Button).pressed.emit()
	check(_press(game.get("screen"), "改为冰"), "select new element")
	check(chosen.get_element() != "ice", "preview leaves the actual card untouched")
	check(_press(game.get("screen"), "确认重铸"), "commit element after seeing both cards")
	run = _reload(game)
	check(run.get_card_by_uid(chosen_uid).get_element() == "ice" and run.get_card_by_uid(chosen_uid).duplicate_for_combat().get_element() == "ice", "reforge persists to JSON and combat clone")
	check(not _press(game.get("screen"), "改为火"), "completed reforge cannot be repeated")
	run = _visit(game, "reforge")
	chosen = run.master_deck.front()
	var old_type: int = chosen.get_def().type
	_press(game.get("screen"), "选择要重铸的牌")
	await get_tree().process_frame
	modal.call("_toggle", chosen)
	(modal.get("_confirm") as Button).pressed.emit()
	var offered: String = run.current_room_data.forge_offers[str(chosen.uid)]
	run = _reload(game)
	check(run.current_room_data.forge_offers[str(chosen.uid)] == offered, "same replacement preview after load")
	check(_press(game.get("screen"), "同类替换") and _press(game.get("screen"), "确认重铸"), "commit type-preserving transform")
	check(run.get_card_by_uid(chosen.uid) == null and run.master_deck.back().def_id == offered and run.master_deck.back().get_def().type == old_type, "shown replacement matches result")

	run = _visit(game, "wager")
	check(_press(game.get("screen"), "支付 15 CR"), "spin the wager wheel")
	var index: int = int(run.current_room_data.wheel_index)
	gold = run.gold
	run = _reload(game)
	check(index == int(run.current_room_data.wheel_index) and run.gold == gold and not _press(game.get("screen"), "支付"), "wager result stored and cannot reroll")
	game.free()
	return true


func challenge_flow() -> bool:
	var game: Control = _main()
	var run: RunState = _visit(game, "challenge")
	check(_press(game.get("screen"), "离开事件") and game.get("screen_name") == "map", "challenge can be declined")
	run = _visit(game, "challenge")
	RunManager.add_potion("fairy_in_a_bottle")
	var slot: int = RunManager.find_potion_slot("fairy_in_a_bottle")
	check(_press(game.get("screen"), "四回合内获胜"), "challenge launches combat")
	run = _reload(game)
	var fight: CombatController = game.get("controller")
	check(game.get("screen_name") == "combat" and run.current_room_data.combat_params.grid_challenge == "speed", "challenge rule restored on combat retry")
	fight.state.player.hp = 0
	fight.call("_reconcile")
	check(game.get("screen_name") == "grid_event" and run.hp == 1 and RunManager.is_run_active, "losing a challenge preserves the run")
	check(slot >= 0 and run.potions[slot] == "fairy_in_a_bottle", "nonfatal challenge does not consume resurrection potion")
	run = _reload(game)
	check(game.get("screen_name") == "grid_event" and run.hp == 1 and _press(game.get("screen"), "返回地图"), "can continue after challenge defeat")
	for kept_rule: bool in [true, false]:
		run = _visit(game, "challenge")
		_press(game.get("screen"), "获胜且不打技能牌")
		fight = game.get("controller")
		fight.state.player.skills_played_this_combat = 0 if kept_rule else 1
		for enemy: EnemyCombatant in fight.state.enemies:
			enemy.hp = 0
		fight.call("_reconcile")
		check(game.get("screen_name") == "reward", "challenge win earns ordinary combat rewards")
		var saw_card: bool = false
		var saw_relic: bool = false
		for item: Dictionary in run.current_room_data.rewards.items:
			saw_card = saw_card or item.kind == "card"
			saw_relic = saw_relic or item.kind == "relic"
		check(saw_card and saw_relic == kept_rule, "only meeting the condition earns the bonus relic")
	game.free()
	return true
