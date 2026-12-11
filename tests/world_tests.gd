extends Node
## Integrity and behavioral tests for multi-page events and the Neow blessing pools.

var problems: Array[String] = []

func noticeboard() -> bool:
	var event := DataRegistry.get_event("wage_noticeboard")
	if event == null:
		problems.append("找不到欠薪公告栏")
		return false
	var player_relics: Array[String] = []
	var seen: Array[String] = []
	for floor_id: int in [1, 2]:
		var pool := DataRegistry.get_eligible_events(1, 3, 99, 0.9, player_relics, seen, false, true, floor_id)
		if pool.has(event) != (floor_id == 1):
			problems.append("公告栏的资格应取决于楼层，而非累计房间数")
	seen.append(event.id)
	if DataRegistry.get_eligible_events(1, 3, 99, 0.9, player_relics, seen, false, true, 1).has(event):
		problems.append("同一行动可重复抽到公告栏")
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	var preview: GDScript = load("res://preview/wage_noticeboard.gd")
	var endings: Array[String] = ["drawer", "poster", "silence"]
	for index: int in endings.size():
		preview.open_notice(main)
		await get_tree().process_frame
		var run := RunManager.run
		if run.current_room_type != STS.RoomType.EVENT or run.get_story_floor() != 1:
			problems.append("演示入口应位于 F01 的事件房间")
		var hp := run.hp
		var cap := run.max_hp
		var gold := run.gold
		var count := run.master_deck.size()
		var screen: Control = main.get("screen")
		var choice: Button = screen.find_child("Choice%d" % (index + 1), true, false)
		if choice == null:
			problems.append("未显示第 %d 个公告栏选项" % (index + 1))
			break
		if index == 0:
			var column: Control = screen.find_child("ReadingColumn", true, false)
			if column == null or column.size.x < screen.size.x * 0.34 or column.size.x > screen.size.x * 0.38:
				problems.append("公告栏阅读宽度应在 34% 至 38% 之间")
			var radio: Label = screen.find_child("Voice_SISYPHUS", true, false)
			if radio == null or radio.get_theme_color("font_color") != Color("#d2ff3c"):
				problems.append("西西弗斯的通讯声道缺少信号绿色标")
		if not choice.text.begins_with("%d." % (index + 1)) or not choice.text.ends_with("]"):
			problems.append("带结算的动作须显示编号与后果 " + endings[index])
		choice.pressed.emit()
		main.call("show_screen", "main_menu")
		main.get("screen").continue_pressed.emit()
		run = RunManager.run
		if run.current_room_data.get("event_page") != endings[index]:
			problems.append("读档未恢复已选的事件结果 " + endings[index])
		var notice: Control = main.get("screen").find_child("PostedNotice", true, false)
		if notice == null or notice.visible != (index != 1):
			problems.append("重开房间时墙上的通告状态错误 " + endings[index])
		var imprints := run.master_deck.filter(func(card: CardInstance) -> bool: return card.def_id == "normality")
		if run.gold != gold + (45 if index == 0 else 0) or imprints.size() != int(index == 0) or run.master_deck.size() != count + imprints.size():
			problems.append("信用点或欠薪怠工结算错误 " + endings[index])
		if run.max_hp != cap + (4 if index == 1 else 0) or run.hp != hp + (8 if index == 2 else 0):
			problems.append("生命或上限结算错误 " + endings[index])
		var leave: Button = main.get("screen").find_child("Choice1", true, false)
		if leave == null:
			problems.append("事件结果页缺少出口 " + endings[index])
			break
		leave.pressed.emit()
		if main.get("screen_name") != "map" or not run.room_completed or run.get_available_next_nodes().is_empty():
			problems.append("离开公告栏后未回到可选择下一间的地图 " + endings[index])
	main.free()
	return problems.is_empty()

