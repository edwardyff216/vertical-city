class_name EventDef
extends RefCounted
## 随机事件 / 神龛静态定义（对应 DataRegistry.events）。

const Contract = preload("res://scripts/models/event_text_contract.gd")

var floor_pool: Array[String] = []
var requires_flags: Array[String] = []
var id: String = ""
var name_cn: String = ""
var name_en: String = ""
## 可出现的幕数列表（空数组表示任意幕，如通用神龛）。
var acts: PackedInt32Array = PackedInt32Array()
var is_shrine: bool = false
## 世界观楼层 F01–F12；0 表示不限制。横向经过的房间仍属同一楼层。
var story_floor: int = 0
var min_floor: int = 0
var max_floor: int = 99
var required_gold: int = 0
## 出现所需的最低当前血量比例（0.0 ~ 1.0）。
var required_hp_pct: float = 0.0
## 出现所需的最高当前血量比例（0.0 ~ 1.0，默认 1.0 不限）。
var max_hp_pct: float = 1.0
var required_relic: String = ""
var forbidden_relic: String = ""
var one_time_only: bool = true

var description_cn: String = ""
var art_id: String = ""
var start_page: String = "intro"
## 多页交互定义：page_id -> {text_cn, options, voices?, notice_cn?}。
## text_cn 是叙述；voices 按打断顺序排列，每项为 {speakerTag, text_cn}。
## speakerTag 为 narrative_speaker.gd 中 Tag 的大写名称（存储字符串，见 NARRATIVE_SYSTEM.md）。
## 每个 option 支持：label_cn, sublabel_cn, condition (Dictionary), disabled_reason_cn,
## effects (Array[Dictionary]), next_page (String, 空或 "leave" 表示离开事件)。
var pages: Dictionary = {}


func can_appear(
	act: int,
	floor_num: int,
	gold: int,
	hp_pct: float,
	relics: Array[String],
	seen_events: Array[String],
	current_story_floor: int = 0
) -> bool:
	if one_time_only and seen_events.has(id):
		return false
	if not acts.is_empty() and not acts.has(act):
		return false
	if not floor_pool.is_empty() and not floor_pool.has("F%02d" % current_story_floor):
		return false
	if floor_num < min_floor or floor_num > max_floor:
		return false
	if gold < required_gold:
		return false
	if hp_pct < required_hp_pct or hp_pct > max_hp_pct:
		return false
	if not required_relic.is_empty() and not relics.has(required_relic):
		return false
	if not forbidden_relic.is_empty() and relics.has(forbidden_relic):
		return false
	return true


func on_floor(number: int) -> bool:
	return floor_pool.has("F%02d" % number)


func to_text_contract() -> Dictionary:
	var data := Contract.export_page(pages[start_page])
	data.merge({"eventId": id, "floorPool": floor_pool.duplicate(), "title": name_cn, "startPage": start_page})
	if not requires_flags.is_empty():
		data["requiresFlags"] = requires_flags.duplicate()
	var branches := {}
	for key: String in pages:
		if key != start_page:
			branches[key] = Contract.export_page(pages[key])
	if not branches.is_empty():
		data["pages"] = branches
	return data.duplicate(true)


static func from_contract(data: Dictionary) -> EventDef:
	var ev := EventDef.new()
	if not (data.get("eventId") is String and data.get("title") is String and data.get("floorPool") is Array):
		return null
	ev.id = data.eventId
	ev.name_cn = data.title
	ev.art_id = ev.id
	for item: Variant in data.floorPool:
		if not (item is String and item.length() == 3 and item == "F%02d" % int(item.substr(1)) and int(item.substr(1)) in range(1, 13)):
			return null
		ev.floor_pool.append(item)
	if ev.floor_pool.size() == 1:
		ev.story_floor = int(ev.floor_pool[0].substr(1))
	ev.requires_flags.assign(data.get("requiresFlags", []))
	ev.start_page = str(data.get("startPage", "intro"))
	var source: Dictionary = data.get("pages", {}).duplicate()
	if ev.start_page in source or ev.start_page == "leave":
		return null
	source[ev.start_page] = data
	for key: String in source:
		var page := Contract.import_page(source[key])
		if page.is_empty():
			return null
		ev.pages[key] = page
	for page: Dictionary in ev.pages.values():
		for option: Dictionary in page.options:
			var next: String = option.get("next_page", "leave")
			if next not in ["", "leave"] and not ev.pages.has(next):
				return null
	for line: Dictionary in data.lines:
		if line.speakerTag == "NARRATOR":
			ev.description_cn = line.text
			break
	return ev


static func from_dict(d: Dictionary) -> EventDef:
	if d.has("eventId"):
		return from_contract(d)
	var ev: EventDef = EventDef.new()
	ev.id = str(d.get("id", ""))
	ev.name_cn = str(d.get("name_cn", ev.id))
	ev.name_en = str(d.get("name_en", ""))

	var raw_acts: Variant = d.get("acts", PackedInt32Array())
	if raw_acts is PackedInt32Array:
		ev.acts = (raw_acts as PackedInt32Array).duplicate()
	elif raw_acts is Array:
		var arr: PackedInt32Array = PackedInt32Array()
		for a: Variant in raw_acts as Array:
			arr.append(int(a))
		ev.acts = arr

	ev.is_shrine = bool(d.get("is_shrine", false))
	ev.story_floor = int(d.get("story_floor", 0))
	if ev.story_floor > 0:
		ev.floor_pool.append("F%02d" % ev.story_floor)
	ev.requires_flags.assign(d.get("requiresFlags", []))
	ev.min_floor = int(d.get("min_floor", 0))
	ev.max_floor = int(d.get("max_floor", 99))
	ev.required_gold = int(d.get("required_gold", 0))
	ev.required_hp_pct = float(d.get("required_hp_pct", 0.0))
	ev.max_hp_pct = float(d.get("max_hp_pct", 1.0))
	ev.required_relic = str(d.get("required_relic", ""))
	ev.forbidden_relic = str(d.get("forbidden_relic", ""))
	ev.one_time_only = bool(d.get("one_time_only", true))
	ev.description_cn = str(d.get("description_cn", ""))
	ev.art_id = str(d.get("art_id", ev.id))
	ev.start_page = str(d.get("start_page", "intro"))

	var raw_pages: Variant = d.get("pages", {})
	if raw_pages is Dictionary:
		ev.pages = (raw_pages as Dictionary).duplicate(true)
	return ev
