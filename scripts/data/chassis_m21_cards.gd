extends RefCounted
## M-21 的检修设备可以改装为护盾、触发器，或用模块的积累提高输出。

const BASIC = STS.CardRarity.BASIC
const COMMON = STS.CardRarity.COMMON
const UNCOMMON = STS.CardRarity.UNCOMMON
const RARE = STS.CardRarity.RARE
const ATTACK = STS.CardType.ATTACK
const SKILL = STS.CardType.SKILL
const POWER = STS.CardType.POWER
const ENEMY = STS.CardTarget.ENEMY
const ALL = STS.CardTarget.ALL_ENEMIES
const RANDOM = STS.CardTarget.RANDOM_ENEMY
const SELF = STS.CardTarget.SELF


static func get_cards() -> Array[Dictionary]:
	var cards: Array[Dictionary] = [
		{
			"id": "m21_probe", "name_cn": "活动探臂", "type": ATTACK, "rarity": BASIC, "target": ENEMY, "cost": 1,
			"base_damage": 6, "up_damage": 3, "special_tags": ["starter", "strike"],
			"description_cn": "造成 !D! 点伤害。",
			"flavor_cn": "第六个关节磨出了侧隙。她摸出一截展柜金箔，垫了半丝回去。",
			"effects": [{"op": "damage", "amount": "!D!"}],
		},
		{
			"id": "m21_screen", "name_cn": "折面护片", "type": SKILL, "rarity": BASIC, "cost": 1,
			"base_block": 5, "up_block": 3, "special_tags": ["starter", "defend"],
			"description_cn": "获得 !B! 点格挡。",
			"flavor_cn": "折角锁得很响。失效的那一次，警卫把响声写成了验收结果。",
			"effects": [{"op": "block", "amount": "!B!"}],
		},
		{
			"id": "m21_relay", "name_cn": "检修接点", "type": SKILL, "rarity": BASIC, "cost": 1,
			"base_block": 3, "up_block": 2, "special_tags": ["starter"],
			"description_cn": "获得 !B! 点格挡，部署 1 个冷凝模块。",
			"flavor_cn": "接点浸着水。她按住舱盖，等只剩一颗水滴随泵声抖动。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "channel_orb", "orb_type": "frost"}],
		},
		{
			"id": "m21_dual_feeler", "name_cn": "双叉探杆", "type": ATTACK, "rarity": COMMON, "target": ENEMY, "cost": 1,
			"styles": ["combo"], "base_damage": 4, "up_damage": 1, "hits": 2,
			"description_cn": "造成 !D! 点伤害 !H! 次。",
			"flavor_cn": "两根叉臂从同一块钢上锯下，钢印被锯缝一分为二。",
			"effects": [{"op": "damage", "amount": "!D!", "hits": "!H!"}],
		},
		{
			"id": "m21_kiln_fan", "name_cn": "排热叶轮", "type": ATTACK, "rarity": COMMON, "target": ALL, "cost": 2,
			"element": "fire", "styles": ["charge"], "base_damage": 5, "up_damage": 2,
			"description_cn": "对所有敌人造成 !D! 点伤害。",
			"flavor_cn": "第一片叶轮刻了工号，剩下的五片只有开裂后重新焊接的痕迹。",
			"effects": [{"op": "damage_all", "amount": "!D!"}],
		},
		{
			"id": "m21_scrap_harpoon", "name_cn": "废轨牵引爪", "type": ATTACK, "rarity": COMMON, "target": ENEMY, "cost": 1,
			"element": "void", "styles": ["combo"], "base_damage": 5, "up_damage": 3,
			"description_cn": "造成 !D! 点伤害。",
			"flavor_cn": "锚爪没抓住承包商。它钩回了整根护栏，栏上还挂着验收签。",
			"effects": [{"op": "damage", "amount": "!D!"}],
		},
		{
			"id": "m21_foreman_ping", "name_cn": "回线测距", "type": ATTACK, "rarity": COMMON, "target": ENEMY, "cost": 1,
			"element": "arcane", "styles": ["charge"], "base_damage": 5, "up_damage": 2,
			"description_cn": "造成 !D! 点伤害，施加 1 层锁定。",
			"flavor_cn": "仪器把夜班工人回敲管道的声音识别成回波，深度准了三米。",
			"effects": [{"op": "damage", "amount": "!D!"}, {"op": "apply_power", "power_id": "lock_on", "amount": 1, "target": "target"}],
		},
		{
			"id": "m21_coolant_lug", "name_cn": "冷却摆锤", "type": ATTACK, "rarity": COMMON, "target": ENEMY, "cost": 1,
			"element": "ice", "styles": ["counter"], "base_damage": 5, "up_damage": 2, "base_block": 3,
			"description_cn": "造成 !D! 点伤害，获得 !B! 点格挡。",
			"flavor_cn": "锤头结了白霜。检修员把它靠在门边，隔天起有了顶门的位置。",
			"effects": [{"op": "damage", "amount": "!D!"}, {"op": "block", "amount": "!B!"}],
		},
		{
			"id": "m21_heat_sink", "name_cn": "隔热层", "type": SKILL, "rarity": COMMON, "cost": 1,
			"styles": ["support"], "base_block": 7, "up_block": 2, "base_magic": 3,
			"description_cn": "获得 !B! 点格挡。下回合开始时再获得 !M! 点格挡。",
			"flavor_cn": "旧隔热棉原本铺在住户窗台上，现在早一班热、晚一班凉。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "apply_power", "power_id": "next_turn_block", "amount": "!M!", "target": "self"}],
		},
		{
			"id": "m21_load_buffer", "name_cn": "错峰供电", "type": SKILL, "rarity": COMMON, "cost": 1,
			"styles": ["charge", "support"], "base_block": 4, "up_block": 3, "base_magic": 1,
			"description_cn": "获得 !B! 点格挡。下回合额外获得 !M! 能量。",
			"flavor_cn": "供电日历上所有深夜都是空格，那时候住户只能轮流开灯。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "gain_energy_next_turn", "amount": "!M!"}],
		},
		{
			"id": "m21_socket_fork", "name_cn": "分线座", "type": SKILL, "rarity": COMMON, "cost": 1,
			"styles": ["charge"], "base_block": 3, "up_block": 2, "exhaust": true,
			"description_cn": "增加 1 个模块槽位，获得 !B! 点格挡。消耗。",
			"flavor_cn": "两个接口只有一个领到瓷壳，另一个用工作服的布条缠着。",
			"effects": [{"op": "add_orb_slot", "amount": 1}, {"op": "block", "amount": "!B!"}],
		},
		{
			"id": "m21_salvage_signal", "name_cn": "回收信号", "type": SKILL, "rarity": COMMON, "cost": 1, "upgraded_cost": 0,
			"styles": ["combo"], "exhaust": true,
			"description_cn": "从弃牌堆选 1 张技能放回手牌。部署 1 个电弧模块。消耗。",
			"flavor_cn": "墙内的接收器捡来时只会播寻物广播，换一截天线便听见了回信。",
			"effects": [
				{"op": "fetch_pile_choose", "pile": "discard", "amount": 1, "filter_type": SKILL},
				{"op": "channel_orb", "orb_type": "lightning"},
			],
		},
		{
			"id": "m21_impact_weave", "name_cn": "反压铆带", "type": ATTACK, "rarity": COMMON, "target": ENEMY, "cost": 1,
			"element": "blast", "styles": ["counter"], "base_damage": 5, "up_damage": 2, "base_block": 5,
			"description_cn": "造成 !D! 点伤害。目标意图攻击时，获得 !B! 点格挡。",
			"flavor_cn": "铆带外侧写着「勿折」，反复挨打的那一段已经被卷成了弹簧。",
			"effects": [
				{"op": "damage", "amount": "!D!"},
				{"op": "if_enemy_intends_attack", "then": [{"op": "block", "amount": "!B!"}]},
			],
		},
		{
			"id": "m21_static_sheet", "name_cn": "回流贴片", "type": SKILL, "rarity": COMMON, "cost": 0,
			"styles": ["combo", "charge"], "base_block": 2, "up_block": 2, "exhaust": true,
			"description_cn": "获得 !B! 点格挡，激发并移除队首模块。消耗。",
			"flavor_cn": "值班员拆旧闸门时从背面揭下一张铜纸，揭口仍留着门的弧度。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "evoke_orb"}],
		},
		{
			"id": "m21_overrun_link", "name_cn": "拆线连击", "type": ATTACK, "rarity": COMMON, "target": RANDOM, "cost": 1,
			"styles": ["combo"], "base_damage": 3, "up_damage": 1, "hits": 2,
			"description_cn": "随机攻击 !H! 次，每次造成 !D! 点伤害。抽 1 张牌。",
			"flavor_cn": "拆线清单上只有断电的顺序，没人记录火星先烧到了哪块工牌。",
			"effects": [{"op": "damage_random", "amount": "!D!", "hits": "!H!"}, {"op": "draw", "amount": 1}],
		},
		{
			"id": "m21_bridge_mux", "name_cn": "成列传动", "type": ATTACK, "rarity": UNCOMMON, "target": ENEMY, "cost": 1,
			"styles": ["charge"], "base_damage": 2, "up_damage": 2, "base_magic": 2, "special_tags": ["detonator"],
			"description_cn": "引爆目标的印记。造成 !D! 点伤害，每个已部署的模块使伤害增加 !M! 点。",
			"flavor_cn": "诊断台按颜色画了权责图，故障时每一栏都亮成了同一个红色。",
			"effects": [{"op": "damage_per_X", "source": "orb_count", "per": "!M!", "base": "!D!"}],
		},
		{
			"id": "m21_resonance_sweep", "name_cn": "扫线排故", "type": ATTACK, "rarity": UNCOMMON, "target": ENEMY, "cost": 2,
			"element": "lightning", "styles": ["charge", "combo"], "base_damage": 6, "up_damage": 2, "hits": 2,
			"description_cn": "造成 !D! 点伤害 !H! 次，部署 1 个电弧模块。",
			"flavor_cn": "等这根天线转到工棚时，扬声器才播出完整的交班提示。",
			"effects": [{"op": "damage", "amount": "!D!", "hits": "!H!"}, {"op": "channel_orb", "orb_type": "lightning"}],
		},
		{
			"id": "m21_clutch_guard", "name_cn": "止逆卡钳", "type": SKILL, "rarity": UNCOMMON, "target": STS.CardTarget.SELF_AND_ENEMY, "cost": 1,
			"styles": ["counter"], "base_block": 6, "up_block": 3, "special_tags": ["parry"],
			"description_cn": "获得 !B! 点格挡。取消目标标有白菱形的攻击并反击 6 点。",
			"flavor_cn": "货梯下滑前她还没把护手拧紧，那只少一颗螺丝的卡钳列在免责条款首行。",
			"effects": [{"op": "block", "amount": "!B!"}],
		},
		{
			"id": "m21_coil_exchange", "name_cn": "换班回路", "type": SKILL, "rarity": UNCOMMON, "cost": 1,
			"styles": ["charge", "combo"], "base_magic": 1, "up_magic": 1,
			"description_cn": "激发并移除队首模块，部署 1 个蓄压模块。抽 !M! 张牌。",
			"flavor_cn": "老线圈退下来还热，接班的人隔着袖子一路把它送到回收箱。",
			"effects": [{"op": "evoke_orb"}, {"op": "channel_orb", "orb_type": "dark"}, {"op": "draw", "amount": "!M!"}],
		},
		{
			"id": "m21_pressure_meter", "name_cn": "压力分账", "type": POWER, "rarity": UNCOMMON, "cost": 2,
			"styles": ["charge", "support"], "base_magic": 1, "up_magic": 1,
			"description_cn": "获得 !M! 点集中，部署 1 个冷凝模块。",
			"flavor_cn": "总表只在爆管时记下峰值；这只分表抄着每个夜班的波动。",
			"effects": [{"op": "apply_power", "power_id": "focus", "amount": "!M!", "target": "self"}, {"op": "channel_orb", "orb_type": "frost"}],
		},
		{
			"id": "m21_phase_jump", "name_cn": "间歇试机", "type": SKILL, "rarity": UNCOMMON, "cost": 1, "upgraded_cost": 0,
			"styles": ["charge"], "exhaust": true,
			"description_cn": "激发队首模块，保留该模块。消耗。",
			"flavor_cn": "试机电表只准跳一次。她接上第二只，等两只表针在同一刻回零。",
			"effects": [{"op": "evoke_orb", "remove": false}],
		},
		{
			"id": "m21_null_bell", "name_cn": "空腔报警", "type": ATTACK, "rarity": UNCOMMON, "target": ALL, "cost": 2,
			"element": "arcane", "styles": ["charge"], "base_damage": 5, "up_damage": 3,
			"description_cn": "对所有敌人造成 !D! 点伤害，施加 2 层锁定。",
			"flavor_cn": "只有空舱会把报警声放大四倍。装满人的那些舱室几乎听不见。",
			"effects": [{"op": "damage_all", "amount": "!D!"}, {"op": "apply_power_all", "power_id": "lock_on", "amount": 2}],
		},
		{
			"id": "m21_crossfeed", "name_cn": "跨线馈能", "type": SKILL, "rarity": UNCOMMON, "cost": 2, "upgraded_cost": 1,
			"styles": ["charge", "support"], "exhaust": true,
			"description_cn": "部署 1 个等离子模块及 1 个电弧模块。消耗。",
			"flavor_cn": "馈线原本分给两户，焊口上刻着「次序待定」。两户沿用了十年。",
			"effects": [{"op": "channel_orb", "orb_type": "plasma"}, {"op": "channel_orb", "orb_type": "lightning"}],
		},
		{
			"id": "m21_gasket_memory", "name_cn": "复合垫片", "type": SKILL, "rarity": UNCOMMON, "cost": 1,
			"styles": ["support", "counter"], "base_block": 4, "up_block": 2, "base_magic": 2,
			"description_cn": "获得 !B! 点格挡。每种已部署的模块使格挡增加 !M! 点。",
			"flavor_cn": "剥开垫片能数出四层颜色，每一层都从当年停用的工服上裁出来。",
			"effects": [{"op": "gain_block_per_X", "source": "unique_orbs", "per": "!M!", "base": "!B!"}],
		},
		{
			"id": "m21_foundry_network", "name_cn": "熔炉联供", "type": POWER, "rarity": RARE, "cost": 3, "upgraded_cost": 2,
			"styles": ["charge", "support"],
			"description_cn": "增加 2 个模块槽位，部署 1 个等离子模块和 1 个冷凝模块。",
			"flavor_cn": "联供合同按厂牌盖章，夜班把旁路接到宿舍后，整层才第一次有了热水。",
			"effects": [
				{"op": "add_orb_slot", "amount": 2},
				{"op": "channel_orb", "orb_type": "plasma"},
				{"op": "channel_orb", "orb_type": "frost"},
			],
		},
		{
			"id": "m21_archive_switch", "name_cn": "巡线镜像", "type": POWER, "rarity": RARE, "cost": 2, "upgraded_cost": 1,
			"styles": ["combo", "charge"],
			"description_cn": "每回合开始时，额外抽 1 张牌并触发队首模块的被动效果一次。",
			"flavor_cn": "备用记录只存了一半，它记下了停电期间值守员在表格上打的每一个点。",
			"effects": [
				{"op": "apply_power", "power_id": "machine_learning", "amount": 1, "target": "self"},
				{"op": "apply_power", "power_id": "loop", "amount": 1, "target": "self"},
			],
		},
		{
			"id": "m21_vacuum_forge", "name_cn": "真空喷铆", "type": ATTACK, "rarity": RARE, "target": ENEMY, "cost": 2,
			"element": "void", "styles": ["combo", "charge"], "base_damage": 12, "up_damage": 4, "exhaust": true,
			"description_cn": "造成 !D! 点穿透伤害，激发并移除队首模块。消耗。",
			"flavor_cn": "喷口突然静得像停工。隔着三道门的人只听见一颗铆钉落进托盘。",
			"effects": [{"op": "damage", "amount": "!D!", "pierce_block": true}, {"op": "evoke_orb"}],
		},
		{
			"id": "m21_brownout_basket", "name_cn": "失电保护", "type": SKILL, "rarity": RARE, "cost": 2,
			"styles": ["counter", "support"], "base_block": 8, "up_block": 4, "exhaust": true,
			"description_cn": "获得 !B! 点格挡及 1 层缓冲层，部署 1 个冷凝模块。消耗。",
			"flavor_cn": "停电的三秒里，一束测温纸记录下所有事，值班室最后把它贴在门上。",
			"effects": [
				{"op": "block", "amount": "!B!"},
				{"op": "apply_power", "power_id": "buffer", "amount": 1, "target": "self"},
				{"op": "channel_orb", "orb_type": "frost"},
			],
		},
		{
			"id": "m21_full_shift", "name_cn": "全线交班", "type": ATTACK, "rarity": RARE, "target": ALL, "cost": 3,
			"element": "blast", "styles": ["charge"], "base_damage": 4, "up_damage": 3, "base_magic": 2, "exhaust": true,
			"description_cn": "对所有敌人造成 !D! 点伤害。每个已部署的模块使伤害增加 !M! 点。然后激发并移除所有模块。消耗。",
			"flavor_cn": "汽笛过后线上的灯按次序暗下去，老班长只在最后一盏熄灭时盖章。",
			"effects": [
				{"op": "damage_per_X", "source": "orb_count", "per": "!M!", "base": "!D!", "all_enemies": true},
				{"op": "evoke_all_orbs"},
			],
		},
		{
			"id": "m21_ground_line", "name_cn": "接地封存", "type": POWER, "rarity": RARE, "cost": 2, "upgraded_cost": 1,
			"styles": ["support", "counter"],
			"description_cn": "获得 1 层人工制品和 3 层滚压装甲。部署 1 个冷凝模块。",
			"flavor_cn": "铜排真的接进了土层。有人在地铁停运后爬到最下面，亲眼查过。",
			"effects": [
				{"op": "apply_power", "power_id": "artifact", "amount": 1, "target": "self"},
				{"op": "apply_power", "power_id": "metallicize", "amount": 3, "target": "self"},
				{"op": "channel_orb", "orb_type": "frost"},
			],
		},
	]
	for card: Dictionary in cards:
		card["prototype_pool"] = true
		card["color"] = STS.CardColor.BLUE
		card["attack_type"] = "mechanical" if card["type"] == ATTACK else ""
		card["target"] = card.get("target", SELF)
		card["element"] = card.get("element", "")
		card["styles"] = card.get("styles", [])
		var element: String = str(card["element"])
		if not element.is_empty():
			card["art_id"] = "element_" + element
	return cards
