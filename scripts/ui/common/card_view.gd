class_name CardView
extends Control

const ElementCards = preload("res://scripts/data/element_cards.gd")

## 1:1 复刻《杀戮尖塔》经典卡面渲染组件（默认 210x294，支持 set_card_scale 任意缩放）。
## 集成：
## - 按职业着色的深纹羊皮纸外框与阴影
## - 攻击（盾尖拱形）/ 技能（圆角矩形）/ 能力（椭圆徽章）差异化插画边框 + CardArtDrawer
## - 稀有度折带横幅（普通灰银 / 罕见冷蓝 / 稀有耀金 / 诅咒暗紫）与升级绿字标题
## - 左上角能量费用球（支持 X 费、-2 隐藏、减费绿字、加费红字、0费免费高亮）
## - 底部 BBCode 描述框（自动动态数值红/绿高亮 + 关键字金色加粗 + 自适应字号防裁切）
## - card_glow.gdshader 流光描边与 card_dissolve.gdshader 消耗溶解动画
## - 瓶装标记图标、快捷键角标、商店价格标签与悬停多关键字 Tooltip 卡片栈

signal card_clicked(card_view: CardView)
signal card_right_clicked(card_view: CardView)
signal card_hovered(card_view: CardView)
signal card_unhovered(card_view: CardView)
signal card_drag_started(card_view: CardView)

const BASE_SIZE: Vector2 = Vector2(210.0, 294.0)
const DRAG_THRESHOLD_PX: float = 8.0
const GLOW_SHADER_PATH: String = "res://shaders/card_glow.gdshader"
const DISSOLVE_SHADER_PATH: String = "res://shaders/card_dissolve.gdshader"

const ART_RECT: Rect2 = Rect2(29, 42, 152, 114)

var auto_show_tooltips: bool = true
var interactive: bool = true

var card_instance: CardInstance = null
var card_def: CardDef = null
var upgrade_level: int = 0
var card_scale: float = 1.0

var _preview: Dictionary = {}
var _is_playable: bool = false
var _is_highlighted: bool = false
var _highlight_color: Color = Color(0.42, 0.96, 0.62, 1.0)
var _is_hovered: bool = false
var _is_dimmed: bool = false
var _dissolving: bool = false
var _tooltip_owner: bool = false
var _last_formatted_plain: String = ""

var _pressing: bool = false
var _drag_emitted: bool = false
var _press_pos: Vector2 = Vector2.ZERO

# 视觉子节点（全部位于固定 210x294 的 _root 内，实现无失真缩放）
var _root: Control = null
var _glow_rect: ColorRect = null
var _glow_mat: ShaderMaterial = null
var _bg_canvas: _CardBgCanvas = null
var _art_drawer: CardArtDrawer = null
var _fg_canvas: _CardFgCanvas = null
var _title_label: Label = null
var _cost_label: Label = null
var _type_label: Label = null
var _desc_label: RichTextLabel = null
var _hotkey_panel: PanelContainer = null
var _hotkey_label: Label = null
var _price_box: PanelContainer = null
var _price_label: Label = null
var _sale_badge: PanelContainer = null
var _dissolve_mat: ShaderMaterial = null
var _dissolve_tween: Tween = null


func _init() -> void:
	custom_minimum_size = BASE_SIZE
	size = BASE_SIZE
	pivot_offset = BASE_SIZE * 0.5


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ensure_built()
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	_apply_scale_layout(true)
	_refresh_visuals()


