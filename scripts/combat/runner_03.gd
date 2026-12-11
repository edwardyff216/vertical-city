extends "res://scripts/combat/runner_rules.gd"

const Catalog = preload("res://scripts/data/runner_03_cards.gd")
const Elements03 = preload("res://scripts/combat/element_rules.gd")
const Dialogue = preload("res://scripts/combat/dialogue_encounter.gd")
const SHAPES := {
	"r03_01":"blade", "r03_02":"door", "r03_03":"beast", "r03_06":"door",
	"r03_07":"beast", "r03_10":"beast", "r03_12":"blade", "r03_14":"door",
	"r03_15":"body", "r03_18":"blade", "r03_19":"beast", "r03_24":"beast",
	"r03_25":"door", "r03_28":"blade",
}
const FORM_NAMES := {"body":"本体","blade":"刃","door":"门","beast":"兽"}
const STEALS := ["r03_04","r03_17","r03_30"]


func initialize() -> void:
	if data.has("form"):
		return
	data.form = "body"
	data.form_name = "本体"
	data.album = {}
	start_turn()


func start_turn() -> void:
	data.visited = {}
	data.changed_form = false
	data.left_door = false
	data.played_sample = false
	data.previous_sample = false
	data.completed_shapes = false
	data.next_retaliate = 0
	data.retaliated_this_turn = false
	data.next_attack_reduction = 0
	data.sample_discount = 0
	# 满手溢出的生成牌也必须到期；通用回合末手牌清理只处理手牌。
	for card: CardInstance in state.get_all_combat_cards() + state.exhaust_pile:
		if _is_sample(card):
			card.sample_discount_turn = 0


func _new_form_reward(next: String) -> bool:
	return data.form != next and next in ["blade","door","beast"] and not data.visited.has(next)


func _transform(next: String, title: String) -> void:
	if data.form == next:
		return
	var reward: bool = _new_form_reward(next)
	var leaving_door: bool = data.form == "door"
	data.form = next
	data.form_name = title
	data.changed_form = true
	if leaving_door:
		if not data.left_door and int(data.get("door_power", 0)) > 0:
			block(data.door_power)
		data.left_door = true
	if reward:
		data.visited[next] = true
		match next:
			"door": block(3)
			"beast": draw(1)
		_award_three_forms()


func _award_three_forms() -> void:
	var copies: int = int(data.get("three_forms_power", 0))
	if data.visited.size() < 3 or data.completed_shapes or copies <= 0:
		return
	data.completed_shapes = true
	energy(copies)
	draw(2 * copies)


func _intent_template(intent: IntentData) -> String:
	if intent == null or intent.type in [STS.IntentType.UNKNOWN, STS.IntentType.ESCAPE]:
		return "curtain"
	for op: Dictionary in intent.effects:
		if op.get("op") in ["spawn_minion", "escape"] or str(op.get("handler","")).begins_with("summon"):
			return "curtain"
	match intent.type:
		STS.IntentType.ATTACK, STS.IntentType.ATTACK_BUFF:
			return "multi" if intent.hits > 1 or intent.is_multi_hit else "attack"
		STS.IntentType.ATTACK_DEBUFF: return "weak_attack"
		STS.IntentType.ATTACK_DEFEND: return "guarded_attack"
		STS.IntentType.DEFEND, STS.IntentType.DEFEND_BUFF, STS.IntentType.DEFEND_DEBUFF: return "guard"
		STS.IntentType.BUFF: return "buff"
		STS.IntentType.DEBUFF, STS.IntentType.STRONG_DEBUFF: return "debuff"
	for op: Dictionary in intent.effects:
		if op.get("op") == "heal":
			return "buff"
	return "curtain"


