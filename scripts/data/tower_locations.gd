extends RefCounted

const LANDING := "f01_landing"
const PATROL := "f01_patrol"
const TOOLS := "f01_tool_bay"
const GATE := "f01_inner_gate"
const REGIONS := {1: [LANDING, TOOLS, PATROL, GATE]}
const PLACES := {
	LANDING: {"name": "泵站值班台", "position": Vector2(0.21, 0.59), "icon": "rest",
		"detail": "交接班和问路", "prompt": "交班铃刚响过。值班员在合册，巡管工还没收走手套。",
		"actors": ["shift_keeper", "line_hand"]},
	TOOLS: {"name": "工具间", "position": Vector2(0.38, 0.29), "icon": "shop",
		"detail": "询问检修规程", "prompt": "量规和扳手按号码挂在墙上。最末一格还是空的。",
		"actors": ["tool_keeper"], "transit": "f01_tool_cart"},
	PATROL: {"name": "回油巡检口", "position": Vector2(0.67, 0.56), "icon": "monster",
		"detail": "巡检机在黄线后执勤", "prompt": "黄线止在闸口。巡检机合拢挡板，转过镜头。",
		"actors": ["pump_sentinel"], "enter_room": true},
	GATE: {"name": "泵站内通道", "position": Vector2(0.84, 0.28), "icon": "boss",
		"detail": "前往泵站深处", "locked": "巡检口放行后开放",
		"prompt": "通往泵站深处的通道只够一个人通过。",
		"actors": ["gate_keeper"], "requires": PATROL},
}
const TRANSIT_EVENTS := {
	"f01_tool_cart": {"title": "岔道上的工具车", "speaker": "巡管工",
		"line": "一辆工具车横过岔道。巡管工抬手示意你停下，等最后一只车轮过了钢缝才放下手。"},
}
const ACTORS := {
	"shift_keeper": {"name": "值班员", "role": "clerk", "tint": Color("c19967"),
		"dialogue": "沿黄色管线走，你会看见巡检口。回油巡检机认规程，你可以先和它说两句。",
		"revisit": "巡检口在黄线那头。工具间和这里都可以回来。"},
	"line_hand": {"name": "巡管工", "role": "worker", "tint": Color("839996"),
		"dialogue": "鞋底沾了油，过坡道前先在踏板上蹭两下。", "revisit": "下班前我还得再走一遍管沟。"},
	"tool_keeper": {"name": "工具保管员", "role": "worker", "tint": Color("a96d4d"),
		"dialogue": "先看回油表，再验轴封。检修单就这两句。", "revisit": "量规借出去了。这里随时能回来。"},
	"pump_sentinel": {"name": "回油巡检机", "role": "patrol",
		"dialogue": "停在黄线外。报出这条回油管的检修规程。", "action": "combat"},
	"gate_keeper": {"name": "通道值守员", "role": "worker", "tint": Color("797c91"),
		"dialogue": "你可以从这里继续往里走。随时能退回泵站外区。", "action": "inside"},
}


static func active_floor(run: RunState) -> bool:
	return run.is_tower_campaign() and run.tower_floor == 1 and run.is_room_grid()


static func uses_region(run: RunState) -> bool:
	return run != null and not run.travel.is_empty() and REGIONS.has(run.get_story_floor())


static func destinations(run: RunState) -> Array:
	return REGIONS.get(run.tower_floor, [])


static func can_travel(run: RunState, id: String) -> bool:
	if not uses_region(run) or not destinations(run).has(id):
		return false
	var prerequisite: String = str(PLACES[id].get("requires", ""))
	if prerequisite.is_empty():
		return true
	var record: Dictionary = run.locations.get(prerequisite, {})
	return run.room_completed and str(record.get("outcome", "")) in ["physical", "negotiation", "mixed", "escaped"]


static func transit_event(run: RunState, id: String) -> String:
	var incident: String = str(PLACES[id].get("transit", ""))
	var handled: Dictionary = run.travel.get("handled_transits", {})
	return incident if TRANSIT_EVENTS.has(incident) and not handled.has(incident) else ""


static func patrol_marker(run: RunState, room: MapNodeData, frontier: bool) -> bool:
	if room == null or not active_floor(run):
		return false
	var record: Dictionary = run.locations.get(PATROL, {})
	if record.has("x"):
		return room.get_pos() == Vector2i(int(record.x), int(record.y))
	return frontier and run.monster_fights_in_act == 0 and room.room_type == STS.RoomType.MONSTER


static func outcome_text(outcome: String) -> String:
	match outcome:
		"physical": return "巡检机已损坏。挡板歪在黄线旁，通道可通行。"
		"negotiation": return "巡检机认出了你，照登记的规程抬起挡板。"
		"mixed": return "巡检机退到黄线内，让出通道。它换上了带划痕的备用挡板。"
		"escaped": return "巡检机仍在闸口。你绕过了这段管线。"
		_: return ""
