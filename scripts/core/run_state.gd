class_name RunState
extends RefCounted
## 完整局内持久化状态（支持 100% 确定性 JSON 序列化/反序列化）。

const TowerFloors = preload("res://scripts/data/tower_floors.gd")
const Perception = preload("res://scripts/core/san_presentation.gd")
const TOWER_FINALE_ID: String = "f12_finale"

var save_version: int = STS.SAVE_VERSION
var seed_str: String = ""
var character_class: int = STS.CharacterClass.IRONCLAD
var ascension: int = 0

## 新战役的 act 为阶级分区。旧存档保留原幕制，tower_floor 为 0。
var act: int = 1
var tower_floor: int = 0
## 全局房间计数，用于随机流和计分。
var floor_num: int = 0
var floor_play_seconds: float = 0.0

var hp: int = 80
var max_hp: int = 80
var san: int = 0
var gold: int = STS.BASE_GOLD

## 药水栏（定长等于 potion_slots，空槽为 ""）。
var potion_slots: int = STS.BASE_POTION_SLOTS
var potions: Array[String] = []

## 遗物列表与遗物计数器（relic_id -> int）。
var relics: Array[String] = []
var relic_counters: Dictionary = {}

## 主牌组（CardInstance 列表）。
var master_deck: Array[CardInstance] = []
var card_remove_count: int = 0

## 三把终幕钥匙。
var has_ruby_key: bool = false
var has_emerald_key: bool = false
var has_sapphire_key: bool = false

## 当前幕的房间，包括首领入口。
var act_map: Array[MapNodeData] = []
## 当前所在节点坐标；Vector2i(-1, -1) 表示位于幕首（尚未选择 row 0）。
var current_node_pos: Vector2i = Vector2i(-1, -1)
var visited_nodes: Array[Vector2i] = []

## Boss 与池追踪（A20 第三幕双 Boss）。
var boss_id: String = ""
var second_boss_id: String = ""
var defeated_first_a20_boss: bool = false
var boss_pool_used: Array[String] = []

var seen_relics: Array[String] = []
var seen_events: Array[String] = []
var recent_monsters: Array[String] = []
var recent_elites: Array[String] = []
var monster_fights_in_act: int = 0

## 1:1 稀有度保底偏移（-5 .. +40）。
var card_rarity_offset: int = STS.CARD_RARITY_OFFSET_MIN
## 1:1 药水掉落概率（初始 40，掉落 -10，未掉落 +10，范围 0..100）。
var potion_chance: int = STS.BASE_POTION_CHANCE

## 1:1 未知房间（?）概率追踪器。
var event_monster_chance: float = 0.10
var event_shop_chance: float = 0.03
var event_treasure_chance: float = 0.02

## 当前房间状态。
var current_room_type: int = STS.RoomType.NEOW
var current_room_data: Dictionary = {}
var locations: Dictionary = {}
var open_location_id: String = ""
var travel: Dictionary = {}
var room_completed: bool = false
var is_burning_elite: bool = false

## 涅奥祝福与本局杂项标志（如商店折扣、已触发特殊机制等）。
var neow_bonus: String = ""
var neow_cost: String = ""
var flags: Dictionary = {}

## 本局统计与计分数据。
var stats: Dictionary = {}

## 1:1 独立确定性随机流套件。
var rng: RunRngSuite = null


func _init() -> void:
	rng = RunRngSuite.new("")
	seed_str = rng.seed_str
	stats = create_default_stats()
	_sync_potion_slot_array()


func uses_chassis_cards() -> bool:
	return bool(flags.get("chassis_cards", false))


## Set before the first room. All four parts must match their slot.
func set_runner_loadout(parts: Dictionary) -> bool:
	const Catalog = preload("res://scripts/data/runner_01_cards.gd")
	if not uses_runner_cards() or character_class != STS.CharacterClass.IRONCLAD or floor_num != 0:
		return false
	if parts.size() != Catalog.SLOTS.size():
		return false
	for slot: String in Catalog.SLOTS:
		var id: String = str(parts.get(slot, ""))
		if Catalog.part_name(id).is_empty() or not id.ends_with("_" + slot):
			return false
	flags["runner_loadout"] = parts.duplicate()
	return true


