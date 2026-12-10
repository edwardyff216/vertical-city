class_name CardInstance
extends RefCounted
## 卡牌运行时实例（用于主牌组及战斗内抽牌堆/手牌/弃牌堆/消耗堆）。

static var _next_uid: int = 1

var uid: int = 0
## 若为战斗内克隆体，记录对应主牌组卡牌的 uid（用于仪式匕首、遗传算法、经验教训等写回主牌组）。
var master_uid: int = 0
var def_id: String = ""
var element_override: String = ""
var upgrade_level: int = 0
## 03 的生成敌技携带当时看见的招式和来源，相册更新不影响旧手牌。
var sample_snapshot: Dictionary = {}
## 敌技的回合折扣随实例跨牌堆保留，由 03 的回合开始钩子清零。
var sample_discount_turn: int = 0

## 临时费用覆写：STS.COST_UNCHANGED (-99) 表示无覆写。
var cost_override_turn: int = STS.COST_UNCHANGED
var cost_override_combat: int = STS.COST_UNCHANGED
var free_to_play_once: bool = false

## 持久成长数值（遗传算法格挡、仪式匕首伤害、灼热攻击扩展等）。
var misc_value: int = 0

## 战斗内临时词条标志。
var retain_this_turn: bool = false
var ethereal_this_turn: bool = false
var exhaust_this_turn: bool = false

## 瓶装标记："", "flame"（瓶装火焰）, "lightning"（瓶装闪电）, "tornado"（瓶装旋风）。
var bottled_type: String = ""

## 战斗内临时数值加成（不写入存档，用于暴走/爪击/玻璃刀/蒸汽护壁/风车打击等）。
var combat_damage_bonus: int = 0
var combat_block_bonus: int = 0
var combat_magic_bonus: int = 0
var times_played_this_combat: int = 0

var _def_cache: CardDef = null


func _init(p_def_id: String = "", p_upgrade_level: int = 0, p_uid: int = 0) -> void:
	def_id = p_def_id
	upgrade_level = maxi(0, p_upgrade_level)
	if p_uid > 0:
		uid = p_uid
		if p_uid >= _next_uid:
			_next_uid = p_uid + 1
	else:
		uid = generate_uid()
	master_uid = uid


static func generate_uid() -> int:
	var id_val: int = _next_uid
	_next_uid += 1
	return id_val


static func sync_next_uid(min_next: int) -> void:
	if min_next > _next_uid:
		_next_uid = min_next


func set_def_cache(def: CardDef) -> void:
	_def_cache = def


func get_def() -> CardDef:
	if _def_cache != null and _def_cache.id == def_id:
		return _def_cache
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree:
		var tree: SceneTree = loop as SceneTree
		if tree.root != null:
			var registry: Node = tree.root.get_node_or_null("DataRegistry")
			if registry != null and registry.has_method("get_card"):
				var res: Variant = registry.call("get_card", def_id)
				if res is CardDef:
					_def_cache = res as CardDef
					return _def_cache
	return null


func get_element() -> String:
	if not element_override.is_empty():
		return element_override
	var def: CardDef = get_def()
	return def.element if def != null else ""


func get_display_name() -> String:
	if not sample_snapshot.is_empty():
		return str(sample_snapshot.name_cn)
	var def: CardDef = get_def()
	var base_name: String = def.name_cn if def != null else def_id
	if upgrade_level <= 0:
		return base_name
	if def != null and def.multi_upgrade:
		return "%s+%d" % [base_name, upgrade_level]
	if upgrade_level == 1:
		return "%s+" % base_name
	return "%s+%d" % [base_name, upgrade_level]


func get_base_cost() -> int:
	var def: CardDef = get_def()
	if def == null:
		return 1
	return def.get_cost(upgrade_level)


func get_effective_cost() -> int:
	var base: int = get_base_cost()
	if base == STS.COST_UNPLAYABLE:
		return STS.COST_UNPLAYABLE
	if base == STS.COST_X:
		return STS.COST_X
	if free_to_play_once:
		return 0
	if cost_override_turn != STS.COST_UNCHANGED:
		base = cost_override_turn
	elif cost_override_combat != STS.COST_UNCHANGED:
		base = cost_override_combat
	return maxi(0, base - sample_discount_turn)


func is_upgraded() -> bool:
	return upgrade_level > 0


func can_upgrade() -> bool:
	var def: CardDef = get_def()
	if def == null:
		return false
	if def.has_tag("runner_generated"):
		return false
	if def.type == STS.CardType.STATUS or def.type == STS.CardType.CURSE:
		return false
	if def.multi_upgrade:
		return true
	return upgrade_level < 1


