class_name OrbManager
extends RefCounted
## 1:1 故障机器人充能球系统（闪电/冰霜/黑暗/等离子，orbs[0] 为最右侧/最早生成、优先激发的槽位）。

const BASE_LIGHTNING_PASSIVE: int = 3
const BASE_LIGHTNING_EVOKE: int = 8
const BASE_FROST_PASSIVE: int = 2
const BASE_FROST_EVOKE: int = 5
const BASE_DARK_PASSIVE: int = 6
const BASE_DARK_INIT: int = 6
const BASE_PLASMA_PASSIVE: int = 1
const BASE_PLASMA_EVOKE: int = 2


static func parse_orb_type(val: Variant, rng: SpireRng = null) -> int:
	if val is int:
		return clampi(val as int, 0, 3)
	if val is String:
		match (val as String).strip_edges().to_lower():
			"lightning":
				return STS.OrbType.LIGHTNING
			"frost":
				return STS.OrbType.FROST
			"dark":
				return STS.OrbType.DARK
			"plasma":
				return STS.OrbType.PLASMA
			"random":
				if rng != null:
					return rng.randi_range(0, 3)
				return STS.OrbType.LIGHTNING
	return STS.OrbType.LIGHTNING


static func _make_orb(orb_type: int) -> Dictionary:
	match orb_type:
		STS.OrbType.LIGHTNING:
			return {"type": STS.OrbType.LIGHTNING, "passive": BASE_LIGHTNING_PASSIVE, "evoke": BASE_LIGHTNING_EVOKE}
		STS.OrbType.FROST:
			return {"type": STS.OrbType.FROST, "passive": BASE_FROST_PASSIVE, "evoke": BASE_FROST_EVOKE}
		STS.OrbType.DARK:
			return {"type": STS.OrbType.DARK, "passive": BASE_DARK_PASSIVE, "evoke": BASE_DARK_INIT}
		STS.OrbType.PLASMA:
			return {"type": STS.OrbType.PLASMA, "passive": BASE_PLASMA_PASSIVE, "evoke": BASE_PLASMA_EVOKE}
	return {"type": STS.OrbType.LIGHTNING, "passive": BASE_LIGHTNING_PASSIVE, "evoke": BASE_LIGHTNING_EVOKE}


func init_combat_orbs(state: CombatState, power_mgr: PowerManager) -> void:
	var p: PlayerCombatant = state.player
	p.orb_slots = STS.get_starting_orb_slots(p.character_class)
	if state.run != null and state.run.uses_runner_cards():
		p.orb_slots = 0
	p.orbs.clear()

	# 拥有棱镜或机器人开局充能遗物时若无槽位自动给至少 1 个（与原版一致）
	if p.orb_slots == 0 and (
		state.has_relic("prismatic_shard")
		or state.has_relic("cracked_core")
		or state.has_relic("frozen_core")
		or state.has_relic("nuclear_battery")
		or state.has_relic("symbiotic_virus")
		or state.has_relic("runic_capacitor")
		or state.has_relic("inserter")
	):
		p.orb_slots = 1 if not state.has_relic("runic_capacitor") else 0

	if state.has_relic("runic_capacitor"):
		p.orb_slots = mini(STS.MAX_ORB_SLOTS, p.orb_slots + 3)
		state.trigger_relic_fx("runic_capacitor")

	if state.has_relic("cracked_core"):
		state.trigger_relic_fx("cracked_core")
		channel_orb(STS.OrbType.LIGHTNING, state, power_mgr)
	if state.has_relic("symbiotic_virus"):
		state.trigger_relic_fx("symbiotic_virus")
		channel_orb(STS.OrbType.DARK, state, power_mgr)
	if state.has_relic("nuclear_battery"):
		state.trigger_relic_fx("nuclear_battery")
		channel_orb(STS.OrbType.PLASMA, state, power_mgr)

	emit_orbs_changed(state)


func get_orb_passive_value(orb: Dictionary, state: CombatState) -> int:
	var otype: int = int(orb.get("type", STS.OrbType.LIGHTNING))
	var base_v: int = int(orb.get("passive", 0))
	if otype == STS.OrbType.PLASMA:
		return base_v
	var focus: int = state.player.get_power("focus") if (state != null and state.player != null) else 0
	return maxi(0, base_v + focus)


func get_orb_evoke_value(orb: Dictionary, state: CombatState) -> int:
	var otype: int = int(orb.get("type", STS.OrbType.LIGHTNING))
	var base_v: int = int(orb.get("evoke", 0))
	if otype == STS.OrbType.PLASMA or otype == STS.OrbType.DARK:
		# 黑暗球累积值已在每回合被动增长时计入集中；等离子不受集中影响
		return maxi(0, base_v)
	var focus: int = state.player.get_power("focus") if (state != null and state.player != null) else 0
	return maxi(0, base_v + focus)


