extends SceneTree
## Headless unit & integration test runner for sljt (Godot 4.7 Forward Plus).
##
## Usage:
##   <godot> --headless --path /Users/yu/youxi/sljt -s res://tests/run_tests.gd
##   <godot> --headless --path /Users/yu/youxi/sljt -s res://tests/run_tests.gd -- --suite=smoke,core,models --verbose --require-all

const TestLogger = preload("res://tests/test_logger.gd")
const ALL_SUITES: PackedStringArray = [
	"smoke",
	"core",
	"models",
	"data",
	"combat",
	"map",
	"simulation",
	"visuals_audio",
]

var _scratch: String
var _passed: int = 0
var _failed: int = 0
var _skipped: int = 0
var _current_test: String = ""
var _current_failed: bool = false
var _failures: PackedStringArray = []
var _verbose: bool = false
var _fail_fast: bool = false
var _require_all: bool = false
var _selected_suites: PackedStringArray = []


func _init() -> void:
	_parse_args()
	call_deferred("_run_all")


func _parse_args() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in args:
		if arg == "--verbose" or arg == "-v":
			_verbose = true
		elif arg == "--fail-fast":
			_fail_fast = true
		elif arg == "--require-all":
			_require_all = true
		elif arg.begins_with("--suite="):
			var raw: String = arg.substr(len("--suite="))
			for part: String in raw.split(",", false):
				_selected_suites.append(part.strip_edges())

	if _selected_suites.is_empty():
		_selected_suites = ALL_SUITES.duplicate()


func _run_all() -> void:
	var logger := TestLogger.new()
	OS.add_logger(logger)
	_scratch = OS.get_temp_dir().path_join("sljt-tests-%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(_scratch)
	_get_autoload("SaveManager").set("save_path", _scratch.path_join("run.json"))
	_get_autoload("GameSettings").set("settings_path", _scratch.path_join("settings.json"))
	_get_autoload("GameSettings").set("history_path", _scratch.path_join("history.json"))
	for id: String in ["SfxManager", "BgmManager"]:
		var audio := _get_autoload(id)
		if audio != null:
			audio.call("set_muted", true)
	var ver: Dictionary = Engine.get_version_info()
	var ver_str: String = str(ver.get("string", "unknown"))
	print("=== sljt Headless Test Runner (Godot %s) ===" % ver_str)
	print("Suites: %s" % ", ".join(_selected_suites))

	for suite_name: String in _selected_suites:
		if _fail_fast and _failed > 0:
			break
		print("\n--- [%s] ---" % suite_name)
		match suite_name:
			"smoke":
				_suite_smoke()
			"core":
				_suite_core()
			"models":
				_suite_models()
			"data":
				_suite_data()
				await _gameplay_case("run_cases", [], "world_tests")
				await _gameplay_case("noticeboard", [], "world_tests")
				await _gameplay_case("f00_supplies", [], "world_tests")
				await _gameplay_case("voices", [], "narrative_tests")
				await _gameplay_case("floor_stories", [], "narrative_tests")
				await _gameplay_case("prequel_contract", [], "narrative_tests")
				await _gameplay_case("campaign_dialogue", [], "narrative_tests")
				await _gameplay_case("item_flavor", [], "narrative_tests")
				await _gameplay_case("slope", [], "narrative_tests")
				await _gameplay_case("chassis_cards")
			"combat":
				await _suite_combat()
			"map":
				await _suite_map()
			"simulation":
				await _suite_simulation()
			"visuals_audio":
				_suite_visuals_audio()
			_:
				_begin_test("unknown_suite:" + suite_name)
				_fail("Unknown test suite '%s'" % suite_name)
				_end_test()

	OS.remove_logger(logger)
	if not logger.errors.is_empty():
		_begin_test("engine_error_log")
		for error: String in logger.errors:
			_fail(error)
		_end_test()
	print("\n=== Summary: passed=%d failed=%d skipped=%d ===" % [_passed, _failed, _skipped])
	if not _failures.is_empty():
		print("\nFailures:")
		for msg: String in _failures:
			print("  - " + msg)

	var exit_code: int = 0
	if _failed > 0:
		exit_code = 1
	elif _require_all and _skipped > 0:
		print("[ERROR] --require-all set and %d test(s) were skipped." % _skipped)
		exit_code = 1
	quit(exit_code)


# ---------------------------------------------------------------------------
# Assertion helpers
# ---------------------------------------------------------------------------

func _begin_test(test_name: String) -> void:
	_current_test = test_name
	_current_failed = false


func _end_test() -> void:
	if _current_failed:
		_failed += 1
		print("  [FAIL] %s" % _current_test)
	else:
		_passed += 1
		if _verbose:
			print("  [PASS] %s" % _current_test)
	_current_test = ""


func _skip(test_name: String, reason: String) -> void:
	_skipped += 1
	print("  [SKIP] %s (%s)" % [test_name, reason])


func _fail(reason: String) -> void:
	_current_failed = true
	var entry: String = "%s: %s" % [_current_test, reason]
	_failures.append(entry)
	print("    ! %s" % reason)


func _assert_true(cond: bool, msg: String = "expected true") -> void:
	if not cond:
		_fail(msg)


func _assert_false(cond: bool, msg: String = "expected false") -> void:
	if cond:
		_fail(msg)


func _assert_eq(actual: Variant, expected: Variant, msg: String = "") -> void:
	if not is_same(actual, expected) and (typeof(actual) != typeof(expected) or actual != expected):
		var detail: String = "expected <%s>, got <%s>" % [str(expected), str(actual)]
		_fail(detail if msg.is_empty() else "%s (%s)" % [msg, detail])


func _assert_ne(actual: Variant, not_expected: Variant, msg: String = "") -> void:
	if actual == not_expected:
		var detail: String = "expected value != <%s>" % str(not_expected)
		_fail(detail if msg.is_empty() else "%s (%s)" % [msg, detail])


func _assert_gt(actual: float, bound: float, msg: String = "") -> void:
	if not (actual > bound):
		var detail: String = "expected %s > %s" % [str(actual), str(bound)]
		_fail(detail if msg.is_empty() else "%s (%s)" % [msg, detail])


func _assert_ge(actual: float, bound: float, msg: String = "") -> void:
	if not (actual >= bound):
		var detail: String = "expected %s >= %s" % [str(actual), str(bound)]
		_fail(detail if msg.is_empty() else "%s (%s)" % [msg, detail])


func _assert_le(actual: float, bound: float, msg: String = "") -> void:
	if not (actual <= bound):
		var detail: String = "expected %s <= %s" % [str(actual), str(bound)]
		_fail(detail if msg.is_empty() else "%s (%s)" % [msg, detail])


func _assert_approx(actual: float, expected: float, eps: float = 0.0001, msg: String = "") -> void:
	if absf(actual - expected) > eps:
		var detail: String = "expected %s ~= %s (eps=%s)" % [str(actual), str(expected), str(eps)]
		_fail(detail if msg.is_empty() else "%s (%s)" % [msg, detail])


func _assert_not_null(val: Variant, msg: String = "expected non-null") -> void:
	if val == null:
		_fail(msg)


func _assert_null(val: Variant, msg: String = "expected null") -> void:
	if val != null:
		_fail("%s (got <%s>)" % [msg, str(val)])


func _assert_has(dict: Dictionary, key: Variant, msg: String = "") -> void:
	if not dict.has(key):
		var detail: String = "dictionary missing key '%s'" % str(key)
		_fail(detail if msg.is_empty() else "%s (%s)" % [msg, detail])


func _load_script(path: String) -> GDScript:
	if not ResourceLoader.exists(path):
		return null
	var res: Resource = ResourceLoader.load(path)
	if res is GDScript and (res as GDScript).can_instantiate():
		return res as GDScript
	return null


func _get_autoload(node_name: String) -> Node:
	return root.get_node_or_null("/root/" + node_name)


func _json_roundtrip_dict(d: Dictionary) -> Dictionary:
	var txt: String = JSON.stringify(d)
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}


func _remove_user_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


# ---------------------------------------------------------------------------
# Suite: smoke
# ---------------------------------------------------------------------------

func _suite_smoke() -> void:
	_begin_test("engine_version_godot4")
	var ver: Dictionary = Engine.get_version_info()
	var major: int = int(ver.get("major", 0))
	var minor: int = int(ver.get("minor", 0))
	_assert_eq(major, 4, "Engine major version should be 4")
	_assert_ge(float(minor), 7.0, "Engine minor version should be >= 7 (expected 4.7)")
	_end_test()

	_begin_test("project_config_display_and_autoloads")
	_assert_true(FileAccess.file_exists("res://project.godot"), "res://project.godot must exist")
	var vp_w: int = int(ProjectSettings.get_setting("display/window/size/viewport_width", 0))
	var vp_h: int = int(ProjectSettings.get_setting("display/window/size/viewport_height", 0))
	var win_w: int = int(ProjectSettings.get_setting("display/window/size/window_width_override", 0))
	var win_h: int = int(ProjectSettings.get_setting("display/window/size/window_height_override", 0))
	var stretch_mode: String = str(ProjectSettings.get_setting("display/window/stretch/mode", ""))
	var stretch_aspect: String = str(ProjectSettings.get_setting("display/window/stretch/aspect", ""))
	_assert_eq(vp_w, 1920, "viewport_width should be 1920")
	_assert_eq(vp_h, 1080, "viewport_height should be 1080")
	_assert_eq(win_w, 1280, "window_width_override should be 1280")
	_assert_eq(win_h, 720, "window_height_override should be 720")
	_assert_eq(stretch_mode, "canvas_items", "stretch/mode should be canvas_items")
	_assert_eq(stretch_aspect, "expand", "stretch/aspect should be expand")
	_end_test()

	_begin_test("all_gd_scripts_compile")
	var gd_paths: PackedStringArray = _collect_files("res://scripts", ".gd")
	if gd_paths.is_empty():
		_end_test()
		_skip("scripts_compile_count", "No gameplay scripts found")
		return
	var loaded_count: int = 0
	for p: String in gd_paths:
		var scr: GDScript = _load_script(p)
		if scr == null:
			_fail("Failed to load GDScript: %s" % p)
			continue
		if not scr.can_instantiate():
			_fail("Script cannot instantiate (possible parse/compile error): %s" % p)
			continue
		loaded_count += 1
	if _verbose:
		print("    compiled %d/%d script(s)" % [loaded_count, gd_paths.size()])
	_end_test()


# ---------------------------------------------------------------------------
# Suite: core (STS enums/A0-A20, SpireRng, RunRngSuite, RunState, SaveManager,
#              GameSettings, ThemeFactory, RunManager)
# ---------------------------------------------------------------------------

