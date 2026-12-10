extends RefCounted
## 首领遗物（30）与拾荒黑市遗物（20），合计 50 件。


static func register(registry: Node) -> void:
	registry.register_relics(_get_boss_relics())
	registry.register_relics(_get_shop_relics())


static func _get_boss_relics() -> Array:
	var t: int = STS.RelicTier.BOSS
	var ic: int = STS.CharacterClass.IRONCLAD
	var si: int = STS.CharacterClass.SILENT
	var de: int = STS.CharacterClass.DEFECT
	var wa: int = STS.CharacterClass.WATCHER
	return [
		{
			"id": "astrolabe",
			"name_cn": "航迹校准盘",
			"name_en": "Astrolabe",
			"tier": t,
			"description_cn": "拾取时，选择最多 3 张牌进行变化并将其升级。",
			"flavor_cn": "你慢慢转过磁带盘，三圈航迹旁各贴着一遍新的设备号。标签最底下还能摸出第一班人刻的字。",
			"hooks": {
				"on_pickup": [
					{"op": "custom", "handler": "astrolabe", "params": {"count": 3, "upgraded": true}},
				],
			},
		},
		{
			"id": "black_blood",
			"name_cn": "二级回热泵",
			"name_en": "Black Blood",
			"tier": t,
			"character_lock": ic,
			"replaces_relic": "burning_blood",
			"description_cn": "替换余热回收泵。在战斗结束时，回复 12 点生命。",
			"flavor_cn": "你把二级泵安到旧座上，油渍的边缘恰好吻合。新增的回热管绕了一圈，仍回到那只补过的储槽。",
			"hooks": {
				"on_victory": [
					{"op": "heal", "amount": 12, "target": "self"},
				],
			},
		},
		{
			"id": "black_star",
			"name_cn": "双份扣押单",
			"name_en": "Black Star",
			"tier": t,
			"description_cn": "精英敌人现在会掉落 2 件遗物。",
			"flavor_cn": "你把扣押单的两联对着灯照，提货章盖得一样实。库管先看了看身后有几件货，才伸手接单。",
			"hooks": {
				"passive": {"elite_double_relic": true},
			},
		},
		{
			"id": "busted_crown",
			"name_cn": "残缺配额章",
			"name_en": "Busted Crown",
			"tier": t,
			"description_cn": "在每回合开始时获得 1 点额外能量。未来卡牌奖励界面的可选卡牌减少 2 张。",
			"flavor_cn": "你按下那枚缺角的配额章，定额两字印得完整。货号落在缺口那边，只剩几笔看不懂的横。",
			"hooks": {
				"passive": {"energy": 1, "card_reward_bonus": -2},
			},
		},
		{
			"id": "calling_bell",
			"name_cn": "总值班铃",
			"name_en": "Calling Bell",
			"tier": t,
			"description_cn": "拾取时，获得 1 张独特的思想钢印牌（值班钢印），并获得普通、罕见、稀有遗物各 1 件。",
			"flavor_cn": "你摇过总铃，三张物资签便从窗口递出。压在底下的值守令，签名处正对着你的惯用手。",
			"hooks": {
				"on_pickup": [
					{"op": "custom", "handler": "calling_bell", "params": {}},
				],
			},
		},
		{
			"id": "coffee_dripper",
			"name_cn": "咖啡滴滤壶",
			"name_en": "Coffee Dripper",
			"tier": t,
			"description_cn": "在每回合开始时获得 1 点额外能量。你不能再在维修工作台休整。",
			"flavor_cn": "你把壶放回桌面，壶嘴下的锈圈一层套一层。值班长的名字换过几遍，壶还对着同个接水杯。",
			"hooks": {
				"passive": {"energy": 1, "no_rest_heal": true},
			},
		},
		{
			"id": "cursed_key",
			"name_cn": "借用总钥匙",
			"name_en": "Cursed Key",
			"tier": t,
			"description_cn": "每回合开始时额外获得 1 点能量。每打开一个非首领物资箱，获得 1 张随机思想钢印牌。",
			"flavor_cn": "你转动总钥匙，工牌背面随即多个浅孔。公用箱忘了谁拿过东西，发工牌的人有的是耐心数。",
			"hooks": {
				"passive": {"energy": 1},
				"on_chest_open": [
					{"op": "custom", "handler": "cursed_key", "params": {}},
				],
			},
		},
		{
			"id": "ectoplasm",
			"name_cn": "冻结账户",
			"name_en": "Ectoplasm",
			"tier": t,
			"allowed_acts": [1],
			"description_cn": "在每回合开始时获得 1 点额外能量。你不能再获得任何信用点。",
			"flavor_cn": "你把账户卡推到底，主机背后的散热扇转快了些。收款窗仍结着那枚淡蓝的冻结戳。",
			"hooks": {
				"passive": {"energy": 1, "no_gold_gain": true},
			},
		},
		{
			"id": "empty_cage",
			"name_cn": "空档案盒",
			"name_en": "Empty Cage",
			"tier": t,
			"description_cn": "拾取时，从你的牌组中移除最多 2 张牌。",
			"flavor_cn": "你从旧档案盒抽出两张活页，压纸簧底留下两个浅窝。新表上有补录栏，没给撤走的纸留地方。",
			"hooks": {
				"on_pickup": [
					{"op": "custom", "handler": "empty_cage", "params": {"count": 2}},
				],
			},
		},
		{
			"id": "frozen_core",
			"name_cn": "冷凝核心",
			"name_en": "Frozen Core",
			"tier": t,
			"character_lock": de,
			"replaces_relic": "cracked_core",
			"description_cn": "替换开裂的电弧芯。如果你在回合结束时仍有空的充能模块槽位，生成 1 个冷凝充能模块。",
			"flavor_cn": "你沿旧裂隙描了一遍，指尖正好跟上一股凉意。包上冷凝层后，工艺图把同一条缝改叫分配槽。",
			"hooks": {
				"on_player_turn_end": [
					{"op": "custom", "handler": "frozen_core", "params": {}},
				],
			},
		},
		{
			"id": "fusion_hammer",
			"name_cn": "熔接锤",
			"name_en": "Fusion Hammer",
			"tier": t,
			"description_cn": "在每回合开始时获得 1 点额外能量。你不能再在维修工作台锻造升级卡牌。",
			"flavor_cn": "你扶住锤柄，供能母线的振动一直传到肩头。工具借出栏被焊花烫穿，整条线倒还在名册上。",
			"hooks": {
				"passive": {"energy": 1, "no_rest_smith": true},
			},
		},
		{
			"id": "holy_water",
			"name_cn": "双路供能管",
			"name_en": "Holy Water",
			"tier": t,
			"character_lock": wa,
			"replaces_relic": "pure_water",
			"description_cn": "替换隔离供能管。在每场战斗开始时，将 3 张应急电源加入你的手牌。",
			"flavor_cn": "你循着两条备用馈线各摸到一颗保险丝。盒盖里有张手画草图，停电时也能看懂该从哪边合闸。",
			"hooks": {
				"on_combat_start_post_draw": [
					{"op": "add_card_hand", "card_id": "miracle", "amount": 3},
				],
			},
		},
		{
			"id": "hovering_kite",
			"name_cn": "回收翼片",
			"name_en": "Hovering Kite",
			"tier": t,
			"character_lock": si,
			"description_cn": "每回合当你首次弃置一张牌时，获得 1 点能量。",
			"flavor_cn": "你把薄翼从回收口掀开，一片旧废标挂在翼尖。上班时贴得平平整整，下班回来它就张着。",
			"hooks": {
				"on_card_discard": [
					{"op": "custom", "handler": "hovering_kite", "params": {"energy": 1}},
				],
			},
		},
		{
			"id": "inserter",
			"name_cn": "自动插装臂",
			"name_en": "Inserter",
			"tier": t,
			"character_lock": de,
			"has_counter": true,
			"default_counter": 0,
			"description_cn": "每 2 个回合，在回合开始时获得 1 个充能模块槽位。",
			"flavor_cn": "你听夹爪推到底，稍过一拍弹簧才把它带回来。老工人敲桌催午饭，也沿用了这个节奏。",
			"hooks": {
				"on_player_turn_start": [
					{"op": "custom", "handler": "inserter", "params": {"interval": 2, "slots": 1}},
				],
			},
		},
		{
			"id": "mark_of_pain",
			"name_cn": "承压钢印",
			"name_en": "Mark of Pain",
			"tier": t,
			"character_lock": ic,
			"description_cn": "在每回合开始时获得 1 点额外能量。在每场战斗开始时，将 2 张伤口洗入你的抽牌堆。",
			"flavor_cn": "你从钢印底下抽出原始承压记录。监试、复核各有一栏，挨过压力的那一个只填机号。",
			"hooks": {
				"passive": {"energy": 1},
				"on_combat_start": [
					{"op": "add_card_draw", "card_id": "wound", "amount": 2, "position": "random"},
				],
			},
		},
		{
			"id": "nuclear_battery",
			"name_cn": "核电池",
			"name_en": "Nuclear Battery",
			"tier": t,
			"character_lock": de,
			"description_cn": "在每场战斗开始时，生成 1 个等离子充能模块。",
			"flavor_cn": "你揭起剂量标签的一角，底下躺着一张晒白的旧签。交接记录专门记换签的日期，没记守在旁边的人。",
			"hooks": {
				"on_combat_start": [
					{"op": "channel_orb", "orb_type": STS.OrbType.PLASMA, "amount": 1},
				],
			},
		},
		{
			"id": "pandoras_box",
			"name_cn": "混装周转箱",
			"name_en": "Pandora's Box",
			"tier": t,
			"description_cn": "拾取时，变化牌组中所有基础攻击牌与基础防御牌。",
			"flavor_cn": "你从泡棉里抠出一个配件，轮廓和旧箱底严丝合缝。翻到接口那面，才看见另一家工厂的铆钉。",
			"hooks": {
				"on_pickup": [
					{"op": "custom", "handler": "pandoras_box", "params": {}},
				],
			},
		},
		{
			"id": "philosophers_stone",
			"name_cn": "公共增压阀",
			"name_en": "Philosopher's Stone",
			"tier": t,
			"description_cn": "在每回合开始时获得 1 点额外能量。所有敌人初始拥有 1 点力量。",
			"flavor_cn": "你关掉自己这边的阀表，邻线的表针还在抖。公共母管上的铜牌从两边走廊都能看见。",
			"hooks": {
				"passive": {"energy": 1},
				"on_combat_start": [
					{"op": "apply_power_all", "power_id": "strength", "amount": 1, "target": "all_enemies"},
				],
			},
		},
		{
			"id": "ring_of_the_serpent",
			"name_cn": "连续刀架",
			"name_en": "Ring of the Serpent",
			"tier": t,
			"character_lock": si,
			"replaces_relic": "ring_of_the_snake",
			"description_cn": "替换快拆刀架。在你的每个回合开始时，额外抽 1 张牌。",
			"flavor_cn": "你把手腕收回旧位置，连杆在袖底推来下一把刀。握柄上的磨光处一道挨一道，像换班时伸出的手。",
			"hooks": {
				"passive": {"draw_per_turn": 1},
			},
		},
		{
			"id": "runic_cube",
			"name_cn": "损耗记录盒",
			"name_en": "Runic Cube",
			"tier": t,
			"character_lock": ic,
			"description_cn": "每当你在战斗中失去生命值时，抽 1 张牌。",
			"flavor_cn": "你敲了敲梁上的记录盒，里面立刻吐出一截纸。你指节留下的颤线，就夹在两次吊舱撞击的记录之间。",
			"hooks": {
				"on_hp_loss": [
					{"op": "draw", "amount": 1},
				],
			},
		},
		{
			"id": "runic_dome",
			"name_cn": "盲控头罩",
			"name_en": "Runic Dome",
			"tier": t,
			"description_cn": "在每回合开始时获得 1 点额外能量。你无法再看到敌人的行动意图。",
			"flavor_cn": "罩盖落下，你面前只剩一盏供电灯。外面的动静编不进表格，表格倒是从来不用留白。",
			"hooks": {
				"passive": {"energy": 1, "hide_enemy_intent": true},
			},
		},
		{
			"id": "runic_pyramid",
			"name_cn": "手牌寄存器",
			"name_en": "Runic Pyramid",
			"tier": t,
			"description_cn": "在你的回合结束时，不再弃置你的手牌。",
			"flavor_cn": "你把未完工的指令寄回原格，仓单留在自己口袋里。交班钟响了，那张纸还贴着你的体温。",
			"hooks": {
				"passive": {"retain_hand": true},
			},
		},
		{
			"id": "sacred_bark",
			"name_cn": "双倍计量阀",
			"name_en": "Sacred Bark",
			"tier": t,
			"description_cn": "针剂的效果翻倍。",
			"flavor_cn": "你用手比过旧泵和新泵的行程，原先的量筒矮了一半。大号筒身上的押金戳也大了一号。",
			"hooks": {
				"passive": {"double_potion_potency": true},
			},
		},
		{
			"id": "slavers_collar",
			"name_cn": "强制勤务环",
			"name_en": "Slaver's Collar",
			"tier": t,
			"description_cn": "在首领与精英战斗中，每回合开始时获得 1 点额外能量。",
			"flavor_cn": "你转动腕环想松一口，内衬的汗痕已经干白。贵宾专用的识别头朝外，扣搭却朝向你够不到的一侧。",
			"hooks": {
				"passive": {"elite_boss_energy": 1},
			},
		},
		{
			"id": "snecko_eye",
			"name_cn": "随机调度镜",
			"name_en": "Snecko Eye",
			"tier": t,
			"description_cn": "每回合额外抽 2 张牌。在每场战斗开始时陷入混乱状态（抽到的牌耗能随机为 0–3）。",
			"flavor_cn": "你透过调度镜看见费率翻牌，翻到背面才显出数字。柜台前写着明码计价，牌上每一个字都是真的。",
			"hooks": {
				"passive": {"draw_per_turn": 2},
				"on_combat_start": [
					{"op": "apply_power", "power_id": "confused", "amount": 1, "target": "self"},
				],
			},
		},
		{
			"id": "sozu",
			"name_cn": "封闭储液管",
			"name_en": "Sozu",
			"tier": t,
			"description_cn": "在每回合开始时获得 1 点额外能量。你不能再获得任何针剂。",
			"flavor_cn": "你摸到储液管的旧补口，铅封一直糊到螺纹底。灌装厂的厂徽小小凸起，隔着手套也能认出。",
			"hooks": {
				"passive": {"energy": 1, "no_potions": true},
			},
		},
		{
			"id": "tiny_house",
			"name_cn": "移动维修站",
			"name_en": "Tiny House",
			"tier": t,
			"description_cn": "拾取时，获得 1 支随机针剂、50 信用点、最大生命值 +5、1 份卡牌奖励，并随机升级 1 张牌。",
			"flavor_cn": "你支开折板，一张维修台便架在膝前。抽屉里，螺丝会滚进物资格，钱格的隔板倒是一直钉得很严。",
			"hooks": {
				"on_pickup": [
					{"op": "custom", "handler": "tiny_house", "params": {"gold": 50, "max_hp": 5}},
				],
			},
		},
		{
			"id": "velvet_choker",
			"name_cn": "限次控制环",
			"name_en": "Velvet Choker",
			"tier": t,
			"has_counter": true,
			"default_counter": 0,
			"description_cn": "在每回合开始时获得 1 点额外能量。你每回合最多只能打出 6 张牌。",
			"flavor_cn": "你屈指拨到第六槽，控制环咔地一声停住。内衬换成了软布，那声响一点没轻。",
			"hooks": {
				"passive": {"energy": 1, "max_cards_per_turn": 6},
			},
		},
		{
			"id": "violet_lotus",
			"name_cn": "待机回馈阀",
			"name_en": "Violet Lotus",
			"tier": t,
			"character_lock": wa,
			"description_cn": "每当你退出待机模式时，额外获得 1 点能量（共 3 点）。",
			"flavor_cn": "你从待机侧松开阀门，回流管把最后一点余压送回主线。小窗上的纸花抬了一下，又贴回玻璃。",
			"hooks": {
				"passive": {"calm_exit_bonus_energy": 1},
			},
		},
		{
			"id": "wrist_blade",
			"name_cn": "腕刃",
			"name_en": "Wrist Blade",
			"tier": t,
			"character_lock": si,
			"description_cn": "所有耗能为 0 的攻击牌额外造成 4 点伤害。",
			"flavor_cn": "你攥拳时，护腕滑扣刚好抵住指节。袖口有人用细布包过，刀轨再响，衣料也不至于先开线。",
			"hooks": {
				"passive": {"zero_cost_attack_bonus": 4},
			},
		},
	]


