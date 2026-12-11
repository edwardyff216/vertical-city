# 阶段 A 区域旅行与人物操作

## 对照入口

| 步骤 | 原作证据 | 垂直城塞要求 |
|---|---|---|
| 离开地点 | 公开游玩说明列出离开建筑后点击地图地点。[玩家操作记录](https://steamcommunity.com/id/X-lem/recommended/) | 从地点返回区域图，保留当前位置和行动状态。 |
| 地图构图与标记 | 正式发行页的地图画面显示绘制的区域、道路及分散的图标。早期 PC 指南说明游标悬停可读取地点详情。[发行画面](https://store.steampowered.com/app/601840/Griftlands/) · [地图和控制](https://www.gamepressure.com/griftlands/user-interface/z7c695) | 可访问区域使用连续场地与离散地标。地点可用、当前和锁定有不同样式；悬停与键盘聚焦显示同一说明。 |
| 选择目的地与旅行 | PC 指南记载左键用于地图移动，Klei 发布记录确认旅行画面有玩家位置与地标。早期玩家记录描述点击地点后前往。未核实是否有独立确认页、玩家图标沿道路运动及动画时序。[PC 控制](https://www.gamepressure.com/griftlands/user-interface/z7c695) · [Klei 旅行画面改动](https://kleiforums.com/game-updates/griftlands/455845-r1488/) | 一次主键点击确认已开放地点；前往与到达有明确状态。呈现规则为本作实现假设，地图节点可达性来自地点开放条件和局内状态。 |
| 到达与人物选择 | 公开玩家说明依次列出地图地点和新地点内人物点击；酒馆指南明确指出抵达后找 Fssh 交谈。[PC 操作记录](https://steamcommunity.com/id/X-lem/recommended/) · [地点服务流程](https://www.gamepur.com/guides/how-to-heal-health-and-resolve-in-griftlands) | 主场景内用人物本身作为交互命中区，提供焦点、选择和离开对话。人物分配由地点数据定义。 |
| 对话、回访 | 正式版 PC 评测可见人物、台词和选项。酒馆服务可再次访问。[PC 对话画面](https://www.bit-tech.net/reviews/gaming/pc/griftlands-review/1/) · [酒馆回访](https://www.gamepur.com/guides/how-to-heal-health-and-resolve-in-griftlands) | 按人物 ID 存交谈，按地点 ID 存访问和后果。回访未开放或已损毁人物时提供相应反馈。 |

Steam 正式版安装构建为 `7766853`。客户端报告进程已运行，Windows 自动化列出进程但没有交互窗口。操作时序以可读的公开记录核对；本机重新操作与原作逐步骤录像验收仍待完成。精确地图内容、界面视觉和原作素材不进入工程。原作与本作的截图证据在验收表分别列出。

## 实现与验收

1. 新行动在 F01 打开区域图。区域地标由数据表定义，选中后提交目的地，显示旅行反馈并打开地点。后续站区的房间推进只在进入内通道后提供，保留既有整塔路线及旧档。
2. 场景支持多个可点击的人物和持久对话。巡检口用既有遭遇，B/C 不扩展到新增人物或地点。首批新地点和人员采用暂定的岗位名称及本作素材。
3. 用测试覆盖任意已开放地点的互达、锁定、地点内切换人物、离开、回访、旅行及对话保存。跑完整回归，再从正常启动录制原生输入。标明哪些步骤已有原作证据。
