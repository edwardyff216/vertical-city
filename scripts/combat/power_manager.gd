class_name PowerManager
extends RefCounted
## 1:1 杀戮尖塔完整状态/能力（Power）管理器（支持 85+ 原版能力、人工制品抵消、just_applied 衰减保护与别名归一）。

const ID_ALIASES: Dictionary = {
	"choked": "choke",
	"str": "strength",
	"dex": "dexterity",
	"vuln": "vulnerable",
	"plated_armour": "plated_armor",
	"a_thousand_cuts": "thousand_cuts",
	"electro": "electrodynamics",
	"wraith_form_power": "wraith_form",
	"bias": "biased_cognition",
	"block_return": "talk_to_the_hand",
	"temp_strength_down": "lose_strength",
	"strength_down": "lose_strength",
	"flex_down": "lose_strength",
	"temp_dexterity_down": "lose_dexterity",
	"dexterity_down": "lose_dexterity",
	"shackled": "gain_strength",
	"energy_down": "fasting",
	"end_turn_death": "blasphemy",
	"sadistic": "sadistic_nature",
	"regenerate": "regen",
	"deva_form": "deva",
	"double_damage_next": "phantasmal",
	"phantasmal_killer": "phantasmal",
	"pen_nib_power": "pen_nib",
	"free_attack_power": "free_attack",
	"next_turn_energy": "energized",
	"draw": "draw_card",
	"retain_card": "well_laid_plans",
	"spiky": "thorns",
	"sharp_spiker": "thorns",
	"curious": "curiosity",
	"mode_shift_power": "mode_shift",
	"time_eater_warp": "time_warp",
	"heart_beat": "beat_of_death",
	"pain_mark": "mark",
}

