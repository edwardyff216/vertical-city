extends "res://scripts/ui/screens/room_screen.gd"
## Shared interpreter for the options in EventDef.pages and NeowData.

signal matching_finished
var forced_page: String = ""
var encounter: Dictionary = {}
var flips: Array[int] = []
var match_buttons: Array[Button] = []
var match_input_locked: bool = false

func value(data: Dictionary, key: String, fallback: Variant) -> Variant:
	return data.get("a15_" + key, data.get(key, fallback)) if run.ascension >= 15 else data.get(key, fallback)

func option_hint(option: Dictionary) -> String:
	var hint := str(value(option, "sublabel_cn", ""))
	if not hint.contains("{"):
		return hint
	for effect: Dictionary in option.get("effects", []):
		if effect["op"] == "event_lose_hp" and hint.contains("{hp}"):
			return hint.format({"hp": RunManager.preview_outside_combat_damage(int(value(effect, "amount", 0)))})
		var data: Dictionary = effect.get("params", {})
		match str(effect.get("handler", "")):
			"scrap_ooze_reach":
				return hint.format({"hp": RunManager.preview_outside_combat_damage(_scrap_cost(data)), "chance": _retry_chance(data, "base_chance")})
			"dead_adventurer_search":
				return hint.format({"gold": data["gold"], "chance": _retry_chance(data, "base_fight_chance")})
			"knowing_skull_ask":
				var cost := _skull_cost(data)
				var result: String = hint.format({"hp": RunManager.preview_outside_combat_damage(cost), "gold": data.get("amount", 0)})
				if run.has_relic("tungsten_rod"):
					result += " / 办理需至少 %d HP" % (cost + 1)
				return result
	return hint

func _retry_chance(data: Dictionary, base: String) -> int:
	var attempts := int(run.current_room_data.get("attempt", 0))
	return clampi(int(value(data, base, 25)) + attempts * int(data["step_chance"]), 0, 100)

func _scrap_cost(data: Dictionary) -> int:
	return int(value(data, "base_dmg", 3)) + int(run.current_room_data.get("attempt", 0))

func eligible(option: Dictionary) -> bool:
	var cond: Dictionary = option.get("condition", {})
	var cost := int(value(cond, "min_gold", 0))
	var minimum_hp := int(cond.get("min_hp", 0))
	for effect: Dictionary in option.get("effects", []):
		if effect["op"] == "event_lose_gold" and not effect.get("all", false):
			cost = maxi(cost, int(value(effect, "amount", 0)))
		if effect.get("handler") == "falling_lose_card":
			if _removable_type(int(effect["params"]["card_type"])).is_empty():
				return false
		if effect.get("handler") == "knowing_skull_ask":
			minimum_hp = _skull_cost(effect["params"]) + 1
	if run.gold < cost or run.hp < minimum_hp or run.event_pool_floor() < int(cond.get("min_floor", 0)):
		return false
	if cond.has("has_relic") and not run.has_relic(str(cond["has_relic"])):
		return false
	if cond.has("missing_relic") and run.has_relic(str(cond["missing_relic"])):
		return false
	if cond.get("has_potion", false) and run.get_potion_count() == 0:
		return false
	if cond.get("has_upgradeable", false) and RunManager.get_upgradeable_deck_cards().is_empty():
		return false
	if cond.get("has_card", false) and run.master_deck.is_empty():
		return false
	var removable: int = maxi(int(cond.get("min_removable", 0)), int(bool(cond.get("has_removable", false))))
	if RunManager.get_removable_deck_cards().size() < removable:
		return false
	if cond.has("min_attack_damage"):
		for card in run.master_deck:
			var def := card.get_def()
			if def.type == STS.CardType.ATTACK and def.get_damage(card.upgrade_level) >= int(cond["min_attack_damage"]):
				return true
		return false
	return true

func apply_option(option: Dictionary) -> void:
	forced_page = ""
	encounter = {}
	for effect: Dictionary in option.get("effects", []):
		await _apply(effect)
		if run.hp <= 0 or not encounter.is_empty():
			break

