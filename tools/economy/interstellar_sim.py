"""
星间飞行互动 · 经济和时长模拟（12-13，逻辑）

用法：python tools/economy/interstellar_sim.py --runs 300
      输出贴在 tools/economy/interstellar_report.md 的「结论」之后（结论是手写的）

建在 m2_economy.py 之上（import，不改主脚本），方案见 docs/D1_星间飞行互动_设计方案.md 第 9、10 节（制作人 12-13 定）：
- A 弹弓：只用在掠过门。判定沿用掠过门（同一次判定决定金币、连击和缩短）：PERFECT 下一段 −35%，GREAT（= 方案里的 GOOD）−10%，
  OK / MISS 不变。服务器航段时刻真的缩短（单趟时长、每分钟收入都按缩短后算）。只缩没有小行星的段。
- B 小行星带：火星之后的每一段（火星 → 木星起的星间跳段和到目的地的转场）。矿石 = 目的地每圈基础 × 鼻锥倍率 × 0.08，
  每趟最多计 12 颗；土星航线起每段 1/8 出一颗金矿石（点 2 下，× 5，每趟最多 1 颗）；木星套装 4 件矿石 +50%。
  坠毁只拿保底，矿石和碎片一样不算。
- C 补给舱：第 2 或第 3 趟保底一次，之后每趟 1/6；奖励池 金币 60%（这趟收入 × 30%）/ 幸运药水 25%（3 分钟幸运 × 1.25，
  和星鲲药水同一计时，续上）/ 免费 Roll 10% / 套装件机会 5%（后两项不进金币模型，只计次数）。
- 注意（12-13 晚）：m2_economy.py 的每圈基础已按制作人定下调 7%（93 / 186 / … / 2976）。interstellar_report.md 里的数字是
  下调前（100 / 200 / … / 3200）跑的，「现状」= 下调前；现在再跑，CUT 是在已下调的基础上再降。
- 经济：每圈基础金币 × (1 − CUT)，掠过门、入轨门、绕圈、碎片、矿石都跟着降；回收支架的固定奖金不降。
"""
import argparse
import math
import os
import random
import statistics
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import m2_economy as E  # noqa: E402

PLANETS0 = list(E.PLANETS)
PL_CN = [p[1] for p in PLANETS0]

# ---------------------------------------------------------------- 互动参数
SLING = {"PERFECT": .35, "GREAT": .10, "OK": 0, "MISS": 0}
# 弹弓判定分布：估计 = 现有掠过门（P_GATE，尾翼窗口照常放大 PERFECT）；保守 = 新手感要重新学，PERFECT 少一截
GATE_EST = dict(E.P_GATE)
GATE_CONS = {"PERFECT": .20, "GREAT": .35, "OK": .20, "MISS": .25}
ORE = .08
ORE_CAP = 12
GOLD_P, GOLD_MULT = 1 / 8, 5
JUPITER_SET_ORE = 1.5
P_ROCK = {"est": .65, "cons": .50}  # 每颗小行星敲中的概率（碎片现在是 0.5；小行星更大、能划，估 0.65）
P_GOLD = {"est": .60, "cons": .45}  # 金矿石要点 2 下
ROCK_GAP = .75  # 每颗小行星约占 0.75 s 屏幕时间（6–10 颗 ≈ 4.5–7.5 s）
POD_P, POD_OPEN = 1 / 6, .9
POD_POOL = [(.60, "coins"), (.25, "potion"), (.10, "roll"), (.05, "set")]
POD_COINS, POTION_T, POTION_LUCK = .30, 180, 1.25


class Cfg:
    def __init__(self, name, A=False, B=None, C=False, cut=0.0, skill="est"):
        self.name, self.A, self.B, self.C, self.cut, self.skill = name, A, B, C, cut, skill

    def __repr__(self):
        return self.name


# B 的两种排法
#   ("seg", T)：方案原文，火星之后每一段都至少 T 秒（真实时间，不随发动机变短），每段 round(T / 0.75) 颗
#   ("trip", {目的地: 颗数})：按趟分配，一趟的小行星总数平均分到各段，每段至少「颗数 × 0.75 s」
TRIP_ROCKS = {2: 8, 3: 10, 4: 12, 5: 13}  # 海王星 13：最长一趟正好不超 40 s


def belt_segments(dest):
    return [k for k in range(dest) if k >= 1]


