extends "res://preview/isolated_run.gd"

func open_preview() -> void:
	open_slope(self)


static func open_slope(main: Control) -> void:
	var run := RunManager.start_new_run(STS.CharacterClass.IRONCLAD, 0, "RAMP11", false)
	while run.tower_floor < 6:
		if not RunManager.advance_to_next_act(false):
			return
	var target: MapNodeData = approach_story_room(run, "slope_believer")
	if target == null:
		return
	run.hp = run.max_hp - 12
	main.call("show_screen", "map")
	EventBus.map_node_selected.emit(target.get_pos())
