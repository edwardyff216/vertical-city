extends Control
## 主场景拥有当前画面和战斗控制器。未完成的战斗从进房前的同一 RNG 状态重开。
const EncounterTable = preload("res://scripts/data/encounters_data.gd")
const GridEvents = preload("res://scripts/map/grid_event_rules.gd")
const SCREEN_PATHS: Dictionary = {
	"main_menu": "screens/title_screen",
	"char_select": "screens/char_select_screen",
	"neow": "screens/neow_screen",
	"map": "screens/map_screen",
	"combat": "combat/combat_screen",
	"reward": "combat/reward_overlay",
	"boss_foyer": "screens/boss_foyer_screen",
	"boss_relic": "screens/boss_reward_screen",
	"departure": "screens/departure_screen",
	"grid_event": "screens/grid_event_screen",
	"rest": "screens/rest_screen",
	"shop": "screens/shop_screen",
	"treasure": "screens/treasure_screen",
	"event": "screens/event_screen",
	"compendium": "screens/compendium_screen",
	"history": "screens/run_history_screen",
	"run_over": "screens/summary_screen",
}
const ROOM_SCREENS: Dictionary = {
	STS.RoomType.MONSTER: "combat", STS.RoomType.ELITE: "combat", STS.RoomType.BOSS: "combat",
	STS.RoomType.REST: "rest", STS.RoomType.SHOP: "shop", STS.RoomType.TREASURE: "treasure",
	STS.RoomType.EVENT: "event", STS.RoomType.NEOW: "neow",
}
var screen_name: String = ""
var screen: Control
var controller: Node
var top_bar: Control
var map_preview: Control
var map_return_focus: Control
var settings: Control


func _ready() -> void:
	theme = ThemeFactory.get_global_theme()
	top_bar = _make_ui("common/top_bar")
	$TopBarLayer.add_child(top_bar)
	$ModalLayer.add_child(_make_ui("common/card_grid_modal"))
	$ModalLayer.add_child(_make_ui("common/confirm_dialog"))
	$TooltipAndToastLayer.add_child(_make_ui("common/tooltip_overlay"))
	EventBus.screen_change_requested.connect(show_screen)
	EventBus.map_opened.connect(_open_map)
	EventBus.map_closed.connect(_close_map)
	EventBus.map_node_selected.connect(_select_node)
	EventBus.modal_requested.connect(_open_modal)
	EventBus.modal_closed.connect(_close_modal)
	EventBus.combat_ended.connect(_combat_ended)
	EventBus.room_completed.connect(_room_completed)
	EventBus.run_ended.connect(_run_ended)
	show_screen("main_menu")


func _exit_tree() -> void:
	BgmManager.stop(0.0)
	SfxManager.stop_all()


func _make_ui(path: String) -> Control:
	var script_path: String = "res://scripts/ui".path_join(path + ".gd")
	var script: GDScript = load(script_path) as GDScript
	return script.new() as Control


func _discard(node: Node) -> void:
	if is_instance_valid(node):
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.queue_free()


