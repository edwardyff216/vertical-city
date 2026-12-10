class_name CharSelectScreen
extends Control
## 合成体出发面板。职业枚举沿用战斗引擎的牌池编号。

signal back_pressed
signal embark_pressed(char_class: int, ascension: int, seed_str: String)

const CHAR_ORDER: Array[int] = [
	STS.CharacterClass.IRONCLAD,
	STS.CharacterClass.DEFECT,
	STS.CharacterClass.SILENT,
]
const POSTERS: Dictionary[int, String] = {
	STS.CharacterClass.IRONCLAD: "res://assets/characters/heroes/s_01/poster.png",
	STS.CharacterClass.DEFECT: "res://assets/characters/heroes/m_21/poster.png",
	STS.CharacterClass.SILENT: "res://assets/characters/heroes/s_07/poster.png",
}

const CHASSIS_FINISH: Dictionary = {
	STS.CharacterClass.IRONCLAD: "瓷白合成体",
	STS.CharacterClass.DEFECT: "鎏金合成体",
	STS.CharacterClass.SILENT: "绯红合成体",
}

const CHAR_ROLE_TAGS: Dictionary = {
	STS.CharacterClass.IRONCLAD: "枪械 · 集火与压制",
	STS.CharacterClass.DEFECT: "机械 · 充能模块与激发",
	STS.CharacterClass.SILENT: "冷兵器 · 袖刃与连击",
}

var _selected_class: int = STS.CharacterClass.IRONCLAD
var _ascension_enabled: bool = false
var _ascension_level: int = 1
var _current_tint: Color = Color(0.76, 0.21, 0.17, 1.0)
var _target_tint: Color = Color(0.76, 0.21, 0.17, 1.0)
var _time: float = 0.0
var _built: bool = false
var _syncing_ui: bool = false

var _bg: BgRenderer = null
var _tint_canvas: Control = null
var _poster: TextureRect

var _info_panel: PanelContainer = null
var _name_label: Label = null
var _chassis_label: Label = null
var _record_badge: PanelContainer = null
var _record_label: Label = null
var _role_tag_label: Label = null
var _lore_label: Label = null

var _hp_icon: IconDrawer = null
var _hp_value_label: Label = null
var _hp_note_label: Label = null
var _gold_icon: IconDrawer = null
var _gold_value_label: Label = null
var _orb_pill: PanelContainer = null
var _orb_pill_label: Label = null

var _relic_frame: PanelContainer = null
var _relic_icon: IconDrawer = null
var _relic_name_label: Label = null
var _relic_desc_label: Label = null
var _relic_flavor_label: Label = null

var _deck_count_label: Label = null
var _deck_flow: HFlowContainer = null

var _char_buttons: Dictionary = {} # int -> Button
var _char_tweens: Dictionary = {}

var _asc_check: CheckBox = null
var _asc_prev_btn: Button = null
var _asc_next_btn: Button = null
var _asc_level_label: Label = null
var _asc_desc_label: Label = null

var _seed_toggle_btn: Button = null
var _seed_row: HBoxContainer = null
var _seed_input: LineEdit = null
var _seed_copy_btn: Button = null
var _embark_btn: Button = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	theme = ThemeFactory.get_global_theme()
	_build_ui()
	refresh()


func _process(delta: float) -> void:
	_time += delta
	_current_tint = _current_tint.lerp(_target_tint, clampf(delta * 5.0, 0.0, 1.0))
	if _tint_canvas != null:
		_tint_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			if _seed_input != null and _seed_input.has_focus():
				_seed_input.release_focus()
			else:
				_emit_sfx("button_click")
				back_pressed.emit()


