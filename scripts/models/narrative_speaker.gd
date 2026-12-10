extends RefCounted
## The serialized speakerTag is the uppercase enum name, never its ordinal.
enum Tag { NARRATOR, HEAD, EYE, EAR, NOSE, MOUTH, TONGUE, HAND, FOOT, SISYPHUS }

const NAMES: Dictionary[String, String] = {
	"NARRATOR": "叙述", "HEAD": "首", "EYE": "目", "EAR": "耳", "NOSE": "鼻",
	"MOUTH": "口", "TONGUE": "舌", "HAND": "手", "FOOT": "足", "SISYPHUS": "通讯杂音 · 西西弗斯",
}

const COLORS: Dictionary[String, Color] = {
	"NARRATOR": Color("#E2E4E8"), "HEAD": Color("#D7C5FF"), "EYE": Color("#86C7F4"),
	"EAR": Color("#9DBEBE"), "NOSE": Color("#E99A6F"), "MOUTH": Color("#DF828B"),
	"TONGUE": Color("#E5BE72"), "HAND": Color("#F4DC57"), "FOOT": Color("#E1E7ED"),
	"SISYPHUS": Color("#D2FF3C"),
}
