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


## 18. [逻辑] M2 阶段 A：Economy、5 档 + 六星直飞 + 掠过门、结算、存档 v2（11-30，待用户验收）

分支 `feat/m2-logic`。Studio 已同步、和本地逐字节一致（按 LF 比较长度 + 哈希）；用户 11-30 验收阶段 A，已提交、Studio 已保存。支架分成基数 = 掠过门 + 绕圈门 + 星尘，`maxDest` = 1–6（0 = 没飞过），两处都已获用户确认。

**PR #6 审查修复**：`HomeSession` 收到某道门的 BOOST 时，先把它前面还没有结果的门按顺序判 MISS（掠过门间隔比 tick 的 MISS 超时短，否则连击 / 狂热会乱序）；`FirstFlight.server` 的 NPC 收入走 `Rules.gateCoins` + `Rules.settle`；`HarborView` 标签只数绕圈门；`RouteShow.SHOWN` 限定交给 FlightShow 的星（F2 后去掉）；`rocketModels` 满圈上限分月球 / 外层星。

| 对象 | 改动 |
|---|---|
| `OrbitShared.logic.Economy`（新） | M2 全部数值，和 `tools/economy/m2_economy.py` 顶部常量一一对应 |
| `OrbitShared.logic.Rules` | `performance` 5 档 + 六星直飞 + 门序列；`gateCoins`、`shardCoins`、`settle` |
| `OrbitShared.logic.Workshop` | 读 Economy；档位 1–5；支架升级到 L6；去掉 v1 存档迁移；测试配装按星球（`moon` … `neptune`），测试金币 1,000 / 10,000 / 100,000 |
| `ServerScriptService.HomeSession` | 掠过门走 `gate()`；结算用 `Rules.settle`（`multipliers()` 是 T7–T9 的接口）；`maxDest`、首次到达、火箭型号、`seenLevel2` / `level2Teaser`；`receipt` 改为一张表；`workshop` 快照第 8 个参数是 `maxDest` |
| `ServerScriptService.Profiles` | 存档键 v2，新字段 `version` / `maxDest` / `index` |
| `ServerScriptService.FirstFlight` | NPC 回收奖金读 `Economy.BRACKET` |
| `StarterPlayerScripts.RouteShow`（新） | 门序列 → 现有 `FlightShow` 的过渡适配（见 SESSION_NOTES 11-30） |
| `StarterPlayerScripts.FirstFlight` / `WorkshopView` / `HarborView` | 掠过门提示和结算单、5 档部件、Economy 价格 / 名字传给 `PartPad.setState`、测试面板 6 颗星 + L1–L6、「下一站」进度 |

- 测试：Edit 里跑 `studio/tests` 的四个文件（克隆 `OrbitShared` 到 ServerStorage 再 require，测完删除）；T10 对照见 SESSION_NOTES。
- Play 驱动方法：Client 里 `task.spawn` 一个脚本，直接 `FireServer("work" / "charge" / "release" / "boost" / "shard" / "catch")`，`OnClientEvent` 的结果写进 `workspace` 属性再读（角色用 `PivotTo` 移到组装舱 / 发射台旁）。

## 19. [逻辑] M2 阶段 B：Roll 幸运 / 点位、支架 L6、出售（11-30，待用户验收）

分支 `feat/m2-logic`。Studio 已同步、和本地逐字节一致，已提交并保存（11-30）。