func uses_runner_cards() -> bool:
	return uses_chassis_cards() and int(flags.get("runner_edition", 0)) >= 2


static func create_default_stats() -> Dictionary:
	return {
		"enemies_killed": 0,
		"elites_killed": 0,
		"elites_killed_by_act": {"1": 0, "2": 0, "3": 0, "4": 0},
		"bosses_killed": 0,
		"perfect_elites": 0,
		"perfect_bosses": 0,
		"total_damage_dealt": 0,
		"total_damage_taken": 0,
		"total_turns": 0,
		"total_gold_gained": 0,
		"cards_played": 0,
		"potions_used": 0,
		"mystery_rooms_visited": 0,
		"campfire_rests": 0,
		"campfire_upgrades": 0,
		"card_choices": [],
		"damage_taken_log": [],
		"path_taken": [],
		"max_single_hit": 0,
		"play_time_sec": 0.0,
		"killed_by": "",
		"victory": false,
		"heart_defeated": false,
		"started_at_unix": int(Time.get_unix_time_from_system()),
	}


func _sync_potion_slot_array() -> void:
	var target_len: int = maxi(0, potion_slots)
	while potions.size() < target_len:
		potions.append("")
	while potions.size() > target_len:
		potions.pop_back()


func reset_event_chances() -> void:
	event_monster_chance = 0.10
	event_shop_chance = 0.03
	event_treasure_chance = 0.02


func has_relic(relic_id: String) -> bool:
	return relics.has(relic_id)


func get_relic_counter(relic_id: String, default_val: int = -1) -> int:
	if relic_counters.has(relic_id):
		return int(relic_counters.get(relic_id, default_val))
	return default_val


func set_relic_counter(relic_id: String, value: int) -> void:
	relic_counters[relic_id] = value


func get_first_empty_potion_slot() -> int:
	_sync_potion_slot_array()
	for i: int in range(potions.size()):
		if potions[i].is_empty():
			return i
	return -1


func has_empty_potion_slot() -> bool:
	return get_first_empty_potion_slot() != -1


func get_potion_count() -> int:
	var count: int = 0
	for pid: String in potions:
		if not pid.is_empty():
			count += 1
	return count


func has_all_keys() -> bool:
	return has_ruby_key and has_emerald_key and has_sapphire_key


func get_hp_ratio() -> float:
	if max_hp <= 0:
		return 0.0
	return clampf(float(hp) / float(max_hp), 0.0, 1.0)


func get_card_by_uid(card_uid: int) -> CardInstance:
	for card: CardInstance in master_deck:
		if card.uid == card_uid:
			return card
	return null


func get_card_remove_cost() -> int:
	if has_relic("smiling_mask"):
		return STS.SMILING_MASK_REMOVE_COST
	var cost: int = STS.BASE_CARD_REMOVE_COST + card_remove_count * STS.CARD_REMOVE_COST_STEP
	if has_relic("membership_card"):
		cost = int(floor(float(cost) * 0.5))
	if has_relic("the_courier"):
		cost = int(floor(float(cost) * 0.8))
	return maxi(0, cost)


func get_map_node(pos: Vector2i) -> MapNodeData:
	for node: MapNodeData in act_map:
		if node.col == pos.x and node.row == pos.y:
			return node
	return null


func get_map_row(row: int) -> Array[MapNodeData]:
	var result: Array[MapNodeData] = []
	for node: MapNodeData in act_map:
		if node.row == row:
			result.append(node)
	return result


func get_boss_node() -> MapNodeData:
	for node: MapNodeData in act_map:
		if node.room_type == STS.RoomType.BOSS:
			return node
	return null


func get_grid_entrance() -> MapNodeData:
	for node: MapNodeData in act_map:
		if node.is_grid_entrance:
			return node
	return null


