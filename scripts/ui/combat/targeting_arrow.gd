class_name TargetingArrow
extends Control

var origin: Vector2 = Vector2.ZERO
var destination: Vector2 = Vector2.ZERO
var target_valid: bool = false


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()


func aim(start: Vector2, end: Vector2, valid: bool) -> void:
	origin = start
	destination = end
	target_valid = valid
	show()
	queue_redraw()


func _draw() -> void:
	var delta: Vector2 = destination - origin
	if delta.length() < 18.0:
		return
	var c1: Vector2 = origin + Vector2(0, -delta.length() * 0.46)
	var c2: Vector2 = destination - Vector2(delta.x * 0.3, 70)
	var points := PackedVector2Array()
	for i: int in range(26):
		points.append(origin.bezier_interpolate(c1, c2, destination, float(i) / 25.0))
	var tint := Color("#d2ff3c") if target_valid else Color("#f1f2ed")
	draw_polyline(points, tint, 2, true)
	var direction: Vector2 = (destination - points[24]).normalized()
	var base: Vector2 = destination - direction * 27.0
	var wing: Vector2 = direction.orthogonal() * 13.0
	draw_colored_polygon(PackedVector2Array([destination, base + wing, base - wing]), tint)
