class_name RewardGenerator
extends RefCounted
## 1:1 《杀戮尖塔》奖励生成器：
## - 卡牌稀有度保底（card_rarity_offset: -5..+40，普通+1，稀有重置-5）
## - 药水滚动掉落（40%起，掉-10%，未掉+10%；白兽雕像必掉，添水禁掉）
## - 金币、遗物（不重复 seen_relics，空池降级 circlet）、黑星双精英遗物、火焰精英绿钥匙
## - 宝箱小/中/大概率、俄罗斯套娃双遗物、蓝钥匙
## - 未知房间（?）概率追踪滚动

const NORMAL_RARE_CHANCE: int = 3
const NORMAL_UNCOMMON_CHANCE: int = 37
const ELITE_RARE_CHANCE: int = 10
const ELITE_UNCOMMON_CHANCE: int = 40

const POTION_COMMON_WEIGHT: int = 65
const POTION_UNCOMMON_WEIGHT: int = 25

const RELIC_COMMON_WEIGHT: int = 50
const RELIC_UNCOMMON_WEIGHT: int = 33

const CHEST_SMALL_CHANCE: int = 50
const CHEST_MEDIUM_CHANCE: int = 33

const BASE_EVENT_MONSTER_CHANCE: float = 0.10
const BASE_EVENT_SHOP_CHANCE: float = 0.03
const BASE_EVENT_TREASURE_CHANCE: float = 0.02


static func _resolve_registry(registry: Node = null) -> Node:
	if registry != null:
		return registry
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree:
		var tree: SceneTree = loop as SceneTree
		if tree.root != null:
			return tree.root.get_node_or_null("DataRegistry")
	return null


# ==============================================================================
# 1:1 卡牌奖励与稀有度保底算法
# ==============================================================================
static func get_card_reward_count(run: RunState) -> int:
	var count: int = 3
	if run == null:
		return count
	if run.has_relic("question_card"):
		count += 1
	if run.has_relic("busted_crown"):
		count -= 2
	return maxi(1, count)


static func roll_card_rarity(run: RunState, is_elite: bool = false, is_boss: bool = false) -> int:
	if is_boss or run == null:
		return STS.CardRarity.RARE
	var card_rng: SpireRng = run.rng.card
	var roll: int = card_rng.randi_range(0, 99)
	var rare_base: int = ELITE_RARE_CHANCE if is_elite else NORMAL_RARE_CHANCE
	var uncommon_chance: int = ELITE_UNCOMMON_CHANCE if is_elite else NORMAL_UNCOMMON_CHANCE
	var rare_chance: int = maxi(0, rare_base + run.card_rarity_offset)

	var rarity: int = STS.CardRarity.COMMON
	if roll < rare_chance:
		rarity = STS.CardRarity.RARE
		run.card_rarity_offset = STS.CARD_RARITY_OFFSET_MIN
	elif roll < rare_base + uncommon_chance + run.card_rarity_offset:
		rarity = STS.CardRarity.UNCOMMON
	else:
		rarity = STS.CardRarity.COMMON
		run.card_rarity_offset = mini(STS.CARD_RARITY_OFFSET_MAX, run.card_rarity_offset + 1)
	return rarity


static func should_egg_upgrade(run: RunState, def: CardDef) -> bool:
	if run == null or def == null:
		return false
	if def.type == STS.CardType.ATTACK and run.has_relic("molten_egg"):
		return true
	if def.type == STS.CardType.SKILL and run.has_relic("toxic_egg"):
		return true
	if def.type == STS.CardType.POWER and run.has_relic("frozen_egg"):
		return true
	return false


static func should_upgrade_reward_card(
	run: RunState,
	def: CardDef,
	allow_act_upgrade: bool = true
) -> bool:
	if run == null or def == null:
		return false
	if def.type == STS.CardType.STATUS or def.type == STS.CardType.CURSE:
		return false
	if should_egg_upgrade(run, def):
		return true
	# 1:1 原版规则：Act 2/3 升级率仅对普通与罕见牌生效（稀有牌仅受三蛋升级）
	if allow_act_upgrade and def.rarity != STS.CardRarity.RARE:
		var chance: float = STS.get_upgraded_card_chance(run.act, run.ascension)
		if chance > 0.0 and run.rng.card.chance(chance):
			return true
	return false


