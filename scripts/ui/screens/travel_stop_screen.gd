extends Control

const Locations = preload("res://scripts/data/tower_locations.gd")
const TravelDialogue = preload("res://scripts/ui/screens/travel_dialogue.gd")
const PumpStation = preload("res://assets/backgrounds/battle/lower/diesel_pump_station/battle_plate.png")

var _run: RunState
var _busy: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = ThemeFactory.get_global_theme()
	_run = RunManager.run
	var incident: Dictionary = Locations.TRANSIT_EVENTS[str(_run.travel.interruption)]
	var place: Dictionary = Locations.PLACES[str(_run.travel.destination)]
	var backdrop := TextureRect.new()
	backdrop.texture = PumpStation
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dialogue := TravelDialogue.new()
	add_child(dialogue)
	dialogue.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dialogue.present(_run, "worker", str(incident.speaker), str(incident.title), str(incident.line), Color("839996"))
	var resume: Button = dialogue.action("ResumeTravel", "继续前往 · " + str(place.name), _resume)
	resume.grab_focus()


func _resume() -> void:
	if _busy:
		return
	_busy = true
	var id: String = str(_run.travel.interruption)
	var handled: Dictionary = _run.travel.get("handled_transits", {})
	handled[id] = true
	_run.travel["handled_transits"] = handled
	_run.travel.erase("interruption")
	_run.travel.route["stage"] = "onward"
	_run.travel.route["progress"] = 0.0
	_run.travel.route.erase("stop_elapsed")
	RunManager.save_current_run()
	EventBus.screen_change_requested.emit("map", {})
