extends Node
## 枪械机制回归。与正式控制器共用伤害、格挡、牌堆和随机流。

const Rules := preload("res://scripts/combat/runner_01.gd")
const Catalog := preload("res://scripts/data/runner_01_cards.gd")
var problems: Array[String] = []

func _check(ok: bool, message: String) -> void:
	if not ok:
		problems.append(message)

func gun_rules() -> bool:
	exercise()
	return problems.is_empty()

func exercise() -> Array[String]:
	var registry: Node = get_node("/root/DataRegistry")
	var cards: Array[Dictionary] = Catalog.get_cards()
	_check(registry.get_card("r01_01") != null, "职业卡经正式注册入口载入")
	var ids: Dictionary = {}
	for def: Dictionary in cards:
		ids[def.id] = true
	_check(cards.size() == 50 and ids.size() == 50,"30 张常规牌与 20 个独立器材 ID")
	var h := CombatController.new()
	var r := Rules.new()
	var s := CombatState.new()
	h.state = s
	add_child(h)
	s.player.max_hp = 100
	s.player.hp = 100
	s.turn_num = 1
	for i: int in range(2):
		var enemy := EnemyCombatant.new()
		enemy.index = i
		enemy.entity_id = "probe%d" % i
		enemy.display_name = "靶%d" % i
		enemy.hp = 220
		enemy.max_hp = 220
		enemy.current_intent = IntentData.from_dict({"type":STS.IntentType.ATTACK, "base_damage":4})
		s.enemies.append(enemy)
	r.host = h
	r.state = s
	r.data = s.runner_data
	r.initialize()
	r.start_turn()
	var d: Dictionary = r.data
	var target: EnemyCombatant = s.enemies.front()
	var gun := CardInstance.new("r01_01")
	var twin := CardInstance.new("r01_05")
	_check(r.ready_parts().size() == 4 and d.ammo == 3 and d.recoil == 0,"首回合初始弹量与空槽")
	var part: CardInstance = r.ready_parts()[0]
	var before: Dictionary = r.preview(part,target)
	_check(before.before.damage == 6 and before.after.damage == 10 and d.installed.barrel == "","配件预览不真正装入")
	r.resolve_card(part,target,{})
	target.block = 7
	var hp: int = target.hp
	var preview: Dictionary = r.preview(gun,target)
	r.resolve_card(gun,target,{})
	_check(preview.damage == 10 and preview.bypass == 4 and target.hp == hp - 7 and target.block == 4,"平稳穿透保留被忽略的四格")
	_check(d.ammo == 2 and d.recoil == 1 and r.preview(gun,target).damage == 6,"消耗一次弹量，下一枪失去平稳加值")
	target.block = 0
	d.recoil = 3
	d.ammo = 0
	preview = r.preview(twin,target)
	hp = target.hp
	r.resolve_card(twin,target,{})
	_check(preview.segments == [1,1] and target.hp == hp - 2 and d.recoil == 0 and d.ammo == 0,"失稳与应急叠加，每段最低一伤")
	r.resolve_card(CardInstance.new("r01_10"),target,{})
	d.recoil = 3
	preview = r.preview(gun,target)
	r.resolve_card(gun,target,{})
	_check(preview.damage == 4 and d.recoil == 0,"借灯只免失稳减伤，后坐仍清零")
	var fetch := CardInstance.new("r01_04")
	var snapshot: Dictionary = s.card_random_rng.to_dict()
	var request: Dictionary = r.choice(fetch,target,{"slot":["barrel"]})
	var options: Array = request.options
	_check(options.size() == 4 and r.choice(fetch,target,{"slot":["barrel"]}) == request,"调件三选一、可跳过且重复预览相同")
	_check(s.card_random_rng.to_dict() == snapshot,"打开调件不推进随机流")
	r.resolve_card(fetch,target,{"slot":["skip"]})
	_check(s.card_random_rng.to_dict() != snapshot,"明确跳过仍提交一次取样")
	var receipt := CardInstance.new("r01_25")
	snapshot = s.card_random_rng.to_dict()
	request = r.choice(receipt,target,{"slot":["barrel"]})
	_check(request.options.size() == 4,"全部候选排除已安装的枪管")
	r.resolve_card(receipt,target,{"slot":["barrel"],"part":["r01_part_02_barrel"]})
	_check(d.ready.barrel == "r01_part_02_barrel" and s.card_random_rng.to_dict() == snapshot,"猫爪签收不耗随机数")
	r.resolve_card(CardInstance.new("r01_part_02_barrel"),target,{})
	d.ammo = 3
	d.recoil = 0
	hp = s.enemies[1].hp
	r.resolve_card(twin,target,{})
	_check(s.enemies[1].hp == hp - 3,"多段枪的扩散仅触发一次")
	d.ready.magazine = "r01_part_02_magazine"
	d.ammo = 0
	r.resolve_card(CardInstance.new("r01_part_02_magazine"),target,{})
	_check(d.capacity == 6 and d.ammo == 2,"弹鼓首次装入扩大容量且补两发")
	r.resolve_card(CardInstance.new("r01_20"),target,{"slot":["magazine"]})
	d.ammo = 0
	r.resolve_card(CardInstance.new("r01_part_02_magazine"),target,{})
	_check(d.ammo == 0,"拆装弹鼓不会刷新单场计次")
	d.ready.magazine = "r01_part_01_magazine"
	d.ammo = 5
	r.resolve_card(CardInstance.new("r01_part_01_magazine"),target,{})
	_check(d.capacity == 1 and d.ammo == 1 and r.preview(gun,target).damage == 9,"切到单格上限立即截断，首段加四")
	r.initialize()
	r.start_turn()
	r.resolve_card(CardInstance.new("r01_part_03_sight"),target,{})
	hp = target.hp
	preview = r.preview(gun,target)
	_check(not target.has_power("vulnerable") and preview.damage == 9,"热成像在预览时模拟易伤且不改变目标")
	r.resolve_card(gun,target,{})
	_check(target.has_power("vulnerable") and target.hp == hp - 9,"首攻施加易伤后计算伤害")
	d.ready.sight = "r01_part_04_sight"
	r.resolve_card(CardInstance.new("r01_part_04_sight"),target,{})
	d.recoil = 3
	d.ammo = 2
	hp = target.hp
	preview = r.preview(gun,target)
	r.resolve_card(gun,target,{})
	_check(preview.damage == 8 and target.hp == hp - 8,"热量镜把标准易伤替换为 2 倍")
	_kit_effects(r,s,target)
	h.free()
	_controller_flow()
	return problems