func _build_ui() -> void:
	if _built:
		return
	_built = true

	# 1. 背景层
	_bg = BgRenderer.new()
	_bg.name = "CharSelectBg"
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.set_scene_mode(1, "combat")
	_bg.set_dim(0.32)
	add_child(_bg)

	# 2. 职业主题渐变暗罩层
	_tint_canvas = Control.new()
	_tint_canvas.name = "TintCanvas"
	_tint_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint_canvas.draw.connect(_on_tint_canvas_draw)
	add_child(_tint_canvas)

	# 3. 主垂直布局
	var root_margin: MarginContainer = MarginContainer.new()
	root_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_margin.add_theme_constant_override("margin_left", 52)
	root_margin.add_theme_constant_override("margin_right", 52)
	root_margin.add_theme_constant_override("margin_top", 28)
	root_margin.add_theme_constant_override("margin_bottom", 26)
	add_child(root_margin)

	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 16)
	root_margin.add_child(main_vbox)

	# 顶部小标题条
	var top_header: HBoxContainer = HBoxContainer.new()
	top_header.alignment = BoxContainer.ALIGNMENT_CENTER
	top_header.add_theme_constant_override("separation", 16)
	main_vbox.add_child(top_header)

	var page_title: Label = Label.new()
	page_title.text = "选择出勤机体"
	ThemeFactory.apply_title_label(page_title, 36, ThemeFactory.TEXT_CREAM)
	top_header.add_child(page_title)

	# 中央展示区（左：机体海报 | 右：详细情报面板）
	var center_hbox: HBoxContainer = HBoxContainer.new()
	center_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_hbox.add_theme_constant_override("separation", 32)
	main_vbox.add_child(center_hbox)

	_poster = TextureRect.new()
	_poster.name = "HeroPoster"
	_poster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_poster.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_poster.size_flags_stretch_ratio = 0.92
	_poster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_poster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_poster.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_poster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_hbox.add_child(_poster)

	# 右侧职业详情面板
	_info_panel = PanelContainer.new()
	_info_panel.name = "HeroInfoPanel"
	_info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_info_panel.size_flags_stretch_ratio = 1.15
	_info_panel.custom_minimum_size = Vector2(560.0, 440.0)
	_info_panel.add_theme_stylebox_override(
		"panel",
		ThemeFactory.create_panel_style(Color(0.08, 0.10, 0.14, 0.88), ThemeFactory.BORDER_GOLD, 2, 12, 14, 28, 22)
	)
	center_hbox.add_child(_info_panel)

	var info_vbox: VBoxContainer = VBoxContainer.new()
	info_vbox.add_theme_constant_override("separation", 14)
	_info_panel.add_child(info_vbox)

	# 名称 + 英文副标 + 最高通关徽章
	var name_row: HBoxContainer = HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 14)
	info_vbox.add_child(name_row)

	_name_label = Label.new()
	ThemeFactory.apply_title_label(_name_label, 52, ThemeFactory.TEXT_GOLD)
	name_row.add_child(_name_label)

	var profile_box: VBoxContainer = VBoxContainer.new()
	profile_box.alignment = BoxContainer.ALIGNMENT_END
	profile_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(profile_box)

	_chassis_label = Label.new()
	_chassis_label.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	_chassis_label.add_theme_font_size_override("font_size", 16)
	_chassis_label.add_theme_color_override("font_color", Color(0.76, 0.74, 0.68, 0.75))
	profile_box.add_child(_chassis_label)

	_role_tag_label = Label.new()
	_role_tag_label.add_theme_font_size_override("font_size", 15)
	_role_tag_label.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)
	profile_box.add_child(_role_tag_label)

	_record_badge = PanelContainer.new()
	_record_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_record_badge.add_theme_stylebox_override(
		"panel",
		ThemeFactory.create_badge_style(Color(0.30, 0.22, 0.08, 0.90), 8)
	)
	_record_label = Label.new()
	_record_label.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	_record_label.add_theme_font_size_override("font_size", 14)
	_record_label.add_theme_color_override("font_color", ThemeFactory.TEXT_GOLD)
	_record_badge.add_child(_record_label)
	name_row.add_child(_record_badge)

	_lore_label = Label.new()
	_lore_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lore_label.add_theme_font_size_override("font_size", 20)
	_lore_label.add_theme_color_override("font_color", ThemeFactory.TEXT_CREAM)
	info_vbox.add_child(_lore_label)

	info_vbox.add_child(HSeparator.new())

	# 生命值 / 金币 / 充能球槽位
	var stats_row: HBoxContainer = HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 26)
	info_vbox.add_child(stats_row)

	var hp_group: HBoxContainer = HBoxContainer.new()
	hp_group.add_theme_constant_override("separation", 8)
	stats_row.add_child(hp_group)

	_hp_icon = IconDrawer.new()
	_hp_icon.custom_minimum_size = Vector2(30.0, 30.0)
	_hp_icon.configure("topbar", "heart", Color(0.94, 0.24, 0.28))
	hp_group.add_child(_hp_icon)

	var hp_lbl_title: Label = Label.new()
	hp_lbl_title.text = "生命："
	hp_lbl_title.add_theme_font_size_override("font_size", 20)
	hp_lbl_title.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)
	hp_group.add_child(hp_lbl_title)

	_hp_value_label = Label.new()
	_hp_value_label.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	_hp_value_label.add_theme_font_size_override("font_size", 22)
	_hp_value_label.add_theme_color_override("font_color", Color(0.98, 0.42, 0.42))
	hp_group.add_child(_hp_value_label)

	_hp_note_label = Label.new()
	_hp_note_label.add_theme_font_size_override("font_size", 14)
	_hp_note_label.add_theme_color_override("font_color", ThemeFactory.TEXT_RED)
	hp_group.add_child(_hp_note_label)

	var gold_group: HBoxContainer = HBoxContainer.new()
	gold_group.add_theme_constant_override("separation", 8)
	stats_row.add_child(gold_group)

	_gold_icon = IconDrawer.new()
	_gold_icon.custom_minimum_size = Vector2(30.0, 30.0)
	_gold_icon.configure("topbar", "gold", Color(0.98, 0.82, 0.24))
	gold_group.add_child(_gold_icon)

	var gold_lbl_title: Label = Label.new()
	gold_lbl_title.text = "信用点 CR："
	gold_lbl_title.add_theme_font_size_override("font_size", 20)
	gold_lbl_title.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)
	gold_group.add_child(gold_lbl_title)

	_gold_value_label = Label.new()
	_gold_value_label.text = str(STS.BASE_GOLD)
	_gold_value_label.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	_gold_value_label.add_theme_font_size_override("font_size", 22)
	_gold_value_label.add_theme_color_override("font_color", ThemeFactory.TEXT_GOLD)
	gold_group.add_child(_gold_value_label)

	_orb_pill = PanelContainer.new()
	_orb_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_orb_pill.add_theme_stylebox_override(
		"panel",
		ThemeFactory.create_badge_style(Color(0.12, 0.28, 0.46, 0.90), 8)
	)
	_orb_pill_label = Label.new()
	_orb_pill_label.add_theme_font_size_override("font_size", 15)
	_orb_pill_label.add_theme_color_override("font_color", ThemeFactory.TEXT_BLUE)
	_orb_pill.add_child(_orb_pill_label)
	stats_row.add_child(_orb_pill)

	# 初始遗物展示框
	_relic_frame = PanelContainer.new()
	_relic_frame.add_theme_stylebox_override(
		"panel",
		ThemeFactory.create_panel_style(Color(0.12, 0.14, 0.19, 0.92), Color(0.56, 0.48, 0.30, 0.85), 2, 10, 4, 16, 12)
	)
	info_vbox.add_child(_relic_frame)

	var relic_hbox: HBoxContainer = HBoxContainer.new()
	relic_hbox.add_theme_constant_override("separation", 16)
	_relic_frame.add_child(relic_hbox)

	var relic_icon_bg: PanelContainer = PanelContainer.new()
	relic_icon_bg.custom_minimum_size = Vector2(68.0, 68.0)
	relic_icon_bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	relic_icon_bg.add_theme_stylebox_override(
		"panel",
		ThemeFactory.create_panel_style(Color(0.06, 0.08, 0.11, 0.96), ThemeFactory.BORDER_GOLD, 2, 10, 2, 6, 6)
	)
	relic_hbox.add_child(relic_icon_bg)

	_relic_icon = IconDrawer.new()
	_relic_icon.custom_minimum_size = Vector2(52.0, 52.0)
	_relic_icon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_icon.size_flags_vertical = Control.SIZE_EXPAND_FILL
	relic_icon_bg.add_child(_relic_icon)

	var relic_text_box: VBoxContainer = VBoxContainer.new()
	relic_text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	relic_text_box.add_theme_constant_override("separation", 4)
	relic_hbox.add_child(relic_text_box)

	var relic_title_row: HBoxContainer = HBoxContainer.new()
	relic_title_row.add_theme_constant_override("separation", 10)
	relic_text_box.add_child(relic_title_row)

	_relic_name_label = Label.new()
	_relic_name_label.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	_relic_name_label.add_theme_font_size_override("font_size", 21)
	_relic_name_label.add_theme_color_override("font_color", ThemeFactory.TEXT_GOLD)
	relic_title_row.add_child(_relic_name_label)

	var relic_tier_tag: Label = Label.new()
	relic_tier_tag.text = "初始遗物"
	relic_tier_tag.add_theme_font_size_override("font_size", 14)
	relic_tier_tag.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)
	relic_title_row.add_child(relic_tier_tag)

	_relic_desc_label = Label.new()
	_relic_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_relic_desc_label.add_theme_font_size_override("font_size", 17)
	_relic_desc_label.add_theme_color_override("font_color", ThemeFactory.TEXT_PRIMARY)
	relic_text_box.add_child(_relic_desc_label)

	_relic_flavor_label = Label.new()
	_relic_flavor_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_relic_flavor_label.add_theme_font_size_override("font_size", 14)
	_relic_flavor_label.add_theme_color_override("font_color", Color(0.62, 0.60, 0.56, 0.88))
	relic_text_box.add_child(_relic_flavor_label)

	# 初始卡组简要统计
	var deck_header: HBoxContainer = HBoxContainer.new()
	deck_header.add_theme_constant_override("separation", 10)
	info_vbox.add_child(deck_header)

	var deck_title: Label = Label.new()
	deck_title.text = "初始卡组"
	deck_title.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	deck_title.add_theme_font_size_override("font_size", 18)
	deck_title.add_theme_color_override("font_color", ThemeFactory.TEXT_CREAM)
	deck_header.add_child(deck_title)

	_deck_count_label = Label.new()
	_deck_count_label.add_theme_font_size_override("font_size", 15)
	_deck_count_label.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)
	deck_header.add_child(_deck_count_label)

	_deck_flow = HFlowContainer.new()
	_deck_flow.add_theme_constant_override("h_separation", 8)
	_deck_flow.add_theme_constant_override("v_separation", 8)
	info_vbox.add_child(_deck_flow)

	# 4. 底部 4 大职业徽章选择栏
	var badge_row: HBoxContainer = HBoxContainer.new()
	badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	badge_row.add_theme_constant_override("separation", 22)
	main_vbox.add_child(badge_row)

	for cc: int in CHAR_ORDER:
		var cbtn: Button = _create_char_badge_button(cc)
		_char_buttons[cc] = cbtn
		badge_row.add_child(cbtn)

	# 5. 进阶调节与种子控制条
	var config_panel: PanelContainer = PanelContainer.new()
	config_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	config_panel.custom_minimum_size = Vector2(980.0, 0.0)
	config_panel.add_theme_stylebox_override(
		"panel",
		ThemeFactory.create_panel_style(Color(0.08, 0.10, 0.13, 0.88), Color(0.50, 0.44, 0.28, 0.72), 1, 10, 6, 20, 12)
	)
	main_vbox.add_child(config_panel)

	var cfg_vbox: VBoxContainer = VBoxContainer.new()
	cfg_vbox.add_theme_constant_override("separation", 8)
	config_panel.add_child(cfg_vbox)

	var cfg_top: HBoxContainer = HBoxContainer.new()
	cfg_top.alignment = BoxContainer.ALIGNMENT_CENTER
	cfg_top.add_theme_constant_override("separation", 14)
	cfg_vbox.add_child(cfg_top)

	_asc_check = CheckBox.new()
	_asc_check.text = "进阶模式"
	_asc_check.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	_asc_check.add_theme_font_size_override("font_size", 20)
	_asc_check.toggled.connect(_on_ascension_toggled)
	cfg_top.add_child(_asc_check)

	_asc_prev_btn = Button.new()
	_asc_prev_btn.text = " ◀ "
	_asc_prev_btn.custom_minimum_size = Vector2(46.0, 38.0)
	ThemeFactory.apply_styled_button(_asc_prev_btn, "ghost", 18)
	_asc_prev_btn.pressed.connect(func() -> void:
		_step_ascension(-1)
	)
	cfg_top.add_child(_asc_prev_btn)

	_asc_level_label = Label.new()
	_asc_level_label.custom_minimum_size = Vector2(110.0, 0.0)
	_asc_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_asc_level_label.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	_asc_level_label.add_theme_font_size_override("font_size", 21)
	_asc_level_label.add_theme_color_override("font_color", ThemeFactory.TEXT_GOLD)
	cfg_top.add_child(_asc_level_label)

	_asc_next_btn = Button.new()
	_asc_next_btn.text = " ▶ "
	_asc_next_btn.custom_minimum_size = Vector2(46.0, 38.0)
	ThemeFactory.apply_styled_button(_asc_next_btn, "ghost", 18)
	_asc_next_btn.pressed.connect(func() -> void:
		_step_ascension(1)
	)
	cfg_top.add_child(_asc_next_btn)

	var vsep: VSeparator = VSeparator.new()
	vsep.custom_minimum_size = Vector2(8.0, 30.0)
	cfg_top.add_child(vsep)

	_seed_toggle_btn = Button.new()
	_seed_toggle_btn.text = "设置种子"
	_seed_toggle_btn.custom_minimum_size = Vector2(118.0, 38.0)
	ThemeFactory.apply_styled_button(_seed_toggle_btn, "ghost", 16)
	_seed_toggle_btn.pressed.connect(_on_seed_toggle_pressed)
	cfg_top.add_child(_seed_toggle_btn)

	_seed_row = HBoxContainer.new()
	_seed_row.add_theme_constant_override("separation", 6)
	_seed_row.visible = true
	cfg_top.add_child(_seed_row)

	_seed_input = LineEdit.new()
	_seed_input.placeholder_text = "留空随机种子（如 4A9K2P1M）"
	_seed_input.custom_minimum_size = Vector2(260.0, 38.0)
	_seed_input.max_length = 16
	_seed_input.add_theme_font_size_override("font_size", 16)
	_seed_input.text_changed.connect(_on_seed_text_changed)
	_seed_row.add_child(_seed_input)

	_seed_copy_btn = Button.new()
	_seed_copy_btn.text = "复制"
	_seed_copy_btn.custom_minimum_size = Vector2(64.0, 38.0)
	ThemeFactory.apply_styled_button(_seed_copy_btn, "ghost", 15)
	_seed_copy_btn.pressed.connect(_on_copy_seed_pressed)
	_seed_row.add_child(_seed_copy_btn)

	var seed_clear_btn: Button = Button.new()
	seed_clear_btn.text = "清空"
	seed_clear_btn.custom_minimum_size = Vector2(64.0, 38.0)
	ThemeFactory.apply_styled_button(seed_clear_btn, "ghost", 15)
	seed_clear_btn.pressed.connect(func() -> void:
		_emit_sfx("button_click")
		if _seed_input != null:
			_seed_input.text = ""
	)
	_seed_row.add_child(seed_clear_btn)

	_asc_desc_label = Label.new()
	_asc_desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_asc_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_asc_desc_label.add_theme_font_size_override("font_size", 17)
	_asc_desc_label.add_theme_color_override("font_color", Color(0.95, 0.78, 0.42, 0.96))
	cfg_vbox.add_child(_asc_desc_label)

	# 6. 底部导航栏（左下返回 / 右下出发！）
	var nav_row: HBoxContainer = HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 20)
	main_vbox.add_child(nav_row)

	var back_btn: Button = Button.new()
	back_btn.text = "← 返回"
	back_btn.custom_minimum_size = Vector2(180.0, 56.0)
	ThemeFactory.apply_styled_button(back_btn, "ghost", 22)
	back_btn.pressed.connect(func() -> void:
		_emit_sfx("button_click")
		back_pressed.emit()
	)
	nav_row.add_child(back_btn)

	var nav_spacer: Control = Control.new()
	nav_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav_row.add_child(nav_spacer)

	_embark_btn = Button.new()
	_embark_btn.text = "出 发 ！"
	_embark_btn.custom_minimum_size = Vector2(240.0, 60.0)
	ThemeFactory.apply_styled_button(_embark_btn, "gold", 28)
	_embark_btn.pivot_offset = Vector2(120.0, 30.0)
	_embark_btn.mouse_entered.connect(func() -> void:
		_emit_sfx("card_hover")
		var tw: Tween = create_tween()
		tw.tween_property(_embark_btn, "scale", Vector2(1.05, 1.05), 0.12)
	)
	_embark_btn.mouse_exited.connect(func() -> void:
		var tw: Tween = create_tween()
		tw.tween_property(_embark_btn, "scale", Vector2.ONE, 0.12)
	)
	_embark_btn.pressed.connect(_on_embark_pressed)
	nav_row.add_child(_embark_btn)