func _ensure_built() -> void:
	if _root != null:
		return
	_root = Control.new()
	_root.name = "CardRoot"
	_root.size = BASE_SIZE
	_root.custom_minimum_size = BASE_SIZE
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# 1. 可打出 / 高亮 / 升级外框流光着色器层
	_glow_rect = ColorRect.new()
	_glow_rect.name = "GlowOverlay"
	_glow_rect.position = Vector2(-14.0, -14.0)
	_glow_rect.size = BASE_SIZE + Vector2(28.0, 28.0)
	_glow_rect.color = Color.WHITE
	_glow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(GLOW_SHADER_PATH):
		var sh: Shader = load(GLOW_SHADER_PATH) as Shader
		if sh != null:
			_glow_mat = ShaderMaterial.new()
			_glow_mat.shader = sh
			_glow_mat.set_shader_parameter("overlay_mode", true)
			_glow_mat.set_shader_parameter("intensity", 0.0)
			_glow_mat.set_shader_parameter("corner_radius", 0.085)
			_glow_mat.set_shader_parameter("border_width", 0.068)
			_glow_rect.material = _glow_mat
	_glow_rect.visible = false
	_root.add_child(_glow_rect)

	# 2. 卡背阴影 + 职业外框 + 羊皮纸内纹底板
	_bg_canvas = _CardBgCanvas.new()
	_bg_canvas.name = "BgCanvas"
	_bg_canvas.size = BASE_SIZE
	_bg_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bg_canvas)

	# 3. 中央程序化卡面插画框
	_art_drawer = CardArtDrawer.new()
	_art_drawer.name = "ArtDrawer"
	_art_drawer.position = ART_RECT.position
	_art_drawer.size = ART_RECT.size
	_art_drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_art_drawer)

	# 4. 前景装饰框：攻击盾尖 / 技能圆角 / 能力椭圆遮罩框 + 稀有度横幅 + 类型条 + 能量球 + 瓶装图标
	_fg_canvas = _CardFgCanvas.new()
	_fg_canvas.name = "FgCanvas"
	_fg_canvas.size = BASE_SIZE
	_fg_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fg_canvas)

	# 5. 标题文字（顶部稀有度横幅内）
	_title_label = Label.new()
	_title_label.name = "TitleLabel"
	_title_label.position = Vector2(26.0, 12.0)
	_title_label.size = Vector2(160.0, 28.0)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.clip_text = true
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	_title_label.add_theme_font_size_override("font_size", 19)
	_title_label.add_theme_color_override("font_color", ThemeFactory.TEXT_CREAM)
	_title_label.add_theme_constant_override("outline_size", 3)
	_title_label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.04, 0.95))
	_root.add_child(_title_label)

	# 6. 左上角能量费用文字
	_cost_label = Label.new()
	_cost_label.name = "CostLabel"
	_cost_label.position = Vector2(-13.0, -13.0)
	_cost_label.size = Vector2(46.0, 46.0)
	_cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cost_label.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	_cost_label.add_theme_font_size_override("font_size", 24)
	_cost_label.add_theme_color_override("font_color", Color.WHITE)
	_cost_label.add_theme_constant_override("outline_size", 4)
	_cost_label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.04, 0.96))
	_root.add_child(_cost_label)

	# 7. 类型标签条文字（攻击 / 技能 / 能力 / 状态 / 诅咒）
	_type_label = Label.new()
	_type_label.name = "TypeLabel"
	_type_label.position = Vector2(40.0, 151.0)
	_type_label.size = Vector2(130.0, 20.0)
	_type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_type_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_type_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_type_label.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	_type_label.add_theme_font_size_override("font_size", 13)
	_type_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84, 0.96))
	_type_label.add_theme_constant_override("outline_size", 2)
	_type_label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.05, 0.92))
	_root.add_child(_type_label)

	# 8. 底部 BBCode 描述框（垂直居中容器 + RichTextLabel）
	var desc_wrap: CenterContainer = CenterContainer.new()
	desc_wrap.name = "DescWrap"
	desc_wrap.position = Vector2(18.0, 177.0)
	desc_wrap.size = Vector2(174.0, 99.0)
	desc_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(desc_wrap)

	_desc_label = RichTextLabel.new()
	_desc_label.name = "DescLabel"
	_desc_label.bbcode_enabled = true
	_desc_label.fit_content = true
	_desc_label.scroll_active = false
	_desc_label.custom_minimum_size = Vector2(170.0, 0.0)
	_desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_desc_label.add_theme_font_override("normal_font", ThemeFactory.get_cn_font(false))
	_desc_label.add_theme_font_override("bold_font", ThemeFactory.get_cn_font(true))
	_desc_label.add_theme_font_size_override("normal_font_size", 13)
	_desc_label.add_theme_font_size_override("bold_font_size", 13)
	_desc_label.add_theme_color_override("default_color", Color(0.95, 0.93, 0.87, 1.0))
	_desc_label.add_theme_constant_override("line_separation", 2)
	_desc_label.add_theme_constant_override("outline_size", 1)
	_desc_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03, 0.85))
	desc_wrap.add_child(_desc_label)

	# 9. 快捷键角标（1-9, 0）
	_hotkey_panel = PanelContainer.new()
	_hotkey_panel.name = "HotkeyBadge"
	_hotkey_panel.position = Vector2(8.0, 266.0)
	_hotkey_panel.custom_minimum_size = Vector2(22.0, 22.0)
	_hotkey_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hotkey_panel.add_theme_stylebox_override(
		"panel",
		ThemeFactory.create_panel_style(Color(0.07, 0.08, 0.11, 0.90), ThemeFactory.BORDER_GOLD, 1, 5, 2, 4, 1)
	)
	_hotkey_label = Label.new()
	_hotkey_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hotkey_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hotkey_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hotkey_label.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	_hotkey_label.add_theme_font_size_override("font_size", 12)
	_hotkey_label.add_theme_color_override("font_color", ThemeFactory.TEXT_GOLD)
	_hotkey_panel.add_child(_hotkey_label)
	_hotkey_panel.visible = false
	_root.add_child(_hotkey_panel)

	# 10. 商店价格标签（位于卡面下方）
	_price_box = PanelContainer.new()
	_price_box.name = "PriceTag"
	_price_box.position = Vector2(46.0, 298.0)
	_price_box.custom_minimum_size = Vector2(118.0, 30.0)
	_price_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_price_box.add_theme_stylebox_override(
		"panel",
		ThemeFactory.create_panel_style(Color(0.08, 0.09, 0.12, 0.94), ThemeFactory.BORDER_GOLD, 2, 8, 4, 10, 3)
	)
	var ph: HBoxContainer = HBoxContainer.new()
	ph.alignment = BoxContainer.ALIGNMENT_CENTER
	ph.add_theme_constant_override("separation", 5)
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_price_box.add_child(ph)
	var coin_ic: IconDrawer = IconDrawer.new()
	coin_ic.custom_minimum_size = Vector2(18.0, 18.0)
	coin_ic.configure("topbar", "gold")
	ph.add_child(coin_ic)
	_price_label = Label.new()
	_price_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_price_label.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	_price_label.add_theme_font_size_override("font_size", 16)
	ph.add_child(_price_label)
	_price_box.visible = false
	_root.add_child(_price_box)

	# 打折标签（半价！）
	_sale_badge = PanelContainer.new()
	_sale_badge.name = "SaleBadge"
	_sale_badge.position = Vector2(146.0, -8.0)
	_sale_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sale_badge.add_theme_stylebox_override(
		"panel",
		ThemeFactory.create_panel_style(Color(0.76, 0.14, 0.14, 0.96), Color(1.0, 0.86, 0.36, 1.0), 2, 6, 4, 6, 2)
	)
	var sl: Label = Label.new()
	sl.text = "半价"
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sl.add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	sl.add_theme_font_size_override("font_size", 12)
	sl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.72, 1.0))
	_sale_badge.add_child(sl)
	_sale_badge.visible = false
	_root.add_child(_sale_badge)


