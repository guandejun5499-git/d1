# Session Notes · Roblox Rocket-Launch Game (Project D1)

Sessions on 19–23 November 2026. This file collects everything discussed, in order, with the decisions that came out of each step. The full, current game design lives in `火箭发射游戏设计方案.md`.

## 12-07–12-08 · 总控决策

- 12-07 总控：8 个 PR 由 Codex 依次合并到 main（27528cd）。用户新提 W1 组装舱面板改为 Build Rocket（逻辑，feat/build-rocket-ui）与 W2 新手引导地面箭头（美术，feat/tutorial-arrows）；W1 预览经多轮反馈（悬停浮窗、只列已拥有、缺件槽高亮、全息火箭、参考图比例）用户验收通过，逻辑开始写正式代码；W2 箭头预览（V 形白 + 青、悬浮腰部、半透明、后仰 30°）待用户验收。设计方案已加 12-07 条目。
- 12-07 总控：新增两份方案（均待用户后续安排）。`docs/D1_商业化设计方案.md` v0.1 草案：通行证 + 新手礼包 + 按进度金币包为主，首发不做付费抽奖，待用户定价格和上线时机。`docs/D1_开场演出脚本.md` v0.2：用户定稿 10 秒开场（救生艇撤离核战地球 → 教授 → 星鲲眨眼 → 递头锥「来，装上它」），**方案保留，后续再制作**；开工时新手引导第 1 步要改成鼻锥槽留空、玩家亲手装头锥。

- 12-08 总控：开场演出脚本追加方案 2（9 秒，回收架教授接火箭、假发飞走、递扳手「下一架，你来造」），与方案 1 并存待用户选定。UI 设计流程定为草图 → 版式 → 确认后进 Studio（规范 8.9）。

## 1. Context

- Independent Roblox developer. Projects mentioned: a "+1" incremental game, and the rocket-launch game this folder is about.
- Rocket game concept: world layout inspired by *Mine a Planet*, core loop inspired by *Steel Fighters* (roll parts → assemble → the flight replaces combat → earn → upgrade → fly again).

## 2. General advice covered

**Indie development on Roblox**
- Ship a small playable loop early and iterate on live data; day-1 and day-7 retention matter most for discovery.
- Nail the first five minutes: a satisfying upgrade within ~30 seconds and a visible next goal at all times.
- Treat icon, thumbnail and title as part of the game (click-through rate drives discovery).
- Technical foundation: server-authoritative logic, robust saving (DataStore with session locking such as ProfileService), big-number handling, mobile-first UI.
- Monetization designed into the game: boosts, convenience (auto features), cosmetics; keep the free experience fun.
- Plan for live-ops (regular updates, events, codes); use the DevForum, Discords and YouTubers in the genre; check current payout and DevEx terms on the Creator Hub.

**Discord server for the game**
- Start with 8–12 channels: welcome/rules, announcements, update log, general, showcase, codes, suggestions (with vote reactions), bug reports (pinned template), help; 1–2 voice channels; private mod and dev channels.
- Use roles and permissions, verification (Roblox account linking), AutoMod and short rules; post regularly yourself.

**Preparing to build a Roblox game from scratch**
- Accounts and tools (Roblox account with 2-step verification, Roblox Studio, Creator Hub).
- Learn Luau and the client-server model; define the concept and study 3–5 games in the genre; scope aggressively.
- Plan systems, folder structure and version control; set up saving, server authority, mobile UI and analytics early.
- Check Creator Store assets for malicious scripts; read Community Standards and monetization rules; prepare icon/thumbnail/description and a post-launch plan.

