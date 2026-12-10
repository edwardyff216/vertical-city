extends RefCounted
## 01 的常规卡池与独立器材箱。部件槽位顺序也是调件取样的固定顺序。

const ATTACK := STS.CardType.ATTACK
const SKILL := STS.CardType.SKILL
const POWER := STS.CardType.POWER
const SLOTS := ["barrel", "stock", "sight", "magazine"]
const SLOT_NAMES := {"barrel":"枪管", "stock":"枪托", "sight":"瞄具", "magazine":"弹匣"}
const DEFAULT_LOADOUT := {
	"barrel":"r01_part_01_barrel", "stock":"r01_part_02_stock",
	"sight":"r01_part_03_sight", "magazine":"r01_part_05_magazine",
}
const PARTS := [
	[
		["超长双轨管","平稳射击的首段 +4 伤，并忽略目标最多 4 格挡。"],
		["独脚托腮托","回合末，若本回合尚未攻击，后坐清零。"],
		["长焦测距镜","平稳射击对易伤目标的伤害乘数提高至 1.75。"],
		["高压单格电容块","弹容变为 1。非应急射击的首段 +4 伤。"],
	], [
		["宽口扩散管","首段对主目标 −1 伤，同时对其他存活敌人各溅射 3 伤。"],
		["液压缓冲托","每回合第一张枪牌不增加后坐。失稳射击照常清零。"],
		["广角全息镜","主目标有易伤时，所有溅射伤害 +2。"],
		["高容圆弹鼓","弹容 +2。本场首次装入时补 2 发。"],
	], [
		["六角消音护套","每回合首张实际费用为 0 或 1 的枪牌结算伤害后，抽 1 张。"],
		["伸缩框架托","每回合打出第一张技能后，后坐减 2。"],
		["微型热成像镜","每回合首次攻击意图攻击的目标时，先施加 1 易伤。"],
		["弧形加长匣","弹容 +1。每回合首次在常规抽牌阶段以外抽牌后，补 1 发。"],
	], [
		["三管热能管","枪牌额外造成 2 点直接伤害。失稳射击后失去 2 生命。"],
		["外接电池配重托","每回合首次失稳射击后获得 1 能量。"],
		["热量条监测仪","失稳射击对易伤目标的伤害乘数提高至 2。"],
		["并联双弹匣","每回合第二张枪牌结算后补 2 发。"],
	], [
		["折叠防暴盾","枪牌每段基础伤害 −1，射击结算后获得 3 格挡。"],
		["战术小包臂托","职业技能获得格挡时，后坐减 1。"],
		["双天线雷达","每回合首张枪牌命中意图攻击的目标时，获得 4 格挡。"],
		["透明减震支援仓","回合末若还有弹药，获得 3 格挡。"],
	],
]

const CARD_FLAVOR := [
	"她把猫往怀里收了收，脚尖抵住门槛。",
	"兜帽底下还露着一截胡须，她又拉低了一点。",
	"她的袖子比看上去沉，特别是右边那只。",
	"一枚零件滑出包口，正好被猫按回原处。",
	"猫耳向前抖了两下，接着又趴了回去。",
	"隔板上沿露出她的两只眼睛，还有一对猫耳。",
	"雨水沿棚边滴落。她等了整整两滴。",
	"她的手沿猫背滑下去。第五下时，猫终于松开了爪。",
	"铜壳在鞋边滚了一圈，猫把它拨回她手心。",
	"她挪了半步，让招牌的光落在刻度上。",
	"猫脚边那条黄线，一直通到门的另一头。",
	"她夹起烟头又松手，指套的线头烫卷了一点。",
	"鞋尖轻轻一落，袖口的响声也停了。",
	"灯从背后照过来，铁门上的影子叠作一条。",
	"一团白雾留在观察窗上，旁边多了个更小的鼻印。",
	"她还在翻页，怀里的两只耳朵已经转向门口。",
	"她把旧胶布按紧，手指正好落进那道凹痕。",
	"前方的栏杆只容一人。她把猫揣得更紧。",
	"第三格终于亮起，猫把眼睛眯成了一条线。",
	"器材箱的衬布上还留着它的轮廓。",
	"大衣下面鼓起一个小包。小包很轻地呼噜了一声。",
	"棚顶的雨越下越急，她那声轻笑也混了进去。",
	"拧到最后一扣，猫从袖口抽回搭着的爪子。",
	"最后一格亮着。她和猫一齐看了一眼。",
	"收货人的方框太小，猫爪的印子压到了边线。",
	"四声过后，她把手指挨个藏回袖里。",
	"她向后一步，给脚边那条尾巴让开位置。",
	"清单压在睡猫肚皮底下，她从纸边轻轻抽出工具。",
	"猫眼刚闭上，她连呼吸都放轻了。",
	"四个位置各响一声。她用空下来的手托住猫。",
]

