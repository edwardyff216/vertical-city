extends RefCounted
## S-07 以低费进攻接换步，借敌方意图架势，也能转向蓄力或持续护甲。

const ATTACK: int = STS.CardType.ATTACK
const SKILL: int = STS.CardType.SKILL
const POWER: int = STS.CardType.POWER
const ENEMY: int = STS.CardTarget.ENEMY
const SELF: int = STS.CardTarget.SELF
const ALL_ENEMIES: int = STS.CardTarget.ALL_ENEMIES
const RANDOM_ENEMY: int = STS.CardTarget.RANDOM_ENEMY
const SELF_AND_ENEMY: int = STS.CardTarget.SELF_AND_ENEMY


static func get_cards() -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	for group: Array in [
		[STS.CardRarity.BASIC, _starting_cards()],
		[STS.CardRarity.COMMON, _common_cards()],
		[STS.CardRarity.UNCOMMON, _uncommon_cards()],
		[STS.CardRarity.RARE, _rare_cards()],
	]:
		for card: Dictionary in group[1]:
			card.id = "s07_" + str(card.id)
			card.color = STS.CardColor.GREEN
			card.rarity = group[0]
			card.prototype_pool = true
			card.element = card.get("element", "")
			card.attack_type = "blade" if card.type == ATTACK or card.get("special_tags", []).has("parry") else ""
			card.art_id = "element_" + str(card.element) if not card.element.is_empty() else card.id
			cards.append(card)
	return cards


static func _starting_cards() -> Array[Dictionary]:
	return [
		{
			"id": "cut", "name_cn": "贴墙切", "type": ATTACK, "target": ENEMY, "cost": 1, "styles": ["combo"],
			"special_tags": ["starter", "strike"],
			"base_damage": 6, "up_damage": 3, "description_cn": "造成 !D! 点伤害。",
			"effects": [{"op": "damage", "amount": "!D!"}],
			"flavor_cn": "矮巷里谁先举刀谁就碰墙。你磨掉刀背一角，留下握得住的位置。",
		}, {
			"id": "step", "name_cn": "贴地移步", "type": SKILL, "target": SELF, "cost": 1, "styles": ["support"],
			"special_tags": ["starter", "defend"],
			"base_block": 5, "up_block": 3, "description_cn": "获得 !B! 点格挡。",
			"effects": [{"op": "block", "amount": "!B!"}],
			"flavor_cn": "防滑漆只刷在巡查员经过的地方。你的鞋底记得剩下每一段。",
		}, {
			"id": "guard", "name_cn": "反握短刃", "type": ATTACK, "target": ENEMY, "cost": 1, "styles": ["counter"],
			"special_tags": ["starter"],
			"base_damage": 5, "up_damage": 2, "base_block": 3, "up_block": 2,
			"description_cn": "造成 !D! 点伤害。如果目标准备攻击，获得 !B! 点格挡。",
			"effects": [{"op": "if_enemy_intends_attack", "then": [{"op": "block", "amount": "!B!"}]}, {"op": "damage", "amount": "!D!"}],
			"flavor_cn": "护腕里的夹板来自旧工资牌。贴着手臂的一面还留着自己的号。",
		},
	]


