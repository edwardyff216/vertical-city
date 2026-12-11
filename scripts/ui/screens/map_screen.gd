extends "res://scripts/ui/screens/room_screen.gd"

const RoomGridBoard = preload("res://scripts/ui/screens/room_grid_board.gd")
const Floors = preload("res://scripts/data/tower_floors.gd")
const Locations = preload("res://scripts/data/tower_locations.gd")
const ICONS := {
	STS.RoomType.MONSTER: "monster", STS.RoomType.ELITE: "elite", STS.RoomType.BOSS: "boss",
	STS.RoomType.REST: "rest", STS.RoomType.SHOP: "shop", STS.RoomType.EVENT: "event",
	STS.RoomType.TREASURE: "treasure",
}
const ROW_HEIGHT := 115.0
var board: Control
var highest_row: int
var can_select: bool
var is_overlay: bool

func render() -> void:
	is_overlay = not bool(params.get("can_select_next", true))
	can_select = run.room_completed and not is_overlay
	if run.get_story_floor() == 0:
		can_select = false
		page(run.get_location_name_cn(), "map", true)
		if run.act == 1:
			paragraph("当前位置　中央电梯井旁的工作台")
			paragraph("出口　中央电梯 → F01 柴油泵站")
			_add_return_to_room()
			return
		var unlocked: bool = int(run.current_room_data.get("midpoint_page", 0)) >= 3
		paragraph("当前位置　门后房间" if unlocked else "当前位置　上锁的门外")
		paragraph("来路　F07 维生室 → 检修梯 → 塔底藏身处")
		_add_return_to_room()
		return
	if run.is_room_grid():
		_render_room_grid()
		return
	_render_legacy_map()

func _render_room_grid() -> void:
	page("%s · 房间地图" % run.get_location_name_cn(), "map", true)
	panel.anchor_left = 0.09
	panel.anchor_right = 0.91
	panel.anchor_top = 0.15
	panel.anchor_bottom = 0.95
	panel.add_theme_stylebox_override("panel", ThemeFactory.create_panel_style(
		Color("ddc9a3"), Color("856b45"), 3, 6, 10, 36, 23))
	ThemeFactory.apply_title_label(heading, 42, Color("493725"))
	heading.add_theme_constant_override("outline_size", 0)
	heading.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	var report_text := run.get_station_report_cn()
	var radio_text := ""
	if run.is_tower_campaign():
		var level: Dictionary = Floors.by_number(run.tower_floor)
		var key: Label = paragraph("%s　·　%s / %s　·　Act %d" % [level.name_en, level.tier_cn, level.tier_en, level.act], body, Color("614b31"))
		key.add_theme_font_size_override("font_size", 21)
		key.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
		if run.current_node_pos.y < 0:
			report_text = level.opening_cn
			if run.has_live_radio():
				radio_text = str(level.get("radio_cn", ""))
	var report: Label = paragraph(report_text, body, Color("513d29"))
	report.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	if not radio_text.is_empty():
		var radio := paragraph("SISYPHUS // 通讯杂音 · 西西弗斯　「%s」" % radio_text, body, Color("#d2ff3c"))
		radio.name = "FloorRadio"
		radio.add_theme_font_size_override("font_size", 20)
		radio.add_theme_stylebox_override("normal", ThemeFactory.create_badge_style(Color("#272927"), 4))
	var grid := RoomGridBoard.new()
	board = grid
	scroll.follow_focus = true
	body.size_flags_vertical = SIZE_EXPAND_FILL
	grid.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_child(grid)
	grid.populate(run, can_select, not is_overlay)
	if run.current_node_pos.y >= 1:
		scroll.set_deferred("scroll_vertical", int(grid.custom_minimum_size.y))
	grid.room_selected.connect(_select)
	footer.alignment = BoxContainer.ALIGNMENT_BEGIN
	var hint_text: String = "选择下一间房间，经过的门将在身后封闭。" if can_select else "正在查看已探索的路线。"
	if not is_overlay and Locations.active_floor(run) and not Locations.uses_region(run):
		hint_text = "选择出口，或回访值班台和已到达的巡检口。" if can_select else "巡检口处理完毕后，后续出口开放。"
	var hint: Label = paragraph(hint_text, footer, Color("574634"))
	hint.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	hint.size_flags_horizontal = SIZE_EXPAND_FILL
	if can_select and Locations.uses_region(run):
		var back: Button = button("返回区域图", _return_to_region, footer)
		back.name = "ReturnRegion"
	if is_overlay:
		_add_return_to_room()

