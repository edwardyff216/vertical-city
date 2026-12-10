extends RefCounted
## 底层专属敌群。招式按表列顺序行动，转换阶段时从该阶段的第一招开始。

const I = STS.IntentType
const C = STS.EnemyCategory


static func register(registry: Node) -> void:
	_register_floor(registry, 1, _diesel(), ["回油沟巡检", "供油岗轮值", "扣薪稽核组", "体面的总包商"],
		"合同会塞进弃牌堆。把总包商打到半血，机油就会溅上西装。他会失去格挡，并获得两回合易伤。",
		"泵站的阵列维护津贴已经欠了半年。F02 派来的总包商掏出手帕，一张裁缝收据跟着掉了出来。西装的价钱，恰好等于账上扣走的津贴。", {
			"voices": [
				{"speakerTag": "NOSE", "text_cn": "他身上那股廉价雪松香水，差点盖住了整座泵站的机油味。"},
				{"speakerTag": "TONGUE", "text_cn": "他嘴里的“不可抗力”和“共克时艰”，翻译过来就是“你们的钱我买了这双皮鞋”。"},
				{"speakerTag": "HAND", "text_cn": "别等他念完违约条款了。先把他那双鞋踩脏。"},
			],
			"receipt": {
				"notice_title_cn": "裁缝收据",
				"notice_cn": "羊毛西装一套\n袖口加衬，裤脚留边\n\n付款方　F02 总包处\n转账科目　阵列维护津贴",
				"notice_stamp_cn": "款项收讫",
			},
		})
	_register_floor(registry, 2, _steam(), ["锅炉廊巡逻", "账房护卫", "差分签核人", "差分账房的白手套"],
		"先记账再催缴。半血以下会在记账时加上易伤，白菱形的催缴锤可以防反。",
		"监工把掌心摊在暖管上：「你在门外等了多久？从现在起才算工时。」")
	_register_floor(registry, 3, _cyber(), ["义体柜巡查", "计件线取样", "停用协议封锁", "计件主机「裁决」"],
		"主机会从下一回合的手牌里扣掉一张。半血后会跳过审批，直接执行多段打击。",
		"屏幕放大了你手指的颤动：「此动作超出配额。是否接受无薪重试？」")
	_register_floor(registry, 4, _tesla(), ["瓷瓶廊巡检", "母线带电作业", "限流区拦检", "高压调度塔「分闸」"],
		"观察闪电标记。半血后母线会维持两轮连续攻击，预留冻结或麻痹应对峰值。",
		"调度员拍掉话筒上的灰：「哪栋楼还亮着？叫他们再等一夜。」")


static func _register_floor(registry: Node, floor_number: int, group: Array[Dictionary], names: Array[String], hint: String, dialogue: String, opening: Dictionary = {}) -> void:
	registry.register_enemies(group)
	var prefix: String = "f%02d_" % floor_number
	var members: Array[Array] = [
		[group[0].id],
		[group[0].id, group[1].id],
		[group[2].id],
		[group[3].id],
	]
	var suffixes: Array[String] = ["patrol", "squad", "elite", "boss"]
	var pools: Array[String] = ["easy", "hard", "elite", "boss"]
	for index: int in pools.size():
		var encounter: Dictionary = {
			"tower_floor": floor_number, "act": 1, "name_cn": names[index],
			"pool": pools[index], "weight": 1.0, "enemies": members[index],
		}
		if pools[index] == "boss":
			encounter.hint_cn = hint
			encounter.dialogue_cn = dialogue
			encounter.merge(opening)
		registry.register_encounter(prefix + suffixes[index], encounter)


