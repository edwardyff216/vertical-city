class_name RelicHooks
extends RefCounted
## 1:1 杀戮尖塔 100+ 遗物战斗钩子统一分发器（维护全部计数器与开局/回合/出牌/受伤/击杀/胜利触发）。

const ENERGY_BOSS_RELICS: PackedStringArray = [
	"busted_crown",
	"coffee_dripper",
	"cursed_key",
	"ectoplasm",
	"fusion_hammer",
	"philosophers_stone",
	"runic_dome",
	"sozu",
	"velvet_choker",
	"mark_of_pain",
]


func get_starting_energy_bonus(state: CombatState) -> int:
	var bonus: int = 0
	for rid: String in ENERGY_BOSS_RELICS:
		if state.has_relic(rid):
			bonus += 1
	if state.has_relic("slavers_collar") and (state.is_elite or state.is_boss):
		bonus += 1
	return bonus


func get_turn_draw_bonus(state: CombatState) -> int:
	var bonus: int = 0
	if state.has_relic("ring_of_the_serpent"):
		bonus += 1
	if state.has_relic("snecko_eye"):
		bonus += 2
	return bonus


func get_first_turn_draw_bonus(state: CombatState) -> int:
	var bonus: int = -1 if state.has_relic("graft_carapace") else 0
	if state.has_relic("ring_of_the_snake"):
		bonus += 2
		state.trigger_relic_fx("ring_of_the_snake")
	if state.has_relic("bag_of_preparation"):
		bonus += 2
		state.trigger_relic_fx("bag_of_preparation")
	return bonus


func can_play_card_check(card: CardInstance, state: CombatState) -> Dictionary:
	if state.has_relic("velvet_choker") and state.player.cards_played_this_turn >= 6:
		return {"ok": false, "reason": "限流装置生效。每回合最多打出 6 张牌"}
	if card == null:
		return {"ok": false, "reason": "无效卡牌"}
	return {"ok": true, "reason": ""}