static func _get_shop_relics() -> Array:
	var t: int = STS.RelicTier.SHOP
	var ic: int = STS.CharacterClass.IRONCLAD
	var si: int = STS.CharacterClass.SILENT
	var de: int = STS.CharacterClass.DEFECT
	var wa: int = STS.CharacterClass.WATCHER
	return [
		{
			"id": "brimstone",
			"name_cn": "硫磺滤罐",
			"name_en": "Brimstone",
			"tier": t,
			"character_lock": ic,
			"description_cn": "在你的回合开始时，你获得 2 点力量，所有敌人获得 1 点力量。",
			"flavor_cn": "你擦去罐侧的锈粉，白漆写着公共排风。上面一道红漆把同样四个字描得更重，盖住了报修人的签名。",
			"hooks": {
				"on_player_turn_start": [
					{"op": "apply_power", "power_id": "strength", "amount": 2, "target": "self"},
					{"op": "apply_power_all", "power_id": "strength", "amount": 1, "target": "all_enemies"},
				],
			},
		},
		{
			"id": "cauldron",
			"name_cn": "配剂反应釜",
			"name_en": "Cauldron",
			"tier": t,
			"description_cn": "拾取时，立即为你配制 5 支随机针剂供你拾取。",
			"flavor_cn": "你挨近釜盖，五个取样孔各有一圈颜色不同的垢。摊主隔着抹布捏瓶颈，标签由买主自己贴。",
			"hooks": {
				"on_pickup": [
					{"op": "custom", "handler": "cauldron", "params": {"count": 5}},
				],
			},
		},
		{
			"id": "chemical_x",
			"name_cn": "工坊试剂X",
			"name_en": "Chemical X",
			"tier": t,
			"description_cn": "你所有耗能为 X 的卡牌的效果次数额外增加 2。",
			"flavor_cn": "你在采购账里往前翻了十几年，每一页都订同一种临时试剂。瓶上的 X 已经印了整整一版铅字。",
			"hooks": {
				"passive": {"x_cost_bonus": 2},
			},
		},
		{
			"id": "clockwork_souvenir",
			"name_cn": "发条计时器",
			"name_en": "Clockwork Souvenir",
			"tier": t,
			"description_cn": "在每场战斗开始时，获得 1 层防错保险。",
			"flavor_cn": "你从发条盒里听见一声轻磕，第一格齿面泛出一道白痕。连在旁边的故障蜂鸣器始终没响。",
			"hooks": {
				"on_combat_start": [
					{"op": "apply_power", "power_id": "artifact", "amount": 1, "target": "self"},
				],
			},
		},
		{
			"id": "dollys_mirror",
			"name_cn": "光学复印台",
			"name_en": "Dolly's Mirror",
			"tier": t,
			"description_cn": "拾取时，选择你牌组中的 1 张牌，获得它的 1 张复制品。",
			"flavor_cn": "你调平第二块镜片，旧卡上的线路便落在空白板上。原持有人的手印也浮在光里，怎么描都留不下来。",
			"hooks": {
				"on_pickup": [
					{"op": "custom", "handler": "dollys_mirror", "params": {}},
				],
			},
		},
		{
			"id": "frozen_eye",
			"name_cn": "队列观察窗",
			"name_en": "Frozen Eye",
			"tier": t,
			"description_cn": "查看抽牌堆时，卡牌将按照实际被抽到的精确顺序排列显示。",
			"flavor_cn": "你隔着队列窗看清下一件料的号码。窗缝窄得只能递进一张申诉单，里面连一只接单的手都没有。",
			"hooks": {
				"passive": {"ordered_draw_pile_view": true},
			},
		},
		{
			"id": "hand_drill",
			"name_cn": "手钻",
			"name_en": "Hand Drill",
			"tier": t,
			"description_cn": "每当你击破一名敌人的格挡时，给予其 2 层易伤。",
			"flavor_cn": "你拂过手钻背面，一片新铝屑挂住袖口。前一位才卸过护板，连借用签上的铅笔灰都没吹净。",
			"hooks": {
				"passive": {"vulnerable_on_block_break": 2},
			},
		},
		{
			"id": "lees_waffle",
			"name_cn": "值班营养饼",
			"name_en": "Lee's Waffle",
			"tier": t,
			"description_cn": "拾取时，最大生命值提高 7 点，并回复所有生命值。",
			"flavor_cn": "你展开值班饼的纸袋，配餐员交过两次班，签名一深一浅。饼沿留下的那道折线，正好够两个人掰。",
			"hooks": {
				"on_pickup": [
					{"op": "increase_max_hp", "amount": 7},
					{"op": "heal", "pct_max_hp": 1.0, "target": "self"},
				],
			},
		},
		{
			"id": "medical_kit",
			"name_cn": "医疗箱",
			"name_en": "Medical Kit",
			"tier": t,
			"description_cn": "现在可以打出原本无法打出的状态牌。打出状态牌时将其消耗。",
			"flavor_cn": "你闭眼在医疗箱里走了一遍，棉、夹、钳依次碰到指尖。夜班用布条给钳柄缠了个结，手忙时也认得。",
			"hooks": {
				"passive": {"playable_statuses": true},
			},
		},
		{
			"id": "membership_card",
			"name_cn": "黑市折扣卡",
			"name_en": "Membership Card",
			"tier": t,
			"description_cn": "所有拾荒黑市商品一律 5 折！",
			"flavor_cn": "你翻过折扣卡，卡背写着让利归前台承担。签收处只有一个名字，和站柜台的人工牌上一样。",
			"hooks": {
				"passive": {"shop_discount": 0.5},
			},
		},
		{
			"id": "melange",
			"name_cn": "预读采样器",
			"name_en": "Melange",
			"tier": t,
			"character_lock": wa,
			"description_cn": "每当你洗牌时，预读 3。",
			"flavor_cn": "你听见料斗越过复位线，读头提前念出底下三个料号。仓库墙上挂着一只小喇叭，早班还没到它就先开口。",
			"hooks": {
				"on_shuffle": [
					{"op": "scry", "amount": 3},
				],
			},
		},
		{
			"id": "orange_pellets",
			"name_cn": "复合清除剂",
			"name_en": "Orange Pellets",
			"tier": t,
			"description_cn": "每当你在同一回合内同时打出攻击、技能与能力牌各至少 1 张时，移除你身上的全部负面效果。",
			"flavor_cn": "你摸到三个分装室共用的拉环，封蜡上只压着一个指窝。制剂员腾不出第二只干净的手。",
			"hooks": {
				"on_card_play": [
					{"op": "custom", "handler": "orange_pellets", "params": {}},
				],
			},
		},
		{
			"id": "orrery",
			"name_cn": "轨道演算仪",
			"name_en": "Orrery",
			"tier": t,
			"description_cn": "拾取时，立即获得 5 份卡牌奖励并可逐一选择加入牌组。",
			"flavor_cn": "你拨开五只同心转盘，旧任务磁带各自在槽内沙沙作响。最外圈的借阅签脏得最早，最里圈那张还有纸香。",
			"hooks": {
				"on_pickup": [
					{"op": "custom", "handler": "orrery", "params": {"count": 5}},
				],
			},
		},
		{
			"id": "prismatic_shard",
			"name_cn": "多路转接件",
			"name_en": "Prismatic Shard",
			"tier": t,
			"description_cn": "战斗卡牌奖励现在可能包含任意职业的卡牌以及无色牌（若原本无充能模块槽位则获得 1 个）。",
			"flavor_cn": "你沿转接线看见三种厂号刻得差不多深。它们谁也不认谁的插座，焊锡把三家认到了一处。",
			"hooks": {
				"passive": {"prismatic_rewards": true, "min_orb_slots": 1},
			},
		},
		{
			"id": "runic_capacitor",
			"name_cn": "模块电容组",
			"name_en": "Runic Capacitor",
			"tier": t,
			"character_lock": de,
			"description_cn": "在每场战斗开始时，获得 3 个额外的充能模块槽位。",
			"flavor_cn": "你揭开急修班的插线排，每只备用槽都留着单独的螺钉。哪只烧了，就只需叫醒负责那只的人。",
			"hooks": {
				"on_combat_start": [
					{"op": "add_orb_slot", "amount": 3},
				],
			},
		},
		{
			"id": "sling_of_courage",
			"name_cn": "精英测距索",
			"name_en": "Sling of Courage",
			"tier": t,
			"description_cn": "在精英战斗开始时，获得 2 点力量。",
			"flavor_cn": "你解开巡检索，只有重装单位那段刻度被手汗洇开。普通巡检用不到它，腰带却一直替它承着分量。",
			"hooks": {
				"on_combat_start": [
					{"op": "custom", "handler": "sling_of_courage", "params": {"strength": 2}},
				],
			},
		},
		{
			"id": "strange_spoon",
			"name_cn": "回收分流阀",
			"name_en": "Strange Spoon",
			"tier": t,
			"description_cn": "打出原本会消耗的牌时，有 50% 的概率将它放入弃牌堆。",
			"flavor_cn": "你举起分流阀对着光，阀芯比废料口偏了一点。回收带上有人放了只搪瓷盆，等着听那一响。",
			"hooks": {
				"passive": {"exhaust_save_chance": 0.5},
			},
		},
		{
			"id": "the_abacus",
			"name_cn": "算盘",
			"name_en": "The Abacus",
			"tier": t,
			"description_cn": "每当你洗牌时，获得 6 点格挡。",
			"flavor_cn": "你拨过最末一颗算珠，露出底下反复擦过的防护清单。最后那栏薄得再写一次就要破。",
			"hooks": {
				"on_shuffle": [
					{"op": "block", "amount": 6, "target": "self", "unmodified": true},
				],
			},
		},
		{
			"id": "toolbox",
			"name_cn": "工具箱",
			"name_en": "Toolbox",
			"tier": t,
			"description_cn": "在每场战斗开始时，从 3 张随机无色牌中选择 1 张加入手牌。",
			"flavor_cn": "你打开箱盖，三个工具名下只印一个签字格。上一个来借的人用铅笔画了箭头，免得大家还认他的账。",
			"hooks": {
				"on_combat_start_post_draw": [
					{"op": "discover_card", "pool": "colorless", "choices": 3, "amount": 1},
				],
			},
		},
		{
			"id": "twisted_funnel",
			"name_cn": "喷雾漏斗",
			"name_en": "Twisted Funnel",
			"tier": t,
			"character_lock": si,
			"description_cn": "在每场战斗开始时，给予所有敌人 4 层中毒。",
			"flavor_cn": "你用拇指沿漏斗末端捋过一遍，扁口的锤印排列得很匀。台面上干过的旧液痕，展开来正像一把扇子。",
			"hooks": {
				"on_combat_start": [
					{"op": "apply_power_all", "power_id": "poison", "amount": 4, "target": "all_enemies"},
				],
			},
		},
	]
