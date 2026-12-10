class_name ShopGenerator
extends RefCounted
## 1:1 《杀戮尖塔》商人货架生成器：
## - 5 张职业牌（2 攻击、2 技能、1 能力，随机 1 张打 5 折 on_sale=true）
## - 2 张无色牌（1 罕见、1 稀有）
## - 3 件遗物（2 普通池 + 1 商店专属池）
## - 3 瓶药水
## - 删牌服务（初始 75 金每次 +25；微笑面具固定 50 金）
## - A16 +10% 涨价 × 会员卡 0.5 × 送货员 0.8（叠乘 0.4 折！）+ 送货员即时补货 restock_item

# 职业牌稀有度权重（1:1 原版：普通 54% / 罕见 37% / 稀有 9%）
const SHOP_CARD_COMMON_WEIGHT: int = 54
const SHOP_CARD_UNCOMMON_WEIGHT: int = 37

# 商店普通池遗物权重（1:1 原版：普通 48% / 罕见 35% / 稀有 17%）
const SHOP_RELIC_COMMON_WEIGHT: int = 48
const SHOP_RELIC_UNCOMMON_WEIGHT: int = 35

# 基础价格区间（原版基准 × [0.9..1.1] 或 [0.95..1.05]）
const CLASS_CARD_PRICE_RANGES: Dictionary = {
	STS.CardRarity.COMMON: Vector2i(45, 55),
	STS.CardRarity.UNCOMMON: Vector2i(68, 82),
	STS.CardRarity.RARE: Vector2i(135, 165),
}

const COLORLESS_CARD_PRICE_RANGES: Dictionary = {
	STS.CardRarity.UNCOMMON: Vector2i(81, 99),
	STS.CardRarity.RARE: Vector2i(162, 198),
}

const RELIC_PRICE_RANGES: Dictionary = {
	STS.RelicTier.COMMON: Vector2i(143, 157),
	STS.RelicTier.UNCOMMON: Vector2i(238, 262),
	STS.RelicTier.RARE: Vector2i(285, 315),
	STS.RelicTier.SHOP: Vector2i(143, 157),
	STS.RelicTier.SPECIAL: Vector2i(143, 157),
}

const POTION_PRICE_RANGES: Dictionary = {
	STS.PotionRarity.COMMON: Vector2i(48, 52),
	STS.PotionRarity.UNCOMMON: Vector2i(72, 78),
	STS.PotionRarity.RARE: Vector2i(95, 105),
}

const MEMBERSHIP_CARD_MULT: float = 0.5
const COURIER_MULT: float = 0.8
const ON_SALE_MULT: float = 0.5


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
# 价格计算（A16 +10% × 特价 0.5 × 会员卡 0.5 × 送货员 0.8）
# ==============================================================================
static func get_discount_multiplier(run: RunState) -> float:
	var mult: float = 1.0
	if run == null:
		return mult
	if run.has_relic("membership_card"):
		mult *= MEMBERSHIP_CARD_MULT
	if run.has_relic("the_courier"):
		mult *= COURIER_MULT
	return mult


static func apply_price_modifiers(base_price: int, run: RunState, on_sale: bool = false) -> int:
	var p: float = float(maxi(0, base_price))
	if run != null:
		p *= STS.get_shop_price_multiplier(run.ascension)
	if on_sale:
		p *= ON_SALE_MULT
	if run != null:
		if run.has_relic("membership_card"):
			p *= MEMBERSHIP_CARD_MULT
		if run.has_relic("the_courier"):
			p *= COURIER_MULT
	return maxi(0, int(floor(p)))


static func get_pre_discount_price(base_price: int, run: RunState) -> int:
	var p: float = float(maxi(0, base_price))
	if run != null:
		p *= STS.get_shop_price_multiplier(run.ascension)
	return maxi(0, int(floor(p)))


static func get_card_remove_cost(run: RunState) -> int:
	if run == null:
		return STS.BASE_CARD_REMOVE_COST
	return run.get_card_remove_cost()


static func roll_base_card_price(rarity: int, is_colorless: bool, rng: SpireRng) -> int:
	var table: Dictionary = COLORLESS_CARD_PRICE_RANGES if is_colorless else CLASS_CARD_PRICE_RANGES
	var fallback: Vector2i = Vector2i(81, 99) if is_colorless else Vector2i(45, 55)
	var raw: Variant = table.get(rarity, fallback)
	var r: Vector2i = raw as Vector2i if raw is Vector2i else fallback
	return rng.randi_range(r.x, r.y) if rng != null else r.x


