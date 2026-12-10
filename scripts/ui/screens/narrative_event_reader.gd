extends Control
## Reading column for authored, voiced event pages. Mechanics remain in EventScreen.

const TEXT := Color("#E2E4E8")
const INK := Color("#151819")
const RULE := Color("#414847")
const PAPER := Color("#D9CCA9")
const PRINT := Color("#302D25")
const SEAL := Color("#853B2C")
const PLATE := "res://assets/backgrounds/battle/lower/diesel_pump_station/battle_plate.png"
const Speakers = preload("res://scripts/models/narrative_speaker.gd")

var choices := VBoxContainer.new()
var _reading_scroll := ScrollContainer.new()
var _narration := VBoxContainer.new()
var _serif := SystemFont.new()
var _mono := SystemFont.new()
var _buttons: Array[Button] = []
var _notice: Control
var _heading: Label
var _location: Label
var stage: CenterContainer


func build(title: String, location_cn: String, source: Dictionary) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_serif.font_names = PackedStringArray(["Songti SC", "Noto Serif CJK SC", "SimSun", "DejaVu Serif"])
	_serif.fallbacks = [ThemeFactory.get_cn_font()]
	_mono.font_names = PackedStringArray(["IBM Plex Mono", "Menlo", "Consolas", "DejaVu Sans Mono"])
	_mono.font_weight = 700
	_mono.fallbacks = [ThemeFactory.get_cn_font(true)]
	var scene := Control.new()
	scene.clip_contents = true
	scene.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(scene)
	scene.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	scene.anchor_right = 0.635
	if source.has("notice_cn"):
		_build_setting(scene, source)
	stage = CenterContainer.new()
	stage.name = "StageContent"
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	scene.add_child(stage)
	stage.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	stage.offset_top = 108.0

	var column := PanelContainer.new()
	column.name = "ReadingColumn"
	var shell := ThemeFactory.create_panel_style(INK, RULE, 0, 0, 0, 44, 26)
	shell.border_width_left = 2
	column.add_theme_stylebox_override("panel", shell)
	add_child(column)
	column.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	column.anchor_left = 0.635
	# The run HUD occupies the strip across the two columns.
	column.offset_top = 108.0
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 18)
	column.add_child(stack)

	_location = _label(location_cn, _mono, 21, Color("#B7BEB9"))
	stack.add_child(_location)
	_heading = _label(title, ThemeFactory.get_cn_font(true), 54, TEXT)
	stack.add_child(_heading)
	stack.add_child(_rule(RULE, 2))
	_reading_scroll.name = "ReadingScroll"
	_reading_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_reading_scroll.follow_focus = true
	_reading_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(_reading_scroll)
	var stream := VBoxContainer.new()
	stream.size_flags_horizontal = SIZE_EXPAND_FILL
	stream.add_theme_constant_override("separation", 24)
	_reading_scroll.add_child(stream)
	_narration.add_theme_constant_override("separation", 19)
	stream.add_child(_narration)
	choices.name = "Options"
	choices.add_theme_constant_override("separation", 4)
	stream.add_child(choices)


