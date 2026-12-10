extends CardView
## Combat-only plaque. CardView still supplies its input, tooltips and effective-value formatting.
const UI = preload("res://scripts/ui/combat/battle_ui_style.gd")
const PRINT_RECT := Rect2(17, 42, 176, 132)
var _plate: Control
var accent: Color = UI.YELLOW
var cost_fill: Color = UI.PAPER
var effect_id: String
var _half_gutter := 0.0
var _rest_target := Vector2.INF
var _zoom_target := Vector2.ONE
var _hand_tween: Tween
var _pointer_dragging: bool = false
var _grab_point: Vector2

func set_hand_pose(base_scale: float, shift: Vector2, zoom: float, half_gutter: float, animate: bool) -> void:
	_half_gutter = half_gutter
	var resized_card := not is_equal_approx(card_scale, base_scale)
	if resized_card:
		set_card_scale(base_scale)
	var destination := shift + size * (1.0 - zoom) * 0.5
	var visual_scale := Vector2.ONE * base_scale * zoom
	if not resized_card and _rest_target.is_equal_approx(destination) and _zoom_target.is_equal_approx(visual_scale):
		return
	var was_placed: bool = _rest_target.is_finite()
	_rest_target = destination
	_zoom_target = visual_scale
	if not _pointer_dragging:
		_move_to_hand_pose(0.14 if animate and was_placed and not resized_card else 0.0)

func begin_pointer_drag(pointer: Vector2) -> void:
	if _hand_tween:
		_hand_tween.kill()
	_grab_point = (_root.get_global_transform_with_canvas().affine_inverse() * _press_pos).clamp(Vector2.ZERO, BASE_SIZE)
	_pointer_dragging = true
	hide_card_tooltips()
	move_pointer_drag(pointer)

func move_pointer_drag(pointer: Vector2) -> void:
	if not _pointer_dragging:
		return
	_root.scale = Vector2.ONE * card_scale * 0.86
	_root.position = get_global_transform_with_canvas().affine_inverse() * pointer - _grab_point * _root.scale

func set_drag_targeted(targeted: bool) -> void:
	modulate.a = 0.62 if targeted else 1.0

func end_pointer_drag() -> void:
	_pointer_dragging = false
	_pressing = false
	_drag_emitted = false
	_is_hovered = false
	set_drag_targeted(false)
	_update_glow_state()
	_move_to_hand_pose(0.18)

func _move_to_hand_pose(duration: float) -> void:
	if _hand_tween:
		_hand_tween.kill()
	if duration > 0.0:
		_hand_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_hand_tween.tween_property(_root, "position", _rest_target, duration)
		_hand_tween.tween_property(_root, "scale", _zoom_target, duration)
	else:
		_root.position = _rest_target
		_root.scale = _zoom_target

func _has_point(point: Vector2) -> bool:
	# Adjacent slots meet at their resting gap's midpoint, regardless of the current tween.
	if _pointer_dragging:
		return false
	var top: float = minf(maxf(_root.position.y, _rest_target.y), 0) if _root != null else 0.0
	return Rect2(-_half_gutter, top, size.x + 2 * _half_gutter, size.y - top).has_point(point)

func top_anchor() -> Vector2:
	return _rest_target + Vector2(BASE_SIZE.x * _zoom_target.x * 0.5, 10.0)

