extends Node
## 局内总控单例（Autoload: RunManager，严禁声明同名 class_name）。
## 负责开局、读档、放弃、牌组/遗物/药水/金币/血量/钥匙变更、跨幕推进、计分与战绩记录。

signal relic_choices_finished
const RelicPickup = preload("res://scripts/core/relic_pickup.gd")
var _resolving_pickups_for: RunState

const UNREMOVABLE_CURSES: PackedStringArray = [
	"ascenders_bane",
	"curse_of_the_bell",
	"necronomicurse",
]

var run: RunState = null
var is_run_active: bool = false
var active_battle: WeakRef
var floor_clock_running: bool = false


func _process(delta: float) -> void:
	if is_run_active and run != null:
		run.stats["play_time_sec"] = float(run.stats.get("play_time_sec", 0.0)) + delta
		if floor_clock_running and run.is_tower_campaign() and get_window().has_focus():
			run.floor_play_seconds += delta


# ==============================================================================
# 局生命周期
# ==============================================================================
func start_new_run(
	char_class: int,
	ascension: int = 0,
	seed_str: String = "",
	auto_save: bool = true
) -> RunState:
	var rs: RunState = RunState.new()
	rs.character_class = clampi(char_class, 0, 3)
	rs.san = RunState.Perception.initial_for(rs.character_class)
	rs.ascension = clampi(ascension, 0, STS.MAX_ASCENSION)
	rs.rng = RunRngSuite.new(seed_str)
	rs.seed_str = rs.rng.seed_str

	rs.tower_floor = 1
	rs.act = RunState.TowerFloors.act_for(rs.tower_floor)
	floor_clock_running = false
	rs.floor_num = 0
	rs.max_hp = STS.get_starting_max_hp(rs.character_class, rs.ascension)
	rs.hp = STS.get_starting_hp(rs.character_class, rs.ascension)
	rs.gold = STS.BASE_GOLD
	rs.potion_slots = STS.get_starting_potion_slots(rs.ascension)
	rs.potions = []
	for _i: int in range(rs.potion_slots):
		rs.potions.append("")

	rs.card_remove_count = 0
	rs.card_rarity_offset = STS.CARD_RARITY_OFFSET_MIN
	rs.potion_chance = STS.BASE_POTION_CHANCE
	rs.reset_event_chances()
	rs.current_node_pos = Vector2i(-1, -1)
	rs.visited_nodes = []
	rs.current_room_type = STS.RoomType.NEOW
	rs.current_room_data = {}
	rs.room_completed = false
	rs.is_burning_elite = false
	rs.stats = RunState.create_default_stats()
	rs.stats["total_gold_gained"] = rs.gold
	rs.flags["expedition_id"] = str(ResourceUID.create_id())
	rs.flags["chassis_cards"] = rs.character_class != STS.CharacterClass.WATCHER

	if rs.uses_chassis_cards():
		rs.flags["runner_edition"] = 2

	# 初始遗物
	var starter_relic: String = STS.get_starting_relic_id(rs.character_class, rs.uses_runner_cards())
	rs.relics.append(starter_relic)
	rs.seen_relics.append(starter_relic)
	var rdef: RelicDef = DataRegistry.get_relic(starter_relic)
	if rdef != null and rdef.has_counter:
		rs.relic_counters[starter_relic] = rdef.default_counter

	# 初始牌组（含 A10+ 进阶之灾）
	var starter_cards: Array[String] = STS.get_runner_starting_deck_ids(rs.character_class, rs.ascension)
	for cid: String in starter_cards:
		rs.master_deck.append(DataRegistry.create_card_instance(cid, 0))

	run = rs
	is_run_active = true

	_assign_bosses_for_act(1)
	_generate_map_for_current_act()

	GameSettings.set_last_selection(rs.character_class, rs.ascension)
	if auto_save:
		SaveManager.save_run(run)
	EventBus.run_started.emit(run)
	return run


func continue_run() -> RunState:
	var loaded: RunState = SaveManager.load_run()
	if loaded == null:
		return null
	run = loaded
	is_run_active = true
	var receipt: Dictionary = GameSettings.recovery_archive.get("receipt", {})
	if not receipt.is_empty() and receipt.expedition_id == expedition_id():
		_close_expedition(receipt)
		return null
	if run.act_map.is_empty():
		_generate_map_for_current_act()
	if run.tower_floor == RunState.TowerFloors.COUNT and run.boss_id == "f12_boss" and run.second_boss_id in ["", "f12_second_boss"]:
		# 旧存档可停在前厅或连续战中间。已经发出的战利品继续按原记录结算。
		var room: Dictionary = run.current_room_data
		if run.current_room_type != STS.RoomType.BOSS or (not run.room_completed and not room.has("rewards") and not room.has("boss_relic_pending") and not room.has("departure_pending")):
			_assign_tower_final_bosses()
			if run.current_room_type == STS.RoomType.BOSS:
				if not run.second_boss_id.is_empty():
					run.boss_id = "f12_boss"
				if room.has("combat_params"):
					room.combat_params.encounter_id = run.second_boss_id if run.defeated_first_a20_boss else run.boss_id
	EventBus.run_loaded.emit(run)
	return run


func save_current_run() -> bool:
	if run == null or not is_run_active:
		return false
	var battle: Node = active_battle.get_ref() if active_battle != null else null
	if battle != null and battle.state != null and battle.state.run == run and not battle.prepare_save():
		return false
	return SaveManager.save_run(run)


func abandon_run() -> void:
	if run == null:
		SaveManager.delete_save()
		is_run_active = false
		EventBus.run_abandoned.emit()
		return
	run.stats["killed_by"] = "中止行动"
	var summary: Dictionary = record_run_history(false)
	var total_score: int = int(summary.get("score", 0))
	SaveManager.delete_save()
	is_run_active = false
	EventBus.run_abandoned.emit()
	EventBus.run_ended.emit(false, total_score, summary)


