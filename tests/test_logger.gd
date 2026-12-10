extends Logger
var errors: PackedStringArray = []

func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _notify: bool, kind: int, _traces: Array[ScriptBacktrace]) -> void:
	if kind != Logger.ERROR_TYPE_WARNING:
		errors.append("%s:%d %s %s" % [file, line, code, rationale])
