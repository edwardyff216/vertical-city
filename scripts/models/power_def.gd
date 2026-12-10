class_name PowerDef
extends RefCounted
## 能力 / 状态效果（Buff / Debuff）静态定义（对应 DataRegistry.powers）。

var id: String = ""
var name_cn: String = ""
var name_en: String = ""
var type: int = STS.PowerType.BUFF
var stackable: bool = true
var can_go_negative: bool = false
var is_turn_based: bool = false
## 若为 true，且在敌方回合开始前由玩家刚刚施加，首次衰减跳过（原版易伤/虚弱/脆弱规则）。
var just_applied_skip_decay: bool = false
var remove_at_zero: bool = true
## 支持 {amount} 与 {abs_amount} 占位符。
var description_cn: String = ""
var icon_id: String = ""
var badge_color: Color = Color(0.28, 0.68, 0.90, 1.0)
## 结算优先级（数字越小越先触发，默认 5，符合原版 AbstractPower.priority）。
var priority: int = 5


func get_formatted_description(amount: int) -> String:
	var text: String = description_cn
	text = text.replace("{amount}", str(amount))
	text = text.replace("{abs_amount}", str(absi(amount)))
	return text


static func from_dict(d: Dictionary) -> PowerDef:
	var p: PowerDef = PowerDef.new()
	p.id = str(d.get("id", ""))
	p.name_cn = str(d.get("name_cn", p.id))
	p.name_en = str(d.get("name_en", ""))
	p.type = int(d.get("type", STS.PowerType.BUFF))
	p.stackable = bool(d.get("stackable", true))
	p.can_go_negative = bool(d.get("can_go_negative", false))
	p.is_turn_based = bool(d.get("is_turn_based", false))
	p.just_applied_skip_decay = bool(d.get("just_applied_skip_decay", false))
	p.remove_at_zero = bool(d.get("remove_at_zero", true))
	p.description_cn = str(d.get("description_cn", ""))
	p.icon_id = str(d.get("icon_id", p.id))
	var default_col: Color = (
		Color(0.28, 0.68, 0.90, 1.0)
		if p.type == STS.PowerType.BUFF
		else Color(0.84, 0.28, 0.30, 1.0)
	)
	var raw_col: Variant = d.get("badge_color", null)
	if raw_col is Color:
		p.badge_color = raw_col as Color
	elif raw_col is String:
		p.badge_color = Color.from_string(raw_col as String, default_col)
	else:
		p.badge_color = default_col
	p.priority = int(d.get("priority", 5))
	return p
