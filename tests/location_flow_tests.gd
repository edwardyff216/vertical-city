extends Node

const Locations = preload("res://scripts/data/tower_locations.gd")

var problems: Array[String] = []


func san_identity() -> bool:
	for role: int in [STS.CharacterClass.IRONCLAD, STS.CharacterClass.DEFECT, STS.CharacterClass.SILENT]:
		var baseline: int = {STS.CharacterClass.IRONCLAD: 0, STS.CharacterClass.DEFECT: 40, STS.CharacterClass.SILENT: 100}[role]
		var run: RunState = RunManager.start_new_run(role, 0, "SAN-TEST", false)
		check(run.san == baseline, "按身份初始化 SAN")
		var source: Dictionary = run.to_dict()
		source.erase("san")
		var migrated: RunState = RunState.from_dict(source)
		check(migrated.san == baseline, "旧档按角色计算 SAN 起点")
		run.san = baseline - 20 if baseline >= 20 else 10
		var restored: RunState = RunState.from_dict(run.to_dict())
		check(restored.character_class == role and restored.master_deck[0].def_id == run.master_deck[0].def_id,
			"认知变化保持角色和卡牌 ID")
		check(restored.san == run.san, "存档保留 SAN 变化")
	return true


func persistent_locations() -> bool:
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	var run: RunState = RunManager.start_new_run(STS.CharacterClass.IRONCLAD, 0, "LOCATION-TEST", false)
	run.room_completed = true
	main.call("show_screen", "map")
	if not press(main, "Landing") or not press(main, "Speak"):
		return false
	main.call("show_screen", "main_menu")
	main.get("screen").continue_pressed.emit()
	run = RunManager.run
	check(main.get("screen_name") == "location" and run.location_record("f01_landing").get("spoken", false),
		"继续行动恢复已打开地点及交谈")
	if not press(main, "LeaveDialogue") or not press(main, "LeaveLocation") or not press(main, "Landing"):
		return false
	check(run.location_record("f01_landing").get("left", false) and run.current_node_pos == Vector2i(-1, -1) and run.floor_num == 0,
		"回访保留对话，且不增加推进次数")
	return press(main, "LeaveLocation")