func _suite_core() -> void:
	var core_files: PackedStringArray = [
		"res://scripts/core/enums.gd",
		"res://scripts/core/rng.gd",
		"res://scripts/core/run_rng_suite.gd",
		"res://scripts/core/run_state.gd",
		"res://scripts/core/theme_factory.gd",
		"res://scripts/core/event_bus.gd",
		"res://scripts/core/game_settings.gd",
		"res://scripts/core/data_registry.gd",
		"res://scripts/core/save_manager.gd",
		"res://scripts/core/run_manager.gd",
	]
	var existing_core: int = 0
	for p: String in core_files:
		if ResourceLoader.exists(p):
			existing_core += 1
	if existing_core == 0:
		_skip("core_framework", "scripts/core/*.gd not yet created by architect")
		return

	_begin_test("core_files_loadable")
	for p: String in core_files:
		if not ResourceLoader.exists(p):
			_fail("Missing core script: %s" % p)
			continue
		var scr: GDScript = _load_script(p)
		_assert_not_null(scr, "Failed to load %s" % p)
	_end_test()

	_begin_test("core_autoloads_registered")
	var expected_autoloads: PackedStringArray = [
		"EventBus",
		"GameSettings",
		"DataRegistry",
		"SaveManager",
		"RunManager", "SfxManager", "BgmManager",
	]
	for al: String in expected_autoloads:
		var node: Node = _get_autoload(al)
		_assert_not_null(node, "Autoload '/root/%s' is not registered" % al)
	_end_test()

	_test_sts_enums_and_characters()
	_test_sts_ascension_a0_to_a20()
	_test_spire_rng()
	_test_run_rng_suite()
	_test_run_state_roundtrip()
	_test_save_manager_atomic_and_backup()
	_test_game_settings_isolated()
	_test_theme_factory()
	_test_run_manager_mechanics()
	_test_core_audit_regressions()


func _test_core_audit_regressions() -> void:
	_begin_test("save_packed_array_checksum_and_deep_copy")
	var run := RunState.new()
	run.flags[&"packed"] = {&"bytes": PackedByteArray([1, 7, 255]), &"names": PackedStringArray(["涅奥", "尖塔"]), "floats": PackedFloat32Array([2.75])}
	var save := _get_autoload("SaveManager")
	_assert_true(save.call("save_run", run))
	var copy: RunState = save.call("load_run")
	_assert_not_null(copy)
	if copy != null:
		_assert_eq(copy.flags.packed.bytes, [1.0, 7.0, 255.0])
		_assert_eq(copy.flags.packed.names, ["涅奥", "尖塔"])
	var raw := run.to_dict()
	var loaded := RunState.from_dict(raw)
	loaded.stats.path_taken.append("test")
	_assert_true(raw.stats.path_taken.is_empty())
	_assert_eq(EnemyDef.parse_category(float(STS.EnemyCategory.BOSS)), STS.EnemyCategory.BOSS)
	save.call("delete_save")
	_end_test()

	_begin_test("relic_pickup_drops_and_pity")
	var manager := _get_autoload("RunManager")
	run = manager.call("start_new_run", 0, 20, "AUDIT", false)
	manager.call("add_relic", "omamori")
	manager.call("add_relic", "darkstone_periapt")
	manager.call("add_relic", "ceramic_fish")
	var gold := run.gold
	var hp := run.max_hp
	manager.call("add_relic", "necronomicon")
	_assert_eq(manager.call("get_relic_counter", "omamori"), 1)
	_assert_eq(run.gold, gold)
	_assert_eq(run.max_hp, hp)
	manager.call("set_relic_counter", "omamori", 0)
	manager.call("add_card_to_deck", "curse_of_the_bell")
	_assert_eq(run.gold, gold + 9)
	_assert_eq(run.max_hp, hp + 6)
	manager.call("add_relic", "molten_egg")
	var blow: CardInstance = manager.call("add_card_to_deck", "searing_blow", 1)
	_assert_eq(blow.upgrade_level, 1)
	manager.call("add_relic", "circlet")
	manager.call("add_relic", "circlet")
	_assert_eq(run.get_relic_counter("circlet"), 2)
	manager.call("add_relic", "white_beast_statue")
	manager.call("add_relic", "sozu")
	var before := run.rng.potion.counter
	_assert_false(manager.call("roll_potion_drop"))
	_assert_eq(run.potion_chance, STS.BASE_POTION_CHANCE)
	_assert_eq(run.rng.potion.counter, before)
	for i in 150:
		run.card_rarity_offset = -5
		var roll := run.rng.card.copy().randi_range(0, 99)
		_assert_eq(manager.call("roll_card_rarity"), STS.CardRarity.UNCOMMON if roll < 35 else STS.CardRarity.COMMON)
	run.stats.bosses_killed = 5
	var score: Dictionary = manager.call("calculate_score_breakdown", true, true)
	var boss_points := 0
	for row: Dictionary in score.breakdown:
		if str(row.label).begins_with("击败首领"):
			boss_points = int(row.points)
	_assert_eq(boss_points, 750)
	var bus := _get_autoload("EventBus")
	var count: Array[int] = [0]
	var callback := func(): count[0] += 1
	bus.connect("settings_changed", callback)
	_get_autoload("GameSettings").call("reset_to_defaults")
	bus.disconnect("settings_changed", callback)
	_assert_eq(count[0], 1)
	manager.set("is_run_active", false)
	manager.set("run", null)
	_end_test()


func _test_sts_enums_and_characters() -> void:
	_begin_test("sts_enums_and_character_constants")
	_assert_eq(STS.get_character_name_cn(STS.CharacterClass.IRONCLAD), "S-01")
	_assert_eq(STS.get_character_name_cn(STS.CharacterClass.SILENT), "S-07")
	_assert_eq(STS.get_character_name_cn(STS.CharacterClass.DEFECT), "M-21")
	_assert_eq(STS.get_character_name_cn(STS.CharacterClass.WATCHER), "检修机体")

	_assert_eq(STS.get_character_id(STS.CharacterClass.IRONCLAD), "ironclad")
	_assert_eq(STS.get_character_id(STS.CharacterClass.SILENT), "silent")
	_assert_eq(STS.get_character_id(STS.CharacterClass.DEFECT), "defect")
	_assert_eq(STS.get_character_id(STS.CharacterClass.WATCHER), "watcher")

	_assert_eq(STS.get_character_card_color(STS.CharacterClass.IRONCLAD), STS.CardColor.RED)
	_assert_eq(STS.get_character_card_color(STS.CharacterClass.SILENT), STS.CardColor.GREEN)
	_assert_eq(STS.get_character_card_color(STS.CharacterClass.DEFECT), STS.CardColor.BLUE)
	_assert_eq(STS.get_character_card_color(STS.CharacterClass.WATCHER), STS.CardColor.PURPLE)

	_assert_eq(STS.get_starting_relic_id(STS.CharacterClass.IRONCLAD), "burning_blood")
	_assert_eq(STS.get_starting_relic_id(STS.CharacterClass.SILENT), "ring_of_the_snake")
	_assert_eq(STS.get_starting_relic_id(STS.CharacterClass.DEFECT), "cracked_core")
	_assert_eq(STS.get_starting_relic_id(STS.CharacterClass.WATCHER), "pure_water")

	_assert_eq(STS.get_starting_orb_slots(STS.CharacterClass.IRONCLAD), 0)
	_assert_eq(STS.get_starting_orb_slots(STS.CharacterClass.SILENT), 0)
	_assert_eq(STS.get_starting_orb_slots(STS.CharacterClass.DEFECT), 3)
	_assert_eq(STS.get_starting_orb_slots(STS.CharacterClass.WATCHER), 0)

	# Starting decks (A0)
	var d_iron: Array[String] = STS.get_starting_deck_ids(STS.CharacterClass.IRONCLAD, 0)
	var d_sil: Array[String] = STS.get_starting_deck_ids(STS.CharacterClass.SILENT, 0)
	var d_def: Array[String] = STS.get_starting_deck_ids(STS.CharacterClass.DEFECT, 0)
	var d_wat: Array[String] = STS.get_starting_deck_ids(STS.CharacterClass.WATCHER, 0)
	_assert_eq(d_iron.size(), 10, "Ironclad A0 deck size")
	_assert_eq(d_iron.count("strike_r"), 5)
	_assert_eq(d_iron.count("defend_r"), 4)
	_assert_eq(d_iron.count("bash"), 1)
	_assert_eq(d_sil.size(), 12, "Silent A0 deck size")
	_assert_eq(d_sil.count("strike_g"), 5)
	_assert_eq(d_sil.count("defend_g"), 5)
	_assert_eq(d_sil.count("survivor"), 1)
	_assert_eq(d_sil.count("neutralize"), 1)
	_assert_eq(d_def.size(), 10, "Defect A0 deck size")
	_assert_eq(d_def.count("strike_b"), 4)
	_assert_eq(d_def.count("defend_b"), 4)
	_assert_eq(d_def.count("zap"), 1)
	_assert_eq(d_def.count("dualcast"), 1)
	_assert_eq(d_wat.size(), 10, "Watcher A0 deck size")
	_assert_eq(d_wat.count("strike_p"), 4)
	_assert_eq(d_wat.count("defend_p"), 4)
	_assert_eq(d_wat.count("eruption"), 1)
	_assert_eq(d_wat.count("vigilance"), 1)

	# Intent classification
	_assert_true(STS.is_attack_intent(STS.IntentType.ATTACK))
	_assert_true(STS.is_attack_intent(STS.IntentType.ATTACK_BUFF))
	_assert_true(STS.is_attack_intent(STS.IntentType.ATTACK_DEBUFF))
	_assert_true(STS.is_attack_intent(STS.IntentType.ATTACK_DEFEND))
	_assert_false(STS.is_attack_intent(STS.IntentType.DEFEND))
	_assert_false(STS.is_attack_intent(STS.IntentType.BUFF))
	_assert_false(STS.is_attack_intent(STS.IntentType.DEBUFF))
	_assert_false(STS.is_attack_intent(STS.IntentType.STRONG_DEBUFF))
	_assert_false(STS.is_attack_intent(STS.IntentType.SLEEP))
	_assert_false(STS.is_attack_intent(STS.IntentType.STUN))
	_assert_false(STS.is_attack_intent(STS.IntentType.ESCAPE))
	_assert_false(STS.is_attack_intent(STS.IntentType.UNKNOWN))

	for lv: int in range(0, 21):
		_assert_false(STS.get_ascension_description_cn(lv).is_empty(), "Missing ascension desc for A%d" % lv)
	_end_test()