func f00_supplies() -> bool:
	var game: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	var choose: Callable = func(request: Dictionary) -> void:
		if request.action_type == "discover":
			if request.cards.size() != 3 or request.min_select != 1 or request.max_select != 1 or request.can_cancel:
				problems.append("稀有配给须从三张牌中选一张")
			for card: CardInstance in request.cards:
				if card.get_def().rarity != STS.CardRarity.RARE:
					problems.append("配给机匣混入非稀有卡")
		EventBus.card_choice_resolved.emit.call_deferred(request.request_id, request.cards.slice(0, int(request.min_select)))
	EventBus.card_choice_requested.connect(choose)
	for index: int in 4:
		game.call("_embark", STS.CharacterClass.IRONCLAD, 0, "F00RADIO")
		var run := RunManager.run
		var page: Control = game.get("screen")
		if run.get_story_floor() != 0 or page.find_child("Voice_SISYPHUS", true, false) == null:
			problems.append("F00 未接通西西弗斯")
			break
		var plan: Control = page.find_child("HideoutPlan", true, false)
		if plan == null:
			problems.append("工作台缺少藏身处设备位置图")
			break
		var labels := plan.find_children("*", "Label", true, false).map(func(node: Node) -> String: return (node as Label).text)
		for landmark: String in ["中央电梯井", "工作台", "老式军用无线电", "防爆门", "锁闭"]:
			if not labels.has(landmark):
				problems.append("藏身处缺少地标 " + landmark)
		var kit: Button = page.find_child("Choice1", true, false)
		if kit == null:
			problems.append("普通开局缺少工作台流派选项")
			break
		kit.pressed.emit()
		var offers: Array = run.current_room_data.get("blessings", [])
		if offers.size() != 4 or not run.flags.has("card_style"):
			problems.append("装备后未出现四张配给单")
			break
		var copy := NeowData.opening_contract()
		if page.get("heading").text != "滋滋作响的听筒" or page.find_child("Voice_EAR", true, false) == null:
			problems.append("前传开局须显示听筒标题及【耳】的气泡声")
		if offers != copy.choices:
			problems.append("实机开局与 F00 预览契约不符")
		if index == 0:
			var cursor := run.rng.neow.to_dict()
			game.call("show_screen", "main_menu")
			game.call("_continue_game")
			run = RunManager.run
			page = game.get("screen")
			if run.current_room_data.blessings != JSON.parse_string(JSON.stringify(offers)) or run.rng.neow.to_dict() != cursor:
				problems.append("定稿配给读档时发生重掷")
		var button: Button = page.find_child("Choice%d" % (index + 1), true, false)
		var outcomes := ["选 1 张稀有卡", "获得 100 CR", "替换初始遗物", "最大生命 +7"]
		if button == null or not button.text.ends_with("[%s]" % outcomes[index]):
			problems.append("配给选项或结算标注缺失")
			break
		var cards := run.master_deck.size()
		var hp := run.hp
		var max_hp := run.max_hp
		var gold := run.gold
		button.pressed.emit()
		for frame: int in 12:
			if run.room_completed:
				break
			await get_tree().process_frame
		if game.get("screen_name") != "region_map" or run.get_story_floor() != 1 or not run.room_completed:
			problems.append("领取配给后未进入 F01 入口地图")
			break
		var correct: bool
		match index:
			0: correct = run.master_deck.size() == cards + 1 and run.master_deck.back().get_def().rarity == STS.CardRarity.RARE
			1: correct = run.gold == gold + 100
			2: correct = not run.relics.has(STS.get_starting_relic_id(run.character_class)) and run.relics.size() == 1 and DataRegistry.get_relic(run.relics[0]).tier == STS.RelicTier.BOSS
			3: correct = run.max_hp == max_hp + 7 and run.hp == hp + 7
		var saved := SaveManager.load_run()
		if not correct or saved == null or not saved.room_completed or saved.neow_bonus != run.neow_bonus:
			problems.append("配给 %d 的效果或结算存档错误" % (index + 1))
	# Restore actual legacy snapshots with both possible offer counts. Neither can reroll.
	for count: int in [2, 4]:
		game.call("_embark", STS.CharacterClass.IRONCLAD, 0, "F00LEGACY")
		game.get("screen").call("_choose_style", "combo")
		var run := RunManager.run
		var old := NeowData.generate_blessings(run.character_class, run.max_hp, run.hp, run.rng.neow).slice(0, count)
		var cursor := run.rng.neow.to_dict()
		run.current_room_data.erase("event_id")
		run.current_room_data.blessings = old.duplicate(true)
		RunManager.save_current_run()
		game.call("show_screen", "main_menu")
		game.call("_continue_game")
		run = RunManager.run
		var restored: Array = run.current_room_data.blessings
		if restored.size() != 4 or restored.slice(0, count) != JSON.parse_string(JSON.stringify(old)) or run.rng.neow.to_dict() != cursor:
			problems.append("旧 %d 项配给读档时发生重掷" % count)
	EventBus.card_choice_requested.disconnect(choose)
	game.free()
	return problems.is_empty()


