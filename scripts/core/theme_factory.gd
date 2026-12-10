class_name ThemeFactory
extends RefCounted
## 全局深色奇幻尖塔 UI 主题与跨平台中文字体工厂（macOS / Linux / Windows 零方块）。

const CN_FONT_NAMES: PackedStringArray = [
	"Hiragino Sans GB",
	"PingFang SC",
	"Heiti SC",
	"STHeiti",
	"Noto Sans CJK SC",
	"Microsoft YaHei",
	"Arial Unicode MS",
]

# ==============================================================================
# 尖塔深色奇幻色板
# ==============================================================================
const BG_DEEP: Color = Color(0.06, 0.07, 0.09, 1.0)
const BG_PANEL: Color = Color(0.11, 0.13, 0.16, 0.96)
const BG_PANEL_ALT: Color = Color(0.15, 0.17, 0.21, 0.96)
const BG_TOP_BAR: Color = Color(0.08, 0.10, 0.13, 0.95)
const BG_OVERLAY: Color = Color(0.02, 0.03, 0.05, 0.78)
const BG_TOOLTIP: Color = Color(0.08, 0.09, 0.12, 0.98)

const BORDER_GOLD: Color = Color(0.76, 0.61, 0.30, 1.0)
const BORDER_GOLD_BRIGHT: Color = Color(0.98, 0.84, 0.44, 1.0)
const BORDER_IRON: Color = Color(0.34, 0.38, 0.44, 1.0)
const BORDER_DARK: Color = Color(0.04, 0.05, 0.07, 1.0)

const TEXT_PRIMARY: Color = Color(0.95, 0.93, 0.87, 1.0)
const TEXT_CREAM: Color = Color(0.98, 0.94, 0.82, 1.0)
const TEXT_MUTED: Color = Color(0.65, 0.67, 0.72, 1.0)
const TEXT_GOLD: Color = Color(0.98, 0.82, 0.36, 1.0)
const TEXT_GREEN: Color = Color(0.45, 0.90, 0.50, 1.0)
const TEXT_RED: Color = Color(0.95, 0.38, 0.36, 1.0)
const TEXT_BLUE: Color = Color(0.45, 0.82, 0.98, 1.0)
const TEXT_PURPLE: Color = Color(0.82, 0.54, 0.96, 1.0)

const HP_RED: Color = Color(0.78, 0.19, 0.19, 1.0)
const HP_BG: Color = Color(0.18, 0.08, 0.09, 0.95)
const BLOCK_BLUE: Color = Color(0.24, 0.64, 0.90, 1.0)
const ENERGY_GOLD: Color = Color(0.96, 0.76, 0.24, 1.0)

const BTN_PRIMARY: Color = Color(0.18, 0.23, 0.30, 1.0)
const BTN_GOLD: Color = Color(0.45, 0.32, 0.12, 1.0)
const BTN_DANGER: Color = Color(0.48, 0.14, 0.14, 1.0)
const BTN_SUCCESS: Color = Color(0.14, 0.38, 0.22, 1.0)
const BTN_END_TURN: Color = Color(0.16, 0.34, 0.44, 1.0)

static var _font_regular: SystemFont = null
static var _font_bold: SystemFont = null
static var _cached_theme: Theme = null


static func get_cn_font(bold: bool = false) -> SystemFont:
	if bold:
		if _font_bold == null:
			_font_bold = _create_system_font(700)
		return _font_bold
	if _font_regular == null:
		_font_regular = _create_system_font(400)
	return _font_regular


static func _create_system_font(weight: int) -> SystemFont:
	var font: SystemFont = SystemFont.new()
	font.font_names = CN_FONT_NAMES
	font.font_weight = weight
	font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	font.multichannel_signed_distance_field = false
	return font


static func get_global_theme() -> Theme:
	if _cached_theme == null:
		_cached_theme = build_global_theme()
	return _cached_theme