func finish_run(victory: bool, heart_defeated: bool = false, killed_by: String = "") -> Dictionary:
	if run == null or not is_run_active:
		return {}
	var typed_rooms: bool = run.uses_typed_rooms()
	if typed_rooms:
		var extracted: bool = bool(run.flags.get("extracted", false))
		run.stats["banked_salvage"] = salvage_value() if extracted else floori(salvage_value() * 0.5)
	run.stats["victory"] = victory
	run.stats["heart_defeated"] = heart_defeated
	if not victory and not killed_by.is_empty():
		run.stats["killed_by"] = killed_by
	if typed_rooms:
		var result := _history_entry(victory)
		result["expedition_id"] = expedition_id()
		if not GameSettings.bank_expedition(result):
			EventBus.toast_requested.emit("回收档案写入失败，请检查存储空间并重试。", ThemeFactory.TEXT_RED)
			return {}
		return _close_expedition(GameSettings.recovery_archive.receipt)
	if victory:
		GameSettings.record_victory(run.character_class, run.ascension, heart_defeated)
	var summary: Dictionary = record_run_history(victory)
	var total_score: int = int(summary.get("score", 0))
	SaveManager.delete_save()
	is_run_active = false
	EventBus.run_ended.emit(victory, total_score, summary)
	return summary


func _close_expedition(receipt: Dictionary) -> Dictionary:
	is_run_active = false
	if GameSettings.append_run_history(receipt):
		SaveManager.delete_save()
	else:
		EventBus.toast_requested.emit("收获已入库。行动记录将在下次继续时补写。", ThemeFactory.TEXT_RED)
	EventBus.run_ended.emit(bool(receipt.victory), int(receipt.score), receipt)
	return receipt


func expedition_id() -> String:
	return str(run.flags.get("expedition_id", "%s/%s" % [run.seed_str, run.stats.get("started_at_unix", 0)]))


func salvage_value() -> int:
	return int(run.stats.get("bosses_killed", 0)) * 5 + int(run.stats.get("enemies_killed", 0))


func recovery_options() -> Dictionary:
	var choices: Dictionary = {}
	var acquired: Array = run.flags.get("acquired_cards", [])
	for card: CardInstance in run.master_deck:
		if acquired.has(str(card.uid)) and card.get_def().type in [STS.CardType.ATTACK, STS.CardType.SKILL, STS.CardType.POWER] and not run.flags.get("locked_card_uids", []).has(str(card.uid)):
			choices["card:" + card.def_id] = card.get_def().name_cn
	for id: String in run.flags.get("acquired_relics", []):
		if run.has_relic(id):
			choices["relic:" + id] = DataRegistry.get_relic(id).name_cn
	return choices


# ==============================================================================
# 主牌组操作
# ==============================================================================
func add_card_to_deck(
	card_or_id: Variant,
	upgrade_level: int = 0,
	apply_relic_hooks: bool = true
) -> CardInstance:
	if run == null:
		return null
	var inst: CardInstance = null
	if card_or_id is CardInstance:
		inst = card_or_id as CardInstance
		if upgrade_level > inst.upgrade_level:
			inst.upgrade(upgrade_level - inst.upgrade_level)
	elif card_or_id is String:
		var cid: String = card_or_id as String
		if cid.is_empty():
			return null
		inst = DataRegistry.create_card_instance(cid, upgrade_level)
	if inst == null:
		return null

	var def: CardDef = inst.get_def()
	if def != null and def.has_tag("runner_generated"):
		return null
	if apply_relic_hooks and def != null:
		# 御守（omamori）：抵消获得诅咒
		if def.type == STS.CardType.CURSE and has_relic("omamori"):
			var charges: int = get_relic_counter("omamori", 0)
			if charges > 0:
				set_relic_counter("omamori", charges - 1)
				EventBus.relic_triggered.emit("omamori")
				return null
		# 三颗蛋遗物自动升级
		if not inst.is_upgraded() and inst.can_upgrade():
			if def.type == STS.CardType.ATTACK and has_relic("molten_egg"):
				inst.upgrade()
				EventBus.relic_triggered.emit("molten_egg")
			elif def.type == STS.CardType.SKILL and has_relic("toxic_egg"):
				inst.upgrade()
				EventBus.relic_triggered.emit("toxic_egg")
			elif def.type == STS.CardType.POWER and has_relic("frozen_egg"):
				inst.upgrade()
				EventBus.relic_triggered.emit("frozen_egg")

	run.master_deck.append(inst)
	if run.uses_typed_rooms():
		if not run.flags.has("acquired_cards"):
			run.flags["acquired_cards"] = []
		run.flags["acquired_cards"].append(str(inst.uid))
	EventBus.card_added_to_deck.emit(inst)
	EventBus.deck_changed.emit()

	if apply_relic_hooks and def != null:
		# 陶瓷小鱼（ceramic_fish）：每将一张牌加入牌组获得 9 金币
		if has_relic("ceramic_fish"):
			EventBus.relic_triggered.emit("ceramic_fish")
			modify_gold(9)
		# 黑石护符（darkstone_periapt）：每获得一张诅咒牌增加 6 点最大生命值
		if def.type == STS.CardType.CURSE and has_relic("darkstone_periapt"):
			EventBus.relic_triggered.emit("darkstone_periapt")
			increase_max_hp(6)

	return inst


func can_remove_card(card: CardInstance) -> bool:
	if card == null:
		return false
	return card.bottled_type.is_empty() and not UNREMOVABLE_CURSES.has(card.def_id) and not (run != null and run.flags.get("locked_card_uids", []).has(str(card.uid)))


func remove_card_from_deck(
	card_or_uid: Variant,
	count_as_shop_remove: bool = false,
	force: bool = false
) -> bool:
	if run == null:
		return false
	var target: CardInstance = _resolve_deck_card(card_or_uid)
	if target == null:
		return false
	if not force and not can_remove_card(target):
		return false
	var idx: int = run.master_deck.find(target)
	if idx == -1:
		return false
	run.master_deck.remove_at(idx)
	if count_as_shop_remove:
		run.card_remove_count += 1
	# 寄生虫（parasite）：移除或变化时失去 3 点最大生命值
	if target.def_id == "parasite":
		decrease_max_hp(3)
	EventBus.card_removed_from_deck.emit(target)
	EventBus.deck_changed.emit()
	return true


