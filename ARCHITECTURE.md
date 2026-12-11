# 《垂直城塞 / 巴别塔》Godot 4.7 架构规范

- **引擎版本**：Godot 4.7 (`Forward Plus`, `config_version=5`)
- **逻辑分辨率**：`1920 × 1080`（默认窗口 `1280 × 720`，`stretch/mode="canvas_items"`，`stretch/aspect="expand"`）
- **主场景**：`res://scenes/main.tscn`
- **语言**：官方风格**简体中文**（全局 `SystemFont` 中文字体回退链，macOS / Linux / Windows 零方块）
- 前端 Mock 数据和所有面向玩家的文案、命名均以《垂直城塞 / 巴别塔》世界观为准。[世界观基准](WORLDVIEW.md)
- 事件、遗物与针剂、卡牌风味、楼层独白和通讯器对话遵循项目的[叙事系统规范](NARRATIVE_SYSTEM.md)。

---

## 1. 目录结构与模块职责

```text
sljt/
├── project.godot                     # 工程配置与 Autoload 注册
├── ARCHITECTURE.md                   # 本文档（唯一契约权威源）
├── scenes/
│   ├── main.tscn                     # 根控制器（切换各屏幕、挂载顶栏/地图/弹窗/Tooltip 层）
│   └── ...                           # 战斗/地图/菜单/角色选择/事件/商店/营火/宝箱/结算场景
├── scripts/
│   ├── core/                         # [已落地] 核心框架与 Autoload 单例
│   │   ├── enums.gd                  # class_name STS（全部枚举、中文名、配色、A0-A20 规则）
│   │   ├── rng.gd                    # class_name SpireRng（sfc32 确定性可序列化 RNG）
│   │   ├── run_rng_suite.gd          # class_name RunRngSuite（13 条独立随机流）
│   │   ├── run_state.gd              # class_name RunState（完整局内状态 + to_dict/from_dict）
│   │   ├── theme_factory.gd          # class_name ThemeFactory（深色尖塔 UI 主题 + 中文字体）
│   │   ├── event_bus.gd              # Autoload: EventBus
│   │   ├── game_settings.gd          # Autoload: GameSettings
│   │   ├── data_registry.gd          # Autoload: DataRegistry
│   │   ├── save_manager.gd           # Autoload: SaveManager
│   │   └── run_manager.gd            # Autoload: RunManager
│   ├── models/                       # [已落地] 纯 RefCounted 数据模型
│   │   ├── card_def.gd               # class_name CardDef
│   │   ├── card_instance.gd          # class_name CardInstance
│   │   ├── relic_def.gd              # class_name RelicDef
│   │   ├── potion_def.gd             # class_name PotionDef
│   │   ├── power_def.gd              # class_name PowerDef
│   │   ├── enemy_def.gd              # class_name EnemyDef
│   │   ├── intent_data.gd            # class_name IntentData
│   │   ├── event_def.gd              # class_name EventDef
│   │   └── map_node_data.gd          # class_name MapNodeData
│   ├── data/                         # 静态内容表（DataRegistry 启动时自动发现加载）
│   │   ├── powers_data.gd
│   │   ├── cards_ironclad.gd
│   │   ├── cards_silent.gd
│   │   ├── cards_defect.gd
│   │   ├── cards_watcher.gd
│   │   ├── cards_colorless.gd
│   │   ├── cards_curse_status.gd
│   │   ├── relics_data.gd            # 或拆分为 starter_common / uncommon_rare / boss_shop
│   │   ├── potions_data.gd
│   │   ├── enemies_act1.gd .. act4.gd# 或 enemies_data.gd
│   │   ├── encounters_data.gd
│   │   ├── events_data.gd
│   │   └── neow_data.gd
│   ├── combat/                       # 战斗状态机、伤害管线、效果解释器、充能球、姿态、怪物 AI
│   ├── map/                          # 隐藏房间网格、奖励及商店生成器
│   ├── ui/                           # 全部 UI 界面与组件控制器
│   ├── audio/                        # SfxManager / BgmManager（程序化合成/音频播放）
│   └── visuals/                      # 程序化角色/怪物/卡牌立绘、粒子与特效
├── shaders/                          # 2D 视觉着色器（辉光、受击闪白、水墨/烟雾、卡面金属感）
└── tests/                            # Headless 自动化测试脚本
```

---

## 2. GDScript 2.0 严格编码规范（全员必守）

1. **Autoload 禁止同名 `class_name`**：`EventBus` / `GameSettings` / `DataRegistry` / `SaveManager` / `RunManager` / `SfxManager` 均 `extends Node` 且不写 `class_name`。
2. **禁止对 `Variant` 使用 `:=`**：从 `Dictionary.get()`、`dict[k]`、`Array[i]`、`JSON.parse_string()`、`load()`、`rng.pick()` 读取时，必须显式声明类型并转换：
   ```gdscript
   var hp: int = int(d.get("hp", 0))
   var card: CardDef = DataRegistry.get_card("strike_r")
   ```
3. **禁止直接将无类型 `Array` 赋值给类型化 `Array[T]`**：必须逐项遍历 `append()`，避免 Godot 4 运行时类型赋值崩溃。
4. **严格无环依赖**：
   `STS` -> `SpireRng` -> `RunRngSuite` -> `scripts/models/*` -> `RunState` / `ThemeFactory` -> `EventBus` -> `GameSettings` -> `DataRegistry` -> `SaveManager` -> `RunManager` -> 业务模块。
5. **所有整数除法若有意向下取整**，请添加 `@warning_ignore("integer_division")`。
6. **避免 64 位有符号整数溢出**：位运算统一限定在 `0xFFFFFFFF` 32 位无符号范围内。

### F01 地点与融合遭遇

- 新行动在 F01 配给完成后进入 `region_map`。地点目录决定可达性，点击发送 `location_travel_requested`；`RunState.travel` 保存当前位置、待抵达地点、途中停留及进入内通道的状态。抵达第一场巡检时接入既有房间战斗。内通道仍使用既有房间推进。旧档的地点入口使用 `location_selected`。
- `RunState.locations` 按地点和人物 ID 保存交谈、离开和遭遇结果。`open_location_id` 恢复打开的地点和已选中的人物。区域回访不改房间推进坐标、访问列表和 RNG。
- `current_room_data.dialogue_encounter` 保存同一场遭遇的定力、最近发言回合和回应。稳定行动节点随原 `runner_checkpoint` 存档。对话花费战斗能量，交涉结束通过 `combat_ended` 的 `stats.dialogue_resolution` 传回结果，现有胜负旗标仍描述物理战斗。
- 地点后果和奖励同时进入一次存档。奖励沿用 `rewards.items[].claimed`。读档先恢复房间的待领奖页面，再按既有流程离开。
- `RunState.san` 保存 0 至 100 的数值。缺字段的存档按 `character_class` 取起点。认知别名和颜色是表现层数据。

