extends RefCounted
## 全 4 幕战斗遭遇池静态数据（1:1 复刻《杀戮尖塔》普通弱/强池、精英、Boss 与事件专属战斗）。
## offsets 为相对敌方阵型中心（1920x1080 下默认约 Vector2(1380, 620)）的像素偏移。

static func register(registry: Node) -> void:
	registry.register_encounters([
		# ======================================================================
		# 第一幕：塔底（Exordium）— 弱怪池（前 3 场普通战）
		# ======================================================================
		{
			"id": "cultist_1",
			"name_cn": "布道广播员",
			"act": 1,
			"pool": "easy",
			"weight": 2.0,
			"enemies": ["cultist"],
			"offsets": [Vector2(0.0, 0.0)],
		},
		{
			"id": "jaw_worm_1",
			"name_cn": "泵站巡检机",
			"act": 1,
			"pool": "easy",
			"weight": 2.0,
			"enemies": ["jaw_worm"],
			"offsets": [Vector2(0.0, 12.0)],
		},
		{
			"id": "two_louse",
			"name_cn": "爬缆器双机",
			"act": 1,
			"pool": "easy",
			"weight": 2.0,
			"enemies": ["red_louse", "green_louse"],
			"dynamic_rule": "two_louse",
			"offsets": [Vector2(-140.0, 20.0), Vector2(120.0, 20.0)],
		},
		{
			"id": "small_slimes",
			"name_cn": "废液处理线",
			"act": 1,
			"pool": "easy",
			"weight": 2.0,
			"enemies": ["spike_slime_s", "acid_slime_m"],
			"dynamic_rule": "small_slimes",
			"offsets": [Vector2(-150.0, 24.0), Vector2(110.0, 12.0)],
		},

		# ======================================================================
		# 第一幕：塔底（Exordium）— 强怪池（第 4 场起普通战）
		# ======================================================================
		{
			"id": "gremlin_gang",
			"name_cn": "游动拆解班",
			"act": 1,
			"pool": "hard",
			"weight": 1.0,
			"enemies": ["mad_gremlin", "sneaky_gremlin", "fat_gremlin", "shield_gremlin"],
			"dynamic_rule": "gremlin_gang",
			"offsets": [
				Vector2(-280.0, 18.0),
				Vector2(-100.0, 4.0),
				Vector2(85.0, 22.0),
				Vector2(265.0, 8.0),
			],
		},
		{
			"id": "large_slime",
			"name_cn": "重型清洗设备",
			"act": 1,
			"pool": "hard",
			"weight": 2.0,
			"enemies": ["acid_slime_l"],
			"dynamic_rule": "large_slime",
			"offsets": [Vector2(0.0, 10.0)],
		},
		{
			"id": "lots_of_slimes",
			"name_cn": "回收线泄漏",
			"act": 1,
			"pool": "hard",
			"weight": 1.0,
			"enemies": ["spike_slime_s", "acid_slime_s", "spike_slime_s", "acid_slime_s", "spike_slime_s"],
			"offsets": [
				Vector2(-300.0, 24.0),
				Vector2(-150.0, 4.0),
				Vector2(0.0, 28.0),
				Vector2(150.0, 4.0),
				Vector2(300.0, 24.0),
			],
		},
		{
			"id": "blue_slaver_1",
			"name_cn": "劳务押送员",
			"act": 1,
			"pool": "hard",
			"weight": 2.0,
			"enemies": ["blue_slaver"],
			"offsets": [Vector2(0.0, 0.0)],
		},
		{
			"id": "red_slaver_1",
			"name_cn": "劳务缉查员",
			"act": 1,
			"pool": "hard",
			"weight": 1.0,
			"enemies": ["red_slaver"],
			"offsets": [Vector2(0.0, 0.0)],
		},
		{
			"id": "three_louse",
			"name_cn": "缆井作业组",
			"act": 1,
			"pool": "hard",
			"weight": 2.0,
			"enemies": ["red_louse", "green_louse", "red_louse"],
			"dynamic_rule": "three_louse",
			"offsets": [Vector2(-220.0, 22.0), Vector2(0.0, 10.0), Vector2(220.0, 22.0)],
		},
		{
			"id": "two_fungi_beasts",
			"name_cn": "培养间回收班",
			"act": 1,
			"pool": "hard",
			"weight": 2.0,
			"enemies": ["fungi_beast", "fungi_beast"],
			"offsets": [Vector2(-155.0, 14.0), Vector2(155.0, 14.0)],
		},
		{
			"id": "exordium_thugs",
			"name_cn": "底层封路队",
			"act": 1,
			"pool": "hard",
			"weight": 1.5,
			"enemies": ["red_louse", "blue_slaver"],
			"dynamic_rule": "exordium_thugs",
			"offsets": [Vector2(-165.0, 18.0), Vector2(135.0, 0.0)],
		},
		{
			"id": "exordium_wildlife",
			"name_cn": "管道清运班",
			"act": 1,
			"pool": "hard",
			"weight": 1.5,
			"enemies": ["fungi_beast", "acid_slime_m"],
			"dynamic_rule": "exordium_wildlife",
			"offsets": [Vector2(-165.0, 12.0), Vector2(145.0, 16.0)],
		},
		{
			"id": "looter_1",
			"name_cn": "栈桥扒手",
			"act": 1,
			"pool": "hard",
			"weight": 2.0,
			"enemies": ["looter"],
			"offsets": [Vector2(0.0, 0.0)],
		},

		# ======================================================================
		# 第一幕：塔底（Exordium）— 精英 & Boss & 事件战
		# ======================================================================
		{
			"id": "gremlin_nob_elite",
			"name_cn": "拆解班领工",
			"act": 1,
			"pool": "elite",
			"weight": 1.0,
			"enemies": ["gremlin_nob"],
			"offsets": [Vector2(0.0, -10.0)],
		},
		{
			"id": "lagavulin_elite",
			"name_cn": "停封的剪板机",
			"act": 1,
			"pool": "elite",
			"weight": 1.0,
			"enemies": ["lagavulin"],
			"offsets": [Vector2(0.0, 0.0)],
			"enemy_configs": [
				{"starting_block": 8},
			],
		},
		{
			"id": "three_sentries",
			"name_cn": "三重门禁",
			"act": 1,
			"pool": "elite",
			"weight": 1.0,
			"enemies": ["sentry", "sentry", "sentry"],
			"offsets": [Vector2(-240.0, -14.0), Vector2(0.0, -34.0), Vector2(240.0, -14.0)],
			"enemy_configs": [
				{"initial_move": "bolt"},
				{"initial_move": "beam"},
				{"initial_move": "bolt"},
			],
		},
		{
			"id": "slime_boss",
			"name_cn": "中央清淤机",
			"dialogue_cn": "你鞋上的油还在往下淌。清淤机报出湿重：「多出来的这一份，登记在谁名下？」",
			"act": 1,
			"pool": "boss",
			"weight": 1.0,
			"enemies": ["slime_boss"],
			"offsets": [Vector2(0.0, 0.0)],
		},
		{
			"id": "the_guardian",
			"name_cn": "主闸联锁机",
			"dialogue_cn": "你听见闸门背后的齿轮合拢。「下班请出示放行条。值班员已经下班。」",
			"act": 1,
			"pool": "boss",
			"weight": 1.0,
			"enemies": ["the_guardian"],
			"offsets": [Vector2(0.0, -12.0)],
		},
		{
			"id": "hexaghost",
			"name_cn": "六缸热炉",
			"dialogue_cn": "你走近炉口，六个气阀依次开合。值班录音念到最后一班：「本班供暖正常。请背阴区住户自行添衣。」",
			"act": 1,
			"pool": "boss",
			"weight": 1.0,
			"enemies": ["hexaghost"],
			"offsets": [Vector2(0.0, -28.0)],
		},
		{
			"id": "event_mushrooms",
			"name_cn": "培养箱防盗程序",
			"act": 1,
			"pool": "event",
			"weight": 1.0,
			"enemies": ["fungi_beast", "fungi_beast", "fungi_beast"],
			"offsets": [Vector2(-225.0, 14.0), Vector2(0.0, 4.0), Vector2(225.0, 14.0)],
			"bonus_relic": "odd_mushroom",
		},
		{
			"id": "event_dead_adventurer_nob",
			"name_cn": "领工追查",
			"act": 1,
			"pool": "event",
			"weight": 1.0,
			"enemies": ["gremlin_nob"],
			"offsets": [Vector2(0.0, -10.0)],
		},
		{
			"id": "event_dead_adventurer_lagavulin",
			"name_cn": "剪板机重启",
			"act": 1,
			"pool": "event",
			"weight": 1.0,
			"enemies": ["lagavulin"],
			"offsets": [Vector2(0.0, 0.0)],
			"enemy_configs": [
				{"start_awake": true},
			],
		},
		{
			"id": "event_dead_adventurer_sentries",
			"name_cn": "门禁巡查",
			"act": 1,
			"pool": "event",
			"weight": 1.0,
			"enemies": ["sentry", "sentry", "sentry"],
			"offsets": [Vector2(-240.0, -14.0), Vector2(0.0, -34.0), Vector2(240.0, -14.0)],
		},

		# ======================================================================
		# 第二幕：城市（The City）— 弱怪池（前 2 场普通战）
		# ======================================================================
		{
			"id": "spheric_guardian_1",
			"name_cn": "球形闸卫",
			"act": 2,
			"pool": "easy",
			"weight": 2.0,
			"enemies": ["spheric_guardian"],
			"offsets": [Vector2(0.0, -18.0)],
			"enemy_configs": [
				{"starting_block": 40},
			],
		},
		{
			"id": "chosen_1",
			"name_cn": "授权稽查员",
			"act": 2,
			"pool": "easy",
			"weight": 2.0,
			"enemies": ["chosen"],
			"offsets": [Vector2(0.0, -12.0)],
		},
		{
			"id": "shelled_parasite_1",
			"name_cn": "管壁抽吸器",
			"act": 2,
			"pool": "easy",
			"weight": 2.0,
			"enemies": ["shelled_parasite"],
			"offsets": [Vector2(0.0, 8.0)],
			"enemy_configs": [
				{"starting_block": 14},
			],
		},
		{
			"id": "three_byrds",
			"name_cn": "巡线飞行中队",
			"act": 2,
			"pool": "easy",
			"weight": 2.0,
			"enemies": ["byrd", "byrd", "byrd"],
			"offsets": [Vector2(-235.0, -28.0), Vector2(0.0, -48.0), Vector2(235.0, -28.0)],
		},
		{
			"id": "two_thieves",
			"name_cn": "栈桥催收队",
			"act": 2,
			"pool": "easy",
			"weight": 2.0,
			"enemies": ["looter", "mugger"],
			"offsets": [Vector2(-155.0, 4.0), Vector2(155.0, 4.0)],
		},

		# ======================================================================
		# 第二幕：城市（The City）— 强怪池（第 3 场起普通战）
		# ======================================================================
		{
			"id": "chosen_and_byrd",
			"name_cn": "空地联合稽查",
			"act": 2,
			"pool": "hard",
			"weight": 2.0,
			"enemies": ["byrd", "chosen"],
			"offsets": [Vector2(-175.0, -32.0), Vector2(145.0, -10.0)],
		},
		{
			"id": "sentry_and_sphere",
			"name_cn": "双重安检口",
			"act": 2,
			"pool": "hard",
			"weight": 2.0,
			"enemies": ["sentry", "spheric_guardian"],
			"offsets": [Vector2(-180.0, -16.0), Vector2(145.0, -22.0)],
			"enemy_configs": [
				{"initial_move": "bolt"},
				{"starting_block": 40},
			],
		},
		{
			"id": "snake_plant_1",
			"name_cn": "失控的过滤藤床",
			"act": 2,
			"pool": "hard",
			"weight": 6.0,
			"enemies": ["snake_plant"],
			"offsets": [Vector2(0.0, 0.0)],
		},
		{
			"id": "snecko_1",
			"name_cn": "乱序读取器",
			"act": 2,
			"pool": "hard",
			"weight": 4.0,
			"enemies": ["snecko"],
			"offsets": [Vector2(0.0, 0.0)],
		},
		{
			"id": "centurion_and_mystic",
			"name_cn": "武装护运班",
			"act": 2,
			"pool": "hard",
			"weight": 6.0,
			"enemies": ["centurion", "mystic"],
			"offsets": [Vector2(-160.0, 0.0), Vector2(165.0, 0.0)],
		},
		{
			"id": "cultist_and_chosen",
			"name_cn": "布道与稽查",
			"act": 2,
			"pool": "hard",
			"weight": 3.0,
			"enemies": ["cultist", "chosen"],
			"offsets": [Vector2(-165.0, 4.0), Vector2(155.0, -12.0)],
		},
		{
			"id": "three_cultists",
			"name_cn": "流动布道组",
			"act": 2,
			"pool": "hard",
			"weight": 3.0,
			"enemies": ["cultist", "cultist", "cultist"],
			"offsets": [Vector2(-240.0, 6.0), Vector2(0.0, -4.0), Vector2(240.0, 6.0)],
		},
		{
			"id": "shelled_parasite_and_fungi",
			"name_cn": "过滤机组",
			"act": 2,
			"pool": "hard",
			"weight": 3.0,
			"enemies": ["shelled_parasite", "fungi_beast"],
			"offsets": [Vector2(-155.0, 6.0), Vector2(175.0, 14.0)],
			"enemy_configs": [
				{"starting_block": 14},
				{},
			],
		},

		# ======================================================================
		# 第二幕：城市（The City）— 精英 & Boss & 事件战
		# ======================================================================
		{
			"id": "book_of_stabbing_elite",
			"name_cn": "自动针阵",
			"act": 2,
			"pool": "elite",
			"weight": 1.0,
			"enemies": ["book_of_stabbing"],
			"offsets": [Vector2(0.0, -20.0)],
		},
		{
			"id": "slavers_elite",
			"name_cn": "劳务押送班",
			"act": 2,
			"pool": "elite",
			"weight": 1.0,
			"enemies": ["blue_slaver", "taskmaster", "red_slaver"],
			"offsets": [Vector2(-250.0, 6.0), Vector2(0.0, -4.0), Vector2(250.0, 6.0)],
		},
		{
			"id": "gremlin_leader_elite",
			"name_cn": "拆解班调度长",
			"act": 2,
			"pool": "elite",
			"weight": 1.0,
			"enemies": ["mad_gremlin", "sneaky_gremlin", "gremlin_leader"],
			"dynamic_rule": "gremlin_leader",
			"offsets": [Vector2(-275.0, 18.0), Vector2(-95.0, 10.0), Vector2(165.0, -6.0)],
			"enemy_configs": [
				{"is_minion": true},
				{"is_minion": true},
				{},
			],
		},
		{
			"id": "bronze_automaton",
			"name_cn": "核准执行机",
			"dialogue_cn": "你把脸映在铜壳上。执行机递出一张热纸：「你的申诉已经核准。执行仍按原定时间。」",
			"act": 2,
			"pool": "boss",
			"weight": 1.0,
			"enemies": ["bronze_automaton"],
			"offsets": [Vector2(0.0, -10.0)],
		},
		{
			"id": "the_collector",
			"name_cn": "资产追缴官",
			"dialogue_cn": "追缴官把一截沾汗的表带摊在你面前。「表归了工厂。你看，戴过它的这一圈皮肤，也在折旧单上。」",
			"act": 2,
			"pool": "boss",
			"weight": 1.0,
			"enemies": ["the_collector"],
			"offsets": [Vector2(120.0, -16.0)],
		},
		{
			"id": "the_champ",
			"name_cn": "公开验收员",
			"dialogue_cn": "你听见验收员轻叩话筒。「请站到白线内。上一位留下的凹痕，摄影时麻烦你挡一下。」",
			"act": 2,
			"pool": "boss",
			"weight": 1.0,
			"enemies": ["the_champ"],
			"offsets": [Vector2(0.0, -10.0)],
		},
		{
			"id": "event_masked_bandits",
			"name_cn": "红面罩收费站",
			"act": 2,
			"pool": "event",
			"weight": 1.0,
			"enemies": ["pointy", "romeo", "bear"],
			"offsets": [Vector2(-240.0, 12.0), Vector2(0.0, 2.0), Vector2(240.0, -4.0)],
			"bonus_relic": "red_mask",
		},
		{
			"id": "event_colosseum_slavers",
			"name_cn": "验收场首轮",
			"act": 2,
			"pool": "event",
			"weight": 1.0,
			"enemies": ["blue_slaver", "red_slaver"],
			"offsets": [Vector2(-165.0, 4.0), Vector2(165.0, 4.0)],
		},
		{
			"id": "event_colosseum_nobs",
			"name_cn": "验收场加演",
			"act": 2,
			"pool": "event",
			"weight": 1.0,
			"enemies": ["taskmaster", "gremlin_nob"],
			"offsets": [Vector2(-180.0, 6.0), Vector2(165.0, -10.0)],
		},

		# ======================================================================
		# 第三幕：深处（The Beyond）— 弱怪池（前 2 场普通战）
		# ======================================================================
		{
			"id": "three_darklings",
			"name_cn": "并联维护组",
			"act": 3,
			"pool": "easy",
			"weight": 2.0,
			"enemies": ["darkling", "darkling", "darkling"],
			"offsets": [Vector2(-250.0, 12.0), Vector2(0.0, -2.0), Vector2(250.0, 12.0)],
		},
		{
			"id": "orb_walker_1",
			"name_cn": "球舱巡检机",
			"act": 3,
			"pool": "easy",
			"weight": 2.0,
			"enemies": ["orb_walker"],
			"offsets": [Vector2(0.0, 0.0)],
		},
		{
			"id": "three_shapes",
			"name_cn": "三联清场设备",
			"act": 3,
			"pool": "easy",
			"weight": 2.0,
			"enemies": ["repulsor", "spiker", "exploder"],
			"dynamic_rule": "three_shapes",
			"offsets": [Vector2(-235.0, -16.0), Vector2(0.0, -28.0), Vector2(235.0, -16.0)],
		},

		# ======================================================================
		# 第三幕：深处（The Beyond）— 强怪池（第 3 场起普通战）
		# ======================================================================
		{
			"id": "spire_growth_1",
			"name_cn": "跨层管束",
			"act": 3,
			"pool": "hard",
			"weight": 1.0,
			"enemies": ["spire_growth"],
			"offsets": [Vector2(0.0, -6.0)],
		},
		{
			"id": "transient_1",
			"name_cn": "限时清场机",
			"act": 3,
			"pool": "hard",
			"weight": 1.0,
			"enemies": ["transient"],
			"offsets": [Vector2(0.0, -16.0)],
		},
		{
			"id": "four_shapes",
			"name_cn": "四联清场设备",
			"act": 3,
			"pool": "hard",
			"weight": 1.0,
			"enemies": ["repulsor", "spiker", "exploder", "repulsor"],
			"dynamic_rule": "four_shapes",
			"offsets": [
				Vector2(-285.0, -14.0),
				Vector2(-95.0, -32.0),
				Vector2(95.0, -14.0),
				Vector2(285.0, -32.0),
			],
		},
		{
			"id": "maw_1",
			"name_cn": "粗料破碎机",
			"act": 3,
			"pool": "hard",
			"weight": 1.0,
			"enemies": ["maw"],
			"offsets": [Vector2(0.0, -18.0)],
		},
		{
			"id": "sphere_and_two_shapes",
			"name_cn": "闸口清场队",
			"act": 3,
			"pool": "hard",
			"weight": 1.0,
			"enemies": ["repulsor", "exploder", "spheric_guardian"],
			"dynamic_rule": "sphere_and_two_shapes",
			"offsets": [Vector2(-250.0, -18.0), Vector2(-45.0, -28.0), Vector2(205.0, -22.0)],
			"enemy_configs": [
				{},
				{},
				{"starting_block": 40},
			],
		},
		{
			"id": "jaw_worm_horde",
			"name_cn": "泵站联合巡检",
			"act": 3,
			"pool": "hard",
			"weight": 1.0,
			"enemies": ["jaw_worm", "jaw_worm", "jaw_worm"],
			"offsets": [Vector2(-265.0, 14.0), Vector2(0.0, 2.0), Vector2(265.0, 14.0)],
			"enemy_configs": [
				{"hard_mode_bellow": true},
				{"hard_mode_bellow": true},
				{"hard_mode_bellow": true},
			],
		},
		{
			"id": "three_darklings_hard",
			"name_cn": "并联抢修组",
			"act": 3,
			"pool": "hard",
			"weight": 1.0,
			"enemies": ["darkling", "darkling", "darkling"],
			"offsets": [Vector2(-250.0, 12.0), Vector2(0.0, -2.0), Vector2(250.0, 12.0)],
		},
		{
			"id": "writhing_mass_1",
			"name_cn": "废料分选总成",
			"act": 3,
			"pool": "hard",
			"weight": 1.0,
			"enemies": ["writhing_mass"],
			"offsets": [Vector2(0.0, 0.0)],
		},

		# ======================================================================
		# 第三幕：深处（The Beyond）— 精英 & Boss & 事件战
		# ======================================================================
		{
			"id": "giant_head_elite",
			"name_cn": "首家族计时台",
			"act": 3,
			"pool": "elite",
			"weight": 1.0,
			"enemies": ["giant_head"],
			"offsets": [Vector2(0.0, -12.0)],
		},
		{
			"id": "nemesis_elite",
			"name_cn": "强制清退员",
			"act": 3,
			"pool": "elite",
			"weight": 1.0,
			"enemies": ["nemesis"],
			"offsets": [Vector2(0.0, -22.0)],
		},
		{
			"id": "reptomancer_elite",
			"name_cn": "刀具调度机",
			"act": 3,
			"pool": "elite",
			"weight": 1.0,
			"enemies": ["dagger", "reptomancer", "dagger"],
			"offsets": [Vector2(-215.0, -52.0), Vector2(0.0, -6.0), Vector2(215.0, -52.0)],
			"enemy_configs": [
				{"is_minion": true},
				{},
				{"is_minion": true},
			],
		},
		{
			"id": "awakened_one",
			"name_cn": "替班代签机",
			"dialogue_cn": "你看见两名见证人按住同一张纸。代签机伸出一支磨秃的笔：「当事人缺席。照例，用他昨天的签名。」",
			"act": 3,
			"pool": "boss",
			"weight": 1.0,
			"enemies": ["cultist", "cultist", "awakened_one"],
			"offsets": [Vector2(-295.0, 12.0), Vector2(-115.0, 4.0), Vector2(180.0, -14.0)],
		},
		{
			"id": "time_eater",
			"name_cn": "工时仲裁官",
			"dialogue_cn": "仲裁官把两只表推到你面前。「进厂按快的那只，出厂按慢的。你觉得哪里有误？」",
			"act": 3,
			"pool": "boss",
			"weight": 1.0,
			"enemies": ["time_eater"],
			"offsets": [Vector2(0.0, -12.0)],
		},
		{
			"id": "donu_and_deca",
			"name_cn": "配电与防务双签",
			"dialogue_cn": "你面前响起两声盖章声。配电席说「请防务席负责」，防务席把刚盖好的纸递了回去。",
			"act": 3,
			"pool": "boss",
			"weight": 1.0,
			"enemies": ["deca", "donu"],
			"offsets": [Vector2(-190.0, -6.0), Vector2(190.0, -6.0)],
		},
		{
			"id": "event_two_orb_walkers",
			"name_cn": "两台球舱巡检机",
			"act": 3,
			"pool": "event",
			"weight": 1.0,
			"enemies": ["orb_walker", "orb_walker"],
			"offsets": [Vector2(-180.0, 0.0), Vector2(180.0, 0.0)],
		},
		{
			"id": "event_mysterious_sphere",
			"name_cn": "运输舱安保复位",
			"act": 3,
			"pool": "event",
			"weight": 1.0,
			"enemies": ["orb_walker", "orb_walker"],
			"offsets": [Vector2(-180.0, 0.0), Vector2(180.0, 0.0)],
			"reward_relic_tier": STS.RelicTier.RARE,
		},
		{
			"id": "event_mind_bloom_boss",
			"name_cn": "底层交战记录",
			"act": 3,
			"pool": "event",
			"weight": 1.0,
			"enemies": ["the_guardian"],
			"dynamic_rule": "mind_bloom_boss",
			"offsets": [Vector2(0.0, -12.0)],
		},

		# ======================================================================
		# 第四幕：终幕（The Ending）— 精英 & 最终 Boss
		# ======================================================================
		{
			"id": "shield_and_spear",
			"name_cn": "教皇近卫队",
			"act": 4,
			"pool": "elite",
			"weight": 1.0,
			"enemies": ["spire_shield", "spire_spear"],
			"offsets": [Vector2(-1120.0, -18.0), Vector2(120.0, -18.0)],
			"surrounded": true,
			"enemy_configs": [
				{"side": "left", "is_behind_player": false},
				{"side": "right", "is_behind_player": true},
			],
		},
		{
			"id": "corrupt_heart",
			"name_cn": "教皇 · 塔的终产者",
			"dialogue_cn": "你看见教皇按住磁带机，西西弗斯的旧录音断在半口气上。他用自己的声音说：「把这一截剪去。明早宣读时，他就同意了。」",
			"act": 4,
			"pool": "boss",
			"weight": 1.0,
			"enemies": ["corrupt_heart"],
			"offsets": [Vector2(0.0, -24.0)],
		},
	])

	_register_room_encounters(registry)


