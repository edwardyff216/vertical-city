extends "res://scripts/ui/screens/room_screen.gd"

const Floors = preload("res://scripts/data/tower_floors.gd")
const ElementCards = preload("res://scripts/data/element_cards.gd")
const FIRST_CARDS: int = 0
const ALL_CARDS: int = 4
const RUNNER_CARDS: int = 5
const PART_CARDS: int = 6
const SAMPLE_CARDS: int = 7
const SECTIONS := {"cards":"卡牌", "relics":"遗物", "potions":"工业针剂", "enemies":"敌人", "powers":"能力", "tower":"塔史"}
const TOWER_RECORDS: Dictionary = {
	"红色时代 · 建塔": "工人们用一百年把钢架接向天空。他们要用这座亲手建成的塔证明，天上没有神。",
	"白银时代 · 分层": "完工后，各层逐渐有了自己的财阀和技术体系。十二层走上十二条技术路线。宗教和阶级压迫重新出现，最底层仍有基本保障。",
	"白银时代末日 · 阵列停摆": "最后一次阵列试车留下一盘掌声录音。泵站的津贴迟付了六个月，供电商取消了检修班的电额，指挥厅照抄上次的读数。楼层之间还在互寄盖章的回执。",
	"中央井 · 通行方向": "从 F00 塔底藏身处进入 F01 柴油泵站。直立的中央井贯通十二层，F07 签批厅有检修梯可以返回藏身处。沿 F08 主钟工间继续上行，F12 塔顶是教廷所在。",
	"共工 · 全塔大罢工": "反抗组织与首领共用「共工」这个名字。泵站夜班贴出停工通知时，各层工人同时离岗。共工发起总攻，财阀安保奉命封锁层间闸门。",
	"八大器官家族": "首、目、舌、耳、口、鼻、手、足。塔内的统治家族以人体器官命名。",
}
var section: String = "cards"
var search: LineEdit
var catalog: ItemList
var details: Label
var card_art: TextureRect
var card_set: OptionButton
var tower_records: Dictionary

func render() -> void:
	tower_records = TOWER_RECORDS.duplicate()
	for floor_number: int in range(1, Floors.COUNT + 1):
		var item: Dictionary = Floors.by_number(floor_number)
		var name_cn: String = "%s · %s" % [item.id, item.name_cn]
		tower_records[name_cn] = "%s\n%s / %s · Act %d\n\n%s\n\n%s" % [
			item.name_en, item.tier_cn, item.tier_en, item.act, item.description, item.report,
		]
	page("城塞档案", "title", true)
	var tabs := HBoxContainer.new()
	body.add_child(tabs)
	for key: String in SECTIONS:
		button(str(SECTIONS[key]), _section.bind(key), tabs)
	card_set = OptionButton.new()
	for label: String in ["首批卡组", "S-01 · 枪械", "M-21 · 机械", "S-07 · 冷兵器", "全部卡牌", "新版职业牌", "01 · 改装配件", "03 · 拟态敌技"]:
		card_set.add_item(label)
	body.add_child(card_set)
	search = LineEdit.new()
	search.placeholder_text = "检索名称、属性、攻击类型或流派"
	body.add_child(search)
	var columns := HBoxContainer.new()
	body.add_child(columns)
	catalog = ItemList.new()
	catalog.custom_minimum_size = Vector2(390, 390)
	catalog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(catalog)
	details = paragraph("", columns)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_art = TextureRect.new()
	card_art.custom_minimum_size = Vector2(386, 258)
	card_art.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	card_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_art.hide()
	columns.add_child(card_art)
	catalog.item_selected.connect(_inspect)
	search.text_changed.connect(_refresh)
	card_set.item_selected.connect(func(_index: int) -> void: _refresh(search.text))
	_refresh("")
	button("返回", route.bind("main_menu"), footer)

