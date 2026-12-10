extends RefCounted
## 罕见遗物（36）与稀有遗物（34），合计 70 件。


static func register(registry: Node) -> void:
	registry.register_relics(_get_uncommon_relics())
	registry.register_relics(_get_rare_relics())


static func _get_uncommon_relics() -> Array:
	var t: int = STS.RelicTier.UNCOMMON
	var ic: int = STS.CharacterClass.IRONCLAD
	var si: int = STS.CharacterClass.SILENT
	var de: int = STS.CharacterClass.DEFECT
	var wa: int = STS.CharacterClass.WATCHER
	return [
		{
			"id": "blue_candle",
			"name_cn": "熔断笔",
			"name_en": "Blue Candle",
			"tier": t,
			"description_cn": "现在可以打出原本无法打出的思想钢印牌。打出思想钢印牌时失去 1 点生命并将其消耗。",
			"flavor_cn": "你闻到笔尖上绝缘漆焦了。写保护片留下一个黑点，报修簿里多出来的也是你的名字。",
			"hooks": {
				"passive": {"playable_curses": true, "curse_hp_loss": 1},
			},
		},
		{
			"id": "bottled_flame",
			"name_cn": "攻击预装槽",
			"name_en": "Bottled Flame",
			"tier": t,
			"description_cn": "拾取时，选择 1 张攻击牌。每场战斗开始时，这张牌必定位于你的起始手牌中。",
			"flavor_cn": "你碰到槽口上的枪油才认出这是哪一格。排班的人在停电后还能摸黑把第一道攻击指令装好。",
			"hooks": {
				"on_pickup": [
					{"op": "custom", "handler": "bottle_card", "params": {"card_type": STS.CardType.ATTACK}},
				],
			},
		},
		{
			"id": "bottled_lightning",
			"name_cn": "技能预装槽",
			"name_en": "Bottled Lightning",
			"tier": t,
			"description_cn": "拾取时，选择 1 张技能牌。每场战斗开始时，这张牌必定位于你的起始手牌中。",
			"flavor_cn": "你松开技能槽的弹簧夹，一角工序纸已经被它咬薄。上面那道装配题，有人每天开工都要看一眼。",
			"hooks": {
				"on_pickup": [
					{"op": "custom", "handler": "bottle_card", "params": {"card_type": STS.CardType.SKILL}},
				],
			},
		},
		{
			"id": "bottled_tornado",
			"name_cn": "能力预装槽",
			"name_en": "Bottled Tornado",
			"tier": t,
			"description_cn": "拾取时，选择 1 张能力牌。每场战斗开始时，这张牌必定位于你的起始手牌中。",
			"flavor_cn": "你拨开预装槽的防尘盖，持续供电程序露出一个纸角。停电多日，取件顺序还压在铜簧底下。",
			"hooks": {
				"on_pickup": [
					{"op": "custom", "handler": "bottle_card", "params": {"card_type": STS.CardType.POWER}},
				],
			},
		},
		{
			"id": "darkstone_periapt",
			"name_cn": "载荷补偿器",
			"name_en": "Darkstone Periapt",
			"tier": t,
			"description_cn": "每当你获得一张思想钢印牌时，最大生命值提高 6 点。",
			"flavor_cn": "你揭去补偿器一张限载贴纸，底下的旧数更小。每次加派任务，库房都会送来一张新的。",
			"hooks": {
				"passive": {"max_hp_on_curse": 6},
			},
		},
		{
			"id": "eternal_feather",
			"name_cn": "维修床签",
			"name_en": "Eternal Feather",
			"tier": t,
			"description_cn": "每当你进入维修工作台时，你的牌组中每有 5 张牌，便回复 3 点生命。",
			"flavor_cn": "你翻过床签，铺位按昨天的作业量折算。病人把它倒着挂，好从枕上看清自己还剩几分钟。",
			"hooks": {
				"on_enter_room": [
					{"op": "custom", "handler": "eternal_feather", "params": {"per_cards": 5, "heal": 3}},
				],
			},
		},
		{
			"id": "frozen_egg",
			"name_cn": "能力冲模",
			"name_en": "Frozen Egg",
			"tier": t,
			"description_cn": "每当你将一张能力牌加入牌组时，将其升级。",
			"flavor_cn": "能力冲模的合格印压在你指甲下，凉得像库房的铁桌。新添的程序也得在这个旧印里走一遍。",
			"hooks": {
				"passive": {"upgrade_added_power": true},
			},
		},
		{
			"id": "molten_egg",
			"name_cn": "攻击冲模",
			"name_en": "Molten Egg",
			"tier": t,
			"description_cn": "每当你将一张攻击牌加入牌组时，将其升级。",
			"flavor_cn": "你从枪架旁捡起冲模，外圈还有一层温热的铁屑。出库签已经填妥，最后一道校准留给领用人。",
			"hooks": {
				"passive": {"upgrade_added_attack": true},
			},
		},
		{
			"id": "toxic_egg",
			"name_cn": "技能冲模",
			"name_en": "Toxic Egg",
			"tier": t,
			"description_cn": "每当你将一张技能牌加入牌组时，将其升级。",
			"flavor_cn": "你压下技能冲模的长杆，纸角上立刻多出一个小孔。验收员认这个孔，从来用不着认你的脸。",
			"hooks": {
				"passive": {"upgrade_added_skill": true},
			},
		},
		{
			"id": "gremlin_horn",
			"name_cn": "工位警笛",
			"name_en": "Gremlin Horn",
			"tier": t,
			"description_cn": "每当有一名敌人死亡时，获得 1 点能量并抽 1 张牌。",
			"flavor_cn": "你听见隔壁工位一声短笛，伸手去接那件没人接的活。计件器离空椅子近一点，照旧给那边添数。",
			"hooks": {
				"on_enemy_death": [
					{"op": "gain_energy", "amount": 1},
					{"op": "draw", "amount": 1},
				],
			},
		},
		{
			"id": "horn_cleat",
			"name_cn": "系缆扣",
			"name_en": "Horn Cleat",
			"tier": t,
			"description_cn": "在你的第 2 回合开始时，获得 14 点格挡。",
			"flavor_cn": "你用整只手扳开扣环，断索的一股钢丝还嵌在槽底。移交清单上，这段缆绳已经全数收回。",
			"hooks": {
				"on_player_turn_start": [
					{"op": "custom", "handler": "horn_cleat", "params": {"turn": 2, "block": 14}},
				],
			},
		},
		{
			"id": "ink_bottle",
			"name_cn": "计数墨盒",
			"name_en": "Ink Bottle",
			"tier": t,
			"has_counter": true,
			"default_counter": 0,
			"description_cn": "每当你打出 10 张牌时，抽 1 张牌。",
			"flavor_cn": "你翻过墨盒底板，十笔一组的点数换过三种字迹。一个总把末笔拖长，另一个从不敢越格。",
			"hooks": {
				"on_card_play": [
					{"op": "custom", "handler": "ink_bottle", "params": {"threshold": 10, "draw": 1}},
				],
			},
		},
		{
			"id": "kunai",
			"name_cn": "三棱投刀",
			"name_en": "Kunai",
			"tier": t,
			"has_counter": true,
			"default_counter": 0,
			"description_cn": "你在同一回合内每打出 3 张攻击牌，获得 1 点敏捷。",
			"flavor_cn": "你转动三棱旧刀，训练室的计次凹痕依次擦过指腹。最后几道刻得浅，那时握柄已经很薄了。",
			"hooks": {
				"on_attack_play": [
					{"op": "custom", "handler": "kunai", "params": {"threshold": 3, "dexterity": 1}},
				],
			},
		},
		{
			"id": "letter_opener",
			"name_cn": "开函刀",
			"name_en": "Letter Opener",
			"tier": t,
			"has_counter": true,
			"default_counter": 0,
			"description_cn": "你在同一回合内每打出 3 张技能牌，对所有敌人造成 5 点伤害。",
			"flavor_cn": "你让刀背贴着走私终端的信封，封口只有一层纸那么厚。里面的人把回邮地址写在了刀碰不到的折缝里。",
			"hooks": {
				"on_skill_play": [
					{"op": "custom", "handler": "letter_opener", "params": {"threshold": 3, "damage": 5}},
				],
			},
		},
		{
			"id": "matryoshka",
			"name_cn": "套箱",
			"name_en": "Matryoshka",
			"tier": t,
			"has_counter": true,
			"default_counter": 2,
			"description_cn": "你打开的接下来 2 个非首领物资箱将额外包含 1 件遗物。",
			"flavor_cn": "你照老仓管的样子敲了敲箱壁，闷声下还有一声空响。外侧箱号只够填进一只箱子。",
			"hooks": {
				"on_chest_open": [
					{"op": "custom", "handler": "matryoshka", "params": {"charges": 2}},
				],
			},
		},
		{
			"id": "meat_on_the_bone",
			"name_cn": "紧急配餐",
			"name_en": "Meat on the Bone",
			"tier": t,
			"description_cn": "如果战斗结束时你的生命值低于或等于最大生命值的 50%，回复 12 点生命。",
			"flavor_cn": "你沿红线撕开紧急配餐，“警报解除后食用”恰好留在扔掉的那一截。里面的肉冻已经化了。",
			"hooks": {
				"on_victory": [
					{"op": "custom", "handler": "meat_on_the_bone", "params": {"hp_pct": 0.5, "heal": 12}},
				],
			},
		},
		{
			"id": "mercury_hourglass",
			"name_cn": "水银计时器",
			"name_en": "Mercury Hourglass",
			"tier": t,
			"description_cn": "在你的回合开始时，对所有敌人造成 3 点伤害。",
			"flavor_cn": "你看银珠滑过旧刻线，值班铃跟着响了。那一班撤了很久，计时管里还给他们留着午休。",
			"hooks": {
				"on_player_turn_start": [
					{"op": "damage_all", "amount": 3, "vfx": "poison"},
				],
			},
		},
		{
			"id": "mummified_hand",
			"name_cn": "遥控机械手",
			"name_en": "Mummified Hand",
			"tier": t,
			"description_cn": "每当你打出一张能力牌时，使你手中 1 张随机牌在本回合耗能变为 0。",
			"flavor_cn": "你沿机械手背上的线摸到台边，操纵盒漆皮磨出了五个指窝。台上台下，两只手都点过工。",
			"hooks": {
				"on_power_play": [
					{"op": "custom", "handler": "mummified_hand", "params": {}},
				],
			},
		},
		{
			"id": "ornamental_fan",
			"name_cn": "折叠防片",
			"name_en": "Ornamental Fan",
			"tier": t,
			"has_counter": true,
			"default_counter": 0,
			"description_cn": "你在同一回合内每打出 3 张攻击牌，获得 4 点格挡。",
			"flavor_cn": "你展开折片，一排发蓝的切屑从折缝里掉下。柜台的货签还把它归在衣饰一栏。",
			"hooks": {
				"on_attack_play": [
					{"op": "custom", "handler": "ornamental_fan", "params": {"threshold": 3, "block": 4}},
				],
			},
		},
		{
			"id": "pantograph",
			"name_cn": "仿形仪",
			"name_en": "Pantograph",
			"tier": t,
			"description_cn": "在首领战斗开始时，回复 25 点生命。",
			"flavor_cn": "你牵动仿形仪的一头，对面的探针把样件的凹痕也描了一遍。那处磕碰往后每件都有。",
			"hooks": {
				"on_combat_start": [
					{"op": "custom", "handler": "pantograph", "params": {"heal": 25}},
				],
			},
		},
		{
			"id": "paper_phrog",
			"name_cn": "裂隙标尺",
			"name_en": "Paper Phrog",
			"tier": t,
			"character_lock": ic,
			"description_cn": "处于易伤状态的敌人额外受到 75% 伤害，而非 50%。",
			"flavor_cn": "你把标尺的红丝对上裂缝，刻线的尽头恰好是新漆的边沿。刷漆的人比检验员先到。",
			"hooks": {
				"passive": {"vulnerable_mult": 1.75},
			},
		},
		{
			"id": "paper_krane",
			"name_cn": "扭矩标尺",
			"name_en": "Paper Krane",
			"tier": t,
			"character_lock": si,
			"description_cn": "处于虚弱状态的敌人造成的攻击伤害降低 40%，而非 25%。",
			"flavor_cn": "你顺着刻度找到握力最弱的那一点。标尺上另有一道很深的指甲痕，重漆过几遍还能摸到。",
			"hooks": {
				"passive": {"weak_mult": 0.60},
			},
		},
		{
			"id": "pear",
			"name_cn": "温室梨",
			"name_en": "Pear",
			"tier": t,
			"description_cn": "拾取时，最大生命值提高 10 点。",
			"flavor_cn": "你剥下梨上的展厅特供贴，纸背粘着配给仓的蓝印。仓里当年的伙食表上只有梨皮水。",
			"hooks": {
				"on_pickup": [
					{"op": "increase_max_hp", "amount": 10},
				],
			},
		},
		{
			"id": "question_card",
			"name_cn": "备选名额",
			"name_en": "Question Card",
			"tier": t,
			"description_cn": "在未来的卡牌奖励界面中，额外提供 1 张可选卡牌。",
			"flavor_cn": "你往下挪了挪复写纸，表格忽然多出一行可填。有人事先在栏杆最底下留了一笔空白。",
			"hooks": {
				"passive": {"card_reward_bonus": 1},
			},
		},
		{
			"id": "self_forming_clay",
			"name_cn": "自塑填料",
			"name_en": "Self-Forming Clay",
			"tier": t,
			"character_lock": ic,
			"description_cn": "每当你在战斗中失去生命值时，下回合开始时获得 3 点格挡。",
			"flavor_cn": "填料还软的时候，你在里面按下了一枚指印。交班回来，那枚指印已经能把你的手硌疼。",
			"hooks": {
				"on_hp_loss": [
					{"op": "apply_power", "power_id": "next_turn_block", "amount": 3, "target": "self"},
				],
			},
		},
		{
			"id": "shuriken",
			"name_cn": "回旋刃",
			"name_en": "Shuriken",
			"tier": t,
			"has_counter": true,
			"default_counter": 0,
			"description_cn": "你在同一回合内每打出 3 张攻击牌，获得 1 点力量。",
			"flavor_cn": "你把回旋刃托在轴心，刃尖稳稳悬平。校重员的工号挤在轴孔内沿，离边再远一点就会偏。",
			"hooks": {
				"on_attack_play": [
					{"op": "custom", "handler": "shuriken", "params": {"threshold": 3, "strength": 1}},
				],
			},
		},
		{
			"id": "singing_bowl",
			"name_cn": "体检换领单",
			"name_en": "Singing Bowl",
			"tier": t,
			"description_cn": "当你向牌组中添加卡牌时，你可以改为跳过并提高 2 点最大生命值。",
			"flavor_cn": "你把领用券折起来，卡牌补给正好压住体检两字。撕哪一半才算爱护设备，表上没写。",
			"hooks": {
				"passive": {"singing_bowl_max_hp": 2},
			},
		},
		{
			"id": "strike_dummy",
			"name_cn": "冲击测力靶",
			"name_en": "Strike Dummy",
			"tier": t,
			"description_cn": "所有打击类卡牌额外造成 3 点伤害。",
			"flavor_cn": "你按了按测力靶，指针还没动，第一层蒙皮先陷下去。浅坑的高度和新工学徒的肩齐平。",
			"hooks": {
				"passive": {"strike_damage_bonus": 3},
			},
		},
		{
			"id": "sundial",
			"name_cn": "日照计",
			"name_en": "Sundial",
			"tier": t,
			"has_counter": true,
			"default_counter": 0,
			"description_cn": "你每洗牌 3 次，获得 2 点能量。",
			"flavor_cn": "你拂开日照计上的尘，齿轮已接进洗牌轴。搬进塔里的第一天，有人在刻盘上涂掉了“晴”。",
			"hooks": {
				"on_shuffle": [
					{"op": "custom", "handler": "sundial", "params": {"threshold": 3, "energy": 2}},
				],
			},
		},
		{
			"id": "symbiotic_virus",
			"name_cn": "常驻蓄压程序",
			"name_en": "Symbiotic Virus",
			"tier": t,
			"character_lock": de,
			"description_cn": "在每场战斗开始时，生成 1 个蓄压充能模块。",
			"flavor_cn": "你沿总线找到常驻程序的接头，上面还吊着一只试用牌。启用键的边缘磨圆了，卸载键的位置是一整块铁。",
			"hooks": {
				"on_combat_start": [
					{"op": "channel_orb", "orb_type": STS.OrbType.DARK, "amount": 1},
				],
			},
		},
		{
			"id": "teardrop_locket",
			"name_cn": "待机挂扣",
			"name_en": "Teardrop Locket",
			"tier": t,
			"character_lock": wa,
			"description_cn": "在每场战斗开始时，进入待机模式。",
			"flavor_cn": "你把待机挂扣扣上，继电器一只接一只安静下来。最后停的那路贴着食堂后门的纸签。",
			"hooks": {
				"on_combat_start": [
					{"op": "change_stance", "stance": STS.StanceType.CALM},
				],
			},
		},
		{
			"id": "the_courier",
			"name_cn": "补货传送带",
			"name_en": "The Courier",
			"tier": t,
			"description_cn": "黑市摊主不再会卖光卡牌、遗物与针剂（购买后立即补货），且所有商品打 8 折。",
			"flavor_cn": "你掀开摊后传送带的胶帘，价目表背面还有一列铅笔数。带子来回两头，表只朝里挂。",
			"hooks": {
				"passive": {"shop_discount": 0.8, "shop_restock": true},
			},
		},
		{
			"id": "white_beast_statue",
			"name_cn": "自动配剂机",
			"name_en": "White Beast Statue",
			"tier": t,
			"description_cn": "在每场战斗结束后，必定掉落针剂。",
			"flavor_cn": "你顺着配剂机的震动摸到轴头，另一端穿进回收台的墙。两边窗口各贴着一张独立核算的告示。",
			"hooks": {
				"passive": {"guaranteed_potion_drop": true},
			},
		},
		{
			"id": "gold_plated_cables",
			"name_cn": "镀金缆线",
			"name_en": "Gold-Plated Cables",
			"tier": t,
			"character_lock": de,
			"description_cn": "你最右侧的充能模块的被动能力会额外触发 1 次。",
			"flavor_cn": "你刮掉缆线上的灰，金层还亮，胶皮却已开裂。白银时代的验收戳只盖在金属那一头。",
			"hooks": {
				"passive": {"front_orb_extra_passive": 1},
			},
		},
		{
			"id": "duality",
			"name_cn": "双路驱动",
			"name_en": "Duality",
			"tier": t,
			"character_lock": wa,
			"description_cn": "每当你打出一张攻击牌时，在本回合获得 1 点敏捷。",
			"flavor_cn": "你松开左侧试车柄，右侧仍在等另一个人放手。两只握把之间，比一个人的臂展宽一点。",
			"hooks": {
				"on_attack_play": [
					{"op": "apply_power", "power_id": "dexterity", "amount": 1, "target": "self", "temp_lose_at_end_turn": true},
				],
			},
		},
		{
			"id": "ninja_scroll",
			"name_cn": "三槽袖套",
			"name_en": "Ninja Scroll",
			"tier": t,
			"character_lock": si,
			"description_cn": "在每场战斗开始时，将 3 张袖刃加入你的手牌。",
			"flavor_cn": "你把袖套翻过来，三枚卡簧都朝惯用手开。左撇子的那道旧缝线，歪歪斜斜，一看就是自己改的。",
			"hooks": {
				"on_combat_start_post_draw": [
					{"op": "add_card_hand", "card_id": "shiv", "amount": 3},
				],
			},
		},
	]