func _create_char_badge_button(char_class: int) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(214.0, 92.0)
	btn.pivot_offset = Vector2(107.0, 46.0)
	btn.focus_mode = Control.FOCUS_ALL

	var col: Color = STS.get_character_color(char_class)
	var accent: Color = _get_char_accent(char_class)
	var relic_id: String = STS.get_starting_relic_id(char_class, true)

	var content: HBoxContainer = HBoxContainer.new()
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 14.0
	content.offset_right = -14.0
	content.offset_top = 10.0
	content.offset_bottom = -10.0
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 12)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(content)

	var icon_box: PanelContainer = PanelContainer.new()
	icon_box.custom_minimum_size = Vector2(56.0, 56.0)
	icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_box.add_theme_stylebox_override(
		"panel",
		ThemeFactory.create_panel_style(col.darkened(0.55), accent, 2, 28, 2, 6, 6)
	)
	content.add_child(icon_box)

	var icon: IconDrawer = IconDrawer.new()
	icon.custom_minimum_size = Vector2(40.0, 40.0)
	icon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	icon.size_flags_vertical = Control.SIZE_EXPAND_FILL
	icon.configure("relic", relic_id, accent)
	icon_box.add_child(icon)

	var txt_box: VBoxContainer = VBoxContainer.new()
	txt_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt_box.alignment = BoxContainer.ALIGNMENT_CENTER
	txt_box.add_theme_constant_override("separation", 2)
	txt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(txt_box)

	var name_lbl: Label = Label.new()
	name_lbl.text = STS.get_character_name_cn(char_class)
	name_lbl.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	name_lbl.add_theme_font_size_override("font_size", 20)
	name_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_CREAM)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt_box.add_child(name_lbl)

	var hp_lbl: Label = Label.new()
	hp_lbl.text = "HP %d" % int(STS.CHARACTER_BASE_HP.get(char_class, 80))
	hp_lbl.add_theme_font_size_override("font_size", 14)
	hp_lbl.add_theme_color_override("font_color", accent.lightened(0.18))
	hp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt_box.add_child(hp_lbl)

	btn.pressed.connect(func() -> void:
		select_character(char_class, true)
	)
	btn.mouse_entered.connect(func() -> void:
		if char_class != _selected_class:
			_emit_sfx("card_hover")
			_tween_char_badge(btn, Vector2(1.03, 1.03))
	)
	btn.mouse_exited.connect(func() -> void:
		var target_sc: Vector2 = Vector2(1.08, 1.08) if char_class == _selected_class else Vector2.ONE
		_tween_char_badge(btn, target_sc)
	)
	return btn


