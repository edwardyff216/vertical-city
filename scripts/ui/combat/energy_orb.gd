class_name EnergyOrb
extends Control

const UI = preload("res://scripts/ui/combat/battle_ui_style.gd")
var current: int = 0
var maximum: int = 0
var accent := UI.PAPER

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(205, 116)

func update_player(player: PlayerCombatant) -> void:
	current = player.energy
	maximum = player.max_energy
	accent = UI.energy_fill(player.character_class)
	queue_redraw()

func _draw() -> void:
	var font: Font = UI.display()
	draw_string(UI.mono(), Vector2(0, 16), "ENERGY", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UI.MUTED)
	var value := "%02d" % current
	draw_string(font, Vector2(0, 78), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 66, UI.PAPER)
	var w := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 66).x
	draw_string(UI.mono(), Vector2(w + 7, 72), "/ %02d" % maximum, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, UI.MUTED)
	var cell_width: float = minf(43.0, (size.x - 4.0 * maximum) / maxi(1, maximum))
	for i: int in range(maximum):
		var cell := Rect2(i * (cell_width + 4), 94, cell_width, 11)
		if i < current:
			draw_rect(cell, accent)
		else:
			draw_rect(cell, UI.RULE, false, 1)