# ==============================================================================
# 公开 API
# ==============================================================================
func setup(card: CardInstance, preview: Dictionary = {}) -> void:
	_ensure_built()
	clear_dissolve()
	card_instance = card
	if card != null:
		card_def = card.get_def()
		upgrade_level = card.upgrade_level
	else:
		card_def = null
		upgrade_level = 0
	_preview = preview.duplicate(true)
	_refresh_visuals()


func setup_from_def(def: CardDef, p_upgrade_level: int = 0) -> void:
	_ensure_built()
	clear_dissolve()
	card_instance = null
	card_def = def
	upgrade_level = maxi(0, p_upgrade_level)
	_preview = {}
	_refresh_visuals()


func update_preview(preview: Dictionary) -> void:
	var previous_text := _last_formatted_plain
	if card_instance != null:
		upgrade_level = card_instance.upgrade_level
	_preview = preview.duplicate(true)
	if _preview.has("playable"):
		_is_playable = bool(_preview.get("playable", _is_playable))
	_refresh_visuals()
	if _tooltip_owner and previous_text != _last_formatted_plain:
		show_card_tooltips()


func set_card_scale(s: float, update_min_size: bool = true) -> void:
	card_scale = clampf(s, 0.35, 2.5)
	_apply_scale_layout(update_min_size)


func _apply_scale_layout(update_min_size: bool) -> void:
	var target: Vector2 = BASE_SIZE * card_scale
	if update_min_size:
		custom_minimum_size = target
		size = target
	pivot_offset = target * 0.5
	if _root != null:
		_root.scale = Vector2(card_scale, card_scale)


func set_playable(playable: bool) -> void:
	_is_playable = playable
	_update_glow_state()


func set_highlighted(on: bool, color: Color = Color(0.42, 0.96, 0.62, 1.0)) -> void:
	_is_highlighted = on
	_highlight_color = color
	_update_glow_state()


func set_dimmed(dimmed: bool) -> void:
	_is_dimmed = dimmed
	if _root != null:
		_root.modulate = Color(0.62, 0.62, 0.66, 0.88) if _is_dimmed else Color.WHITE


func set_hotkey_label(txt: String) -> void:
	_ensure_built()
	var clean: String = txt.strip_edges()
	var show_setting: bool = true
	var gs: Node = UIHelpers.get_game_settings()
	if gs != null:
		var flag_v: Variant = gs.get("show_card_hotkeys")
		if flag_v is bool:
			show_setting = bool(flag_v)
	_hotkey_label.text = clean
	_hotkey_panel.visible = (not clean.is_empty()) and show_setting


func set_price_tag(price: int, on_sale: bool = false, affordable: bool = true) -> void:
	_ensure_built()
	if price < 0:
		_price_box.visible = false
		_sale_badge.visible = false
		return
	_price_box.visible = true
	_sale_badge.visible = on_sale
	_price_label.text = str(price)
	if not affordable:
		_price_label.add_theme_color_override("font_color", ThemeFactory.TEXT_RED)
	elif on_sale:
		_price_label.add_theme_color_override("font_color", ThemeFactory.TEXT_GREEN)
	else:
		_price_label.add_theme_color_override("font_color", ThemeFactory.TEXT_GOLD)


func clear_price_tag() -> void:
	set_price_tag(-1, false, true)


## 播放卡牌消耗（Exhaust）紫焰/灰烬溶解动画
func play_exhaust_dissolve(duration: float = 0.35) -> Tween:
	_ensure_built()
	hide_card_tooltips()
	_dissolving = true
	var dur: float = UIHelpers.get_anim_duration(maxf(0.08, duration))
	if _dissolve_tween != null and _dissolve_tween.is_valid():
		_dissolve_tween.kill()

	if ResourceLoader.exists(DISSOLVE_SHADER_PATH):
		var sh: Shader = load(DISSOLVE_SHADER_PATH) as Shader
		if sh != null:
			_dissolve_mat = ShaderMaterial.new()
			_dissolve_mat.shader = sh
			_dissolve_mat.set_shader_parameter("progress", 0.0)
			_dissolve_mat.set_shader_parameter("edge_color", Color(0.74, 0.26, 1.0, 1.0))
			_apply_material_recursive(_root, _dissolve_mat)

	if not is_inside_tree():
		modulate.a = 0.0
		return null

	_glow_rect.visible = false
	_dissolve_tween = create_tween()
	_dissolve_tween.set_parallel(true)
	if _dissolve_mat != null:
		_dissolve_tween.tween_method(_set_dissolve_progress, 0.0, 1.0, dur).set_ease(Tween.EASE_IN)
	else:
		_dissolve_tween.tween_property(_root, "modulate:a", 0.0, dur)
	_dissolve_tween.tween_property(_root, "position:y", -28.0 * card_scale, dur).set_ease(Tween.EASE_OUT)
	return _dissolve_tween


