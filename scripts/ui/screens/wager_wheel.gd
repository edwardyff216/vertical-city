extends Control

const SEGMENTS := ["60 CR", "稀有牌", "遗物", "思想钢印", "损伤"]
var stop_angle: float = 0.0
var result: int = -1
var angle: float = 0.0:
	set(value):
		angle = value
		queue_redraw()


func _ready() -> void:
	custom_minimum_size = Vector2(260, 236)
	mouse_filter = MOUSE_FILTER_IGNORE
	accessibility_name = "转盘奖格：" + "、".join(SEGMENTS)


func reveal(index: int, animated: bool) -> void:
	result = index
	stop_angle = -TAU * index / SEGMENTS.size() if index >= 0 else 0.0
	if not animated:
		angle = stop_angle
		return
	var spin: Tween = create_tween()
	spin.tween_property(self, "angle", stop_angle + TAU * 2, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var center: Vector2 = Vector2(size.x * 0.5, size.y * 0.5 + 5)
	var radius: float = minf(103.0, size.y * 0.44)
	var count: int = SEGMENTS.size()
	var font: Font = ThemeFactory.get_cn_font(true)
	for i: int in count:
		var middle: float = -PI / 2 + angle + i * TAU / count
		var poly: PackedVector2Array = PackedVector2Array([center])
		for j: int in range(15):
			var theta: float = middle + (j / 14.0 - 0.5) * TAU / count
			poly.append(center + Vector2.from_angle(theta) * radius)
		var fill: Color = Color("67523b") if i < 3 else Color("653d40")
		draw_colored_polygon(poly, fill)
		draw_line(center, poly[1], Color("b6976f"), 2, true)
		var point: Vector2 = center + Vector2.from_angle(middle) * radius * 0.65
		draw_string(font, point + Vector2(-39, 7), SEGMENTS[i], HORIZONTAL_ALIGNMENT_CENTER, 78, 20, ThemeFactory.TEXT_CREAM)
	draw_arc(center, radius, 0, TAU, 80, ThemeFactory.BORDER_GOLD, 3, true)
	var tip: Vector2 = center + Vector2(0, -radius + 10)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-7,-18), tip + Vector2(7,-18)]), ThemeFactory.TEXT_GOLD)