func _section(key: String) -> void:
	section = key
	card_set.visible = key == "cards"
	search.placeholder_text = "检索名称、属性、攻击类型或流派" if key == "cards" else "按名称检索"
	search.clear()
	_refresh("")

func _refresh(query: String) -> void:
	catalog.clear()
	details.text = ""
	card_art.texture = null
	card_art.hide()
	var table: Dictionary = tower_records if section == "tower" else DataRegistry.get(section)
	for id: String in table:
		var cn: String = id if section == "tower" else str(table[id].name_cn)
		var searchable: String = cn + " " + id
		if section == "cards":
			var card: CardDef = table[id]
			var selected: int = card_set.selected
			if selected == RUNNER_CARDS and not card.has_tag("runner_v2"):
				continue
			if selected == PART_CARDS and not card.has_tag("runner_part"):
				continue
			if selected == SAMPLE_CARDS and not card.id.begins_with("r03_sample_"):
				continue
			if selected < ALL_CARDS and (not card.prototype_pool or card.has_tag("runner_v2")):
				continue
			if selected > FIRST_CARDS and selected < ALL_CARDS and card.color != [STS.CardColor.RED, STS.CardColor.BLUE, STS.CardColor.GREEN][selected - 1]:
				continue
			var element: Dictionary = ElementCards.ELEMENTS.get(card.element, {})
			searchable += " %s %s %s %s" % [element.get("name", "无属性"), element.get("keyword", ""), UIHelpers.card_attack_label(card), UIHelpers.card_style_label(card)]
		elif section == "tower":
			searchable += " " + str(table[id])
		if query.is_empty() or searchable.containsn(query):
			var index := catalog.add_item(cn)
			catalog.set_item_metadata(index, id)
	if catalog.item_count > 0:
		catalog.select(0)
		_inspect(0)

func _inspect(index: int) -> void:
	var id := str(catalog.get_item_metadata(index))
	if section == "tower":
		details.text = "%s\n\n%s" % [id, tower_records[id]]
		return
	var table: Dictionary = DataRegistry.get(section)
	var def: RefCounted = table[id]
	var desc: String
	if def is CardDef:
		var card := def as CardDef
		card_art.texture = CardArtDrawer.get_card_print(CardArtDrawer.get_art_id(card, card.element))
		card_art.visible = card_art.texture != null
		desc = "%s　%s\n\n%s" % [UIHelpers.get_card_rarity_name_cn(card.rarity), UIHelpers.get_card_type_name_cn(card.type), card.format_description()]
		var info: Dictionary = ElementCards.ELEMENTS.get(card.element, {})
		if not info.is_empty():
			desc += "\n\n属性　%s · %s\n%s" % [info.name, info.keyword, info.description]
		elif card.prototype_pool:
			desc += "\n\n属性　无"
		var attack: String = UIHelpers.card_attack_label(card)
		if not attack.is_empty():
			desc += "\n\n攻击类型　" + attack
		var styles: String = UIHelpers.card_style_label(card)
		if not styles.is_empty():
			desc += "\n\n适用流派　" + styles
		if card.has_tag("strike"):
			desc += "\n\n打击类"
		desc = UIHelpers.item_detail(desc, card.flavor_cn)
	elif def is EnemyDef:
		var enemy := def as EnemyDef
		var names := PackedStringArray()
		for move: Dictionary in enemy.moves.values():
			names.append(str(move.get("name_cn", "")))
		desc = "生命　%d–%d\n\n%s" % [enemy.hp_min, enemy.hp_max, "　".join(names)]
	elif def is PowerDef:
		desc = (def as PowerDef).get_formatted_description(1)
	elif def is PotionDef:
		desc = UIHelpers.item_detail(def.get_formatted_description(false), def.flavor_cn)
	else:
		var relic := def as RelicDef
		desc = UIHelpers.item_detail(relic.description_cn, relic.flavor_cn)
	details.text = str(def.get("name_cn")) + "\n\n" + desc
