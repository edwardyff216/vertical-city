extends Node
## Integration fixtures exercise the same commands as the hand, potion bar and map.
## Each card starts a fresh encounter so its effects cannot influence the next case.

var problems: Array[String] = []
var card_plays: int = 0


func check(ok: bool, detail: String) -> void:
	if not ok:
		problems.append(detail)


func _count_play(_card: CardInstance, _target_index: int) -> void:
	card_plays += 1


func _new_state(char_class: int = 0, ascension: int = 0) -> RunState:
	var run := RunState.new()
	run.character_class = char_class
	run.ascension = ascension
	run.rng = RunRngSuite.new("MATRIX")
	run.seed_str = run.rng.seed_str
	run.max_hp = 500
	run.hp = 500
	for id: String in STS.get_starting_deck_ids(char_class, ascension):
		run.master_deck.append(DataRegistry.create_card_instance(id))
	RunManager.run = run
	return run


func _battle(run: RunState, encounter: String) -> CombatController:
	var controller := CombatController.new()
	add_child(controller)
	check(controller.start_combat(run, encounter, true), "start " + encounter)
	return controller


func all_cards() -> bool:
	EventBus.card_played.connect(_count_play)
	check(DataRegistry.cards.size() >= 482, "Expected the 90 chassis cards alongside the existing catalog")
	for def: CardDef in DataRegistry.cards.values():
		for upgrade: int in [0, 1]:
			var run := _new_state(clampi(def.color, 0, 3))
			run.relics = ["blue_candle", "medical_kit"]
			var ctrl := _battle(run, "jaw_worm_1")
			var state: CombatState = ctrl.state
			var card: CardInstance = DataRegistry.create_card_instance(def.id, upgrade)
			state.hand.clear()
			state.hand.append(card)
			if def.id == "grand_finale":
				state.draw_pile.clear()
			if def.id not in ["clash", "signature_move"]:
				state.hand.append(DataRegistry.create_card_instance("strike_r"))
				state.hand.append(DataRegistry.create_card_instance("defend_r"))
			state.player.energy = 5
			var previous: int = card_plays
			if def.has_tag("style_ultimate"):
				check(not bool(ctrl.can_play_card(card, 0).ok), "uncharged ultimate")
				state.style_charge = 4
			var legal: bool = bool(ctrl.can_play_card(card, 0).ok)
			if def.has_tag("wish_choice"):
				check(not legal, "Wish options cannot be played from hand")
				_wish_option(ctrl, card)
			elif def.id in ["deus_ex_machina", "reflex", "tactician"]:
				check(not legal and not ctrl.play_card(card, 0), def.id + " should reject manual play")
				_check_automatic_card(card, state)
			else:
				check(legal and ctrl.play_card(card, 0), "play %s+%d" % [def.id, upgrade])
				check(card_plays > previous, "missing card_played for " + def.id)
			ctrl.free()
	EventBus.card_played.disconnect(_count_play)
	print("    exercised %d card definitions at base and upgraded level" % DataRegistry.cards.size())
	return true


func _wish_option(ctrl: CombatController, option: CardInstance) -> void:
	var state := ctrl.state
	state.auto_choice_policy = func(request: Dictionary) -> Array:
		for candidate: Variant in request.cards:
			if candidate is CardInstance and candidate.def_id == option.def_id:
				return [candidate]
		return []
	var wish := DataRegistry.create_card_instance("wish", option.upgrade_level)
	state.hand.append(wish)
	var gold: int = state.run.gold
	check(ctrl.play_card(wish), "play Wish")
	var amount: int = option.get_def().get_magic(option.upgrade_level)
	match option.def_id:
		"become_almighty": check(state.player.get_power("strength") == amount, "Wish strength")
		"live_forever": check(state.player.get_power("plated_armor") == amount, "Wish armor")
		"fame_and_fortune": check(state.run.gold == gold + amount, "Wish gold")


func _check_automatic_card(card: CardInstance, state: CombatState) -> void:
	var piles := PileManager.new()
	var powers := PowerManager.new()
	if card.def_id == "deus_ex_machina":
		state.hand.erase(card)
		state.draw_pile.push_front(card)
		piles.draw_cards(1, state, powers)
		var miracles: int = 0
		for result: CardInstance in state.hand:
			if result.def_id == "miracle":
				miracles += 1
		check(miracles == card.get_def().get_magic(card.upgrade_level) and state.exhaust_pile.has(card), "deus_ex_machina on draw")
	else:
		var hand_size: int = state.hand.size()
		var energy: int = state.player.energy
		piles.discard_card(card, state, powers, true)
		if card.def_id == "reflex":
			check(state.hand.size() == hand_size - 1 + card.get_def().get_magic(card.upgrade_level), "reflex draw")
		else:
			check(state.player.energy == energy + card.get_def().get_magic(card.upgrade_level), "tactician energy")


