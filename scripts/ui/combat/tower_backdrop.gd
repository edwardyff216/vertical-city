extends Control
## Wall silhouettes behind combatants, in the battle stage's 1600 × 900 art space.
const Floors = preload("res://scripts/data/tower_floors.gd")

var floor_number: int
var _ink: Color
var _metal: Color
var _light: Color


func set_floor(number: int) -> void:
	if floor_number == number:
		return
	floor_number = number
	visible = number > 1 and number <= Floors.COUNT
	if visible:
		var accent: Color = Floors.by_number(number).accent
		_ink = Color("#10151a").lerp(accent, 0.055)
		_metal = Color("#242b32").lerp(accent, 0.15)
		_light = Color("#343c40").lerp(accent, 0.55)
		queue_redraw()


func _draw() -> void:
	if not visible or floor_number < 2:
		return
	draw_set_transform(Vector2.ZERO, 0.0, size / Vector2(1600, 900))
	draw_rect(Rect2(0, 0, 1600, 900), _ink)
	draw_rect(Rect2(0, 68, 1600, 500), _metal.darkened(0.35))
	for x: int in range(-95, 1600, 394):
		draw_rect(Rect2(x, 80, 370, 470), _ink)
		draw_rect(Rect2(x + 7, 87, 356, 443), _metal.darkened(0.61))
		draw_line(Vector2(x, 94), Vector2(x + 370, 94), _metal, 5)
		draw_line(Vector2(x, 538), Vector2(x + 370, 538), _metal, 4)
		for y: int in [110, 308, 510]:
			draw_circle(Vector2(x + 381, y), 3, _metal.lightened(0.08))
	for rib: int in range(-20, 1600, 190):
		draw_line(Vector2(rib, 64), Vector2(rib + 65, 122), _metal.darkened(0.22), 8)
	draw_rect(Rect2(0, 110, 1600, 13), _metal.darkened(0.2))
	# A recessed access panel gives the floor marking its own clear piece of wall.
	draw_rect(Rect2(240, 133, 223, 144), _ink)
	draw_rect(Rect2(240, 133, 223, 144), _metal.darkened(0.18), false, 3)
	for bay: int in 3:
		var center := Vector2(486 + bay * 394, 373)
		_draw_bay(center, bay)
	draw_line(Vector2(0, 548), Vector2(1600, 548), _metal.lightened(0.04), 5)
	for post: int in range(0, 1600, 156):
		draw_line(Vector2(post, 547), Vector2(post, 570), _metal.darkened(0.17), 8)
	# The walkway edge lines up with every actor's ground plane.
	draw_rect(Rect2(0, 562, 1600, 66), _metal.darkened(0.22))
	for x: int in range(-210, 1600, 188):
		draw_line(Vector2(x + 100, 562), Vector2(x, 624), _ink, 3)
	draw_line(Vector2(0, 625), Vector2(1600, 625), _light.darkened(0.5), 3)
	draw_rect(Rect2(0, 629, 1600, 271), _ink.darkened(0.33))
	for girder: int in range(-110, 1600, 235):
		draw_line(Vector2(girder, 633), Vector2(girder + 125, 715), _metal.darkened(0.42), 12)
		draw_line(Vector2(girder + 125, 715), Vector2(girder + 232, 633), _metal.darkened(0.47), 12)
	draw_rect(Rect2(0, 713, 1600, 12), _ink)


