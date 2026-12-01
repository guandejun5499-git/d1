"""A-C4 家园店铺 ×3：回收站（出售）、机器人蛋台（悬浮展示台）、Robux 礼包台。
店位在家园左侧 x = −31.2，z = −15.6 / 0 / 15.6，正面朝 +X（家园中心）；占地沿用 7.6 × 7.6。
主画面是站在家园中心朝 −X 看的正立面：画面左 = +Z（Roll 区一侧），画面右 = −Z（发射台 / 出生点一侧）。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from common import *

W, H = 2400, 1500
GREEN, GOLD, GOLD_D, CYAN, PURPLE = "#3BD85C", "#FFC53D", "#A8650F", "#4FD8FF", "#A46BFF"
uid = [0]


def nid(p):
    uid[0] += 1
    return f"{p}{uid[0]}"


def pts(seq):
    return " L".join(f"{a:.1f},{b:.1f}" for a, b in seq)


class F:
    def __init__(self, cx, gy, s):
        self.cx, self.gy, self.s = cx, gy, s

    def P(self, x, y):
        return (self.cx + x * self.s, self.gy - y * self.s)

    def r(self, x0, y0, x1, y1, fill, extra=""):
        a, b = self.P(x0, y1), self.P(x1, y0)
        return f'<rect x="{a[0]:.1f}" y="{a[1]:.1f}" width="{b[0]-a[0]:.1f}" height="{b[1]-a[1]:.1f}" fill="{fill}" {extra}/>'

    def poly(self, seq, fill, extra=""):
        return f'<path d="M{pts([self.P(x, y) for x, y in seq])} Z" fill="{fill}" {extra}/>'

    def circ(self, x, y, r, fill, extra=""):
        c = self.P(x, y)
        return f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r*self.s:.1f}" fill="{fill}" {extra}/>'

    def ell(self, x, y, rx, ry, fill, extra=""):
        c = self.P(x, y)
        return f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{rx*self.s:.1f}" ry="{ry*self.s:.1f}" fill="{fill}" {extra}/>'

    def text(self, x, y, t, size, fill, weight=800, anchor="middle"):
        c = self.P(x, y)
        return text(c[0], c[1], t, size, fill, weight, anchor)


def star4(x, y, r, col, op=1.0):
    k = 0.26
    return (f'<path d="M{x:.1f},{y-r:.1f} L{x+r*k:.1f},{y-r*k:.1f} L{x+r:.1f},{y:.1f} L{x+r*k:.1f},{y+r*k:.1f} '
            f'L{x:.1f},{y+r:.1f} L{x-r*k:.1f},{y+r*k:.1f} L{x-r:.1f},{y:.1f} L{x-r*k:.1f},{y-r*k:.1f} Z" fill="{col}" opacity="{op:.2f}"/>')


def coin(x, y, r):
    return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="{GOLD}" stroke="#A26A00" stroke-width="{max(1.5,r*0.18):.1f}"/>'
            f'<circle cx="{x-r*0.25:.1f}" cy="{y-r*0.25:.1f}" r="{r*0.3:.1f}" fill="#FFF1B0" opacity="0.8"/>')


def prompt(f, x, y, label):
    c = f.P(x, y)
    w = 54 + len(label) * 17
    return (pill(c[0] - w / 2, c[1] - 20, w, 40, "#101326", "#FFFFFF", 2, 0.92, 10)
            + f'<rect x="{c[0]-w/2+8:.1f}" y="{c[1]-13:.1f}" width="26" height="26" rx="6" fill="#FFFFFF"/>'
            + text(c[0] - w / 2 + 21, c[1] + 6, "E", 17, "#101326", 900, "middle")
            + text(c[0] - w / 2 + 44, c[1] + 7, label, 17, "#FFFFFF", 800))


# ---------------------------------------------------------------- 回收站
def hint(f, y, label, col, icon=None):
    """头顶 UI 提示牌（BillboardGui）：胶囊 + 下指小三角。"""
    c = f.P(0, y)
    w = 60 + len(label) * 21 + (30 if icon else 0)
    o = [pill(c[0] - w / 2, c[1] - 24, w, 48, "#101326", col, 3, 0.95, 14),
         f'<path d="M{c[0]-10:.1f},{c[1]+24:.1f} L{c[0]:.1f},{c[1]+38:.1f} L{c[0]+10:.1f},{c[1]+24:.1f} Z" fill="{col}"/>']
    tx = c[0] - w / 2 + 26
    if icon == "coin":
        o.append(coin(tx + 6, c[1], 11))
        tx += 30
    elif icon == "rs":
        o.append(pill(tx - 6, c[1] - 13, 36, 26, GOLD, None, 0, 1, 6) + text(tx + 12, c[1] + 6, "R$", 15, "#3A2508", 900, "middle"))
        tx += 40
    o.append(text(tx, c[1] + 8, label, 21, "#FFFFFF", 900))
    return "".join(o)


def recycler(f, fx=True):
    """回收站（简化版，11-30 用户要求）：一只大回收桶 + 顶部绿色投料口 + 正面回收标志，名字放头顶提示牌。"""
    s = f.s
    o = [f.r(-3.4, 0, 3.4, 0.4, C["graphite"], f'rx="{0.15*s:.1f}"')]
    o.append(f.poly([(-2.3, 0.4), (2.3, 0.4), (2.6, 4.4), (-2.6, 4.4)], "url(#wallW)", 'stroke="#C9CFDC" stroke-width="1.5"'))
    o.append(f.poly([(-2.42, 1.1), (2.42, 1.1), (2.46, 1.5), (-2.46, 1.5)], GREEN))
    o.append(f.r(-2.85, 4.4, 2.85, 5.0, C["graphite"], f'rx="{0.2*s:.1f}"'))
    o.append(f.ell(0, 5.0, 2.5, 0.38, "#0E1A14", f'stroke="{GREEN}" stroke-width="{0.12*s:.1f}" filter="url(#glowS)"'))
    # 回收标志：绿色圆 + 三个首尾相接的弧形箭头
    c = f.P(0, 2.85)
    r = 0.95 * s
    o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r*1.18:.1f}" fill="#173A22"/>')
    for k in range(3):
        a0 = math.radians(-90 + k * 120 + 12)
        a1 = math.radians(-90 + k * 120 + 100)
        p0 = (c[0] + r * 0.72 * math.cos(a0), c[1] + r * 0.72 * math.sin(a0))
        p1 = (c[0] + r * 0.72 * math.cos(a1), c[1] + r * 0.72 * math.sin(a1))
        o.append(f'<path d="M{p0[0]:.1f},{p0[1]:.1f} A{r*0.72:.1f},{r*0.72:.1f} 0 0 1 {p1[0]:.1f},{p1[1]:.1f}" fill="none" stroke="{GREEN}" stroke-width="{0.2*r:.1f}" stroke-linecap="round"/>')
        tx, ty = -math.sin(a1), math.cos(a1)
        nx, ny = math.cos(a1), math.sin(a1)
        hs = 0.22 * r
        o.append(f'<path d="M{p1[0]+tx*hs*1.4:.1f},{p1[1]+ty*hs*1.4:.1f} L{p1[0]+nx*hs:.1f},{p1[1]+ny*hs:.1f} L{p1[0]-nx*hs:.1f},{p1[1]-ny*hs:.1f} Z" fill="{GREEN}"/>')
    if fx:  # 部件化成光点落进投料口；金币从口里跳出
        rng = random.Random(4)
        for k in range(7):
            t = k / 6
            x = 1.8 - t * 1.8 + rng.uniform(-0.15, 0.15)
            y = 7.0 - t * 1.8
            q = f.P(x, y)
            o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{(0.1 + 0.08*(1-t))*s:.1f}" fill="#B6FFC8" opacity="{0.4+0.6*t:.2f}" filter="url(#glowS)"/>')
        for x, y in ((-1.6, 5.9), (-2.3, 6.5), (-1.1, 6.6)):
            q = f.P(x, y)
            o.append(coin(q[0], q[1], 0.2 * s))
    o.append(hint(f, 8.1, "回收站 · 出售", GREEN, "coin"))
    return "".join(o)


# ---------------------------------------------------------------- 机器人蛋台
def egg_shape(f, x, y, hgt, wid, kind="jupiter"):
    c = f.P(x, y)
    hh, ww = hgt * f.s, wid * f.s
    d = (f"M{c[0]:.1f},{c[1]-hh*0.55:.1f} C{c[0]+ww*0.62:.1f},{c[1]-hh*0.55:.1f} {c[0]+ww*0.55:.1f},{c[1]+hh*0.45:.1f} {c[0]:.1f},{c[1]+hh*0.45:.1f} "
         f"C{c[0]-ww*0.55:.1f},{c[1]+hh*0.45:.1f} {c[0]-ww*0.62:.1f},{c[1]-hh*0.55:.1f} {c[0]:.1f},{c[1]-hh*0.55:.1f} Z")
    cid = nid("egg")
    o = [f'<clipPath id="{cid}"><path d="{d}"/></clipPath>']
    base = {"moon": "#E4E8F2", "jupiter": "#D9B48A", "neptune": "#2F5BD8"}[kind]
    o.append(f'<path d="{d}" fill="{base}"/>')
    g = [f'<g clip-path="url(#{cid})">']
    if kind == "jupiter":
        for k, (yy, col) in enumerate(((-0.35, "#9A6A48"), (-0.12, "#F1DFC0"), (0.08, "#B4703F"), (0.28, "#EAD5B0"))):
            g.append(f'<rect x="{c[0]-ww:.1f}" y="{c[1]+yy*hh:.1f}" width="{2*ww:.1f}" height="{0.12*hh:.1f}" fill="{col}"/>')
        g.append(f'<ellipse cx="{c[0]+ww*0.18:.1f}" cy="{c[1]+0.2*hh:.1f}" rx="{ww*0.18:.1f}" ry="{hh*0.06:.1f}" fill="#C4493A"/>')
    elif kind == "moon":
        rng = random.Random(3)
        for _ in range(7):
            g.append(f'<circle cx="{c[0]+rng.uniform(-0.4,0.4)*ww:.1f}" cy="{c[1]+rng.uniform(-0.4,0.35)*hh:.1f}" r="{rng.uniform(0.05,0.1)*ww:.1f}" fill="#B9C0D2"/>')
    else:
        for k in range(6):
            a = -0.4 + k * 0.16
            g.append(f'<path d="M{c[0]-0.3*ww+k*0.1*ww:.1f},{c[1]+a*hh:.1f} l{0.12*ww:.1f},{-0.1*hh:.1f} l{0.12*ww:.1f},{0.1*hh:.1f}" fill="none" stroke="#BFE9FF" stroke-width="2"/>')
    g.append(f'<ellipse cx="{c[0]-ww*0.15:.1f}" cy="{c[1]-hh*0.2:.1f}" rx="{ww*0.12:.1f}" ry="{hh*0.18:.1f}" fill="#FFFFFF" opacity="0.4"/>')
    g.append(f'<rect x="{c[0]-ww:.1f}" y="{c[1]-hh:.1f}" width="{2*ww:.1f}" height="{2*hh:.1f}" fill="url(#eggShade)"/>')
    g.append("</g>")
    return "".join(o + g)


def holo_robot(f, x, y, sc):
    """传说机器人的全息投影（青色半透明 + 扫描线）。"""
    s = f.s * sc
    c = f.P(x, y)
    o = [f'<g opacity="0.85">']
    o.append(f'<rect x="{c[0]-0.75*s:.1f}" y="{c[1]-1.6*s:.1f}" width="{1.5*s:.1f}" height="{1.1*s:.1f}" rx="{0.35*s:.1f}" fill="{CYAN}" fill-opacity="0.25" stroke="{CYAN}" stroke-width="2"/>')
    o.append(f'<rect x="{c[0]-0.5*s:.1f}" y="{c[1]-1.35*s:.1f}" width="{1.0*s:.1f}" height="{0.45*s:.1f}" rx="{0.2*s:.1f}" fill="#0B3A4A" stroke="{CYAN}" stroke-width="1.5"/>')
    for dx in (-0.22, 0.22):
        o.append(f'<circle cx="{c[0]+dx*s:.1f}" cy="{c[1]-1.13*s:.1f}" r="{0.09*s:.1f}" fill="#BFFBFF"/>')
    o.append(f'<line x1="{c[0]:.1f}" y1="{c[1]-1.6*s:.1f}" x2="{c[0]:.1f}" y2="{c[1]-1.95*s:.1f}" stroke="{CYAN}" stroke-width="2"/>')
    o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]-2.0*s:.1f}" r="{0.08*s:.1f}" fill="#BFFBFF"/>')
    o.append(f'<rect x="{c[0]-0.55*s:.1f}" y="{c[1]-0.45*s:.1f}" width="{1.1*s:.1f}" height="{0.75*s:.1f}" rx="{0.25*s:.1f}" fill="{CYAN}" fill-opacity="0.2" stroke="{CYAN}" stroke-width="2"/>')
    for sg in (-1, 1):
        o.append(f'<path d="M{c[0]+sg*0.55*s:.1f},{c[1]-0.3*s:.1f} l{sg*0.55*s:.1f},{-0.35*s:.1f} l{sg*0.15*s:.1f},{0.3*s:.1f}" fill="none" stroke="{CYAN}" stroke-width="2"/>')
        o.append(f'<path d="M{c[0]+sg*0.7*s:.1f},{c[1]-1.25*s:.1f} l{sg*0.55*s:.1f},{-0.3*s:.1f} l0,{0.45*s:.1f} Z" fill="{CYAN}" fill-opacity="0.3" stroke="{CYAN}" stroke-width="1.5"/>')
    for k in range(9):
        yy = c[1] - 2.0 * s + k * 0.26 * s
        o.append(f'<line x1="{c[0]-0.9*s:.1f}" y1="{yy:.1f}" x2="{c[0]+0.9*s:.1f}" y2="{yy:.1f}" stroke="#BFFBFF" stroke-width="1" opacity="0.35"/>')
    o.append("</g>")
    return "".join(o)


def eggstand(f, fx=True):
    s = f.s
    o = []
    # 背后拱门招牌
    a0, a1 = f.P(-3.4, 0.6), f.P(3.4, 0.6)
    top = f.P(0, 8.6)
    o.append(f'<path d="M{a0[0]:.1f},{a0[1]:.1f} L{a0[0]:.1f},{top[1]+2.4*s:.1f} A{3.4*s:.1f},{2.4*s:.1f} 0 0 1 {a1[0]:.1f},{top[1]+2.4*s:.1f} L{a1[0]:.1f},{a1[1]:.1f}" '
             f'fill="none" stroke="#E9ECF6" stroke-width="{0.5*s:.1f}"/>')
    o.append(f'<path d="M{a0[0]:.1f},{a0[1]:.1f} L{a0[0]:.1f},{top[1]+2.4*s:.1f} A{3.4*s:.1f},{2.4*s:.1f} 0 0 1 {a1[0]:.1f},{top[1]+2.4*s:.1f} L{a1[0]:.1f},{a1[1]:.1f}" '
             f'fill="none" stroke="{PURPLE}" stroke-width="{0.1*s:.1f}" filter="url(#glowS)"/>')
    o.append(f.r(-2.2, 7.7, 2.2, 8.8, "#2A1A5E", f'rx="{0.2*s:.1f}" stroke="{PURPLE}" stroke-width="2.5"'))
    o.append(f.text(0, 7.98, "机器人蛋", int(0.56 * s), "#FFFFFF", 900))
    # 双层圆台 + 悬浮环
    o.append(f.r(-3.6, 0, 3.6, 0.5, C["graphite"], f'rx="{0.2*s:.1f}"'))
    o.append(f.r(-2.8, 0.5, 2.8, 1.1, "url(#wallW)", f'rx="{0.2*s:.1f}" stroke="#C9CFDC" stroke-width="1.5"'))
    o.append(f.r(-2.8, 0.85, 2.8, 0.97, CYAN, 'filter="url(#glowS)"'))
    o.append(f.ell(0, 1.12, 2.8, 0.32, "#E9ECF6"))
    o.append(f.ell(0, 1.45, 1.9, 0.35, "none", f'stroke="{CYAN}" stroke-width="{0.1*s:.1f}" filter="url(#glowS)"'))
    # 光柱 + 蛋
    o.append(f.poly([(-1.5, 1.45), (1.5, 1.45), (1.0, 5.6), (-1.0, 5.6)], "url(#beamUp)"))
    o.append(egg_shape(f, 0, 3.75, 3.0, 2.2, "jupiter"))
    if fx:
        for sg in (-1, 1):
            c = f.P(sg * 1.5, 4.9)
            o.append(f'<path d="M{c[0]:.1f},{c[1]:.1f} q{sg*0.4*s:.1f},{0.25*s:.1f} 0,{0.6*s:.1f}" fill="none" stroke="#FFFFFF" stroke-width="2.5" opacity="0.7"/>')
        for x, y in ((-1.4, 5.5), (1.3, 2.4), (-1.1, 2.0), (1.6, 5.2)):
            c = f.P(x, y)
            o.append(star4(c[0], c[1], 0.18 * s, "#FFF6C8", 0.9))
    # 传说机器人全息
    o.append(f.poly([(2.0, 1.1), (2.6, 1.1), (3.4, 4.4), (1.2, 4.4)], CYAN, 'opacity="0.12"'))
    o.append(holo_robot(f, 2.3, 2.6, 1.0))
    # 前牌：三颗蛋 + 价格
    o.append(f.r(-3.3, 0.55, -1.1, 1.45, "#101326", f'rx="{0.12*s:.1f}" stroke="{PURPLE}" stroke-width="1.5"') if False else "")
    return "".join(o)


def egg_plate(x, y, w):
    out = [pill(x, y, w, 64, "#101326", PURPLE, 2, 0.95, 12)]
    for k, (nm, pr, lock) in enumerate((("月球蛋", "500", False), ("木星蛋", "10,000", False), ("海王星蛋", "300,000", True))):
        cx = x + 24 + k * (w - 30) / 3
        col = {0: "#E4E8F2", 1: "#D9B48A", 2: "#2F5BD8"}[k]
        out.append(f'<ellipse cx="{cx+10:.1f}" cy="{y+32:.1f}" rx="11" ry="15" fill="{col}" stroke="#FFFFFF" stroke-opacity="0.4"/>')
        if lock:
            out.append(lock_icon(cx + 10, y + 34, 0.5))
        out.append(text(cx + 28, y + 28, nm, 14, "#FFFFFF" if not lock else "#9C95C8", 800))
        out.append(f'<circle cx="{cx+34:.1f}" cy="{y+44:.1f}" r="6" fill="{GOLD}" stroke="#A26A00" stroke-width="1.5"/>')
        out.append(text(cx + 44, y + 50, pr, 14, GOLD if not lock else "#9C95C8", 800))
    return "".join(out)


# ---------------------------------------------------------------- Robux 礼包台
def pass_card(cx, cy, w, col, icon, lab):
    o = [f'<rect x="{cx-w/2:.1f}" y="{cy-w*0.62:.1f}" width="{w:.1f}" height="{w*1.24:.1f}" rx="{w*0.16:.1f}" fill="#1B1640" stroke="{col}" stroke-width="3"/>']
    o.append(f'<rect x="{cx-w/2:.1f}" y="{cy-w*0.62:.1f}" width="{w:.1f}" height="{w*0.3:.1f}" rx="{w*0.16:.1f}" fill="{col}"/>')
    if icon == "coin":
        o.append(coin(cx, cy + w * 0.05, w * 0.22))
    elif icon == "clover":
        for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
            o.append(f'<circle cx="{cx+dx*w*0.11:.1f}" cy="{cy+w*0.05+dy*w*0.11:.1f}" r="{w*0.12:.1f}" fill="{GREEN}"/>')
    elif icon == "dice":
        o.append(f'<rect x="{cx-w*0.2:.1f}" y="{cy-w*0.15:.1f}" width="{w*0.4:.1f}" height="{w*0.4:.1f}" rx="{w*0.08:.1f}" fill="#FFFFFF"/>')
        for dx, dy in ((-0.09, -0.04), (0.09, 0.14), (0, 0.05)):
            o.append(f'<circle cx="{cx+dx*w:.1f}" cy="{cy+dy*w:.1f}" r="{w*0.04:.1f}" fill="#2E3247"/>')
    else:
        o.append(f'<rect x="{cx-w*0.2:.1f}" y="{cy-w*0.12:.1f}" width="{w*0.4:.1f}" height="{w*0.3:.1f}" rx="{w*0.1:.1f}" fill="{CYAN}"/>')
        o.append(f'<circle cx="{cx-w*0.08:.1f}" cy="{cy+w*0.03:.1f}" r="{w*0.04:.1f}" fill="#101326"/><circle cx="{cx+w*0.08:.1f}" cy="{cy+w*0.03:.1f}" r="{w*0.04:.1f}" fill="#101326"/>')
    o.append(text(cx, cy + w * 0.5, lab, int(w * 0.22), "#FFFFFF", 900, "middle"))
    return "".join(o)


def giftstand(f, fx=True):
    """Robux 礼包台（简化版，11-30 用户要求）：一只大礼包放在矮圆台上，内容由头顶提示牌和 UI 页说明。"""
    s = f.s
    o = [f.r(-3.2, 0, 3.2, 0.5, C["graphite"], f'rx="{0.2*s:.1f}" stroke="{GOLD}" stroke-width="2.5"')]
    g = f.P(0, 3.0)
    o.append(f'<circle cx="{g[0]:.1f}" cy="{g[1]:.1f}" r="{3.0*s:.1f}" fill="{GOLD}" opacity="0.16" filter="url(#blur30)"/>')
    o.append(f.r(-2.2, 0.5, 2.2, 4.1, "url(#goldV)", f'stroke="{GOLD_D}" stroke-width="2"'))
    o.append(f.r(-2.45, 4.1, 2.45, 4.9, "url(#goldV)", f'rx="{0.1*s:.1f}" stroke="{GOLD_D}" stroke-width="2"'))
    o.append(f.r(-0.38, 0.5, 0.38, 4.9, "#FFFFFF"))
    o.append(f.r(-0.38, 0.5, -0.24, 4.9, "url(#rainbowV)"))
    o.append(f.r(0.24, 0.5, 0.38, 4.9, "url(#rainbowV)"))
    for sg in (-1, 1):
        o.append(f.poly([(0, 4.95), (sg * 1.5, 6.0), (sg * 1.75, 5.3), (sg * 0.3, 4.9)], "#FFFFFF", f'stroke="{PURPLE}" stroke-width="2"'))
        o.append(f.poly([(0, 4.95), (sg * 0.9, 4.4), (sg * 0.55, 4.25)], "#FFFFFF", f'stroke="{PURPLE}" stroke-width="1.5"'))
    o.append(f.circ(0, 5.0, 0.32, "#FFFFFF", f'stroke="{PURPLE}" stroke-width="2"'))
    if fx:
        for x, y in ((-2.7, 4.6), (2.6, 3.2), (-2.4, 1.8), (2.4, 5.6), (0.9, 6.4)):
            q = f.P(x, y)
            o.append(star4(q[0], q[1], 0.22 * s, "#FFF6C8", 0.95))
    o.append(hint(f, 7.8, "礼包 · 4 张通行证", GOLD, "rs"))
    return "".join(o)


def character(x, y, k):
    return (f'<rect x="{x-0.45*k:.1f}" y="{y-2.1*k:.1f}" width="{0.42*k:.1f}" height="{2.1*k:.1f}" fill="#2E3247"/>'
            f'<rect x="{x+0.03*k:.1f}" y="{y-2.1*k:.1f}" width="{0.42*k:.1f}" height="{2.1*k:.1f}" fill="#2E3247"/>'
            f'<rect x="{x-0.5*k:.1f}" y="{y-4.0*k:.1f}" width="{1.0*k:.1f}" height="{1.9*k:.1f}" fill="#3E63E0"/>'
            f'<rect x="{x-0.8*k:.1f}" y="{y-4.0*k:.1f}" width="{0.28*k:.1f}" height="{1.7*k:.1f}" fill="#F1C99B"/>'
            f'<rect x="{x+0.52*k:.1f}" y="{y-4.0*k:.1f}" width="{0.28*k:.1f}" height="{1.7*k:.1f}" fill="#F1C99B"/>'
            f'<rect x="{x-0.35*k:.1f}" y="{y-5.0*k:.1f}" width="{0.7*k:.1f}" height="{0.95*k:.1f}" rx="3" fill="#F1C99B"/>'
            f'<rect x="{x-0.35*k:.1f}" y="{y-5.0*k:.1f}" width="{0.7*k:.1f}" height="{0.3*k:.1f}" rx="3" fill="#5A3A22"/>')


# ---------------------------------------------------------------- 版面
SHOPS = [  # 画面从左到右：+Z → −Z
    ("Shop_3 · z 15.6", "回收站 · 出售", GREEN, recycler, "出售"),
    ("Shop_2 · z 0", "Robux 礼包台", GOLD, giftstand, "礼包"),
    ("Shop_1 · z −15.6", "机器人蛋台", PURPLE, eggstand, "开蛋"),
]

NOTES = [
    [("位置", ["挨着 Roll 部件区，卖部件顺手"]),
     ("造型", ["简化：一只白色大回收桶 + 绿色腰带", "顶部绿光投料口，正面一个回收标志", "名字不做实体招牌，放头顶提示牌"]),
     ("交互", ["E「出售」→ 打开出售页（U4）"]),
     ("特效 F8", ["部件化成光点落进投料口", "金币从口里跳出，飞向金币计数器"]),
     ("邻居", ["留桶身和标志；去光点、金币、提示牌"])],
    [("位置", ["正中，进家园正对的位置，最显眼"]),
     ("造型", ["简化：矮圆台上一只大金礼包", "彩虹丝带 + 白色蝴蝶结，周围几颗星芒", "内容（4 张通行证）不做实物，交给 UI"]),
     ("交互", ["E「礼包」→ 通行证页（U10）", "头顶提示牌「R$ 礼包 · 4 张通行证」"]),
     ("特效", ["礼包轻轻弹跳 + 星芒闪烁"]),
     ("邻居", ["留圆台和礼包；去星芒、提示牌"])],
    [("位置", ["离出生点最近，进家第一眼就看到", "金币够 500 时引导箭头指向这里（U20）"]),
     ("造型", ["不做屋子：双层圆台 + 青色悬浮环 + 光柱", "当前最好的蛋悬浮慢转（图中为木星蛋）", "右侧是该蛋传说机器人的全息投影"]),
     ("交互", ["E「开蛋」→ 开蛋页（U5），左右切换蛋"]),
     ("特效", ["蛋慢转 + 上下浮；全息扫描线闪烁", "解锁新蛋时换蛋 + 一圈光环扩散"]),
     ("邻居", ["留台子和静止的蛋；去全息、光柱"])],
]


def elevation(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 42, "家园左侧店位 · 站在家园中心朝 −X 看（正立面，店铺同一比例，间距压缩）", 25, "#FFFFFF", 800))
    out.append(text(x + w - 22, y + 41, "画面左 = Roll 区一侧（+Z），右 = 发射台 / 出生点一侧（−Z）", 16, C["sub"], 700, "end"))
    s = 52
    gy = y + h - 70
    span = 560   # 店间距压缩显示（实际 15.6 格），店铺本身同一比例
    cx0 = x + w / 2 - span
    out.append(f'<rect x="{x+12}" y="{y+60}" width="{w-24}" height="{h-72}" rx="14" fill="url(#skyG)"/>')
    out.append(f'<rect x="{x+12}" y="{gy:.1f}" width="{w-24}" height="{y+h-12-gy:.1f}" fill="#DEDBF0"/>')
    for k in range(-20, 21):
        gx = x + w / 2 + k * 2 * s
        if x + 12 < gx < x + w - 12:
            out.append(f'<line x1="{gx:.1f}" y1="{gy:.1f}" x2="{gx:.1f}" y2="{y+h-12:.1f}" stroke="#C9C4E6" stroke-width="1"/>')
    for i, (slot, name, col, fn, act) in enumerate(SHOPS):
        cx = cx0 + i * span
        f = F(cx, gy, s)
        out.append(f'<ellipse cx="{cx:.1f}" cy="{gy+4:.1f}" rx="{4.2*s:.1f}" ry="10" fill="#000" opacity="0.15"/>')
        out.append(fn(f))
        out.append(prompt(f, 0, -0.55, act))
        out.append(pill(cx - 130, y + 74, 260, 40, "#120E33", col, 2.5, 0.92, 12))
        out.append(text(cx, y + 101, name, 21, col, 900, "middle"))
        out.append(text(cx, y + 134, slot + " · 占地 7.6 × 7.6", 14, C["sub"], 700, "middle"))
    out.append(egg_plate(cx0 + 2 * span - 2.0 * s - 280, gy - 1.55 * s - 90, 300) if False else "")
    out.append(character(cx0 + span * 0.5, gy, s))
    out.append(text(cx0 + span * 0.5, gy + 22, "R15 5 格", 14, "#5B5690", 800, "middle"))
    return "".join(out)


def plan(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 42, "俯视 · 店位在家园里的位置", 23, "#FFFFFF", 800))
    s = 5.2
    cx, cy = x + w / 2 + 40, y + h / 2 + 30

    def T(px, pz):  # 发射台在上（−Z 朝上），+X 朝右
        return (cx + px * s, cy + pz * s)
    hexpts = [T(55, 0), T(27.5, 47.6), T(-27.5, 47.6), T(-55, 0), T(-27.5, -47.6), T(27.5, -47.6)]
    out.append(f'<path d="M{pts(hexpts)} Z" fill="#2A2460" stroke="{GREEN}" stroke-width="3"/>')
    p = T(0, -31)
    out.append(f'<circle cx="{p[0]:.1f}" cy="{p[1]:.1f}" r="{10*s:.1f}" fill="#3A3F5A"/>')
    out.append(text(p[0], p[1] + 6, "发射台", 15, "#FFFFFF", 800, "middle"))
    p = T(34, 0)
    out.append(f'<rect x="{p[0]-9*s:.1f}" y="{p[1]-11*s:.1f}" width="{18*s:.1f}" height="{22*s:.1f}" fill="#3E5A86"/>')
    out.append(text(p[0], p[1] + 6, "组装舱", 15, "#FFFFFF", 800, "middle"))
    p = T(4, 32)
    out.append(f'<rect x="{p[0]-18*s:.1f}" y="{p[1]-14*s:.1f}" width="{36*s:.1f}" height="{28*s:.1f}" fill="#4A3F86"/>')
    out.append(text(p[0], p[1] + 6, "Roll 部件区", 15, "#FFFFFF", 800, "middle"))
    p = T(0, -6.5)
    out.append(f'<circle cx="{p[0]:.1f}" cy="{p[1]:.1f}" r="{2.6*s:.1f}" fill="#2FB8C8"/>')
    out.append(text(p[0] + 18, p[1] + 5, "出生点", 14, "#9FF3FF", 800))
    for (z, name, col) in ((15.6, "回收站", GREEN), (0, "礼包台", GOLD), (-15.6, "蛋台", PURPLE)):
        p = T(-31.2, z)
        out.append(f'<rect x="{p[0]-3.8*s:.1f}" y="{p[1]-3.8*s:.1f}" width="{7.6*s:.1f}" height="{7.6*s:.1f}" rx="4" fill="{col}" opacity="0.9"/>')
        out.append(text(p[0] - 4.6 * s, p[1] + 5, name, 15, col, 900, "end"))
        a, b = T(-26.6, z), T(-22.4, z)
        out.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="#FFFFFF" stroke-width="2.5"/>'
                   f'<path d="M{b[0]:.1f},{b[1]-5:.1f} L{b[0]+8:.1f},{b[1]:.1f} L{b[0]:.1f},{b[1]+5:.1f} Z" fill="#FFFFFF"/>')
    out.append(text(x + 22, y + h - 20, "白箭头 = 店铺正面朝向（+X，朝家园中心）", 14, C["sub"], 700))
    return "".join(out)


def notes_panel(x, y, w, h, idx):
    slot, name, col, fn, act = SHOPS[idx]
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="{col}" stroke-opacity="0.7" stroke-width="2.5"/>']
    out.append(text(x + 22, y + 40, name, 25, col, 900))
    ty = y + 78
    for head, lines in NOTES[idx]:
        out.append(f'<rect x="{x+22}" y="{ty-16}" width="5" height="{20 + 25*(len(lines)-1)}" rx="2.5" fill="{col}"/>')
        out.append(text(x + 36, ty, head, 16, col, 800))
        for i, l in enumerate(lines):
            out.append(text(x + 118, ty + i * 25, l, 16, "#DCD8FF", 600))
        ty += 25 * len(lines) + 12
    if idx == 2:
        out.append(egg_plate(x + 22, y + h - 84, w - 44))
        out.append(text(x + 22, y + h - 94, "蛋台前牌：三颗蛋 + 单抽价，未解锁带锁", 13, "#8C86BE", 700))
    return "".join(out)


def common_panel(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 40, "三店通用", 25, "#FFFFFF", 900))
    lines = [("统一", ["白色主体 + 石墨底座 / 顶，", "各店一种主色：绿 / 金 / 紫"]),
             ("占地", ["沿用现有店位 7.6 × 7.6，", "高度放开到约 9（招牌、顶棚）"]),
             ("Prompt", ["正面中间、离地约 2，", "按键提示文字和 UI 页同名"]),
             ("灯光", ["每店点光源 ≤ 2，", "发光靠 Neon 条和贴图"]),
             ("提示牌", ["礼包台、回收站名字放头顶", "BillboardGui，靠近才显示"]),
             ("替换", ["「即将开放」小屋整体换掉；", "S6 广场商店位不动"])]
    ty = y + 78
    for head, ls in lines:
        out.append(text(x + 22, ty, head, 16, C["cyan"], 800))
        for i, l in enumerate(ls):
            out.append(text(x + 96, ty + i * 24, l, 15, "#DCD8FF", 600))
        ty += 24 * len(ls) + 14
    return "".join(out)


def defs():
    return glow_filters() + """