| 对象 | 改动 |
|---|---|
| `OrbitShared.logic.Workshop` | `offers` / `sold` 改数组（每座台一项）；`context(data, extra)` → `{luck, pads, odds}`；`odds(luck)`；Roll 逐台抽取 + 按部位保底；`buy(slot, k)`；`upgradeLuck` / `upgradeRolls`；`sell` / `sellDuplicates`、`sellable`、`duplicates`、`sellPrice`；测试 `testLuck` / `testRolls` |
| `ServerScriptService.HomeSession` | `rollExtra`（Robux / 药水 / 机器人等的钩子）、快照带 context、买台按 `PartPad_<i>_<k>` 判距离（没有就用 Roll 按钮）、出售站 = `ShopSlots.Shop_1`（`ShopPrompt` 或 `Body`）、`padsUnlocked` 事件 |
| `StarterPlayerScripts.WorkshopView` | 每座台一个购买 Prompt、Roll 面板（概率、多台、诱惑、升级两行）、回收站面板、概率牌改写、测试面板幸运 / 点位 |
| `StarterPlayerScripts.HarborView` | 邻居部件台按数组显示 |
| `StarterPlayerScripts.FirstFlight` | 转发第 8 个快照参数和 `padsUnlocked` |

- `RollReveal` 只收第 1 排，且档位先压到 3（`PILLAR_H` 缺 4–5，见 SESSION_NOTES）。
- Play 时 Roll 面板只在「领取」结算单之后才会自动打开（`idle()` 需要 bay / pad / confirm 阶段）；驱动脚本直接发远程事件时要先按空格领取。

## 20. [逻辑] 点火判定窗口放宽（11-30，待用户验收）

Studio 已同步、和本地逐字节一致，未保存、未提交。

| 对象 | 改动 |
|---|---|
| `OrbitShared.logic.Rules` | `ignition`：完美 `.75–.95`（原 `.78–.92`），超级 `.78–.93`（原 `.82–.88`），良好 `.60–.97` 不变 |
| `StarterPlayerScripts.IgnitionGauge` | `super` / `perfect` 判断同上；`Zone` 初始和第 0 段 `0.75 / 0.2`，第 2 段 `0.78 / 0.15`；光晕第 0 段宽 0.36、第 2 段中心 0.855 宽 0.3；`Good` 条 0.6 / 0.37 不变 |
| `studio/tests/FlightRules.lua` | 新增两段的边界用例 |

## 21. [逻辑] M2 阶段 C（一）：坠毁保底、月球蛋 200、T7 维修机器人、首航引导蛋台（11-30，待用户验收）

Studio 已同步、和本地逐字节一致，未保存、未提交。

| 对象 | 改动 |
|---|---|
| `OrbitShared.logic.Economy` | 月球蛋 200、unlock 0；`HATCH_COUNTS`、`ROBOT_CAP`；删 `CRASH_MULT` |
| `OrbitShared.logic.Rules` | `gateFloor(plan, lap)`；`settle` 坠毁只给保底（`floor = true`、`bonus = 0`） |
| `OrbitShared.logic.Robots`（新） | `apply`（hatch / equip / unequip / skipEgg）、`info`、`slots`、`active`、`bonus`、`repairer`、`view`、`OPS` |
| `OrbitShared.logic.Workshop` | `landed`：首航后 guide `launch` → `egg` |
| `ServerScriptService.Profiles` | 打开存档时 `Robots.initialize` |
| `ServerScriptService.HomeSession` | 蛋台 `Shop_2`；机器人指令、快照第 9 个参数、玩家属性 `Robots`；机器人加成进结算和总幸运；门的 `floor`；结算单 `floor` / `repair` |
| `StarterPlayerScripts.FirstFlight` | 转发第 9 个参数；坠毁结算单；`CrashShow.play(area, rocket, {robot, rebuild})` |
| `StarterPlayerScripts.WorkshopView` | 蛋台 Prompt、开蛋页 / 机器人页（`egg` / `robots`）、「机器人」按钮、`egg` 引导箭头 |
| `StarterPlayerScripts.RobotFollow`（新 LocalScript） | 按玩家属性 `Robots` 给所有玩家生成跟随模型（占位方块，或 `RobotKit.build(id)`） |

- 给美术的接口：`CrashShow.play` 的 `opts.robot`（机器人 ID）/ `opts.rebuild`（没机器人时回组装舱重组）；`RobotKit.build(id)` 返回 Model（跟随脚本会把零件设为 Anchored、不碰撞）；蛋台 `Shop_2` 的 `ShopPrompt` 挂点；开蛋演出接在 `WorkshopView:update` 的 `hatch` 分支。

