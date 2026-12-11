class_name TopBar
extends PanelContainer

const INDUSTRIAL = preload("res://scripts/ui/combat/battle_ui_style.gd")
const GridEvents = preload("res://scripts/map/grid_event_rules.gd")
const Locations = preload("res://scripts/data/tower_locations.gd")
const RELICS_PER_PAGE: int = 16

var _regular_panel: StyleBox
var _region_panel: StyleBox
var _regional_view: bool = false
var _controller: Node
var _page: int = 0
var _pending: bool = false
var _row := HBoxContainer.new()
var _rows := VBoxContainer.new()
var _relics := HBoxContainer.new()
var _menu := PopupMenu.new()
var _potion_slot: int = -1
var _potion_id: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	theme = ThemeFactory.get_global_theme()
	add_theme_stylebox_override("panel", ThemeFactory.create_panel_style(
		ThemeFactory.BG_TOP_BAR, ThemeFactory.BORDER_IRON, 1, 0, 4, 24, 4))
	_regular_panel = get_theme_stylebox("panel")
	_region_panel = ThemeFactory.create_panel_style(Color("192329c9"), Color("6c827b"), 1, 0, 0, 22, 8)
	add_child(_rows)
	_rows.add_child(_row)
	_rows.add_child(_relics)
	_row.add_theme_constant_override("separation", 12)
	_relics.add_theme_constant_override("separation", 8)
	add_child(_menu)
	_menu.id_pressed.connect(_potion_action)
	var bus: Node = UIHelpers.get_event_bus()
	for event: String in ["deck_changed", "combat_state_changed", "map_updated"]:
		bus.connect(event, _queue_refresh)
	for event: String in ["run_started", "run_loaded", "act_changed", "floor_changed",
			"relic_added", "relic_removed", "potion_slots_changed", "key_obtained"]:
		bus.connect(event, _queue_refresh.unbind(1))
	for event: String in ["gold_changed", "relic_counter_changed", "potion_added", "potion_removed"]:
		bus.connect(event, _queue_refresh.unbind(2))
	bus.connect("hp_changed", _queue_refresh.unbind(3))
	refresh()


func set_controller(value: Node) -> void:
	_controller = value
	_queue_refresh()


func set_regional_view(value: bool) -> void:
	if _regional_view == value:
		return
	_regional_view = value
	_queue_refresh()
	_fit_height.call_deferred()


func _fit_height() -> void:
	offset_bottom = offset_top + get_combined_minimum_size().y


func _queue_refresh() -> void:
	if not _pending and is_node_ready():
		_pending = true
		refresh.call_deferred()


