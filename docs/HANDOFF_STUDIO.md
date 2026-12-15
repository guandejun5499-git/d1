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

## [逻辑] 升级牌点击购买（12-03）

- 美术命中件：`RollArea.RollBoard.LuckButton` / `RollsButton`、`LaunchArea.FrameBoard.UpgradeButton`，各带 ClickDetector（40 格）。升级牌上不再有 ProximityPrompt。
- 客户端 `WorkshopView:boardBuy(op)`（op = upgrade / upgradeLuck / upgradeRolls）：买得起直接发命令；买不起提示 NEED x 并打开 roll / upgrade 页；Rolls 满级且没买通行证时打开 extraPad 购买。
- 服务器 `HomeSession`：`near(player, part, radius)`；upgradeLuck / upgradeRolls 距 RollBoard.Board ≤ 44、upgrade 距 UpgradeButton ≤ 44 即可（另保留原来的 26 格判定）。`snapshot` 里 `clickers(data)` 设 Roll 牌两个 ClickDetector 的 MaxActivationDistance（满级 0）。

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
- **12-03 [美术] 店名精简**（用户）：家园三个店招改成 `SELL`（回收站）/ `SHOP`（原 R$ GIFT 礼包台）/ `ROBOT EGGS`，第二行描述（蛋价 200、4 PASSES）去掉，招牌变单行。`07_home_misc` 的 KINDS 表；B07 已同步重建，字节一致。`ShopKind` 属性（eggs / gift / sell）不变。
- **12-03 [美术] 展示牌放大字号、去掉背后 Frame 板**（用户：游玩时字太小；Catcher 边框和 Roll 牌一样且更窄；三块牌后面的 Frame 板删掉）：
  - 三块牌都不再有 Frame 零件（RollBoard / OddsBoard 背后的青色霓虹板、B04 Catcher 的 5.6 × 3.0 厚板）。边框统一用 `RollBoard.border(root)`：牌面内一圈 4 px 青色圆角细线。`PulseFX` 呼吸随 Frame 一起去掉。
  - **ROLL UPGRADES**：牌高 2.6 → 3.0；每行只剩图标、标题（LUCK / PADS）、数值两行大字和价格胶囊（行内 66–97%），等级圆点去掉。命中件位置改成按 `RB.ROW_Y` / `RB.ROW_H` 算（`RB.HIT_X` ≈ −2.01，`HIT_Y` ≈ 0.35 / −0.88），尺寸 2.2 × 0.9。
  - **CHANCES**：牌高 3.0 → 3.4；进度条去掉，每档一行只剩色点、档名和百分比，字大约放大到 1.5 倍。`OB.set` 在没有 Bar 时跳过。
  - **CATCHER**：面板 5.1 × 2.5 → `CA.PANEL` 6.0 × 2.6（`updateBoard` 每次设一次，B04 也用它建）；名字去掉「CATCHER」后缀（BASIC / HYDRAULIC …），数值只写接取加成「+10 → +25」，分成百分比和等级圆点不再写在牌上；胶囊 `A.PILL` 改为面板 66.9–94.2% × 39.4–78.6%。旧场景里的 Frame 由 `updateBoard` 顺手删掉。
  - B06 已重建；Home_0 的 FrameBoard 已用新版 `updateBoard` 刷过（B04 没重建，邻居的 FrameBoard 在 LITE 版本来就不建）。CatchArms / RollBoard / OddsBoard / B04 字节一致。
- **12-03 [美术] F8 出售 / F9 图鉴领取 / F11 幸运药水演出**（用户通过方案：出售特效简洁不夸张、出售页面偏到一侧（逻辑做）；药水计时图标放在左侧金币计数器下方，以后其他增益也竖着排在这里）。方案见 `docs/M2_F8F9F11_演出方案.md`。三个演出都是客户端模块，只放表现、不改数据，和 EggShow 一样 `prepare(opts) → S` / `S:at(t)` / `S:finish()` / `play(opts)`（`play` 自己跑 RenderStepped，返回时已结束）；Edit 里逐帧 `at(t)` 不会生成特效和声音。
  - **`OrbitShared.SellShow`（F8）**：`SellShow.play({ shop, items, coins, counter, all, from, gui })`。`shop` = 回收站模型（`ShopKind = "sell"`，里面有 `SellMouth` 附件）；`items` = `{ {color, count}, … }`（卖出的部件，按档位色，最多 10 颗光点）；`coins` = 到手金币；`counter` = HUD 金币计数器 GuiObject（没有就只放 3D 部分）；`all = true` 是「卖出所有重复件」（金币更多一些）；`from` 默认玩家角色位置。顺序：光点沿弧线飞进回收口 → 细绿环 + 闪光 + `buy` 音、侧面箭头标转 1/3 圈 → 5 / 8 / 11 枚金币从回收口弹到招牌上方 → 换成 2D 金币成串飞进计数器，计数器弹一下，旁边飘绿色「+N」。总长约 2.7 s。**金币数字由逻辑在演出结束后（或 `play` 返回后）自己改**。
  - **`OrbitShared.IndexShow`（F9）**：`IndexShow.ready(node) → stop()`：可领取节点金色光晕 + 旋转渐变环、每 1.2 s 跳一下，领取或关面板时调 `stop()`。`IndexShow.claim({ node, text, counter, luck, luckText, gui })`：节点放大到 1.35 倍 + 金环 + 6 颗星，节点右下角留绿色对勾 `_IndexCheck`；「+3%」金币徽章飞进 `counter`，计数器弹一下、飘「COIN +3%」；传了 `luck`（幸运值显示 GuiObject）时再飞一枚三叶草徽章到幸运值、彩虹光晕、飘「LUCK +0.1x」（100% 节点用）。总长 1.5 s（带幸运 1.8 s）。
  - **`OrbitShared.PotionFX` + `StarterPlayerScripts.PotionAura`（F11）**：逻辑只需在服务器给玩家写属性 **`LuckPotionUntil`**（`workspace:GetServerTimeNow()` 时间，续一瓶就往后加）。`PotionAura` 监听所有玩家：有效期内角色脚下绿色三叶草光环（别人也看得到），属性变大时放一次喝下爆点（环 + 闪光 + 14 片三叶草 + `unlock` 音）；本地玩家左侧金币计数器下方 8 px 出现竖排增益栏 `BuffHud`，第一格是药水计时（圆形药水图标 + 24 点进度环 + 「×1.5 m:ss」），最后 10 s 变橙闪烁，到 0 缩小淡出。以后其他增益用 `PF.slot(bar, opts)` 往同一栏加。
  - **HUD 金币计数器约定**：PlayerGui 里名字叫 `CoinCounter`，或带属性 `HudCoinCounter = true` 的 GuiObject；PotionAura 找不到时增益栏放在 (16, 140)。
  - **验收演示 `StarterPlayerScripts.FxReviewDemo`**：Workspace 属性 `FxReview = true` 时，键盘 8 / Shift+8（出售 / 全部出售）、9 / Shift+9（图鉴 25% / 100% 节点）、0（本地药水 30 s）；也接验收台按钮 `FxDemo_Sell` / `FxDemo_SellAll` / `FxDemo_Index` / `FxDemo_Index100` / `FxDemo_Potion`（ClickDetector）。只放本地表现，发布前随验收台一起删。
  - Edit 逐帧检查过：金币弹出高度原来会被 SELL 招牌（广告牌 y 10–12.8）挡住，弹出点抬到回收口上方 4.4–5.4；IndexShow 的星星原来直接挂在 ScreenGui 上（`R.icon` 要读父级 ZIndex 会报错），改挂到全屏透明层 `Stars` 下。SellShow / IndexShow / PotionFX / PotionAura / FxReviewDemo 字节一致。Studio 未保存。
- **12-03 [美术] 验收区整理**（用户批准 `docs/验收台整理方案.md`：招牌和立牌写中文；M8 搬到地面；M7 用传送点）。新建造脚本 `studio/world/20_review_area.lua`（Studio `ServerStorage.WorldBuild.B20_review_area`），建 `Workspace.OrbitWorld._ReviewArea`：
  - 步道 A（M1 → M6，x −8…0，z 248.5–265.5）、步道 B（M6 → M23，x −4…4，z 294.5–302.5）：宽 8，顶面 −0.02，两端各压进甲板 0.5，两侧黄色矮护栏。
  - 入口：家园 0 后沿连桥（`_PartsReview.Walkway`，本来就是 10 宽）桥头的门头招牌「验收区」（12 × 2.4，高 7.2）。
  - 10 块中文地面立牌（深蓝底 + 青色细边 + 白字，正反两面都有字）：部件 F3、M1 高档部件、M6 支架、M2·M3、M8 拾取物、P0 运行态资产、付费支架、维修无人机、M7 星鲲 · 传送；观景台上还有「返回验收区」「M7 星鲲」。
  - **M8 落地**：`19_m8_review` 改成直接建在 M2·M3 台东边，自带甲板 x 34.5–181、z 306–338（西端压进 M23 甲板 0.5、低 0.02），展品 x 51 / 76 / 101（3 倍）和 131 / 141 / 151 / 161（原大），离甲板 3 格悬浮，`Base` 属性同步改。
  - **M7 传送**：M8 甲板东端 (172, 0, 322) 发光传送圆台 `TeleportPad` → 星鲲西侧悬空观景台 `_M7ReviewB.ViewDeck`（中心 (−290, 80, 887)，40 × 40，护栏，跟着 M7B 一起 Persistent）；台上 `ReturnPad` 回到 (172, 3.5, 313)。服务器脚本 `_M7ReviewB._ReviewTeleport`（Touched + 2 s 防抖 + `RequestStreamAroundAsync`），发布前随验收台一起删。
  - 重叠检查：所有新件的包围盒除甲板外没有碰到任何东西。**Play 实走**（服务器里临时把 4 座被逻辑藏起来的台挪回）：出生点 → 入口 → 部件 F3 → M1 → 步道 A → M6 → 步道 B → M2·M3 → M8 → 传送到观景台 → 返回 → P0 → 付费支架 → 无人机，全部走通。
  - **还差逻辑**：`FirstFlight.server` 开局把 `_PartsReview / _P0Review / _PaidBrackets / _DroneReview` 挪进 ServerStorage 的那段要删（已请逻辑会话删），删之前 Play 里这 4 座台和入口连桥看不到。
  - 19 / 20 字节一致。Studio 未保存。
- **12-04 [美术] 访客 Sam 挪近发射台**（用户：紫色小人离发射台太远）：家园本地 (−17, −14) → (−10.5, −18.5)，离发射台约 12.9（Leo 12.4、Mia 13.4）。`13_visitors` 已同步并重建 6 个家园，字节一致。
- **12-04 [美术] F6 多机器人一起修**（用户新规则：装备几个机器人就有几个一起修，收益算法不变）：`CrashShow.play(area, rocket, opts)` 新接口（和逻辑会话商定）：
  - `opts.robots = { id1, id2, … }`：全部装备中的机器人，逻辑按稀有度高在前传；最多 5 只，多的忽略。CrashShow 里会按稀有度再稳定排序一次（同稀有度保持传入顺序）。兼容旧的 `opts.robot`（单个 id 或列表）；没有机器人时 `robots = {}`、`rebuild = true`，和原来一样。
  - 站位（相对玩家一侧、绕火箭）：主修位 = 稀有度最高，1.8 倍、正对玩家、火箭 0.55 高、离火箭 6.5，修理时绕转 60°，光束 0.35→2.6、火花每 0.07 s 5 颗；第 2 / 3 只 1.45 倍站左右 ±75°（0.35 / 0.8 高，离火箭 7.5 避开支架立柱）；第 4 / 5 只 1.3 倍站背后 ±150°（0.5 / 0.7 高）。副位原地小幅左右摆，光束 0.25→1.5、火花每 0.11 s 3 颗；传说（彩虹）规则不变。
  - 节奏：各只出发 / 开光束 / 庆祝 / 飞回错开 0.12 s（4–5 只时 0.08 s），光束上下扫的相位也错开；修理段仍是 2.9–4.5 s，整段最多比原来长 0.32 s。
  - 每只优先从本玩家同 ID 的跟随模型（`_RobotFollow`）位置飞出，同 ID 有多只就各取一只，结束换回。一只都建不出来时退回无人机。
  - Edit 里静态摆过 3 只站位检查（互不遮挡、不压支架）；CrashShow 字节一致。Studio 未保存。逻辑那边改 repair 列表和结算单。
- **12-04 [美术] A1 / L4 回收支架合不拢**（总控派单 A1 + 逻辑会话 L4）：
  - **几何**：`CatchShow.fitClose` 原来只从 0 往外找第一个不碰撞的角度，细火箭在 0 位就留一道缝（最多约 15°）。现在从张开（1）往里每 0.1 一步收，碰到火箭后二分 5 次，取刚好不碰的角度，最多收到 `C.MIN_POSE = −0.6`；张开就碰到（T4 太阳翼）返回 1。每次 1–14 ms。逐级量过 6 个支架等级 × 5 档火箭，L1/T1、L4、L5、L6 截图确认夹爪贴住火箭。
  - **时序**（逻辑查到）：晚按的完美 / 良好接住离落地不到 0.12 s 时，降落段里的合拢动画没播完；「接住」回包在落地帧之后才到时根本没开始。`C.touchdown` 现在对非 crash、非 early 结果检查 `Pose`，没到 `closeTo` 就在 0.12 s 内补合（`closeTo` 还没算就先算）。防重：同一结果只跑一次（`S.touched`）；先按 crash 跑、逻辑确认是晚到的接住后改 result 再调一次是允许的，第二次不再扬尘。逻辑侧 `FirstFlight.client` 记 `lateCatch` 补调 `touchdown`，并把收尾等待改为 early 0.65 s / 其他 0.35 s。
  - 服务器不写 `Pose`（逻辑确认）；升级支架后重建的 Arms 是默认 0，逻辑在 WorkshopView 收到升级快照时补一次 `fitClose`。
  - **未解决**：T4 太阳翼（翼展 16.8）在 L2–L5 支架上张开就碰到，夹爪只能停在张开位。待总控定：回收那一刻把太阳翼折起来（RocketKit / BuildLib solarWing）。
- **12-04 [美术] A2 Roll 区两块牌对称**：按钮底盘 Ø4.6 在家园本地 x 0.3–4.9；概率牌（CHANCES，x 6.5–12.1）`OB.build` 从 8.6 挪到 9.3，升级牌（ROLL UPGRADES，x −8.1…−1.3）`RBD.build` 从 −5.4 挪到 −4.7，两边空隙都是 1.6（原来 0.9 / 2.3）。邻居 LITE 版原来把概率牌整块删掉（`LITE_DROP.OddsSign`），只剩一边；现在保留，和升级牌一样只剩无字底板。B06 已重建，6 个家园逐个量过，字节一致。Studio 未保存。
- **12-04 [美术] T4 太阳翼回收折叠**（总控批准）：规则是回收时折起，点火离台时展开；坠毁修好、重建后在台上也折着；组装舱、台上待发射、图鉴 / 卡片保持展开；L1–L6 一律折。
  - **`RocketKit.setWings(rocket, folded, dur?)`**：folded 传 true / false 或 0–1，dur 秒，不传就是立刻。另有 `RocketKit.hasWings(rocket)` / `RocketKit.wingsFolded(rocket)`。
    - 折法：每个 `SolarWing` 的翼根（Shoulder / ShoulderTrim / Bolt / StatusSlit / Joint / JointRing）不动，其余件绕关节中心（肩座往外 `Size.X × 0.7`）沿机身向上折 84°，同时绕翼展方向转 72°。翼板原本前倾 18°，两者合起来正好平贴机身；留 6° 外倾，让开头锥的 RingNode。
    - 折叠程度存在 `SolarWing` 的属性 `Fold`，变换按肩座算，平移 / 缩放后照样能折。折、展来回一次的误差 < 0.0002。动画用 `WingToken` 属性，以最后一次调用为准。
  - **演出里已接**：
    - CatchShow：「接住」时有没折的翼就先折 0.2 s（`C.FOLD`），支架晚 `S.foldDelay` 再合；`computeClose` 按折起的形状量合拢角，晚接住的补合拢也先等翼折好。
    - CrashShow：修好后先折翼再 fitClose。
    - LaunchShow：`t ≥ lift0 + 0.12` 时展开（0.25 s）；`reset` 还原成起飞前的状态。
    - FlightShow：没有 catchShow 的演示路径，降落 u ≥ 0.8 时折。
  - **T4 折起后合拢角**：L1 −0.22、L2 −0.04、L3 0.16、L4 0.08、L5 0.22、L6 0.24（原来 L2–L5 撑在 1）。和火箭本体零穿插；L1 / L4 / L6 截图确认。
  - **逻辑要接**：客户端重建、刷新一枚停在台上（飞过）的火箭时，先 `setWings(rocket, true)` 再 fitClose，邻居家园同样；组装完成的 PadRocket 保持展开（这时 T4 在 L2–L5 的 fitClose = 1，支架张开，作展示态）。
  - CatchShow / RocketKit / LaunchShow / CrashShow / FlightShow 已同步，字节一致。Studio 未保存。