func refresh() -> void:
	if not _built:
		return
	var settings: Node = get_node_or_null("/root/GameSettings")
	var init_cc: int = STS.CharacterClass.IRONCLAD
	if settings != null:
		init_cc = int(settings.get("last_selected_character"))
	select_character(init_cc, false)


func select_character(char_class: int, play_sfx: bool = true) -> void:
	_selected_class = char_class if CHAR_ORDER.has(char_class) else STS.CharacterClass.IRONCLAD
	if play_sfx:
		_emit_sfx("button_click")

	# 从 GameSettings 恢复该角色上次使用的进阶等级
	var settings: Node = get_node_or_null("/root/GameSettings")
	var saved_asc: int = 0
	if settings != null and settings.has_method("get_last_ascension"):
		saved_asc = int(settings.call("get_last_ascension", _selected_class))
	_syncing_ui = true
	if saved_asc > 0:
		_ascension_enabled = true
		_ascension_level = clampi(saved_asc, 1, _get_unlocked_ascension(_selected_class))
	else:
		_ascension_enabled = false
		_ascension_level = clampi(maxi(1, _ascension_level), 1, maxi(1, _get_unlocked_ascension(_selected_class)))
	if _asc_check != null:
		_asc_check.button_pressed = _ascension_enabled
	_syncing_ui = false

	_target_tint = STS.get_character_color(_selected_class)
	_update_background_mode()
	var code: String = STS.get_character_name_cn(_selected_class)
	_poster.texture = CardArtDrawer.load_print(POSTERS[_selected_class])
	_poster.accessibility_name = code + " 出勤海报"
	_update_char_badge_styles()
	_update_info_panel()
	_update_ascension_ui()


