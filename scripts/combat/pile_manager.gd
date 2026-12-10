class_name PileManager
extends RefCounted
## 1:1 牌堆管理器：抽牌堆（index 0 为牌堆顶）、手牌（上限 10）、弃牌堆、消耗堆、暂存区（limbo）。
## 处理固有/瓶装置顶、洗牌遗物、消耗联动、弃牌联动、预见（Scry）与回合末手牌结算。


func init_piles_from_deck(state: CombatState, source_deck: Array[CardInstance] = []) -> void:
	state.draw_pile.clear()
	state.hand.clear()
	state.discard_pile.clear()
	state.exhaust_pile.clear()
	state.limbo.clear()

	var deck: Array[CardInstance] = source_deck
	if deck.is_empty() and state.run != null:
		deck = state.run.master_deck

	var innate_cards: Array[CardInstance] = []
	var normal_cards: Array[CardInstance] = []
	for c: CardInstance in deck:
		if c == null:
			continue
		var copy: CardInstance = c.duplicate_for_combat()
		if copy.is_innate():
			innate_cards.append(copy)
		else:
			normal_cards.append(copy)

	state.shuffle_rng.shuffle_array(normal_cards)
	state.shuffle_rng.shuffle_array(innate_cards)

	# 固有牌（含瓶装火焰/闪电/旋风）置顶于抽牌堆（index 0）
	for ic: CardInstance in innate_cards:
		state.draw_pile.append(ic)
	for nc: CardInstance in normal_cards:
		state.draw_pile.append(nc)

	emit_piles_changed(state)


func draw_cards(
	count: int,
	state: CombatState,
	power_mgr: PowerManager,
	action_mgr: ActionManager = null,
	opening_draw: bool = false
) -> Array[CardInstance]:
	var drawn: Array[CardInstance] = []
	if count <= 0 or state == null or state.combat_over:
		return drawn
	if state.player.has_power("no_draw"):
		return drawn

	for _i: int in range(count):
		if state.hand.size() >= STS.MAX_HAND_SIZE:
			state.emit_bus("toast_requested", ["手牌已满（上限 10 张）", Color(0.95, 0.78, 0.35, 1.0)])
			break
		if state.draw_pile.is_empty():
			if state.discard_pile.is_empty():
				break
			shuffle_discard_into_draw(state, power_mgr, action_mgr)
		if state.draw_pile.is_empty():
			break

		var card: CardInstance = state.draw_pile.pop_front() as CardInstance
		if card == null:
			continue
		state.hand.append(card)
		drawn.append(card)

		# 混乱（Snecko）：抽到时随机化本场费用 0..3（不影响 X 费与无法打出牌）
		var def: CardDef = card.get_def()
		if state.player.has_power("confused") and def != null:
			var base_c: int = def.get_cost(card.upgrade_level)
			if base_c >= 0:
				card.cost_override_combat = state.card_random_rng.randi_range(0, 3)

		state.emit_bus("card_drawn", [card])
		state.emit_bus("sfx_requested", ["card_draw", {}])

		if is_instance_valid(state.runner_host):
			state.runner_host.runner_on_draw(card, opening_draw)
		_trigger_on_card_drawn(card, state, power_mgr, action_mgr)

	emit_piles_changed(state)
	return drawn