static func generate_card_reward(
	run: RunState,
	is_elite: bool = false,
	is_boss: bool = false,
	count_override: int = -1,
	registry: Node = null
) -> Array[CardInstance]:
	var out: Array[CardInstance] = []
	var reg: Node = _resolve_registry(registry)
	if run == null or reg == null:
		return out

	var count: int = count_override if count_override > 0 else get_card_reward_count(run)
	var picked_ids: Array[String] = []
	var use_prismatic: bool = run.has_relic("prismatic_shard")
	var offer_element: bool = count >= 2 and not is_boss and run.flags.has("card_style")

	for _i: int in range(count):
		var rarity: int = roll_card_rarity(run, is_elite, is_boss)
		var def: CardDef = _pick_unique_class_card(reg, run, rarity, picked_ids, use_prismatic, offer_element)
		if def == null:
			continue
		if def.has_tag("shared_element"):
			offer_element = false
		picked_ids.append(def.id)
		var up_lv: int = 1 if should_upgrade_reward_card(run, def, not is_boss) else 0
		var inst: CardInstance = _create_card_instance(reg, def, up_lv)
		out.append(inst)

	return out


static func generate_colorless_card_reward(
	run: RunState,
	count_override: int = -1,
	registry: Node = null
) -> Array[CardInstance]:
	var out: Array[CardInstance] = []
	var reg: Node = _resolve_registry(registry)
	if run == null or reg == null:
		return out

	var count: int = count_override if count_override > 0 else get_card_reward_count(run)
	var picked_ids: Array[String] = []

	for _i: int in range(count):
		# 原版无色牌奖励：30% 稀有 / 70% 罕见
		var rarity: int = STS.CardRarity.RARE if run.rng.card.chance(0.30) else STS.CardRarity.UNCOMMON
		var def: CardDef = _pick_unique_colorless_card(reg, run.rng.card, rarity, picked_ids, run.uses_chassis_cards())
		if def == null:
			continue
		picked_ids.append(def.id)
		var up_lv: int = 1 if should_upgrade_reward_card(run, def, true) else 0
		out.append(_create_card_instance(reg, def, up_lv))
	return out


static func _pick_unique_class_card(
	reg: Node,
	run: RunState,
	target_rarity: int,
	exclude_ids: Array[String],
	use_prismatic: bool,
	prefer_element: bool
) -> CardDef:
	var fallback_order: Array[int] = [target_rarity]
	for r: int in [STS.CardRarity.UNCOMMON, STS.CardRarity.COMMON, STS.CardRarity.RARE]:
		if not fallback_order.has(r):
			fallback_order.append(r)

	for rarity: int in fallback_order:
		var pool: Array = []
		if use_prismatic:
			for cls: int in [
				STS.CharacterClass.IRONCLAD,
				STS.CharacterClass.SILENT,
				STS.CharacterClass.DEFECT,
				STS.CharacterClass.WATCHER,
			]:
				var raw_cls: Variant = reg.call("get_reward_card_pool", cls, rarity, run.uses_chassis_cards(), run.uses_runner_cards())
				if raw_cls is Array:
					for item: Variant in raw_cls as Array:
						if item is CardDef:
							var cdef: CardDef = item as CardDef
							if not exclude_ids.has(cdef.id) and not pool.has(cdef):
								pool.append(cdef)
		else:
			var raw_pool: Variant = reg.call("get_reward_card_pool", run.character_class, rarity, run.uses_chassis_cards(), run.uses_runner_cards())
			if raw_pool is Array:
				for item: Variant in raw_pool as Array:
					if item is CardDef:
						var cdef: CardDef = item as CardDef
						if not exclude_ids.has(cdef.id):
							pool.append(cdef)
		if prefer_element:
			var elemental: Array = pool.filter(func(def: CardDef) -> bool: return def.has_tag("shared_element"))
			if not elemental.is_empty():
				return run.rng.card.pick(elemental) as CardDef
		if not pool.is_empty():
			return run.rng.card.pick(pool) as CardDef
	return null


