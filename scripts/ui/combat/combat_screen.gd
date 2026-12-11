class_name CombatScreen
extends Control

var controller: Node
var state: CombatState
const UI = preload("res://scripts/ui/combat/battle_ui_style.gd")
var _background := preload("res://scripts/ui/combat/battle_stage.gd").new()
var _performance := Control.new()
var _hud := Control.new()
var _card_configs: Dictionary = {}
var _played_heavy: bool = false
var _played_effect: String = "bullet_tracer"
var _arena := Control.new()
var _views: Dictionary = {}
var _hand := HandView.new()
var _energy := EnergyOrb.new()
var _orbs := OrbBar.new()
var _stance := StanceIndicator.new()
var _arrow := TargetingArrow.new()
var _vfx := preload("res://scripts/ui/combat/battle_vfx.gd").new()
var _banner := Label.new()
var _boss_dialogue := Label.new()
var _boss_health := preload("res://scripts/ui/combat/boss_health.gd").new()
var _dialogue_panel := preload("res://scripts/ui/combat/dialogue_panel.gd").new()
var _runner_panel := preload("res://scripts/ui/combat/runner_panel.gd").new()
var _end := Button.new()
var _draw_btn := Button.new()
var _discard_btn := Button.new()
var _exhaust_btn := Button.new()
var _card: CardInstance
var _potion: int = -1
var _hover_enemy: EnemyCombatant
var _dragging: bool = false
var _drag_pointer: Vector2
var _refresh_pending: bool = false


func setup(params: Dictionary) -> void:
	controller = params.get("controller")
	if controller != null:
		state = controller.get("state")
	if state != null:
		_set_boss_dialogue()
	if is_node_ready():
		refresh()


func _ready() -> void:
	add_to_group("combat_screen")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = ThemeFactory.get_global_theme()
	_background.name = "Layer0Stage"
	_performance.name = "Layer1Performance"
	_hud.name = "Layer2HUD"
	for layer: Control in [_background, _performance, _hud]:
		add_child(layer)
		layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		layer.mouse_filter = MOUSE_FILTER_IGNORE
	for item: Control in [_arena, _vfx]:
		_performance.add_child(item)
		item.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		item.mouse_filter = MOUSE_FILTER_IGNORE
	for item: Control in [_orbs, _stance, _banner, _boss_health, _boss_dialogue, _hand, _energy, _draw_btn, _discard_btn, _exhaust_btn, _end, _arrow]:
		_hud.add_child(item)
	_dialogue_panel.name = "EncounterDialogue"
	_hud.add_child(_dialogue_panel)
	_dialogue_panel.connect_actions(controller as CombatController, _cancel_selection)
	_runner_panel.name = "RunnerHUD"
	_runner_panel.setup(controller as CombatController, _cancel_selection)
	_hud.add_child(_runner_panel)
	_boss_health.mouse_filter = MOUSE_FILTER_IGNORE
	_boss_dialogue.hide()
	_boss_dialogue.name = "BossDialogue"
	_boss_dialogue.mouse_filter = MOUSE_FILTER_IGNORE
	_boss_dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boss_dialogue.add_theme_font_size_override("font_size", 20)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_banner.mouse_filter = MOUSE_FILTER_IGNORE
	_banner.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	_banner.add_theme_font_size_override("font_size", 27)
	_banner.add_theme_constant_override("outline_size", 0)
	_banner.add_theme_color_override("font_color", UI.PAPER)
	_banner.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	for btn: Button in [_draw_btn, _discard_btn, _exhaust_btn]:
		UI.button(btn)
		btn.add_theme_font_size_override("font_size", 18)
	_end.text = "结束回合  ↗"
	UI.button(_end, true)
	_end.add_theme_font_size_override("font_size", 25)
	var config_path := "res://assets/cards/presentations.json"
	if FileAccess.file_exists(config_path):
		var source: Variant = JSON.parse_string(FileAccess.get_file_as_string(config_path))
		if source is Dictionary:
			_card_configs = source.get("cards", {})
	_hand.presentations = _card_configs
	_end.pressed.connect(_request_end_turn)
	_draw_btn.pressed.connect(_open_pile.bind(STS.CardPile.DRAW))
	_discard_btn.pressed.connect(_open_pile.bind(STS.CardPile.DISCARD))
	_exhaust_btn.pressed.connect(_open_pile.bind(STS.CardPile.EXHAUST))
	_hand.card_selected.connect(_select_card)
	_hand.selection_cancelled.connect(_cancel_selection)
	_vfx.bind_shake_target(_arena)
	var bus: Node = UIHelpers.get_event_bus()
	bus.connect("combat_state_changed", _schedule_refresh)
	bus.connect("combat_started", _on_start)
	bus.connect("piles_changed", _schedule_refresh.unbind(4))
	bus.connect("enemy_intent_changed", _schedule_refresh.unbind(2))
	bus.connect("orbs_changed", _schedule_refresh.unbind(2))
	bus.connect("stance_changed", _schedule_refresh.unbind(2))
	bus.connect("energy_changed", _schedule_refresh.unbind(2))
	bus.connect("damage_dealt", _on_damage)
	bus.connect("block_gained", _on_block)
	bus.connect("healed", _on_heal)
	bus.connect("floating_text_requested", _on_float)
	bus.connect("screen_shake_requested", _on_shake)
	bus.connect("card_played", _on_played)
	bus.connect("card_choice_requested", _cancel_selection.unbind(1))
	bus.connect("deck_view_requested", _cancel_selection.unbind(3))
	bus.connect("map_opened", _cancel_selection.unbind(1))
	bus.connect("modal_requested", _cancel_selection.unbind(2))
	resized.connect(_layout)
	_background.stencil_rect_changed.connect(_layout_banner)
	get_viewport().size_changed.connect(_layout_banner)
	_layout_banner()
	refresh()


