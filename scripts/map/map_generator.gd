class_name MapGenerator
extends RefCounted
## 新行动每个命名楼层单独生成网格。旧版行动沿用按幕生成的地图。

const TowerFloors = preload("res://scripts/data/tower_floors.gd")
const FloorStories = preload("res://scripts/data/floor_event_catalog.gd")

const GRID_COLUMNS: int = 4
const GRID_ROWS: int = 3
const TYPED_EVENT_GRID: int = 2
const TOWER_GRID: int = 3
const FINAL_ROOMS: Array[int] = [
	STS.RoomType.REST, STS.RoomType.EVENT, STS.RoomType.ELITE, STS.RoomType.BOSS,
]

# 旧分支地图校验使用的固定层。
const BOSS_COL: int = 3
const TREASURE_ROW: int = 8
const PRE_BOSS_REST_ROW: int = 14
const NO_ELITE_REST_MAX_ROW: int = 4
const NO_REST_BEFORE_CAMP_ROW: int = 13


## 每排都有普通战的路线和另一个房型。最南排提供最后一次补给机会。
static func generate_tower_floor(
	floor_number: int,
	ascension: int,
	rng: SpireRng,
	spawn_burning_elite: bool = false,
	available_stories: Variant = null
) -> Array[MapNodeData]:
	var nodes: Array[MapNodeData] = []
	if floor_number < 1 or floor_number > TowerFloors.COUNT:
		return nodes
	var map_rng: SpireRng = rng if rng != null else SpireRng.new(floor_number * 1009 + ascension * 31)
	var feature_rooms: Array[int] = [
		STS.RoomType.EVENT, STS.RoomType.EVENT, STS.RoomType.EVENT, STS.RoomType.EVENT, STS.RoomType.EVENT,
		STS.RoomType.REST, STS.RoomType.ELITE, STS.RoomType.ELITE,
	]
	feature_rooms.append(STS.RoomType.ELITE if map_rng.chance(STS.get_elite_spawn_multiplier(ascension) - 1.0) else STS.RoomType.REST)
	map_rng.shuffle_array(feature_rooms)
	# 末排固定补给机会，首排的可选侧门避开精英。
	var first_kind: int = _take_first_row_room(feature_rooms)
	feature_rooms.push_front(first_kind)
	feature_rooms.append(STS.RoomType.REST)
	var required_events: Array[String] = ["trade", "narrative"]
	var event_types: Array[String] = _draw_event_types(map_rng, 5, required_events)
	# Story assignment has its own stream so room topology and combat rolls stay stable.
	var story_rng := SpireRng.new(SpireRng.derive_seed(map_rng.seed_value, "story%02d" % floor_number))
	var stories: Array = FloorStories.story_ids(floor_number) if available_stories == null else available_stories
	var story_event_id: String = "" if stories.is_empty() else story_rng.pick(stories)
	var elites: Array[MapNodeData] = []
	for row: int in TowerFloors.ROWS:
		var feature_col: int = map_rng.randi_range(0, TowerFloors.COLUMNS - 1)
		for col: int in TowerFloors.COLUMNS:
			var kind: int = feature_rooms[row] if col == feature_col else STS.RoomType.MONSTER
			var room := MapNodeData.new(col, row, kind)
			if row == 0 and col != feature_col:
				room.is_grid_entrance = true
				room.room_grid_version = TOWER_GRID
			if kind == STS.RoomType.EVENT:
				room.event_subtype = event_types.pop_back()
				if room.event_subtype == "narrative":
					room.story_event_id = story_event_id
			elif kind == STS.RoomType.ELITE:
				elites.append(room)
			nodes.append(room)
	if spawn_burning_elite:
		var burning: MapNodeData = map_rng.pick(elites) as MapNodeData
		burning.is_burning_elite = true
	for col: int in TowerFloors.COLUMNS:
		nodes.append(MapNodeData.new(col, TowerFloors.ROWS, STS.RoomType.BOSS))
	return nodes


