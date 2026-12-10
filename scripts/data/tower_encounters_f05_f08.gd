extends RefCounted
## F05–F08 常规战、精英与守层首领。事件里的特殊战斗由事件各自指定。

const Floors = preload("res://scripts/data/tower_floors.gd")
const NORMAL: int = STS.EnemyCategory.NORMAL
const ELITE: int = STS.EnemyCategory.ELITE
const BOSS: int = STS.EnemyCategory.BOSS
const ATTACK: int = STS.IntentType.ATTACK
const ATTACK_DEBUFF: int = STS.IntentType.ATTACK_DEBUFF
const ATTACK_DEFEND: int = STS.IntentType.ATTACK_DEFEND
const DEFEND: int = STS.IntentType.DEFEND
const DEBUFF: int = STS.IntentType.DEBUFF


static func register(registry: Node) -> void:
	_register_floor(registry, 5, "发射台巡检", "试车道联合拦截", _launch_hall(),
		"点火前会先执行倒数。用电属性积到三层麻痹可打断倒数或点火，否则留格挡给点火回合。",
		"「各席签字完毕。清场警报那一栏，让录下来的掌声顶上。」")
	_register_floor(registry, 6, "隔离廊巡查", "屏蔽闸轮班", _reactor(),
		"逸热会把灼伤放入弃牌堆。首领半血后每隔一回合就会喷发，尽量在送入更多灼伤前结束战斗。",
		"「请站回黄线里，让参观廊的人看看零读数。」")
	_register_floor(registry, 7, "铜门查验", "签批礼厅护卫", _gilded_hall(),
		"穿过格挡、实际扣除生命的攻击会削掉一层多层护甲。先破盾，再用多段攻击拆下镀金甲片。",
		"「请从正门进。背楼掉下去的那半截，账上还算完工。」")
	_register_floor(registry, 8, "走时巡检", "授时桥联合封锁", _clockwork(),
		"听到上弦后留意白菱形鸣钟重击。防反可取消这一击。错拍会让你下回合少抽一张牌。",
		"「你刚才听掉了十七秒。按工价算，够换半盏灯。」")


static func _register_floor(registry: Node, floor_number: int, patrol: String, squad: String, roster: Array[Dictionary], hint: String, dialogue: String) -> void:
	var act: int = Floors.act_for(floor_number)
	var prefix: String = "f%02d_" % floor_number
	var enemy_ids: Array[String] = []
	for enemy: Dictionary in roster:
		enemy.id = prefix + str(enemy.id)
		enemy.act = act
		enemy.sprite_id = enemy.id
		enemy_ids.append(enemy.id)
	registry.register_enemies(roster)
	_encounter(registry, prefix + "patrol", patrol, floor_number, act, "easy", [enemy_ids[0]])
	_encounter(registry, prefix + "squad", squad, floor_number, act, "hard", [enemy_ids[0], enemy_ids[1]])
	_encounter(registry, prefix + "elite", roster[2].name_cn, floor_number, act, "elite", [enemy_ids[2]])
	_encounter(registry, prefix + "boss", roster[3].name_cn, floor_number, act, "boss", [enemy_ids[3]], hint, dialogue)


static func _encounter(registry: Node, id: String, title: String, floor_number: int, act: int, pool: String, enemies: Array[String], hint: String = "", dialogue: String = "") -> void:
	var encounter: Dictionary = {
		"name_cn": title, "tower_floor": floor_number, "act": act, "pool": pool, "weight": 1.0,
		"enemies": enemies,
	}
	if not hint.is_empty():
		encounter["hint_cn"] = hint
	if not dialogue.is_empty():
		encounter["dialogue_cn"] = dialogue
	registry.register_encounter(id, encounter)


static func _enemy(id: String, title: String, category: int, hp: Vector2i, moves: Dictionary, cycle: Array[String], options: Dictionary = {}) -> Dictionary:
	var health_bonus: int = 4 if category == NORMAL else 9
	var enemy: Dictionary = {
		"id": id, "name_cn": title, "category": category, "hp_min": hp.x, "hp_max": hp.y,
		"a7_hp_min": hp.x + health_bonus, "a7_hp_max": hp.y + health_bonus,
		"moves": moves, "move_cycle": cycle,
	}
	enemy.merge(options, true)
	return enemy


