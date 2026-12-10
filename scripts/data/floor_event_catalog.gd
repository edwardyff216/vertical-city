extends RefCounted
## 楼层题材、动作和结果由各层作者逐项填写；机制提示与结算在这里配对。
const Floors = preload("res://scripts/data/tower_floors.gd")
const BOOKS := [
	preload("res://scripts/data/floor_events/f01.gd"), preload("res://scripts/data/floor_events/f02.gd"),
	preload("res://scripts/data/floor_events/f03.gd"), preload("res://scripts/data/floor_events/f04.gd"),
	preload("res://scripts/data/floor_events/f05.gd"), preload("res://scripts/data/floor_events/f06.gd"),
	preload("res://scripts/data/floor_events/f07.gd"), preload("res://scripts/data/floor_events/f08.gd"),
	preload("res://scripts/data/floor_events/f09.gd"), preload("res://scripts/data/floor_events/f10.gd"),
	preload("res://scripts/data/floor_events/f11.gd"), preload("res://scripts/data/floor_events/f12.gd"),
]
const RULES := {
	"pay": {"sublabel_cn":"获得 20 CR", "effects":[{"op":"event_gain_gold", "amount":20}]},
	"rest": {"sublabel_cn":"回复 6 HP", "effects":[{"op":"event_heal", "amount":6}]},
	"capacity": {"sublabel_cn":"最大生命 +2", "effects":[{"op":"event_increase_max_hp", "amount":2, "also_heal":false}]},
	"tune": {"sublabel_cn":"随机升级 1 张牌", "condition":{"has_upgradeable":true}, "effects":[{"op":"event_upgrade_random"}]},
	"service": {"sublabel_cn":"支付 12 CR / 回复 14 HP", "effects":[{"op":"event_lose_gold", "amount":12}, {"op":"event_heal", "amount":14}]},
	"refit": {"sublabel_cn":"支付 22 CR / 选择升级 1 张牌", "condition":{"has_upgradeable":true}, "effects":[{"op":"event_lose_gold", "amount":22}, {"op":"event_upgrade_card_choose"}]},
	"erase": {"sublabel_cn":"支付 30 CR / 选择移除 1 张牌", "condition":{"has_removable":true}, "effects":[{"op":"event_lose_gold", "amount":30}, {"op":"event_remove_card_choose"}]},
	"salvage": {"sublabel_cn":"失去 {hp} HP / 获得 38 CR", "effects":[{"op":"event_lose_hp", "amount":4}, {"op":"event_gain_gold", "amount":38}]},
	"requisition": {"sublabel_cn":"获得 65 CR / 加入思想钢印「欠薪怠工」", "effects":[{"op":"event_gain_gold", "amount":65}, {"op":"event_add_curse", "card_id":"normality"}]},
	"exchange": {"sublabel_cn":"选择 1 张可移除的牌，随机变换", "condition":{"has_removable":true}, "effects":[{"op":"event_transform_card_choose"}]},
	"copy": {"sublabel_cn":"支付 25 CR / 选择复制 1 张牌", "condition":{"has_card":true}, "effects":[{"op":"event_lose_gold", "amount":25}, {"op":"event_duplicate_card_choose"}]},
	"tool": {"sublabel_cn":"失去 {hp} HP / 获得 1 件随机遗物", "effects":[{"op":"event_lose_hp", "amount":6}, {"op":"event_add_random_relic"}]},
}


static func story_ids(number: int) -> Array[String]:
	var ids: Array[String] = []
	var original: String = Floors.FLOORS[number - 1].get("story_event_id", "")
	if not original.is_empty():
		ids.append(original)
	for story: Dictionary in BOOKS[number - 1].STORIES:
		ids.append(story.id)
	return ids


static func register(registry: Node) -> void:
	for index: int in BOOKS.size():
		for story: Dictionary in BOOKS[index].STORIES:
			registry.register_event(_event(index + 1, story))


static func _event(number: int, story: Dictionary) -> Dictionary:
	var options: Array[Dictionary] = []
	var pages := {}
	var leave := {"label_cn":"离开", "sublabel_cn":"继续探索", "next_page":"leave", "effects":[]}
	for choice: Array in story.choices:
		var option: Dictionary = RULES[choice[1]].duplicate(true)
		var page := "result_%d" % (options.size() + 1)
		option["label_cn"] = choice[0]
		option["next_page"] = page
		options.append(option)
		pages[page] = {"text_cn": choice[2], "options":[leave]}
	options.append({"label_cn":"不作干预，继续走。", "sublabel_cn":"离开", "next_page":"leave", "effects":[]})
	if story.has("followup"):
		var followup: Dictionary = story.followup
		options.append({"label_cn": followup.label, "sublabel_cn": followup.outcomeTag, "effects": [],
			"next_page": "carbon_copy", "requiresFlags": followup.requiresFlags, "storyFlags": followup.storyFlags})
		pages["carbon_copy"] = {"text_cn": followup.text, "options": [leave]}
	pages["intro"] = {"text_cn":story.text, "voices":[{"speakerTag":story.speaker, "text_cn":story.aside}], "options":options}
	return {"id":story.id, "name_cn":story.title, "story_floor":number, "acts":[Floors.act_for(number)],
		"description_cn":story.text, "pages":pages}