static func generate_act_map(
	act: int,
	ascension: int,
	rng: SpireRng,
	spawn_burning_elite: bool = false
) -> Array[MapNodeData]:
	var nodes: Array[MapNodeData] = []
	if act >= 4:
		for row: int in FINAL_ROOMS.size():
			nodes.append(MapNodeData.new(0, row, FINAL_ROOMS[row]))
		nodes[0].is_grid_entrance = true
		nodes[0].room_grid_version = TYPED_EVENT_GRID
		nodes[1].event_subtype = "trade"
		return nodes

	var map_rng: SpireRng = rng if rng != null else SpireRng.new(act * 1009 + ascension * 31)
	# 从北侧一角进入，玩家可以蛇形走完整层，也可以从任意列直接向南。
	var entry_col: int = 0 if map_rng.chance(0.5) else GRID_COLUMNS - 1
	var side_col: int = 1 if entry_col == 0 else GRID_COLUMNS - 2
	var entrance: Vector2i = Vector2i(entry_col, 0)
	var room_pool: Array[int] = [
		STS.RoomType.REST, STS.RoomType.REST, STS.RoomType.ELITE,
		STS.RoomType.EVENT, STS.RoomType.EVENT, STS.RoomType.EVENT,
	]
	var extra_elite_chance: float = STS.get_elite_spawn_multiplier(ascension) - 1.0
	if map_rng.chance(extra_elite_chance):
		room_pool.append(STS.RoomType.ELITE)
	while room_pool.size() < GRID_ROWS * GRID_COLUMNS - 1:
		room_pool.append(STS.RoomType.MONSTER)
	map_rng.shuffle_array(room_pool)

	# 首场战斗结束后，两条路线应给出不同的选择。
	var side_type: int = _take_first_row_room(room_pool)
	var south_index: int = room_pool.find_custom(func(kind: int) -> bool: return kind != side_type)
	var south_type: int = room_pool.pop_at(south_index)
	var event_types: Array[String] = _draw_event_types(map_rng, 3)
	var elites: Array[MapNodeData] = []
	for row: int in GRID_ROWS:
		for col: int in GRID_COLUMNS:
			var pos: Vector2i = Vector2i(col, row)
			var kind: int
			if pos == entrance:
				kind = STS.RoomType.MONSTER
			elif pos == Vector2i(side_col, 0):
				kind = side_type
			elif pos == entrance + Vector2i.DOWN:
				kind = south_type
			elif row == 0:
				kind = _take_first_row_room(room_pool)
			else:
				kind = room_pool.pop_back()
			var room: MapNodeData = MapNodeData.new(col, row, kind)
			room.is_grid_entrance = pos == entrance
			if room.is_grid_entrance:
				room.room_grid_version = TYPED_EVENT_GRID
			if kind == STS.RoomType.EVENT:
				room.event_subtype = event_types.pop_back()
			nodes.append(room)
			if kind == STS.RoomType.ELITE:
				elites.append(room)

	if spawn_burning_elite:
		var burning: MapNodeData = map_rng.pick(elites) as MapNodeData
		burning.is_burning_elite = true

	# 南边各入口对应同一场首领战，进入后不能再沿前厅横向移动。
	for col: int in GRID_COLUMNS:
		nodes.append(MapNodeData.new(col, GRID_ROWS, STS.RoomType.BOSS))
	return nodes


static func _take_first_row_room(rooms: Array[int]) -> int:
	var index: int = rooms.find_custom(func(kind: int) -> bool: return kind != STS.RoomType.ELITE)
	return rooms.pop_at(index)


static func _draw_event_types(rng: SpireRng, count: int, required: Array[String] = ["trade"]) -> Array[String]:
	var types: Array[String] = MapNodeData.EVENT_NAMES.keys()
	for subtype: String in required:
		types.erase(subtype)
	rng.shuffle_array(types)
	types.resize(count - required.size())
	types.append_array(required)
	rng.shuffle_array(types)
	return types


## 给旧网格尚未探索的事件补上门牌，保持原有房型及当前事件进度。
## 独立种子不消耗地图、事件或战斗随机流。
static func restore_grid_events(run: RunState) -> void:
	var entrance: MapNodeData = run.get_grid_entrance()
	if entrance == null or entrance.room_grid_version >= TYPED_EVENT_GRID:
		return
	var types: Array[String] = MapNodeData.EVENT_NAMES.keys()
	var missing: Array[MapNodeData] = []
	for room: MapNodeData in run.act_map:
		if room.room_type != STS.RoomType.EVENT:
			continue
		if not room.event_subtype.is_empty():
			types.erase(room.event_subtype)
		elif not room.visited and room.get_pos() != run.current_node_pos:
			missing.append(room)
	if missing.is_empty():
		return
	var rng := SpireRng.new(SpireRng.seed_string_to_int(run.seed_str) + run.act)
	rng.shuffle_array(types)
	for i: int in mini(types.size(), missing.size()):
		missing[i].event_subtype = types[i]


