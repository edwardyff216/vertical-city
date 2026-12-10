class_name CombatState
extends RefCounted
## 单场战斗的完整运行时状态容器（由 CombatController 与各子系统共享，无循环依赖）。

var run: RunState = null
var runner_paid_cost: int = -1
var runner_target: EnemyCombatant
var runner_host: Node
var runner_data: Dictionary = {}
var runner_states: Dictionary = {}
var encounter_id: String = ""
var act: int = 1
var ascension: int = 0
var is_elite: bool = false
var is_boss: bool = false
var is_burning_elite: bool = false
var pending_room_wave: Array[String] = []
var room_module: String = ""

var turn_num: int = 0
var style_charge: int = 0
var is_player_turn: bool = true
var combat_over: bool = false
var victory: bool = false
var escaped: bool = false

## 战斗统计。
var took_hp_damage_this_combat: bool = false
var total_damage_dealt: int = 0
var total_damage_taken: int = 0
var max_single_hit: int = 0
var enemies_killed: int = 0
var stolen_gold_recovered: int = 0
var last_damage_source_name: String = ""

## 实体。
var player: PlayerCombatant = null
var enemies: Array[EnemyCombatant] = []

## 牌堆（约定 draw_pile[0] 为抽牌堆顶部）。
var draw_pile: Array[CardInstance] = []
var hand: Array[CardInstance] = []
var discard_pile: Array[CardInstance] = []
var exhaust_pile: Array[CardInstance] = []
var limbo: Array[CardInstance] = []

## 确定性随机流（绑定自 run.rng，独立单测时自动兜底创建）。
var shuffle_rng: SpireRng = null
var ai_rng: SpireRng = null
var card_random_rng: SpireRng = null
var misc_rng: SpireRng = null

## 遗物本地镜像（仅当 run == null 独立单测时使用）。
var _standalone_relics: Array[String] = []
var _standalone_counters: Dictionary = {}

## Headless / 自动化测试配置。
var instant_mode: bool = false
## 可选自动选牌策略：func(request: Dictionary) -> Array。
var auto_choice_policy: Callable = Callable()
## Executes a drawn card's registered effects (e.g. Deus Ex Machina).
var on_draw_effects: Callable = Callable()
var on_auto_play: Callable = Callable()

## 最近一次选牌计数（用于二段效果，如 discarded_now / exhausted_now）。
var last_discarded_count: int = 0
var last_exhausted_count: int = 0
var last_exhausted_cost: int = 0
var last_unblocked_damage: int = 0
var last_fatal_triggered: bool = false
var last_killed_non_minion: bool = false

## 内部递增选牌请求 ID 与战斗日志。
var _choice_seq: int = 0
var combat_log: Array[String] = []


func _init(p_run: RunState = null) -> void:
	run = p_run
	player = PlayerCombatant.new()
	if run != null:
		act = run.act
		ascension = run.ascension
		player.sync_from_run(run)
		if run.rng != null:
			shuffle_rng = run.rng.shuffle
			ai_rng = run.rng.ai
			card_random_rng = run.rng.card_random
			misc_rng = run.rng.misc
	_ensure_rngs()


func _ensure_rngs() -> void:
	if shuffle_rng == null:
		shuffle_rng = SpireRng.new(1001)
	if ai_rng == null:
		ai_rng = SpireRng.new(1002)
	if card_random_rng == null:
		card_random_rng = SpireRng.new(1003)
	if misc_rng == null:
		misc_rng = SpireRng.new(1004)


# ==============================================================================
# 遗物访问代理（兼容真实 RunState 与无 RunState 独立单测）
# ==============================================================================
func get_relics() -> Array[String]:
	if run != null:
		return run.relics
	return _standalone_relics


func has_relic(relic_id: String) -> bool:
	if run != null:
		return run.has_relic(relic_id)
	return _standalone_relics.has(relic_id)


func add_standalone_relic(relic_id: String, counter: int = -1) -> void:
	if run != null:
		if not run.relics.has(relic_id):
			run.relics.append(relic_id)
		if counter >= 0:
			run.relic_counters[relic_id] = counter
		return
	if not _standalone_relics.has(relic_id):
		_standalone_relics.append(relic_id)
	if counter >= 0:
		_standalone_counters[relic_id] = counter


func get_relic_counter(relic_id: String, default_val: int = -1) -> int:
	if run != null:
		return run.get_relic_counter(relic_id, default_val)
	if _standalone_counters.has(relic_id):
		return int(_standalone_counters[relic_id])
	return default_val


func set_relic_counter(relic_id: String, value: int) -> void:
	if run != null:
		run.set_relic_counter(relic_id, value)
	else:
		_standalone_counters[relic_id] = value
	emit_bus("relic_counter_changed", [relic_id, value])


func trigger_relic_fx(relic_id: String) -> void:
	emit_bus("relic_triggered", [relic_id])


# ==============================================================================
# 实体查询
# ==============================================================================
func get_enemy(index: int) -> EnemyCombatant:
	if index < 0 or index >= enemies.size():
		return null
	return enemies[index]


func get_alive_enemies() -> Array[EnemyCombatant]:
	var out: Array[EnemyCombatant] = []
	for e: EnemyCombatant in enemies:
		if e != null and e.is_alive():
			out.append(e)
	return out