static func _pick_unique_colorless_card(
	reg: Node,
	rng: SpireRng,
	target_rarity: int,
	exclude_ids: Array[String],
	chassis_cards: bool
) -> CardDef:
	var order: Array[int] = [target_rarity]
	var alt: int = STS.CardRarity.UNCOMMON if target_rarity == STS.CardRarity.RARE else STS.CardRarity.RARE
	order.append(alt)
	order.append(-1)
	for rarity: int in order:
		var raw_pool: Variant = reg.call("get_colorless_pool", rarity, true, chassis_cards)
		var pool: Array = []
		if raw_pool is Array:
			for item: Variant in raw_pool as Array:
				if item is CardDef:
					var cdef: CardDef = item as CardDef
					if not exclude_ids.has(cdef.id):
						pool.append(cdef)
		if not pool.is_empty():
			return rng.pick(pool) as CardDef
	return null


static func _create_card_instance(reg: Node, def: CardDef, upgrade_level: int) -> CardInstance:
	if reg.has_method("create_card_instance"):
		var raw: Variant = reg.call("create_card_instance", def.id, upgrade_level)
		if raw is CardInstance:
			return raw as CardInstance
	var inst: CardInstance = CardInstance.new(def.id, upgrade_level)
	inst.set_def_cache(def)
	return inst


# ==============================================================================
# 1:1 药水掉落滚动概率
# ==============================================================================
static func roll_potion_drop(run: RunState) -> bool:
	if run == null:
		return false
	# 添水（sozu）：禁止获得药水
	if run.has_relic("sozu"):
		return false
	# 白兽雕像（white_beast_statue）：战后必掉药水（不消耗滚动概率）
	if run.has_relic("white_beast_statue"):
		return true
	var roll: int = run.rng.potion.randi_range(0, 99)
	var dropped: bool = roll < run.potion_chance
	if dropped:
		run.potion_chance = maxi(0, run.potion_chance - STS.POTION_CHANCE_STEP)
	else:
		run.potion_chance = mini(100, run.potion_chance + STS.POTION_CHANCE_STEP)
	return dropped


static func roll_potion_rarity(rng: SpireRng) -> int:
	if rng == null:
		return STS.PotionRarity.COMMON
	var roll: int = rng.randi_range(0, 99)
	if roll < POTION_COMMON_WEIGHT:
		return STS.PotionRarity.COMMON
	if roll < POTION_COMMON_WEIGHT + POTION_UNCOMMON_WEIGHT:
		return STS.PotionRarity.UNCOMMON
	return STS.PotionRarity.RARE


static func roll_random_potion(
	run: RunState,
	rng_override: SpireRng = null,
	rarity_override: int = -1,
	registry: Node = null
) -> String:
	var reg: Node = _resolve_registry(registry)
	if run == null or reg == null:
		return ""
	var rng: SpireRng = rng_override if rng_override != null else run.rng.potion
	var target_rarity: int = rarity_override if rarity_override != -1 else roll_potion_rarity(rng)

	var order: Array[int] = [target_rarity]
	for r: int in [STS.PotionRarity.COMMON, STS.PotionRarity.UNCOMMON, STS.PotionRarity.RARE, -1]:
		if not order.has(r):
			order.append(r)

	for rarity: int in order:
		var raw_pool: Variant = reg.call("get_potions_filtered", rarity, run.character_class)
		if raw_pool is Array and not (raw_pool as Array).is_empty():
			var pdef: PotionDef = rng.pick(raw_pool as Array) as PotionDef
			if pdef != null:
				return pdef.id
	return ""