func show_screen(id: String, params: Dictionary = {}) -> void:
	if id == "settings":
		_open_modal(id, params)
		return
	if not SCREEN_PATHS.has(id):
		push_error("未知画面 %s" % id)
		return
	_close_map()
	_close_modal("settings", {})
	EventBus.tooltip_hide_requested.emit()
	_discard(screen)
	screen = null
	if controller != null:
		RunManager.active_battle = null
		top_bar.call("set_controller", null)
		_discard(controller)
		controller = null
	screen_name = id
	var run: RunState = RunManager.run
	var in_run: bool = RunManager.is_run_active and id not in ["main_menu", "char_select", "compendium", "history", "run_over"]
	RunManager.floor_clock_running = in_run and id not in ["neow", "departure"]
	$TopBarLayer.visible = in_run
	var context: Dictionary = params.duplicate(false)
	if id == "combat":
		var encounter_id: String = str(params.get("encounter_id", ""))
		if encounter_id.is_empty():
			encounter_id = _choose_encounter(run)
		run.current_room_data["combat_params"] = params.duplicate(true)
		run.current_room_data["combat_params"]["encounter_id"] = encounter_id
		RunManager.save_current_run()
		var combat_script: GDScript = load("res://scripts/combat/combat_controller.gd") as GDScript
		controller = combat_script.new() as Node
		add_child(controller)
		if not bool(controller.call("start_combat", run, encounter_id, DisplayServer.get_name() == "headless", run.is_burning_elite)):
			push_error("无法开始遭遇 %s" % encounter_id)
			return
		RunManager.active_battle = weakref(controller)
		top_bar.call("set_controller", controller)
		context["controller"] = controller
	screen = _make_ui(str(SCREEN_PATHS[id]))
	if screen.has_method("setup"):
		screen.call("setup", context)
	if id == "main_menu":
		screen.connect("play_pressed", _request_new_run)
		screen.connect("continue_pressed", _continue_game)
		screen.connect("compendium_pressed", show_screen.bind("compendium"))
		screen.connect("history_pressed", show_screen.bind("history"))
		screen.connect("settings_pressed", _open_modal.bind("settings", {}))
		screen.connect("quit_pressed", get_tree().quit)
	elif id == "char_select":
		screen.connect("back_pressed", show_screen.bind("main_menu"))
		screen.connect("embark_pressed", _embark)
	$ScreenContainer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var music: String = "act%d" % run.act if in_run else "title"
	if id in ["shop", "rest"]:
		music = id
	elif id == "combat" and run.current_room_type == STS.RoomType.BOSS:
		music = "boss"
	elif id == "run_over" and bool(params.get("victory", false)):
		music = "victory"
	EventBus.bgm_requested.emit(music, 0.6)
	if in_run:
		RunManager.resolve_pending_relic_choices.call_deferred()


func _request_new_run() -> void:
	if SaveManager.has_save():
		EventBus.modal_requested.emit("confirm", {
			"title": "重启行动", "message": "开始新行动将覆盖现有行动记录。",
			"confirm_text": "选择机体", "on_confirm": show_screen.bind("char_select"),
		})
	else:
		show_screen("char_select")


func _embark(character: int, ascension: int, seed_text: String) -> void:
	if character not in [STS.CharacterClass.IRONCLAD, STS.CharacterClass.DEFECT, STS.CharacterClass.SILENT]:
		return
	RunManager.start_new_run(character, ascension, seed_text)
	show_screen("neow")


func _continue_game() -> void:
	var run: RunState = RunManager.continue_run()
	if run == null:
		if screen_name != "run_over":
			EventBus.toast_requested.emit("未能读取行动存档", ThemeFactory.TEXT_GOLD)
	elif run.room_completed:
		show_screen("map")
	elif run.current_room_data.has("rewards"):
		show_screen("reward", run.current_room_data["rewards"])
	elif run.current_room_data.has("boss_relic_pending"):
		show_screen("boss_relic")
	elif run.current_room_data.has("departure_pending"):
		show_screen("departure")
	elif run.current_room_data.has("combat_params"):
		show_screen("combat", run.current_room_data["combat_params"])
	else:
		_enter_room(run)


func _select_node(pos: Vector2i) -> void:
	var run: RunState = RunManager.run
	if screen_name != "map" or settings != null or run == null or not run.room_completed:
		return
	if not run.get_available_next_nodes().has(run.get_map_node(pos)):
		return
	if RunManager.enter_map_node(pos, false) != null:
		_enter_room(run)