func channel_orb(orb_type: int, state: CombatState, power_mgr: PowerManager) -> bool:
	var p: PlayerCombatant = state.player
	if p.orb_slots <= 0:
		# 非故障机器人打出充能球牌时，若有槽位限制不生效（1:1 原版）
		state.emit_bus("floating_text_requested", [p.world_pos, "没有充能模块栏位", Color(0.85, 0.85, 0.9, 1.0), "info"])
		return false

	# 槽位已满：先激发最前（最右）一颗充能球
	if p.orbs.size() >= p.orb_slots:
		evoke_orb(state, power_mgr, 1, true, 0)

	var orb: Dictionary = _make_orb(orb_type)
	p.orbs.append(orb)
	var slot_idx: int = p.orbs.size() - 1

	p.orbs_channeled_this_turn += 1
	p.orbs_channeled_this_combat.append(orb_type)
	match orb_type:
		STS.OrbType.LIGHTNING:
			p.lightning_channeled_combat += 1
			state.emit_bus("sfx_requested", ["orb_lightning", {}])
		STS.OrbType.FROST:
			p.frost_channeled_combat += 1
			state.emit_bus("sfx_requested", ["orb_frost", {}])
		STS.OrbType.DARK:
			p.dark_channeled_combat += 1
			state.emit_bus("sfx_requested", ["orb_dark", {}])
		STS.OrbType.PLASMA:
			p.plasma_channeled_combat += 1
			state.emit_bus("sfx_requested", ["orb_plasma", {}])

	state.emit_bus("orb_channeled", [orb_type, slot_idx])
	emit_orbs_changed(state)
	return true


func evoke_orb(
	state: CombatState,
	power_mgr: PowerManager,
	times: int = 1,
	remove: bool = true,
	index: int = 0
) -> bool:
	var p: PlayerCombatant = state.player
	if p.orbs.is_empty() or times <= 0:
		return false
	var idx: int = clampi(index, 0, p.orbs.size() - 1)
	var orb: Dictionary = p.orbs[idx]
	var otype: int = int(orb.get("type", STS.OrbType.LIGHTNING))

	for _t: int in range(times):
		_trigger_orb_evoke(orb, state, power_mgr)
		state.emit_bus("orb_evoked", [otype, idx])
		state.emit_bus("sfx_requested", ["orb_evoke", {}])

	if remove and idx < p.orbs.size():
		p.orbs.remove_at(idx)
	emit_orbs_changed(state)
	return true


func evoke_all_orbs(state: CombatState, power_mgr: PowerManager) -> int:
	var count: int = state.player.orbs.size()
	while not state.player.orbs.is_empty():
		evoke_orb(state, power_mgr, 1, true, 0)
	return count


func remove_all_orbs(state: CombatState) -> int:
	var count: int = state.player.orbs.size()
	state.player.orbs.clear()
	emit_orbs_changed(state)
	return count


func add_orb_slot(amount: int, state: CombatState) -> void:
	if amount <= 0:
		return
	var p: PlayerCombatant = state.player
	p.orb_slots = mini(STS.MAX_ORB_SLOTS, p.orb_slots + amount)
	emit_orbs_changed(state)


func remove_orb_slot(amount: int, state: CombatState, power_mgr: PowerManager) -> void:
	if amount <= 0:
		return
	var p: PlayerCombatant = state.player
	for _i: int in range(amount):
		if p.orb_slots <= 0:
			break
		if p.orbs.size() >= p.orb_slots:
			evoke_orb(state, power_mgr, 1, true, 0)
		p.orb_slots = maxi(0, p.orb_slots - 1)
	emit_orbs_changed(state)


## 玩家回合开始时触发：等离子被动、Loop 额外触发最前球、镀金导线（等离子）、情感芯片。
func trigger_turn_start_passives(state: CombatState, power_mgr: PowerManager) -> void:
	var p: PlayerCombatant = state.player
	if p.orbs.is_empty():
		return

	# 等离子回合初被动
	for i: int in range(p.orbs.size()):
		var orb: Dictionary = p.orbs[i]
		if int(orb.get("type", -1)) == STS.OrbType.PLASMA:
			_trigger_orb_passive(orb, state, power_mgr)
			if i == 0 and state.has_relic("gold_plated_cables"):
				state.trigger_relic_fx("gold_plated_cables")
				_trigger_orb_passive(orb, state, power_mgr)

	# 循环（loop）：回合初额外触发最前（orbs[0]）充能球被动 N 次
	var loop_cnt: int = p.get_power("loop")
	if loop_cnt > 0 and not p.orbs.is_empty():
		for _i: int in range(loop_cnt):
			_trigger_orb_passive(p.orbs[0], state, power_mgr)

	# 情感芯片（emotion_chip）：上回合受过生命伤害时触发所有充能球被动
	if p.damaged_last_turn and state.has_relic("emotion_chip"):
		state.trigger_relic_fx("emotion_chip")
		impulse_all_orbs(state, power_mgr)

	emit_orbs_changed(state)


