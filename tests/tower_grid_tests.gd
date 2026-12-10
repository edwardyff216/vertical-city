extends Node

const Floors = preload("res://scripts/data/tower_floors.gd")

var problems: Array[String] = []


func check(ok: bool, detail: String) -> void:
	if not ok and problems.size() < 12:
		problems.append(detail)


func floor_routes() -> bool:
	var lengths: Array[int] = []
	var subtypes: Dictionary = {}
	for number: int in range(1, Floors.COUNT + 1):
		var drawn_stories := {}
		var empty: Array[String] = []
		var pool := DataRegistry.get_eligible_events(Floors.act_for(number), 16, 0, 1.0, empty, empty, false, false, number, true)
		check(pool.size() == 25, "F%02d must offer 25 distinct stories" % number)
		for seed_index: int in 48:
			var seed_value: int = number * 7919 + seed_index
			var nodes: Array[MapNodeData] = MapGenerator.generate_tower_floor(
				number, seed_index % 21, SpireRng.new(seed_value), true)
			var check_map: Dictionary = MapGenerator.validate_map(nodes)
			check(check_map.valid, "F%02d seed %d: %s" % [number, seed_index, check_map.errors])
			check(check_map.burning_elite_count == 1, "exactly one assigned special elite")
			var run := RunState.new()
			run.act_map = nodes
			run.tower_floor = number
			run.act = Floors.act_for(number)
			var entrance: MapNodeData = run.get_grid_entrance()
			check(entrance.room_grid_version == MapGenerator.TOWER_GRID and entrance.room_type == STS.RoomType.MONSTER, "first playable room is an ordinary fight")
			var story_id: String = ""
			var has_last_rest: bool = false
			for room: MapNodeData in nodes:
				if room.room_type == STS.RoomType.EVENT:
					subtypes[room.event_subtype] = true
					var loaded: MapNodeData = MapNodeData.from_dict(room.to_dict())
					check(loaded.get_room_label() == room.get_room_label() and room.story_event_id == loaded.story_event_id, "save preserves advertised door and story")
				if not room.story_event_id.is_empty():
					var event: EventDef = DataRegistry.get_event(room.story_event_id)
					check(event != null and event.story_floor == number and pool.has(event), "named story stays on its own storey")
					drawn_stories[room.story_event_id] = true
					story_id = room.story_event_id
				has_last_rest = has_last_rest or (room.room_type == STS.RoomType.REST and room.row == Floors.ROWS - 1)
			check(has_last_rest, "last playable row offers supply before the boss")
			check(not story_id.is_empty(), "each tower floor advertises its selected story")
			if seed_index == 0:
				entrance.visited = true
				run.current_node_pos = entrance.get_pos()
				run.visited_nodes.append(run.current_node_pos)
				var restored: RunState = RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())))
				var describe: Callable = func(room: MapNodeData) -> Dictionary: return room.to_dict()
				check(restored.tower_floor == number and restored.get_available_next_nodes().map(describe) == run.get_available_next_nodes().map(describe), "saved floor and available doors survive reload")
				var replay := MapGenerator.generate_tower_floor(number, 0, SpireRng.new(seed_value), true)
				entrance.visited = false
				check(replay.map(describe) == nodes.map(describe), "replaying a seed restores room and event identities")
			var walker := SpireRng.new(seed_value + 49)
			check(_walk(run, walker, 0.0) == Floors.ROWS + 1, "direct route length")
			check(_walk(run, walker, 1.0) == Floors.COLUMNS * Floors.ROWS + 1, "full exploration length")
			lengths.append(_walk(run, walker, 0.5))
		check(drawn_stories.size() > 1, "different seeds must draw different F%02d stories" % number)
	check(subtypes.size() == MapNodeData.EVENT_NAMES.size(), "all event subtypes can appear")
	lengths.sort()
	var total: int = 0
	for n: int in lengths:
		total += n
	var mean: float = float(total) / lengths.size()
	var median: int = lengths[floori(0.5 * lengths.size())]
	check(median == 16 and absf(mean - 16.0) < 0.4, "a half-explored floor has about 15 rooms plus its boss")
	print("    tower route audit (%d layouts, boss included): shortest %d, P10 %d, median %d, P90 %d, longest %d, mean %.2f" % [
		lengths.size(), Floors.ROWS + 1, lengths[floori(lengths.size() * 0.1)], median,
		lengths[floori(lengths.size() * 0.9)], Floors.COLUMNS * Floors.ROWS + 1, mean])
	return true


## Use the same west/south/east frontier as the map screen. Once a row is crossed
## horizontally, the closing door behind the player removes that option.
func _walk(run: RunState, rng: SpireRng, sideways_chance: float) -> int:
	run.current_node_pos = Vector2i(-1, -1)
	for room: MapNodeData in run.act_map:
		room.visited = false
	var steps: int = 0
	while steps <= run.act_map.size():
		var next: Array[MapNodeData] = run.get_available_next_nodes()
		var side: MapNodeData
		var south: MapNodeData
		for candidate: MapNodeData in next:
			if candidate.row == run.current_node_pos.y:
				side = candidate
			else:
				south = candidate
		var target: MapNodeData = side if side != null and rng.chance(sideways_chance) else south
		if target == null or target.visited:
			return -1
		run.current_node_pos = target.get_pos()
		target.visited = true
		steps += 1
		if target.room_type == STS.RoomType.BOSS:
			check(run.get_available_next_nodes().is_empty(), "all exits lead to one terminal boss fight")
			return steps
	return -1