## 22. [逻辑] M2 阶段 C（二）：T8 图鉴（11-30，待用户验收）

Studio 已同步、和本地逐字节一致，未保存、未提交。

| 对象 | 改动 |
|---|---|
| `OrbitShared.logic.Index`（新） | `TABS`、`entries`、`initialize`、`count`、`reached`、`bonus`、`view`、`rocketModels`、`apply`（claimIndex）、`OPS`、`EVENT` / `LIMITED` |
| `ServerScriptService.Profiles` | 打开存档时 `Index.initialize` |
| `ServerScriptService.HomeSession` | 图鉴金币进结算倍率、幸运进总幸运；`claimIndex` 指令；快照第 10 个参数 `Index.view`；型号判定改用 `Index.rocketModels` |
| `StarterPlayerScripts.IndexView`（新 ModuleScript） | 图鉴面板（左栏三类 + 角标、机器人三页签、卡片网格、四节点进度条） |
| `StarterPlayerScripts.WorkshopView` | 「图鉴」按钮、转发 `Index.view`、`claimIndex` 提示 |
| `StarterPlayerScripts.FirstFlight` | 转发第 10 个参数 |

- 卡片的 ViewportFrame 模型 / 剪影留给美术视觉稿；数据接口：`IndexView:card(tab, id)` 返回标题、说明、底色、状态（lit / dark / locked）。

## 23. [逻辑] M2 阶段 D：T11 星鲲巡游、T9 Robux、T12 关卡 2 预告、T13 提示箭头（12-01，待用户验收）

Studio 已同步、12 个脚本和本地逐字节一致，未保存、未提交。

| 对象 | 改动 |
|---|---|
| `OrbitShared.logic.Kun`（新） | `orbs(seed)`（每颗星 8 颗、15 s 内出现、各亮 5 s）、`open`、`coins` / `roll`、`haul` / `add`、`grant`（金币、药水时长叠加、10 鳞换鲲宝） |
| `OrbitShared.logic.Economy` | `KUN` 加 `duration / perBody / orbLife / personalFrom / personalBy`；`HINTS`；`PASS_ORDER / NAMES / TEXT / ROBUX`、`LIMITED_ROBOT`（限定机器人加成取木星传说 0.40 / 0.50，**待定**）、`COIN_PACK_NAMES / ROBUX`（价格占位） |
| `OrbitShared.logic.Robots` | `info` 认 `kun`（event）和 `limited_1–3`（limited），多一个 `kind` 字段；`robux(data, id)`（可直购的价格）；`give(data, id, passes)` |
| `OrbitShared.logic.Workshop` | `w.hints`；`dismissHint` 指令；升级支架 / 幸运 / 点位时记已用；`Workshop.hint(data)` |
| `ServerScriptService.KunEvent`（新） | 全服每 4 分钟调度（提前 20 s `kunWarn`）、新玩家 8–10 分钟保底个人版、`claim` 判定（先到先得）、结束公告 |
| `ServerScriptService.Monetization`（新） | 通行证缓存 / 购买后刷新、`ProcessReceipt`（`purchases[receiptId]` 幂等、写盘成功才 Granted）、客户端请求 `robux(action, arg)`；ID 为 0 时 Studio 直接模拟成功（通行证再点一次取消），线上提示「商业化阶段开放」 |
| `ServerScriptService.HomeSession` | `passes()` 改走 Monetization；快照第 11 个参数 = 通行证；`testEvent`、`dismissHint`；飞行中记星鲲收获、结算一起写盘、结算单 `kun`；首次海王星最后一道门后发 `level2Teaser`；对外接口 `grant / kunClaim / flying / data / refresh` |
| `ServerScriptService.FirstFlight` | 启动 KunEvent / Monetization；远程事件 `kunClaim`、`robux` 分流 |
| `StarterPlayerScripts.KunShow`（新 ModuleScript） | 横幅倒计时、巨鲲占位（一串发光球）、光球（只显示玩家正在绕的那颗星）、点击抢夺、奖励提示、结束公告 |
| `StarterPlayerScripts.FirstFlight` | 接 KunShow；结算单「星鲲光球」行；Robux 请求；关卡 2 预告占位（紫色光环 + 提示） |
| `StarterPlayerScripts.WorkshopView` | 礼包台 `Shop_3` Prompt + Robux 页；Roll 面板、机器人页的通行证行；Roll 价格卡「获取金币」；提示箭头 + 可点掉的提示条；测试面板「星鲲巡游」「Robux 测试购买」 |
| `StarterPlayerScripts.IndexView` | 未拥有的常规机器人（已解锁蛋）和限定机器人卡片可点击购买 |

