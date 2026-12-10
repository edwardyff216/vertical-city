extends RefCounted
## 高层四座设施的巡逻编组与首领。楼层池由遭遇的 tower_floor 字段隔离。

const NORMAL: int = STS.EnemyCategory.NORMAL
const ELITE: int = STS.EnemyCategory.ELITE
const BOSS: int = STS.EnemyCategory.BOSS
const ATTACK: int = STS.IntentType.ATTACK
const ATTACK_DEBUFF: int = STS.IntentType.ATTACK_DEBUFF
const ATTACK_DEFEND: int = STS.IntentType.ATTACK_DEFEND
const BUFF: int = STS.IntentType.BUFF
const DEFEND: int = STS.IntentType.DEFEND
const DEFEND_BUFF: int = STS.IntentType.DEFEND_BUFF
const DEBUFF: int = STS.IntentType.DEBUFF


static func register(registry: Node) -> void:
	_register_biopunk(registry)
	_register_nanopunk(registry)
	_register_solarpunk(registry)
	_register_tribunal(registry)


static func _register_biopunk(registry: Node) -> void:
	registry.register_enemies([
		_enemy("f09_tube_sweeper", "管槽清道体", NORMAL, Vector2i(36, 40),
			["tube_hook", "culture_spill", "tube_hook"], {
				"tube_hook": _attack("拖管抽打", 12),
				"culture_spill": _move("倒泻培养液", ATTACK_DEBUFF, 7, 0, [_power("poison", 2, "player")]),
			}),
		_enemy("f09_turnover_aide", "移植周转员", NORMAL, Vector2i(29, 34),
			["sterile_barrier", "needle_press"], {
				"sterile_barrier": _move("撑开无菌屏", DEFEND, 0, 9, [{"op": "block", "target": "random_enemy", "amount": 9}]),
				"needle_press": _attack("针排推进", 4, 2),
			}),
		_enemy("f09_crossmatch_inspector", "配型监察体", ELITE, Vector2i(81, 88),
			["sample", "suture", "clamp"], {
				"sample": _move("抽取配型样本", ATTACK_DEBUFF, 10, 0, [_power("weak", 1, "player")]),
				"suture": _move("闭合创面", DEFEND_BUFF, 0, 12, [_heal(6)]),
				"clamp": _attack("双钳压床", 9, 2),
			}),
		_enemy("f09_culture_director", "培育主任", BOSS, Vector2i(174, 174),
			["incubate", "perfusion", "drain"], {
				"incubate": _move("接上培养循环", DEFEND_BUFF, 0, 16, [_heal(9)]),
				"perfusion": _attack("三联回输", 6, 3),
				"drain": _move("倒灌废培养液", ATTACK_DEBUFF, 12, 0, [_power("poison", 3, "player")]),
				"disconnect": _move("拔掉保育软管", BUFF, 0, 0, [_power("strength", 2)]),
				"rush": _attack("压空输注袋", 8, 3),
			}, {
				"phase_cycle": ["disconnect", "rush", "drain", "perfusion"],
				"parry_moves": ["drain"],
				"scale": 1.28,
			}),
	])
	_encounter(registry, 9, "patrol", "培养廊巡查", "easy", ["f09_tube_sweeper"])
	_encounter(registry, 9, "squad", "移植交接班", "hard", ["f09_tube_sweeper", "f09_turnover_aide"])
	_encounter(registry, 9, "elite", "配型监察体", "elite", ["f09_crossmatch_inspector"])
	_encounter(registry, 9, "boss", "培育主任", "boss", ["f09_culture_director"],
		"培育主任会周期性回复生命。把生命压到一半后，回复会停止，三连击会变重。",
		"主任把剩余工时抄在移植单的续费栏。「来得正好。你还剩几年的使用期？」")


