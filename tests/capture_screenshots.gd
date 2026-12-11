extends SceneTree
## Runtime screenshot capture tool for sljt (Godot 4.7 Forward Plus).
##
## IMPORTANT: Run WITHOUT `--headless` so Godot renders real framebuffers (Metal/Vulkan).
##
## Usage:
##   <godot> --path /Users/yu/youxi/sljt -s res://tests/capture_screenshots.gd
##   <godot> --path /Users/yu/youxi/sljt -s res://tests/capture_screenshots.gd -- \
##       --shots=title,combat_ironclad --size=1280x720 \
##       --out=/tmp/sljt-screenshots
##
## Emits board-ready markers:
##   Screenshot: <absolute_path> | <description>

const TestLogger = preload("res://tests/test_logger.gd")
const DEFAULT_OUT_DIR: String = "user://screenshots"
const DEFAULT_SIZE: Vector2i = Vector2i(1280, 720)
const SETTLE_FRAMES: int = 4

# Shot catalog expanded as UI scenes land.
const DEFAULT_SHOTS: PackedStringArray = [
	"title",
	"char_select",
	"neow",
	"map",
	"combat_ironclad",
	"combat_silent",
	"combat_defect",
	"combat_watcher",
	"shop",
	"rest",
	"event",
	"treasure",
	"rewards",
	"boss_heart",
	"visuals_gallery",
	"boss_relic", "compendium", "history", "settings", "run_over", "card_grid", "boss_foyer", "midpoint",
	"grid_event", "departure",
	"noticeboard", "noticeboard_drawer", "element_combat", "boss_mirrors",
	"sisyphus_f00", "slope_believer",
	"combat_card_flavor", "combat_relic_flavor", "combat_potion_flavor",
]

var _out_dir: String = DEFAULT_OUT_DIR
var _target_size: Vector2i = DEFAULT_SIZE
var _shots: PackedStringArray = []
var _captured: int = 0
var _skipped: int = 0
var _failed: int = 0
var _stage_node: Node = null


func _init() -> void:
	_parse_args()
	call_deferred("_run_capture")


func _parse_args() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--out="):
			_out_dir = arg.substr(len("--out=")).strip_edges()
		elif arg.begins_with("--size="):
			var raw: String = arg.substr(len("--size=")).strip_edges().to_lower()
			var parts: PackedStringArray = raw.split("x", false)
			if parts.size() == 2:
				var w: int = int(parts[0])
				var h: int = int(parts[1])
				if w >= 320 and h >= 240:
					_target_size = Vector2i(w, h)
		elif arg.begins_with("--shots="):
			var raw_shots: String = arg.substr(len("--shots=")).strip_edges()
			if raw_shots == "all":
				_shots = DEFAULT_SHOTS.duplicate()
			else:
				for s in raw_shots.split(",", false):
					_shots.append(s.strip_edges())

	if _shots.is_empty():
		_shots = DEFAULT_SHOTS.duplicate()