func _equip(r: Rules, kit: int, slot: String) -> void:
	var id: String = Catalog.part_id(kit,slot)
	r.data.ready[slot] = id
	r.resolve_card(CardInstance.new(id),null,{})

func _kit_effects(r: Rules,s: CombatState,target: EnemyCombatant) -> void:
	r.initialize()
	r.start_turn()
	var gun := CardInstance.new("r01_01")
	var d: Dictionary = r.data
	_equip(r,1,"stock")
	d.recoil = 2
	r.end_turn()
	_check(d.recoil == 0,"未攻击回合末清除后坐")
	_equip(r,1,"sight")
	target.set_power_raw("vulnerable",1)
	_check(r.preview(gun,target).damage == 10,"长焦镜的 1.75 倍取整")
	_equip(r,2,"stock")
	r.resolve_card(gun,target,{})
	_check(d.recoil == 0,"液压托的首枪不增加后坐")
	target.remove_power_raw("vulnerable")
	_equip(r,3,"stock")
	d.recoil = 3
	var hood := CardInstance.new("r01_02")
	r.before_card(hood)
	r.resolve_card(hood,null,{})
	r.after_card(hood)
	_check(d.recoil == 0 and d.turn.skill_block,"职业技能格挡、牌面后坐与伸缩托结算")
	_equip(r,5,"stock")
	d.recoil = 3
	r.before_card(hood)
	r.resolve_card(hood,null,{})
	r.after_card(hood)
	_check(d.recoil == 1,"护猫臂托在每张获得格挡的职业技能后生效")
	_equip(r,5,"magazine")
	d.ammo = 1
	var b: int = s.player.block
	r.end_turn()
	_check(s.player.block == b + 3,"支援仓保留一发弹药给予回合末格挡")
	_equip(r,4,"barrel")
	_equip(r,4,"stock")
	d.ammo = 0
	d.recoil = 3
	var hp: int = s.player.hp
	var en: int = s.player.energy
	var ehp: int = target.hp
	r.resolve_card(gun,target,{})
	_check(target.hp == ehp - 4 and s.player.hp == hp - 2 and s.player.energy == en + 1,"应急失稳：三管附伤、热损与电池托")
	d.recoil = 3
	r.resolve_card(gun,target,{})
	_check(s.player.energy == en + 1,"电池托单回合只触发一次")
	r.initialize()
	r.start_turn()
	_equip(r,3,"barrel")
	_equip(r,3,"magazine")
	s.draw_pile.append(CardInstance.new("r01_02"))
	var hand_size: int = s.hand.size()
	r.resolve_card(gun,target,{})
	_check(s.hand.size() == hand_size + 1 and d.capacity == 5,"消音护套抽牌、加长匣弹容")
	d.ammo = 0
	r.on_draw(gun,true)
	_check(d.ammo == 0,"常规抽牌不触发弧形匣")
	r.on_draw(gun,false)
	r.on_draw(gun,false)
	_check(d.ammo == 1,"回合额外抽牌只补一次")
	_equip(r,4,"magazine")
	d.ammo = 1
	r.resolve_card(gun,target,{})
	_check(d.ammo == 2,"并联弹匣在第二张枪牌结算后补两发")
	r.initialize()
	r.start_turn()
	_equip(r,5,"barrel")
	_equip(r,5,"sight")
	b = s.player.block
	ehp = target.hp
	r.resolve_card(gun,target,{})
	_check(target.hp == ehp - 5 and s.player.block == b + 7,"折叠盾减伤与雷达首枪格挡")
	_equip(r,2,"barrel")
	_equip(r,2,"sight")
	target.set_power_raw("vulnerable",1)
	var side: EnemyCombatant = s.enemies[1]
	ehp = side.hp
	r.resolve_card(CardInstance.new("r01_14"),target,{})
	_check(side.hp == ehp - 10,"广角镜对宽口管与牌面溅射分别加二")
	r.initialize()
	r.start_turn()
	target.remove_power_raw("vulnerable")
	r.resolve_card(CardInstance.new("r01_27",1),null,{})
	r.resolve_card(CardInstance.new("r01_23",1),null,{})
	r.resolve_card(CardInstance.new("r01_28"),null,{})
	b = s.player.block
	_equip(r,1,"barrel")
	_check(s.player.block == b + 6 and r.preview(gun,target).damage == 19,"能力首装加格挡、平稳首枪叠加")
	d.ammo = 0
	s.draw_pile.append(CardInstance.new("r01_02"))
	hand_size = s.hand.size()
	_equip(r,2,"barrel")
	_check(d.ammo == 1 and s.hand.size() == hand_size + 1 and s.player.block == b + 6,"工位仅在新件顶替旧件触发")
	r.resolve_card(CardInstance.new("r01_22",1),null,{})
	d.ammo = 0
	s.draw_pile.append(CardInstance.new("r01_02"))
	hand_size = s.hand.size()
	r.resolve_card(gun,target,{})
	_check(d.ammo == 1 and s.hand.size() == hand_size + 1,"升级雨声首次应急射击后补弹与抽牌")

