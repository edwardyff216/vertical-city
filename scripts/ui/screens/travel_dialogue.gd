extends Control
## Shared staging for a station conversation or a conversation during travel.

const LocalActor = preload("res://scripts/ui/screens/location_actor.gd")
const HEROES := {
	STS.CharacterClass.IRONCLAD: preload("res://assets/characters/heroes/s_01/idle_1.png"),
	STS.CharacterClass.DEFECT: preload("res://assets/characters/heroes/m_21/idle_1.png"),
	STS.CharacterClass.SILENT: preload("res://assets/characters/heroes/s_07/idle_1.png"),
}

const PAPER := Color("eceee4")
const FRAME := Color("39525e")
const SPEECH := Color("bdd8d0")
const INK := Color("15272bed")
static var _hero_frames: Dictionary[int, AtlasTexture] = {}
static var _headshots: Dictionary[String, Texture2D] = {}
var choices := VBoxContainer.new()
var _exit := HBoxContainer.new()


func present(run: RunState, actor_role: String, speaker: String, narration: String, line: String, tint: Color) -> void:
	var shade := ColorRect.new()
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	shade.color = Color("0a1619a9")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var actor: Texture2D = LocalActor.Patrol if actor_role == "patrol" else LocalActor.worker_art(actor_role)
	_portrait(hero_art(run.character_class), Rect2(0.025, 0.18, 0.32, 0.77))
	_portrait(actor, Rect2(0.65, 0.18, 0.325, 0.76)).modulate = Color.WHITE.lerp(tint, 0.23)
	_text_plate(narration, Rect2(0.35, 0.145, 0.30, 0.0), PAPER, FRAME, Color("243235"), 25)
	if not line.is_empty():
		var speech: Label = _text_plate(line, Rect2(0.44, 0.295, 0.28, 0.0), SPEECH, FRAME, INK, 27)
		var tail := Polygon2D.new()
		tail.color = SPEECH
		tail.polygon = PackedVector2Array([Vector2(-3, -11), Vector2(18, -9), Vector2(-3, 10)])
		var plate: Control = speech.get_parent()
		plate.add_child(tail)
		var place_tail := func() -> void: tail.position = Vector2(plate.size.x, plate.size.y * 0.56)
		plate.resized.connect(place_tail)
		place_tail.call()
	var duty: String = str({"patrol": "巡检设备", "clerk": "值班岗位", "worker": "泵站工班"}[actor_role])
	var identity: Label = _text_plate(speaker + "\n" + duty, Rect2(0.81, 0.79, 0.16, 0.0), INK, tint, PAPER, 21)
	identity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var seal := Control.new()
	seal.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(seal)
	_place(seal, Rect2(0.78, 0.775, 0.045, 0.073))
	seal.draw.connect(_draw_portrait_seal.bind(seal, headshot(actor_role, actor), tint))
	seal.resized.connect(seal.queue_redraw)
	choices.add_theme_constant_override("separation", 8)
	add_child(choices)
	_place(choices, Rect2(0.34, 0.815, 0.32, 0.0))
	add_child(_exit)
	_exit.alignment = BoxContainer.ALIGNMENT_CENTER
	_place(_exit, Rect2(0.37, 0.895, 0.26, 0.0))


func action(id: String, title: String, activate: Callable, is_exit: bool = false) -> Button:
	var entry := Button.new()
	entry.name = id
	entry.text = title
	entry.custom_minimum_size = Vector2(175, 52)
	style_scene_action(entry, is_exit)
	(_exit if is_exit else choices).add_child(entry)
	entry.pressed.connect(activate)
	return entry


