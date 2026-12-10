extends RefCounted
## Translation between ordered backend dialogue and the room engine's saved page IDs.

const Speakers = preload("res://scripts/models/narrative_speaker.gd")
const CHOICE_FIELDS := {
	"label": "label_cn", "outcomeTag": "sublabel_cn", "nextPage": "next_page",
	"a15OutcomeTag": "a15_sublabel_cn", "disabledText": "disabled_reason_cn",
	"effects": "effects", "condition": "condition", "requiresFlags": "requiresFlags",
	"storyFlags": "storyFlags",
}


static func import_page(page: Dictionary) -> Dictionary:
	if not (page.get("lines") is Array and page.get("choices") is Array):
		return {}
	var voices: Array[Dictionary] = []
	for line: Variant in page.lines:
		if not (line is Dictionary and Speakers.Tag.has(line.get("speakerTag")) and line.get("text") is String):
			return {}
		voices.append({"speakerTag": line.speakerTag, "text_cn": line.text})
	var options: Array[Dictionary] = []
	for choice: Variant in page.choices:
		if not (choice is Dictionary and choice.get("label") is String and choice.get("outcomeTag") is String and choice.get("effects") is Array):
			return {}
		for effect: Variant in choice.effects:
			if not (effect is Dictionary and effect.get("op") is String):
				return {}
		var option := {}
		for key: String in CHOICE_FIELDS:
			if choice.has(key):
				option[CHOICE_FIELDS[key]] = choice[key]
		options.append(option)
	var narration := ""
	if not voices.is_empty() and voices[0].speakerTag == "NARRATOR":
		narration = voices.pop_front().text_cn
	return {"text_cn": narration, "voices": voices, "options": options}


static func export_page(page: Dictionary) -> Dictionary:
	var lines: Array[Dictionary] = []
	if not str(page.get("text_cn", "")).is_empty():
		lines.append({"speakerTag": "NARRATOR", "text": page.text_cn})
	for line: Dictionary in page.get("voices", []):
		lines.append({"speakerTag": line.speakerTag, "text": line.text_cn})
	var choices: Array[Dictionary] = []
	for option: Dictionary in page.get("options", []):
		var choice := {"outcomeTag": "", "effects": []}
		for key: String in CHOICE_FIELDS:
			if option.has(CHOICE_FIELDS[key]):
				choice[key] = option[CHOICE_FIELDS[key]]
		choices.append(choice)
	return {"lines": lines, "choices": choices}