func _test_sts_ascension_a0_to_a20() -> void:
	_begin_test("sts_ascension_rules_a0_to_a20")
	# A1: Elite spawn multiplier 1.6x
	_assert_approx(STS.get_elite_spawn_multiplier(0), 1.0)
	_assert_approx(STS.get_elite_spawn_multiplier(1), 1.6)

	# A2/A3/A4: Enemy damage buff thresholds
	_assert_false(STS.is_enemy_damage_buffed(STS.EnemyCategory.NORMAL, 1))
	_assert_true(STS.is_enemy_damage_buffed(STS.EnemyCategory.NORMAL, 2))
	_assert_false(STS.is_enemy_damage_buffed(STS.EnemyCategory.ELITE, 2))
	_assert_true(STS.is_enemy_damage_buffed(STS.EnemyCategory.ELITE, 3))
	_assert_false(STS.is_enemy_damage_buffed(STS.EnemyCategory.BOSS, 3))
	_assert_true(STS.is_enemy_damage_buffed(STS.EnemyCategory.BOSS, 4))

	# A5: Boss heal missing ratio
	_assert_approx(STS.get_boss_heal_missing_ratio(4), 1.0)
	_assert_approx(STS.get_boss_heal_missing_ratio(5), 0.75)

	# A6: Start with 10% HP lost (MathUtils.round(max_hp * 0.9))
	_assert_eq(STS.get_starting_hp(STS.CharacterClass.IRONCLAD, 5), 80)
	_assert_eq(STS.get_starting_hp(STS.CharacterClass.IRONCLAD, 6), 72)
	_assert_eq(STS.get_starting_hp(STS.CharacterClass.SILENT, 6), 63)
	_assert_eq(STS.get_starting_hp(STS.CharacterClass.DEFECT, 6), 68)
	_assert_eq(STS.get_starting_hp(STS.CharacterClass.WATCHER, 6), 65)

	# A7/A8/A9: Enemy HP buff thresholds
	_assert_false(STS.is_enemy_hp_buffed(STS.EnemyCategory.NORMAL, 6))
	_assert_true(STS.is_enemy_hp_buffed(STS.EnemyCategory.NORMAL, 7))
	_assert_false(STS.is_enemy_hp_buffed(STS.EnemyCategory.ELITE, 7))
	_assert_true(STS.is_enemy_hp_buffed(STS.EnemyCategory.ELITE, 8))
	_assert_false(STS.is_enemy_hp_buffed(STS.EnemyCategory.BOSS, 8))
	_assert_true(STS.is_enemy_hp_buffed(STS.EnemyCategory.BOSS, 9))

	# A10: Ascender's Bane added
	_assert_false(STS.get_starting_deck_ids(STS.CharacterClass.IRONCLAD, 9).has("ascenders_bane"))
	_assert_true(STS.get_starting_deck_ids(STS.CharacterClass.IRONCLAD, 10).has("ascenders_bane"))
	_assert_eq(STS.get_starting_deck_ids(STS.CharacterClass.IRONCLAD, 10).size(), 11)

	# A11: Potion slots 3 -> 2
	_assert_eq(STS.get_starting_potion_slots(10), 3)
	_assert_eq(STS.get_starting_potion_slots(11), 2)

	# A12: Upgraded card reward chance halved
	_assert_approx(STS.get_upgraded_card_chance(1, 0), 0.0)
	_assert_approx(STS.get_upgraded_card_chance(1, 12), 0.0)
	_assert_approx(STS.get_upgraded_card_chance(2, 11), 0.25)
	_assert_approx(STS.get_upgraded_card_chance(2, 12), 0.125)
	_assert_approx(STS.get_upgraded_card_chance(3, 11), 0.50)
	_assert_approx(STS.get_upgraded_card_chance(3, 12), 0.25)
	_assert_approx(STS.get_upgraded_card_chance(4, 12), 0.25)

	# A13: Boss gold 0.75x
	_assert_approx(STS.get_boss_gold_multiplier(12), 1.0)
	_assert_approx(STS.get_boss_gold_multiplier(13), 0.75)

	# A14: Lower max HP + combined A6 starting HP
	_assert_eq(STS.get_starting_max_hp(STS.CharacterClass.IRONCLAD, 13), 80)
	_assert_eq(STS.get_starting_max_hp(STS.CharacterClass.IRONCLAD, 14), 75)
	_assert_eq(STS.get_starting_max_hp(STS.CharacterClass.SILENT, 14), 66)
	_assert_eq(STS.get_starting_max_hp(STS.CharacterClass.DEFECT, 14), 71)
	_assert_eq(STS.get_starting_max_hp(STS.CharacterClass.WATCHER, 14), 68)
	_assert_eq(STS.get_starting_hp(STS.CharacterClass.IRONCLAD, 14), 68)
	_assert_eq(STS.get_starting_hp(STS.CharacterClass.SILENT, 14), 59)
	_assert_eq(STS.get_starting_hp(STS.CharacterClass.DEFECT, 14), 64)
	_assert_eq(STS.get_starting_hp(STS.CharacterClass.WATCHER, 14), 61)

	# A15: Unfavorable events
	_assert_false(STS.is_unfavorable_events(14))
	_assert_true(STS.is_unfavorable_events(15))

	# A16: Shop prices +10%
	_assert_approx(STS.get_shop_price_multiplier(15), 1.0)
	_assert_approx(STS.get_shop_price_multiplier(16), 1.1)

	# A17/A18/A19: Enemy AI buff thresholds
	_assert_false(STS.is_enemy_ai_buffed(STS.EnemyCategory.NORMAL, 16))
	_assert_true(STS.is_enemy_ai_buffed(STS.EnemyCategory.NORMAL, 17))
	_assert_false(STS.is_enemy_ai_buffed(STS.EnemyCategory.ELITE, 17))
	_assert_true(STS.is_enemy_ai_buffed(STS.EnemyCategory.ELITE, 18))
	_assert_false(STS.is_enemy_ai_buffed(STS.EnemyCategory.BOSS, 18))
	_assert_true(STS.is_enemy_ai_buffed(STS.EnemyCategory.BOSS, 19))

	# A20: Double Act 3 Boss
	_assert_false(STS.is_double_act3_boss(19))
	_assert_true(STS.is_double_act3_boss(20))
	_end_test()


func _test_spire_rng() -> void:
	_begin_test("spire_rng_determinism_and_base35_seed")
	_assert_eq(SpireRng.SEED_ALPHABET.length(), 35, "Base-35 alphabet length")
	_assert_eq(SpireRng.SEED_ALPHABET.find("O"), -1, "Letter O excluded from base-35 alphabet")

	# O -> 0 normalization & strip invalid chars
	_assert_eq(SpireRng.normalize_seed_string("  4a9o-2p!1m  "), "4A902P1M")
	var s1: int = SpireRng.seed_string_to_int("4A9O2P1M")
	var s2: int = SpireRng.seed_string_to_int("4a902p1m")
	var s3: int = SpireRng.seed_string_to_int("4A902P1N")
	_assert_eq(s1, s2, "Seed hashing must treat O and 0 identically and be case-insensitive")
	_assert_ne(s1, s3, "Distinct seeds should hash differently")
	_assert_ge(float(s1), 0.0)
	_assert_le(float(s1), float(SpireRng.MASK52))

	var gen: String = SpireRng.generate_seed_string(10)
	_assert_eq(gen.length(), 10)
	for i: int in range(gen.length()):
		_assert_ne(SpireRng.SEED_ALPHABET.find(gen.substr(i, 1)), -1, "Generated char must be in SEED_ALPHABET")

	# Same-seed determinism
	var a: SpireRng = SpireRng.new(s1)
	var b: SpireRng = SpireRng.new(s2)
	for _i: int in range(50):
		var ua: int = a.next_u32()
		var ub: int = b.next_u32()
		_assert_eq(ua, ub, "next_u32 sequence mismatch")
		_assert_ge(float(ua), 0.0)
		_assert_le(float(ua), float(SpireRng.MASK32))
	_assert_eq(a.counter, 50)

	for _i: int in range(50):
		var fa: float = a.randf()
		var fb: float = b.randf()
		_assert_approx(fa, fb, 0.0, "randf sequence mismatch")
		_assert_ge(fa, 0.0)
		_assert_true(fa < 1.0, "randf must be strictly < 1.0")

	# Edge cases for range / chance / pick / weighted_pick / shuffle
	_assert_eq(a.randi_range(7, 7), 7)
	for _i: int in range(30):
		var rv: int = a.randi_range(10, 3)
		_assert_ge(float(rv), 3.0)
		_assert_le(float(rv), 10.0)
	_assert_false(a.chance(0.0))
	_assert_false(a.chance(-0.5))
	_assert_true(a.chance(1.0))
	_assert_true(a.chance(1.5))
	_assert_null(a.pick([]))
	_assert_null(a.weighted_pick([], []))
	for _i: int in range(20):
		_assert_eq(a.weighted_pick(["zero", "only"], [0.0, 5.0]), "only")

	var arr1: Array = [1, 2, 3, 4, 5, 6, 7, 8]
	var arr2: Array = [1, 2, 3, 4, 5, 6, 7, 8]
	SpireRng.new(s1).shuffle_array(arr1)
	SpireRng.new(s1).shuffle_array(arr2)
	_assert_eq(arr1, arr2, "shuffle_array must be deterministic")
	var sorted_arr: Array = arr1.duplicate()
	sorted_arr.sort()
	_assert_eq(sorted_arr, [1, 2, 3, 4, 5, 6, 7, 8], "shuffle_array must preserve elements")

	# copy(), JSON round-trip to_dict/from_dict, and counter-only replay
	var snap_rng: SpireRng = SpireRng.new(s1)
	for _i: int in range(25):
		snap_rng.next_u32()
	var copied: SpireRng = snap_rng.copy()
	var json_dict: Dictionary = _json_roundtrip_dict(snap_rng.to_dict())
	var restored: SpireRng = SpireRng.from_dict(json_dict)
	var replayed: SpireRng = SpireRng.from_dict({"seed": s1, "counter": 25})
	for _i: int in range(20):
		var v_orig: int = snap_rng.next_u32()
		_assert_eq(copied.next_u32(), v_orig, "copy() stream diverged")
		_assert_eq(restored.next_u32(), v_orig, "JSON from_dict() stream diverged")
		_assert_eq(replayed.next_u32(), v_orig, "counter replay from_dict() stream diverged")
	_end_test()


