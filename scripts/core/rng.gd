class_name SpireRng
extends RefCounted
## 确定性可序列化伪随机数生成器（基于 sfc32，全 32 位无符号安全运算，JSON 零精度损失）。

const MASK32: int = 0xFFFFFFFF
const MASK52: int = 0xFFFFFFFFFFFFF
const SEED_ALPHABET: String = "0123456789ABCDEFGHIJKLMNPQRSTUVWXYZ"
const DEFAULT_SEED_LENGTH: int = 10

var seed_value: int = 0
var counter: int = 0

var _a: int = 0
var _b: int = 0
var _c: int = 0
var _d: int = 1


func _init(initial_seed: int = 0) -> void:
	reseed(initial_seed)


func reseed(new_seed: int) -> void:
	seed_value = new_seed & MASK52
	counter = 0
	var lo: int = seed_value & MASK32
	var hi: int = (seed_value >> 32) & MASK32
	_a = (lo ^ 0x9E3779B9) & MASK32
	_b = (hi ^ 0x85EBCA6B) & MASK32
	_c = ((lo ^ hi) ^ 0xC2B2AE35) & MASK32
	_d = 1
	for _i: int in range(16):
		_step_raw()


func _step_raw() -> int:
	var t: int = (_a + _b + _d) & MASK32
	_d = (_d + 1) & MASK32
	_a = (_b ^ (_b >> 9)) & MASK32
	_b = (_c + ((_c << 3) & MASK32)) & MASK32
	_c = (((_c << 21) & MASK32) | (_c >> 11)) & MASK32
	_c = (_c + t) & MASK32
	return t


func next_u32() -> int:
	counter += 1
	return _step_raw()


func randi() -> int:
	return next_u32() & 0x7FFFFFFF


func randi_range(from_val: int, to_val: int) -> int:
	if from_val == to_val:
		return from_val
	var lo: int = mini(from_val, to_val)
	var hi: int = maxi(from_val, to_val)
	var span: int = hi - lo + 1
	if span <= 1:
		return lo
	if span <= 0x100000000:
		var limit: int = 0x100000000 - (0x100000000 % span)
		var r: int = next_u32()
		var guard: int = 0
		while r >= limit and guard < 16:
			r = next_u32()
			guard += 1
		return lo + (r % span)
	return lo + int(floor(self.randf() * float(span)))


func randf() -> float:
	# [0.0, 1.0)
	return float(next_u32()) / 4294967296.0


func randf_range(from_val: float, to_val: float) -> float:
	return from_val + (to_val - from_val) * self.randf()


func chance(probability: float) -> bool:
	if probability <= 0.0:
		return false
	if probability >= 1.0:
		return true
	return self.randf() < probability


func chance_percent(percent: float) -> bool:
	return chance(percent / 100.0)


func pick(arr: Array) -> Variant:
	if arr.is_empty():
		return null
	var idx: int = self.randi_range(0, arr.size() - 1)
	return arr[idx]


func weighted_pick(items: Array, weights: Array) -> Variant:
	if items.is_empty():
		return null
	var count: int = mini(items.size(), weights.size())
	if count <= 0:
		return items[0]
	var total: float = 0.0
	for i: int in range(count):
		var w: float = float(weights[i])
		if w > 0.0:
			total += w
	if total <= 0.0:
		return pick(items)
	var roll: float = self.randf() * total
	var acc: float = 0.0
	var last_positive_idx: int = 0
	for i: int in range(count):
		var w: float = float(weights[i])
		if w <= 0.0:
			continue
		last_positive_idx = i
		acc += w
		if roll < acc:
			return items[i]
	return items[last_positive_idx]


func shuffle_array(arr: Array) -> Array:
	var n: int = arr.size()
	for i: int in range(n - 1, 0, -1):
		var j: int = self.randi_range(0, i)
		if i != j:
			var tmp: Variant = arr[i]
			arr[i] = arr[j]
			arr[j] = tmp
	return arr


func copy() -> SpireRng:
	var dup: SpireRng = SpireRng.new(0)
	dup.seed_value = seed_value
	dup.counter = counter
	dup._a = _a
	dup._b = _b
	dup._c = _c
	dup._d = _d
	return dup


func to_dict() -> Dictionary:
	return {
		"seed": seed_value,
		"counter": counter,
		"a": _a,
		"b": _b,
		"c": _c,
		"d": _d,
	}


static func from_dict(d: Dictionary) -> SpireRng:
	var r: SpireRng = SpireRng.new(int(d.get("seed", 0)))
	r.counter = int(d.get("counter", 0))
	if d.has("a") and d.has("b") and d.has("c") and d.has("d"):
		r._a = int(d.get("a", 0)) & MASK32
		r._b = int(d.get("b", 0)) & MASK32
		r._c = int(d.get("c", 0)) & MASK32
		r._d = int(d.get("d", 1)) & MASK32
	else:
		# 若仅有 seed 与 counter，则快进回放
		var target_counter: int = r.counter
		r.counter = 0
		for _i: int in range(target_counter):
			r.next_u32()
	return r


# ==============================================================================
# 种子字符串工具（兼容杀戮尖塔 35 进制字符集，自动将 O 映射为 0）
# ==============================================================================
static func normalize_seed_string(raw: String) -> String:
	var upper: String = raw.strip_edges().to_upper().replace("O", "0")
	var out: String = ""
	for i: int in range(upper.length()):
		var ch: String = upper.substr(i, 1)
		if SEED_ALPHABET.find(ch) != -1:
			out += ch
	return out


static func generate_seed_string(length: int = DEFAULT_SEED_LENGTH) -> String:
	var sys_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	sys_rng.randomize()
	var alpha_len: int = SEED_ALPHABET.length()
	var n: int = clampi(length, 4, 16)
	var out: String = ""
	for _i: int in range(n):
		var idx: int = sys_rng.randi_range(0, alpha_len - 1)
		out += SEED_ALPHABET.substr(idx, 1)
	return out


static func seed_string_to_int(seed_str: String) -> int:
	var cleaned: String = normalize_seed_string(seed_str)
	if cleaned.is_empty():
		cleaned = seed_str.strip_edges()
	# 使用双 32 位哈希合成 52 位正整数，既确定又无 JSON 精度损失
	var h1: int = 0x811C9DC5
	var h2: int = 0x9E3779B9
	for i: int in range(cleaned.length()):
		var code: int = cleaned.unicode_at(i)
		h1 = ((h1 ^ code) * 0x01000193) & MASK32
		h2 = ((h2 * 131) + code + (i * 17)) & MASK32
	var combined: int = ((h2 & 0xFFFFF) << 32) | h1
	return combined & MASK52


static func derive_seed(base_seed: int, salt: String) -> int:
	var salt_hash: int = seed_string_to_int(salt)
	var lo: int = ((base_seed & MASK32) ^ (salt_hash & MASK32)) & MASK32
	var hi: int = (((base_seed >> 32) & 0xFFFFF) ^ ((salt_hash >> 32) & 0xFFFFF)) & 0xFFFFF
	lo = (((lo + 0x9E3779B9) & MASK32) * 0x01000193) & MASK32
	hi = (((hi * 0x27D4EB) & 0xFFFFF) ^ ((lo >> 12) & 0xFFFFF)) & 0xFFFFF
	return ((hi << 32) | lo) & MASK52
