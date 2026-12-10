class_name CardGridModal
extends ColorRect
## 牌堆浏览与异步选择共用一个面板，始终将原始候选对象交回发起者。

var _request: Dictionary = {}
var _choices: Array = []
var _selected: Array = []
var _title := Label.new()
var _sort := OptionButton.new()
var _grid := HFlowContainer.new()
var _scroll := ScrollContainer.new()
var _count := Label.new()
var _confirm := Button.new()
var _close := Button.new()
var _preview := CardView.new()
var _controls: Dictionary = {}


func _ready() -> void:
	hide()
	add_to_group("card_grid_modal")
	add_to_group("combat_input_blockers")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	color = Color(0.025, 0.03, 0.05, 0.96)
	theme = ThemeFactory.get_global_theme()
	var layout := VBoxContainer.new()
	add_child(layout)
	layout.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	layout.offset_left = 70
	layout.offset_right = -70
	layout.offset_top = 55
	layout.offset_bottom = -50
	layout.add_theme_constant_override("separation", 24)
	var header := HBoxContainer.new()
	layout.add_child(header)
	ThemeFactory.apply_title_label(_title, 36)
	_title.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(_title)
	for label: String in ["原始顺序", "按名称", "按费用", "按类型"]:
		_sort.add_item(label)
	header.add_child(_sort)
	_sort.item_selected.connect(func(_index: int) -> void: _build_grid())
	var body := HBoxContainer.new()
	body.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 32)
	layout.add_child(body)
	body.add_child(_scroll)
	_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# 卡面费用球与发光描边越过 CardView 本身的边界，四周预留绘制空间。
	var inset := MarginContainer.new()
	inset.size_flags_horizontal = SIZE_EXPAND_FILL
	for side: String in ["left", "top", "right", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 20)
	_scroll.add_child(inset)
	inset.add_child(_grid)
	_grid.size_flags_horizontal = SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 30)
	_grid.add_theme_constant_override("v_separation", 32)
	body.add_child(_preview)
	_preview.size_flags_vertical = SIZE_SHRINK_CENTER
	_preview.set_card_scale(1.3)
	_preview.interactive = false
	var footer := HBoxContainer.new()
	layout.add_child(footer)
	_count.size_flags_horizontal = SIZE_EXPAND_FILL
	footer.add_child(_count)
	ThemeFactory.apply_styled_button(_close, "ghost")
	ThemeFactory.apply_styled_button(_confirm, "gold")
	footer.add_child(_close)
	footer.add_child(_confirm)
	_close.pressed.connect(func() -> void: _finish([]))
	_confirm.pressed.connect(func() -> void: _finish(_selected.duplicate()))
	var bus: Node = UIHelpers.get_event_bus()
	bus.connect("card_choice_requested", open_choice)
	bus.connect("deck_view_requested", open_deck)


func open_deck(_pile: int, title: String, cards: Array) -> void:
	if visible and not _request.is_empty():
		return
	_present({}, title, cards)


func open_choice(request: Dictionary) -> void:
	_present(request, str(request.get("title_cn", "选择卡牌")), request.get("cards", []))


func _present(request: Dictionary, title: String, cards: Array) -> void:
	UIHelpers.emit_tooltip_hide()
	_request = request
	_choices = cards.duplicate()
	_selected.clear()
	_title.text = title
	_close.text = "返回" if request.is_empty() else "取消"
	_close.visible = request.is_empty() or bool(request.get("can_cancel", false))
	_confirm.text = "确认选择"
	_confirm.visible = not request.is_empty()
	_sort.select(0)
	_sort.visible = request.is_empty() or str(request.get("action_type", "")) not in ["scry", "option"]
	_preview.visible = false
	_scroll.scroll_vertical = 0
	show()
	_build_grid()
	if _close.visible:
		_close.grab_focus()


func _build_grid() -> void:
	_controls.clear()
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	var ordered: Array = _choices.duplicate()
	if _sort.selected > 0:
		ordered.sort_custom(_less)
	for candidate: Variant in ordered:
		if candidate is CardInstance:
			var view := CardView.new()
			_grid.add_child(view)
			view.setup(candidate)
			view.set_card_scale(1.1)
			view.card_clicked.connect(func(v: CardView) -> void: _toggle(v.card_instance))
			view.card_hovered.connect(func(v: CardView) -> void: _show_preview(v.card_instance))
			_controls[candidate] = view
		elif candidate is Dictionary:
			var option: Button = _build_option(candidate)
			_grid.add_child(option)
			option.pressed.connect(_toggle.bind(candidate))
			_controls[candidate] = option
	_update_selection()