func is_room_grid() -> bool:
	return get_grid_entrance() != null


func uses_typed_rooms() -> bool:
	var entrance: MapNodeData = get_grid_entrance()
	return entrance != null and entrance.room_grid_version >= MapGenerator.TYPED_EVENT_GRID


func can_advance_act() -> bool:
	if is_tower_campaign():
		return tower_floor < TowerFloors.COUNT
	return act < 3 or (act == 3 and has_all_keys())


func is_tower_campaign() -> bool:
	return tower_floor > 0


func is_midpoint_boss() -> bool:
	return tower_floor == TowerFloors.last_floor_of_act(2) if is_tower_campaign() else act == 2


func has_live_radio() -> bool:
	return act < 3 and not flags.get("imprint_released", false) and int(current_room_data.get("midpoint_page", 0)) < 1


## 原事件的房间号门槛按其在三幕中的位置计算。
func event_pool_floor() -> int:
	if is_tower_campaign():
		return (act - 1) * 17 + clampi(visited_nodes.size(), 1, 16)
	return floor_num


func get_story_floor() -> int:
	if (not is_tower_campaign() or tower_floor == 1) and act == 1 and current_room_type == STS.RoomType.NEOW and current_node_pos == Vector2i(-1, -1) and not room_completed:
		return 0
	if is_midpoint_boss() and int(current_room_data.get("midpoint_page", 0)) >= 2:
		return 0
	if is_tower_campaign():
		return tower_floor
	# 旧路线把一个分区放在一张地图内，最终层单独使用旧第四幕。
	if act >= 4:
		return TowerFloors.COUNT
	var first: int = TowerFloors.last_floor_of_act(act - 1) + 1
	var last: int = mini(TowerFloors.last_floor_of_act(act), TowerFloors.COUNT - 1)
	if is_room_grid():
		return clampi(first + current_node_pos.y, first, last)
	var progress: float = clampf(float(current_node_pos.y) / STS.BOSS_ROW, 0.0, 1.0)
	return mini(last, first + floori(progress * (last - first + 1)))


func narrative_floor_state() -> Dictionary:
	var cleared := current_room_data.has("departure_pending") or current_room_data.has("boss_relic_pending")
	if current_room_type == STS.RoomType.BOSS and current_room_data.has("rewards"):
		cleared = true
	return TowerFloors.state_at(tower_floor, current_node_pos.y, cleared)


func has_story_flags(required: Array) -> bool:
	var known: Dictionary = flags.get("storyFlags", {})
	for key: String in required:
		if not known.get(key, false):
			return false
	return true


func add_story_flags(keys: Array) -> void:
	if keys.is_empty():
		return
	var known: Dictionary = flags.get("storyFlags", {})
	for key: String in keys:
		known[key] = true
	flags["storyFlags"] = known


func get_location_name_cn() -> String:
	var floor_id: int = get_story_floor()
	if floor_id == 0:
		return "F00 · 塔底藏身处"
	var floor_data: Dictionary = TowerFloors.by_number(floor_id)
	return "%s · %s" % [floor_data.id, floor_data.name_cn]


func get_station_report_cn() -> String:
	var floor_id: int = get_story_floor()
	if floor_id == 0:
		return "你听见工作台上有气泡擦过送话筒。" if has_live_radio() else "你拨回原来的刻度，井底只有缆绳绷紧的声音。"
	return TowerFloors.by_number(floor_id).report