---

## 3. Autoload 单例与核心接口

### 当前已在 `project.godot` 注册的 Autoload（按初始化顺序）

| 名称 | 路径 | 职责 |
|---|---|---|
| `EventBus` | `res://scripts/core/event_bus.gd` | 全局信号总线 |
| `GameSettings` | `res://scripts/core/game_settings.gd` | `user://settings.json` 与 `user://run_history.json` 读写、音量/快进/进阶解锁 |
| `DataRegistry` | `res://scripts/core/data_registry.gd` | 静态数据注册表（动态检测加载 `scripts/data/*.gd`，缺失不崩溃） |
| `SaveManager` | `res://scripts/core/save_manager.gd` | `user://current_run.json` 原子存档（`.tmp` -> rename + `.bak` 回退 + 规范化 MD5 校验） |
| `RunManager` | `res://scripts/core/run_manager.gd` | 局内总控（持有 `run: RunState`，管理牌组/遗物/药水/金币/生命/钥匙/地图推进/计分） |

> **后续整合注册说明（音频模块）**：为避免在 `scripts/audio/` 落地前破坏 Godot headless 解析检查，`project.godot` 暂未注册 `SfxManager` / `BgmManager`。待 `art-audio` 创建 `res://scripts/audio/sfx_manager.gd`（及可选 `bgm_manager.gd`）后，在整合步骤向 `project.godot` 的 `[autoload]` 追加：
> ```ini
> SfxManager="*res://scripts/audio/sfx_manager.gd"
> ```
> 业务与 UI 代码推荐优先通过 `EventBus.sfx_requested.emit(sfx_id, params)` 与 `EventBus.bgm_requested.emit(track_id, fade_sec)` 触发音频，实现零耦合。

### 关键方法签名速查

#### `GameSettings`
- `master_volume: float`, `sfx_volume: float`, `bgm_volume: float`, `fast_mode: bool`, `screen_shake: bool`, `confirm_end_turn: bool`, `show_card_hotkeys: bool`, `fullscreen: bool`
- `unlocked_ascension: Dictionary`（默认 4 职业均为 `20`）
- `get_anim_scale() -> float`（`fast_mode` 为 `0.45`，否则 `1.0`）
- `get_effective_sfx_volume() -> float`, `get_effective_bgm_volume() -> float`
- `apply_audio_volumes() -> void`, `apply_fullscreen(enable: bool) -> void`
- `get_unlocked_ascension(char_class: int) -> int`, `get_last_ascension(char_class: int) -> int`
- `set_last_selection(char_class: int, ascension: int) -> void`
- `record_victory(char_class: int, ascension: int, heart_killed: bool = false) -> void`
- `save_settings() -> bool`, `load_settings() -> bool`, `reset_to_defaults() -> void`
- `load_run_history() -> Array[Dictionary]`, `append_run_history(entry: Dictionary) -> bool`, `clear_run_history() -> bool`, `get_aggregate_stats() -> Dictionary`

#### `DataRegistry`
- 注册：`register_card(item)`, `register_cards(list)`, `register_relic(item)`, `register_relics(list)`, `register_potion(item)`, `register_potions(list)`, `register_power(item)`, `register_powers(list)`, `register_enemy(item)`, `register_enemies(list)`, `register_encounter(id, dict)`, `register_encounters(map_or_list)`, `register_event(item)`, `register_events(list)`, `register_neow_option(id, dict)`, `register_neow_options(map_or_list)`, `register_keyword(kw_cn, title, body)`（均同时支持 `*Def` 实例或 `Dictionary`）。
- 查询与创建：
  - `get_card(id: String) -> CardDef`, `has_card(id: String) -> bool`
  - `create_card_instance(id: String, upgrade_level: int = 0) -> CardInstance`
  - `get_cards_filtered(color = -1, rarity = -1, card_type = -1, exclude_special = false, exclude_healing = false) -> Array[CardDef]`
  - `get_reward_card_pool(char_class: int, rarity: int = -1) -> Array[CardDef]`
  - `get_colorless_pool(rarity: int = -1, exclude_special: bool = true) -> Array[CardDef]`
  - `get_curse_pool(exclude_special: bool = true) -> Array[CardDef]`
  - `get_relic(id: String) -> RelicDef`, `get_relics_by_tier(tier, char_class = -1, act = -1, exclude_ids = [], owned_relics = []) -> Array[RelicDef]`
  - `get_potion(id: String) -> PotionDef`, `get_potions_filtered(rarity = -1, char_class = -1) -> Array[PotionDef]`
  - `get_power(id: String) -> PowerDef`
  - `get_enemy(id: String) -> EnemyDef`, `get_enemies_by_act(act: int, category: int = -1) -> Array[EnemyDef]`
  - `get_encounter(id: String) -> Dictionary`, `get_encounters_by_pool(act: int, pool: String) -> Array[Dictionary]`, `get_boss_ids_for_act(act: int) -> Array[String]`
  - `get_event(id: String) -> EventDef`, `get_eligible_events(act, floor_num, gold, hp_pct, owned_relics, seen_events, shrine_only = false, non_shrine_only = false) -> Array[EventDef]`
  - `get_neow_option(id: String) -> Dictionary`, `get_neow_options_by_category(category: String) -> Array[Dictionary]`
  - `get_keyword_tooltip(keyword_cn: String) -> Dictionary`, `extract_keywords_from_text(text_cn: String) -> Array[Dictionary]`
  - `reload_all() -> void`, `get_registry_summary() -> Dictionary`

#### `SaveManager`
- `save_path: String = "user://current_run.json"`（单元测试可临时重定向）
- `has_save() -> bool`, `save_run(run_state: RunState) -> bool`, `load_run() -> RunState`, `get_save_preview() -> Dictionary`, `delete_save() -> bool`

