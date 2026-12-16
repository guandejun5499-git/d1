"""
Orbit Roll · Milestone 2 经济模拟

用法：python tools/economy/m2_economy.py [--runs 400] [--seed 1] > tools/economy/m2_economy_report.md
      python tools/economy/m2_economy.py --dump-json out.json   # 导出 625 种组合，给 Studio 里的 Rules.performance 对照（T10）

- 第 1 部分：静态表（5 档部件性能、6 星航线、625 种组合里每颗星的最便宜组合、图鉴火箭型号可行性）
- 第 2 部分：蒙特卡洛模拟一个新玩家的前 20 分钟（Roll / 购买 / 组装 / 飞行 / 升级 / 抽蛋 / 事件）
  输出每颗星的首次到达时间分位数、飞行次数、金币去向。

所有数值都在文件顶部的常量里，调数值只改这里；规则和 studio/shared/logic/Rules.lua 的公式一致（直飞版）。
"""
import argparse
import itertools
import json
import math
import random
import statistics
import sys

# ---------------------------------------------------------------- 部件（第 1–3 档沿用现行数值，第 4–5 档新增）
SLOTS = ["nose", "tank", "engine", "fins"]
SLOT_CN = {"nose": "鼻锥", "tank": "燃料舱", "engine": "发动机", "fins": "尾翼"}
TIER_CN = ["基础", "高级", "精英", "史诗", "传说"]
# 鼻锥 (质量, 阻力, 金币倍率)
NOSE = [(1.0, 1.0, 1.0), (0.6, 0.7, 1.3), (1.8, 0.9, 2.2), (0.8, 0.5, 1.8), (1.4, 0.35, 3.2)]
# 燃料舱 (质量, 燃料)
TANK = [(1.0, 3), (1.6, 6), (2.6, 10), (3.0, 15), (3.6, 22)]
# 发动机 (质量, 推力, 效率, 速度)
ENGINE = [(1.2, 14, 1.0, 1.0), (1.6, 22, 1.05, 1.3), (1.4, 20, 1.35, 1.5), (1.9, 36, 1.65, 1.75), (2.1, 52, 2.0, 2.0)]
# 尾翼 (质量, 稳定, PERFECT 窗口 s)
FINS = [(0.4, 1.0, 0.24), (0.5, 1.3, 0.28), (0.8, 1.7, 0.33), (0.5, 3.0, 0.36), (0.55, 4.0, 0.40)]
NAMES = {
    "nose": ["基础鼻锥", "气动鼻锥", "黄金鼻锥", "流星鼻锥", "王冠鼻锥"],
    "tank": ["基础燃料舱", "大燃料舱", "巨型燃料舱", "冷凝燃料舱", "反物质燃料舱"],
    "engine": ["基础发动机", "涡轮发动机", "等离子发动机", "离子发动机", "曲率发动机"],
    "fins": ["基础尾翼", "后掠尾翼", "栅格尾翼", "鳍刃尾翼", "星翼尾翼"],
}
# 价格（金币）；第 1 档不出售、不限量
PRICE = {
    "nose": [0, 400, 1500, 4000, 15000],
    "tank": [0, 500, 1800, 5000, 18000],
    "engine": [0, 600, 2200, 5600, 21000],
    "fins": [0, 300, 1000, 3200, 10500],
}

# ---------------------------------------------------------------- 星球与直飞航线
# 12-13 制作人定：火星起每圈基础金币下调 7%（200 / 400 / 800 / 1600 / 3200 → 186 / 372 / 744 / 1488 / 2976），月球保持 100（12-14），和 Economy.lua 一致
#            名称      Δv门槛  每圈基础  一圈时长  转场(去)  多一圈所需Δv
PLANETS = [
    ("moon",    "月球",   270,   100,   6.0,  0.0,  120),
    ("mars",    "火星",   600,   186,   7.0,  3.6,  150),
    ("jupiter", "木星",   900,   372,   8.0,  4.8,  220),
    ("saturn",  "土星",  1350,   744,   9.0,  5.4,  220),
    ("uranus",  "天王星", 1780,  1488,   9.0,  6.0,  200),
    ("neptune", "海王星", 2200,  2976,   9.0,  6.6,  200),  # 12-03 方案 C：一圈 10 → 9 s
]
ASCENT, FLYBY, LAND = 3.6, 2.0, 2.6  # FLYBY 掠过窗口：12-02 用户实飞后 1.2 → 2.0
HOPS = [2.02, 4.83, 5.03, 7.91, 6.70]  # 星间航行段：相邻两道掠过门之间（月→火 … 天王→海），12-03 星系拉开 v2 方案 C = 距离 ÷ 400，不封顶
FLYBY_GATES = True  # 途经星各一道掠过门，连击跨星累计
FLYBY_COINS = True  # 掠过门给金币（11-30 用户确认）
ENTRY_GATE = True  # 12-02 用户定：外层星（火星起）转场飞进目的地时穿过的入轨门也判定，金币 = 目的地每圈基础（无圈序、无碎片），计连击
MOON_RETURN = 4.2
OUTER_MIN_LAPS, OUTER_MAX_LAPS = 2, 3
MOON_MAX_LAPS = 3  # 火星门槛 600 以下最多就是 3 圈