static func _get_rare_relics() -> Array:
	var t: int = STS.RelicTier.RARE
	var ic: int = STS.CharacterClass.IRONCLAD
	var si: int = STS.CharacterClass.SILENT
	var de: int = STS.CharacterClass.DEFECT
	var wa: int = STS.CharacterClass.WATCHER
	return [
		{
			"id": "bird_faced_urn",
			"name_cn": "反馈输液瓶",
			"name_en": "Bird-Faced Urn",
			"tier": t,
			"description_cn": "每当你打出一张能力牌时，回复 2 点生命。",
			"flavor_cn": "你观察输液瓶里的弯月面，控制电流一到，它就升到鸟嘴形的滴口。窗外的人凭这点反光来换瓶。",
			"hooks": {
				"on_power_play": [
					{"op": "heal", "amount": 2, "target": "self"},
				],
			},
		},
		{
			"id": "calipers",
			"name_cn": "卡尺",
			"name_en": "Calipers",
			"tier": t,
			"description_cn": "在你的回合开始时，失去至多 15 点格挡，而非失去全部格挡。",
			"flavor_cn": "你从卡尺两爪间取出油纸，最低余量只剩一个模糊的小数点。有人怕你认错，隔着纸又掐了一道。",
			"hooks": {
				"passive": {"max_block_decay": 15},
			},
		},
		{
			"id": "captains_wheel",
			"name_cn": "值班舵轮",
			"name_en": "Captain's Wheel",
			"tier": t,
			"description_cn": "在你的第 3 回合开始时，获得 18 点格挡。",
			"flavor_cn": "你去拧吊舱第三道保险闸的舵轮，铁芯咳了一声。手底的铜套倒还温润，掌印比厂标深。",
			"hooks": {
				"on_player_turn_start": [
					{"op": "custom", "handler": "captains_wheel", "params": {"turn": 3, "block": 18}},
				],
			},
		},
		{
			"id": "charons_ashes",
			"name_cn": "烟尘喷口",
			"name_en": "Charon's Ashes",
			"tier": t,
			"character_lock": ic,
			"description_cn": "每当你消耗一张牌时，对所有敌人造成 3 点伤害。",
			"flavor_cn": "你在喷口前摊开手，废件回收槽的余热还在往外走。袖口接住一点灰，那才是零件最后的去处。",
			"hooks": {
				"on_card_exhaust": [
					{"op": "damage_all", "amount": 3, "vfx": "fire"},
				],
			},
		},
		{
			"id": "dead_branch",
			"name_cn": "余料分拣机",
			"name_en": "Dead Branch",
			"tier": t,
			"description_cn": "每当你消耗一张牌时，将 1 张随机牌加入你的手牌。",
			"flavor_cn": "你听见分拣机肚子里滚过一件长料，等在台边的却是一只短套筒。废品栏从来不用填写品名。",
			"hooks": {
				"on_card_exhaust": [
					{"op": "custom", "handler": "dead_branch", "params": {}},
				],
			},
		},
		{
			"id": "du_vu_doll",
			"name_cn": "负载校正板",
			"name_en": "Du-Vu Doll",
			"tier": t,
			"description_cn": "你的牌组中每有 1 张思想钢印牌，便在每场战斗开始时获得 1 点力量。",
			"flavor_cn": "你把校正板架到弹簧秤上，每道强制指令底下都有一道新零线。刻度盘快写到边了。",
			"hooks": {
				"on_combat_start": [
					{"op": "custom", "handler": "du_vu_doll", "params": {}},
				],
			},
		},
		{
			"id": "fossilized_helix",
			"name_cn": "保险销",
			"name_en": "Fossilized Helix",
			"tier": t,
			"description_cn": "阻止你在每场战斗中受到的第一次生命值损失（获得 1 层缓冲层）。",
			"flavor_cn": "你摸到保险销中段刻意车细的腰，指甲恰能卡进去。领料人把备用件缝在工装内袋最上面。",
			"hooks": {
				"on_combat_start": [
					{"op": "apply_power", "power_id": "buffer", "amount": 1, "target": "self"},
				],
			},
		},
		{
			"id": "gambling_chip",
			"name_cn": "重置筹码",
			"name_en": "Gambling Chip",
			"tier": t,
			"description_cn": "在每场战斗开始时，弃置任意数量的牌，然后抽等量的牌。",
			"flavor_cn": "你把筹码翻给摊主看，两面都是他家的戳。他把刚发的货收回来，伸手时连头也没抬。",
			"hooks": {
				"on_combat_start_post_draw": [
					{"op": "custom", "handler": "gamblers_brew", "params": {}},
				],
			},
		},
		{
			"id": "ginger",
			"name_cn": "姜片",
			"name_en": "Ginger",
			"tier": t,
			"description_cn": "你不会再陷入虚弱状态。",
			"flavor_cn": "你打开值夜班传来的防潮纸，姜片上还带着一点皮。上一位只掰走了塞进腮帮子那么大的一角。",
			"hooks": {
				"passive": {"immune_weak": true},
			},
		},
		{
			"id": "girya",
			"name_cn": "训练负重",
			"name_en": "Girya",
			"tier": t,
			"has_counter": true,
			"default_counter": 0,
			"description_cn": "你可以在维修工作台通过举重来提升战斗开始时的力量（最多 3 次）。",
			"flavor_cn": "你旋紧训练负重的平衡块，第三道刻线后面已经没有螺纹。有人还在那里抹过油。",
			"hooks": {
				"passive": {"rest_lift_max": 3},
				"on_combat_start": [
					{"op": "custom", "handler": "girya", "params": {}},
				],
			},
		},
		{
			"id": "ice_cream",
			"name_cn": "相变蓄能盒",
			"name_en": "Ice Cream",
			"tier": t,
			"description_cn": "现在能量可以保留至下一回合。",
			"flavor_cn": "你揭开相变盒的隔热层，里面结出一片乳白色薄壳。早班留下的那点热，夜班隔着手套也摸得到。",
			"hooks": {
				"passive": {"conserve_energy": true},
			},
		},
		{
			"id": "incense_burner",
			"name_cn": "延迟旁路器",
			"name_en": "Incense Burner",
			"tier": t,
			"has_counter": true,
			"default_counter": 0,
			"description_cn": "每 6 个回合，在回合开始时获得 1 层相位偏移。",
			"flavor_cn": "你盯着慢行齿轮，到第六槽，压力表后的细管才颤了一下。焊工在这一格上点了个烟灰色的点。",
			"hooks": {
				"on_player_turn_start": [
					{"op": "custom", "handler": "incense_burner", "params": {"interval": 6, "intangible": 1}},
				],
			},
		},
		{
			"id": "lizard_tail",
			"name_cn": "应急分离栓",
			"name_en": "Lizard Tail",
			"tier": t,
			"description_cn": "当你即将死亡时，免于死亡并回复 50% 的最大生命值（仅触发一次）。",
			"flavor_cn": "你拿起脱下的分离栓，壳体的号码跟着它留在外面。里面那层维修单元的铭牌上，还有一处空着等填。",
			"hooks": {
				"passive": {"revive_pct": 0.5},
			},
		},
		{
			"id": "magic_flower",
			"name_cn": "医用增效滤片",
			"name_en": "Magic Flower",
			"tier": t,
			"character_lock": ic,
			"description_cn": "在战斗中的生命回复效果提高 50%。",
			"flavor_cn": "你对着灯看滤片，回液管的刻线密得像齿梳。医务站按滴计损耗，换棉絮的手总是湿的。",
			"hooks": {
				"passive": {"combat_heal_mult": 1.5},
			},
		},
		{
			"id": "mango",
			"name_cn": "温室芒果",
			"name_en": "Mango",
			"tier": t,
			"description_cn": "拾取时，最大生命值提高 14 点。",
			"flavor_cn": "你闻到芒果皮上的酒香，展销柜嫌它熟过头了。箱底的衬纸上，装箱工特意给夜班留了个窝。",
			"hooks": {
				"on_pickup": [
					{"op": "increase_max_hp", "amount": 14},
				],
			},
		},
		{
			"id": "old_coin",
			"name_cn": "旧工资券",
			"name_en": "Old Coin",
			"tier": t,
			"description_cn": "拾取时，获得 300 信用点。",
			"flavor_cn": "你沿工资券的折痕慢慢摊平纸角。兑付栏几乎断成两截，工人的拇指印还稳稳地按在另一头。",
			"hooks": {
				"on_pickup": [
					{"op": "gain_gold", "amount": 300},
				],
			},
		},
		{
			"id": "peace_pipe",
			"name_cn": "注销印章",
			"name_en": "Peace Pipe",
			"tier": t,
			"description_cn": "现在你可以在维修工作台从牌组中移除卡牌。",
			"flavor_cn": "你对着灯举起盖过注销章的旧档案，纸上透出一个整齐的缺口。档案柜那头，抽屉终于能关严。",
			"hooks": {
				"passive": {"rest_toke_enabled": true},
			},
		},
		{
			"id": "pocketwatch",
			"name_cn": "怀表",
			"name_en": "Pocketwatch",
			"tier": t,
			"has_counter": true,
			"default_counter": 0,
			"description_cn": "每当你在回合内打出不超过 3 张牌时，下回合额外抽 3 张牌。",
			"flavor_cn": "你在表背读到交班时间，拨针的凸棱还清楚。上链的那颗钮却磨得捏不住，值班的人怕它停。",
			"hooks": {
				"on_player_turn_end": [
					{"op": "custom", "handler": "pocketwatch", "params": {"max_cards": 3, "draw": 3}},
				],
			},
		},
		{
			"id": "prayer_wheel",
			"name_cn": "双联清单",
			"name_en": "Prayer Wheel",
			"tier": t,
			"description_cn": "普通敌人现在会额外掉落一份卡牌奖励。",
			"flavor_cn": "你轻轻拉开双联清单，末联的墨迹淡得要借侧光才看得见。两张都得拿给仓库，别让拇指抹了字。",
			"hooks": {
				"passive": {"extra_monster_card_reward": true},
			},
		},
		{
			"id": "shovel",
			"name_cn": "检修铲",
			"name_en": "Shovel",
			"tier": t,
			"description_cn": "现在你可以在维修工作台挖掘以获得 1 件随机遗物。",
			"flavor_cn": "你把窄铲送进工作台底，铲口刚好越过踢脚板。抬起来时有个小螺母掉进掌心，已经抛得像一颗珠子。",
			"hooks": {
				"passive": {"rest_dig_enabled": true},
			},
		},
		{
			"id": "stone_calendar",
			"name_cn": "七拍冲压轮",
			"name_en": "Stone Calendar",
			"tier": t,
			"has_counter": true,
			"default_counter": 0,
			"description_cn": "在第 7 回合结束时，对所有敌人造成 52 点伤害。",
			"flavor_cn": "你挨个摸过冲压轮的齿，第七齿宽得容得下一行小字。“手离开”刻在朝向操作台的一面。",
			"hooks": {
				"on_player_turn_end": [
					{"op": "custom", "handler": "stone_calendar", "params": {"turn": 7, "damage": 52}},
				],
			},
		},
		{
			"id": "thread_and_needle",
			"name_cn": "装甲缝线",
			"name_en": "Thread and Needle",
			"tier": t,
			"description_cn": "在每场战斗开始时，获得 4 层多层护甲。",
			"flavor_cn": "你从护片背后抽出一小段扁丝，掌心还留着压纹。给这片甲锁边的人，一针都没让线头朝里。",
			"hooks": {
				"on_combat_start": [
					{"op": "apply_power", "power_id": "plated_armor", "amount": 4, "target": "self"},
				],
			},
		},
		{
			"id": "torii",
			"name_cn": "限力闸",
			"name_en": "Torii",
			"tier": t,
			"description_cn": "每当你将受到 5 点或以下且未被格挡的攻击伤害时，将其降低为 1 点。",
			"flavor_cn": "你把手贴在限力闸两侧，细小的震动过闸时只剩一丝。值班员把听诊头一直搁在更安静的那头。",
			"hooks": {
				"passive": {"torii_threshold": 5},
			},
		},
		{
			"id": "tough_bandages",
			"name_cn": "韧性绑带",
			"name_en": "Tough Bandages",
			"tier": t,
			"character_lock": si,
			"description_cn": "每当你在自己的回合内弃置一张牌时，获得 3 点格挡。",
			"flavor_cn": "你翻开绑带才看到退役传送带的箭头。朝外的一面运过矿石，贴到皮肤的这一面有人重新梳过。",
			"hooks": {
				"on_card_discard": [
					{"op": "block", "amount": 3, "target": "self", "unmodified": true},
				],
			},
		},
		{
			"id": "tungsten_rod",
			"name_cn": "钨芯衬条",
			"name_en": "Tungsten Rod",
			"tier": t,
			"description_cn": "每当你即将失去生命值时，少失去 1 点。",
			"flavor_cn": "钢架里压着一根钨芯，焊缝把你袖口的线头勾住了。架上那杯冷茶很平，旁边的扳手还震得直响。",
			"hooks": {
				"passive": {"hp_loss_reduction": 1},
			},
		},
		{
			"id": "turnip",
			"name_cn": "纤维营养块",
			"name_en": "Turnip",
			"tier": t,
			"description_cn": "你不会再陷入脆弱状态。",
			"flavor_cn": "你把营养块放回袋上的作物轮廓里，刚好盖住根尖。其余部分用绿色油墨印得很饱满。",
			"hooks": {
				"passive": {"immune_frail": true},
			},
		},
		{
			"id": "unceasing_top",
			"name_cn": "空载飞轮",
			"name_en": "Unceasing Top",
			"tier": t,
			"description_cn": "每当你在自己的回合内手牌为空时，抽 1 张牌。",
			"flavor_cn": "你关掉工位灯，飞轮仍在暗处带着取料臂伸了一下。领料窗外早就没人排队了。",
			"hooks": {
				"passive": {"draw_on_empty_hand": true},
			},
		},
		{
			"id": "wing_boots",
			"name_cn": "跨轨靴",
			"name_en": "Wing Boots",
			"tier": t,
			"has_counter": true,
			"default_counter": 3,
			"description_cn": "在旧分支路线上，选择下一排房间时可跨过连线，共 3 次。",
			"flavor_cn": "你抬脚看靴跟，跨轨工的通行格还有清楚的齿边。每检一次票，钳口都会离鞋底更近一点。",
			"hooks": {
				"passive": {"wing_boots_charges": 3},
			},
		},
		{
			"id": "champions_belt",
			"name_cn": "联赛护腰",
			"name_en": "Champion Belt",
			"tier": t,
			"character_lock": ic,
			"description_cn": "每当你给予敌人易伤时，同时给予其 1 层虚弱。",
			"flavor_cn": "你从护腰夹层抽出联赛裁判表，关节薄弱处涂着蓝圈。腰带衬垫最厚的几处，与那些圈一一相合。",
			"hooks": {
				"passive": {"weak_on_vulnerable": 1},
			},
		},
		{
			"id": "emotion_chip",
			"name_cn": "应答芯片",
			"name_en": "Emotion Chip",
			"tier": t,
			"character_lock": de,
			"description_cn": "如果你在上一回合失去过生命值，在本回合开始时触发所有充能模块的被动能力。",
			"flavor_cn": "你碰了一下应答芯片，所有在线模块同时亮出上次受损的波形。时间戳相同，报修单却得逐台填写。",
			"hooks": {
				"on_player_turn_start": [
					{"op": "custom", "handler": "emotion_chip", "params": {}},
				],
			},
		},
		{
			"id": "golden_eye",
			"name_cn": "目家读头",
			"name_en": "Golden Eye",
			"tier": t,
			"character_lock": wa,
			"description_cn": "每当你预读时，额外预读 2 张牌。",
			"flavor_cn": "你把目家读头稍稍倾斜，表格下沿又露出两行。值班柜台的磨痕一直斜到那个角度。",
			"hooks": {
				"passive": {"scry_bonus": 2},
			},
		},
		{
			"id": "the_specimen",
			"name_cn": "转存样本",
			"name_en": "The Specimen",
			"tier": t,
			"character_lock": si,
			"description_cn": "每当一名敌人死亡时，将其身上的全部中毒层数转移至一名随机存活敌人。",
			"flavor_cn": "你拿起双阀取样管，两个接口各吊着一张移交签。样本从哪边出去，哪边的名字就沾一滴。",
			"hooks": {
				"on_enemy_death": [
					{"op": "custom", "handler": "the_specimen", "params": {}},
				],
			},
		},
		{
			"id": "tingsha",
			"name_cn": "振动铜片",
			"name_en": "Tingsha",
			"tier": t,
			"character_lock": si,
			"description_cn": "每当你在自己的回合内弃置一张牌时，对一名随机敌人造成 3 点伤害。",
			"flavor_cn": "你把薄铜片扶回退料口边，下一件废料经过时它响得很轻。计件员背向窗口，也知道该划一笔了。",
			"hooks": {
				"on_card_discard": [
					{"op": "damage_random", "amount": 3, "hits": 1},
				],
			},
		},
		{
			"id": "cloak_clasp",
			"name_cn": "衣襟卡扣",
			"name_en": "Cloak Clasp",
			"tier": t,
			"character_lock": wa,
			"description_cn": "在你的回合结束时，你每保留或持有 1 张手牌，获得 1 点格挡。",
			"flavor_cn": "你把衣襟夹扣合上，垂着的护片便乖乖贴住胸前。夹背缠着细线，免得金属硌透最薄那层布。",
			"hooks": {
				"on_player_turn_end": [
					{"op": "gain_block_per_X", "source": "cards_in_hand", "per": 1, "base": 0},
				],
			},
		},
	]