def seg_plan(cfg, dest, speed):
    """返回 [(段号, 基础真实时长, 是否小行星段, 这段的小行星数, 拉长后真实时长)]。"""
    pl = E.PLANETS[dest]
    out = []
    belts = belt_segments(dest) if cfg.B else []
    for k in range(dest):
        base = (E.HOPS[k] if k < dest - 1 else pl[5]) / speed
        if k in belts:
            kind, val = cfg.B
            if kind == "seg":
                n = round(val / ROCK_GAP)
                L = max(base, val)
            else:
                n = TRIP_ROCKS[dest] / len(belts)
                L = max(base, n * ROCK_GAP)
            out.append((k, base, True, n, L))
        else:
            out.append((k, base, False, 0, base))
    return out


def trip_time(cfg, p, grades):
    """单趟真实时长（含着陆）。grades = 各掠过门判定（弹弓）。"""
    d, s = p["dest"], p["speed"]
    if d == 0:
        return p["duration"]
    pl = E.PLANETS[d]
    t = E.ASCENT / s + d * E.FLYBY / s + p["laps"] * pl[4] / s + (pl[5] + 1.0) / s + E.LAND
    for k, base, belt, _n, L in seg_plan(cfg, d, s):
        if belt:
            t += L
        else:
            t += base * (1 - (SLING[grades[k]] if cfg.A else 0))
    return t


def set_cut(cut):
    E.PLANETS = [(a, b, c, d * (1 - cut), e, f, g) for a, b, c, d, e, f, g in PLANETS0]
    E.ALL = [E.perf(eq) for eq in E.itertools.product(range(5), repeat=4)]


class IP(E.Player):
    cfg = Cfg("现状")

    def __init__(self, rng):
        self.potion_until = -1
        self.pod_next = 2 + (rng.random() < .5)  # 新玩家第 2 或第 3 趟保底
        self.pods = {"coins": 0, "potion": 0, "roll": 0, "set": 0, "seen": 0}
        self.ore_sum = self.pod_sum = 0
        self.saved = 0  # 弹弓省下的秒数
        self.belt_extra = 0  # 小行星带多出来的秒数
        self.jset = False
        super().__init__(rng)

    def luck(self):
        base = super().luck()
        return base * POTION_LUCK if self.t < self.potion_until else base

    def fly(self):
        cfg = self.cfg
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
        ign = E.pick(rng, E.P_IGN)[1]
        chain, fever, total, base = 0, False, 0, 0

        def weights(dist):
            pp = min(.6, dist["PERFECT"] * p["window"] / 0.24)
            return [pp, dist["GREAT"] - (pp - dist["PERFECT"]), dist["OK"], dist["MISS"]]

        w_lap = weights(E.P_GATE)
        w_fly = weights(GATE_CONS if (cfg.A and cfg.skill == "cons") else E.P_GATE)
        grades = []
        for k in range(d):  # 掠过门（A 打开时就是弹弓）
            g = rng.choices(list(E.P_GATE), weights=w_fly)[0]
            grades.append(g)
            total += E.PLANETS[k][3] * p["coin"] * ign * E.GATE_MULT[g] * (2 if fever else 1)
            base += E.PLANETS[k][3] * p["coin"]
            chain = chain + 1 if g == "PERFECT" else 0
            fever = chain >= 2
            self.flyby_fever += fever
        if d > 0:  # 入轨门
            g = rng.choices(list(E.P_GATE), weights=w_lap)[0]
            total += pl[3] * p["coin"] * ign * E.GATE_MULT[g] * (2 if fever else 1)
            base += pl[3] * p["coin"]
            chain = chain + 1 if g == "PERFECT" else 0
            fever = chain >= 2
        for i in range(p["laps"]):
            shards = sum(rng.random() < E.P_SHARD for _ in range(2))
            g = rng.choices(list(E.P_GATE), weights=w_lap)[0]
            self.lap_fever += fever
            self.lap_count += 1
            lap = pl[3] * p["coin"] * (1 + .5 * i) * ign * E.GATE_MULT[g] * (1 + .25 * shards) * (2 if fever else 1)
            total += lap + shards * pl[3] * .5 * p["coin"]
            base += pl[3] * p["coin"] * (1 + .5 * i)
            chain = chain + 1 if g == "PERFECT" else 0
            fever = chain >= 2
        # B 小行星带
        ore = 0
        if cfg.B and d >= 2:
            sk = cfg.skill
            hits, gold = 0, False
            for _k, _b, belt, n, _L in seg_plan(cfg, d, p["speed"]):
                if not belt:
                    continue
                whole = int(n) + (rng.random() < n - int(n))
                hits += sum(rng.random() < P_ROCK[sk] for _ in range(whole))
                if d >= 3 and not gold and rng.random() < GOLD_P and rng.random() < P_GOLD[sk]:
                    gold = True
            per = pl[3] * p["coin"] * ORE * (JUPITER_SET_ORE if self.jupiter_set() else 1)
            ore = per * (min(hits, ORE_CAP) + (GOLD_MULT if gold else 0))
            total += ore
        catch = E.pick(rng, E.P_CATCH)[1]
        br = E.BRACKET[self.bracket]
        if catch == 0 and E.CRASH_FLOOR_ONLY:
            self.crashes += 1
            self.crash_ratio.append(base / max(1, total + br[1] + br[4] * total))
            total, ore = base, 0
        else:
            total += (br[1] + br[4] * total) * max(catch, .5)
        total *= self.coin_mult()
        self.ore_sum += ore * self.coin_mult()
        dur = trip_time(cfg, p, grades)
        no_a = trip_time(Cfg("", B=cfg.B), p, grades)
        self.saved += no_a - dur
        self.belt_extra += no_a - trip_time(Cfg("plain"), p, grades)
        self.t += dur + E.T_CYCLE
        self.flights += 1
        self.earn(total)
        self.last_income = total
        # C 补给舱（这趟收入算完以后开：金币 = 这趟收入 × 30%）
        if cfg.C and self.flights >= 2 and (self.flights == self.pod_next or (self.flights > self.pod_next and rng.random() < POD_P)):
            self.pods["seen"] += 1
            if rng.random() < POD_OPEN:
                kind = E.pick(rng, POD_POOL)[1]
                self.pods[kind] += 1
                if kind == "coins":
                    c = total * POD_COINS
                    self.pod_sum += c
                    self.earn(c)
                elif kind == "potion":
                    self.potion_until = max(self.potion_until, self.t) + POTION_T
        if d > self.max_dest:
            for dd in range(self.max_dest + 1, d + 1):
                self.reach[dd] = self.t
            self.max_dest = d
        if self.t >= self.next_event:
            if self.next_event == E.EVENT_FIRST or rng.random() < E.EVENT_JOIN:
                self.earn(E.EVENT_ORBS * 1.5 * pl[3] * self.coin_mult())
            self.next_event += E.EVENT_EVERY
        return total

    def jupiter_set(self):
        if not E.SETS_SIM:
            return False
        n = sum(1 for dd, _s in self.sz["own"] if dd == 2)
        if n >= 4 and not self.jset:
            self.jset = self.t
        return n >= 4


