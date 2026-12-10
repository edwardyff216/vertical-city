extends "res://scripts/ui/screens/event_effects.gd"

var event_def: EventDef

func is_room() -> bool:
	return true

func render() -> void:
	var room := run.current_room_data
	if not room.has("event_id"):
		var id := str(params.get("event_id", ""))
		if id.is_empty() and run.is_tower_campaign():
			var pool: Array[EventDef] = DataRegistry.get_eligible_events(run.act, run.event_pool_floor(), run.gold, run.get_hp_ratio(), run.relics, run.seen_events, false, false, run.tower_floor, true, run.flags.get("storyFlags", {}))
			if not pool.is_empty():
				id = (run.rng.event.pick(pool) as EventDef).id
		elif id.is_empty():
			var shrine := run.rng.event.chance_percent(25)
			var pool: Array[EventDef] = DataRegistry.get_eligible_events(run.act, run.event_pool_floor(), run.gold, run.get_hp_ratio(), run.relics, run.seen_events, shrine, not shrine, run.get_story_floor(), false, run.flags.get("storyFlags", {}))
			if pool.is_empty():
				pool = DataRegistry.get_eligible_events(run.act, run.event_pool_floor(), run.gold, run.get_hp_ratio(), run.relics, run.seen_events, false, false, run.get_story_floor(), false, run.flags.get("storyFlags", {}))
			if not pool.is_empty():
				id = (run.rng.event.pick(pool) as EventDef).id
		room["event_id"] = id
		if not id.is_empty() and not run.seen_events.has(id):
			run.seen_events.append(id)
		RunManager.save_current_run()
	event_def = DataRegistry.get_event(str(room["event_id"]))
	if event_def == null:
		open_reading_page("停用的检修走廊", {"text_cn": "你掀开帘布。过道尽头的值班室已经断电，只有出口的铜闩还带着手温。"})
		reader.add_option("继续前进", "离开", finish_room)
		reader.finish_page()
		return
	var page_id := str(room.get("event_page", event_def.start_page))
	var current: Dictionary = event_def.pages.get(page_id, {})
	var intro: Dictionary = event_def.pages[event_def.start_page]
	# A revisited loop can have a new offer, but an interruption is heard only once.
	var view: Dictionary = current.duplicate(false)
	if (room.get("spoken_pages", []) as Array).has(page_id):
		var spoken: Array = view.get("voices", [])
		view["voices"] = spoken.filter(func(line: Dictionary) -> bool: return line.speakerTag == "NARRATOR")
	elif not run.has_live_radio():
		var voices: Array = view.get("voices", [])
		view["voices"] = voices.filter(func(line: Dictionary) -> bool: return line.get("speakerTag") != "SISYPHUS")
	view["text_cn"] = current.get("text_cn", event_def.description_cn)
	open_reading_page(event_def.name_cn, view, intro)
	body = reader.choices
	var available := false
	for option: Dictionary in current.get("options", []):
		if not run.has_story_flags(option.get("requiresFlags", [])):
			continue
		var enabled := eligible(option)
		available = available or enabled
		var hint := option_hint(option)
		reader.add_option(str(option["label_cn"]), hint, _pick.bind(option), enabled, str(option.get("disabled_reason_cn", "条件未满足")))
	if not available:
		reader.add_option("离开", "离开", finish_room)
	reader.finish_page()

func _pick(option: Dictionary) -> void:
	if busy or not run.has_story_flags(option.get("requiresFlags", [])) or not eligible(option):
		return
	busy = true
	var room := run.current_room_data
	var page_id := str(room.get("event_page", event_def.start_page))
	var current: Dictionary = event_def.pages.get(page_id, {})
	if not (current.get("voices", []) as Array).is_empty():
		var spoken: Array = room.get("spoken_pages", [])
		if not spoken.has(page_id):
			spoken.append(page_id)
			room["spoken_pages"] = spoken
	await apply_option(option)
	if run.hp <= 0:
		return
	run.add_story_flags(option.get("storyFlags", []))
	if not encounter.is_empty():
		encounter["event_combat"] = true
		run.current_room_data["event_page"] = str(encounter.get("post_page", "leave"))
		route("combat", encounter)
		return
	var next: String = forced_page if not forced_page.is_empty() else str(option.get("next_page", "leave"))
	if next == "leave" or next.is_empty():
		finish_room()
	else:
		run.current_room_data["event_page"] = next
		RunManager.save_current_run()
		await RunManager.resolve_pending_relic_choices()
		busy = false
		render()
