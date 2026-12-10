class_name NeowData
extends RefCounted
## F00 塔底藏身处。使用存档沿用的 neow ID 生成西西弗斯的四张配给单。
## 效果指令与 events_data.gd 完全共用 ARCHITECTURE.md 第 6.3 节 `event_*` 规范。

const WORKBENCH_CN := "中央电梯井的钢缆又在滴油。你把手搁上工作台，防爆门上的封条还完整，手边的老式军用无线电先醒了。底噪滋滋作响，里面冒出两个很轻的气泡。"
const KIT_VOICE_CN := "把手放好。对，就搁在台沿，别碰那块毛刺。四副工装里挑一副，扣不紧的地方，我这头能校。"
const OPENING := {
	"eventId": "sisyphus_f00", "floorPool": ["F00"], "title": "滋滋作响的听筒",
	"lines": [
		{"speakerTag": "NARRATOR", "text": "塔底藏身处闻起来像潮湿的铁锈和过期的绝缘漆。中央电梯井在黑暗中发出低沉的嗡鸣，你身后那扇厚重的防爆门依然锁死。桌上的旧式军用无线电亮起微弱的信号绿灯。"},
		{"speakerTag": "SISYPHUS", "text": "又醒了？动作快点，孩子。塔顶的空气可不会自己变稀薄……拿起你需要的东西，往上走。"},
		{"speakerTag": "EAR", "text": "电流声里混着某种规律的液体冒泡声——像是有人正泡在很深的温水里说话。"},
	],
	"choices": [
		{"id": "f00_rare_card", "label": "摊开机型专用的三张图纸。", "outcomeTag": "选 1 张稀有卡",
			"effects": [{"op": "event_add_card", "pool": "class", "rarity": STS.CardRarity.RARE, "choose": true, "choices": 3, "count": 1, "can_cancel": false}]},
		{"id": "f00_credits", "label": "在预支单上按个手印。", "outcomeTag": "获得 100 CR",
			"effects": [{"op": "event_gain_gold", "amount": 100}]},
		{"id": "f00_exchange", "label": "把出厂原件放进送件槽。", "outcomeTag": "替换初始遗物",
			"effects": [{"op": "event_custom", "handler": "swap_starter_relic_boss"}]},
		{"id": "f00_max_hp", "label": "伸出手腕，让他校准耐压阀。", "outcomeTag": "最大生命 +7",
			"effects": [{"op": "event_increase_max_hp", "amount": 7, "also_heal": true}]},
	],
}

## 旧存档里的无线电配给和问候继续按原单结算。
const SUPPLY_CN := "你背对上锁的防爆门，听见中央电梯井的钢索绷紧。工作台上的老式军用无线电滋滋作响，气泡在远处破了一颗。送件槽吐出四张配给单。铅笔拴着绳，刚够你签一次字。"
const GREETINGS_CN: PackedStringArray = [
	"铅笔按重些，孩子。四张里签一张，底下那联我收，你留上面那张干净的。",
	"你念一个单号就好。慢一点，刚才有颗气泡碰在话筒上，我得等它过去。",
	"我手边四盏灯都亮着。你挑一盏，余下的由我去跟账房交代。",
	"我听见门响了。轻一点，门闩的响声盖过了你报的单号。四张里你挑哪张？",
]


static func register(registry: Node) -> void:
	registry.register_neow_options(OPENING.choices)
	registry.register_neow_options(_get_slot1_pool())
	registry.register_neow_options(_get_slot2_pool())
	registry.register_neow_options(_get_slot3_drawbacks())
	registry.register_neow_options(_get_slot3_rewards())
	registry.register_neow_options([_get_slot4_boss_swap()])


static func opening_contract() -> Dictionary:
	return OPENING.duplicate(true)


## 计算按最大生命值比例缩放的整数数值（与原版 NeowEvent 一致）。
static func calc_hp_pct_amount(max_hp: int, ratio: float) -> int:
	return maxi(1, int(floor(float(max_hp) * ratio)))


