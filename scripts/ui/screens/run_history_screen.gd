extends "res://scripts/ui/screens/room_screen.gd"

func render() -> void:
	page("行动记录", "title")
	var entries := GameSettings.load_run_history()
	if entries.is_empty():
		paragraph("尚无行动记录。")
	for index in range(entries.size() - 1, -1, -1):
		var entry: Dictionary = entries[index]
		var outcome := "胜利" if bool(entry.get("victory")) else "失败"
		if entry.get("extracted", false) and not entry.get("victory", false):
			outcome = "撤离"
		var chassis: String = STS.get_character_name_cn(int(entry.get("character_class", 0)))
		var location: String = str(entry.get("location_name_cn", STS.get_act_name_cn(int(entry.get("act_reached", 1)))))
		button("%s　进阶 %d　%s　%s　%d 分" % [chassis, int(entry.get("ascension", 0)),
			outcome, location, int(entry.get("score", 0))], route.bind("run_over", {"summary": entry, "return_screen":"history"}))
	button("返回", route.bind("main_menu"), footer)
