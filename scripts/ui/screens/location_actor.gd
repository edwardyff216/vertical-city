extends Button
## An interactive character occupies the same hit area as its illustration.

const Patrol = preload("res://assets/characters/enemies/normal/pump_sentinel/idle.png")
const ShiftCrew = preload("res://assets/characters/locations/f01_shift_crew.png")
var _kind: String
var _tint: Color
var _figure := Control.new()
var _tag := Label.new()
var _worker_art: AtlasTexture
var keyboard_hint: bool = false


func present(kind: String, title: String, tint: Color) -> void:
	_kind = kind
	_tint = tint
	if _kind != "patrol":
		_worker_art = worker_art(_kind)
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
	_tag.text = title
	_tag.mouse_filter = MOUSE_FILTER_IGNORE
	_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag.add_theme_font_size_override("font_size", 24)
	add_child(_tag)
	_tag.anchor_right = 0.88
	_tag.anchor_left = 0.12
	_tag.anchor_bottom = 0.89
	_tag.anchor_top = 0.89
	mouse_entered.connect(refresh_highlight)
	mouse_exited.connect(refresh_highlight)
	focus_entered.connect(refresh_highlight)
	focus_exited.connect(refresh_highlight)
	refresh_highlight()


static func worker_art(role: String) -> AtlasTexture:
	var half_width: float = ShiftCrew.get_width() * 0.5
	var left: float = 0.0 if role == "clerk" else half_width
	var art := AtlasTexture.new()
	art.atlas = ShiftCrew
	art.region = Rect2(left, 0, half_width, ShiftCrew.get_height())
	art.filter_clip = true
	return art


func refresh_highlight() -> void:
	var active: bool = _highlighted()
	_tag.visible = active
	_tag.add_theme_color_override("font_color", Color("ffe0a0"))
	_tag.add_theme_stylebox_override("normal", ThemeFactory.create_badge_style(
		Color("263b3c") if active else Color("101921dd"), 4))
	_figure.queue_redraw()


func _highlighted() -> bool:
	return has_focus() if keyboard_hint else is_hovered()


func _draw_figure() -> void:
	var space: Vector2 = _figure.size
	var center: Vector2 = space * Vector2(0.5, 0.95)
	var scale_value: float = minf(space.x / 240.0, space.y / 285.0)
	var highlighted: bool = _highlighted()
	_figure.draw_set_transform(center, 0.0, Vector2.ONE * scale_value)
	var signal_color := Color("e6b775") if highlighted else Color("88b3b0")
	if highlighted:
		var ring := PackedVector2Array()
		for i: int in range(33):
			ring.append(Vector2.RIGHT.rotated(i * TAU / 32.0) * Vector2(74.0, 13.0))
		_figure.draw_polyline(ring, signal_color, 3.0, true)
	var beacon := Vector2(0, -270)
	_figure.draw_circle(beacon, 15, Color("162a2f"), true, -1.0, true)
	_figure.draw_arc(beacon, 15, 0, TAU, 24, signal_color, 3.0, true)
	_figure.draw_polyline(PackedVector2Array([beacon + Vector2(-7, 0), beacon + Vector2(0, 0),
		beacon + Vector2(0, 5), beacon + Vector2(4, 0), beacon + Vector2(7, 0)]), signal_color, 2.0, true)
	var art: Texture2D = Patrol if _kind == "patrol" else _worker_art
	var stretch: float = 240.0 if _kind == "patrol" else 246.0
	var width: float = 280.0 if _kind == "patrol" else stretch * art.get_width() / art.get_height()
	var rect := Rect2(-width * 0.5, -stretch - 2.0, width, stretch)
	if highlighted:
		# Draw a light edge behind the original alpha silhouette.
		for side: int in range(8):
			var offset: Vector2 = Vector2.RIGHT.rotated(float(side) * TAU / 8.0) * 2.8
			_figure.draw_texture_rect(art, Rect2(rect.position + offset, rect.size), false, Color(1.45, 1.30, 0.84, 0.56))
	_figure.draw_texture_rect(art, rect, false, Color.WHITE.lerp(_tint, 0.28 if _kind == "patrol" else 0.17))
