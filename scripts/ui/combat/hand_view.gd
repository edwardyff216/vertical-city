class_name HandView
extends Control
const INDUSTRIAL = preload("res://scripts/ui/combat/battle_ui_style.gd")
const BattleCard = preload("res://scripts/ui/combat/battle_card.gd")

signal card_selected(card: CardInstance, dragging: bool)
signal selection_cancelled()

var _views: Dictionary = {}
var _cards: Array[CardInstance] = []
var _state: CombatState
var _active_card: CardInstance
var _hover: CardInstance
var _dragged_card: CardInstance
var presentations: Dictionary
const GUTTER_PX := 12.0
const NEIGHBOR_SHIFT_PX := 8.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(_layout)
	get_viewport().size_changed.connect(_layout)


func refresh(state: CombatState, controller: Node) -> void:
	_state = state
	var next_cards: Array[CardInstance] = state.hand.duplicate()
	var default_target: EnemyCombatant = state.get_first_alive_enemy()
	for i: int in next_cards.size():
		var card: CardInstance = next_cards[i]
		var view: CardView = _views.get(card)
		if view == null:
			view = BattleCard.new()
			view.set("accent", INDUSTRIAL.accent(state.player.character_class))
			view.set("cost_fill", INDUSTRIAL.energy_fill(state.player.character_class))
			var presentation: Dictionary = presentations.get(card.def_id, {})
			view.set("effect_id", str(presentation.get("vfxId", "")))
			_views[card] = view
			add_child(view)
			view.setup(card)
			view.card_clicked.connect(func(v: CardView) -> void: card_selected.emit(v.card_instance, false))
			view.card_drag_started.connect(func(v: CardView) -> void: card_selected.emit(v.card_instance, true))
			view.card_right_clicked.connect(func(_v: CardView) -> void: selection_cancelled.emit())
			view.card_hovered.connect(_hover_card)
			view.card_unhovered.connect(_unhover_card)
		view.auto_show_tooltips = _dragged_card == null
		view.set_hotkey_label(str((i + 1) % 10))
		var play: Dictionary = controller.call("can_play_card", card, default_target.index if default_target else -1)
		view.set_playable(bool(play.get("ok", false)))
		view.set_dimmed(not bool(play.get("ok", false)))
		view.update_preview(DamageCalc.preview_card_values(card, state))
	# Removing a hovered view can trigger layout synchronously via mouse_exited.
	# Publish the new hand only once every card in it has a configured view.
	_cards = next_cards
	for card: CardInstance in _views.keys():
		if not _cards.has(card):
			var stale: CardView = _views[card]
			_views.erase(card)
			if card == _hover:
				_hover = null
			remove_child(stale)
			stale.queue_free()
	_layout()


func select(card: CardInstance) -> void:
	if _active_card != null and _active_card != card:
		preview_target(null)
	var released: BattleCard
	if _dragged_card != null and _dragged_card != card:
		released = _views.get(_dragged_card)
		_dragged_card = null
		_hover = null
	_active_card = card
	if card != null and _hover != card:
		_hover = null
	for key: CardInstance in _cards:
		var view: CardView = _views[key]
		view.auto_show_tooltips = _dragged_card == null
		view.set_highlighted(key == card)
	_layout(true)
	if released != null:
		released.end_pointer_drag()


func begin_drag(card: CardInstance, pointer: Vector2) -> void:
	var view: BattleCard = _views[card]
	_dragged_card = card
	_hover = null
	for other: CardView in _views.values():
		other.auto_show_tooltips = false
	view.begin_pointer_drag(pointer)
	_layout(true)


func move_drag(pointer: Vector2) -> void:
	var view: BattleCard = _views.get(_dragged_card)
	if view != null:
		view.move_pointer_drag(pointer)


func set_drag_targeted(targeted: bool) -> void:
	var view: BattleCard = _views.get(_dragged_card)
	if view != null:
		view.set_drag_targeted(targeted)


func preview_target(enemy: EnemyCombatant) -> void:
	if _views.has(_active_card):
		var view: CardView = _views[_active_card]
		view.update_preview(DamageCalc.preview_card_values(_active_card, _state, enemy))


func card_anchor(card: CardInstance) -> Vector2:
	var view: BattleCard = _views.get(card)
	return position + view.position + view.top_anchor() if view else position + size * 0.5


func _hover_card(view: CardView) -> void:
	if _dragged_card != null:
		return
	_hover = view.card_instance
	_layout(true)


func _unhover_card(view: CardView) -> void:
	if _hover == view.card_instance:
		_hover = null
		_layout(true)


func _layout(animate: bool = false) -> void:
	var count: int = _cards.size()
	if count == 0 or not is_inside_tree() or size.x <= 0:
		return
	var canvas_to_pixels := get_viewport().get_final_transform() * get_global_transform_with_canvas()
	var pixel: float = 1.0 / maxf(canvas_to_pixels.x.length(), 0.01)
	var usable: float = maxf(1, size.x - (NEIGHBOR_SHIFT_PX + 4.0) * pixel * 2.0)
	var gap: float = GUTTER_PX * pixel
	var height_scale: float = clampf(size.y / 310.0, 0.64, 1.02)
	var fit_scale: float = (usable - (count - 1) * gap) / (count * CardView.BASE_SIZE.x)
	var card_scale: float = clampf(fit_scale, 0.35, height_scale)
	var width: float = CardView.BASE_SIZE.x * card_scale
	var step: float = minf(width + gap, (usable - width) / maxi(1, count - 1))
	var first_x: float = (size.x - width - (count - 1) * step) * 0.5
	var focus: CardInstance = null if _dragged_card != null else (_hover if _hover != null else _active_card)
	var focus_index: int = _cards.find(focus)
	for i: int in count:
		var card: CardInstance = _cards[i]
		var view: BattleCard = _views[card]
		var raised: bool = card == focus
		var lift: float = 28.0 if raised else 6.0 if view.upgrade_level > 0 else 0.0
		var magnification: float = 1.045 if raised else 1.0
		var shift: float = 0
		if focus_index >= 0 and absi(i - focus_index) == 1:
			shift = signi(i - focus_index) * NEIGHBOR_SHIFT_PX * pixel
		view.position = Vector2(first_x + i * step, size.y - CardView.BASE_SIZE.y * card_scale - 40)
		view.set_hand_pose(card_scale, Vector2(shift, -lift), magnification, maxf(0, step - width) * 0.5, animate)
		view.z_index = 8 if card == _dragged_card else (2 if raised else 0)
