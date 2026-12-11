extends RefCounted
## The patrol's dialogue uses the current card turn and a checkpointed second track.

const KEY := "dialogue_encounter"
const MAX_RESOLVE := 10
const ENERGY_COST := 1
const ENEMY_ROUND_PRESSURE := 3
const OPTIONS := {
	"evidence": {"label": "复述检修规程", "pressure": 4, "reply": 1,
		"response": "巡检机核对了你说的步骤，挡板松开一寸。"},
	"demand": {"label": "要求立即放行", "pressure": 7, "reply": 4,
		"response": "巡检机提出反质询，要求你为通行负责。"},
}
const REWARD := {"negotiation": 12, "mixed": 16}


static func start(run: RunState) -> void:
	if not run.current_room_data.has(KEY):
		run.current_room_data[KEY] = {"player": MAX_RESOLVE, "opponent": MAX_RESOLVE, "turn": 0,
			"line": "巡检机保持戒备。你仍可以开口。"}


static func progress(run: RunState) -> Dictionary:
	return run.current_room_data.get(KEY, {})


static func patrol_alias(run: RunState, enemy_id: String) -> String:
	if enemy_id == "f01_oil_probe" and not progress(run).is_empty():
		return str(RunState.Perception.patrol_view(run.san).name)
	return ""


static func apply_round_pressure(run: RunState) -> void:
	var track: Dictionary = progress(run)
	if not track.is_empty() and int(track.turn) > 0 and int(track.player) > 0:
		track.player = maxi(0, int(track.player) - ENEMY_ROUND_PRESSURE)
		track.line = "巡检机加压。我方定力 −%d。" % ENEMY_ROUND_PRESSURE
