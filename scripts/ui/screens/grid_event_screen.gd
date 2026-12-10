extends "res://scripts/ui/screens/room_screen.gd"

const Rules = preload("res://scripts/map/grid_event_rules.gd")
const Elements = preload("res://scripts/data/element_cards.gd")
const Wheel = preload("res://scripts/ui/screens/wager_wheel.gd")

const OPENINGS := {
	"experiment": {
		"text_cn": "你把腕口插进测流座。白漆上印着「自愿受试」，拔出方向的箭头却被手指磨没了。",
		"voices": [{"speakerTag": "TONGUE", "text_cn": "他们把报酬写在完成栏，把签名留在这一页。你知道哪页有复写纸。"}],
	},
	"wager": {
		"text_cn": "你拨了拨转盘。五个格槽宽窄一样，只有写着「损伤」的那一格在底下接了电线。",
		"voices": [{"speakerTag": "MOUTH", "text_cn": "再靠近点。装信用点的铁盒刚响过，里面还有。"}],
	},
	"reforge": {
		"text_cn": "你在模架边找到一张免单券。台钳上留着两道拇指印，工人把它们磨出来花的时间比这张券的有效期长。",
		"voices": [{"speakerTag": "HAND", "text_cn": "先把要改的那张夹稳。压头下去以前，你还能把手松开。"}],
	},
	"challenge": {
		"text_cn": "你跨到磅秤另一头，签下来的体重就是进场凭证。裁判把一份奖单压在桌角，另一份塞进了防弹玻璃后面。",
		"voices": [{"speakerTag": "FOOT", "text_cn": "白线到计时器共七步。先挑好往回走的那七步。"}],
	},
	"graft": {
		"text_cn": "你拉开保温抽屉，两个瓷盘同时起了雾。手术单上原本有一格写「供体姓名」，后来给价格腾了地方。",
		"voices": [{"speakerTag": "NOSE", "text_cn": "消毒水盖住了血腥味，盖不住那层温热的胶。东西刚送来。"}],
	},
}

var wheel: Wheel
var animate_spin: bool = false
var forge_preview: String = ""


func is_room() -> bool:
	return true


func render() -> void:
	var location: MapNodeData = run.get_map_node(run.current_node_pos)
	var subtype: String = location.event_subtype
	var room: Dictionary = run.current_room_data
	var view: Dictionary = OPENINGS.get(subtype, {}).duplicate(false)
	if room.has("grid_result"):
		view = {"text_cn": str(room["grid_result"])}
	elif subtype == "reforge" and room.has("forge_uid"):
		view = {"text_cn": "你合上台钳。压头悬在夹具上方，弹簧还能把它拉回去。"}
	open_reading_page(location.get_room_label(), view)
	if subtype == "wager":
		wheel = Wheel.new()
		reader.stage.add_child(wheel)
		wheel.reveal(int(room.get("wheel_index", -1)), animate_spin)
		animate_spin = false
	if room.has("grid_result"):
		reader.add_option("返回地图", "离开", finish_room)
	else:
		match subtype:
			"experiment":
				_render_experiment()
			"wager":
				_note("五个等大的奖格：60 CR、1 张稀有牌、1 件遗物、1 张思想钢印、损失 6 HP。")
				reader.add_option("支付 15 CR 转动", "支付 15 CR / 抽取一个奖格", _spin.bind(false), run.gold >= 15, "信用点不足")
				reader.add_option("支付 4 点生命转动", "失去 4 HP / 抽取一个奖格", _spin.bind(true), run.hp > 4, "支付后须保留至少 1 HP")
			"reforge":
				_render_reforge()
			"challenge":
				_note("战胜对手可获普通战利品。挑战失败时保留 1 HP。")
				for rule: String in Rules.CHALLENGE_TITLES:
					reader.add_option(Rules.CHALLENGE_TITLES[rule], "进入战斗 / 达成条款额外获得 1 件稀有遗物", _start_challenge.bind(rule))
			"graft":
				_note("变异骨刺是 0 费攻击。打出时失去 2 HP，造成 14 点伤害并触发冲击。共生骨甲在战斗开始时给予 5 层多层护甲，首回合少抽 1 张牌。")
				reader.add_option("接受嫁接 · 植入骨刺", "最大生命 −6 / 加入变异骨刺", _graft.bind(false), run.max_hp > 6, "最大生命不足")
				var has_carapace := run.has_relic("graft_carapace")
				reader.add_option("接受嫁接 · 植入骨甲", "最大生命 −6 / 获得共生骨甲", _graft.bind(true), run.max_hp > 6 and not has_carapace, "已持有共生骨甲" if has_carapace else "最大生命不足")
		reader.add_option("离开事件", "离开", finish_room)
	reader.finish_page()