def run(cfg, runs, seed, minutes=60, sets=None):
    set_cut(cfg.cut)
    E.SETS_SIM = sets
    IP.cfg = cfg
    rng = random.Random(seed)
    st = []
    for _ in range(runs):
        pl = IP(random.Random(rng.random()))
        while pl.t < minutes * 60:
            pl.fly()
            pl.shop()
            if pl.bought.get("neptune_egg", 0) > 0 and "首个海王星蛋" not in pl.done_at:
                pl.done_at["首个海王星蛋"] = pl.t
        st.append(pl)
    set_cut(0)
    E.SETS_SIM = None
    return st


def summary(st):
    reach = {d: E.pct([s.reach.get(d, math.inf) for s in st], .5) for d in range(1, 6)}
    nep_ok = sum(s.reach.get(5, math.inf) < math.inf for s in st) / len(st)
    return {
        "reach": reach,
        "nep_ok": nep_ok,
        "e20": statistics.median(s.earned_at.get(20, 0) for s in st),
        "e40": statistics.median(s.earned_at.get(40, 0) for s in st),
        "e60": statistics.median(s.earned for s in st),
        "egg": E.pct([s.done_at.get("首个海王星蛋", math.inf) for s in st], .5),
        "flights": statistics.median(s.flights for s in st),
        "ore": statistics.median(s.ore_sum / max(1, s.earned) for s in st),
        "pod": statistics.median(s.pod_sum / max(1, s.earned) for s in st),
        "pods": statistics.median(s.pods["seen"] for s in st),
        "saved": statistics.median(s.saved for s in st),
        "belt": statistics.median(s.belt_extra for s in st),
    }