func potions_and_turns() -> bool:
	for potion: PotionDef in DataRegistry.potions.values():
		var run := _new_state()
		var ctrl := _battle(run, "jaw_worm_1")
		run.potions[0] = potion.id
		var hp: int = ctrl.state.enemies[0].hp
		var expected: bool = potion.can_use_in_combat and potion.id != "fairy_in_a_bottle"
		check(ctrl.use_potion(0, 0) == expected, "potion " + potion.id)
		if potion.id == "fire_potion":
			check(ctrl.state.enemies[0].hp == hp - potion.base_potency, "fire potion potency")
		ctrl.free()
	var loop := _battle(_new_state(), "cultist_1")
	var turn: int = loop.state.turn_num
	check(loop.end_turn(), "end_turn refused")
	check(loop.state.turn_num == turn + 1 and loop.state.player.energy == 3, "turn renewal")
	check(loop.state.enemies[0].move_history.has("incantation"), "cultist opener")
	loop.free()
	return true


func boss_phases() -> bool:
	var ctrl := _battle(_new_state(), "slime_boss")
	var boss: EnemyCombatant = ctrl.state.enemies[0]
	boss.hp = 32
	var card: CardInstance = DataRegistry.create_card_instance("strike_r")
	ctrl.state.hand.append(card)
	check(ctrl.play_card(card, 0), "damage slime")
	var divided_hp: int = boss.hp
	check(ctrl.end_turn(), "resolve slime split")
	var children := ctrl.state.get_alive_enemies()
	check(children.size() == 2, "slime children count")
	var ids: Array[String] = []
	for child in children:
		ids.append(child.enemy_id)
		check(child.hp == divided_hp, "split HP %d vs %d" % [child.hp, divided_hp])
	check(ids.has("acid_slime_l") and ids.has("spike_slime_l"), "split species")
	ctrl.free()
	ctrl = _battle(_new_state(), "awakened_one")
	for enemy in ctrl.state.enemies:
		if enemy.enemy_id == "awakened_one":
			enemy.hp = 1
			card = DataRegistry.create_card_instance("strike_r")
			ctrl.state.hand.append(card)
			ctrl.play_card(card, enemy.index)
			check(not ctrl.state.combat_over, "awakened one ended in first form")
			ctrl.end_turn()
			check(enemy.phase == 2 and enemy.hp > 0, "awakened one rebirth")
			break
	ctrl.free()
	ctrl = _battle(_new_state(0, 20), "corrupt_heart")
	for i in 7:
		ctrl.state.player.block = 999
		check(ctrl.end_turn(), "heart turn %d" % i)
	var heart: EnemyCombatant = ctrl.state.enemies[0]
	check(heart.move_history.count("buff") == 2 and heart.has_power("strength"), "heart escalating buffs")
	check(heart.move_history.has("echo") and heart.move_history.has("blood_shots"), "heart alternating attacks")
	ctrl.free()
	return true


