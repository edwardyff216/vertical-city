extends Node
## 全局设置与历史战绩持久化管理（Autoload: GameSettings，严禁声明同名 class_name）。

const DEFAULT_SETTINGS_PATH: String = "user://settings.json"
const DEFAULT_HISTORY_PATH: String = "user://run_history.json"
const MAX_HISTORY_ENTRIES: int = 200

var settings_path: String = DEFAULT_SETTINGS_PATH
var history_path: String = DEFAULT_HISTORY_PATH

var master_volume: float = 0.85
var sfx_volume: float = 0.90
var bgm_volume: float = 0.65
var fast_mode: bool = false
var screen_shake: bool = true
var confirm_end_turn: bool = false
var show_card_hotkeys: bool = true
var fullscreen: bool = false
const BLUEPRINT_COST: int = 5
var recovery_archive: Dictionary = {}

var last_selected_character: int = STS.CharacterClass.IRONCLAD
var last_selected_ascension: Dictionary = {
	"ironclad": 0,
	"silent": 0,
	"defect": 0,
	"watcher": 0,
}
## 默认开放全角色 0-20 进阶，方便玩家直接体验任意难度。
var unlocked_ascension: Dictionary = {
	"ironclad": STS.MAX_ASCENSION,
	"silent": STS.MAX_ASCENSION,
	"defect": STS.MAX_ASCENSION,
	"watcher": STS.MAX_ASCENSION,
}
var highest_victory_ascension: Dictionary = {
	"ironclad": -1,
	"silent": -1,
	"defect": -1,
	"watcher": -1,
}
var heart_kills: Dictionary = {
	"ironclad": 0,
	"silent": 0,
	"defect": 0,
	"watcher": 0,
}


func _ready() -> void:
	load_settings()
	apply_audio_volumes()


func reset_to_defaults() -> void:
	master_volume = 0.85
	sfx_volume = 0.90
	bgm_volume = 0.65
	fast_mode = false
	screen_shake = true
	confirm_end_turn = false
	show_card_hotkeys = true
	fullscreen = false
	apply_audio_volumes()
	save_settings()


func get_anim_scale() -> float:
	return 0.45 if fast_mode else 1.0


func get_effective_sfx_volume() -> float:
	return clampf(master_volume * sfx_volume, 0.0, 1.0)


func get_effective_bgm_volume() -> float:
	return clampf(master_volume * bgm_volume, 0.0, 1.0)


func apply_audio_volumes() -> void:
	_set_bus_linear("Master", master_volume)
	_set_bus_linear("SFX", sfx_volume)
	_set_bus_linear("BGM", bgm_volume)