func _draw_bay(c: Vector2, bay: int) -> void:
	match floor_number:
		2: # Riveted pressure vessels, gauge and feed pipes.
			draw_rect(Rect2(c + Vector2(-90, -124), Vector2(180, 194)), _metal)
			draw_circle(c + Vector2(0, -112), 90, _metal)
			draw_circle(c, 57, _ink)
			draw_arc(c, 53, 0, TAU, 40, _light, 3, true)
			draw_line(c, c + Vector2(-24 + bay * 10, -32), _light, 4, true)
			draw_line(c + Vector2(84, 44), c + Vector2(220, 44), _metal, 18)
		3: # Stacked compute cabinets with staggered status strips.
			for row: int in 6:
				var unit: Rect2 = Rect2(c + Vector2(-103, -145 + 43 * row), Vector2(206, 33))
				draw_rect(unit, _metal)
				draw_rect(Rect2(unit.position + Vector2(12, 12), Vector2(26 + (bay + row) % 3 * 15, 3)), _light)
				draw_circle(unit.end - Vector2(16, 16), 3, _light)
		4: # Ribbed insulators and transmission arcs.
			for side: int in [-1, 1]:
				var x: float = float(side) * 82
				draw_line(c + Vector2(x, 115), c + Vector2(x, -80), _metal, 14)
				for n: int in 5:
					draw_line(c + Vector2(x - 23, -40 + n * 24), c + Vector2(x + 23, -40 + n * 24), _metal.lightened(0.07), 7)
				draw_circle(c + Vector2(x, -78), 18, _metal.lightened(0.08))
			draw_polyline(PackedVector2Array([c+Vector2(-70,-82),c+Vector2(-29,-106),c+Vector2(-11,-84),c+Vector2(18,-110),c+Vector2(67,-82)]), _light, 3, true)
		5: # Paired tape reels above each recorder's transport.
			draw_rect(Rect2(c + Vector2(-135, -156), Vector2(270, 276)), _ink)
			draw_rect(Rect2(c + Vector2(-126, -144), Vector2(252, 248)), _metal)
			draw_rect(Rect2(c + Vector2(-119, -122), Vector2(238, 130)), _metal.darkened(0.33))
			for x: int in [-57, 57]:
				var reel: Vector2 = c + Vector2(x, -50)
				draw_circle(reel, 47, _ink)
				draw_arc(reel, 38, 0, TAU, 32, _light, 4, true)
				for spoke: int in 3:
					var ray: Vector2 = Vector2.UP.rotated(TAU * spoke / 3 + bay + x * 0.03)
					draw_circle(reel + ray * 21, 7, _metal)
				draw_circle(reel, 10, _metal)
			draw_line(c + Vector2(-55, -7), c + Vector2(54, -7), _metal, 3)
			draw_line(c + Vector2(-61, 37), c + Vector2(61, 37), _ink, 10)
			draw_line(c + Vector2(-80, 75), c + Vector2(-20, 75), _light, 4)
			for button_index: int in 5:
				draw_rect(Rect2(c + Vector2(14 + button_index * 16, 67), Vector2(9, 12)), _ink)
		6: # Containment vessel, segmented shield and fuel rods.
			draw_circle(c, 134, _metal)
			draw_circle(c, 104, _ink)
			for sector: int in 6:
				draw_arc(c, 116, sector * TAU / 6 + 0.05, (sector + 1) * TAU / 6 - 0.05, 12, _light.darkened(0.3), 6)
			for x: int in range(-43, 44, 21):
				draw_line(c + Vector2(x, -60), c + Vector2(x, 60), _metal.lightened(0.06), 8)
		7: # Brass fan grilles above a stepped doorway.
			for rib: int in range(-5, 6):
				var end: Vector2 = c + Vector2(0, -152).rotated(float(rib) * 0.19)
				draw_line(c + Vector2(0, 28), end, _light.darkened(0.23), 4, true)
			for step: int in 3:
				var width: float = 149.0 - step * 17
				draw_rect(Rect2(c + Vector2(-width, 22 + step * 13), Vector2(width * 2, 109)), _metal if step % 2 == 0 else _ink)
		8: # Clock face, hour divisions and drive wheel.
			draw_circle(c, 133, _ink)
			draw_arc(c, 119, 0, TAU, 64, _metal, 17, true)
			draw_arc(c, 105, 0, TAU, 64, _metal.darkened(0.2), 2, true)
			for i: int in 12:
				var radius: Vector2 = Vector2.UP.rotated(TAU * i / 12)
				draw_line(c + radius * 91, c + radius * 104, _light, 4, true)
			draw_line(c, c + Vector2(22, -77).rotated(bay * 0.21), _light, 5, true)
			draw_line(c, c + Vector2(-48, 17).rotated(bay * 0.15), _light, 7, true)
			draw_circle(c, 11, _metal)
		9: # Glass growth tanks with branching grafts.
			draw_rect(Rect2(c + Vector2(-91, -124), Vector2(182, 238)), _metal)
			draw_rect(Rect2(c + Vector2(-78, -111), Vector2(156, 210)), _ink)
			draw_line(c + Vector2(0, 109), c + Vector2(0, -91), _metal.lightened(0.15), 5)
			for n: int in 5:
				var stem: Vector2 = c + Vector2(0, 57 - n * 28)
				var tip: Vector2 = stem + Vector2((49 - n * 5) * (-1 if n % 2 else 1), -25)
				draw_line(stem, tip, _light.darkened(0.18), 3, true)
				draw_circle(tip, 8, _light.darkened(0.15))
		10: # Linked hexagonal fabrication cells.
			for row: int in 4:
				for column: int in 4:
					var cell: Vector2 = c + Vector2((column - 1.75) * 52 + (row % 2) * 26, (row - 1.5) * 45)
					draw_arc(cell, 30, -PI/2, TAU-PI/2, 7, _light if (column + row + bay) % 4 == 0 else _metal, 2, true)
		11: # Sun-tracking collectors with individually wired panels.
			var corner: Vector2 = c + Vector2(-130, -42)
			var along := Vector2(222, -76)
			var down := Vector2(20, 104)
			draw_line(c + Vector2(0, -24), c + Vector2(0, 137), _metal, 13)
			draw_colored_polygon(PackedVector2Array([corner, corner+along, corner+along+down, corner+down]), _metal)
			for j: int in 6:
				var point: Vector2 = corner + along * float(j) / 5
				draw_line(point, point + down, _light.darkened(0.22), 2, true)
			for j: int in 4:
				var point: Vector2 = corner + down * float(j) / 3
				draw_line(point, point + along, _light.darkened(0.22), 2, true)
		12: # Stone tracery and twelve lights around the rose window.
			for side: int in [-1, 1]:
				draw_line(c + Vector2(side * 152, -70), c + Vector2(side * 152, 169), _metal.darkened(0.22), 13, true)
				draw_line(c + Vector2(side * 152, -70), c + Vector2(0, -186), _metal.darkened(0.22), 12, true)
			draw_circle(c, 128, _metal)
			draw_circle(c, 112, _ink)
			for petal: int in 12:
				var ray: Vector2 = Vector2.UP.rotated(TAU * petal / 12)
				var pane: Vector2 = c + ray * 66
				draw_circle(pane, 28, _metal.lerp(_light, 0.18 if petal % 3 == 0 else 0.07))
				draw_arc(pane, 29, 0, TAU, 26, _light.darkened(0.22), 4, true)
				draw_line(c + ray * 89, c + ray * 113, _metal.lightened(0.08), 4)
			draw_arc(c, 31, 0, TAU, 36, _light, 5, true)
