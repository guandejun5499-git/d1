# 交接文档 · Orbit Roll Roblox Studio 3D 制作（2026-11-24）

> 给 Claude Code 里 Project_D1 新会话的上下文，接 `docs/HANDOFF_ART.md`。
> 阅读顺序：`HANDOFF_ART.md`（角色、美术方向、已定设计）→ **本文件**（Studio 里做到哪、怎么做的、下一步）→ `docs/3D制作计划.md`（后续清单）→ `docs/SESSION_NOTES.md` 第 7–9 节（每轮调整细节）。
> 游戏设计的唯一权威仍是 `docs/火箭发射游戏设计方案.md`。

---

## 1. 协作约定（本会话里用户新增或强调的）

- Claude 是 **Roblox 美术总监**，回复用中文。方向明确就直接做，做完用游戏镜头截图展示，说明重点验收项。
- **规则改动要同步**：设计方案 → 原画（Web Demo 11-30 起不再同步）。Studio 改动同时更新 `studio/world/` 下的脚本和 `SESSION_NOTES.md`。
- **自发光要克制**：用户嫌晃眼，Neon 只留在灯、全息、尾焰、门光边。地台边下方的家园色霓虹细线（RimGlow）是用户点名要保留的。
- **每次改完场景都要复位相机，而且必须是这一轮最后一个 Studio 调用**（用户 11-24 两次指出；保存 `save_place` 之后也要再复位一次，复位后等 1 秒再读一次确认）：带 `camera_position` 的 `screen_capture` 会把 `workspace.CurrentCamera.CameraType` 留在 Scriptable，用户在编辑模式下就无法右键转视角。凡是动过场景的回合，结束前都执行一次，并确认读回 Fixed：
  ```lua
  workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed
  ```
- 截图发白或超时，通常是 Studio 窗口不在前台：请用户切到前台，或改用数值检查（射线、零件数、包围盒）。
- 大改之前先给方案或白盒，用户确认再精做。用户给的反馈通常很具体（「保留最底部」「反过来排」），照做即可，不要顺手改别的。

## 2. Studio 环境

| 项目 | 值 |
|---|---|
| 场景 | 「D1-火箭发射」，placeId **104365800097917**，Team Create，已保存到 **版本 61**（11-25，含 P1 第 12 项组装演出、部件坞铭牌、去黄色虚线；版本 49 = 付费回收支架五轮；版本 36 = 11-24 晚 P0 运行态资产；版本 28 = 邻居家园 + 场景放大） |
| 连接方式 | Roblox Studio MCP（`execute_luau`、`screen_capture`、`save_place`、`start_stop_play`、`character_navigation` 等） |
| Studio 实例 id | 每次重连都会变。先调用 `list_roblox_studios`，按名字找「D1-火箭发射」 |
| 根节点 | `Workspace.OrbitWorld`：`Islands`、`Planets`、`Homes.Home_0`–`Home_5`、`_PartsReview`（临时部件验收台）、`_P0Review`（临时 P0 验收台） |
| 资产 | `ServerStorage.WorldAssets`：`SpaceSky`、`SpaceSky_Alt`；原默认 Baseplate 也收在这里。**BuildLib 11-24 已挪到 `ReplicatedStorage.OrbitShared`** |
| 共享模块 | `ReplicatedStorage.OrbitShared`：`BuildLib`、`Orbits`、`RocketKit`、`CatchArms`、`CatchZone`、`OrbitGate`、`Stardust`、`PartPad`、`AssemblyBay`（服务器和客户端都能 require，见第 14 节）|
| 建造脚本副本 | `ServerStorage.WorldBuild`：`B03_planets`、`B04_home_launch`、`B05_home_bay`、`B06_home_roll`、`B09_p0_review`（与 `studio/world/` 同内容的 ModuleScript；重跑 = require 一个克隆，见第 3 节） |
| 运行时模板 | `ReplicatedStorage.RocketAssets`：`ConeTemplate`、`DomeTemplate` |
| 客户端脚本 | `StarterPlayer.StarterPlayerScripts.RocketFX`（SpinFX / PulseFX / RainbowFX / BreatheFX） |
| 服务器脚本 | **还没有**。所有设施都是静态模型 |
| 规模 | 全场约 4800 零件（11-24 P0 后）：Islands 401、Planets 359（含两道轨道门、木星轨道、转场航线）、Home_0 611（全量，4 盏 PointLight，预算 ≤ 8）、Home_1–5 共 1017（简化版 163–254 / 家，支架等级不同）、部件验收台 1332、P0 验收台 1187 |

## 3. 建造脚本（`studio/world/`，均可重复运行）

脚本在 Studio 里通过 `execute_luau` 运行，运行时会先删掉同名旧对象再重建。

**11-24 起的跑法**：03–06、09 在 `ServerStorage.WorldBuild` 里各有一份同内容的 ModuleScript（名字前加 B，如 `B04_home_launch`）。改了本地文件后用 `multi_edit` 同步那份，重跑时：
```lua
local s = game.ServerStorage.WorldBuild.B04_home_launch:Clone(); s.Parent = game.ServerStorage
print(require(s)); s:Destroy()
```
脚本内部会克隆整个 `ReplicatedStorage.OrbitShared` 再 require（模块之间互相 require，克隆能避开编辑器的模块缓存）。本地 `studio/shared/*.lua` 与 Studio 里的模块逐字节一致（BuildLib 除外：Studio 那份去掉了注释）。

**04–07 已参数化（11-24 下午）**：脚本体包在 `build(K, LITE)` 里，顶部 `TARGETS = { 0, 1, 2, 3, 4, 5 }`，一次运行建全部六家；K = 0 全量，其余 `LITE = true`。家园色取 `B.homeColor(K)`。简化版的做法是先建全量、再用 `B.lite(model, LITE_DROP)` 按名字删细节件并去掉所有 Light 和 Surface / Billboard 文字，所以坐标只有一份。只重建某几家时改 `TARGETS`。Studio 里的 BuildLib 是去掉注释的版本，打补丁要用纯文本查找替换（第 7 节）。

| 文件 | 内容 | 关键参数 |
|---|---|---|
| `01_atmosphere.lua` | 天空盒、光照、Bloom、ColorCorrection | ClockTime 14.5；Ambient #4A4472、OutdoorAmbient #8E88B4、ColorShift_Top #E4DCFF、Brightness 1.6；Bloom 0.7 / 28 / 1.6；饱和 +0.12、对比 +0.08；无 Atmosphere |
| `02_islands.lua` | 广场、6 家地台、连桥、岩体、光柱、信标、漂浮光点、出生点 | PLAZA_R 60、HOME_R 55、HOME_D 122、BRIDGE_W 26（11-25 放大，原 46 / 42 / 94 / 22）；装饰尺度 S = 1.3（岩体深度、碎石、晶体）；中央圆台 Ø24；家园地面 #DEDBF0、广场 #C9C5E6；凸点贴图 `rbxassetid://123208729655253`，透明 0.72；广场光柱高 65；家园光柱高 156，在本地 (23.4, apo − 6) |
| `03_planets.lua` | 月球、锁定木星（11-26 起模型 Persistent 常驻）；11-24 起含正式轨道门（月球 normal、木星 locked）、木星轨道虚线、月球 → 木星转场航线 | 月球 (−50, 190, −60) r 28；木星 (170, 400, −220) r 72，ForceField 紫色护盾，锁定标签在星球下方 |
| `studio/shared/BuildLib.lua`（原 `world/lib/`） | 建造工具 + 火箭部件 v2 + 特效工具 | 见第 4 节；`B.rocket` 的 WorldPivot = 发动机底面中心 |
| `04_home_launch.lua` | 发射台、L1 支架、塔架、升级牌、台上火箭 | 发射台 Ø17 × 1.5 在 (0, −26)；L1 支架高 6.5，x = ±6.2；塔架高 25 在 (−9, −35)；升级牌 (−9.5, −22.5) |
| `05_home_bay.lua` | 组装舱 + 运输带 | 中心 (33.8, −6.5)；底座 18 × 18 × 1.2，立柱 18.8；−X（门）、−Z、+Z 三面玻璃，+X 机械墙；门楣信息屏朝 −X；运输带 (26.2, −6.5) → (6.58, −21.1) |
| `06_home_roll.lua` | Roll 按钮、4 座部件台、概率牌 | 见第 5 节 |
| `07_home_misc.lua` | 出生点标记 (0, −6.5)、3 个店位 (−31.2, −15.6 / 0 / 15.6) 朝 +X | 「即将开放」 |
| `08_parts_review.lua` | 临时部件验收台（可行走） | 见第 6 节 |
| `09_p0_review.lua` | 临时 P0 验收台（可行走，接在部件验收台右侧） | 见第 14 节 |
| `11_drone_review.lua` | 临时维修无人机验收台 `_DroneReview` | 见第 16 节第 17 项 |
| `12_plaza.lua` | 广场内容 `PlazaContent`：火箭雕塑 + 公共商店位 ×3 | 见第 16 节第 20 项 |
| `13_visitors.lua` | 各家 3 名围观访客 `Home_K.Visitors` | 见第 16 节第 19 项 |
| `studio/client/Meteors.client.lua` / `Visitors.client.lua` | 客户端流星；访客动作驱动 | 见第 16 节第 19 / 21 项 |
| `studio/client/RocketFX.client.lua` | 客户端动画 | 标签 SpinFX（绕 WorldPivot Y 轴转，属性 SpinSpeed）、PulseFX（透明度呼吸 / 闪烁，属性 PulseBase / PulseAmp / PulseSpeed）、RainbowFX（零件或 HandleAdornment 色相循环，属性 RainbowOffset）、BreatheFX（模型缩放呼吸，属性 BreatheAmp）；600 studs 外跳过 |

**家园坐标**：家园 k 的框架为

```lua
local a = math.rad(60 * k)
CFrame.new(Vector3.new(math.sin(a), 0, math.cos(a)) * 122) * CFrame.Angles(0, a, 0) -- B.HOME_D
```

本地 −Z 朝广场。玩家自家 K = 0，中心 (0, 0, 122)（11-25 前为 94）。

> 04–07 已按 K 参数化（T3 完成），见本节开头。

## 4. BuildLib 与火箭部件 v2

**通用工具**：`B.part / deco / box / wedge / cyl / cylAt(dia, y0, h, cf, props, parent) / discZ / ball / beamBetween / segRing / model / decoAll / homeFrame(k) / homeFolder(k) / replace / surfaceText`，以及几何工具 `B.cone`、`B.dome`。11-24 新增 `B.HOME_COLORS`、`B.homeColor(k)`、`B.lite(root, drop)`。

**部件零件数**（基础 / 高级 / 精英）：鼻锥 6 / 10 / 32，燃料舱 11 / 13 / 97，发动机 8 / 18 / 27，尾翼 12 / 16 / 52。精英燃料舱和栅格尾翼最重，简化场景里慎用。

**部件**：`B.nose(tier, cf, parent)`、`B.tank(tier, cf, homeColor, parent, deco)`、`B.engine(tier, cf, parent)`、`B.fins(tier, cf, parent)`、`B.rocket(eq, homeColor, cf, parent)`（`eq = {nose, tank, engine, fins, deco}`）、`B.holo(inst, color)`（Neon 0.72）。

- D1 尺寸体系：机身 Ø4，接口环 Ø4.4 × 0.35，轴心在底面中心，按 发动机 → 燃料舱 → 鼻锥 沿 Y 堆叠。
- 高度：ENGINE_H {3, 3.4, 3.4}，TANK_H {4, 6, 8}，NOSE_H {3, 4, 3.4}。
- 鼻锥是光滑圆锥 / 子弹头，不叠层（用户要求）。
- 色板规则优先于原画：基础银、高级蓝、精英金，机身白 + 石墨。

**第三档科技装饰**（用户要求第三档及以上体现高级品质）：
- 黄金鼻锥：金色全息环（半径 2.7）。
- 巨型燃料舱：默认两侧**能量电池舱** `B.fx.powerCell`，外加青色全息环（半径 4.3）。
- 等离子发动机：能量线圈、侧推进舱、闪光粒子。
- 栅格尾翼：脉动光球。

**特效工具 `B.fx`**：`haloRing(cf, radius, n, color, speed, parent)`、`orb(cf, d, color, parent)`、`sparkles(part, color, rate, size)`、`powerCell(cf, side, y0, h, parent)`、`solarWing(cf, side, parent)`。

**太阳能翼板**：用户先嫌第一版丑，换成电池舱。之后翼板按科技 + 金属质感重做，**留给第四档及以上**（如锻造融合神话件）。燃料舱传 `deco = "solar"` 可切换。

## 5. Roll 区现状（`06_home_roll.lua`，用户两轮精简后）

| 对象 | 规格 |
|---|---|
| 部件台位置 | x = 15.9 / 7.9 / −0.1 / −8.1，z = 24.7，间距 8（鼻锥、燃料舱、发动机、尾翼；玩家视角从左到右）；部件区地面 37 × 13，中心 (3.9, 24.7) |
| 部件台结构 | 原石墨底座 Ø6.2 × 0.75 + 黄色虚线环（半径 2.85，用户要求保留）→ 白圆筒 Ø5（0.75 起，高 1.0）→ 状态环灯 Ø5.2（1.75 起，高 0.18）→ 顶板 Ø5（1.93 起，高 0.17）→ 全息盘 Ø3 在 2.10；总高约 2.15 |
| 悬浮部件 | 2.6 起悬浮；显示缩放 鼻锥 0.75、发动机 0.8、尾翼 0.6 |
| 价格卡 | BillboardGui，中心高 8.35（SOLD 卡 7.65）；精英光柱从 2.15 起 |
| Roll 按钮 | (2.6, 11.7)：石墨托盘 Ø4.6 × 0.45 → 白圆筒 Ø3.4 × 1.45 → 绿色圆顶 Ø2.9 × 0.75（#3BD85C）；绿色 PointLight 范围 8、亮度 0.6 |
| 概率牌 | 4.8 × 1.2，在 (7, 11.7) |

当前是预览摆法：鼻锥 高级·气动 40 / 燃料舱 SOLD / 发动机 精英·等离子 220 / 尾翼 基础。正式状态要由运行时 Roll 系统改写。

## 6. 临时验收台（`_PartsReview`）

- 框架：`R = CFrame.new(0, 0, HOME_BACK + 28) * CFrame.Angles(0, math.pi, 0)`，`HOME_BACK = B.HOME_D + 55·cos30° ≈ 169.6`，中心 z ≈ 197.6。甲板 104 × 46，前沿在家园背面边缘外 5 studs（z ≈ 174.6）。
- 左边 4 行 × 3 档单件，从前到后依次为鼻锥、发动机、尾翼、燃料舱。右边 5 枚整箭：首航、高级全套、金币路线、最优木星、精英全套，间距 12。后排有翼板版预览，另有 5 studs 比例参照。
- 甲板、裙边、展台有碰撞，部件和标签没有。家园背面到平台有一条 10 宽 × 8 长的黄色护栏步道，已用 Play 测试走通。
- **验收完整块删除**（1332 零件），删除时间待用户决定。

## 7. 已知渲染限制与绕开办法

| 问题 | 办法 |
|---|---|
| 夜间（ClockTime 0）隐藏自定义天空盒 | ClockTime 14.5，隐藏太阳，用紫色环境光做出夜空感 |
| 白天 Atmosphere 把星云冲成灰雾 | 不加 Atmosphere |
| `Lighting.Technology` 已被移除 | 改用 LightingStyle = Soft + PrioritizeLightingQuality |
| Glass / ForceField 背后的半透明物体不渲染 | 组装舱玻璃用 SmoothPlastic，透明 0.72，反光 0.12；全息用 Neon 0.72 |
| 半透明玻璃前的 SurfaceGui 被吃掉 | 信息屏挂在实心石墨门楣上 |
| Decal id 不能直接当 Texture | 用 `game:GetObjects` 解析出 image id |
| 圆锥网格（1033714）尖顶被截平 | 侧面 r(t) = R·(1 − 0.925 t)；叠加的小圆锥要满足 h ≥ 1.85·R |
| MeshPart 做实体运算得到的是内存网格，存档可能丢失 | 不对 MeshPart 做 CSG；半球用 UnionOperation 模板 |
| 往 `ModuleScript.Source` 打补丁 | 用 `string.find(src, marker, 1, true)` 纯文本查找替换，或 MCP `multi_edit`；测试时 `require` 一个克隆，避开缓存 |
| CylinderHandleAdornment 细壁高筒（InnerRadius 接近 Radius、Height 很大）会画出横贯全屏的细线 | 光柱用实心圆柱（InnerRadius = 0）；细圆环（Height 0.2 左右）没问题 |
| 半透明饱和金色叠在夜空上发褐（Roblox 是普通混合，不是 Web 的加法混合） | 光晕用接近白色的浅色 + 高透明（0.88–0.94）；要真发光用 Neon 小件 |
| 刚重建的 SurfaceGui 立刻截图会是空白 | 等一两秒再截，或用数值检查文字内容 |
| 编辑模式下客户端动画不跑 | 自转 / 彩虹 / 闪烁 / 呼吸要 Play 才看得到；可在 Client 数据模型里用 execute_luau 读颜色、缩放来验证 |

## 8. 本会话的决定与用户反馈（按时间）

1. **任务一已验收。** 中心距 94（原 110）、ClockTime 14.5 都已确认。自发光削减，RimGlow 保留。
2. **任务二已验收。** 部件台反向排列；组装舱改为三面玻璃，信息屏挪到门楣。
3. **部件 v2。** 鼻锥改成圆锥；第三档加科技装饰和特效；翼板 → 电池舱；翼板 v2 留给第四档；家园全部换成新部件。
4. **验收台。** 挪到家园背面外 5 studs，并改成可行走。
5. **编辑相机卡住。** 原因是截图把相机留在 Scriptable，已复位，并写进记忆。
6. **Roll 精简。** Roll 按钮只留托盘、圆筒、绿按钮；部件台降低精简，保留原底座。
7. **后续计划。** 输出 `docs/3D制作计划.md`（P0 11 项、P1 10 项、P2 6 项、技术 T1–T5、原画缺口）。

