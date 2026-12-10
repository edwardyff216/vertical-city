extends RefCounted
## 共享的元素关键词和出发时选定的作战流派。机体和流派可以自由组合。

const ELEMENTS: Dictionary = {
	"fire": {"name":"火", "keyword":"灼烧", "brief":"施加 2 层灼烧。", "description":"施加 2 层灼烧。敌人行动前按层数失去生命，随后减少 1 层。"},
	"ice": {"name":"冰", "keyword":"冻结", "brief":"施加 1 层冻结，3 层时跳过敌方行动。", "description":"施加 1 层冻结，每层使敌人下一次攻击或格挡少 2 点。达到 3 层后取消下一次行动。正常行动后减少 1 层。"},
	"lightning": {"name":"电", "keyword":"麻痹", "brief":"向两侧各弹射 3 点伤害，施加 1 层麻痹。", "description":"对两侧相邻敌人各造成 3 点伤害，目标获得 1 层麻痹。3 层可打断蓄力并取消蓄力重击。"},
	"blast": {"name":"爆", "keyword":"冲击", "brief":"击碎格挡，将目标推至队尾。", "description":"先移除目标的格挡，再将其推至敌方队尾。"},
	"void": {"name":"牵引", "keyword":"引弱", "brief":"将目标拉至队首；已在队首时回收 1 张弃牌。", "description":"将目标拉至敌方队首。若目标已在队首，将弃牌堆顶一张牌取回手中。"},
	"arcane": {"name":"刻印", "keyword":"印记", "brief":"施加 2 层可引爆的印记。", "description":"施加 2 层印记。引爆牌消耗目标全部印记，每层额外造成 3 点伤害。"},
}
const CARD_FLAVOR: Dictionary = {
	"ember_round": "余烬留在瓷盘上，刚好照见你袖口那处旧焦斑。洗过多少遍，边缘还是硬的。",
	"cold_snap_round": "你把弹盒放在膝上，隔着裤料也凉。盒盖里那句「置于阴凉处」已经结了一层薄白。",
	"chain_probe": "探针从你指间接连闪了几下。工作台边那排旧焊点，也挨个露出一粒暗红的芯。",
	"breach_charge": "你拂去壳上的灰，摸到旧拆迁队的浮字。「按原样交还」几乎印满了整个盖子。",
	"void_line": "线盘空转了小半圈，你的手才感到那头的分量。吊牌上的最大载荷被磨掉，只剩一个「约」字。",
	"arcane_trace": "刻针在样板上走过。你擦去表层油膜，指腹仍能摸出谁在最后一笔突然停过手。",
	"mark_detonator": "你把触发盒翻过来，衬布上写着「归还广播室」。这只方盒以前装的是课间铃的按钮。",
	"style_spark": "你轻轻碰了一下，铜尖便留下针眼大的黑点。再碰一下，桌沿那群黑点就多了一颗。",
	"style_follow": "一道细光跑进管道拐角，你目光刚追过去，那里已落下几点带热的灰。",
	"style_overdrive": "几只表针同时抵住红线。你看见每枚限位钉后面，钢板都已经被顶出一个浅坑。",
	"style_scope": "观察镜边上刻着几个小缺口。你把眼凑过去，每道缺口都对着一条没人走正门的近路。",
	"style_rail": "你从钢板背面拾起一枚圆整的漆片。正面的厂徽仍端端正正，少了中心一个点。",
	"style_lance": "压轨绷紧时，你从狭缝里望过去。对面墙的裂口正好透出一点午后的光。",
	"style_parry": "隔挡架上有块深色皮垫，你把腕骨贴上去才懂它为何偏在一边。有人替后来的人找过受力点。",
	"style_bulwark": "盾沿磕在水泥上，你摸到一处软凹。它的前任主人大概常顺手把盾立在同一扇门边。",
	"style_riposte": "弹架受力时先朝你这边低了低，随后猛然弹直。臂带上那块绒布把擦伤的旧痕遮得严实。",
	"style_repair": "白布里裹着一截补线、一颗扣子，还有根已经穿好线的针。你只用一只手也能展开它。",
	"style_cover": "牵引幕慢慢落下来，你透过网缝仍看得清路。最底下吊着的几块配重原是旧秤砣。",
	"style_rebuild": "你伸进框架托住断梁，细碎冰晶沿着旧焊纹长过去。两侧的断口，又在同一条线上了。",
}
const MAX_CHARGE: int = 4
const STYLES: Dictionary = {
	"combo": {"name":"低费连击", "description":"每回合打出第 3 张牌时获得 1 能量。", "cards":["style_spark", "style_follow"], "ultimate":"style_overdrive"},
	"charge": {"name":"蓄力穿透", "description":"每回合开始额外获得 1 点终结技充能。", "cards":["style_scope", "style_rail"], "ultimate":"style_lance"},
	"counter": {"name":"格挡防反", "description":"每回合开始获得 2 点格挡。用防反牌迎击标有白菱形的攻击。", "cards":["style_parry", "style_bulwark"], "ultimate":"style_riposte"},
	"support": {"name":"治疗护盾", "description":"每场战斗前两次打出技能时各回复 1 点生命。", "cards":["style_repair", "style_cover"], "ultimate":"style_rebuild"},
}

static func is_style_core(card_id: String, style: String) -> bool:
	if not STYLES.has(style):
		return false
	var kit: Dictionary = STYLES[style]
	return card_id == kit.ultimate or card_id in kit.cards