## 内置 85+ 原版能力元数据兜底（当 DataRegistry.powers 尚未注册时依然精确运作）。
## 字段：t=BUFF(0)/DEBUFF(1), neg=可为负, tb=回合衰减, stack=可叠加, ja=敌方回合施加时跳过首次衰减。
const BUILTIN_META: Dictionary = {
	# 基础属性
	"strength": {"t": 0, "neg": true, "tb": false, "stack": true, "ja": false},
	"dexterity": {"t": 0, "neg": true, "tb": false, "stack": true, "ja": false},
	"focus": {"t": 0, "neg": true, "tb": false, "stack": true, "ja": false},
	"vigor": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"accuracy": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},

	# 核心减益（回合衰减）
	"vulnerable": {"t": 1, "neg": false, "tb": true, "stack": true, "ja": true},
	"weak": {"t": 1, "neg": false, "tb": true, "stack": true, "ja": true},
	"frail": {"t": 1, "neg": false, "tb": true, "stack": true, "ja": true},
	"lock_on": {"t": 1, "neg": false, "tb": true, "stack": true, "ja": false},
	"draw_reduction": {"t": 1, "neg": false, "tb": true, "stack": true, "ja": true},
	"no_block": {"t": 1, "neg": false, "tb": true, "stack": true, "ja": false},
	"no_draw": {"t": 1, "neg": false, "tb": false, "stack": false, "ja": false},
	"entangled": {"t": 1, "neg": false, "tb": false, "stack": false, "ja": false},
	"poison": {"t": 1, "neg": false, "tb": false, "stack": true, "ja": false},
	"corpse_explosion": {"t": 1, "neg": false, "tb": false, "stack": true, "ja": false},
	"choke": {"t": 1, "neg": false, "tb": false, "stack": true, "ja": false},
	"talk_to_the_hand": {"t": 1, "neg": false, "tb": false, "stack": true, "ja": false},
	"mark": {"t": 1, "neg": false, "tb": false, "stack": true, "ja": false},
	"confused": {"t": 1, "neg": false, "tb": false, "stack": false, "ja": false},
	"hex": {"t": 1, "neg": false, "tb": false, "stack": true, "ja": false},
	"constrict": {"t": 1, "neg": false, "tb": false, "stack": true, "ja": false},
	"lose_strength": {"t": 1, "neg": false, "tb": false, "stack": true, "ja": false},
	"lose_dexterity": {"t": 1, "neg": false, "tb": false, "stack": true, "ja": false},
	"biased_cognition": {"t": 1, "neg": false, "tb": false, "stack": true, "ja": false},
	"wraith_form": {"t": 1, "neg": false, "tb": false, "stack": true, "ja": false},
	"fasting": {"t": 1, "neg": false, "tb": false, "stack": true, "ja": false},
	"slow": {"t": 1, "neg": false, "tb": false, "stack": true, "ja": false},

	# 通用防御 / 生存 / 回合增益
	"artifact": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"intangible": {"t": 0, "neg": false, "tb": true, "stack": true, "ja": true},
	"buffer": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"barricade": {"t": 0, "neg": false, "tb": false, "stack": false, "ja": false},
	"blur": {"t": 0, "neg": false, "tb": true, "stack": true, "ja": false},
	"metallicize": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"plated_armor": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"thorns": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"caltrops": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"flame_barrier": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"regen": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"ritual": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": true},
	"gain_strength": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"next_turn_block": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"energized": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"draw_card": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"equilibrium": {"t": 0, "neg": false, "tb": true, "stack": true, "ja": false},
	"free_attack": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"pen_nib": {"t": 0, "neg": false, "tb": false, "stack": false, "ja": false},
	"double_damage": {"t": 0, "neg": false, "tb": true, "stack": true, "ja": false},
	"phantasmal": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"duplication": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"double_tap": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"burst": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"amplify": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"rage": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"blasphemy": {"t": 0, "neg": false, "tb": false, "stack": false, "ja": false},

	# 铁甲战士能力
	"demon_form": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"corruption": {"t": 0, "neg": false, "tb": false, "stack": false, "ja": false},
	"dark_embrace": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"feel_no_pain": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"fire_breathing": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"evolve": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"berserk": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"brutality": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"rupture": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"juggernaut": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"combust": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},

	# 静默猎手能力
	"noxious_fumes": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"after_image": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"thousand_cuts": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"envenom": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"infinite_blades": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"tools_of_the_trade": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"well_laid_plans": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},

	# 故障机器人能力
	"creative_ai": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"echo_form": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"static_discharge": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"storm": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"heatsinks": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"electrodynamics": {"t": 0, "neg": false, "tb": false, "stack": false, "ja": false},
	"hello_world": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"loop": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"repair": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"machine_learning": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},

	# 观者能力
	"mental_fortress": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"like_water": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"rushdown": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"nirvana": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"devotion": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"omega": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"battle_hymn": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"deva": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"study": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"establishment": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"foresight": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"master_reality": {"t": 0, "neg": false, "tb": false, "stack": false, "ja": false},
	"wave_of_the_hand": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},

	# 无色能力
	"mayhem": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"magnetism": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"panache": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"sadistic_nature": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"the_bomb": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},

	# 怪物 / Boss 专属能力
	"beat_of_death": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"invincible": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"time_warp": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"curiosity": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"enrage": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"angry": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"spore_cloud": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"explosive": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"fading": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"shifting": {"t": 0, "neg": false, "tb": false, "stack": false, "ja": false},
	"mode_shift": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"sharp_hide": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"split": {"t": 0, "neg": false, "tb": false, "stack": false, "ja": false},
	"unawakened": {"t": 0, "neg": false, "tb": false, "stack": false, "ja": false},
	"life_link": {"t": 0, "neg": false, "tb": false, "stack": false, "ja": false},
	"thievery": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"flight": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"malleable": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"reactive": {"t": 0, "neg": false, "tb": false, "stack": false, "ja": false},
	"painful_stabs": {"t": 0, "neg": false, "tb": false, "stack": false, "ja": false},
	"curl_up": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"stasis": {"t": 0, "neg": false, "tb": false, "stack": false, "ja": false},
	"minion": {"t": 0, "neg": false, "tb": false, "stack": false, "ja": false},
	"surrounded": {"t": 0, "neg": false, "tb": false, "stack": false, "ja": false},
	"back_attack": {"t": 0, "neg": false, "tb": false, "stack": false, "ja": false},
	"spiker": {"t": 0, "neg": false, "tb": false, "stack": true, "ja": false},
	"barricade_enemy": {"t": 0, "neg": false, "tb": false, "stack": false, "ja": false},
}


static func normalize_id(raw_id: String) -> String:
	var key: String = raw_id.strip_edges().to_lower()
	if ID_ALIASES.has(key):
		return str(ID_ALIASES[key])
	return key


static func _get_meta(pid: String, state: CombatState) -> Dictionary:
	if state != null:
		var reg: Node = state.get_data_registry()
		if reg != null and reg.has_method("get_power"):
			var pdef_var: Variant = reg.call("get_power", pid)
			if pdef_var is PowerDef:
				var pdef: PowerDef = pdef_var as PowerDef
				return {
					"t": pdef.type,
					"neg": pdef.can_go_negative,
					"tb": pdef.is_turn_based,
					"stack": pdef.stackable,
					"ja": pdef.just_applied_skip_decay,
					"remove_zero": pdef.remove_at_zero,
				}
	if BUILTIN_META.has(pid):
		var m: Dictionary = (BUILTIN_META[pid] as Dictionary).duplicate()
		m["remove_zero"] = pid != "invincible" and pid != "time_warp" and pid != "slow"
		return m
	return {"t": STS.PowerType.BUFF, "neg": false, "tb": false, "stack": true, "ja": false, "remove_zero": true}


static func is_debuff(raw_id: String, amount: int = 1, state: CombatState = null) -> bool:
	var pid: String = normalize_id(raw_id)
	var meta: Dictionary = _get_meta(pid, state)
	if bool(meta.get("neg", false)) and amount < 0:
		return true
	return int(meta.get("t", STS.PowerType.BUFF)) == STS.PowerType.DEBUFF


