"""
星球套装 · 加成效果模拟（12-09，总控）

用法：python tools/economy/set_bonus_sim.py > tools/economy/set_bonus_report.md

建在 m2_economy.py 之上（直接 import，不改主脚本）。套装件按「外观层」建模：
- 每颗外层星（火星…海王星）一套 4 件（鼻锥 / 燃料舱 / 发动机 / 尾翼），挂在同部位的任意部件上，
  不改 Δv / 推重比，所以 625 种组合的航线平衡不受影响。
- 首次到达那颗星，它的套装进入 Roll 池：每按一次 Roll，每个部位每台有 P_SKIN 概率额外掉一件套装件。
- 套装件要花金币买下（SET_PRICE），每趟收入里留 SKIN_SHARE 给套装钱包。
- 2 件：金币 +5%；4 件：该套装的专属效果（下面 BONUS 里的几种候选，逐个比较）。

第 1 部分：每种效果在各阶段（火星 … 终局）单趟收入的提升（2 万趟平均），用来把各套效果调到同一强度。
第 2 部分：完整的新玩家 60 分钟模拟，看节奏（各星首达、累计收入、关卡 1 全满）和套装集齐时间。
"""
import math
import os
import random
import statistics
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import m2_economy as E  # noqa: E402

SLOTS = E.SLOTS
PL_CN = [p[1] for p in E.PLANETS]

# ---------------------------------------------------------------- 套装参数
P_SKIN = 0.06          # 每按一次 Roll，每个部位每台掉一件套装件的概率（P_SKIN_BY_SET 为空时用）
P_SKIN_BY_SET = {1: .08, 2: .06, 3: .04, 4: .04, 5: .04}  # 按套装品级的掉率，例如 {1: .08, 2: .06, 3: .04, 4: .04, 5: .04}
CHOOSE = True          # True = 玩家在 Roll 台上自选要追的套装，掉落只出这一套
CHASE_ORDER = "newest" # 追套装的顺序：newest 最远的先追；oldest 按解锁顺序
SKIN_ROLL_CAP = 12     # 一次购物最多为套装连按 Roll 的次数
SKIN_SHARE = 0.15      # 每趟收入里留给套装的比例（有在追的套装时）
SET_PRICE = {1: 1500, 2: 5000, 3: 15000, 4: 40000, 5: 100000}  # 每件价格，按套装所属星球
TWO_PIECE_COIN = 0.05  # 2 件：金币 +5%

# 4 件效果候选（键 → 说明、参数）
EFFECTS = {
    "none":   ("无效果（对照）", {}),
    "coin":   ("金币 +X%（通用对照）", {"coin": 0.15}),
    "flyby":  ("掠过门金币 +X%", {"flyby": 1.0}),
    "shard":  ("每圈多 1 颗星尘碎片", {"shard": 1}),
    "window": ("PERFECT 窗口 +X 秒", {"window": 0.10}),
    "fever":  ("狂热门槛 −1（3 → 2 次 PERFECT）", {"fever": 1}),
    "catch":  ("接住奖金 +X%", {"catch": 0.4}),
}

# 代表性阶段：(名称, 组合, 支架档, 机器人金币加成, 最远星)
STAGES = [
    ("火星", (1, 1, 1, 0), 1, 0.10, 1),
    ("木星", (1, 1, 2, 0), 2, 0.25, 2),
    ("土星", (1, 2, 3, 0), 3, 0.35, 3),
    ("天王星", (1, 3, 3, 3), 3, 0.45, 4),
    ("海王星", (1, 3, 4, 0), 4, 0.60, 5),
    ("终局", (4, 4, 4, 0), 5, 1.00, 5),
]