const PART_FLAVOR := [
	"她鼓腮扛着长轨。猫已爬到了最高处。",
	"她的下巴刚够到托垫，靴跟又偷偷踮高了一点。",
	"镜筒里一只猫眼睁得老大。另一端的她眯起了眼。",
	"唯一的指示灯藏在猫爪底下，她歪过头再看一眼。",
	"宽口的圆影罩住她整顶兜帽，猫先从边缘探出头来。",
	"托垫压住了袖口。她抿着嘴，悄悄把手抽回来。",
	"镜面上，一人一猫的脑袋正好分在两边。",
	"她举着弹鼓仔细研究，猫已经伸爪转了半圈。",
	"她把六角护套抱在胸前。猫挑了一面平的当枕头。",
	"框托勾住兜帽绳。她回头瞪它，猫也跟着瞪。",
	"镜里那只布袋透出一团暖光，偶尔抖一抖耳朵。",
	"她顺着弯匣摸到底，摸到的却是猫尾巴。",
	"三管冒着热气。她两手端得很远，鼻尖还是皱了皱。",
	"电池一沉，前襟里东倒西歪的猫反倒坐稳了。",
	"她盯着红线。额角的汗珠刚好停在同一高度。",
	"两个小窗亮得不一样。她用袖子擦了又擦。",
	"她隔着观察窗松了口气，猫在盾顶翻了个身。",
	"从小包里伸出来的爪子，把工具推到了她手心。",
	"两根天线从兜帽旁探出，一人一猫同时偏过了头。",
	"猫隔着小窗打哈欠。她把衣摆垫在仓底。",
]

static func part_id(kit: int, slot: String) -> String:
	return "r01_part_%02d_%s" % [kit, slot]

static func part_name(id: String) -> String:
	var slot: String = id.get_slice("_", 3)
	var kit: int = id.get_slice("_", 2).to_int()
	if not SLOTS.has(slot) or kit < 1 or kit > PARTS.size() or id != part_id(kit,slot):
		return ""
	return PARTS[kit - 1][SLOTS.find(slot)][0]

static func _card(name_cn: String, type: int, style: String, cost: int, description: String, values: Dictionary = {}) -> Dictionary:
	var def: Dictionary = {
		"name_cn":name_cn, "type":type, "styles":[style], "cost":cost, "description_cn":description,
		"target":STS.CardTarget.ENEMY if type == ATTACK else STS.CardTarget.SELF,
		"attack_type":"firearm" if type == ATTACK else "", "prototype_pool":true,
		"color":STS.CardColor.RED, "special_tags":["runner_v2"],
	}
	def.merge(values, true)
	return def

