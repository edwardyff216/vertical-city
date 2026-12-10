extends RefCounted
## S-01 的首批 30 张专属牌。流派标记表示推荐的构筑搭配。

const BASIC := STS.CardRarity.BASIC
const COMMON := STS.CardRarity.COMMON
const UNCOMMON := STS.CardRarity.UNCOMMON
const RARE := STS.CardRarity.RARE
const ATTACK := STS.CardType.ATTACK
const SKILL := STS.CardType.SKILL
const POWER := STS.CardType.POWER
const ENEMY := STS.CardTarget.ENEMY
const ALL := STS.CardTarget.ALL_ENEMIES
const RANDOM := STS.CardTarget.RANDOM_ENEMY
const SELF := STS.CardTarget.SELF


static func get_cards() -> Array[Dictionary]:
	var cards: Array[Dictionary] = [
		{
			"id": "s01_burst", "name_cn": "双拍点射", "rarity": BASIC,
			"cost": 1, "base_damage": 3, "up_damage": 1, "hits": 2, "styles": ["combo"],
			"special_tags": ["starter", "strike"],
			"description_cn": "造成 !D! 点伤害 !H! 次。",
			"effects": [{"op": "damage", "amount": "!D!", "hits": "!H!"}],
			"flavor_cn": "两颗铜壳先后落地。你还没弯腰，隔壁的库管已经在回收簿上画好了两格。",
		}, {
			"id": "s01_cover", "name_cn": "折板掩护", "rarity": BASIC, "type": SKILL,
			"cost": 1, "base_block": 5, "up_block": 3, "styles": ["counter", "support"],
			"special_tags": ["starter", "defend"],
			"description_cn": "获得 !B! 点格挡。",
			"effects": [{"op": "block", "amount": "!B!"}],
			"flavor_cn": "你沿旧铰链把钢板展开。两半拼在一起，才看清上个夜班一共欠了多少工时。",
		}, {
			"id": "s01_tag", "name_cn": "检修号弹", "rarity": BASIC, "element": "arcane",
			"cost": 1, "base_damage": 5, "up_damage": 3, "styles": ["charge"],
			"special_tags": ["starter"],
			"description_cn": "造成 !D! 点伤害。",
			"effects": [{"op": "damage", "amount": "!D!"}],
			"flavor_cn": "印出来的检修号码是你的工号，弹头那批油墨原来该印在工具箱上。",
		}, {
			"id": "s01_red_casing", "name_cn": "赤壳索引", "element": "fire",
			"cost": 1, "base_damage": 5, "up_damage": 3, "styles": ["combo"],
			"description_cn": "造成 !D! 点伤害。若直击扣除敌人生命，抽 1 张牌。",
			"effects": [{"op": "damage", "amount": "!D!", "on_unblocked": [{"op": "draw", "amount": 1}]}],
			"flavor_cn": "弹壳落下时还亮着。上一班在它旁边留下了没填完的报表。",
		}, {
			"id": "s01_cold_corner", "name_cn": "冷角预瞄", "element": "ice",
			"cost": 1, "base_damage": 4, "up_damage": 2, "base_block": 4, "up_block": 1, "styles": ["counter"],
			"description_cn": "造成 !D! 点伤害。若目标意图攻击，获得 !B! 点格挡。",
			"effects": [{"op": "if_enemy_intends_attack", "then": [{"op": "block", "amount": "!B!"}]}, {"op": "damage", "amount": "!D!"}],
			"flavor_cn": "瞄窗结霜以后，最显眼的是门把上还没有冻住的那只手。",
		}, {
			"id": "s01_skip_arc", "name_cn": "越轨电光", "element": "lightning",
			"cost": 1, "base_damage": 3, "up_damage": 1, "hits": 2, "target": ENEMY, "styles": ["combo"],
			"description_cn": "对随机敌人造成 !D! 点伤害 !H! 次，每次单独选择。电属性效果以选中目标为中心。",
			"effects": [{"op": "damage_random", "amount": "!D!", "hits": "!H!"}],
			"flavor_cn": "墙上的绝缘标语只剩半截。电光每次经过，都会把那半截照得很白。",
		}, {
			"id": "s01_pressure_hatch", "name_cn": "承压门闩", "element": "blast",
			"cost": 2, "base_damage": 11, "up_damage": 3, "base_block": 4, "up_block": 2, "styles": ["counter", "charge"],
			"description_cn": "造成 !D! 点伤害。获得 !B! 点格挡。",
			"effects": [{"op": "damage", "amount": "!D!"}, {"op": "block", "amount": "!B!"}],
			"flavor_cn": "门上画过几代安全路线。最后一位工长把自己的钥匙焊在了门外。",
		}, {
			"id": "s01_return_shot", "name_cn": "折返弹道", "element": "void",
			"cost": 1, "base_damage": 5, "up_damage": 3, "styles": ["combo", "charge"],
			"description_cn": "造成 !D! 点伤害。若上一张打出的是技能，下回合获得 1 点能量。",
			"effects": [{"op": "damage", "amount": "!D!"}, {"op": "if_last_card_type", "card_type": SKILL, "then": [{"op": "gain_energy_next_turn", "amount": 1}]}],
			"flavor_cn": "空线匣会发出两声响，第二声像有人把寄错的包裹推回窗口。",
		}, {
			"id": "s01_chalk_sight", "name_cn": "粉笔准线", "element": "arcane",
			"cost": 1, "base_damage": 5, "up_damage": 3, "styles": ["combo", "charge"],
			"description_cn": "造成 !D! 点伤害。若目标已有虚弱，抽 1 张牌。",
			"effects": [{"op": "if_target_has_power", "power_id": "weak", "then": [{"op": "draw", "amount": 1}]}, {"op": "damage", "amount": "!D!"}],
			"flavor_cn": "老巡线员找不到保养笔，就在观察窗上留了一根朝墙角走的白线。",
		}, {
			"id": "s01_spent_catch", "name_cn": "弹壳回收袋", "type": SKILL,
			"cost": 0, "base_block": 2, "up_block": 2, "styles": ["combo", "support"],
			"description_cn": "获得 !B! 点格挡。若上一张打出的是攻击，抽 1 张牌。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "if_last_card_type", "card_type": ATTACK, "then": [{"op": "draw", "amount": 1}]}],
			"flavor_cn": "布袋绣的是幼儿园的午睡号码。线脚很密，漏不出一颗小螺丝。",
		}, {
			"id": "s01_sliding_baffle", "name_cn": "滑轨隔板", "type": SKILL,
			"cost": 1, "base_block": 6, "up_block": 3, "styles": ["support"],
			"description_cn": "获得 !B! 点格挡。下回合额外抽 1 张牌。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "apply_power", "power_id": "draw_card", "target": "self", "amount": 1}],
			"flavor_cn": "隔板拉开时能看见三道铅笔刻度，原来整面板曾是一扇发饭窗口。",
		}, {
			"id": "s01_break_signal", "name_cn": "停工信号", "type": SKILL, "target": ENEMY,
			"cost": 1, "base_block": 4, "up_block": 3, "styles": ["counter", "support"],
			"description_cn": "获得 !B! 点格挡。给予目标 1 层虚弱。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "apply_power", "power_id": "weak", "target": "target", "amount": 1}],
			"flavor_cn": "停工的灯色改过三次。交接本上仍画着最早的那盏琥珀色小灯。",
		}, {
			"id": "s01_heat_exchange", "name_cn": "换热护板", "type": SKILL, "element": "fire",
			"cost": 1, "base_block": 6, "up_block": 3, "styles": ["counter", "support"],
			"description_cn": "获得 !B! 点格挡。火属性效果施加给队首敌人。",
			"effects": [{"op": "block", "amount": "!B!"}],
			"flavor_cn": "护板留着井道中学的财产号，校工以前把它架在门边烘手套。",
		}, {
			"id": "s01_dry_rack", "name_cn": "空架存电", "type": SKILL,
			"cost": 0, "base_block": 2, "up_block": 3, "exhaust": true, "styles": ["charge", "support"],
			"description_cn": "获得 !B! 点格挡。下回合获得 1 点能量。消耗。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "gain_energy_next_turn", "amount": 1}],
			"flavor_cn": "架上八个铜挂钩只剩三只，没人改掉标签上「可借满载」那行字。",
		}, {
			"id": "s01_frost_lining", "name_cn": "霜衬夹层", "type": POWER,
			"cost": 1, "base_block": 3, "base_magic": 2, "up_magic": 1, "styles": ["support"],
			"description_cn": "获得 !B! 点格挡和 !M! 层滚压装甲。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "apply_power", "power_id": "metallicize", "target": "self", "amount": "!M!"}],
			"flavor_cn": "夹层保温极好，维修工曾把大家带来的饭团排进去存了一个早班。",
		}, {
			"id": "s01_shift_counter", "name_cn": "工序计射", "rarity": UNCOMMON,
			"cost": 1, "base_damage": 4, "up_damage": 3, "base_magic": 3, "styles": ["combo"],
			"description_cn": "造成 !D! 点伤害。本回合每已打出 1 张牌，伤害增加 !M! 点。",
			"effects": [{"op": "damage_per_X", "source": "cards_played_turn", "per": "!M!", "base": "!D!"}],
			"flavor_cn": "这个计件器过去每过一道工序就响一声，只有打下班卡那次听不见。",
		}, {
			"id": "s01_yard_sweep", "name_cn": "清场示警", "rarity": UNCOMMON, "target": ALL,
			"cost": 2, "base_damage": 7, "up_damage": 3, "styles": ["counter", "charge"],
			"description_cn": "对所有敌人造成 !D! 点伤害，并给予 1 层虚弱。",
			"effects": [{"op": "damage_all", "amount": "!D!"}, {"op": "apply_power_all", "power_id": "weak", "amount": 1}],
			"flavor_cn": "旧的清场喇叭还用原录音，念完撤出时限，里面的人又补了一句慢慢走。",
		}, {
			"id": "s01_loading_well", "name_cn": "装卸井牵制", "rarity": UNCOMMON, "type": SKILL, "target": ENEMY, "element": "void",
			"cost": 1, "base_block": 5, "up_block": 3, "styles": ["counter", "charge"],
			"description_cn": "获得 !B! 点格挡。若目标意图攻击，下回合获得 1 点能量。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "if_enemy_intends_attack", "then": [{"op": "gain_energy_next_turn", "amount": 1}]}],
			"flavor_cn": "井边果然有风。地面被踩出脚印的那块空地，就是当年唯一能等一会儿的地方。",
		}, {
			"id": "s01_trace_breaker", "name_cn": "断印穿射", "rarity": UNCOMMON, "element": "arcane",
			"cost": 1, "base_damage": 6, "up_damage": 3, "exhaust": true, "special_tags": ["detonator"], "styles": ["charge"],
			"description_cn": "穿透格挡，造成 !D! 点伤害。引爆目标印记。消耗。",
			"effects": [{"op": "damage", "amount": "!D!", "pierce_block": true}],
			"flavor_cn": "夜里负责销账的人说墨迹很干。第二天你在白布上按出一个完整的印章。",
		}, {
			"id": "s01_hasty_rack", "name_cn": "倒挂弹匣", "rarity": UNCOMMON, "type": SKILL,
			"cost": 1, "base_magic": 3, "up_magic": 1, "styles": ["combo"],
			"description_cn": "抽 !M! 张牌。选 1 张手牌置于抽牌堆顶。",
			"effects": [{"op": "draw", "amount": "!M!"}, {"op": "put_on_draw_choose", "from_pile": "hand", "amount": 1, "position": "top"}],
			"flavor_cn": "挂绳的另一头有一片碰掉漆的矮标牌。上面用孩子的笔迹写着我的。",
		}, {
			"id": "s01_thermal_plate", "name_cn": "温压弹托", "rarity": UNCOMMON, "element": "fire",
			"cost": 2, "base_damage": 5, "up_damage": 2, "hits": 2, "styles": ["charge", "support"],
			"description_cn": "造成 !D! 点伤害 !H! 次。若至少一击扣除敌人生命，下回合获得 1 点能量。",
			"effects": [{"op": "damage", "amount": "!D!", "hits": "!H!", "on_unblocked": [{"op": "gain_energy_next_turn", "amount": 1}]}],
			"flavor_cn": "送货盒的蜡封被热气熏出了一个瘪坑。手指按上去刚好能盖住日期。",
		}, {
			"id": "s01_blast_valve", "name_cn": "井口泄压", "rarity": UNCOMMON, "type": POWER,
			"cost": 1, "base_magic": 2, "up_magic": 1, "styles": ["counter", "combo"],
			"description_cn": "本回合每打出 1 张攻击牌，获得 !M! 点格挡。获得 1 层荆棘。",
			"effects": [{"op": "apply_power", "power_id": "rage", "target": "self", "amount": "!M!"}, {"op": "apply_power", "power_id": "thorns", "target": "self", "amount": 1}],
			"flavor_cn": "标牌说井口会自己换气。人群里那位机修工还是把手搭在了扳把上。",
		}, {
			"id": "s01_cold_reserve", "name_cn": "冷却预备", "rarity": UNCOMMON, "type": SKILL, "element": "ice",
			"cost": 1, "base_block": 5, "up_block": 3, "exhaust": true, "styles": ["support", "counter"],
			"description_cn": "获得 !B! 点格挡和 1 层人工制品。冰属性效果施加给队首敌人。消耗。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "apply_power", "power_id": "artifact", "target": "self", "amount": 1}],
			"flavor_cn": "库房给冷却仓额外留了一条棉被。登记时只能写成绝热填料。",
		}, {
			"id": "s01_shift_log", "name_cn": "换班签条", "rarity": UNCOMMON, "type": SKILL,
			"cost": 1, "base_block": 5, "up_block": 3, "styles": ["support", "combo"],
			"description_cn": "获得 !B! 点格挡。选 1 张弃牌置于抽牌堆顶。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "put_on_draw_choose", "from_pile": "discard", "amount": 1, "position": "top"}],
			"flavor_cn": "签条反面有两道名字，一道写得轻，一道把纸都压出了痕。",
		}, {
			"id": "s01_stutter_rail", "name_cn": "断续巡光", "rarity": RARE, "target": RANDOM,
			"cost": 2, "base_damage": 3, "up_damage": 1, "hits": 5, "styles": ["combo", "charge"],
			"description_cn": "对随机敌人造成 !D! 点伤害 !H! 次，每次单独选择。击倒非爪牙敌人后，抽 2 张牌。",
			"effects": [{"op": "damage_random", "amount": "!D!", "hits": "!H!", "on_fatal": [{"op": "draw", "amount": 2}]}],
			"flavor_cn": "巡光扫到最上一扇窗，里面有个一直等熄灯信号的人终于把帘子拉上。",
		}, {
			"id": "s01_mill_blackout", "name_cn": "断区掩护", "rarity": RARE, "target": ALL, "element": "arcane",
			"cost": 2, "base_damage": 9, "up_damage": 3, "styles": ["charge"],
			"description_cn": "对所有敌人造成 !D! 点穿透伤害。下回合额外抽 1 张牌。",
			"effects": [{"op": "damage_all", "amount": "!D!", "pierce_block": true}, {"op": "apply_power", "power_id": "draw_card", "target": "self", "amount": 1}],
			"flavor_cn": "熄灯那刻楼里没有变黑，几百扇关了多年的窗正好接住了同一束晨光。",
		}, {
			"id": "s01_ration_throughput", "name_cn": "定额超领", "rarity": RARE, "type": POWER,
			"cost": 2, "base_magic": 2, "up_magic": 1, "styles": ["combo", "charge"],
			"description_cn": "获得 !M! 点力量。下回合额外抽 2 张牌。",
			"effects": [{"op": "apply_power", "power_id": "strength", "target": "self", "amount": "!M!"}, {"op": "apply_power", "power_id": "draw_card", "target": "self", "amount": 2}],
			"flavor_cn": "领料机吐出第二张定额票。排在后面的人替你把它踩进了鞋底。",
		}, {
			"id": "s01_shock_brace", "name_cn": "拒止电幕", "rarity": RARE, "type": POWER, "target": ENEMY, "element": "lightning",
			"cost": 2, "upgraded_cost": 1, "base_block": 6, "styles": ["counter", "support"],
			"description_cn": "获得 !B! 点格挡、2 层荆棘和 2 层滚压装甲。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "apply_power", "power_id": "thorns", "target": "self", "amount": 2}, {"op": "apply_power", "power_id": "metallicize", "target": "self", "amount": 2}],
			"flavor_cn": "电幕后面有一个干燥的小平台。早班总把伞晾在那里，收工再把门拉开。",
		}, {
			"id": "s01_last_shelter", "name_cn": "最后一格掩体", "rarity": RARE, "type": SKILL,
			"cost": 2, "base_block": 11, "up_block": 4, "retain": true, "exhaust": true, "styles": ["counter", "support"],
			"description_cn": "获得 !B! 点格挡。若上一张打出的是攻击，下回合获得 2 点能量。保留。消耗。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "if_last_card_type", "card_type": ATTACK, "then": [{"op": "gain_energy_next_turn", "amount": 2}]}],
			"flavor_cn": "掩体坐得下两个合成体。擦掉墨渍后，钢板上露出三个分开的饭盒印。",
		}, {
			"id": "s01_recommission", "name_cn": "重开检修线", "rarity": RARE, "type": SKILL,
			"cost": 2, "upgraded_cost": 1, "base_block": 6, "exhaust": true, "styles": ["charge", "support"],
			"description_cn": "获得 !B! 点格挡。从消耗堆选 1 张攻击牌置入手牌，本回合其费用变为 0。消耗。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "fetch_pile_choose", "pile": "exhaust", "amount": 1, "filter_type": ATTACK, "cost_zero_turn": true}],
			"flavor_cn": "工线沉默了整整一代。当第一颗指示灯重新亮起，有人伸手查了查表，离交班还早。",
		},
	]
	for card: Dictionary in cards:
		var card_type: int = card.get("type", ATTACK)
		card["type"] = card_type
		card["target"] = card.get("target", ENEMY if card_type == ATTACK else SELF)
		card["color"] = STS.CardColor.RED
		card["rarity"] = card.get("rarity", COMMON)
		card["prototype_pool"] = true
		card["attack_type"] = "firearm" if card_type == ATTACK else ""
		var element: String = card.get("element", "")
		card["element"] = element
		if not element.is_empty():
			card["art_id"] = "element_" + element
	return cards
