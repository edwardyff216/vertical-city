extends RefCounted
## Drives the normal game scenes with viewport mouse and keyboard events.

const Locations = preload("res://scripts/data/tower_locations.gd")

var _tree: SceneTree
var _main: Control


func capture(tree: SceneTree, shot_id: String) -> bool:
	_tree = tree
	var number: String = shot_id.get_slice("_", 2)
	var role: int = {"01": STS.CharacterClass.IRONCLAD, "02": STS.CharacterClass.DEFECT, "03": STS.CharacterClass.SILENT}[number]
	var outcome: String = {"01": "physical", "02": "negotiation", "03": "mixed"}[number]
	var save: Node = _tree.root.get_node("SaveManager")
	save.set("save_path", str(save.get("save_path")).get_base_dir().path_join(shot_id + ".json"))
	var settings: Node = _tree.root.get_node("GameSettings")
	settings.set("fast_mode", false)
	settings.set("confirm_end_turn", false)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_tree.call("_mount_stage", _main)
	if not await _press("开始游戏"):
		return false
	var selector: Control = _main.get("screen")
	var roles: Dictionary = selector.get("_char_buttons")
	await _click(roles[role])
	if selector.call("get_selected_character") != role:
		return _fail("未选中要求的角色")
	(selector.get("_seed_input") as LineEdit).text = "CASEF01"
	if not await _press("出 发 ！") or not await _accept_focused_choice("Choice1"):
		return false
	_key(KEY_DOWN)
	if not await _accept_focused_choice("Choice2"):
		return false
	if not _at("region_map"):
		return false
	var manager: Node = _tree.root.get_node("RunManager")
	var run: RunState = manager.get("run")
	if number in ["01", "02"]:
		await _tree.call("_save_viewport", "A_%s_region_map.png" % number, "F01 区域图与当前地点")
		if number == "02" and not await _map_controls(run):
			return false
		if not await _travel("f01_tool_bay", "A_%s_travel.png" % number) or not await _press("Speak"):
			return false
		run = manager.get("run")
		await _tree.call("_save_viewport", "A_%s_tool_bay.png" % number, "前往工具间并点击保管员")
		if not await _press("LeaveDialogue") or not await _press("LeaveLocation") or not await _travel("f01_landing", "", number == "02"):
			return false
		var worker: Control = _main.get("screen").find_child("NPC_line_hand", true, false)
		_move_to(worker)
		await _tree.call("_save_viewport", "A_%s_worker_hover.png" % number, "悬停场景内巡管工")
		if not await _press("NPC_line_hand"):
			return false
		await _tree.call("_save_viewport", "A_%s_landing_worker.png" % number, "返回值班台并点击巡管工")
		if not await _press("LeaveDialogue") or not await _press("Speak"):
			return false
		await _tree.call("_save_viewport", "A_%s_landing_clerk.png" % number, "结束交谈后点选同场值班员")
		if not await _press("LeaveDialogue") or not await _press("LeaveLocation"):
			return false
	if number == "02":
		settings.set("fast_mode", true)
	if not await _travel("f01_patrol", "", number == "02") or not await _press("Speak"):
		return false
	await _tree.call("_save_viewport", "%s_patrol_dialogue.png" % number, "%s · 巡检口" % number)
	if not await _press("NextDialogue"):
		return false
	if number == "02":
		await _tree.call("_save_viewport", "A_02_dialogue_choice.png", "逐句推进后出现遭遇选项")
	settings.set("fast_mode", true)
	if not await _press("EnterEncounter") or not await _ready_for_action():
		return false
	match number:
		"01":
			if not await _press("Install_barrel") or not await _ready_for_action():
				return false
		"02":
			if not await _play_card("r02_03"):
				return false
		"03":
			if not await _play_card("r03_04"):
				return false
	await _tree.call("_save_viewport", "%s_combat.png" % number, "%s · 职业操作与双条 HUD" % number)
	if outcome == "physical":
		for _step: int in range(25):
			if _main.get("screen_name") != "combat":
				break
			var controller: CombatController = _main.get("controller")
			var hand: Array[CardInstance] = controller.state.hand
			var target: EnemyCombatant = controller.state.get_first_alive_enemy()
			var attack: CardInstance = null
			for card: CardInstance in hand:
				if card.get_def().type == STS.CardType.ATTACK and controller.can_play_card(card, target.index).ok:
					attack = card
					break
			if attack == null:
				await _end_turn()
			elif not await _play_card(attack.def_id):
				return false
	else:
		if outcome == "mixed" and (_main.get("controller") as CombatController).state.total_damage_dealt == 0:
			var controller: CombatController = _main.get("controller")
			for card: CardInstance in controller.state.hand:
				if card.get_def().type == STS.CardType.ATTACK and controller.can_play_card(card, 0).ok:
					if not await _play_card(card.def_id):
						return false
					break
			if controller.state.total_damage_dealt == 0 and not await _end_turn():
				return false
		if not await _press("DialogueEvidence"):
			return false
		if number == "02":
			await _tree.call("_save_viewport", "02_dialogue_turn.png", "出牌后交涉，消耗同一回合能量")
			if not await _resume():
				return false
			run = manager.get("run")
		if not await _end_turn() or not await _press("DialogueDemand"):
			return false
		await _tree.call("_wait_frames", 4)
	if not _at("reward") or str(run.location_record("f01_patrol").get("outcome", "")) != outcome:
		return _fail("解决方式与预期不符：" + outcome)
	await _tree.call("_save_viewport", "%s_resolution.png" % number, "%s · %s" % [number, outcome])
	var gold: int = run.gold
	if outcome == "physical":
		if not await _press("继续前进"):
			return false
	elif not await _press("ClaimGold") or run.gold != gold + (12 if outcome == "negotiation" else 16):
		return _fail("实际点击没有领取正确的奖励")
	if not await _travel("f01_patrol"):
		return false
	await _tree.call("_save_viewport", "%s_revisit.png" % number, "%s · 回访" % number)
	print("Native flow %s | outcome=%s SAN=%d kills=%d" % [number, outcome, run.san, int(run.stats.enemies_killed)])
	if not await _press("LeaveLocation"):
		return false
	settings.set("fast_mode", false)
	if number == "02":
		if not await _travel("f01_inner_gate") or not await _press("Speak"):
			return false
		await _tree.call("_save_viewport", "A_02_gate.png", "已开放的内通道和值守员")
		if not await _press("EnterInside") or not _at("map"):
			return false
		await _tree.call("_save_viewport", "A_02_inside.png", "进入内通道，显示房间探索")
		if not await _press("ReturnRegion") or not _at("region_map"):
			return false
		await _tree.call("_save_viewport", "A_02_return.png", "退出内通道，回到区域图")
	return true


