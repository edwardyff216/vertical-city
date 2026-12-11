extends Node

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
	if not press(main, "LeaveLocation") or not press(main, "Landing"):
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
	if not press(main, "Destination_f01_tool_bay"):
		return false
	check(run.travel.get("destination") == "f01_tool_bay", "先提交待抵达目的地")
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
	if not press(main, "ResumeTravel"):
		return false
	await get_tree().process_frame
	check(main.get("screen_name") == "location" and run.travel.position == "f01_tool_bay", "读档完成同一趟旅行")
	check(not run.travel.has("destination") and run.floor_num == 0 and run.visited_nodes.is_empty(),
		"普通地点旅行不改变房间进度")
	if not press(main, "Speak") or not press(main, "LeaveLocation") or not press(main, "Destination_f01_landing"):
		return false
	await get_tree().process_frame
	if not press(main, "Speak") or not press(main, "NPC_line_hand"):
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
	if not press(main, "Speak") or not press(main, "EnterEncounter") or not press(main, "DialogueEvidence"):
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


func dual_encounter(expected: String) -> bool:
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	var role: int = STS.CharacterClass.SILENT if expected == "mixed" else STS.CharacterClass.DEFECT
	var run: RunState = RunManager.start_new_run(role, 0, "DUAL-TEST", false)
	run.room_completed = true
	main.call("show_screen", "map")
	var entry: MapNodeData = run.get_available_next_nodes().front()
	if not press(main, "Floor%dCol%d" % [entry.row, entry.col]) or not press(main, "Speak") or not press(main, "EnterEncounter"):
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
	if not press(main, "Floor%dCol%d" % [entry.row, entry.col]) or not press(main, "Speak") or not press(main, "EnterEncounter"):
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
	if btn == null or btn.disabled:
		problems.append("找不到可用按钮 " + id)
		return false
	btn.pressed.emit()
	return true


func check(ok: bool, message: String) -> void:
	if not ok:
		problems.append(message)
