extends RefCounted
## Only settled player actions are saved. Unconfirmed choices reopen from the same RNG position.
const VERSION := 1
const PILES := ["hand", "draw_pile", "discard_pile", "exhaust_pile", "limbo"]
const STATE_SKIP := ["run", "runner_data", "runner_states", "runner_paid_cost", "enemies", "instant_mode",
	"hand", "draw_pile", "discard_pile", "exhaust_pile", "limbo"]


static func _values(obj: Object, skip: Array = []) -> Dictionary:
	var values: Dictionary = {}
	for prop: Dictionary in obj.get_property_list():
		if int(prop.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0 or prop.name in skip:
			continue
		if prop.type in [TYPE_CALLABLE, TYPE_OBJECT, TYPE_SIGNAL]:
			continue
		values[str(prop.name)] = obj.get(prop.name)
	return values


static func _apply(obj: Object, values: Dictionary) -> void:
	for key: String in values:
		obj.set(key, values[key])


static func capture(state: CombatState) -> Dictionary:
	var fields := _values(state, STATE_SKIP)
	var saved := {"state":fields, "player":_values(state.player), "enemies":[], "piles":{}, "runners":state.runner_states}
	for pile: String in PILES:
		var entries: Array = []
		for card: CardInstance in state.get(pile):
			entries.append(_values(card))
		saved.piles[pile] = entries
	for enemy: EnemyCombatant in state.enemies:
		var entry := _values(enemy)
		entry["intent"] = enemy.current_intent.to_dict() if enemy.current_intent != null else {}
		entry["stasis"] = _values(enemy.stasis_card) if enemy.stasis_card != null else {}
		saved.enemies.append(entry)
	# Keep vector types, typed arrays and integer keys intact across the JSON save envelope.
	return {"version":VERSION, "encounter":state.encounter_id, "payload":Marshalls.variant_to_base64(saved, false)}


static func _card(fields: Dictionary) -> CardInstance:
	var card := CardInstance.new(str(fields.def_id), int(fields.upgrade_level), int(fields.uid))
	_apply(card, fields)
	return card


static func restore(state: CombatState, checkpoint: Dictionary) -> bool:
	if checkpoint.get("version", 0) != VERSION or checkpoint.get("encounter", "") != state.encounter_id:
		return false
	var saved: Variant = Marshalls.base64_to_variant(str(checkpoint.get("payload", "")), false)
	if not saved is Dictionary or not saved.has_all(["state", "player", "enemies", "piles", "runners"]):
		return false
	if saved.enemies.is_empty() or not saved.piles.has_all(PILES):
		return false
	_apply(state, saved.state)
	_apply(state.player, saved.player)
	for key: String in state.runner_states:
		var live: Dictionary = state.runner_states[key]
		live.clear()
		live.merge(saved.runners.get(key, {}))
	for pile: String in PILES:
		var cards: Array = state.get(pile)
		cards.clear()
		for fields: Dictionary in saved.piles[pile]:
			cards.append(_card(fields))
	for fields: Dictionary in saved.enemies:
		var enemy := EnemyCombatant.new()
		var intent: Dictionary = fields.intent
		var stasis: Dictionary = fields.stasis
		fields.erase("intent")
		fields.erase("stasis")
		_apply(enemy, fields)
		enemy.def = state.get_data_registry().get_enemy(enemy.enemy_id)
		enemy.current_intent = IntentData.from_dict(intent)
		if not stasis.is_empty():
			enemy.stasis_card = _card(stasis)
		state.enemies.append(enemy)
	return true