static func build_global_theme() -> Theme:
	var theme: Theme = Theme.new()
	var regular_font: SystemFont = get_cn_font(false)
	var bold_font: SystemFont = get_cn_font(true)

	theme.default_font = regular_font
	theme.default_font_size = 20

	# Panel / PanelContainer
	var panel_sb: StyleBoxFlat = create_panel_style(BG_PANEL, BORDER_GOLD, 2, 8, 8, 14, 12)
	theme.set_stylebox("panel", "Panel", panel_sb)
	theme.set_stylebox("panel", "PanelContainer", panel_sb)

	# PopupPanel
	var popup_sb: StyleBoxFlat = create_panel_style(BG_TOOLTIP, BORDER_GOLD_BRIGHT, 2, 10, 12, 16, 14)
	theme.set_stylebox("panel", "PopupPanel", popup_sb)

	# Button
	var btn_normal: StyleBoxFlat = create_button_style(BTN_PRIMARY, BORDER_GOLD, 7, 2, 18, 10)
	var btn_hover: StyleBoxFlat = create_button_style(BTN_PRIMARY.lightened(0.14), BORDER_GOLD_BRIGHT, 7, 2, 18, 10)
	var btn_pressed: StyleBoxFlat = create_button_style(BTN_PRIMARY.darkened(0.18), BORDER_GOLD, 7, 2, 18, 10)
	var btn_disabled: StyleBoxFlat = create_button_style(Color(0.13, 0.14, 0.16, 0.72), BORDER_IRON.darkened(0.25), 7, 1, 18, 10)
	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("disabled", "Button", btn_disabled)
	theme.set_stylebox("focus", "Button", btn_hover)
	theme.set_font("font", "Button", bold_font)
	theme.set_font_size("font_size", "Button", 20)
	theme.set_color("font_color", "Button", TEXT_CREAM)
	theme.set_color("font_hover_color", "Button", TEXT_GOLD)
	theme.set_color("font_pressed_color", "Button", TEXT_PRIMARY)
	theme.set_color("font_disabled_color", "Button", TEXT_MUTED)
	theme.set_constant("outline_size", "Button", 2)
	theme.set_color("font_outline_color", "Button", Color(0.0, 0.0, 0.0, 0.85))

	# Label
	theme.set_font("font", "Label", regular_font)
	theme.set_font_size("font_size", "Label", 20)
	theme.set_color("font_color", "Label", TEXT_PRIMARY)
	theme.set_color("font_shadow_color", "Label", Color(0.0, 0.0, 0.0, 0.65))
	theme.set_constant("shadow_offset_x", "Label", 1)
	theme.set_constant("shadow_offset_y", "Label", 2)

	# RichTextLabel
	theme.set_font("normal_font", "RichTextLabel", regular_font)
	theme.set_font("bold_font", "RichTextLabel", bold_font)
	theme.set_font_size("normal_font_size", "RichTextLabel", 19)
	theme.set_font_size("bold_font_size", "RichTextLabel", 19)
	theme.set_color("default_color", "RichTextLabel", TEXT_PRIMARY)
	theme.set_color("font_shadow_color", "RichTextLabel", Color(0.0, 0.0, 0.0, 0.55))

	# Tooltip
	theme.set_stylebox("panel", "TooltipPanel", create_tooltip_style(BORDER_GOLD))
	theme.set_font("font", "TooltipLabel", regular_font)
	theme.set_font_size("font_size", "TooltipLabel", 16)
	theme.set_color("font_color", "TooltipLabel", TEXT_PRIMARY)

	# ProgressBar
	var hp_styles: Dictionary = create_hp_bar_styles(HP_RED)
	theme.set_stylebox("background", "ProgressBar", hp_styles["bg"] as StyleBoxFlat)
	theme.set_stylebox("fill", "ProgressBar", hp_styles["fill"] as StyleBoxFlat)
	theme.set_font("font", "ProgressBar", bold_font)
	theme.set_font_size("font_size", "ProgressBar", 15)
	theme.set_color("font_color", "ProgressBar", Color.WHITE)

	# LineEdit
	var le_bg: StyleBoxFlat = create_panel_style(Color(0.07, 0.09, 0.12, 0.96), BORDER_IRON, 2, 6, 0, 12, 8)
	var le_focus: StyleBoxFlat = create_panel_style(Color(0.09, 0.11, 0.15, 0.98), BORDER_GOLD_BRIGHT, 2, 6, 0, 12, 8)
	theme.set_stylebox("normal", "LineEdit", le_bg)
	theme.set_stylebox("focus", "LineEdit", le_focus)
	theme.set_font("font", "LineEdit", regular_font)
	theme.set_font_size("font_size", "LineEdit", 20)
	theme.set_color("font_color", "LineEdit", TEXT_CREAM)
	theme.set_color("font_placeholder_color", "LineEdit", TEXT_MUTED)

	# HSlider
	var slider_bg: StyleBoxFlat = create_panel_style(Color(0.08, 0.10, 0.14, 1.0), BORDER_IRON, 1, 4, 0, 0, 4)
	var slider_fill: StyleBoxFlat = create_panel_style(BORDER_GOLD, BORDER_GOLD_BRIGHT, 1, 4, 0, 0, 4)
	theme.set_stylebox("slider", "HSlider", slider_bg)
	theme.set_stylebox("grabber_area", "HSlider", slider_fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", slider_fill)

	# CheckBox / CheckButton
	theme.set_font("font", "CheckBox", regular_font)
	theme.set_font_size("font_size", "CheckBox", 19)
	theme.set_color("font_color", "CheckBox", TEXT_PRIMARY)
	theme.set_color("font_hover_color", "CheckBox", TEXT_GOLD)
	theme.set_font("font", "CheckButton", regular_font)
	theme.set_font_size("font_size", "CheckButton", 19)
	theme.set_color("font_color", "CheckButton", TEXT_PRIMARY)

	# Separators
	var hsep: StyleBoxLine = StyleBoxLine.new()
	hsep.color = Color(BORDER_GOLD.r, BORDER_GOLD.g, BORDER_GOLD.b, 0.45)
	hsep.thickness = 2
	theme.set_stylebox("separator", "HSeparator", hsep)

	var vsep: StyleBoxLine = StyleBoxLine.new()
	vsep.color = Color(BORDER_GOLD.r, BORDER_GOLD.g, BORDER_GOLD.b, 0.45)
	vsep.thickness = 2
	vsep.vertical = true
	theme.set_stylebox("separator", "VSeparator", vsep)

	return theme


static func create_panel_style(
	bg_color: Color = BG_PANEL,
	border_color: Color = BORDER_GOLD,
	border_width: int = 2,
	corner_radius: int = 8,
	shadow_size: int = 6,
	pad_h: int = 12,
	pad_v: int = 10
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(corner_radius)
	sb.content_margin_left = float(pad_h)
	sb.content_margin_right = float(pad_h)
	sb.content_margin_top = float(pad_v)
	sb.content_margin_bottom = float(pad_v)
	if shadow_size > 0:
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0.0, 3.0)
	sb.anti_aliasing = true
	return sb


static func create_button_style(
	base_color: Color = BTN_PRIMARY,
	border_color: Color = BORDER_GOLD,
	corner_radius: int = 7,
	border_width: int = 2,
	pad_h: int = 18,
	pad_v: int = 10
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = create_panel_style(
		base_color,
		border_color,
		border_width,
		corner_radius,
		4,
		pad_h,
		pad_v
	)
	sb.border_blend = true
	return sb


static func apply_styled_button(btn: Button, variant: String = "primary", font_size: int = 20) -> void:
	var bg: Color = BTN_PRIMARY
	var border: Color = BORDER_GOLD
	match variant:
		"gold":
			bg = BTN_GOLD
			border = BORDER_GOLD_BRIGHT
		"danger":
			bg = BTN_DANGER
			border = Color(0.92, 0.42, 0.38, 1.0)
		"success":
			bg = BTN_SUCCESS
			border = Color(0.45, 0.88, 0.52, 1.0)
		"end_turn":
			bg = BTN_END_TURN
			border = BORDER_GOLD_BRIGHT
		"ghost":
			bg = Color(0.12, 0.14, 0.18, 0.55)
			border = BORDER_IRON
	btn.add_theme_stylebox_override("normal", create_button_style(bg, border))
	btn.add_theme_stylebox_override("hover", create_button_style(bg.lightened(0.16), border.lightened(0.15)))
	btn.add_theme_stylebox_override("pressed", create_button_style(bg.darkened(0.18), border))
	btn.add_theme_stylebox_override(
		"disabled",
		create_button_style(Color(0.14, 0.15, 0.18, 0.65), BORDER_IRON.darkened(0.3), 7, 1)
	)
	btn.add_theme_font_override("font", get_cn_font(true))
	btn.add_theme_font_size_override("font_size", font_size)


static func create_card_style(
	card_color: int,
	rarity: int,
	is_hovered: bool = false,
	is_selected: bool = false
) -> StyleBoxFlat:
	var bg: Color = STS.get_card_color_bg(card_color).darkened(0.22)
	var border: Color = STS.get_card_rarity_color(rarity)
	var border_w: int = 3
	var shadow: int = 8
	if is_hovered:
		bg = bg.lightened(0.08)
		border = BORDER_GOLD_BRIGHT
		border_w = 4
		shadow = 14
	if is_selected:
		border = Color(0.42, 0.96, 0.62, 1.0)
		border_w = 4
		shadow = 16
	return create_panel_style(bg, border, border_w, 12, shadow, 8, 8)


static func create_tooltip_style(accent_color: Color = BORDER_GOLD) -> StyleBoxFlat:
	return create_panel_style(BG_TOOLTIP, accent_color, 2, 8, 10, 14, 10)


static func create_tooltip_panel(
	title: String,
	body: String,
	accent_color: Color = BORDER_GOLD,
	max_width: float = 340.0
) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", create_tooltip_style(accent_color))
	panel.custom_minimum_size = Vector2(minf(max_width, 220.0), 0.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vbox)

	if not title.is_empty():
		var title_lbl: Label = Label.new()
		title_lbl.text = title
		title_lbl.add_theme_font_override("font", get_cn_font(true))
		title_lbl.add_theme_font_size_override("font_size", 18)
		title_lbl.add_theme_color_override("font_color", accent_color)
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(title_lbl)

	var body_lbl: RichTextLabel = RichTextLabel.new()
	body_lbl.bbcode_enabled = true
	body_lbl.fit_content = true
	body_lbl.scroll_active = false
	body_lbl.custom_minimum_size = Vector2(max_width - 28.0, 0.0)
	body_lbl.text = body
	body_lbl.add_theme_font_override("normal_font", get_cn_font(false))
	body_lbl.add_theme_font_override("bold_font", get_cn_font(true))
	body_lbl.add_theme_font_size_override("normal_font_size", 15)
	body_lbl.add_theme_color_override("default_color", TEXT_PRIMARY)
	body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(body_lbl)

	return panel


static func create_hp_bar_styles(fill_color: Color = HP_RED) -> Dictionary:
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = HP_BG
	bg.border_color = Color(0.05, 0.05, 0.07, 1.0)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(6)

	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(5)
	return {"bg": bg, "fill": fill}


static func create_badge_style(color: Color, corner_radius: int = 6) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.border_color = color.lightened(0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(corner_radius)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	return sb


static func apply_title_label(label: Label, font_size: int = 38, color: Color = TEXT_GOLD) -> void:
	label.add_theme_font_override("font", get_cn_font(true))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.92))
