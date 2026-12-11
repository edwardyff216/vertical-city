extends Control

signal travel_finished

const Locations = preload("res://scripts/data/tower_locations.gd")
const Pumpworks = preload("res://assets/backgrounds/travel/f01_pumpworks.png")
const TravelDialogue = preload("res://scripts/ui/screens/travel_dialogue.gd")
const INK := Color("142328")
const PAPER := Color("e8e4cd")
const SIGNAL := Color("f0b863")
const ROUTE := Color("9db8b0")
const LANDMARK_SIZE := Vector2(60, 60)
const CALLOUT_WIDTH := 250.0
const STOP_HOLD_SECONDS := 0.5
const ROAD_END_EPSILON := 0.5

var _run: RunState
var _overlay: bool = false
var _position: String
var _destination: String
var _hovered: String
var _focused: String
var _keyboard_hint: bool = false
var _travel_progress: float = 0.0
var _route: Dictionary
var _road := Curve2D.new()
var _leg_length: float
var _profile_length: float
var _stop_at_junction: bool = false
var _stop_elapsed: float = 0.0
var _shade: ColorRect
var _name := Label.new()
var _detail := Label.new()
var _callout := PanelContainer.new()
var _markers: Dictionary = {}


func setup(params: Dictionary) -> void:
	_overlay = not bool(params.get("can_select_next", true))


func _ready() -> void:
	set_process(false)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = ThemeFactory.get_global_theme()
	_run = RunManager.run
	_position = str(_run.travel.get("position", Locations.LANDING))
	_destination = str(_run.travel.get("destination", ""))
	var title := Label.new()
	title.text = "F01  /  柴油泵站"
	title.add_theme_stylebox_override("normal", ThemeFactory.create_panel_style(INK, ROUTE, 1, 3, 0, 17, 7))
	ThemeFactory.apply_title_label(title, 34, PAPER)
	title.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(title)
	title.position = Vector2(40, 135)
	for id: String in Locations.destinations(_run):
		_add_marker(id)
	_build_callout()
	if _overlay:
		var back := Button.new()
		back.text = "返回"
		ThemeFactory.apply_styled_button(back, "primary", 22)
		add_child(back)
		back.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
		back.offset_left = -158
		back.offset_top = -92
		back.offset_right = -36
		back.offset_bottom = -36
		back.pressed.connect(func() -> void: EventBus.map_closed.emit())
		back.grab_focus()
	elif _destination.is_empty() and _markers.has(_position):
		(_markers[_position] as Button).grab_focus()
	resized.connect(_layout_markers)
	_layout_markers()
	_update_callout()
	if not _destination.is_empty() and _run.travel.has("route"):
		_route = _run.travel.route
		var stage: String = str(_route.stage)
		_road = _make_road(_route["outbound" if stage == "interrupted" else stage])
		_leg_length = _road.get_baked_length()
		_stop_at_junction = stage == "outbound" and not (_route.onward as Array).is_empty()
		_profile_length = _leg_length
		if _stop_at_junction:
			_profile_length += _make_road(_route.onward).get_baked_length()
		_travel_progress = Locations.route_distance_fraction(_route)
		queue_redraw()
		if not _overlay and stage != "interrupted" and DisplayServer.get_name() != "headless":
			_start_animation()


func _build_callout() -> void:
	_name.mouse_filter = MOUSE_FILTER_IGNORE
	_name.add_theme_font_size_override("font_size", 23)
	_name.add_theme_color_override("font_color", PAPER)
	_name.add_theme_stylebox_override("normal", ThemeFactory.create_badge_style(INK, 4))
	add_child(_name)
	_callout.name = "LandmarkInfo"
	_callout.mouse_filter = MOUSE_FILTER_IGNORE
	_callout.add_theme_stylebox_override("panel", ThemeFactory.create_panel_style(
		Color("142328f5"), ROUTE, 1, 4, 0, 15, 9))
	add_child(_callout)
	var lines := VBoxContainer.new()
	lines.mouse_filter = MOUSE_FILTER_IGNORE
	lines.custom_minimum_size.x = CALLOUT_WIDTH
	_callout.add_child(lines)
	_detail.mouse_filter = MOUSE_FILTER_IGNORE
	_detail.add_theme_font_size_override("font_size", 19)
	_detail.add_theme_color_override("font_color", ROUTE)
	lines.add_child(_detail)


