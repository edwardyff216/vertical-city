# 技术债务与已知问题

记录基于 `2c97c5e`，优先级沿用[接管路线图](PROJECT_ROADMAP.md)。修复后的结果需要记录新的提交、输入路径及复验条件。

| 优先 | 问题与证据 | 复验条件 |
|---|---|---|
| P0 | **PARTIAL**。01 已能在正式战斗用四槽按钮支付并安装。F00 普通配装仍缺预先改选四槽随行清单的入口。[01 实帧](audits/2026-12-11-location-flow/01_combat.png) | 后续验收 F00 选件，以及自定义清单对首战和读档的影响。 |
| P0 | **PARTIAL**。02 显示三机位，03 显示形态、源对象与相册技能，选人说明已更新。原生实帧覆盖部署、吞相和借招名称。[02 实帧](audits/2026-12-11-location-flow/02_combat.png) · [03 实帧](audits/2026-12-11-location-flow/03_combat.png) | 补拍 02 超载、故障与维修，03 连续切换两个目标及技能详情。 |
| 待排期 | **PARTIAL**。常驻人物、再访和双条遭遇的正式接入目前在 F01 首段。SAN 的触发、分段和变值属于首版假设。后续楼层任务、多人交涉、平衡与长期认知内容待定。[执行记录](audits/2026-12-11-location-flow/README.md) | 作者裁定后按新增场景验证重访、读档和剧情状态。 |
| P0 | **CONFLICT**。全塔罢工、旧停维归责写进了图鉴、楼层站报和 F12 文本。文档改名无法改变可见内容。[图鉴](../scripts/ui/screens/compendium_screen.gd) · [楼层表](../scripts/data/tower_floors.gd) | 作者裁定前保留版本与影响面。裁定后分别检查开局、图鉴、房间、首领、结算与对应回归。 |
| P1 | **CONFLICT**。原截图用例找旧牌 `strike_r`，连续两种分辨率失败。当前 `r01_04` 鼠标悬停已由独立探针验证。[截图用例](../tests/capture_screenshots.gd) · [探针日志](audits/2026-12-10-codex/证据/日志/hover-probe.log) | 在当前起手牌触发原生悬停并验证风味。全套截图重新计数。 |
| P1 | **MISSING**。有匹配模板，项目缺导出预设，Windows release 导出退出 1。[导出日志](audits/2026-12-10-codex/证据/日志/export.log) | 在干净检出上导出并启动，查 JSON、字体、shader、素材和参考图库的打包范围。 |
| 待排期 | **VERIFIED**。在隔离配置中保存 fullscreen=true 后重启，内存读到 true，实际窗口为 WINDOWED。[设置代码](../scripts/core/game_settings.gd) · [重启日志](audits/2026-12-10-codex/证据/日志/settings-check.log) | 窗口和全屏各保存一次，重启对照窗口模式和菜单勾选。 |
| P2 | **UNKNOWN**。自然胜率、长局帧时、macOS 真机、字体宽度、手柄全过程和旧设备存档迁移都缺相应样本。[整塔测试夹具](../tests/gameplay_tests.gd) · [存档实现](../scripts/core/save_manager.gd) | 记录设备、进阶、种子和自然牌组。旧档按局内档、回收档、历史记录分别核对。 |

**维护边界。** 卡牌与房间依赖注册表、效果字典和事件总线，战内检查点还要恢复 RNG、手牌与职业状态。Web 预览另有一份模拟数据。增加职业规则时同时核对正式入口、显示数据、旧档分支和回归覆盖。[注册表](../scripts/core/data_registry.gd) · [检查点](../scripts/combat/runner_checkpoint.gd) · [Web 数据源](../preview/battle/battle-source.js)
