extends RefCounted
## 房间的结算写入局内状态，地图与存档都读取同一份结果。

const EXPERIMENT_TITLES := {"draw": "抽牌抑制", "energy": "能量限流"}
const CHALLENGE_TITLES := {"speed": "四回合内获胜", "no_skill": "获胜且不打技能牌"}
const EXPERIMENT_FIGHTS := 2

static func start_experiment(run: RunState, rule: String) -> bool:
	if not EXPERIMENT_TITLES.has(rule) or run.flags.has("grid_experiment"):
		return false
	run.flags["grid_experiment"] = {"rule": rule, "remaining": EXPERIMENT_FIGHTS}
	EventBus.map_updated.emit()
	return true


static func record_victory(run: RunState) -> void:
	if not run.flags.has("grid_experiment"):
		return
	var experiment: Dictionary = run.flags["grid_experiment"]
	# 每次结算战斗都会累加总回合；同一房间可能有两场连续首领战。
	var turns: int = int(run.stats.get("total_turns", 0))
	if int(experiment.get("last_victory_turn", -1)) == turns:
		return
	experiment["last_victory_turn"] = turns
	experiment["remaining"] = int(experiment["remaining"]) - 1
	if int(experiment["remaining"]) <= 0:
		run.flags.erase("grid_experiment")
		var relic_id: String = RewardGenerator.roll_relic(run, STS.RelicTier.RARE)
		RunManager.add_relic(relic_id)
		EventBus.toast_requested.emit("实验完成 · 获得%s" % DataRegistry.get_relic(relic_id).name_cn, ThemeFactory.TEXT_GOLD)
	EventBus.map_updated.emit()


static func settle_challenge(run: RunState, params: Dictionary, victory: bool, escaped: bool, stats: Dictionary) -> bool:
	var rule: String = str(params.get("grid_challenge", ""))
	var success: bool = victory and not escaped
	if rule == "speed":
		success = success and int(stats.get("turns", 999)) <= 4
	elif rule == "no_skill":
		success = success and int(stats.get("skills_played", 1)) == 0
	else:
		return false
	if escaped:
		run.current_room_data["grid_result"] = "你退出了挑战。"
	elif not victory:
		var old_hp: int = run.hp
		run.hp = maxi(1, run.hp)
		EventBus.hp_changed.emit(run.hp, run.max_hp, run.hp - old_hp)
		run.current_room_data["grid_result"] = "裁判终止了战斗，你保住了最后一点生命。"
	else:
		var result: String = "挑战达成 · 额外稀有遗物" if success else "战斗胜利 · 普通奖励"
		run.current_room_data["grid_result"] = result
		EventBus.toast_requested.emit(result, ThemeFactory.TEXT_GOLD)
	return success
