extends SceneTree
## godot --headless --path . -s res://preview/export_narrative.gd -- /absolute/path/seed.json
## Generates the backend text tables from the same registry the player sees.

const Floors = preload("res://scripts/data/tower_floors.gd")
const Catalog = preload("res://scripts/data/floor_event_catalog.gd")
const Opening = preload("res://scripts/data/neow_data.gd")


func _init() -> void:
	call_deferred("_export")


func _export() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("Supply one seed.json output path after --")
		quit(2)
		return
	var registry: Node = root.get_node("DataRegistry")
	var catalog_data := {"floors": [], "events": [Opening.opening_contract()], "cards": {}, "relics": {}, "injections": {}, "floorOpenings": {}, "bossDialogues": {}}
	for number: int in range(1, Floors.COUNT + 1):
		catalog_data.floors.append(Floors.state_at(number))
		var floor_data := Floors.by_number(number)
		var lines := [{"speakerTag": "NARRATOR", "text": floor_data.opening_cn}]
		if floor_data.has("radio_cn"):
			lines.append({"speakerTag": "SISYPHUS", "text": floor_data.radio_cn})
		catalog_data.floorOpenings[floor_data.id] = {"lines": lines, "report": floor_data.report}
		for id: String in Catalog.story_ids(number):
			var event: EventDef = registry.get_event(id)
			catalog_data.events.append(event.to_text_contract())
	for encounter: Dictionary in registry.encounters.values():
		if not encounter.has("tower_floor") or not encounter.has("dialogue_cn"):
			continue
		var lines := [{"speakerTag": "NARRATOR", "text": encounter.dialogue_cn}]
		for voice: Dictionary in encounter.get("voices", []):
			lines.append({"speakerTag": voice.speakerTag, "text": voice.text_cn})
		var opening := {"floorId": "F%02d" % int(encounter.tower_floor), "title": encounter.name_cn, "lines": lines}
		if encounter.has("receipt"):
			opening["receipt"] = encounter.receipt
		catalog_data.bossDialogues[encounter.id] = opening
	for card: CardDef in registry.cards.values():
		catalog_data.cards[card.id] = card.to_text_contract()
	for relic: RelicDef in registry.relics.values():
		catalog_data.relics[relic.id] = {"name": relic.name_cn, "effectText": relic.description_cn, "flavorText": relic.flavor_cn}
	for dose: PotionDef in registry.potions.values():
		catalog_data.injections[dose.id] = {"name": dose.name_cn, "effectText": dose.get_formatted_description(false), "flavorText": dose.flavor_cn}
	var output := FileAccess.open(args[0], FileAccess.WRITE)
	if output == null:
		printerr("Could not open %s: %s" % [args[0], error_string(FileAccess.get_open_error())])
		quit(1)
		return
	var ok := output.store_string(JSON.stringify(catalog_data, "\t", true) + "\n")
	output.close()
	quit(0 if ok else 1)
