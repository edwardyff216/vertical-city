extends Node

var problems: Array[String] = []


func check(condition: bool, message: String) -> void:
	if not condition:
		problems.append(message)


func _positions(rooms: Array[MapNodeData]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for room: MapNodeData in rooms:
		result.append(room.get_pos())
	return result


func grid_topology() -> bool:
	var observed_events: Dictionary = {}
	for seed_number: int in 25:
		for act: int in range(1, 5):
			var run := RunState.new()
			run.act = act
			run.act_map = MapGenerator.generate_act_map(act, seed_number % 21, SpireRng.new(seed_number), true)
			check(run.is_room_grid(), "generated map must use the hidden grid for act %d" % act)
			check(bool(MapGenerator.validate_map(run.act_map).valid), "map validator accepts generated layout")
			var replay: Array[MapNodeData] = MapGenerator.generate_act_map(act, seed_number % 21, SpireRng.new(seed_number), true)
			var saved_room: Callable = func(node: MapNodeData) -> Dictionary: return node.to_dict()
			check(run.act_map.map(saved_room) == replay.map(saved_room), "same seed reproduces entrance, rewards and boss exits")
			var width: int = 1 if act == 4 else 4
			check(run.act_map.size() == width * 4, "grid size including the southern exits")
			var entry: Array[MapNodeData] = run.get_available_next_nodes()
			check(entry.size() == 1 and entry[0].row == 0, "only one northern entrance")
			var room_types: Array[int] = []
			var events: Array[String] = []
			var burning_count: int = 0
			for room: MapNodeData in run.act_map:
				var pos: Vector2i = room.get_pos()
				check(pos.x >= 0 and pos.x < width and pos.y >= 0 and pos.y <= 3, "out-of-grid cell %s" % pos)
				check((room.row == 3) == (room.room_type == STS.RoomType.BOSS), "boss exits only along the south edge")
				room_types.append(room.room_type)
				if room.room_type == STS.RoomType.EVENT:
					check(MapNodeData.EVENT_NAMES.has(room.event_subtype), "every event has a known subtype")
					check(not events.has(room.event_subtype), "event subtypes are distinct in an act")
					events.append(room.event_subtype)
					observed_events[room.event_subtype] = true
				if room.row == 0:
					check(room.room_type != STS.RoomType.ELITE, "no elite encounters on entry row")
				if room.is_burning_elite:
					burning_count += 1
				run.current_node_pos = pos
				var expected: Array[Vector2i] = []
				if room.row < 3:
					for direction: Vector2i in [Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]:
						if run.get_map_node(pos + direction) != null:
							expected.append(pos + direction)
				var actual: Array[Vector2i] = _positions(run.get_available_next_nodes())
				check(actual.size() == expected.size(), "exit count %s (act %d)" % [pos, act])
				for next_pos: Vector2i in expected:
					check(actual.has(next_pos), "missing exit %s -> %s" % [pos, next_pos])
			if act < 4:
				check(burning_count == 1 and room_types.has(STS.RoomType.REST) and events.has("trade"), "a generated act must support the three key rewards")
				check(not room_types.has(STS.RoomType.SHOP) and not room_types.has(STS.RoomType.TREASURE), "trade is an event, no independent shop or chest")
			else:
				check(room_types == [STS.RoomType.REST, STS.RoomType.EVENT, STS.RoomType.ELITE, STS.RoomType.BOSS] and events == ["trade"], "Act 4 retains its trading stop")
	check(observed_events.size() == MapNodeData.EVENT_NAMES.size(), "all event door labels are generated across seeds")
	return true


func worldview_route() -> bool:
	var chinese: Array[String] = ["柴油朋克", "蒸汽朋克", "赛博朋克", "特斯拉朋克", "NASA / 磁带朋克", "原子朋克", "装饰艺术朋克", "钟表 / 发条朋克", "生物朋克", "纳米朋克", "太阳朋克", "宗教朋克"]
	var english: Array[String] = ["Dieselpunk", "Steampunk", "Cyberpunk", "Teslapunk", "NASApunk / Cassette Futurism", "Atompunk", "Decopunk / Art Deco", "Clockpunk", "Biopunk", "Nanopunk", "Solarpunk", "Ecclesia / Religious Punk"]
	for i: int in chinese.size():
		var storey: Dictionary = RunState.TowerFloors.by_number(i + 1)
		var tier: int = 1 if i < 4 else (2 if i < 7 else 3)
		check(storey.id == "F%02d" % (i + 1) and storey.name_cn == chinese[i] and storey.name_en == english[i], "canonical bilingual storey %d" % (i + 1))
		check(storey.act == tier and storey.tier_cn == ["底层", "中层", "高层"][tier - 1] and storey.tier_en == ["Lower Tier", "Middle Tier", "Upper Tier"][tier - 1], "canonical tier for " + storey.id)
	check(RunState.TowerFloors.by_number(0).is_empty() and RunState.TowerFloors.by_number(13).is_empty(), "only F01 through F12 are playable storeys")
	var run: RunState = RunManager.start_new_run(0, 0, "SECTION", false)
	check(run.get_story_floor() == 0 and run.tower_floor == 1, "the hideout precedes the first playable storey")
	for number: int in range(1, 8):
		run.room_completed = true
		var entrance: MapNodeData = run.get_grid_entrance()
		RunManager.enter_map_node(entrance.get_pos(), false)
		check(run.get_story_floor() == number, "the entrance belongs to storey %d" % number)
		var sideways: int = 1 if entrance.col == 0 else -1
		run.room_completed = true
		RunManager.enter_map_node(entrance.get_pos() + Vector2i(sideways, 0), false)
		check(run.get_story_floor() == number, "sideways travel remains on storey %d" % number)
		if number < 7:
			check(RunManager.advance_to_next_act(false), "advance to F%02d" % (number + 1))
	check(run.act == 2, "F07 ends the middle tier")
	run.current_room_type = STS.RoomType.BOSS
	run.current_room_data = {"boss_relic_pending": true}
	run.room_completed = false
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	main.call("show_screen", "boss_relic")
	check(_press(main.get("screen"), "执行停机指令"), "the command precedes release")
	check(_press(main.get("screen"), "带钥匙返回塔底"), "the player returns with the key")
	main.call("show_screen", "main_menu")
	main.get("screen").continue_pressed.emit()
	run = RunManager.run
	check(run.get_story_floor() == 0 and _press(main.get("screen"), "用钥匙开门"), "reloading the hideout keeps the key and position")
	check(_text(main.get("screen")).contains("痛苦"), "corrected book is in the locked room")
	check(_press(main.get("screen"), "解除钢印"), "use the release reagent")
	check(run.flags.get("imprint_released", false) and run.get_story_floor() == 7, "return from the hideout to the fracture")
	main.free()
	return true


func travel_and_save() -> bool:
	var run: RunState = RunManager.start_new_run(0, 0, "GRIDTRAVEL", false)
	run.room_completed = true
	var start: MapNodeData = run.get_available_next_nodes().front()
	RunManager.enter_map_node(start.get_pos(), false)
	var offset: int = 1 if start.col == 0 else -1
	var lateral: Vector2i = start.get_pos() + Vector2i(offset, 0)
	var below: Vector2i = lateral + Vector2i.DOWN
	RunManager.add_relic("wing_boots", false)
	run.room_completed = true
	check(RunManager.enter_map_node(below, false) == null, "a diagonal jump must be rejected even with Wing Boots")
	check(run.current_node_pos == start.get_pos() and run.floor_num == 1, "invalid selection cannot mutate run state")
	check(RunManager.enter_map_node(lateral, false) != null, "sideways travel")
	check(RunManager.enter_map_node(below, false) == null, "an unfinished room cannot be bypassed through the travel API")
	check(run.floor_num == 2 and run.visited_nodes == [start.get_pos(), lateral], "sideways room counts once in order")
	run.room_completed = true
	check(RunManager.enter_map_node(start.get_pos(), false) == null, "returning through a closed door must fail")
	var choices: Array[Vector2i] = _positions(run.get_available_next_nodes())
	check(choices.has(below) and not choices.has(start.get_pos()), "closed route vs frontier")
	run.floor_play_seconds = 71.5
	check(RunManager.save_current_run(), "write completed grid room")
	var loaded: RunState = RunManager.continue_run()
	if loaded == null:
		problems.append("grid save could not be restored")
		return false
	check(loaded.is_room_grid() and loaded.visited_nodes == [start.get_pos(), lateral], "restore route in chronological order")
	check(_positions(loaded.get_available_next_nodes()) == choices, "restore exact legal choices")
	check(loaded.tower_floor == 1 and is_equal_approx(loaded.floor_play_seconds, 71.5), "storey and active time survive a mid-room save")
	check(loaded.get_map_node(start.get_pos()).visited and loaded.get_map_node(lateral).visited, "restore visited rooms")
	check(RunManager.enter_map_node(below, false) != null, "move south after reload")
	loaded.room_completed = true
	check(RunManager.enter_map_node(lateral, false) == null, "cannot travel north")
	check(loaded.get_relic_counter("wing_boots") == 3, "ordinary moves and invalid selections never consume wing charges")
	return true


func legacy_route() -> bool:
	var run: RunState = RunManager.start_new_run(0, 0, "OLDROUTE", false)
	# A pre-grid save has only column links to the following row and no entrance marker.
	var data: Dictionary = run.to_dict()
	data.erase("tower_floor")
	data.act_map = [
		{"col": 1, "row": 0, "room_type": STS.RoomType.MONSTER, "next_cols": [2], "visited": true},
		{"col": 1, "row": 1, "room_type": STS.RoomType.REST, "next_cols": [2]},
		{"col": 2, "row": 1, "room_type": STS.RoomType.EVENT, "prev_cols": [1], "next_cols": [2]},
		{"col": 2, "row": 2, "room_type": STS.RoomType.BOSS, "prev_cols": [1, 2]},
	]
	data.current_node_pos = [1, 0]
	data.visited_nodes = [[1, 0]]
	data.room_completed = true
	var envelope: Dictionary = {"version": STS.SAVE_VERSION, "data": data, "checksum": SaveManager.call("_compute_checksum", data)}
	var file: FileAccess = FileAccess.open(SaveManager.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(envelope, "", true, true))
	file.close()
	var loaded: RunState = RunManager.continue_run()
	if loaded == null:
		problems.append("old save could not be loaded")
		return false
	check(not loaded.is_room_grid() and not loaded.is_tower_campaign(), "continue old route in its current act")
	check(loaded.current_node_pos == Vector2i(1, 0) and _positions(loaded.get_available_next_nodes()) == [Vector2i(2, 1)], "saved diagonal edge remains playable")
	check(RunManager.enter_map_node(Vector2i(2, 1), false) != null, "enter old connected room")
	loaded.room_completed = true
	RunManager.enter_map_node(Vector2i(2, 2), false)
	RunManager.advance_to_next_act(false)
	check(loaded.act == 2 and loaded.is_room_grid() and loaded.get_available_next_nodes().size() == 1, "new act after legacy save adopts the hidden grid")
	# The previous grid format has explicit shops/chests and generic events.
	var old_grid: Dictionary = loaded.to_dict()
	old_grid.act_map = [
		{"col":0, "row":0, "room_type":STS.RoomType.EVENT, "is_grid_entrance":true, "visited":true},
		{"col":1, "row":0, "room_type":STS.RoomType.EVENT},
		{"col":0, "row":1, "room_type":STS.RoomType.SHOP},
		{"col":1, "row":1, "room_type":STS.RoomType.TREASURE},
	]
	old_grid.current_node_pos = [0, 0]
	old_grid.visited_nodes = [[0, 0]]
	old_grid.current_room_data = {"event_id":"golden_idol", "event_page":"leave"}
	old_grid.room_completed = false
	var migrated: RunState = RunState.from_dict(old_grid)
	check(migrated.get_grid_entrance().event_subtype.is_empty() and migrated.current_room_data == old_grid.current_room_data, "active legacy event keeps its handler and page")
	var upcoming: String = migrated.get_map_node(Vector2i(1, 0)).event_subtype
	check(MapNodeData.EVENT_NAMES.has(upcoming), "unvisited legacy grid event receives a specific door label")
	check(RunState.from_dict(old_grid).get_map_node(Vector2i(1, 0)).event_subtype == upcoming, "migrated preview is deterministic")
	check(migrated.get_map_node(Vector2i(0, 1)).room_type == STS.RoomType.SHOP and migrated.get_map_node(Vector2i(1, 1)).room_type == STS.RoomType.TREASURE, "saved shop and chest survive")
	check(migrated.rng.to_dict() == loaded.rng.to_dict(), "migration does not consume random streams")
	var legacy := RunState.new()
	legacy.act = 3
	legacy.act_map = MapGenerator.generate_act_map(3, 0, SpireRng.new(17))
	for row: int in range(4):
		legacy.current_node_pos = Vector2i(0, row)
		check(legacy.get_story_floor() == 8 + row, "ascending old upper-tier route row %d" % row)
	legacy.act = 4
	legacy.act_map = MapGenerator.generate_act_map(4, 0, SpireRng.new(17))
	check(legacy.get_story_floor() == 12, "old finale resolves to F12")
	return true


func _room_buttons(page: Control) -> Dictionary:
	var buttons: Dictionary = {}
	for button: Button in page.find_children("*", "Button", true, false):
		if button.has_meta("location") and button.is_visible_in_tree():
			var room: MapNodeData = button.get_meta("location")
			buttons[room.get_pos()] = button
	return buttons


func _text(page: Control, include_tooltips: bool = false) -> String:
	var pieces: PackedStringArray = []
	var controls: Array[Node] = page.find_children("*", "Control", true, false)
	controls.append(page)
	for control: Control in controls:
		if not control.is_visible_in_tree():
			continue
		if control is Label or control is Button:
			pieces.append(control.text)
		if include_tooltips:
			pieces.append(control.tooltip_text)
	return "\n".join(pieces)


func _press(page: Control, label: String) -> bool:
	for button: Button in page.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and not button.disabled and str(button.get_meta("action_cn", button.text)).begins_with(label):
			button.pressed.emit()
			return true
	return false


func _check_map(page: Control, run: RunState, read_only: bool) -> void:
	var buttons: Dictionary = _room_buttons(page)
	var frontier: Array[Vector2i] = _positions(run.get_available_next_nodes())
	check(buttons.size() == frontier.size() + run.visited_nodes.size(), "UI contains exactly history and frontier")
	for pos: Vector2i in run.visited_nodes:
		var revisitable: bool = not read_only and preload("res://scripts/data/tower_locations.gd").patrol_marker(run, run.get_map_node(pos), false)
		check(buttons.has(pos) and buttons[pos].disabled != revisitable, "only the patrol is revisitable from the main map: %s" % pos)
	for pos: Vector2i in frontier:
		check(buttons.has(pos) and buttons[pos].disabled == read_only, "frontier enabled only during room selection: %s" % pos)
	for pos: Vector2i in buttons:
		var room: MapNodeData = run.get_map_node(pos)
		if room.room_type == STS.RoomType.EVENT and not room.event_subtype.is_empty():
			var expected_label: String = "事件·" + MapNodeData.EVENT_NAMES[room.event_subtype]
			check(_text(buttons[pos]).contains(expected_label) and buttons[pos].accessibility_name.contains(expected_label), "typed event name visible and accessible in both map modes")
	var boss_name: String = str(DataRegistry.get_encounter(run.boss_id).get("name_cn", ""))
	check(not boss_name.is_empty() and not _text(page, true).contains(boss_name), "grid controls and tooltips keep the boss identity hidden")


func map_room_flow() -> bool:
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	var run: RunState = RunManager.start_new_run(0, 0, "ROOMUI", false)
	var entry: MapNodeData = run.get_available_next_nodes().front()
	entry.room_type = STS.RoomType.MONSTER
	# Pin the three destinations to exercise their routing independently of distribution.
	var east_or_west: int = 1 if entry.col == 0 else -1
	var event_pos: Vector2i = entry.get_pos() + Vector2i(east_or_west, 0)
	run.get_map_node(event_pos).room_type = STS.RoomType.EVENT
	run.get_map_node(event_pos).event_subtype = "reforge"
	var boss_row: int = run.get_boss_node().row
	for row: int in range(1, boss_row):
		var supply := run.get_map_node(Vector2i(event_pos.x, row))
		supply.room_type = STS.RoomType.REST
		supply.event_subtype = ""
	run.event_monster_chance = 1.0
	run.room_completed = true
	main.call("show_screen", "map")
	_check_map(main.get("screen"), run, false)
	var buttons: Dictionary = _room_buttons(main.get("screen"))
	if not buttons.has(entry.get_pos()):
		main.free()
		return false
	buttons[entry.get_pos()].pressed.emit()
	check(main.get("screen_name") == "location", "clicking the entry opens the real location")
	var speaker: Button = main.get("screen").find_child("Speak", true, false)
	check(speaker != null, "patrol appears as a selectable character")
	if speaker != null:
		speaker.pressed.emit()
	check(_press(main.get("screen"), "继续"), "the patrol dialogue advances to the encounter choice")
	check(_press(main.get("screen"), "进入遭遇"), "the dialogue opens the real battle")
	EventBus.map_opened.emit(false)
	var preview: Control = main.get("map_preview")
	if preview == null:
		problems.append("could not open read-only map during combat")
		main.free()
		return false
	_check_map(preview, run, true)
	EventBus.map_node_selected.emit(event_pos)
	check(main.get("screen_name") == "combat" and run.current_node_pos == entry.get_pos(), "manual map preview cannot move the player")
	EventBus.map_closed.emit()
	var controller: CombatController = main.get("controller")
	while not controller.state.combat_over:
		var enemy: EnemyCombatant = controller.state.get_first_alive_enemy()
		if enemy == null:
			break
		var strike: CardInstance = DataRegistry.create_card_instance("searing_blow", 36)
		controller.state.hand.append(strike)
		controller.state.player.energy = 3
		if not controller.play_card(strike, enemy.index):
			break
	check(main.get("screen_name") == "reward", "battle opens rewards before the map")
	check(run.location_record("f01_patrol").get("outcome", "") == "physical" and int(run.stats.enemies_killed) == 1,
		"the physical resolution records one kill and a damaged patrol")
	check(run.san == 4, "physical resolution increases 01 SAN once")
	check(_press(main.get("screen"), "继续前进"), "skip remaining rewards")
	check(main.get("screen_name") == "map", "finishing rewards automatically opens the map")
	var page: Control = main.get("screen")
	_check_map(page, run, false)
	buttons = _room_buttons(page)
	if not buttons.has(event_pos):
		main.free()
		return false
	await get_tree().process_frame
	var event_button: Button = buttons[event_pos]
	check(_text(event_button).contains("事件·重铸"), "concrete event type visible without hovering")
	check(event_button.global_position.x * east_or_west > buttons[entry.get_pos()].global_position.x * east_or_west, "east and west follow screen coordinates (entry %s, next %s, board %s)" % [buttons[entry.get_pos()].global_position, event_button.global_position, page.get("board").size])
	var south_button: Button = buttons[entry.get_pos() + Vector2i.DOWN]
	check(south_button.global_position.y > buttons[entry.get_pos()].global_position.y, "south appears below the current room")
	event_button.pressed.emit()
	check(main.get("screen_name") == "grid_event" and _text(main.get("screen")).contains("重铸"), "a shown reforge must open reforge even with a guaranteed legacy combat roll")
	if main.get("screen_name") != "grid_event":
		main.free()
		return false
	check(_press(main.get("screen"), "离开事件"), "decline reforge and return to map")
	for row: int in range(1, boss_row + 1):
		var pos := Vector2i(event_pos.x, row)
		page = main.get("screen")
		buttons = _room_buttons(page)
		if not buttons.has(pos):
			problems.append("south exit missing from row %d" % (row - 1))
			main.free()
			return false
		if row == boss_row:
			await get_tree().process_frame
			await get_tree().process_frame
			_check_map(page, run, false)
			check(_text(buttons[pos]).contains("首领前厅"), "southern exit identifies the foyer")
			var viewport_rect: Rect2 = (page.get("scroll") as ScrollContainer).get_global_rect()
			check(viewport_rect.encloses((buttons[pos] as Button).get_global_rect()), "southern boss door is on screen after a long route")
		buttons[pos].pressed.emit()
		if row < boss_row:
			check(main.get("screen_name") == "rest", "advertised supply room")
			check(_press(main.get("screen"), "离开工作台"), "leave supply room via UI")
	check(main.get("screen_name") == "boss_foyer" and main.get("controller") == null, "boss name revealed before combat")
	var boss_name: String = str(DataRegistry.get_encounter(run.boss_id).get("name_cn", ""))
	check(_text(main.get("screen")).contains(boss_name), "foyer displays assigned boss")
	main.call("show_screen", "main_menu")
	main.get("screen").continue_pressed.emit()
	check(main.get("screen_name") == "boss_foyer", "loading the foyer preserves the decision to enter")
	check(_press(main.get("screen"), "进入首领厅"), "enter boss battle through the foyer button")
	controller = main.get("controller")
	check(main.get("screen_name") == "combat" and controller != null and controller.state.encounter_id == run.boss_id, "foyer launches its advertised encounter")
	main.free()
	return true


func claim_last_reward() -> bool:
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	var run: RunState = RunManager.start_new_run(0, 0, "LASTREWARD", false)
	run.room_completed = true
	RunManager.enter_map_node(run.get_available_next_nodes().front().get_pos(), false)
	var items: Array = [{"kind": "gold", "amount": 10, "label_cn": "10 金币", "claimed": false}]
	run.current_room_data["rewards"] = {"room_type": STS.RoomType.MONSTER, "items": items}
	main.call("show_screen", "reward", run.current_room_data.rewards)
	var gold_before: int = run.gold
	check(_press(main.get("screen"), "10 CR"), "claim the last reward")
	await get_tree().process_frame
	check(main.get("screen_name") == "map" and run.room_completed, "last reward opens the map automatically")
	check(run.gold == gold_before + 10, "award gold exactly once")
	# Model a save made after the inventory change and before the deferred transition.
	run.room_completed = false
	run.current_room_data["rewards"] = {"room_type": STS.RoomType.MONSTER, "items": items}
	RunManager.save_current_run()
	main.call("show_screen", "main_menu")
	main.get("screen").continue_pressed.emit()
	await get_tree().process_frame
	check(main.get("screen_name") == "map" and RunManager.run.gold == gold_before + 10, "resume fully claimed rewards and advance without awarding them again")
	main.free()
	return true