static func _register_room_encounters(registry: Node) -> void:
	var attack: int = STS.IntentType.ATTACK
	var defend: int = STS.IntentType.DEFEND
	var buff: int = STS.IntentType.BUFF
	# These sprites already belong to the tower; room-specific units have separate stats and intents.
	for unit: Dictionary in [
		{"id":"room_patrol", "name_cn":"巡线哨兵", "sprite_id":"red_louse", "hp_min":12, "moves":{
			"room_hit":{"type":attack, "name_cn":"突击", "damage":4}}},
		{"id":"room_marksman", "name_cn":"高台射手", "sprite_id":"blue_slaver", "hp_min":18, "moves":{
			"charging":{"type":buff, "name_cn":"架枪瞄准"},
			"room_snipe":{"type":attack, "name_cn":"蓄力狙击", "damage":14}}},
		{"id":"room_support", "name_cn":"护阵技师", "sprite_id":"shield_gremlin", "hp_min":15, "moves":{
			"room_cover":{"type":defend, "name_cn":"为队友供盾", "block":7},
			"room_probe":{"type":attack, "name_cn":"试探打击", "damage":3}}},
		{"id":"room_mirror", "name_cn":"蓄能镜组", "sprite_id":"spheric_guardian", "hp_min":9, "is_minion":true,
			"moves":{"room_feed":{"type":buff, "name_cn":"维持聚焦"}}},
		{"id":"room_relay", "name_cn":"护盾中继", "sprite_id":"orb_walker", "hp_min":14, "is_minion":true,
			"moves":{"room_wait":{"type":buff, "name_cn":"中继充能"}, "room_link":{"type":defend, "name_cn":"向首领输送格挡", "block":18}}},
	]:
		unit.hp_max = unit.hp_min
		registry.register_enemy(unit)
	for act: int in range(1, 4):
		for variant: Dictionary in [
			{"id":"pressure", "name_cn":"高台压制", "enemies":["room_patrol", "room_marksman"]},
			{"id":"waves", "name_cn":"两波围攻", "enemies":["room_patrol", "room_patrol"], "reinforcements":["room_patrol", "room_patrol"]},
			{"id":"guard", "name_cn":"支援护阵", "enemies":["room_patrol", "room_support"]},
		]:
			var id: String = "grid_%s_%d" % [variant.id, act]
			var enc: Dictionary = variant.duplicate(true)
			enc.id = id
			enc.act = act
			enc.pool = "grid"
			registry.register_encounter(id, enc)