func _test_run_rng_suite() -> void:
	_begin_test("run_rng_suite_streams_and_serialization")
	_assert_eq(RunRngSuite.STREAM_NAMES.size(), 13, "Should expose 13 independent RNG streams")

	var s_a: RunRngSuite = RunRngSuite.new("9O2K7P1M")
	var s_b: RunRngSuite = RunRngSuite.new("902K7P1M")
	_assert_eq(s_a.seed_str, "902K7P1M")
	_assert_eq(s_a.base_seed, s_b.base_seed)

	# Stream independence: stepping `card` must not affect `map` or `monster`
	for _i: int in range(100):
		s_a.card.next_u32()
	_assert_eq(s_a.map.next_u32(), s_b.map.next_u32(), "card stream polluted map stream")
	_assert_eq(s_a.monster.next_u32(), s_b.monster.next_u32(), "card stream polluted monster stream")

	# Distinctness across streams
	var seen_first: Dictionary = {}
	var fresh: RunRngSuite = RunRngSuite.new("4A9K2P1M")
	for name: String in RunRngSuite.STREAM_NAMES:
		var st: SpireRng = fresh.get_stream(name)
		_assert_not_null(st, "Missing stream: %s" % name)
		var val: int = st.next_u32()
		_assert_false(seen_first.has(val), "Two RNG streams produced identical initial output (%s)" % name)
		seen_first[val] = name

	# Per-floor reseed resets only combat floor streams
	var next_relic_expected: int = fresh.relic.copy().next_u32()
	fresh.reseed_floor_streams(5)
	var f5_shuffle: int = fresh.shuffle.next_u32()
	var f5_ai: int = fresh.ai.next_u32()
	fresh.reseed_floor_streams(5)
	_assert_eq(fresh.shuffle.next_u32(), f5_shuffle, "Same-floor shuffle reseed must be deterministic")
	_assert_eq(fresh.ai.next_u32(), f5_ai, "Same-floor ai reseed must be deterministic")
	fresh.reseed_floor_streams(6)
	_assert_ne(fresh.shuffle.next_u32(), f5_shuffle, "Different floor should yield distinct shuffle stream")
	_assert_eq(fresh.relic.next_u32(), next_relic_expected, "reseed_floor_streams must not alter relic stream")

	# Per-act map reseed
	fresh.reseed_map_for_act(2)
	var m_act2: int = fresh.map.next_u32()
	fresh.reseed_map_for_act(3)
	var m_act3: int = fresh.map.next_u32()
	_assert_ne(m_act2, m_act3, "Different acts should yield distinct map streams")

	# Full JSON round-trip
	var raw: Dictionary = _json_roundtrip_dict(fresh.to_dict())
	var restored: RunRngSuite = RunRngSuite.from_dict(raw)
	_assert_eq(restored.seed_str, fresh.seed_str)
	_assert_eq(restored.base_seed, fresh.base_seed)
	for name: String in RunRngSuite.STREAM_NAMES:
		var orig_st: SpireRng = fresh.get_stream(name)
		var rest_st: SpireRng = restored.get_stream(name)
		_assert_eq(rest_st.counter, orig_st.counter, "counter mismatch for stream %s" % name)
		_assert_eq(rest_st.next_u32(), orig_st.next_u32(), "next_u32 mismatch for stream %s" % name)
	_end_test()


func _test_run_state_roundtrip() -> void:
	_begin_test("run_state_full_serialization_roundtrip")
	var rs: RunState = RunState.new()
	rs.rng = RunRngSuite.new("SLJT2026A")
	rs.seed_str = rs.rng.seed_str
	rs.character_class = STS.CharacterClass.WATCHER
	rs.ascension = 20
	rs.act = 3
	rs.floor_num = 48
	rs.max_hp = 68
	rs.hp = 41
	rs.gold = 321
	rs.potion_slots = 4
	rs.potions = ["fire_potion", "", "fairy_in_a_bottle", ""]
	rs.relics = ["pure_water", "wing_boots", "membership_card", "the_courier"]
	rs.relic_counters = {"wing_boots": 2, "happy_flower": 1}

	var c1: CardInstance = CardInstance.new("eruption", 1, 500)
	c1.bottled_type = "flame"
	var c2: CardInstance = CardInstance.new("ritual_dagger", 1, 505)
	c2.misc_value = 27
	rs.master_deck = [c1, c2]
	rs.card_remove_count = 2
	rs.has_ruby_key = true
	rs.has_emerald_key = false
	rs.has_sapphire_key = true

	var n0: MapNodeData = MapNodeData.new(1, 0, STS.RoomType.MONSTER)
	n0.add_next(2)
	n0.visited = true
	n0.jitter_offset = Vector2(3.5, -2.25)
	var n1: MapNodeData = MapNodeData.new(2, 1, STS.RoomType.ELITE)
	n1.add_prev(1)
	n1.is_burning_elite = true
	var n2: MapNodeData = MapNodeData.new(4, 1, STS.RoomType.SHOP)
	rs.act_map = [n0, n1, n2]
	rs.current_node_pos = Vector2i(1, 0)
	rs.visited_nodes = [Vector2i(1, 0)]

	rs.boss_id = "awakened_one"
	rs.second_boss_id = "time_eater"
	rs.defeated_first_a20_boss = true
	rs.boss_pool_used = ["slime_boss", "the_champ", "awakened_one", "time_eater"]
	rs.seen_relics = ["pure_water", "wing_boots"]
	rs.seen_events = ["neow", "big_fish"]
	rs.recent_monsters = ["jaw_worm_1"]
	rs.recent_elites = ["reptomancer"]
	rs.monster_fights_in_act = 7
	rs.card_rarity_offset = 12
	rs.potion_chance = 60
	rs.event_monster_chance = 0.20
	rs.event_shop_chance = 0.06
	rs.event_treasure_chance = 0.04
	rs.current_room_type = STS.RoomType.REST
	rs.current_room_data = {"node_pos": [1, 0], "rested": true}
	rs.room_completed = true
	rs.is_burning_elite = true
	rs.neow_bonus = "GAIN_100_GOLD"
	rs.neow_cost = "NONE"
	rs.flags = {"maw_bank_active": false, "lizard_tail_used": true}
	rs.stats["enemies_killed"] = 33
	rs.stats["path_taken"] = ["M", "E", "R"]
	rs.rng.card.next_u32()
	rs.rng.relic.next_u32()

	# Helper assertions prior to serialization
	_assert_false(rs.has_all_keys())
	_assert_eq(rs.get_first_empty_potion_slot(), 1)
	_assert_eq(rs.get_potion_count(), 2)
	_assert_approx(rs.get_hp_ratio(), 41.0 / 68.0, 0.0001)
	# Remove cost: (75 + 2*25 = 125) * 0.5 (floor=62) * 0.8 (floor=49)
	_assert_eq(rs.get_card_remove_cost(), 49)
	# Wing boots allows jumping to both row-1 nodes (2,1) and (4,1)
	_assert_eq(rs.get_available_next_nodes().size(), 2)
	_assert_false(rs.is_wing_boots_jump(Vector2i(2, 1)))
	_assert_true(rs.is_wing_boots_jump(Vector2i(4, 1)))

	# JSON round-trip
	var payload: Dictionary = _json_roundtrip_dict(rs.to_dict())
	var rs2: RunState = RunState.from_dict(payload)

	_assert_eq(rs2.save_version, STS.SAVE_VERSION)
	_assert_eq(rs2.seed_str, rs.seed_str)
	_assert_eq(rs2.character_class, STS.CharacterClass.WATCHER)
	_assert_eq(rs2.ascension, 20)
	_assert_eq(rs2.act, 3)
	_assert_eq(rs2.floor_num, 48)
	_assert_eq(rs2.hp, 41)
	_assert_eq(rs2.max_hp, 68)
	_assert_eq(rs2.gold, 321)
	_assert_eq(rs2.potion_slots, 4)
	_assert_eq(rs2.potions.size(), 4)
	_assert_eq(rs2.potions[0], "fire_potion")
	_assert_eq(rs2.potions[2], "fairy_in_a_bottle")
	_assert_eq(rs2.relics.size(), 4)
	_assert_eq(rs2.get_relic_counter("wing_boots"), 2)
	_assert_eq(rs2.get_relic_counter("happy_flower"), 1)
	_assert_eq(rs2.master_deck.size(), 2)
	_assert_eq(rs2.master_deck[0].uid, 500)
	_assert_eq(rs2.master_deck[0].bottled_type, "flame")
	_assert_eq(rs2.master_deck[1].uid, 505)
	_assert_eq(rs2.master_deck[1].misc_value, 27)
	# Verify CardInstance UID generator synced past 505
	var c_new: CardInstance = CardInstance.new("strike_p")
	_assert_gt(float(c_new.uid), 505.0, "sync_next_uid must prevent UID collisions after load")

	_assert_eq(rs2.card_remove_count, 2)
	_assert_true(rs2.has_ruby_key)
	_assert_false(rs2.has_emerald_key)
	_assert_true(rs2.has_sapphire_key)
	_assert_eq(rs2.act_map.size(), 3)
	_assert_approx(rs2.act_map[0].jitter_offset.x, 3.5)
	_assert_approx(rs2.act_map[0].jitter_offset.y, -2.25)
	_assert_true(rs2.act_map[1].is_burning_elite)
	_assert_eq(rs2.current_node_pos, Vector2i(1, 0))
	_assert_eq(rs2.visited_nodes.size(), 1)
	_assert_eq(rs2.boss_id, "awakened_one")
	_assert_eq(rs2.second_boss_id, "time_eater")
	_assert_true(rs2.defeated_first_a20_boss)
	_assert_eq(rs2.boss_pool_used.size(), 4)
	_assert_eq(rs2.seen_relics.size(), 2)
	_assert_eq(rs2.seen_events.size(), 2)
	_assert_eq(rs2.recent_monsters.size(), 1)
	_assert_eq(rs2.recent_elites.size(), 1)
	_assert_eq(rs2.monster_fights_in_act, 7)
	_assert_eq(rs2.card_rarity_offset, 12)
	_assert_eq(rs2.potion_chance, 60)
	_assert_approx(rs2.event_monster_chance, 0.20)
	_assert_approx(rs2.event_shop_chance, 0.06)
	_assert_approx(rs2.event_treasure_chance, 0.04)
	_assert_eq(rs2.current_room_type, STS.RoomType.REST)
	_assert_true(bool(rs2.current_room_data.get("rested", false)))
	_assert_true(rs2.room_completed)
	_assert_true(rs2.is_burning_elite)
	_assert_eq(rs2.neow_bonus, "GAIN_100_GOLD")
	_assert_eq(rs2.neow_cost, "NONE")
	_assert_true(bool(rs2.flags.get("lizard_tail_used", false)))
	_assert_eq(int(rs2.stats.get("enemies_killed", 0)), 33)
	_assert_eq(rs2.rng.card.next_u32(), rs.rng.card.next_u32(), "RunState RNG card stream mismatch")
	_assert_eq(rs2.rng.relic.next_u32(), rs.rng.relic.next_u32(), "RunState RNG relic stream mismatch")

	# Smiling mask overrides card remove cost to 50
	rs2.relics.append("smiling_mask")
	_assert_eq(rs2.get_card_remove_cost(), STS.SMILING_MASK_REMOVE_COST)
	_end_test()