func _trigger_on_card_drawn(
	card: CardInstance,
	state: CombatState,
	power_mgr: PowerManager,
	action_mgr: ActionManager
) -> void:
	var def: CardDef = card.get_def()
	if def == null:
		return

	# 虚空（void）：抽到时失去 1 点能量
	if def.id == "void":
		state.player.energy = maxi(0, state.player.energy - 1)
		state.emit_bus("energy_changed", [state.player.energy, state.player.max_energy])

	# 机械降神（deus_ex_machina）：抽到时自动消耗并加入 2（升级 3）张奇迹到手牌
	elif def.id == "deus_ex_machina":
		exhaust_card(card, state, power_mgr, STS.CardPile.HAND, false)
		if state.on_draw_effects.is_valid():
			state.on_draw_effects.call(def.get_effects(card.upgrade_level), {"card":card, "source":state.player})
		else:
			generate_miracles(card, state)

	# 无尽苦痛（endless_agony）：抽到时复制 1 张自身到手牌
	elif def.id == "endless_agony":
		var clone: CardInstance = card.duplicate_as_new()
		if state.hand.size() < STS.MAX_HAND_SIZE:
			state.hand.append(clone)
			state.emit_bus("card_created_in_combat", [clone, STS.CardPile.HAND])
		else:
			state.discard_pile.append(clone)
			state.emit_bus("card_created_in_combat", [clone, STS.CardPile.DISCARD])

	# 进化（evolve）：抽到状态牌时额外抽牌
	if def.type == STS.CardType.STATUS and state.player.has_power("evolve"):
		var ev_draw: int = state.player.get_power("evolve")
		if action_mgr != null:
			action_mgr.add_to_top(func() -> void:
				draw_cards(ev_draw, state, power_mgr, action_mgr)
			, "evolve_draw")
		else:
			draw_cards(ev_draw, state, power_mgr, null)

	# 火焰吐息（fire_breathing）：抽到状态牌或诅咒牌时对全体敌人造成伤害
	if (def.type == STS.CardType.STATUS or def.type == STS.CardType.CURSE) and state.player.has_power("fire_breathing"):
		var fb_dmg: int = state.player.get_power("fire_breathing")
		for e: EnemyCombatant in state.get_alive_enemies():
			var res: Dictionary = DamageCalc.apply_damage_to_entity(state.player, e, fb_dmg, state, false, false, false)
			if bool(res.get("lethal", false)):
				power_mgr.on_enemy_died(e, state)


func generate_miracles(card: CardInstance, state: CombatState) -> void:
	for i: int in range(card.get_def().get_magic(card.upgrade_level)):
		create_card_in_pile("miracle", STS.CardPile.HAND, state)


func shuffle_discard_into_draw(
	state: CombatState,
	power_mgr: PowerManager,
	action_mgr: ActionManager = null
) -> void:
	if state.discard_pile.is_empty():
		return
	for c: CardInstance in state.discard_pile:
		state.draw_pile.append(c)
	state.discard_pile.clear()
	state.shuffle_rng.shuffle_array(state.draw_pile)
	state.emit_bus("sfx_requested", ["card_shuffle", {}])

	# 日晷（sundial）：每洗牌 3 次获得 2 点能量
	if state.has_relic("sundial"):
		var sc: int = state.get_relic_counter("sundial", 0) + 1
		if sc >= 3:
			sc = 0
			state.player.energy += 2
			state.trigger_relic_fx("sundial")
			state.emit_bus("energy_changed", [state.player.energy, state.player.max_energy])
		state.set_relic_counter("sundial", sc)

	# 算盘（the_abacus）：每次洗牌获得 6 点格挡
	if state.has_relic("the_abacus"):
		state.trigger_relic_fx("the_abacus")
		power_mgr.gain_block(state.player, 6, state, true)

	# 香料（melange）：每次洗牌预见 3
	if state.has_relic("melange") and action_mgr != null:
		state.trigger_relic_fx("melange")
		action_mgr.add_to_bottom(func() -> void:
			scry_cards(3, state, power_mgr, action_mgr)
		, "melange_scry")

	emit_piles_changed(state)