func _enter_room(run: RunState) -> void:
	if run.current_room_type == STS.RoomType.EVENT and run.current_room_data.has("event_id"):
		show_screen("event")
		return
	if run.is_room_grid() and run.current_room_type == STS.RoomType.BOSS:
		RunManager.save_current_run()
		show_screen("boss_foyer")
		return
	if run.is_room_grid() and run.current_room_type == STS.RoomType.EVENT:
		var room: MapNodeData = run.get_map_node(run.current_node_pos)
		if room != null and not room.event_subtype.is_empty():
			run.current_room_data["event_subtype"] = room.event_subtype
			RunManager.save_current_run()
			match room.event_subtype:
				"narrative": show_screen("event", {"event_id": room.story_event_id})
				"trade": show_screen("shop")
				_: show_screen("grid_event")
			return
	if not run.is_room_grid() and run.current_room_type == STS.RoomType.EVENT and not run.current_room_data.has("resolved_room"):
		run.current_room_type = RewardGenerator.roll_unknown_room_type(run)
		run.current_room_data["resolved_room"] = run.current_room_type
	RunManager.save_current_run()
	show_screen(str(ROOM_SCREENS[run.current_room_type]))


func _choose_encounter(run: RunState) -> String:
	if run.current_room_type == STS.RoomType.BOSS:
		return run.second_boss_id if run.defeated_first_a20_boss else run.boss_id
	var elite: bool = run.current_room_type == STS.RoomType.ELITE
	var pool: String = "elite" if elite else "hard"
	var tower_floor: int = run.tower_floor if run.is_tower_campaign() else 0
	if not elite:
		if tower_floor > 0:
			# 初战从巡逻开始。其后保证会见到联队，并在长路线交替遭遇。
			if run.monster_fights_in_act % 3 == 0:
				pool = "easy"
		elif run.uses_typed_rooms() and run.act < 4 and run.monster_fights_in_act < 3:
			pool = "grid"
		elif run.monster_fights_in_act < EncounterTable.get_easy_pool_count(run.act):
			pool = "easy"
	var history: Array[String] = run.recent_elites if elite else run.recent_monsters
	var encounter: Dictionary = EncounterTable.roll_encounter(DataRegistry, run.act, pool, run.rng.monster, history, false, tower_floor)
	var picked: String = str(encounter.get("id", ""))
	history.append(picked)
	if history.size() > (1 if elite else 2):
		history.pop_front()
	if not elite:
		run.monster_fights_in_act += 1
	return picked


func _combat_ended(victory: bool, escaped: bool, stats: Dictionary) -> void:
	if screen_name != "combat" or not RunManager.is_run_active:
		return
	var run: RunState = RunManager.run
	var params: Dictionary = run.current_room_data.get("combat_params", {})
	run.current_room_data.erase("combat_params")
	if victory and not escaped:
		GridEvents.record_victory(run)
	var challenge: bool = params.has("grid_challenge")
	var challenge_won: bool = false
	if challenge:
		challenge_won = GridEvents.settle_challenge(run, params, victory, escaped, stats)
		if not victory or escaped:
			RunManager.save_current_run()
			show_screen("grid_event")
			return
	if escaped:
		_complete_floor()
		return
	if not victory:
		RunManager.finish_run(false, false, str(stats.get("killed_by", "")))
		return
	if run.current_room_type == STS.RoomType.BOSS and not bool(params.get("event_combat", false)):
		if run.act == 3 and not run.defeated_first_a20_boss and not run.second_boss_id.is_empty():
			run.defeated_first_a20_boss = true
			show_screen("combat", {"encounter_id": run.second_boss_id})
			return
		if run.act >= 3 and not run.uses_typed_rooms():
			if run.act == 3 and run.has_all_keys():
				RunManager.advance_to_next_act()
				show_screen("map")
			else:
				RunManager.finish_run(true, run.act == 4)
			return
	if not str(params.get("post_page", "")).is_empty():
		RunManager.save_current_run()
		show_screen("event")
		return
	var rewards: Dictionary = RewardGenerator.generate_combat_rewards(run, STS.RoomType.MONSTER if challenge else run.current_room_type,
		run.is_burning_elite, int(stats.get("stolen_gold_recovered", 0)), str(params.get("reward_relic", "")))
	var items: Array = rewards["items"]
	if params.has("reward_gold"):
		for item: Dictionary in items.duplicate():
			if item.kind == "gold":
				items.erase(item)
		var gold: int = int(params.reward_gold)
		items.push_front({"kind": "gold", "amount": gold, "label_cn": "%d CR" % gold, "claimed": false})
	var tiers: Array = params.get("reward_relic_tiers", []).duplicate()
	if challenge_won:
		tiers.append(STS.RelicTier.RARE)
	if params.has("reward_relic_tier"):
		tiers.append(params.reward_relic_tier)
	for tier: Variant in tiers:
		var rid: String = RewardGenerator.roll_relic(run, int(tier))
		items.append({"kind": "relic", "relic_id": rid, "label_cn": DataRegistry.get_relic(rid).name_cn, "claimed": false})
	# 存档只保存一份奖励列表，读回选择时按原 UID 与升级等级还原牌。
	rewards.erase("card_packs")
	for item: Dictionary in items:
		if item.kind == "card":
			var saved_cards: Array = []
			for card: CardInstance in item.cards:
				saved_cards.append(card.to_dict())
			item.cards = saved_cards
	run.current_room_data["rewards"] = rewards
	RunManager.save_current_run()
	show_screen("reward", rewards)