func run_cases() -> bool:
	problems.clear()
	var registry: Node = get_node("/root/DataRegistry")
	var events: Dictionary = registry.events
	if events.size() < 47:
		problems.append("事件表缺少已定义的 47 个事件")
	for event: EventDef in events.values():
		_check_event(event, registry)
	if registry.neow_options.size() < 27:
		problems.append("涅奥选项池不完整")
	for option: Dictionary in registry.neow_options.values():
		_check_effects(str(option["id"]), option.get("effects", []), registry)
	for index in STS.CharacterClass.size():
		var run_seed := "BLESS%d" % index
		var hp := STS.get_starting_max_hp(index, 0)
		var a := NeowData.generate_blessings(index, hp, hp, RunRngSuite.new(run_seed).neow)
		var b := NeowData.generate_blessings(index, hp, hp, RunRngSuite.new(run_seed).neow)
		if a.size() != 4 or a != b:
			problems.append("相同种子的涅奥祝福没有生成相同的四选一")
		for opt: Dictionary in a:
			_check_effects(str(opt["id"]), opt["effects"], registry)
			for effect: Dictionary in opt["effects"]:
				if str(effect.get("amount", "")).contains("{"):
					problems.append("涅奥祝福的生命值未解析 " + str(opt["id"]))
		var reduced := NeowData.generate_blessings(index, hp, hp, RunRngSuite.new(run_seed).neow, false)
		if reduced.size() != 4:
			problems.append("首次进入 F00 也应有四项无线电配给")
	_check_room_effects()
	await _check_relic_pickups()
	return problems.is_empty()

func _check_event(event: EventDef, registry: Node) -> void:
	if not event.pages.has(event.start_page):
		problems.append("事件缺少起始页 " + event.id)
	for page_id: String in event.pages:
		var page: Dictionary = event.pages[page_id]
		var source := "%s/%s" % [event.id, page_id]
		if str(page.get("text_cn", "")).is_empty() or (page.get("options", []) as Array).is_empty():
			problems.append("缺少事件文本或选项 " + source)
		for option: Dictionary in page.get("options", []):
			var next_page := str(option.get("next_page", "leave"))
			if not next_page in ["leave", ""] and not event.pages.has(next_page):
				problems.append("无效的事件跳转 %s -> %s" % [source, next_page])
			_check_effects(source, option.get("effects", []), registry)

func _check_effects(source: String, effects: Array, registry: Node) -> void:
	for effect: Dictionary in effects:
		for field: String in ["card_id", "relic_id", "potion_id", "encounter_id"]:
			if effect.has(field):
				_check_reference(field, str(effect[field]), registry, source)
		if effect.has("post_page") and not registry.get_event(source.get_slice("/", 0)).pages.has(effect["post_page"]):
			problems.append("战斗后事件页缺失 " + source)
		var params: Dictionary = effect.get("params", {})
		if params.has("encounter_id"):
			_check_reference("encounter_id", str(params["encounter_id"]), registry, source)
		for id: String in params.get("encounter_pool", []):
			_check_reference("encounter_id", id, registry, source)
		for id: String in params.get("pool", []):
			_check_reference("relic_id", id, registry, source)
		if params.has("card_id"):
			_check_reference("card_id", str(params["card_id"]), registry, source)