func set_ascension(level: int) -> void:
	var max_asc: int = _get_unlocked_ascension(_selected_class)
	var clamped: int = clampi(level, 0, max_asc)
	_syncing_ui = true
	_ascension_enabled = clamped > 0
	if clamped > 0:
		_ascension_level = clamped
	if _asc_check != null:
		_asc_check.button_pressed = _ascension_enabled
	_syncing_ui = false
	_update_ascension_ui()
	_update_info_panel()


func get_selected_character() -> int:
	return _selected_class


func get_effective_ascension() -> int:
	if not _ascension_enabled:
		return 0
	return clampi(_ascension_level, 0, _get_unlocked_ascension(_selected_class))


func get_seed_text() -> String:
	if _seed_input == null:
		return ""
	return _seed_input.text.strip_edges().to_upper()


func _get_unlocked_ascension(char_class: int) -> int:
	var settings: Node = get_node_or_null("/root/GameSettings")
	if settings != null and settings.has_method("get_unlocked_ascension"):
		return clampi(int(settings.call("get_unlocked_ascension", char_class)), 0, STS.MAX_ASCENSION)
	return STS.MAX_ASCENSION


func _get_char_accent(char_class: int) -> Color:
	var raw: Variant = STS.CHARACTER_ACCENT_COLORS.get(char_class, ThemeFactory.TEXT_GOLD)
	return raw as Color if raw is Color else ThemeFactory.TEXT_GOLD