func _apply(effect: Dictionary) -> void:
	var op := str(effect["op"])
	var amount := int(value(effect, "amount", 0))
	var count := int(value(effect, "count", 1))
	var pct := float(value(effect, "pct", 0))
	var scaled := roundi(run.max_hp * pct)
	match op:
		"event_gain_gold":
			RunManager.modify_gold(amount)
		"event_lose_gold":
			RunManager.modify_gold(-run.gold if effect.get("all", false) else -amount)
		"event_heal", "event_heal_pct":
			RunManager.heal_player(amount if effect.has("amount") else scaled)
		"event_lose_hp", "event_lose_hp_pct":
			RunManager.damage_player_outside_combat(amount if effect.has("amount") else scaled, heading.text, true)
		"event_increase_max_hp":
			RunManager.increase_max_hp(amount, bool(effect.get("also_heal", true)))
		"event_decrease_max_hp":
			RunManager.decrease_max_hp(amount if effect.has("amount") else scaled)
		"event_add_card":
			if effect.has("card_id"):
				for i in count:
					RunManager.add_card_to_deck(str(effect["card_id"]))
			else:
				await _draft(effect, count)
		"event_add_curse":
			for i in count:
				var id := str(effect.get("card_id", ""))
				if id.is_empty():
					var def: CardDef = run.rng.card.pick(DataRegistry.get_curse_pool()) as CardDef
					id = def.id
				RunManager.add_card_to_deck(id)
		"event_add_potion":
			for i in count:
				var id := str(effect.get("potion_id", ""))
				if id.is_empty():
					id = RewardGenerator.roll_random_potion(run)
				RunManager.add_potion(id)
		"event_add_relic":
			RunManager.add_relic(str(effect["relic_id"]))
		"event_remove_relic":
			RunManager.remove_relic(str(effect["relic_id"]))
		"event_add_random_relic":
			RunManager.add_relic(RewardGenerator.roll_relic(run, int(effect.get("tier", -1))))
		"event_upgrade_random":
			var cards := RunManager.get_upgradeable_deck_cards()
			run.rng.event.shuffle_array(cards)
			for card: CardInstance in cards.slice(0, count):
				RunManager.upgrade_card_in_deck(card)
		"event_remove_card_choose", "event_upgrade_card_choose", "event_transform_card_choose", "event_duplicate_card_choose":
			var action := op.trim_prefix("event_").trim_suffix("_card_choose")
			var cards: Array = RunManager.get_removable_deck_cards()
			if action == "upgrade":
				cards = RunManager.get_upgradeable_deck_cards()
			elif action == "duplicate":
				cards = run.master_deck
			var title := str({"upgrade":"选择要升级的牌", "remove":"选择要移除的牌", "transform":"选择要变化的牌", "duplicate":"选择要复制的牌"}[action])
			for card: CardInstance in await choose(cards, action, title, count):
				match action:
					"upgrade":
						RunManager.upgrade_card_in_deck(card)
					"remove":
						RunManager.remove_card_from_deck(card)
					"transform":
						RunManager.transform_card_in_deck(card)
					"duplicate":
						RunManager.add_card_to_deck(card.duplicate_as_new())
		"event_start_combat":
			encounter = effect.duplicate(true)
		"event_custom":
			await _custom(str(effect["handler"]), effect.get("params", {}))
		_:
			push_error("未知事件指令 " + op)

func _draft(effect: Dictionary, count: int = 1) -> void:
	var rarity := int(effect.get("rarity", -1))
	var pool: Array[CardDef]
	if effect.get("pool", "class") == "colorless":
		pool = DataRegistry.get_colorless_pool(rarity, true, run.uses_chassis_cards())
		if pool.is_empty() and run.uses_chassis_cards():
			pool = DataRegistry.get_colorless_pool(-1, true, true)
	else:
		pool = DataRegistry.get_reward_card_pool(run.character_class, rarity, run.uses_chassis_cards(), run.uses_runner_cards())
	run.rng.card.shuffle_array(pool)
	if effect.get("choose", false):
		var cards: Array[CardInstance] = []
		for def: CardDef in pool.slice(0, int(effect.get("choices", 3))):
			cards.append(DataRegistry.create_card_instance(def.id))
		for pick: CardInstance in await choose(cards, "discover", "选择加入牌组的牌", count, bool(effect.get("can_cancel", true))):
			RunManager.add_card_to_deck(pick)
	else:
		for def: CardDef in pool.slice(0, count):
			RunManager.add_card_to_deck(def.id)

func _removable_type(card_type: int) -> Array[CardInstance]:
	var out: Array[CardInstance] = []
	for card in RunManager.get_removable_deck_cards():
		if card.get_def().type == card_type:
			out.append(card)
	return out

func _skull_cost(data: Dictionary) -> int:
	return int(data["base_cost"]) + int(run.current_room_data.get("skull_" + str(data["kind"]), 0))

