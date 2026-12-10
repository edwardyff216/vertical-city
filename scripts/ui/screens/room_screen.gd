extends Control
## Common parchment panel, scrolling content, and card picker for noncombat rooms.

const NarrativeReader = preload("res://scripts/ui/screens/narrative_event_reader.gd")

var reader: NarrativeReader
var params: Dictionary = {}
var run: RunState
var backdrop: BgRenderer
var heading: Label
var body: VBoxContainer
var footer: HBoxContainer
var scroll: ScrollContainer
var panel: PanelContainer
var busy: bool = false

func setup(data: Dictionary = {}) -> void:
	params = data

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ThemeFactory.get_global_theme()
	run = RunManager.run
	backdrop = BgRenderer.new()
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ThemeFactory.create_panel_style(Color("181c22ed"), ThemeFactory.BORDER_GOLD, 2, 10, 8, 32, 24))
	add_child(panel)
	panel.anchor_left = 0.43
	panel.anchor_top = 0.20
	panel.anchor_right = 0.92
	panel.anchor_bottom = 0.91
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 16)
	panel.add_child(stack)
	heading = Label.new()
	ThemeFactory.apply_title_label(heading, 42)
	stack.add_child(heading)
	stack.add_child(HSeparator.new())
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroll.add_child(body)
	footer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	stack.add_child(footer)
	if run != null and run.current_room_data.get("complete_after_pickup", false) and is_room():
		finish_room.call_deferred()
	else:
		render()

func is_room() -> bool:
	return false

func render() -> void:
	pass

func open_reading_page(title: String, page_data: Dictionary, source: Dictionary = {}, mode: String = "event", location_cn: String = "") -> NarrativeReader:
	panel.hide()
	heading.text = title
	backdrop.set_scene_mode(run.act, mode)
	backdrop.anchor_left = -0.365
	backdrop.visible = not source.has("notice_cn")
	var location: String = location_cn if not location_cn.is_empty() else str(source.get("location_cn", run.get_location_name_cn()))
	if reader == null:
		reader = NarrativeReader.new()
		reader.name = "NarrativeEvent"
		add_child(reader)
		reader.build(title, location, source)
	else:
		reader.show()
		reader.set_header(title, location)
	reader.show_page(page_data)
	return reader


func page(title: String, mode: String, wide: bool = false) -> void:
	if reader != null:
		reader.hide()
	panel.show()
	backdrop.show()
	heading.text = title
	backdrop.set_scene_mode(run.act if run != null else 1, mode)
	panel.anchor_left = 0.10 if wide else 0.43
	# Keep the focal point of the painted room visible next to the choices.
	backdrop.anchor_left = -0.46 if not wide else 0.0
	clear_controls(body)
	clear_controls(footer)

func clear_controls(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func paragraph(value: String, parent: Control = null, tint: Color = ThemeFactory.TEXT_CREAM) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", tint)
	(parent if parent != null else body).add_child(label)
	return label

func button(value: String, action: Callable, parent: Control = null, enabled: bool = true) -> Button:
	var btn := Button.new()
	btn.text = value
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.custom_minimum_size = Vector2(130, 56)
	btn.disabled = not enabled
	ThemeFactory.apply_styled_button(btn, "primary", 23)
	(parent if parent != null else body).add_child(btn)
	btn.pressed.connect(action)
	return btn

func route(screen: String, data: Dictionary = {}) -> void:
	EventBus.screen_change_requested.emit(screen, data)

func finish_room() -> void:
	if run == null:
		return
	if run.flags.has("relic_pickup_choices"):
		run.current_room_data["complete_after_pickup"] = true
		RunManager.save_current_run()
		await RunManager.resolve_pending_relic_choices()
	run.current_room_data.erase("complete_after_pickup")
	run.room_completed = true
	RunManager.save_current_run()
	EventBus.room_completed.emit(run.current_room_type, {})
	route("map")

func choose(cards: Array, action: String, title: String, count: int = 1, cancel: bool = false) -> Array:
	var required := mini(count, cards.size())
	if required < 1:
		return []
	var request_id := "room_%s_%d_%d" % [action, get_instance_id(), Time.get_ticks_usec()]
	EventBus.card_choice_requested.emit.call_deferred({
		"request_id": request_id, "title_cn": title, "action_type": action,
		"cards": cards, "min_select": required, "max_select": required,
		"can_cancel": cancel, "show_upgrade_preview": action == "upgrade",
	})
	while is_inside_tree():
		var response: Array = await EventBus.card_choice_resolved
		if str(response[0]) == request_id:
			return response[1] as Array
	return []