class SP(E.Player):
    """带套装的玩家。plan = {星球序号: 效果键}，None 表示没有套装系统。"""

    def __init__(self, rng, plan=None, mags=None):
        self.plan = plan
        self.mags = mags or {}
        self.skins = {s: set() for s in SLOTS}
        self.skin_wallet = 0.0
        self.skin_spent = 0
        self.skin_rolls = 0
        self.set_done = {}
        self.force_mods = None
        super().__init__(rng)

    # 当前生效的套装：取件数最多的一套（同数取更远的星）
    def active_set(self):
        if not self.plan:
            return None, 0
        best = (None, 0)
        for d in self.plan:
            n = sum(d in self.skins[s] for s in SLOTS)
            if n > best[1] or (n == best[1] and n > 0 and d > (best[0] or 0)):
                best = (d, n)
        return best

    def mods(self):
        if self.force_mods is not None:
            return self.force_mods
        m = {"coin": 0, "flyby": 0, "shard": 0, "window": 0, "fever": 0, "catch": 0}
        d, n = self.active_set()
        if d is None or self.plan[d] == "none":
            return m
        if n >= 2:
            m["coin"] += TWO_PIECE_COIN
        if n == 4:
            for k, v in EFFECTS[self.plan[d]][1].items():
                m[k] += v
        return m

    # 和 E.Player.fly 相同，只多了套装修正
    def fly(self):
        m = self.mods()
        p = E.perf(self.eq)
        rng = self.rng
        d = p["dest"]
        if p["laps"] == 3:
            self.models.add((d, "满圈"))
        if p["eq"][0] in (2, 4):
            self.models.add((d, "富豪"))
        if p["eq"][3] >= 2:
            self.models.add((d, "精工"))
        pl = E.PLANETS[d]
        need = E.FEVER_NEED - m["fever"]
        ign = E.pick(rng, E.P_IGN)[1]
        chain, fever, total, base = 0, False, 0, 0
        pp = min(.6, E.P_GATE["PERFECT"] * (p["window"] + m["window"]) / 0.24)
        weights = [pp, E.P_GATE["GREAT"] - (pp - E.P_GATE["PERFECT"]), E.P_GATE["OK"], E.P_GATE["MISS"]]
        for k in range(d):
            g = rng.choices(list(E.P_GATE), weights=weights)[0]
            total += E.PLANETS[k][3] * p["coin"] * ign * E.GATE_MULT[g] * (2 if fever else 1) * (1 + m["flyby"])
            base += E.PLANETS[k][3] * p["coin"]
            chain = chain + 1 if g == "PERFECT" else 0
            fever = chain >= need
            self.flyby_fever += fever
        if d > 0:
            g = rng.choices(list(E.P_GATE), weights=weights)[0]
            total += pl[3] * p["coin"] * ign * E.GATE_MULT[g] * (2 if fever else 1)
            base += pl[3] * p["coin"]
            chain = chain + 1 if g == "PERFECT" else 0
            fever = chain >= need
        for i in range(p["laps"]):
            shards = sum(rng.random() < E.P_SHARD for _ in range(2 + m["shard"]))
            g = rng.choices(list(E.P_GATE), weights=weights)[0]
            self.lap_fever += fever
            self.lap_count += 1
            lap = pl[3] * p["coin"] * (1 + .5 * i) * ign * E.GATE_MULT[g] * (1 + .25 * shards) * (2 if fever else 1)
            total += lap + shards * pl[3] * .5 * p["coin"]
            base += pl[3] * p["coin"] * (1 + .5 * i)
            chain = chain + 1 if g == "PERFECT" else 0
            fever = chain >= need
        catch = E.pick(rng, E.P_CATCH)[1]
        br = E.BRACKET[self.bracket]
        if catch == 0:
            self.crashes += 1
            total = base
        else:
            total += (br[1] + br[4] * total) * max(catch, .5) * (1 + m["catch"])
        total *= self.coin_mult() * (1 + m["coin"])
        self.t += p["duration"] + E.T_CYCLE
        self.flights += 1
        self.earn(total)
        self.last_income = total
        if d > self.max_dest:
            for dd in range(self.max_dest + 1, d + 1):
                self.reach[dd] = self.t
            self.max_dest = d
        if self.t >= self.next_event:
            if self.next_event == E.EVENT_FIRST or rng.random() < E.EVENT_JOIN:
                self.earn(E.EVENT_ORBS * 1.5 * pl[3] * self.coin_mult())
            self.next_event += E.EVENT_EVERY
        return total

    def earn(self, c):
        if self.plan and self.chase() is not None:
            cut = c * SKIN_SHARE
            self.skin_wallet += cut
            c -= cut
        super().earn(c)

    def chase(self):
        """正在追的套装：已解锁里最远的一套还没集齐的；都齐了返回 None。"""
        if not self.plan:
            return None
        for d in sorted(self.plan, reverse=(CHASE_ORDER == "newest")):
            if d <= self.max_dest and not all(d in self.skins[s] for s in SLOTS):
                return d
        return None

    def shop(self):
        super().shop()
        d = self.chase()
        if d is None or self.skin_wallet < SET_PRICE[d]:
            return
        for _ in range(SKIN_ROLL_CAP):
            missing = [s for s in SLOTS if d not in self.skins[s]]
            if not missing or self.skin_wallet < SET_PRICE[d]:
                break
            self.t += E.T_ROLL
            self.skin_rolls += 1
            unlocked = [x for x in self.plan if x <= self.max_dest]
            for s in missing:
                for _k in range(self.pads()):
                    if self.rng.random() < P_SKIN_BY_SET.get(d, P_SKIN):
                        got = d if CHOOSE else self.rng.choice(unlocked)  # 自选：只出在追的那套；否则随机一套已解锁的
                        if got == d and self.skin_wallet >= SET_PRICE[d] and d not in self.skins[s]:
                            self.skin_wallet -= SET_PRICE[d]
                            self.skin_spent += SET_PRICE[d]
                            self.skins[s].add(d)
                            self.t += E.T_BUY
            if all(d in self.skins[s] for s in SLOTS):
                self.set_done[d] = self.t