func _note(text: String) -> void:
	paragraph(text, reader.choices, NarrativeReader.TEXT)


func _available() -> bool:
	return is_inside_tree() and not busy and not run.room_completed and not run.current_room_data.has("grid_result")


func _result(message: String) -> void:
	run.current_room_data["grid_result"] = message
	RunManager.save_current_run()
	busy = false
	render()


func _render_experiment() -> void:
	if run.flags.has("grid_experiment"):
		_note("你的上一份协议还在执行。完成后才能签下一份。")
		return
	var reward: String = "赢下 %d 场战斗后获得 1 件稀有遗物" % Rules.EXPERIMENT_FIGHTS
	reader.add_option("抽牌抑制 · 在表格上签字", "每回合少抽 1 张 / " + reward, _accept_experiment.bind("draw"))
	reader.add_option("能量限流 · 在表格上签字", "每回合少 1 点能量 / " + reward, _accept_experiment.bind("energy"))


func _accept_experiment(rule: String) -> void:
	if _available() and Rules.start_experiment(run, rule):
		_result("已签署%s。还需赢得 %d 场战斗。" % [Rules.EXPERIMENT_TITLES[rule], Rules.EXPERIMENT_FIGHTS])


func _spin(pay_hp: bool) -> void:
	if not _available() or (run.hp <= 4 if pay_hp else run.gold < 15):
		return
	busy = true
	if pay_hp:
		RunManager.damage_player_outside_combat(4, "转盘")
	else:
		RunManager.modify_gold(-15)
	var index: int = run.rng.event.randi_range(0, Wheel.SEGMENTS.size() - 1)
	run.current_room_data["wheel_index"] = index
	animate_spin = true
	var result: String
	match index:
		0:
			var before: int = run.gold
			RunManager.modify_gold(60)
			result = "转盘停在信用点。实际获得 %d CR。" % (run.gold - before)
		1:
			var rare: CardDef = run.rng.event.pick(DataRegistry.get_reward_card_pool(run.character_class, STS.CardRarity.RARE, run.uses_chassis_cards(), run.uses_runner_cards())) as CardDef
			var prize: CardInstance = RunManager.add_card_to_deck(rare.id)
			result = "获得%s。" % prize.get_display_name()
		2:
			var id: String = RewardGenerator.roll_relic(run)
			RunManager.add_relic(id)
			result = "获得%s。" % DataRegistry.get_relic(id).name_cn
		3:
			var curse: CardInstance = RunManager.add_card_to_deck("injury")
			result = "牌组加入%s。" % curse.get_display_name() if curse else "遗物抵消了思想钢印。"
		_:
			var lost: int = RunManager.damage_player_outside_combat(6, "赌注转盘", true)
			if not RunManager.is_run_active:
				return
			result = "转盘停在损伤。损失 %d 点生命。" % lost
	_result(result)


func _render_reforge() -> void:
	var card: CardInstance = run.get_card_by_uid(int(run.current_room_data.get("forge_uid", -1)))
	if card == null:
		reader.add_option("选择要重铸的牌", "免费改造 1 张牌 / 预览后确认", _pick_card, not _forge_cards().is_empty(), "没有可重铸的牌")
		return
	if not forge_preview.is_empty():
		_compare_forge(card)
		return
	var current: String = card.get_element()
	var current_name: String = str(Elements.ELEMENTS[current]["keyword"]) if Elements.ELEMENTS.has(current) else "无元素"
	_note("%s · 当前关键词「%s」" % [card.get_display_name(), current_name])
	for id: String in Elements.ELEMENTS:
		if id != current:
			var element: Dictionary = Elements.ELEMENTS[id]
			var option: Button = reader.add_option("改为%s" % element["name"], "预览关键词「%s」" % element["keyword"], _preview_forge.bind(id))
			option.tooltip_text = str(element["description"])
	var replacement: String = str(run.current_room_data.get("forge_offers", {}).get(str(card.uid), ""))
	if not replacement.is_empty():
		var other: CardDef = DataRegistry.get_card(replacement)
		var swap: Button = reader.add_option("同类替换", "预览 %s → %s" % [card.get_display_name(), other.name_cn], _preview_forge.bind("swap"))
		swap.tooltip_text = UIHelpers.item_detail(UIHelpers.strip_bbcode(other.format_description(0)), other.flavor_cn)
	reader.add_option("重选卡牌", "", _pick_card)