## Start from the menu and use the live router for every room, reward and act.
## An accelerated deck and extra HP keep victory deterministic without bypassing enemy actions.
func full_run(character: int) -> bool:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Control = scene.instantiate()
	add_child(main)
	main.call("show_screen", "char_select")
	if character == STS.CharacterClass.WATCHER:
		# Legacy chassis can still finish a run restored from disk.
		RunManager.start_new_run(character, 20, "FLOW3")
		main.call("show_screen", "main_menu")
		main.get("screen").continue_pressed.emit()
	else:
		main.get("screen").embark_pressed.emit(character, 0, "FLOW%d" % character)
	var run: RunState = RunManager.run
	check(main.get("screen_name") == "neow", "embark -> neow")
	run.max_hp = 500
	run.hp = run.max_hp
	# Reach all three Darklings within one enemy turn even on a starter draw.
	for id: String in ["sozu", "fusion_hammer", "philosophers_stone"]:
		RunManager.add_relic(id, false)
	for i in 12:
		RunManager.add_card_to_deck("searing_blow", 36, false)
	var cleared: Dictionary = {}
	var cleared_storeys: Array[int] = []
	var restored_storeys: Array[int] = []
	var fight_finale: bool = character != STS.CharacterClass.IRONCLAD
	for step in 730:
		await get_tree().process_frame
		var route: String = main.get("screen_name")
		var page: Control = main.get("screen")
		if page == null:
			problems.append("missing screen " + route)
			break
		cleared[route] = true
		var picker: CardGridModal = main.get_node("ModalLayer").get_child(0) as CardGridModal
		if picker != null and picker.visible:
			var request: Dictionary = picker.get("_request")
			var count: int = int(request.get("min_select", 1))
			var choices: Array = request.get("cards", [])
			for candidate: Variant in choices.slice(0, count):
				picker.call("_toggle", candidate)
			(picker.get("_confirm") as Button).pressed.emit()
			continue
		match route:
			"neow":
				if not run.flags.has("card_style"):
					page.call("_choose_style", ["combo", "counter", "charge", "support"][character])
					continue
				# The fourth Neow blessing exchanges the starter relic.
				var blessings: Array = run.current_room_data["blessings"]
				page.call("_pick", blessings.back())
			"map":
				# Exercise ordinary and true endings, with a real mid-floor suspend at both tier boundaries.
				if run.tower_floor in [5, 8] and run.visited_nodes.size() == 1 and not restored_storeys.has(run.tower_floor):
					var saved_floor: int = run.tower_floor
					var saved_pos: Vector2i = run.current_node_pos
					var next_options := run.get_available_next_nodes().map(func(n: MapNodeData): return n.get_pos())
					main.call("show_screen", "main_menu")
					main.get("screen").continue_pressed.emit()
					run = RunManager.run
					check(main.get("screen_name") == "map" and run.tower_floor == saved_floor and run.current_node_pos == saved_pos, "restore the precise F%02d room" % saved_floor)
					check(next_options == run.get_available_next_nodes().map(func(n: MapNodeData): return n.get_pos()), "restore the same doors")
					restored_storeys.append(saved_floor)
				var node := _next_room(run, fight_finale and not run.has_all_keys())
				if node == null:
					problems.append("No reachable room in act %d floor %d" % [run.act, run.floor_num])
					break
				EventBus.map_node_selected.emit(node.get_pos())
			"region_map":
				if not run.travel.has("destination"):
					var destination := "f01_patrol" if not run.locations.has("f01_patrol") else "f01_inner_gate"
					EventBus.location_travel_requested.emit(destination)
			"location":
				var actor: Button = page.find_child("Speak", true, false)
				if actor != null and actor.is_visible_in_tree():
					actor.pressed.emit()
				if run.open_location_id == "f01_inner_gate":
					check(_press_text(page, "进入内通道"), "advance through the interior gate")
				else:
					var next_line: Button = page.find_child("NextDialogue", true, false)
					if next_line != null:
						next_line.pressed.emit()
					check(_press_text(page, "进入遭遇"), "advance from patrol dialogue")
			"combat":
				var fight: CombatController = main.get("controller")
				var turns: int = 0
				while main.get("controller") == fight and turns < 80:
					var state := fight.state
					var enemy := state.get_first_alive_enemy()
					var played: bool = false
					if enemy != null:
						var attacks: Array = state.hand.duplicate()
						attacks.sort_custom(func(a: CardInstance, b: CardInstance) -> bool:
							return a.get_def().get_damage(a.upgrade_level) > b.get_def().get_damage(b.upgrade_level))
						for card: CardInstance in attacks:
							if card.get_def().type == STS.CardType.ATTACK and fight.play_card(card, enemy.index):
								played = true
								break
					if not played:
						fight.end_turn()
					turns += 1
				check(turns < 80, "stalled encounter %s act %d, turn %d, waiting %s, HP %d: %s" % [fight.state.encounter_id, run.act, fight.state.turn_num, fight.actions.is_waiting_for_choice, fight.state.player.hp, fight.state.enemies.map(func(e: EnemyCombatant): return [e.enemy_id, e.hp, e.half_dead])])
				if turns >= 80:
					break
			"reward":
				if fight_finale:
					_press_text(page, STS.get_key_name_cn(STS.KeyType.EMERALD))
				_press_text(page, "继续前进")
			"boss_foyer":
				_press_text(page, "进入首领厅")
			"boss_relic":
				if run.tower_floor == 7 and not run.flags.get("imprint_released", false):
					var actions: Array[String] = ["执行停机指令", "带钥匙返回塔底", "用钥匙开门", "解除钢印"]
					var story_page: int = int(run.current_room_data.get("midpoint_page", 0))
					check(_press_text(page, actions[story_page]), "advance midpoint story page %d" % story_page)
				else:
					_press_text(page, "跳过")
			"rest":
				if not fight_finale or not _press_text(page, "申请通行许可"):
					_press_text(page, "离开工作台")
			"shop":
				if fight_finale:
					_press_text(page, STS.get_key_name_cn(STS.KeyType.SAPPHIRE))
				_press_text(page, "离开黑市")
			"grid_event":
				_press_text(page, "离开事件")
			"departure":
				cleared_storeys.append(run.tower_floor)
				var expected_tier: int = 1 if run.tower_floor <= 4 else (2 if run.tower_floor <= 7 else 3)
				check(run.act == expected_tier, "F%02d belongs to Act %d" % [run.tower_floor, expected_tier])
				var dialog: Control = main.get_node("ModalLayer").get_child(1)
				if run.can_advance_act():
					check(_press_text(page, "上楼"), "choose next layer")
				else:
					check(_press_text(page, "撤离"), "choose extraction")
					check(_press_text(page, "只带回回收点"), "choose payout")
				dialog.call("_handle_confirm")
			"treasure":
				_press_text(page, "开启物资箱")
				_press_text(page, STS.get_key_name_cn(STS.KeyType.SAPPHIRE))
				_press_text(page, "离开物资箱")
			"event":
				_leave_story_event(page, run)
			"run_over":
				break
			_:
				problems.append("unknown route " + route)
				break
	check(main.get("screen_name") == "run_over", "unfinished flow: %s, class=%d, floor=%d, event=%s/%s" % [main.get("screen_name"), character, run.floor_num, run.current_room_data.get("event_id"), run.current_room_data.get("event_page")])
	check(cleared_storeys == range(1, 13), "twelve distinct boss rewards and departures in order: %s" % str(cleared_storeys))
	check(restored_storeys == [5, 8], "both tier boundaries restored from disk")
	check(run.tower_floor == 12 and run.stats.victory and run.flags.get("extracted", false), "F12 ends with a successful extraction")
	check(bool(run.stats.get("heart_defeated", false)) == fight_finale and run.has_all_keys() == fight_finale, "expected ending for class %d" % character)
	check(int(run.stats["bosses_killed"]) == (13 if character == 3 else 12), "boss count for class %d: %s" % [character, run.stats["bosses_killed"]])
	for route: String in ["neow", "map", "combat", "reward", "boss_foyer", "boss_relic", "rest", "shop", "grid_event", "departure", "run_over"]:
		check(cleared.has(route), "missed route " + route)
	main.free()
	await get_tree().process_frame
	return true