**Trending Roblox games (snapshot, November 2026)**
- Top by live players (Nov 18): Steal An Egg, Brookhaven RP, Adopt Me!, Throw Food For Animals, Murder Mystery 2, Hyper Realistic Ragdoll.
- Fastest-growing new games (early Nov): DONT SPLASH, Break and Steal an Egg, Cat Battles, Turbo Soccer, RoWorld, Sell Fries!, Backseat Rally, Fake an Egg, Kukirin Life, Bike Universe.
- Trends: "+1" incremental games launching in a cluster with very high like ratios; steal-and-collect loops; ragdoll physics; one-line hooks.
- Sources: [GGRecon · 30 of Roblox's 99 top games didn't exist before October](https://www.ggrecon.com/articles/roblox-top-games-didnt-exist-before-october/), [GGRecon · The 10 fastest-growing new Roblox games (November 2026)](https://www.ggrecon.com/articles/fastest-growing-new-roblox-games-november-2026/)

## 3. Design feedback on the rocket concept

- Keep "preview → verify": the preview must be deterministic and the flight must deliver it. Compute results on the server; play the flight back visually rather than with physics.
- Give each part type a distinct job and real trade-offs, keep early flights short, define the orbit-bonus rule precisely, plan coin sinks, make the maiden flight the showpiece, use planets as the progression axis, keep the demo small.
- Upgrading the roll system: tier unlocks, luck, extra slots, speed/batching, pity, part locking; keep roll upgrades, rolls and frame upgrades doing different jobs.

**Why the first demo felt flat, and the fixes (all implemented)**

| Problem | Fix |
|---|---|
| No uncertainty in the flight | Preview is the guaranteed floor; timing skill adds the ceiling |
| Nothing to do during the flight | Ignition timing, BOOST at each gate, star shards, landing catch |
| Small, linear rewards | Combo per lap, multiplicative bonuses shown on screen |
| Upgrades change one number | Four part slots with mass and stats; visible changes on the rocket |
| Payoff happens off-screen | Coin pops per lap, counting tally, coins flying into the counter |

## 4. Build history

| Version | What changed |
|---|---|
| 2D web prototype | Roblox-style side view: roll (with reveal and comparison), 3 slots × 3 tiers, assemble, ignition timing, gate BOOST, catch landing, tally; Moon and Jupiter |
| 3D v1 | Three.js world: hex home plot per the design doc, plaza and five NPC neighbour plots, blocky avatar (WalkSpeed 16, JumpPower 50, gravity 196.2), proximity prompts, player list, mobile thumbstick and jump, tutorial arrow |
| 3D v2 | Glass assembly bay with staged part drops, sparks and clang; fourth slot (fins); Δv performance model; Jupiter reached only by the right combination |
| 3D v3 | Ignition camera moved off the assembly-bay side; low angle; push-in while holding; avatar hidden if it blocks the shot |
| 3D v4 | Perfect landing rework: catch zone column on the pad, slow motion, catch arms that open and snap shut, shockwave, hit stop |
| 3D v5 | Best-build testing shortcut; Jupiter payout raised from 35 to 60 so the best Jupiter build out-earns the Golden-Nose Moon build |
| 3D v6 | Jupiter unlock cinematic (shield shatters, rings appear, unlock card); star shards with gate supercharge; tips; global effects (speed lines, vignette, flashes, glows, ring pulses, meteors, light pillars, flying coins) |
| 3D v7 | Jupiter chase camera; Jupiter rings moved inside the orbit |
| Web package | Standalone `index.html` (3D) and `prototype-2d.html`, README with hosting steps, zipped |
| 3D v8 | Stage-1 features: Super Launch (overcharged ignition, ragdoll shockwave), Orbit Fever, Consecutive Catches, Spectacular Crash with repair drone; three visitor NPCs; new tips |
| 3D v9 | New home layout (spawn in the centre facing the pad, assembly bay on the right, frame board beside the catch arms, tower behind the pad); the Part Roller is replaced by a Roll button and one part pad per slot: one roll = 4 parts for 50 coins, per-pad pity (10 rolls, a random 1–2 due pads guaranteed Elite per roll), 4-card result panel with a preselected best loadout |
| 3D v10 | Backpack and staging: free Roll with a 10 s cooldown; each pad shows one part with a price (Basic unlimited, never sold); bought parts stack in the backpack by count; parts are staged from the backpack into the bay's four slots (✕ returns a part) and only Assemble builds the rocket; the rocket on the pad stays flyable until a new one is assembled; star bonus removed; backpack button in the HUD; save key bumped to v3 |
| 3D v11 | Roll button cooldown removed (input only locked during the ~1.2 s reveal); part-pad labels now show name, rarity and price above each part. Art: C2 mechanical assembly bay and C1 part pads (no display cage, BillboardGui cards) finalised on the design canvas |

| Roblox 任务一（11-24） | 在 Studio Place3 里用 MCP 生成整体场景氛围与布局（白盒 + 氛围），脚本存于 `studio/world/01_atmosphere.lua`、`02_islands.lua`、`03_planets.lua`，均可重复运行。详见下方「Roblox 场景 · 任务一」 |

**Best build:** Aero Nose + Mega Tank + Plasma Engine + Swept Fins → Δv 1,107, Moon ×1 → Jupiter ×2, about 286 orbit coins before bonuses. 8 of the 81 builds reach Jupiter.

## 5. Files in this folder

| Path | What it is |
|---|---|
| `docs/火箭发射游戏设计方案.md` | Current design document (updated 23 Nov) |
| `docs/archive/火箭发射游戏设计方案_v1_2026-11-19.md` | The original design document, for reference |
| `docs/SESSION_NOTES.md` | This file |
| `web-build/index.html` | 3D game, runs in a browser (needs internet on first load for three.js and fonts) |
| `web-build/prototype-2d.html` | 2D prototype |
| `web-build/README.md` | How to run locally, host online, controls and testing tools |
| `orbit-roll-web.zip` | The web build zipped, ready to upload |

Online copies (private to your claude.ai account until shared): [Orbit Roll 3D](https://claude.ai/artifact/WyERH5gsU9Xb8hGEzh62BM) · [Orbit Roll 2D](https://claude.ai/artifact/Jgy8tYro7NfkLV3XZX1cSR)

## 6. Two-stage plan (decided 23 Nov)

High-impact features were brainstormed and split into two stages. Full specs are in the design document.

| Stage | Features |
|---|---|
| Stage 1 · Demo validation | Super Launch (M), Orbit Fever (S–M), Consecutive Catches (S), Spectacular Crash (M) · **implemented in 3D v8** |
| Stage 2 · Full production | Engine Test-Fire (S), Jackpot Comet (M), Slingshot Finale (M), Firework ×10 Roll (M), Forge Fusion (M–L), Server-Wide Moments (Fleet Launch, Jupiter Storm, Planet Flag) |
| Not yet scheduled | Booster Separation, Supernova Rebirth, Overburn, Moon chase camera, more planets |

Stage 2 also covers the Roblox port: server-authoritative rolls, Δv and payouts; deterministic flight playback; DataStore with session locking; real six-player servers; odds disclosure for paid rolls; mobile-first testing.

## 7. Roblox 场景 · 任务一（2026-11-24，待用户验收）

在 Roblox Studio 已打开的 Place3（未保存到云端）中，通过 Roblox Studio MCP 直接生成。所有对象在 `Workspace.OrbitWorld` 下（`Islands`、`Planets`），天空素材在 `ServerStorage.WorldAssets`，原默认 Baseplate 已移到 ServerStorage（未删除）。

**布局参数**（广场中心为世界原点，顶面 y = 0）

| 项目 | 值 | 说明 |
|---|---|---|
| 广场 | 六边形外接半径 46，淡紫灰凸点地面，金色边 | 中央 Ø18 圆台（日后放火箭雕塑 / 活动），六个角各一座光柱底座 + Beam 光柱（青 / 紫 / 粉） |
| 家园 | 六边形外接半径 42，中心距广场 **94**（Web Demo 为 110） | 家园 k 在角度 k·60°，玩家自家（绿）为 k = 0，中心 (0, 0, 94)，本地 −Z 朝广场，与设计方案的家园坐标表一致 |
| 连桥 | 长 ≈ 17.8，总宽 22（护栏内净宽 ≈ 20.2），广场端护栏外撇 32° | 满足「净宽略大于通道长度、靠广场一端稍微放宽」；Web Demo 的 14 宽 × 33.8 长不满足这条，所以缩短了中心距 |
| 相邻家园间距 | 平边相对，空隙 ≈ 21.3 | 开敞星空 |
| 地台结构 | 凸点顶面 → 家园色边（SmoothPlastic）→ 霓虹细线 → 侧壁 → 五层错角阶梯岩体（Slate）+ 碎石 + 发光晶体 | 每家背面平边中点有一根家园色光柱，从广场能分辨各家 |
| 出生点 | 玩家家园本地 (0, −5)，朝 −Z | SpawnLocation 已设为透明薄片 |
| 月球 | 中心 (−50, 190, −60)，r 28，环形坑朝玩家家园，虚线轨道 + 一个金色轨道门预览 | 位置沿用 Web Demo（相对广场） |
| 木星 | 中心 (170, 400, −220)，r 72，条带 + 大红斑，整体压暗 22%，ForceField 紫色护盾 + 「🔒 木星 · 已锁定 / 需要 Δv 900 的组合」标签 | |

**氛围**：Bloom 0.7 / 28 / 1.6，ColorCorrection 饱和 +0.12、对比 +0.08；紫色星云天空盒（Creator Store「Purple Nebula Space Skybox」，作者 Zalthen，纯 Sky 实例，无脚本；备选 `SpaceSky_Alt`）；家园上空漂浮光点粒子。

**与美术方向的偏差（需确认）**
- **ClockTime 改为 14.5，而不是 0。** Roblox 在夜间会隐藏自定义天空盒（实测 ClockTime 0 时天空全黑），所以用白天时段 + 隐藏太阳 + 紫色环境色偏来做「深紫星空」。
- **不加 Atmosphere。** 白天时段的大气会把星云天空冲成灰雾。
- **Lighting.Technology**：当前 Studio 已经移除这个属性，改为 `LightingStyle`（Realistic / Soft）+ `PrioritizeLightingQuality`。本场景保持 LightingStyle = Soft（阴影柔和，适合玩具风）并勾选 PrioritizeLightingQuality，相当于原来的 Future 质量。
- 家园与广场中心距从 110 改为 94（见上表），**用户 11-24 已确认**，ClockTime 方案也已确认。待同步设计方案「3D Demo 的实现」一段和 Web Demo。

**第二轮调整（截图验收后）**
- 地面改为更浅的淡紫灰（家园 #DEDBF0、广场 #C9C5E6），环境光改为偏灰的淡紫（OutdoorAmbient #8E88B4、ColorShift_Top #E4DCFF），之前整片地面被染成饱和紫。
- 凸点贴图透明度 0.72（更实会读成棋盘格）。
- 广场光柱压到 50 高：原 170 高时，从家园抬头看会直戳月球。家园色光柱柔光收窄。
- 木星「已锁定」标签挪到星球下方，原来在上方会压住星球。

**状态**：用户已把场景保存到 Roblox（现名 Place4，Team Create，版本 3）。Lighting.Technology 由用户手动设置。截图在 Studio 窗口切到前台后恢复正常。

**第三轮调整（用户反馈自发光太多、晃眼）**
- 护栏端头、岩体晶体不再用 Neon。地台边下方的霓虹细线一度改为不发光，用户随后要求保留，已恢复 Neon。
- 光柱：Beam LightEmission 1 → 0.5，主光亮度 3 → 1.2，起始透明度 0.15 → 0.45；外层柔光亮度 0.6、透明度 0.88 起。
- 光柱底座灯环与广场中央圆台光环：Neon 加 0.45 透明度，PointLight 亮度降到 0.7。
- Bloom 参数（0.7 / 28 / 1.6）未改。现在 Neon 只留在：地台边下方细线、光柱灯环、圆台光环、月球光晕、轨道虚线与轨道门、木星护盾外光。

## 8. Roblox 场景 · 任务二：玩家家园（2026-11-24，待用户验收）

按家园布局图（B1）和原画 C1 / C2 / D1 在玩家自家（Home 0，中心 (0, 0, 94)）生成全部设施，对象在 `Workspace.OrbitWorld.Homes.Home_0`。家园本地坐标 = 设计方案「家园设施坐标」表，−Z 朝广场。

**脚本**（`studio/world/`，均可重复运行，按家园编号 K 生成，改 K 即可给邻居建）
- `lib/BuildLib.lua`：建造工具 + D1 火箭部件造型（三档鼻锥 / 燃料舱 / 发动机 / 尾翼、整箭、全息化），安装在 `ServerStorage.WorldAssets.BuildLib`。
- `04_home_launch.lua`：发射台 Ø17 × 1.5（A3）、橙色互动虚线、L1 回收支架（6.5 高）、25 高塔架 + 红色信标 + 服务臂、面向出生点的支架升级牌、台上首航基础火箭。
- `05_home_bay.lua`：C2 玻璃组装舱（前角无立柱、黄框滑动舱门、龙门吊 + 四指抓爪、两台焊接臂、转台 + 液压支柱、4 个部件坞带青色空位虚线、信息屏、管线、舱外控制台、青色状态灯）+ 运输带（黄色箭头指向发射台）。
- `06_home_roll.lua`：Roll 按钮（橙色街机按钮 + 金属护圈 + 铭牌 ROLL · FREE）、概率公示牌、Roll 部件区地面、4 座 C1 部件台 + BillboardGui 价格卡。
- `07_home_misc.lua`：出生点青色圆环 + 朝发射台箭头、3 个「即将开放」店位小屋。

**预览状态**：部件台按 C1 原画摆成 鼻锥 高级·气动 40 / 燃料舱 SOLD / 发动机 精英·等离子 220（金色光柱）/ 尾翼 基础，用来一次验收所有卡片样式；正式游戏由 Roll 系统在运行时改写，悬浮部件的自转也放到运行时脚本。

**实现中的调整**
- 全息从 ForceField 改为半透明 Neon（0.72）；组装舱玻璃从 Glass 材质改为半透明 SmoothPlastic + 反光 0.12。原因：Glass / ForceField 背后的半透明物体（全息、信息屏文字）在 Roblox 里不渲染。
- 运输带从组装舱底座边缘开始（底座 18 × 18 会盖住 (18.4, −5) 起点）。
- 六家的家园色光柱从背面正中挪到右后角 (18, apo − 6)：原位置从出生点看正好在燃料舱台后面，像是部件台在发光柱。
- 塔架信标点光源范围 12 → 6，避免把白色塔身染红。

**规模**：Home 0 共 589 个零件、4 盏点光源（每家预算 ≤ 8）。

**待确认**：部件台按坐标表 x = −6.3 / −0.1 / 6.1 / 12.3 摆放，但玩家从出生点转身走向 Roll 区时面朝 +Z，看到的顺序是 尾翼 → 发动机 → 燃料舱 → 鼻锥（从左到右）。如果希望玩家视角从左到右是 鼻锥 → 尾翼，需要把 x 顺序反过来，并同步设计方案和 Web Demo。

**第二轮（用户反馈，11-24）**
- 部件台反向排列：x = 12.3 / 6.1 / −0.1 / −6.3（鼻锥、燃料舱、发动机、尾翼），玩家视角从左到右读到 鼻锥 → 尾翼。已同步设计方案坐标表、交接文档和 Web Demo（`web-build/index.html` 的 PEDS；`orbit-roll-web.zip` 尚未重新打包）。
- 组装舱三面玻璃：只有舱门对面的 +X 墙是机械墙（部件坞 + 管线），+Z 面改为玻璃；「待组装」信息屏挪到舱门上方的石墨门楣上、朝舱外。门楣不用玻璃，因为挂在半透明玻璃前的屏幕文字会被渲染排序吃掉。已同步设计方案 C2 描述。原画 C2、布局图 B1 仍是旧版。

## 9. 火箭部件 v2（2026-11-24，待用户验收）

用户给了新的部件原画（厚实玩具风：倒角端盖、发光条、卡箍、圆锥鼻锥），要求参考 D1 和这张原画优化部件，鼻锥不要叠层，做成圆锥。

**验收台**：`Workspace.OrbitWorld._PartsReview`，玩家家园背后的星空里（世界 z ≈ 142–188），脚本 `studio/world/08_parts_review.lua`。左边 4 行 × 3 档单个部件（前排到后排：鼻锥、发动机、尾翼、燃料舱），右边 5 枚整箭（首航全基础、高级全套、金币路线、最优木星、精英全套，标注 Δv 和航线），右侧有 5 studs 角色比例参照。验收后整块删除。

**新几何**（模板在 `ReplicatedStorage.RocketAssets`）
- `ConeTemplate`：MeshPart，Roblox 经典圆锥网格 1033714。实测侧面 r(t) = R·(1 − 0.925 t)，尖顶截平；叠加的小圆锥斜率不能比主锥陡（h ≥ 1.85·R），否则会缩进主锥面。
- `DomeTemplate`：UnionOperation 上半球（实体求差，存档可保存）。
- 截头锥用 MeshPart 做实体运算得到的是内存网格，存档可能丢失，不用；喷管钟罩改为把圆锥尖藏进外壳。

**部件 v2**（`lib/BuildLib.lua`，D1 尺寸体系不变）
- 鼻锥：基础 = 白色子弹头（圆锥 + 半椭球肩部）+ 舷窗 + 石墨尖；气动 = 白锥 + 蓝色锥尖 + 蓝底环 + 两片蓝色导流小翼 + 尖针；黄金 = 金色子弹头 + 发光底环 + 6 道竖棱 + 金框舷窗 + 白色顶灯。
- 燃料舱：上下石墨倒角端盖；高级加两道蓝环带、两条蓝色发光竖条、水滴徽标；精英加三道金环带、四根石墨卡箍（带金色发光槽和卡脚）。
- 发动机：光滑锥形喷管 + 尾焰色发光唇口（橙 / 蓝 / 紫）+ 石墨阶梯外壳；涡轮加蓝色发光环和散热口；等离子加紫色发光环和四块金色装甲片。
- 尾翼：加厚并带石墨翼根；后掠翼加白色内侧条；栅格翼为石墨框 + 金色格栅。
- 保留色板规则（基础银 / 高级蓝 / 精英金，机身白 + 石墨）：原画里基础尾翼是红色、高级燃料舱整体蓝色，这两处按色板规则改为银色尾翼、白机身蓝环带。

**未同步**：家园里台上的火箭、组装舱全息、部件台上的悬浮部件仍是 v1 造型。验收通过后重跑 04 / 05 / 06 即可换成 v2。

**第三档科技装饰与特效（用户要求，11-24）**：参考用户给的截图（太阳能板、发光球、全息环），第三档及以后更高档次的部件加科技感装饰和特效。
- 特效工具 `B.fx`（`lib/BuildLib.lua`）：`haloRing` 全息虚线环（旋转）、`orb` 脉动发光球、`sparkles` 细小闪光粒子、`solarWing` 太阳能翼板。以后更高档次（例如阶段二锻造融合的神话件）复用这些工具并加量。
- 黄金鼻锥：倾斜的金色全息环 + 顶灯金色闪光。巨型燃料舱：左右太阳能翼板（翼尖紫色脉动光球）+ 反向旋转的青色全息环。等离子发动机：两道紫色能量线圈 + 两侧小推进舱 + 喷口紫色能量粒子。栅格尾翼：格栅外角脉动光球。
- 动画：客户端脚本 `StarterPlayer.StarterPlayerScripts.RocketFX`（源文件 `studio/client/RocketFX.client.lua`），按标签 SpinFX（模型绕自身轴旋转）/ PulseFX（透明度呼吸）驱动，离镜头 400 studs 外跳过。编辑模式下静止，Play 测试时可见；粒子编辑模式就能看到。
- 带翼板的燃料舱单侧伸出约 5.8 studs（整箭翼展约 11.6），验收台整箭间距改为 12。家园里发射台、组装舱的空间放得下，部件台上的悬浮燃料舱需要缩小显示。

**太阳能翼板 → 能量电池舱（用户反馈翼板难看，11-24）**：巨型燃料舱两侧改为竖直的能量电池舱 `B.fx.powerCell`，组成如下：
- 舱体：石墨端盖、深色舱壳、三道青色发光能量环、外侧白色装甲肋。
- 固定结构：金色锁紧环、石墨卡箍支臂加金色铆钉、正面斜向液压撑杆。
- 两端：顶部发射极（小圆顶、天线、青色脉动光球），底部微型喷口带青色发光唇口。

单侧只伸出机身约 1.8 studs（翼板约 5.8）。燃料舱的青色全息环半径 2.95 → 4.3，包住两个电池舱。`solarWing` 已删除。Studio 现在连接的是已发布的场景「D1-火箭发射」（placeId 104365800097917）。

**太阳能翼板 v2（用户要求保留为另一种高级装饰，强化科技感和金属质感，11-24）**：`B.fx.solarWing` 重做，结构从内到外：
- 肩部舱座：石墨，带金色铆钉和青色状态灯缝。
- 旋转关节：金属盘 + 金环。
- 金属桁架臂：双导轨 + 斜撑，Metal 材质。
- 铰链块 + 销轴。
- 两段折叠翼板：银色金属框、3×2 块反光电池片（Glass 材质，不透明）、青色顶边灯条，前倾 18°。
- 翼尖：端盖 + 青色导航灯。

单侧伸出约 6.2 studs。燃料舱新增参数 `deco`（`"cell"` 默认电池舱 / `"solar"` 翼板），整箭用 `eq.deco` 传入。验收台后排有「巨型燃料舱（翼板版）」和「最优木星组合 · 翼板版」，可与前排电池舱版对比。翼板挂到哪个部件 / 档次待用户决定。

**决定（11-24）**：太阳能翼板留给更高档次（第四档起，例如锻造融合神话件）；第三档燃料舱用能量电池舱。已写入设计方案「美术参考」段落，验收台后排标签已改为「更高档次预留」。

**家园全部换成 v2 部件（11-24）**：发射台上的首航火箭、组装舱转台上的全息、部件台上的悬浮部件（气动鼻锥 / 等离子发动机 / 基础尾翼）都已重建为 v2 造型。等离子发动机带侧推进舱后变宽，部件台悬浮缩放 0.85 → 0.8（已同步 `06_home_roll.lua`）。04 / 05 脚本直接调用 BuildLib，重跑即为 v2，无需改动。
**验收台位置**：按用户要求挪到家园背面边缘外约 5 studs（平台前沿 z ≈ 135.4，中心 z ≈ 158.4），`08_parts_review.lua` 已同步。

**验收台可行走（11-24）**：甲板、裙边、展台底座恢复碰撞；家园背面边缘到验收台之间加了一条 10 宽 × 8 长的连接步道（黄色护栏）。射线检查走道和平台无空洞，Play 测试中角色可从出生点走到平台前排和整箭区。部件和标签仍不碰撞（避免卡住角色）。

**Roll 按钮与部件台精简（用户反馈叠层太多、台子太高，11-24）**
- Roll 按钮只保留三件：底部石墨托盘 Ø4.6 × 0.45 + 中部白色圆筒 Ø3.4 × 1.45 + 顶部绿色圆顶按钮 Ø2.9 × 0.75（家园绿 #3BD85C），总高约 2.65。去掉护圈、环灯、多层按钮帽和铭牌。绿色按钮是用户指定，例外于「橙色 = 可互动」。
- 部件台：托盘 Ø6.2 × 0.5 → 白色圆筒 Ø5 × 1.0 → 状态环灯 Ø5.2 × 0.18 → 顶板 Ø5 × 0.17（嵌全息盘），总高约 1.9（原 3.85）。去掉黄虚线环、两道加强箍和三段叠台；状态环灯保留（表示待机 / 稀有度 / 已售出）。
- 悬浮区 4.5–7.6 → 2.6–5.7，价格卡底边 8.6 → 6.7，精英光柱从台面 1.9 起。已同步 `06_home_roll.lua` 和交接文档 C1 描述；原画 C1 仍是旧版。
- 补充：部件台底层按用户要求恢复为原石墨底座 Ø6.2 × 0.75 + 黄色虚线环，上部（圆筒、环灯、顶板）整体抬高 0.25，总高约 2.15；价格卡位置不变。

## 10. 邻居家园 ×5（2026-11-24 下午，待用户验收）

**用户决定**：邻居用简化版；Roblox 飞行中火箭放大 1.5 倍；广场商店 3 个（30° / 150° / 270° 桥间空档）；验收台等用户提醒再删。已写入设计方案。

**脚本参数化（T3）**：04–07 的脚本体包进 `build(K, LITE)`，顶部 `TARGETS = { 0, 1, 2, 3, 4, 5 }` 一次建六家。BuildLib 新增 `B.HOME_COLORS`、`B.homeColor(k)`、`B.lite(root, drop)`（本地文件和 Studio 的 ModuleScript 都已加；Studio 那份是去注释版本，按 `B.HOME_D = 94` 标记纯文本插入，并用克隆 require 验证过）。简化版先建全量，再按各脚本的 `LITE_DROP` 名单删细节件，并去掉所有 Light 和 Surface / Billboard 文字，坐标只维护一份。05 / 06 的换行符统一成 LF。

**结果**：Home_0 重建后仍是 586 件（发射区 128、组装舱 247、Roll 区 164、店位 42、出生点 5），和改造前一致。邻居 Home_1–5 为 175 / 157 / 206 / 178 / 169 件，共 885 件，没有点光源；全场 3268 件（含验收台 1332）。各家台上火箭组合不同（高级全套、大燃料舱、黄金鼻锥 + 等离子、等离子发动机、涡轮 + 后掠）。Home_3 原计划放全套精英，单枚火箭约 170 件，改成 黄金鼻锥 + 大燃料舱 + 等离子 + 后掠。

**部件零件数**（基础 / 高级 / 精英）：鼻锥 6 / 10 / 32，燃料舱 11 / 13 / 97，发动机 8 / 18 / 27，尾翼 12 / 16 / 52。

**未做**：本轮改动还没保存成新版本；广场商店模型、NPC 定时发射留到后面。

## 10. 场景放大约 1.3 倍（2026-11-25，待用户验收）

用户参考《Mine a Planet》觉得家园和广场偏小。用户选 1.3 倍、设施模型尺寸不变、只拉开间距。
- 家园 R 42 → 55，广场 R 46 → 60，中心距 94 → 122，桥宽 22 → 26（桥长 22.4）。
- 岩体、碎石、晶体 ×1.3；中央圆台 Ø24；光柱 50 → 65、120 → 156。
- 星球整体 ScaleTo 1.3。
- 设施按组外移：发射台 (0, −26)、组装舱 (33.8, −6.5)、出生点 (0, −6.5)、Roll 按钮 (2.6, 11.7)、部件台 z 24.7，间距 6.2 → 8；店位 x −31.2。
- 验收台平移到中心 z ≈ 197.6。

详细参数见 `docs/HANDOFF_STUDIO.md` 第 13 节，设计方案「场景放大」段落和家园坐标表已同步。Web Demo 未同步；Studio 已保存为版本 28。

## 11. P0 · 核心循环运行态资产（2026-11-24 晚，待用户验收）

用户要求按 `3D制作计划.md` 先完成 P0（11 项），验收后再做 P1、P2。第 1 项邻居家园之前已做；本轮完成第 2–11 项，建在另一个会话做的 1.3 倍场景放大（版本 28）之上。

- **BuildLib 挪到 `ReplicatedStorage.OrbitShared`**（P0-11），本地文件挪到 `studio/shared/BuildLib.lua`；`B.rocket` 的 WorldPivot 设为发动机底面中心。04–08 的开头改成克隆整个 OrbitShared 再 require。
- **新增 8 个共享模块**：Orbits、CatchArms、CatchZone、RocketKit、OrbitGate、Stardust、PartPad、AssemblyBay（接口见 HANDOFF_STUDIO 第 14 节）。客户端 RocketFX 加 RainbowFX、BreatheFX。
- **建造脚本副本**：03–06、09 在 `ServerStorage.WorldBuild` 各存一份 ModuleScript（B03…B09），重跑只要 require 克隆。
- **场景改动**：六家支架 L1 / L2 / L1 / L4 / L3 / L2，升级牌随等级；每家台上有隐藏接住区；台上火箭带熄火尾焰；组装舱有 DockPoint、全息自转；部件台改用 PartPad；月球正式门、木星轨道 + 锁定门、转场航线。
- **P0 验收台 `_P0Review`**（1187 件）：支架四级与开合、接住区黄 / 绿、六种尾焰、两种星尘、部件台六态、状态灯三色、轨道门三态。第一次摆出来左右颠倒（从家园看 +X 在左），已镜像。
- **踩到的坑**：细壁高筒 CylinderHandleAdornment 会画出横贯全屏的细线 → 光柱改实心；半透明饱和金色光晕在夜空上发褐 → 改浅色高透明；刚重建的 SurfaceGui 立即截图是空白（等一下再截就有）。
- **验证**：模块全部 require 通过；本地与 Studio 模块逐字节一致；Play 模式下自转、彩虹、呼吸都在动，无脚本报错。组装舱和升级牌的状态试过后已复位。已保存为版本 36（Team Create）。

**用户优化反馈（11-24 晚）**
- **L3 重型支架**要更有机械感、金属质感 → 改成 Metal 材质的工字钢桁架、花纹钢板底座、钢关节圆盘 + 镀铬螺栓、工字钢臂（铆钉、警示条）、配重、镀铬大油缸 + 软管、深钢夹爪 + 镀铬锯齿，橙色只做点缀。
- **L4 星辉支架**要更有科技感、更炫 → 三段悬浮立柱 + 脉动能量环、金色能量线、两道旋转全息环、金色尾翼、能量夹爪（叉齿 + 能量场 + 闪光）、顶部光球 + 小全息环、悬浮底座光带。
- **彩虹尾焰**要更夸张 → 加长 1.5 倍；6 片彩虹焰瓣、4 道彩虹激波环、喷口辉光、彩虹星火、彩虹拖尾；第一版焰瓣被白色外焰罩成粉彩，已改成淡白辉光 + 缩短白芯 + 焰瓣更实。
- 邻居简化版另外去掉 L3 / L4 的小零件和全息环。P0 验收台彩虹火箭抬高到 14，避免焰尾插进甲板。改动未保存（版本 36 之后）。

## 12. 付费回收支架（2026-11-25，待用户验收）

- 用户给 4 张回收支架原画，要求做一批并包含支架底座；等级对应问题上用户答「按商业化付费的支架进行考虑」→ 做成独立的 4 套付费外观（中级 / 进阶 / 高阶 / 旗舰），先放验收台 `_PaidBrackets` 对比。
- v1（BracketSkins 初版）用户否决：与原画差距太大，要保留细节、自发光、金属材质和纹理质感。
- v2：按原画加粗臂、加装甲面板 / 缝 / 包边 / 灯带、光环关节、液压、能量玻璃、多层底座；用 Studio AI 生成 MaterialVariant 做拉丝合金、阳极钛、碳纤维、甲板、格栅纹理；涂装件改回干净 SmoothPlastic（两版 AI 漆面一暗一花，弃用）。进阶的发光橙压深到 #FF5A10（Bloom 会把亮橙推黄）。
- 截图确认四套都对上原画主视图；未保存（版本 36 之后）。下一步看用户意见，再做 LOD 和接入发射区。
- 11-25 第二轮：用户嫌自发光太多、颜色都一样 → 砍发光、全部细线、玻璃只留发光边。
- 11-25 第三轮：用户要求参考《mini war》神圣级以上建筑（发来 7 张截图）→ 深色机体 + 每套一种标志发光色 + 能量核心 + 尖刺 / 塔楼 / 窗格；网上查不到该作的画面资料，按截图提炼。未保存。
- 11-25 第四轮：用户提议第 3、4 套加助推器火焰 → 做成小型姿态推进器（夹爪 / 锁体背面，本色小焰 + 粒子，接住时全开）+ 磁吸火花 + 旗舰塔顶余烬。焰锥先做成白热像白色尖刺，改为本色。未保存。
- 11-25 第五轮：第 3、4 套底座加喷焰环（底座外沿一圈贴地火焰 + 地面光晕 + 上升火星），随 setThrusters 变旺。高阶品红火焰太淡：喷口挪到底座外沿，加大尺寸，亮度 ×3。
- **11-25 已保存为版本 49（Team Create）**，包含版本 36 之后的全部改动（邻居简化版、P0 修整、付费支架一至五轮）。

## 13. P1 · 阶段一演出（2026-11-25 起）

- 用户验收通过 P0，开始 P1。定了做法：每项演出一个共享模块（`prepare` / `at(t)` / `play`），通用特效放 `ShowFX`，验收用 `P1Demo` 本地脚本在家园 0 循环播放。
- 第 12 项组装演出做完：龙门吊真吊（横梁、小车、缆绳伸缩）、部件从坞里放大成形、尾翼由机械臂装、点焊 + 转台转一圈、开门、运输带滚动送上发射台，共 8.4 s。
- 发现三档火箭比舱门宽，把组装舱门从 5.2 加宽到 10（四扇伸缩玻璃门），6 家都重建了。
- 用户指出转台旁两根小柱子挡住运输 → 做了全程碰撞扫描，删柱子、焊接臂挪到尾翼空档并在转台转前收起、舱门加高到 18.4（信息屏上屋顶）、龙门吊小车改骑横梁上、运输带先直行再斜向、部件在坞里缩小吊离墙后再放大、到台时回收支架放平迎接再合拢。扫描后全程不穿模。
- 部件坞铭牌按放入的部件变：级别 + 部件名 + 稀有度底色（和 Roll 台价格卡一致），空位写「空位」。
- 去掉 Roll 台、发射台、组装舱底座的黄色虚线 / 警示块。
- **11-25 已保存为版本 61（Team Create）**。
- 部件坞铭牌看不清 → 加大、提亮、上级别条 / 下大字部件名（白色粗字黑描边）。
- 第 13 项 Roll 揭晓做完：按钮按下 → 能量光球飞向各台 → 开箱中 → 按稀有度从低到高依次揭晓（部件和价格卡弹出、同色光柱，精英金柱最高 + 火花雨）；买下时部件化成光球飞进玩家。开了 StreamingEnabled，模块里加了等零件。未保存（版本 61 之后）。
- 第 14 项点火与发射做完：蓄力时台下暖光和尾焰随强度变化，超载时火箭抖动冒白汽，彩虹区尾焰变彩虹；发射时强光 + 双层冲击环 + 贴地翻滚的烟雾 + 震动，火箭加速升空并放大到 1.5；超级发射三层彩虹冲击环；超载熄火黑烟 + 尾焰断续熄灭再重新点着。离台时回收支架自动张开。未保存（版本 61 之后）。
- 第 14 项按用户反馈修：全息环乱转（组装演出后嵌套模型轴心留在转台上）→ 收尾时放回；蓄力时点火即冒烟、暖光压低；升空放大改成离台 20 高以后再慢慢放大。未保存（版本 61 之后）。
- 镜头震动改成统一的震感控制器（ShowFX.shake / rumble）：蓄力时随强度轻震、发射冲击、升空余震渐弱；组装、Roll 精英揭晓的震动也跟着变明显。未保存（版本 61 之后）。
- 第 15 项飞行表现做完：喷口外发光 + 尾焰拖尾 + 航迹云；轨道狂热时彩虹尾焰 / 彩虹拖尾 / 彩虹星火，轨道线流动彩虹、轨道门变 fever；邻居的狂热只显示在他的火箭上。演示里火箭发射后飞月球两圈再降落。未保存（版本 61 之后）。
- 点火等太久：演示蓄力改成 1.6 / 0.9 / 0.9 三段（完美 1.4 s、超级 3.3 s、超载 3.4 s），熄火抖动缩到 0.5 s；建议正式蓄力表同步，待用户确认。未保存（版本 61 之后）。
- 第 16、17 项一起做完：接住区光柱 + 降落扬尘 + 按结果的落地效果（完美纸屑 / 金色冲击波 / 第 5 连电弧，良好蓝波，太早弹一下）；坠毁倾倒爆炸、部件四散弹跳、维修无人机飞来用光锥把部件吸回去。无人机造型按龙门吊风格设计，原画 E1 待补。支架合拢角按火箭宽度自动算（巨型燃料舱不再被夹穿）。未保存（版本 61 之后）。
- 新增维修无人机验收台 _DroneReview（付费支架验收台南边）：放大 2.5 倍自转 + 原尺寸工作状态（火箭 + 修复光锥）。未保存（版本 61 之后）。
- 第 18–21 项（11-26）：
  - 18 木星解锁演出：护盾闪烁 → 裂纹 → 碎成 300 颗光点 + 冲击环 + 闪屏 → 木星恢复全彩、三层行星环展开、轨道门转正常、虚线变白，镜头自动对准木星再还给玩家。木星模型改为常驻（Persistent），否则轨道门没流到客户端时演出会中断。P1Demo 每轮开头播一次。
  - 19 围观访客：每家 3 人（Leo / Mia / Sam，Web Demo 配色 + 帽子），R15 体型；普通发射 / 接住时欢呼，超级发射和坠毁时被掀飞、翻滚、躺倒、爬起、走回原位再欢呼。新版 R15 生成器的关节是物理约束，建造时换成 Motor6D 才能在客户端做动作。
  - 20 广场：中央火箭雕塑（1.6 倍，金色，缓慢自转，6 盏地灯）+ 3 个公共商店位（即将开放）。
  - 21 流星：远空每 2–6.5 s 划过一颗。
  - 未保存（版本 61 之后）。
- **11-26 用户验收通过 P1 第 12–21 项，并已保存场景（版本 61 之后的修改全部存好）。** 点火蓄力 1.6 / 0.9 / 0.9 s 已同步到设计方案（「超级发射」一节 + 更新记录）；Web Demo 未同步。
- **11-27 狂热 + 按钮重做**（用户试玩 Codex 版后反馈狂热太弱、按钮配色难看）：新增 FeverFX（三连闪屏、彩虹大标题砸入、随鼓点跳动的彩虹边框 / 内发光 / 速度线 / 画面色调、星球和火箭彩虹光晕、FEVER ×2 徽章、每次狂热 PERFECT 爆点和飘字、退出提示）；UIStyle 重写为夜空玻璃 + 霓虹渐变胶囊按钮（外发光、流光、按下回弹、脉冲环、按阶段换色），点火条重做，组装舱面板换新样式。Play 跑通首飞无报错；狂热实飞待多圈组合验证。Studio 未保存。
- **11-28** 用户采用过门窗口放宽（±0.24 / 0.28 / 0.33 s），已同步设计方案（Web Demo 未同步）。修复 PR #5 审查的 4 处体验问题（过门提示覆盖整个 PERFECT 窗口、判定结果在按钮上保持 0.6 s、狂热最后一门 PERFECT 补爆点和计数、最后一门后的结束提示），测试配装补注释。本地已改、编译通过；随后已同步 Studio（FirstFlight / FeverFX / Workshop 逐字节一致），Play 启动无报错。Studio 未保存。

- **11-29 – 11-30 Milestone 2 方向讨论**：按用户的《D1-Milestone 2》需求起草 `docs/D1_Milestone2_设计方案.md`，两轮反馈后定稿到 v0.3。
  - 关卡 1 有 6 颗星，航线改为直飞，单靠关卡 1 撑满 20 分钟。
  - Roll 升级面板（幸运倍率 + 点位）放在 Roll 按钮旁。点位一次升级四个部位同时加台，最多 4 个（金币 3 + Robux 1）。
  - 部件区改为隐藏式解锁：后排藏在地板下，解锁时升起，第 1 排降低。
  - 维修机器人改为抽蛋：3 个蛋 × 4 款，加成为回收金币 / 幸运。
  - 出售店和图鉴一进游戏就有；图鉴只收火箭型号、机器人、星球。
  - 新增星鲲巡游；预留 4 个 Robux 通行证；关卡 2 只做预告。
  - 已登记到设计方案（更新记录 + 新增「Milestone 2 · 完整体验」一节）。Web Demo 未同步；具体数值待经济表；Studio 没有改动。
- **11-30 M2 经济数值表 v1**：新增模拟脚本 `tools/economy/m2_economy.py`（性能公式、直飞航线、5 档部件、幸运、点位、支架、蛋、星鲲事件、新玩家 20 分钟蒙特卡洛），数值表写在 `docs/D1_M2_经济数值表.md`。
  - 模拟中位首次到达：火星 4:32、木星 6:45、土星 10:31、天王星 13:11、海王星 16:28；20 分钟内 15 趟飞行。
  - 有 5 处现行规则改动待用户确认：外层星 2–3 圈；木星每圈 60 → 80；精英档涨价；五档概率；支架奖金加绕行分成。
  - M2 方案 1.2 节已换成正式数值。
- **11-30 经济数值表 v2**（按用户反馈修订）：
  - **狂热跨星**：现行连击本来就是整趟累计；直飞后给每颗途经星加一道掠过门（计入连击、不给金币），连续两次 PERFECT 不论在哪颗星都进狂热。
  - **金币体系「几百 → 1M」**：单位 ×10，星球每圈改为每颗 ×2（100 → 3,200），部件 300 → 21,000，最贵是幸运 3x 1,000,000；机器人加成和支架分成调低，后期每趟收入约 33 万。
  - 模拟中位：火星 4:32、木星 6:42、土星 10:13、天王星 13:05、海王星 16:40；关卡 1 约 35 分钟全部买满。
  - 设计方案「Milestone 2」一节和 M2 方案 1.2 节已同步；第 9 节 5 处规则改动待确认。
- **11-30 经济表 v2.1**：
  - 用户确认外层星 2–3 圈、金币 ×10 曲线、五档概率（前期也会开出买不起的高档件作为诱惑）、支架分成；
  - 新增 Robux 金币包（按最远星球分 6 档，每档小 / 中 / 大三种，约等于 5 / 15 / 40 趟的收入，单包上限 1M）；
  - 掠过门给不给金币待定：建议给，模拟显示节奏只提前 10–20 秒；
  - 已在设计方案的更新记录登记，正文各节等掠过门定下来后一起改。
- **11-30 图鉴按《Mine a Planet》参考修订**：
  - 布局：左栏分火箭 / 机器人 / 星球，机器人栏顶部有常规 / 活动 / 限定三个页签，卡片按稀有度上色，未拥有显示黑剪影。
  - 底部进度条只统计常规条目：每栏到 25 / 50 / 75 / 100% 时累计 +3 / +6 / +10 / +15% 永久金币，100% 另加幸运 +0.1x；取代之前的逐条金币和集齐一页给幸运。
  - 机器人可用 Robux 买：只卖已解锁蛋里的，另有 3 款 Robux 限定；火箭型号和星球不卖。
  - 模拟加入进度条后节奏基本不变，海王星首次到达中位 17:00，第 20 分钟图鉴加成 +18%。
  - M2 方案 4.4 节、经济表第 7 节已改。
- **11-30 掠过门给金币（用户确认）→ 经济表 v3，并入设计方案正文**：
  - 模拟中位：木星 6:50、土星 10:09、天王星 13:14、海王星 16:41；关卡 1 约 31 分钟全部买满；第 20 分钟单趟约 12.4 万。
  - 设计方案正文已按 M2 规则重写：部件 5 档、直飞航线、每颗星最便宜组合、Roll 五档概率 / 幸运 / 点位 / 保底、支架 L1–L6 分成、绕行奖励公式、多星球航线、狂热掠过门。
  - Web Demo 和 Roblox 逻辑尚未同步。
- **11-30 M2 两份制作清单**：
  - 用户决定 M2 逻辑不交给 Codex，由 Claude 自己做。
  - 逻辑清单 `docs/M2_逻辑开发清单.md`：T1–T13，从数值中心、6 星直飞 + 掠过门、结算一直到关卡 2 预告和引导；存档换 v2 键、不迁移；按阶段 A–E 推进，阶段 A 完成后先给用户看。
  - 美术清单 `docs/M2_美术制作清单.md`：
    - 原画 10 张（A-B4 / B5 / C3 / C4 / C5 / D4 / E1 / E3 / E4 / F1）；
    - 场景 S1–S6、模型 M1–M10、特效 F1–F13、UI U1–U20 + 图标；
    - 稀有度配色统一（史诗紫、传说彩虹 / 金橙），性能预算为自家 1,100 件以内；
    - 和逻辑阶段对齐排序。
  - `3D制作计划.md` 顶部加了指向两份清单的说明。
- **11-30 会话分工**：M2 分为逻辑会话和美术会话同时推进。
  - 规则写在美术清单第 8 节：文件归属、7 条接口约定、可以并行 / 不能并行的项目、Studio 和 git 协作。
  - 逻辑清单加了 0.1 节，T2 / T4 / T5 按文件归属做了调整：`Orbits`、`PartPad`、`CatchArms` 归美术会话。

## 11-30 · M2 会话记录

- **11-30 去掉公用维修无人机，坠毁只给保底（用户决定）→ M2 设计 v0.4、经济表 v3.1**：
  - 坠毁本趟只拿预览上的基础金币（掠过门 + 绕圈基础 × 鼻锥 × 圈序，再乘永久加成），点火、判定、碎片、狂热、回收奖金都不算；模拟约为普通接住的 33%。
  - 坠毁由装备中稀有度最高的机器人修；还没有机器人（只可能是首航）时回组装舱自动重组。
  - 月球蛋 500 → 200（三抽 600），正好等于首航收入；引导 T13 第一步改为首航后指向蛋台。
  - 模拟：第一个机器人 1:48（第 1 趟后）；火星 4:48、木星 7:23、海王星 16:39，仍在节奏表内。
  - 已改：M2 设计方案、经济表、设计方案正文（更新记录、华丽坠毁、M2 一节）、逻辑清单 T3 / T7 / T13、美术清单 A-E1 / M4 / F6 取消或改写、`m2_economy.py`。Web Demo 未同步；Studio 未改（无人机模型和 `_DroneReview` 保留）。
- **11-30 支架 L5 / L6 臂高改为 12.5 / 13**（美术会话 A-C3 提出、用户确认）：原 14 / 16 会夹到鼻锥甚至高过箭顶（火箭高 14.8）。只改造型，经济数值不变；美术清单 M6 已改，`CatchArms` 由美术会话改。
- **11-30 换账号后（设计会话）**：
  - 用户决定 **Web Demo 不再同步**，规则改动顺序改为「设计方案 → 原画」；Claude.md、M2 设计方案、经济表、两份清单、HANDOFF_STUDIO、3D 制作计划已改。
  - 用户决定**点火判定窗口按秒数放宽**：完美点火 78–92% → 75–95%（约 0.32 s），彩虹区 82–88% → 78–93%（约 0.135 s），良好 60–97% 不变；设计方案正文和更新记录已改，代码（`Rules.lua`、`IgnitionGauge.lua`）交逻辑会话。
  - 新账号下开了逻辑会话和美术会话；美术现状由美术会话读文件后补进 `HANDOFF_SESSIONS.md` 第 3 节。

- **11-30 [逻辑] 接口已就绪：Economy、门序列 plan.laps**（M2 阶段 A：T1 → T2 → T3 → T10 规则对照；分支 `feat/m2-logic`，Studio 已同步、逐字节一致；用户 11-30 验收，已提交、Studio 已保存）
  - **Economy**：`ReplicatedStorage.OrbitShared.logic.Economy`，照搬 `m2_economy.py` 顶部常量（档位 / 星球序号从 1 起）：部件 5 档性能 / 名字 / 价格、6 星航线、支架 L1–L6（固定 + 分成）、幸运、点位、权重、保底、蛋、图鉴节点、星鲲、金币包、Robux 占位。`Workshop` / `HomeSession` / `FirstFlight.server` 不再读 `PartPad.PRICES`、`CatchArms.LEVELS` 的数值；部件台价格和名字通过 `PartPad.setState` 的 `st.price` / `st.name` 传入。
  - **门序列（约定 5）**：`plan.laps` 按时刻排序，先是途经星的掠过门 `{kind="flyby", body, start, gate, finish, base}`，再是目的地绕圈门 `{kind="lap", body, lap, start, gate, shards, base}`；时刻从点火松手起算（已 ÷ 速度）。掠过窗口 = 1.2 s ÷ 速度，**门在窗口正中**（`Economy.FLYBY_GATE_AT = 0.5`）。另有 `plan.dest` / `destIndex` / `lapCount` / `flybys` / `landStart` / `duration`，`plan.legs` 改为航线摘要（途经星 `orbits=0, flyby=true`）。
  - **规则**：`Rules.performance` 5 档 + 六星直飞（月球 1–3 圈、外层 2–3 圈）；`Rules.gateCoins` 绕圈门 = 基础 × 鼻锥 × (1 + 0.5 × 圈序) × 点火 × 判定 × 碎片 × 狂热，掠过门 = 途经星基础 × 鼻锥 × 点火 × 判定 × 狂热；掠过门和绕圈门走同一个 `gate()`，连击 / 狂热跨星累计，最后一道门后退出狂热。
  - **结算** `Rules.settle`：(掠过门 + 绕圈门 + 星尘 + 回收奖金) × (1 + 机器人 + 图鉴) × Robux 金钱；回收奖金 = (支架固定 + 本趟门金币与星尘 × 分成) × 接住倍率（坠毁 ×0.5）× 连续完美加成。机器人 / 图鉴先为 0，Robux 金钱为 1（`Economy.TEST_PASSES.money2` 可在 Studio 模拟 ×2）。结算单 `receipt` 改为一张表（含掠过门行、加成行、`firsts`）。
  - **存档 v2**：`OrbitFirstFlight_Studio_v2` / `OrbitPlayers_v2`，不迁移。新增 `version`、`maxDest`（Economy 星球序号 1–6，0 = 还没飞过）、`index.planets` / `index.rockets`（满圈 `_full` / 富豪 `_rich` / 精工 `_craft`）、`seenLevel2`；首次到达海王星发 `level2Teaser`（客户端先只弹一句提示，等美术 F10）。
  - **T10**：`m2_economy.py --dump-json` 导出 625 种组合；Studio Edit 里逐条比对 Δv、目的地、圈数、单趟时长、预计金币，0 处不一致，最大误差 0.0005（导出取 3 位小数）。单元测试 `studio/tests`（Performance / Settle / Workshop / FlightRules）在 Edit 里全部通过；Settle 是 3 个手算组合。
  - **Play 实测**（session-only 存档）：首飞月球 563、测试配装木星 9,870（掠过月球、火星，第二道 PERFECT 后进入狂热）、火星 5,045、海王星 29,580（5 道掠过门 + 2 圈、坠毁），与手算全部一致；首次到达、maxDest、关卡 2 预告都对。月球 / 火星 / 木星的客户端演出跑完并显示结算单，控制台无报错。
  - **客户端过渡**：新模块 `StarterPlayerScripts.RouteShow` 把门序列接到现有 `FlightShow`（途经星演成一段快速绕月、目的地有几何就用自己、没有就由木星代演；时刻映射保证门和落地对齐），`HarborView` 的邻居飞行同样走它。美术 F2 让 `FlightShow` 直接读门序列后可去掉。
  - **依赖美术**：① 第 4–5 档部件：`AssemblyBay:135`、`AssemblyShow:75` 遇到档位 4–5 报错（土星以后的测试配装能飞、能结算，但组装演出会断）→ M1；② `FlightShow` 的 `MODEL_OF` 只有月球 / 木星，`setFever` 传别的星会报错，客户端暂时映射到木星 → F2；③ `CatchArms.LEVELS` / `PartPad` 里的显示数值还是 Loop 1 的（升级牌写「回收 +10」「◎ 50」），L5–L6 暂时显示 L4 造型 → M6；④ 场景 `Planets` 里只有 Moon / Jupiter 模型，新星的门不显示 → S4 / M5。
  - **补测（美术修好第 4–5 档后）**：Play 里用测试配装依次飞土星 16,775、天王星 35,025、海王星 71,475（全 PERFECT、完美接住、连续完美 1–3 次），三趟合计 123,275，和手算一致；控制台无报错，`AssemblyBay` / `AssemblyShow` 的第 4–5 档报错已消失。这次客户端的 execute_luau 一直超时，客户端演出和结算单没能直接读到，下次 Play 时再确认。
  - **用户确认（11-30）**：① 支架分成的基数 = 掠过门 + 绕圈门 + 星尘（与 `m2_economy.py` 一致）；② 存档 `maxDest` 用 Economy 星球序号 1 月球 … 6 海王星，0 = 还没飞过。阶段 A 验收，提交到 `feat/m2-logic` 并保存 Studio；阶段 B（T4 起）等用户安排。
  - **PR #6 审查修复（11-30，已同步 Studio，未保存）**：① 掠过门间隔（1.2 s ÷ 速度，0.6–0.92 s）比服务器判 MISS 的超时（约 0.99 s）短，跳过一道掠过门后下一道先结算、迟到的 MISS 再把连击清零 → 现在 BOOST 某道门前先把前面没输入的门按顺序判 MISS（Play 实测土星配装跳过月球门：MISS → 火星 PERFECT 连击 1 → 木星 PERFECT 连击 2 进狂热，合计 15,363 与手算一致）；② NPC 邻居收入改走 `Rules.settle`（含掠过门和支架分成）；③ 邻居头顶标签只数目的地圈数；④ `RouteShow` 只把月球 / 木星交给 FlightShow，美术给新星加几何后也不会崩；⑤ 「满圈」型号按月球 / 外层星各自的圈数上限判断。
- **11-30 [逻辑] 接口已就绪：多点位 offers 数组、Roll 幸运 / 点位、出售**（M2 阶段 B：T4 → T5 → T6；分支 `feat/m2-logic`，Studio 已同步、逐字节一致，用户 11-30 要求提交并保存（PR #6））
  - **多点位（约定 2）**：存档 `workshop.offers[slot]` / `sold[slot]` 改为数组，一项一座台（长度 = 点位数 1–3，Robux 额外点位 → 4）；第 k 座台的模型名 `PartPad_<部位序号>`（k = 1）或 `PartPad_<部位序号>_<k>`，买的时候传台序 `buy(slot, k)`。没建出来的后排台不显示，但面板里照样能买（站在 Roll 按钮旁）。升点位后服务器发 `padsUnlocked(台数)`，客户端在 `WorkshopView:padsUnlocked` 里留了美术 F3 升起演出的接口，新的一排从下一次 Roll 起参与。`RollReveal.prepare` 仍只收第 1 排（`{slot = tier}`），后排直接切到 `PartPad.setState`。
  - **概率与幸运（T4）**：`Workshop.odds(luck)` 和 `m2_economy.py tier_odds` 一致（幸运乘第 3–5 档，高级不变，基础吃差额，超过 100% 归一）；总幸运 = (幸运等级 + 机器人 + 图鉴 + 鲲宝) × Robux 幸运 ×2 × 药水 ×1.5，由 `Workshop.context(data, extra)` 算出 `{luck, pads, odds}`，跟每次 `workshop` 快照一起下发（第 8 个参数）。机器人 / 图鉴 / 鲲宝先为 0，Robux 在 Studio 用 `Economy.TEST_PASSES.luck2 / extraPad` 模拟。保底按部位逐台计数，连续 10 台没出精英及以上，下一台只在精英 / 史诗 / 传说里抽。Roll 区的概率牌由客户端按当前总幸运改写。
  - **升级（T4）**：`upgradeLuck`（800 / 5,000 / 20,000 / 100,000 / 1,000,000）、`upgradeRolls`（5,000 / 500,000），在 Roll 按钮旁操作；Roll 面板下方有两行升级，面板里买不起的件显示「还差 X · 获取金币」（金币包在 T9 接）。测试面板加了幸运 1x–3x、点位 1–3。
  - **支架 L5–L6（T5）**：数值在阶段 A 已接 `Economy`；这次 Play 用 L6 飞月球完美接住：回收奖金 (9,000 + 250 × 25%) × 2 = 18,125，合计 18,375，和手算一致。造型仍显示 L4，等美术 M6。
  - **出售（T6）**：`sell("部位_档位", 数量)`、`sellDuplicates()`，按原价 × `Economy.SELL_RATE`（0.4）回收；基础件、待组装的件、发射台火箭用着的件不能卖；一键出售每种保留 1 件（背包 + 待组装合计）。入口是家园左侧第 1 个店位（`ShopSlots.Shop_1`）：有 `ShopPrompt` 就挂在它上面，没有就挂在卷帘门上；服务器要求站在店旁。机器人出售等 T7。
  - **测试**：`studio/tests/Workshop.lua` 重写（多点位、升级、context、概率、保底、出售），Edit 里通过；1 万次 Roll（幸运 1x）频率 48.1 / 32.7 / 13.0 / 5.0 / 1.1%，公示 48.8 / 32 / 13 / 5 / 1.2%。Play（session-only）跑通：首抽赠送、升幸运 / 点位、点位 2 → 3、按台购买 10 件、离店出售被拒、出售 1 件 +240、一键出售重复件 +1,600；Roll 面板和回收站面板都能打开，控制台无报错。
  - **需要美术处理**：`RollReveal.PILLAR_H` 只有第 1–3 档，第 4–5 档揭晓会报错（第一次 Play 遇到）。逻辑这边先把传给 `RollReveal` 的档位压到 3（史诗 / 传说先按精英的光柱揭晓，揭晓后台子显示真实档位），美术 F4 补上后去掉。`PartPad.setState` 第 4–5 档正常。
- **11-30 [逻辑] 点火判定窗口按秒数放宽**（用户 11-30 决定；分支 `feat/m2-logic`，Studio 已同步、逐字节一致，**未保存、未提交**）
  - 点火段 1.6 s、彩虹段 0.9 s 后窗口太窄，改为：完美点火 78–92% → **75–95%**（约 0.32 s）；良好 60–97% 不变；超级发射彩虹区 82–88% → **78–93%**（约 0.135 s）。
  - `Rules.ignition`、`IgnitionGauge`（`super` / `perfect` 判断、绿区条 0.75 / 0.2、彩虹区条 0.78 / 0.15，两段的光晕位置和宽度跟着调）；`studio/tests/FlightRules.lua` 加了两段的边界用例。Edit 里 require 克隆件验证：1.18 good、1.21 / 1.51 perfect、1.53 good；3.19 stall、3.21 / 3.33 super、3.35 stall。
  - 设计方案由设计会话同步；Web Demo 不再同步（用户 11-30）。
- **11-30 [逻辑] 阶段 C（一）：11-30 补改 + T7 维修机器人**（分支 `feat/m2-logic`，Studio 已同步、9 个脚本逐字节一致，**未保存、未提交**）
  - **坠毁只给保底（T3）**：`Rules.gateFloor` 给每道门算保底（每圈基础 × 鼻锥，绕圈再乘圈序），`Rules.settle` 坠毁时只合计已飞过的门的保底 × 机器人 / 图鉴 / Robux，回收奖金 0（`bill.floor = true`）；`Economy.CRASH_MULT` 删除。中途离开按坠毁算，只给已飞的门的保底。结算单标题「坠毁 · 保底金币」。`studio/tests/Settle.lua` 的 C 改为保底 14,430（×1.25×2 = 36,075）、离开 390，新增 D：首航坠毁 100、首航普通接住 200。
  - **月球蛋 200 / 600**：`Economy.EGGS[1]` price 200、unlock 0（进游戏就有）；`HATCH_COUNTS = {1, 3}`、`ROBOT_CAP = 200`。`tools/economy/m2_economy.py` 和设计分支三方合并（保留逻辑分支的 `--dump-json` 和月球 3 圈上限，带上坠毁保底和首航抽蛋），报告与设计分支一致（坠毁保底中位 33%）。
  - **T7 机器人**：新模块 `OrbitShared.logic.Robots`（`hatch` / `equip` / `unequip` / `skipEgg`、`slots`、`bonus`、`repairer`、`view`），走 `HomeSession.transact` 的同一套 revision / lastCommand 幂等。抽到的机器人点亮 `index.robots`；有空装备位就自动装备。装备位 1，首次到木星 +1，Robux（`TEST_PASSES.robotSlot`）再 +1。金币加成进结算倍率、幸运加成进 Roll 总幸运。快照第 9 个参数是 `Robots.view`；玩家属性 `Robots` = 装备中的 ID 列表，新 LocalScript `RobotFollow` 在每个客户端给所有玩家生成跟随模型（先用方块 + 稀有度颜色占位，`OrbitShared.RobotKit` 出现后自动改用 `RobotKit.build(id)`）。
  - **蛋台**：家园左侧第 2 个店位 `ShopSlots.Shop_2`（有 `ShopPrompt` 就挂它，没有就挂卷帘门 / 服务器用 `Body` 判距离）；开蛋页和机器人页在 `WorkshopView`（左上角新增「机器人」按钮）。
  - **修火箭（11-30）**：结算单带 `repair` = 装备中稀有度最高的机器人 ID（没有为 nil）；客户端调 `CrashShow.play(area, rocket, {robot = id, rebuild = id == nil})`。**CrashShow 目前还是公用无人机**，等美术 F6 读这两个参数。
  - **T13 首航引导**：首航落地后 guide = `egg`（箭头指蛋台，提示「去左侧蛋台花 200 金币抽第一个维修机器人」，可跳过 `skipEgg`），抽蛋或跳过后进入原来的 `roll`。
  - **测试**：新增 `studio/tests/Robots.lua`（价格 / 解锁 / 自动装备 / 装备位 / 加成 / 修理机器人 / 引导 / 1 万次月球蛋 59.7 / 28.3 / 10.2 / 1.9%），Settle、Robots 在 Edit 里通过。Play（session-only）：抽蛋余额不足被拒、+1000 测试金币、单抽 / 三抽扣 200 / 600、木星蛋未解锁被拒、装备满被拒、卸下 / 装备、跟随模型生成；测试配装飞月球不接 → 坠毁，结算 result = crash、保底 100 × 1.10 = 110、repair = moon_2，与手算一致；控制台无报错。
  - **没做**：T8 图鉴；蛋台上「展示当前最好的蛋」和开蛋演出（美术 F5）；机器人出售；邻居（HarborView）坠毁时用邻居的机器人。
- **11-30 [逻辑] 阶段 C（二）：T8 图鉴**（分支 `feat/m2-logic`，Studio 已同步、逐字节一致，**未保存、未提交**）
  - 新模块 `OrbitShared.logic.Index`：三栏条目（火箭型号 18、常规机器人 12、星球 6；活动 `kun`、限定 `limited_1–3` 不计进度）、`count` / `reached` / `bonus` / `view`、`rocketModels`（从 HomeSession 搬过来）、指令 `claimIndex(tab)`（一次领一个已到达的节点，revision 幂等）。加成按已领节点：三栏的累计金币相加，进结算倍率；100% 节点幸运 +0.1x 进 Roll 总幸运。快照第 10 个参数是 `Index.view`。
  - 新客户端模块 `IndexView`（M2 方案 4.4 布局）：左栏火箭 / 机器人 / 星球 + 新点亮角标（本次进游戏后、没看过的）、机器人栏常规 / 活动 / 限定页签、卡片网格（已拥有 / 未拥有「???」+ 条件 / 未解锁「飞到 X 解锁」）、底部进度条四个节点（到达后点击领取）。入口是左上角「图鉴」按钮。卡片先用文字卡，ViewportFrame 模型和剪影等美术 U 项视觉稿；未拥有的机器人写 Robux 占位价，购买等 T9。
  - **测试**：新增 `studio/tests/Index.lua`，Edit 里通过。Play：测试配装 elite（黄金鼻锥 + 栅格尾翼）飞火星 3 圈不接 → 坠毁保底 2,200（月球掠过 220 + 火星 3 圈 1,980，与手算一致），点亮 `mars_full / mars_rich / mars_craft`、星球 2/6；领星球 25% 节点 → 金币 +3%，再领被拒「还没到下一个节点」；客户端单独实例渲染三栏 18 / 12 / 6 张卡无报错；控制台无报错。
  - **没做**：Robux 买机器人（T9）；角标「已看过」只记在本次会话，不存档。

## [美术] 11-30 · M2 原画第 1 批 + Orbits 新星占位

- 美术会话在 worktree `.claude/worktrees/m2-art`（分支 `feat/m2-art`）上工作，按美术清单 8.5。
- **原画**（用户要求 10 张、每次 2 张、验收后再继续）：`art/concept/A-B4_太阳系六星.png`、`A-C5_Roll区扩建.png`，均待验收。生成脚本在 `art/concept/src/`（Python 写 SVG，Chrome 无头渲染 2400 × 1500）。
- A-C5 里提出了三条改动建议，等用户确认后，再请逻辑会话改设计方案：
  1. **场地纵深**：照设计稿「排距 7、第 1 排不动」，第 4 排会伸出家园背边（z 47.6）约 1.2。建议排距 6.5、第 1 排前移 2，各排 z = 22.7 / 29.2 / 35.7 / 42.2。
  2. **后排价格卡**：第 2–4 排改用紧凑卡（名称 + 价格，高 2.2），卡底 6.0 / 8.4 / 10.8 / 13.2。按默认镜头（z −1、高 13）算视线，16 张卡互不遮挡。设计方案原表里的「卡底逐排 +1」在这个镜头下会被前排挡住。
  3. **全息板和概率牌**：做成后仰 20° 的矮斜面板（顶高约 3.8），分立在按钮两侧，从镜头看过去不挡部件台。
- **Orbits**：`studio/shared/Orbits.lua` 的 `bodies` 新增 mars / saturn / uranus / neptune 占位几何，另加 `O.order`；`shardSize` 优先读 `b.shard`。Studio 已同步（4091 字节，未保存），已通知逻辑会话（D1-Coding）。到家园 0 的距离依次为：月 324、火 475、木 697、土 1190、天 1396、海 1729，六条轨道互不穿过其他星球。
- **第 4–5 档占位（应逻辑会话 Play 测试的报错，11-30）**：AssemblyBay:135 和 AssemblyShow:75 遇到第 4–5 档会报错。
  - 改法：在 BuildLib 的 TIER_COLOR、ENGINE_H、TANK_H、NOSE_H、FLAME 和喷管颜色，RocketKit.FLAME，PartPad 的 NAMES、PRICES、RARITY，以及 RollReveal.COLORS 里补上第 4、5 档（史诗紫 / 传说金橙）。造型先沿用第 3 档，等 M1 按原画 A-D4 换掉。
  - 验证：Studio 和本地已同步（Studio 里的 BuildLib 是去注释版），克隆实测火箭、组装舱、组装演出、部件台的 4–5 档都不再报错。
- **逻辑会话转来的待办**：FlightShow 的 MODEL_OF 只认识 moon 和 jupiter（逻辑会话在客户端暂时把新星映射成木星）→ 随 M5 星球模型一起补；CatchArms.LEVELS 和 PartPad 的显示数值还是 Loop 1 的 → 随 M6 / M1 改成读 Economy（E.BRACKET、E.PART_NAMES、E.PRICE）。
- **原画第 1 批第 2 版（用户反馈，11-30）**：
  - **A-B4**：木星起四颗星各加 4 层特性特效。主画面里木星全开；锁定的三颗星只留最外一层、35% 透明，隔着护盾当预告。画布加高到 2200，底部新增「星球特性特效」拆解带。
    - 木星：大红斑旋涡、两极极光、云带对流、雷暴闪电。
    - 土星：环带冰粒、环面亮弧、北极六边形、星芒。
    - 天王星：冰晶飘雪、寒雾外壳、竖环亮段、冰面闪光。
    - 海王星：超音速风带、大暗斑旋涡、深蓝脉冲、海卫一逆行。
  - **A-C5**：部件台分三级。主画面改为「四排全开」，画布加高到 1960，底部新增「部件台分级 · 正立面」。
    - 第 1–2 排是朴素圆台（用户 11-30 要求也做成圆形）：圆柱台身加一块圆台面板，台面下沿一圈不发光的稀有度色细线。
    - 第 3 排是升级台：沿用现有圆台，加环灯和 4 根镀铬支撑臂。
    - 第 4 排是 Robux 豪华台：紫晶台身加金色包边、八边形底座，底座 8 个喷口用 ParticleEmitter 向上冒金色光点，外加金色光幕。邻居家园只显示光幕、不放粒子。
  - 用户 11-30 验收通过 A-B4、A-C5（第 2 版）。

## [美术] 11-30 · M2 原画第 2 批：A-D4、A-C3

- **A-D4 第 4–5 档部件**（`art/concept/A-D4_第4-5档部件.png`，脚本 `src/a_d4_parts.py`）。8 张卡片标价格和属性（取自经济数值表 v3）；右栏有全史诗 / 全传说整箭对比和档次装饰规则。
  - 史诗（第 4 档）：
    - 流星鼻锥：尖锥 + 紫纹 + 紫晶尖 + 彗尾。
    - 冷凝燃料舱：霜带 + 紫色燃料竖窗 + 太阳能翼板 + 冷雾。
    - 离子发动机：紫线圈 + 蜂窝栅格 + 直筒离子束。
    - 鳍刃尾翼：石墨刀刃 + 紫色发光刃口。
  - 传说（第 5 档）：
    - 王冠鼻锥：金顶 + 冠齿 + 三宝石 + 彩虹宝石。
    - 反物质燃料舱：透明约束舱、彩虹反物质球、金色磁环、电弧。
    - 曲率发动机：金色曲率环 + 空间涟漪 + 金橙尾焰。
    - 星翼尾翼：每侧三片白金羽翼，翼尖星芒。
  - 两档统一规则：史诗用紫色能量环，传说用彩虹光带加 4–6 片悬浮碎片。部件高度沿用第 3 档。
- **A-C3 发射台与回收支架 L1–L6**（`art/concept/A-C3_发射台与回收支架.png`，脚本 `src/a_c3_brackets.py`）。上半是 L1–L6 同比例正立面（L1–L4 照现有 CatchArms），下半是 L5、L6 细节。
  - L5 极光：水晶立柱、S 形极光丝带、深蓝臂、磁力爪、柱顶光帘。
  - L6 星环：白金立柱绕三道星环、环形关节、C 形环抱夹、柱顶带环小星球，台面外圈加一道星环光带。
  - **尺寸建议（待用户确认）**：清单原写 L5 高 14、L6 高 16，但整箭只有 14.8 高，夹爪会夹到鼻锥或高过箭顶。建议臂高改为 L5 12.5、L6 13，夹在燃料舱和鼻锥的接口处；总高靠柱顶装饰做到约 15.5 / 16。确认后改 M6 和 `CatchArms.LEVELS`。
- **用户反馈（11-30）**：
  - **A-D4 再出一版对比**。原版改名为 `A-D4_第4-5档部件_A版.png`（能量科技：紫色能量环 / 金色碎片）；新出 `_B版.png`（脚本 `src/a_d4_parts_b.py`，复用 A 版的版面）。
    - B 版史诗「紫晶装甲」：多面切割晶锥加晶簇、装甲舱加六边形晶核窗和扇形太阳能阵、三环离子推进、能量帆尾翼。
    - B 版传说「日冕天体」：日冕光轮加悬浮冠环、上下分舱夹日核和陀螺环、棱镜分光尾焰、硬光星座翼。
    - 等用户选定一版。
  - **A-C3 的 L6 按第 5 档部件思路重画**：金橙主色、彩虹光带、6 片悬浮碎片、星环外金内彩虹（同曲率发动机的环）、金环关节加宝石、C 形金爪两端红蓝宝石、柱顶金冠托带环彩虹宝石；台面外圈一道金环加彩虹细环。主色改为 FF9A2E。
- **逻辑会话转告（11-30，阶段 B 已提交 65243ac / PR #6，Studio 第 123 版）**：
  1. 第 4–5 档的 Roll 揭晓光柱还没做，逻辑先让这两档显示精英光柱；美术做好 F4 后按档位 4 / 5 接上。
  2. 后排部件台 `PartPad_<slot>_<row>`（第 2–4 排）的接口已就绪，可以开始做 S1 阶梯白模和 F3 升起演出（原画 A-C5 已验收）。
  3. 用户决定去掉公用维修无人机（坠毁只给保底金币）。原画 A-E1 和无人机模型 / 演出暂停，等逻辑会话更新美术清单。
- **逻辑会话的美术清单更新**：改在主目录 `docs/m2-design` 分支，未提交；本 worktree 的清单还是旧版，合并时以那边为准。要点：
  - A-E1 维修无人机原画取消。
  - M4 公用维修无人机取消，CrashShow 不再调无人机。现有无人机模型和 `_DroneReview` 验收台先留着，等用户说删再删。
  - F6 改为：坠毁时由玩家装备里稀有度最高的机器人飞到发射台，约 2 秒修好火箭。还没有机器人时（只可能是首航），火箭回组装舱，复用 AssemblyShow 自动重新组装，再放回发射台。逻辑传机器人 ID 给 CrashShow，没有就传空。
  - 阶段 C 的原画依赖只剩 A-E3。
  - 结算单新增「坠毁 · 保底金币」状态，做 UI（A-F1 / U 项）时要留出这个样式。
- **用户验收（11-30）**：
  - **A-D4 定稿 = 史诗用 A 版 + 传说用 B 版**：`A-D4_第4-5档部件_定稿.png`（脚本 `src/a_d4_parts_final.py`），A / B 两版留档。
    - 史诗：流星、冷凝（太阳能翼板）、离子、鳍刃，紫色能量环 + 发光边。
    - 传说：日冕冠环、陀螺日核、棱镜分光、硬光星座翼，白金流线 + 日冕光轮 + 星座连线。
    - 美术清单 M1 已按此改。
  - **A-C3 验收通过**，L5 / L6 臂高 12.5 / 13 随之确认（逻辑会话转告用户原话「同意改」，它那边 docs/m2-design 的 M6 也已改）；美术清单 M6 已改，做 M6 时 `CatchArms.LEVELS` 的 h 按这个数。
  - 注意：L6 是按 A 版传说语言（王冠、宝石、碎片）画的，和最终选的 B 版传说（日冕光轮、星座）不完全一致，已向用户提出是否统一。
- **L6 B 版对比稿（用户要求，11-30）**：`A-C3_发射台与回收支架_L6-B版.png`（脚本 `src/a_c3_l6b.py`，只替换 L6）。等用户在两版 L6 中选一版。
  - 立柱：白金流线，细金环分段，刻星座连线；柱腰断开悬一颗日核，绕三道陀螺环。
  - 爪：硬光 C 形爪，半透明金加彩虹内边。
  - 柱顶：一块棱镜向上散彩虹，背后日冕光轮。
  - 台面：外圈金环加一圈星芒。
  - 每个元素都对应 A-D4 定稿里的一件传说部件。
  - **用户决定保留 A 版 L6**（王冠、宝石、悬浮碎片）。B 版对比稿留档不用；美术清单 M6 的描述本来就是 A 版，不用改。

## [美术] 11-30 · M2 原画第 3 批：A-C4、A-E3

- **A-C4 家园店铺 ×3**（`art/concept/A-C4_家园店铺.png`，脚本 `src/a_c4_shops.py`）。主画面是从家园中心朝 −X 看的正立面；店铺同一比例，间距压缩显示。另有俯视位置图和各店说明。
  - **店位分配（美术提案，待确认）**：Shop_1（z −15.6，离出生点最近）放机器人蛋台；Shop_2（z 0，正中）放 Robux 礼包台；Shop_3（z 15.6，挨着 Roll 部件区）放回收站。
  - 回收站：白色工业小屋、屋顶投料斗（绿光圈）、正面回收舱圆窗（绿色旋涡）、金币滑槽和接币盘。F8 出售时，部件化成光点飞进斗里，金币从滑槽喷出。
  - 机器人蛋台：不做屋子。双层圆台、青色悬浮环和光柱，当前最好的蛋悬浮慢转，右侧是该蛋传说机器人的全息投影，背后拱门招牌；前牌是三颗蛋和单抽价。
  - Robux 礼包台：金边六边形展台、大金礼盒配彩虹丝带、王冠形顶棚，4 张通行证小卡绕礼盒转。
  - 三店通用：占地沿用 7.6 × 7.6，高度放开到约 9；每店点光源 ≤ 2；邻居版去掉动画、字和小件。
- **A-E3 维修机器人 16 款 + 3 个蛋**（`art/concept/A-E3_维修机器人与蛋.png`，脚本 `src/a_e3_robots.py`）。加成取自经济数值表第 6 节；每款标了修理工具，供 F6 使用。
  - **名字为美术提案，待确认**：
    - 月球蛋：扳手豆、月兔修理员、环坑扫描仪、月辉骑士。
    - 木星蛋：条纹焊工、风暴螺旋桨、红斑巨钳、木卫指挥官。
    - 海王星蛋：冰晶小锤、深海潜修、极风修补者、海王三叉。
    - 限定：黄金工匠、霓虹喵、像素龙。
    - 活动：鲲宝。
  - 蛋：月球蛋（银白加坑纹，裂成 5 片）、木星蛋（条带加红斑，裂成 6 片）、海王星蛋（深蓝加冰晶，裂成 6 片冰壳）。
  - 通用规则：身高约 2.5 格，20–60 件。拖尾按稀有度：普通无、稀有蓝、史诗紫、传说彩虹。
- **用户反馈（11-30）**：
  - A-C4：
    - 机器人蛋台验收通过。
    - Robux 礼包台简化为矮圆台上一只大金礼包（彩虹丝带 + 蝴蝶结），内容交给 UI，头顶提示牌写「R$ 礼包 · 4 张通行证」。
    - 回收站简化为一只白色大回收桶，带绿色投料口和回收标志，头顶提示牌写「回收站 · 出售」。
    - 两店名字都改用 BillboardGui 提示牌，不做实体招牌。
  - A-E3：传说按蛋逐级加码，月球 < 木星 < 海王星。
    - 月辉骑士去掉月牙翼，大光晕换成小光晕。
    - 木卫指挥官加背后风暴旋涡和木卫之间的电弧，体型 ×1.08。
    - 海王三叉加冰晶翼、海浪披风、双冰环、飘雪、冰冠、大光晕，三叉戟尖端发光，体型 ×1.12。
  - 用户随后决定：**A-C4 验收通过**（含店位分配）；A-E3 的**月辉骑士恢复第一版**（月牙翼 + 光晕），木卫指挥官、海王三叉保留加强版。
  - **A-E3 验收通过**（名字随原画确认）。

## [美术] 11-30 · M2 原画第 4 批：A-E4、A-B5

- **A-E4 星鲲**（`art/concept/A-E4_星鲲.png`，脚本 `src/a_e4_kun.py`）。
  - 主画面：巡游现场，木星轨道上空。
  - 巨鲲：鲸形，钝圆大头，半透明星云身体，光点和星芒鳞片，金色祥云纹，背脊一道光线，金色长须和额头金印；胸鳍、背鳍、尾鳍都是飘带。
  - 掉落光球：被点中的爆开、飞向火箭；被别人抢走的变灰。顶部有 U17 横幅示例。
  - 右栏：
    - 身体结构：头 + 12 节骨节沿样条游动 + 尾鳍；全长约 300 格、最粗约 40 格；远景版去掉鳍和须。
    - M8 拾取物：光球（金色玻璃球裹金币）、幸运药水（绿色三叶草药水瓶）、鲲鳞（彩虹珠光鳞片）。
    - F7 四格流程：预告、游来、抢夺、离去。
    - F11 药水光环、U17 结束公告。
- **A-B5 星系之门**（`art/concept/A-B5_星系之门.png`，脚本 `src/a_b5_gate.py`）。
  - 主画面：关卡 2 预告最后一帧，电影黑边 + 字幕「新的星系即将开放」，海王星在前景，右侧是虫洞。
  - 虫洞分四层：金 / 青两道吸积环、4 条旋臂、星云内核（第二星系：青绿 + 品红，内有晶体陌生星球加斜环）、吸入粒子。
  - F10 分镜约 6 秒，只在第一次到达海王星时播：绕完海王星 → 转向边缘 → 推近 → 闪过第二星系，内核里出现 1–2 件关卡 2 部件剪影。
  - 摆放建议：海王星外侧约 450 格，直径约 300。预告前不显示；预告后常驻，转慢、内核压暗、挂「即将开放」。

## [美术] 11-30 · A-E4 星鲲第 2 版（鲲鹏形态）

- 用户给了一张「星际鲲鹏」参考图，要求借鉴它的原型思路。A-E4 按鲸身 + 鹏翼重画（脚本 `art/concept/src/a_e4_kun.py`，同名 PNG 覆盖第 1 版）：
  - 鲸身：吻部略尖的流线鲸形；深蓝背，两排金边弧形鳞甲，背脊金线带蓝色辉光；珍珠白腹，带鲸喉褶，背腹分界是一道金线。
  - 头：金色头冠甲、蓝色发光眼、深色嘴线。去掉第 1 版的金色长须、额头金印和祥云纹。
  - 鹏翼：肩部一对羽翼。远侧大翼向上、向后扬起（12 片飞羽），近侧小翼向下、向后（10 片）。深蓝飞羽金边，配浅色覆羽、金色前缘翼骨，半透明能量翼膜上有星纹。
  - 体侧一团旋涡星系（紫粉双旋臂、白色亮核）；小背鳍；鲸尾两叶；尾后拖 5 条星云流带。
  - 游戏做法：头 + 12 节鲸身 + 尾鳍，骨节沿样条跟随；翼慢扇；翼膜、尾迹用 Neon / Beam / Trail；体侧星系用贴图。远景版去掉羽片细节和尾迹，只留剪影 + 星系。全长约 300 格（不含尾迹）。
  - 光球、拾取物、F7 流程、F11、U17 不变。
- 名字暂时仍叫「星鲲」（标题注「鲲鹏形态」），是否改名为「鲲鹏」由用户决定。待用户验收。


## [美术] 11-30 · A-E4 星鲲第 3 版（照参考图重做造型）

- 用户反馈第 2 版和参考图的鲲鹏形状差距太大，要求照截图重新设计。对照参考图的主画面、三视图、细节格重做 `a_e4_kun.py` 的造型部分（PNG 覆盖第 2 版）：
  - 体型：修长鲸身，斜向上游；头最厚（约在体长 20% 处），往后一路收细成细长尾柄，体长约为最大厚度的 5.4 倍。第 2 版的胖鲸身、竖直大扇翼、两叶鲸尾都去掉了。
  - 头：头顶一排金白冠刃向后上方掠起，层层叠压，眉上还有一排短甲；蓝色发光眼；白色下颌和鲸喉褶占头部下半，嘴线即白腹金色分界线。
  - 鹏翼：背上一对，后掠。金色前缘骨先抬起，再向后上方伸到翼尖。飞羽沿前缘朝后下方垂挂，越近翼尖越短越平，下面衬半透明能量翼膜，配星纹和星点。远侧翼高、大，近侧翼略低、略小。
  - 腹前一对座头鲸式长胸鳍（主鳍刃 + 后缘羽状分片）。背脊一排后掠小棘，尾柄上下各有小鳍，末端分叉尾。
  - 鳞甲改成金缮碎瓷式的不规则碎甲（行缝起伏、列缝错位后掠，部分甲片提亮），加了几条蓝色能量脉络；体侧旋涡星系移到中段、在近侧翼下方露出。
  - 尾迹改成 6 条宽窄起伏的星云流带（半透明丝带 + 亮芯 + 星尘）。
  - 右栏「身体结构」改为侧视 + 俯视两图（参考图三视图的做法）。巡游流程缩略图换成新造型，光球、拾取物、F11、U17 不变。
- 用户要求体内星云再大一些：星系半径从 0.6 加到 1.05 个身体厚度单位（直径约等于该处身体厚度），改成「深色底 + 径向渐变星云盘 + 中段最粗的粉紫双旋臂 + 蓝色伴臂 + 星尘」，盖住下面的金纹碎甲；位置在体长约 46% 处，从近侧翼下方露出。
- **11-30 用户验收通过**（第 3 版 + 放大星云）。名字仍叫「星鲲」，是否改名「鲲鹏」由用户决定。

## [美术] 11-30 · A-B5 星系之门外侧虫洞特效（A / B 两版对比）

- 用户要求在星系之门外侧加符合虫洞的特效，出一版符合当前主题的、一版夸张的做对比。`a_b5_gate.py` 加了 `MODE`（A / B）和 `outer_fx()`（门后层 + 门前层），一次出两张：`art/concept/A-B5_星系之门_A版.png`、`_B版.png`。无特效的原版 PNG 不动，留档。
  - **A 版（主题一致，可常驻）**：时空网格漏斗（虚线同心椭圆 + 扭向中心的经线）、引力透镜光晕（淡蓝柔光带 + 白色细环）、被透镜拉成短弧的星光、3 股金 / 青 / 紫星尘螺旋吸入吸积环、两道慢脉冲紫色光环。做法：网格、光晕各一张贴图 + 1 个星尘发射器。
  - **B 版（夸张，只在 F10 预告里开）**：满屏星光漩涡（约 70 条长弧光带往中心卷）、色散爱因斯坦环（品红 / 青 / 白三层错位）、更亮的青色网格、上下两道喷流（从内核边缘射出，不挡第二星系，带光结）、12 道品红 / 青 / 白电弧、14 块被拉长撕扯的碎石（带拖尾）、三道冲击波、6 股星尘流。做法：喷流 Beam ×2、电弧、碎石、星光漩涡贴图；常驻时退回 A 版的网格 + 光晕。
  - 右栏分层图加了第 5 层说明，分镜第 3、4 格和摆放说明也按版本带上特效。
- **11-30 用户定稿：组合用**。平时常驻用 A 版外侧特效；F10 预告推近（第 3 格，2.5–4 s）时约 1 秒升到 B 版强度，加上星光漩涡、喷流 ×2、电弧 ×12、碎石 ×14、冲击波；镜头结束后 2 秒退回 A。
  - 脚本加了 `MODE = "F"`（定稿），一次出三张：`A-B5_星系之门_A版.png`、`_B版.png`、`_定稿.png`。定稿主画面是预告最后一帧（B 强度）；分层图缩略图是常驻状态（A）；分镜第 3、4 格是 B；摆放说明写了「常驻」「F10」两行。
  - 给 M9 / F10 的实现约定：外侧特效分两档，A 档常驻（网格漏斗、透镜光晕两张贴图 + 1 个星尘发射器），B 档只在 F10 里打开，结束后关掉。

## [美术] 11-30 · A-F1 M2 UI 套件 ①（控件规范 + Roll 升级）

- A-F1 覆盖 U1–U20，一张放不下，分 4 张：① 控件规范 + Roll 升级（U1–U3）、② 机器人与出售（U4–U7）、③ 图鉴与商店（U8–U10）、④ HUD 与组装（U11–U20）。先出 ① 给用户定风格。
- 新增公用控件库 `art/concept/src/ui_kit.py`（4 张共用）：颜色和按钮色调照抄 `UIStyle.lua`（ink / muted / panel / edge + 9 个 TONES），新增 `robux`（R$ 绿）、`danger`（警告红）两个色调；夜空玻璃面板、胶囊按钮（渐变 + 顶部高光 + 外发光 + 色调描边字）、圆形入口按钮 + 红点、稀有度卡底（部件 5 档、机器人 4 档 + 限定 + 活动，传说彩虹描边）、14 个图标、进度条、等级点、大数字缩写 `fmt()`、改良版价格卡 `price_card()`（档位标签改白底深描边，A-C5 原版标签在同色底上看不清）。
- ① 内容：左栏控件规范（色板、按钮及买不起 / MAX 状态、稀有度底色、卡片 4 态、图标、进度条与数字缩写、动效）；右栏 U1 Roll 升级面板两态（金币够 / 买不起 + 金币满级只剩 R$ 格）、U2 价格卡 5 档 + 买不起样式、U3 概率牌 1x 与 3x（幸运来源逐项胶囊：加法用 +、乘法用 ×）。
- 用户反馈：图标要改成 Roblox 平台常见设计（给了背包、按钮 X4 MONEY / +10 LUCK、INDEX 书、现金计数器、SHOP 篮子、商店界面截图），UI 里的图标要有黑色描边。网上查了 Roblox 常用图标包（itch.io 上 RhosGFX 的 Vector Icon Pack 等）的画法后改了 `ui_kit.py`：
  - **图标** `vicon(name, cx, cy, size)`：20 个，100 × 100 框里画；主体 = 粗黑描边 `#16162A` + 向下的厚边 + 底部暗面 + 左上高光，细节层描细边。金币、金币堆、Robux（通用六边形，不用官方图形）、幸运、点位、图鉴（蓝书）、背包（棕色皮包 + 金扣）、商店（红篮子）、蛋、药水、火箭、星球、×2、锁、礼包、奖杯、皇冠、星、维修、设置。旧的 `coin()` / `clover()` 等保留为兼容包装。
  - **按钮**：粗黑描边 + 底部加厚 + 左上→右下亮色渐变 + 上半高光 + 黑色粗体字（英文用 Arial Black）；色调表 `BTN`（主操作黄橙、领取金黄、确认黄绿、Robux 绿、通用蓝白字、警告红白字、禁用灰，另有参考图的 sun_sky / lime_orange）。
  - **标签字** `rlabel()`：白字粗黑描边（参考图 INDEX / SHOP）。**分类方块按钮** `tile()`：亮色渐变方块 + 粗黑描边 + 大图标 + 压底边的标签（参考 Shop 左栏），用于 U14 入口栏和商店页签。
  - 面板加粗黑外描边，标题改白字黑描边，关闭按钮改红圆白叉；稀有度卡和价格卡也加黑描边。面板底色仍是 UIStyle 夜空深蓝。
  - ① 重出（画布加高到 2400 × 1780，加了图标 20 个和分类方块按钮两节）。实现时 `UIStyle` 的按钮和图标要跟着改（M2 能用版再做）。
- 用户问按钮字为什么是黑色（当时照参考图 X4 MONEY 的黑字做的）。按用户同意的方案改为：**按钮文字统一白字粗黑描边**（同商店截图 Buy 1 / Buy 3、INDEX 标签），只有禁用 / 买不起的灰按钮保留深灰字，区分不可点。① 已重出。
- 用户定：**面板保持夜空底色**，继续做 ②③④（11-30 当天全部出完，待验收）：
  - **② 机器人与出售**（`A-F1-2_机器人与出售.png`，脚本 `a_f1_2_bots_sell.py`）：U5 开蛋页（木星蛋居中在转台上，左右箭头切换，月球蛋半透明、海王星蛋剪影 + 锁；右侧 4 款机器人卡 + 稀有度 + 概率 60 / 28 / 10 / 2%，未拥有为剪影；「抽 1 个 10,000」「抽 3 个 30,000」）、U6 开蛋结果（3 张卡 + 光芒，新获得的史诗卡外发光 + NEW，重复卡写「重复 · 可出售」；装备 / 好的）、U7 机器人背包（左：装备位 2 / 3，第 3 格锁 + R$「装备位 +1」，加成合计 金币 +65% / 幸运 +0.7x；右：星球页签 + 「装备最好的」+ 5 列网格，✔ 已装备、×N 重复、红点新获得）、U4 出售页（部件 / 机器人页签，勾选 + 数量加减，不可卖的条目灰掉写原因，底栏已选件数 + 合计 + 「卖出」，「一键卖出重复件」；回收价 40% 占位）。
  - **③ 图鉴与商店**（`A-F1-3_图鉴与商店.png`，`a_f1_3_codex_shop.py`）：U8 图鉴（左栏 火箭 / 机器人 / 星球 分类方块 + 角标；常规 / 活动 / 限定页签；3 蛋 × 4 稀有度网格，未拥有显示 R$ 9 / 19 / 49 / 99，海王星行剪影 + 锁；底部进度条 4 个节点 +3 / +6 / +10 / +15%，已领打勾、可领的礼盒跳动 + 光芒 + 「领取」）、U9 金币包（按最远星球：木星档 30K / 90K / 240K，金币堆逐级变大，大包「最划算」，R$ 价格占位）、U10 通行证（照参考图：左边 R$ 价格、右边大渐变胶囊，金钱 / 幸运 ×2、额外点位 / 机器人装备位 +1，已拥有的变灰写「已拥有」）、星球栏缩略（6 张大卡，卡底 = 星球色）。新增图标 `bot`（机器人头）。
  - **④ HUD 与组装**（`A-F1-4_HUD与组装.png`，`a_f1_4_hud.py`）：HUD 合成画面（U17 横幅 + 金色倒计时、U13 金币计数器 124.9K + 绿色「+」、U18 药水倒计时 / 金钱 ×2 / 幸运 ×2、U14 左侧 3 个分类方块 + 红点、U19 「木星已解锁！新的机器人蛋开放 · 装备位 +1」、U20 黄色粗描边箭头指向蛋台 + 气泡），U16 结算单（正常：逐门掠过门行、绕圈、回收、小计、加成胶囊、合计 26,755 示例；坠毁：只列「保底金币」一行），U15 掠过门判定（和绕圈门同套，飘字 72%），U11 组装舱（5 档发动机卡，史诗外发光、传说彩虹描边；航线预览六星路线 + 掠过门标记 + ×3 圈；Δv 条按星球色标门槛；发射按钮），U12 支架升级牌（L5 → L6：固定奖金 3,000 → 9,000、分成 20% → 25%、窗口 0.42 → 0.48 s，价格 300,000 / MAX）。
- 用户要求再做一版「画面简洁」的做对比：`A-F1_简洁版对比.png`（脚本 `a_f1_clean.py`）。同一批 6 屏（Roll 升级、开蛋、机器人背包、回收站、图鉴、HUD）：保留粗黑描边图标 / 按钮和白字黑描边；去掉外发光、渐变、按钮高光条、光芒、装饰星、页签 / 说明字和副标题；面板、卡片、按钮都用纯色；每屏只留关键信息（如 Roll 每行只有图标 + 名字 + 「1x → 1.25x」+ 价格，开蛋只留蛋 + 4 格概率 + 两个抽取按钮）。
- 用户要求其他页面也出简洁版供筛选：`A-F1_简洁版对比_2.png`（脚本 `a_f1_clean2.py`，复用 `a_f1_clean.py` 的纯色面板 / 按钮 / 卡片）。包含 U2 价格卡（纯色档位卡 + 名字 + 价格，买不起红价 + 「还差」+「获取」）、U3 概率牌（色点 + 档名 + 百分比，去掉进度条）、U6 开蛋结果（无光芒，3 张纯色卡 + NEW）、U9 金币包（纯色卡 + 金币堆 + 数额 + R$）、U10 通行证（一行一项：图标 + 名字 + ×2 / +1 + R$ / 已拥有）、U16 结算单（门和圈 / 回收 / 加成三行 + 合计；坠毁只有保底）、U11 组装舱（5 张纯色部件卡、六星路线、Δv 条、发射）、U12 支架牌（L6 三项新数值 + 价格）、提示类（U19 解锁条、U18 三个 buff、U15 小一号飘字、U20 箭头）。
- **11-30 用户筛选结果**：U4 回收站、U8 图鉴用简洁版；其余页面用第一版（详细版），但 U7、U10、U11、U16、U12 页面内描述太复杂、字太多，要精简。已改：
  - ② 的 U4 换成简洁版 `s_sell`（随面板高度显示 5 行）；③ 的 U8 换成简洁版 `s_codex`（行高、左栏按面板大小缩放）。
  - U7：去掉面板副标题、「第 1 格 · 默认」等格位说明、「第 3 格」字样（只留锁 + R$「+1」）、「加成合计」标题、网格卡上的加成行、底部图例说明；页签「全部 10」改「全部」。
  - U10：去掉副标题和每行下面的效果说明；R$ 价格改为占位数字 99 / 149 / 99 / 79（标题注明占位）。
  - U11：去掉副标题、卡片上的属性行和档位字、每张卡的「装上」按钮（已装的用绿勾）、航线副标题和「门」字、Δv 门槛数字和说明行；「航线预览」改「航线」。
  - U16：正常版合并成三行（掠过门 ×2 / 绕木星 3 圈 / 回收），去掉小计和公式；坠毁版去掉「维修机器人正在修火箭…」和备注。
  - U12：去掉副标题、回收奖金公式、MAX 按钮和「满级状态」说明。

## 12-01 · M2 会话记录

- **12-01 实测反馈（设计会话）**：
  - **Roll 交互简化**：去掉 Roll 结果面板，按 E Roll 后直接在台上揭晓，走到部件旁按 E 购买，买不起不显示「还差 X」；幸运 / 点位升级改为 Roll 按钮旁升级牌上的按钮（写「升到多少 + 价格」），不再弹屏幕面板。
  - **Roll 概率按进度开放档位**：月球 70/30 → 火星 58/32/10 → 木星 52/32/12/4 → 土星起 48.8/32/13/5/1.2；开放精英前不计保底；取消 11-30 的前期诱惑设计。`m2_economy.py` 加 `TIER_GATE`，报告重跑（节奏基本不变，海王星 16:53、86%）。经济表 v3.2。
  - **新星球解锁过场**（F1，火星等四颗）提前，第一次组装出能飞到新星球的火箭时播放；**组装舱部件图标**按部位 × 档位出 20 张。
  - 以上已写进设计方案、M2 设计方案、经济表；等实测结束后交给逻辑会话（Roll 交互、升级牌按钮、`Workshop.odds` 加档位开放、解锁触发）和美术会话（F1、部件图标、升级牌按钮样式）。

- **12-01 [逻辑] 阶段 D：T11 星鲲巡游 → T9 Robux → T12 关卡 2 预告 → T13 提示箭头**（分支 `feat/m2-logic`，Studio 已同步、12 个脚本逐字节一致，**未保存、未提交**）
  - **T11 星鲲巡游**：共享规则 `logic.Kun`，服务器 `KunEvent`，客户端 `KunShow`。全服每 4 分钟一次，提前 20 s 预告；新玩家进服 8 分钟后还没抢到过光球，下次发射时单独来一次，到 10 分钟还没发射就直接预告。光球按 seed 生成，每颗星的轨道上 8 颗，玩家只看得到自己正在绕的那颗星。服务器判定：事件 / 光球存在、此刻亮着、时间戳合理、没被抢、玩家正在飞且这颗星在航线上；先到先得，广播 `kunTaken`。每颗 = 目的地每圈基础 × 1.5 × (1 + 机器人金币)；5% 幸运药水（5 分钟 ×1.5，可叠加时长）；1% 鲲鳞，10 片换「鲲宝」（金币 +50%、幸运 +0.5x，装备后生效）。一趟抢到的东西落地时和本趟收益一起写盘（坠毁也保留），结算单多一行「星鲲光球」。结束时全服公告抢得最多的玩家。Robux 金钱 ×2 不作用于光球（按清单公式）。
  - **T9 Robux**：服务器 `Monetization`。通行证进服查一次、买到后刷新；开发者商品走 `ProcessReceipt`，存档 `purchases[receiptId]` 幂等，写盘成功才返回 Granted。金币包按已到达最远星球发；机器人直购只卖已解锁蛋里还没点亮的和 3 款限定，鲲宝不卖。所有 ID 还是 0：Studio 里直接模拟购买成功（同一条发货路径），通行证再点一次取消；线上提示「商业化阶段开放」。入口：礼包台（第 3 店位）Robux 页、Roll 面板（幸运 ×2、额外点位）、机器人页（装备位）、Roll 价格卡「获取金币」、图鉴未拥有机器人卡片、测试面板。金币计数器旁的「+」没做（礼包台和价格卡已覆盖，等 UI 视觉稿一起定位置）。
  - **T12**：首次飞海王星那趟，最后一道门判定后（返航前）发 `level2Teaser`，只发一次（`seenLevel2` 随结算存档）。客户端占位：远处紫色光环 + 提示，镜头转向留给美术 F10。
  - **T13**：引导结束（guide = free）后，第一次攒够 300 金币指向支架升级牌，800 金币指向 Roll 台（幸运）；点提示条「×」关闭（`dismissHint`），升级过对应项也自动消失。500 金币蛋台由首航后的 egg 引导负责。
  - **测试**：新增 `studio/tests/Kun.lua`（光球生成、窗口、金币、2 万次掉落 4.9% / 0.9%、写盘、鲲宝、直购规则），`studio/tests/Workshop.lua` 加提示箭头用例，Edit 里通过。Play（session-only）：`testEvent` 后起飞前点光球无效；飞月球时每颗光球连发两次只发一次奖，4 颗 +600 进结算单；金币包 +4,000；幸运 ×2（1 → 2）、额外点位（1 → 2 台）、装备位（1 → 2）生效，取消后恢复；直购 moon_4 / limited_2 到账并装备，重复买、未解锁蛋、鲲宝被拒；金钱 ×2 + 海王星：最后一道门（19.2 s）后收到预告、返航 21 s，结算 money = 2；第二趟海王星不再预告。控制台无新报错。
  - **待定 / 没做**：限定机器人加成（暂取木星传说）和 Robux 占位价格；金币计数器「+」；两个客户端同时抢同一颗光球没有实机验证（服务器按到达顺序只认第一个，单客户端连发两次已验证）；新玩家保底只做了代码，没等 8 分钟实测。
- **12-01 [逻辑] 改名「星系之门」→「虫洞之门」**（美术会话转达）：`D1_Milestone2_设计方案.md` 第 30、50、63、77、262 行和 `火箭发射游戏设计方案.md` 第 352 行已改（第 77 行「星系之门虫洞」改成「虫洞之门」，避免重复）。美术清单 A-B5 / S4 / M9 三行由美术分支改，本分支未动；代码和预告字幕里没有这个名字。未提交。
- **12-01 [逻辑] UI 改英文 + 接 UIStyle.R 收尾**（Studio 已同步、逐字节一致，未保存；git 未提交）
  - 被打断时 Studio 里的 `WorkshopView`、`IndexView` 两个模块不见了（整文件替换做到一半），已按本地文件重建；`Text` 加 `CARD_KIND`，`WorkshopView` / `IndexView` 的稀有度键改从 `Text` 取（`UIStyle.R.RARITY` 的键是中文，只当颜色键、不显示）；`Index.lua` 删掉没人用的中文名表。
  - 修 `WorkshopView.button`：父级是 ScreenGui 时读 `ZIndex` 报错，Studio 的 TEST 按钮会让整个面板初始化失败。
  - 逻辑文件里（客户端、服务器、shared/logic）代码中的中文显示文字已清零（注释不算）。Play 首飞（月球 450）：HUD、结算单、引导气泡、入口栏全英文，控制台无报错。场景里剩下的中文都在美术归属的对象上（组装舱屏幕和停靠卡、部件台槽位牌和价格卡档位、概率牌第一行、店招「即将开放」、支架牌和升级按钮），等美术会话换完再跑一次。
  - **复测（美术换完场景文字后）**：Play 首飞（月球 450）全程扫 PlayerGui、家园和整个 Workspace 的文字和 Prompt，中文 0 处，控制台无报错。
- **12-01 [逻辑] A-F1 逐页精修（U1–U20 + 金币「+」）**（Studio 已同步、逐字节一致，未保存；git 未提交；等 D1-Loop1 验收）
  - 新模块 `StarterPlayerScripts.Pages`（WorkshopView 传入辅助函数）：U1+U2+U3 Roll 升级、U4 回收站、U5 开蛋轮播、U6 开蛋结果（全屏光芒 + EQUIP / OK）、U7 机器人背包、U9 / U10 商店两个页签、U11 组装舱（航线星链 + Δv 条）、U12 支架牌、U16 结算单（正常 / 坠毁 · 保底金币）、U19 新星球解锁横幅。U8 图鉴加蛋列和稀有度角标；U14 入口栏红点（图鉴未看条数、新机器人种类）；U18 增益图标按原画排序；U13「+」打开商店金币包页。
  - 逻辑：`Robots` 新增 `equipBest`；`Text` 加 `CARD_KIND`、`PASS_NAME`；接上美术 S1 的 `PartPad.setRows`（有这个函数时才调）。
  - 预览方法：`ServerStorage._PreviewHarness`（StringValue，Archivable = false）用假数据在 `StarterGui._LogicPreview` 搭面板截图，克隆 OrbitShared 避开模块缓存；用完会删预览。截图在 `art/ui/review/`。Play 里首飞 → 结算单 → 解锁横幅 → 商店 / 背包 / 图鉴 → 开蛋结果 → EQUIP 全部跑通，无报错。
  - **暂停点（12-01，额度）**：第 1 组改动已同步 Studio；第 2、3 组验收意见（回收站 DUPLICATES 小标题、装备位最多 3 格 + REACH JUPITER / +1 SLOT 锁格、图鉴 EVENT / LIMITED 红点、金币包叠金币）只改了本地 `Pages.lua` / `IndexView.lua`，**还没同步 Studio**。继续后：同步这两个文件 → 截世界价格卡（等美术 PartPad st.need 同步）和 U11 → 发第 4 组（U11、U12、U16 正常 / 坠毁）给 D1-Loop1。
- **12-01 [逻辑] UI 精修收尾（D1-Loop1 验收全部通过）**：四组意见都已改完并同步 Studio（字节一致，未保存、未提交）——面板 / 图鉴从屏幕 152px 起不压 Buff 行；部件卡暂统一火箭图标；概率条传说行用 R.RAINBOW；开蛋页标题栏金币余额；回收站「DUPLICATES · sold together」小标题；装备位最多 3 格（REACH JUPITER / +1 SLOT 锁格）；图鉴 EVENT / LIMITED 红点（按页记已看）；金币包按档叠金币；组装舱、支架牌收高；结算单内置 CLAIM / OK 按钮、两卡等高、坠毁说明含 fever；星鲲横幅文案；TEST 挪左下；入口栏间距 100px。接上美术接口：`PartPad.setRows(…, animate)`、`OddsBoard.set`、价格卡 `st.need`。新增 `Robots` 的 `equipBest` 单测（Studio 通过）。总览截图 `art/ui/review/overview_final.jpg`。
  - 阶段 E：625 组合对照不重跑（`Rules.performance` 未改）；新档完整实测暂不做（占 Studio、耗额度），计划见 `docs/M2_实测计划.md`，等用户决定。
  - **暂停点（12-01，额度）**：RollBoard.set 已接进 WorkshopView 并同步 Studio；美术后加的 luckNeed / rollsNeed / luckLevel 三个字段只改了本地 WorkshopView（31,660 字节），**还没同步 Studio**，恢复后先同步这一处。
  - **恢复后**：升级板三个新字段已同步 Studio，WorkshopView 与本地一致（31,660 字节）。待命；完整实测等用户决定。
  - **S3 店铺接线**：美术换了三店白模（Shop_1 = eggs、Shop_2 = gift、Shop_3 = sell，Body / Shutter 已删），旧代码写死店序号并等这两个零件，会卡住。HomeSession / WorkshopView 改为按属性 `ShopKind` 找 `ShopPrompt` 挂点（Attachment），服务器用 WorldPosition 判距离；Play 冒烟三店 Prompt 都在、无报错。两文件已同步 Studio、字节一致。
  - **新星解锁外观**：WorkshopView 新增 `View:planets()`，存档 maxDest 到达火星 / 土星 / 天王星 / 海王星后，客户端关掉该星的护罩、锁图标、锁定标签、外发光，门设为 normal（木星仍由 JupiterReveal 管）。已同步 Studio、字节一致（33,283）。用户 12-01 开始亲自实测，实测结果填进 `docs/M2_实测计划.md`。
  - **12-01 实测反馈（逻辑部分）**：① `Economy.TIER_GATE` + `Workshop.odds(luck, maxDest)`：只到月球 70/30、火星开精英 58/32/10、木星开史诗 52/32/12/4、土星起全开；精英没开放时保底不计数。② Roll 后不再弹结果面板，部件留在台上，提示「走到部件前按 E 购买」；价格卡和升级牌不再传 need（不显示「还差 X / 获取金币」）。③ 幸运 / 点位升级改到 RollBoard.Board 上的两个 ProximityPrompt：E 升幸运、F 加点位（满 3 台后 F 打开 Robux 第 4 台通行证），800 金币提示箭头改指升级牌。④ 存档新增 `workshop.reach`（组装过的火箭能到的最远星）：首次组装出能到新星（火星 / 土星 / 天王星 / 海王星）的火箭时提示「XX IN RANGE!」并立即撤掉该星护罩、调 `PlanetFX.setLocked(m, false)`；木星仍走 JupiterReveal。⑤ 存档新增 `workshop.legend`：每个部位第一次 Roll 出传说件时提示「LEGENDARY PART APPEARED!」。Studio 已同步（WorkshopView 36,048，部件图标改为 R.ICONS 里有 nose / tank / engine / fins 就自动用，没有仍用火箭 / Workshop 12,647 / Economy 10,001，哈希一致），Workshop 测试通过（含档位开放、保底、reach、legend），Play 冒烟无报错。未保存、未提交。20 个部件图标等美术给名字后接。
- **12-01 [逻辑] 接美术 F4（RollReveal 支持 1–5 档）**：WorkshopView / HarborView 调 RollReveal 时不再 `math.min(tier, 3)`，直接传真实档位；自家 Roll 开出第 4 / 5 档时按 `show.duration` 实时播（保留传说蓄力和停留），1–3 档仍压进 1.2 s。邻居家园（HarborView，lite）仍按 1.2 s 播。已同步 Studio，字节一致（WorkshopView 36,216 / HarborView 8,087），Play 未看。未保存、未提交。
- **12-01 [逻辑] 会话分工**：用户决定逻辑改动只由新逻辑会话（D1 逻辑新会话，本 worktree）做；旧会话 D1-Coding（同一 worktree）不再改文件，避免两个会话同时写。
- **12-01 [逻辑] 接蛋图标**：美术上传 7 个图标并写进 `UIStyle.R.ICONS`（部位 nose / tank / engine / fins 由 WorkshopView 自动启用；蛋 egg_moon / egg_jupiter / egg_neptune）。`Pages.lua` 开蛋页大蛋、两侧小蛋、HATCH 按钮和 `IndexView.lua` 图鉴蛋列改用 `egg_<key>`，图标自带颜色，去掉 EGG_TINT 染色（开放 = 原色，两侧压暗 35%，未开放仍压深色 + 锁）。已同步 Studio，字节一致（Pages 59,367 / IndexView 16,220）；Edit 预览截图 `art/ui/review/egg_icons.jpg`。Play 未看。未保存、未提交。

## [美术] 12-01 · A-F1 U8 图鉴改回详细版并减字

- 用户截图圈出 U8 详细版里的副标题和「只有机器人栏有这 3 个页签…」说明，要求**图鉴用详细版**，多余的字去掉。③ 的 U8 已从简洁版换回 `codex()`，并去掉：面板副标题、页签旁说明、左栏「角标 = 新点亮…」、已拥有卡上的加成行、锁定卡的「飞到海王星解锁」、进度条的「（42%）只算常规」「已发现」字样、节点下的 25% / 50% 等百分比、「节点 = 永久金币加成…」两行说明和「100%：…」备注。进度改成大字「5 / 12」，节点只留 +3% / +6% / +10% / +15% 和「领取」。
- 顺手修了一处：未拥有卡的 R$ 按钮挪到「???」上方，不再盖住文字。
- 现在只有 U4 回收站用简洁版。**12-01 用户验收通过 A-F1**（4 张：`A-F1-1_控件规范与Roll升级.png`、`A-F1-2_机器人与出售.png`、`A-F1-3_图鉴与商店.png`、`A-F1-4_HUD与组装.png`；简洁版对比稿留档）。M2 原画 9 张全部验收完毕。

## [美术] 12-01 · M2「能用版」UI 控件

- 用户定：飞行 HUD 主按钮（点火 / BOOST / CATCH）先不换，保持霓虹样式；图标导出并上传；Studio 由本会话使用。
- `studio/shared/UIStyle.lua` 末尾新增 `Style.R`（Roblox 风格控件，只管外观）+ `Style.fmt`，旧 API 不变；已同步 Studio，逐字节一致。字体用 FredokaOne Bold（测过 FredokaOne / BuilderSans / GothamSSm / Montserrat / LuckiestGuy：中文都走系统回退字体、不随字重变粗，所以靠粗描边撑住）。
- 21 个图标从 `ui_kit.py` 导出成 `art/ui/icons/icon_*.png`（`export_icons.py`，齿轮图标顺手重画成 8 齿），用户确认后通过 Studio 上传到 Roblox，资产 ID 写进 `R.ICONS` 和 `art/ui/icons/asset_ids.json`；`art/ui/icons_contact.png` 是总览图。
- `StarterGui._UIPreview`（Archivable = false，不会被保存）摆了全部控件的样例，截图正常；`ServerStorage._UIPrevShared` 克隆已删。
- 用法写在 `HANDOFF_STUDIO.md` 第 18 节，交给逻辑会话按 A-F1 定稿接面板。Studio **未保存**。
- 12-01 用户要一版**英文 UI 预览**：逻辑会话 Play 期间先停手（Studio 处于 Play，按 8.5 不动），用户通知 Studio 空出后在 `StarterGui._UIPreviewEN`（Archivable = false）搭了同一套控件的英文版：INDEX / ROBOTS / SHOP、ROLL UPGRADES（LUCK 1x → 1.25x、ROLLS 1 → 2、LUCK x2、+1 ROLL）、COMMON / RARE / EPIC / LEGEND / LIMITED / EVENT、REGULAR / EVENT / LIMITED 页签、BUY / CLAIM / EQUIP / R$ 99 / OK / SELL / MAX / x2 MONEY，加英文星鲲横幅和结算合计示例。中文 `_UIPreview` 暂时 Enabled = false。截图存 `art/ui/preview_en.jpg`、`art/ui/preview_cn.jpg`。英文全部是 FredokaOne 字形，Roblox 味比中文版明显更足。Studio 未保存。
- **12-01 用户定：游戏 UI 文字用英文。** 中英对照表写在 `HANDOFF_STUDIO.md` 18.1 节（交逻辑会话接线时用）；部件 / 机器人 / 蛋的具体英文名待定。设计方案里的 UI 文案归逻辑会话，需要用户转告逻辑会话同步。
- 12-01 用户要求起英文名：部件 20、机器人 16 + 3 蛋、支架 L1–L6、火箭型号、事件道具的英文名提案写在 `HANDOFF_STUDIO.md` 18.2 节，待用户确认。确认后美术侧改 `PartPad.NAMES` 等显示用名字，逻辑侧（Economy / Robots / 设计方案）由用户转告逻辑会话。
- 用户给了部件英文名样表（初级 Basic Nose Cone / 中级 Aerodynamic Nose Cone / 高级 Golden Nose Cone）：部件改为全称写法，鼻锥 Nose Cone、燃料舱 Fuel Tank（第 2 档 Large，同 Web Demo）、发动机 Engine、尾翼 Fins，已更新 18.2 节。样表里的档位叫法「初级 / 中级 / 高级」和现行「基础 / 高级 / 精英 / 史诗 / 传说」不同，待用户确认用哪套。

## [美术] 12-01 · 星系之门改名为虫洞之门 Wormhole Gate

- 用户定：「星系之门」改为 **虫洞之门 Wormhole Gate**。美术侧已改：`a_b5_gate.py`（标题、注释；加了 `MODE = "O"` 重出无特效原版）、原画文件改名并重出 4 张（`A-B5_虫洞之门.png` 原版、`_A版`、`_B版`、`_定稿.png`，标题带 Wormhole Gate）、美术清单（A-B5 / S4 / M9 行）、`HANDOFF_STUDIO.md` 18.2 节。以上各条旧记录里的「星系之门」保持原样（只追加规则）。
- 预告字幕「新的星系即将开放 / NEW GALAXY COMING SOON」说的是关卡 2 的新星系，不是门的名字，没改。
- **需要逻辑会话同步**（文件归逻辑）：`D1_Milestone2_设计方案.md`（第 30、50、63、77、262 行）、`火箭发射游戏设计方案.md`（第 352 行）里的「星系之门」。

## [美术] 12-01 · 英文名确认

- 用户确认 `HANDOFF_STUDIO.md` 18.2 节的英文名；档位叫法用现行五档（BASIC / ADVANCED / ELITE / EPIC / LEGEND）。
- 用户定：美术侧代码里的名字和场景文字**等逻辑会话界面改英文时一起改**（分工写在 HANDOFF_STUDIO 18.2 末尾）。在那之前代码保持中文。

## [美术] 12-01 · 场景文字换英文

- 用户换账号后，美术工作由原美术会话继续（12-01 用户确认）。逻辑会话（D1-Coding）完成界面英文后，美术侧同步切换，明细见 HANDOFF_STUDIO 18.3。
  - 模块：PartPad、CatchArms、AssemblyBay。
  - 建造脚本：B03、B05、B06、B07、B12。B07 在 WorldBuild 里是新建的。
  - 场景里 40 处已建好的文字按对照表直接替换，验收台不动。
- Studio 和本地逐字节一致；Studio 未保存；git 未提交。用完 Studio 已通知逻辑会话跑首飞确认。
- 交接核对时发现 BuildLib 不一致：Studio 里是早先压缩过的版本（去注释、加分号、部分变量改名，23,052 字节），本地 30,060 字节，第 4–5 档改动两边都有。下次动 BuildLib 时用本地版整份覆盖 Studio。
- 逻辑会话首飞复测（12-01）：界面、家园和 Workspace 中文 0 处，控制台无报错；Studio 仍未保存。

## [美术] 12-01 · S1 白模暂停点（用量 94%，D1-Loop1 通知暂停）

- 本地已改好 `studio/shared/PartPad.lua`（按排建台、紧凑卡、`setRows`，换行归一后 18,437 字节）和 `studio/world/06_home_roll.lua`（4 × 4 台、地面 37 × 28，5,852 字节），**还没同步进 Studio**。Studio 里这两个文件仍是旧版（12,905 / 5,174），场景没动。
- 接口已发给 D1-Coding。继续时：等 Studio 空闲，同步 PartPad 和 B06_home_roll，重跑 B06，截图（默认玩家视角 + 俯视）发给 D1-Loop1 验收白模。
- **S1 白模已进 Studio（12-01）**：PartPad（18,437）、B06（5,852）已同步并重跑 B06，与本地逐字节一致。截图在 `art/review/S1_白模_默认视角.jpg`、`S1_白模_俯视.jpg`，已送 D1-Loop1 验收。Studio 已恢复默认（只升起第 1 排），未保存。
- **PartPad st.need（12-01，D1-Coding 要的 U2 世界价格卡）**：价格变红，卡片下方挂「NEED 18,600 · GET COINS」条（单独的 BillboardGui「NeedTag」，挂在同一锚点上往下偏移；完整卡和紧凑卡都有，基础件不挂）。本地已改（20,309 字节），**还没同步进 Studio**，等 Studio 空闲。
- **图标 7 个（12-01，D1-Loop1 要的）**：`ui_kit.py` 新增 nose / tank / engine / fins / egg_moon / egg_jupiter / egg_neptune，已导出到 `art/ui/icons/`，对照图 `art/review/icons_1201.png`。**上传到 Roblox 等用户本人确认**（用他的账号对外发布），确认后写进 `UIStyle.R.ICONS` 和 `asset_ids.json`，ID 发给逻辑会话。
- **S1 成品暂停点（12-01，用量暂停）**：本地已写完 PartPad（29,674 字节：升级台、豪华台、暗门、F3、卡片放大、价格读 Economy）、新建 `studio/shared/OddsBoard.lua`（6,088）、06_home_roll（5,709）。**都还没同步进 Studio**（Studio 里 PartPad 仍是 20,309 的 need 版，B06 是 5,852 白模版）。补丁已生成：scratchpad `s1f_a.lua`（PartPad）、`s1f_b.lua`（B06 + 新建 OddsBoard），生成脚本 `s1f_gen.py`。继续时：等 D1-Coding 回复 Studio 可用 → 执行两段补丁 → 重跑 B06 → 截默认视角、俯视、F3 中途（`PartPad.riseFrame(area, 2, 0.5)`）三张图给 D1-Loop1。接口变化（setRows 第三参数 animate、OddsBoard.set）已发 D1-Coding。
- **S1 成品已进 Studio（12-01）**：PartPad 29,831 / OddsBoard 6,088（新建）/ B06 5,709，与本地逐字节一致，B06 已重跑；升级台、豪华台（金色光点粒子，邻居不放）、暗门、F3（setRows 第三参数 + riseFrame）、卡片放大 1.15 / 1.3、价格读 Economy + fmt、U3 五档概率牌（OddsBoard.build / set，移到 8.6, 11.7）。价格卡在台子完全升起前隐藏。截图 `art/review/S1_成品_*.jpg` 已送 D1-Loop1。Studio 已恢复默认，未保存。蒸汽粒子在 Edit 里不喷，Play 里才看得到。
- **S1 小改 + S2 白模（12-01）**：PartPad 31,189（后排卡底 8.8 / 11.3 / 14.8，紧凑卡实心金币，豪华台光幕高度减半、透明 0.8）；新建 `studio/shared/RollBoard.lua`（5,678，S2 全息牌，(-5.4, 11.7) 后仰斜面板，接口 RollBoard.set）；B06 5,907 已重跑。均与本地逐字节一致。「R15 · 5 studs」属于 `_PartsReview.ScaleRef`，保留。截图 `art/review/S2_白模_默认视角.jpg` 已送 D1-Loop1。画面上的粗橙光柱是 Loop 1 的精英件金色光柱（48 格高），不是豪华台光幕，已请 Loop1 定是否缩短。
- **S2 成品 + 精英光柱两段式（12-01）**：RollBoard 9,397（三叶草 / 骰子图标、幸运 5 点 / 台数 4 点（第 4 点 Robux 绿圈）、16 条扫描线、青边 PulseFX 呼吸；第二行改「PADS 2 → 3」；买不起 = 深底红价 + 下方「NEED x · GET COINS」；满级灰 MAX；Robux 白胶囊「R$ …」）。PartPad 32,334（LF）：精英光柱新揭晓且在运行时高 48 全亮 6 秒，0.6 s 收成高 14、透明 0.7、宽 0.7 的常驻标记；刷新重画（State 已是 Tier3）和 Edit 里直接是标记。Studio 已同步、B06 已重跑并复原演示态。截图 `art/review/S2_成品_默认视角.jpg`、`S2_成品_升级牌特写.jpg` 已送 D1-Loop1。下一步 S3 家园三店白模。
- **暂停（12-01，D1-Loop1：额度到线）**：停在安全点。S2 成品已交付等验收；Studio 已复位相机、已告知逻辑会话「用完」，未保存；git 未提交。S2 成品 Loop1 已验收通过。恢复（Loop1 发「继续」，约 16:47）后：先把升级牌「NEED x · GET COINS」里的 GET COINS 改成和世界价格牌一样的绿色小胶囊（RollBoard），再做 S3 家园三店白模。
- **继续：GET COINS 胶囊 + S3 三店白模（12-01）**：RollBoard 9,902（买不起条改成左「NEED x」+ 右绿色「GET COINS」小胶囊，和世界价格牌 NeedTag 同款）。`world/07_home_misc.lua` 店位段整段换成 S3 白模（9,209）：Shop_1 机器人蛋台（z −15.6，双层圆台 + 青光圈 + 悬浮木星蛋 + 光柱 + 右侧全息机器人 + 紫拱门「ROBOT EGGS」）、Shop_2 Robux 礼包台（z 0，金礼盒 + 白丝带蝴蝶结 + 头顶「R$ GIFT · 4 PASSES」）、Shop_3 回收站（z 15.6，白桶 + 绿腰带 + 绿光投料口 + 回收标志 + 头顶「RECYCLE · SELL」）。每店 Base 挂 Attachment `ShopPrompt`（正面中间、离地 2）+ 属性 ShopKind = eggs / gift / sell；提示牌挂在 Base 的 `HintAnchor` 上（StudsOffsetWorldSpace 在旋转圆柱上会偏，别用）。邻居 LITE 去全息、光柱、标志细件、提示牌和招牌字。Studio 已同步（逐字节）、B07 已重跑；截图 `art/review/S3_白模_默认视角.jpg`、`S3_白模_俯视.jpg` 已送 D1-Loop1。成品待做：拱门做圆弧、蛋旋转上下浮 + 全息扫描线、礼包星芒和轻弹跳、F8 回收口。
- **S3 成品（12-01）**：Loop1 白模验收通过并带 3 点（放大 1.6 倍、大招牌、三箭头回收标）。`07_home_misc.lua` 14,705：店铺按 1 倍搭好后整店 `ScaleTo(1.6)`（底板 12.2），中心挪到 (−30, −18 / 0 / 18)；头顶大招牌 BillboardGui `ShopSign`（13 × 2.8 / 4.2 格，同部件台大卡风格：彩色渐变底 + 浅描边 + 白粗字，Card.Title / Card.Sub.Price），蛋台「ROBOT EGGS」+ 金币 200（读 Economy.EGGS[1].price）、礼包台「R$ GIFT / 4 PASSES」、回收站「SELL PARTS」；蛋台改圆弧拱门（10 段）、展示蛋默认月球蛋（子 Model `EggSpin`，属性 EggKey）、全息机器人加三条扫描线；礼盒子 Model `Gift` 轻弹跳 + 彩虹丝带（RainbowFX）+ 星芒；回收桶正面三箭头循环标（零件拼，R.ICONS 没有回收图标）、投料口星点、F8 挂点 `SellMouth`；ShopPrompt 改到离地 2.5、正面 6.6。`client/RocketFX.client.lua` 6,223：SpinFollowParent 的子 Model 支持 `BobAmp` / `BobSpeed` 上下浮。Studio 已同步（逐字节）、B07 已重跑；截图 `art/review/S3_成品_默认视角.jpg`、`S3_成品_俯视.jpg` 已送 D1-Loop1。逻辑会话随后把店铺 E 交互改成按 ShopKind 找 ShopPrompt（旧代码写死 Shop_1 = 回收站并等 Body / Shutter，重建后会卡住，已修）；**以后改店铺只要保留 Model 属性 ShopKind 和 Base 上的 ShopPrompt 挂点**。下一步 S4 六星布局 + 虫洞门位置。
- **S3 小改 + S4 白模（12-01）**：S3 成品 Loop1 通过；展示蛋改实色月球蛋（光柱压到蛋底，B07 14,757）。S4：`Orbits.lua` 4,917——四颗新星按家园 (0, 5, 122) 仰望的方位角 / 仰角 / 距离重排：火星 (−178, 408, −56)、土星 (546, 906, −194)、天王星 (−83, 1321, −350)、海王星 (310, 1669, −321)，新增 `O.wormhole` (−998, 1948, −145) r 90（仰角越高方位差越被压扁，外圈往左右拉开；相邻视角间隔 ≥ 14°、轨道不相交）。`03_planets.lua` 15,429（Studio 15,428，差末尾换行）在木星门之后追加四星 + 虫洞白模：锁定态（压暗、ForceField 护盾、灰紫轨道虚线、锁定门、下方标签），火星峡谷 + 极冠、土星三层宽环（按家园视线张开约 20°）、天王星竖细环、海王星暗斑 + 高云；虫洞 = 紫外环 + 青内环 + 深色旋涡面。新标签尺寸 = 按格数 + 固定像素（越远越小）。Studio 里**只单独跑了新段**（没重跑整份 B03，月球 / 木星未重建）。截图 `art/review/S4_白模_六星全景.jpg`、`S4_白模_家园仰望.jpg` 已送 D1-Loop1。
- **S4 成品（12-01）**：Loop1 白模布局通过，带 4 点。`Orbits.lua` 5,069：天王星 r 63·S / orbit 129·S、海王星 r 67·S / orbit 115·S（×1.4，家园视角天王星直径约 6.7°，月球 13°）。`03_planets.lua` 18,102（Studio 一致；之前 Studio 少的 1 字节是 Luau 长括号吞掉了开头换行，已补齐）：S4 段换成品——锁定标签统一 `lockLabel`（放在从家园看的屏幕下方、尺寸按格数 + 固定像素、Δv 读 `logic.Economy`），木星旧标签代码删掉改由该段重建（JupiterReveal 仍按 LabelAnchor 里第一个 BillboardGui 找标签）；四颗新星加淡紫外发光 BillboardGui `LockGlow`（**解锁演出要关掉**）；火星峡谷 + 极冠 + 陨坑，土星米黄条带 + 外环 / 卡西尼缝 / 中环 / 内环，天王星淡条带 + 竖细环，海王星条带 + 暗斑 + 高云；虫洞成品 = 粉紫亮边外环 + 由外亮到中心近黑的底盘 + 4 条紫粉渐变螺旋臂（子 Model `Vortex`，SpinFX 慢转，`SpinMaxDist` 6000）+ 粉色外发光 + 「LEVEL 2 · COMING SOON」。`client/RocketFX.client.lua` 6,312：SpinFX 支持 `SpinMaxDist`。Studio 只单独跑了 S4 段（月球 / 木星本体没重建）。截图 `art/review/S4_成品_家园仰望.jpg`、`S4_成品_六星全景.jpg` 已送 D1-Loop1。下一步 S5 天空与氛围。
- **S4 小改 + S5 方案（12-01）**：S4 成品 Loop1 通过；虫洞放大 1.5（`O.wormhole.r` 135，外环粗细和螺旋臂宽度按 r 缩放；Orbits 5,130、03 18,135，Studio 一致）。S5 方案**只在 Studio 里试、没写进 01_atmosphere**（原值存在 Lighting 属性 `_S5Orig`：天空盒朝向 0,0,0、Bloom 0.7 / 28 / 1.6、ColorCorrection 0.02 / 0.08 / 0.12）：天空盒 `SkyboxOrientation` (0, 140, 0)（亮银河带从星球群背后移到地平线左侧）、Bloom 0.6 / 32 / 1.35、对比度 0.12。试过给星球 Body 加 Highlight 描边，条带和陨坑也被描线、太乱，已删掉（远处轮廓靠 S4 的 LockGlow）。截图 `art/review/S5_方案_家园默认视角.jpg`、`S5_方案_仰望.jpg` 已送 D1-Loop1。
- **S5 成品 + 场景收尾 + M1 部件（12-01）**：S5 方案 Loop1 通过，参数写进 `world/01_atmosphere.lua`（2,697）；Studio 的 WorldBuild 原来没有 B01，已新建 `B01_atmosphere`（逐字节一致，没重跑）。**S1–S5 场景全部验收通过**。M1：新建 `shared/PartsT45.lua`（15,622 LF）= 第 4–5 档 8 件精模（流星 / 王冠鼻锥、冷凝 / 反物质燃料舱、离子 / 曲率发动机、鳍刃 / 星翼尾翼，按 A-D4 定稿）；`BuildLib.lua` 末尾加档位分派（tier ≥ 4 转 PartsT45，签名不变，B.rocket 也生效）——Studio 的 BuildLib 是压缩版，按「最后一个 return B 前」插入同一段，压缩版和本地仍不逐字节一致（待下次整份覆盖）。新验收台 `world/14_m1_review.lua` → `_M1Review`（家园背后 z≈232：史诗 / 传说两排 + 全史诗 / 全传说整箭 + R15），Studio `B14_m1_review` 一致。截图 `art/review/M1_第4-5档部件_验收台.jpg`、`M1_全史诗_全传说整箭.jpg`（M 系列留给用户回来验收）。F4 史诗 / 传说揭晓光柱未做，下一步。
- **暂停（12-01，D1-Loop1：额度到线）**：停在安全点。S5 已写进 01 并核对字节（2,697），相机已复位，已告知逻辑会话「用完」；暂停消息到达前 M1 部件精模已经做完（见上条）。恢复后：F4 史诗 / 传说揭晓光柱（RollReveal）→ M2 机器人 16 款 → M5 新星球。Studio 未保存，git 未提交。

## [美术] 12-01 · S4 六星与 M1 部件按原画重做（用户验收提出）

- 用户验收别的账号做的 S1–S5 / M1 后要求：M1 按 A-D4 定稿、S4 按 A-B4 最大程度还原（模型、特效、贴图、纹理）。方案用户确认（「按方案做」），19 张贴图上传用户确认（「确认上传」），ID 在 `art/textures/asset_ids.json`，生成脚本 `art/textures/src/make_textures.py`。
- **S4**：四颗新星 + 木星改成贴图球（FileMesh 球 `rbxassetid://14255874510`，SpecialMesh 设了 TextureId 就自动变 FileMesh，内置 Sphere 贴不了图），土星 / 天王星环换贴花薄板；锁定态 = 六边形纹护盾 + 锁图标 + 标签；每颗星 4 层特性特效（属性 FXLayer 1–4，最外层 FXOuter），新模块 `shared/PlanetFX.lua`（2,750）的 `setLocked` 统一切锁定 / 解锁（锁定只留最外层、淡 35%），JupiterReveal 解锁时调用。火星大气、天王星寒雾、海王星蓝光脉冲用和月球 Halo 一样的高透明霓虹球（试过 BillboardGui 柔光：屏幕上超过约 400 px 引擎不画，远处又太淡，弃用）。木星极光改细、单色。`03_planets.lua` 30,503、`RocketFX` 6,529、`PlanetFX` 2,750、`JupiterReveal` 12,458，Studio 逐字节一致；B03 已重跑（锁定态）。截图 `art/review/S4_重做_*.jpg`。
- **M1**：`shared/PartsT45.lua` 重写（24,151）：能量环全部换成两段弯曲 Beam 拼的实线圆（FaceCamera，外叠一层淡光，环上一颗亮点 SpinFX 慢转）；流星鼻锥套一层贴 `fx_epic_stripe` 的锥（MeshPart Transparency 0.02 时贴图 alpha 才生效，0 时透明处是黑色）、彗尾弧 + 星芒；冷凝燃料舱上下霜白冷凝带、胶囊竖窗 + 气泡，去掉家园色带；离子发动机散热窗、外扩裙、蜂窝喷口贴花、两层 Beam 离子束；鳍刃加腹鳍和根部能量环、刃口呼吸；王冠 / 反物质 / 曲率背后日冕（BillboardGui `fx_corona`，StudsOffset 往后推）、星芒；反物质陀螺环改在舱间空当；曲率加金核尾焰 + 七色分光扇；星翼换 `fx_hexwing` 双面贴花板 + 翼面呼吸。`BuildLib.holo` 补了 Beam / Decal 染色、Billboard / 粒子关闭、MeshPart 去贴图（本地和 Studio 压缩版各改同一处，BuildLib 两边仍不逐字节一致，老问题）。`_M1Review` 已重跑。截图 `art/review/M1_重做_*.jpg`。
- Studio 未保存；git 未提交。
- **12-01 用户验收通过**（S4 重做 + M1 重做）。
- Studio 已保存（Team Create 版本 164）。

## [美术] 12-01 · F4 史诗 / 传说揭晓（新会话，待验收）

- `RollReveal.lua`（LF 20,333）：PILLAR_H 补到 5 档（12 / 24 / 48 / 64 / 84）、PILLAR_W、按档 HOLD（史诗 0.8、传说 1.3 s）。史诗 = 紫色光柱 + 沿柱上升紫火花 + 紫爆闪 / 双冲击环 + 中震；传说 = 揭晓前 0.45 s 蓄力（星火变彩虹、环灯彩虹快闪、台子轻震）→ 彩虹光柱（色带往上流）+ 彩虹火花上升 + 上方彩虹火花雨 + 四色冲击环 + 台子重震衰减。`S.duration` 按各台实际停留算；新增 `RR.rainbow(offset)`。
- `PartPad.lua`（LF 33,108）：常驻光柱扩展到第 3–5 档（`P.PILLAR_TIER`：48/14、64/17、84/20，宽 1 / 1.2 / 1.4），史诗紫、传说彩虹色带；`P.PILLAR_FULL / MARK` 保留兼容。
- Studio 两个模块已同步、逐字节一致；在家园 0 第 1 排 Edit 定格预览后已从备份还原部件台、清掉 `_ShowFX`。截图 `art/review/F4_史诗传说揭晓_光柱全亮.jpg`、`F4_揭晓后常驻标记.jpg`。粒子在 Edit 里不喷，蓄力和火花雨要 Play 才看得到。
- **和逻辑的接法（总控 12-01 定）**：Roll 档位开放按 v3.2，不靠「去掉档位上限」；Play 里看 4–5 档粒子要逻辑加只在 Studio 生效的测试开关（如 Workspace 属性强制档位），等用户安排 TIER_GATE 同步时一起做，先别开 Play。到时 RollReveal 收真实档位，开出 4–5 档按 `show.duration` 实时播（WorkshopView 现在压进 1.2 s）。
- 截图里鼻锥台后方的细绿竖线是家园信标 `Islands.Home_0_Player.HomeBeacon`，原有物件，不是 F4。
- Studio 未保存；git 未提交。
- **12-01 用户验收通过 F4**。逻辑已接线（WorkshopView 36,216 / HarborView 8,087：传真实档位，自家 4–5 档按 show.duration 实时播，邻居仍 1.2 s），总控同意保留。
- **7 个新图标已上传（12-01 用户在美术会话亲自确认）**：nose 92162848282484、tank 118399715198693、engine 94041820312147、fins 77538479158681、egg_moon 87452724771303、egg_jupiter 93204898586617、egg_neptune 78969494976468。写进 `UIStyle.R.ICONS`（+ FALLBACK 占位字）和 `art/ui/icons/asset_ids.json`；UIStyle LF 30,744，Studio 逐字节一致，require 通过（共 28 个图标）。键名已发逻辑。Studio 未保存；git 未提交。

## [美术] 12-01 · F1 四颗新星解锁演出（待验收）

- 新建 `studio/shared/PlanetReveal.lua`（LF 20,590）→ `OrbitShared.PlanetReveal`，Studio 逐字节一致。接口：`PR.play(key, {camera = true})`（阻塞，约 6 s）、`PR.prepare(key)` + `show:runTo(t)` + `show:cleanup()`、`PR.setUnlocked(key, u)`、`PR.reset(key)`；key = mars / saturn / uranus / neptune。
- 前半段同 JupiterReveal（呼吸闪烁 → 1.8 s 裂纹 → 2.35 s 碎裂、锁 / 标签 / 外发光消失、门转 normal、PlanetFX 四层全开），星体 VertexColor 从锁定压暗值（存属性 `LockedVC`）恢复到 1 并先过亮一下，轨道虚线变白。特色动作：火星 30 团扁椭球尘暴带扫一圈后外散 + Atmos 亮一下；土星环组（Ring / RingDust / RingSweep / RingGlint）0.5 → 1.06 → 1 展开 + 金色反光扫环；天王星环组绕竖直轴转一圈 + 两层青白寒雾球；海王星 DarkSpotSwirl 加速旋转 2.5 圈 + 5 道闪电 + 蓝色冲击环。
- 截图 `art/review/F1_火星_尘暴.jpg`、`F1_土星_光环展开.jpg`、`F1_天王星_竖环旋转寒雾.jpg`、`F1_海王星_暗斑风暴闪电.jpg`（Edit 定格；Edit 里 LocalTransparencyModifier 不生效，天王星 / 海王星背后的暗紫圆盘是没隐藏掉的 Shield，Play 里会消失；冲击环在 Edit 里不扩散）。四颗星已 `PR.reset` 回锁定态、`_ShowFX` 已清。
- 逻辑接法建议：替换 WorkshopView `planets()` 里直接隐藏护盾的那段——首次可达时 `PR.play(key, {camera = true})`，读档 / 已解锁直接 `PR.setUnlocked(key, 1)`（它还会把星体提亮、虚线变白，现在逻辑那段没有）。
- Studio 未保存；git 未提交。
- **F1 按总控意见改（12-01，用户「按建议改」）**：PlanetReveal 22,474（Studio 逐字节一致）。火星：实心尘团改成 ForceField 材质的赤道尘暴环带（自带流动噪点，长出 → 外扩变淡）+ 8 个绕赤道的软烟雾发射点（Play 才喷）；天王星：寒雾改深青（6FDCF0 / 22A8CC）、最低透明 0.15、外扩到约 2 倍，加冰晶粒子 + 朝镜头青 / 白冲击环；海王星：闪电 6 道，亮芯约 3 倍粗 + 外层蓝辉光 + 每道 2 条分叉，各闪两下并带点光。土星不改（右侧白条纹块是 S4 原有的 RingSweep 亮弧，Edit 里不转）。截图三张已覆盖原文件。已知小限制：cleanup 按名字清 `_ShowFX` 里的临时件，同时演两颗星会互删（实际一次只演一颗）。
- **F1 碎片 / 冲击环按星球配色（12-02，用户同意）**：PlanetReveal 23,104（Studio 逐字节一致）。`PR.PALETTE`：火星橙红 + 沙色、土星金 + 米白、天王星青 + 白、海王星蓝 + 白，各加白和淡紫（护盾色）；碎裂冲击环外层跟着换色（淡紫内层不变）。木星 JupiterReveal 不动。已在 Studio 逐颗读碎片颜色核对。碎片和冲击环约 3 s 后自动销毁（Debris / Tween 在 Edit 里也跑），所以 Edit 定格截图不一定拍得到。Studio 未保存；git 未提交。
- **12-02 用户验收通过 F1**（总控转告）。逻辑会话正在接线：组装演出后首次可达的星 `PR.play(key, {camera = true})`，读档或中途跳过的星 `PR.setUnlocked(key, 1)`；接完在 Play 里看。

## 12-02 · M2 会话记录

- **12-02 [逻辑] 接美术 F1 新星解锁演出（PlanetReveal，用户已验收）**：在 D1-Coding 的 12-01 触发上接。`WorkshopView`：抽出 `View:newReach(w, prev)`（assemble 和 Studio 测试配装 testKit 都调）：首次组装出能到火星 / 土星 / 天王星 / 海王星的火箭时提示「XX IN RANGE!」，把最远那颗记进 `pendingReveal`；`View:revealPlanet()` 播 `PlanetReveal.play(key, {camera = true})`（约 6 s，期间锁操作、提示「XX IN RANGE!」）。`FirstFlight` 的组装事件里 `work.assembling = true` → AssemblyShow → `work:revealPlanet()` → ROCKET READY，所以演出排在组装演出之后；0.5 s 内没有组装事件时直接播。`View:planets()` 在读档 / 中途跳过的星上改调 `PlanetReveal.setUnlocked(key, 1)`（星体提亮、轨道虚线变白、护罩 / 锁 / 标签 / 外发光关、门 normal、PlanetFX 全开）；没有 PlanetReveal 时保留旧写法。木星仍走 JupiterReveal。已同步 Studio，字节一致（WorkshopView 37,849 / FirstFlight 25,995）。Play 实测（新档，TEST 面板火星配装）：组装 8.4 s → 解锁演出 6 s（锁定护罩 → 暖白闪屏 → 碎片 + 橙 / 紫冲击环 → 全彩）→ 镜头还给玩家 → ROCKET READY，无报错；天王星（跳过土星）同样正常，土星直接解锁。截图 `art/ui/review/F1_mars_play.jpg`、录像 `F1_mars_play.mp4`。未保存、未提交。
- **12-02 [逻辑] 星间转场（美术 F2 提出，用户选「按距离」）**：`Economy.HOPS = {1.2, 3.0, 3.2, 4.8, 3.3}`（月→火、火→木、木→土、土→天王、天王→海，按场景直线距离约 160 studs = 1 s，÷ 发动机速度），`Rules.performance` 在相邻两道掠过门之间（前一道 finish → 后一道 start）插这一段；最后一道掠过门到目的地仍用 `PLANETS[dest].transfer`。`tools/economy/m2_economy.py` 同步加 `HOPS` 并重跑报告：海王星最便宜组合单趟 24.5 → 30.6 s，首次到达海王星中位 16:39 → 16:58（P25–P75 15:34–18:49），20 分钟内到达 88% → 86%，飞行次数中位 15 → 14；火星 / 木星到达时间不变。T10 对照：Studio `Rules.performance` 和 `--dump-json` 的 465 种入轨组合时长逐条一致（校验和相同），掠过门间隔都等于 HOPS ÷ 速度；`studio/tests/Performance.lua` 时长更新（木星 25.1、土星 26.1、天王星 29.3、海王星 30.6）并通过。Economy / Rules 已同步 Studio，字节一致（10,247 / 7,111）。RouteShow 暂不改（掠过段整体演成绕月，间隔自动包含）；接新版 FlightShow 等美术完成后做。经济表 / 设计方案的文字由设计会话更新。未保存、未提交。
- **12-02 [逻辑] 接美术 F2 新版 FlightShow**：`FirstFlight.client` 改为 `FS.prepare(rocket, home, nil, {plan = plan, t0 = intro, …})`，每帧 `runTo(t − intro)`，去掉 showMap / legs / timeline；`HarborView`（邻居）同样传 `plan`、`t0 = 0`、`fromPad`，`runTo(t)`；`RouteShow` 去掉木星代演和 build / map，只留 body / geometry / name / feverBody / model（6 颗星都按自己的几何）。已同步 Studio，字节一致（FirstFlight 25,995 / HarborView 8,122 / RouteShow 1,218）。Play（session-only，测试配装海王星）：门序列 5 道掠过门 + 2 圈，间隔 0.6 / 1.5 / 1.6 / 2.4 s；镜头全程跟随飞过 6 颗星、绕海王星 2 圈、返航落地，结算正常，控制台无报错。途经星在组装出能到达的火箭时已由 reach 逻辑解锁，飞行中没有「NEED Δv」标签，不用另做处理。未保存、未提交。
- **12-02 [逻辑] 掠过窗口 2.0 + PERFECT 助推（用户实飞后提出，选「A 纯表现助推」）**：`Economy.FLYBY` 1.2 → 2.0（÷ 速度，门仍在窗口正中）；`m2_economy.py` 同步并重跑报告：最便宜组合单趟 火星 24.0 / 木星 26.2 / 土星 27.5 / 天王星 31.2 / 海王星 32.6 s，海王星首次到达中位 16:58 → 17:08（P75 19:05），20 分钟内到达 86% 不变；`studio/tests/Performance.lua` 时长更新。T10：Studio 465 种入轨组合时长和 --dump-json 校验和一致，Performance 通过。`FirstFlight.client` 收到 gate 事件时，判定 PERFECT 且这道门是掠过门就调 `flight:boost(i)`（美术 F2 v2 接口，纯表现，不改门时刻和结算；邻居不调）。已同步 Studio，字节一致（Economy 10,331 / FirstFlight 26,262）。Play（测试配装海王星，脚本按门时刻按 BOOST）：掠过窗口 1.00 s（速度 2），月球、火星两道掠过门 PERFECT 触发 boost，控制台无报错；助推的画面效果没有截图核对。未保存、未提交。
- **12-02 [逻辑] 入轨门 + 防连按（用户实飞反馈）**：① 外层星（火星起）的转场终点加一道入轨门：`Rules.performance` 在掠过门和绕圈门之间插 `{kind="entry", body=目的地, start=转场开始, gate=转场结束 = 第 1 圈 start, base}`，按掠过门的规则判定（每圈基础 × 鼻锥 × 点火 × 判定 × 狂热，无圈序 / 碎片），计连击 / 狂热，坠毁保底同掠过门；`Rules.settle` 多一个 `entry` 合计；月球没有转场，不加（首航仍是 200）。客户端 HUD 提示「ENTERING XX ORBIT」，结算单多一行「XX ORBIT ENTRY」；FlightShow 收到的是 `RouteShow.showPlan(plan)`（去掉 entry，航线和掠过门下标不变），入轨门暂无助推演出（已请美术决定要不要加 `boostEntry`）。② 防连按：`Economy.EARLY_MISS = 0.3`，`Rules.tooEarly`：在 OK 窗口之前 0.3 s 内按 BOOST，这道门直接判 MISS（HomeSession 同时把之前没判的门补成 MISS），更早的按压仍忽略。经济模型加 `ENTRY_GATE` 重跑：海王星首次到达中位 17:08 → 16:36（P25–P75 15:14–18:43），20 分钟内到达 86% → 90%，木星 7:26 → 7:19；时长不变（625 组合校验和同上一版）。测试：`Performance`（门序列含 entry）、`Settle`（B 加入轨门 PERFECT 2288 → 合计 20,452；C 加入轨门保底 4160 → 18,590 / ×2.5 = 46,475）、`FlightRules`（tooEarly 边界）在 Studio 里通过。Play：首次飞火星，每 0.25 s 连按 → 4 道门全 MISS；按准时机 → 掠过 PERFECT 325、入轨 PERFECT 650、两圈 PERFECT，HUD 出现「ENTERING MARS ORBIT」，控制台无报错。已同步 Studio，字节一致（Economy 10,483 / Rules 7,962 / HomeSession 21,979 / FirstFlight 26,660 / HarborView 8,138 / RouteShow 1,680）。落地镜头晃动归美术（FlightCamera），已转达。设计方案 / 经济表文字由设计会话更新。未保存、未提交。
- **12-02 [逻辑] 接 F2 boostEntry + 验 M6 支架 L5 / L6**：`FirstFlight.client` 收到入轨门（kind = entry）PERFECT 时调 `flight:boostEntry()`（美术接口，每趟一次，只在函数存在时调）。已同步 Studio，字节一致（FirstFlight 26,898）。Play（测试配装首次飞火星，按门时刻 BOOST）：掠过 / 入轨 / 两圈都 PERFECT，控制台无报错；测试等级切 L5 / L6，发射台支架模型建成 Level 5 / 6（美术 M6），无报错。画面由用户在 Studio 里看。升级牌数值：`CatchArms.updateBoard` 仍读 `A.LEVELS` 的显示数值，已请美术让它接逻辑传入的 Economy 数值（约定 3），等接口。未保存、未提交。
- **12-02 [逻辑] 支架升级牌改读 Economy**：新增 `Workshop.catcherInfo(level)`（Economy.BRACKET + Text.CATCHER → {name, bonus, share, win, cost, nextName, nextBonus, nextShare, nextWin}，满级 nextName = nil），`HomeSession.showArms` 和 `FirstFlight.server.resetBot` 传给美术新的 `CatchArms.updateBoard(board, level, info)`；`CatchArms.LEVELS` 只管模型（`#Arms.LEVELS` 决定建哪一级）。已同步 Studio，字节一致（Workshop 13,209 / HomeSession 22,066 / FirstFlight.server 5,276）。Play：自家 L1「CATCH +100 · UPGRADE → LV2 Hydraulic Catcher +250 · 300」、NPC 家园 L4「+1100 → LV5 Aurora Catcher +3000 · 20000」、测试 L5「+3000 → LV6 Halo Catcher +9000 · 300000」、L6「MAX · PERFECT WINDOW 0.48s」，和 Economy 一致，控制台无报错。未保存、未提交。

- **12-02 [逻辑] F12 支架升级特效接线**：`WorkshopView` 顶部可选 require `OrbitShared.CatchUpgrade`（美术模块，8,590 字节），在 `op == "upgrade"`（放 unlock 和弦处）和 `op == "testLevel"` 里调 `CatchUpgrade.play(self.area, w.level)`，只在自家客户端。已同步 Studio，字节一致（WorkshopView 38,183）。Play：testLevel → L2 时 `_ShowFX` 出现 UpgradeColumn / UpgradeScan，约 2 s 后自动清理，控制台无新报错；真实付费升级被「先完成首飞」挡住，没在实飞后走过，留给用户验收。未保存、未提交。

- **12-02 [逻辑] M2 机器人 / M3 蛋 核对**：美术 `RobotKit`（16 款）和 `logic.Robots` 的 ID、稀有度逐个一致；`EggKit.build("moon")` 正常。Play：服务器写玩家属性 `Robots = moon_1,jupiter_4`，`RobotFollow` 自动改用 `RobotKit.build`（Robot_…_1 37 件、_2 73 件带 Trail），跟在角色约 5 格处，控制台无新报错。代码未改。下一步可做：图鉴 / 机器人页 / 开蛋结果卡片换成 ViewportFrame 模型（T8 约定，逻辑做）。

- **12-02 [逻辑] 卡片 3D 模型（T8）**：新客户端模块 `ModelView`（StarterPlayerScripts，ModuleScript）：`ModelView.new(parent, "robot"|"egg", id, {dark, spin})` 用美术 `RobotKit` / `EggKit` 建 ViewportFrame（每个 id 只建一次模板，去掉粒子 / 拖尾；共用一个 RenderStepped 自转；`dark` = 黑剪影；模块不在时返回 nil 退回图标）。接入：Pages 的 `card()` 新字段 `model = {kind, id}`（蛋内容 2×2、开蛋结果、背包），装备列表、开蛋页大蛋和两侧蛋；IndexView 机器人卡（未拥有 = 黑剪影）和普通页左侧蛋列。已同步 Studio，字节一致（Pages 60,525 / IndexView 16,821 / ModelView 3,215）。Play：孵 3 个月球蛋，结果页 3 个模型（144 / 126 px）；16 款机器人 × 彩色 / 剪影 + 3 颗蛋共 35 个 ViewportFrame 0.04 s 建完，全部在视野内，控制台无新报错。新存档首飞前机器人页 / 图鉴入口隐藏，这两页没在 Play 里打开过，留给用户验收。未保存、未提交。

- **12-02 [逻辑] F5 开蛋演出接线 + F6 核对**：`WorkshopView` 可选 require `OrbitShared.EggShow`；`hatch` 分支先关页面、`animating = true`，`task.spawn` 调 `EggShow.play({stand = eggPart 所在的 ShopSlots 模型, egg = slot, robots = 新抽到的 id})`（pcall），演完再 `Pages.hatch`；模块不在时照旧直接出结果页。已同步 Studio，字节一致（WorkshopView 38,973）。Play：抽 1 → 演出 4.4 s 镜头 Scriptable，4.7 s 出结果；抽 3 → 5.6 s 出结果、3 张模型卡；演完镜头回 Custom。F6（调用没改）：直接调 `CrashShow.play` 测有机器人（跟随模型 LocalTransparencyModifier 演出中 = 1、演完 = 0）和 rebuild，各约 5.7 s，无报错。真实飞行坠毁没跑，留给用户实测。`onReveal` 全服公告未接（传说公告还没设计）。

- **12-02 [逻辑] 星鲲占位换成 M7 KunKit**：`KunHud` 可选 require `OrbitShared.KunKit`；`kunStart` 时 `KK.build({lod = "near"})`（191 件），每帧 `KK.pose(kun, sample, s)`，sample(d) = 贝塞尔路线上头部往回 d 格（按路线长度换算参数，起点前 / 终点后沿切线延伸），加一点上下游动波。KunKit 不在时退回原来的一串发光球。已同步 Studio，字节一致（KunHud 10,299）。Play：`testEvent` 后星鲲出现，头部每 1.5 s 前进约 140 格、平稳，头到尾 222 格、身体在头后方。控制台多了 3 条 `rbxassetid://81504106 Request asset was not found`，所有脚本源码和场景属性里都没搜到这个 id，来源未查明（可能是演出里临时生成的音效 / 贴图）。F7 KunShow 到了以后这段占位整体换掉。

- **12-02 [逻辑] KunKit v2（鲸体型）核对**：接口不变，KunHud 不用改。Play：testEvent 后星鲲正常游动，282 件，头到 Tail 185 格、在头后方；`KK.pose` 每帧约 0.39 ms；巡游前后客户端帧率一样（Studio 后台渲染约 15 fps，没有下降）。这次控制台没有再出现 81504106（美术确认不是他们的资源）。

- **12-02 [逻辑] KunKit v3 核对**：接口不变。Play：496 件 / 143 Beam，build 4 ms，`KK.pose` 每帧约 0.73 ms；巡游前后客户端帧率一样（Studio 后台约 15 fps）；头到 Tail 186 格在头后方；无新报错。真机前台帧率待用户实测时看。

## [美术] 12-02 · F2 掠过镜头与长航线（白模，待验收）

- 用户确认方案（「开做，接线交逻辑」），又要求「想要看得清，请逻辑会话在掠过门之间加转场时间」：两件事都已用 SendMessage 发给逻辑会话 D1 M2 逻辑（local_64dc7218）。
- `FlightShow.lua`（LF 25,980，Studio 逐字节一致）、`FlightCamera.lua`（4,425）、`SoundBank.lua`（1,814）：新增 `opts.plan` / `opts.t0`，按 `plan.laps` 门序列自己排航线，不再需要 RouteShow 的时刻映射。爬升 → 每颗途经星一段「掠过弧」（沿轨道 a0 ± 0.42 rad 擦过星球外侧，门在弧中点 = 服务器 gate 时刻）→ 星间转场（贝塞尔 + Hermite 缓动，两端速度和掠过弧接上）→ 目的地绕圈（每圈结束 = gate）→ 返航（到 landStart）→ 降落（到 duration）。门之间有转场时间时整个掠过窗口都是擦过弧；门首尾相连时只用窗口的 60%，其余做跃迁。旧的 `legs` 写法保留。6 颗星的轨道狂热都认（模型名 = key 首字母大写）。掠过门过门：冰蓝小一号闪光环 + 火花 + 点光；进弧一声呼啸（`SoundBank.flyby` = 9119379402，Creator Store 免费）。转场速度 > 240 studs/s 时火箭前方出跃迁光线（`FlightFX.WarpDisc` 粒子，700 时最满），`show.warp` 0–1、`show.velocity` 给镜头用。
- `FlightCamera.lua`（认领到美术，原来两张归属表都没列）：新增 `View:follow`（缓动相对火箭的偏移，快速段不会甩在后面）；掠过 = 火箭后方偏外偏侧，看向星球 30%，FOV +8；转场 = 侧后追尾看向下一颗星，跃迁时收成正后方、FOV 最多 +24；返航也改成 follow。
- Edit 离线验证（海王星航线，T5 全套 speed 2）：模拟逻辑插 2.4 ÷ 速度 的星间转场，掠过弧 0.6 s / 转场 1.2 s，转场最高约 840 studs/s（土星 → 天王星）；不插（现在的逻辑数值）时转场只有 0.24 s、约 1960 studs/s，演成跃迁。截图 `art/review/F2_*.jpg`（月球门、木星门、火星→木星转场、接近海王星），测试件、`_ShowFX`、测试音效已清。粒子在 Edit 不喷，跃迁光线要 Play 看。
- 交给逻辑（接口见 HANDOFF 第 21 节）：`FirstFlight.client` 传 `{plan = plan, t0 = intro}` 并直接 `runTo(t − intro)`；`RouteShow` 去掉木星代演；`Rules` 在掠过门之间加转场时间。
- 已知：编辑器里途经星都是锁定态（护盾 + NEED Δv 标签），实飞时途经星该不该先解锁 / 隐藏标签由逻辑定（掠过时能看到「NEED Δv」但其实够了）。M10 掠过门暂复用轨道门，看完实飞再定是否缩小 / 斜放。
- Studio 未保存；git 未提交。
- **12-02 逻辑已接线并 Play 验证（逻辑会话转告）**：Economy.HOPS = {1.2, 3.0, 3.2, 4.8, 3.3} ÷ 速度（用户选「按距离」），海王星满配四段掠过门间隔 0.60 / 1.50 / 1.60 / 2.40 s，掠过弧用满整个窗口；FirstFlight.client 传 `plan` / `t0 = intro`，HarborView 邻居传 `plan` / `t0 = 0` / `fromPad`，RouteShow 去掉木星代演。测试配装飞海王星 5 道掠过门 + 绕 2 圈 + 落地，控制台无报错。途经星飞前已由 reach 逻辑解锁，飞行中看不到「NEED Δv」。美术侧核对：Studio 里 FlightShow / FlightCamera / SoundBank 仍和本地逐字节一致。待用户实飞验收；Studio 未保存，git 未提交。

## [美术] 12-02 · F2 v2：实飞反馈后重做掠过 / 入轨 / 出轨（待验收）

- 用户实飞反馈：掠过星球时镜头晃得厉害；想延长掠过时间、掠过门 PERFECT 给火箭助推（加速 + 破风特效）；开始 / 结束绕星时火箭和镜头角度不自然。用户选「A 纯表现助推」（不改服务器时间），掠过窗 2.0 s 已转告逻辑会话。
- `FlightShow.lua`（LF 33,190）：掠过改成穿门直线 + 掠过门按穿门方向转（cleanup 还原）；转场 / 爬升 / 返航统一贝塞尔 + Hermite，两端速度接上；火箭转向限速 220 度 / 秒；返航也有跃迁光线；新增 `flight:boost(i)`（门后半段加速约 2.4×、破风锥、双环、闪光、音效，每门一次）。
- `FlightCamera.lua`（5,781）：重写成「按段算理想机位 + 换模式按相对火箭偏移淡入」，方向用缓动后的速度，掠过用段自己的固定坐标系；入轨淡入 2.0 s、落地 1.6 s、掠过 1.2 s；返航前半段才逐渐转向家园；助推时镜头后推 + FOV 加大。
- Edit 离线测量（海王星 T5）：掠过镜头最快 100 度 / 秒（原 300–400）、返航起点 111（原 1757）、落地 156（原 326）、火箭转向全程 ≤ 218（原 500–700）。两个模块 Studio 逐字节一致；测试件、`_ShowFX`、测试音效已清，门已还原。
- 交逻辑：本人飞行掠过门 PERFECT 调 `flight:boost(i)`（i = plan.laps 下标）；`Economy.FLYBY` 1.2 → 2.0（等逻辑改完美术复测）。接口见 HANDOFF 第 21 节 v2。
- Studio 未保存；git 未提交。
- **12-02 v2.1 复测**：逻辑把 `Economy.FLYBY` 改成 2.0（speed 2 时掠过窗口 1.0 s）、FirstFlight 在掠过门 PERFECT 时调 `flight:boost(i)`，Play 验证无报错（逻辑会话转告）。美术复测发现火星入轨镜头有 450 度/秒的单帧尖峰（目标绕星转过 180° 后插值翻边），FlightCamera 改成每帧从当前朝向转向目标（6,249），现在 4 种配装各段镜头都 ≤ 155。破风锥加 Neon 内壳并前移到机头前方（FlightShow 33,764），截图 `art/review/F2_助推_破风锥_侧面.jpg`、`F2_助推_飞行镜头.jpg`。两个模块 Studio 逐字节一致。Studio 未保存；git 未提交。
- **12-02 v2.2 落地镜头**：用户实飞反馈「火箭落地，camera 来回晃动 2 下」（逻辑会话转告）。原因在 FlightCamera：返航转竖直下落时追尾镜头转到火箭正上方，降落镜头又从俯视淡入到仰视。改成出轨一次淡入「落地侧拍跟随」，返航和降落全程都用它，镜头和火箭平齐一起下降（FlightCamera 6,560）。4 种配装实测返航 ≤ 66 度/秒、降落 ≤ 3，俯仰 -21° ~ -5°（原 -80° ~ +13°）。同时按逻辑请求加了 `flight:boostEntry()`（入轨门 PERFECT，只播特效，FlightShow 34,240）。Studio 逐字节一致，已通知逻辑接线。Studio 未保存；git 未提交。
- **12-02 [美术] M6 回收支架 L5 极光 / L6 星环**（用户「先做模型」「尽量还原原画」）：`CatchArms` 扩到 6 级，按 A-C3 做 L5 水晶柱 + 丝带 + 磁力爪 + 光帘、L6 白金柱 + 星环 + C 形金爪 + 金冠宝石；对照原画修了 L5 柱子发暗、光帘成色块、背鳍方向。按用户追加要求加主题待机特效（L5 极光雾 / 光点 / 磁场火花，L6 星尘 / 宝石光晕星芒 / 彩虹闪点 + 点光）。验收台 `_M6Review`（z ≈ 280）。用户改规则：以后验收直接通知，在 Studio 里看，不发截图。待验收；Studio 未保存；git 未提交。详见 HANDOFF 第 22 节。
- **12-02 [美术] M6 已验收；F12 支架升级特效**：用户验收 M6，让开始 F12。原来升级只有换模型 + 音效 + 提示，新做 `OrbitShared.CatchUpgrade`（`CU.play(area, level)`）：台面冲击环、每根支架半透明光柱 + 能量环扫上去、顶端按级爆开（L5 极光柔光、L6 星芒 + 彩虹纸屑）、台面第二道环。Edit 里对 `_M6Review` 五座都试播过，无报错、播完清理干净。待逻辑在 WorkshopView 升级时接线，再请用户在 Play 里升级验收。Studio 未保存；git 未提交。
- **12-02 [美术] M2 维修机器人 + M3 机器人蛋**（用户「开始 M3\M2 制作，对照原画尽量还原特性」「机器人本身带有的特效，也需要制作」）：新模块 `RobotKit`（16 款，含挂点、拖尾和各款自带特效）、`EggKit`（3 个蛋 + 开蛋裂片）。验收台 `_M23Review`（`_M6Review` 后面）。待验收；Studio 未保存；git 未提交。详见 HANDOFF 第 23 节。
- **12-02 [美术] 传说 / 限定 / 鲲宝加强特效**（用户「体内冒出红黑色火焰之类…特效可以做的夸张一些」）：`RobotKit` 新增 ULTRA 层，7 款各有主题体内火焰（像素龙、木卫指挥官是红黑火）+ 环绕件 + 快闪件。Studio 逐字节一致，`_M23Review` 已重建。待在 Play 里验收；Studio 未保存；git 未提交。详见 HANDOFF 第 23 节。
- **12-02 [美术] F5 开蛋演出 + F6 机器人维修**（用户「continue F5、F6」）：新模块 `EggShow`（落蛋 → 摇晃 → 破壳 → 机器人升起，按稀有度加光柱 / 纸屑 / 传说全屏闪 + 光芒；抽 3 依次破壳）。`CrashShow` 改成玩家自己的机器人飞来修（隐藏跟随模型、放大同款、修复光束），没有机器人时「回舱重组」。Edit 里抽 3 和两种维修都试播过，无报错、清理干净、火箭归位。待逻辑在 WorkshopView 的 hatch 接 EggShow；CrashShow 调用不用改。Studio 未保存；git 未提交。详见 HANDOFF 第 24 节。
- **12-02 [美术] M7 星鲲模型**（用户「继续做 M7」）：
  - 新模块 `KunKit`，按 A-E4 做出鲸头、12 节身体、鹏翼、星系盘和尾鳍，分 near / far 两档。
  - 提供 `pose` / `wave` 接口，给 F7 巡游用。
  - 验收台 `_M7Review`：天上 z ≈ 470 / 600，Play 里会游动。
  - 待验收；Studio 未保存；git 未提交。详见 HANDOFF 第 25 节。
- **12-02 [美术] M7 星鲲 v2**：用户说第一版「像虫，不像星鲲」。重做成鲸鱼体型：连续光滑鲸身、长吻 + 白色大下颌 + 喉褶、背上金纹网格、上掠鹏翼、贴身星系、扇形羽尾。接口不变，逻辑那边的占位巡游可以直接用。待验收；Studio 未保存；git 未提交。详见 HANDOFF 第 25 节。
- **12-02 [美术] M7 星鲲 v3 优化**（用户 4 条）：鹿形龙角、杏仁竖瞳怒眼（光晕 + 眼光拖尾）、翅膀（覆羽 + 三列金缘飞羽 + ForceField 流光翼膜 + 贴图光带）、尾部（7 根尾羽 + 常驻星云流带 + Trail）。贴图都用引擎内置，没有上传。near 496 件。待验收；Studio 未保存；git 未提交。详见 HANDOFF 第 25 节。
- **12-02 [美术] M7 星际鲲鹏新版 `KunPeng`**（用户给新原画，要求高度还原，旧版保留对比）：自绘并上传 5 张贴图（金缝甲片鲸身、体侧星系、羽片、能量翼膜、光丝），新模块接口和 KunKit 一样；金头冠、发光蓝眼、贴图羽翼、背刃、细尾柄 + 7 根羽尾 + 10 条星云流带。验收台 `_M7ReviewB`（z 800 / 960）。待用户对比验收；Studio 未保存；git 未提交。详见 HANDOFF 第 26 节。

## 12-03 · M2 会话记录

- **12-03 星系拉开 v2（设计会话确认，用户授权「重算后告诉结果即可」）**：采用逻辑方案 C（航行段 d ÷ 400 不封顶、海王星一圈 9 s、不补偿金币）；远星到过木星后才显示。设计方案更新记录、经济表 v3.3 已写；代码由逻辑 / 美术改。
- **12-03 星系 v2.1（美术实现）**：7 个天体两两相隔 ≥ 25°，距家园 700 / 1,295 / 2,095 / 3,380 / 5,325 / 6,345 / 7,900；相邻段长度保持方案 C，HOPS 和经济不变。远星显示（客户端 FarSky）：MaxDest ≥ 3 或飞行中接近木星时 2.5 s 淡入。逻辑已加玩家属性 MaxDest。设计方案更新记录已改。**12-03 起方案和验收都由用户本人确认**，设计会话只记录规则。
- **12-03 星球逐颗发现（用户定，美术转告）**：只看得到月球 → 到过月球显示火星 → 到过火星显示其余全部并一直显示；首次抵达火星时公告「已解锁本星系所有星球」（一次）；未发现的星连同锁定牌、HUD 航线、图标一起隐藏。取代上一条「到木星才显示远星」。美术侧已在 Studio 生效（未保存），HUD / 图标 / 公告由逻辑做。设计方案更新记录已改。

- **12-03 [逻辑] 星鲲切到 KunPeng**：用户验收新原画版 M7（美术转达），`KunHud` 改为优先 require `OrbitShared.KunPeng`，找不到时退回 `KunKit`。已同步 Studio，字节一致（KunHud 10,466）。Play：testEvent 后 KunPeng 正常游动（409 件 / 28 Beam，4 s 前进约 470 格，尾巴在头后方 186 格），帧率前后一样，无新报错。之前的 `rbxassetid://81504106` 查明是测试账号头像帽子 `Hat1.Handle.TextureID`，和游戏无关。

- **12-03 [逻辑] 巡游光球换成 M8 PickupKit**（用户定）：`KunHud` 可选 require `OrbitShared.PickupKit`；光球 = `PK.build("orb", {scale = 原尺寸 / 6})`，每帧 `PK.animate`，被抢 `PK.setTaken` 后 0.3 s 删除，点击按模型中心投影；PickupKit 不在时退回霓虹球。已同步 Studio，字节一致（KunHud 11,173）。Play（另起一份 KunHud、假装绕月球）：光球模型出现、自转浮动、点击命中正确的光球 id、被抢后移除、kunEnd 后清空，无新报错。真实飞行里的抢光球留给用户实测。

- **12-03 [逻辑] 去掉 KunKit 兜底**：用户验收 M8 并要求删旧星鲲（美术已删 KunKit、_M7Review、B17）。`KunHud` 只 require `KunPeng`（不在时退回发光球）。已同步 Studio，字节一致（KunHud 11,113）。Play：testEvent 后 KunPeng 409 件正常游动，无新报错。

- **12-03 [逻辑] 星系拉开 v2 经济重算（只分析，常量未改）**：按 v2 相邻段距离，HOPS 按 d÷400 不封顶 = [2.02, 4.83, 5.03, 7.91, 6.70]。到目的地的转场保持现值时，海王星单趟 41.4 s，超过 40 s 上限；再把海王星一圈 10 → 9 s（方案 C）就是 39.9 s，远星每小时收益降 1–4%，不用补偿金币，海王星首达中位 16:49、20 分钟到达 88%。转场按「末段 × 1.6」的方案会超限且收益降 12–15%，不推荐。明细在共享笔记 logic_A4_economy_rerun_v2.md；方案 C 由美术转总控 / 设计确认后再改 Rules / Economy / Orbits.orbitDur。
- **12-03 [逻辑] 玩家属性 MaxDest**（美术远星隐藏要用）：`HomeSession` 在 join 和落地结算成功后写 `player:SetAttribute("MaxDest", maxDest)`。已同步 Studio，字节一致（HomeSession 22,294）。Play：服务器和客户端都读到 MaxDest = 0（新存档）；落地后更新这条没实飞验证。
- **12-03 [逻辑] 星系拉开 v2 方案 C 落地**（设计会话确认，用户授权「需要重算就重算」）：
  - 常量：`Economy.HOPS = {2.02, 4.83, 5.03, 7.91, 6.70}`（相邻星距离 ÷ 400，不封顶）；海王星 `lap` 10 → 9 s；到目的地的转场不变；金币不补偿。`m2_economy.py` 同步并重跑报告：海王星首次到达中位 16:49（P25–P75 15:26–19:00），20 分钟内到达 88%，火星 4:49 / 木星 7:20 / 土星 10:12 / 天王星 13:19。
  - 测试：`studio/tests/Performance.lua` 时长更新为木星 26.7、土星 29.0、天王星 33.7、海王星 35.4。T10：Studio `Rules.performance` 和 Python 的 465 种入轨组合时长总和一致（12,167.266），最长 39.895 s，没有超 40 s 的组合。Performance / FlightRules / Settle 在 Studio 通过。（`run.luau` 里 `Settle == 3` 的断言早已过时，Settle 现在返回 4，不是这次引入的。）
  - Economy 已同步 Studio，字节一致（10,621）。Orbits 里海王星 orbitDur 10 → 9 由美术同步。
  - 远星隐藏的引用检查：图鉴星球页只用图标；U19 横幅只建 GUI；组装舱 `View:planets()` 和「IN RANGE」揭幕（`PR.play`）只对 reach / maxDest 已到的星触发；FirstFlight / FlightShow 找星球模型都用 FindFirstChild 并判空。按 TIER_GATE，maxDest < 3 时最多只能飞到木星，所以正常游戏里土星以外的星在显示之前不会被航线、揭幕或飞行引用（只有 Studio 测试操作 testKit 能绕过）。建议隐藏用透明度 / LocalTransparencyModifier，不要搬走或删除模型。
- **12-03 [逻辑] 星球逐颗发现：UI 接线**（用户规则，美术 FarSky / `Orbits.visible` 已做）：
  - `logic.Text` 新增 `T.seen(key, maxDest)`（调 `Orbits.visible`，Orbits 不在时一律可见）和 `T.where`（没发现的星显示「???」）。
  - 组装舱 ROUTE 星链和 Δv 刻度只画已发现的星和本趟目的地；图鉴星球页不列没发现的星；火箭、机器人、蛋、装备位的「REACH X」文字和 HUD「NEXT: X」里，没发现的星写成 ???。
  - 第一次到达火星（落地 firsts 含 mars）后，U19 横幅结束 2.8 s 时屏幕上方弹「ALL PLANETS DISCOVERED!」（`Pages.announce` / `View:galaxy`，约 5 s，同一存档只会触发一次）。
  - 已同步 Studio，字节一致（Text 4,494 / IndexView 17,094 / Pages 62,398 / WorkshopView 39,342 / FirstFlight 27,100）。
  - Play：T.where 对 MaxDest 0 / 1 / 2 的结果对；公告滑到 y = 86，约 5 s 后自动移除；控制台无新报错。组装舱星链的实际渲染和「首次到达火星」整条流程没有实飞验证。
  - 蛋的名字（如 JUPITER EGG 页标题）没改，因为蛋台本身在家园里看得见。

- **12-03 [逻辑] 升级牌改成鼠标点价格胶囊（美术件 LuckButton / RollsButton / UpgradeButton 带 ClickDetector）**
  - 客户端 WorkshopView：去掉 Roll 牌的 E / F 两个 Prompt 和 Catcher 牌的 E 键 Prompt；在三个命中件的 `ClickDetector.MouseClick` 上接 `View:boardBuy(op)`，只认本地玩家、只接自己家园。
    - 买得起 → 直接发 `upgradeLuck` / `upgradeRolls` / `upgrade`（Catcher 以前是先开页面，现在直接买）。
    - 买不起 → 提示「NEED x MORE COINS」并打开对应页面（roll / upgrade 页，有红色 NEED 和 GET COINS）。
    - Rolls 到 3 级后点胶囊打开 Robux 加垫通行证。
  - 服务器 HomeSession：`near` 加半径参数；点击 40 格，所以距 RollBoard.Board / UpgradeButton 44 格内都算够近（原来按 Roll 按钮 / 升级牌 26 格）。每次推快照时按等级设 Roll 牌两个 ClickDetector 的 MaxActivationDistance（满级 0；Rolls 满级但没买通行证仍 40）。Catcher 的由美术 `CatchArms.updateBoard` 自己设。
  - 已同步 Studio，字节一致（HomeSession 23,176 / WorkshopView 39,107）。Play：家园里不再有升级 Prompt；距牌 36 格过距离判定、50 格提示 GET CLOSER；testLuck 满级后 LuckButton 距离变 0、退回 1 级恢复 40；控制台无新报错。真实鼠标点击和扣钱升级没测（测试档没完成首飞，服务器拦在 FINISH THE FIRST FLIGHT）。

- **12-03 [美术] 星鲲新版体侧星云放大**：鲸身外加一层透明星云壳 + 新贴图 `kp_galaxy`，星系直径约 55 格（原来只露出十几格），远景版也生效。待验收；Studio 未保存；git 未提交。详见 HANDOFF 第 26 节末。
- **12-03 [美术] 体内星云 v2**：按原画细节图重画（倾斜椭圆旋涡、暖白核 → 粉紫 → 蓝臂、星点），边缘柔和淡出，去掉被鲸身切出的直边。待验收；Studio 未保存；git 未提交。
- **12-03 [美术] 体内星云 v3：会转**：星系改画在两颗透明星云球上（贴图在球的赤道点），球绕体侧法线慢慢自转（约 18 秒一圈，pose 里新增 `spin`），星系底改成全透明。待验收；Studio 未保存；git 未提交。
- **12-03 [美术] M7 星鲲验收通过**（新版 `KunPeng`）。已通知逻辑会话把 require 从 KunKit 换成 KunPeng。接着做 M8 拾取物。
- **12-03 [美术] M8 拾取物**：新模块 `PickupKit`（光球 / 幸运药水 / 鲲鳞，build / animate / setTaken / viewport），按用户要求高度还原原画。
  - 自画并上传 4 张贴图：币面、四叶草、鲲鳞正面、鲲鳞白边剪影。
  - 圆形柔光用 Billboard 同心圆叠成，药水加白描边，鲲鳞用叠层贴图板做出白色厚边。
  - 验收台 `_M8Review`（z 1080）。待验收；Studio 未保存；git 未提交。详见 HANDOFF 第 27 节。
- **12-03 [美术] M8 拾取物验收通过**；按用户要求删除旧星鲲：`KunKit` 模块、`_M7Review` 验收台、B17 建造脚本，Studio 和本地都删了。新版 `KunPeng` / `_M7ReviewB` 保留。已通知逻辑会话：KunHud 去掉退回 KunKit 的分支，光球换成 `PK.build`。Studio 未保存；git 未提交。
- **12-03 [美术] 星系拉开方案 + F7 星鲲巡游方案**：`docs/M2_星系尺度与F7星鲲巡游_方案.md`，总控审过，三点决定写在方案 C 节。
  - 天空盒等 8 张贴图上传前单独问用户。
  - 星系布局白模先给用户看过再美化。
- **12-03 [美术] 星系拉开 A 白模**：`Orbits.LAYOUT` 把 6 星和虫洞沿家园视线往外推 1.6–3 倍，半径放大 1.5–2.6 倍。海王星距家园约 5250 格，渲染正常，没有被雾吃掉。等用户在 Studio 里过目；Studio 未保存；git 未提交。详见 HANDOFF 第 28 节。
- **12-03 [美术] 星系拉开 v2**：按用户反馈重摆。家园只看得到月球 700 / 火星 1300 / 木星 2200 格；土星 4000、天王星 5800、海王星 7600、虫洞 9500 格标 `Far`，到木星后再显示。已请逻辑按新距离重算飞行时间和经济表（HOPS 不封顶，建议 d ÷ 400）。Studio 未保存；git 未提交。详见 HANDOFF 第 28 节末。
- **12-03 [美术] 星系 v2 时长和经济定稿**：总控确认逻辑的方案 C（航行段 d ÷ 400 不封顶，海王星一圈 9 s，单趟 ≤ 40 s，不补偿金币）。`Orbits` 里海王星 `orbitDur` 已同步成 9。远星隐藏等逻辑加好 `MaxDest` 属性再写。
- **12-03 [美术] 星系 v2.1 + 远星隐藏**：
  - 按用户反馈把 7 颗星在天空里均匀铺开（两两 ≥ 25°），各段长度不变，所以时长和经济不用改。
  - 新客户端脚本 `FarSky`：到过木星之前藏起土星、天王星、海王星和虫洞，到木星时淡入「发现」。Play 已验证。
  - Studio 未保存；git 未提交。
- **12-03 [美术] 逐颗发现**：火星改成到过月球才出现，其余星到过火星才出现（`Orbits.REVEAL`、属性 `RevealAt`、`FarSky` 重写）。锁定牌、锁图标、护盾一起藏。Play 三档验证通过。HUD 航线、星球图标和解锁公告交给逻辑。Studio 未保存；git 未提交。
- **12-03 [美术] 星球锁定牌去掉文字前的锁**，只保留星球上的锁图标。Studio 未保存。
- **12-03 [美术] 场景闪烁修复**：验收台步道和 6 座连桥的桥面不再压进地板；商店底座压边、传送带滚轮错开同高面。Studio 未保存。
- **12-03 [美术] 组装舱**：去掉 WORKSHOP 控制台；LOAD PARTS 信息屏从屋顶挪到舱外侧地面、人眼高度。传送带抬高试过后按用户要求还原。Studio 未保存。
- **12-03 [美术] LOAD PARTS 屏**：改成组装舱门上方的悬挂招牌（朝下倾 12°，上下霓虹灯条随状态变色）。Studio 未保存。
- **12-03 [美术] 部件区防闪 + 商店降亮 + 点击升级牌**：暗门不再前后重叠、部件区地面加厚；商店霓虹圆盘只留一圈边、调暗；LOAD PARTS 去掉灯条；Roll / Catcher 两块牌统一样式（去扫描线），价格胶囊可直接点击（购买接线交逻辑）。Studio 未保存。
- **12-03 [美术] 三块展示牌统一样式**：CHANCES 概率牌改成和 ROLL UPGRADES、CATCHER 同一套（深蓝面板、青边、居中标题、圆角行、底行 LUCK 倍率）；重新同步了 Studio 重启后回退的 Catcher 牌和 Roll 牌扫描线。Studio 未保存；git 未提交。
- **12-03 [美术] 店名精简**：三个店招改成 SELL / SHOP / ROBOT EGGS，去掉蛋价和「4 PASSES」副标题。Studio 未保存。
- **12-03 [美术] 展示牌字放大**：三块牌删掉背后的 Frame 板，边框统一成牌面上的青色细线；Roll 牌去等级圆点、CHANCES 去进度条、Catcher 只写「+10 → +25」，牌面稍加大，字约放大 1.5–2 倍。Studio 未保存。
- **12-03 [美术] F8 出售 / F9 图鉴领取 / F11 幸运药水演出**（方案用户已通过）：三个客户端演出模块 SellShow / IndexShow / PotionFX（+ PotionAura 光环和左侧增益栏、FxReviewDemo 验收演示），接口写在 HANDOFF_STUDIO 同日条目，已告诉逻辑会话怎么接。Studio 未保存。
- **12-03 [美术] 验收区整理**：步道补齐、中文门头招牌和每台立牌、M8 落地、M7 星鲲用传送观景台；Play 实走 9 座台全部走通（4 座台还需逻辑删掉开局隐藏的代码）。详见 HANDOFF_STUDIO。

## 12-04 · M2 会话记录

- **12-04 坠毁维修改为全部机器人一起修**（用户定）：装备几个就有几个飞去修，最高稀有度居中主修；收益算法保持现状（用户确认：保底 × (1 + 全部装备机器人金币加成之和 + 图鉴) × 金钱通行证），结算单逐只列出加成。美术改 F6 多机器人演出，逻辑改 `Robots.repairer` 返回列表并接线。
- **12-04 用户验收 + 离开期间安排**：用户验收 F12、M2、M3、F5、F6（含多机器人维修）、12-03 场景改动。用户休息期间美术 / 逻辑制作（商业化、上线准备除外）由总控安排和验收，完成后跑全量流程测试并修复，用户回来后出工作报告。已知问题 5 条和剩余制作见 `docs/M2_收尾任务表.md`。

- **12-04 [逻辑] 接美术 F8 出售 / F9 图鉴领取 / F11 幸运药水演出；Play 里不再藏验收台**
  - F8：出售成功后 WorkshopView 用两次快照的背包差算出卖掉的部件（档位色 R.TIER）和到手金币（Workshop.sellPrice），调 `SellShow.play{shop, items, coins, counter, all, gui}`。发出售命令时给 HUD 金币框设 `CoinHold`，计数器保持旧数，演出结束（或出错 / 8 s 兜底）再跳到新数。出售页面在横屏时贴左（x = 104），不挡回收站。
  - F9：图鉴面板打开时，可领取的节点挂 `IndexShow.ready`（领取、变状态、关面板时 stop）；点 CLAIM 后在 claimIndex 快照里调 `IndexShow.claim`，100% 节点把幸运徽章飞到图鉴底部的加成文字（HUD 没有单独的幸运显示）。
  - F11：HomeSession 每次推快照写玩家属性 `LuckPotionUntil = data.luckPotionUntil`（os.time 与 GetServerTimeNow 同一纪元）；有 PotionAura 时隐藏 U18 的药水图标，免得两个计时。HUD 金币框加属性 `HudCoinCounter = true`。
  - FirstFlight.server：删掉开局把 `_PartsReview / _P0Review / _PaidBrackets / _DroneReview` 挪进 ServerStorage 的循环（用户批准验收台整理方案）。
  - 已同步 Studio，字节一致（FirstFlight.server 5,141 / HomeSession 23,391 / FirstFlight.client 27,411 / WorkshopView 41,171 / IndexView 18,619）。
  - Play：四座验收台留在 Workspace；手动写 LuckPotionUntil 后增益栏出现在金币框下方 (1026, 74)，旧药水图标隐藏；卖一个 engine_3：金币 880 到账时计数器仍显示 0，演出 2.6 s 后跳到 880；出错（NO DUPES）立即放开。控制台无新报错。图鉴领取演出没实测（测试档到不了 25% 节点），出售页偏左没看画面。

- **12-04 [逻辑] 坠毁维修改成全部装备机器人一起修**（用户规则，总控转达；收益算法不变）
  - `Robots.repairer(data, passes)` 改为返回全部装备中的机器人 id 列表：稀有度高的在前，同稀有度金币加成高的在前，再按装备顺序；没有机器人返回 `{}`（回组装舱重组）。receipt 的 `repair` 字段随之变成列表。
  - 客户端：`crash.play(area, rocket, { robots = list, robot = list[1], rebuild = #list == 0 })`（和美术 F6 约定的接口）；提示文字按只数显示 ROBOT / ROBOTS TO THE RESCUE。结算单坠毁时每只机器人一行「名字 · +x%」，提示改为 `T.REPAIR_NOTE`，合计照旧是 ROBOTS +x% 芯片（Text.lua 新增 `T.REPAIR_ROW` / `T.REPAIR_NOTE`）。机器人页每只装备的机器人都带扳手图标。客户端兼容旧的单 id。
  - tests/Robots.lua 按列表改写；Studio Edit 里跑通（稀有度抽样那段没跑）。
  - 已同步 Studio，字节一致（Robots 8,309 / Text 4,691 / HomeSession 23,402 / FirstFlight.client 28,063 / Pages 62,128）。
  - Play 实测坠毁：0 只 → `repair = {}`、回组装舱；1 只 → `{moon_2}`，一行 Bunny Fixer +10%，100 → 110；2 只（Studio 模拟机器人位通行证）→ 两行 +10%，提示 ROBOTS TO THE RESCUE；3 只（到木星后第 3 个位）→ Bunny Fixer +10%、Bunny Fixer +10%、Wrenchy +5%，ROBOTS +25%，100 → 125。控制台无新报错。美术 F6 多只机器人的画面没有截图核对。
- **12-04 [逻辑] L1 开蛋页空蓝胶囊 + 面板透字；L4 支架合拢时序**（总控任务，已同步 Studio，Play 验证晚完美 / early 都对，L1 / L4 已过）
  - L1：开蛋页蛋下面的蓝色胶囊是展示台底座 Frame（`P.egg` 的 `plat`），没有功能，删掉。底部提示 `Status` 在任一工坊面板或图鉴打开时隐藏（`WorkshopView:controls()`，IndexView 打开 / 关闭时也调一次）。
  - L4：完美接住按得越晚 `inputLead` 越小，lead < 0.12 s 时 `CatchShow.land` 的合拢动画没播完降落段就结束了，perfect / great 的 touchdown 也不补，支架停在半合；"caught" 晚于落地帧到达时 touchdown 按 crash 跑，什么都不做。FirstFlight.client：记 `lateCatch`，确认不是坠毁后补调 `flight.catchShow:touchdown()`；cleanup 前等待 0.3 s → 0.35 s（early 0.65 s，不打断弹跳）。CatchShow.touchdown 补「没合完就合完」+ 防重交给美术（美术同时在改 fitClose，A1）。
- **12-04 [逻辑] L2 四页统一左右分栏 + 手机适配；L3 出售时面板滑走；支架 / 太阳翼接线**（总控任务，已同步 Studio 并 Play 验证，Studio 未保存）
  - L2：开蛋 / 机器人 / 出售 / 图鉴共用 `Pages.split`（左 60 % 页签 + 列表 / 网格，右 40 % 详情卡 + 底部按钮），尺寸统一 `Pages.SPLIT_SIZE`；右栏默认选第一项，不会空。出售页：SELL ALL DUPES 是底部主按钮，单个 SELL 1 在详情卡里，留一个的规则不变。
  - 手机：横屏低端机（Galaxy A06，705×338）原来面板顶在 152 px，只剩 112 px 高，内容被裁掉（870a395 起就有，所有整页面板都受影响）。新 `Pages.place`：放不下 380 px 时面板移到顶部、按 380 高排版再用 UIScale 整体缩小（A06 上 0.69）；`Pages.uiScale` 给按 AbsoluteSize 算偏移的地方（硬币堆、卡片网格、图鉴网格）除回缩放。面板打开时 `UserInputService.ModalEnabled = true`，触屏摇杆 / 跳跃键藏起来（不然压在右下角主按钮上）。四页在 A06 上都完整显示、没有裁字。
  - L3：出售命令发出后出售面板 0.25 s 滑到屏幕左外，F8 演出放完（或出错 / 超时）滑回来并刷新列表；滑动和离开期间不能点。实测 SELL 1：面板离开约 2.3 s，回来后金币和「+160 COINS」提示正确。
  - L5：F8 卖出、F9 图鉴领取（机器人栏 25 %，INDEX BONUS +3 %）、F11 药水（BuffHud 出 ×1.5 计时）Play 里都跑通，控制台无脚本报错。
  - 美术接线：支架升级后 `WorkshopView:fitArms` 等新支架复制到客户端再 fitClose；飞过的火箭在台上重建时（重进、邻居家园）收起 T4 太阳翼再 fitClose，刚组装出来的不收。
- **12-04 [逻辑] L1–L5 验收后的三处小修 + A3 / A7 接线**（总控，已同步 Studio 并 Play 验证，Studio 未保存）
  - 点击区 ≥ 44 px（规范 3.3）：WorkshopView 新 `tap(b, fn)`（传给 Pages 为 `P.tap`，IndexView 也用），连 Activated；触屏设备上再给按钮加一层透明 `TouchPad`，按屏幕实际尺寸（含 PhoneScale）补到 44 × 44，够大时隐藏。TouchPad 的按下 / 松开转发给按钮自己的 UIScale（0.94 → Back 回弹到 1，同 UIStyle R.button），手机上手感不变。四页的 `button()`、页签、卡片 / 行、开蛋箭头、机器人槽、图鉴购买 / 领取 / 主按钮、两个面板的关闭键都走它；桌面不加。
  - 开蛋页右栏：蛋台 0.18–0.74 → 0.17–0.85，蛋模型 0.62 × 0.86 → 0.8 × 0.94，「HATCH 3 = …」说明下移到 0.9（引导期有 SKIP 按钮时不显示），右栏上下不再空一截。
  - 面板底色：`Pages.place` 把整页面板 BackgroundTransparency 定为 `P.PANEL_ALPHA = 0.02`（UIStyle R.panel 默认 0.06）。代码里没找到让面板更透的地方，同步后要在 Play 里确认实拍是否还透；同步时比过：Studio / 本地 / 美术工作区的 UIStyle 逐字节一致（0.06），透明不是 UIStyle 改动造成的，就是 6 % 透出了背后亮的场景；改 0.02 后实拍只剩很淡的轮廓。
  - 补充：TouchPad 偏移向上取整（实测手机上可点区 ≥ 44）；开蛋页大蛋 `ModelView` 新参数 `opts.zoom = 1.25`（按包围球取景留白太多），引导期蛋台缩到 0.6 高，免得圆点压到 SKIP。
  - 美术 A3：出售演出播完后不再 `tell("+N COINS")`（SellShow 自己在计数器旁飘 +N），只在演出出错时提示。A7：`padsUnlocked` 播 `padRise`，Robux 到账（op == "grant"）播 `robuxOk`（SoundBank 没有这个 cue 时退回 claim 和弦）。
  - Play 实测：桌面 HATCH / ROBOTS、手机（A06）四页；按钮可点区除关闭键 X（模拟器开局后才切触屏，真机开局即建）外都 ≥ 43–44；控制台无脚本报错。截图在共享笔记 L2_screens/v2_*。
- **12-04 [逻辑] A5 二级预告时序 + 触屏切换补 TouchPad**（总控批准，已同步 Studio 并 Play 验证，Studio 未保存）
  - 沿用存档字段 `seenLevel2`（T12 已有），不新建标记。`Economy.L2_TEASER = 6`；`Rules.teaser(plan)` 给计划加 `plan.teaser = {body = "neptune", start = 最后一道门, finish = start + 6}`，`landStart` / `duration` 各 +6（catchWindow 不变，按实际秒数，不 ÷ 发动机速度）。
  - HomeSession：起飞时目的地是海王星且 `seenLevel2` 未置 → `Rules.teaser(plan)`；最后一道门照旧发 `level2Teaser`（条件改成 `plan.teaser`）；结算时 `plan.teaser` 就置 `seenLevel2`。结算在接住、坠毁、中途退出（leave → settle）都会跑，所以坠毁那趟照常播、读档 / 中途退出后不重播。
  - 美术 FlightShow：返航从 `plan.teaser and plan.teaser.finish or 最后一圈结束` 开始，预告期间火箭继续绕海王星、镜头交 Level2Teaser（美术本地写好后同步）。
  - 触屏切换：`tap()` 在非触屏开局时挂 `LastInputTypeChanged → Touch`（触屏笔记本）和 `TouchEnabled` 变 true（Studio 设备模拟器只发这个），第一次触发就给按钮补 TouchPad；面板关闭键 X 也覆盖到。
  - Play 实测：testKit 海王星首飞，launch 计划 teaser 29.0–35.0 s、落地 32.8 → 38.8 s、duration 41.4；最后一道门 pos 30.0 收到 level2Teaser，41.35 s 接住 PERFECT；第二趟海王星 teaser = nil、落地 32.8（坠毁结算正常）。模拟器开启后 WorkshopPanel / IndexPanel 的 Close 都长出 TouchPad。控制台无脚本报错。
  - 接美术 A5 演出（Level2Teaser / FlightShow teaser 段 / FlightCamera，美术已同步）：删掉 FirstFlight 的 T12 占位（标题 + `_Level2Wormhole`）和服务器的 `level2Teaser` 事件（演出直接读 `plan.teaser`）；预告 6 s 内 HUD 状态行清空、动作键本来就藏（没有门了），字幕不被挡。
  - 实飞（满 PERFECT、狂热开着进最后一道门）：29.06 最后一道门 PERFECT、狂热按原规则退出；29.1–35.4 字幕「A NEW GALAXY IS COMING SOON」（实测中心约 68 % 高）+ L2Teaser 特效在、镜头推近海王星（距 400–800）、期间没有门和判定；35.9 起镜头随返航拉远，38.8 进入接住段，41.37 接住 PERFECT，结算正常。控制台无游戏脚本报错。
- **12-04 [逻辑] A4 星鲲巡游 KunShow 接线**（美术交付成品，已同步 Studio 并 Play 验证，Studio 未保存）
  - KunHud：kunWarn 就 `KunShow.new(seed, {personal})`，每帧 `warn(t − startAt)` / `run`，kunEnd（startAt + 20.5，复明 20 s 之后）`cleanup`；`kunTaken` 转 `show:take(orbId, mine, 光球位置, 自己的火箭)`。演出出错会 warn 一次并 cleanup，不影响横幅和光球。KunShow 不在时才用旧的 KunPeng / 发光球占位。KunHud 保留横幅、光球、点击、奖励飘字。
  - KunEvent：`kunWarn` 多带 seed（异兆 / 影过要按 seed 选入口）；FirstFlight 把第 4 个参数转给 KunHud，`ctx.flight()` 多给 `rocket`。
  - 光球分配没改（每颗星 8 颗，均匀分在 15 s 里）；美术的 `KunShow.passTimes(seed)` 留着以后要让光球跟巨鲲掠过时刻走再用（seed 1：土星 3.3、木星 5.5、火星 8.6）。
  - Play：全服版走真实路径（testEvent，预告 5 s）跑完整个事件，personal 版在客户端直接驱动 KunShow（−20 → 20.5，含一次 take）。两次中途都有 `_KunCC` / `_KunBloom`、StarCount 3000 → 1200、`_KunShowFX` 约 1200 件；结束后 Lighting（Sky 6 面 + StarCount、ColorCorrection、Bloom、子对象）和巡游前逐项比对 0 处差异，`_KunShowFX` 已删。帧率：Studio 窗口不在前台时 Play 锁在约 15 fps，巡游前 / 中 / 后都 14.3–15.0，看不出掉帧（绝对帧率要真机再看）。控制台无脚本报错。

- **12-04 [逻辑] L7 全量流程测试**（总控任务；Studio 未保存、无代码改动）
  - 主流程：新档、不用 TEST，客户端挂脚本按模拟的判定分布自动玩（真实 remote、时间戳、站点距离），跑 20:36、12 趟。到达：月球 0:51、火星 6:32、木星 8:14、土星 10:02、天王星 15:20、海王星 18:45。火星 / 木星晚主要是脚本 bug（4:08 组装被限速拒绝，第 4 趟仍飞月球，约 1:40），扣掉后约 4:55 / 6:35；天王星晚约 1 分钟（土星飞了 3 趟等燃料舱 4 级）。20 分钟：金币 160,865，海王星单趟 104,809（经济表约 122,000），图鉴 星球 6/6、机器人 4/12、型号 1/18。判定 PERFECT 29 / GREAT 23 / OK 0 / MISS 5，比模拟偏好。明细贴在 `docs/M2_实测计划.md` 第 4 节。
  - 覆盖项（允许 TEST）：出售单件 +2,240、出售重复 +1,600、无重复回 NO DUPES；木星蛋 ×1 / ×3 扣 10,000 / 30,000，机器人 8 → 12；升级扣费、买不起回 NEED x MORE COINS、满级回 MAXED；测试通行证开第 3 装备位后，T4（燃料舱 4 级）火箭坠毁 3 / 2 / 1 / 0 个机器人，修理名单按稀有度排序、0 个时为空；全 PERFECT 海王星一趟狂热 6 门（最后一门按规则退出），完美接住；预告没重播（seenLevel2 已存）；4 个验收台在 Play 里能流式加载出来。控制台除 203785492 外无报错。
  - 问题：全服星鲲第一场在开服 4 分钟（`E.KUN.first` 没用上），20 分钟里有 5 场全服 + 1 场个人；别人家园升级牌的 ClickDetector 是 40，鼠标移上去会出现手型但点了没反应。画面、声音、手机尺寸等需要人眼看的项目没自动验。
- **12-04 [逻辑] L7 问题 1、2 修复**（总控决定，已同步 Studio，字节一致，Studio 未保存）
  - KunEvent：全服星鲲第一场改用 `E.KUN.first`（开服 9 分钟），之后每 `K.every`（4 分钟）一次；新人个人版规则不变。Play 里用克隆件把时钟加速 30 倍、remote 换成记录桩跑 20 分钟：个人版 8:00（飞行中，预告 1.5 s）、全服 9:00、13:00、17:00。
  - WorkshopView：非自家家园（别的玩家、空家园、NPC 家园）的升级牌 ClickDetector 在客户端设 `MaxActivationDistance = 0`，服务器改了也压回 0；自家不受影响。Play：Home_0 三个按钮 40，Home_1–5 全 0；服务器把 Home_1 LuckButton 改成 32 后客户端仍是 0。控制台无新报错。
  - 问题 3（203785492）总控确认与项目无关，不处理。
- **12-04 [逻辑] Roll Upgrades / CATCHER 两页简化**（用户要求；先删过 Roll 页，用户改为保留并简化，删除已撤回；已同步 Studio，字节一致，Studio 未保存）
  - Roll 页（`Pages.roll`）：只剩幸运、点位两张卡。图标沿用场景升级牌的四叶草 / 骰子（同一张图），卡上是名字（LUCK / PADS，同牌子）、「现在 → 下一级」、等级圆点和大价格按钮。概率条、幸运来源、部件卡、ROLL AGAIN、x2 LUCK / +1 ROLL 小按钮都去掉（部件和抽卡在场景里，通行证在 SHOP）。点位满级且没有额外点位通行证时，按钮换成通行证按钮，和牌子一致。
  - CATCHER 页（`Pages.upgrade`）：沿用场景接住支架牌的 LV 徽章（不新做图标），显示两档支架名、接住奖励变化、PERFECT 窗口变化、价格按钮。去掉 SHARE。
  - 钱不够：价格按钮变灰，下面红字「NEED x MORE COINS」和 GET COINS（打开商店）；HUD 也照旧飘同一句。满级是灰色 MAX。面板：Roll 宽 42%，CATCHER 宽 26%，两页最高 390 px。
  - Play（新档，真实点击场景牌）：钱够时点幸运牌直接升级（1,100 → 300），不弹页；钱不够时点牌弹出 Roll 页，两张卡都是「NEED 4,700 MORE COINS」+ GET COINS；接住支架牌钱够时直接升到 L2，钱不够时弹 CATCHER 页，显示「NEED 1,500 MORE COINS」。量过控件位置：等级圆点 / PERFECT 行和价格按钮原来挤 2–4 px，已把面板最高从 360 调到 390。控制台无新报错。
  - 首飞后引导停在开蛋那一步时升级牌不响应，这是原有引导规则，没改。

- **12-04 [美术] 紫色访客 Sam 挪近发射台**，三人离发射台距离一致。三个访客改用房主好友装扮的方案做到一半，用户 12-04 取消，已还原（脚本删除，访客保持默认装扮）。
- **12-04 [美术] F6 多机器人一起修**：CrashShow 接 `opts.robots` 列表（最多 5 只），稀有度最高居中主修、其余左右 / 背后错拍一起修，总时长基本不变；接口已和逻辑会话商定。
- **12-04 [美术] A1 支架合不拢**：合拢角改成从张开往里收到刚好贴住火箭；晚按的接住在落地时补完合拢（和逻辑会话一起查的时序问题）。T4 太阳翼火箭还会撑开支架，待总控定是否回收时折翼。
- **12-04 [美术] A2 Roll 区两块牌**以绿色按钮为中心左右对称（空隙都是 1.6），邻居家园也保留概率牌底板。
- **12-04 [美术] T4 太阳翼回收折叠**（总控批准）：回收时翼板向上折起、贴着头锥，支架再合；起飞时展开；组装和展示时保持展开。T4 在 6 级支架上都能合拢贴住。
- **12-04 [美术] 支架合拢角只量火箭实体件**：尾焰和喷口光球不再把夹爪撑开；6 级 × 5 档重测，表在 HANDOFF_STUDIO。
- **12-04 [美术] A6 掠过门**：飞越段的门自动换成细环、青蓝色、侧倾 18°、两侧翼标 + 流动箭头，和轨道门一眼区分；逻辑不用改。
- **12-04 [美术] A7 音效**：SoundBank 新增 17 个音效名（旧 ID 换倍速），加了压限和同时音量上限；蛋、出售、星球解锁、掠过门已接，padRise / robuxOk 交给逻辑。
- **12-04 [美术] A3 出售演出**：时长 2.56–2.77 s（有计数器），已告诉逻辑；建议去掉演出后重复的「+N COINS」提示。
- **12-04 [美术] A5 关卡 2 预告**：第一次到海王星，最后一圈后插 6 s，镜头转向虫洞推近、虫洞加强、闪出第二星系、字幕「A NEW GALAXY IS COMING SOON」，再接返航。已同步，Edit 里逐帧看过；逻辑已接（存档沿用 seenLevel2），待 Play 实飞。
- **12-04 [美术] A5 实飞通过**（逻辑测）：海王星首达，预告 6 s 完整，返航、接住、结算正常。
- **12-04 [美术] A8 星系精修**：
  - 远星更暗、更偏蓝紫，外面罩一层淡雾，锁定牌没被冲淡；
  - 3 条柔光星尘带斜穿天空；
  - 远处轨道虚线变淡，月球除外；
  - 星球第一次出现时先亮成星芒再淡入，带光环和解锁音；
  - 转场加星点拉丝，进星时视野收一下、出冲击环。
  - 已同步并重建星球。拉丝和进星冲击还没在实飞里看。
- **12-04 [美术] A4 星鲲巡游白模**：KunShow 新模块。
  - 异兆变色 → 远处黑影横掠 → 漩涡裂空 → 巨鲲冲出、掠过三颗星和家园天顶 → 扎进虫洞方向的漩涡 → 复明。
  - 已进 Studio，Edit 里逐段看过、复原干净，等总控过目。
- **12-04 [美术] A4 星鲲巡游成品**（不上传版）：鲸身压暗、出口漩涡离开虫洞、漩涡加光雨、地面青光、星球光壳、抢到光点飞向火箭；天空盒切换做成默认关闭的开关。待逻辑接线跑 Play。
- **12-04 [美术] A4 逻辑接线完成**：全服和 personal 版在 Play 里都跑过，天空复原 0 差异，无报错；绝对帧率和实飞抢光球的光点还待看。
- **12-04 [美术] M2 美术收口**：总控确认美术制作项全部交付，L7 全量测试期间 Studio 归逻辑。新文档 `docs/M2_待上传清单.md`（F7 的 4 项上传 + 3 个以后可换的音效，写了规格、占位和接法）；HANDOFF_STUDIO 第 29 节、3D制作计划第六节收口。只改本地文档，没动 Studio。
- **12-04 [美术] L7 T4**：`_PaidBrackets` 台前加 14 格观景地坪（不和甲板 Z-fighting），B10 同步；KunShow 头注释改为「成品」。Studio 未保存。
- **12-04 [美术] L7 T4 返修**：付费支架台前地坪改成和甲板接缝对接、同高、不重叠（上一版压进甲板，违反规范 1.1）；B10 同步。等逻辑 Play 走一遍。
- **12-04 [美术] P0 ↔ 付费支架空隙补平**：B10 用连接板 Link（x 154–157.5，接缝对接、同高）代替原步道和栏杆，射线检查 0 漏洞。

## 12-05 · M2 会话记录

- **12-05 升级牌买不起（用户定，逻辑转告）**：Roll Upgrades 页保留不删；金币不够时点幸运 / 点位 / CATCHER 按钮，飘「NEED x MORE COINS」并弹出对应升级页提示买金币；两页简化（更小，突出图标和购买按钮），逻辑方案待用户确认。完成后由 Codex 提交推送各分支并处理 PR。
- **12-05 Codex 提交推送**：docs/m2-design → c7a65d7（PR #7）、feat/m2-art → 7abdd21（PR #8）、feat/m2-logic → 04f5141（PR #6）；共享文档 SESSION_NOTES / HANDOFF_STUDIO 已在两个功能分支合并对齐，三分支互相及与 main 均可干净合并，Rojo 离线构建通过，无 CI / 评论。PR 目标分支不是 main（#7 → feat/loop1-fever-ui，#6 / #8 → docs/m2-design），需用户在 GitHub 改 base。
- **12-05 Roll 揭晓改版（用户定）**：取消按钮飞向部件台的光球；每台持续 1–2 s 随机切换半透明部件形状后停在结果上；参考《Mine a Planet》但不要黑色剪影。美术出方案给用户确认。
- **12-05 Roll 随机滚动方案（总控批准，用户授权）**：去光球；20 个全息形状共用、每台同时只显示一个，约 1.05 s 越转越慢、按稀有度错开停，史诗 +0.3 s、传说 +0.45 s 慢闪；基础 / 高级去光柱；可购买时刻 1.8–2.3 s（show.settleAt）；后排台一起转；青色 → 稀有度色，注意 ForceField 遮挡问题。
- 12-05：Roll 随机滚动美术部分完成并同步（Neon 半透明 0.55，形状库 Parent = nil 缓存、场景 0 残留；16 台约 2.2 s、1 台约 1.5 s；落定瞬间全息与真部件位置差 ≤ 0.0002），等逻辑接 settleAt 并 Play 验证。
- **12-05 [美术] Roll 揭晓改成随机滚动**：去掉光球，每座台轮换青色 / 稀有度色的 Neon 全息部件，越转越慢，按稀有度从低到高逐台停下，然后接原有的稀有度揭晓。后排一起转，基础 / 高级不升光柱，新增 `show.settleAt` 供逻辑开放购买。已同步 Studio，Edit 逐帧比对落定瞬间全息和真部件对齐（位置差 ≤ 0.0002）。待逻辑接线、在 Play 里验证。Studio 未保存。
- **12-05 [逻辑] Roll 全息随机揭晓接线**：WorkshopView 到 `settleAt` 就开放购买，光柱后台淡完再 cleanup；新一次 Roll 先收掉上一轮。HomeSession 的 rollReady 改成 1.4 s。Play 里 4 台、12 台、买完再 Roll 都通过（落定约 2.2 s，无残留）；史诗 / 传说用假结果跑过（4 台 3.3 s、12 台 6.1 s 落定）。Studio 未保存，未提交。
- **12-05 [美术] Roll 揭晓逻辑接线 + Play 通过**；PartPad.setState 改成幂等（同状态不重建，只有价格变了就只换卡），已同步 Studio。待总控 / 用户人眼验收。
- **12-05 [逻辑] PartPad 幂等回归**：Play 通过。Roll、改金币、升级幸运都不重建台子，买件只重建那一台，买完再 Roll 无残留，8 台约 2.0 s 能买。删掉 WorkshopView 里残留的 keepPads 注释。Studio 未保存，未提交。
- **12-05 [美术] PartPad 幂等版逻辑回归通过**（Play）：Roll 后改金币、升级，台子的 Display 都不重建；买件只重建买的那一台；再 Roll 无残留；控制台干净。WorkshopView 落定时已改回普通 offers()。
- **12-05 [美术] CHANCES 牌锁定档位**：未开放的档不再显示 0.0%，改成锁图标 +「REACH MARS / JUPITER / SATURN / ???」，色点和档名变暗。`OddsBoard.set` 加 locks 参数，兼容旧调用，已同步 Studio、在 Edit 里预览过。待逻辑接线、在 Play 里验证。
- **12-05 [美术] 锁定追加**：CHANCES 牌高档全锁时 LUCK 行变灰；ROLL UPGRADES 的 LUCK 按钮没到火星时变灰色「REACH MARS」。已同步 Studio，等逻辑在 Play 看 maxDest 1 / 2。CHANCES 锁定档位本身逻辑已 Play 通过。
- **12-05 [逻辑] CHANCES 牌锁定档位 + 月球阶段锁幸运升级**：70 / 30 是设计（只到月球）。未开放的档位改成锁 +「REACH 星名」（按发现规则，未发现写 ???）；没到火星时幸运升级被服务器拒绝，升级牌和升级页显示 REACH MARS。Play 实飞月球到土星四种进度都对。邻居牌本来没有牌面（lite 删 SurfaceGui），不接。美术补了 RollBoard 锁态和 LUCK 行变灰，Play 复验 maxDest 1 / 2 和 Roll Upgrades 页都对。Studio 未保存，未提交。
- **12-05 CHANCES 牌 70/30 排查**：不是 bug，用户测试存档只到过月球（MaxDest 1，TIER_GATE[1] = 70/30），LUCK 2.5x 来自 TEST 面板。修显示：未开放档位显示锁 +「REACH 星球 / ???」；月球阶段升幸运无效 → LUCK 升级按钮到火星前锁住（总控定，用户授权直接修）。
- 12-05：CHANCES 牌锁定档位 + 月球阶段锁幸运，逻辑 Play 复验 maxDest 1–4 通过，美术 OddsBoard / RollBoard 外观已同步，总控验收。Codex 额度用完（12-05 00:49 重置），已约 00:57 自动重试提交推送。

- 12-08 总控：星图方案整理为 v0.2（docs/D1_星图方案.md），原画 6 张导出到 art/concept/star_map/（主图 v1、面板整体、下半部分图标化、悬停说明、入口卡片图标与状态、入口卡片大标题版）。待用户定首达奖励和最近飞行条数后再进 Studio。

- 12-08 总控：星图方案 v0.3 规则定稿（用户定：不发首达奖励、最近 10 条、首航前不显示 / 引导后常驻、坠毁 LAST 卡、没组装火箭用上一个 Δv、全部到过指向下一个星系、老存档 null 显示「—」、统一 Orbits.visible；总控定：新纪录定义、美术交付建议、验收要点）。只剩美术交付方式待用户点头。

- **12-10 团队角色与权限（制作人定）**：新文档 `docs/D1_团队角色与权限.md`。用户 = 制作人，负责决策和验收；总控兼主策，验收权和决策权只在制作人明确移交时生效；逻辑、美术没有验收权和决策权。CLAUDE.md 第 1 节、HANDOFF_12-09 同步。

- **12-11 制作人移交验收（[总控代决] 授权记录）**：制作人原话「我要去休息，等 usage reset 后继续安排后续任务。你来验收审核」。范围：制作人离开期间，总控代为**验收、审核**逻辑和美术交付的成品，并按已确认的方案继续派活、排 Studio。不包括：玩法 / 数值 / 外观方向 / UI 布局等新决定（攒成「待制作人决定」清单）、保存 Studio、提交推送合并、上传素材、删除验收台和文件。制作人回来发话即结束，回来后先交代验收清单。
  - 12-11 当日制作人已亲自定 / 验收：7 项建议（闪光买价 ×1.5 / ×5 等，见星球套装方案 5.1）、BUILD / 出售页临时标签、合成台 A 版熔合炉、U-G2 / G3 / G4 正式版式、星球套装 B 阶段、U-G1 品级色与 SetUI 预览。
  - 12-11 总控审核逻辑 C 阶段计划（4 件套装效果）：批准。火星只翻倍掠过门（按方案原文）；星鲲号不进 C；叠加方式做成开关 `E.SET_STACK`，默认按模拟「套装另乘一层」，**待制作人定**。
  - **待制作人决定（攒到制作人回来）**：① 套装 / 闪光加成与机器人、图鉴加成相加还是相乘（`E.SET_STACK`）；② 合成费；③ 星鲲号能不能卖、鲲鳞价和 E 阶段整体；④ 星球套装方案第 5 节其余草案数值（4 件效果、掉率、闪光加成）。
  - 12-11 美术交 M-G5 部件台套装件摆位白模 `_SkinPadReview`（_M23Review 北边）：A 卫星小台 / C 同台并排（美术倾向 C）。属于首次定的外观布局，**不在代验收范围，待制作人选**；期间逻辑继续用 `_TempSkinOffer`。
  - 12-11 制作人回来发话（概率调整「按建议改」），**代验收移交结束**。移交期间总控只审核了逻辑 C 阶段计划，没有代验收任何成品。C 阶段成品（4 件套装效果）总控预检建议通过，交制作人验收。
  - 12-11 合并注意：`SoundBank.lua` 以 m2-art 分支（含 12-08 狂热音效 feverBoom / whoosh / feverLevel）为底，美术 12-11 只加了 superShiny；`FeverFX.lua` 以 Studio 版（m2-art 那版，35 KB，含 BEST COMBO）为底，逻辑 12-11 只改了提示行。`tools/economy/m2_economy.py` 以逻辑分支为准。
- **12-11 制作人定：手机只支持横屏**（原话「移动端 手机测试都用横屏测试，不要支持竖屏」）。游戏锁 `StarterGui.ScreenOrientation = LandscapeSensor`（逻辑）；UI 只按横屏设计和检查（美术）；U-G2 / G3 / G4 版式里的竖屏说明作废。
- **12-11 制作人定：熔合炉放在组装舱北侧**（原话「熔合炉放在组装台北侧」），不放回收站旁。
- 12-11 制作人去休息（原话「等 usage reset 后继续工作。我先休息了。」）。**这次没有移交验收**：已确认的活继续做，验收和决定都等制作人回来。
  - 待制作人验收：星球套装 C 阶段（4 件效果，总控预检建议通过）；Roll 新概率 + RollReveal 接线（逻辑同步中）；熔合炉新位置白模（美术待排 Studio）。
  - 待制作人决定：部件台套装件摆位 A / C（`_SkinPadReview`）；邻居是否看到闪光 / 套装件揭晓（总控建议做，排在 D 阶段后）；`E.SET_STACK` 相加还是相乘；合成费；星鲲号 E 阶段。
  - 12-11 逻辑同步新概率 + RollReveal onExtra（待验收，总控预检建议通过；掉率 520 万台：闪光 0.503%、超级 0.049%）。追加**待制作人决定**：超级闪光全服通知现在 Roll 一开始就弹，比揭晓早（剧透），总控建议延到 settleAt 再发。已知问题：面板开着时改分辨率不重排（锁横屏后影响小，暂不修）。横屏锁定 LandscapeSensor 待逻辑下次进 Studio 做。
- **12-11 制作人移交验收**（原话「我休息你可以验收，最后验收后的内容等我回来给我总结」）：取代上一条「这次没有移交验收」。范围只有验收已做完的成品；决定项（A / C、SET_STACK、合成费、邻居揭晓、全服通知时机、星鲲号）、保存、提交、删验收台都不在内，仍等制作人。
  - **代验收（总控）通过：星球套装 C 阶段（4 件效果）**。依据逻辑的 625 组合对比、5 效果手算、mul/add 差值、B 阶段重跑、每套 Play 一趟（含 2+2 取远者）；总控在 Studio 抽查 `Rules` 里 `E.SET_STACK` 分支和 `Economy.SET_STACK = "mul"`。BUILD 页让出一行的临时布局一并通过（等 U-G 版式替换）。
  - **代验收（总控）通过：Roll 新概率 + 闪光掉率 + RollReveal onExtra 接线**。依据逻辑的 520 万台掉率（闪光 0.503%、超级 0.049%）、1,000 次 Roll 对比（只有土星起档位变，保底 312 次全成立）、Play 时序（小牌落定后 0.15 s，开放购买 2.12 s）；总控在 Studio 克隆模块抽查：`Workshop.odds(1, 火星)` = 58 / 32 / 10 / 0 / 0，`odds(1, 海王星)` = 49.7 / 32 / 13 / 4.5 / 0.8，`SHINY.drop` = 0.005 / 0.0005，WorkshopView 第 934 行接了 onExtra。
  - **没验收（没做完）**：熔合炉挪到组装舱北侧（Studio 里还在旧位置 (−26, 0, 155)，只有 Home_0）；OddsBoard 初始牌面（Studio 脚本已是新值，06 未重跑）；横屏锁定（Studio 里 `ScreenOrientation` 还是 Sensor）。两个会话 12-11 都碰到 5 小时额度上限，恢复后接着做。
  - **代验收（总控）通过：Roll 区概率牌初始值**（OddsBoard 同步 + B06 重跑，家园 0 的牌子显示 49.7 / 32 / 13 / 4.5 / 0.8；家园 1–5 是邻居简化版，按设计不带文字）；**熔合炉白模新位置**（组装舱北侧，家园本地 (33.8, 0, 12.6)，6 个家园各一台，和组装舱间 4 格走道，9 点射线无悬空、0 重叠）。总控在 Studio 抽查：Home_0 `_FuseWhite` 轴心 (33.8, 0, 134.6)，`ShopKind = "fuse"`，旧位置 (−26, 0, 155) 已无模型，交互锚点 `Base.ShopPrompt`（Attachment，和 3 家店同一做法）。
  - 遗留：熔合炉交互点离 BUILD ROCKET 转台 20.2 格（转台 Prompt 距离 22），D 阶段接 E 时熔合炉 Prompt 设 8–10 格。美术中途重启过 Studio（新 id 21b71457…），逻辑进 Studio 时逐字节复核已同步的文件。
  - 12-12 总控审过逻辑 D 阶段方案（合成 + 27 卡火箭图鉴 + 追套胶囊，共享笔记 logic_sets_D_plan.md），可以动工。追加要求：熔合炉 Prompt 距离 8–10；FUSED 的 EQUIP 先按「只放行刚合成那件」做，要好拆；合成费先写 {1, 5} × 买价，经济脚本两种方案都跑。横屏小手机竖屏判断改为宽 < 高。
  - **待制作人决定（D 阶段新增）**：合成费 {1, 5} × 买价（逻辑推荐，金币出口）或 {0.5, 3.5}（买价差）；火箭图鉴卡点亮后永久（推荐）；改版后已领节点不收回（推荐）；FUSED 小窗 EQUIP 做法 a / b / c（推荐 a）；追套胶囊集齐 4/4 后只提示、不自动换套（推荐）。
  - 12-12 总控审过美术 A-G7b 熔合炉成品方案（`rocket-sets-art/art/concept/rocket_sets/A-G7b_熔合炉_成品方案.png`），可以动工：玻璃舱 0.35 淡紫白、舱内粉光柱、弧形导管、金件显示能合出的那件、1.2 s 四帧合成演出；新模块 FuseFX、FuseStation.client 归美术；setProduct / play 由逻辑调。零件 141 → 约 200，点光源只有自家一个。
  - **待制作人决定（新增）**：合成出超级闪光是否也发全服公告（总控推荐发，复用 10 秒节流）。
  - **代验收（总控）通过：手机横屏锁定**。`StarterGui.ScreenOrientation` 从 Sensor 改为 LandscapeSensor；WorkshopView / IndexView 的竖屏判断改为宽 < 高（横屏矮屏 compact 按高度保留）。横屏实测 iPhone 7（0.79）、A06（0.69）、iPhone 17 Pro（0.81）的 BUILD / SELL 页都放得下。重启后 10 个脚本逐字节复核一致。总控在 Studio 抽查了属性值和两处判断。
  - 遗留：A06 的 ROBOTS 页没测到（模拟器点击不生效），D4 时补测。**请制作人看一眼**：A06 横屏下 BUILD 页的套装行字偏小，读得出，要不要放大。
  - **代验收（总控）通过：熔合炉成品（A-G7b）+ FuseFX / FuseStation.client**。6 个家园都是 `Home_k.FuseStation`（每台 173 件，点光源只在家园 0），旧 `_FuseWhite` 已删，`ShopKind = "fuse"` 都在，`_ShowFX` 无残留。美术 Edit 实测 play / 打断 / setProduct / 超级闪光全屏 / 演完还原都通过；白天近景查过曝后改成 Ø0.6 细光柱、玻璃近白 0.6，金件能读出金色。总控从家园中心方向截了一张近景复看：FUSE 招牌、粉光柱、金件、投料座读得清，和组装舱不挤。合成演出在真实流程里的表现，等逻辑 D2 接上 FuseFX.play 后一起看。
  - 12-12 逻辑 D1 规则本地写完（合成 fuse / equipFused 一次性 / 27 卡点亮 / 胶囊 NEW，开关 E.FUSE_EQUIP、E.FUSE_NOTICE）。合成费模拟（`tools/economy/m2_fuse_report.md`，逻辑分支）：{1, 5}×P 和 {0.5, 3.5}×P 差别很小，60 分钟中度合成玩家合闪光约 4 次、超级闪光 0 次，合成费只占金币出口约 0.1%。**结论：合成费起不到金币出口作用，按手感定**；超级闪光主要靠 Roll 直接掉。
- **12-12 制作人定**（休息前）：① 5 小时额度到 92% 就暂停所有会话，重置后再开始；② 休息期间继续由总控代验收，回来后输出任务总结报告；③ 新设计任务：星体之间飞行（尤其月球之后到火星）缺互动，参考同类游戏出设计方案（只出方案，交制作人定）。
  - 发话时 5 小时额度已经 95%（重置 12-13 03:40 PST），总控已通知逻辑收尾暂停、美术待命，并定了 03:47 的一次性定时任务来恢复（逻辑接着做 D 阶段，总控开始写飞行互动方案）。
- 12-13 额度重置后恢复：逻辑继续 D 阶段（先同步 WorkshopView:337 修正，再报 D1 / D2），美术等排期同步 IndexRocket。
- 12-13 总控写完 **`docs/D1_星间飞行互动_设计方案.md` v0.1 草案**（只出方案，待制作人定）：现在火星航线约 8 秒、海王星航线约 14 秒没有操作；推荐 A 引力弹弓（掠过门改成按住、松手，PERFECT 后 WARP，转场 −25%）、B 小行星带（火星到木星起，点或划敲碎，掉矿石，服务器判定，有上限）、C 漂流补给舱（约每 6 趟一次，点 3 下开，奖励池），D 返航顺风带可选；按星球逐颗解锁；互动合计约占一趟收入的 15% 以内。待制作人定的 5 条见文档第 9 节。
  - **代验收（总控）通过：星球套装 D1 合成规则 + D2 合成页**。逻辑 Studio 单测 46 项，300 条 Roll / 买 / 卖序列和 D 之前一致。Play：熔合炉 Prompt 距离 9，只弹 FUSE；扣费 1,500 后那行移走；FuseFX.play / setProduct 接上；EQUIP 一次性；合出超级闪光发全服公告；A06 横屏不越界。总控在 Studio 克隆抽查 Economy（mergeFee {1, 5}、FUSE_EQUIP / FUSE_NOTICE 开、INDEX_TOTAL.rocket 27）。合成费、EQUIP、合成公告仍是「待制作人定」，代码都有开关。
  - **代验收（总控）通过：IndexRocket 支持 eq 表（套装外观 + 闪光，卡里静止）**。Studio 旧版 7228 → 新版 8941，和本地逐字节一致；字符串旧调用照旧，缺部位返回 nil，预览和克隆都清了。逻辑开始 D3 / D4。
  - 12-13 星间飞行互动方案改到 v0.2（按美术可行性意见）：海王星航线实际空白约 34 s（含 4 段跳段）；美术估时 5.5–6.5 天；新增待定 6（弹弓真改服务器时刻）、7（小行星段不吃缩短）；补给舱复用星鲲表现（方向更正）。
  - **代验收（总控）通过：D3 火箭图鉴**（U-G3：9 列 × 3 行 + 星鲲限定行，SetUI 构件 + IndexRocket eq 整箭，详情 4 部位，计数 3/27 正确；A06 横屏不越界，第三行和限定行要滚动；模拟器里图鉴开和关帧率一样，真机未测）。遗留：A06 横屏下 HUD 的 STAR MAP 卡片和金币栏红点透到图鉴面板上（老问题，逻辑 D4 后顺手修）。**请制作人看**：星鲲限定行的占位文案「Event only / Not counted」「Coming with the Star Kun event」。
  - **代验收（总控）通过：D4 追套胶囊**（SetUI.chip，到火星后在 Roll 区出现，4 种状态都实测；CHOOSE A SET 弹窗用 IndexRocket 整箭、锁卡、NONE；A06 横屏不越界；A06 ROBOTS 页补测通过）。TEST 面板改为 REACH MAR / JUP / SAT / URA / NEP（testDest，总控抽查：HomeSession 的 testing 判断只在 Studio 放行）。**星球套装 D 阶段（D1–D4）全部代验收通过。**
  - 遗留：弹窗套装卡上 CHASING 和 0/4 两个小胶囊不显示文字（SetUI，转美术修）；图鉴面板上透出 HUD 红点（逻辑修）。
  - **代验收（总控）通过：图鉴 / 星图面板盖住 HUD 红点的修复**（两个面板各进独立 ScreenGui，DisplayOrder 比 HUD 高 1，尺寸不变；看过 A06 截图）。美术 SetUI pill 文字层级修复已同步（42811），待逻辑在 A06 Play 截图后再代验收。新发现：A06 横屏 STAR MAP 卡盖住 INDEX 磁贴、点不到，交逻辑修（矮屏把卡右移，桌面不变）。
  - 12-13 Studio 撞车一次（美术修 SetUI 时逻辑也在 Play），原因是总控两条排期消息先后错开；两边文件没有互相覆盖。以后排期：先确认上一个会话报了收工，再交下一个。
  - **代验收（总控）通过：SetUI pill 文字层级修复**（美术，42811；逻辑 A06 截图：CHASING 和 0/4 都清楚）。A06 上这两个小字约 10 px，看得清但小，放不放大留给制作人看。STAR MAP 卡盖 INDEX 的修复还没做（截图里仍能看到压住），逻辑接着做。
  - **代验收（总控）通过：A06 矮屏 STAR MAP 卡右移**（HUD 高 < 520 时 x 14 → 98，桌面不变；看过截图，INDEX 磁贴可点）。
  - **建议后续做「手机横屏 HUD 统一整理」**（总控发现，待制作人定是否排期）：A06 上顶部提示条和 STAR MAP 卡右上角重叠；左侧磁贴列 ROBOTS 那格落在系统触屏摇杆区；pill、套装行字偏小。已问逻辑「UPDATED · TRY AGAIN」提示的触发条件。
  - 「UPDATED · TRY AGAIN」是逻辑测试脚本故意发旧版本号造成的，不是 bug；正常玩家只在服务器刚改完数据（落地结算、Robux 发货）的极窄时间窗里可能碰到，再点一次就成功。逻辑、美术 D 阶段收尾后都待命。
- **12-13 制作人定：套装件在 Roll 台上和其他部件一样出现**。一台只出一件，掉出套装件时顶替这台的部件，揭晓和部件相同；不会一台同时出 2 件，也不加小台子。`_SkinPadReview` 的 A / C 两版都不用（等制作人说删再删）。套装方案 1.2、5.1 第 9 条已改（第 5 条「同台晚 0.15 s 弹出」作废）。待派：逻辑改 Workshop 掉落（skinOffers 从「额外掉落」改为「顶替部件」）并补跑经济模拟；美术改 RollReveal 揭晓并去掉 0.15 s 弹出。
- **12-13 制作人定 4 条**（套装方案 5.1 第 10 条）：合成费 {1, 5}（现值不变）；`FUSE_EQUIP`、`FUSE_NOTICE` 按推荐打开（现值不变）；`E.SET_STACK` 改为 **"add"**（套装 / 闪光加成和其他金币加成相加，原为相乘）；Roll 超级闪光全服公告改到揭晓落定后（settleAt）再发。待派逻辑：改 SET_STACK、公告时机，补跑模拟看相加后的收益差。
- **12-13 制作人定其余待定项**（套装方案 5.1 第 11 条）：邻居看到闪光 / 套装件揭晓——现在排；图鉴三条按推荐；星鲲限定行占位文案通过；E 阶段和星间飞行互动方案晚点定；排一次手机横屏 HUD 统一整理（先版式后 Studio）。
- **12-13 逻辑收工（7 项），制作人在场，待制作人验收**：一台一件（套装台部件档位记 0、礼物台永远是部件、旧存档额外掉落加载时丢掉、套装台不算保底）；经济模拟（追套时 4.4% 的台不出部件，海王星首达晚约 6 s；"add" 让 60 分钟收入少 0.8%）；超级闪光公告按 `Workshop.revealSettle` 等落定后再发；SET_STACK = "add"；图鉴三条代码本来就是这样；邻居 HarborView 放整场 Roll（含后排），Activity 新增 offerShiny / skinOffers；HUD 清单 `hud_landscape_inventory.md`（A06 上 PARTS / SHOP 完全出屏，NEIGHBORS 和金币栏重叠）。总控核对：Studio 5 个脚本字节和本地一致（+1 末尾换行），SET_STACK 是 "add"，revealSettle 在，`_ShowFX` 干净、没有遗留克隆。Studio 已交美术：RollReveal 一台一件、邻居版、HUD 版式 v0.2。
- **12-13 Studio 排期教训（第二次）**：总控发给某个会话的 Studio 指令在队列里排着，等它执行时 Studio 已经交给了另一个会话，结果又出现两边先后进 Studio（美术在逻辑 Play 时改了 RollReveal；逻辑在交给美术后又跑了一次复测）。两次都没有覆盖对方的文件。新规矩：一个会话报了收工，总控之前排在它队列里的 Studio 指令全部作废；要再进 Studio，先找总控确认 Studio 在不在自己手上。
- **12-13 美术收工：PartPad.SKIN**（套装台直接显示套装件和闪光，sold 照旧）。Play 测了自家未买 / 已买、邻居未买 / 已买四种，都通过；超级闪光邻居小气泡正常。总控核对：PartPad 41723、RollReveal 47716（比本地多 1 是末尾换行），`P.SKIN = true`、`ONE_PER_PAD = true`，_ShowFX 空，没有遗留克隆，相机 Fixed，屏幕方向 LandscapeSensor。截图要等重启 Studio（3D 视图全白）。这一批（一台一件 + 邻居揭晓 + 4 项数值）全部做完，待制作人验收。
- **12-13 制作人说「保存并重启」**：Studio 已经重启过（新 studio_id 2e2dbe9a-f7e1-482e-99a5-dd49dd6304af）。总控核对：PartPad、RollReveal、Workshop、Economy、WorkshopView、HarborView 的字节都和重启前一样，SET_STACK = add，6 台熔合炉都在，屏幕方向 LandscapeSensor。save_place 返回 NotNeeded（Team Create 已经没有未保存的改动）。重启后 MCP 截图还是全白，相机已复位。
- **12-13 制作人意见（HUD 版式 v0.2，未通过）**：「手机 HUD 的布局需要参考 PC 版本，index robots parts shop 的位置需要和 PC 版本布局差不多。」已转美术出 v0.3：4 个入口磁贴回到 PC 的左侧排法，等比缩小、收紧间距；版式图加 PC 现状对照；A06 上和摇杆区的重叠要标出点数，交制作人判断。
- **12-13 制作人定 HUD 版式 v0.3**：「chasing 按钮需要居中，按照推荐 A 方案修改」。即：采用 A（4 个磁贴左侧竖排、从顶上开始，星图卡紧凑版放在磁贴右边），接受 PARTS、SHOP 压到摇杆区；追套胶囊（CHASING）改成水平居中（原来是屏宽 58%）；v0.2 的其他改动保留。排期：逻辑先进 Studio（磁贴、星图卡、提示条、金币、NEIGHBORS、胶囊层），美术后进（SetUI.chip 固定像素版），美术同时出定稿版式。
- **12-13 逻辑收工：手机横屏 HUD（v0.3 A，胶囊居中）**。三台手机加 PC 都实测过，不出屏、不重叠；PC 只改了 NEIGHBORS 和 Buff。胶囊和摇杆区左右重叠：A06 50 px、iPhone 7 53、17 Pro 45。BACK 改成 200×40 并挪到左上角（6–206 / 14–54），因为原位置放大后会盖住 HOLD TO LAUNCH、还会出屏。这条是逻辑自己定的，**待制作人确认**。没测到的：点火阶段 BACK 的实际画面、提示条折两行、大横幅。总控核对 Studio：5 个脚本和本地字节一致。逻辑报完收工就碰到了 5 小时额度上限，额度已重置。Studio 已交美术做 SetUI.chip 固定像素版和补截图（studio_id 1109b2af-e335-40ef-af80-76c0a450001f）。
- **12-13 制作人确认**：飞行中 BACK（200×40）挪到左上角 6–206 / 14–54，「可以」。另外记两件事：逻辑报完收工后又加了一行，把 PC 上 Buff 栏的高度设为 48，还没重新测量，等美术用完 Studio 后补测；金币「+」34×34、NEIGHBORS 高 32，都低于 38 的可点底线，NEIGHBORS 的尺寸是版式定的，「+」在美术的 UIStyle 里。
- **12-13 手机横屏 HUD 全部做完（待制作人验收）**：逻辑做了版式 v0.3 A（BACK 放左上角，制作人已确认），PC 补量通过；美术做了 SetUI.chip 固定像素版（CHIP_FIXED）和 UIStyle 的金币「+」（矮屏 40×40，PC 不变）。三台手机加 PC 都实测过，没有脚本报错。还剩的：胶囊压摇杆区约 49 px，PARTS / SHOP 压摇杆区（版式已接受）；NEIGHBORS 高 32（版式定的）；BACK 在点火阶段的实际画面、提示条折两行、大横幅都还没看到。截图在 rocket-sets-art `art/concept/rocket_sets/studio_shots_1213/`。Studio 收回总控，两边待命，没保存，没提交。
- **12-13 制作人定星间飞行互动**：A 弹弓、B 小行星带、C 补给舱都做（D 等实测）。时长问题按总控建议（设计方案第 10 节）：不整体拉长，只拉长放小行星带的段（约 6–8 s）；弹弓 PERFECT −35%、GOOD −10%、MISS 不变，真改服务器航段时刻。第 9 节第 2–7 条全部按推荐（总控对「按建议做」的理解）。先做 A + C，再做 B。派活：逻辑跑模拟；美术出 A、C 的分镜和版式（不进 Studio）。
- **12-13 逻辑交星间飞行经济模拟**（逻辑工作区 `tools/economy/interstellar_report.md` / `interstellar_sim.py`）。结论：
  - 基础金币要下调 7%，不是 5%：互动实际只多赚 7–9%；
  - 按方案原文「火星之后每段 ≥ 6 s」，海王星单趟会到 51.7 s，60 分钟收入 −15%；
  - 推荐按趟分配小行星（木星 8、土星 10、天王星 12、海王星 13），所有航线 ≤ 40 s，收入 +0.6%，海王星首达不变；
  - B 上线后，弹弓只能缩「月 → 火」一段，主要靠手感取胜；
  - 木星套装 +50% 影响很小，但无害。
  待制作人定三项：下调 7% 还是 5%、B 按趟分配还是解法 1 / 2、木星套装 +50% 保不保留。总控推荐 7%、按趟分配、保留。
- **12-13 制作人定**：星间飞行按推荐做（分镜 A-T1 v0.2、C-T1 v0.1 通过；小行星按趟分配；木星套装 +50% 保留；4 条判定细节按美术建议）。**优先做 A 弹弓，补给舱 C 不着急**；基础金币下调 7%。设计方案第 11 节已写。派活：逻辑先在本地写弹弓逻辑（判定、服务器航段时刻、给美术传段长和有无小行星），并算只上 A 时 −7% 的收入影响；美术先进 Studio 做弹弓白模。
- **12-13 制作人补充**：基础金币下调 7% 现在就生效（原话「不用逻辑算，现在就下调7%」），不跟弹弓开关挂钩。已转逻辑。
- **12-13 进度**：逻辑在本地写完 A 弹弓（开关 SLING_ON 默认关，单测 studio/tests/Sling.lua 还没跑），每圈基础金币 −7%（月球 93、海王星 2976）也已在本地改好，都还没同步 Studio。副作用：首航门没打好时收入 193，不够买 200 的月球蛋，待制作人定「月球保持 100」或「月球蛋改 190」。美术的弹弓白模验收台 `OrbitWorld._SlingshotReview` 在 (-82.5, 0, 280.75)，PC 三档实测正常，**待制作人审**，手机实机还没试。5 小时额度到 84%，两边暂停；03:53 PST 定时恢复，恢复后先让逻辑同步 Studio。
- **12-13 制作人定**：（1）月球基础保持 100，只降火星起（186 / 372 / 744 / 1,488 / 2,976），经济数值表和设计方案已改；逻辑要把 Economy 里月球改回 100，Kun 单测里月球光球改回 150。（2）弹弓白模 `_SlingshotReview` 测试通过。优化项：键盘按空格 HOLD 时不要触发角色跳跃，验收台由美术改，真实飞行由逻辑在 FirstFlight 里处理。额度重置后一起派。
- **12-14 制作人验收**（原话：「以下三批事情，都只优化设计和改数值，暂时不安排投入制作」）：
  - 第二批（4 项数值）、第三批（手机横屏 HUD）**通过**；
  - 第一批（一台一件 + 邻居揭晓）**通过，带改动**：买下后台子空置，不显示 SOLD；邻居 3 个开关都开；揭晓特效只给传说、神话、限定、闪光、超级闪光，按品级分强弱、降亮度；选套装后要看得出台上有没有套装件；同部位显示大小统一。
  - 设计写进星球套装方案 5.2，主设计方案加了一句指向它。**暂不派制作。**
- **12-14 制作人补充**：邻居 3 个开关「如果都开，影响性能，就需要选择性关闭」。已写进套装方案 5.2 第 2 条：默认都开；同一时刻最多 2 个邻居家园在播，低画质只播第 1 排、不放神话光柱；制作时按最坏情况在 A06 上实测，标准是帧率 ≥ 30、单帧 ≤ 33 ms；超标先关后排，再关神话光柱，最后关小气泡。
- **12-14 制作人截图反馈（写进套装方案 5.2 第 6、7 条，暂不制作）**：
  - 部件台世界价格卡的超级闪光标识没按 U-G1 已确认的角标设计做，只加了「SUPER SHINY」文字前缀；改为和屏幕卡同一套变体角标（彩虹 SUPER / 金色 SHINY），属于偏离已确认设计。
  - 追套胶囊的 4 个槽位要和台上联动：台上出了还没拥有的件，对应槽位点亮、脉动，挂价格或 BUY 角标；点槽位只指引到那座台，购买仍走到台前按 E。
- **12-14 制作人要换账号**：交接文档 `docs/HANDOFF_12-14.md` 已写，内容包括 3 个会话、Studio 协作规则、当前状态、下一步、待决定事项、开场提示词；CLAUDE.md 顶部加了指向。旧总控 03:53 的定时任务已取消，由新总控手动恢复。
- **12-14 制作人定开工顺序**：① 弹弓收尾 ② 金币下调 7% 进游戏 ③ 套装方案 5.2 节 Roll 台优化 7 条；能并行就并行。
  - 派法：逻辑先拿 Studio（月球改回 100，同步弹弓和 −7%，单测，空格不跳跃，实飞），然后本地写 5.2 第 1、2、4、7 条的数据部分；
  - 美术同时在本地写 WARP 演出和验收台的空格修复，出 5.2 第 4、7 条版式（新 UI，要制作人确认），并本地写第 3、5、6 条；
  - 逻辑收工后 Studio 交美术。
- **12-14 制作人审 U-G5**：A 价格卡通过但不换套装色；B 台上标记去掉；C 胶囊三态通过，已拥有在同一套装下一直保持；D 点槽位不给指引（去掉箭头和台子闪）；不新加套装色。已写进套装方案 5.2，转逻辑和美术。
- 12-14 制作人补充确认：「MARS SET PIECE!」提示条 + 胶囊跳一下、槽位价格（PC 价格 / 矮屏「$」圆点）设计通过。
- **12-14 晚 换账号续做（第 7 次）**：旧账号额度用完，总控 / 逻辑 / 美术转到本账号原有会话（逻辑 d1-logic、美术 d1-art）续做；共享笔记沿用 local_ce62d6b5 目录。Studio 交逻辑：补 A06 横屏性能实测、看传说 / 神话光柱、加价格卡 NEW 字段（st.new）；收工后交美术同步 PartPad / SetUI / RollReveal（5.2 第 4、7 条 + noMythicBeam）并在 PC 视图验。
- **12-14 制作人定 / 移交总控定**：
  - 图鉴单测 tests/Index.lua 过期断言（18 → 27）：移交总控定 → 修掉，交逻辑。
  - 手机真机性能（A06 是否到 30 fps）：制作人上线前自己真机测，开发期不再用模拟器判性能。
  - 木星解锁：**演出先，横幅后**（JupiterReveal 播完再出 JUPITER UNLOCKED 横幅），和其他星球统一。
  - 机器人 REGULAR 页每行 5 个：移交总控定 → **保持现状**（「蛋列 + 4 张」已是每行 5 格、一行一种蛋；去蛋列会让同种蛋跨行，加第 5 格会空格并缩小卡片）。
  - 星图 RECENT 手机横屏条数：移交总控定 → PC 保持 10 条；矮屏（横屏手机）显示最近 5 条，行高和字号不压缩。
  - `_StarMapPreview`：制作人 12-14 说「删掉」；逻辑查 Studio 已不存在、无脚本引用（之前已被删），无需操作。机器人 REGULAR 页已还原（IndexView 31240 字节，三处一致）。
- **12-14 晚 回到本账号续做（第 8 次）**：本账号总控接回，逻辑 m2-logic、美术 m2-art 接着做，开工前先读各工作区 SESSION_NOTES 补上另一账号的进度。查过 Studio：Edit 模式、空闲；RollReveal 史诗 chargeAt 报错已修并已同步。
- **12-14 制作人定**：
  - **图鉴 INDEX 火箭页**选 U-G3b 的 **B 版**，改为三排分组：原厂 / 套装 / 活动主题（LIMITED，不算进度）。卡右边 3 个小宝石表示三种变体，卡里的整箭始终显示已收到的最好版本。交逻辑（IndexView）。
  - **追套胶囊提示加强**选 U-G5b 的 **B 版**：横幅主导，停 3 s 后飞进胶囊，槽位角标加大，A06 也显示缩写价格。交美术（SetUI）。
  - 总控按 U-G5「不新加套装色」的决定，让横幅改用现有配色；原「MARS SET PIECE!」提示条和横幅重复，待协调。
  - 12-14 制作人确认：U-G5b 横幅沿用现有配色（不用套装色）。
  - 12-14 制作人同意：横幅出现时不再发「MARS SET PIECE!」提示条；同时出新传说时传说提示照发（矮屏等横幅收起后再发）。交逻辑。
  - 12-14 制作人定：图鉴火箭页逻辑加的金色礼物按钮（矮屏也能领进度奖励）、点宝石弹该版本详情，都保留。
  - 12-14 制作人看 Studio 截图（4 个价格角标叠两层）后定：**胶囊上不显示部件金额**，PC 和矮屏都去掉；「台上有未拥有」只靠槽位亮起 + 虚线脉动；横幅里的价格保留。交美术。
  - 12-14 制作人定（推翻 U-G5「不在胶囊上直接买」）：**点胶囊上亮着的部件图标直接买进背包**，台上同步变空，校验同台前 E 买。逻辑做服务器购买 + 单测，美术做点击 / 成功 / 失败反馈。
  - 12-14 制作人定：胶囊直接买加**二次确认**：第一下弹「BUY 1,500」气泡，再点才买，3 s 没点或点别处取消。
  - 12-14 制作人：U-G5c（点胶囊直接买：悬停 / 确认气泡 / 成功飞 PARTS / 失败抖）版式**通过**。美术 SetUI 本地已写，逻辑收工后进 Studio。
  - 12-14 逻辑收工：图鉴三排 / 横幅去重 / buySlot 同步并 PC 验过，单测 9 项全过，修了 buySlot 字符串参数被丢的 bug。A06 图鉴缩到 0.27 太小 → 制作人选 **a：矮屏按宽度缩放、上下滚动**，交逻辑。
- **12-14 深夜 换账号（第 9 次）**：本账号额度用完。交接写在 `HANDOFF_12-14.md` 末尾「深夜补充」：美术 SetUI 点胶囊买同步到一半被中断，Studio 停在 Play；逻辑 IndexView 矮屏滚动只在本地。
- **12-15 制作人：继续制作、不再切换账号**（账号换成 Max，额度充足）。美术接着同步 SetUI 点胶囊买（先停 Play、核对 SetUI 字节），收工后逻辑同步 IndexView 矮屏滚动。
- 12-15 美术点胶囊买同步进 Studio，PC 全流程过（修了飞错方向）；逻辑 IndexView 矮屏滚动同步，A06 和 PC 验过。U-G5d 胶囊槽位放大出 A / B 两版待制作人选。
  - 12-15 制作人定：买成后 0.5 s 内忽略胶囊本体点击，交逻辑。
  - 12-15 制作人选 U-G5d **B**：胶囊加宽（PC 520 / A06 320），槽位放大，绿勾挪到外沿。美术改 SetUI，逻辑改 CHIP_SHORT 320×44；同步后美术在 A06 模拟看是否挡摇杆和跳跃键。
- 12-15 U-G5d B 进 Studio：逻辑 WorkshopView（0.5 s 忽略 + CHIP_SHORT 320×44，88431）；美术 SetUI 75561，PC 和 A06 模拟都验过，不挡摇杆和跳跃键，槽位点按区相邻不重叠。Studio 空闲，未保存、未提交。逻辑提：0.5 s 从松手算，可视情况加长到 1 s（待制作人看）。
- **12-15 制作人「保存并提交」**：Studio Team Create 第 472 版；四处 git 提交（没推送）。