## 每次开局均有四项。最后一个参数只为兼容旧调用。
## 返回的每项 Dictionary 均包含：slot, id, category, name_cn, label_cn, sublabel_cn, description_cn, effects。
static func generate_blessings(
	char_class: int,
	max_hp: int,
	current_hp: int,
	rng: SpireRng,
	_reached_act1_boss: bool = true,
	runner_cards: bool = false
) -> Array[Dictionary]:
	var starter_relic_id: String = STS.get_starting_relic_id(char_class, runner_cards)
	var hp_10: int = calc_hp_pct_amount(max_hp, 0.10)
	var hp_20: int = calc_hp_pct_amount(max_hp, 0.20)
	var dmg_30: int = maxi(1, int(floor(float(current_hp) * 0.30)))

	var results: Array[Dictionary] = []

	# 选项 1：小型正向祝福
	var s1_pool: Array = _get_slot1_pool()
	var s1_raw: Dictionary = _pick_dict(s1_pool, rng)
	var s1_kind: String = str(s1_raw.get("kind", ""))
	var opt1: Dictionary = _resolve_option(s1_raw, hp_10, hp_20, dmg_30, starter_relic_id)
	opt1["slot"] = 1
	results.append(opt1)

	# 选项 2：中型正向祝福（避免与选项 1 重复同类效果）
	var s2_candidates: Array = []
	for item: Variant in _get_slot2_pool():
		if item is Dictionary:
			var d: Dictionary = item as Dictionary
			if str(d.get("kind", "")) != s1_kind:
				s2_candidates.append(d)
	if s2_candidates.is_empty():
		s2_candidates = _get_slot2_pool()
	var s2_raw: Dictionary = _pick_dict(s2_candidates, rng)
	var opt2: Dictionary = _resolve_option(s2_raw, hp_10, hp_20, dmg_30, starter_relic_id)
	opt2["slot"] = 2
	results.append(opt2)

	# 选项 3：代价换高回报（剔除自相矛盾的组合，如失全金+得250金、降最大生命+升最大生命）
	var drawbacks: Array = _get_slot3_drawbacks()
	var db_raw: Dictionary = _pick_dict(drawbacks, rng)
	var db_kind: String = str(db_raw.get("kind", ""))
	var rw_candidates: Array = []
	for item: Variant in _get_slot3_rewards():
		if item is Dictionary:
			var r: Dictionary = item as Dictionary
			var r_kind: String = str(r.get("kind", ""))
			if db_kind == "lose_all_gold" and r_kind == "gold_250":
				continue
			if db_kind == "lose_max_hp" and r_kind == "max_hp_20":
				continue
			rw_candidates.append(r)
	if rw_candidates.is_empty():
		rw_candidates = _get_slot3_rewards()
	var rw_raw: Dictionary = _pick_dict(rw_candidates, rng)
	var opt3: Dictionary = _compose_slot3_option(db_raw, rw_raw, hp_10, hp_20, dmg_30, starter_relic_id)
	opt3["slot"] = 3
	results.append(opt3)

	# 选项 4：替换初始遗物为随机 Boss 遗物
	var opt4: Dictionary = _resolve_option(_get_slot4_boss_swap(), hp_10, hp_20, dmg_30, starter_relic_id)
	opt4["slot"] = 4
	results.append(opt4)

	return results


static func pick_greeting(rng: SpireRng, _reached_act1_boss: bool = true) -> String:
	if rng == null or GREETINGS_CN.is_empty():
		return GREETINGS_CN[0]
	var idx: int = rng.randi_range(0, GREETINGS_CN.size() - 1)
	return GREETINGS_CN[idx]


static func _pick_dict(list: Array, rng: SpireRng) -> Dictionary:
	if list.is_empty():
		return {}
	if rng == null:
		return (list[0] as Dictionary).duplicate(true)
	var idx: int = rng.randi_range(0, list.size() - 1)
	var raw: Variant = list[idx]
	return (raw as Dictionary).duplicate(true) if raw is Dictionary else {}


static func _find_by_id(list: Array, target_id: String) -> Dictionary:
	for item: Variant in list:
		if item is Dictionary:
			var d: Dictionary = item as Dictionary
			if str(d.get("id", "")) == target_id:
				return d.duplicate(true)
	return (list[0] as Dictionary).duplicate(true) if not list.is_empty() else {}