func _on_start(_id: String, _enemies: Array) -> void:
	if is_instance_valid(controller):
		state = controller.get("state")
		_set_boss_dialogue()
	_schedule_refresh()


func _set_boss_dialogue() -> void:
	_boss_dialogue.text = ""
	# Legacy fights and the second consecutive boss bypass the foyer.
	if state.run.current_room_type == STS.RoomType.BOSS and state.run.is_room_grid() and not state.run.defeated_first_a20_boss:
		return
	var encounter_id := state.encounter_id
	var archive := encounter_id == "event_mind_bloom_boss" and not state.enemies.is_empty()
	if archive:
		encounter_id = state.enemies[0].enemy_id
	var encounter: Dictionary = state.get_data_registry().get_encounter(encounter_id)
	var line: String = str(encounter.get("dialogue_cn", ""))
	if not line.is_empty():
		_boss_dialogue.text = "交战档案回放　" + line if archive else line
	var hint: String = str(encounter.get("hint_cn", ""))
	if state.run.defeated_first_a20_boss and not hint.is_empty():
		_boss_dialogue.text += "\n" + hint


func _schedule_refresh() -> void:
	if is_inside_tree() and not is_queued_for_deletion() and not _refresh_pending:
		_refresh_pending = true
		refresh.call_deferred()


func refresh() -> void:
	_refresh_pending = false
	if not is_inside_tree() or is_queued_for_deletion() or not is_instance_valid(controller):
		return
	state = controller.get("state")
	if state == null or state.player == null or not is_inside_tree():
		return
	_background.set_floor(state.run.get_story_floor())
	var roster: Array[CombatEntity] = [state.player]
	for enemy: EnemyCombatant in state.enemies:
		if not enemy.is_dead and not enemy.is_escaped:
			roster.append(enemy)
	for key: Variant in _views.keys():
		if not roster.has(key):
			var departed: EntityView = _views[key]
			if departed.entity.is_dead:
				departed.actor_stage = null
				departed.sprite.retire()
			_hud.remove_child(departed)
			departed.queue_free()
			_views.erase(key)
	for unit: CombatEntity in roster:
		var view: EntityView = _views.get(unit)
		if view == null:
			view = EntityView.new()
			view.actor_stage = _arena
			_hud.add_child(view)
			_hud.move_child(view, 0)
			_views[unit] = view
			view.setup(unit, state, 1.45 if unit.is_player or roster.size() <= 3 else 1.08)
			view.target_pressed.connect(_target_pressed)
		else:
			view.refresh(state)
	if _card != null and not state.hand.has(_card):
		_cancel_selection()
	_hand.refresh(state, controller)
	_energy.update_player(state.player)
	_orbs.update_state(state)
	_stance.update_player(state.player)
	_update_banner()
	_boss_health.update_health(state)
	_dialogue_panel.refresh(controller as CombatController)
	_runner_panel.refresh(state)
	_boss_dialogue.visible = state.turn_num == 1 and not _boss_dialogue.text.is_empty()
	_draw_btn.text = "抽牌堆  %d" % state.draw_pile.size()
	_discard_btn.text = "弃牌堆  %d" % state.discard_pile.size()
	_exhaust_btn.text = "消耗堆  %d" % state.exhaust_pile.size()
	_exhaust_btn.visible = not state.exhaust_pile.is_empty()
	_end.disabled = not state.is_player_turn or state.combat_over
	_layout()


