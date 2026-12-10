extends Node

const Speakers = preload("res://scripts/models/narrative_speaker.gd")
const Ramp = preload("res://preview/slope_believer.gd")
var problems: Array[String] = []


func _check(ok: bool, detail: String) -> void:
	if not ok:
		problems.append(detail)


func item_flavor() -> bool:
	var seen := {}
	for catalog: Dictionary in [DataRegistry.cards, DataRegistry.relics, DataRegistry.potions]:
		for id: String in catalog:
			var def: RefCounted = catalog[id]
			var flavor: Variant = def.get("flavor_cn")
			if not (flavor is String) or flavor.strip_edges().is_empty():
				problems.append(id + ": missing flavor")
				break
			_check(not seen.has(flavor), id + ": repeated flavor")
			seen[flavor] = true
			_check(not str(def.get("description_cn")).contains(flavor), id + ": flavor in mechanics")
			if def is CardDef:
				_check(not def.format_description(1).contains(flavor), id + ": flavor on upgraded face")

	var view := CardView.new()
	add_child(view)
	var card := DataRegistry.create_card_instance("strike_r", 1)
	view.setup(card, {"damage": 17})
	var entries: Array = []
	var receive := func(items: Array, _pos: Vector2) -> void: entries.assign(items)
	EventBus.tooltip_multi_show_requested.connect(receive)
	view.mouse_entered.emit()
	var face: String = view.get("_desc_label").get_parsed_text()
	var card_flavor: Variant = card.get_def().get("flavor_cn")
	_check(face.contains("17"), "combat preview should still use effective damage")
	_check(not entries.is_empty() and entries[0].get("flavor") == card_flavor and card_flavor is String and entries[0].get("body") == face, "hover should separate the current mechanics and card flavor")
	_check(entries.any(func(e: Dictionary) -> bool: return e.get("title") == "打击类"), "hover should keep keyword definitions")
	view.update_preview({"damage": 21})
	_check(not entries.is_empty() and "21" in str(entries[0].get("body")), "open hover should track changing combat values")
	view.mouse_exited.emit()
	entries.clear()
	view.interactive = false
	view.setup_from_def(card.get_def(), 1)
	view.mouse_entered.emit()
	_check(not view.interactive and not entries.is_empty() and entries[0].get("flavor") == card_flavor, "read-only upgrade previews should have hover details")
	EventBus.tooltip_multi_show_requested.disconnect(receive)
	view.free()
	var dose := DataRegistry.get_potion("block_potion")
	var run := RunState.new()
	var reward := {"kind": "potion", "potion_id": dose.id}
	for amplified: bool in [false, true]:
		if amplified:
			run.relics.append("sacred_bark")
		var detail := UIHelpers.reward_tooltip(reward, run)
		_check(detail.begins_with(dose.get_formatted_description(amplified) + "\n\n") and detail.contains(dose.flavor_cn), "potion reward should show effective potency and flavor")
	var relic := DataRegistry.get_relic("burning_blood")
	var relic_detail := UIHelpers.reward_tooltip({"kind": "relic", "relic_id": relic.id}, run)
	_check(relic_detail.begins_with(relic.description_cn + "\n\n") and relic_detail.contains(relic.flavor_cn), "relic reward should show effect before flavor")
	return problems.is_empty()