static func _compose_slot3_option(
	db_raw: Dictionary,
	rw_raw: Dictionary,
	hp_10: int,
	hp_20: int,
	dmg_30: int,
	starter_relic_id: String
) -> Dictionary:
	var db: Dictionary = _resolve_option(db_raw, hp_10, hp_20, dmg_30, starter_relic_id)
	var rw: Dictionary = _resolve_option(rw_raw, hp_10, hp_20, dmg_30, starter_relic_id)
	var db_text: String = str(db.get("description_cn", ""))
	var rw_text: String = str(rw.get("description_cn", ""))
	var combined_effects: Array = []
	var db_eff: Variant = db.get("effects", [])
	if db_eff is Array:
		for e: Variant in db_eff as Array:
			if e is Dictionary:
				combined_effects.append((e as Dictionary).duplicate(true))
	var rw_eff: Variant = rw.get("effects", [])
	if rw_eff is Array:
		for e: Variant in rw_eff as Array:
			if e is Dictionary:
				combined_effects.append((e as Dictionary).duplicate(true))

	var combined_id: String = "%s__%s" % [str(db.get("id", "db")), str(rw.get("id", "rw"))]
	var composed_name: String = "%s → %s" % [str(db.get("name_cn", "")), str(rw.get("name_cn", ""))]
	var composed_label: String = "[%s，%s]" % [db_text.trim_suffix("。"), rw_text.trim_suffix("。")]
	var composed_desc: String = "%s / %s" % [db_text, rw_text]
	return {
		"id": combined_id,
		"category": "slot_3",
		"drawback_id": str(db.get("id", "")),
		"reward_id": str(rw.get("id", "")),
		"name_cn": composed_name,
		"label_cn": composed_label,
		"sublabel_cn": "附带代价的调拨单",
		"description_cn": composed_desc,
		"effects": combined_effects,
	}


static func _resolve_option(
	raw: Dictionary,
	hp_10: int,
	hp_20: int,
	dmg_30: int,
	starter_relic_id: String
) -> Dictionary:
	var out: Dictionary = raw.duplicate(true)
	for field: String in ["label_cn", "sublabel_cn", "description_cn"]:
		var txt: String = str(out.get(field, ""))
		txt = txt.replace("{hp_10}", str(hp_10))
		txt = txt.replace("{hp_20}", str(hp_20))
		txt = txt.replace("{dmg_30}", str(dmg_30))
		out[field] = txt

	var effs: Variant = out.get("effects", [])
	if effs is Array:
		var resolved: Array = []
		for item: Variant in effs as Array:
			if not (item is Dictionary):
				continue
			var e: Dictionary = (item as Dictionary).duplicate(true)
			var amt: Variant = e.get("amount", null)
			if amt is String:
				match amt as String:
					"{hp_10}":
						e["amount"] = hp_10
					"{hp_20}":
						e["amount"] = hp_20
					"{dmg_30}":
						e["amount"] = dmg_30
			if str(e.get("relic_id", "")) == "{starter_relic}":
				e["relic_id"] = starter_relic_id
			resolved.append(e)
		out["effects"] = resolved
	return out


