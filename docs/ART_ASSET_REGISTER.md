# 美术资产与接入状态

| 查询目的 | 登记与证据 | 统计单位 |
|---|---|---|
| 找文件、来源、尺寸、接入或回退位置 | [Codex 逐文件 TSV](audits/2026-12-10-codex/美术资产清单.tsv) | 2,876 条基准路径，另有该次审查结束时的 12 张未跟踪拼版，共 2,888 行。 |
| 看造型、画材、精度、分镜复用与生产缺口 | [全面美术审查](audits/art-audit/垂直城塞全面美术审查报告.md) · [美术生产矩阵](audits/art-audit/美术生产矩阵.md) · [视觉登记](audits/art-audit/art-asset-registry.md) · [资产 CSV](audits/art-audit/art-asset-registry.csv) | 179 条登记，含 165 个非第三方图库图像文件、6 套参考库和 8 项缺失生产模块。 |
| 按卡 ID 核实际用图 | [逐卡 CSV](audits/art-audit/card-illustration-audit.csv) · [运行时卡图索引](../scripts/visuals/runner_card_illustrations.gd) | 共 137 个 ID，含 90 张主池、20 件配件、20 个拟态样本及 7 张共享元素牌。 |
| 比较原生与网页的实际呈现 | [正式三人首战](audits/2026-12-10-codex/证据/原生首战/总览.jpg) · [原生与网页对照标注](audits/art-audit/annotated-issues/issue_03_godot_vs_browser.png) | 以角色、入口、种子及分辨率标识画面。部分截图由测试夹具指定敌人。 |
| F01 旅行底图和非战斗人物 | [区域图运行实帧](audits/2026-12-11-stage-a/A_02_region_map.png) · [地点人物实帧](audits/2026-12-11-stage-a/A_02_landing_worker.png) · [资产出处](audits/2026-12-11-stage-a/README.md#美术来源) | 一张泵站地貌底图和一张岗位角色图集。原生接入已验，造型未签收。 |

**基准图像**共 2,767 个。2,602 个属于六套第三方游戏参考图库。其余 165 个分布在游戏资产目录 98 个、设计目录 43 个、预览目录 23 个、根图标 1 个。审图表的 VERIFIED、工程表的 VERIFIED 和作者签收各有对象。查询某张图时，应分别问文件是否存在、哪条路径真正显示它、谁验过哪个版本的画面。[基准报告第 7 节](audits/2026-12-10-codex/项目接管与现状审查报告.md)

| 关注项 | 已有证据 | 下一次视觉签收要回答的事 |
|---|---|---|
| F01 公共文化 | 作者已定构成主义方向，有[六式候选之一](art-direction/f01-six-styles/02-constructivist-risograph.png)。原生战场加载[灰蓝泵站](../scripts/ui/combat/battle_stage.gd)。 | 哪些公告、工资单、制服、公共设施体现劳动荣誉和中产向往？候选整屏及 HUD 的采用范围待作者审。 |
| 角色与职业卡 | 三套立绘、关键姿态和分镜可追。90 张主池中 57 张沿用旧 ID 对应的分镜格。职业稿记载 02《螺丝滚走了》是画材基准。[作者图与样稿](art-direction/roster-01-02-03/) · [职业稿](superpowers/specs/2026-12-08-runner-trio-design.md) | 在实际 176×132 卡窗内审角色、道具和动作。单卡样稿的结论只适用于相应样稿。 |
| 场景、敌人和动画 | F01 有泵房与泵机帧。F02–F12 有按层变化的程序绘制。三人战斗规则与姿态数量各异。[楼层背景](../scripts/ui/combat/tower_backdrop.gd) · [演员取帧](../scripts/ui/combat/battle_sprite.gd) | 逐敌检查轮廓、意图、阶段和命中拍。核 02 的机体状态、03 的实际形态和画面是否对应。 |

**两份评审的差异实例。** 美术登记 MIS-004 指出楼层敌人缺专属成套原画，但其中“泵机仅绑旧 ID”的说法需具体到运行时。F01 的 `f01_oil_probe` 在数据定义里把 `sprite_id` 设为 `pump_sentinel`，正常首战实际画出了泵机。已有泵机贴图接入与整套楼层敌人是否达到美术生产规格分别记录。[F01 敌人定义](../scripts/data/tower_encounters_f01_f04.gd) · [正式首战原图](audits/2026-12-10-codex/证据/原生首战/01.png)

美术报告还将截图中的腐化之心指认为塔顶教皇。截图用例直接指定了 `corrupt_heart`；塔内两条正式路线均指定 `f12_pontiff`，绘制代码对第十二层有专门分支。正式教皇的最终视觉质量仍待以塔内遭遇实帧签收。[截图用例](../tests/capture_screenshots.gd) · [塔顶遭遇](../scripts/data/tower_encounters_f09_f12.gd) · [塔敌绘制](../scripts/visuals/tower_enemy_art.gd)