## 施加能力/状态（返回 true 表示成功生效，false 表示被免疫/人工制品抵消）。
func apply_power(
	target: CombatEntity,
	raw_power_id: String,
	amount: int,
	state: CombatState,
	source: CombatEntity = null,
	bypass_artifact: bool = false
) -> bool:
	if target == null or (not target.is_alive() and not target.half_dead):
		return false
	var pid: String = normalize_id(raw_power_id)
	if pid.is_empty():
		return false
	var meta: Dictionary = _get_meta(pid, state)
	var stackable: bool = bool(meta.get("stack", true))
	var can_neg: bool = bool(meta.get("neg", false))
	if amount == 0 and pid != "invincible" and pid != "time_warp":
		return false

	var eff_amount: int = amount
	var debuff_flag: bool = is_debuff(pid, eff_amount, state)

	# 玩家免疫遗物：生姜（防虚弱）、芜菁（防脆弱）
	if target.is_player and state != null:
		if pid == "weak" and state.has_relic("ginger"):
			state.trigger_relic_fx("ginger")
			state.emit_bus("floating_text_requested", [target.world_pos, "免疫虚弱", Color(0.85, 0.9, 0.5, 1.0), "info"])
			return false
		if pid == "frail" and state.has_relic("turnip"):
			state.trigger_relic_fx("turnip")
			state.emit_bus("floating_text_requested", [target.world_pos, "免疫脆弱", Color(0.85, 0.9, 0.5, 1.0), "info"])
			return false

	# 异蛇头骨（snecko_skull）：对敌人施加中毒时额外 +1
	if not target.is_player and pid == "poison" and eff_amount > 0 and state != null:
		if source != null and source.is_player and state.has_relic("snecko_skull"):
			eff_amount += 1
			state.trigger_relic_fx("snecko_skull")

	# 人工制品（artifact）抵消减益
	if debuff_flag and not bypass_artifact and target.get_power("artifact") > 0:
		var rem: int = target.get_power("artifact") - 1
		target.set_power_raw("artifact", rem)
		if state != null:
			if rem <= 0:
				state.emit_bus("power_removed", [target.entity_id, "artifact"])
			else:
				state.emit_bus("power_applied", [target.entity_id, "artifact", -1, rem])
			state.emit_bus("floating_text_requested", [target.world_pos, "抵消!", Color(0.95, 0.85, 0.40, 1.0), "buff"])
		return false

	var prev: int = target.get_power(pid)
	var next_val: int = eff_amount if not stackable else (prev + eff_amount)
	if not can_neg and pid != "invincible" and pid != "time_warp":
		next_val = maxi(0, next_val)
	if not stackable:
		next_val = 1 if eff_amount != 0 else 0
	# 力量/敏捷/集中 1:1 限制在 -999..999
	if can_neg:
		next_val = clampi(next_val, -999, 999)

	var remove_zero: bool = bool(meta.get("remove_zero", true))
	target.set_power_raw(pid, next_val, remove_zero)

	# 特殊能力元数据初始化
	if pid == "invincible":
		target.power_meta["invincible_max"] = maxi(eff_amount, int(target.power_meta.get("invincible_max", 0)))
		target.powers["invincible"] = int(target.power_meta["invincible_max"])
		next_val = target.powers["invincible"]
	elif pid == "malleable" and not target.power_meta.has("malleable_base"):
		target.power_meta["malleable_base"] = maxi(1, next_val)
	elif pid == "deva" and not target.power_meta.has("deva_energy"):
		target.power_meta["deva_energy"] = 1
	elif pid == "combust":
		target.power_meta["combust_hp_loss"] = int(target.power_meta.get("combust_hp_loss", 0)) + 1
	elif pid == "panache" and target.is_player:
		var pc: PlayerCombatant = target as PlayerCombatant
		if pc != null:
			pc.panache_damage = next_val
			if pc.panache_counter <= 0:
				pc.panache_counter = 5
	elif pid == "the_bomb" and target.is_player:
		var pc: PlayerCombatant = target as PlayerCombatant
		if pc != null:
			pc.the_bomb_timers.append({"turns": 3, "damage": maxi(1, eff_amount)})

	# just_applied 规则：敌方回合对玩家施加的易伤/虚弱/脆弱/抽牌减少，以及怪物首次仪式，跳过本轮末首次衰减
	var skip_ja: bool = bool(meta.get("ja", false)) or pid in ["ritual", "intangible"]
	if skip_ja and state != null:
		if pid == "ritual" and not target.is_player and prev == 0:
			target.just_applied[pid] = true
		elif not state.is_player_turn and target.is_player and debuff_flag:
			target.just_applied[pid] = true
		elif not state.is_player_turn and not target.is_player and pid == "intangible":
			target.just_applied[pid] = true

	if state != null:
		if next_val == 0 and remove_zero:
			state.emit_bus("power_removed", [target.entity_id, pid])
		else:
			state.emit_bus("power_applied", [target.entity_id, pid, eff_amount, next_val])
			state.emit_bus("sfx_requested", ["debuff" if debuff_flag else "buff", {}])

	# 联动触发：冠军腰带（施加易伤时额外施加 1 虚弱）
	if not target.is_player and pid == "vulnerable" and eff_amount > 0 and state != null:
		if source != null and source.is_player and (state.has_relic("champions_belt") or state.has_relic("champ_belt")):
			state.trigger_relic_fx("champions_belt")
			apply_power(target, "weak", 1, state, source)

	# 联动触发：施虐天性（玩家对敌人施加任何减益时造成层数伤害）
	if not target.is_player and debuff_flag and state != null and source != null and source.is_player:
		var sad: int = state.player.get_power("sadistic_nature")
		if sad > 0 and target.is_alive():
			DamageCalc.apply_damage_to_entity(state.player, target, sad, state, false, false, false)

	return true


