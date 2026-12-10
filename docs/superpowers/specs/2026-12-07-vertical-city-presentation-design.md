# 《垂直城塞 / 巴别塔》前端表现与美术资产规范

**评审稿 v1.1 · 2026-12-07**　适用对象：Godot 前端、美术、技术美术、战斗接口维护者。

首个可玩演示设在 **F01 柴油泵站**。S-01 用「单发点射」击中带盾巡检机。玩家先看到枪口闪光和一次轻微后坐，再从护盾和血条读出这一发的结果。换成 M-21 或 S-07 后，同一个播放器可以演示机械指令与近战挥击。另设倒塔 Boss 场景检验冲击帧。

## 1. 工程边界与视觉决策

沿用工程的 **Godot 4.7、GDScript、1920 × 1080 逻辑画布、1280 × 720 默认窗口、canvas_items / expand**。建议用独立预览场景承载 Mock，并通过构造或场景装配注入数据源。直接把每个控件接到 EventBus 虽能快速显示单个通知，但打开地图再返回、重进战斗、断点回放都需要恢复完整画面。统一的只读快照能让同一套 UI 覆盖这几种情况。

后端负责战斗时序与数值、抽弃牌、合法操作和地图拓扑。前端负责把已有结果编排成画面、维护交互焦点、向数据源提交玩家意图。演示使用事先写好的结果。项目现有 [架构规范](../../../ARCHITECTURE.md) 与 [EventBus](../../../scripts/core/event_bus.gd) 是正式接入的依据。本文新增的是前端端口和资产格式。

参考报告第 2 页讨论了墙挂终端如何统一承载地图与任务，第 6–7 页讨论工业物件的比例、轮廓、几何标记和留白。本案据此让战斗顶栏和地图共用楼层铭牌，战场保留材料质感，把大面积留白给敌人意图和卡面文字。具体色值、世界设定和动效规格取自本次需求。

| 场景 | 美术做什么 | 玩家首先读到什么 |
|---|---|---|
| F01–F04 底层 | 柴油泵、蒸汽泄压阀、赛博义件、特斯拉线圈，以受力结构和管路表现尺度 | 人物与敌人的外轮廓、武器朝向 |
| F05–F07 中层 | 航天磁带柜、原子仪表、装饰艺术式中轴与阶梯纹 | 标准化设备编号、路线分支 |
| F08–F12 高层 | 发条传动、生物导管、纳米阵列、太阳反射面、宗教仪仗 | 倒置结构、仪式中心与 Boss 动作 |

界面底板用炭黑 `#121719`，主体文字用骨白 `#edf0e8`。**信号绿 `#d2ff3c` 留给当前操作**，如选牌、合法目标、可达节点和键盘焦点；深底用绿线，绿底用深色字。伤害用暖红和负数，格挡用冰蓝和盾形。正文沿用工程中文无衬线字体回退，编号和计数用等宽数字。攻击意图显示“刀形 + 6 × 2”，格挡显示“盾形 + 4”。卡面画有重量、接缝和使用痕迹的器物；卡名、费用和效果由 UI 排版。

八族共用一套轮廓可辨的徽记：**首 head、目 eye、舌 tongue、耳 ear、口 mouth、鼻 nose、手 hand、足 foot**。族徽位于卡名旁，类别固定在说明区上沿。共工、西西弗斯、教皇 / 终产者保留为塔内核心意象。起始角色按三张参考图的顺序登记；表中色值为首轮屏幕调色建议。

| 屏显 / 资产 ID | 流派 | 识别轮廓 | 主色 primary | 辅色 secondary |
|---|---|---|---|---|
| S-01 / `characters.s_01` | 枪械 `firearm` | 高马尾、斜切长风衣；亮黄标出帽沿和下摆折面 | 瓷白 `#E9E8ED` | 亮黄 `#F5D900` |
| M-21 / `characters.m_21` | 机械 `mechanical` | 鎏金肢体、炭黑不对称长裙、浅色披肩 | 鎏金 `#DEAF4C` | 炭黑 `#29262D` |
| S-07 / `characters.s_07` | 冷兵器 `melee` | 绯红肢体、短夹克和短裤；橙色滚边勾出手臂动作 | 绯红 `#CD3943` | 橙 `#F38836` |

战斗按玩家 `ActorView.unitAssetId` 绑定主题，卡框的色带用 primary、饰边用 secondary，保留卡类图形与升级框。能量球外壳用 secondary，核心用 primary，数值单独排版。VFX 配方的发光层和轮廓层分别取施法者的主题色；M-21 的炭黑用于包边，亮部用金色。S-07 的黑底取通用炭黑。焦点、血量、格挡沿用各自的语义色。

## 2. 美术交付目录

以下是**确认后建立**的目录树。花括号逐项展开；尖括号表示由条目 ID 填入的可重复目录或文件。每类的 `catalog.json` 收录该类的全部条目。