# ---------------------------------------------------------------- 固定配装的稳态（每分钟收入、单趟时长）
STAGES = [  # (名称, 组合, 支架档, 机器人金币加成)
    ("火星", (1, 1, 1, 0), 1, 0.10),
    ("木星", (1, 1, 2, 0), 2, 0.25),
    ("土星", (1, 2, 3, 0), 3, 0.35),
    ("天王星", (1, 3, 3, 3), 3, 0.45),
    ("海王星", (1, 3, 4, 0), 4, 0.60),
    ("终局", (4, 4, 4, 0), 5, 1.00),
]


def steady(cfg, eq, bracket, robot, n=4000, seed=7):
    set_cut(cfg.cut)
    IP.cfg = cfg
    pl = IP(random.Random(seed))
    pl.eq, pl.bracket, pl.robots, pl.next_event = eq, bracket, [(robot, 0)], math.inf
    pl.max_dest = 5
    pl.flights = 10
    pl.pod_next = 0
    t0, e0, durs = pl.t, pl.earned, []
    for _ in range(n):
        a = pl.t
        pl.fly()
        durs.append(pl.t - a - E.T_CYCLE)
    set_cut(0)
    return (pl.earned - e0) / (pl.t - t0) * 60, statistics.mean(durs), min(durs), max(durs)


def worst_time(cfg, dest):
    """这颗星所有能到的组合里最长的单趟（弹弓全 MISS）。"""
    best = None
    for p in E.ALL:
        if p["route"] == "orbit" and p["dest"] == dest:
            t = trip_time(cfg, p, ["MISS"] * dest)
            if best is None or t > best[0]:
                best = (t, p)
    return best


