"""A-C3 发射台与回收支架 L1–L6：L1–L4 照现有 CatchArms 造型整理，新增 L5 极光、L6 星环。
正立面：火箭在中间，左右两只臂立在发射台台面（DECK_Y 1.5）上、离中心 ARM_X 6.2；单位 studs，y 从台面算起。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from common import *

W, H = 2400, 1500
ARM_X, DECK = 6.2, 1.5
LV = [  # 名称, 高, 地脚, 主色, 固定, 分成, 窗口, 解锁价
    ("基础支架", 6.5, 0.5, "#9AA3B5", "100", "—", "0.16 s", "默认"),
    ("液压支架", 8, 0.6, "#3EA0FF", "250", "5%", "0.22 s", "300"),
    ("重型支架", 10, 0.8, "#FF8A2E", "550", "10%", "0.28 s", "1,500"),
    ("星辉支架", 12, 0.7, "#FFD43D", "1,100", "15%", "0.36 s", "4,000"),
    ("极光支架", 12.5, 0.8, "#4FE3D0", "3,000", "20%", "0.42 s", "20,000"),
    ("星环支架", 13, 0.9, "#FF9A2E", "9,000", "25%", "0.48 s", "300,000"),
]
STEEL, STEEL_D, CHROME = "#8E96A8", "#4A5064", "#D5DAE3"
GOLDG = "#FFE08A"
AUR_C, AUR_P, AUR_G, NAVY = "#4FE3D0", "#A46BFF", "#6CFFB0", "#1E2A5A"
PLAT, PLAT_L, BAND = "#E8ECF5", "#FFF1C9", "#FFE9A8"
LG, LG_L, LG_D = "#FFD050", "#FFF4C2", "#A8650F"   # 第 5 档（传说）金色
uid = [0]


def nid(p):
    uid[0] += 1
    return f"{p}{uid[0]}"


def pts(seq):
    return " L".join(f"{a:.1f},{b:.1f}" for a, b in seq)


def poly(seq, fill, extra=""):
    return f'<path d="M{pts(seq)} Z" fill="{fill}" {extra}/>'


def star4(x, y, r, col, op=1.0):
    k = 0.26
    return (f'<path d="M{x:.1f},{y-r:.1f} L{x+r*k:.1f},{y-r*k:.1f} L{x+r:.1f},{y:.1f} L{x+r*k:.1f},{y+r*k:.1f} '
            f'L{x:.1f},{y+r:.1f} L{x-r*k:.1f},{y+r*k:.1f} L{x-r:.1f},{y:.1f} L{x-r*k:.1f},{y-r*k:.1f} Z" fill="{col}" opacity="{op:.2f}"/>')


class Arm:
    """u：朝火箭方向（正），y：台面以上。"""

    def __init__(self, x0, gy, s, d):
        self.x0, self.gy, self.s, self.d = x0, gy, s, d

    def P(self, u, y):
        return (self.x0 + self.d * u * self.s, self.gy - y * self.s)

    def r(self, u0, y0, u1, y1, fill, extra=""):
        a, b = self.P(u0, y0), self.P(u1, y1)
        return f'<rect x="{min(a[0],b[0]):.1f}" y="{min(a[1],b[1]):.1f}" width="{abs(b[0]-a[0]):.1f}" height="{abs(b[1]-a[1]):.1f}" fill="{fill}" {extra}/>'

    def poly(self, seq, fill, extra=""):
        return poly([self.P(u, y) for u, y in seq], fill, extra)

    def line(self, u0, y0, u1, y1, col, w, extra=""):
        a, b = self.P(u0, y0), self.P(u1, y1)
        return f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{col}" stroke-width="{w:.1f}" stroke-linecap="round" {extra}/>'

    def circ(self, u, y, r, fill, extra=""):
        c = self.P(u, y)
        return f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r*self.s:.1f}" fill="{fill}" {extra}/>'

    def ell(self, u, y, rx, ry, fill, extra=""):
        c = self.P(u, y)
        return f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{rx*self.s:.1f}" ry="{ry*self.s:.1f}" fill="{fill}" {extra}/>'


# ---------------------------------------------------------------- L1–L4（照现有造型）
def arm1(A, h, f, col):
    o = [A.r(-0.9, 0, 0.9, f, C["graphite"])]
    o.append(A.r(-0.5, f, 0.5, h, col))
    o.append(A.r(0, h - 0.9, 2.6, h, col))
    o.append(A.r(2.4, h - 1.35, 2.8, h + 0.15, C["graphite"]))
    return "".join(o)


def arm2(A, h, f, col):
    yt = h - f
    sy = f + yt * 0.55
    o = [A.r(-1.0, 0, 1.0, f, C["graphite"]), A.r(-1.05, f - 0.12, 1.05, f, col)]
    for z in (-0.78, 0.78):
        o.append(A.r(z - 0.16, f, z + 0.16, sy - 0.2, CHROME))
    o.append(A.r(-0.6, f, 0.6, sy, C["graphite2"]))
    o.append(A.r(-0.7, sy - 0.15, 0.7, sy + 0.15, col))
    o.append(A.r(-0.35, sy, 0.35, h - 0.9, CHROME))
    o.append(A.r(-0.65, h - 1.0, 0.65, h, col))
    o.append(A.r(0.1, h - 0.9, 3.1, h - 0.1, col))
    o.append(A.r(2.7, h - 2.2, 3.2, h, C["graphite"]))
    o.append(A.r(3.15, h - 2.05, 3.27, h - 0.25, col))
    return "".join(o)


def arm3(A, h, f, col):
    yt = h - f
    o = [A.r(-1.3, 0, 1.3, f, STEEL_D), A.r(-1.33, f - 0.12, 1.33, f, col)]
    for x in (-0.6, 0.6):
        o.append(A.r(x - 0.25, f, x + 0.25, h - 0.3, STEEL_D))
        o.append(A.r(x - 0.17, f, x + 0.17, h - 0.3, STEEL))
    top = yt - 1.6
    for k in range(4):
        y0, y1 = f + 0.3 + top * k / 4, f + 0.3 + top * (k + 1) / 4
        o.append(A.line(-0.6, y0, 0.6, y1, STEEL_D, 0.18 * A.s))
        o.append(A.line(0.6, y0, -0.6, y1, STEEL_D, 0.18 * A.s))
        o.append(A.r(-0.8, y1 - 0.09, 0.8, y1 + 0.09, STEEL))
    ay = h - 0.8
    o.append(A.line(-1.15, f + 0.8, 1.6, ay - 0.5, STEEL_D, 0.5 * A.s))   # 外侧大油缸
    o.append(A.line(-1.15, f + 0.8, 0.0, ay - 2.6, CHROME, 0.26 * A.s))
    o.append(A.r(-1.55, ay - 0.75, -0.55, ay + 0.75, STEEL_D))         # 配重
    o.append(A.r(-0.5, ay - 0.5, 3.4, ay + 0.5, col))
    for dy in (0.6, -0.6):
        o.append(A.r(-0.5, ay + dy - 0.1, 3.4, ay + dy + 0.1, STEEL))
    for i in range(4):
        o.append(A.line(0.4 + i * 0.72, ay - 0.35, 0.75 + i * 0.72, ay + 0.35, C["yellow"], 0.13 * A.s))
    o.append(A.circ(0, ay, 0.95, STEEL, f'stroke="{STEEL_D}" stroke-width="2"'))
    o.append(A.circ(0, ay, 0.4, col))
    o.append(A.r(3.3, ay - 1.4, 3.9, ay + 0.6, STEEL_D))
    for k in range(4):
        y = ay - 1.2 + k * 0.45
        o.append(A.poly([(3.9, y), (4.15, y + 0.15), (3.9, y + 0.3)], CHROME))
    return "".join(o)


def arm4(A, h, f, col):
    yt = h - f
    o = [A.r(-1.2, 0, 1.2, f, C["white"]), A.r(-1.25, f - 0.15, 1.25, f, col), A.r(-1.25, -0.02, 1.25, 0.05, GOLDG, 'filter="url(#glowS)"')]
    segs = [(0, yt * 0.34, 1.2), (yt * 0.34 + 0.35, yt * 0.67, 1.04), (yt * 0.67 + 0.35, yt - 0.2, 0.9)]
    for i, (y0, y1, w) in enumerate(segs):
        o.append(A.r(-w / 2, f + y0, w / 2, f + y1, C["white"]))
        o.append(A.r(-0.05, f + y0 + 0.25, 0.05, f + y1 - 0.25, GOLDG, 'filter="url(#glowS)"'))
        o.append(A.r(-w / 2 - 0.06, f + y1 - 0.2, w / 2 + 0.06, f + y1, col))
        if i < 2:
            o.append(A.r(-w * 0.4, f + y1, w * 0.4, f + y1 + 0.35, GOLDG, 'filter="url(#glowS)" opacity="0.9"'))
    for y in (f + yt * 0.3, f + yt * 0.62):
        o.append(A.ell(0, y, 1.45, 0.32, "none", f'stroke="{col}" stroke-width="2.5" stroke-dasharray="7 5" opacity="0.9"'))
    ay = h - 0.9
    o.append(A.poly([(-0.6, ay + 0.6), (-1.9, ay + 1.4), (-1.6, ay - 0.2)], col))   # 外侧尾翼
    o.append(A.poly([(-0.2, ay - 0.45), (3.0, ay - 0.3), (3.3, ay), (3.0, ay + 0.35), (-0.2, ay + 0.5)], C["white"], f'stroke="#C9D1E0" stroke-width="1"'))
    o.append(A.poly([(0.6, ay + 0.45), (2.2, ay + 0.4), (1.0, ay + 1.05)], col))
    o.append(A.r(0.1, ay - 0.5, 3.0, ay - 0.4, GOLDG, 'filter="url(#glowS)"'))
    o.append(A.circ(0, ay, 0.55, col))
    for dy in (0.7, -0.7):
        o.append(A.poly([(3.0, ay + dy - 0.2), (4.0, ay + dy * 0.75 - 0.1), (4.0, ay + dy * 0.75 + 0.1), (3.0, ay + dy + 0.2)], C["white"]))
        o.append(A.circ(4.0, ay + dy * 0.75, 0.13, GOLDG, 'filter="url(#glowS)"'))
    o.append(A.ell(3.9, ay, 0.25, 0.55, GOLDG, 'opacity="0.55" filter="url(#glowS)"'))
    o.append(A.circ(0, h + 0.55, 0.32, GOLDG, 'filter="url(#glowS)"'))
    o.append(A.ell(0, h + 0.55, 0.7, 0.18, "none", f'stroke="{col}" stroke-width="2"'))
    for du, dy in ((-0.6, 1.2), (0.5, 1.4), (0.2, 0.9)):
        q = A.P(du, h + dy)
        o.append(star4(q[0], q[1], 0.18 * A.s, "#FFF6C8", 0.9))
    return "".join(o)


# ---------------------------------------------------------------- L5 极光
def arm5(A, h, f, col, big=False):
    yt = h - f
    o = []
    # 顶部极光光帘
    rng = random.Random(4)
    for k in range(9):
        u = -0.9 + k * 0.225
        hh = 1.4 + 1.2 * math.sin(k * 1.3) ** 2
        a, b = A.P(u, h + 0.2), A.P(u, h + 0.2 + hh)
        o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="url(#auroraUp)" stroke-width="{0.14*A.s:.1f}" stroke-linecap="round"/>')
    o.append(A.ell(0, h + 0.35, 1.0, 0.22, "none", f'stroke="{AUR_G}" stroke-width="{0.08*A.s:.1f}" filter="url(#glowS)"'))
    # 六边形地脚 + 青色底光
    o.append(A.poly([(-1.45, 0), (1.45, 0), (1.2, f), (-1.2, f)], NAVY, f'stroke="{AUR_C}" stroke-width="2"'))
    o.append(A.r(-1.5, -0.04, 1.5, 0.06, AUR_C, 'filter="url(#glowS)"'))
    # 水晶立柱（下宽上窄）
    col_pts = [(-0.68, f), (0.68, f), (0.45, h - 0.4), (-0.45, h - 0.4)]
    o.append(A.poly(col_pts, "url(#auroraCol)", f'stroke="#BFFBF2" stroke-width="2" opacity="0.92"'))
    for k in range(3):  # 柱内流光
        seq = [A.P(-0.25 + 0.25 * k + 0.12 * math.sin(t * 1.7 + k), f + 0.3 + t * (yt - 1.0) / 10) for t in range(11)]
        o.append(f'<path d="M{pts(seq)}" fill="none" stroke="#E6FFFB" stroke-width="{0.05*A.s:.1f}" opacity="0.7"/>')
    for k, y in enumerate((f + yt * 0.33, f + yt * 0.66)):
        o.append(A.r(-0.75 + k * 0.08, y - 0.12, 0.75 - k * 0.08, y + 0.12, NAVY, f'stroke="{AUR_C}" stroke-width="1.5"'))
    # 两条极光丝带绕柱（S 形）
    for k, colr in enumerate(("url(#ribbonC)", "url(#ribbonP)")):
        seq = []
        for i in range(41):
            t = i / 40
            y = f + 0.6 + t * (yt - 2.2)
            u = 1.15 * math.sin(t * math.pi * 3 + k * math.pi)
            seq.append(A.P(u, y))
        o.append(f'<path d="M{pts(seq)}" fill="none" stroke="{colr}" stroke-width="{0.28*A.s:.1f}" stroke-linecap="round" opacity="0.85"/>')
    ay = h - 1.0
    # 深蓝流线臂 + 底部极光灯带
    o.append(A.poly([(-0.5, ay - 0.45), (3.3, ay - 0.3), (3.65, ay), (3.3, ay + 0.35), (-0.5, ay + 0.55)], NAVY, f'stroke="#3A4C8A" stroke-width="1.5"'))
    o.append(A.poly([(0.2, ay - 0.42), (3.3, ay - 0.28), (3.3, ay - 0.16), (0.2, ay - 0.28)], "url(#ribbonC)", 'filter="url(#glowS)"'))
    o.append(A.poly([(0.5, ay + 0.5), (2.4, ay + 0.42), (0.9, ay + 1.05)], AUR_P))
    o.append(A.poly([(0, ay - 0.65), (0.55, ay), (0, ay + 0.65), (-0.55, ay)], "url(#auroraCol)", f'stroke="#E6FFFB" stroke-width="1.5"'))
    # 磁力爪：上下两片弯爪 + 磁场弧
    for sg in (1, -1):
        seq = [(3.4, ay + sg * 0.25), (3.9, ay + sg * 0.95), (4.55, ay + sg * 1.05), (4.85, ay + sg * 0.75), (4.35, ay + sg * 0.7), (3.75, ay + sg * 0.15)]
        o.append(A.poly(seq, NAVY, f'stroke="{AUR_C}" stroke-width="2"'))
        o.append(A.circ(4.85, ay + sg * 0.75, 0.12, "#E6FFFB", 'filter="url(#glowS)"'))
    for k, rr in enumerate((0.45, 0.7, 0.95)):
        c = A.P(4.55, ay)
        start, end = A.P(4.55 + 0.0, ay + rr), A.P(4.55, ay - rr)
        sweep = 1 if A.d > 0 else 0
        o.append(f'<path d="M{start[0]:.1f},{start[1]:.1f} A{rr*A.s*0.55:.1f},{rr*A.s:.1f} 0 0 {sweep} {end[0]:.1f},{end[1]:.1f}" fill="none" '
                 f'stroke="{AUR_C if k != 1 else AUR_P}" stroke-width="{0.06*A.s:.1f}" opacity="{0.9-0.2*k}" filter="url(#glowS)"/>')
    return "".join(o)


# ---------------------------------------------------------------- L6 星环
def ring_parts(A, u, y, rx, ry, rot, col, w, front):
    c = A.P(u, y)
    seq = []
    for i in range(31):
        t = (math.pi * i / 30) + (0 if front else math.pi)
        x, yy = rx * A.s * math.cos(t), ry * A.s * math.sin(t)
        a = math.radians(rot)
        seq.append((c[0] + x * math.cos(a) - yy * math.sin(a), c[1] + x * math.sin(a) + yy * math.cos(a)))
    ex = 'filter="url(#glowS)"' if front else 'opacity="0.5"'
    return f'<path d="M{pts(seq)}" fill="none" stroke="{col}" stroke-width="{w:.1f}" stroke-linecap="round" {ex}/>'


def gem(A, u, y, r, col):
    c = A.P(u, y)
    rr = r * A.s
    return (f'<path d="M{c[0]:.1f},{c[1]-rr:.1f} L{c[0]+rr*0.75:.1f},{c[1]:.1f} L{c[0]:.1f},{c[1]+rr:.1f} L{c[0]-rr*0.75:.1f},{c[1]:.1f} Z" fill="{col}" stroke="{LG_L}" stroke-width="1.5"/>'
            f'<circle cx="{c[0]-rr*0.2:.1f}" cy="{c[1]-rr*0.3:.1f}" r="{rr*0.22:.1f}" fill="#FFFFFF" opacity="0.85"/>')


def l6_shards(A, cy, rx, ry, n, seed, front):
    rng = random.Random(seed)
    o = []
    for i in range(n):
        t = 2 * math.pi * i / n + 0.4
        if (math.sin(t) > 0) != front:
            continue
        c = A.P(rx * math.cos(t), cy + ry * math.sin(t))
        r = A.s * 0.24 * rng.uniform(0.8, 1.2)
        rot = rng.uniform(-35, 35)
        o.append(f'<path d="M{c[0]:.1f},{c[1]-r:.1f} L{c[0]+r*0.6:.1f},{c[1]:.1f} L{c[0]:.1f},{c[1]+r:.1f} L{c[0]-r*0.6:.1f},{c[1]:.1f} Z" '
                 f'fill="{"url(#goldBodyC)" if i % 2 else LG_L}" stroke="#FFB33D" stroke-width="1.2" transform="rotate({rot:.0f} {c[0]:.1f} {c[1]:.1f})" opacity="{1 if front else 0.6}"/>')
    return "".join(o)


def arm6(A, h, f, col, big=False):
    """L6 星环：照第 5 档（传说）部件的设计思路——金橙主色、彩虹光带、悬浮碎片、王冠 + 宝石、曲率环式的星环。"""
    yt = h - f
    o = []
    rings = [(f + yt * 0.22, 1.65, 0.38, -10), (f + yt * 0.48, 1.5, 0.34, 12), (f + yt * 0.72, 1.35, 0.3, -6)]
    sh_y, sh_rx, sh_ry = f + yt * 0.5, 2.15, 0.55
    c0 = A.P(0, sh_y)
    o.append(f'<ellipse cx="{c0[0]:.1f}" cy="{c0[1]:.1f}" rx="{sh_rx*A.s:.1f}" ry="{sh_ry*A.s:.1f}" fill="none" stroke="{LG}" stroke-width="1.2" stroke-dasharray="4 7" opacity="0.5"/>')
    o.append(l6_shards(A, sh_y, sh_rx, sh_ry, 6, 21, False))
    for y, rx, ry, rot in rings:
        o.append(ring_parts(A, 0, y, rx, ry, rot, LG, 0.2 * A.s, False))
    # 金色地脚 + 彩虹带 + 宝石
    o.append(A.r(-1.5, 0, 1.5, f, "url(#goldBodyC)", f'rx="{0.25*A.s:.1f}" stroke="{LG_D}" stroke-width="1.5"'))
    o.append(A.r(-1.5, f * 0.42, 1.5, f * 0.6, "url(#rainbowH)"))
    o.append(A.r(-1.55, -0.04, 1.55, 0.06, LG, 'filter="url(#glowS)"'))
    # 立柱：白身 + 金色竖肋 + 金环分段（环上彩虹带）
    o.append(A.poly([(-0.72, f), (0.72, f), (0.55, h - 0.5), (-0.55, h - 0.5)], "url(#whiteBodyC)", 'stroke="#B9C1D2" stroke-width="1.5"'))
    for du in (-0.38, 0.38):
        o.append(A.line(du, f + 0.25, du * 0.78, h - 0.7, LG, 0.11 * A.s))
    for y in (f + yt * 0.35, f + yt * 0.6, h - 0.5):
        o.append(A.r(-0.76, y - 0.15, 0.76, y + 0.15, "url(#goldBodyC)", f'stroke="{LG_D}" stroke-width="1"'))
        o.append(A.r(-0.76, y - 0.03, 0.76, y + 0.03, "url(#rainbowH)"))
    ay = h - 1.1
    # 白臂 + 金脊 + 彩虹光带
    o.append(A.poly([(0, ay - 0.38), (3.4, ay - 0.27), (3.4, ay + 0.27), (0, ay + 0.42)], "url(#whiteBodyC)", 'stroke="#B9C1D2" stroke-width="1.5"'))
    o.append(A.poly([(0.4, ay + 0.4), (2.6, ay + 0.3), (0.9, ay + 0.95)], "url(#goldBodyC)", f'stroke="{LG_D}" stroke-width="1"'))
    o.append(A.r(0.6, ay - 0.07, 3.35, ay + 0.07, "url(#rainbowH)"))
    # 关节：金环 + 彩虹内线 + 中心宝石
    o.append(A.circ(0, ay, 0.95, "none", f'stroke="{LG}" stroke-width="{0.24*A.s:.1f}" filter="url(#glowS)"'))
    o.append(A.circ(0, ay, 0.8, "none", 'stroke="url(#rainbowH)" stroke-width="2"'))
    o.append(gem(A, 0, ay, 0.38, "#FF5E7A"))
    # C 形金爪（开口朝火箭），内圈彩虹，两端红蓝宝石
    c = A.P(4.35, ay)
    r = 0.95 * A.s
    toward = A.d
    ang = [math.radians(a) for a in range(40, 321, 8)]
    seq = [(c[0] + toward * r * math.cos(t), c[1] + r * math.sin(t)) for t in ang]
    o.append(f'<path d="M{pts(seq)}" fill="none" stroke="url(#goldBodyC)" stroke-width="{0.36*A.s:.1f}" stroke-linecap="round"/>')
    seq2 = [(c[0] + toward * r * 0.86 * math.cos(t), c[1] + r * 0.86 * math.sin(t)) for t in ang]
    o.append(f'<path d="M{pts(seq2)}" fill="none" stroke="url(#rainbowH)" stroke-width="{0.07*A.s:.1f}" stroke-linecap="round"/>')
    for t, gc in ((ang[0], "#4F8BFF"), (ang[-1], "#FF5E7A")):
        u = 4.35 + r / A.s * math.cos(t)
        yy = ay - math.sin(t) * 0.95
        o.append(gem(A, u, yy, 0.22, gc))
    for y, rx, ry, rot in rings:  # 星环：外金内彩虹（同曲率发动机的环）
        o.append(ring_parts(A, 0, y, rx, ry, rot, LG, 0.2 * A.s, True))
        o.append(ring_parts(A, 0, y, rx * 0.93, ry * 0.93, rot, "url(#rainbowH)", 0.05 * A.s, True))
    o.append(l6_shards(A, sh_y, sh_rx, sh_ry, 6, 21, True))
    # 柱顶：金冠托一颗带环的彩虹宝石
    top = h - 0.35
    o.append(A.r(-0.8, top - 0.15, 0.8, top + 0.3, "url(#goldBodyC)", f'stroke="{LG_D}" stroke-width="1"'))
    for k, du in enumerate((-0.68, -0.34, 0.0, 0.34, 0.68)):
        hh = 0.55 if k in (0, 4) else (0.75 if k in (1, 3) else 0.0)
        if hh:
            o.append(A.poly([(du - 0.15, top + 0.3), (du, top + 0.3 + hh), (du + 0.15, top + 0.3)], LG, f'stroke="{LG_D}" stroke-width="1"'))
            o.append(A.circ(du, top + 0.3 + hh, 0.07, LG_L))
    gc = A.P(0, h + 0.95)
    o.append(f'<circle cx="{gc[0]:.1f}" cy="{gc[1]:.1f}" r="{1.0*A.s:.1f}" fill="{LG}" opacity="0.28" filter="url(#blur8)"/>')
    o.append(ring_parts(A, 0, h + 0.95, 1.1, 0.24, -14, LG, 0.1 * A.s, False))
    gr = 0.5 * A.s
    o.append(f'<path d="M{gc[0]:.1f},{gc[1]-gr*1.3:.1f} L{gc[0]+gr*0.95:.1f},{gc[1]:.1f} L{gc[0]:.1f},{gc[1]+gr*1.15:.1f} L{gc[0]-gr*0.95:.1f},{gc[1]:.1f} Z" fill="url(#rainbowV)" stroke="#FFFFFF" stroke-width="2" filter="url(#glowS)"/>')
    o.append(ring_parts(A, 0, h + 0.95, 1.1, 0.24, -14, LG, 0.1 * A.s, True))
    for du, dy in ((-0.9, 1.7), (0.8, 1.9)):
        q = A.P(du, h + dy)
        o.append(star4(q[0], q[1], 0.2 * A.s, "#FFF6C8", 0.95))
    return "".join(o)

ARMS = [arm1, arm2, arm3, arm4, arm5, arm6]


def pad(cx, gy, s, half=8.0, level=1):
    o = [f'<rect x="{cx-half*s:.1f}" y="{gy-DECK*s:.1f}" width="{2*half*s:.1f}" height="{DECK*s:.1f}" rx="{0.3*s:.1f}" fill="{C["graphite"]}"/>',
         f'<rect x="{cx-half*s:.1f}" y="{gy-DECK*s:.1f}" width="{2*half*s:.1f}" height="{0.3*s:.1f}" rx="{0.15*s:.1f}" fill="{C["graphite2"]}"/>',
         f'<line x1="{cx-(half-0.9)*s:.1f}" y1="{gy-(DECK-0.15)*s:.1f}" x2="{cx+(half-0.9)*s:.1f}" y2="{gy-(DECK-0.15)*s:.1f}" stroke="{C["orange"]}" stroke-width="{max(2,0.12*s):.1f}" stroke-dasharray="{0.6*s:.1f} {0.4*s:.1f}"/>']
    if level == 6:  # 台面外圈星环光带（只有 L6）
        o.append(f'<ellipse cx="{cx:.1f}" cy="{gy-DECK*s:.1f}" rx="{(half-0.4)*s:.1f}" ry="{0.55*s:.1f}" fill="none" stroke="{LG}" stroke-width="{max(2,0.16*s):.1f}" filter="url(#glowS)"/>')
        o.append(f'<ellipse cx="{cx:.1f}" cy="{gy-DECK*s:.1f}" rx="{(half-0.75)*s:.1f}" ry="{0.47*s:.1f}" fill="none" stroke="url(#rainbowH)" stroke-width="{max(1.5,0.05*s):.1f}"/>')
    if level == 5:
        o.append(f'<ellipse cx="{cx:.1f}" cy="{gy-DECK*s:.1f}" rx="{(half-0.6)*s:.1f}" ry="{0.5*s:.1f}" fill="none" stroke="{AUR_C}" stroke-width="{max(1.5,0.08*s):.1f}" opacity="0.6"/>')
    return "".join(o)


def ghost_rocket(cx, gy, s, top=15.5):
    y0 = gy - DECK * s
    yt = y0 - top * s
    d = (f"M{cx-2*s:.1f},{y0:.1f} L{cx-2*s:.1f},{yt+3.2*s:.1f} Q{cx-1.9*s:.1f},{yt+1.0*s:.1f} {cx:.1f},{yt:.1f} "
         f"Q{cx+1.9*s:.1f},{yt+1.0*s:.1f} {cx+2*s:.1f},{yt+3.2*s:.1f} L{cx+2*s:.1f},{y0:.1f} Z")
    return f'<path d="{d}" fill="#FFFFFF" fill-opacity="0.04" stroke="#8C86BE" stroke-width="2" stroke-dasharray="7 6"/>'


def bracket(cx, gy, s, lvl):
    name, h, f, col = LV[lvl - 1][:4]
    o = [ghost_rocket(cx, gy, s, 14.8), pad(cx, gy, s, 8.0, lvl)]
    for side in (-1, 1):
        A = Arm(cx + side * ARM_X * s, gy - DECK * s, s, -side)
        o.append(ARMS[lvl - 1](A, h, f, col))
    return "".join(o)


# ---------------------------------------------------------------- 版面
def overview(x, y, w, hh):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{hh}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 42, "L1–L6 递进总览 · 正立面（同一比例）", 26, "#FFFFFF", 800))
    out.append(text(x + 520, y + 41, "越高越亮：L1–L4 照现有模型；L5 / L6 臂高 12.5 / 13（夹在燃料舱顶和鼻锥的接口处），高度递进靠柱顶装饰", 18, C["sub"], 600))
    s = 20.5
    gy = y + 560
    cw = (w - 24) / 6
    out.append(f'<rect x="{x+12}" y="{y+60}" width="{w-24}" height="{gy-y-40}" rx="14" fill="#100D2E"/>')
    for i in range(6):
        cx = x + 12 + cw * (i + 0.5)
        if i >= 4:
            out.append(f'<rect x="{cx-cw/2+4:.1f}" y="{y+64}" width="{cw-8:.1f}" height="{gy-y-48}" rx="12" fill="{LV[i][3]}" opacity="0.06"/>')
        out.append(bracket(cx, gy, s, i + 1))
        name, h, f, col, bonus, share, win, cost = LV[i]
        ty = gy + 50
        out.append(text(cx, ty, f"L{i+1} · {name}", 24, col, 900, "middle"))
        if i >= 4:
            out.append(pill(cx + 92, ty - 22, 46, 26, col, None, 0, 1))
            out.append(text(cx + 115, ty - 3, "新", 15, "#101326", 900, "middle"))
        out.append(text(cx, ty + 28, f"臂高 {h:g} · 固定 {bonus} · 分成 {share}", 16, "#DCD8FF", 700, "middle"))
        out.append(text(cx, ty + 52, f"完美窗口 {win} · 解锁 {cost}", 16, C["sub"], 700, "middle"))
    return "".join(out)


DETAIL = {
    5: dict(title="L5 · 极光支架", col=AUR_C, s=31, sub="青紫流光 · 臂高 12.5，连光帘总高约 15.5 · 解锁 20,000",
            notes=[("造型", ["水晶立柱，下宽上窄，柱里有极光流动", "两条极光丝带呈 S 形绕柱", "深蓝流线臂，底部一条极光灯带",
                            "磁力爪：上下两片弯爪 + 中间三道磁场弧", "柱顶一排竖向极光光帘（和木星极光同一套）"]),
                   ("尺寸", ["清单原写高 14：火箭只有 14.8 高，夹爪会夹到鼻锥", "→ 臂高 12.5（夹在燃料舱顶接口），光帘把总高做到约 15.5"]),
                   ("配色", ["4FE3D0 青 · A46BFF 紫 · 6CFFB0 绿 · 1E2A5A 深蓝"]),
                   ("待机", ["光帘缓慢流动，丝带绕柱慢转，磁场弧呼吸"]),
                   ("接住", ["一道极光波沿臂冲进爪子，磁场弧闪白", "台面外圈泛起一圈青紫波纹"]),
                   ("做法", ["Beam + 贴图 UV 滚动做光帘 / 丝带 / 灯带", "PulseFX 做磁场弧，SpinFX 转丝带"])],
            swatch=[AUR_C, AUR_P, AUR_G, NAVY]),
    6: dict(title="L6 · 星环支架", col="#FF9A2E", s=28, sub="照第 5 档（传说）部件思路 · 臂高 13，连宝石总高约 16 · 满级",
            notes=[("造型", ["白身立柱 + 金色竖肋，三道金环分段，环上彩虹细带", "三道星环：外金内彩虹（和曲率发动机的环同一套）",
                            "关节是金环 + 中心红宝石；白臂金脊 + 彩虹光带", "C 形金爪，内圈彩虹，两端红蓝宝石", "柱顶金冠托一颗带环的彩虹宝石"]),
                   ("尺寸", ["清单原写高 16：会高过火箭顶（14.8）", "→ 臂高 13（夹在鼻锥底接口），冠和宝石把总高做到约 16"]),
                   ("台面", ["发射台外圈一道金环 + 彩虹细环（只有 L6 有）"]),
                   ("待机", ["星环相邻反向慢转，6 片金色碎片绕柱飞，宝石闪光"]),
                   ("接住", ["碎片向爪子聚拢，金环冲击波从爪子向外扩散", "台面金环亮一圈，彩虹细环跟着转一圈"]),
                   ("做法", ["和第 5 档部件共用：金橙主色、彩虹光带、悬浮碎片（SpinFX）", "冲击波复用 ShowFX.ring；配色 FF9A2E · FFD050 · FFF4C2 · 彩虹"])],
            swatch=["#FF9A2E", LG, LG_L, C["white"]]),
}


def detail(x, y, w, hh, lvl):
    d = DETAIL[lvl]
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{hh}" rx="20" fill="#17133C" stroke="{d["col"]}" stroke-opacity="0.7" stroke-width="2.5"/>']
    out.append(text(x + 22, y + 44, d["title"], 30, d["col"], 900))
    out.append(text(x + 260, y + 42, d["sub"], 18, C["sub"], 700))
    dw = 470
    s = d["s"]
    out.append(f'<rect x="{x+14}" y="{y+62}" width="{dw}" height="{hh-76}" rx="14" fill="#100D2E"/>')
    out.append(f'<circle cx="{x+14+dw*0.6:.1f}" cy="{y+hh*0.42:.1f}" r="200" fill="{d["col"]}" opacity="0.10" filter="url(#blur30)"/>')
    cid = nid("dclip")
    out.append(f'<clipPath id="{cid}"><rect x="{x+14}" y="{y+62}" width="{dw}" height="{hh-76}" rx="14"/></clipPath><g clip-path="url(#{cid})">')
    gy = y + hh - 34
    cx = x + 14 + 2.2 * s     # 火箭中心在左边，右侧一只臂
    name, h, f, col = LV[lvl - 1][:4]
    out.append(ghost_rocket(cx, gy, s, 14.8))
    out.append(pad(cx + 2.5 * s, gy, s, 8.0, lvl))
    A = Arm(cx + ARM_X * s, gy - DECK * s, s, -1)
    out.append(ARMS[lvl - 1](A, h, f, col, True))
    out.append("</g>")
    tx, ty = x + dw + 44, y + 92
    for head, lines in d["notes"]:
        out.append(f'<rect x="{tx}" y="{ty-17}" width="6" height="{22 + 26*(len(lines)-1)}" rx="3" fill="{d["col"]}"/>')
        out.append(text(tx + 16, ty, head, 18, d["col"], 800))
        for i, l in enumerate(lines):
            out.append(text(tx + 76, ty + i * 26, l, 17, "#DCD8FF", 600))
        ty += 26 * len(lines) + 16
    sx = tx
    for c in d["swatch"]:
        out.append(f'<rect x="{sx}" y="{y+hh-60}" width="34" height="34" rx="9" fill="{c}" stroke="#FFFFFF" stroke-opacity="0.3"/>')
        out.append(text(sx + 42, y + hh - 37, c.lstrip("#"), 13, "#8C86BE", 700))
        sx += 120
    return "".join(out)


def defs():
    return glow_filters() + f"""