- 给美术的接口：巨鲲 / 光球替换 `KunShow`（光球位置 `KunShow:orbPosition(orb, kind)`，事件流见模块头注释）；关卡 2 预告替换 `FirstFlight.client` 的 `teaser()`；礼包台 `Shop_3` 的 `ShopPrompt` 挂点；Robux 页 / 提示条的视觉稿。

## 20. [逻辑] A-F1 UI 精修（12-01，验收通过，Studio 未保存）

- 新模块 `StarterPlayerScripts.Pages`：WorkshopView 把辅助函数传进去（`require(Pages)(helpers)`），各页版式都在这里：roll / sell / egg / hatch（U6 全屏结果）/ robots / shop（金币包、通行证两个页签）/ bay / upgrade / receipt（U16，FirstFlight 调 `work.pages.receipt`）/ unlock（U19）。
- WorkshopView：`PAGE` / `PAGE_SIZE`（宽、高比例、最大高度 px）决定面板；全屏面板从 `PANEL_TOP = 152` 开始，避开金币计数器和 Buff 行；`View:dots()` 画入口栏红点，`View:unlock(key)` 播星球解锁横幅。
- 美术接口：`PartPad.setRows(rollArea, n, animate)`（进家园 / 邻居不播动画，padsUnlocked 播 F3）、`OddsBoard.set(sign, odds, luck)`、`PartPad.setState` 的 `st.need`（买不起时红卡 + NEED · GET COINS），都在函数存在时才调用。
- `Robots.apply` 新增 `equipBest`；`Text` 新增 `CARD_KIND`、`PASS_NAME`（`UIStyle.R.card` 的稀有度键是中文，只做颜色键）。
- Edit 预览：`ServerStorage._PreviewHarness`（StringValue，Archivable = false，Studio 重开会丢）用假数据把面板搭进 `StarterGui._LogicPreview`，克隆 OrbitShared 到 `_PreviewShared` 避开模块缓存；截完删预览、恢复美术的 `_UIPreviewEN`。截图在 `art/ui/review/`。

## [逻辑] 星间转场 Economy.HOPS（12-02）

- `plan.laps` 里相邻两道掠过门之间有一段空档：`laps[k+1].start - laps[k].finish = E.HOPS[k] / plan.speed`（k = 途经星序号，月球 = 1）。最后一道掠过门 → 第一道绕圈门之间仍是 `PLANETS[dest].transfer / speed`。
- FlightShow 按门时刻排航线时，这段空档演成星间飞行（美术 F2）。经济影响见 SESSION_NOTES 12-02。

### [逻辑] F12 支架升级特效接线（12-02）
- `studio/client/WorkshopView.lua`：`local CatchUpgrade=shared:FindFirstChild("CatchUpgrade") and require(shared.CatchUpgrade)`；`upgrade` 和 `testLevel` 两个分支调 `CatchUpgrade.play(self.area, w.level)`（不阻塞，模块自己等 CatchArms.Level 对上再播）。NPC 家园不调。