# ==============================================================================
# 1:1 金币奖励
# ==============================================================================
static func roll_combat_gold(run: RunState, room_type: int) -> int:
	if run == null or run.has_relic("ectoplasm"):
		return 0
	var rng: SpireRng = run.rng.treasure
	var gold: int = 0
	match room_type:
		STS.RoomType.MONSTER:
			gold = rng.randi_range(10, 20)
		STS.RoomType.ELITE:
			gold = rng.randi_range(25, 35)
		STS.RoomType.BOSS:
			if run.act >= 4:
				return 0
			gold = rng.randi_range(95, 105)
			var boss_mult: float = STS.get_boss_gold_multiplier(run.ascension)
			if boss_mult < 1.0:
				gold = int(round(float(gold) * boss_mult))
		_:
			gold = rng.randi_range(10, 20)
	if gold > 0 and run.has_relic("golden_idol"):
		gold = int(round(float(gold) * 1.25))
	return maxi(0, gold)


# ==============================================================================
# 1:1 遗物抽取（不重复 seen_relics，空池降级 circlet）
# ==============================================================================
static func roll_relic_tier(rng: SpireRng) -> int:
	if rng == null:
		return STS.RelicTier.COMMON
	var roll: int = rng.randi_range(0, 99)
	if roll < RELIC_COMMON_WEIGHT:
		return STS.RelicTier.COMMON
	if roll < RELIC_COMMON_WEIGHT + RELIC_UNCOMMON_WEIGHT:
		return STS.RelicTier.UNCOMMON
	return STS.RelicTier.RARE


static func roll_relic(
	run: RunState,
	tier: int = -1,
	mark_seen: bool = true,
	extra_exclude: Array[String] = [],
	rng_override: SpireRng = null,
	registry: Node = null
) -> String:
	var reg: Node = _resolve_registry(registry)
	if run == null or reg == null:
		return "circlet"

	var rng: SpireRng = rng_override if rng_override != null else run.rng.relic
	var start_tier: int = tier if tier != -1 else roll_relic_tier(rng)

	var exclude: Array[String] = []
	# 网格里的房型已知，相邻移动也没有可以跨越的路线连线。
	if run.is_room_grid():
		exclude.assign(["wing_boots", "juzu_bracelet", "tiny_chest"])
	for sid: String in run.seen_relics:
		if not exclude.has(sid):
			exclude.append(sid)
	for oid: String in run.relics:
		if not exclude.has(oid):
			exclude.append(oid)
	for eid: String in extra_exclude:
		if not exclude.has(eid):
			exclude.append(eid)

	var tier_chain: Array[int] = _build_relic_fallback_chain(start_tier)
	for t: int in tier_chain:
		var raw_pool: Variant = reg.call(
			"get_relics_by_tier",
			t,
			run.character_class,
			run.act,
			exclude,
			run.relics
		)
		var pool: Array = []
		if raw_pool is Array:
			for item: Variant in raw_pool as Array:
				if item is RelicDef:
					var rdef: RelicDef = item as RelicDef
					# 确保需要替换初始遗物的 Boss 遗物仅在玩家持有原遗物时出现
					if not rdef.replaces_relic.is_empty() and not run.has_relic(rdef.replaces_relic):
						continue
					pool.append(rdef)
		if not pool.is_empty():
			var picked: RelicDef = rng.pick(pool) as RelicDef
			if picked != null:
				if mark_seen and not run.seen_relics.has(picked.id):
					run.seen_relics.append(picked.id)
				return picked.id
	return "circlet"


static func _build_relic_fallback_chain(start_tier: int) -> Array[int]:
	match start_tier:
		STS.RelicTier.COMMON:
			return [STS.RelicTier.COMMON, STS.RelicTier.UNCOMMON, STS.RelicTier.RARE]
		STS.RelicTier.UNCOMMON:
			return [STS.RelicTier.UNCOMMON, STS.RelicTier.RARE]
		STS.RelicTier.RARE:
			return [STS.RelicTier.RARE]
		STS.RelicTier.SHOP:
			return [STS.RelicTier.SHOP, STS.RelicTier.COMMON, STS.RelicTier.UNCOMMON, STS.RelicTier.RARE]
		STS.RelicTier.BOSS:
			return [STS.RelicTier.BOSS]
	return [start_tier]


