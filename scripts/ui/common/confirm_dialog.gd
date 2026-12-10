class_name ConfirmDialog
extends Control

## 统一暗黑奇幻风格确认弹窗（确认结束回合 / 放弃本局 / 返回主菜单 / 通用提示）。
## 同时支持直接调用 `open(...)` 与经由 `EventBus.modal_requested("confirm", params)` 触发。

signal confirmed()
signal cancelled()
signal closed(is_confirmed: bool)

var _backdrop: ColorRect = null
var _dialog_panel: PanelContainer = null
var _title_label: Label = null
var _body_label: RichTextLabel = null
var _cancel_btn: Button = null
var _confirm_btn: Button = null
var _accent_bar: ColorRect = null

var _on_confirm: Callable = Callable()
var _on_cancel: Callable = Callable()
var _allow_backdrop_cancel: bool = true
var _active_request_id: String = ""
var _is_open: bool = false
var _anim_tween: Tween = null
var _return_focus: Control


func _ready() -> void:
	add_to_group("combat_input_blockers")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false
	_bind_event_bus()


func _bind_event_bus() -> void:
	var bus: Node = UIHelpers.get_event_bus()
	if bus != null and bus.has_signal("modal_requested"):
		var cb: Callable = _on_modal_requested
		if not bus.is_connected("modal_requested", cb):
			bus.connect("modal_requested", cb)


func _on_modal_requested(modal_id: String, params: Dictionary) -> void:
	if modal_id != "confirm":
		return
	_active_request_id = str(params.get("request_id", ""))
	var title: String = str(params.get("title", "确认操作"))
	var msg: String = str(params.get("message", "确定要继续吗？"))
	var ok_txt: String = str(params.get("confirm_text", "确认"))
	var cancel_txt: String = str(params.get("cancel_text", "取消"))
	var variant: String = str(params.get("confirm_variant", "danger"))
	var single_btn: bool = bool(params.get("notice_only", false))
	var backdrop_cancel: bool = bool(params.get("allow_backdrop_cancel", true))
	var raw_ok: Variant = params.get("on_confirm", Callable())
	var raw_cancel: Variant = params.get("on_cancel", Callable())
	var cb_ok: Callable = raw_ok as Callable if raw_ok is Callable else Callable()
	var cb_cancel: Callable = raw_cancel as Callable if raw_cancel is Callable else Callable()
	if single_btn:
		open_notice(title, msg, ok_txt, cb_ok)
	else:
		open(title, msg, ok_txt, cancel_txt, variant, cb_ok, cb_cancel, backdrop_cancel)


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.02, 0.025, 0.04, 0.78)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(_on_backdrop_input)
	add_child(_backdrop)

	var center_box: CenterContainer = CenterContainer.new()
	center_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center_box)

	_dialog_panel = PanelContainer.new()
	_dialog_panel.name = "DialogPanel"
	_dialog_panel.custom_minimum_size = Vector2(540.0, 260.0)
	_dialog_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_dialog_panel.add_theme_stylebox_override(
		"panel",
		ThemeFactory.create_panel_style(
			Color(0.09, 0.105, 0.14, 0.98),
			ThemeFactory.BORDER_GOLD_BRIGHT,
			3,
			12,
			22,
			32,
			24
		)
	)
	center_box.add_child(_dialog_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	_dialog_panel.add_child(vbox)

	_accent_bar = ColorRect.new()
	_accent_bar.custom_minimum_size = Vector2(0.0, 3.0)
	_accent_bar.color = ThemeFactory.BORDER_GOLD_BRIGHT
	vbox.add_child(_accent_bar)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeFactory.apply_title_label(_title_label, 30, ThemeFactory.TEXT_GOLD)
	vbox.add_child(_title_label)

	var sep: HSeparator = HSeparator.new()
	vbox.add_child(sep)

	_body_label = RichTextLabel.new()
	_body_label.bbcode_enabled = true
	_body_label.fit_content = true
	_body_label.scroll_active = false
	_body_label.custom_minimum_size = Vector2(460.0, 64.0)
	_body_label.add_theme_font_override("normal_font", ThemeFactory.get_cn_font(false))
	_body_label.add_theme_font_override("bold_font", ThemeFactory.get_cn_font(true))
	_body_label.add_theme_font_size_override("normal_font_size", 21)
	_body_label.add_theme_font_size_override("bold_font_size", 21)
	_body_label.add_theme_color_override("default_color", ThemeFactory.TEXT_PRIMARY)
	vbox.add_child(_body_label)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 6.0)
	vbox.add_child(spacer)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 26)
	vbox.add_child(btn_row)

	_cancel_btn = Button.new()
	_cancel_btn.custom_minimum_size = Vector2(170.0, 48.0)
	ThemeFactory.apply_styled_button(_cancel_btn, "ghost", 20)
	UIHelpers.attach_button_juice(_cancel_btn, 1.05, 0.96, true)
	_cancel_btn.pressed.connect(_handle_cancel)
	btn_row.add_child(_cancel_btn)

	_confirm_btn = Button.new()
	_confirm_btn.custom_minimum_size = Vector2(170.0, 48.0)
	ThemeFactory.apply_styled_button(_confirm_btn, "danger", 20)
	UIHelpers.attach_button_juice(_confirm_btn, 1.06, 0.96, true)
	_confirm_btn.pressed.connect(_handle_confirm)
	btn_row.add_child(_confirm_btn)