func remove_power(target: CombatEntity, raw_power_id: String, state: CombatState) -> bool:
	if target == null:
		return false
	var pid: String = normalize_id(raw_power_id)
	if not target.powers.has(pid):
		return false
	target.remove_power_raw(pid)
	if state != null:
		state.emit_bus("power_removed", [target.entity_id, pid])
	return true


## 清除实体全部减益（橙色药丸、万能药水、第一勇士怒吼、觉醒者复活、时间吞噬者半血）。
func remove_all_debuffs(target: CombatEntity, state: CombatState) -> int:
	if target == null:
		return 0
	var to_remove: Array[String] = []
	for k: Variant in target.powers.keys():
		var pid: String = str(k)
		var amt: int = int(target.powers[pid])
		if is_debuff(pid, amt, state):
			to_remove.append(pid)
	for pid: String in to_remove:
		target.remove_power_raw(pid)
		if state != null:
			state.emit_bus("power_removed", [target.entity_id, pid])
	return to_remove.size()


## 给予实体格挡并触发势不可挡 / 挥手联动。
func gain_block(
	target: CombatEntity,
	amount: int,
	state: CombatState,
	unmodified: bool = false
) -> int:
	if target == null or not target.is_alive() or amount <= 0:
		return 0
	var final_blk: int = amount
	if target.is_player:
		final_blk = DamageCalc.calculate_player_block(amount, state, unmodified)
	if final_blk <= 0:
		return 0
	target.block = mini(999, target.block + final_blk)
	if state != null:
		state.emit_bus("block_gained", [target.entity_id, final_blk, target.block])
		state.emit_bus("sfx_requested", ["block_gain", {}])
		if target.is_player:
			state.player.block_gained_this_turn += final_blk
			# 势不可挡（juggernaut）：每次获得格挡对随机敌人造成层数伤害
			var jug: int = state.player.get_power("juggernaut")
			if jug > 0:
				var re: EnemyCombatant = state.get_random_alive_enemy()
				if re != null:
					DamageCalc.apply_damage_to_entity(state.player, re, jug, state, false, false, false)
			# 挥手（wave_of_the_hand）：每次获得格挡对全体敌人施加虚弱
			var woth: int = state.player.get_power("wave_of_the_hand")
			if woth > 0:
				for e: EnemyCombatant in state.get_alive_enemies():
					apply_power(e, "weak", woth, state, state.player)
	return final_blk


## 治疗实体（玩家尊重绽放印记与魔法花）。
func heal_entity(target: CombatEntity, amount: int, state: CombatState) -> int:
	if target == null or not target.is_alive() or amount <= 0:
		return 0
	if target.is_player and state != null and state.has_relic("mark_of_the_bloom"):
		state.trigger_relic_fx("mark_of_the_bloom")
		return 0
	var eff: int = amount
	if target.is_player and state != null and state.has_relic("magic_flower"):
		eff = int(round(float(amount) * 1.5))
		state.trigger_relic_fx("magic_flower")
	var old_hp: int = target.hp
	target.hp = mini(target.max_hp, target.hp + eff)
	var gained: int = target.hp - old_hp
	if gained > 0 and state != null:
		if target.is_player:
			if state.run != null:
				state.run.hp = target.hp
			state.emit_bus("hp_changed", [target.hp, target.max_hp, gained])
		state.emit_bus("healed", [target.entity_id, gained])
		state.emit_bus("floating_text_requested", [target.world_pos, "+%d" % gained, Color(0.42, 0.92, 0.50, 1.0), "heal"])
		state.emit_bus("sfx_requested", ["heal", {}])
	return gained