static func _common_cards() -> Array[Dictionary]:
	return [
		{
			"id": "heel_spark", "name_cn": "擦阶火刃", "type": ATTACK, "target": ENEMY, "cost": 1,
			"element": "fire", "styles": ["combo"], "base_damage": 6, "up_damage": 3,
			"description_cn": "造成 !D! 点伤害。",
			"effects": [{"op": "damage", "amount": "!D!"}],
			"flavor_cn": "你踏过那节裸露的钢梯。鞋跟飞走一粒火星，再也没听见落地声。",
		}, {
			"id": "cold_edge", "name_cn": "霜锉", "type": ATTACK, "target": ENEMY, "cost": 1,
			"element": "ice", "styles": ["counter"], "base_damage": 5, "up_damage": 2, "base_block": 2, "up_block": 1,
			"description_cn": "造成 !D! 点伤害。获得 !B! 点格挡。",
			"effects": [{"op": "damage", "amount": "!D!"}, {"op": "block", "amount": "!B!"}],
			"flavor_cn": "冷库门闩贴过袖口，布上便多了一圈霜。夜班的人都从里面推门。",
		}, {
			"id": "jump_wire", "name_cn": "跨接弧切", "type": ATTACK, "target": ENEMY, "cost": 1,
			"element": "lightning", "styles": ["charge"], "base_damage": 6, "up_damage": 3,
			"description_cn": "造成 !D! 点伤害。",
			"effects": [{"op": "damage", "amount": "!D!"}],
			"flavor_cn": "两根线原来走的是两班通道。漏电以后，报修单只肯认其中一条。",
		}, {
			"id": "latch_wedge", "name_cn": "撬扣", "type": ATTACK, "target": ENEMY, "cost": 1,
			"element": "blast", "styles": ["counter"], "base_damage": 5, "up_damage": 2, "base_block": 2, "up_block": 1,
			"description_cn": "造成 !D! 点伤害。获得 !B! 点格挡。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "damage", "amount": "!D!"}],
			"flavor_cn": "门扣做得很厚，铰边却只有两颗铆钉。图纸上没有画工人进出的方向。",
		}, {
			"id": "return_hook", "name_cn": "回钩短割", "type": ATTACK, "target": ENEMY, "cost": 1,
			"element": "void", "styles": ["combo", "support"], "base_damage": 5, "up_damage": 3,
			"description_cn": "造成 !D! 点伤害。",
			"effects": [{"op": "damage", "amount": "!D!"}],
			"flavor_cn": "缝补棚的旧裁刀缺了刀尖。有人把它弯出一个钩，专门捡平台下面的线轴。",
		}, {
			"id": "chalk_score", "name_cn": "描缝刻刀", "type": ATTACK, "target": ENEMY, "cost": 1,
			"element": "arcane", "styles": ["charge"], "base_damage": 4, "up_damage": 3,
			"description_cn": "造成 !D! 点伤害。如果上一张打出的是技能牌，抽 1 张牌。",
			"effects": [{"op": "damage", "amount": "!D!"}, {"op": "if_last_card_type", "card_type": SKILL, "then": [{"op": "draw", "amount": 1}]}],
			"flavor_cn": "缝隙里嵌着一整排不同年代的粉笔。描到尽头，才碰见最早那道刻痕。",
		}, {
			"id": "string_step", "name_cn": "线绊滑步", "type": ATTACK, "target": ENEMY, "cost": 0,
			"styles": ["combo", "counter"], "base_damage": 3, "up_damage": 2, "base_block": 2, "up_block": 1,
			"description_cn": "造成 !D! 点伤害。如果目标准备攻击，获得 !B! 点格挡。",
			"effects": [{"op": "if_enemy_intends_attack", "then": [{"op": "block", "amount": "!B!"}]}, {"op": "damage", "amount": "!D!"}],
			"flavor_cn": "你用鞋头挑开警戒线。另一头是一个空罐，写着上个月换班的日期。",
		}, {
			"id": "catwalk_sweep", "name_cn": "窄桥横掠", "type": ATTACK, "target": ALL_ENEMIES, "cost": 1,
			"styles": ["combo"], "base_damage": 4, "up_damage": 2, "hits": 2,
			"description_cn": "对所有敌人造成 !D! 点伤害 !H! 次。",
			"effects": [{"op": "damage_all", "amount": "!D!", "hits": "!H!"}],
			"flavor_cn": "桥面为一人宽，警卫却总是并肩巡逻。你从栏杆上量过他们腾挪的距离。",
		}, {
			"id": "strap_shift", "name_cn": "换肩束带", "type": SKILL, "target": SELF, "cost": 1,
			"styles": ["combo", "support"], "base_block": 4, "up_block": 2, "base_magic": 1, "up_magic": 1,
			"description_cn": "获得 !B! 点格挡。如果上一张打出的是攻击牌，抽 !M! 张牌。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "if_last_card_type", "card_type": ATTACK, "then": [{"op": "draw", "amount": "!M!"}]}],
			"flavor_cn": "带子右侧磨出了孔。你换过肩才发现，左边每一段其实早就多打了一扣。",
		}, {
			"id": "lace_brace", "name_cn": "束袖蓄势", "type": SKILL, "target": SELF, "cost": 1,
			"styles": ["charge", "support"], "base_block": 4, "up_block": 3,
			"description_cn": "获得 !B! 点格挡。下回合额外获得 1 点能量。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "gain_energy_next_turn", "amount": 1}],
			"flavor_cn": "修衣匠把收袖的绳结留在外侧。再往里一寸，就够不到码头的临时工了。",
		}, {
			"id": "crowded_landing", "name_cn": "人群借位", "type": SKILL, "target": SELF, "cost": 1,
			"styles": ["support"], "base_block": 4, "up_block": 2, "base_magic": 2,
			"description_cn": "获得 !B! 点格挡。每有 1 名存活敌人，额外获得 !M! 点格挡。",
			"effects": [{"op": "gain_block_per_X", "source": "enemy_count", "base": "!B!", "per": "!M!"}],
			"flavor_cn": "撤班钟一响，楼梯口往往只能看见肩膀。你曾跟着队伍一直挤到仓库门外。",
		}, {
			"id": "stair_drill", "name_cn": "楼梯练习", "type": POWER, "target": SELF, "cost": 1,
			"styles": ["counter", "support"], "base_magic": 1, "up_magic": 1,
			"description_cn": "获得 1 点敏捷和 !M! 层反击装甲。",
			"effects": [{"op": "apply_power", "power_id": "dexterity", "amount": 1}, {"op": "apply_power", "power_id": "thorns", "amount": "!M!"}],
			"flavor_cn": "楼梯沿墙那排凹痕并不等距。起初有人穿靴子练，后来连靴子也抵了晚饭。",
		},
	]