func on_combat_start(
	state: CombatState,
	power_mgr: PowerManager,
	orb_mgr: OrbManager,
	stance_mgr: StanceManager,
	pile_mgr: PileManager
) -> void:
	var p: PlayerCombatant = state.player
	p.centennial_puzzle_triggered = false
	p.red_skull_active = false

	if state.has_relic("cultist_headpiece"):
		state.trigger_relic_fx("cultist_headpiece")
		state.emit_bus("floating_text_requested", [p.world_pos, "工位报到。", Color.GOLDENROD, "info"])
		state.emit_bus("sfx_requested", ["relic", {}])

	# 涅奥的哀恸（neows_lament）：前 3 场战斗所有敌人血量变为 1
	if state.has_relic("neows_lament"):
		var charges: int = state.get_relic_counter("neows_lament", 0)
		if charges > 0:
			state.set_relic_counter("neows_lament", charges - 1)
			state.trigger_relic_fx("neows_lament")
			for e: EnemyCombatant in state.get_alive_enemies():
				e.hp = 1

	# 昆虫标本（preserved_insect）：精英血量 -25%
	if state.is_elite and state.has_relic("preserved_insect"):
		state.trigger_relic_fx("preserved_insect")
		for e: EnemyCombatant in state.get_alive_enemies():
			e.hp = maxi(1, int(floor(float(e.hp) * 0.75)))

	# 缩放仪（pantograph）：Boss 战开始回复 25 生命
	if state.is_boss and state.has_relic("pantograph"):
		state.trigger_relic_fx("pantograph")
		power_mgr.heal_entity(p, 25, state)

	# 鲜血小瓶（blood_vial）：开局回 2 血
	if state.has_relic("blood_vial"):
		state.trigger_relic_fx("blood_vial")
		power_mgr.heal_entity(p, 2, state)

	# 防御 / 属性类开局遗物
	if state.has_relic("graft_carapace"):
		state.trigger_relic_fx("graft_carapace")
		power_mgr.apply_power(p, "plated_armor", 5, state, p)
	if state.has_relic("anchor"):
		state.trigger_relic_fx("anchor")
		power_mgr.gain_block(p, 10, state, true)
	if state.has_relic("akabeko"):
		state.trigger_relic_fx("akabeko")
		power_mgr.apply_power(p, "vigor", 8, state, p)
	if state.has_relic("vajra"):
		state.trigger_relic_fx("vajra")
		power_mgr.apply_power(p, "strength", 1, state, p)
	if state.has_relic("oddly_smooth_stone"):
		state.trigger_relic_fx("oddly_smooth_stone")
		power_mgr.apply_power(p, "dexterity", 1, state, p)
	if state.has_relic("data_disk"):
		state.trigger_relic_fx("data_disk")
		power_mgr.apply_power(p, "focus", 1, state, p)
	if state.has_relic("du_vu_doll"):
		var curses: int = _count_curses_in_deck(state)
		if curses > 0:
			state.trigger_relic_fx("du_vu_doll")
			power_mgr.apply_power(p, "strength", curses, state, p)
	if state.has_relic("girya"):
		var lifts: int = maxi(0, state.get_relic_counter("girya", 0))
		if lifts > 0:
			state.trigger_relic_fx("girya")
			power_mgr.apply_power(p, "strength", lifts, state, p)
	if state.is_elite and state.has_relic("sling_of_courage"):
		state.trigger_relic_fx("sling_of_courage")
		power_mgr.apply_power(p, "strength", 2, state, p)
	if state.has_relic("mutagenic_strength"):
		state.trigger_relic_fx("mutagenic_strength")
		power_mgr.apply_power(p, "strength", 3, state, p)
		power_mgr.apply_power(p, "lose_strength", 3, state, p, true)
	if state.has_relic("bronze_scales"):
		state.trigger_relic_fx("bronze_scales")
		power_mgr.apply_power(p, "thorns", 3, state, p)
	if state.has_relic("thread_and_needle"):
		state.trigger_relic_fx("thread_and_needle")
		power_mgr.apply_power(p, "plated_armor", 4, state, p)
	if state.has_relic("clockwork_souvenir"):
		state.trigger_relic_fx("clockwork_souvenir")
		power_mgr.apply_power(p, "artifact", 1, state, p)
	if state.has_relic("fossilized_helix"):
		state.trigger_relic_fx("fossilized_helix")
		power_mgr.apply_power(p, "buffer", 1, state, p)
	if state.has_relic("snecko_eye"):
		state.trigger_relic_fx("snecko_eye")
		power_mgr.apply_power(p, "confused", 1, state, p, true)
	if state.has_relic("gremlin_visage"):
		state.trigger_relic_fx("gremlin_visage")
		power_mgr.apply_power(p, "weak", 1, state, null)

	# 敌方开局减益 / 增益遗物
	if state.has_relic("bag_of_marbles"):
		state.trigger_relic_fx("bag_of_marbles")
		for e: EnemyCombatant in state.get_alive_enemies():
			power_mgr.apply_power(e, "vulnerable", 1, state, p)
	if state.has_relic("red_mask"):
		state.trigger_relic_fx("red_mask")
		for e: EnemyCombatant in state.get_alive_enemies():
			power_mgr.apply_power(e, "weak", 1, state, p)
	if state.has_relic("twisted_funnel"):
		state.trigger_relic_fx("twisted_funnel")
		for e: EnemyCombatant in state.get_alive_enemies():
			power_mgr.apply_power(e, "poison", 4, state, p)
	if state.has_relic("philosophers_stone"):
		state.trigger_relic_fx("philosophers_stone")
		for e: EnemyCombatant in state.get_alive_enemies():
			power_mgr.apply_power(e, "strength", 1, state, e)

	# 塞牌 / 造牌遗物
	if state.has_relic("mark_of_pain"):
		state.trigger_relic_fx("mark_of_pain")
		pile_mgr.create_card_in_pile("wound", STS.CardPile.DRAW, state, false, "random")
		pile_mgr.create_card_in_pile("wound", STS.CardPile.DRAW, state, false, "random")
	if state.has_relic("pure_water"):
		state.trigger_relic_fx("pure_water")
		pile_mgr.create_card_in_pile("miracle", STS.CardPile.HAND, state, false)
	if state.has_relic("holy_water"):
		state.trigger_relic_fx("holy_water")
		for _i: int in range(3):
			pile_mgr.create_card_in_pile("miracle", STS.CardPile.HAND, state, false)
	if state.has_relic("enchiridion"):
		var pow_id: String = pile_mgr.pick_random_card_id(state, "power")
		if not pow_id.is_empty():
			state.trigger_relic_fx("enchiridion")
			pile_mgr.create_card_in_pile(pow_id, STS.CardPile.HAND, state, false, "random", {"cost_zero_turn": true})

	# 石头日历重置
	if state.has_relic("stone_calendar"):
		state.set_relic_counter("stone_calendar", 0)

	# 同步钢笔尖状态（counter == 9 表示下一次攻击双倍）
	if state.has_relic("pen_nib"):
		var pn: int = state.get_relic_counter("pen_nib", 0)
		p.pen_nib_active = (pn == 9)
		if p.pen_nib_active:
			power_mgr.apply_power(p, "pen_nib", 1, state, p)

	# 红头骨检查
	update_red_skull(state, power_mgr)

	# 充能球 & 姿态开局遗物
	orb_mgr.init_combat_orbs(state, power_mgr)
	stance_mgr.on_combat_start(state, pile_mgr, power_mgr)


