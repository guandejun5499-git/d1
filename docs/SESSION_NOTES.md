# Session Notes · Roblox Rocket-Launch Game (Project D1)

Sessions on 19–23 November 2026. This file collects everything discussed, in order, with the decisions that came out of each step. The full, current game design lives in `火箭发射游戏设计方案.md`.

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
- **12-01 实测反馈（设计会话）**：
  - **Roll 交互简化**：去掉 Roll 结果面板，按 E Roll 后直接在台上揭晓，走到部件旁按 E 购买，买不起不显示「还差 X」；幸运 / 点位升级改为 Roll 按钮旁升级牌上的按钮（写「升到多少 + 价格」），不再弹屏幕面板。
  - **Roll 概率按进度开放档位**：月球 70/30 → 火星 58/32/10 → 木星 52/32/12/4 → 土星起 48.8/32/13/5/1.2；开放精英前不计保底；取消 11-30 的前期诱惑设计。`m2_economy.py` 加 `TIER_GATE`，报告重跑（节奏基本不变，海王星 16:53、86%）。经济表 v3.2。
  - **新星球解锁过场**（F1，火星等四颗）提前，第一次组装出能飞到新星球的火箭时播放；**组装舱部件图标**按部位 × 档位出 20 张。
  - 以上已写进设计方案、M2 设计方案、经济表；等实测结束后交给逻辑会话（Roll 交互、升级牌按钮、`Workshop.odds` 加档位开放、解锁触发）和美术会话（F1、部件图标、升级牌按钮样式）。
- **12-03 星系拉开 v2（设计会话确认，用户授权「重算后告诉结果即可」）**：采用逻辑方案 C（航行段 d ÷ 400 不封顶、海王星一圈 9 s、不补偿金币）；远星到过木星后才显示。设计方案更新记录、经济表 v3.3 已写；代码由逻辑 / 美术改。
- **12-03 星系 v2.1（美术实现）**：7 个天体两两相隔 ≥ 25°，距家园 700 / 1,295 / 2,095 / 3,380 / 5,325 / 6,345 / 7,900；相邻段长度保持方案 C，HOPS 和经济不变。远星显示（客户端 FarSky）：MaxDest ≥ 3 或飞行中接近木星时 2.5 s 淡入。逻辑已加玩家属性 MaxDest。设计方案更新记录已改。**12-03 起方案和验收都由用户本人确认**，设计会话只记录规则。
- **12-03 星球逐颗发现（用户定，美术转告）**：只看得到月球 → 到过月球显示火星 → 到过火星显示其余全部并一直显示；首次抵达火星时公告「已解锁本星系所有星球」（一次）；未发现的星连同锁定牌、HUD 航线、图标一起隐藏。取代上一条「到木星才显示远星」。美术侧已在 Studio 生效（未保存），HUD / 图标 / 公告由逻辑做。设计方案更新记录已改。
- **12-03 [美术] 店名精简**：三个店招改成 SELL / SHOP / ROBOT EGGS，去掉蛋价和「4 PASSES」副标题。Studio 未保存。
- **12-03 [美术] 展示牌字放大**：三块牌删掉背后的 Frame 板，边框统一成牌面上的青色细线；Roll 牌去等级圆点、CHANCES 去进度条、Catcher 只写「+10 → +25」，牌面稍加大，字约放大 1.5–2 倍。Studio 未保存。
- **12-03 [美术] F8 出售 / F9 图鉴领取 / F11 幸运药水演出**（方案用户已通过）：三个客户端演出模块 SellShow / IndexShow / PotionFX（+ PotionAura 光环和左侧增益栏、FxReviewDemo 验收演示），接口写在 HANDOFF_STUDIO 同日条目，已告诉逻辑会话怎么接。Studio 未保存。
- **12-03 [美术] 验收区整理**：步道补齐、中文门头招牌和每台立牌、M8 落地、M7 星鲲用传送观景台；Play 实走 9 座台全部走通（4 座台还需逻辑删掉开局隐藏的代码）。详见 HANDOFF_STUDIO。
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