def perf(eq):
    """eq = (nose, tank, engine, fins)，档次 0–4。返回性能和航线。"""
    n, t, e, f = NOSE[eq[0]], TANK[eq[1]], ENGINE[eq[2]], FINS[eq[3]]
    dry = n[0] + t[0] + e[0] + f[0]
    wet = dry + t[1]
    twr = e[1] / wet
    p = {"eq": eq, "twr": twr, "speed": e[3], "coin": n[2], "window": f[2], "dv": None, "dest": None, "laps": 0}
    if twr < 1:
        p["route"] = "ground"
        return p
    dv = 1000 * e[2] * math.log(wet / dry) - 300 / twr - 100 * n[1] - 80 / f[1]
    p["dv"] = dv
    if dv < PLANETS[0][2]:
        p["route"] = "suborbital"
        return p
    dest = max(i for i, pl in enumerate(PLANETS) if dv >= pl[2])
    pl = PLANETS[dest]
    if dest == 0:
        laps = min(MOON_MAX_LAPS, math.floor((dv - 150) / 120))
    else:
        laps = min(OUTER_MAX_LAPS, OUTER_MIN_LAPS + math.floor((dv - pl[2]) / pl[6]))
    p.update(route="orbit", dest=dest, laps=laps)
    # 单趟时长：上升 + 途经掠过 + 转场 + 绕圈 + 返航，全部 ÷ 速度；着陆固定
    if dest == 0:
        t_fly = ASCENT + laps * pl[4] + MOON_RETURN
    else:
        t_fly = ASCENT + FLYBY * dest + sum(HOPS[:max(0, dest - 1)]) + pl[5] + laps * pl[4] + pl[5] + 1.0  # 途经月球 … 上一颗星各掠过一次，之间各一段星间转场
    p["duration"] = t_fly / e[3] + LAND
    # 不含技巧的绕行金币（圈序号从 0 起，只算目的地）
    p["base_coins"] = sum(pl[3] * n[2] * (1 + 0.5 * i) for i in range(laps))
    return p


ALL = [perf(eq) for eq in itertools.product(range(5), repeat=4)]


def cost(eq):
    return sum(PRICE[s][eq[i]] for i, s in enumerate(SLOTS))


# ---------------------------------------------------------------- 回收支架、幸运、点位、机器人
#           名称        固定奖金  完美窗口  升到下一级  绕行金币分成
BRACKET = [("基础支架", 100, 0.16, 300, 0), ("液压支架", 250, 0.22, 1500, .05), ("重型支架", 550, 0.28, 4000, .10),
           ("星辉支架", 1100, 0.36, 20000, .15), ("极光支架", 3000, 0.42, 300000, .20), ("星环支架", 9000, 0.48, None, .25)]
LUCK = [(1.0, 800), (1.25, 5000), (1.5, 20000), (2.0, 100000), (2.5, 1000000), (3.0, None)]  # (倍率, 升到下一级)
ROLLS = [(1, 5000), (2, 500000), (3, None)]  # (每部位台数, 升到下一级)；第 4 台是 Robux
BASE_WEIGHT = [49.7, 32, 13, 4.5, 0.8]  # 第 1–5 档基础权重（%）；幸运乘在第 3–5 档（12-11 制作人定，经济数值表 v3.5）
PITY = 10  # 连续 10 次没出精英及以上 → 必出精英及以上

# 蛋：(名称, 解锁星球序号, 单抽价格, [(稀有度, 概率, 金币加成, 幸运加成)])
EGGS = [
    ("月球蛋", 0, 200, [("普通", .60, .05, 0), ("稀有", .28, .10, 0), ("史诗", .10, .15, .10), ("传说", .02, .25, .25)]),
    ("木星蛋", 2, 10000, [("普通", .60, .08, 0), ("稀有", .28, .15, 0), ("史诗", .10, .25, .20), ("传说", .02, .40, .50)]),
    ("海王星蛋", 5, 300000, [("普通", .60, .15, 0), ("稀有", .28, .25, 0), ("史诗", .10, .40, .30), ("传说", .02, .60, .75)]),
]

# ---------------------------------------------------------------- 新玩家行为参数
P_GATE = {"PERFECT": .35, "GREAT": .35, "OK": .15, "MISS": .15}
GATE_MULT = {"PERFECT": 2, "GREAT": 1.5, "OK": 1.2, "MISS": 1}
P_IGN = [(.40, 1.25), (.40, 1.10), (.20, 1.0)]
P_SHARD = .5  # 每颗碎片点中概率
P_CATCH = [(.35, 2.0), (.35, 1.4), (.25, 1.0), (.05, 0)]  # 0 = 坠毁
# 坠毁（11-30 用户决定，去掉公用维修无人机）：只拿保底 = 预览上的基础金币（绕圈 + 掠过门，含鼻锥和圈序），
# 点火、过门判定、碎片、狂热、回收奖金都不算；机器人 / 图鉴的永久加成照算
CRASH_FLOOR_ONLY = True
FIRST_EGG_GUIDED = True  # 首航后引导抽第一个月球蛋（首航收入正好 200）
T_TUTORIAL = 100  # 首航结束的时刻（s）
T_CYCLE = 20  # 每趟固定开销：结算领取、走到台边、蓄力
T_ROLL, T_BUY, T_ASSEMBLE, T_SIDE = 2.2, 3.0, 22.0, 8.0
ROLL_CAP = 15  # 一次购物最多连按 Roll 的次数
SIDE_SHARE = .35  # 每趟收入里留给升级 / 抽蛋的比例
# D 阶段合成（12-12）：5 件相同 → 1 件高一级（原版 → 闪光 → 超级闪光）；合成费 = 原版买价 P × 倍数（Economy.SHINY.mergeFee）。
# 只在 --fuse 时打开（默认报告不变）。行为假设「中度合成玩家」：每趟收入先拿 FUSE_SHARE 存进合成钱包，用它在部件台上买
# 自己正装着的部件的同款（高级起，挑最便宜的那个部位，先把 4 个部位都做成闪光，再冲超级闪光），凑够 5 件就合；
# 买同款要按 Roll 等它出现（按幸运和台数算期望次数，花时间）。套装件、图鉴闪光卡、卖掉旧同款都不算。
FUSE_MERGE = 5
FUSE_FEE = None  # (合闪光倍数, 合超级闪光倍数)；None = 不合成
FUSE_OPTIONS = [(1, 5), (.5, 3.5)]  # 草案 {1, 5}×P / 备选「买价差」{0.5, 3.5}×P，待制作人定
FUSE_SHARE = .10
FUSE_MAX_PRESSES = 10  # 同款平均要按超过这么多次 Roll 才出一件（约 22 秒）的部件不去凑（不封顶时 60 分钟里约 21 分钟耗在等传说同款）
SHINY_BONUS = (0, .02, .05)  # 装着的闪光 / 超级闪光每件金币加成（Economy.SHINY.bonus）
# 星球套装（12-13，只在 --sets 时打开，默认报告不变）：到过火星起追「到过的最远那颗星」的套装，Roll 时每台按掉率掉套装件。
# SETS_SIM = None（不追套）或 {"layout": "extra" 额外掉落（旧）| "replace" 顶替这台的部件（12-13 制作人定），"stack": "mul" | "add"}。
# 套装件手里的钱够、而且买完还够把这趟要的部件买齐才买（同部位同套只买一件）；同一套装上 2 件 → 金币 +SET_TWO。
# 4 件效果（掠过门翻倍、多碎片、PERFECT 窗口、狂热门槛、接住奖金）不算，所以套装加成是下限。
SETS_SIM = None
SET_DROP = {1: .08, 2: .06, 3: .04, 4: .04, 5: .04}  # Economy.SETS[...].drop（火星 … 海王星）
SET_PRICE = {1: 1500, 2: 5000, 3: 15000, 4: 40000, 5: 100000}  # Economy.SETS[...].price
SET_TWO = .05
EVENT_FIRST, EVENT_EVERY, EVENT_JOIN = 9 * 60, 4 * 60, .5
EVENT_ORBS = 8  # 抢到的光球数（每颗 = 当前目的地每圈基础 × 1.5）
INDEX_ENTRY = 0  # 旧方案：每条给金币（11-30 改为进度条，置 0）
# 图鉴进度条（参考 Mine a Planet）：火箭 / 机器人 / 星球三栏各一条，达到节点后永久金币加成（数值为该节点的累计总加成）
INDEX_BAR = [(.25, .03), (.50, .06), (.75, .10), (1.0, .15)]
INDEX_TOTAL = {"rocket": 18, "robot": 12, "planet": 6}