func on_combat_start_post_draw(
	state: CombatState,
	power_mgr: PowerManager,
	pile_mgr: PileManager,
	action_mgr: ActionManager
) -> void:
	if state.has_relic("ninja_scroll"):
		state.trigger_relic_fx("ninja_scroll")
		for i: int in range(3):
			pile_mgr.create_card_in_pile("shiv", STS.CardPile.HAND, state)

	# 赌博筹码（gambling_chip）：第一回合可选弃置任意张手牌并重抽等量
	if state.has_relic("gambling_chip") and not state.hand.is_empty():
		state.trigger_relic_fx("gambling_chip")
		var snapshot: Array = state.hand.duplicate()
		var req_id: String = state.get_next_choice_id("gambling_chip")
		var req: Dictionary = {
			"request_id": req_id,
			"title_cn": "选择弃置任意张牌并重抽",
			"action_type": "discard",
			"cards": snapshot,
			"min_select": 0,
			"max_select": snapshot.size(),
			"can_cancel": true,
			"show_upgrade_preview": false,
		}
		var cb: Callable = func(selected: Array) -> void:
			var cnt: int = 0
			for item: Variant in selected:
				if item is CardInstance and state.hand.has(item as CardInstance):
					pile_mgr.discard_card(item as CardInstance, state, power_mgr, true, STS.CardPile.HAND, action_mgr)
					cnt += 1
			if cnt > 0:
				pile_mgr.draw_cards(cnt, state, power_mgr, action_mgr)
		if state.instant_mode or action_mgr == null:
			cb.call(state.get_default_auto_choice(req))
		else:
			action_mgr.pause_for_choice(req_id, cb)
			state.emit_bus("card_choice_requested", [req])

	if action_mgr != null and action_mgr.is_waiting_for_choice:
		action_mgr.add_to_bottom(_toolbox.bind(state, pile_mgr, action_mgr), "toolbox_choice")
	else:
		_toolbox(state, pile_mgr, action_mgr)