static func roll_base_relic_price(tier: int, rng: SpireRng) -> int:
	var raw: Variant = RELIC_PRICE_RANGES.get(tier, Vector2i(143, 157))
	var r: Vector2i = raw as Vector2i if raw is Vector2i else Vector2i(143, 157)
	return rng.randi_range(r.x, r.y) if rng != null else r.x


static func roll_base_potion_price(rarity: int, rng: SpireRng) -> int:
	var raw: Variant = POTION_PRICE_RANGES.get(rarity, Vector2i(48, 52))
	var r: Vector2i = raw as Vector2i if raw is Vector2i else Vector2i(48, 52)
	return rng.randi_range(r.x, r.y) if rng != null else r.x


# ==============================================================================
# 完整商店货架生成
# ==============================================================================
static func generate_shop_inventory(run: RunState, registry: Node = null) -> Dictionary:
	var reg: Node = _resolve_registry(registry)
	if run == null:
		return {
			"class_cards": [],
			"colorless_cards": [],
			"relics": [],
			"potions": [],
			"purge_available": true,
			"purge_cost": STS.BASE_CARD_REMOVE_COST,
			"purge_base_cost": STS.BASE_CARD_REMOVE_COST,
		}

	var m_rng: SpireRng = run.rng.merchant
	var used_card_ids: Array[String] = []

	# 1. 5 张职业牌（2 攻击、2 技能、1 能力）
	var class_slots: Array[int] = [
		STS.CardType.ATTACK,
		STS.CardType.ATTACK,
		STS.CardType.SKILL,
		STS.CardType.SKILL,
		STS.CardType.POWER,
	]
	var class_cards: Array[Dictionary] = []
	for slot_idx: int in range(class_slots.size()):
		var ctype: int = class_slots[slot_idx]
		var entry: Dictionary = _roll_class_card_entry(run, reg, m_rng, ctype, used_card_ids, false)
		if not entry.is_empty():
			var cid: String = str(entry.get("card_id", ""))
			if not cid.is_empty():
				used_card_ids.append(cid)
			class_cards.append(entry)

	# 随机 1 张职业牌打 5 折（on_sale = true）
	if not class_cards.is_empty():
		var sale_idx: int = m_rng.randi_range(0, class_cards.size() - 1)
		var sale_item: Dictionary = class_cards[sale_idx]
		sale_item["on_sale"] = true
		var base_p: int = int(sale_item.get("base_price", 50))
		sale_item["price"] = apply_price_modifiers(base_p, run, true)
		class_cards[sale_idx] = sale_item

	# 2. 2 张无色牌（1 罕见、1 稀有）
	var colorless_cards: Array[Dictionary] = []
	var colorless_rarities: Array[int] = [STS.CardRarity.UNCOMMON, STS.CardRarity.RARE]
	for crarity: int in colorless_rarities:
		var c_entry: Dictionary = _roll_colorless_card_entry(run, reg, m_rng, crarity, used_card_ids)
		if not c_entry.is_empty():
			var cid: String = str(c_entry.get("card_id", ""))
			if not cid.is_empty():
				used_card_ids.append(cid)
			colorless_cards.append(c_entry)

	# 3. 3 件遗物（2 普通池 + 1 商店专属）
	var relics_out: Array[Dictionary] = []
	for r_slot: int in range(3):
		var is_shop_slot: bool = (r_slot == 2)
		var r_entry: Dictionary = _roll_relic_entry(run, reg, m_rng, is_shop_slot, [])
		relics_out.append(r_entry)

	# 4. 3 瓶药水
	var potions_out: Array[Dictionary] = []
	for _p_slot: int in range(3):
		var p_entry: Dictionary = _roll_potion_entry(run, reg, m_rng)
		if not p_entry.is_empty():
			potions_out.append(p_entry)

	var purge_base: int = (
		STS.SMILING_MASK_REMOVE_COST
		if run.has_relic("smiling_mask")
		else STS.BASE_CARD_REMOVE_COST + run.card_remove_count * STS.CARD_REMOVE_COST_STEP
	)

	return {
		"class_cards": class_cards,
		"colorless_cards": colorless_cards,
		"relics": relics_out,
		"potions": potions_out,
		"purge_available": true,
		"purge_cost": get_card_remove_cost(run),
		"purge_base_cost": purge_base,
	}


