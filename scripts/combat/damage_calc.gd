class_name DamageCalc
extends RefCounted
## 1:1 杀戮尖塔精确伤害、格挡、动态费用与实时卡面预览计算器。


## 计算卡牌当前战斗内实时费用（含腐化、子弹时间、以血还血、开膛破肚、大师之刺、力场、免费攻击等）。
static func get_live_card_cost(card: CardInstance, state: CombatState) -> int:
	if card == null:
		return 0
	var def: CardDef = card.get_def()
	if def == null:
		return card.get_effective_cost()
	var base: int = def.get_cost(card.upgrade_level)
	if base == STS.COST_UNPLAYABLE or def.unplayable:
		# 急救箱允许打出状态牌（0费消耗）；蓝蜡烛允许打出诅咒牌（0费扣1血消耗）
		if state != null:
			if def.type == STS.CardType.STATUS and state.has_relic("medical_kit"):
				return 0
			if def.type == STS.CardType.CURSE and state.has_relic("blue_candle"):
				return 0
		return STS.COST_UNPLAYABLE
	if base == STS.COST_X:
		return STS.COST_X
	if card.free_to_play_once:
		return 0
	if state != null and state.player != null:
		var p: PlayerCombatant = state.player
		if p.bullet_time_active:
			return 0
		if def.type == STS.CardType.SKILL and p.has_power("corruption"):
			return 0
		if def.type == STS.CardType.ATTACK and p.has_power("free_attack"):
			return 0

	var effective: int = card.get_effective_cost()
	if state != null and state.player != null:
		var p: PlayerCombatant = state.player
		if card.cost_override_turn == STS.COST_UNCHANGED and card.cost_override_combat == STS.COST_UNCHANGED:
			match def.id:
				"blood_for_blood":
					effective = maxi(0, effective - p.hp_loss_count_combat)
				"eviscerate":
					effective = maxi(0, effective - p.cards_discarded_this_turn)
				"masterful_stab":
					effective = maxi(0, effective + p.hp_loss_count_combat)
				"force_field":
					effective = maxi(0, effective - p.powers_played_this_combat)
	if state != null and is_instance_valid(state.runner_host):
		effective = state.runner_host.runner_cost(card, effective)
	return maxi(0, effective)


## 统计本场战斗牌组（抽/手/弃/暂存）中“打击”类卡牌数量（完美打击用）。
static func count_strikes_in_combat(state: CombatState) -> int:
	if state == null:
		return 0
	var count: int = 0
	for c: CardInstance in state.get_all_combat_cards():
		if is_strike_card(c):
			count += 1
	return count


static func is_strike_card(card: CardInstance) -> bool:
	if card == null:
		return false
	var def: CardDef = card.get_def()
	if def != null and def.has_tag("strike"):
		return true
	var cid: String = card.def_id.to_lower()
	return cid.find("strike") != -1


static func is_shiv_card(card: CardInstance) -> bool:
	if card == null:
		return false
	if card.def_id == "shiv":
		return true
	var def: CardDef = card.get_def()
	return def != null and def.has_tag("shiv")


## 1:1 玩家攻击伤害计算。
static func calculate_player_attack_damage(
	base_damage: int,
	card: CardInstance,
	state: CombatState,
	target: EnemyCombatant = null,
	str_mult: int = 1,
	vulnerability_override: float = 0.0,
	preview_vulnerable: bool = false
) -> int:
	var dmg: float = float(base_damage)
	if state == null or state.player == null:
		return maxi(0, int(floor(dmg)))

	var p: PlayerCombatant = state.player

	# 1. 施放者加算修正
	var strength: int = p.get_power("strength")
	dmg += float(strength * str_mult)
	dmg += float(p.get_power("vigor"))

	if card != null:
		if is_shiv_card(card):
			dmg += float(p.get_power("accuracy"))
		if state.has_relic("strike_dummy") and is_strike_card(card):
			dmg += 3.0
		var def: CardDef = card.get_def()
		if def != null and def.type == STS.CardType.ATTACK and state.has_relic("wrist_blade"):
			if get_live_card_cost(card, state) == 0:
				dmg += 4.0

	# 2. 施放者乘算修正
	if p.has_power("weak"):
		dmg *= 0.75
	if p.pen_nib_active or p.has_power("pen_nib"):
		dmg *= 2.0
	if p.has_power("double_damage"):
		dmg *= 2.0
	if p.stance == STS.StanceType.WRATH:
		dmg *= 2.0
	elif p.stance == STS.StanceType.DIVINITY:
		dmg *= 3.0

	# 3. 目标乘算修正
	if target != null:
		var slow_stacks: int = target.get_power("slow")
		if slow_stacks > 0:
			dmg *= (1.0 + 0.1 * float(slow_stacks))
		if target.has_power("vulnerable") or preview_vulnerable:
			var vuln_mult: float = 1.75 if state.has_relic("paper_phrog") else 1.5
			dmg *= maxf(vuln_mult, vulnerability_override)
		if target.has_power("flight"):
			dmg *= 0.5
		if target.has_power("intangible") and dmg > 1.0:
			dmg = 1.0

	return maxi(0, int(floor(dmg)))