func floor_stories() -> bool:
	var titles := {}
	var scenes := {}
	var count := 0
	for story: EventDef in DataRegistry.events.values():
		if story.story_floor == 0:
			continue
		count += 1
		var intro: Dictionary = story.pages[story.start_page]
		_check(not titles.has(story.name_cn) and not scenes.has(intro.text_cn), story.id + ": repeated story")
		titles[story.name_cn] = true
		scenes[intro.text_cn] = true
		if story.id in ["wage_noticeboard", "slope_believer"]:
			continue
		var options: Array = intro.options
		_check(options.size() >= 3 and options[2].next_page == "leave" and options[2].effects.is_empty(), story.id + ": missing free exit")
		_check(options[0].next_page != options[1].next_page, story.id + ": outcomes overlap")
		for option: Dictionary in options.slice(0, 2):
			_check(not option.effects.is_empty() and not option.sublabel_cn.is_empty(), story.id + ": missing consequence")
			var result: Dictionary = story.pages[option.next_page]
			_check(not result.text_cn.is_empty() and result.options[0].next_page == "leave", story.id + ": missing written result")
	_check(count == 300, "expected 300 floor-specific stories")
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Control
	add_child(game)
	var run := RunManager.start_new_run(STS.CharacterClass.IRONCLAD, 0, "STORY10", false)
	while run.tower_floor < 10:
		RunManager.advance_to_next_act(false)
	var door: MapNodeData
	for node: MapNodeData in run.act_map:
		if node.event_subtype == "narrative":
			door = Ramp.approach_story_room(run, node.story_event_id)
			break
	if door == null:
		problems.append("F10 story door unreachable")
	else:
		game.call("show_screen", "map")
		EventBus.map_node_selected.emit(door.get_pos())
		_check(run.current_room_data.get("event_id") == door.story_event_id, "map title and event must match")
		# An old, unassigned tower door draws only from its own floor.
		run.current_room_data.erase("event_id")
		game.call("show_screen", "event")
		var picked := DataRegistry.get_event(run.current_room_data.event_id)
		_check(picked.story_floor == 10 and picked.id != door.story_event_id, "fallback must use unseen F10 stories")
		_reload(game)
		_check(RunManager.run.current_room_data.event_id == picked.id, "reload must retain the assigned event")
		_choice(game, 3)
		_check(game.get("screen_name") == "map", "free exit returns to the map")
	game.free()
	return problems.is_empty()


func voices() -> bool:
	var heard: Dictionary = {}
	for event: EventDef in DataRegistry.events.values():
		for page_id: String in event.pages:
			for line: Dictionary in event.pages[page_id].get("voices", []):
				var tag := str(line.get("speakerTag", ""))
				_check(Speakers.Tag.has(tag) and not str(line.get("text_cn", "")).is_empty(), event.id + "/" + page_id + ": invalid speaker or empty line")
				if tag not in ["NARRATOR", "SISYPHUS"]:
					heard[tag] = true
		_check(_max_interruptions(event, event.start_page, []) <= 2, event.id + ": a playable path has more than two organ lines")
	for tag: String in Speakers.NAMES:
		if tag not in ["NARRATOR", "SISYPHUS"]:
			_check(heard.has(tag), tag + ": missing from the catalog")
	return problems.is_empty()


func _max_interruptions(event: EventDef, page_id: String, preceding: Array) -> int:
	# The reader remembers spoken pages when the player loops back to retry.
	if not event.pages.has(page_id) or preceding.has(page_id):
		return 0
	var page: Dictionary = event.pages[page_id]
	var count := 0
	for line: Dictionary in page.get("voices", []):
		if line.get("speakerTag") not in ["NARRATOR", "SISYPHUS"]:
			count += 1
	var next_count := 0
	var next_path := preceding + [page_id]
	for option: Dictionary in page.get("options", []):
		next_count = maxi(next_count, _max_interruptions(event, str(option.get("next_page", "leave")), next_path))
		for effect: Dictionary in option.get("effects", []):
			if effect.has("post_page"):
				next_count = maxi(next_count, _max_interruptions(event, str(effect.post_page), next_path))
	return count + next_count


func _choice(game: Control, index: int) -> void:
	var button: Button = game.get("screen").find_child("Choice%d" % index, true, false)
	if button == null or button.disabled:
		problems.append("missing choice %d in %s" % [index, game.get("screen_name")])
	else:
		button.pressed.emit()


func _card_count(id: String) -> int:
	return RunManager.run.master_deck.filter(func(card: CardInstance) -> bool: return card.def_id == id).size()


func _reload(game: Control) -> void:
	game.call("show_screen", "main_menu")
	game.call("_continue_game")