static func style_scene_action(entry: Button, small: bool = false) -> void:
	ThemeFactory.apply_styled_button(entry, "primary", 22 if small else 23)
	for variant: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		entry.add_theme_stylebox_override(variant, StyleBoxEmpty.new())
	var metal := Control.new()
	metal.show_behind_parent = true
	metal.mouse_filter = MOUSE_FILTER_IGNORE
	entry.add_child(metal)
	metal.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	metal.draw.connect(_draw_action.bind(entry, metal))
	metal.resized.connect(metal.queue_redraw)
	entry.mouse_entered.connect(metal.queue_redraw)
	entry.mouse_exited.connect(metal.queue_redraw)
	entry.focus_entered.connect(metal.queue_redraw)
	entry.focus_exited.connect(metal.queue_redraw)
	entry.button_down.connect(metal.queue_redraw)
	entry.button_up.connect(metal.queue_redraw)


static func _draw_action(entry: Button, metal: Control) -> void:
	var edge := Color("8eb3a7")
	var fill := Color("254448")
	if entry.is_hovered() or entry.has_focus():
		edge = Color("b6d5c8")
		fill = Color("36585a")
	if entry.button_pressed:
		fill = Color("192e33")
	var width: float = metal.size.x
	var height: float = metal.size.y
	var corners := PackedVector2Array([Vector2(1, 11), Vector2(12, 1), Vector2(width - 1, 1),
		Vector2(width - 1, height - 11), Vector2(width - 12, height - 1), Vector2(1, height - 1), Vector2(1, 11)])
	metal.draw_colored_polygon(corners, fill)
	metal.draw_polyline(corners, edge, 2, true)


static func hero_art(character: int) -> Texture2D:
	if not _hero_frames.has(character):
		var source: Texture2D = HEROES.get(character, HEROES[STS.CharacterClass.IRONCLAD])
		var frame := AtlasTexture.new()
		frame.atlas = source
		frame.region = source.get_image().get_used_rect()
		frame.filter_clip = true
		_hero_frames[character] = frame
	return _hero_frames[character]


static func headshot(id: String, source: Texture2D) -> Texture2D:
	if not _headshots.has(id):
		var image: Image = source.get_image()
		var body: Rect2i = image.get_used_rect()
		var side: int = maxi(1, mini(body.size.x, roundi(body.size.y * 0.33)))
		var origin := Vector2i(body.get_center().x - side / 2, body.position.y)
		_headshots[id] = ImageTexture.create_from_image(image.get_region(Rect2i(origin, Vector2i(side, side))))
	return _headshots[id]


func _portrait(texture: Texture2D, area: Rect2) -> TextureRect:
	var art := TextureRect.new()
	art.texture = texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(art)
	_place(art, area)
	return art


func _draw_portrait_seal(seal: Control, art: Texture2D, tint: Color) -> void:
	var center: Vector2 = seal.size * 0.5
	var radius: float = minf(center.x, center.y) - 1.0
	var portrait: Vector2 = art.get_size() * (radius * 1.65 / maxf(art.get_width(), art.get_height()))
	seal.draw_circle(center, radius, INK, true, -1.0, true)
	seal.draw_texture_rect(art, Rect2(center - portrait * 0.5, portrait), false)
	seal.draw_arc(center, radius, 0.0, TAU, 32, tint.lightened(0.18), 3.0, true)


func _text_plate(message: String, area: Rect2, fill: Color, edge: Color, ink: Color, text_size: int) -> Label:
	var plate := PanelContainer.new()
	plate.mouse_filter = MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", ThemeFactory.create_panel_style(fill, edge, 2, 6, 4, 21, 13))
	add_child(plate)
	_place(plate, area)
	var text := Label.new()
	text.mouse_filter = MOUSE_FILTER_IGNORE
	text.text = message
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", text_size)
	text.add_theme_constant_override("outline_size", 0)
	text.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	text.add_theme_color_override("font_color", ink)
	plate.add_child(text)
	return text


func _place(control: Control, area: Rect2) -> void:
	control.set_anchor_and_offset(SIDE_RIGHT, area.end.x, 0)
	control.set_anchor_and_offset(SIDE_BOTTOM, area.end.y, 0)
	control.set_anchor_and_offset(SIDE_LEFT, area.position.x, 0)
	control.set_anchor_and_offset(SIDE_TOP, area.position.y, 0)
