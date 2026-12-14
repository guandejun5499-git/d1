# Claude 交接笔记 · Orbit Roll（D1 火箭发射）

> 更新：2026-11-30　｜　接手的 Claude / 会话先读这份，再按需读 `docs/` 里的详细文档。
> **12-14 第 6 次换账号：最新状态、协作规则和开场提示词以 `docs/HANDOFF_12-14.md` 为准。**
> **11-30 换账号交接**：M2 分设计 / 逻辑 / 美术三个会话并行，各自的工作目录、分支、进度和开场提示词见 `docs/HANDOFF_SESSIONS.md`。
> 回复用户一律用**中文**。用户是**制作人**；Claude 分三个会话：**总控 / 主策**（主目录）、**逻辑**、**美术**（Roblox 美术总监：场景、模型、演出、UI 外观）。身份和权限见 **`docs/D1_团队角色与权限.md`**（12-10 制作人定），开工前必读。

---

## 1. 用户的长期规则（必须遵守）

1. **相机复位**：每轮只要动过场景，本轮**最后一次** Studio 调用必须是
   `workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed; task.wait(1)` 并返回这个值，save_place 之后也一样。
2. **大改先给方案或白模**，用户确认后再做。**UI 设计**（12-08）：先草图 → 再版式（可视化原型）→ 制作人确认后才进 Studio，详见 `docs/Roblox制作规范与常见问题.md` 第 8 节第 9 条。
3. **只在用户说「保存」时才保存** Studio 场景。
4. **验收台不删**（`_PartsReview`、`_P0Review`、`_PaidBrackets`、`_DroneReview`），等用户说删再删；`P1Demo` 脚本和 Workspace 属性 `P1Demo` 同理。12-03 用户补充：验收台要保证 **Play 模式下玩家能走到**、内容不隐藏；发布前由用户安排统一取消。
5. **规则改动按顺序同步**：设计方案 → 原画。Web Demo 11-30 起**不再同步**，停在现有版本作历史参照。
6. **Studio 改动要回写本地**：`studio/` 下的脚本和 Studio 里逐字节一致；同时更新 `docs/HANDOFF_STUDIO.md`、`docs/SESSION_NOTES.md`、`docs/3D制作计划.md`。
7. 提交 / 推送只在用户要求时做。
8. **验收和决策归制作人**（12-10）：总控只有在制作人明确说移交时才能代行，范围只限说到的那件事；逻辑、美术没有验收权和决策权。没移交时只能说「待验收」「建议通过」。详见 `docs/D1_团队角色与权限.md` 第 6 节。

## 2. 项目结构

| 位置 | 内容 |
|---|---|
| `studio/shared/` | → `ReplicatedStorage.OrbitShared`：建造库、火箭 / 支架 / 门等运行态资产、所有演出模块（AssemblyShow、RollReveal、LaunchShow、FlightShow、CatchShow、CrashShow、JupiterReveal、VisitorShow、ShowFX）、UIStyle、SoundBank、`logic/`（Rules、Workshop、Network） |
| `studio/client/` | → `StarterPlayer.StarterPlayerScripts`：FirstFlight（首飞 HUD 主循环）、FeverFX、IgnitionGauge、FlightCamera、WorkshopView、HarborView、RocketFX、Visitors、Meteors |
| `studio/server/` | → `ServerScriptService`：FirstFlight.server、HomeSession、Profiles（Codex 的服务器逻辑） |
| `studio/world/` | 场景建造脚本 01–13；Studio 里在 `ServerStorage.WorldBuild.B0x_*` 各有一份同内容 ModuleScript |
| `default.project.json` | Rojo 映射（上面三个目录） |
| `web-build/index.html` | Web Demo（表现和数值的参照） |
| `docs/` | 设计方案、3D 制作计划、HANDOFF_STUDIO（技术细节最全）、SESSION_NOTES（时间线）、P1_完成总结、LOOP1_逻辑开发清单（给 Codex） |

Studio 场景：「D1-火箭发射」，placeId 104365800097917，Team Create。

## 3. 进度

- **P0**（第 1–11 项，运行态资产）：用户已验收（`3D制作计划.md` 里第 1–11 行还写着「待验收」，可以顺手改掉）。
- **P1**（第 12–21 项，阶段一演出）：11-26 全部验收通过并已保存。
- **P2**：暂停。
- **Milestone 2**（11-30 方向定稿）：见 `docs/D1_Milestone2_设计方案.md` v0.3，包括 6 星直飞、Roll 幸运 / 点位（隐藏式部件区）、抽蛋机器人、出售、图鉴、星鲲巡游、Robux 预留。下一步是经济数值表，然后是部件区白模。
- **Loop 1 首飞逻辑**：Codex 做的多家园版本已导入（commit b933239）。
- **11-27 本人重做（待用户验收）**：
  - 新模块 `FeverFX` 重做轨道狂热：三连闪屏、彩虹标题、随鼓点跳动的边框 / 速度线 / 色调、星球和火箭光晕、徽章、PERFECT 爆点、退出提示。
  - `UIStyle` 重写为夜空玻璃 + 霓虹渐变胶囊按钮，`IgnitionGauge` 重做，FirstFlight 和 WorkshopView 改用新样式。
  - 已同步 Studio，Play 跑通首飞、无报错。**狂热没在真实飞行里看过**（首飞只有一圈），需要用多圈组合连续两次 PERFECT 验证。
  - Studio **未保存**；git **未提交**。工作区里还有其他会话留下的未提交改动（HomeSession、Rules、Workshop、FlightShow、OrbitGate、FlightCamera 等），是在它们基础上继续改的，提交前和用户确认归属。
  - 详见 `docs/HANDOFF_STUDIO.md` 第 17 节。

