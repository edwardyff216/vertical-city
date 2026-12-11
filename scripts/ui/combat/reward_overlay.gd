class_name RewardOverlay
extends Control
## 同一份 items 数据随认领更新，回到存档时可恢复剩余奖励。

var _rewards: Dictionary = {}
var _list := VBoxContainer.new()
var _pending_item: Dictionary = {}
var _request_id: String = ""
var _left: bool = false


func setup(params: Dictionary) -> void:
	_rewards = params.get("rewards", params)
	if is_node_ready():
		_refresh()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = ThemeFactory.get_global_theme()
	var bg := BgRenderer.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var run: RunState = UIHelpers.get_run_manager().get("run")
	bg.set_scene_mode(run.act if run else 1, "treasure")
	bg.set_dim(0.3)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	center.offset_top = 110
	var panel := PanelContainer.new()
	center.add_child(panel)
	panel.add_theme_stylebox_override("panel", ThemeFactory.create_panel_style(ThemeFactory.BG_PANEL, ThemeFactory.BORDER_GOLD, 2, 12, 9, 46, 32))
	panel.custom_minimum_size.x = 660
	panel.add_child(_list)
	_list.add_theme_constant_override("separation", 12)
	UIHelpers.get_event_bus().connect("card_choice_resolved", _on_choice)
	_refresh()


func _refresh() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var title := Label.new()
	ThemeFactory.apply_title_label(title, 40)
	title.text = "战斗奖励"
	match str(_rewards.get("resolution", "")):
		"negotiation": title.text = "交涉放行"
		"mixed": title.text = "交战后放行"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list.add_child(title)
	if int(_rewards.get("san_change", 0)) != 0:
		var san := Label.new()
		san.text = "SAN %+d" % int(_rewards.san_change)
		san.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_list.add_child(san)
	var items: Array = _rewards.get("items", [])
	var run: RunState = UIHelpers.get_run_manager().get("run")
	var has_open_reward: bool = false
	for item: Dictionary in items:
		if bool(item.get("claimed", false)):
			continue
		has_open_reward = true
		var btn := Button.new()
		if str(item.get("kind", "")) == "gold":
			btn.name = "ClaimGold"
		btn.text = UIHelpers.reward_label_cn(item)
		btn.tooltip_text = UIHelpers.reward_tooltip(item, run)
		btn.custom_minimum_size.y = 60
		ThemeFactory.apply_styled_button(btn)
		_list.add_child(btn)
		btn.pressed.connect(_claim.bind(item))
		if str(item.get("kind", "")) == "card" and bool(_rewards.get("can_singing_bowl", false)):
			var bowl := Button.new()
			bowl.text = "%s · 放弃这组卡牌，最大生命 +2" % DataRegistry.get_relic("singing_bowl").name_cn
			ThemeFactory.apply_styled_button(bowl, "ghost")
			_list.add_child(bowl)
			bowl.pressed.connect(_bowl.bind(item))
	if not has_open_reward:
		_leave.call_deferred()
		return
	var next := Button.new()
	next.text = "继续前进"
	ThemeFactory.apply_styled_button(next, "gold", 24)
	_list.add_child(next)
	next.pressed.connect(_leave)


func _claim(item: Dictionary) -> void:
	if _left or bool(item.get("claimed", false)) or not _request_id.is_empty():
		return
	var rm: Node = UIHelpers.get_run_manager()
	match str(item.get("kind", "")):
		"gold", "stolen_gold":
			rm.call("modify_gold", int(item.get("amount", 0)))
		"relic":
			rm.call("add_relic", str(item.get("relic_id", "")))
		"potion":
			if int(rm.call("add_potion", str(item.get("potion_id", "")))) < 0:
				UIHelpers.get_event_bus().toast_requested.emit("针剂槽已满或无法收取针剂", ThemeFactory.TEXT_RED)
				return
		"emerald_key", "sapphire_key":
			rm.call("grant_key", int(item.get("key_type", STS.KeyType.EMERALD)))
		"card":
			var cards: Array[CardInstance] = []
			for raw: Variant in item.get("cards", []):
				if raw is CardInstance:
					cards.append(raw)
				elif raw is Dictionary:
					cards.append(CardInstance.from_dict(raw))
			if cards.is_empty():
				return
			_pending_item = item
			_request_id = "reward_%d" % get_instance_id()
			UIHelpers.get_event_bus().card_choice_requested.emit({
				"request_id": _request_id, "title_cn": "选择一张牌加入牌组", "cards": cards,
				"action_type": "discover", "min_select": 1, "max_select": 1, "can_cancel": true})
			return
		_:
			return
	_mark_claimed(item)


func _on_choice(id: String, selected: Array) -> void:
	if _request_id.is_empty() or id != _request_id:
		return
	var item: Dictionary = _pending_item
	_request_id = ""
	_pending_item = {}
	if not selected.is_empty() and selected[0] is CardInstance:
		UIHelpers.get_run_manager().call("add_card_to_deck", selected[0])
		_mark_claimed(item)


func _bowl(item: Dictionary) -> void:
	if _left or bool(item.get("claimed", false)) or not _request_id.is_empty():
		return
	UIHelpers.get_run_manager().call("increase_max_hp", 2)
	_mark_claimed(item)


func _mark_claimed(item: Dictionary) -> void:
	item["claimed"] = true
	UIHelpers.get_run_manager().call("save_current_run")
	UIHelpers.get_run_manager().call("resolve_pending_relic_choices")
	UIHelpers.emit_sfx("button_click")
	_refresh()


func _leave() -> void:
	if not is_inside_tree() or _left or not _request_id.is_empty():
		return
	_left = true
	await UIHelpers.get_run_manager().call("resolve_pending_relic_choices")
	if not is_inside_tree():
		return
	var run: RunState = UIHelpers.get_run_manager().get("run")
	var kind: int = int(_rewards.get("room_type", run.current_room_type if run else STS.RoomType.MONSTER))
	UIHelpers.get_event_bus().room_completed.emit(kind, {})