#### `RunManager`
- 属性：`run: RunState`, `is_run_active: bool`
- 局管理：`start_new_run(char_class, ascension = 0, seed_str = "", auto_save = true) -> RunState`, `continue_run() -> RunState`, `save_current_run() -> bool`, `abandon_run() -> void`, `finish_run(victory, heart_defeated = false, killed_by = "") -> Dictionary`
- 牌组：`add_card_to_deck(card_or_id, upgrade_level = 0, apply_relic_hooks = true) -> CardInstance`, `remove_card_from_deck(card_or_uid, count_as_shop_remove = false, force = false) -> bool`, `can_remove_card(card: CardInstance) -> bool`, `upgrade_card_in_deck(card_or_uid, levels = 1) -> bool`, `transform_card_in_deck(card_or_uid, upgraded = false) -> CardInstance`, `sync_card_misc_to_master(master_uid, new_misc_value) -> void`, `upgrade_master_card_by_uid(master_uid, levels = 1) -> bool`, `get_upgradeable_deck_cards() -> Array[CardInstance]`, `get_removable_deck_cards() -> Array[CardInstance]`
- 遗物：`add_relic(relic_id, apply_pickup_effects = true) -> bool`, `remove_relic(relic_id) -> bool`, `has_relic(relic_id) -> bool`, `get_relic_counter(relic_id, default_val = -1) -> int`, `set_relic_counter(relic_id, value) -> void`, `increment_relic_counter(relic_id, delta = 1) -> int`
- 药水：`add_potion(potion_id) -> int`, `remove_potion(slot_index) -> String`, `add_potion_slots(delta) -> void`, `has_potion(potion_id) -> bool`, `find_potion_slot(potion_id) -> int`
- 资源与钥匙：`modify_gold(delta, is_shop_spend = false) -> int`, `heal_player(amount, in_combat = false) -> int`, `damage_player_outside_combat(amount, source_name = "事件", auto_finish_on_death = false) -> int`, `try_revive_player() -> bool`, `increase_max_hp(amount, also_heal = true) -> void`, `decrease_max_hp(amount) -> void`, `grant_key(key_type: int) -> bool`
- 保底概率：`record_card_rarity_roll(rarity: int) -> void`, `roll_card_rarity(is_elite = false, is_boss = false) -> int`, `roll_potion_drop() -> bool`
- 地图与跨幕：`enter_map_node(node_pos: Vector2i, auto_save = true) -> MapNodeData`, `advance_to_next_act(auto_save = true) -> bool`
- 计分与战绩：`calculate_score(victory = false, heart_defeated = false) -> int`, `calculate_score_breakdown(victory = false, heart_defeated = false) -> Dictionary`, `record_run_history(victory: bool) -> Dictionary`

### 地图生成器接口契约（`res://scripts/map/map_generator.gd`）
`RunManager` 在开局和升至下一座命名楼层时生成该层的地图。
```gdscript
static func generate_tower_floor(
	floor_number: int,
	ascension: int,
	rng: SpireRng,
	spawn_burning_elite: bool = false
) -> Array[MapNodeData]
```
返回扁平 `Array[MapNodeData]`。每座命名楼层有 2 列 × 10 排，南侧两个出口通向该层同一场首领战。每排从两间房中走一间或两间。包含首领时，直达路线 11 间，约半数行横移的常规路线 16 间，完整探索 21 间。地图仅显示足迹和当前可达的相邻格。旧行动继续使用 `generate_act_map` 和已经保存的路线。

带有 `is_grid_entrance` 入口标记的地图使用网格规则。界面用 `RunState.visited_nodes` 画足迹，用 `get_available_next_nodes()` 画可选房型，移动时由 `RunManager.enter_map_node()` 再次校验。每个新楼层分配五个不同的事件门，包含交易和见闻，末排提供补给机会。生成 F01–F12 地图时，见闻门从本层的 25 个故事中等概率选一个，通过 `story_event_id` 保存并显示门牌。故事使用独立的楼层种子。继续行动时恢复已选事件和阅读页，旧存档中的事件 ID 仍能读取。[楼层事件目录](scripts/data/floor_event_catalog.gd)

新行动在 F00 藏身处从连击、蓄力、防反、续航中选择流派。每套包含被动、两张核心牌和一张充能终结技。锁定随卡牌实例保存，可升级。流派数据与火、冰、电、爆、虚空、奥术牌定义见 `scripts/data/element_cards.gd`，战斗结算见 `scripts/combat/element_rules.gd`。重铸后的元素保存在 `CardInstance.element_override`。

---

## 4. `scripts/data/*.gd` 数据脚本加载契约

推荐使用统一的静态注册入口（`DataRegistry` 启动时自动调用）：
```gdscript
extends RefCounted

static func register(registry: Node) -> void:
	registry.register_cards([
		{
			"id": "strike_r",
			"name_cn": "打击",
			"name_en": "Strike",
			"color": STS.CardColor.RED,
			"type": STS.CardType.ATTACK,
			"rarity": STS.CardRarity.BASIC,
			"target": STS.CardTarget.ENEMY,
			"cost": 1,
			"base_damage": 6,
			"up_damage": 3,
			"description_cn": "造成 !D! 点伤害。",
			"effects": [{"op": "damage", "amount": "!D!"}],
			"special_tags": ["strike", "starter"],
		},
	])
```
`DataRegistry` 也兼容 `static func register_all(registry: Node)` 或 `static func get_cards()` / `get_relics()` / `get_potions()` / `get_powers()` / `get_enemies()` / `get_encounters()` / `get_events()` / `get_neow_options()`。

### 初始牌组与初始遗物 ID 约定（与 `STS` 严格一致）
- **铁甲战士** (`IRONCLAD`): 遗物 `burning_blood`；牌组 5×`strike_r`, 4×`defend_r`, 1×`bash`
- **静默猎手** (`SILENT`): 遗物 `ring_of_the_snake`；牌组 5×`strike_g`, 5×`defend_g`, 1×`survivor`, 1×`neutralize`
- **故障机器人** (`DEFECT`): 遗物 `cracked_core`；牌组 4×`strike_b`, 4×`defend_b`, 1×`zap`, 1×`dualcast`
- **观者** (`WATCHER`): 遗物 `pure_water`；牌组 4×`strike_p`, 4×`defend_p`, 1×`eruption`, 1×`vigilance`
- **A10+ 进阶诅咒**：`ascenders_bane`
- **不可移除诅咒**：`ascenders_bane`, `curse_of_the_bell`, `necronomicurse`

### 战斗前端的角色与卡牌表现契约