func _toolbox(state: CombatState, pile_mgr: PileManager, action_mgr: ActionManager) -> void:
	# 工具箱（toolbox）：第一回合从 3 张无色牌中发现 1 张
	if state.has_relic("toolbox"):
		var options: Array = _roll_distinct_cards(state, "colorless", 3, pile_mgr)
		if not options.is_empty():
			state.trigger_relic_fx("toolbox")
			var req_id: String = state.get_next_choice_id("toolbox")
			var req: Dictionary = {
				"request_id": req_id,
				"title_cn": "选择 1 张无色牌加入手牌",
				"action_type": "discover",
				"cards": options,
				"min_select": 1,
				"max_select": 1,
				"can_cancel": false,
				"show_upgrade_preview": false,
			}
			var cb: Callable = func(selected: Array) -> void:
				if not selected.is_empty() and selected[0] is CardInstance:
					var picked: CardInstance = selected[0] as CardInstance
					pile_mgr.create_card_in_pile(picked.def_id, STS.CardPile.HAND, state, picked.upgrade_level > 0)
			if state.instant_mode or action_mgr == null:
				cb.call(state.get_default_auto_choice(req))
			else:
				action_mgr.pause_for_choice(req_id, cb)
				state.emit_bus("card_choice_requested", [req])


func on_player_turn_start(
	state: CombatState,
	power_mgr: PowerManager,
	orb_mgr: OrbManager
) -> Dictionary:
	var p: PlayerCombatant = state.player
	var extra: Dictionary = {"energy": 0, "draw": 0}

	if state.turn_num == 1:
		if state.has_relic("lantern"):
			state.trigger_relic_fx("lantern")
			extra["energy"] = int(extra["energy"]) + 1
		if state.has_relic("ancient_tea_set") and state.run != null and bool(state.run.flags.get("rested_last_room", false)):
			state.run.flags["rested_last_room"] = false
			state.trigger_relic_fx("ancient_tea_set")
			extra["energy"] = int(extra["energy"]) + 2
	else:
		# 孙子兵法（art_of_war）：上回合未打出攻击牌 -> +1 能量
		if state.has_relic("art_of_war") and not p.attacked_last_turn:
			state.trigger_relic_fx("art_of_war")
			extra["energy"] = int(extra["energy"]) + 1
		# 怀表（pocketwatch）：上回合打出 <= 3 张牌 -> 额外抽 3 张
		if state.has_relic("pocketwatch") and p.cards_played_last_turn <= 3:
			state.trigger_relic_fx("pocketwatch")
			extra["draw"] = int(extra["draw"]) + 3

	# 开心小花（happy_flower）：每 3 回合 +1 能量
	if state.has_relic("happy_flower"):
		var hf: int = state.get_relic_counter("happy_flower", 0) + 1
		if hf >= 3:
			hf = 0
			state.trigger_relic_fx("happy_flower")
			extra["energy"] = int(extra["energy"]) + 1
		state.set_relic_counter("happy_flower", hf)

	# 香炉（incense_burner）：每 6 回合 +1 无实体
	if state.has_relic("incense_burner"):
		var ib: int = state.get_relic_counter("incense_burner", 0) + 1
		if ib >= 6:
			ib = 0
			state.trigger_relic_fx("incense_burner")
			power_mgr.apply_power(p, "intangible", 1, state, p)
		state.set_relic_counter("incense_burner", ib)

	# 船锚姐妹：第 2 回合羊角 +14 格挡，第 3 回合舵轮 +18 格挡
	if state.turn_num == 2 and state.has_relic("horn_cleat"):
		state.trigger_relic_fx("horn_cleat")
		power_mgr.gain_block(p, 14, state, true)
	if state.turn_num == 3 and state.has_relic("captains_wheel"):
		state.trigger_relic_fx("captains_wheel")
		power_mgr.gain_block(p, 18, state, true)

	# 水银沙漏（mercury_hourglass）：每回合初全体敌人 3 伤
	if state.has_relic("mercury_hourglass"):
		state.trigger_relic_fx("mercury_hourglass")
		for e: EnemyCombatant in state.get_alive_enemies():
			var res: Dictionary = DamageCalc.apply_damage_to_entity(p, e, 3, state, false, false, false)
			if bool(res.get("lethal", false)):
				power_mgr.on_enemy_died(e, state)

	# 硫磺（brimstone）：每回合初玩家 +2 力量、全体敌人 +1 力量
	if state.has_relic("brimstone"):
		state.trigger_relic_fx("brimstone")
		power_mgr.apply_power(p, "strength", 2, state, p)
		for e: EnemyCombatant in state.get_alive_enemies():
			power_mgr.apply_power(e, "strength", 1, state, e)

	# 插入器（inserter）：每 2 回合 +1 充能球栏位
	if state.has_relic("inserter"):
		var ins: int = state.get_relic_counter("inserter", 0) + 1
		if ins >= 2:
			ins = 0
			state.trigger_relic_fx("inserter")
			orb_mgr.add_orb_slot(1, state)
		state.set_relic_counter("inserter", ins)

	# 石头日历计数更新
	if state.has_relic("stone_calendar"):
		state.set_relic_counter("stone_calendar", state.turn_num)

	return extra


