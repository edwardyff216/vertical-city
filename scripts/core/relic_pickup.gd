extends RefCounted
## Choices waiting for player input are stored as JSON data in the run.
## The shop/chest/reward commits its purchase or claim before opening the picker.

const PENDING := "relic_pickup_choices"
const BOTTLES := {"bottled_flame":STS.CardType.ATTACK, "bottled_lightning":STS.CardType.SKILL, "bottled_tornado":STS.CardType.POWER}

static func enqueue(run: RunState, effect: Dictionary) -> void:
	if not run.flags.has(PENDING):
		run.flags[PENDING] = []
	(run.flags[PENDING] as Array).append(effect)

static func on_pickup(manager: Node, run: RunState, id: String) -> void:
	match id:
		"calling_bell":
			for tier: int in [STS.RelicTier.COMMON, STS.RelicTier.UNCOMMON, STS.RelicTier.RARE]:
				manager.add_relic(RewardGenerator.roll_relic(run, tier))
		"astrolabe", "empty_cage", "dollys_mirror", "bottled_flame", "bottled_lightning", "bottled_tornado":
			enqueue(run, {"id": id})
		"orrery", "tiny_house":
			var count := 5 if id == "orrery" else 1
			if id == "tiny_house":
				manager.modify_gold(50)
				manager.increase_max_hp(5)
				var upgradeable: Array = manager.get_upgradeable_deck_cards()
				if not upgradeable.is_empty():
					manager.upgrade_card_in_deck(run.rng.misc.pick(upgradeable))
				var potion := RewardGenerator.roll_random_potion(run)
				if manager.add_potion(potion) < 0 and not run.has_relic("sozu") and not potion.is_empty():
					enqueue(run, {"id":id, "replace_potion":potion})
			for i in count:
				var offers: Array = []
				for card in RewardGenerator.generate_card_reward(run):
					offers.append(card.to_dict())
				enqueue(run, {"id":id, "offer":offers, "index":i + 1, "count":count})
		"cauldron":
			if run.has_relic("sozu"):
				return
			var offers: Array = []
			for i in 5:
				var potion := RewardGenerator.roll_random_potion(run)
				if not potion.is_empty():
					offers.append(potion)
			enqueue(run, {"id":id, "potion_offers":offers})

static func request(manager: Node, run: RunState, effect: Dictionary) -> Dictionary:
	var id := str(effect["id"])
	var title := DataRegistry.get_relic(id).name_cn
	var cards: Array = []
	var count := 1
	var optional := false
	var action := "option"
	if effect.has("replace_potion"):
		title += " · 选择要替换的针剂，或取消"
		for i in run.potions.size():
			var potion := DataRegistry.get_potion(run.potions[i])
			cards.append({"slot":i, "name_cn":potion.name_cn if potion else "空针剂栏"})
		optional = true
	elif effect.has("potion_offers"):
		for i in (effect["potion_offers"] as Array).size():
			var pid := str(effect["potion_offers"][i])
			var potion := DataRegistry.get_potion(pid)
			cards.append({"id":pid, "index":i, "name_cn":potion.name_cn, "description_cn":potion.get_formatted_description(run.has_relic("sacred_bark"))})
		count = mini(run.potion_slots, cards.size())
		optional = true
		title += " · 选择要带走的针剂"
	elif effect.has("offer"):
		for raw: Dictionary in effect["offer"]:
			cards.append(CardInstance.from_dict(raw))
		action = "discover"
		optional = true
		title += " · 选择一张牌（%d/%d）" % [int(effect["index"]), int(effect["count"])]
	elif BOTTLES.has(id):
		for card in run.master_deck:
			if card.bottled_type.is_empty() and card.get_def().type == int(BOTTLES[id]):
				cards.append(card)
		action = "bottle"
		title += " · 选择起始手牌"
	elif id == "dollys_mirror":
		cards = run.master_deck
		action = "duplicate"
		title += " · 选择要复制的牌"
	else:
		cards = manager.get_removable_deck_cards()
		var transform := id == "astrolabe"
		count = mini(3 if transform else 2, cards.size())
		action = "transform" if transform else "remove"
		title += " · 选择要变化并升级的牌" if transform else " · 选择要移除的牌"
		optional = true
	return {"title_cn":title, "action_type":action, "cards":cards, "min_select":0 if optional else mini(count, cards.size()), "max_select":count, "can_cancel":optional}

static func apply(manager: Node, run: RunState, effect: Dictionary, selected: Array) -> void:
	var id := str(effect["id"])
	for choice: Variant in selected:
		if effect.has("replace_potion"):
			manager.remove_potion(int(choice["slot"]))
			manager.add_potion(str(effect["replace_potion"]))
		elif effect.has("potion_offers"):
			var pid := str(choice["id"])
			if manager.add_potion(pid) < 0 and not run.has_relic("sozu"):
				enqueue(run, {"id":id, "replace_potion":pid})
		elif effect.has("offer"):
			manager.add_card_to_deck(choice)
		elif BOTTLES.has(id):
			(choice as CardInstance).bottled_type = id.trim_prefix("bottled_")
			EventBus.deck_changed.emit()
		elif id == "dollys_mirror":
			manager.add_card_to_deck((choice as CardInstance).duplicate_as_new())
		elif id == "astrolabe":
			manager.transform_card_in_deck(choice, true)
		elif id == "empty_cage":
			manager.remove_card_from_deck(choice)