- **12-04 [美术] fitClose 只量实体件**（逻辑实飞量到同一枚火箭在空中 −0.231、台上 −0.5）：原因是落地那一刻点着的反推尾焰（`Flame`）和 `FlightFX` 喷口光球也算进了碰撞，把夹爪撑开约 0.27。现在只量 `Transparency < 0.95`、非 ForceField、不在 Flame / FlightFX 里的件。重测 6 级 × 5 档（T4 已折翼）：

  | | T1 | T2 | T3 | T4 | T5 |
  |---|---|---|---|---|---|
  | L1 | −0.50 | −0.50 | 0.17 | −0.22 | −0.50 |
  | L2 | −0.21 | −0.25 | 0.37 | −0.03 | −0.23 |
  | L3 | −0.01 | −0.05 | 0.52 | 0.18 | −0.03 |
  | L4 | −0.15 | −0.18 | 0.30 | −0.07 | −0.19 |
  | L5 | 0.01 | −0.02 | 0.39 | 0.08 | 0.01 |
  | L6 | 0.04 | 0.04 | 0.46 | 0.18 | 0.06 |

  上一条里 T4 的 L4–L6 数值（0.08 / 0.22 / 0.24）作废，以此表为准。
- **12-04 [美术] A6 · M10 掠过门**（总控批准方案）：在 `OrbitGate` 里加变体，不另建模型。
  - **接口**：`G.setKind(gate, "skim" | nil)`。门环管径 × 0.6（`G.SKIM_THIN`），卡扣 / 卡扣帽 / 圆点隐藏（原透明度存在属性 `SkimT0`），配色换 `G.COLORS.skim`（青蓝），门两侧各一片短翼标（`SkimFX.Fin*`，在门环平面内往外斜 20°），门顶三个箭头光条（`Arrow1–3`）沿飞行方向流动（客户端 RenderStepped）。`setState / setActive / setShrink / boost / fever` 全部沿用；PERFECT 时目标框仍会变实心。`setKind(gate, nil)` 完全还原。
  - **FlightShow 已自动接**：flyby 段建门时 `setKind("skim")`，并绕径向侧倾 18°（`G.SKIM_TILT`）；收缩环、目标框、闪光环一起侧倾，屏幕上和门重合；掠过时播 `skim` 音（三连门音高错开）。收尾 `setKind(nil)` + 还原原来的 pivot。逻辑不用改。
  - Edit 里在火星门上验过近景（追尾机位）和远景：侧倾后收缩环和目标框仍和门重合；远景翼标和箭头小但看得见。已还原火星门。
- **12-04 [美术] A7 · F13 音效**：`SoundBank` 新增 17 个 cue，全部用已上传的 ID 换倍速 / 音量，只有名字是新的。每条是 `{id, speed, vol, maxCopies}`。
  - cue：`eggShake` `eggCrack` `eggReveal1–4` `sell` `padRise` `kunCall` `kunHorn` `skim` `planetUnlock1–4` `legendary` `robuxOk`。
  - **防爆音**：所有一次性音走 SoundGroup `OrbitSFX`（Compressor：Threshold −14、Ratio 4、Attack 0.01、Release 0.15）；`Bank.MIX_LIMIT = 1.6`，最近 0.5 s 内起播的音量总和超了，新起的音自动压低（最低 25%）；带第 4 项的 cue 同时最多几份。3 颗蛋 + 传说 + 鲲同时响的叠加还没在 Play 里实听，等逻辑接完一起听。
  - 其他：`Bank.has(name)`；未知 cue 只 warn、返回 nil。
  - **美术已接**：EggShow（摇晃 tick、碎裂、按稀有度出现、≥ 4 档加 legendary）、SellShow（吞入）、PlanetReveal（裂开 lock + 各星 planetUnlock1–4）、FlightShow（掠过门 skim）。
  - **给逻辑**：`padRise`（部件台升起时）、`robuxOk`（Robux 购买成功回包时）；`kunCall` / `kunHorn` 以后由 KunShow 自己调。
- **12-04 [美术] A3 · F8 出售演出时长**（给逻辑 L3 出售页滑走）：`SellShow.play` 阻塞，时长 `S.len` 只看金币数和有没有计数器：有计数器 5 / 8 / 11 枚金币 = 2.56 / 2.67 / 2.77 s，「卖出所有重复件」固定 11 枚 = 2.77 s；没计数器 2.04 / 2.15 / 2.25 s。逻辑在 WorkshopView 里出售页在演出期间滑出屏幕、演出结束滑回，金币飞向 HUD 计数器（不在出售页里），三段都看得见。建议：演出跑完后不要再 `tell("+N COINS")`（SellShow 自己会在计数器旁飘绿色「+N」，会重复），只在没演出的兜底分支里提示。
- **12-04 [美术] A5 · F10 关卡 2 预告**（总控批准；接口和逻辑商定）：
  - **逻辑侧**：`plan.teaser = { body = "neptune", start = 最后一圈结束, finish = start + 6 }`，`landStart` / `duration` 各加 6（plan 秒，teaser 期间狂热倍率已复位为 1，即真实 6 s）；存档沿用已有的 `seenLevel2`（总控要求），在排航线时写入，读档不重播，中途退出也算看过；FlightShow 不读存档，只看 `plan.teaser` 有没有。逻辑侧是 `Rules.teaser(plan)`、常量 `Economy.L2_TEASER = 6`；实测海王星 2451：teaser 29.0–35.0、landStart 32.8 → 38.8、duration 41.4。客户端拿到同一份 plan。
  - **FlightShow**：`planRoute` 看到 `plan.teaser` 就在最后一圈后插一段 `type = "teaser"`（火箭沿最后一圈的轨道按原角速度继续绕），返航从 teaser 结束开始。`FS.at` 在这段里建 `Level2Teaser` 并逐帧 `at`，离开这段时 `close`，`FS.cleanup` 兜底清。邻居（`worldFever = false`）不播。
  - **新模块 `OrbitShared.Level2Teaser`**：`T.new(show, seg)` / `:at(t)` / `:close()` / `:cleanup()`，另有 `T.play(opts)` 单独演示（自己驱动镜头再交还）。时间轴按 6 s 写（段长不同按比例缩放）：
    - 0–1.2 s：镜头转到火箭肩后、朝虫洞；
    - 1.2–3.5 s：长焦推近（FOV 60 → 约 10°，虫洞约占半屏），虫洞 B 版（旋臂转速 0.25 → 1.6、底盘 Disk 变亮、门后一圈粉色光晕呼吸）；
    - 3.5–4.8 s：第二星系闪现（品红 / 青星云、暗色星球剪影加一圈冷色细轮廓光），白闪两次（3.62 / 4.2 s）；
    - 4.6 s 起：字幕「A NEW GALAXY IS COMING SOON」（深蓝胶囊 + 青边）；4.8 s 起 FOV 拉回、视线回火箭；结束后字幕再淡出 0.6 s。
    - 声音：`unlock` 0.55 倍、`flyby` 0.7 倍、闪光 `lock`、字幕 `reveal`。无上传需求。
    - 光晕 / 星云 / 轮廓光用几层同心的半透明 Neon 圆片（每帧正对镜头）做：引擎柔光贴图放在 Billboard 上，长焦远景下几乎看不见；星芒贴图在亮底上露出方形暗边，已去掉。
    - 只改虫洞 `Vortex.SpinSpeed`、`Disk.Transparency`，并暂时关掉虫洞自带的锁定牌（免得和字幕重复），收尾全部还原。
    - 机位：火箭肩后朝虫洞；火箭绕到星球背面时，机位沿垂直视线方向推出星球轮廓，推近时再多让出长焦画面的半宽，星球不进长焦画面（连续变化，不跳）。
  - **FlightCamera**：这一段的镜头取 `show.teaserCam`（`BLEND.teaser = 1.2`，进出都是交叉淡入），不和飞行镜头抢。
  - 三个文件已同步，字节一致。Edit 里用假 plan（海王星最后一圈 20–28、teaser 28–34）逐帧过：段衔接速度连续（350 → 353 → 369），离开这段自动 close；截了 x = 3.6 / 4.0 / 5.3 三帧（海王星按已解锁状态临时藏了护盾，测完还原）。测试件已清，虫洞还原。**Play 实飞未验**（等逻辑接好后一起跑）。
  - 坑：Team Create 的 Edit 里 `Players.LocalPlayer` 不为空、但没有 PlayerGui，`WaitForChild("PlayerGui")` 会一直卡住 → 只在 `RunService:IsRunning()` 时等 PlayerGui（SellShow 等旧模块同样写法，Edit 里预览要传 `opts.gui`）。
- **12-04 [美术] A5 Play 实飞通过（逻辑测）**：海王星首达满 PERFECT，29.1–35.4 s 字幕和预告都在，这 6 s 没有门和判定；35.9 s 起随返航拉远，接住 PERFECT，结算正常，无报错；第二趟不再预告。逻辑已删 FirstFlight 的 T12 占位和服务器 level2Teaser 事件。字幕中心实测约 68 % 高。Play 里 `execute_luau` 读到的 CameraType 永远是 Custom，判断镜头要看位置。
- **12-04 [美术] A8 星系精修**（Orbits / PlanetReveal / FarSky / FlightShow / FlightCamera / B03，全部同步，字节一致；B03 已重建）：
  - **空气透视**：`Orbits.DEPTH`（月球 1 → 火星 0.92 → 木星 0.86 → 土星 0.78 → 天王星 0.7 → 海王星 0.62）、`O.depthColor(key)`（越远越暗、越偏蓝紫）、`O.LOCK_DIM = 0.8`、`O.HAZE`。锁定暗色 = 深度色 × 0.8；`PlanetReveal` 解锁后回到深度色（原来是纯白）；木星锁定色也乘深度（JupiterReveal 仍 ×1.4）。除月球外每颗星外面有一层 `DepthHaze`（Neon 球，直径 2.12 R，透明度 0.92–0.98，在护盾里面）。新星的轨道虚线透明度 = 0.7 + 0.3 ×（1 − 深度）。
  - **星际尘带** `Planets.DustBands`（Persistent，162 片，没有 RevealAt，一开始就有）：3 条 Catmull-Rom 穿过月球 → … → 海王星 → 虫洞，推到星球后方 1.25 / 1.32 / 1.4 倍距离，每片是透明薄板 + 引擎 `BackgroundGlow.png` 贴花（Front 面朝家园），贴花透明度 0.11–0.35。Neon 圆片试过：边缘太硬，像一串气泡。
  - **轨道虚线远近**（FarSky，每 0.25 s）：已显示、不在淡入中的星，镜头离星心 < 轨道 × 3 时全亮，> × 10 时 `LocalTransparencyModifier` 0.5；月球除外（首飞指引）。
  - **发现时刻**（FarSky）：进服 6 s 后发生的发现（落地写 MaxDest 或飞行中靠近），每颗新星：
    - 先出星芒（Neon 球 + 两条十字光条，每帧朝镜头，`_DiscoverFX`，2.2 s 自清）；
    - 0.5 s 后星球开始 2.5 s 淡入，同时出 `FX.ring` 光环（`DiscoverRing`）；
    - 每档响一次 `planetUnlock1`（火星档）/ `planetUnlock3`（远星档）；
    - 读存档进服时直接显示，不放这段。
    - Play 验证：客户端本地把 MaxDest 设为 1，星芒 3 件出现、光环出现、火星淡入到 0、`_DiscoverFX` 自清，无报错（没写存档）。
  - **跃迁**（FlightShow）：`WarpDisc` 上新增 `StarStreak` 粒子（sparkles，Squash 5，冰蓝），转场速度 > 140 开始出，最多 Rate 140，助推时也出。
    - 从 ascent / transfer 进入 flyby / orbit 时记 `S.arriveT`，暴露 `show.arriveKick`（1 → 0，0.8 s）；自己的飞行在火箭前方出一圈冰蓝减速冲击环。
    - FlightCamera 读 `arriveKick`：`fovAdd -= 8·sin(π(1−k))`，经 FOV 平滑后实际约 −6°，不改机位，不和 boostKick 抢。
    - **跃迁这两项还没在实飞里看过。**
  - 家园仰望重截三张：6 星和虫洞都看得到，5000 格外没被雾吃掉，锁定护盾、锁图标、锁定牌都清楚。
- **12-04 [美术] A4 F7 星鲲巡游白模**（新模块 `OrbitShared.KunShow`，已同步，字节一致；待总控过目）：
  - 接口照方案 B6：`new(seed, opts)` / `warn(t)` / `run(t)` / `take` / `cleanup` / `path` / `passTimes`。时长读 `Economy.KUN`。临时件放 `workspace._KunShowFX`（KunHud 占位已用 `_KunShow`），Lighting 下临时加 `_KunCC` / `_KunBloom`，Sky.StarCount 和 Atmosphere 拍快照、cleanup 还原。
  - 时间轴：
    - 异兆：调色偏青紫，星星减半；
    - 影过：远景鲸 ×12 压黑剪影，距家园 9800 格横掠；
    - 裂空：入口漩涡 R 900；
    - 破云：白闪，near 鲸 ×3 冲出；
    - 巡游：Catmull-Rom 路线掠过土星 → 木星 → 火星 → 家园天顶 → 虫洞方向，鳞光雪 ≤ 300；
    - 入渊：出口漩涡，穿过的身体节隐藏；
    - 复明：5 s 渐回原样。
  - 入口 / 出口用家园视角方位角放（`sph`），避开星球视线。
  - 坑：远景鲸身是 SpecialMesh 贴图，压剪影要改 `VertexColor`，改零件 Color 没用。
  - Edit 里逐段定格截图（共享笔记 `art-A4-kun-whitebox.md`）；t = 20 + cleanup 后无残留。
  - 包住相机的星云球没做（球零件从里面看不见），白模用调色代替，成品换天空盒，待总控确认。
  - 未做：水波光纹、星球轮廓光、光点飞向火箭、漩涡成品；待上传 4 项（天空盒 6 面、漩涡环、焦散水纹、鲸鸣）。
- **12-04 [美术] A4 星鲲巡游成品（不上传正式版）**：总控 12-04 白模过审后按决定做完，KunShow 已同步，字节一致。
  - **天空**：用调色方案（色调 / 亮度 / 星星 / 白闪 / Atmosphere）。
    - `K.SKYBOX = { enabled = false, SkyboxBk … SkyboxUp = "" }` 是可选开关：6 面都填了才在破云白闪时换现有 Sky 的 6 面，复明白闪和 cleanup 时换回。
    - Edit 里用测试克隆件打开开关验过：换上、15 s 换回、cleanup 后和原值一致。
  - **近景鲸身发白**（规范 2.2）：`tame()` 把 Neon 件透明度提到 ≥ 0.35、贴图鲸身 VertexColor × 0.8、自带灯亮度减半；鲲域色调改成不提亮（Brightness −0.05），额外 Bloom 0.35 → 0.12。
  - **入口 / 出口按家园视角重新放**：
    - 入口 (160°, 70°) / (110°, 28°)；出口 (−140°, 28°) / (−160°, 40°)；
    - 和所有星球、虫洞的夹角都 ≥ 32°（漩涡半径约 15°，不会叠）。
  - **漩涡成品**：外环 36 段连成整圈，内两环留缝看得出转动；暗色涡心放在中心光球背后（从家园看）；收拢时 `Rain` 爆出 80 颗光雨。每个漩涡 2 个发射器。
  - **新增表现**：
    - 家园水波光纹占位：相机头顶 30 格一盏向下的青色 SpotLight，亮度 0.2–0.7 呼吸；相机高于 250 就关。
    - 星球反应：巨鲲经过各星时，青色光壳亮约 1.4 s，峰值不透明度 22%。
    - 抢到光球：`take(orbId, true, pos, target)` 出火花 + 6 个光点在 0.6 s 内飞向 target（火箭 Model / Part / Vector3）；不传 pos 就只出声。
  - Edit 验证：全程摆帧一遍，cleanup 后 Lighting 和 Sky 全部复原，无残留。FX.sparks / flash 在 Edit 里会留 `Terrain.FXHolder`（Debris 不跑），已手动清；Play 里会自动清。
  - **待逻辑接线并跑 Play**：全服一次、新人 `personal` 一次，对比帧率，确认结束后天空完全复原。
- **12-04 [美术] A4 逻辑接线 + Play 验证（逻辑会话回报）**：KunHud 已接 KunShow：
  - 时序：kunWarn 带 seed → `new`；每帧调 warn / run；kunEnd（startAt + 20.5）调 cleanup；kunTaken 调 `take(orbId, mine, 光球位置, 自己的火箭)`。
  - 全服版（testEvent）和 personal 版都跑完，无报错。结束后 Sky 6 面、StarCount、ColorCorrection、Bloom、Lighting 子对象逐项比对 0 差异，`_KunShowFX` 已删；演出中临时件约 1200 个。
  - 帧率：Studio 不在前台时锁在约 15 fps，巡游前后没看出差别，绝对帧率要前台或真机再看。
  - 还没验：真实飞行中抢光球时光点飞向火箭。
  - **passTimes(1) 以现在为准**：土星 3.30 / 木星 5.50 / 月球 8.00 / 火星 8.60（白模笔记里的 2.95 是改入口之前的值）。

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

