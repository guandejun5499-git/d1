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