func _press_text(page: Control, prefix: String) -> bool:
	for button: Button in page.find_children("*", "Button", true, false):
		if not button.disabled and button.is_visible_in_tree() and str(button.get_meta("action_cn", button.text)).begins_with(prefix):
			button.pressed.emit()
			return true
	return false


func _leave_story_event(page: Control, run: RunState) -> void:
	var story: EventDef = page.get("event_def")
	if story != null:
		var chapter: Dictionary = story.pages.get(run.current_room_data.get("event_page", story.start_page), {})
		for option: Dictionary in chapter.get("options", []):
			if option.get("next_page", "leave") == "leave" and _press_text(page, option.label_cn):
				return
	for option: Button in page.find_children("*", "Button", true, false):
		if option.has_meta("action_cn") and option.is_visible_in_tree() and not option.disabled:
			option.pressed.emit()
			return


func _next_room(run: RunState, seek_permits: bool) -> MapNodeData:
	var next := run.get_available_next_nodes()
	if next.is_empty():
		return null
	# Visit every room until all requested permits are acquired, then take the shortest route.
	for node: MapNodeData in next:
		if (node.row == run.current_node_pos.y) == seek_permits:
			return node
	return next.front()


func chassis_cards() -> bool:
	var compendium_script := preload("res://scripts/ui/screens/compendium_screen.gd")
	var compendium: Control = compendium_script.new()
	add_child(compendium)
	var catalog: ItemList = compendium.get("catalog")
	var selector: OptionButton = compendium.get("card_set")
	var card_art: TextureRect = compendium.get("card_art")
	check(catalog.item_count == 90, "first compendium shows the 90 chassis cards")
	var elements: Script = load("res://scripts/data/element_cards.gd")
	var seen_prints: Dictionary = {}
	for index: int in 3:
		var character: int = [STS.CharacterClass.IRONCLAD, STS.CharacterClass.DEFECT, STS.CharacterClass.SILENT][index]
		var color: int = STS.get_character_card_color(character)
		selector.select(index + 1)
		selector.item_selected.emit(index + 1)
		check(catalog.item_count == 30, "each compendium filter shows exactly 30 cards")
		var seen_elements: Dictionary = {}
		var seen_styles: Dictionary = {}
		var counts: Dictionary = {}
		for item: int in catalog.item_count:
			var card: CardDef = DataRegistry.get_card(str(catalog.get_item_metadata(item)))
			check(card.prototype_pool and card.color == color, "correct owner in compendium")
			counts[card.rarity] = int(counts.get(card.rarity, 0)) + 1
			if not card.element.is_empty():
				check(elements.ELEMENTS.has(card.element), "recognized element: " + card.id)
				seen_elements[card.element] = true
			for style: String in card.styles:
				check(elements.STYLES.has(style), "recognized style: " + card.id)
				seen_styles[style] = true
			check(card.type != STS.CardType.ATTACK or not UIHelpers.card_attack_label(card).is_empty(), "attack label: " + card.id)
			var card_print: AtlasTexture = CardArtDrawer.get_card_print(card.id) as AtlasTexture
			check(card_print != null, "chassis card has its new illustration: " + card.id)
			if card_print != null:
				var region_key: Array = [card_print.atlas, card_print.region]
				check(not seen_prints.has(region_key), "chassis card has a unique print: " + card.id)
				seen_prints[region_key] = true
				compendium.call("_inspect", item)
				check(card_art.visible and card_art.texture == card_print, "compendium shows the selected print: " + card.id)
			check(CardArtDrawer.get_art_id(card, "ice") == card.id, "reforged chassis cards keep their character illustration: " + card.id)
		check(seen_elements.size() == 6 and seen_styles.size() == 4, "each chassis covers six elements and four styles")
		check(counts == {STS.CardRarity.BASIC: 3, STS.CardRarity.COMMON: 12, STS.CardRarity.UNCOMMON: 9, STS.CardRarity.RARE: 6}, "rarity distribution")
		var run: RunState = RunManager.start_new_run(character, 0, "CHASSIS90", false)
		check(run.uses_chassis_cards() and run.master_deck.size() == 10, "new run uses the starter lineup")
		for card: CardInstance in run.master_deck:
			check(card.get_def().color == color and card.get_def().prototype_pool and card.get_def().rarity == STS.CardRarity.BASIC, "starter uses this chassis")
		check(RunState.from_dict(run.to_dict()).uses_chassis_cards(), "chassis pool selection survives save and reload")
		var old_run: Dictionary = run.to_dict()
		old_run.flags.erase("chassis_cards")
		check(not RunState.from_dict(old_run).uses_chassis_cards(), "legacy saves default to the original pool")
		for is_boss: bool in [false, true]:
			var rewards: Array[CardInstance] = RewardGenerator.generate_card_reward(run, false, is_boss)
			check(rewards.size() == 3, "three card rewards")
			for card: CardInstance in rewards:
				var def: CardDef = card.get_def()
				check((def.prototype_pool and def.color == color) or def.has_tag("shared_element"), "reward pool follows the saved edition")
		var shelf: Dictionary = ShopGenerator.generate_shop_inventory(run)
		check(shelf.class_cards.size() == 5 and shelf.colorless_cards.size() == 2, "shop fills both card shelves")
		for entry: Dictionary in shelf.class_cards + shelf.colorless_cards:
			var def: CardDef = DataRegistry.get_card(str(entry.card_id))
			check(def.prototype_pool or def.has_tag("shared_element"), "shop stock uses chassis and shared cards")
	compendium.call("_refresh", "格挡防反")
	check(catalog.item_count > 0 and catalog.item_count < 30, "compendium can search by style")
	var runner_art := preload("res://scripts/visuals/runner_card_illustrations.gd")
	var pending_ids: Array = runner_art.PRINTS.keys() + runner_art.REUSED_PRINTS.keys()
	for ids: Array in runner_art.STORYBOARDS.values():
		pending_ids.append_array(ids)
	var runner_filters: Array[int] = [compendium_script.RUNNER_CARDS, compendium_script.PART_CARDS, compendium_script.SAMPLE_CARDS]
	var runner_prints: Dictionary = {}
	for filter_index: int in runner_filters:
		selector.select(filter_index)
		selector.item_selected.emit(filter_index)
		for item: int in catalog.item_count:
			var id: String = catalog.get_item_metadata(item)
			var texture: Texture2D = CardArtDrawer.get_card_print(id)
			check(texture != null, "runner card has a dedicated illustration: " + id)
			if texture != null:
				check(not runner_prints.has(texture), "runner cards show distinct illustrations: " + id)
				runner_prints[texture] = true
			pending_ids.erase(id)
			compendium.call("_inspect", item)
			check(card_art.visible and card_art.texture == texture, "runner print display: " + id)
	selector.select(compendium_script.ALL_CARDS)
	for card: CardDef in DataRegistry.cards.values():
		if not card.has_tag("shared_element"):
			continue
		compendium.call("_refresh", card.id)
		var texture: Texture2D = CardArtDrawer.get_card_print(CardArtDrawer.get_art_id(card, card.element))
		check(texture != null and not runner_prints.has(texture), "shared element has a distinct illustration: " + card.id)
		check(catalog.item_count == 1 and card_art.visible and card_art.texture == texture, "shared element print display: " + card.id)
		runner_prints[texture] = true
		pending_ids.erase(card.id)
	check(runner_prints.size() == 137 and pending_ids.is_empty(), "the 130 runner cards and seven shared elements have registered illustrations")
	for id: String in ["r01_25", "r02_09", "r03_18"]:
		var texture: Texture2D = CardArtDrawer.get_card_print(id)
		check(texture != null and not (texture is AtlasTexture), "approval sample uses its standalone illustration: " + id)
	compendium.free()
	return true