func _test_save_manager_atomic_and_backup() -> void:
	var sm: Node = _get_autoload("SaveManager")
	if sm == null:
		_skip("save_manager_atomic_roundtrip", "SaveManager autoload missing")
		return

	_begin_test("save_manager_atomic_roundtrip_and_backup")
	var orig_path: String = str(sm.get("save_path"))
	var test_path: String = _scratch.path_join("_sljt_test_current_run.json")
	sm.set("save_path", test_path)
	sm.call("delete_save")
	_assert_false(bool(sm.call("has_save")), "has_save should be false after cleanup")

	var rs1: RunState = RunState.new()
	rs1.rng = RunRngSuite.new("SAVE1TEST")
	rs1.seed_str = rs1.rng.seed_str
	rs1.character_class = STS.CharacterClass.SILENT
	rs1.ascension = 7
	rs1.hp = 55
	rs1.max_hp = 70
	rs1.gold = 123
	rs1.master_deck.append(CardInstance.new("neutralize", 1))
	_assert_true(bool(sm.call("save_run", rs1)), "First save_run should succeed")
	_assert_true(bool(sm.call("has_save")), "has_save should be true after save")

	var preview: Dictionary = sm.call("get_save_preview") as Dictionary
	_assert_eq(str(preview.get("seed_str", "")), "SAVE1TEST")
	_assert_eq(int(preview.get("gold", 0)), 123)
	_assert_eq(str(preview.get("character_name_cn", "")), "S-07")

	var loaded1: RunState = sm.call("load_run") as RunState
	_assert_not_null(loaded1, "load_run should return RunState")
	if loaded1 != null:
		_assert_eq(loaded1.hp, 55)
		_assert_eq(loaded1.gold, 123)
		_assert_eq(loaded1.master_deck.size(), 1)
		_assert_eq(loaded1.rng.map.next_u32(), rs1.rng.map.copy().next_u32())

	# Second save rotates rs1 into .bak
	var rs2: RunState = RunState.new()
	rs2.rng = RunRngSuite.new("SAVE2TEST")
	rs2.seed_str = rs2.rng.seed_str
	rs2.hp = 42
	rs2.max_hp = 80
	rs2.gold = 999
	_assert_true(bool(sm.call("save_run", rs2)), "Second save_run should succeed")

	# Corrupt primary file -> should recover rs1 from .bak
	var f: FileAccess = FileAccess.open(test_path, FileAccess.WRITE)
	if f != null:
		f.store_string("{\"version\": 1, \"checksum\": \"deadbeef\", \"data\": {\"save_version\": 1, \"seed_str\": \"BAD\", \"character_class\": 0, \"act\": 1, \"hp\": 1, \"max_hp\": 80, \"master_deck\": [], \"rng\": {}}}")
		f.close()
	var recovered: RunState = sm.call("load_run") as RunState
	_assert_not_null(recovered, "Should recover valid .bak when primary checksum fails")
	if recovered != null:
		_assert_eq(recovered.seed_str, "SAVE1TEST", "Recovered save should be previous backup")
		_assert_eq(recovered.gold, 123)

	_assert_true(bool(sm.call("delete_save")), "delete_save should succeed")
	_assert_false(bool(sm.call("has_save")), "has_save should be false after delete_save")
	sm.set("save_path", orig_path)
	_end_test()


func _test_game_settings_isolated() -> void:
	var gs: Node = _get_autoload("GameSettings")
	if gs == null:
		_skip("game_settings_isolated_roundtrip", "GameSettings autoload missing")
		return

	_begin_test("game_settings_isolated_roundtrip")
	var orig_sp: String = str(gs.get("settings_path"))
	var orig_hp: String = str(gs.get("history_path"))
	var orig_snap: Dictionary = gs.call("to_dict") as Dictionary
	var test_sp: String = _scratch.path_join("_sljt_test_settings.json")
	var test_hp: String = _scratch.path_join("_sljt_test_history.json")
	_remove_user_file(test_sp)
	_remove_user_file(test_hp)
	gs.set("settings_path", test_sp)
	gs.set("history_path", test_hp)

	gs.set("master_volume", 0.5)
	gs.set("sfx_volume", 0.8)
	gs.set("fast_mode", true)
	_assert_approx(float(gs.call("get_anim_scale")), 0.45)
	_assert_approx(float(gs.call("get_effective_sfx_volume")), 0.40)
	_assert_true(bool(gs.call("save_settings")))

	gs.set("master_volume", 0.1)
	gs.set("fast_mode", false)
	_assert_true(bool(gs.call("load_settings")))
	_assert_approx(float(gs.get("master_volume")), 0.5)
	_assert_true(bool(gs.get("fast_mode")))

	# Run history append + aggregate stats
	_assert_true(bool(gs.call("append_run_history", {
		"character_class": STS.CharacterClass.IRONCLAD,
		"victory": true,
		"heart_defeated": true,
		"score": 1800,
		"floor_reached": 55,
		"play_time_sec": 1200.0,
	})))
	_assert_true(bool(gs.call("append_run_history", {
		"character_class": STS.CharacterClass.SILENT,
		"victory": false,
		"heart_defeated": false,
		"score": 420,
		"floor_reached": 18,
		"play_time_sec": 300.0,
	})))
	var agg: Dictionary = gs.call("get_aggregate_stats") as Dictionary
	_assert_eq(int(agg.get("total_runs", 0)), 2)
	_assert_eq(int(agg.get("wins", 0)), 1)
	_assert_eq(int(agg.get("heart_kills", 0)), 1)
	_assert_eq(int(agg.get("best_score", 0)), 1800)
	_assert_approx(float(agg.get("win_rate", 0.0)), 0.5)
	_assert_true(bool(gs.call("clear_run_history")))

	# Restore original settings in memory and remove test files
	_remove_user_file(test_sp)
	_remove_user_file(test_sp + ".tmp")
	_remove_user_file(test_hp)
	_remove_user_file(test_hp + ".tmp")
	gs.set("settings_path", orig_sp)
	gs.set("history_path", orig_hp)
	gs.set("master_volume", float(orig_snap.get("master_volume", 0.85)))
	gs.set("sfx_volume", float(orig_snap.get("sfx_volume", 0.90)))
	gs.set("bgm_volume", float(orig_snap.get("bgm_volume", 0.65)))
	gs.set("fast_mode", bool(orig_snap.get("fast_mode", false)))
	_end_test()


func _test_theme_factory() -> void:
	_begin_test("theme_factory_cn_font_and_styles")
	var reg_font: SystemFont = ThemeFactory.get_cn_font(false)
	var bold_font: SystemFont = ThemeFactory.get_cn_font(true)
	_assert_not_null(reg_font)
	_assert_not_null(bold_font)
	for character: String in "垂直城塞钢印针剂磁带共工":
		_assert_true(reg_font.has_char(character.unicode_at(0)), "Missing Chinese glyph: " + character)
	_assert_eq(reg_font.font_weight, 400)
	_assert_eq(bold_font.font_weight, 700)
	_assert_true(reg_font.font_names.has("PingFang SC"))
	_assert_true(reg_font.font_names.has("Noto Sans CJK SC"))
	_assert_true(reg_font.font_names.has("Microsoft YaHei"))

	var theme: Theme = ThemeFactory.build_global_theme()
	_assert_not_null(theme)
	_assert_not_null(ThemeFactory.create_panel_style())
	_assert_not_null(ThemeFactory.create_button_style())
	_assert_not_null(ThemeFactory.create_card_style(STS.CardColor.RED, STS.CardRarity.RARE, true, false))
	_assert_not_null(ThemeFactory.create_tooltip_style())
	var hp_styles: Dictionary = ThemeFactory.create_hp_bar_styles()
	_assert_has(hp_styles, "bg")
	_assert_has(hp_styles, "fill")
	_end_test()


