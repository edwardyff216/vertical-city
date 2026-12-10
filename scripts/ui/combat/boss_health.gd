extends Control

const UI = preload("res://scripts/ui/combat/battle_ui_style.gd")
var title: String
var hp: int
var maximum: int
var threshold: float


func update_health(state: CombatState) -> void:
	visible = not state.room_module.is_empty()
	if not visible:
		return
	var boss: EnemyCombatant = null
	var phase: int = 1
	hp = 0
	maximum = 0
	for enemy: EnemyCombatant in state.enemies:
		if enemy.category == STS.EnemyCategory.BOSS:
			if boss == null:
				boss = enemy
			phase = maxi(phase, enemy.phase)
			hp += enemy.hp
			maximum += enemy.max_hp
	if boss == null:
		hide()
		return
	if boss.enemy_id == "time_eater" and boss.move_history.has("haste"):
		phase = 2
	threshold = 0.5 if boss.enemy_id in ["slime_boss", "the_champ", "time_eater"] and phase == 1 else 0.0
	if boss.enemy_id == "awakened_one":
		maximum *= 2
		if phase == 1 and not boss.half_dead:
			hp += boss.max_hp
		elif boss.half_dead:
			hp = boss.max_hp
		threshold = 0.5
	if boss.enemy_id == "slime_boss" and boss.is_escaped:
		phase = 2
		hp = 0
		maximum = 0
		threshold = 0
		for child: EnemyCombatant in state.enemies:
			if not child.is_minion and not child.is_escaped and child != boss:
				hp += child.hp
				maximum += child.max_hp
	var encounter: Dictionary = state.get_data_registry().get_encounter(state.encounter_id)
	title = "%s　·　第 %d 阶段" % [encounter.get("name_cn", boss.display_name), phase]
	queue_redraw()


func _draw() -> void:
	if maximum <= 0:
		return
	var font: Font = ThemeFactory.get_cn_font(true)
	var values: String = "%d / %d" % [hp, maximum]
	draw_string(font, Vector2(0, 25), title, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.72, 22, UI.PAPER)
	draw_string(UI.mono(), Vector2(0, 25), values, HORIZONTAL_ALIGNMENT_RIGHT, size.x, 20, UI.PAPER)
	var rail := Rect2(0, 35, size.x, 10)
	draw_rect(rail, UI.INK)
	draw_rect(Rect2(rail.position, Vector2(size.x * clampf(float(hp) / maximum, 0, 1), 10)), Color("d2554c"))
	draw_rect(rail, UI.RULE, false, 1)
	if threshold > 0.0:
		draw_line(Vector2(size.x * threshold, 32), Vector2(size.x * threshold, 48), UI.PAPER, 2)
