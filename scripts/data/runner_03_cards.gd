extends RefCounted
## 03 的职业牌、楼层签名与公开招式转换模板。生成卡不进入职业奖励池。

const A = STS.CardType.ATTACK
const S = STS.CardType.SKILL
const P = STS.CardType.POWER
const E = STS.CardTarget.ENEMY
const SELF = STS.CardTarget.SELF
const SAMPLE_PREFIX := "r03_sample_"

# 敌人定义标识决定签名。战斗中的实际来源另存于生成实例。
const SIGNATURES := {
	"f01_oil_collector": ["f01", "柴油包工头"],
	"f02_white_glove": ["f02", "蒸汽绅士监工"],
	"f03_assembly_proxy": ["f03", "盗版义肢员"],
	"f04_arc_insulator": ["f04", "特斯拉电弧兵"],
	"f05_tape_repeater": ["f05", "磁带宇航员"],
	"f06_lead_cart": ["f06", "铅帘搬运工"],
	"f07_brass_arbiter": ["f07", "双面金秤"],
	"f08_escapement": ["f08", "擒纵轮演员"],
	"f09_tube_sweeper": ["f09", "管槽清道体"],
	"f10_seam_walker": ["f10", "找缝墨群"],
	"f11_track_wing": ["f11", "追日折翼"],
	"f12_pontiff": ["f12", "赝品教皇"],
}


