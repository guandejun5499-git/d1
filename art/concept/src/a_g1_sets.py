"""A-G1 星球套装 · 第一期（v4 12-09：两个燃料舱换成 B 版；v3 12-09：火星改火山熔岩；v2 12-09：用户要求轮廓不照现有部件、按星球特性设计）：火星 · 赤沙（精英）、木星 · 风暴（史诗），每套 4 件 + 整箭 + 专属尾焰。
方案：docs/D1_星球套装方案.md v0.3（1.2、1.6 节）。套装件是外观层，挂在同部位任意档位的部件上，
所以轮廓沿用现有部件的尺寸：机身直径 4（接口环 4.4），鼻锥 3.4、燃料舱 8、发动机 3.4，尾翼挂在燃料舱底部 0–3.4。
画法、卡片、整箭比例沿用 a_d4_parts.py（第 4–5 档部件定稿）。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import a_d4_parts as A
from a_d4_parts import L, poly, rect, star4, ring_back, ring_front, nid, pts
from common import *

W, H = 2400, 1500
OUT_DIR = pathlib.Path(__file__).resolve().parents[1] / "rocket_sets"

# 火星 · 赤沙：铁锈红 + 沙岩层理 + 沙尘
RUST, RUST_D, RUST_L = "#C2442A", "#6E1F14", "#E8774A"
SAND, SAND_L, OCHRE = "#E9B67A", "#F7D9A8", "#B8742E"
MARS_NEON = "#FF8A4A"
# 木星 · 风暴：奶油 / 棕褐条带 + 大红斑气旋 + 闪电
CREAM, TAN, BROWN = "#F3E2C0", "#D9A86A", "#9A5A32"
SPOT, SPOT_L = "#D9583A", "#FF9A6A"
JUP_NEON, BOLT = "#FFB36B", "#C9F2FF"
ELITE, EPIC = "#FFC53D", "#A45CFF"


def path_d(seq, close=True):
    return "M" + pts(seq) + (" Z" if close else "")


def cone_outline(p):
    # 低多边形鼻锥轮廓（和流星鼻锥同一包络：底宽 4、高 3.4）
    return [p(-2, 0.35), p(-1.8, 1.55), p(-1.15, 2.6), p(0, 3.4), p(1.15, 2.6), p(1.8, 1.55), p(2, 0.35)]


def facets(p, col, op=0.35):
    # 鼻锥的切面线：从尖往下的几条棱
    o = []
    for x0, x1 in ((-1.15, -1.1), (0, 0), (1.15, 1.1)):
        a, b = p(0, 3.4), p(x1 * 1.55, 0.35)
        o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{col}" stroke-width="1.4" opacity="{op}"/>')
    return "".join(o)


def band(p, y0, y1, fill, x0=-2.4, x1=2.4, wob=0.08, seed=0, op=1.0):
    # 微微起伏的横向层理 / 云带
    rng = random.Random(seed)
    n = 8
    top = [p(x0 + (x1 - x0) * i / n, y1 + rng.uniform(-wob, wob)) for i in range(n + 1)]
    bot = [p(x1 - (x1 - x0) * i / n, y0 + rng.uniform(-wob, wob)) for i in range(n + 1)]
    return f'<path d="{path_d(top + bot)}" fill="{fill}" opacity="{op}"/>'


def dust(p, s, cx, cy, rx, ry, n, seed, col=SAND_L, size=(1.4, 3.2)):
    rng = random.Random(seed)
    o = []
    for _ in range(n):
        t = rng.uniform(0, 2 * math.pi)
        k = rng.uniform(0.75, 1.15)
        q = p(cx + rx * k * math.cos(t), cy + ry * k * math.sin(t))
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{rng.uniform(*size):.1f}" fill="{col}" opacity="{rng.uniform(0.45,0.95):.2f}"/>')
    return "".join(o)


def bolt(p, a, b, col=BOLT, w=2.4, seed=1, n=5):
    # 闪电：两点之间的折线
    rng = random.Random(seed)
    seq = [p(*a)]
    for i in range(1, n):
        t = i / n
        x = a[0] + (b[0] - a[0]) * t + rng.uniform(-0.28, 0.28)
        y = a[1] + (b[1] - a[1]) * t + rng.uniform(-0.12, 0.12)
        seq.append(p(x, y))
    seq.append(p(*b))
    return (f'<path d="M{pts(seq)}" fill="none" stroke="#8C6BFF" stroke-width="{w*2.4:.1f}" opacity="0.35" filter="url(#blur3)"/>'
            f'<path d="M{pts(seq)}" fill="none" stroke="{col}" stroke-width="{w:.1f}" stroke-linejoin="round" filter="url(#glowS)"/>')


def swirl(p, s, cx, cy, r, turns, col, w, op=1.0, sq=0.62):
    # 气旋螺旋线（y 方向压扁）
    seq = []
    for i in range(60):
        t = i / 59
        a = t * turns * 2 * math.pi
        rr = r * (1 - t * 0.88)
        seq.append(p(cx + rr * math.cos(a), cy + rr * math.sin(a) * sq))
    return f'<path d="M{pts(seq)}" fill="none" stroke="{col}" stroke-width="{w:.1f}" stroke-linecap="round" opacity="{op}"/>'


def window(p, s, x, y, r, rim):
    w = p(x, y)
    return (f'<circle cx="{w[0]:.1f}" cy="{w[1]:.1f}" r="{r*s:.1f}" fill="#7FD8FF" stroke="{rim}" stroke-width="{0.1*s:.1f}"/>'
            f'<circle cx="{w[0]-r*0.3*s:.1f}" cy="{w[1]-r*0.3*s:.1f}" r="{r*0.28*s:.1f}" fill="#FFFFFF" opacity="0.8"/>')


# ================================================================ v2 公共（12-09 用户：轮廓不必照现有部件，按星球特性设计）
def rot(seq, ang, ox=0.0, oy=0.0):
    a = math.radians(ang)
    ca, sa = math.cos(a), math.sin(a)
    return [(ox + (x - ox) * ca - (y - oy) * sa, oy + (x - ox) * sa + (y - oy) * ca) for x, y in seq]


def jitter(seq, amt, seed):
    rng = random.Random(seed)
    return [(x + rng.uniform(-amt, amt), y + rng.uniform(-amt, amt)) for x, y in seq]


def rock(p, seq, fill, edge=None, seed=0, strata=None, lit=True):
    """一块低多边形岩块：填充 + 顶部受光边 + 层理线（裁在岩块里）+ 深色描边。"""
    o = []
    cid = nid("rk")
    d = path_d([p(*q) for q in seq])
    o.append(f'<clipPath id="{cid}"><path d="{d}"/></clipPath><path d="{d}" fill="{fill}"/>')
    if strata:
        o.append(f'<g clip-path="url(#{cid})">' + "".join(band(p, a, b, c, -6, 6, 0.07, seed + i, op) for i, (a, b, c, op) in enumerate(strata)) + "</g>")
    if lit:  # 上沿受光：取最高的几条边
        top = sorted(range(len(seq)), key=lambda i: -(seq[i][1] + seq[(i + 1) % len(seq)][1]))[:2]
        for i in top:
            a, b = p(*seq[i]), p(*seq[(i + 1) % len(seq)])
            o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{SAND_L}" stroke-width="2.4" stroke-linecap="round" opacity="0.75"/>')
    o.append(f'<path d="{d}" fill="none" stroke="{edge or RUST_D}" stroke-width="2" stroke-linejoin="round"/>')
    return "".join(o)


def glowline(p, seq, col, w, blur=True, op=1.0):
    d = "M" + pts([p(*q) for q in seq])
    o = f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w*2.6:.1f}" opacity="{0.35*op:.2f}" stroke-linecap="round" filter="url(#blur3)"/>' if blur else ""
    return o + f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w:.1f}" stroke-linecap="round" stroke-linejoin="round" opacity="{op}"/>'


# ================================================================ 火星 · 赤沙 v3（12-09 用户选「火山熔岩」：奥林匹斯火山，红 / 黑 / 橙强对比）
OBS, OBS_D, OBS_L = "#2E1712", "#140806", "#5A2C20"   # 黑曜 / 玄武岩壳
LAVA, LAVA_H, LAVA_W = "#FF5A1F", "#FFB347", "#FFE9A8"  # 熔岩：橙红 / 亮橙 / 白热
SMOKE = "#4A3A3C"


def lava(p, seq, w, op=1.0):
    """一条熔岩流：外发光 + 橙红 + 白热芯。"""
    d = "M" + pts([p(*q) for q in seq])
    return (f'<path d="{d}" fill="none" stroke="{LAVA}" stroke-width="{w*2.8:.1f}" opacity="{0.4*op:.2f}" stroke-linecap="round" stroke-linejoin="round" filter="url(#blur3)"/>'
            f'<path d="{d}" fill="none" stroke="{LAVA}" stroke-width="{w:.1f}" stroke-linecap="round" stroke-linejoin="round" opacity="{op}"/>'
            f'<path d="{d}" fill="none" stroke="{LAVA_W}" stroke-width="{w*0.38:.1f}" stroke-linecap="round" stroke-linejoin="round" opacity="{0.9*op:.2f}"/>')


def wobble(a, b, n, amp, seed):
    """a→b 之间抖动的折线（熔岩河 / 裂缝）。"""
    rng = random.Random(seed)
    out = []
    for i in range(n + 1):
        t = i / n
        x = a[0] + (b[0] - a[0]) * t + (rng.uniform(-amp, amp) if 0 < i < n else 0)
        y = a[1] + (b[1] - a[1]) * t + (rng.uniform(-amp * 0.4, amp * 0.4) if 0 < i < n else 0)
        out.append((x, y))
    return out


def smoke(p, s, puffs, seed=0):
    o = []
    for x, y, r in puffs:
        q = p(x, y)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{r*s:.1f}" fill="{SMOKE}" opacity="0.85"/>'
                 f'<circle cx="{q[0]+r*0.15*s:.1f}" cy="{q[1]+r*0.35*s:.1f}" r="{r*0.7*s:.1f}" fill="{LAVA}" opacity="0.22" filter="url(#blur8)"/>'
                 f'<circle cx="{q[0]-r*0.3*s:.1f}" cy="{q[1]-r*0.3*s:.1f}" r="{r*0.45*s:.1f}" fill="#7A6668" opacity="0.6"/>')
    return "".join(o)


def embers(p, s, cx, cy, rx, ry, n, seed):
    rng = random.Random(seed)
    o = []
    for _ in range(n):
        q = p(cx + rng.uniform(-rx, rx), cy + rng.uniform(-ry, ry))
        r = rng.uniform(1.2, 3.0)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{r:.1f}" fill="{rng.choice([LAVA_H, LAVA_W, LAVA])}" opacity="{rng.uniform(0.6,1):.2f}"/>')
    return "".join(o)


def bomb(p, x, y, r, seed):
    """火山弹：黑石块 + 熔岩边。"""
    rng = random.Random(seed)
    q = [p(x + r * math.cos(t) * rng.uniform(0.75, 1.1), y + r * math.sin(t) * rng.uniform(0.75, 1.1)) for t in [i * 2 * math.pi / 6 for i in range(6)]]
    return poly(q, OBS, f'stroke="{LAVA_H}" stroke-width="2" stroke-linejoin="round"')


def mars_nose(cx, by, s):
    """火山口鼻锥：奥林匹斯火山缩小版，口里熔岩翻涌，熔岩河沿坡流下，顶上冒烟。"""
    p = L(cx, by, s)
    o = []
    g = p(0, 2.6)
    o.append(f'<circle cx="{g[0]:.1f}" cy="{g[1]:.1f}" r="{2.6*s:.1f}" fill="{LAVA}" opacity="0.22" filter="url(#blur30)"/>')
    o.append(smoke(p, s, [(0.15, 3.75, 0.5), (-0.35, 4.2, 0.42), (0.4, 4.55, 0.36), (-0.05, 4.95, 0.28)]))
    cone = [(-2.3, 0.35), (-2.1, 0.85), (-1.75, 1.45), (-1.35, 2.2), (-0.95, 2.85), (-0.72, 3.2), (-0.38, 3.08), (-0.1, 3.22),
            (0.25, 3.1), (0.55, 3.24), (0.8, 3.15), (1.15, 2.6), (1.6, 1.8), (2.05, 1.0), (2.3, 0.35)]
    cid = nid("vn")
    d = path_d([p(*q) for q in cone])
    o.append(f'<clipPath id="{cid}"><path d="{d}"/></clipPath><path d="{d}" fill="url(#obsidian)"/>')
    o.append(f'<g clip-path="url(#{cid})">')
    for a, b, c, op in ((0.6, 0.75, OBS_L, 0.7), (1.5, 1.6, OBS_L, 0.5), (2.35, 2.42, OBS_L, 0.45)):  # 冷却层纹
        o.append(band(p, a, b, c, -3, 3, 0.08, int(a * 10), op))
    o.append("</g>")
    o.append(f'<path d="{d}" fill="none" stroke="{OBS_D}" stroke-width="2.2" stroke-linejoin="round"/>')
    # 熔岩河：从口沿流下，越往下越细
    o.append(lava(p, [(-0.5, 3.1), (-0.85, 2.5), (-0.7, 1.95), (-1.2, 1.35), (-1.15, 0.8)], 0.17 * s))
    o.append(lava(p, [(0.55, 3.15), (0.75, 2.6), (1.15, 2.1), (1.0, 1.5), (1.45, 0.95)], 0.13 * s))
    o.append(lava(p, [(0.05, 3.1), (0.15, 2.4), (-0.05, 1.8)], 0.09 * s, 0.85))
    # 火山口
    c = p(0, 3.17)
    o.append(f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{0.78*s:.1f}" ry="{0.2*s:.1f}" fill="{LAVA}" stroke="{OBS_D}" stroke-width="2" filter="url(#glowS)"/>')
    o.append(f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{0.45*s:.1f}" ry="{0.1*s:.1f}" fill="{LAVA_W}"/>')
    o.append(embers(p, s, 0, 3.8, 0.9, 0.7, 12, 5))
    o.append(rect(p, -2.2, 0, 2.2, 0.35, OBS_D, f'stroke="{LAVA}" stroke-width="1.2"'))
    return "".join(o)


GLASS_D, GLASS_M, GLASS_L = "#120810", "#3A1424", "#7A3048"  # 黑曜石：黑里透暗红紫


def shard(p, seq, fills, tip_i):
    """多面晶体：从尖端到底边每段一个三角面，颜色轮流。"""
    o = []
    tip = seq[tip_i]
    n = len(seq)
    for i in range(n - 1):
        if i == tip_i or i + 1 == tip_i:
            continue
        o.append(poly([p(*tip), p(*seq[i]), p(*seq[i + 1])], fills[i % len(fills)]))
    for i in range(n):
        if i not in (tip_i,):
            a, b = p(*tip), p(*seq[i])
            o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{GLASS_L}" stroke-width="1.2" opacity="0.6"/>')
    o.append(f'<path d="{path_d([p(*q) for q in seq])}" fill="none" stroke="#050204" stroke-width="2.2" stroke-linejoin="round"/>')
    return "".join(o)


def mars_tank(cx, by, s):
    """黑曜晶柱舱：六棱黑曜石柱（侧看三面），正面裂开一个大口，里面熔岩像熔岩灯一样冒泡。"""
    p = L(cx, by, s)
    o = []
    g = p(0, 4)
    o.append(f'<circle cx="{g[0]:.1f}" cy="{g[1]:.1f}" r="{3.2*s:.1f}" fill="{LAVA}" opacity="0.16" filter="url(#blur30)"/>')
    for sg, y0, h in ((-1, 2.0, 1.3), (1, 5.2, 1.1), (1, 1.4, 0.8)):  # 贴在柱上的小晶
        sq = rot([(sg * 2.2, y0), (sg * 2.75, y0 + h * 0.6), (sg * 2.2, y0 + h)], 0)
        o.append(shard(p, [(sg * 2.15, y0), (sg * 2.85, y0 + h * 0.55), (sg * 2.15, y0 + h)], [GLASS_M], 1))
    faces = [(-2.3, -1.2, GLASS_D), (-1.2, 1.2, GLASS_M), (1.2, 2.3, "#22080F")]
    for x0, x1, c in faces:
        o.append(rect(p, x0, 0.35, x1, 7.65, c, 'stroke="#050204" stroke-width="2"'))
    for x in (-1.2, 1.2):
        a, b = p(x, 0.4), p(x, 7.6)
        o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{GLASS_L}" stroke-width="2" opacity="0.8"/>')
    o.append(rect(p, -1.05, 0.5, -0.8, 7.5, "#FFFFFF", 'opacity="0.12"'))
    # 正面裂口 + 熔岩灯
    hole = jitter([(-0.85, 6.4), (-0.2, 6.85), (0.6, 6.5), (0.95, 5.2), (0.75, 3.6), (1.0, 2.2), (0.5, 1.3), (-0.4, 1.2), (-0.95, 2.4), (-0.7, 4.0), (-1.0, 5.3)], 0.05, 4)
    cid = nid("lamp")
    d = path_d([p(*q) for q in hole])
    o.append(f'<clipPath id="{cid}"><path d="{d}"/></clipPath><path d="{d}" fill="url(#lampGlow)"/>')
    o.append(f'<g clip-path="url(#{cid})">')
    for x, y, rx, ry in ((-0.2, 5.6, 0.45, 0.6), (0.35, 4.3, 0.38, 0.5), (-0.3, 3.0, 0.5, 0.42), (0.3, 1.9, 0.55, 0.4), (0.1, 6.5, 0.3, 0.25)):
        q = p(x, y)
        o.append(f'<ellipse cx="{q[0]:.1f}" cy="{q[1]:.1f}" rx="{rx*s:.1f}" ry="{ry*s:.1f}" fill="{LAVA}" stroke="{LAVA_W}" stroke-width="2"/>')
    o.append("</g>")
    o.append(f'<path d="{d}" fill="none" stroke="{LAVA}" stroke-width="3" filter="url(#glowS)"/>')
    for seq in ([(0.95, 5.2), (1.6, 5.6), (2.0, 6.3)], [(-0.95, 2.4), (-1.6, 2.0), (-2.1, 2.5)]):  # 裂口延伸出的裂缝
        o.append(lava(p, seq, 0.05 * s, 0.8))
    for y in (0, 7.65):
        o.append(rect(p, -2.2, y, 2.2, y + 0.35, OBS_D, f'stroke="{LAVA}" stroke-width="1.2"'))
    return "".join(o)


def mars_flame(p, s):
    """喷发尾焰：熔岩喷泉 + 黑烟 + 飞出的火山弹。"""
    o = []
    flame = [p(-2.4, 0.3), p(-2.9, -1.6), p(-1.5, -4.6), p(0, -6.3), p(1.5, -4.6), p(2.9, -1.6), p(2.4, 0.3)]
    d = (f"M{flame[0][0]:.1f},{flame[0][1]:.1f} C{flame[1][0]:.1f},{flame[1][1]:.1f} {flame[2][0]:.1f},{flame[2][1]:.1f} {flame[3][0]:.1f},{flame[3][1]:.1f} "
         f"C{flame[4][0]:.1f},{flame[4][1]:.1f} {flame[5][0]:.1f},{flame[5][1]:.1f} {flame[6][0]:.1f},{flame[6][1]:.1f} Z")
    o.append(smoke(p, s, [(-2.3, -2.4, 0.55), (2.2, -3.2, 0.5), (-1.6, -4.4, 0.45), (1.5, -5.1, 0.4)]))
    o.append(f'<path d="{d}" fill="{LAVA}" opacity="0.5" filter="url(#blur8)"/>')
    o.append(f'<path d="{d}" fill="url(#eruptFlame)"/>')
    inner = [p(-1.1, 0.3), p(-1.2, -1.4), p(-0.55, -3.4), p(0, -4.5), p(0.55, -3.4), p(1.2, -1.4), p(1.1, 0.3)]
    d2 = (f"M{inner[0][0]:.1f},{inner[0][1]:.1f} C{inner[1][0]:.1f},{inner[1][1]:.1f} {inner[2][0]:.1f},{inner[2][1]:.1f} {inner[3][0]:.1f},{inner[3][1]:.1f} "
          f"C{inner[4][0]:.1f},{inner[4][1]:.1f} {inner[5][0]:.1f},{inner[5][1]:.1f} {inner[6][0]:.1f},{inner[6][1]:.1f} Z")
    o.append(f'<path d="{d2}" fill="{LAVA_W}" opacity="0.95"/>')
    for k, (x, y, r) in enumerate(((-2.0, -1.2, 0.22), (2.3, -2.0, 0.18), (-1.2, -3.6, 0.16), (1.0, -4.4, 0.14), (2.6, -0.7, 0.13), (-2.7, -2.9, 0.12))):
        o.append(bomb(p, x, y, r, 60 + k))
        q = p(x, y)  # 火山弹拖尾
        o.append(f'<line x1="{q[0]:.1f}" y1="{q[1]:.1f}" x2="{q[0]-x*0.15*s:.1f}" y2="{q[1]-0.5*s:.1f}" stroke="{LAVA_H}" stroke-width="2" opacity="0.5"/>')
    o.append(embers(p, s, 0, -2.8, 2.6, 2.6, 26, 33))
    return "".join(o)


def mars_engine(cx, by, s, flame=True):
    """喷发口发动机：倒扣的火山口，口沿参差像岩牙，挂着熔岩滴，喷口一圈白热熔岩。"""
    p = L(cx, by, s)
    o = []
    if flame:
        o.append(mars_flame(p, s))
    rim = [(-2.6, 0.35), (-2.25, 0.15), (-1.9, 0.42), (-1.45, 0.08), (-1.0, 0.36), (-0.5, 0.12), (0, 0.32), (0.5, 0.1), (1.0, 0.38),
           (1.45, 0.06), (1.9, 0.4), (2.3, 0.12), (2.6, 0.35)]
    body = [(-2.0, 3.05), (-2.25, 2.1), (-2.55, 1.1)] + rim + [(2.55, 1.1), (2.25, 2.1), (2.0, 3.05)]
    cid = nid("ve")
    d = path_d([p(*q) for q in body])
    o.append(f'<clipPath id="{cid}"><path d="{d}"/></clipPath><path d="{d}" fill="url(#obsidian)"/>')
    o.append(f'<g clip-path="url(#{cid})">' + band(p, 2.2, 2.32, OBS_L, -3, 3, 0.06, 81, 0.6)
             + lava(p, [(-1.6, 3.0), (-1.75, 2.2), (-1.5, 1.5), (-1.9, 0.6)], 0.1 * s, 0.9)
             + lava(p, [(1.3, 3.0), (1.55, 2.1), (1.35, 1.2), (1.7, 0.5)], 0.08 * s, 0.9)
             + lava(p, [(0.1, 2.9), (-0.15, 2.0), (0.2, 1.0)], 0.06 * s, 0.7) + "</g>")
    o.append(f'<path d="{d}" fill="none" stroke="{OBS_D}" stroke-width="2.2" stroke-linejoin="round"/>')
    e = p(0, 0.25)
    o.append(f'<ellipse cx="{e[0]:.1f}" cy="{e[1]:.1f}" rx="{2.2*s:.1f}" ry="{0.36*s:.1f}" fill="{LAVA}" stroke="{OBS_D}" stroke-width="2" filter="url(#glowS)"/>')
    o.append(f'<ellipse cx="{e[0]:.1f}" cy="{e[1]:.1f}" rx="{1.5*s:.1f}" ry="{0.22*s:.1f}" fill="{LAVA_W}"/>')
    for x, ln in ((-1.9, 0.45), (-0.5, 0.6), (1.0, 0.5), (2.3, 0.35)):  # 挂着的熔岩滴
        q, t = p(x, 0.2), p(x, 0.2 - ln)
        o.append(f'<path d="M{q[0]-0.12*s:.1f},{q[1]:.1f} Q{q[0]-0.14*s:.1f},{t[1]-0.05*s:.1f} {t[0]:.1f},{t[1]:.1f} Q{q[0]+0.14*s:.1f},{t[1]-0.05*s:.1f} {q[0]+0.12*s:.1f},{q[1]:.1f} Z" fill="{LAVA_H}"/>')
    o.append(rect(p, -2.2, 3.05, 2.2, 3.4, OBS_D, f'stroke="{LAVA}" stroke-width="1.2"'))
    return "".join(o)


def mars_fins(cx, by, s, ghost=True):
    """熔岩舌尾翼：熔岩流出来半冷却成翼，外壳黑、芯里亮，下沿挂熔岩滴，翼尖还在滴。"""
    p = L(cx, by, s)
    o = []
    if ghost:
        o.append(rect(p, -2, 0, 2, 4.2, "#2A1830", 'stroke="#8A5A60" stroke-width="2" stroke-dasharray="7 6"'))
        q = p(0, 3.7)
        o.append(text(q[0], q[1], "燃料舱", 14, "#B08A8C", 700, "middle"))
    for sg in (-1, 1):
        a, t, b = p(sg * 2.0, 3.3), p(sg * 4.6, -1.3), p(sg * 2.0, 0.55)
        c1, c2 = p(sg * 3.6, 3.0), p(sg * 4.7, 1.0)
        l1, l2, l3 = p(sg * 4.05, -0.35), p(sg * 3.45, -0.05), p(sg * 3.2, 0.4)  # 下沿两个熔岩滴鼓包
        d = (f"M{a[0]:.1f},{a[1]:.1f} C{c1[0]:.1f},{c1[1]:.1f} {c2[0]:.1f},{c2[1]:.1f} {t[0]:.1f},{t[1]:.1f} "
             f"Q{l1[0]:.1f},{l1[1]+0.2*s:.1f} {l1[0]:.1f},{l1[1]:.1f} Q{l2[0]:.1f},{l2[1]+0.5*s:.1f} {l2[0]:.1f},{l2[1]:.1f} "
             f"Q{l3[0]:.1f},{l3[1]+0.4*s:.1f} {l3[0]:.1f},{l3[1]:.1f} Q{p(sg*2.6,0.4)[0]:.1f},{p(sg*2.6,0.4)[1]:.1f} {b[0]:.1f},{b[1]:.1f} Z")
        fid = nid("lf")
        o.append(f'<clipPath id="{fid}"><path d="{d}"/></clipPath><path d="{d}" fill="url(#obsidian)"/>')
        o.append(f'<g clip-path="url(#{fid})">'
                 + lava(p, [(sg * 2.1, 2.1), (sg * 3.0, 1.8), (sg * 3.7, 0.8), (sg * 4.3, -0.6)], 0.16 * s)
                 + lava(p, [(sg * 3.0, 1.8), (sg * 3.2, 2.45)], 0.06 * s, 0.8) + lava(p, [(sg * 3.55, 1.05), (sg * 3.3, 0.5)], 0.06 * s, 0.8)
                 + "</g>")
        o.append(f'<path d="M{a[0]:.1f},{a[1]:.1f} C{c1[0]:.1f},{c1[1]:.1f} {c2[0]:.1f},{c2[1]:.1f} {t[0]:.1f},{t[1]:.1f}" fill="none" '
                 f'stroke="{LAVA}" stroke-width="{0.12*s:.1f}" stroke-linecap="round" filter="url(#glowS)"/>')
        o.append(f'<path d="{d}" fill="none" stroke="{OBS_D}" stroke-width="2"/>')
        q, tp = p(sg * 4.6, -1.3), p(sg * 4.62, -1.85)  # 翼尖熔岩滴
        o.append(f'<path d="M{q[0]-0.1*s:.1f},{q[1]:.1f} Q{q[0]-0.14*s:.1f},{tp[1]-0.06*s:.1f} {tp[0]:.1f},{tp[1]:.1f} Q{q[0]+0.14*s:.1f},{tp[1]-0.06*s:.1f} {q[0]+0.1*s:.1f},{q[1]:.1f} Z" fill="{LAVA_H}" filter="url(#glowS)"/>')
        o.append(embers(p, s, sg * 3.8, -0.4, 0.7, 0.9, 6, 70 + sg))
    # 腹鳍：一滴拉长的熔岩
    top, tip = p(0, 2.2), p(0, -1.2)
    o.append(f'<path d="M{p(-0.34,2.2)[0]:.1f},{top[1]:.1f} L{p(0.34,2.2)[0]:.1f},{top[1]:.1f} Q{p(0.42,0)[0]:.1f},{p(0.42,0)[1]:.1f} {tip[0]:.1f},{tip[1]:.1f} '
             f'Q{p(-0.42,0)[0]:.1f},{p(-0.42,0)[1]:.1f} {p(-0.34,2.2)[0]:.1f},{top[1]:.1f} Z" fill="url(#obsidian)" stroke="{OBS_D}" stroke-width="2"/>')
    o.append(lava(p, [(0, 1.9), (0.05, 0.6), (0, -0.6)], 0.09 * s))
    return "".join(o)


# ================================================================ 木星 · 风暴（雷属性：雷云、气态巨球、伽利略卫星、大红斑、闪电）
def jup_bands(p, ys, seed):
    cols = [CREAM, TAN, CREAM, BROWN, CREAM, TAN]
    return "".join(band(p, a, b, cols[i % len(cols)], seed=seed + i, wob=0.1) for i, (a, b) in enumerate(ys))


CLOUD = [(-1.55, 0.95, 0.85), (-0.55, 1.05, 1.0), (0.75, 1.0, 0.95), (1.7, 0.85, 0.72), (-0.95, 1.95, 0.85), (0.6, 2.05, 0.92), (-0.1, 2.8, 0.78)]


def jup_nose(cx, by, s):
    """雷云鼻锥：一团翻滚的雷暴云，顶上避雷针 + 电球，云底在放电。"""
    p = L(cx, by, s)
    o = []
    g = p(0, 2.0)
    o.append(f'<circle cx="{g[0]:.1f}" cy="{g[1]:.1f}" r="{2.6*s:.1f}" fill="#8C6BFF" opacity="0.2" filter="url(#blur30)"/>')
    # 顶部避雷针 + 电球（在云后面立起）
    o.append(rect(p, -0.07, 3.2, 0.07, 4.05, BROWN))
    t = p(0, 4.2)
    o.append(f'<circle cx="{t[0]:.1f}" cy="{t[1]:.1f}" r="{0.65*s:.1f}" fill="#8C6BFF" opacity="0.45" filter="url(#blur8)"/>'
             f'<circle cx="{t[0]:.1f}" cy="{t[1]:.1f}" r="{0.24*s:.1f}" fill="#FFFFFF" stroke="{BOLT}" stroke-width="2.5" filter="url(#glowS)"/>')
    o.append(bolt(p, (0, 4.2), (-0.95, 4.75), seed=3, w=2) + bolt(p, (0, 4.2), (0.9, 4.7), seed=4, w=2))
    cid = nid("cl")
    clip = "".join(f'<circle cx="{p(x,y)[0]:.1f}" cy="{p(x,y)[1]:.1f}" r="{r*s:.1f}"/>' for x, y, r in CLOUD)
    o.append(f'<clipPath id="{cid}">{clip}</clipPath>')
    for x, y, r in CLOUD:  # 深色外轮廓
        q = p(x, y)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{r*s+2.5:.1f}" fill="{BROWN}"/>')
    o.append(f'<g clip-path="url(#{cid})"><rect x="{p(-2.6,3.7)[0]:.1f}" y="{p(-2.6,3.7)[1]:.1f}" width="{5.2*s:.1f}" height="{3.5*s:.1f}" fill="url(#stormCloud)"/>')
    for x, y, r in CLOUD:  # 每团云的受光面
        q = p(x - r * 0.25, y + r * 0.3)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{r*0.6*s:.1f}" fill="#FFFFFF" opacity="0.28"/>')
    o.append(band(p, 0.35, 0.75, TAN, -3, 3, 0.1, 41, 0.8) + band(p, 1.35, 1.5, TAN, -3, 3, 0.1, 42, 0.6))
    gr = p(1.05, 1.25)  # 小红斑
    o.append(f'<ellipse cx="{gr[0]:.1f}" cy="{gr[1]:.1f}" rx="{0.5*s:.1f}" ry="{0.26*s:.1f}" fill="{SPOT}"/>' + swirl(p, s, 1.05, 1.25, 0.45, 1.5, SPOT_L, 2, 0.9, 0.5))
    o.append("</g>")
    # 云里的电光：几处亮斑
    for x, y in ((-0.9, 1.7), (0.4, 2.4)):
        q = p(x, y)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.35*s:.1f}" fill="{BOLT}" opacity="0.55" filter="url(#blur8)"/>')
    o.append(bolt(p, (-1.9, 0.6), (-2.5, -0.1), seed=5, w=1.8) + bolt(p, (1.9, 0.75), (2.55, 0.15), seed=6, w=1.8))
    o.append(rect(p, -2.2, 0, 2.2, 0.35, BROWN, f'stroke="{CREAM}" stroke-width="1"'))
    return "".join(o)


def jup_tank(cx, by, s):
    """等离子球舱：上下两节条带舱盖，中间一颗玻璃等离子球，电极放出的电丝打到球壁。"""
    p = L(cx, by, s)
    o = []
    c, R0 = p(0, 4.0), 2.45
    o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{3.3*s:.1f}" fill="#8C6BFF" opacity="0.2" filter="url(#blur30)"/>')
    for sg in (-1, 1):  # 外侧支柱
        o.append(rect(p, sg * 2.0 - 0.09, 1.35, sg * 2.0 + 0.09, 6.65, "#C88A50", f'stroke="{BROWN}" stroke-width="1.5"'))
    o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{R0*s:.1f}" fill="url(#plasmaGlass)"/>')
    rng = random.Random(5)
    for k in range(7):
        a = k * 2 * math.pi / 7 + rng.uniform(-0.25, 0.25)
        end = (R0 * 0.93 * math.cos(a), 4.0 + R0 * 0.93 * math.sin(a))
        o.append(bolt(p, (0, 4.0), end, seed=40 + k, w=2.2, n=6))
        q = p(*end)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.16*s:.1f}" fill="#FFFFFF" opacity="0.9" filter="url(#glowS)"/>')
    o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{0.45*s:.1f}" fill="#FFFFFF" stroke="{BOLT}" stroke-width="3" filter="url(#glowS)"/>')
    o.append(f'<path d="M{c[0]-1.6*s:.1f},{c[1]-1.2*s:.1f} A{2.0*s:.1f},{2.0*s:.1f} 0 0 1 {c[0]+0.2*s:.1f},{c[1]-2.2*s:.1f}" fill="none" stroke="#FFFFFF" stroke-width="5" opacity="0.4" stroke-linecap="round"/>')
    o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{R0*s:.1f}" fill="none" stroke="{BOLT}" stroke-width="2.5" opacity="0.9"/>')
    for y0, y1 in ((0.35, 1.55), (6.45, 7.65)):  # 条带舱盖
        cid = nid("cap")
        o.append(f'<clipPath id="{cid}"><rect x="{p(-2.2,y1)[0]:.1f}" y="{p(-2.2,y1)[1]:.1f}" width="{4.4*s:.1f}" height="{(y1-y0)*s:.1f}" rx="{0.3*s:.1f}"/></clipPath>')
        o.append(rect(p, -2.2, y0, 2.2, y1, CREAM, f'rx="{0.3*s:.1f}"'))
        o.append(f'<g clip-path="url(#{cid})">' + band(p, y0 + 0.25, y0 + 0.5, TAN, -3, 3, 0.06, int(y0 * 10)) + band(p, y0 + 0.7, y0 + 0.82, BROWN, -3, 3, 0.06, int(y0 * 10) + 1)
                 + f'<rect x="{p(-2.2,y1)[0]:.1f}" y="{p(-2.2,y1)[1]:.1f}" width="{4.4*s:.1f}" height="{(y1-y0)*s:.1f}" fill="url(#tubeShade)"/></g>')
        o.append(rect(p, -2.2, y0, 2.2, y1, "none", f'rx="{0.3*s:.1f}" stroke="{BROWN}" stroke-width="2"'))
        cap = (y1 if y0 < 1 else y0)
        e = p(0, cap)
        o.append(f'<ellipse cx="{e[0]:.1f}" cy="{e[1]:.1f}" rx="{0.7*s:.1f}" ry="{0.14*s:.1f}" fill="#C88A50" stroke="{BOLT}" stroke-width="2"/>')
    for y in (0, 7.65):
        o.append(rect(p, -2.2, y, 2.2, y + 0.35, BROWN, f'stroke="{CREAM}" stroke-width="1"'))
    return "".join(o)


def jup_flame(p, s):
    """巨口尾焰：又宽又亮的金橙焰，中间卷着气旋，周围劈闪电。"""
    o = []
    flame = [p(-2.9, 0.2), p(-3.2, -1.6), p(-1.6, -4.6), p(0, -6.3), p(1.6, -4.6), p(3.2, -1.6), p(2.9, 0.2)]
    d = (f"M{flame[0][0]:.1f},{flame[0][1]:.1f} C{flame[1][0]:.1f},{flame[1][1]:.1f} {flame[2][0]:.1f},{flame[2][1]:.1f} {flame[3][0]:.1f},{flame[3][1]:.1f} "
         f"C{flame[4][0]:.1f},{flame[4][1]:.1f} {flame[5][0]:.1f},{flame[5][1]:.1f} {flame[6][0]:.1f},{flame[6][1]:.1f} Z")
    o.append(f'<path d="{d}" fill="#8C6BFF" opacity="0.35" filter="url(#blur8)"/>')
    o.append(f'<path d="{d}" fill="url(#stormFlame)"/>')
    inner = [p(-1.5, 0.2), p(-1.6, -1.4), p(-0.7, -3.4), p(0, -4.6), p(0.7, -3.4), p(1.6, -1.4), p(1.5, 0.2)]
    d2 = (f"M{inner[0][0]:.1f},{inner[0][1]:.1f} C{inner[1][0]:.1f},{inner[1][1]:.1f} {inner[2][0]:.1f},{inner[2][1]:.1f} {inner[3][0]:.1f},{inner[3][1]:.1f} "
          f"C{inner[4][0]:.1f},{inner[4][1]:.1f} {inner[5][0]:.1f},{inner[5][1]:.1f} {inner[6][0]:.1f},{inner[6][1]:.1f} Z")
    o.append(f'<path d="{d2}" fill="#FFF4E0" opacity="0.95"/>')
    o.append(swirl(p, s, 0, -1.6, 1.1, 1.6, SPOT, 3, 0.55, 0.45))
    for y, rx, op, r in ((-1.0, 3.2, 0.85, 10), (-2.8, 2.5, 0.65, -10), (-4.4, 1.6, 0.45, 8)):  # 风带环
        q = p(0, y)
        o.append(f'<ellipse cx="{q[0]:.1f}" cy="{q[1]:.1f}" rx="{rx*s:.1f}" ry="{0.38*s:.1f}" fill="none" stroke="{CREAM}" '
                 f'stroke-width="{0.08*s:.1f}" opacity="{op}" transform="rotate({r} {q[0]:.1f} {q[1]:.1f})"/>')
    o.append(bolt(p, (-2.2, -0.6), (-3.2, -2.9), seed=11) + bolt(p, (2.1, -1.6), (3.1, -3.8), seed=12)
             + bolt(p, (-0.8, -3.6), (-1.5, -5.4), seed=13, w=1.8))
    return "".join(o)


def jup_engine(cx, by, s, flame=True):
    """风暴巨口发动机：超大喇叭口（宽 6），口里就是转动的大红斑，两侧特斯拉线圈往口里打电弧。"""
    p = L(cx, by, s)
    o = []
    if flame:
        o.append(jup_flame(p, s))
    bell = (f"M{p(-1.45,3.05)[0]:.1f},{p(-1.45,3.05)[1]:.1f} C{p(-1.5,1.7)[0]:.1f},{p(-1.5,1.7)[1]:.1f} {p(-2.4,0.6)[0]:.1f},{p(-2.4,0.6)[1]:.1f} {p(-3.0,0.2)[0]:.1f},{p(-3.0,0.2)[1]:.1f} "
            f"L{p(3.0,0.2)[0]:.1f},{p(3.0,0.2)[1]:.1f} C{p(2.4,0.6)[0]:.1f},{p(2.4,0.6)[1]:.1f} {p(1.5,1.7)[0]:.1f},{p(1.5,1.7)[1]:.1f} {p(1.45,3.05)[0]:.1f},{p(1.45,3.05)[1]:.1f} Z")
    cid = nid("jb")
    o.append(f'<clipPath id="{cid}"><path d="{bell}"/></clipPath><path d="{bell}" fill="{CREAM}"/>')
    o.append(f'<g clip-path="url(#{cid})">' + band(p, 0.45, 0.75, BROWN, -3.2, 3.2, 0.08, 71) + band(p, 0.95, 1.2, TAN, -3.2, 3.2, 0.08, 72)
             + band(p, 1.6, 1.8, TAN, -3.2, 3.2, 0.08, 73) + band(p, 2.3, 2.45, BROWN, -3.2, 3.2, 0.08, 74)
             + f'<rect x="{p(-3.2,3.1)[0]:.1f}" y="{p(-3.2,3.1)[1]:.1f}" width="{6.4*s:.1f}" height="{3*s:.1f}" fill="url(#tubeShade)"/></g>')
    o.append(f'<path d="{bell}" fill="none" stroke="{BROWN}" stroke-width="2"/>')
    # 巨口：里面是大红斑气旋
    e = p(0, 0.2)
    o.append(f'<ellipse cx="{e[0]:.1f}" cy="{e[1]:.1f}" rx="{3.0*s:.1f}" ry="{0.62*s:.1f}" fill="#3A1A14" stroke="{BOLT}" stroke-width="3" filter="url(#glowS)"/>')
    o.append(f'<ellipse cx="{e[0]:.1f}" cy="{e[1]:.1f}" rx="{2.6*s:.1f}" ry="{0.5*s:.1f}" fill="url(#cycloneG)"/>')
    o.append(swirl(p, s, 0, 0.2, 2.4, 2.2, SPOT_L, 2.6, 0.95, 0.2))
    o.append(f'<ellipse cx="{e[0]:.1f}" cy="{e[1]:.1f}" rx="{0.5*s:.1f}" ry="{0.13*s:.1f}" fill="#FFF1D6"/>')
    # 特斯拉线圈
    for sg in (-1, 1):
        base = (sg * 2.05, 1.1)
        o.append(rect(p, base[0] - 0.08, base[1], base[0] + 0.08, base[1] + 0.85, BROWN))
        for k in range(3):
            o.append(rect(p, base[0] - 0.2, base[1] + 0.2 + k * 0.22, base[0] + 0.2, base[1] + 0.3 + k * 0.22, "#C88A50"))
        q = p(base[0], base[1] + 1.05)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.22*s:.1f}" fill="#FFFFFF" stroke="{BOLT}" stroke-width="2" filter="url(#glowS)"/>')
        o.append(bolt(p, (base[0], base[1] + 1.05), (sg * 0.9, 0.35), seed=75 + sg, w=1.8))
    o.append(rect(p, -2.2, 3.05, 2.2, 3.4, BROWN, f'stroke="{CREAM}" stroke-width="1"'))
    return "".join(o)


BOLT_SHAPE = [(0, 0), (0.62, 0), (0.4, 0.42), (0.78, 0.42), (0.12, 1.25), (0.3, 0.62), (-0.05, 0.62)]  # 经典闪电（朝下）


def jup_fins(cx, by, s, ghost=True):
    """闪电尾翼：每侧一道大闪电形的翼，条带纹理 + 青白电光描边，翼尖在放电。"""
    p = L(cx, by, s)
    o = []
    if ghost:
        o.append(rect(p, -2, 0, 2, 4.2, "#2A1E3A", 'stroke="#8A7A9C" stroke-width="2" stroke-dasharray="7 6"'))
        q = p(0, 3.7)
        o.append(text(q[0], q[1], "燃料舱", 14, "#A89AB8", 700, "middle"))
    k, ang = 3.9, 16
    for sg in (-1, 1):
        # 单位闪电 → 缩放、朝外下方倾斜，根部贴在机身上
        seq = [(1.75 + x * k * 0.75, 3.35 - y * k) for x, y in BOLT_SHAPE]
        seq = rot(seq, ang, 1.75, 3.35)
        seq = [(sg * x, y) for x, y in seq]
        d = path_d([p(*q) for q in seq])
        fid = nid("jf")
        o.append(f'<path d="{d}" fill="none" stroke="{BOLT}" stroke-width="{0.32*s:.1f}" opacity="0.35" stroke-linejoin="round" filter="url(#blur3)"/>')
        o.append(f'<clipPath id="{fid}"><path d="{d}"/></clipPath><path d="{d}" fill="{CREAM}"/>')
        o.append(f'<g clip-path="url(#{fid})">' + "".join(band(p, y0, y1, col, -6, 6, 0.1, 80 + i) for i, (y0, y1, col) in
                                                          enumerate([(2.6, 2.9, TAN), (1.6, 1.85, BROWN), (0.6, 0.95, TAN), (-0.5, -0.2, BROWN)])) + "</g>")
        o.append(f'<path d="{d}" fill="none" stroke="{BOLT}" stroke-width="2.6" stroke-linejoin="round" filter="url(#glowS)"/>')
        tip = seq[4]
        q = p(*tip)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.45*s:.1f}" fill="{BOLT}" opacity="0.6" filter="url(#blur8)"/>')
        o.append(bolt(p, tip, (tip[0] + sg * 0.5, tip[1] - 0.9), seed=20 + sg, w=1.8))
    # 腹鳍：一道向下的小闪电
    seq = [(-0.32 + x * 1.0, 2.2 - y * 2.6) for x, y in BOLT_SHAPE]
    d = path_d([p(*q) for q in seq])
    o.append(f'<path d="{d}" fill="{CREAM}" stroke="{BOLT}" stroke-width="2.4" stroke-linejoin="round" filter="url(#glowS)"/>')
    return "".join(o)


# ================================================================ 整箭
def rocket(cx, gy, s, kind, flame=True):
    if kind == "mars":
        return (mars_engine(cx, gy, s, flame) + mars_fins(cx, gy - 3.4 * s, s, False) + mars_tank(cx, gy - 3.4 * s, s)
                + mars_nose(cx, gy - 11.4 * s, s))
    return (jup_engine(cx, gy, s, flame) + jup_fins(cx, gy - 3.4 * s, s, False) + jup_tank(cx, gy - 3.4 * s, s)
            + jup_nose(cx, gy - 11.4 * s, s))


SETS = {
    "mars": dict(col=ELITE, lab="ELITE · 精英", lab_dark=True, price="1,500", bg="#2A1626",
                 head="火星 · 赤沙 RED DUNE", theme="火山熔岩：火山口 + 黑曜晶柱 + 喷发",
                 flame=("赤沙尾焰", "FFE9A8 / FFB347 / FF5A1F + 黑烟 4A3A3C", ["#FFE9A8", "#FFB347", "#FF5A1F", "#4A3A3C"]),
                 effect="4 件：掠过门金币翻倍"),
    "jupiter": dict(col=EPIC, lab="EPIC · 史诗", lab_dark=False, price="5,000", bg="#221A3A",
                    head="木星 · 风暴 STORM", theme="雷属性：雷云 + 等离子球 + 风暴巨口 + 闪电",
                    flame=("风暴尾焰", "FFF4E0 / FFB36B / D9583A + 闪电 C9F2FF", ["#FFF4E0", "#FFB36B", "#D9583A", "#C9F2FF"]),
                    effect="4 件：每圈多 1 颗星尘碎片"),
}

# 每件四行规格：造型 / 材质（Roblox Material）/ 纹理（贴图，标「现有」的已在 art/textures）/ 特效（发光件 ≤ 6、粒子发射器 ≤ 2）
PARTS = [
    ("mars", "鼻锥", "火山口鼻锥", mars_nose, 54, 40, [
        ("造型", ["缩小的奥林匹斯火山，口里熔岩翻涌"]),
        ("材质", ["山体 Basalt 黑 2E1712 · 口沿 Slate", "熔岩河 / 火山口 Neon 橙 FF5A1F"]),
        ("纹理", ["tx_lava_crust 冷却层纹（新做）"]),
        ("特效", ["口上黑烟 Smoke ×1 · 火星 Particle ×1", "熔岩河 Neon 明暗流动 · 橙 PointLight"])]),
    ("mars", "燃料舱", "黑曜晶柱舱", mars_tank, 29, 40, [
        ("造型", ["六棱黑曜石柱，正面裂口像熔岩灯"]),
        ("材质", ["柱体 Glass 黑 · 小晶 Glass", "熔岩泡 Neon · 裂口边 Neon 橙"]),
        ("纹理", ["tx_lava_crack 裂缝（新做）"]),
        ("特效", ["熔岩泡上下漂（客户端 Tween）", "裂口 Neon 呼吸 · 无粒子"])]),
    ("mars", "发动机", "喷发口发动机", mars_engine, 37, -1, [
        ("造型", ["倒扣的火山口，岩牙口沿挂熔岩滴"]),
        ("材质", ["机身 Basalt · 口沿白热 Neon FFE9A8"]),
        ("纹理", ["tx_lava_crust · tx_lava_crack（新做）"]),
        ("特效", ["喷发焰 Beam + 火山弹 Particle ×1", "两侧黑烟 Smoke ×1 · 熔岩滴缓落"])]),
    ("mars", "尾翼", "熔岩舌尾翼", mars_fins, 39, 98, [
        ("造型", ["流出来半冷却的熔岩舌，翼尖在滴"]),
        ("材质", ["外壳 Basalt · 熔岩脉和前缘 Neon"]),
        ("纹理", ["tx_lava_crack 熔岩脉（新做）"]),
        ("特效", ["翼尖滴落 Particle ×1（重力）", "熔岩脉 Neon 明暗流动"])]),
    ("jupiter", "鼻锥", "雷云鼻锥", jup_nose, 56, 40, [
        ("造型", ["一团雷暴云 + 避雷针 + 电球"]),
        ("材质", ["云团 SmoothPlastic 奶油→紫灰", "电球 Neon · 避雷针 Metal"]),
        ("纹理", ["tx_jup_bands 云带（新做）", "小红斑 fx_swirl_red（现有）"]),
        ("特效", ["电球放电 Beam 2–3 道随机闪", "云团慢转 SpinFX · PointLight 青"])]),
    ("jupiter", "燃料舱", "等离子球舱", jup_tank, 29, 40, [
        ("造型", ["上下条带舱盖 + 中间等离子玻璃球"]),
        ("材质", ["球 Glass 紫（透明 0.4）· 舱盖 SmoothPlastic", "支柱 Metal · 电极 Neon"]),
        ("纹理", ["tx_jup_bands 舱盖条带（新做）"]),
        ("特效", ["电丝 Beam 6–7 道随机跳", "球内 PointLight 青紫"])]),
    ("jupiter", "发动机", "风暴巨口发动机", jup_engine, 33, -1, [
        ("造型", ["宽 6 喇叭巨口 + 两个特斯拉线圈"]),
        ("材质", ["喇叭 Metal · 口内 Neon · 线圈 Metal"]),
        ("纹理", ["tx_jup_bands · 口内 fx_swirl_red（现有）"]),
        ("特效", ["线圈电弧 Beam · 宽焰 Beam", "气旋贴图 UV 转 · 闪电 Particle ×1"])]),
    ("jupiter", "尾翼", "闪电尾翼", jup_fins, 39, 98, [
        ("造型", ["闪电形翼 ×2 + 小闪电腹鳍"]),
        ("材质", ["翼面 SmoothPlastic · 描边 Neon 青白"]),
        ("纹理", ["tx_jup_bands 条带（新做）"]),
        ("特效", ["电光沿边 Beam 贴图滚动", "翼尖放电 Spark Particle ×1"])]),
]

SPEC_COL = {"造型": "#FFFFFF", "材质": "#FF9A5A", "纹理": "#7FE3FF", "特效": "#7CF29A"}


def card(x, y, w, h, kind, slot, name, fn, sc, off, spec):
    st = SETS[kind]
    col = st["col"]
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="{col}" stroke-opacity="0.8" stroke-width="2.5"/>']
    out.append(pill(x + 18, y + 16, 158, 30, col, None, 0, 1))
    out.append(text(x + 97, y + 37, st["lab"], 15, "#3A2400" if st["lab_dark"] else "#FFFFFF", 900, "middle"))
    out.append(text(x + w - 18, y + 38, slot, 17, C["sub"], 800, "end"))
    out.append(text(x + 18, y + 84, name, 30, "#FFFFFF", 900))
    out.append(f'<circle cx="{x+w-100:.1f}" cy="{y+75}" r="10" fill="#FFC53D" stroke="#A26A00" stroke-width="2"/>')
    out.append(text(x + w - 18, y + 84, st["price"], 24, "#FFD84A", 900, "end"))
    out.append(text(x + 18, y + 112, "外观层 · 不改性能 · 可套在任意档位的" + slot, 15, C["sub"], 700))
    ay0, ay1 = y + 126, y + 446
    cid = nid("cardclip")
    out.append(f'<clipPath id="{cid}"><rect x="{x+10}" y="{ay0}" width="{w-20}" height="{ay1-ay0}" rx="14"/></clipPath>')
    out.append(f'<g clip-path="url(#{cid})"><rect x="{x+10}" y="{ay0}" width="{w-20}" height="{ay1-ay0}" rx="14" fill="{st["bg"]}"/>')
    out.append(f'<circle cx="{x+w/2:.1f}" cy="{(ay0+ay1)/2:.1f}" r="150" fill="{col}" opacity="0.1" filter="url(#blur30)"/>')
    by = (ay0 + 3.55 * sc + 18) if off < 0 else (ay1 - off)
    out.append(fn(x + w / 2, by, sc))
    out.append("</g>")
    ty = y + 476
    for key, lines in spec:
        kc = SPEC_COL[key]
        out.append(pill(x + 16, ty - 17, 50, 24, kc, None, 0, 0.16))
        out.append(text(x + 41, ty, key, 14, kc, 900, "middle"))
        for i, l in enumerate(lines):
            out.append(text(x + 76, ty + i * 21, l, 15, "#DCD8FF", 600))
        ty += 21 * len(lines) + 9
    return "".join(out)


def side_panel(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 42, "整箭 · 真实比例", 26, "#FFFFFF", 800))
    out.append(text(x + 22, y + 70, "4 件装齐：套装效果 + 专属尾焰 + 组装时专属演出", 16, C["sub"], 600))
    s = 17
    gy = y + 432
    out.append(f'<rect x="{x+12}" y="{y+86}" width="{w-24}" height="530" rx="14" fill="#100D2E"/>')
    out.append(rocket(x + 182, gy, s, "mars"))
    out.append(rocket(x + 462, gy, s, "jupiter"))
    cx0, cy0 = x + w - 52, gy
    k = s
    out.append(f'<rect x="{cx0-0.45*k:.1f}" y="{cy0-2.1*k:.1f}" width="{0.42*k:.1f}" height="{2.1*k:.1f}" fill="#2E3247"/>'
               f'<rect x="{cx0+0.03*k:.1f}" y="{cy0-2.1*k:.1f}" width="{0.42*k:.1f}" height="{2.1*k:.1f}" fill="#2E3247"/>'
               f'<rect x="{cx0-0.5*k:.1f}" y="{cy0-4.0*k:.1f}" width="{1.0*k:.1f}" height="{1.9*k:.1f}" fill="#3E63E0"/>'
               f'<rect x="{cx0-0.35*k:.1f}" y="{cy0-5.0*k:.1f}" width="{0.7*k:.1f}" height="{0.95*k:.1f}" rx="3" fill="#F1C99B"/>')
    out.append(text(cx0, cy0 + 20, "R15 5 格", 13, C["sub"], 700, "middle"))
    for cx, kind in ((x + 182, "mars"), (x + 462, "jupiter")):
        st = SETS[kind]
        out.append(text(cx, y + 576, st["head"].split(" ")[0] + " " + st["head"].split(" ")[1] + " " + st["head"].split(" ")[2], 22, st["col"], 900, "middle"))
        out.append(text(cx, y + 600, st["effect"], 14, C["sub"], 700, "middle"))
    # 专属尾焰
    ry = y + 660
    out.append(text(x + 22, ry, "专属尾焰（4 件装齐才换）", 22, "#FFFFFF", 800))
    ty = ry + 22
    for kind in ("mars", "jupiter"):
        st = SETS[kind]
        name, codes, cols = st["flame"]
        out.append(text(x + 22, ty + 30, name, 18, st["col"], 900))
        sx = x + 130
        for c in cols:
            out.append(f'<rect x="{sx}" y="{ty+12}" width="28" height="28" rx="7" fill="{c}" stroke="#FFFFFF" stroke-opacity="0.25"/>')
            sx += 34
        out.append(text(sx + 8, ty + 32, codes, 14, "#8C86BE", 700))
        ty += 44
    # 规则
    ty += 34
    out.append(text(x + 22, ty, "套装件制作规则", 22, "#FFFFFF", 800))
    rules = [(ELITE, "尺寸", ["只锁接口：上下接口环 4.4，各部位堆叠高度不变", "轮廓自由：宽 ≤ 6（巨口发动机 6），翼展 ≤ 9.5"]),
             ("#FF8A4A", "外观层", ["整件替换部件外观；性能仍看底下那件部件的档位", "空着外观格 = 部件原样"]),
             ("#9FF3FF", "认星球", ["造型跟星球属性走：火星火山（岩壳 / 熔岩 / 烟），木星雷（云 / 电）", "边框颜色 = 品级色，不是星球色"]),
             ("#7CF29A", "预算", ["每件发光件 ≤ 6、粒子发射器 ≤ 2；岩块 / 云团用 MeshPart", "气旋、条带用贴图，转动走 UV / SpinFX"])]
    ty += 36
    for col, head, lines in rules:
        out.append(f'<rect x="{x+22}" y="{ty-17}" width="6" height="{22 + 24*(len(lines)-1)}" rx="3" fill="{col}"/>')
        out.append(text(x + 38, ty, head, 17, col, 800))
        for i, l in enumerate(lines):
            out.append(text(x + 130, ty + i * 24, l, 15, "#DCD8FF", 600))
        ty += 24 * len(lines) + 14
    # 贴图与材质表
    ty += 16
    out.append(text(x + 22, ty, "贴图与材质表", 22, "#FFFFFF", 800))
    tex = [("#7FE3FF", "新做贴图", ["tx_lava_crust 冷却层纹 · tx_lava_crack 龟裂发光", "tx_jup_bands 云带（都是 256²，可平铺）"]),
           ("#7FE3FF", "现有贴图", ["fx_swirl_red 气旋 · fx_sparkle 星芒；烟用引擎 Smoke"]),
           ("#FF9A5A", "Roblox 材质", ["火星 Basalt / Slate / Glass（黑曜石）", "木星 SmoothPlastic / Metal / Glass；发光一律 Neon"])]
    ty += 34
    for col, head, lines in tex:
        out.append(f'<rect x="{x+22}" y="{ty-17}" width="6" height="{22 + 24*(len(lines)-1)}" rx="3" fill="{col}"/>')
        out.append(text(x + 38, ty, head, 17, col, 800))
        for i, l in enumerate(lines):
            out.append(text(x + 150, ty + i * 24, l, 15, "#DCD8FF", 600))
        ty += 24 * len(lines) + 12
    return "".join(out)


def defs():
    return A.defs() + f"""