## 只读取敌人的公开信息；预览不构造 CardInstance、不移动随机流。
func sample_for_enemy(target: EnemyCombatant) -> Dictionary:
	if target == null or not target.is_alive():
		return {}
	var intent: IntentData = null if state.has_relic("runic_dome") else Elements03.effective_intent(target)
	var has_public_move: bool = intent != null and intent.type != STS.IntentType.UNKNOWN
	var move_id: String = intent.move_id if has_public_move else ""
	var move_name: String = intent.move_name_cn if has_public_move else ""
	var key: String = _intent_template(intent)
	var form_name: String = target.display_name + "墨影"
	var signature: bool = Catalog.SIGNATURES.has(target.enemy_id)
	if signature:
		var entry: Array = Catalog.SIGNATURES[target.enemy_id]
		key = entry[0]
		form_name = entry[1]
	elif move_name.is_empty():
		key = "curtain"
	var id: String = Catalog.SAMPLE_PREFIX + key
	var def: CardDef = state.get_data_registry().get_card(id)
	if def == null:
		return {}
	var title: String = def.name_cn if signature or key == "curtain" else "仿·" + move_name
	return {"card_id":id, "name_cn":title, "cost":def.cost, "description_cn":def.format_description(),
		"form_name":form_name, "source_id":target.entity_id, "source_name":target.display_name,
		"enemy_id":target.enemy_id, "move_id":move_id, "move_name_cn":move_name}


func _generate(discount: int = 0, turn_only: bool = false) -> void:
	if data.album.is_empty():
		return
	var sample: Dictionary = data.album
	var mods := {"sample_snapshot":sample}
	var base_cost: int = int(sample.cost)
	if discount > 0 and not turn_only:
		base_cost = maxi(0, base_cost - discount)
		mods.cost_override_combat = base_cost
	if discount > 0 and turn_only:
		mods.sample_discount_turn = discount
	host.piles.create_card_in_pile(sample.card_id, STS.CardPile.HAND, state, false, "random", mods)


func _steal(card: CardInstance, target: EnemyCombatant) -> void:
	var sample: Dictionary = sample_for_enemy(target)
	if sample.is_empty():
		return
	var changed_source: bool = not data.album.is_empty() and data.album.source_id != sample.source_id
	_transform("enemy:" + str(sample.source_id), sample.form_name)
	data.album = sample
	var alias: String = Dialogue.patrol_alias(state.run, target.enemy_id)
	var display_form: String = str(sample.form_name) if alias.is_empty() else alias + "墨影"
	state.log_event("吞相 · %s，学得《%s》" % [display_form, sample.name_cn])
	state.emit_bus("floating_text_requested", [state.player.world_pos, "%s · %s" % [display_form, sample.name_cn], Color("#d9381e"), "skill"])
	if card.def_id == "r03_30":
		_generate(1, true)
		_generate(1, true)
	else:
		_generate()
	if card.def_id == "r03_17" and changed_source:
		block(_card_block(card), card)


func _is_sample(card: CardInstance) -> bool:
	return card != null and card.def_id.begins_with(Catalog.SAMPLE_PREFIX)


func _candidate_cards(card: CardInstance) -> Array[CardInstance]:
	var result: Array[CardInstance] = []
	var pile: Array[CardInstance] = state.discard_pile if card.def_id == "r03_sample_f05" else state.hand
	for candidate: CardInstance in pile:
		if candidate == card:
			continue
		var allowed: bool = false
		match card.def_id:
			"r03_11":
				var def: CardDef = candidate.get_def()
				allowed = def != null and def.type in [STS.CardType.ATTACK, STS.CardType.SKILL, STS.CardType.POWER] and not _is_sample(candidate)
			"r03_22", "r03_28":
				allowed = _is_sample(candidate)
			"r03_sample_f05":
				allowed = candidate.master_uid > 0 and not _is_sample(candidate)
			"r03_sample_f09":
				allowed = candidate.get_def() != null and candidate.get_def().type == STS.CardType.STATUS
		if allowed:
			result.append(candidate)
	return result


func blocked_reason(card: CardInstance, _target: EnemyCombatant) -> String:
	if card.def_id == "r03_20" and data.album.is_empty():
		return "相册为空"
	if card.def_id == "r03_22" and _candidate_cards(card).is_empty():
		return "手中没有可消耗的敌技"
	return ""


func choice(card: CardInstance, _target: EnemyCombatant, picks: Dictionary) -> Dictionary:
	if picks.has("card_uid"):
		return {}
	var titles := {"r03_11":"选择本回合保留的牌","r03_22":"选择要消耗的敌技","r03_28":"选择要消耗的敌技",
		"r03_sample_f05":"选择要倒回牌堆顶的牌","r03_sample_f09":"可选择一张状态牌消耗"}
	if not titles.has(card.def_id):
		return {}
	var options: Array[Dictionary] = []
	for candidate: CardInstance in _candidate_cards(card):
		options.append({"id":str(candidate.uid), "name_cn":candidate.get_display_name()})
	if options.is_empty():
		return {}
	return {"key":"card_uid","title":titles[card.def_id],"options":options,
		"min":0 if card.def_id == "r03_sample_f09" else 1,"max":1}


