extends "res://scripts/combat/runner_rules.gd"
## 四槽与弹量均只存在于本场战斗。待装位保存 ID，UI 对应的实例在同一场内稳定。

const Catalog := preload("res://scripts/data/runner_01_cards.gd")
const SKIP := "skip"
var _parts: Dictionary = {}
var _skill_block_at_start: int = 0

func initialize() -> void:
	var loadout: Dictionary = state.run.flags.get("runner_loadout", {}) if state.run != null else {}
	var ready: Dictionary = Catalog.DEFAULT_LOADOUT.duplicate()
	var installed: Dictionary = {}
	for slot: String in Catalog.SLOTS:
		var id: String = str(loadout.get(slot, ready[slot]))
		if Catalog.part_name(id) != "" and id.ends_with("_" + slot):
			ready[slot] = id
		installed[slot] = ""
	data.merge({
		"installed":installed, "ready":ready, "ammo":3, "capacity":4, "recoil":0,
		"powers":{}, "turn":{}, "drum_used":false, "picked_casing":false, "steady_next":false,
	}, true)
	_parts.clear()
	for slot: String in Catalog.SLOTS:
		for kit: int in range(1,6):
			_part_instance(Catalog.part_id(kit,slot))
	_part_instance("r01_01")

func start_turn() -> void:
	data.turn = {"guns":0}
	if state.turn_num > 1:
		_reload(2)

func end_turn() -> void:
	if _kit("stock") == 1 and state.player.attacks_played_this_turn == 0:
		data.recoil = 0
	if _kit("magazine") == 5 and data.ammo > 0:
		block(3)

func before_card(card: CardInstance) -> void:
	if card.get_def().type == STS.CardType.SKILL:
		_skill_block_at_start = state.player.block_gained_this_turn
	elif card.get_def().type == STS.CardType.ATTACK and not card.def_id.begins_with("r01_"):
		var target: EnemyCombatant = state.runner_target
		if _intent_attack(target) and not data.turn.get("attack_intent_hit",false):
			data.turn.attack_intent_hit = true
			if _kit("sight") == 3: power(target,"vulnerable",1)

func after_card(card: CardInstance) -> void:
	if card.get_def().type != STS.CardType.SKILL:
		return
	var turn: Dictionary = data.turn
	if state.player.block_gained_this_turn > _skill_block_at_start:
		turn.skill_block = true
		if _kit("stock") == 5 and card.get_def().has_tag("runner_v2"):
			_cool(1)
	if _kit("stock") == 3 and not turn.get("skill_played", false):
		_cool(2)
	turn.skill_played = true

func on_draw(_card: CardInstance, opening_draw: bool) -> void:
	if opening_draw or data.turn.get("extra_draw", false):
		return
	data.turn.extra_draw = true
	if _kit("magazine") == 3:
		_reload(1)

func _kit(slot: String) -> int:
	return str(data.installed.get(slot, "")).get_slice("_", 2).to_int()

func _reload(amount: int) -> void:
	data.ammo = clampi(int(data.ammo) + amount, 0, data.capacity)

func _cool(amount: int) -> void:
	data.recoil = maxi(0, int(data.recoil) - amount)

func _power_amount(key: String) -> int:
	return int(data.powers.get(key, 0))

func _add_power(key: String, amount: int) -> void:
	data.powers[key] = _power_amount(key) + amount

func _part_instance(id: String) -> CardInstance:
	if not _parts.has(id):
		_parts[id] = CardInstance.new(id)
	return _parts[id]

func ready_parts() -> Array[CardInstance]:
	var result: Array[CardInstance] = []
	for slot: String in Catalog.SLOTS:
		var id: String = data.ready.get(slot, "")
		if not id.is_empty():
			result.append(_part_instance(id))
	return result

func live_cost(card: CardInstance, normal_cost: int) -> int:
	if card.def_id.begins_with("r01_part_") and data.turn.get("discount", false):
		return maxi(0, normal_cost - 1)
	return normal_cost

func blocked_reason(card: CardInstance, _target: EnemyCombatant) -> String:
	if card.def_id.begins_with("r01_part_") and not data.ready.values().has(card.def_id):
		return "这件配件不在待装位"
	return ""

func _selected(picks: Dictionary, key: String) -> String:
	var values: Array = picks.get(key, [])
	return "" if values.is_empty() else str(values[0])

func _options(key: String, title: String, options: Array) -> Dictionary:
	return {"key":key, "title":title, "options":options, "min":1, "max":1}