static func _diesel() -> Array[Dictionary]:
	var patrol := _unit("f01_oil_probe", "回油巡检机", C.NORMAL, 31, 35, "pump_sentinel", {
		"probe": _move("敲验轴封", I.ATTACK, 8),
		"baffle": _move("折板顶推", I.ATTACK_DEFEND, 5, 4),
	}, ["probe", "baffle"])
	var support := _unit("f01_pump_tech", "给油臂", C.NORMAL, 17, 21, "f01_pump_tech", {
		"brace": _cover("替同伴插入撑板", 6),
		"pin": _move("拔销", I.ATTACK, 6),
	}, ["brace", "pin"])
	var elite := _unit("f01_seal_inspector", "铅封稽核机", C.ELITE, 62, 68, "f01_seal_inspector", {
		"seal": _move("合上检修盖", I.DEFEND, 0, 9),
		"drive": _move("液压铆锤", I.ATTACK, 16),
		"scrape": _move("刮擦油泥", I.ATTACK_DEBUFF, 7, 0, 1, [_status("slimed")]),
	}, ["seal", "drive", "scrape"])
	elite.parry_moves = ["drive"]
	var boss := _unit("f01_oil_collector", "体面的总包商", C.BOSS, 91, 96, "looter", {
		"defer": _move("盖章延期", I.ATTACK_DEBUFF, 8, 0, 1, [_status("deferred_allowance")]),
		"waiver": _move("宣读安全免责协议", I.DEFEND_DEBUFF, 0, 10, 1, [_status("safety_waiver")]),
		"overtime": _move("催签加班单", I.ATTACK_DEBUFF, 6, 0, 2, [_status("forced_overtime")]),
		"kick": _move("抬脚追讨洗衣费", I.ATTACK, 19),
		"strike": _move("抡起公文包", I.ATTACK, 6, 0, 2),
	}, ["defer", "waiver", "overtime"])
	boss.phase_cycle = ["kick", "strike", "overtime"]
	boss.parry_moves = ["kick"]
	return [patrol, support, elite, boss]


static func _steam() -> Array[Dictionary]:
	var patrol := _unit("f02_valve_guard", "白袖汽阀卫", C.NORMAL, 35, 40, "f02_valve_guard", {
		"jet": _move("旁路蒸汽", I.ATTACK_DEBUFF, 7, 0, 1, [_power("weak", 1, "player")]),
		"wrench": _move("回转管钳", I.ATTACK, 11),
	}, ["jet", "wrench", "wrench"])
	var support := _unit("f02_payroll_reader", "纸带记账机", C.NORMAL, 21, 24, "f02_payroll_reader", {
		"stamp": _move("拒付章", I.DEBUFF, 0, 0, 1, [_power("frail", 1, "player")]),
		"feed": _move("卷轴牵引", I.ATTACK, 6),
	}, ["stamp", "feed", "feed"])
	var elite := _unit("f02_auditor", "差分签核人", C.ELITE, 67, 73, "f02_auditor", {
		"ledger": _move("拉紧账带", I.DEFEND_DEBUFF, 0, 9, 1, [_power("weak", 1, "player")]),
		"rivet": _move("压印连钉", I.ATTACK, 6, 0, 3),
		"balance": _move("轧平账本", I.ATTACK_DEFEND, 10, 5),
	}, ["ledger", "rivet", "balance"])
	elite.parry_moves = ["balance"]
	var boss := _unit("f02_white_glove", "差分监工「白手套」", C.BOSS, 101, 108, "f02_white_glove", {
		"ledger": _move("重新记账", I.DEFEND, 0, 12),
		"collect": _move("催缴锤", I.ATTACK, 23),
		"gear": _move("并联飞轮", I.ATTACK, 7, 0, 2),
		"arrears": _move("追计车间欠款", I.DEFEND_DEBUFF, 0, 9, 1, [_power("vulnerable", 1, "player")]),
	}, ["gear", "ledger", "collect"])
	boss.phase_cycle = ["arrears", "collect", "gear"]
	boss.parry_moves = ["collect"]
	return [patrol, support, elite, boss]


static func _cyber() -> Array[Dictionary]:
	var patrol := _unit("f03_assembly_proxy", "义肢取样员", C.NORMAL, 37, 42, "f03_assembly_proxy", {
		"sample": _move("取样扫描", I.DEBUFF, 0, 0, 1, [_power("draw_reduction", 1, "player")]),
		"grip": _move("套爪夹击", I.ATTACK, 6, 0, 2),
		"wipe": _move("清除缓存", I.ATTACK_DEFEND, 8, 5),
	}, ["grip", "sample", "wipe"])
	var support := _unit("f03_gate_proxy", "计件门禁终端", C.NORMAL, 21, 25, "f03_gate_proxy", {
		"shield": _cover("下发访问保护", 7),
		"reject": _move("撤销通行", I.ATTACK_DEBUFF, 5, 0, 1, [_power("weak", 1, "player")]),
	}, ["shield", "reject"])
	var elite := _unit("f03_blacklist", "停用协议执行机", C.ELITE, 75, 80, "f03_blacklist", {
		"lockout": _move("冻结账号", I.DEFEND_DEBUFF, 0, 8, 1, [_power("draw_reduction", 1, "player")]),
		"purge": _move("三通道清除", I.ATTACK, 7, 0, 3),
		"reject": _move("拒绝重试", I.ATTACK, 12),
	}, ["lockout", "purge", "reject"])
	elite.parry_moves = ["reject"]
	var boss := _unit("f03_quota_core", "计件主机「裁决」", C.BOSS, 111, 117, "f03_quota_core", {
		"quota": _move("扣减操作配额", I.ATTACK_DEBUFF, 8, 0, 1, [_power("draw_reduction", 1, "player")]),
		"verify": _move("等待权限审批", I.DEFEND, 0, 13),
		"deploy": _move("四通道执行", I.ATTACK, 6, 0, 4),
		"override": _move("越权复核", I.ATTACK_DEFEND, 13, 7),
	}, ["quota", "verify", "deploy"])
	boss.phase_cycle = ["deploy", "quota", "override"]
	boss.parry_moves = ["quota", "override"]
	return [patrol, support, elite, boss]