func _chosen(card: CardInstance, picks: Dictionary) -> CardInstance:
	var ids: Array = picks.get("card_uid", [])
	if ids.is_empty():
		return null
	for candidate: CardInstance in _candidate_cards(card):
		if str(candidate.uid) == str(ids[0]):
			return candidate
	return null


func _exhaust_selected(card: CardInstance) -> bool:
	if card == null or not state.hand.has(card):
		return false
	return host.piles.exhaust_card(card, state, host.powers, STS.CardPile.HAND, false, host.actions)


func _card_block(card: CardInstance) -> int:
	return card.get_def().get_block(card.upgrade_level) + card.combat_block_bonus


func _attack_base(card: CardInstance, target: EnemyCombatant, has_sacrifice: bool) -> int:
	var amount: int = card.get_def().get_damage(card.upgrade_level) + card.combat_damage_bonus
	if SHAPES.get(card.def_id, "") == "blade" and _new_form_reward("blade"):
		amount += 2
	match card.def_id:
		"r03_16":
			if target != null and data.album.get("source_id", "") == target.entity_id:
				amount += 3
		"r03_18":
			if data.form == "door":
				amount += 5
		"r03_28":
			if has_sacrifice:
				amount += 7
		"r03_sample_f01":
			if target != null and target.block > 0:
				amount += 4
	return amount


func _card_hits(card: CardInstance, target: EnemyCombatant, amount: int, bypass: int = 0) -> int:
	var hp_lost: int = 0
	for index: int in card.get_def().get_hits(card.upgrade_level):
		if target == null or not target.is_alive():
			break
		hp_lost += hit(card, target, amount, bypass)
	return hp_lost


func _redraw_then_discard(card: CardInstance, bonus: int) -> void:
	draw(1)
	if state.hand.is_empty():
		return
	host.cards._request_choice("discard", "选择弃置的牌", state.hand.duplicate(), 1, 1, false, false, state, host.actions,
		func(selected: Array) -> void:
			if not selected.is_empty() and state.hand.has(selected[0]):
				var discarded: CardInstance = selected[0]
				host.piles.discard_card(discarded, state, host.powers, true, STS.CardPile.HAND, host.actions)
				if _is_sample(discarded):
					block(bonus, card))


func resolve_card(card: CardInstance, target: EnemyCombatant, picks: Dictionary) -> void:
	var def: CardDef = card.get_def()
	var selected: CardInstance = _chosen(card, picks)
	var amount: int = _attack_base(card, target, selected != null)
	var shield: int = _card_block(card)
	var magic: int = def.get_magic(card.upgrade_level) + card.combat_magic_bonus
	var was_door: bool = data.form == "door"
	if SHAPES.has(card.def_id):
		var next: String = SHAPES[card.def_id]
		_transform(next, FORM_NAMES[next])
	match card.def_id:
		"r03_01", "r03_03", "r03_10", "r03_12", "r03_16", "r03_18", "r03_19":
			_card_hits(card, target, amount)
		"r03_02": block(shield, card)
		"r03_04", "r03_17", "r03_30": _steal(card, target)
		"r03_05":
			_card_hits(card, target, amount)
			if data.changed_form and target != null and target.is_alive():
				hit(card, target, 2)
		"r03_06": block(shield + (3 if was_door else 0), card)
		"r03_07":
			var vulnerable: bool = target != null and target.has_power("vulnerable")
			_card_hits(card, target, amount)
			if vulnerable:
				draw(1)
		"r03_08":
			_card_hits(card, target, amount)
			if was_door:
				block(4, card)
		"r03_09": _redraw_then_discard(card, magic)
		"r03_11":
			block(shield, card)
			if selected != null:
				selected.retain_this_turn = true
		"r03_13":
			if data.album.is_empty():
				draw(magic)
			else:
				_generate()
				if card.is_upgraded():
					block(3, card)
		"r03_14":
			block(shield, card)
			if not data.get("retaliated_this_turn", false):
				data.next_retaliate = 4
		"r03_15": draw(magic)
		"r03_20": _generate(1)
		"r03_21": data.door_power = int(data.get("door_power", 0)) + magic
		"r03_22":
			if _exhaust_selected(selected):
				draw(magic)
		"r03_23":
			_card_hits(card, target, amount)
			if data.previous_sample and target != null and target.is_alive():
				hit(card, target, 5)
		"r03_24":
			for enemy: EnemyCombatant in state.formation():
				_card_hits(card, enemy, amount)
		"r03_25":
			block(shield, card)
			data.next_attack_reduction = 3
		"r03_26": data.sample_power = int(data.get("sample_power", 0)) + magic
		"r03_27":
			data.three_forms_power = int(data.get("three_forms_power", 0)) + 1
			_award_three_forms()
		"r03_28":
			_exhaust_selected(selected)
			_card_hits(card, target, amount)
		"r03_29":
			_generate()
			for held: CardInstance in state.hand:
				if _is_sample(held):
					held.sample_discount_turn += 1
			data.sample_discount += 1
		_:
			if _is_sample(card):
				_resolve_sample(card, target, selected, amount, shield)