func upgrade_card_in_deck(card_or_uid: Variant, levels: int = 1) -> bool:
	if run == null:
		return false
	var target: CardInstance = _resolve_deck_card(card_or_uid)
	if target == null:
		return false
	if not target.upgrade(levels):
		return false
	EventBus.card_upgraded_in_deck.emit(target)
	EventBus.deck_changed.emit()
	return true


func transform_card_in_deck(card_or_uid: Variant, upgraded: bool = false) -> CardInstance:
	if run == null:
		return null
	var target: CardInstance = _resolve_deck_card(card_or_uid)
	if target == null or not can_remove_card(target):
		return null
	var old_def: CardDef = target.get_def()
	var old_id: String = target.def_id
	var candidates: Array[CardDef] = []

	if old_def != null and old_def.type == STS.CardType.CURSE:
		candidates = DataRegistry.get_curse_pool(true)
	elif old_def != null and old_def.color == STS.CardColor.COLORLESS:
		candidates = DataRegistry.get_colorless_pool(-1, true, run.uses_chassis_cards())
	else:
		candidates = DataRegistry.get_reward_card_pool(run.character_class, -1, run.uses_chassis_cards(), run.uses_runner_cards())

	var filtered: Array = []
	for cdef: CardDef in candidates:
		if cdef.id != old_id:
			filtered.append(cdef)
	if filtered.is_empty():
		return null

	var picked: CardDef = run.rng.misc.pick(filtered) as CardDef
	if picked == null:
		return null

	remove_card_from_deck(target, false, false)
	var up_lv: int = 1 if upgraded else 0
	return add_card_to_deck(picked.id, up_lv, true)


func sync_card_misc_to_master(master_uid: int, new_misc_value: int) -> void:
	if run == null or master_uid <= 0:
		return
	var card: CardInstance = run.get_card_by_uid(master_uid)
	if card != null:
		card.misc_value = new_misc_value
		EventBus.deck_changed.emit()


func upgrade_master_card_by_uid(master_uid: int, levels: int = 1) -> bool:
	return upgrade_card_in_deck(master_uid, levels)


func get_upgradeable_deck_cards() -> Array[CardInstance]:
	var out: Array[CardInstance] = []
	if run == null:
		return out
	for c: CardInstance in run.master_deck:
		if c.can_upgrade():
			out.append(c)
	return out


func get_removable_deck_cards() -> Array[CardInstance]:
	var out: Array[CardInstance] = []
	if run == null:
		return out
	for c: CardInstance in run.master_deck:
		if can_remove_card(c):
			out.append(c)
	return out


func _resolve_deck_card(card_or_uid: Variant) -> CardInstance:
	if run == null:
		return null
	if card_or_uid is CardInstance:
		var ci: CardInstance = card_or_uid as CardInstance
		if run.master_deck.has(ci):
			return ci
		return run.get_card_by_uid(ci.uid)
	if card_or_uid is int:
		return run.get_card_by_uid(card_or_uid as int)
	return null


# ==============================================================================
# 遗物操作
# ==============================================================================
func add_relic(relic_id: String, apply_pickup_effects: bool = true) -> bool:
	if run == null or relic_id.is_empty():
		return false
	if run.relics.has(relic_id) and relic_id != "circlet":
		return false

	var def: RelicDef = DataRegistry.get_relic(relic_id)
	var insert_idx: int = -1
	if def != null and not def.replaces_relic.is_empty():
		var old_idx: int = run.relics.find(def.replaces_relic)
		if old_idx != -1:
			run.relics.remove_at(old_idx)
			run.relic_counters.erase(def.replaces_relic)
			EventBus.relic_removed.emit(def.replaces_relic)
			insert_idx = old_idx

	if relic_id == "circlet" and run.relics.has("circlet"):
		set_relic_counter("circlet", maxi(1, get_relic_counter("circlet", 1)) + 1)
		EventBus.relic_triggered.emit("circlet")
		return true

	if insert_idx >= 0:
		run.relics.insert(insert_idx, relic_id)
	else:
		run.relics.append(relic_id)

	if not run.seen_relics.has(relic_id):
		run.seen_relics.append(relic_id)
	if run.uses_typed_rooms() and def != null:
		if not run.flags.has("acquired_relics"):
			run.flags["acquired_relics"] = []
		if not run.flags["acquired_relics"].has(relic_id):
			run.flags["acquired_relics"].append(relic_id)

	if relic_id == "circlet":
		run.relic_counters[relic_id] = 1
	elif def != null and def.has_counter:
		run.relic_counters[relic_id] = def.default_counter

	EventBus.relic_added.emit(relic_id)

	if apply_pickup_effects:
		_apply_relic_on_pickup(relic_id)
	return true


func remove_relic(relic_id: String) -> bool:
	if run == null or not run.relics.has(relic_id):
		return false
	run.relics.erase(relic_id)
	if RelicPickup.BOTTLES.has(relic_id):
		for card in run.master_deck:
			if card.bottled_type == relic_id.trim_prefix("bottled_"):
				card.bottled_type = ""
				EventBus.deck_changed.emit()
				break
	run.relic_counters.erase(relic_id)
	EventBus.relic_removed.emit(relic_id)
	return true


func has_relic(relic_id: String) -> bool:
	return run != null and run.has_relic(relic_id)


func get_relic_counter(relic_id: String, default_val: int = -1) -> int:
	if run == null:
		return default_val
	return run.get_relic_counter(relic_id, default_val)


func set_relic_counter(relic_id: String, value: int) -> void:
	if run == null:
		return
	run.set_relic_counter(relic_id, value)
	EventBus.relic_counter_changed.emit(relic_id, value)


