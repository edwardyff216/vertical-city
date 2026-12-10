class_name TitleScreen
extends Control
## 《杀戮尖塔》主标题界面（全屏 1920x1080 响应式布局，纯程序化矢量装饰与斜切暗黑奇幻菜单）。

signal play_pressed
signal continue_pressed
signal compendium_pressed
signal history_pressed
signal settings_pressed
signal quit_pressed

var _bg: BgRenderer = null
var _backdrop_fx: Control = null
var _title_decor: Control = null
var _title_label: Label = null
var _title_glow_label: Label = null
var _subtitle_label: Label = null

var _continue_wrap: Control = null
var _continue_btn: Button = null
var _continue_sub_label: Label = null
var _continue_dot: ColorRect = null

var _menu_buttons: Array[Button] = []
var _menu_tweens: Dictionary = {}
var _time: float = 0.0
var _built: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	theme = ThemeFactory.get_global_theme()
	_build_ui()
	refresh()


func _process(delta: float) -> void:
	_time += delta
	if _title_decor != null:
		_title_decor.queue_redraw()
	if _backdrop_fx != null:
		_backdrop_fx.queue_redraw()
	if _title_glow_label != null:
		var pulse: float = 0.24 + 0.14 * sin(_time * 1.45)
		_title_glow_label.modulate = Color(1.0, 0.86, 0.42, pulse)