## 当玩家在商店内购入会员卡（membership_card）或送货员（the_courier）或微笑面具后，立即刷新所有未售出商品价格。
static func recalculate_prices(inventory: Dictionary, run: RunState) -> void:
	if run == null or inventory.is_empty():
		return
	for key: String in ["class_cards", "colorless_cards", "relics", "potions"]:
		var raw_list: Variant = inventory.get(key, [])
		if not (raw_list is Array):
			continue
		var list: Array = raw_list as Array
		for i: int in range(list.size()):
			var raw_item: Variant = list[i]
			if not (raw_item is Dictionary):
				continue
			var item: Dictionary = raw_item as Dictionary
			if bool(item.get("sold", false)):
				continue
			var base_p: int = int(item.get("base_price", 0))
			var on_sale: bool = bool(item.get("on_sale", false))
			item["original_price"] = get_pre_discount_price(base_p, run)
			item["price"] = apply_price_modifiers(base_p, run, on_sale)
			list[i] = item

	var purge_base: int = (
		STS.SMILING_MASK_REMOVE_COST
		if run.has_relic("smiling_mask")
		else STS.BASE_CARD_REMOVE_COST + run.card_remove_count * STS.CARD_REMOVE_COST_STEP
	)
	inventory["purge_base_cost"] = purge_base
	inventory["purge_cost"] = get_card_remove_cost(run)


## 送货员（the_courier）购买后立即补货。
## category 支持 "class_cards" | "colorless_cards" | "relics" | "potions"。
## 若玩家未持有送货员或槽位越界，仅标记原槽位 sold=true 并返回空字典。
static func restock_item(
	inventory: Dictionary,
	category: String,
	slot_index: int,
	run: RunState,
	registry: Node = null
) -> Dictionary:
	if inventory.is_empty() or run == null:
		return {}
	var raw_list: Variant = inventory.get(category, null)
	if not (raw_list is Array):
		return {}
	var list: Array = raw_list as Array
	if slot_index < 0 or slot_index >= list.size():
		return {}

	var old_item: Dictionary = list[slot_index] as Dictionary if list[slot_index] is Dictionary else {}
	if not run.has_relic("the_courier"):
		old_item["sold"] = true
		list[slot_index] = old_item
		return {}

	var reg: Node = _resolve_registry(registry)
	var m_rng: SpireRng = run.rng.merchant
	var replacement: Dictionary = {}

	match category:
		"class_cards":
			var exclude_cards: Array[String] = _collect_displayed_card_ids(inventory)
			var ctype: int = int(old_item.get("card_type", STS.CardType.ATTACK))
			replacement = _roll_class_card_entry(run, reg, m_rng, ctype, exclude_cards, false)
		"colorless_cards":
			var exclude_cl: Array[String] = _collect_displayed_card_ids(inventory)
			var crarity: int = int(old_item.get("rarity", STS.CardRarity.UNCOMMON))
			replacement = _roll_colorless_card_entry(run, reg, m_rng, crarity, exclude_cl)
		"relics":
			var exclude_relics: Array[String] = _collect_displayed_relic_ids(inventory)
			var is_shop_slot: bool = bool(old_item.get("is_shop_slot", slot_index == 2))
			replacement = _roll_relic_entry(run, reg, m_rng, is_shop_slot, exclude_relics)
		"potions":
			replacement = _roll_potion_entry(run, reg, m_rng)

	if replacement.is_empty():
		old_item["sold"] = true
		list[slot_index] = old_item
		return {}

	replacement["restocked"] = true
	list[slot_index] = replacement
	return replacement


# ==============================================================================
# 单槽位抽取辅助
# ==============================================================================
static func _roll_shop_card_rarity(rng: SpireRng) -> int:
	var roll: int = rng.randi_range(0, 99)
	if roll < SHOP_CARD_COMMON_WEIGHT:
		return STS.CardRarity.COMMON
	if roll < SHOP_CARD_COMMON_WEIGHT + SHOP_CARD_UNCOMMON_WEIGHT:
		return STS.CardRarity.UNCOMMON
	return STS.CardRarity.RARE