func _update_background_mode() -> void:
	if _bg == null:
		return
	match _selected_class:
		STS.CharacterClass.IRONCLAD:
			_bg.set_scene_mode(1, "combat")
		STS.CharacterClass.SILENT:
			_bg.set_scene_mode(1, "event")
		STS.CharacterClass.DEFECT:
			_bg.set_scene_mode(2, "combat")
		STS.CharacterClass.WATCHER:
			_bg.set_scene_mode(3, "event")


func _update_char_badge_styles() -> void:
	for cc: int in CHAR_ORDER:
		var btn_var: Variant = _char_buttons.get(cc, null)
		if not (btn_var is Button):
			continue
		var btn: Button = btn_var as Button
		var selected: bool = (cc == _selected_class)
		var col: Color = STS.get_character_color(cc)
		var accent: Color = _get_char_accent(cc)
		var bg_norm: Color = col.darkened(0.28) if selected else Color(0.10, 0.12, 0.16, 0.84)
		var bg_hov: Color = col.darkened(0.14) if selected else col.darkened(0.50)
		var border_col: Color = ThemeFactory.BORDER_GOLD_BRIGHT if selected else Color(col.r, col.g, col.b, 0.55)
		var bw: int = 4 if selected else 2
		var sb_n: StyleBoxFlat = ThemeFactory.create_panel_style(bg_norm, border_col, bw, 12, 14 if selected else 4, 8, 8)
		if selected:
			sb_n.shadow_color = Color(accent.r, accent.g, accent.b, 0.52)
			sb_n.shadow_offset = Vector2.ZERO
		var sb_h: StyleBoxFlat = ThemeFactory.create_panel_style(bg_hov, ThemeFactory.BORDER_GOLD_BRIGHT, 3 if not selected else 4, 12, 12, 8, 8)
		btn.add_theme_stylebox_override("normal", sb_n)
		btn.add_theme_stylebox_override("hover", sb_h)
		btn.add_theme_stylebox_override("focus", sb_h)
		btn.add_theme_stylebox_override("pressed", sb_n)
		_tween_char_badge(btn, Vector2(1.08, 1.08) if selected else Vector2.ONE)


func _tween_char_badge(btn: Button, target_sc: Vector2) -> void:
	if btn == null or not is_inside_tree():
		return
	var key: int = btn.get_instance_id()
	var old_tw: Variant = _char_tweens.get(key, null)
	if old_tw is Tween and (old_tw as Tween).is_valid():
		(old_tw as Tween).kill()
	var tw: Tween = create_tween()
	tw.set_trans(Tween.TRANS_BACK)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(btn, "scale", target_sc, 0.18)
	_char_tweens[key] = tw