static func get_cards() -> Array[Dictionary]:
	var cards: Array[Dictionary] = [
		_main(1, "右手借个形", A, 1, "charge", "化刃。造成 !D! 点伤害。", "刀上的第二张笑脸比本体更早咧开。", {"base_damage":6,"up_damage":3}),
		_main(2, "今天是扇门", S, 1, "counter", "化门。获得 !B! 格挡。", "门牌号的两边各浮着一只绿眼。", {"base_block":5,"up_block":3}),
		_main(3, "四脚落地", A, 1, "combo", "化兽。造成 !D! 点伤害两次。", "先落地的那只爪子忘了收起笔尖。", {"base_damage":3,"up_damage":1,"hits":2}),
		_main(4, "借你一张脸", S, 1, "support", "吞相。开战时一张本牌进入正常起手。", "隔着湿墨，它照着对方的下巴比了比自己的。", {"target":E,"upgraded_cost":0}),
		_main(5, "边角料", A, 0, "combo", "造成 !D! 点伤害。若本回合已变形，再打 2 点。", "地上剪剩的黑纸也露出了牙。", {"base_damage":3,"up_damage":2}),
		_main(6, "门闩插好", S, 1, "counter", "化门。获得 !B! 格挡。出牌前是门时额外获得 3 格挡。", "咔哒一响，门背后的笑容才放松下来。", {"base_block":6,"up_block":3}),
		_main(7, "牙印对齐", A, 1, "combo", "化兽。造成 !D! 点伤害。若目标有易伤，抽 1 张。", "它把两排牙印仔细印在同一行。", {"base_damage":5,"up_damage":3,"element":"arcane"}),
		_main(8, "嘴硬", A, 1, "counter", "造成 !D! 点伤害。当前是门时获得 4 格挡。", "有人敲了三下，门从锁眼里回了一句。", {"base_damage":6,"up_damage":3}),
		_main(9, "重描一笔", S, 0, "support", "抽 1 张再弃 1 张。若弃的是敌技，获得 !M! 格挡。", "滴墨的手在旧纸背面描出自己的嘴。", {"base_magic":4,"up_magic":3}),
		_main(10, "纸背伸爪", A, 1, "combo", "化兽。造成 !D! 点伤害。", "爪子从纸背伸出来，前面的爪印刚好少了一只。", {"base_damage":6,"up_damage":3,"element":"void"}),
		_main(11, "墨没干", S, 1, "support", "获得 !B! 格挡。选择一张普通手牌本回合保留。", "它捏住纸角，吹得自己的眼睛直眨。", {"base_block":6,"up_block":3}),
		_main(12, "烫红的刃", A, 1, "charge", "化刃。造成 !D! 点伤害。", "朱红从刃尖爬到嘴角，烫得它吸了口气。", {"base_damage":7,"up_damage":3,"element":"fire"}),
		_main(13, "重影登场", S, 1, "support", "回放一次。相册为空时改为抽 !M! 张。", "幕布落到一半，第二张脸才赶上来。", {"base_magic":1,"up_magic":1,"upgraded_description_cn":"回放一次并获得 3 格挡。相册为空时改为抽 !M! 张。"}),
		_main(14, "铁皮咧嘴", S, 1, "counter", "化门。获得 !B! 格挡。本回合下次被攻击时反击 4 点。", "门板裂开一道窄缝，里面的绿牙正等着。", {"base_block":4,"up_block":3}),
		_main(15, "甩掉尾巴", S, 0, "combo", "变回本体。抽 !M! 张。消耗。", "尾巴还在台上摇，本人已经去后台洗脸了。", {"base_magic":1,"up_magic":1,"exhaust":true}),
		_main(16, "不许眨眼", A, 1, "charge", "造成 !D! 点伤害。目标是相册记录的敌人时再加 3 点。", "相纸里的绿眼一直盯着拍它的人。", {"base_damage":7,"up_damage":2,"element":"ice"}),
		_main(17, "借过这场戏", S, 1, "support", "吞相。若旧样本来自另一敌人，获得 !B! 格挡。", "它把上场的脸折好，给下一位腾出镜框。", {"target":E,"base_block":5,"up_block":3}),
		_main(18, "闩上再开", A, 1, "counter", "化刃。造成 !D! 点伤害。出牌前是门时加 5 点。", "门沿溶成刀锋，门闩还悬在半空。", {"base_damage":6,"up_damage":3,"element":"blast"}),
		_main(19, "满地脚印", A, 1, "combo", "化兽。造成 !D! 点伤害三次。", "三行爪印拐过同一个弯，雨水都追不上它。", {"base_damage":2,"up_damage":1,"hits":3}),
		_main(20, "看第二遍", S, 1, "charge", "回放一次。本次生成的敌技少 1 费。相册须有样本。消耗。", "同一幕再看一遍，它终于笑在了对的地方。", {"exhaust":true,"up_retain":true,"upgraded_description_cn":"回放一次。本次生成的敌技少 1 费。相册须有样本。保留。消耗。"}),
		_main(21, "墨里藏门", P, 1, "counter", "每回合第一次离开门形态时获得 !M! 格挡。", "门板收回墨里，锁舌却留下来顶住了鞋尖。", {"base_magic":4,"up_magic":2}),
		_main(22, "台词说错了", S, 0, "support", "消耗一张手中敌技，抽 !M! 张。须有可选敌技。", "它拆下说错话的嘴，换上相册里那一张。", {"base_magic":2,"up_magic":1}),
		_main(23, "抢一句", A, 1, "combo", "造成 !D! 点伤害。本回合上一张牌是敌技时，追加 5 点伤害。", "提词员只说出头一个字，台上已经接完了下半句。", {"base_damage":5,"up_damage":3,"element":"lightning"}),
		_main(24, "幕间走兽", A, 2, "combo", "化兽。对全体敌人各造成 !D! 点伤害两次。", "幕间的兽影从第一排座位一路蹿到最后一排。", {"target":STS.CardTarget.ALL_ENEMIES,"base_damage":4,"up_damage":1,"hits":2}),
		_main(25, "站成一堵墙", S, 2, "counter", "化门。获得 !B! 格挡。本回合下次受到的攻击伤害减 3。", "两扇门把肩膀靠紧，把过道堵得严严实实。", {"base_block":12,"up_block":4}),
		_main(26, "学得挺像", P, 1, "support", "每回合首次打出敌技时，映出来源墨影并获得 !M! 格挡。", "台下那张原装的脸也跟着点了点头。", {"base_magic":3,"up_magic":2}),
		_main(27, "我演我自己", P, 2, "combo", "每回合首次集齐刃、门、兽三次入形奖励时，获得 1 能量并抽 2 张。", "谢幕名单上三个不同的角色，都画着同一对白眼仁。", {"upgraded_cost":1}),
		_main(28, "揭幕重击", A, 2, "charge", "化刃。造成 !D! 点伤害。若手中有敌技，选择一张消耗，加 7 点。", "借来的面孔顺着刀背滑下，砸在舞台正中。", {"base_damage":13,"up_damage":4,"element":"blast"}),
		_main(29, "谢幕鞠躬", S, 1, "support", "回放一次。当前手中和本回合新生成到手的敌技各少 1 费。消耗。", "面具纷纷低头，本体偷偷抬眼看掌声从哪里来。", {"exhaust":true,"upgraded_cost":0}),
		_main(30, "千面同台", S, 2, "charge", "吞相一次，生成两张该敌技，各在本回合少 1 费。消耗。", "错开的面孔下面，只有一双绿眼看向观众席。", {"target":E,"exhaust":true,"up_retain":true,"upgraded_description_cn":"吞相一次，生成两张该敌技，各在本回合少 1 费。保留。消耗。"}),
	]
	cards.append_array(_samples())
	return cards


static func _main(number: int, title: String, type: int, cost: int, style: String, description: String, flavor: String, extra: Dictionary) -> Dictionary:
	var rarity: int = STS.CardRarity.BASIC
	if number >= 27:
		rarity = STS.CardRarity.RARE
	elif number >= 17:
		rarity = STS.CardRarity.UNCOMMON
	elif number >= 5:
		rarity = STS.CardRarity.COMMON
	var tags: Array[String] = ["runner_v2"]
	if number <= 4:
		tags.append("starter")
	if number == 1:
		tags.append("strike")
	if number == 2:
		tags.append("defend")
	var def := {"id":"r03_%02d" % number, "name_cn":title, "type":type, "cost":cost,
		"color":STS.CardColor.GREEN,"target":E if type == A else SELF, "rarity":rarity,
		"attack_type":"mimic" if type == A else "", "prototype_pool":true,
		"styles":[style], "special_tags":tags, "description_cn":description, "flavor_cn":flavor}
	def.merge(extra, true)
	return def