func on_player_turn_start_post_draw(state: CombatState) -> void:
	# 弯曲火钳（warped_tongs）：每回合抽牌后随机升级 1 张手牌（仅本场战斗）
	if state.has_relic("warped_tongs"):
		var up_pool: Array = []
		for c: CardInstance in state.hand:
			if c.can_upgrade():
				up_pool.append(c)
		if not up_pool.is_empty():
			var chosen: CardInstance = state.card_random_rng.pick(up_pool) as CardInstance
			if chosen != null and chosen.upgrade():
				state.trigger_relic_fx("warped_tongs")
				state.emit_bus("card_upgraded_in_combat", [chosen])


## 打出一张牌结算完成后触发遗物计数器与被动效果。
func on_card_played_after(
	card: CardInstance,
	state: CombatState,
	power_mgr: PowerManager,
	pile_mgr: PileManager,
	action_mgr: ActionManager
) -> void:
	if card == null or state == null:
		return
	var p: PlayerCombatant = state.player
	var def: CardDef = card.get_def()
	var ctype: int = def.type if def != null else STS.CardType.SKILL

	# 墨水瓶（ink_bottle）：每打出 10 张牌抽 1 张
	if state.has_relic("ink_bottle"):
		var ib: int = state.get_relic_counter("ink_bottle", 0) + 1
		if ib >= 10:
			ib = 0
			state.trigger_relic_fx("ink_bottle")
			action_mgr.add_to_bottom(func() -> void:
				pile_mgr.draw_cards(1, state, power_mgr, action_mgr)
			, "ink_bottle_draw")
		state.set_relic_counter("ink_bottle", ib)

	# 橙色药丸（orange_pellets）：同回合打出攻击+技能+能力 -> 清除所有减益
	if state.has_relic("orange_pellets"):
		if ctype == STS.CardType.ATTACK or ctype == STS.CardType.SKILL or ctype == STS.CardType.POWER:
			p.orange_pellets_types[ctype] = true
			if p.orange_pellets_types.size() >= 3:
				p.orange_pellets_types.clear()
				state.trigger_relic_fx("orange_pellets")
				power_mgr.remove_all_debuffs(p, state)

	if ctype == STS.CardType.ATTACK:
		# 钢笔尖（pen_nib）：0..9 循环，第 10 张攻击双倍后归零
		if state.has_relic("pen_nib"):
			var pn: int = state.get_relic_counter("pen_nib", 0) + 1
			if pn >= 10:
				pn = 0
				p.pen_nib_active = false
				power_mgr.remove_power(p, "pen_nib", state)
				state.trigger_relic_fx("pen_nib")
			elif pn == 9:
				p.pen_nib_active = true
				power_mgr.apply_power(p, "pen_nib", 1, state, p)
			state.set_relic_counter("pen_nib", pn)

		# 双截棍（nunchaku）：每 10 张攻击 +1 能量
		if state.has_relic("nunchaku"):
			var nu: int = state.get_relic_counter("nunchaku", 0) + 1
			if nu >= 10:
				nu = 0
				p.energy += 1
				state.trigger_relic_fx("nunchaku")
				state.emit_bus("energy_changed", [p.energy, p.max_energy])
			state.set_relic_counter("nunchaku", nu)

		# 手里剑（shuriken）：同回合每 3 张攻击 +1 力量
		if state.has_relic("shuriken"):
			p.shuriken_counter += 1
			if p.shuriken_counter >= 3:
				p.shuriken_counter = 0
				state.trigger_relic_fx("shuriken")
				power_mgr.apply_power(p, "strength", 1, state, p)

		# 苦无（kunai）：同回合每 3 张攻击 +1 敏捷
		if state.has_relic("kunai"):
			p.kunai_counter += 1
			if p.kunai_counter >= 3:
				p.kunai_counter = 0
				state.trigger_relic_fx("kunai")
				power_mgr.apply_power(p, "dexterity", 1, state, p)

		# 折扇 / 装饰扇（ornamental_fan）：同回合每 3 张攻击 +4 格挡
		if state.has_relic("ornamental_fan"):
			p.ornamental_fan_counter += 1
			if p.ornamental_fan_counter >= 3:
				p.ornamental_fan_counter = 0
				state.trigger_relic_fx("ornamental_fan")
				power_mgr.gain_block(p, 4, state, true)

		# 二元性（duality）：每打出一张攻击 +1 临时敏捷
		if state.has_relic("duality"):
			state.trigger_relic_fx("duality")
			power_mgr.apply_power(p, "dexterity", 1, state, p)
			power_mgr.apply_power(p, "lose_dexterity", 1, state, p, true)

	elif ctype == STS.CardType.SKILL:
		# 开信刀（letter_opener）：同回合每 3 张技能全体敌人 5 伤
		if state.has_relic("letter_opener"):
			p.letter_opener_counter += 1
			if p.letter_opener_counter >= 3:
				p.letter_opener_counter = 0
				state.trigger_relic_fx("letter_opener")
				for e: EnemyCombatant in state.get_alive_enemies():
					var res: Dictionary = DamageCalc.apply_damage_to_entity(p, e, 5, state, false, false, false)
					if bool(res.get("lethal", false)):
						power_mgr.on_enemy_died(e, state)

	elif ctype == STS.CardType.POWER:
		# 干瘪之手（mummified_hand）：打出能力牌使随机一张非 0 费手牌本回合变为 0 费
		if state.has_relic("mummified_hand"):
			var cost_pool: Array = []
			for hc: CardInstance in state.hand:
				if DamageCalc.get_live_card_cost(hc, state) > 0:
					cost_pool.append(hc)
			if not cost_pool.is_empty():
				var picked: CardInstance = state.card_random_rng.pick(cost_pool) as CardInstance
				if picked != null:
					picked.cost_override_turn = 0
					state.trigger_relic_fx("mummified_hand")

		# 鸟面瓮（bird_faced_urn）：每打出能力牌回 2 血
		if state.has_relic("bird_faced_urn"):
			state.trigger_relic_fx("bird_faced_urn")
			power_mgr.heal_entity(p, 2, state)
			update_red_skull(state, power_mgr)

	# 陀螺（unceasing_top）：玩家回合手牌为空时自动抽 1 张
	if state.has_relic("unceasing_top") and state.is_player_turn and state.hand.is_empty() and not p.has_power("no_draw"):
		if not state.draw_pile.is_empty() or not state.discard_pile.is_empty():
			state.trigger_relic_fx("unceasing_top")
			action_mgr.add_to_bottom(func() -> void:
				if state.hand.is_empty() and state.is_player_turn and not state.combat_over:
					pile_mgr.draw_cards(1, state, power_mgr, action_mgr)
			, "unceasing_top_draw")