func _build_setting(scene: Control, source: Dictionary) -> void:
	var wall := ColorRect.new()
	wall.color = Color("#25333B")
	wall.mouse_filter = MOUSE_FILTER_IGNORE
	scene.add_child(wall)
	wall.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var picture := TextureRect.new()
	picture.name = "PumpStation"
	if ResourceLoader.exists(PLATE):
		picture.texture = ResourceLoader.load(PLATE) as Texture2D
	elif FileAccess.file_exists(PLATE):
		var image := Image.load_from_file(PLATE)
		if image != null:
			picture.texture = ImageTexture.create_from_image(image)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	scene.add_child(picture)
	picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	# The foreground is a readable typeset copy of the notice pinned to the pump wall.
	var papers := Control.new()
	_notice = papers
	papers.name = "PostedNotice"
	papers.mouse_filter = MOUSE_FILTER_IGNORE
	scene.add_child(papers)
	papers.set_anchors_and_offsets_preset(PRESET_CENTER)
	papers.offset_left = -234
	papers.offset_right = 230
	papers.offset_top = -233
	papers.offset_bottom = 225
	papers.rotation = -0.021
	for index: int in 2:
		var old := ColorRect.new()
		old.color = [SEAL.darkened(0.18), Color("#AEA694")][index]
		old.mouse_filter = MOUSE_FILTER_IGNORE
		papers.add_child(old)
		old.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		old.position += Vector2(-19 + 9 * index, 10 - 19 * index)
		old.rotation = [-0.050, 0.045][index]

	var sheet := PanelContainer.new()
	var stock := ThemeFactory.create_panel_style(PAPER, PAPER, 0, 0, 8, 36, 40)
	sheet.add_theme_stylebox_override("panel", stock)
	sheet.mouse_filter = MOUSE_FILTER_IGNORE
	papers.add_child(sheet)
	sheet.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var print_box := VBoxContainer.new()
	print_box.add_theme_constant_override("separation", 20)
	sheet.add_child(print_box)
	print_box.add_child(_rule(SEAL, 6))
	var subject: Label = _label(str(source.get("notice_title_cn", "")), ThemeFactory.get_cn_font(true), 45, SEAL)
	print_box.add_child(subject)
	print_box.add_child(_rule(SEAL, 2))
	var notice: Label = _label(str(source.get("notice_cn", "")), _serif, 31, PRINT)
	notice.add_theme_constant_override("line_spacing", 10)
	print_box.add_child(notice)
	var space := Control.new()
	space.size_flags_vertical = SIZE_EXPAND_FILL
	print_box.add_child(space)
	var stamp := Label.new()
	stamp.text = str(source.get("notice_stamp_cn", ""))
	stamp.size_flags_horizontal = SIZE_SHRINK_END
	stamp.label_settings = LabelSettings.new()
	stamp.label_settings.font = ThemeFactory.get_cn_font(true)
	stamp.label_settings.font_size = 30
	stamp.label_settings.font_color = SEAL
	stamp.add_theme_stylebox_override("normal", ThemeFactory.create_panel_style(Color.TRANSPARENT, SEAL, 3, 0, 0, 9, 2))
	print_box.add_child(stamp)


func set_header(title: String, location_cn: String) -> void:
	_heading.text = title
	_location.text = location_cn


func show_page(page_data: Dictionary, description: String = "") -> void:
	if _notice != null:
		_notice.visible = bool(page_data.get("notice_visible", true))
	for container: Container in [_narration, choices, stage]:
		for child: Node in container.get_children():
			container.remove_child(child)
			child.queue_free()
	_buttons.clear()
	var narration: String = str(page_data.get("text_cn", description))
	if not narration.is_empty():
		_narration.add_child(_prose(narration))
	for line: Dictionary in page_data.get("lines", page_data.get("voices", [])):
		var key: String = str(line.get("speakerTag", "NARRATOR"))
		var speech: String = str(line.get("text", line.get("text_cn", "")))
		if key == "NARRATOR" or not Speakers.Tag.has(key):
			_narration.add_child(_prose(speech))
			continue
		var block := VBoxContainer.new()
		block.add_theme_constant_override("separation", 5)
		block.add_child(_voice_header(key))
		block.add_child(_prose(speech))
		_narration.add_child(block)


