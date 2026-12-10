extends "res://scripts/ui/screens/room_screen.gd"

const Elements = preload("res://scripts/data/element_cards.gd")
const SHELVES := {"class_cards": "机体专用卡", "colorless_cards": "通用卡牌", "relics": "遗物", "potions": "工业针剂"}
const BUYBACK := {
	STS.RelicTier.COMMON: 45, STS.RelicTier.UNCOMMON: 65, STS.RelicTier.RARE: 85,
	STS.RelicTier.STARTER: 50, STS.RelicTier.SHOP: 45, STS.RelicTier.BOSS: 90, STS.RelicTier.SPECIAL: 50,
}
var inventory: Dictionary
var trading: bool

func is_room() -> bool:
	return true

func render() -> void:
	var location: MapNodeData = run.get_map_node(run.current_node_pos)
	trading = location != null and location.event_subtype == "trade"
	var room := run.current_room_data
	if not room.has("shop"):
		if trading:
			room["trade_page"] = "intro"
		inventory = ShopGenerator.generate_shop_inventory(run)
		_store_inventory()
	else:
		inventory = room["shop"]
	# Stores saved before the counter dialogue reopen directly on their shelves.
	var tab: String = str(room.get("trade_page", "shelves"))
	if trading and tab != "shelves":
		_render_counter(tab == "sell")
		return
	page("事件·交易" if trading else "拾荒黑市", "shop", true)
	panel.anchor_left = 0.045
	panel.anchor_right = 0.745
	panel.anchor_top = 0.15
	panel.anchor_bottom = 0.955
	for shelf: String in SHELVES:
		paragraph(str(SHELVES[shelf]), body, ThemeFactory.TEXT_GOLD)
		var row := HBoxContainer.new()
		body.add_child(row)
		var goods: Array = inventory[shelf]
		for index in goods.size():
			var item: Dictionary = goods[index]
			var art: Control
			var name_cn: String
			var tip: String
			match str(item["kind"]):
				"card":
					var card := DataRegistry.get_card(str(item["card_id"]))
					var level := int(item.get("upgrade_level", 0))
					name_cn = card.name_cn + ("+" if level > 0 else "")
					tip = UIHelpers.strip_bbcode(card.format_description(level))
					if Elements.ELEMENTS.has(card.element):
						var element: Dictionary = Elements.ELEMENTS[card.element]
						tip += "\n%s · %s　%s" % [element["name"], element["keyword"], element["description"]]
					tip = UIHelpers.item_detail(tip, card.flavor_cn)
					var drawing := CardArtDrawer.new()
					drawing.set_card_art(CardArtDrawer.get_art_id(card, card.element), UIHelpers.card_type_to_art_key(card.type), UIHelpers.card_color_to_art_key(card.color), UIHelpers.card_rarity_to_art_key(card.rarity), level > 0)
					art = drawing
				"relic":
					var relic := DataRegistry.get_relic(str(item["relic_id"]))
					name_cn = relic.name_cn
					tip = UIHelpers.item_detail(relic.description_cn, relic.flavor_cn)
					var icon := IconDrawer.new()
					icon.configure("relic", relic.icon_id, UIHelpers.get_relic_tier_color(relic.tier))
					art = icon
				"potion":
					var potion := DataRegistry.get_potion(str(item["potion_id"]))
					name_cn = potion.name_cn
					tip = UIHelpers.item_detail(potion.get_formatted_description(run.has_relic("sacred_bark")), potion.flavor_cn)
					var icon := IconDrawer.new()
					icon.configure("potion", potion.id, potion.color_primary, potion.color_secondary, false, 0, 1, potion.bottle_shape)
					art = icon
			var price := int(item["price"])
			var sold := bool(item["sold"])
			var possible := shelf != "potions" or (run.has_empty_potion_slot() and not run.has_relic("sozu"))
			var badge := "半价 · " if bool(item.get("on_sale", false)) else ""
			var label := name_cn + "\n" + ("已售出" if sold else "%s%d CR" % [badge, price])
			var btn := button(label, _buy.bind(shelf, index), row, possible and not sold and run.gold >= price)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.tooltip_text = tip
			if art != null:
				btn.add_child(art)
				if art is CardArtDrawer:
					art.anchor_right = 1.0
					art.offset_left = 4
					art.offset_right = -4
					art.offset_top = 3
					art.offset_bottom = 59
					btn.custom_minimum_size.y = 126
					btn.accessibility_name = btn.text
					btn.text = ""
					var caption := Label.new()
					caption.text = label
					caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
					caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
					caption.add_theme_font_size_override("font_size", 21)
					btn.add_child(caption)
					caption.anchor_right = 1
					caption.anchor_bottom = 1
					caption.offset_top = 59
				else:
					art.anchor_bottom = 1.0
					art.offset_left = 5
					art.offset_right = 55
				if sold:
					art.modulate = Color(0.5, 0.5, 0.5)
	var cost := int(inventory["purge_cost"])
	button("删牌服务　%d CR" % cost, _purge, body, bool(inventory["purge_available"]) and run.gold >= cost and not RunManager.get_removable_deck_cards().is_empty())
	if trading:
		var stock: Array = inventory["relics"]
		if not run.has_sapphire_key:
			for i: int in stock.size():
				if not bool(stock[i].get("sold", false)):
					var relic: RelicDef = DataRegistry.get_relic(str(stock[i]["relic_id"]))
					button("%s · 放弃购买%s" % [STS.get_key_name_cn(STS.KeyType.SAPPHIRE), relic.name_cn], _key_exchange.bind(i))
					break
		button("出售持有的遗物", _offer_relics, footer, not run.relics.is_empty() and not run.has_relic("ectoplasm"))
		button("返回柜台", _trade_page.bind("intro"), footer)
	button("离开黑市", finish_room, footer)

