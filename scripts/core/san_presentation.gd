extends RefCounted
## First-pass perception rules. These strings are display text, never IDs.

const INITIAL := {STS.CharacterClass.IRONCLAD: 0, STS.CharacterClass.DEFECT: 40, STS.CharacterClass.SILENT: 100}
const OUTCOME_CHANGE := {"physical": 4, "negotiation": -5, "mixed": -2}
const PATROL_VIEW := [
	{"name": "回油巡检机", "line": "镜头停在你面前，等你回答。"},
	{"name": "回油巡检机 · 重影", "line": "你看到挡板颤了一下，听见两次落闩。"},
	{"name": "三重挡板", "line": "三层挡板重叠在一起。每一层都像在等你先开口。"},
]


static func initial_for(character: int) -> int:
	return int(INITIAL.get(character, 0))


static func tint(san: int) -> Color:
	return Color("a5d5c3").lerp(Color("f2a1bd"), float(san) / 100.0)


static func patrol_view(san: int) -> Dictionary:
	return PATROL_VIEW[2 if san >= 70 else (1 if san >= 30 else 0)]