## 生成 Boss 宝箱 3 选 1 遗物（空池时补位 circlet）。
static func roll_boss_relics(
	run: RunState,
	count: int = 3,
	mark_seen: bool = true,
	registry: Node = null
) -> Array[String]:
	var out: Array[String] = []
	var local_exclude: Array[String] = []
	for _i: int in range(count):
		var rid: String = roll_relic(run, STS.RelicTier.BOSS, mark_seen, local_exclude, null, registry)
		out.append(rid)
		if rid != "circlet":
			local_exclude.append(rid)
	return out


# ==============================================================================
# 完整战后奖励包生成
# ==============================================================================
static func generate_combat_rewards(
	run: RunState,
	room_type: int,
	is_burning_elite: bool = false,
	stolen_gold: int = 0,
	bonus_relic: String = "",
	no_card_reward: bool = false,
	registry: Node = null
) -> Dictionary:
	var reg: Node = _resolve_registry(registry)
	var is_elite: bool = room_type == STS.RoomType.ELITE
	var is_boss: bool = room_type == STS.RoomType.BOSS
	var is_monster: bool = room_type == STS.RoomType.MONSTER

	var items: Array[Dictionary] = []
	var gold_amt: int = roll_combat_gold(run, room_type)
	if gold_amt > 0:
		items.append({
			"kind": "gold",
			"amount": gold_amt,
			"label_cn": "%d CR" % gold_amt,
			"claimed": false,
		})

	var returned_stolen: int = maxi(0, stolen_gold)
	if run != null and run.has_relic("ectoplasm"):
		returned_stolen = 0
	if returned_stolen > 0:
		items.append({
			"kind": "stolen_gold",
			"amount": returned_stolen,
			"label_cn": "夺回 %d CR" % returned_stolen,
			"claimed": false,
		})

	# 遗物掉落（精英必掉 1 件，黑星掉 2 件；事件战可附带专属 bonus_relic）
	var relic_ids: Array[String] = []
	if is_elite and run != null:
		var elite_relic_count: int = 2 if run.has_relic("black_star") else 1
		for _i: int in range(elite_relic_count):
			var rid: String = roll_relic(run, -1, true, [], null, reg)
			relic_ids.append(rid)
			items.append({
				"kind": "relic",
				"relic_id": rid,
				"label_cn": _get_relic_name_cn(reg, rid),
				"claimed": false,
			})
	if not bonus_relic.is_empty():
		relic_ids.append(bonus_relic)
		if run != null and not run.seen_relics.has(bonus_relic):
			run.seen_relics.append(bonus_relic)
		items.append({
			"kind": "relic",
			"relic_id": bonus_relic,
			"label_cn": _get_relic_name_cn(reg, bonus_relic),
			"claimed": false,
		})

	# 药水掉落（Act 4 最终 Boss 不掉奖励）
	var potion_id: String = ""
	if run != null and not (is_boss and run.act >= 4):
		if roll_potion_drop(run):
			potion_id = roll_random_potion(run, null, -1, reg)
			if not potion_id.is_empty():
				items.append({
					"kind": "potion",
					"potion_id": potion_id,
					"label_cn": _get_potion_name_cn(reg, potion_id),
					"claimed": false,
				})

	# 卡牌奖励（祈祷轮在普通怪战额外给 1 包卡牌）
	var card_packs: Array = []
	if not no_card_reward and run != null and (not is_boss or run.act < 4 or run.uses_typed_rooms()):
		var pack_count: int = 2 if (is_monster and run.has_relic("prayer_wheel")) else 1
		for _p: int in range(pack_count):
			var pack: Array[CardInstance] = generate_card_reward(run, is_elite, is_boss, -1, reg)
			if not pack.is_empty():
				card_packs.append(pack)
				items.append({
					"kind": "card",
					"cards": pack,
					"label_cn": "添加一张牌到你的牌组",
					"claimed": false,
				})

	# 火焰精英掉落绿宝石钥匙（仅在尚未持有时）
	var has_emerald: bool = false
	if is_burning_elite and run != null and not run.has_emerald_key:
		has_emerald = true
		items.append({
			"kind": "emerald_key",
			"key_type": STS.KeyType.EMERALD,
			"label_cn": STS.get_key_name_cn(STS.KeyType.EMERALD),
			"claimed": false,
		})

	return {
		"room_type": room_type,
		"gold": gold_amt,
		"stolen_gold": returned_stolen,
		"relics": relic_ids,
		"potion": potion_id,
		"card_packs": card_packs,
		"emerald_key": has_emerald,
		"can_singing_bowl": run != null and run.has_relic("singing_bowl"),
		"items": items,
	}