func get_available_next_nodes() -> Array[MapNodeData]:
	var result: Array[MapNodeData] = []
	if act_map.is_empty():
		return result
	var entrance: MapNodeData = get_grid_entrance()
	if entrance != null:
		if current_node_pos.y < 0:
			result.append(entrance)
			return result
		var current: MapNodeData = get_map_node(current_node_pos)
		if current == null or current.room_type == STS.RoomType.BOSS:
			return result
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]:
			var neighbor: MapNodeData = get_map_node(current_node_pos + direction)
			if neighbor != null and not neighbor.visited:
				result.append(neighbor)
		return result
	if current_node_pos.y < 0:
		return get_map_row(0)
	var cur: MapNodeData = get_map_node(current_node_pos)
	if cur == null:
		return result
	# 飞翼靴（wing_boots）：计数器 > 0 时允许跳至下一行任意节点
	var wing_charges: int = get_relic_counter("wing_boots", 0) if has_relic("wing_boots") else 0
	var next_row: int = current_node_pos.y + 1
	if wing_charges > 0 and next_row < STS.BOSS_ROW and act < 4:
		var row_nodes: Array[MapNodeData] = get_map_row(next_row)
		if not row_nodes.is_empty():
			return row_nodes
	for next_col: int in cur.next_cols:
		var target: MapNodeData = get_map_node(Vector2i(next_col, next_row))
		if target != null:
			result.append(target)
	return result


func location_record(id: String) -> Dictionary:
	if id.is_empty():
		return {}
	if not locations.has(id):
		locations[id] = {}
	return locations[id]


func is_wing_boots_jump(target_pos: Vector2i) -> bool:
	if is_room_grid() or current_node_pos.y < 0 or target_pos.y != current_node_pos.y + 1:
		return false
	var cur: MapNodeData = get_map_node(current_node_pos)
	if cur == null:
		return false
	return not cur.has_next(target_pos.x)


func to_dict() -> Dictionary:
	var deck_arr: Array = []
	for card: CardInstance in master_deck:
		deck_arr.append(card.to_dict())

	var map_arr: Array = []
	for node: MapNodeData in act_map:
		map_arr.append(node.to_dict())

	var visited_arr: Array = []
	for pos: Vector2i in visited_nodes:
		visited_arr.append([pos.x, pos.y])

	var potions_arr: Array = []
	for p: String in potions:
		potions_arr.append(p)

	var relics_arr: Array = []
	for r: String in relics:
		relics_arr.append(r)

	var boss_used_arr: Array = []
	for b: String in boss_pool_used:
		boss_used_arr.append(b)

	var seen_relics_arr: Array = []
	for sr: String in seen_relics:
		seen_relics_arr.append(sr)

	var seen_events_arr: Array = []
	for se: String in seen_events:
		seen_events_arr.append(se)

	var recent_m_arr: Array = []
	for rm: String in recent_monsters:
		recent_m_arr.append(rm)

	var recent_e_arr: Array = []
	for re: String in recent_elites:
		recent_e_arr.append(re)

	return {
		"save_version": save_version,
		"seed_str": seed_str,
		"character_class": character_class,
		"ascension": ascension,
		"act": act,
		"tower_floor": tower_floor,
		"floor_play_seconds": floor_play_seconds,
		"floor_num": floor_num,
		"location_name_cn": get_location_name_cn(),
		"hp": hp,
		"max_hp": max_hp,
		"san": san,
		"gold": gold,
		"potion_slots": potion_slots,
		"potions": potions_arr,
		"relics": relics_arr,
		"relic_counters": relic_counters.duplicate(true),
		"master_deck": deck_arr,
		"card_remove_count": card_remove_count,
		"has_ruby_key": has_ruby_key,
		"has_emerald_key": has_emerald_key,
		"has_sapphire_key": has_sapphire_key,
		"act_map": map_arr,
		"current_node_pos": [current_node_pos.x, current_node_pos.y],
		"visited_nodes": visited_arr,
		"boss_id": boss_id,
		"second_boss_id": second_boss_id,
		"defeated_first_a20_boss": defeated_first_a20_boss,
		"boss_pool_used": boss_used_arr,
		"seen_relics": seen_relics_arr,
		"seen_events": seen_events_arr,
		"recent_monsters": recent_m_arr,
		"recent_elites": recent_e_arr,
		"monster_fights_in_act": monster_fights_in_act,
		"card_rarity_offset": card_rarity_offset,
		"potion_chance": potion_chance,
		"event_monster_chance": event_monster_chance,
		"event_shop_chance": event_shop_chance,
		"event_treasure_chance": event_treasure_chance,
		"current_room_type": current_room_type,
		"current_room_data": current_room_data.duplicate(true),
		"locations": locations.duplicate(true),
		"open_location_id": open_location_id,
		"travel": travel.duplicate(true),
		"room_completed": room_completed,
		"is_burning_elite": is_burning_elite,
		"neow_bonus": neow_bonus,
		"neow_cost": neow_cost,
		"flags": flags.duplicate(true),
		"stats": stats.duplicate(true),
		"rng": rng.to_dict() if rng != null else {},
	}