func _layout() -> void:
	if not is_node_ready() or state == null:
		return
	_layout_banner()
	_boss_health.position = Vector2(size.x * 0.60, size.y * 0.13)
	_boss_health.size = Vector2(size.x * 0.355, 52)
	_boss_dialogue.position = _boss_health.position + Vector2(0, _boss_health.size.y)
	_boss_dialogue.size = Vector2(_boss_health.size.x, 78)
	_dialogue_panel.position = Vector2(size.x * 0.65, size.y * 0.12)
	_dialogue_panel.size = Vector2(size.x * 0.32, 0)
	_runner_panel.position = Vector2(size.x * 0.045, size.y * 0.083)
	_runner_panel.size = Vector2(size.x * 0.34, 0)
	_hand.position = Vector2(size.x * 0.12, size.y * 0.70)
	_hand.size = Vector2(size.x * 0.76, size.y * 0.30)
	_energy.position = Vector2(size.x * 0.027, size.y - 227)
	_energy.size = Vector2(200, 112)
	_draw_btn.position = Vector2(30, size.y - 78)
	_discard_btn.position = Vector2(size.x - 170, size.y - 78)
	_exhaust_btn.position = _discard_btn.position - Vector2(0, 62)
	_end.position = Vector2(size.x - 213, size.y * 0.72)
	_end.size = Vector2(180, 72)
	var visible_enemies: Array[EnemyCombatant] = []
	for enemy: EnemyCombatant in state.enemies:
		if _views.has(enemy):
			visible_enemies.append(enemy)
	visible_enemies.sort_custom(func(a: EnemyCombatant, b: EnemyCombatant) -> bool:
		return a.formation_rank < b.formation_rank or (a.formation_rank == b.formation_rank and a.index < b.index))
	var crowd: int = visible_enemies.size()
	var ally_x: float = size.x * 0.19
	var enemy_x: float = size.x * (0.77 if crowd == 1 else 0.76)
	var spacing: float = size.x * (0.16 if crowd == 2 else 0.24 / maxi(1, crowd - 1))
	var baseline: float = size.y * _background.GROUND_Y
	for unit: CombatEntity in _views:
		var view: EntityView = _views[unit]
		var cx: float = ally_x
		var height_ratio: float = 0.26 if view.sprite.weapon_style != "" else 0.36
		var width: float = size.x * 0.28
		if unit is EnemyCombatant:
			cx = enemy_x + (visible_enemies.find(unit) - (crowd - 1) * 0.5) * spacing
			height_ratio = 0.297 if unit.category in [STS.EnemyCategory.ELITE, STS.EnemyCategory.BOSS] else 0.2376
			width = size.x * 0.32 if crowd == 1 else maxf(spacing - 8, 1)
		var height: float = size.y * height_ratio
		view.size = Vector2(width, height + EntityView.FOOTER_HEIGHT)
		view.position = Vector2(cx - width * 0.5, baseline - height)
		view._layout()
	_stance.position = Vector2(ally_x - 170, baseline + EntityView.FOOTER_HEIGHT)
	_stance.size = Vector2(340, 32)


func _layout_banner() -> void:
	if not is_inside_tree():
		return
	# Reserve one area for turn text and target prompts so switching cards never shifts it.
	var reserved := Rect2(Vector2(size.x * 0.045, size.y * 0.15), Vector2(size.x * 0.6, 48))
	var stencil: Rect2 = _background.get_stencil_rect()
	if reserved.intersects(stencil):
		var canvas_to_pixels := get_viewport().get_final_transform() * get_global_transform_with_canvas()
		reserved.position.y = stencil.end.y + 6.0 / maxf(canvas_to_pixels.y.length(), 0.001)
	_banner.position = reserved.position
	_banner.size = reserved.size
	_orbs.position = Vector2(size.x * 0.19 - 204, reserved.end.y + 1)
	_orbs.size = Vector2(408, 75)


