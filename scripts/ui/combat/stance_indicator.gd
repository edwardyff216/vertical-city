class_name StanceIndicator
extends Label


func update_player(player: PlayerCombatant) -> void:
	visible = player.character_class == STS.CharacterClass.WATCHER or player.stance != STS.StanceType.NONE or player.mantra > 0
	text = "%s　·　授权码 %d/10" % [STS.get_stance_name_cn(player.stance), player.mantra]
	var accents: Array[Color] = [ThemeFactory.TEXT_MUTED, ThemeFactory.TEXT_BLUE, ThemeFactory.TEXT_RED, ThemeFactory.TEXT_GOLD]
	add_theme_color_override("font_color", accents[player.stance])
	add_theme_font_override("font", ThemeFactory.get_cn_font(true))
	add_theme_font_size_override("font_size", 21)
	add_theme_constant_override("outline_size", 4)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