func _test_run_manager_mechanics() -> void:
	var rm: Node = _get_autoload("RunManager")
	var sm: Node = _get_autoload("SaveManager")
	var gs: Node = _get_autoload("GameSettings")
	if rm == null or sm == null or gs == null:
		_skip("run_manager_mechanics", "Required autoload missing")
		return

	_begin_test("run_manager_lifecycle_and_mechanics")
	var orig_sp: String = str(gs.get("settings_path"))
	var orig_hp: String = str(gs.get("history_path"))
	var orig_save: String = str(sm.get("save_path"))
	var test_sp: String = _scratch.path_join("_sljt_test_rm_settings.json")
	var test_hp: String = _scratch.path_join("_sljt_test_rm_history.json")
	var test_save: String = _scratch.path_join("_sljt_test_rm_run.json")
	gs.set("settings_path", test_sp)
	gs.set("history_path", test_hp)
	sm.set("save_path", test_save)

	# A10 Ironclad start
	var r1: RunState = rm.call("start_new_run", STS.CharacterClass.IRONCLAD, 10, "RMTEST1", false) as RunState
	_assert_not_null(r1)
	_assert_eq(r1.max_hp, 80)
	_assert_eq(r1.hp, 72)
	_assert_eq(r1.gold, 99)
	_assert_eq(r1.potion_slots, 3)
	_assert_eq(r1.master_deck.size(), 11)
	_assert_true(bool(rm.call("has_relic", "burning_blood")))

	# Unremovable curse check
	var bane: CardInstance = null
	for c: CardInstance in r1.master_deck:
		if c.def_id == "ascenders_bane":
			bane = c
			break
	_assert_not_null(bane, "A10 starter deck must contain ascenders_bane")
	if bane != null:
		_assert_false(bool(rm.call("can_remove_card", bane)))
		_assert_false(bool(rm.call("remove_card_from_deck", bane, false, false)))

	# Keys
	_assert_true(bool(rm.call("grant_key", STS.KeyType.RUBY)))
	_assert_false(bool(rm.call("grant_key", STS.KeyType.RUBY)), "Duplicate key grant should return false")
	_assert_true(bool(rm.call("grant_key", STS.KeyType.EMERALD)))
	_assert_true(bool(rm.call("grant_key", STS.KeyType.SAPPHIRE)))
	_assert_true(r1.has_all_keys())

	# Gold & Ectoplasm
	rm.call("modify_gold", 51)
	_assert_eq(r1.gold, 150)
	rm.call("modify_gold", -200)
	_assert_eq(r1.gold, 0)
	rm.call("add_relic", "ectoplasm", false)
	rm.call("modify_gold", 100)
	_assert_eq(r1.gold, 0, "ectoplasm must block gold gain")

	# Healing & Magic Flower & Mark of the Bloom
	r1.hp = 40
	var h1: int = int(rm.call("heal_player", 10, false))
	_assert_eq(h1, 10)
	_assert_eq(r1.hp, 50)
	rm.call("add_relic", "magic_flower", false)
	var h2: int = int(rm.call("heal_player", 10, true))
	_assert_eq(h2, 15, "magic_flower should boost in-combat healing by 1.5x")
	_assert_eq(r1.hp, 65)

	# Potions + Tungsten Rod + Fairy in a Bottle + Lizard Tail + Sozu
	var slot: int = int(rm.call("add_potion", "fairy_in_a_bottle"))
	_assert_eq(slot, 0)
	rm.call("add_relic", "tungsten_rod", false)
	rm.call("damage_player_outside_combat", 6, "测试")
	_assert_eq(r1.hp, 60, "tungsten_rod should reduce HP loss by 1")
	rm.call("damage_player_outside_combat", 100, "致命测试")
	_assert_eq(r1.hp, 24, "fairy_in_a_bottle should revive to floor(80 * 0.3) = 24")
	_assert_false(bool(rm.call("has_potion", "fairy_in_a_bottle")))

	rm.call("add_relic", "lizard_tail", false)
	rm.call("damage_player_outside_combat", 100, "致命测试2")
	_assert_eq(r1.hp, 40, "lizard_tail should revive to floor(80 * 0.5) = 40")

	rm.call("add_relic", "mark_of_the_bloom", false)
	_assert_eq(int(rm.call("heal_player", 20, false)), 0, "mark_of_the_bloom must block healing")
	rm.call("add_relic", "sozu", false)
	_assert_eq(int(rm.call("add_potion", "fire_potion")), -1, "sozu must block adding potions")

	# Rarity offset clamp (-5 .. +40)
	r1.card_rarity_offset = 39
	rm.call("record_card_rarity_roll", STS.CardRarity.COMMON)
	_assert_eq(r1.card_rarity_offset, 40)
	rm.call("record_card_rarity_roll", STS.CardRarity.COMMON)
	_assert_eq(r1.card_rarity_offset, 40, "card_rarity_offset must clamp at +40")
	rm.call("record_card_rarity_roll", STS.CardRarity.RARE)
	_assert_eq(r1.card_rarity_offset, -5, "RARE roll must reset card_rarity_offset to -5")

	# Cleanup state & temp files
	rm.set("run", null)
	rm.set("is_run_active", false)
	sm.call("delete_save")
	_remove_user_file(test_sp)
	_remove_user_file(test_sp + ".tmp")
	_remove_user_file(test_hp)
	_remove_user_file(test_hp + ".tmp")
	gs.set("settings_path", orig_sp)
	gs.set("history_path", orig_hp)
	sm.set("save_path", orig_save)
	_end_test()


# ---------------------------------------------------------------------------
# Suite: models (CardDef, CardInstance, RelicDef, PotionDef, PowerDef,
#                EnemyDef, IntentData, EventDef, MapNodeData)
# ---------------------------------------------------------------------------

func _suite_models() -> void:
	var model_files: PackedStringArray = [
		"res://scripts/models/card_def.gd",
		"res://scripts/models/card_instance.gd",
		"res://scripts/models/relic_def.gd",
		"res://scripts/models/potion_def.gd",
		"res://scripts/models/power_def.gd",
		"res://scripts/models/enemy_def.gd",
		"res://scripts/models/intent_data.gd",
		"res://scripts/models/event_def.gd",
		"res://scripts/models/map_node_data.gd",
	]
	var existing: int = 0
	for p: String in model_files:
		if ResourceLoader.exists(p):
			existing += 1
	if existing == 0:
		_skip("models_suite", "scripts/models/*.gd not yet created by architect")
		return

	_begin_test("models_instantiate")
	for p: String in model_files:
		if not ResourceLoader.exists(p):
			_fail("Missing model script: %s" % p)
			continue
		var scr: GDScript = _load_script(p)
		_assert_not_null(scr, "Failed to load %s" % p)
		if scr != null and scr.can_instantiate():
			var inst: Variant = scr.new()
			_assert_not_null(inst, "Failed to instantiate %s" % p)
	_end_test()

	_test_card_def_searing_blow_and_scaling()
	_test_card_def_upgrade_flags_and_cost()
	_test_card_def_placeholder_formatting()
	_test_card_instance_lifecycle()
	_test_other_model_defs()


func _test_card_def_searing_blow_and_scaling() -> void:
	_begin_test("card_def_searing_blow_formula")
	var sb: CardDef = CardDef.from_dict({
		"id": "searing_blow",
		"name_cn": "灼热攻击",
		"color": STS.CardColor.RED,
		"type": STS.CardType.ATTACK,
		"rarity": STS.CardRarity.UNCOMMON,
		"cost": 2,
		"base_damage": 12,
		"up_damage": 4,
		"multi_upgrade": true,
		"description_cn": "造成 !D! 点伤害。可被多次升级。",
	})
	# Official 1:1 Searing Blow progression: 12 + n*(n+7)/2
	var expected: Dictionary = {0: 12, 1: 16, 2: 21, 3: 27, 4: 34, 5: 42, 6: 51, 10: 97}
	for lv_var: Variant in expected.keys():
		var lv: int = int(lv_var)
		_assert_eq(sb.get_damage(lv), int(expected[lv]), "Searing Blow +%d damage mismatch" % lv)

	# Generic multi_upgrade scales linearly
	var lin: CardDef = CardDef.from_dict({
		"id": "custom_multi",
		"base_damage": 5,
		"up_damage": 3,
		"base_block": 4,
		"up_block": 2,
		"multi_upgrade": true,
	})
	_assert_eq(lin.get_damage(4), 17)
	_assert_eq(lin.get_block(3), 10)

	# Normal card ignores upgrade_level > 1 for stat scaling
	var strike: CardDef = CardDef.from_dict({
		"id": "strike_r",
		"base_damage": 6,
		"up_damage": 3,
		"hits": 1,
		"up_hits": 1,
	})
	_assert_eq(strike.get_damage(0), 6)
	_assert_eq(strike.get_damage(1), 9)
	_assert_eq(strike.get_damage(5), 9)
	_assert_eq(strike.get_hits(0), 1)
	_assert_eq(strike.get_hits(1), 2)
	_end_test()


func _test_card_def_upgrade_flags_and_cost() -> void:
	_begin_test("card_def_upgrade_flags_and_cost")
	# exhaust=true WITHOUT up_exhaust must stay true after upgrade (setter must NOT auto-fire on init!)
	var stay_exhaust: CardDef = CardDef.from_dict({
		"id": "offering",
		"exhaust": true,
		"ethereal": true,
		"cost": 0,
	})
	_assert_true(stay_exhaust.is_exhaust(0))
	_assert_true(stay_exhaust.is_exhaust(1), "exhaust must persist on upgrade when up_exhaust is omitted")
	_assert_true(stay_exhaust.is_ethereal(0))
	_assert_true(stay_exhaust.is_ethereal(1), "ethereal must persist on upgrade when up_ethereal is omitted")

	# Limit Break+: exhaust=true, up_exhaust=false removes exhaust on upgrade
	var limit_break: CardDef = CardDef.from_dict({
		"id": "limit_break",
		"exhaust": true,
		"up_exhaust": false,
		"ethereal": true,
		"up_ethereal": false,
		"innate": false,
		"up_innate": true,
		"retain": false,
		"up_retain": true,
		"cost": 1,
		"upgraded_cost": 0,
		"effects": [{"op": "double_strength"}],
		"upgraded_effects": [{"op": "double_strength", "mult": 2}],
		"special_tags": ["playable_cond:only_attacks", "strike"],
	})
	_assert_true(limit_break.is_exhaust(0))
	_assert_false(limit_break.is_exhaust(1), "up_exhaust=false should remove exhaust on upgrade")
	_assert_false(limit_break.is_ethereal(1), "up_ethereal=false should remove ethereal on upgrade")
	_assert_false(limit_break.is_innate(0))
	_assert_true(limit_break.is_innate(1), "up_innate=true should add innate on upgrade")
	_assert_false(limit_break.is_retain(0))
	_assert_true(limit_break.is_retain(1), "up_retain=true should add retain on upgrade")
	_assert_eq(limit_break.get_cost(0), 1)
	_assert_eq(limit_break.get_cost(1), 0)
	_assert_eq(limit_break.get_effects(0).size(), 1)
	_assert_eq(int(limit_break.get_effects(1)[0].get("mult", 0)), 2)
	_assert_true(limit_break.has_tag("strike"))
	_assert_eq(limit_break.get_playable_condition(), "only_attacks")

	# Unchanged, X-cost, and unplayable cost handling
	var x_card: CardDef = CardDef.from_dict({"id": "whirlwind", "cost": STS.COST_X})
	_assert_eq(x_card.get_cost(0), STS.COST_X)
	_assert_eq(x_card.get_cost(1), STS.COST_X)
	var unp: CardDef = CardDef.from_dict({"id": "reflex", "cost": STS.COST_UNPLAYABLE})
	_assert_eq(unp.get_cost(0), STS.COST_UNPLAYABLE)
	_assert_true(unp.unplayable)
	_end_test()


func _test_card_def_placeholder_formatting() -> void:
	_begin_test("card_def_placeholder_formatting")
	var def: CardDef = CardDef.from_dict({
		"id": "test_fmt",
		"base_damage": 6,
		"up_damage": 3,
		"base_block": 5,
		"up_block": 2,
		"base_magic": 2,
		"up_magic": 1,
		"base_magic2": 4,
		"up_magic2": 2,
		"hits": 2,
		"up_hits": 1,
		"description_cn": "造成 !D!×!H! 伤害，获得 !B! 格挡，施加 !M! 易伤与 !M2! 虚弱。",
		"upgraded_description_cn": "固有。造成 !D!×!H! 伤害，获得 !B! 格挡，施加 !M! 易伤与 !M2! 虚弱。",
	})
	_assert_eq(
		def.format_description(0),
		"造成 6×2 伤害，获得 5 格挡，施加 2 易伤与 4 虚弱。"
	)
	_assert_eq(
		def.format_description(1),
		"固有。造成 9×3 伤害，获得 7 格挡，施加 3 易伤与 6 虚弱。"
	)
	# Dynamic BBCode coloring: damage increased (green), block decreased (red), magic unchanged (plain)
	var bb: String = def.format_description(0, 12, 3, 2, 6, true)
	_assert_true(bb.find("[color=#6be675]12[/color]") != -1, "Boosted damage should be green")
	_assert_true(bb.find("[color=#f26d6d]3[/color]") != -1, "Reduced block should be red")
	_assert_true(bb.find("施加 2 易伤") != -1, "Unchanged magic should have no color tag")
	_assert_true(bb.find("[color=#6be675]6[/color]") != -1, "Boosted magic2 (!M2!) must not be broken by !M!")
	_end_test()