static func _uncommon_cards() -> Array[Dictionary]:
	return [
		{
			"id": "joint_parry", "name_cn": "肘侧卸锋", "type": SKILL, "target": SELF_AND_ENEMY, "cost": 1,
			"styles": ["counter"], "base_block": 4, "up_block": 2, "special_tags": ["parry"],
			"description_cn": "获得 !B! 点格挡。取消选定目标的白菱形攻击，反击 6 点。",
			"effects": [{"op": "block", "amount": "!B!"}],
			"flavor_cn": "停在衣肘的裂线刚好能塞进一截旧绷带。你用另一只手把它挑紧。",
		}, {
			"id": "cutting_route", "name_cn": "截路三折", "type": ATTACK, "target": RANDOM_ENEMY, "cost": 1,
			"styles": ["combo"], "base_damage": 4, "up_damage": 1, "hits": 3,
			"description_cn": "随机造成 !D! 点伤害 !H! 次。每次独立选择目标。",
			"effects": [{"op": "damage_random", "amount": "!D!", "hits": "!H!"}],
			"flavor_cn": "长廊一共有三处转角。旧班长经过每一处时都会弹刀背，下一班循声应答。",
		}, {
			"id": "burst_seam", "name_cn": "拆封一线", "type": ATTACK, "target": ENEMY, "cost": 1,
			"styles": ["charge", "combo"], "base_damage": 8, "up_damage": 4, "special_tags": ["detonator"],
			"description_cn": "造成 !D! 点伤害。引爆目标的印记。",
			"effects": [{"op": "damage", "amount": "!D!"}],
			"flavor_cn": "封条上的虚线窄得容不下一支笔，刀尖一压却整齐得像出厂一样。",
		}, {
			"id": "turnstile_knee", "name_cn": "闸口侧踢", "type": ATTACK, "target": ENEMY, "cost": 1,
			"element": "blast", "styles": ["counter", "combo"], "base_damage": 7, "up_damage": 4,
			"description_cn": "造成 !D! 点伤害。如果上一张打出的是技能牌，获得 4 点格挡。",
			"effects": [{"op": "damage", "amount": "!D!"}, {"op": "if_last_card_type", "card_type": SKILL, "then": [{"op": "block", "amount": 4}]}],
			"flavor_cn": "检票闸落锁后会先试探半下。清洁工在机架上专门留了一块软包脚的位置。",
		}, {
			"id": "sleeve_crease", "name_cn": "折袖藏步", "type": SKILL, "target": SELF, "cost": 0,
			"styles": ["combo", "support"], "base_block": 3, "up_block": 2, "exhaust": true,
			"description_cn": "获得 !B! 点格挡。抽 1 张牌。消耗。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "draw", "amount": 1}],
			"flavor_cn": "清晨的袖口还带着熨过的折痕。把证件塞进去，正好遮住前段补丁。",
		}, {
			"id": "winter_guard", "name_cn": "冰檐收刀", "type": SKILL, "target": SELF_AND_ENEMY, "cost": 1,
			"element": "ice", "styles": ["support", "counter"], "base_block": 6, "up_block": 3,
			"description_cn": "获得 !B! 点格挡。下回合开始时保留剩余格挡。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "apply_power", "power_id": "blur", "target": "self", "amount": 1}],
			"flavor_cn": "流到檐下的水冻成一道皱边。撑过整个夜班以后，下面那扇门终于能关严。",
		}, {
			"id": "common_bandage", "name_cn": "公用止血带", "type": SKILL, "target": SELF, "cost": 1,
			"styles": ["support"], "base_block": 5, "up_block": 2, "base_magic": 2, "up_magic": 1, "exhaust": true, "special_tags": ["healing"],
			"description_cn": "获得 !B! 点格挡。回复 !M! 点生命。消耗。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "heal", "amount": "!M!"}],
			"flavor_cn": "工具柜里的人每次用完都会把布卷洗净。最后一个打结的人没在签到簿上留下名字。",
		}, {
			"id": "counted_breath", "name_cn": "数步调息", "type": SKILL, "target": SELF, "cost": 1,
			"styles": ["charge", "support"], "base_magic": 1, "up_magic": 1,
			"description_cn": "下回合额外抽 !M! 张牌，并额外获得 1 点能量。如果上一张打出的是攻击牌，获得 4 点格挡。",
			"effects": [{"op": "apply_power", "power_id": "draw_card", "amount": "!M!"}, {"op": "gain_energy_next_turn", "amount": 1},
				{"op": "if_last_card_type", "card_type": ATTACK, "then": [{"op": "block", "amount": 4}]}],
			"flavor_cn": "排气阀每隔七步漏一次声。你把呼吸调到第八步，从此没人能靠气声数出你的位置。",
		}, {
			"id": "hinge_lining", "name_cn": "硌刀衬里", "type": POWER, "target": SELF, "cost": 1,
			"styles": ["counter"], "base_magic": 2, "up_magic": 1,
			"description_cn": "获得 !M! 层反击装甲和 2 层多层护甲。",
			"effects": [{"op": "apply_power", "power_id": "thorns", "amount": "!M!"}, {"op": "apply_power", "power_id": "plated_armor", "amount": 2}],
			"flavor_cn": "拆下来的门轴塞在夹克下摆，比厂里发过的硬衬更服帖。留下锈印的那面朝里。",
		},
	]


