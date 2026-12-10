extends "res://scripts/combat/runner_rules.gd"
## A、B、C 永远绑定各自机位。撤回只改变姿态，回合内的追击记录跟随机体。

const ELEMENT_RULES := preload("res://scripts/combat/element_rules.gd")
const SLOT_NAMES := ["A", "B", "C"]
const MODE_NAMES := {"empty": "空", "cruise": "巡", "shield": "盾"}


func initialize() -> void:
	if data.has("drones"):
		return
	data["drones"] = []
	for id: String in SLOT_NAMES:
		data.drones.append({"id": id, "mode": "empty", "restart_turn": 0, "fired": false})
	data["powers"] = {"escort": 0, "roll_call": 0, "uniform": 0, "tea": 0, "crown": 0}
	_reset_turn()


func _reset_turn() -> void:
	data["deployed"] = false
	data["entered_shield"] = false
	data["repaired"] = false
	for drone: Dictionary in data.drones:
		drone.fired = false


func start_turn() -> void:
	_reset_turn()
	if data.powers.escort > 0 and _matching(data.drones, "present").is_empty():
		_deploy(data.drones, state)


func end_turn() -> void:
	for drone: Dictionary in data.drones:
		if _matches(drone, "shield"):
			block(3 + int(data.powers.crown))
		# 即使此时刚到重启时刻，本回合也已经错过撑盾。
		if int(drone.restart_turn) > 0 and int(drone.restart_turn) <= state.turn_num:
			drone.restart_turn = 0


func _matches(drone: Dictionary, filter: String) -> bool:
	if filter == "empty":
		return drone.mode == "empty"
	if drone.mode == "empty":
		return false
	match filter:
		"present": return true
		"broken": return int(drone.restart_turn) > 0
		"working": return int(drone.restart_turn) == 0
		"unfired": return drone.mode == "cruise" and int(drone.restart_turn) == 0 and not drone.fired
	return drone.mode == filter and int(drone.restart_turn) == 0