func on_enemy_block_broken(enemy: EnemyCombatant, state: CombatState, power_mgr: PowerManager) -> void:
	if enemy == null or not enemy.is_alive():
		return
	if state.has_relic("hand_drill"):
		state.trigger_relic_fx("hand_drill")
		power_mgr.apply_power(enemy, "vulnerable", 2, state, state.player)


func on_player_hp_loss(
	hp_lost: int,
	state: CombatState,
	power_mgr: PowerManager,
	pile_mgr: PileManager,
	action_mgr: ActionManager
) -> void:
	if hp_lost <= 0 or state == null:
		return
	var p: PlayerCombatant = state.player
	update_red_skull(state, power_mgr)

	# 百年积木（centennial_puzzle）：每场首次掉血抽 3 张
	if state.has_relic("centennial_puzzle") and not p.centennial_puzzle_triggered and p.is_alive():
		p.centennial_puzzle_triggered = true
		state.trigger_relic_fx("centennial_puzzle")
		if action_mgr != null:
			action_mgr.add_to_bottom(func() -> void:
				pile_mgr.draw_cards(3, state, power_mgr, action_mgr)
			, "centennial_puzzle_draw")
		else:
			pile_mgr.draw_cards(3, state, power_mgr, null)

	# 自成型黏土（self_forming_clay）：掉血后下回合 +3 格挡
	if state.has_relic("self_forming_clay") and p.is_alive():
		state.trigger_relic_fx("self_forming_clay")
		power_mgr.apply_power(p, "next_turn_block", 3, state, p)

	# 符文立方体（runic_cube）：每次掉血抽 1 张
	if state.has_relic("runic_cube") and p.is_alive():
		state.trigger_relic_fx("runic_cube")
		if action_mgr != null:
			action_mgr.add_to_bottom(func() -> void:
				pile_mgr.draw_cards(1, state, power_mgr, action_mgr)
			, "runic_cube_draw")
		else:
			pile_mgr.draw_cards(1, state, power_mgr, null)


