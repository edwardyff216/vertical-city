extends Control
## 只为已经走过的房间和眼前的出口创建地图控件。坐标轴向南递增。

signal room_selected(location: MapNodeData)
const Locations = preload("res://scripts/data/tower_locations.gd")

const ROOM_ICONS: Dictionary[int, String] = {
	STS.RoomType.MONSTER: "monster", STS.RoomType.ELITE: "elite",
	STS.RoomType.REST: "rest", STS.RoomType.EVENT: "event", STS.RoomType.SHOP: "shop",
	STS.RoomType.TREASURE: "treasure", STS.RoomType.BOSS: "boss",
}
const CELL_SIZE := Vector2(216.0, 92.0)
const MAX_STEP := Vector2(290.0, 155.0)
const INK := Color("513d29")
const RUST := Color("854c29")

var _run: RunState
var _frontier: Array[MapNodeData] = []
var _entrance_pos: Vector2i
var _at_entrance: bool
var _show_start: bool
var _min_pos: Vector2i
var _max_pos: Vector2i
var _slots: Dictionary[Vector2i, Button] = {}
var _landing: Button


func populate(run: RunState, can_select: bool, can_visit: bool = false) -> void:
	_run = run
	_frontier = run.get_available_next_nodes()
	_at_entrance = run.current_node_pos.y < 0 and not _frontier.is_empty()
	var entrance: MapNodeData = run.get_grid_entrance()
	_show_start = entrance != null and run.act == 1 and entrance.room_grid_version >= MapGenerator.TYPED_EVENT_GRID
	if run.is_tower_campaign():
		_show_start = run.tower_floor == 1
	if entrance != null:
		_entrance_pos = entrance.get_pos() + Vector2i.UP
	var origin: Vector2i = _entrance_pos if _at_entrance else run.current_node_pos
	_min_pos = origin
	_max_pos = origin
	if _show_start:
		_min_pos = _min_pos.min(_entrance_pos)
		_max_pos = _max_pos.max(_entrance_pos)
	var outside_shortcuts: bool = can_visit and not Locations.uses_region(run)
	if Locations.active_floor(run) and not Locations.uses_region(run):
		_landing = Button.new()
		_landing.name = "Landing"
		_landing.text = str(Locations.PLACES[Locations.LANDING].name)
		_landing.tooltip_text = "找值班员询问通路"
		_landing.size = CELL_SIZE
		_landing.disabled = not outside_shortcuts
		ThemeFactory.apply_styled_button(_landing, "primary", 24)
		_landing.pressed.connect(func() -> void: EventBus.location_selected.emit(Locations.LANDING))
		add_child(_landing)
	for pos: Vector2i in run.visited_nodes:
		var location: MapNodeData = run.get_map_node(pos)
		if location != null:
			_add_room(location, false, outside_shortcuts and Locations.patrol_marker(run, location, false))
	var first_choice: Button = null
	for location: MapNodeData in _frontier:
		var slot: Button = _add_room(location, true, can_select)
		if first_choice == null:
			first_choice = slot
	var visible_span: Vector2i = _max_pos - _min_pos
	custom_minimum_size = Vector2(CELL_SIZE.x + 88.0, CELL_SIZE.y + visible_span.y * 126.0 + 94.0)
	resized.connect(_position_slots)
	_position_slots()
	if first_choice != null and can_select:
		first_choice.grab_focus()