前端用两张索引查数据。角色实例的 `unitAssetId` 找到主角外观，出牌实例的 `CardInstance.def_id` 找到卡牌表现。卡牌升级或换人施放时仍可复用同一条表现配置。

| 起始主角 | 资产 ID | 流派与服装 | primary | secondary |
|---|---|---|---|---|
| S-01 | `characters.s_01` | 枪械 · 瓷白亮黄风衣 | `#E9E8ED` | `#F5D900` |
| M-21 | `characters.m_21` | 机械 · 鎏金炭黑长裙 | `#DEAF4C` | `#29262D` |
| S-07 | `characters.s_07` | 冷兵器 · 绯红橙黑短打 | `#CD3943` | `#F38836` |

**CharacterSpriteConfig** 包含角色 ID、流派、双配色、画布尺寸、足底轴点、两个挂点及五个固定槽位。卡框色带和能量球核心取当前主角的 primary，卡框饰边和球壳取 secondary。特效层按配方从施法者取色，M-21 的深色适合描边，S-07 的黑底取通用炭黑。每槽引用一至两张同画幅 PNG。单图待机可做轻微呼吸，双图待机以 3–4 fps 循环。施法结束回到 idle，受击事件触发 hurt。死亡时优先播放可选的顶层 down，缺省时定格 hurt 并灰化。[角色 Schema 与三名主角的完整配置示例](docs/schemas/character_sprite.schema.json)

**角色专属插画**使用黑曜黑与灰白的斜切几何背景、角色强调色和细线动漫人物。大号角色编号位于肩后，前景色带掠过衣缘。S-01 使用信号黄，M-21 使用鎏金，S-07 使用安全橙红。攻击牌以战斗动作表现职业，技能和能力牌沿用各自的性格分镜。[官方英文生图模板、角色参数和两种构图](docs/art-direction/golden-style.md)

选人海报位于 `assets/characters/heroes/<角色目录>/poster.png`，使用 3:4 竖幅全身或七分身。战斗、牌组、奖励和商店使用 `assets/cards/illustrations/<角色目录>/` 中的 4:3 横幅画稿，由 `CardArtDrawer.ILLUSTRATIONS` 按卡牌 ID 登记。战斗手牌插画窗为 176 × 132；升级和属性重铸复用同一幅画。

**CardPresentationConfig** 的三个字段分别交给三个播放器。例如点射为 `attack_light / recoil / bullet_tracer`。姿态播放器切到施法者的轻击图，特效播放器先取枪口位置，再由位移播放器沿朝向反向微退并归位。换成电弧弹时，只需让新卡条目的 `vfxId` 指向 `electric_arc`。姿态切换本身保持站位，`lunge` 才驱动向目标的短突进。[卡牌表现表 Schema 与配表示例](docs/schemas/card_presentations.schema.json)