<linearGradient id="auroraUp" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="{AUR_G}" stop-opacity="0.95"/><stop offset="0.5" stop-color="{AUR_C}" stop-opacity="0.6"/><stop offset="1" stop-color="{AUR_P}" stop-opacity="0"/></linearGradient>
<linearGradient id="auroraCol" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="{AUR_C}" stop-opacity="0.85"/><stop offset="0.55" stop-color="#7FB6FF" stop-opacity="0.7"/><stop offset="1" stop-color="{AUR_P}" stop-opacity="0.85"/></linearGradient>
<linearGradient id="ribbonC" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{AUR_C}" stop-opacity="0.2"/><stop offset="0.5" stop-color="{AUR_G}"/><stop offset="1" stop-color="{AUR_C}" stop-opacity="0.2"/></linearGradient>
<linearGradient id="ribbonP" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{AUR_P}" stop-opacity="0.2"/><stop offset="0.5" stop-color="#D2A8FF"/><stop offset="1" stop-color="{AUR_P}" stop-opacity="0.2"/></linearGradient>
<linearGradient id="platCol" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#B9C1D2"/><stop offset="0.4" stop-color="#FFFFFF"/><stop offset="1" stop-color="#C9D1E0"/></linearGradient>
<linearGradient id="goldBodyC" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#B8761A"/><stop offset="0.35" stop-color="#FFE27A"/><stop offset="0.7" stop-color="#FFD050"/><stop offset="1" stop-color="#A8650F"/></linearGradient>
<linearGradient id="whiteBodyC" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#B9C1D2"/><stop offset="0.35" stop-color="#FFFFFF"/><stop offset="0.7" stop-color="#E9ECF4"/><stop offset="1" stop-color="#A2AABD"/></linearGradient>
<radialGradient id="miniPlanet" cx="0.35" cy="0.3" r="0.75"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.5" stop-color="{PLAT_L}"/><stop offset="1" stop-color="#D8B45A"/></radialGradient>
"""


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>']
    body.append(text(32, 64, "A-C3 · 发射台与回收支架 L1–L6", 42, "#FFFFFF", 900))
    body.append(text(720, 62, "M2 原画 · 对应 M6 支架、F12 升级 · 数值取自经济数值表 v3 第 5 节（以 Economy 为准）", 19, C["sub"], 600))
    body.append(overview(28, 92, 2344, 690))
    body.append(detail(28, 798, 1164, 678, 5))
    body.append(detail(1208, 798, 1164, 678, 6))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / "A-C3_发射台与回收支架.png"
    render(build(), W, H, str(out))
    print(out)