func _matching(crew: Array, filter: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for drone: Dictionary in crew:
		if _matches(drone, filter):
			result.append(drone)
	return result


func _deploy(crew: Array, field: CombatState) -> void:
	for drone: Dictionary in crew:
		if drone.mode == "empty":
			drone.mode = "cruise"
			drone.restart_turn = 0
			if field == state:
				data.deployed = true
				if not data.get("calibrated", false) and state.has_relic("r02_calibration_seal"):
					data.calibrated = true
					block(2)
					state.trigger_relic_fx("r02_calibration_seal")
			return


func _recall(drone: Dictionary) -> void:
	drone.mode = "empty"
	drone.restart_turn = 0


func _change_mode(drone: Dictionary, mode: String) -> void:
	if not _matches(drone, "working") or drone.mode == mode:
		return
	drone.mode = mode
	if mode == "shield" and not data.entered_shield:
		data.entered_shield = true
		if data.powers.uniform > 0:
			block(data.powers.uniform)


func _repair(drone: Dictionary) -> void:
	if not _matches(drone, "broken"):
		return
	drone.restart_turn = 0
	if not data.repaired:
		data.repaired = true
		var tea: int = int(data.powers.tea)
		if tea > 0:
			energy(tea)
			draw(tea)


func _shield_total(crew: Array) -> int:
	return _matching(crew, "shield").size() * (3 + int(data.powers.crown))


func formation_status() -> Dictionary:
	var slots: Array[Dictionary] = []
	for drone: Dictionary in data.drones:
		var broken: bool = _matches(drone, "broken")
		var remaining: int = maxi(0, int(drone.restart_turn) - state.turn_num)
		var status: String = "修" if broken else str(MODE_NAMES[drone.mode])
		var name_cn: String = "%s · %s" % [drone.id, status]
		if broken:
			var when: String = "本回合末重启" if remaining == 0 else "下个玩家回合末重启"
			name_cn += "（%s位，%s）" % [MODE_NAMES[drone.mode], when]
		if drone.fired and drone.mode != "empty":
			name_cn += " ●"
		slots.append({"id": drone.id, "mode": drone.mode, "status": status, "remaining": remaining,
			"fired": drone.fired, "name_cn": name_cn})
	return {"slots": slots, "salvo_hits": _matching(data.drones, "cruise").size(), "end_block": _shield_total(data.drones)}


func blocked_reason(card: CardInstance, _target: EnemyCombatant) -> String:
	match card.def_id:
		"r02_18", "r02_27":
			if _matching(data.drones, "present").is_empty():
				return "俯冲需要至少一架在场子机"
		"r02_25":
			if _matching(data.drones, "working").is_empty():
				return "超载需要至少一架正常子机"
	return ""


func choice(card: CardInstance, target: EnemyCombatant, picks: Dictionary) -> Dictionary:
	if picks.has("drones"):
		return {}
	var filter: String
	var title: String
	var minimum: int = 0
	var maximum: int = 1
	match card.def_id:
		"r02_04", "r02_17":
			filter = "cruise"
			title = "调入盾位"
			if card.def_id == "r02_17":
				maximum = 3
		"r02_06":
			filter = "shield"
			title = "调回巡航"
		"r02_08":
			filter = "working"
			title = "切换子机姿态"
			minimum = 1
		"r02_09", "r02_15":
			filter = "broken"
			title = "维修子机"
			minimum = 1 if card.def_id == "r02_09" else 0
		"r02_12", "r02_25":
			filter = "working"
			title = "选择超载机体"
			if card.def_id == "r02_25":
				minimum = 1
				maximum = 2
		"r02_13":
			filter = "broken"
			title = "撤回故障机"
		"r02_18", "r02_27":
			filter = "present"
			title = "选择俯冲机体"
			minimum = 1
			maximum = 3 if card.def_id == "r02_27" else 1
		_:
			return {}
	var options: Array[Dictionary] = []
	for slot: Dictionary in formation_status().slots:
		var drone: Dictionary = data.drones[SLOT_NAMES.find(slot.id)]
		if not _matches(drone, filter):
			continue
		var label: String = slot.name_cn
		match card.def_id:
			"r02_04", "r02_17": label += " → 盾位"
			"r02_06": label += " → 巡航"
			"r02_08": label += " → " + ("盾位" if drone.mode == "cruise" else "巡航")
			"r02_09", "r02_15": label += " → " + str(MODE_NAMES[drone.mode]) + "位"
			"r02_12", "r02_25": label += " → 停机"
			"r02_13": label += " → 空位"
			"r02_18", "r02_27":
				var single: Dictionary = preview(card, target, {"drones": [slot.id]})
				label += " → 撤回（单机 %d 伤，回合末格挡 −%d）" % [int(single.get("damage", 0)), 3 + int(data.powers.crown) if _matches(drone, "shield") else 0]
		options.append({"id": slot.id, "name_cn": label})
	if options.is_empty():
		return {}
	return {"key": "drones", "title": title, "options": options, "min": minimum, "max": mini(maximum, options.size())}


func _picked(crew: Array, picks: Dictionary, filter: String, maximum: int = 3) -> Array[Dictionary]:
	var selected: Array[Dictionary] = []
	for id: String in picks.get("drones", []):
		var index: int = SLOT_NAMES.find(id)
		if index >= 0 and _matches(crew[index], filter) and not selected.has(crew[index]):
			selected.append(crew[index])
			if selected.size() == maximum:
				break
	return selected


func _magic_value(card: CardInstance) -> int:
	return card.get_def().get_magic(card.upgrade_level) + card.combat_magic_bonus


func _base_attack(card: CardInstance, crew: Array, count: int) -> int:
	var amount: int = card.get_def().get_damage(card.upgrade_level) + card.combat_damage_bonus
	match card.def_id:
		"r02_07": amount += 2 * _matching(crew, "shield").size()
		"r02_16": amount += 3 if _matching(crew, "present").size() == 1 else 0
		"r02_27": amount += _magic_value(card) * count
	return amount


func resolve_card(card: CardInstance, target: EnemyCombatant, picks: Dictionary) -> void:
	var crew: Array = data.drones
	if card.get_def().type == STS.CardType.ATTACK or card.def_id == "r02_25":
		_resolve_flight(card, target, picks, crew, state)
		return
	var guard: int = card.get_def().get_block(card.upgrade_level) + card.combat_block_bonus
	var magic: int = _magic_value(card)
	match card.def_id:
		"r02_02":
			block(guard, card)
		"r02_03":
			_deploy(crew, state)
		"r02_04":
			block(guard, card)
			for drone: Dictionary in _picked(crew, picks, "cruise", 1):
				_change_mode(drone, "shield")
		"r02_06":
			_deploy(crew, state)
			for drone: Dictionary in _picked(crew, picks, "shield", 1):
				_change_mode(drone, "cruise")
			if guard > 0:
				block(guard, card)
		"r02_08":
			for drone: Dictionary in _picked(crew, picks, "working", 1):
				_change_mode(drone, "cruise" if drone.mode == "shield" else "shield")
			block(guard, card)
		"r02_09":
			var none_broken: bool = _matching(crew, "broken").is_empty()
			for drone: Dictionary in _picked(crew, picks, "broken", 1):
				_repair(drone)
			if none_broken or card.is_upgraded():
				draw(1)
		"r02_11":
			block(guard, card)
			if not _matching(crew, "shield").is_empty() and not _matching(crew, "cruise").is_empty():
				draw(1)
		"r02_13":
			block(guard, card)
			for drone: Dictionary in _picked(crew, picks, "broken", 1):
				_recall(drone)
		"r02_15":
			draw(magic)
			for drone: Dictionary in _picked(crew, picks, "broken", 1):
				_repair(drone)
		"r02_17":
			block(guard, card)
			for drone: Dictionary in _picked(crew, picks, "cruise"):
				_change_mode(drone, "shield")
				block(2, card)
		"r02_19":
			if _matching(crew, "broken").is_empty():
				draw(1)
			else:
				draw(magic)
				effect(card, target, [{"op": "discard_choose", "amount": 1}])
		"r02_21":
			var broken: Array[Dictionary] = _matching(crew, "broken")
			for drone: Dictionary in broken:
				_repair(drone)
				block(magic, card)
		"r02_22":
			data.powers.escort += 1
			if card.is_upgraded() and _matching(crew, "present").is_empty():
				_deploy(crew, state)
		"r02_23": data.powers.roll_call += magic
		"r02_24": data.powers.uniform += magic
		"r02_28": data.powers.tea += 1
		"r02_29": data.powers.crown += magic


func _first_other(field: CombatState, excluded: EnemyCombatant) -> EnemyCombatant:
	for enemy: EnemyCombatant in field.formation():
		if enemy != excluded:
			return enemy
	return null


func _strike(card: CardInstance, field: CombatState, target: EnemyCombatant, amount: int, label: String) -> void:
	if target == null or not target.is_alive() or not field.player.is_alive():
		return
	if field == state:
		if card != null:
			hit(card, target, amount)
		else:
			direct_hit(target, amount)
	else:
		var shadow: FlightPreview = field as FlightPreview
		shadow.label = label
		var damage: int = amount if card == null else DamageCalc.calculate_player_attack_damage(amount, card, field, target)
		host.cards._deliver_damage(field.player, target, damage, field, card != null, false, false,
			host.powers, host.orbs, host.piles, host.relics, shadow.actions)


func _resolve_flight(card: CardInstance, target: EnemyCombatant, picks: Dictionary, crew: Array, field: CombatState) -> void:
	if target == null:
		target = field.get_first_alive_enemy()
	var selected: Array[Dictionary] = []
	if card.get_def().has_tag("dive"):
		selected = _picked(crew, picks, "present", 3 if card.def_id == "r02_27" else 1)
		if selected.is_empty():
			return
		for drone: Dictionary in selected:
			_recall(drone)
	var damage: int = _base_attack(card, crew, selected.size())
	if card.def_id == "r02_30":
		for enemy: EnemyCombatant in field.formation():
			_strike(card, field, enemy, damage, "全体")
	elif card.def_id != "r02_25":
		_strike(card, field, target, damage, "主段")

	match card.def_id:
		"r02_12", "r02_25":
			var overload: int = _magic_value(card) if card.def_id == "r02_25" else 6
			for drone: Dictionary in _picked(crew, picks, "working", 2 if card.def_id == "r02_25" else 1):
				drone.restart_turn = field.turn_num + 1
				_strike(null, field, target, overload, drone.id + "超载")
			return
		"r02_18", "r02_27":
			return
		"r02_26":
			if not _matching(crew, "broken").is_empty():
				for enemy: EnemyCombatant in field.formation():
					if enemy != target:
						_strike(null, field, enemy, 4, "烟灰")
		"r02_30":
			if _matching(crew, "cruise").is_empty():
				_deploy(crew, field)

	var salvo: bool = card.get_def().has_tag("salvo")
	var responders: Array[Dictionary] = _matching(crew, "cruise" if salvo else "unfired")
	for drone: Dictionary in responders:
		var actual: EnemyCombatant = target if target != null and target.is_alive() else field.get_first_alive_enemy()
		if actual == null or not field.player.is_alive():
			break
		_strike(null, field, actual, 3, drone.id + ("齐射" if salvo else "追击"))
		if card.def_id == "r02_20":
			_strike(null, field, _first_other(field, actual), 2, drone.id + "旁击")
		var first_response: bool = not drone.fired
		drone.fired = true
		if field == state and first_response and data.powers.roll_call > 0:
			var distinct: int = 0
			for body: Dictionary in crew:
				if body.fired:
					distinct += 1
			if distinct == 2:
				draw(data.powers.roll_call)
		if not salvo:
			if field == state and card.def_id == "r02_05":
				draw(1)
			break
	if field == state and card.def_id == "r02_14" and data.deployed:
		draw(1)


## 试算保留敌方站位、护甲和元素附效。它使用独立的实体与随机流，不广播战斗事件。
class FlightPreview extends CombatState:
	var label: String = "元素"
	var segments: Array[Dictionary] = []
	var actions: ActionManager = ActionManager.new()

	func copy_battle(original: CombatState) -> void:
		turn_num = original.turn_num
		ascension = original.ascension
		encounter_id = original.encounter_id
		ai_rng = original.ai_rng.copy()
		misc_rng = original.misc_rng.copy()
		shuffle_rng = original.shuffle_rng.copy()
		card_random_rng = original.card_random_rng.copy()
		_standalone_relics.assign(original.get_relics())
		player.hp = original.player.hp
		player.max_hp = original.player.max_hp
		player.block = original.player.block
		player.powers = original.player.powers.duplicate(true)
		player.stance = original.player.stance
		player.pen_nib_active = original.player.pen_nib_active
		for enemy: EnemyCombatant in original.enemies:
			var copy: EnemyCombatant = EnemyCombatant.new(enemy.enemy_id, enemy.index)
			for property: Dictionary in enemy.get_property_list():
				if (int(property.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
					continue
				var key: StringName = property.name
				var value: Variant = enemy.get(key)
				if value is Dictionary or value is Array:
					value = value.duplicate(true)
				elif value is IntentData:
					value = value.duplicate_intent()
				copy.set(key, value)
			enemies.append(copy)

	func emit_bus(signal_name: String, args: Array = []) -> void:
		if signal_name == "damage_dealt" and args.size() >= 5:
			var victim: CombatEntity = get_entity_by_id(str(args[1]))
			if victim is EnemyCombatant:
				segments.append({"source": label, "target": (victim as EnemyCombatant).index,
					"name_cn": victim.display_name, "damage": int(args[3]) + int(args[4]), "blocked": args[3],
					"hp_after": victim.hp})


func preview(card: CardInstance, target: EnemyCombatant, picks: Dictionary = {}) -> Dictionary:
	if not card.def_id.begins_with("r02_") or not data.has("drones"):
		return {}
	var crew: Array = data.drones.duplicate(true)
	var original_guard: int = _shield_total(crew)
	var report: Dictionary = {}
	var details: PackedStringArray = []
	var selection: Dictionary = picks
	if not picks.has("drones") and card.def_id in ["r02_18", "r02_27", "r02_25"]:
		var candidates: Array[Dictionary] = _matching(crew, "working" if card.def_id == "r02_25" else "present")
		if not candidates.is_empty():
			selection = {"drones": [candidates[0].id]}
			details.append("单机预览 %s" % candidates[0].id)
	if card.get_def().type == STS.CardType.ATTACK or card.def_id == "r02_25":
		var field: FlightPreview = FlightPreview.new()
		field.copy_battle(state)
		var aim: EnemyCombatant = field.get_enemy(target.index) if target != null else field.get_first_alive_enemy()
		if aim != null:
			if card.get_def().type == STS.CardType.ATTACK:
				if state.runner_host != null and state.runner_host.previews_thermal(card, target):
					aim.set_power_raw("vulnerable", aim.get_power("vulnerable") + 1)
				ELEMENT_RULES.before_card(card, aim, field, PileManager.new())
			_resolve_flight(card, aim, selection, crew, field)
		field.actions.clear()
		report["segments"] = field.segments
		var salvos: int = 0
		for step: Dictionary in field.segments:
			if step.source in ["主段", "全体"] and not report.has("damage"):
				report["damage"] = step.damage
			if str(step.source).ends_with("齐射"):
				salvos += 1
			details.append("%s → %s %d" % [step.source, step.name_cn, step.damage])
		if card.get_def().has_tag("salvo"):
			report["salvo_hits"] = salvos
			details.insert(0, "齐射 %d 段" % salvos)
	else:
		var guard: int = card.get_def().get_block(card.upgrade_level) + card.combat_block_bonus
		var extra_guard: int = 0
		match card.def_id:
			"r02_03", "r02_06":
				# 此处只改动副本。
				for drone: Dictionary in crew:
					if drone.mode == "empty":
						drone.mode = "cruise"
						break
				if card.def_id == "r02_06":
					for drone: Dictionary in _picked(crew, picks, "shield", 1):
						drone.mode = "cruise"
			"r02_04", "r02_17":
				for drone: Dictionary in _picked(crew, picks, "cruise", 3 if card.def_id == "r02_17" else 1):
					drone.mode = "shield"
					if card.def_id == "r02_17":
						extra_guard += DamageCalc.calculate_player_block(2, state)
			"r02_08":
				for drone: Dictionary in _picked(crew, picks, "working", 1):
					drone.mode = "shield" if drone.mode == "cruise" else "cruise"
			"r02_09", "r02_15":
				for drone: Dictionary in _picked(crew, picks, "broken", 1):
					drone.restart_turn = 0
			"r02_13":
				for drone: Dictionary in _picked(crew, picks, "broken", 1):
					_recall(drone)
			"r02_21":
				for drone: Dictionary in _matching(crew, "broken"):
					drone.restart_turn = 0
					extra_guard += DamageCalc.calculate_player_block(_magic_value(card), state)
			"r02_22":
				if card.is_upgraded() and _matching(crew, "present").is_empty():
					crew[0].mode = "cruise"
		if guard > 0 or extra_guard > 0:
			report["block"] = (DamageCalc.calculate_player_block(guard, state) if guard > 0 else 0) + extra_guard
		if not data.entered_shield and data.powers.uniform > 0:
			for i: int in crew.size():
				if crew[i].mode == "shield" and data.drones[i].mode == "cruise":
					details.append("备用礼服即时格挡 +%d" % data.powers.uniform)
					break
	if state.has_relic("r02_calibration_seal") and not data.get("calibrated", false):
		for i: int in crew.size():
			if data.drones[i].mode == "empty" and crew[i].mode != "empty":
				report["block"] = int(report.get("block", 0)) + 2
				details.append("首次部署 · 校准环 +2 格挡")
				break
	var end_guard: int = _shield_total(crew)
	if card.def_id == "r02_29":
		end_guard += _matching(crew, "shield").size() * _magic_value(card)
	if card.get_def().has_tag("dive") and selection.has("drones"):
		details.append("撤回 %s" % "、".join(selection.drones))
	if report.has("damage") and card.def_id in ["r02_07", "r02_16", "r02_27"]:
		match card.def_id:
			"r02_07":
				report["description_cn"] = "造成 %d 点伤害（含 %d 架盾位机加成）。" % [report.damage, _matching(crew, "shield").size()]
			"r02_16":
				var solo: String = "，含独机加成" if _matching(crew, "present").size() == 1 else ""
				report["description_cn"] = "造成 %d 点伤害%s。" % [report.damage, solo]
			"r02_27":
				report["description_cn"] = "俯冲。撤回 %s 时造成 %d 点伤害。" % ["、".join(selection.drones), report.damage]
	if card.def_id == "r02_17" and picks.has("drones") and not picks.drones.is_empty():
		report["description_cn"] = "调入盾位 %s。合计获得 %d 点格挡。" % ["、".join(picks.drones), int(report.get("block", 0))]
	details.append("回合末格挡 %d → %d" % [original_guard, end_guard])
	report["end_block"] = end_guard
	report["detail"] = "；".join(details)
	return report