# 12-01 用户定：按飞到过的最远星球开放档位（0 月球 / 1 火星 / 2 木星；3 土星起用 BASE_WEIGHT 全开）
TIER_GATE = {0: [70, 30, 0, 0, 0], 1: [58, 32, 10, 0, 0], 2: [52, 32, 12, 4, 0]}


def tier_odds(luck, max_dest=5):
    bw = TIER_GATE.get(max_dest, BASE_WEIGHT)
    w = [0, bw[1]] + [bw[i] * luck for i in (2, 3, 4)]
    rest = 100 - sum(w)
    if rest >= 0:
        w[0] = rest
    else:
        s = sum(w)
        w = [x * 100 / s for x in w]
    return [x / 100 for x in w]


def pick(rng, table):
    r = rng.random()
    for item in table:
        r -= item[0]
        if r <= 0:
            return item
    return table[-1]


class Player:
    def __init__(self, rng):
        self.rng = rng
        self.t = T_TUTORIAL
        self.coins = 100 + 100  # 首航：绕月 1 圈 + 基础支架
        self.earned = 200
        self.earned_at = {}
        self.maxed_at = None
        self.side = 0
        self.owned = {s: {0} for s in SLOTS}
        self.owned["tank"].add(1)  # 首次 Roll 免费送大燃料舱
        self.eq = (0, 1, 0, 0)
        self.bracket = 0
        self.luck_lv = 0
        self.rolls_lv = 0
        self.robots = []  # (coin, luck)
        self.max_dest = 0
        self.reach = {0: T_TUTORIAL}
        self.flights = 1
        self.pity = {s: 0 for s in SLOTS}
        self.next_event = EVENT_FIRST
        self.spent = {"parts": 0, "bracket": 0, "luck": 0, "rolls": 0, "eggs": 0}
        self.bought = {}
        self.flyby_fever = self.lap_fever = self.lap_count = 0
        self.done_at, self.income_at, self.last_income = {}, {}, 0
        self.wallet = {}
        self.models, self.robot_ids = set(), set()
        self.egg_pulls = {}
        self.log = []
        self.crashes, self.crash_ratio = 0, []
        self.first = {}  # 首次购买：名称 → (时刻, 第几趟之后)
        # 合成（FUSE_FEE 打开时）：钱包、各 (部位, 档位) 的同款件数 / 闲置闪光件数 / 装着的闪光等级，次数和花费
        self.fz = {"wallet": 0, "copies": {}, "spare": {}, "lvl": {}, "n1": 0, "n2": 0, "fee": 0, "buy": 0, "first1": None, "first2": None, "time": 0}
        # 套装（SETS_SIM 打开时）：拥有的套装件 (星, 部位)、Roll 过的台数、被套装件顶替的台数、买套装件的钱
        self.sz = {"own": set(), "pads": 0, "replaced": 0, "spent": 0, "first": None}
        if FIRST_EGG_GUIDED:  # 首航结束后引导去蛋台抽第一个月球蛋
            egg = EGGS[0]
            self.coins -= egg[2]
            self.spent["eggs"] += egg[2]
            self.t += T_SIDE
            self.pull(egg)

    def mark(self, name):
        if name not in self.first:
            self.first[name] = (self.t, self.flights)

    def pull(self, egg):
        self.egg_pulls[egg[0]] = self.egg_pulls.get(egg[0], 0) + 1
        if egg[0] == "海王星蛋":
            self.bought["neptune_egg"] = self.bought.get("neptune_egg", 0) + 1
        r = pick(self.rng, [(x[1], x) for x in egg[3]])[1]
        self.robots.append((r[2], r[3]))
        self.robot_ids.add((egg[0], r[0]))
        self.mark("第一个机器人")
        self.mark(egg[0])

    # 当前加成
    def equip_slots(self):
        return 2 if self.max_dest >= 2 else 1

    def best_robots(self):
        return sorted(self.robots, key=lambda r: -r[0])[: self.equip_slots()]

    def index_bonus(self):
        got = {"rocket": len(self.models), "robot": len(self.robot_ids), "planet": self.max_dest + 1}
        b = 0
        for k, n in got.items():
            b += max([v for q, v in INDEX_BAR if n / INDEX_TOTAL[k] >= q - 1e-9], default=0)
        return b

    def shiny_bonus(self):
        return sum(SHINY_BONUS[self.fz["lvl"].get((s, self.eq[i]), 0)] for i, s in enumerate(SLOTS))

    def set_bonus(self):
        if not SETS_SIM:
            return 0
        counts = {}
        for d, _s in self.sz["own"]:
            counts[d] = counts.get(d, 0) + 1
        return SET_TWO if counts and max(counts.values()) >= 2 else 0

    def coin_mult(self):
        base = 1 + sum(r[0] for r in self.best_robots()) + self.index_bonus()
        rocket = self.shiny_bonus() + self.set_bonus()
        if SETS_SIM and SETS_SIM["stack"] == "mul":
            return base * (1 + rocket)
        return base + rocket

    def luck(self):
        return LUCK[self.luck_lv][0] + sum(r[1] for r in self.best_robots())

    def pads(self):
        return ROLLS[self.rolls_lv][0]

    # 飞一趟
    def fly(self):
        p = perf(self.eq)
        rng = self.rng
        d = p["dest"]
        if p["laps"] == 3:
            self.models.add((d, "满圈"))
        if p["eq"][0] in (2, 4):
            self.models.add((d, "富豪"))
        if p["eq"][3] >= 2:
            self.models.add((d, "精工"))
        pl = PLANETS[p["dest"]]
        ign = pick(rng, P_IGN)[1]
        chain, fever, total, base = 0, False, 0, 0
        pp = min(.6, P_GATE["PERFECT"] * p["window"] / 0.24)
        weights = [pp, P_GATE["GREAT"] - (pp - P_GATE["PERFECT"]), P_GATE["OK"], P_GATE["MISS"]]
        if FLYBY_GATES:
            for k in range(p["dest"]):  # 掠过门：计入连击；FLYBY_COINS 时按途经星每圈基础给金币（无圈序、无碎片）
                g = rng.choices(list(P_GATE), weights=weights)[0]
                if FLYBY_COINS:
                    total += PLANETS[k][3] * p["coin"] * ign * GATE_MULT[g] * (2 if fever else 1)
                    base += PLANETS[k][3] * p["coin"]
                chain = chain + 1 if g == "PERFECT" else 0
                fever = chain >= 2
                self.flyby_fever += fever
        if ENTRY_GATE and p["dest"] > 0:  # 入轨门：目的地每圈基础，和掠过门同样计连击 / 狂热
            g = rng.choices(list(P_GATE), weights=weights)[0]
            total += pl[3] * p["coin"] * ign * GATE_MULT[g] * (2 if fever else 1)
            base += pl[3] * p["coin"]
            chain = chain + 1 if g == "PERFECT" else 0
            fever = chain >= 2
        for i in range(p["laps"]):
            shards = sum(rng.random() < P_SHARD for _ in range(2))
            g = rng.choices(list(P_GATE), weights=weights)[0]
            self.lap_fever += fever
            self.lap_count += 1
            lap = pl[3] * p["coin"] * (1 + .5 * i) * ign * GATE_MULT[g] * (1 + .25 * shards) * (2 if fever else 1)
            total += lap + shards * pl[3] * .5 * p["coin"]
            base += pl[3] * p["coin"] * (1 + .5 * i)
            chain = chain + 1 if g == "PERFECT" else 0
            fever = chain >= 2
        catch = pick(rng, P_CATCH)[1]
        br = BRACKET[self.bracket]
        if catch == 0 and CRASH_FLOOR_ONLY:
            self.crashes += 1
            self.crash_ratio.append(base / max(1, total + br[1] + br[4] * total))
            total = base  # 坠毁：只拿保底
        else:
            total += (br[1] + br[4] * total) * max(catch, .5)  # 回收奖金 = (固定 + 绕行金币 × 分成) × 接住倍率
        total *= self.coin_mult()
        self.t += p["duration"] + T_CYCLE
        self.flights += 1
        self.earn(total)
        self.last_income = total
        if p["dest"] > self.max_dest:
            for d in range(self.max_dest + 1, p["dest"] + 1):
                self.reach[d] = self.t
                self.earn(PLANETS[d][3] * INDEX_ENTRY)  # 星球图鉴
            self.max_dest = p["dest"]
        # 星鲲巡游
        if self.t >= self.next_event:
            if self.next_event == EVENT_FIRST or rng.random() < EVENT_JOIN:
                self.earn(EVENT_ORBS * 1.5 * pl[3] * self.coin_mult())
            self.next_event += EVENT_EVERY
        return total

    def earn(self, c):
        self.earned += c
        for m in (20, 30, 40):
            if self.t >= m * 60 and m not in self.earned_at:
                self.earned_at[m] = self.earned
        if FUSE_FEE:
            self.fz["wallet"] += c * FUSE_SHARE
            c *= 1 - FUSE_SHARE
        self.coins += c * (1 - SIDE_SHARE)
        self.side += c * SIDE_SHARE

    # 选目标组合：在「能飞得更远」的组合里，挑（金币缺口 ÷ 每秒收入 + 预计 Roll 时间）最小的
    def target(self):
        cur = perf(self.eq)
        rate = max(1.0, cur["base_coins"] * 1.8 / (cur["duration"] + T_CYCLE))
        odds = tier_odds(self.luck(), self.max_dest)
        best, best_score = None, None
        for p in ALL:
            if p["route"] != "orbit":
                continue
            if self.max_dest < 5 and p["dest"] <= cur["dest"]:
                continue
            if self.max_dest >= 5 and p["base_coins"] / p["duration"] <= cur["base_coins"] / cur["duration"] * 1.05:
                continue
            need = [(s, p["eq"][i]) for i, s in enumerate(SLOTS) if p["eq"][i] not in self.owned[s]]
            gap = sum(PRICE[s][t] for s, t in need)
            roll_t = 0
            for s, t in need:
                ps = 1 - (1 - odds[t]) ** self.pads()
                if ps <= 0:  # 这一档还没开放
                    roll_t = None
                    break
                roll_t = max(roll_t, min(1 / ps, PITY * 3) * T_ROLL)
            if roll_t is None:
                continue
            score = gap / rate + roll_t - p["dest"] * 1.0
            if best_score is None or score < best_score:
                best, best_score = p, score
        return best

    def shop(self):
        tgt = self.target()
        if tgt is None:  # 部件已经没有更好的可买：部件钱也转去升级 / 抽蛋
            self.side += self.coins
            self.coins = 0
        if tgt:
            need = {s: tgt["eq"][i] for i, s in enumerate(SLOTS) if tgt["eq"][i] not in self.owned[s]}
            cheapest = min((PRICE[s][t] for s, t in need.items()), default=0)
            if need and self.coins >= cheapest:
                odds = tier_odds(self.luck(), self.max_dest)
                for _ in range(ROLL_CAP):
                    self.t += T_ROLL
                    for s in list(need):
                        tiers = []
                        chase = self.max_dest if SETS_SIM and self.max_dest >= 1 else None
                        for _k in range(self.pads()):
                            if chase:
                                self.sz["pads"] += 1
                                if self.rng.random() < SET_DROP[chase]:
                                    key, price = (chase, s), SET_PRICE[chase]
                                    rest = sum(PRICE[x][t] for x, t in need.items())
                                    if key not in self.sz["own"] and self.coins - price >= rest:
                                        self.coins -= price
                                        self.sz["spent"] += price
                                        self.sz["own"].add(key)
                                        self.sz["first"] = self.sz["first"] or self.t
                                        self.t += T_BUY
                                    if SETS_SIM["layout"] == "replace":  # 这台只有套装件，不出部件，保底不计
                                        self.sz["replaced"] += 1
                                        continue
                            elite_open = sum(odds[2:]) > 0
                            if self.pity[s] >= PITY and elite_open:
                                hi = odds[2:]
                                tier = 2 + self.rng.choices(range(3), weights=hi)[0]
                            else:
                                tier = self.rng.choices(range(5), weights=odds)[0]
                            self.pity[s] = 0 if tier >= 2 else (self.pity[s] + 1 if elite_open else 0)
                            tiers.append(tier)
                        if need[s] in tiers and self.coins >= PRICE[s][need[s]]:
                            self.coins -= PRICE[s][need[s]]
                            self.spent["parts"] += PRICE[s][need[s]]
                            self.owned[s].add(need[s])
                            self.t += T_BUY
                            del need[s]
                    if not need or self.coins < min(PRICE[s][t] for s, t in need.items()):
                        break
            if all(tgt["eq"][i] in self.owned[s] for i, s in enumerate(SLOTS)) and tgt["eq"] != self.eq:
                self.eq = tgt["eq"]
                self.t += T_ASSEMBLE
                self.log.append((self.t, "组装", tgt["eq"], PLANETS[tgt["dest"]][1]))
        self.side_shop()
        self.fuse_shop()

    def fuse_shop(self):
        """D 阶段合成（只在 FUSE_FEE 打开时）：一步一步花合成钱包，钱不够就停到下一趟。"""
        if not FUSE_FEE:
            return
        z = self.fz
        odds = tier_odds(self.luck(), self.max_dest)
        def chance(t):  # 每按一次 Roll，这个部位的台上至少出一件 t 档的概率
            return 1 - (1 - odds[t]) ** self.pads()
        for _ in range(60):
            cands = [(s, self.eq[i]) for i, s in enumerate(SLOTS) if self.eq[i] >= 1 and z["lvl"].get((s, self.eq[i]), 0) < 2
                     and chance(self.eq[i]) * FUSE_MAX_PRESSES >= 1]
            if not cands:
                return
            k = min(cands, key=lambda c: (z["lvl"].get(c, 0), PRICE[c[0]][c[1]]))
            p, lvl, spare, copies = PRICE[k[0]][k[1]], z["lvl"].get(k, 0), z["spare"].get(k, 0), z["copies"].get(k, 0)
            if lvl == 0 and spare >= 1:  # 装上闲置的闪光件（不花钱）
                z["spare"][k], z["lvl"][k] = spare - 1, 1
                continue
            if lvl == 1 and spare >= FUSE_MERGE:  # 5 件闪光 → 超级闪光，装上，换下来的闪光件放回背包
                fee = p * FUSE_FEE[1]
                if z["wallet"] < fee:
                    return
                z["wallet"] -= fee
                z["fee"] += fee
                z["n2"] += 1
                z["spare"][k], z["lvl"][k] = spare - FUSE_MERGE + 1, 2
                z["first2"] = z["first2"] or self.t
                self.t += T_SIDE
                continue
            if copies >= FUSE_MERGE:  # 5 件原版 → 闪光
                fee = p * FUSE_FEE[0]
                if z["wallet"] < fee:
                    return
                z["wallet"] -= fee
                z["fee"] += fee
                z["n1"] += 1
                z["copies"][k], z["spare"][k] = copies - FUSE_MERGE, spare + 1
                z["first1"] = z["first1"] or self.t
                self.t += T_SIDE
                continue
            if z["wallet"] < p:
                return
            z["wallet"] -= p
            z["buy"] += p
            z["copies"][k] = copies + 1
            dt = T_ROLL / chance(k[1]) + T_BUY  # 按 Roll 等同款出现
            self.t += dt
            z["time"] += dt

    def is_maxed(self):
        return (self.luck_lv == len(LUCK) - 1 and self.rolls_lv == len(ROLLS) - 1 and self.bracket == len(BRACKET) - 1
                and self.bought.get("neptune_egg", 0) > 0 and all(4 in self.owned[s] for s in ("nose", "tank", "engine")))

    def side_options(self):
        o = []
        if BRACKET[self.bracket][3] is not None:
            o.append(("bracket", BRACKET[self.bracket][3]))
        if LUCK[self.luck_lv][1] is not None:
            o.append(("luck", LUCK[self.luck_lv][1]))
        if ROLLS[self.rolls_lv][1] is not None:
            o.append(("rolls", ROLLS[self.rolls_lv][1]))
        for egg in EGGS:  # 每个已解锁的蛋都是一个选项
            if egg[1] <= self.max_dest:
                o.append(("eggs", egg[2], egg))
        return o

    def side_shop(self):
        # 升级和抽蛋：四类各自攒钱（每趟留出的 35% 平分给还没买满的类别），攒够就买下一项；
        # 抽蛋总是抽最新解锁的蛋
        opts = {o[0]: o for o in self.side_options() if o[0] != "eggs"}
        eggs = sorted((o for o in self.side_options() if o[0] == "eggs"), key=lambda o: -o[2][1])
        newest = eggs[0]
        # 最新的蛋攒不起时，上一个蛋的机器人还没凑够 4 个就先抽上一个蛋
        opts["eggs"] = newest
        if len(eggs) > 1 and self.wallet.get("eggs", 0) < newest[1] and self.egg_pulls.get(eggs[1][2][0], 0) < 4:
            opts["eggs"] = eggs[1]
        if self.side > 0:
            half = self.side / 2
            for k in opts:  # 一半：四类平分，给大件攒钱
                self.wallet[k] = self.wallet.get(k, 0) + half / len(opts)
            rest = half  # 另一半：先填最便宜的下一项
            for k, o in sorted(opts.items(), key=lambda kv: kv[1][1]):
                need = max(0, o[1] - self.wallet.get(k, 0))
                put = min(need, rest)
                self.wallet[k] = self.wallet.get(k, 0) + put
                rest -= put
            self.wallet[min(opts, key=lambda k: opts[k][1])] += rest
            self.side = 0
        for k in [k for k in self.wallet if k not in opts]:  # 已买满的类别，余钱转去抽蛋
            self.wallet["eggs"] = self.wallet.get("eggs", 0) + self.wallet.pop(k)
        for kind, o in opts.items():
            price = o[1]
            if self.wallet.get(kind, 0) < price:
                continue
            self.wallet[kind] -= price
            self.spent[kind] += price
            self.bought[kind] = self.bought.get(kind, 0) + 1
            self.t += T_SIDE
            if kind == "bracket":
                self.bracket += 1
                self.mark("支架 L2")
            elif kind == "luck":
                self.luck_lv += 1
                self.mark("幸运 1.25x")
            elif kind == "rolls":
                self.rolls_lv += 1
                self.mark("点位第 2 台")
            else:
                self.pull(o[2])