func clear_dissolve() -> void:
	if _dissolve_tween != null and _dissolve_tween.is_valid():
		_dissolve_tween.kill()
	_dissolve_mat = null
	_dissolving = false
	if _root != null:
		_root.position = Vector2.ZERO
		_root.modulate = Color(0.62, 0.62, 0.66, 0.88) if _is_dimmed else Color.WHITE
		_apply_material_recursive(_root, null)
		if _glow_rect != null and _glow_mat != null:
			_glow_rect.material = _glow_mat


func _set_dissolve_progress(v: float) -> void:
	if _dissolve_mat != null:
		_dissolve_mat.set_shader_parameter("progress", clampf(v, 0.0, 1.0))


func _apply_material_recursive(node: Node, mat: Material) -> void:
	for ch: Node in node.get_children():
		if ch == _glow_rect:
			continue
		if ch is CanvasItem:
			(ch as CanvasItem).material = mat
		_apply_material_recursive(ch, mat)


func get_card_instance() -> CardInstance:
	return card_instance


func get_card_def() -> CardDef:
	return card_def


func get_upgrade_level() -> int:
	return upgrade_level


func get_card_uid() -> int:
	return card_instance.uid if card_instance != null else 0


func show_card_tooltips() -> void:
	if card_def == null or not is_inside_tree():
		return
	var entries: Array[Dictionary] = UIHelpers.extract_card_keywords(card_def, upgrade_level, card_instance, _last_formatted_plain)
	if not card_def.flavor_cn.is_empty():
		entries.push_front({"title": _title_label.text, "body": _last_formatted_plain, "flavor": card_def.flavor_cn})
	if card_def.prototype_pool or not card_def.styles.is_empty() or not card_def.attack_type.is_empty():
		var attack_label: String = UIHelpers.card_attack_label(card_def, upgrade_level)
		var style_label: String = UIHelpers.card_style_label(card_def)
		var properties: Array[String] = []
		if not attack_label.is_empty():
			properties.append("攻击类型　" + attack_label)
		if not style_label.is_empty():
			properties.append("适用流派　" + style_label)
		if not properties.is_empty():
			entries.insert(1 if not card_def.flavor_cn.is_empty() else 0, {"title": "卡牌分类", "body": "\n".join(properties)})
	if entries.is_empty():
		return
	var g_rect: Rect2 = get_global_rect()
	var anchor: Vector2 = Vector2(g_rect.end.x, g_rect.position.y + 8.0)
	var payload: Array = []
	for i: int in range(entries.size()):
		var copy: Dictionary = entries[i].duplicate(false)
		if i == 0:
			copy["_meta_anchor_width"] = g_rect.size.x
		payload.append(copy)
	_tooltip_owner = true
	UIHelpers.emit_tooltip_multi(payload, anchor)


func hide_card_tooltips() -> void:
	if _tooltip_owner:
		_tooltip_owner = false
		UIHelpers.emit_tooltip_hide()