## 真实流只在确认或明确跳过时进入此函数，预览统一用副本。
func _candidates(rng: SpireRng, random_sample: bool) -> Dictionary:
	var groups: Dictionary = {}
	for slot: String in Catalog.SLOTS:
		var ids: Array[String] = []
		for kit: int in range(1, 6):
			var id: String = Catalog.part_id(kit, slot)
			if id != data.installed[slot] and id != data.ready[slot]:
				ids.append(id)
		if random_sample:
			rng.shuffle_array(ids)
			ids.resize(mini(3, ids.size()))
		groups[slot] = ids
	return groups

func choice(card: CardInstance, _target: EnemyCombatant, picks: Dictionary) -> Dictionary:
	if card.def_id not in ["r01_04","r01_17","r01_20","r01_25"]:
		return {}
	var removing: bool = card.def_id == "r01_20"
	var optional: bool = card.def_id in ["r01_04","r01_17"]
	var slot: String = _selected(picks, "slot")
	if slot.is_empty():
		var slots: Array = []
		for key: String in Catalog.SLOTS:
			if not removing or data.installed[key] != "":
				var name_cn: String = Catalog.SLOT_NAMES[key]
				if removing:
					name_cn += " · " + Catalog.part_name(data.installed[key])
				slots.append({"id":key,"name_cn":name_cn})
		if slots.is_empty():
			return {}
		if optional:
			slots.append({"id":SKIP, "name_cn":"跳过并打出"})
		return _options("slot","选择退回待装位的配件" if removing else "选择调件槽位",slots)
	if slot == SKIP or removing or picks.has("part") or not Catalog.SLOTS.has(slot):
		return {}
	var options: Array = []
	var groups: Dictionary = _candidates(state.card_random_rng.copy(), optional)
	for id: String in groups[slot]:
		var part: CardInstance = _part_instance(id)
		options.append({"id":id, "card_id":id, "name_cn":Catalog.part_name(id), "description_cn":part.get_def().description_cn})
	if optional:
		options.append({"id":SKIP,"name_cn":"跳过并打出"})
	return _options("part", "挑一件%s放入待装位" % Catalog.SLOT_NAMES[slot], options)

func _refit(card: CardInstance, picks: Dictionary) -> void:
	var sampling: bool = card.def_id != "r01_25"
	var groups: Dictionary = _candidates(state.card_random_rng, sampling)
	var slot: String = _selected(picks, "slot")
	var id: String = _selected(picks, "part")
	if groups.has(slot) and groups[slot].has(id):
		data.ready[slot] = id

func _capacity(kit: int) -> int:
	match kit:
		1: return 1
		2: return 6
		3: return 5
	return 4

func _sync_capacity() -> void:
	data.capacity = _capacity(_kit("magazine"))
	_reload(0)

func _install(id: String) -> void:
	var slot: String = id.get_slice("_", 3)
	if data.ready.get(slot, "") != id:
		return
	var replacing: bool = data.installed[slot] != ""
	data.installed[slot] = id
	data.ready[slot] = ""
	data.turn.discount = false
	_sync_capacity()
	if slot == "magazine" and _kit(slot) == 2 and not data.drum_used:
		data.drum_used = true
		_reload(2)
	if not data.turn.get("installed", false):
		data.turn.installed = true
		if _power_amount("cuffs") > 0:
			block(_power_amount("cuffs"))
	if replacing and not data.turn.get("replaced", false):
		data.turn.replaced = true
		if _power_amount("workbench") > 0:
			draw(_power_amount("workbench"))
			_reload(_power_amount("workbench"))

func _return_installed(slot: String) -> void:
	if not Catalog.SLOTS.has(slot) or data.installed[slot] == "":
		return
	data.ready[slot] = data.installed[slot]
	data.installed[slot] = ""
	_sync_capacity()

func _intent_attack(target: EnemyCombatant) -> bool:
	return target != null and target.current_intent != null and target.current_intent.is_attack()

func _occupied(slots: Dictionary) -> int:
	return slots.size() - slots.values().count("")

func _skill_block(card: CardInstance) -> int:
	var amount: int = card.get_def().get_block(card.upgrade_level) + card.combat_block_bonus
	if card.def_id == "r01_15":
		amount += _occupied(data.installed)
	return amount

func _fetch_skill() -> void:
	if state.hand.size() >= STS.MAX_HAND_SIZE:
		return
	for from_deck: CardInstance in state.draw_pile:
		if from_deck.get_def().type == STS.CardType.SKILL:
			state.draw_pile.erase(from_deck)
			state.hand.append(from_deck)
			host.piles.emit_piles_changed(state)
			return