## 29. [美术] M2 美术收口（12-04，总控确认美术制作项全部交付；L7 全量测试期间 Studio 由逻辑独占）

### 29.1 交付状态

| 类别 | 项目 | 状态 | 还要看的 |
|---|---|---|---|
| 原画 A | A-B4、B5、C3、C4、C5、D4、E3、E4、F1 | ✅ 用户验收 | A-E1 已取消 |
| 场景 S | S1–S5；12-03 防闪、组装舱、店名、展示牌；A2 两块牌对称 | ✅ 用户 / 总控验收 | S6 广场商店属于商业化，M2 不做 |
| 模型 M | M1、M2 机器人 16 款、M3 蛋、M5 / M9（随 S4）、M6 支架 L5–L6、M7 `KunPeng`、M8 `PickupKit` | ✅ 用户验收 | |
| 模型 M | M10 掠过门（A6，`OrbitGate` 的 `kind = "skim"`） | 🔶 已接线 | 全量测试实飞 |
| 特效 F | F1、F3、F4、F5、F6（多机器人一起修）、F12 | ✅ 用户验收 | |
| 特效 F | F7 星鲲巡游（A4，`KunShow`）、F10 关卡 2 预告（A5，`Level2Teaser`） | ✅ 总控验收 | F7：前台 / 真机帧率、实飞抢光球的光点 |
| 特效 F | F8 出售、F9 图鉴领取、F11 药水光环 | 🔶 逻辑 Play 已跑通 | 总控验收 |
| 特效 F | F2 掠过 / 入轨 / 落地镜头、F13 音效（A7，17 个占位 cue） | 🔶 已接线 | 实飞；多音叠加实听 |
| 精修 | A8 星系：空气透视、星尘带、虚线远近、发现时刻、跃迁 | 🔶 发现时刻 Play 已验 | 实飞看拉丝和进星冲击环 |
| 修复 | K1 / A1 支架合拢（fitClose 只量实体件）、K4 / A3 出售时长 | ✅ 总控验收 | |
| 修复 | T4 太阳翼回收折叠（`RocketKit.setWings`） | 🔶 已接 | 实飞 |
| UI | `UIStyle.R` + 图标；U1–U20 由逻辑接线 | ✅ | |

### 29.2 交接给下一位

- **待上传**：见 `docs/M2_待上传清单.md`。F7 共 4 项：天空盒 6 面、漩涡环、焦散水纹、鲸鸣。另有 3 个以后可换的真音效。每项都写了规格、现在的占位和接法；上传前必须用户本人确认。
- **验收台全部保留**（等用户说删）：`_PartsReview`、`_M1Review`、`_M6Review`、`_M23Review`、`_P0Review`、`_PaidBrackets`、`_DroneReview`、`_M8Review`、`_M7ReviewB`。布局见 `docs/验收台整理方案.md`。
- **Studio 未保存**（最后一次保存是 Team Create v164，12-01）。本地 `studio/` 和 Studio 逐字节一致，美术改过的脚本都按哈希核对过。
- **git 未提交**：
  - 美术分支 `feat/m2-art` 上有 12-02 到 12-04 的全部改动：25 个已修改文件，12 个新文件，其中 KunShow、Level2Teaser、SellShow、IndexShow、PotionFX、PotionAura、FxReviewDemo、B20 验收区，以及 4 份方案或清单文档。
  - 用户说「提交」时由美术会话提交；逻辑会话不拷这些文件。
- **小尾巴**：KunShow 头注释第 2 行还写着「A4 白模」，下次进 Studio 时顺手改成「成品」。只改注释，改完要重新同步并核对哈希。
- **L7 全量测试期间**：美术不进 Studio，等总控分派测试问题再修。
- **12-04 [美术] L7 T4 付费支架台前地坪**：`_PaidBrackets` 甲板前沿（z 174.6）离支架底座只有 5–14 格（高阶底座最靠前，到 z 179.3），再往前是空的，玩家在 Play 里退不开、看不全一套支架。
  - 往家园方向接一块 `FrontApron`：118 × 14 格，到 z 160.6，同甲板色 3B4060，下面加 `FrontSkirt` 裙边。
  - 按规范 1.1：压进甲板 0.5，顶面低 0.02；原来的黄边埋进去，新黄边 `FrontEdge` 挪到地坪前沿。
  - 新地坪覆盖的范围里没有其他零件。Edit 里射线检查：地坪上各点都落在 FrontApron，前沿外是空的。截图看接缝不闪。
  - 建造脚本 `10_paid_brackets` / B10 同步加了同样三块，字节一致（本地是 CRLF 换行，去掉 \r 后一致）。
- **12-04 [美术] KunShow 头注释**改成「A4 成品」，补上 take 的 pos / target 说明；29603 B，哈希 1087234051，和 Studio 一致。只改了注释。
- **12-04 [美术] L7 T4 地坪改成接缝对接**（总控指出：上一版「压进甲板 0.5、顶面低 0.02」正是规范 1.1 要避免的大面积插入，远看会闪）：
  - `FrontApron` 只铺 z 160.6–174.6，正好接到甲板前沿，不插进去；顶面和甲板同高 0。
  - 裙边 `FrontSkirt` 和新黄边 `FrontEdge`（地坪前沿）随之改到 y −2.7 / −0.25。原来的黄边在接缝下面，看不见。
  - 重叠检查：地坪只和两条黄边相交，黄边顶面在 −0.1，低于地面，没有共面。截图看接缝齐平、无线条。
  - B10 4537 B / 哈希 1499807188，和本地一致。等逻辑在 Play 里走到台前确认。
- **12-04 [美术] P0 ↔ 付费支架空隙补平**（逻辑 Play 发现，总控批）：
  - 问题：P0 甲板右缘 x 154 和付费支架甲板左缘 x 157.5 之间空 3.5 格，原来只有一条 4 格步道加两根栏杆连着，斜着走会往下掉约 1.8 格。
  - 新做法：`_PaidBrackets.Link` 3.5 × 1.2 × 50，x 正好 154–157.5，z 174.6–224.6（两块甲板相邻的整段），顶面同高 0，接缝对接，不插进任何一块甲板（规范 1.1）。同甲板色 3B4060。
  - 原 `Walkway` 和两根 `Rail` 拆掉了；它们和付费支架甲板有 0.5 格共面重叠。这段步道只在 B10 里建，08 没有。
  - 射线：空隙 250 点全部落在 Link 上，顶面 0；两侧分别落在两块甲板上。重叠检查只碰到两条黄边，黄边顶面在 −0.1，低于地面，没有共面。
  - B10 4749 B / 哈希 311518545，和本地一致。
- **12-05 [美术] Roll 揭晓改成随机滚动**（用户需求，总控批准；方案 `docs/M2_Roll揭晓_随机滚动方案.md`）：`RollReveal.lua` 重写揭晓段，29375 B / 哈希 1623518082，和 Studio 一致。
  - 去掉飞向部件台的光球（`orb()` 还留着给 `RR.buy` 用）。0.15 s 起，所有要揭晓的台同时轮换全息部件形状，间隔 0.05 → 0.25 s 越转越慢；1.2 s 起按稀有度从低到高逐台落定，同档按排、再按列。基础 / 高级间隔 0.06 s，精英以上 0.2 s。史诗停前多转 0.3 s，传说多转 0.45 s。
  - 全息形状库 `RR.warm()`：4 部位 × 5 档，用 `PartPad.display(slot, tier, CFrame.new(), nil, folder, 0)` 建，和真部件同一个建法。全部换 Neon（ForceField 背后的半透明不渲染，见第 7 节），基础透明度 0.55，去贴图和粒子。不在台上时 Parent = nil。几座台要同一个形状时按需再建一份，放进同一格。
  - 颜色：0.675 s 前统一青色，之后跟当前形状的稀有度色；史诗蓄力变紫，传说蓄力彩虹。最后 3 拍只换本部位，最后一拍就是结果，离落定至少 0.12 s。传说蓄力在史诗 / 传说之间慢闪，停在传说。
  - 落定对齐：全息摆在 `PC * (0, floatY + bob, 0) * pivot0 * 自转`，自转角落定时归零、角速度 0.9 接 SpinFX，bob 归零。Edit 逐零件比对：16 台 / 4 台 / 1 台都是位置差 ≤ 0.0002、朝向和缩放 0 差。例外：传说台本来在震，位移差 0.09；传说机头的星座小球转了 60°，但它们是 Ball，看不出来。
  - 落定特效：基础 / 高级只有小火花 + 闪光 + 冲击环，不升光柱；精英以上沿用光柱、爆闪、震动。
  - 接口：`results[slot]` 可以是数字（前排），也可以是按排的列表（直接传 `w.offers`，后排一起转，Shown = false 的排跳过）。新增 `show.settleAt`：所有台落定 + 0.3 s，逻辑从这里开放购买。`duration` 是光柱淡完。lite（邻居）不转全息，0.5 s 起直接弹出。
  - 时长：1 台 settleAt 1.5 s；前排 4 台含史诗和传说 2.57 s；16 台含史诗和传说 3.57 s。
  - WorkshopView 改成实时播放、settleAt 开放购买，由逻辑会话改（文件归逻辑），Play 验证待逻辑回报。
- **12-05 [美术] PartPad.setState 幂等**（逻辑会话要求，配合 Roll 揭晓的 settleAt）：34879 B / 哈希 891899513，已同步 Studio。Edit 克隆件实测：同状态不重建、加 need 只换卡、换档 / 售出整台重建；Roll 落定后再调 offer，4/4 台部件保持原样。
  - 状态键存在属性 `StateKey`（mode / tier / name / price / need / lite / homeColor；name、price 先补默认值再拼键）。
  - 键相同且部件 / 价格卡都在：直接返回。只有 name / price / need 变了：只换价格卡（新函数 `hangCard`），部件、自转、光柱不动。其余情况整台重建。
  - 以后 `offers()` 反复刷新时，部件不再跳、价格卡不再重弹。
- **12-05 [美术] Roll 揭晓逻辑接线完成**（逻辑 Play 验证）：前排 4 台、12 台（档位 1–2）在收到 roll 后 2.2–2.26 s 落定，随即可以买。落定时买一件、光柱还在淡时再 Roll 都不残留。史诗 / 传说用假结果跑，前排 4 台 settleAt 3.30，12 台混合 6.12，cleanup 无残留。WorkshopView 在 settleAt 调 `offers()`；HomeSession 的 rollReady 改成 1.4 s（比最短的 settleAt 1.5 s 短，开放购买以客户端 settleAt 为准）。全息亮度和落定观感待人眼验收。

### [逻辑] Roll 全息随机揭晓接线（12-05，美术 RollReveal 改版）

- `WorkshopView:update` 的 roll 分支：`RR.prepare(rollArea, w.offers, {homeColor})` 后按真实时间 `runTo`，到 `show.settleAt`（最后一台落定 + 0.3 s）就放开购买：`offers()`（PartPad.setState 对同状态不重建，保留落定的弹跳）、`staging()`、`animating = false`；光柱在后台继续跑到 `show.duration` 再 `finishRoll()`。
- 新增 `View:finishRoll()`：`runTo(duration)` + `cleanup()`。新一次 roll 开始前先调用它，上一轮还在淡的光柱直接收掉。
- `HomeSession`：`rollReady = now() + 1.4`（原 1.2），比最短的 settleAt（只开 1 台、基础档，1.5 s）略短。开放购买以客户端的 settleAt 为准，服务器不会在客户端已开放时拒绝。客户端在 `animating` 时本来就不让再 Roll，这里只防直接发 remote。
- 美术同时把 `PartPad.setState` 改成幂等（StateKey 属性）：状态相同就不动；只有价格 / NEED 变化时只换卡；所以 settleAt 时 `offers()` 不会冲掉落定效果。`RR.cleanup` 不改台子状态。
- Play 实测：
  - 前排 4 台和 12 台（点位 3 级，档位 1–2），从收到 roll 快照到能买都是 2.2–2.26 s。
  - 落定 2.2 s 时买一件，1 s 后买件演出结束；3.2 s 再 Roll，上一轮光柱被收干净。淡完后 `_ShowFX` 只剩常驻的 JupiterRings，每台 Display 都是 1 个。
  - 史诗 / 传说用假结果直接跑 RollReveal：前排 4 台 settleAt 3.30 / duration 5.80，12 台混合 6.12 / 8.62，cleanup 后无残留。
  - 控制台只有已知的 203785492 和 DataStore 提示。
  - 全息亮度和落定那一下要人眼看。
- PartPad 幂等版（34879/891899513）同步后在 Play 里回归：
  - 8 台 Roll 约 2.0 s 能买。
  - 光柱淡完、改金币（1000 / 100000）、升级幸运，都不重建任何台子（Display 实例不变）。
  - 买件只重建买的那一台。
  - 落定时买件，约 1 s 后提示恢复；3 s 再 Roll，没有残留。
  - 控制台干净。
- 注意：buy 分支的 `RR.buy` 会让出线程。绕过客户端直接连发 buy + roll remote 时，两个 update 会交错（买件分支收尾的 `offers()` 打断揭晓）。正常操作碰不到，因为 `animating` 期间 Roll 提示和按钮都关着。
- **12-05 [美术] CHANCES 牌锁定档位**（用户批，总控转；逻辑主导接线）：`OddsBoard.lua` 10236 B / 哈希 639265155，和 Studio 一致。
  - `OB.set(sign, odds, luck, locks)`：`locks[i]` 为星名（"MARS" / "JUPITER" / "SATURN"，未发现传 "???"）时，第 i 行换成「锁图标 + REACH 星名」，色点透明 0.6、档名灰 8794AE。locks 不传或为 nil 时照常显示百分比。
  - 锁图标用 Frame 拼（锁梁 = 圆角描边框，锁身 = 圆角块 + 锁孔），不上传贴图。REACH 字号固定 22 px（PixelsPerStud 70，行高约 29 px），颜色 AAB8D0，各行一致。
  - 锁定件 `Row<i>.Lock` 在 set 时按需补建，场景里已经建好的 6 块牌不用重跑 B06。牌子的外观和节点名都不变。
  - Edit 预览：旧牌克隆、新建牌、解锁后恢复三种都看过，没有重叠，字没溢出。
  - 说明（逻辑确认）：Edit 里 Home_1–5 的牌是 lite；运行时 FirstFlight.server 会把 Home_0 的完整 RollArea 克隆给每位主人自己的家园。邻居家园由 HarborView 的 Build.lite 删掉 SurfaceGui，本来就没有牌面，不用补建。锁定档位：3 精英 = MARS，4 史诗 = JUPITER，5 传说 = SATURN（按 E.TIER_GATE），星名按看牌玩家的发现进度，没发现传 "???"；逻辑 Play 已验证（maxDest 0–4 逐级解锁、落地当场刷新）。
- **12-05 [美术] 锁定追加两处**（总控追加、用户授权；逻辑传数据）：
  - `OddsBoard` 10801 B / 哈希 835344492：`locks[3..5]` 都有值时，底部 LUCK 文字变 8794AE，三叶草 ImageColor3 8A93A6、半透明 0.35；有一档开放就恢复成 7CF29A。
  - `RollBoard` 11088 B / 哈希 1459411473：`RB.set` 的 `v.luckLock`（星名）有值时，LUCK 胶囊变 SLATE 灰、写「REACH MARS」，NEED / GET COINS 隐藏，Value 只写当前倍率。点击由逻辑在服务器挡（ClickDetector 距离 0，拒绝 upgradeLuck）。
  - 两处都已同步 Studio，Edit 克隆预览看过（全锁 / 精英开放两种状态）。

### [逻辑] CHANCES 牌锁定档位 + 月球阶段锁幸运升级（12-05，用户授权，总控验收）

- 排查结论：不是 bug。用户存档 MaxDest = 1（只到月球），`TIER_GATE[1]` = 70 / 30 / 0 / 0 / 0 是设计。落地 `snapshot("landed")` 带新的 maxDest，`offers()` 刷新牌子，没有 off-by-one。LUCK 2.5x 来自 TEST 面板（luckLv 5）。
- `Workshop.tierLocks(maxDest, viewerDest)`：返回 `{[档] = 开放它的星球名}`，从 `E.TIER_GATE` 推出（精英 MARS、史诗 JUPITER、传说 SATURN）。星名用 `T.where`，按看牌玩家的发现进度，未发现写 `???`。
- 自家牌：`WorkshopView:offers()` 调 `OddsBoard.set(sign, odds, luck, Workshop.tierLocks(maxDest, maxDest))`。锁定行的外观（锁 +「REACH 星名」、色点和档名变灰）由美术在 OddsBoard 里做。
- 邻居牌：HarborView 的 `Build.lite` 会删掉邻居家园所有 SurfaceGui（LayerCollector），所以邻居牌本来就没有牌面，不接。Home_1–5 的主人自己家由 FirstFlight.server 运行时克隆 Home_0 的完整版，有牌面。
- 幸运升级锁：幸运只乘精英及以上，所以 `tierLocks[3]` 有值（没到火星）时：
  - `Workshop.apply("upgradeLuck")` 回 `T.LUCK_LOCKED`（「REACH MARS FIRST · LUCK BOOSTS ELITE AND UP」）；
  - `HomeSession.clickers` 把 LuckButton 的 ClickDetector 距离设 0；
  - `View:boardBuy` 本地提示同一句；
  - `RollBoard.set` 传 `luckLock`（美术做灰色「REACH MARS」胶囊）；
  - Roll Upgrades 页的 LUCK 卡换成灰色「REACH MARS」按钮，加小字「Luck boosts ELITE and up」，锁住时不画等级圆点。
  - testLuck 不受限，PADS 不受影响。