# ==============================================================================
# 内部刷新
# ==============================================================================
func _refresh_visuals() -> void:
	if _root == null:
		return
	if card_def == null:
		_title_label.text = "未登记卡牌"
		_type_label.text = "卡牌"
		_desc_label.text = ""
		_cost_label.visible = false
		_fg_canvas.show_cost_orb = false
		_bg_canvas.queue_redraw()
		_fg_canvas.queue_redraw()
		return

	var pal: Dictionary = UIHelpers.get_card_frame_palette(card_def.color)
	var rar: Dictionary = UIHelpers.get_rarity_banner_palette(card_def.rarity)
	var is_upg: bool = upgrade_level > 0

	# 背景与前景矢量框数据
	_bg_canvas.palette = pal
	_bg_canvas.rarity = card_def.rarity
	_bg_canvas.is_upgraded = is_upg
	_bg_canvas.queue_redraw()

	# 中央插画
	var element: String = card_instance.get_element() if card_instance else card_def.element
	var aid: String = CardArtDrawer.get_art_id(card_def, element)
	_art_drawer.set_card_art(
		aid,
		UIHelpers.card_type_to_art_key(card_def.type),
		UIHelpers.card_color_to_art_key(card_def.color),
		UIHelpers.card_rarity_to_art_key(card_def.rarity),
		is_upg
	)

	# 费用计算与颜色
	var base_cost: int = card_def.get_cost(upgrade_level)
	var eff_cost: int = base_cost
	if card_instance != null:
		eff_cost = card_instance.get_effective_cost()
	if _preview.has("cost"):
		eff_cost = int(_preview.get("cost", eff_cost))

	var is_unplayable_cost: bool = eff_cost == STS.COST_UNPLAYABLE or (card_def.unplayable and not _preview.has("cost"))
	_fg_canvas.palette = pal
	_fg_canvas.rarity_pal = rar
	_fg_canvas.card_type = card_def.type
	_fg_canvas.rarity = card_def.rarity
	_fg_canvas.is_upgraded = is_upg
	_fg_canvas.has_element = ElementCards.ELEMENTS.has(element)
	_fg_canvas.show_cost_orb = not is_unplayable_cost
	_fg_canvas.bottled_type = card_instance.bottled_type if card_instance != null else ""
	_fg_canvas.art_rect = ART_RECT
	_fg_canvas.queue_redraw()

	_cost_label.visible = not is_unplayable_cost
	if not is_unplayable_cost:
		if eff_cost == STS.COST_X:
			_cost_label.text = "X"
			_cost_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84, 1.0))
		else:
			_cost_label.text = str(maxi(0, eff_cost))
			var is_free_temp: bool = card_instance != null and card_instance.free_to_play_once
			var unupgraded_cost: int = card_def.get_cost(0)
			if eff_cost < base_cost or (is_free_temp and base_cost > 0):
				_cost_label.add_theme_color_override("font_color", Color(0.45, 0.98, 0.52, 1.0))
			elif eff_cost > base_cost and base_cost >= 0:
				_cost_label.add_theme_color_override("font_color", Color(1.0, 0.40, 0.38, 1.0))
			elif is_upg and unupgraded_cost >= 0 and base_cost < unupgraded_cost:
				_cost_label.add_theme_color_override("font_color", Color(0.48, 0.96, 0.56, 1.0))
			elif eff_cost == 0:
				_cost_label.add_theme_color_override("font_color", Color(0.76, 1.0, 0.80, 1.0))
			else:
				_cost_label.add_theme_color_override("font_color", Color.WHITE)

	# 标题（升级亮绿 +）
	var display_name: String = card_def.name_cn
	if card_instance != null:
		display_name = card_instance.get_display_name()
	elif is_upg:
		if card_def.multi_upgrade or upgrade_level > 1:
			display_name = "%s+%d" % [card_def.name_cn, upgrade_level]
		else:
			display_name = "%s+" % card_def.name_cn
	_title_label.text = display_name
	var title_fs: int = 19
	if display_name.length() >= 9:
		title_fs = 12
	elif display_name.length() >= 7:
		title_fs = 14
	_title_label.add_theme_font_size_override("font_size", title_fs)
	_title_label.add_theme_color_override(
		"font_color",
		Color(0.50, 0.98, 0.54, 1.0) if is_upg else ThemeFactory.TEXT_CREAM
	)

	# 类型文字
	_type_label.text = STS.get_card_type_name_cn(card_def.type)
	if ElementCards.ELEMENTS.has(element):
		var info: Dictionary = ElementCards.ELEMENTS[element]
		_type_label.text += "  %s·%s" % [info.name, info.keyword]

	# 描述 BBCode（动态数值红绿高亮 + 关键字金字加粗 + 自适应字号）
	var bb: String = UIHelpers.format_card_for_display(card_def, upgrade_level, card_instance, _preview, true)
	_last_formatted_plain = UIHelpers.strip_bbcode(bb)
	var plain_len: int = _last_formatted_plain.length()
	var line_breaks: int = _last_formatted_plain.count("\n")
	var score: int = plain_len + line_breaks * 10
	var desc_fs: int = 17
	if score > 62:
		desc_fs = 11
	elif score > 46:
		desc_fs = 12
	elif score > 34:
		desc_fs = 14
	_desc_label.add_theme_font_size_override("normal_font_size", desc_fs)
	_desc_label.add_theme_font_size_override("bold_font_size", desc_fs)
	_desc_label.text = bb

	_update_glow_state()


func _update_glow_state() -> void:
	if _glow_rect == null:
		return
	var is_upg: bool = upgrade_level > 0
	var is_rare: bool = card_def != null and card_def.rarity == STS.CardRarity.RARE
	var show_glow: bool = _is_highlighted or _is_playable or _is_hovered or is_upg
	_glow_rect.visible = show_glow and _dissolve_mat == null
	if not _glow_rect.visible or _glow_mat == null:
		return

	if _is_highlighted:
		_glow_mat.set_shader_parameter("glow_color", _highlight_color)
		_glow_mat.set_shader_parameter("intensity", 1.48)
		_glow_mat.set_shader_parameter("time_speed", 2.6)
		_glow_mat.set_shader_parameter("sheen_strength", 0.34)
	elif _is_playable:
		var gc: Color = Color(1.0, 0.85, 0.36, 1.0) if (is_rare or _is_hovered) else Color(0.32, 0.89, 1.0, 1.0)
		_glow_mat.set_shader_parameter("glow_color", gc)
		_glow_mat.set_shader_parameter("intensity", 1.24 if _is_hovered else 0.92)
		_glow_mat.set_shader_parameter("time_speed", 2.1 if _is_hovered else 1.55)
		_glow_mat.set_shader_parameter("sheen_strength", 0.28 if is_upg else 0.14)
	elif _is_hovered:
		_glow_mat.set_shader_parameter("glow_color", Color(0.98, 0.84, 0.42, 0.92))
		_glow_mat.set_shader_parameter("intensity", 0.95)
		_glow_mat.set_shader_parameter("time_speed", 1.8)
		_glow_mat.set_shader_parameter("sheen_strength", 0.26 if is_upg else 0.16)
	elif is_upg:
		# 升级微光
		_glow_mat.set_shader_parameter("glow_color", Color(0.96, 0.84, 0.38, 0.72))
		_glow_mat.set_shader_parameter("intensity", 0.38)
		_glow_mat.set_shader_parameter("time_speed", 1.05)
		_glow_mat.set_shader_parameter("sheen_strength", 0.28)


