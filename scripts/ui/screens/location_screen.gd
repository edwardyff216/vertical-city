extends "res://scripts/ui/screens/room_screen.gd"

const Locations = preload("res://scripts/data/tower_locations.gd")
const LocalActor = preload("res://scripts/ui/screens/location_actor.gd")
const PumpStation = preload("res://assets/backgrounds/battle/lower/diesel_pump_station/battle_plate.png")

var location_id: String
var _art := TextureRect.new()
var _actors := Control.new()


func render() -> void:
	location_id = str(params.get("location_id", ""))
	var place: Dictionary = Locations.PLACES[location_id]
	var record: Dictionary = run.location_record(location_id)
	var available: Array = place.actors
	var speaker: String = str(record.get("speaker", available[0] if record.get("spoken", false) else ""))
	page(str(place.name), "combat")
	backdrop.hide()
	_build_stage()
	clear_controls(_actors)
	panel.anchor_left = 0.53
	panel.anchor_right = 0.93
	panel.anchor_top = 0.28
	panel.anchor_bottom = 0.79
	var outcome: String = str(record.get("outcome", ""))
	var first_actor: Button
	for index: int in available.size():
		var id: String = str(available[index])
		if id == "pump_sentinel" and outcome == "physical":
			continue
		var actor: Button = _add_actor(id, index, available.size(), speaker)
		if first_actor == null:
			first_actor = actor
	var action: Button
	if not outcome.is_empty() and (speaker.is_empty() or outcome == "physical"):
		paragraph(Locations.outcome_text(outcome))
	elif not available.has(speaker):
		paragraph(str(place.prompt))
	else:
		action = _dialogue(speaker, record, outcome)
		var back_to_scene: Button = button("结束交谈", _end_conversation, footer)
		back_to_scene.name = "LeaveDialogue"
		back_to_scene.custom_minimum_size.x = 165
	var back: Button = button("离开地点", _leave, footer)
	back.name = "LeaveLocation"
	back.custom_minimum_size.x = 165
	if action != null:
		action.grab_focus()
	elif first_actor != null and not available.has(speaker):
		first_actor.grab_focus()
	else:
		back.grab_focus()


func _build_stage() -> void:
	if _art.get_parent() != null:
		return
	add_child(_art)
	move_child(_art, 0)
	_art.texture = PumpStation
	_art.mouse_filter = MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_art.modulate = Color("b6b6b6") if location_id == Locations.PATROL else Color("a79786")
	add_child(_actors)
	move_child(_actors, 1)
	_actors.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_actors.mouse_filter = MOUSE_FILTER_IGNORE


func _add_actor(id: String, index: int, count: int, speaker: String) -> Button:
	var profile: Dictionary = Locations.ACTORS[id]
	var actor := LocalActor.new()
	actor.name = "Speak" if index == 0 else "NPC_" + id
	_actors.add_child(actor)
	_actor_rect(actor, index, count)
	var tint: Color = profile.get("tint", RunState.Perception.tint(run.san))
	var label: String = str(profile.name)
	if profile.role == "patrol":
		label = str(RunState.Perception.patrol_view(run.san).name)
	actor.present(str(profile.role), label, tint, id == speaker)
	actor.pressed.connect(_speak.bind(id))
	return actor


func _actor_rect(actor: Control, index: int, count: int) -> void:
	var width: float = 0.26 if count == 1 else 0.20
	var left: float = 0.12 if count == 1 else 0.066 + index * 0.207
	actor.set_anchor_and_offset(SIDE_RIGHT, left + width, 0)
	actor.set_anchor_and_offset(SIDE_BOTTOM, 0.83, 0)
	actor.set_anchor_and_offset(SIDE_LEFT, left, 0)
	actor.set_anchor_and_offset(SIDE_TOP, 0.29, 0)


func _dialogue(id: String, record: Dictionary, outcome: String) -> Button:
	var profile: Dictionary = Locations.ACTORS[id]
	if id == "pump_sentinel":
		var view: Dictionary = RunState.Perception.patrol_view(run.san)
		var tint: Color = RunState.Perception.tint(run.san)
		panel.add_theme_stylebox_override("panel", ThemeFactory.create_panel_style(
			Color("181c22ed"), tint, 2, 10, 8, 32, 24))
		paragraph(str(view.name), body, tint)
		if not outcome.is_empty():
			paragraph(Locations.outcome_text(outcome))
			return null
		paragraph(str(view.line), body, ThemeFactory.TEXT_MUTED)
	else:
		paragraph(str(profile.name), body, ThemeFactory.TEXT_GOLD)
	var line: String = str(profile.dialogue)
	if bool(record.get("repeat_line", record.get("left", false))):
		line = str(profile.get("revisit", line))
	paragraph(line)
	var action: Button
	match str(profile.get("action", "")):
		"combat":
			if not run.room_completed:
				action = button("进入遭遇", _fight)
				action.name = "EnterEncounter"
		"inside":
			action = button("进入内通道", _enter_inside)
			action.name = "EnterInside"
	return action


func _speak(id: String) -> void:
	var record: Dictionary = run.location_record(location_id)
	if str(record.get("speaker", "")) == id:
		return
	var talked: Dictionary = record.get("talked", {})
	record["repeat_line"] = talked.has(id)
	talked[id] = true
	record["talked"] = talked
	record["speaker"] = id
	record["spoken"] = true
	RunManager.save_current_run()
	render()


func _end_conversation() -> void:
	run.location_record(location_id)["speaker"] = ""
	RunManager.save_current_run()
	render()


func _fight() -> void:
	if busy or run.room_completed:
		return
	busy = true
	run.open_location_id = ""
	route("combat", {"location_id": location_id})


func _enter_inside() -> void:
	if not Locations.can_travel(run, location_id):
		return
	run.travel["inside"] = true
	_leave()


func _leave() -> void:
	var record: Dictionary = run.location_record(location_id)
	record["left"] = true
	record["speaker"] = ""
	run.open_location_id = ""
	RunManager.save_current_run()
	route("map")