func _update_banner() -> void:
	if state == null:
		return
	if _card != null:
		_banner.text = "%s · %s" % [_card.get_display_name(), "选择目标" if _requires_target() else "向上拖动打出"]
	elif _potion >= 0:
		_banner.text = "选择针剂的使用目标"
	else:
		_banner.text = "第 %d 回合　·　%s" % [state.turn_num, "你的回合" if state.is_player_turn else "敌方回合"]
		var style: String = str(state.run.flags.get("card_style", ""))
		var kit: Dictionary = preload("res://scripts/data/element_cards.gd").STYLES.get(style, {})
		if not kit.is_empty():
			_banner.text += "　%s　充能 %d/4" % [kit.name, state.style_charge]
		if state.encounter_id.begins_with("grid_waves_"):
			_banner.text += "　第二波" if state.pending_room_wave.is_empty() else "　第一波 / 共两波"


func _select_card(card: CardInstance, drag: bool) -> void:
	if state == null or not is_instance_valid(controller):
		return
	var target: EnemyCombatant = state.get_first_alive_enemy()
	var check: Dictionary = controller.call("can_play_card", card, target.index if target else -1)
	if not bool(check.get("ok", false)):
		_toast(str(check.get("reason", "无法打出")))
		return
	if _card == card and not drag:
		_cancel_selection()
		return
	_cancel_selection()
	_card = card
	_dragging = drag
	_hand.select(card)
	if drag:
		_drag_pointer = get_viewport().get_mouse_position()
		_hand.begin_drag(card, _drag_pointer)
	if not drag and not _requires_target():
		_commit(-1)
	else:
		_update_banner()


func _requires_target() -> bool:
	if _card != null:
		return _card.get_def().target in [STS.CardTarget.ENEMY, STS.CardTarget.SELF_AND_ENEMY]
	return _potion >= 0


func select_potion(slot: int) -> void:
	if state == null or not state.is_player_turn or state.combat_over or slot < 0 or slot >= state.run.potions.size():
		return
	var potion: PotionDef = UIHelpers.get_registry().call("get_potion", state.run.potions[slot])
	if potion == null:
		return
	_cancel_selection()
	_potion = slot
	if potion.target in [STS.CardTarget.ENEMY, STS.CardTarget.SELF_AND_ENEMY]:
		_update_banner()
	else:
		_commit(-1)


func _target_pressed(entity: CombatEntity) -> void:
	if _requires_target() and entity.is_targetable():
		_commit((entity as EnemyCombatant).index)


func _commit(target: int) -> void:
	var card: CardInstance = _card
	var potion_slot: int = _potion
	_cancel_selection()
	var success: bool = false
	if card != null:
		success = bool(controller.call("play_card", card, target))
	elif potion_slot >= 0:
		success = bool(controller.call("use_potion", potion_slot, target))
	if not success:
		_toast("当前无法执行此操作")
	_schedule_refresh()


func _cancel_selection() -> void:
	_card = null
	_potion = -1
	_dragging = false
	_arrow.hide()
	_hand.select(null)
	_set_hover(null)
	_update_banner()


func _set_hover(enemy: EnemyCombatant) -> void:
	if enemy == _hover_enemy:
		return
	if _views.has(_hover_enemy):
		(_views[_hover_enemy] as EntityView).set_targeted(false)
	_hover_enemy = enemy
	if _views.has(enemy):
		(_views[enemy] as EntityView).set_targeted(true)
	_hand.preview_target(enemy)