<linearGradient id="marsBody" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{RUST_D}"/><stop offset="0.35" stop-color="{RUST_L}"/><stop offset="0.7" stop-color="{RUST}"/><stop offset="1" stop-color="#7A2416"/></linearGradient>
<linearGradient id="sandRock" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{SAND_L}"/><stop offset="0.55" stop-color="{SAND}"/><stop offset="1" stop-color="{OCHRE}"/></linearGradient>
<linearGradient id="marsCrystal" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFD0A8"/><stop offset="0.5" stop-color="#FF6A3A"/><stop offset="1" stop-color="#9A1E10"/></linearGradient>
<linearGradient id="lavaLiquid" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFB070"/><stop offset="1" stop-color="#C2442A"/></linearGradient>
<linearGradient id="rustBell" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#3A140C"/><stop offset="0.45" stop-color="{RUST}"/><stop offset="1" stop-color="#3A140C"/></linearGradient>
<linearGradient id="duneFlame" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFD9A8"/><stop offset="0.45" stop-color="{MARS_NEON}"/><stop offset="1" stop-color="{RUST}" stop-opacity="0.2"/></linearGradient>
<linearGradient id="canyonFin" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{RUST_L}"/><stop offset="0.6" stop-color="{RUST}"/><stop offset="1" stop-color="{RUST_D}"/></linearGradient>
<linearGradient id="brownBell" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#3A2214"/><stop offset="0.45" stop-color="{BROWN}"/><stop offset="1" stop-color="#3A2214"/></linearGradient>
<linearGradient id="stormFlame" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFE7C2"/><stop offset="0.5" stop-color="{JUP_NEON}"/><stop offset="1" stop-color="{SPOT}" stop-opacity="0.2"/></linearGradient>
<linearGradient id="tubeShade" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#3A2214" stop-opacity="0.55"/><stop offset="0.35" stop-color="#FFFFFF" stop-opacity="0.18"/><stop offset="0.7" stop-color="#000000" stop-opacity="0"/><stop offset="1" stop-color="#3A2214" stop-opacity="0.5"/></linearGradient>
<radialGradient id="roundShade" cx="0.4" cy="0.35" r="0.75"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.25"/><stop offset="0.6" stop-color="#000000" stop-opacity="0"/><stop offset="1" stop-color="#3A2214" stop-opacity="0.5"/></radialGradient>
<radialGradient id="lampGlow" cx="0.5" cy="0.5" r="0.6"><stop offset="0" stop-color="#FFB347"/><stop offset="0.7" stop-color="#C2200A"/><stop offset="1" stop-color="#4A0A06"/></radialGradient>
<radialGradient id="plasmaGlass" cx="0.45" cy="0.4" r="0.6"><stop offset="0" stop-color="#6A4ACF" stop-opacity="0.85"/><stop offset="0.7" stop-color="#2A1A6A" stop-opacity="0.9"/><stop offset="1" stop-color="#140C3A"/></radialGradient>
<linearGradient id="obsidian" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#5A2C20"/><stop offset="0.35" stop-color="#2E1712"/><stop offset="1" stop-color="#120605"/></linearGradient>
<linearGradient id="lavaFall" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFE9A8"/><stop offset="0.4" stop-color="#FFB347"/><stop offset="1" stop-color="#FF3D10"/></linearGradient>
<linearGradient id="eruptFlame" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFE9A8"/><stop offset="0.35" stop-color="#FFB347"/><stop offset="0.7" stop-color="#FF5A1F"/><stop offset="1" stop-color="#C2200A" stop-opacity="0.15"/></linearGradient>
<linearGradient id="basalt" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#2A1612"/><stop offset="0.4" stop-color="#5E342A"/><stop offset="1" stop-color="#2A1612"/></linearGradient>
<linearGradient id="lavaCore" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#C2442A"/><stop offset="0.5" stop-color="#FFB050"/><stop offset="1" stop-color="#C2442A"/></linearGradient>
<linearGradient id="stormCloud" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF6E2"/><stop offset="0.55" stop-color="{CREAM}"/><stop offset="1" stop-color="#B69AC8"/></linearGradient>
<radialGradient id="cycloneG" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="{SPOT_L}"/><stop offset="0.6" stop-color="{SPOT}"/><stop offset="1" stop-color="#7A2A18"/></radialGradient>
"""


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>']
    body.append(text(32, 64, "A-G1 · 星球套装 · 第一期", 42, "#FFFFFF", 900))
    body.append(pill(540, 30, 110, 44, "#FFFFFF", None, 0, 1))
    body.append(text(595, 61, "草稿", 24, "#17133C", 900, "middle"))
    body.append(text(668, 60, "火星 · 赤沙（精英）　木星 · 风暴（史诗）", 22, "#FFFFFF", 800))
    body.append(text(1712, 60, "M2 原画 · 对应 D1_星球套装方案 v0.3 · 价格取自 1.2 节", 17, C["sub"], 600, "end"))
    body.append(pill(32, 88, 200, 34, ELITE, None, 0, 1))
    body.append(text(132, 111, "火星 · 赤沙 · 精英", 17, "#3A2400", 900, "middle"))
    body.append(text(246, 111, SETS["mars"]["theme"], 17, "#DCD8FF", 700))
    body.append(pill(612, 88, 200, 34, EPIC, None, 0, 1))
    body.append(text(712, 111, "木星 · 风暴 · 史诗", 17, "#FFFFFF", 900, "middle"))
    body.append(text(826, 111, SETS["jupiter"]["theme"], 17, "#DCD8FF", 700))
    body.append(text(1712, 111, "v4 · 燃料舱取 B 版（黑曜晶柱 / 等离子球）", 16, "#8C86BE", 700, "end"))
    cw, ch, gap = (1712 - 28 - 3 * 16) / 4, 660, 16
    for i, part in enumerate(PARTS):
        r, c = i // 4, i % 4
        body.append(card(28 + c * (cw + gap), 140 + r * (ch + gap), cw, ch, *part))
    body.append(side_panel(1732, 140, 640, 1336))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    OUT_DIR.mkdir(exist_ok=True)
    out = OUT_DIR / "A-G1_火星赤沙_木星风暴套装.png"
    render(build(), W, H, str(out))
    print(out)