static func can_reforge(card: CardInstance) -> bool:
	var def: CardDef = card.get_def() if card != null else null
	return def != null and def.type in [STS.CardType.ATTACK, STS.CardType.SKILL, STS.CardType.POWER] and not card.is_unplayable()


static func _attack(id: String, title: String, element: String, cost: int, damage: int, upgrade: int, extra: String = "") -> Dictionary:
	return {"id":id, "name_cn":title, "element":element, "color":STS.CardColor.COLORLESS,
		"type":STS.CardType.ATTACK, "rarity":STS.CardRarity.SPECIAL, "target":STS.CardTarget.ENEMY, "cost":cost,
		"base_damage":damage, "up_damage":upgrade, "description_cn":"造成 !D! 点伤害。" + extra,
		"effects":[{"op":"damage", "amount":"!D!"}]}


static func _guard(id: String, title: String, element: String, block: int, extra: String = "") -> Dictionary:
	return {"id":id, "name_cn":title, "element":element, "color":STS.CardColor.COLORLESS,
		"type":STS.CardType.SKILL, "rarity":STS.CardRarity.SPECIAL, "target":STS.CardTarget.SELF, "cost":1,
		"base_block":block, "up_block":3, "description_cn":"获得 !B! 点格挡。" + extra,
		"effects":[{"op":"block", "amount":"!B!"}]}


static func register(registry: Node) -> void:
	for info: Dictionary in ELEMENTS.values():
		registry.register_keyword(info.name + "·" + info.keyword, info.name + " · " + info.keyword, info.description)
	var cards: Array[Dictionary] = []
	for entry: Array in [
		["ember_round","余烬弹","fire"], ["cold_snap_round","霜封弹","ice"], ["chain_probe","跳弧探针","lightning"],
		["breach_charge","破盾爆破","blast"], ["void_line","牵引索","void"], ["arcane_trace","印记刻针","arcane"],
	]:
		var card := _attack(entry[0], entry[1], entry[2], 1, 5, 3)
		card.rarity = STS.CardRarity.COMMON
		card.special_tags = ["shared_element"]
		cards.append(card)
	var detonate := _attack("mark_detonator", "印记引爆器", "arcane", 1, 3, 3, "引爆目标的印记。")
	detonate.rarity = STS.CardRarity.UNCOMMON
	detonate.special_tags = ["shared_element", "detonator"]
	cards.append(detonate)
	cards.append(_attack("style_spark", "疾点", "fire", 0, 3, 2))
	var follow := _attack("style_follow", "追击电弧", "lightning", 1, 4, 2, "抽 1 张牌。")
	follow.effects.append({"op":"draw", "amount":1})
	cards.append(follow)
	var burst := _attack("style_overdrive", "连锁过载", "lightning", 0, 5, 2)
	burst.hits = 3
	burst.effects[0].hits = "!H!"
	burst.description_cn = "造成 !D! 点伤害 !H! 次。"
	cards.append(burst)
	cards.append(_attack("style_scope", "侦察标记", "arcane", 0, 2, 2))
	var rail := _attack("style_rail", "穿甲射击", "arcane", 1, 6, 3, "穿透格挡。")
	rail.effects[0].pierce_block = true
	cards.append(rail)
	var lance := _attack("style_lance", "蓄能贯穿", "arcane", 0, 12, 4, "穿透格挡，引爆印记。")
	lance.effects[0].pierce_block = true
	lance.special_tags = ["detonator"]
	cards.append(lance)
	var parry := _guard("style_parry", "架势格反", "", 4, "取消目标的白菱形攻击并反击 6 点。")
	parry.target = STS.CardTarget.SELF_AND_ENEMY
	parry.special_tags = ["parry"]
	cards.append(parry)
	cards.append(_attack("style_bulwark", "盾沿冲撞", "blast", 1, 6, 3))
	var riposte := _guard("style_riposte", "逆势反击", "ice", 12, "取消目标的白菱形攻击并反击 14 点。")
	riposte.target = STS.CardTarget.SELF_AND_ENEMY
	riposte.special_tags = ["parry"]
	cards.append(riposte)
	var repair := _guard("style_repair", "应急修复", "", 3, "回复 3 点生命。消耗。")
	repair.exhaust = true
	repair.effects.append({"op":"heal", "amount":3})
	cards.append(repair)
	var cover := _guard("style_cover", "牵引屏障", "void", 4, "获得 2 层滚压装甲，每回合结束时获得格挡。")
	cover.type = STS.CardType.POWER
	cover.effects.append({"op":"apply_power", "power_id":"metallicize", "target":"self", "amount":2})
	cards.append(cover)
	var rebuild := _guard("style_rebuild", "重构力场", "ice", 14, "回复 6 点生命。")
	rebuild.effects.append({"op":"heal", "amount":6})
	cards.append(rebuild)
	for card: Dictionary in cards:
		card.flavor_cn = CARD_FLAVOR[card.id]
		if card.type == STS.CardType.ATTACK:
			card.attack_type = "device"
		if ELEMENTS.has(card.element):
			card.art_id = "element_" + str(card.element)
		for style_id: String in STYLES:
			var style: Dictionary = STYLES[style_id]
			if card.id == style.ultimate or card.id in style.cards:
				card.styles = [style_id]
			if card.id == style.ultimate:
				var tags: Array = card.get("special_tags", [])
				tags.append("style_ultimate")
				card.special_tags = tags
				card.exhaust = true
				card.retain = true
				card.description_cn += "满充能可用。保留，消耗。"
		registry.register_card(card)
