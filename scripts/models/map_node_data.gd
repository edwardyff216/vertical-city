class_name MapNodeData
extends RefCounted
## 房间坐标与类型。旧版分支地图用 next_cols / prev_cols 保存道路。

const EVENT_NAMES: Dictionary[String, String] = {
	"trade": "交易", "experiment": "实验", "wager": "赌注",
	"reforge": "重铸", "challenge": "挑战", "graft": "嫁接",
	"narrative": "见闻",
}
const ROOM_NAMES: Dictionary[int, String] = {
	STS.RoomType.MONSTER: "普通战斗", STS.RoomType.ELITE: "精英战斗",
	STS.RoomType.REST: "补给", STS.RoomType.EVENT: "事件",
	STS.RoomType.SHOP: "拾荒黑市", STS.RoomType.TREASURE: "物资箱",
	STS.RoomType.BOSS: "首领前厅", STS.RoomType.NEOW: "起始房",
}

var col: int = 0
var row: int = 0
var room_type: int = STS.RoomType.MONSTER
var event_subtype: String = ""
## 剧情门在地图生成时锁定的具体见闻；普通见闻仍可从当层的池中抽取。
var story_event_id: String = ""
# Only the entrance stores the format for the entire floor.
var room_grid_version: int = 0
var next_cols: PackedInt32Array = PackedInt32Array()
var prev_cols: PackedInt32Array = PackedInt32Array()
var is_burning_elite: bool = false
## 隐藏网格的唯一北侧入口；旧地图没有此标记。
var is_grid_entrance: bool = false
var visited: bool = false
## 视觉抖动偏移（用于手绘感地图排布，确定性持久化）。
var jitter_offset: Vector2 = Vector2.ZERO


func _init(p_col: int = 0, p_row: int = 0, p_room_type: int = STS.RoomType.MONSTER) -> void:
	col = p_col
	row = p_row
	room_type = p_room_type


func get_pos() -> Vector2i:
	return Vector2i(col, row)


func get_room_label() -> String:
	if room_type == STS.RoomType.EVENT and EVENT_NAMES.has(event_subtype):
		return "事件·" + EVENT_NAMES[event_subtype]
	if is_burning_elite:
		return "特勤精英"
	return ROOM_NAMES.get(room_type, "未知")


func has_next(target_col: int) -> bool:
	return next_cols.has(target_col)


func add_next(target_col: int) -> void:
	if not next_cols.has(target_col):
		next_cols.append(target_col)


func add_prev(source_col: int) -> void:
	if not prev_cols.has(source_col):
		prev_cols.append(source_col)


func to_dict() -> Dictionary:
	var n_arr: Array = []
	for c: int in next_cols:
		n_arr.append(c)
	var p_arr: Array = []
	for c: int in prev_cols:
		p_arr.append(c)
	return {
		"col": col,
		"row": row,
		"room_type": room_type,
		"event_subtype": event_subtype,
		"story_event_id": story_event_id,
		"room_grid_version": room_grid_version,
		"next_cols": n_arr,
		"prev_cols": p_arr,
		"is_burning_elite": is_burning_elite,
		"is_grid_entrance": is_grid_entrance,
		"visited": visited,
		"jx": jitter_offset.x,
		"jy": jitter_offset.y,
	}


static func from_dict(d: Dictionary) -> MapNodeData:
	var node: MapNodeData = MapNodeData.new(
		int(d.get("col", 0)),
		int(d.get("row", 0)),
		int(d.get("room_type", STS.RoomType.MONSTER))
	)
	var raw_next: Variant = d.get("next_cols", [])
	if raw_next is Array:
		var next_packed: PackedInt32Array = PackedInt32Array()
		for item: Variant in raw_next as Array:
			next_packed.append(int(item))
		node.next_cols = next_packed
	var raw_prev: Variant = d.get("prev_cols", [])
	if raw_prev is Array:
		var prev_packed: PackedInt32Array = PackedInt32Array()
		for item: Variant in raw_prev as Array:
			prev_packed.append(int(item))
		node.prev_cols = prev_packed
	node.is_burning_elite = bool(d.get("is_burning_elite", false))
	node.is_grid_entrance = bool(d.get("is_grid_entrance", false))
	node.room_grid_version = int(d.get("room_grid_version", 0))
	var subtype: String = str(d.get("event_subtype", ""))
	if node.room_type == STS.RoomType.EVENT and EVENT_NAMES.has(subtype):
		node.event_subtype = subtype
		if subtype == "narrative":
			node.story_event_id = str(d.get("story_event_id", ""))
	node.visited = bool(d.get("visited", false))
	node.jitter_offset = Vector2(float(d.get("jx", 0.0)), float(d.get("jy", 0.0)))
	return node