func _store_inventory() -> void:
	for key: String in ["class_cards", "colorless_cards"]:
		for item: Dictionary in inventory[key]:
			if item.has("card"):
				item["upgrade_level"] = (item["card"] as CardInstance).upgrade_level
				item.erase("card")
	run.current_room_data["shop"] = inventory
	RunManager.save_current_run()

func _buy(shelf: String, index: int) -> void:
	var item: Dictionary = inventory[shelf][index]
	var price := int(item["price"])
	if busy or bool(item["sold"]) or run.gold < price:
		return
	if shelf == "potions" and (not run.has_empty_potion_slot() or run.has_relic("sozu")):
		return
	busy = true
	RunManager.modify_gold(-price, true)
	match str(item["kind"]):
		"potion":
			RunManager.add_potion(str(item["potion_id"]))
		"relic":
			RunManager.add_relic(str(item["relic_id"]))
		"card":
			RunManager.add_card_to_deck(str(item["card_id"]), int(item.get("upgrade_level", 0)))
	ShopGenerator.restock_item(inventory, shelf, index, run)
	ShopGenerator.recalculate_prices(inventory, run)
	_store_inventory()
	await RunManager.resolve_pending_relic_choices()
	busy = false
	render()

func _purge() -> void:
	if busy:
		return
	busy = true
	var picked := await choose(RunManager.get_removable_deck_cards(), "remove", "删牌服务 · 选择一张牌", 1, true)
	var price := int(inventory["purge_cost"])
	if not picked.is_empty() and run.gold >= price and RunManager.remove_card_from_deck(picked[0], true):
		RunManager.modify_gold(-price, true)
		inventory["purge_available"] = false
		_store_inventory()
	busy = false
	render()

func _key_exchange(index: int) -> void:
	if busy or run.has_sapphire_key or not trading:
		return
	var stock: Array = inventory["relics"]
	if index < 0 or index >= stock.size() or bool(stock[index]["sold"]):
		return
	stock[index]["sold"] = true
	RunManager.grant_key(STS.KeyType.SAPPHIRE)
	_store_inventory()
	render()


func _trade_page(tab: String) -> void:
	if busy:
		return
	run.current_room_data["trade_page"] = tab
	RunManager.save_current_run()
	render()


func _offer_relics() -> void:
	if trading and not run.has_relic("ectoplasm"):
		_trade_page("sell")


func _render_counter(selling: bool) -> void:
	if selling:
		open_reading_page("事件·交易", {"text_cn": "你把要卖的东西放上绒布。柜员把回收价转向你，手指还压在小数点上。"}, {}, "shop")
		for id: String in run.relics:
			var relic: RelicDef = DataRegistry.get_relic(id)
			if relic != null:
				var offer := reader.add_option("出售" + relic.name_cn, "失去遗物 / 获得 %d CR" % int(BUYBACK[relic.tier]), _confirm_sale.bind(id))
				offer.tooltip_text = UIHelpers.item_detail(relic.description_cn, relic.flavor_cn)
		reader.add_option("返回柜台", "", _trade_page.bind("intro"))
	else:
		var page_data := {
			"text_cn": "你把手搁在铜皮柜台上。秤砣挂着计量局的铅封，价签用的是铅笔。柜员说，你也可以把身上的东西放上秤。",
			"voices": [{"speakerTag": "TONGUE", "text_cn": "他说的那声「请」，只出现在收货时。轮到你掏钱，听清他怎么念零头。"}],
		}
		open_reading_page("事件·交易", page_data, {}, "shop")
		reader.add_option("查看货架", "购买物资或删牌", _trade_page.bind("shelves"))
		var blocked_income := run.has_relic("ectoplasm")
		reader.add_option("出售持有的遗物", "查看回收价", _offer_relics, not run.relics.is_empty() and not blocked_income, "无法收取信用点" if blocked_income else "没有可出售的遗物")
		if not run.has_sapphire_key:
			var stock: Array = inventory["relics"]
			for index: int in stock.size():
				if not bool(stock[index].get("sold", false)):
					var relic: RelicDef = DataRegistry.get_relic(str(stock[index]["relic_id"]))
					reader.add_option(STS.get_key_name_cn(STS.KeyType.SAPPHIRE), "放弃购买%s / 获得许可" % relic.name_cn, _key_exchange.bind(index))
					break
		reader.add_option("离开黑市", "离开", finish_room)
	reader.finish_page()


func _confirm_sale(id: String) -> void:
	if not run.has_relic(id):
		return
	var relic: RelicDef = DataRegistry.get_relic(id)
	EventBus.modal_requested.emit("confirm", {
		"title": "出售%s" % relic.name_cn,
		"message": "%s\n回收价 %d CR。" % [relic.description_cn, int(BUYBACK[relic.tier])],
		"confirm_text": "出售", "on_confirm": _sell.bind(id),
	})


func _sell(id: String) -> void:
	if busy or not is_inside_tree() or not trading or run.has_relic("ectoplasm") or not run.has_relic(id):
		return
	var relic: RelicDef = DataRegistry.get_relic(id)
	if id == "circlet" and run.get_relic_counter(id) > 1:
		RunManager.increment_relic_counter(id, -1)
	elif not RunManager.remove_relic(id):
		return
	run.current_room_data["trade_page"] = "intro"
	RunManager.modify_gold(int(BUYBACK[relic.tier]))
	ShopGenerator.recalculate_prices(inventory, run)
	_store_inventory()
	render()
