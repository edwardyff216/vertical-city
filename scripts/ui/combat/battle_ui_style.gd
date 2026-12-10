extends RefCounted

const INK := Color("#12151b")
const PAPER := Color("#f1f2ed")
const MUTED := Color("#a5adb1")
const RULE := Color("#5c656b")
const SIGNAL := Color("#d2ff3c")
const YELLOW := Color("#ffbf35")
const CRYSTAL := Color("#ade8f4")
const BLADE_LIME := Color("#b6f456")
static var _mono: SystemFont
static var _display: SystemFont
static var _icons: Dictionary = {}
static var _plates: Dictionary = {}

const CARD_ART := {
	"bullet_tracer": "attack/aimed_shot", "pulse_band": "attack/pulse",
	"shield_hex": "skill/barrier", "reload_slide": "skill/reload",
	"drone_laser":"attack/drone_laser", "drone_laser_heavy":"attack/drone_laser_heavy",
	"drone_guard":"skill/drone_guard", "drone_sync":"skill/drone_sync",
	"slash_arc":"attack/slash_arc", "heavy_cleave":"attack/heavy_cleave",
	"blade_guard":"skill/blade_guard", "blade_ready":"skill/blade_ready"
}

static func accent(character: int) -> Color:
	match character:
		STS.CharacterClass.IRONCLAD: return YELLOW
		STS.CharacterClass.SILENT: return Color("#e44355")
		STS.CharacterClass.DEFECT: return Color("#819bff")
		_: return STS.get_character_color(character)

static func energy_fill(character: int) -> Color:
	match character:
		STS.CharacterClass.IRONCLAD: return YELLOW
		STS.CharacterClass.DEFECT: return CRYSTAL
		STS.CharacterClass.SILENT: return BLADE_LIME
		_: return PAPER

static func mono() -> Font:
	if _mono == null:
		_mono = SystemFont.new()
		_mono.font_names = PackedStringArray(["IBM Plex Mono", "Menlo", "Consolas", "DejaVu Sans Mono"])
		_mono.fallbacks = [ThemeFactory.get_cn_font()]
	return _mono

static func display() -> Font:
	if _display == null:
		_display = SystemFont.new()
		_display.font_names = PackedStringArray(["Inter", "Helvetica Neue", "Arial", "DejaVu Sans"])
		_display.font_weight = 900
	return _display

static func plate(effect: String) -> Texture2D:
	if not CARD_ART.has(effect):
		return null
	if not _plates.has(effect):
		var uri: String = "res://assets/cards/illustrations/" + str(CARD_ART[effect]) + ".svg"
		if ResourceLoader.exists(uri):
			_plates[effect] = ResourceLoader.load(uri)
		elif FileAccess.file_exists(uri):
			var source := Image.new()
			if source.load_svg_from_string(FileAccess.get_file_as_string(uri)) == OK:
				_plates[effect] = ImageTexture.create_from_image(source)
	return _plates.get(effect)

static func box(fill: Color, edge: Color, width: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.content_margin_left = 9
	style.content_margin_right = 9
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style

static func button(node: Button, primary: bool = false) -> void:
	var normal: Color = PAPER if primary else INK
	node.flat = false
	node.add_theme_stylebox_override("normal", box(normal, PAPER if primary else RULE))
	for state: String in ["hover", "pressed", "hover_pressed"]:
		node.add_theme_stylebox_override(state, box(SIGNAL, SIGNAL))
	var focus := box(Color.TRANSPARENT, SIGNAL, 2)
	node.add_theme_stylebox_override("focus", focus)
	node.add_theme_stylebox_override("disabled", box(INK, RULE))
	node.add_theme_color_override("font_color", INK if primary else PAPER)
	node.add_theme_color_override("font_hover_color", INK)
	node.add_theme_color_override("font_pressed_color", INK)
	node.add_theme_color_override("font_disabled_color", MUTED)
	node.add_theme_constant_override("outline_size", 0)
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

static func icon(key: String) -> Texture2D:
	if _icons.has(key):
		return _icons[key]
	var paths := {
		"map": '<path d="M2 5l6-3 8 3 6-3v17l-6 3-8-3-6 3zM8 2v17m8-14v17"/>',
		"deck": '<path d="M3 7h14v15H3zM7 3h14v15"/>',
		"settings": '<path d="M2 6h12m4 0h4M2 12h4m4 0h12M2 18h13m4 0h3M14 3v6M6 9v6m9 0v6"/>',
		"attack": '<path d="M2 19L15 6h7l-4 8L7 19zM5 15l4 4m-3-1-3 3"/>',
		"skill": '<path d="M12 2l9 4v7l-9 9-9-9V6zM7 8h10m-10 4h10"/>',
		"power": '<path d="M14 2L5 14h6l-1 8 10-14h-7z"/>',
		"status": '<path d="M2 12h4l3-7 5 14 3-7h5"/>',
		"curse": '<path d="M3 3l18 18M3 21L21 3M9 2h6v20H9z"/>'
	}
	var xml: String = '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 24 24"><g fill="none" stroke="#f1f2ed" stroke-width="1.6" stroke-linejoin="miter">%s</g></svg>' % str(paths.get(key, paths.attack))
	var image := Image.new()
	image.load_svg_from_string(xml)
	var texture := ImageTexture.create_from_image(image)
	_icons[key] = texture
	return texture