func increment_relic_counter(relic_id: String, delta: int = 1) -> int:
	var next_val: int = get_relic_counter(relic_id, 0) + delta
	set_relic_counter(relic_id, next_val)
	return next_val


func _apply_relic_on_pickup(relic_id: String) -> void:
	match relic_id:
		"strawberry":
			increase_max_hp(7)
		"pear":
			increase_max_hp(10)
		"mango":
			increase_max_hp(14)
		"lee_s_waffle", "lees_waffle":
			increase_max_hp(7)
			heal_player(run.max_hp)
		"old_coin":
			modify_gold(300)
		"potion_belt":
			add_potion_slots(2)
		"omamori":
			set_relic_counter("omamori", 2)
		"wing_boots":
			set_relic_counter("wing_boots", 3)
		"matryoshka":
			set_relic_counter("matryoshka", 2)
		"neows_lament":
			set_relic_counter("neows_lament", 3)
		"maw_bank":
			run.flags["maw_bank_active"] = true
		"whetstone":
			_upgrade_random_cards_by_type(STS.CardType.ATTACK, 2)
		"war_paint":
			_upgrade_random_cards_by_type(STS.CardType.SKILL, 2)
		"sacred_bark":
			pass
		"golden_idol":
			pass
		"bloody_idol":
			remove_relic("golden_idol")
		"calling_bell":
			add_card_to_deck("curse_of_the_bell")
		"necronomicon":
			add_card_to_deck("necronomicurse")
		"pandoras_box":
			_apply_pandoras_box()
	RelicPickup.on_pickup(self, run, relic_id)


## The caller commits the purchase/claim before waiting here. Each completed
## selection and its effects are saved together, including nested bottle picks.
func resolve_pending_relic_choices() -> void:
	if run == null or not run.flags.has(RelicPickup.PENDING) or not is_run_active:
		return
	if _resolving_pickups_for == run:
		await relic_choices_finished
		return
	var pickup_run := run
	_resolving_pickups_for = pickup_run
	var pending: Array = pickup_run.flags[RelicPickup.PENDING]
	while not pending.is_empty() and pickup_run == run and is_run_active:
		var effect: Dictionary = pending.front()
		var request := RelicPickup.request(self, pickup_run, effect)
		var selected: Array = []
		if not (request["cards"] as Array).is_empty() and int(request["max_select"]) > 0:
			var request_id := "pickup_%d_%d" % [pickup_run.get_instance_id(), Time.get_ticks_usec()]
			request["request_id"] = request_id
			EventBus.card_choice_requested.emit.call_deferred(request)
			while pickup_run == run and is_run_active:
				var response: Array = await EventBus.card_choice_resolved
				if response[0] == request_id:
					selected = response[1]
					break
			if pickup_run != run or not is_run_active:
				break
		pending.pop_front()
		RelicPickup.apply(self, pickup_run, effect, selected)
		if pending.is_empty():
			pickup_run.flags.erase(RelicPickup.PENDING)
		save_current_run()
	if _resolving_pickups_for == pickup_run:
		_resolving_pickups_for = null
		relic_choices_finished.emit()


func _upgrade_random_cards_by_type(card_type: int, count: int) -> void:
	if run == null:
		return
	var pool: Array = []
	for c: CardInstance in run.master_deck:
		var def: CardDef = c.get_def()
		if def != null and def.type == card_type and c.can_upgrade():
			pool.append(c)
	run.rng.misc.shuffle_array(pool)
	var n: int = mini(count, pool.size())
	for i: int in range(n):
		upgrade_card_in_deck(pool[i])


func _apply_pandoras_box() -> void:
	if run == null:
		return
	var to_transform: Array[CardInstance] = []
	for c: CardInstance in run.master_deck:
		var def: CardDef = c.get_def()
		if def == null or def.rarity != STS.CardRarity.BASIC:
			continue
		if (def.has_tag("starter") and (def.has_tag("strike") or def.has_tag("defend"))) or c.def_id.begins_with("strike_") or c.def_id.begins_with("defend_"):
			to_transform.append(c)
	for c: CardInstance in to_transform:
		transform_card_in_deck(c, false)


# ==============================================================================
# 药水操作
# ==============================================================================
func add_potion(potion_id: String) -> int:
	if run == null or potion_id.is_empty():
		return -1
	# 添水（sozu）：无法再获得药水
	if has_relic("sozu"):
		EventBus.relic_triggered.emit("sozu")
		return -1
	var slot: int = run.get_first_empty_potion_slot()
	if slot == -1:
		return -1
	run.potions[slot] = potion_id
	EventBus.potion_added.emit(slot, potion_id)
	return slot


func remove_potion(slot_index: int) -> String:
	if run == null or slot_index < 0 or slot_index >= run.potions.size():
		return ""
	var removed: String = run.potions[slot_index]
	if removed.is_empty():
		return ""
	run.potions[slot_index] = ""
	EventBus.potion_removed.emit(slot_index, removed)
	return removed


func add_potion_slots(delta: int) -> void:
	if run == null or delta == 0:
		return
	run.potion_slots = maxi(0, run.potion_slots + delta)
	while run.potions.size() < run.potion_slots:
		run.potions.append("")
	while run.potions.size() > run.potion_slots:
		run.potions.pop_back()
	EventBus.potion_slots_changed.emit(run.potion_slots)


func has_potion(potion_id: String) -> bool:
	return run != null and run.potions.has(potion_id)


func find_potion_slot(potion_id: String) -> int:
	if run == null:
		return -1
	for i: int in range(run.potions.size()):
		if run.potions[i] == potion_id:
			return i
	return -1