func _build_ui() -> void:
	if _built:
		return
	_built = true

	# 1. 全屏动态尖塔云海背景
	_bg = BgRenderer.new()
	_bg.name = "TitleBg"
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.set_scene_mode(1, "title")
	add_child(_bg)

	# 2. 左侧暗色渐变护眼遮罩 + 顶部星光剑影氛围层
	_backdrop_fx = Control.new()
	_backdrop_fx.name = "BackdropFx"
	_backdrop_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop_fx.draw.connect(_on_backdrop_fx_draw)
	add_child(_backdrop_fx)

	# 3. 顶部史诗标题区
	var title_anchor: Control = Control.new()
	title_anchor.name = "TitleAnchor"
	title_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_anchor.anchor_left = 0.0
	title_anchor.anchor_right = 1.0
	title_anchor.anchor_top = 0.06
	title_anchor.anchor_bottom = 0.44
	add_child(title_anchor)

	_title_decor = Control.new()
	_title_decor.name = "TitleDecor"
	_title_decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_decor.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_decor.draw.connect(_on_title_decor_draw)
	title_anchor.add_child(_title_decor)

	var title_vbox: VBoxContainer = VBoxContainer.new()
	title_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_vbox.set_anchors_preset(Control.PRESET_CENTER)
	title_vbox.anchor_left = 0.10
	title_vbox.anchor_right = 0.90
	title_vbox.anchor_top = 0.08
	title_vbox.anchor_bottom = 0.92
	title_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	title_vbox.add_theme_constant_override("separation", 10)
	title_anchor.add_child(title_vbox)

	# 重叠主标题（底层柔光 + 顶层金属金字）
	var title_stack: Control = Control.new()
	title_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_stack.custom_minimum_size = Vector2(0.0, 128.0)
	title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vbox.add_child(title_stack)

	_title_glow_label = Label.new()
	_title_glow_label.text = "垂 直 城 塞"
	_title_glow_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_glow_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_glow_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_glow_label.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	_title_glow_label.add_theme_font_size_override("font_size", 100)
	_title_glow_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.36, 1.0))
	_title_glow_label.add_theme_constant_override("outline_size", 22)
	_title_glow_label.add_theme_color_override("font_outline_color", Color(0.95, 0.65, 0.18, 0.72))
	_title_glow_label.modulate = Color(1.0, 0.86, 0.42, 0.30)
	_title_glow_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_stack.add_child(_title_glow_label)

	_title_label = Label.new()
	_title_label.text = "垂 直 城 塞"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_label.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	_title_label.add_theme_font_size_override("font_size", 98)
	_title_label.add_theme_color_override("font_color", Color(0.99, 0.90, 0.56, 1.0))
	_title_label.add_theme_constant_override("outline_size", 9)
	_title_label.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.03, 0.96))
	_title_label.add_theme_color_override("font_shadow_color", Color(0.28, 0.14, 0.04, 0.85))
	_title_label.add_theme_constant_override("shadow_offset_x", 0)
	_title_label.add_theme_constant_override("shadow_offset_y", 7)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_stack.add_child(_title_label)

	# 预留剑纹分隔线空间
	var spacer_sword: Control = Control.new()
	spacer_sword.custom_minimum_size = Vector2(0.0, 26.0)
	spacer_sword.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_vbox.add_child(spacer_sword)

	_subtitle_label = Label.new()
	_subtitle_label.text = "V E R T I C A L   C I T Y"
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	_subtitle_label.add_theme_font_size_override("font_size", 24)
	_subtitle_label.add_theme_color_override("font_color", Color(0.88, 0.78, 0.52, 0.94))
	_subtitle_label.add_theme_constant_override("outline_size", 4)
	_subtitle_label.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.92))
	_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_vbox.add_child(_subtitle_label)

	# 4. 左下经典斜切微透明菜单栏
	var menu_margin: MarginContainer = MarginContainer.new()
	menu_margin.name = "MenuMargin"
	menu_margin.anchor_left = 0.0
	menu_margin.anchor_right = 0.42
	menu_margin.anchor_top = 0.42
	menu_margin.anchor_bottom = 1.0
	menu_margin.add_theme_constant_override("margin_left", 96)
	menu_margin.add_theme_constant_override("margin_bottom", 76)
	menu_margin.add_theme_constant_override("margin_top", 20)
	menu_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(menu_margin)

	var menu_vbox: VBoxContainer = VBoxContainer.new()
	menu_vbox.name = "MenuButtons"
	menu_vbox.alignment = BoxContainer.ALIGNMENT_END
	menu_vbox.add_theme_constant_override("separation", 12)
	menu_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_margin.add_child(menu_vbox)

	# 继续游戏（带存档摘要副标）
	_continue_wrap = VBoxContainer.new()
	_continue_wrap.name = "ContinueWrap"
	_continue_wrap.add_theme_constant_override("separation", 3)
	_continue_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_vbox.add_child(_continue_wrap)

	_continue_btn = _create_title_button("继续游戏", true)
	_continue_btn.pressed.connect(func() -> void:
		_emit_sfx("button_click")
		continue_pressed.emit()
	)
	_continue_wrap.add_child(_continue_btn)

	var sub_row: HBoxContainer = HBoxContainer.new()
	sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_row.add_theme_constant_override("separation", 8)
	var sub_pad: Control = Control.new()
	sub_pad.custom_minimum_size = Vector2(28.0, 0.0)
	sub_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_row.add_child(sub_pad)

	_continue_dot = ColorRect.new()
	_continue_dot.custom_minimum_size = Vector2(10.0, 10.0)
	_continue_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_continue_dot.color = ThemeFactory.TEXT_GOLD
	_continue_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_row.add_child(_continue_dot)

	_continue_sub_label = Label.new()
	_continue_sub_label.text = ""
	_continue_sub_label.add_theme_font_override("font", ThemeFactory.get_cn_font(false))
	_continue_sub_label.add_theme_font_size_override("font_size", 16)
	_continue_sub_label.add_theme_color_override("font_color", Color(0.86, 0.82, 0.70, 0.92))
	_continue_sub_label.add_theme_constant_override("outline_size", 2)
	_continue_sub_label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.9))
	_continue_sub_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_row.add_child(_continue_sub_label)
	_continue_wrap.add_child(sub_row)

	var btn_play: Button = _create_title_button("开始游戏", false)
	btn_play.pressed.connect(func() -> void:
		_emit_sfx("button_click")
		play_pressed.emit()
	)
	menu_vbox.add_child(btn_play)

	var btn_compendium: Button = _create_title_button("城塞档案", false)
	btn_compendium.pressed.connect(func() -> void:
		_emit_sfx("button_click")
		compendium_pressed.emit()
	)
	menu_vbox.add_child(btn_compendium)

	var btn_history: Button = _create_title_button("行动记录", false)
	btn_history.pressed.connect(func() -> void:
		_emit_sfx("button_click")
		history_pressed.emit()
	)
	menu_vbox.add_child(btn_history)

	var btn_settings: Button = _create_title_button("游戏设置", false)
	btn_settings.pressed.connect(func() -> void:
		_emit_sfx("button_click")
		settings_pressed.emit()
	)
	menu_vbox.add_child(btn_settings)

	var btn_quit: Button = _create_title_button("退出游戏", false)
	btn_quit.pressed.connect(func() -> void:
		_emit_sfx("button_click")
		quit_pressed.emit()
	)
	menu_vbox.add_child(btn_quit)

	# 5. 右下角版本徽记与简要操作提示
	var footer_box: VBoxContainer = VBoxContainer.new()
	footer_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer_box.anchor_left = 0.65
	footer_box.anchor_right = 1.0
	footer_box.anchor_top = 0.88
	footer_box.anchor_bottom = 1.0
	footer_box.offset_right = -42.0
	footer_box.offset_bottom = -28.0
	footer_box.alignment = BoxContainer.ALIGNMENT_END
	footer_box.add_theme_constant_override("separation", 4)
	add_child(footer_box)

	var ver_lbl: Label = Label.new()
	ver_lbl.text = "白银时代末期 · 最后 24 小时"
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver_lbl.add_theme_font_size_override("font_size", 16)
	ver_lbl.add_theme_color_override("font_color", Color(0.76, 0.72, 0.62, 0.78))
	ver_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer_box.add_child(ver_lbl)

	var engine_lbl: Label = Label.new()
	engine_lbl.text = "F01 → F12　／　自塔底上行"
	engine_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	engine_lbl.add_theme_font_size_override("font_size", 14)
	engine_lbl.add_theme_color_override("font_color", Color(0.58, 0.60, 0.66, 0.68))
	engine_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer_box.add_child(engine_lbl)


