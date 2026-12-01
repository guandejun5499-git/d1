"""A-C5 Roll 区扩建：4 列 × 4 排隐藏式阶梯部件区、第 1 排降低、地板暗门、Roll 升级全息板。
坐标用家园本地 studs（−Z 朝广场，玩家站在 Roll 按钮旁面朝 +Z，左手边是 +X）。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from common import *

W, H = 2400, 1960
MH = 1500   # 上半高度，下面是台座分级带

# ---------------------------------------------------------------- 布局（建议值）
COLS = [15.9, 7.9, -0.1, -8.1]                 # 鼻锥 燃料舱 发动机 尾翼（列位置不变）
ROWS = [22.7, 29.2, 35.7, 42.2]                # 排距 6.5，第 1 排比现在 (24.7) 前移 2
TOPS = [1.4, 2.4, 3.4, 4.4]                    # 台面高度（设计方案 4.1）
CARD_B = [6.0, 8.4, 10.8, 13.2]                # 价格卡底边：第 1 排完整卡，2–4 排紧凑卡
CARD_H = [3.3, 2.2, 2.2, 2.2]
HOME_BACK = 47.63
RB = (2.6, 11.7)                               # Roll 按钮（不动）
HOLO = (-5.4, 11.7)                            # 升级全息板（按钮右手边，后仰 20° 的矮斜面板，顶高约 3.8）
ODDS = (8.6, 11.7)                             # 概率牌（按钮左手边，同样是矮斜面板）

# ---------------------------------------------------------------- 投影（轴测，左前上方看）
KX, KZX, KZY, KY = 22.0, 8.0, 26.0, 15.0
OX, OY = 700.0, 1636.0


def P(x, y, z):
    return (OX - x * KX + z * KZX, OY - y * KY - z * KZY)


def poly(pts, fill, extra=""):
    d = "M" + " L".join(f"{a:.1f},{b:.1f}" for a, b in pts) + " Z"
    return f'<path d="{d}" fill="{fill}" {extra}/>'


def hull(pts):
    pts = sorted(set((round(a, 2), round(b, 2)) for a, b in pts))
    if len(pts) <= 2:
        return pts
    def cross(o, a, b):
        return (a[0]-o[0])*(b[1]-o[1]) - (a[1]-o[1])*(b[0]-o[0])
    lo, up = [], []
    for p in pts:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(up) >= 2 and cross(up[-2], up[-1], p) <= 0:
            up.pop()
        up.append(p)
    return lo[:-1] + up[:-1]


def ring_pts(cx, cz, r, y, n=40):
    return [P(cx + r * math.cos(t), y, cz + r * math.sin(t)) for t in [i * 2 * math.pi / n for i in range(n)]]


def cyl(cx, cz, dia, y0, h, side, top, stroke=None, sw=1.5, op=1.0, grad=True):
    r = dia / 2
    b, t = ring_pts(cx, cz, r, y0), ring_pts(cx, cz, r, y0 + h)
    st = f'stroke="{stroke}" stroke-width="{sw}"' if stroke else ""
    out = []
    if h > 0.001:
        out.append(poly(hull(b + t), side, f'opacity="{op}" {st}'))
        if grad:
            out.append(poly(hull(b + t), "url(#cylShade)", f'opacity="{op}"'))
    out.append(poly(t, top, f'opacity="{op}" {st}'))
    return "".join(out)


def dash_ring(cx, cz, r, y, col, n=20, w=4):
    out = []
    for i in range(n):
        a0 = i * 2 * math.pi / n
        a1 = a0 + math.pi / n * 0.9
        p0 = P(cx + r * math.cos(a0), y, cz + r * math.sin(a0))
        p1 = P(cx + r * math.cos(a1), y, cz + r * math.sin(a1))
        out.append(f'<line x1="{p0[0]:.1f}" y1="{p0[1]:.1f}" x2="{p1[0]:.1f}" y2="{p1[1]:.1f}" stroke="{col}" stroke-width="{w}" stroke-linecap="round"/>')
    return "".join(out)


TIER = {1: ("BASIC · 基础", C["basic"], "#8E9AB0", "#3B4258"),
        2: ("ADVANCED · 高级", C["adv"], "#2F8CFF", "#102C6E"),
        3: ("ELITE · 精英", C["elite"], "#FFC53D", "#3A2508"),
        4: ("EPIC · 史诗", C["epic"], "#A45CFF", "#2A0F5E"),
        5: ("LEGENDARY · 传说", C["legend"], "#FF9A2E", "#4A1A06")}


def ring_col(tier):
    return "url(#rainbowH)" if tier == 5 else TIER[tier][1]


# ---------------------------------------------------------------- 部件图标（2D 示意，按稀有度上色）
def part_icon(slot, tier, x, y, s):
    """x, y = 底部中心（屏幕），s = 像素 / stud。"""
    col = TIER[tier][1] if tier != 5 else "url(#rainbowV)"
    wht, gra = C["white"], C["graphite"]
    out = []
    if slot == 0:  # 鼻锥
        out.append(f'<path d="M{x-2*s:.1f},{y:.1f} Q{x-1.9*s:.1f},{y-1.6*s:.1f} {x:.1f},{y-3.0*s:.1f} Q{x+1.9*s:.1f},{y-1.6*s:.1f} {x+2*s:.1f},{y:.1f} Z" fill="{wht if tier<3 else col}"/>')
        out.append(f'<rect x="{x-2*s:.1f}" y="{y-0.35*s:.1f}" width="{4*s:.1f}" height="{0.35*s:.1f}" fill="{col if tier<3 else gra}"/>')
        out.append(f'<circle cx="{x:.1f}" cy="{y-1.3*s:.1f}" r="{0.38*s:.1f}" fill="#7FD8FF" stroke="{gra}" stroke-width="2"/>')
        if tier == 5:
            for i in range(-2, 3):
                out.append(f'<path d="M{x+i*0.7*s-0.3*s:.1f},{y-2.9*s:.1f} l{0.3*s:.1f},{-0.7*s:.1f} l{0.3*s:.1f},{0.7*s:.1f} Z" fill="#FFE45C"/>')
    elif slot == 1:  # 燃料舱
        out.append(f'<rect x="{x-2*s:.1f}" y="{y-3.2*s:.1f}" width="{4*s:.1f}" height="{3.2*s:.1f}" rx="{0.5*s:.1f}" fill="{wht}"/>')
        for k in (0.25, 0.55, 0.85):
            out.append(f'<rect x="{x-2*s:.1f}" y="{y-3.2*s+k*3.2*s-0.14*s:.1f}" width="{4*s:.1f}" height="{0.28*s:.1f}" fill="{col}"/>')
        out.append(f'<rect x="{x-2*s:.1f}" y="{y-3.4*s:.1f}" width="{4*s:.1f}" height="{0.35*s:.1f}" rx="3" fill="{gra}"/>')
        if tier >= 4:
            for sx in (-1, 1):
                out.append(f'<rect x="{x+sx*2.5*s-0.4*s:.1f}" y="{y-2.8*s:.1f}" width="{0.8*s:.1f}" height="{2.4*s:.1f}" rx="{0.3*s:.1f}" fill="{gra}" stroke="{col}" stroke-width="3"/>')
    elif slot == 2:  # 发动机
        out.append(f'<rect x="{x-1.8*s:.1f}" y="{y-3.0*s:.1f}" width="{3.6*s:.1f}" height="{1.5*s:.1f}" rx="{0.3*s:.1f}" fill="{wht}"/>')
        out.append(f'<rect x="{x-1.8*s:.1f}" y="{y-2.5*s:.1f}" width="{3.6*s:.1f}" height="{0.35*s:.1f}" fill="{col}"/>')
        out.append(f'<path d="M{x-1.0*s:.1f},{y-1.5*s:.1f} L{x+1.0*s:.1f},{y-1.5*s:.1f} L{x+1.5*s:.1f},{y:.1f} L{x-1.5*s:.1f},{y:.1f} Z" fill="{gra}"/>')
        out.append(f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{1.5*s:.1f}" ry="{0.3*s:.1f}" fill="{col}" filter="url(#glowS)"/>')
        if tier >= 4:
            out.append(f'<ellipse cx="{x:.1f}" cy="{y-2.25*s:.1f}" rx="{2.6*s:.1f}" ry="{0.5*s:.1f}" fill="none" stroke="{col}" stroke-width="3" opacity="0.9"/>')
    else:  # 尾翼
        out.append(f'<rect x="{x-0.9*s:.1f}" y="{y-3.0*s:.1f}" width="{1.8*s:.1f}" height="{3.0*s:.1f}" rx="{0.3*s:.1f}" fill="{C["graphite2"]}"/>')
        fc = "#C9D1E0" if tier == 1 else col
        out.append(f'<path d="M{x-0.9*s:.1f},{y-2.6*s:.1f} L{x-2.4*s:.1f},{y-0.4*s:.1f} L{x-2.4*s:.1f},{y:.1f} L{x-0.9*s:.1f},{y-0.4*s:.1f} Z" fill="{fc}"/>')
        out.append(f'<path d="M{x+0.9*s:.1f},{y-2.6*s:.1f} L{x+2.4*s:.1f},{y-0.4*s:.1f} L{x+2.4*s:.1f},{y:.1f} L{x+0.9*s:.1f},{y-0.4*s:.1f} Z" fill="{fc}"/>')
    return "".join(out)


# ---------------------------------------------------------------- 价格卡
def coin(x, y, r):
    return f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="#FFC53D" stroke="#A26A00" stroke-width="2"/>'


def full_card(cx, by, tier, name, price=None, short=None):
    w, h = 6.4 * KX * 1.18, 88
    x, y = cx - w / 2, by - h
    lab, rc, top, bot = TIER[tier]
    gid = f"cg{int(cx)}{int(by)}"
    out = [f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bot}"/></linearGradient>']
    if tier >= 3:
        out.append(f'<rect x="{x-6:.1f}" y="{y-6:.1f}" width="{w+12:.1f}" height="{h+12:.1f}" rx="26" fill="{top if tier<5 else "url(#rainbowH)"}" opacity="0.45" filter="url(#blur8)"/>')
    out.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="20" fill="url(#{gid})" '
               f'stroke="{"url(#rainbowH)" if tier == 5 else rc}" stroke-width="{5 if tier == 5 else 3}"/>')
    out.append(f'<path d="M{cx-9:.1f},{by-1:.1f} L{cx:.1f},{by+10:.1f} L{cx+9:.1f},{by-1:.1f} Z" fill="{bot}"/>')
    out.append(text(cx, y + 22, lab, 13, "#FFFFFF" if tier == 5 else rc, 800, "middle", 'stroke="#101326" stroke-width="0.5"'))
    out.append(text(cx, y + 50, name, 22, "#FFFFFF", 900, "middle", 'stroke="#101326" stroke-width="1"'))
    if price is None:
        out.append(text(cx, y + 75, "背包不限量 · 不出售", 13, "#E6ECF5", 700, "middle"))
    else:
        col = "#FF5E5E" if short else "#FFD84A"
        out.append(coin(cx - 40, y + 70, 8))
        out.append(text(cx - 28, y + 77, price, 20, col, 900, "start", 'stroke="#101326" stroke-width="0.8"'))
    if short:
        out.append(pill(x - 6, by + 12, w + 12, 30, "#2A0E0E", "#FF5E5E", 2, 0.95))
        out.append(text(x + 6, by + 33, f"还差 {short}", 14, "#FFB3B3", 800))
        out.append(pill(x + w - 80, by + 15, 80, 24, "#3BD85C", None, 0, 1))
        out.append(text(x + w - 40, by + 32, "获取金币", 13, "#0E2A12", 900, "middle"))
    return "".join(out)


def compact_card(cx, by, tier, name, price=None):
    w, h = 4.8 * KX * 1.25, 58
    x, y = cx - w / 2, by - h
    lab, rc, top, bot = TIER[tier]
    gid = f"kg{int(cx)}{int(by)}"
    out = [f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bot}"/></linearGradient>']
    if tier >= 3:
        out.append(f'<rect x="{x-5:.1f}" y="{y-5:.1f}" width="{w+10:.1f}" height="{h+10:.1f}" rx="20" fill="{top if tier<5 else "url(#rainbowH)"}" opacity="0.4" filter="url(#blur8)"/>')
    out.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="16" fill="url(#{gid})" stroke="{"url(#rainbowH)" if tier==5 else rc}" stroke-width="3"/>')
    out.append(f'<path d="M{cx-7:.1f},{by-1:.1f} L{cx:.1f},{by+8:.1f} L{cx+7:.1f},{by-1:.1f} Z" fill="{bot}"/>')
    out.append(text(cx, y + 25, name, 17, "#FFFFFF", 900, "middle", 'stroke="#101326" stroke-width="0.8"'))
    if price is None:
        out.append(text(cx, y + 47, "不出售", 13, "#E6ECF5", 700, "middle"))
    else:
        out.append(coin(cx - 30, y + 42, 7))
        out.append(text(cx - 19, y + 48, price, 16, "#FFD84A", 900))
    return "".join(out)


# ---------------------------------------------------------------- 部件台
def pad(cx, cz, top, tier=None, state="on", rise=1.0, struts=False):
    """state: on（已解锁）/ rising（升起中）。top = 台面高度。"""
    out = []
    t = top * rise if state == "rising" else top
    base_h = 0.5
    col_top = t - 0.32
    out.append(cyl(cx, cz, 6.2, 0, base_h if state != "rising" else 0.0001, C["graphite"], C["graphite2"]))
    if state != "rising":
        out.append(dash_ring(cx, cz, 2.85, base_h + 0.01, C["yellow"], 20, 4))
    y0 = base_h if state != "rising" else 0
    sang = [math.pi * (0.25 + 0.5 * k) for k in range(4)]
    if struts:  # 后侧两根支撑臂先画
        for a in sang:
            if math.sin(a) > 0:
                out.append(strut(cx, cz, a, base_h, col_top))
    out.append(cyl(cx, cz, 5.0, y0, max(0.05, col_top - y0), C["white"], "#E9ECF6"))
    if struts:
        for a in sang:
            if math.sin(a) <= 0:
                out.append(strut(cx, cz, a, base_h, col_top))
    rc = ring_col(tier) if tier else "#2A2E44"
    out.append(cyl(cx, cz, 5.2, col_top, 0.15, rc, rc, grad=False))
    if state == "rising":
        # 环灯从暗到亮扫一圈：一段亮弧
        pts = [P(cx + 2.65 * math.cos(a), col_top + 0.08, cz + 2.65 * math.sin(a)) for a in [math.pi * (0.6 + i * 0.05) for i in range(16)]]
        out.append(f'<polyline points="{" ".join(f"{a:.1f},{b:.1f}" for a, b in pts)}" fill="none" stroke="#9FF3FF" stroke-width="7" stroke-linecap="round" filter="url(#glowS)"/>')
    out.append(cyl(cx, cz, 5.0, col_top + 0.15, 0.17, C["graphite"], C["graphite2"]))
    hd = C["teal"]
    out.append(poly(ring_pts(cx, cz, 1.5, t + 0.01), hd, 'opacity="0.55"'))
    return "".join(out)


def strut(cx, cz, a, y0, y1):
    p0 = P(cx + 2.95 * math.cos(a), y0, cz + 2.95 * math.sin(a))
    p1 = P(cx + 2.55 * math.cos(a), y1 - 0.1, cz + 2.55 * math.sin(a))
    return (f'<line x1="{p0[0]:.1f}" y1="{p0[1]:.1f}" x2="{p1[0]:.1f}" y2="{p1[1]:.1f}" stroke="#7E879E" stroke-width="9" stroke-linecap="round"/>'
            f'<line x1="{p0[0]:.1f}" y1="{p0[1]:.1f}" x2="{p1[0]:.1f}" y2="{p1[1]:.1f}" stroke="#E3E8F2" stroke-width="4" stroke-linecap="round"/>')


def box(cx, cz, wx, wz, y0, h, side, front, top, extra=""):
    x0, x1, z0, z1 = cx - wx / 2, cx + wx / 2, cz - wz / 2, cz + wz / 2
    b = [P(x0, y0, z0), P(x1, y0, z0), P(x1, y0, z1), P(x0, y0, z1)]
    t = [P(x0, y0 + h, z0), P(x1, y0 + h, z0), P(x1, y0 + h, z1), P(x0, y0 + h, z1)]
    return (poly(hull(b + t), side, extra) + poly([b[0], b[1], t[1], t[0]], front, extra) + poly(t, top, extra))


def pad_plain(cx, cz, top, tier):
    """第 1–2 排：朴素圆台。圆柱台身 + 一块圆台面板，台面下沿一圈稀有度色细线（不发光），别的都不加。"""
    out = [cyl(cx, cz, 4.4, 0, top - 0.47, "#A49DC6", "#B9B3D6", "#7A72A6", 1.5)]
    rc = ring_col(tier)
    out.append(cyl(cx, cz, 5.25, top - 0.47, 0.07, rc, rc, grad=False))
    out.append(cyl(cx, cz, 5.2, top - 0.4, 0.4, "#C3BDDD", "#E2DEF0", "#7A72A6", 2))
    out.append(poly(ring_pts(cx, cz, 1.5, top + 0.01), "#6C6496", 'opacity="0.18"'))
    return "".join(out)


def star4(x, y, s, col, op=1.0):
    k = 0.26
    return (f'<path d="M{x:.1f},{y-s:.1f} L{x+s*k:.1f},{y-s*k:.1f} L{x+s:.1f},{y:.1f} L{x+s*k:.1f},{y+s*k:.1f} '
            f'L{x:.1f},{y+s:.1f} L{x-s*k:.1f},{y+s*k:.1f} L{x-s:.1f},{y:.1f} L{x-s*k:.1f},{y-s*k:.1f} Z" fill="{col}" opacity="{op:.2f}"/>')


def stream(x, y, seed, px_per, n=8, rise=7.0):
    """一个喷口向上冒的光点流（屏幕坐标，y = 喷口顶）。"""
    rng = random.Random(seed)
    out = []
    for k in range(n):
        f = (k + rng.uniform(0.2, 0.8)) / n
        yy = y - f * rise * px_per
        xx = x + math.sin(f * 5 + seed) * px_per * 0.35
        op = 0.95 * (1 - f) + 0.1
        if k % 3 == 2:
            out.append(star4(xx, yy, 9 * (1.1 - f * 0.5), "#FFF6C8", op))
        else:
            col = "#FFD84A" if k % 2 == 0 else "#FFFFFF"
            out.append(f'<circle cx="{xx:.1f}" cy="{yy:.1f}" r="{5.4*(1.1-f*0.6):.1f}" fill="{col}" opacity="{op:.2f}"/>')
    return f'<g filter="url(#glowS)">' + "".join(out) + "</g>"


def pad_premium(cx, cz, top, tier, seed=0):
    """第 4 排：Robux 豪华台。八边形底座 + 8 个喷口向上冒金色光点，紫晶台身 + 金色包边，金色光幕。"""
    out = []
    col_top = top - 0.32
    bx, byb = P(cx, 0, cz)
    w = 6.8 * KX
    out.append(f'<rect x="{bx-w/2:.1f}" y="{byb-7.5*KY:.1f}" width="{w:.1f}" height="{7.5*KY:.1f}" fill="url(#auraGold)" opacity="0.75"/>')
    noz = [(math.pi / 4 * k + math.pi / 8) for k in range(8)]
    backs = [a for a in noz if math.sin(a) > 0]
    fronts = [a for a in noz if math.sin(a) <= 0]
    for k, a in enumerate(backs):
        x, y = P(cx + 3.0 * math.cos(a), 0.95, cz + 3.0 * math.sin(a))
        out.append(stream(x, y, seed * 10 + k, KY))
    oct_b, oct_t = ring_pts(cx, cz, 3.55, 0, 8), ring_pts(cx, cz, 3.55, 0.6, 8)
    out.append(poly(hull(oct_b + oct_t), C["graphite"]))
    out.append(poly(oct_t, C["graphite2"], 'stroke="#FFD84A" stroke-width="3"'))
    for a in noz:
        nx, nz = cx + 3.0 * math.cos(a), cz + 3.0 * math.sin(a)
        out.append(cyl(nx, nz, 0.55, 0.6, 0.32, C["graphite3"], "#FFE58A", grad=False))
        gx, gy = P(nx, 0.95, nz)
        out.append(f'<circle cx="{gx:.1f}" cy="{gy:.1f}" r="7" fill="#FFD84A" opacity="0.8" filter="url(#glowS)"/>')
    out.append(cyl(cx, cz, 4.8, 0.6, col_top - 0.6, "#5B2FC0", "#7A4BE0"))
    for yb in (1.1, col_top - 0.45):
        out.append(cyl(cx, cz, 4.9, yb, 0.14, "#FFD84A", "#FFE58A", grad=False))
    rc = ring_col(tier)
    out.append(cyl(cx, cz, 5.2, col_top, 0.15, rc, rc, grad=False))
    out.append(cyl(cx, cz, 5.0, col_top + 0.15, 0.17, "#E0A92A", "#FFE58A"))
    out.append(poly(ring_pts(cx, cz, 1.5, top + 0.01), C["teal"], 'opacity="0.55"'))
    # 台身正面 R$ 小铭牌
    mx, my = P(cx, 1.75, cz - 2.4)
    out.append(f'<rect x="{mx-15:.1f}" y="{my-10:.1f}" width="30" height="18" rx="5" fill="#FFD84A" stroke="#8A5A00" stroke-width="1.5"/>')
    out.append(text(mx, my + 4, "R$", 12, "#3A2508", 900, "middle"))
    for k, a in enumerate(fronts):
        x, y = P(cx + 3.0 * math.cos(a), 0.95, cz + 3.0 * math.sin(a))
        out.append(stream(x, y, seed * 10 + 5 + k, KY))
    return "".join(out)


def beam(cx, cz, y0, col, width=4.2, height=17, op=0.32):
    x0, yb = P(cx, y0, cz)
    w = width * KX
    fill = "url(#rainbowBeam)" if col == "rainbow" else col
    return (f'<rect x="{x0-w/2:.1f}" y="{yb-height*KY:.1f}" width="{w:.1f}" height="{height*KY:.1f}" fill="{fill}" opacity="{op}" filter="url(#blur3)"/>'
            f'<rect x="{x0-w*0.18:.1f}" y="{yb-height*KY:.1f}" width="{w*0.36:.1f}" height="{height*KY:.1f}" fill="{fill}" opacity="{op+0.2}"/>')


def steam(x, y, s=1.0):
    out = []
    for dx, dy, r, o in [(-30, -10, 34, 0.55), (22, -28, 40, 0.5), (-8, -60, 46, 0.42), (34, -86, 36, 0.32), (-34, -96, 30, 0.28)]:
        out.append(f'<circle cx="{x+dx*s:.1f}" cy="{y+dy*s:.1f}" r="{r*s:.1f}" fill="#F2F0FF" opacity="{o}" filter="url(#blur8)"/>')
    return "".join(out)


def trapdoor(cx, cz, open_k):
    """地板暗门：7 × 6.4 的方孔，两块板沿中缝向 ±X 滑开 open_k（0–1）。"""
    hw, hd = 3.5, 3.2
    out = []
    pit = [P(cx - hw, 0.01, cz - hd), P(cx + hw, 0.01, cz - hd), P(cx + hw, 0.01, cz + hd), P(cx - hw, 0.01, cz + hd)]
    out.append(poly(pit, "#141327"))
    out.append(poly([P(cx - hw, 0.01, cz - hd), P(cx + hw, 0.01, cz - hd), P(cx + hw, -1.2, cz - hd), P(cx - hw, -1.2, cz - hd)], "#0B0A1C", 'opacity="0.0"'))
    sl = hw * open_k
    for sgn in (-1, 1):
        x0 = cx + sgn * (hw * 0.5 + sl * 0.95)
        plate = [P(x0 - hw * 0.5, 0.05, cz - hd), P(x0 + hw * 0.5, 0.05, cz - hd), P(x0 + hw * 0.5, 0.05, cz + hd), P(x0 - hw * 0.5, 0.05, cz + hd)]
        out.append(poly(plate, "#D6D1EC", 'stroke="#9C95C8" stroke-width="2"'))
        # 黄黑警示边
        e = cx + sgn * (sl * 0.95)
        a, b = P(e, 0.06, cz - hd), P(e, 0.06, cz + hd)
        out.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{C["yellow"]}" stroke-width="6" stroke-dasharray="10 8"/>')
    return "".join(out)


def callout(x, y, tx, ty, title, sub=None, col="#FFFFFF", anchor="start"):
    out = [f'<line x1="{x:.1f}" y1="{y:.1f}" x2="{tx:.1f}" y2="{ty:.1f}" stroke="#FFFFFF" stroke-width="2" opacity="0.7"/>',
           f'<circle cx="{x:.1f}" cy="{y:.1f}" r="5" fill="#FFFFFF"/>']
    tw = max(len(title) * 22, (len(sub) * 15.5 if sub else 0)) + 30
    bx = tx if anchor == "start" else tx - tw
    hh = 66 if sub else 42
    out.append(pill(bx, ty - 22, tw, hh, "#120E33", "#7C74C9", 2, 0.92, 14))
    out.append(text(bx + 15, ty + 6, title, 20, col, 800))
    if sub:
        out.append(text(bx + 15, ty + 32, sub, 15, C["sub"], 600))
    return "".join(out)


# ---------------------------------------------------------------- 主画面
ROW1 = [(2, "气动鼻锥", "400", None), (4, "冷凝燃料舱", "5,000", None), (5, "曲率发动机", "21,000", "18,600"), (1, "基础尾翼", None, None)]
ROW2 = [(3, "黄金鼻锥", "1,500"), (1, "基础燃料舱", None), (2, "涡轮发动机", "600"), (4, "鳍刃尾翼", "3,200")]
ROW3 = [(4, "流星鼻锥", "4,000"), (2, "大燃料舱", "500"), (1, "基础发动机", None), (3, "栅格尾翼", "1,000")]
ROW4 = [(2, "气动鼻锥", "400"), (3, "巨型燃料舱", "1,800"), (4, "离子发动机", "5,600"), (1, "基础尾翼", None)]


def main_view():
    out = []
    VW = 1540
    out.append(f'<clipPath id="mv"><rect width="{VW}" height="{MH}"/></clipPath><g clip-path="url(#mv)">')
    out.append(f'<rect width="{VW}" height="{MH}" fill="url(#sky)"/>')
    out.append(stars(VW, 700, 140, 5))
    for (x, y, r, c, o) in [(300, 260, 300, "#6C3BD1", 0.4), (1200, 300, 360, "#2F4FB8", 0.3)]:
        out.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}" opacity="{o}" filter="url(#blur30)"/>')
    # 家园地面（到背边）
    fl = [P(30, 0, 2), P(-26, 0, 2), P(-26, 0, HOME_BACK), P(30, 0, HOME_BACK)]
    out.append(poly(fl, "#DEDBF0"))
    for gx in range(-26, 31, 2):
        a, b = P(gx, 0, 2), P(gx, 0, HOME_BACK)
        out.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="#CFCBE8" stroke-width="1"/>')
    for gz in range(2, 48, 2):
        a, b = P(30, 0, gz), P(-26, 0, gz)
        out.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="#CFCBE8" stroke-width="1"/>')
    # 背边：家园色边 + 霓虹细线
    a, b = P(30, 0, HOME_BACK), P(-26, 0, HOME_BACK)
    out.append(poly([a, b, P(-26, -1.3, HOME_BACK), P(30, -1.3, HOME_BACK)], "#3BD85C"))
    a2, b2 = P(30, -1.6, HOME_BACK), P(-26, -1.6, HOME_BACK)
    out.append(f'<line x1="{a2[0]:.1f}" y1="{a2[1]:.1f}" x2="{b2[0]:.1f}" y2="{b2[1]:.1f}" stroke="#3BD85C" stroke-width="5" filter="url(#glowS)"/>')
    # 部件区地面
    zx0, zx1, zz0, zz1 = 22.4, -14.6, 18.2, 46.2
    out.append(poly([P(zx0, 0.02, zz0), P(zx1, 0.02, zz0), P(zx1, 0.02, zz1), P(zx0, 0.02, zz1)], "#D0CBE8", 'stroke="#B4ADD8" stroke-width="3"'))
    # 四排全开（远到近）：第 4 排 Robux 豪华台 → 第 3 排升级台 → 第 2、1 排朴素台案
    for r_i, data in [(3, ROW4), (2, ROW3), (1, ROW2), (0, ROW1)]:
        row = ROWS[r_i]
        for i, cx in enumerate(COLS):
            tier = data[i][0]
            if tier >= 3 and not (r_i == 0 and tier == 5):
                out.append(beam(cx, row, TOPS[r_i], TIER[tier][1], 3.6 if tier == 3 else 4.2, 17, 0.25))
            if r_i == 0 and tier == 5:
                out.append(beam(cx, row, TOPS[r_i], "rainbow", 4.6, 19, 0.3))
            if r_i <= 1:
                out.append(pad_plain(cx, row, TOPS[r_i], tier))
            elif r_i == 2:
                out.append(pad(cx, row, TOPS[r_i], tier, struts=True))
            else:
                out.append(pad_premium(cx, row, TOPS[r_i], tier, i))
            bx, by = P(cx, TOPS[r_i] + 0.5, row)
            sc = (15.5 if r_i == 0 else 13.5) * (0.85 if i == 1 else 1)
            out.append(part_icon(i, tier, bx, by, sc))
            if r_i == 0 and tier == 5:  # 火花雨
                for k in range(14):
                    px = bx + (k * 37 % 120) - 60
                    py = by - 30 - (k * 53 % 260)
                    out.append(f'<path d="M{px:.1f},{py:.1f} l3,-9 l3,9 l9,3 l-9,3 l-3,9 l-3,-9 l-9,-3 Z" fill="#FFF3B0" opacity="0.9"/>')
    # 卡片：后排先画
    for r_i, data in [(3, ROW4), (2, ROW3), (1, ROW2)]:
        for i, cx in enumerate(COLS):
            tier, nm, pr = data[i]
            bx, by = P(cx, CARD_B[r_i], ROWS[r_i])
            out.append(compact_card(bx, by, tier, nm, pr))
    for i, cx in enumerate(COLS):
        tier, nm, pr, short = ROW1[i]
        bx, by = P(cx, CARD_B[0], ROWS[0])
        out.append(full_card(bx, by, tier, nm, pr, short))
    # Roll 按钮
    out.append(cyl(RB[0], RB[1], 4.6, 0, 0.45, C["graphite"], C["graphite2"]))
    out.append(cyl(RB[0], RB[1], 3.4, 0.45, 1.45, C["white"], "#E9ECF6"))
    bx, by = P(RB[0], 1.9, RB[1])
    out.append(f'<ellipse cx="{bx:.1f}" cy="{by:.1f}" rx="{1.45*KX:.1f}" ry="{1.45*KZY:.1f}" fill="#2BB34A"/>')
    out.append(f'<path d="M{bx-1.45*KX:.1f},{by:.1f} A{1.45*KX:.1f},{0.75*KY+4:.1f} 0 0 1 {bx+1.45*KX:.1f},{by:.1f} Z" fill="#3BD85C"/>')
    out.append(f'<ellipse cx="{bx-10:.1f}" cy="{by-14:.1f}" rx="14" ry="7" fill="#FFFFFF" opacity="0.5"/>')
    out.append(f'<circle cx="{bx:.1f}" cy="{by-6:.1f}" r="60" fill="#3BD85C" opacity="0.18" filter="url(#blur8)"/>')
    # 概率牌、升级全息板：后仰 20° 的矮斜面板（顶高约 3.8），镜头从上方越过它们看部件台
    out.append(lectern(ODDS[0], ODDS[1], 5.4, 1.9, odds_content, 260, 92))
    out.append(lectern(HOLO[0], HOLO[1], 6.8, 2.6, lambda: holo_content("max"), 320, 130, holo=True))
    # 角色（站在按钮前，背对镜头）
    out.append(character(*P(2.8, 0, 7.4)))
    out.append("</g>")
    # 正面放大：升级全息板
    out.append(holo_front(28, 112))
    # 标注
    lx = 1200
    lx = 1236
    p = P(COLS[3] - 3.6, 0.6, ROWS[3]); out.append(callout(p[0], p[1], lx, 640, "第 4 排 · 豪华台", "Robux 解锁 · 底部喷口冒金光", "#FFD84A"))
    p = P(COLS[3] - 3.1, 0.5, ROWS[2]); out.append(callout(p[0], p[1], lx, 742, "第 3 排 · 升级台", "环灯 + 支撑臂 · 台面 3.4"))
    p = P(COLS[3] - 2.8, 1.2, ROWS[1]); out.append(callout(p[0], p[1], lx, 844, "第 2 排 · 朴素圆台", "台面 2.4 · 紧凑价格卡"))
    p = P(COLS[3] - 2.8, 0.6, ROWS[0]); out.append(callout(p[0], p[1], lx, 946, "第 1 排 · 朴素圆台", "降到 1.4 · 完整价格卡"))
    hb = P(HOLO[0] - 3.0, 3.0, HOLO[1]); out.append(callout(hb[0], hb[1], lx, 1250, "Roll 升级全息板", "右手边，后仰斜面", C["cyan"]))
    ob = P(ODDS[0] + 2.4, 2.6, ODDS[1]); out.append(callout(ob[0], ob[1], 40, 1250, "概率牌 · 五档", "按当前总幸运刷新"))
    rb = P(RB[0] + 2.0, 1.0, RB[1]); out.append(callout(rb[0], rb[1], 40, 1360, "Roll 按钮（位置不变）", None, "#7CF29A"))
    p = P(COLS[2] + 2.0, 12.0, ROWS[0]); out.append(callout(p[0], p[1], 40, 560, "传说：彩虹光柱 + 火花雨", "买不起：红价 + 还差 + 获取金币", "#FFD27A"))
    out.append(pill(28, 26, 720, 64, "#120E33", "#5B4FA8", 2, 0.88, 18))
    out.append(text(52, 70, "Roll 区 · 四排全开", 30, "#FFFFFF", 800))
    out.append(text(330, 69, "点位 4 / 4 · 未解锁的排藏在地板下", 20, C["sub"], 700))
    return "".join(out)


def holo_content(mode="default"):
    """全息板内容，设计坐标 320 × 130。"""
    out = ['<rect x="0" y="0" width="320" height="130" rx="14" fill="#0E2A4A" opacity="0.86" stroke="#4FD8FF" stroke-width="3"/>']
    for k in range(4, 130, 6):
        out.append(f'<line x1="6" y1="{k}" x2="314" y2="{k}" stroke="#7FE6FF" stroke-width="0.8" opacity="0.10"/>')
    out.append(text(160, 21, "ROLL 升级", 15, "#9FF3FF", 900, "middle"))
    rows = [("clover", "幸运 TOTAL LUCK", "1x", "1.25x", "800", "coin"),
            ("dice", "点位 ROLLS", "1", "2", "5,000", "coin")] if mode == "default" else \
           [("clover", "幸运 TOTAL LUCK", "1.25x", "1.5x", "5,000", "coin"),
            ("dice", "点位 ROLLS", "4", "", "MAX", "max")]
    ry = 30
    for ic, lab, a, b, price, kind in rows:
        out.append(f'<rect x="8" y="{ry}" width="304" height="44" rx="10" fill="#14385E" opacity="0.92" stroke="#2C6FA0" stroke-width="1.2"/>')
        icx, icy = 30, ry + 22
        if ic == "clover":
            for dx, dy in [(-6, -6), (6, -6), (-6, 6), (6, 6)]:
                out.append(f'<circle cx="{icx+dx}" cy="{icy+dy}" r="7" fill="#3BD85C"/>')
            out.append(f'<circle cx="{icx}" cy="{icy}" r="3" fill="#2BA347"/>')
        else:
            out.append(f'<rect x="{icx-12}" y="{icy-12}" width="24" height="24" rx="6" fill="#FFFFFF"/>')
            for dx, dy in [(-5, -5), (5, 5), (0, 0)]:
                out.append(f'<circle cx="{icx+dx}" cy="{icy+dy}" r="2.6" fill="#2E3247"/>')
        out.append(text(52, ry + 17, lab, 11, "#BFEFFF", 800))
        out.append(text(52, ry + 37, a, 15, "#FFFFFF", 900))
        aw = len(a) * 9 + 8
        if kind == "max":
            out.append(text(52 + aw, ry + 37, "已满（含 Robux 第 4 排）", 12, "#BFEFFF", 700))
            out.append(pill(226, ry + 10, 78, 24, "#5A6080", None, 0, 1))
            out.append(text(265, ry + 27, "MAX", 13, "#FFFFFF", 900, "middle"))
            ry += 50
            continue
        out.append(text(52 + aw, ry + 37, "→", 15, "#7CF29A", 900))
        out.append(text(52 + aw + 20, ry + 37, b, 15, "#7CF29A", 900))
        if kind == "coin":
            out.append(pill(226, ry + 10, 78, 24, "#3BD85C", None, 0, 1))
            out.append(coin(240, ry + 22, 6))
            out.append(text(250, ry + 27, price, 13, "#0E2A12", 900))
        else:
            out.append(pill(226, ry + 10, 78, 24, "#FFFFFF", None, 0, 1))
            out.append(text(265, ry + 27, "R$ 额外", 12, "#0E2A12", 900, "middle"))
        ry += 50
    return "".join(out)


def odds_content():
    out = ['<rect x="0" y="0" width="260" height="92" rx="12" fill="#3A3F5A" stroke="#5A6080" stroke-width="2"/>']
    out.append(text(130, 22, "概率 · TOTAL LUCK 1x", 13, "#C9D1E0", 800, "middle"))
    xs = 16
    for lab, pc, col in [("基础", "48.8%", C["basic"]), ("高级", "32%", C["adv"]), ("精英", "13%", C["elite"]), ("史诗", "5%", C["epic"]), ("传说", "1.2%", C["legend"])]:
        out.append(f'<rect x="{xs}" y="32" width="40" height="7" rx="3" fill="{col}"/>')
        out.append(text(xs + 20, 58, lab, 12, "#E6ECF5", 700, "middle"))
        out.append(text(xs + 20, 77, pc, 12, col, 800, "middle"))
        xs += 46
    return "".join(out)


def lectern(cx, cz, w, h, content, dw, dh, holo=False, tilt=20, bottom=1.0):
    """后仰的斜面板：底边在 (y = bottom, z = cz)，向 +Z 后仰 tilt°。content() 在 dw × dh 的设计坐标里画。"""
    out = []
    out.append(cyl(cx, cz + 0.6, 2.4, 0, 0.35, C["graphite"], C["graphite2"]))
    out.append(cyl(cx, cz + 0.6, 0.7, 0.35, bottom + 0.2, C["graphite3"], C["graphite2"]))
    t = math.radians(tilt)
    ytop, ztop = bottom + h * math.cos(t), cz + h * math.sin(t)
    TL, TR = P(cx + w / 2, ytop, ztop), P(cx - w / 2, ytop, ztop)
    BL = P(cx + w / 2, bottom, cz)
    a = (TR[0] - TL[0]) / dw
    cc, d = (BL[0] - TL[0]) / dh, (BL[1] - TL[1]) / dh
    if holo:
        out.append(poly([TL, TR, P(cx - w / 2, bottom, cz), BL], "#4FD8FF", 'opacity="0.35" filter="url(#blur8)"'))
    out.append(f'<g transform="matrix({a:.4f} 0 {cc:.4f} {d:.4f} {TL[0]:.1f} {TL[1]:.1f})">{content()}</g>')
    return "".join(out)


def holo_front(x, y):
    k = 1.45
    w, h = 320 * k + 48, 130 * k + 150
    out = [f'<rect x="{x}" y="{y}" width="{w:.0f}" height="{h:.0f}" rx="18" fill="#120E33" opacity="0.9" stroke="#4FD8FF" stroke-width="2"/>']
    out.append(text(x + 22, y + 36, "Roll 升级全息板 · 正面（默认状态）", 20, "#9FF3FF", 800))
    out.append(f'<rect x="{x+18}" y="{y+52}" width="{320*k+12:.0f}" height="{130*k+12:.0f}" rx="20" fill="#4FD8FF" opacity="0.22" filter="url(#blur8)"/>')
    out.append(f'<g transform="translate({x+24} {y+58}) scale({k})">{holo_content("default")}</g>')
    ty = y + 58 + 130 * k + 28
    for line in ["和屏幕上的 Roll 升级面板（U1）同一套视觉：三叶草 / 骰子 + 当前 → 下一级 + 价格胶囊",
                 "后仰 20° 的矮斜面板，顶高约 3.8，镜头从上方越过它看部件台",
                 "点位 3 → 4 是白色 Robux 胶囊；全开后显示 MAX（见主图）"]:
        out.append(text(x + 22, ty, line, 14, C["sub"], 600))
        ty += 22
    return "".join(out)


def character(x, y):
    s = 0.95
    out = [f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{30*s:.1f}" ry="9" fill="#000" opacity="0.18"/>']
    out.append(f'<rect x="{x-15*s:.1f}" y="{y-40*s:.1f}" width="{14*s:.1f}" height="{40*s:.1f}" fill="#2E3247"/>')
    out.append(f'<rect x="{x+1*s:.1f}" y="{y-40*s:.1f}" width="{14*s:.1f}" height="{40*s:.1f}" fill="#2E3247"/>')
    out.append(f'<rect x="{x-18*s:.1f}" y="{y-86*s:.1f}" width="{36*s:.1f}" height="{48*s:.1f}" rx="4" fill="#3E63E0"/>')
    out.append(f'<rect x="{x-31*s:.1f}" y="{y-86*s:.1f}" width="{12*s:.1f}" height="{42*s:.1f}" rx="3" fill="#F1C99B"/>')
    out.append(f'<rect x="{x+19*s:.1f}" y="{y-86*s:.1f}" width="{12*s:.1f}" height="{42*s:.1f}" rx="3" fill="#F1C99B"/>')
    out.append(f'<rect x="{x-14*s:.1f}" y="{y-116*s:.1f}" width="{28*s:.1f}" height="{29*s:.1f}" rx="5" fill="#F1C99B"/>')
    out.append(f'<rect x="{x-14*s:.1f}" y="{y-116*s:.1f}" width="{28*s:.1f}" height="{11*s:.1f}" rx="4" fill="#5A3A22"/>')
    return "".join(out)


# ---------------------------------------------------------------- 右栏 1：侧剖面 · 视线
def section(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 40, "侧剖面 · 视线检查（建议值，白模定稿）", 23, "#FFFFFF", 800))
    out.append(text(x + 22, y + 68, "排距 6.5 · 台面逐排 +1 · 卡底逐排 +2.4；第 1 排完整卡高 3.3，后排紧凑卡高 2.2", 15, C["sub"], 600))
    out.append(text(x + 22, y + 90, "蓝虚线：镜头 → 前一排卡顶，延长到后一排；后排卡底都在线上方，16 张卡互不遮挡", 15, C["sub"], 600))
    s = 14.0
    gx0, gy0 = x + 40, y + h - 46

    def S(z, yy):
        return (gx0 + (z + 2) * s, gy0 - yy * s)
    a, b = S(-2, 0), S(50.5, 0)
    out.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="#8C86BE" stroke-width="2"/>')
    e = S(HOME_BACK, 0)
    out.append(f'<line x1="{e[0]:.1f}" y1="{e[1]-6:.1f}" x2="{e[0]:.1f}" y2="{e[1]+12:.1f}" stroke="#3BD85C" stroke-width="4"/>')
    out.append(text(e[0], e[1] + 30, "背边 47.6", 13, "#7CF29A", 700, "middle"))
    cam = (-1.0, 13.0)
    cp = S(*cam)
    cols = [C["legend"], C["epic"], C["elite"], C["adv"]]
    cw = [3.2, 2.4, 2.4, 2.4]
    for i in range(4):
        z = ROWS[i]
        p0, p1 = S(z - 3.1, 0), S(z + 3.1, TOPS[i])
        out.append(f'<rect x="{p0[0]:.1f}" y="{p1[1]:.1f}" width="{p1[0]-p0[0]:.1f}" height="{p0[1]-p1[1]:.1f}" fill="#E9ECF6" stroke="#2E3247" stroke-width="2"/>')
        out.append(text((p0[0] + p1[0]) / 2, p1[1] - 6, f"{TOPS[i]:g}", 13, "#FFFFFF", 800, "middle"))
        c0, c1 = S(z - cw[i], CARD_B[i]), S(z + cw[i], CARD_B[i] + CARD_H[i])
        out.append(f'<rect x="{c0[0]:.1f}" y="{c1[1]:.1f}" width="{c1[0]-c0[0]:.1f}" height="{c0[1]-c1[1]:.1f}" rx="6" fill="{cols[i]}" opacity="0.9"/>')
        out.append(text((c0[0] + c1[0]) / 2, c0[1] - 7, f"卡底 {CARD_B[i]:g}", 12, "#101326", 900, "middle"))
        out.append(text(S(z, 0)[0], gy0 + 22, f"z {z:g}", 13, C["sub"], 700, "middle"))
        if i < 3:
            tz, ty = z + cw[i], CARD_B[i] + CARD_H[i]
            z2 = ROWS[i + 1] + 1
            y2 = cam[1] + (ty - cam[1]) * (z2 - cam[0]) / (tz - cam[0])
            q = S(z2, y2)
            out.append(f'<line x1="{cp[0]:.1f}" y1="{cp[1]:.1f}" x2="{q[0]:.1f}" y2="{q[1]:.1f}" stroke="#4FD8FF" stroke-width="1.6" stroke-dasharray="6 5" opacity="0.85"/>')
    # 斜面板 + 越过它看第 1 排台面的视线
    lb, lt = S(HOLO[1], 1.0), S(HOLO[1] + 2.6 * math.sin(math.radians(20)), 1.0 + 2.6 * math.cos(math.radians(20)))
    out.append(f'<line x1="{lb[0]:.1f}" y1="{lb[1]:.1f}" x2="{lt[0]:.1f}" y2="{lt[1]:.1f}" stroke="#4FD8FF" stroke-width="6" stroke-linecap="round"/>')
    pb = S(HOLO[1] + 0.6, 0)
    out.append(f'<line x1="{pb[0]:.1f}" y1="{pb[1]:.1f}" x2="{pb[0]:.1f}" y2="{lb[1]:.1f}" stroke="#4A5070" stroke-width="4"/>')
    q = S(ROWS[0] - 3.1, TOPS[0])
    out.append(f'<line x1="{cp[0]:.1f}" y1="{cp[1]:.1f}" x2="{q[0]:.1f}" y2="{q[1]:.1f}" stroke="#7CF29A" stroke-width="1.4" stroke-dasharray="3 5" opacity="0.8"/>')
    out.append(text(lt[0] + 10, lt[1] - 6, "斜面板 顶 3.8", 12, "#9FF3FF", 700))
    rb = S(RB[1] - 2.2, 0)
    out.append(f'<rect x="{rb[0]-12:.1f}" y="{rb[1]-2.65*s:.1f}" width="24" height="{2.65*s:.1f}" rx="5" fill="#3BD85C"/>')
    out.append(f'<circle cx="{cp[0]:.1f}" cy="{cp[1]:.1f}" r="7" fill="#4FD8FF"/>')
    out.append(text(cp[0] + 10, cp[1] - 10, "默认镜头 (z −1, 高 13)", 13, "#9FF3FF", 700))
    return "".join(out)


# ---------------------------------------------------------------- 右栏 2：升起演出三格
def sequence(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 40, "部件台升起 · 约 2 秒（F3，第 2–4 排）", 23, "#FFFFFF", 800))
    fw = (w - 44 - 24) / 3
    labels = [("① 0–0.4 s", "地板沿中缝向两侧滑开"), ("② 0.4–1.6 s", "台子带蒸汽升起，环灯扫一圈"), ("③ 1.6–2.0 s", "地板合拢到台座边缘")]
    for k in range(3):
        fx = x + 22 + k * (fw + 12)
        fy = y + 60
        fh = h - 80
        out.append(f'<rect x="{fx:.1f}" y="{fy:.1f}" width="{fw:.1f}" height="{fh:.1f}" rx="14" fill="#221C55"/>')
        gy = fy + fh - 70
        cx = fx + fw / 2
        s = 16
        # 地面
        out.append(f'<rect x="{fx+10:.1f}" y="{gy:.1f}" width="{fw-20:.1f}" height="10" fill="#DEDBF0"/>')
        opening = [1.0, 1.0, 0.0][k]
        hole = 3.6 * s
        if k < 2:
            out.append(f'<rect x="{cx-hole:.1f}" y="{gy:.1f}" width="{hole*2:.1f}" height="14" fill="#0B0A1C"/>')
            for sg in (-1, 1):
                px = cx + sg * hole - (0 if sg > 0 else 3.4 * s) + (0 if sg < 0 else 0)
                px = cx + sg * (hole + 1.7 * s) - 1.7 * s
                out.append(f'<rect x="{px:.1f}" y="{gy-4:.1f}" width="{3.4*s:.1f}" height="8" fill="#D6D1EC" stroke="{C["yellow"]}" stroke-width="2"/>')
        # 台子
        rise = [0.05, 0.62, 1.0][k]
        top = 3.4 * s * rise
        if k > 0:
            out.append(f'<rect x="{cx-2.5*s:.1f}" y="{gy-top:.1f}" width="{5*s:.1f}" height="{top:.1f}" fill="#E9ECF6"/>')
            rc = "#9FF3FF" if k == 1 else C["adv"]
            out.append(f'<rect x="{cx-2.6*s:.1f}" y="{gy-top+4:.1f}" width="{5.2*s:.1f}" height="6" fill="{rc}" filter="url(#glowS)"/>')
            out.append(f'<rect x="{cx-2.5*s:.1f}" y="{gy-top:.1f}" width="{5*s:.1f}" height="5" fill="{C["graphite"]}"/>')
        if k == 2:
            out.append(f'<rect x="{cx-3.1*s:.1f}" y="{gy-8:.1f}" width="{6.2*s:.1f}" height="8" fill="{C["graphite"]}"/>')
            out.append(f'<rect x="{fx+10:.1f}" y="{gy-3:.1f}" width="{cx-3.1*s-fx-10:.1f}" height="6" fill="#D6D1EC"/>')
            out.append(f'<rect x="{cx+3.1*s:.1f}" y="{gy-3:.1f}" width="{fx+fw-10-cx-3.1*s:.1f}" height="6" fill="#D6D1EC"/>')
            out.append(f'<path d="M{cx-1.6*s:.1f},{gy-top-6:.1f} q{1.6*s:.1f},-30 {3.2*s:.1f},0" fill="none" stroke="#2F8CFF" stroke-width="3" opacity="0.6"/>')
        if k == 1:
            out.append(steam(cx - 40, gy - 4, 0.8))
            out.append(steam(cx + 46, gy - 4, 0.7))
        out.append(text(fx + 14, gy + 36, labels[k][0], 15, "#FFFFFF", 800))
        out.append(text(fx + 14, gy + 58, labels[k][1], 14, C["sub"], 600))
    return "".join(out)


# ---------------------------------------------------------------- 右栏 3：俯视尺寸
def plan(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 40, "俯视 · 场地尺寸（家园本地坐标）", 23, "#FFFFFF", 800))
    s = 8.6
    dx0, dy0, dw, dh = x + 24, y + 56, w - 48, 52 * s
    ox = dx0 + dw / 2 + 4 * s
    oy = dy0 + dh

    def T(px, pz):  # 玩家视角：+X 在左，+Z 向上
        return (ox - px * s, oy - (pz - 2) * s)
    cid = "planclip"
    out.append(f'<clipPath id="{cid}"><rect x="{dx0}" y="{dy0}" width="{dw}" height="{dh}" rx="10"/></clipPath>')
    out.append(f'<g clip-path="url(#{cid})">')
    out.append(f'<rect x="{dx0}" y="{dy0}" width="{dw}" height="{dh}" fill="#0F0C2A"/>')
    hexpts = [T(55, 0), T(27.5, HOME_BACK), T(-27.5, HOME_BACK), T(-55, 0)]
    out.append(poly(hexpts, "#2A2460", 'stroke="#3BD85C" stroke-width="3"'))
    zx0, zx1, zz0, zz1 = 22.4, -14.6, 18.2, 46.2
    out.append(poly([T(zx0, zz0), T(zx1, zz0), T(zx1, zz1), T(zx0, zz1)], "#3A3375", 'stroke="#B4ADD8" stroke-width="2"'))
    rc = ["#B8C2D1", "#2F8CFF", "#A45CFF", "#FF9A2E"]
    for cx in COLS:  # 旧方案：排距 7、第 1 排不动 → 第 4 排伸出背边
        p = T(cx, 24.7 + 21)
        out.append(f'<circle cx="{p[0]:.1f}" cy="{p[1]:.1f}" r="{3.1*s:.1f}" fill="none" stroke="#FF5E5E" stroke-width="2" stroke-dasharray="4 4"/>')
    for ri, z in enumerate(ROWS):
        for cx in COLS:
            p = T(cx, z)
            dash = 'stroke-dasharray="6 5"' if ri >= 2 else ""
            out.append(f'<circle cx="{p[0]:.1f}" cy="{p[1]:.1f}" r="{3.1*s:.1f}" fill="#1D1A40" stroke="{rc[ri]}" stroke-width="3" {dash}/>')
        lp = T(-12.4, z)
        out.append(text(lp[0], lp[1] + 5, f"第 {ri+1} 排 z {z:g}", 13, "#DCD8FF", 700))
    for ci, nm in enumerate(["鼻锥", "燃料舱", "发动机", "尾翼"]):
        p = T(COLS[ci], ROWS[0] - 4.4)
        out.append(text(p[0], p[1] + 4, nm, 13, "#FFFFFF", 800, "middle"))
    p = T(*RB); out.append(f'<circle cx="{p[0]:.1f}" cy="{p[1]:.1f}" r="{2.3*s:.1f}" fill="#3BD85C"/>')
    out.append(text(p[0], p[1] + 36, "Roll 按钮", 13, "#7CF29A", 800, "middle"))
    p = T(*HOLO); out.append(f'<rect x="{p[0]-3.4*s:.1f}" y="{p[1]-5:.1f}" width="{6.8*s:.1f}" height="10" rx="4" fill="#4FD8FF"/>')
    out.append(text(p[0], p[1] + 26, "全息板", 13, "#9FF3FF", 800, "middle"))
    p = T(*ODDS); out.append(f'<rect x="{p[0]-2.7*s:.1f}" y="{p[1]-5:.1f}" width="{5.4*s:.1f}" height="10" rx="4" fill="#8C86BE"/>')
    out.append(text(p[0], p[1] + 26, "概率牌", 13, "#DCD8FF", 800, "middle"))
    e = T(0, HOME_BACK)
    out.append(text(e[0], e[1] - 8, "家园背边 z 47.6", 13, "#7CF29A", 800, "middle"))
    out.append("</g>")
    ty = dy0 + dh + 30
    notes = [("部件区 37 × 28，中心 (3.9, 32.2)；4 列 x = 15.9 / 7.9 / −0.1 / −8.1（不变）", "#DCD8FF"),
             ("4 排 z = 22.7 / 29.2 / 35.7 / 42.2；按钮、全息板、概率牌都在 z = 11.7", "#DCD8FF"),
             ("红虚线：照设计稿「排距 7、第 1 排不动」，第 4 排伸出家园背边约 1.2", "#FFB3B3"),
             ("→ 建议排距 6.5、第 1 排前移 2（离按钮仍有 11）", "#FFB3B3")]
    for n, col in notes:
        out.append(text(x + 24, ty, n, 15, col, 600))
        ty += 25
    return "".join(out)


# ---------------------------------------------------------------- 底部：台座分级（正立面）
def elev_plain(x, gy, s, top, tier, slot):
    bh, sh = (top - 0.4) * s, 0.4 * s
    out = [f'<rect x="{x-2.2*s:.1f}" y="{gy-bh:.1f}" width="{4.4*s:.1f}" height="{bh:.1f}" fill="#B9B3D6"/>',
           f'<rect x="{x-2.2*s:.1f}" y="{gy-bh:.1f}" width="{4.4*s:.1f}" height="{bh:.1f}" fill="url(#cylShade)"/>',
           f'<ellipse cx="{x:.1f}" cy="{gy:.1f}" rx="{2.2*s:.1f}" ry="{0.22*s:.1f}" fill="#B9B3D6"/>',
           f'<ellipse cx="{x:.1f}" cy="{gy-bh+0.04*s:.1f}" rx="{2.62*s:.1f}" ry="{0.3*s:.1f}" fill="{TIER[tier][1]}"/>',
           f'<rect x="{x-2.6*s:.1f}" y="{gy-bh-sh:.1f}" width="{5.2*s:.1f}" height="{sh:.1f}" fill="#E2DEF0"/>',
           f'<rect x="{x-2.6*s:.1f}" y="{gy-bh-sh:.1f}" width="{5.2*s:.1f}" height="{sh:.1f}" fill="url(#cylShade)"/>',
           f'<ellipse cx="{x:.1f}" cy="{gy-bh:.1f}" rx="{2.6*s:.1f}" ry="{0.3*s:.1f}" fill="#D3CEE8"/>',
           f'<ellipse cx="{x:.1f}" cy="{gy-bh-sh:.1f}" rx="{2.6*s:.1f}" ry="{0.3*s:.1f}" fill="#F0EEF8" stroke="#9C95C8" stroke-width="1.5"/>']
    out.append(part_icon(slot, tier, x, gy - (top + 0.5) * s, s))
    return "".join(out)


def elev_upg(x, gy, s, top, tier, slot):
    ct = top - 0.32
    out = [f'<rect x="{x-3.1*s:.1f}" y="{gy-0.5*s:.1f}" width="{6.2*s:.1f}" height="{0.5*s:.1f}" rx="4" fill="{C["graphite"]}"/>',
           f'<line x1="{x-2.9*s:.1f}" y1="{gy-0.5*s:.1f}" x2="{x+2.9*s:.1f}" y2="{gy-0.5*s:.1f}" stroke="{C["yellow"]}" stroke-width="4" stroke-dasharray="10 7"/>',
           f'<rect x="{x-2.5*s:.1f}" y="{gy-ct*s:.1f}" width="{5*s:.1f}" height="{(ct-0.5)*s:.1f}" fill="#E9ECF6"/>',
           f'<rect x="{x-2.5*s:.1f}" y="{gy-ct*s:.1f}" width="{5*s:.1f}" height="{(ct-0.5)*s:.1f}" fill="url(#cylShade)"/>']
    for sg in (-1, 1):
        out.append(f'<line x1="{x+sg*2.95*s:.1f}" y1="{gy-0.5*s:.1f}" x2="{x+sg*2.55*s:.1f}" y2="{gy-(ct-0.1)*s:.1f}" stroke="#7E879E" stroke-width="9" stroke-linecap="round"/>')
        out.append(f'<line x1="{x+sg*2.95*s:.1f}" y1="{gy-0.5*s:.1f}" x2="{x+sg*2.55*s:.1f}" y2="{gy-(ct-0.1)*s:.1f}" stroke="#E3E8F2" stroke-width="4" stroke-linecap="round"/>')
    out.append(f'<rect x="{x-2.6*s:.1f}" y="{gy-(ct+0.15)*s:.1f}" width="{5.2*s:.1f}" height="{0.15*s+1:.1f}" fill="{TIER[tier][1]}" filter="url(#glowS)"/>')
    out.append(f'<rect x="{x-2.5*s:.1f}" y="{gy-top*s:.1f}" width="{5*s:.1f}" height="{0.17*s:.1f}" fill="{C["graphite"]}"/>')
    out.append(f'<ellipse cx="{x:.1f}" cy="{gy-top*s:.1f}" rx="{1.5*s:.1f}" ry="5" fill="{C["teal"]}" opacity="0.7"/>')
    out.append(part_icon(slot, tier, x, gy - (top + 0.5) * s, s))
    return "".join(out)


def elev_prem(x, gy, s, top, tier, slot):
    ct = top - 0.32
    out = [f'<rect x="{x-3.4*s:.1f}" y="{gy-7.6*s:.1f}" width="{6.8*s:.1f}" height="{7.6*s:.1f}" fill="url(#auraGold)" opacity="0.6"/>']
    nxs = [-3.0, -2.12, 0, 2.12, 3.0]
    for k, nx in enumerate(nxs[:2] + nxs[3:]):
        out.append(stream(x + nx * s, gy - 0.95 * s, 40 + k, s, 8, 6.4))
    out.append(f'<path d="M{x-3.55*s:.1f},{gy:.1f} L{x+3.55*s:.1f},{gy:.1f} L{x+3.3*s:.1f},{gy-0.6*s:.1f} L{x-3.3*s:.1f},{gy-0.6*s:.1f} Z" fill="{C["graphite"]}" stroke="#FFD84A" stroke-width="3"/>')
    for nx in nxs:
        out.append(f'<rect x="{x+nx*s-0.27*s:.1f}" y="{gy-0.95*s:.1f}" width="{0.55*s:.1f}" height="{0.35*s:.1f}" fill="{C["graphite3"]}"/>')
        out.append(f'<ellipse cx="{x+nx*s:.1f}" cy="{gy-0.95*s:.1f}" rx="{0.3*s:.1f}" ry="4" fill="#FFD84A" filter="url(#glowS)"/>')
    out.append(f'<rect x="{x-2.4*s:.1f}" y="{gy-ct*s:.1f}" width="{4.8*s:.1f}" height="{(ct-0.6)*s:.1f}" fill="#6A3BD6"/>')
    out.append(f'<rect x="{x-2.4*s:.1f}" y="{gy-ct*s:.1f}" width="{4.8*s:.1f}" height="{(ct-0.6)*s:.1f}" fill="url(#cylShade)"/>')
    for yb in (1.1, ct - 0.45):
        out.append(f'<rect x="{x-2.45*s:.1f}" y="{gy-(yb+0.14)*s:.1f}" width="{4.9*s:.1f}" height="{0.14*s+1:.1f}" fill="#FFD84A"/>')
    out.append(f'<rect x="{x-15:.1f}" y="{gy-2.0*s:.1f}" width="30" height="18" rx="5" fill="#FFD84A" stroke="#8A5A00" stroke-width="1.5"/>')
    out.append(text(x, gy - 2.0 * s + 14, "R$", 12, "#3A2508", 900, "middle"))
    out.append(f'<rect x="{x-2.6*s:.1f}" y="{gy-(ct+0.15)*s:.1f}" width="{5.2*s:.1f}" height="{0.15*s+1:.1f}" fill="{TIER[tier][1]}" filter="url(#glowS)"/>')
    out.append(f'<rect x="{x-2.5*s:.1f}" y="{gy-top*s:.1f}" width="{5*s:.1f}" height="{0.17*s:.1f}" fill="#E0A92A"/>')
    out.append(f'<ellipse cx="{x:.1f}" cy="{gy-top*s:.1f}" rx="{1.5*s:.1f}" ry="5" fill="{C["teal"]}" opacity="0.7"/>')
    out.append(part_icon(slot, tier, x, gy - (top + 0.5) * s, s))
    for nx in (-2.12, 2.12):  # 前侧两个喷口的光点流盖在台身前
        out.append(stream(x + nx * s, gy - 0.95 * s, 60 + int(nx), s, 6, 5.6))
    return "".join(out)


PAD_TIERS = [
    ("第 1–2 排 · 朴素圆台", "默认点位 / 金币第 2 点位", "#B8C2D1",
     ["圆柱台身 + 一块圆台面板，浅灰石材感", "唯一装饰：台面下沿一圈稀有度色细线（不发光）", "不加底座、灯、粒子，部件和价格卡是主角",
      "台面直径 5.2，高 1.4 / 2.4"]),
    ("第 3 排 · 升级台座", "金币第 3 点位", "#4FD8FF",
     ["沿用现有圆台：石墨底座 + 黄色虚线圈", "稀有度环灯 + 4 根镀铬支撑臂", "台面中心青色悬浮盘，部件悬在上方",
      "台面 3.4，一眼看出比前两排高一级"]),
    ("第 4 排 · Robux 豪华台", "Robux「额外点位」", "#FFD84A",
     ["紫晶台身 + 两道金色包边，八边形底座", "底座 8 个喷口向上冒金色光点 + 星芒\n（每口一个 ParticleEmitter）",
      "金色光幕由下往上渐隐，每 4 s 一次脉冲", "邻居家园只显示光幕，不放粒子（省性能）"]),
]


def pad_band(y0):
    out = [f'<rect x="0" y="{y0}" width="{W}" height="{H-y0}" fill="#0B0925"/>',
           f'<line x1="28" y1="{y0+2}" x2="{W-28}" y2="{y0+2}" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(32, y0 + 54, "部件台分级 · 正立面（S1 / F3）", 32, "#FFFFFF", 900))
    out.append(text(560, y0 + 52, "越往后越贵越亮：前两排朴素、第 3 排升级、第 4 排 Robux 带喷口特效；稀有度只靠环灯 / 细线和价格卡表达", 18, C["sub"], 600))
    pw, gap = (W - 56 - 2 * 16) / 3, 16
    ph = H - y0 - 100
    s = 24
    for i, (title, sub, col, notes) in enumerate(PAD_TIERS):
        px, py = 28 + i * (pw + gap), y0 + 78
        out.append(f'<rect x="{px:.1f}" y="{py}" width="{pw:.1f}" height="{ph}" rx="20" fill="#17133C" stroke="{col}" stroke-opacity="0.6" stroke-width="2"/>')
        out.append(text(px + 22, py + 40, title, 25, col, 800))
        out.append(text(px + pw - 20, py + 39, sub, 15, C["sub"], 700, "end"))
        gx0, gy = px + 14, py + ph - 26
        out.append(f'<rect x="{gx0:.1f}" y="{py+56}" width="{372}" height="{ph-70}" rx="14" fill="#221C55"/>')
        out.append(f'<rect x="{gx0+8:.1f}" y="{gy:.1f}" width="356" height="6" rx="3" fill="#DEDBF0"/>')
        if i == 0:
            out.append(elev_plain(gx0 + 100, gy, 30, 1.4, 2, 0))
            out.append(elev_plain(gx0 + 272, gy, 30, 2.4, 4, 3))
            out.append(text(gx0 + 100, gy + 20, "第 1 排", 13, C["sub"], 700, "middle"))
            out.append(text(gx0 + 272, gy + 20, "第 2 排", 13, C["sub"], 700, "middle"))
        elif i == 1:
            out.append(elev_upg(gx0 + 186, gy, 32, 3.4, 3, 1))
        else:
            out.append(elev_prem(gx0 + 186, gy, 30, 4.4, 4, 2))
        ty = py + 92
        for n in notes:
            out.append(f'<circle cx="{px+408:.1f}" cy="{ty-6}" r="4" fill="{col}"/>')
            lines = n.split("\n")
            for ln in lines:
                out.append(text(px + 420, ty, ln, 16, "#DCD8FF", 600))
                ty += 24
            ty += 12
    return "".join(out)


def build():
    defs = [glow_filters(),
            '<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#090726"/><stop offset="0.6" stop-color="#22155A"/><stop offset="1" stop-color="#3B2477"/></linearGradient>',
            '<linearGradient id="cylShade" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#000" stop-opacity="0.28"/><stop offset="0.35" stop-color="#FFF" stop-opacity="0.12"/><stop offset="0.7" stop-color="#000" stop-opacity="0.05"/><stop offset="1" stop-color="#000" stop-opacity="0.35"/></linearGradient>',
            '<linearGradient id="auraGold" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#FFD84A" stop-opacity="0.55"/><stop offset="0.5" stop-color="#FFB347" stop-opacity="0.18"/><stop offset="1" stop-color="#FFB347" stop-opacity="0"/></linearGradient>',
            '<linearGradient id="rainbowBeam" x1="0" y1="0" x2="1" y2="0">' + "".join(f'<stop offset="{i/6:.3f}" stop-color="{c}"/>' for i, c in enumerate(RAINBOW)) + '</linearGradient>']
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>', main_view()]
    RX = 1570
    body.append(text(RX + 4, 62, "A-C5 · Roll 区扩建", 40, "#FFFFFF", 900))
    body.append(text(RX + 6, 98, "M2 原画 · 对应 S1 阶梯部件区、S2 升级全息板、F3 升起、F4 史诗 / 传说揭晓", 18, C["sub"], 600))
    body.append(section(RX, 118, 808, 370))
    body.append(sequence(RX, 500, 808, 268))
    body.append(plan(RX, 780, 808, 696))
    body.append(pad_band(MH))
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{"".join(defs)}</defs>{"".join(body)}</svg>'
    return svg


if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / "A-C5_Roll区扩建.png"
    render(build(), W, H, str(out))
    print(out)