```text
assets/
├── manifest.json
├── characters/
│   ├── catalog.json
│   ├── heroes/{s_01,m_21,s_07}/character.json + {idle,attack_light,attack_heavy,skill,hurt}_1.png
│   ├── enemies/normal/<unit>/unit.json + {idle,attack,hurt}.png
│   ├── enemies/elite/<unit>/unit.json + {idle_1,idle_2,attack,defend,hurt}.png
│   └── enemies/boss/<unit>/unit.json + {idle_1,idle_2,charge,attack,ultimate,hurt,phase2_idle}.png
├── cards/
│   ├── catalog.json
│   ├── presentations.json
│   ├── illustrations/{attack,skill,power,status,curse}/<card>.png
│   ├── frames/{attack,skill,power,status,curse}/{base,upgraded}.png
│   └── backs/{standard,<deck>}.png
├── relics_potions/
│   ├── catalog.json
│   ├── relics/<relic>.png
│   └── potions/<potion>/{shell,fluid,label}.png
├── backgrounds/
│   ├── catalog.json
│   ├── battle/{lower,middle,upper}/<location>/{far,mid,near}.png
│   ├── boss/<encounter>/{far,mid,near}.png
│   └── rooms/{base_hideout,shop,treasure}/{far,mid,near}.png
├── map/
│   ├── catalog.json
│   ├── blueprint/{tower_lower,tower_inverted,diagonal_cut}.png
│   ├── layouts/tower_section.json
│   ├── nodes/{normal,elite,boss,rest,shop,treasure,unknown}.png
│   └── states/{locked,reachable,current,visited}.png
├── events/
│   ├── catalog.json
│   └── illustrations/{lower,middle,upper,shared}/<event>.png
├── vfx_icons/
│   ├── catalog.json
│   ├── recipes.json
│   ├── intents/{attack,multi_attack,defend,buff,debuff,unknown}.png
│   ├── statuses/{buff,debuff}/<status>.png
│   ├── sequences/<effect>/<frame>.png
│   └── textures/{spark,smear,noise,tracer}.png
├── ui/
│   ├── catalog.json
│   ├── menu/key_visual.png
│   ├── hud/{top_bar,health_bar,block_badge}.png
│   ├── hud/energy/{housing,core,glow}.png
│   ├── hud/piles/{draw,discard,exhaust}.png
│   ├── controls/end_turn/{normal,focus,pressed,disabled}.png
│   ├── panels/{modal,tooltip,card_choice}.png
│   ├── cursors/{default,target,forbidden}.png
│   └── emblems/{head,eye,tongue,ear,mouth,nose,hand,foot}.png
└── meta/
    ├── catalog.json
    ├── cutscenes/<sequence>/shot_<nn>.png
    ├── compendium/{background,entry_plate}.png
    └── achievements/<achievement>.png
```

**命名与换图**

- 文件和目录用 ASCII 小写 `snake_case`；楼层文件用 `f01`–`f12`，屏显为 F01–F12。序列帧从 `01.png` 起。主角每槽从 `<slot>_1.png` 开始，第二张用 `<slot>_2.png`，可选死亡扩展用 `down_1.png`、`down_2.png`。敌人保留各档姿态名。序列和分镜的播放顺序由清单指定。
- 公共资产 ID 用点分命名，例如 `characters.s_01`、`cards.aimed_shot`、`map.node.elite`、`ui.emblem.hand`。ID 跨目录唯一。场景引用 ID；目录调整只改清单。美术交同规格、同路径的成品即可覆盖占位图。正式后端的 `art_id / sprite_id / icon_id` 由前端适配表转为这些 ID。
- 以下为首版建议尺寸，单位为源图像素。角色普通 512²、精英/主角 768²、Boss 1024²；同一单位所有动作严格等大。卡插画 768 × 512，卡框 512 × 720，事件定幅 1280 × 720，场景合成基准 1920 × 1080，图标 128²。背景运动方向另留出血，并将安全区记入美术模板。
- 角色、图标、叠层导出透明 RGBA PNG，色彩空间 sRGB。角色关闭自动裁边和逐帧重心居中，原图以面向右侧为基准。UI 九宫格记录边距，卡框留出透明插画窗。背景前景层和药水叠层使用同画布。可本地化文字、实时数值和按钮标签均由控件绘制。

### Manifest 与占位管线

v1 采用 **JSON 入库，TypeScript 仅作契约记法**。Godot 按字段校验后载入。路径相对所属 JSON：总表指向九张分表，分表指向本类的 PNG 或配置，单位配置引用同目录的帧。禁止使用跨层相对路径；跨类别复用以 ID 引用。

```ts
type Category = "characters" | "cards" | "relics_potions" | "backgrounds"
              | "map" | "events" | "vfx_icons" | "ui" | "meta"
type ID = string
type Pair = [number, number]
type Manifest = { schemaVersion: 1, catalogs: Record<Category, string> }
type Catalog = { schemaVersion: 1, category: Category, entries: Entry[] }
type Image = { kind: "image", src: string, sizePx: Pair }
type Entry = { id: ID, label: string } & (
    Image
  | { kind: "unit", src: string }
  | { kind: "hero_sprite" | "card_presentations" | "vfx_library", src: string }
  | { kind: "map_layout", src: string }
  | { kind: "layers", sizePx: Pair, layers: { imageId: ID, parallax: Pair }[] }
  | { kind: "sequence", loop: boolean, frames: { imageId: ID, holdMs: number }[] }
  | { kind: "nine_slice", imageId: ID, marginsPx: [number, number, number, number] }
  | { kind: "card_skin", artId: ID, frameId: ID, upgradedFrameId: ID, backId: ID,
      emblemId?: ID }
)
```

