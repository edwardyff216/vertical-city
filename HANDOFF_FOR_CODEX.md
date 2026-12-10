# 《杀戮尖塔 (Slay the Spire)》1:1 Godot 4.7 复刻 — Codex 交接文档（已冻结终版快照）

> **冻结时间**：2026-12-07 22:53（UTC+13 / NZDT）  
> **Swarm 状态**：**已全部停止（所有 8 个后台 Worker 已终止，不再有文件写入）**  
> **项目根目录**：`/Users/yu/youxi/sljt`（**非 Git 仓库**，建议先 `git init` 留基线）  
> **引擎版本**：Godot **4.7** (`config_version=5`, `Forward Plus`)  
> **本机 Godot 可执行文件**：  
> `"/Users/yu/Library/Application Support/Steam/steamapps/common/Godot Engine/Godot.app/Contents/MacOS/Godot"`（351 MB；`~/Applications/Godot Engine.app` 仅为 73B `run.sh` Steam 启动器）  
> **Python 版本**：`/usr/bin/python3`（3.9.6）  
> **Godot MCP 状态**：原 Antigravity 会话未挂载 Godot MCP 工具；若 Codex 侧已接入 Godot MCP 可直接使用，否则调用上方 Godot CLI。  
> **冻结前实测静态检查结果**：
> ```text
> python3 /Users/yu/youxi/sljt/tests/static_check.py --project /Users/yu/youxi/sljt --strict
> [static_check] scanned 68 .gd, 0 .tscn/.tres, 5 .gdshader | autoloads=5 class_names=42 | effect_ops=86 | errors=0 warnings=1
> project.godot:15: [WARN] [missing-main-scene] run/main_scene points to missing scene: res://scenes/main.tscn
> ```
> **重要提醒**：`docs/superpowers/specs/2026-12-07-vertical-city-presentation-design.md`（395 行，快照期间有外部写入增长）为目录内其他任务文档，**严禁修改或删除**。

---

## 1. 原始需求与产品目标

在 `/Users/yu/youxi/sljt` 中 1:1 复刻《杀戮尖塔 / Slay the Spire》（v2.3 平衡）简体中文版全部核心功能：
- **4 大职业**：铁甲战士（RED）、静默猎手（GREEN）、故障机器人（BLUE）、观者（PURPLE）+ 无色 / 衍生 / 诅咒 / 状态牌。
- **进阶 0–20**（默认全解锁，含 A20 Act 3 双 Boss）。
- **4 幕完整流程**：Act 1 塔底、Act 2 城市、Act 3 深处、Act 4 终幕（红/绿/蓝三钥匙解锁 → 营火 → 商店 → 尖塔矛与盾 → 腐化之心）。
- **全房型**：涅奥的祝福、1:1 防交叉 15×7 地图、普通/精英/火焰精英/Boss 战、营火（休息/锻造/回忆/烟斗/铲子/哑铃）、商店（5 职业牌含 1 张 5 折 + 2 无色 + 3 遗物含 1 商店专属 + 3 药水 + 删牌服务）、宝箱（含蓝钥匙二选一）、`?` 未知房间与事件（含神社）、奖励结算与 Boss 3 选 1 遗物。
- **零外部美术/音频依赖**：纯 Godot 4 着色器、`CanvasItem._draw()` 矢量绘画、16-bit PCM `AudioStreamWAV` 合成、`SystemFont` 跨平台中文字体回退（零方块）。

---

## 2. 必读规范与 Godot 4.7 约束

先阅读：
1. `/Users/yu/youxi/sljt/ARCHITECTURE.md`（456 行）— 目录结构、Autoload 接口、数据注册契约、第 5 节规范 `"op"` 指令 Schema、动态令牌 `!D!/!B!/!M!/!M2!/!H!/!X!/!P!/!MISC!`、异步选牌协议 `EventBus.card_choice_requested` / `card_choice_resolved`。
2. `/Users/yu/youxi/sljt/scripts/core/enums.gd`（`class_name STS`）
3. `/Users/yu/youxi/sljt/scripts/core/data_registry.gd`