func refresh() -> void:
	_pending = false
	var run: RunState = UIHelpers.get_run_manager().get("run")
	if _relics.get_parent() != _rows:
		_relics.reparent(_rows)
	for row: HBoxContainer in [_row, _relics]:
		for child in row.get_children():
			row.remove_child(child)
			child.queue_free()
	if run == null:
		return
	if run.flags.has("grid_experiment"):
		var experiment: Dictionary = run.flags["grid_experiment"]
		_label(_relics, "实验·%s  余 %d 场" % [GridEvents.EXPERIMENT_TITLES.get(experiment["rule"], ""), int(experiment["remaining"])], ThemeFactory.TEXT_GOLD)
	if is_instance_valid(_controller):
		var state: CombatState = _controller.get("state")
		if state != null and state.player != null:
			_combat_row(run, state)
			return
	add_theme_stylebox_override("panel", _region_panel if _regional_view else _regular_panel)
	_label(_row, STS.get_character_name_cn(run.character_class), STS.get_character_color(run.character_class))
	var hp: int = run.hp
	var max_hp: int = run.max_hp
	if is_instance_valid(_controller):
		var state: CombatState = _controller.get("state")
		if state != null and state.player != null:
			hp = state.player.hp
			max_hp = state.player.max_hp
	_stat("hp", "%d / %d" % [hp, max_hp])
	_stat("gold", "%d CR" % run.gold)
	if run.uses_runner_cards():
		_label(_row, "SAN %d" % run.san, RunState.Perception.tint(run.san))
	var registry: Node = UIHelpers.get_registry()
	for i: int in run.potions.size():
		var pid: String = run.potions[i]
		var pd: PotionDef = registry.call("get_potion", pid) if not pid.is_empty() else null
		var icon := IconDrawer.new()
		icon.configure("potion", pid, pd.color_primary if pd else ThemeFactory.BORDER_IRON,
			pd.color_secondary if pd else ThemeFactory.TEXT_MUTED, false, 0, 1, pd.bottle_shape if pd else "round")
		var b: Button = _icon_button(_row, icon, pd.name_cn if pd else "空针剂槽")
		if pd:
			_tooltip(b, pd.name_cn, pd.get_formatted_description(run.has_relic("sacred_bark")), pd.flavor_cn, pd.color_primary)
			b.pressed.connect(_show_potion.bind(i, pd, b))
		else:
			b.modulate.a = 0.45
			b.disabled = true
	if _regional_view:
		_relics.reparent(_row)
	var spacer := Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	_row.add_child(spacer)
	for key: int in range(3):
		var owned: bool = [run.has_ruby_key, run.has_emerald_key, run.has_sapphire_key][key]
		var icon := IconDrawer.new()
		var kid: String = ["key_ruby", "key_emerald", "key_sapphire"][key] if owned else "key_slot"
		icon.configure("topbar", kid)
		icon.custom_minimum_size = Vector2(26, 36)
		_row.add_child(icon)
	var position_text: String = "行动进度 %d" % run.floor_num
	if _regional_view:
		position_text = str(run.narrative_floor_state().countdown)
	elif run.get_story_floor() == 0:
		position_text = "工作台"
		if run.act == 2:
			position_text = "门后房间" if int(run.current_room_data.get("midpoint_page", 0)) >= 3 else "防爆门外"
	elif run.is_room_grid():
		position_text = "入口" if run.visited_nodes.is_empty() else "第 %d 间" % run.visited_nodes.size()
		if Locations.uses_region(run) and not bool(run.travel.get("inside", false)):
			var place: Dictionary = Locations.PLACES.get(run.travel.get("position", Locations.LANDING), {})
			position_text = str(place.get("name", position_text))
	if run.is_tower_campaign() and not _regional_view:
		position_text += "  " + str(run.narrative_floor_state().countdown)
	_stat("floor", position_text if _regional_view else "%s · %s" % [run.get_location_name_cn(), position_text])
	_stat("ascension", str(run.ascension))
	_nav("map", "地图", func() -> void: UIHelpers.get_event_bus().map_opened.emit(false))
	_nav("deck", "牌组（%d）" % run.master_deck.size(), func() -> void:
		UIHelpers.get_event_bus().deck_view_requested.emit(STS.CardPile.MASTER, "牌组", run.master_deck))
	_nav("settings", "设置", func() -> void: UIHelpers.get_event_bus().modal_requested.emit("settings", {}))
	var per_page: int = 6 if _regional_view else RELICS_PER_PAGE
	var pages: int = maxi(1, ceili(float(run.relics.size()) / per_page))
	_page = clampi(_page, 0, pages - 1)
	for i: int in range(_page * per_page, mini(run.relics.size(), (_page + 1) * per_page)):
		var r: RelicDef = registry.call("get_relic", run.relics[i])
		if r == null:
			continue
		var icon := IconDrawer.new()
		icon.configure("relic", r.icon_id, UIHelpers.get_relic_tier_color(r.tier))
		var b: Button = _icon_button(_relics, icon, r.name_cn)
		_tooltip(b, r.name_cn, r.description_cn, r.flavor_cn, UIHelpers.get_relic_tier_color(r.tier))
		var counter: int = run.get_relic_counter(r.id)
		if counter >= 0:
			var badge := Label.new()
			b.add_child(badge)
			badge.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
			badge.grow_horizontal = GROW_DIRECTION_BEGIN
			badge.text = str(counter)
			badge.add_theme_font_size_override("font_size", 16)
			badge.add_theme_constant_override("outline_size", 4)
	if pages > 1:
		var next := Button.new()
		next.text = "%d / %d　›" % [_page + 1, pages]
		_relics.add_child(next)
		next.pressed.connect(func() -> void:
			_page = (_page + 1) % pages
			refresh())


