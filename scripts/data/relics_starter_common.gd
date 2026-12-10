extends RefCounted
## 初始遗物（4）、特殊/事件遗物（18）、普通遗物（36），合计 58 件。
## 初始遗物 ID 与 STS.CHARACTER_STARTING_RELIC 严格一致。


static func register(registry: Node) -> void:
	registry.register_relics(_get_starter_relics())
	registry.register_relics(_get_special_relics())
	registry.register_relics(_get_common_relics())


static func _get_starter_relics() -> Array:
	var t: int = STS.RelicTier.STARTER
	return [
		{
			"id": "burning_blood",
			"name_cn": "余热回收泵",
			"name_en": "Burning Blood",
			"tier": t,
			"character_lock": STS.CharacterClass.IRONCLAD,
			"description_cn": "在战斗结束时，回复 6 点生命。",
			"flavor_cn": "你摸到回流管上的焊疤。上次检修的人在旁边刻了日期，签名那一格留给工头。",
			"hooks": {
				"on_victory": [
					{"op": "heal", "amount": 6, "target": "self"},
				],
			},
		},
		{
			"id": "ring_of_the_snake",
			"name_cn": "快拆刀架",
			"name_en": "Ring of the Snake",
			"tier": t,
			"character_lock": STS.CharacterClass.SILENT,
			"description_cn": "在每场战斗开始时，额外抽 2 张牌。",
			"flavor_cn": "你闭着眼也能摸出刀柄朝哪边。S-07 留在槽底的刻痕，戴着夜班发的厚手套也认得出。",
			"hooks": {
				"passive": {"draw_turn_1": 2},
			},
		},
		{
			"id": "r02_calibration_seal",
			"name_cn": "旗舰校准环",
			"name_en": "Flagship Calibration Ring",
			"tier": t,
			"character_lock": STS.CharacterClass.DEFECT,
			"description_cn": "每场战斗首次部署子机时，获得 2 点格挡。",
			"flavor_cn": "她把茶杯挪开半寸。校准环恰好在空出的碟边落下了一圈绿光。",
		},
		{
			"id": "cracked_core",
			"name_cn": "开裂的电弧芯",
			"name_en": "Cracked Core",
			"tier": t,
			"character_lock": STS.CharacterClass.DEFECT,
			"description_cn": "在每场战斗开始时，生成 1 个电弧充能模块。",
			"flavor_cn": "你的指尖停在旧焊点前。M-21 给裂芯单独牵了地线，线鼻子是从自己的衣扣上剪的。",
			"hooks": {
				"on_combat_start": [
					{"op": "channel_orb", "orb_type": STS.OrbType.LIGHTNING, "amount": 1},
				],
			},
		},
		{
			"id": "pure_water",
			"name_cn": "隔离供能管",
			"name_en": "Pure Water",
			"tier": t,
			"character_lock": STS.CharacterClass.WATCHER,
			"description_cn": "在每场战斗开始时，将 1 张应急电源加入你的手牌。",
			"flavor_cn": "你用袖口擦开管壁的纵槽。两路电隔得清清楚楚，绝缘检验日期却连最后一位也磨平了。",
			"hooks": {
				"on_combat_start_post_draw": [
					{"op": "add_card_hand", "card_id": "miracle", "amount": 1},
				],
			},
		},
	]