### [逻辑] 卡片 3D 模型 ModelView（12-02）
- `studio/client/ModelView.lua` → `StarterPlayerScripts.ModelView`：`new(parent, kind, id, opts)` → ViewportFrame 或 nil；`opts.dark` 黑剪影、`opts.spin = false` 定格 3/4 侧面。脸朝 −Z 的模型从 −Z 侧看。
- Pages：`card{model = {"robot", id}}`；`model(parent, kind, id, fallbackIcon, size, pos, anchor, opts)` 本地助手。IndexView：机器人卡和蛋列。部件卡、火箭 / 星球卡仍是图标。

### [逻辑] F5 开蛋演出接线（12-02）
- `WorkshopView:update` 的 `hatch`：`EggShow.play({stand, egg, robots})` 在 task.spawn 里跑，期间 `self.animating = true`（页面不能开），演完 `Pages.hatch`。`stand` 从 `self.eggPart` 往上找到 `home.ShopSlots` 的直接子模型。
- F6 依赖 RobotFollow 的命名 `Robot_<玩家名>_<序号>` 和 RobotKit 设的 `RobotId` 属性，别改。

### [逻辑] 星鲲 KunKit 接入占位巡游（12-02）
- `studio/client/KunHud.lua`：`along(u)`（路线参数，越界沿切线延伸）、`kunSample(head, s)`；`ev.kun` 有值时用 `KK.pose`，否则旧的发光球。

### [逻辑] 巡游光球 PickupKit（12-03）
- `KunHud`：`ev.parts[id]` 现在可能是 Model（PickupKit）或 Part（兜底霓虹球）；`ev.at[id]` 存光球位置给 `PK.animate`。点击用 `GetPivot().Position`。

### [逻辑] 玩家属性 MaxDest（12-03）
`HomeSession` 在加载存档（join）和每次落地结算成功后写 `player:SetAttribute("MaxDest", data.maxDest)`：到达过的最远星，Economy.PLANETS 序号（1 月球 … 3 木星 … 6 海王星，0 = 没飞过）。给美术的远星隐藏 / 「发现」表现读（`GetAttributeChangedSignal("MaxDest")`），`>= 3` = 到过木星。和 workshop 快照第 7 个参数 maxDest 同一个值。

### [逻辑] 星系拉开 v2 方案 C（12-03）
`Economy.HOPS = {2.02, 4.83, 5.03, 7.91, 6.70}`（相邻星距离 ÷ 400，不封顶）；海王星 `lap = 9.0`（单趟 ≤ 40 s，最长 39.9）。到目的地的 transfer 不变。和 `m2_economy.py` 一一对应，T10 校验和 12,167.266（465 种入轨组合）。

## [逻辑] 升级牌点击购买（12-03）

- 美术命中件：`RollArea.RollBoard.LuckButton` / `RollsButton`、`LaunchArea.FrameBoard.UpgradeButton`，各带 ClickDetector（40 格）。升级牌上不再有 ProximityPrompt。
- 客户端 `WorkshopView:boardBuy(op)`（op = upgrade / upgradeLuck / upgradeRolls）：买得起直接发命令；买不起提示 NEED x 并打开 roll / upgrade 页；Rolls 满级且没买通行证时打开 extraPad 购买。
- 服务器 `HomeSession`：`near(player, part, radius)`；upgradeLuck / upgradeRolls 距 RollBoard.Board ≤ 44、upgrade 距 UpgradeButton ≤ 44 即可（另保留原来的 26 格判定）。`snapshot` 里 `clickers(data)` 设 Roll 牌两个 ClickDetector 的 MaxActivationDistance（满级 0）。

## [逻辑] 接 F8 / F9 / F11 演出（12-04）