## 4. 待办 / 待用户决定

1. 用户验收狂热和新按钮；狂热实飞验证。
2. 点火蓄力已改为 1.6 / 0.9 / 0.9 s 并同步到设计方案（Web Demo 不再同步）。
3. ~~判定窗口按秒数放宽~~ → 11-30 用户决定放宽：完美点火 **75–95%**（约 0.32 s）、彩虹区 **78–93%**（约 0.135 s），设计方案已改；`Rules.lua` / `IgnitionGauge.lua` 由逻辑会话改。
4. ~~维修无人机原画 E1 待补~~ → 11-30 用户决定**去掉公用维修无人机**：坠毁由自己的机器人修、只给保底金币，月球蛋 200 首航后就能抽（M2 设计 v0.4、经济表 v3.1）。Studio 里的无人机模型和 `_DroneReview` 等用户说删再删。
5. 验收后清理验收台和 P1Demo（等用户说）。
6. 公共商店内容待商业化设计（家园左侧 3 个店位已分配：出售店、机器人蛋台、Robux 礼包）。
7. M2：经济数值表 v2 已出（`docs/D1_M2_经济数值表.md`，脚本 `tools/economy/m2_economy.py`；金币体系「几百 → 1M」、掠过门跨星狂热），v3 规则全部确认（含掠过门给金币），设计方案正文已更新 ；M2 逻辑由 Claude 自己做（用户 11-30 决定，不交给 Codex）：`docs/M2_逻辑开发清单.md`（T1–T13，阶段 A–E）；美术清单：`docs/M2_美术制作清单.md`（原画 A、场景 S、模型 M、特效 F、UI U）；**M2 分逻辑会话和美术会话同时推进，文件归属和并行规则见美术清单第 8 节，开工前必读** → 再交 Codex 接 Rules；然后是部件区白模（第 1 排降低 + 后 3 排阶梯）；Web Demo 不再同步（11-30 用户决定）。

## 5. Studio MCP 工作方法

- **studio_id 会变**（Studio 重开后），先 `list_roblox_studios`。最近一次：`d9425898-3791-4152-a392-c15dafab559b`。
- 改脚本：本地用 Python 做精确替换并导出 edit 列表 → `multi_edit` 同步到 Studio → 比对字节数（本地 `wc -c` vs Studio `#Source`；本地文件多一个末尾换行属正常）。新建脚本用 `multi_edit` + `className`；整文件替换就先在 execute_luau 里 Destroy 再新建。
- 中文 JSON 用 `ensure_ascii=True` 导出；Windows 上 Python 打印中文要设 `PYTHONIOENCODING=utf-8`。
- **模块缓存**：Edit 里测试时把 `ReplicatedStorage.OrbitShared` 克隆到 ServerStorage 再 require 克隆件；建造脚本 `ServerStorage.WorldBuild.B0x_*` 同样克隆后 require、再删克隆。
- **Edit 预览 UI**：把 ScreenGui 放进 StarterGui 截图；Edit 里 RenderStepped 也在跑（动画会继续走），要定格就断开连接后手动调 update。预览完删掉（命名 `_UIPreview` 之类、`Archivable = false`）。
- **Play 测试**：`screen_capture` 拍不到客户端视角，只能读状态；`execute_luau`（Client）里 require 到的是另一份模块实例，拿不到正在运行的模块状态（VisitorShow 为此在 Studio 里留了 `workspace._VisitorDebug`）。
  可以用 `character_navigation` / `user_keyboard_input` / `user_mouse_input` 驱动真实流程；在后台 `task.spawn` 采样 HUD 写进 Workspace 属性再读。注意空格既是点火也是跳跃，发射台旁的 E 会被升级牌的 Prompt 抢走（站到台的 +X 侧）。
- 首飞位置（家园 0）：组装舱转台 (33.8, 1.45, 115.5)，发射台 FlameHole (0, 1.56, 96)。

## 6. 踩过的坑（改相关代码前先看）

> 完整版（Z-fighting、发光过曝、UI 按钮、性能 / 面数预算、Game Pass、交付检查清单）见 **`docs/Roblox制作规范与常见问题.md`**，新坑往那里补。

- **嵌套模型轴心**：逐个零件摆位后嵌套 Model 的 WorldPivot 留在原地，SpinFX 会绕错误点转 → 演出收尾要把嵌套轴心放回（AssemblyShow / CrashShow 已处理）。
- **StreamingEnabled**：客户端要 WaitForChild 兜底；木星模型已设 Persistent。
- **木星锁定原色**存在零件属性 `LockedColor` / `LockedT` / `LockedSize`，JupiterReveal 从属性取，别删。
- **R15 访客**：`CreateHumanoidModelFromDescription` 生成的关节是 AnimationConstraint，客户端改不动 → 建造时换成 Motor6D 并删 Animator；新版 R15 身体件即使 CanQuery = false 客户端射线也会命中，射线要排除访客模型。
- **UI**：同一个 TextLabel 上同时有 UIGradient 和 UIStroke，文字会消失（彩虹字做两层）；CanvasGroup + UICorner 的裁切在编辑器里不可靠（按钮改用多层胶囊 Frame）。
- 引擎自带可用贴图：`rbxasset://textures/ui/InGameMenu/BackgroundGlow.png`（白色径向柔光）、`rbxasset://textures/glow.png`（星芒）、`rbxasset://textures/ui/btn_newWhiteGlow@2x.png`（圆角卡片）。
- `ShowFX.shake` 按到角色的距离衰减（90 格外不震）；飞行中要全力震就把震源位置传角色自己的位置。
- Edit 模式不跑 Tween 和物理；`FX.ring` 等特效在 Edit 里会生成到 `_ShowFX`，测完要清。