func _return_to_region() -> void:
	run.travel["inside"] = false
	RunManager.save_current_run()
	route("map")

func _add_return_to_room() -> void:
	var back: Button = button("返回房间", func() -> void: EventBus.map_closed.emit(), footer)
	back.grab_focus()
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		back.set_focus_neighbor(side, NodePath("."))
	back.focus_next = NodePath(".")
	back.focus_previous = NodePath(".")

func _unhandled_key_input(event: InputEvent) -> void:
	if is_overlay and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		EventBus.map_closed.emit()

func _render_legacy_map() -> void:
	page(run.get_location_name_cn(), "map", true)
	panel.anchor_top = 0.15
	panel.anchor_bottom = 0.96
	panel.add_theme_stylebox_override("panel", ThemeFactory.create_panel_style(Color("d3bc8e"), Color("735b37"), 4, 7, 10, 32, 16))
	ThemeFactory.apply_title_label(heading, 42, Color("49301f"))
	board = Control.new()
	highest_row = 0
	for location in run.act_map:
		highest_row = maxi(highest_row, location.row)
	board.custom_minimum_size = Vector2(0, (highest_row + 1) * ROW_HEIGHT)
	body.add_child(board)
	board.draw.connect(_draw_paths)
	board.resized.connect(_reposition)
	var available := run.get_available_next_nodes()
	for location in run.act_map:
		var slot := Button.new()
		slot.flat = true
		slot.custom_minimum_size = Vector2(72, 72)
		slot.disabled = not can_select or not available.has(location)
		slot.set_meta("location", location)
		slot.name = "Floor%dCol%d" % [location.row, location.col]
		slot.tooltip_text = STS.get_room_name_cn(location.room_type)
		if location.is_burning_elite:
			slot.tooltip_text += " · 特勤精英"
		if location.room_type == STS.RoomType.BOSS:
			slot.tooltip_text = str(DataRegistry.get_encounter(run.boss_id).get("name_cn", "首领"))
		board.add_child(slot)
		var icon := IconDrawer.new()
		slot.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var tint := Color("602b18") if not slot.disabled or location.visited else Color("614e37")
		icon.configure("map", str(ICONS[location.room_type]), tint, Color.WHITE, location.is_burning_elite)
		slot.pressed.connect(_select.bind(location))
		_position_slot(slot, location)
	if not can_select:
		button("返回", func(): EventBus.map_closed.emit(), footer)
	else:
		var hint := paragraph("选择相连的下一层房间", footer, Color("463424"))
		hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	scroll.set_deferred("scroll_vertical", int((highest_row - maxi(0,run.current_node_pos.y)) * ROW_HEIGHT - 135))

func _select(location: MapNodeData) -> void:
	if not busy and can_select and run.get_available_next_nodes().has(location):
		busy = true
		EventBus.map_node_selected.emit(location.get_pos())

func _center(location: MapNodeData) -> Vector2:
	var point := Vector2((location.col + 1) * board.size.x / 8.0, (highest_row - location.row + 0.5) * ROW_HEIGHT)
	return point + location.jitter_offset

func _position_slot(slot: Button, location: MapNodeData) -> void:
	slot.position = _center(location) - slot.custom_minimum_size * 0.5
	board.queue_redraw()

func _reposition() -> void:
	for slot: Button in board.get_children():
		_position_slot(slot, slot.get_meta("location") as MapNodeData)

func _draw_paths() -> void:
	for location in run.act_map:
		for col in location.next_cols:
			var dest := run.get_map_node(Vector2i(col,location.row + 1))
			if dest != null:
				var color := Color("934023") if dest.visited and location.visited else Color("8c7654")
				board.draw_dashed_line(_center(location), _center(dest), color, 3, 9, true, true)
		if can_select and run.get_available_next_nodes().has(location):
			board.draw_circle(_center(location), 41, Color("ebd7a4"))
			board.draw_arc(_center(location), 39, 0, TAU, 40, Color("a85d24"), 3, true)
		if location.visited:
			IconDrawer.draw_map_visited_mark(board, _center(location), 40)
