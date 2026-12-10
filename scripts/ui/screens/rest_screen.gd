extends "res://scripts/ui/screens/room_screen.gd"

func is_room() -> bool:
	return true

func render() -> void:
	page("维修工作台", "rest")
	run.flags["rested_last_room"] = true
	var heal := floori(run.max_hp * 0.30) + (15 if run.has_relic("regal_pillow") else 0)
	button("检修　回复 %d 点生命" % heal, _rest.bind(heal), body, not run.has_relic("coffee_dripper"))
	button("改装　升级一张牌", _alter_card.bind(true), body, not run.has_relic("fusion_hammer") and not RunManager.get_upgradeable_deck_cards().is_empty())
	if not run.has_ruby_key:
		button("申请通行许可　获得%s" % STS.get_key_name_cn(STS.KeyType.RUBY), _recall)
	if run.has_relic("shovel"):
		button("回收旧件　获得一件遗物", _dig)
	if run.has_relic("peace_pipe"):
		button("清理冗余　移除一张牌", _alter_card.bind(false), body, not RunManager.get_removable_deck_cards().is_empty())
	if run.has_relic("girya"):
		var reps := run.get_relic_counter("girya", 0)
		button("负载训练　力量 +1（%d / 3）" % reps, _lift, body, reps < 3)
	button("离开工作台", finish_room, footer)

func _rest(heal: int) -> void:
	if busy:
		return
	busy = true
	RunManager.heal_player(heal)
	if run.has_relic("dream_catcher"):
		var picked := await choose(RewardGenerator.generate_card_reward(run), "discover", DataRegistry.get_relic("dream_catcher").name_cn + " · 选择一张牌", 1, true)
		if not picked.is_empty():
			RunManager.add_card_to_deck(picked[0])
	finish_room()

func _alter_card(smith: bool) -> void:
	if busy:
		return
	busy = true
	var cards := RunManager.get_upgradeable_deck_cards() if smith else RunManager.get_removable_deck_cards()
	var picked := await choose(cards, "upgrade" if smith else "remove", "选择要升级的牌" if smith else "选择要移除的牌", 1, true)
	if not picked.is_empty():
		if smith:
			RunManager.upgrade_card_in_deck(picked[0])
		else:
			RunManager.remove_card_from_deck(picked[0])
		finish_room()
	busy = false

func _recall() -> void:
	RunManager.grant_key(STS.KeyType.RUBY)
	finish_room()

func _dig() -> void:
	RunManager.add_relic(RewardGenerator.roll_relic(run))
	finish_room()

func _lift() -> void:
	RunManager.increment_relic_counter("girya")
	finish_room()