func _create_title_button(label_text: String, is_featured: bool) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(360.0, 56.0 if is_featured else 50.0)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn.pivot_offset = Vector2(0.0, 26.0)
	btn.focus_mode = Control.FOCUS_ALL

	var base_bg: Color = Color(0.24, 0.18, 0.08, 0.62) if is_featured else Color(0.06, 0.08, 0.12, 0.44)
	var hover_bg: Color = Color(0.36, 0.25, 0.10, 0.84) if is_featured else Color(0.14, 0.19, 0.27, 0.76)
	var press_bg: Color = Color(0.18, 0.13, 0.06, 0.90) if is_featured else Color(0.08, 0.11, 0.16, 0.88)

	var sb_normal: StyleBoxFlat = _make_slanted_style(
		base_bg,
		ThemeFactory.BORDER_GOLD if is_featured else Color(0.76, 0.61, 0.30, 0.38),
		4 if is_featured else 2
	)
	var sb_hover: StyleBoxFlat = _make_slanted_style(hover_bg, ThemeFactory.BORDER_GOLD_BRIGHT, 6)
	var sb_pressed: StyleBoxFlat = _make_slanted_style(press_bg, ThemeFactory.BORDER_GOLD, 4)

	btn.add_theme_stylebox_override("normal", sb_normal)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("focus", sb_hover)
	btn.add_theme_stylebox_override("pressed", sb_pressed)
	btn.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	btn.add_theme_font_size_override("font_size", 30 if is_featured else 26)
	btn.add_theme_color_override("font_color", ThemeFactory.TEXT_GOLD if is_featured else ThemeFactory.TEXT_CREAM)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.93, 0.62, 1.0))
	btn.add_theme_color_override("font_focus_color", Color(1.0, 0.93, 0.62, 1.0))
	btn.add_theme_color_override("font_pressed_color", ThemeFactory.TEXT_PRIMARY)
	btn.add_theme_constant_override("outline_size", 4)
	btn.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.94))

	btn.mouse_entered.connect(func() -> void:
		_animate_menu_button(btn, true)
		_emit_sfx("card_hover")
	)
	btn.mouse_exited.connect(func() -> void:
		_animate_menu_button(btn, false)
	)
	btn.focus_entered.connect(func() -> void:
		_animate_menu_button(btn, true)
	)
	btn.focus_exited.connect(func() -> void:
		_animate_menu_button(btn, false)
	)
	_menu_buttons.append(btn)
	return btn