func _build_option(candidate: Dictionary) -> Button:
	var title: String = str(candidate.get("name_cn", "未登记选项"))
	var description: String = str(candidate.get("description_cn", ""))
	var option := Button.new()
	ThemeFactory.apply_styled_button(option)
	option.toggle_mode = true
	option.text = title if description.is_empty() else title + "\n" + description
	option.custom_minimum_size = Vector2(200, 82)
	option.size_flags_vertical = SIZE_SHRINK_BEGIN

	var texture: Texture2D = CardArtDrawer.get_card_print(str(candidate.get("card_id", "")))
	if texture == null:
		return option

	option.tooltip_text = option.text
	option.text = ""
	option.accessibility_name = title
	option.accessibility_description = description
	option.custom_minimum_size = Vector2(290, 320)
	var selected_style := ThemeFactory.create_button_style(ThemeFactory.BTN_PRIMARY, ThemeFactory.BORDER_GOLD_BRIGHT, 7, 3)
	option.add_theme_stylebox_override("pressed", selected_style)
	option.add_theme_stylebox_override("hover_pressed", selected_style)
	var content := VBoxContainer.new()
	content.name = "OptionContent"
	content.mouse_filter = MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 8)
	option.add_child(content)
	content.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	content.offset_left = 13
	content.offset_right = -13
	content.offset_top = 13
	content.offset_bottom = -13

	var picture := TextureRect.new()
	picture.name = "Illustration"
	picture.texture = texture
	picture.custom_minimum_size.y = 165
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	content.add_child(picture)

	var heading := Label.new()
	heading.text = title
	heading.mouse_filter = MOUSE_FILTER_IGNORE
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	heading.add_theme_font_size_override("font_size", 24)
	content.add_child(heading)
	var body := Label.new()
	body.text = description
	body.mouse_filter = MOUSE_FILTER_IGNORE
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 17)
	content.add_child(body)
	return option


func _less(a: Variant, b: Variant) -> bool:
	if not (a is CardInstance and b is CardInstance):
		return false
	var left: CardInstance = a
	var right: CardInstance = b
	match _sort.selected:
		2:
			if left.get_effective_cost() != right.get_effective_cost():
				return left.get_effective_cost() < right.get_effective_cost()
		3:
			if left.get_def().type != right.get_def().type:
				return left.get_def().type < right.get_def().type
	return left.get_display_name() < right.get_display_name()


func _show_preview(card: CardInstance) -> void:
	if not bool(_request.get("show_upgrade_preview", false)) or not card.can_upgrade():
		return
	_preview.setup_from_def(card.get_def(), card.upgrade_level + 1)
	_preview.show()


func _toggle(candidate: Variant) -> void:
	if _request.is_empty():
		return
	if _selected.has(candidate):
		_selected.erase(candidate)
	else:
		var maximum: int = int(_request.get("max_select", 1))
		if maximum == 1:
			_selected.clear()
		if _selected.size() < maximum:
			_selected.append(candidate)
	_update_selection()


func _update_selection() -> void:
	for candidate: Variant in _controls:
		var item: Control = _controls[candidate]
		if item is CardView:
			(item as CardView).set_highlighted(_selected.has(candidate))
		elif item is Button:
			(item as Button).set_pressed_no_signal(_selected.has(candidate))
	if _request.is_empty():
		_count.text = "共 %d 张牌" % _choices.size()
	else:
		var minimum: int = int(_request.get("min_select", 1))
		var maximum: int = int(_request.get("max_select", 1))
		_count.text = "已选择 %d / %d" % [_selected.size(), maximum]
		_confirm.disabled = _selected.size() < minimum or _selected.size() > maximum


func _finish(result: Array) -> void:
	var request_id: String = str(_request.get("request_id", ""))
	hide()
	_request = {}
	_choices.clear()
	_selected.clear()
	UIHelpers.emit_tooltip_hide()
	if not request_id.is_empty():
		UIHelpers.get_event_bus().card_choice_resolved.emit(request_id, result)


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _close.visible:
			_finish([])