## 9. 美术清单（A1–E2）当前状态

用户给过一张 Loop 1 美术制作清单（17 项）的截图，各项编号和状态如下：

| 状态 | 项目 |
|---|---|
| 已画，基本一致 | A1 风格定调、A2 色板与材质（A2 里的 ClockTime 0、Glass 组装舱与 Studio 实现有出入，见第 7 节） |
| 已画，但需按 Studio 现状更新 | **A3** 比例尺（火箭 10.4–15.8、组装舱总高约 22.1、部件台约 2.15）、**B1** 家园布局（部件台反向）、**C1** 部件台与 Roll（绿色按钮 + 精简台；清单原写的「玻璃穹顶 + 胶囊 Roll 机」早已废弃）、**C2** 组装舱（三面玻璃 + 门楣屏）、**D1** 部件体系（v2 造型） |
| 未画，Studio 已有 3D 可参考 | **B2** 世界布局、**B3** 星球（解锁态未做）、**C3** 发射台 + 塔架 + 支架（只有 L1）、**C4** 升级牌 + 店位、**D2** 整箭组合 |
| 原画和 3D 都没做 | **C5** 轨道门（正式版）+ 星尘碎片、**D3** 尾焰、**E1** 维修无人机、**E2** 关键时刻效果板 |

原画 PNG 在 `art/concept/`，设计画布在 `HANDOFF_ART.md` 第 5 节的链接里。

## 10. 未同步 / 待办

- **Web Demo（`web-build/index.html`）落后于 Studio**：
  - 中心距还是 110；组装舱还是两面机械墙。
  - Roll 按钮还是橙色多层版，部件台还是旧高度，部件还是 v1 造型。
  - 组装演出还是 4.8 s 版。
  - 部件台顺序（PEDS）已改。
  - 飞行中火箭放大还是 1.9（Roblox 已定 1.5）。
  - 回收支架：Web 臂高 5 / 6.5 / 8 / 9.5、只有颜色变化；Studio 按 A3 做成 6.5 / 8 / 10 / 12，每级造型不同（L2 液压、L3 桁架、L4 光点）。
  - `orbit-roll-web.zip` 还没重新打包。
- **原画**：A3、B1、C1、C2、D1 需要更新（见第 9 节）。C3（L2–L4 支架）、C5（轨道门 + 星尘）、D3（尾焰）现在有 3D 可参考，可以照 P0 验收台出原画。
- **设计方案**已同步：场景放大（中心距 122、家园坐标表）、ClockTime 14.5、部件台坐标、C2 三面玻璃、档次装饰段落、邻居简化版 / 广场商店 3 个 / 飞行放大 1.5。

## 11. 邻居家园（11-24 下午，待用户验收）

| 家园 | 色 | 台上火箭 | 零件 |
|---|---|---|---|
| Home_1 | #FF5E7A | 高级全套 | 175 |
| Home_2 | #FFB33D | 基础 + 大燃料舱 | 157 |
| Home_3 | #A46BFF | 黄金鼻锥 + 大燃料舱 + 等离子 + 后掠（全套精英 229 件，放不下） | 206 |
| Home_4 | #2FD3C8 | 气动鼻锥 + 等离子发动机 | 178 |
| Home_5 | #FF8AD8 | 涡轮 + 后掠尾翼 | 169 |

简化版保留：发射台底座 / 台面 / 导流板、L1 支架、塔架（信标球不带灯）、组装舱底座 / 外框 / 状态灯 / 三面玻璃 / 门 / 门楣 / 机械墙 / 转台 / 龙门吊 / 运输带主体、部件区地面、4 座部件台（待机态：环灯暗、无悬浮件、无价格卡）、Roll 按钮（绿色是功能色，各家一致）、3 个店位外形。去掉：警示条纹、虚线环、格栅、升级牌、管线、面板缝、信息屏、部件坞、液压支柱、组装舱全息、机械臂、控制台、滚轮、箭头、名牌、概率牌、出生点标记、卷帘细线、檐口、所有点光源和文字。

**本轮决定（11-24 下午）**：邻居用简化版；Roblox 飞行中火箭放大 **1.5 倍**（Web Demo 1.9，待同步）；广场商店 **3 个**，在 30° / 150° / 270° 桥间空档；验收台删除时间由用户提醒，**在用户开口前不要删**。均已写入设计方案。

**还没做**：NPC 定时发射（Web Demo 有）属于运行时脚本，留到运行时火箭模块（计划第 11 项）之后；广场商店模型未建。

## 12. 下一步

**11-24 更新**：P0 第 1–11 项都已做完（见第 14 节），等用户在 `_P0Review` 验收。验收通过后按 `docs/3D制作计划.md` 做 P1（第 12 项组装演出起），再 P2；每组做完先补原画、再同步 Web Demo。

## 13. 场景放大约 1.3 倍（11-25，待用户验收）

用户参考《Mine a Planet》觉得场景偏小。网上查不到它的具体尺寸，按用户截图印象和 Roblox 模拟器类常见尺度给了 1.3 / 1.5 / 2 倍三档，**用户选 1.3 倍，设施模型保持原尺寸，只拉开间距**。

- **世界**：家园 R 42 → 55、广场 R 46 → 60、中心距 94 → 122、桥宽 22 → 26（桥长 22.4，净宽 24.2）、邻居间距 21 → 27。岩体深度 / 碎石 / 晶体 ×1.3，中央圆台 Ø24，光柱加高。
- **星球**：03 建完后 `Model:ScaleTo(1.3)`，以世界原点为轴心，位置和尺寸一起放大（月球 r 36.4，木星 r 93.6）。Studio 里是直接对现有星球执行 ScaleTo，没有重跑 03。
- **设施**：按组整体外移约 1.3 倍，组内相对位置不变。发射区（台 + 塔 + 升级牌 + 服务臂）、组装舱、Roll 区、店位、出生点各一个锚点。部件台间距 6.2 → 8（原来台与台贴边）；运输带终点重新算到发射台边缘 8.2 处。
- **验收台**：整体 PivotTo 平移 +39.26（z），08 脚本改成按 `B.HOME_D` 推算位置。
- **检查**：六家所有零件都在地台六边形内，最贴边是组装舱外角，余 2.8 studs（放大前已伸出边缘）。射线确认出生点、桥面、家园背边、步道、验收台都有地面。
- **Studio 里的 BuildLib** 已打补丁：`B.HOME_D = 122`。
- **已保存为版本 28**（11-25，Team Create）。**Web Demo 仍是 110 / 旧坐标**，待同步。
- **遗留问题**：设计方案定的广场 3 个商店空档（30° / 150° / 270°）和广场 6 根光柱（30° + 60°·k）重合，做商店时要挪光柱或把商店放在光柱旁。

## 14. P0 · 核心循环运行态资产（11-24，待用户验收）

用户要求先把 `3D制作计划.md` 的 P0 全部做完再验收。第 1 项（邻居家园）之前已做；这次做完第 2–11 项。规则和数值都沿用设计方案 / Web Demo，没有新的设计改动。

**共享模块（`ReplicatedStorage.OrbitShared`，本地 `studio/shared/`）**

| 模块 | 对应 P0 | 主要接口 |
|---|---|---|
| `Orbits` | 7、8 | `bodies.moon / jupiter`（Web BODIES × 1.3：月球轨道 67.6、门 a0 = 90°、门半径 9.1；木星轨道 149.5、a0 = 180°、门半径 14.3）、`pt / tan / gateCF / shardPoints / shardSize / transfer(t)` |
| `CatchArms` | 2、3 | `LEVELS`（名字、奖金、完美窗口、颜色、高度）、`build(padCF, level, parent)`、`setPose(arms, alpha)`（0 合拢 / 1 张开外倾 28°，绕地脚铰链）、`boardLines / updateBoard(board, level)` |
| `CatchZone` | 4 | `build(deckCF, parent)`（默认隐藏）、`heightsFor(win, speed)`（窗口秒数 × 下降速度 22 → 绿区高；黄区多 0.4 s）、`set(zone, {visible, green, yellow, base, state})` |
| `RocketKit` | 5、11 | `build(eq, homeColor, cf, parent)`（不碰撞、带尾焰）、`setFlame(rocket, {power, mode, rainbow})`（mode flight / launch / retro）、`setScale(rocket, 1.5)`、`place` |
| `OrbitGate` | 6、7 | `build(cf, R, parent)`、`setState(gate, normal / boost / fever / locked)`（fever 放大 1.6）、`setActive`（虚线目标框）、`setShrink(gate, k)`（收缩光圈 = R × k） |
| `Stardust` | 8 | `build(cf, r, parent)`（八面体 16 块楔形 + 光晕 + 细闪）、`collect(shard)`（客户端调用：爆发 + 隐藏） |
| `PartPad` | 9 | `buildPad(PC, slot, parent, name)`、`setState(pad, {mode = idle / rolling / offer / sold, tier?}, {homeColor, lite})`、名字和价格表 |
| `AssemblyBay` | 10 | `setStatus(bay, staging / ready / assembling)`（状态灯 + 门楣屏）、`setDock(bay, i, tier)`（托盘 DockPoint）、`setHolo(bay, eq)`（缺的部位淡显、自转） |

**造型要点**
- 支架：L1 灰（原造型）/ L2 蓝液压（石墨套筒 + 镀铬活塞杆 + 两侧小油缸 + 蓝色夹垫）。
  - **L3 重型（11-24 按用户反馈加强机械感、金属质感）**：Metal 材质的工字钢双轨 + 交叉斜撑 + 连接板，花纹钢板底座 + 铰链耳板，关节钢圆盘 + 镀铬螺栓，橙色腹板 + 钢翼缘的工字钢臂（铆钉、警示条），尾端配重，镀铬大油缸 + 液压软管，深钢夹爪 + 镀铬锯齿；橙色只留在腹板、盖板、色环上。
  - **L4 星辉（11-24 按用户反馈加强科技感）**：三段悬浮立柱（段间金色能量环脉动）+ 凹槽里的金色能量线，两道反向旋转的金色全息环，金色尾翼，白色流线臂（金背鳍、发光底线、金色关节毂），能量夹爪（白色叉齿 + 发光尖 + 脉动能量场 + 闪光），顶部光球 + 小全息环 + 星光，悬浮底座底部金色光带。
  - 邻居简化版另外删掉铆钉、锯齿、软管、凹槽和全息环（Home_3 L4 248 件、Home_4 L3 272 件）。
- 尾焰：外焰锥 + 内焰锥（Neon，客户端轻微闪烁）+ 火焰粒子；橙 / 蓝 / 紫三色；反推焰长 0.55 并带烟，离台带大量烟。
  - **彩虹尾焰（11-24 按用户反馈加夸张）**：加长 1.5 倍、加宽；外焰改成淡白辉光（透明 0.88），白色核心缩短到 0.6；6 片彩虹焰瓣绕轴一圈向外张（Neon，客户端颜色沿圈流动）；4 道彩虹激波环沿火焰排开；喷口白色辉光球；彩虹星火粒子 + 更大更久的彩虹火焰粒子；彩虹拖尾 Trail（火箭移动时可见）。都在 `RainbowExtras` 子模型里，每次 setFlame 重建。
- 轨道门：24 段金色管 + 关节球、四个石墨卡座（金盖 + 光点）、内圈光边、两层浅色光晕；虚线目标框 16 段弧、收缩光圈白环。
- 接住区：实心半透明绿 / 黄光柱 + 两道顶环 + 火箭底部白环（进黄区变黄、进绿区变绿）。

**场景里的变化**
- 六家支架等级：自家 L1、邻居 1–5 = L2 / L1 / L4 / L3 / L2（`04_home_launch.lua` 的 `ARM_LEVEL`）；升级牌文字随等级（满级显示「已满级 · 完美窗口 0.36 s」）。
- 每家发射台上都有隐藏的接住区；台上火箭改由 RocketKit 建（带熄火的尾焰，轴心在发动机底面，不再碰撞）。
- 组装舱：WorldPivot = 舱底中心，托盘有 DockPoint；全息由模块建、客户端自转；门楣屏文字由 setStatus 写。
- 部件台：台体和状态全在 PartPad，06 脚本只剩布局；悬浮部件带 SpinFX 自转。
- 星球：月球预览门换成正式门；木星加轨道虚线（锁定时灰紫、很淡）和锁定态门；新增 `Planets.TransferRoute`。

**P0 验收台 `_P0Review`**（`09_p0_review.lua`，1187 件，验收后整块删除）：接在部件验收台右侧（x 50–154，z 174.6–250.6，步道在 x 47）。从家园一侧看，从左到右：
- 第 1 排：L1 合拢 / L2 张开 + 黄区 / L3 张开 + 绿区 / L4 合拢满级。
- 第 2 排：橙 / 蓝 / 紫 / 彩虹 / 反推 / 离台尾焰，月球和木星两种星尘碎片。
- 第 3 排：部件台 待机 / 开箱中 / 基础 / 高级 / 精英 / 已售出，组装舱状态灯三色。
- 后方：轨道门 普通（目标框 + 收缩光圈）/ 增幅 / 狂热 ×1.6。

**已验证**：所有模块在 Studio 里 require 通过；04–06 重建后自家仍是全量（611 件）；组装舱 setDock / setHolo / setStatus 在自家试过后已复位；升级牌 L4 文字试过后已复位 L1；Play 模式下 SpinFX / RainbowFX / BreatheFX 都在动，控制台没有脚本报错（只有一条与本次无关的资产类型警告 `rbxassetid://203785492`）。

**已保存为版本 36。** **还没做**：飞行、Roll、组装等运行时逻辑（服务器脚本）不在 P0 美术范围，模块接口已备好；P1 从第 12 项组装演出开始。

## 15. 付费回收支架（商业化外观，11-25，待用户验收）

用户给了 4 张原画（中级 / 进阶 / 高阶概念 / 高级旗舰），要求「按商业化付费的支架考虑」：和 L1–L4 金币升级是两条线，价格、是否带数值加成待商业化设计定（牌子上写「价格待定」）。每套带自己的支架底座。

- **模块** `ReplicatedStorage.OrbitShared.BracketSkins`（本地 `studio/shared/BracketSkins.lua`）：`build(P, id, parent, {guide})`、`deckCF`、`setGuide`；开合用 `CatchArms.setPose`。id = `mid / adv / hi / flag`。
- **验收台** `_PaidBrackets`（`10_paid_brackets.lua`，Studio 副本 `B10_paid_brackets`，1821 件）：P0 验收台右侧 x 157.5–275.5，从家园一侧看从左到右 中级 / 进阶 / 高阶 / 旗舰，都合拢夹住火箭、开着绿色引导光柱。
- **v1 被用户否决**（与原画差距太大），v2 按原画重做：臂约加粗一倍、比火箭高；装甲段 = 主体 + 凸起面板 + 面板缝 + 包边 + 灯带；光环关节 = 外壳 + 发光外圈 + 发光轴心 + 两面 6 颗螺栓；液压缸带色环和耳座；夹爪 / 磁吸模块带能量玻璃和网格线；底座多层、灯带密、警示板、散热格栅、徽标、刻度。付费外观按原画保留大量自发光。
- **材质**：AI 生成的 MaterialVariant 在 MaterialService：`OR_BrushedAlloy`（拉丝合金，4 studs/tile）、`OR_AnodizedTitanium`（阳极钛，6）、`OR_CarbonFiber`（碳纤维，1.5）、`OR_DeckPlate`（着陆甲板，6）、`OR_VentGrille`（散热格栅，2.5）。涂装件用干净 SmoothPlastic：`OR_ArmorPaint`（Metal 底，暗光下发黑）和 `OR_PaintPlate`（出现大理石花纹）都试过弃用，变体还留在 MaterialService，可删。
- **各套要点**：中级 = 蓝色装甲臂 + 橙色环关节 + 格构下臂 + 液压缸 + 齿爪，圆台橙色护块 + 青色灯带；进阶 = 多关节臂 + 橙色发光关节环 + 辅助稳定连杆 + 弹簧缓冲器 + 青色磁力模块，八块装甲板 + 正面警示板；高阶 = 淡紫大拱臂 + 金色发光大关节 + 黄色双液压 + 蓝色磁吸夹头，三层岛式底座 + 导向灯带坡道 + 控制台 + 路灯；旗舰 = 4 支臂（25° / 155° / 205° / 335°，避开 45° 尾翼）拉丝合金 + 碳纤维 + 阳极钛 + 金色关节，能量玻璃缓冲锁，合金装甲 + 格栅 + 金徽标 + 绿色能量环刻度 + 悬浮稳定环。
- **还没做**：邻居 / 远景简化版（旗舰 651 件，上场景前要做 LOD）；接进 04 发射区（皮肤替换发射台 + 支架）；价格与权益。
- **11-25 第二、三轮（用户反馈）**：
  - 自发光太多、颜色都一样 → 发光体积砍掉约七成，灯带 / 关节光圈 / 台面环全部改细线；能量玻璃本身不发光，只留细发光边框。
  - 参考用户给的《mini war》神圣级以上工厂 / 军事建筑截图：深色枪灰机体 + 细缝 / 菱形光点 / 窗格发光；**每套一种标志发光色**（中级青 #36D8FF、进阶红 #FF3040、高阶品红 #C844FF、旗舰金 #FFB82E）+ 白热核心，由 `applyHue` 统一刷色；台心加能量核心（白热盘 + 两道细环 + 上升粒子）；臂上加棱锥尖刺；进阶 / 高阶加四角尖顶塔，旗舰加四座窗格高塔 + 尖刺冠，等级越高越像纪念碑；引导光柱改用本套颜色。原画配色降为涂装点缀。
  - 现零件：中级 235 / 进阶 349 / 高阶 380 / 旗舰 839（Neon 15 / 55 / 87 / 251，旗舰多为窗格小件）。