func refresh_hovered_hand() -> bool:
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	var run := RunManager.start_new_run(STS.CharacterClass.IRONCLAD, 0, "HOVER-REFRESH", false)
	run.current_room_type = STS.RoomType.MONSTER
	main.call("show_screen", "combat", {"encounter_id": "f01_squad"})
	var combat: CombatScreen = main.get("screen")
	var hand: HandView = combat._hand
	await get_tree().process_frame
	var old: CardInstance = combat.state.hand[0]
	var view: CardView = hand._views[old]
	var pointer := view.get_global_transform_with_canvas() * (view.size * 0.5)
	_pointer_motion(pointer)
	check(hand._hover == old, "cursor is over the card that leaves the hand")
	var exits: Array[CardInstance] = []
	view.card_unhovered.connect(func(leaving: CardView) -> void:
		exits.append(leaving.card_instance)
		for card: CardInstance in hand._cards:
			check(hand._views.has(card), "each layout slot has a view during mouse exit")
	)
	var replacement := DataRegistry.create_card_instance(old.def_id)
	combat.state.hand[0] = replacement
	combat.refresh()
	check(exits.has(old), "removing the card delivers mouse exit without pointer motion")
	check(not hand._views.has(old) and hand._views.has(replacement), "the replacement has its own view")
	main.free()
	return true