| 类别 | 运行时读取方式 |
|---|---|
| characters | `hero_sprite` 指向各主角的 `character.json`，`unit` 指向敌人的 `unit.json`。多个实例可共用一个定义。 |
| cards | 插画、框和背用 `card_skin` 组合；`card_presentations` 指向按后端 defId 索引的 `presentations.json`。升级标志从卡实例读取。 |
| relics_potions | 遗物读 `image`；针剂以 `layers` 依次叠外壳、试剂和标签。 |
| backgrounds | `layers` 从远到近绘制，二维视差系数建议为 0.08、0.25、0.50；每层方向可单设。 |
| map | 蓝图、节点和状态为 `image`；`map_layout` 给出楼层在两段塔体上的标记坐标。 |
| events | 每张事件画为 `image`，使用固定 16:9 画窗，选项和说明排在画外。 |
| vfx_icons | 意图、状态和粒子贴图为 `image`，序列帧为 `sequence`。`vfx_library` 指向 `recipes.json`，其中的配方按短键 vfxId 组合已有资源。 |
| ui | HUD、指针、徽记为 `image`；能量球为 `layers`；按钮和弹窗可用 `nine_slice`，边距顺序为左、上、右、下。 |
| meta | 图鉴底图、成就为 `image`；过场引用有序 `sequence`，阅读模式可手动翻至下一张。 |

例如 `cards/catalog.json` 中的一条插画记录如下，皮肤通过 `artId` 指向它。

```json
{"id":"cards.art.aimed_shot","label":"单发点射","kind":"image","src":"illustrations/attack/aimed_shot.png","sizePx":[768,512]}
```

占位生成器按清单枚举条目，以稳定 ID 生成色块、剪影和标签。单位每帧共享足底基线，以肩、前臂、轮廓缺口区分待机、出手和受击；在调试叠层画十字挂点。**缺文件才生成**，成品图不会被批量重跑覆盖。运行时未知 ID 用类型对应的几何占位，记录一次缺失 ID 和引用来源。导入验收检查版本、全局 ID 冲突、引用类型、路径大小写、组合循环、图像尺寸、帧预算与锚点范围；导出预设包含 JSON 目录，成包后再从演示场景验证一次读取。

## 3. 角色、卡牌与多图播放器

### CharacterSpriteConfig · 五个主角动作槽

每个主角交付一份 `character.json`。五槽是美术与播放器的共同词表。第一批每槽一张，共五张；任选一槽交第二张，仍使用原槽名。双图待机常用六张总预算。参考图中的正、侧、背面供统一服装比例和颜色，战斗帧在同一视角另行对位。

```ts
type CastPose = "attack_light" | "attack_heavy" | "skill"
type HeroSlot = "idle" | CastPose | "hurt"
type PoseClip = { frames: [string] } | { frames: [string, string], fps: number }
type CharacterSpriteConfig = {
  schemaVersion: 1, id: ID, displayCode: string,
  weaponStyle: "firearm" | "mechanical" | "melee",
  palette: { primary: string, secondary: string },
  canvasPx: Pair, pivot: [0.5, 1], attackAnchor: Pair, hitAnchor: Pair,
  poses: Record<HeroSlot, PoseClip>,
  down?: PoseClip
}
```

单图保持，双图在该槽的有效时间内交替。两帧 idle 的 fps 取 3–4，动作双图可按动作持续时间调速。idle 持续到首次动作，施法结束回 idle，hurt 由受击反馈驱动。死亡进入独立的可选 down 扩展，缺省持住 hurt 并灰化。帧切换只换图，发射与命中由事件组的拍点触发。五个必填槽、每槽 1–2 个有效帧、正数 fps、六位十六进制 sRGB 颜色和同画幅 PNG 均在入库时校验。施法者的 attackAnchor 标在点射枪口、机械指令发出处或挥击起点，hitAnchor 标在躯干。实际挂点由美术逐个对齐。

以下是 S-01 的示例。坐标先用于占位对位，成品图入库时可调整。

```json
{
  "schemaVersion": 1, "id": "characters.s_01", "displayCode": "S-01", "weaponStyle": "firearm",
  "palette": {"primary":"#E9E8ED","secondary":"#F5D900"},
  "canvasPx": [768,768], "pivot": [0.5,1], "attackAnchor": [0.80,0.45], "hitAnchor": [0.50,0.48],
  "poses": {
    "idle": {"frames":["idle_1.png","idle_2.png"],"fps":4},
    "attack_light": {"frames":["attack_light_1.png"]},
    "attack_heavy": {"frames":["attack_heavy_1.png"]},
    "skill": {"frames":["skill_1.png"]},
    "hurt": {"frames":["hurt_1.png"]}
  }
}
```

### CardPresentationConfig · 每张卡三项

```ts
type MotionType = "none" | "lunge" | "recoil"
type CardPresentationConfig = { casterPose: CastPose, motionType: MotionType, vfxId: string }
type CardPresentationTable = { schemaVersion: 1, cards: Record<string, CardPresentationConfig> }
```

`cards/presentations.json` 的键是后端卡牌定义 ID（defId）。三个值分别传给姿态播放器、施法者位移播放器、全局特效库；它们可自由搭配。同一张通用牌被三名角色使用时，各自播放自己的同名姿态，取自己的主题色。枪械、机械、冷兵器标签用于图鉴与角色选择，播放器只按表中的三项执行。