## 结算中毒（实体回合开始时调用，无视格挡并层数 -1）。
func trigger_poison(target: CombatEntity, state: CombatState, decay: bool = true) -> int:
	if target == null or not target.is_alive():
		return 0
	var p_amt: int = target.get_power("poison")
	if p_amt <= 0:
		return 0
	if state != null:
		state.emit_bus("sfx_requested", ["poison", {}])
	var dmg_res: Dictionary = DamageCalc.apply_damage_to_entity(
		state.player if (state != null and not target.is_player) else null,
		target,
		p_amt,
		state,
		false,
		true,
		true
	)
	if decay and target.is_alive():
		var next_p: int = p_amt - 1
		target.set_power_raw("poison", next_p)
		if state != null:
			if next_p <= 0:
				state.emit_bus("power_removed", [target.entity_id, "poison"])
			else:
				state.emit_bus("power_applied", [target.entity_id, "poison", -1, next_p])
	return int(dmg_res.get("hp_lost", 0))


## 玩家回合开始时结算格挡衰减与玩家能力。
func on_player_turn_start(state: CombatState) -> Dictionary:
	var p: PlayerCombatant = state.player
	var signals: Dictionary = {
		"extra_energy": 0,
		"extra_draw": 0,
		"add_cards_hand": [],
		"scry": 0,
		"mantra": 0,
		"play_top_draw": 0,
		"tools_discard": 0,
	}

	# 1. 格挡清零 / 保留（壁垒 / 残影 / 卡尺）
	if state.turn_num > 1 and p.block > 0:
		if p.has_power("barricade") or p.has_power("blur"):
			pass
		elif state.has_relic("calipers"):
			p.block = maxi(0, p.block - 15)
			state.trigger_relic_fx("calipers")
			state.emit_bus("block_gained", ["player", 0, p.block])
		else:
			p.block = 0
			state.emit_bus("block_gained", ["player", 0, 0])

	if p.has_power("blur"):
		p.set_power_raw("blur", p.get_power("blur") - 1)

	# 2. 清除上回合一次性状态
	remove_power(p, "flame_barrier", state)
	remove_power(p, "rage", state)
	remove_power(p, "no_draw", state)
	
	remove_power(p, "double_tap", state)
	remove_power(p, "burst", state)
	remove_power(p, "amplify", state)
	remove_power(p, "duplication", state)
	remove_power(p, "wave_of_the_hand", state)

	# 3. 亵渎（blasphemy）次日必杀（可被无实体/缓冲挡下！）
	if p.has_power("blasphemy"):
		remove_power(p, "blasphemy", state)
		DamageCalc.apply_damage_to_entity(p, p, 99999, state, false, true, true)
		if p.hp <= 0:
			return signals

	# 4. 下回合延迟格挡/能量/抽牌
	if p.has_power("next_turn_block"):
		var ntb: int = p.get_power("next_turn_block")
		remove_power(p, "next_turn_block", state)
		gain_block(p, ntb, state, true)
	if p.pending_next_turn_block > 0:
		var pb: int = p.pending_next_turn_block
		p.pending_next_turn_block = 0
		gain_block(p, pb, state, true)

	if p.has_power("energized"):
		signals["extra_energy"] = int(signals["extra_energy"]) + p.get_power("energized")
		remove_power(p, "energized", state)
	if p.pending_next_turn_energy > 0:
		signals["extra_energy"] = int(signals["extra_energy"]) + p.pending_next_turn_energy
		p.pending_next_turn_energy = 0

	if p.has_power("draw_card"):
		signals["extra_draw"] = int(signals["extra_draw"]) + p.get_power("draw_card")
		remove_power(p, "draw_card", state)
	if p.pending_next_turn_draw > 0:
		signals["extra_draw"] = int(signals["extra_draw"]) + p.pending_next_turn_draw
		p.pending_next_turn_draw = 0

	if p.has_power("draw_reduction"):
		signals["extra_draw"] = int(signals["extra_draw"]) - 1

	# 5. 幻影杀手 -> 本回合双倍伤害
	if p.has_power("phantasmal"):
		var ph: int = p.get_power("phantasmal") - 1
		p.set_power_raw("phantasmal", ph)
		if ph <= 0:
			state.emit_bus("power_removed", ["player", "phantasmal"])
		else:
			state.emit_bus("power_applied", ["player", "phantasmal", -1, ph])
		apply_power(p, "double_damage", 1, state, p)

	# 6. 持续职业能力
	if p.has_power("demon_form"):
		apply_power(p, "strength", p.get_power("demon_form"), state, p)
	if p.has_power("berserk"):
		signals["extra_energy"] = int(signals["extra_energy"]) + p.get_power("berserk")
	if p.has_power("fasting"):
		signals["extra_energy"] = int(signals["extra_energy"]) - p.get_power("fasting")
	if p.has_power("deva"):
		var deva_e: int = int(p.power_meta.get("deva_energy", 1))
		signals["extra_energy"] = int(signals["extra_energy"]) + deva_e
		p.power_meta["deva_energy"] = deva_e + p.get_power("deva")
	if p.has_power("brutality"):
		var br: int = p.get_power("brutality")
		DamageCalc.apply_damage_to_entity(p, p, br, state, false, true, true)
		if p.has_power("rupture") and p.hp > 0:
			apply_power(p, "strength", p.get_power("rupture"), state, p)
		signals["extra_draw"] = int(signals["extra_draw"]) + br
	if p.has_power("machine_learning"):
		signals["extra_draw"] = int(signals["extra_draw"]) + p.get_power("machine_learning")
	if p.has_power("noxious_fumes"):
		var nf: int = p.get_power("noxious_fumes")
		for e: EnemyCombatant in state.get_alive_enemies():
			apply_power(e, "poison", nf, state, p)
	if p.has_power("biased_cognition"):
		apply_power(p, "focus", -p.get_power("biased_cognition"), state, p, true)
	if p.has_power("infinite_blades"):
		var arr: Array = signals["add_cards_hand"] as Array
		for _i: int in range(p.get_power("infinite_blades")):
			arr.append({"id": "shiv", "upgraded": false})
	if p.has_power("battle_hymn"):
		var arr: Array = signals["add_cards_hand"] as Array
		for _i: int in range(p.get_power("battle_hymn")):
			arr.append({"id": "smite", "upgraded": false})
	if p.has_power("creative_ai"):
		var arr: Array = signals["add_cards_hand"] as Array
		for _i: int in range(p.get_power("creative_ai")):
			arr.append({"pool": "blue_power"})
	if p.has_power("hello_world"):
		var arr: Array = signals["add_cards_hand"] as Array
		for _i: int in range(p.get_power("hello_world")):
			arr.append({"pool": "blue_common"})
	if p.has_power("magnetism"):
		var arr: Array = signals["add_cards_hand"] as Array
		for _i: int in range(p.get_power("magnetism")):
			arr.append({"pool": "colorless"})
	if p.has_power("tools_of_the_trade"):
		var tt: int = p.get_power("tools_of_the_trade")
		signals["extra_draw"] = int(signals["extra_draw"]) + tt
		signals["tools_discard"] = tt
	if p.has_power("foresight"):
		signals["scry"] = p.get_power("foresight")
	if p.has_power("devotion"):
		signals["mantra"] = p.get_power("devotion")
	if p.has_power("mayhem"):
		signals["play_top_draw"] = p.get_power("mayhem")

	# 7. 玩家中毒（极少数情况）
	if p.has_power("poison"):
		trigger_poison(p, state, true)

	# 8. 重置敌人缓降计数器 & 腐化之心无敌上限
	for e: EnemyCombatant in state.get_alive_enemies():
		if e.has_power("slow"):
			e.powers["slow"] = 0
		if e.has_power("choke"):
			remove_power(e, "choke", state)
		if e.powers.has("invincible"):
			var max_inv: int = int(e.power_meta.get("invincible_max", 300))
			e.powers["invincible"] = max_inv
			state.emit_bus("power_applied", [e.entity_id, "invincible", max_inv, max_inv])

	return signals