static func _samples() -> Array[Dictionary]:
	return [
		_sample("f01", "活塞重锤", A, 2, "造成 !D! 点伤害。若目标有格挡，加 4 点。", "安全帽沿滴下的墨遮住了一半收据。", {"base_damage":13}),
		_sample("f02", "齿轮手杖剑", A, 1, "造成 !D! 点伤害两次。若目标意图攻击，获得 4 格挡。", "红礼帽抬起一角，下面的绿牙闪了一下。", {"base_damage":4,"hits":2}),
		_sample("f03", "套取指纹", A, 1, "造成 !D! 点伤害。施加 1 易伤。", "扫描仪里留着一枚会笑的指纹。", {"base_damage":6}),
		_sample("f04", "链式闪电", A, 1, "造成 !D! 点伤害。对另一名最左敌人造成 4 点伤害。", "朱红瓷瓶之间，绿弧跃过它自己的脑袋。", {"base_damage":7}),
		_sample("f05", "失重倒带", S, 1, "从弃牌堆选一张非生成牌放上抽牌堆顶，再抽 1 张。", "失重的磁带里，上一句台词正缓缓倒回嘴边。", {}),
		_sample("f06", "合起屏蔽帘", S, 1, "获得 !B! 格挡。自己有虚弱时再得 3 格挡。", "铅帘缝里挤出两颗绿眼，认真等着下班。", {"base_block":8}),
		_sample("f07", "偏心砝码", A, 1, "造成 !D! 点伤害。若这次使目标失去生命，获得 5 格挡。", "秤盘上的两张脸同时歪向较重的一边。", {"base_damage":6}),
		_sample("f08", "跳过一齿", A, 1, "造成 !D! 点伤害三次。", "刻度盘每过一齿，便多睁开一只眼。", {"base_damage":3,"hits":3}),
		_sample("f09", "脱壳", S, 1, "获得 !B! 格挡。可消耗一张手中状态牌，成功时抽 2 张。", "它已钻进下一根管道，旧壳还在朝检查员笑。", {"base_block":6}),
		_sample("f10", "钻过接缝", A, 1, "造成 !D! 点伤害，忽略目标最多 5 格挡。", "远看是一个编号，近看每个点都长了脚。", {"base_damage":7}),
		_sample("f11", "借一线日光", S, 1, "获得 !B! 格挡和 1 能量。", "翼影随着太阳转动，中间的眼点也转了半圈。", {"base_block":5}),
		_sample("f12", "伪造赦印", A, 2, "造成 !D! 点伤害。施加 2 虚弱。", "赦书上的印泥干了，留下的是它自己的笑脸。", {"base_damage":10}),
		_sample("attack", "仿·攻击", A, 1, "造成 !D! 点伤害。", "它把挥手那一下的影子揭下来，夹进相册。", {"base_damage":7}),
		_sample("multi", "仿·连击", A, 1, "造成 !D! 点伤害两次。", "第一下的墨水刚落地，第二下已经踩上去。", {"base_damage":3,"hits":2}),
		_sample("guarded_attack", "仿·攻防", A, 1, "造成 !D! 点伤害。获得 !B! 格挡。", "左手持着借来的架势，右手试着挥了挥。", {"base_damage":5,"base_block":4}),
		_sample("weak_attack", "仿·压制", A, 1, "造成 !D! 点伤害。施加 1 虚弱。", "它把对手那一下晃神也学了个十足。", {"base_damage":5}),
		_sample("guard", "仿·防御", S, 1, "获得 !B! 格挡。", "蜷起来的影子恰好塞进盾牌留下的空隙。", {"base_block":7}),
		_sample("buff", "仿·强化", S, 1, "获得 !B! 格挡。抽 1 张。", "它照着样子深呼吸，墨点鼓成小小的泡。", {"base_block":4}),
		_sample("debuff", "仿·干扰", S, 1, "施加 1 虚弱和 1 易伤。", "嘴角一歪，对面也跟着站不稳了。", {"target":E}),
		_sample("curtain", "仿·幕布", S, 1, "获得 !B! 格挡。抽 1 张。", "没有看清的地方，它替自己垂下一片朱红。", {"base_block":5}),
	]


static func _sample(key: String, title: String, type: int, cost: int, description: String, flavor: String, extra: Dictionary) -> Dictionary:
	var def := {"id":SAMPLE_PREFIX + key, "name_cn":title, "type":type, "cost":cost,
		"target":E if type == A else SELF, "color":STS.CardColor.GREEN,
		"rarity":STS.CardRarity.SPECIAL, "attack_type":"mimic" if type == A else "",
		"prototype_pool":false, "special_tags":["runner_generated"],
		"description_cn":"保留。%s消耗。" % description, "flavor_cn":flavor,
		"retain":true, "exhaust":true}
	def.merge(extra, true)
	return def