static func _get_special_relics() -> Array:
	var t: int = STS.RelicTier.SPECIAL
	return [
		{
			"id": "graft_carapace", "name_cn": "共生骨甲", "name_en": "Symbiotic Carapace",
			"tier": t, "description_cn": "战斗开始时获得 5 层多层护甲。首回合少抽 1 张牌。",
			"flavor_cn": "你系紧背扣，最外层的薄骨跟着轻轻一缩。移交单的品类在“耗材”和“活体”之间改过两回。",
			"hooks": {
				"on_combat_start": [{"op":"apply_power", "power_id":"plated_armor", "amount":5, "target":"self"}],
				"passive": {"draw_turn_1": -1},
			},
		},
		{
			"id": "neows_lament",
			"name_cn": "西西弗斯联络频段",
			"name_en": "Neow's Lament",
			"tier": t,
			"has_counter": true,
			"default_counter": 3,
			"description_cn": "你接下来 3 场战斗中的所有敌人初始生命值变为 1。",
			"flavor_cn": "你拧开塔底拷下来的值班录音。西西弗斯念完哨卡频率，留了几秒空白，够你答一声收到。",
			"hooks": {
				"on_combat_start": [
					{"op": "custom", "handler": "neows_lament", "params": {"charges": 3}},
				],
			},
		},
		{
			"id": "golden_idol",
			"name_cn": "审批金章",
			"name_en": "Golden Idol",
			"tier": t,
			"description_cn": "敌人掉落的信用点增加 25%。",
			"flavor_cn": "你按下金章，磅单上的废铁有了物主。铁还在原地，搬铁的人得从侧门出去。",
			"hooks": {
				"passive": {"combat_gold_mult": 1.25},
			},
		},
		{
			"id": "bloody_idol",
			"name_cn": "补偿金章",
			"name_en": "Bloody Idol",
			"tier": t,
			"replaces_relic": "golden_idol",
			"description_cn": "替换审批金章。每当你获得信用点时，回复 5 点生命。",
			"flavor_cn": "你揭开印泥盖，边沿硬得起了皮。伤亡补偿栏里铅笔写的金额，指腹一擦就淡了。",
			"hooks": {
				"passive": {"heal_on_gold_gain": 5},
			},
		},
		{
			"id": "odd_mushroom",
			"name_cn": "镇痛菌株",
			"name_en": "Odd Mushroom",
			"tier": t,
			"description_cn": "当你处于易伤状态时，额外受到的伤害由 50% 降至 25%。",
			"flavor_cn": "你扒开旧滤芯背面的棉絮，菌褶间还夹着送检签。化验室催款的戳比菌株的名字更清楚。",
			"hooks": {
				"passive": {"player_vulnerable_mult": 1.25},
			},
		},
		{
			"id": "necronomicon",
			"name_cn": "追收账簿",
			"name_en": "Necronomicon",
			"tier": t,
			"description_cn": "每回合你打出的第一张耗能大于或等于 2 的攻击牌会打出两次。拾取时获得 1 张思想钢印牌。",
			"flavor_cn": "你签收征收令，蓝色复写纸随手带走了你的签名。翻到下一联，它已经躺在欠款人那格。",
			"hooks": {
				"on_attack_play": [
					{"op": "custom", "handler": "necronomicon", "params": {"min_cost": 2}},
				],
				"on_pickup": [
					{"op": "custom", "handler": "add_necronomicurse", "params": {}},
				],
			},
		},
		{
			"id": "enchiridion",
			"name_cn": "班组手册",
			"name_en": "Enchiridion",
			"tier": t,
			"description_cn": "在每场战斗开始时，将 1 张随机能力牌加入你的手牌，其本回合耗能变为 0。",
			"flavor_cn": "你循着油手印翻到卷边的一页，装配次序全挤在页脚。工长印在扉页的致辞倒是很干净。",
			"hooks": {
				"on_combat_start_post_draw": [
					{"op": "custom", "handler": "enchiridion", "params": {}},
				],
			},
		},
		{
			"id": "nilrys_codex",
			"name_cn": "夜班增刊",
			"name_en": "Nilry's Codex",
			"tier": t,
			"description_cn": "在每回合结束时，你可以从 3 张随机牌中选择 1 张洗入你的抽牌堆。",
			"flavor_cn": "夜班印刷机留给你一页偏斜的增刊。正式版挖掉的那道工序，在这张废纸上刚好印全。",
			"hooks": {
				"on_player_turn_end": [
					{"op": "discover_card", "pool": "class", "choices": 3, "amount": 1, "to_pile": "draw"},
				],
			},
		},
		{
			"id": "red_mask",
			"name_cn": "戒严面罩",
			"name_en": "Red Mask",
			"tier": t,
			"description_cn": "在每场战斗开始时，给予所有敌人 1 层虚弱。",
			"flavor_cn": "你戴上面罩，呼气凝在两道窄缝间。征收队的领用戳印在里侧，旁人只看得见你的眼睛。",
			"hooks": {
				"on_combat_start": [
					{"op": "apply_power_all", "power_id": "weak", "amount": 1, "target": "all_enemies"},
				],
			},
		},
		{
			"id": "ssserpent_head",
			"name_cn": "查验员证",
			"name_en": "Ssserpent Head",
			"tier": t,
			"description_cn": "每当你进入一个事件房（旧路线为未知房间）时，获得 50 信用点。",
			"flavor_cn": "你把查验员证在门边一晃，终端吐出一叠过路费存根。上面全是别人的名字，收款栏里却只有你的工号。",
			"hooks": {
				"on_enter_room": [
					{"op": "custom", "handler": "ssserpent_head", "params": {"gold": 50}},
				],
			},
		},
		{
			"id": "cultist_headpiece",
			"name_cn": "广播员头盔",
			"name_en": "Cultist Headpiece",
			"tier": t,
			"description_cn": "每场战斗开始时，广播员头盔会发出报到声。",
			"flavor_cn": "你还没报到，走廊尽头先响起你清嗓子的声音。通话键卡住了，广播记录里这也算出勤。",
			"hooks": {
				"on_combat_start": [
					{"op": "custom", "handler": "cultist_headpiece", "params": {}},
				],
			},
		},
		{
			"id": "face_of_cleric",
			"name_cn": "医务胸牌",
			"name_en": "Face of Cleric",
			"tier": t,
			"description_cn": "每场战斗结束后，最大生命值提高 1 点。",
			"flavor_cn": "你翻过白银时代的医务胸牌，指甲落进一道细痕。交班人每送走一张病床就划一道，划满了便换面。",
			"hooks": {
				"on_victory": [
					{"op": "increase_max_hp", "amount": 1},
				],
			},
		},
		{
			"id": "gremlin_visage",
			"name_cn": "故障面罩",
			"name_en": "Gremlin Visage",
			"tier": t,
			"description_cn": "在每场战斗开始时，获得 1 层虚弱。",
			"flavor_cn": "黄灯在你鼻梁上闪了一路。检修贴纸的“已受理”被划掉，改成了“已见黄灯”。",
			"hooks": {
				"on_combat_start": [
					{"op": "apply_power", "power_id": "weak", "amount": 1, "target": "self"},
				],
			},
		},
		{
			"id": "nloths_hungry_face",
			"name_cn": "扣押通知",
			"name_en": "N'loth's Hungry Face",
			"tier": t,
			"description_cn": "你打开的下一个非首领物资箱将是空的。",
			"flavor_cn": "你掀开箱盖，仓储署的红单贴在空底板上。前一位领取人签字太用力，笔痕一直陷进木头里。",
			"hooks": {
				"on_chest_open": [
					{"op": "custom", "handler": "nloths_hungry_face", "params": {}},
				],
			},
		},
		{
			"id": "mutagenic_strength",
			"name_cn": "临时增压管",
			"name_en": "Mutagenic Strength",
			"tier": t,
			"description_cn": "在每场战斗开始时，获得 3 点力量。在你的第 1 回合结束时，失去 3 点力量。",
			"flavor_cn": "你转动管夹，看见交班前卸压的字样。夜班改点的贴条把“前”字遮了一半。",
			"hooks": {
				"on_combat_start": [
					{"op": "apply_power", "power_id": "strength", "amount": 3, "target": "self", "temp_lose_at_end_turn": true},
				],
			},
		},
		{
			"id": "mark_of_the_bloom",
			"name_cn": "拒修钢印",
			"name_en": "Mark of the Bloom",
			"tier": t,
			"description_cn": "你无法再回复生命值。",
			"flavor_cn": "你把拒修章从机壳上刮下来一角。终端隔着剩下的半个印，照样吐回了你的工单。",
			"hooks": {
				"passive": {"no_healing": true},
			},
		},
		{
			"id": "spirit_poop",
			"name_cn": "模具废渣",
			"name_en": "Spirit Poop",
			"tier": t,
			"description_cn": "没有可回收的零件。",
			"flavor_cn": "你抖开装焦渣的袋子，回收站的退件章掉了一地红粉。袋口用的还是送去时那根棉线。",
			"hooks": {
				"passive": {"score_delta": -1},
			},
		},
		{
			"id": "warped_tongs",
			"name_cn": "偏口焊钳",
			"name_en": "Warped Tongs",
			"tier": t,
			"description_cn": "在你的回合开始时，随机升级你手中的 1 张牌（仅限本场战斗）。",
			"flavor_cn": "你把偏口伸进护罩，钳尖恰好碰到埋在背面的螺母。质检给这处弯折画了红圈，维修班在圈里留了个油手印。",
			"hooks": {
				"on_player_turn_start": [
					{"op": "upgrade_hand_random", "amount": 1},
				],
			},
		},
		{
			"id": "circlet",
			"name_cn": "多余垫圈",
			"name_en": "Circlet",
			"tier": t,
			"has_counter": true,
			"default_counter": 1,
			"description_cn": "当遗物库存耗尽时领取，可重复获得。",
			"flavor_cn": "盘点结束，你在空货架底下捡到一枚垫圈。要它入账，得先把盖章的人叫回来。",
			"hooks": {},
		},
	]