- **11-25 第四轮（用户提议在第 3、4 套臂 / 夹爪上加助推器火焰）**：采纳但改成「姿态推进器」——支架不飞，大火焰会和火箭自己的尾焰抢戏。高阶夹头背面 2 个、旗舰锁体背壳 2 个（大一号）小喷口：金属喷管 + 本色焰锥 + 火焰粒子（白热 → 本色），平时待机；接口 `S.setThrusters(bracket, power)`（0 熄火 / 0.4 待机默认 / 1 接住瞬间全开）。另加磁吸面板火花（MagSparks）、旗舰塔顶余烬（Embers）。验收台上第 3、4 套推进器全开。
- **11-25 第五轮（用户要求第 3、4 套底座底部加特效，参考图是底座四周喷火）**：`baseFlames()` 底座喷焰环：底座外沿一圈贴地喷口（高阶 12 个 / 旗舰 16 个），火焰朝外略向上（12°），颜色白热 → 本色 → 暗尾；地面光晕（GroundGlow：底座外 2.6 格半透明本色环 + 一道亮细环）；上升火星（BaseEmbers）。喷焰强度挂在 `S.setThrusters` 上，接住时和推进器一起变旺。参数在皮肤的 `baseFx = { r, n, size, bright }`：品红火焰叠在紫色地面上会洗成淡紫烟，所以高阶 size 1.35、Brightness 3，旗舰 size 1.25、Brightness 1.5。已知：验收台上高阶和旗舰相邻，两圈火交界处叠加发白；正式放进家园时不会相邻。

## 16. P1 · 阶段一演出（11-25 开始，11-26 全部验收通过，场景已保存）

用户 11-25 验收通过 P0，开始 P1（`3D制作计划.md` 第 12–21 项）。

**做法**
- 演出都是客户端表现：每项一个 `ReplicatedStorage.OrbitShared` 模块。`prepare(...)` 记下要动的零件；`show:at(t)` 按时间摆好所有零件（纯函数，编辑模式也能逐帧截图检查）；`play(...)` 按时间轴跑完并在关键点触发特效。服务器以后只发「开始演出」和最终状态。
- 通用特效 `OrbitShared.ShowFX`：`sparks` 火花、`chunks` 受重力弹跳的火星（真物理小球，只在运行时）、`flash` 闪光、`ring` 地面冲击环（CylinderHandleAdornment）、`puff` 烟 / 尘、`shake` 镜头震动（Humanoid.CameraOffset，按距离衰减）。生成物放在 `Workspace._ShowFX`（不存档）或 Terrain 上的附件，自动清理。
- 验收：`StarterPlayerScripts.P1Demo`（本地文件 `studio/client/P1Demo.client.lua`）在 Workspace 属性 `P1Demo` = true 时，在家园 0 循环播放（四种组合轮流），**验收完删脚本和属性**。

**第 12 项 组装演出（✅ 11-25 做完，11-26 已验收）** `OrbitShared.AssemblyShow`
- 时间轴：0–1.35 龙门吊从发动机坞吊起发动机（坞里的小部件闪青光消失，吊起的部件从 0.3 倍放大成形），落到转台 → 撞击火花 + 弹跳火星 + 橙闪 + 地面冲击环 + 镜头轻震；1.4–2.1 两台机械臂摆动，4 片尾翼依次从外 4.4 格滑入；1.35–2.75 吊燃料舱（最重）；2.75–3.9 吊鼻锥；3.95–4.85 全接缝蓝白点焊 + 焊枪火花，转台带火箭转一圈，龙门吊让到部件坞一侧；4.85 状态灯转绿；4.85–5.2 舱门打开；5.2–5.6 火箭移到门口；5.6–8.4 运输带（箭头和滚筒滚动）送上发射台，替换台上旧火箭（落位金色尘 + 冲击环）；6.0–6.4 关门。收尾：坞清空、状态「待组装 0 / 4」、全息复位。
- 龙门吊真的会动：整根横梁沿 X 走、小车沿 Z 走、缆绳随抓爪伸缩（抓爪底面最高 17.15，三档最高的火箭也吊得进）。
- **舱门加宽**（05 已改并重建 6 家）：三档火箭带尾翼和侧挂舱约 8.2 宽，原来 5.2 的门出不去，改成 10 × 14 的伸缩门，四扇 2.45 宽玻璃门（黄色边条），打开时两两叠到两侧玻璃外面；两侧玻璃改为 3 宽。门扇带 `OpenOffset` 属性（全开时的舱本地位移），AssemblyShow 按它滑动。
- 接口：`AS.play(bay, eq, homeColor, { padRocket?, padParent? })`，返回新的 PadRocket（父级 = 旧火箭所在的 LaunchArea）。
- **11-25 第二轮（用户指出转台两侧两根小柱子挡住运输）**：做了全程碰撞扫描（每 0.05 s 把火箭每个零件对舱体和发射区做 GetPartsInPart，5 种组合），按结果改：
  - 两根液压支柱（Strut / StrutRod / StrutCap）是纯装饰，删掉。
  - 两台焊接臂原来正好站在尾翼 45° 方向上，装好的尾翼一直穿过焊枪 → 挪到尾翼之间的空档（舱的 ±Z 侧，(0, ±6.3)），焊枪尖在燃料舱外壁；点焊（3.95–4.45）之后臂向 +X 收起，转台才转（4.6–5.15），关门时臂回位。
  - 气动鼻锥有尖刺，实际比名义高度高 0.86：最高组合（等离子发动机 + 巨型燃料舱 + 气动鼻锥）连转台约 18.05 → 舱门加高到 10 × 17.2（门顶 18.4），门楣变窄条，「待组装」信息屏挪到门这一侧的屋顶边梁上；龙门吊小车改为骑在横梁上，缆绳从横梁底面放下，抓爪最高 18.35；吊挂按部件实际高度算。
  - 运输带改成两段：先从舱门直行 6.6 再斜向发射台（原来一出门就斜着走，宽火箭擦门框），转角盖一块圆台；Conveyor 下分 Seg_1 / Seg_2。火箭在带上抬高到 0.8（发动机喷口略低于底面）。
  - 部件在坞里只长到 0.3 倍，吊离机械墙后边走边放大（巨型燃料舱侧挂舱半径约 4.4，原来会插进墙）；尾翼从外 1.8 滑入（原来 4.4 会碰到部件坞）。
  - 到发射台：带尾前把火箭托高到台面以上 0.5，越过台边；回收支架提前向外放平（setPose 2.9 ≈ 81°）迎接，火箭到台心后支架合拢夹住 + 夹口火花。合拢角在 prepare 里按火箭实际宽度自动找（巨型燃料舱的侧挂舱比机身宽，合拢到 0.2 就停）。
  - 扫描结果：除了发动机喷口落进发射台导流孔（原来的台上火箭也是这样，设计如此），全程不再穿模。
- **部件坞铭牌（用户要求）**：墙上铭牌加大到 2.8 × 1.3 并挪到托盘部件上方；`AssemblyBay.setDock` 放入 / 清空时由 `AB.drawLabel` 重画：空位 = 深色牌写部位名 +「空位」，放入后 = 和 Roll 台价格卡同一套稀有度配色（`PartPad.RARITY`：基础灰 / 高级蓝 / 精英金渐变），写「ADVANCED · 高级」+ 部件名。组装演出里部件被吊走时铭牌回到空位。
  - 11-25 第二版（用户反馈隔着玻璃看不清）：牌子加大到 3.2 × 1.5，SurfaceGui Brightness 2；上下两段——上为级别条（深色稀有度底 + 浅色字），下为部件名（亮色稀有度底 + 白色 Heavy 粗字 + 黑描边）；空位牌白字部位名 +「空位 · 待放入」。隔着舱门玻璃约 20 格远也能读清。
- **去掉底座黄色虚线（用户要求）**：Roll 部件台台座底部黄色虚线（PartPad 的 Dash 环）、发射台台座侧面黄色警示块（04 的 Hazard 环）、组装舱底座四周黄色斜纹（05 的 Hazard）全部删掉；发射台台面上的橙色虚线（可互动提示）和舱内转台虚线保留。04 / 05 / 06 / 09 已重建。
- 检查：编辑模式逐帧截图（t = 1.0 / 1.62 / 3.6 / 5.45 / 7.0）；Play 模式跑了两轮以上，状态灯 青 → 黄闪 → 绿 → 青，火箭从舱内 (34, 116) 一路到发射台 (0, 96)，控制台无报错。Play 模式下截图工具拍不到客户端镜头，动态效果请用户在 Play 里看。

**第 13 项 Roll 揭晓（✅ 11-25 做完，11-26 已验收）** `OrbitShared.RollReveal`（本地 `studio/shared/RollReveal.lua`）
- 时间轴约 2.2 s 揭晓 + 光柱余韵（整段 3.95 s）：0–0.3 绿色按钮按下回弹 + 绿色冲击环；4 颗青色能量光球（拖尾 + 星火）从按钮沿弧线飞向 4 座台，落到哪座台哪座就进「开箱中」（PartPad rolling：环灯青色快闪、「? ? ?」卡）+ 台面青色星火盘旋上升；1.35 s 起按稀有度从低到高依次揭晓（间隔 0.2 s）：部件弹出（0.2 → 1.12 → 1 倍）、价格卡弹出、稀有度色爆闪 + 冲击环、同色光柱升起（两层 Beam：外层柔光 + 亮芯；基础 12 白 / 高级 24 蓝 / 精英 48 金），停 0.5 s 后淡出；精英另有金色火花雨、弹跳火星、大范围闪光、镜头轻震，淡出后留下 PartPad 自带的常驻金色光柱。
- 买下 `RR.buy(pad, target)`：悬浮部件 0.18 s 缩成稀有度色光球（拖尾 + 星火），0.7 s 弧线飞进玩家（终点每帧跟着玩家），落到身上爆火花 + 闪光 + 脚下冲击环；台子转「已售出」。
- 接口：`RR.play(rollArea, { nose, tank, engine, fins = tier }, { homeColor })`；`RR.prepare` + `show:runTo(t)` 可在编辑模式逐帧检查。
- 开了 StreamingEnabled：客户端刚进来时部件台零件可能还没流到（第一次 Play 测试就因此报错），prepare 里每座台最多等 5 s，等不到的跳过。以后其他演出模块接服务器时也要注意。
- P1Demo 现在轮流播放：Roll 揭晓（随机 55 / 35 / 10）→ 买下最好的一件飞进玩家 → 组装演出。
- 检查：编辑模式截图 t = 0.4（光球飞行）/ 1.5（开箱中 + 基础揭晓）/ 2.3（精英金柱最高）；Play 模式跑了多轮，状态正确，买下的光球最后离玩家 0.53，控制台无报错。

**第 14 项 点火与发射（✅ 11-25 做完，11-26 已验收）** `OrbitShared.LaunchShow`（本地 `studio/shared/LaunchShow.lua`）
- `LS.prepare(launchArea)` → show。台面（导流孔顶）放一个锚点：暖光 PointLight + 一圈 10 个贴地烟雾喷口（半径 2.2，朝外略向上）。
- 按住点火 `show:charge(v, stage)`（每帧，v = 这一圈进度，stage 0 点火 / 1 超载 / 2 彩虹区；Web Demo 一圈 2.3 s）：台下暖光随强度闪动（0.5 → 3.3）、尾焰功率 0.25 → 0.8 随 v 变大；超载起火箭抖动、台底冒白色蒸汽、镜头微震；彩虹区尾焰变彩虹、暖光变彩虹色。
- 发射 `show:launch(judge)`：
  - 普通 / 良好 / 完美：强光 + 地面双层冲击环（金 16 / 白 11）+ 贴地向外翻滚的灰紫色烟雾（Normal 混合、受场景光照，不发光）+ 火花 + 镜头震动；火箭 3.2 s 加速升到 95 高，离台 0.6 s 内放大到飞行比例 1.5。
  - 超级：白色大闪光、三层冲击环（白 26 / 粉 18 / 蓝 12）、一圈 6 色彩虹火花、弹跳火星、彩虹尾焰（功率 1.2）、震动更强。
  - 超载熄火（stall）：火箭剧烈抖动 0.7 s、喷口和台底冒黑烟、尾焰断续 3 次后熄火，再噗一声重新点着，弱发射（只升到 82）。
  - 离台瞬间回收支架 0.25 s 张开（组装演出结束时支架是夹紧的，不张开火箭会从夹爪里穿出去）。
- 演示后 `show:reset()` 把火箭放回台上；正式游戏由第 15 项飞行接管。
- P1Demo 每轮：Roll 揭晓 → 买下 → 组装 → 点火发射（完美 / 超级 / 超载熄火 轮流）。
- 检查：编辑模式截图（升空 + 尾焰、贴地烟雾形状）；Play 模式跑了完美和超级两轮（蓄力时暖光和尾焰跟着涨、超级时尾焰变彩虹、支架张开、比例 1 → 1.5、升到 96），超载熄火在编辑模式按时间轴跑了一遍（尾焰 0.35 / 0.05 断续 → 0 熄火 → 1.0 重新点着），控制台无报错。编辑模式下 Tween 不跑，闪光灯会一直亮，截图会发白，属正常。
- **11-25 第二轮（用户反馈三点）**：
  1. 火箭上的黄 / 蓝小光圈乱转：那是三档鼻锥 / 燃料舱的全息环（设计就是绕舰体转）。原因是组装演出逐个零件摆位，嵌套模型的轴心留在了转台上，交给发射台后客户端 SpinFX 绕着组装舱位置转。AssemblyShow 现在记下所有嵌套模型相对火箭的轴心，收尾时放回；验证三档火箭两个全息环轴心偏离 0.00。以后凡是「逐个零件摆位」的演出都要这样处理。
  2. 等待发射时发光太久才冒烟：点火第一帧就一圈小烟 + 火星，尾焰从一开始用 launch 模式（自带喷口烟），台面贴地烟雾随蓄力慢慢堆起来；台下暖光挪到贴着台面、范围 16、亮度 0.3 → 1.2，只照亮台子，不再把火箭照白。
  3. 一离台就变大：离台时保持原尺寸，升到约 20 高以后在 1.9 s 里平滑放大到 1.5（Play 实测：y 30 开始，y 100 到 1.5）。
- **11-25 镜头震动反馈（用户要求火箭震动时镜头也要震）**：原来的 `ShowFX.shake` 只是改角色 CameraOffset 零点几格，蓄力时每帧调用还互相把偏移清零，几乎感觉不到。改成统一的「震感」控制器：
  - `FX.shake(pos, power, dur)` 一次冲击（累加震感，每秒衰减 1.5，dur 内至少保持 0.7 × 强度）；`FX.rumble(pos, level)` 持续轻震（每帧调用，停 0.1 s 自动消失）。
  - 每帧在相机更新之后（BindToRenderStep，Camera + 1）叠加平滑噪声的位移 + 转角，强度 = 震感²，离角色 90 格外不震；只在运行时客户端生效。
  - 发射里的用法：点火阶段 0.25 → 0.6 随强度变强、超载 0.65、彩虹区 0.8；熄火前抖动 0.7；发射冲击 0.8（超级 1.4、熄火 0.4）；升空余震 0.55（超级 0.75）随高度减弱。组装落位、Roll 精英揭晓、支架合拢也用同一套，自动变得更明显。
  - Play 实测（角色站在台边不动，相机每帧相对头部的变化）：蓄力平均 0.13°/帧、发射 0.22°/帧、升空 0.27°/帧，原来蓄力只有 0.03°/帧。

**第 15 项 飞行表现（✅ 11-25 做完，11-26 已验收）** `OrbitShared.FlightShow`（本地 `studio/shared/FlightShow.lua`）
- 航线沿用 Web Demo buildPath（× 1.3，Orbits 模块）：爬升（接着 LaunchShow 的升空；邻居用 `fromPad` 从台面起飞）→ 进月球门 → 绕月 N 圈 →（可选：转场木星）→ 返航 → 台上空悬停 → 降落。机头沿速度方向，返航后半段慢慢转回竖直；速度默认 1.2 倍（月球一圈 5 s）。
- 尾焰外发光：喷口一颗半透明 Neon 光球 + 点光源（尾焰色）。尾迹：尾焰色拖尾（1.4 s）+ 白色航迹云（3 s，越往后越散）。过门：门上一圈金色闪光环 + 火花。
- 轨道狂热：开始时三层彩虹冲击环 + 彩虹火花 + 粉色闪光；尾焰变彩虹（RocketKit 彩虹尾焰）、尾焰拖尾换成更长更宽的彩虹拖尾、火箭周围彩虹星火、喷口光球变彩虹；**轨道虚线变成沿轨道流动的彩虹**（RainbowFX + 按角度的 RainbowOffset）、**轨道门切到 fever**（放大 1.6 倍、彩虹）；离开轨道时全部恢复。
- 轨道线和门的狂热态只跟自己的狂热（客户端本地）；邻居的狂热用 `worldFever = false`，只显示在他的火箭上（彩虹尾焰 + 彩虹拖尾），所有人都能看到邻居的彩虹尾迹。
- 降落：反推尾焰（短、带烟），落地前缩回原尺寸；回收支架降落时张开、落地瞬间合拢（接住的判定和特效是第 16 项）。
- P1Demo 每轮发射后接着飞月球两圈（完美 / 超级那轮第二圈进狂热），同时邻居家园 1 的火箭带狂热起飞。
- 检查：编辑模式截图（狂热圈火箭沿切线飞、彩虹尾焰）；Play 模式完整一轮：自己的火箭第二圈门切 fever、轨道线彩虹（5 s），出轨道恢复；邻居火箭同时飞、带拖尾；控制台无报错。
- 待办：三档巨型燃料舱落地时支架合拢角还是 0（会夹进侧挂舱），第 16 项接住时一起处理。
- **11-25 点火等待太长（用户反馈）**：原因是演示按 Web Demo 一圈 2.3 s 模拟蓄力，超级发射要撑两圈多（6.6 s）、超载熄火三圈（6.9 s + 抖 0.7 s），与火箭档次无关。改成：点火段 1.6 s、超载段 0.9 s、彩虹段 0.9 s → 完美 1.4 s、超级 3.3 s、超载 3.4 s + 抖 0.5 s 起飞（熄火断续缩到 0.38 s）。Play 实测完美一轮点火到离台 1.5 s。
  **建议同步到设计方案和 Web Demo**：正式玩法里蓄力表也用 1.6 / 0.9 / 0.9 三段（原 2.3 × 3），否则玩家冲超级发射要按住 6 秒多。待用户确认后再改设计方案和 Web Demo。

