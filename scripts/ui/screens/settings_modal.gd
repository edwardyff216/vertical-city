extends "res://scripts/ui/screens/room_screen.gd"

func render() -> void:
	page("设置", "title")
	for key: String in ["master_volume", "bgm_volume", "sfx_volume"]:
		_volume(key)
	for key: String in ["fast_mode", "screen_shake", "confirm_end_turn", "show_card_hotkeys", "fullscreen"]:
		var toggle := CheckButton.new()
		toggle.text = str({"fast_mode":"快速模式", "screen_shake":"屏幕震动", "confirm_end_turn":"结束回合前确认", "show_card_hotkeys":"显示手牌快捷键", "fullscreen":"全屏"}[key])
		toggle.button_pressed = bool(GameSettings.get(key))
		body.add_child(toggle)
		toggle.toggled.connect(_toggle.bind(key))
	if bool(params.get("in_run", RunManager.is_run_active)):
		button("保存并回主菜单", _confirm_exit.bind(false))
		button("中止行动", _confirm_exit.bind(true))
	button("完成", _close, footer)

func _volume(key: String) -> void:
	var row := HBoxContainer.new()
	body.add_child(row)
	var label := paragraph(str({"master_volume":"总音量", "bgm_volume":"音乐", "sfx_volume":"音效"}[key]), row)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size.x = 108
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 1
	slider.step = 0.01
	slider.value = float(GameSettings.get(key))
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	slider.value_changed.connect(func(value: float):
		GameSettings.set(key, value)
		GameSettings.apply_audio_volumes()
		GameSettings.save_settings()
	)

func _toggle(value: bool, key: String) -> void:
	GameSettings.set(key, value)
	if key == "fullscreen":
		GameSettings.apply_fullscreen(value)
	GameSettings.save_settings()

func _close() -> void:
	EventBus.modal_closed.emit("settings", {})
	if params.has("return_screen"):
		route(str(params["return_screen"]))

func _confirm_exit(abandon: bool) -> void:
	var return_text := "回到主菜单后可以从当前房间继续行动。"
	if RunManager.run != null and RunManager.run.uses_runner_cards():
		return_text = "已结算的出牌、编队和敌人状态会随行动保存。"
	var action := "中止行动" if abandon else "保存并回主菜单"
	EventBus.modal_requested.emit("confirm", {
		"title": action,
		"message": "本次行动将结束并记入行动记录。" if abandon else return_text,
		"confirm_text": action, "on_confirm": _exit_run.bind(abandon),
	})

func _exit_run(abandon: bool) -> void:
	if abandon:
		RunManager.abandon_run()
	else:
		if RunManager.run != null and RunManager.run.uses_runner_cards() and not RunManager.save_current_run():
			EventBus.toast_requested.emit("当前行动尚未保存，请在结算完成后重试。", ThemeFactory.TEXT_GOLD)
			return
		route("main_menu")