## 返回每幕弱怪池（easy）持续的普通战斗次数（Act 1 为前 3 场，Act 2/3 为前 2 场）。
static func get_easy_pool_count(act: int) -> int:
	if act <= 1:
		return 3
	if act <= 3:
		return 2
	return 0


## 根据权重抽取一场遭遇，自动规避最近遇过的遭遇（遵循原版最近 2 场普通/上 1 场精英不重复规则）。
static func roll_encounter(
	registry: Node,
	act: int,
	pool: String,
	rng: SpireRng,
	recent_ids: Array[String] = [],
	resolve_enemies: bool = true,
	tower_floor: int = 0
) -> Dictionary:
	if registry == null or not registry.has_method("get_encounters_by_pool"):
		return {}
	var raw_list: Variant = registry.call("get_encounters_by_pool", act, pool, tower_floor)
	if not (raw_list is Array):
		return {}
	var all_list: Array[Dictionary] = []
	for item: Variant in raw_list as Array:
		if item is Dictionary:
			all_list.append(item as Dictionary)
	if all_list.is_empty():
		return {}

	var avoid_count: int = 1 if pool == "elite" else 2
	var avoid_ids: Array[String] = []
	var start_idx: int = maxi(0, recent_ids.size() - avoid_count)
	for i: int in range(start_idx, recent_ids.size()):
		avoid_ids.append(recent_ids[i])

	var candidates: Array = []
	var weights: Array = []
	for enc: Dictionary in all_list:
		var eid: String = str(enc.get("id", ""))
		if avoid_ids.has(eid):
			continue
		candidates.append(enc)
		weights.append(maxf(0.01, float(enc.get("weight", 1.0))))

	if candidates.is_empty():
		for enc: Dictionary in all_list:
			candidates.append(enc)
			weights.append(maxf(0.01, float(enc.get("weight", 1.0))))

	var picked: Variant = rng.weighted_pick(candidates, weights) if rng != null else candidates[0]
	if not (picked is Dictionary):
		return {}
	var result: Dictionary = (picked as Dictionary).duplicate(true)
	if resolve_enemies:
		result["enemies"] = resolve_enemy_list(result, rng)
	return result