static func _roll_shop_normal_relic_tier(rng: SpireRng) -> int:
	var roll: int = rng.randi_range(0, 99)
	if roll < SHOP_RELIC_COMMON_WEIGHT:
		return STS.RelicTier.COMMON
	if roll < SHOP_RELIC_COMMON_WEIGHT + SHOP_RELIC_UNCOMMON_WEIGHT:
		return STS.RelicTier.UNCOMMON
	return STS.RelicTier.RARE


static func _roll_class_card_entry(
	run: RunState,
	reg: Node,
	rng: SpireRng,
	card_type: int,
	exclude_ids: Array[String],
	on_sale: bool
) -> Dictionary:
	if reg == null:
		return {}
	var target_rarity: int = _roll_shop_card_rarity(rng)
	var def: CardDef = _pick_class_card_by_type(reg, run, card_type, target_rarity, exclude_ids, rng)
	if def == null:
		return {}

	var up_lv: int = 1 if RewardGenerator.should_egg_upgrade(run, def) else 0
	var inst: CardInstance = _create_card_instance(reg, def, up_lv)
	var base_p: int = roll_base_card_price(def.rarity, false, rng)
	return {
		"kind": "card",
		"is_colorless": false,
		"card_id": def.id,
		"card_type": def.type,
		"rarity": def.rarity,
		"card": inst,
		"base_price": base_p,
		"original_price": get_pre_discount_price(base_p, run),
		"price": apply_price_modifiers(base_p, run, on_sale),
		"on_sale": on_sale,
		"sold": false,
		"restocked": false,
	}


static func _pick_class_card_by_type(
	reg: Node,
	run: RunState,
	card_type: int,
	target_rarity: int,
	exclude_ids: Array[String],
	rng: SpireRng
) -> CardDef:
	var rarity_order: Array[int] = [target_rarity]
	for r: int in [STS.CardRarity.UNCOMMON, STS.CardRarity.COMMON, STS.CardRarity.RARE]:
		if not rarity_order.has(r):
			rarity_order.append(r)

	var use_prismatic: bool = run.has_relic("prismatic_shard")
	for allow_any_type: bool in [false, true]:
		for rarity: int in rarity_order:
			var pool: Array = []
			if use_prismatic:
				for cls: int in [
					STS.CharacterClass.IRONCLAD,
					STS.CharacterClass.SILENT,
					STS.CharacterClass.DEFECT,
					STS.CharacterClass.WATCHER,
				]:
					_append_matching_cards(pool, reg.call("get_reward_card_pool", cls, rarity, run.uses_chassis_cards(), run.uses_runner_cards()), card_type, allow_any_type, exclude_ids)
			else:
				_append_matching_cards(pool, reg.call("get_reward_card_pool", run.character_class, rarity, run.uses_chassis_cards(), run.uses_runner_cards()), card_type, allow_any_type, exclude_ids)
			if not pool.is_empty():
				return rng.pick(pool) as CardDef
	return null


static func _append_matching_cards(
	out_pool: Array,
	raw_cards: Variant,
	card_type: int,
	allow_any_type: bool,
	exclude_ids: Array[String]
) -> void:
	if not (raw_cards is Array):
		return
	for item: Variant in raw_cards as Array:
		if not (item is CardDef):
			continue
		var cdef: CardDef = item as CardDef
		if not allow_any_type and cdef.type != card_type:
			continue
		if exclude_ids.has(cdef.id) or out_pool.has(cdef):
			continue
		out_pool.append(cdef)


