class_name RunRngSuite
extends RefCounted
## 1:1 杀戮尖塔独立随机流集合，保证地图、卡牌、怪物、事件、遗物、药水、商店、宝箱、涅奥、洗牌、AI 等互不干扰。

const STREAM_NAMES: PackedStringArray = [
	"map",
	"card",
	"monster",
	"event",
	"relic",
	"potion",
	"merchant",
	"treasure",
	"neow",
	"shuffle",
	"ai",
	"misc",
	"card_random",
]

var seed_str: String = ""
var base_seed: int = 0

var map: SpireRng
var card: SpireRng
var monster: SpireRng
var event: SpireRng
var relic: SpireRng
var potion: SpireRng
var merchant: SpireRng
var treasure: SpireRng
var neow: SpireRng
var shuffle: SpireRng
var ai: SpireRng
var misc: SpireRng
var card_random: SpireRng


func _init(initial_seed_str: String = "") -> void:
	init_from_seed(initial_seed_str)


func init_from_seed(raw_seed: String) -> void:
	var trimmed: String = raw_seed.strip_edges()
	if trimmed.is_empty():
		seed_str = SpireRng.generate_seed_string()
	else:
		var normalized: String = SpireRng.normalize_seed_string(trimmed)
		seed_str = normalized if not normalized.is_empty() else trimmed
	base_seed = SpireRng.seed_string_to_int(seed_str)

	map = SpireRng.new(SpireRng.derive_seed(base_seed, "map"))
	card = SpireRng.new(SpireRng.derive_seed(base_seed, "card"))
	monster = SpireRng.new(SpireRng.derive_seed(base_seed, "monster"))
	event = SpireRng.new(SpireRng.derive_seed(base_seed, "event"))
	relic = SpireRng.new(SpireRng.derive_seed(base_seed, "relic"))
	potion = SpireRng.new(SpireRng.derive_seed(base_seed, "potion"))
	merchant = SpireRng.new(SpireRng.derive_seed(base_seed, "merchant"))
	treasure = SpireRng.new(SpireRng.derive_seed(base_seed, "treasure"))
	neow = SpireRng.new(SpireRng.derive_seed(base_seed, "neow"))
	shuffle = SpireRng.new(SpireRng.derive_seed(base_seed, "shuffle"))
	ai = SpireRng.new(SpireRng.derive_seed(base_seed, "ai"))
	misc = SpireRng.new(SpireRng.derive_seed(base_seed, "misc"))
	card_random = SpireRng.new(SpireRng.derive_seed(base_seed, "card_random"))


## 进入新楼层时重置每层独立的战斗随机流（1:1 复刻原版同层读档确定性）。
func reseed_floor_streams(floor_num: int) -> void:
	var suffix: String = "_f%d" % floor_num
	shuffle = SpireRng.new(SpireRng.derive_seed(base_seed, "shuffle" + suffix))
	ai = SpireRng.new(SpireRng.derive_seed(base_seed, "ai" + suffix))
	card_random = SpireRng.new(SpireRng.derive_seed(base_seed, "card_random" + suffix))
	misc = SpireRng.new(SpireRng.derive_seed(base_seed, "misc" + suffix))


## 进入新幕时派生该幕专属地图随机流（保留原流也可直接调用 map）。
func reseed_map_for_act(act: int) -> void:
	var act_offset: int = act * 200
	map = SpireRng.new(SpireRng.derive_seed(base_seed, "map_act_%d" % act_offset))


func get_stream(stream_name: String) -> SpireRng:
	match stream_name:
		"map":
			return map
		"card":
			return card
		"monster":
			return monster
		"event":
			return event
		"relic":
			return relic
		"potion":
			return potion
		"merchant":
			return merchant
		"treasure":
			return treasure
		"neow":
			return neow
		"shuffle":
			return shuffle
		"ai":
			return ai
		"misc":
			return misc
		"card_random":
			return card_random
	return misc


func to_dict() -> Dictionary:
	return {
		"seed_str": seed_str,
		"base_seed": base_seed,
		"map": map.to_dict(),
		"card": card.to_dict(),
		"monster": monster.to_dict(),
		"event": event.to_dict(),
		"relic": relic.to_dict(),
		"potion": potion.to_dict(),
		"merchant": merchant.to_dict(),
		"treasure": treasure.to_dict(),
		"neow": neow.to_dict(),
		"shuffle": shuffle.to_dict(),
		"ai": ai.to_dict(),
		"misc": misc.to_dict(),
		"card_random": card_random.to_dict(),
	}


static func from_dict(d: Dictionary) -> RunRngSuite:
	var s_str: String = str(d.get("seed_str", ""))
	var suite: RunRngSuite = RunRngSuite.new(s_str)
	if d.has("base_seed"):
		suite.base_seed = int(d.get("base_seed", suite.base_seed))
	suite.map = _load_stream(d, "map", suite.map)
	suite.card = _load_stream(d, "card", suite.card)
	suite.monster = _load_stream(d, "monster", suite.monster)
	suite.event = _load_stream(d, "event", suite.event)
	suite.relic = _load_stream(d, "relic", suite.relic)
	suite.potion = _load_stream(d, "potion", suite.potion)
	suite.merchant = _load_stream(d, "merchant", suite.merchant)
	suite.treasure = _load_stream(d, "treasure", suite.treasure)
	suite.neow = _load_stream(d, "neow", suite.neow)
	suite.shuffle = _load_stream(d, "shuffle", suite.shuffle)
	suite.ai = _load_stream(d, "ai", suite.ai)
	suite.misc = _load_stream(d, "misc", suite.misc)
	suite.card_random = _load_stream(d, "card_random", suite.card_random)
	return suite


static func _load_stream(d: Dictionary, key: String, fallback: SpireRng) -> SpireRng:
	var raw: Variant = d.get(key, null)
	if raw is Dictionary:
		return SpireRng.from_dict(raw as Dictionary)
	return fallback