func _enemy_at_pointer(pointer: Vector2) -> EnemyCombatant:
	for unit: CombatEntity in _views:
		if unit is EnemyCombatant and unit.is_targetable():
			var view: EntityView = _views[unit]
			var point: Vector2 = view.get_global_transform_with_canvas().affine_inverse() * pointer
			if Rect2(Vector2.ZERO, view.size).has_point(point):
				return unit
	return null


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or (_card == null and _potion < 0):
		return
	var pointer: Vector2 = _drag_pointer if _dragging else get_viewport().get_mouse_position()
	if _dragging:
		_hand.move_drag(pointer)
	if not _requires_target():
		return
	var enemy: EnemyCombatant = _enemy_at_pointer(pointer)
	if _dragging:
		_hand.set_drag_targeted(enemy != null)
	_set_hover(enemy)
	var origin: Vector2 = _hand.card_anchor(_card) if _card else state.player.world_pos
	var destination: Vector2 = enemy.world_pos if enemy else get_global_transform_with_canvas().affine_inverse() * pointer
	_arrow.aim(origin, destination, enemy != null)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not _dragging:
		return
	if event is InputEventMouseMotion:
		_drag_pointer = event.position
		_hand.move_drag(_drag_pointer)
		return
	if not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT or event.pressed:
		return
	# Playing the finishing card can synchronously replace this screen.
	get_viewport().set_input_as_handled()
	var enemy: EnemyCombatant = _enemy_at_pointer(event.position) if _requires_target() else null
	var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
	var arena_top: float = size.y * 0.12
	var drop_area := Rect2(0, arena_top, size.x, _hand.position.y - arena_top)
	if enemy != null:
		_commit(enemy.index)
	elif not _requires_target() and drop_area.has_point(point):
		_commit(-1)
	else:
		_cancel_selection()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _dragging:
		_cancel_selection()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or state == null or state.combat_over:
		return
	for modal: Node in get_tree().get_nodes_in_group("combat_input_blockers"):
		if (modal as Control).is_visible_in_tree():
			return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		get_viewport().set_input_as_handled()
		_cancel_selection()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and (_card or _potion >= 0):
			get_viewport().set_input_as_handled()
			_cancel_selection()
		elif event.keycode in [KEY_E, KEY_SPACE]:
			get_viewport().set_input_as_handled()
			_request_end_turn()
		elif event.keycode >= KEY_0 and event.keycode <= KEY_9:
			get_viewport().set_input_as_handled()
			var index: int = (int(event.keycode) - KEY_0 + 9) % 10
			if index < state.hand.size():
				_select_card(state.hand[index], false)


func _request_end_turn() -> void:
	if state == null or not is_instance_valid(controller) or not state.is_player_turn or state.combat_over:
		return
	_cancel_selection()
	if bool(UIHelpers.get_game_settings().get("confirm_end_turn")):
		UIHelpers.get_event_bus().modal_requested.emit("confirm", {
			"title": "结束回合", "message": "确定结束当前回合吗？", "confirm_text": "结束回合",
			"confirm_variant": "end_turn", "on_confirm": _end_turn})
	else:
		_end_turn()


func _end_turn() -> void:
	if is_instance_valid(controller):
		controller.call("end_turn")
		_schedule_refresh()


func _open_pile(pile: int) -> void:
	var cards: Array[CardInstance] = []
	var title: String
	match pile:
		STS.CardPile.DRAW:
			cards = state.draw_pile.duplicate()
			title = "抽牌堆"
			if not state.has_relic("frozen_eye"):
				cards.sort_custom(func(a: CardInstance, b: CardInstance) -> bool: return a.def_id < b.def_id)
				title += "（按卡牌排列）"
		STS.CardPile.DISCARD:
			cards = state.discard_pile.duplicate()
			title = "弃牌堆"
		STS.CardPile.EXHAUST:
			cards = state.exhaust_pile.duplicate()
			title = "消耗堆"
	UIHelpers.get_event_bus().deck_view_requested.emit(pile, title, cards)


func _toast(message: String) -> void:
	UIHelpers.get_event_bus().toast_requested.emit(message, ThemeFactory.TEXT_RED)


func _on_played(card: CardInstance, target_index: int) -> void:
	if state == null or not _views.has(state.player):
		return
	var is_attack: bool = card.get_def().type == STS.CardType.ATTACK
	var config: Dictionary = _card_configs.get(card.def_id, {})
	var actor: EntityView = _views[state.player]
	if config.is_empty() and is_attack:
		match actor.sprite.weapon_style:
			"mechanical": config = {"motionType":"none", "vfxId":"drone_laser"}
			"melee": config = {"motionType":"lunge", "vfxId":"slash_arc"}
			"firearm": config = {"motionType":"recoil", "vfxId":"bullet_tracer"}
	var pose: String = str(config.get("casterPose", "attack_light" if is_attack else "skill"))
	var motion: String = str(config.get("motionType", "recoil" if is_attack else "none"))
	_played_heavy = pose == "attack_heavy"
	_played_effect = str(config.get("vfxId", "slash_arc" if is_attack else ""))
	var target := state.get_enemy(target_index)
	if target == null and motion == "lunge":
		target = state.get_first_alive_enemy()
	actor.sprite.perform(pose, motion, target.world_pos.x if target != null else INF)
	if _played_effect == "reload_slide":
		_vfx.reload(actor.sprite.position + actor.sprite.attack_anchor_local())
	elif _played_effect == "drone_sync":
		_vfx.reload(actor.sprite.position + actor.sprite.drone_emitter_local(), UI.accent(STS.CharacterClass.DEFECT))
	elif _played_effect == "blade_ready":
		_vfx.reload(actor.sprite.position + actor.sprite.attack_anchor_local(), UI.BLADE_LIME)