static func _roll_colorless_card_entry(
	run: RunState,
	reg: Node,
	rng: SpireRng,
	target_rarity: int,
	exclude_ids: Array[String]
) -> Dictionary:
	if reg == null:
		return {}
	var order: Array[int] = [target_rarity]
	var alt: int = STS.CardRarity.UNCOMMON if target_rarity == STS.CardRarity.RARE else STS.CardRarity.RARE
	order.append(alt)
	order.append(-1)

	var picked: CardDef = null
	for rarity: int in order:
		var raw_pool: Variant = reg.call("get_colorless_pool", rarity, true, run.uses_chassis_cards())
		var pool: Array = []
		if raw_pool is Array:
			for item: Variant in raw_pool as Array:
				if item is CardDef:
					var cdef: CardDef = item as CardDef
					if not exclude_ids.has(cdef.id):
						pool.append(cdef)
		if not pool.is_empty():
			picked = rng.pick(pool) as CardDef
			break

	if picked == null:
		return {}

	var up_lv: int = 1 if RewardGenerator.should_egg_upgrade(run, picked) else 0
	var inst: CardInstance = _create_card_instance(reg, picked, up_lv)
	var base_p: int = roll_base_card_price(picked.rarity, true, rng)
	return {
		"kind": "card",
		"is_colorless": true,
		"card_id": picked.id,
		"card_type": picked.type,
		"rarity": picked.rarity,
		"card": inst,
		"base_price": base_p,
		"original_price": get_pre_discount_price(base_p, run),
		"price": apply_price_modifiers(base_p, run, false),
		"on_sale": false,
		"sold": false,
		"restocked": false,
	}


static func _roll_relic_entry(
	run: RunState,
	reg: Node,
	rng: SpireRng,
	is_shop_slot: bool,
	extra_exclude: Array[String]
) -> Dictionary:
	var target_tier: int = STS.RelicTier.SHOP if is_shop_slot else _roll_shop_normal_relic_tier(rng)
	var relic_id: String = RewardGenerator.roll_relic(run, target_tier, true, extra_exclude, rng, reg)
	var actual_tier: int = target_tier
	if reg != null and reg.has_method("get_relic"):
		var raw_def: Variant = reg.call("get_relic", relic_id)
		if raw_def is RelicDef:
			actual_tier = (raw_def as RelicDef).tier
	var base_p: int = roll_base_relic_price(actual_tier, rng)
	return {
		"kind": "relic",
		"relic_id": relic_id,
		"tier": actual_tier,
		"is_shop_slot": is_shop_slot,
		"base_price": base_p,
		"original_price": get_pre_discount_price(base_p, run),
		"price": apply_price_modifiers(base_p, run, false),
		"on_sale": false,
		"sold": false,
		"restocked": false,
	}


static func _roll_potion_entry(run: RunState, reg: Node, rng: SpireRng) -> Dictionary:
	if reg == null:
		return {}
	var potion_id: String = RewardGenerator.roll_random_potion(run, rng, -1, reg)
	if potion_id.is_empty():
		return {}
	var actual_rarity: int = STS.PotionRarity.COMMON
	if reg.has_method("get_potion"):
		var raw_def: Variant = reg.call("get_potion", potion_id)
		if raw_def is PotionDef:
			actual_rarity = (raw_def as PotionDef).rarity
	var base_p: int = roll_base_potion_price(actual_rarity, rng)
	return {
		"kind": "potion",
		"potion_id": potion_id,
		"rarity": actual_rarity,
		"base_price": base_p,
		"original_price": get_pre_discount_price(base_p, run),
		"price": apply_price_modifiers(base_p, run, false),
		"on_sale": false,
		"sold": false,
		"restocked": false,
	}


static func _create_card_instance(reg: Node, def: CardDef, upgrade_level: int) -> CardInstance:
	if reg.has_method("create_card_instance"):
		var raw: Variant = reg.call("create_card_instance", def.id, upgrade_level)
		if raw is CardInstance:
			return raw as CardInstance
	var inst: CardInstance = CardInstance.new(def.id, upgrade_level)
	inst.set_def_cache(def)
	return inst


static func _collect_displayed_card_ids(inventory: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for key: String in ["class_cards", "colorless_cards"]:
		var raw_list: Variant = inventory.get(key, [])
		if not (raw_list is Array):
			continue
		for item: Variant in raw_list as Array:
			if item is Dictionary:
				var cid: String = str((item as Dictionary).get("card_id", ""))
				if not cid.is_empty() and not ids.has(cid):
					ids.append(cid)
	return ids


static func _collect_displayed_relic_ids(inventory: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	var raw_list: Variant = inventory.get("relics", [])
	if raw_list is Array:
		for item: Variant in raw_list as Array:
			if item is Dictionary:
				var rid: String = str((item as Dictionary).get("relic_id", ""))
				if not rid.is_empty() and rid != "circlet" and not ids.has(rid):
					ids.append(rid)
	return ids
