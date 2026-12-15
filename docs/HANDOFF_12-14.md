# 换账号交接 · 12-14（第 6 次）

> 新账号先读这份，再按会话读各自文档。状态以本文为准，`HANDOFF_12-09.md`、`HANDOFF_SESSIONS.md` 只作历史参考。
> 回复用户一律用中文。规则见 `CLAUDE.md`：相机复位；只在用户说「保存」时保存；提交 / 推送只在用户要求时做；UI 先草图 → 版式 → 确认。身份和权限见 `docs/D1_团队角色与权限.md`。
> 12-11 至 12-13 制作人休息期间的总结见 `docs/总控_任务总结_12-11至12-13.md`；之后的决定见 `docs/SESSION_NOTES.md` 末尾 12-13、12-14 各条。

---

## 1. 新账号要建 3 个会话

| 会话 | 工作目录 | 分支 | 负责 |
|---|---|---|---|
| **总控（主策）** | `E:\Claude_Project\Project_D1` | `docs/m2-1208` | 设计方案、经济数值、派活、排 Studio、交付前预检；验收和决策归制作人，明确移交时才代行 |
| **逻辑** | `E:\Claude_Project\Project_D1\.claude\worktrees\competent-bardeen-c10ceb` | `feat/star-map` | Studio 脚本、服务器逻辑、存档、经济模拟、Play 测试 |
| **美术** | `E:\Claude_Project\Project_D1\.claude\worktrees\rocket-sets-art` | `feat/rocket-sets-art` | 原画、版式、UI 外观、演出模块；**模型和演出脚本在另一个 worktree** `rocket-sets-model`（`feat/rocket-sets-model`），同一个美术会话两边都改 |

