class_name OrbBar
extends Control

var _state: CombatState
var _manager := OrbManager.new()


func update_state(state: CombatState) -> void:
	_state = state
	visible = state.player.orb_slots > 0
	var lines := PackedStringArray()
	for orb: Dictionary in state.player.orbs:
		lines.append("%s　被动 %d　激发 %d" % [STS.get_orb_name_cn(int(orb.type)),
			_manager.get_orb_passive_value(orb, state), _manager.get_orb_evoke_value(orb, state)])
	tooltip_text = "\n".join(lines)
	queue_redraw()


func _draw() -> void:
	if _state == null:
		return
	var slots: int = _state.player.orb_slots
	var step: float = minf(56.0, size.x / maxi(1, slots))
	for i: int in range(slots):
		var pos := Vector2(size.x * 0.5 + ((slots - 1) * 0.5 - i) * step, 29)
		draw_circle(pos, step * 0.38, Color(0.05, 0.08, 0.13, 0.68))
		draw_arc(pos, step * 0.39, 0, TAU, 36, ThemeFactory.BORDER_IRON, 2, true)
		if i < _state.player.orbs.size():
			var orb: Dictionary = _state.player.orbs[i]
			var key: String = STS.OrbType.keys()[int(orb.type)].to_lower()
			IconDrawer.draw_orb_icon(self, pos, step * 0.82, key)
			draw_string(ThemeFactory.get_cn_font(true), pos + Vector2(-24, 38), str(_manager.get_orb_evoke_value(orb, _state)), HORIZONTAL_ALIGNMENT_CENTER, 48, 17)