func _room_completed(_room_type: int, _result: Dictionary) -> void:
	if screen_name != "reward":
		return
	var run: RunState = RunManager.run
	run.current_room_data.erase("rewards")
	if run.current_room_type == STS.RoomType.BOSS and (run.uses_typed_rooms() or run.act <= 2):
		run.current_room_data["boss_relic_pending"] = true
		RunManager.save_current_run()
		show_screen("boss_relic")
	else:
		_complete_floor()


func _complete_floor() -> void:
	RunManager.run.room_completed = true
	RunManager.save_current_run()
	show_screen("map")


func _run_ended(_victory: bool, _score: int, summary: Dictionary) -> void:
	show_screen("run_over", summary)


func _open_map(can_select: bool) -> void:
	if screen_name == "map" or not RunManager.is_run_active:
		return
	if can_select and RunManager.run.room_completed:
		show_screen("map")
	elif map_preview == null:
		map_return_focus = get_viewport().gui_get_focus_owner()
		screen.process_mode = Node.PROCESS_MODE_DISABLED
		map_preview = _make_ui("screens/map_screen")
		map_preview.call("setup", {"can_select_next": false})
		$MapOverlayLayer.add_child(map_preview)
		map_preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _close_map() -> void:
	_discard(map_preview)
	map_preview = null
	if is_instance_valid(screen) and settings == null:
		screen.process_mode = Node.PROCESS_MODE_INHERIT
		if is_instance_valid(map_return_focus) and map_return_focus.is_visible_in_tree():
			map_return_focus.grab_focus()
	map_return_focus = null


func _open_modal(id: String, params: Dictionary) -> void:
	if id == "settings" and settings == null:
		screen.process_mode = Node.PROCESS_MODE_DISABLED
		settings = _make_ui("screens/settings_modal")
		var options: Dictionary = params.duplicate()
		options["in_run"] = $TopBarLayer.visible
		settings.call("setup", options)
		$ModalLayer.add_child(settings)
		# 让确认对话框始终在设置（放弃攀登）之上。
		$ModalLayer.move_child(settings, 0)
		settings.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		RunManager.floor_clock_running = false


func _close_modal(id: String, _result: Dictionary) -> void:
	if id == "settings":
		_discard(settings)
		settings = null
		RunManager.floor_clock_running = RunManager.is_run_active and $TopBarLayer.visible and screen_name not in ["neow", "departure"]
		if is_instance_valid(screen) and map_preview == null:
			screen.process_mode = Node.PROCESS_MODE_INHERIT