func _update_info_panel() -> void:
	var accent: Color = _get_char_accent(_selected_class)
	var col: Color = STS.get_character_color(_selected_class)
	var eff_asc: int = get_effective_ascension()

	if _info_panel != null:
		_info_panel.add_theme_stylebox_override(
			"panel",
			ThemeFactory.create_panel_style(Color(0.07, 0.09, 0.13, 0.88), col.lightened(0.22), 2, 14, 16, 28, 22)
		)

	_name_label.text = STS.get_character_name_cn(_selected_class)
	_name_label.add_theme_color_override("font_color", accent.lightened(0.10))
	_chassis_label.text = str(CHASSIS_FINISH.get(_selected_class, ""))
	_role_tag_label.text = str(CHAR_ROLE_TAGS.get(_selected_class, ""))
	_lore_label.text = str(STS.CHARACTER_TITLES_CN.get(_selected_class, ""))

	# 最高通关记录徽章
	var cid: String = STS.get_character_id(_selected_class)
	var settings: Node = get_node_or_null("/root/GameSettings")
	var best_asc: int = -1
	var heart_cnt: int = 0
	if settings != null:
		var best_map: Variant = settings.get("highest_victory_ascension")
		if best_map is Dictionary:
			best_asc = int((best_map as Dictionary).get(cid, -1))
		var hk_map: Variant = settings.get("heart_kills")
		if hk_map is Dictionary:
			heart_cnt = int((hk_map as Dictionary).get(cid, 0))
	if best_asc >= 0 or heart_cnt > 0:
		var parts: PackedStringArray = PackedStringArray()
		if best_asc >= 0:
			parts.append("最高通关: 进阶 %d" % best_asc if best_asc > 0 else "已通关标准难度")
		if heart_cnt > 0:
			parts.append("撤销终产权 ×%d" % heart_cnt)
		_record_label.text = " · ".join(parts)
		_record_badge.visible = true
	else:
		_record_badge.visible = false

	# 生命与进阶修正
	var cur_hp: int = STS.get_starting_hp(_selected_class, eff_asc)
	var max_hp: int = STS.get_starting_max_hp(_selected_class, eff_asc)
	var base_hp: int = int(STS.CHARACTER_BASE_HP.get(_selected_class, 80))
	_hp_value_label.text = "%d / %d" % [cur_hp, max_hp]
	var notes: PackedStringArray = PackedStringArray()
	if max_hp < base_hp:
		notes.append("A14 最大-%d" % (base_hp - max_hp))
	if cur_hp < max_hp:
		notes.append("A6 开局-%d" % (max_hp - cur_hp))
	_hp_note_label.text = ("(%s)" % "，".join(notes)) if not notes.is_empty() else ""
	_hp_note_label.visible = not notes.is_empty()

	_gold_value_label.text = "%d" % STS.BASE_GOLD

	# 充能球槽位（故障机器人）
	var orb_slots: int = STS.get_starting_orb_slots(_selected_class)
	_orb_pill.visible = orb_slots > 0
	if orb_slots > 0:
		_orb_pill_label.text = "初始充能模块槽位：%d" % orb_slots

	# 初始遗物
	var relic_id: String = STS.get_starting_relic_id(_selected_class, true)
	var r_name: String = "初始遗物"
	var r_desc: String = ""
	var r_flavor: String = ""
	var r_icon_id: String = relic_id
	var reg: Node = get_node_or_null("/root/DataRegistry")
	if reg != null and reg.has_method("get_relic"):
		var rdef_var: Variant = reg.call("get_relic", relic_id)
		if rdef_var is RelicDef:
			var rdef: RelicDef = rdef_var as RelicDef
			r_name = rdef.name_cn
			r_desc = rdef.description_cn
			r_flavor = rdef.flavor_cn
			if not rdef.icon_id.is_empty():
				r_icon_id = rdef.icon_id

	_relic_icon.configure("relic", r_icon_id, accent)
	_relic_name_label.text = r_name
	_relic_desc_label.text = r_desc
	_relic_flavor_label.text = "“%s”" % r_flavor if not r_flavor.is_empty() else ""
	_relic_flavor_label.visible = not r_flavor.is_empty()

	# 初始卡组汇总
	for child: Node in _deck_flow.get_children():
		child.queue_free()

	var deck_ids: Array[String] = STS.get_runner_starting_deck_ids(_selected_class, eff_asc)
	_deck_count_label.text = "（共 %d 张）" % deck_ids.size()

	var counts: Dictionary = {}
	var order: Array[String] = []
	for did: String in deck_ids:
		if not counts.has(did):
			order.append(did)
			counts[did] = 0
		counts[did] = int(counts[did]) + 1

	for did: String in order:
		var cnt: int = int(counts[did])
		var cname: String = "未登记卡牌"
		var detail := ""
		var is_curse: bool = (did == "ascenders_bane")
		var ctype: int = STS.CardType.CURSE if is_curse else STS.CardType.SKILL
		if did.begins_with("strike") or did == "bash" or did == "neutralize" or did == "eruption":
			ctype = STS.CardType.ATTACK
		if reg != null and reg.has_method("get_card"):
			var cdef_var: Variant = reg.call("get_card", did)
			if cdef_var is CardDef:
				var cdef: CardDef = cdef_var as CardDef
				cname = cdef.name_cn
				detail = UIHelpers.item_detail(UIHelpers.strip_bbcode(cdef.format_description()), cdef.flavor_cn)
				ctype = cdef.type
				is_curse = (cdef.type == STS.CardType.CURSE)

		var pill_col: Color = Color(0.28, 0.16, 0.34, 0.90) if is_curse else (
			Color(0.28, 0.14, 0.14, 0.88) if ctype == STS.CardType.ATTACK else Color(0.14, 0.22, 0.28, 0.88)
		)
		var pill: PanelContainer = PanelContainer.new()
		pill.tooltip_text = detail
		pill.add_theme_stylebox_override("panel", ThemeFactory.create_badge_style(pill_col, 7))
		var plbl: Label = Label.new()
		plbl.text = "%s ×%d" % [cname, cnt] if cnt > 1 else cname
		plbl.add_theme_font_size_override("font_size", 15)
		plbl.add_theme_color_override("font_color", ThemeFactory.TEXT_PURPLE if is_curse else ThemeFactory.TEXT_CREAM)
		pill.add_child(plbl)
		_deck_flow.add_child(pill)