- Play 实飞月球 → 火星 → 木星 → 土星：
  - maxDest 0：三档都是 REACH ???；
  - 1：精英 REACH MARS，史诗、传说 ???；幸运升级被拒，ClickDetector 距离 0；
  - 2：58 / 32 / 10，REACH JUPITER / REACH SATURN；ClickDetector 距离 40，升到 1.25x 后 55.5 / 32 / 12.5；
  - 3：52 / 32 / 12 / 4 档位乘 1.25 → 48 / 32 / 15 / 5；
  - 4：五档全开，升到 2x 是 29.6 / 32 / 26 / 10 / 2.4。
  - 控制台干净。
- 美术外观（OddsBoard 10801/835344492、RollBoard 11088/1459411473）同步后在 Play 里复验：
  - maxDest 1：CHANCES 牌 LUCK 行是灰色 #8794AE。升级牌写「LUCK / 1x / REACH MARS」，ClickDetector 距离 0；1000 金币时也不显示 NEED。
  - maxDest 2：LUCK 行恢复成 #7CF29A。升级牌写「1x → 1.25x / 800」，ClickDetector 距离 40，升级后变成 1.5x / 5,000。
  - Roll Upgrades 页（月球阶段点 PADS 买不起时打开）：LUCK 卡是「1x」、小字「Luck boosts ELITE and up」、灰色 REACH MARS 按钮；PADS 卡照常显示 NEED 3,900 和 GET COINS。

## [美术] 12-07 W2 新手引导地面箭头 + W1 配合（GuideArrows / PartPad gift / RocketKit.part）

- **GuideArrows**（新建 `OrbitShared.GuideArrows`，14059 / 1616268465）：客户端模块，`setTarget(target, opts)` / `show` / `hide` / `preview(from, target, parent, opts)`。
  - V 形箭头按「转 45° 的 L」拼（A 臂全长、B 臂接在侧面，不重叠），白 F4F8FF 顶面 +0.17、青 4FE3F0 描边顶面 +0.09，SmoothPlastic；间距 2.4、3 格 / 秒流动、最多 36 个；目标圈 12 段青白、转 30°/s、呼吸 1.5 s。
  - 对象池 144 + 12 块，每帧一次 BulkMoveTo；寻路 PathfindingService（失败往玩家方向挪 4 格重试，再失败走直线），0.4 s / 1.5 格重算；贴地射线排除角色、Visitor 标签、_ShowFX、自身。
  - Edit 白模 `_GuideArrowsPreview`（Archivable = false）：出生点 (0, 0.2, 115.5) → 组装舱转台 / 发射台 / Roll 按钮，Edit 里寻路正常（8 / 5 / 5 个路点）。转台的路停在舱门口（AgentRadius 2 进不去舱门），目标圈在舱内转台外圈。
- **PartPad**（39426 / 483054282）：加 `mode = "gift"`（新手礼物进背包）。部件、环灯同 offer；绿色渐变 + 金描边 + 礼盒图标「FREE GIFT / 部件名 / IN YOUR BAG」，无价格 / NEED；State = "Gift"。
  - StateKey 实物段 offer / gift 共用（开头改成 "part"），offer → gift 只换卡；Edit 验证 Display 不重建、重复调用幂等。预览台 `_GiftPadPreview`（第 1 排大卡 + 第 2 排紧凑卡，Archivable = false）。
- **RocketKit**（18309 / 1471061199）：`K.part(slot, tier, homeColor)`（单件、轴心 = 包围盒中心、去火焰粒子光和全部标签，属性 Slot / Tier）、`K.stripFX`、`K.silhouette`；20 种组合 Edit 里都能建、无标签。整箭直接子 Model 本来就是 Nose / Tank / Engine / Fins。
- 场景里搜不到 WORKSHOP 文字（TextLabel / Prompt / 实例名都是 0）；剩下的 WORKSHOP 字样都在逻辑的客户端脚本里。
- 发现：Studio 里的 BuildLib 和本地字节不一致（Studio 23849 字节，本地 30872；函数列表一样，差在中文注释），这次没动。

- **12-07 [美术] W2 箭头白模复验版**（总控 4 处 + 用户「悬浮、半透明」）：
  - **GuideArrows**（16130 / 32166929，Studio 和本地字节一致）：箭头放大 1.4 倍（宽约 2.8）、V 夹角 70°（矩形臂 + WedgePart 斜切尖，两臂中线对接不重叠，每个 8 块）、间距 3.2；**悬浮**离地 `HOVER` 2.8、箭头面后仰 `TILT` 30° 朝相机、半透明（白 0.35 / 青 0.45）；目标圈仍贴地。
  - 寻路 AgentRadius 1.5；终点在障碍里时走到可达点后直线接目标圈（转台那串现在穿门进舱、接上目标圈），走到可达点 3 格内也算到达；路线 Chaikin 两遍倒圆，相邻箭头距离 < 2.2 时后一个不画。对象池 300 块，每帧一次 BulkMoveTo。
  - `_GuideArrowsPreview` 已按新版重摆（三串，相邻最小间距 3.2）。
- **更正**：上面「Studio 里的 BuildLib 和本地不一致」那条已处理：先确认去掉注释 / 空白后代码只差循环变量名和尾翼循环拆分（同样的零件），再整文件替换。现在 Studio 的 BuildLib 和本地逐字节一致（30903 / 361483611，含注释），`BuildLib_old` 已删。
- **12-07 [美术] W2 箭头改 billboard**（用户定）：GuideArrows（16317 / 1243352510，Studio 和本地字节一致）每个箭头 = Attachment + BillboardGui + ImageLabel，贴图 rbxassetid://100561360379249（`art/ui/guide_arrow.png`，用户确认后上传），尺寸 3.587 格，LightInfluence 0、AlwaysOnTop 关、半透明 0.35，离地 2.8；`Guide:aim()` 每帧按屏幕投影转尖角。去掉 3D 零件箭头和后仰。`GA.preview(..., { live = true })` 在编辑器里转相机时箭头跟着转（文件夹删掉自动断开）。`_GuideArrowsPreview` 已按新版重摆。注意：新上传的图在 Studio 里要过一会儿才显示。
- **12-07 [美术] W2 箭头换 v2 样式**（用户给参考图）：贴图换成细宽 ^（124°，白 + 青描边 + 柔光）rbxassetid://92706868665167（`art/ui/guide_arrow_v2.png`，用户确认后上传），billboard 3.711 × 1.855 格，间距 2.4 / 最小 1.6。GuideArrows 16527 / 206216878，Studio 和本地字节一致；`_GuideArrowsPreview` 已重摆。
- **12-08 [美术] U5 开蛋页改版定稿**（用户确认，未动代码）：左栏蛋卡（有几种蛋放几张）+ 悬浮详情小窗（手机点卡弹出），右栏保留大蛋和 HATCH 1 / 3，去掉翻页箭头、页码圆点、顶部蛋页签和「INSIDE THIS EGG」长列表。设计方案 4.2、美术清单 U5 已改；代码在逻辑的 `studio/client/Pages.lua`（`P.egg`），交总控排期。
- **12-08 [美术] CrashShow 立即爆炸 + 爆炸做足**（用户确认方案，本地已改、**未同步 Studio**）：去掉 0–0.6 s 倾倒，落地即爆（`t` 以爆炸为 0，后面 2.2 / 2.9 / 4.5 / 5.4 各段不变，`X.play` 接口和总长不变）。新增：白热闪光、主火球（核心 + 外层变色上浮）、ForceField 气浪球、橙 / 白冲击环、0.15 s 二次爆、黑烟柱 + 台面低烟、14 块金属碎块 / 余烬拖烟、落地部件冒小火、台面焦痕（修好时淡出）、更强震屏。全部是临时零件 / 粒子，演出结束清理。等总控排 Studio 后同步并在 Play 验证。
- **12-08 [美术] CrashShow 已同步 + Play 实飞验证**（总控排的 Studio 时段）：Studio 和本地字节一致（33456 / 1486485538）。规范修正：气浪球由 ForceField 改为 SmoothPlastic 0.75（ForceField 会把后面的火球藏掉，规范 1.4）；闪光 / 火球降亮、Neon 用深橙（规范 2）；焦痕底面抬到台面 +0.05、碎块落地 +0.03（规范 1.1）。Play（客户端，家园 0）：机器人维修模式约 5.8 s，火球 0.02 s 出现（落地即爆），`_ShowFX` 峰值 47 个子件，演完火箭轴心偏移 0；回舱重组模式约 5.7 s，偏移 0、无残留隐藏件。演出后 `_ShowFX` 和临时件全清（只剩别的家园自己的 JupiterRings / 青色完成环，5 s 内由 Debris 清掉，和 CrashShow 无关）。控制台无新报错。Studio 未保存，未提交。

## [逻辑] W1 Build Rocket 页面（12-07，feat/build-rocket-ui）

- 文件：
  - `client/Pages.lua`：U11 段重写，`P.bay`；新增 `P.hideTip`。
  - `client/ModelView.lua`：kind = "part" 走 `RocketKit.part(slot, tier, homeColor)`（opts.color）；新函数 `ModelView.hologram(parent, staged, homeColor)`（BuildLib.rocket + B.holo，缺的部位 0.9 透明，相机 FOV 30）。
  - `client/WorkshopView.lua`：bayShares 算面板尺寸（不再用 PAGE_SIZE.bay）、默认页签 "all"、标题 BUILD ROCKET + TitleIcon（每次 render 先删、标题位置复原到 (22,10)）、close / render 时收浮窗和箭头、offers() 加 gift 模式。
  - `client/FirstFlight.client.lua`、`shared/logic/Text.lua`：文案；Prompt ObjectText = ""。
  - `shared/logic/Workshop.lua`：`Workshop.isGift(w, slot, k)` = rolls == 1 且 tank 1 号台（不改存档结构）。
- 实现要点：
  - 浮窗、教程箭头放在 view.gui（ScreenGui）里，不被网格裁掉；浮窗靠卡片右侧，超屏翻到左侧；手机长按后用属性 Held 吞掉这次点按。
  - 空槽呼吸用 Tween（0.6 s 往返无限）改 UIStroke `PickPulse` 的 Thickness 2 → 4.5、Transparency 0.55 → 0。
  - 箭头 `BayGuideArrow` 用 RenderStepped 跟随目标，面板关掉或目标销毁就自删。
  - 坑：WorkshopView 里 `Pages` 是第 552 行才 require 的 local，`View:close` 在前面，只能用 `View.pages`；Pages 里 `box()` 是辅助函数，别用同名局部变量。
- 依赖：美术的 RocketKit.part / K.stripFX、PartPad gift 模式、BuildLib（feat/tutorial-arrows，未提交，Studio 里已有）。
- **W2 引导箭头（12-07）**：`WorkshopView` 顶部 `require(shared.GuideArrows)`；`View:controls()` 末尾 `GuideArrows.setTarget(target)`，target 和 U20 气泡同一个（新手步骤 / T13 提示），非 idle 时为 nil 就收起。箭头文件夹在运行时叫 `workspace._GuideArrows`（Archivable = false）。到达判定、淡入淡出都在 GuideArrows 内部。
  - 坑：商店台（egg / sell）的目标是 Attachment，传给 GuideArrows 前要换成 `WorldPosition`。
  - 引导只留气泡：`View:quietStatus()` 在气泡开着时清掉状态栏（FirstFlight 的 `Status`）里属于 `GUIDE_LINE` 的句子，以「 · 引导句」结尾的行只留前半句（12-08）；新增引导句时要同时加进 `GUIDE_LINE`，否则会和气泡重复。

## [逻辑] 状态栏两级通知 Notice（12-07，feat/build-rocket-ui）

- 新文件 `client/Notice.lua`（StarterPlayerScripts 的 ModuleScript）。每个 ScreenGui 一个实例：`Notice.get(gui)`。
  - `N:attach(label)`：把 FirstFlight 的 `Status` TextLabel 放进胶囊 `StatusBar`。标签名仍叫 `Status`，所以别处要用 `FindFirstChild("Status", true)` 找。
  - `N:tell(text, kind)`：kind 为 `"event"` 时显示图标，4 秒后回到常驻句。
  - `N:big(key, title, sub, {icon, hold, timer, sound})`：显示金色横幅 `NoticeBanner`；同一个 key 再调用只更新文字和计时，不重播入场。
  - `N:release(key)`：收起横幅。
- 调用方：
  - FirstFlight 的 `tell(text, kind)`。
  - WorkshopView：除常驻提示外，`self.tell` 都传 `"event"`；IN RANGE 用 `big("range_"..key)`。
  - Pages.announce：`big("galaxy")`。
  - KunHud：`big("kun:"..title)`，带倒计时，没有文字时 release。
- 常量：TOP 72、CAP_MAX 640、BIG 460×84、EVENT_HOLD 4。
- 坑：
  - 模块里的数据字段别和方法同名。`self.big` 曾经覆盖了 `N:big`，报错 "attempt to index function"。
  - 在 Client 的 execute_luau 里 require 到的是另一个实例，看不到真实实例怎样让胶囊避开横幅。
- **开蛋不自动装备（12-07 用户定）**：`Robots.apply("hatch")` 只把机器人放进背包；装备靠开蛋结果页的 EQUIP（equipBest）或机器人背包页。`Robots.give`（非蛋来源）仍会自动装备。

## [逻辑] U5 开蛋页改版（12-08，feat/build-rocket-ui）

- `client/Pages.lua` 的 U5 段：`eggOpen`、`hideEggTip`（也挂在 `P.hideEggTip`）、`showEggTip(view, card, egg)`、`eggTipTouchClose(view)`（每个 view 一个 `UIS.InputBegan` 连接，存在 `view.eggTipConn`）、`P.egg`。
- 视图状态：
  - `view.eggIndex`：选中的蛋。
  - `view.eggCards`：当前的卡。
  - `view.eggTip` / `view.eggTipCard`：小窗和它对应的卡。
  - `view.eggTipKeep`：点卡后要在重建的卡上重新弹小窗时用，`P.egg` 读完就清掉。
- 悬停判定：`MouseEnter` 时如果 `GetLastInputType` 是 Touch 就跳过（触摸也会触发 MouseEnter），由点击负责弹出。
- 小窗放在 ScreenGui 里（ZIndex 60），不会被列表裁掉。
- 测试方法：在客户端 require `WorkshopView`，拿 `View.pages`，用假 view（gui / panel / coins / maxDest / indexView.data / render）渲染；鼠标用 `user_mouse_input`。注意 instance_path 定位会有偏差，最后以 `GetMouseLocation` 读到的位置为准。
- **引导气泡位置（12-08 定稿）**：U20 气泡始终 `StudsOffsetWorldSpace = 0`（锚在目标 = E 提示的锚点）、`SizeOffset = (0, 1 ± 0.06)`（正值向上，单位是自身高度 150 px），▼ 尖端在交互点上方约 75 px，比提示上沿高约 40 px，远近一致（用户定，不再按距离切换）。screen_capture 拍不到 Billboard / Prompt，要用 WorldToViewportPoint 算像素。
- **新存档空发射台（12-08）**：`WorkshopView:snapshot` 的 init 分支里，没有 `w.pad` 时隐藏 `LaunchArea.PadRocket`（只在客户端隐藏，不 Destroy，AssemblyShow 要用它的 pivot）。HarborView 画邻居家时，没有 pad 也会用 `Rules.basic` 补一枚基础火箭，但会把它隐藏、不夹 catcher（12-08 用户定，邻居也去掉）。注意：只改 pad、不改 eventAt 的 Activity 更新会被 sameEvent 跳过，不会重画。
- **坠毁不等结算单（12-08）**：FirstFlight 落地分支里，`landing` 为空且 `catchSent` 为假时直接走 crash；`catchSent` 为真时最多等 `CATCH_CONFIRM`（0.6 s）。`localRepair()` 复刻 `Robots.repairer` 的排序（稀有度 → 金币加成 → 装备顺序）。坠毁表现本身（倾倒 0.6 s 后爆炸）在美术的 CrashShow 里。

## [逻辑] U5 开蛋页按原画重做（12-09，feat/star-map）

