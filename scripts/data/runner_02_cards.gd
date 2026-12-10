extends RefCounted
## 02 的旗舰编队。固定编号与印在卡上的数值由战斗规则和图鉴共用。

const ATTACK := STS.CardType.ATTACK
const SKILL := STS.CardType.SKILL
const POWER := STS.CardType.POWER


static func get_cards() -> Array[Dictionary]:
	var cards: Array[Dictionary] = [
		_card(1, "指尖校准", ATTACK, "combo", "造成 !D! 点伤害。", "她的指尖与绿环之间，始终隔着一张薄纸的距离。",
			{"base_damage": 6, "up_damage": 3, "special_tags": ["strike"]}),
		_card(2, "别溅到茶", SKILL, "support", "获得 !B! 点格挡。", "茶面晃出一圈细纹。她摘下墨镜，认真地看了那圈水纹一眼。",
			{"base_block": 5, "up_block": 3, "special_tags": ["defend"]}),
		_card(3, "请起飞", SKILL, "combo", "部署 1 架子机。开战时，牌库中的一张《请起飞》进入正常起手。", "舱口升起一小团白雾，杯边那粒糖也跟着跳了一下。",
			{"upgraded_cost": 0}),
		_card(4, "收拢晶翼", SKILL, "counter", "获得 !B! 点格挡。可调度一架巡航子机进入盾位。", "她合拢两根手指，晶翼的影子刚好盖住整张桌布。",
			{"base_block": 4, "up_block": 3}),
		_card(5, "杯沿点名", ATTACK, "combo", "造成 !D! 点伤害。若有子机追击，抽 1 张牌。", "杯沿轻响一下，一只绿眼睛就从栏杆后探出来。",
			{"base_damage": 5, "up_damage": 2, "element": "arcane"}),
		_card(6, "顺风编队", SKILL, "combo", "部署 1 架。可调度一架盾位子机回到巡航。", "大衣下摆掀起来的方向，三架子机看得比风向标还准。",
			{"up_block": 3, "upgraded_description_cn": "部署 1 架。可调度一架盾位子机回到巡航。获得 !B! 点格挡。"}),
		_card(7, "棱镜折返", ATTACK, "counter", "造成 !D! 点伤害，每架正常盾位子机使基础伤害增加 2。", "折过去的光落在杯匙上，她偏一偏头，光又原路回来了。",
			{"base_damage": 5, "up_damage": 3, "element": "ice"}),
		_card(8, "向左半寸", SKILL, "counter", "调度一架正常子机切换姿态。获得 !B! 点格挡。", "她把指节往左挪了一点。镜头后亮起一盏小小的确认灯。",
			{"cost": 0, "base_block": 2, "up_block": 2}),
		_card(9, "螺丝滚走了", SKILL, "support", "修好一架故障机。若无故障机，抽 1 张牌。消耗。", "螺丝停在杯碟里，她的墨镜却继续往下滑了半寸。",
			{"cost": 0, "exhaust": true, "upgraded_description_cn": "修好一架故障机。抽 1 张牌。消耗。"}),
		_card(10, "前排应答", ATTACK, "combo", "造成 !D! 点伤害。齐射。", "手腕还没放下，三个远近不同的镜头已经转了过来。",
			{"base_damage": 4, "up_damage": 3}),
		_card(11, "仪态训练", SKILL, "support", "获得 !B! 点格挡。若巡航与盾位各有正常子机，抽 1 张牌。", "一架向前，一架稍后。她从两翼中间端端正正地把茶递过来。",
			{"base_block": 5, "up_block": 2}),
		_card(12, "警示灯亮了", ATTACK, "charge", "造成 !D! 点伤害。可超载一架正常子机，追加 6 点伤害并停机。取消本牌的普通追击。", "红灯映在镜片里，她空着的那只手已经摸到了工具盒。",
			{"base_damage": 4, "up_damage": 2, "element": "lightning"}),
		_card(13, "移开茶盘", SKILL, "counter", "获得 !B! 点格挡。可撤回一架故障机。", "烫着的球壳落在旧餐垫上，留下一个漂亮的焦圈。",
			{"base_block": 7, "up_block": 3}),
		_card(14, "试航回执", ATTACK, "combo", "造成 !D! 点伤害。若本回合部署过子机，抽 1 张牌。", "蓝色复写纸从舱缝吐出来，签名处沾着小半枚指印。",
			{"base_damage": 6, "up_damage": 2}),
		_card(15, "带一颗备用", SKILL, "support", "抽 !M! 张牌。可修好一架故障机。", "手套的暗扣里缝着一颗螺丝，滚花的边已经磨圆了。",
			{"base_magic": 1, "up_magic": 1}),
		_card(16, "仪仗从简", ATTACK, "charge", "造成 !D! 点伤害。若场上只有一架子机，基础伤害增加 3。", "只剩一架伴飞，她照例抬手致意。那架子机也郑重地低了低头。",
			{"base_damage": 7, "up_damage": 3, "element": "void"}),
		_card(17, "水晶伞面", SKILL, "counter", "获得 !B! 点格挡。可调度任意巡航子机进入盾位，每调入一架再获得 2 点格挡。", "她伸手探出伞沿，指尖接住唯一一滴漏下来的雨。",
			{"base_block": 3, "up_block": 2}),
		_card(18, "低空掠席", ATTACK, "charge", "俯冲。撤回一架指定子机，造成 !D! 点伤害。", "晶翼贴着长桌滑过去，一排高脚杯依次唱了起来。",
			{"base_damage": 11, "up_damage": 4}),
		_card(19, "滑下鼻梁", SKILL, "combo", "若有故障机，抽 !M! 张牌并弃 1 张。否则抽 1 张。消耗。", "眼镜下面露出一双睁圆的眼睛。她先伸手去接滑下去的零件。",
			{"cost": 0, "base_magic": 2, "up_magic": 1, "exhaust": true}),
		_card(20, "同频照面", ATTACK, "combo", "造成 !D! 点伤害。齐射。每架响应机再对其命中对象以外最左侧的敌人造成 2 点伤害。", "三盏灯同一拍亮起，银匙里倒映着第四盏。",
			{"cost": 2, "base_damage": 7, "up_damage": 3, "element": "lightning"}),
		_card(21, "冷茶急救", SKILL, "support", "修好所有故障机，每修好一架获得 !M! 点格挡。", "她迟疑了半秒，还是把自己那杯冷茶浇在了散热片上。",
			{"base_magic": 4, "up_magic": 2}),
		_card(22, "迟到的伴飞", POWER, "support", "回合开始时若无子机，部署 1 架。", "晚到的小球从大衣后面钻出来，镜头上还粘着一小片茶叶。",
			{"upgraded_description_cn": "打出时和每回合开始时，若无子机，部署 1 架。"}),
		_card(23, "点名簿", POWER, "combo", "每回合第二架不同的子机参与追击或齐射时，抽 !M! 张牌。", "A 是圆点，B 是斜线，C 的名字旁边画着一只歪歪扭扭的小茶杯。",
			{"base_magic": 1, "up_magic": 1}),
		_card(24, "备用礼服", POWER, "counter", "每回合第一架正常子机进入盾位时，获得 !M! 点格挡。", "礼服正好罩住机壳，袖口还能让出一小截发亮的晶翼。",
			{"base_magic": 3, "up_magic": 2}),
		_card(25, "比茶更烫", SKILL, "charge", "选择一个敌人。依次超载 1 至 2 架正常子机，每架造成 !M! 点伤害并停机。", "杯把还拿得住，球壳却让她隔着手套也缩了一下手。",
			{"target": STS.CardTarget.ENEMY, "base_magic": 6, "up_magic": 2}),
		_card(26, "拂去烟灰", ATTACK, "charge", "造成 !D! 点伤害。若有故障机，对其余敌人各造成 4 点伤害。", "折翼抖下的黑灰落在白袖上，她捏着袖尖轻轻弹了一下。",
			{"base_damage": 8, "up_damage": 3, "element": "fire"}),
		_card(27, "旗舰低头", ATTACK, "charge", "俯冲。撤回 1 至 3 架指定子机。造成 7 点基础伤害，每撤回一架增加 !M! 点。", "旗舰的晶翼在她身后展开，桌布上的影子突然跨过了整个甲板。",
			{"cost": 2, "base_damage": 7, "base_magic": 6, "up_magic": 2, "element": "blast"}),
		_card(28, "茶会照常", POWER, "support", "每回合首次修好故障机时，获得 1 能量并抽 1 张牌。", "工具摊在左边，瓷杯放在右边。她把备用椅又往桌边拉近了一点。",
			{"cost": 2, "upgraded_cost": 1}),
		_card(29, "三棱王冠", POWER, "counter", "每架正常盾位子机在回合结束时额外提供 !M! 点格挡。", "三个晶棱的尖在她头顶碰了一下，她抬手把最歪的那一个扶正。",
			{"cost": 2, "base_magic": 2, "up_magic": 1}),
		_card(30, "谢幕编队", ATTACK, "combo", "对所有敌人各造成 !D! 点伤害，随后齐射指定目标。若无正常巡航子机，先部署一架再齐射。", "等最后一架小球收好翅膀，她才放下茶杯，向空荡的甲板行了个礼。",
			{"cost": 2, "base_damage": 8, "up_damage": 3, "element": "arcane"}),
	]
	return cards


static func _card(number: int, title: String, type: int, style: String, description: String, flavor: String, fields: Dictionary) -> Dictionary:
	var rarity: int = STS.CardRarity.BASIC
	if number >= 27:
		rarity = STS.CardRarity.RARE
	elif number >= 17:
		rarity = STS.CardRarity.UNCOMMON
	elif number >= 5:
		rarity = STS.CardRarity.COMMON
	var card: Dictionary = {
		"id": "r02_%02d" % number, "name_cn": title, "type": type, "rarity": rarity,
		"color": STS.CardColor.BLUE, "target": STS.CardTarget.ENEMY if type == ATTACK else STS.CardTarget.SELF,
		"attack_type": "mechanical" if type == ATTACK else "", "element": "", "styles": [style],
		"prototype_pool": true, "cost": 1, "description_cn": description, "flavor_cn": flavor,
	}
	card.merge(fields, true)
	var tags: Array = card.get("special_tags", []).duplicate()
	tags.append("runner_v2")
	if number <= 4:
		tags.append("starter")
	if number in [4, 6, 8, 17]:
		tags.append("dispatch")
	if number in [10, 20, 30]:
		tags.append("salvo")
	if number in [18, 27]:
		tags.append("dive")
	card["special_tags"] = tags
	return card
