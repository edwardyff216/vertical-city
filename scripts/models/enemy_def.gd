class_name EnemyDef
extends RefCounted
## 敌人静态定义（对应 DataRegistry.enemies）。

var id: String = ""
var name_cn: String = ""
var name_en: String = ""
var act: int = 1
## 对应 STS.EnemyCategory（NORMAL / ELITE / BOSS / MINION）。
var category: int = STS.EnemyCategory.NORMAL

var hp_min: int = 20
var hp_max: int = 20
## 进阶血量区间：普通/爪牙对应 A7+，精英对应 A8+，Boss 对应 A9+；若为 0 则回退至 hp_min/hp_max。
var a7_hp_min: int = 0
var a7_hp_max: int = 0

## 开场自带能力列表，每项如 {"id": "ritual", "amount": 3, "a17_amount": 5}。
var starting_powers: Array[Dictionary] = []
## 招式字典：move_id -> Dictionary（含 type, name_cn, damage, a2_damage, hits, block, effects, a17_effects 等）。
var moves: Dictionary = {}
## AI 模式标识（如 "cycle", "weighted", "custom" 或具体怪物 AI ID）。
var ai_type: String = "custom"
var move_cycle: Array[String] = []
var phase_cycle: Array[String] = []
var charge_moves: Array[String] = []
var parry_moves: Array[String] = []
var has_parry_moves: bool = false

var sprite_id: String = ""
var scale: float = 1.0
var size: Vector2 = Vector2(180.0, 200.0)
var is_flying: bool = false
var offset_y: float = 0.0
var is_minion: bool = false


func get_hp_range(ascension: int) -> Vector2i:
	var use_asc: bool = STS.is_enemy_hp_buffed(category, ascension)
	if use_asc and a7_hp_min > 0:
		var hi: int = maxi(a7_hp_min, a7_hp_max)
		return Vector2i(a7_hp_min, hi)
	return Vector2i(hp_min, maxi(hp_min, hp_max))


func roll_max_hp(ascension: int, rng: SpireRng) -> int:
	var r: Vector2i = get_hp_range(ascension)
	if r.x == r.y or rng == null:
		return r.x
	return rng.randi_range(r.x, r.y)


func get_category_string() -> String:
	match category:
		STS.EnemyCategory.ELITE:
			return "elite"
		STS.EnemyCategory.BOSS:
			return "boss"
		STS.EnemyCategory.MINION:
			return "minion"
	return "normal"


static func parse_category(val: Variant) -> int:
	if val is int or val is float:
		return int(val)
	if val is String:
		match (val as String).to_lower():
			"elite":
				return STS.EnemyCategory.ELITE
			"boss":
				return STS.EnemyCategory.BOSS
			"minion":
				return STS.EnemyCategory.MINION
			_:
				return STS.EnemyCategory.NORMAL
	return STS.EnemyCategory.NORMAL


static func from_dict(d: Dictionary) -> EnemyDef:
	var e: EnemyDef = EnemyDef.new()
	e.id = str(d.get("id", ""))
	e.name_cn = str(d.get("name_cn", e.id))
	e.name_en = str(d.get("name_en", ""))
	e.act = int(d.get("act", 1))
	e.category = parse_category(d.get("category", STS.EnemyCategory.NORMAL))
	e.hp_min = int(d.get("hp_min", 20))
	e.hp_max = int(d.get("hp_max", e.hp_min))
	# 兼容别名 a8_hp_min / a9_hp_min
	var asc_min: int = int(d.get("a7_hp_min", d.get("a8_hp_min", d.get("a9_hp_min", 0))))
	var asc_max: int = int(d.get("a7_hp_max", d.get("a8_hp_max", d.get("a9_hp_max", asc_min))))
	e.a7_hp_min = asc_min
	e.a7_hp_max = asc_max

	var raw_powers: Variant = d.get("starting_powers", [])
	if raw_powers is Array:
		for item: Variant in raw_powers as Array:
			if item is Dictionary:
				e.starting_powers.append((item as Dictionary).duplicate(true))

	var raw_moves: Variant = d.get("moves", {})
	if raw_moves is Dictionary:
		e.moves = (raw_moves as Dictionary).duplicate(true)

	e.ai_type = str(d.get("ai_type", e.id))
	e.move_cycle.assign(d.get("move_cycle", []))
	e.phase_cycle.assign(d.get("phase_cycle", []))
	e.charge_moves.assign(d.get("charge_moves", []))
	e.parry_moves.assign(d.get("parry_moves", []))
	e.has_parry_moves = d.has("parry_moves")
	e.sprite_id = str(d.get("sprite_id", e.id))
	e.scale = float(d.get("scale", 1.0))

	var raw_size: Variant = d.get("size", null)
	if raw_size is Vector2:
		e.size = raw_size as Vector2
	elif raw_size is Array:
		var sa: Array = raw_size as Array
		if sa.size() >= 2:
			e.size = Vector2(float(sa[0]), float(sa[1]))
	e.is_flying = bool(d.get("is_flying", false))
	e.offset_y = float(d.get("offset_y", 0.0))
	e.is_minion = bool(d.get("is_minion", e.category == STS.EnemyCategory.MINION))
	return e
