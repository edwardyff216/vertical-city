extends "res://preview/isolated_run.gd"


func open_preview() -> void:
	open_f00(self)


static func open_f00(main: Control) -> void:
	# Enter through the real start screen and issue the kit before presenting the four offers.
	main.call("_embark", STS.CharacterClass.IRONCLAD, 0, "F00RADIO")
	main.get("screen").call("_choose_style", "combo")