func discard_card(
	card: CardInstance,
	state: CombatState,
	power_mgr: PowerManager,
	is_manual: bool = true,
	from_pile: int = STS.CardPile.HAND,
	action_mgr: ActionManager = null
) -> void:
	if card == null or state == null:
		return
	_remove_from_pile(card, from_pile, state)
	card.reset_turn_modifiers(true)
	state.discard_pile.append(card)
	state.emit_bus("card_discarded", [card])

	if is_manual:
		state.player.cards_discarded_this_turn += 1
		var def: CardDef = card.get_def()
		# 反射（reflex）：被弃置时抽 2/3 张牌
		if def != null and def.id == "reflex":
			var r_draw: int = maxi(2, def.get_magic(card.upgrade_level))
			if action_mgr != null:
				action_mgr.add_to_bottom(func() -> void:
					draw_cards(r_draw, state, power_mgr, action_mgr)
				, "reflex_draw")
			else:
				draw_cards(r_draw, state, power_mgr, null)
		# 战术大师（tactician）：被弃置时获得 1/2 点能量
		elif def != null and def.id == "tactician":
			var t_en: int = maxi(1, def.get_magic(card.upgrade_level))
			state.player.energy += t_en
			state.emit_bus("energy_changed", [state.player.energy, state.player.max_energy])

		# 悬浮风筝（hovering_kite）：每回合首次主动弃牌 +1 能量
		if state.has_relic("hovering_kite") and not state.player.hovering_kite_used_this_turn:
			state.player.hovering_kite_used_this_turn = true
			state.player.energy += 1
			state.trigger_relic_fx("hovering_kite")
			state.emit_bus("energy_changed", [state.player.energy, state.player.max_energy])

		# 坚韧绷带（tough_bandages）：每弃置 1 张牌获得 3 点格挡
		if state.has_relic("tough_bandages"):
			state.trigger_relic_fx("tough_bandages")
			power_mgr.gain_block(state.player, 3, state, true)

		# 丁肖（tingsha）：每弃置 1 张牌对随机敌人造成 3 点伤害
		if state.has_relic("tingsha"):
			state.trigger_relic_fx("tingsha")
			var target: EnemyCombatant = state.get_random_alive_enemy()
			if target != null:
				var res: Dictionary = DamageCalc.apply_damage_to_entity(state.player, target, 3, state, false, false, false)
				if bool(res.get("lethal", false)):
					power_mgr.on_enemy_died(target, state)

	emit_piles_changed(state)


func exhaust_card(
	card: CardInstance,
	state: CombatState,
	power_mgr: PowerManager,
	from_pile: int = STS.CardPile.HAND,
	allow_strange_spoon: bool = false,
	action_mgr: ActionManager = null
) -> bool:
	if card == null or state == null:
		return false

	# 奇异匙（strange_spoon）：打出消耗牌时 50% 改为弃置
	if allow_strange_spoon and state.has_relic("strange_spoon"):
		var cdef: CardDef = card.get_def()
		if cdef == null or (cdef.type != STS.CardType.STATUS and cdef.type != STS.CardType.CURSE):
			if state.card_random_rng.chance(0.5):
				state.trigger_relic_fx("strange_spoon")
				discard_card(card, state, power_mgr, false, from_pile, action_mgr)
				return false

	_remove_from_pile(card, from_pile, state)
	card.reset_turn_modifiers(true)
	state.exhaust_pile.append(card)
	state.player.cards_exhausted_this_turn += 1
	state.player.cards_exhausted_this_combat += 1
	state.emit_bus("card_exhausted", [card])
	state.emit_bus("sfx_requested", ["card_exhaust", {}])

	var def: CardDef = card.get_def()
	# 死灵诅咒（necronomicurse）：被消耗时无法逃离，立刻回到手牌
	if def != null and def.id == "necronomicurse":
		create_card_in_pile("necronomicurse", STS.CardPile.HAND, state, false)

	# 哨卫（sentinel）：被消耗时获得 2/3 点能量
	if def != null and def.id == "sentinel":
		var sen_e: int = 3 if card.upgrade_level > 0 else 2
		state.player.energy += sen_e
		state.emit_bus("energy_changed", [state.player.energy, state.player.max_energy])

	# 无痛（feel_no_pain）：每消耗 1 张牌获得格挡
	if state.player.has_power("feel_no_pain"):
		power_mgr.gain_block(state.player, state.player.get_power("feel_no_pain"), state, true)

	# 黑暗拥抱（dark_embrace）：每消耗 1 张牌抽牌
	if state.player.has_power("dark_embrace"):
		var de_draw: int = state.player.get_power("dark_embrace")
		if action_mgr != null:
			action_mgr.add_to_bottom(func() -> void:
				draw_cards(de_draw, state, power_mgr, action_mgr)
			, "dark_embrace_draw")
		else:
			draw_cards(de_draw, state, power_mgr, null)

	# 卡戎之灰（charons_ashes）：每消耗 1 张牌对全体敌人造成 3 点伤害
	if state.has_relic("charons_ashes"):
		state.trigger_relic_fx("charons_ashes")
		for e: EnemyCombatant in state.get_alive_enemies():
			var res: Dictionary = DamageCalc.apply_damage_to_entity(state.player, e, 3, state, false, false, false)
			if bool(res.get("lethal", false)):
				power_mgr.on_enemy_died(e, state)

	# 枯树枝（dead_branch）：每消耗 1 张牌随机生成 1 张职业牌到手牌
	if state.has_relic("dead_branch"):
		var rand_id: String = pick_random_card_id(state, "class")
		if not rand_id.is_empty():
			state.trigger_relic_fx("dead_branch")
			create_card_in_pile(rand_id, STS.CardPile.HAND, state, false)

	emit_piles_changed(state)
	return true


