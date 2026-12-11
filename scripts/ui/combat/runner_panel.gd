extends PanelContainer

const UI = preload("res://scripts/ui/combat/battle_ui_style.gd")
const Parts = preload("res://scripts/data/runner_01_cards.gd")
const Dialogue = preload("res://scripts/combat/dialogue_encounter.gd")
const SLOT_NAMES := {"barrel": "枪管", "stock": "枪托", "sight": "瞄具", "magazine": "弹匣"}
const DRONE_MODES := {"empty": "空位", "cruise": "巡航", "shield": "护盾"}

var _heading := Label.new()
var _slots := GridContainer.new()
var _parts: Dictionary = {}
var _album := Label.new()
var _selected_parts: Dictionary = {}
var _controller: CombatController
var _cancel_selection: Callable


func setup(controller: CombatController, cancel_selection: Callable) -> void:
	_controller = controller
	_cancel_selection = cancel_selection


func _ready() -> void:
	add_theme_stylebox_override("panel", ThemeFactory.create_panel_style(
		Color("10161cee"), UI.RULE, 1, 5, 5, 12, 8))
	var stack := VBoxContainer.new()
	add_child(stack)
	_heading.add_theme_font_size_override("font_size", 19)
	stack.add_child(_heading)
	_slots.columns = 2
	stack.add_child(_slots)
	for slot: String in Parts.SLOTS:
		var button := Button.new()
		button.name = "Install_" + slot
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UI.button(button)
		button.add_theme_font_size_override("font_size", 17)
		button.pressed.connect(_install.bind(slot))
		_slots.add_child(button)
		_parts[slot] = button
	_album.add_theme_font_size_override("font_size", 18)
	_album.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_album.mouse_filter = MOUSE_FILTER_PASS
	stack.add_child(_album)
	minimum_size_changed.connect(_fit_height)


func _fit_height() -> void:
	size.y = get_combined_minimum_size().y


func refresh(state: CombatState) -> void:
	visible = state.run.uses_runner_cards() and not state.runner_data.is_empty()
	if not visible:
		return
	var role: int = state.run.character_class
	_slots.visible = role == STS.CharacterClass.IRONCLAD
	_album.visible = role == STS.CharacterClass.SILENT
	var data: Dictionary = state.runner_data
	match role:
		STS.CharacterClass.IRONCLAD:
			_heading.text = "实弹 %d/%d　后坐 %d" % [data.ammo, data.capacity, data.recoil]
			_refresh_parts(data)
		STS.CharacterClass.DEFECT:
			var slots: PackedStringArray = []
			for drone: Dictionary in data.drones:
				var status: String = DRONE_MODES.get(drone.mode, "")
				if int(drone.restart_turn) > 0:
					status = "重启中"
				elif drone.mode == "cruise" and drone.fired:
					status += " · 已追击"
				slots.append("%s %s" % [drone.id, status])
			_heading.text = "编队　" + "　/　".join(slots)
		STS.CharacterClass.SILENT:
			var sample: Dictionary = data.album
			var form_name: String = str(data.form_name)
			var source_name: String = str(sample.get("source_name", ""))
			var alias: String = Dialogue.patrol_alias(state.run, str(sample.get("enemy_id", "")))
			if not alias.is_empty():
				source_name = alias
				if str(data.form).begins_with("enemy:"):
					form_name = source_name + "墨影"
			_heading.text = "形态　%s" % form_name
			_album.text = "相册空白" if sample.is_empty() else "相册　%s · %s（%d 费）" % [
				source_name, sample.name_cn, int(sample.cost)]
			_album.tooltip_text = str(sample.get("description_cn", ""))


func _refresh_parts(data: Dictionary) -> void:
	_selected_parts.clear()
	for card: CardInstance in _controller.get_ready_parts():
		_selected_parts[card.def_id.get_slice("_", 3)] = card
	for slot: String in Parts.SLOTS:
		var button: Button = _parts[slot]
		var part: CardInstance = _selected_parts.get(slot)
		var fitted: String = Parts.part_name(str(data.installed[slot]))
		if part == null:
			button.text = "%s　%s" % [SLOT_NAMES[slot], "空槽" if fitted.is_empty() else fitted]
			button.disabled = true
			button.tooltip_text = fitted
			continue
		var check: Dictionary = _controller.can_play_card(part)
		var cost: int = _controller.runner_cost(part, part.get_def().cost)
		button.text = "%s　装 %s · %d" % [SLOT_NAMES[slot], part.get_def().name_cn, cost]
		button.disabled = not bool(check.ok)
		button.tooltip_text = "%s\n%s" % [str(check.get("reason", "")), part.get_def().format_description()]


func _install(slot: String) -> void:
	var part: CardInstance = _selected_parts.get(slot)
	if part != null:
		_cancel_selection.call()
		_controller.play_card(part)