```json
{
  "schemaVersion": 1,
  "cards": {
    "aimed_shot":    {"casterPose":"attack_light","motionType":"recoil","vfxId":"bullet_tracer"},
    "command_drone": {"casterPose":"skill","motionType":"none","vfxId":"drone_laser"},
    "cleave":        {"casterPose":"attack_heavy","motionType":"lunge","vfxId":"heavy_cleave"},
    "barrier":       {"casterPose":"skill","motionType":"none","vfxId":"shield_hex"}
  }
}
```

| 组件 | 读取内容 | 行为 |
|---|---|---|
| UnitFramePlayer | 当前施法者、casterPose | 一次出牌进入一次指定姿态，持续到表演组结束。角色控制器只需要支持三种施法姿态。 |
| JuicePlayer | motionType、当前朝向 | none 保持站位；lunge 沿朝向向目标短进，在命中后归位；recoil 在发射拍沿朝向反向微退并归位。建议首调分别为 0、48、10 个逻辑像素。受击方击退另行处理。 |
| VfxPlayer | vfxId、双方挂点、施法者 palette | 世界坐标在 emit/contact 的实际姿态上采样。镜像、位移和呼吸同时作用于贴图及挂点，发射时先采样枪口再起后坐。 |

**全局 VFX 配方。** `vfx_icons/recipes.json` 的格式为 `{schemaVersion: 1, effects: Record<string, VfxRecipe>}`。vfxId 是这张表的开放键，例有 `slash_arc`、`heavy_cleave`、`bullet_tracer`、`muzzle_burst`、`drone_laser`、`electric_arc`、`shield_hex`、`buff_pulse`、`debuff_glitch`。每个配方引用清单已登记的图或序列。下例三个图层分别在枪口、枪口至躯干的连线、躯干上播放。

```json
{
  "schemaVersion":1,
  "effects":{
    "bullet_tracer":{
      "emitMs":35,"contactMs":85,"endMs":200,
      "layers":[
        {"at":"emit","mount":"caster.attack","assetId":"vfx_icons.seq.muzzle_burst","tint":"secondary"},
        {"at":"emit","mount":"attack_to_hit","assetId":"vfx_icons.tex.tracer","tint":"primary"},
        {"at":"contact","mount":"target.hit","assetId":"vfx_icons.seq.impact","tint":"secondary"}
      ]
    }
  }
}
```

配方的时间均为单拍局部毫秒，满足 0 ≤ emitMs ≤ contactMs ≤ endMs。mount 可选 `caster.attack`、`caster.hit`、`target.hit`、`attack_to_hit`；tint 取 primary、secondary 或纹理原色 original。连线用两端挂点定向与拉伸。每拍施法者层播一次，目标层和连线按权威目标实例各播一次。自身盾或 Buff 的目标为施法者，落点是自己的 hitAnchor；无目标装填仅播施法者层。连续命中按 beat 依次调度，短暂循环的姿态可跨多个拍。卡牌 VFX 负责招式特征，通用受击模块负责闪白、回弹、飘字与震动，同一命中共享一次接触时刻。

加载时校验三字段恰好齐全、枚举合法、vfxId 和图层资产可解析。预览遇到漏配可显示缺失 ID，用中性 skill、原地和无特效完成该动画组；权威结果照常呈现。**扩牌验收**：复制一条卡牌配置，保留 `attack_light + recoil`，把 vfxId 改为 `electric_arc`。同一张 S-01 姿态图应播出电弧；新增配方也只涉及全局 VFX 库及其图层资产。

### 敌人配置与帧预算

```ts
type Pose = "idle" | "idle_1" | "idle_2" | "attack" | "defend" | "hurt"
          | "charge" | "ultimate" | "phase2_idle" | "smear"
type ClipName = "idle" | "attack" | "defend" | "hurt" | "death"
              | "charge" | "ultimate" | "phase2_idle"
type Step = { pose: Pose, holdMs: number, marker?: "emit" | "contact" }
type Clip = { loop: boolean, steps: Step[] }
type Juice = {
  breathScaleY: number, breathPeriodMs: number, lungePx: number, lungeMs: number,
  hitstopMs: number, whiteFlashMs: number, recoilPx: number, reboundMs: number,
  shakePx: number, shakeMs: number, floatRisePx: number, floatMs: number,
  impactFrames: 0 | 2
}
type EnemySpriteConfig = {
  schemaVersion: 1, id: ID, tier: "normal" | "elite" | "boss",
  canvasPx: Pair, pivot: [0.5, 1], hitAnchor: Pair, attackAnchor: Pair,
  poses: Partial<Record<Pose, string>>, clips: Partial<Record<ClipName, Clip>>,
  juice: Juice
}
```

| 档位 | 推荐独立 PNG | 预算内的替代 |
|---|---|---|
| 普通 · 3 | `idle, attack, hurt` | 短暂持住 hurt 后发灰烬并淡出。刀光走公共特效层。 |
| 精英 · 4–5 | `idle_1, idle_2, attack, defend, hurt` | 四张版用 idle_1 叠盾光表示 defend；双图待机仍有 3–4 fps。 |
| 大层 Boss · 6–8 | `idle_1, idle_2, charge, attack, ultimate, hurt, phase2_idle` | 六张版复用 idle_1 配二阶段材质；七张版有独立二阶段姿态；第八张可给 smear。 |