static func _bfs_forward(grid: Dictionary, nodes: Array[MapNodeData]) -> Dictionary:
	var visited: Dictionary = {}
	var queue: Array[Vector2i] = []
	for n: MapNodeData in nodes:
		if n.row == 0:
			var pos: Vector2i = n.get_pos()
			if not visited.has(pos):
				visited[pos] = true
				queue.append(pos)
	var head: int = 0
	while head < queue.size():
		var cur_pos: Vector2i = queue[head]
		head += 1
		if not grid.has(cur_pos):
			continue
		var cur: MapNodeData = grid[cur_pos] as MapNodeData
		for nc: int in cur.next_cols:
			var npos: Vector2i = Vector2i(nc, cur.row + 1)
			if grid.has(npos) and not visited.has(npos):
				visited[npos] = true
				queue.append(npos)
	return visited


static func _bfs_backward(grid: Dictionary, boss_pos: Vector2i) -> Dictionary:
	var visited: Dictionary = {}
	if not grid.has(boss_pos):
		return visited
	var queue: Array[Vector2i] = [boss_pos]
	visited[boss_pos] = true
	var head: int = 0
	while head < queue.size():
		var cur_pos: Vector2i = queue[head]
		head += 1
		if not grid.has(cur_pos):
			continue
		var cur: MapNodeData = grid[cur_pos] as MapNodeData
		for pc: int in cur.prev_cols:
			var ppos: Vector2i = Vector2i(pc, cur.row - 1)
			if grid.has(ppos) and not visited.has(ppos):
				visited[ppos] = true
				queue.append(ppos)
	return visited


static func _validate_room_grid(nodes: Array[MapNodeData], entrance: MapNodeData) -> Dictionary:
	var tower: bool = entrance.room_grid_version >= TOWER_GRID
	var finale: bool = not tower and entrance.room_type == STS.RoomType.REST
	var width: int = TowerFloors.COLUMNS if tower else (1 if finale else GRID_COLUMNS)
	var rows: int = TowerFloors.ROWS if tower else GRID_ROWS
	var errors: Array[String] = []
	var positions: Dictionary = {}
	var entrances: int = 0
	var edges: int = 0
	var elite_count: int = 0
	var burning_count: int = 0
	var typed_events: bool = entrance.room_grid_version >= TYPED_EVENT_GRID
	var event_types: Array[String] = []
	for room: MapNodeData in nodes:
		var pos: Vector2i = room.get_pos()
		if not Rect2i(0, 0, width, rows + 1).has_point(pos) or positions.has(pos):
			errors.append("无效或重复的房间坐标 %s" % str(pos))
		positions[pos] = true
		if room.is_grid_entrance:
			entrances += 1
		if room.room_type == STS.RoomType.ELITE:
			elite_count += 1
		if room.is_burning_elite:
			burning_count += 1
			if room.room_type != STS.RoomType.ELITE:
				errors.append("燃焰标记必须位于精英房间")
		if (room.row == rows) != (room.room_type == STS.RoomType.BOSS):
			errors.append("首领前厅必须位于网格南端")
		if typed_events:
			if room.room_type == STS.RoomType.EVENT:
				if not MapNodeData.EVENT_NAMES.has(room.event_subtype) or event_types.has(room.event_subtype):
					errors.append("未知或重复的事件类型 %s" % room.event_subtype)
				event_types.append(room.event_subtype)
			elif not room.event_subtype.is_empty():
				errors.append("非事件房间带有事件类型")
			if room.room_type in [STS.RoomType.SHOP, STS.RoomType.TREASURE] or (room.row == 0 and room.room_type == STS.RoomType.ELITE):
				errors.append("网格房型或位置有误")
		if finale and room.row >= 0 and room.row < FINAL_ROOMS.size():
			var expected_kind: int = STS.RoomType.SHOP if room.row == 1 and not typed_events else FINAL_ROOMS[room.row]
			if room.room_type != expected_kind:
				errors.append("终幕房型顺序有误")
	if typed_events and not event_types.has("trade"):
		errors.append("缺少交易事件")
	if nodes.size() != width * (rows + 1):
		errors.append("网格房间数量有误")
	if entrances != 1 or entrance.row != 0:
		errors.append("网格必须有一个北侧入口")
	for pos: Vector2i in positions:
		if pos.y == rows:
			continue
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]:
			if positions.has(pos + direction):
				edges += 1
	return {
		"valid": errors.is_empty(), "errors": errors, "node_count": nodes.size(),
		"edge_count": edges, "elite_count": elite_count, "burning_elite_count": burning_count,
	}


