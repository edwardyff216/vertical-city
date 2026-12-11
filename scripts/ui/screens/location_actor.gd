extends Button
## An interactive character occupies the same hit area as its illustration.

const Patrol = preload("res://assets/characters/enemies/normal/pump_sentinel/idle.png")
const ShiftCrew = preload("res://assets/characters/locations/f01_shift_crew.png")
var _kind: String
var _tint: Color
var _chosen: bool
var _figure := Control.new()
var _worker_art: AtlasTexture


func present(kind: String, title: String, tint: Color, chosen: bool) -> void:
	_kind = kind
	_tint = tint
	_chosen = chosen
	if _kind != "patrol":
		var half_width: float = ShiftCrew.get_width() * 0.5
		var left: float = 0.0 if _kind == "clerk" else half_width
		_worker_art = AtlasTexture.new()
		_worker_art.atlas = ShiftCrew
		_worker_art.region = Rect2(left, 0, half_width, ShiftCrew.get_height())
		_worker_art.filter_clip = true
	accessibility_name = title + "，交谈"
	tooltip_text = "与%s交谈" % title
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for variant: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		add_theme_stylebox_override(variant, StyleBoxEmpty.new())
	add_child(_figure)
	_figure.mouse_filter = MOUSE_FILTER_IGNORE
	_figure.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_figure.anchor_bottom = 0.88
	_figure.draw.connect(_draw_figure)
	_figure.resized.connect(_figure.queue_redraw)
	var tag := Label.new()
	tag.text = title
	tag.mouse_filter = MOUSE_FILTER_IGNORE
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 24)
	tag.add_theme_stylebox_override("normal", ThemeFactory.create_badge_style(Color("101921dd"), 4))
	add_child(tag)
	tag.anchor_right = 0.88
	tag.anchor_left = 0.12
	tag.anchor_bottom = 0.89
	tag.anchor_top = 0.89
	var caption := Label.new()
	caption.text = "交谈中" if _chosen else "交谈"
	caption.mouse_filter = MOUSE_FILTER_IGNORE
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_color_override("font_color", Color("f1bd77"))
	caption.add_theme_font_size_override("font_size", 19)
	add_child(caption)
	caption.anchor_right = 0.88
	caption.anchor_left = 0.12
	caption.anchor_bottom = 0.96
	caption.anchor_top = 0.96
	mouse_entered.connect(_figure.queue_redraw)
	mouse_exited.connect(_figure.queue_redraw)
	focus_entered.connect(_figure.queue_redraw)
	focus_exited.connect(_figure.queue_redraw)


func _draw_figure() -> void:
	var space: Vector2 = _figure.size
	var center: Vector2 = space * Vector2(0.5, 0.95)
	var scale_value: float = minf(space.x / 240.0, space.y / 285.0)
	var highlighted: bool = is_hovered() or has_focus() or _chosen
	_figure.draw_set_transform(center, 0.0, Vector2.ONE * scale_value)
	var signal_color := Color("e6b775") if highlighted else Color("88b3b0")
	_figure.draw_arc(Vector2.ZERO, 86, 0.18, PI - 0.18, 32, signal_color.darkened(0.22), 3, true)
	_shape([Vector2(0, -283), Vector2(15, -268), Vector2(0, -253), Vector2(-15, -268)],
		Color("162a2f"), signal_color)
	if _kind == "patrol":
		var color: Color = Color.WHITE.lerp(_tint, 0.28)
		_figure.draw_texture_rect(Patrol, Rect2(-140, -240, 280, 240), false, color)
		return
	var width: float = 246.0 * _worker_art.get_width() / _worker_art.get_height()
	_figure.draw_texture_rect(_worker_art, Rect2(-width * 0.5, -248, width, 246),
		false, Color.WHITE.lerp(_tint, 0.17))


func _shape(points: Array, color: Color, edge: Color) -> void:
	var path := PackedVector2Array(points)
	_figure.draw_colored_polygon(path, color)
	path.append(path[0])
	_figure.draw_polyline(path, edge, 4, true)