- `client/Pages.lua` 的 U5 段：`P.egg` 按原画 A-F1-2 egg_page 坐标搭（`cs(x, y)` 把原画坐标换成舞台比例；`eggAt` 方框装蛋，`SizeConstraint = RelativeYY`；台子 `PadLip` / `Pad` / `PadGlow` 挂在大蛋方框 `BigEgg` 下）。12-08 的蛋卡 + 悬停小窗已删，`hideEggTip` / `eggTipTouchClose` 留给机器人背包页用。
- `client/ModelView.lua`：`opts.tint` 纯色平涂剪影（未获得机器人浅紫 + 调用方设透明 0.55；锁定蛋深蓝）；`kind = "egg"` 的模板去掉 `Crack` 件。
- 测试：Play 里先点 TEST 面板最底部的 SKIP TUTORIAL；蛋台 Prompt 在 TEST 面板开着时不会亮（面板算 mode），先关面板。点 UI 时 user_mouse_input 用的是去掉顶栏的坐标（AbsolutePosition），截图坐标要减 58。

### [逻辑] 台上火箭折太阳翼（12-09，feat/star-map）

- `WorkshopView:foldOnPad()`：台上火箭有展开的太阳翼时，0.2 s 折起（`CatchShow.FOLD`），再用 `CatchShow.fitClose` 把支架 0.3 s 合到贴住机身；会等待约 0.5 s，没翼或已折起就直接返回。
- `FirstFlight.client`：`AS.play(...)` 之后调用 `work:foldOnPad()`。
- `WorkshopView` init 重建台上火箭：不再看 `maxDest>0`，有太阳翼就折起。
- 太阳翼的碰撞不动（支架合拢角照样按实体件量），只是保证台上姿态是折起的；发射时 LaunchShow 在支架张开后展开。

## [美术] 12-10 星球套装第一期 M-G1 + 专属尾焰 F-G1（feat/rocket-sets-model）

- **接口**：`eq.skin = { nose = "mars" | "jupiter", tank = …, engine = …, fins = … }`，可选、可只填部分槽位；不填 = 原厂外观。外观套在任意档位上，高度沿用 `B.*_H[档位]`（AssemblyShow 不用改）。4 件同套 → `PartsSets.fullSet` 返回套装名 → 专属尾焰。
- **模块**：`OrbitShared.PartsSets`（新，美术）：`PS.build(B, slot, set, tier, cf, parent, homeColor)`；`PS.TEX` 贴图表（id 为 0 时跳过 Texture / Beam 贴图）；`PS.FIN` 尾翼轮廓。`BuildLib.skinPart`、`B.rocket` 的 `part()` 路由；零件属性 `Skin_<slot>`。
- **RocketKit**：`K.FLAME_SET`、`K.setExtras`（火星黑烟 + 火山弹，木星 3 道闪电 Beam + 火花）、`K.layoutExtras`（随 setFlame 缩放，彩虹狂热时关掉）；`K.part(slot, tier, homeColor, skin)` 单件模型（卡片 / ViewportFrame 用）。
- **Studio 专用模板**（不归 Rojo，同 ConeTemplate）：`RocketAssets.SetFrustum46 / SetFrustum72`（截顶锥，轴在本地 X，Size = (高, 底径, 底径)，CFrame 绕 Z 90°）、`SetFin_mars / SetFin_jupiter`（属性 Origin，摆放 = `PS.finFrame(cf, d) * Origin`，翼面是本地 ±X → 贴图面 Left / Right）。重建跑 `WorldBuild.B21_set_templates`。
- **验收台** `_G1Review`（`WorldBuild.B22_g1_review`）：世界 x −106…−36、z 223…257，东沿贴 M1 台，Play 可走到。
- **待办**：4 张贴图（`art/textures/rocket_sets/` tx_lava_crust / tx_lava_crack / tx_jup_bands / fx_bolt）待用户确认上传后填 `PS.TEX`。
- **注意**：ViewportFrame 不渲染 Beam，`K.stripFX` 也会剥掉粒子 → 卡片里靠 Neon 件和贴图撑外观；单件发光件 ≤ 9。
- **12-10 细节优化后补充**：PartsSets 新增 `ellipsoid`（SpecialMesh 球体椭球）和 `zigzag`（发光折线闪电，PulseFX 快闪，ViewportFrame 可见）。等离子球壳不能用 Glass（Glass 后面的透明件 / Beam 不渲染）。Beam 贴 `fire_main.dds` 几乎全透明，喷发焰 Beam 不贴图。RocketKit：`FLAME_SET.mars.eruption`、`FLAME_SET.jupiter.storm / cloud`；SetExtras 里火星 EruptionBurst / LavaBombs / LavaDrips / 两个 BlackSmoke（挂在 SmokeL / SmokeR 附件上），木星 4 道两段折线闪电 `StormBolt<i>a/b` + `Vortex`（13 朵云团，SpinFX，layoutExtras 保留已转角度）。
- **12-10 火山口鼻锥熔岩改版**：`MARS.nose` 用 `lavaCrack`（沿 `fsurf` 折线点、按 `surfN` 法向贴面的两层 Neon 细条 LavaCrack / LavaCore）画锯齿熔岩裂纹，口沿 RimGlow 环 + LavaPool / LavaCore 平盘，底座 BaseGlow。不依赖贴图，ViewportFrame 卡片可见。
- **12-10 套装贴图 ID**：crust 114813995583016、crack 73024446067952、bands 94321305319442、bolt 137678298334846（`PartsSets.TEX`）。坑：`B.cylAt` / frustum 是横躺转 90° 的零件，侧面 Texture 的 U 轴朝上，带方向的贴图要先在图上转 90°（`tx_jup_bands_v.png`，待上传）。
- **12-10 云带方向已修**：`TEX.bands` = 135983402033340（`tx_jup_bands_v`，给圆柱 / 圆台侧面），`TEX.bandsFlat` = 94321305319442（原方向，给尾翼 ±X 面）。
- **12-10 套装贴图第二版**：`TEX.crack` = 86029731996929（tx_lava_crack2）、`TEX.bands` = 122542888736686（tx_jup_bands2_v）、`TEX.bandsFlat` = 135951792430060（tx_jup_bands2）。第一版 crack 73024446067952 / bands 94321305319442 / bands_v 135983402033340 已不用。
- **12-10 等离子球闪电**：`JUP.tank` 球内 = PlasmaDeep（2E2378，T 0.5）+ Plasma 模型（Electrode / ElectrodeGlow / ElectrodeHalo + 8 道 `zigzag` 闪电 + 分叉 + StrikeDot + 6 道 Filament Beam），SpinFX 1.6。单件约 60 个 Neon 细条，交付前按性能预算复查，必要时减到 6 道。
- **12-10 比例 / 发动机改版**：`JUP.tank` capH = clamp(H×0.1, 0.5, 0.9)、球径 min(4.1, 空间 − 0.3)；`JUP.engine` 短颈 + 三道 Coil / CoilEdge（46 截顶锥喇叭）；`MARS.engine` 改为三联火山喷口（Slab + 3 × Volcano，粒子挂在不旋转的 MouthFX 挂点上，方向按世界坐标）。显示名 mars.engine = "Triple Volcano Engine"。
- **12-10 木星玻璃球**：`JUP.tank` 球径 gd = min(4.6, H − 2)（比舱盖略宽；5.2 用户嫌过大），capH = max(0.5, (H − 1 − gd) / 2)。
- **12-10 [美术] M-G2 第二期套装件（土星 · 星环 / 天王星 · 冰晶 / 海王星 · 深渊，按原画 A-G4 定稿）**：
  - 新模块 `OrbitShared.PartsSets2`（40953 / 745537691）：`return function(PS, H, BUILD)`，由 `PartsSets` 在 `BUILD = { mars, jupiter }` 之后调用，往 `PS.SETS / NAMES / TIER / FIN / TEX` 和 `BUILD` 里加三套；`H` 是 PartsSets 的内部工具（pulse / spin / glowPart / beam / vein / texture / emitter / ellipsoid / frustum / finPlate / SIDES / FSIDES）。PartsSets 47182 / 523519878。品级：土星传说 5、天王星 / 海王星神话 6。
  - 新增 CSG 模板（`21_set_templates.lua`，Studio `WorldBuild.B21_set_templates` 7718 / 661315618，已跑）：SetFrustum85、SetHex40（六棱台，上下比 0.405）、SetHex100（六棱柱）、SetCrystal（六棱冰晶）、SetRing90 / 96 / 70（圆环，外径 4、厚 1）、SetFin_neptune（蝠鲼翼）。六棱件边心距 2，两角在本地 ±Z、两平行边在本地 ±Y，要正对观察者转 π/6。
  - 环（土星环、冰环、星环）用同心圆环 CSG 叠 4 层（R / 0.9R / 0.81R / 0.729R），侧看是薄片，俯看有色带。
  - 尾焰 `RocketKit.K.FLAME_SET`：saturn（金 FFD66B + 冰晶 SetSparkles / IceShards）、uranus（冰蓝 6FDCEB + SnowFlakes / FrostMist）、neptune（深蓝 2F6BFF + 9 条 Tentacle Beam + Bubbles）。RocketKit 33922 / 109655264（LF 计）。
  - 验收台 `23_g4_review.lua` → `_G4Review`（`WorldBuild.B23_g4_review` 5402 / 60334876）：世界 x −176…−106、z 220…260，甲板东沿和 `_G1Review` 西沿在 x −106 对接；三排各 4 件 + 三枚整箭（尾焰点着）+ 比例人。`22_g1_review.lua` 只建火星 / 木星（5562 / 45832958）。
  - 坑：Glass 会把后面的半透明件和 Beam 藏掉 → 海王星玻璃舱、水母伞用 SmoothPlastic 半透明；天王星冰块 Glass 叠在发光舱芯外几乎看不见 → 改 Ice 材质 T 0.4。
  - 客户端不支持、已替代的原画动效：贴图 UV 滚动（改 Beam 自带滚动 / SpinFX 转动）、水母伞呼吸（BreatheFX 对火箭 ScaleTo 有风险，改 PulseFX 心脏脉动）、触手摆动、翼尖拍动（静态 S 形 + 脉动亮点）。
  - **7 张贴图待用户确认上传**（`art/textures/rocket_sets/`，脚本 `tools/art/rocket_sets_g4_textures.py`）：tx_sat_bands_v、tx_sat_rings、tx_ice_crack、tx_wave、tx_wave_v、tx_jelly、tx_abyss_skin；`TEX` 里对应 ID 先留空，零件照建、只是没贴图。
- **12-10 [美术] G4 套装贴图已上传**（用户确认）：`PartsSets2.TEX` = tx_sat_bands_v 107020867511906、tx_sat_rings 130487844023427、tx_ice_crack 72875267153877、tx_wave 71124149242602、tx_wave_v 138328919132142、tx_jelly 137687820537034、tx_abyss_skin 98106239610750。PartsSets2 41146 / 917372207，Studio 一致，`_G4Review` 已重建（7 种贴图全部挂上）。
- **12-10 [美术] G4 用户反馈第一轮 + 三套尾焰加强**：
  - 天王星 Play 爆亮：Lighting Bloom 阈值 1.35，大面积亮青 Neon（舱芯 4FD8E8）+ 亮度 2–2.5 的点光源打在纯白 Snow / Ice 上 + 白色雾粒子叠加会糊成白光。改：舱芯 Neon 降到 2A9FBF、冰块 9AD6EA T 0.45、雪 D6ECF5（`C.snowS`）、点光源 0.8 / 8 格、雾粒子去自发光（light 0）、减量缩小、喷口光盘 6FDCEB T 0.35、尾翼冰芯 / 芯线降色。规范：Play 里 Neon 大面积用中低亮度色，白色材质旁的点光源 ≤ 1。
  - 冰晶簇鼻锥 → 晶体：Glass 5FC4DE T 0.22 + Reflectance 0.3（反射夜空，显得像宝石），三根大晶体各描 6 条竖棱 + 6 条尖棱（白细条 T 0.35，不发光），芯线改暗青 Neon。
  - 三叉戟：戟身 Metal A9B8D0 + Reflectance 0.25，三个戟尖改 Neon 3BE6FF（`SpearTip`），底座 12286E 深蓝（浪花贴图透明 0.45），戟尖点光源 1。
  - 蝠鲼翼：改为左右各一片（原画「每侧一片」），尾刺单根在正面中线。`SetFin_neptune` 改渐薄翼：`FIN.neptune.taper = {0.36, 0.05}`，`PS.finSurf(F)` 给出上表面三角形（翼弦中线隆起、前后缘收成薄边，根部 → 翼尖线性变薄）+ 根部 / 翼尖封口，模板 21 上下两层 0.04 斜薄片拼成菱形截面；第一个件放一块轴向小方块，让合成件本地 X = 翼厚（±X 面 = 翼面，贴图规则不变）。光斑用 `PS.finHalf(F, x, y)` 取当地厚度。
  - 尾焰（RocketKit `FLAME_SET.*.boost`）：焰锥长 ×1.3–1.35、粗 ×1.25–1.3，喷射粒子 ×1.6–1.7、大小 ×1.35–1.4、寿命 0.3–0.55，附加件按放大后的长宽摆。土星：3 道 `HaloRing` 金色光环（SetRing90 模板克隆成 Neon，斜 ±10°，SpinFX + PulseFX，焰长 22/45/68% 处）+ GoldBurst 金火团；天王星：6 道 `FrostStreak` 冰棱光束 Beam + IceCrystals 大冰晶；海王星：触须长 1.0–1.3 倍焰长、宽 0.3 → 0.08、弯曲 1.8 / 1.4，AbyssGlow 蓝紫荧光雾 + PlasmaSparks。
  - 字节：PartsSets2 44031 / 720807940、RocketKit 39515 / 860244057（LF 计）、B21 8742 / 591626794；模板已重跑，`_G4Review` 已重建；Play 无新报错（控制台 203785492 资源类型报错不是套装代码引起的，套装代码里没有这个 ID）。
- **12-10 [美术] M-G2 第二期套装 + 专属尾焰：用户验收通过**（`_G4Review` 验收台保留，等用户说删再删）。
- **12-10 [美术] M-G4 星鲲号（限定，按原画 A-G5 定稿 B 版）**：用户要求腹舱更科幻、细节和贴图高质量、造型照原画。
  - 新模块 `PartsSets3.lua`（22207 / 567272407）：星海鲸头（半椭球头 + 白下巴喉褶、金边大眼 + 青色发光虹膜、粉腮红、微笑、头顶星屑、气孔两道星星泉 + 星芒 + 喷落粒子）；宇宙鲸腹舱（科幻加强：半透明全息桶舱贴六角网格、星云内壁、正反两个旋转星系、三条发光轨道 + 绕舱小行星、漂浮星点、四道金色鲸骨 + 依次闪的灯点、左右极光能量脊、上下极光边环、斜 9° 旋转扫描环）；极光纱尾喷口（鲸皮 + 菱形鳞格尾柄、青色接缝环、白色发光喷口、三条 S 形极光纱带贴图薄片 ×2 组、星尘水花）；座头鲸长鳍（渐薄翼模板 `SetFin_kun`、极光渐变贴图、前缘 8 个依次亮的圆疙瘩、白色高光线、鳍根包边 + 正面极光小腹鳍）。`PS.TIER.kun = "limited"`。
  - `PartsSets.lua`（47435 / 973671795）：工具表改成 `SETH`，PartsSets2 之后再 require PartsSets3；`PartsSets2.lua`（44154 / 639909833）末尾把 tplPart / ring / ifaceRing / strip / tri 导出到 SETH。
  - `RocketKit.lua`（LF 计 43799 / 713567857）：`FLAME_SET.kun` 极光纱尾——三条 S 形纱带（每条 A→M→B 两段 Beam，中段最宽，tx_kun_aurora 贴图流动）+ KunStarDust / AuroraGlow / StarSplash 三个发射器，boost 同第二期。
  - `21_set_templates.lua`（8767 / 840690835）加 `fin("kun")`，已重跑：SetFin_kun 0.359 × 4.416 × 2.777。
  - 验收台 `24_kun_review.lua` → `_KunReview`（`WorldBuild.B24_kun_review` 4524 / 690709691）：世界 x −176…−120、z 260…290，南沿紧贴 `_G4Review` 北沿；一排 4 件 + 整箭（尾焰点着）+ 比例人。
  - 7 张 1024 贴图已生成（`tools/art/rocket_sets_kun_textures.py`，预览 `_preview_kun.png`）：tx_kun_nebula_v、tx_kun_galaxy、tx_kun_hex、tx_kun_lattice、tx_kun_aurora、tx_kun_fin、tx_kun_skin，**待用户确认后上传**；`PartsSets3.TEX` 先留空（空着就不贴，纱尾薄片退回半透明纯色）。
  - 客户端做不了的原画动画（眨眼、星云 UV 漂、纱尾波动、长鳍划水）用旋转 / 脉动 / Beam 贴图流动代替。Studio 未保存，git 未提交。