func _controller_flow() -> void:
	var run := RunState.new()
	run.flags = {"chassis_cards":true, "runner_edition":2}
	run.character_class = STS.CharacterClass.IRONCLAD
	run.max_hp = 80
	run.hp = 80
	run.rng = RunRngSuite.new("RUNNER01")
	for i: int in range(10):
		run.master_deck.append(CardInstance.new("r01_01"))
	var h := CombatController.new()
	add_child(h)
	_check(h.start_combat(run,"two_louse",true),"正常控制器可启动 01 战斗")
	var s: CombatState = h.state
	var d: Dictionary = s.runner_data
	var work := CardInstance.new("r01_17",1)
	s.hand.append(work)
	var rng: Dictionary = s.card_random_rng.to_dict()
	var initial_energy: int = s.player.energy
	_check(not h.play_card(work,-1,{"slot":["barrel"],"part":["r01_part_01_barrel"]}),"拒绝选择已在待装位的配件")
	_check(s.hand.has(work) and s.player.energy == initial_energy and s.card_random_rng.to_dict() == rng,"无效确认保留手牌、费用及随机流")
	_check(h.play_card(work,-1,{"slot":["skip"]}) and s.card_random_rng.to_dict() != rng,"控制器提交调件后推进随机流")
	var barrel: CardInstance = h.get_ready_parts()[0]
	_check(DamageCalc.get_live_card_cost(barrel,s) == 0 and h.play_card(barrel),"待装位可以零费装入")
	_check(s.player.energy == initial_energy and d.installed.barrel == barrel.def_id and not s.get_all_combat_cards().has(barrel) and not s.exhaust_pile.has(barrel),"独立配件不进入任一牌堆")
	var gun: CardInstance = s.hand[0]
	var enemy: EnemyCombatant = s.enemies[0]
	enemy.hp = 100
	enemy.max_hp = 100
	enemy.block = 7
	enemy.powers.clear()
	var preview: Dictionary = DamageCalc.preview_card_values(gun,s,enemy)
	_check(preview.damage == 10 and h.play_card(gun,0) and enemy.hp == 93 and enemy.block >= 4,"正式预览与实战穿透一致")
	h.free()