- HUD 金币框 `FirstFlightHUD.Coins`：属性 `HudCoinCounter = true`（美术演出和 BuffHud 用它定位）；属性 `CoinHold = true` 时计数器不刷新，清掉后刷新到当前金币。WorkshopView 拿到它是 `self.balance`。
- `WorkshopView:holdCoins(on)`、`WorkshopView:sellShow(prev, w, op)`：sell / sellDuplicates 发命令时 hold，SellShow.play 返回或出错后放开。
- `IndexView:glow(states)`（IndexShow.ready / stop）、`IndexView:claimed()`（WorkshopView 收到 claimIndex 时调，返回 false 表示没放演出，由调用方放音效）。
- 服务器：`HomeSession.snapshot` 写玩家属性 `LuckPotionUntil`（存档 luckPotionUntil，os.time 秒）。FirstFlight.server 不再把验收台挪进 ServerStorage。

## [逻辑] 面板分栏、手机适配、出售滑走、支架 / 太阳翼（12-04，L1–L4）

- `Pages.split(body, portrait, {tabs, tabs2})` → `{left, list, right, detail, foot}`：HATCH / ROBOTS / RECYCLE / INDEX 共用；`Pages.SPLIT_SIZE = {0.82, 0.8}`。选中项存在 view 上（`sellKey`、`robotPick` 等），默认第一项。
- `Pages.place(panel, gui, {top, width, share, maxH, x})`：整页面板定位。屏幕在 top 下放不下 `PANEL_MIN_H = 380` 时移到顶部 8 px、按 380 高排版，面板里的 UIScale `PhoneScale` 缩小；`Pages.uiScale(inst)` 取祖先的缩放，按 AbsoluteSize 算 offset 的代码要除以它。WorkshopView 非整页模式把 PhoneScale 复位为 1。
- `WorkshopView:controls()`：面板或图鉴打开时 Status 隐藏、`UserInputService.ModalEnabled = true`（藏触屏控件）。
- 点击区：按钮回调一律用 `tap(b, fn)`（Pages 里 `P.tap`）而不是直接 `Activated:Connect`，触屏时自动加 `TouchPad` 补到 44 px。整页面板底色 `Pages.PANEL_ALPHA`（0.02）。
- `ModelView.new(parent, kind, id, {zoom})`：zoom 推近（默认 1，开蛋页大蛋 1.25）。音效：`padsUnlocked` → `padRise`，grant → `robuxOk`。
- L3：`WorkshopView:slide(out)`、`offscreen()`；`holdCoins(false)` 时滑回；`slidOut` 期间 `command()` 直接返回、`panel.Interactable = false`。
- L4：FirstFlight.client 记 `lateCatch`（caught 在 landing 阶段才到），非坠毁时补 `catchShow:touchdown()`，cleanup 前等 0.35 s（early 0.65 s）。
- `WorkshopView:fitArms(level)`：testLevel / upgrade 后等 Level 对上的 CatchArms 复制过来再 `Arms.setPose(arms, Catch.fitClose(arms, rocket))`。重建台上火箭时，`maxDest > 0` 且有太阳翼就 `RK.setWings(rocket, true)`；HarborView 邻居火箭同样处理。

## [逻辑] 坠毁维修多机器人（12-04）

- `Robots.repairer(data, passes)` → 装备中机器人 id 列表（稀有度降序，[1] = 主修），无机器人 `{}`。receipt `repair` = 这个列表。
- 客户端 `crash.play(area, rocket, { robots = list, robot = list[1], rebuild = #list == 0 })`，美术 F6 读 `robots`（最多 5 只）。
- 结算单坠毁：每只机器人一行（`T.robot(id)`、`T.REPAIR_ROW`），提示 `T.REPAIR_NOTE`；金币算法不变。

## [逻辑] 二级预告时序 A5 + 触屏切换 TouchPad（12-04）