def main():
    global JUPITER_SET_ORE
    ap = argparse.ArgumentParser()
    ap.add_argument("--runs", type=int, default=200)
    ap.add_argument("--seed", type=int, default=100)
    a = ap.parse_args()
    out = sys.stdout
    R, S = a.runs, a.seed

    # 自检：互动全关时，时长和主脚本一致
    for p in E.ALL:
        if p["route"] == "orbit":
            assert abs(trip_time(Cfg("x"), p, ["MISS"] * p["dest"]) - p["duration"]) < 1e-9

    B_SEG6, B_SEG7, B_SEG8, B_TRIP = ("seg", 6.0), ("seg", 7.0), ("seg", 8.0), ("trip", TRIP_ROCKS)
    base_cfg = Cfg("现状")

    # ---- 1. 单趟时长
    out.write("## 1. 单趟时长（真实秒，含着陆；弹弓按判定分布取平均）\n\n")
    out.write("代表配装见第 4 节。「A 全 PERFECT」= 每道掠过门都打出 PERFECT 的下限。\n\n")
    out.write("| 阶段 | 配装速度 | 现状 | A（期望） | A 全 PERFECT | A + B 原文 6 s | A + B 原文 7 s | A + B 原文 8 s | A + B 按趟分配（推荐） |\n|---|---:|---:|---:|---:|---:|---:|---:|---:|\n")
    for name, eq, br, rb in STAGES:
        p = E.perf(eq)
        row = [name, f"{p['speed']:.2f}x"]
        cols = [(base_cfg, None), (Cfg("A", A=True), None), (Cfg("A", A=True), "PERFECT"),
                (Cfg("", A=True, B=B_SEG6), None), (Cfg("", A=True, B=B_SEG7), None), (Cfg("", A=True, B=B_SEG8), None),
                (Cfg("", A=True, B=B_TRIP), None)]
        for cfg, force in cols:
            if force:
                row.append(f"{trip_time(cfg, p, [force] * p['dest']):.1f}")
            else:
                row.append(f"{steady(cfg, eq, br, rb, n=1500)[1]:.1f}")
        out.write("| " + " | ".join(row) + f" |\n")

    out.write("\n### 弹弓省下的时间（每段，1 倍速 / 2 倍速）\n\n| 段 | 基础 | PERFECT −35% | GREAT −10% |\n|---|---:|---:|---:|\n")
    segs = [("月 → 火（火星航线，转场）", PLANETS0[1][5]), ("月 → 火（更远航线，跳段）", E.HOPS[0]), ("火 → 木（只有 A + C 时）", E.HOPS[1]),
            ("土 → 天（只有 A + C 时）", E.HOPS[3])]
    for nm, b in segs:
        out.write(f"| {nm} | {b:.2f} / {b/2:.2f} s | −{b*.35:.2f} / −{b*.35/2:.2f} s | −{b*.10:.2f} / −{b*.10/2:.2f} s |\n")

    # ---- 2. 海王星 40 s 上限
    out.write("\n## 2. 海王星单趟 40 s 上限（所有能到海王星的组合里最长的一趟，弹弓全 MISS）\n\n| 方案 | 最长单趟 | 超出 | 最长那趟的小行星带合计 |\n|---|---:|---:|---:|\n")
    for nm, cfg in [("现状", base_cfg), ("A + C", Cfg("", A=True, C=True)), ("A + B 原文：每段 ≥ 6 s", Cfg("", A=True, B=B_SEG6)),
                    ("A + B 原文：每段 ≥ 7 s", Cfg("", A=True, B=B_SEG7)), ("A + B 原文：每段 ≥ 8 s", Cfg("", A=True, B=B_SEG8)),
                    ("A + B 按趟分配（推荐）", Cfg("", A=True, B=B_TRIP))]:
        t, p = worst_time(cfg, 5)
        belt = sum(L for _k, _b, bl, _n, L in seg_plan(cfg, 5, p["speed"]) if bl) if cfg.B else 0
        out.write(f"| {nm} | {t:.1f} s | {max(0, t - 40):+.1f} s | {belt:.1f} s |\n")
    out.write("\n各星最长单趟（弹弓全 MISS）：\n\n| 星 | 现状 | 原文 6 s | 按趟分配（推荐） |\n|---|---:|---:|---:|\n")
    for dd in range(1, 6):
        out.write(f"| {PL_CN[dd]} | {worst_time(base_cfg, dd)[0]:.1f} | {worst_time(Cfg('', A=True, B=B_SEG6), dd)[0]:.1f} | {worst_time(Cfg('', A=True, B=B_TRIP), dd)[0]:.1f} |\n")
    t0, p0 = worst_time(base_cfg, 5)
    s = p0["speed"]
    parts = {
        "上升": E.ASCENT / s, "掠过窗口 × 5": 5 * E.FLYBY / s, "月 → 火跳段": E.HOPS[0] / s,
        "火星之后 4 段": (sum(E.HOPS[1:4]) + PLANETS0[5][5]) / s, "绕圈 × %d" % p0["laps"]: p0["laps"] * PLANETS0[5][4] / s,
        "返航": (PLANETS0[5][5] + 1) / s, "着陆": E.LAND,
    }
    out.write(f"\n现状最长一趟（{E.eq_name(p0['eq'])}，速度 {s}x）的构成：" + "，".join(f"{k} {v:.1f}" for k, v in parts.items()) + f"，合计 {t0:.1f} s。\n")

    # ---- 3. 经济：三档 + 基础下调搜索
    out.write(f"\n## 3. 经济对比（新玩家 60 分钟，{R} 次，同一组随机种子；中位数）\n\n")
    out.write("每分钟收入 = 60 分钟累计 ÷ 60。首达 = 中位时刻。「互动占比」= 矿石 / 补给舱金币占 60 分钟累计收入。\n\n")
    out.write("| 档 | 判定 | 基础下调 | 每分钟收入 | 20 分累计 | 60 分累计 | 火星 | 木星 | 土星 | 天王星 | 海王星 | 60 分内到海王星 | 首个海王星蛋 | 飞行次数 | 弹弓省时 | 小行星带多用 | 矿石占比 | 补给舱金币占比 |\n"
              "|---|---|---:|---:|---:|---:|---|---|---|---|---|---:|---|---:|---:|---:|---:|---:|\n")
    rows = [Cfg("现状")]
    for cut in (0, .03, .05, .07):
        rows.append(Cfg("只有 A + C", A=True, C=True, cut=cut))
    rows.append(Cfg("只有 A + C", A=True, C=True, cut=.05, skill="cons"))
    for cut in (0, .03, .05, .07, .10):
        rows.append(Cfg("A + B + C（按趟分配）", A=True, B=B_TRIP, C=True, cut=cut))
    rows.append(Cfg("A + B + C（按趟分配）", A=True, B=B_TRIP, C=True, cut=.05, skill="cons"))
    rows.append(Cfg("A + B + C（原文 6 s，放宽上限）", A=True, B=B_SEG6, C=True, cut=.05))
    res = {}
    for cfg in rows:
        sm = summary(run(cfg, R, S))
        res[(cfg.name, cfg.cut, cfg.skill)] = sm
        rc = [E.fmt_t(sm["reach"][d]) for d in range(1, 6)]
        out.write(f"| {cfg.name} | {'保守' if cfg.skill == 'cons' else '估计'} | {cfg.cut:.0%} | {sm['e60']/60:,.0f} | {sm['e20']:,.0f} | {sm['e60']:,.0f} | "
                  + " | ".join(rc) + f" | {sm['nep_ok']:.0%} | {E.fmt_t(sm['egg'])} | {sm['flights']:.0f} | {sm['saved']:.0f} s | {sm['belt']:.0f} s"
                  f" | {sm['ore']:.1%} | {sm['pod']:.1%} |\n")
        out.flush()

    # ---- 4. 稳态每分钟收入
    out.write("\n## 4. 固定配装的稳态每分钟收入（4000 趟平均，不含星鲲；括号里是和现状比）\n\n")
    out.write("| 阶段 | 配装 | 现状 | A + C（−5%） | A + B + C 按趟（−5%） | A + B + C 原文 6 s（−5%） |\n|---|---|---:|---:|---:|---:|\n")
    for name, eq, br, rb in STAGES:
        base_v = steady(base_cfg, eq, br, rb)[0]
        cells = []
        for cfg in (Cfg("", A=True, C=True, cut=.05), Cfg("", A=True, B=B_TRIP, C=True, cut=.05), Cfg("", A=True, B=B_SEG6, C=True, cut=.05)):
            v = steady(cfg, eq, br, rb)[0]
            cells.append(f"{v:,.0f}（{v/base_v-1:+.1%}）")
        out.write(f"| {name} | {E.eq_name(eq)} | {base_v:,.0f} | " + " | ".join(cells) + " |\n")

    # 放宽上限要让收入不掉，矿石要值多少
    global ORE, ORE_CAP
    out.write("\n### 解法 1（原文 6 s、放宽上限）收入要持平，矿石单价要提到多少（−5%，稳态每分钟收入和现状比）\n\n| 矿石单价 | 每趟上限 | 木星 | 土星 | 天王星 | 海王星 | 终局 |\n|---:|---:|---:|---:|---:|---:|---:|\n")
    bases = [steady(base_cfg, eq, br, rb, n=2000)[0] for _n, eq, br, rb in STAGES[1:]]
    for ore, cap in ((.08, 12), (.15, 12), (.15, 20), (.25, 20)):
        ORE, ORE_CAP = ore, cap
        vs = [steady(Cfg("", A=True, B=B_SEG6, C=True, cut=.05), eq, br, rb, n=2000)[0] for _n, eq, br, rb in STAGES[1:]]
        out.write(f"| × {ore:g} | {cap} | " + " | ".join(f"{v/b-1:+.1%}" for v, b in zip(vs, bases)) + " |\n")
    ORE, ORE_CAP = .08, 12

    # ---- 5. 木星套装 4 件 +50% 矿石
    out.write("\n## 5. 木星套装 4 件「小行星掉落 +50%」（套装定稿：顶替部件、加成相加；A + B + C 按趟、−5%）\n\n")
    st = run(Cfg("A + B + C", A=True, B=B_TRIP, C=True, cut=.05), R, S, sets={"layout": "replace", "stack": "add"})
    got = [s.jset for s in st if s.jset]
    out.write(f"- 60 分钟内集齐木星 4 件：{len(got)/len(st):.0%}（集齐时刻中位 {E.fmt_t(statistics.median(got)) if got else '—'}）。\n")
    for name, eq, br, rb in STAGES[1:]:
        cfg = Cfg("", A=True, B=B_TRIP, C=True, cut=.05)
        set_cut(.05)
        IP.cfg = cfg
        E.SETS_SIM = {"layout": "replace", "stack": "add"}
        vals = []
        for mult in (1.0, 1.5):
            JUPITER_SET_ORE = mult
            own = {(2, s_) for s_ in E.SLOTS}
            pl = IP(random.Random(7))
            pl.eq, pl.bracket, pl.robots, pl.next_event, pl.max_dest, pl.flights, pl.pod_next = eq, br, [(rb, 0)], math.inf, 5, 10, 0
            pl.sz["own"] = own
            e0, t0_ = pl.earned, pl.t
            for _ in range(3000):
                pl.fly()
            vals.append((pl.earned - e0) / (pl.t - t0_))
        JUPITER_SET_ORE = 1.5
        E.SETS_SIM = None
        set_cut(0)
        out.write(f"- {name}阶段：戴着木星 4 件，矿石 +50% 让每分钟收入 {vals[1]/vals[0]-1:+.1%}。\n")


if __name__ == "__main__":
    main()