func create_card_in_pile(
	card_id: String,
	pile: int,
	state: CombatState,
	upgraded: bool = false,
	position: String = "random",
	modifiers: Dictionary = {}
) -> CardInstance:
	if card_id.is_empty() or state == null:
		return null
	var up_lv: int = 1 if upgraded else 0
	var inst: CardInstance = null
	var reg: Node = state.get_data_registry()
	if reg != null and reg.has_method("create_card_instance"):
		inst = reg.call("create_card_instance", card_id, up_lv) as CardInstance
	if inst == null:
		inst = CardInstance.new(card_id, up_lv)
	inst.element_override = str(modifiers.get("element_override", ""))
	if modifiers.get("sample_snapshot") is Dictionary:
		inst.sample_snapshot = modifiers.sample_snapshot.duplicate(true)
	inst.master_uid = 0 # 战斗临时牌不回写主牌组

	# 掌控现实（master_reality）：战斗中生成的卡牌自动升级
	if state.player.has_power("master_reality") and inst.can_upgrade():
		inst.upgrade()

	if bool(modifiers.get("cost_zero_turn", false)):
		inst.cost_override_turn = 0
	if bool(modifiers.get("cost_zero_combat", false)):
		inst.cost_override_combat = 0
	if modifiers.has("cost_override_combat"):
		inst.cost_override_combat = int(modifiers.cost_override_combat)
	if bool(modifiers.get("ethereal", false)):
		inst.ethereal_this_turn = true
	if bool(modifiers.get("exhaust", false)):
		inst.exhaust_this_turn = true
	if bool(modifiers.get("retain", false)):
		inst.retain_this_turn = true
	if modifiers.has("misc_value"):
		inst.misc_value = int(modifiers["misc_value"])

	var dest_pile: int = pile
	if dest_pile == STS.CardPile.HAND and state.hand.size() >= STS.MAX_HAND_SIZE:
		dest_pile = STS.CardPile.DISCARD
	if card_id.begins_with("r03_sample_"):
		inst.sample_discount_turn = int(modifiers.get("sample_discount_turn", 0))
		if dest_pile == STS.CardPile.HAND:
			var mimic: Dictionary = state.runner_states.get("r03", {})
			inst.sample_discount_turn += int(mimic.get("sample_discount", 0))

	match dest_pile:
		STS.CardPile.HAND:
			state.hand.append(inst)
		STS.CardPile.DISCARD:
			state.discard_pile.append(inst)
		STS.CardPile.EXHAUST:
			state.exhaust_pile.append(inst)
		STS.CardPile.DRAW:
			insert_into_draw(inst, state, position)

	state.emit_bus("card_created_in_combat", [inst, dest_pile])
	emit_piles_changed(state)
	return inst


func insert_into_draw(card: CardInstance, state: CombatState, position: String = "random") -> void:
	match position:
		"top":
			state.draw_pile.push_front(card)
		"bottom":
			state.draw_pile.append(card)
		_:
			var idx: int = state.card_random_rng.randi_range(0, state.draw_pile.size())
			state.draw_pile.insert(idx, card)