# ==============================================================================
# 选项 1：小型正向祝福池（9 项）
# ==============================================================================
static func _get_slot1_pool() -> Array:
	return [
		{
			"id": "neow_s1_max_hp",
			"category": "slot_1",
			"kind": "max_hp",
			"action_cn": "接上台钳旁的承压管。",
			"name_cn": "提升最大生命",
			"label_cn": "[最大生命值 +{hp_10}]",
			"sublabel_cn": "基础配给",
			"description_cn": "生命上限 +{hp_10}，回复 {hp_10} HP",
			"effects": [
				{"op": "event_increase_max_hp", "amount": "{hp_10}", "also_heal": true},
			],
		},
		{
			"id": "neow_s1_lament",
			"category": "slot_1",
			"kind": "lament",
			"action_cn": "把调谐钮转到他的频段。",
			"name_cn": "西西弗斯联络频段",
			"label_cn": "[你接下来 3 场战斗中的敌人只有 1 点生命]",
			"sublabel_cn": "获得特殊遗物：西西弗斯联络频段",
			"description_cn": "接下来的 3 场战斗中，敌人初始生命为 1",
			"effects": [
				{"op": "event_add_relic", "relic_id": "neows_lament"},
			],
		},
		{
			"id": "neow_s1_choose_card",
			"category": "slot_1",
			"kind": "choose_card",
			"action_cn": "从寄来的工单里留一张。",
			"name_cn": "选择一张牌",
			"label_cn": "[选择 1 张牌加入牌组]",
			"sublabel_cn": "从 3 张随机机型牌中选 1 张",
			"description_cn": "从 3 张随机机型牌中选 1 张",
			"effects": [
				{"op": "event_add_card", "pool": "class", "choose": true, "choices": 3, "count": 1},
			],
		},
		{
			"id": "neow_s1_remove_card",
			"category": "slot_1",
			"kind": "remove_card",
			"action_cn": "把一张多余的工单交回去。",
			"name_cn": "移除一张牌",
			"label_cn": "[从牌组中移除 1 张牌]",
			"sublabel_cn": "精简初始牌组",
			"description_cn": "移除 1 张牌",
			"effects": [
				{"op": "event_remove_card_choose", "count": 1},
			],
		},
		{
			"id": "neow_s1_transform_card",
			"category": "slot_1",
			"kind": "transform_card",
			"action_cn": "把旧工单塞进换版机。",
			"name_cn": "变化一张牌",
			"label_cn": "[变化 1 张牌]",
			"sublabel_cn": "将 1 张牌随机替换为同色系牌",
			"description_cn": "变化 1 张牌",
			"effects": [
				{"op": "event_transform_card_choose", "count": 1},
			],
		},
		{
			"id": "neow_s1_upgrade_card",
			"category": "slot_1",
			"kind": "upgrade_card",
			"action_cn": "把工单放到校准头下。",
			"name_cn": "升级一张牌",
			"label_cn": "[升级 1 张牌]",
			"sublabel_cn": "强化 1 张初始卡牌",
			"description_cn": "升级 1 张牌",
			"effects": [
				{"op": "event_upgrade_card_choose", "count": 1},
			],
		},
		{
			"id": "neow_s1_three_potions",
			"category": "slot_1",
			"kind": "potions",
			"action_cn": "解开针剂箱上的铅封。",
			"name_cn": "领取三支针剂",
			"label_cn": "[获得 3 支随机针剂]",
			"sublabel_cn": "填满你的针剂栏位",
			"description_cn": "获得 3 支随机针剂",
			"effects": [
				{"op": "event_add_potion", "random": true, "count": 3},
			],
		},
		{
			"id": "neow_s1_gold_100",
			"category": "slot_1",
			"kind": "gold_100",
			"action_cn": "在周转金的领据上签字。",
			"name_cn": "获得 100 信用点",
			"label_cn": "[获得 100 信用点]",
			"sublabel_cn": "充实开局资金",
			"description_cn": "获得 100 CR",
			"effects": [
				{"op": "event_gain_gold", "amount": 100},
			],
		},
		{
			"id": "neow_s1_common_relic",
			"category": "slot_1",
			"kind": "common_relic",
			"action_cn": "提走台秤上的周转件。",
			"name_cn": "随机普通遗物",
			"label_cn": "[获得 1 件随机普通遗物]",
			"sublabel_cn": "开局额外遗物",
			"description_cn": "获得 1 件随机普通遗物",
			"effects": [
				{"op": "event_add_random_relic", "tier": STS.RelicTier.COMMON},
			],
		},
	]