## 玩家回合结束时结算能力（金属化、多层护甲、如水、再生、自燃、欧米伽、炸弹、临时力/敏、幽魂形态、挤压）。
func on_player_turn_end(state: CombatState) -> Dictionary:
	var p: PlayerCombatant = state.player
	var out: Dictionary = {"add_insights_draw": 0}

	if p.has_power("metallicize"):
		gain_block(p, p.get_power("metallicize"), state, true)
	if p.has_power("plated_armor"):
		gain_block(p, p.get_power("plated_armor"), state, true)
	if p.has_power("like_water") and p.stance == STS.StanceType.CALM:
		gain_block(p, p.get_power("like_water"), state, true)
	if p.has_power("regen"):
		var rg: int = p.get_power("regen")
		heal_entity(p, rg, state)
		var next_rg: int = rg - 1
		p.set_power_raw("regen", next_rg)
		if next_rg <= 0:
			state.emit_bus("power_removed", ["player", "regen"])
		else:
			state.emit_bus("power_applied", ["player", "regen", -1, next_rg])
	if p.has_power("ritual"):
		apply_power(p, "strength", p.get_power("ritual"), state, p)
	if p.has_power("combust"):
		var hp_loss: int = int(p.power_meta.get("combust_hp_loss", 1))
		var dmg: int = p.get_power("combust")
		DamageCalc.apply_damage_to_entity(p, p, hp_loss, state, false, true, true)
		if p.has_power("rupture") and p.hp > 0:
			apply_power(p, "strength", p.get_power("rupture"), state, p)
		for e: EnemyCombatant in state.get_alive_enemies():
			DamageCalc.apply_damage_to_entity(p, e, dmg, state, false, false, false)
	if p.has_power("omega"):
		var om: int = p.get_power("omega")
		for e: EnemyCombatant in state.get_alive_enemies():
			DamageCalc.apply_damage_to_entity(p, e, om, state, false, false, false)
	if not p.the_bomb_timers.is_empty():
		var remaining: Array[Dictionary] = []
		for entry: Dictionary in p.the_bomb_timers:
			var t_left: int = int(entry.get("turns", 1)) - 1
			if t_left <= 0:
				var bdmg: int = int(entry.get("damage", 40))
				for e: EnemyCombatant in state.get_alive_enemies():
					DamageCalc.apply_damage_to_entity(p, e, bdmg, state, false, false, false)
			else:
				entry["turns"] = t_left
				remaining.append(entry)
		p.the_bomb_timers = remaining
		if remaining.is_empty():
			remove_power(p, "the_bomb", state)
	if p.has_power("study"):
		out["add_insights_draw"] = p.get_power("study")
	if p.has_power("wraith_form"):
		apply_power(p, "dexterity", -p.get_power("wraith_form"), state, p, true)
	if p.has_power("lose_strength"):
		var ls: int = p.get_power("lose_strength")
		remove_power(p, "lose_strength", state)
		apply_power(p, "strength", -ls, state, p, true)
	if p.has_power("lose_dexterity"):
		var ld: int = p.get_power("lose_dexterity")
		remove_power(p, "lose_dexterity", state)
		apply_power(p, "dexterity", -ld, state, p, true)
	if p.has_power("constrict"):
		DamageCalc.apply_damage_to_entity(null, p, p.get_power("constrict"), state, false, false, false)
	if p.has_power("equilibrium"):
		p.retain_hand_this_turn = true
		p.set_power_raw("equilibrium", p.get_power("equilibrium") - 1)
	remove_power(p, "entangled", state)
	remove_power(p, "rebound", state)
	if p.has_power("double_damage"):
		remove_power(p, "double_damage", state)
	return out