func _ensure_built() -> void:
	if _root != null:
		return
	super()
	_bg_canvas.hide()
	_art_drawer.hide()
	_fg_canvas.hide()
	_plate = Control.new()
	_plate.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_plate.mouse_filter = MOUSE_FILTER_IGNORE
	_plate.size = BASE_SIZE
	_root.add_child(_plate)
	_root.move_child(_plate, 0)
	_plate.draw.connect(_draw_plate)
	_cost_label.position = Vector2(8, 6)
	_cost_label.size = Vector2(42, 31)
	_cost_label.add_theme_font_size_override("font_size", 28)
	_title_label.position = Vector2(13, 176)
	_title_label.size = Vector2(183, 29)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_type_label.position = Vector2(61, 7)
	_type_label.size = Vector2(130, 27)
	_type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for label: Label in [_cost_label, _title_label, _type_label, _hotkey_label]:
		label.add_theme_constant_override("outline_size", 0)
		label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	_cost_label.add_theme_font_override("font", UI.display())
	_hotkey_panel.add_theme_stylebox_override("panel", UI.box(UI.INK, UI.RULE))
	_hotkey_label.add_theme_color_override("font_color", UI.PAPER)
	_desc_label.add_theme_constant_override("outline_size", 0)
	_desc_label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	_desc_label.add_theme_color_override("default_color", UI.PAPER)
	var description_box := _desc_label.get_parent() as Control
	description_box.position = Vector2(13, 206)
	description_box.size = Vector2(183, 61)

func _draw_plate() -> void:
	var plate: Rect2 = Rect2(Vector2.ZERO, BASE_SIZE)
	_plate.draw_rect(plate, UI.INK)
	_plate.draw_rect(plate, UI.RULE, false, 1)
	_plate.draw_rect(Rect2(0, 0, BASE_SIZE.x, 4), accent)
	_plate.draw_rect(Rect2(8, 6, 42, 31), cost_fill)
	var active: bool = _is_highlighted or _is_hovered or upgrade_level > 0
	if active:
		_plate.draw_rect(Rect2(1, 176, BASE_SIZE.x - 2, 29), UI.SIGNAL)
	_plate.draw_line(Vector2(12, 39), Vector2(198, 39), UI.RULE)
	_plate.draw_line(Vector2(12, 175), Vector2(198, 175), UI.RULE)
	if card_def != null:
		_draw_illustration(PRINT_RECT)
		_plate.draw_string(ThemeFactory.get_cn_font(), Vector2(45, 282), UIHelpers.get_card_rarity_name_cn(card_def.rarity), HORIZONTAL_ALIGNMENT_RIGHT, 151, 11, UI.MUTED)
	if card_instance != null and not card_instance.bottled_type.is_empty():
		_plate.draw_string(ThemeFactory.get_cn_font(), Vector2(PRINT_RECT.position.x, PRINT_RECT.end.y - 3), "预载", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UI.PAPER)

func _draw_illustration(rect: Rect2) -> void:
	if CardArtDrawer.draw_illustration(_plate, rect, card_def.id):
		return
	var element: String = card_instance.get_element() if card_instance else card_def.element
	if ElementCards.ELEMENTS.has(element):
		CardArtDrawer.draw_card_art(_plate, rect, "element_" + element,
			UIHelpers.card_type_to_art_key(card_def.type), UIHelpers.card_color_to_art_key(card_def.color),
			UIHelpers.card_rarity_to_art_key(card_def.rarity), upgrade_level > 0)
		return
	var art := UI.plate(effect_id)
	if art != null:
		var fit: Vector2 = art.get_size() * minf(rect.size.x / art.get_width(), rect.size.y / art.get_height())
		_plate.draw_texture_rect(art, Rect2(rect.get_center() - fit * 0.5, fit), false)
	else:
		var kind: String = UIHelpers.card_type_to_art_key(card_def.type).to_lower()
		_plate.draw_texture_rect(UI.icon(kind), Rect2(rect.get_center() - Vector2(47, 47), Vector2(94, 94)), false)

func _refresh_visuals() -> void:
	super()
	if _desc_label != null and card_def != null:
		_desc_label.text = _last_formatted_plain

func _update_glow_state() -> void:
	if _plate == null:
		return
	_glow_rect.hide()
	_title_label.add_theme_color_override("font_color", UI.INK if _is_highlighted or _is_hovered or upgrade_level > 0 else UI.PAPER)
	_cost_label.add_theme_color_override("font_color", UI.INK)
	_type_label.add_theme_color_override("font_color", UI.MUTED)
	_plate.queue_redraw()