# ==============================================================================
# 鼠标交互与拖拽信号
# ==============================================================================
func _on_mouse_entered() -> void:
	if _dissolving:
		return
	if interactive:
		_is_hovered = true
		_update_glow_state()
		card_hovered.emit(self)
	if auto_show_tooltips:
		show_card_tooltips()


func _on_mouse_exited() -> void:
	_is_hovered = false
	_update_glow_state()
	hide_card_tooltips()
	card_unhovered.emit(self)


func _gui_input(event: InputEvent) -> void:
	if not interactive or _dissolving:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_pressing = true
				_drag_emitted = false
				_press_pos = mb.global_position
				accept_event()
			else:
				var was_pressing: bool = _pressing
				var was_drag: bool = _drag_emitted
				_pressing = false
				_drag_emitted = false
				if was_pressing and not was_drag:
					accept_event()
					card_clicked.emit(self)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			accept_event()
			card_right_clicked.emit(self)
	elif event is InputEventMouseMotion and _pressing and not _drag_emitted:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if mm.global_position.distance_to(_press_pos) >= DRAG_THRESHOLD_PX:
			_drag_emitted = true
			accept_event()
			card_drag_started.emit(self)


func _exit_tree() -> void:
	hide_card_tooltips()


# ==============================================================================
# 内部矢量卡背/外框绘制器
# ==============================================================================
class _CardBgCanvas extends Control:
	var palette: Dictionary = {}
	var rarity: int = STS.CardRarity.COMMON
	var is_upgraded: bool = false

	func _draw() -> void:
		if palette.is_empty():
			return
		var w: float = size.x
		var h: float = size.y
		var frame_c: Color = palette["frame"]
		var light_c: Color = palette["frame_light"]
		var dark_c: Color = palette["frame_dark"]
		var inner_c: Color = palette["inner_bg"]
		var desc_c: Color = palette["desc_bg"]

		# 底部投影
		var sh_sb: StyleBoxFlat = StyleBoxFlat.new()
		sh_sb.bg_color = Color(0.0, 0.0, 0.0, 0.50)
		sh_sb.set_corner_radius_all(13)
		draw_style_box(sh_sb, Rect2(4.0, 7.0, w, h))

		# 外框主体（暗金/深铁包边 + 职业色卡身）
		var outer_sb: StyleBoxFlat = StyleBoxFlat.new()
		outer_sb.bg_color = frame_c
		outer_sb.border_color = Color(0.95, 0.78, 0.30, 1.0) if rarity == STS.CardRarity.RARE else dark_c
		outer_sb.set_border_width_all(3)
		outer_sb.set_corner_radius_all(12)
		draw_style_box(outer_sb, Rect2(0.0, 0.0, w, h))

		# 顶部受光斜面渐层
		draw_polygon(
			PackedVector2Array([Vector2(6, 5), Vector2(w - 6, 5), Vector2(w - 6, h * 0.52), Vector2(6, h * 0.52)]),
			PackedColorArray([
				Color(light_c.r, light_c.g, light_c.b, 0.36),
				Color(light_c.r, light_c.g, light_c.b, 0.24),
				Color(frame_c.r, frame_c.g, frame_c.b, 0.0),
				Color(frame_c.r, frame_c.g, frame_c.b, 0.0),
			])
		)

		# 内嵌深纹羊皮纸底板
		var inner_sb: StyleBoxFlat = StyleBoxFlat.new()
		inner_sb.bg_color = inner_c
		inner_sb.border_color = light_c.lerp(Color(0.92, 0.80, 0.50), 0.35)
		inner_sb.set_border_width_all(1)
		inner_sb.set_corner_radius_all(9)
		draw_style_box(inner_sb, Rect2(8.0, 9.0, w - 16.0, h - 18.0))

		# 羊皮纸暗斜纹
		for i: int in range(6):
			var ly: float = 28.0 + float(i) * 44.0
			draw_line(Vector2(12.0, ly), Vector2(w - 12.0, ly - 10.0), Color(1.0, 0.96, 0.86, 0.03), 6.0)

		# 底部描述面板框
		var desc_sb: StyleBoxFlat = StyleBoxFlat.new()
		desc_sb.bg_color = desc_c
		desc_sb.border_color = Color(light_c.r, light_c.g, light_c.b, 0.65)
		desc_sb.set_border_width_all(2)
		desc_sb.set_corner_radius_all(7)
		draw_style_box(desc_sb, Rect2(13.0, 166.0, w - 26.0, 114.0))

		# 四角金属铆钉微光
		var rivet_c: Color = Color(0.98, 0.84, 0.42, 0.72) if (rarity == STS.CardRarity.RARE or is_upgraded) else Color(light_c.r, light_c.g, light_c.b, 0.55)
		for rp: Vector2 in [Vector2(14, 282), Vector2(w - 14, 282)]:
			draw_circle(rp, 2.6, rivet_c)