func _check_reference(field: String, id: String, registry: Node, source: String) -> void:
	var table_key := str({"card_id":"cards", "relic_id":"relics", "potion_id":"potions", "encounter_id":"encounters"}[field])
	var table: Dictionary = registry.get(table_key)
	if not table.has(id):
		problems.append("%s 引用了缺失的 %s %s" % [source, field, id])

func _check_room_effects() -> void:
	var manager: Node = get_node("/root/RunManager")
	var old_run: RunState = manager.run
	var old_active: bool = manager.is_run_active
	var run := RunState.new()
	run.rng = RunRngSuite.new("EVENTEFFECTS")
	run.hp = 60
	run.max_hp = 80
	run.gold = 100
	run.ascension = 15
	manager.run = run
	manager.is_run_active = true
	var event_script: Script = load("res://scripts/ui/screens/event_effects.gd")
	var room: Control = event_script.new()
	room.run = run
	var registry: Node = get_node("/root/DataRegistry")
	var light: EventDef = registry.get_event("shining_light")
	var enter: Dictionary = light.pages["intro"]["options"][0]
	if room.eligible(enter):
		problems.append("空牌组仍可选择耀眼之光的升级选项")
	manager.add_card_to_deck("strike_r")
	manager.add_card_to_deck("bash")
	if not room.eligible(enter):
		problems.append("已拥有可升级牌，耀眼之光升级选项仍不可用")
	room.heading = Label.new()
	room.add_child(room.heading)
	room.apply_option(enter)
	if run.hp != 36 or not run.master_deck.all(func(c: CardInstance) -> bool: return c.is_upgraded()):
		problems.append("进阶 15 耀眼之光未扣除 30% 最大生命或未升级两张牌")
	var fish: EventDef = registry.get_event("big_fish")
	room.apply_option(fish.pages["intro"]["options"][1])
	if run.max_hp != 85 or run.hp != 41:
		problems.append("大鱼甜甜圈未同步提高生命与上限")
	room.free()
	# An inactive test run still exercises the real JSON contract without writing a save.
	manager.is_run_active = false
	_check_saved_shop(manager)
	manager.run = old_run
	manager.is_run_active = old_active

func _check_saved_shop(manager: Node) -> void:
	var run: RunState = manager.run
	run.gold = 1000
	run.current_room_data.clear()
	var shop_script: Script = load("res://scripts/ui/screens/shop_screen.gd")
	var shop: Control = shop_script.new()
	add_child(shop)
	var price := int(shop.inventory["class_cards"][0]["price"])
	var deck_size := run.master_deck.size()
	shop._buy("class_cards", 0)
	if run.gold != 1000 - price or run.master_deck.size() != deck_size + 1:
		problems.append("商店购买未同步结算金币和牌组")
	shop.free()
	var json: String = JSON.stringify(run.to_dict())
	var loaded: RunState = RunState.from_dict(JSON.parse_string(json))
	manager.run = loaded
	var expected_rng: Dictionary = loaded.rng.merchant.to_dict()
	var reopened: Control = shop_script.new()
	add_child(reopened)
	reopened._buy("class_cards", 0)
	if not reopened.inventory["class_cards"][0]["sold"] or loaded.rng.merchant.to_dict() != expected_rng:
		problems.append("读档后商店商品重掷或恢复了已出售商品")
	if loaded.master_deck.size() != deck_size + 1 or loaded.gold != 1000 - price:
		problems.append("已售出的卡牌可重复购买")
	reopened.free()