func _resolve_sample(card: CardInstance, target: EnemyCombatant, selected: CardInstance, amount: int, shield: int) -> void:
	var intends_attack: bool = target != null and target.current_intent != null and target.current_intent.is_attack()
	var hp_lost: int = 0
	if card.get_def().type == STS.CardType.ATTACK:
		hp_lost = _card_hits(card, target, amount, 5 if card.def_id == "r03_sample_f10" else 0)
	match card.def_id:
		"r03_sample_f02":
			if intends_attack:
				block(4, card)
		"r03_sample_f03":
			if target != null and target.is_alive():
				power(target, "vulnerable", 1)
		"r03_sample_f04":
			for other: EnemyCombatant in state.formation():
				if other != target:
					direct_hit(other, 4)
					break
		"r03_sample_f05":
			if selected != null and state.discard_pile.has(selected):
				state.discard_pile.erase(selected)
				host.piles.insert_into_draw(selected, state, "top")
			draw(1)
		"r03_sample_f06":
			block(shield + (3 if state.player.has_power("weak") else 0), card)
		"r03_sample_f07":
			if hp_lost > 0:
				block(5, card)
		"r03_sample_f09":
			block(shield, card)
			if _exhaust_selected(selected):
				draw(2)
		"r03_sample_f11":
			block(shield, card)
			energy(1)
		"r03_sample_f12", "r03_sample_weak_attack":
			if target != null and target.is_alive():
				power(target, "weak", 2 if card.def_id == "r03_sample_f12" else 1)
		"r03_sample_guard", "r03_sample_guarded_attack": block(shield, card)
		"r03_sample_buff", "r03_sample_curtain":
			block(shield, card)
			draw(1)
		"r03_sample_debuff":
			if target != null and target.is_alive():
				power(target, "weak", 1)
				power(target, "vulnerable", 1)


func after_card(card: CardInstance) -> void:
	data.previous_sample = _is_sample(card)
	if not data.previous_sample or data.played_sample:
		return
	data.played_sample = true
	var amount: int = int(data.get("sample_power", 0))
	if amount > 0:
		block(amount)
		var name_cn: String = str(card.sample_snapshot.get("form_name", "墨影"))
		state.emit_bus("floating_text_requested", [state.player.world_pos, name_cn, Color("#d9381e"), "block"])


func _display_damage(card: CardInstance, target: EnemyCombatant, amount: int) -> int:
	var result: int = DamageCalc.calculate_player_attack_damage(amount, card, state, target)
	if target != null and target.core_exposed(state.turn_num) and not target.has_power("intangible"):
		result *= 2
	return result