func _run_capture() -> void:
	var display_name: String = DisplayServer.get_name()
	print("=== sljt Screenshot Capture (display=%s, size=%dx%d) ===" % [display_name, _target_size.x, _target_size.y])
	if display_name == "headless":
		print("[WARN] Running under headless dummy renderer — framebuffer images are unavailable.")
		print("       Re-run without '--headless' to capture actual Metal/Vulkan frames.")
		quit(2)
		return

	_out_dir = ProjectSettings.globalize_path(_out_dir)
	var mk_err: Error = DirAccess.make_dir_recursive_absolute(_out_dir)
	if mk_err != OK and not DirAccess.dir_exists_absolute(_out_dir):
		print("[ERROR] Failed to create output directory: %s (err=%d)" % [_out_dir, mk_err])
		quit(1)
		return

	var logger := TestLogger.new()
	OS.add_logger(logger)
	DisplayServer.window_set_size(_target_size)
	root.size = _target_size
	root.content_scale_size = Vector2i(1920, 1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var scratch: String = OS.get_temp_dir().path_join("sljt-shots-%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(scratch)
	root.get_node("GameSettings").set("settings_path", scratch.path_join("settings.json"))
	root.get_node("GameSettings").set("history_path", scratch.path_join("history.json"))
	root.get_node("SaveManager").set("save_path", scratch.path_join("run.json"))
	for id: String in ["SfxManager", "BgmManager"]:
		root.get_node(id).call("set_muted", true)
	await _wait_frames(2)

	for shot_id in _shots:
		await _dispatch_shot(shot_id)
		_clear_stage()

	OS.remove_logger(logger)
	if not logger.errors.is_empty():
		_failed += 1
		print("  [FAIL] Rendering error: ", logger.errors[0])
	print("\n=== Capture Summary: captured=%d skipped=%d failed=%d ===" % [_captured, _skipped, _failed])
	quit(1 if _failed > 0 or _skipped > 0 else 0)


func _dispatch_shot(shot_id: String) -> void:
	if shot_id in ["location_flow_01", "location_flow_02", "location_flow_03"]:
		var walk = preload("res://tests/capture_location_flow.gd").new()
		if not await walk.capture(self, shot_id):
			_failed += 1
		return
	if shot_id == "smoke_icon":
		await _capture_smoke_icon()
		return
	if shot_id == "visuals_gallery":
		await _capture_visuals_gallery()
		return
	if not DEFAULT_SHOTS.has(shot_id):
		_skip_shot(shot_id, "unknown shot")
		return
	var scene: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = scene.instantiate()
	_mount_stage(main)
	if shot_id in ["sisyphus_f00", "slope_believer"]:
		var preview_path: String = "res://preview/%s.gd" % shot_id
		var narrative_preview: GDScript = load(preview_path)
		if shot_id == "sisyphus_f00":
			narrative_preview.open_f00(main)
		else:
			narrative_preview.open_slope(main)
		await _wait_frames(SETTLE_FRAMES)
		if main.get("screen").find_child("Choice4", true, false) == null:
			print("  [FAIL] Could not reach four choices in " + shot_id)
			_failed += 1
			return
		await _save_viewport("%02d_%s.png" % [DEFAULT_SHOTS.find(shot_id) + 1, shot_id], shot_id)
		return
	if shot_id in ["noticeboard", "noticeboard_drawer"]:
		var preview: GDScript = load("res://preview/wage_noticeboard.gd")
		preview.open_notice(main)
		await _wait_frames(SETTLE_FRAMES)
		var first: Button = main.get("screen").find_child("Choice1", true, false)
		if first == null or root.get_node("RunManager").get("run").current_room_data.get("event_id") != "wage_noticeboard":
			_failed += 1
			print("  [FAIL] Could not open the F01 noticeboard")
			return
		if shot_id == "noticeboard_drawer":
			first.pressed.emit()
			await _wait_frames(SETTLE_FRAMES)
			if root.get_node("RunManager").get("run").current_room_data.get("event_page") != "drawer":
				_failed += 1
				print("  [FAIL] Drawer choice did not reach its outcome")
				return
		await _save_viewport("%02d_%s.png" % [DEFAULT_SHOTS.find(shot_id) + 1, shot_id], shot_id)
		return
	var route: String = shot_id
	var params: Dictionary = {}
	if shot_id == "title":
		route = "main_menu"
	elif shot_id != "char_select":
		var rm: Node = root.get_node("RunManager")
		var classes: Dictionary = {"combat_silent": 1, "combat_defect": 2, "combat_watcher": 3}
		var run_seed: String = "REFORGE" if shot_id in ["map", "grid_event"] else "CAPTURE"
		if shot_id == "event":
			run_seed = "SHIFT42"
		var run: RunState = rm.call("start_new_run", int(classes.get(shot_id, 0)), 0, run_seed, false)
		if shot_id == "combat_potion_flavor":
			run.relics.append("sacred_bark")
			rm.call("add_potion", "block_potion")
		var target_floor: int = {"boss_heart":12, "midpoint":7, "departure":7}.get(shot_id, 1)
		while run.tower_floor < target_floor:
			rm.call("advance_to_next_act", false)
		if shot_id.begins_with("combat_") or shot_id == "boss_heart":
			route = "combat"
			var boss: bool = shot_id == "boss_heart"
			run.current_node_pos = run.get_boss_node().get_pos() if boss else run.get_grid_entrance().get_pos()
			run.current_room_type = STS.RoomType.BOSS if boss else STS.RoomType.MONSTER
			params = {"encounter_id": "corrupt_heart" if boss else "jaw_worm_1"}
		elif shot_id == "boss_mirrors":
			route = "combat"
			run.current_node_pos = run.get_boss_node().get_pos()
			run.current_room_type = STS.RoomType.BOSS
			params = {"encounter_id":"slime_boss"}
		elif shot_id == "element_combat":
			route = "combat"
			run.flags["card_style"] = "charge"
			run.room_completed = true
			rm.call("enter_map_node", run.get_available_next_nodes()[0].get_pos(), false)
			run.relics.append("bag_of_preparation")
			run.master_deck.clear()
			for id: String in ["style_scope", "ember_round", "cold_snap_round", "chain_probe", "breach_charge", "void_line", "mark_detonator"]:
				run.master_deck.append(root.get_node("DataRegistry").call("create_card_instance", id))
			params = {"encounter_id":"two_louse"}
		elif shot_id == "rewards":
			route = "reward"
			run.current_room_type = STS.RoomType.ELITE
			params = RewardGenerator.generate_combat_rewards(run, STS.RoomType.ELITE)
		elif shot_id in ["map", "grid_event"]:
			var target: MapNodeData
			for node: MapNodeData in run.act_map:
				if node.event_subtype in ["experiment", "wager", "graft", "challenge", "reforge"]:
					target = node
					if node.event_subtype == "reforge":
						break
			var approach := Vector2i(1 - target.col, target.row)
			_walk_to(rm, run, approach)
			run.room_completed = true
			if shot_id == "grid_event":
				rm.call("enter_map_node", target.get_pos(), false)
		elif shot_id == "departure":
			var col: int = run.get_grid_entrance().col
			for row: int in RunState.TowerFloors.ROWS:
				_walk_to(rm, run, Vector2i(col, row))
				if row % 2 == 0:
					col = 1 - col
					_walk_to(rm, run, Vector2i(col, row))
			_walk_to(rm, run, Vector2i(col, run.get_boss_node().row))
			run.current_room_data = {"departure_pending": true}
			run.stats["enemies_killed"] = 8
			run.stats["bosses_killed"] = 1
			rm.call("add_card_to_deck", "ember_round")
		elif shot_id == "boss_foyer":
			_walk_to(rm, run, Vector2i(run.get_grid_entrance().col, run.get_boss_node().row))
		elif shot_id == "boss_relic":
			run.floor_num = 16
			run.current_room_type = STS.RoomType.BOSS
		elif shot_id == "midpoint":
			route = "boss_relic"
			run.current_room_type = STS.RoomType.BOSS
			run.current_room_data = {"boss_relic_pending": true, "midpoint_page": 3}
		elif shot_id == "event":
			var entrance: MapNodeData = run.get_grid_entrance()
			run.room_completed = true
			rm.call("enter_map_node", entrance.get_pos(), false)
			run.room_completed = true
			rm.call("enter_map_node", entrance.get_pos() + Vector2i.DOWN, false)
			run.hp -= 8
			params = {"event_id": "big_fish"}
		elif shot_id in ["shop", "rest", "treasure"]:
			run.floor_num = 8
			run.current_room_type = {"shop": STS.RoomType.SHOP, "rest": STS.RoomType.REST, "treasure": STS.RoomType.TREASURE}[shot_id]
		elif shot_id in ["run_over", "history"]:
			run.hp = 0
			run.floor_num = 12
			var enemy: EnemyDef = root.get_node("DataRegistry").call("get_enemy", "gremlin_nob")
			params = rm.call("finish_run", false, false, enemy.name_cn)
		elif shot_id == "settings":
			route = "main_menu"
			root.get_node("EventBus").modal_requested.emit("settings", {})
		elif shot_id == "card_grid":
			route = "map"
			run.room_completed = true
	if route != "main_menu":
		main.call("show_screen", route, params)
	if shot_id == "boss_mirrors":
		await create_timer(0.3).timeout
		var ctrl: CombatController = main.get("controller")
		ctrl.end_turn()
		while not ctrl.state.is_player_turn and not ctrl.state.combat_over:
			await process_frame
	if shot_id == "element_combat":
		await create_timer(0.25).timeout
		var ctrl: CombatController = main.get("controller")
		var played: bool = false
		for card: CardInstance in ctrl.state.hand:
			if card.def_id == "style_scope":
				played = ctrl.play_card(card, 0)
				break
		if not played or ctrl.state.hand.size() != 6:
			_failed += 1
			print("  [FAIL] Elemental combat opening did not resolve")
			return
	if shot_id == "card_grid":
		var run: RunState = root.get_node("RunManager").get("run")
		root.get_node("EventBus").card_choice_requested.emit({
			"request_id": "capture", "title_cn": "选择要锻造的牌", "action_type": "upgrade", "cards": run.master_deck,
			"show_upgrade_preview": true, "min_select": 1, "max_select": 1, "can_cancel": true})
	await create_timer(0.45).timeout
	if shot_id.ends_with("_flavor"):
		var target: Control
		if shot_id == "combat_card_flavor":
			for control: Control in main.get("screen").find_children("*", "Control", true, false):
				if control is CardView and control.card_def.id == "strike_r":
					target = control
					break
		else:
			var registry: Node = root.get_node("DataRegistry")
			var item: RefCounted = registry.call("get_potion", "block_potion") if shot_id == "combat_potion_flavor" else registry.call("get_relic", "burning_blood")
			for item_button: Button in main.get("top_bar").find_children("*", "Button", true, false):
				if item_button.text.begins_with(item.get("name_cn")):
					target = item_button
		if target == null:
			_failed += 1
			print("  [FAIL] Missing hover target in ", shot_id)
			return
		var hover := InputEventMouseMotion.new()
		hover.position = root.get_visible_rect().size * 0.5
		root.push_input(hover, true)
		await process_frame
		hover.position = target.get_global_transform_with_canvas() * (target.size * 0.5)
		root.push_input(hover, true)
		await create_timer(0.2).timeout
		var stack: Control = main.find_child("TooltipStack", true, false)
		if not stack.is_visible_in_tree():
			_failed += 1
			print("  [FAIL] Hover did not open in ", shot_id)
			return
	if str(main.get("screen_name")) != route or main.get("screen") == null:
		print("  [FAIL] Could not mount ", route)
		_failed += 1
		return
	var number: int = DEFAULT_SHOTS.find(shot_id) + 1
	await _save_viewport("%02d_%s.png" % [number, shot_id], shot_id)


func _walk_to(manager: Node, run: RunState, destination: Vector2i) -> void:
	var pos: Vector2i = run.current_node_pos
	if pos.y < 0:
		run.room_completed = true
		pos = run.get_grid_entrance().get_pos()
		manager.call("enter_map_node", pos, false)
	if pos.x != destination.x:
		pos.x = destination.x
		run.room_completed = true
		manager.call("enter_map_node", pos, false)
	while pos.y < destination.y:
		pos.y += 1
		run.room_completed = true
		manager.call("enter_map_node", pos, false)


func _capture_smoke_icon() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.11, 0.13, 0.17, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.size = Vector2(_target_size)

	var label: Label = Label.new()
	label.text = "sljt 截图管线验证 / Godot 4.7 Forward Plus"
	label.position = Vector2(40.0, 40.0)
	bg.add_child(label)

	if ResourceLoader.exists("res://icon.svg"):
		var tex_rect: TextureRect = TextureRect.new()
		var tex: Resource = ResourceLoader.load("res://icon.svg")
		if tex is Texture2D:
			tex_rect.texture = tex as Texture2D
		tex_rect.position = Vector2(_target_size.x * 0.5 - 64.0, _target_size.y * 0.5 - 64.0)
		bg.add_child(tex_rect)

	_mount_stage(bg)
	await _save_viewport("00_smoke_icon.png", "截图管线基础渲染验证")


func _capture_visuals_gallery() -> void:
	var bg_path: String = "res://scripts/visuals/bg_renderer.gd"
	var sprite_path: String = "res://scripts/visuals/entity_sprite.gd"
	if not ResourceLoader.exists(bg_path) and not ResourceLoader.exists(sprite_path):
		_skip_shot("visuals_gallery", "scripts/visuals/* not yet implemented")
		return

	var container: Control = Control.new()
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	if ResourceLoader.exists(bg_path):
		var bg_scr: Resource = ResourceLoader.load(bg_path)
		if bg_scr is GDScript and (bg_scr as GDScript).can_instantiate():
			var bg_inst: Variant = (bg_scr as GDScript).new()
			if bg_inst is Control:
				var bg_ctrl: Control = bg_inst as Control
				bg_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				container.add_child(bg_ctrl)
				if bg_ctrl.has_method("set_scene_mode"):
					bg_ctrl.call("set_scene_mode", 1, "combat")

	if ResourceLoader.exists(sprite_path):
		var sp_scr: Resource = ResourceLoader.load(sprite_path)
		if sp_scr is GDScript and (sp_scr as GDScript).can_instantiate():
			var ids: PackedStringArray = ["ironclad", "silent", "defect", "watcher", "jaw_worm", "cultist", "corrupt_heart"]
			for i in range(ids.size()):
				var sp_inst: Variant = (sp_scr as GDScript).new()
				if sp_inst is Node2D:
					var sp_node: Node2D = sp_inst as Node2D
					sp_node.position = Vector2(150.0 + float(i) * 263.0, 670.0)
					container.add_child(sp_node)
					sp_node.call("set_sprite", ids[i])

	_mount_stage(container)
	await _save_viewport("15_visuals_gallery.png", "程序化背景与角色/怪物精灵预览")


func _mount_stage(node: Node) -> void:
	_clear_stage()
	_stage_node = node
	root.add_child(_stage_node)


func _clear_stage() -> void:
	if _stage_node != null and is_instance_valid(_stage_node):
		_stage_node.free()
	_stage_node = null


func _wait_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _save_viewport(filename: String, caption: String) -> void:
	await _wait_frames(SETTLE_FRAMES)
	await RenderingServer.frame_post_draw
	var tex: ViewportTexture = root.get_texture()
	if tex == null:
		print("  [FAIL] ViewportTexture is null for %s" % filename)
		_failed += 1
		return
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		print("  [FAIL] Captured image is empty for %s" % filename)
		_failed += 1
		return

	var out_path: String = _out_dir.path_join(filename)
	var err: Error = img.save_png(out_path)
	if err != OK:
		print("  [FAIL] save_png failed for %s (err=%d)" % [out_path, err])
		_failed += 1
		return

	var non_flat: bool = _check_image_has_variance(img)
	if not non_flat:
		_failed += 1
		print("  [FAIL] Flat frame: ", filename)
		return
	_captured += 1
	print("Screenshot: %s | %s" % [out_path, caption])


func _check_image_has_variance(img: Image) -> bool:
	var w: int = img.get_width()
	var h: int = img.get_height()
	if w <= 0 or h <= 0:
		return false
	var first: Color = img.get_pixel(0, 0)
	var step_x: int = maxi(1, w >> 4)
	var step_y: int = maxi(1, h >> 4)
	var y: int = 0
	while y < h:
		var x: int = 0
		while x < w:
			var c: Color = img.get_pixel(x, y)
			if absf(c.r - first.r) + absf(c.g - first.g) + absf(c.b - first.b) > 0.02:
				return true
			x += step_x
		y += step_y
	return false


func _skip_shot(name: String, reason: String) -> void:
	_skipped += 1
	print("  [SKIP] %s (%s)" % [name, reason])
