class_name CardExecutor
extends RefCounted
## 1:1 效果指令解释器：执行 ARCHITECTURE.md 第 5 节全部 "op" 指令及 4 职业/无色特殊卡牌 custom 逻辑。


## 检查一张牌当前是否可打出，返回 {"ok": bool, "reason": String}。
func can_play_card(
	card: CardInstance,
	state: CombatState,
	target: EnemyCombatant = null,
	relic_hooks: RelicHooks = null,
	ignore_energy: bool = false
) -> Dictionary:
	if card == null or state == null or state.combat_over:
		return {"ok": false, "reason": "当前无法出牌"}
	if not state.is_player_turn:
		return {"ok": false, "reason": "非玩家回合"}

	var def: CardDef = card.get_def()
	if def == null:
		return {"ok": false, "reason": "未知卡牌定义: %s" % card.def_id}

	if def.has_tag("style_ultimate") and state.style_charge < preload("res://scripts/data/element_cards.gd").MAX_CHARGE:
		return {"ok":false, "reason":"终结技充能 %d / 4" % state.style_charge}

	# 遗物出牌限制（天鹅绒项圈 6 牌上限）
	if relic_hooks != null:
		var rcheck: Dictionary = relic_hooks.can_play_card_check(card, state)
		if not bool(rcheck.get("ok", true)):
			return rcheck

	# 凡庸（normality）：在手牌中时每回合最多打出 3 张牌
	for hc: CardInstance in state.hand:
		if hc.def_id == "normality" and state.player.cards_played_this_turn >= 3:
			return {"ok": false, "reason": "行动配额已用尽。本回合最多只能打出 3 张牌"}

	var live_cost: int = DamageCalc.get_live_card_cost(card, state)
	if live_cost == STS.COST_UNPLAYABLE:
		return {"ok": false, "reason": "此牌无法打出"}

	# 缠绕（entangled）：本回合无法打出攻击牌
	if def.type == STS.CardType.ATTACK and state.player.has_power("entangled"):
		return {"ok": false, "reason": "被缠绕：本回合无法打出攻击牌"}

	# 特殊可打出条件（交锋 Clash / 华丽收场 Grand Finale / 招牌技 Signature Move）
	var cond: String = def.get_playable_condition()
	if cond == "only_attacks" or def.id == "clash":
		for hc: CardInstance in state.hand:
			var hdef: CardDef = hc.get_def()
			if hdef == null or hdef.type != STS.CardType.ATTACK:
				return {"ok": false, "reason": "手牌中必须全部为攻击牌"}
	elif cond == "empty_draw_pile" or def.id == "grand_finale":
		if not state.draw_pile.is_empty():
			return {"ok": false, "reason": "抽牌堆必须为空"}
	elif cond == "only_attack_in_hand" or def.id == "signature_move":
		var atk_cnt: int = 0
		for hc: CardInstance in state.hand:
			var hdef: CardDef = hc.get_def()
			if hdef != null and hdef.type == STS.CardType.ATTACK:
				atk_cnt += 1
		if atk_cnt != 1:
			return {"ok": false, "reason": "此牌必须是手牌中唯一的攻击牌"}

	# 单体目标校验
	if def.target == STS.CardTarget.ENEMY or def.target == STS.CardTarget.SELF_AND_ENEMY:
		var eff_target: EnemyCombatant = target if (target != null and target.is_alive()) else state.get_first_alive_enemy()
		if eff_target == null:
			return {"ok": false, "reason": "没有有效目标"}

	# 能量校验（X 费 0 能量亦可打出）
	if not ignore_energy and live_cost != STS.COST_X and state.player.energy < live_cost:
		return {"ok": false, "reason": "能量不足"}

	return {"ok": true, "reason": ""}


## 顺序执行一组效果指令。
## ctx 键：source (CombatEntity), target (EnemyCombatant), card (CardInstance),
## x_value (int), potency (int), is_potion (bool), is_copy (bool)。
func execute_effects(
	effects: Array,
	ctx: Dictionary,
	state: CombatState,
	action_mgr: ActionManager,
	power_mgr: PowerManager,
	orb_mgr: OrbManager,
	stance_mgr: StanceManager,
	pile_mgr: PileManager,
	relic_hooks: RelicHooks,
	start_index: int = 0
) -> void:
	if state == null or state.combat_over:
		return
	var i: int = start_index
	while i < effects.size():
		if state.combat_over:
			return
		var raw: Variant = effects[i]
		i += 1
		if not (raw is Dictionary):
			continue
		var eff: Dictionary = raw as Dictionary
		var op: String = str(eff.get("op", eff.get("type", ""))).strip_edges()
		if op.is_empty():
			continue

		var remaining: Array = effects.slice(i)
		var paused: bool = _execute_single_op(
			op, eff, remaining, ctx,
			state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks
		)
		if paused:
			# 异步选牌已接管后续 remaining 指令的执行
			return


