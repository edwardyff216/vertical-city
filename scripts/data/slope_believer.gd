extends RefCounted
## F06 的坡道。两种观察结果互斥，通往战斗的分支在战胜后才发放核心卡。

static func register(registry: Node) -> void:
	registry.register_cards([
		{
			"id": "absurd_resonance", "name_cn": "荒诞共鸣", "name_en": "Absurd Resonance",
			"flavor_cn": "你肩上的白灰早已拍净。走上平地以后，坡上那声细叫还是每隔几步就从你衣领里漏出来。",
			"color": STS.CardColor.CURSE, "type": STS.CardType.CURSE,
			"rarity": STS.CardRarity.SPECIAL, "target": STS.CardTarget.NONE,
			"cost": STS.COST_UNPLAYABLE, "unplayable": true,
			"description_cn": "不能打出。", "effects": [], "art_id": "normality",
		}, {
			"id": "f06_core_feedback", "name_cn": "堆芯回授", "name_en": "Core Feedback",
			"flavor_cn": "你托着回授板下坡。它在掌心微微发热，背面的「运输损耗由个人承担」烫得格外清楚。",
			"color": STS.CardColor.COLORLESS, "type": STS.CardType.SKILL,
			"rarity": STS.CardRarity.SPECIAL, "target": STS.CardTarget.SELF,
			"cost": 1, "base_block": 9, "up_block": 3, "base_magic": 1,
			"description_cn": "获得 !B! 点格挡，抽 !M! 张牌。",
			"effects": [{"op": "block", "amount": "!B!"}, {"op": "draw", "amount": "!M!"}],
			"art_id": "safety",
		},
	])
	registry.register_encounter("sealed_ramp_guard", {
		"name_cn": "屏蔽层内的闸卫", "act": 2, "pool": "event", "weight": 1.0,
		"enemies": ["spheric_guardian", "byrd"],
	})
	registry.register_event({
		"id": "slope_believer", "name_cn": "坡道上的信徒", "name_en": "Believer on the Ramp",
		"acts": [2], "story_floor": 6, "description_cn": "你听见水泥坡上传来一阵细叫。推石头的人说，那是去塔顶的路。",
		"pages": {
			"intro": {
				"location_cn": "F06  /  原子朋克",
				"text_cn": "一条宽阔的防辐射混凝土斜坡笔直通向天花板裂口。一个穿着褪色核能宣传服的男人正用额头死死抵着一块一人高的巨石往上挪，口中念叨着“西西弗斯大人让我推到塔顶”。",
				"voices": [
					{"speakerTag": "EYE", "text_cn": "这条斜坡尽头被塌方封死了。他在物理意义上推不到任何地方。"},
					{"speakerTag": "SISYPHUS", "text_cn": "……我发誓，我这辈子没让任何人推过这玩意儿。"},
				],
				"options": [
					{"label_cn": "一起推一把。", "sublabel_cn": "获得 1 件随机遗物 / 加入思想钢印「荒诞共鸣」",
						"effects": [{"op": "event_add_random_relic"}, {"op": "event_add_curse", "card_id": "absurd_resonance"}], "next_page": "push"},
					{"label_cn": "轰开混凝土。", "sublabel_cn": "进入特殊战斗 / 胜利获得 F06 核心卡「堆芯回授」",
						"effects": [], "next_page": "shell"},
					{"label_cn": "安抚石头并骗他“推到顶了”。", "sublabel_cn": "移除 1 张牌 / 回复 10 HP",
						"condition": {"has_removable": true}, "disabled_reason_cn": "牌组中没有可移除的牌",
						"effects": [{"op": "event_remove_card_choose"}, {"op": "event_heal", "amount": 10}], "next_page": "summit"},
					{"label_cn": "假装没听见。", "sublabel_cn": "离开", "effects": [], "next_page": "leave"},
				],
			},
			"push": {
				"text_cn": "你们一起抵到擦痕上。男人把挂在胸前的东西摘给你，说是带班津贴。你走出去两步，那声叫还跟着你，连通讯器关掉都没用。",
				"voices": [{"speakerTag": "HEAD", "text_cn": "等等，别看他了——听见了吗？那块石头正在尖叫：“我们要去哪里？！救命啊！快把我放下来！这疯子已经顶着我撞墙三天了！尖叫！！！”"}],
				"options": [{"label_cn": "把肩上的白灰掸掉。", "effects": [], "next_page": "leave"}],
			},
			"shell": {
				"text_cn": "你把手掌搭上灰壳。缝里透出一圈绿光，紧挨着还有一颗绿豆大的充电灯。你指节底下，两盏灯一齐转红。",
				"voices": [{"speakerTag": "HAND", "text_cn": "别跟一块混凝土共情了。轰开外层，看看里面到底封着什么值钱玩意儿。"}],
				"options": [{"label_cn": "把外壳掀开。", "sublabel_cn": "进入战斗",
					"effects": [{"op": "event_start_combat", "encounter_id": "sealed_ramp_guard", "post_page": "core"}]}],
			},
			"core": {
				"text_cn": "你等到最后一个光圈熄掉，才从碎石里拔出回授板。铭牌上有两栏，堆芯归六层所有，运输损耗由个人承担。",
				"options": [{"label_cn": "接好回授板，走下坡道。", "sublabel_cn": "获得 F06 核心卡「堆芯回授」",
					"effects": [{"op": "event_add_card", "card_id": "f06_core_feedback"}], "next_page": "leave"}],
			},
			"summit": {
				"text_cn": "你把手掌贴在石头上，等它在坡面停稳才报站。他松开手，说原来塔顶也是这股湿石灰味。你替他垫稳石块，在扶手边空出的位置坐了一会儿。",
				"options": [{"label_cn": "让他再歇一会儿。", "effects": [], "next_page": "leave"}],
			},
		},
	})