## 预见（Scry）：检视抽牌堆顶 X 张，弃置选定卡牌；联动黄金眼、涅槃、编织（Weave）。
func scry_cards(
	base_amount: int,
	state: CombatState,
	power_mgr: PowerManager,
	action_mgr: ActionManager,
	on_done: Callable = Callable()
) -> void:
	var amount: int = base_amount
	if state.has_relic("golden_eye"):
		amount += 2
		state.trigger_relic_fx("golden_eye")
	if amount <= 0:
		if on_done.is_valid():
			on_done.call()
		return

	# 涅槃（nirvana）：每次预见获得格挡
	if state.player.has_power("nirvana"):
		power_mgr.gain_block(state.player, state.player.get_power("nirvana"), state, true)

	# 编织（weave）：每次预见时从弃牌堆自动回手
	return_named_cards_from_discard("weave", state)

	var peek_count: int = mini(amount, state.draw_pile.size())
	if peek_count <= 0:
		if on_done.is_valid():
			on_done.call()
		return

	var top_cards: Array = []
	for i: int in range(peek_count):
		top_cards.append(state.draw_pile[i])

	var req_id: String = state.get_next_choice_id("scry")
	var req: Dictionary = {
		"request_id": req_id,
		"title_cn": "预读：选择要弃置的卡牌（可不选）",
		"action_type": "scry",
		"cards": top_cards,
		"min_select": 0,
		"max_select": peek_count,
		"can_cancel": true,
		"show_upgrade_preview": false,
	}

	var finish_cb: Callable = func(selected: Array) -> void:
		for item: Variant in selected:
			if item is CardInstance:
				var ci: CardInstance = item as CardInstance
				if state.draw_pile.has(ci):
					state.draw_pile.erase(ci)
					state.discard_pile.append(ci)
					state.emit_bus("card_discarded", [ci])
		emit_piles_changed(state)
		if on_done.is_valid():
			on_done.call()

	if state.instant_mode or action_mgr == null:
		var picked: Array = state.get_default_auto_choice(req)
		finish_cb.call(picked)
	else:
		action_mgr.pause_for_choice(req_id, finish_cb)
		state.emit_bus("card_choice_requested", [req])


func return_named_cards_from_discard(card_id: String, state: CombatState) -> int:
	var moved: int = 0
	var to_move: Array[CardInstance] = []
	for c: CardInstance in state.discard_pile:
		if c.def_id == card_id:
			to_move.append(c)
	for c: CardInstance in to_move:
		if state.hand.size() >= STS.MAX_HAND_SIZE:
			break
		state.discard_pile.erase(c)
		state.hand.append(c)
		state.emit_bus("card_drawn", [c])
		moved += 1
	if moved > 0:
		emit_piles_changed(state)
	return moved


## 回合结束手牌结算（灼伤/腐朽/疑虑/羞耻/悔恨、虚无消耗、保留成长、其余弃置）。
func process_end_of_turn_hand(
	state: CombatState,
	power_mgr: PowerManager,
	action_mgr: ActionManager = null
) -> void:
	var p: PlayerCombatant = state.player
	var hand_snapshot: Array[CardInstance] = state.hand.duplicate()
	var hand_count_at_end: int = hand_snapshot.size()

	# 1. 回合末滞留手牌的负面牌触发
	for c: CardInstance in hand_snapshot:
		if not p.is_alive():
			break
		var def: CardDef = c.get_def()
		if def != null and def.has_tag("end_turn_damage_magic"):
			DamageCalc.apply_damage_to_entity(null, p, def.get_magic(c.upgrade_level), state, false, false, false)
			continue
		match c.def_id:
			"pride":
				create_card_in_pile("pride", STS.CardPile.DRAW, state, false, "top")
			"decay":
				DamageCalc.apply_damage_to_entity(null, p, 2, state, false, false, false)
			"doubt":
				power_mgr.apply_power(p, "weak", 1, state, null)
			"shame":
				power_mgr.apply_power(p, "frail", 1, state, null)
			"regret":
				DamageCalc.apply_damage_to_entity(null, p, hand_count_at_end, state, false, true, true)

	# 2. 斗篷扣（cloak_clasp）：回合结束手牌每留 1 张获得 1 格挡
	if state.has_relic("cloak_clasp") and not state.hand.is_empty():
		state.trigger_relic_fx("cloak_clasp")
		power_mgr.gain_block(p, state.hand.size(), state, true)

	# 3. 虚无消耗 / 保留 / 弃置
	var keep_all: bool = state.has_relic("runic_pyramid") or p.retain_hand_this_turn
	var est: int = p.get_power("establishment")
	var current_hand: Array[CardInstance] = state.hand.duplicate()
	for c: CardInstance in current_hand:
		if not state.hand.has(c):
			continue
		if c.is_ethereal():
			exhaust_card(c, state, power_mgr, STS.CardPile.HAND, false, action_mgr)
			continue
		var explicit_retain: bool = c.is_retain()
		if explicit_retain or keep_all:
			# 保留成长牌（风车打击、坚持不懈、时间之沙）
			match c.def_id:
				"windmill_strike":
					c.combat_damage_bonus += 5 if c.upgrade_level > 0 else 4
				"perseverance":
					c.combat_block_bonus += 3 if c.upgrade_level > 0 else 2
				"sands_of_time":
					var cur_c: int = c.get_effective_cost()
					if cur_c > 0:
						c.cost_override_combat = cur_c - 1
			# 建立（establishment）：仅当卡牌具有保留属性时费用永久降低
			if est > 0 and explicit_retain:
				var cur_cost: int = c.get_effective_cost()
				if cur_cost > 0:
					c.cost_override_combat = maxi(0, cur_cost - est)
			c.reset_turn_modifiers(true)
		else:
			discard_card(c, state, power_mgr, false, STS.CardPile.HAND, action_mgr)

	emit_piles_changed(state)