func _add_room(location: MapNodeData, frontier: bool, enabled: bool) -> Button:
	var pos: Vector2i = location.get_pos()
	_min_pos = _min_pos.min(pos)
	_max_pos = _max_pos.max(pos)
	var current: bool = pos == _run.current_node_pos
	var danger: bool = location.room_type in [STS.RoomType.BOSS, STS.RoomType.ELITE]
	var slot := Button.new()
	slot.name = "Floor%dCol%d" % [pos.y, pos.x]
	slot.set_meta("location", location)
	slot.custom_minimum_size = CELL_SIZE
	slot.size = CELL_SIZE
	slot.disabled = not enabled
	slot.focus_mode = FOCUS_ALL if enabled else FOCUS_NONE
	slot.mouse_default_cursor_shape = CURSOR_POINTING_HAND if enabled else CURSOR_ARROW
	var bg := Color("f6e6c6") if frontier else Color("d4be98")
	var border := Color("a77f49") if frontier else Color("ae9873")
	var fg: Color = INK
	var caption := Color("695234")
	if current:
		bg = Color("563d30")
		border = Color("8d6944")
		fg = Color("fff1d4")
		caption = Color("eed2a2")
	elif danger and frontier:
		border = Color("a65b3b")
		fg = Color("753623")
	elif location.room_type == STS.RoomType.EVENT and frontier:
		bg = Color("e3e6cc")
		border = Color("788565")
		fg = Color("394c37")
	var normal: StyleBoxFlat = ThemeFactory.create_panel_style(bg, border, 2 if frontier else 1, 5, 0)
	for state: String in ["normal", "disabled"]:
		slot.add_theme_stylebox_override(state, normal)
	if enabled:
		var hover: Color = bg.lightened(0.12) if current else Color("fff4da")
		var pressed: Color = bg.darkened(0.12) if current else Color("e7c896")
		slot.add_theme_stylebox_override("hover", ThemeFactory.create_panel_style(hover, RUST, 3, 5, 2))
		slot.add_theme_stylebox_override("pressed", ThemeFactory.create_panel_style(pressed, RUST, 3, 5, 0))
		var focus_style: StyleBoxFlat = ThemeFactory.create_panel_style(Color.TRANSPARENT, RUST, 3, 7, 0)
		focus_style.set_expand_margin_all(4.0)
		slot.add_theme_stylebox_override("focus", focus_style)
		if not frontier and Locations.patrol_marker(_run, location, false):
			slot.pressed.connect(func() -> void: EventBus.location_selected.emit(Locations.PATROL))
		else:
			slot.pressed.connect(func() -> void: room_selected.emit(location))
	add_child(slot)
	_slots[pos] = slot
	var room_name: String = location.get_room_label()
	var state_text: String = _direction(pos) if frontier else ("当前位置" if current else "已走过")
	var title_size: int = 27
	var caption_size: int = 20
	if Locations.patrol_marker(_run, location, frontier):
		room_name = str(Locations.PLACES[Locations.PATROL].name)
		slot.tooltip_text = "与回油巡检机交谈"
		if not frontier and not str(_run.location_record(Locations.PATROL).get("outcome", "")).is_empty():
			state_text = "已处理 · 可回访"
			slot.tooltip_text = "查看巡检口的后续"
	if not location.story_event_id.is_empty():
		var story: EventDef = DataRegistry.get_event(location.story_event_id)
		if story != null:
			slot.tooltip_text = story.name_cn
			state_text += " · " + room_name
			room_name = story.name_cn
			title_size = 23
			caption_size = 16
	slot.accessibility_name = "%s，%s" % [state_text, room_name]
	var icon := IconDrawer.new()
	slot.add_child(icon)
	icon.position = Vector2(12.0, 22.0)
	icon.size = Vector2(50.0, 50.0)
	var icon_id: String = ROOM_ICONS[location.room_type]
	if location.room_type == STS.RoomType.EVENT and not location.event_subtype.is_empty():
		icon_id = location.event_subtype
	icon.configure("map", icon_id, fg, Color.WHITE, location.is_burning_elite)
	var state_label: Label = _label(slot, state_text, caption_size, caption, false)
	state_label.position = Vector2(69.0, 8.0)
	var type_label: Label = _label(slot, room_name, title_size, fg, true)
	type_label.position = Vector2(68.0, 36.0)
	return slot


