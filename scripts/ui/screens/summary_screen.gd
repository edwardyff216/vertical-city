extends "res://scripts/ui/screens/room_screen.gd"

func render() -> void:
	var result: Dictionary = params.get("summary", params)
	var victory: bool = bool(result.get("victory", false))
	page("终产权已撤销" if result.get("heart_defeated", false) else ("行动完成" if victory else "行动结束"), "title")
	if result.get("extracted", false) and not victory:
		heading.text = "撤离成功"
	if result.get("extracted", false) or int(result.get("banked_salvage", 0)) > 0:
		paragraph("已带回 %d 回收点" % int(result.get("banked_salvage", 0)), body, ThemeFactory.TEXT_GOLD)
		var key: String = str(result.get("recovered_blueprint", ""))
		if not key.is_empty():
			paragraph("蓝图入库　" + GameSettings.blueprint_name(key))
	var chassis: String = STS.get_character_name_cn(int(result.get("character_class", 0)))
	var location: String = str(result.get("location_name_cn", STS.get_act_name_cn(int(result.get("act_reached", 1)))))
	paragraph("%s　进阶 %d　%s" % [chassis, int(result.get("ascension", 0)), location])
	if result.has("narrativeFloor"):
		paragraph(str(result.narrativeFloor.countdown), body, ThemeFactory.TEXT_GOLD)
		if result.get("meteorImpact", false):
			paragraph(RunState.TowerFloors.IMPACT_CN)
	if result.has("location_name_cn"):
		if not victory and not str(result.get("killed_by", "")).is_empty():
			paragraph("终止原因　" + str(result["killed_by"]), body, ThemeFactory.TEXT_RED)
		for entry: Dictionary in result.get("score_breakdown", []):
			paragraph("%s　+%d" % [str(entry["label"]), int(entry["points"])])
	else:
		# Older logs stored names and score explanations as display text only.
		paragraph("击败敌人 %d　精英 %d　首领 %d" % [int(result.get("enemies_killed", 0)),
			int(result.get("elites_killed", 0)), int(result.get("bosses_killed", 0))])
	paragraph("总分　%d" % int(result.get("score", 0)), body, ThemeFactory.TEXT_GOLD)
	paragraph("种子　" + str(result.get("seed_str", "")), body, ThemeFactory.TEXT_MUTED)
	button("返回", route.bind(str(params.get("return_screen", "main_menu"))), footer)
