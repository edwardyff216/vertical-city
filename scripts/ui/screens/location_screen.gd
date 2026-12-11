extends Control

const Locations = preload("res://scripts/data/tower_locations.gd")
const LocalActor = preload("res://scripts/ui/screens/location_actor.gd")
const TravelDialogue = preload("res://scripts/ui/screens/travel_dialogue.gd")
const PumpStation = preload("res://assets/backgrounds/battle/lower/diesel_pump_station/battle_plate.png")

var location_id: String
var run: RunState
var busy: bool = false
var _scene := Control.new()
var _dialogue: Control
var _keyboard_hint: bool = false


func setup(params: Dictionary) -> void:
	location_id = str(params["location_id"])


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = ThemeFactory.get_global_theme()
	run = RunManager.run
	var art := TextureRect.new()
	art.texture = PumpStation
	art.mouse_filter = MOUSE_FILTER_IGNORE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.modulate = Color("b6b6b6") if location_id == Locations.PATROL else Color("a79786")
	add_child(art)
	art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_scene)
	_scene.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build_scene()
	var record: Dictionary = run.location_record(location_id)
	var available: Array = Locations.PLACES[location_id].actors
	var speaker: String = str(record.get("speaker", available[0] if record.get("spoken", false) else ""))
	var outcome: String = str(record.get("outcome", ""))
	if available.has(speaker) and (outcome.is_empty() or (outcome != "physical" and record.has("dialogue_page"))):
		_show_dialogue(speaker)


func _build_scene() -> void:
	var place: Dictionary = Locations.PLACES[location_id]
	var title := Label.new()
	title.text = str(place.name)
	title.mouse_filter = MOUSE_FILTER_IGNORE
	title.position = Vector2(40, 135)
	title.add_theme_stylebox_override("normal", ThemeFactory.create_panel_style(
		Color("142328ed"), Color("778c80"), 1, 3, 0, 17, 7))
	ThemeFactory.apply_title_label(title, 34, Color("e5e6d3"))
	_scene.add_child(title)

	var record: Dictionary = run.location_record(location_id)
	var outcome: String = str(record.get("outcome", ""))
	var actors: Array = place.actors.duplicate()
	if outcome == "physical":
		actors.erase("pump_sentinel")
	var first: Button
	for index: int in actors.size():
		var id: String = str(actors[index])
		var profile: Dictionary = Locations.ACTORS[id]
		var actor := LocalActor.new()
		actor.name = "Speak" if index == 0 else "NPC_" + id
		_scene.add_child(actor)
		_place_actor(actor, index, actors.size())
		actor.present(str(profile.role), _actor_name(id), _actor_tint(id))
		actor.pressed.connect(_speak.bind(id))
		if first == null:
			first = actor

	if not outcome.is_empty():
		var aftermath := Label.new()
		aftermath.mouse_filter = MOUSE_FILTER_IGNORE
		aftermath.text = Locations.outcome_text(outcome)
		aftermath.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		aftermath.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		aftermath.add_theme_font_size_override("font_size", 23)
		_scene.add_child(aftermath)
		aftermath.anchor_left = 0.24
		aftermath.anchor_right = 0.76
		aftermath.anchor_top = 0.81
		aftermath.anchor_bottom = 0.81

	var map := Button.new()
	map.name = "LeaveLocation"
	map.text = "打开地图"
	TravelDialogue.style_scene_action(map, true)
	_scene.add_child(map)
	map.anchor_left = 0.445
	map.anchor_right = 0.555
	map.anchor_top = 0.902
	map.anchor_bottom = 0.947
	map.pressed.connect(_leave)
	(first if first != null else map).grab_focus()


func _place_actor(actor: Control, index: int, count: int) -> void:
	var spacing: float = 0.69 / count
	var center: float = 0.155 + (index + 0.5) * spacing
	var half_width: float = minf(spacing * 0.43, 0.125)
	var depth: float = 0.04 * (index % 2)
	actor.anchor_right = center + half_width
	actor.anchor_bottom = 0.758 - depth
	actor.anchor_left = center - half_width
	actor.anchor_top = 0.24 - depth


func _actor_name(id: String) -> String:
	if id == "pump_sentinel":
		return str(RunState.Perception.patrol_view(run.san).name)
	return str(Locations.ACTORS[id].name)


