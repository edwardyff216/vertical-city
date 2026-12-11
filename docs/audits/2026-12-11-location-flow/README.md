# F01 地点、双条遭遇与 SAN 验收

从 [project.godot](../../../project.godot) 在 Godot 内运行，进入「开始游戏 → 选择机体 → 工作台配装 → 配给 → F01 地点图」。泵站值班台和回油巡检口均可点击。巡检途中的返回会保留房间位置、交谈和已结算状态。源项目路径为 `D:\sljt\vertical-city`。

## 实机路径

Windows Godot 4.8 Steam（`6b1d9928d`），D3D12 Forward+，RTX 5070，1280×720，种子 `CASEF01`。截图脚本从正式主场景驱动鼠标与键盘事件。配置和存档使用隔离目录。

| 场景 | 验收记录 |
|---|---|
| F01 地点与返回 | [地点地图](01_floor_map.png) · [值班员对话](02_landing.png) |
| 01 物理击败 | 点击安装枪管后以普通手牌击败巡检机，击杀 1，SAN 0 → 4。[交谈](01_patrol_dialogue.png) · [安装与战斗](01_combat.png) · [结算](01_resolution.png) · [回访](01_revisit.png) |
| 02 纯交涉 | 部署 A 机、交谈、存档回主菜单，再从第 1 回合继续。生命 75／31、能量 1、定力 9／6 均恢复。交涉后点击领取 12 CR，击杀 0，SAN 40 → 35。[交谈](02_patrol_dialogue.png) · [编队](02_combat.png) · [出牌后交涉](02_dialogue_turn.png) · [结算](02_resolution.png) · [回访](02_revisit.png) |
| 03 混合解决 | 吞相、借招、造成生命伤害并说服同一巡检机。点击领取 16 CR，击杀 0，SAN 100 → 98。[认知对话](03_patrol_dialogue.png) · [相册与战斗](03_combat.png) · [结算](03_resolution.png) · [回访](03_revisit.png) |

## 复验

- 用项目默认入口无头启动 20 帧，退出码 0。[启动日志](startup.log)
- `tests/static_check.py --project . --strict`，0 错误、0 警告。[静态检查](static-check.log)
- Godot 无头执行 `--script res://tests/run_tests.gd -- --require-all --verbose`，77 通过、0 失败、0 跳过。涵盖原有卡牌、四条整塔模拟与存档回归，以及新增的交涉耗尽、三种结算、回访和 SAN 测试。[完整回归](regression.log)
- Godot 窗口执行 `--script res://tests/capture_screenshots.gd -- --shots=location_flow_01,location_flow_02,location_flow_03 --out=<输出目录>`，15 张原生实帧，0 失败、0 跳过。[原生采集日志](native.log)

## 首版规则与边界

- 实现假设。双方定力初始 10，每回合可发言一次，花费 1 点战斗能量。复述规程的对手／我方定力变化为 −4／−1，要求放行为 −7／−4。交谈开始后，每个敌方回合给我方 3 点压力。我方定力用尽会封锁交涉，仍可用卡牌解决。对手定力先归零即放行。有实际生命伤害时记为混合解决。
- 实现假设。物理、交涉、混合解法的 SAN 分别变化 +4、−5、−2，上下限 0 和 100。S-01、M-21、S-07 的初始值来自作者确认。分段只改变首场的名字、感受文字与色调，内部角色、NPC、事件和卡牌 ID 使用原值。
- 双条目前只接入 F01 首个巡检机。已进入旧版战斗的存档继续原战斗。缺少 SAN 的旧档按机体补初值。其他楼层地点、世界观矛盾、更多职能实帧、手柄、非 Windows 平台和成包启动仍待各自验收。
- 交互对照使用公开发行资料、PC 实录说明和截图。正式版逐帧输入与像素级界面核验尚无本机证据。本作采用自己的布局表现与素材，1:1 视觉复刻未交付。[参考对照](../../superpowers/plans/2026-12-11-location-encounter-san.md)
