extends "res://scripts/ui/screens/room_screen.gd"

const Locations = preload("res://scripts/data/tower_locations.gd")


func render() -> void:
	var id: String = str(run.travel.get("interruption", ""))
	var incident: Dictionary = Locations.TRANSIT_EVENTS.get(id, {})
	var place: Dictionary = Locations.PLACES.get(run.travel.get("destination", ""), {})
	page(str(incident.get("title", "途中停留")), "event")
	if not incident.is_empty():
		paragraph(str(incident.speaker), body, ThemeFactory.TEXT_GOLD)
		paragraph(str(incident.line))
	var next: String = str(place.get("name", "目的地"))
	paragraph("目的地　" + next, body, ThemeFactory.TEXT_MUTED)
	var resume: Button = button("继续前往", _resume, footer)
	resume.name = "ResumeTravel"
	resume.custom_minimum_size.x = 180
	resume.grab_focus()


func _resume() -> void:
	if busy:
		return
	busy = true
	var id: String = str(run.travel.get("interruption", ""))
	var handled: Dictionary = run.travel.get("handled_transits", {})
	handled[id] = true
	run.travel["handled_transits"] = handled
	run.travel.erase("interruption")
	RunManager.save_current_run()
	route("map")