# ==============================================================================
# 选项 2：中型正向祝福池（6 项）
# ==============================================================================
static func _get_slot2_pool() -> Array:
	return [
		{
			"id": "neow_s2_colorless_card",
			"category": "slot_2",
			"kind": "colorless",
			"action_cn": "翻开通用工序册，抽出一页。",
			"name_cn": "选择无色牌",
			"label_cn": "[选择 1 张无色牌加入牌组]",
			"sublabel_cn": "从 3 张随机罕见无色牌中选 1 张",
			"description_cn": "从 3 张随机罕见无色牌中选 1 张",
			"effects": [
				{"op": "event_add_card", "pool": "colorless", "rarity": STS.CardRarity.UNCOMMON, "choose": true, "choices": 3, "count": 1},
			],
		},
		{
			"id": "neow_s2_random_rare_card",
			"category": "slot_2",
			"kind": "rare_card",
			"action_cn": "接下标着机密的硬纸封套。",
			"name_cn": "获得随机稀有牌",
			"label_cn": "[获得 1 张随机稀有牌]",
			"sublabel_cn": "工班储备",
			"description_cn": "获得 1 张随机稀有机型牌",
			"effects": [
				{"op": "event_add_card", "pool": "class", "rarity": STS.CardRarity.RARE, "choose": false, "count": 1},
			],
		},
		{
			"id": "neow_s2_gold_100",
			"category": "slot_2",
			"kind": "gold_100",
			"action_cn": "在周转金的领据上签字。",
			"name_cn": "获得 100 信用点",
			"label_cn": "[获得 100 信用点]",
			"sublabel_cn": "工班储备",
			"description_cn": "获得 100 CR",
			"effects": [
				{"op": "event_gain_gold", "amount": 100},
			],
		},
		{
			"id": "neow_s2_common_relic",
			"category": "slot_2",
			"kind": "common_relic",
			"action_cn": "提走台秤上的周转件。",
			"name_cn": "随机普通遗物",
			"label_cn": "[获得 1 件随机普通遗物]",
			"sublabel_cn": "工班储备",
			"description_cn": "获得 1 件随机普通遗物",
			"effects": [
				{"op": "event_add_random_relic", "tier": STS.RelicTier.COMMON},
			],
		},
		{
			"id": "neow_s2_upgrade_card",
			"category": "slot_2",
			"kind": "upgrade_card",
			"action_cn": "把工单放到校准头下。",
			"name_cn": "升级一张牌",
			"label_cn": "[升级 1 张牌]",
			"sublabel_cn": "工班储备",
			"description_cn": "升级 1 张牌",
			"effects": [
				{"op": "event_upgrade_card_choose", "count": 1},
			],
		},
		{
			"id": "neow_s2_max_hp",
			"category": "slot_2",
			"kind": "max_hp",
			"action_cn": "接上台钳旁的承压管。",
			"name_cn": "提升最大生命",
			"label_cn": "[最大生命值 +{hp_10}]",
			"sublabel_cn": "工班储备",
			"description_cn": "生命上限 +{hp_10}，回复 {hp_10} HP",
			"effects": [
				{"op": "event_increase_max_hp", "amount": "{hp_10}", "also_heal": true},
			],
		},
	]


# ==============================================================================
# 选项 3A：代价池（4 项）
# ==============================================================================
static func _get_slot3_drawbacks() -> Array:
	return [
		{
			"id": "neow_db_lose_hp",
			"category": "slot_3_drawback",
			"kind": "lose_hp",
			"name_cn": "受到伤害",
			"label_cn": "受到 {dmg_30} 点伤害",
			"description_cn": "受到 {dmg_30} 点伤害",
			"effects": [
				{"op": "event_lose_hp", "amount": "{dmg_30}"},
			],
		},
		{
			"id": "neow_db_lose_max_hp",
			"category": "slot_3_drawback",
			"kind": "lose_max_hp",
			"name_cn": "降低最大生命",
			"label_cn": "失去 {hp_10} 点最大生命值",
			"description_cn": "生命上限 −{hp_10}",
			"effects": [
				{"op": "event_decrease_max_hp", "amount": "{hp_10}"},
			],
		},
		{
			"id": "neow_db_lose_all_gold",
			"category": "slot_3_drawback",
			"kind": "lose_all_gold",
			"name_cn": "失去所有信用点",
			"label_cn": "失去你所有的信用点",
			"description_cn": "失去全部 CR",
			"effects": [
				{"op": "event_lose_gold", "all": true},
			],
		},
		{
			"id": "neow_db_curse",
			"category": "slot_3_drawback",
			"kind": "curse",
			"name_cn": "获得思想钢印",
			"label_cn": "获得 1 张随机思想钢印牌",
			"description_cn": "加入 1 张随机思想钢印",
			"effects": [
				{"op": "event_add_curse", "random": true, "count": 1},
			],
		},
	]