func _label(parent: Control, value: String, font_size: int, color: Color, bold: bool) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", ThemeFactory.get_cn_font(bold))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	parent.add_child(label)
	return label


func _direction(pos: Vector2i) -> String:
	if _at_entrance:
		return "向南"
	if pos.x < _run.current_node_pos.x:
		return "向西"
	if pos.x > _run.current_node_pos.x:
		return "向东"
	return "向南"


func _center(pos: Vector2i) -> Vector2:
	var span: Vector2 = Vector2(_max_pos - _min_pos)
	var space: Vector2 = size - CELL_SIZE - Vector2(100.0, 80.0)
	var step: Vector2 = (space / span.max(Vector2.ONE)).min(MAX_STEP)
	return size * 0.5 + (Vector2(pos - _min_pos) - span * 0.5) * step


func _position_slots() -> void:
	for pos: Vector2i in _slots:
		_slots[pos].position = (_center(pos) - CELL_SIZE * 0.5).round()
	if _landing != null:
		_landing.position = (_center(_entrance_pos) - CELL_SIZE * 0.5).round()
	queue_redraw()


func _draw() -> void:
	if _run == null or size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("e3d0ac"))
	draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Color("ad9570"), false, 1.0)
	var tick_tint := Color("9c825c25")
	for x: int in range(24, int(size.x) - 12, 38):
		for y: int in range(24, int(size.y) - 12, 38):
			draw_circle(Vector2(x, y), 1.15, tick_tint)
	_draw_compass()
	var path: Array[Vector2i] = _run.visited_nodes
	for i: int in range(1, path.size()):
		draw_line(_center(path[i - 1]), _center(path[i]), Color("997c55"), 4.0, true)
	var current: Vector2 = _center(_entrance_pos if _at_entrance else _run.current_node_pos)
	for target: MapNodeData in _frontier:
		draw_dashed_line(current, _center(target.get_pos()), RUST, 4.0, 9.0, true, true)
	if _at_entrance or _show_start:
		var start_center: Vector2 = _center(_entrance_pos)
		if _show_start and not path.is_empty():
			draw_line(start_center, _center(path.front()), Color("997c55"), 4.0, true)
		if _landing == null:
			draw_circle(start_center, 7.0, INK)
			draw_arc(start_center, 13.0, 0.0, TAU, 32, RUST, 2.0, true)
			draw_string(ThemeFactory.get_cn_font(true), start_center + Vector2(-85, -22),
				"起始房" if _show_start else "北侧入口", HORIZONTAL_ALIGNMENT_CENTER, 170, 23, INK)
	for pos: Vector2i in path:
		var node: MapNodeData = _run.get_map_node(pos)
		if node == null or node.room_type == STS.RoomType.BOSS:
			continue
		for side: int in [-1, 1]:
			if _run.get_map_node(pos + Vector2i(side, 0)) == null:
				var wall: Vector2 = _center(pos) + Vector2(side * (CELL_SIZE.x * 0.5 + 12.0), 0)
				draw_line(wall - Vector2(0, 20), wall + Vector2(0, 20), INK, 2.0, true)
				for notch: int in range(-16, 17, 8):
					var start: Vector2 = wall + Vector2(0, notch)
					draw_line(start, start + Vector2(side * 6, -5), INK, 1.5, true)


func _draw_compass() -> void:
	var center := Vector2(58, 78)
	var tint := Color("806847")
	draw_arc(center, 23, 0, TAU, 48, tint, 1.0, true)
	draw_line(center - Vector2(31, 0), center + Vector2(31, 0), tint, 1.0, true)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -31), center + Vector2(7, 4), center, center + Vector2(-7, 4),
	]), tint)
	draw_line(center, center + Vector2(0, 28), tint, 2.0, true)
	draw_string(ThemeFactory.get_cn_font(), Vector2(center.x - 20, center.y - 40),
		"北", HORIZONTAL_ALIGNMENT_CENTER, 40, 19, INK)