static func from_dict(d: Dictionary) -> RunState:
	var rs: RunState = RunState.new()
	rs.save_version = int(d.get("save_version", STS.SAVE_VERSION))
	rs.seed_str = str(d.get("seed_str", d.get("seed", "")))
	rs.character_class = int(d.get("character_class", STS.CharacterClass.IRONCLAD))
	rs.ascension = clampi(int(d.get("ascension", 0)), 0, STS.MAX_ASCENSION)
	rs.act = clampi(int(d.get("act", 1)), 1, 4)
	rs.tower_floor = clampi(int(d.get("tower_floor", 0)), 0, TowerFloors.COUNT)
	if rs.is_tower_campaign():
		rs.act = TowerFloors.act_for(rs.tower_floor)
	rs.floor_play_seconds = maxf(0.0, float(d.get("floor_play_seconds", 0)))
	rs.floor_num = maxi(0, int(d.get("floor_num", 0)))
	rs.max_hp = maxi(1, int(d.get("max_hp", 80)))
	rs.hp = clampi(int(d.get("hp", rs.max_hp)), 0, rs.max_hp)
	rs.san = clampi(int(d.get("san", Perception.initial_for(rs.character_class))), 0, 100)
	rs.gold = maxi(0, int(d.get("gold", STS.BASE_GOLD)))
	rs.potion_slots = maxi(0, int(d.get("potion_slots", STS.BASE_POTION_SLOTS)))

	rs.potions = _to_string_array(d.get("potions", []))
	rs._sync_potion_slot_array()
	rs.relics = _to_string_array(d.get("relics", []))

	rs.relic_counters = {}
	var raw_rc: Variant = d.get("relic_counters", {})
	if raw_rc is Dictionary:
		var rc_dict: Dictionary = raw_rc as Dictionary
		for k: Variant in rc_dict.keys():
			rs.relic_counters[str(k)] = int(rc_dict[k])

	rs.master_deck = []
	var max_uid: int = 0
	var raw_deck: Variant = d.get("master_deck", [])
	if raw_deck is Array:
		for item: Variant in raw_deck as Array:
			if item is Dictionary:
				var ci: CardInstance = CardInstance.from_dict(item as Dictionary)
				rs.master_deck.append(ci)
				if ci.uid > max_uid:
					max_uid = ci.uid
	CardInstance.sync_next_uid(max_uid + 1)

	rs.card_remove_count = maxi(0, int(d.get("card_remove_count", 0)))
	rs.has_ruby_key = bool(d.get("has_ruby_key", false))
	rs.has_emerald_key = bool(d.get("has_emerald_key", false))
	rs.has_sapphire_key = bool(d.get("has_sapphire_key", false))

	rs.act_map = []
	var raw_map: Variant = d.get("act_map", [])
	if raw_map is Array:
		for item: Variant in raw_map as Array:
			if item is Dictionary:
				rs.act_map.append(MapNodeData.from_dict(item as Dictionary))
			elif item is Array:
				for sub: Variant in item as Array:
					if sub is Dictionary:
						rs.act_map.append(MapNodeData.from_dict(sub as Dictionary))

	var raw_pos: Variant = d.get("current_node_pos", [-1, -1])
	if raw_pos is Array:
		var pa: Array = raw_pos as Array
		if pa.size() >= 2:
			rs.current_node_pos = Vector2i(int(pa[0]), int(pa[1]))

	rs.visited_nodes = []
	var raw_visited: Variant = d.get("visited_nodes", [])
	if raw_visited is Array:
		for item: Variant in raw_visited as Array:
			if item is Array:
				var va: Array = item as Array
				if va.size() >= 2:
					rs.visited_nodes.append(Vector2i(int(va[0]), int(va[1])))

	rs.boss_id = str(d.get("boss_id", ""))
	rs.second_boss_id = str(d.get("second_boss_id", ""))
	rs.defeated_first_a20_boss = bool(d.get("defeated_first_a20_boss", false))
	rs.boss_pool_used = _to_string_array(d.get("boss_pool_used", []))
	rs.seen_relics = _to_string_array(d.get("seen_relics", []))
	rs.seen_events = _to_string_array(d.get("seen_events", []))
	rs.recent_monsters = _to_string_array(d.get("recent_monsters", []))
	rs.recent_elites = _to_string_array(d.get("recent_elites", []))
	rs.monster_fights_in_act = maxi(0, int(d.get("monster_fights_in_act", 0)))

	rs.card_rarity_offset = clampi(
		int(d.get("card_rarity_offset", STS.CARD_RARITY_OFFSET_MIN)),
		STS.CARD_RARITY_OFFSET_MIN,
		STS.CARD_RARITY_OFFSET_MAX
	)
	rs.potion_chance = clampi(int(d.get("potion_chance", STS.BASE_POTION_CHANCE)), 0, 100)

	rs.event_monster_chance = float(d.get("event_monster_chance", 0.10))
	rs.event_shop_chance = float(d.get("event_shop_chance", 0.03))
	rs.event_treasure_chance = float(d.get("event_treasure_chance", 0.02))

	rs.current_room_type = int(d.get("current_room_type", STS.RoomType.NEOW))
	var raw_room_data: Variant = d.get("current_room_data", {})
	rs.current_room_data = (raw_room_data as Dictionary).duplicate(true) if raw_room_data is Dictionary else {}
	var raw_locations: Variant = d.get("locations", {})
	if raw_locations is Dictionary:
		for id: Variant in raw_locations:
			if raw_locations[id] is Dictionary:
				rs.locations[str(id)] = raw_locations[id].duplicate(true)
	rs.open_location_id = str(d.get("open_location_id", ""))
	var raw_travel: Variant = d.get("travel", {})
	if raw_travel is Dictionary:
		rs.travel = raw_travel.duplicate(true)
	rs.room_completed = bool(d.get("room_completed", false))
	rs.is_burning_elite = bool(d.get("is_burning_elite", false))

	rs.neow_bonus = str(d.get("neow_bonus", ""))
	rs.neow_cost = str(d.get("neow_cost", ""))

	var raw_flags: Variant = d.get("flags", {})
	rs.flags = (raw_flags as Dictionary).duplicate(true) if raw_flags is Dictionary else {}

	var merged_stats: Dictionary = create_default_stats()
	var raw_stats: Variant = d.get("stats", {})
	if raw_stats is Dictionary:
		merged_stats.merge((raw_stats as Dictionary).duplicate(true), true)
	rs.stats = merged_stats

	var raw_rng: Variant = d.get("rng", {})
	if raw_rng is Dictionary and not (raw_rng as Dictionary).is_empty():
		rs.rng = RunRngSuite.from_dict(raw_rng as Dictionary)
	else:
		rs.rng = RunRngSuite.new(rs.seed_str)
	if rs.seed_str.is_empty():
		rs.seed_str = rs.rng.seed_str
	MapGenerator.restore_grid_events(rs)
	return rs


static func _to_string_array(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	if raw is Array:
		for item: Variant in raw as Array:
			out.append(str(item))
	elif raw is PackedStringArray:
		for s: String in raw as PackedStringArray:
			out.append(s)
	return out
