# 垂直城塞 / 巴别塔（Vertical City）

> **新设备接手**　先读[协作与必读文件](AGENTS.md)、[项目现状](docs/PROJECT_STATUS.md)和[作者最新决策](docs/DECISION_LOG.md)。下文简介沿用旧版开场，涉及总罢工、职业和陨石因果时以决策日志为准。

**2026-12-11 阶段 A 续作：** 保留泵站地形与地点，更新全屏地图、沿路移动、路遇续行、人物悬停和正式对话布局。双血条与 SAN 沿用上一轮规则。见[更新记录](CHANGELOG.md)、[最新交接报告](docs/handoffs/2026-12-11-stage-a-handoff.md)、[原作逐项对照](docs/audits/2026-12-11-stage-a-ui/README.md)和[本轮原生录像](docs/audits/2026-12-11-stage-a-ui/F01_stage_a.mp4)。已验范围为 F01 列明的 PC 键鼠状态；全塔区域化和逐像素等同不在完成声明内。

《垂直城塞》是一款用 Godot 制作的爬塔式卡牌构筑游戏。白银时代的最后 24 小时，总罢工爆发，巨塔进入戒严。你从 F00 藏身处出发，穿过 F01 柴油泵站，一路向 F12 塔顶推进。沿途选择路线、处理楼层事件、调整牌组，在回合制战斗中根据敌方意图分配能量。

仓库提供两个入口。**游玩完整游戏**用 Godot 打开工程。**只看战斗演出**可以直接用浏览器打开 F01 预览，切换三名主角，比较单敌、双敌和三敌时的站位、瞄准与命中效果。

## 用 Godot 启动游戏

1. 将本仓库克隆到本地，或在 GitHub 选择 **Code → Download ZIP** 并解压。
2. 启动 **Godot 4.8 标准版**（本轮使用 4.8 Steam 验证，项目使用 GDScript 和 Forward+ 渲染；历史审查使用 4.7.2）。在项目管理器中选择 **导入**，选中仓库根目录的 [project.godot](project.godot)。
3. 打开项目，等待首次资源导入完成。按 **F5** 或点击编辑器右上角的 **运行项目**。游戏会从[主场景](scenes/main.tscn)进入主菜单。

如果终端可以识别 `godot` 命令，也可以在仓库根目录运行下面两行命令。

```sh
godot --headless --import
godot --path .
```

## 用浏览器打开战斗预览

在本地文件夹中用浏览器打开 [preview/battle/index.html](preview/battle/index.html)，默认进入 **S-01 单敌战斗**。预览自带模拟数据，可独立运行。

- 要**切换角色**，点击顶栏左侧的角色编号，选择 **S-01 · 枪械**、**M-21 · 机械** 或 **S-07 · 冷兵器**。切换后会以新角色重新开始当前编队，卡框、能量条和出牌特效随之更新。
- 要**切换敌人数**，打开右上角 **设置 → 战斗编队**，选择 **双敌战斗** 或 **三敌战斗**。多敌场景中点击 **返回单敌** 即可切回。
- 要**出牌并选目标**，点击一张攻击牌，再点击目标敌人，也可以把攻击牌拖到敌人身上。想看后排命中，可以用 M-21 的「无人机激光」点选最右侧敌人；想看近战回位，可以用 S-07 的「突进斩击」观察前冲和收招。按 **Esc** 取消选牌，按 **E** 结束回合。

### 直接进入指定角色和编队

若想用固定网址反复对比，在**仓库根目录**运行以下命令并保持终端开启。需要 Python 3，按 **Ctrl+C** 可停止服务。

```sh
python3 -m http.server 8000 --bind 127.0.0.1
```

服务启动后，点击下表即可打开本机预览。

| 主角 | 单敌 | 双敌 | 三敌 |
| --- | --- | --- | --- |
| S-01 · 枪械点射 | [单敌点射](http://127.0.0.1:8000/preview/battle/index.html?hero=s_01) | [双敌点射](http://127.0.0.1:8000/preview/battle/index.html?hero=s_01&formation=2) | [三敌点射](http://127.0.0.1:8000/preview/battle/index.html?hero=s_01&formation=3) |
| M-21 · 晶翼无人机 | [单敌激光](http://127.0.0.1:8000/preview/battle/index.html?hero=m_21) | [双敌激光](http://127.0.0.1:8000/preview/battle/index.html?hero=m_21&formation=2) | [三敌激光](http://127.0.0.1:8000/preview/battle/index.html?hero=m_21&formation=3) |
| S-07 · 突进斩击 | [单敌斩击](http://127.0.0.1:8000/preview/battle/index.html?hero=s_07) | [双敌斩击](http://127.0.0.1:8000/preview/battle/index.html?hero=s_07&formation=2) | [三敌斩击](http://127.0.0.1:8000/preview/battle/index.html?hero=s_07&formation=3) |
