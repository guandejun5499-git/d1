# 会话交接 · 换账号继续（2026-11-30）

> 用户要换另一个 Claude 账号继续 M2。原来的三个会话（对话记录）跟着旧账号走，新账号看不到；**代码、文档、worktree、本机记忆、Studio 场景都在本机，不受影响**。
> 新账号开三个会话，工作目录按下表选，然后粘贴第 4 节对应的开场提示词。

---

## 1. 三个会话

| 会话（旧名） | 角色 | 工作目录 | 分支 | 状态（11-30 交接时） |
|---|---|---|---|---|
| D1-Loop1 | **设计 / 总控**：设计方案、经济数值、两份清单、转达和协调 | `E:\Claude_Project\Project_D1` | `docs/m2-design` | 全部已提交并推送 |
| D1-Coding | **M2 逻辑** | `E:\Claude_Project\Project_D1\.claude\worktrees\competent-bardeen-c10ceb` | `feat/m2-logic` | 阶段 A、B 完成，已推送（PR #6）；Studio 已保存为第 123 版 |
| D1-Artist | **M2 美术** | `E:\Claude_Project\Project_D1\.claude\worktrees\m2-art` | `feat/m2-art` | 见第 3 节 |

- 逻辑 worktree 的文件夹名是 `competent-bardeen-c10ceb`，分支是 `feat/m2-logic`（早期叫 `claude/competent-bardeen-c10ceb`，已不用）。
- 三个分支互相没合并。设计改动在 `docs/m2-design`，逻辑和美术的 worktree 里看不到，**以主目录的文档为准**：读文档时用绝对路径 `E:\Claude_Project\Project_D1\docs\...`。
- 换到另一台电脑时：克隆仓库，然后
  `git worktree add .claude/worktrees/m2-logic feat/m2-logic`、`git worktree add .claude/worktrees/m2-art feat/m2-art`，
  并把 `%USERPROFILE%\.claude\projects\E--Claude-Project-Project-D1\memory\` 复制过去。

## 2. 必读文档（按顺序）

1. `Claude.md`：用户长期规则（相机复位、只在说「保存」时保存、验收台不删、提交只在用户要求时做……）。
2. `docs/M2_美术制作清单.md` **第 8 节**：逻辑和美术的文件归属、7 条接口约定、能 / 不能并行的项目、Studio 同一时间只一个会话操作、Play 测试只由逻辑会话做。
3. 设计：`docs/D1_Milestone2_设计方案.md`（v0.4）、`docs/D1_M2_经济数值表.md`（v3.1）、`docs/火箭发射游戏设计方案.md`。
4. 清单：`docs/M2_逻辑开发清单.md`（T1–T13，阶段 A–E）、`docs/M2_美术制作清单.md`。
5. 技术细节：`docs/HANDOFF_STUDIO.md`；时间线：`docs/SESSION_NOTES.md`（末尾是最新）。

## 3. 各会话做到哪了 / 下一步

### 设计 / 总控

- M2 设计全部定稿。11-30 最后一批改动（都已写进文档并转告逻辑 / 美术）：
  - **去掉公用维修无人机**：坠毁由装备中稀有度最高的机器人修；没有机器人（只可能是首航）时回组装舱自动重组。
  - **坠毁只给保底**：本趟只拿预览上的基础金币（掠过门 + 绕圈基础 × 鼻锥 × 圈序，再乘永久加成），约为普通接住的 33%。
  - **月球蛋 200 / 600**：首航收入正好 200，首航后引导抽第一个机器人。
  - **支架 L5 / L6 臂高 12.5 / 13**（原 14 / 16），只改造型。
- 待用户安排：Web Demo 同步 M2 规则（规则改动顺序：设计方案 → Web Demo → 原画）；出售回收比例最终测试时定；Robux 价格留到商业化阶段。
- 模拟器：`tools/economy/m2_economy.py`（`PYTHONIOENCODING=utf-8 python tools/economy/m2_economy.py`），报告 `m2_economy_report.md`。

### 逻辑（D1-Coding）

- 阶段 A（数值中心 `Economy.lua`、六星直飞 + 掠过门、新结算、存档 v2）和阶段 B（多台 Roll + 幸运、Roll 升级、支架 L6、出售）已完成，在 PR #6；Studio 第 123 版已保存。
- 阶段 C 等用户排期。**开工前先补 11-30 的改动**：
  1. T3 结算：坠毁只给保底，结算单标「坠毁 · 保底金币」，改结算测试和 Play 手算；
  2. `Economy.lua`：月球蛋 500 → 200，三抽 1,500 → 600；
  3. T7：去掉公用无人机，把修理机器人的 ID 传给 `CrashShow`（无机器人传空）；
  4. T13：首航结束（金币 200）先指向蛋台。
  然后 T7 机器人 → T8 图鉴。
- 待转告美术的接口：第 4–5 档 Roll 揭晓光柱暂用精英光柱；后排部件台接口已就绪（S1 / F3 可开工）。都已转告。

### 美术（D1-Artist）

（美术会话的交接状态见下方「美术会话自述」，交接时由它提供。）

## 4. 开场提示词（新账号里粘贴）

**设计 / 总控会话**（工作目录 `E:\Claude_Project\Project_D1`）：

```
你接手 D1 Orbit Roll 的「设计 / 总控」会话（原 D1-Loop1，换账号续做）。先读 Claude.md，再读 docs/HANDOFF_SESSIONS.md 和 docs/M2_美术制作清单.md 第 8 节。你负责设计方案、经济数值、两份 M2 清单的维护，以及在逻辑会话和美术会话之间转达。当前分支 docs/m2-design。读完后用中文简要说明你理解的现状和待我决定的事，不要改任何东西。
```

**逻辑会话**（工作目录 `E:\Claude_Project\Project_D1\.claude\worktrees\competent-bardeen-c10ceb`）：

```
你接手 D1 Orbit Roll 的「M2 逻辑」会话（原 D1-Coding，换账号续做），分支 feat/m2-logic。先读本 worktree 的 Claude.md 规则，再读主目录的最新文档（用绝对路径）：E:\Claude_Project\Project_D1\docs\HANDOFF_SESSIONS.md、E:\Claude_Project\Project_D1\docs\M2_逻辑开发清单.md、E:\Claude_Project\Project_D1\docs\M2_美术制作清单.md 第 8 节、E:\Claude_Project\Project_D1\docs\D1_M2_经济数值表.md。阶段 A、B 已完成（PR #6）。读完后用中文说明现状和阶段 C 开工前要先补的 11-30 改动，等我安排再动手，不要改任何东西。
```

**美术会话**（工作目录 `E:\Claude_Project\Project_D1\.claude\worktrees\m2-art`）：

```
你接手 D1 Orbit Roll 的「M2 美术」会话（原 D1-Artist，换账号续做），分支 feat/m2-art。你是 Roblox 美术总监。先读本 worktree 的 Claude.md 规则，再读主目录的最新文档（用绝对路径）：E:\Claude_Project\Project_D1\docs\HANDOFF_SESSIONS.md（第 3 节美术部分）、E:\Claude_Project\Project_D1\docs\M2_美术制作清单.md（含第 8 节分工规则）、E:\Claude_Project\Project_D1\docs\D1_Milestone2_设计方案.md。读完后用中文说明现状、待我选的原画和下一步，等我安排再动手，不要改任何东西。
```

## 5. 换账号前后的检查

- [ ] 三个分支都已推送（`git status -sb` 不显示 ahead，worktree 里没有未提交改动）。
- [ ] Studio：有没保存的改动先由用户决定是否「保存」；关 Studio 前确认。Studio 重开后 `studio_id` 会变，先 `list_roblox_studios`。
- [ ] 新账号登录 Claude 桌面版后，Roblox Studio MCP 要在新账号下重新连接（和旧账号的连接方式一样）。
- [ ] 旧账号的三个会话可以归档，但先别删，需要时还能翻旧对话。