func _make_slanted_style(bg: Color, border: Color, left_bar: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = left_bar
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.border_width_right = 0
	sb.corner_radius_top_left = 3
	sb.corner_radius_bottom_left = 3
	sb.corner_radius_top_right = 24
	sb.corner_radius_bottom_right = 4
	sb.skew = Vector2(-0.18, 0.0)
	sb.content_margin_left = 28.0
	sb.content_margin_right = 34.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(2.0, 3.0)
	sb.anti_aliasing = true
	return sb


func _animate_menu_button(btn: Button, hovered: bool) -> void:
	if btn == null or not is_inside_tree():
		return
	var key: int = btn.get_instance_id()
	var old_tw: Variant = _menu_tweens.get(key, null)
	if old_tw is Tween and (old_tw as Tween).is_valid():
		(old_tw as Tween).kill()
	var target_scale: Vector2 = Vector2(1.06, 1.06) if hovered else Vector2.ONE
	var tw: Tween = create_tween()
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(btn, "scale", target_scale, 0.13)
	_menu_tweens[key] = tw


## 刷新“继续游戏”按钮可见性与上次存档摘要（职业、幕数、层数、进阶、生命）。
func refresh() -> void:
	if not _built:
		return
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	var show_continue: bool = false
	var summary_text: String = ""
	var char_col: Color = ThemeFactory.TEXT_GOLD

	if save_mgr != null and save_mgr.has_method("has_save"):
		var has_file: bool = bool(save_mgr.call("has_save"))
		if has_file:
			var preview_var: Variant = save_mgr.call("get_save_preview") if save_mgr.has_method("get_save_preview") else {}
			if preview_var is Dictionary and not (preview_var as Dictionary).is_empty():
				var p: Dictionary = preview_var as Dictionary
				show_continue = true
				var cc: int = int(p.get("character_class", 0))
				var cname: String = STS.get_character_name_cn(cc)
				var act: int = int(p.get("act", 1))
				var location: String = str(p.get("location_name_cn", STS.get_act_name_cn(act)))
				var asc: int = int(p.get("ascension", 0))
				var hp: int = int(p.get("hp", 0))
				var max_hp: int = int(p.get("max_hp", 0))
				char_col = STS.get_character_color(cc).lightened(0.18)
				var asc_str: String = " · 进阶 %d" % asc if asc > 0 else ""
				summary_text = "%s · %s%s · HP %d/%d" % [cname, location, asc_str, hp, max_hp]
			else:
				# 存档文件存在但预览不可读时仍提供兜底入口
				show_continue = true
				summary_text = "恢复上次的城塞行动"

	if _continue_wrap != null:
		_continue_wrap.visible = show_continue
	if _continue_sub_label != null:
		_continue_sub_label.text = summary_text
	if _continue_dot != null:
		_continue_dot.color = char_col


func _on_backdrop_fx_draw() -> void:
	var w: float = _backdrop_fx.size.x
	var h: float = _backdrop_fx.size.y
	if w <= 1.0 or h <= 1.0:
		return

	# 左侧渐隐暗幕，增强菜单按钮对比度
	var steps: int = 16
	var max_x: float = w * 0.48
	for i: int in range(steps):
		var t0: float = float(i) / float(steps)
		var t1: float = float(i + 1) / float(steps)
		var alpha: float = pow(1.0 - t0, 1.75) * 0.66
		var rx: float = max_x * t0
		var rw: float = max_x * (t1 - t0) + 1.0
		_backdrop_fx.draw_rect(Rect2(rx, 0.0, rw, h), Color(0.02, 0.03, 0.05, alpha))

	# 底部轻暗角
	var bot_h: float = h * 0.22
	for j: int in range(8):
		var b0: float = float(j) / 8.0
		var b1: float = float(j + 1) / 8.0
		var a_bot: float = b0 * b0 * 0.48
		_backdrop_fx.draw_rect(
			Rect2(0.0, h - bot_h * (1.0 - b0), w, bot_h * (b1 - b0) + 1.0),
			Color(0.01, 0.02, 0.03, a_bot)
		)

	# 漂浮金色余烬微粒
	for k: int in range(18):
		var seed_f: float = float(k) * 1.7321
		var px: float = fmod(0.08 + float(k) * 0.053 + sin(_time * 0.28 + seed_f) * 0.025, 1.0) * w
		var py: float = fmod(1.15 - fmod(_time * (0.022 + float(k % 4) * 0.006) + seed_f * 0.31, 1.25), 1.0) * h
		var flicker: float = 0.22 + 0.25 * sin(_time * 2.1 + seed_f * 2.3)
		var r: float = 1.4 + float(k % 3) * 0.9
		_backdrop_fx.draw_circle(Vector2(px, py), r * 2.2, Color(0.98, 0.78, 0.32, flicker * 0.22))
		_backdrop_fx.draw_circle(Vector2(px, py), r, Color(1.0, 0.90, 0.56, flicker))


func _on_title_decor_draw() -> void:
	var w: float = _title_decor.size.x
	var h: float = _title_decor.size.y
	if w <= 1.0 or h <= 1.0:
		return

	var cx: float = w * 0.5
	var cy: float = h * 0.44
	var pulse: float = 0.5 + 0.5 * sin(_time * 1.3)

	# 标题后方淡淡的尖塔菱形圣徽与双环
	var ring_col: Color = Color(0.86, 0.68, 0.30, 0.14 + 0.06 * pulse)
	var ring_r: float = minf(h * 0.42, 162.0)
	_title_decor.draw_arc(Vector2(cx, cy), ring_r, 0.0, TAU, 48, ring_col, 2.0, true)
	_title_decor.draw_arc(Vector2(cx, cy), ring_r * 0.84, 0.0, TAU, 40, Color(0.92, 0.78, 0.42, 0.09), 1.2, true)

	# 竖向尖塔徽剑剪影（位于大字后方）
	var spire_col: Color = Color(0.90, 0.74, 0.36, 0.12 + 0.04 * pulse)
	var spire_poly: PackedVector2Array = PackedVector2Array([
		Vector2(cx, cy - ring_r * 1.18),
		Vector2(cx + 16.0, cy - ring_r * 0.22),
		Vector2(cx + 26.0, cy + ring_r * 0.92),
		Vector2(cx, cy + ring_r * 1.06),
		Vector2(cx - 26.0, cy + ring_r * 0.92),
		Vector2(cx - 16.0, cy - ring_r * 0.22),
	])
	_title_decor.draw_colored_polygon(spire_poly, spire_col)

	# 装饰细长横剑分隔线（中英标题之间）
	var line_y: float = h * 0.625
	var half_len: float = minf(w * 0.28, 390.0)
	var gold_bright: Color = Color(0.98, 0.83, 0.42, 0.88)
	var gold_dim: Color = Color(0.76, 0.58, 0.24, 0.25)

	# 左右渐变剑刃
	var left_blade: PackedVector2Array = PackedVector2Array([
		Vector2(cx - half_len, line_y),
		Vector2(cx - 32.0, line_y - 3.2),
		Vector2(cx - 16.0, line_y),
		Vector2(cx - 32.0, line_y + 3.2),
	])
	var right_blade: PackedVector2Array = PackedVector2Array([
		Vector2(cx + half_len, line_y),
		Vector2(cx + 32.0, line_y - 3.2),
		Vector2(cx + 16.0, line_y),
		Vector2(cx + 32.0, line_y + 3.2),
	])
	_title_decor.draw_colored_polygon(left_blade, gold_bright)
	_title_decor.draw_colored_polygon(right_blade, gold_bright)

	# 剑脊细光与外延细线
	_title_decor.draw_line(Vector2(cx - half_len - 54.0, line_y), Vector2(cx - half_len, line_y), gold_dim, 1.5, true)
	_title_decor.draw_line(Vector2(cx + half_len, line_y), Vector2(cx + half_len + 54.0, line_y), gold_dim, 1.5, true)
	_title_decor.draw_line(Vector2(cx - half_len * 0.82, line_y), Vector2(cx - 24.0, line_y), Color(1.0, 0.96, 0.78, 0.72), 1.0, true)
	_title_decor.draw_line(Vector2(cx + 24.0, line_y), Vector2(cx + half_len * 0.82, line_y), Color(1.0, 0.96, 0.78, 0.72), 1.0, true)

	# 中央护手与菱形红/金宝石
	var guard_pts: PackedVector2Array = PackedVector2Array([
		Vector2(cx, line_y - 13.0),
		Vector2(cx + 18.0, line_y),
		Vector2(cx, line_y + 13.0),
		Vector2(cx - 18.0, line_y),
	])
	_title_decor.draw_colored_polygon(guard_pts, Color(0.14, 0.10, 0.06, 0.96))
	_title_decor.draw_polyline(
		PackedVector2Array([guard_pts[0], guard_pts[1], guard_pts[2], guard_pts[3], guard_pts[0]]),
		gold_bright,
		2.0,
		true
	)
	var gem_pts: PackedVector2Array = PackedVector2Array([
		Vector2(cx, line_y - 7.5),
		Vector2(cx + 9.0, line_y),
		Vector2(cx, line_y + 7.5),
		Vector2(cx - 9.0, line_y),
	])
	_title_decor.draw_colored_polygon(gem_pts, Color(0.95, 0.28, 0.24, 0.90 + 0.10 * pulse))
	_title_decor.draw_circle(Vector2(cx - 2.0, line_y - 2.2), 1.9, Color(1.0, 0.92, 0.86, 0.85))

	# 左右小菱形铆钉
	for side: float in [-1.0, 1.0]:
		var rx: float = cx + side * (half_len * 0.52)
		var dot_poly: PackedVector2Array = PackedVector2Array([
			Vector2(rx, line_y - 5.5),
			Vector2(rx + 6.0, line_y),
			Vector2(rx, line_y + 5.5),
			Vector2(rx - 6.0, line_y),
		])
		_title_decor.draw_colored_polygon(dot_poly, gold_bright)


func _emit_sfx(sfx_id: String) -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_signal("sfx_requested"):
		bus.sfx_requested.emit(sfx_id, {})
