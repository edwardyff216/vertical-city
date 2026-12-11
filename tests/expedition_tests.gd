extends Node
## Runs a starting kit, extraction and later blueprint issue through the game router.

var problems: Array[String] = []

func check(value: bool, detail: String) -> void:
	if not value:
		problems.append(detail)

func expedition() -> bool:
	var archive: Dictionary = GameSettings.recovery_archive.duplicate(true)
	GameSettings.recovery_archive = {}
	var game: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	game.call("_embark", 0, 0, "EXTRACT")
	var run: RunState = RunManager.run
	var page: Control = game.get("screen")
	var count: int = run.master_deck.size()
	page.call("_choose_style", "counter")
	page.call("_choose_style", "support")
	check(run.master_deck.size() == count + 3 and run.flags.card_style == "counter", "one chosen kit")
	game.call("show_screen", "main_menu")
	game.call("_continue_game")
	run = RunManager.run
	check(run.flags.card_style == "counter", "kit persists before collecting supplies")
	check(not RunManager.remove_card_from_deck(run.master_deck.back()), "ultimate stays in the deck after reload")
	var gear: CardInstance = RunManager.add_card_to_deck("ember_round")
	check(RunManager.recovery_options().has("card:" + gear.def_id), "collected gear is recoverable")
	check(not RunManager.recovery_options().has("card:style_riposte"), "issued kit is not recovered loot")
	run.current_room_type = STS.RoomType.BOSS
	run.current_room_data = {"boss_relic_pending":true}
	run.stats["enemies_killed"] = 4
	run.stats["bosses_killed"] = 1
	game.call("show_screen", "boss_relic")
	game.get("screen").call("_advance", "")
	check(game.get("screen_name") == "departure" and run.act == 1, "boss reward opens extraction choice")
	game.call("show_screen", "main_menu")
	game.call("_continue_game")
	check(game.get("screen_name") == "departure", "return to saved decision")
	run = RunManager.run
	page = game.get("screen")
	page.call("_choose_recovery")
	page.call("_confirm_exit", "card:ember_round")
	var confirm: Control = game.get_node("ModalLayer").get_child(1)
	check(confirm.visible, "requires confirmation")
	var checkpoint: RunState = SaveManager.load_run()
	confirm.call("_handle_confirm")
	check(game.get("screen_name") == "run_over", "early extraction ends the run")
	check(not run.stats.victory and run.flags.extracted, "early extraction is its own outcome")
	check(GameSettings.load_settings() and int(GameSettings.recovery_archive.credits) == 9, "full extraction credit persisted")
	check(GameSettings.recovery_archive.blueprints.has("card:ember_round"), "blueprint unlocked")
	var history_count: int = GameSettings.load_run_history().size()
	# Power loss after banking, before the prior run save was removed.
	SaveManager.save_run(checkpoint)
	game.call("show_screen", "main_menu")
	game.call("_continue_game")
	check(game.get("screen_name") == "run_over" and not SaveManager.has_save(), "a settled departure cannot resume climbing")
	check(int(GameSettings.recovery_archive.credits) == 9 and GameSettings.load_run_history().size() == history_count, "no duplicate payout or history")
	game.call("_embark", 1, 0, "REISSUE")
	game.get("screen").call("_choose_style", "combo")
	run = RunManager.run
	count = run.master_deck.size()
	var issued_id: String = RunManager.expedition_id()
	check(GameSettings.issue_blueprint(issued_id, "card:ember_round"), "reserve blueprints using earned credits")
	# Simulate return between the profile purchase and adding the item to the run.
	game.call("show_screen", "main_menu")
	game.call("_continue_game")
	await get_tree().process_frame
	run = RunManager.run
	check(game.get("screen_name") == "region_map" and run.master_deck.size() == count + 1, "issued blueprint delivered on resume")
	check(run.master_deck.back().def_id == "ember_round" and int(GameSettings.recovery_archive.credits) == 4, "correct card, charged once")
	run.stats["enemies_killed"] = 7
	RunManager.finish_run(false, false, "测试")
	check(int(GameSettings.recovery_archive.credits) == 7, "defeat retains half, rounded down")
	game.free()
	GameSettings.recovery_archive = archive
	GameSettings.save_settings()
	return true
