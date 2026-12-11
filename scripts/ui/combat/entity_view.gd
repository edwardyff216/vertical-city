class_name EntityView
extends Control

signal target_pressed(entity: CombatEntity)

var entity: CombatEntity
const FOOTER_HEIGHT := 83.0
const Elements = preload("res://scripts/combat/element_rules.gd")
const Dialogue = preload("res://scripts/combat/dialogue_encounter.gd")
const UI = preload("res://scripts/ui/combat/battle_ui_style.gd")
var sprite := preload("res://scripts/ui/combat/battle_sprite.gd").new()
var actor_stage: Control
var _intent := TextureRect.new()
var _intent_text := Label.new()
var _name := Label.new()
var _powers := HBoxContainer.new()
var _targeted: bool = false
var _power_signature: String = ""


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	if actor_stage:
		actor_stage.add_child(sprite)
	else:
		add_child(sprite)
	add_child(_intent)
	_intent.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_intent.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_intent.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_intent_text)
	add_child(_name)
	add_child(_powers)
	_name.mouse_filter = MOUSE_FILTER_IGNORE
	_intent_text.mouse_filter = MOUSE_FILTER_IGNORE
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 22)
	_name.add_theme_constant_override("outline_size", 0)
	_name.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	_intent_text.add_theme_font_size_override("font_size", 22)
	_intent_text.add_theme_constant_override("outline_size", 0)
	_intent_text.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	_intent_text.add_theme_color_override("font_color", UI.PAPER)
	_powers.alignment = BoxContainer.ALIGNMENT_CENTER
	_powers.add_theme_constant_override("separation", 3)
	_powers.mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(_layout)
	_layout()


func setup(unit: CombatEntity, state: CombatState, scale_factor: float) -> void:
	entity = unit
	var key: String = STS.get_character_id(state.player.character_class) if unit.is_player else (unit as EnemyCombatant).enemy_id
	if unit is EnemyCombatant and (unit as EnemyCombatant).def:
		key = (unit as EnemyCombatant).def.sprite_id
		sprite.tower_enemy_category = (unit as EnemyCombatant).category
	sprite.set_sprite(key, unit.is_player, scale_factor)
	refresh(state)


func _layout() -> void:
	var foot := Vector2(size.x * 0.5, size.y - FOOTER_HEIGHT)
	sprite.position = foot + (position if actor_stage else Vector2.ZERO)
	sprite.art_height = maxf(foot.y, 1)
	sprite.available_width = maxf(size.x, 1)
	var scale_by_height: float = sprite.art_height / 180.0
	var is_boss: bool = entity is EnemyCombatant and entity.category == STS.EnemyCategory.BOSS
	sprite.entity_scale = scale_by_height if is_boss else minf(scale_by_height, maxf(0.55, size.x / 150.0))
	_name.position = Vector2(0, size.y - 86)
	_name.size = Vector2(size.x, 28)
	var body_height: float = sprite.visible_height()
	_intent.position = Vector2(size.x * 0.5 - 48, foot.y - body_height - 45)
	_intent.size = Vector2(36, 36)
	_intent_text.position = _intent.position + Vector2(42, 2)
	_powers.position = Vector2(0, size.y - 29)
	_powers.size = Vector2(size.x, 28)
	if entity:
		entity.world_pos = position + foot + sprite.get_hit_center_local()
	queue_redraw()


