extends RefCounted
## 房间事件定义，包括柴油泵站专属的《欠薪公告栏》。
## 全部选项效果严格遵循 ARCHITECTURE.md 第 6.3 节 `event_*` 规范指令集，含 A15 不利事件数值字段。


static func register(registry: Node) -> void:
	registry.register_events(_get_act1_events())
	registry.register_events(_get_act2_events())
	registry.register_events(_get_act3_events())
	registry.register_events(_get_shrine_events())


# ==============================================================================
# 第一幕 · 直立塔身底层
# ==============================================================================
static func _get_act1_events() -> Array:
	return [
		{
			"id": "wage_noticeboard",
			"name_cn": "欠薪公告栏",
			"name_en": "Notice of Deferred Wages",
			"acts": [1],
			"story_floor": 1,
			"description_cn": "你用指腹按住三层通告，柴油从钉眼里渗了出来。",
			"pages": {
				"intro": {
					"location_cn": "F01  /  柴油泵站",
					"notice_title_cn": "津贴发放通告",
					"notice_cn": "防陨石阵列维护津贴延期至下个财年发放。",
					"notice_stamp_cn": "照常出勤",
					"text_cn": "柴油渗透了纸。你能看见红色时代的工人还举着一根钢梁，三层通告盖住了他们的脸。防陨石阵列的维护津贴延期到下个财年。底下有一枚红章：照常出勤。",
					"voices": [
						{"speakerTag": "EYE", "text_cn": "延期日期印在活字上，拆开就能重排。底下那枚「照常出勤」是整块铸的。"},
						{"speakerTag": "SISYPHUS", "text_cn": "那抽屉开到一半会卡住。我以前也得用两只手。你要是想看看，先把告示从缝里抽出来。"},
					],
					"options": [
						{
							"label_cn": "撬开管理员的铁皮抽屉。",
							"sublabel_cn": "获得 45 CR / 加入 1 张思想钢印「欠薪怠工」",
							"effects": [
								{"op": "event_gain_gold", "amount": 45},
								{"op": "event_add_curse", "card_id": "normality"},
							],
							"next_page": "drawer",
						},
						{
							"label_cn": "撕下通告，看看那张旧海报。",
							"sublabel_cn": "最大生命 +4",
							"effects": [{"op": "event_increase_max_hp", "amount": 4, "also_heal": false}],
							"next_page": "poster",
							"storyFlags": ["pump_notice_carbon"],
						},
						{
							"label_cn": "把通讯器关掉一秒。",
							"sublabel_cn": "回复 8 HP",
							"effects": [{"op": "event_heal", "amount": 8}],
							"next_page": "silence",
						},
					],
				},
				"drawer": {
					"text_cn": "你摸到一张四十五信用点的领款凭条。抽屉底的复写纸还蓝着。刚才那一下，把你的指纹压进了「全额结清」栏。",
					"options": [{"label_cn": "推回抽屉，离开泵站。", "effects": [], "next_page": "leave"}],
				},
				"poster": {
					"notice_visible": false,
					"text_cn": "你把海报翻过来。值夜班的人在背面画了一张蓄压器剖面图，型号跟你胸腔里的一样。你照着铅笔线，把承压环向外调了一格。你折起通告的蓝色复写联，塞进内袋。",
					"voices": [
						{"speakerTag": "HAND", "text_cn": "指尖留在原处。等气囊把最后一褶也撑开，再松手。"},
					],
					"options": [{"label_cn": "把图留给下个人，离开泵站。", "effects": [], "next_page": "leave"}],
				},
				"silence": {
					"text_cn": "你拨下电源。柴油泵的皮带接头拍过护罩，一下。耳后的嗡鸣停了，胸口的稳压针慢慢回到绿线。你重新接通信号，他把刚才那句话又说了一遍，连停顿的位置都一样。",
					"options": [{"label_cn": "收好通讯器，离开泵站。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "big_fish",
			"name_cn": "无人认领的加班餐",
			"name_en": "Overtime Rations",
			"acts": [1],
			"description_cn": "你在饭盒底下读到了那个夜班的工号。",
			"pages": {
				"intro": {
					"text_cn": "三只铝饭盒垂在停转的链条上。你掀起头两只的盖，修复胶已经结皮，储压囊倒还是软的。最后一只缠着铅封，饭票上写着「留给夜班」。",
					"voices": [
						{"speakerTag": "MOUTH", "text_cn": "夜班一直没来。修复胶那层皮剥掉，里面能吃。"},
					],
					"options": [
						{
							"label_cn": "挤开修复胶。",
							"sublabel_cn": "回复相当于生命上限 1/3 的 HP",
							"condition": {},
							"effects": [
								{"op": "event_heal_pct", "pct": 0.333},
							],
							"next_page": "res_banana",
						},
						{
							"label_cn": "接上备用储压囊。",
							"sublabel_cn": "最大生命 +5 / 回复 5 HP",
							"condition": {},
							"effects": [
								{"op": "event_increase_max_hp", "amount": 5, "also_heal": true},
							],
							"next_page": "res_donut",
						},
						{
							"label_cn": "拆掉第三只饭盒的铅封。",
							"sublabel_cn": "随机遗物 ×1 / 加入思想钢印「事后追责」",
							"condition": {},
							"effects": [
								{"op": "event_add_random_relic", "tier": -1},
								{"op": "event_add_curse", "card_id": "regret"},
							],
							"next_page": "res_box",
						},
					],
				},
				"res_banana": {
					"text_cn": "你用盒盖把胶刮进裂口。签收机吐出的餐券热乎乎的，比这顿饭晚了三个月。",
					"options": [{"label_cn": "把饭盒挂回去。", "effects": [], "next_page": "leave"}],
				},
				"res_donut": {
					"text_cn": "你扣好囊口，慢慢拧开阀门。压力表往右走了五小格。指针底下，旧的红线还在。",
					"options": [{"label_cn": "把饭盒挂回去。", "effects": [], "next_page": "leave"}],
				},
				"res_box": {
					"text_cn": "你把工装从油纸里剥出来。机打小票上只有一个活人的工号，现在有两个了。",
					"options": [{"label_cn": "把饭盒挂回去。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "shining_light",
			"name_cn": "弧灯校准架",
			"name_en": "Arc Calibration",
			"acts": [1],
			"description_cn": "你从护目帘的空架上望过去，绿灯还亮着。",
			"pages": {
				"intro": {
					"text_cn": "两只空夹具正在等你。你被弧灯刺得眨了一下眼，才看见护目帘卷在一个工人的手腕上。架顶的「防护就位」灯亮得很稳。",
					"voices": [
						{"speakerTag": "EYE", "text_cn": "绿灯的两根线接在了一起。手腕上那块帘子充其量能替一个人挡光。"},
					],
					"options": [
						{
							"label_cn": "把接口对准两只夹具。",
							"a15_sublabel_cn": "随机升级 2 张牌 / 失去相当于生命上限 30% 的 HP",
							"sublabel_cn": "随机升级 2 张牌 / 失去相当于生命上限 20% 的 HP",
							"condition": {"has_upgradeable": true},
							"disabled_reason_cn": "没有可升级的卡牌",
							"effects": [
								{"op": "event_upgrade_random", "count": 2},
								{"op": "event_lose_hp_pct", "pct": 0.20, "a15_pct": 0.30},
							],
							"next_page": "res_enter",
						},
						{
							"label_cn": "从弧光旁绕过去。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_enter": {
					"text_cn": "校准尺上的两根指针贴住了零位。你抽回手，护套上两道细白线渐渐变黑。",
					"options": [{"label_cn": "拉开检修架的门。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "living_wall",
			"name_cn": "指令冲床",
			"name_en": "Instruction Press",
			"acts": [1],
			"description_cn": "你在冲床下找到一份只有一个格子可盖章的工单。",
			"pages": {
				"intro": {
					"text_cn": "你擦掉操作图上的油泥。红柄剪断旧版，白柄换模，铜柄沿原来的槽口再冲一遍。工单只留了一个孔，冲错了也没有第二张。",
					"voices": [
						{"speakerTag": "HAND", "text_cn": "铜柄上有四道指印。拇指得扣在底下，别让它弹回来。"},
					],
					"options": [
						{
							"label_cn": "压下红柄，剪掉旧版。",
							"sublabel_cn": "移除 1 张牌",
							"condition": {"has_removable": true},
							"disabled_reason_cn": "没有可移除的卡牌",
							"effects": [
								{"op": "event_remove_card_choose", "count": 1},
							],
							"next_page": "res_done",
						},
						{
							"label_cn": "用白柄换一套模。",
							"sublabel_cn": "变化 1 张牌",
							"condition": {"has_removable": true},
							"disabled_reason_cn": "没有可变化的卡牌",
							"effects": [
								{"op": "event_transform_card_choose", "count": 1},
							],
							"next_page": "res_done",
						},
						{
							"label_cn": "扳动铜柄，精修原版。",
							"sublabel_cn": "升级 1 张牌",
							"condition": {"has_upgradeable": true},
							"disabled_reason_cn": "没有可升级的卡牌",
							"effects": [
								{"op": "event_upgrade_card_choose", "count": 1},
							],
							"next_page": "res_done",
						},
					],
				},
				"res_done": {
					"text_cn": "飞轮空转了两圈。你捏住工单上温热的孔沿，刚好能把它和刚才的旧纸屑分开。",
					"options": [{"label_cn": "松开飞轮。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "golden_idol",
			"name_cn": "柜台上的金章",
			"name_en": "The Paymaster's Seal",
			"acts": [1],
			"description_cn": "柜台玻璃已经碎了，你看见审批章底下还绷着一根钢索。",
			"pages": {
				"intro": {
					"text_cn": "你把碎玻璃拨到旁边。金章放在丝绒托盘正中，下面那根细钢索从柜台穿出去，一直通到门楣。柜内侧有一行炭笔字：「人走，章留。」",
					"voices": [
						{"speakerTag": "EYE", "text_cn": "托盘压低了六毫米。你抽走那点分量，门上的配重就要补回来。"},
					],
					"options": [
						{
							"label_cn": "拿起托盘上的金章。",
							"sublabel_cn": "获得遗物「审批金章」 / 触发卷闸",
							"effects": [
								{"op": "event_add_relic", "relic_id": "golden_idol"},
							],
							"next_page": "trap",
						},
						{
							"label_cn": "留着那根绷紧的钢索。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"trap": {
					"text_cn": "你刚把章攥紧，归档柜便一排接一排地向门口倾斜。最后一排还没倒。柜底留着一条缝。",
					"options": [
						{
							"label_cn": "抢在卷闸落地前冲过。",
							"sublabel_cn": "加入思想钢印「工伤记录」",
							"effects": [
								{"op": "event_add_curse", "card_id": "injury"},
							],
							"next_page": "res_escape",
						},
						{
							"label_cn": "用肩撑住倒下的柜子。",
							"sublabel_cn": "失去相当于生命上限 25% 的 HP",
							"a15_sublabel_cn": "失去相当于生命上限 35% 的 HP",
							"effects": [
								{"op": "event_lose_hp_pct", "pct": 0.25, "a15_pct": 0.35},
							],
							"next_page": "res_smash",
						},
						{
							"label_cn": "缩起骨架，钻进柜底。",
							"sublabel_cn": "最大生命 −8%",
							"a15_sublabel_cn": "最大生命 −10%",
							"effects": [
								{"op": "event_decrease_max_hp", "pct": 0.08, "a15_pct": 0.10},
							],
							"next_page": "res_hide",
						},
					],
				},
				"res_escape": {
					"text_cn": "你钻到闸外。警铃没响，护套上的读数倒是自动填好了整张事故单，连你的申辩栏也填了。",
					"options": [{"label_cn": "越过柜台。", "effects": [], "next_page": "leave"}],
				},
				"res_smash": {
					"text_cn": "铁皮在你肩上压出一道折线。你挤到门外，那枚硬邦邦的金章在掌心硌得比刚才更深。",
					"options": [{"label_cn": "越过柜台。", "effects": [], "next_page": "leave"}],
				},
				"res_hide": {
					"text_cn": "你贴着地面滑过。等你重新伸直腰，胸架只展开到原来的倒数第二道刻痕。",
					"options": [{"label_cn": "越过柜台。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "world_of_goop",
			"name_cn": "漏油的清算井",
			"name_en": "Settlement Sump",
			"acts": [1],
			"description_cn": "你俯在清算井沿，看见黑油下面有盏绿色的读卡灯。",
			"pages": {
				"intro": {
					"text_cn": "你踩住井梯下滑半步，黑油便漫过膝盖。销毁滤网还在转，下面的读卡器亮着绿灯。井沿明码标着打捞费，湿漉漉的脚印全从收费口出去。",
					"voices": [
						{"speakerTag": "NOSE", "text_cn": "那层发甜的油只浮在入口。他们怕你下去以前闻见里面的味道。"},
					],
					"options": [
						{
							"label_cn": "把手伸过转动的滤网。",
							"sublabel_cn": "获得 75 CR / 失去 11 HP",
							"effects": [
								{"op": "event_gain_gold", "amount": 75},
								{"op": "event_lose_hp", "amount": 11},
							],
							"next_page": "res_gather",
						},
						{
							"label_cn": "抓住井梯，缴费上去。",
							"a15_sublabel_cn": "支付 55 CR",
							"sublabel_cn": "支付 35 CR",
							"effects": [
								{"op": "event_lose_gold", "amount": 35, "a15_amount": 55},
							],
							"next_page": "res_leave",
						},
					],
				},
				"res_gather": {
					"text_cn": "滤齿在你腕上刻了一排整齐的缺口。到账声隔着油响起来，声音很轻，你还是听清了。",
					"options": [{"label_cn": "擦净掌心的黑油。", "effects": [], "next_page": "leave"}],
				},
				"res_leave": {
					"text_cn": "你爬上来时在收费口留下五个油指印。打印机吐出一张「作业顺利完成」的收据。",
					"options": [{"label_cn": "擦净掌心的黑油。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "mushrooms",
			"name_cn": "泄漏的培养箱",
			"name_en": "Broken Culture Cabinet",
			"acts": [1],
			"min_floor": 7,
			"description_cn": "你看见培养箱的密封圈鼓了起来，里面有东西正在换气。",
			"pages": {
				"intro": {
					"text_cn": "你把脸凑近观察窗。菌膜在玻璃内侧结了一层细汗，取液管里还剩半管清液。只要一松箱盖，隔壁回收机头顶的红灯就从半亮变成全亮。",
					"voices": [
						{"speakerTag": "EAR", "text_cn": "你把手从盖上挪开，隔壁那阵空转声也慢了下来。"},
					],
					"options": [
						{
							"label_cn": "掀开培养箱的盖子。",
							"sublabel_cn": "进入战斗 / 胜利获遗物「镇痛菌株」",
							"effects": [
								{"op": "event_start_combat", "encounter_id": "event_mushrooms", "reward_relic": "odd_mushroom"},
							],
							"next_page": "leave",
						},
						{
							"label_cn": "从细管里抽取清液。",
							"sublabel_cn": "回复相当于生命上限 25% 的 HP / 加入思想钢印「寄生负载」",
							"effects": [
								{"op": "event_heal_pct", "pct": 0.25},
								{"op": "event_add_curse", "card_id": "parasite"},
							],
							"next_page": "res_eat",
						},
					],
				},
				"res_eat": {
					"text_cn": "凉意顺着你的伤口往里走。接口合拢后，一根比缝线还细的白丝轻轻扯了扯管壁。",
					"options": [{"label_cn": "扣好取液口。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "scrap_ooze",
			"name_cn": "回收滚筒",
			"name_en": "Salvage Drum",
			"acts": [1],
			"description_cn": "你得等那道缺口回来，才能碰到滚筒里的东西。",
			"pages": {
				"intro": {
					"text_cn": "你每数到五，滚筒上那道缺口就转到眼前一次。隔离开关被拆走抵债了，柜门上还夹着当票。里面有件工具，比旁的废铁慢半拍落下。",
					"options": [
						{
							"label_cn": "等缺口转过来，伸手。",
							"sublabel_cn": "本次失去 {hp} HP / {chance}% 概率获得随机遗物",
							"effects": [
								{"op": "event_custom", "handler": "scrap_ooze_reach", "params": {"base_dmg": 3, "a15_base_dmg": 5, "base_chance": 25, "step_chance": 10}},
							],
							"next_page": "intro",
						},
						{
							"label_cn": "让缺口再转一圈，走开。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_success": {
					"text_cn": "你把东西捞出来了。滚筒带走半截袖口，仍按原来的拍子在空铁皮上敲。",
					"voices": [
						{"speakerTag": "HAND", "text_cn": "先数手指。工具可以等一等。"},
					],
					"options": [{"label_cn": "离开滚筒。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "dead_adventurer",
			"name_cn": "最后一班检修工",
			"name_en": "Last Maintenance Shift",
			"acts": [1],
			"min_floor": 7,
			"description_cn": "你跟着滴答声，在回程梯下找到了那个没下班的人。",
			"pages": {
				"intro": {
					"text_cn": "地上的检修工已经凉透，腰间的打卡钟还在替他算夜班。你看见工资夹、帆布工具袋，还有第三个瘪口袋。长廊那头的巡检机每转一次弯，响一次铃。",
					"options": [
						{
							"label_cn": "翻一只还没翻过的口袋。",
							"sublabel_cn": "本次遇精英概率 {chance}% / 可能找到 {gold} CR、随机遗物或空袋",
							"effects": [
								{"op": "event_custom", "handler": "dead_adventurer_search", "params": {"base_fight_chance": 25, "a15_base_fight_chance": 35, "step_chance": 25, "gold": 30, "encounter_pool": ["event_dead_adventurer_lagavulin", "event_dead_adventurer_nob", "event_dead_adventurer_sentries"]}},
							],
							"next_page": "intro",
						},
						{
							"label_cn": "绕过他，把口袋留下。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_looted": {
					"text_cn": "你替他按停打卡钟。最后一格工资跳了出来，够不上一个整点。那截工时会算给谁，表上没写。",
					"voices": [
						{"speakerTag": "EAR", "text_cn": "现在才能听清。他右袖底下还压着一只钟，是另一个人的。"},
					],
					"options": [{"label_cn": "拉上他的工装领口。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "sssserpent",
			"name_cn": "预支窗口",
			"name_en": "Advance Pay",
			"acts": [1],
			"description_cn": "你看见「即时到账」在窗口上方一遍遍亮起。",
			"pages": {
				"intro": {
					"text_cn": "窗口把预支合同送到你的指尖。你翻到背面，借款栏是触屏，撤回键是印在玻璃上的油墨。擦得最亮的偏偏是那一块。",
					"voices": [
						{"speakerTag": "TONGUE", "text_cn": "这里管借款叫「提前领用」。只要不出现一个借字，利息也就不必写在同一页。"},
					],
					"options": [
						{
							"label_cn": "在领用栏按指印。",
							"a15_sublabel_cn": "获得 150 CR / 加入思想钢印「反复核验」",
							"sublabel_cn": "获得 175 CR / 加入思想钢印「反复核验」",
							"effects": [
								{"op": "event_gain_gold", "amount": 175, "a15_amount": 150},
								{"op": "event_add_curse", "card_id": "doubt"},
							],
							"next_page": "res_agree",
						},
						{
							"label_cn": "把合同推回窗口。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_agree": {
					"text_cn": "你收到预支款。终端请你证明领款的人就是你。证明完毕，它又问了一遍。",
					"options": [{"label_cn": "从窗口退开。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "the_cleric",
			"name_cn": "棚下的修理员",
			"name_en": "The Street Technician",
			"acts": [1],
			"required_gold": 35,
			"description_cn": "你在雨棚的收费牌背面看见一份追缴单。",
			"pages": {
				"intro": {
					"text_cn": "修理员在你跟前铺开干净的白布。修补壳体一边，销掉旧指令另一边，两栏不同价。风吹得牌子翻过去，你才看见他把价钱写在追缴单背面。",
					"voices": [
						{"speakerTag": "NOSE", "text_cn": "他用的松香是真的，贵的那种。能省的地方只剩下那张纸了。"},
					],
					"options": [
						{
							"label_cn": "请他替你封住漏口。",
							"sublabel_cn": "支付 35 CR / 回复相当于生命上限 25% 的 HP",
							"condition": {"min_gold": 35},
							"disabled_reason_cn": "信用点不足（需要 35）",
							"effects": [
								{"op": "event_lose_gold", "amount": 35},
								{"op": "event_heal_pct", "pct": 0.25},
							],
							"next_page": "res_heal",
						},
						{
							"label_cn": "把待删的指令交给他。",
							"sublabel_cn": "支付 50 CR / 移除 1 张牌",
							"a15_sublabel_cn": "支付 75 CR / 移除 1 张牌",
							"condition": {"min_gold": 50, "a15_min_gold": 75, "has_removable": true},
							"disabled_reason_cn": "信用点不足或无可移除卡牌",
							"effects": [
								{"op": "event_lose_gold", "amount": 50, "a15_amount": 75},
								{"op": "event_remove_card_choose", "count": 1},
							],
							"next_page": "res_purify",
						},
						{
							"label_cn": "替他按一下棚布，走开。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_heal": {
					"text_cn": "你试着抬起胳臂，接头没再滴。他在保单上写了自己的名字，地址一栏只写了「棚下」。",
					"options": [{"label_cn": "掀开棚布出去。", "effects": [], "next_page": "leave"}],
				},
				"res_purify": {
					"text_cn": "火头沿着复写纸的蓝边走了一圈。你等到压在最底下的那张也卷起来，才把收据收好。",
					"options": [{"label_cn": "掀开棚布出去。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "wing_statue",
			"name_cn": "退役的航标",
			"name_en": "Retired Beacon",
			"acts": [1],
			"description_cn": "你站在退役航标前，看着它给一条已经断掉的路报平安。",
			"pages": {
				"intro": {
					"text_cn": "航标的播音筒对着断墙，仍报「疏散通道畅通」。你能从裂槽里拔出用过的存储片。底座更结实，里面装着当年一直没有动用的疏散款。",
					"voices": [
						{"speakerTag": "FOOT", "text_cn": "听到第三遍就走。这东西宁肯把路说通，也不肯替你迈一步。"},
					],
					"options": [
						{
							"label_cn": "沿裂槽抽出存储片。",
							"sublabel_cn": "失去 7 HP / 移除 1 张牌",
							"condition": {"has_removable": true},
							"disabled_reason_cn": "没有可移除的卡牌",
							"effects": [
								{"op": "event_lose_hp", "amount": 7},
								{"op": "event_remove_card_choose", "count": 1},
							],
							"next_page": "res_pray",
						},
						{
							"label_cn": "劈开存放拨款的底座。",
							"sublabel_cn": "获得 65 CR / 需牌面伤害至少 10 的攻击牌",
							"condition": {"min_attack_damage": 10},
							"disabled_reason_cn": "需要一张伤害 >= 10 的卡牌",
							"effects": [
								{"op": "event_gain_gold", "amount": 65},
							],
							"next_page": "res_destroy",
						},
						{
							"label_cn": "让航标继续报路。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_pray": {
					"text_cn": "你把一条旧指令送进销毁槽。金属断茬在手腕上划出细线，正好和路图上那段断线一样长。",
					"options": [{"label_cn": "走下航标台。", "effects": [], "next_page": "leave"}],
				},
				"res_destroy": {
					"text_cn": "你撬起半块基座，底下那笔钱还挂在一个早该注销的账户上。航标报完坐标，就没了电。",
					"options": [{"label_cn": "走下航标台。", "effects": [], "next_page": "leave"}],
				},
			},
		},
	]


# ==============================================================================
# 第二幕 · 直立塔身中层
# ==============================================================================
static func _get_act2_events() -> Array:
	return [
		{
			"id": "council_of_ghosts",
			"name_cn": "缺席的表决席",
			"name_en": "Vacant Council Seats",
			"acts": [2],
			"description_cn": "你推开会议室，桌边的签字机正在替一排空椅子举手。",
			"pages": {
				"intro": {
					"text_cn": "你推开隔音门。桌边十二台代签机全举着手，议程就剩你的同意书。试验叫「短时脱离接触面」，合同要你先腾出一半机体容量。给你留的椅子比别的窄一半。",
					"voices": [
						{"speakerTag": "TONGUE", "text_cn": "纪要已经印好了「一致通过」。你还可以决定用哪只手签字。"},
					],
					"options": [
						{
							"label_cn": "签署相位试验的同意书。",
							"a15_sublabel_cn": "最大生命 −50% / 获得 3 张「相位遮断」",
							"sublabel_cn": "最大生命 −50% / 获得 5 张「相位遮断」",
							"effects": [
								{"op": "event_decrease_max_hp", "pct": 0.50},
								{"op": "event_add_card", "card_id": "apparition", "count": 5, "a15_count": 3},
							],
							"next_page": "res_accept",
						},
						{
							"label_cn": "把自己的那把椅子留空。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_accept": {
					"text_cn": "你摸上桌面，指尖穿了过去。墙边的打印头挨个落下，十二份签名连墨团的位置都相同。",
					"options": [{"label_cn": "把椅子推回桌底。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "vampires",
			"name_cn": "闭路输液站",
			"name_en": "Closed-Loop Clinic",
			"acts": [2],
			"description_cn": "你看见一排工装袖口都剪了两个口子，一进，一出。",
			"pages": {
				"intro": {
					"text_cn": "你走进输液帘，几个维修工同时抬头。他们前臂都接着回流管，旧击发座则整齐地码在台上。领工用卷尺量过你的主罐，又把尺头搭在一只安瓿上。",
					"voices": [
						{"speakerTag": "HAND", "text_cn": "管子要走在肘弯里面。外头那排钩子，全是给上一次装反的人挂袖子的。"},
					],
					"options": [
						{
							"label_cn": "让班组切开主罐改管。",
							"sublabel_cn": "最大生命 −30% / 移除全部基础攻击牌 / 获得 5 张「代偿输液」",
							"effects": [
								{"op": "event_decrease_max_hp", "pct": 0.30},
								{"op": "event_custom", "handler": "replace_strikes_with_bites", "params": {"count": 5}},
							],
							"next_page": "res_accept",
						},
						{
							"label_cn": "用补液安瓿给回路供液。",
							"sublabel_cn": "交出「补液安瓿」 / 移除全部基础攻击牌 / 获得 5 张「代偿输液」",
							"condition": {"has_relic": "blood_vial"},
							"disabled_reason_cn": "需要遗物：补液安瓿",
							"effects": [
								{"op": "event_remove_relic", "relic_id": "blood_vial"},
								{"op": "event_custom", "handler": "replace_strikes_with_bites", "params": {"count": 5}},
							],
							"next_page": "res_vial",
						},
						{
							"label_cn": "把袖口拉好，退出帘子。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_accept": {
					"text_cn": "你听着切口一路变窄的声音。接上回流管以后，工人把割下来的那截罐壁卷成一只接油的小碗。",
					"options": [{"label_cn": "拉开输液帘。", "effects": [], "next_page": "leave"}],
				},
				"res_vial": {
					"text_cn": "你把安瓿递过去。它恰好填满两只管箍之间的空档，卷尺上的那道粉笔印从你身上擦掉了。",
					"options": [{"label_cn": "拉开输液帘。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "ancient_writing",
			"name_cn": "红色时代的校样",
			"name_en": "Red-Era Proof Sheets",
			"acts": [2],
			"description_cn": "你在红色时代的校样边上辨出了四种不同的笔迹。",
			"pages": {
				"intro": {
					"text_cn": "你用指腹托起发脆的纸角。红色时代的校样把工序印在正中，四边留给工人纠错。有一条被画掉了七次。基础攻防那页则密得连装订线都写进去了。",
					"voices": [
						{"speakerTag": "EYE", "text_cn": "那七道删除线出自七只手。最后一个人拿的是钉子，纸背凸起来了。"},
					],
					"options": [
						{
							"label_cn": "照着删除线简化一道工序。",
							"sublabel_cn": "移除 1 张牌",
							"condition": {"has_removable": true},
							"disabled_reason_cn": "没有可移除的卡牌",
							"effects": [
								{"op": "event_remove_card_choose", "count": 1},
							],
							"next_page": "res_elegance",
						},
						{
							"label_cn": "把基础工序的批注抄全。",
							"sublabel_cn": "升级全部基础攻击牌与基础防御牌",
							"effects": [
								{"op": "event_custom", "handler": "upgrade_all_strikes_defends", "params": {}},
							],
							"next_page": "res_simplicity",
						},
					],
				},
				"res_elegance": {
					"text_cn": "你在旧指令上横着划了一道。合上册子以前，你把笔塞回原来卷起的那个纸角。",
					"options": [{"label_cn": "把校样摊平。", "effects": [], "next_page": "leave"}],
				},
				"res_simplicity": {
					"text_cn": "你把两套工序从头校正了一遍。最后一条批注挤在指印里，很小，偏偏是改错别字的。",
					"options": [{"label_cn": "把校样摊平。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "augmenter",
			"name_cn": "没有编号的试验台",
			"name_en": "Unnumbered Test Bench",
			"acts": [2],
			"description_cn": "你找到了试验台的铭牌，编号那一格是空的。",
			"pages": {
				"intro": {
					"text_cn": "三份协议用同一只镇纸压着。你问研究员桌子是哪一号，她把表格转向你，指指受试者编号那一格。试剂、换装、预载，都在你签过那一栏以后。",
					"voices": [
						{"speakerTag": "EAR", "text_cn": "你问台号时她停了一下。说你的资料会保密时，一下也没停。"},
					],
					"options": [
						{
							"label_cn": "领走带刻度的试剂。",
							"sublabel_cn": "获得无色牌「工坊试剂」",
							"effects": [
								{"op": "event_add_card", "card_id": "jax", "count": 1},
							],
							"next_page": "res_jax",
						},
						{
							"label_cn": "把两份指令送进试验槽。",
							"sublabel_cn": "变化 2 张牌",
							"condition": {"min_removable": 2},
							"disabled_reason_cn": "需要至少 2 张可变化的卡牌",
							"effects": [
								{"op": "event_transform_card_choose", "count": 2},
							],
							"next_page": "res_transform",
						},
						{
							"label_cn": "让她接上启动预载器。",
							"sublabel_cn": "获得遗物「临时增压管」",
							"effects": [
								{"op": "event_add_relic", "relic_id": "mutagenic_strength"},
							],
							"next_page": "res_mutagen",
						},
					],
				},
				"res_jax": {
					"text_cn": "你把试剂扣进注射座。玻璃上的剂量线一点也不含糊，承担责任的签名倒写得像一道水印。",
					"options": [{"label_cn": "解开试验台的腕带。", "effects": [], "next_page": "leave"}],
				},
				"res_transform": {
					"text_cn": "两张新版从你手下滑出来。研究员把旧版放进「已获同意」的抽屉，没有再看你的脸。",
					"options": [{"label_cn": "解开试验台的腕带。", "effects": [], "next_page": "leave"}],
				},
				"res_mutagen": {
					"text_cn": "接线夹贴住你胸口，针头已经在计量管里走了一小格。下一次开机，它会比你先醒。",
					"options": [{"label_cn": "解开试验台的腕带。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "cursed_tome",
			"name_cn": "封存的追收账册",
			"name_en": "Sealed Ledgers",
			"acts": [2],
			"description_cn": "你从保险柜里抽出一本「已清」账册，书脊比柜门还暖。",
			"pages": {
				"intro": {
					"text_cn": "你把账册嵌进阅档座。「账目已清」四个字镀了锡，摸上去不平。机器接通你的腕口，亮出一行细字：「借阅电耗由读者承担。」",
					"options": [
						{
							"label_cn": "启动阅档座。",
							"sublabel_cn": "进入账册",
							"effects": [],
							"next_page": "read_1",
						},
						{
							"label_cn": "把账册推回保险柜。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"read_1": {
					"text_cn": "你翻到第一张预算。拦截阵列维护款，已拨。机组保养费，已付。印泥厚得发亮，遮住了领款人的最后一个字。",
					"options": [
						{
							"label_cn": "挑起第一张复写纸。",
							"sublabel_cn": "失去 1 HP",
							"effects": [
								{"op": "event_lose_hp", "amount": 1},
							],
							"next_page": "read_2",
						},
					],
				},
				"read_2": {
					"text_cn": "你摸到第二页凸起的字迹。十二名维护员，全勤。把这页举到灯前，你能隔着完全空白的实付栏看见自己的指纹。",
					"voices": [
						{"speakerTag": "EYE", "text_cn": "数字从上页压了下来。这里只有一道印，没有一滴墨。"},
					],
					"options": [
						{
							"label_cn": "翻到工人留的附页。",
							"sublabel_cn": "失去 2 HP",
							"effects": [
								{"op": "event_lose_hp", "amount": 2},
							],
							"next_page": "read_3",
						},
					],
				},
				"read_3": {
					"text_cn": "你抚平夹在订书钉里的传单。「共工」印在落款处，油墨还蹭手。背面排着轮班名单，每个名字后头都扣了同一笔维护费。",
					"options": [
						{
							"label_cn": "翻开最后一页。",
							"sublabel_cn": "失去 3 HP",
							"effects": [
								{"op": "event_lose_hp", "amount": 3},
							],
							"next_page": "final_choice",
						},
					],
				},
				"final_choice": {
					"text_cn": "你捏住一排被割断的纸纤维。最后一页让人整张取走了。下面三本薄支册仍扣在锁里，阅档座等你同意追加电耗。",
					"options": [
						{
							"label_cn": "接通锁扣，取一本支册。",
							"a15_sublabel_cn": "失去 15 HP / 随机获得「追收账簿」「班组手册」或「夜班增刊」",
							"sublabel_cn": "失去 10 HP / 随机获得「追收账簿」「班组手册」或「夜班增刊」",
							"effects": [
								{"op": "event_lose_hp", "amount": 10, "a15_amount": 15},
								{"op": "event_custom", "handler": "cursed_tome_random_book", "params": {"pool": ["necronomicon", "enchiridion", "nilrys_codex"]}},
							],
							"next_page": "res_take",
						},
						{
							"label_cn": "按退卷键。",
							"sublabel_cn": "失去 3 HP",
							"effects": [
								{"op": "event_lose_hp", "amount": 3},
							],
							"next_page": "res_stop",
						},
					],
				},
				"res_take": {
					"text_cn": "锁舌松开，你弯了弯发麻的手指。支册书脊上缝着一小块布，比任何一张公章都耐看，上面只有一个工号。",
					"options": [{"label_cn": "合上阅档座的盖子。", "effects": [], "next_page": "leave"}],
				},
				"res_stop": {
					"text_cn": "卷轴把空白的一页重新收进去。你等到腕口的扣费灯灭，才拔出插头。",
					"options": [{"label_cn": "合上阅档座的盖子。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "forgotten_altar",
			"name_cn": "抵押品清算处",
			"name_en": "Collateral Desk",
			"acts": [2],
			"description_cn": "你在清算窗前看见三种办理手续，盖章器的杆已经被锯短两次。",
			"pages": {
				"intro": {
					"text_cn": "你把脸移到玻璃没裂的一角。旧章可以换发，储槽可以扩容，强制注销则得自己动手。最后一栏下面摆着一把铁锤，锤柄用链子拴在柜台上。",
					"voices": [
						{"speakerTag": "TONGUE", "text_cn": "请注意「自愿让渡」四个字。把它念得足够慢，就能听见拴铁锤的链子响。"},
					],
					"options": [
						{
							"label_cn": "递交审批金章。",
							"sublabel_cn": "用「审批金章」换取遗物「补偿金章」",
							"condition": {"has_relic": "golden_idol"},
							"disabled_reason_cn": "需要遗物：审批金章",
							"effects": [
								{"op": "event_add_relic", "relic_id": "bloody_idol"},
							],
							"next_page": "res_idol",
						},
						{
							"label_cn": "签下储槽扩容协议。",
							"a15_sublabel_cn": "最大生命 +5 / 失去相当于新上限 35% 的 HP",
							"sublabel_cn": "最大生命 +5 / 失去相当于新上限 25% 的 HP",
							"effects": [
								{"op": "event_increase_max_hp", "amount": 5, "also_heal": false},
								{"op": "event_lose_hp_pct", "pct": 0.25, "a15_pct": 0.35},
							],
							"next_page": "res_blood",
						},
						{
							"label_cn": "拿起铁锤，砸掉盖章器。",
							"sublabel_cn": "加入思想钢印「老化渗漏」",
							"effects": [
								{"op": "event_add_curse", "card_id": "decay"},
							],
							"next_page": "res_smash",
						},
					],
				},
				"res_idol": {
					"text_cn": "你把两枚章在掌心里掂了个先后。新章轻一点，旧章落进柜底，一点回声也没有。",
					"options": [{"label_cn": "退出清算窗口。", "effects": [], "next_page": "leave"}],
				},
				"res_blood": {
					"text_cn": "焊条在你壳上走了一圈。新储槽宽了，没焊匀的那道缝正往外渗。费用一栏倒算到了小数点后两位。",
					"options": [{"label_cn": "退出清算窗口。", "effects": [], "next_page": "leave"}],
				},
				"res_smash": {
					"text_cn": "你抽回铁锤，碎屑撒进轨道。完好的最后一枚字模还在回单上敲了一下，是你的编号。",
					"options": [{"label_cn": "退出清算窗口。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "the_library",
			"name_cn": "工程借阅室",
			"name_en": "Technical Lending Library",
			"acts": [2],
			"description_cn": "你一推门就闻到了纸粉和洗过很多次的旧毯子。",
			"pages": {
				"intro": {
					"text_cn": "你从满架工程教材前走过。每本书都用细钢丝拴着，窗下那条夜班毯却谁都可以拿去。有人拿它包过热水杯，蓝格子里留下一个浅褐色的圆。",
					"voices": [
						{"speakerTag": "HEAD", "text_cn": "毯子也读完了这间屋子里所有的书。它至今只记得那个杯子。"},
					],
					"options": [
						{
							"label_cn": "坐到借阅机前选一份指令。",
							"sublabel_cn": "从 20 张机型牌中选 1 张",
							"effects": [
								{"op": "event_custom", "handler": "library_draft_20", "params": {"choices": 20}},
							],
							"next_page": "res_read",
						},
						{
							"label_cn": "闩好门，在窗下睡一会儿。",
							"sublabel_cn": "回复相当于生命上限 33% 的 HP",
							"a15_sublabel_cn": "回复相当于生命上限 20% 的 HP",
							"effects": [
								{"op": "event_heal_pct", "pct": 0.33, "a15_pct": 0.20},
							],
							"next_page": "res_sleep",
						},
					],
				},
				"res_read": {
					"text_cn": "你把选中的工序抄进指令栈。书脊落回架上的凹槽，严丝合缝，同一处已经磨了许多年。",
					"options": [{"label_cn": "替后面的人闩上窗。", "effects": [], "next_page": "leave"}],
				},
				"res_sleep": {
					"text_cn": "你睁眼时交班钟正在报点。毯子滑到地上了，你拾起来，重新把那个杯印叠在里面。",
					"options": [{"label_cn": "替后面的人闩上窗。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "the_mausoleum",
			"name_cn": "封条上的姓名",
			"name_en": "Name on the Seal",
			"acts": [2],
			"description_cn": "你在「已通知」的小格下面摸到一条未撕的投递回执。",
			"pages": {
				"intro": {
					"text_cn": "你把灰从工具柜的铭牌上拂开。「家属已获通知」的章每扇柜门都有，回执却全钉在原处。撬痕最深的那只锁，挂在一个用铅笔写的姓名底下。",
					"voices": [
						{"speakerTag": "EAR", "text_cn": "挨着门听。里面是一把扳手碰着一把扳手，没人来收很久了。"},
					],
					"options": [
						{
							"label_cn": "撬开写着姓名的柜门。",
							"a15_sublabel_cn": "随机遗物 ×1 / 加入思想钢印「开机自检」",
							"sublabel_cn": "随机遗物 ×1 / 50% 概率加入思想钢印「开机自检」",
							"effects": [
								{"op": "event_add_random_relic", "tier": -1},
								{"op": "event_custom", "handler": "chance_add_curse", "params": {"card_id": "writhe", "chance": 50, "a15_chance": 100}},
							],
							"next_page": "res_open",
						},
						{
							"label_cn": "把回执留在钉子上。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_open": {
					"text_cn": "你把柜里的工具拿在手上。柜顶有台小打印机，正含着半张回执缓缓往外送，收件人那一行刚换成你的号。",
					"options": [{"label_cn": "按平柜上的封条。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "the_nest",
			"name_cn": "入会登记处",
			"name_en": "Membership Desk",
			"acts": [2],
			"description_cn": "你排在门口，看见新成员全用袖口遮着同一处伤。",
			"pages": {
				"intro": {
					"text_cn": "你越过队尾，看见人们轮流把手腕搁上桌沿。登记员每刻下一个新号码，就把刀交给受刻的人。桌角那张账卡没拴绳，旁边放着一碟脏棉花。",
					"voices": [
						{"speakerTag": "HAND", "text_cn": "看他递刀的姿势。刀刃朝外，省得下一位再转手。"},
					],
					"options": [
						{
							"label_cn": "趁他低头，刷走账卡余额。",
							"sublabel_cn": "获得 99 CR",
							"a15_sublabel_cn": "获得 50 CR",
							"effects": [
								{"op": "event_gain_gold", "amount": 99, "a15_amount": 50},
							],
							"next_page": "res_gold",
						},
						{
							"label_cn": "伸出手腕，接过刺针。",
							"sublabel_cn": "失去 6 HP / 获得无色牌「自适应刺针」",
							"effects": [
								{"op": "event_lose_hp", "amount": 6},
								{"op": "event_add_card", "card_id": "ritual_dagger", "count": 1},
							],
							"next_page": "res_dagger",
						},
					],
				},
				"res_gold": {
					"text_cn": "你把账卡推回那碟棉花旁。有人从你腾出的空位挤上前去，他甚至来不及看看自己要排的是什么队。",
					"options": [{"label_cn": "走出登记队列。", "effects": [], "next_page": "leave"}],
				},
				"res_dagger": {
					"text_cn": "刀尖离开你的腕口时还带着热。登记员把刀柄转过来，你看见上一个人的号码倒印在棉布上。",
					"options": [{"label_cn": "走出登记队列。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "masked_bandits",
			"name_cn": "红面罩收费站",
			"name_en": "Red Visor Toll",
			"acts": [2],
			"description_cn": "你停在收费杆前，杆上的电缆连插头都没有。",
			"pages": {
				"intro": {
					"text_cn": "红面罩递给你一台收款器，金额栏已经填好，是你账户上的全部余额。两个人堵在杆后。杆上那根电源线垂在半空，插头末端露出两股铜丝。",
					"voices": [
						{"speakerTag": "FOOT", "text_cn": "你跨得过杆。跨过去以后的三个人，得另算。"},
					],
					"options": [
						{
							"label_cn": "刷清账户，让他们抬杆。",
							"sublabel_cn": "失去全部 CR",
							"effects": [
								{"op": "event_lose_gold", "all": true},
							],
							"next_page": "res_pay",
						},
						{
							"label_cn": "站稳，迎战三名收费员。",
							"sublabel_cn": "进入战斗 / 胜利获「戒严面罩」与 30 CR",
							"effects": [
								{"op": "event_start_combat", "encounter_id": "event_masked_bandits", "reward_relic": "red_mask", "reward_gold": 30},
							],
							"next_page": "leave",
						},
					],
				},
				"res_pay": {
					"text_cn": "你盯着回执上的零。两个人把杆往上抬了抬，只抬到你必须低头的高度。",
					"options": [{"label_cn": "钻过收费杆。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "the_colosseum",
			"name_cn": "公开验收场",
			"name_en": "Public Acceptance Test",
			"acts": [2],
			"min_floor": 24,
			"description_cn": "你刚踩上地板，隔离栏就从背后落了下来。",
			"pages": {
				"intro": {
					"text_cn": "你鞋底的油从地板上蹭出两道灰印。厢座里的承销人隔着玻璃下注，扩音器报的是你的耐久编号，对面两名押送员正把手套的搭扣系紧。",
					"voices": [
						{"speakerTag": "EYE", "text_cn": "他们可以看见每一滴油。厢座玻璃只朝台上那面擦过。"},
					],
					"options": [
						{
							"label_cn": "接下首轮验收。",
							"sublabel_cn": "与劳务押送员战斗",
							"effects": [
								{"op": "event_start_combat", "encounter_id": "event_colosseum_slavers", "post_page": "after_first"},
							],
							"next_page": "after_first",
						},
					],
				},
				"after_first": {
					"text_cn": "第一张损伤记录还挂在你手边，厢座已经有人敲玻璃催下一场。维修门留着一条刚够你挤过去的缝。",
					"options": [
						{
							"label_cn": "从维修门退场。",
							"effects": [],
							"next_page": "leave",
						},
						{
							"label_cn": "回到台中央，等下一组。",
							"sublabel_cn": "进入战斗 / 胜利获稀有遗物、罕见遗物各 1 件与 100 CR",
							"effects": [
								{"op": "event_custom", "handler": "colosseum_nobs", "params": {"encounter_id": "event_colosseum_nobs", "reward_gold": 100}},
							],
							"next_page": "leave",
						},
					],
				},
			},
		},
		{
			"id": "old_beggar",
			"name_cn": "失业的制版员",
			"name_en": "The Unpaid Typesetter",
			"acts": [2],
			"required_gold": 75,
			"description_cn": "你认出他指腹上的浅沟，那是常年用刮刀留下的。",
			"pages": {
				"intro": {
					"text_cn": "他把折凳翻过来给你看，凳底就是一台小制版机。以前他替财阀刮掉印错的命令。如今连砂纸也得赊。你能看清他用过的最后一块砂纸，已经透出了布纹。",
					"voices": [
						{"speakerTag": "HAND", "text_cn": "那双手还记得该朝什么方向刮。上了年纪也没换过手。"},
					],
					"options": [
						{
							"label_cn": "替他付材料钱，请他刮掉一条。",
							"sublabel_cn": "支付 75 CR / 移除 1 张牌",
							"condition": {"min_gold": 75, "has_removable": true},
							"disabled_reason_cn": "需要至少 75 信用点",
							"effects": [
								{"op": "event_lose_gold", "amount": 75},
								{"op": "event_remove_card_choose", "count": 1},
							],
							"next_page": "res_give",
						},
						{
							"label_cn": "让他把折凳放平。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_give": {
					"text_cn": "你指给他看要刮哪一行。他说不用再指，换后一张砂纸，只刮了三下。那张收款条他叠了四折。",
					"options": [{"label_cn": "把折凳让回给他。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "knowing_skull",
			"name_cn": "自助答询机",
			"name_en": "Help Desk",
			"acts": [2],
			"required_hp_pct": 0.16,
			"description_cn": "你按亮答询机，屏幕的四个按键里有一个写着「出口」。",
			"pages": {
				"intro": {
					"text_cn": "你把腕口放进答询机的金属圈。每办一次相同的业务，接触片就再贴紧一格。机器上只有一个真正的门钮，它也接了电表。",
					"voices": [
						{"speakerTag": "TONGUE", "text_cn": "屏幕写着「首次咨询优惠」。你得再问一次，才知道优惠的到底是哪一次。"},
					],
					"options": [
						{
							"label_cn": "按下针剂的出货钮。",
							"sublabel_cn": "获得 1 支随机针剂 / 本次失去 {hp} HP",
							"condition": {"min_hp": 7},
							"disabled_reason_cn": "生命值不足",
							"effects": [
								{"op": "event_custom", "handler": "knowing_skull_ask", "params": {"kind": "potion", "base_cost": 6}},
							],
							"next_page": "intro",
						},
						{
							"label_cn": "按下支款钮。",
							"sublabel_cn": "获得 {gold} CR / 本次失去 {hp} HP",
							"condition": {"min_hp": 7},
							"disabled_reason_cn": "生命值不足",
							"effects": [
								{"op": "event_custom", "handler": "knowing_skull_ask", "params": {"kind": "gold", "amount": 90, "base_cost": 6}},
							],
							"next_page": "intro",
						},
						{
							"label_cn": "让机器打印通用指令。",
							"sublabel_cn": "获得 1 张随机无色牌 / 本次失去 {hp} HP",
							"condition": {"min_hp": 7},
							"disabled_reason_cn": "生命值不足",
							"effects": [
								{"op": "event_custom", "handler": "knowing_skull_ask", "params": {"kind": "colorless", "base_cost": 6}},
							],
							"next_page": "intro",
						},
						{
							"label_cn": "握住带电的门钮。",
							"sublabel_cn": "失去 6 HP / 离开",
							"effects": [
								{"op": "event_lose_hp", "amount": 6},
							],
							"next_page": "leave",
						},
					],
				},
			},
		},
		{
			"id": "pleading_vagrant",
			"name_cn": "失物摊上的工牌",
			"name_en": "The Lost Property Stall",
			"acts": [2],
			"description_cn": "你听见摊主把一枚断裂的工牌称作他的工资。",
			"pages": {
				"intro": {
					"text_cn": "摊主把工牌的两半拼在你掌心。「拆厂的时候，说这个能抵工资。」他从摊布底下另取出一件遗物，一只手递给你，一只手仍握着那两半薄铝。",
					"voices": [
						{"speakerTag": "NOSE", "text_cn": "铝片上的油钱都洗掉了。摊布下面那件东西，他一直用手捂着。"},
					],
					"options": [
						{
							"label_cn": "照他的价钱买下遗物。",
							"sublabel_cn": "支付 85 CR / 随机遗物 ×1",
							"condition": {"min_gold": 85},
							"disabled_reason_cn": "需要至少 85 信用点",
							"effects": [
								{"op": "event_lose_gold", "amount": 85},
								{"op": "event_add_random_relic", "tier": -1},
							],
							"next_page": "res_buy",
						},
						{
							"label_cn": "趁他拼工牌时拿走遗物。",
							"sublabel_cn": "随机遗物 ×1 / 加入思想钢印「隐瞒事故」",
							"effects": [
								{"op": "event_add_random_relic", "tier": -1},
								{"op": "event_add_curse", "card_id": "shame"},
							],
							"next_page": "res_rob",
						},
						{
							"label_cn": "让他把东西收回摊布里。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_buy": {
					"text_cn": "到账提示响了，他又看了一遍数字。你接过遗物，桌上那两半工牌严严实实地合在了一起。",
					"options": [{"label_cn": "把摊布一角压好。", "effects": [], "next_page": "leave"}],
				},
				"res_rob": {
					"text_cn": "你攥着那件东西退后。他既没喊也没追，只对着光把你背上的编号一位一位念了出来。",
					"options": [{"label_cn": "把摊布一角压好。", "effects": [], "next_page": "leave"}],
				},
			},
		},
	]


# ==============================================================================
# 第三幕 · 塔身高层
# ==============================================================================
static func _get_act3_events() -> Array:
	return [
		{
			"id": "falling",
			"name_cn": "悬空的楼梯",
			"name_en": "Sheared Stairwell",
			"acts": [3],
			"description_cn": "你才把重量移到前脚，整段钢梯便跟着你往下沉。",
			"pages": {
				"intro": {
					"text_cn": "你脚下的梯梁沿着旧焊缝裂开。减震器能抱住横档，供能线够得着护栏，攻击挂架伸出去也能卡进格栅。井底很深，掉下一枚螺帽，你还没听见它落地。",
					"voices": [
						{"speakerTag": "FOOT", "text_cn": "别等那枚螺帽。等你听清，就来不及蹬这一下了。"},
					],
					"options": [
						{
							"label_cn": "用减震器扣住横档。",
							"sublabel_cn": "失去 1 张随机技能牌",
							"effects": [
								{"op": "event_custom", "handler": "falling_lose_card", "params": {"card_type": STS.CardType.SKILL}},
							],
							"next_page": "res_land",
						},
						{
							"label_cn": "甩出供能线勾住护栏。",
							"sublabel_cn": "失去 1 张随机能力牌",
							"effects": [
								{"op": "event_custom", "handler": "falling_lose_card", "params": {"card_type": STS.CardType.POWER}},
							],
							"next_page": "res_channel",
						},
						{
							"label_cn": "把攻击挂架楔进格栅。",
							"sublabel_cn": "失去 1 张随机攻击牌",
							"effects": [
								{"op": "event_custom", "handler": "falling_lose_card", "params": {"card_type": STS.CardType.ATTACK}},
							],
							"next_page": "res_strike",
						},
					],
				},
				"res_land": {
					"text_cn": "你挂在横档上晃了两下。减震器夹口绷得笔直，一枚技能载片从断线那头翻着面落下去。",
					"options": [{"label_cn": "翻过断梯。", "effects": [], "next_page": "leave"}],
				},
				"res_channel": {
					"text_cn": "供能线绕住栏杆时在你腕上烫了一圈。拉回来的线头很轻，存着那份能力指令的插座还挂在对面。",
					"options": [{"label_cn": "翻过断梯。", "effects": [], "next_page": "leave"}],
				},
				"res_strike": {
					"text_cn": "你把肩膀拔出来，挂架留在格栅里。你认得那块缺口，原先只要轻轻一动，它就会替你击发。",
					"options": [{"label_cn": "翻过断梯。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "mind_bloom",
			"name_cn": "全权授权书",
			"name_en": "Blanket Authorization",
			"acts": [3],
			"description_cn": "你把工牌插进终端，它第一次没有问你找谁签字。",
			"pages": {
				"intro": {
					"text_cn": "你试着把工牌往里推。授权终端认了，签字人的座位早被埋在水泥下。交战档案、整批升级、储备金、彻底修复，每一项都只剩你和一行很小的附款。",
					"voices": [
						{"speakerTag": "TONGUE", "text_cn": "终于轮到你有全权了。还有半张纸，专门说明出了事谁有全责。"},
					],
					"options": [
						{
							"label_cn": "调出底层首领的交战档案。",
							"a15_sublabel_cn": "进入首领战 / 胜利获稀有遗物、卡牌奖励与 25 CR",
							"sublabel_cn": "进入首领战 / 胜利获稀有遗物、卡牌奖励与 100 CR",
							"effects": [
								{"op": "event_custom", "handler": "mind_bloom_act1_boss", "params": {"encounter_id": "event_mind_bloom_boss", "gold": 100, "a15_gold": 25}},
							],
							"next_page": "leave",
						},
						{
							"label_cn": "给整副指令签发升级令。",
							"sublabel_cn": "升级全部可升级牌 / 获得「拒修钢印」，此后无法回复 HP",
							"effects": [
								{"op": "event_custom", "handler": "upgrade_all_cards", "params": {}},
								{"op": "event_add_relic", "relic_id": "mark_of_the_bloom"},
							],
							"next_page": "res_awake",
						},
						{
							"label_cn": "签字提走储备金。",
							"sublabel_cn": "获得 999 CR / 加入 2 张思想钢印「欠薪怠工」",
							"effects": [
								{"op": "event_gain_gold", "amount": 999},
								{"op": "event_add_curse", "card_id": "normality", "count": 2},
							],
							"next_page": "res_rich",
						},
						{
							"label_cn": "批准一次彻底修复。",
							"sublabel_cn": "回复全部 HP / 加入思想钢印「反复核验」",
							"condition": {"min_floor": 41},
							"disabled_reason_cn": "需要至少 41 点行程进度",
							"effects": [
								{"op": "event_heal_pct", "pct": 1.0},
								{"op": "event_add_curse", "card_id": "doubt"},
							],
							"next_page": "res_healthy",
						},
					],
				},
				"res_awake": {
					"text_cn": "你看着所有旧指令换版。指示灯由黄转绿，唯独维修插座上伸出一块小盖板，把口封死了。",
					"options": [{"label_cn": "拔出授权卡。", "effects": [], "next_page": "leave"}],
				},
				"res_rich": {
					"text_cn": "九百九十九个信用点转进你的账户。机器接连吐出两张停工通知，用的是同一枚没有干的骑缝章。",
					"options": [{"label_cn": "拔出授权卡。", "effects": [], "next_page": "leave"}],
				},
				"res_healthy": {
					"text_cn": "你试着曲起每根手指，损伤读数全归零。终端很快又亮起来，要你确认刚才接受修复的是哪一双手。",
					"options": [{"label_cn": "拔出授权卡。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "moai_head",
			"name_cn": "巨型检修口",
			"name_en": "Service Intake",
			"acts": [3],
			"description_cn": "你看见修复线的入口旁边，另开着一个只够塞进印章的小口。",
			"pages": {
				"intro": {
					"text_cn": "机器的漆皮剥到了「整机如新」的底字。你低头，看见传送带边缘摆着一排尺寸不一的旧骨架。旁边的投币槽用钢锉拓宽过，恰好能吞下一枚审批章。",
					"voices": [
						{"speakerTag": "MOUTH", "text_cn": "你能吃下一台泵，它也能吃下一整个你。谁先张口，价钱就归谁定。"},
					],
					"options": [
						{
							"label_cn": "躺上传送带，让机器翻修。",
							"a15_sublabel_cn": "最大生命 −18% / 回复全部 HP",
							"sublabel_cn": "最大生命 −12.5% / 回复全部 HP",
							"effects": [
								{"op": "event_decrease_max_hp", "pct": 0.125, "a15_pct": 0.18},
								{"op": "event_heal_pct", "pct": 1.0},
							],
							"next_page": "res_jump",
						},
						{
							"label_cn": "把审批金章塞进回收槽。",
							"sublabel_cn": "交出「审批金章」 / 获得 333 CR",
							"condition": {"has_relic": "golden_idol"},
							"disabled_reason_cn": "需要遗物：审批金章",
							"effects": [
								{"op": "event_remove_relic", "relic_id": "golden_idol"},
								{"op": "event_gain_gold", "amount": 333},
							],
							"next_page": "res_idol",
						},
						{
							"label_cn": "走在传送带外侧。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_jump": {
					"text_cn": "机器把你平平放下。你站得很直，脚底那张出厂纸还写着「足额交付」。带边多出来的几根骨条没有人认领。",
					"options": [{"label_cn": "跨出传送带的黄线。", "effects": [], "next_page": "leave"}],
				},
				"res_idol": {
					"text_cn": "里面传出一声沉闷的响动。你看着钱数一位位跳出来，最后一声是旧章从模口落进了箱底。",
					"options": [{"label_cn": "跨出传送带的黄线。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "sensory_stone",
			"name_cn": "工人的口述带",
			"name_en": "Workers' Oral Archive",
			"acts": [3],
			"description_cn": "你把耳朵贴近带盒，里面的旧工序仍有人用嘴记着。",
			"pages": {
				"intro": {
					"text_cn": "你排开三卷磁带。壳上不记姓名，只记「开阀的」「值炉的」「给他们送饭的」。第一盘旁边还有一块完好的缓冲电池，后两盘的电池仓都淌出了白霜。",
					"voices": [
						{"speakerTag": "EAR", "text_cn": "说话的人每隔几句就停一下。仔细听，停的是冲床，不是他忘了词。"},
					],
					"options": [
						{
							"label_cn": "先听完一盘。",
							"sublabel_cn": "无色牌三选一，共 1 次",
							"effects": [
								{"op": "event_custom", "handler": "sensory_stone_draft", "params": {"packs": 1}},
							],
							"next_page": "res_done",
						},
						{
							"label_cn": "给第二盘接上腕口电源。",
							"sublabel_cn": "失去 5 HP / 无色牌三选一，共 2 次",
							"effects": [
								{"op": "event_lose_hp", "amount": 5},
								{"op": "event_custom", "handler": "sensory_stone_draft", "params": {"packs": 2}},
							],
							"next_page": "res_done",
						},
						{
							"label_cn": "接通电源，把三盘听完。",
							"sublabel_cn": "失去 10 HP / 无色牌三选一，共 3 次",
							"effects": [
								{"op": "event_lose_hp", "amount": 10},
								{"op": "event_custom", "handler": "sensory_stone_draft", "params": {"packs": 3}},
							],
							"next_page": "res_done",
						},
					],
				},
				"res_done": {
					"text_cn": "走带轮在你拇指下停住。你留下当年用得上的工序，又倒回半圈，让下一个听的人能听见开头那声咳嗽。",
					"options": [{"label_cn": "收卷，放回带盒。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "mysterious_sphere",
			"name_cn": "倒挂的巡检舱",
			"name_en": "Inverted Patrol Pod",
			"acts": [3],
			"description_cn": "你在倒挂舱的观察窗后数到了两盏仍亮着的巡检灯。",
			"pages": {
				"intro": {
					"text_cn": "你要仰起头才看得清舱内。两台球舱巡检机贴着盖板，货箱上的铅封朝下吊着。门闩和它们的启动触点共用一根销子，拔哪一头都一样。",
					"voices": [
						{"speakerTag": "EYE", "text_cn": "货箱上「完好送达」的绿灯吃的是门闩的电。开舱那一刻，它倒会记你一笔。"},
					],
					"options": [
						{
							"label_cn": "拔销，接管货箱。",
							"sublabel_cn": "与 2 台巡检机战斗 / 胜利获稀有遗物 1 件与 50 CR",
							"effects": [
								{"op": "event_start_combat", "encounter_id": "event_two_orb_walkers", "reward_relic_tier": STS.RelicTier.RARE, "reward_gold": 50},
							],
							"next_page": "leave",
						},
						{
							"label_cn": "让销子留在闩里。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
			},
		},
		{
			"id": "winding_halls",
			"name_cn": "反向疏散牌",
			"name_en": "Reversed Exit Signs",
			"acts": [3],
			"description_cn": "你在头顶看见一排疏散箭头，箭尖正对着脚下。",
			"pages": {
				"intro": {
					"text_cn": "你把标牌擦亮，发现疏散箭头指着一面原本是地板的墙。广播让人「依次向前」，每个向字都卡半拍。附近还有一个维修座和一扇比你胸架窄的检修孔。",
					"voices": [
						{"speakerTag": "HEAD", "text_cn": "要是把那支箭头拧下来，它也许会在你手里松一口气。它朝错方向站了太久。"},
					],
					"options": [
						{
							"label_cn": "接入广播，截下重复的指令。",
							"a15_sublabel_cn": "获得 2 张「临时短接」 / 失去相当于生命上限 18% 的 HP",
							"sublabel_cn": "获得 2 张「临时短接」 / 失去相当于生命上限 12.5% 的 HP",
							"effects": [
								{"op": "event_add_card", "card_id": "madness", "count": 2},
								{"op": "event_lose_hp_pct", "pct": 0.125, "a15_pct": 0.18},
							],
							"next_page": "res_mad",
						},
						{
							"label_cn": "关广播，把方位归零。",
							"a15_sublabel_cn": "回复相当于生命上限 20% 的 HP / 加入思想钢印「开机自检」",
							"sublabel_cn": "回复相当于生命上限 25% 的 HP / 加入思想钢印「开机自检」",
							"effects": [
								{"op": "event_heal_pct", "pct": 0.25, "a15_pct": 0.20},
								{"op": "event_add_curse", "card_id": "writhe"},
							],
							"next_page": "res_focus",
						},
						{
							"label_cn": "从窄孔挤回原来的路。",
							"sublabel_cn": "最大生命 −5%",
							"effects": [
								{"op": "event_decrease_max_hp", "pct": 0.05},
							],
							"next_page": "res_back",
						},
					],
				},
				"res_mad": {
					"text_cn": "你拔出接头时，那半拍已经写了两遍。走廊恢复了安静，你腕口的导向灯还朝两个方向轮流闪。",
					"options": [{"label_cn": "摸着墙离开转角。", "effects": [], "next_page": "leave"}],
				},
				"res_focus": {
					"text_cn": "你把维修座上的水平泡调回正中。身体里那阵晕眩散了，有一盏自检灯却从此得在开机时重新应答。",
					"options": [{"label_cn": "摸着墙离开转角。", "effects": [], "next_page": "leave"}],
				},
				"res_back": {
					"text_cn": "你从孔边挤出来，听见一声薄铁皮的脆响。留在里面的是一段外肋，恰好替后面的人撑宽了入口。",
					"options": [{"label_cn": "摸着墙离开转角。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "tomb_of_lord_red_mask",
			"name_cn": "押运班的备用金",
			"name_en": "Convoy Reserve",
			"acts": [3],
			"description_cn": "你在押运班的保险门上看见一块被面罩磨亮的地方。",
			"pages": {
				"intro": {
					"text_cn": "你从观察孔里看见备用金还在。门禁只认红面罩的内侧触点，押金栏则肯认任何人的全部余额。一只旧罩子挂在玻璃后，嘴边那圈漆已经磨光了。",
					"voices": [
						{"speakerTag": "TONGUE", "text_cn": "这里给收押金的活取了个好听的名字，叫「接任领班」。"},
					],
					"options": [
						{
							"label_cn": "把戒严面罩贴上识别盘。",
							"sublabel_cn": "获得 222 CR",
							"condition": {"has_relic": "red_mask"},
							"disabled_reason_cn": "需要遗物：戒严面罩",
							"effects": [
								{"op": "event_gain_gold", "amount": 222},
							],
							"next_page": "res_gold",
						},
						{
							"label_cn": "用全部余额登记领班。",
							"sublabel_cn": "失去全部 CR / 获得遗物「戒严面罩」",
							"condition": {"missing_relic": "red_mask"},
							"disabled_reason_cn": "你已拥有戒严面罩",
							"effects": [
								{"op": "event_lose_gold", "all": true},
								{"op": "event_add_relic", "relic_id": "red_mask"},
							],
							"next_page": "res_mask",
						},
						{
							"label_cn": "把观察孔的小盖扣上。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_gold": {
					"text_cn": "你让门禁读完触点，再把面罩揭下。里面那叠备用金少了厚厚一截，门禁对领款人只写了「当班」。",
					"options": [{"label_cn": "合上保险门。", "effects": [], "next_page": "leave"}],
				},
				"res_mask": {
					"text_cn": "你接住掉下来的面罩。内侧一排工号刻得越来越小，最后给你剩下一条刚够写完的空隙。",
					"options": [{"label_cn": "合上保险门。", "effects": [], "next_page": "leave"}],
				},
			},
		},
	]


# ==============================================================================
# 通用设施与跨幕事件（15 个）
# ==============================================================================
static func _get_shrine_events() -> Array:
	return [
		{
			"id": "bonfire_spirits",
			"name_cn": "夜班互助炉",
			"name_en": "Night Shift Furnace",
			"acts": [],
			"is_shrine": true,
			"description_cn": "你在夜班炉上看见一张手写的价目表，炉灰把折痕填平了。",
			"pages": {
				"intro": {
					"text_cn": "维护工把铲子递给你，叫你自己挑一张能回炉的指令。稀有料修得最彻底。脏版只能炼出废渣。价目表上最下面一行是铅笔写的：「基础料，义务回收。」",
					"voices": [
						{"speakerTag": "NOSE", "text_cn": "炉边堆着一摞义务，足有一人高。好料都搁在带锁的抽屉里。"},
					],
					"options": [
						{
							"label_cn": "挑一张牌交给维护工。",
							"sublabel_cn": "移除 1 张牌 / 普通回 5 HP，罕见回满，稀有加 10 上限并回满，钢印换模具废渣，其余无补偿",
							"condition": {"has_removable": true},
							"disabled_reason_cn": "没有可交回的卡牌",
							"effects": [
								{"op": "event_custom", "handler": "bonfire_spirits_offer", "params": {}},
							],
							"next_page": "res_offer",
						},
					],
				},
				"res_offer": {
					"text_cn": "你把指令送进炉口。工人在表上找到相应的那一行，撕下收条递来。他指甲缝里还嵌着昨天的黑灰。",
					"options": [{"label_cn": "把炉盖放稳。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "designer_in_spire",
			"name_cn": "私营校准铺",
			"name_en": "Independent Calibration",
			"acts": [2, 3],
			"is_shrine": true,
			"required_gold": 75,
			"description_cn": "你从价签旁边那道拳印往里看，店主正在数零钱。",
			"pages": {
				"intro": {
					"text_cn": "店主示意你把指令摊在柜台上。微调、清理、全套服务，每项各一把尺子，收钱却只用一只手。玻璃边那道拳印正好和你的手差不多大。",
					"voices": [
						{"speakerTag": "TONGUE", "text_cn": "他说「全套」时下巴抬高了一点。问他全套到底包括什么，他便低头念价签。"},
					],
					"options": [
						{
							"label_cn": "请他修整一份指令。",
							"sublabel_cn": "支付 40 CR / 升级 1 张牌",
							"a15_sublabel_cn": "支付 50 CR / 升级 1 张牌",
							"condition": {"min_gold": 40, "a15_min_gold": 50, "has_upgradeable": true},
							"disabled_reason_cn": "信用点不足或无可升级卡牌",
							"effects": [
								{"op": "event_lose_gold", "amount": 40, "a15_amount": 50},
								{"op": "event_upgrade_card_choose", "count": 1},
							],
							"next_page": "res_done",
						},
						{
							"label_cn": "请他彻底磨掉一份。",
							"sublabel_cn": "支付 60 CR / 移除 1 张牌",
							"a15_sublabel_cn": "支付 75 CR / 移除 1 张牌",
							"condition": {"min_gold": 60, "a15_min_gold": 75, "has_removable": true},
							"disabled_reason_cn": "信用点不足或无可移除卡牌",
							"effects": [
								{"op": "event_lose_gold", "amount": 60, "a15_amount": 75},
								{"op": "event_remove_card_choose", "count": 1},
							],
							"next_page": "res_done",
						},
						{
							"label_cn": "把整套活交给他。",
							"sublabel_cn": "支付 90 CR / 移除 1 张牌 / 随机升级 1 张牌",
							"a15_sublabel_cn": "支付 110 CR / 移除 1 张牌 / 随机升级 1 张牌",
							"condition": {"min_gold": 90, "a15_min_gold": 110, "has_removable": true},
							"disabled_reason_cn": "信用点不足",
							"effects": [
								{"op": "event_lose_gold", "amount": 90, "a15_amount": 110},
								{"op": "event_remove_card_choose", "count": 1},
								{"op": "event_upgrade_random", "count": 1},
							],
							"next_page": "res_done",
						},
						{
							"label_cn": "挥拳打向他，趁乱走人。",
							"sublabel_cn": "失去 3 HP",
							"a15_sublabel_cn": "失去 5 HP",
							"effects": [
								{"op": "event_lose_hp", "amount": 3, "a15_amount": 5},
							],
							"next_page": "res_punch",
						},
					],
				},
				"res_done": {
					"text_cn": "你一张张把指令收起。店主在总账上盖下一枚宽章，把你刚签好的名字遮得只剩个偏旁。",
					"options": [{"label_cn": "推开校准铺的门。", "effects": [], "next_page": "leave"}],
				},
				"res_punch": {
					"text_cn": "他往下一缩，你的指节正撞在那道旧拳印旁。玻璃挺结实，这回只凹下了包边的铁皮。",
					"options": [{"label_cn": "推开校准铺的门。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "duplicator",
			"name_cn": "双工复写机",
			"name_en": "Duplex Copier",
			"acts": [],
			"is_shrine": true,
			"description_cn": "你从复写机的进纸缝里勾出一枚挡了许久的别针。",
			"pages": {
				"intro": {
					"text_cn": "你把别针挑出来，滚筒松动了一圈。配额小窗里剩着一个「壹」。出纸盘原来分两层，上面给领班，下面给工人。两层早已被同一根铁丝拴在一起。",
					"voices": [
						{"speakerTag": "HAND", "text_cn": "两张一起接。下面那张总爱沿着毛边往里卷。"},
					],
					"options": [
						{
							"label_cn": "塞入一份值得复写的指令。",
							"sublabel_cn": "复制 1 张牌",
							"effects": [
								{"op": "event_duplicate_card_choose", "count": 1},
							],
							"next_page": "res_done",
						},
						{
							"label_cn": "把剩下的配额留给下一班。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_done": {
					"text_cn": "你把两张纸对着灯举高。除了编号末位，连左上角那粒溅上去的油星都给印成了两份。",
					"options": [{"label_cn": "取回别针。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "golden_shrine",
			"name_cn": "工资补发柜",
			"name_en": "Back Pay Kiosk",
			"acts": [],
			"is_shrine": true,
			"description_cn": "你手里的号码早已过期，补发柜的时钟还停在发薪日。",
			"pages": {
				"intro": {
					"text_cn": "你揪下一张排号纸。柜子的补助口只开了两指宽，旁边一整块面板却少了螺钉。隔着缝，你能看见没有分完的备用款，以及一支朝外对着你的签字笔。",
					"voices": [
						{"speakerTag": "MOUTH", "text_cn": "伸两根手指只能拿到两根手指的份。你有一整只手。"},
					],
					"options": [
						{
							"label_cn": "把号码递进补助口。",
							"sublabel_cn": "获得 100 CR",
							"a15_sublabel_cn": "获得 50 CR",
							"effects": [
								{"op": "event_gain_gold", "amount": 100, "a15_amount": 50},
							],
							"next_page": "res_pray",
						},
						{
							"label_cn": "掀开面板，把备用款转出来。",
							"sublabel_cn": "获得 275 CR / 加入思想钢印「事后追责」",
							"effects": [
								{"op": "event_gain_gold", "amount": 275},
								{"op": "event_add_curse", "card_id": "regret"},
							],
							"next_page": "res_desecrate",
						},
						{
							"label_cn": "放下号码，离开柜子。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_pray": {
					"text_cn": "你把领款条折好。排号轮往前蹦了一格，纸带上又出现一个和你刚才一模一样的人。",
					"options": [{"label_cn": "拨一下排号轮。", "effects": [], "next_page": "leave"}],
				},
				"res_desecrate": {
					"text_cn": "你拿走整笔备用款。柜台里的签字笔跟着抖动，在追责单上描出了你掀面板时手腕走过的那道弧线。",
					"options": [{"label_cn": "拨一下排号轮。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "lab",
			"name_cn": "冷藏样本间",
			"name_en": "Cold Storage",
			"acts": [],
			"is_shrine": true,
			"description_cn": "你推开冷库，先看见一排针剂盒，再看见一支冻住的钢笔。",
			"pages": {
				"intro": {
					"text_cn": "你推开保温门，冷气贴着小腿往外漫。针剂盒里嵌着一支系绳钢笔，笔尖的墨珠早冻住了。领用人一栏至今空着。",
					"voices": [
						{"speakerTag": "NOSE", "text_cn": "橡胶塞没有发酸。倒是门框里那圈保温胶，过期得比货还早。"},
					],
					"options": [
						{
							"label_cn": "检查封条，取走合格的针剂。",
							"sublabel_cn": "获得 3 支随机针剂",
							"a15_sublabel_cn": "获得 2 支随机针剂",
							"effects": [
								{"op": "event_add_potion", "random": true, "count": 3, "a15_count": 2},
							],
							"next_page": "res_done",
						},
					],
				},
				"res_done": {
					"text_cn": "你捏过每一枚瓶塞才把针剂收起来。没有留下签名，只在钢笔旁边的霜上留下半个掌印。",
					"options": [{"label_cn": "合上保温门。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "match_and_keep",
			"name_cn": "错版校对台",
			"name_en": "Proofreading Table",
			"acts": [],
			"is_shrine": true,
			"description_cn": "你看见十二张底片扣在校对台上，其中两张背面起了同样的油泡。",
			"pages": {
				"intro": {
					"text_cn": "校对员把十二张底片扣在你面前。五次机会，每次翻两张，同版就能带走一张，坏版也算账。他把计时钟转向你，五个刻度已经磨成了白色。",
					"voices": [
						{"speakerTag": "EYE", "text_cn": "那句「坏版也算」是后来添的。原来的纸上连一个字的位置都没留。"},
					],
					"options": [
						{
							"label_cn": "坐下来翻第一对。",
							"sublabel_cn": "5 次配对 / 配对成功获得对应卡牌，含思想钢印",
							"effects": [
								{"op": "event_custom", "handler": "match_and_keep_play", "params": {"attempts": 5, "pairs": 6}},
							],
							"next_page": "res_done",
						},
						{
							"label_cn": "把位置让给下一位。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_done": {
					"text_cn": "你听见交班铃。校对员用一只干布手套收拾台面，凡是已经领走的地方，只剩一块方方正正的灰印。",
					"options": [{"label_cn": "把翻开的底片压平。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "purifier",
			"name_cn": "指令销毁口",
			"name_en": "Instruction Shredder",
			"acts": [],
			"is_shrine": true,
			"description_cn": "你靠近销毁口，刚磨过的刀刃上还有一线没擦净的油。",
			"pages": {
				"intro": {
					"text_cn": "你看着最后一份过期批件绞进圆刀。排队灯从红翻成绿，推料槽里还留着纸屑。「注销不得反悔」贴在出口，得等纸进去才能看全。",
					"voices": [
						{"speakerTag": "EAR", "text_cn": "碎纸声到最后会多响一拍。那是回执在另一头盖章。"},
					],
					"options": [
						{
							"label_cn": "选一份指令放上推料槽。",
							"sublabel_cn": "移除 1 张牌",
							"condition": {"has_removable": true},
							"disabled_reason_cn": "没有可移除的卡牌",
							"effects": [
								{"op": "event_remove_card_choose", "count": 1},
							],
							"next_page": "res_done",
						},
						{
							"label_cn": "收起指令，让机器空转。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_done": {
					"text_cn": "圆刀咬住你挑的旧载体，一口也没剩。出口落下的回执很厚，足够再印一份那样的指令。",
					"options": [{"label_cn": "收好销毁回执。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "transmogrifier",
			"name_cn": "换版仓",
			"name_en": "Exchange Cabinet",
			"acts": [],
			"is_shrine": true,
			"description_cn": "你看不见换版仓里面，倒能在挡板上看到许多伸手的影子。",
			"pages": {
				"intro": {
					"text_cn": "你拉动把手，盲板后的料格便错开一格。交回一份旧版，可以接住一份随机推出来的新版。管理员坐在盲板同一边，除了替你念规则，他也没处先看一眼。",
					"voices": [
						{"speakerTag": "HEAD", "text_cn": "仓里大概也坐着一个管理员。他以为你才知道里面装着什么。"},
					],
					"options": [
						{
							"label_cn": "把一份旧版推过去。",
							"sublabel_cn": "变化 1 张牌",
							"condition": {"has_removable": true},
							"disabled_reason_cn": "没有可变化的卡牌",
							"effects": [
								{"op": "event_transform_card_choose", "count": 1},
							],
							"next_page": "res_done",
						},
						{
							"label_cn": "扣上小窗，留下原版。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_done": {
					"text_cn": "你把新指令翻过来看了看。背面有条压痕，正好是你刚才那张纸从另一边顶出来的。",
					"options": [{"label_cn": "关上换版仓的小窗。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "upgrade_shrine",
			"name_cn": "精修台",
			"name_en": "Precision Bench",
			"acts": [],
			"is_shrine": true,
			"description_cn": "你在精修台旁看见一块叠成方形的抹布，脏面全折在里面。",
			"pages": {
				"intro": {
					"text_cn": "你经过精修台时，夹具还夹着一个人的余温。油石、标尺和一块叠过四次的布各就各位。墙上的交班单只要求你离开时把它们放回同一处。",
					"voices": [
						{"speakerTag": "HAND", "text_cn": "油石平的那一面朝上。前一个人替你留好了。"},
					],
					"options": [
						{
							"label_cn": "把一份指令夹稳，重新精修。",
							"sublabel_cn": "升级 1 张牌",
							"condition": {"has_upgradeable": true},
							"disabled_reason_cn": "没有可升级的卡牌",
							"effects": [
								{"op": "event_upgrade_card_choose", "count": 1},
							],
							"next_page": "res_done",
						},
						{
							"label_cn": "轻轻合上空夹具。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_done": {
					"text_cn": "你把精修好的指令插回去。抹布又折了一次，现在干净的那一面正好朝上。",
					"options": [{"label_cn": "把夹具擦净。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "wheel_of_change",
			"name_cn": "清仓抽号机",
			"name_en": "Clearance Draw",
			"acts": [],
			"is_shrine": true,
			"description_cn": "你听着抽号鼓里的六颗球碰撞，它们响起来并不一样重。",
			"pages": {
				"intro": {
					"text_cn": "商人让你自己拉柄。他的清仓鼓分六格，价目板上并排写着备用金、遗物、修复、废件、销版和事故。六种字体一样大，唯独事故那格糊着层常被人摸过的油。",
					"voices": [
						{"speakerTag": "EAR", "text_cn": "球每落进一个格子，他就吸一口气。轮到事故那格时，他倒不必数钱。"},
					],
					"options": [
						{
							"label_cn": "拉动手柄，等一颗球落定。",
							"a15_sublabel_cn": "随机：100 CR × 当前幕数、随机遗物、回满 HP、思想钢印「老化渗漏」、移除 1 张牌或失去相当于生命上限 15% 的 HP",
							"sublabel_cn": "随机：100 CR × 当前幕数、随机遗物、回满 HP、思想钢印「老化渗漏」、移除 1 张牌或失去相当于生命上限 10% 的 HP",
							"effects": [
								{"op": "event_custom", "handler": "wheel_of_change_spin", "params": {"dmg_pct": 0.10, "a15_dmg_pct": 0.15}},
							],
							"next_page": "res_spin",
						},
					],
				},
				"res_spin": {
					"text_cn": "你看清了号码，商人便在账上划去对应的一行。他只用铅笔，下一批货来时还要接着用。",
					"options": [{"label_cn": "放开清仓鼓的手柄。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "face_trader",
			"name_cn": "身份外壳中介",
			"name_en": "Identity Broker",
			"acts": [1, 2],
			"is_shrine": true,
			"description_cn": "你走进中介室，挂在墙上的脸都把嘴角翘到了同一个角度。",
			"pages": {
				"intro": {
					"text_cn": "中介把量规按在你颧骨旁。他出钱买一份接口数据，也肯让你抽一套旧身份。五副面罩挂在黑布后，限制条款和附属权限都缝在里面，戴上才能摸到。",
					"voices": [
						{"speakerTag": "NOSE", "text_cn": "新漆底下还有五个人的汗味。中介说每一副都只用过一次。"},
					],
					"options": [
						{
							"label_cn": "抬起下巴，让他完成采样。",
							"a15_sublabel_cn": "获得 50 CR / 失去相当于生命上限 10% 的 HP",
							"sublabel_cn": "获得 75 CR / 失去相当于生命上限 10% 的 HP",
							"effects": [
								{"op": "event_lose_hp_pct", "pct": 0.10},
								{"op": "event_gain_gold", "amount": 75, "a15_amount": 50},
							],
							"next_page": "res_touch",
						},
						{
							"label_cn": "从黑布后挑一副面罩。",
							"sublabel_cn": "从 5 件身份遗物中随机获得 1 件",
							"effects": [
								{"op": "event_custom", "handler": "face_trader_random_face", "params": {"pool": ["ssserpent_head", "face_of_cleric", "cultist_headpiece", "gremlin_visage", "nloths_hungry_face"]}},
							],
							"next_page": "res_trade",
						},
						{
							"label_cn": "放下量规，退出门帘。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_touch": {
					"text_cn": "你接过采样费，探针围着颧骨留下一个完整的圆。中介刚才付的钱恰好也是个整数。",
					"options": [{"label_cn": "掀开中介室的门帘。", "effects": [], "next_page": "leave"}],
				},
				"res_trade": {
					"text_cn": "你扣紧系带。面罩还带着前一个人的体温，伴着新权限一起交接的材料里，没人提到这一项。",
					"options": [{"label_cn": "掀开中介室的门帘。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "we_meet_again",
			"name_cn": "流动备件车",
			"name_en": "Mobile Parts Counter",
			"acts": [],
			"is_shrine": true,
			"description_cn": "你听见备件车主用指节敲着空箱，一轻一重地报缺货。",
			"pages": {
				"intro": {
					"text_cn": "备件车停在你跟前。司机从空箱底下取出一件工装，看看你的针剂槽，又看看你的卡袋。「拿一样来换。钱也行，钱什么箱都装得下。」",
					"voices": [
						{"speakerTag": "MOUTH", "text_cn": "他说话时一直攥着那件东西。你把自己的拿出来，他的手才会张开。"},
					],
					"options": [
						{
							"label_cn": "让他从针剂槽里抽一支。",
							"sublabel_cn": "交出 1 支随机针剂 / 随机遗物 ×1",
							"condition": {"has_potion": true},
							"disabled_reason_cn": "你没有针剂",
							"effects": [
								{"op": "event_custom", "handler": "we_meet_again_offer", "params": {"kind": "potion"}},
								{"op": "event_add_random_relic", "tier": -1},
							],
							"next_page": "res_trade",
						},
						{
							"label_cn": "把钱划给司机。",
							"sublabel_cn": "支付 100 CR / 随机遗物 ×1",
							"condition": {"min_gold": 100},
							"disabled_reason_cn": "需要至少 100 信用点",
							"effects": [
								{"op": "event_lose_gold", "amount": 100},
								{"op": "event_add_random_relic", "tier": -1},
							],
							"next_page": "res_trade",
						},
						{
							"label_cn": "挑一份指令换他的工装。",
							"sublabel_cn": "移除 1 张牌 / 随机遗物 ×1",
							"condition": {"has_removable": true},
							"disabled_reason_cn": "没有可交付的卡牌",
							"effects": [
								{"op": "event_remove_card_choose", "count": 1},
								{"op": "event_add_random_relic", "tier": -1},
							],
							"next_page": "res_trade",
						},
						{
							"label_cn": "把箱盖替他扣好。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_trade": {
					"text_cn": "你把换回来的工装收进袋里。车主给空出来的格子也贴了张价签，好像空处本身也是货。",
					"options": [{"label_cn": "给车轮腾出路。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "note_for_yourself",
			"name_cn": "交班夹层",
			"name_en": "Shift Handover Slot",
			"acts": [],
			"is_shrine": true,
			"description_cn": "你用指节敲过墙面，只有一块砖应了一声空响。",
			"pages": {
				"intro": {
					"text_cn": "你从砖缝里抽出一张对折的纸。「拿一份，留一份」，七个字倒有三个换过笔迹。里面躺着一份指令，空白处的宽窄恰好等于一张牌。",
					"voices": [
						{"speakerTag": "HAND", "text_cn": "左手顶住砖。你还没把新的放进去，它就会自己合上。"},
					],
					"options": [
						{
							"label_cn": "取出封存指令，用自己的一张补位。",
							"sublabel_cn": "获得封存牌 / 选 1 张牌留给下次行动",
							"condition": {"has_removable": true},
							"disabled_reason_cn": "没有可替换的卡牌",
							"effects": [
								{"op": "event_custom", "handler": "note_for_yourself_swap", "params": {"default_card": "iron_wave"}},
							],
							"next_page": "res_swap",
						},
						{
							"label_cn": "把便条照着旧折痕放回去。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_swap": {
					"text_cn": "你把砖推回原位，在边角留了一点指甲宽的缝。下一班敲过去时，这一块还是会响。",
					"options": [{"label_cn": "把砖缝抹平。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "the_woman_in_blue",
			"name_cn": "蓝工装的配送员",
			"name_en": "The Blue-Coat Courier",
			"acts": [1, 2, 3],
			"is_shrine": true,
			"required_gold": 50,
			"description_cn": "你被车上的手铃叫住，一排针剂在带霜的箱里轻轻碰响。",
			"pages": {
				"intro": {
					"text_cn": "蓝工装的配送员把三种价牌排给你看。单支、两支、一整提，价钱分开印，冷藏箱永不出售。她催你趁冷挑，空着的那只手已经搭在车把上。",
					"voices": [
						{"speakerTag": "FOOT", "text_cn": "先从车轮前面挪半步。她起步的时候可不替你留地方。"},
					],
					"options": [
						{
							"label_cn": "拿走一支。",
							"sublabel_cn": "支付 20 CR / 随机针剂 ×1",
							"condition": {"min_gold": 20},
							"disabled_reason_cn": "需要 20 信用点",
							"effects": [
								{"op": "event_lose_gold", "amount": 20},
								{"op": "event_add_potion", "random": true, "count": 1},
							],
							"next_page": "res_buy",
						},
						{
							"label_cn": "从同一箱里挑两支。",
							"sublabel_cn": "支付 30 CR / 随机针剂 ×2",
							"condition": {"min_gold": 30},
							"disabled_reason_cn": "需要 30 信用点",
							"effects": [
								{"op": "event_lose_gold", "amount": 30},
								{"op": "event_add_potion", "random": true, "count": 2},
							],
							"next_page": "res_buy",
						},
						{
							"label_cn": "接过整提针剂。",
							"sublabel_cn": "支付 40 CR / 随机针剂 ×3",
							"condition": {"min_gold": 40},
							"disabled_reason_cn": "需要 40 信用点",
							"effects": [
								{"op": "event_lose_gold", "amount": 40},
								{"op": "event_add_potion", "random": true, "count": 3},
							],
							"next_page": "res_buy",
						},
						{
							"label_cn": "空手走出她的车道。",
							"a15_sublabel_cn": "失去相当于生命上限 5% 的 HP",
							"sublabel_cn": "",
							"effects": [
								{"op": "event_lose_hp_pct", "pct": 0.0, "a15_pct": 0.05},
							],
							"next_page": "leave",
						},
					],
				},
				"res_buy": {
					"text_cn": "你接住从箱沿滑过来的针剂。她把每一支都扫了一遍，给自己留的那张单上只记件数，没记路程。",
					"options": [{"label_cn": "从配送车旁让开。", "effects": [], "next_page": "leave"}],
				},
			},
		},
		{
			"id": "accursed_blacksmith",
			"name_cn": "无人值守的热压间",
			"name_en": "Unattended Hot Press",
			"acts": [1, 2, 3],
			"is_shrine": true,
			"description_cn": "你用手背试了试门把，热压机还没停。",
			"pages": {
				"intro": {
					"text_cn": "你把门推开一条缝。工作台可以给指令压新版，夹钳则卡在发烫的模口里。值班牌翻到了「无人」，红热的模头一点也没因此凉下来。",
					"voices": [
						{"speakerTag": "HAND", "text_cn": "要工具就握柄的最远端。再往前一指宽，手会比你先知道错了。"},
					],
					"options": [
						{
							"label_cn": "把指令放上热压台。",
							"sublabel_cn": "升级 1 张牌",
							"condition": {"has_upgradeable": true},
							"disabled_reason_cn": "没有可升级的卡牌",
							"effects": [
								{"op": "event_upgrade_card_choose", "count": 1},
							],
							"next_page": "res_forge",
						},
						{
							"label_cn": "握住柄尾，把钳子抽出来。",
							"sublabel_cn": "获得遗物「偏口焊钳」 / 加入思想钢印「疼痛反馈」",
							"effects": [
								{"op": "event_add_relic", "relic_id": "warped_tongs"},
								{"op": "event_add_curse", "card_id": "pain"},
							],
							"next_page": "res_rummage",
						},
						{
							"label_cn": "把手从热模旁收回。",
							"effects": [],
							"next_page": "leave",
						},
					],
				},
				"res_forge": {
					"text_cn": "你从模口挑起压好的指令，搁到铁台冷却。油膜在边沿嘶了一声，慢慢缩成一粒小珠。",
					"options": [{"label_cn": "关上热压间的门。", "effects": [], "next_page": "leave"}],
				},
				"res_rummage": {
					"text_cn": "钳子终于落进你手里。你已经离开模口，腕里的警报还固执地报着刚才的温度。",
					"options": [{"label_cn": "关上热压间的门。", "effects": [], "next_page": "leave"}],
				},
			},
		},
	]