# ==============================================================================
# 内部前景矢量框绘制器（攻击/技能/能力差异化插画框 + 稀有度横幅 + 能量球 + 瓶装标记）
# ==============================================================================
class _CardFgCanvas extends Control:
	var palette: Dictionary = {}
	var rarity_pal: Dictionary = {}
	var card_type: int = STS.CardType.ATTACK
	var rarity: int = STS.CardRarity.COMMON
	var is_upgraded: bool = false
	var show_cost_orb: bool = true
	var bottled_type: String = ""
	var has_element: bool = false
	var art_rect: Rect2 = CardView.ART_RECT

	func _draw() -> void:
		if palette.is_empty() or rarity_pal.is_empty():
			return
		var inner_c: Color = palette["inner_bg"]
		var light_c: Color = palette["frame_light"]
		var dark_c: Color = palette["frame_dark"]
		var r_fill: Color = rarity_pal["fill"]
		var r_hi: Color = rarity_pal["fill_hi"]
		var r_border: Color = rarity_pal["border"]
		var ink: Color = Color(0.05, 0.04, 0.06, 1.0)

		var ax0: float = art_rect.position.x
		var ay0: float = art_rect.position.y
		var ax1: float = art_rect.end.x
		var ay1: float = art_rect.end.y
		var acx: float = art_rect.get_center().x
		var acy: float = art_rect.get_center().y

		# 1. 差异化插画框遮罩与金属描边（攻击盾尖 / 技能圆角 / 能力椭圆徽章）
		var trim_c: Color = r_border.lerp(light_c, 0.28)
		if card_type == STS.CardType.ATTACK:
			# 攻击：左右下角切斜呈盾尖拱形
			var cut_l: PackedVector2Array = PackedVector2Array([
				Vector2(ax0 - 2.0, ay1 - 24.0), Vector2(ax0 + 30.0, ay1 + 2.0), Vector2(ax0 - 2.0, ay1 + 2.0)
			])
			var cut_r: PackedVector2Array = PackedVector2Array([
				Vector2(ax1 + 2.0, ay1 - 24.0), Vector2(ax1 + 2.0, ay1 + 2.0), Vector2(ax1 - 30.0, ay1 + 2.0)
			])
			draw_colored_polygon(cut_l, inner_c)
			draw_colored_polygon(cut_r, inner_c)
			var arch_top_l: PackedVector2Array = PackedVector2Array([
				Vector2(ax0 - 2.0, ay0 - 2.0), Vector2(ax0 + 18.0, ay0 - 2.0), Vector2(ax0 - 2.0, ay0 + 14.0)
			])
			var arch_top_r: PackedVector2Array = PackedVector2Array([
				Vector2(ax1 + 2.0, ay0 - 2.0), Vector2(ax1 + 2.0, ay0 + 14.0), Vector2(ax1 - 18.0, ay0 - 2.0)
			])
			draw_colored_polygon(arch_top_l, inner_c)
			draw_colored_polygon(arch_top_r, inner_c)
			var frame_pts: PackedVector2Array = PackedVector2Array([
				Vector2(ax0 + 18.0, ay0), Vector2(ax1 - 18.0, ay0),
				Vector2(ax1, ay0 + 14.0), Vector2(ax1, ay1 - 24.0),
				Vector2(ax1 - 30.0, ay1), Vector2(acx, ay1 + 7.0),
				Vector2(ax0 + 30.0, ay1), Vector2(ax0, ay1 - 24.0),
				Vector2(ax0, ay0 + 14.0), Vector2(ax0 + 18.0, ay0),
			])
			draw_polyline(frame_pts, ink, 5.2, true)
			draw_polyline(frame_pts, trim_c, 2.8, true)
		elif card_type == STS.CardType.POWER:
			# 能力：椭圆徽章遮罩框（四角用内底板柔角遮罩 + 双环金属描边）
			var rx: float = art_rect.size.x * 0.49
			var ry: float = art_rect.size.y * 0.51
			var segs: int = 32
			var ell: PackedVector2Array = PackedVector2Array()
			for i: int in range(segs + 1):
				var a: float = TAU * (float(i) / float(segs))
				ell.append(Vector2(acx + cos(a) * rx, acy + sin(a) * ry))
			# 四个象限外遮罩贴片，将矩形插画裁剪成椭圆徽章视觉
			var corners: Array[Vector2] = [
				Vector2(ax1 + 3.0, ay1 + 3.0),
				Vector2(ax0 - 3.0, ay1 + 3.0),
				Vector2(ax0 - 3.0, ay0 - 3.0),
				Vector2(ax1 + 3.0, ay0 - 3.0),
			]
			@warning_ignore("integer_division")
			var q_segs: int = segs / 4
			for q: int in range(4):
				var mask_poly: PackedVector2Array = PackedVector2Array([corners[q]])
				for s: int in range(q * q_segs, (q + 1) * q_segs + 1):
					mask_poly.append(ell[s])
				draw_colored_polygon(mask_poly, inner_c)
			draw_polyline(ell, ink, 5.5, true)
			draw_polyline(ell, trim_c, 3.0, true)
		else:
			# 技能 / 状态 / 诅咒：精致圆角矩形边框 + 金属角饰
			var sk_sb: StyleBoxFlat = StyleBoxFlat.new()
			sk_sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
			sk_sb.border_color = trim_c
			sk_sb.set_border_width_all(3)
			sk_sb.set_corner_radius_all(8)
			draw_style_box(sk_sb, Rect2(ax0 - 1.0, ay0 - 1.0, art_rect.size.x + 2.0, art_rect.size.y + 2.0))
			var cl: float = 12.0
			draw_line(Vector2(ax0 - 2.0, ay0 + cl), Vector2(ax0 - 2.0, ay0 - 2.0), r_border, 2.5)
			draw_line(Vector2(ax0 - 2.0, ay0 - 2.0), Vector2(ax0 + cl, ay0 - 2.0), r_border, 2.5)
			draw_line(Vector2(ax1 + 2.0, ay0 + cl), Vector2(ax1 + 2.0, ay0 - 2.0), r_border, 2.5)
			draw_line(Vector2(ax1 + 2.0, ay0 - 2.0), Vector2(ax1 - cl, ay0 - 2.0), r_border, 2.5)

		# 2. 中央类型标签条（攻击 / 技能 / 能力 / 状态 / 诅咒）
		var widen: float = 17.0 if has_element else 0.0
		var pill: PackedVector2Array = PackedVector2Array([
			Vector2(66.0 - widen, 151.0), Vector2(144.0 + widen, 151.0),
			Vector2(154.0 + widen, 161.0), Vector2(144.0 + widen, 171.0),
			Vector2(66.0 - widen, 171.0), Vector2(56.0 - widen, 161.0),
		])
		draw_colored_polygon(pill, r_fill.darkened(0.22))
		var pill_cl: PackedVector2Array = pill.duplicate()
		pill_cl.append(pill[0])
		draw_polyline(pill_cl, r_border, 1.8, true)

		# 3. 顶部稀有度折带横幅（略微探出卡面左右边缘）
		var tail_l: PackedVector2Array = PackedVector2Array([
			Vector2(-7.0, 16.0), Vector2(10.0, 14.0), Vector2(10.0, 41.0), Vector2(-7.0, 39.0), Vector2(-1.0, 27.5)
		])
		var tail_r: PackedVector2Array = PackedVector2Array([
			Vector2(size.x + 7.0, 16.0), Vector2(size.x - 10.0, 14.0), Vector2(size.x - 10.0, 41.0), Vector2(size.x + 7.0, 39.0), Vector2(size.x + 1.0, 27.5)
		])
		draw_colored_polygon(tail_l, r_fill.darkened(0.35))
		draw_colored_polygon(tail_r, r_fill.darkened(0.35))

		var banner: Rect2 = Rect2(4.0, 10.0, size.x - 8.0, 31.0)
		draw_polygon(
			PackedVector2Array([
				banner.position, Vector2(banner.end.x, banner.position.y),
				banner.end, Vector2(banner.position.x, banner.end.y)
			]),
			PackedColorArray([r_fill, r_hi, r_fill.darkened(0.15), r_fill.darkened(0.22)])
		)
		draw_rect(banner, ink, false, 3.0)
		draw_rect(Rect2(banner.position + Vector2(1.5, 1.5), banner.size - Vector2(3.0, 3.0)), r_border, false, 1.6)

		# 稀有牌顶部菱形耀金徽冠
		if rarity == STS.CardRarity.RARE:
			var crest: PackedVector2Array = PackedVector2Array([
				Vector2(size.x * 0.5, 1.0), Vector2(size.x * 0.5 + 10.0, 9.0),
				Vector2(size.x * 0.5, 15.0), Vector2(size.x * 0.5 - 10.0, 9.0)
			])
			draw_colored_polygon(crest, Color(1.0, 0.88, 0.36, 1.0))
			draw_circle(Vector2(size.x * 0.5, 8.5), 3.0, Color.WHITE)

		# 4. 左上角圆形能量费用球
		if show_cost_orb:
			var oc: Vector2 = Vector2(10.0, 10.0)
			var orb_fill: Color = palette["orb_fill"]
			var orb_rim: Color = palette["orb_rim"]
			draw_circle(oc + Vector2(1.5, 3.0), 21.0, Color(0.0, 0.0, 0.0, 0.55))
			draw_circle(oc, 21.0, dark_c)
			draw_circle(oc, 18.5, orb_fill)
			draw_circle(oc + Vector2(-4.5, -5.0), 8.5, Color(1.0, 1.0, 1.0, 0.24))
			draw_arc(oc, 19.5, 0.0, TAU, 28, orb_rim, 2.8, true)
			draw_arc(oc, 21.2, 0.0, TAU, 28, ink, 1.4, true)

		# 5. 右上角瓶装遗物小徽章（火焰 / 闪电 / 旋风）
		if not bottled_type.is_empty():
			var bc: Vector2 = Vector2(size.x - 12.0, 12.0)
			var bcol: Color = UIHelpers.get_bottle_color(bottled_type)
			draw_circle(bc, 12.0, Color(0.06, 0.07, 0.10, 0.92))
			draw_arc(bc, 12.0, 0.0, TAU, 18, bcol, 2.0, true)
			IconDrawer.draw_potion_icon(self, bc, 16.0, bottled_type, bcol, Color.WHITE, "round")