static func get_cards() -> Array[Dictionary]:
	var cards: Array[Dictionary] = [
		_card("别靠太近", ATTACK, "charge", 1, "造成 !D! 伤害。", {"base_damage":6, "up_damage":3}),
		_card("兜帽拉低", SKILL, "counter", 1, "获得 !B! 格挡。后坐减 1。", {"base_block":5, "up_block":3}),
		_card("袖口藏弹", SKILL, "combo", 1, "补 !M! 发，抽 1 张。", {"base_magic":2, "up_magic":1}),
		_card("翻找挂包", SKILL, "support", 1, "调件一次。选择一槽，从最多三件中挑一件待装，可跳过。", {"upgraded_cost":0}),
		_card("两声短响", ATTACK, "combo", 1, "造成 !D! 伤害 !H! 次。", {"base_damage":3, "up_damage":1, "hits":2}),
		_card("隔板另一边", ATTACK, "counter", 1, "造成 !D! 伤害。出牌时有格挡，本次射击后后坐减 2。", {"base_damage":5, "up_damage":2}),
		_card("雨棚下的单发", ATTACK, "charge", 1, "造成 !D! 伤害。射击前后坐为 0 时 +2 伤。", {"base_damage":6, "up_damage":2, "element":"ice"}),
		_card("顺一下毛", SKILL, "support", 1, "获得 !B! 格挡。若本回合尚未攻击，补 1 发。", {"base_block":6, "up_block":3}),
		_card("捡回一颗", SKILL, "combo", 0, "补 1 发，本战首次打出本牌时抽 !M! 张。消耗。", {"base_magic":1, "up_magic":1, "exhaust":true}),
		_card("借一点灯", SKILL, "charge", 0, "下张枪牌无视失稳减伤，仍清除满后坐。抽 1 张。", {"upgraded_description_cn":"下张枪牌无视失稳减伤，仍清除满后坐。抽 1 张，补 1 发。"}),
		_card("看准黄线", ATTACK, "charge", 1, "造成 !D! 伤害。对目标施加 1 易伤。", {"base_damage":5, "up_damage":3, "element":"arcane"}),
		_card("烟头还烫", ATTACK, "combo", 1, "造成 !D! 伤害。射击前后坐为 2 或 3，补 1 发。", {"base_damage":7, "up_damage":3, "element":"fire"}),
		_card("轻点脚尖", SKILL, "counter", 0, "获得 !B! 格挡，后坐减 1。消耗。", {"base_block":3, "up_block":2, "exhaust":true}),
		_card("一线两影", ATTACK, "charge", 1, "造成 !D! 伤害。目标以外最靠前的敌人受 3 伤。", {"base_damage":6, "up_damage":2, "element":"void"}),
		_card("观察窗起雾", SKILL, "support", 1, "获得 !B! 格挡，每个已装槽再加 1 格挡。", {"base_block":6, "up_block":2}),
		_card("猫耳先动", SKILL, "counter", 1, "获得 !B! 格挡。若有敌人意图攻击，抽 1 张。", {"base_block":5, "up_block":2}),
		_card("刚好合手", SKILL, "combo", 1, "调件一次。本回合下一张配件少 1 费。", {"upgraded_cost":0}),
		_card("单线通行", ATTACK, "charge", 2, "造成 !D! 伤害。射击前后坐为 0 时 +3 伤。", {"base_damage":13, "up_damage":4, "element":"blast"}),
		_card("三格红灯", ATTACK, "combo", 1, "造成 !D! 伤害 !H! 次。射击前后坐已满，再打一次。", {"base_damage":4, "up_damage":1, "hits":2, "element":"lightning"}),
		_card("放回原位", SKILL, "support", 0, "选择一个已装件放回待装位，补 !M! 发。消耗。", {"base_magic":2, "up_magic":1, "exhaust":true}),
		_card("罩住它", SKILL, "support", 2, "获得 !B! 格挡。将抽牌堆第一张技能置入手中。", {"base_block":12, "up_block":3}),
		_card("雨声盖过去", POWER, "combo", 1, "每回合首次应急射击后抽 1 张。", {"upgraded_description_cn":"每回合首次应急射击后抽 1 张，并补 1 发。"}),
		_card("拧紧袖扣", POWER, "counter", 1, "每回合首次装件获得 !M! 格挡。", {"base_magic":4, "up_magic":2}),
		_card("留给最后一发", ATTACK, "charge", 1, "造成 !D! 伤害。射击前弹量恰为 1 时 +5 伤。", {"base_damage":8, "up_damage":3}),
		_card("猫爪签收", SKILL, "support", 1, "获得 !B! 格挡。选择一槽，从全部可调件中任选一件待装。", {"base_block":5, "up_block":3}),
		_card("四下轻响", ATTACK, "combo", 2, "对同一目标造成 !D! 伤害 !H! 次。", {"base_damage":3, "up_damage":1, "hits":4}),
		_card("安全距离", POWER, "charge", 2, "每回合首张枪牌若后坐为 0，首段 +!M! 伤。", {"base_magic":6, "up_magic":3}),
		_card("挂包工位", POWER, "support", 2, "每回合首次替换已装件时，抽 1 张并补 1 发。", {"upgraded_cost":1}),
		_card("别吵醒它", ATTACK, "counter", 2, "造成 !D! 伤害。若本回合已用技能获得格挡，获得 8 格挡。", {"base_damage":12, "up_damage":4}),
		_card("全部到齐", ATTACK, "charge", 2, "造成 !D! 伤害，每个已装槽再加 3 伤。", {"base_damage":9, "up_damage":3, "element":"blast"}),
	]
	for i: int in range(cards.size()):
		var def: Dictionary = cards[i]
		def.id = "r01_%02d" % (i + 1)
		def.art_id = def.id
		def.flavor_cn = CARD_FLAVOR[i]
		if i < 4:
			def.rarity = STS.CardRarity.BASIC
			def.special_tags.append("starter")
		elif i < 16:
			def.rarity = STS.CardRarity.COMMON
		elif i < 26:
			def.rarity = STS.CardRarity.UNCOMMON
		else:
			def.rarity = STS.CardRarity.RARE
	for kit_index: int in range(PARTS.size()):
		for slot_index: int in range(SLOTS.size()):
			var slot: String = SLOTS[slot_index]
			var part: Array = PARTS[kit_index][slot_index]
			var id: String = part_id(kit_index + 1, slot)
			cards.append({
				"id":id, "art_id":id, "name_cn":part[0], "type":POWER, "target":STS.CardTarget.SELF,
				"cost":1, "color":STS.CardColor.RED, "rarity":STS.CardRarity.SPECIAL,
				"prototype_pool":false, "special_tags":["runner_generated", "runner_part", slot],
				"flavor_cn":PART_FLAVOR[kit_index * SLOTS.size() + slot_index],
				"description_cn":"KIT %02d · %s。%s" % [kit_index + 1, SLOT_NAMES[slot], part[1]],
			})
	return cards