func upgrade(levels: int = 1) -> bool:
	if levels <= 0 or not can_upgrade():
		return false
	var def: CardDef = get_def()
	if def != null and def.multi_upgrade:
		upgrade_level += levels
	else:
		upgrade_level = 1
	return true


func is_exhaust() -> bool:
	if exhaust_this_turn:
		return true
	var def: CardDef = get_def()
	return def.is_exhaust(upgrade_level) if def != null else false


func is_ethereal() -> bool:
	if ethereal_this_turn:
		return true
	var def: CardDef = get_def()
	return def.is_ethereal(upgrade_level) if def != null else false


func is_innate() -> bool:
	if not bottled_type.is_empty():
		return true
	var def: CardDef = get_def()
	return def.is_innate(upgrade_level) if def != null else false


func is_retain() -> bool:
	if retain_this_turn:
		return true
	var def: CardDef = get_def()
	return def.is_retain(upgrade_level) if def != null else false


func is_unplayable() -> bool:
	var def: CardDef = get_def()
	if def == null:
		return false
	return def.unplayable or def.get_cost(upgrade_level) == STS.COST_UNPLAYABLE


func reset_turn_modifiers(preserve_free_until_played: bool = false) -> void:
	if not preserve_free_until_played:
		free_to_play_once = false
	cost_override_turn = STS.COST_UNCHANGED
	retain_this_turn = false
	ethereal_this_turn = false
	exhaust_this_turn = false


func duplicate_for_combat() -> CardInstance:
	var copy: CardInstance = CardInstance.new(def_id, upgrade_level)
	copy.master_uid = master_uid if master_uid > 0 else uid
	copy.misc_value = misc_value
	copy.element_override = element_override
	copy.bottled_type = bottled_type
	copy.cost_override_turn = STS.COST_UNCHANGED
	copy.cost_override_combat = STS.COST_UNCHANGED
	copy.free_to_play_once = false
	copy.retain_this_turn = false
	copy.ethereal_this_turn = false
	copy.exhaust_this_turn = false
	copy.combat_damage_bonus = 0
	copy.combat_block_bonus = 0
	copy.combat_magic_bonus = 0
	copy.times_played_this_combat = 0
	copy._def_cache = _def_cache
	copy.sample_snapshot = sample_snapshot.duplicate(true)
	if not sample_snapshot.is_empty():
		copy.master_uid = 0
	return copy


func duplicate_as_new() -> CardInstance:
	var copy: CardInstance = CardInstance.new(def_id, upgrade_level)
	copy.misc_value = misc_value
	copy.element_override = element_override
	copy.bottled_type = ""
	copy._def_cache = _def_cache
	copy.sample_snapshot = sample_snapshot.duplicate(true)
	if not sample_snapshot.is_empty():
		copy.master_uid = 0
	return copy


func to_dict() -> Dictionary:
	var saved: Dictionary = {
		"uid": uid,
		"def_id": def_id,
		"element_override": element_override,
		"upgrade_level": upgrade_level,
		"misc_value": misc_value,
		"bottled_type": bottled_type,
	}
	if not sample_snapshot.is_empty():
		saved.sample_snapshot = sample_snapshot.duplicate(true)
		saved.sample_discount_turn = sample_discount_turn
		saved.cost_override_turn = cost_override_turn
		saved.cost_override_combat = cost_override_combat
	return saved


static func from_dict(d: Dictionary) -> CardInstance:
	var loaded_uid: int = int(d.get("uid", 0))
	var inst: CardInstance = CardInstance.new(
		str(d.get("def_id", "")),
		int(d.get("upgrade_level", 0)),
		loaded_uid
	)
	inst.element_override = str(d.get("element_override", ""))
	inst.misc_value = int(d.get("misc_value", 0))
	inst.bottled_type = str(d.get("bottled_type", ""))
	if d.get("sample_snapshot") is Dictionary and not d.sample_snapshot.is_empty():
		inst.sample_snapshot = d.sample_snapshot.duplicate(true)
		inst.sample_snapshot.cost = int(inst.sample_snapshot.get("cost", 1))
		inst.sample_discount_turn = int(d.get("sample_discount_turn", 0))
		inst.cost_override_turn = int(d.get("cost_override_turn", STS.COST_UNCHANGED))
		inst.cost_override_combat = int(d.get("cost_override_combat", STS.COST_UNCHANGED))
		inst.master_uid = 0
	return inst
