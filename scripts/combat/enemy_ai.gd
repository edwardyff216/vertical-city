class_name EnemyAI
extends RefCounted
## Intent rolls consume the encounter's AI stream once. Display and resolution share the result.

const GREMLINS := ["mad_gremlin", "sneaky_gremlin", "fat_gremlin", "shield_gremlin", "gremlin_wizard"]
const RoomEncounters = preload("res://scripts/combat/room_encounters.gd")


static func ascended(data: Dictionary, field: String, fallback: Variant, e: EnemyCombatant, level: int) -> Variant:
	for n: int in [19, 18, 17, 9, 8, 7, 4, 3, 2]:
		var threshold: bool = level >= n
		if n == 2:
			threshold = STS.is_enemy_damage_buffed(e.category, level)
		elif n == 7:
			threshold = STS.is_enemy_hp_buffed(e.category, level)
		elif n == 17:
			threshold = STS.is_enemy_ai_buffed(e.category, level)
		var key: String = "a%d_%s" % [n, field]
		if threshold and data.has(key):
			return data[key]
	return data.get(field, fallback)


static func set_intent(e: EnemyCombatant, state: CombatState, forced: String = "") -> void:
	var move: String = forced if not forced.is_empty() else _next_move(e, state)
	if forced.is_empty():
		var special: IntentData = RoomEncounters.boss_intent(e, state, move)
		if special != null:
			e.current_intent = special
			state.emit_bus("enemy_intent_changed", [e.index, special])
			return
	if e.def == null or not e.def.moves.has(move):
		return
	var raw: Dictionary = e.def.moves[move]
	var intent: IntentData = IntentData.from_dict({
		"type": raw.type, "move_id": move, "move_name_cn": raw.name_cn,
		"base_damage": ascended(raw, "damage", 0, e, state.ascension),
		"hits": ascended(raw, "hits", 1, e, state.ascension),
		"block": ascended(raw, "block", 0, e, state.ascension),
		"effects": ascended(raw, "effects", [], e, state.ascension)
	})
	if e.enemy_id.begins_with("room_"):
		if intent.is_attack():
			intent.base_damage += 2 * (state.act - 1)
		if intent.block > 0:
			intent.block += 2 * (state.act - 1)
	if raw.has("damage_min"):
		var key: String = "base_" + move
		if not e.custom_state.has(key):
			e.custom_state[key] = state.ai_rng.randi_range(int(ascended(raw, "damage_min", 0, e, state.ascension)), int(ascended(raw, "damage_max", 0, e, state.ascension)))
		intent.base_damage = int(e.custom_state[key])
	match move:
		"divider":
			intent.base_damage = floori(state.player.hp / 12.0) + 1
		"it_is_time":
			intent.base_damage += mini(30, e.move_history.count(move) * 5)
		"nom":
			intent.hits = maxi(1, floori((e.turn_count + 1) / 2.0))
		"multi_stab":
			intent.hits = 2 + (e.turn_count if state.ascension >= 18 else e.move_history.count(move))
		"attack":
			if e.enemy_id == "transient":
				intent.base_damage += e.turn_count * 10
	intent.is_multi_hit = intent.hits > 1
	e.current_intent = intent
	state.emit_bus("enemy_intent_changed", [e.index, intent])