func _update_ascension_ui() -> void:
	var max_asc: int = _get_unlocked_ascension(_selected_class)
	var eff: int = get_effective_ascension()
	_asc_check.disabled = (max_asc <= 0)
	_asc_prev_btn.disabled = (not _ascension_enabled) or (_ascension_level <= 1)
	_asc_next_btn.disabled = (not _ascension_enabled) or (_ascension_level >= max_asc)

	if _ascension_enabled and eff > 0:
		_asc_level_label.text = "进阶 %d" % eff
		_asc_level_label.add_theme_color_override("font_color", ThemeFactory.TEXT_GOLD)
		var desc: String = STS.get_ascension_description_cn(eff)
		if eff > 1:
			_asc_desc_label.text = "当前规则：%s（同时生效进阶 1–%d 全部惩罚）" % [desc, eff - 1]
		else:
			_asc_desc_label.text = "当前规则：%s" % desc
		_asc_desc_label.add_theme_color_override("font_color", Color(0.98, 0.80, 0.40, 0.98))
	else:
		_asc_level_label.text = "标准 (0)"
		_asc_level_label.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)
		_asc_desc_label.text = "标准难度 · 勾选“进阶模式”可挑战 1–%d 级进阶规则" % max_asc
		_asc_desc_label.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)


func _on_ascension_toggled(pressed: bool) -> void:
	if _syncing_ui:
		return
	_emit_sfx("button_click")
	_ascension_enabled = pressed
	if _ascension_enabled and _ascension_level <= 0:
		_ascension_level = 1
	_update_ascension_ui()
	_update_info_panel()


func _step_ascension(delta: int) -> void:
	var max_asc: int = _get_unlocked_ascension(_selected_class)
	if max_asc <= 0:
		return
	_emit_sfx("button_click")
	if not _ascension_enabled:
		_syncing_ui = true
		_ascension_enabled = true
		_asc_check.button_pressed = true
		_syncing_ui = false
	_ascension_level = clampi(_ascension_level + delta, 1, max_asc)
	_update_ascension_ui()
	_update_info_panel()


func _on_seed_toggle_pressed() -> void:
	_emit_sfx("button_click")
	if _seed_row != null:
		_seed_row.visible = not _seed_row.visible
		if _seed_row.visible and _seed_input != null:
			_seed_input.grab_focus()


func _on_seed_text_changed(new_text: String) -> void:
	if _seed_input == null:
		return
	var upper: String = new_text.to_upper()
	var filtered: String = ""
	for i: int in range(upper.length()):
		var ch: String = upper.substr(i, 1)
		var code: int = ch.unicode_at(0)
		var is_digit: bool = code >= 48 and code <= 57
		var is_letter: bool = code >= 65 and code <= 90
		if is_digit or is_letter:
			filtered += ch
	if filtered != new_text:
		var caret: int = _seed_input.caret_column
		_seed_input.text = filtered
		_seed_input.caret_column = mini(caret, filtered.length())


func _on_copy_seed_pressed() -> void:
	_emit_sfx("button_click")
	var txt: String = get_seed_text()
	if txt.is_empty():
		return
	if DisplayServer.get_name() != "headless":
		DisplayServer.clipboard_set(txt)
	if _seed_copy_btn != null:
		_seed_copy_btn.text = "已复制"
		var tw: Tween = create_tween()
		tw.tween_interval(1.2)
		tw.tween_callback(func() -> void:
			if _seed_copy_btn != null:
				_seed_copy_btn.text = "复制"
		)
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_signal("toast_requested"):
		bus.toast_requested.emit("已复制种子：%s" % txt, ThemeFactory.TEXT_GOLD)


func _on_embark_pressed() -> void:
	_emit_sfx("button_click")
	var eff_asc: int = get_effective_ascension()
	var seed_str: String = get_seed_text()
	var settings: Node = get_node_or_null("/root/GameSettings")
	if settings != null and settings.has_method("set_last_selection"):
		settings.call("set_last_selection", _selected_class, eff_asc)
	embark_pressed.emit(_selected_class, eff_asc, seed_str)


func _on_tint_canvas_draw() -> void:
	var w: float = _tint_canvas.size.x
	var h: float = _tint_canvas.size.y
	if w <= 1.0 or h <= 1.0:
		return
	# 柔和全屏职业氛围色罩
	_tint_canvas.draw_rect(
		Rect2(0.0, 0.0, w, h),
		Color(_current_tint.r * 0.24, _current_tint.g * 0.24, _current_tint.b * 0.24, 0.34)
	)
	# 左侧舞台光柱
	var spot_center: Vector2 = Vector2(w * 0.27, h * 0.46)
	var max_r: float = minf(w, h) * 0.46
	for i: int in range(6):
		var frac: float = 1.0 - float(i) / 6.0
		var r: float = max_r * frac
		var a: float = (0.045 + 0.012 * sin(_time * 1.6)) * (1.0 - frac * 0.4)
		_tint_canvas.draw_circle(spot_center, r, Color(_current_tint.r, _current_tint.g, _current_tint.b, a))


func _emit_sfx(sfx_id: String) -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_signal("sfx_requested"):
		bus.sfx_requested.emit(sfx_id, {})