<linearGradient id="wallW" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#C9CFDC"/><stop offset="0.3" stop-color="#FFFFFF"/><stop offset="1" stop-color="#DDE2EC"/></linearGradient>
<linearGradient id="goldV" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#B8761A"/><stop offset="0.35" stop-color="#FFE27A"/><stop offset="0.7" stop-color="#FFC53D"/><stop offset="1" stop-color="#A8650F"/></linearGradient>
<linearGradient id="beamUp" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#4FD8FF" stop-opacity="0.45"/><stop offset="1" stop-color="#4FD8FF" stop-opacity="0"/></linearGradient>
<linearGradient id="skyG" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0C0A2A"/><stop offset="1" stop-color="#2C1D66"/></linearGradient>
<radialGradient id="eggShade" cx="0.35" cy="0.3" r="0.8"><stop offset="0.5" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#0B0830" stop-opacity="0.45"/></radialGradient>
"""


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>']
    body.append(text(32, 64, "A-C4 · 家园店铺 ×3", 42, "#FFFFFF", 900))
    body.append(text(460, 62, "M2 原画 · 对应 S3 店位、F8 出售、U4 / U5 / U10 入口 · 替换现在的「即将开放」小屋", 19, C["sub"], 600))
    body.append(elevation(28, 92, 1712, 860))
    body.append(plan(1756, 92, 616, 860))
    pw = (1712 - 32) / 3
    for i in range(3):
        body.append(notes_panel(28 + i * (pw + 16), 968, pw, 508, i))
    body.append(common_panel(1756, 968, 616, 508))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / "A-C4_家园店铺.png"
    render(build(), W, H, str(out))
    print(out)