func resolve_card(card: CardInstance, target: EnemyCombatant, picks: Dictionary) -> void:
	if card.def_id.begins_with("r01_part_"):
		_install(card.def_id)
		return
	var def: CardDef = card.get_def()
	if def.type == STS.CardType.ATTACK:
		_shoot(card, target)
		return
	if def.get_block(card.upgrade_level) > 0:
		block(_skill_block(card), card)
	var magic: int = def.get_magic(card.upgrade_level) + card.combat_magic_bonus
	match card.def_id:
		"r01_02","r01_13":
			_cool(1)
		"r01_03":
			_reload(magic)
			draw(1)
		"r01_04","r01_17","r01_25":
			_refit(card, picks)
			if card.def_id == "r01_17":
				data.turn.discount = true
		"r01_08":
			if state.player.attacks_played_this_turn == 0: _reload(1)
		"r01_09":
			_reload(1)
			if not data.picked_casing:
				data.picked_casing = true
				draw(magic)
		"r01_10":
			data.steady_next = true
			draw(1)
			if card.upgrade_level > 0: _reload(1)
		"r01_16":
			for enemy: EnemyCombatant in state.formation():
				if _intent_attack(enemy):
					draw(1)
					break
		"r01_20":
			_return_installed(_selected(picks,"slot"))
			_reload(magic)
		"r01_21": _fetch_skill()
		"r01_22":
			_add_power("rain_draw",1)
			if card.upgrade_level > 0: _add_power("rain_ammo",1)
		"r01_23": _add_power("cuffs",magic)
		"r01_27": _add_power("distance",magic)
		"r01_28": _add_power("workbench",1)

## 结算与预览共用同一组开枪前条件；新装弹匣的预演可传入独立槽位与弹量。
func _shot(card: CardInstance, target: EnemyCombatant, slots: Dictionary, ammo: int, actual_play: bool = false) -> Dictionary:
	var def: CardDef = card.get_def()
	var recoil: int = data.recoil
	var calm: bool = recoil == 0
	var unstable: bool = recoil == 3
	var emergency: bool = ammo == 0
	var gun_number: int = int(data.turn.get("guns",0)) + 1
	var barrel: int = str(slots.barrel).get_slice("_",2).to_int()
	var stock: int = str(slots.stock).get_slice("_",2).to_int()
	var sight: int = str(slots.sight).get_slice("_",2).to_int()
	var magazine: int = str(slots.magazine).get_slice("_",2).to_int()
	var base: int = def.get_damage(card.upgrade_level) + card.combat_damage_bonus
	var hits: int = def.get_hits(card.upgrade_level)
	match def.id:
		"r01_07":
			if calm: base += 2
		"r01_18":
			if calm: base += 3
		"r01_19":
			if unstable: hits += 1
		"r01_24":
			if ammo == 1: base += 5
		"r01_30":
			base += _occupied(slots) * 3
	if emergency: base -= 2
	if unstable and not data.steady_next: base -= 2
	if barrel == 5: base -= 1
	var first: int = base
	if barrel == 1 and calm: first += 4
	if barrel == 2: first -= 1
	if magazine == 1 and not emergency: first += 4
	if gun_number == 1 and calm: first += _power_amount("distance")
	var segments: Array[int] = [maxi(1,first)]
	for i: int in range(1,hits):
		segments.append(maxi(1,base))

	var thermal: bool = sight == 3 and _intent_attack(target) and not data.turn.get("attack_intent_hit",false)
	var vulnerable: bool = target != null and (target.has_power("vulnerable") or (thermal and not target.has_power("artifact")))
	var multiplier: float = 0.0
	if sight == 1 and calm: multiplier = 1.75
	if sight == 4 and unstable: multiplier = 2.0
	var spread: int = 5 if vulnerable and sight == 2 else 3
	var splash: Dictionary = {}
	var others: Array[EnemyCombatant] = state.formation()
	others.erase(target)
	if barrel == 2:
		for enemy: EnemyCombatant in others:
			splash[enemy.index] = spread
	# 两影和扩散管能各命中一次；分开记段以正确处理格挡、无实体与打断。
	var side_target: EnemyCombatant = others.front() if def.id == "r01_14" and not others.is_empty() else null

	var recoil_after: int = 0 if unstable else mini(3, recoil + 1)
	if stock == 2 and gun_number == 1 and not unstable: recoil_after = recoil
	if def.id == "r01_06" and state.player.block > 0: recoil_after = maxi(0, recoil_after - 2)
	var ammo_after: int = maxi(0,ammo - 1)
	if def.id == "r01_12" and recoil >= 2: ammo_after += 1
	if magazine == 4 and gun_number == 2: ammo_after += 2
	var rain: bool = emergency and not data.turn.get("emergency",false)
	var draws: int = _power_amount("rain_draw") if rain else 0
	if rain: ammo_after += _power_amount("rain_ammo")
	var paid: int = state.runner_paid_cost if actual_play else -1
	var cheap: bool = (paid if paid >= 0 else DamageCalc.get_live_card_cost(card,state)) in [0,1]
	if barrel == 3 and cheap and not data.turn.get("cheap_gun",false): draws += 1
	var capacity: int = _capacity(magazine)
	var immediate_block: int = 0
	if barrel == 5: immediate_block += 3
	if sight == 5 and gun_number == 1 and _intent_attack(target): immediate_block += 4
	var card_block: int = 8 + card.combat_block_bonus if def.id == "r01_29" and data.turn.get("skill_block",false) else 0
	return {
		"segments":segments, "bypass":4 if barrel == 1 and calm else 0, "multiplier":multiplier,
		"thermal":thermal, "splash":splash, "side_target":side_target, "side_damage":spread,
		"thermal_damage":2 if barrel == 4 else 0, "self_loss":2 if unstable and barrel == 4 else 0,
		"ammo_after":mini(capacity,ammo_after), "capacity":capacity, "recoil_after":recoil_after,
		"magazine":magazine, "cheap":cheap, "gun_number":gun_number, "emergency":emergency, "unstable":unstable,
		"energy":1 if unstable and stock == 4 and not data.turn.get("unstable",false) else 0,
		"draws":draws, "block":immediate_block, "card_block":card_block,
	}