## 玩家回合结束时触发：闪电/冰霜/黑暗被动、镀金导线额外触发、冰冻核心。
func trigger_turn_end_passives(state: CombatState, power_mgr: PowerManager) -> void:
	var p: PlayerCombatant = state.player
	for i: int in range(p.orbs.size()):
		var orb: Dictionary = p.orbs[i]
		var otype: int = int(orb.get("type", -1))
		if otype == STS.OrbType.PLASMA:
			continue
		_trigger_orb_passive(orb, state, power_mgr)
		if i == 0 and state.has_relic("gold_plated_cables"):
			state.trigger_relic_fx("gold_plated_cables")
			_trigger_orb_passive(orb, state, power_mgr)

	# 冰冻核心（frozen_core）：回合结束若有空槽位，生成 1 冰霜
	if state.has_relic("frozen_core") and p.orbs.size() < p.orb_slots:
		state.trigger_relic_fx("frozen_core")
		channel_orb(STS.OrbType.FROST, state, power_mgr)

	emit_orbs_changed(state)


func impulse_all_orbs(state: CombatState, power_mgr: PowerManager) -> void:
	for orb: Dictionary in state.player.orbs:
		_trigger_orb_passive(orb, state, power_mgr)
	emit_orbs_changed(state)


func _trigger_orb_passive(orb: Dictionary, state: CombatState, power_mgr: PowerManager) -> void:
	var otype: int = int(orb.get("type", STS.OrbType.LIGHTNING))
	var val: int = get_orb_passive_value(orb, state)
	match otype:
		STS.OrbType.LIGHTNING:
			_deal_lightning_damage(val, state, power_mgr)
		STS.OrbType.FROST:
			if val > 0:
				power_mgr.gain_block(state.player, val, state, true)
		STS.OrbType.DARK:
			orb["evoke"] = int(orb.get("evoke", BASE_DARK_INIT)) + val
		STS.OrbType.PLASMA:
			if val > 0:
				state.player.energy += val
				state.emit_bus("energy_changed", [state.player.energy, state.player.max_energy])


func _trigger_orb_evoke(orb: Dictionary, state: CombatState, power_mgr: PowerManager) -> void:
	var otype: int = int(orb.get("type", STS.OrbType.LIGHTNING))
	var val: int = get_orb_evoke_value(orb, state)
	match otype:
		STS.OrbType.LIGHTNING:
			_deal_lightning_damage(val, state, power_mgr)
		STS.OrbType.FROST:
			if val > 0:
				power_mgr.gain_block(state.player, val, state, true)
		STS.OrbType.DARK:
			var target: EnemyCombatant = state.get_lowest_hp_enemy()
			if target != null:
				var dmg: int = _apply_lock_on(val, target)
				var res: Dictionary = DamageCalc.apply_damage_to_entity(state.player, target, dmg, state, false, false, false)
				if bool(res.get("lethal", false)):
					power_mgr.on_enemy_died(target, state)
		STS.OrbType.PLASMA:
			if val > 0:
				state.player.energy += val
				state.emit_bus("energy_changed", [state.player.energy, state.player.max_energy])


func _deal_lightning_damage(base_val: int, state: CombatState, power_mgr: PowerManager) -> void:
	if state.player.has_power("electrodynamics"):
		for e: EnemyCombatant in state.get_alive_enemies():
			var dmg: int = _apply_lock_on(base_val, e)
			var res: Dictionary = DamageCalc.apply_damage_to_entity(state.player, e, dmg, state, false, false, false)
			if bool(res.get("lethal", false)):
				power_mgr.on_enemy_died(e, state)
	else:
		var target: EnemyCombatant = state.get_random_alive_enemy()
		if target != null:
			var dmg: int = _apply_lock_on(base_val, target)
			var res: Dictionary = DamageCalc.apply_damage_to_entity(state.player, target, dmg, state, false, false, false)
			if bool(res.get("lethal", false)):
				power_mgr.on_enemy_died(target, state)


static func _apply_lock_on(val: int, target: EnemyCombatant) -> int:
	if target != null and target.has_power("lock_on"):
		return int(floor(float(val) * 1.5))
	return val


func get_unique_orb_types_count(state: CombatState) -> int:
	var seen: Dictionary = {}
	for orb: Dictionary in state.player.orbs:
		seen[int(orb.get("type", 0))] = true
	return seen.size()


func get_display_orbs(state: CombatState) -> Array:
	var out: Array = []
	for orb: Dictionary in state.player.orbs:
		var otype: int = int(orb.get("type", STS.OrbType.LIGHTNING))
		out.append({
			"type": otype,
			"name_cn": STS.get_orb_name_cn(otype),
			"passive": get_orb_passive_value(orb, state),
			"evoke": get_orb_evoke_value(orb, state),
		})
	return out


func emit_orbs_changed(state: CombatState) -> void:
	state.emit_bus("orbs_changed", [get_display_orbs(state), state.player.orb_slots])
