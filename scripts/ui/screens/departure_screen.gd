extends "res://scripts/ui/screens/room_screen.gd"


func render() -> void:
	page("去留点", "event")
	if run.is_tower_campaign():
		var minutes: int = floori(run.floor_play_seconds / 60.0)
		paragraph("%s　·　已走 %d 间　·　用时 %d 分 %02d 秒" % [run.get_location_name_cn(), run.visited_nodes.size(), minutes, int(run.floor_play_seconds) % 60])
	paragraph("撤离可带回 %d 回收点。" % RunManager.salvage_value(), body, ThemeFactory.TEXT_GOLD)
	if not RunManager.recovery_options().is_empty():
		paragraph("从本趟获得的卡牌或遗物里选一件，带回藏身处登记为蓝图。")
	if run.is_tower_campaign() and run.can_advance_act():
		var next: Dictionary = RunState.TowerFloors.by_number(run.tower_floor + 1)
		paragraph("下一层　%s · %s　%s\n%d 列 × %d 排，另设首领厅。常规路线参考 %d 分钟。" % [next.id, next.name_cn, next.tier_cn, RunState.TowerFloors.COLUMNS, RunState.TowerFloors.ROWS, next.target_minutes])
	elif run.can_advance_act():
		var dimensions: String = "1 列 × 4 间" if run.act == 3 else "%d 列 × %d 排" % [MapGenerator.GRID_COLUMNS, MapGenerator.GRID_ROWS]
		paragraph("下一层 · %s。继续探索会保留本趟牌组；阵亡时只结算一半回收点。" % dimensions)
	elif run.act == 3 and not run.is_tower_campaign():
		paragraph("终幕入口缺少通行许可，本趟可在此撤离。")
	else:
		if run.is_tower_campaign():
			paragraph("T-00:00　塔顶观测记录", body, ThemeFactory.TEXT_GOLD)
			paragraph(RunState.TowerFloors.IMPACT_CN)
		else:
			paragraph("已抵达终点。撤离以结算本趟收获。")
	footer.add_theme_constant_override("separation", 18)
	var exit := button("撤离", _choose_recovery, footer)
	exit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeFactory.apply_styled_button(exit, "success", 25)
	exit.grab_focus()
	if run.can_advance_act():
		var advance := button("上楼", _confirm_advance, footer)
		advance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ThemeFactory.apply_styled_button(advance, "gold", 25)


func _choose_recovery() -> void:
	page("撤离 · 带回一份蓝图", "event")
	var choices: Dictionary = RunManager.recovery_options()
	for key: String in choices:
		button(("卡牌　" if key.begins_with("card:") else "遗物　") + str(choices[key]), _confirm_exit.bind(key))
	button("只带回回收点", _confirm_exit.bind(""), body)
	button("返回去留点", render, footer)


func _confirm_exit(key: String) -> void:
	var message: String = "带回 %d 回收点，结束本趟行动。" % RunManager.salvage_value()
	if not key.is_empty():
		message += "「%s」将加入藏身处的开局配给池。" % GameSettings.blueprint_name(key)
	EventBus.modal_requested.emit("confirm", {"title":"确认撤离", "message":message, "confirm_text":"撤离", "on_confirm":_extract.bind(key)})


func _extract(key: String) -> void:
	if busy or not run.current_room_data.has("departure_pending"):
		return
	if not key.is_empty() and not RunManager.recovery_options().has(key):
		return
	busy = true
	run.flags["extracted"] = true
	run.flags["recovered_blueprint"] = key
	var victory: bool = run.tower_floor == RunState.TowerFloors.COUNT if run.is_tower_campaign() else run.act >= 3
	var heart: bool = run.act == 4
	if run.is_tower_campaign():
		var final_encounter: String = run.second_boss_id if not run.second_boss_id.is_empty() else run.boss_id
		heart = victory and final_encounter in [RunState.TOWER_FINALE_ID, "corrupt_heart"]
	if RunManager.finish_run(victory, heart).is_empty():
		run.flags.erase("extracted")
		run.flags.erase("recovered_blueprint")
		busy = false


func _confirm_advance() -> void:
	EventBus.modal_requested.emit("confirm", {"title":"继续探索", "message":"离开本层，携带当前牌组和遗物进入下一层。", "confirm_text":"上楼", "on_confirm":_advance})


func _advance() -> void:
	if not busy and run.current_room_data.has("departure_pending") and RunManager.advance_to_next_act():
		busy = true
		route("map")
