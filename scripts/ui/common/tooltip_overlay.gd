class_name TooltipOverlay
extends Control

## 全局顶层悬浮提示框 & 多关键字卡片栈 + Toast 轻提示层（MOUSE_FILTER_IGNORE）。
## 自动监听 EventBus：
## - `tooltip_show_requested(title, body, screen_pos, accent_color)`
## - `tooltip_multi_show_requested(entries, screen_pos)`
## - `tooltip_hide_requested()`
## - `toast_requested(message, color)`

const CARD_WIDTH: float = 296.0
const CARD_GAP_Y: float = 8.0
const COL_GAP_X: float = 10.0
const SCREEN_MARGIN: float = 14.0
const TOP_SAFE_MARGIN: float = 12.0
const ANCHOR_OFFSET_X: float = 18.0
const MAX_CARDS_PER_COL: int = 4

var _stack_root: HBoxContainer = null
var _toast_box: VBoxContainer = null
var _anchor_pos: Vector2 = Vector2.ZERO
var _prefer_left: bool = false
var _anchor_width_hint: float = 0.0
var _fade_tween: Tween = null
var _visible_count: int = 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 200
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_containers()
	_bind_event_bus()


func _build_containers() -> void:
	_stack_root = HBoxContainer.new()
	_stack_root.name = "TooltipStack"
	_stack_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack_root.add_theme_constant_override("separation", int(COL_GAP_X))
	_stack_root.visible = false
	add_child(_stack_root)

	_toast_box = VBoxContainer.new()
	_toast_box.name = "ToastContainer"
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_box.offset_left = -320.0
	_toast_box.offset_right = 320.0
	_toast_box.offset_top = 118.0
	_toast_box.offset_bottom = 360.0
	_toast_box.add_theme_constant_override("separation", 8)
	add_child(_toast_box)


func _bind_event_bus() -> void:
	var bus: Node = UIHelpers.get_event_bus()
	if bus == null:
		return
	if bus.has_signal("tooltip_show_requested"):
		var cb1: Callable = _on_tooltip_show_requested
		if not bus.is_connected("tooltip_show_requested", cb1):
			bus.connect("tooltip_show_requested", cb1)
	if bus.has_signal("tooltip_multi_show_requested"):
		var cb2: Callable = _on_tooltip_multi_show_requested
		if not bus.is_connected("tooltip_multi_show_requested", cb2):
			bus.connect("tooltip_multi_show_requested", cb2)
	if bus.has_signal("tooltip_hide_requested"):
		var cb3: Callable = hide_tooltips
		if not bus.is_connected("tooltip_hide_requested", cb3):
			bus.connect("tooltip_hide_requested", cb3)
	if bus.has_signal("toast_requested"):
		var cb4: Callable = _on_toast_requested
		if not bus.is_connected("toast_requested", cb4):
			bus.connect("toast_requested", cb4)


func _on_tooltip_show_requested(title: String, body: String, screen_pos: Vector2, accent_color: Color) -> void:
	show_tooltip(title, body, screen_pos, accent_color)


func _on_tooltip_multi_show_requested(entries: Array, screen_pos: Vector2) -> void:
	show_tooltips_untyped(entries, screen_pos)


func _on_toast_requested(message: String, color: Color) -> void:
	show_toast(message, color, 2.2)


## 显示单条 Tooltip（支持可选副标题与风味斜体文本）
func show_tooltip(
	title: String,
	body: String,
	anchor_global_pos: Vector2,
	accent_color: Color = ThemeFactory.BORDER_GOLD,
	subtitle: String = "",
	flavor: String = ""
) -> void:
	if title.is_empty() and body.is_empty():
		hide_tooltips()
		return
	var items: Array[Dictionary] = [{
		"title": title,
		"body": body,
		"accent": accent_color,
		"subtitle": subtitle,
		"flavor": flavor,
	}]
	show_tooltips(items, anchor_global_pos)


## 兼容无类型 Array（如 EventBus.tooltip_multi_show_requested）
func show_tooltips_untyped(items: Array, anchor_global_pos: Vector2) -> void:
	var typed: Array[Dictionary] = []
	var prefer_left: bool = false
	var width_hint: float = 0.0
	for raw: Variant in items:
		if raw is Dictionary:
			var d: Dictionary = raw as Dictionary
			if d.has("_meta_prefer_left"):
				prefer_left = bool(d.get("_meta_prefer_left", false))
			if d.has("_meta_anchor_width"):
				width_hint = float(d.get("_meta_anchor_width", 0.0))
			var t: String = str(d.get("title", ""))
			var b: String = str(d.get("body", ""))
			if not t.is_empty() or not b.is_empty():
				typed.append(d)
	show_tooltips(typed, anchor_global_pos, prefer_left, width_hint)


