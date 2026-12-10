extends RefCounted
## 巴别塔自下而上的楼层表。行号即物理层号，F00 藏身处独立于探索层。

const COLUMNS: int = 2
const ROWS: int = 10
const TIERS: Array[Dictionary] = [
	{"last_floor": 4, "tier_cn": "底层", "tier_en": "Lower Tier", "target_minutes": 9},
	{"last_floor": 7, "tier_cn": "中层", "tier_en": "Middle Tier", "target_minutes": 12},
	{"last_floor": 12, "tier_cn": "高层", "tier_en": "Upper Tier", "target_minutes": 20},
]
const FLOORS: Array[Dictionary] = [
	{
		"name_cn": "柴油朋克", "name_en": "Dieselpunk", "accent": Color("#b67c43"),
		"story_event_id": "wage_noticeboard",
		"description": "塔底的重油动力基座由外包维修工维持。反抗从这里的夜班泵站开始。",
		"opening_cn": "你跨过黄线，鞋底在花纹钢板上滑了一下。共工的停工通知钉在柴油泵旁，底下十二只饭盒排得很齐。泵还在转，接班铃响了整整一遍。",
		"radio_cn": "你听见铃没有，孩子？共工的人把饭盒留下了。去看告示最下面那行，别让收纸的人揭走。",
		"report": "泵站公示栏里的蓝单写着六个月维护津贴，实发栏空白。总包商在右上角批了两个字「送审」，经办处在 F02。",
	}, {
		"name_cn": "蒸汽朋克", "name_en": "Steampunk", "accent": Color("#c69a6d"),
		"description": "F01 头顶的监工穿着熨平的礼服，由差分机核算每个工班应扣的薪水。",
		"opening_cn": "你在差分机前蹭掉鞋底的油。泵站那张蓝色领薪单在滚筒里多出一排孔，监工用白手套把它送进标着「雇工端异常」的气筒。",
		"radio_cn": "打孔时听着像下雨。你等滚筒停下，看蓝单往哪儿送。以前我们还能追着它一路问上去。",
		"report": "差分机把六个月的阵列工钱核成零。蓝单上新打的孔眼全落在「身份待验」一栏，下一站是 F03 的雇工登记处。",
	}, {
		"name_cn": "赛博朋克", "name_en": "Cyberpunk", "accent": Color("#70bcd8"),
		"description": "义体橱窗昼夜发光。算法按工人的动作效率计件，连装回手掌的费用也从工资里扣。",
		"opening_cn": "你把手搁上义体店的玻璃。橱窗里一只标价的手跟你同时张开。柜员拿蓝单试了六个工号，门外六个人都在，屏上六格全灰。",
		"radio_cn": "登记处爱说查无此人。把手放好，别按那个替他们签收的格子。……我说过这句话吗？",
		"report": "义体橱窗昼夜营业。六名检修工被登记为离岗，指印却还在换班簿上。供电商据此撤掉了阵列的检修电额。",
	}, {
		"name_cn": "特斯拉朋克", "name_en": "Teslapunk", "accent": Color("#b5a1ee"),
		"description": "高压电弧在瓷瓶间跳动。掌管输配电的家族可以在调度台上切断整条街的能源。",
		"opening_cn": "你经过一排瓷瓶，袖口的纤维全立了起来。大厅挂着「全塔供电」的灯牌，阵列检修班的表却走得一点声也没有。玻璃下面压着一张停供回执。",
		"radio_cn": "你那边响了一下，我这儿也暗了一下。别忙着应我。先看看回执是谁签收的。",
		"report": "展厅的电弧每半分钟亮一次。阵列检修线的供电盘贴着停供回执，抄送 F05 指挥厅，签收章上的油墨还沾手。",
	}, {
		"name_cn": "NASA / 磁带朋克", "name_en": "NASApunk / Cassette Futurism", "accent": Color("#d9af75"),
		"description": "发射指挥大厅沿墙排着磁带柜。控制台上每一盏指示灯都有一张手写的检修卡。",
		"opening_cn": "你推开指挥厅的门，磁带刚好转到掌声。值班员把带盒翻过来。背标上是那张停供回执的编号，还有一行铅笔小字：「阵列空载，重播上次试车。」",
		"radio_cn": "别替他们倒带。往下听，掌声收干净了，才轮到那个管电的人开口。",
		"report": "控制室按时播放试车成功的掌声。磁带背轨录下一个疑问：「反应堆没送电，这个读数是哪来的？」提问人的工号随后被念了两遍。",
	}, {
		"name_cn": "原子朋克", "name_en": "Atompunk", "accent": Color("#9db78c"),
		"story_event_id": "slope_believer",
		"description": "防辐射混凝土把参观廊和反应堆围成两圈。每道闸门前都挂着换班用的剂量计。",
		"opening_cn": "你掀起参观廊的铅帘，讲解员的剂量表稳稳指着零。里侧计量台上，阵列试车那一天的封条还在。记录写着满负荷，封蜡连一道指甲印也没有。",
		"radio_cn": "你那边计数器响得太密。……别关，是我得换口气。上层门厅里有张签批桌，我就在附近。",
		"report": "参观牌承诺双重核验。阵列值班表上的功率曲线连上一回的墨渍都照抄，复核签字由 F07 礼厅代收。",
	}, {
		"name_cn": "装饰艺术朋克", "name_en": "Decopunk / Art Deco", "accent": Color("#d3af78"),
		"description": "签批厅的镀金门柱左右对称。维生室和通向上层的检修廊藏在黄铜饰板后。",
		"opening_cn": "你走过铺着黑白大理石的签批厅。阵列检修单绕了七层，签名栏盖着「转呈」，日期倒是一天也没耽搁。墙后一条软管轻碰你的指节，停一下，又碰一下。",
		"radio_cn": "把手放好。左边那扇铜门后面，你会先听见泵，再看见我。进来吧，孩子。",
		"report": "礼厅墙上每位签批人都有一块黄铜名牌。阵列检修单在柜底留下七道复写痕，只有转呈人，没有付款人。",
	}, {
		"name_cn": "钟表 / 发条朋克", "name_en": "Clockpunk", "accent": Color("#bf9667"),
		"description": "居民按主钟分配的时段出入。上行梯穿过钟摆井，尽头是调校全层发条的工间。",
		"opening_cn": "你推开主钟工间的铜门，习惯性摸到收听钮，把手放了下来。两只报时锤先后敲响，一声给整点，一声给迟到的人扣钱。你自己数完了它们之间的三秒。",
		"report": "主钟校验簿对外只印整点。内页记着阵列最后一次到岗的钟点，比核销日期早了六个月。",
	}, {
		"name_cn": "生物朋克", "name_en": "Biopunk", "accent": Color("#87baa6"),
		"description": "培养槽沿诊疗廊排开。要取走一副培好的器官，病人得先把下一年的工时押给诊所。",
		"opening_cn": "你走进诊疗廊，先闻到湿棉布的味道。六个被算法销了号的维修工，在候诊簿上各有一个清楚的拇指印。咳得最厉害的那个替后面五个人捏着号。",
		"report": "诊疗窗承诺人人都能换一副肺。六名检修工的肺部复查按周收费，收费期覆盖了他们在工账上「不存在」的整整半年。",
	}, {
		"name_cn": "纳米朋克", "name_en": "Nanopunk", "accent": Color("#98aecf"),
		"description": "微粒工坊替塔体修补裂纹。工人用滤网兜住废料，交班时连灰尘也要过秤。",
		"opening_cn": "你伸手接住展示墙上落下来的一点灰。墙上的裂纹正慢慢合拢。清灰工从滤网里拨出一小片检修牌，阵列换件的日期覆在旧日期上，一共覆了三次。",
		"report": "展示墙上的裂纹会自行修补。阵列检修牌也按月覆盖新涂层，下面那颗没换过的固定铆钉仍带着出厂漆。",
	}, {
		"name_cn": "太阳朋克", "name_en": "Solarpunk", "accent": Color("#c9c783"),
		"description": "高架集光板随太阳转动。板阵下的住宅要向上层温室购买每天的照明时段。",
		"opening_cn": "你刚踩进温室的影子，日光就从照相用的白桌布上挪开了。桌下的观测员趁这点暗，把原始底片迎着天光给你看。那颗灰点在相邻两格里换了位置。",
		"report": "集光廊在白墙上晒鲜花。背阴处冲洗出来的底片记下天体直径四十米，送呈栏印着 F12，回执栏一片白。",
	}, {
		"name_cn": "宗教朋克", "name_en": "Ecclesia / Religious Punk", "accent": Color("#c29eb4"),
		"description": "塔顶教廷在玫瑰窗下宣读获救名单。教皇签过的戒严令从这里送往全塔。",
		"opening_cn": "你推开塔顶礼拜厅的门，印字机正在吐纸。一卷是观测站刚送来的撞击预报，一卷是通告草样。草样有教皇的签字，事由一栏已经排好「共工」。",
		"report": "塔顶留着阵列预算历次转呈的正本。最后一栏是终产者签下的「暂缓支付」。楼下六张空工资条，在这里是一行很小的字。",
	},
]
const COUNT: int = 12
# Each act's eight narrative hours are shared equally by its floors.
const BOUNDARY_MINUTES := [1440, 1320, 1200, 1080, 960, 800, 640, 480, 384, 288, 192, 96, 0]
const TIER_IDS := ["LOWER", "MIDDLE", "UPPER"]
const IMPACT_CN := "你看着归零的读数。直径四十米的陨石从塔腰斜切过去，没有声音。对面的窗户慢慢往下滑，桌上的镇纸还在原处。教廷的备用播报先一步响了：「共工招致神罚。」你手里的停维工单，比总攻令早了六个月。"