**第 16 项 完美接住 / 连续接住（✅ 11-25 做完，11-26 已验收）** `OrbitShared.CatchShow`（本地 `studio/shared/CatchShow.lua`）
- 由 FlightShow 降落段驱动：`FS.prepare(..., { landing = "perfect" | "great" | "early" | "crash", streak = n })`。
- 降落中：接住区光柱（CatchZone，绿区高度随支架等级）显示，火箭底环随区段 白 → 黄 → 绿；离台面 14 格以内扬起尘土，越低越密。
- 「接住」时刻（演示按结果模拟：完美落地前 0.22 s、良好 0.55 s、太早 1.35 s）：支架 0.12 s 合拢 + 夹口小火花；合拢角 `CatchShow.fitClose` 按火箭实际宽度找（巨型燃料舱侧挂舱 → 0.2，不再夹进去）。
- 落地：完美 = 火箭放大 6% 回弹（定格感）+ 两个夹口大火花 + 弹跳火星 + 金 / 白双层冲击波 + 70 片彩色纸屑（`ShowFX.confetti`）+ 金光 + 震动；连续第 3 次起夹口火花加倍；第 5 次起两只支架之间 1.6 s 青白电弧（折线 Neon 段每 0.05 s 抖动 + 点光源 + 电火花）。良好 = 蓝色冲击波 + 少量火花。太早 = 支架空合一下弹回半开，火箭落台弹一下再夹紧 + 扬尘。没接住 = 支架保持张开，交给第 17 项。

**第 17 项 华丽坠毁 + 维修无人机（✅ 11-25 做完，11-26 已验收）** `OrbitShared.CrashShow`（本地 `studio/shared/CrashShow.lua`）
- 0–0.6 s 火箭绕底面边缘倾倒 → 卡通爆炸：橙色火球膨胀淡出、白热闪光、火花、弹跳火星、黑烟 + 橙烟、橙色冲击环、强震；火箭拆成发动机 / 燃料舱 / 鼻锥 / 四片尾翼，各自带速度和自转飞出，在台面 / 地面弹跳冒烟（手动积分，不进物理）。
- 2.2 s 维修无人机从组装舱上空飞来悬停；2.9–4.5 s 青色修复光锥（ConeHandleAdornment）照住发射台，无人机焊接臂迸焊花，部件间隔 0.12 s 沿弧线飞回原位、卡上冒火花；全部归位青色爆闪；4.6–5.2 s 无人机升空飞走；最后支架合拢（按火箭宽度）。
- **维修无人机造型**（原画 E1 未画，按组装舱龙门吊的造型语言设计）：深蓝机身 + 白色顶壳 + 橙色饰条 + 绿色状态灯，四个机臂 + 电机 + 半透明旋翼盘（客户端 SpinFX 转），机腹青色「眼睛」+ 点光源，机腹一支白色焊接臂 + 青白焊枪尖；约 6 × 1.6 × 6。`CrashShow.buildDrone(cf, parent)`。**原画 E1 待补。**
- 拆组前记下所有嵌套模型轴心并暂停全息环自转，修好后放回，不会再出现全息环乱转。
- P1Demo 每轮降落轮流：完美（连续第 5 次，带电弧）→ 坠毁 + 维修无人机 → 良好 → 太早。
- 检查：编辑模式截图（爆炸后部件四散、修好后火箭直立支架合拢、无人机造型）；Play 模式完美一轮（光柱黄 → 绿、落地前合拢、70 片纸屑、电弧 10 段）、坠毁一轮（火球、燃料舱飞出 30 格、无人机 + 光锥、部件飞回、支架合拢、火箭回原位），控制台无报错。
- **11-25 维修无人机验收台（用户要求）**：`world/11_drone_review.lua`（Studio `ServerStorage.WorldBuild.B11_drone_review`）建 `OrbitWorld._DroneReview`，在付费支架验收台南边（甲板 x 194–234，z 236–254，步道接付费支架验收台），109 件。左（+X）：放大 2.5 倍悬在基座上方、Play 时缓慢自转（旋翼也转）；右：原尺寸悬停在一档火箭上方，打开青色修复光锥，看比例。验收后整块删除。

**第 18 项 木星解锁演出（✅ 11-26 做完，11-26 已验收）** `OrbitShared.JupiterReveal`（本地 `studio/shared/JupiterReveal.lua`）
- 客户端本地（解锁是每个玩家自己的进度）。`J.play({ camera = true })` 跑完整段约 4.6 s（阻塞）；`J.setUnlocked(0 | 1)` 读档时直接设状态；`J.reset()` 恢复锁定（演示用）。
- 时间轴（Web Demo startReveal / updateReveal）：0–1.8 护盾外发光呼吸闪烁越来越快 → 1.8 护盾发白、朝镜头一侧的球面爬出一圈白色 Neon 裂纹（9 条折线 × 5 段）、淡紫闪屏、轻震 → 1.8–2.35 护盾 ±2% 抖动 → 2.35 碎裂：护盾和外发光消失，球面 4 色（淡紫 / 金 / 白 / 橙）共 300 颗光点向外喷，金 / 紫两层冲击环朝镜头展开，暖白闪屏 + 震动，锁定牌隐藏，轨道门 locked → normal → 2.35–3.8 木星从暗色恢复全彩（饱和 × 1.35、亮度 × 1.4，大红斑饱和 × 1.6），三层行星环（内侧在轨道内，倾斜，色 E8C79A / C98D5B / F3E2C6）从 0.5 倍展开到原大并淡入，轨道虚线变成和月球一样的白色。
- `camera = true` 时镜头 1.2 s 平滑移到能看全木星和行星环的位置，结束前 0.6 s 平滑还给玩家。
- 锁定原色第一次读到时存进各零件属性 `LockedColor` / `LockedT` / `LockedSize`（编辑模式里已存好），之后都从属性取：反复测试 / 重复 require 不会把解锁色当原色（第一次 Edit 测试就因此把木星颜色弄亮了，已按 03 的原色还原）。
- **StreamingEnabled 注意**：第一次 Play 测试轨道门还没流到客户端，`OrbitGate.setState` 报错中断演出。木星模型改为 `ModelStreamingMode = Persistent`（天上的地标，到处都看得见；03 已加这一行），演出里改门状态也先 WaitForChild 再 pcall。
- P1Demo 每轮开头先播一次（下一轮开头恢复锁定再播）。
- 检查：Edit 截图解锁态（全彩 + 三层环 + 白色虚线 + 门 normal）；Play 实测时序：0.4 s 起闪烁、1.4 s 出 45 段裂纹、1.8 s 碎裂（护盾隐藏、光点、门 normal）、1.8–3.2 s 颜色和行星环展开（环半径 58 → 117）、4.0 s 镜头还原，锁定牌隐藏，控制台无报错。

**第 19 项 围观访客 ×3（✅ 11-26 做完，11-26 已验收）** `world/13_visitors.lua`（Studio `B13_visitors`）+ `OrbitShared.VisitorShow` + `StarterPlayerScripts.Visitors`
- 每家 `Home_K.Visitors` 3 人（6 家共 18 人、342 件），Web Demo 同款配色，站在发射台周围面朝台：Visitor_Leo (−3, −38) 黄帽蓝衣黑裤、Visitor_Mia (12, −32) 粉帽绿衣蓝裤、Visitor_Sam (−17, −14) 白帽紫衣藏青裤（家园本地坐标）。标准 R15 体型（和玩家一样大，高 5.5），帽子 = 帽顶球 + 深色帽箍 + 前檐，焊在头上；名字牌用 Humanoid 显示名（60 格内）。全部不碰撞、不触发；模型 `ModelStreamingMode = Atomic`。
- **R15 生成注意**：`Players:CreateHumanoidModelFromDescription` 现在生成的关节是 AnimationConstraint（物理约束，服务器模拟）+ 布娃娃球窝，客户端本地改 Transform 看不到。建造脚本把它们换成同名 Motor6D（C0 / C1 取两头的 RigAttachment），删掉 Animator（否则会清掉 Transform）、脚本和约束；只有 HumanoidRootPart 锚定。属性 HomeCF（脚底站位）、GroundOffset（根部离脚底 3.01）、Home；标签 Visitor。
- 动作 `VisitorShow`（客户端，Web Demo updateSpectators / updateRagdoll，距离和速度 × 1.3）：
  - 待机：双臂轻摆、轻微呼吸、低头看台子。
  - 欢呼 `VS.cheer(pos, dur)`：双手举过头挥、原地蹦、抬头看天；pos 60 格内的访客。
  - 掀翻 `VS.knock(pos, power)`：半径 32.5 内被抛起（越近越猛），背朝冲击方向空中翻滚、四肢乱甩；落地太猛弹一下 + 尘土 → 仰面摊开躺 1.4 s → 0.45 s 爬起 → 走回原位（11.7 格/秒，摆臂迈腿）→ 转回面朝发射台；被掀翻期间攒下的欢呼回到原位后接着做。撞墙或下一步脚下没地面（岛边、桥边）时水平速度反弹，不会飞出岛。
  - 挂钩：LaunchShow 点火（超级：knock 48 + 欢呼 3 s；完美 2 s；普通 1.5 s；熄火 1 s）、CatchShow 落台（完美 2 s，连击 ≥ 3 为 3 s；良好 1.5 s）、CrashShow 爆炸（knock 30 + 欢呼 2.5 s）。没 `VS.start()` 时这些调用什么都不做（编辑模式逐帧检查不受影响）。
  - 相机 260 格外、又没在演出中的访客不更新。
  - 射线要排除所有访客模型：新版 R15 身体件即使 CanQuery = false，客户端射线仍会命中，第一次测试访客被自己的躯干挡住，横向只飞出 3 格。
- 仅 Studio：`workspace._VisitorDebug`（BindableEvent）`:Fire("knock", pos, power)` / `("cheer", pos, dur)` / `("dump")`（状态写回属性 Dump），给命令栏 / MCP 测试用（它们在另一个 require 实例里，拿不到模块状态）。
- 检查：Edit 截图站位和造型；Play 超级发射力度实测：Leo 飞出 28 格（落在桥面）、Mia 20 格（岛边弹回）、Sam 18 格，约 7 s 后全部走回原位；P1Demo 完整一轮：完美发射欢呼 → 超级发射掀翻 → 回位欢呼 → 坠毁再掀翻 → 回位欢呼，控制台无报错。
- 设计里写「布娃娃用引擎物理」：没用。根部锚定 + 程序化翻滚（和 Web Demo 一样）在客户端完全可控、不会卡进地形，也不用服务器参与；需要真物理时再议。

**第 20 项 广场内容（✅ 11-26 做完，11-26 已验收）** `world/12_plaza.lua`（Studio `B12_plaza`）→ `OrbitWorld.PlazaContent`（239 件）
- 火箭雕塑：中央圆台（台面 y 1.45）上立石墨色底座（Ø10 + 金色饰环 + Ø8.4 顶板），上面一枚 RocketKit 火箭（气动鼻锥 + 巨型燃料舱 + 等离子发动机 + 基础尾翼，Web Demo 同款），放大 1.6 倍，金色主色，客户端 SpinFX 0.15 缓慢自转；四周 6 盏青色地灯（SpotLight 朝上照雕塑）。
- 公共商店位 ×3：在 30° / 150° / 270°（两座桥之间的空档，P0 定），半径 40、正面朝广场中心，光柱在店后。造型和家园店位同一套（白色小屋 + 卷帘门 + 黄框）放大一号，加条纹遮阳棚、柜台和「即将开放 · 公共商店」招牌，三家点缀色 金 / 青 / 粉。商店内容待商业化设计决定。

**第 21 项 全局氛围 · 流星（✅ 11-26 做完，11-26 已验收）** `StarterPlayerScripts.Meteors`（本地 `studio/client/Meteors.client.lua`）
- 客户端每 2–6.5 s 在远空随机生成一颗流星：Neon 发光头（8 格，远在 1200–1500 格外要够大）+ 拖尾（约 180 格），1.2 s 划过，亮度先亮后暗；数值沿用 Web Demo（出生在半径 900、高 450–1150 的天球上，速度 760，斜向下）× 1.3。放在 `Workspace._Meteors`（不存档），不进物理。
- 「从邻居家能读懂星球特征」：月球 / 木星（锁定紫盾、解锁全彩 + 行星环）在 P0 已可从各家看到，本项没有另改。

## 17. 狂热演出 + HUD 按钮重做（11-27，待用户验收）

用户在 Studio 试玩 Codex 做的首飞后反馈：狂热表现远弱于 Web Demo、按钮配色难看。只改客户端表现，不碰服务器和判定。

**狂热 `StarterPlayerScripts.FeverFX`（新，本地 `studio/client/FeverFX.lua`）**，FirstFlight 在 gate 事件里调用（取代原来的粉色描边）：
- 进入：粉 / 青 / 金三连闪屏；「ORBIT FEVER!」彩虹大标题 3 倍旋转砸入再定住（1.75 s），副标题「每次 PERFECT 金币 ×2」；火箭处三层朝镜头的彩虹冲击环 + 约 260 颗彩虹火花 + 强震 + 视野猛拉 16°。
- 持续：每 0.25 s 一拍（和 SoundBank.fever 鼓点同步，重拍 / 军鼓 / 轻拍）——屏幕彩虹边框粗细和四周内发光随拍跳、颜色循环；中心放射 30 条彩虹速度线；ColorCorrection 色调循环、每拍提亮；当前星球外彩虹柔光晕随拍放大（BillboardGui 放在星球中心，星球自己挡住中间）；火箭外彩虹柔光 + 旋转星芒；HUD 顶部「FEVER ×2」彩虹胶囊徽章随拍缩放。
- 狂热中每次 PERFECT：门上粉 / 青两层环 + 约 170 颗火花、飘字「×2 FEVER!」、粉闪、视野小拉。
- 退出：「狂热结束 · 本次狂热 PERFECT ×n」提示，边框变灰 0.7 s 淡出，色调 / 光晕 / 速度线一起淡出；降落时直接收起。
- 减弱动态：不闪屏、不放速度线、不拉视野、边框不跳。
- 用到的引擎自带贴图：`rbxasset://textures/ui/InGameMenu/BackgroundGlow.png`（白色径向柔光）、`rbxasset://textures/glow.png`（星芒）。
- **坑**：同一个 TextLabel 上同时放 UIGradient 和 UIStroke，文字会消失 → 彩虹字做两层（后层深色字 + 描边，前层渐变字）。

**UI 外观 `OrbitShared.UIStyle`（重写）**：夜空玻璃 + 霓虹渐变，字体 Builder Sans（Bold / Heavy）。
- `Style.apply(obj, tone?)`：面板 / 次级按钮 = 深墨蓝半透明 + 圆角 12 + 上亮下淡细描边；组装舱面板（WorkshopView）可点的行用 slate 色、选中项 boost 色、「组装并运上发射台」ember 色，禁用行变暗。
- `Style.button(textButton, tone)` → 控制器 `ctl:set(text, tone, { pulse, shake })` / `ctl:burst()`：胶囊渐变底 + 顶部高光 + 外发光呼吸 + 每 2.8 s 一道斜向流光 + 玻璃边；按下缩小闪白、松开回弹；pulse 时外圈按像素扩散的细环；颜色切换平滑过渡；按钮 Text 自动同步到内层文字；尺寸限制 220×52 – 460×74。
- 色调：ember 落日橙（主操作 / 按住点火）、emerald 翡翠（完美点火窗口、CATCH 绿区）、amber 琥珀（超载，按钮抖动）、rainbow 流动彩虹（彩虹窗口 / 超级发射）、boost 电光青紫（BOOST）、hot 冰蓝（BOOST 对准）、catch 薄荷（CATCH）、gold 金（领取、PERFECT）、slate 灰蓝（次要、MISS）。
- **坑**：CanvasGroup + UICorner 的裁切在编辑器里不生效（流光条和方角漏出来），按钮改成几层同样带 UICorner 的胶囊 Frame 叠加，流光用 UIGradient 的 Offset 动画。

**点火条 `IgnitionGauge`（重写）**：玻璃面板 + 发光胶囊轨道（良好区淡绿、完美区翡翠渐变、彩虹段流动彩虹）+ 带光晕和拖影的指针 + 三个阶段芯片（当前点亮 / 已过打勾）；完美 / 彩虹窗口内轨道和面板描边变白发光、提示字闪动；超载段面板轻抖。主按钮随阶段换色和文案（按住中 · 等待绿区 → 松手 · 完美点火！ / 继续按住… / 松手 · 超级发射！）。

**FirstFlight HUD 其他**：判定飘字改成无底板的大号描边字弹入（PERFECT 金、GREAT 青）；金币数变化时弹跳；判定后主按钮闪白 + 外扩环。

- 检查：Edit 预览截图（狂热全套、按钮各色调、点火条两种阶段）；Play 跑完整首飞：点火按住 1.35 s → 绿区「松手 · 完美点火！」→ PERFECT 起飞 → BOOST 计数 → 对准「现在 BOOST！」→ MISS 飘字 → CATCH 黄区 / 绿区 → 回收 → 领取，控制台无报错。首飞只有一圈，进不了狂热；狂热的实飞效果需要用多圈组合（两次连续 PERFECT）在 Play 里看。