func refresh(state: CombatState) -> void:
	if entity == null:
		return
	_name.text = STS.get_character_name_cn(state.player.character_class) if entity.is_player else entity.display_name
	_name.add_theme_color_override("font_color", UI.SIGNAL if _targeted else UI.PAPER)
	sprite.set_intangible(entity.has_power("intangible"))
	if entity is PlayerCombatant:
		sprite.set_stance_visual(STS.StanceType.keys()[state.player.stance].to_lower())
	_intent.hide()
	_intent_text.hide()
	if entity is EnemyCombatant:
		var enemy: EnemyCombatant = entity
		if enemy.phase == 2 and enemy.def != null and not enemy.def.phase_cycle.is_empty():
			_name.text += " · 西装沾油" if enemy.enemy_id == "f01_oil_collector" else " · 第二阶段"
		if enemy.core_exposed(state.turn_num):
			_name.text += " · 核心暴露 ×2"
		match enemy.enemy_id:
			"the_guardian": sprite.set_form("defensive" if enemy.has_power("sharp_hide") else "offensive")
			"lagavulin": sprite.set_form("sleeping" if enemy.is_asleep else "awake")
			"awakened_one": sprite.set_form("awakened" if enemy.phase >= 2 else "unawakened")
			"byrd": sprite.set_form("flying" if enemy.has_power("flight") else "grounded")
			"the_champ": sprite.set_form("phase2" if enemy.phase >= 2 else "default")
		var intent: IntentData = Elements.effective_intent(enemy)
		sprite.modulate = Color(0.5, 0.49, 0.54, 0.6) if enemy.half_dead else Color.WHITE
		var alias: String = Dialogue.patrol_alias(state.run, enemy.enemy_id)
		if not alias.is_empty():
			var tint: Color = RunState.Perception.tint(state.run.san)
			_name.text = alias
			_name.add_theme_color_override("font_color", UI.SIGNAL if _targeted else tint)
			sprite.modulate = Color.WHITE.lerp(tint, float(state.run.san) / 160.0)
		if enemy.half_dead:
			_name.text += " · 重启中"
			tooltip_text = "将在 %d 回合后重启" % enemy.revive_turns
		elif intent != null and not state.has_relic("runic_dome"):
			var damage: int = DamageCalc.calculate_enemy_attack_damage(intent.base_damage, enemy, state)
			var key: String = STS.IntentType.keys()[intent.type].to_lower()
			var glyph: String = "attack" if intent.is_attack() else "skill" if key.begins_with("defend") else "power" if key == "buff" else "status"
			_intent.texture = UI.icon(glyph)
			_intent.show()
			if intent.is_attack():
				_intent_text.text = str(damage) if intent.hits == 1 else "%d×%d" % [damage, intent.hits]
				if key != "attack":
					_intent_text.text += " / " + str({"attack_defend":"格挡","attack_buff":"强化","attack_debuff":"减益"}.get(key,""))
			else:
				_intent_text.text = str(STS.INTENT_NAMES_CN.get(intent.type, "未知"))
			if Elements.charged_intent(enemy):
				_intent_text.text += " · 蓄力"
			if Elements.parryable(enemy):
				_intent_text.text = "◇ " + _intent_text.text
			var interrupted: String = Elements.interruption(enemy)
			if not interrupted.is_empty():
				_intent_text.text = interrupted + " · 行动取消"
			_intent_text.show()
			tooltip_text = "%s · %s" % [intent.move_name_cn, STS.INTENT_NAMES_CN.get(intent.type, "未知")]
		else:
			tooltip_text = ""
	_refresh_powers()
	_layout()


func _refresh_powers() -> void:
	var stacks: Dictionary = entity.element_stacks if entity is EnemyCombatant else {}
	var signature: String = str(entity.powers) + str(stacks)
	if signature == _power_signature:
		return
	_power_signature = signature
	for child in _powers.get_children():
		_powers.remove_child(child)
		child.queue_free()
	for id: String in stacks:
		var info: Dictionary = Elements.Cards.ELEMENTS[id]
		var label := Label.new()
		label.text = "%s%d" % [info.keyword, int(stacks[id])]
		label.tooltip_text = str(info.description)
		label.mouse_filter = MOUSE_FILTER_PASS
		label.add_theme_font_size_override("font_size", 16)
		label.add_theme_color_override("font_color", UI.PAPER)
		_powers.add_child(label)
	for id: String in entity.get_power_ids_sorted():
		var def: PowerDef = UIHelpers.get_registry().call("get_power", id)
		if def == null:
			continue
		var badge := Control.new()
		_powers.add_child(badge)
		badge.custom_minimum_size = Vector2(32, 28)
		badge.tooltip_text = "%s　%s" % [def.name_cn, def.get_formatted_description(entity.get_power(id))]
		var icon := IconDrawer.new()
		icon.configure("power", def.icon_id, def.badge_color, Color.WHITE, def.type == STS.PowerType.DEBUFF)
		badge.add_child(icon)
		icon.size = Vector2(25, 25)
		var amount := Label.new()
		badge.add_child(amount)
		amount.text = str(entity.get_power(id))
		amount.position = Vector2(17, 7)
		amount.mouse_filter = MOUSE_FILTER_IGNORE
		amount.add_theme_font_size_override("font_size", 14)
		amount.add_theme_constant_override("outline_size", 0)


func set_targeted(value: bool) -> void:
	_targeted = value
	_name.add_theme_color_override("font_color", UI.SIGNAL if value else UI.PAPER)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and entity != null and not entity.is_player:
		accept_event()
		target_pressed.emit(entity)


func _draw() -> void:
	if entity == null:
		return
	var width: float = minf(size.x - 22, 222)
	var bar := Rect2((size.x - width) * 0.5, size.y - 40, width, 4)
	draw_rect(bar, UI.RULE)
	draw_rect(Rect2(bar.position, Vector2(width * entity.get_hp_ratio(), bar.size.y)), UI.SIGNAL if _targeted else UI.PAPER)
	var value := "%02d / %02d" % [entity.hp, entity.max_hp]
	if entity.block > 0:
		value += "  BLK %02d" % entity.block
	draw_string(UI.mono(), bar.position + Vector2(0, -4), value, HORIZONTAL_ALIGNMENT_CENTER, width, 16, UI.PAPER)

func _exit_tree() -> void:
	if actor_stage and is_instance_valid(sprite) and not sprite.is_queued_for_deletion():
		sprite.queue_free()