func _execute_single_op(
	op: String,
	eff: Dictionary,
	remaining: Array,
	ctx: Dictionary,
	state: CombatState,
	action_mgr: ActionManager,
	power_mgr: PowerManager,
	orb_mgr: OrbManager,
	stance_mgr: StanceManager,
	pile_mgr: PileManager,
	relic_hooks: RelicHooks
) -> bool:
	var source: CombatEntity = ctx.get("source", state.player) as CombatEntity
	var card: CardInstance = ctx.get("card", null) as CardInstance
	var target_enemy: EnemyCombatant = ctx.get("target", null) as EnemyCombatant
	if target_enemy == null: target_enemy = state.get_first_alive_enemy()
	var is_potion: bool = bool(ctx.get("is_potion", false))

	match op:
		# ======================================================================
		# 伤害类
		# ======================================================================
		"damage":
			var base_d: int = resolve_int(eff.get("amount", "!D!"), ctx)
			if card != null and card.def_id == "claw": base_d += state.player.claw_bonus
			var hits: int = maxi(1, resolve_int(eff.get("hits", 1), ctx))
			var str_mult: int = maxi(1, resolve_int(eff.get("str_mult", 1), ctx))
			var is_hp_loss: bool = bool(eff.get("is_hp_loss", false))
			var pierce: bool = bool(eff.get("pierce_block", false))
			var t_key: String = str(eff.get("target", "target"))
			var is_atk: bool = (not is_hp_loss and not is_potion and (card == null or _is_attack_card(card)))
			var total_unblocked: int = 0
			state.last_fatal_triggered = false
			state.last_killed_non_minion = false
			for _h: int in range(hits):
				if not source.is_alive(): break
				var t_ent: CombatEntity = _resolve_single_entity(t_key, source, target_enemy, state)
				if t_ent == null or not t_ent.is_alive():
					break
				var final_d: int = base_d
				if source.is_player and not t_ent.is_player and is_atk:
					final_d = DamageCalc.calculate_player_attack_damage(base_d, card, state, t_ent as EnemyCombatant, str_mult)
				elif not source.is_player and t_ent.is_player and is_atk:
					final_d = DamageCalc.calculate_enemy_attack_damage(base_d, source as EnemyCombatant, state)
				var res: Dictionary = _deliver_damage(source, t_ent, final_d, state, is_atk, is_hp_loss, pierce, power_mgr, orb_mgr, pile_mgr, relic_hooks, action_mgr)
				total_unblocked += int(res.get("hp_lost", 0))
				if bool(res.get("lethal", false)) and not t_ent.is_player:
					state.last_fatal_triggered = true
					var ec: EnemyCombatant = t_ent as EnemyCombatant
					if ec != null and ec.is_dead and not ec.is_minion:
						state.last_killed_non_minion = true
			state.last_unblocked_damage = total_unblocked
			if total_unblocked > 0 and eff.has("on_unblocked") and eff["on_unblocked"] is Array:
				execute_effects(eff["on_unblocked"] as Array, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			if state.last_killed_non_minion and eff.has("on_fatal") and eff["on_fatal"] is Array:
				execute_effects(eff["on_fatal"] as Array, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"damage_all":
			var base_d: int = resolve_int(eff.get("amount", "!D!"), ctx)
			var hits: int = maxi(1, resolve_int(eff.get("hits", 1), ctx))
			var is_hp_loss: bool = bool(eff.get("is_hp_loss", false))
			var pierce: bool = bool(eff.get("pierce_block", false))
			var is_atk: bool = (not is_hp_loss and not is_potion and (card == null or _is_attack_card(card)))
			var total_unblocked: int = 0
			state.last_fatal_triggered = false
			state.last_killed_non_minion = false
			for _h: int in range(hits):
				var targets: Array[EnemyCombatant] = state.get_alive_enemies()
				for ec: EnemyCombatant in targets:
					if not ec.is_alive():
						continue
					var final_d: int = base_d
					if is_atk:
						final_d = DamageCalc.calculate_player_attack_damage(base_d, card, state, ec, 1)
					var res: Dictionary = _deliver_damage(source, ec, final_d, state, is_atk, is_hp_loss, pierce, power_mgr, orb_mgr, pile_mgr, relic_hooks, action_mgr)
					total_unblocked += int(res.get("hp_lost", 0))
					if bool(res.get("lethal", false)):
						state.last_fatal_triggered = true
						if ec.is_dead and not ec.is_minion:
							state.last_killed_non_minion = true
			state.last_unblocked_damage = total_unblocked
			if total_unblocked > 0 and eff.has("on_unblocked") and eff["on_unblocked"] is Array:
				execute_effects(eff["on_unblocked"] as Array, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			if state.last_killed_non_minion and eff.has("on_fatal") and eff["on_fatal"] is Array:
				execute_effects(eff["on_fatal"] as Array, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"damage_random":
			var base_d: int = resolve_int(eff.get("amount", "!D!"), ctx)
			var hits: int = maxi(1, resolve_int(eff.get("hits", 1), ctx))
			var is_hp_loss: bool = bool(eff.get("is_hp_loss", false))
			var is_atk: bool = (not is_hp_loss and not is_potion and (card == null or _is_attack_card(card)))
			var total_unblocked: int = 0
			state.last_fatal_triggered = false
			state.last_killed_non_minion = false
			for _h: int in range(hits):
				var re: EnemyCombatant = state.get_random_alive_enemy()
				if re == null:
					break
				var final_d: int = DamageCalc.calculate_player_attack_damage(base_d, card, state, re, 1) if is_atk else base_d
				var res: Dictionary = _deliver_damage(source, re, final_d, state, is_atk, is_hp_loss, false, power_mgr, orb_mgr, pile_mgr, relic_hooks, action_mgr)
				total_unblocked += int(res.get("hp_lost", 0))
				if bool(res.get("lethal", false)):
					state.last_fatal_triggered = true
					if not re.is_minion:
						state.last_killed_non_minion = true
			state.last_unblocked_damage = total_unblocked
			if state.last_killed_non_minion and eff.has("on_fatal") and eff["on_fatal"] is Array:
				execute_effects(eff["on_fatal"] as Array, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"damage_per_X":
			var count_x: int = _eval_count_source(str(eff.get("source", "")), eff, ctx, state, orb_mgr)
			var per_val: int = resolve_int(eff.get("per", 1), ctx)
			var base_v: int = resolve_int(eff.get("base", 0), ctx)
			var total_base: int = base_v + count_x * per_val
			var mode: String = str(eff.get("mode", "damage")) # "hits" 表示把 count_x 当段数
			var is_all: bool = bool(eff.get("all_enemies", false))
			var is_rand: bool = bool(eff.get("random_enemy", false))
			if mode == "hits":
				var sub_op: String = "damage_random" if is_rand else ("damage_all" if is_all else "damage")
				var sub_amt: int = resolve_int(eff.get("amount", "!D!"), ctx)
				if count_x > 0:
					_execute_single_op(sub_op, {"amount": sub_amt, "hits": count_x}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			else:
				var sub_op: String = "damage_random" if is_rand else ("damage_all" if is_all else "damage")
				_execute_single_op(sub_op, {"amount": total_base, "hits": 1, "target": str(eff.get("target", "target"))}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		# ======================================================================
		# 格挡类
		# ======================================================================
		"block":
			var base_b: int = resolve_int(eff.get("amount", "!B!"), ctx)
			var unmod: bool = bool(eff.get("unmodified", is_potion or not source.is_player))
			var t_key: String = str(eff.get("target", "self"))
			if t_key == "all_enemies":
				for ec: EnemyCombatant in state.get_alive_enemies():
					power_mgr.gain_block(ec, base_b, state, true)
			else:
				var t_ent: CombatEntity = _resolve_single_entity(t_key, source, target_enemy, state)
				if t_ent != null:
					power_mgr.gain_block(t_ent, base_b, state, unmod)

		"gain_block_per_X":
			var count_x: int = _eval_count_source(str(eff.get("source", "")), eff, ctx, state, orb_mgr)
			var per_val: int = resolve_int(eff.get("per", 1), ctx)
			var base_v: int = resolve_int(eff.get("base", 0), ctx)
			var unmod: bool = bool(eff.get("unmodified", false))
			var total_b: int = base_v + count_x * per_val
			if total_b > 0:
				power_mgr.gain_block(source, total_b, state, unmod)

		"double_block":
			var mult: int = maxi(1, resolve_int(eff.get("mult", 2), ctx))
			var t_ent: CombatEntity = _resolve_single_entity(str(eff.get("target", "self")), source, target_enemy, state)
			if t_ent != null and t_ent.block > 0:
				power_mgr.gain_block(t_ent, t_ent.block * (mult - 1), state, true)

		# ======================================================================
		# 能力 / 状态类
		# ======================================================================
		"apply_power":
			var pid: String = str(eff.get("power_id", eff.get("id", "")))
			var amt: int = resolve_int(eff.get("amount", "!M!"), ctx)
			var default_t: String = "target" if PowerManager.is_debuff(pid, amt, state) else "self"
			var t_key: String = str(eff.get("target", default_t))
			var bypass: bool = bool(eff.get("bypass_artifact", false))
			if t_key == "all_enemies":
				for ec: EnemyCombatant in state.get_alive_enemies():
					power_mgr.apply_power(ec, pid, amt, state, source, bypass)
			elif t_key == "all":
				power_mgr.apply_power(state.player, pid, amt, state, source, bypass)
				for ec: EnemyCombatant in state.get_alive_enemies():
					power_mgr.apply_power(ec, pid, amt, state, source, bypass)
			else:
				var t_ent: CombatEntity = _resolve_single_entity(t_key, source, target_enemy, state)
				if t_ent != null:
					var applied: bool = power_mgr.apply_power(t_ent, pid, amt, state, source, bypass)
					if applied and bool(eff.get("temp_lose_at_end_turn", false)):
						var norm: String = PowerManager.normalize_id(pid)
						if norm == "strength" and amt < 0:
							power_mgr.apply_power(t_ent, "gain_strength", -amt, state, t_ent, true)
						elif norm == "strength":
							power_mgr.apply_power(t_ent, "lose_strength", amt, state, source)
						elif norm == "dexterity":
							power_mgr.apply_power(t_ent, "lose_dexterity", amt, state, source)

		"apply_power_all":
			var pid: String = str(eff.get("power_id", eff.get("id", "")))
			var amt: int = resolve_int(eff.get("amount", "!M!"), ctx)
			var bypass: bool = bool(eff.get("bypass_artifact", false))
			for ec: EnemyCombatant in state.get_alive_enemies():
				power_mgr.apply_power(ec, pid, amt, state, source, bypass)

		"apply_power_random":
			var pid: String = str(eff.get("power_id", eff.get("id", "")))
			var amt: int = resolve_int(eff.get("amount", "!M!"), ctx)
			var hits: int = maxi(1, resolve_int(eff.get("hits", 1), ctx))
			for _h: int in range(hits):
				var re: EnemyCombatant = state.get_random_alive_enemy()
				if re == null:
					break
				power_mgr.apply_power(re, pid, amt, state, source)

		"remove_debuffs":
			var t_ent: CombatEntity = _resolve_single_entity(str(eff.get("target", "self")), source, target_enemy, state)
			if t_ent != null:
				power_mgr.remove_all_debuffs(t_ent, state)

		"remove_power":
			var pid: String = str(eff.get("power_id", eff.get("id", "")))
			var t_ent: CombatEntity = _resolve_single_entity(str(eff.get("target", "self")), source, target_enemy, state)
			if t_ent != null:
				power_mgr.remove_power(t_ent, pid, state)

		"double_strength":
			var mult: int = maxi(1, resolve_int(eff.get("mult", 2), ctx))
			var t_ent: CombatEntity = _resolve_single_entity(str(eff.get("target", "self")), source, target_enemy, state)
			if t_ent != null:
				var cur_str: int = t_ent.get_power("strength")
				if cur_str != 0:
					power_mgr.apply_power(t_ent, "strength", cur_str * (mult - 1), state, source, true)

		"double_poison":
			var mult: int = maxi(1, resolve_int(eff.get("mult", 2), ctx))
			var t_ent: CombatEntity = _resolve_single_entity(str(eff.get("target", "target")), source, target_enemy, state)
			if t_ent != null and t_ent.get_power("poison") > 0:
				var add_p: int = t_ent.get_power("poison") * (mult - 1)
				power_mgr.apply_power(t_ent, "poison", add_p, state, source)

		"trigger_poison":
			var times: int = maxi(1, resolve_int(eff.get("times", 1), ctx))
			var decay: bool = bool(eff.get("decay", false))
			var t_ent: CombatEntity = _resolve_single_entity(str(eff.get("target", "target")), source, target_enemy, state)
			for _t: int in range(times):
				if t_ent == null or not t_ent.is_alive():
					break
				power_mgr.trigger_poison(t_ent, state, decay)
				if t_ent.hp <= 0 and t_ent is EnemyCombatant:
					power_mgr.on_enemy_died(t_ent as EnemyCombatant, state)

		# ======================================================================
		# 抽牌 / 弃牌 / 消耗 / 牌堆操作类
		# ======================================================================
		"draw":
			var amt: int = resolve_int(eff.get("amount", "!M!"), ctx)
			pile_mgr.draw_cards(amt, state, power_mgr, action_mgr)

		"discard_choose":
			var any_num: bool = bool(eff.get("any_number", false))
			var amt: int = state.hand.size() if any_num else resolve_int(eff.get("amount", 1), ctx)
			var max_sel: int = mini(amt, state.hand.size())
			var min_sel: int = 0 if any_num else mini(int(eff.get("min_select", max_sel)), state.hand.size())
			var then_effs: Array = (eff.get("then", []) as Array) if eff.get("then", null) is Array else []
			if state.hand.is_empty() or (max_sel <= 0 and not any_num):
				state.last_discarded_count = 0
				if not then_effs.is_empty():
					execute_effects(then_effs, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
				return false
			if not any_num and state.hand.size() <= min_sel:
				var snap: Array[CardInstance] = state.hand.duplicate()
				for hc: CardInstance in snap:
					pile_mgr.discard_card(hc, state, power_mgr, true, STS.CardPile.HAND, action_mgr)
				state.last_discarded_count = snap.size()
				if not then_effs.is_empty():
					execute_effects(then_effs, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
				return false
			return _request_choice(
				"discard",
				"选择弃置任意张牌" if any_num else ("选择 %d 张牌弃置" % max_sel),
				state.hand.duplicate(), min_sel, max_sel, any_num, false,
				state, action_mgr,
				func(selected: Array) -> void:
					var cnt: int = 0
					for item: Variant in selected:
						if item is CardInstance and state.hand.has(item as CardInstance):
							pile_mgr.discard_card(item as CardInstance, state, power_mgr, true, STS.CardPile.HAND, action_mgr)
							cnt += 1
					state.last_discarded_count = cnt
					var next_list: Array = []
					for te: Variant in then_effs:
						next_list.append(te)
					for re_e: Variant in remaining:
						next_list.append(re_e)
					execute_effects(next_list, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			)

		"discard_random":
			var all_flag: bool = bool(eff.get("all", false))
			var amt: int = state.hand.size() if all_flag else resolve_int(eff.get("amount", 1), ctx)
			var cnt: int = 0
			for _i: int in range(amt):
				if state.hand.is_empty():
					break
				var picked: CardInstance = state.card_random_rng.pick(state.hand) as CardInstance
				if picked != null:
					pile_mgr.discard_card(picked, state, power_mgr, true, STS.CardPile.HAND, action_mgr)
					cnt += 1
			state.last_discarded_count = cnt

		"exhaust_choose":
			var any_num: bool = bool(eff.get("any_number", false))
			var amt: int = state.hand.size() if any_num else resolve_int(eff.get("amount", 1), ctx)
			var max_sel: int = mini(amt, state.hand.size())
			var min_sel: int = 0 if any_num else mini(int(eff.get("min_select", max_sel)), state.hand.size())
			var then_effs: Array = (eff.get("then", []) as Array) if eff.get("then", null) is Array else []
			if state.hand.is_empty() or (max_sel <= 0 and not any_num):
				state.last_exhausted_count = 0
				state.last_exhausted_cost = 0
				if not then_effs.is_empty():
					execute_effects(then_effs, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
				return false
			if not any_num and state.hand.size() <= min_sel:
				var snap: Array[CardInstance] = state.hand.duplicate()
				var cost_sum: int = 0
				for hc: CardInstance in snap:
					var lc: int = DamageCalc.get_live_card_cost(hc, state)
					cost_sum += state.player.energy if lc == STS.COST_X else maxi(0, lc)
					pile_mgr.exhaust_card(hc, state, power_mgr, STS.CardPile.HAND, false, action_mgr)
				state.last_exhausted_count = snap.size()
				state.last_exhausted_cost = cost_sum
				if not then_effs.is_empty():
					execute_effects(then_effs, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
				return false
			return _request_choice(
				"exhaust",
				"选择消耗任意张牌" if any_num else ("选择 %d 张牌消耗" % max_sel),
				state.hand.duplicate(), min_sel, max_sel, any_num, false,
				state, action_mgr,
				func(selected: Array) -> void:
					var cnt: int = 0
					var cost_sum: int = 0
					for item: Variant in selected:
						if item is CardInstance and state.hand.has(item as CardInstance):
							var ci: CardInstance = item as CardInstance
							var lc: int = DamageCalc.get_live_card_cost(ci, state)
							cost_sum += state.player.energy if lc == STS.COST_X else maxi(0, lc)
							pile_mgr.exhaust_card(ci, state, power_mgr, STS.CardPile.HAND, false, action_mgr)
							cnt += 1
					state.last_exhausted_count = cnt
					state.last_exhausted_cost = cost_sum
					var next_list: Array = []
					for te: Variant in then_effs:
						next_list.append(te)
					for re_e: Variant in remaining:
						next_list.append(re_e)
					execute_effects(next_list, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			)

		"exhaust_random":
			var amt: int = resolve_int(eff.get("amount", 1), ctx)
			var cnt: int = 0
			for _i: int in range(amt):
				if state.hand.is_empty():
					break
				var picked: CardInstance = state.card_random_rng.pick(state.hand) as CardInstance
				if picked != null:
					pile_mgr.exhaust_card(picked, state, power_mgr, STS.CardPile.HAND, false, action_mgr)
					cnt += 1
			state.last_exhausted_count = cnt

		"exhaust_hand":
			var snap: Array[CardInstance] = state.hand.duplicate()
			var cnt: int = 0
			for hc: CardInstance in snap:
				pile_mgr.exhaust_card(hc, state, power_mgr, STS.CardPile.HAND, false, action_mgr)
				cnt += 1
			state.last_exhausted_count = cnt
			var per_effs: Variant = eff.get("per_card_effects", [])
			if per_effs is Array and not (per_effs as Array).is_empty():
				for _k: int in range(cnt):
					execute_effects(per_effs as Array, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"exhaust_non_attack":
			var snap: Array[CardInstance] = state.hand.duplicate()
			var cnt: int = 0
			for hc: CardInstance in snap:
				if not _is_attack_card(hc):
					pile_mgr.exhaust_card(hc, state, power_mgr, STS.CardPile.HAND, false, action_mgr)
					cnt += 1
			state.last_exhausted_count = cnt
			var per_effs: Variant = eff.get("per_card_effects", [])
			if per_effs is Array and not (per_effs as Array).is_empty():
				for _k: int in range(cnt):
					execute_effects(per_effs as Array, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"fetch_pile_choose":
			var pile_name: String = str(eff.get("pile", "discard"))
			var src_pile: Array[CardInstance] = _get_pile_ref(pile_name, state)
			var filter_type: int = int(eff.get("filter_type", -1))
			var exclude_self_id: String = str(eff.get("exclude_id", ""))
			var cands: Array = []
			for ci: CardInstance in src_pile:
				if not exclude_self_id.is_empty() and ci.def_id == exclude_self_id:
					continue
				if filter_type != -1:
					var cd: CardDef = ci.get_def()
					if cd == null or cd.type != filter_type:
						continue
				cands.append(ci)
			if cands.is_empty():
				return false
			var amt: int = mini(resolve_int(eff.get("amount", 1), ctx), cands.size())
			var to_pile: String = str(eff.get("to_pile", "hand"))
			var zero_turn: bool = bool(eff.get("cost_zero_turn", false))
			var do_up: bool = bool(eff.get("upgrade", false))
			var do_retain: bool = bool(eff.get("retain", false))
			return _request_choice(
				"fetch", "选择 %d 张牌取出" % amt, cands, mini(amt, cands.size()), amt, false, false,
				state, action_mgr,
				func(selected: Array) -> void:
					for item: Variant in selected:
						if item is CardInstance:
							var ci: CardInstance = item as CardInstance
							src_pile.erase(ci)
							if zero_turn:
								ci.cost_override_turn = 0
							if do_up and ci.can_upgrade():
								ci.upgrade()
							if do_retain:
								ci.retain_this_turn = true
							if to_pile == "draw":
								pile_mgr.insert_into_draw(ci, state, str(eff.get("position", "top")))
							elif to_pile == "hand" and state.hand.size() < STS.MAX_HAND_SIZE:
								state.hand.append(ci)
							else:
								state.discard_pile.append(ci)
					pile_mgr.emit_piles_changed(state)
					execute_effects(remaining, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			)

		"put_on_draw_choose":
			var from_name: String = str(eff.get("from_pile", "hand"))
			var src_pile: Array[CardInstance] = _get_pile_ref(from_name, state)
			if src_pile.is_empty():
				return false
			var any_num: bool = bool(eff.get("any_number", false))
			var amt: int = src_pile.size() if any_num else mini(resolve_int(eff.get("amount", 1), ctx), src_pile.size())
			var min_sel: int = 0 if any_num else amt
			var pos: String = str(eff.get("position", "top"))
			var zero_once: bool = bool(eff.get("cost_zero_until_played", false))
			return _request_choice(
				"put_on_draw", "选择放回抽牌堆的卡牌", src_pile.duplicate(), min_sel, amt, any_num, false,
				state, action_mgr,
				func(selected: Array) -> void:
					for item: Variant in selected:
						if item is CardInstance and src_pile.has(item as CardInstance):
							var ci: CardInstance = item as CardInstance
							src_pile.erase(ci)
							if zero_once:
								ci.free_to_play_once = true
							pile_mgr.insert_into_draw(ci, state, pos)
					pile_mgr.emit_piles_changed(state)
					execute_effects(remaining, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			)

		"play_top_draw":
			var amt: int = maxi(1, resolve_int(eff.get("amount", 1), ctx))
			var force_exhaust: bool = bool(eff.get("exhaust", false))
			for i: int in range(amt):
				action_mgr.add_to_top(func() -> void:
					if state.draw_pile.is_empty(): pile_mgr.shuffle_discard_into_draw(state, power_mgr, action_mgr)
					if state.draw_pile.is_empty() or state.combat_over: return
					var top_c: CardInstance = state.draw_pile.pop_front()
					play_card_free(top_c, state.get_random_alive_enemy(), state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks, force_exhaust)
				, "play_top_draw")

		"scry":
			var amt: int = resolve_int(eff.get("amount", "!M!"), ctx)
			if state.instant_mode or action_mgr == null:
				pile_mgr.scry_cards(amt, state, power_mgr, action_mgr)
				return false
			pile_mgr.scry_cards(amt, state, power_mgr, action_mgr, func() -> void:
				execute_effects(remaining, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			)
			return action_mgr.is_waiting_for_choice

		# ======================================================================
		# 能量 / 生命 / 金币类
		# ======================================================================
		"gain_energy":
			var amt: int = resolve_int(eff.get("amount", "!M!"), ctx)
			state.player.energy = maxi(0, state.player.energy + amt)
			state.emit_bus("energy_changed", [state.player.energy, state.player.max_energy])

		"gain_energy_next_turn":
			var amt: int = resolve_int(eff.get("amount", "!M!"), ctx)
			power_mgr.apply_power(state.player, "energized", amt, state, state.player)

		"multiply_energy":
			var mult: int = maxi(1, resolve_int(eff.get("mult", 2), ctx))
			state.player.energy = maxi(0, state.player.energy * mult)
			state.emit_bus("energy_changed", [state.player.energy, state.player.max_energy])

		"heal":
			if str(eff.get("target", "")) == "all_enemies":
				for ally: EnemyCombatant in state.get_alive_enemies():
					power_mgr.heal_entity(ally, resolve_int(eff.amount, ctx), state)
				return false
			var t_ent: CombatEntity = _resolve_single_entity(str(eff.get("target", "self")), source, target_enemy, state)
			if t_ent != null:
				var amt: int = resolve_int(eff.get("amount", "!M!"), ctx)
				if eff.has("pct_max_hp"):
					amt = int(floor(float(t_ent.max_hp) * float(eff.get("pct_max_hp", 0.0))))
				power_mgr.heal_entity(t_ent, amt, state)
				if t_ent.is_player:
					relic_hooks.update_red_skull(state, power_mgr)

		"lose_hp":
			var amt: int = resolve_int(eff.get("amount", "!M!"), ctx)
			var t_ent: CombatEntity = _resolve_single_entity(str(eff.get("target", "self")), source, target_enemy, state)
			if t_ent != null and amt > 0:
				var res: Dictionary = DamageCalc.apply_damage_to_entity(source, t_ent, amt, state, false, true, true)
				var lost: int = int(res.get("hp_lost", 0))
				if t_ent.is_player and lost > 0:
					if card != null and state.player.has_power("rupture"):
						power_mgr.apply_power(state.player, "strength", state.player.get_power("rupture"), state, state.player)
					relic_hooks.on_player_hp_loss(lost, state, power_mgr, pile_mgr, action_mgr)
				elif not t_ent.is_player and bool(res.get("lethal", false)):
					_handle_enemy_killed(t_ent as EnemyCombatant, state, power_mgr, pile_mgr, relic_hooks, action_mgr)

		"increase_max_hp":
			var amt: int = resolve_int(eff.get("amount", "!M!"), ctx)
			if amt > 0:
				state.player.max_hp += amt
				if not state.has_relic("mark_of_the_bloom"):
					state.player.hp = mini(state.player.max_hp, state.player.hp + amt)
				if state.run != null:
					state.run.max_hp = state.player.max_hp
					state.run.hp = state.player.hp
				state.emit_bus("hp_changed", [state.player.hp, state.player.max_hp, amt])

		"gain_gold":
			var amt: int = resolve_int(eff.get("amount", "!M!"), ctx)
			if amt > 0 and not state.has_relic("ectoplasm"):
				state.player.gold_gained_this_combat += amt
				var rm: Node = state.get_run_manager()
				if rm != null and rm.get("run") == state.run and state.run != null:
					rm.call("modify_gold", amt)
					state.player.hp = state.run.hp
				elif state.run != null:
					state.run.gold += amt
				state.emit_bus("sfx_requested", ["gold", {}])

		# ======================================================================
		# 生成 / 升级 / 发现 / 复制卡牌类
		# ======================================================================
		"add_card_hand", "add_card_draw", "add_card_discard":
			var cid: String = str(eff.get("card_id", ""))
			var pool_name: String = str(eff.get("pool", ""))
			var amt: int = maxi(1, resolve_int(eff.get("amount", 1), ctx))
			var up: bool = bool(eff.get("upgraded", false))
			var pos: String = str(eff.get("position", "random"))
			var dest: int = STS.CardPile.HAND
			if op == "add_card_draw":
				dest = STS.CardPile.DRAW
			elif op == "add_card_discard":
				dest = STS.CardPile.DISCARD
			var mods: Dictionary = {
				"cost_zero_turn": bool(eff.get("cost_zero_turn", false)),
				"cost_zero_combat": bool(eff.get("cost_zero_combat", false)),
				"ethereal": bool(eff.get("ethereal", false)),
				"exhaust": bool(eff.get("exhaust", false)),
				"retain": bool(eff.get("retain", false)),
			}
			for _i: int in range(amt):
				var chosen_id: String = cid
				if chosen_id.is_empty() and not pool_name.is_empty():
					chosen_id = pile_mgr.pick_random_card_id(state, pool_name)
				if not chosen_id.is_empty():
					pile_mgr.create_card_in_pile(chosen_id, dest, state, up, pos, mods)

		"upgrade_hand_choose":
			var up_cands: Array = []
			for hc: CardInstance in state.hand:
				if hc.can_upgrade():
					up_cands.append(hc)
			if up_cands.is_empty():
				return false
			var amt: int = mini(resolve_int(eff.get("amount", 1), ctx), up_cands.size())
			if up_cands.size() <= amt:
				for item: Variant in up_cands:
					var ci: CardInstance = item as CardInstance
					if ci.upgrade():
						state.emit_bus("card_upgraded_in_combat", [ci])
				state.emit_bus("sfx_requested", ["card_upgrade", {}])
				return false
			return _request_choice(
				"upgrade", "选择 %d 张手牌升级" % amt, up_cands, amt, amt, false, true,
				state, action_mgr,
				func(selected: Array) -> void:
					for item: Variant in selected:
						if item is CardInstance and (item as CardInstance).upgrade():
							state.emit_bus("card_upgraded_in_combat", [item])
					state.emit_bus("sfx_requested", ["card_upgrade", {}])
					execute_effects(remaining, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			)

		"upgrade_hand_all":
			for hc: CardInstance in state.hand:
				if hc.can_upgrade() and hc.upgrade():
					state.emit_bus("card_upgraded_in_combat", [hc])
			state.emit_bus("sfx_requested", ["card_upgrade", {}])

		"upgrade_hand_random":
			var amt: int = resolve_int(eff.get("amount", 1), ctx)
			for _i: int in range(amt):
				var pool: Array = []
				for hc: CardInstance in state.hand:
					if hc.can_upgrade():
						pool.append(hc)
				if pool.is_empty():
					break
				var picked: CardInstance = state.card_random_rng.pick(pool) as CardInstance
				if picked != null and picked.upgrade():
					state.emit_bus("card_upgraded_in_combat", [picked])

		"upgrade_all_combat":
			for c: CardInstance in state.get_all_combat_cards():
				if c.can_upgrade() and c.upgrade():
					state.emit_bus("card_upgraded_in_combat", [c])
			for c: CardInstance in state.exhaust_pile:
				if c.can_upgrade():
					c.upgrade()
			state.emit_bus("sfx_requested", ["card_upgrade", {}])

		"discover_card":
			var pool_name: String = str(eff.get("pool", "class"))
			var choices_n: int = maxi(1, int(eff.get("choices", 3)))
			var copies: int = maxi(1, resolve_int(eff.get("amount", 1), ctx))
			var up: bool = bool(eff.get("upgraded", false))
			var zero_turn: bool = bool(eff.get("cost_zero_turn", false))
			var to_pile_str: String = str(eff.get("to_pile", "hand"))
			var to_pile: int = STS.CardPile.DRAW if to_pile_str == "draw" else (STS.CardPile.DISCARD if to_pile_str == "discard" else STS.CardPile.HAND)
			var opts: Array = RelicHooks._roll_distinct_cards(state, pool_name, choices_n, pile_mgr)
			if opts.is_empty():
				return false
			if up:
				for item: Variant in opts:
					if item is CardInstance and (item as CardInstance).can_upgrade():
						(item as CardInstance).upgrade()
			return _request_choice(
				"discover", "发现：选择 1 张卡牌", opts, 1, 1, false, false,
				state, action_mgr,
				func(selected: Array) -> void:
					if not selected.is_empty() and selected[0] is CardInstance:
						var picked: CardInstance = selected[0] as CardInstance
						for _c: int in range(copies):
							pile_mgr.create_card_in_pile(
								picked.def_id, to_pile, state,
								picked.upgrade_level > 0, "random",
								{"cost_zero_turn": zero_turn}
							)
					execute_effects(remaining, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			)

		"copy_card":
			var src_mode: String = str(eff.get("source", "self"))
			var copies: int = maxi(1, resolve_int(eff.get("amount", "!M!"), ctx))
			var to_pile_str: String = str(eff.get("to_pile", "hand"))
			var to_pile: int = STS.CardPile.DISCARD if to_pile_str == "discard" else (STS.CardPile.DRAW if to_pile_str == "draw" else STS.CardPile.HAND)
			var next_turn: bool = bool(eff.get("next_turn", false))
			if src_mode == "self" and card != null:
				for _c: int in range(copies):
					pile_mgr.create_card_in_pile(card.def_id, to_pile, state, card.upgrade_level > 0, "random", {"element_override":card.element_override})
				return false
			var f_types: Array = (eff.get("filter_types", []) as Array) if eff.get("filter_types", null) is Array else []
			var cands: Array = []
			for hc: CardInstance in state.hand:
				if f_types.is_empty():
					cands.append(hc)
				else:
					var hd: CardDef = hc.get_def()
					if hd != null and f_types.has(hd.type):
						cands.append(hc)
			if cands.is_empty():
				return false
			return _request_choice(
				"duplicate", "选择 1 张牌复制", cands, 1, 1, false, false,
				state, action_mgr,
				func(selected: Array) -> void:
					if not selected.is_empty() and selected[0] is CardInstance:
						var picked: CardInstance = selected[0] as CardInstance
						if next_turn:
							state.player.pending_nightmare_entries.append({
								"def_id": picked.def_id,
								"element_override": picked.element_override,
								"sample_snapshot": picked.sample_snapshot.duplicate(true),
								"upgraded": picked.upgrade_level > 0,
								"count": copies,
							})
						else:
							for _c: int in range(copies):
								pile_mgr.create_card_in_pile(picked.def_id, to_pile, state, picked.upgrade_level > 0, "random", {"element_override":picked.element_override, "sample_snapshot":picked.sample_snapshot})
					execute_effects(remaining, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			)

		# ======================================================================
		# 充能球 & 姿态 / 真言
		# ======================================================================
		"channel_orb":
			var amt: int = maxi(1, resolve_int(eff.get("amount", 1), ctx))
			var raw_orb: Variant = eff.get("orb_type", "lightning")
			for _i: int in range(amt):
				var otype: int = OrbManager.parse_orb_type(raw_orb, state.card_random_rng)
				orb_mgr.channel_orb(otype, state, power_mgr)

		"evoke_orb":
			var times: int = maxi(1, resolve_int(eff.get("times", 1), ctx))
			var rem: bool = bool(eff.get("remove", true))
			var idx: int = int(eff.get("index", 0))
			orb_mgr.evoke_orb(state, power_mgr, times, rem, idx)

		"evoke_all_orbs":
			orb_mgr.evoke_all_orbs(state, power_mgr)

		"remove_all_orbs":
			orb_mgr.remove_all_orbs(state)

		"add_orb_slot":
			orb_mgr.add_orb_slot(resolve_int(eff.get("amount", "!M!"), ctx), state)

		"remove_orb_slot":
			orb_mgr.remove_orb_slot(resolve_int(eff.get("amount", 1), ctx), state, power_mgr)

		"change_stance":
			var new_st: int = StanceManager.parse_stance(eff.get("stance", "none"))
			stance_mgr.change_stance(new_st, state, pile_mgr, power_mgr, action_mgr)

		"gain_mantra":
			stance_mgr.gain_mantra(resolve_int(eff.get("amount", "!M!"), ctx), state, pile_mgr, power_mgr, action_mgr)

		# ======================================================================
		# 回合 / 敌方特殊指令
		# ======================================================================
		"end_turn":
			state.player.end_turn_forced = true

		"skip_enemy_turn":
			state.player.skip_enemy_turn_flag = true
			state.player.end_turn_forced = true

		"split_enemy":
			if source is EnemyCombatant:
				var ec: EnemyCombatant = source as EnemyCombatant
				var ids: Array[String] = []
				var raw_ids: Variant = eff.get("spawn_ids", ec.split_spawn_ids)
				if raw_ids is Array:
					for item: Variant in raw_ids as Array:
						ids.append(str(item))
				spawn_split_children(ec, ids, bool(eff.get("inherit_hp", true)), state, power_mgr)

		"spawn_minion":
			var mid: String = str(eff.get("enemy_id", ""))
			var cnt: int = maxi(1, resolve_int(eff.get("count", 1), ctx))
			if not mid.is_empty():
				for _i: int in range(cnt):
					spawn_enemy_minion(mid, state, power_mgr)

		"steal_gold":
			var amt: int = resolve_int(eff.get("amount", 15), ctx)
			if source is EnemyCombatant and state.run != null:
				var actual: int = mini(state.run.gold, amt)
				if actual > 0:
					state.run.gold -= actual
					(source as EnemyCombatant).stolen_gold += actual
					state.emit_bus("gold_changed", [state.run.gold, -actual])

		"escape":
			if source.is_player:
				if not state.is_boss:
					state.escaped = true
					state.combat_over = true
					state.victory = false
			elif source is EnemyCombatant:
				var ec: EnemyCombatant = source as EnemyCombatant
				ec.is_escaped = true
				state.emit_bus("enemy_escaped", [ec.index, ec.enemy_id])

		"die":
			var t_ent: CombatEntity = _resolve_single_entity(str(eff.get("target", "self")), source, target_enemy, state)
			if t_ent != null and t_ent.is_alive():
				t_ent.hp = 0
				t_ent.is_dead = true
				if t_ent is EnemyCombatant:
					state.emit_bus("enemy_died", [(t_ent as EnemyCombatant).index, (t_ent as EnemyCombatant).enemy_id])

		"modify_card_cost":
			var scope: String = str(eff.get("scope", "hand_random"))
			var new_c: int = resolve_int(eff.get("cost", 0), ctx)
			var combat_long: bool = bool(eff.get("combat_long", false))
			if scope == "all_hand":
				for hc: CardInstance in state.hand:
					if DamageCalc.get_live_card_cost(hc, state) >= 0:
						if combat_long:
							hc.cost_override_combat = mini(hc.get_effective_cost(), new_c)
						else:
							hc.cost_override_turn = mini(hc.get_effective_cost(), new_c)
			elif scope == "hand_random":
				var pool: Array = []
				for hc: CardInstance in state.hand:
					if DamageCalc.get_live_card_cost(hc, state) > new_c:
						pool.append(hc)
				if not pool.is_empty():
					var picked: CardInstance = state.card_random_rng.pick(pool) as CardInstance
					if picked != null:
						if combat_long:
							picked.cost_override_combat = new_c
						else:
							picked.cost_override_turn = new_c

		# ======================================================================
		# 条件与循环包装指令
		# ======================================================================
		"if_target_has_power":
			var pid: String = PowerManager.normalize_id(str(eff.get("power_id", "")))
			var ok: bool = target_enemy != null and target_enemy.has_power(pid)
			var branch: Variant = eff.get("then", []) if ok else eff.get("else", [])
			if branch is Array and not (branch as Array).is_empty():
				execute_effects(branch as Array, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"if_stance":
			var req_st: int = StanceManager.parse_stance(eff.get("stance", "none"))
			var ok: bool = state.player.stance == req_st
			var branch: Variant = eff.get("then", []) if ok else eff.get("else", [])
			if branch is Array and not (branch as Array).is_empty():
				execute_effects(branch as Array, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"if_last_card_type":
			var req_t: int = int(eff.get("card_type", STS.CardType.ATTACK))
			var ok: bool = state.player.last_card_type_played == req_t
			var branch: Variant = eff.get("then", []) if ok else eff.get("else", [])
			if branch is Array and not (branch as Array).is_empty():
				execute_effects(branch as Array, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"if_enemy_intends_attack":
			var ok: bool = target_enemy != null and target_enemy.current_intent != null and target_enemy.current_intent.is_attack()
			var branch: Variant = eff.get("then", []) if ok else eff.get("else", [])
			if branch is Array and not (branch as Array).is_empty():
				execute_effects(branch as Array, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"if_fatal":
			var ignore_min: bool = bool(eff.get("ignore_minions", true))
			var ok: bool = state.last_killed_non_minion if ignore_min else state.last_fatal_triggered
			if ok and eff.get("then", null) is Array:
				execute_effects(eff["then"] as Array, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"repeat_x":
			var x_val: int = int(ctx.get("x_value", 0))
			var bonus: int = resolve_int(eff.get("bonus", 0), ctx)
			var sub: Variant = eff.get("effects", [])
			if sub is Array:
				for _r: int in range(maxi(0, x_val + bonus)):
					if state.combat_over:
						break
					execute_effects(sub as Array, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		# ======================================================================
		# 特殊卡牌 custom 处理器
		# ======================================================================
		"custom":
			var handler: String = str(eff.get("handler", eff.get("name", "")))
			var params: Dictionary = (eff.get("params", {}) as Dictionary) if eff.get("params", null) is Dictionary else {}
			return _execute_custom(handler, params, remaining, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

	return false


## 免费打出指定卡牌（用于浩劫 Havoc / 混乱药水 / Mayhem / 全知 Omniscience / 重复打出）。
func play_card_free(
	card: CardInstance,
	target: EnemyCombatant,
	state: CombatState,
	action_mgr: ActionManager,
	power_mgr: PowerManager,
	orb_mgr: OrbManager,
	stance_mgr: StanceManager,
	pile_mgr: PileManager,
	relic_hooks: RelicHooks,
	force_exhaust: bool = false
) -> void:
	if card == null or state == null or state.combat_over:
		return
	if state.on_auto_play.is_valid():
		state.on_auto_play.call(card, target, force_exhaust, 1)
		return
	var def: CardDef = card.get_def()
	if def == null:
		return
	var eff_target: EnemyCombatant = _ensure_target(target, state)
	var x_val: int = state.player.energy
	if def.get_cost(card.upgrade_level) == STS.COST_X and state.has_relic("chemical_x"):
		x_val += 2
	var ctx: Dictionary = {
		"source": state.player,
		"target": eff_target,
		"card": card,
		"x_value": x_val,
		"is_potion": false,
		"is_copy": true,
	}
	var effs: Array[Dictionary] = def.get_effects(card.upgrade_level)
	if not effs.is_empty():
		execute_effects(effs, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
	
	if def.type == STS.CardType.POWER:
		return
	if force_exhaust or card.is_exhaust() or (def.type == STS.CardType.SKILL and state.player.has_power("corruption")):
		pile_mgr.exhaust_card(card, state, power_mgr, STS.CardPile.MASTER, true, action_mgr)
	elif bool(ctx.get("return_to_draw", false)):
		pile_mgr.insert_into_draw(card, state, "random")
	else:
		card.reset_turn_modifiers()
		state.discard_pile.append(card)
	pile_mgr.emit_piles_changed(state)


# ==============================================================================
# 特殊卡牌 custom 实现库（覆盖 4 职业 + 无色核心特殊机制）
# ==============================================================================
func _execute_custom(
	handler: String,
	params: Dictionary,
	remaining: Array,
	ctx: Dictionary,
	state: CombatState,
	action_mgr: ActionManager,
	power_mgr: PowerManager,
	orb_mgr: OrbManager,
	stance_mgr: StanceManager,
	pile_mgr: PileManager,
	relic_hooks: RelicHooks
) -> bool:
	var p: PlayerCombatant = state.player
	var card: CardInstance = ctx.get("card", null) as CardInstance
	var def: CardDef = card.get_def() if card != null else null
	var up: int = card.upgrade_level if card != null else 0
	var target: EnemyCombatant = _ensure_target(ctx.get("target", null) as EnemyCombatant, state)
	var x_val: int = int(ctx.get("x_value", 0))

	match handler:
		# --- 铁甲战士 ---
		"body_slam":
			_execute_single_op("damage", {"amount": p.block}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"heavy_blade":
			var mult: int = def.get_magic(up) if def != null and def.get_magic(up) > 0 else (5 if up > 0 else 3)
			_execute_single_op("damage", {"amount": "!D!", "str_mult": mult}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"perfected_strike":
			var per_s: int = def.get_magic(up) if def != null and def.get_magic(up) > 0 else (3 if up > 0 else 2)
			var base_d: int = (def.get_damage(up) if def != null else 6) + DamageCalc.count_strikes_in_combat(state) * per_s
			_execute_single_op("damage", {"amount": base_d}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"rampage":
			if card != null:
				var inc: int = def.get_magic(up) if def != null and def.get_magic(up) > 0 else (8 if up > 0 else 5)
				card.combat_damage_bonus += inc

		"searing_blow":
			_execute_single_op("damage", {"amount": "!D!"}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"whirlwind":
			if x_val > 0:
				_execute_single_op("damage_all", {"amount": "!D!", "hits": x_val}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"fiend_fire":
			var snap: Array[CardInstance] = state.hand.duplicate()
			var cnt: int = snap.size()
			for hc: CardInstance in snap:
				pile_mgr.exhaust_card(hc, state, power_mgr, STS.CardPile.HAND, false, action_mgr)
			if cnt > 0:
				_execute_single_op("damage", {"amount": "!D!", "hits": cnt}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"feed":
			var gain_hp: int = def.get_magic(up) if def != null and def.get_magic(up) > 0 else (4 if up > 0 else 3)
			_execute_single_op("damage", {"amount": "!D!", "on_fatal": [{"op": "increase_max_hp", "amount": gain_hp}]}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"reaper":
			_execute_single_op("damage_all", {"amount": "!D!"}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			if state.last_unblocked_damage > 0:
				power_mgr.heal_entity(p, state.last_unblocked_damage, state)
				relic_hooks.update_red_skull(state, power_mgr)

		"dropkick":
			var had_vuln: bool = target != null and target.has_power("vulnerable")
			_execute_single_op("damage", {"amount": "!D!"}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			if had_vuln:
				p.energy += 1
				state.emit_bus("energy_changed", [p.energy, p.max_energy])
				pile_mgr.draw_cards(1, state, power_mgr, action_mgr)

		"exhume":
			return _execute_single_op("fetch_pile_choose", {"pile": "exhaust", "amount": 1, "to_pile": "hand", "exclude_id": "exhume"}, remaining, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"infernal_blade":
			var atk_id: String = pile_mgr.pick_random_card_id(state, "attack")
			if not atk_id.is_empty():
				pile_mgr.create_card_in_pile(atk_id, STS.CardPile.HAND, state, false, "random", {"cost_zero_turn": true})

		# --- 静默猎手 ---
		"glass_knife":
			if card != null:
				card.combat_damage_bonus -= 2

		"heel_hook":
			var had_weak: bool = target != null and target.has_power("weak")
			_execute_single_op("damage", {"amount": "!D!"}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			if had_weak:
				p.energy += 1
				state.emit_bus("energy_changed", [p.energy, p.max_energy])
				pile_mgr.draw_cards(1, state, power_mgr, action_mgr)

		"sneaky_strike":
			if p.cards_discarded_this_turn > 0:
				p.energy += 2
				state.emit_bus("energy_changed", [p.energy, p.max_energy])

		"calculated_gamble":
			var snap: Array[CardInstance] = state.hand.duplicate()
			var cnt: int = snap.size()
			for hc: CardInstance in snap:
				pile_mgr.discard_card(hc, state, power_mgr, true, STS.CardPile.HAND, action_mgr)
			if cnt > 0:
				pile_mgr.draw_cards(cnt, state, power_mgr, action_mgr)

		"storm_of_steel":
			var snap: Array[CardInstance] = state.hand.duplicate()
			var cnt: int = snap.size()
			for hc: CardInstance in snap:
				pile_mgr.discard_card(hc, state, power_mgr, true, STS.CardPile.HAND, action_mgr)
			for _i: int in range(cnt):
				pile_mgr.create_card_in_pile("shiv", STS.CardPile.HAND, state, up > 0)

		"unload":
			var snap: Array[CardInstance] = state.hand.duplicate()
			for hc: CardInstance in snap:
				if not _is_attack_card(hc):
					pile_mgr.discard_card(hc, state, power_mgr, true, STS.CardPile.HAND, action_mgr)

		"expertise":
			var target_n: int = def.get_magic(up) if def != null and def.get_magic(up) > 0 else (7 if up > 0 else 6)
			var need: int = target_n - state.hand.size()
			if need > 0:
				pile_mgr.draw_cards(need, state, power_mgr, action_mgr)

		"bullet_time":
			p.bullet_time_active = true
			for hc: CardInstance in state.hand:
				if DamageCalc.get_live_card_cost(hc, state) >= 0:
					hc.cost_override_turn = 0

		"malaise":
			var m_amt: int = x_val + (1 if up > 0 else 0)
			if target != null and m_amt > 0:
				power_mgr.apply_power(target, "strength", -m_amt, state, p)
				power_mgr.apply_power(target, "weak", m_amt, state, p)

		"doppelganger":
			var d_amt: int = x_val + (1 if up > 0 else 0)
			if d_amt > 0:
				power_mgr.apply_power(p, "energized", d_amt, state, p)
				power_mgr.apply_power(p, "draw_card", d_amt, state, p)

		"skewer":
			if x_val > 0:
				_execute_single_op("damage", {"amount": "!D!", "hits": x_val}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"finisher":
			# 含本牌之前打出的攻击牌数（play_card 在执行前已计数还是之后？使用 attacks_played_this_turn）
			var cnt: int = maxi(0, p.attacks_played_this_turn)
			if cnt > 0:
				_execute_single_op("damage", {"amount": "!D!", "hits": cnt}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"flechettes":
			var sk_cnt: int = 0
			for hc: CardInstance in state.hand:
				var hd: CardDef = hc.get_def()
				if hd != null and hd.type == STS.CardType.SKILL:
					sk_cnt += 1
			if sk_cnt > 0:
				_execute_single_op("damage", {"amount": "!D!", "hits": sk_cnt}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"corpse_explosion":
			var p_amt: int = def.get_magic(up) if def != null and def.get_magic(up) > 0 else (9 if up > 0 else 6)
			if target != null:
				power_mgr.apply_power(target, "poison", p_amt, state, p)
				power_mgr.apply_power(target, "corpse_explosion", 1, state, p)

		"grand_finale":
			_execute_single_op("damage_all", {"amount": "!D!"}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"alchemize":
			if state.run != null and not state.has_relic("sozu"):
				var slot: int = state.run.get_first_empty_potion_slot()
				if slot >= 0:
					var id: String = RewardGenerator.roll_random_potion(state.run, state.card_random_rng)
					if not id.is_empty():
						state.run.potions[slot] = id
						state.emit_bus("potion_added", [slot, id])

		"distraction":
			var sk_id: String = pile_mgr.pick_random_card_id(state, "skill")
			if not sk_id.is_empty():
				pile_mgr.create_card_in_pile(sk_id, STS.CardPile.HAND, state, false, "random", {"cost_zero_turn": true})

		# --- 故障机器人 ---
		"claw":
			var inc: int = def.get_magic(up) if def != null and def.get_magic(up) > 0 else 2
			p.claw_bonus += inc

		"streamline":
			if card != null:
				var cur_c: int = card.get_effective_cost()
				if cur_c > 0:
					card.cost_override_combat = cur_c - 1

		"steam_barrier":
			if card != null:
				card.combat_block_bonus -= 1

		"genetic_algorithm":
			var cur_val: int = maxi(1, card.misc_value if card != null else 1)
			power_mgr.gain_block(p, cur_val, state, false)
			if card != null:
				var inc: int = def.get_magic(up) if def != null and def.get_magic(up) > 0 else (3 if up > 0 else 2)
				card.misc_value = cur_val + inc
				_sync_master_misc(card, state)

		"fission":
			var orb_cnt: int = p.orbs.size()
			if up > 0:
				orb_mgr.evoke_all_orbs(state, power_mgr)
			else:
				orb_mgr.remove_all_orbs(state)
			if orb_cnt > 0:
				p.energy += orb_cnt
				state.emit_bus("energy_changed", [p.energy, p.max_energy])
				pile_mgr.draw_cards(orb_cnt, state, power_mgr, action_mgr)

		"meteor_strike":
			_execute_single_op("damage", {"amount": "!D!"}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			for _i: int in range(3):
				orb_mgr.channel_orb(STS.OrbType.PLASMA, state, power_mgr)

		"aggregate":
			var divisor: int = maxi(1, def.get_magic(up) if def != null and def.get_magic(up) > 0 else (3 if up > 0 else 4))
			@warning_ignore("integer_division")
			var gained: int = state.draw_pile.size() / divisor
			if gained > 0:
				p.energy += gained
				state.emit_bus("energy_changed", [p.energy, p.max_energy])

		"scrape":
			var d_cnt: int = def.get_magic(up) if def != null and def.get_magic(up) > 0 else (5 if up > 0 else 4)
			var drawn: Array[CardInstance] = pile_mgr.draw_cards(d_cnt, state, power_mgr, action_mgr)
			for dc: CardInstance in drawn:
				if state.hand.has(dc) and DamageCalc.get_live_card_cost(dc, state) != 0:
					pile_mgr.discard_card(dc, state, power_mgr, true, STS.CardPile.HAND, action_mgr)

		"all_for_one":
			var zeroes: Array[CardInstance] = []
			for dc: CardInstance in state.discard_pile:
				if DamageCalc.get_live_card_cost(dc, state) == 0:
					zeroes.append(dc)
			for zc: CardInstance in zeroes:
				if state.hand.size() >= STS.MAX_HAND_SIZE:
					break
				state.discard_pile.erase(zc)
				state.hand.append(zc)
			pile_mgr.emit_piles_changed(state)

		"reboot":
			var all_back: Array[CardInstance] = []
			for hc: CardInstance in state.hand:
				all_back.append(hc)
			for dc: CardInstance in state.discard_pile:
				all_back.append(dc)
			state.hand.clear()
			state.discard_pile.clear()
			for bc: CardInstance in all_back:
				state.draw_pile.append(bc)
			state.shuffle_rng.shuffle_array(state.draw_pile)
			var r_draw: int = def.get_magic(up) if def != null and def.get_magic(up) > 0 else (6 if up > 0 else 4)
			pile_mgr.draw_cards(r_draw, state, power_mgr, action_mgr)

		"recycle":
			return _execute_single_op(
				"exhaust_choose",
				{"amount": 1, "then": [{"op": "custom", "handler": "recycle_grant"}]},
				remaining, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks
			)

		"recycle_grant":
			if state.last_exhausted_cost > 0:
				p.energy += state.last_exhausted_cost
				state.emit_bus("energy_changed", [p.energy, p.max_energy])

		"blizzard":
			var per_f: int = def.get_magic(up) if def != null and def.get_magic(up) > 0 else (3 if up > 0 else 2)
			var total_d: int = p.frost_channeled_combat * per_f
			_execute_single_op("damage_all", {"amount": total_d}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"thunder_strike":
			var hits: int = p.lightning_channeled_combat
			if hits > 0:
				_execute_single_op("damage_random", {"amount": "!D!", "hits": hits}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"multi_cast":
			var times: int = x_val + (1 if up > 0 else 0)
			if times > 0:
				orb_mgr.evoke_orb(state, power_mgr, times, true, 0)

		"tempest":
			var times: int = x_val + (1 if up > 0 else 0)
			for _i: int in range(times):
				orb_mgr.channel_orb(STS.OrbType.LIGHTNING, state, power_mgr)

		"reprogram":
			var amt: int = def.get_magic(up) if def != null and def.get_magic(up) > 0 else (2 if up > 0 else 1)
			power_mgr.apply_power(p, "focus", -amt, state, p)
			power_mgr.apply_power(p, "strength", amt, state, p)
			power_mgr.apply_power(p, "dexterity", amt, state, p)

		"stack":
			var blk: int = state.discard_pile.size() + (3 if up > 0 else 0)
			power_mgr.gain_block(p, blk, state, false)

		"compile_driver":
			var uniq: int = orb_mgr.get_unique_orb_types_count(state)
			if uniq > 0:
				pile_mgr.draw_cards(uniq, state, power_mgr, action_mgr)

		"white_noise":
			var pow_id: String = pile_mgr.pick_random_card_id(state, "blue_power")
			if not pow_id.is_empty():
				pile_mgr.create_card_in_pile(pow_id, STS.CardPile.HAND, state, false, "random", {"cost_zero_turn": true})

		"reinforce_body", "reinforced_body":
			var blk: int = def.get_block(up) if def != null else (9 if up > 0 else 7)
			for _i: int in range(x_val):
				power_mgr.gain_block(p, blk, state, false)

		"sunder":
			_execute_single_op("damage", {"amount": "!D!"}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			if state.last_fatal_triggered:
				p.energy += 3
				state.emit_bus("energy_changed", [p.energy, p.max_energy])

		"melter":
			if target != null and target.block > 0:
				target.block = 0
				state.emit_bus("block_broken", [target.entity_id])
				relic_hooks.on_enemy_block_broken(target, state, power_mgr)
			_execute_single_op("damage", {"amount": "!D!"}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		# --- 观者 ---
		"brilliance":
			var base_d: int = (def.get_damage(up) if def != null else 12) + p.total_mantra_gained
			_execute_single_op("damage", {"amount": base_d}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"blasphemy":
			stance_mgr.change_stance(STS.StanceType.DIVINITY, state, pile_mgr, power_mgr, action_mgr)
			power_mgr.apply_power(p, "blasphemy", 1, state, p, true)

		"wallop":
			_execute_single_op("damage", {"amount": "!D!"}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			if state.last_unblocked_damage > 0:
				power_mgr.gain_block(p, state.last_unblocked_damage, state, true)

		"pressure_points":
			for ec: EnemyCombatant in state.get_alive_enemies():
				var mk: int = ec.get_power("mark")
				if mk > 0:
					var res: Dictionary = DamageCalc.apply_damage_to_entity(p, ec, mk, state, false, true, true)
					if bool(res.get("lethal", false)):
						_handle_enemy_killed(ec, state, power_mgr, pile_mgr, relic_hooks, action_mgr)

		"judgment":
			var thr: int = def.get_magic(up) if def != null and def.get_magic(up) > 0 else (40 if up > 0 else 30)
			if target != null and target.is_alive() and target.hp <= thr:
				target.hp = 0
				_handle_enemy_killed(target, state, power_mgr, pile_mgr, relic_hooks, action_mgr)

		"lesson_learned":
			if state.last_killed_non_minion and state.run != null:
				var up_pool: Array = []
				for mc: CardInstance in state.run.master_deck:
					if mc.can_upgrade():
						up_pool.append(mc)
				if not up_pool.is_empty():
					var chosen: CardInstance = state.card_random_rng.pick(up_pool) as CardInstance
					var rm: Node = state.get_run_manager()
					if rm != null and rm.get("run") == state.run:
						rm.call("upgrade_card_in_deck", chosen)
					elif chosen != null:
						chosen.upgrade()

		"wish":
			var options: Array = []
			for id: String in params.choices:
				options.append(CardInstance.new(id, up))
			return _request_choice("discover", "选择一项物资调拨", options, 1, 1, false, false, state, action_mgr,
				func(selected: Array) -> void:
					if not selected.is_empty() and selected[0] in options:
						var option: CardInstance = selected[0]
						var choice_ctx: Dictionary = ctx.duplicate()
						choice_ctx.card = option
						execute_effects(option.get_def().get_effects(up), choice_ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
					execute_effects(remaining, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks))

		"omniscience":
			if state.draw_pile.is_empty():
				return false
			return _request_choice(
				"fetch", "选择抽牌堆中的 1 张牌，打出两次并消耗", state.draw_pile.duplicate(), 1, 1, false, false,
				state, action_mgr,
				func(selected: Array) -> void:
					if not selected.is_empty() and selected[0] is CardInstance:
						var picked: CardInstance = selected[0] as CardInstance
						state.draw_pile.erase(picked)
						var t_e: EnemyCombatant = state.get_random_alive_enemy()
						if state.on_auto_play.is_valid():
							state.on_auto_play.call(picked, t_e, true, 2)
						else:
							var copy_ctx := {"source": p, "target": t_e, "card": picked, "x_value": p.energy}
							execute_effects(picked.get_def().get_effects(picked.upgrade_level), copy_ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
							play_card_free(picked, t_e, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks, true)
					execute_effects(remaining, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			)

		"conjure_blade":
			var exp_hits: int = x_val + (1 if up > 0 else 0)
			if exp_hits > 0:
				pile_mgr.create_card_in_pile("expunger", STS.CardPile.DRAW, state, false, "random", {"misc_value": exp_hits})

		"expunger":
			var hits: int = maxi(1, card.misc_value if card != null else 1)
			_execute_single_op("damage", {"amount": "!D!", "hits": hits}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"alpha_beta_omega", "alpha":
			pile_mgr.create_card_in_pile("beta", STS.CardPile.DRAW, state, false, "random")

		"scrawl":
			var need: int = STS.MAX_HAND_SIZE - state.hand.size()
			if need > 0:
				pile_mgr.draw_cards(need, state, power_mgr, action_mgr)

		"halt":
			var b1: int = def.get_block(up) if def != null else (4 if up > 0 else 3)
			var b2: int = def.get_magic(up) if def != null and def.get_magic(up) > 0 else (14 if up > 0 else 9)
			power_mgr.gain_block(p, b1, state, false)
			if p.stance == STS.StanceType.WRATH:
				power_mgr.gain_block(p, b2, state, false)

		"meditate":
			return _execute_single_op("fetch_pile_choose", {"pile": "discard", "amount": 2 if up > 0 else 1, "retain": true}, remaining, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"collect":
			power_mgr.apply_power(p, "collect", x_val + int(params.get("bonus", 0)), state, p)

		"spirit_shield":
			var per_c: int = def.get_magic(up) if def != null and def.get_magic(up) > 0 else (4 if up > 0 else 3)
			var blk: int = state.hand.size() * per_c
			if blk > 0:
				power_mgr.gain_block(p, blk, state, false)

		"bowling_bash":
			var hits: int = state.get_alive_enemies().size()
			if hits > 0:
				_execute_single_op("damage", {"amount": "!D!", "hits": hits}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"vault":
			p.skip_enemy_turn_flag = true
			p.end_turn_forced = true

		"conclude":
			_execute_single_op("damage_all", {"amount": "!D!"}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			p.end_turn_forced = true

		"tantrum":
			var hits: int = def.get_hits(up) if def != null else (4 if up > 0 else 3)
			_execute_single_op("damage", {"amount": "!D!", "hits": hits}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			stance_mgr.change_stance(STS.StanceType.WRATH, state, pile_mgr, power_mgr, action_mgr)

		# --- 无色 / 事件特殊牌 ---
		"ritual_dagger":
			var base_d: int = maxi(def.get_damage(up) if def != null else 15, card.misc_value if card != null else 15)
			_execute_single_op("damage", {"amount": base_d}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
			if state.last_killed_non_minion and card != null:
				var inc: int = def.get_magic(up) if def != null and def.get_magic(up) > 0 else (5 if up > 0 else 3)
				card.misc_value = base_d + inc
				_sync_master_misc(card, state)

		"hand_of_greed":
			var g_amt: int = def.get_magic(up) if def != null and def.get_magic(up) > 0 else (25 if up > 0 else 20)
			_execute_single_op("damage", {"amount": "!D!", "on_fatal": [{"op": "gain_gold", "amount": g_amt}]}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"mind_blast":
			_execute_single_op("damage", {"amount": state.draw_pile.size()}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"transmutation":
			for _i: int in range(x_val):
				var cid: String = pile_mgr.pick_random_card_id(state, "colorless")
				if not cid.is_empty():
					pile_mgr.create_card_in_pile(cid, STS.CardPile.HAND, state, up > 0, "random", {"cost_zero_turn": true})

		"chrysalis":
			var cnt: int = 5 if up > 0 else 3
			for _i: int in range(cnt):
				var cid: String = pile_mgr.pick_random_card_id(state, "skill")
				if not cid.is_empty():
					pile_mgr.create_card_in_pile(cid, STS.CardPile.DRAW, state, false, "random", {"cost_zero_combat": true})

		"metamorphosis":
			var cnt: int = 5 if up > 0 else 3
			for _i: int in range(cnt):
				var cid: String = pile_mgr.pick_random_card_id(state, "attack")
				if not cid.is_empty():
					pile_mgr.create_card_in_pile(cid, STS.CardPile.DRAW, state, false, "random", {"cost_zero_combat": true})

		"violence":
			var cnt: int = 4 if up > 0 else 3
			var atks: Array = []
			for dc: CardInstance in state.draw_pile:
				if _is_attack_card(dc):
					atks.append(dc)
			state.card_random_rng.shuffle_array(atks)
			for i: int in range(mini(cnt, atks.size())):
				if state.hand.size() >= STS.MAX_HAND_SIZE:
					break
				var ac: CardInstance = atks[i] as CardInstance
				state.draw_pile.erase(ac)
				state.hand.append(ac)
			pile_mgr.emit_piles_changed(state)

		"impatience":
			var has_atk: bool = false
			for hc: CardInstance in state.hand:
				if _is_attack_card(hc):
					has_atk = true
					break
			if not has_atk:
				pile_mgr.draw_cards(3 if up > 0 else 2, state, power_mgr, action_mgr)

		"madness":
			_execute_single_op("modify_card_cost", {"scope": "hand_random", "cost": 0, "combat_long": true}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"enlightenment":
			_execute_single_op("modify_card_cost", {"scope": "all_hand", "cost": 1, "combat_long": up > 0}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"apotheosis":
			_execute_single_op("upgrade_all_combat", {}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)

		"smoke_bomb":
			if not state.is_boss:
				state.escaped = true
				state.combat_over = true
				state.victory = false

		"snecko_oil":
			var d_n: int = int(ctx.get("potency", 5))
			pile_mgr.draw_cards(d_n, state, power_mgr, action_mgr)
			for hc: CardInstance in state.hand:
				if hc.get_base_cost() >= 0:
					hc.cost_override_combat = state.card_random_rng.randi_range(0, 3)

		"gamblers_brew":
			return _execute_single_op(
				"discard_choose",
				{"any_number": true, "then": [{"op": "custom", "handler": "draw_last_discarded"}]},
				remaining, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks
			)

		"draw_last_discarded":
			if state.last_discarded_count > 0:
				pile_mgr.draw_cards(state.last_discarded_count, state, power_mgr, action_mgr)

		"entropic_brew":
			PotionExecutor.fill_empty_slots(state)
		"heal_pct_potency":
			power_mgr.heal_entity(p, floori(p.max_hp * int(ctx.potency) / 100.0), state)
		"essence_of_darkness":
			for i: int in range(p.orb_slots * int(ctx.potency)):
				orb_mgr.channel_orb(STS.OrbType.DARK, state, power_mgr)
		"randomize_hand_costs":
			for hc: CardInstance in state.hand:
				if hc.get_base_cost() >= 0:
					hc.cost_override_combat = state.card_random_rng.randi_range(0, 3)
		"stance_potion":
			return _request_choice("option", "选择运转模式", [{"id":"calm","name_cn":"待机"}, {"id":"wrath","name_cn":"强攻"}], 1, 1, false, false, state, action_mgr,
				func(selected: Array) -> void:
					if not selected.is_empty():
						stance_mgr.change_stance(StanceManager.parse_stance(selected[0].id), state, pile_mgr, power_mgr, action_mgr)
					execute_effects(remaining, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks))
		"piercing_wail":
			var amount: int = resolve_int(params.amount, ctx)
			for enemy: EnemyCombatant in state.get_alive_enemies():
				if power_mgr.apply_power(enemy, "strength", -amount, state, p):
					power_mgr.apply_power(enemy, "gain_strength", amount, state, enemy, true)
		"escape_plan":
			var drawn: Array[CardInstance] = pile_mgr.draw_cards(1, state, power_mgr, action_mgr)
			if not drawn.is_empty() and drawn[0].get_def().type == STS.CardType.SKILL:
				power_mgr.gain_block(p, resolve_int(params.block, ctx), state)
		"auto_shields":
			if p.block == 0: power_mgr.gain_block(p, resolve_int(params.block, ctx), state)
		"barrage":
			if not p.orbs.is_empty():
				_execute_single_op("damage", {"amount":"!D!", "hits":p.orbs.size()}, [], ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
		"chill":
			for enemy: EnemyCombatant in state.get_alive_enemies():
				orb_mgr.channel_orb(STS.OrbType.FROST, state, power_mgr)
		"ftl":
			if p.cards_played_this_turn < resolve_int(params.max_cards, ctx):
				pile_mgr.draw_cards(1, state, power_mgr, action_mgr)
		"recursion":
			if not p.orbs.is_empty():
				var orb: Dictionary = p.orbs[0]
				orb_mgr.evoke_orb(state, power_mgr)
				orb_mgr.channel_orb(int(orb.type), state, power_mgr)
				p.orbs.back().merge(orb, true)
				orb_mgr.emit_orbs_changed(state)
		"remove_target_block":
			if target != null and target.block > 0:
				target.block = 0
				state.emit_bus("block_broken", [target.entity_id])
				relic_hooks.on_enemy_block_broken(target, state, power_mgr)
		"trigger_dark_passive":
			for orb: Dictionary in p.orbs:
				if int(orb.type) == STS.OrbType.DARK:
					orb_mgr._trigger_orb_passive(orb, state, power_mgr)
			orb_mgr.emit_orbs_changed(state)
		"deus_ex_machina":
			pile_mgr.generate_miracles(card, state)
		"shuffle_self_into_draw":
			ctx["return_to_draw"] = true
		"shuffle_discard_into_draw":
			pile_mgr.shuffle_discard_into_draw(state, power_mgr, action_mgr)
		"forethought":
			return _execute_single_op("put_on_draw_choose", {"any_number":up > 0, "position":"bottom", "cost_zero_until_played":true}, remaining, ctx, state, action_mgr, power_mgr, orb_mgr, stance_mgr, pile_mgr, relic_hooks)
		"jack_of_all_trades":
			for i: int in range(resolve_int("!M!", ctx)):
				pile_mgr.create_card_in_pile(pile_mgr.pick_random_card_id(state, "colorless"), STS.CardPile.HAND, state)
		"add_curse_to_master_deck":
			var manager: Node = state.get_run_manager()
			if manager != null and state.run != null and manager.get("run") == state.run:
				manager.call("add_card_to_deck", str(params.card_id))
				p.hp = state.run.hp
				p.max_hp = state.run.max_hp
		"block_all_other_enemies", "block_boss_ally":
			for ally: EnemyCombatant in state.get_alive_enemies():
				if ally != ctx.source and (handler == "block_all_other_enemies" or ally.enemy_id == str(params.target_id)):
					power_mgr.gain_block(ally, int(params.amount), state, true)
		"heal_to_half_hp":
			var e: EnemyCombatant = ctx.source
			power_mgr.heal_entity(e, floori(e.max_hp / 2.0) - e.hp, state)
		"heal_unblocked_damage":
			power_mgr.heal_entity(ctx.source, state.last_unblocked_damage, state)
		"guardian_offensive_shift":
			var e: EnemyCombatant = ctx.source
			e.phase = 1
			e.mode_shift_damage = 0
			power_mgr.remove_power(e, "sharp_hide", state)
			power_mgr.apply_power(e, "mode_shift", e.mode_shift_threshold, state, e, true)
		"heart_clear_negative_strength":
			var e: EnemyCombatant = ctx.source
			if e.get_power("strength") < 0: power_mgr.remove_power(e, "strength", state)
		"heart_escalating_buff":
			var e: EnemyCombatant = ctx.source
			var count: int = int(e.custom_state.get("buff_count", 0)) + 1
			e.custom_state["buff_count"] = count
			var buff: Dictionary = params["cycle_%d" % count if count < 5 else "cycle_5_plus"]
			power_mgr.apply_power(e, str(buff.power_id), int(buff.amount), state, e, true)
		"hexaghost_upgrade_burns":
			var e: EnemyCombatant = ctx.source
			e.custom_state["upgrade_burns"] = true
			for ci: CardInstance in state.get_all_combat_cards():
				if ci.def_id == "burn": ci.upgrade_level = 1
		"spire_shield_debuff":
			var pid: String = "focus" if p.orb_slots > 0 and state.ai_rng.chance(0.5) else "strength"
			power_mgr.apply_power(p, pid, int(params.amount), state, ctx.source)
		"summon_random_gremlins":
			var count: int = mini(int(params.count), int(params.max_minions) - (state.get_alive_enemies().size() - 1))
			for i: int in range(count):
				spawn_enemy_minion(str(state.ai_rng.pick(EnemyAI.GREMLINS)), state, power_mgr)

		"bronze_orb_stasis":
			if ctx.get("source", null) is EnemyCombatant:
				var orb_e: EnemyCombatant = ctx["source"] as EnemyCombatant
				var src_pile: Array[CardInstance] = state.draw_pile if not state.draw_pile.is_empty() else state.discard_pile
				if not src_pile.is_empty() and orb_e.stasis_card == null:
					var best_c: CardInstance = src_pile[0]
					var best_r: int = -1
					for ci: CardInstance in src_pile:
						var cd: CardDef = ci.get_def()
						var r_val: int = cd.rarity if cd != null else 0
						if r_val > best_r:
							best_r = r_val
							best_c = ci
					src_pile.erase(best_c)
					orb_e.stasis_card = best_c
					power_mgr.apply_power(orb_e, "stasis", 1, state, orb_e)
					pile_mgr.emit_piles_changed(state)

		_:
			push_error("未实现的战斗处理器：%s" % handler)
	return false


# ==============================================================================
# 通用辅助方法
# ==============================================================================
func resolve_int(val: Variant, ctx: Dictionary) -> int:
	if val is int:
		return val as int
	if val is float:
		return int(round(val as float))
	if val is String:
		var s: String = (val as String).strip_edges()
		var card: CardInstance = ctx.get("card", null) as CardInstance
		var def: CardDef = card.get_def() if card != null else null
		var up: int = card.upgrade_level if card != null else 0
		match s:
			"!D!":
				return (def.get_damage(up) if def != null else 0) + (card.combat_damage_bonus if card != null else 0)
			"!B!":
				return (def.get_block(up) if def != null else 0) + (card.combat_block_bonus if card != null else 0)
			"!M!":
				return (def.get_magic(up) if def != null else 0) + (card.combat_magic_bonus if card != null else 0)
			"!M2!":
				return def.get_magic2(up) if def != null else 0
			"!H!":
				return def.get_hits(up) if def != null else 1
			"!X!":
				return int(ctx.get("x_value", 0))
			"!P!", "{potency}":
				return int(ctx.get("potency", 0))
			"!MISC!":
				return card.misc_value if card != null else 0
		if s.is_valid_int():
			return s.to_int()
	return 0


func _deliver_damage(
	source: CombatEntity,
	target: CombatEntity,
	final_d: int,
	state: CombatState,
	is_atk: bool,
	is_hp_loss: bool,
	pierce: bool,
	power_mgr: PowerManager,
	orb_mgr: OrbManager,
	pile_mgr: PileManager,
	relic_hooks: RelicHooks,
	action_mgr: ActionManager,
	block_bypass: int = 0
) -> Dictionary:
	var res: Dictionary = DamageCalc.apply_damage_to_entity(source, target, final_d, state, is_atk, is_hp_loss, pierce, block_bypass)
	var hp_lost: int = int(res.get("hp_lost", 0))

	if is_atk:
		power_mgr.on_attack_hit_resolved(source, target, res, state)
		state.emit_bus("sfx_requested", ["slash_heavy" if final_d >= 16 else "slash_light", {}])

	if not target.is_player and bool(res.get("block_broken", false)):
		relic_hooks.on_enemy_block_broken(target as EnemyCombatant, state, power_mgr)

	if not target.is_player and target.has_power("reactive") and is_atk and hp_lost > 0 and target.is_alive():
		EnemyAI.reroll_reactive(target as EnemyCombatant, state)

	if target.is_player and hp_lost > 0:
		relic_hooks.on_player_hp_loss(hp_lost, state, power_mgr, pile_mgr, action_mgr)
		# 静电释放（static_discharge）：受未格挡攻击伤害生成闪电球
		if is_atk and state.player.has_power("static_discharge"):
			var sd: int = state.player.get_power("static_discharge")
			for _i: int in range(sd):
				orb_mgr.channel_orb(STS.OrbType.LIGHTNING, state, power_mgr)
		# 痛苦刺击（painful_stabs）：受未格挡攻击往弃牌堆塞伤口
		if is_atk and source != null and not source.is_player and source.has_power("painful_stabs"):
			pile_mgr.create_card_in_pile("wound", STS.CardPile.DISCARD, state, false)

	if not target.is_player and target is EnemyCombatant:
		var ec: EnemyCombatant = target as EnemyCombatant

		if bool(res.get("lethal", false)):
			_handle_enemy_killed(ec, state, power_mgr, pile_mgr, relic_hooks, action_mgr)

	return res


func _handle_enemy_killed(
	enemy: EnemyCombatant,
	state: CombatState,
	power_mgr: PowerManager,
	pile_mgr: PileManager,
	relic_hooks: RelicHooks,
	action_mgr: ActionManager
) -> void:
	if enemy == null or enemy.is_dead or enemy.half_dead:
		return

	# 觉醒者一阶段死亡 -> half_dead 等待复活
	if enemy.enemy_id == "awakened_one" and enemy.phase == 1 and enemy.has_power("unawakened"):
		enemy.half_dead = true
		enemy.hp = 0
		power_mgr.remove_all_debuffs(enemy, state)
		power_mgr.remove_power(enemy, "curiosity", state)
		power_mgr.remove_power(enemy, "unawakened", state)
		enemy.current_intent = IntentData.from_dict({
			"type": STS.IntentType.UNKNOWN,
			"move_id": "rebirth",
			"move_name_cn": "备用控制台接管",
		})
		state.emit_bus("enemy_intent_changed", [enemy.index, enemy.current_intent])
		return

	# 暗影团生命连接（若仍有其他存活暗影团 -> half_dead 2回合后半血复活）
	if enemy.has_power("life_link"):
		var other_alive: bool = false
		for other: EnemyCombatant in state.enemies:
			if other != null and other != enemy and other.is_alive() and other.has_power("life_link"):
				other_alive = true
				break
		if other_alive:
			enemy.half_dead = true
			enemy.hp = 0
			enemy.revive_turns = 2
			enemy.current_intent = IntentData.from_dict({
				"type": STS.IntentType.UNKNOWN,
				"move_id": "regrow",
				"move_name_cn": "并联单元重启",
			})
			state.emit_bus("enemy_intent_changed", [enemy.index, enemy.current_intent])
			return
		else:
			# 所有暗影团均倒下 -> 全部真正死亡
			for other: EnemyCombatant in state.enemies:
				if other != null and other.half_dead and other.has_power("life_link"):
					other.half_dead = false
					other.is_dead = true
					state.emit_bus("enemy_died", [other.index, other.enemy_id])

	enemy.is_dead = true
	enemy.hp = 0
	state.enemies_killed += 1

	# 归还青铜球凝滞偷走的牌
	if enemy.stasis_card != null:
		var back: CardInstance = enemy.stasis_card
		enemy.stasis_card = null
		if state.hand.size() < STS.MAX_HAND_SIZE:
			state.hand.append(back)
		else:
			state.discard_pile.append(back)
		pile_mgr.emit_piles_changed(state)

	# 返还被盗金币
	if enemy.stolen_gold > 0:
		state.stolen_gold_recovered += enemy.stolen_gold
		if state.run != null:
			state.run.gold += enemy.stolen_gold
			state.emit_bus("gold_changed", [state.run.gold, enemy.stolen_gold])
		enemy.stolen_gold = 0

	power_mgr.on_enemy_died(enemy, state)
	relic_hooks.on_enemy_death(enemy, state, power_mgr, pile_mgr, action_mgr)
	state.emit_bus("enemy_died", [enemy.index, enemy.enemy_id])

	# 若场上所有非随从首领均死亡，剩余随从（minion）自动逃跑
	if not enemy.is_minion and state.get_alive_non_minion_enemies().is_empty() and not state.enemies.any(func(e: EnemyCombatant) -> bool: return e.half_dead):
		for other: EnemyCombatant in state.get_alive_enemies():
			if other.is_minion:
				other.is_escaped = true
				state.emit_bus("enemy_escaped", [other.index, other.enemy_id])


func spawn_split_children(
	parent: EnemyCombatant,
	spawn_ids: Array[String],
	inherit_hp: bool,
	state: CombatState,
	power_mgr: PowerManager
) -> void:
	if parent == null or spawn_ids.is_empty():
		return
	var inherited: int = maxi(1, parent.hp)
	parent.is_dead = true
	parent.is_escaped = true
	parent.hp = 0
	state.emit_bus("enemy_died", [parent.index, parent.enemy_id])
	for cid: String in spawn_ids:
		var child: EnemyCombatant = _create_enemy_instance(cid, state.enemies.size(), state, power_mgr)
		if inherit_hp:
			child.max_hp = inherited
			child.hp = inherited
		child.is_minion = false
		state.enemies.append(child)
		state.emit_bus("enemy_spawned", [child.index, child])


func spawn_enemy_minion(
	enemy_id: String,
	state: CombatState,
	power_mgr: PowerManager
) -> EnemyCombatant:
	var child: EnemyCombatant = _create_enemy_instance(enemy_id, state.enemies.size(), state, power_mgr)
	child.is_minion = true
	power_mgr.apply_power(child, "minion", 1, state, child, true)
	state.enemies.append(child)
	state.emit_bus("enemy_spawned", [child.index, child])
	return child


func _create_enemy_instance(
	enemy_id: String,
	slot_idx: int,
	state: CombatState,
	power_mgr: PowerManager
) -> EnemyCombatant:
	var reg: Node = state.get_data_registry()
	var edef: EnemyDef = null
	if reg != null and reg.has_method("get_enemy"):
		var raw: Variant = reg.call("get_enemy", enemy_id)
		if raw is EnemyDef:
			edef = raw as EnemyDef
	var child: EnemyCombatant = null
	if edef != null:
		child = EnemyCombatant.from_enemy_def(edef, slot_idx, state.ascension, state.ai_rng)
		for sp: Dictionary in edef.starting_powers:
			var pid: String = str(sp.get("id", sp.get("power_id", "")))
			var amt: int = int(EnemyAI.ascended(sp, "amount", 1, child, state.ascension))
			if sp.has("min"):
				amt = state.ai_rng.randi_range(int(EnemyAI.ascended(sp, "min", amt, child, state.ascension)), int(EnemyAI.ascended(sp, "max", amt, child, state.ascension)))
			power_mgr.apply_power(child, pid, amt, state, child, true)
	else:
		child = EnemyCombatant.create_fallback(enemy_id, slot_idx, 35)
	return child


func _eval_count_source(
	src: String,
	eff: Dictionary,
	ctx: Dictionary,
	state: CombatState,
	orb_mgr: OrbManager
) -> int:
	var p: PlayerCombatant = state.player
	match src:
		"player_block":
			return p.block
		"strikes_in_deck":
			return DamageCalc.count_strikes_in_combat(state)
		"exhaust_count":
			return state.exhaust_pile.size()
		"exhausted_now":
			return state.last_exhausted_count
		"discarded_now":
			return state.last_discarded_count
		"hand_count", "cards_in_hand":
			return state.hand.size()
		"draw_count":
			return state.draw_pile.size()
		"discard_count":
			return state.discard_pile.size()
		"skills_in_hand":
			var c: int = 0
			for hc: CardInstance in state.hand:
				var hd: CardDef = hc.get_def()
				if hd != null and hd.type == STS.CardType.SKILL:
					c += 1
			return c
		"attacks_in_hand":
			var c: int = 0
			for hc: CardInstance in state.hand:
				if _is_attack_card(hc):
					c += 1
			return c
		"non_attacks_in_hand":
			var c: int = 0
			for hc: CardInstance in state.hand:
				if not _is_attack_card(hc):
					c += 1
			return c
		"attacks_played_turn":
			return p.attacks_played_this_turn
		"cards_played_turn":
			return p.cards_played_this_turn
		"cards_played_combat":
			return p.cards_played_this_combat
		"frost_channeled":
			return p.frost_channeled_combat
		"lightning_channeled":
			return p.lightning_channeled_combat
		"orbs_channeled_combat":
			return p.orbs_channeled_this_combat.size()
		"unique_orbs":
			return orb_mgr.get_unique_orb_types_count(state)
		"orb_count":
			return p.orbs.size()
		"energy_spent":
			return int(ctx.get("x_value", p.energy_spent_this_combat))
		"enemy_count":
			return state.get_alive_enemies().size()
		"power_stacks":
			var pid: String = PowerManager.normalize_id(str(eff.get("power_id", "")))
			var tgt: CombatEntity = _resolve_single_entity(str(eff.get("power_target", "self")), p, ctx.get("target", null) as EnemyCombatant, state)
			return tgt.get_power(pid) if tgt != null else 0
		"gold":
			return state.run.gold if state.run != null else 0
		"missing_hp":
			return maxi(0, p.max_hp - p.hp)
		"curses_in_deck":
			return RelicHooks._count_curses_in_deck(state)
		"hp_loss_count":
			return p.hp_loss_count_combat
		"mantra_gained":
			return p.total_mantra_gained
	return 0


func _request_choice(
	action_type: String,
	title_cn: String,
	cards: Array,
	min_sel: int,
	max_sel: int,
	can_cancel: bool,
	show_up: bool,
	state: CombatState,
	action_mgr: ActionManager,
	on_resolved: Callable
) -> bool:
	var req_id: String = state.get_next_choice_id(action_type)
	var req: Dictionary = {
		"request_id": req_id,
		"title_cn": title_cn,
		"action_type": action_type,
		"cards": cards,
		"min_select": min_sel,
		"max_select": max_sel,
		"can_cancel": can_cancel,
		"show_upgrade_preview": show_up,
	}
	if state.instant_mode or action_mgr == null:
		var chosen: Array = state.get_default_auto_choice(req)
		on_resolved.call(chosen)
		return true
	action_mgr.pause_for_choice(req_id, on_resolved)
	state.emit_bus("card_choice_requested", [req])
	return true


static func _sync_master_misc(card: CardInstance, state: CombatState) -> void:
	if card == null or card.master_uid <= 0 or state == null:
		return
	var rm: Node = state.get_run_manager()
	if rm != null and rm.get("run") == state.run and rm.has_method("sync_card_misc_to_master"):
		rm.call("sync_card_misc_to_master", card.master_uid, card.misc_value)
	elif state.run != null:
		var mc: CardInstance = state.run.get_card_by_uid(card.master_uid)
		if mc != null:
			mc.misc_value = card.misc_value


static func _get_pile_ref(pile_name: String, state: CombatState) -> Array[CardInstance]:
	match pile_name:
		"draw":
			return state.draw_pile
		"hand":
			return state.hand
		"exhaust":
			return state.exhaust_pile
		_:
			return state.discard_pile


static func _ensure_target(target: EnemyCombatant, state: CombatState) -> EnemyCombatant:
	if target != null and target.is_alive():
		return target
	return state.get_first_alive_enemy()


static func _resolve_single_entity(
	key: String,
	source: CombatEntity,
	target_enemy: EnemyCombatant,
	state: CombatState
) -> CombatEntity:
	match key:
		"self":
			return source
		"player":
			return state.player
		"random_enemy":
			return state.get_random_alive_enemy()
		"lowest_hp_enemy":
			return state.get_lowest_hp_enemy()
		_:
			if source.is_player:
				return target_enemy
			return state.player


static func _is_attack_card(card: CardInstance) -> bool:
	if card == null:
		return false
	var def: CardDef = card.get_def()
	return def != null and def.type == STS.CardType.ATTACK
