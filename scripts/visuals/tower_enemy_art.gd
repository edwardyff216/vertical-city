extends RefCounted

const Floors = preload("res://scripts/data/tower_floors.gd")
const INK := Color("181b20")


static func draw_unit(canvas: Node2D, id: String, category: int, time: float) -> bool:
	var floor_number: int = int(id.substr(1, 2)) if id.length() >= 4 and id[0] == "f" and id[3] == "_" else 0
	if floor_number < 1 or floor_number > Floors.COUNT:
		return false
	var paint: Color = Floors.FLOORS[floor_number - 1].accent
	var officer: bool = category == STS.EnemyCategory.BOSS
	var armor: Color = paint.darkened(0.59)
	var body: Vector2 = Vector2(0, -104.0 if officer else -82.0)
	var span: float = 70.0 if officer else (62.0 if category == STS.EnemyCategory.ELITE else 49.0)
	if floor_number == 12:
		_draw_cleric(canvas, body, paint, span, officer)
		return true
	for side: float in [-1.0, 1.0]:
		var ankle := Vector2(side * span * 0.82, -10)
		var shoulder: Vector2 = body + Vector2(side * span * 0.87, -15)
		canvas.draw_line(ankle, body + Vector2(side * span * 0.6, 30), INK, 20.0, true)
		canvas.draw_line(ankle, body + Vector2(side * span * 0.6, 30), armor, 12.0, true)
		canvas.draw_rect(Rect2(ankle + Vector2(-15, -3), Vector2(30, 12)), armor.lightened(0.14))
		canvas.draw_line(shoulder, body + Vector2(side * (span + 15), 17), INK, 24.0, true)
		canvas.draw_circle(shoulder, 15, armor.lightened(0.22))
	var bevel := 16.0 if floor_number in [3, 5, 7, 10, 11] else 26.0
	var hull := PackedVector2Array([
		body + Vector2(-span, -34), body + Vector2(-span + bevel, -57), body + Vector2(span - bevel, -57),
		body + Vector2(span, -34), body + Vector2(span, 30), body + Vector2(span - bevel, 49),
		body + Vector2(-span + bevel, 49), body + Vector2(-span, 30),
	])
	canvas.draw_colored_polygon(hull, armor)
	hull.append(hull[0])
	canvas.draw_polyline(hull, paint, 2.0, true)
	var panel := Rect2(body + Vector2(-span + 10, -45), Vector2((span - 10) * 2, 20))
	canvas.draw_rect(panel, INK)
	canvas.draw_line(panel.get_center() + Vector2(-23, 0), panel.get_center() + Vector2(23, 0), paint.lightened(0.25), 3, true)
	var glow: Color = paint.lightened(0.18 + sin(time * 3.0) * 0.1)
	_draw_floor_motif(canvas, body + Vector2(0, 12), floor_number, glow)
	return true


static func _draw_floor_motif(canvas: Node2D, center: Vector2, floor_number: int, paint: Color) -> void:
	match floor_number:
		1, 2, 6, 8:
			var rings: int = 2 if floor_number in [2, 8] else 1
			for i: int in rings:
				canvas.draw_arc(center, 25.0 - i * 8, 0, TAU, 40, paint, 2.5, true)
			var spokes: int = 8 if floor_number == 8 else (3 if floor_number == 6 else 4)
			for i: int in spokes:
				var arm := Vector2.from_angle(TAU * i / spokes - PI / 2.0)
				canvas.draw_line(center + arm * 6.0, center + arm * 19.0, paint, 3.0, true)
		3, 7, 10, 11:
			var rows: int = 2 if floor_number in [3, 7] else 3
			for row: int in rows:
				for col: int in 4:
					var position := center + Vector2((col - 1.5) * 16, (row - (rows - 1) * 0.5) * 12)
					canvas.draw_rect(Rect2(position - Vector2(6, 4), Vector2(12, 8)), paint.darkened(float((row + col) % 3) * 0.16))
		4:
			canvas.draw_polyline(PackedVector2Array([center + Vector2(-26, 8), center + Vector2(-7, -24), center + Vector2(3, 14), center + Vector2(23, -15)]), paint, 4.0, true)
		5:
			canvas.draw_rect(Rect2(center - Vector2(30, 18), Vector2(60, 36)), paint, false, 2)
			for side: float in [-1.0, 1.0]:
				canvas.draw_arc(center + Vector2(side * 14, 0), 8, 0, TAU, 24, paint, 2, true)
		9:
			for side: float in [-1.0, 1.0]:
				canvas.draw_arc(center + Vector2(side * 12, 0), 18, -PI * 0.55, PI * 1.55, 30, paint, 3, true)


static func _draw_cleric(canvas: Node2D, body: Vector2, paint: Color, span: float, officer: bool) -> void:
	var red := Color("7e3344") if officer else Color("493747")
	var hem := Vector2(0, -6)
	var collar: Vector2 = body - Vector2(0, 35)
	canvas.draw_colored_polygon(PackedVector2Array([collar + Vector2(-25, 0), collar + Vector2(25, 0), hem + Vector2(span, 0), hem - Vector2(span, 0)]), red)
	for side: float in [-1.0, 1.0]:
		canvas.draw_line(collar + Vector2(side * 21, 6), hem + Vector2(side * (span - 13), -8), paint, 3.0, true)
	canvas.draw_circle(collar - Vector2(0, 13), 17, Color("c5a691"))
	var crown: PackedVector2Array = PackedVector2Array([collar + Vector2(-20, -20), collar + Vector2(0, -61 if officer else -46), collar + Vector2(20, -20)])
	canvas.draw_colored_polygon(crown, red.lightened(0.18))
	crown.append(crown[0])
	canvas.draw_polyline(crown, paint, 2.5, true)
	canvas.draw_line(collar + Vector2(0, 17), hem + Vector2(0, -19), paint, 6.0, true)
	if officer:
		canvas.draw_arc(collar - Vector2(0, 31), 38, PI, TAU, 36, paint, 2.0, true)