预算按**独立 PNG 数**计算。动作可反复引用同一姿态。一张 smear 可插在“收势 → smear → 挥击”中的第二拍，持续约 25–40 ms。四张精英基础姿态也可将第五张给 smear。没有独立防御、死亡或阶段图时，配置必须写出使用已有姿态的 clip。单位离开战斗时取消剩余动作并复位。

**普通巡检机的完整配置样本**

```json
{
  "schemaVersion": 1, "id": "characters.pump_sentinel", "tier": "normal",
  "canvasPx": [512,512], "pivot": [0.5,1.0],
  "hitAnchor": [0.52,0.46], "attackAnchor": [0.81,0.54],
  "poses": {"idle":"idle.png","attack":"attack.png","hurt":"hurt.png"},
  "clips": {
    "idle":   {"loop":true, "steps":[{"pose":"idle","holdMs":300}]},
    "attack": {"loop":false,"steps":[{"pose":"idle","holdMs":65},{"pose":"attack","holdMs":90,"marker":"contact"},{"pose":"idle","holdMs":110}]},
    "defend": {"loop":false,"steps":[{"pose":"idle","holdMs":160}]},
    "hurt":   {"loop":false,"steps":[{"pose":"hurt","holdMs":100}]},
    "death":  {"loop":false,"steps":[{"pose":"hurt","holdMs":240}]}
  },
  "juice": {
    "breathScaleY":0.012,"breathPeriodMs":1400,"lungePx":48,"lungeMs":65,
    "hitstopMs":80,"whiteFlashMs":70,"recoilPx":18,"reboundMs":145,
    "shakePx":4,"shakeMs":100,"floatRisePx":52,"floatMs":520,"impactFrames":0
  }
}
```

**坐标约定。** 用原始整画布左上角为 (0,0)，右下为 (1,1)。以足底原点计算局部挂点：`local = (anchor − pivot) × canvasPx`，分量分别相乘。例如巡检机的攻击点约在脚底往右 159、往上 236 个源图像素。显示尺寸、朝向、呼吸、前冲共同作用于图与挂点；完整变换后再投到 VFX 层坐标。朝左时用同一父节点镜像一次。世界站位、点击区、血条与意图固定在站位层。调试模式在每个姿态上叠足线、两个挂点和点击框，便于美术对位。

### 一个命中拍怎样播放

| 时刻 / 触发 | 独立表现模块的职责 |
|---|---|
| 等待输入 | `UnitFramePlayer` 以 250–333 ms/张轮放双待机；沿脚底原点轻微纵向呼吸。单图怪只呼吸。 |
| 已确认的动作 | 主角收到 CardPlayed 后按卡配置选姿态、位移和 VFX，配方驱动拍点。敌方按招式 clip 及其 emit/contact 标记调度；两条路径共用站位、挂点变换和受击模块。 |
| contact 到达 | 同批命中记录逐个指定施受方。选中 hurt 图并白闪，输出已结算的扣血与吸收量；全挡出盾光和格挡数字。生命流失单用扣血反馈。需要的效果在此拍各触发一次。 |
| 顿帧 60–100 ms | 推荐常速 80 ms；以局部实时时钟控制，冻结本拍攻受双方位移、姿态与闪白衰减。UI、输入、网络/本地收包继续。顿帧结束再推进击退、回弹和飘字。 |
| 回弹 / 死亡 | 在命中瞬间缓存世界挂点，飘字独立上浮；单位退回站位。死亡优先，播完 hurt + 消散后回收。多段技按后端命中顺序播放，群攻同拍可并行。 |
| Boss 大招 | `charge → ultimate → 恢复`。战场合成层用亮度阈值生成黑白剪影，**实际绘制一帧正片、下一帧反片**后撤掉覆盖层。计渲染帧，快进和顿帧期间仍可绘制两次；HUD 保持清楚。阶段变化由显式事件或快照恢复。 |

复用项目 `VfxLayer` 的刀光、电弧、灰烬和飘字。震动只绑定战场容器；现有斩击自带震动，同一命中由一个入口控制幅度。角色白闪材质逐实例设置，保证不误闪相同贴图的其他敌人；受击峰值输出纯白并保留原 alpha。使用已有屏幕震动开关和快速模式，另给预览提供“减弱闪烁”选项，将 Boss 全场反色改为局部轮廓脉冲。切场、跳过或回放重置时清除局部计时、特效、材质参数与临时位移。

工程已有以脚底为原点的 [EntitySprite](../../../scripts/visuals/entity_sprite.gd) 与 `set_sprite`、`play_attack`、`play_hit` 等入口。新战场用同一个单位视图包住 PNG 播放器与旧图形占位；已登记巴别塔素材走 PNG 路径，原工程精灵可走既有绘制入口，每次只启用一个动作播放器。这样可以保留既有画廊和调用者。

## 4. 战斗主界面与塔体蓝图

```text
┌ F01  柴油泵站   │ S-01  ♥ 42/48   金币   遗物   针剂      地图  牌组  设置 ┐
│                                 刀 6×2              盾 4            │
│      S-01                     泵站巡检机 A       泵站巡检机 B        │
│      HP / 盾                   HP / 盾             HP / 盾           │
│      状态                       状态                状态             │
│                                                                    │
│ 能量 2/3     [手牌]  [选中的牌 ↑]  [手牌]  [手牌]        结束回合     │
└ 抽牌堆 8                  当前牌的目标提示               弃牌 2  消耗 0 ┘
```