func _test_card_instance_lifecycle() -> void:
	_begin_test("card_instance_upgrade_clone_and_persistence")
	var strike_def: CardDef = CardDef.from_dict({
		"id": "strike_r",
		"name_cn": "单发点射",
		"type": STS.CardType.ATTACK,
		"cost": 1,
		"base_damage": 6,
		"up_damage": 3,
	})
	var sb_def: CardDef = CardDef.from_dict({
		"id": "searing_blow",
		"name_cn": "灼热攻击",
		"type": STS.CardType.ATTACK,
		"cost": 2,
		"base_damage": 12,
		"multi_upgrade": true,
	})
	var burn_def: CardDef = CardDef.from_dict({
		"id": "burn",
		"name_cn": "灼伤",
		"type": STS.CardType.STATUS,
		"cost": STS.COST_UNPLAYABLE,
	})
	var reflex_def: CardDef = CardDef.from_dict({
		"id": "reflex",
		"name_cn": "本能反应",
		"type": STS.CardType.SKILL,
		"cost": STS.COST_UNPLAYABLE,
		"unplayable": true,
	})

	var ci: CardInstance = CardInstance.new("strike_r", 0)
	ci.set_def_cache(strike_def)
	_assert_eq(ci.master_uid, ci.uid)
	_assert_eq(ci.get_display_name(), "单发点射")
	_assert_true(ci.can_upgrade())
	_assert_true(ci.upgrade())
	_assert_eq(ci.upgrade_level, 1)
	_assert_eq(ci.get_display_name(), "单发点射+")
	_assert_false(ci.can_upgrade())
	_assert_false(ci.upgrade(), "Normal card must not upgrade past +1")

	# Multi-upgrade
	var sb: CardInstance = CardInstance.new("searing_blow", 0)
	sb.set_def_cache(sb_def)
	_assert_true(sb.upgrade())
	_assert_eq(sb.get_display_name(), "灼热攻击+1")
	_assert_true(sb.upgrade(3))
	_assert_eq(sb.upgrade_level, 4)
	_assert_eq(sb.get_display_name(), "灼热攻击+4")
	_assert_true(sb.can_upgrade())

	# Status cannot be upgraded by upgrade(), but Burn+ can be created directly
	var burn: CardInstance = CardInstance.new("burn", 0)
	burn.set_def_cache(burn_def)
	_assert_false(burn.can_upgrade())
	_assert_false(burn.upgrade())
	var burn_plus: CardInstance = CardInstance.new("burn", 1)
	burn_plus.set_def_cache(burn_def)
	_assert_eq(burn_plus.upgrade_level, 1)

	# Unplayable skill (Reflex) CAN upgrade
	var reflex: CardInstance = CardInstance.new("reflex", 0)
	reflex.set_def_cache(reflex_def)
	_assert_true(reflex.is_unplayable())
	_assert_true(reflex.can_upgrade())
	_assert_true(reflex.upgrade())
	_assert_eq(reflex.get_effective_cost(), STS.COST_UNPLAYABLE)

	# Effective cost override precedence
	sb.cost_override_combat = 3
	_assert_eq(sb.get_effective_cost(), 3)
	sb.cost_override_turn = 1
	_assert_eq(sb.get_effective_cost(), 1)
	sb.free_to_play_once = true
	_assert_eq(sb.get_effective_cost(), 0)
	sb.retain_this_turn = true
	sb.ethereal_this_turn = true
	sb.exhaust_this_turn = true
	_assert_true(sb.is_retain() and sb.is_ethereal() and sb.is_exhaust())
	sb.reset_turn_modifiers()
	_assert_eq(sb.get_effective_cost(), 3, "cost_override_combat must survive reset_turn_modifiers")
	_assert_false(sb.is_retain() or sb.is_ethereal() or sb.is_exhaust())
	sb.cost_override_turn = -5
	_assert_eq(sb.get_effective_cost(), 0, "Negative cost override must clamp to 0")

	# Bottled card forces innate; duplicate_for_combat vs duplicate_as_new
	sb.misc_value = 19
	sb.bottled_type = "flame"
	sb.combat_damage_bonus = 7
	_assert_true(sb.is_innate())

	var combat_copy: CardInstance = sb.duplicate_for_combat()
	_assert_ne(combat_copy.uid, sb.uid)
	_assert_eq(combat_copy.master_uid, sb.uid)
	_assert_eq(combat_copy.misc_value, 19)
	_assert_eq(combat_copy.bottled_type, "flame")
	_assert_eq(combat_copy.combat_damage_bonus, 0)
	_assert_eq(combat_copy.cost_override_combat, STS.COST_UNCHANGED)

	var brand_new: CardInstance = sb.duplicate_as_new()
	_assert_ne(brand_new.uid, sb.uid)
	_assert_eq(brand_new.master_uid, brand_new.uid)
	_assert_eq(brand_new.misc_value, 19)
	_assert_eq(brand_new.bottled_type, "")

	# Serialization round-trip
	var raw: Dictionary = _json_roundtrip_dict(sb.to_dict())
	var loaded: CardInstance = CardInstance.from_dict(raw)
	_assert_eq(loaded.uid, sb.uid)
	_assert_eq(loaded.def_id, "searing_blow")
	_assert_eq(loaded.upgrade_level, 4)
	_assert_eq(loaded.misc_value, 19)
	_assert_eq(loaded.bottled_type, "flame")
	_end_test()


func _test_other_model_defs() -> void:
	_begin_test("other_models_relic_potion_power_enemy_intent_event_map")
	# RelicDef
	var rel: RelicDef = RelicDef.from_dict({
		"id": "black_blood",
		"name_cn": "黑暗之血",
		"tier": STS.RelicTier.BOSS,
		"character_lock": STS.CharacterClass.IRONCLAD,
		"replaces_relic": "burning_blood",
		"allowed_acts": [1, 2],
		"has_counter": true,
		"default_counter": 3,
	})
	_assert_true(rel.matches_character(STS.CharacterClass.IRONCLAD))
	_assert_false(rel.matches_character(STS.CharacterClass.SILENT))
	_assert_true(rel.can_spawn_in_act(1))
	_assert_false(rel.can_spawn_in_act(3))
	_assert_eq(rel.replaces_relic, "burning_blood")
	_assert_eq(rel.default_counter, 3)

	# PotionDef (Sacred Bark 2x & placeholder substitution)
	var pot: PotionDef = PotionDef.from_dict({
		"id": "fire_potion",
		"name_cn": "火焰药水",
		"base_potency": 20,
		"scales_with_sacred_bark": true,
		"description_cn": "造成 {potency} 点伤害（!P!）。",
	})
	_assert_eq(pot.get_potency(false), 20)
	_assert_eq(pot.get_potency(true), 40)
	_assert_eq(pot.get_formatted_description(true), "造成 40 点伤害（40）。")
	var fixed_pot: PotionDef = PotionDef.from_dict({
		"id": "smoke_bomb",
		"base_potency": 1,
		"scales_with_sacred_bark": false,
	})
	_assert_eq(fixed_pot.get_potency(true), 1)

	# PowerDef
	var pw: PowerDef = PowerDef.from_dict({
		"id": "strength",
		"name_cn": "力量",
		"type": STS.PowerType.BUFF,
		"can_go_negative": true,
		"description_cn": "伤害变化 {amount}（绝对值 {abs_amount}）。",
	})
	_assert_eq(pw.get_formatted_description(-3), "伤害变化 -3（绝对值 3）。")

	# EnemyDef (A7 normal / A8 elite / A9 boss)
	var en_norm: EnemyDef = EnemyDef.from_dict({
		"id": "jaw_worm",
		"category": "normal",
		"hp_min": 40,
		"hp_max": 44,
		"a7_hp_min": 42,
		"a7_hp_max": 46,
	})
	_assert_eq(en_norm.get_hp_range(6), Vector2i(40, 44))
	_assert_eq(en_norm.get_hp_range(7), Vector2i(42, 46))
	var rolled: int = en_norm.roll_max_hp(7, SpireRng.new(42))
	_assert_ge(float(rolled), 42.0)
	_assert_le(float(rolled), 46.0)

	var en_elite: EnemyDef = EnemyDef.from_dict({
		"id": "gremlin_nob",
		"category": "elite",
		"hp_min": 82,
		"hp_max": 86,
		"a8_hp_min": 85,
		"a8_hp_max": 90,
	})
	_assert_eq(en_elite.get_hp_range(7), Vector2i(82, 86))
	_assert_eq(en_elite.get_hp_range(8), Vector2i(85, 90))

	var en_boss: EnemyDef = EnemyDef.from_dict({
		"id": "corrupt_heart",
		"category": "boss",
		"hp_min": 750,
		"hp_max": 750,
		"a9_hp_min": 800,
		"a9_hp_max": 800,
	})
	_assert_eq(en_boss.get_hp_range(8), Vector2i(750, 750))
	_assert_eq(en_boss.get_hp_range(9), Vector2i(800, 800))

	# IntentData
	var intent: IntentData = IntentData.from_dict({
		"type": STS.IntentType.ATTACK_DEBUFF,
		"move_id": "blood_shots",
		"move_name_cn": "血击",
		"base_damage": 2,
		"hits": 12,
		"effects": [{"op": "apply_power", "power_id": "weak", "amount": 2}],
	})
	_assert_true(intent.is_attack())
	_assert_true(intent.is_multi_hit)
	_assert_eq(intent.get_total_base_damage(), 24)
	var idup: IntentData = intent.duplicate_intent()
	idup.effects[0]["amount"] = 99
	_assert_eq(int(intent.effects[0]["amount"]), 2, "duplicate_intent must deep-copy effects")
	var iround: IntentData = IntentData.from_dict(_json_roundtrip_dict(intent.to_dict()))
	_assert_eq(iround.get_total_base_damage(), 24)

	# EventDef
	var ev: EventDef = EventDef.from_dict({
		"id": "cleric",
		"acts": [1],
		"min_floor": 2,
		"max_floor": 14,
		"required_gold": 35,
		"required_hp_pct": 0.2,
		"max_hp_pct": 0.9,
		"forbidden_relic": "mark_of_the_bloom",
		"one_time_only": true,
	})
	var empty_arr: Array[String] = []
	var seen_arr: Array[String] = ["cleric"]
	var bloom_arr: Array[String] = ["mark_of_the_bloom"]
	_assert_true(ev.can_appear(1, 5, 50, 0.5, empty_arr, empty_arr))
	_assert_false(ev.can_appear(2, 5, 50, 0.5, empty_arr, empty_arr), "wrong act")
	_assert_false(ev.can_appear(1, 1, 50, 0.5, empty_arr, empty_arr), "below min_floor")
	_assert_false(ev.can_appear(1, 5, 20, 0.5, empty_arr, empty_arr), "insufficient gold")
	_assert_false(ev.can_appear(1, 5, 50, 0.95, empty_arr, empty_arr), "above max_hp_pct")
	_assert_false(ev.can_appear(1, 5, 50, 0.5, bloom_arr, empty_arr), "forbidden relic")
	_assert_false(ev.can_appear(1, 5, 50, 0.5, empty_arr, seen_arr), "already seen")

	# MapNodeData
	var mn: MapNodeData = MapNodeData.new(3, 8, STS.RoomType.TREASURE)
	mn.add_next(2)
	mn.add_next(2)
	mn.add_next(4)
	mn.add_prev(3)
	mn.is_burning_elite = false
	mn.visited = true
	mn.jitter_offset = Vector2(-4.5, 6.25)
	_assert_eq(mn.next_cols.size(), 2, "add_next should deduplicate")
	_assert_true(mn.has_next(4))
	_assert_eq(mn.get_pos(), Vector2i(3, 8))
	var mn2: MapNodeData = MapNodeData.from_dict(_json_roundtrip_dict(mn.to_dict()))
	_assert_eq(mn2.get_pos(), Vector2i(3, 8))
	_assert_eq(mn2.room_type, STS.RoomType.TREASURE)
	_assert_eq(mn2.next_cols.size(), 2)
	_assert_eq(mn2.prev_cols.size(), 1)
	_assert_true(mn2.visited)
	_assert_approx(mn2.jitter_offset.x, -4.5)
	_assert_approx(mn2.jitter_offset.y, 6.25)
	_end_test()