func _combat_row(run: RunState, state: CombatState) -> void:
	var panel: StyleBoxFlat = INDUSTRIAL.box(Color(0.035, 0.043, 0.052, 0.94), INDUSTRIAL.RULE, 0)
	panel.border_width_bottom = 1
	panel.content_margin_left = 28
	panel.content_margin_right = 28
	add_theme_stylebox_override("panel", panel)
	var fight: Dictionary = run.current_room_data.get("combat_params", {})
	if fight.has("grid_challenge"):
		var current_rule: String = str(fight["grid_challenge"])
		var progress: String = "回合 %d/4" % state.turn_num if current_rule == "speed" else "已出技能 %d 张" % state.player.skills_played_this_combat
		_label(_relics, "挑战·%s  %s" % [GridEvents.CHALLENGE_TITLES.get(current_rule, ""), progress], ThemeFactory.TEXT_GOLD)
	var identity: String = STS.get_character_name_cn(run.character_class)
	var data := Label.new()
	data.text = "%s  //  HP %d/%d  //  CR %03d  //  %s" % [identity, state.player.hp, state.player.max_hp, run.gold, run.get_location_name_cn()]
	if run.is_tower_campaign():
		data.text += "  //  " + str(run.narrative_floor_state().countdown)
	data.add_theme_font_override("font", INDUSTRIAL.mono())
	data.add_theme_font_size_override("font_size", 23)
	data.add_theme_color_override("font_color", INDUSTRIAL.PAPER)
	data.size_flags_horizontal = SIZE_EXPAND_FILL
	_row.add_child(data)
	if run.uses_runner_cards():
		_label(_row, "SAN %d" % run.san, RunState.Perception.tint(run.san))
	var actions := {
		"map": func(): UIHelpers.get_event_bus().map_opened.emit(false),
		"deck": func(): UIHelpers.get_event_bus().deck_view_requested.emit(STS.CardPile.MASTER, "牌组", run.master_deck),
		"settings": func(): UIHelpers.get_event_bus().modal_requested.emit("settings", {})
	}
	for key: String in actions:
		var nav := Button.new()
		_row.add_child(nav)
		INDUSTRIAL.button(nav)
		nav.add_theme_stylebox_override("normal", INDUSTRIAL.box(Color.TRANSPARENT, Color.TRANSPARENT, 0))
		nav.add_theme_color_override("icon_hover_color", INDUSTRIAL.INK)
		nav.add_theme_color_override("icon_pressed_color", INDUSTRIAL.INK)
		nav.icon = INDUSTRIAL.icon(key)
		nav.add_theme_constant_override("icon_max_width", 25)
		nav.custom_minimum_size = Vector2(49, 42)
		nav.tooltip_text = str({"map":"地图","deck":"牌组","settings":"设置"}[key])
		nav.pressed.connect(actions[key])
	var registry: Node = UIHelpers.get_registry()
	for i: int in run.potions.size():
		var id: String = run.potions[i]
		if id.is_empty():
			continue
		var pd: PotionDef = registry.call("get_potion", id)
		if pd != null:
			var use := Button.new()
			_relics.add_child(use)
			INDUSTRIAL.button(use)
			use.text = pd.name_cn
			use.add_theme_font_size_override("font_size", 15)
			_tooltip(use, pd.name_cn, pd.get_formatted_description(run.has_relic("sacred_bark")), pd.flavor_cn, INDUSTRIAL.PAPER)
			use.pressed.connect(_show_potion.bind(i, pd, use))
	for i: int in range(_page * RELICS_PER_PAGE, mini(run.relics.size(), (_page + 1) * RELICS_PER_PAGE)):
		var relic: RelicDef = registry.call("get_relic", run.relics[i])
		if relic == null:
			continue
		var item := Button.new()
		_relics.add_child(item)
		INDUSTRIAL.button(item)
		var count: int = run.get_relic_counter(relic.id)
		item.text = relic.name_cn + (" %d" % count if count >= 0 else "")
		item.add_theme_font_size_override("font_size", 15)
		_tooltip(item, relic.name_cn, relic.description_cn, relic.flavor_cn, INDUSTRIAL.PAPER)
	if run.relics.size() > RELICS_PER_PAGE:
		var next := Button.new()
		_relics.add_child(next)
		INDUSTRIAL.button(next)
		next.text = "›"
		next.pressed.connect(func():
			_page = (_page + 1) % ceili(float(run.relics.size()) / RELICS_PER_PAGE)
			refresh())