func _map_controls(run: RunState) -> bool:
	var map: Control = _main.get("screen")
	var locked: Control = map.find_child("Destination_f01_inner_gate", true, false)
	_move_to(locked)
	await _tree.call("_save_viewport", "A_02_locked.png", "悬停锁定地点，显示开放条件")
	if map.get("_hovered") != "f01_inner_gate":
		return _fail("锁定地标悬停没有显示信息")
	await _click(locked)
	if run.travel.has("destination") or not _at("region_map"):
		return _fail("锁定地标启动了旅行")
	var tools: Control = map.find_child("Destination_f01_tool_bay", true, false)
	_move_to(tools)
	await _tree.call("_save_viewport", "A_02_hover.png", "地标附近显示可查询信息")
	var current: Control = map.find_child("Destination_f01_landing", true, false)
	var focused: Array[String] = []
	for _step: int in range(24):
		if current.has_focus():
			break
		var owner: Control = _tree.root.gui_get_focus_owner()
		focused.append(str(owner.name) if is_instance_valid(owner) else "无")
		_key(KEY_TAB)
		await _tree.process_frame
	if not current.has_focus():
		return _fail("Tab 无法聚焦当前位置 " + str(focused))
	if (map.get("_name") as Label).text != "泵站值班台":
		return _fail("键盘聚焦时仍显示鼠标指向的地点")
	_key(KEY_ENTER)
	await _tree.call("_wait_frames", 4)
	if not _at("location") or run.travel.has("destination"):
		return _fail("键盘确认当前位置没有直接重入")
	_key(KEY_ESCAPE)
	await _tree.call("_wait_frames", 4)
	return _at("region_map")