func regional_travel() -> bool:
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	main.call("_embark", STS.CharacterClass.IRONCLAD, 0, "REGION-TEST")
	var run: RunState = RunManager.run
	EventBus.map_opened.emit(false)
	check(main.get("map_preview").get_script().resource_path.ends_with("/map_screen.gd"),
		"配给完成前，地图仍显示 F00 藏身处")
	EventBus.map_closed.emit()
	run.room_completed = true
	main.call("show_screen", "map")
	check(main.get("screen_name") == "region_map", "新行动从区域图选择目的地")
	var gate: Button = main.get("screen").find_child("Destination_f01_inner_gate", true, false)
	check(gate != null and gate.disabled, "锁定入口可查，暂不能旅行")
	EventBus.location_travel_requested.emit("f01_inner_gate")
	check(not run.travel.has("destination"), "输入信号也无法绕过旅行条件")
	if not press(main, "Destination_f01_landing"):
		return false
	check(main.get("screen_name") == "location" and not run.travel.has("destination"),
		"当前位置直接重入，存档不会留下待抵达目的地")
	if not press(main, "Speak"):
		return false
	await escape()
	check(main.get("screen_name") == "location" and run.location_record("f01_landing").speaker == "",
		"Escape 先结束交谈并留在场景")
	await escape()
	check(main.get("screen_name") == "region_map" and run.floor_num == 0 and run.visited_nodes.is_empty(),
		"再次 Escape 返回区域图，重入没有推进格点")
	if not press(main, "Destination_f01_tool_bay"):
		return false
	check(run.travel.get("destination") == "f01_tool_bay", "先提交待抵达目的地")
	var route: Dictionary = run.travel.route.duplicate(true)
	check(route.stage == "outbound" and route.outbound.back() == route.onward.front(), "中断前后共享同一个道岔点")
	# Regional saves made by the previous build had a destination without a route.
	run.travel.erase("route")
	RunManager.save_current_run()
	main.call("show_screen", "main_menu")
	main.get("screen").continue_pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	run = RunManager.run
	check(main.get("screen_name") == "travel_stop" and run.travel.get("position") == "f01_landing",
		"行程中断保留起点和目的地")
	main.call("show_screen", "main_menu")
	main.get("screen").continue_pressed.emit()
	run = RunManager.run
	check(main.get("screen_name") == "travel_stop" and run.travel.get("destination") == "f01_tool_bay",
		"读档恢复途中停留，目的地点保持不变")
	check(run.travel.route.stage == "interrupted" and run.travel.route.outbound == route.outbound,
		"读档保留已走过的路线和中断阶段")
	EventBus.map_opened.emit(false)
	var map_layer: Control = main.get_node("MapOverlayLayer")
	var hud: Control = main.get_node("TopBarLayer")
	var modal: Control = main.get_node("ModalLayer")
	check(main.get("map_preview") != null and map_layer.get_index() < hud.get_index() and hud.get_index() < modal.get_index(),
		"路遇地图显示在顶栏之下，设置弹窗在顶栏之上")
	EventBus.map_closed.emit()
	if not press(main, "ResumeTravel"):
		return false
	await get_tree().process_frame
	check(main.get("screen_name") == "location" and run.travel.position == "f01_tool_bay", "读档完成同一趟旅行")
	check(not run.travel.has("destination") and run.floor_num == 0 and run.visited_nodes.is_empty(),
		"普通地点旅行不改变房间进度")
	if not press(main, "Speak") or not press(main, "LeaveDialogue") or not press(main, "LeaveLocation") or not press(main, "Destination_f01_landing"):
		return false
	await get_tree().process_frame
	if not press(main, "Speak") or not press(main, "LeaveDialogue") or not press(main, "NPC_line_hand"):
		return false
	main.call("show_screen", "main_menu")
	main.get("screen").continue_pressed.emit()
	run = RunManager.run
	var landing: Dictionary = run.location_record("f01_landing")
	check(landing.get("speaker", "") == "line_hand" and landing.get("talked", {}).size() == 2,
		"同一地点多个角色独立保存，恢复选中的交谈者")
	if not press(main, "LeaveDialogue") or not press(main, "LeaveLocation") or not press(main, "Destination_f01_tool_bay"):
		return false
	await get_tree().process_frame
	check(run.location_record("f01_tool_bay").get("talked", {}).has("tool_keeper") and run.floor_num == 0,
		"可直接返回任意已开放地点，保持人物记录")
	if not press(main, "LeaveLocation") or not press(main, "Destination_f01_patrol"):
		return false
	await get_tree().process_frame
	if not press(main, "Speak") or not press(main, "NextDialogue"):
		return false
	main.call("show_screen", "main_menu")
	main.get("screen").continue_pressed.emit()
	run = RunManager.run
	check(run.location_record("f01_patrol").get("dialogue_page") == 1, "选择之前的读档保留当前台词")
	if not press(main, "EnterEncounter") or not press(main, "DialogueEvidence"):
		return false
	check((main.get("controller") as CombatController).end_turn(), "结束交涉第一回合")
	await get_tree().process_frame
	if not press(main, "DialogueDemand") or not press(main, "ClaimGold"):
		return false
	await get_tree().process_frame
	if not press(main, "Destination_f01_inner_gate"):
		return false
	await get_tree().process_frame
	if not press(main, "Speak") or not press(main, "EnterInside"):
		return false
	var previous_level: int = run.floor_num
	var previous_coord: Vector2i = run.current_node_pos
	var balance: int = run.gold
	check(main.get("screen_name") == "map" and main.get("screen").find_child("Landing", true, false) == null,
		"内通道读取旧的探索线路，没有直达外站的按钮")
	EventBus.location_selected.emit("f01_landing")
	check(main.get("screen_name") == "map" and run.travel.inside, "拒绝绕过区域图的旧地点事件")
	if not press(main, "ReturnRegion"):
		return false
	check(main.get("screen_name") == "region_map" and run.travel.position == "f01_inner_gate",
		"离开内通道回到对应的区域地点")
	check(run.floor_num == previous_level and run.current_node_pos == previous_coord and run.gold == balance,
		"进出内通道保留格点进度和已领奖励")
	return true