顶栏常驻。战场左侧约 1/3 给玩家，右侧用固定槽位放敌方单位；敌人意图在头顶，血条、盾、状态在脚线附近。按扇形铺开的手牌占底部约 30%，放大选中牌，保持上方敌人意图可见。结束回合位于右侧固定操作区。鼠标可点击“牌 → 目标”或拖拽；键盘可切牌、切目标、确认、取消。无目标的牌直接提交，同类多只敌人靠固定槽位和轮廓焦点分辨。出牌结果抵达前保留卡牌，拒绝时回到原槽并显示原因。

场景顺序沿用 `ScreenContainer → TopBar → MapOverlay → Modal → Tooltip/Toast`。战场内部顺序为远中近景、角色、命中特效、战场冲击覆盖，再到固定战斗 HUD。地图和牌堆打开时遮挡底层输入；窗口变宽优先扩展背景，按钮依安全区锚定。1280 × 720 验收时，以正常观看距离读清费用、意图伤害、敌人 HP 和结束回合文字。

**地图采用一张剖面、两组楼层定位。** 首版建议在 **F06 → F07** 横跨斜切面：左侧正立塔体从 F01 向上至 F06，右侧倒扣塔体从 F07 向下至 F12。中层 F05–F07 自然跨过两个构件，三幕归属按楼层保持。转折放在布局数据，方便美术移动断面。

- `tower_section.json` 含 `schemaVersion, cutAfterFloor, bands[]`；每条 band 含 `floorId, segment, startUV, endUV`。坐标取合成蓝图左上为原点的 0–1 范围，分支节点按显式 `laneT` 在该层两端之间定位。Mock 例如 F06 带 Y=0.18、F07 带 Y=0.12、F08 带 Y=0.24；标签和箭头始终正立。
- `MapViewState` 提供 `nodes[{nodeId,floorId,laneT,kind,style}]`、有向 `edges[{from,to}]`、`currentNodeId`、`selectableNodeIds`、`canSelectNext`。锁定用空心暗框，可达用亮边和方向缺口，当前位置用实心定位圈，已走用章印。类型图形与状态图层分开。点击交回原 nodeId。
- 地图叠层通过 `MapSource.open(onChange)` 获取带 `mapId/revision` 的首态和退订句柄；通过 `selectNode(nodeId, mapId, expectedRevision)` 提交选点。战斗中打开时只读；房间结算后按 canSelectNext 和 selectableNodeIds 开放输入。后端确认后再移动当前位置。
- 当前工程采用每幕多行与 Boss 行。正式适配需要后端节点身份到显示楼层与槽位的映射；一层可有多个节点。前端照给定边画线，选点采用数据源给出的合法集合。映射缺失时可显示工程原楼层标签，十二层版式以显式映射或固定 Mock 验收。

## 5. State / Event / Command 接入

场景只依赖一个注入的 `BattleSource` 端口。其四个操作为 `open(onBatch) → {initialState, unsubscribe}`（在同一版本边界订阅）、`submit(command) → reply`、`resync() → state` 和 `inspectPile(kind, revision) → {revision, cards, displayOrder}`。牌堆查询仅返回该局面允许公开的牌及浏览顺序，过期结果丢弃。正式适配器从既有查询与通知构造相同格式，Mock 按本地预录步骤发包。端口与资产加载器分别版本化。

| 数据 | v1 核心字段 | 用途 |
|---|---|---|
| `BattleState` | `schemaVersion, battleId, revision, floorId, backgroundId, turn, phase, activeActorId, actors[], hand[], energy{current,max}, piles{draw,discard,exhaust}, legalActions[], pendingChoice, runHud, result` | 权威画面快照。runHud 含金币、遗物及计数、药水槽；result 可空。pendingChoice 可空，出现时带 choiceId、标题、候选 CardView、minSelect、maxSelect、canCancel，可从快照恢复选牌弹窗。 |
| `ActorView` | `actorId, unitAssetId, name, side, slot, facing, hp, maxHp, block, statuses[], intent, phaseTag, lifeState` | actorId 为本战实例。intent 提供图标、动作名、已解析的伤害/连击显示文本；statuses 含图标、层数、说明。 |
| `CardView` | `cardUid, defId, skinId, name, type, upgradeLevel, costText, rulesText` | 展示本实例的有效费用与文案。同名两张牌保留两个 cardUid。legalActions 给出是否可打、原因、目标模式与合法 actorId。 |
| `BattleBatch` | `battleId, fromRevision, stateAfter, cues[], causedByRequestId?` | 一次提交边界，stateAfter.revision 为下一版；没有动画也可提交新快照。由输入触发时回传 requestId，供 UI 解除对应等待。 |
| `Cue` | `eventId, groupId, beat, kind, actorId?, targetId?, at, payload` | CardPlayed 带施法者、cardUid 和 defId；同组各拍的结果记录提供实际目标。beat 从 0 起，at 为 start / emit / contact / end。伤害 payload 包含 hpLoss、blocked、hpAfter、blockAfter、damageKind。 |
| `Command` | `requestId, battleId, expectedRevision, kind, args` | PlayCard(cardUid,targetId?)、EndTurn、UsePotion(slot,targetId?)、ResolveChoice(choiceId,cardUids)。答复带 requestId；接受时给 appliedRevision，拒绝时给原因。 |