static func _get_common_relics() -> Array:
	var t: int = STS.RelicTier.COMMON
	return [
		{
			"id": "akabeko",
			"name_cn": "首发增压器",
			"name_en": "Akabeko",
			"tier": t,
			"description_cn": "在每场战斗中，你的第一张攻击牌额外造成 8 点伤害。",
			"flavor_cn": "你压住冷启动手柄，针阀合拢时像有人轻轻咂了一下嘴。旧工位在这里贴了块布，怕吵醒交班的人。",
			"hooks": {
				"on_combat_start": [
					{"op": "apply_power", "power_id": "vigor", "amount": 8, "target": "self"},
				],
			},
		},
		{
			"id": "anchor",
			"name_cn": "地锚",
			"name_en": "Anchor",
			"tier": t,
			"description_cn": "在每场战斗开始时，获得 10 点格挡。",
			"flavor_cn": "你脚下传来一声闷响，四只膨胀爪已经吃住楼板。上一班绕着底座画的白圈只挪了半指宽。",
			"hooks": {
				"on_combat_start": [
					{"op": "block", "amount": 10, "target": "self", "unmodified": true},
				],
			},
		},
		{
			"id": "ancient_tea_set",
			"name_cn": "值班搪瓷杯",
			"name_en": "Ancient Tea Set",
			"tier": t,
			"description_cn": "每当你进入维修工作台，下一场战斗开始时额外获得 2 点能量。",
			"flavor_cn": "你喝到杯底，搪瓷露出三个工号。断电那晚的值班表也只有一张桌子。",
			"hooks": {
				"on_enter_room": [
					{"op": "custom", "handler": "ancient_tea_set_arm", "params": {}},
				],
				"on_combat_start": [
					{"op": "custom", "handler": "ancient_tea_set_trigger", "params": {"energy": 2}},
				],
			},
		},
		{
			"id": "art_of_war",
			"name_cn": "节能规程",
			"name_en": "Art of War",
			"tier": t,
			"description_cn": "如果你在回合内没有打出任何攻击牌，下回合开始时额外获得 1 点能量。",
			"flavor_cn": "你读到节能规程的待机条款，那页书脊软得一摊就平。有人用铅笔算过这里够不够喝一口水。",
			"hooks": {
				"on_player_turn_end": [
					{"op": "custom", "handler": "art_of_war", "params": {"energy": 1}},
				],
			},
		},
		{
			"id": "bag_of_marbles",
			"name_cn": "散装轴珠",
			"name_en": "Bag of Marbles",
			"tier": t,
			"description_cn": "在每场战斗开始时，给予所有敌人 1 层易伤。",
			"flavor_cn": "你接过纸袋，一颗轴珠从裂角滑出去。隔着走廊，你听见它在那块向来报作水平的地板上越滚越快。",
			"hooks": {
				"on_combat_start": [
					{"op": "apply_power_all", "power_id": "vulnerable", "amount": 1, "target": "all_enemies"},
				],
			},
		},
		{
			"id": "bag_of_preparation",
			"name_cn": "速取背袋",
			"name_en": "Bag of Preparation",
			"tier": t,
			"description_cn": "在每场战斗开始时，额外抽 2 张牌。",
			"flavor_cn": "你往最浅的袋口一探，指尖先碰到扳手的旧轮廓。它丢了很久，背袋还记着开工的顺序。",
			"hooks": {
				"passive": {"draw_turn_1": 2},
			},
		},
		{
			"id": "blood_vial",
			"name_cn": "补液安瓿",
			"name_en": "Blood Vial",
			"tier": t,
			"description_cn": "在每场战斗开始时，回复 2 点生命。",
			"flavor_cn": "你旋下安瓿盖，封条从补液记录中间裂开。一半留给医务站，另一半粘在你的拇指上。",
			"hooks": {
				"on_combat_start": [
					{"op": "heal", "amount": 2, "target": "self"},
				],
			},
		},
		{
			"id": "bronze_scales",
			"name_cn": "铜刺护片",
			"name_en": "Bronze Scales",
			"tier": t,
			"description_cn": "每场战斗开始时获得 3 层反击装甲（受到攻击时反击 3 点伤害）。",
			"flavor_cn": "你摸过铜片贴身的一面，毛刺都磨净了。折过去的三个倒钩，打磨的人特意留了手。",
			"hooks": {
				"on_combat_start": [
					{"op": "apply_power", "power_id": "thorns", "amount": 3, "target": "self"},
				],
			},
		},
		{
			"id": "centennial_puzzle",
			"name_cn": "应急拆解盒",
			"name_en": "Centennial Puzzle",
			"tier": t,
			"description_cn": "每场战斗中，当你首次失去生命值时，抽 3 张牌。",
			"flavor_cn": "你托起凹下去的盖板，三张应急单从夹层里滑出来。印在最上头的第一步是找到这个盒子。",
			"hooks": {
				"on_hp_loss": [
					{"op": "custom", "handler": "centennial_puzzle", "params": {"draw": 3}},
				],
			},
		},
		{
			"id": "ceramic_fish",
			"name_cn": "登记代币",
			"name_en": "Ceramic Fish",
			"tier": t,
			"description_cn": "每当你将一张牌加入牌组时，获得 9 信用点。",
			"flavor_cn": "你用拇指拓出代币上的鱼鳞。冲床缺了一齿，财务就认这条缺鳞的鱼。",
			"hooks": {
				"on_card_added": [
					{"op": "gain_gold", "amount": 9},
				],
			},
		},
		{
			"id": "dream_catcher",
			"name_cn": "睡眠记录仪",
			"name_en": "Dream Catcher",
			"tier": t,
			"description_cn": "每当你在维修工作台休整时，可以额外选择将 1 张牌加入牌组。",
			"flavor_cn": "你醒来时，记录仪的纸带还垂在床边。梦里那阵漫长的雨，在交班记录上只算接触不良。",
			"hooks": {
				"on_rest": [
					{"op": "custom", "handler": "dream_catcher", "params": {}},
				],
			},
		},
		{
			"id": "happy_flower",
			"name_cn": "三拍发电机",
			"name_en": "Happy Flower",
			"tier": t,
			"has_counter": true,
			"default_counter": 0,
			"description_cn": "每 3 个回合，在回合开始时额外获得 1 点能量。",
			"flavor_cn": "你听着发条走完三拍，表针终于偏了一下。检定员在表盘下画了朵花，正开在那道刻度上。",
			"hooks": {
				"on_player_turn_start": [
					{"op": "custom", "handler": "happy_flower", "params": {"interval": 3, "energy": 1}},
				],
			},
		},
		{
			"id": "juzu_bracelet",
			"name_cn": "安检豁免证",
			"name_en": "Juzu Bracelet",
			"tier": t,
			"description_cn": "旧路线上的未知房间不会触发普通战斗。",
			"flavor_cn": "你递出豁免证，整班人的脚步忽然齐了。安检员低头认章的工夫，谁也不愿落在最后。",
			"hooks": {
				"passive": {"no_event_monsters": true},
			},
		},
		{
			"id": "lantern",
			"name_cn": "交班提灯",
			"name_en": "Lantern",
			"tier": t,
			"description_cn": "在每场战斗的第 1 回合额外获得 1 点能量。",
			"flavor_cn": "你掀盖时灯先亮了一下，盖缝里多焊了一对电极。上夜班的人把火柴留给了接班的。",
			"hooks": {
				"on_combat_start": [
					{"op": "gain_energy", "amount": 1},
				],
			},
		},
		{
			"id": "maw_bank",
			"name_cn": "勤务存折",
			"name_en": "Maw Bank",
			"tier": t,
			"description_cn": "每进入一个地图房间，获得 12 信用点。第一次在拾荒黑市付款后失效。",
			"flavor_cn": "你翻到存折最后一行，利息印得整整齐齐。第一次黑市支款留下的钉孔，正好穿透后面的空页。",
			"hooks": {
				"on_enter_room": [
					{"op": "custom", "handler": "maw_bank", "params": {"gold": 12}},
				],
			},
		},
		{
			"id": "meal_ticket",
			"name_cn": "餐券",
			"name_en": "Meal Ticket",
			"tier": t,
			"description_cn": "每次进入拾荒黑市，回复 15 点生命。",
			"flavor_cn": "你迎光摊开餐券，热餐二字下有一道圆弧油印。有人拿一截循环液管在这里比过尺寸。",
			"hooks": {
				"on_shop_enter": [
					{"op": "heal", "amount": 15, "target": "self"},
				],
			},
		},
		{
			"id": "nunchaku",
			"name_cn": "双节棍",
			"name_en": "Nunchaku",
			"tier": t,
			"has_counter": true,
			"default_counter": 0,
			"description_cn": "每当你打出 10 张攻击牌时，获得 1 点能量。",
			"flavor_cn": "你晃动短链，发亮的那一节擦过计数器。数字跳了一格，和当年工位上认件的声音一模一样。",
			"hooks": {
				"on_attack_play": [
					{"op": "custom", "handler": "nunchaku", "params": {"threshold": 10, "energy": 1}},
				],
			},
		},
		{
			"id": "oddly_smooth_stone",
			"name_cn": "抛光滑块",
			"name_en": "Oddly Smooth Stone",
			"tier": t,
			"description_cn": "在每场战斗开始时，获得 1 点敏捷。",
			"flavor_cn": "你把滑块放上斜台，手指还没松它就走了。抛光工留下的指纹，在背面没磨过的那一角。",
			"hooks": {
				"on_combat_start": [
					{"op": "apply_power", "power_id": "dexterity", "amount": 1, "target": "self"},
				],
			},
		},
		{
			"id": "omamori",
			"name_cn": "写保护片",
			"name_en": "Omamori",
			"tier": t,
			"has_counter": true,
			"default_counter": 2,
			"description_cn": "抵消你接下来获得的 2 张思想钢印牌。",
			"flavor_cn": "你透过小窗数出两段熔丝。管理员想往这块板子上添字，先得烧断别人留在里面的一截铜。",
			"hooks": {
				"passive": {"negate_curse_charges": 2},
			},
		},
		{
			"id": "orichalcum",
			"name_cn": "青铜护板",
			"name_en": "Orichalcum",
			"tier": t,
			"description_cn": "如果你在回合结束时没有任何格挡，获得 6 点格挡。",
			"flavor_cn": "你把青铜板从胸前拿开，皮套立刻向里弹了一下。旧折痕贴着上一个人的肋骨走。",
			"hooks": {
				"on_player_turn_end": [
					{"op": "custom", "handler": "orichalcum", "params": {"block": 6}},
				],
			},
		},
		{
			"id": "pen_nib",
			"name_cn": "计次针尖",
			"name_en": "Pen Nib",
			"tier": t,
			"has_counter": true,
			"default_counter": 0,
			"description_cn": "你每打出的第 10 张攻击牌造成双倍伤害。",
			"flavor_cn": "你试着拨动验收针背后的齿轮，只有末格落得到底。台面上最深的小孔都在同一行。",
			"hooks": {
				"on_attack_play": [
					{"op": "custom", "handler": "pen_nib", "params": {"threshold": 10}},
				],
			},
		},
		{
			"id": "potion_belt",
			"name_cn": "针剂腰带",
			"name_en": "Potion Belt",
			"tier": t,
			"description_cn": "拾取时，获得 2 个针剂栏位。",
			"flavor_cn": "你扣紧腰带，两只硬槽正好朝向拇指。戴厚手套的人在空管该倒着放的那边剪了个缺口。",
			"hooks": {
				"on_pickup": [
					{"op": "custom", "handler": "add_potion_slots", "params": {"slots": 2}},
				],
			},
		},
		{
			"id": "preserved_insect",
			"name_cn": "缺陷样本",
			"name_en": "Preserved Insect",
			"tier": t,
			"description_cn": "精英战斗中的敌人初始生命值降低 25%。",
			"flavor_cn": "你凑近标本盒的小字，看清那行拉丁字母已经划掉。红线从虫翅的裂口牵到一批机壳的接缝。",
			"hooks": {
				"on_combat_start": [
					{"op": "custom", "handler": "preserved_insect", "params": {"reduction_pct": 0.25}},
				],
			},
		},
		{
			"id": "red_skull",
			"name_cn": "红线继电器",
			"name_en": "Red Skull",
			"tier": t,
			"character_lock": STS.CharacterClass.IRONCLAD,
			"description_cn": "当你的生命值低于或等于最大生命值的 50% 时，获得 3 点力量。",
			"flavor_cn": "你看见指针越过红漆，旁路触点随即咬住。警告牌背面有一枚黑指印，刚好堵着断电钮。",
			"hooks": {
				"on_combat_start": [
					{"op": "custom", "handler": "red_skull_check", "params": {"strength": 3}},
				],
				"on_hp_loss": [
					{"op": "custom", "handler": "red_skull_check", "params": {"strength": 3}},
				],
			},
		},
		{
			"id": "regal_pillow",
			"name_cn": "医疗头枕",
			"name_en": "Regal Pillow",
			"tier": t,
			"description_cn": "每当你在维修工作台休整时，额外回复 15 点生命。",
			"flavor_cn": "你拉开留观室头枕的拉链，三层吸湿纸中间隔着一张床号。墨水透到了最底下。",
			"hooks": {
				"passive": {"rest_heal_bonus": 15},
			},
		},
		{
			"id": "smiling_mask",
			"name_cn": "黑市通行证",
			"name_en": "Smiling Mask",
			"tier": t,
			"description_cn": "黑市摊主的卡牌移除服务价格永久固定为 50 信用点。",
			"flavor_cn": "你把通行证推过柜台，摊主先用拇指对了对背面的指印。价目盖过几次，那个指印始终露在外头。",
			"hooks": {
				"passive": {"fixed_remove_cost": 50},
			},
		},
		{
			"id": "snecko_skull",
			"name_cn": "双腔滴头",
			"name_en": "Snecko Skull",
			"tier": t,
			"character_lock": STS.CharacterClass.SILENT,
			"description_cn": "每当你给予敌人中毒时，额外给予 1 层中毒。",
			"flavor_cn": "你把滴头举到灯下，两根细管的液面差着一点。工匠在玻璃上刻了一道指甲印那么细的合格线。",
			"hooks": {
				"passive": {"bonus_poison": 1},
			},
		},
		{
			"id": "strawberry",
			"name_cn": "温室草莓",
			"name_en": "Strawberry",
			"tier": t,
			"description_cn": "拾取时，最大生命值提高 7 点。",
			"flavor_cn": "你剥开印着特等的包装纸，果蒂上还缠着粗麻线。温室正门出货用的是丝带。",
			"hooks": {
				"on_pickup": [
					{"op": "increase_max_hp", "amount": 7},
				],
			},
		},
		{
			"id": "the_boot",
			"name_cn": "钢头靴",
			"name_en": "The Boot",
			"tier": t,
			"description_cn": "每当你造成 4 点或以下且未被格挡的攻击伤害时，将其提升至 5 点。",
			"flavor_cn": "你用靴尖抵住将合的闸门，钢包头磨平的那一侧严丝合缝。有人替晚来的人等过许多次。",
			"hooks": {
				"passive": {"min_unblocked_attack_damage": 5},
			},
		},
		{
			"id": "tiny_chest",
			"name_cn": "小型周转箱",
			"name_en": "Tiny Chest",
			"tier": t,
			"has_counter": true,
			"default_counter": 0,
			"description_cn": "旧路线上每进入第 4 个未知房间，必定进入物资间。",
			"flavor_cn": "你打开小箱，周转单第四个方格里才有实物签收栏。其余三趟的车夫也各自按了手印。",
			"hooks": {
				"on_enter_room": [
					{"op": "custom", "handler": "tiny_chest", "params": {"interval": 4}},
				],
			},
		},
		{
			"id": "toy_ornithopter",
			"name_cn": "扑翼教具",
			"name_en": "Toy Ornithopter",
			"tier": t,
			"description_cn": "每当你使用一支针剂时，回复 5 点生命。",
			"flavor_cn": "你把空针筒推到底，薄翼扑了两下。教具柜里那张领用表上，一个孩子把名字签得和翼展一样宽。",
			"hooks": {
				"on_potion_use": [
					{"op": "heal", "amount": 5, "target": "self"},
				],
			},
		},
		{
			"id": "vajra",
			"name_cn": "助力握柄",
			"name_en": "Vajra",
			"tier": t,
			"description_cn": "在每场战斗开始时，获得 1 点力量。",
			"flavor_cn": "你捏紧握柄，旧胶皮在掌心掉了点黑屑。复检员只量回弹，在手印最深的地方贴了合格签。",
			"hooks": {
				"on_combat_start": [
					{"op": "apply_power", "power_id": "strength", "amount": 1, "target": "self"},
				],
			},
		},
		{
			"id": "war_paint",
			"name_cn": "工序标漆",
			"name_en": "War Paint",
			"tier": t,
			"description_cn": "拾取时，随机升级 2 张技能牌。",
			"flavor_cn": "你顺着漆线把零件转正，看到夜班用指甲刮出的第二道指向。它绕开了护罩上缺失的那一块。",
			"hooks": {
				"on_pickup": [
					{"op": "custom", "handler": "upgrade_random_skills", "params": {"count": 2}},
				],
			},
		},
		{
			"id": "whetstone",
			"name_cn": "磨刀石",
			"name_en": "Whetstone",
			"tier": t,
			"description_cn": "拾取时，随机升级 2 张攻击牌。",
			"flavor_cn": "你让刃口落进旧凹槽，坡度刚刚好。翻到背面，每班人留下的交接刻痕都比刀口短一点。",
			"hooks": {
				"on_pickup": [
					{"op": "custom", "handler": "upgrade_random_attacks", "params": {"count": 2}},
				],
			},
		},
		{
			"id": "data_disk",
			"name_cn": "数据磁盘",
			"name_en": "Data Disk",
			"tier": t,
			"character_lock": STS.CharacterClass.DEFECT,
			"description_cn": "在每场战斗开始时，获得 1 点集中。",
			"flavor_cn": "你对着工作灯转动磁盘，油笔写的偏差值刚好躲过封签。那一笔修正从来没有分到自己的栏位。",
			"hooks": {
				"on_combat_start": [
					{"op": "apply_power", "power_id": "focus", "amount": 1, "target": "self"},
				],
			},
		},
		{
			"id": "damaru",
			"name_cn": "授权节拍器",
			"name_en": "Damaru",
			"tier": t,
			"character_lock": STS.CharacterClass.WATCHER,
			"description_cn": "在你的回合开始时，获得 1 点授权码。",
			"flavor_cn": "你把节拍器放到掌心，盖板上的授权柜编号跟着轻颤。档案里那只柜子早已搬空，节拍仍准。",
			"hooks": {
				"on_player_turn_start": [
					{"op": "gain_mantra", "amount": 1},
				],
			},
		},
	]