func campaign_dialogue() -> bool:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Control
	add_child(game)
	var run := RunManager.start_new_run(STS.CharacterClass.IRONCLAD, 0, "DIAL", false)
	run.room_completed = true
	for floor_number: int in range(1, 13):
		if floor_number > 1:
			_check(RunManager.advance_to_next_act(false), "advance to opening %d" % floor_number)
		game.call("show_screen", "map")
		var screen: Control = game.get("screen")
		var opening := str(RunState.TowerFloors.by_number(floor_number).opening_cn)
		_check(screen.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return label.text == opening), "missing floor opening %d" % floor_number)
		_check((screen.find_child("FloorRadio", true, false) != null) == (floor_number <= 7), "live channel at floor %d" % floor_number)
		if floor_number == 7:
			run.room_completed = false
			run.current_room_type = STS.RoomType.BOSS
			run.current_room_data = {"boss_relic_pending": true}
			game.call("show_screen", "boss_relic")
			for step: int in range(4):
				RunManager.save_current_run()
				_reload(game)
				run = RunManager.run
				_check(run.has_live_radio() == (step == 0), "radio after loading midpoint page %d" % step)
				_check(run.get_story_floor() == (7 if step < 2 else 0), "wrong location on midpoint reload")
				var action: Button = game.get("screen").get("footer").get_child(0)
				action.pressed.emit()
			_check(run.flags.get("imprint_released", false) and not run.has_live_radio(), "channel after release")
	for encounter: Dictionary in DataRegistry.encounters.values():
		if encounter.get("pool") == "boss":
			run.boss_id = encounter.id
			game.call("show_screen", "boss_foyer")
			var line := str(encounter.get("dialogue_cn", ""))
			var labels: Array = game.get("screen").find_children("*", "Label", true, false)
			_check(not line.is_empty() and labels.any(func(label: Label) -> bool: return label.text == line), "missing boss dialogue for " + run.boss_id)
	run.current_room_type = STS.RoomType.BOSS
	run.defeated_first_a20_boss = true
	game.call("show_screen", "combat", {"encounter_id": "corrupt_heart"})
	var direct: Label = game.get("screen").find_child("BossDialogue", true, false)
	_check(direct != null and direct.is_visible_in_tree() and direct.text.contains("旧录音"), "second boss must identify the recorded voice")
	run.current_room_type = STS.RoomType.EVENT
	game.call("show_screen", "combat", {"encounter_id": "event_mind_bloom_boss"})
	var archive: Label = game.get("screen").find_child("BossDialogue", true, false)
	var state: CombatState = game.get("controller").state
	var recorded := DataRegistry.get_encounter(state.enemies[0].enemy_id)
	_check(archive.is_visible_in_tree() and archive.text == "交战档案回放　" + str(recorded.dialogue_cn), "archive should replay the selected boss")
	game.free()
	return problems.is_empty()