static func _register_nanopunk(registry: Node) -> void:
	registry.register_enemies([
		_enemy("f10_seam_walker", "寻缝工蜂", NORMAL, Vector2i(34, 38),
			["seal_seam", "needle_run"], {
				"seal_seam": _move("封闭保险接缝", DEFEND, 0, 9),
				"needle_run": _attack("沿缝走针", 5, 3),
			}),
		_enemy("f10_dust_examiner", "微粒计量器", NORMAL, Vector2i(30, 35),
			["weigh_out", "reject_load"], {
				"weigh_out": _move("残料复秤", DEBUFF, 0, 0, [_power("frail", 1, "player")]),
				"reject_load": _attack("废料拍退", 11),
			}),
		_enemy("f10_disposal_bailiff", "灰秤执勤机", ELITE, Vector2i(87, 94),
			["filter_seal", "vent_flakes", "loaded_screw"], {
				"filter_seal": _move("滤芯值班封条", DEFEND, 0, 16),
				"vent_flakes": _move("放出带电碎屑", ATTACK_DEBUFF, 8, 0, [_power("frail", 1, "player")]),
				"loaded_screw": _attack("带料螺杆冲程", 11, 2),
			}, {"starting_powers": [{"id": "plated_armor", "amount": 4}]}),
		_enemy("f10_repair_collective", "自补总成", BOSS, Vector2i(192, 192),
			["recoat", "weld_pass", "vent_dust"], {
				"recoat": _move("闭合外壳接缝", DEFEND, 0, 26),
				"weld_pass": _attack("平行焊针", 5, 4),
				"vent_dust": _move("反吹过滤层", ATTACK_DEBUFF, 12, 0, [_power("frail", 2, "player")]),
				"peel_casing": _move("剥离饱和外壳", BUFF, 0, 0, [_remove_power("plated_armor"), _power("strength", 2)]),
				"bare_contacts": _attack("裸端接触", 7, 3),
			}, {
				"phase_cycle": ["peel_casing", "bare_contacts", "vent_dust", "weld_pass"],
				"parry_moves": ["vent_dust"],
				"starting_powers": [{"id": "plated_armor", "amount": 7}],
				"scale": 1.30,
			}),
	])
	_encounter(registry, 10, "patrol", "寻缝检查", "easy", ["f10_seam_walker"])
	_encounter(registry, 10, "squad", "废屑称量线", "hard", ["f10_seam_walker", "f10_dust_examiner"])
	_encounter(registry, 10, "elite", "灰秤执勤机", "elite", ["f10_disposal_bailiff"])
	_encounter(registry, 10, "boss", "自补总成", "boss", ["f10_repair_collective"],
		"自补总成会补充格挡。用爆属性破盾或穿甲牌抢伤害，半血脱壳后留格挡应付多段攻击。",
		"保养喇叭叫你退开。自补总成把检查口焊死，旁边的落尘秤还显示着维修班没有结清的三克。")


static func _register_solarpunk(registry: Node) -> void:
	registry.register_enemies([
		_enemy("f11_track_wing", "寻光折翼机", NORMAL, Vector2i(39, 43),
			["align", "sweeper", "return_rail"], {
				"align": _move("寻找直射角度", DEFEND, 0, 7),
				"sweeper": _attack("反光板扫射", 17),
				"return_rail": _attack("回轨擦碰", 8),
			}, {"charge_moves": ["sweeper"], "parry_moves": ["sweeper"]}),
		_enemy("f11_shutter_tender", "叶窗计费员", NORMAL, Vector2i(36, 40),
			["shutter_interlock", "billing_clip"], {
				"shutter_interlock": _move("联锁双层叶窗", DEFEND, 0, 10, [{"op": "block", "target": "random_enemy", "amount": 10}]),
				"billing_clip": _move("抽走照明时段", ATTACK_DEBUFF, 10, 0, [_power("weak", 1, "player")]),
			}),
		_enemy("f11_meridian_walker", "午线巡守", ELITE, Vector2i(92, 99),
			["turn_frame", "concentrate", "slatted_end"], {
				"turn_frame": _move("转正午线镜框", DEFEND, 0, 12),
				"concentrate": _attack("昼光压束", 24),
				"slatted_end": _attack("帘栅横扫", 8, 2),
			}, {"charge_moves": ["concentrate"], "parry_moves": ["concentrate"]}),
		_enemy("f11_daylight_prefect", "日照配给官", BOSS, Vector2i(204, 204),
			["align_grid", "focus_light", "cooling_bleed"], {
				"align_grid": _move("同步集光阵列", DEFEND, 0, 17),
				"focus_light": _attack("聚焦日斑", 32),
				"cooling_bleed": _move("泄放冷却余热", ATTACK_DEBUFF, 10, 0, [_power("vulnerable", 1, "player")]),
				"fast_alignment": _move("取消遮阳时段", DEFEND, 0, 9),
				"sun_shards": _attack("日斑裂束", 9, 3),
			}, {
				"phase_cycle": ["fast_alignment", "sun_shards", "cooling_bleed", "focus_light"],
				"charge_moves": ["focus_light", "sun_shards"],
				"parry_moves": ["focus_light"],
				"scale": 1.25,
			}),
	])
	_encounter(registry, 11, "patrol", "寻光巡轨", "easy", ["f11_track_wing"])
	_encounter(registry, 11, "squad", "遮阳计费班", "hard", ["f11_track_wing", "f11_shutter_tender"])
	_encounter(registry, 11, "elite", "午线巡守", "elite", ["f11_meridian_walker"])
	_encounter(registry, 11, "boss", "日照配给官", "boss", ["f11_daylight_prefect"],
		"阵列转向是蓄力前兆。三层麻痹可打断日斑，单发聚焦也可用防反牌迎击。",
		"配给官扳下一根雨刷似的铜杆。值班房的光顺着玻璃褪下去，停在他的柜台脚边。")