func _travel(id: String, screenshot: String = "", sample_speed: bool = false) -> bool:
	if not await _press("Destination_" + id, null, 0 if sample_speed else 4):
		return false
	if sample_speed and not await _sample_motion():
		return false
	if screenshot == "A_02_travel.png" and not await _pause_for_deck():
		return false
	if not screenshot.is_empty():
		await _wait_for_travel_progress(0.29)
		await _tree.call("_save_viewport", screenshot, "点选目的地之后的旅行状态")
	if screenshot == "A_02_travel.png" and not await _resume_while_moving("outbound", "A_02_loaded_road.png"):
		return false
	var held: float = -1.0
	var stationary_frames: int = 0
	for _frame: int in range(720):
		await _tree.process_frame
		if screenshot == "A_02_travel.png" and _main.get("screen_name") == "region_map":
			var map: Control = _main.get("screen")
			if map.get("_stop_at_junction") and float(map.get("_travel_progress")) == 1.0:
				var point: Vector2 = map.call("_avatar_road_point")
				if not point.is_equal_approx(Vector2(0.46, 0.64)):
					return _fail("道岔停留期间头像仍在移动")
				var elapsed: float = float(map.get("_stop_elapsed"))
				if elapsed > held:
					stationary_frames += 1
				held = elapsed
		if _main.get("screen_name") == "travel_stop":
			if screenshot == "A_02_travel.png":
				var run: RunState = _tree.root.get_node("RunManager").get("run")
				var ended: float = float(run.travel.route.stop_elapsed)
				if stationary_frames < 5 or held < 0.4 or not is_equal_approx(ended, 0.5):
					return _fail("道岔未完整停留：最后一帧 %.3f 秒，切场 %.3f 秒，共 %d 帧" % [held, ended, stationary_frames])
				print("Native junction hold | %d stationary samples, last map sample %.3f s, encounter at %.3f s" % [stationary_frames, held, ended])
			await _tree.call("_save_viewport", screenshot.get_basename() + "_stop.png", "途中停留，保留目的地")
			if screenshot == "A_02_travel.png" and not await _inspect_stop():
				return false
			if not await _press("ResumeTravel"):
				return false
			if screenshot == "A_02_travel.png":
				await _wait_for_travel_progress(0.20)
				await _tree.call("_save_viewport", "A_02_onward.png", "继续后从同一道岔出发")
				if not await _resume_while_moving("onward", "A_02_loaded_onward.png"):
					return false
		if _main.get("screen_name") == "location" and _main.get("screen").get("location_id") == id:
			return true
	return _fail("未抵达 " + id)


func _sample_motion() -> bool:
	var map: Control = _main.get("screen")
	var leg: float = float(map.get("_leg_length"))
	var run: RunState = _tree.root.get_node("RunManager").get("run")
	var fast: bool = _tree.root.get_node("GameSettings").get("fast_mode")
	var factor: float = 4.0 if fast else 1.0
	var elapsed: float = 0.0
	var p: float = 0.0
	var launch: float = -1.0
	var peak: float = 0.0
	var late: float = INF
	var next_mark: float = 0.0
	print("Native arc sample | %s → %s | %s | length=%.3f normalized px" % [run.travel.position,
		run.travel.destination, "fast" if fast else "standard", leg])
	for _frame: int in range(720):
		await RenderingServer.frame_post_draw
		if not is_instance_valid(map) or map != _main.get("screen"):
			break
		var delta: float = map.get_process_delta_time()
		var after: float = float(map.get("_travel_progress"))
		if after == p or delta <= 0.0:
			continue
		var speed: float = (after - p) * leg / delta
		if absf(speed - Locations.travel_speed(p, fast)) > 0.25:
			return _fail("头像位移与时间及弧长速度不一致，p=%.4f，v=%.2f" % [p, speed])
		if launch < 0.0:
			launch = speed
		peak = maxf(peak, speed)
		if p >= 0.92:
			late = minf(late, speed)
		elapsed += delta
		if p >= next_mark or (p >= 0.94 and next_mark < 1.0):
			var point: Vector2 = map.call("_avatar_road_point")
			print("  t=%.3f s | p=%.4f → %.4f | xy=(%.4f, %.4f) | v=%.2f px/s" % [elapsed, p, after, point.x, point.y, speed])
			next_mark = 1.0 if p >= 0.94 else p + 0.18
		p = after
	if not is_equal_approx(launch, 10.0 * factor) or peak < 790.0 * factor or late > 450.0 * factor:
		return _fail("未测到完整加减速，起步 %.1f，峰值 %.1f，末段 %.1f" % [launch, peak, late])
	print("Native arc verified | start=%.2f peak=%.2f late=%.2f px/s" % [launch, peak, late])
	return true


func _wait_for_travel_progress(progress: float) -> void:
	for _frame: int in range(360):
		if _main.get("screen_name") != "region_map" or float(_main.get("screen").get("_travel_progress")) >= progress:
			return
		await _tree.process_frame


