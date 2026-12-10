extends Control
## F00 equipment positions. The reader owns the scene backdrop.

const LIFT := Vector2(0.39, 0.45)
const DOOR := Vector2(0.68, 0.20)
const BENCH := Vector2(0.08, 0.76)
const RADIO := Vector2(0.61, 0.76)
const SURVEY := Color("#85958E")
const SIGNAL := Color("#D2FF3C")


func _ready() -> void:
	name = "HideoutPlan"
	mouse_filter = MOUSE_FILTER_IGNORE
	var stage := get_parent() as Control
	stage.resized.connect(_fit_stage)
	_fit_stage()
	var title := _caption("藏身处设备位置", 25, SURVEY)
	add_child(title)
	_station(LIFT, "中央电梯井", "上行至 F01", Color("#E2E4E8"))
	_station(DOOR, "防爆门", "锁闭", Color("#DFC2AF"))
	_station(BENCH, "工作台", "配装与校准", Color("#E2E4E8"))
	_station(RADIO, "老式军用无线电", "西西弗斯 · 接收中", SIGNAL)


func _fit_stage() -> void:
	if not is_inside_tree():
		return
	var stage := get_parent() as Control
	custom_minimum_size = Vector2(minf(stage.size.x * 0.87, 1120.0), minf(stage.size.y * 0.74, 600.0))
	queue_redraw()


func _station(point: Vector2, title: String, status: String, tone: Color) -> void:
	var label := VBoxContainer.new()
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_constant_override("separation", 2)
	add_child(label)
	label.anchor_left = point.x
	label.anchor_right = point.x
	label.anchor_top = point.y
	label.anchor_bottom = point.y
	label.offset_left = 18
	label.offset_top = -17
	label.add_child(_caption(title, 32, tone, true))
	label.add_child(_caption(status, 22, Color("#B6C1BD")))


func _caption(value: String, font_size: int, tone: Color, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", ThemeFactory.get_cn_font(bold))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tone)
	label.add_theme_color_override("font_shadow_color", Color("#101918"))
	label.add_theme_constant_override("shadow_outline_size", 3)
	return label


func _draw() -> void:
	var line := Color("#74847E")
	draw_line(Vector2(0.0, 44.0), Vector2(175.0, 44.0), SURVEY, 2.0, true)
	# The upper passage connects the shaft to the locked door. The bench and
	# its receiver are on the same service branch below the lift.
	var junction := Vector2(LIFT.x, 0.62)
	for end: Vector2 in [BENCH, RADIO]:
		var corner := Vector2(end.x, junction.y)
		draw_polyline(PackedVector2Array([junction * size, corner * size, end * size]), line, 2.0, true)
	draw_line(LIFT * size, junction * size, line, 2.0, true)
	draw_polyline(PackedVector2Array([LIFT * size, Vector2(LIFT.x, DOOR.y) * size, DOOR * size]), line, 2.0, true)
	for site: Vector2 in [LIFT, DOOR, BENCH, RADIO]:
		var center := site * size
		draw_circle(center, 8.0, Color("#1D2623"), true, -1, true)
		draw_circle(center, 7.0, SIGNAL if site == RADIO else SURVEY, false, 2.0, true)