## 打开双按钮确认弹窗
func open(
	title: String,
	message: String,
	confirm_text: String = "确认",
	cancel_text: String = "取消",
	confirm_variant: String = "danger",
	on_confirm: Callable = Callable(),
	on_cancel: Callable = Callable(),
	allow_backdrop_cancel: bool = true
) -> void:
	if _dialog_panel == null:
		_build_ui()
	_on_confirm = on_confirm
	_on_cancel = on_cancel
	_allow_backdrop_cancel = allow_backdrop_cancel
	if not _is_open:
		_return_focus = get_viewport().gui_get_focus_owner()
	_is_open = true

	_title_label.text = title
	_body_label.text = "[center]%s[/center]" % message
	_confirm_btn.text = confirm_text
	_cancel_btn.text = cancel_text
	_cancel_btn.visible = not cancel_text.is_empty()
	ThemeFactory.apply_styled_button(_confirm_btn, confirm_variant, 20)

	match confirm_variant:
		"danger":
			_accent_bar.color = Color(0.92, 0.34, 0.32, 1.0)
		"success":
			_accent_bar.color = Color(0.42, 0.90, 0.52, 1.0)
		"gold":
			_accent_bar.color = ThemeFactory.BORDER_GOLD_BRIGHT
		_:
			_accent_bar.color = ThemeFactory.BORDER_GOLD

	visible = true
	var alternate: Button = _cancel_btn if _cancel_btn.visible else _confirm_btn
	for button: Button in [_confirm_btn, alternate]:
		var other: Button = alternate if button == _confirm_btn else _confirm_btn
		var other_path: NodePath = button.get_path_to(other)
		button.focus_next = other_path
		button.focus_previous = other_path
		for side: Side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
			button.set_focus_neighbor(side, other_path)
	_confirm_btn.grab_focus()
	UIHelpers.emit_tooltip_hide()
	_play_open_anim()


## 打开单按钮提示弹窗
func open_notice(
	title: String,
	message: String,
	ok_text: String = "确定",
	on_ok: Callable = Callable()
) -> void:
	open(title, message, ok_text, "", "gold", on_ok, Callable(), true)


func close(emit_cancel: bool = false) -> void:
	if not _is_open and not visible:
		return
	_hide_dialog()
	var req_id: String = _active_request_id
	_active_request_id = ""
	if emit_cancel:
		var cb: Callable = _on_cancel
		_on_confirm = Callable()
		_on_cancel = Callable()
		cancelled.emit()
		closed.emit(false)
		_emit_modal_closed(req_id, false)
		if cb.is_valid():
			cb.call()
	else:
		_on_confirm = Callable()
		_on_cancel = Callable()


func is_open() -> bool:
	return _is_open and visible


func _hide_dialog() -> void:
	_is_open = false
	hide()
	if is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus()
	_return_focus = null


func _play_open_anim() -> void:
	if not is_inside_tree():
		return
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	_backdrop.modulate.a = 0.0
	_dialog_panel.modulate.a = 0.0
	_dialog_panel.scale = Vector2(0.88, 0.88)
	_dialog_panel.pivot_offset = _dialog_panel.custom_minimum_size * 0.5
	var dur: float = UIHelpers.get_anim_duration(0.18)
	_anim_tween = create_tween()
	_anim_tween.set_parallel(true)
	_anim_tween.tween_property(_backdrop, "modulate:a", 1.0, dur)
	_anim_tween.tween_property(_dialog_panel, "modulate:a", 1.0, dur)
	_anim_tween.tween_property(_dialog_panel, "scale", Vector2.ONE, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	call_deferred("_sync_panel_pivot")


func _sync_panel_pivot() -> void:
	if _dialog_panel != null and is_instance_valid(_dialog_panel):
		_dialog_panel.pivot_offset = _dialog_panel.size * 0.5


func _handle_confirm() -> void:
	if not _is_open:
		return
	_hide_dialog()
	var req_id: String = _active_request_id
	_active_request_id = ""
	var cb: Callable = _on_confirm
	_on_confirm = Callable()
	_on_cancel = Callable()
	confirmed.emit()
	closed.emit(true)
	_emit_modal_closed(req_id, true)
	if cb.is_valid():
		cb.call()


func _handle_cancel() -> void:
	if not _is_open:
		return
	close(true)


func _emit_modal_closed(req_id: String, is_confirmed: bool) -> void:
	if req_id.is_empty():
		return
	var bus: Node = UIHelpers.get_event_bus()
	if bus != null and bus.has_signal("modal_closed"):
		bus.modal_closed.emit("confirm", {
			"request_id": req_id,
			"confirmed": is_confirmed,
		})


func _on_backdrop_input(event: InputEvent) -> void:
	if not _allow_backdrop_cancel or not _is_open:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			_handle_cancel()


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open or not visible:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				_handle_cancel()
			elif ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
				get_viewport().set_input_as_handled()
				_handle_confirm()
