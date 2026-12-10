extends Node
## 原子存档管理器（Autoload: SaveManager，严禁声明同名 class_name）。
## 采用 .tmp 写入 + flush + rename 原子替换策略，并校验版本号与 MD5 完整性。

const DEFAULT_SAVE_PATH: String = "user://current_run.json"
const REQUIRED_KEYS: PackedStringArray = [
	"save_version",
	"seed_str",
	"character_class",
	"act",
	"hp",
	"max_hp",
	"master_deck",
	"rng",
]

var save_path: String = DEFAULT_SAVE_PATH


func _get_tmp_path() -> String:
	return save_path + ".tmp"


func _get_bak_path() -> String:
	return save_path + ".bak"


func has_save() -> bool:
	return FileAccess.file_exists(save_path) or FileAccess.file_exists(_get_bak_path())


func save_run(run_state: RunState) -> bool:
	if run_state == null:
		EventBus.save_completed.emit(false)
		return false

	run_state.save_version = STS.SAVE_VERSION
	var state_dict: Dictionary = _json_value(run_state.to_dict())
	var envelope: Dictionary = {
		"version": STS.SAVE_VERSION,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"checksum": _compute_checksum(state_dict),
		"data": state_dict,
	}
	var out_text: String = JSON.stringify(envelope, "\t", true, true)

	var tmp_path: String = _get_tmp_path()
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: 无法打开临时存档文件 %s" % tmp_path)
		EventBus.save_completed.emit(false)
		return false
	f.store_string(out_text)
	f.flush()
	f.close()

	var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
	var abs_dst: String = ProjectSettings.globalize_path(save_path)
	var abs_bak: String = ProjectSettings.globalize_path(_get_bak_path())

	# 将旧存档挪至 .bak 以便异常时恢复
	if FileAccess.file_exists(save_path):
		if FileAccess.file_exists(_get_bak_path()):
			DirAccess.remove_absolute(abs_bak)
		DirAccess.rename_absolute(abs_dst, abs_bak)

	var err: Error = DirAccess.rename_absolute(abs_tmp, abs_dst)
	if err != OK:
		push_error("SaveManager: 原子替换存档失败 (err=%d)" % err)
		# 尝试恢复 .bak
		if FileAccess.file_exists(_get_bak_path()) and not FileAccess.file_exists(save_path):
			DirAccess.rename_absolute(abs_bak, abs_dst)
		EventBus.save_completed.emit(false)
		return false

	EventBus.save_completed.emit(true)
	return true


func load_run() -> RunState:
	var state: RunState = _try_load_from(save_path)
	if state != null:
		return state
	if FileAccess.file_exists(_get_bak_path()):
		push_warning("SaveManager: 主存档校验失败，尝试从备份恢复。")
		state = _try_load_from(_get_bak_path())
	return state


func get_save_preview() -> Dictionary:
	var envelope: Dictionary = _read_and_validate_envelope(save_path)
	if envelope.is_empty() and FileAccess.file_exists(_get_bak_path()):
		envelope = _read_and_validate_envelope(_get_bak_path())
	if envelope.is_empty():
		return {}
	var data: Dictionary = envelope["data"] as Dictionary
	var cc: int = int(data.get("character_class", 0))
	var act: int = int(data.get("act", 1))
	var location: String = str(data.get("location_name_cn", STS.get_act_name_cn(act)))
	# Older saves cached the hideout as part of F01 on the continue button.
	var at_start: bool = act == 1 and int(data.get("floor_num", 0)) == 0 and int(data.get("current_room_type", -1)) == STS.RoomType.NEOW and not bool(data.get("room_completed", false))
	var room: Dictionary = data.get("current_room_data", {})
	if at_start or (act == 2 and int(room.get("midpoint_page", 0)) >= 2):
		location = "F00 · 塔底藏身处"
	return {
		"character_class": cc,
		"character_name_cn": STS.get_character_name_cn(cc),
		"ascension": int(data.get("ascension", 0)),
		"act": act,
		"location_name_cn": location,
		"floor_num": int(data.get("floor_num", 0)),
		"hp": int(data.get("hp", 0)),
		"max_hp": int(data.get("max_hp", 0)),
		"gold": int(data.get("gold", 0)),
		"seed_str": str(data.get("seed_str", "")),
		"saved_at_unix": int(envelope.get("saved_at_unix", 0)),
	}