static func _move(title: String, type: int, damage: int = 0, block: int = 0, hits: int = 1, effects: Array = []) -> Dictionary:
	var move: Dictionary = {
		"name_cn": title, "type": type, "damage": damage, "block": block, "hits": hits, "effects": effects,
	}
	if damage > 0:
		move["a2_damage"] = damage + (2 if hits == 1 else 1)
	return move


static func _power(id: String, amount: int, target: String = "player") -> Dictionary:
	return {"op": "apply_power", "power_id": id, "amount": amount, "target": target}


static func _status(id: String, amount: int = 1) -> Dictionary:
	return {"op": "add_card_discard", "card_id": id, "amount": amount}


static func _launch_hall() -> Array[Dictionary]:
	return [
		_enemy("gantry_crawler", "导轨检修车", NORMAL, Vector2i(39, 43), {
			"coupler": _move("挂钩扫掠", ATTACK, 10),
			"brakes": _move("抱闸冲撞", ATTACK_DEFEND, 6, 6),
		}, ["coupler", "brakes", "coupler"]),
		_enemy("tape_repeater", "磁带复读台", NORMAL, Vector2i(26, 30), {
			"splice": _move("串入废带", DEBUFF, 0, 0, 1, [_status("dazed")]),
			"reel_snap": _move("卷带飞甩", ATTACK, 7),
		}, ["splice", "reel_snap", "reel_snap"]),
		_enemy("abort_console", "发射中止执行台", ELITE, Vector2i(90, 96), {
			"arm": _move("插入裁停钥匙", DEFEND, 0, 12),
			"cutoff": _move("切断三路推力", ATTACK, 6, 0, 3),
			"checksum": _move("清点中止协议", ATTACK_DEBUFF, 9, 0, 1, [_power("weak", 1)]),
		}, ["arm", "cutoff", "checksum"]),
		_enemy("flight_director", "总指挥台·领航", BOSS, Vector2i(133, 140), {
			"charging": _move("点火倒数", DEFEND, 0, 9),
			"ignition": _move("底段点火", ATTACK, 24),
			"purge": _move("泄压喷气", ATTACK, 6, 0, 2),
			"recovery": _move("打开发射回收伞", DEFEND, 0, 12),
			"late_ignition": _move("备用点火", ATTACK, 28),
		}, ["charging", "ignition", "purge", "recovery"], {
			"phase_cycle": ["charging", "late_ignition", "purge"],
			"charge_moves": ["charging", "ignition", "late_ignition"], "parry_moves": [],
		}),
	]


static func _reactor() -> Array[Dictionary]:
	return [
		_enemy("lead_cart", "铅帘转运车", NORMAL, Vector2i(44, 48), {
			"shunt": _move("转运横推", ATTACK, 11),
			"tuck": _move("拉起铅帘", ATTACK_DEFEND, 6, 8),
		}, ["shunt", "tuck", "shunt"]),
		_enemy("dosimeter_arm", "剂量抄录臂", NORMAL, Vector2i(29, 33), {
			"spill": _move("抖落剂量片", DEBUFF, 0, 0, 1, [_status("burn")]),
			"stamp": _move("盖超限章", ATTACK, 8),
		}, ["spill", "stamp", "stamp"]),
		_enemy("hot_gate", "热区轮换闸", ELITE, Vector2i(98, 104), {
			"seal": _move("封闭冷却旁路", DEFEND, 0, 14),
			"vent": _move("开启热区旁门", ATTACK_DEBUFF, 18, 0, 1, [_status("burn")]),
			"recheck": _move("压差复核", ATTACK, 7, 0, 2),
		}, ["seal", "vent", "recheck"]),
		_enemy("containment", "壳层监护机·零读数", BOSS, Vector2i(146, 153), {
			"insulate": _move("合拢屏蔽壳", DEFEND, 0, 13),
			"radiate": _move("壳缝逸热", ATTACK_DEBUFF, 14, 0, 1, [_status("burn")]),
			"port": _move("回收机械臂", ATTACK, 8, 0, 2),
			"spill": _move("冷却剂喷发", ATTACK_DEBUFF, 22, 0, 1, [_status("burn", 2)]),
			"dry": _move("冷却泵空转", ATTACK, 9),
		}, ["insulate", "radiate", "port"], {
			"phase_cycle": ["dry", "spill"], "parry_moves": ["dry"],
		}),
	]