**事件与挂点。** 适配器从 `card_played(card_instance, target_index)` 读取出牌实例并启动一次姿态。群攻、随机目标和多段攻击依照战斗结果给出的实际目标与拍次播放。配方可在施法者 `attackAnchor` 播发射层、在它到目标 `hitAnchor` 的连线上播轨迹、在目标处播命中层。挂点以原图左上为原点归一化，采样时随贴图镜像、缩放与位移。群攻同拍共用一次发射，自身护盾落在施法者的 `hitAnchor`，无目标装填只播施法者层。Schema 校验字段和取值，资产导入另需检查帧文件、画布尺寸和全局特效引用。[配方格式与挂点示例](docs/superpowers/specs/2026-12-07-vertical-city-presentation-design.md#cardpresentationconfig--每张卡三项)

---

## 5. 标准效果指令 Schema（`content-cards` / `content-world` / `combat-engine` 100% 对齐）

每条效果指令是一个 `Dictionary`，必填键为 `"op": String`（指令名）。

### 5.1 通用数值引用与目标约定
- **动态数值引用**（`amount` / `hits` / `count` / `block` 等字段既可填 `int`/`float`，也可填以下令牌字符串，由战斗解释器按当前卡牌/药水动态求值）：
  - `"!D!"`：卡牌当前基础伤害（`def.get_damage(up) + card.combat_damage_bonus`；受力量/虚弱/易伤/愤怒/神格管线修正）
  - `"!B!"`：卡牌当前基础格挡（`def.get_block(up) + card.combat_block_bonus`；受敏捷/脆弱/无法格挡管线修正）
  - `"!M!"`：卡牌 `def.get_magic(up) + card.combat_magic_bonus`
  - `"!M2!"`：卡牌 `def.get_magic2(up)`
  - `"!H!"`：卡牌 `def.get_hits(up)`
  - `"!X!"`：X 费牌实际消耗的能量值（受 `chemical_x` 化学物X 自动 `+2`）
  - `"!P!"`：药水当前效能（`potion_def.get_potency(has_sacred_bark)`）
  - `"!MISC!"`：卡牌持久 `card.misc_value`（遗传算法、仪式匕首等）
- **通用 `"target"` 字段**（省略时由 `op` 默认）：
  - `"target"`（玩家选定敌人 / 敌方招式默认指玩家）
  - `"self"`（施放者自身）
  - `"player"`（显式指定玩家）
  - `"all_enemies"`（所有存活敌人）
  - `"random_enemy"`（随机存活敌人）
  - `"lowest_hp_enemy"`（当前生命最低的存活敌人）
  - `"all"`（玩家 + 所有敌人）

### 5.2 完整 `op` 指令一览

#### 伤害类
| `op` | 关键字段 | 说明 |
|---|---|---|
| `damage` | `amount`, `hits`(默认1), `target`(默认`"target"`), `pierce_block`(bool), `is_hp_loss`(bool), `str_mult`(int,默认1,如重刃), `vfx`(String), `on_unblocked`(Array), `on_fatal`(Array) | 对单体造成攻击伤害（或 `is_hp_loss: true` 直接流失生命） |
| `damage_all` | `amount`, `hits`(默认1), `is_hp_loss`(bool), `vfx`(String), `on_unblocked`(Array), `on_fatal`(Array) | 对所有存活敌人造成伤害 |
| `damage_random` | `amount`, `hits`(默认1), `vfx`(String), `on_fatal`(Array) | 每次命中独立随机选取一名存活敌人（如剑柄/弹跳/闪电/暴风雪等） |
| `damage_per_X` | `source`(String), `per`(int/token,默认1), `base`(int/token,默认0), `target`(默认`"target"`), `all_enemies`(bool), `filter`(Dictionary) | 按数量动态算伤；`source` 支持：`player_block`（全身撞击）, `strikes_in_deck`（完美打击）, `exhaust_count`（恶魔/灰烬）, `hand_count`, `draw_count`, `discard_count`, `skills_in_hand`, `attacks_played_turn`（终结技）, `cards_played_turn`, `cards_played_combat`, `orbs_channeled_combat`（暴风雪 `frost_channeled` / 雷霆 `lightning_channeled`）, `unique_orbs`（弹幕/汇集）, `orb_count`, `energy_spent`, `enemy_count`, `power_stacks`（需 `power_id`）, `gold`, `missing_hp`, `curses_in_deck`, `hp_loss_count` |

#### 格挡类
| `op` | 关键字段 | 说明 |
|---|---|---|
| `block` | `amount`, `target`(默认`"self"`), `unmodified`(bool,默认false,能力/遗物/药水设true不受敏捷脆弱影响) | 获得格挡 |
| `gain_block_per_X` | `source`(String), `per`(int/token), `base`(int/token,默认0), `filter`(Dictionary) | 按数量动态获得格挡（`source` 同 `damage_per_X`，另支持 `exhausted_now` 二次呼吸/火焰契约、`discarded_now`、`cards_in_hand`、`enemy_count`、`unique_orbs`、`frost_channeled`、`attacks_in_hand`、`non_attacks_in_hand`） |
| `double_block` | `mult`(int,默认2), `target`(默认`"self"`) | 格挡翻倍（巩固 Entrench） |

#### 能力 / 状态（Power）类
| `op` | 关键字段 | 说明 |
|---|---|---|
| `apply_power` | `power_id`(String), `amount`(int/token), `target`(默认按 Buff->`"self"`, Debuff->`"target"`), `temp_lose_at_end_turn`(bool) | 施加 Buff/Debuff（Debuff 自动检查人工制品 `artifact`） |
| `apply_power_all` | `power_id`(String), `amount`(int/token), `target`(默认`"all_enemies"`) | 对全体敌人施加能力 |
| `apply_power_random` | `power_id`(String), `amount`(int/token), `hits`(int/token,默认1) | 随机施加多次（如弹跳药瓶 Bouncing Flask） |
| `remove_debuffs` | `target`(默认`"self"`) | 清除全部 Debuff（橙色药丸、药水等） |
| `remove_power` | `power_id`(String), `target`(默认`"self"`) | 移除指定能力 |
| `double_strength` | `mult`(int,默认2), `target`(默认`"self"`) | 力量翻倍（突破极限 Limit Break） |
| `double_poison` | `mult`(int,默认2,升级3), `target`(默认`"target"`) | 中毒翻倍/三倍（催化剂 Catalyst） |
| `trigger_poison` | `target`(默认`"target"`), `times`(int,默认1) | 立即结算中毒伤害 |

#### 抽牌 / 弃牌 / 消耗 / 牌堆操作类
| `op` | 关键字段 | 说明 |
|---|---|---|
| `draw` | `amount`(int/token) | 抽牌（尊重无法抽牌 `no_draw` 与手牌上限 10） |
| `discard_choose` | `amount`(int/token), `min_select`(int,可选), `any_number`(bool), `then`(Array) | 玩家选择弃牌（可经 `then` 读取 `discarded_now` 数量，如赌博筹码/计算下注） |
| `discard_random` | `amount`(int/token), `all`(bool) | 随机弃牌（或 `all: true` 弃光手牌） |
| `exhaust_choose` | `amount`(int/token), `min_select`(int,可选), `any_number`(bool), `then`(Array) | 玩家选择消耗手牌（如燃烧契约/纯净/回收 `recycle`） |
| `exhaust_random` | `amount`(int/token) | 随机消耗手牌（如坚毅 True Grit） |
| `exhaust_hand` | `per_card_effects`(Array) | 消耗全部手牌（如恶魔之焰 Fiend Fire） |
| `exhaust_non_attack` | `per_card_effects`(Array) | 消耗手中所有非攻击牌（如重振精神 Second Wind / 断魂斩 Sever Soul） |
| `fetch_pile_choose` | `pile`(`"draw"`/`"discard"`/`"exhaust"`), `amount`(int/token,默认1), `to_pile`(默认`"hand"`), `filter_type`(int,可选), `cost_zero_turn`(bool), `upgrade`(bool) | 从指定牌堆选牌取出（如搜寻 Seek、全息影像 Hologram、发掘 Exhume、秘密武器/技法） |
| `put_on_draw_choose` | `from_pile`(`"hand"`/`"discard"`), `amount`(int/token,默认1), `position`(`"top"`/`"bottom"`/`"random"`) | 将手牌/弃牌堆选牌放回抽牌堆（如武装准备、头槌 Headbutt、预谋、全神贯注） |
| `play_top_draw` | `amount`(int/token,默认1), `exhaust`(bool,默认false) | 打出抽牌堆顶部牌（如浩劫 Havoc、混乱药水/Mayhem） |
| `scry` | `amount`(int/token) | 预见抽牌堆顶 X 张并可选弃置（触发 `nirvana` / `weave` / `golden_eye`） |

#### 能量 / 生命 / 金币类
| `op` | 关键字段 | 说明 |
|---|---|---|
| `gain_energy` | `amount`(int/token) | 立即获得能量 |
| `gain_energy_next_turn` | `amount`(int/token) | 下回合获得能量（施加 `energized` 或等效状态） |
| `multiply_energy` | `mult`(int,默认2) | 当前能量翻倍（双倍能量 Double Energy） |
| `heal` | `amount`(int/token), `target`(默认`"self"`), `pct_max_hp`(float,可选) | 回复生命（玩家受 `mark_of_the_bloom` / `magic_flower` 影响） |
| `lose_hp` | `amount`(int/token), `target`(默认`"self"`) | 直接失去生命（绕过格挡，受 `tungsten_rod` 与 `rupture` / `self_forming_clay` 触发） |
| `increase_max_hp` | `amount`(int/token) | 永久提升最大生命（如狂宴 Feed） |
| `gain_gold` | `amount`(int/token) | 获得金币（如贪婪之手 Hand of Greed，受 `ectoplasm` / `bloody_idol` 影响） |

#### 生成 / 升级 / 复制 / 发现卡牌类
| `op` | 关键字段 | 说明 |
|---|---|---|
| `add_card_hand` | `card_id`(String), `amount`(int/token,默认1), `upgraded`(bool), `cost_zero_turn`(bool), `cost_zero_combat`(bool), `ethereal`(bool), `exhaust`(bool) | 生成卡牌至手牌（如小刀 `shiv`、奇迹 `miracle`、安全 `safety`、惩击 `smite`；超出 10 张进弃牌堆） |
| `add_card_draw` | `card_id`(String), `amount`(int/token,默认1), `position`(`"random"`/`"top"`/`"bottom"`), `upgraded`(bool) | 生成卡牌至抽牌堆（如洞见 `insight`、晕眩 `dazed`、伤口 `wound`、虚空 `void`） |
| `add_card_discard` | `card_id`(String), `amount`(int/token,默认1), `upgraded`(bool) | 生成卡牌至弃牌堆（如灼伤 `burn`、黏液 `slimed`、愤怒 `anger`） |
| `upgrade_hand_choose` | `amount`(int/token,默认1) | 选择升级手牌（如武装 Armaments） |
| `upgrade_hand_all` | — | 升级全部手牌（如武装+ / 祝福药水） |
| `upgrade_hand_random` | `amount`(int/token,默认1) | 随机升级手牌 |
| `upgrade_all_combat` | — | 升级本场战斗全部卡牌（神化 Apotheosis） |
| `discover_card` | `pool`(`"class"`/`"colorless"`/`"attack"`/`"skill"`/`"power"`/`"any_class"`), `choices`(int,默认3), `amount`(int,默认1), `cost_zero_turn`(bool), `upgraded`(bool), `to_pile`(默认`"hand"`) | 3 选 1 发现牌（发现、外国影响、攻击/技能/能力药水等） |
| `copy_card` | `source`(`"choose_hand"`/`"self"`), `amount`(int/token,默认1), `filter_types`(Array[int]), `to_pile`(`"hand"`/`"discard"`/`"draw"`), `next_turn`(bool) | 复制卡牌（双重挥舞 Dual Wield、梦魇 Nightmare、愤怒） |

#### 充能球（故障机器人）与姿态/真言（观者）类
| `op` | 关键字段 | 说明 |
|---|---|---|
| `channel_orb` | `orb_type`(int `STS.OrbType` 或 `"lightning"`/`"frost"`/`"dark"`/`"plasma"`/`"random"`), `amount`(int/token,默认1) | 生成充能球 |
| `evoke_orb` | `times`(int/token,默认1), `remove`(bool,默认true), `index`(int,默认0 最右侧) | 激发充能球（双重释放为 `times: 2` 同一颗球激发两次再移除，`keep_orb` 模式用 `times` 多次触发后移除） |
| `evoke_all_orbs` | — | 依次激发所有充能球（聚变/裂变 `fission`） |
| `add_orb_slot` | `amount`(int/token,默认1) | 增加充能球槽位（上限 10） |
| `remove_orb_slot` | `amount`(int/token,默认1) | 移除充能球槽位（吞噬 Consume） |
| `change_stance` | `stance`(int `STS.StanceType` 或 `"none"`/`"calm"`/`"wrath"`/`"divinity"`) | 切换姿态（自动触发离平静 +2 能量、入神格 +3 能量、心灵堡垒/疾风连击等） |
| `gain_mantra` | `amount`(int/token) | 获得真言（满 10 自动进入神格） |

#### 回合 / 敌人特殊 / 通用扩展类
| `op` | 关键字段 | 说明 |
|---|---|---|
| `end_turn` | — | 立即结束玩家回合（如冥想 Meditate、总结 Conclude） |
| `skip_enemy_turn` | — | 跳过敌方回合（腾跃 Vault） |
| `split_enemy` | `spawn_ids`(Array[String]), `inherit_hp`(bool,默认true) | 史莱姆分裂 |
| `spawn_minion` | `enemy_id`(String), `count`(int,默认1), `slot`(int,可选) | 召唤爪牙（小刀、火炬头、铜球、地精等） |
| `steal_gold` | `amount`(int) | 窃贼/抢劫犯偷取金币（击杀返还） |
| `escape` | — | 逃离战斗（烟雾弹或窃贼逃跑） |
| `die` | `target`(默认`"self"`) | 立即死亡（自爆怪 Exploder、亵渎下回合死亡等） |
| `custom` | `handler`(String), `params`(Dictionary) | 少数高度特化机制的显式回调（如 `searing_blow`, `lesson_learned`, `ritual_dagger`, `genetic_algorithm`, `feed`, `brilliance`, `blasphemy`, `wish`, `stance_dance`, `judgement`, `pressure_points`, `claw`, `rampage`, `scrape`, `all_for_one`, `meteor_strike`, `grand_finale`, `corpse_explosion`, `malaise`, `fiend_fire`, `exhume`, `dropkick`, `heel_hook`, `fission`, `reprogram`, `omniscience`, `alpha_beta_omega`, `conjure_blade`, `deus_ex_machina`, `alchemize`, `smoke_bomb`, `entropic_brew`, `gamblers_brew`） |

#### 条件与循环包装指令
| `op` | 关键字段 | 说明 |
|---|---|---|
| `if_target_has_power` | `power_id`, `then`(Array), `else`(Array) | 如飞踢 Dropkick（目标易伤）、踵钩 Heel Hook（目标虚弱）、祸根 Bane（目标中毒） |
| `if_stance` | `stance`, `then`(Array), `else`(Array) | 如停顿 Halt、畏惧 Fear No Evil、内心平静 Inner Peace、愤慨 Indignation |
| `if_last_card_type` | `card_type`(int `STS.CardType`), `then`(Array), `else`(Array) | 如粉碎 Crush Joints、顺手牵羊 Follow-Up、圣洁 Sanctity |
| `if_enemy_intends_attack` | `then`(Array), `else`(Array) | 如观察弱点 Spot Weakness、化险为夷 Go for the Eyes、畏惧 Fear No Evil |
| `if_fatal` | `then`(Array), `ignore_minions`(bool,默认true) | 配合 `damage` 使用：击杀非爪牙触发 |
| `repeat_x` | `bonus`(int,默认0), `effects`(Array) | 按 `!X! + bonus` 重复执行（旋风斩、串刺、恶意、多重释放、暴风雨、集合） |

---

## 6. 遗物 `hooks` / 敌人 `moves` / 遭遇 / 事件 Schema

### 6.1 遗物 `hooks` 键名
- 战斗钩子：`on_combat_start`, `on_combat_start_post_draw`, `on_player_turn_start`, `on_player_turn_end`, `on_enemy_turn_start`, `on_card_play`, `on_attack_play`, `on_skill_play`, `on_power_play`, `on_card_exhaust`, `on_card_discard`, `on_shuffle`, `on_attacked`, `on_hp_loss`, `on_enemy_death`, `on_orb_channeled`, `on_stance_change`, `on_potion_use`, `on_victory`
- 局内钩子：`on_pickup`, `on_enter_room`, `on_rest`, `on_chest_open`, `on_shop_enter`, `on_card_added`
- 被动数值钩子：`passive: {"energy": 1, "draw_turn_1": 2, "draw_per_turn": 1, "orb_slots": 1, "vulnerable_mult": 1.75, "weak_mult": 0.60, "shop_discount": 0.5}`

### 6.2 敌人 `moves` 与 `encounters`
```gdscript
# EnemyDef.moves[move_id]
{
	"type": STS.IntentType.ATTACK_DEBUFF,
	"name_cn": "重击",
	"damage": 11,
	"a2_damage": 12,       # 普通A2 / 精英A3 / Boss A4 进阶伤害
	"hits": 1,
	"block": 0,
	"effects": [{"op": "apply_power", "power_id": "weak", "amount": 2, "target": "player"}],
	"a17_effects": [{"op": "apply_power", "power_id": "weak", "amount": 3, "target": "player"}],
}

# DataRegistry.encounters[enc_id]
{
	"id": "jaw_worm_1",
	"name_cn": "大颚虫",
	"act": 1,
	"pool": "easy",        # "easy" | "hard" | "elite" | "boss" | "event"
	"weight": 1.0,
	"enemies": ["jaw_worm"],
}
```

巴别塔的 `tower_floor` 把遭遇限制在指定楼层。每层有巡逻、联队、精英和首领四个条目，F12 另外配置进阶 20 追加战、公开接见与三份许可解锁的档案接见。事件中指名的遭遇继续按事件的 ID 启动。旧分支地图从省略 `tower_floor` 的遭遇池读取。

专属敌人依照 `move_cycle` 轮换招式。生命首次降到一半后，下一次宣布意图会从 `phase_cycle` 的第一招开始。`charge_moves` 列出可用麻痹中断的蓄力招式，`parry_moves` 列出带白菱形的攻击。首领条目的 `hint_cn` 和 `dialogue_cn` 显示在首领前厅。

### 6.3 事件 `EventDef.pages`

前传的楼层时钟、卡牌文本和事件交换字段见[叙事契约](NARRATIVE_SYSTEM.md#前后端数据契约)及其 [JSON Schema](docs/schemas/narrative.schema.json)。以下为运行时页面和效果结构。

F01《欠薪公告栏》采用以下页结构。正文之后可跟有序的 `voices`，每条用 `speakerTag` 标识声部。NARRATOR、八种器官及 SISYPHUS 的标签与徽记见[叙事系统](NARRATIVE_SYSTEM.md)。开场页可用 `notice_title_cn`、`notice_cn`、`notice_stamp_cn` 提供左侧公告的标题、正文和印章。事件顶层的 `story_floor` 按实际叙事楼层筛选，区别于沿途经过的房间数。示例节选自开场和其中一个结局。[事件源数据](scripts/data/events_data.gd) · [叙事与文本排版规范](NARRATIVE_SYSTEM.md)

```gdscript
"pages": {
	"intro": {
		"text_cn": "柴油渗透了纸。你能看见红色时代的工人还举着一根钢梁，三层通告盖住了他们的脸。",
		"voices": [
			{"speakerTag": "EYE", "text_cn": "你找不到那个财年的结算单。倒是那块直径四十米的石头，入账精确到秒。"},
		],
		"options": [
			{
				"label_cn": "把通讯器关掉一秒。",
				"sublabel_cn": "回复 8 HP",
				"effects": [{"op": "event_heal", "amount": 8}],
				"next_page": "silence",
			},
		],
	},
	"silence": {
		"text_cn": "你按住静音键。泵轴转了半圈。",
		"options": [{"label_cn": "收好通讯器，离开泵站。", "effects": [], "next_page": "leave"}],
	},
}
```

受限选项仍可设置 `condition`（如 `min_hp`、`has_upgradeable`）和 `disabled_reason_cn`。阅读栏用 `label_cn` 绘制动作、用 `sublabel_cn` 绘制行尾收益或代价。条件和效果均由事件结算层执行。

事件常用 `op`：`event_gain_gold`, `event_lose_gold`, `event_heal`, `event_heal_pct`, `event_lose_hp`, `event_lose_hp_pct`, `event_increase_max_hp`, `event_decrease_max_hp`, `event_add_card`, `event_add_curse`, `event_remove_card_choose`, `event_upgrade_card_choose`, `event_upgrade_random`, `event_transform_card_choose`, `event_duplicate_card_choose`, `event_add_relic`, `event_add_random_relic`, `event_remove_relic`, `event_add_potion`, `event_start_combat`, `event_custom`。

---

## 7. 动态描述占位符规范

| 载体 | 占位符 | 格式化方法 |
|---|---|---|
| `CardDef` | `!D!`（伤害）、`!B!`（格挡）、`!M!`（魔法值1）、`!M2!`（魔法值2）、`!H!`（段数） | `CardDef.format_description(up, dyn_d, dyn_b, dyn_m, dyn_m2, use_bbcode)`（增高绿 `#6be675`，降低红 `#f26d6d`） |
| `PotionDef` | `{potency}` / `!P!`（受 `sacred_bark` 翻倍） | `PotionDef.get_formatted_description(has_sacred_bark)` |
| `PowerDef` | `{amount}` / `{abs_amount}` | `PowerDef.get_formatted_description(amount)` |

---

## 8. 统一 `EventBus` 信号与异步选牌协议

完整信号定义见 [event_bus.gd](file:///Users/yu/youxi/sljt/scripts/core/event_bus.gd)，分组：
- **局生命周期**：`run_started`, `run_loaded`, `run_ended`, `run_abandoned`, `act_changed`, `floor_changed`
- **场景/房间**：`screen_change_requested`, `room_entered`, `room_completed`, `map_opened`, `map_closed`, `map_node_selected`, `map_updated`
- **战斗**：`combat_started`, `combat_ended`, `combat_state_changed`, `player_turn_started`, `player_turn_ended`, `enemy_turn_started`, `enemy_turn_ended`, `energy_changed`, `card_drawn`, `card_played`, `card_discarded`, `card_exhausted`, `card_created_in_combat`, `card_upgraded_in_combat`, `piles_changed`, `power_applied`, `power_removed`, `orb_channeled`, `orb_evoked`, `orbs_changed`, `stance_changed`, `mantra_changed`, `enemy_intent_changed`, `enemy_spawned`, `enemy_died`, `enemy_escaped`
- **战斗反馈**：`damage_dealt`, `block_gained`, `block_broken`, `healed`, `floating_text_requested`, `vfx_requested`, `screen_shake_requested`, `sfx_requested`, `bgm_requested`, `relic_triggered`
- **局内资源**：`deck_changed`, `card_added_to_deck`, `card_removed_from_deck`, `card_upgraded_in_deck`, `relic_added`, `relic_removed`, `relic_counter_changed`, `potion_added`, `potion_removed`, `potion_used`, `potion_slots_changed`, `gold_changed`, `hp_changed`, `key_obtained`, `save_completed`, `save_deleted`, `settings_changed`
- **UI/弹窗**：`tooltip_show_requested`, `tooltip_multi_show_requested`, `tooltip_hide_requested`, `toast_requested`, `modal_requested`, `modal_closed`, `card_choice_requested`, `card_choice_resolved`, `deck_view_requested`

### 统一异步选牌协议（`card_choice_requested` -> `card_choice_resolved`）
发起方（战斗引擎 / 营火 / 商店 / 事件 / 遗物）发出：
```gdscript
EventBus.card_choice_requested.emit({
	"request_id": "combat_discard_12",
	"title_cn": "选择 1 张牌弃置",
	"action_type": "discard", # discard|exhaust|upgrade|remove|transform|duplicate|fetch|put_on_draw|scry|discover|bottle
	"cards": candidate_cards, # Array[CardInstance]
	"min_select": 1,
	"max_select": 1,
	"can_cancel": false,
	"show_upgrade_preview": false,
})
```
UI 选择面板确认或取消后回传：
```gdscript
EventBus.card_choice_resolved.emit("combat_discard_12", selected_cards) # 取消时 selected_cards = []
```

---

## 9. 场景切换与核心流程

`scenes/main.tscn` 维护分层 Canvas 结构：
1. **底层 ScreenContainer**：按 `EventBus.screen_change_requested(screen_name, params)` 切换主屏幕：
   - `"main_menu"`：主菜单（开始游戏、继续游戏、百科全书/图鉴、历史战绩、设置、退出）
   - `"char_select"`：S-01（枪械）、M-21（机械）、S-07（冷兵器）选择，支持进阶 0–20 与自定义种子。旧检修机体可通过存档继续。
   - `"neow"`：F00 塔底藏身处，西西弗斯通过军用无线电提出四选一开局配给。
   - `"map"` 显示已探索的房间和可达的相邻房间。领取全部奖励或选择继续前进后，自动打开选房地图。
   - `"boss_foyer"` 在玩家选择南侧首领出口后揭晓首领，点击「进入首领厅」开始战斗。
   - `"combat"`：普通战 / 精英战（含燃焰精英绿钥匙）/ Boss 战 / A20 第二场 Boss 战 / 矛与盾 / 腐化之心
   - `"reward"`：战后奖励界面（金币、药水、三选一卡牌、遗物、绿/蓝钥匙）
   - `"boss_relic"` 提供首领遗物三选一。第二幕后在此呈现维生室与藏身处剧情，`midpoint_page` 记录阅读位置。
   - `"departure"` 显示撤离与可用的上楼选择，以及下一层网格尺寸。撤离时可从本趟仍持有的战利品中登记一份蓝图，下次行动可消耗回收点，用它替换开局配给。
   - `"rest"`：营火休息处（回复 30% 最大生命、锻造升级、冥想/回忆拿红宝石钥匙、铲子/和平烟斗/举重）
   - `"shop"`：商人（5 职业牌 + 2 无色牌 + 3 遗物 + 3 药水 + 删牌服务，A16 涨价 10%）
   - `"treasure"`：宝箱（小/中/大宝箱遗物 + 金币 + 可选放弃遗物换蓝宝石钥匙）
   - `"grid_event"` 按已保存的子类呈现实验、赌注、重铸、挑战或嫁接，交易由 `"shop"` 处理。旧叙事事件使用 `"event"`。
   - `"run_over"`：胜利 / 失败结算与 1:1 计分明细
   - `"compendium"` / `"history"` / `"settings"`
2. **持久 TopBarLayer**：局内常驻显示角色名、HP/MaxHP、金币、药水栏、当前楼层/幕、三把钥匙、进阶徽章、地图/牌组/设置按钮与遗物栏。
3. **MapOverlayLayer** 提供房间内从顶栏打开的只读地图。关闭后返回当前房间。
4. **ModalLayer**：牌堆浏览、异步选牌器、设置弹窗、放弃确认弹窗。
5. **TooltipAndToastLayer**：顶层关键字多卡 Tooltip 与全局 Toast 提示。

`scripts/data/tower_floors.gd` 是楼层 ID、中英文名称、阶级分区与节奏目标的统一配置。新存档的 `tower_floor` 按 F01 至 F12 逐层上升，`act` 根据 F01–04、F05–07、F08–12 分区读取。F00 是开场和 F07 插叙的藏身处。每进入一个房间才递增累计房间数 `floor_num`。去留点显示实际经过的房间数和本层用时。打开设置或游戏窗口失去焦点时，楼层计时暂停。

### 跨幕与终幕

- 每座命名楼层的首领战后领取战利品和首领遗物。F01–F11 可撤离或继续上楼，上楼携带当前牌组及遗物并按原首领战后规则恢复生命。
- F12 为最终层。普通路线和三许可路线都面见教皇。三份许可开启档案接见和阅档结局。进阶 20 的连续首领战在 F12 触发。
- 按原作玩家完成三幕的遥测，将下、中、高层单层参考用时分别设为约 9、12、20 分钟，以实机玩家记录校准。[SpireBench 附录 H.1](https://arxiv.org/html/2610.12596v1#A8.SS1)
- 回收档案单独保存在玩家设置中。撤离结算全部回收点，可解锁一份卡牌或遗物蓝图。阵亡结算一半回收点，向下取整。