## 单个敌人回合开始（清格挡 + 中毒 + 重置可塑性）。
func clear_enemy_turn_block(enemy: EnemyCombatant, state: CombatState) -> void:
	if enemy.block > 0 and not enemy.has_power("barricade") and not enemy.has_power("barricade_enemy") and not enemy.has_power("blur"):
		enemy.block = 0
		state.emit_bus("block_gained", [enemy.entity_id, 0, 0])


func on_enemy_turn_start(enemy: EnemyCombatant, state: CombatState, clear_block: bool = true) -> void:
	if enemy == null or not enemy.is_alive():
		return
	if clear_block: clear_enemy_turn_block(enemy, state)
	if enemy.has_power("malleable"):
		var base_m: int = int(enemy.power_meta.get("malleable_base", 3))
		enemy.set_power_raw("malleable", base_m)
		state.emit_bus("power_applied", [enemy.entity_id, "malleable", 0, base_m])
	if enemy.has_power("poison"):
		trigger_poison(enemy, state, true)


## 单个敌人回合结束（金属化、多层护甲、再生、仪式、恢复力量、消逝、自爆）。
func on_enemy_turn_end(enemy: EnemyCombatant, state: CombatState) -> void:
	if enemy == null or not enemy.is_alive():
		return
	if enemy.has_power("metallicize"):
		gain_block(enemy, enemy.get_power("metallicize"), state, true)
	if enemy.has_power("plated_armor"):
		gain_block(enemy, enemy.get_power("plated_armor"), state, true)
	if enemy.has_power("regen"):
		# 怪物再生不递减（1:1 RegenerateMonsterPower）
		heal_entity(enemy, enemy.get_power("regen"), state)
	if enemy.has_power("ritual"):
		if bool(enemy.just_applied.get("ritual", false)):
			enemy.just_applied.erase("ritual")
		else:
			apply_power(enemy, "strength", enemy.get_power("ritual"), state, enemy)
	if enemy.has_power("gain_strength"):
		var gs: int = enemy.get_power("gain_strength")
		remove_power(enemy, "gain_strength", state)
		apply_power(enemy, "strength", gs, state, enemy)
	if enemy.has_power("fading"):
		var fd: int = enemy.get_power("fading") - 1
		if fd <= 0:
			remove_power(enemy, "fading", state)
			enemy.hp = 0
			enemy.is_dead = true
			state.emit_bus("enemy_died", [enemy.index, enemy.enemy_id])
		else:
			enemy.set_power_raw("fading", fd)
			state.emit_bus("power_applied", [enemy.entity_id, "fading", -1, fd])
	if enemy.has_power("explosive"):
		var ex: int = enemy.get_power("explosive") - 1
		if ex <= 0:
			remove_power(enemy, "explosive", state)
			DamageCalc.apply_damage_to_entity(enemy, state.player, 30, state, false, false, false)
			enemy.hp = 0
			enemy.is_dead = true
			state.emit_bus("enemy_died", [enemy.index, enemy.enemy_id])
		else:
			enemy.set_power_raw("explosive", ex)
			state.emit_bus("power_applied", [enemy.entity_id, "explosive", -1, ex])


## 整轮结束（敌方全员行动完毕后）：按 just_applied 规则衰减回合制状态。
func decay_round_powers(state: CombatState) -> void:
	_decay_entity_round_powers(state.player, state)
	for e: EnemyCombatant in state.get_alive_enemies():
		_decay_entity_round_powers(e, state)