func _preview_guard(card: CardInstance, target: EnemyCombatant, first_damage: int) -> int:
	var shield: int = _card_block(card)
	var form_bonus: int = 0
	var next: String = SHAPES.get(card.def_id, data.form)
	if card.def_id in STEALS and target != null:
		next = "enemy:" + target.entity_id
	if next == "door" and _new_form_reward(next):
		form_bonus += 3
	if data.form == "door" and next != "door" and not data.left_door:
		form_bonus += int(data.get("door_power", 0))
	match card.def_id:
		"r03_06": shield += 3 if data.form == "door" else 0
		"r03_08": shield += 4 if data.form == "door" else 0
		"r03_13": shield += 3 if card.is_upgraded() and not data.album.is_empty() else 0
		"r03_17":
			if target == null or data.album.is_empty() or data.album.source_id == target.entity_id:
				shield = 0
		"r03_sample_f02":
			if not state.has_relic("runic_dome") and target != null and target.current_intent != null and target.current_intent.is_attack():
				shield += 4
		"r03_sample_f06": shield += 3 if state.player.has_power("weak") else 0
		"r03_sample_f07":
			if target != null and first_damage > target.block and not target.has_power("buffer") and int(target.powers.get("invincible", 1)) > 0:
				shield += 5
	if _is_sample(card) and not data.played_sample:
		form_bonus += int(data.get("sample_power", 0))
	return form_bonus + (DamageCalc.calculate_player_block(shield, state) if shield > 0 else 0)


func preview(card: CardInstance, target: EnemyCombatant, picks: Dictionary = {}) -> Dictionary:
	var result: Dictionary = {}
	var details: PackedStringArray = []
	var def: CardDef = card.get_def()
	if def == null:
		return result
	if def.type == STS.CardType.ATTACK:
		var sacrifice: bool = card.def_id == "r03_28" and not _candidate_cards(card).is_empty()
		if picks.has("card_uid"):
			sacrifice = _chosen(card, picks) != null
		var base: int = _attack_base(card, target, sacrifice)
		var final_d: int = _display_damage(card, target, base)
		var hits: int = def.get_hits(card.upgrade_level)
		result.damage = final_d
		result.hits = hits
		if card.def_id == "r03_24":
			for enemy: EnemyCombatant in state.formation():
				details.append("%s %d × %d" % [enemy.display_name, _display_damage(card, enemy, base), hits])
		else:
			details.append("%s %d%s" % [target.display_name if target != null else "主目标", final_d, " × %d" % hits if hits > 1 else ""])
		if (card.def_id == "r03_05" and data.changed_form) or (card.def_id == "r03_23" and data.previous_sample):
			var extra: int = _display_damage(card, target, 2 if card.def_id == "r03_05" else 5)
			details.append("追加 %d" % extra)
			result.hits += 1
		if card.def_id == "r03_sample_f04":
			for enemy: EnemyCombatant in state.formation():
				if enemy != target:
					var splash: int = 1 if enemy.has_power("intangible") else 8 if enemy.core_exposed(state.turn_num) else 4
					details.append("%s 溅射 %d" % [enemy.display_name, splash])
					break
	if card.def_id in STEALS or card.def_id in ["r03_13","r03_20","r03_29"]:
		var sample: Dictionary = sample_for_enemy(target) if card.def_id in STEALS else data.album
		if not sample.is_empty():
			result.sample = sample.duplicate(true)
			var occupied: int = state.hand.size() - (1 if state.hand.has(card) else 0)
			var copies: int = 2 if card.def_id == "r03_30" else 1
			var destinations: PackedStringArray = []
			var costs: Array[int] = []
			for copy: int in copies:
				var to_hand: bool = occupied + copy < STS.MAX_HAND_SIZE
				var discount: int = int(data.sample_discount) if to_hand else 0
				if card.def_id in ["r03_20","r03_30"] or (card.def_id == "r03_29" and to_hand):
					discount += 1
				costs.append(maxi(0, int(sample.cost) - discount))
				destinations.append("%d 费%s" % [costs.back(), "入手" if to_hand else "入弃牌堆"])
			result.generated_cost = costs.front()
			result.generated_costs = costs
			details.append("%s → %s《%s》%s" % [sample.source_name, sample.form_name, sample.name_cn, "、".join(destinations)])
			details.append(sample.description_cn)
		elif not card.def_id in STEALS:
			details.append("相册为空")
	var shield: int = _preview_guard(card, target, int(result.get("damage", 0)))
	if shield > 0 or def.base_block > 0:
		result.block = shield
		details.append("获得 %d 格挡" % shield)
	var next: String = SHAPES.get(card.def_id, "")
	if next != "" and data.form != next:
		details.insert(0, "%s → %s" % [data.form_name, FORM_NAMES[next]])
		if next == "beast" and _new_form_reward("beast"):
			details.append("首次化兽抽 1")
	result.detail = " · ".join(details)
	result.hint = result.detail
	return result