# ==============================================================================
# 金币 / 生命 / 最大生命 / 钥匙
# ==============================================================================
func modify_gold(delta: int, is_shop_spend: bool = false) -> int:
	if run == null or delta == 0:
		return run.gold if run != null else 0
	if delta > 0:
		# 灵体外质（ectoplasm）：无法获得金币
		if has_relic("ectoplasm"):
			EventBus.relic_triggered.emit("ectoplasm")
			return run.gold
		run.gold += delta
		run.stats["total_gold_gained"] = int(run.stats.get("total_gold_gained", 0)) + delta
		EventBus.gold_changed.emit(run.gold, delta)
		# 血腥神像（bloody_idol）：每当获得金币回复 5 点生命
		if has_relic("bloody_idol"):
			EventBus.relic_triggered.emit("bloody_idol")
			heal_player(5)
	else:
		var spend: int = mini(run.gold, absi(delta))
		run.gold = maxi(0, run.gold - spend)
		if is_shop_spend and has_relic("maw_bank") and bool(run.flags.get("maw_bank_active", true)):
			run.flags["maw_bank_active"] = false
			EventBus.relic_triggered.emit("maw_bank")
		EventBus.gold_changed.emit(run.gold, -spend)
	return run.gold


func heal_player(amount: int, in_combat: bool = false) -> int:
	if run == null or amount <= 0:
		return 0
	# 绽放印记（mark_of_the_bloom）：无法回复生命值
	if has_relic("mark_of_the_bloom"):
		EventBus.relic_triggered.emit("mark_of_the_bloom")
		return 0
	var effective: int = amount
	if in_combat and has_relic("magic_flower"):
		effective = int(round(float(amount) * 1.5))
		EventBus.relic_triggered.emit("magic_flower")
	var old_hp: int = run.hp
	run.hp = mini(run.max_hp, run.hp + effective)
	var gained: int = run.hp - old_hp
	if gained > 0:
		EventBus.hp_changed.emit(run.hp, run.max_hp, gained)
		EventBus.healed.emit("player", gained)
	return gained


func preview_outside_combat_damage(amount: int) -> int:
	return maxi(0, amount - int(has_relic("tungsten_rod")))


func damage_player_outside_combat(
	amount: int,
	source_name: String = "事件",
	auto_finish_on_death: bool = false
) -> int:
	if run == null or amount <= 0:
		return 0
	var dmg: int = preview_outside_combat_damage(amount)
	if dmg < amount:
		EventBus.relic_triggered.emit("tungsten_rod")
	if dmg <= 0:
		return 0
	var old_hp: int = run.hp
	run.hp = maxi(0, run.hp - dmg)
	var lost: int = old_hp - run.hp
	run.stats["total_damage_taken"] = int(run.stats.get("total_damage_taken", 0)) + lost
	EventBus.hp_changed.emit(run.hp, run.max_hp, -lost)

	if run.hp <= 0:
		if try_revive_player():
			return lost
		if auto_finish_on_death:
			finish_run(false, false, source_name)
	return lost


## 瓶中精灵 / 蜥蜴尾巴致命复活（受绽放印记禁用）。
func try_revive_player() -> bool:
	if run == null or has_relic("mark_of_the_bloom"):
		return false
	var fairy_slot: int = find_potion_slot("fairy_in_a_bottle")
	if fairy_slot != -1:
		var pct: float = 0.6 if has_relic("sacred_bark") else 0.3
		remove_potion(fairy_slot)
		run.hp = maxi(1, int(floor(float(run.max_hp) * pct)))
		EventBus.hp_changed.emit(run.hp, run.max_hp, run.hp)
		return true
	if has_relic("lizard_tail") and not bool(run.flags.get("lizard_tail_used", false)):
		run.flags["lizard_tail_used"] = true
		set_relic_counter("lizard_tail", -2)
		EventBus.relic_triggered.emit("lizard_tail")
		run.hp = maxi(1, int(floor(float(run.max_hp) * 0.5)))
		EventBus.hp_changed.emit(run.hp, run.max_hp, run.hp)
		return true
	return false


func increase_max_hp(amount: int, also_heal: bool = true) -> void:
	if run == null or amount <= 0:
		return
	run.max_hp += amount
	var healed_amt: int = 0
	if also_heal and not has_relic("mark_of_the_bloom"):
		run.hp = mini(run.max_hp, run.hp + amount)
		healed_amt = amount
	EventBus.hp_changed.emit(run.hp, run.max_hp, healed_amt)


func decrease_max_hp(amount: int) -> void:
	if run == null or amount <= 0:
		return
	var old_hp: int = run.hp
	run.max_hp = maxi(1, run.max_hp - amount)
	run.hp = mini(run.hp, run.max_hp)
	EventBus.hp_changed.emit(run.hp, run.max_hp, run.hp - old_hp)


func grant_key(key_type: int) -> bool:
	if run == null:
		return false
	match key_type:
		STS.KeyType.RUBY:
			if run.has_ruby_key:
				return false
			run.has_ruby_key = true
		STS.KeyType.EMERALD:
			if run.has_emerald_key:
				return false
			run.has_emerald_key = true
		STS.KeyType.SAPPHIRE:
			if run.has_sapphire_key:
				return false
			run.has_sapphire_key = true
		_:
			return false
	EventBus.key_obtained.emit(key_type)
	return true


# ==============================================================================
# 稀有度偏移与药水掉落（1:1 保底机制）
# ==============================================================================
func record_card_rarity_roll(rarity: int) -> void:
	if run == null:
		return
	if rarity == STS.CardRarity.COMMON:
		run.card_rarity_offset = mini(STS.CARD_RARITY_OFFSET_MAX, run.card_rarity_offset + 1)
	elif rarity == STS.CardRarity.RARE:
		run.card_rarity_offset = STS.CARD_RARITY_OFFSET_MIN


func roll_card_rarity(is_elite: bool = false, is_boss: bool = false) -> int:
	if is_boss or run == null:
		return STS.CardRarity.RARE
	var roll: int = run.rng.card.randi_range(0, 99)
	var rare_base: int = 10 if is_elite else 3
	var uncommon_chance: int = 40 if is_elite else 37
	var rare_chance: int = maxi(0, rare_base + run.card_rarity_offset)
	var rarity: int = STS.CardRarity.COMMON
	if roll < rare_chance:
		rarity = STS.CardRarity.RARE
	elif roll < rare_base + uncommon_chance + run.card_rarity_offset:
		rarity = STS.CardRarity.UNCOMMON
	record_card_rarity_roll(rarity)
	return rarity