# ==============================================================================
# 选项 3B：高回报池（7 项）
# ==============================================================================
static func _get_slot3_rewards() -> Array:
	return [
		{
			"id": "neow_rw_gold_250",
			"category": "slot_3_reward",
			"kind": "gold_250",
			"action_cn": "签下那份大额预支单。",
			"name_cn": "获得 250 信用点",
			"label_cn": "获得 250 信用点",
			"description_cn": "获得 250 CR",
			"effects": [
				{"op": "event_gain_gold", "amount": 250},
			],
		},
		{
			"id": "neow_rw_rare_relic",
			"category": "slot_3_reward",
			"kind": "rare_relic",
			"action_cn": "让他放行红戳封存件。",
			"name_cn": "随机稀有遗物",
			"label_cn": "获得 1 件随机稀有遗物",
			"description_cn": "获得 1 件随机稀有遗物",
			"effects": [
				{"op": "event_add_random_relic", "tier": STS.RelicTier.RARE},
			],
		},
		{
			"id": "neow_rw_remove_two",
			"category": "slot_3_reward",
			"kind": "remove_two",
			"action_cn": "申请销去两份派工记录。",
			"name_cn": "移除两张牌",
			"label_cn": "移除 2 张牌",
			"description_cn": "移除 2 张牌",
			"effects": [
				{"op": "event_remove_card_choose", "count": 2},
			],
		},
		{
			"id": "neow_rw_transform_two",
			"category": "slot_3_reward",
			"kind": "transform_two",
			"action_cn": "把两张工单送回排字盘。",
			"name_cn": "变化两张牌",
			"label_cn": "变化 2 张牌",
			"description_cn": "变化 2 张牌",
			"effects": [
				{"op": "event_transform_card_choose", "count": 2},
			],
		},
		{
			"id": "neow_rw_choose_rare",
			"category": "slot_3_reward",
			"kind": "choose_rare",
			"action_cn": "请他摊开机型专用的密封图纸。",
			"name_cn": "选择稀有牌",
			"label_cn": "选择 1 张稀有牌",
			"description_cn": "从 3 张随机稀有机型牌中选 1 张",
			"effects": [
				{"op": "event_add_card", "pool": "class", "rarity": STS.CardRarity.RARE, "choose": true, "choices": 3, "count": 1},
			],
		},
		{
			"id": "neow_rw_choose_rare_colorless",
			"category": "slot_3_reward",
			"kind": "choose_rare_colorless",
			"action_cn": "请他打开通用工艺的密封档。",
			"name_cn": "选择稀有无色牌",
			"label_cn": "选择 1 张稀有无色牌",
			"description_cn": "从 3 张随机稀有无色牌中选 1 张",
			"effects": [
				{"op": "event_add_card", "pool": "colorless", "rarity": STS.CardRarity.RARE, "choose": true, "choices": 3, "count": 1},
			],
		},
		{
			"id": "neow_rw_max_hp_20",
			"category": "slot_3_reward",
			"kind": "max_hp_20",
			"action_cn": "向他报出耐压缸的验收编号。",
			"name_cn": "大幅提升最大生命",
			"label_cn": "最大生命值 +{hp_20}",
			"description_cn": "生命上限 +{hp_20}，回复 {hp_20} HP",
			"effects": [
				{"op": "event_increase_max_hp", "amount": "{hp_20}", "also_heal": true},
			],
		},
	]


# ==============================================================================
# 选项 4：替换初始遗物为随机 Boss 遗物
# ==============================================================================
static func _get_slot4_boss_swap() -> Dictionary:
	return {
		"id": "neow_s4_boss_swap",
		"category": "slot_4",
		"kind": "boss_swap",
		"action_cn": "卸下出厂原件，交给送件槽。",
		"name_cn": "替换初始遗物",
		"label_cn": "[失去你的初始遗物，获得 1 件随机首领遗物]",
		"sublabel_cn": "将初始遗物替换为 1 件非升级型随机首领遗物",
		"description_cn": "交回初始遗物 / 获得 1 件随机首领遗物",
		"effects": [
			{"op": "event_custom", "handler": "swap_starter_relic_boss", "params": {"starter_relic": "{starter_relic}"}},
		],
	}