- **12-10 [美术] 星鲲号 7 张贴图已上传**（用户确认）：`PartsSets3.TEX` = tx_kun_nebula_v 93480006391096、tx_kun_galaxy 98171052439861、tx_kun_hex 75150350309490、tx_kun_lattice 104817327073511、tx_kun_aurora 76273142859436、tx_kun_fin 99296353066053、tx_kun_skin 76448605519702。长鳍渐变贴图改成一片盖满整片鳍（StudsPerTile = 鳍的 Z / Y 尺寸），去掉鳍中间的粉 / 青接缝。PartsSets3 22641 / 778411647，Studio 一致；`_KunReview` 已重建，7 张贴图加载状态全部 Success。
- **12-10 [美术] 星鲲号第二轮（用户意见：长鳍圆疙瘩改小、腹舱不要胖木桶、鲸骨改贴在肚子上、星云放大、星系照原画）**：`PartsSets3` 腹舱腰径 4.6 / 两头 3.9（RB 2.3）；外凸骨环去掉，改 4 道贴舱壳的 Metal 金边带 `RibBand`；星云内壁贴图放大（每片 7 格）；星系换斜看椭圆星系贴图、不转，亮核 + 粉晕呼吸；鳍前缘圆疙瘩改小（越往鳍尖越小）。
  - 新贴图 2 张已上传（用户确认）：tx_kun_galaxy2 106082005385237（替换 TEX.kunGalaxy，第一轮 98171052439861 不再用）、tx_kun_ribband_v 113818683724298（TEX.kunRib）。贴图脚本 `tools/art/rocket_sets_kun_textures.py` 中途被打断写坏过，已恢复，原 7 张重新生成逐像素一致。
  - 字节（LF 计）：PartsSets3 23139 / 187627021；RocketKit 43799 / 713567857、BuildLib 31679 / 739002501、B21 8767 / 840690835、B24 4524 / 690709691 本轮未改、已核对一致。`_KunReview` 已重建（824 个对象），待用户验收。前一个账号做到同步 Studio 时额度用完，本会话接手完成上传、同步和重建。
- **12-10 [美术] 星鲲号第三轮（用户：要胖木桶；外壳支架难看；要原来的星云；背景照原画）**：`PartsSets3` 腹舱壳改「腰部直筒 + 上下 72% 截顶锥收口」（RB 2.9，腰径 5.8、两头 4.2，直段占半高 40%）；两侧金色鲸骨支架 + 极光能量脊整组去掉，金边带保留当木桶箍；星系用回第一轮 tx_kun_galaxy 98171052439861、放大到 4.4 格并绕法线慢转（galaxy2 不用）；星云内壁 wallR 1.8 → 2.05，绕舱小行星轨道 1.98 → 2.32；扫描环 RB + 0.12。PartsSets3 23016 / 7113879（Studio 一致），`_KunReview` 已重建。
  - 腹舱背景新贴图 tx_kun_belly_bg_v（照原画：深空底 + 粉 / 紫 / 青三团柔光 + 星点，`rocket_sets_kun_textures.py r3`，预览 `_preview_kun_r3.png`）已生成，**待用户确认上传**后替换 TEX.kunNebula。
  - 注意：multi_edit 的 replace_all 这次没生效（报成功但没改），改用逐条替换；同步后一定比对校验值。
- **12-10 [美术] 腹舱背景贴图已上传**（用户确认）：tx_kun_belly_bg_v 131242473097183 → `PartsSets3.TEX.kunNebula`（第一轮 tx_kun_nebula_v 93480006391096 不用）。PartsSets3 23183 / 678602196（Studio 一致），`_KunReview` 已重建，待用户验收。
- **12-10 [美术] 星鲲号限定光环粒子**（用户：活动限定款，机身加粒子突出限定）：`PartsSets3` 新增 `limitedAura` / `auraShell`，发射器名 `LimitedAura`（SPARK 四芒星，限定青绿 5CFFC0 → kunVio → kunPink，Surface + Outward 从表面往外飘、加速度 +1.6 上升、1.2–2 s 淡出）。鼻锥透明圆柱壳 7/s、腹舱透明圆柱壳 12/s（宿主名 `LimitedAuraFX`）、两片鳍板各 4/s；喷口已有 2 个发射器，不加。PartsSets3 24960 / 67938156（Studio 一致），`_KunReview` 已重建（LimitedAura 共 8 个），待用户验收；Edit 里粒子不一定动，Play 里看。
- **12-10 [美术] 星鲲号限定光环升级**（用户：效果太普通）：① `LimitedAura` 尺寸曲线改成忽大忽小的闪烁；② `auraShell` 多挂一个 `LimitedFlare`（引擎星芒 glow.png，0.4–0.6 s 亮一下 1.5 格大星芒，鼻锥 0.8/s、腹舱 1.6/s）；③ 新增 `limitedComets`：腹舱外斜轨道（半径 RB + 0.75，倾 14° / -8°）两颗彗星（白核 + 青绿 / 粉光晕），各拖一条极光 `CometTrail`（0.9 s）+ `CometDust` 星尘，SpinFX 1.5 rad/s——Trail 只有客户端转起来才有，Edit 里看不到。PartsSets3 27513 / 206450664（Studio 一致），`_KunReview` 已重建，待用户 Play 验收。
- **12-10 [美术] 星鲲号限定光环升级：用户验收通过**（闪烁星光 + 星芒闪 + 两颗环绕彗星，PartsSets3 27513 / 206450664）。Studio 未保存，git 未提交。
- **12-10 [美术] M-G4 星鲲号整套：用户验收通过**（鲸头、胖木桶腹舱、极光纱尾喷口、座头鲸长鳍、限定光环）。Studio 未保存，git 未提交。
- **12-10 [美术] AssemblyBay 带套装外观**（总控追加，逻辑 A 阶段要用）：`setHolo` 把 eq.skin / eq.shiny 一起带上（只带已放入的部位，缺的仍是淡基础件；全息青色和 Beam 不变）；`setDock(bay, i, tier, homeColor, skin, shiny)` 后两个参数可省，skin 有值走 `B.skinPart`（尾翼仍带灰芯柱），DockPart 记 `Skin` / `Shiny` 属性；shiny 在 `B.applyShiny` 做好前忽略。Studio 同步 LF 9711 / 384144197（原 8318 / 240516423），Edit 里用 mars / jupiter 测过 setDock、setHolo 和旧调用都正常，已恢复家园 0 组装舱原状（空位 + 第 1 档全息）。
- **12-11 [美术] M-G3 B.applyShiny 进 Studio**（BuildLib，LF 38043 / 307450328；AssemblyBay 9791 / 702719640）：`B.applyShiny(partModel, level)` 单件后处理，level 1 闪光 = 非发光零件按亮度映射金色梯度 8A5200 → FFC531 → FFE98A（输入亮度先压到 0.25–1，SmoothPlastic、反光 0.15），Neon 改 FFF1B0，贴图 Color3 FFD873 + 透明 0.6；斜 24° 白色掠光环 `ShinyGlint`（SpinFX 2.2）+ 金白闪粒子。level 2 超级 = 亮零件 RainbowFX（RainbowOffset = 高度比例 × 0.85，先填静态彩虹），暗零件珍珠银，贴图白 + 透明 0.6；`ShinyRings` 两道静态彩虹环反向转（不逐帧换色）+ 点光 + 彩色闪 + 星芒；超级燃料舱约 25 个 RainbowFX 零件。重复调用只生效一次（属性 ShinyApplied）。`B.rocket` 按 `eq.shiny` 自动调，并写 `Shiny_<slot>` 属性。AssemblyBay 部件坞不再去掉 ShinyGlint / ShinyRings 的 SpinFX。Edit 里测过 6 种件 × 3 档、整箭、部件坞，已清理。已知：本来就是金色的件（精英鼻锥、尾翼）闪光后变化小，主要靠掠光环区分；火星这类重贴图件闪光偏琥珀。Play 里的动态效果未看。

### 12-11 [美术] U-G1 品级色 + SetUI 构件（已同步 Studio，未保存）
- `OrbitShared.UIStyle`（LF 39604 / 校验 383651289）：R.TIER[6–8] + R.TIER.limited、TIER_GRAD / TIER_INNER / TIER_NAME / TIER_TEXT / VARIANT、R.tierKey、R.card 第 4 参数 variant、R.variant；渐变转动挂在原 RenderStepped 循环（spin 弱表，减弱动态时停）。旧调用 33 种（6 个中文稀有度 + 1–5 级 × own/dim/lock）逐项比对和改前一致。星芒改用 BackgroundGlow（glow.png 在卡上显示成灰方块）。
- `OrbitShared.SetUI`（新，LF 42556 / 293353213）：U-G2 chip / setCard / noneCard / setPopup，U-G3 codexCard / rowTag / colHead / limitedStrip / detail，U-G4 fuseRow / almost / fuseResult / fuseEmpty，SetUI.demo(gui, page)。只管外观，接线归逻辑，接口见文件头。
- 预览：`StarterGui._UIPreview_SetUI`（Archivable = false），三个子 Frame `SetUIDemo_roll / _codex / _fuse`，切 Visible 看；验收后删。卡面模型位用火箭图标占位。
- 12-11 制作人验收 U-G1 / SetUI，预览 `_UIPreview_SetUI` 已删。

### 12-11 [美术] 部件台套装件摆位白模（M-G5，待确认，未保存）
- 建造脚本 `world/25_skinpad_review.lua` = `ServerStorage.WorldBuild.B25_skinpad_review`（LF 9646 / 20822543，一致）→ `Workspace.OrbitWorld._SkinPadReview`，_M23Review 北边（x −42…42、z 342…372），甲板南沿紧贴 M23 甲板，可走到。
- 两组各 4 列 × 3 排，用 `PartPad.buildPad(row = k)` + `setRows` 建，和家园同间距 / 排高 / 卡高：`A_Satellite`（台前右侧 x +3.0、z +3.3 小圆台 + 细支柱，套装件 2.1 格，胶囊在小台上方）、`C_SideBySide`（部件 Display 缩 0.78 左移 1.25，套装件 2.3 格放右 1.25，胶囊在价格卡下方）。每台挂 `SkinOffer` 子模型。
- 套装件用 `RocketKit.part(slot, 3, color, set)` + `B.applyShiny`；胶囊是白模 BillboardGui（R.TIER_GRAD 品级渐变 + 名字 + 价格 + SHINY / SUPER 角标）。
- 摆位定了再写进 `PartPad.setState` 的 `st.skin`（逻辑会删掉 WorkshopView 的 `_TempSkinOffer` 占位）。
- 12-11 本地修：`_SkinPadReview` 的台原来背朝观察者（名牌、部件正面朝后），本地脚本已改成和家园一样台的 −Z 朝玩家（LF 9894 / 527546880），**Studio 里还是旧版，下次时段重跑 B25**。

### 12-11 [美术] RollReveal B 阶段（F-G2 前半，本地写好，未进 Studio、未实测）
- `RollReveal.lua`（LF 40955 / 332259443）：`opts.partShiny[slot][k]`（落定时 B.applyShiny + 金 / 彩虹爆点）、`opts.extras[slot][k] = {set, grade, shiny}` + `opts.onExtra(pad, slot, k, extra)`（部件落定 + `RR.SKIN_DELAY` 0.15 s 弹出，台上 `SkinDisplay` 鼓一下，settleAt 顺延）；`RR.gradeFX[6]` 神话红金爆裂 + 红金流动光柱（高 96）；`RR.superShinyFX` 全屏彩虹闪 +「SUPER SHINY!」（两层字），一次 Roll 最多一次、邻居不做；`RR.shinyFX`；`RR.SKIN_AT` 先按白模 C。
- `SoundBank.lua`（LF 3959 / 151550978）：新增占位 `superShiny`。
- 接口说明在总控共享笔记 `美术_RollReveal_B阶段_接口说明.md`。

### 12-11 [美术] Studio 时段：RollReveal B 阶段同步 + 实测、_SkinPadReview 重跑、熔合炉白模（未保存）
- `RollReveal` 同步，Studio = 本地（LF 40955 / 332259443，Studio 末尾多一个换行）。Edit 实测（C 组台，部件 + 套装件 + 闪光强制组合）：12 台、settleAt 3.47；套装件在各自部件落定 + 0.15 s 弹出，onExtra 按顺序收到 (pad, slot, k, extra)；神话光柱 1 根；两件超级闪光只全屏闪 1 次；两件闪光部件 Display 有 ShinyApplied；无报错。截图看过神话红金光柱和「SUPER SHINY!」两层字。
- `SoundBank`：Studio 版本比本分支新（12-08 m2-art 的狂热音效 feverBoom / whoosh / feverLevel、Bank.level / feverFill），只在 Studio 加了 `superShiny` 一行；本地改为 m2-art 版 + superShiny，和 Studio 一致（LF 4859 / 237468531，不含末尾换行）。
- `_SkinPadReview` 按朝向修正版重跑（B25 = 本地 LF 9894 / 527546880）：名牌、部件正面朝观察者。
- 熔合炉白模 `world/26_fuse_white.lua` = `ServerStorage.WorldBuild.B26_fuse_white`（LF 6327 / 973172016）→ `Home_0._FuseWhite`，位置 L(−26, 0, 33)（世界 −26, 0, 155）：岛在店铺排北端是圆角，x −30 两个角悬空，往里收 4 格后底板全在地板上，不碰任何东西。实测问题：玻璃筒（Glass 0.6）远看几乎看不见，成品要加实一点。
- 测试件都清了（_OrbitSharedTest、_FXFreeze、StarterGui 的 SuperShinyFX、_ShowFX）。
- 12-11 本地：`OddsBoard.OB.DEFAULT` 改成制作人 12-11 定的 49.7 / 32 / 13 / 4.5 / 0.8（只影响建造时的初始牌面）。**待下次 Studio 时段：同步 OddsBoard + 重跑 B06_home_roll**。
- 12-11 制作人定熔合炉放「组装台北侧」：本地 `26_fuse_white.lua` 改成 6 个家园循环，中心 L(33.8, 0, 12.6)（组装舱底座北沿 + 4 格走道），正面朝 −X（家园中心）。**待下次 Studio 时段：删旧 `Home_0._FuseWhite`、跑新 B26、6 个家园逐个核对不悬空 / 不碰东西 / 不挡门和 Build Rocket 交互点**；同时补 OddsBoard 同步 + 重跑 B06（先看 RollArea 有没有逻辑挂的东西）。
- 12-12 Studio 已做（未保存，待制作人验收）：OddsBoard 同步（10901 / 171081053）+ 重跑 B06，家园 0 牌面 49.7 / 32 / 13 / 4.5 / 0.8（邻居简化版本来就没有文字，不显示数字）；RollArea 重跑前确认没有逻辑挂件。B26 同步（6912 / 703931999），旧 `Home_0._FuseWhite`（回收站旁）已被替换，6 个家园各一台，中心世界坐标：0 (33.8, 0, 134.6) · 1 (133.5, 0, 38.0) · 2 (99.7, 0, −96.6) · 3 (−33.8, 0, −134.6) · 4 (−133.5, 0, −38.0) · 5 (−99.7, 0, 96.6)。核对：底板 9 点都在地板上、0 重叠、8 格内唯一邻居是组装舱底座（间距 4.0）、RollArea 很远。注意：熔合炉 ShopPrompt 点离转台 20.2，BUILD ROCKET 的 MaxActivationDistance 是 22，逻辑接熔合炉 Prompt 时要把距离设短（约 8–10），免得两个 E 抢。
- 12-12 熔合炉成品（A-G7b，未保存，待总控代验收）：新 `world/26_fuse_station.lua` = Studio `B26_fuse_station`（11017 / 552931613），6 家园 `Home_k.FuseStation`（标签 FuseStation，每台 173 件，旧 `_FuseWhite` 已删；`26_fuse_white.lua` / `B26_fuse_white` 留作白模记录，别再跑）；新 `shared/FuseFX.lua`（17538 / 907524178）、`client/FuseStation.client.lua`（1331 / 344920396），逐字节一致。闲置动效靠 RocketFX 标签（光柱 / 天线 PulseFX，粉环 / 金件 SpinFX），光点靠 FuseFX.idle。接口说明见共享笔记「美术_FuseFX_熔合炉接口说明.md」。实测：Edit 里 play / 打断（A:false, B:true，只剩 1 份）/ setProduct key 去重 / 演出中排队都过；舱灯峰值 2.7 回落 0.6。
- 12-12 本地：`shared/IndexRocket.lua` 从 m2-art 拷进本分支（原 7228 / 26629801）并扩展：id 可传 Workshop.rocketEq 的 eq 表（套装外观 + 闪光），模板去掉动效标签保持静止（8941 / 777298574）。**待下次 Studio 时段同步**，同步前先核对 Studio 现有版本是否还是 7228 / 26629801。接口说明见共享笔记「美术_IndexRocket_套装卡接口.md」。
- 12-13 Studio：IndexRocket 已同步（同步前 Studio 是 7228 / 26629801；同步后 8941 / 777298574，与本地一致）。Edit 实测：字符串 "3_3_3_3"（lit / lock / collect）照旧；eq 表 火星套装原版 / 闪光 / 超级闪光、原厂 4 档超级闪光都能画，卡里 0 个动效标签；坏 eq 返回 nil。未保存。
- 12-13 SetUI 修复（待总控代验收）：CHOOSE A SET 套装卡的 CHASING、0/4 胶囊只剩空椭圆。原因是 setCard 建好胶囊后把胶囊 ZIndex 抬到 z+6，字还在旧层（Global 层级下被盖住）。pill() 里字的 ZIndex 改成跟着胶囊走（GetPropertyChangedSignal），始终高一层。本地 = Studio 42811 / 229772681，未保存。A06 Play 截图由逻辑代验。
- 12-13 RollReveal 一台一件 + 邻居版（待总控代验收）：本地 = Studio 46379 / 694165375（改前 40955 / 332259443，两边一致）。`RR.ONE_PER_PAD = true`（逻辑看到它就把套装台按 extras[slot][k].replace = true 传）；SKIN_DELAY / SKIN_AT 删掉，套装台和部件台一起转、同一拍落定、在台中央：台转 idle → onExtra → SkinDisplay 鼓 / `_TempSkinOffer` 告示牌像价格卡一样弹出 → 档位爆点 + 品级小爆点 + 闪光；神话（gradeFX[6]）不升彩虹光柱改走红金爆裂 + 红金光柱。settleAt 不再因套装件顺延，和逻辑 `Workshop.revealSettle` 同一算法（4 台基础 1.68 s、带传说 2.13 s 不变）。`opts.neighbour`：不全屏闪、不震屏（局部 shake 包一层，gradeFX 加 o.noShake）；开关 `RR.NEIGHBOUR_MYTHIC_PILLAR`（邻居看神话光柱）、`RR.NEIGHBOUR_SHINY_TAG`（邻居超级闪光 → `RR.shinyTag` 台上 BillboardGui「SUPER SHINY!」2.2 s，MaxDistance 185）默认开，待制作人定。实测：Edit 克隆跑自家 / 邻居两场（settle 2.71 / 2.01，自家全屏 1 次、震 4 次；邻居全屏 0、震 0、小气泡 2）；Play 客户端在 Home_1 跑：邻居全屏 +0、自家 +1，无报错。Home_0 前排台被测试改过状态，已恢复 Idle（homeColor 3bd85c，和后排一致）。**截图没拍成**：Studio 3D 视图 Edit / Play 都渲染成全白（UI 正常），Output 提示 Assistant 插件版本变了、建议重启 Studio。未保存。
- 12-13 RollReveal 兼容逻辑新接口：套装台两种传法都认——新 `opts.partSet[slot][k] = "mars"`（逻辑 `Workshop.revealData`，闪光取 partShiny，品级查 `logic.Economy.SETS[set].grade`）/ 旧 `extras[slot][k].replace`。本地 = Studio 47315 / 156791975（Server 只读核对）。partSet 的 Edit 实测没跑完（Studio 被切进 Play），待逻辑同步后 Play 里确认套装台不出部件模型。未保存。
- 12-13 PartPad 认 st.skin（套装件上台）：
  - `PartPad.SKIN = true`；`setState(pad, { mode = "offer", tier = 光柱档位, skin = "mars", shiny, price, name })` 在台上建 PartsSets 套装件（`P.display(..., skin)`，按 3 档高度建再缩到 FLOAT_H；尾翼配石墨芯），加闪光（`B.applyShiny`），不建部件。
  - 模型仍叫 Display（属性 Skin），所以买下缩小（RR.buy）、幂等、clear 照旧；台的属性 Skin = 套装名。
  - 幂等键里加了 skin 和闪光；部件的 st.shiny 不进键，同一件补加闪光（同一件只加一次）。
  - 套装台光柱直接是常驻标记，揭晓的大特效交给 RollReveal 的品级爆点；sold 不需要 skin。
  - 不认识的套装名：退回部件外观并 warn（PartsSets 现有 mars / jupiter / saturn / uranus / neptune）。
  - RollReveal 配合：`_extra` 找不到 SkinDisplay 时，用带 Skin 属性的 Display；没有临时告示牌时，弹 PartPad 自己的 PriceCard。
  - 本地 = Studio：PartPad 41722 / 306548235，RollReveal 47715 / 450875049。
  - 实测：
    - Edit：offer、重复调用、sold、邻居 lite、闪光部件只换价格都正常。
    - Play：自家未买 → 火星套装件 + 闪光 + 价格卡（SHINY MARS NOSE 2,250），没有临时告示牌；买下 → Sold。
    - 邻居（Home_1 伪造 Activity）：未买的台是套装件 + 闪光，不挂卡；已买的台是 Sold；全屏 UI 0；超级闪光小气泡 1。
    - 没有报错。
  - 未保存。