func _stat(icon_id: String, value: String) -> void:
	var icon := IconDrawer.new()
	icon.configure("topbar", icon_id)
	icon.custom_minimum_size = Vector2(32, 38)
	_row.add_child(icon)
	_label(_row, value, ThemeFactory.TEXT_CREAM)


func _label(parent: Control, value: String, tint: Color) -> void:
	var label := Label.new()
	parent.add_child(label)
	label.text = value
	label.add_theme_color_override("font_color", tint)
	label.add_theme_font_size_override("font_size", 19 if _regional_view else 22)


func _icon_button(parent: Control, icon: IconDrawer, hint: String) -> Button:
	var button := Button.new()
	button.flat = true
	button.tooltip_text = hint
	button.custom_minimum_size = Vector2(37, 39) if _regional_view else Vector2(48, 48)
	parent.add_child(button)
	button.add_child(icon)
	icon.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return button


func _tooltip(button: Button, title: String, body: String, flavor: String, tint: Color) -> void:
	button.tooltip_text = ""
	button.mouse_entered.connect(func() -> void:
		UIHelpers.emit_tooltip_multi([{"title": title, "body": body, "flavor": flavor, "accent": tint}], button.global_position + Vector2(0, button.size.y)))
	button.mouse_exited.connect(UIHelpers.emit_tooltip_hide)


func _nav(icon_id: String, hint: String, action: Callable) -> void:
	var icon := IconDrawer.new()
	icon.configure("topbar", icon_id)
	_icon_button(_row, icon, hint).pressed.connect(action)


func _show_potion(slot: int, potion: PotionDef, anchor: Button) -> void:
	UIHelpers.emit_tooltip_hide()
	_potion_slot = slot
	_potion_id = potion.id
	_menu.clear()
	_menu.add_item("使用%s" % potion.name_cn, 0)
	_menu.add_item("丢弃", 1)
	_menu.set_item_disabled(0, not (potion.can_use_in_combat if is_instance_valid(_controller) else potion.can_use_out_of_combat))
	var rect: Rect2i = Rect2i(anchor.get_screen_transform() * Rect2(Vector2.ZERO, anchor.size))
	_menu.position = Vector2i(rect.position.x, rect.end.y)
	_menu.popup()


func _potion_action(action: int) -> void:
	var manager: Node = UIHelpers.get_run_manager()
	var run: RunState = manager.get("run")
	if run == null or _potion_slot < 0 or _potion_slot >= run.potions.size() or run.potions[_potion_slot] != _potion_id:
		return
	if action == 1:
		manager.call("remove_potion", _potion_slot)
	elif is_instance_valid(_controller):
		get_tree().call_group("combat_screen", "select_potion", _potion_slot)
		return
	else:
		PotionExecutor.use_outside_combat(_potion_slot)
		return
	if not is_instance_valid(_controller):
		manager.call("save_current_run")