# ---------------------------------------------------------------- 第 1 部分：效果强度
def stage_income(stage, mods, n=20000, seed=7):
    name, eq, br, robot, md = stage
    pl = SP(random.Random(seed))
    pl.eq, pl.bracket, pl.max_dest = eq, br, md
    pl.robots = [(robot, 0)]
    pl.force_mods = mods
    pl.earn = lambda c: None
    pl.next_event = math.inf
    return sum(pl.fly() for _ in range(n)) / n


def effect_table(out):
    out.write("## 1. 4 件效果在各阶段的单趟收入提升\n\n")
    out.write("代表组合取主模拟里中位玩家当时在用的组合；终局 = 王冠 + 反物质 + 曲率 + 基础尾翼、支架 L6。每格 2 万趟平均，相对无套装。\n\n")
    out.write("| 效果 | " + " | ".join(s[0] for s in STAGES) + " |\n|---|" + "---:|" * len(STAGES) + "\n")
    zero = {"coin": 0, "flyby": 0, "shard": 0, "window": 0, "fever": 0, "catch": 0}
    base = [stage_income(s, zero) for s in STAGES]
    for key, (label, eff) in EFFECTS.items():
        if key == "none":
            continue
        m = dict(zero)
        m.update(eff)
        vals = [stage_income(s, m) / b - 1 for s, b in zip(STAGES, base)]
        lbl = label.replace("X%", f"{list(eff.values())[0]*100:.0f}%").replace("X 秒", f"{list(eff.values())[0]:.2f} 秒")
        out.write(f"| {lbl} | " + " | ".join(f"+{v*100:.1f}%" for v in vals) + " |\n")
    out.write("\n")


# ---------------------------------------------------------------- 第 2 部分：节奏
def run(plan, runs, seed, minutes=60):
    rng = random.Random(seed)
    res = []
    for _ in range(runs):
        pl = SP(random.Random(rng.random()), plan)
        while pl.t < minutes * 60:
            pl.fly()
            pl.shop()
            if pl.maxed_at is None and pl.is_maxed():
                pl.maxed_at = pl.t
        res.append(pl)
    return res


def fmt(xs, q=.5):
    return E.fmt_t(E.pct(xs, q))


def pacing(out, plans, runs):
    out.write("## 2. 节奏（新玩家 60 分钟，%d 次）\n\n" % runs)
    rows = []
    for name, plan in plans:
        st = run(plan, runs, 11)
        rows.append((name, plan, st))
    out.write("| 方案 | 火星 | 木星 | 土星 | 天王星 | 海王星 | 20 分累计 | 40 分累计 | 关卡 1 全满 | 套装花费（中位） | 套装 Roll 次数 |\n")
    out.write("|---|---|---|---|---|---|---:|---:|---|---:|---:|\n")
    for name, plan, st in rows:
        r = [fmt([s.reach.get(d, math.inf) for s in st]) for d in range(1, 6)]
        e20 = statistics.median(s.earned_at.get(20, 0) for s in st)
        e40 = statistics.median(s.earned_at.get(40, 0) for s in st)
        mx = fmt([s.maxed_at or math.inf for s in st])
        sp = statistics.median(s.skin_spent for s in st)
        sr = statistics.median(s.skin_rolls for s in st)
        out.write(f"| {name} | " + " | ".join(r) + f" | {e20:,.0f} | {e40:,.0f} | {mx} | {sp:,.0f} | {sr:.0f} |\n")
    out.write("\n")
    for name, plan, st in rows:
        if not plan:
            continue
        out.write(f"**{name}**：各套集齐时间（中位 / P75 / 60 分钟内集齐比例）\n\n| 套装 | 效果 | 中位 | P75 | 60 分钟内集齐 |\n|---|---|---|---|---:|\n")
        for d in sorted(plan):
            xs = [s.set_done.get(d, math.inf) for s in st]
            ok = sum(x < math.inf for x in xs) / len(xs)
            out.write(f"| {PL_CN[d]}套 | {EFFECTS[plan[d]][0]} | {fmt(xs)} | {fmt(xs, .75)} | {ok:.0%} |\n")
        out.write("\n")


def main():
    out = sys.stdout
    out.write("# 星球套装 · 加成效果模拟（12-09）\n\n")
    out.write(f"参数：每次 Roll 每部位每台掉套装件 {P_SKIN:.0%}；收入的 {SKIN_SHARE:.0%} 留给套装；每件价格 "
              + "、".join(f"{PL_CN[d]} {v:,}" for d, v in SET_PRICE.items()) + f"；2 件金币 +{TWO_PIECE_COIN:.0%}。\n\n")
    effect_table(out)
    plan_a = {1: "flyby", 2: "shard", 3: "window", 4: "fever", 5: "catch"}
    plan_c = {d: "coin" for d in range(1, 6)}
    plan_n = {d: "none" for d in range(1, 6)}
    pacing(out, [("没有套装（现行）", None), ("套装只给外观（0 加成）", plan_n),
                 ("每套 4 件金币 +15%", plan_c), ("各套专属效果（建议）", plan_a)], 200)


if __name__ == "__main__":
    main()