func _actor_tint(id: String) -> Color:
	return Locations.ACTORS[id].get("tint", RunState.Perception.tint(run.san))


func _show_dialogue(id: String) -> void:
	_clear_dialogue()
	_scene.hide()
	_dialogue = TravelDialogue.new()
	add_child(_dialogue)
	_dialogue.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var place: Dictionary = Locations.PLACES[location_id]
	var profile: Dictionary = Locations.ACTORS[id]
	var record: Dictionary = run.location_record(location_id)
	var outcome: String = str(record.get("outcome", ""))
	var line: String = str(profile.dialogue)
	if bool(record.get("repeat_line", record.get("left", false))):
		line = str(profile.get("revisit", line))
	var intro: bool = id == "pump_sentinel" and outcome.is_empty() and int(record.get("dialogue_page", 0)) == 0
	if intro:
		line = str(RunState.Perception.patrol_view(run.san).line)
	elif not outcome.is_empty():
		line = Locations.outcome_text(outcome)
	_dialogue.present(run, str(profile.role), _actor_name(id), str(place.prompt), line, _actor_tint(id))
	var done: Button = _dialogue.action("LeaveDialogue", "结束交谈", _end_conversation, true)
	var action: Button
	if intro:
		action = _dialogue.action("NextDialogue", "继续", _advance_dialogue.bind(id))
	else:
		match str(profile.get("action", "")):
			"combat":
				if outcome.is_empty() and not run.room_completed:
					action = _dialogue.action("EnterEncounter", "进入遭遇", _fight)
			"inside":
				action = _dialogue.action("EnterInside", "进入内通道", _enter_inside)
	(action if action != null else done).grab_focus()


func _clear_dialogue() -> void:
	if is_instance_valid(_dialogue):
		remove_child(_dialogue)
		_dialogue.queue_free()
		_dialogue = null


func _speak(id: String) -> void:
	var record: Dictionary = run.location_record(location_id)
	var talked: Dictionary = record.get("talked", {})
	record["repeat_line"] = talked.has(id)
	talked[id] = true
	record["talked"] = talked
	record["speaker"] = id
	record["dialogue_page"] = 0
	record["spoken"] = true
	RunManager.save_current_run()
	_show_dialogue(id)


func _advance_dialogue(id: String) -> void:
	run.location_record(location_id)["dialogue_page"] = 1
	RunManager.save_current_run()
	_show_dialogue(id)


func _end_conversation() -> void:
	var record: Dictionary = run.location_record(location_id)
	var id: String = str(record.get("speaker", ""))
	record["speaker"] = ""
	record.erase("dialogue_page")
	RunManager.save_current_run()
	_clear_dialogue()
	_scene.show()
	var available: Array = Locations.PLACES[location_id].actors
	var actor: Control = _scene.get_node_or_null("Speak" if available.find(id) == 0 else "NPC_" + id)
	if is_instance_valid(actor):
		actor.grab_focus()
	else:
		_scene.get_node("LeaveLocation").grab_focus()


func _fight() -> void:
	if busy or run.room_completed:
		return
	busy = true
	var record: Dictionary = run.location_record(location_id)
	record["speaker"] = ""
	record.erase("dialogue_page")
	run.open_location_id = ""
	EventBus.screen_change_requested.emit("combat", {"location_id": location_id})


func _enter_inside() -> void:
	if not Locations.can_travel(run, location_id):
		return
	run.travel["inside"] = true
	_leave()


func _leave() -> void:
	var record: Dictionary = run.location_record(location_id)
	record["left"] = true
	record["speaker"] = ""
	record.erase("dialogue_page")
	run.open_location_id = ""
	RunManager.save_current_run()
	EventBus.screen_change_requested.emit("map", {})


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if is_instance_valid(_dialogue):
		_end_conversation()
	else:
		_leave()


func _input(event: InputEvent) -> void:
	var was_keyboard: bool = _keyboard_hint
	if event is InputEventMouseMotion:
		_keyboard_hint = false
	elif (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed():
		_keyboard_hint = true
	if was_keyboard != _keyboard_hint:
		for child: Node in _scene.get_children():
			if child is LocalActor:
				child.keyboard_hint = _keyboard_hint
				child.refresh_highlight()