func _on_damage(source_id: String, target_id: String, _amount: int, blocked: int, unblocked: int, is_loss: bool) -> void:
	if state == null:
		return
	var target: CombatEntity = state.get_entity_by_id(target_id)
	var source: CombatEntity = state.get_entity_by_id(source_id)
	if not _views.has(target):
		_schedule_refresh()
		return
	var tangible: bool = source != target and _views.has(source) and not is_loss
	var origin: Vector2 = target.world_pos
	var effect: String = _played_effect if source == state.player else "slash_arc"
	var heavy: bool = tangible and (source == state.player and _played_heavy or source is EnemyCombatant and state.is_boss and _amount >= 18)
	_played_heavy = false
	if tangible:
		var attacker: EntityView = _views[source]
		origin = attacker.sprite.position + attacker.sprite.attack_anchor_local()
		if source is EnemyCombatant:
			attacker.sprite.play_attack(false)
		elif attacker.sprite.weapon_style == "mechanical" and effect in ["drone_laser", "drone_laser_heavy", "drone_sync"]:
			effect = "drone_laser" if effect == "drone_sync" else effect
			origin = attacker.sprite.position + attacker.sprite.drone_emitter_local()
		elif attacker.sprite.weapon_style == "melee" and effect in ["slash_arc", "heavy_cleave"]:
			# Card resolution is synchronous. Align the visual impact with the forward keyframe.
			var impact_point := target.world_pos
			var blade_origin := attacker.sprite.position + attacker.sprite.attack_anchor_local()
			blade_origin.x = maxf(blade_origin.x, impact_point.x - 13)
			var cut: String = "blade_heavy" if effect == "heavy_cleave" else "blade_light"
			var advance: Tween = create_tween()
			advance.tween_interval(attacker.sprite.MELEE_ADVANCE)
			advance.tween_callback(_damage_feedback.bind(target, blade_origin, impact_point, unblocked, blocked, true, cut, heavy))
			return
		attacker.sprite.hitstop()
	_damage_feedback(target, origin, target.world_pos, unblocked, blocked, tangible, effect, heavy)


func _damage_feedback(target: CombatEntity, origin: Vector2, point: Vector2, unblocked: int, blocked: int, tangible: bool, effect: String, heavy: bool) -> void:
	var view: EntityView = _views.get(target)
	if view != null:
		if unblocked > 0:
			view.sprite.play_hit()
		view.sprite.hitstop()
	_vfx.hit(origin, point, tangible, blocked > 0 and unblocked == 0, effect)
	if heavy:
		_vfx.impact_frame()
	_schedule_refresh()


func _on_block(id: String, _amount: int, _total: int) -> void:
	if state != null:
		var target: CombatEntity = state.get_entity_by_id(id)
		if _views.has(target):
			(_views[target] as EntityView).sprite.play_block()
			var color := Color("#bbe0ec")
			if target == state.player:
				match _played_effect:
					"drone_guard": color = UI.accent(STS.CharacterClass.DEFECT)
					"blade_guard": color = UI.BLADE_LIME
			_vfx.shield(target.world_pos, color)
	_schedule_refresh()


func _on_heal(id: String, _amount: int) -> void:
	if state != null:
		var target: CombatEntity = state.get_entity_by_id(id)
		if _views.has(target):
			(_views[target] as EntityView).sprite.play_buff()
	_schedule_refresh()


func _on_float(pos: Vector2, message: String, tint: Color, _style: String) -> void:
	_vfx.floating(pos, message, tint, _style)


func _on_shake(intensity: float, duration: float) -> void:
	_vfx.shake(intensity, duration)
