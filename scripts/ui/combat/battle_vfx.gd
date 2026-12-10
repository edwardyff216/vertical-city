extends Control
const UI = preload("res://scripts/ui/combat/battle_ui_style.gd")
var _effects: Array[Dictionary] = []
var _italic := FontVariation.new()
var _impact := ColorRect.new()
var _impact_material := ShaderMaterial.new()
var _frames_left: int = 0
var _shake_tween: Tween
var _target: Control

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_italic.base_font = ThemeFactory.get_cn_font(true)
	_italic.variation_transform = Transform2D(Vector2.RIGHT, Vector2(-0.20, 1), Vector2.ZERO)
	_impact_material.shader = preload("res://shaders/battle_impact_frame.gdshader")
	_impact.material = _impact_material
	_impact.mouse_filter = MOUSE_FILTER_IGNORE
	_impact.hide()
	add_child(_impact)
	_impact.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	RenderingServer.frame_post_draw.connect(_after_render)

func _after_render() -> void:
	if _frames_left == 0:
		return
	_frames_left -= 1
	_impact_material.set_shader_parameter("inverted", true)
	if _frames_left == 0:
		_impact.hide()

func impact_frame() -> void:
	if _frames_left > 0:
		return
	_frames_left = 2
	_impact_material.set_shader_parameter("inverted", false)
	_impact.show()

func bind_shake_target(target: Control) -> void:
	_target = target

func shake(amount: float, seconds: float) -> void:
	if _target == null or not bool(UIHelpers.get_game_settings().get("screen_shake")):
		return
	if _shake_tween:
		_shake_tween.kill()
	var amount_px: float = clampf(amount, 2, 10)
	var duration: float = clampf(seconds, 0.05, 0.18)
	_target.position = Vector2(amount_px, 0)
	_shake_tween = create_tween()
	_shake_tween.tween_property(_target, "position", Vector2(-amount_px * 0.45, 0), duration * 0.42)
	_shake_tween.tween_property(_target, "position", Vector2.ZERO, duration * 0.58)

func _add(kind: String, pos: Vector2, tint: Color, seconds: float, origin: Vector2 = Vector2.ZERO, message: String = "") -> void:
	_effects.append({"kind":kind, "point":pos, "origin":origin, "color":tint, "life":seconds, "duration":seconds, "message":message})
	queue_redraw()

func hit(origin: Vector2, point: Vector2, is_attack: bool, blocked: bool, effect: String) -> void:
	if is_attack:
		match effect:
			"pulse_band":
				_add("band", point, UI.YELLOW, 0.20, origin)
			"slash_arc", "heavy_cleave":
				_add("slash", point, UI.PAPER, 0.16, origin)
			"drone_laser", "drone_laser_heavy":
				_add(effect, point, UI.accent(STS.CharacterClass.DEFECT), 0.20, origin)
			"blade_light", "blade_heavy":
				_add(effect, point, UI.accent(STS.CharacterClass.SILENT), 0.18, origin)
			_:
				_add("ribbon", point, UI.YELLOW, 0.14, origin)
	_add("shield" if blocked else "impact", point, Color("#bbe0ec") if blocked else UI.PAPER, 0.19)
	shake(4, 0.10)

func shield(point: Vector2, tint: Color = Color("#bbe0ec")) -> void:
	_add("shield", point, tint, 0.25)

func reload(point: Vector2, tint: Color = UI.SIGNAL) -> void:
	_add("reload", point, tint, 0.23)

func floating(point: Vector2, message: String, tint: Color, style: String) -> void:
	_add("damage" if style == "damage" or message.begins_with("-") else "text", point, tint, 0.58, Vector2.ZERO, message)

func _process(delta: float) -> void:
	if _effects.is_empty():
		return
	for i: int in range(_effects.size() - 1, -1, -1):
		var item: Dictionary = _effects[i]
		item.life = float(item.life) - delta
		if float(item.life) <= 0:
			_effects.remove_at(i)
	queue_redraw()