func drag_cards() -> bool:
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	var run: RunState = RunManager.start_new_run(STS.CharacterClass.IRONCLAD, 0, "DRAG", false)
	run.current_room_type = STS.RoomType.MONSTER
	main.call("show_screen", "combat", {"encounter_id": "f01_squad"})
	var combat: Control = main.get("screen")
	var state: CombatState = main.get("controller").state
	var hand: HandView = combat.get("_hand")
	var attack: CardInstance = DataRegistry.create_card_instance("s01_burst")
	var guard: CardInstance = DataRegistry.create_card_instance("s01_cover")
	state.hand.assign([attack, guard])
	combat.call("refresh")
	await get_tree().process_frame
	var view: CardView = hand.get("_views")[attack]
	var card_face: Control = view.get("_root")
	var miss: Vector2 = combat.get_global_transform_with_canvas() * (combat.size * Vector2(0.44, 0.46))
	var starting_energy: int = state.player.energy
	await _begin_card_drag(view, miss)
	check(bool(combat.get("_dragging")), "the held mouse starts a drag")
	var grab_point: Vector2 = view.get("_grab_point")
	check((card_face.get_global_transform_with_canvas() * grab_point).distance_to(miss) < 1.0, "the card keeps the grabbed point under the cursor")
	_pointer_button(miss, false)
	check(not bool(combat.get("_dragging")) and state.hand.has(attack) and state.player.energy == starting_energy, "an invalid drop keeps the card and energy")
	check(card_face.position.distance_to(view.get("_rest_target")) > 1.0, "the missed card starts returning from the drop point")
	await get_tree().create_timer(0.24).timeout
	check(card_face.position.is_equal_approx(view.get("_rest_target")), "the missed card returns to its original slot")
	var enemies: Array[EnemyCombatant] = state.get_alive_enemies()
	var target: EnemyCombatant = enemies[1]
	var target_view: EntityView = combat.get("_views")[target]
	var hit: Vector2 = target_view.get_global_transform_with_canvas() * (target_view.size * 0.5)
	var target_hp: int = target.hp
	var other_hp: int = enemies[0].hp
	await _begin_card_drag(view, hit)
	check(combat.get("_hover_enemy") == target, "drag highlights the enemy under the cursor")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	get_viewport().push_input(escape, true)
	_pointer_button(hit, false)
	check(not bool(combat.get("_dragging")) and state.hand.has(attack) and state.player.energy == starting_energy, "Escape cancels even over a valid target")
	await get_tree().create_timer(0.24).timeout
	await _begin_card_drag(view, hit)
	_pointer_button(hit, false)
	check(not state.hand.has(attack) and state.player.energy == starting_energy - 1, "a valid drop spends energy and plays exactly once")
	check(target.hp < target_hp and enemies[0].hp == other_hp, "the attack hits the dropped-on enemy")
	await get_tree().process_frame
	var guard_view: CardView = hand.get("_views")[guard]
	await _begin_card_drag(guard_view, miss)
	_pointer_button(miss, false)
	check(not state.hand.has(guard) and state.player.block == 5, "a non-targeted card plays when dropped into the arena")
	main.free()
	await get_tree().process_frame
	return true