func _custom(handler: String, data: Dictionary) -> void:
	var rng := run.rng.event
	match handler:
		"swap_starter_relic_boss":
			var excluded: Array[String] = []
			for relic: RelicDef in DataRegistry.relics.values():
				if not relic.replaces_relic.is_empty():
					excluded.append(relic.id)
			RunManager.remove_relic(STS.get_starting_relic_id(run.character_class, run.uses_runner_cards()))
			RunManager.add_relic(RewardGenerator.roll_relic(run, STS.RelicTier.BOSS, true, excluded))
		"chance_add_curse":
			if rng.chance_percent(float(value(data, "chance", 0))):
				RunManager.add_card_to_deck(str(data["card_id"]))
		"face_trader_random_face", "cursed_tome_random_book":
			RunManager.add_relic(str(rng.pick(data["pool"])))
		"replace_strikes_with_bites":
			for card: CardInstance in run.master_deck.duplicate():
				var def: CardDef = card.get_def()
				if def.has_tag("starter") and def.has_tag("strike"):
					RunManager.remove_card_from_deck(card, false, true)
			for i in int(data["count"]):
				RunManager.add_card_to_deck("bite")
		"upgrade_all_cards", "upgrade_all_strikes_defends":
			for card in RunManager.get_upgradeable_deck_cards():
				var def: CardDef = card.get_def()
				var starter: bool = def.has_tag("starter") and (def.has_tag("strike") or def.has_tag("defend"))
				if handler == "upgrade_all_cards" or starter:
					RunManager.upgrade_card_in_deck(card)
		"falling_lose_card":
			var cards := _removable_type(int(data["card_type"]))
			if not cards.is_empty():
				RunManager.remove_card_from_deck(rng.pick(cards))
		"library_draft_20":
			await _draft({"choose": true, "choices": int(data.get("choices", 20))})
		"sensory_stone_draft":
			for i in int(data["packs"]):
				await _draft({"choose": true, "pool": "colorless"})
		"we_meet_again_offer":
			var slots: Array[int] = []
			for i in run.potions.size():
				if not run.potions[i].is_empty():
					slots.append(i)
			if not slots.is_empty():
				RunManager.remove_potion(int(rng.pick(slots)))
		"knowing_skull_ask":
			var key := "skull_" + str(data["kind"])
			RunManager.damage_player_outside_combat(_skull_cost(data), heading.text, true)
			if run.hp <= 0:
				return
			run.current_room_data[key] = int(run.current_room_data.get(key, 0)) + 1
			match str(data["kind"]):
				"gold":
					RunManager.modify_gold(int(data["amount"]))
				"potion":
					RunManager.add_potion(RewardGenerator.roll_random_potion(run))
				"colorless":
					await _draft({"pool":"colorless"})
		"scrap_ooze_reach":
			var attempt := int(run.current_room_data.get("attempt", 0))
			RunManager.damage_player_outside_combat(_scrap_cost(data), heading.text, true)
			if run.hp <= 0:
				return
			if rng.chance_percent(_retry_chance(data, "base_chance")):
				RunManager.add_relic(RewardGenerator.roll_relic(run))
				forced_page = "res_success"
			run.current_room_data["attempt"] = attempt + 1
		"dead_adventurer_search":
			_search_adventurer(data)
		"mind_bloom_act1_boss":
			encounter = {"encounter_id": str(data["encounter_id"]), "reward_relic_tier": STS.RelicTier.RARE, "reward_gold": int(value(data, "gold", 100))}
		"colosseum_nobs":
			encounter = {"encounter_id": str(data["encounter_id"]), "reward_gold": int(data["reward_gold"]), "reward_relic_tiers":[STS.RelicTier.RARE, STS.RelicTier.UNCOMMON]}
		"bonfire_spirits_offer":
			await _offer_card()
		"note_for_yourself_swap":
			await _swap_note(str(data["default_card"]))
		"wheel_of_change_spin":
			match rng.randi_range(0, 5):
				0:
					RunManager.modify_gold(run.act * 100)
				1:
					RunManager.add_relic(RewardGenerator.roll_relic(run))
				2:
					RunManager.heal_player(run.max_hp)
				3:
					RunManager.add_card_to_deck("decay")
				4:
					await _apply({"op":"event_remove_card_choose"})
				5:
					RunManager.damage_player_outside_combat(roundi(run.max_hp * float(value(data, "dmg_pct", 0.1))), heading.text, true)
		"match_and_keep_play":
			await _play_matching(data)
		_:
			push_error("未知事件处理器 " + handler)

