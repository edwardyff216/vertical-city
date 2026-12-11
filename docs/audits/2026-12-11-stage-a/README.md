# F01 区域旅行续验

在 Godot 4.8 Steam 中打开 [project.godot](../../../project.godot)，按 F5。从新行动完成 F00 配装和配给，进入 F01 区域图。原生采集从同一个入口发送鼠标和键盘事件，使用独立的配置与存档。画面为 Windows D3D12 Forward+，1280×720。

## 原作与本作的同类操作

原作证据为 NeatPick 的 PC 1.0 公开无解说实际游玩录像，以下时间来自逐段播放核对。原版安装构建 `7766853` 在本机报告进程运行但没有可操作窗口，因此原作侧采用原始公开视频及发行资料链接。

| 操作 | 《欺诈之地》所见 | 《垂直城塞》实测 |
|---|---|---|
| 离开场景，打开地图 | 地点里有 Open Map，地图展示完整绘制的区域地貌。道路和地标分布于地貌。[10:18 场景入口](https://www.youtube.com/watch?v=kyoNAvpqk80&t=618s) · [22:13 区域图](https://www.youtube.com/watch?v=kyoNAvpqk80&t=1333s) | 区域图展示 F01 泵站地貌以及四个具名地点。[区域图](A_02_region_map.png) |
| 悬停与选点 | 悬停 Harbour 和 Gutted Yote 的标记可见任务及地点信息。场景随后转为旅行；这段录像未出现额外确认框。[22:16–22:19](https://www.youtube.com/watch?v=kyoNAvpqk80&t=1336s) | 地标及侧栏显示当前、可前往、锁定或旅行中。开放点一次点击提交。区域可达性由地点表与进度条件控制。[旅行反馈](A_02_travel.png) |
| 途中反馈与继续 | 地图有高亮光效，随后插入路遇 Rug 的对话，处理完后抵达 Gutted Yote。录像不足以确认每次旅行是否都有同样的移动轨迹、时间或途中事件。[22:19 反馈](https://www.youtube.com/watch?v=kyoNAvpqk80&t=1339s) · [22:23 路遇](https://www.youtube.com/watch?v=kyoNAvpqk80&t=1343s) · [23:22 抵达](https://www.youtube.com/watch?v=kyoNAvpqk80&t=1402s) | 首次前往工具间可遇到一次工具车停留。保存和继续时保留同一目的地，继续后抵达工具间。停留按数据固定触发，地图高亮及停留时间为本作设计。[途中](A_02_travel_stop.png) · [到达与交谈](A_02_tool_bay.png) |
| 点人物、对话和返回 | 酒馆同屏有多个带标记人物。点选 Irkrow 后展示对话；其他谈话片段可见 Done，返回场景后能再打开地图。[23:22 人物](https://www.youtube.com/watch?v=kyoNAvpqk80&t=1402s) · [23:26 对话](https://www.youtube.com/watch?v=kyoNAvpqk80&t=1406s) · [7:47 结束交谈](https://www.youtube.com/watch?v=kyoNAvpqk80&t=467s) | 点场景内人物或其标记交谈。值班台的巡管工和值班员分别保存，能退出对话、改点另一位或离开回到区域图。[巡管工](A_02_landing_worker.png) · [值班员](A_02_landing_clerk.png) |
| 回访和扩展 | 对话和任务可改变地图目标；部分地点能重新访问。[地图更新和返回说明](https://www.gamepressure.com/griftlands/user-interface/z7c695) · [酒馆服务](https://www.gamepur.com/guides/how-to-heal-health-and-resolve-in-griftlands) | 巡检后可直接回访已开放地点。内通道解锁后，点击值守员可进入既有内部探索，离开后回到对应区域标记。两种地图的进度独立。[回访](02_revisit.png) · [内通道](A_02_inside.png) · [返回区域图](A_02_return.png) |

## 交付与限制

- 51 秒原生录像。约 0:04 看区域图，0:06 选点，0:08 遇到途中停留，0:11 抵达工具间，0:16 回到值班台，0:45–0:49 走过内通道并返回区域图。[原生输入录像](F01_A_travel.mp4) · [录像时间与运行日志](recording.log)。
- Windows 原生采集 28 张画面，0 失败、0 跳过。严格静态检查 0 错误、0 警告。[原生截图日志](native.log) · [严格静态检查](static-check.log)。
- 完整无头回归 78 通过、0 失败、0 跳过。覆盖途中存读档、多角色交谈、内外地图入口、三种巡检解决方式与原有的整塔模拟。[完整回归](regression.log)。
- 已支持 4 个具名地点、5 个可选择人物和一次可存读档的途中停留。区域进度记录当前位置、待到达地点及停留记录；问路、回访和离开内通道不会额外推进房间或重复发奖。
- 今后仍需逐项确认原作的精确画面、移动轨迹、不同剧情和输入条件。F01 以本作美术、地点和 UI 落地；A 的 1:1 视觉验收和全塔扩展尚未完成。旧档保留原房间图，新行动走区域图。B/C 沿用 F01 巡检机的部分实现。

## 美术来源

[f01_pumpworks.png](../../../assets/backgrounds/travel/f01_pumpworks.png)，使用内置图像生成工具新建，原作素材未进入工程。提示词如下。

> Use case: stylized-concept. Asset type: original background for the regional travel map of an industrial tower card game. Create a wide landscape, approximately 16:9, showing one enormous enclosed diesel pumping deck viewed obliquely from above, an original ink-and-gouache environment illustration with architectural clarity. A slate-green steel, weathered brass, asphalt and off-white warning paint palette, deep warm black shadows, very restrained rust orange. The enclosed factory floor contains overhead gantries, broken concrete plateaus, huge oil-return pipes and physical walkways, with clear differing silhouettes. Arrange four distinct sites around these normalized positions: x=.21 y=.59 a modest shift desk and covered foreman's booth in the southwest, x=.38 y=.29 a maintenance tool shed on an elevated northwest catwalk, x=.67 y=.56 two large horizontal return-pipe valves at an inspection gate, x=.84 y=.28 a dark reinforced passage in the northeast. Clear walkable spaces link these sites so later UI markers can be read. The lower edge shows a dark deep grated service trench, upper area shows factory structure. Portrait-like human figures are absent. No HUD, no UI, no icons, no signage, no letters, no words, no watermark, no framing border. No references to any existing game or franchise; this is a novel dieselpunk site.

[f01_shift_crew.png](../../../assets/characters/locations/f01_shift_crew.png)，用内置图像生成工具制作的原创两姿态透明图集，分别用作值班员和工人。其他岗位复用工人图集及各自色调。岗位立绘尚未做角色设定签收。

> Use case: stylized-concept. Asset type: one transparent two-character sprite atlas for a 2D dieselpunk card-game location scene, full-body NPC figures. In a landscape canvas of approximately 3:2 aspect, make two distinct standing workers, one centered strictly within each vertical half, with generous fully transparent separation and clear padding at all outer edges. The left character is a tired shift clerk with a muted ochre canvas vest, soot-dark work trousers, sturdy boots, dented brown industrial helmet and clipboard held casually to the chest. The right character is a pipe fitter in desaturated blue-green canvas overalls and a scuffed blue-grey hardhat, thick gloves, heavy boots and a small folded rag hooked to the belt. Distinct silhouettes and proportions, both facing the viewer three-quarters, grounded neutral posture. Authored ink and gouache, subtle chipped fabric and grime, warm brass accents and cold shadows, readable game-quality shapes, hand-painted shading, neutral industrial light. Both figures the same approximate height and feet on the same baseline, each must stay entirely within its own half. Genuine transparent background, isolated full bodies, no floor, no shadows outside figures, no divider, no scenery, no text, no logo, no watermark. Original concept, not based on an existing game's characters.