func roll_potion_drop() -> bool:
	if run == null or has_relic("sozu"):
		return false
	if has_relic("white_beast_statue"):
		return true
	var dropped: bool = run.rng.potion.chance_percent(float(run.potion_chance))
	if dropped:
		run.potion_chance = maxi(0, run.potion_chance - STS.POTION_CHANCE_STEP)
	else:
		run.potion_chance = mini(100, run.potion_chance + STS.POTION_CHANCE_STEP)
	return dropped


# ==============================================================================
# 地图推进与跨幕转换
# ==============================================================================
func enter_map_node(node_pos: Vector2i, auto_save: bool = true) -> MapNodeData:
	if run == null or not run.room_completed:
		return null
	var node: MapNodeData = run.get_map_node(node_pos)
	if node == null or not run.get_available_next_nodes().has(node):
		return null

	# 检查是否消耗飞翼靴充能
	if run.is_wing_boots_jump(node_pos) and has_relic("wing_boots"):
		var charges: int = get_relic_counter("wing_boots", 0)
		if charges > 0:
			set_relic_counter("wing_boots", charges - 1)
			EventBus.relic_triggered.emit("wing_boots")

	node.visited = true
	run.current_node_pos = node_pos
	run.visited_nodes.append(node_pos)
	run.floor_num += 1
	run.rng.reseed_floor_streams(run.floor_num)
	run.current_room_type = node.room_type
	run.current_room_data = {"node_pos": [node_pos.x, node_pos.y]}
	run.room_completed = false
	run.is_burning_elite = node.is_burning_elite
	if run.tower_floor == RunState.TowerFloors.COUNT and node.room_type == STS.RoomType.BOSS:
		_assign_tower_final_bosses()

	var path_arr: Variant = run.stats.get("path_taken", [])
	if path_arr is Array:
		(path_arr as Array).append(str(STS.ROOM_TYPE_SYMBOLS.get(node.room_type, "?")))

	# 爬层遗物触发
	if has_relic("maw_bank") and bool(run.flags.get("maw_bank_active", true)):
		EventBus.relic_triggered.emit("maw_bank")
		modify_gold(12)
	if node.room_type == STS.RoomType.EVENT:
		run.stats["mystery_rooms_visited"] = int(run.stats.get("mystery_rooms_visited", 0)) + 1
		if has_relic("ssserpent_head"):
			EventBus.relic_triggered.emit("ssserpent_head")
			modify_gold(50)
	if node.room_type == STS.RoomType.SHOP or node.event_subtype == "trade":
		if has_relic("meal_ticket"):
			EventBus.relic_triggered.emit("meal_ticket")
			heal_player(15)
	elif node.room_type == STS.RoomType.REST:
		if has_relic("eternal_feather"):
			@warning_ignore("integer_division")
			var feather_heal: int = (run.master_deck.size() / 5) * 3
			if feather_heal > 0:
				EventBus.relic_triggered.emit("eternal_feather")
				heal_player(feather_heal)

	if auto_save:
		SaveManager.save_run(run)
	EventBus.floor_changed.emit(run.floor_num)
	EventBus.map_updated.emit()
	EventBus.room_entered.emit(run.current_room_type, run.current_room_data)
	return node


func advance_to_next_act(auto_save: bool = true) -> bool:
	if run == null or not run.can_advance_act():
		return false

	# Boss 战后回复（标准回满，A5+ 回复已损失生命值的 75%）
	var missing_hp: int = maxi(0, run.max_hp - run.hp)
	var heal_ratio: float = STS.get_boss_heal_missing_ratio(run.ascension)
	var heal_amt: int = int(floor(float(missing_hp) * heal_ratio + 0.5))
	if heal_amt > 0:
		heal_player(heal_amt)

	var old_act: int = run.act
	if run.is_tower_campaign():
		run.tower_floor += 1
		run.act = RunState.TowerFloors.act_for(run.tower_floor)
		run.floor_play_seconds = 0.0
	else:
		run.act += 1
		run.floor_num += 1
	run.current_node_pos = Vector2i(-1, -1)
	run.visited_nodes = []
	run.current_room_data.clear()
	run.monster_fights_in_act = 0
	run.recent_monsters = []
	run.recent_elites = []
	run.is_burning_elite = false
	run.defeated_first_a20_boss = false
	run.room_completed = true
	run.reset_event_chances()
	run.rng.reseed_map_for_act(run.tower_floor if run.is_tower_campaign() else run.act)

	_assign_bosses_for_act(run.act)
	_generate_map_for_current_act()

	if auto_save:
		SaveManager.save_run(run)
	if old_act != run.act:
		EventBus.act_changed.emit(run.act)
	EventBus.floor_changed.emit(run.floor_num)
	EventBus.map_updated.emit()
	return true


func _assign_tower_final_bosses() -> void:
	var open_archive: bool = run.has_all_keys()
	var audience: String = RunState.TOWER_FINALE_ID if open_archive else "f12_public_audience"
	if STS.is_double_act3_boss(run.ascension):
		run.boss_id = "f12_boss" if open_archive else "f12_second_boss"
		run.second_boss_id = audience
	else:
		run.boss_id = audience
		run.second_boss_id = ""