func _voice_header(key: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var color: Color = Speakers.COLORS[key]
	var badge := PanelContainer.new()
	badge.name = "Badge_" + key
	badge.custom_minimum_size = Vector2(32, 32)
	badge.size_flags_vertical = SIZE_SHRINK_CENTER
	badge.mouse_filter = MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", ThemeFactory.create_panel_style(color.darkened(0.77), color, 1, 2, 0, 0, 0))
	row.add_child(badge)
	var symbol: String = "讯" if key == "SISYPHUS" else Speakers.NAMES[key]
	var glyph := _label(symbol, ThemeFactory.get_cn_font(true), 20, color)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	glyph.autowrap_mode = TextServer.AUTOWRAP_OFF
	badge.add_child(glyph)
	var tag := _label("%s // %s" % [key, Speakers.NAMES[key]], _mono, 20, color)
	tag.name = "Voice_" + key
	tag.size_flags_horizontal = SIZE_EXPAND_FILL
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(tag)
	return row


func add_option(action: String, consequence: String, callback: Callable, enabled: bool = true, disabled_reason: String = "") -> Button:
	var number := _buttons.size() + 1
	var option := Button.new()
	option.name = "Choice%d" % number
	option.set_meta("action_cn", action)
	option.text = "%d.  %s" % [number, action]
	var detail := consequence
	if not enabled and not disabled_reason.is_empty():
		detail = disabled_reason if detail.is_empty() else detail + " / " + disabled_reason
	if not detail.is_empty():
		option.text += "  [%s]" % detail
	option.accessibility_name = option.text
	option.disabled = not enabled
	option.focus_mode = FOCUS_ALL if enabled else FOCUS_NONE
	option.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	option.alignment = HORIZONTAL_ALIGNMENT_LEFT
	option.mouse_default_cursor_shape = CURSOR_POINTING_HAND if enabled else CURSOR_ARROW
	option.custom_minimum_size.y = 56
	option.add_theme_font_override("font", ThemeFactory.get_cn_font())
	option.add_theme_font_size_override("font_size", 22)
	option.add_theme_constant_override("outline_size", 0)
	option.add_theme_constant_override("line_spacing", 3)
	var quiet := ThemeFactory.create_panel_style(INK, RULE, 0, 0, 0, 12, 10)
	quiet.border_width_top = 1
	option.add_theme_stylebox_override("normal", quiet)
	option.add_theme_stylebox_override("disabled", quiet)
	var inverted := ThemeFactory.create_panel_style(TEXT, TEXT, 0, 0, 0, 12, 10)
	for state: String in ["hover", "pressed", "hover_pressed", "focus"]:
		option.add_theme_stylebox_override(state, inverted)
	for state: String in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		option.add_theme_color_override(state, INK)
	option.add_theme_color_override("font_color", TEXT)
	option.add_theme_color_override("font_disabled_color", Color("#969B9B"))
	choices.add_child(option)
	_buttons.append(option)
	option.pressed.connect(callback)
	if enabled:
		option.mouse_entered.connect(option.grab_focus)
	return option


func finish_page() -> void:
	for option: Button in _buttons:
		if not option.disabled:
			option.grab_focus()
			break
	_reading_scroll.set_deferred("scroll_vertical", 0)


func _unhandled_input(event: InputEvent) -> void:
	# Some desktop maps provide D-pad navigation but only keyboard bindings for accept.
	if not is_visible_in_tree() or not event is InputEventJoypadButton:
		return
	var joy := event as InputEventJoypadButton
	if not joy.pressed or joy.button_index != JOY_BUTTON_A or joy.is_action("ui_accept"):
		return
	var focused := get_viewport().gui_get_focus_owner() as Button
	if focused != null and is_ancestor_of(focused) and not focused.disabled:
		get_viewport().set_input_as_handled()
		focused.pressed.emit()


func _prose(value: String) -> Label:
	const SIZE := 26
	var line := _label(value, _serif, SIZE, TEXT)
	line.add_theme_constant_override("line_spacing", roundi(1.7 * SIZE - _serif.get_height(SIZE)))
	return line


func _label(value: String, font: Font, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	return label


func _rule(color: Color, thickness: int) -> ColorRect:
	var line := ColorRect.new()
	line.color = color
	line.custom_minimum_size.y = thickness
	line.mouse_filter = MOUSE_FILTER_IGNORE
	return line
