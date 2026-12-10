extends "res://scripts/ui/screens/room_screen.gd"

const RoomEncounters = preload("res://scripts/combat/room_encounters.gd")

func render() -> void:
	var encounter: Dictionary = DataRegistry.get_encounter(run.boss_id)
	var title: String = str(encounter.get("name_cn", "首领"))
	var hint: String = str(encounter.get("hint_cn", RoomEncounters.boss_hint(run.boss_id))) if run.uses_typed_rooms() else ""
	if encounter.has("voices"):
		var opening: Dictionary = {"text_cn": encounter.dialogue_cn, "voices": encounter.voices}
		open_reading_page(title, opening, encounter.get("receipt", {}), "boss", run.get_location_name_cn() + " · 首领前厅")
		if not hint.is_empty():
			paragraph(hint, reader.choices, NarrativeReader.TEXT)
		reader.add_option("进入首领厅", "", _enter)
		reader.finish_page()
		return
	page("首领前厅", "boss")
	backdrop.anchor_left = 0
	panel.anchor_left = 0.55
	panel.anchor_right = 0.87
	panel.anchor_top = 0.29
	panel.anchor_bottom = 0.77
	ThemeFactory.apply_title_label(heading, 28, ThemeFactory.TEXT_MUTED)
	var boss_name: Label = paragraph(title)
	ThemeFactory.apply_title_label(boss_name, 52)
	if not hint.is_empty():
		paragraph(hint)
	if encounter.has("dialogue_cn"):
		paragraph(encounter.dialogue_cn)
	footer.alignment = BoxContainer.ALIGNMENT_BEGIN
	var enter: Button = button("进入首领厅", _enter, footer)
	enter.autowrap_mode = TextServer.AUTOWRAP_OFF
	enter.grab_focus()

	var bosses: Array[EnemyDef] = []
	for enemy_id: String in encounter.get("enemies", []):
		var enemy: EnemyDef = DataRegistry.get_enemy(enemy_id)
		if enemy != null and enemy.category == STS.EnemyCategory.BOSS:
			bosses.append(enemy)
	for index: int in bosses.size():
		var anchor := Control.new()
		anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(anchor)
		anchor.anchor_left = 0.32 + (index - (bosses.size() - 1) * 0.5) * 0.14
		anchor.anchor_top = 0.70
		var portrait := EntitySprite.new()
		portrait.tower_enemy_category = STS.EnemyCategory.BOSS
		portrait.set_sprite(bosses[index].sprite_id, true, 1.55 if bosses.size() == 1 else 1.12)
		anchor.add_child(portrait)


func _enter() -> void:
	if busy:
		return
	busy = true
	route("combat", {"encounter_id": run.boss_id})