### 12-13 [美术] SetUI.chip 矮屏固定像素版（CHIP_FIXED，已同步 Studio，未保存）

- `SetUI.CHIP_FIXED = true`。逻辑的 `SetChipLayer` 在矮屏（HUD 高 < 520）设属性 `ChipFixed = (240, 44)`，层缩放 1；PC 为 nil，保持 440×76。
- `SetUI.chip` 内两套尺寸表 `CHIP_L`（PC）/ `CHIP_S`（矮屏）；`fit()` 读 `ChipFixed`，并监听它变化重排。重排范围：底框、描边、星球圆盘、问号、CHASING 小字 12、星名 16、CHOOSE A SET 18、四个槽位 17、4/4 ✓ / NEW 胶囊（高 23、字 14）、红点 12。**不写 Position**，位置和锚点（0.5, 1）归逻辑 `setChipShow`。
- 长星名用 `TextService:GetTextBoundsAsync` 量宽，16 逐级缩到 12，宽度 100 内放下（`TextFits` 在渲染前是 false，不能用）。实测 RED DUNE 16、JUPITER STORM 14、RINGED SATURN 14。
- 说明：胶囊上没有「1/4」字样，进度是四个槽位图标加绿点，集齐后是「4/4 ✓」胶囊（14）。
- 校验：本地 = Studio = 47007 / 903351380。
- Play 设备模拟实测（跳过新手引导，testChase mars）：

| 设备 | 视口 | ChipFixed | 胶囊 | 底边 / HUD 高 |
|---|---|---|---|---|
| Galaxy A06 | 705×338 | 240,44 | 240×44，x 232–472 居中 | 272 / 280 |
| iPhone 7 | 666×374 | 240,44 | 240×44，x 213–453 | 308 / 316 |
| iPhone 17 Pro | 750×381 | 240,44 | 240×44，x 255–495 | 315 / 323 |
| PC（不模拟） | 2222×996 | nil | 440×76，层缩放 1.0，字号同原版 | 864 / 938 |

  都没出屏；A06 上点胶囊能打开 CHOOSE A SET（面板 424×264，顶 8），关闭按钮正常。
- 同时段补了三张 RollReveal 截图：自家套装台（闪光火星 3 件 + FREE GIFT）、超级闪光套装台（揭晓瞬间 + 落定后）、邻居视角（Home_1 用假 Activity，4 件超级闪光、无价格卡）。

### 12-13 [美术] 金币栏「+」矮屏放大到 40（UIStyle R.counter，已同步 Studio，未保存）

- 总控提出：手机横屏上金币栏是 190×44，「+」按 0.78 倍只有 34，低于可点底线 38。
- 改法：`R.counter` 加 `fitPlus()`，监听栏的 AbsoluteSize。栏高 < 52 时「+」固定 40×40、描边 3；否则仍是 0.78 倍、描边 3.5（PC 54 高 → 42，和原来一样）。
- 校验：UIStyle 本地 = Studio = 40252 / 350447534（改前 39603 / 851085531）。
- Play 实测（跳过引导，100K 金币）：

| 设备 | 金币栏 | 「+」 | 数字区右缘 → 「+」左缘 |
|---|---|---|---|
| Galaxy A06 | 190×44 | 40×40，描边 3 | 6 px（「100K」文字到「+」20 px） |
| iPhone 7 | 190×44 | 40×40 | 6 px |
| iPhone 17 Pro | 190×44 | 40×40 | 6 px |
| PC | 250×54 | 42×42，描边 3.5（不变） | 3 px（不变） |

  A06 上点「+」能打开 SHOP（Robux 页）。三台手机复测胶囊：仍是 240×44、居中。没有脚本报错。
- 测试备注：设备模拟时 `user_mouse_input` 的坐标有偏移（按 x 实际 −47、y 实际 +58 落点），要换算后再点；按 instance_path 点窄按钮会点空。

## [美术] 12-13 A 引力弹弓白模验收台 `_SlingshotReview`（feat/rocket-sets-model，分镜 A-T1 v0.2）

- **文件**：`studio/shared/SlingshotDemo.lua` → `ReplicatedStorage.OrbitShared.SlingshotDemo`（21780 / 272965186）；`studio/client/SlingshotReview.client.lua` → `StarterPlayerScripts.SlingshotReview`（432 / 901072927）。只做演示，不接真实飞行，不碰逻辑文件。
- **台子**：`OrbitWorld._SlingshotReview`，`SD.build()` 建（再跑会先删旧的），中心 (-82.5, 0, 280.75)，台面 42 × 46.5，夹在 `_G4Review`（西）、`_M6Review`（东）之间、`_G1Review` 北边，和邻台无重叠；Persistent；61 个零件。
  - 月球（灰球 Ø7，离地 11）、26 块白色虚线弧（160°→330°，R 8.5）、末端 5 块浅绿绿区、青色门环（转 55° 从台前看是椭圆）、白身红头小火箭、3 根引力光 Beam。
  - 前沿 3 个切换台（ProximityPrompt）：1× 月→火（段长 2.34 s）/ 2× 月→火（0.66 s）/ 小行星段；左前说明牌。
- **玩法（客户端）**：站上台面出底部时机条（矮屏 340 × 40，PC 440 × 52），白指针 3.7 s 一轮，门在 3.0 s。鼠标左键 / 触屏 / Space 按住：弧线走过的部分亮青、火箭内收 14%、引力光和月球光晕；松手判定 |差| ≤ 0.15 s PERFECT、≤ 0.4 s GOOD、其余 MISS，按住过门 0.4 s 或不按自动 MISS。
  - PERFECT：门变金 + 爆点 + WARP（本地镜头 Scriptable、FOV 70→92、70 根星线、远处火星），时长 = clamp(段长 × 0.65, 0.45, 1.2)，甩出 0.15 s 固定，其余 43% 冲刺 3×、57% 减速；结束复原镜头。小行星段只放迷你 WARP 0.3 s（闪光 + 爆点 + 尾焰拉长，不动镜头）。
  - GOOD：门变浅青 + 青色爆点 + 「−10%」；MISS：弧线和绿区变灰。
- **验收调试**：客户端把台子属性 `Demo` 设成 `"PERFECT:x2"` / `"GOOD"` / `"MISS:belt"`，直接看某档反馈（只影响本客户端）。
- **Play 实测（PC）**：PERFECT 1× WARP ≈ 1.27 s、2× ≈ 0.49 s（含帧），FOV 峰值 92，镜头复原为 Custom；小行星段迷你 WARP 不动镜头；GOOD / MISS 正常；`_WarpFX` / `_SlingBurst` 无残留；无脚本报错。手机实机触屏和真按键时机**没测**。
- 验收台按规矩留着，等制作人说删再删（连同 StarterPlayerScripts.SlingshotReview）。Studio 未保存。

## [美术] 12-14 弹弓 WARP + 5.2 第 1/3/5/6 条（已同步 Studio，未保存）

> 同步方法：按顺序把共享笔记目录里的 `*_edits.json`（multi_edit 的 old/new 列表，ensure_ascii）套到 Studio，对字节数 / 校验和。下面的数是本地改完后的（LF、去末尾换行）。

| 脚本 | Studio 路径 | 本地 | edits |
|---|---|---|---|
| SlingshotDemo | ReplicatedStorage.OrbitShared.SlingshotDemo | 22611 / 537390285 | sd_space_edits.json |
| FlightShow | ReplicatedStorage.OrbitShared.FlightShow | 46799 / 169622959 | fs_edits.json（底子是 Studio 里的版本 = m2-art 未提交的 12-08 狂热卡帧 / 残影版，已一并拉回本地） |
| FlightCamera | StarterPlayerScripts.FlightCamera | 7721 / 203368703 | cam_edits.json |
| RollReveal | ReplicatedStorage.OrbitShared.RollReveal | 51915 / 459747310 | rr_edits.json |
| PartPad | ReplicatedStorage.OrbitShared.PartPad | 46588 / 561999245 | pp_edits.json |

- **弹弓验收台空格不跳**：Space 改走 ContextActionService（站上台时 `BindActionAtPriority("SlingshotHold", …, High + 10, Space)` 返回 Sink，离台解绑），鼠标 / 触屏仍走 UIS。
- **真实 WARP**：`FlightShow.sling(S, info)`（逻辑 FirstFlight 收到 gate 的第 9 个参数后调 `flight:sling(h)`）。
  - PERFECT 且缩短：WARP 时长 `clamp(info.newLen × 0.65, 0.45, 1.2)`，包络按真实时间（os.clock）：甩出 0.15 s → 冲刺 43% → 减速 57%；白闪 40%（PlayerGui `_SlingFlash`）+ 金色冲击环；`show.slingKick` 0–1 拉满星线 / 星点（×1.6）、尾焰、破风锥。
  - PERFECT 但 `info.belt` 或没缩：迷你 WARP 0.3 s（白闪 25%、小金环、尾焰鼓一下，不出星线、不动 FOV）。GREAT：青色小环。OK / MISS：无。
  - FlightCamera 读 `show.slingKick`：FOV +22、往后拉 10 × O.S；WARP 期间及 FOV 回位前 FOV 缓动速度 14（平时 6），保证下一道门前镜头已收好。
  - 航线仍是逻辑的匀速快放（Rules.showTime），没换成 3× → 1× 速度曲线（总时长必须 = newLen，留到实飞看手感再定）。
- **5.2 第 3 条**（RR.TIERED / P.TIERED）：见 RollReveal、PartPad 文件头。史诗蓄力去掉 `RR.EPIC_PAUSE = 0` → **逻辑 Workshop.revealSettle 的 `tier==4 → +0.3` 要同步改 0**（不改只是购买晚开 0.3 s）。
- **5.2 第 1 条**：PartPad idle 本来就清干净（clear：部件、卡、光柱、点光源；Skin 属性置空）；`RR.buy` 买下后改转 idle（`RR.BUY_IDLE`）。逻辑买下 / 刷新时也传 idle 而不是 sold。
- **5.2 第 5 条**：`PartPad.BOX`（鼻锥 3.0 / 燃料舱 3.6 / 发动机 3.2 / 尾翼 3.0，最长边），P.display 按它等比缩放；RollReveal 的鼓一下回到 s0，不受影响。
- **5.2 第 6 条**：价格卡（大卡、紧凑卡）`st.shiny` 1 / 2 → 左上 SHINY / SUPER 角标 + 金 / 彩虹外光；名字自动去掉 WorkshopView 加的「SHINY / SUPER SHINY」前缀（逻辑可以不改）。
- **5.2 第 4、7 条**：版式 `rocket-sets-art/art/concept/rocket_sets/U-G5_套装件标识_追套胶囊联动_版式.png`，等制作人确认后再做。
- **12-14 进 Studio 同步 + Play 验**（5 个脚本和本地逐字节一致；克隆 require 全过；控制台无报错）：
  - 验收台：站上台按住空格 1.5 s 不跳（高度变化 0）；离台后空格照常跳（7.3 格），CAS 已解绑。
  - WARP：SLING_ON 临时打开，FlightShow 里临时挂调试触发（已删）在真实飞行里调 FS.sling：完整 WARP 0.98 s（newLen 1.5 × 0.65）、迷你 0.3 s；slingKick 到 1；FOV +22 后 3 s 内回位，迷你不动 FOV；白闪建出。**真实掠过门 PERFECT → FirstFlight 调 flight:sling(h) 这一步没跑到**（工具按键时机打不准 PERFECT），留给制作人实飞。SLING_ON 已改回 false（和逻辑的 Economy 逐字节一致）。
  - Roll：揭晓、超级闪光、闪光都无报错；价格卡 SHINY / SUPER 角标 + 外光、名字去前缀；台上显示大小 鼻锥 3.0 / 燃料舱 3.6 / 发动机 3.2 / 尾翼 3.0（闪光件多出闪光装饰件 0.1–0.3）；不再有常驻光柱。
  - **修了一处**：RollReveal 落定时 setState offer 不带闪光，环灯按品级色；逻辑随后传 st.shiny 时 PartPad 走「同一件只换卡」不刷环灯 → 闪光台环灯不亮。改为 PartPad `paintRing()` 在只换卡 / 同 key 时也重刷，RollReveal 落定时带上 `shiny = p.shiny`。复测：闪光台金色霓虹、普通台品级色细线。
  - 买下：现在落到 SOLD（逻辑 offers 还传 sold，等逻辑下一段）；PartPad idle 实测清干净（部件、卡、灯 / Beam / Billboard 全无，环灯回待机色）。
  - 传说 / 神话的矮光柱这两轮没抽到，没看到实物。

### [美术] 12-14 5.2 第 4、7 条（制作人审 U-G5 后的范围；本地已写，未进 Studio）
- 范围：A 价格卡（不加套装色）、C 胶囊三态 + 跳一下 + 价格 /「$」。B 台上标记、D 台前指引都不做，不加套装色。
- **PartPad**（50152 / 298557412，edits `pp_47_edits.json` 8 条，接在上一节 pp_edits 之后；12-14 本地自查修了紧凑卡调用 setRow 时它还没定义的问题——前面加 `local setRow` 声明）：
  - `st.skin` 有值时价格卡第一行换成「行星图标 + MARS SET」（品级字色），卡底 / 边框 / 外光照旧按品级；紧凑卡名字缩到第二行。
  - `st.new = true` → 右上红色 NEW 角标（**逻辑要传**：这件还没拥有时 setPiecePad 的 st 加 `new = true`）。
  - 卡片 key 加上 shiny 和 new，角标变了会换卡。