# ---------------------------------------------------------------------------
# Suite: data (Cards, Relics, Potions, Powers, Enemies, Encounters, Events)
# ---------------------------------------------------------------------------

func _suite_data() -> void:
	var reg: Node = _get_autoload("DataRegistry")
	if reg == null:
		_skip("data_registry_integrity", "DataRegistry autoload not yet available")
		return

	var data_files: PackedStringArray = _collect_files("res://scripts/data", ".gd")
	if data_files.is_empty():
		_skip("data_files_validation", "scripts/data/ has no .gd files yet")
		return

	_begin_test("data_registry_cards_schema_and_op_keys")
	var cards_dict: Dictionary = reg.get("cards") as Dictionary
	if _verbose:
		print("    cards registered: %d" % cards_dict.size())
	_assert_gt(float(cards_dict.size()), 0.0, "DataRegistry.cards should not be empty when data files exist")
	for cid_var: Variant in cards_dict.keys():
		var cid: String = str(cid_var)
		var cdef: CardDef = cards_dict[cid_var] as CardDef
		_assert_not_null(cdef, "Null CardDef for id '%s'" % cid)
		if cdef == null:
			continue
		_assert_false(cdef.name_cn.strip_edges().is_empty(), "Card '%s' missing name_cn" % cid)
		for eff: Dictionary in cdef.effects:
			_assert_true(eff.has("op"), "Card '%s' effect missing canonical 'op' key: %s" % [cid, str(eff)])
		for ueff: Dictionary in cdef.upgraded_effects:
			_assert_true(ueff.has("op"), "Card '%s' upgraded_effect missing canonical 'op' key: %s" % [cid, str(ueff)])
	_end_test()

	_begin_test("data_starter_strike_defend_tags")
	var starter_strikes: PackedStringArray = ["strike_r", "strike_g", "strike_b", "strike_p"]
	var starter_defends: PackedStringArray = ["defend_r", "defend_g", "defend_b", "defend_p"]
	for sid: String in starter_strikes:
		var def: CardDef = reg.call("get_card", sid) as CardDef
		if def != null:
			_assert_true(def.has_tag("strike"), "%s should have 'strike' tag (Perfected Strike / Pandora's Box)" % sid)
			_assert_true(def.has_tag("starter"), "%s should have 'starter' tag (Pandora's Box)" % sid)
	for did: String in starter_defends:
		var def: CardDef = reg.call("get_card", did) as CardDef
		if def != null:
			_assert_true(def.has_tag("defend"), "%s should have 'defend' tag (Pandora's Box)" % did)
			_assert_true(def.has_tag("starter"), "%s should have 'starter' tag (Pandora's Box)" % did)
	_end_test()


# ---------------------------------------------------------------------------
# Integration cases reside in a Node so they exercise the initialized autoloads.
# A missing return marker also fails the test if GDScript aborts a method mid-call.

func _gameplay_case(method: String, args: Array = [], fixture_name: String = "gameplay_tests") -> void:
	_begin_test(fixture_name + "/" + method + ("_%s" % str(args[0]) if not args.is_empty() else ""))
	var script := _load_script("res://tests/%s.gd" % fixture_name)
	if script == null:
		_fail("Gameplay fixtures did not compile")
		_end_test()
		return
	var fixture: Node = script.new()
	root.add_child(fixture)
	var finished: Variant = await fixture.callv(method, args)
	_assert_eq(finished, true, "Test body must reach its final assertion")
	for detail: String in fixture.get("problems"):
		_fail(detail)
	fixture.free()
	_end_test()


func _suite_combat() -> void:
	for method: String in ["negotiation", "mixed"]:
		await _gameplay_case("dual_encounter", [method], "location_flow_tests")
	await _gameplay_case("resolve_can_run_out", [], "location_flow_tests")
	await _gameplay_case("gun_rules", [], "runner_01_tests")
	await _gameplay_case("drone_rules", [], "runner_02_tests")
	await _gameplay_case("mimic_rules", [], "runner_03_tests")
	await _gameplay_case("edition_and_checkpoints", [], "runner_integration_tests")
	await _gameplay_case("element_rules", [], "element_rules_tests")
	for method: String in ["ordinary_variants", "boss_modules", "tower_encounters"]:
		await _gameplay_case(method, [], "room_encounter_tests")
	await _gameplay_case("run_cases", [], "handler_tests")
	for method: String in ["all_cards", "potions_and_turns", "boss_phases"]:
		await _gameplay_case(method)


func _suite_map() -> void:
	await _gameplay_case("persistent_locations", [], "location_flow_tests")
	await _gameplay_case("regional_travel", [], "location_flow_tests")
	await _gameplay_case("legacy_regional_snapshots", [], "location_flow_tests")
	await _gameplay_case("travel_speed_profile", [], "location_flow_tests")
	await _gameplay_case("san_identity", [], "location_flow_tests")
	await _gameplay_case("floor_routes", [], "tower_grid_tests")
	for method: String in ["event_mechanics", "challenge_flow"]:
		await _gameplay_case(method, [], "grid_event_tests")
	await _gameplay_case("expedition", [], "expedition_tests")
	for method: String in ["grid_topology", "worldview_route", "travel_and_save", "legacy_route", "map_room_flow", "claim_last_reward"]:
		await _gameplay_case(method, [], "room_grid_tests")


func _suite_simulation() -> void:
	await _gameplay_case("refresh_hovered_hand")
	await _gameplay_case("drag_cards")
	await _gameplay_case("confirm_dialog_inputs")
	await _gameplay_case("leave_character_select")
	for input_mode: String in ["drag", "hotkey", "click_card", "click_target"]:
		await _gameplay_case("finish_combat_with_input", [input_mode])
	await _gameplay_case("resume_room")
	for character: int in range(4):
		await _gameplay_case("full_run", [character])


# ---------------------------------------------------------------------------
# Suite: visuals_audio (Headless safety for shaders, procedural audio, draw nodes)
# ---------------------------------------------------------------------------

func _suite_visuals_audio() -> void:
	var audio_files: PackedStringArray = _collect_files("res://scripts/audio", ".gd")
	var visual_files: PackedStringArray = _collect_files("res://scripts/visuals", ".gd")
	var shader_files: PackedStringArray = _collect_files("res://shaders", ".gdshader")

	if audio_files.is_empty() and visual_files.is_empty() and shader_files.is_empty():
		_skip("visuals_audio_headless_smoke", "art-audio files not yet landed")
		return

	if not shader_files.is_empty():
		_begin_test("shaders_loadable")
		for sp: String in shader_files:
			var res: Resource = ResourceLoader.load(sp)
			_assert_true(res is Shader, "Failed to load shader: %s" % sp)
		_end_test()

	if not audio_files.is_empty():
		_begin_test("audio_managers_headless_safe")
		for ap: String in audio_files:
			var scr: GDScript = _load_script(ap)
			_assert_not_null(scr, "Failed to load audio script: %s" % ap)
			if scr != null and scr.can_instantiate():
				var obj: Variant = scr.new()
				_assert_not_null(obj, "Failed to instantiate %s" % ap)
				if obj is Node:
					var node: Node = obj as Node
					root.add_child(node)
					node.free()
		_end_test()

	if not visual_files.is_empty():
		_begin_test("visual_drawers_headless_safe")
		for vp: String in visual_files:
			var scr: GDScript = _load_script(vp)
			_assert_not_null(scr, "Failed to load visual script: %s" % vp)
			if scr != null and scr.can_instantiate():
				var obj: Variant = scr.new()
				_assert_not_null(obj, "Failed to instantiate %s" % vp)
				if obj is Node:
					(obj as Node).free()
		_end_test()


# ---------------------------------------------------------------------------
# File discovery utility
# ---------------------------------------------------------------------------

func _collect_files(base_dir: String, suffix: String) -> PackedStringArray:
	var result: PackedStringArray = []
	if not DirAccess.dir_exists_absolute(base_dir):
		return result
	var stack: Array[String] = [base_dir]
	while not stack.is_empty():
		var current: String = str(stack.pop_back())
		var dir: DirAccess = DirAccess.open(current)
		if dir == null:
			continue
		dir.list_dir_begin()
		while true:
			var entry: String = dir.get_next()
			if entry.is_empty():
				break
			if entry.begins_with("."):
				continue
			var full: String = current.path_join(entry)
			if dir.current_is_dir():
				stack.append(full)
			elif entry.ends_with(suffix):
				result.append(full)
		dir.list_dir_end()
	result.sort()
	return result
