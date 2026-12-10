extends "res://scripts/main.gd"
## The preview shell redirects writes before opening any interactive screen.

func _ready() -> void:
	var scratch := OS.get_temp_dir().path_join("vertical-city-preview-%d" % OS.get_process_id())
	if DirAccess.make_dir_recursive_absolute(scratch) != OK:
		push_error("无法创建事件演示存档目录")
		get_tree().quit(1)
		return
	SaveManager.save_path = scratch.path_join("run.json")
	GameSettings.settings_path = scratch.path_join("settings.json")
	GameSettings.history_path = scratch.path_join("history.json")
	super()
	open_preview()


func open_preview() -> void:
	pass


## 走到已生成的剧情门旁，调用者可通过真实地图入口进入。
static func approach_story_room(run: RunState, event_id: String) -> MapNodeData:
	var target: MapNodeData
	for room: MapNodeData in run.act_map:
		if room.story_event_id == event_id:
			target = room
			break
	if target == null:
		return null
	run.room_completed = true
	while not run.get_available_next_nodes().has(target):
		var pos: Vector2i = run.current_node_pos
		if pos.y < 0:
			pos = run.get_grid_entrance().get_pos()
		elif pos.y < target.row:
			pos += Vector2i.DOWN
		else:
			return null
		if RunManager.enter_map_node(pos, false) == null:
			return null
		run.room_completed = true
	return target