func _pause_for_deck() -> bool:
	var run: RunState = _tree.root.get_node("RunManager").get("run")
	if not await _press("牌组（%d）" % run.master_deck.size(), _main.get_node("TopBarLayer")):
		return false
	if not _at("region_map"):
		return false
	var map: Control = _main.get("screen")
	var progress: float = map.get("_travel_progress")
	await _tree.call("_wait_frames", 16)
	if map.get("_travel_progress") != progress:
		return _fail("旅行在牌组弹窗背后继续")
	print("Native deck pause | progress %.3f held for 16 rendered frames" % progress)
	return await _press("返回", _tree.get_first_node_in_group("card_grid_modal"))


func _inspect_stop() -> bool:
	var manager: Node = _tree.root.get_node("RunManager")
	var run: RunState = manager.get("run")
	var before: Dictionary = run.travel.duplicate(true)
	if not await _press("地图", _main.get_node("TopBarLayer")):
		return false
	var preview: Control = _main.get("map_preview")
	if not is_instance_valid(preview):
		return _fail("路遇无法查看地图")
	var point: Vector2 = preview.call("_avatar_road_point")
	if not point.is_equal_approx(Vector2(0.46, 0.64)):
		return _fail("途中地图的玩家标记没有停在道岔：%s" % str(point))
	await _tree.call("_save_viewport", "A_02_stop_map.png", "路遇时查看地图，保留顶栏和道岔头像")
	if not await _press("设置", _main.get_node("TopBarLayer")):
		return false
	var settings: Control = _main.get("settings")
	if not is_instance_valid(settings):
		return _fail("途中地图盖住了顶栏设置入口")
	_key(KEY_ESCAPE)
	await _tree.call("_wait_frames", 4)
	if _main.get("map_preview") != preview:
		return _fail("设置弹窗打开时，Escape 关闭了下层地图")
	await _tree.call("_save_viewport", "A_02_stop_map_settings.png", "从预览顶栏打开设置，设置仍处于最上层")
	if not await _press("完成", settings):
		return false
	if _main.get("settings") != null or _main.get("map_preview") != preview or run.travel != before:
		return _fail("关闭设置没有回到同一地图预览")
	_key(KEY_ESCAPE)
	await _tree.call("_wait_frames", 4)
	if _main.get("map_preview") != null or run.travel != before or not _at("travel_stop"):
		return _fail("关闭途中地图改变了行程")
	print("Native stop map | top-bar settings opened and closed over preview | Escape returned to the same encounter")
	return true


func _resume_while_moving(expected: String, screenshot: String) -> bool:
	var manager: Node = _tree.root.get_node("RunManager")
	if not await _press("设置", _main.get_node("TopBarLayer")):
		return false
	var run: RunState = manager.get("run")
	if not run.travel.has("route"):
		return _fail("未能在旅行期间暂停")
	var route: Dictionary = run.travel.route.duplicate(true)
	if str(route.stage) != expected or not bool(route.progress_by_distance) or float(route.progress) <= 0.0 or float(route.progress) >= 1.0:
		return _fail("存档发生在道路动画范围之外")
	var position: Vector2 = _main.get("screen").call("_avatar_road_point")
	await _tree.call("_wait_frames", 16)
	if run.travel.route.progress != route.progress:
		return _fail("旅行在设置弹窗背后继续")
	if not await _press("保存并回主菜单", _main.get("settings")):
		return false
	var confirm: Control = _main.get_node("ModalLayer").get_child(-1)
	if not await _press("保存并回主菜单", confirm) or not await _press("继续游戏", null, 0) or not _at("region_map"):
		return false
	run = manager.get("run")
	if str(run.travel.get("destination", "")) != "f01_tool_bay" or not run.travel.has("route"):
		return _fail("途中读档丢失目的地或路线")
	var restored: Dictionary = run.travel.route
	var before: float = float(route.progress)
	var after: float = float(restored.progress)
	var restored_position: Vector2 = _main.get("screen").call("_avatar_road_point")
	if restored.stage != route.stage or restored.outbound != route.outbound or restored.onward != route.onward or not is_equal_approx(after, before) or not restored_position.is_equal_approx(position):
		return _fail("途中读档没有恢复原路段和行进位置 %.3f → %.3f" % [before, after])
	print("Native travel resume | stage=%s destination=%s arc=%.5f -> %.5f xy=(%.5f, %.5f)" % [restored.stage, run.travel.destination, before, after, position.x, position.y])
	await _tree.call("_save_viewport", screenshot, "保存后继续，回到同一段道路")
	return true


