extends "res://scripts/ui/screens/room_screen.gd"

func render() -> void:
	if run.current_room_data.has("boss_relic_chosen"):
		_finish_claim.call_deferred()
		return
	if run.is_midpoint_boss() and not run.flags.get("imprint_released", false):
		_render_midpoint()
		return
	page("缴获的管制物资", "treasure")
	if not run.current_room_data.has("boss_relics"):
		run.current_room_data["boss_relics"] = RewardGenerator.roll_boss_relics(run)
		RunManager.save_current_run()
	for id: String in run.current_room_data["boss_relics"]:
		var relic := DataRegistry.get_relic(id)
		var offer := button(relic.name_cn + "　" + relic.description_cn, _advance.bind(id))
		offer.tooltip_text = UIHelpers.item_detail(relic.description_cn, relic.flavor_cn)
	button("跳过遗物", _advance.bind(""), footer)


func _render_midpoint() -> void:
	var step: int = int(run.current_room_data.get("midpoint_page", 0))
	match step:
		0:
			page("F07 · 维生室", "event")
			paragraph("你贴近维生舱。一颗气泡沿玻璃往上爬，到了舱里那个人的嘴角才在耳机里破掉。教廷印在配给券上的那张脸，比眼前这张年轻得多。")
			paragraph("SISYPHUS // 通讯杂音 · 西西弗斯　「把手放好。多谢你陪我听到这儿。停机。」", body, Color("#d2ff3c"))
			paragraph("你想问他是哪一台。思想钢印已经替你的手找到了开关。")
			button("执行停机指令", _next_page.bind(1), footer)
		1:
			page("F07 · 维生室", "event")
			paragraph("你的拇指压到底。泵停了，西西弗斯最后一口气贴着玻璃散开。耳机里只剩你自己的指甲刮过机壳的声音。你掰开他的手，取出那把系着「井底防爆门」铜牌的钥匙。")
			button("带钥匙返回塔底", _next_page.bind(2), footer)
		2:
			page("F00 · 塔底藏身处", "event")
			paragraph("你沿检修梯回到工作台。无线电的收听钮还停在出发时那一道铅笔印上。你等了一会儿，把钥匙送进防爆门的锁孔。")
			button("用钥匙开门", _next_page.bind(3), footer)
		_:
			page("F00 · 防爆门后", "event")
			paragraph("你摊开《我们必须想象西西弗斯是幸福的》。有人划掉「幸福」，写上「痛苦」。笔尖戳穿了纸，在底下那封信上留下两个小孔。信封里还夹着一支思想钢印解离剂。")
			paragraph("西西弗斯的信　「读到这里，你已经替我关了泵。我用教廷留在你身上的那句话，让你的手替我做了选择。手是你的。这支解离剂也是。信写到这里，我把笔搁下。」")
			button("解除钢印", _release, footer)


func _next_page(index: int) -> void:
	run.current_room_data["midpoint_page"] = index
	RunManager.save_current_run()
	EventBus.map_updated.emit()
	render()


func _release() -> void:
	run.flags["imprint_released"] = true
	run.current_room_data.erase("midpoint_page")
	RunManager.save_current_run()
	EventBus.map_updated.emit()
	render()

func _advance(id: String) -> void:
	if busy:
		return
	busy = true
	if not id.is_empty():
		RunManager.add_relic(id)
	run.current_room_data["boss_relic_chosen"] = id
	RunManager.save_current_run()
	_finish_claim()

func _finish_claim() -> void:
	busy = true
	await RunManager.resolve_pending_relic_choices()
	if run.uses_typed_rooms():
		run.current_room_data = {"departure_pending": true}
		RunManager.save_current_run()
		route("departure")
		return
	run.current_room_data.clear()
	RunManager.advance_to_next_act()
	route("map")