func _add_marker(id: String) -> void:
	var place: Dictionary = Locations.PLACES[id]
	var accessible: bool = Locations.can_travel(_run, id)
	var marker := Button.new()
	marker.name = "Destination_" + id
	marker.size = LANDMARK_SIZE
	var detail: String = str(place.detail) if accessible else str(place.get("locked", "尚未开放"))
	marker.accessibility_name = "%s，%s" % [place.name, detail]
	marker.disabled = _overlay or not accessible or not _destination.is_empty()
	marker.mouse_default_cursor_shape = CURSOR_POINTING_HAND if not marker.disabled else CURSOR_ARROW
	for variant: String in ["normal", "disabled", "hover", "pressed", "hover_pressed", "focus"]:
		marker.add_theme_stylebox_override(variant, StyleBoxEmpty.new())
	marker.pressed.connect(func() -> void: EventBus.location_travel_requested.emit(id))
	marker.mouse_entered.connect(_set_hovered.bind(id))
	marker.mouse_exited.connect(_set_hovered.bind(""))
	marker.focus_entered.connect(_set_focused.bind(id))
	marker.focus_exited.connect(_set_focused.bind(""))
	add_child(marker)
	_markers[id] = marker
	if accessible:
		var icon := IconDrawer.new()
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		marker.add_child(icon)
		icon.configure("map", str(place.icon), _pin_color(id))
		icon.position = Vector2(14, 14)
		icon.size = Vector2(32, 32)
	if not accessible:
		# A locked site can receive keyboard focus for its reason without becoming clickable.
		var inspect := Control.new()
		inspect.focus_mode = FOCUS_ALL
		inspect.mouse_filter = MOUSE_FILTER_IGNORE
		inspect.accessibility_name = marker.accessibility_name
		marker.add_child(inspect)
		inspect.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		inspect.focus_entered.connect(_set_focused.bind(id))
		inspect.focus_exited.connect(_set_focused.bind(""))


func _set_hovered(id: String) -> void:
	_hovered = id
	_update_callout()
	queue_redraw()


func _set_focused(id: String) -> void:
	_focused = id
	_update_callout()
	queue_redraw()


func _update_callout() -> void:
	var id: String = _destination
	if id.is_empty():
		id = _focused if _keyboard_hint else _hovered
	_callout.visible = _markers.has(id)
	_name.visible = _callout.visible
	if not _callout.visible:
		return
	var place: Dictionary = Locations.PLACES[id]
	_name.text = str(place.name)
	if not Locations.can_travel(_run, id):
		_detail.text = str(place.get("locked", "尚未开放"))
	elif not _destination.is_empty():
		_detail.text = "途中停留" if _run.travel.has("interruption") else "前往中"
	elif id == _position:
		_detail.text = "当前位置"
	else:
		_detail.text = str(place.detail)
	_callout.reset_size()
	_name.reset_size()
	var center: Vector2 = (_markers[id] as Control).get_rect().get_center()
	_name.position = Vector2(clampf(center.x - _name.size.x * 0.5, 20.0,
		maxf(20.0, size.x - _name.size.x - 20.0)), center.y - LANDMARK_SIZE.y * 0.5 - _name.size.y - 8.0)
	_callout.position = Vector2(
		clampf(center.x - _callout.size.x * 0.5, 20.0, maxf(20.0, size.x - _callout.size.x - 20.0)),
		center.y + LANDMARK_SIZE.y * 0.5 + 10.0
	)
	if _callout.position.y + _callout.size.y > size.y - 28.0:
		_callout.position.y = center.y - LANDMARK_SIZE.y * 0.5 - _callout.size.y - 10.0


func _layout_markers() -> void:
	for id: String in _markers:
		var marker: Button = _markers[id]
		var point: Vector2 = _screen_point(Locations.road_point(Locations.ROADS[id][0]))
		marker.position = (point - Vector2(0, 41) - LANDMARK_SIZE * 0.5).round()
	_update_callout()
	queue_redraw()


func _art_rect() -> Rect2:
	var native: Vector2 = Pumpworks.get_size()
	var extent: Vector2 = native * maxf(size.x / native.x, size.y / native.y)
	return Rect2((size - extent) * 0.5, extent)


func _screen_point(point: Vector2) -> Vector2:
	var art: Rect2 = _art_rect()
	return (art.position + art.size * point).clamp(Vector2(38.0, 195.0), size - Vector2(38.0, 56.0))


func _make_road(waypoints: Array) -> Curve2D:
	var road := Curve2D.new()
	var points := PackedVector2Array()
	for point: Array in waypoints:
		points.append(Locations.road_point(point) * Locations.TRAVEL_REFERENCE_SIZE)
	for index: int in points.size():
		var point: Vector2 = points[index]
		var tangent := Vector2.ZERO
		if index > 0 and index < points.size() - 1:
			var incoming: Vector2 = point - points[index - 1]
			var outgoing: Vector2 = points[index + 1] - point
			tangent = (incoming + outgoing).normalized() * minf(incoming.length(), outgoing.length()) * 0.25
		road.add_point(point, -tangent, tangent)
	return road


func _start_animation() -> void:
	_shade = ColorRect.new()
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_stop_elapsed = clampf(float(_route.get("stop_elapsed", 0.0)), 0.0, STOP_HOLD_SECONDS)
	_route["progress_by_distance"] = true
	_render_travel_frame()
	set_process(true)