func _search_adventurer(data: Dictionary) -> void:
	var rng := run.rng.event
	var room := run.current_room_data
	if not room.has("search_order"):
		var loot := ["gold", "relic", "nothing"]
		rng.shuffle_array(loot)
		room["search_order"] = loot
	var attempt := int(room.get("attempt", 0))
	var chance := _retry_chance(data, "base_fight_chance")
	var order: Array = room["search_order"]
	if rng.chance_percent(chance):
		encounter = {"encounter_id": str(rng.pick(data["encounter_pool"])), "reward_gold": int(data["gold"]) if order.find("gold") >= attempt else 0}
		if order.find("relic") >= attempt:
			encounter["reward_relic_tier"] = RewardGenerator.roll_relic_tier(run.rng.relic)
		return
	match str(order[attempt]):
		"gold":
			RunManager.modify_gold(int(data["gold"]))
		"relic":
			RunManager.add_relic(RewardGenerator.roll_relic(run))
	room["attempt"] = attempt + 1
	if attempt + 1 >= order.size():
		forced_page = "res_looted"

func _offer_card() -> void:
	var chosen := await choose(RunManager.get_removable_deck_cards(), "remove", "选择送到互助炉回收的牌")
	if chosen.is_empty():
		return
	var card: CardInstance = chosen[0]
	var rarity := card.get_def().rarity
	RunManager.remove_card_from_deck(card)
	match rarity:
		STS.CardRarity.CURSE:
			RunManager.add_relic("spirit_poop")
		STS.CardRarity.COMMON:
			RunManager.heal_player(5)
		STS.CardRarity.UNCOMMON:
			RunManager.heal_player(run.max_hp)
		STS.CardRarity.RARE:
			RunManager.increase_max_hp(10)
			RunManager.heal_player(run.max_hp)

func _swap_note(default_id: String) -> void:
	var chosen := await choose(RunManager.get_removable_deck_cards(), "remove", "选择留给下一班的牌")
	if chosen.is_empty():
		return
	var card: CardInstance = chosen[0]
	var note := ConfigFile.new()
	var path := GameSettings.settings_path.get_base_dir().path_join("note_for_yourself.cfg")
	if FileAccess.file_exists(path):
		note.load(path)
	var stored_id := str(note.get_value("card", "id", default_id))
	var level := int(note.get_value("card", "level", 0))
	RunManager.remove_card_from_deck(card)
	RunManager.add_card_to_deck(stored_id, level)
	note.set_value("card", "id", card.def_id)
	note.set_value("card", "level", card.upgrade_level)
	note.save(path)

func _play_matching(data: Dictionary) -> void:
	var room := run.current_room_data
	if not room.has("match_cards"):
		var pool := DataRegistry.get_reward_card_pool(run.character_class, -1, run.uses_chassis_cards(), run.uses_runner_cards())
		run.rng.event.shuffle_array(pool)
		var curse: CardDef = run.rng.event.pick(DataRegistry.get_curse_pool()) as CardDef
		var ids: Array[String] = [curse.id, curse.id]
		for def: CardDef in pool.slice(0, int(data["pairs"]) - 1):
			ids.append(def.id)
			ids.append(def.id)
		run.rng.event.shuffle_array(ids)
		room["match_cards"] = ids
		room["match_won"] = []
		room["match_turns"] = int(data["attempts"])
		RunManager.save_current_run()
	while int(room["match_turns"]) > 0:
		var remaining: int = int(room["match_turns"])
		open_reading_page("错版校对台", {"text_cn": "你把底片按回格口。计次轮剩 %d 格。翻开两张相同的底片，就可带走其中一张的副本。" % remaining})
		var grid := GridContainer.new()
		grid.name = "ProofTable"
		grid.columns = 4
		reader.choices.add_child(grid)
		match_buttons.clear()
		flips.clear()
		match_input_locked = false
		for i in (room["match_cards"] as Array).size():
			var won: bool = (room["match_won"] as Array).has(i)
			var btn := button("已配对" if won else "？", _flip.bind(i), grid, not won)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(80, 62)
			btn.accessibility_name = "底片 %d，%s" % [i + 1, "已配对" if won else "未翻开"]
			match_buttons.append(btn)
		for btn: Button in match_buttons:
			if not btn.disabled:
				btn.grab_focus()
				break
		await matching_finished
		room["match_turns"] = int(room["match_turns"]) - 1
		RunManager.save_current_run()

func _flip(index: int) -> void:
	if match_input_locked or flips.has(index):
		return
	flips.append(index)
	var room := run.current_room_data
	var ids: Array = room["match_cards"]
	match_buttons[index].text = DataRegistry.get_card(str(ids[index])).name_cn
	if flips.size() == 2:
		match_input_locked = true
		if ids[flips[0]] == ids[index]:
			(room["match_won"] as Array).append_array(flips)
			RunManager.add_card_to_deck(str(ids[index]))
		await get_tree().create_timer(0.7).timeout
		matching_finished.emit()