**11-28 PR #5 审查修复（已同步 Studio，逐字节一致；Play 启动无报错，狂热实飞仍待验证）**
- 过门提示：圈循环在上一圈未判定、且还在它的 PERFECT 窗口内（门时刻 + 窗口 + 0.04 s 补偿）时继续显示上一圈，目标框和「现在 BOOST！」覆盖整个窗口（原来一过门就切到下一圈，窗口后半段没提示）。
- 判定后按钮保持 PERFECT / GREAT / MISS 0.6 s，再交回圈循环（原来只显示一帧）。
- 狂热在最后一道门结束且该门 PERFECT 时，先播 `fever:perfect()`（×2 FEVER 爆点、计数 +1）再 `fever:stop()`。
- `FeverFX:stop(show, final)`：最后一道门后结束时提示「已飞完全部轨道」，不再写「重新进入」。
- `Workshop.applyTest`：补注释，说明测试配装缺件时是「赠送」，每件最多赠送一次，背包 + 待组装守恒不受影响。
- 过门窗口 ±0.24 / 0.28 / 0.33 s 已写入设计方案（Web Demo 未同步）。


## 18. [美术] M2 UI 控件 `UIStyle.R`（12-01，Studio 未保存）

M2 的面板和 HUD 新元素按 A-F1 定稿改成 Roblox 常见风格。`UIStyle` 末尾新增 `Style.R`（只管外观，不接逻辑）；旧的 `Style.apply` / `Style.button` / `Style.TONES` **没动**，飞行 HUD 的点火 / BOOST / CATCH 继续用霓虹样式（用户 12-01 定）。Studio 与本地 `studio/shared/UIStyle.lua` 逐字节一致（本地 CRLF，换行归一后 30,268 字节）。

| 函数 | 用途 | 说明 |
|---|---|---|
| `R.text(label, size?, color?, thick?)` | 白字粗黑描边 | 字体 FredokaOne Bold；中文走系统回退字体（不随字重变粗），靠 2–4.5 px 黑描边撑住 |
| `R.panel(frame, title?, {close=false})` | 夜空面板 + 粗黑外描边 + 内侧亮边 | 返回 `{frame, title, close}`；`close` 是红圆白叉 TextButton |
| `R.button(textButton, tone, {icon=, maxText=, thick=})` | 胶囊按钮 | 返回 `ctl`，`ctl:set(text?, tone?)`；色调 `R.BTN`：`ember` 金币购买、`gold` 领取、`emerald` 确认 / 装备、`robux`、`blue` 通用、`danger` 卖出、`slate` 买不起 / MAX / 已拥有（深灰字）、`sun_sky` / `lime_orange` 通行证、`pink`、`off`（未选页签）。带图标的按钮宽度至少约 90 px，否则文字被挤没 |
| `R.tab(textButton, active)` | 页签 | 选中蓝色，未选深色灰字 |
| `R.tile(textButton, color, icon, label, dot?)` | 分类方块按钮（U14 入口栏、商店页签） | `color` 见 `R.TILE`（orange / yellow / blue / green / purple / pink） |
| `R.card(frame, rarity, state?)` | 稀有度卡底 | `rarity` = 普通 / 稀有 / 史诗 / 传说 / 限定 / 活动，或部件档位 1–5；`state` = own / dim / lock；传说加彩虹描边 |
| `R.icon(parent, name, size?)` | 图标 ImageLabel | 21 个：coin、coins、robux、clover、dice、book、bag、basket、egg、potion、rocket、planet、x2、lock、gift、trophy、crown、star、wrench、gear、bot |
| `R.reddot(parent, n?)` | 红点角标 | 数字 / nil 小圆点 / false 隐藏 |
| `R.progress(frame, nodes)` | 节点进度条（U8） | `ctl:set(f, {"done","ready","lock",…})` |
| `R.counter(frame)` | 金币计数器（U13） | `ctl:set(n)`；`ctl.plus` 是绿色「+」 |
| `Style.fmt(n)` | 大数字缩写 | 1,234 / 12.4K / 1.2M |

- **图标**：`art/ui/icons/icon_*.png`（512 × 512 透明底，脚本 `art/concept/src/export_icons.py` 从 `ui_kit.py` 导出），12-01 经用户确认以用户账号上传到 Roblox，ID 在 `R.ICONS` 和 `art/ui/icons/asset_ids.json`。
- **验证**：Edit 里克隆 `UIStyle` 到 `ServerStorage._UIPrevShared` 后 require，在 `StarterGui._UIPreview`（Archivable = false）摆了 U1 Roll 面板、U13 计数器、U14 入口栏、6 种稀有度卡 + 未拥有 / 未解锁 + 部件 5 档、页签 + 红点、进度条、8 种按钮色调和 21 个图标，截图正常。
- **给逻辑会话**：U1、U4–U10 面板和 U13–U20 HUD 的接线照 A-F1 定稿（`art/concept/A-F1-*.png`）用 `Style.R` 搭；U11 / U12 在 `WorkshopView` / `HarborView` 里改。

### 18.1 [美术] 游戏 UI 用英文（12-01 用户定）

中英两版 `_UIPreview` 对比后，用户定**游戏 UI 文字用英文**（FredokaOne 的圆胖字形 + 粗黑描边，Roblox 味最足；中文只能走系统回退字体）。原画 A-F1 是中文标注，接线时按下表换成英文；表里没有的新文案，沿用同样的写法：短、全大写、能用数字就用数字。

| 中文 | 英文 | 中文 | 英文 |
|---|---|---|---|
| 图鉴 | INDEX | 机器人 / 背包 | ROBOTS |
| 商店 | SHOP | 回收站 | RECYCLE |
| ROLL 升级 | ROLL UPGRADES | 幸运 | LUCK |
| 点位 | ROLLS | 概率 | CHANCES |
| 开蛋 / 木星蛋 | HATCH / JUPITER EGG | 抽 1 个 / 抽 3 个 | HATCH 1 / HATCH 3 |
| 获得！ | YOU GOT! | 装备 / 已装备 | EQUIP / EQUIPPED |
| 装备最好的 | EQUIP BEST | 装备位 +1 | +1 SLOT |
| 卖出 / 一键卖出重复件 | SELL / SELL DUPES | 合计 | TOTAL |
| 不可卖：待组装 / 基础件 | IN USE / BASIC PART | 金币包 | COIN PACKS |
| 小包 / 中包 / 大包 | SMALL / MEDIUM / BIG | 最划算 | BEST VALUE |
| 通行证 | PASSES | 金钱 ×2 / 幸运 ×2 | x2 MONEY / x2 LUCK |
| 额外点位 | +1 ROLL | 已拥有 | OWNED |
| 获取金币 / 还差 18,600 | GET COINS / NEED 18,600 | 买不起 | NOT ENOUGH |
| 常规 / 活动 / 限定 | REGULAR / EVENT / LIMITED | 领取 | CLAIM |
| 普通 / 稀有 / 史诗 / 传说 | COMMON / RARE / EPIC / LEGEND | 基础 / 高级 / 精英 | BASIC / ADVANCED / ELITE |
| 限定 / 活动（稀有度） | LIMITED / EVENT | ??? / 飞到海王星解锁 | ??? / REACH NEPTUNE |
| 组装舱 / 发射！ | WORKSHOP / LAUNCH! | 航线 | ROUTE |
| 鼻锥 / 燃料舱 / 发动机 / 尾翼 | NOSE / TANK / ENGINE / FINS | 回收支架 | CATCHER |
| 固定奖金 / 分成 / 完美窗口 | BONUS / SHARE / PERFECT WINDOW | 结算：木星 ✓ | JUPITER LANDED |
| 掠过门 ×2 / 绕木星 3 圈 / 回收 | FLYBY x2 / 3 LAPS / CATCH | 加成 | BOOSTS |
| 坠毁 / 保底 | CRASHED / SAFETY COINS | 好的 | OK |
| 星鲲将在 20 秒后游过木星轨道！ | KUN arrives in 20s near JUPITER! | 木星已解锁！ | JUPITER UNLOCKED! |
| 新的机器人蛋开放 · 装备位 +1 | NEW EGG · +1 SLOT | 机器人蛋台在这里！ | HATCH ROBOTS HERE! |
| 幸运药水（倒计时） | LUCK POTION | MAX | MAX |

- 星球名：MOON / MARS / JUPITER / SATURN / URANUS / NEPTUNE；判定字 PERFECT / GREAT / OK 不变。
- 部件、机器人、蛋的具体名字（扳手豆、木卫指挥官…）英文名待定，先显示中文或由逻辑会话按同样风格起名后交用户确认。

### 18.2 [美术] 英文名（12-01 用户已确认）

原则：同一类用同一个后缀；一看就知道档位高低（Basic → Warp / Star）；部件用全称（见下）。

**部件（4 槽 × 5 档）**：12-01 按用户给的样表改为全称写法（Basic Nose Cone / Aerodynamic Nose Cone / Golden Nose Cone），四个部位统一：鼻锥 Nose Cone、燃料舱 Fuel Tank、发动机 Engine、尾翼 Fins；第 2 档燃料舱沿用 Web Demo 的 Large。名字较长，卡片上用 TextScaled 自动缩字。

| 档位 | 鼻锥 NOSE CONE | 燃料舱 FUEL TANK | 发动机 ENGINE | 尾翼 FINS |
|---|---|---|---|---|
| 1 基础 | Basic Nose Cone | Basic Fuel Tank | Basic Engine | Basic Fins |
| 2 高级 | Aerodynamic Nose Cone | Large Fuel Tank | Turbo Engine | Swept Fins |
| 3 精英 | Golden Nose Cone | Mega Fuel Tank | Plasma Engine | Grid Fins |
| 4 史诗 | Meteor Nose Cone | Cryo Fuel Tank | Ion Engine | Blade Fins |
| 5 传说 | Crown Nose Cone | Antimatter Fuel Tank | Warp Engine | Star Fins |

**维修机器人（16）**

| 蛋 | 普通 COMMON | 稀有 RARE | 史诗 EPIC | 传说 LEGEND |
|---|---|---|---|---|
| Moon Egg 月球蛋 | Wrenchy 扳手豆 | Bunny Fixer 月兔修理员 | Crater Scanner 环坑扫描仪 | Moonlight Knight 月辉骑士 |
| Jupiter Egg 木星蛋 | Stripe Welder 条纹焊工 | Storm Copter 风暴螺旋桨 | Red Spot Pincer 红斑巨钳 | Jovian Commander 木卫指挥官 |
| Neptune Egg 海王星蛋 | Frosty Hammer 冰晶小锤 | Deep Diver 深海潜修 | Gale Patcher 极风修补者 | Trident King 海王三叉 |

- 限定 LIMITED：Golden Smith 黄金工匠、Neon Kitty 霓虹喵、Pixel Dragon 像素龙。
- 活动 EVENT：Baby Kun 鲲宝。

**回收支架 L1–L6**：Basic Catcher 基础 / Hydraulic Catcher 液压 / Heavy Catcher 重型 / Starlight Catcher 星辉 / Aurora Catcher 极光 / Halo Catcher 星环。

**火箭型号（图鉴）**：满圈号 Orbiter、富豪号 Tycoon、精工号 Precision；前面带星球名，例如 JUPITER TYCOON（木星 · 富豪号）。

**事件与道具**：星鲲 Star Kun（横幅里简称 KUN）、光球 Star Orb、鲲鳞 Kun Scale、幸运药水 Luck Potion、虫洞之门 Wormhole Gate（12-01 由「星系之门」改名）、关卡 2 预告字幕「NEW GALAXY COMING SOON」。

- **12-01 用户确认 18.2 节全部英文名；档位叫法用现行五档**：基础 BASIC / 高级 ADVANCED / 精英 ELITE / 史诗 EPIC / 传说 LEGEND（不用样表里的「初级 / 中级 / 高级」）。
- **切换英文的时机（12-01 用户定）**：等逻辑会话把界面改英文时两边一起改，避免中英混排。届时分工：
  - 美术：`PartPad.NAMES` / `SLOT_NAMES` / 档位标签 / 基础件卡片文字，`CatchArms.LEVELS[].name` 和升级牌文字，`AssemblyBay` 卡片，建造脚本里的场景文字（`06_home_roll` 概率牌等，需在 Studio 重跑建造脚本）。验收台不动。
  - 逻辑：`WorkshopView`、`HarborView`、`FirstFlight.client`、`Workshop.lua` 等拼接的中文提示，按 18.1 对照表。

### 18.3 [美术] 场景文字已换英文（12-01，Studio 未保存）

逻辑会话改完界面后，美术侧按 18.1 / 18.2 同步切换。Studio 和本地逐字节一致（换行统一为 LF 后：PartPad 12,905、CatchArms 17,339、AssemblyBay 8,318、B03 9,166、B05 16,285、B06 5,174、B07 3,796、B12 4,984）。

| 位置 | 中文 → 英文 |
|---|---|
| `PartPad.SLOT_NAMES` | 鼻锥 / 燃料舱 / 发动机 / 尾翼 → NOSE / TANK / ENGINE / FINS |
| `PartPad.NAMES` | 18.2 全称（Basic Nose Cone … Antimatter Fuel Tank … Star Fins） |
| `PartPad.RARITY[].label` | BASIC / ADVANCED / ELITE / EPIC / LEGEND（去掉中文后缀） |
| 基础件卡片 | 背包不限量 · 不出售 → FREE · UNLIMITED |
| `CatchArms.LEVELS[].name` | Basic / Hydraulic / Heavy / Starlight Catcher（L5 / L6 做 M6 时用 Aurora / Halo Catcher） |
| 升级牌 | CATCHER；LV1 Basic Catcher · CATCH +10；UPGRADE → LV2 …；MAX · PERFECT WINDOW 0.36s；按钮 E · UPGRADE / MAX |
| `AssemblyBay` 状态屏 / 停靠卡 | LOAD PARTS · n / 4 · FROM YOUR BAG；READY · PRESS E TO BUILD；BUILDING · PLEASE WAIT；空位 EMPTY |
| B03 木星锁牌 | 🔒 JUPITER · LOCKED / NEED Δv 900 |
| B05 组装舱控制台 | WORKSHOP / E · OPEN |
| B06 概率牌 | EVERY PAD ROLLS · ELITE IN 10 / BASIC 55% · ADVANCED 35% · ELITE 10%（第二行运行时由逻辑客户端改写） |
| B07 家园店招、B12 广场商店 | COMING SOON / PUBLIC SHOP |

- `ServerStorage.WorldBuild` 之前没有 `B07_home_misc`，这次按本地 `07_home_misc.lua` 新建。
- 场景里已建好的 40 处文字是按对照表直接替换的，**没有重跑整份建造脚本**，免得冲掉别的会话在 Studio 里后加的东西；以后重跑建造脚本，生成的也是英文。验收台（`_PartsReview`、`_P0Review`、`_PaidBrackets`、`_DroneReview`）保持中文不动。
- `StarterGui._UIPreview` 里还是上个会话留的中文预览（Archivable = false，不随存档保存，Play 时也不会克隆到玩家界面）。
- `UIStyle.R.card` 的稀有度键名仍是中文（普通 / 稀有 / 史诗 / 传说 / 限定 / 活动）或档位数字 1–5，只作内部键名用，不显示到界面上。

## 19. [美术] S4 六星 / M1 部件按原画重做（12-01 验收通过，Studio 已保存 v164）

**贴图**：`art/textures/*.png`（脚本 `src/make_textures.py`，SVG → 无头 Chrome），ID 见 `art/textures/asset_ids.json`。星球贴图是 2:1 等距柱状图。

**星球贴图球**：SpecialMesh 一设 TextureId 就自动变成 FileMesh，内置 Sphere 贴不了图。用 `MeshId = rbxassetid://14255874510`（Creator Store「Earth UV Sphere MESH」，网格尺寸 200），`Scale = size / 200`，靠 `VertexColor` 压暗 / 着色。

**PlanetFX**（`OrbitShared.PlanetFX`）：
- 星球模型里特性特效件挂属性 `FXLayer` 1–4，最外层另加 `FXOuter = true`。
- `setLocked(model, locked)`：锁定只显示最外层并淡 35%，粒子发射率 ×0.65，同时显示锁定件 `ShieldHex`、`LockIcon`、`GlowAnchor.LockGlow`。原值存在属性 `FX_*`。
- 隐藏的 PulseFX 件打 `FXHidden`，RocketFX 跳过；`FXMaxDist` 放宽脉冲距离（星球用 6000）。

**BillboardGui 尺寸上限**：在屏幕上超过约 400 px 时整个不画（不是透明度问题）。星球的 `LockGlow` 和部件的日冕光轮贴得很近时都会消失，所以部件日冕控制在 7–8 格。

**实线光环**（PartsT45 `ring`）：
- 透明挂点上两个 Attachment，位置 (±r, 0, 0)，Axis 分别是 ±Z；两条 Beam 互为首尾，`CurveSize0 = CurveSize1 = 4/3·r`，拼成整圆。
- `FaceCamera = true`，任何角度都是实线；外面再叠一层宽 3–5 倍、透明 0.72 的淡光。
- `Model:ScaleTo` 会连 Beam 宽度、弯度、Billboard 尺寸、粒子一起缩放，飞行和组装舱的缩放不用另外处理。

**MeshPart 贴图 alpha**：`Transparency = 0` 时贴图透明处画成黑色，设 0.02 才按 alpha 透出底下的零件（流星鼻锥斜纹套锥）。

**BuildLib.holo**：Beam / Trail 染成全息色（透明 0.75），Decal / Texture 染色（0.75），BillboardGui / 粒子关闭，MeshPart 去掉 TextureID。

**第 4–5 档燃料舱不挂家园色带**（原画没有）；舷窗 / 竖窗朝部件本地 +Z，和 1–3 档一致。`_M1Review` 是从背面看过去的。


## 20. [美术] F4 史诗 / 传说揭晓（12-01，待验收，Studio 未保存）