func _shoot(card: CardInstance, target: EnemyCombatant) -> void:
	if target == null: return
	var plan: Dictionary = _shot(card,target,data.installed,data.ammo,true)
	if plan.thermal: power(target,"vulnerable",1)
	data.steady_next = false
	data.turn.guns = plan.gun_number
	if _intent_attack(target): data.turn.attack_intent_hit = true
	if plan.cheap: data.turn.cheap_gun = true
	if plan.emergency: data.turn.emergency = true
	if plan.unstable: data.turn.unstable = true
	var opening_ammo: int = data.ammo
	data.ammo = maxi(0,opening_ammo - 1)
	for i: int in range(plan.segments.size()):
		if target.is_alive():
			hit(card,target,plan.segments[i],plan.bypass if i == 0 else 0,plan.multiplier)
		if i == 0:
			for index: int in plan.splash:
				var other: EnemyCombatant = state.get_enemy(index)
				if other != null and other.is_alive(): direct_hit(other,plan.splash[index])
	var side: EnemyCombatant = plan.side_target
	if side != null and side.is_alive(): direct_hit(side,plan.side_damage)
	if plan.thermal_damage > 0 and target.is_alive(): direct_hit(target,plan.thermal_damage)
	if target.is_alive() and card.def_id == "r01_11": power(target,"vulnerable",1)
	data.recoil = plan.recoil_after
	_reload(int(plan.ammo_after) - maxi(0,opening_ammo - 1))
	if plan.block > 0: block(plan.block)
	if plan.card_block > 0: block(plan.card_block,card)
	if plan.self_loss > 0: effect(card,target,[{"op":"lose_hp", "amount":plan.self_loss}])
	if plan.energy > 0: energy(plan.energy)
	if plan.draws > 0: draw(plan.draws)

func _project_direct(target: EnemyCombatant, damage: int) -> int:
	if target.has_power("intangible"): return mini(1,damage)
	if target.core_exposed(state.turn_num): return damage * 2
	return damage