## 1:1 敌人攻击伤害计算。
static func calculate_enemy_attack_damage(
	base_damage: int,
	enemy: EnemyCombatant,
	state: CombatState
) -> int:
	var dmg: float = float(base_damage)
	if enemy != null:
		dmg += float(enemy.get_power("strength"))
		if enemy.has_power("weak"):
			var weak_mult: float = (
				0.60 if (state != null and state.has_relic("paper_krane")) else 0.75
			)
			dmg *= weak_mult
		if state != null and state.player != null:
			if enemy.is_behind_player and state.player.has_power("surrounded"):
				dmg *= 1.5

	if state != null and state.player != null:
		var p: PlayerCombatant = state.player
		if p.has_power("vulnerable"):
			var vuln_mult: float = 1.25 if state.has_relic("odd_mushroom") else 1.5
			dmg *= vuln_mult
		if p.stance == STS.StanceType.WRATH:
			dmg *= 2.0
		if p.has_power("intangible") and dmg > 1.0:
			dmg = 1.0

	return maxi(0, int(floor(dmg)))


## 1:1 玩家格挡计算（能力/遗物/药水传 unmodified = true，不受敏捷、脆弱、no_block 影响）。
static func calculate_player_block(
	base_block: int,
	state: CombatState,
	unmodified: bool = false
) -> int:
	if unmodified or state == null or state.player == null:
		return maxi(0, base_block)
	var p: PlayerCombatant = state.player
	if p.has_power("no_block"):
		return 0
	var blk: float = float(base_block + p.get_power("dexterity"))
	if p.has_power("frail"):
		blk *= 0.75
	return maxi(0, int(floor(blk)))