def simulate(runs, seed, minutes=20):
    rng = random.Random(seed)
    reach = {d: [] for d in range(6)}
    flights, coins_spent, finals = [], {k: [] for k in ["parts", "bracket", "luck", "rolls", "eggs"]}, []
    states = []
    for _ in range(runs):
        pl = Player(random.Random(rng.random()))
        while pl.t < minutes * 60:
            pl.fly()
            pl.shop()
            if pl.maxed_at is None and pl.is_maxed():
                pl.maxed_at = pl.t
            for k, ok in (("幸运 3x", pl.luck_lv == len(LUCK) - 1), ("点位 3", pl.rolls_lv == len(ROLLS) - 1),
                          ("支架 L6", pl.bracket == len(BRACKET) - 1), ("首个海王星蛋", pl.bought.get("neptune_egg", 0) > 0),
                          ("王冠 + 反物质 + 曲率", all(4 in pl.owned[s] for s in ("nose", "tank", "engine")))):
                if ok and k not in pl.done_at:
                    pl.done_at[k] = pl.t
            for k in (20, 40, 60):
                if pl.t >= k * 60 and k not in pl.income_at:
                    pl.income_at[k] = pl.last_income
        for d in range(6):
            reach[d].append(pl.reach.get(d, math.inf))
        flights.append(pl.flights)
        for k in coins_spent:
            coins_spent[k].append(pl.spent[k])
        states.append(pl)
    return reach, flights, coins_spent, states