static func state_at(number: int, row: int = -1, cleared: bool = false) -> Dictionary:
	var act := act_for(number)
	if act == 0:
		return {}
	var start: int = BOUNDARY_MINUTES[number - 1]
	var finish: int = BOUNDARY_MINUTES[number]
	# Row zero is the entry. Entering the boss hall leaves time for the encounter.
	var minute := finish if cleared else start - floori(float(start - finish) * clampi(row, 0, ROWS) / (ROWS + 1))
	@warning_ignore("integer_division")
	var clock := "T-%02d:%02d" % [minute / 60, minute % 60]
	return {"floorId": "F%02d" % number, "tier": TIER_IDS[act - 1], "countdown": clock}


static func act_for(number: int) -> int:
	if number < 1 or number > COUNT:
		return 0
	for index: int in TIERS.size():
		if number <= int(TIERS[index].last_floor):
			return index + 1
	return 0


static func last_floor_of_act(act: int) -> int:
	return int(TIERS[act - 1].last_floor) if act >= 1 and act <= TIERS.size() else 0


static func by_number(number: int) -> Dictionary:
	var act: int = act_for(number)
	if act == 0:
		return {}
	var floor_data: Dictionary = FLOORS[number - 1].duplicate()
	var tier: Dictionary = TIERS[act - 1]
	floor_data.merge(state_at(number))
	floor_data["id"] = floor_data.floorId
	floor_data["tier_cn"] = tier.tier_cn
	floor_data["tier_en"] = tier.tier_en
	floor_data["target_minutes"] = tier.target_minutes
	floor_data["act"] = act
	return floor_data


## Older callers index these columns by zero-based storey.
static func strings_for(key: String) -> Array[String]:
	var values: Array[String] = []
	for floor_data: Dictionary in FLOORS:
		values.append(str(floor_data[key]))
	return values