前端缓存最新权威快照；动画层可保留前一版的角色视觉节点和显示数值，在 contact 切到该次 `hpAfter/blockAfter`，批次末对齐 `stateAfter`。即使目标在新快照中已移除，也能在旧站位播完消散。玩家操作只按最新可操作版本提交，处理中抑制重复输入。单纯切目标、悬停、查看提示仍可操作。

点击「单发点射」发出以下命令。r1 的批次给出已确认的 CardPlayed 及命中结果。适配器从 `card_played(card_instance, target_index)` 取得实例 uid 和 def_id，规范化为字符串 cardUid 与 defId；卡牌在进入弃牌堆后仍可凭事件中的 defId 查表。群攻或随机目标取该拍的结果记录，先解析完整批次再播放。一次群攻同时命中 E1、E2 时，枪口只闪一次；两次连击的 beat 0、1 则各启动一次发射与命中。事件按 eventId 去重，同一实例下次打出时有新的 groupId。

```json
{"requestId":"req01","battleId":"demo_f01","expectedRevision":0,"kind":"PlayCard","args":{"cardUid":"c101","targetId":"E1"}}
```

```json
[
  {"eventId":"ev02","groupId":"shot01","beat":0,"kind":"CardPlayed","actorId":"P1","targetId":"E1","at":"start","payload":{"cardUid":"c101","defId":"aimed_shot"}},
  {"eventId":"ev03","groupId":"shot01","beat":0,"kind":"Damage","actorId":"P1","targetId":"E1","at":"contact","payload":{"hpLoss":4,"blocked":2,"hpAfter":14,"blockAfter":0,"damageKind":"attack"}}
]
```

| 收到的情况 | 前端行为 |
|---|---|
| 首次打开、重新挂载或切换战斗 | 直接绘制当前快照，清掉旧队列和事件游标；只接收快照版本之后的批次。订阅与取首帧以同一版为界，避免初始化漏包。 |
| 连续批次、重复批次 | 先校验 battleId 和版本；在本战按 eventId 去重。顺序排入表现队列，快进可跳至最新快照。 |
| 版本缺口、等待命令时重连 | 请求最新快照并清空过时动作，重新绑定手牌和目标。拒绝或过期命令展示原因并释放输入；接受后在本地 revision ≥ appliedRevision 时释放对应请求，兼容快照先于答复抵达。 |
| 伤害与动作通知 | 主角由 CardPlayed 启动卡牌表现组，敌人由 Attack / Ultimate 启动招式 clip；Damage / Block / Heal 等记录提供结果。单独发生的持续伤害只触发结果反馈。敌方通用 clip 缺少标记时使用首个有效姿态触发一次。 |

对接 Godot 时，`combat_state_changed()` 是重新查询的通知；`card_played` 已经发生；`damage_dealt` 携带 blocked、unblocked 等结果。适配器需要战斗方可读的手牌实例、最终费用和意图、合法目标，以及一次操作完成后的快照边界。对按 enemy_index 发出的通知，在采集当下就映射到稳定实例；对以 index 收参的命令，在提交时用当前版本反查。特效统一由 director 派发，已有的 `vfx_requested` 等显式请求按来源选择一个入口。异步选牌保留工程既有 request_id，在边界把 UI 选的 UID 映射回后端所等待的实例。具体权威查询和命令调用点留待另一个工作区提供。

已可利用的读取位置包括 [CombatState](../../../scripts/combat/combat_state.gd) 的 player、enemies、hand 和各牌堆。[ActionManager](../../../scripts/combat/action_manager.gd) 可等待选牌；进入等待时适配器先发布含 pendingChoice 的中间快照，并立即开放该 choiceId 对应的确认/取消输入。其余战斗操作继续受该版 legalActions 控制，直到选择被消费。

### 本地 Mock 剧本

确认后新增 `res://scenes/preview/battle_preview.tscn` 与 `res://preview/fixtures/`。独立场景可用 Godot 的“运行当前场景”打开；选择剧本、手动出牌或自动回放、单步看命中、重置。每步保存**输入匹配条件、完整后态、一次性事件**。Mock 只匹配输入并取下一条记录，复位时回到固定首态。