func slope() -> bool:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Control
	add_child(game)
	var event := DataRegistry.get_event("slope_believer")
	var empty: Array[String] = []
	for floor_id: int in [5, 6, 7]:
		var pool := DataRegistry.get_eligible_events(2, 16, 99, 1.0, empty, empty, false, true, floor_id)
		_check(pool.has(event) == (floor_id == 6), "slope location must be F06")
	# Exercise the ordinary door dispatch as well as the forced preview below.
	var door_run := RunManager.start_new_run(STS.CharacterClass.IRONCLAD, 0, "RAMP11", false)
	for floor_number: int in range(2, 7):
		_check(RunManager.advance_to_next_act(false), "advance to F%02d" % floor_number)
	var door: MapNodeData = Ramp.approach_story_room(door_run, event.id)
	if door == null:
		problems.append("F06 narrative door missing")
		game.free()
		return false
	for other: EventDef in DataRegistry.events.values():
		if other != event:
			door_run.seen_events.append(other.id)
	game.call("show_screen", "map")
	EventBus.map_node_selected.emit(door.get_pos())
	_check(game.get("screen_name") == "event" and door_run.current_room_data.get("event_id") == event.id, "map door opens the remaining eligible story")
	_reload(game)
	_check(RunManager.run.current_room_data.get("event_id") == event.id, "saved narrative door does not reroll")
	RunManager.run.flags["imprint_released"] = true
	game.call("show_screen", "event")
	_check(game.get("screen").find_child("Voice_SISYPHUS", true, false) == null, "no live radio after the hideout letter")
	for index: int in range(1, 5):
		Ramp.open_slope(game)
		var run := RunManager.run
		_check(run.get_story_floor() == 6 and run.get_map_node(run.current_node_pos).event_subtype == "narrative", "demo uses a reachable F06 narrative room")
		var hp := run.hp
		var deck := run.master_deck.size()
		var relics := run.relics.size()
		_choice(game, index)
		match index:
			1:
				_check(run.relics.size() == relics + 1 and _card_count("absurd_resonance") == 1, "receive the relic and imprint")
				_reload(game)
				_check(RunManager.run.current_room_data.get("event_page") == "push" and _card_count("absurd_resonance") == 1, "reload without duplicate payment")
				_choice(game, 1)
			2:
				_choice(game, 1)
				_check(game.get("screen_name") == "combat" and _card_count("f06_core_feedback") == 0, "core requires winning the special encounter")
				_reload(game)
				var fight: CombatController = game.get("controller")
				if fight == null:
					problems.append("saved F06 battle not restored")
					break
				_check(fight.state.encounter_id == "sealed_ramp_guard", "restore the correct fight")
				for enemy: EnemyCombatant in fight.state.enemies:
					enemy.hp = 0
				fight.call("_reconcile")
				_reload(game)
				_check(RunManager.run.current_room_data.get("event_page") == "core", "return to reward page after victory")
				_choice(game, 1)
				_check(_card_count("f06_core_feedback") == 1, "one core card after victory")
			3:
				await get_tree().process_frame
				var modal: Control = game.get_node("ModalLayer").get_child(0)
				var card: CardInstance = run.master_deck[0]
				modal.call("_toggle", card)
				(modal.get("_confirm") as Button).pressed.emit()
				await get_tree().process_frame
				_check(run.master_deck.size() == deck - 1 and run.hp == hp + 10, "remove selected card and restore 10 HP")
				_choice(game, 1)
			4:
				_check(run.hp == hp and run.relics.size() == relics and run.master_deck.size() == deck, "leave without a cost")
		_check(game.get("screen_name") == "map" and RunManager.run.room_completed, "branch %d should return to the map" % index)
	game.free()
	return problems.is_empty()