static func _next_move(e: EnemyCombatant, s: CombatState) -> String:
	var t: int = e.turn_count
	var hard: bool = STS.is_enemy_ai_buffed(e.category, s.ascension)
	var rng: SpireRng = s.ai_rng
	if e.is_stunned:
		return "stunned"
	if e.split_triggered or e.should_trigger_split():
		return "split"
	if e.def != null and not e.def.move_cycle.is_empty():
		if e.phase == 1 and not e.def.phase_cycle.is_empty() and (e.hp * 2 <= e.max_hp or e.custom_state.has("phase_pending")):
			e.phase = 2
			e.custom_state["phase_cycle_start"] = t
			e.custom_state.erase("phase_pending")
		if e.phase == 2 and not e.def.phase_cycle.is_empty():
			var phase_turn: int = t - int(e.custom_state.get("phase_cycle_start", t))
			return e.def.phase_cycle[phase_turn % e.def.phase_cycle.size()]
		return e.def.move_cycle[t % e.def.move_cycle.size()]
	match e.enemy_id:
		"room_marksman": return "charging" if t % 2 == 0 else "room_snipe"
		"room_support": return "room_cover" if t % 2 == 0 and s.get_alive_enemies().size() > 1 else "room_probe"
		"room_relay": return "room_link" if t % 2 == 0 else "room_wait"
		"cultist": return "incantation" if t == 0 else "dark_strike"
		"jaw_worm":
			if t == 0 and s.act == 1: return "chomp"
			return _pick(e, rng, ["chomp", "thrash", "bellow"], [25, 30, 45], [1, 2, 1])
		"red_louse", "green_louse":
			return _pick(e, rng, ["bite", "grow" if e.enemy_id == "red_louse" else "spit_web"], [75, 25], [2, 1 if hard else 2])
		"acid_slime_s":
			if t == 0: return "lick" if hard or rng.chance(0.5) else "tackle"
			return "tackle" if e.last_move("lick") else "lick"
		"acid_slime_l", "acid_slime_m":
			return _pick(e, rng, ["corrosive_spit", "lick", "tackle"], [40 if hard else 30, 30, 30 if hard else 40], [2, 1, 2])
		"spike_slime_l", "spike_slime_m":
			return _pick(e, rng, ["flame_tackle", "lick"], [70, 30], [2, 1 if hard else 2])
		"fungi_beast": return _pick(e, rng, ["bite", "grow"], [60, 40], [2, 1])
		"blue_slaver": return _pick(e, rng, ["stab", "rake"], [60, 40], [2, 1 if hard else 2])
		"red_slaver":
			if t == 0: return "stab"
			if not e.move_history.has("entangle") and rng.chance(0.25): return "entangle"
			return _pick(e, rng, ["stab", "scrape"], [55, 45], [2, 1])
		"looter", "mugger":
			if t < 2: return "mug"
			if e.last_move("smoke_bomb"): return "escape"
			if t == 2 and rng.chance(0.5): return "lunge"
			return "smoke_bomb"
		"shield_gremlin": return "protect" if s.get_alive_enemies().size() > 1 else "shield_bash"
		"gremlin_wizard": return "ultimate_blast" if t == 2 or (t > 2 and (hard or (t - 2) % 4 == 0)) else "charging"
		"gremlin_nob":
			if t == 0: return "bellow"
			if hard: return ["skull_bash", "rush", "rush"][(t - 1) % 3]
			return _pick(e, rng, ["skull_bash", "rush"], [33, 67], [2, 2])
		"lagavulin":
			if e.is_asleep: return "sleep"
			if e.last_two_moves("attack"): return "siphon_soul"
			return "attack"
		"sentry": return ["bolt", "beam"][(t + e.index) % 2]
		"slime_boss": return ["goop_spray", "preparing", "slam"][t % 3]
		"the_guardian":
			if e.phase == 2: return "twin_slam" if e.last_move("roll_attack") else "roll_attack"
			if e.last_move("twin_slam") or e.last_move("vent_steam"): return "whirlwind"
			if e.last_move("charging_up"): return "fierce_bash"
			if e.last_move("fierce_bash"): return "vent_steam"
			return "charging_up"
		"hexaghost":
			if t == 0: return "activate"
			if t == 1: return "divider"
			return ["sear", "tackle", "sear", "inflame", "tackle", "sear", "inferno"][(t - 2) % 7]
		"byrd":
			if e.last_move("stunned"): return "headbutt"
			if e.last_move("headbutt"): return "fly_up"
			return _pick(e, rng, ["caw", "peck", "swoop"], [25, 50, 25], [1, 2, 1])
		"snake_plant": return _pick(e, rng, ["chomp", "enfeebling_spores"], [65, 35], [2, 1])
		"chosen":
			if t == (0 if hard else 1): return "hex"
			if t == 0: return "poke"
			return _pick(e, rng, ["debilitate", "drain", "poke", "zap"], [25, 25, 30, 20], [1, 1, 1, 1])
		"shelled_parasite":
			if hard and t == 0: return "fell"
			return _pick(e, rng, ["double_strike", "fell", "suck"], [40, 20, 40], [2, 1, 2])
		"spheric_guardian":
			if t == 0: return "activate"
			if t == 1: return "attack_debuff"
			return ["slam", "harden"][t % 2]
		"snecko":
			if t == 0: return "perplexing_glare"
			return _pick(e, rng, ["tail_whip", "bite"], [40, 60], [2, 2])
		"centurion": return _pick(e, rng, ["slash", "defend" if s.get_alive_enemies().size() > 1 else "fury"], [65, 35], [2, 2])
		"mystic":
			for ally: EnemyCombatant in s.get_alive_enemies():
				if ally.max_hp - ally.hp >= (20 if hard else 16) and not e.last_two_moves("heal"): return "heal"
			return _pick(e, rng, ["buff", "attack_debuff"], [40, 60], [1, 2])
		"romeo": return "mock" if t == 0 else ["cross_slash", "agonizing_slash"][t % 2]
		"bear": return "bear_hug" if t == 0 else ["maul", "lunge"][t % 2]
		"book_of_stabbing": return _pick(e, rng, ["multi_stab", "single_stab"], [85, 15], [3, 1])
		"gremlin_leader":
			var n: int = s.get_alive_enemies().size() - 1
			if n < 2 and not e.last_move("rally") and rng.chance(0.7): return "rally"
			return _pick(e, rng, ["encourage", "stab"], [55, 45], [1, 2])
		"bronze_automaton":
			if t == 0: return "spawn_orbs"
			return ["stunned" if not hard else "boost", "flail", "boost", "flail", "boost", "hyper_beam"][t % 6]
		"bronze_orb":
			if not e.move_history.has("stasis") and rng.chance(0.75): return "stasis"
			return _pick(e, rng, ["laser", "support_beam"], [55, 45], [2, 2])
		"the_collector":
			if t == 3: return "mega_debuff"
			var torches: Array = s.get_alive_enemies().filter(func(ally: EnemyCombatant) -> bool: return ally.enemy_id == "torch_head")
			if t == 0 or (torches.size() < 2 and rng.chance(0.25)): return "spawn"
			return _pick(e, rng, ["fireball", "buff"], [70, 30], [2, 1])
		"torch_head": return "tackle"
		"the_champ":
			if e.phase == 1 and e.hp * 2 <= e.max_hp: return "anger"
			if e.phase == 2 and (t - e.move_history.find("anger") - 1) % 3 == 0: return "execute"
			if e.phase == 1 and t % 4 == 3: return "taunt"
			if e.move_history.count("defensive_stance") < 2 and rng.chance(0.15): return "defensive_stance"
			return _pick(e, rng, ["heavy_slash", "face_slap", "gloat"], [50, 35, 15], [1, 1, 1])
		"darkling":
			if e.index != 1 and not e.last_move("chomp") and rng.chance(0.25): return "chomp"
			return _pick(e, rng, ["nip", "harden"], [60, 40], [2, 1])
		"spire_growth":
			if not s.player.has_power("constrict") and (hard or rng.chance(0.5)): return "constrict"
			return _pick(e, rng, ["quick_tackle", "smash"], [50, 50], [2, 2])
		"orb_walker": return _pick(e, rng, ["laser", "claw"], [60, 40], [2, 2])
		"writhing_mass":
			if t > 0 and not e.move_history.has("implant") and rng.chance(0.1): return "implant"
			return _pick(e, rng, ["multi_strike", "strong_strike", "attack_defend", "wither"], [25, 15, 30, 30], [1, 1, 1, 1])
		"repulsor": return _pick(e, rng, ["repulse", "bash"], [80, 20], [99, 1])
		"spiker": return "cut" if e.move_history.count("spike") >= 6 or (not e.last_move("cut") and rng.chance(0.5)) else "spike"
		"exploder": return "slam" if t < 2 else "explode"
		"maw":
			if t == 0: return "roar"
			return _pick(e, rng, ["drool", "slam", "nom"], [25, 35, 40], [1, 1, 1])
		"giant_head":
			if t >= (3 if hard else 4): return "it_is_time"
			return _pick(e, rng, ["count", "glare"], [50, 50], [2, 2])
		"nemesis":
			if t > 0 and not e.last_move("scythe") and rng.chance(0.30): return "scythe"
			return _pick(e, rng, ["debuff", "attack"], [45, 55], [1, 2])
		"reptomancer":
			if s.get_alive_enemies().size() < 5 and (t == 0 or (not e.last_move("summon") and rng.chance(0.35))): return "summon"
			return _pick(e, rng, ["snake_strike", "big_bite"], [50, 50], [2, 1])
		"dagger": return "stab" if t == 0 else "explode"
		"awakened_one":
			if e.phase == 1:
				if t == 0: return "slash"
				return _pick(e, rng, ["slash", "soul_strike"], [75, 25], [2, 1])
			if e.last_move("rebirth"): return "dark_echo"
			return _pick(e, rng, ["sludge", "tackle"], [50, 50], [2, 2])
		"time_eater":
			if e.hp * 2 < e.max_hp and not e.move_history.has("haste"): return "haste"
			return _pick(e, rng, ["reverberate", "head_slam", "ripple"], [45, 35, 20], [2, 1, 1])
		"donu": return ["circle_of_power", "beam"][t % 2]
		"deca": return ["beam", "square_of_protection"][t % 2]
		"spire_shield":
			if t % 3 == 2: return "smash"
			if t % 3 == 0: return rng.pick(["bash", "fortify"])
			return "bash" if e.last_move("fortify") else "fortify"
		"spire_spear": return ["burn_strike", "skewer", "piercer"][t % 3]
		"corrupt_heart":
			if t == 0: return "debilitate"
			if t % 3 == 0: return "buff"
			if t % 3 == 1: return rng.pick(["blood_shots", "echo"])
			return "echo" if e.last_move("blood_shots") else "blood_shots"
	# Single-move enemies always use their sole defined move.
	return str(e.def.moves.keys()[0])


static func reroll_reactive(e: EnemyCombatant, state: CombatState) -> void:
	var previous: String = e.current_intent.move_id
	var choices: Array = ["multi_strike", "strong_strike", "attack_defend", "wither"]
	if e.turn_count > 0 and not e.move_history.has("implant"): choices.append("implant")
	choices.erase(previous)
	set_intent(e, state, str(state.ai_rng.pick(choices)))


static func _pick(e: EnemyCombatant, rng: SpireRng, moves: Array, weights: Array, caps: Array) -> String:
	var candidates: Array = []
	var allowed: Array = []
	for i: int in range(moves.size()):
		if e.count_consecutive_move(str(moves[i])) < int(caps[i]):
			candidates.append(moves[i])
			allowed.append(float(weights[i]))
	return str(rng.weighted_pick(candidates, allowed))