static func _rare_cards() -> Array[Dictionary]:
	return [
		{
			"id": "lightwell_drop", "name_cn": "天井坠切", "type": ATTACK, "target": ENEMY, "cost": 2,
			"element": "void", "styles": ["charge", "combo"], "base_damage": 12, "up_damage": 4, "base_magic": 2,
			"description_cn": "造成 !D! 点伤害。此前本回合每打出 1 张牌，额外造成 !M! 点伤害。",
			"effects": [{"op": "damage_per_X", "source": "cards_played_turn", "base": "!D!", "per": "!M!"}],
			"flavor_cn": "天井底下只亮一格消防灯。失修的升降机扑过那里，隔了许久才有响声。",
		}, {
			"id": "cinder_crosscut", "name_cn": "双向清轨", "type": ATTACK, "target": ALL_ENEMIES, "cost": 2,
			"element": "fire", "styles": ["combo", "charge"], "base_damage": 6, "up_damage": 2, "hits": 2,
			"description_cn": "对所有敌人造成 !D! 点伤害 !H! 次。若上一张打出的是技能牌，获得 5 点格挡。",
			"effects": [{"op": "damage_all", "amount": "!D!", "hits": "!H!"}, {"op": "if_last_card_type", "card_type": SKILL, "then": [{"op": "block", "amount": 5}]}],
			"flavor_cn": "最后一列车为避让施工班让了两声笛。轨道冷透之后，那两声还留在狭道里。",
		}, {
			"id": "clamp_release", "name_cn": "线夹开闸", "type": ATTACK, "target": ENEMY, "cost": 2,
			"element": "arcane", "styles": ["charge"], "base_damage": 11, "up_damage": 4, "special_tags": ["detonator"],
			"description_cn": "造成 !D! 点穿透格挡的伤害。引爆目标的印记。如果目标准备攻击，获得 6 点格挡。",
			"effects": [{"op": "if_enemy_intends_attack", "then": [{"op": "block", "amount": 6}]}, {"op": "damage", "amount": "!D!", "pierce_block": true}],
			"flavor_cn": "绘在夹臂上的分线图没有标写闸后机房。有人用针尖在空白处记下进去的人数。",
		}, {
			"id": "safety_glass", "name_cn": "碎窗回鞘", "type": SKILL, "target": SELF_AND_ENEMY, "cost": 2,
			"element": "lightning", "styles": ["counter", "charge"], "base_block": 9, "up_block": 3,
			"retain": true, "special_tags": ["parry"],
			"description_cn": "获得 !B! 点格挡。取消选定目标的白菱形攻击，反击 6 点。下回合额外获得 1 点能量。保留。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "gain_energy_next_turn", "amount": 1}],
			"flavor_cn": "防爆窗裂开的时候，铁丝网把碎玻璃挂得整整齐齐。靠里那面还有一行发亮的擦痕。",
		}, {
			"id": "borrowed_platform", "name_cn": "借用月台", "type": SKILL, "target": SELF, "cost": 2,
			"styles": ["support", "charge"], "base_block": 12, "up_block": 4, "base_magic": 2,
			"description_cn": "获得 !B! 点格挡。下回合开始时保留剩余格挡，并额外抽 !M! 张牌。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "apply_power", "power_id": "blur", "amount": 1},
				{"op": "apply_power", "power_id": "draw_card", "amount": "!M!"}],
			"flavor_cn": "月台上的候车线早就贴到边缘。你把小队领到门柱背后的几块窄瓷砖上。",
		}, {
			"id": "salvage_stays", "name_cn": "拾荒织甲", "type": POWER, "target": SELF, "cost": 2,
			"styles": ["support", "counter"], "base_magic": 3, "up_magic": 1,
			"description_cn": "获得 !M! 层滚压装甲、1 点敏捷与 2 层反击装甲。",
			"effects": [{"op": "apply_power", "power_id": "metallicize", "amount": "!M!"},
				{"op": "apply_power", "power_id": "dexterity", "amount": 1},
				{"op": "apply_power", "power_id": "thorns", "amount": 2}],
			"flavor_cn": "旧交通护甲的每块叠片都能单独换。你从四种制服里拆齐了整件夹克才用得上的扣子。",
		},
	]