func _assign_bosses_for_act(act_num: int) -> void:
	if run == null:
		return
	if run.is_tower_campaign():
		run.boss_id = "f%02d_boss" % run.tower_floor
		run.second_boss_id = ""
		if run.tower_floor == RunState.TowerFloors.COUNT:
			_assign_tower_final_bosses()
		return
	var bosses: Array[String] = DataRegistry.get_boss_ids_for_act(act_num)
	if bosses.is_empty():
		# 兜底官方 Boss ID（当 encounters_data.gd 尚未加载时）
		match act_num:
			1:
				bosses = ["slime_boss", "the_guardian", "hexaghost"]
			2:
				bosses = ["bronze_automaton", "the_champ", "the_collector"]
			3:
				bosses = ["awakened_one", "time_eater", "donu_and_deca"]
			4:
				bosses = ["corrupt_heart"]
	var pool: Array = []
	for bid: String in bosses:
		if not run.boss_pool_used.has(bid):
			pool.append(bid)
	if pool.is_empty():
		for bid: String in bosses:
			pool.append(bid)
	run.rng.monster.shuffle_array(pool)
	run.boss_id = str(pool[0]) if not pool.is_empty() else ""
	run.second_boss_id = ""
	if not run.boss_id.is_empty() and not run.boss_pool_used.has(run.boss_id):
		run.boss_pool_used.append(run.boss_id)

	if act_num == 3 and STS.is_double_act3_boss(run.ascension) and bosses.size() >= 2:
		var others: Array = bosses.duplicate()
		others.erase(run.boss_id)
		run.second_boss_id = str(pool[1]) if pool.size() >= 2 else str(run.rng.monster.pick(others))
		if not run.boss_pool_used.has(run.second_boss_id):
			run.boss_pool_used.append(run.second_boss_id)


func _generate_map_for_current_act() -> void:
	if run.is_tower_campaign():
		var pool: Array[EventDef] = DataRegistry.get_eligible_events(run.act, run.event_pool_floor(), run.gold, run.get_hp_ratio(), run.relics, run.seen_events, false, false, run.tower_floor, true, run.flags.get("storyFlags", {}))
		# Keep the original seeded draw order; append eligible backend additions by stable ID.
		var eligible_ids: Array[String] = []
		for event: EventDef in pool:
			eligible_ids.append(event.id)
		var stories: Array[String] = []
		for id: String in MapGenerator.FloorStories.story_ids(run.tower_floor):
			if eligible_ids.has(id):
				stories.append(id)
				eligible_ids.erase(id)
		stories.append_array(eligible_ids)
		run.act_map = MapGenerator.generate_tower_floor(run.tower_floor, run.ascension, run.rng.map, not run.has_emerald_key, stories)
	else:
		run.act_map = MapGenerator.generate_act_map(run.act, run.ascension, run.rng.map, not run.has_emerald_key)


# ==============================================================================
# 1:1 计分与历史战绩
# ==============================================================================
func calculate_score(victory: bool = false, heart_defeated: bool = false) -> int:
	var result: Dictionary = calculate_score_breakdown(victory, heart_defeated)
	return int(result.get("total", 0))


func calculate_score_breakdown(victory: bool = false, heart_defeated: bool = false) -> Dictionary:
	if run == null:
		return {"total": 0, "breakdown": []}

	var breakdown: Array[Dictionary] = []
	var total: int = 0

	var floor_pts: int = run.floor_num * 5
	breakdown.append({"label": "行动进度 (%d)" % run.floor_num, "points": floor_pts})
	total += floor_pts

	var enemies_killed: int = int(run.stats.get("enemies_killed", 0))
	if enemies_killed > 0:
		var ek_pts: int = enemies_killed * 2
		breakdown.append({"label": "击败敌人 (%d)" % enemies_killed, "points": ek_pts})
		total += ek_pts

	var raw_by_act: Variant = run.stats.get("elites_killed_by_act", {})
	var by_act: Dictionary = raw_by_act as Dictionary if raw_by_act is Dictionary else {}
	var e1: int = int(by_act.get("1", 0))
	var e2: int = int(by_act.get("2", 0))
	var e3: int = int(by_act.get("3", 0))
	if e1 > 0:
		breakdown.append({"label": "底层精英 (%d)" % e1, "points": e1 * 10})
		total += e1 * 10
	if e2 > 0:
		breakdown.append({"label": "中层精英 (%d)" % e2, "points": e2 * 20})
		total += e2 * 20
	if e3 > 0:
		breakdown.append({"label": "高层精英 (%d)" % e3, "points": e3 * 30})
		total += e3 * 30

	var bosses_killed: int = int(run.stats.get("bosses_killed", 0))
	if bosses_killed > 0:
		var b_pts: int = 0
		if bosses_killed >= 1:
			b_pts += 50
		if bosses_killed >= 2:
			b_pts += 100
		if bosses_killed >= 3:
			b_pts += 150
		if bosses_killed >= 4:
			b_pts += 200
		if bosses_killed >= 5:
			b_pts += 250
		breakdown.append({"label": "击败首领 (%d)" % bosses_killed, "points": b_pts})
		total += b_pts

	var perf_elites: int = int(run.stats.get("perfect_elites", 0))
	if perf_elites > 0:
		breakdown.append({"label": "勇者 (%d 次无伤精英)" % perf_elites, "points": perf_elites * 25})
		total += perf_elites * 25

	var perf_bosses: int = int(run.stats.get("perfect_bosses", 0))
	if perf_bosses >= 3:
		breakdown.append({"label": "超越完美 (3 次无伤首领)", "points": 200})
		total += 200
	elif perf_bosses > 0:
		breakdown.append({"label": "完美 (%d 次无伤首领)" % perf_bosses, "points": perf_bosses * 50})
		total += perf_bosses * 50

	if int(run.stats.get("max_single_hit", 0)) >= 99:
		breakdown.append({"label": "伤害溢出", "points": 25})
		total += 25

	# 牌组相关加分
	var deck_size: int = run.master_deck.size()
	if deck_size >= 50:
		breakdown.append({"label": "百科全书 (牌组 >= 50)", "points": 50})
		total += 50
	elif deck_size >= 35:
		breakdown.append({"label": "图书管理员 (牌组 >= 35)", "points": 25})
		total += 25

	var rare_count: int = 0
	var curse_count: int = 0
	var card_counts: Dictionary = {}
	var has_dup_non_starter: bool = false
	for c: CardInstance in run.master_deck:
		var def: CardDef = c.get_def()
		if def != null:
			if def.rarity == STS.CardRarity.RARE:
				rare_count += 1
			if def.type == STS.CardType.CURSE:
				curse_count += 1
			if def.rarity != STS.CardRarity.BASIC:
				var prev: int = int(card_counts.get(c.def_id, 0)) + 1
				card_counts[c.def_id] = prev
				if prev >= 2:
					has_dup_non_starter = true

	if rare_count == 0 and victory:
		breakdown.append({"label": "贫民 (无稀有牌)", "points": 50})
		total += 50
	elif rare_count >= 5:
		breakdown.append({"label": "闪亮 (稀有牌 >= 5)", "points": 50})
		total += 50

	if not has_dup_non_starter and victory and deck_size > 0:
		breakdown.append({"label": "单件配装 (无重复非初始牌)", "points": 100})
		total += 100

	var four_of_a_kind: int = 0
	for k: Variant in card_counts.keys():
		if int(card_counts[k]) >= 4:
			four_of_a_kind += 1
	if four_of_a_kind > 0:
		breakdown.append({"label": "收藏家 (%d 组 4 张同名牌)" % four_of_a_kind, "points": four_of_a_kind * 25})
		total += four_of_a_kind * 25

	if curse_count >= 5:
		breakdown.append({"label": "钢印档案 (思想钢印 >= 5)", "points": 100})
		total += 100

	if run.relics.size() >= 25:
		breakdown.append({"label": "我爱闪亮之物 (遗物 >= 25)", "points": 50})
		total += 50

	var total_gold: int = int(run.stats.get("total_gold_gained", 0))
	if total_gold >= 3000:
		breakdown.append({"label": "挥金如土 (累计信用点 >= 3000)", "points": 75})
		total += 75
	elif total_gold >= 2000:
		breakdown.append({"label": "财源滚滚 (累计信用点 >= 2000)", "points": 50})
		total += 50
	elif total_gold >= 1000:
		breakdown.append({"label": "小有积蓄 (累计信用点 >= 1000)", "points": 25})
		total += 25

	var base_max: int = STS.get_starting_max_hp(run.character_class, run.ascension)
	if run.max_hp - base_max >= 30:
		breakdown.append({"label": "体格健硕 (最大生命 +30)", "points": 50})
		total += 50
	elif run.max_hp - base_max >= 15:
		breakdown.append({"label": "衣食无忧 (最大生命 +15)", "points": 25})
		total += 25

	if int(run.stats.get("mystery_rooms_visited", 0)) >= 15:
		breakdown.append({"label": "现场调查 (事件房间 >= 15)", "points": 25})
		total += 25

	if heart_defeated or bool(run.stats.get("heart_defeated", false)):
		breakdown.append({"label": "解除统治 (击败终产者)", "points": 250})
		total += 250

	if victory and run.ascension > 0:
		var asc_bonus: int = int(round(float(total) * (0.05 * float(run.ascension))))
		breakdown.append({"label": "进阶 %d 加成 (+%d%%)" % [run.ascension, run.ascension * 5], "points": asc_bonus})
		total += asc_bonus

	return {"total": total, "breakdown": breakdown}