func delete_save() -> bool:
	var ok: bool = true
	for p: String in [save_path, _get_tmp_path(), _get_bak_path()]:
		if FileAccess.file_exists(p):
			var err: Error = DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
			if err != OK:
				ok = false
	EventBus.save_deleted.emit()
	return ok


func _try_load_from(path: String) -> RunState:
	var envelope: Dictionary = _read_and_validate_envelope(path)
	if envelope.is_empty():
		return null
	var data: Dictionary = envelope["data"] as Dictionary
	return RunState.from_dict(data)


func _read_and_validate_envelope(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text: String = f.get_as_text()
	f.close()
	if text.strip_edges().is_empty():
		return {}

	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		push_warning("SaveManager: 存档 JSON 格式无效: %s" % path)
		return {}

	var env: Dictionary = parsed as Dictionary
	var version: int = int(env.get("version", -1))
	if version != STS.SAVE_VERSION:
		push_warning("SaveManager: 存档版本不匹配 (got=%d, expected=%d)" % [version, STS.SAVE_VERSION])
		return {}

	var raw_data: Variant = env.get("data", null)
	if not (raw_data is Dictionary):
		push_warning("SaveManager: 存档缺少 data 字段")
		return {}
	var data: Dictionary = raw_data as Dictionary

	for key: String in REQUIRED_KEYS:
		if not data.has(key):
			push_warning("SaveManager: 存档缺少必要字段 '%s'" % key)
			return {}

	if env.has("checksum"):
		var expected_md5: String = str(env.get("checksum", ""))
		var actual_md5: String = _compute_checksum(data)
		if not expected_md5.is_empty() and expected_md5 != actual_md5:
			push_warning("SaveManager: 存档校验和不匹配 (可能已损坏)")
			return {}

	if int(data.get("max_hp", 0)) <= 0:
		push_warning("SaveManager: 存档 max_hp 非法")
		return {}
	var cc: int = int(data.get("character_class", -1))
	if cc < 0 or cc > 3:
		push_warning("SaveManager: 存档 character_class 非法")
		return {}

	return env


## Normalize containers once before writing. Godot encodes PackedByteArray as a
## base64 string in JSON, while run-state fields use ordinary JSON arrays.
static func _json_value(value: Variant) -> Variant:
	if value is Dictionary:
		var object: Dictionary = {}
		for key: Variant in value:
			object[str(key)] = _json_value(value[key])
		return object
	if value is Array or (typeof(value) >= TYPE_PACKED_BYTE_ARRAY and typeof(value) < TYPE_MAX):
		var items: Array = []
		for element: Variant in value:
			items.append(_json_value(element))
		return items
	return value


## 规范化序列化后计算 MD5，消除 Godot JSON.parse_string 将 int 解析为 float 导致的校验漂移。
static func _compute_checksum(data: Dictionary) -> String:
	return _canonicalize(data).md5_text()


static func _canonicalize(val: Variant) -> String:
	if val == null:
		return "null"
	if val is bool:
		return "true" if (val as bool) else "false"
	if val is int:
		return str(val as int)
	if val is float:
		var f: float = val as float
		if is_nan(f) or is_inf(f):
			return "0"
		var rounded: float = round(f)
		if absf(f - rounded) < 0.000001 and absf(f) < 9007199254740991.0:
			return str(int(rounded))
		return "%.6f" % f
	if val is String or val is StringName:
		return JSON.stringify(str(val))
	if typeof(val) >= TYPE_PACKED_BYTE_ARRAY and typeof(val) < TYPE_MAX:
		# Match the JSON array shape used by save_run.
		return _canonicalize(_json_value(val))
	if val is Array:
		var arr: Array = val as Array
		var parts: PackedStringArray = PackedStringArray()
		for item: Variant in arr:
			parts.append(_canonicalize(item))
		return "[" + ",".join(parts) + "]"
	if val is Dictionary:
		var dict: Dictionary = val as Dictionary
		var values_by_name: Dictionary = {}
		var sorted_keys: Array[String] = []
		for k: Variant in dict.keys():
			values_by_name[str(k)] = dict[k]
			sorted_keys.append(str(k))
		sorted_keys.sort()
		var parts: PackedStringArray = PackedStringArray()
		for ks: String in sorted_keys:
			var v: Variant = values_by_name[ks]
			parts.append(JSON.stringify(ks) + ":" + _canonicalize(v))
		return "{" + ",".join(parts) + "}"
	return JSON.stringify(str(val))