- 旧 worktree `m2-art`、`star-map-art` 不在用，先别删。
- **共享笔记目录**（三个会话互相交接用，文件都在本机）：
  `C:\Users\M0101\AppData\Local\Claude-Data\claude_pzs8sxrjxfjjc\side-session-notes\local_ce62d6b5-acb0-4309-9409-e07c00046c83\`
  新账号的会话可能有自己的笔记目录。旧笔记按这个绝对路径读，新笔记放哪由新总控定，定了告诉另外两个会话。

## 2. 协作规则（12-13 两次撞车后定的，必须遵守）

1. **Studio 同一时间只交给一个会话**，由总控排：
   - 总控说「Studio 交给你」才能进；
   - 用完报「收工」，报之前要停 Play、清克隆和 `_ShowFX`、复位相机；
   - 交出去以后，只读核对也不能做。
2. **报过收工，队列里还没执行的 Studio 指令全部作废**。要再进 Studio，先问总控「Studio 在不在我手上」。
3. **总控不往正在忙的会话队列里追加 Studio 任务**，等它收工后再单独派。
4. **5 小时额度到 92% 就全部暂停**：停在干净的点上，记下进度，额度重置后由总控恢复。
5. Play 测试点 TEST 面板的 SKIP TUTORIAL 跳过新手引导。手机只测横屏，不支持竖屏。

## 3. 当前状态（12-14）

**Studio**
- 场景「D1-火箭发射」，Team Create，placeId 104365800097917。
- 最近一次的 studio_id 是 `1109b2af-e335-40ef-af80-76c0a450001f`；新账号重连后会变，先 `list_roblox_studios`。
- **12-14 已保存**（制作人说「保存并提交」）：Team Create 第 446 版。
- 验收台（等制作人说删再删）：
  - 老的：`_PartsReview`、`_P0Review`、`_PaidBrackets`、`_DroneReview`、`P1Demo`；
  - `_SkinPadReview`：A / C 两版都不用了；
  - `_SlingshotReview`：弹弓白模，已通过；删的时候连 `StarterPlayerScripts.SlingshotReview` 一起删。

**git：12-14 制作人说「保存并提交」，四处都已提交，12-14 已推到 GitHub**（origin = guandejun5499-git/d1，美术两个分支是新建的远端分支）：主目录 `b3ca34b`、逻辑 `a91c4ed`、美术 art `07e1719`、美术 model `1b45522`。主目录 66 张旧图的删除也已按制作人要求提交（这些图在美术分支里都还有）。合并要等制作人说。合并时注意：
- SoundBank 以 m2-art 版本为底；
- FeverFX 以 Studio 版本为底；
- `m2_economy.py` 以逻辑分支为准。

**已完成并通过制作人验收**
- 星球套装 A 到 D 阶段：套装效果、合成、火箭图鉴、追套胶囊。
- Roll 新概率：土星起史诗 4.5%、传说 0.8%；闪光 0.5%、超级闪光 0.05%。
- 熔合炉，放在组装舱北侧。
- 手机锁横屏。
- 第一批：一台一件、邻居揭晓、PartPad 显示套装外观（通过，带改动，见下面 5.2）。
- 第二批：4 项数值。
  - 加成相加；
  - 超级闪光公告等揭晓落定后再发；
  - 合成费 {1, 5}；
  - 两个合成开关打开；
  - 图鉴三条。
- 第三批：手机横屏 HUD，A 方案，追套胶囊居中（矮屏用固定像素版 SetUI.chip），金币栏「+」在矮屏放大到 40×40，BACK 放左上角。截图在 rocket-sets-art 的 `art/concept/rocket_sets/studio_shots_1213/`。

**只定了设计、制作人说暂不安排制作**（`docs/D1_星球套装方案.md` 5.2 节，第 1–7 条）
1. 买下后台子空置，不显示 SOLD。
2. 邻居揭晓的 3 个开关都开；实测性能超标时，按 后排 → 神话光柱 → 小气泡 的顺序关。
3. 揭晓特效只给传说、神话、限定、闪光、超级闪光，按品级分强弱，整体降亮度。
4. 套装件用套装色作标识，让玩家看得出台上出了套装件。
5. 同部位的部件在台上显示一样大。
6. 世界价格卡的闪光角标按 U-G1 已确认的设计做。这一条是**偏离已确认设计**，恢复制作时建议最先修。
7. 追套胶囊的槽位和台上联动：点亮、提示购买。

**正在做：星间飞行互动**（`docs/D1_星间飞行互动_设计方案.md` 第 9–11 节）
- 制作人定的：
  - A 弹弓 + B 小行星带 + C 补给舱都做，**先做 A**，C 不急，B 排后面；
  - 小行星按趟分配：木星 8、土星 10、天王星 12、海王星 13，所有航线 ≤ 40 s；
  - 木星套装加「小行星掉落 +50%」，保留。
- **金币下调**：
  - 火星起每圈基础金币下调 7%，**现在就生效**：火星 186、木星 372、土星 744、天王星 1,488、海王星 2,976；
  - **月球保持 100**，保证首航买得起 200 的月球蛋。
- **弹弓白模** `_SlingshotReview`：制作人测试**通过**。优化项：键盘按空格 HOLD 时不能触发角色跳跃。
- **逻辑**：A 弹弓的逻辑和下调 7% **只改在本地，还没同步 Studio，单测还没跑**。
  - 总开关 `Economy.SLING_ON` 默认关；
  - 单测 `studio/tests/Sling.lua`；
  - 给美术的接口写在共享笔记 `logic_A_slingshot_interface.md`。
  - 注意：逻辑本地把月球也降成了 93，**要改回 100**。跟着要改的还有：
    - Kun 单测里月球光球改回 150；
    - Performance 单测 1111、1211、1131 三行的金币；
    - Settle 单测 A–D 里和月球有关的数，以及中途离开那一项；
    - `tools/economy/m2_economy.py` 里月球的基础值。
  - `interstellar_report.md` 里的数字是下调 7% 之前跑的。
- **美术**：分镜在 rocket-sets-art 的 `art/concept/transit/` 下（A-T1 v0.2、C-T1 v0.1）。白模脚本在 rocket-sets-model 的 `studio/shared/SlingshotDemo.lua` 和 `studio/client/SlingshotReview.client.lua`。真实飞行里的 WARP 演出挂在 `flight:sling(info)` 上，还没做。

## 4. 下一步（新总控按这个顺序排）

1. **逻辑进 Studio**：
   - 先在本地把月球改回 100；
   - 同步弹弓逻辑和下调 7% 的改动；
   - 在 Edit 里跑单测：Performance、FlightRules、Settle、Sling、Kun；
   - 打开 `SLING_ON` 实飞，重点看按住 / 点按的 0.3 s 分界、被缩短那段快放的画面；
   - 真实飞行里按空格 HOLD 不能跳跃（FirstFlight 里处理）；
   - 收工后交还 Studio。
2. **美术进 Studio**：
   - 验收台 `_SlingshotReview` 里按空格不跳跃；
   - 在 `flight:sling(info)` 上做真实 WARP 演出：时长按 `info.newLen`，有小行星的段只放 0.3 s 迷你 WARP。
3. 弹弓整体做完后交制作人验收，再排 C 补给舱。
4. 5.2 节那批优化等制作人说开工再排。

## 5. 待制作人决定

- 星球套装 E 阶段：星鲲号怎么做。
- 5.2 节那批优化什么时候开工。
- 追套胶囊上要不要加「1/4」这样的文字进度（美术问的；现在只靠 4 个槽位图标表示）。
- 分支合并（四个分支都已推送，还没合并）。
- 验收台什么时候删。

## 6. 开场提示词（新账号里粘贴）

**总控**（工作目录 `E:\Claude_Project\Project_D1`）：
```
你接手 D1 Orbit Roll 的「总控（主策）」会话，换账号续做，分支 docs/m2-1208。先读 CLAUDE.md 和 docs/HANDOFF_12-14.md，再按需读 docs/D1_星球套装方案.md 5.2 节、docs/D1_星间飞行互动_设计方案.md 第 9–11 节、docs/SESSION_NOTES.md 末尾。你的身份和权限见 docs/D1_团队角色与权限.md：总控兼主策，验收和决策归制作人，明确移交时才代行。交接文档第 2 节的 Studio 协作规则必须遵守。读完用中文简要说明现状、下一步和待我决定的事，先不要派活、不要改任何东西。
```

**逻辑**（工作目录 `E:\Claude_Project\Project_D1\.claude\worktrees\competent-bardeen-c10ceb`）：
```
你接手 D1 Orbit Roll 的「M2 逻辑」会话，换账号续做，分支 feat/star-map。先读本 worktree 的 CLAUDE.md，再读 E:\Claude_Project\Project_D1\docs\HANDOFF_12-14.md（尤其第 2–4 节）和本 worktree 的 docs/SESSION_NOTES.md、docs/M2_逻辑开发清单.md 末尾。A 弹弓逻辑和金币下调 7% 只改在本地、还没同步 Studio；月球基础要改回 100。读完用中文说明现状，等总控说「Studio 交给你」再进 Studio，不要先改任何东西。
```

**美术**（工作目录 `E:\Claude_Project\Project_D1\.claude\worktrees\rocket-sets-art`）：
```
你接手 D1 Orbit Roll 的「M2 美术」会话，换账号续做，分支 feat/rocket-sets-art（模型和演出脚本在 worktree rocket-sets-model，同样由你负责）。你是 Roblox 美术总监。先读本 worktree 的 CLAUDE.md，再读 E:\Claude_Project\Project_D1\docs\HANDOFF_12-14.md（尤其第 2–4 节）、本 worktree 的 docs/M2_美术制作清单.md 和 docs/星间飞行互动_A弹弓_C补给舱_美术分镜说明.md。弹弓白模已通过，优化项是按空格 HOLD 不能跳跃。读完用中文说明现状和下一步，等总控安排再动手，不要改任何东西。
```

## 7. 换账号前检查

- [x] 四处已提交并推送，66 张旧图的删除也已提交。
- [x] Studio 已保存（第 446 版）。
- [ ] 新账号的 Claude 桌面版要重新连接 Roblox Studio MCP。
- [ ] 旧账号的会话先归档，别删。
- [ ] 旧总控的定时任务（03:53 自动恢复）已取消，由新总控手动恢复。

---

## 12-14 深夜补充（第 9 次换账号，本账号额度用完）

**新账号先读这一节**，然后读各工作区 `docs/SESSION_NOTES.md` 末尾。

### 已完成（Studio 已同步，未保存，git 未提交）
- 弹弓收尾：月球回 100、火星起 −7%，空格 HOLD 不跳，真实 WARP 演出；`SLING_ON` 仍是 false，开不开等制作人定。真实飞行里打 PERFECT 触发 WARP 要人手实飞。
- 套装方案 5.2：第 1/2/3/5/6 条，第 4、7 条按 U-G5 审后范围。
- U-G5b 横幅（B 版、现有配色）；横幅出现时不发「MARS SET PIECE!」提示条。
- 胶囊去掉金额（只靠亮起 + 虚线脉动）。
- 图鉴火箭页三排版（U-G3b B 改：FACTORY / PLANET SETS / LIMITED，3 宝石，显示最好版本，礼物按钮、点宝石弹详情保留）。
- 服务器 buySlot（点胶囊买）+ 二次确认的客户端逻辑，单测 9 项全过。

### 只在本地、还没进 Studio
1. **美术 SetUI 点胶囊买的表现**（U-G5c 已通过）：本地 74546 / 30745889，改动列表 `setui_chipbuy_edits.json`（共享笔记目录），从 Studio 的 64222 起套。**同步到一半被中断**：进 Studio 后先比对 SetUI 字节，确认是 64222、74546 还是半套。
2. **逻辑 IndexView 矮屏按宽缩放 + 可滚动**（制作人选 a）：本地 39378 / 957579933。

### Studio 状态（交接时）
- studio_id `d302dc80-9bb6-43c4-a7d9-e1f5569f1d01`，**停在 Play 模式**（美术被中断时留下的）。新总控先确认是不是制作人在测；不是就停 Play、清 `_ShowFX` 和克隆、复位相机。
- 下一步顺序：美术同步 SetUI → PC 视图验气泡、买成、钱不够、超时、点别处 → 逻辑同步 IndexView → A06 横屏验图鉴滚动。
- 要人手点的：横幅点击提前收、胶囊悬停和真实点击、真实飞行里的弹弓 PERFECT。

### 制作人 12-14 新定的规则 / 决定
- Studio 测试先用 PC 客户端，不开设备模拟器；A06 只在指定时看排版，性能由制作人上线前真机测。
- 胶囊：不显示金额；点亮着的槽位直接买进背包，要二次确认（「BUY 1,500」气泡，3 s 没点或点别处取消）。
- 套装色不新加，台上套装标记去掉。

### 待制作人定
- `SLING_ON` 开不开；C 补给舱什么时候排。
- 星鲲号（套装 E 阶段）；套装草案数值。
- 分支合并；保存 Studio。

### 会话
- 逻辑 `local_f333b00c…`（feat/star-map，worktree competent-bardeen-c10ceb）、美术 `local_adfc55a4…`（feat/rocket-sets-art + rocket-sets-model）。新账号的会话直接用同样的工作区和共享笔记目录 `side-session-notes/local_ce62d6b5-acb0-4309-9409-e07c00046c83/`。