func _project_shot(card: CardInstance, target: EnemyCombatant, slots: Dictionary, ammo: int) -> Dictionary:
	var plan: Dictionary = _shot(card,target,slots,ammo)
	var values: Array[int] = []
	var thermal_lands: bool = plan.thermal and target != null and not target.has_power("artifact")
	for base: int in plan.segments:
		var final: int = DamageCalc.calculate_player_attack_damage(base,card,state,target,1,plan.multiplier,thermal_lands)
		if target != null: final = _project_direct(target,final)
		values.append(final)
	var splash: Array[String] = []
	for index: int in plan.splash:
		var enemy: EnemyCombatant = state.get_enemy(index)
		splash.append("%s %d" % [enemy.display_name,_project_direct(enemy,plan.splash[index])])
	var side: EnemyCombatant = plan.side_target
	if side != null:
		splash.append("%s %d" % [side.display_name,_project_direct(side,plan.side_damage)])
	var label: String = "应急射击" if plan.emergency else "射击"
	if plan.unstable: label += " · 失稳"
	var report: String = "%s  %s" % [label," + ".join(values.map(func(v: int) -> String: return str(v)))]
	if plan.bypass > 0: report += "（首段忽略最多 %d 格挡）" % plan.bypass
	if plan.thermal_damage > 0:
		report += " + %d 直接伤害" % (_project_direct(target,plan.thermal_damage) if target != null else plan.thermal_damage)
	if not splash.is_empty(): report += "；波及 " + "、".join(splash)
	var bonus_block: int = plan.block
	if plan.card_block > 0: bonus_block += DamageCalc.calculate_player_block(plan.card_block,state)
	if bonus_block > 0: report += "；获得 %d 格挡" % bonus_block
	if plan.self_loss > 0: report += "；自身失去 %d 生命" % plan.self_loss
	if plan.draws > 0: report += "；抽 %d 张" % plan.draws
	if plan.energy > 0: report += "；获得 %d 能量" % plan.energy
	var ammo_after: int = plan.ammo_after
	if plan.draws > 0 and plan.magazine == 3 and not data.turn.get("extra_draw",false):
		if not state.player.has_power("no_draw") and (not state.draw_pile.is_empty() or not state.discard_pile.is_empty()):
			ammo_after = mini(plan.capacity,ammo_after + 1)
	report += "。弹量 %d→%d/%d，后坐 %d→%d。" % [ammo,ammo_after,plan.capacity,data.recoil,plan.recoil_after]
	return {"damage":values[0], "hits":values.size(), "segments":values, "splash":splash, "bypass":plan.bypass,
		"ammo_after":ammo_after, "recoil_after":plan.recoil_after, "description_cn":report}

func _compare_part(card: CardInstance, target: EnemyCombatant) -> Dictionary:
	var slot: String = card.def_id.get_slice("_",3)
	var slots: Dictionary = data.installed.duplicate()
	var old_name: String = Catalog.part_name(slots[slot]) if slots[slot] != "" else "空槽"
	slots[slot] = card.def_id
	var magazine: int = str(slots.magazine).get_slice("_",2).to_int()
	var cap: int = _capacity(magazine)
	var after_ammo: int = mini(cap,data.ammo)
	if slot == "magazine" and magazine == 2 and not data.drum_used:
		after_ammo = mini(cap,after_ammo + 2)
	if data.installed[slot] != "" and not data.turn.get("replaced",false):
		after_ammo = mini(cap,after_ammo + _power_amount("workbench"))
	var example: CardInstance = null
	for in_hand: CardInstance in state.hand:
		if in_hand.get_def().has_tag("runner_v2") and in_hand.get_def().attack_type == "firearm":
			example = in_hand
			break
	if example == null: example = _part_instance("r01_01")
	if target == null: target = state.get_first_alive_enemy()
	var old: Dictionary = _project_shot(example,target,data.installed,data.ammo)
	var next: Dictionary = _project_shot(example,target,slots,after_ammo)
	var details: String = "%s：%s → %s。弹量 %d/%d → %d/%d；当前后坐 %d。\n%s（%s）\n装前 %s\n装后 %s" % [
		Catalog.SLOT_NAMES[slot],old_name,card.get_def().name_cn,data.ammo,data.capacity,after_ammo,cap,data.recoil,
		example.get_display_name(),target.display_name if target != null else "主目标",old.description_cn,next.description_cn]
	return {"description_cn":card.get_def().description_cn + "\n" + details, "before":old, "after":next,
		"ammo_after":after_ammo, "recoil_after":data.recoil}

func preview(card: CardInstance, target: EnemyCombatant, picks: Dictionary = {}) -> Dictionary:
	if card.def_id.begins_with("r01_part_"): return _compare_part(card,target)
	if not card.def_id.begins_with("r01_"): return {}
	var def: CardDef = card.get_def()
	if def.type == STS.CardType.ATTACK:
		var details: Dictionary = _project_shot(card,target,data.installed,data.ammo)
		details.description_cn = def.format_description(card.upgrade_level) + "\n" + str(details.description_cn)
		return details
	var slot: String = _selected(picks,"slot")
	var id: String = _selected(picks,"part")
	var amount: int = DamageCalc.calculate_player_block(_skill_block(card),state) if def.base_block > 0 else 0
	var report: String = def.format_description(card.upgrade_level)
	if def.base_block > 0: report += " 预计获得 %d 格挡。" % amount
	if Catalog.SLOTS.has(slot) and Catalog.part_name(id) != "":
		report += " 待装%s：%s。" % [Catalog.SLOT_NAMES[slot],Catalog.part_name(id)]
	return {"block":amount, "description_cn":report}