## 1:1 结算最终伤害到目标实体（处理无实体、格挡吸收、破盾、鸟居、发条靴、钨合金棍、缓冲、无敌上限）。
static func apply_damage_to_entity(
	source: CombatEntity,
	target: CombatEntity,
	raw_damage: int,
	state: CombatState,
	is_attack: bool = true,
	is_hp_loss: bool = false,
	pierce_block: bool = false,
	block_bypass: int = 0
) -> Dictionary:
	var result: Dictionary = {
		"raw": raw_damage,
		"blocked": 0,
		"unblocked": 0,
		"hp_lost": 0,
		"block_broken": false,
		"buffer_blocked": false,
		"lethal": false,
		"mode_shift_triggered": false,
		"split_triggered": false,
	}
	if target == null or not target.is_alive():
		return result

	var dmg: int = maxi(0, raw_damage)
	if state != null and target is EnemyCombatant and (target as EnemyCombatant).core_exposed(state.turn_num):
		dmg *= 2

	# 非攻击 / 生命流失也受无实体压制至 1
	if target.has_power("intangible") and dmg > 1:
		dmg = 1

	var retaliation: int = 0
	if state != null and target.is_player and source is EnemyCombatant and is_attack and not is_hp_loss:
		var mimic: Dictionary = state.runner_states.get("r03", {})
		if not mimic.is_empty():
			dmg = maxi(0, dmg - int(mimic.get("next_attack_reduction", 0)))
			retaliation = int(mimic.get("next_retaliate", 0))
			mimic["next_attack_reduction"] = 0
			mimic["next_retaliate"] = 0
			if retaliation > 0:
				mimic["retaliated_this_turn"] = true

	var blocked: int = 0
	var unblocked: int = dmg
	var block_broken: bool = false

	if not is_hp_loss and not pierce_block and target.block > 0 and dmg > 0:
		var old_block: int = target.block
		blocked = mini(maxi(0, old_block - maxi(0, block_bypass)), dmg)
		target.block = maxi(0, old_block - blocked)
		unblocked = dmg - blocked
		if old_block > 0 and target.block == 0:
			block_broken = true

	# 鸟居（torii）：玩家受到 2..5 点未被格挡的攻击伤害 -> 降为 1
	if target.is_player and is_attack and not is_hp_loss and state != null:
		if state.has_relic("torii") and unblocked >= 2 and unblocked <= 5:
			unblocked = 1
			state.trigger_relic_fx("torii")

	# 发条靴（the_boot）：对敌人造成 1..4 点未被格挡的攻击伤害 -> 升为 5
	if not target.is_player and is_attack and not is_hp_loss and state != null:
		if (state.has_relic("the_boot") or state.has_relic("boot")) and unblocked >= 1 and unblocked <= 4:
			unblocked = 5
			state.trigger_relic_fx("the_boot")

	var hp_lost: int = unblocked

	# 钨合金棍（tungsten_rod）：玩家每次失去生命 -1
	if target.is_player and hp_lost > 0 and state != null and state.has_relic("tungsten_rod"):
		hp_lost = maxi(0, hp_lost - 1)
		state.trigger_relic_fx("tungsten_rod")

	# 缓冲（buffer）：完全抵消下一次生命流失
	if hp_lost > 0 and target.get_power("buffer") > 0:
		var remain_buf: int = target.get_power("buffer") - 1
		target.set_power_raw("buffer", remain_buf)
		if state != null:
			if remain_buf <= 0:
				state.emit_bus("power_removed", [target.entity_id, "buffer"])
			else:
				state.emit_bus("power_applied", [target.entity_id, "buffer", -1, remain_buf])
			state.emit_bus("floating_text_requested", [target.world_pos, "缓冲!", Color(0.48, 0.88, 1.0, 1.0), "block"])
		hp_lost = 0
		result["buffer_blocked"] = true

	# 腐化之心无敌单回合伤害上限（invincible）
	if not target.is_player and hp_lost > 0 and target.powers.has("invincible"):
		var cap_left: int = maxi(0, target.get_power("invincible"))
		hp_lost = mini(hp_lost, cap_left)
		var new_cap: int = maxi(0, cap_left - hp_lost)
		target.powers["invincible"] = new_cap # 保留为 0 以便 UI 显示与下回合重置
		if state != null:
			state.emit_bus("power_applied", [target.entity_id, "invincible", -hp_lost, new_cap])

	# 扣血与统计
	if hp_lost > 0:
		target.hp = maxi(0, target.hp - hp_lost)
		target.hp_lost_this_combat += hp_lost
		target.hp_lost_this_turn += hp_lost
		target.damage_taken_this_turn += hp_lost
		if is_attack:
			target.unblocked_hits_this_turn += 1
		if state != null:
			if target.is_player:
				state.took_hp_damage_this_combat = true
				state.total_damage_taken += hp_lost
				state.player.hp_loss_count_combat += 1
				state.player.hp_loss_count_turn += 1
				state.player.damaged_this_turn = true
				if source != null:
					state.last_damage_source_name = source.display_name
				if state.run != null:
					state.run.hp = target.hp
				state.emit_bus("hp_changed", [target.hp, target.max_hp, -hp_lost])
				if target.hp <= 0: state.try_revive_player()
			else:
				state.total_damage_dealt += hp_lost
				if hp_lost > state.max_single_hit:
					state.max_single_hit = hp_lost

	if block_broken and state != null:
		state.emit_bus("block_broken", [target.entity_id])
		state.emit_bus("sfx_requested", ["block_break", {}])

	# 多层护甲：受到未被格挡的攻击伤害时 -1
	if is_attack and not is_hp_loss and unblocked > 0 and hp_lost > 0 and target.get_power("plated_armor") > 0:
		var pa: int = target.get_power("plated_armor") - 1
		target.set_power_raw("plated_armor", pa)
		if pa == 0 and target is EnemyCombatant and (target as EnemyCombatant).enemy_id == "shelled_parasite":
			(target as EnemyCombatant).is_stunned = true
			if state != null: EnemyAI.set_intent(target as EnemyCombatant, state, "stunned")
		if state != null:
			if pa <= 0:
				state.emit_bus("power_removed", [target.entity_id, "plated_armor"])
			else:
				state.emit_bus("power_applied", [target.entity_id, "plated_armor", -1, pa])

	# 飞行（flight）：每次受到攻击命中层数 -1，归零击晕
	if not target.is_player and is_attack and not is_hp_loss and raw_damage > 0 and target.get_power("flight") > 0:
		var fl: int = target.get_power("flight") - 1
		target.set_power_raw("flight", fl)
		if state != null:
			if fl <= 0:
				state.emit_bus("power_removed", [target.entity_id, "flight"])
				var ec: EnemyCombatant = target as EnemyCombatant
				if ec != null:
					ec.is_stunned = true
					ec.current_intent = IntentData.from_dict({
						"type": STS.IntentType.STUN,
						"move_id": "stunned",
						"move_name_cn": "击晕",
					})
					state.emit_bus("enemy_intent_changed", [ec.index, ec.current_intent])
			else:
				state.emit_bus("power_applied", [target.entity_id, "flight", -1, fl])

	# 敌人特殊受击阈值检查（乐加维林惊醒、守护者模式切换、史莱姆分裂标记）
	if not target.is_player and target is EnemyCombatant:
		var ec: EnemyCombatant = target as EnemyCombatant
		if ec.is_asleep and hp_lost > 0:
			ec.is_asleep = false
			ec.phase = 1
			ec.is_stunned = true
			ec.remove_power_raw("metallicize")
			ec.current_intent = IntentData.from_dict({
				"type": STS.IntentType.STUN,
				"move_id": "stunned",
				"move_name_cn": "安全锁复位",
			})
			if state != null:
				state.emit_bus("power_removed", [ec.entity_id, "metallicize"])
				state.emit_bus("enemy_intent_changed", [ec.index, ec.current_intent])
		if ec.enemy_id == "the_guardian" and ec.phase == 1 and hp_lost > 0 and ec.hp > 0:
			ec.mode_shift_damage += hp_lost
			var left_ms: int = maxi(0, ec.mode_shift_threshold - ec.mode_shift_damage)
			ec.set_power_raw("mode_shift", left_ms)
			if ec.mode_shift_damage >= ec.mode_shift_threshold:
				result["mode_shift_triggered"] = true
				ec.phase = 2
				ec.mode_shift_damage = 0
				ec.mode_shift_threshold += 10
				ec.remove_power_raw("mode_shift")
				ec.block += 20
				if state != null:
					state.emit_bus("power_removed", [ec.entity_id, "mode_shift"])
					state.emit_bus("block_gained", [ec.entity_id, 20, ec.block])
					EnemyAI.set_intent(ec, state, "defensive_mode")
		if ec.should_trigger_split():
			ec.split_triggered = true
			result["split_triggered"] = true
			if state != null: EnemyAI.set_intent(ec, state, "split")

	var src_id: String = source.entity_id if source != null else "system"
	if state != null:
		state.emit_bus("damage_dealt", [src_id, target.entity_id, raw_damage, blocked, unblocked, is_hp_loss])
		if hp_lost > 0:
			state.emit_bus("floating_text_requested", [target.world_pos, "-%d" % hp_lost, Color(0.96, 0.30, 0.28, 1.0), "damage"])
		elif blocked > 0:
			state.emit_bus("floating_text_requested", [target.world_pos, "格挡 %d" % blocked, Color(0.35, 0.78, 0.98, 1.0), "block"])

	result["blocked"] = blocked
	result["unblocked"] = unblocked
	result["hp_lost"] = hp_lost
	result["block_broken"] = block_broken
	result["lethal"] = target.hp <= 0
	if retaliation > 0 and is_instance_valid(state.runner_host):
		state.runner_host.runner_retaliate(source, retaliation)
	return result