func on_enemy_death(
	enemy: EnemyCombatant,
	state: CombatState,
	power_mgr: PowerManager,
	pile_mgr: PileManager,
	action_mgr: ActionManager
) -> void:
	if enemy == null or state == null:
		return
	# 地精号角（gremlin_horn）：每击杀 1 名敌人 +1 能量并抽 1 张
	if state.has_relic("gremlin_horn"):
		state.trigger_relic_fx("gremlin_horn")
		state.player.energy += 1
		state.emit_bus("energy_changed", [state.player.energy, state.player.max_energy])
		if action_mgr != null:
			action_mgr.add_to_bottom(func() -> void:
				pile_mgr.draw_cards(1, state, power_mgr, action_mgr)
			, "gremlin_horn_draw")
		else:
			pile_mgr.draw_cards(1, state, power_mgr, null)

	# 生物样本（the_specimen）：将死亡敌人的中毒转移给随机存活敌人
	var poison_amt: int = enemy.get_power("poison")
	if poison_amt > 0 and state.has_relic("the_specimen"):
		var target: EnemyCombatant = state.get_random_alive_enemy()
		if target != null and target != enemy:
			state.trigger_relic_fx("the_specimen")
			power_mgr.apply_power(target, "poison", poison_amt, state, state.player)


func on_player_turn_end(
	state: CombatState,
	power_mgr: PowerManager,
	pile_mgr: PileManager,
	action_mgr: ActionManager
) -> void:
	var p: PlayerCombatant = state.player
	# 奥利哈钢（orichalcum）：回合末格挡为 0 时获得 6 点格挡
	if state.has_relic("orichalcum") and p.block == 0:
		state.trigger_relic_fx("orichalcum")
		power_mgr.gain_block(p, 6, state, true)

	# 石头日历（stone_calendar）：第 7 回合末对全体敌人造成 52 点伤害
	if state.has_relic("stone_calendar") and state.turn_num == 7:
		state.trigger_relic_fx("stone_calendar")
		for e: EnemyCombatant in state.get_alive_enemies():
			var res: Dictionary = DamageCalc.apply_damage_to_entity(p, e, 52, state, false, false, false)
			if bool(res.get("lethal", false)):
				power_mgr.on_enemy_died(e, state)

	# 尼利法典（nilrys_codex）：回合末可选 3 选 1 职业牌洗入抽牌堆
	if state.has_relic("nilrys_codex"):
		var opts: Array = _roll_distinct_cards(state, "class", 3, pile_mgr)
		if not opts.is_empty():
			state.trigger_relic_fx("nilrys_codex")
			var req_id: String = state.get_next_choice_id("nilrys")
			var req: Dictionary = {
				"request_id": req_id,
				"title_cn": "选择 1 张牌洗入抽牌堆（可跳过）",
				"action_type": "discover",
				"cards": opts,
				"min_select": 0,
				"max_select": 1,
				"can_cancel": true,
				"show_upgrade_preview": false,
			}
			var cb: Callable = func(selected: Array) -> void:
				if not selected.is_empty() and selected[0] is CardInstance:
					var ci: CardInstance = selected[0] as CardInstance
					pile_mgr.create_card_in_pile(ci.def_id, STS.CardPile.DRAW, state, false, "random")
			if state.instant_mode or action_mgr == null:
				cb.call(state.get_default_auto_choice(req))
			else:
				action_mgr.pause_for_choice(req_id, cb)
				state.emit_bus("card_choice_requested", [req])