# ==============================================================================
# 1:1 宝箱奖励（小 50% / 中 33% / 大 17% + 蓝宝石钥匙）
# ==============================================================================
static func generate_chest_rewards(
	run: RunState,
	size_override: String = "",
	registry: Node = null
) -> Dictionary:
	var reg: Node = _resolve_registry(registry)
	if run == null:
		return {"chest_size": "small", "gold": 0, "relics": [], "sapphire_key_available": false, "items": []}

	var t_rng: SpireRng = run.rng.treasure
	var chest_size: String = size_override
	if chest_size.is_empty():
		var size_roll: int = t_rng.randi_range(0, 99)
		if size_roll < CHEST_SMALL_CHANCE:
			chest_size = "small"
		elif size_roll < CHEST_SMALL_CHANCE + CHEST_MEDIUM_CHANCE:
			chest_size = "medium"
		else:
			chest_size = "large"

	var chest_name_cn: String = "小型物资箱"
	var gold_chance: int = 50
	var gold_min: int = 23
	var gold_max: int = 28
	var relic_tier: int = STS.RelicTier.COMMON
	var tier_roll: int = t_rng.randi_range(0, 99)

	match chest_size:
		"small":
			chest_name_cn = "小型物资箱"
			gold_chance = 50
			gold_min = 23
			gold_max = 28
			relic_tier = STS.RelicTier.COMMON if tier_roll < 75 else STS.RelicTier.UNCOMMON
		"medium":
			chest_name_cn = "中型物资箱"
			gold_chance = 35
			gold_min = 45
			gold_max = 55
			if tier_roll < 35:
				relic_tier = STS.RelicTier.COMMON
			elif tier_roll < 85:
				relic_tier = STS.RelicTier.UNCOMMON
			else:
				relic_tier = STS.RelicTier.RARE
		"large":
			chest_name_cn = "大型物资箱"
			gold_chance = 50
			gold_min = 68
			gold_max = 83
			relic_tier = STS.RelicTier.UNCOMMON if tier_roll < 75 else STS.RelicTier.RARE

	var items: Array[Dictionary] = []
	var gold_amt: int = 0
	if not run.has_relic("ectoplasm") and t_rng.randi_range(0, 99) < gold_chance:
		gold_amt = t_rng.randi_range(gold_min, gold_max)
		if run.has_relic("golden_idol"):
			gold_amt = int(round(float(gold_amt) * 1.25))
		items.append({
			"kind": "gold",
			"amount": gold_amt,
			"label_cn": "%d CR" % gold_amt,
			"claimed": false,
		})

	var relics_out: Array[String] = []
	var hungry_face_eaten: bool = (
		run.has_relic("nloths_hungry_face")
		and run.get_relic_counter("nloths_hungry_face", 1) > 0
	)
	var sapphire_available: bool = not run.has_sapphire_key

	if not hungry_face_eaten:
		var primary_relic: String = roll_relic(run, relic_tier, true, [], null, reg)
		relics_out.append(primary_relic)
		items.append({
			"kind": "relic",
			"relic_id": primary_relic,
			"label_cn": _get_relic_name_cn(reg, primary_relic),
			"linked_sapphire_key": sapphire_available,
			"claimed": false,
		})
	if sapphire_available:
		items.append({
			"kind": "sapphire_key",
			"key_type": STS.KeyType.SAPPHIRE,
			"label_cn": STS.get_key_name_cn(STS.KeyType.SAPPHIRE),
			"linked_relic_index": 0 if not relics_out.is_empty() else -1,
			"claimed": false,
		})

	# 俄罗斯套娃（matryoshka）：额外掉落 1 件普通(75%)/罕见(25%)遗物
	var triggered_matryoshka: bool = false
	if run.has_relic("matryoshka") and run.get_relic_counter("matryoshka", 0) > 0:
		triggered_matryoshka = true
		var extra_tier: int = STS.RelicTier.COMMON if t_rng.randi_range(0, 99) < 75 else STS.RelicTier.UNCOMMON
		var extra_relic: String = roll_relic(run, extra_tier, true, [], null, reg)
		relics_out.append(extra_relic)
		items.append({
			"kind": "relic",
			"relic_id": extra_relic,
			"label_cn": _get_relic_name_cn(reg, extra_relic),
			"linked_sapphire_key": false,
			"claimed": false,
		})

	return {
		"chest_size": chest_size,
		"chest_name_cn": chest_name_cn,
		"gold": gold_amt,
		"relics": relics_out,
		"sapphire_key_available": sapphire_available,
		"hungry_face_eaten": hungry_face_eaten,
		"triggered_matryoshka": triggered_matryoshka,
		"cursed_key_active": run.has_relic("cursed_key"),
		"items": items,
	}