func _draw() -> void:
	for item: Dictionary in _effects:
		var point: Vector2 = item.point
		var tint: Color = item.color
		var t: float = 1.0 - float(item.life) / float(item.duration)
		match str(item.kind):
			"ribbon", "band":
				var origin: Vector2 = item.origin
				var side: Vector2 = origin.direction_to(point).orthogonal()
				var width: float = 6.0 * (1.0 - t)
				if width > 0.01:
					draw_colored_polygon(PackedVector2Array([origin, origin.lerp(point, 0.2) + side * width, point, origin.lerp(point, 0.7) - side * width * 0.45]), tint)
				if item.kind == "band":
					for i: int in [-1, 1]:
						var offset: Vector2 = side * i * (8.0 + t * 20.0)
						draw_line(origin.lerp(point, 0.13) + offset, point + offset, UI.PAPER, 2.0, true)
			"slash":
				var shift := Vector2(27, -35)
				draw_colored_polygon(PackedVector2Array([point - shift, point + Vector2(-7, -8), point + shift, point + Vector2(6, 3)]), tint)
			"drone_laser", "drone_laser_heavy":
				var origin: Vector2 = item.origin
				var side := origin.direction_to(point).orthogonal()
				var heavy: bool = item.kind == "drone_laser_heavy"
				var width: float = (9.0 if heavy else 4.3) * (1.0 - t * 0.8)
				_beam(origin, point, side, width, tint)
				_beam(origin, point, side, width * 0.32, UI.CRYSTAL)
				if heavy:
					for sign_i: int in [-1, 1]:
						var rail: Vector2 = side * width * 1.65 * sign_i
						draw_line(origin, origin.lerp(point, 0.15) + rail, tint, 2)
						draw_line(origin.lerp(point, 0.24) + rail, point, tint, 2)
			"blade_light", "blade_heavy":
				_blade_cut(item.origin, point, item.kind == "blade_heavy", tint, t)
			"reload":
				for i: int in range(3):
					draw_rect(Rect2(point + Vector2(i * 14.0 - 20.0, -12.0 - t * 24.0), Vector2(6, 19)), tint)
			"impact":
				for i: int in range(5):
					var direction := Vector2.from_angle(TAU * i / 5.0 + 0.3)
					var root: Vector2 = point + direction * (6 + 9 * t)
					draw_colored_polygon(PackedVector2Array([root + direction.orthogonal() * 3.5, point + direction * (24 + 26 * t), root - direction.orthogonal() * 3.5]), tint)
			"shield":
				var width: float = 25 + 12 * t
				draw_polyline(PackedVector2Array([point + Vector2(-width, -18), point + Vector2(-width, 14), point + Vector2(0, 30), point + Vector2(width, 14), point + Vector2(width, -18)]), tint, 3, true)
			"damage", "text":
				tint.a = clampf((1.0 - t) * 4.0, 0, 1)
				var big: bool = item.kind == "damage"
				draw_string(_italic, point + Vector2(12, -10 - t * 66.0), str(item.message), HORIZONTAL_ALIGNMENT_LEFT, -1, 74 if big else 27, tint)

func _beam(origin: Vector2, point: Vector2, side: Vector2, width: float, tint: Color) -> void:
	draw_colored_polygon(PackedVector2Array([origin + side * width, point + side * width * 0.55, point - side * width * 0.55, origin - side * width]), tint)

func _blade_cut(origin: Vector2, point: Vector2, heavy: bool, tint: Color, t: float) -> void:
	var radius := 108.0 if heavy else 76.0
	var direction := -1.0 if heavy else 1.0
	var tip := point + Vector2(radius * 0.67, -direction * radius * 0.85)
	var control := point * 2.0 - (origin + tip) * 0.5
	var outline := PackedVector2Array([origin])
	var prev: Vector2 = origin
	var prev_inner: Vector2 = origin
	for i: int in range(1, 15):
		var u := float(i) / 14.0
		var edge := origin.lerp(control, u).lerp(control.lerp(tip, u), u)
		var inner := edge + Vector2(radius * 0.25, direction * radius * 0.35) * (2.0 * u * (1.0 - u)) * (1.0 - t)
		outline.append(edge)
		draw_primitive(PackedVector2Array([prev, edge, inner, prev_inner]), PackedColorArray([tint]), PackedVector2Array())
		prev = edge
		prev_inner = inner
	draw_polyline(outline, UI.BLADE_LIME, 2, true)
	if heavy:
		draw_line(point + Vector2(-radius * 0.66, direction * radius * 0.38), tip, UI.PAPER, 3, true)