编码红线（`tests/static_check.py --strict` 自动强检）：
- Autoload 脚本**禁止**声明同名 `class_name`。
- 禁止对 `Dictionary.get()` / `Array[]` 等 Variant 使用 `:=` 推导（须显式标注类型并强转）。
- 禁止 Godot 3 语法（`export`、`onready`、`yield`、`rand_range`、`.instance()`、`Pool*Array`）。
- 纯 Tab 缩进，无循环 `preload`，效果指令键名统一为 `"op"`。

---

## 3. 冻结文件清单（共 **47,593 行**，68 `.gd` + 5 `.gdshader`，**0 error**）

### A. 已 100% 落盘且 0 error（后端数据层 & 表现基座几乎全部完工）

| 模块 | 文件明细 | 行数 | 状态说明 |
|---|---|---:|---|
| 配置与架构 | `project.godot`(42), `ARCHITECTURE.md`(456) | 498 | 逻辑 `1920x1080`（窗口 `1280x720`，`canvas_items`/`expand`）；已注册 `EventBus`/`GameSettings`/`DataRegistry`/`SaveManager`/`RunManager`；待追加 `SfxManager`/`BgmManager` |
| 核心框架 (`scripts/core/`, 10) | `enums.gd`(642), `rng.gd`(223), `run_rng_suite.gd`(158), `run_state.gd`(462), `theme_factory.gd`(363), `event_bus.gd`(190), `game_settings.gd`(324), `data_registry.gd`(599), `save_manager.gd`(221), `run_manager.gd`(1079) | 4,641 | `verifier` 已逐行审查完毕，有 **5 项功能小修 + 7 项细节加固**（见第 4.1 节） |
| 数据模型 (`scripts/models/`, 9) | `card_def.gd`(277), `card_instance.gd`(230), `enemy_def.gd`(114), `event_def.gd`(87), `intent_data.gd`(69), `map_node_data.gd`(81), `potion_def.gd`(73), `power_def.gd`(56), `relic_def.gd`(60) | 1,037 | 完整 `RefCounted` 类型化模型 |
| **全部卡牌数据** (`scripts/data/cards_*.gd`, 6) | `cards_ironclad.gd`(1551, **75张**), `cards_silent.gd`(1524, **75张**), `cards_defect.gd`(1402, **75张**), `cards_watcher.gd`(1454, **75张**), `cards_colorless.gd`(984, **51张**), `cards_curse_status.gd`(315, **19张**) | 7,230 | **全量 370 张 v2.3 原版卡牌已完工并交叉校验**（0 重复 ID、0 缺失 power/card 引用） |
| **全部世界观数据** (`scripts/data/`, 7) | `powers_data.gd`(1476), `relics_starter_common.gd`(783), `relics_uncommon_rare.gd`(924), `relics_boss_shop.gd`(665), `potions_data.gd`(729), `events_data.gd`(2032), `neow_data.gd`(558) | 7,167 | **7/7 文件全部落盘**（~177 件遗物、70+ 能力、32+ 药水、事件与涅奥祝福）；因 `world-data` 在发最终 `[done]` 前被叫停，建议接手时快速抽检 `events_data.gd` 与 `neow_data.gd` 末尾是否闭合（当前 `static_check` 0 error） |
| **全部怪物与遭遇** (`scripts/data/`, 5) | `enemies_act1.gd`(1274, 25种), `enemies_act2.gd`(1186, 20种), `enemies_act3.gd`(948, 17种), `enemies_act4.gd`(211, 3种), `encounters_data.gd`(869, 68遭遇) | 4,488 | **全量 65 种敌人 + 68 场唯一遭遇已完工并校验通过**（0 缺失引用，对齐 `events_data.gd` 全部 5 处战斗引用） |
| **全部地图/奖励/商店** (`scripts/map/`, 3) | `map_generator.gd`(536), `reward_generator.gd`(712), `shop_generator.gd`(540) | 1,788 | **3/3 已完工并校验通过**（1,000 种子仿真 100% 通过：无交叉、全连通、A1+ 精英 1.59×、Act 4 线性 4 层） |
| 着色器 (`shaders/`, 5) | `hit_flash.gdshader`(30), `card_dissolve.gdshader`(85), `card_glow.gdshader`(64), `vignette_fog.gdshader`(106), `heart_pulse.gdshader`(89) | 374 | 全部完工 |
| 程序化音频 (`scripts/audio/`, 2) | `sfx_manager.gd`(987, **38 音效**), `bgm_manager.gd`(428, **9 首循环 BGM**) | 1,415 | 全部完工，无 `class_name`，待注册到 `project.godot` |
| 程序化视觉 (`scripts/visuals/`, 5) | `bg_renderer.gd`(1146), `card_art_drawer.gd`(799), `entity_sprite.gd`(1391), `icon_drawer.gd`(1071), `vfx_layer.gd`(810) | 5,217 | 全部完工，0 外部图片依赖 |
| 测试与静态检查 (`tests/`, 3) | `static_check.py`(1362), `run_tests.gd`(1656), `capture_screenshots.gd`(292) | 3,310 | 含 86 条 `op` 校验、`core`/`models`/`data` 单测套件及 14 个 UI 截图钩子 |