func _check_relic_pickups() -> void:
	var manager: Node = get_node("/root/RunManager")
	var saver: Node = get_node("/root/SaveManager")
	var previous: RunState = manager.run
	var previous_active: bool = manager.is_run_active
	var previous_save: String = saver.save_path
	saver.save_path = OS.get_temp_dir().path_join("sljt-relic-%d.json" % Time.get_ticks_usec())
	var run := RunState.new()
	run.rng = RunRngSuite.new("BOTTLES")
	run.seed_str = run.rng.seed_str
	manager.run = run
	manager.is_run_active = true
	for card_id: String in STS.get_starting_deck_ids(STS.CharacterClass.IRONCLAD, 0):
		manager.add_card_to_deck(card_id)
	var initial_size := run.master_deck.size()
	var initial_gold := run.gold
	for id: String in ["bottled_flame", "astrolabe", "empty_cage", "dollys_mirror", "tiny_house", "orrery", "cauldron"]:
		manager.add_relic(id)
	manager.save_current_run()
	var loaded: RunState = saver.load_run()
	if loaded == null:
		problems.append("无法读取包含遗物待选项的存档")
	else:
		manager.run = loaded
		EventBus.card_choice_requested.connect(_pick_relic_cards)
		await manager.resolve_pending_relic_choices()
		EventBus.card_choice_requested.disconnect(_pick_relic_cards)
		if loaded.flags.has("relic_pickup_choices"):
			problems.append("遗物选择结算后仍有待处理动作")
		var bottled := loaded.master_deck.filter(func(c: CardInstance) -> bool: return c.bottled_type == "flame")
		if bottled.size() != 1 or manager.can_remove_card(bottled[0]):
			problems.append("瓶装卡牌未被标记或可被星盘、空鸟笼移除")
		if loaded.master_deck.size() != initial_size + 5 or loaded.gold != initial_gold + 50:
			problems.append("读档后的星盘、空鸟笼、镜子、小屋或太阳系仪数量错误")
		if loaded.get_potion_count() != loaded.potion_slots:
			problems.append("大锅未提供药水选择")
		var before := loaded.relics.size()
		manager.add_relic("calling_bell")
		if loaded.relics.size() != before + 4:
			problems.append("召唤铃没有提供三个额外遗物")
		await _check_boss_chest_resume(manager, saver)
	saver.delete_save()
	saver.save_path = previous_save
	manager.run = previous
	manager.is_run_active = previous_active

func _pick_relic_cards(request: Dictionary) -> void:
	var id := str(request["request_id"])
	if id.begins_with("pickup_"):
		var selected: Array = (request["cards"] as Array).slice(0, int(request["max_select"]))
		EventBus.card_choice_resolved.emit.call_deferred(id, selected)

func _check_boss_chest_resume(manager: Node, saver: Node) -> void:
	# Resume the exact checkpoint saved after claiming a boss relic and before
	# selecting the cards. The pending claim must finish before act two begins.
	var run := RunState.new()
	run.rng = RunRngSuite.new("BOSSCHEST")
	run.seed_str = run.rng.seed_str
	manager.run = run
	for card_id: String in STS.get_starting_deck_ids(0, 0):
		manager.add_card_to_deck(card_id)
	var start_size := run.master_deck.size()
	manager.add_relic("empty_cage")
	run.current_room_data = {"boss_relic_pending":true, "boss_relic_chosen":"empty_cage"}
	manager.save_current_run()
	manager.run = saver.load_run()
	var screen_script: Script = load("res://scripts/ui/screens/boss_reward_screen.gd")
	var screen: Control = screen_script.new()
	EventBus.card_choice_requested.connect(_pick_relic_cards)
	add_child(screen)
	if manager.run.act != 1:
		problems.append("Boss 遗物牌组选择前已提前跨幕")
	var navigation: Array = await EventBus.screen_change_requested
	if navigation[0] != "map" or manager.run.act != 2 or manager.run.master_deck.size() != start_size - 2:
		problems.append("Boss 宝箱断点恢复后未完成选牌并跨幕")
	if manager.run.relics.count("empty_cage") != 1:
		problems.append("续局重复授予了 Boss 遗物")
	EventBus.card_choice_requested.disconnect(_pick_relic_cards)
	remove_child(screen)
	screen.queue_free()
