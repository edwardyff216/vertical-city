extends Control

const Locations = preload("res://scripts/data/tower_locations.gd")
const Pumpworks = preload("res://assets/backgrounds/travel/f01_pumpworks.png")
const INK := Color("10252c")
const PAPER := Color("e8e4cd")
const ROUTE := Color("99a99a")
const SIGNAL := Color("e9b85e")
const MARKER_SIZE := Vector2(196, 88)

var _run: RunState
var _overlay: bool = false
var _position: String
var _destination: String
var _field := Control.new()
var _name := Label.new()
var _detail := Label.new()
var _state := Label.new()
var _markers: Dictionary = {}


func setup(params: Dictionary) -> void:
	_overlay = not bool(params.get("can_select_next", true))


func _ready() -> void:
	_run = RunManager.run
	_position = str(_run.travel.get("position", Locations.LANDING))
	_destination = str(_run.travel.get("destination", ""))
	var background := ColorRect.new()
	background.color = Color("0e1a1f")
	background.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var heading := Label.new()
	heading.text = "F01　柴油泵站"
	ThemeFactory.apply_title_label(heading, 45, PAPER)
	add_child(heading)
	_place(heading, Vector2(0.055, 0.13), Vector2(0.055, 0.13))
	add_child(_field)
	_place(_field, Vector2(0.055, 0.22), Vector2(0.747, 0.92))
	_field.draw.connect(_draw_site)
	_field.resized.connect(_layout_markers)
	_build_details()
	for id: String in Locations.destinations(_run):
		_add_marker(id)
	_layout_markers()
	_show_info(_position if _destination.is_empty() else _destination)
	if not _overlay and _destination.is_empty() and _markers.has(_position):
		_markers[_position].grab_focus()


func _build_details() -> void:
	var panel := PanelContainer.new()
	add_child(panel)
	_place(panel, Vector2(0.77, 0.22), Vector2(0.95, 0.57))
	panel.add_theme_stylebox_override("panel", ThemeFactory.create_panel_style(
		INK, Color("638582"), 2, 5, 0, 22, 20))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 18)
	panel.add_child(list)
	for element: Label in [_state, _name, _detail]:
		element.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		element.add_theme_font_size_override("font_size", 28 if element == _name else 23)
		element.add_theme_color_override("font_color", PAPER if element != _state else SIGNAL)
		list.add_child(element)
	if _overlay:
		var back := Button.new()
		back.text = "返回地点"
		ThemeFactory.apply_styled_button(back, "primary", 22)
		list.add_child(back)
		back.pressed.connect(func() -> void: EventBus.map_closed.emit())
		back.grab_focus()


func _place(control: Control, start: Vector2, end: Vector2) -> void:
	control.set_anchor_and_offset(SIDE_RIGHT, end.x, 0)
	control.set_anchor_and_offset(SIDE_BOTTOM, end.y, 0)
	control.set_anchor_and_offset(SIDE_LEFT, start.x, 0)
	control.set_anchor_and_offset(SIDE_TOP, start.y, 0)


func _add_marker(id: String) -> void:
	var place: Dictionary = Locations.PLACES[id]
	var current: bool = id == _position
	var accessible: bool = Locations.can_travel(_run, id)
	var marker := Button.new()
	marker.name = "Destination_" + id
	marker.size = MARKER_SIZE
	marker.tooltip_text = str(place.detail) if accessible else str(place.get("locked", "尚未开放"))
	marker.accessibility_name = str(place.name) + " · " + marker.tooltip_text
	marker.disabled = _overlay or not accessible or not _destination.is_empty()
	marker.mouse_default_cursor_shape = CURSOR_POINTING_HAND if not marker.disabled else CURSOR_ARROW
	marker.text = "       " + str(place.name)
	ThemeFactory.apply_styled_button(marker, "primary", 23)
	var edge: Color = SIGNAL if current or id == _destination else ROUTE
	var fill: Color = Color("3a3b28") if current else INK
	marker.add_theme_stylebox_override("normal", ThemeFactory.create_panel_style(fill, edge, 2, 28, 7))
	marker.add_theme_stylebox_override("disabled", ThemeFactory.create_panel_style(fill, edge.darkened(0.32), 2, 28, 5))
	marker.add_theme_stylebox_override("hover", ThemeFactory.create_panel_style(Color("31515a"), SIGNAL, 3, 28, 8))
	marker.add_theme_stylebox_override("pressed", ThemeFactory.create_panel_style(Color("223e48"), SIGNAL, 3, 28))
	marker.pressed.connect(func() -> void: EventBus.location_travel_requested.emit(id))
	marker.mouse_entered.connect(_show_info.bind(id))
	marker.focus_entered.connect(_show_info.bind(id))
	_field.add_child(marker)
	_markers[id] = marker
	var icon := IconDrawer.new()
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	marker.add_child(icon)
	icon.configure("map", str(place.icon), edge)
	icon.position = Vector2(13, 27)
	icon.size = Vector2(36, 36)


func _show_info(id: String) -> void:
	if not _destination.is_empty():
		id = _destination
	var place: Dictionary = Locations.PLACES.get(id, {})
	if place.is_empty():
		return
	_name.text = str(place.name)
	if not Locations.can_travel(_run, id):
		_state.text = "未开放"
		_detail.text = str(place.get("locked", "尚未开放"))
	elif not _destination.is_empty():
		_state.text = "前往中"
		_detail.text = "正在前往" + str(place.name)
	elif id == _position:
		_state.text = "当前位置"
		_detail.text = str(place.detail)
	else:
		_state.text = "可前往"
		_detail.text = str(place.detail)


func _layout_markers() -> void:
	for id: String in _markers:
		var point: Vector2 = Locations.PLACES[id].position
		_markers[id].position = (point * _field.size - MARKER_SIZE * 0.5).round()
	_field.queue_redraw()


func _draw_site() -> void:
	var extent: Vector2 = _field.size
	if extent.x <= 0 or extent.y <= 0:
		return
	_field.draw_texture_rect(Pumpworks, Rect2(Vector2.ZERO, extent), false, Color("9badaa"))
	if not _destination.is_empty() and Locations.PLACES.has(_destination):
		var point: Vector2 = Locations.PLACES[_destination].position
		_field.draw_arc(extent * point, 64, 0, TAU, 48, SIGNAL, 3, true)
		var origin: Vector2 = Locations.PLACES.get(_position, {}).get("position", point)
		if origin != point:
			_field.draw_arc(extent * origin, 54, 0, TAU, 48, ROUTE, 2, true)
	_field.draw_rect(Rect2(Vector2.ZERO, extent), Color("638582"), false, 2)


func _unhandled_key_input(event: InputEvent) -> void:
	if _overlay and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		EventBus.map_closed.emit()