### B. 部分落盘（停止时未写完剩余文件，已落盘文件均通过 `static_check` 0 error）

| 模块 | 已落盘文件（行） | 仍缺失的文件 |
|---|---|---|
| 战斗引擎 (`scripts/combat/`, **13/16**) | `combat_action.gd`(26), `action_manager.gd`(159), `combat_entity.gd`(81), `player_combatant.gd`(149), `enemy_combatant.gd`(174), `combat_state.gd`(306), `damage_calc.gd`(507), `power_manager.gd`(847), `orb_manager.gd`(335), `stance_manager.gd`(112), `pile_manager.gd`(601), `card_executor.gd`(2070), `relic_hooks.gd`(692) | **仅剩 3 个**：`potion_executor.gd`、`enemy_ai.gd`、`combat_controller.gd` |
| 共享 UI 组件 (`scripts/ui/common/`, **4/6**) | `card_view.gd`(911), `confirm_dialog.gd`(304), `tooltip_overlay.gd`(360), `ui_helpers.gd`(824) | **仅剩 2 个**：`top_bar.gd`（顶栏 HP/金币/药水/三钥匙/层数/进阶/遗物翻页栏）、`card_grid_modal.gd`（牌组/牌堆查看 + 排序 + 异步选牌 + 锻造升级对比 + Scry/Discover） |
| 外围界面 (`scripts/ui/screens/`, **2/13**) | `title_screen.gd`(539), `char_select_screen.gd`(1171) | `settings_modal.gd`, `run_history_screen.gd`, `neow_screen.gd`, `map_screen.gd`, `rest_screen.gd`, `shop_screen.gd`, `treasure_screen.gd`, `event_screen.gd`, `boss_reward_screen.gd`, `compendium_screen.gd`, `summary_screen.gd` |

### C. 尚未创建

- **战斗 UI**（`scripts/ui/combat/`）：`combat_screen.gd`, `hand_view.gd`, `targeting_arrow.gd`, `entity_view.gd`, `energy_orb.gd`, `orb_bar.gd`, `stance_indicator.gd`, `reward_overlay.gd`
- **主场景与总路由**：`scenes/main.tscn` + `scripts/main.gd`
- **`project.godot` Autoload 追加**：
  ```ini
  SfxManager="*res://scripts/audio/sfx_manager.gd"
  BgmManager="*res://scripts/audio/bgm_manager.gd"
  ```

---

## 4. 已知待修 Bug 与跨模块对接清单

### 4.1 核心层审查发现（来自 `verifier` 逐行审计）
**优先修复（5 项）**：
1. `scripts/core/save_manager.gd:187-221`（`_canonicalize`）：未处理 `Packed*Array`（`val is Array` 为 `false` 会落到 `str(val)`），而 `JSON.stringify` 会写成 JSON 数组导致读回 MD5 校验失败；顺手兼容 `StringName` 键。
2. `scripts/core/run_manager.gd:683-693`（`roll_potion_drop`）：补 `if has_relic("sozu"): return false`（避免同时有 `white_beast_statue` 时仍返回 `true` 并推进 `potion_chance`）。
3. `scripts/core/run_manager.gd:430-433`（`calling_bell` / `necronomicon`）：`add_card_to_deck(..., 0, false)` 应改为 `true`，原版 **御守 `omamori` 可抵消**，未抵消时触发 `darkstone_periapt`（+6 MaxHP）与 `ceramic_fish`（+9 金）。
4. `scripts/core/run_state.gd:436-442`（`from_dict` `stats`）：`merged_stats[k] = sd[k]` 改为深拷贝 `.duplicate(true)`。
5. `scripts/core/game_settings.gd:63-64`（`reset_to_defaults`）：`save_settings()` L159 已发 `settings_changed`，L64 重复 emit 信号。