def pct(xs, q):
    xs = sorted(xs)
    i = min(len(xs) - 1, max(0, round(q * (len(xs) - 1))))
    return xs[i]


def fmt_t(s):
    if s == math.inf:
        return "未到"
    return f"{int(s // 60)}:{int(s % 60):02d}"


def eq_name(eq):
    return " + ".join(NAMES[s][eq[i]] for i, s in enumerate(SLOTS))


def dump_json(path):
    """625 种组合：档位 1–5（和 Rules.lua 一致）、推重比、Δv、航线、目的地 key、圈数、单趟时长、预计绕行金币。"""
    rows = []
    for p in ALL:
        rows.append({
            "eq": [x + 1 for x in p["eq"]],
            "twr": p["twr"],
            "route": p["route"],
            "dv": p["dv"],
            "dest": PLANETS[p["dest"]][0] if p["dest"] is not None else None,
            "laps": p["laps"],
            "duration": p.get("duration"),
            "coins": p.get("base_coins"),
        })
    with open(path, "w", encoding="utf-8") as f:
        json.dump(rows, f, ensure_ascii=True, separators=(",", ":"))
    print(f"wrote {len(rows)} combinations to {path}")


def fuse_report(runs, seed, out, minutes=60):
    """D 阶段合成费两档对比：每 60 分钟合成次数、合成费占金币出口的比例、对进度的影响（同一组随机种子）。"""
    global FUSE_FEE
    out.write(f"## D 阶段合成：合成费两档对比（{minutes} 分钟，{runs} 次，中度合成玩家：每趟收入拿 {FUSE_SHARE:.0%} 来合成，"
              f"同款平均 {FUSE_MAX_PRESSES} 次 Roll 内出得来才凑）\n\n")
    out.write("出口 = 部件、支架、幸运、点位、抽蛋的花费 + 买同款 + 合成费（存着没花的不算）。等同款 = 为凑同款多按 Roll 的时间。\n\n")
    out.write("| 合成费 | 合闪光次数 中位（P25 / P75） | 合超级闪光次数 中位（P75） | 第一次合闪光 | 合成费合计 中位 | 合成费占出口 | 买同款 + 合成费占出口 | 等同款 | 60 分钟累计收入 | 首个海王星蛋 |\n"
              "|---|---|---|---|---:|---:|---:|---|---:|---|\n")
    for fee in [None] + FUSE_OPTIONS:
        FUSE_FEE = fee
        _, _, _, st = simulate(runs, seed, minutes)
        n1 = [s.fz["n1"] for s in st]
        n2 = [s.fz["n2"] for s in st]
        fees = [s.fz["fee"] for s in st]
        exits = [sum(s.spent.values()) + s.fz["buy"] + s.fz["fee"] for s in st]
        share = [f / e for f, e in zip(fees, exits) if e > 0]
        whole = [(s.fz["buy"] + s.fz["fee"]) / e for s, e in zip(st, exits) if e > 0]
        earned = [s.earned for s in st]
        nep = [s.done_at.get("首个海王星蛋", math.inf) for s in st]
        first = [s.fz["first1"] or math.inf for s in st]
        name = "不合成（对照）" if fee is None else f"{{{fee[0]:g}, {fee[1]:g}}} × P"
        if fee is None:
            out.write(f"| {name} | — | — | — | — | — | — | — | {statistics.median(earned):,.0f} | {fmt_t(pct(nep, .5))} |\n")
        else:
            out.write(f"| {name} | {statistics.median(n1):.0f}（{pct(n1, .25)} / {pct(n1, .75)}） | {statistics.median(n2):.0f}（{pct(n2, .75)}） | {fmt_t(pct(first, .5))}"
                      f" | {statistics.median(fees):,.0f} | {statistics.median(share):.1%} | {statistics.median(whole):.1%} | {fmt_t(statistics.median(s.fz['time'] for s in st))}"
                      f" | {statistics.median(earned):,.0f} | {fmt_t(pct(nep, .5))} |\n")
    FUSE_FEE = None