func record_run_history(victory: bool) -> Dictionary:
	if run == null:
		return {}
	var entry := _history_entry(victory)
	GameSettings.append_run_history(entry)
	return entry


func _history_entry(victory: bool) -> Dictionary:
	var is_heart: bool = bool(run.stats.get("heart_defeated", false))
	var score_info: Dictionary = calculate_score_breakdown(victory, is_heart)
	var total_score: int = int(score_info.get("total", 0))

	var deck_ids: Array = []
	for c: CardInstance in run.master_deck:
		if c.upgrade_level > 0:
			deck_ids.append("%s+%d" % [c.def_id, c.upgrade_level])
		else:
			deck_ids.append(c.def_id)

	var relic_list: Array = []
	for r: String in run.relics:
		relic_list.append(r)

	var raw_path: Variant = run.stats.get("path_taken", [])
	var path_copy: Array = (raw_path as Array).duplicate() if raw_path is Array else []

	var entry: Dictionary = {
		"timestamp": int(Time.get_unix_time_from_system()),
		"seed_str": run.seed_str,
		"character_class": run.character_class,
		"character_name_cn": STS.get_character_name_cn(run.character_class),
		"ascension": run.ascension,
		"victory": victory,
		"heart_defeated": is_heart,
		"act_reached": run.act,
		"tower_floor": run.tower_floor,
		"location_name_cn": run.get_location_name_cn(),
		"floor_reached": run.floor_num,
		"hp": run.hp,
		"max_hp": run.max_hp,
		"gold": run.gold,
		"score": total_score,
		"score_breakdown": score_info.get("breakdown", []),
		"killed_by": str(run.stats.get("killed_by", "")),
		"boss_id": run.boss_id,
		"play_time_sec": float(run.stats.get("play_time_sec", 0.0)),
		"enemies_killed": int(run.stats.get("enemies_killed", 0)),
		"elites_killed": int(run.stats.get("elites_killed", 0)),
		"bosses_killed": int(run.stats.get("bosses_killed", 0)),
		"total_damage_dealt": int(run.stats.get("total_damage_dealt", 0)),
		"total_turns": int(run.stats.get("total_turns", 0)),
		"master_deck": deck_ids,
		"relics": relic_list,
		"path_taken": path_copy,
		"neow_bonus": run.neow_bonus,
		"extracted": bool(run.flags.get("extracted", false)),
		"recovered_blueprint": str(run.flags.get("recovered_blueprint", "")),
		"banked_salvage": int(run.stats.get("banked_salvage", 0)),
	}
	if run.is_tower_campaign():
		var impact := victory and run.tower_floor == RunState.TowerFloors.COUNT
		entry["narrativeFloor"] = RunState.TowerFloors.state_at(run.tower_floor, run.current_node_pos.y, true) if impact else run.narrative_floor_state()
		entry["meteorImpact"] = impact
	return entry