func pick_random_card_id(
	state: CombatState,
	pool_name: String = "class",
	card_type: int = -1,
	exclude_healing: bool = true
) -> String:
	var reg: Node = state.get_data_registry()
	if reg == null or not reg.has_method("get_cards_filtered"):
		return ""
	var candidates: Array = []
	match pool_name:
		"colorless":
			var res: Variant = reg.call("get_colorless_pool", -1, true, state.run.uses_chassis_cards())
			if res is Array:
				candidates = res as Array
		"blue_power":
			var res: Variant = reg.call("get_cards_filtered", STS.CardColor.BLUE, -1, STS.CardType.POWER, true, exclude_healing)
			if res is Array:
				candidates = res as Array
		"blue_common":
			var res: Variant = reg.call("get_cards_filtered", STS.CardColor.BLUE, STS.CardRarity.COMMON, -1, true, exclude_healing)
			if res is Array:
				candidates = res as Array
		"attack":
			var color: int = STS.get_character_card_color(state.player.character_class)
			var res: Variant = reg.call("get_cards_filtered", color, -1, STS.CardType.ATTACK, true, exclude_healing)
			if res is Array:
				candidates = res as Array
		"skill":
			var color: int = STS.get_character_card_color(state.player.character_class)
			var res: Variant = reg.call("get_cards_filtered", color, -1, STS.CardType.SKILL, true, exclude_healing)
			if res is Array:
				candidates = res as Array
		"power":
			var color: int = STS.get_character_card_color(state.player.character_class)
			var res: Variant = reg.call("get_cards_filtered", color, -1, STS.CardType.POWER, true, exclude_healing)
			if res is Array:
				candidates = res as Array
		"any_class":
			for col: int in [STS.CardColor.RED, STS.CardColor.GREEN, STS.CardColor.BLUE, STS.CardColor.PURPLE]:
				var res: Variant = reg.call("get_cards_filtered", col, -1, card_type, true, exclude_healing)
				if res is Array:
					for item: Variant in res as Array:
						candidates.append(item)
		_:
			var color: int = STS.get_character_card_color(state.player.character_class)
			var res: Variant = reg.call("get_cards_filtered", color, -1, card_type, true, exclude_healing)
			if res is Array:
				candidates = res as Array

	if pool_name != "colorless":
		candidates = candidates.filter(func(def: CardDef) -> bool: return def.prototype_pool == state.run.uses_chassis_cards() and def.has_tag("runner_v2") == state.run.uses_runner_cards())
	if candidates.is_empty():
		return ""
	var picked: Variant = state.card_random_rng.pick(candidates)
	if picked is CardDef:
		return (picked as CardDef).id
	return ""


func _remove_from_pile(card: CardInstance, pile: int, state: CombatState) -> void:
	match pile:
		STS.CardPile.HAND:
			state.hand.erase(card)
		STS.CardPile.DRAW:
			state.draw_pile.erase(card)
		STS.CardPile.DISCARD:
			state.discard_pile.erase(card)
		STS.CardPile.EXHAUST:
			state.exhaust_pile.erase(card)
		_:
			state.limbo.erase(card)
			state.hand.erase(card)


func emit_piles_changed(state: CombatState) -> void:
	state.emit_bus("piles_changed", [
		state.draw_pile.size(),
		state.hand.size(),
		state.discard_pile.size(),
		state.exhaust_pile.size(),
	])