static func _register_tribunal(registry: Node) -> void:
	registry.register_enemies([
		_enemy("f12_procession_guard", "仪仗闸卫", NORMAL, Vector2i(43, 48),
			["pike_rattle", "cross_gate"], {
				"pike_rattle": _attack("仪仗连刺", 6, 3),
				"cross_gate": _move("横起封门长杖", ATTACK_DEFEND, 9, 8),
			}),
		_enemy("f12_register_reader", "宣名司读", NORMAL, Vector2i(35, 40),
			["blank_entry", "close_register"], {
				"blank_entry": _move("留空获救名额", DEBUFF, 0, 0, [_power("draw_reduction", 1, "player")]),
				"close_register": _attack("合册压印", 13),
			}),
		_enemy("f12_appeal_warden", "申诉门卫", ELITE, Vector2i(95, 102),
			["hold_door", "strike_appeal", "seal_reply"], {
				"hold_door": _move("石门落栓", DEFEND, 0, 18),
				"strike_appeal": _attack("申诉驳回", 25),
				"seal_reply": _move("回复页封缄", ATTACK_DEBUFF, 10, 0, [_power("weak", 1, "player")]),
			}, {"parry_moves": ["strike_appeal"]}),
		_enemy("f12_vestry_prefect", "礼拜厅署长", BOSS, Vector2i(210, 210),
			["countersign", "edict_stamp", "closing_guard"], {
				"countersign": _move("加盖戒严副署", DEBUFF, 0, 0, [_power("vulnerable", 1, "player")]),
				"edict_stamp": _attack("铜印落下", 28),
				"closing_guard": _move("屏风合拢", ATTACK_DEFEND, 11, 15),
				"stamp_line": _attack("并排落印", 9, 3),
			}, {"phase_cycle": ["countersign", "stamp_line", "closing_guard", "edict_stamp"], "parry_moves": ["edict_stamp"], "scale": 1.2}),
		_enemy("f12_seal_bailiff", "封玺押送官", BOSS, Vector2i(188, 188),
			["secure_seal", "seal_chain", "hinge_punish"], {
				"secure_seal": _move("封玺箱上双锁", DEFEND, 0, 21),
				"seal_chain": _attack("封条连甩", 8, 3),
				"hinge_punish": _move("扭折箱铰链", ATTACK_DEBUFF, 15, 0, [_power("frail", 1, "player")]),
			}, {"parry_moves": ["hinge_punish"], "scale": 1.24}),
		_enemy("f12_pontiff", "教皇", BOSS, Vector2i(232, 232),
			["broadcast_edit", "invoke_register", "revoke_one"], {
				"broadcast_edit": _move("切断反证录音", DEBUFF, 0, 0, [_power("draw_reduction", 2, "player")]),
				"invoke_register": _move("公布获救名册", DEFEND, 0, 22),
				"revoke_one": _attack("撤销赦免令", 28),
				"blind_signature": _move("签发无名戒严令", DEBUFF, 0, 0, [_power("vulnerable", 1, "player")]),
				"seal_press": _attack("三道戒严印", 8, 3),
				"margin_order": _move("在批示边缘追加手令", ATTACK_DEFEND, 14, 12),
			}, {
				"phase_cycle": ["blind_signature", "seal_press", "margin_order", "revoke_one"],
				"parry_moves": ["revoke_one"],
				"scale": 1.35,
			}),
	])
	_encounter(registry, 12, "patrol", "仪仗封闸", "easy", ["f12_procession_guard"])
	_encounter(registry, 12, "squad", "宣名护送队", "hard", ["f12_procession_guard", "f12_register_reader"])
	_encounter(registry, 12, "elite", "申诉门卫", "elite", ["f12_appeal_warden"])
	_encounter(registry, 12, "boss", "礼拜厅署长", "boss", ["f12_vestry_prefect"],
		"戒严副署会施加易伤。铜印重击可以防反，半血后并排落印需要提前留足格挡。",
		"署长把你的号牌捻到最后一页。「侧门是给未获救的人开的。你如果非要走正门，就过来按指印。」")
	_encounter(registry, 12, "second_boss", "封玺押送官", "boss", ["f12_seal_bailiff"],
		"封玺箱落锁时没有伤害。可趁这个回合破盾输出，给接下来的三连击留格挡。",
		"押送官在木箱上磕了两把锁。箱内有东西响了一下，他腾出手捂住它，好像里面躺着一只受惊的鸟。")
	_encounter(registry, 12, "public_audience", "教皇 · 塔的终产者", "boss", ["f12_pontiff"],
		"教皇会切断录音，减少下回合抽牌。半血后他会在戒严令生效时连落三道印。",
		"教皇掐掉西西弗斯旧录音的后半句，让十二层的喇叭只播那声「同意」。他指着你手里的配给证，抄录员一笔划去了你的名字。")
	_encounter(registry, 12, "finale", "教皇 · 塔的终产者", "boss", ["f12_pontiff"],
		"切断录音会减少下回合抽牌。半血后注意易伤与三连击，留防反应对撤销赦免令。",
		"教皇从西西弗斯的旧录音里剪出半句同意，接上教廷广播。你的三个许可同时唤醒查阅灯，抄录员第一次有权把后半句也念出来。")