func get_alive_non_minion_enemies() -> Array[EnemyCombatant]:
	var out: Array[EnemyCombatant] = []
	for e: EnemyCombatant in enemies:
		if e != null and e.is_alive() and not e.is_minion:
			out.append(e)
	return out


func formation() -> Array[EnemyCombatant]:
	var line: Array[EnemyCombatant] = get_alive_enemies()
	line.sort_custom(func(a: EnemyCombatant, b: EnemyCombatant) -> bool:
		return a.formation_rank < b.formation_rank or (a.formation_rank == b.formation_rank and a.index < b.index))
	return line


func get_first_alive_enemy() -> EnemyCombatant:
	var line: Array[EnemyCombatant] = formation()
	return line.front() if not line.is_empty() else null


func get_random_alive_enemy(rng: SpireRng = null) -> EnemyCombatant:
	var alive: Array[EnemyCombatant] = get_alive_enemies()
	if alive.is_empty():
		return null
	var use_rng: SpireRng = rng if rng != null else card_random_rng
	var idx: int = use_rng.randi_range(0, alive.size() - 1)
	return alive[idx]


func get_lowest_hp_enemy() -> EnemyCombatant:
	var best: EnemyCombatant = null
	for e: EnemyCombatant in enemies:
		if e != null and e.is_alive():
			if best == null or e.hp < best.hp:
				best = e
	return best


func all_enemies_defeated() -> bool:
	var any_half_dead_revivable: bool = false
	for e: EnemyCombatant in enemies:
		if e == null:
			continue
		if e.is_alive():
			return false
		if e.half_dead:
			if e.enemy_id == "awakened_one" and e.phase == 1:
				any_half_dead_revivable = true
	return not any_half_dead_revivable


func get_entity_by_id(eid: String) -> CombatEntity:
	if eid == "player":
		return player
	for e: EnemyCombatant in enemies:
		if e != null and e.entity_id == eid:
			return e
	return null


func get_all_combat_cards() -> Array[CardInstance]:
	var all_cards: Array[CardInstance] = []
	for c: CardInstance in draw_pile:
		all_cards.append(c)
	for c: CardInstance in hand:
		all_cards.append(c)
	for c: CardInstance in discard_pile:
		all_cards.append(c)
	for c: CardInstance in limbo:
		all_cards.append(c)
	return all_cards


func get_next_choice_id(prefix: String = "choice") -> String:
	_choice_seq += 1
	return "%s_%d" % [prefix, _choice_seq]


func log_event(msg: String) -> void:
	combat_log.append("[T%d] %s" % [turn_num, msg])
	if combat_log.size() > 400:
		combat_log.pop_front()


func get_autoload(node_name: String) -> Node:
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree:
		var tree: SceneTree = loop as SceneTree
		if tree.root != null:
			return tree.root.get_node_or_null(node_name)
	return null


func emit_bus(signal_name: String, args: Array = []) -> void:
	var bus: Node = get_autoload("EventBus")
	if bus == null or not bus.has_signal(signal_name):
		return
	var call_args: Array = [signal_name]
	for a: Variant in args:
		call_args.append(a)
	bus.callv("emit_signal", call_args)


func get_data_registry() -> Node:
	return get_autoload("DataRegistry")


func get_run_manager() -> Node:
	return get_autoload("RunManager")


func try_revive_player() -> bool:
	if run == null or player.hp > 0: return false
	var fight: Dictionary = run.current_room_data.get("combat_params", {})
	if fight.has("grid_challenge"):
		return false
	var manager: Node = get_run_manager()
	if manager == null or manager.get("run") != run or not bool(manager.call("try_revive_player")):
		return false
	player.hp = run.hp
	player.is_dead = false
	return true


func get_default_auto_choice(request: Dictionary) -> Array:
	if auto_choice_policy.is_valid():
		var res: Variant = auto_choice_policy.call(request)
		if res is Array:
			return res as Array
	var raw_cards: Variant = request.get("cards", [])
	if not (raw_cards is Array):
		return []
	var pool: Array = raw_cards as Array
	var min_sel: int = maxi(0, int(request.get("min_select", 0)))
	var max_sel: int = int(request.get("max_select", min_sel))
	var action_type: String = str(request.get("action_type", ""))
	var pick_count: int = min_sel
	if action_type == "discover" or action_type == "fetch" or action_type == "upgrade":
		pick_count = mini(maxi(1, min_sel), mini(max_sel, pool.size()))
	else:
		pick_count = mini(min_sel, pool.size())
	var chosen: Array = []
	for i: int in range(pick_count):
		chosen.append(pool[i])
	return chosen


func build_stats_summary() -> Dictionary:
	return {
		"encounter_id": encounter_id,
		"turns": turn_num,
		"victory": victory,
		"escaped": escaped,
		"took_hp_damage": took_hp_damage_this_combat,
		"perfect": victory and not took_hp_damage_this_combat,
		"total_damage_dealt": total_damage_dealt,
		"total_damage_taken": total_damage_taken,
		"max_single_hit": max_single_hit,
		"enemies_killed": enemies_killed,
		"cards_played": player.cards_played_this_combat,
		"skills_played": player.skills_played_this_combat,
		"gold_gained": player.gold_gained_this_combat,
		"stolen_gold_recovered": stolen_gold_recovered,
		"killed_by": last_damage_source_name,
		"is_elite": is_elite,
		"is_boss": is_boss,
		"is_burning_elite": is_burning_elite,
	}