- `RollReveal`：`RR.PILLAR_H` / `PILLAR_W` / `HOLD` 都是 5 档；传说台在排序里前面多一段 `RR.LEGEND_PAUSE`（0.45 s）蓄力，`p.chargeAt` 事件；蓄力和揭晓后 0.5 s 内每帧 `pad:PivotTo(PC * 抖动)`，`cleanup` 会把台子放回 `PC`。演出中间不要对这座台另调 `PivotTo`。
- 史诗 / 传说光柱锚点挂 `PillarSparks` 粒子（Disc），传说另有 `_ShowFX.LegendRain`（光柱上方 26 格、14 × 14 盘）。
- `PartPad`：`elitePillar(cap, ring, PC, top, reveal, tier)`，`P.PILLAR_TIER[3..5]` 定全高 / 常驻高 / 宽；传说 Beam 用 6 色 ColorSequence + Segments 10。
- 调用方（逻辑）：RollReveal 能收 1–5 档；什么时候放开由 v3.2 档位开放和 Studio 测试开关决定（等用户安排），开出 4–5 档时按 `show.duration` 实时播。
- 12-01 追加：第二批 7 个图标已上传并写进 `R.ICONS`：`nose` / `tank` / `engine` / `fins`（部位通用图标）、`egg_moon` / `egg_jupiter` / `egg_neptune`（蛋）。F4 已验收。


## 21. [美术] F2 掠过镜头与长航线（12-02，白模待验收，Studio 未保存）

**调用（逻辑 FirstFlight.client）**

```lua
flight = FS.prepare(launch.rocket, launch.home, nil, {
	plan = plan, t0 = intro,            -- intro = 1 / plan.speed：服务器 t 里 FS 的 0 点
	launchArea = area, scale0 = launch.scale0, catchClosed = launch.catchPose0,
	speed = plan.speed, live = true, landing = "crash" })
flight:runTo(math.clamp(t - intro, 0, flight.duration))   -- 不再需要 showMap
```

- 传了 `opts.plan` 就不看 `legs` / `timeline` / `ascentDuration`。`show.duration = plan.duration − t0`。
- 段：`ascent → (flyby → transfer)… → transfer → orbit… → return → land`；`show.segment.type / .body`、`show.velocity`、`show.warp`。
- 掠过弧：`O.pt(b, b.a0 + sign · 0.42 · (2u − 1))`，sign 取「从上一站飞向下一站」那一侧（门环前后对称，倒着穿也好看）；门在弧中点 = `gate − t0`。门之间有空档（≥ 0.3 s）时弧 = 整个掠过窗口，否则只用 `FLY_SHARE`（0.6），其余给转场。
- 转场 `hopSeg`：三次贝塞尔（控制点沿前后两段的飞行方向，长 0.32 × 距离），参数用 Hermite 缓动，两端斜率 = 前后段速度 · dur / 3L，所以和掠过弧 / 轨道速度接得上、中间最快。
- 过门事件：绕圈门照旧（金环，`live` 时在一圈结束）；掠过门在 gate 时刻冰蓝小环 + 火花 + 点光，进弧时 `Sound.play("flyby")`。
- 跃迁光线：`FlightFX.WarpDisc`（30 × 0.2 × 30 看不见的板，摆在火箭前方 34 · scale、Y 轴朝飞行方向）+ 粒子 `Warp`（Box 形、往 −Y 喷、VelocityParallel、LockedToPart、Squash 3）。只在 `transfer` 段，`Rate = 260 · warp`，`warp = (v − 240) / (700 − 240)`。
- `setFever(on, body)` 6 颗星都认；`setOrbitFever` 对没几何的 key 直接返回。

**FlightCamera**（认领到美术）：`View:follow(r, eyeOff, lookOff, dt, rate)` 缓动「相对火箭的偏移」；`aim` 会清掉 follow 状态。掠过 `eye = r + (−d·40 + radial·14 + across·18)·S`、`look = r + (c − r)·0.3 + d·10·S`；转场巡航 `(−d·48 + side·22 + up·12)·S` 看向 `d` 和下一星方向的中间，按 warp 收到 `(−d·40 + up·8)·S`；FOV：掠过 +8、跃迁最多 +24。

**逻辑要改的**：`RouteShow` 去掉木星代演（`Route.body` / `feverBody` 有几何就返回 key；`build` / `map` 不再需要）；`Rules` 在掠过门之间加转场时间（用户 12-02 要求）。

**v2（12-02 实飞反馈「掠过镜头晃、入轨 / 出轨角度不自然」后重做，FlightShow LF 33,190 / FlightCamera 5,781，Studio 逐字节一致）**

- 掠过段 `flybySeg` 改成**穿门直线**：`pos = G + D · s`，G = 门点，D = 来路和去路的平均方向（压到切平面附近，指向星心的分量只到「直线最低点仍高出星面 15%」为止）。速度 `v = clamp(0.5 · min(进, 出), 40, 420)`，门在 `gate − t0`。段上带 `seg.dir` / `seg.radial`（镜头用）、`seg.gateIndex`（= plan.laps 下标）。
- 掠过门按穿门方向转：`prepare` 时 `gate:PivotTo(CFrame.lookAt(G, G + D, radial))`，原 pivot 存 `S.gatePivots`，`cleanup` 还原（`opts.worldFever == false` 时不动门）。
- 转场 / 爬升 / 返航统一 `curveSeg`（三次贝塞尔 + Hermite 缓动，两端斜率按前后段速度，夹 0.02–2.5），起止速度都接得上。轨道段带 `final`（最后一圈）。
- 火箭转向限速 `TURN_MAX = 220` 度 / 秒（`FS.at` 里四元数插值按角度截断），曲线拐点不再一帧甩过去。跃迁光线在返航段也开。
- **助推（用户选「A 纯表现」）**：`flight:boost(i)`，i = 掠过门在 `plan.laps` 的下标；每门只触发一次，非掠过门 / 重复调用直接返回。效果：门后半段 `s = v·dur·((bu−ub) + (1−bu)(τ + 0.8τ²))`（末速约 2.4×），重算下一段转场让速度接上；两道 FX 环 + 闪光 + `super` 音效（1.25 倍音高）+ 机头破风锥 `FlightFX.BoostShock`（ForceField 冰蓝，0.9 s 淡出）+ 跃迁线 / 尾焰加强。`show.boostKick`（1 → 0）给镜头。不改服务器时间轴和判定。
- **FlightCamera v2**：方向 = 火箭速度按 `DIR_RATE 2.5` 缓动；`View:ideal` 按段给 `mode, eye, look, fovAdd`：ascent / flyby（段自己的固定坐标系，从后 46 → 34 贴近，偏外 12、偏侧 16，FOV +8）/ orbit（远景，最后一圈 u > 0.85 交回追尾）/ land / chase（转场看向下一星 40%，返航前半段逐渐转向家园，跃迁收成正后方、FOV 最多 +24）。换模式时按「相对火箭的偏移」淡入：orbit 2.0 s、land 1.6 s、flyby 1.2 s、chase 1.0 s。助推时镜头后推 16 · S、FOV +12（sin 包络）。
- 离线测量（海王星 T5 speed 2，FLYBY 仍 1.2）：掠过镜头 17–100 度 / 秒（v1 是 300–400），返航起点 111（v1 1757），落地 156（v1 326），火箭转向全程 ≤ 218（v1 转场 500–700）；带助推时掠过速度 81 → 204–239。门测完全部还原。

**逻辑要接的（v2）**：本人飞行掠过门 PERFECT 时调 `flight:boost(i)`；`Economy.FLYBY` 用户要拉长（美术建议 2.0 s），改了之后美术复测镜头。

**v2.1（12-02，逻辑已接 boost、FLYBY = 2.0 之后复测；FlightShow LF 33,764 / FlightCamera 6,249，Studio 逐字节一致）**

- 镜头淡入改成：位置按「相对火箭偏移」线性过渡，朝向每帧从当前朝向往（移动中的）目标朝向转「剩余份额」`(w − w上帧) / (1 − w上帧)`。原来两个偏移直接 Lerp，目标绕星转过 180° 后会翻到另一侧，火星入轨出现 450 度/秒的单帧尖峰；现在是 154。
- 破风锥加 Neon 内壳 `FlightFX.BoostShockCore`（外壳的 0.72 / 0.8 倍，透明度 1 − 0.45 · kick²），整体前移到锥尖伸出机头（中心 = 机头 + d · 0.2 · 高）。ForceField 外壳单独在高透明度下几乎看不见。
- 复测（FLYBY 2.0，掠过窗口 speed 2 时 1.0 s）：海王星 T5 掠过镜头 20–93、转场 ≤ 148、入轨 139、返航 111、落地 109；土星 T4 / 火星 T3 / 月球 T1 各段都 ≤ 155。爬升前先走点火蓄力时爬升 39。截图 `art/review/F2_助推_破风锥_侧面.jpg`、`F2_助推_飞行镜头.jpg`（木星门 PERFECT 后 0.13 s；Edit 里粒子不喷、FX 环 / 闪光已淡出）。

**v2.2（12-02 用户实飞反馈「火箭落地，camera 来回晃动 2 下」；FlightShow LF 34,240 / FlightCamera 6,560，Studio 逐字节一致）**

- 原因在 FlightCamera（不是 CatchShow / ShowFX 的震动）：返航转竖直下落时，追尾镜头被带到火箭正上方，水平朝向绕竖直轴扫了约 160°；降落镜头又从俯视 -80° 淡入，俯仰被抬到仰视 +13° 再落回。
- 改法：轨道镜头一直用到最后一圈结束（去掉 `final` 段最后 15% 交回追尾），返航一开始就一次淡入（`BLEND.land` 1.6 s）到「落地侧拍跟随」，返航和降落全程都用它：`eye = r + off · (1 + 0.5 · clamp(h / 120S))`，`off` = 原落地镜头偏移 `frame(−16, 6.5, 25) · S`，`look = r + Y · (降落 3 → 5，返航 3)`。镜头和火箭平齐、一起下降，最后停在原落地构图上。追尾只剩转场在用。
- 实测（4 种配装，plan 先过 `RouteShow.showPlan` 去掉入轨门）：返航最快 66 度/秒、降落 ≤ 3，全程各段 ≤ 154；俯仰范围 -21° ~ -5°（原 -80° ~ +13°）。
- 新接口 `flight:boostEntry()`：入轨门 PERFECT 时逻辑调（本人飞行）。只播助推特效（`boostFX`：双环、闪光、super 音效、破风锥、`boostKick` 镜头后推），不改航线（入轨后各圈时刻固定）；每次飞行只生效一次。`FS.boost` 的特效部分也改走 `boostFX`。
- 测试注意：`Rules.performance` 现在带 `{kind = "entry"}`，直接传给 FlightShow 会少一段转场；测试要和 FirstFlight 一样先过 `StarterPlayerScripts.RouteShow.showPlan(plan)`。

## 22. [美术] M6 回收支架 L5 极光 / L6 星环 + 待机特效 + F12 升级特效（12-02；M6 已验收，F12 待验收，Studio 未保存）

- **文件**：`studio/shared/CatchArms.lua`（`armL5` / `armL6`、`footBase` 第 5 / 6 级、`A.build` 台面环）；验收台 `studio/world/15_m6_review.lua` ↔ `ServerStorage.WorldBuild.B15_m6_review` → `Workspace.OrbitWorld._M6Review`（世界 z ≈ 280，家园背后；从左到右 L4 对照 / L5 合拢 / L5 张开 / L6 合拢 / L6 张开，前四座夹满配传说火箭）。验收台不删，等用户说。
- **LEVELS**：L5 `Aurora Catcher`（bonus 3000、share 0.20、win 0.42、cost 300000、`4FE3D0`、h 12.5、foot 0.7）；L6 `Halo Catcher`（9000、0.25、0.48、cost nil、`FF9A2E`、h 13）；L4 cost 改为 20000。数值以 `Economy.BRACKET` 为准（逻辑所有），这里只是镜像。
- **L5 极光**：浅青半透明水晶柱（`SmoothPlastic` `7FEFE2` T 0.3 —— Glass 在夜空下会折成深蓝，别改回）三段下宽上窄 + 柱芯青 / 紫极光 + 深蓝套环光缝；紫 / 绿螺旋丝带 Beam（SpinFX）；水晶菱形关节；深蓝臂 + 紫色背鳍（靠柱高、向爪斜下）+ 青底光；磁力爪（上下弯爪 + 三道呼吸磁场弧）；柱顶一圈 Beam 光帘（青 → 绿 → 紫、往上渐隐，SpinFX 慢转）+ 绿色光环。
- **L6 星环**：白柱 + 4 道金肋 + 三道金环（彩虹细带）；三道倾斜星环 Beam（外金内彩虹，相邻反向转）；6 片金碎片绕柱；金环关节 + 红宝石；白臂 + 金脊 + 彩虹带；C 形金爪（内圈彩虹、两端红 / 蓝宝石）；金冠 + 彩虹宝石。台面：L5 青色细环、L6 金环 + 彩虹细环。
- **待机特效**（用户「极光、星环支架上面添加符合主题的特效」）：粒子 + 点光，全挂在透明 deco 件上，随臂开合一起动。
  - L5：`AuroraMist`（柱身青 → 绿 → 紫柔光团缓升）、`AuroraRise`（光帘顶飘出的光点）、`MagSpark`（爪口射向火箭的青色磁场火花）、关节 / 光帘点光（0.7 / 0.6）。
  - L6：`StarDust`（金白星芒沿柱上升闪烁）、`GemAura` + `GemGlint`（宝石金色光晕 + 间歇星芒）、`ClawGlint`（C 爪彩虹闪点）、关节 / 宝石点光（0.6 / 0.7）。
  - 点光亮度别调高：1.4–1.6 时整支火箭和台面被染黄。
  - 粒子在 Edit 截图里拍不到，Studio 视口里能看到；SpinFX / RainbowFX / PulseFX 只在 Play 里动。
- **升级牌数值归逻辑**（12-02 逻辑会话提议，约定 3）：`A.updateBoard(board, level, info)` / `A.boardLines(level, info)` 加可选 `info = { name, bonus, share, win, cost, nextName, nextBonus, nextShare, nextWin }`。
  - 传了 `info` 就只按它显示：`nextName == nil` 为满级（按钮变灰 MAX）；`cost` 是升到下一级的价格；有 `nextBonus` 时升级行写成「UPGRADE → LV n Name · +bonus」。
  - 不传就沿用 `A.LEVELS`（兼容）。以后 `A.LEVELS` 只管模型（颜色、臂高、地脚），数值不用再对齐。
  - 逻辑在 HomeSession / FirstFlight.server 里从 `Economy.BRACKET` 和 `Text.CATCHER` 取值传进来。
- **F12 升级特效**：新模块 `studio/shared/CatchUpgrade.lua` → `OrbitShared.CatchUpgrade`（客户端）。原来升级只有换模型 + 音效 + 提示，没有画面，所以新做一套、各级换配色。
  - 调用：`CU.play(area, level)`。`area` = 含 CatchArms 的 LaunchArea；会等到 `area.CatchArms` 的 `Level` 属性等于 level 再播（最多等 3 s，复制延迟兜底），不阻塞。`CU.playOn(arms)` 直接对一个 CatchArms 模型播，测试用。
  - 约 2 s：
    1. 台面冲击环 + 闪光（L5 / L6 轻震）；
    2. 每根支架一道半透明 Beam 光柱，三道能量环从脚扫到顶（开合姿态都跟着支架轴）；
    3. 顶端爆开：L1–L4 用等级色火花；L5 极光柔光团 + 青色火花；L6 星芒 + 彩虹火花；
    4. 台面第二道环：L5 青紫；L6 金环 + 彩虹环 + 彩虹纸屑。
  - 只生成 `_ShowFX` 和 Terrain 下的临时件，播完自动清理，Edit 里也能预览。
  - 接线（逻辑）：WorkshopView 收到 `op == "upgrade"`（以及测试用 `testLevel`）时，在放 `sound.chord("unlock")` 的地方调 `CU.play(self.area, w.level)`。

## 23. [美术] M2 维修机器人 16 款 + M3 机器人蛋 3 个（12-02，待验收，Studio 未保存）

按原画 A-E3 做，全部运行时生成（零件 + 自带特效），验收台 `Workspace.OrbitWorld._M23Review`（`_M6Review` 后面，z ≈ 300–345；建造脚本 `studio/world/16_m23_review.lua` = `ServerStorage.WorldBuild.B16_m23_review`）。

**`OrbitShared.RobotKit`**（`studio/shared/RobotKit.lua`）
- `RK.build(id)` → Model `Robot_<id>`：脸朝 −Z，WorldPivot = 身体中心，高约 2.5 格（R15 的一半）。所有零件 Anchored、不碰撞、不查询。
- 属性：`RobotId`、`Rarity`（1 普通 2 稀有 3 史诗 4 传说；限定和鲲宝按 4）、`Kind`（egg / limited / event）。
- 挂点（Attachment）：`ToolTip`（修理工具尖端，F6 修理光束从这里出）、`Thruster`（底部喷口）、`TrailTop` / `TrailBottom`（Trail 已挂好：普通无、稀有蓝、史诗紫、传说彩虹）。
- 自带特效：喷口火焰脉动 + 光点粒子、眼睛 / 灯条 PulseFX、旋转件（螺旋桨、光环、火环）用 SpinFX（SpinFollowParent），传说级有光晕粒子 + 点光；各款专属：moon_3 扫描光束、moon_4 金色月牙翼、jupiter_2 螺旋桨、jupiter_4 双火环 + 小卫星 + 电弧、neptune_4 冰翼 + 三叉戟 + 冰潮 + 雪花、limited_3 像素火焰、kun 半透明身体 + 星点。动起来依赖客户端 RocketFX（Play 里才动）。
- `RK.IDS`（16 个 ID）、`RK.RARITY_COLOR`。
- 逻辑侧 RobotFollow 每帧 PivotTo(lookAt)，机器人脸朝前进方向。

**`OrbitShared.EggKit`**（`studio/shared/EggKit.lua`）
- `EK.build(id)`（moon / jupiter / neptune）→ Model `Egg_<id>`：蛋壳 2.3 × 3，属性 `EggId`；裂纹 `Crack`（Neon 折线，透明 0.45，F5 摇晃时可以调亮）；自带光点粒子和点光。
- `EK.shards(id, cf)` → Model `EggShards`，子模型 `Shard_i`（月球 5 片、木星 / 海王星 6 片），每片属性 `Dir` = 世界坐标的炸开方向。F5 开蛋：隐藏蛋 → 在同一 CFrame 生成裂片 → 沿 Dir 飞出 + 旋转 + 淡出。
- `EK.IDS`、`EK.COLOR`（蛋主色，可用于光柱 / 纸屑）。