| 文件与步骤 | 预录状态和动作 | 观察点 |
|---|---|---|
| `f01_pump_station.json` · r0 | S-01（P1）为 42/48 HP、0 盾、3/3 能量；巡检机 E1 为 18/18 HP、2 盾，意图攻击 5；手牌 c101 单发点射（aimed_shot）、c102 隔板防御（barrier）。抽 8、弃 0、耗 0。 | 点射只允许指向 E1；防御由结算指定自身。 |
| r0 → r1 | c101 → E1。能量 2、弃 1；攻击组内先出牌、再接触，记录 blocked=2、hpLoss=4、hpAfter=14、blockAfter=0。 | 姿态为 attack_light，枪口闪光、曳光线、轻微后坐各触发一次，盾吸收与掉血各有反馈。 |
| r1 → r2 | 打 c102。能量 1、弃 2，P1 获得 5 盾。 | skill 姿态保持原地，shield_hex 落在 P1 的 hitAnchor。 |
| r2 → r3 → r4 | 结束回合。r3 敌方攻击 P1，blocked=5、hpLoss=0、hpAfter=42、blockAfter=0；r4 进入下一玩家回合、能量 3，按固定清单抽 3 张（抽 5、弃 2、耗 0）。 | 全挡无红色扣血，回合交接、抽牌和输入恢复可见。 |
| `f01_sentinel_death.json` | E1 为 4 HP，同型 E2 为 10 HP；一张预录攻击令 E1 死亡，E2 保持原状。 | 同图两实例只闪一个，旧挂点可播完灰烬和飘字。 |
| `f01_weapon_styles.json` | 同一预览站位依次装配 S-01 单发点射、M-21 机械指令（command_drone）、S-07 重劈（cleave），三者各演示一次共同的隔板防御。 | 依次得到后坐、原地、前冲，卡框、能量球与配方层随装配切色；同一张盾牌使用三套角色色。 |
| `f12_pontiff_ultimate.json` | 预录 Boss 蓄力、二阶段切换和大招；大招命中 P1 后结束该组，再给出战斗结算快照。 | 阶段来自数据；同一大招只触发一对黑白冲击帧。 |
| `tower_fold.json` | F01–F12 固定节点与边，含 F06 → F07、全部七类节点、四组状态和只读/可选模式。 | 断面前箭头向上、跨段后箭头向下；切换地图保留原战斗。 |

## 6. 实施拆分与签收

| 顺序 | 模块与主要交付 | 签收动作 |
|---|---|---|
| 1 | 资产索引、九类分表、校验器、缺图生成器；按本规范放入最小样本 | 每类至少载入一个条目；改一张同规格 PNG 后重开预览可见；错尺寸、缺 ID 有明确诊断。 |
| 2 | BattleSource、MockSource、预览入口和固定剧本 | 离线进入 F01，手动与自动回放得到同一 r4；重置得到 r0；重复事件和过期命令各只处理一次。 |
| 3 | UnitFramePlayer、JuicePlayer、VFX 配方播放器与 BattleDirector；对接现有 VfxLayer 与材质 | 三主角逐人验证五槽，镜像后枪口与刀弧仍对位；同一姿态换 vfxId 可见效果变化；普通怪 3 张、Boss 7 张保持各自档位，Boss 冲击计数为 2。 |
| 4 | 战斗布局、HUD、手牌与目标输入、牌堆、结束回合、意图和弹层 | 点击和键盘均能走完 F01；全挡和穿盾在黑白截图中可读；1280 × 720 与 1920 × 1080 均能看清长卡名、多敌意图和目标焦点。 |
| 5 | 塔体剖面、非战斗房间与外围页面的资产挂载位 | 同一蓝图走通 F01–F12；所有节点图形/状态能辨认；预览可查看营地、商店、宝箱、事件、过场和图鉴皮肤。 |
| 6 | RealBattleAdapter 接入、Mock/真实源切换，成包资源检查 | 用一份真实战斗记录复演；UID、逐段伤害和快照一致；切场/返回无残影；导出包独立加载 JSON 与贴图。 |

### 首战样张与回放评审建议

- **先看一张选牌截图。** 在 1280 × 720 选中 S-01 的「单发点射」，让评审者在同一张图上指出费用、剩余能量、目标和敌人下一击。S-01 的亮黄 `#F5D900` 与焦点绿 `#d2ff3c` 按不透明 sRGB 色块计算，亮度对比约为 1.22:1。建议黄色留在卡框内饰，选中时在深色外缘绘制四个绿色直角标；去色并暂停画面后仍应能找到选中的牌。工业面板上的编号取真实楼层、单位或牌堆数据。[Impeccable 评审量表](https://github.com/pbakaus/impeccable/blob/main/skill/reference/critique-rubric.md) · [Industrial 视觉规范](https://github.com/Ilm-Alan/frontend-design/blob/main/SKILL.md)
- **再看一次快速切牌。** 建议将抬牌补间从 140 ms 起调，键盘焦点在输入当帧更新。连续经过三张牌后，只有最后一张保持抬起。关闭大幅动效时保留静态角标。抬牌属于手牌控件，战斗命中的 80 ms 顿帧仍由独立的局部时钟驱动。[MengTo 的 Animation Systems](https://github.com/MengTo/Skills/blob/main/agent-skills/web-design/animation-systems/SKILL.md)
- **最后看同一发命中的两个版本。** 在 Godot 里回放 S-01 点射的普通命中与全格挡，各看一次常速与关闭震动的效果。检查枪口仅闪一次，盾形与数字能区分吸收和扣血，固定 HUD 始终清楚。把三位主角使用「隔板防御」的静帧按实际显示尺寸并排，还可一次比对主题色、盾形、卡框与挂点。[Game Feel](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/main/skills/disciplines/game-feel/SKILL.md) · [Game UI/UX](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/main/skills/disciplines/game-ui-ux/SKILL.md)

**待确认的首轮默认值**包括独立 Godot 预览入口、F06 → F07 斜切、S-01 对巡检机作为首战。三名合成体、五槽与三字段按补充规格执行。阶段 1–5 可在后端联调前独立完成；阶段 6 需要战斗方提供真实数据读取与命令入口，以及节点到十二楼层的对应关系。
