extends RefCounted
## Drives the normal game scenes with viewport mouse and keyboard events.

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
	settings.set("fast_mode", true)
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
		if not await _travel("f01_tool_bay", "A_%s_travel.png" % number) or not await _press("Speak"):
			return false
		await _tree.call("_save_viewport", "A_%s_tool_bay.png" % number, "前往工具间并点击保管员")
		if not await _press("LeaveLocation") or not await _travel("f01_landing") or not await _press("NPC_line_hand"):
			return false
		await _tree.call("_save_viewport", "A_%s_landing_worker.png" % number, "返回值班台并点击巡管工")
		if not await _press("Speak"):
			return false
		await _tree.call("_save_viewport", "A_%s_landing_clerk.png" % number, "直接点选同场值班员")
		if not await _press("LeaveLocation"):
			return false
	if not await _travel("f01_patrol") or not await _press("Speak"):
		return false
	await _tree.call("_save_viewport", "%s_patrol_dialogue.png" % number, "%s · 巡检口" % number)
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


func _travel(id: String, screenshot: String = "") -> bool:
	if not await _press("Destination_" + id):
		return false
	if not screenshot.is_empty():
		await _tree.call("_save_viewport", screenshot, "点选目的地之后的旅行状态")
	for _frame: int in range(360):
		await _tree.process_frame
		if _main.get("screen_name") == "travel_stop":
			await _tree.call("_save_viewport", screenshot.get_basename() + "_stop.png", "途中停留，保留目的地")
			if not await _press("ResumeTravel"):
				return false
		if _main.get("screen_name") == "location" and _main.get("screen").get("location_id") == id:
			return true
	return _fail("未抵达 " + id)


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


func _press(value: String, scope: Control = null) -> bool:
	await _tree.call("_wait_frames", 4)
	var page: Control = scope if scope != null else _main.get("screen")
	for control: Node in page.find_children("*", "Button", true, false):
		var button := control as Button
		if button.is_visible_in_tree() and not button.disabled and (button.name == value or button.text == value or button.tooltip_text == value):
			await _click(button)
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


func _click(control: Control) -> void:
	await _tree.call("_wait_frames", 4)
	var point: Vector2 = control.get_global_transform_with_canvas() * (control.size * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	_tree.root.push_input(motion, true)
	for held: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = held
		event.position = point
		event.global_position = point
		_tree.root.push_input(event, true)
	await _tree.call("_wait_frames", 4)


func _at(route: String) -> bool:
	return _main.get("screen_name") == route or _fail("应在 %s" % route)


func _fail(message: String) -> bool:
	print("  [FAIL] %s · 当前画面 %s" % [message, _main.get("screen_name")])
	return false