**12-02 追加：传说 / 限定 / 活动本体加强特效（`ULTRA`，用户「体内冒出红黑色火焰之类，做夸张」）**：`RK.build` 末尾对 7 款再叠一层，接口不变。
- 体内火焰用 `fire_main.dds` 粒子从身体体积往上冒；「黑焰」= LightEmission 0 的暗色火放在发光火后面（ZOffset −1）。
- moon_4 白金圣焰 + 背后月光轮（光环 + 12 道光芒慢转）+ 3 颗小月球环绕 + 月尘；jupiter_4 红黑烈焰 + 3 道闪电快闪 + 脚下风暴漩涡快转 + 火星；
  neptune_4 冰焰 + 两圈冰棱反向环绕 + 三叉戟顶电光 + 气泡；limited_1 熔金火焰 + 背后双齿轮 + 5 枚金币环绕；
  limited_2 粉紫电焰 + 粉 / 青交叉光环（带电子）+ 8 块故障方块快闪 + 电火花；limited_3 红黑魔焰 + 红眼 + 8 块像素火块环绕 + 黑火吐息；
  kun 星河双旋臂 + 头顶星冠 + 星云柔光 + 星光上浮。
- 每款 37–62 个零件、6–10 个发射器。粒子和旋转只在 Play 里可见。

## 24. [美术] F5 开蛋演出 + F6 机器人维修 / 回舱重组（12-02，待验收，Studio 未保存）

**F5 `OrbitShared.EggShow`**（新模块，`studio/shared/EggShow.lua`，客户端）
- `ES.play({stand, egg, robots, camera, onReveal})` 阻塞：抽 1 约 4.4 s，抽 3 约 5.3 s。`stand` = 家园 `ShopSlots` 里 `ShopKind = "eggs"` 的 Model（演出放在台顶 `Tier2` 上，台上展示蛋 `ShowEgg` / `Crater` 用 LocalTransparencyModifier 暂时隐藏）；也可以直接给 `at`（台面中心，LookVector 朝观众）。
- 时间轴：蛋从 9 格高处落下（冲击环 + 尘土）→ 0.8–2.0 s 摇晃加速、裂纹亮起，最后 0.4 s 变成稀有度色 → 破壳（EggKit 裂片沿 Dir 炸开淡出、闪光、冲击环）→ 机器人 1.35 倍升起转一圈。稀有以上有光柱，史诗以上有纸屑，传说加全屏白闪、金色放射光芒和彩虹纸屑。抽 3 按稀有度从低到高依次破壳，间隔 0.45 s。
- 默认切镜头到台前（Scriptable），演完还回 Custom；`camera = false` 不动镜头。`onReveal(i, id)` 在每只破壳时回调（全服公告由逻辑做）。
- 坑：演出对象 S 上的台面字段叫 `stage`，不能叫 `at`（会盖掉 `S:at(t)` 方法）。机器人要在进 DataModel 前 `ScaleTo`，SpinFX 进场时才记相对位置，之后再缩放会错位。

**F6 `CrashShow`**（改动，接口不变：`X.play(area, rocket, {robot = id, rebuild = bool})`，仍阻塞约 5.4 s）
- `opts.robot`：找到 `workspace._RobotFollow` 里本玩家（名字含 `_<玩家名>_`）、`RobotId` 相同的跟随模型并隐藏，换成 1.8 倍同款从它的位置飞到发射台靠玩家一侧、火箭半高（半径 6.5）。2.9–4.5 s 绕火箭转 120°，ToolTip 射出稀有度色光束，落点上下扫、冒火花（传说是彩虹火花），部件照旧飞回；4.5 开心转一圈，4.9–5.4 飞回跟随位置，恢复跟随模型。没有跟随模型时从 `opts.robotFrom` 或角色旁出发。
- `opts.rebuild`（首航没有机器人）：2.2 s 起组装舱射出青色牵引光束，碎片被吸进舱里隐藏；3.0–3.6 s 舱里焊花 + 闪光；3.7 s 起部件从舱里沿高弧线一件件飞回卡位。没有用完整的 AssemblyShow，因为它会替换台上的火箭模型，和 FlightShow 的 cleanup 冲突。
- 没有 RobotKit 或者生成失败时退回原来的无人机。

## 25. [美术] M7 星鲲模型（12-02，待验收，Studio 未保存）

- 用户「继续做 M7」，按原画 A-E4（星际鲲鹏）做。新模块 `OrbitShared.KunKit`（本地 `studio/shared/KunKit.lua`，Studio 逐字节一致）。
- **接口**：
  - `KK.build({lod = "near" | "far", scale})`：返回 Model「StarKun」，朝 −Z。
  - `KK.wave(base, t, amp)`：返回沿身体的采样函数。
  - `KK.pose(kun, sample, t)`：按采样摆好每一节，并扇动翅膀、鳍、尾鳍、星系盘。
  - `KK.LENGTH`：全长，约 284 格。
  - F7 巡游可以把 `sample(d)` 换成沿路线曲线的采样（d = 离头的距离），每帧调用 `pose`。
- **结构**：
  - Head：头、下颌、喉褶、发光蓝眼、9 片金白冠刃、两片胸鳍。
  - Seg_1..12：每节有 `Offset` 属性，半径 26 → 7；藏青背和珍珠白腹，背上一颗金点。
  - 鹏翼 Wing_L/R：在 Seg_2，金骨、半透明翼膜、12 片主羽和 10 片次羽。
  - 星系盘 Galaxy_L/R：在 Seg_3。
  - Tail：尾柄、小鳍、尾鳍。
  - 会动的子件带属性 `Rest` / `Flap` / `Side`。
- **两档细节**：
  - near（191 零件）：多出每节两道金纹半环（Beam）、体侧星光、6 条星云 Trail 和尾部星尘。
  - far（124 零件）：没有 Beam，羽毛减到 4 + 3 片，多一层 `FarGlow`。
- **缩放**：`scale` 用 ScaleTo，再把 `Offset` / `Rest` 一起乘上；建好之后不要再缩放。
- **验收台**：`Workspace.OrbitWorld._M7Review`，由建造脚本 `studio/world/17_m7_review.lua`（`ServerStorage.WorldBuild.B17_m7_review`）生成。
  - near 在 (−150, 70, 470)，far 在 z = 600，头都朝 −X。
  - 客户端脚本 `KunReviewAnim` 在 Play 里让两条一起游。
- **踩坑**：Attachment 要先设 Parent 再设 WorldPosition，否则会按原点算局部坐标，金纹半环整排跑到身体外面。已修。
- **12-02 v2 重做**：用户反馈第一版「像虫，不像星鲲，要类似鲸鱼的体型和头部」，按原画重做。
  - **鲸身**：节距 16 改成 14；每节改为长 50 格的椭球，大幅重叠，连成光滑鲸身。半径 27 → 6.2，前粗后细。
  - **鲸头**：头背（54×50×130）+ 宽扁长吻 + 白色大下颌（比上吻略突出）+ 吻脊 + 口裂线；喉褶顺着下颌弧度；眼睛改小，放在口裂后上方。
  - **金纹**：去掉每节一圈的金色半环（像虫子体节），改成从头背铺到第 10 节的金纹网格（5 条经线 + 每节一道横缝，`GoldSeam`）。
  - **鹏翼**：往上后方掠起，飞羽加宽。
  - **胸鳍**：又长又窄的座头鲸式。
  - **星系**：挪到 Seg_4，贴在体侧，只有中间鼓出，改成轻微晃动、不再整体旋转。
  - **尾巴**：细尾柄 + 每边 3 根扇形羽尾，每根羽尖拖一条尾迹。
  - 零件数：near 282 件、121 条 Beam；far 143 件。`KK.LENGTH` = TAIL_D + 90 = 288。接口不变。
- **12-02 v3 优化**（用户 4 条：龙角、发光有威慑的眼、翅膀按原画加材质、尾部拖尾）：
  - **龙角**：去掉冠刃，换成一对鹿形龙角 `Horn`。主干 5 节圆柱，粗 7.5 → 1.8；下段金属金、上段亮金；带 3 根分叉 `HornTine`；角尖 `HornTip` 发光并冒星火。角根后面加一小束金白鬃 `Mane`。
  - **眼**：改成杏仁形发光眼 `Eye`（15×6.6），配深色竖瞳 `Pupil`、高光、深色眼眶 `EyeSocket`、前低后高的怒眉 `Brow` + `BrowGold`。光晕粒子 `EyeHalo`、星火 `EyeSparks`、PointLight 亮度 3；外眼角往后拖一道眼光 `EyeGleam`（Beam），游动时还有 `EyeTrail`。
  - **翅膀**：
    - 前缘改成 3 段弧形金骨。
    - 16 片覆羽，加上三列飞羽：初级 11、次级 9、三级 6 片；每片是羽面 + 金缘 `FeatherRim` + 白羽轴 `FeatherShaft`。
    - 翼膜：发光底层上叠一层 ForceField 材质 `MembraneFlow`，会自带流动光纹。
    - 3 条贴图光带 `WingFlow`（引擎内置 `sparkles_main.dds`，往翼尖滚动），前缘有星尘 `EdgeStars`。
  - **尾部**：
    - 7 根尾羽（中间 1 根 + 每边 3 根），用同一套羽片做法，加粉色尾宝石 `FlukeGem`。
    - 每根羽尖一条常驻星云流带：`NebulaGlow` 发光带 + `NebulaStars` 闪光贴图反向流动，带 CurveSize 弯曲，长 70–106 格，不动也看得见。
    - 另有带贴图的 Trail、尾柄星光 `StalkStars`，`TailDust` 加强。
  - 新工具函数 `cyl`（圆柱段）、`beamX`（带贴图 / 弯曲的 Beam）、`feather`（羽片），常量 `SPARK`。全部用引擎内置贴图，没有上传资源。
  - 零件数：near 496 件、143 条 Beam；far 191 件。接口不变。

## 26. [美术] M7 星际鲲鹏新版 KunPeng（12-02，待验收，和旧版 KunKit 对比）

用户给了新原画（`art/concept/A-E4b_星际鲲鹏_参考.webp`），要求「高度还原原画的特性、材质和纹理」，旧模型保留做对比。

- **新模块** `OrbitShared.KunPeng`（`studio/shared/KunPeng.lua`）：接口和 `KunKit` 完全一样（`build({lod})` / `pose(kun, sample, t)` / `wave(base, t)` / `LENGTH`，子件 `Head`），根上多一个属性 `Kit = "KunPeng"`。逻辑侧要换只需把 require 从 KunKit 改成 KunPeng，**等用户对比后决定**。
- **自绘贴图**（脚本 `art/textures/src/make_kunpeng.py`，PIL + numpy；id 记在 `art/textures/asset_ids.json`）：
  - `kp_body` 78670858029550：藏青底 + 金缝 Voronoi 甲片（抖动网格、U 向无缝）、少量青色甲片、星点；腹部白底竖褶，金线分界。
  - `kp_body_galaxy` 132555539486213：同上，体侧加粉紫旋臂星系（只用在 Seg_4）。
  - `kp_feather` 82267626406702：羽片（左根右尖，金上缘、淡紫下缘、白羽轴、羽枝、星点，透明底）。
  - `kp_membrane` 80310764351548：半透明能量翼膜（脉络 + 星座）。
  - `kp_strand` 79243371700113：无缝波纹光丝，用于翼光带和尾部星云流带。
- **贴图椭球** `texEll`：SpecialMesh FileMesh 14255874510（UV 球，尺寸 200），零件 CFrame 要乘 `AXES = fromMatrix(0, (0,-1,0), (0,0,1))`，Size 按（高, 长, 宽）摆，这样贴图 u=0.5 落在背脊。羽片 / 翼膜 / 背鳍是透明薄板两面贴 Decal（`decalBoard`，贴图横向 = 板的本地 X）。
- **造型**：
  - 鲸头：贴图头背 + 长吻，白色大下颌 + 喉褶，金吻脊，口裂线；发光蓝眼（金眼眶、竖瞳、高光、两片金眉甲、光晕 / 星火 / 眼光 Beam / Trail）。
  - 金头冠：头顶两侧 7 排金鳞甲贴着头皮往后掠（`CrestPlate` + 发光 `CrestEdge`），最后一对长刃 `CrestBlade` + 发光尖。
  - 身体：12 节贴图椭球，半径 26.5 → 6；Seg_4 用星系贴图并加 `GalaxyGlow` 光 + 粒子；Seg 3–10 背上小刃鳍（贴图板）；`BodyStars`。
  - 翅膀（Seg_2）：4 段金骨，翼膜贴图板，18 片覆羽 + 三列飞羽（羽片贴图 + 金缘），`WingFlow` 光带（strand 贴图）、翼尖星光、前缘星尘。
  - 胸鳍（4 片羽刃）、腹鳍（Seg_6）。
  - 尾：细长尾柄，7 根羽尾，10 条常驻星云流带（`StreamGlow` + `StreamStrand`，长 90–156，带弯曲），Trail、`TailDust`、`StalkStars`。
- **规模**：near 407 件、28 条 Beam、258 个 Decal；far 126 件、82 个 Decal。
- **验收台** `Workspace.OrbitWorld._M7ReviewB`（建造脚本 `studio/world/18_m7b_review.lua` = `ServerStorage.WorldBuild.B18_m7b_review`）：近景 z = 800、远景 z = 960，高 70，头朝 −X；在旧台 `_M7Review`（z ≈ 470 / 600）南边。Play 里客户端脚本 `KunPengReviewAnim` 让它们原地游动。
- **踩坑**：新上传的贴图刚上传时 `PreloadAsync` 会报 Failure（审核中），过一会儿就 Success，不用重传。
- **12-03 体侧星云放大**（用户「体内星云放大一些，现在看很小」）：
  - 原来星系画在 Seg_4 的鲸身贴图上，但鲸身各节大幅重叠，Seg_4 只露出约 14 格，所以星系显得小。
  - 改成 Seg_4 外面罩一层透明星云壳 `GalaxyShell`（UV 球，宽 56.5、高 53.7、长 118，中心比本节靠前 10 格，绕竖轴转 180°），尺寸按鲸身外轮廓拟合，星系范围内离鲸身 0.4–4.6 格。贴新图 `kp_galaxy` 77267625152176（透明底，两侧粉紫旋臂 + 星云雾 + 星点，`make_kunpeng.py` 的 `galaxy_overlay()`）。星系直径约 55 格，竖向差不多占满体侧。
  - Seg_4 鲸身改回普通 `kp_body`（`kp_body_galaxy` 留在 TEX 里不再使用）。星系辉光粒子 34 → 46、灯光范围 50。
  - **踩坑**：SpecialMesh 贴图的透明底，只有零件 Transparency 非 0（这里设 0.02）才生效，为 0 时透明处渲染成黑色。另外 UV 球贴图的 v 方向和身体前后相反。
  - 中间试传过一版 89673898744628（已弃用）。
- **12-03 体内星云 v2**（用户：和原画差距大，贴图像剪下的长方形贴上去，边缘没过渡）：
  - 直边的原因：星云雾延伸到了星云壳和相邻鲸身 / 头背的交线外，被切出直边。
  - `galaxy_overlay()` 重画，按原画「体内星云」细节图：倾斜椭圆旋涡（沿身体半轴 27 格、绕身体半轴 16.5 格、前端上翘 12°），暖白核心 → 粉 → 紫 → 蓝的两条主臂加细丝，臂上撒星点，星系盘底色更深。整个星系在沿身体 ±27 格内柔和淡出到 0，完全落在壳高出鲸身的范围里，不再有直边。贴图坐标按身体实际尺寸换算（周长 177、长 118），所以在身体上不会被拉伸。
  - 新 id `kp_galaxy` 85224569198585（77267625152176 已弃用）。星系灯光降到 1.1 / 40，免得把白腹染粉。
- **12-03 体内星云 v3：会转**（用户：星云参考翅膀做流转动效、星云可以转；星云后面不要黑底）：
  - 去掉 `GalaxyShell` 椭球壳（TEX 里的 `galaxy` 也删了；`kp_galaxy` 的 `galaxy_overlay()` 改成盘底全透明，但已不再使用）。
  - 两侧各一个半径 30 的透明星云球：mover `GalaxySpin_L` / `GalaxySpin_R`（Seg_4 下，`Flap = "spin"`），里面是 `GalaxyCap`（UV 球，60³）。星系画在球的赤道点（u = v = 0.5，对应 texEll cf 的 +Y）周围；cf +Y 对准体侧法线 (±0.983, 0.138, 0.122)，球心在本节本地 (∓2.231, −0.314, −0.199)。`KP.pose` 里 `kind == "spin"` 绕本地 Y 转 `−side·t·0.35`（约 18 秒一圈）；球绕自身轴转几何不变，所以看上去就是星系在体侧旋转。near / far 都有。
  - 新贴图 `kp_galaxy_cap` 123823818409141（`make_kunpeng.py` 的 `galaxy_cap()`）：先在正方形盘面图里画正面圆形旋涡（半径 20 格；暖白核心 → 粉 → 浅紫 → 浅蓝两条主臂 + 细丝 + 星点，底透明），再按球面角距离重采样成等距柱状。外圈要用浅紫 / 浅蓝，深蓝紫叠在蓝色鲸身上看不见。
  - **踩坑**：星系不要画在 UV 球极点，极点处网格三角形挤成一圈，核心会糊、星点看不见（中间试的极点版 95419030132138 / 119123832104730 / 103757725788675 已弃用）。
  - 星云球位置按鲸身外轮廓拟合：星系中心离身体约 3.8 格，外圈贴近身体。
- **12-03 [美术] M7 验收通过**：用户验收新版 `KunPeng`（含会转的体内星云）。F7 巡游和逻辑的 KunHud 都改用 `OrbitShared.KunPeng`；旧 `KunKit` 和 `_M7Review` / `_M7ReviewB` 验收台先留着，等用户说删再删。