- `Rules.teaser(plan)`（`Economy.L2_TEASER = 6`）：`plan.teaser = {body, start, finish}`，start = 最后一道门，`landStart` / `duration` +6。只在 HomeSession 起飞时对「目的地海王星且存档 `seenLevel2` 未置」的计划调用；结算时有 `plan.teaser` 就置 `seenLevel2`（接住 / 坠毁 / 中途退出都结算）。不再发 `level2Teaser` 事件，T12 占位已删：演出（美术 Level2Teaser / FlightShow / FlightCamera）直接读 `plan.teaser`。预告期间 FirstFlight 清空状态行（字幕在屏幕约 74 % 高）。
- 演出侧（美术）：FlightShow 返航起点用 `plan.teaser and plan.teaser.finish or lastEnd`，预告 6 s 内火箭继续绕海王星，镜头交 Level2Teaser。
- `tap(b, fn)`：非触屏开局时挂 `UserInputService.LastInputTypeChanged`（→ Touch）和 `TouchEnabled` 属性变化，首次变触屏就补 TouchPad（Studio 设备模拟器只发 TouchEnabled 变化，不发 LastInputTypeChanged）；按钮 Destroying 时断开。

## [逻辑] 星鲲巡游 KunShow 接线（12-04，A4）

- `KunHud` 每个事件一份 `ev.show = KunShow.new(seed, { personal })`（kunWarn 建；中途进服的在 kunStart 建），RenderStepped 里 `now < startAt` 调 `warn(now − startAt)`，否则 `run(now − startAt)`；kunEnd 时 `Show:clear` 里 `cleanup`。演出报错只 warn 一次并 cleanup（`ev.showFailed`）。
- `kunWarn(id, startAt, personal, seed)`：seed 是 12-04 新加的第 4 个参数，FirstFlight 转发 `kun:event(kind, a, b, c, d)`。
- `kunTaken`：`show:take(orbId, userId == 自己, 光球位置, ctx.flight().rocket 或光球位置)`；`ctx.flight()` 返回值多了 `rocket`。
- 光球仍由 `Kun.orbs(seed)` 分配，和巨鲲路线无关；KunShow 只管巨鲲、天空、漩涡、鳞光雪、星球光壳。临时件：`workspace._KunShowFX`、Lighting 下 `_KunCC` / `_KunBloom`（KunHud 自己的光球在 `workspace._KunShow`）。


### [逻辑] L7 修复：星鲲首场 9 分钟 + 别人家升级牌不响应（12-04）

- `KunEvent.step`：`nextGlobal = nextGlobal or t + K.first`，第一场在开服 9 分钟，之后每 `K.every`。个人版（`personalFrom` 8 分钟 / `personalBy` 10 分钟）不变。
- `WorkshopView.new`：绑定自家升级牌后，对 `self.home.Parent`（Homes）下所有不属于自家的 ClickDetector 本地设 `MaxActivationDistance = 0`，监听属性变化压回 0，`DescendantAdded` 处理流式加载进来的。

### [逻辑] Roll Upgrades / CATCHER 简化页（12-04，用户）

- `Pages.lua`：新的共用小件 `tile(parent, spec)`（顶部图标或 LV 徽章、名字、`arrow(a, b)` 富文本数值、可选等级圆点 / 备注行、底部 `buyBlock`）。`buyBlock` 处理三种情况：买得起（橙色价格）、买不起（灰价格 + 红字 `NEED x MORE COINS` + GET COINS）、固定按钮（MAX / 额外点位通行证）。`P.roll` 是两张并排的卡，`P.upgrade` 是一张卡；旧的 `upgradeCard` 和概率条、部件卡都删了，`priceButtons` 还在（其他页在用）。
- `WorkshopView.lua`：`PAGE_SIZE.roll = {.42, .56, 390}`，`PAGE_SIZE.upgrade = {.26, .56, 390}`；两页的副标题改短。打开逻辑没变：点场景升级牌，买不起才开对应页。
- 图标：幸运 / 点位用 `R.ICONS.clover` / `dice`，和场景 RollBoard 上 LuckButton / RollsButton 的 Icon 是同一个资源；CATCHER 用和 FrameBoard 一样的 LV 徽章（深蓝底 0B2038、灰描边）。
