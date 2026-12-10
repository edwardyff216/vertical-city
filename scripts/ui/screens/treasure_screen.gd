extends "res://scripts/ui/screens/room_screen.gd"

func is_room() -> bool:
	return true

func render() -> void:
	page("物资箱", "treasure")
	if not run.current_room_data.has("chest"):
		button("开启物资箱", _open)
	else:
		var chest: Dictionary = run.current_room_data["chest"]
		heading.text = str({"small":"小型物资箱", "medium":"中型物资箱", "large":"大型物资箱"}.get(chest.get("chest_size", ""), "物资箱"))
		var items: Array = chest["items"]
		for item: Dictionary in items:
			if bool(item.get("claimed", false)):
				continue
			var caption := UIHelpers.reward_label_cn(item)
			if item.get("kind") == "sapphire_key":
				caption += "　放弃对应遗物"
			var claim := button(caption, _claim.bind(item, items))
			claim.tooltip_text = UIHelpers.reward_tooltip(item, run)
	button("离开物资箱", finish_room, footer)

func _open() -> void:
	if run.current_room_data.has("chest"):
		return
	var chest := RewardGenerator.generate_chest_rewards(run)
	run.current_room_data["chest"] = chest
	if chest.get("cursed_key_active"):
		var curse: CardDef = run.rng.card.pick(DataRegistry.get_curse_pool()) as CardDef
		if curse != null:
			RunManager.add_card_to_deck(curse.id)
	if chest.get("triggered_matryoshka"):
		RunManager.increment_relic_counter("matryoshka", -1)
	if chest.get("hungry_face_eaten"):
		RunManager.set_relic_counter("nloths_hungry_face", 0)
	RunManager.save_current_run()
	render()

func _claim(item: Dictionary, items: Array) -> void:
	if item.get("claimed"):
		return
	match str(item["kind"]):
		"gold":
			RunManager.modify_gold(int(item["amount"]))
		"relic":
			RunManager.add_relic(str(item["relic_id"]))
		"sapphire_key":
			RunManager.grant_key(STS.KeyType.SAPPHIRE)
	item["claimed"] = true
	for other: Dictionary in items:
		if (item.get("linked_sapphire_key", false) and other["kind"] == "sapphire_key") or (item["kind"] == "sapphire_key" and other.get("linked_sapphire_key", false)):
			other["claimed"] = true
	RunManager.save_current_run()
	await RunManager.resolve_pending_relic_choices()
	render()
