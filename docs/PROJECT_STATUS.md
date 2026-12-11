# 项目现状

本次 GitHub 更新的实现入口、复验方法与未完成范围见[阶段 A 最新交接报告](handoffs/2026-12-11-stage-a-handoff.md)，变化摘要见[更新记录](../CHANGELOG.md)。[上一轮交接](handoffs/2026-12-11-github-handoff.md)保留当时范围和 B/C 参数。

## 2026-12-11 阶段 A 续作

作者已确认保留本作泵站地形与地点，对齐原作布局、移动和交互。当前版本重做 F01 地图与人物对话呈现，增加真实沿路移动、路遇续行、弹窗暂停、两段旅程读档及旧区域档迁移。原作出处、720p/1080p 画面和具体差异见[本轮验收](audits/2026-12-11-stage-a-ui/README.md)；独立复验与审查闭环见[提交前复核](audits/2026-12-11-stage-a-alignment/README.md)。

F01 所列 PC 键鼠流程单独验收。A 在项目整体仍为 PARTIAL：内通道与 F02–F12 使用原房间系统，未宣称全塔、原作所有页面或逐像素复制完成。B/C 的规则与覆盖范围保持上一轮状态，不因本轮 UI 调整提升为全系统完成。

## 2026-12-11 F01 实装与复验

| 模块 | 状态 | 新证据 |
|---|---|---|
| A 地点与人物 | PARTIAL，F01 区域路径已验 | 新行动可在 F01 选择四处地标，遇到途中停留后继续，抵达后点选五位人物，完成对话、返回、回访及内外两级地图交接。精确视觉复刻和全塔区域化尚未交付。[原作与本作对照及实测](audits/2026-12-11-stage-a/README.md) |
| B 双条遭遇 | PARTIAL，F01 已验 | F01 巡检机的出牌与交涉共用同一回合、能量、在场敌人及存档。三种结算、读档与回访已验证。 |
| C SAN 与职业界面 | PARTIAL，F01 已验 | 三角色起点 0／40／100，首场实测结算后 4／35／98。F01 的别名、认知文本和颜色可见，存档及人物 ID 稳定。实测 01 装配、02 部署、03 吞相与借招。 |

复验使用 Windows Godot 4.8 Steam。运行入口为 [project.godot](../project.godot) 的[主场景](../scenes/main.tscn)。见[原生实帧与回归](audits/2026-12-11-location-flow/README.md)。

## 2026-12-10 历史接管基准

**工程基准为 2026-12-10 的 `2c97c5e`。** 当前可从 F00 选人、配给并进入十二层探索，强化测试局可到 F12。角色专属操作、各层社会设定和生产级美术仍在不同阶段。历史实测使用 Windows、Godot 4.7.2 Steam、RTX 5070 和 D3D12 Forward+。本次交接文档整理沿用该次运行结果。[接管审查与复测命令](audits/2026-12-10-codex/项目接管与现状审查报告.md)

| 模块 | 状态 | 已核实的范围与当前缺口 |
|---|---|---|
| 启动和回归 | VERIFIED | 全跟踪文件冷导入，主场景成功启动。严格静态检查零错误、零警告。八组无头测试 72 通过、0 失败、0 跳过。[测试日志](audits/2026-12-10-codex/证据/日志/all-tests.log) |
| 正式首战与整塔 | VERIFIED / UNKNOWN | 三名主角在同一种子和正常配给下进入 F01 巡逻战。跨层模拟验证房间、奖励、续玩与结算，使用额外 HP 和强化牌，自然胜率待测。[三人开局记录](audits/2026-12-10-codex/证据/日志/opening.log) · [流程测试](../tests/gameplay_tests.gd) |
| 01／02／03 | PARTIAL | 90 张职业主池、20 个配件、20 个拟态敌技有定义。01 缺待装四槽的正式点击安装入口，02 缺反映编队状态的常驻 HUD，03 缺形态、相册和借招详情展示。选人说明仍有旧职业内容。[战斗界面](../scripts/ui/combat/combat_screen.gd) · [选人页](../scripts/ui/screens/char_select_screen.gd) |
| 叙事与文案 | PARTIAL / CONFLICT | 300 个楼层事件，另有历史通用事件与 F00 入口。多数事件的脑内发言在三人间共享。全塔罢工与旧阵列责任链仍可在游戏中读到。[叙事现状与楼层索引](NARRATIVE_STATUS.md) |
| 美术与演出 | PARTIAL | 新三人选人立绘、战斗姿态、三套卡面材料和部分场景可见。分镜复用、回退、视觉方向与作者签收分别登记。[美术资产登记](ART_ASSET_REGISTER.md) |
| 截图与 UI | PARTIAL | 原生 1280×720 截图用例 33/34 成功。失败项寻找旧牌，独立探针在当前牌 `r01_04` 上打开风味悬停。[原用例](audits/2026-12-10-codex/证据/日志/screenshots.log) · [诊断画面](audits/2026-12-10-codex/证据/悬停诊断/32_combat_card_flavor.png) |
| 构建与迁移 | MISSING / UNKNOWN | 缺少工程导出预设，Windows release 导出退出 1。macOS 真机、真实旧档迁移和成包运行待验。[导出日志](audits/2026-12-10-codex/证据/日志/export.log) |

**状态口径。** VERIFIED 表示已验证列明的对象，IMPLEMENTED 表示能追到实现且相应行为待实测，PARTIAL 表示链路部分完成，DESIGNED 表示有明确设计，PLACEHOLDER 表示临时占位，CONFLICT 表示材料或版本冲突，DEPRECATED 表示历史方案已退役，MISSING 表示在注明范围内缺失，UNKNOWN 表示证据不足。美术登记同时写明文件存在、原生接入或作者签收是哪一项得到验证。

**换机入口。** 先按 [README](../README.md) 导入 [project.godot](../project.godot)，用 [主场景](../scenes/main.tscn) 检查正式菜单和首战，用[历史实帧](audits/2026-12-10-codex/证据/原生首战/总览.jpg)对照。Godot 不在 PATH 时使用本机的可执行文件。完整命令、平台差异和旧存档目录见[审查报告第 12 节](audits/2026-12-10-codex/项目接管与现状审查报告.md)。