## 解析含动态随机组合（dynamic_rule）的遭遇敌人 ID 列表。
static func resolve_enemy_list(encounter: Dictionary, rng: SpireRng) -> Array[String]:
	var fallback: Array[String] = []
	var raw_enemies: Variant = encounter.get("enemies", [])
	if raw_enemies is Array:
		for item: Variant in raw_enemies as Array:
			fallback.append(str(item))
	if rng == null:
		return fallback

	var rule: String = str(encounter.get("dynamic_rule", ""))
	match rule:
		"two_louse":
			return [_pick_louse(rng), _pick_louse(rng)]
		"three_louse":
			return [_pick_louse(rng), _pick_louse(rng), _pick_louse(rng)]
		"small_slimes":
			if rng.chance(0.5):
				return ["spike_slime_s", "acid_slime_m"]
			return ["acid_slime_s", "spike_slime_m"]
		"large_slime":
			return ["acid_slime_l" if rng.chance(0.5) else "spike_slime_l"]
		"gremlin_gang":
			var bag: Array = [
				"mad_gremlin", "mad_gremlin",
				"sneaky_gremlin", "sneaky_gremlin",
				"fat_gremlin", "fat_gremlin",
				"shield_gremlin", "gremlin_wizard",
			]
			rng.shuffle_array(bag)
			var out: Array[String] = []
			for i: int in range(4):
				out.append(str(bag[i]))
			return out
		"exordium_thugs":
			var weak_pool: Array = ["red_louse", "green_louse", "acid_slime_m", "spike_slime_m"]
			var strong_pool: Array = ["blue_slaver", "red_slaver", "looter", "cultist"]
			return [str(rng.pick(weak_pool)), str(rng.pick(strong_pool))]
		"exordium_wildlife":
			var first_pool: Array = ["fungi_beast", "jaw_worm"]
			var second_pool: Array = ["red_louse", "green_louse", "acid_slime_m", "spike_slime_m"]
			return [str(rng.pick(first_pool)), str(rng.pick(second_pool))]
		"gremlin_leader":
			var g_pool: Array = ["mad_gremlin", "sneaky_gremlin", "fat_gremlin", "shield_gremlin", "gremlin_wizard"]
			return [str(rng.pick(g_pool)), str(rng.pick(g_pool)), "gremlin_leader"]
		"three_shapes":
			return _roll_shapes(3, rng)
		"four_shapes":
			return _roll_shapes(4, rng)
		"sphere_and_two_shapes":
			var s2: Array[String] = _roll_shapes(2, rng)
			s2.append("spheric_guardian")
			return s2
		"mind_bloom_boss":
			var bosses: Array = ["slime_boss", "the_guardian", "hexaghost"]
			return [str(rng.pick(bosses))]
	return fallback


static func _pick_louse(rng: SpireRng) -> String:
	return "red_louse" if rng.chance(0.5) else "green_louse"


static func _roll_shapes(count: int, rng: SpireRng) -> Array[String]:
	var bag: Array = ["repulsor", "repulsor", "exploder", "exploder", "spiker", "spiker"]
	rng.shuffle_array(bag)
	var out: Array[String] = []
	var n: int = mini(count, bag.size())
	for i: int in range(n):
		out.append(str(bag[i]))
	return out