static func _tesla() -> Array[Dictionary]:
	var patrol := _unit("f04_arc_insulator", "瓷臂巡检机", C.NORMAL, 38, 43, "f04_arc_insulator", {
		"test": _move("脉冲试电", I.ATTACK, 6, 0, 2),
		"charge": _move("蓄电回表", I.DEFEND, 0, 7),
		"arc": _move("瓷瓶跨弧", I.ATTACK, 15),
	}, ["test", "charge", "arc"])
	patrol.charge_moves = ["arc"]
	var support := _unit("f04_bus_worker", "母线调距器", C.NORMAL, 23, 28, "f04_bus_worker", {
		"bridge": _move("短接跨线", I.ATTACK, 7),
		"shunt": _cover("旁路隔离", 8),
	}, ["bridge", "shunt"])
	var elite := _unit("f04_current_breaker", "限流区截断机", C.ELITE, 79, 85, "f04_current_breaker", {
		"charging": _move("提升限流阈值", I.DEFEND, 0, 10),
		"peak": _move("限流熔断", I.ATTACK, 25),
		"suppress": _move("截断照明", I.ATTACK_DEBUFF, 10, 0, 1, [_power("weak", 2, "player")]),
	}, ["charging", "peak", "suppress"])
	elite.charge_moves = ["peak"]
	elite.parry_moves = ["suppress"]
	var boss := _unit("f04_switchyard", "高压调度塔「分闸」", C.BOSS, 122, 129, "f04_switchyard", {
		"bus": _move("母线跳弧", I.ATTACK, 8, 0, 2),
		"charging": _move("空载升压", I.DEFEND, 0, 10),
		"peak": _move("重合闸峰值", I.ATTACK, 27),
		"trip": _move("强制分闸", I.DEFEND_DEBUFF, 0, 8, 1, [_power("frail", 1, "player")]),
	}, ["bus", "charging", "peak"])
	boss.phase_cycle = ["trip", "bus", "peak"]
	boss.charge_moves = ["peak"]
	boss.parry_moves = []
	return [patrol, support, elite, boss]


static func _unit(id: String, title: String, category: int, hp_min: int, hp_max: int, sprite: String, moves: Dictionary, cycle: Array[String]) -> Dictionary:
	var advanced_hp: int = maxi(3, roundi(hp_min * 0.08))
	return {
		"id": id, "name_cn": title, "act": 1, "category": category, "sprite_id": sprite,
		"hp_min": hp_min, "hp_max": hp_max, "a7_hp_min": hp_min + advanced_hp, "a7_hp_max": hp_max + advanced_hp,
		"move_cycle": cycle, "moves": moves,
	}


static func _move(title: String, intent: int, damage: int = 0, block: int = 0, hits: int = 1, effects: Array[Dictionary] = []) -> Dictionary:
	return {
		"name_cn": title, "type": intent, "damage": damage, "a2_damage": damage + (2 if damage > 0 else 0),
		"block": block, "hits": hits, "effects": effects,
	}


static func _power(id: String, amount: int, target: String) -> Dictionary:
	return {"op": "apply_power", "power_id": id, "amount": amount, "target": target}


static func _status(id: String) -> Dictionary:
	return {"op": "add_card_discard", "card_id": id, "amount": 1}


static func _cover(title: String, block: int) -> Dictionary:
	return _move(title, I.DEFEND, 0, block, 1, [{"op": "block", "target": "random_enemy", "amount": block}])