func _resume() -> bool:
	var before: Array = _snapshot()
	if not await _press("设置", _main.get_node("TopBarLayer")):
		return false
	if not await _press("保存并回主菜单", _main.get("settings")):
		return false
	var confirmation: Control = _main.get_node("ModalLayer").get_child(-1)
	if not await _press("保存并回主菜单", confirmation) or not await _press("继续游戏"):
		return false
	if not await _ready_for_action() or not _at("combat") or _snapshot() != before:
		return _fail("继续游戏未恢复相同的体力、定力、能量与回合")
	print("Native resume | turn, player HP, enemy HP, energy, player resolve, enemy resolve = %s" % str(before))
	return true


func _snapshot() -> Array:
	var controller: CombatController = _main.get("controller")
	var state: CombatState = controller.state
	var progress: Dictionary = state.run.current_room_data["dialogue_encounter"]
	return [state.turn_num, state.player.hp, state.enemies[0].hp, state.player.energy,
		int(progress.player), int(progress.opponent)]


func _play_card(id: String) -> bool:
	var controller: CombatController = _main.get("controller")
	var state: CombatState = controller.state
	var screen: CombatScreen = _main.get("screen")
	var target: EnemyCombatant = controller.state.get_first_alive_enemy()
	for i: int in controller.state.hand.size():
		var card: CardInstance = controller.state.hand[i]
		if card.def_id != id or not controller.can_play_card(card, target.index).ok:
			continue
		var before: int = controller.state.player.cards_played_this_combat
		_key(KEY_0 + (i + 1) % 10)
		if card.get_def().target in [STS.CardTarget.ENEMY, STS.CardTarget.SELF_AND_ENEMY]:
			var views: Dictionary = screen.get("_views")
			await _click(views[target])
		if not await _ready_for_action():
			return false
		if state.player.cards_played_this_combat <= before and not state.combat_over:
			var hover: Control = _tree.root.gui_get_hovered_control()
			var panel: Control = screen.find_child("EncounterDialogue", true, false)
			print("Card input diagnostic: selected=%s hovered=%s energy=%d panel=%s min=%s" % [
				screen.get("_card"), hover.get_path() if hover != null else "", state.player.energy, panel.get_global_rect(), panel.get_combined_minimum_size()])
			return _fail("输入未打出 " + id)
		return true
	return _fail("没有可用手牌 " + id)


func _end_turn() -> bool:
	_key(KEY_E)
	return await _ready_for_action()


func _key(code: int) -> void:
	for held: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = held
		_tree.root.push_input(event, true)


func _ready_for_action() -> bool:
	for _frame: int in range(360):
		await _tree.process_frame
		var controller: CombatController = _main.get("controller")
		if controller == null or (controller.state.is_player_turn and not controller.actions.is_busy()):
			await _tree.call("_wait_frames", 4)
			return true
	return _fail("等待战斗行动超时")


func _press(value: String, scope: Control = null, settle: int = 4) -> bool:
	await _tree.call("_wait_frames", 4)
	var page: Control = scope if scope != null else _main.get("screen")
	for control: Node in page.find_children("*", "Button", true, false):
		var button := control as Button
		if button.is_visible_in_tree() and not button.disabled and (button.name == value or button.text == value or button.tooltip_text == value):
			await _click(button, settle)
			return true
	return _fail("找不到入口 " + value)


func _accept_focused_choice(expected: String) -> bool:
	await _tree.call("_wait_frames", 4)
	var choice := _tree.root.gui_get_focus_owner() as Button
	if choice == null or choice.name != expected:
		return _fail("配给页未聚焦 " + expected)
	_key(KEY_ENTER)
	await _tree.call("_wait_frames", 4)
	return true


func _click(control: Control, settle: int = 4) -> void:
	await _tree.call("_wait_frames", 4)
	var point: Vector2 = _move_to(control)
	for held: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = held
		event.position = point
		event.global_position = point
		_tree.root.push_input(event, true)
	if settle > 0:
		await _tree.call("_wait_frames", settle)


func _move_to(control: Control) -> Vector2:
	var point: Vector2 = control.get_global_transform_with_canvas() * (control.size * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	_tree.root.push_input(motion, true)
	return point


func _at(route: String) -> bool:
	return _main.get("screen_name") == route or _fail("应在 %s" % route)


func _fail(message: String) -> bool:
	print("  [FAIL] %s · 当前画面 %s" % [message, _main.get("screen_name")])
	return false