func _decay_entity_round_powers(entity: CombatEntity, state: CombatState) -> void:
	if entity == null or not entity.is_alive():
		return
	var keys: Array[String] = entity.get_power_ids_sorted()
	for pid: String in keys:
		var meta: Dictionary = _get_meta(pid, state)
		if pid not in ["weak", "vulnerable", "frail", "intangible", "draw_reduction", "no_block", "lock_on", "cannot_change_stance"] or not bool(meta.get("tb", false)):
			continue
		if bool(entity.just_applied.get(pid, false)):
			entity.just_applied.erase(pid)
			continue
		var cur: int = entity.get_power(pid)
		if cur > 0:
			var next_v: int = cur - 1
			entity.set_power_raw(pid, next_v)
			if next_v <= 0:
				state.emit_bus("power_removed", [entity.entity_id, pid])
			else:
				state.emit_bus("power_applied", [entity.entity_id, pid, -1, next_v])


## 攻击命中后的能力反伤与被动触发（荆棘、烈焰屏障、毒液、闭嘴、愤怒、漂移、可塑性、卷曲、痛苦刺击）。
func on_attack_hit_resolved(
	attacker: CombatEntity,
	defender: CombatEntity,
	dmg_result: Dictionary,
	state: CombatState
) -> void:
	if attacker == null or defender == null or state == null:
		return
	var unblocked: int = int(dmg_result.get("unblocked", 0))
	var hp_lost: int = int(dmg_result.get("hp_lost", 0))

	# 反伤：荆棘 / 尖刺 / 铁蒺藜 / 烈焰屏障
	var reflect: int = defender.get_power("thorns") + defender.get_power("caltrops") + defender.get_power("spiker")
	if defender.is_player:
		reflect += defender.get_power("flame_barrier")
	if reflect > 0 and attacker.is_alive():
		DamageCalc.apply_damage_to_entity(defender, attacker, reflect, state, false, false, false)

	# 玩家攻击命中敌人
	if attacker.is_player and not defender.is_player:
		# 闭嘴（talk_to_the_hand）
		var tth: int = defender.get_power("talk_to_the_hand")
		if tth > 0 and hp_lost >= 0 and int(dmg_result.get("raw", 0)) > 0:
			gain_block(state.player, tth, state, true)
		# 毒液（envenom）：未格挡伤害施加中毒
		if hp_lost > 0 and state.player.has_power("envenom") and defender.is_alive():
			apply_power(defender, "poison", state.player.get_power("envenom"), state, state.player)
		# 敌人愤怒（angry）：红地精受未格挡攻击加力量
		if hp_lost > 0 and defender.has_power("angry") and defender.is_alive():
			apply_power(defender, "strength", defender.get_power("angry"), state, defender)
		# 瞬变体漂移（shifting）：受未格挡伤害临时降力，回合末恢复
		if hp_lost > 0 and defender.has_power("shifting") and defender.is_alive():
			apply_power(defender, "strength", -hp_lost, state, state.player, false)
			apply_power(defender, "gain_strength", hp_lost, state, defender)
		# 虱子卷曲（curl_up）：首次受攻击获得格挡并移除
		if hp_lost > 0 and defender.has_power("curl_up") and defender.is_alive():
			var cu: int = defender.get_power("curl_up")
			remove_power(defender, "curl_up", state)
			gain_block(defender, cu, state, true)
		# 可塑性（malleable）：受攻击获得当前层数格挡并 +1
		if hp_lost > 0 and defender.has_power("malleable") and defender.is_alive():
			var mal: int = defender.get_power("malleable")
			gain_block(defender, mal, state, true)
			defender.set_power_raw("malleable", mal + 1)
			state.emit_bus("power_applied", [defender.entity_id, "malleable", 1, mal + 1])

	# 敌人死亡触发：统一交由 on_enemy_died（防重复）
	if not defender.is_player and defender.hp <= 0 and defender is EnemyCombatant:
		on_enemy_died(defender as EnemyCombatant, state)

	# 忽略未使用的 unblocked 静态警告
	if unblocked < 0:
		pass


## 敌人死亡时触发一次性的死亡能力（孢子云 / 尸爆术），兼容攻击、中毒、充能球与连锁尸爆。
func on_enemy_died(enemy: EnemyCombatant, state: CombatState) -> void:
	if enemy == null or state == null:
		return
	if bool(enemy.custom_state.get("death_powers_done", false)):
		return
	enemy.custom_state["death_powers_done"] = true
	if enemy.has_power("spore_cloud") and state.player.is_alive():
		apply_power(state.player, "vulnerable", enemy.get_power("spore_cloud"), state, enemy)
	if enemy.has_power("corpse_explosion"):
		var ce_dmg: int = enemy.max_hp * enemy.get_power("corpse_explosion")
		for other: EnemyCombatant in state.get_alive_enemies():
			if other != enemy:
				var res: Dictionary = DamageCalc.apply_damage_to_entity(
					state.player, other, ce_dmg, state, false, false, false
				)
				if bool(res.get("lethal", false)):
					on_enemy_died(other, state)
