extends "res://scripts/ui/screens/event_effects.gd"

const ElementCards = preload("res://scripts/data/element_cards.gd")
const HideoutPlan = preload("res://scripts/ui/screens/hideout_plan.gd")

var viewing_blueprints: bool = false


func is_room() -> bool:
	return true

func render() -> void:
	if run.uses_typed_rooms() and not run.flags.has("card_style"):
		_open_radio("工作台配装", NeowData.WORKBENCH_CN, NeowData.KIT_VOICE_CN)
		for id: String in ElementCards.STYLES:
			var kit: Dictionary = ElementCards.STYLES[id]
			var names := PackedStringArray()
			for cid: String in kit.cards:
				names.append(DataRegistry.get_card(cid).name_cn)
			var pick: Button = reader.add_option(str(kit.name), str(kit.description).trim_suffix("。"), _choose_style.bind(id))
			pick.tooltip_text = "%s · 终结技「%s」；本次行动锁定" % ["、".join(names), DataRegistry.get_card(kit.ultimate).name_cn]
		reader.finish_page()
		return
	_prepare_offers()
	var archive: Dictionary = GameSettings.recovery_archive
	if run.uses_typed_rooms() and archive.get("issued_id", "") == RunManager.expedition_id():
		_redeem.call_deferred(str(archive.issued_blueprint))
		return
	var keys: Array[String] = []
	if run.uses_typed_rooms():
		for key: String in archive.get("blueprints", []):
			if not (key.begins_with("relic:") and run.has_relic(key.trim_prefix("relic:"))) and not GameSettings.blueprint_name(key).is_empty():
				keys.append(key)
	if viewing_blueprints:
		_open_radio("蓝图配给", "你掀开工作台的夹板。纸上是你带回地面的零件，旁边一列空格，留着下次领用时画押。", "上回的图纸边角都卷了，还认得出尺寸。你要领图上的那件，就把配给单翻过去，背面朝上。")
		var credits: int = int(archive.get("credits", 0))
		for key: String in keys:
			var title: String = GameSettings.blueprint_name(key)
			reader.add_option("按蓝图领取「%s」。" % title, "代替本次配给 / 回收费 %d 点，余额 %d" % [GameSettings.BLUEPRINT_COST, credits],
				_redeem.bind(key), credits >= GameSettings.BLUEPRINT_COST)
		reader.add_option("放下夹板，重看四张配给单。", "", _show_blueprints.bind(false))
	else:
		if run.current_room_data.get("event_id", "") == NeowData.OPENING.eventId:
			open_reading_page(NeowData.OPENING.title, {"lines": NeowData.OPENING.lines}, {}, "event", "F00  /  塔底藏身处")
			reader.stage.add_child(HideoutPlan.new())
		else:
			var greeting: String = str(run.current_room_data.get("greeting", ""))
			if not NeowData.GREETINGS_CN.has(greeting):
				greeting = NeowData.GREETINGS_CN[0]
			_open_radio("无线电配给", NeowData.SUPPLY_CN, greeting)
		for opt: Dictionary in run.current_room_data["blessings"]:
			var copy: Dictionary = _offer_text(opt)
			reader.add_option(copy.action, copy.detail, _pick.bind(opt))
		if not keys.is_empty():
			button("查看回收蓝图", _show_blueprints.bind(true), reader.choices)
	reader.finish_page()


func _open_radio(title: String, narration: String, message: String) -> void:
	open_reading_page(title, {
		"text_cn": narration,
		"voices": [{"speakerTag": "SISYPHUS", "text_cn": message}],
	}, {}, "event", "F00  /  塔底藏身处")
	reader.stage.add_child(HideoutPlan.new())


func _prepare_offers() -> void:
	var room: Dictionary = run.current_room_data
	if not room.has("blessings"):
		if run.is_tower_campaign():
			var opening := NeowData.opening_contract()
			room["event_id"] = opening.eventId
			room["blessings"] = opening.choices
		else:
			room["blessings"] = NeowData.generate_blessings(run.character_class, run.max_hp, run.hp, run.rng.neow, true, run.uses_runner_cards())
			room["greeting"] = NeowData.pick_greeting(run.rng.neow)
		RunManager.save_current_run()
	elif room["blessings"].size() == 2:
		# Older openings kept two committed offers. Add the missing trade-off and exchange
		# using a cloned stream so revisiting this room cannot change any future rolls.
		var old_rng := SpireRng.from_dict(run.rng.neow.to_dict())
		var four := NeowData.generate_blessings(run.character_class, run.max_hp, run.hp, old_rng, true, run.uses_runner_cards())
		room["blessings"].append_array(four.slice(2))
		RunManager.save_current_run()


func _show_blueprints(open: bool) -> void:
	viewing_blueprints = open
	render()


func _choose_style(id: String) -> void:
	if busy or run.flags.has("card_style") or not ElementCards.STYLES.has(id):
		return
	var kit: Dictionary = ElementCards.STYLES[id]
	run.flags["card_style"] = id
	run.flags["locked_card_uids"] = []
	for cid: String in kit.cards + [kit.ultimate]:
		var card: CardInstance = RunManager.add_card_to_deck(cid, 0, false)
		run.flags["locked_card_uids"].append(str(card.uid))
	RunManager.save_current_run()
	render()


func _redeem(key: String) -> void:
	if busy or not GameSettings.issue_blueprint(RunManager.expedition_id(), key):
		return
	busy = true
	if key.begins_with("card:"):
		RunManager.add_card_to_deck(key.trim_prefix("card:"))
	else:
		RunManager.add_relic(key.trim_prefix("relic:"))
	run.neow_bonus = key
	run.current_room_data["complete_after_pickup"] = true
	RunManager.save_current_run()
	finish_room()


## 存档保存了实际配给和代价。显示时按原 ID 读取文案，保留当时已经算好的数值。
func _offer_text(offer: Dictionary) -> Dictionary:
	if offer.has("outcomeTag"):
		return {"action": offer.label, "detail": offer.outcomeTag}
	var ids: PackedStringArray = str(offer["id"]).split("__")
	var details := PackedStringArray()
	var action: String = "签收配给。"
	for id: String in ids:
		var raw: Dictionary = DataRegistry.get_neow_option(id)
		if not raw.has("description_cn"):
			return {"action": action, "detail": str(offer.get("description_cn", ""))}
		if raw.has("action_cn"):
			action = str(raw.action_cn)
		var detail: String = raw.description_cn
		for template: Dictionary in raw.get("effects", []):
			if template.get("amount") is String:
				for effect: Dictionary in offer["effects"]:
					if effect["op"] == template["op"]:
						detail = detail.replace(str(template.amount), str(effect.amount))
						break
		details.append(detail.trim_suffix("。"))
	return {"action": action, "detail": " / ".join(details)}


func _pick(option: Dictionary) -> void:
	if busy:
		return
	busy = true
	await apply_option(option)
	if run.hp <= 0:
		return
	run.neow_bonus = str(option.get("reward_id", option["id"]))
	run.neow_cost = str(option.get("drawback_id", ""))
	finish_room()
