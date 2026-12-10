class_name StanceManager
extends RefCounted
## 1:1 观者姿态（无/平静/愤怒/神格）与真言系统。


static func parse_stance(val: Variant) -> int:
	if val is int:
		return clampi(val as int, 0, 3)
	if val is String:
		match (val as String).strip_edges().to_lower():
			"none", "neutral", "exit":
				return STS.StanceType.NONE
			"calm":
				return STS.StanceType.CALM
			"wrath":
				return STS.StanceType.WRATH
			"divinity":
				return STS.StanceType.DIVINITY
	return STS.StanceType.NONE


func on_combat_start(state: CombatState, pile_mgr: PileManager, power_mgr: PowerManager) -> void:
	if state.has_relic("teardrop_locket"):
		state.trigger_relic_fx("teardrop_locket")
		change_stance(STS.StanceType.CALM, state, pile_mgr, power_mgr)


func on_player_turn_start(state: CombatState, pile_mgr: PileManager, power_mgr: PowerManager) -> void:
	# 神格在下回合开始时自动退出
	if state.player.stance == STS.StanceType.DIVINITY:
		change_stance(STS.StanceType.NONE, state, pile_mgr, power_mgr)
	# 达玛鲁（damaru）：每回合开始获得 1 点真言
	if state.has_relic("damaru"):
		state.trigger_relic_fx("damaru")
		gain_mantra(1, state, pile_mgr, power_mgr)


func change_stance(
	new_stance: int,
	state: CombatState,
	pile_mgr: PileManager,
	power_mgr: PowerManager,
	action_mgr: ActionManager = null
) -> bool:
	var p: PlayerCombatant = state.player
	var old_stance: int = p.stance
	if old_stance == new_stance:
		return false

	p.stance = new_stance
	p.stances_entered_this_turn += 1

	# 退出平静：+2 能量（紫莲花额外 +1 -> 共 +3）
	if old_stance == STS.StanceType.CALM:
		var exit_e: int = 3 if state.has_relic("violet_lotus") else 2
		if exit_e == 3:
			state.trigger_relic_fx("violet_lotus")
		p.energy += exit_e
		state.emit_bus("energy_changed", [p.energy, p.max_energy])

	# 进入神格：+3 能量
	if new_stance == STS.StanceType.DIVINITY:
		p.energy += 3
		state.emit_bus("energy_changed", [p.energy, p.max_energy])

	# 音效
	match new_stance:
		STS.StanceType.CALM:
			state.emit_bus("sfx_requested", ["stance_calm", {}])
		STS.StanceType.WRATH:
			state.emit_bus("sfx_requested", ["stance_wrath", {}])
		STS.StanceType.DIVINITY:
			state.emit_bus("sfx_requested", ["stance_divinity", {}])

	# 心灵堡垒（mental_fortress）：每次切换姿态获得格挡
	if p.has_power("mental_fortress"):
		power_mgr.gain_block(p, p.get_power("mental_fortress"), state, true)

	# 疾风连击（flurry_of_blows）：每次切换姿态从弃牌堆自动回手
	if pile_mgr != null:
		pile_mgr.return_named_cards_from_discard("flurry_of_blows", state)

	# 冲刺（rushdown）：进入愤怒时抽牌
	if new_stance == STS.StanceType.WRATH and p.has_power("rushdown") and pile_mgr != null:
		var r_draw: int = p.get_power("rushdown")
		if action_mgr != null:
			action_mgr.add_to_bottom(func() -> void:
				pile_mgr.draw_cards(r_draw, state, power_mgr, action_mgr)
			, "rushdown_draw")
		else:
			pile_mgr.draw_cards(r_draw, state, power_mgr, null)

	state.emit_bus("stance_changed", [old_stance, new_stance])
	return true


func gain_mantra(
	amount: int,
	state: CombatState,
	pile_mgr: PileManager,
	power_mgr: PowerManager,
	action_mgr: ActionManager = null
) -> void:
	if amount <= 0 or state == null:
		return
	var p: PlayerCombatant = state.player
	p.mantra += amount
	p.total_mantra_gained += amount
	while p.mantra >= STS.MANTRA_DIVINITY_THRESHOLD:
		p.mantra -= STS.MANTRA_DIVINITY_THRESHOLD
		change_stance(STS.StanceType.DIVINITY, state, pile_mgr, power_mgr, action_mgr)
	state.emit_bus("mantra_changed", [p.mantra])