func confirm_dialog_inputs() -> bool:
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	var dialog: ConfirmDialog = null
	for node: Node in main.get_node("ModalLayer").get_children():
		if node is ConfirmDialog:
			dialog = node
	var menu_button := main.get("screen").find_children("*", "Button", true, false)[0] as Button
	for keycode: Key in [KEY_ESCAPE, KEY_ENTER]:
		menu_button.grab_focus()
		var outcomes: Array[bool] = []
		dialog.open("确认操作", "继续？", "确认", "取消", "danger",
			func() -> void: outcomes.append(true), func() -> void: outcomes.append(false))
		var key := InputEventKey.new()
		key.keycode = keycode
		key.pressed = true
		get_viewport().push_input(key, true)
		key = key.duplicate()
		key.pressed = false
		get_viewport().push_input(key, true)
		check(not dialog.is_open() and outcomes == [keycode == KEY_ENTER], "modal handles its own key exactly once: " + str(keycode))
		check(main.get("screen_name") == "main_menu", "modal key does not activate the background menu")
		if main.get("screen_name") != "main_menu":
			break
	main.free()
	await get_tree().process_frame
	return true


func leave_character_select() -> bool:
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	main.call("show_screen", "char_select")
	var viewport: Viewport = get_viewport()
	var screen: Control = main.get("screen")
	screen.tree_exiting.connect(func() -> void:
		check(viewport.is_input_handled(), "Escape is consumed before returning to the menu")
	, CONNECT_ONE_SHOT)
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	viewport.push_input(escape, true)
	check(main.get("screen_name") == "main_menu", "Escape returns from character selection")
	main.free()
	await get_tree().process_frame
	return true