func prequel_contract() -> bool:
	var entry_clocks := ["24:00", "22:00", "20:00", "18:00", "16:00", "13:20",
		"10:40", "08:00", "06:24", "04:48", "03:12", "01:36"]
	for number: int in range(1, 13):
		var floor_data := RunState.TowerFloors.state_at(number)
		_check(floor_data.floorId == "F%02d" % number and floor_data.countdown == "T-" + entry_clocks[number - 1], "wrong floor clock %d" % number)
		var previous: String = floor_data.countdown
		for row: int in range(1, RunState.TowerFloors.ROWS + 1):
			var clock: String = RunState.TowerFloors.state_at(number, row).countdown
			_check(clock < previous and clock > "T-00:00", "clock drift while moving into room %d" % row)
			previous = clock
		var boundary: String = RunState.TowerFloors.state_at(number, 10, true).countdown
		var expected: String = "T-00:00" if number == 12 else "T-" + str(entry_clocks[number])
		_check(boundary == expected, "wrong boss boundary %d" % number)

	for event: EventDef in DataRegistry.events.values():
		if event.story_floor == 0:
			continue
		var dto := event.to_text_contract()
		var rebuilt := EventDef.from_dict(dto)
		_check(rebuilt != null and rebuilt.to_text_contract() == dto, event.id + ": broken wire round trip")
	var known: CardDef = DataRegistry.get_card("strike_r")
	var card_text := known.to_text_contract(1)
	_check(card_text.name == known.name_cn and card_text.effectText == known.format_description(1) and card_text.flavorText == known.flavor_cn, "upgraded card wire text")
	_check(CardDef.from_dict(card_text).to_text_contract() == card_text, "card text round trip")

	var instance_template := known.get_raw_description()
	var packed := known.to_text_contract()
	packed["id"] = known.id
	DataRegistry.register_card(packed)
	_check(DataRegistry.get_card(known.id) == known and known.get_raw_description() == instance_template, "text overlay replaced dynamic combat card")
	var old_notice := DataRegistry.get_event("wage_noticeboard")
	DataRegistry.register_event(old_notice.to_text_contract())
	_check(DataRegistry.get_event(old_notice.id).pages.intro.has("notice_cn"), "text overlay removed posted notice")
	DataRegistry.register_event(old_notice)

	var gated := {"eventId": "test_carbon_followup", "floorPool": ["F02", "F03"], "title": "复写联",
		"requiresFlags": ["pump_notice_carbon"], "lines": [{"speakerTag": "EYE", "text": "章是反的。"}, {"speakerTag": "NARRATOR", "text": "你翻过纸去。"}],
		"choices": [{"label": "收起复写联", "outcomeTag": "离开", "effects": []}]}
	DataRegistry.register_event(gated)
	var imported: EventDef = DataRegistry.get_event(gated.eventId)
	_check(imported != null and imported.on_floor(2) and imported.on_floor(3) and not imported.on_floor(1), "multi-floor registration")
	if imported != null:
		_check(imported.to_text_contract().lines == gated.lines, "speaker order changed")
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Control
	add_child(game)
	var run := RunManager.start_new_run(STS.CharacterClass.IRONCLAD, 0, "WIRE", false)
	var closed := DataRegistry.get_eligible_events(1, 1, run.gold, 1.0, run.relics, run.seen_events, false, false, 2, true)
	_check(not closed.has(imported), "flag gate open too early")
	run.current_room_type = STS.RoomType.EVENT
	run.current_room_data = {"event_id": "wage_noticeboard"}
	game.call("show_screen", "event")
	_choice(game, 2)
	_reload(game)
	run = RunManager.run
	_check(run.has_story_flags(["pump_notice_carbon"]) and run.current_room_data.get("event_page") == "poster", "F01 clue lost on reload")
	var opened: Array[EventDef] = DataRegistry.get_eligible_events(1, 1, run.gold, 1.0, run.relics, run.seen_events, false, false, 2, true, run.flags.get("storyFlags", {}))
	_check(opened.has(imported), "flagged event missing in F02")
	DataRegistry.events.erase(gated.eventId)
	RunManager.advance_to_next_act(false)
	run.current_room_type = STS.RoomType.EVENT
	run.current_room_data = {"event_id": "f02_ledger_ribbon"}
	game.call("show_screen", "event")
	_choice(game, 4)
	_check(run.current_room_data.get("event_page") == "carbon_copy" and run.has_story_flags(["ledger_countersign"]), "F02 did not read the F01 receipt")
	run.flags.erase("storyFlags")
	run.current_room_data.erase("event_page")
	game.call("show_screen", "event")
	_check(game.get("screen").find_child("Choice4", true, false) == null, "hidden branch shown without the F01 receipt")
	run.tower_floor = 7
	run.act = 2
	run.current_room_data = {"midpoint_page": 2, "boss_relic_pending": true}
	_check(run.get_story_floor() == 0 and run.narrative_floor_state() == {"floorId":"F07", "tier":"MIDDLE", "countdown":"T-08:00"}, "return to F00 reset time")
	run.tower_floor = 12
	run.act = 3
	run.current_node_pos = Vector2i(0, RunState.TowerFloors.ROWS)
	run.current_room_data.clear()
	var early: Dictionary = RunManager.call("_history_entry", false)
	_check(not early.meteorImpact and early.narrativeFloor.countdown != "T-00:00", "early death triggers impact")
	run.current_room_data["departure_pending"] = true
	game.call("show_screen", "departure")
	var labels: Array = game.get("screen").find_children("*", "Label", true, false)
	_check(labels.any(func(label: Label) -> bool: return label.text == RunState.TowerFloors.IMPACT_CN), "final impact absent from departure")
	var finale: Dictionary = RunManager.call("_history_entry", true)
	_check(finale.meteorImpact and finale.narrativeFloor.countdown == "T-00:00", "cleared tower missing dated history")
	game.free()
	return problems.is_empty()