func _preview_forge(choice: String) -> void:
	forge_preview = choice
	render()


func _compare_forge(original: CardInstance) -> void:
	var proposed: CardInstance
	var apply: Callable
	if forge_preview == "swap":
		var id: String = str(run.current_room_data["forge_offers"][str(original.uid)])
		var upgraded: bool = RewardGenerator.should_egg_upgrade(run, DataRegistry.get_card(id))
		proposed = DataRegistry.create_card_instance(id, 1 if upgraded else 0)
		apply = _swap_card.bind(original.uid, id)
	else:
		proposed = original.duplicate_for_combat()
		proposed.element_override = forge_preview
		apply = _change_element.bind(original.uid, forge_preview)
	var cards := HBoxContainer.new()
	reader.stage.add_child(cards)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 40)
	for card: CardInstance in [original, proposed]:
		var column := VBoxContainer.new()
		cards.add_child(column)
		var title: Label = paragraph("改造前" if card == original else "改造后", column)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var view := CardView.new()
		column.add_child(view)
		view.interactive = false
		view.setup(card)
	reader.add_option("确认重铸", "改造 1 张牌", apply)
	reader.add_option("返回选项", "", _preview_forge.bind(""))


func _forge_cards() -> Array[CardInstance]:
	var pool: Array[CardInstance] = []
	for card: CardInstance in run.master_deck:
		if Elements.can_reforge(card):
			pool.append(card)
	return pool


func _pick_card() -> void:
	if not _available():
		return
	busy = true
	var selected: Array = await choose(_forge_cards(), "option", "选择要重铸的牌", 1, true)
	busy = false
	if selected.is_empty() or not is_inside_tree():
		return
	var card: CardInstance = selected[0] as CardInstance
	if card == null or not run.master_deck.has(card):
		return
	run.current_room_data["forge_uid"] = card.uid
	var offers: Dictionary = run.current_room_data.get("forge_offers", {})
	if not offers.has(str(card.uid)):
		var candidates: Array[CardDef] = []
		if RunManager.can_remove_card(card):
			for def: CardDef in DataRegistry.get_cards_filtered(card.get_def().color, -1, card.get_def().type, true):
				var is_shared: bool = def.has_tag("shared_element")
				var in_edition: bool = def.prototype_pool if def.color != STS.CardColor.COLORLESS else is_shared
				if def.id != card.def_id and (is_shared or (in_edition == run.uses_chassis_cards() and def.has_tag("runner_v2") == run.uses_runner_cards())):
					candidates.append(def)
		offers[str(card.uid)] = "" if candidates.is_empty() else (run.rng.event.pick(candidates) as CardDef).id
		run.current_room_data["forge_offers"] = offers
	RunManager.save_current_run()
	render()


func _change_element(uid: int, id: String) -> void:
	var card: CardInstance = run.get_card_by_uid(uid)
	if not _available() or card == null or not Elements.can_reforge(card) or not Elements.ELEMENTS.has(id) or card.get_element() == id:
		return
	card.element_override = id
	EventBus.deck_changed.emit()
	_result("%s 获得关键词「%s」。" % [card.get_display_name(), Elements.ELEMENTS[id]["keyword"]])


func _swap_card(uid: int, id: String) -> void:
	var card: CardInstance = run.get_card_by_uid(uid)
	var def: CardDef = DataRegistry.get_card(id)
	if not _available() or card == null or def == null or def.type != card.get_def().type:
		return
	if run.current_room_data.get("forge_offers", {}).get(str(uid), "") != id or not RunManager.remove_card_from_deck(card):
		return
	var replacement: CardInstance = RunManager.add_card_to_deck(id)
	_result("%s 已替换为%s。" % [card.get_display_name(), replacement.get_display_name()])


func _start_challenge(rule: String) -> void:
	if not _available() or not Rules.CHALLENGE_TITLES.has(rule):
		return
	busy = true
	route("combat", {"grid_challenge": rule, "event_combat": true})


func _graft(carapace: bool) -> void:
	if not _available() or run.max_hp <= 6 or (carapace and run.has_relic("graft_carapace")):
		return
	RunManager.decrease_max_hp(6)
	if carapace:
		RunManager.add_relic("graft_carapace")
		_result("嫁接完成。获得共生骨甲。")
	else:
		var mutation: CardInstance = RunManager.add_card_to_deck("graft_spine")
		_result("嫁接完成。%s 已加入牌组。" % mutation.get_display_name())