## 显示多条关键字/状态卡片栈，自动分列并钳制在视口边界内（1920x1080 自适应）
func show_tooltips(
	items: Array[Dictionary],
	anchor_global_pos: Vector2,
	prefer_left: bool = false,
	anchor_width_hint: float = 0.0
) -> void:
	if _stack_root == null:
		_build_containers()
	_clear_stack_children()

	if items.is_empty():
		hide_tooltips()
		return

	_anchor_pos = anchor_global_pos
	_prefer_left = prefer_left
	_anchor_width_hint = maxf(0.0, anchor_width_hint)
	_visible_count = items.size()

	var current_col: VBoxContainer = null
	var count_in_col: int = 0
	for item: Dictionary in items:
		if current_col == null or count_in_col >= MAX_CARDS_PER_COL:
			current_col = VBoxContainer.new()
			current_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
			current_col.add_theme_constant_override("separation", int(CARD_GAP_Y))
			_stack_root.add_child(current_col)
			count_in_col = 0
		var card: PanelContainer = _create_tooltip_card(item)
		current_col.add_child(card)
		count_in_col += 1

	_stack_root.reset_size()
	_stack_root.visible = true
	_reposition_stack()
	call_deferred("_reposition_stack")

	if is_inside_tree():
		if _fade_tween != null and _fade_tween.is_valid():
			_fade_tween.kill()
		_stack_root.modulate.a = 0.0
		_fade_tween = create_tween()
		_fade_tween.tween_property(_stack_root, "modulate:a", 1.0, UIHelpers.get_anim_duration(0.085))


func hide_tooltips() -> void:
	_visible_count = 0
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if _stack_root != null:
		_stack_root.visible = false
		_clear_stack_children()


func is_tooltip_visible() -> bool:
	return _stack_root != null and _stack_root.visible and _visible_count > 0


## 显示全局轻提示横幅（Toast）
func show_toast(message: String, color: Color = ThemeFactory.TEXT_GOLD, duration: float = 2.2) -> void:
	if _toast_box == null:
		_build_containers()
	if message.is_empty():
		return

	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override(
		"panel",
		ThemeFactory.create_panel_style(Color(0.07, 0.08, 0.11, 0.94), color, 2, 10, 12, 22, 10)
	)
	var lbl: Label = Label.new()
	lbl.text = message
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	lbl.add_theme_font_size_override("font_size", 21)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.9))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(lbl)
	_toast_box.add_child(panel)

	if is_inside_tree():
		panel.modulate.a = 0.0
		var tw: Tween = panel.create_tween()
		tw.tween_property(panel, "modulate:a", 1.0, 0.16)
		tw.tween_interval(maxf(0.4, duration))
		tw.tween_property(panel, "modulate:a", 0.0, 0.28)
		tw.tween_callback(panel.queue_free)


func _clear_stack_children() -> void:
	if _stack_root == null:
		return
	for ch: Node in _stack_root.get_children():
		_stack_root.remove_child(ch)
		ch.queue_free()