func escape() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ESCAPE
		event.pressed = pressed
		get_tree().root.push_input(event, true)
	await get_tree().process_frame


func travel_speed_profile() -> bool:
	var expected: Dictionary = {0.0: 10.0, 0.25: 776.0778, 0.5: 800.0, 0.75: 775.8, 0.95: 400.8, 1.0: 0.0}
	for fraction: float in expected:
		var speed: float = Locations.travel_speed(fraction, false)
		check(absf(speed - float(expected[fraction])) < 0.01, "标准速度曲线 %.2f → %.3f" % [fraction, speed])
		check(absf(Locations.travel_speed(fraction, true) - speed * 4.0) < 0.01, "快速旅行四倍 %.2f" % fraction)
	check(is_equal_approx(Locations.route_distance_fraction({"progress": 0.37}), 0.5), "旧档时间轴折算为原先可见的弧长位置")
	check(is_equal_approx(Locations.route_distance_fraction({"progress": 0.37, "progress_by_distance": true}), 0.37), "新版距离进度直接读取")
	return true


func legacy_regional_snapshots() -> bool:
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	for snapshot: String in ["current", "interrupted", "onward"]:
		main.call("_embark", STS.CharacterClass.IRONCLAD, 0, "REGION-LEGACY")
		var run: RunState = RunManager.run
		run.room_completed = true
		run.travel["destination"] = "f01_landing" if snapshot == "current" else "f01_tool_bay"
		if snapshot == "interrupted":
			run.travel["interruption"] = "f01_tool_cart"
		elif snapshot == "onward":
			run.travel["handled_transits"] = {"f01_tool_cart": true}
		RunManager.save_current_run()
		main.call("show_screen", "main_menu")
		main.get("screen").continue_pressed.emit()
		run = RunManager.run
		if snapshot == "current":
			check(main.get("screen_name") == "location" and not run.travel.has("route") and run.open_location_id == "f01_landing",
				"旧档同地点待办直接重入")
			continue
		var route: Dictionary = run.travel.get("route", {})
		if route.is_empty():
			return false
		check(route.stage == snapshot and route.onward.front() == route.outbound.back(), "旧档恢复道岔和原路段 " + snapshot)
		if snapshot == "interrupted":
			check(route.progress == 1.0 and main.get("screen_name") == "travel_stop", "旧档在道岔停留")
			var button: Button = main.get("screen").find_child("ResumeTravel", true, false)
			if not press(main, "ResumeTravel"):
				return false
			button.pressed.emit()
		else:
			check(route.progress == 0.0 and run.travel.handled_transits.has("f01_tool_cart"), "旧档从道岔开始续行")
		EventBus.location_travel_requested.emit("f01_patrol")
		await get_tree().process_frame
		await get_tree().process_frame
		check(main.get("screen_name") == "location" and run.travel.position == "f01_tool_bay", "重复输入不改写目的地")
		check(run.floor_num == 0 and run.visited_nodes.is_empty() and not run.travel.has("destination"), "普通地点到达只提交一次")
	return true