def sets_report(runs, seed, out, minutes=60):
    """12-13 套装件顶替部件 + 加成相加：和不追套、旧的额外掉落对比（同一组随机种子）。"""
    global SETS_SIM
    out.write(f"## 星球套装：套装件顶替部件 / 加成相加（{minutes} 分钟，{runs} 次，同一组随机种子）\n\n")
    out.write("到过火星起追最远那颗星的套装；套装件买得起、买完还够买这趟要的部件才买；2 件同套 +5%；4 件效果不算。"
              "首达 = 中位。少出部件 = 被套装件顶替的台 ÷ 追套时 Roll 过的台。\n\n")
    out.write("| 方案 | 火星 | 木星 | 土星 | 天王星 | 海王星 | 20 分累计 | 40 分累计 | 60 分累计 | 首个海王星蛋 | 套装件（中位） | 第一件套装件 | 少出部件 | 60 分金币倍率 |\n"
              "|---|---|---|---|---|---|---:|---:|---:|---|---:|---|---:|---:|\n")
    rows = [("不追套（对照）", None), ("旧：额外掉落 × 相乘", {"layout": "extra", "stack": "mul"}),
            ("新：顶替部件 × 相乘", {"layout": "replace", "stack": "mul"}), ("新：顶替部件 × 相加（定稿）", {"layout": "replace", "stack": "add"})]
    for name, cfg in rows:
        SETS_SIM = cfg
        reach, _, _, st = simulate(runs, seed, minutes)
        cols = [fmt_t(pct(reach[d], .5)) for d in range(1, 6)]
        inc = [statistics.median(s.earned_at.get(m, 0) for s in st) for m in (20, 40)]
        earned = statistics.median(s.earned for s in st)
        nep = [s.done_at.get("首个海王星蛋", math.inf) for s in st]
        pieces = statistics.median(len(s.sz["own"]) for s in st)
        first = [s.sz["first"] or math.inf for s in st]
        pads = sum(s.sz["pads"] for s in st)
        lost = sum(s.sz["replaced"] for s in st) / pads if pads else 0
        mult = statistics.median(s.coin_mult() for s in st)
        if cfg is None:
            out.write(f"| {name} | " + " | ".join(cols) + f" | {inc[0]:,.0f} | {inc[1]:,.0f} | {earned:,.0f} | {fmt_t(pct(nep, .5))} | — | — | — | {mult:.2f} |\n")
        else:
            out.write(f"| {name} | " + " | ".join(cols) + f" | {inc[0]:,.0f} | {inc[1]:,.0f} | {earned:,.0f} | {fmt_t(pct(nep, .5))} | {pieces:.0f}"
                      f" | {fmt_t(pct(first, .5))} | {lost:.1%} | {mult:.2f} |\n")
    SETS_SIM = None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--runs", type=int, default=400)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--minutes", type=float, default=20)
    ap.add_argument("--flyby-coins", action="store_true")
    ap.add_argument("--dump-json", metavar="PATH", help="导出 625 种组合（档位从 1 起）后退出")
    ap.add_argument("--fuse", action="store_true", help="只输出 D 阶段合成费两档对比（60 分钟）")
    ap.add_argument("--sets", action="store_true", help="只输出星球套装：顶替部件 / 加成相加对比（60 分钟，12-13）")
    a = ap.parse_args()
    if a.dump_json:
        dump_json(a.dump_json)
        return
    if a.fuse:
        fuse_report(max(100, a.runs // 2), a.seed + 99, sys.stdout)
        return
    if a.sets:
        sets_report(max(100, a.runs // 2), a.seed + 99, sys.stdout)
        return
    global FLYBY_COINS
    FLYBY_COINS = FLYBY_COINS or a.flyby_coins
    out = sys.stdout

    out.write("## 每颗星：最便宜的到达组合 / 收益最高的组合\n\n")
    out.write("| 星球 | 能到达的组合数 | 最便宜组合 | 价格 | Δv | 圈数 | 绕行金币 | 单趟 | 收益最高组合 | 价格 | 绕行金币 | 单趟 |\n|---|---:|---|---:|---:|---:|---:|---:|---|---:|---:|---:|\n")
    for d, pl in enumerate(PLANETS):
        cs = [p for p in ALL if p["route"] == "orbit" and p["dest"] == d]
        if not cs:
            out.write(f"| {pl[1]} | 0 | — |\n")
            continue
        cheap = min(cs, key=lambda p: (cost(p["eq"]), -p["dv"]))
        rich = max(cs, key=lambda p: p["base_coins"] / (p["duration"] + T_CYCLE))
        out.write(f"| {pl[1]} | {len(cs)} | {eq_name(cheap['eq'])} | {cost(cheap['eq'])} | {cheap['dv']:.0f} | {cheap['laps']} | {cheap['base_coins']:.0f} | {cheap['duration']:.1f}s"
                  f" | {eq_name(rich['eq'])} | {cost(rich['eq'])} | {rich['base_coins']:.0f} | {rich['duration']:.1f}s |\n")

    # 单调性：每颗星最少圈 ≥ 上一颗星最多圈（同鼻锥倍率）
    out.write("\n## 圈数收益单调性（同鼻锥，每圈基础 × 圈序加成之和）\n\n")
    for d in range(1, 6):
        prev_max = PLANETS[d - 1][3] * sum(1 + .5 * i for i in range(OUTER_MAX_LAPS if d > 1 else 3))
        cur_min = PLANETS[d][3] * sum(1 + .5 * i for i in range(OUTER_MIN_LAPS))
        out.write(f"- {PLANETS[d-1][1]}最多圈 {prev_max:.0f} → {PLANETS[d][1]}最少圈 {cur_min:.0f}（{cur_min/prev_max:.2f}×）\n")

    reach, flights, spent, states = simulate(a.runs, a.seed, a.minutes)
    out.write(f"\n## 新玩家 {a.minutes:.0f} 分钟模拟（{a.runs} 次）\n\n| 星球 | 首次到达 P25 | 中位 | P75 | 20 分钟内到达比例 |\n|---|---|---|---|---:|\n")
    for d, pl in enumerate(PLANETS):
        xs = reach[d]
        ok = sum(x < math.inf for x in xs) / len(xs)
        out.write(f"| {pl[1]} | {fmt_t(pct(xs, .25))} | {fmt_t(pct(xs, .5))} | {fmt_t(pct(xs, .75))} | {ok:.0%} |\n")
    out.write(f"\n飞行次数：中位 {statistics.median(flights):.0f}（P25 {pct(flights,.25)} / P75 {pct(flights,.75)}）\n\n")
    out.write("金币去向（中位）：" + "、".join(f"{k} {statistics.median(v):.0f}" for k, v in spent.items()) + "\n\n")
    med = sorted(states, key=lambda s: s.reach.get(3, math.inf))[len(states) // 2]
    out.write("中位玩家：支架 L%d、幸运 %.2fx、点位 %d、机器人 %d 个、金币倍率 %.2f\n" % (med.bracket + 1, med.luck(), med.pads(), len(med.robots), med.coin_mult()))
    for t, what, eq, dest in med.log:
        out.write(f"- {fmt_t(t)} {what} {eq_name(eq)} → {dest}\n")
    out.write("\n图鉴（20 分钟，中位）：火箭型号 %d/18、机器人 %d/12、星球 %d/6，金币加成 +%.0f%%\n" % (
        statistics.median(len(s.models) for s in states), statistics.median(len(s.robot_ids) for s in states),
        statistics.median(s.max_dest + 1 for s in states), 100 * statistics.median(s.index_bonus() for s in states)))
    out.write("\n系统类首次购买（中位时刻 / 第几趟飞行之后）：\n\n| 项目 | 中位 | P25 | P75 | 第几趟后（中位） |\n|---|---|---|---|---:|\n")
    for k in ("第一个机器人", "支架 L2", "幸运 1.25x", "点位第 2 台", "木星蛋", "海王星蛋"):
        xs = [s.first.get(k, (math.inf, math.inf))[0] for s in states]
        ns = [s.first.get(k, (math.inf, math.inf))[1] for s in states]
        n = pct(ns, .5)
        out.write(f"| {k} | {fmt_t(pct(xs, .5))} | {fmt_t(pct(xs, .25))} | {fmt_t(pct(xs, .75))} | {'—' if n == math.inf else n} |\n")
    crashes = sum(s.crashes for s in states)
    ratios = [r for s in states for r in s.crash_ratio]
    if ratios:
        out.write("\n坠毁：每趟 %.1f%% 概率；坠毁保底 ÷ 正常接住（同一趟）中位 %.0f%%（P25 %.0f%% / P75 %.0f%%）\n" % (
            100 * crashes / sum(s.flights - 1 for s in states), 100 * statistics.median(ratios), 100 * pct(ratios, .25), 100 * pct(ratios, .75)))
    laps = sum(s.lap_count for s in states)
    out.write("\n狂热：%.0f%% 的绕圈处于狂热；平均每趟在掠过门就进入狂热 %.2f 次\n" % (
        100 * sum(s.lap_fever for s in states) / max(1, laps), sum(s.flyby_fever for s in states) / sum(s.flights for s in states)))

    # 长线：60 分钟，看累计收入和「关卡 1 全满」时间
    _, _, _, longs = simulate(max(100, a.runs // 2), a.seed + 99, 60)
    out.write("\n## 长线（60 分钟模拟）\n\n| 时刻 | 累计收入中位 | P25 | P75 |\n|---|---:|---:|---:|\n")
    for m in (20, 30, 40):
        xs = [s.earned_at.get(m, 0) for s in longs]
        out.write(f"| {m} 分 | {statistics.median(xs):,.0f} | {pct(xs, .25):,.0f} | {pct(xs, .75):,.0f} |\n")
    out.write("\n| 长线目标 | 中位达成 | P25 | P75 | 60 分钟内达成 |\n|---|---|---|---|---:|\n")
    for k in ("首个海王星蛋", "支架 L6", "王冠 + 反物质 + 曲率", "点位 3", "幸运 3x"):
        xs = [s.done_at.get(k, math.inf) for s in longs]
        out.write(f"| {k} | {fmt_t(pct(xs, .5))} | {fmt_t(pct(xs, .25))} | {fmt_t(pct(xs, .75))} | {sum(x < math.inf for x in xs) / len(xs):.0%} |\n")
    out.write("\n| 时刻 | 单趟收入中位 | P90 |\n|---|---:|---:|\n")
    for k in (20, 40, 60):
        xs = [s.income_at.get(k, 0) for s in longs]
        out.write(f"| {k} 分 | {statistics.median(xs):,.0f} | {pct(xs, .9):,.0f} |\n")


if __name__ == "__main__":
    main()