- **SetUI**（52751 / 189556592，edits `setui_47_edits.json`）：
  - `chip:set(d)` 认 `d.slots[slot].state`：owned 亮 + 绿勾（绿点里加 ✓，所有 SetUI.slots 都有）/ pad 亮 + 白圈脉动 1.0 ↔ 1.15（0.8 s）+ PC 绿底金币价格角标、矮屏（ChipFixed）绿色「$」小圆点 / none 暗。没给 slots 时按 owned。
  - `chip:bump(slots)`：整体上跳 10 px、0.25 s 回落 + 对应槽位弹一下；跳的时候逻辑改了 Position 就以逻辑为准。
  - `SetUI.demo(gui, "roll")` 加第 5 个胶囊演示三态。
- 进 Studio 后要验：require 语法、demo 截图看胶囊三态和角标、Play 里出套装件看价格卡（PC 视图，不开设备模拟）。
- **12-14 [美术] 本地核对**（Studio 在逻辑手上，未进）：pp_47 / setui_47 / rr_nomythic 三份 edits 都能从 Studio 现有版本（PartPad 46588 / 561999245、SetUI 47007 / 903351380、RollReveal 51915 / 459747310）逐条唯一命中、套完和本地逐字节一致；块结构 / 括号自查通过，新代码用到的名字都在作用域里。修 1 处：PartPad 紧凑卡在 setRow 定义之前调用它（会报 nil），已加前置声明并更新 pp_47_edits.json。套完应得：PartPad 50152 / 298557412、SetUI 52751 / 189556592、RollReveal 52133 / 20745589。
- **12-14 [美术] 进 Studio 同步 5.2 第 4、7 条 + noMythicBeam（总控排的时段）**：
  - 三个脚本和本地逐字节一致：PartPad 50152 / 298557412、SetUI 53131 / 145983757、RollReveal 52133 / 20745589；克隆 require 全过；控制台无脚本报错。
  - **SetUI 加修一处**（Edit 里 demo 截图发现）：相邻两个「台上有」槽位的白圈和价格角标叠在一起 → 白圈 1.45 → 1.2（槽距 38 px），相邻都挂价格时后一个抬高一层（Y −5 → −27），中间隔着空槽就复位。setui_47_edits.json 现在 13 条。
  - Play（PC 视图，没开设备模拟器）用 testChase mars + testForceSkin + roll：
    - 价格卡：套装件第一行「行星图标 + MARS SET」，没拥有的挂 NEW；买下鼻锥后那台回 idle、卡消失；再 Roll 出的鼻锥卡没有 NEW，其余三件有。大卡、紧凑卡都建得出来。
    - 胶囊：已拥有 = 绿点 + 勾；台上有 = 白圈脉动 + 价格角标（相邻错层）；没有 = 暗。Roll 落定胶囊上跳 10 px（−74 → −84）后回到 −74。
    - 胶囊在 Play 里 `Visible` 一直是 false：testChase / testForceSkin 不改 maxDest，新存档只到月球、开放套装数 0，胶囊就藏着（总控 12-14 说明：测胶囊先点 TEST 面板 REACH MARS = testDest 2）。逻辑已在 PC 视图真实流程里看到三态和跳一下。
    - 低画质神话光柱：客户端对 Home_1 直接调 RR.play（lite + neighbour + 天王星神话套装件）：传 noMythicBeam 不出 MythicPillar，不传就出。HarborView 真实传参要多人才能触发，单人 Play 没测到。
  - 收工：Play 已停，_ShowFX / 克隆 / 预览已清，相机复位。Studio 未保存，git 未提交。

### [美术] 12-14 U-G5b B 版：追套横幅 + 加大槽位角标（已同步 Studio，PC 视图验过，未保存）
- 只改 **SetUI**：**67109 / 578429060**（Studio 与本地一致）。edits `setui_g5b_edits.json`（全部，从 53131 / 145983757 起套）；进 Studio 后两处修正另存 `setui_g5b_fix1.json`（角标文字不能挂成 Instance 字段 `tag.T`，改存 deco.text）、`setui_g5b_fix2.json`（角标分层）。
- 触发：逻辑现有的 `chip:bump(slots)`（揭晓落定、出了正在追的那套），**逻辑不用改接口**。`SetUI.BANNER = true` 时：
  1. 横幅从上方落下（0.35 s Back）：PC 顶部居中 y 64，900 × 132（4 件时加宽），按屏高 / 1080 缩放（0.6–1）；矮屏（胶囊 ChipFixed）第二行居中 y 72，400 × 52（= Notice 提示条位置）。
  2. 内容：行星图标 +「MARS SET PIECES!」（1 件时 PIECE!）+ 小字「2 pieces you don't have are on the pads」+ 每件一张小卡（品级卡底 + 白边 + 部位图标（闪光 / 超级闪光着色）+ 金币价格 + NEW）。矮屏：标题 + 「TANK + FINS ON THE PADS」+ 部位小圆片，价格看卡。
  3. 停 `SetUI.BANNER_HOLD` = 3 s，点一下提前收 → 横幅缩小 0.25 s，每件一个白色光点（品级色光晕）0.4 s 飞到胶囊对应槽位 → 胶囊跳 10 px + 槽位弹一下。胶囊本身不放大。胶囊不在屏幕上（离开 Roll 区）就不飞，直接收。
  4. 横幅期间这几个槽位的价格角标先不挂，光点到了才出（之后常驻）。再 Roll 一次会打断前一条横幅重来。
- 槽位角标加大：PC 86 × 34（金币 18 + 价格 19 号，绿底白边 + 往下的小尖）；矮屏 38 × 18「1.5K」缩写（`SetUI.fmtK`），不再只挂「$」。
  角标比槽距宽（PC 86 / 38，矮屏 38 / 21），按距离分层：同一层两个角标至少隔 ceil((宽 + 4) / 槽距) 个槽（PC 3、矮屏 2），不够就往上抬（PC 每层 37 px、矮屏 20 px）。PC 4 件全挂 = 0 / 1 / 2 / 0 三层。
- 颜色：深底 + 白边 + 光晕用这套的品级色（火星 = 精英金），角标沿用现有绿；**没用套装色**。
- `SetUI.demo(gui, "roll")` 加了 PC / 矮屏两条静态横幅对照。
- 12-14 Studio 验证（PC 视图，1566 × 964）：require 通过；demo 页 PC / 矮屏静态横幅、三种槽位组合的角标分层截图无叠字。
  Play：TEST 到火星（testDest 2）+ 追火星 + SET ON EVERY PAD → Roll：落定约 2.2 s 横幅落下（4 件时 1044 宽 × 0.84 缩放，居中）→ 停 3.0 s → 4 个光点 0.4 s 飞到 4 个槽位中心 → 胶囊跳 −74 → −84 → −74 → 角标出现。控制台无新报错。
  点横幅提前收：Studio 的模拟鼠标在 Play 里送不进输入（InputBegan 不触发，VirtualInputManager 缺权限），**真点没验**；改为①横幅中心 / 左 / 右三点上方没有任何 Active 或按钮（SetPopupLayer z60 盖在上面但不吞点击）；②另起一份 SetUI 直接调 onTap：0.83 s 收、光点、跳、角标全对，3 s 定时器不重复触发。需要人手在 Play 里点一次确认。
  注意：胶囊只在 flights > 0、已开放套装（maxDest 够）、站在 Roll 区时显示；胶囊没显示时横幅照出、但不飞光点，直接收起再跳。

### [美术] 12-14 胶囊不显示金额（制作人，已同步 Studio，PC 视图验过，未保存）
- **SetUI 64222 / 567539371**（Studio 与本地一致），edits `setui_noprice_edits.json`（7 条，从 67109 / 578429060 起套）。**上一节的加大角标、角标分层全部作废。**
- 槽位价格角标（PC 86 × 34 / 矮屏 1.5K）和「$」小圆点全部删掉，`SetUI.fmtK` 也删了。
- 「台上有、未拥有」= 槽位亮起 + **白虚线外圈**脉动（1.0 ↔ 1.15，0.8 s 一来回），按 U-G5 定稿补成虚线：12 段短线沿圆周摆（UIStroke 不支持虚线）。段长 ≈ 周长的 55%，粗 2.5（矮屏 1.5）。已拥有和没有照旧。
- 横幅小卡里的价格照留。横幅期间这几个槽位先不出虚线圈，光点飞到后才出，同时胶囊跳一下、槽位弹一下。
- 截图里露出半截的 NEW 是胶囊自身的「NEW」状态牌，不是残留：逻辑在 `open > setsSeen`（有新开放的套装没在弹窗里看过）时给 state = "new"，打开一次选套装弹窗就消失；之前被价格角标压住了。
- 验证：
  - demo 页：PC / 矮屏 × 三种槽位组合都没有角标，虚线圈清楚。
  - Play（PC 视图）：Roll 出 3 件 → 横幅（价格在小卡上）→ 3 s → 3 个光点 → 跳 → 三个槽位出虚线圈。全程胶囊上没有角标节点，控制台没有新报错。

### [美术] 12-14 点胶囊直接买：可点反馈 + 确认气泡 + 买成 / 买不成（12-15 已进 Studio 验收，见本节末）
- 只改 **SetUI**：**74546 / 30745889**，edits `setui_chipbuy_edits.json`（6 条，从 64222 / 567539371 起套）。版式：`art/concept/rocket_sets/U-G5c_点胶囊直接买_确认气泡_版式.png`（rocket-sets-art），**等制作人确认后再进 Studio**。
- 接逻辑接口（共享笔记 logic_chip_slot_buy_interface.md；确认流程归逻辑 WorkshopView:tapSlot）：
  - 亮着的槽位（pad，且横幅光点已到）上盖透明按钮 `Hit`（PC 38 × 46，矮屏 21 × 32）→ `ctl.onSlot(slot)`；busy 时不响应。其他地方照旧走整颗胶囊的 onClick。
  - PC 悬停：圈里变亮（0.82 → 0.5）；按下：图标缩到 0.85 再 Back 弹回（触屏同样）。
  - `ctl:confirmShow(slot, price)`：弹出「BUY [金币] 1,500」气泡（绿 R.GREEN + 白边 3 + 往下的尖，PC 高 38、字 19，矮屏高 24、字 13），0.6 → 1 Back 0.2 s。
    气泡挂在胶囊 b 下面，底边在胶囊上沿外 9 px（矮屏 6），所以不挡任何槽位；右沿最多超出胶囊 6 px，再往右就整体左收，尖仍对准槽位。胶囊层被逻辑缩放时按比例换算。
  - 点气泡 → `ctl.onConfirm(slot)`。`ctl:confirmOk` 缩一下再收；`ctl:confirmCancel` 直接收。`ctl.bubble` = 气泡本体（在 chipLayer 里，逻辑判断「点别处」自然算在里面）。
  - `ctl:busy(slot, on)`：图标半透明 0.55、圈不亮、不响应。
  - `ctl:bought(slot)`：图标复制一份，0.6 s 二次贝塞尔弧线（先放大 1.5 倍再缩到 0.6）+ 白光，飞向 `ctl.bagTarget`（逻辑可给），默认找同一 ScreenGui 里的 TilePARTS / TileBAG；到了放一圈白光，槽位弹一下。找不到目标就往左上飞走。
  - `ctl:failed(slot)`：图标变红 + 左右抖 0.25 s，再恢复。
- demo 页第 5 颗胶囊挂着发动机的确认气泡（Edit 里看版式用）。
- 进 Studio 要验：require；demo 气泡；PC 视图 Play：悬停、第一下出气泡、第二下买成（飞向 PARTS）、钱不够买不成（抖）、3 s 不点自动收、点别处收。注意 Studio 模拟鼠标进不了 Play，悬停和真实点击需要人手点。
- **12-15 进 Studio**：SetUI 套 chipbuy（74546）后再套 fix1 → **74753 / 12022981**（edits `setui_chipbuy_fix1.json`）。
  - fix1：逻辑在请求期间会把 HUD 磁贴（TilePARTS）藏一下，bought 调用时还没显示回来，原来按 Visible 判断就走了兜底方向（往左上飞）。改为不看 Visible、落点每帧实时取磁贴位置，落地光圈只在磁贴可见时放。
  - require、demo 页正常。PC 视图 Play（逻辑 buySlot 已接通，`user_mouse_input` 用 instance_path 点击在 Play 里能进游戏）：
    第一下出「BUY 1,500」；3 s 超时自动收（3.00 s）；点别处（金币栏）收；钱不够：busy 半透明 → 气泡收 → 图标红 + 抖；
    点气泡买成：扣 1,500、图标飞到 PARTS 中心 (51, 526) 放白圈、槽位变已拥有；第二下点同一槽位也能买成；
    连点（气泡 3 下 + 槽位 2 下）只扣一次。悬停圈变亮（0.82 → 0.5），按下缩 0.85、松开回 1。控制台无新报错。
  - 已知行为（不是 bug）：买成后槽位变已拥有、透明按钮隐藏，此时再点那个位置落到整颗胶囊上，会打开 CHOOSE A SET。
  - 测试注意：testDest 要在拿到快照（rev）之后发，否则不生效，胶囊因 maxDest = 0 不显示。


### [美术] 12-15 U-G5d B：胶囊加宽、槽位放大（已进 Studio 验收，见本节末）
- 制作人选 U-G5d **B**（版式 `art/concept/rocket_sets/U-G5d_胶囊槽位放大_两种改法_版式.png`，rocket-sets-art）。只改 **SetUI**：74753 / 12022981 → **75561 / 818387986**，edits `setui_g5d_edits.json`（12 条）。
- PC：胶囊 440 → 520 × 76；槽位 30 / 槽距 38 → **42 / 56**，右距 20；文字区不动（星名 80–280，槽位 290–500）。
- 矮屏：逻辑的 CHIP_SHORT 240 → **320 × 44**（逻辑改 WorkshopView）；槽位 17 / 21 → **28 / 42**，右距 10（文字 46–146，槽位 156–310）。**逻辑没同步 320 前，矮屏槽位会压到文字**，两边要一起进 Studio。
- 虚线圈 1.2 → 1.15 倍（PC Ø48、圈间隙 8；矮屏 Ø32、间隙 10）；点按区 = 槽距 × 胶囊内高（PC 56 × 64、矮屏 42 × 44），相邻刚好挨着、不重叠。
- 胶囊上的绿勾 0.38 → 0.32、挪到格子右下外沿 (1, 0.95)，只在胶囊的 fit 里改，CHOOSE A SET 卡和横幅的 SetUI.slots 不受影响。
- 确认气泡、横幅光点、买成飞 PARTS 都按格子实时位置算，不用另改；跳一下不变。
- 进 Studio 要验：PC 视图（槽位、气泡、横幅光点落点、买成飞 PARTS）；A06 横屏模拟（胶囊挡不挡摇杆 / 跳跃键、槽位点不点得准），测完关回电脑视图。
- **12-15 进 Studio**：SetUI 同步后 = 本地 75561 / 818387986（WorkshopView 是逻辑的 88431 / 231711269，CHIP_SHORT 320 × 44）。require、Edit 预览（PC / 矮屏、气泡、长星名 RINGED SATURN）正常。
  - PC 视图 Play：胶囊 520 × 76（x 523–1043）；横幅光点三颗落在槽位中心 834 / 946 / 1002；点按区 56 × 64；尾翼气泡尖对 1002、右沿超出胶囊 6 px、底边在胶囊上沿外；买成飞到 PARTS (51, 526) 放白圈；绿勾 13 px 在格子右下外沿。
  - A06 横屏模拟（705 × 338，HUD 280 高）：胶囊 320 × 44，x 192–512、y 228–272。跳跃键 x 610–680（离胶囊右沿 98 px），摇杆起点 x 29–103（离左沿 89 px），都没挡。
    动态摇杆的感应区（x −100–282）和胶囊左段（圆盘 + 星名）重叠 90 px，以前 240 宽时也重叠 50 px；点在胶囊上会被按钮吃掉，不会起摇杆，槽位全在感应区外。
    点按区 nose 342–384 / engine 426–468 / fins 468–510，相邻刚好挨着；触点落在哪格就触发哪格（442 → engine，493 → fins）。尾翼气泡尖对 488、右沿超出 6 px、y 198–222（胶囊顶 228）；点气泡买成，飞到 A06 的 PARTS (26, 126)。
  - 测试注意：设备模拟下 `user_mouse_input` 的 x 坐标会被缩放约 0.91（按 instance_path 点会偏到左边一格），要按比例反算原始坐标；这是工具的问题，不是游戏的。设备要在进 Play 之前设，并且先 SetDevice 再 SetOrientation。
  - 测完已 StopSimulation 回到电脑视图。控制台无新报错。