func dual_encounter(expected: String) -> bool:
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	var role: int = STS.CharacterClass.SILENT if expected == "mixed" else STS.CharacterClass.DEFECT
	var run: RunState = RunManager.start_new_run(role, 0, "DUAL-TEST", false)
	run.room_completed = true
	main.call("show_screen", "map")
	var entry: MapNodeData = run.get_available_next_nodes().front()
	if not press(main, "Floor%dCol%d" % [entry.row, entry.col]) or not press(main, "Speak") or not press(main, "NextDialogue") or not press(main, "EnterEncounter"):
		return false
	var controller: CombatController = main.get("controller")
	if expected == "mixed":
		var strike: CardInstance = DataRegistry.create_card_instance("strike_r")
		controller.state.hand.append(strike)
		check(controller.play_card(strike, 0), "打击造成实质伤害")
	if not press(main, "DialogueEvidence"):
		return false
	var target_hp: int = controller.state.enemies[0].hp
	var energy: int = controller.state.player.energy
	check(not controller.can_negotiate("demand"), "每回合只能对话一次")
	check(RunManager.save_current_run(), "卡牌与对话的共同检查点可保存")
	main.call("show_screen", "main_menu")
	main.get("screen").continue_pressed.emit()
	run = RunManager.run
	controller = main.get("controller")
	check(controller.state.player.energy == energy and controller.state.enemies[0].hp == target_hp,
		"读档恢复原回合体力与行动能量")
	check(not controller.can_negotiate("demand"), "读档也保留本回合已发言")
	check(controller.end_turn(), "继续同一场战斗的下一回合")
	await get_tree().process_frame
	if not press(main, "DialogueDemand"):
		return false
	check(main.get("screen_name") == "reward", "交涉完成打开共同奖励结算")
	check(run.location_record("f01_patrol").get("outcome", "") == expected, "NPC 记录正确的解决方式")
	check(int(run.stats.enemies_killed) == 0, "回油巡检机放行没有算成一次击杀")
	var expected_san: int = 98 if expected == "mixed" else 35
	check(run.san == expected_san, "解决方式改变对应角色的 SAN 一次")
	main.call("show_screen", "main_menu")
	main.get("screen").continue_pressed.emit()
	run = RunManager.run
	var gold_before: int = run.gold
	if not press(main, "ClaimGold"):
		return false
	await get_tree().process_frame
	check(run.gold == gold_before + (16 if expected == "mixed" else 12), "按解决方式只领取一份奖励")
	main.call("show_screen", "main_menu")
	main.get("screen").continue_pressed.emit()
	await get_tree().process_frame
	run = RunManager.run
	if not press(main, "Floor%dCol%d" % [entry.row, entry.col]):
		return false
	check(main.get("screen_name") == "location" and main.get("screen").find_child("EnterEncounter", true, false) == null,
		"回访只显示对应后果")
	check(run.gold == gold_before + (16 if expected == "mixed" else 12) and run.floor_num == 1,
		"读档和回访没有重复发奖或推进")
	check(run.san == expected_san and run.character_class == role, "回访保留认知变化和固定身份")
	return press(main, "LeaveLocation")


func resolve_can_run_out() -> bool:
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	var run: RunState = RunManager.start_new_run(STS.CharacterClass.IRONCLAD, 0, "RESOLVE-TEST", false)
	run.room_completed = true
	main.call("show_screen", "map")
	var entry: MapNodeData = run.get_available_next_nodes().front()
	if not press(main, "Floor%dCol%d" % [entry.row, entry.col]) or not press(main, "Speak") or not press(main, "NextDialogue") or not press(main, "EnterEncounter"):
		return false
	var controller: CombatController = main.get("controller")
	if not press(main, "DialogueDemand") or not controller.end_turn():
		return false
	await get_tree().process_frame
	if not press(main, "DialogueDemand"):
		return false
	check(main.get("screen_name") == "combat", "反质询打破定力时，战斗继续")
	check(not controller.can_negotiate("evidence") and int(run.current_room_data["dialogue_encounter"].player) == 0,
		"我方定力耗尽会锁定后续交涉")
	var strike: CardInstance = DataRegistry.create_card_instance("strike_r")
	controller.state.hand.append(strike)
	check(controller.play_card(strike, 0), "交涉失败后仍然可以出牌")
	return true


func press(main: Control, id: String) -> bool:
	var btn: Button = main.get("screen").find_child(id, true, false)
	if btn == null or btn.disabled or not btn.is_visible_in_tree():
		problems.append("找不到可用按钮 " + id)
		return false
	btn.pressed.emit()
	return true


func check(ok: bool, message: String) -> void:
	if not ok:
		problems.append(message)