# ==============================================================================
# 1:1 未知房间（?）滚动概率
# ==============================================================================
static func roll_unknown_room_type(run: RunState) -> int:
	if run == null:
		return STS.RoomType.EVENT
	# 小宝箱（tiny_chest）：每第 4 个未知房间必为宝箱
	if run.has_relic("tiny_chest"):
		var count: int = run.get_relic_counter("tiny_chest", 0) + 1
		if count >= 4:
			run.set_relic_counter("tiny_chest", 0)
			return STS.RoomType.TREASURE
		run.set_relic_counter("tiny_chest", count)

	var roll: float = run.rng.event.randf()
	var m_chance: float = 0.0 if run.has_relic("juzu_bracelet") else run.event_monster_chance
	var s_chance: float = run.event_shop_chance
	var t_chance: float = run.event_treasure_chance

	var result: int = STS.RoomType.EVENT
	if roll < m_chance:
		result = STS.RoomType.MONSTER
		run.event_monster_chance = BASE_EVENT_MONSTER_CHANCE
		run.event_shop_chance += BASE_EVENT_SHOP_CHANCE
		run.event_treasure_chance += BASE_EVENT_TREASURE_CHANCE
	elif roll < m_chance + s_chance:
		result = STS.RoomType.SHOP
		run.event_monster_chance += BASE_EVENT_MONSTER_CHANCE
		run.event_shop_chance = BASE_EVENT_SHOP_CHANCE
		run.event_treasure_chance += BASE_EVENT_TREASURE_CHANCE
	elif roll < m_chance + s_chance + t_chance:
		result = STS.RoomType.TREASURE
		run.event_monster_chance += BASE_EVENT_MONSTER_CHANCE
		run.event_shop_chance += BASE_EVENT_SHOP_CHANCE
		run.event_treasure_chance = BASE_EVENT_TREASURE_CHANCE
	else:
		result = STS.RoomType.EVENT
		run.event_monster_chance += BASE_EVENT_MONSTER_CHANCE
		run.event_shop_chance += BASE_EVENT_SHOP_CHANCE
		run.event_treasure_chance += BASE_EVENT_TREASURE_CHANCE
	return result


static func _get_relic_name_cn(reg: Node, relic_id: String) -> String:
	if reg != null and reg.has_method("get_relic"):
		var rdef: Variant = reg.call("get_relic", relic_id)
		if rdef is RelicDef:
			return (rdef as RelicDef).name_cn
	return relic_id


static func _get_potion_name_cn(reg: Node, potion_id: String) -> String:
	if reg != null and reg.has_method("get_potion"):
		var pdef: Variant = reg.call("get_potion", potion_id)
		if pdef is PotionDef:
			return (pdef as PotionDef).name_cn
	return potion_id