**次要 1:1 细节加固（7 项）**：
- `run_manager.gd:169-178`：三颗蛋加判 `not inst.is_upgraded()`（防已升级的 `searing_blow+1` 再被升到 `+2`）。
- `run_manager.gd:673-678`（`roll_card_rarity`）：改为 `roll < rare_base + uncommon_chance + run.card_rarity_offset` 对齐原版 `cardBlizzRandomizer`。
- `run_manager.gd:910-920`（`calculate_score_breakdown`）：A20 碎心局可击杀 5 个 Boss（目前上限 4）。
- `run_manager.gd:340-355`（`add_relic` `"circlet"`）：无 `default_counter=1` 时第 2 个会把计数从 0 变 1 而非 2。
- `rng.gd:124`（`weighted_pick`）：记录 `last_positive_idx`，避免末尾 `0.0` 权重因浮点误差被抽中。
- `models/enemy_def.gd:60`（`parse_category`）：兼容 JSON 读回的 `float`。
- `run_manager.gd:458`（`_apply_pandoras_box`）：可加 `rarity == BASIC` + ID 前缀兜底。

### 4.2 战斗引擎与数据层 `custom` Handler 对齐检查
核查 `scripts/combat/card_executor.gd` / `power_manager.gd` / `pile_manager.gd` / 新建的 `enemy_ai.gd` 是否已覆盖以下全部项目：
- **`power_manager.gd`**：确认 `ID_ALIASES` 含 `"choked": "choke"`。
- **`pile_manager.gd:470`**：补上 `pride` 回合末复制至抽牌堆顶。
- **`dark_shackles`**：使用 `strength: -9/-15` + `temp_lose_at_end_turn: true` 配合人工制品判定；`simmering_fury` 同时施加 `simmering_fury(1)` + `draw_card(!M!)`。
- **卡牌 `custom`（64 个）**：
  - **RED（3）**：`infernal_blade`, `rampage`, `reaper`
  - **GREEN（14）**：`piercing_wail`, `sneaky_strike`, `calculated_gamble`, `distraction`, `escape_plan`, `expertise`, `finisher`, `flechettes`, `alchemize`, `bullet_time`, `glass_knife`, `malaise`, `storm_of_steel`, `unload`
  - **BLUE（21）**：`aggregate`, `all_for_one`, `auto_shields`, `barrage`, `chill`, `claw`, `compile_driver`, `fission`, `ftl`, `genetic_algorithm`, `multi_cast`, `reboot`, `recursion`, `recycle`, `remove_target_block`, `scrape`, `steam_barrier`, `streamline`, `thunder_strike`, `trigger_dark_passive`, `white_noise`
  - **PURPLE（14）**：`bowling_bash`, `brilliance`, `collect`, `conjure_blade`, `deus_ex_machina`, `judgment`（注意拼写不是 `judgement`）, `lesson_learned`, `meditate`, `omniscience`, `pressure_points`, `scrawl`, `shuffle_self_into_draw`, `wallop`, `wish`
  - **无色/衍生（12）**：`chrysalis`, `enlightenment`, `expunger`, `forethought`, `impatience`, `jack_of_all_trades`, `madness`, `metamorphosis`, `ritual_dagger`, `shuffle_discard_into_draw`, `transmutation`, `violence`
- **怪物 `custom`（12 个，供 `enemy_ai.gd` / `combat_controller.gd` 实现）**：
  `add_curse_to_master_deck`, `block_all_other_enemies`, `block_boss_ally`, `bronze_orb_stasis`, `guardian_offensive_shift`, `heal_to_half_hp`, `heal_unblocked_damage`, `heart_clear_negative_strength`, `heart_escalating_buff`, `hexaghost_upgrade_burns`, `spire_shield_debuff`, `summon_random_gremlins`（注意 `slime_boss` 分裂为 `["acid_slime_l", "spike_slime_l"]` 各自半血再分裂中型）。
