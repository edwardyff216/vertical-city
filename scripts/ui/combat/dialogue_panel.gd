extends PanelContainer

const UI = preload("res://scripts/ui/combat/battle_ui_style.gd")
const Dialogue = preload("res://scripts/combat/dialogue_encounter.gd")

var _meters: Array[ProgressBar] = []
var _values: Array[Label] = []
var _buttons: Dictionary = {}
var _line := Label.new()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", ThemeFactory.create_panel_style(
		Color("121a20f4"), Color("708d82"), 2, 6, 5, 16, 9))
	var stack := VBoxContainer.new()
	stack.mouse_filter = MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 5)
	add_child(stack)
	var meters_grid := GridContainer.new()
	meters_grid.columns = 2
	meters_grid.mouse_filter = MOUSE_FILTER_IGNORE
	meters_grid.add_theme_constant_override("h_separation", 12)
	stack.add_child(meters_grid)
	for title: String in ["我方定力", "巡检机定力"]:
		var value := Label.new()
		value.mouse_filter = MOUSE_FILTER_IGNORE
		value.custom_minimum_size.x = 170
		value.set_meta("title", title)
		meters_grid.add_child(value)
		_values.append(value)
		var meter := ProgressBar.new()
		meter.mouse_filter = MOUSE_FILTER_IGNORE
		meter.max_value = Dialogue.MAX_RESOLVE
		meter.show_percentage = false
		meter.size_flags_horizontal = SIZE_EXPAND_FILL
		meter.size_flags_vertical = SIZE_SHRINK_CENTER
		meter.custom_minimum_size.y = 14
		meter.add_theme_stylebox_override("background", UI.box(Color("313939"), Color.TRANSPARENT, 0))
		var tint := Color("87c8b7") if _meters.is_empty() else Color("e5aa74")
		meter.add_theme_stylebox_override("fill", UI.box(tint, Color.TRANSPARENT, 0))
		meters_grid.add_child(meter)
		_meters.append(meter)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.mouse_filter = MOUSE_FILTER_IGNORE
	_line.add_theme_font_size_override("font_size", 19)
	stack.add_child(_line)
	for id: String in Dialogue.OPTIONS:
		var option: Dictionary = Dialogue.OPTIONS[id]
		var button := Button.new()
		button.name = "Dialogue" + id.capitalize()
		button.text = "%s　敌 -%d · 我 -%d · %d 能量" % [option.label, option.pressure, option.reply, Dialogue.ENERGY_COST]
		button.add_theme_font_size_override("font_size", 18)
		UI.button(button)
		stack.add_child(button)
		_buttons[id] = button
	minimum_size_changed.connect(_fit_height)


func _fit_height() -> void:
	size.y = get_combined_minimum_size().y


func connect_actions(controller: CombatController, cancel_selection: Callable) -> void:
	for id: String in _buttons:
		_buttons[id].pressed.connect(cancel_selection)
		_buttons[id].pressed.connect(controller.negotiate.bind(id))


func refresh(controller: CombatController) -> void:
	var progress: Dictionary = Dialogue.progress(controller.state.run)
	visible = not progress.is_empty()
	if not visible:
		return
	var san: int = controller.state.run.san
	var perceived: Dictionary = RunState.Perception.patrol_view(san)
	_values[1].set_meta("title", str(perceived.name))
	_values[1].add_theme_color_override("font_color", RunState.Perception.tint(san))
	for i: int in _meters.size():
		var amount: int = int(progress.player if i == 0 else progress.opponent)
		_meters[i].value = amount
		_values[i].text = "%s %d/%d" % [_values[i].get_meta("title"), amount, Dialogue.MAX_RESOLVE]
	for id: String in _buttons:
		var button: Button = _buttons[id]
		button.disabled = not controller.can_negotiate(id)
		button.tooltip_text = "敌方回合施压 −%d 定力。反质询耗尽定力时，发言被打断。" % Dialogue.ENEMY_ROUND_PRESSURE
	var suffix := ""
	if int(progress.player) == 0:
		suffix = "　定力耗尽"
	elif int(progress.turn) == controller.state.turn_num:
		suffix = "　下回合可再开口"
	_line.text = str(progress.line) + suffix
