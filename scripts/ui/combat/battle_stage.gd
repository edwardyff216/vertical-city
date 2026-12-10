extends Control
## The brightness transform is confined to the environment material; HUD and actors are siblings.
signal stencil_rect_changed

const ART := "res://assets/backgrounds/battle/lower/diesel_pump/stage.svg"
const STENCIL := "res://assets/backgrounds/battle/lower/diesel_pump/floor_stencil.svg"
const STENCIL_ORIGIN := Vector2(259, 154)
const STENCIL_DROP_PX := 14.0
const STENCIL_MARGIN_PX := 8.0
const GROUND_Y := 0.59
const PLATFORM_EDGE := 625.0 / 900.0
const Floors = preload("res://scripts/data/tower_floors.gd")
const UI = preload("res://scripts/ui/combat/battle_ui_style.gd")
var _environment: TextureRect
var _stencil: TextureRect
var _top_bar: Control
var _tower_art := preload("res://scripts/ui/combat/tower_backdrop.gd").new()
var _inscription := Control.new()
var _floor_number: int = 1
var _floor_data: Dictionary = {}

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	var base := ColorRect.new()
	base.color = Color("#0e1116")
	add_child(base)
	base.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	base.mouse_filter = MOUSE_FILTER_IGNORE
	_environment = _make_plate(ART)
	_tower_art.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_tower_art)
	_stencil = _make_plate(STENCIL)
	_inscription.mouse_filter = MOUSE_FILTER_IGNORE
	_inscription.draw.connect(_draw_inscription)
	add_child(_inscription)
	_apply_floor()
	var bar_layer: Node = get_node_or_null("../../../TopBarLayer")
	if bar_layer and bar_layer.get_child_count() > 0:
		_top_bar = bar_layer.get_child(0) as Control
		if _top_bar:
			_top_bar.resized.connect(_place_art)
	resized.connect(_place_art)
	get_viewport().size_changed.connect(_place_art)
	_place_art()

func set_floor(number: int) -> void:
	var valid_number: int = clampi(number, 1, Floors.COUNT)
	if _floor_number == valid_number:
		return
	_floor_number = valid_number
	if is_node_ready():
		_apply_floor()

func _apply_floor() -> void:
	_floor_data = Floors.by_number(_floor_number)
	_environment.visible = _floor_number == 1
	_stencil.visible = _floor_number == 1
	_tower_art.set_floor(_floor_number)
	_inscription.visible = _floor_number > 1
	_inscription.queue_redraw()

func _draw_inscription() -> void:
	var bounds: Vector2 = _inscription.size
	if bounds.y <= 0 or _floor_data.is_empty():
		return
	var tint: Color = _floor_data.accent
	_inscription.draw_set_transform(Vector2.ZERO, 0.0, bounds / Vector2(185, 114))
	_inscription.draw_string(UI.display(), Vector2(0, 75), str(_floor_data.id), HORIZONTAL_ALIGNMENT_LEFT, 185, 81, tint.darkened(0.46))
	_inscription.draw_string(ThemeFactory.get_cn_font(true), Vector2(0, 105), str(_floor_data.name_cn), HORIZONTAL_ALIGNMENT_LEFT, 185, 17, tint.darkened(0.10))
	_inscription.draw_line(Vector2(0, 112), Vector2(180, 112), tint.darkened(0.37), 2.0)

func _make_plate(path: String) -> TextureRect:
	var plate := TextureRect.new()
	if ResourceLoader.exists(path):
		plate.texture = load(path) as Texture2D
	elif FileAccess.file_exists(path):
		var image := Image.new()
		if image.load_svg_from_string(FileAccess.get_file_as_string(path)) == OK:
			plate.texture = ImageTexture.create_from_image(image)
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode = TextureRect.STRETCH_SCALE
	plate.mouse_filter = MOUSE_FILTER_IGNORE
	var matte := ShaderMaterial.new()
	matte.shader = preload("res://shaders/battle_stage.gdshader")
	plate.material = matte
	add_child(plate)
	return plate

func _place_art() -> void:
	# A viewport resize may arrive after the event router has detached this battle.
	if not is_inside_tree():
		return
	var viewport := get_viewport()
	if viewport == null or _environment.texture == null or size.x <= 0 or size.y <= 0:
		return
	var original: Vector2 = _environment.texture.get_size()
	var cover: float = maxf(size.x / original.x, size.y / original.y)
	_environment.size = original * cover
	_environment.position = Vector2((size.x - _environment.size.x) * 0.5, size.y * GROUND_Y - _environment.size.y * PLATFORM_EDGE)
	_tower_art.size = _environment.size
	_tower_art.position = _environment.position
	if _stencil.texture == null:
		return
	var previous := _stencil.get_rect()
	var to_pixels: Transform2D = viewport.get_final_transform() * get_global_transform_with_canvas()
	var pixels: Vector2 = to_pixels.get_scale().abs().max(Vector2(0.001, 0.001))
	var margin := Vector2.ONE * STENCIL_MARGIN_PX / pixels
	var top := margin.y
	if is_instance_valid(_top_bar) and _top_bar.is_visible_in_tree():
		top += maxf(0.0, _top_bar.get_global_rect().end.y - get_global_rect().position.y)
	var available := Vector2(maxf(1, size.x - 2.0 * margin.x), maxf(1, size.y - top - margin.y))
	var sheet_size := _stencil.texture.get_size()
	_stencil.size = sheet_size * minf(cover, minf(available.x / sheet_size.x, available.y / sheet_size.y))
	var anchor := _environment.position + STENCIL_ORIGIN * cover + Vector2(0, STENCIL_DROP_PX / pixels.y)
	var lower := Vector2(margin.x, top)
	_stencil.position = anchor.clamp(lower, lower.max(size - margin - _stencil.size))
	_inscription.size = _stencil.size
	_inscription.position = _stencil.position
	# Both plates use the same vignette, sampled in the background's original coordinates.
	var uv := (_stencil.position - _environment.position) / _environment.size
	var span := _stencil.size / _environment.size
	(_stencil.material as ShaderMaterial).set_shader_parameter("stage_region", Vector4(uv.x, uv.y, span.x, span.y))
	if not previous.is_equal_approx(_stencil.get_rect()):
		stencil_rect_changed.emit()

## Painted floor identification in this stage's local coordinates.
func get_stencil_rect() -> Rect2:
	if not is_visible_in_tree() or not is_instance_valid(_stencil) or _stencil.texture == null:
		return Rect2()
	return _stencil.get_rect().intersection(Rect2(Vector2.ZERO, size))