func _process(delta: float) -> void:
	if _travel_progress < 1.0:
		var distance: float = _travel_progress * _leg_length
		var speed: float = Locations.travel_speed(distance / maxf(_profile_length, 1.0), GameSettings.fast_mode)
		distance += speed * delta
		if _leg_length - distance <= ROAD_END_EPSILON:
			_travel_progress = 1.0
		else:
			_travel_progress = distance / _leg_length
		_render_travel_frame()
		if _travel_progress < 1.0 or _stop_at_junction:
			return
	elif _stop_at_junction:
		_stop_elapsed = minf(_stop_elapsed + delta, STOP_HOLD_SECONDS)
		_route["stop_elapsed"] = _stop_elapsed
		_render_travel_frame()
		if _stop_elapsed < STOP_HOLD_SECONDS:
			return
	set_process(false)
	travel_finished.emit()


func _render_travel_frame() -> void:
	_route["progress"] = _travel_progress
	var fade: float = smoothstep(0.93, 1.0, _travel_progress)
	if _stop_at_junction:
		fade = smoothstep(0.14, STOP_HOLD_SECONDS, _stop_elapsed)
	if _route.stage == "onward":
		fade = maxf(fade, 0.65 * (1.0 - smoothstep(0.0, 0.14, _travel_progress)))
	_shade.color = Color(0.043, 0.067, 0.07, fade)
	var order: int = 0
	for id: String in _markers:
		if id != _destination:
			var start: float = order * 0.035
			(_markers[id] as Button).modulate.a = 1.0 - smoothstep(start, start + 0.15, _travel_progress)
			order += 1
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(Pumpworks, _art_rect(), false, Color("aebcb3"))
	for id: String in _markers:
		_draw_pin(id)
	if not _markers.has(_position):
		return
	var point: Vector2 = _screen_point(Locations.road_point(Locations.ROADS[_position][0]))
	var offset := Vector2(-45, -57)
	if _road.point_count > 0:
		point = _screen_point(_avatar_road_point())
		offset = Vector2(0, -39)
		if _stop_at_junction and _travel_progress == 1.0:
			var flare: float = smoothstep(0.0, 0.18, _stop_elapsed)
			draw_line(point + Vector2(0, -140) * flare, point, Color(ROUTE, flare * 0.7), 27 * flare + 1.0, true)
			draw_line(point + Vector2(0, -115) * flare, point, Color(PAPER, flare), 7 * flare + 1.0, true)
	_draw_avatar(point, offset)


func _avatar_road_point() -> Vector2:
	return _road.sample_baked(_leg_length * _travel_progress, true) / Locations.TRAVEL_REFERENCE_SIZE


func _pin_color(id: String) -> Color:
	if id == _position or id == _destination:
		return SIGNAL
	if id == Locations.PATROL and str(_run.locations.get(id, {}).get("outcome", "")).is_empty():
		return Color("d6856d")
	return ROUTE


func _draw_pin(id: String) -> void:
	var marker: Button = _markers[id]
	var opacity: float = marker.modulate.a
	if opacity <= 0.0:
		return
	var center: Vector2 = marker.get_rect().get_center()
	var highlighted: bool = id == (_focused if _keyboard_hint else _hovered) or id == _destination
	var edge: Color = Color(_pin_color(id), opacity)
	if highlighted:
		draw_arc(center, 34, 0, TAU, 36, edge, 2, true)
	draw_colored_polygon(PackedVector2Array([center + Vector2(-14, 19), center + Vector2(14, 19),
		center + Vector2(0, 41)]), edge)
	draw_circle(center, 28.0, Color(INK, opacity), true, -1.0, true)
	draw_arc(center, 28, 0, TAU, 36, edge, 3 if highlighted else 2, true)
	if not Locations.can_travel(_run, id):
		draw_arc(center - Vector2(0, 3), 8, PI, TAU, 16, edge, 2, true)
		draw_rect(Rect2(center + Vector2(-10, -2), Vector2(20, 15)), edge, false, 2)


func _draw_avatar(road_point: Vector2, offset: Vector2) -> void:
	var center: Vector2 = road_point + offset
	var hero: Texture2D = TravelDialogue.headshot("hero_%d" % _run.character_class, TravelDialogue.hero_art(_run.character_class))
	var portrait: Vector2 = hero.get_size() * (47.0 / maxf(hero.get_width(), hero.get_height()))
	draw_line(center - offset.normalized() * 24.0, road_point, SIGNAL, 2, true)
	draw_circle(center, 25.0, INK, true, -1.0, true)
	draw_texture_rect(hero, Rect2(center - portrait * 0.5, portrait), false)
	draw_arc(center, 25, 0, TAU, 36, SIGNAL, 3, true)


func _unhandled_key_input(event: InputEvent) -> void:
	if _overlay and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		EventBus.map_closed.emit()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _keyboard_hint:
			_keyboard_hint = false
			_update_callout()
			queue_redraw()
	elif (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed():
		_keyboard_hint = true
		_update_callout()
		queue_redraw()
