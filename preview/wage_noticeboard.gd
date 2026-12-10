extends "res://preview/isolated_run.gd"

func open_preview() -> void:
	open_notice(self)


static func open_notice(main: Control) -> void:
	var run := RunManager.start_new_run(STS.CharacterClass.IRONCLAD, 0, "PUMP16", false)
	var target: MapNodeData = approach_story_room(run, "wage_noticeboard")
	if target == null:
		return
	run.hp -= 8
	main.call("show_screen", "map")
	EventBus.map_node_selected.emit(target.get_pos())