## 27. [美术] M8 拾取物 PickupKit（12-03，待验收，Studio 未保存）

- 模块 `ReplicatedStorage.OrbitShared.PickupKit`（本地 `studio/shared/PickupKit.lua`），按原画 A-E4「拾取物」栏做 3 种：光球 `orb`、幸运药水 `potion`、鲲鳞 `scale`。
- 接口：
  - `PK.IDS`、`PK.COLOR`（主色，UI 用）。
  - `PK.build(id, { scale = k, fx = bool })` → Model `Pickup_<id>`。光球直径 6 格，正面朝 −Z，属性 `K` / `PickupId`，透明点击球 `Hit`（CanQuery，约 1.5 倍外形）。`fx = false` 时不加灯、柔光、粒子（图标、远处用）。
  - `PK.animate(m, cf, t)`：每帧调用，上下浮动 + 自转（光球只转里面的金币子 Model `Coin`）。
  - `PK.setTaken(m)`：被别人抢走时变灰，熄灯、柔光、描边，停粒子，贴图压灰，设属性 `Taken`。
  - `PK.viewport(id, px)` → ViewportFrame 图标。
- **v2「高度还原原画」**（用户：包含模型、贴图、纹理）：
  - 自画 4 张贴图（`art/textures/src/make_pickups.py`，id 也记在 `art/textures/asset_ids.json`）：
    - `pk_coin` 121128587412676：奶白外圈、渐变金面、深色内圈线。
    - `pk_clover` 111098248929834：四叶草。
    - `pk_scale` 117176598458442：上圆下尖鳞片，白边，浅蓝 → 淡紫 → 粉渐变，竖脉 + 弧线 + 右上四角星。
    - `pk_scale_rim` 74698643487167：同形白色剪影。
  - 光球：金色币边圆柱 + 正反两面币面贴图板，外面一团金色柔光 + 星火，去掉了球壳。
  - 药水：灰青半透明圆底烧瓶 + 下半瓶绿色发光药水 + 棕色软木塞，正面四叶草贴图板，左上竖条高光，`Highlight` 白描边（原画的白轮廓），绿色柔光 + 气泡。
  - 鲲鳞：7 层贴图板叠成 0.6 格厚（最前 / 最后是 `pk_scale`，中间 5 层 `pk_scale_rim`），斜着看是一圈白色厚边，紫色柔光 + 星火。
  - 柔光 = BillboardGui 上 24 层圆角 Frame 同心叠出的径向柔光（直径 10–10.5 格 × K）。
- **踩坑**：
  - 引擎的 `BackgroundGlow.png` 放进 BillboardGui 几乎看不见。
  - Decal 贴在零件中心的 PointLight 附近会被照到发白，所以灯亮度降到 0.6–0.8。
  - Decal 正面看过去的「左」是局部 +X（相机朝 +Z 看时 RightVector 是 −X），手摆的高光要放 +X。
  - `Highlight` 同屏上限 31 个，只给药水用（稀有掉落），F7 若同屏药水很多要注意。
  - ViewportFrame 里 BillboardGui 和 Highlight 都不渲染，图标只有本体。
- 验收台 `Workspace.OrbitWorld._M8Review`（`studio/world/19_m8_review.lua` = `ServerStorage.WorldBuild.B19_m8_review`），z = 1080、高 70，正面朝 −Z：
  - 3 倍：光球 x = −150、药水 −125、鲲鳞 −100。
  - 1 倍：−70 / −60 / −50，被抢走的灰光球 −40。
  - Play 里客户端脚本 `PickupReviewAnim` 让它们转动。
- **12-03 [美术] M8 验收通过**：用户验收 `PickupKit` 贴图版。已通知逻辑会话把 KunHud 的霓虹球占位换成 `PK.build("orb")` + `PK.animate` / `PK.setTaken`。`_M8Review` 先留着，等用户说删再删。
- **12-03 [美术] 旧星鲲已删除**（用户要求）：
  - Studio 删了 `ReplicatedStorage.OrbitShared.KunKit`、验收台 `Workspace.OrbitWorld._M7Review`、`ServerStorage.WorldBuild.B17_m7_review`。
  - 本地删了 `studio/shared/KunKit.lua`、`studio/world/17_m7_review.lua`（两个文件都没进过 git）。
  - 删之前确认过：KunHud 优先 require KunPeng，不受影响；已请逻辑会话去掉退回 KunKit 的分支。
  - `KunPeng.lua`、`18_m7b_review.lua` 里提到 KunKit 的注释已改，Studio 同步，字节一致。
  - 新版验收台 `_M7ReviewB` 保留。
  - 第 25 节记的是旧版，只作历史参考。

## 28. [美术] 星系拉开 · A 白模（12-03，等用户过目，Studio 未保存）

- 方案：`docs/M2_星系尺度与F7星鲲巡游_方案.md` A 节（总控 12-03 审过）。
- `OrbitShared.Orbits`：`bodies` 里仍写拉开前的数值，文件末尾按 `O.LAYOUT = { key = { K, RK } }` 统一换算。
  - 中心沿「家园 `O.HOME` (0, 5, 122) → 星」往外推 K 倍；`r / orbit / gateR / shard` 放大 RK 倍。
  - 每个 body 新增 `c0 / r0`（拉开前的中心 / 半径）和 `k / rk`。
  - 虫洞 `O.wormhole` 同样换算（K 3.0、RK 1.6），也有 `c0 / r0`。
  - K / RK：月球 1.6 / 1.5、火星 1.9 / 1.6、木星 2.2 / 1.7、土星 2.5 / 1.8、天王星 2.7 / 2.4、海王星 3.0 / 2.6。天王星和海王星的 RK 比方案表里大，是为了保证视角约 6° / 5°。
- 实际位置（包围盒中心，距家园）：

  | 星球 | 位置 | 距家园 |
  |---|---|---|
  | 月球 | (−104, 392, −191) | 509 |
  | 火星 | (−338, 771, −208) | 900 |
  | 木星 | (473, 1138, −776) | 1521 |
  | 土星 | (1365, 2258, −667) | 2750 |
  | 天王星 | (−225, 3558, −1171) | 3787 |
  | 海王星 | (910, 4998, −1230) | 5252 |
  | 虫洞 | (−3089, 5781, −706) | 6602 |

- `03_planets`（= `B03_planets`）：月球、木星的老式建造写死了旧坐标，建好、整体 ×1.3 之后，再以 `c0` 为轴心 `ScaleTo(1.3 × rk)`，然后 `PivotTo(c)`。其余 4 颗星、轨道门、锁定标签、虫洞直接读新的 `O.bodies`。
- 实看结论：
  - Lighting 里没有 Atmosphere，5000 格外的海王星和 6600 格外的虫洞都正常渲染，不用调雾。
  - 家园仰望看到的绿光带是家园信标 / 广场光柱的 Beam，原本就有。
- 客户端（FlightShow、PlanetReveal、JupiterReveal、FirstFlight）都从 Orbits 取位置，没有写死坐标。航行段（逻辑）和美化（空气透视、星尘带、跃迁表现）等用户看过白模再做。
- **12-03 [美术] 星系拉开 v2**（用户：还是太密；远星在家园看不到，到木星才发现）：
  - `Orbits.LAYOUT` 改成 `{ 方位角, 仰角, 距家园, 半径, far }` 直接摆，`rk = 新半径 ÷ 旧半径`，轨道 / 门 / 碎片同比放大。各星数值见方案 E 节。
  - 实际包围盒中心：月球 (−220, 473, −343)、火星 (−691, 1083, −95)、木星 (894, 1640, −1038)、土星 (1872, 3397, −873)、天王星 (−302, 5383, −2066)、海王星 (−2573, 6836, −2046)、虫洞 (−4581, 8320, 523)。
  - `03_planets` 末尾给 far 的星和虫洞打属性 `Far = true`（月球 / 火星 / 木星为 false）。客户端的隐藏和「发现」表现还没写，等逻辑给出「到过木星」的字段。
  - 这次 `screen_capture` 一直返回白屏（Studio 窗口可能被最小化），布局是用数值核对的：家园可见的 3 颗星相隔 ≥ 25°。
- **12-03 [美术] 星系 v2.1**（用户：家园看上去月球离木星很远、木星离第三颗星很近）：
  - `O.LAYOUT` 方位角 / 仰角重排：7 颗任意两颗相隔 ≥ 25°，月球 / 火星 / 木星两两相隔 34–36°。
  - 距离按「相邻段长度 = 方案 C 定稿的 812 / 1935 / 2014 / 3163 / 2678」反推（误差 ≤ 3 格），HOPS 和经济不变。
  - 距家园：月球 700、火星 1295、木星 2095、土星 3380、天王星 5325、海王星 6345、虫洞 7900。
  - 海王星 `orbitDur` 按方案 C 改成 9（只作显示）。
- **12-03 [美术] 远星隐藏 `FarSky`**（`studio/client/FarSky.client.lua` → `StarterPlayerScripts.FarSky`，LocalScript）：
  - `Planets` 里属性 `Far = true` 的模型在本地隐藏：零件 / 贴花 `LocalTransparencyModifier = 1`，粒子、Beam、Trail、灯、Billboard / SurfaceGui、Highlight 关掉。
  - 玩家属性 `MaxDest ≥ 3`（逻辑写），或飞行中相机离木星中心不到「木星轨道 × 4」时，2.5 s 淡入「发现」，再恢复关掉的东西。
  - **踩坑**：远星是 Persistent 模型，进服后才串流到客户端，脚本启动时 `Planets` 里可能还没有它们，所以要接 `Planets.ChildAdded`。
  - Play 验证：新存档 4 个远星全部藏住；客户端设 `MaxDest = 3` 后 1.2 s 淡到一半，2.5 s 全部出现、特效恢复；无新报错。
  - 发现瞬间还没有专门演出（提示文字、音效），留到美化。
- **12-03 [美术] 逐颗发现**（用户：火星没藏住；隐藏的星球连同图标和 UI 都要藏）。规则：月球一直显示；`MaxDest ≥ 1` 显示火星；`MaxDest ≥ 2` 显示木星、土星、天王星、海王星、虫洞，之后一直显示。
  - `Orbits`：新增 `O.REVEAL`、`b.revealAt`、`O.visible(key, maxDest)`；`O.LAYOUT` 去掉第 5 项 far；`b.far` 保留做兼容（= `revealAt > 0`）。
  - `03_planets`：各星、`WormholeGate`、`TransferRoute`（月球 → 木星旧航线虚线）打属性 `RevealAt`，清掉旧属性 `Far`。
  - `FarSky` 重写成按档隐藏：`RevealAt = n` 的模型在 `MaxDest < n` 时本地隐藏；`MaxDest` 变化时淡入。飞行中相机离 `O.order[n]` 那颗星不到「轨道 × 4」也当场发现。
  - **踩坑 1**：JupiterReveal / PlanetReveal / PlanetFX 在锁定状态下会主动把护盾、锁图标、锁定牌设回显示。FarSky 对每个藏起来的实例监听 `LocalTransparencyModifier` / `Enabled`，把别人设的值记下来、立刻压回隐藏，发现时按记下的值恢复，所以锁定 / 解锁外观仍由它们决定。
  - **踩坑 2**：信号是延迟触发的（Deferred），「正在自己写」的标志在回调里已经复位，不能用。改成记下自己最后写的值（`mine[d]`），回调里当前值等于它就忽略。
  - Play 验证：`MaxDest = 0` 只有月球，其余 7 个模型的零件和 Gui 全藏；设 1 后火星 1.2 s 淡到一半、3 s 全显，锁定牌恢复；设 2 后其余全显，木星护盾和锁定牌恢复成锁定外观；无新报错。
  - HUD 航线、星球图标和「已解锁本星系所有星球」公告已交给逻辑会话（用 `O.visible`）。
- **12-03 [美术] 锁定牌去掉锁**（用户）：`03_planets` 的 `lockLabel` 标题从「🔒 X · LOCKED」改成「X · LOCKED」，锁只留星球上的 `LockIcon`；Studio 里现有 6 块牌已就地改好。
- **12-03 [美术] Z-fighting 防闪**（用户截图：部件区边上的步道、出售店底座闪烁）：
  - `08_parts_review` 验收台步道 `Walkway.Deck`、`02_islands` 连桥 `Bridge_k.Deck`：桥面原来两头压进地板下 1–1.5 格、顶面只低 0.05，远看会闪。改成只铺两块地板之间的空档（步道 5 格、连桥 L）。
  - `07_home_misc` 商店 `BaseTrim`：顶面原来和 `Base` 同高（0.4），改成低 0.02。
  - `05_home_bay` 传送带 `Roller`：顶面原来和黄色箭头同高（0.63），改成 0.62。
  - Studio 里 6 座连桥、步道、18 个商店压边、24 根滚轮已就地改好（没整场重建）；B05 / B07 已同步，字节一致。Studio 里没有 B02 / B08 模块，只改了本地文件。
- **12-03 [美术] 组装舱外观调整**（用户）：
  - 去掉舱外 −Z 侧的 WORKSHOP 控制台（`Console`，没有逻辑引用；工坊交互提示挂在 `Turntable` 上，不受影响）。
  - 「LOAD PARTS 0 / 4」信息屏（`ScreenFrame` / `InfoScreen` / `ScreenPost`）从屋顶边梁 y 23 挪到原控制台位置：舱本地 (−4.5, 0, −11.8)，屏心 y 4.6，两根立柱落地，仍朝 −X。`AssemblyBay.setStatus` 按名字找 `InfoScreen`，不用改。
  - B05 已同步并重建 6 个家园组装舱，字节一致。
  - 传送带抬高到组装舱 / 发射台高度的改动做了又按用户要求还原，现状和之前一样。
  - **再改（用户：挂到门上方，形状 / 表现重做）**：信息屏改成门上方的悬挂招牌，盖住门楣和顶梁正面（舱本地 x −8.95，屏心 y 20，底 18.4 在门框顶之上，不挡出舱火箭）；屏面朝下倾 12°；框 7.4 × 3.4，屏 6.9 × 3.0；两个 `SignBracket` 挂件接顶梁。上下两条霓虹灯条 `SignGlow` 放在 `StatusLights` 里，跟状态灯一起变色、组装时一起脉冲。邻居 LITE 版删掉这些件。立柱 `ScreenPost` 不再生成。
- **12-03 [美术] 用户反馈四项**：
  - **Z-fighting（部件区）**：`PartPad.buildDoor` 暗门深 7.2 → 6.4（排距 6.5，前后排的门原来在同一高度重叠 0.7）、整体抬到 0.06–0.12（`riseFrame` 里 0.07 / 0.005 同步改成 0.09 / 0.02）；`06_home_roll` 部件区地面 `Zone` 0.04 → 0.06 厚，`ZoneEdge` 顶 0.10。
  - **商店过亮**：原因是三块大面积霓虹圆盘（蛋台 `HoloRing`、礼包台 `PlinthRim`、回收站 `Rim`）顶面整片发光，加上 Bloom（I 0.6 / Size 32 / Threshold 1.35）和曝光 +0.25，离近了占满屏就曝白；`PulseFX` 呼吸到透明度 0 时最亮，所以「有时候」曝。改法：`HoloCap` / `PlinthCap` 盖住圆盘中间只留一圈边；霓虹色换暗一档（`NEON_GREEN / NEON_GOLD / NEON_CYAN / ARCH_GLOW`），基础透明度 0.2、呼吸 0.2–0.45；拱门霓虹透明 0.25；店铺 PointLight 12 / 1 → 8 / 0.5。没动全局 Bloom。
  - **LOAD PARTS 招牌**：去掉上下霓虹灯条 `SignGlow`。
  - **点击升级**：`RollBoard` 价格胶囊前加透明命中件 `LuckButton` / `RollsButton`（ClickDetector，距离 40）；牌面去掉全息扫描线（用户）。`CatchArms.updateBoard` 重做成和 Roll 牌同一套：青色霓虹边框呼吸、深蓝面板、标题 CATCHER、一行（等级徽章 / 名字 / CATCH +x → +y / 等级圆点）、右侧绿色价格胶囊（满级灰 MAX）；`UpgradeButton` 变成盖在胶囊上的透明命中件 + ClickDetector（满级距离 0）；`boardLines` 去掉价格行。服务器接 MouseClick、去掉 F / E Prompt 交给逻辑会话。
  - B05 / B06 / B07 已重建；PartPad / RollBoard / CatchArms / B05 / B06 / B07 字节一致。
- **12-03 [美术] 三块展示牌统一**（用户：面板、按钮、交互保持一致，简洁明了）：
  - 统一规格：深蓝面板 `0E2A4A`、青色霓虹边框 `4FD8FF`（透明 0.3，`PulseFX` 呼吸 0.25 / 0.45 / 2）、居中浅青标题（`9FF3FF`，FredokaOne + 深色描边）、圆角行底 `14385E` / 描边 `2C6FA0`、PixelsPerStud 70、无扫描线。能买的牌只有一种按钮：绿色价格胶囊（满级灰 MAX），胶囊前一块透明命中件 + ClickDetector（距离 40），鼠标点价格就买，没有 E / F 提示。
  - `OddsBoard`（CHANCES）改成同款：标题 CHANCES；一块圆角行底里五档（色点 + 档名 + 进度条 + 百分比，LEGEND 彩虹）；底行三叶草图标 + `LUCK 1.25x`（原来是标题旁的「TOTAL LUCK」）。纯公示牌，没有按钮。节点名 Root / Luck / Row1–5 / Bar.Fill / Pct 不变，五行挪进 `Root.List`，`OB.set` 改成递归查找；WorkshopView 只调 `OB.set`，不受影响。
  - Studio 重启后存的是中间版：已把 CatchArms 牌面块、RollBoard 去扫描线重新同步，B06 重建、Home_0 的 FrameBoard 用新版 `updateBoard` 刷过。CatchArms / RollBoard / OddsBoard 字节一致。