- **卡牌 `special_tags`**：`playable_cond:only_attacks`（`clash`）、`playable_cond:empty_draw_pile`（`grand_finale`）、`on_exhaust_energy`（`sentinel`）、`on_discard_draw`（`reflex`）、`on_discard_energy`（`tactician`）、`copy_on_draw`（`endless_agony`）、`cost_reduce_on_hp_loss`（`blood_for_blood`）、`cost_increase_on_hp_loss`（`masterful_stab`）、`cost_reduce_on_discard_turn`（`eviscerate`）。

---

## 5. 建议执行顺序与验收命令

1. 修复第 4.1 节核心层 5+7 项问题，并抽检 `events_data.gd` / `neow_data.gd` / `card_executor.gd` / `relic_hooks.gd` 完整性。
2. 补齐 `scripts/combat/` 最后 3 个文件：`potion_executor.gd`、`enemy_ai.gd`、`combat_controller.gd`，核对第 4.2 节全部 `64 + 12` 个 `custom` handler 零遗漏。
3. 补齐 `scripts/ui/common/{top_bar,card_grid_modal}.gd`。
4. 构建 `scripts/ui/combat/*`（战斗舞台、扇形手牌、贝塞尔瞄准箭头+红绿实时预览、实体血条/意图/能力条、能量球、充能球槽、姿态光环、战后奖励面板）。
5. 补齐 `scripts/ui/screens/` 剩余 11 个界面 + `scenes/main.tscn` + `scripts/main.gd`，并在 `project.godot` 注册 `SfxManager` 和 `BgmManager`。
6. 运行验收：
   ```bash
   GODOT="/Users/yu/Library/Application Support/Steam/steamapps/common/Godot Engine/Godot.app/Contents/MacOS/Godot"
   python3 /Users/yu/youxi/sljt/tests/static_check.py --project /Users/yu/youxi/sljt --strict
   "$GODOT" --version
   "$GODOT" --headless --path /Users/yu/youxi/sljt --quit
   "$GODOT" --headless --path /Users/yu/youxi/sljt -s res://tests/run_tests.gd -- --verbose --require-all
   ```
   （非 headless 下可用 `tests/capture_screenshots.gd` 截图核验中文字体零方块与各界面排版。）

---

## 6. 直接发给 Codex 的提示词（可复制）

```text
请先阅读 /Users/yu/youxi/sljt/HANDOFF_FOR_CODEX.md 和 /Users/yu/youxi/sljt/ARCHITECTURE.md。
这是一个位于 /Users/yu/youxi/sljt 的 Godot 4.7（Forward Plus）《杀戮尖塔》1:1 简体中文复刻项目。原 Antigravity Swarm 已全部停止，磁盘已冻结 47,593 行代码（68 .gd + 5 .gdshader，`python3 tests/static_check.py --strict` 为 0 error / 1 warning）。
全部核心框架、数据模型、370 张全职业卡牌、177 遗物、药水、能力、事件、涅奥、65 敌人、68 遭遇、地图/奖励/商店生成器、5 着色器、38 音效+9 BGM、全套矢量视觉库均已落盘；战斗引擎已完成 13/16，共享 UI 完成 4/6，主菜单与选人界面已落盘。
请按 HANDOFF_FOR_CODEX.md 第 4–5 节继续完成：
1. 修复第 4.1 节列出的核心层审查问题，检查 `events_data.gd`/`neow_data.gd`/`card_executor.gd`/`relic_hooks.gd` 完整性。
2. 补齐 `scripts/combat/{potion_executor,enemy_ai,combat_controller}.gd`，并确保 64 个卡牌 `custom` + 12 个怪物 `custom` handler 100% 对接无遗漏。
3. 补齐 `scripts/ui/common/{top_bar,card_grid_modal}.gd`、全部 `scripts/ui/combat/*`、剩余 11 个 `scripts/ui/screens/*`、`scenes/main.tscn` + `scripts/main.gd`，并在 `project.godot` 注册 `SfxManager` 与 `BgmManager`。
4. 用 Godot 4.7 CLI（或 Godot MCP）跑通 `--headless` 编译、`tests/run_tests.gd` 全量测试（扩充战斗/全卡打出/Boss 阶段/4 职业全流程模拟）并截图检查中文 UI 渲染。
注意严格遵守 Godot 4.7 规范，且不要修改或删除 `docs/superpowers/specs/` 下的无关文档。
```