func _set_bus_linear(bus_name: String, linear_vol: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var clamped: float = clampf(linear_vol, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.001)
	if clamped > 0.001:
		AudioServer.set_bus_volume_db(idx, linear_to_db(clamped))


func apply_fullscreen(enable: bool) -> void:
	fullscreen = enable
	if DisplayServer.get_name() == "headless":
		return
	var mode: DisplayServer.WindowMode = (
		DisplayServer.WINDOW_MODE_FULLSCREEN
		if fullscreen
		else DisplayServer.WINDOW_MODE_WINDOWED
	)
	DisplayServer.window_set_mode(mode)


func get_unlocked_ascension(char_class: int) -> int:
	var cid: String = STS.get_character_id(char_class)
	return clampi(int(unlocked_ascension.get(cid, STS.MAX_ASCENSION)), 0, STS.MAX_ASCENSION)


func get_last_ascension(char_class: int) -> int:
	var cid: String = STS.get_character_id(char_class)
	return clampi(int(last_selected_ascension.get(cid, 0)), 0, get_unlocked_ascension(char_class))


func set_last_selection(char_class: int, ascension: int) -> void:
	last_selected_character = char_class
	var cid: String = STS.get_character_id(char_class)
	last_selected_ascension[cid] = clampi(ascension, 0, STS.MAX_ASCENSION)
	save_settings()


func record_victory(char_class: int, ascension: int, heart_killed: bool = false) -> void:
	_apply_victory(char_class, ascension, heart_killed)
	save_settings()

func _apply_victory(char_class: int, ascension: int, heart_killed: bool) -> void:
	var cid: String = STS.get_character_id(char_class)
	var prev_unlocked: int = int(unlocked_ascension.get(cid, STS.MAX_ASCENSION))
	unlocked_ascension[cid] = mini(STS.MAX_ASCENSION, maxi(prev_unlocked, ascension + 1))
	var prev_best: int = int(highest_victory_ascension.get(cid, -1))
	if ascension > prev_best:
		highest_victory_ascension[cid] = ascension
	if heart_killed:
		heart_kills[cid] = int(heart_kills.get(cid, 0)) + 1


func to_dict() -> Dictionary:
	return {
		"version": STS.SETTINGS_VERSION,
		"recovery_archive": recovery_archive.duplicate(true),
		"master_volume": master_volume,
		"sfx_volume": sfx_volume,
		"bgm_volume": bgm_volume,
		"fast_mode": fast_mode,
		"screen_shake": screen_shake,
		"confirm_end_turn": confirm_end_turn,
		"show_card_hotkeys": show_card_hotkeys,
		"fullscreen": fullscreen,
		"last_selected_character": last_selected_character,
		"last_selected_ascension": last_selected_ascension.duplicate(true),
		"unlocked_ascension": unlocked_ascension.duplicate(true),
		"highest_victory_ascension": highest_victory_ascension.duplicate(true),
		"heart_kills": heart_kills.duplicate(true),
	}


func save_settings() -> bool:
	var json_text: String = JSON.stringify(to_dict(), "\t")
	var ok: bool = _atomic_write_text(settings_path, json_text)
	if ok:
		EventBus.settings_changed.emit()
	return ok


func load_settings() -> bool:
	if not FileAccess.file_exists(settings_path):
		return false
	var f: FileAccess = FileAccess.open(settings_path, FileAccess.READ)
	if f == null:
		return false
	var text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return false
	var d: Dictionary = parsed as Dictionary
	var archive: Variant = d.get("recovery_archive", {})
	recovery_archive = archive.duplicate(true) if archive is Dictionary else {}
	master_volume = clampf(float(d.get("master_volume", 0.85)), 0.0, 1.0)
	sfx_volume = clampf(float(d.get("sfx_volume", 0.90)), 0.0, 1.0)
	bgm_volume = clampf(float(d.get("bgm_volume", 0.65)), 0.0, 1.0)
	fast_mode = bool(d.get("fast_mode", false))
	screen_shake = bool(d.get("screen_shake", true))
	confirm_end_turn = bool(d.get("confirm_end_turn", false))
	show_card_hotkeys = bool(d.get("show_card_hotkeys", true))
	fullscreen = bool(d.get("fullscreen", false))
	last_selected_character = clampi(int(d.get("last_selected_character", 0)), 0, 3)

	_merge_int_dict(last_selected_ascension, d.get("last_selected_ascension", {}), 0, STS.MAX_ASCENSION)
	_merge_int_dict(unlocked_ascension, d.get("unlocked_ascension", {}), 0, STS.MAX_ASCENSION)
	_merge_int_dict(highest_victory_ascension, d.get("highest_victory_ascension", {}), -1, STS.MAX_ASCENSION)
	_merge_int_dict(heart_kills, d.get("heart_kills", {}), 0, 999999)
	return true


func bank_expedition(summary: Dictionary) -> bool:
	var id: String = summary.expedition_id
	if recovery_archive.get("receipt", {}).get("expedition_id", "") == id:
		return true
	var previous: Dictionary = recovery_archive.duplicate(true)
	var prev_unlocked := unlocked_ascension.duplicate()
	var prev_best := highest_victory_ascension.duplicate()
	var prev_kills := heart_kills.duplicate()
	recovery_archive["credits"] = int(recovery_archive.get("credits", 0)) + int(summary.banked_salvage)
	recovery_archive["receipt"] = summary.duplicate(true)
	var blueprint: String = summary.recovered_blueprint
	if not blueprint.is_empty():
		var blueprints: Array = recovery_archive.get("blueprints", [])
		if not blueprints.has(blueprint):
			blueprints.append(blueprint)
		recovery_archive["blueprints"] = blueprints
	if summary.victory:
		_apply_victory(int(summary.character_class), int(summary.ascension), bool(summary.heart_defeated))
	if save_settings():
		return true
	recovery_archive = previous
	unlocked_ascension = prev_unlocked
	highest_victory_ascension = prev_best
	heart_kills = prev_kills
	return false


func issue_blueprint(id: String, blueprint: String) -> bool:
	if recovery_archive.get("issued_id", "") == id:
		return recovery_archive.get("issued_blueprint", "") == blueprint
	if not recovery_archive.get("blueprints", []).has(blueprint) or int(recovery_archive.get("credits", 0)) < BLUEPRINT_COST:
		return false
	var previous: Dictionary = recovery_archive.duplicate(true)
	recovery_archive["credits"] = int(recovery_archive["credits"]) - BLUEPRINT_COST
	recovery_archive["issued_id"] = id
	recovery_archive["issued_blueprint"] = blueprint
	if save_settings():
		return true
	recovery_archive = previous
	return false


func blueprint_name(key: String) -> String:
	if key.begins_with("card:"):
		var card: CardDef = DataRegistry.get_card(key.trim_prefix("card:"))
		return card.name_cn if card else ""
	var relic: RelicDef = DataRegistry.get_relic(key.trim_prefix("relic:"))
	return relic.name_cn if relic else ""


# ==============================================================================
# 历史战绩读写（user://run_history.json）
# ==============================================================================
func load_run_history() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not FileAccess.file_exists(history_path):
		return result
	var f: FileAccess = FileAccess.open(history_path, FileAccess.READ)
	if f == null:
		return result
	var text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		var pd: Dictionary = parsed as Dictionary
		var raw_runs: Variant = pd.get("runs", [])
		if raw_runs is Array:
			for item: Variant in raw_runs as Array:
				if item is Dictionary:
					result.append(item as Dictionary)
	elif parsed is Array:
		for item: Variant in parsed as Array:
			if item is Dictionary:
				result.append(item as Dictionary)
	return result


func append_run_history(entry: Dictionary) -> bool:
	var runs: Array[Dictionary] = load_run_history()
	if entry.has("expedition_id"):
		for saved: Dictionary in runs:
			if saved.get("expedition_id", "") == entry.expedition_id:
				return true
	var clean_entry: Dictionary = entry.duplicate(true)
	if not clean_entry.has("timestamp"):
		clean_entry["timestamp"] = int(Time.get_unix_time_from_system())
	runs.push_front(clean_entry)
	while runs.size() > MAX_HISTORY_ENTRIES:
		runs.pop_back()
	var raw_arr: Array = []
	for r: Dictionary in runs:
		raw_arr.append(r)
	var payload: Dictionary = {
		"version": STS.SETTINGS_VERSION,
		"runs": raw_arr,
	}
	return _atomic_write_text(history_path, JSON.stringify(payload, "\t"))


func clear_run_history() -> bool:
	if not FileAccess.file_exists(history_path):
		return true
	var err: Error = DirAccess.remove_absolute(ProjectSettings.globalize_path(history_path))
	return err == OK


func get_aggregate_stats() -> Dictionary:
	var runs: Array[Dictionary] = load_run_history()
	var total_runs: int = runs.size()
	var wins: int = 0
	var retreats: int = 0
	var hearts: int = 0
	var best_score: int = 0
	var total_floors: int = 0
	var total_play_time: float = 0.0
	var per_char: Dictionary = {}
	for cid: String in ["ironclad", "silent", "defect", "watcher"]:
		per_char[cid] = {"runs": 0, "wins": 0, "heart_kills": 0, "best_score": 0}

	for r: Dictionary in runs:
		var is_win: bool = bool(r.get("victory", false))
		var is_heart: bool = bool(r.get("heart_defeated", false))
		var sc: int = int(r.get("score", 0))
		var fl: int = int(r.get("floor_reached", r.get("floor_num", 0)))
		var pt: float = float(r.get("play_time_sec", 0.0))
		var cc: int = int(r.get("character_class", 0))
		var cid: String = STS.get_character_id(cc)

		if is_win:
			wins += 1
		elif r.get("extracted", false):
			retreats += 1
		if is_heart:
			hearts += 1
		if sc > best_score:
			best_score = sc
		total_floors += fl
		total_play_time += pt

		if per_char.has(cid):
			var pc: Dictionary = per_char[cid] as Dictionary
			pc["runs"] = int(pc["runs"]) + 1
			if is_win:
				pc["wins"] = int(pc["wins"]) + 1
			if is_heart:
				pc["heart_kills"] = int(pc["heart_kills"]) + 1
			if sc > int(pc["best_score"]):
				pc["best_score"] = sc

	return {
		"total_runs": total_runs,
		"wins": wins,
		"losses": total_runs - wins - retreats,
		"extractions": retreats,
		"win_rate": (float(wins) / float(total_runs)) if total_runs > 0 else 0.0,
		"heart_kills": hearts,
		"best_score": best_score,
		"total_floors": total_floors,
		"total_play_time_sec": total_play_time,
		"per_character": per_char,
	}


static func _merge_int_dict(target: Dictionary, raw: Variant, min_v: int, max_v: int) -> void:
	if not (raw is Dictionary):
		return
	var src: Dictionary = raw as Dictionary
	for k: Variant in src.keys():
		var ks: String = str(k)
		if target.has(ks):
			target[ks] = clampi(int(src[k]), min_v, max_v)


static func _atomic_write_text(path: String, text: String) -> bool:
	var tmp_path: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		push_error("GameSettings: 无法写入临时文件 %s" % tmp_path)
		return false
	f.store_string(text)
	f.flush()
	f.close()
	var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
	var abs_dst: String = ProjectSettings.globalize_path(path)
	var err: Error = DirAccess.rename_absolute(abs_tmp, abs_dst)
	if err != OK:
		push_error("GameSettings: 原子替换文件失败 %s -> %s (err=%d)" % [tmp_path, path, err])
		return false
	return true