static func _gilded_hall() -> Array[Dictionary]:
	return [
		_enemy("lobby_guard", "黄铜导引像", NORMAL, Vector2i(45, 49), {
			"salute": _move("齐肩拦臂", ATTACK, 12),
			"polish": _move("展面护甲", DEFEND, 0, 10),
		}, ["salute", "polish", "salute"], {"starting_powers": [{"id": "plated_armor", "amount": 4}]}),
		_enemy("gilt_aide", "饰板托举工装", NORMAL, Vector2i(28, 32), {
			"brace": _move("托起黄铜隔板", DEFEND, 0, 8, 1, [{"op": "block", "target": "random_enemy"}]),
			"snap": _move("回收边条", ATTACK, 8),
		}, ["brace", "snap", "snap"]),
		_enemy("brass_arbiter", "金秤裁决机", ELITE, Vector2i(106, 113), {
			"seal": _move("压下戒严封条", ATTACK_DEBUFF, 11, 0, 1, [_power("frail", 1)]),
			"weigh": _move("校准秤盘", DEFEND, 0, 12),
			"balance": _move("结清配重", ATTACK, 22),
		}, ["seal", "weigh", "balance"], {"starting_powers": [{"id": "plated_armor", "amount": 7}]}),
		_enemy("hall_curator", "礼厅审计官·金面", BOSS, Vector2i(157, 164), {
			"mask": _move("扣合镀金甲片", DEFEND, 0, 16),
			"levy": _move("征收维修差额", ATTACK_DEBUFF, 13, 0, 1, [_power("frail", 1)]),
			"swing": _move("双侧铜门闭合", ATTACK, 9, 0, 2),
			"bare_frame": _move("掀开镀层", DEFEND, 0, 7),
			"final_tally": _move("宣读最终账单", ATTACK, 25),
		}, ["mask", "levy", "swing"], {
			"phase_cycle": ["bare_frame", "final_tally", "swing"],
			"starting_powers": [{"id": "plated_armor", "amount": 9}],
		}),
	]


static func _clockwork() -> Array[Dictionary]:
	return [
		_enemy("escapement", "擒纵轮巡工", NORMAL, Vector2i(45, 50), {
			"tick": _move("拨齿校时", ATTACK, 5, 0, 2),
			"catch": _move("锁住摆幅", ATTACK_DEFEND, 9, 8),
		}, ["tick", "catch"]),
		_enemy("pace_winder", "发条领班", NORMAL, Vector2i(32, 36), {
			"sync": _move("拧紧全线发条", STS.IntentType.BUFF, 0, 0, 1, [_power("strength", 1, "all_enemies")]),
			"crank": _move("曲柄回擎", ATTACK, 9),
		}, ["sync", "crank", "crank"]),
		_enemy("hour_auditor", "误差督算架", ELITE, Vector2i(116, 124), {
			"fine": _move("扣除一拍", ATTACK_DEBUFF, 12, 0, 1, [_power("draw_reduction", 1)]),
			"wheels": _move("飞轮四击", ATTACK, 5, 0, 4),
			"settle": _move("走时复核", DEFEND, 0, 13),
		}, ["fine", "wheels", "settle"]),
		_enemy("master_clock", "授时主钟·裁时", BOSS, Vector2i(167, 175), {
			"wind": _move("上紧鸣钟发条", DEFEND, 0, 11),
			"strike_hour": _move("正点钟槌", ATTACK, 25),
			"skip": _move("错拍", ATTACK_DEBUFF, 13, 0, 1, [_power("draw_reduction", 1)]),
			"rush": _move("快摆连击", ATTACK, 6, 0, 3),
			"overtime": _move("超时鸣钟", ATTACK, 29),
		}, ["wind", "strike_hour", "skip", "rush"], {
			"phase_cycle": ["wind", "overtime", "rush", "skip"],
			"parry_moves": ["strike_hour", "overtime"],
		}),
	]