## 同时支持存档内的旧分支地图与新房间网格。
static func validate_map(nodes: Array[MapNodeData]) -> Dictionary:
	for room: MapNodeData in nodes:
		if room.is_grid_entrance:
			return _validate_room_grid(nodes, room)
	var errors: Array[String] = []
	var grid: Dictionary = {}
	var boss_node: MapNodeData = null
	var edge_count: int = 0
	var elite_count: int = 0
	var burning_elite_count: int = 0
	var start_cols: Array[int] = []

	if nodes.is_empty():
		errors.append("地图节点为空")
		return {
			"valid": false,
			"errors": errors,
			"node_count": 0,
			"edge_count": 0,
			"elite_count": 0,
			"burning_elite_count": 0,
		}

	for n: MapNodeData in nodes:
		var pos: Vector2i = n.get_pos()
		if grid.has(pos):
			errors.append("重复节点坐标: %s" % str(pos))
		grid[pos] = n
		if n.row == 0 and not start_cols.has(n.col):
			start_cols.append(n.col)
		if n.room_type == STS.RoomType.BOSS:
			boss_node = n
		if n.room_type == STS.RoomType.ELITE:
			elite_count += 1
		if n.is_burning_elite:
			burning_elite_count += 1
			if n.room_type != STS.RoomType.ELITE:
				errors.append("火焰精英标记位于非精英节点: %s" % str(pos))

	if boss_node == null:
		errors.append("缺少 Boss 节点")
		return {
			"valid": false,
			"errors": errors,
			"node_count": nodes.size(),
			"edge_count": 0,
			"elite_count": elite_count,
			"burning_elite_count": burning_elite_count,
		}

	# 边对称性、去重与悬空校验
	for n: MapNodeData in nodes:
		var seen_next: Dictionary = {}
		for nc: int in n.next_cols:
			if seen_next.has(nc):
				errors.append("节点 %s 存在重复出边 -> %d" % [str(n.get_pos()), nc])
			seen_next[nc] = true
			edge_count += 1
			var tpos: Vector2i = Vector2i(nc, n.row + 1)
			if not grid.has(tpos):
				errors.append("节点 %s 指向不存在的目标 %s" % [str(n.get_pos()), str(tpos)])
			else:
				var target: MapNodeData = grid[tpos] as MapNodeData
				if not target.prev_cols.has(n.col):
					errors.append("边 %s -> %s 缺少反向 prev_cols 引用" % [str(n.get_pos()), str(tpos)])
		for pc: int in n.prev_cols:
			var ppos: Vector2i = Vector2i(pc, n.row - 1)
			if not grid.has(ppos):
				errors.append("节点 %s 存在不存在的前驱 %s" % [str(n.get_pos()), str(ppos)])
			else:
				var parent: MapNodeData = grid[ppos] as MapNodeData
				if not parent.next_cols.has(n.col):
					errors.append("反向边 %s <- %s 缺少正向 next_cols 引用" % [str(n.get_pos()), str(ppos)])

	# 双向 BFS 连通性校验：所有节点必须从 row 0 可达且可通往 Boss
	var fwd: Dictionary = _bfs_forward(grid, nodes)
	var bwd: Dictionary = _bfs_backward(grid, boss_node.get_pos())
	for n: MapNodeData in nodes:
		var pos: Vector2i = n.get_pos()
		if not fwd.has(pos):
			errors.append("节点 %s 无法从第 0 层到达" % str(pos))
		if not bwd.has(pos):
			errors.append("节点 %s 无法通往 Boss 节点" % str(pos))

	# 终幕（Act 4）固定线性 4 层校验
	if boss_node.row == STS.ACT4_ROWS:
		if nodes.size() != 4:
			errors.append("终幕地图应恰好包含 4 个节点，当前为 %d" % nodes.size())
		var expected_types: Array[int] = [
			STS.RoomType.REST,
			STS.RoomType.SHOP,
			STS.RoomType.ELITE,
			STS.RoomType.BOSS,
		]
		for r: int in range(4):
			var pos: Vector2i = Vector2i(BOSS_COL, r)
			if not grid.has(pos):
				errors.append("终幕缺少节点 %s" % str(pos))
			else:
				var rn: MapNodeData = grid[pos] as MapNodeData
				if rn.room_type != expected_types[r]:
					errors.append("终幕 row %d 房型错误" % r)
		return {
			"valid": errors.is_empty(),
			"errors": errors,
			"node_count": nodes.size(),
			"edge_count": edge_count,
			"elite_count": elite_count,
			"burning_elite_count": burning_elite_count,
		}

	# 第 1-3 幕专项规则校验
	if start_cols.size() < 2:
		errors.append("第 0 层起点列数不足 2（实际 %d）" % start_cols.size())

	# 边步进与无交叉校验（row 0..13）
	for row: int in range(STS.MAP_ROWS - 1):
		var row_edges: Array[Vector2i] = []
		for col: int in range(STS.MAP_COLS):
			var pos: Vector2i = Vector2i(col, row)
			if not grid.has(pos):
				continue
			var n: MapNodeData = grid[pos] as MapNodeData
			for nc: int in n.next_cols:
				if absi(nc - col) > 1:
					errors.append("边 (%d,%d)->(%d,%d) 步进超过 1" % [col, row, nc, row + 1])
				row_edges.append(Vector2i(col, nc))
		for i: int in range(row_edges.size()):
			for j: int in range(i + 1, row_edges.size()):
				var e1: Vector2i = row_edges[i]
				var e2: Vector2i = row_edges[j]
				if (e1.x - e2.x) * (e1.y - e2.y) < 0:
					errors.append("第 %d 层存在边交叉: %s 与 %s" % [row, str(e1), str(e2)])

	# 房型约束校验
	for n: MapNodeData in nodes:
		if n.row == 0 and n.room_type != STS.RoomType.MONSTER:
			errors.append("row 0 节点 %s 必须为普通怪" % str(n.get_pos()))
		elif n.row == TREASURE_ROW and n.room_type != STS.RoomType.TREASURE:
			errors.append("row 8 节点 %s 必须为宝箱" % str(n.get_pos()))
		elif n.row == PRE_BOSS_REST_ROW and n.room_type != STS.RoomType.REST:
			errors.append("row 14 节点 %s 必须为维修工作台" % str(n.get_pos()))
		elif n.row <= NO_ELITE_REST_MAX_ROW and (n.room_type == STS.RoomType.ELITE or n.room_type == STS.RoomType.REST):
			errors.append("前 5 层节点 %s 不允许为精英或维修工作台" % str(n.get_pos()))
		elif n.row == NO_REST_BEFORE_CAMP_ROW and n.room_type == STS.RoomType.REST:
			errors.append("row 13 节点 %s 不允许为维修工作台" % str(n.get_pos()))

		# 连续同房型禁止（精英/营火/商店）
		if n.room_type == STS.RoomType.ELITE or n.room_type == STS.RoomType.REST or n.room_type == STS.RoomType.SHOP:
			for nc: int in n.next_cols:
				var tpos: Vector2i = Vector2i(nc, n.row + 1)
				if grid.has(tpos) and (grid[tpos] as MapNodeData).room_type == n.room_type:
					errors.append("连续两层出现相同特殊房型: %s -> %s" % [str(n.get_pos()), str(tpos)])

		# 同父节点分叉子节点禁止重复为相同特殊房型（精英/商店/营火/事件）；跳过固定全营火的 row 14
		if n.row < PRE_BOSS_REST_ROW - 1 and n.next_cols.size() >= 2:
			var special_seen: Dictionary = {}
			for nc: int in n.next_cols:
				var cpos: Vector2i = Vector2i(nc, n.row + 1)
				if not grid.has(cpos):
					continue
				var ctype: int = (grid[cpos] as MapNodeData).room_type
				if (
					ctype == STS.RoomType.ELITE
					or ctype == STS.RoomType.SHOP
					or ctype == STS.RoomType.REST
					or ctype == STS.RoomType.EVENT
				):
					if special_seen.has(ctype):
						errors.append("父节点 %s 的子节点存在重复特殊房型 %d" % [str(n.get_pos()), ctype])
					special_seen[ctype] = true

	return {
		"valid": errors.is_empty(),
		"errors": errors,
		"node_count": nodes.size(),
		"edge_count": edge_count,
		"elite_count": elite_count,
		"burning_elite_count": burning_elite_count,
	}
