# 换账号交接 · 12-09（第 5 次）

> 新账号先读这份，再按会话读各自文档。旧文档 `docs/HANDOFF_SESSIONS.md` 仍可参考（分工规则、检查清单第 5 节），**状态以本文为准**。
> 回复用户一律中文；规则见 `CLAUDE.md`（相机复位、只在用户说「保存」时保存、提交 / 推送只在用户要求时做、UI 先草图 → 版式 → 确认）。

---

## 1. 新账号要建 3 个会话

| 会话 | 工作目录 | 分支 | 负责 |
|---|---|---|---|
| **总控（设计）** | `E:\Claude_Project\Project_D1` | `docs/m2-1208` | 总控 / 主策：设计方案、经济数值、派活和转达、交付前预检；验收和决策归制作人，移交时才代行（`docs/D1_团队角色与权限.md`） |
| **逻辑** | `E:\Claude_Project\Project_D1\.claude\worktrees\competent-bardeen-c10ceb` | `feat/star-map` | Studio 脚本、触发、存档、引导、Play 测试 |
| **美术** | `E:\Claude_Project\Project_D1\.claude\worktrees\rocket-sets-art` | `feat/rocket-sets-art` | 原画、模型、演出模块（文件归属见 `docs/M2_美术制作清单.md` 第 8 节） |

- 同一时间只有一个会话用 Studio，开工 / 收工互相告诉（经总控）。
- 美术另有两个旧 worktree：`m2-art`（`feat/tutorial-arrows`）、`star-map-art`（`feat/star-map-art`），都已不在用，先别删。

## 2. 当前状态

**总控（主目录，全部未提交）**
- 新文档：`docs/D1_星球套装方案.md`（v0.3）、`docs/D1_星图方案.md`（v0.3）、`docs/D1_商业化设计方案.md`（v0.1）、`docs/D1-上线调研-20261207/`、`art/concept/star_map/`、`tools/economy/set_bonus_sim.py` + `set_bonus_report.md`。
- 已改：经济数值表 v3.4（狂热 3 次 PERFECT）、M2 设计方案、火箭发射游戏设计方案、`m2_economy.py`、SESSION_NOTES。

**逻辑（worktree 未提交：Pages、WorkshopView、StarMap、FeverFX、KunShow、SESSION_NOTES）**
- PR #9（feat/build-rocket-ui）、PR #10（feat/star-map，叠在 #9 上）已开，未合并。
- 12-09 任务：**开蛋页 U5 改回原画版式 + 精简文字**（`Pages.lua` 的 egg 页）。已开工，交接时还没回报结果 → 新逻辑会话先看 SESSION_NOTES 末尾和 Studio 里的 Pages 是否一致。
- FeverFX.lua、KunShow.lua 是美术的改动，放在逻辑 worktree 里未提交。

**美术（rocket-sets-art，未提交）**
- 火箭套装原画第一期 3 张已出，**待用户验收**：`art/concept/rocket_sets/` 下 A-G1（火星赤沙 / 木星风暴）、A-G2（闪光对比）、A-G3（品级色板）。
- 美术清单加了第 9 节「火箭套装与闪光变体」。第二期（土星 / 天王星 / 海王星三套、星鲲号）等第一期通过再画。

**Studio**：第 123 版之后的改动都**未保存**，要不要保存由用户决定。Studio 重开后 `studio_id` 会变，先 `list_roblox_studios`。

## 3. 待用户决定（12-10 总控更新）

1. ~~火箭套装原画第一期是否通过~~ → 已通过；A-G1–A-G6 原画、M-G1 / M-G2 / M-G4 模型均已验收（12-10）。F-G1 两套专属尾焰待验收。
2. 星球套装方案第 5 节：品级已定（火星精英、木星史诗、土星传说、天王星和海王星神话、星鲲号限定）；其余（4 件效果、Roll 台自选、两重闪光数值、图鉴改版、星鲲号细节、鲲鳞价）**用户晚点再定**，定了要跑闪光和鲲鳞的模拟。
3. ~~全精英火箭要不要进图鉴~~ → 12-10 用户定：**全高级、全精英、全史诗、全传说**四套原厂都进图鉴（全基础不进），图鉴 27 张 + 限定行。
4. 商业化方案第 8 节 6 项；开场演出方案 1 / 方案 2。
5. 小项：木星解锁横幅和演出的先后统一、机器人 REGULAR 页每行 5 个、`_StarMapPreview` 用户看过后删。
6. 12-10 新增 worktree：`rocket-sets-model`（`feat/rocket-sets-model`，套装模型 PartsSets / PartsSets2 / PartsSets3），未提交。

## 4. 开场提示词（新账号里粘贴）

**总控**（工作目录 `E:\Claude_Project\Project_D1`）：
```
你接手 D1 Orbit Roll 的「总控（设计）」会话，换账号续做。先读 CLAUDE.md 和 docs/HANDOFF_12-09.md，再按需读 docs/D1_星球套装方案.md、docs/M2_美术制作清单.md 第 8–9 节。你的身份和权限见 docs/D1_团队角色与权限.md：总控兼主策，验收和决策归制作人（用户），明确移交给你时才代行。读完用中文简要说明现状和待我决定的事，不要改任何东西。
```

**逻辑**（工作目录 `E:\Claude_Project\Project_D1\.claude\worktrees\competent-bardeen-c10ceb`）：
```
你接手 D1 Orbit Roll 的「M2 逻辑」会话，换账号续做，分支 feat/star-map。先读本 worktree 的 CLAUDE.md，再读 E:\Claude_Project\Project_D1\docs\HANDOFF_12-09.md 和本 worktree 的 docs/SESSION_NOTES.md 末尾。上一个会话正在做「开蛋页 U5 改回原画版式 + 精简文字」（Pages.lua），先确认做到哪、和 Studio 是否一致。读完用中文说明现状，等我或总控安排再动手，不要改任何东西。
```

**美术**（工作目录 `E:\Claude_Project\Project_D1\.claude\worktrees\rocket-sets-art`）：
```
你接手 D1 Orbit Roll 的「M2 美术」会话，换账号续做，分支 feat/rocket-sets-art。你是 Roblox 美术总监。先读本 worktree 的 CLAUDE.md，再读 E:\Claude_Project\Project_D1\docs\HANDOFF_12-09.md、E:\Claude_Project\Project_D1\docs\D1_星球套装方案.md 和本 worktree 的 docs/M2_美术制作清单.md 第 8–9 节。火箭套装原画第一期 3 张（art/concept/rocket_sets/）待用户验收。读完用中文说明现状和下一步，等安排再动手，不要改任何东西。
```

## 5. 换账号前检查

- [ ] 三处未提交改动：要不要提交推送由用户决定（本机文件不受影响，留给新会话也行）。
- [ ] Studio 是否保存：用户决定。
- [ ] 新账号的 Claude 桌面版要重新连接 Roblox Studio MCP。
- [ ] 旧账号会话先归档别删。