static func _enemy(id: String, chinese_name: String, category: int, hp: Vector2i,
		cycle: Array, moves: Dictionary, extras: Dictionary = {}) -> Dictionary:
	var bonus: int = 5 if category == NORMAL else 9 if category == ELITE else 16
	var data: Dictionary = {
		"id": id, "name_cn": chinese_name, "sprite_id": id, "category": category, "act": 3,
		"hp_min": hp.x, "hp_max": hp.y, "a7_hp_min": hp.x + bonus, "a7_hp_max": hp.y + bonus,
		"move_cycle": cycle, "moves": moves,
	}
	data.merge(extras, true)
	return data


static func _encounter(registry: Node, floor_number: int, suffix: String, chinese_name: String, pool: String,
		enemies: Array, hint: String = "", dialogue: String = "") -> void:
	var data: Dictionary = {"name_cn": chinese_name, "tower_floor": floor_number,
		"act": 3, "pool": pool, "weight": 1.0, "enemies": enemies}
	if not hint.is_empty():
		data["hint_cn"] = hint
	if not dialogue.is_empty():
		data["dialogue_cn"] = dialogue
	registry.register_encounter("f%02d_%s" % [floor_number, suffix], data)


static func _attack(chinese_name: String, damage: int, hits: int = 1) -> Dictionary:
	var move: Dictionary = _move(chinese_name, ATTACK, damage, 0)
	move["hits"] = hits
	return move


static func _move(chinese_name: String, intent_type: int, damage: int, block: int, effects: Array = []) -> Dictionary:
	var move: Dictionary = {"name_cn": chinese_name, "type": intent_type, "damage": damage, "block": block, "effects": effects}
	if damage > 0:
		move["a2_damage"] = damage + (2 if damage >= 20 else 1)
	return move


static func _power(power_id: String, amount: int, target: String = "self") -> Dictionary:
	return {"op": "apply_power", "power_id": power_id, "amount": amount, "target": target}


static func _heal(amount: int) -> Dictionary:
	return {"op": "heal", "amount": amount, "target": "self"}


static func _remove_power(power_id: String) -> Dictionary:
	return {"op": "remove_power", "power_id": power_id, "target": "self"}