func on_potion_use(state: CombatState, power_mgr: PowerManager) -> void:
	# 玩具扑翼机（toy_ornithopter）：每次使用药水回复 5 点生命
	if state.has_relic("toy_ornithopter"):
		state.trigger_relic_fx("toy_ornithopter")
		power_mgr.heal_entity(state.player, 5, state)
		update_red_skull(state, power_mgr)


func on_victory(state: CombatState, power_mgr: PowerManager) -> void:
	var p: PlayerCombatant = state.player
	if p.hp <= 0:
		return
	if state.has_relic("burning_blood"):
		state.trigger_relic_fx("burning_blood")
		power_mgr.heal_entity(p, 6, state)
	if state.has_relic("black_blood"):
		state.trigger_relic_fx("black_blood")
		power_mgr.heal_entity(p, 12, state)
	if state.has_relic("meat_on_the_bone"):
		@warning_ignore("integer_division")
		var half: int = p.max_hp / 2
		if p.hp <= half:
			state.trigger_relic_fx("meat_on_the_bone")
			power_mgr.heal_entity(p, 12, state)
	if p.has_power("repair"):
		power_mgr.heal_entity(p, p.get_power("repair"), state)
	if state.has_relic("face_of_cleric"):
		state.trigger_relic_fx("face_of_cleric")
		p.max_hp += 1
		if not state.has_relic("mark_of_the_bloom"):
			p.hp = mini(p.max_hp, p.hp + 1)
		if state.run != null:
			state.run.max_hp = p.max_hp
			state.run.hp = p.hp
		state.emit_bus("hp_changed", [p.hp, p.max_hp, 1])


func update_red_skull(state: CombatState, power_mgr: PowerManager) -> void:
	if not state.has_relic("red_skull"):
		return
	var p: PlayerCombatant = state.player
	@warning_ignore("integer_division")
	var half: int = p.max_hp / 2
	var should_active: bool = p.hp > 0 and p.hp <= half
	if should_active and not p.red_skull_active:
		p.red_skull_active = true
		state.trigger_relic_fx("red_skull")
		power_mgr.apply_power(p, "strength", 3, state, p)
	elif not should_active and p.red_skull_active:
		p.red_skull_active = false
		power_mgr.apply_power(p, "strength", -3, state, p, true)


static func _count_curses_in_deck(state: CombatState) -> int:
	var count: int = 0
	var list: Array[CardInstance] = state.run.master_deck if state.run != null else state.get_all_combat_cards()
	for c: CardInstance in list:
		var def: CardDef = c.get_def()
		if def != null and def.type == STS.CardType.CURSE:
			count += 1
	return count


static func _roll_distinct_cards(state: CombatState, pool_name: String, count: int, pile_mgr: PileManager) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	var guard: int = 0
	while out.size() < count and guard < 30:
		guard += 1
		var cid: String = pile_mgr.pick_random_card_id(state, pool_name)
		if cid.is_empty() or seen.has(cid):
			continue
		seen[cid] = true
		var reg: Node = state.get_data_registry()
		var inst: CardInstance = null
		if reg != null and reg.has_method("create_card_instance"):
			inst = reg.call("create_card_instance", cid, 0) as CardInstance
		if inst == null:
			inst = CardInstance.new(cid, 0)
		out.append(inst)
	return out