func finish_combat_with_input(input_mode: String) -> bool:
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	var run: RunState = RunManager.start_new_run(STS.CharacterClass.IRONCLAD, 0, "FINISH-INPUT", false)
	run.current_room_type = STS.RoomType.MONSTER
	main.call("show_screen", "combat", {"encounter_id": "cultist_1"})
	var combat: CombatScreen = main.get("screen")
	var enemy: EnemyCombatant = combat.state.get_first_alive_enemy()
	enemy.hp = 1
	var area_attack: bool = input_mode in ["hotkey", "click_card"]
	var card: CardInstance = DataRegistry.create_card_instance("cleave" if area_attack else "s01_burst")
	combat.state.hand.assign([card])
	combat.refresh()
	await get_tree().process_frame
	var viewport: Viewport = get_viewport()
	combat.tree_exiting.connect(func() -> void:
		check(viewport.is_input_handled(), "finishing input is consumed before leaving combat")
	, CONNECT_ONE_SHOT)
	if input_mode == "hotkey":
		var key := InputEventKey.new()
		key.keycode = KEY_1
		key.pressed = true
		viewport.push_input(key, true)
	elif input_mode == "drag":
		var target: EntityView = combat._views[enemy]
		var hit: Vector2 = target.get_global_transform_with_canvas() * (target.size * 0.5)
		await _begin_card_drag(combat._hand._views[card], hit)
		_pointer_button(hit, false)
	else:
		var card_view: CardView = combat._hand._views[card]
		var center: Vector2 = card_view.get_global_transform_with_canvas() * (card_view.size * 0.5)
		_pointer_motion(center)
		_pointer_button(center, true)
		_pointer_button(center, false)
		if input_mode == "click_target":
			var target: EntityView = combat._views[enemy]
			center = target.get_global_transform_with_canvas() * (target.size * 0.5)
			_pointer_motion(center)
			_pointer_button(center, true)
			_pointer_button(center, false)
	check(main.get("screen_name") == "reward", "the finishing card opens the reward screen")
	main.free()
	await get_tree().process_frame
	return true


func _begin_card_drag(view: CardView, destination: Vector2) -> void:
	var start: Vector2 = view.get_global_transform_with_canvas() * (view.size * 0.5)
	_pointer_motion(start)
	_pointer_button(start, true)
	_pointer_motion(start + Vector2(18, 0), MOUSE_BUTTON_MASK_LEFT)
	_pointer_motion(destination, MOUSE_BUTTON_MASK_LEFT)
	await get_tree().process_frame
	await get_tree().process_frame


func _pointer_motion(position: Vector2, buttons: int = 0) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	event.button_mask = buttons
	get_viewport().push_input(event, true)


func _pointer_button(position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = position
	event.global_position = position
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	get_viewport().push_input(event, true)


func resume_room() -> bool:
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	var run := RunManager.start_new_run(0, 0, "RESUME", false)
	run.current_room_type = STS.RoomType.MONSTER
	run.floor_num = 1
	main.call("show_screen", "combat", {"encounter_id": "two_louse"})
	var original: CombatState = main.get("controller").state
	var hand_ids: Array = original.hand.map(func(c: CardInstance): return c.def_id)
	var roster: Array = original.enemies.map(func(e: EnemyCombatant): return [e.enemy_id, e.hp, e.current_intent.move_id])
	main.get("controller").end_turn()
	main.call("show_screen", "main_menu")
	main.get("screen").continue_pressed.emit()
	var replay: CombatController = main.get("controller")
	check(replay != null and main.get("screen_name") == "combat", "continue must restore combat")
	if replay != null:
		check(replay.state.turn_num == 1 and hand_ids == replay.state.hand.map(func(c: CardInstance): return c.def_id), "saved encounter opening hand")
		check(roster == replay.state.enemies.map(func(e: EnemyCombatant): return [e.enemy_id, e.hp, e.current_intent.move_id]), "saved enemies and intents")
		for enemy: EnemyCombatant in replay.state.enemies:
			var card := DataRegistry.create_card_instance("searing_blow", 36)
			replay.state.hand.append(card)
			replay.state.player.energy = 3
			check(replay.play_card(card, enemy.index), "finish encounter")
	run = RunManager.run
	check(main.get("screen_name") == "reward", "reward screen after victory")
	var rewards: Dictionary = run.current_room_data.get("rewards", {})
	if rewards.has("items"):
		var amount: int = 0
		for item: Dictionary in rewards.items:
			if item.kind == "gold":
				amount = int(item.amount)
				main.get("screen").call("_claim", item)
				break
		check(amount > 0 and run.gold == STS.BASE_GOLD + amount, "gold claimed")
		main.call("show_screen", "main_menu")
		main.get("screen").continue_pressed.emit()
		run = RunManager.run
		check(main.get("screen_name") == "reward", "resume pending rewards")
		check(run.gold == STS.BASE_GOLD + amount, "no duplicate gold on resume")
		for item: Dictionary in run.current_room_data["rewards"].items:
			if item.kind == "gold":
				check(item.claimed, "claimed bit survived JSON save")
			elif item.kind == "card":
				check(item.cards.size() == 3 and item.cards[0] is Dictionary, "card reward serializes its actual instances")
	main.free()
	SaveManager.delete_save()
	return true