## 实时动态卡面预览：返回 damage / block / magic / magic2 / hits / cost / color_state / description_cn。
## color_state 值域：-1 红（降低），0 白（原值），1 绿（提高）。
static func preview_card_values(
	card: CardInstance,
	state: CombatState,
	target: EnemyCombatant = null,
	picks: Dictionary = {}
) -> Dictionary:
	if card == null:
		return {
			"damage": 0, "block": 0, "magic": 0, "magic2": 0, "hits": 1, "cost": 0,
			"color_state": {"damage": 0, "block": 0, "magic": 0, "magic2": 0},
			"description_cn": "",
		}
	var def: CardDef = card.get_def()
	if def == null:
		return {
			"damage": 0, "block": 0, "magic": 0, "magic2": 0, "hits": 1, "cost": card.get_effective_cost(),
			"color_state": {"damage": 0, "block": 0, "magic": 0, "magic2": 0},
			"description_cn": "",
		}

	var up: int = card.upgrade_level
	var base_d: int = def.get_damage(up)
	var base_b: int = def.get_block(up)
	var base_m: int = def.get_magic(up)
	var base_m2: int = def.get_magic2(up)
	var hits: int = def.get_hits(up)

	var dyn_d: int = base_d + card.combat_damage_bonus
	var dyn_b: int = base_b + card.combat_block_bonus
	var dyn_m: int = base_m + card.combat_magic_bonus
	var dyn_m2: int = base_m2
	var str_mult: int = 1
	var has_damage: bool = base_d > 0 or card.combat_damage_bonus != 0
	var has_block: bool = base_b > 0 or card.combat_block_bonus != 0

	if state != null and state.player != null:
		var p: PlayerCombatant = state.player
		match def.id:
			"body_slam":
				dyn_d = p.block
				has_damage = true
			"heavy_blade":
				str_mult = maxi(1, dyn_m)
			"perfected_strike":
				dyn_d = base_d + count_strikes_in_combat(state) * maxi(1, dyn_m)
				has_damage = true
			"claw":
				dyn_d = base_d + p.claw_bonus
				has_damage = true
			"ritual_dagger":
				dyn_d = maxi(base_d, card.misc_value) + card.combat_damage_bonus
				has_damage = true
			"genetic_algorithm":
				dyn_b = maxi(base_b, card.misc_value) + card.combat_block_bonus
				has_block = true
			"blizzard":
				dyn_d = p.frost_channeled_combat * maxi(1, dyn_m)
				has_damage = true
			"thunder_strike":
				hits = maxi(0, p.lightning_channeled_combat)
			"barrage":
				hits = p.orbs.size()
			"finisher":
				hits = p.attacks_played_this_turn
			"flechettes":
				var sk: int = 0
				for hc: CardInstance in state.hand:
					var hdef: CardDef = hc.get_def()
					if hdef != null and hdef.type == STS.CardType.SKILL:
						sk += 1
				hits = sk
			"mind_blast":
				dyn_d = state.draw_pile.size()
				has_damage = true
			"brilliance":
				dyn_d = base_d + p.total_mantra_gained
				has_damage = true
			"bowling_bash":
				hits = state.get_alive_enemies().size()
			"halt":
				if p.stance == STS.StanceType.WRATH:
					dyn_b = base_b + dyn_m
					has_block = true
			"spirit_shield":
				var others: int = maxi(0, state.hand.size() - (1 if state.hand.has(card) else 0))
				dyn_b = others * maxi(1, dyn_m)
				has_block = true
			"stack":
				dyn_b = state.discard_pile.size() + (3 if up > 0 else 0)
				has_block = true

		if has_damage:
			var thermal: bool = state.runner_host != null and state.runner_host.previews_thermal(card, target)
			dyn_d = calculate_player_attack_damage(dyn_d, card, state, target, str_mult, 0.0, thermal)
			if target != null and target.core_exposed(state.turn_num) and not target.has_power("intangible"):
				dyn_d *= 2
		if has_block:
			dyn_b = calculate_player_block(dyn_b, state, false)

	var runner_preview: Dictionary = {}
	if state != null and is_instance_valid(state.runner_host):
		runner_preview = state.runner_host.preview_runner_card(card, target, picks)
		dyn_d = int(runner_preview.get("damage", dyn_d))
		dyn_b = int(runner_preview.get("block", dyn_b))
		has_damage = has_damage or runner_preview.has("damage")
		has_block = has_block or runner_preview.has("block")
	var d_cmp: int = _cmp_state(dyn_d, base_d) if has_damage else 0
	var b_cmp: int = _cmp_state(dyn_b, base_b) if has_block else 0
	var m_cmp: int = _cmp_state(dyn_m, base_m)
	var m2_cmp: int = _cmp_state(dyn_m2, base_m2)

	var formatted: String = def.format_description(
		up,
		dyn_d if has_damage else base_d,
		dyn_b if has_block else base_b,
		dyn_m,
		dyn_m2,
		true
	)
	var live_cost: int = get_live_card_cost(card, state)

	var values: Dictionary = {
		"damage": dyn_d if has_damage else base_d,
		"block": dyn_b if has_block else base_b,
		"magic": dyn_m,
		"magic2": dyn_m2,
		"hits": hits,
		"cost": live_cost,
		"base_damage": base_d,
		"base_block": base_b,
		"base_magic": base_m,
		"base_magic2": base_m2,
		"color_state": {
			"damage": d_cmp,
			"block": b_cmp,
			"magic": m_cmp,
			"magic2": m2_cmp,
		},
		"description_cn": formatted,
	}

	values.merge(runner_preview, true)
	return values


static func _cmp_state(val: int, base_val: int) -> int:
	if val > base_val:
		return 1
	if val < base_val:
		return -1
	return 0