func _create_tooltip_card(item: Dictionary) -> PanelContainer:
	var title: String = str(item.get("title", ""))
	var body: String = str(item.get("body", ""))
	var subtitle: String = str(item.get("subtitle", ""))
	var flavor: String = str(item.get("flavor", ""))
	var raw_accent: Variant = item.get("accent", item.get("accent_color", ThemeFactory.BORDER_GOLD))
	var accent: Color = raw_accent as Color if raw_accent is Color else ThemeFactory.BORDER_GOLD
	var width: float = float(item.get("width", CARD_WIDTH))

	# 深灰金边羊皮纸质感面板
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.095, 0.10, 0.125, 0.97)
	sb.border_color = accent
	sb.border_width_left = 4
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 13.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.68)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(2.0, 4.0)
	sb.anti_aliasing = true

	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(width, 0.0)
	panel.add_theme_stylebox_override("panel", sb)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)

	if not title.is_empty():
		var head_row: HBoxContainer = HBoxContainer.new()
		head_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head_row.add_theme_constant_override("separation", 8)
		vbox.add_child(head_row)

		var title_lbl: Label = Label.new()
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_lbl.text = title
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_lbl.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
		title_lbl.add_theme_font_size_override("font_size", 18)
		title_lbl.add_theme_color_override("font_color", accent.lightened(0.14))
		title_lbl.add_theme_constant_override("outline_size", 2)
		title_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.9))
		head_row.add_child(title_lbl)

		if not subtitle.is_empty():
			var sub_lbl: Label = Label.new()
			sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sub_lbl.text = subtitle
			sub_lbl.add_theme_font_override("font", ThemeFactory.get_cn_font(false))
			sub_lbl.add_theme_font_size_override("font_size", 13)
			sub_lbl.add_theme_color_override("font_color", accent.lerp(ThemeFactory.TEXT_MUTED, 0.45))
			head_row.add_child(sub_lbl)

		var rule: ColorRect = ColorRect.new()
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rule.custom_minimum_size = Vector2(0.0, 1.0)
		rule.color = Color(accent.r, accent.g, accent.b, 0.36)
		vbox.add_child(rule)

	if not body.is_empty():
		var body_lbl: RichTextLabel = RichTextLabel.new()
		body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body_lbl.bbcode_enabled = true
		body_lbl.fit_content = true
		body_lbl.scroll_active = false
		body_lbl.custom_minimum_size = Vector2(width - 28.0, 0.0)
		var formatted: String = body if bool(item.get("raw_bbcode", false)) else UIHelpers.format_tooltip_body_bbcode(body)
		body_lbl.text = formatted
		body_lbl.add_theme_font_override("normal_font", ThemeFactory.get_cn_font(false))
		body_lbl.add_theme_font_override("bold_font", ThemeFactory.get_cn_font(true))
		var body_size := 15 if flavor.is_empty() else 18
		body_lbl.add_theme_font_size_override("normal_font_size", body_size)
		body_lbl.add_theme_font_size_override("bold_font_size", body_size)
		body_lbl.add_theme_color_override("default_color", ThemeFactory.TEXT_PRIMARY)
		vbox.add_child(body_lbl)

	if not flavor.is_empty():
		var fl_lbl: Label = Label.new()
		fl_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fl_lbl.text = "“%s”" % flavor
		fl_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fl_lbl.custom_minimum_size = Vector2(width - 28.0, 0.0)
		fl_lbl.add_theme_font_override("font", ThemeFactory.get_cn_font(false))
		fl_lbl.add_theme_font_size_override("font_size", 16)
		fl_lbl.add_theme_constant_override("line_spacing", 2)
		fl_lbl.add_theme_color_override("font_color", Color(0.77, 0.75, 0.70))
		vbox.add_child(fl_lbl)

	return panel


func _reposition_stack() -> void:
	if _stack_root == null or not _stack_root.visible:
		return
	var vp_size: Vector2 = size
	if vp_size.x <= 4.0 or vp_size.y <= 4.0:
		vp_size = get_viewport_rect().size
	if vp_size.x <= 4.0 or vp_size.y <= 4.0:
		vp_size = Vector2(1920.0, 1080.0)

	var est_size: Vector2 = _stack_root.get_combined_minimum_size()
	var actual_sz: Vector2 = Vector2(maxf(est_size.x, _stack_root.size.x), maxf(est_size.y, _stack_root.size.y))
	_stack_root.size = actual_sz

	var x: float = _anchor_pos.x + ANCHOR_OFFSET_X
	var y: float = _anchor_pos.y - 8.0

	if _prefer_left:
		x = _anchor_pos.x - _anchor_width_hint - actual_sz.x - ANCHOR_OFFSET_X
		if x < SCREEN_MARGIN:
			x = _anchor_pos.x + ANCHOR_OFFSET_X
	elif x + actual_sz.x > vp_size.x - SCREEN_MARGIN:
		var flipped: float = _anchor_pos.x - _anchor_width_hint - actual_sz.x - ANCHOR_OFFSET_X
		if flipped >= SCREEN_MARGIN:
			x = flipped

	x = clampf(x, SCREEN_MARGIN, maxf(SCREEN_MARGIN, vp_size.x - actual_sz.x - SCREEN_MARGIN))
	y = clampf(y, TOP_SAFE_MARGIN, maxf(TOP_SAFE_MARGIN, vp_size.y - actual_sz.y - SCREEN_MARGIN))
	_stack_root.position = Vector2(x, y)
