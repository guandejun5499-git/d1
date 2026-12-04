"""A-D4 第 4–5 档部件：史诗（第 4 档）、传说（第 5 档）× 鼻锥 / 燃料舱 / 发动机 / 尾翼，共 8 件。
正立面示意，y 向上、单位 studs；机身直径 4（接口环 4.4），高度沿用第 3 档（鼻锥 3.4、燃料舱 8、发动机 3.4）。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from common import *

W, H = 2400, 1500
EPIC, EPIC_L, EPIC_D = "#A45CFF", "#C78CFF", "#2A0F5E"
GOLD, GOLD_L, GOLD_D = "#FFD050", "#FFF4C2", "#A8650F"
uid = [0]


def nid(p):
    uid[0] += 1
    return f"{p}{uid[0]}"


def L(cx, by, s):
    return lambda x, y: (cx + x * s, by - y * s)


def pts(seq):
    return " L".join(f"{a:.1f},{b:.1f}" for a, b in seq)


def poly(seq, fill, extra=""):
    return f'<path d="M{pts(seq)} Z" fill="{fill}" {extra}/>'


def rect(p, x0, y0, x1, y1, fill, extra=""):
    (ax, ay), (bx, by) = p(x0, y1), p(x1, y0)
    return f'<rect x="{min(ax,bx):.1f}" y="{min(ay,by):.1f}" width="{abs(bx-ax):.1f}" height="{abs(by-ay):.1f}" fill="{fill}" {extra}/>'


def star4(x, y, r, col, op=1.0):
    k = 0.26
    return (f'<path d="M{x:.1f},{y-r:.1f} L{x+r*k:.1f},{y-r*k:.1f} L{x+r:.1f},{y:.1f} L{x+r*k:.1f},{y+r*k:.1f} '
            f'L{x:.1f},{y+r:.1f} L{x-r*k:.1f},{y+r*k:.1f} L{x-r:.1f},{y:.1f} L{x-r*k:.1f},{y-r*k:.1f} Z" fill="{col}" opacity="{op:.2f}"/>')


def ring_back(c, rx, ry, col, w, op=0.55):
    return f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{rx:.1f}" ry="{ry:.1f}" fill="none" stroke="{col}" stroke-width="{w:.1f}" opacity="{op}"/>'


def ring_front(c, rx, ry, col, w, glow=True):
    seq = [(c[0] + rx * math.cos(t), c[1] + ry * math.sin(t)) for t in [math.pi * i / 30 for i in range(31)]]
    f = 'filter="url(#glowS)"' if glow else ""
    return f'<path d="M{pts(seq)}" fill="none" stroke="{col}" stroke-width="{w:.1f}" stroke-linecap="round" {f}/>'


def diamond(x, y, r, fill, rot=0, stroke=None, op=1.0):
    st = f'stroke="{stroke}" stroke-width="1.5"' if stroke else ""
    return (f'<path d="M{x:.1f},{y-r:.1f} L{x+r*0.6:.1f},{y:.1f} L{x:.1f},{y+r:.1f} L{x-r*0.6:.1f},{y:.1f} Z" fill="{fill}" {st} '
            f'opacity="{op}" transform="rotate({rot} {x:.1f} {y:.1f})"/>')


def shards(p, s, cx, cy, rx, ry, n, seed, size=0.3):
    rng = random.Random(seed)
    out = [f'<ellipse cx="{p(cx,cy)[0]:.1f}" cy="{p(cx,cy)[1]:.1f}" rx="{rx*s:.1f}" ry="{ry*s:.1f}" fill="none" stroke="{GOLD}" '
           f'stroke-width="1.2" stroke-dasharray="4 7" opacity="0.45"/>']
    for i in range(n):
        t = 2 * math.pi * i / n + rng.uniform(-0.3, 0.3)
        x, y = p(cx + rx * math.cos(t), cy + ry * math.sin(t))
        r = s * size * rng.uniform(0.75, 1.2)
        out.append(diamond(x, y, r, "url(#goldBody)" if i % 2 else "#FFF4C2", rng.uniform(-35, 35), "#FFB33D"))
        out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r*1.4:.1f}" fill="#FFD050" opacity="0.18" filter="url(#blur8)"/>')
    return "".join(out)


# ================================================================ 鼻锥
def nose_meteor(cx, by, s):
    p = L(cx, by, s)
    o = []
    o.append(ring_back(p(0, 1.0), 2.75 * s, 0.55 * s, EPIC_L, 0.12 * s))
    for sg in (-1, 1):  # 彗尾（飞行时向下拖）
        a, c1, b = p(sg * 0.25, 3.7), p(sg * 1.7, 3.3), p(sg * 3.0, 1.2)
        o.append(f'<path d="M{a[0]:.1f},{a[1]:.1f} Q{c1[0]:.1f},{c1[1]:.1f} {b[0]:.1f},{b[1]:.1f}" fill="none" stroke="url(#epicFade)" stroke-width="{0.16*s:.1f}" stroke-linecap="round" opacity="0.8"/>')
        for k, (x, y) in enumerate([(1.0, 3.45), (1.9, 2.9), (2.6, 2.0)]):
            q = p(sg * x, y)
            o.append(star4(q[0], q[1], s * (0.22 - k * 0.04), "#E3C8FF", 0.9 - k * 0.2))
    for sg in (-1, 1):  # 彗星小翼
        o.append(poly([p(sg * 1.85, 0.55), p(sg * 2.75, 0.15), p(sg * 2.55, 1.05), p(sg * 1.5, 1.75)], "url(#epicBody)", f'stroke="{EPIC_L}" stroke-width="1.5"'))
    cid = nid("cone")
    cone = (f"M{p(-2,0.35)[0]:.1f},{p(-2,0.35)[1]:.1f} C{p(-1.95,1.4)[0]:.1f},{p(-1.95,1.4)[1]:.1f} {p(-0.8,3.0)[0]:.1f},{p(-0.8,3.0)[1]:.1f} {p(0,3.4)[0]:.1f},{p(0,3.4)[1]:.1f} "
            f"C{p(0.8,3.0)[0]:.1f},{p(0.8,3.0)[1]:.1f} {p(1.95,1.4)[0]:.1f},{p(1.95,1.4)[1]:.1f} {p(2,0.35)[0]:.1f},{p(2,0.35)[1]:.1f} Z")
    o.append(f'<clipPath id="{cid}"><path d="{cone}"/></clipPath><path d="{cone}" fill="url(#whiteBody)"/>')
    o.append(f'<g clip-path="url(#{cid})">' + poly([p(-2.3, 0.75), p(2.3, 1.95), p(2.3, 2.45), p(-2.3, 1.25)], EPIC)
             + poly([p(-2.3, 1.38), p(2.3, 2.58), p(2.3, 2.7), p(-2.3, 1.5)], EPIC_L) + "</g>")
    o.append(rect(p, -2.2, 0, 2.2, 0.35, C["graphite"]))
    w = p(0, 1.45)
    o.append(f'<circle cx="{w[0]:.1f}" cy="{w[1]:.1f}" r="{0.38*s:.1f}" fill="#7FD8FF" stroke="{C["graphite"]}" stroke-width="{0.1*s:.1f}"/>')
    o.append(poly([p(0, 3.15), p(0.32, 3.62), p(0, 4.3), p(-0.32, 3.62)], "#E3C8FF", f'stroke="{EPIC}" stroke-width="2" filter="url(#glowS)"'))
    t = p(0, 3.7)
    o.append(f'<circle cx="{t[0]:.1f}" cy="{t[1]:.1f}" r="{0.6*s:.1f}" fill="{EPIC}" opacity="0.35" filter="url(#blur8)"/>')
    o.append(ring_front(p(0, 1.0), 2.75 * s, 0.55 * s, EPIC_L, 0.12 * s))
    return "".join(o)


def nose_crown(cx, by, s):
    p = L(cx, by, s)
    o = []
    g = p(0, 1.6)
    o.append(f'<circle cx="{g[0]:.1f}" cy="{g[1]:.1f}" r="{2.7*s:.1f}" fill="{GOLD}" opacity="0.18" filter="url(#blur30)"/>')
    dome = (f"M{p(-2.1,0.35)[0]:.1f},{p(-2.1,0.35)[1]:.1f} C{p(-2.1,2.2)[0]:.1f},{p(-2.1,2.2)[1]:.1f} {p(-1.0,2.75)[0]:.1f},{p(-1.0,2.75)[1]:.1f} {p(0,2.75)[0]:.1f},{p(0,2.75)[1]:.1f} "
            f"C{p(1.0,2.75)[0]:.1f},{p(1.0,2.75)[1]:.1f} {p(2.1,2.2)[0]:.1f},{p(2.1,2.2)[1]:.1f} {p(2.1,0.35)[0]:.1f},{p(2.1,0.35)[1]:.1f} Z")
    o.append(f'<path d="{dome}" fill="url(#goldBody)" stroke="{GOLD_D}" stroke-width="1.5"/>')
    o.append(rect(p, -0.05, 2.7, 0.05, 3.05, GOLD_D))
    o.append(poly([p(0, 2.95), p(0.32, 3.3), p(0, 3.8), p(-0.32, 3.3)], "url(#rainbowV)", 'stroke="#FFFFFF" stroke-width="2" filter="url(#glowS)"'))
    w = p(0, 1.85)
    o.append(f'<circle cx="{w[0]:.1f}" cy="{w[1]:.1f}" r="{0.42*s:.1f}" fill="#7FD8FF" stroke="{GOLD_D}" stroke-width="{0.12*s:.1f}"/>')
    for x, h in ((-1.8, 1.75), (-0.95, 2.15), (0.95, 2.15), (1.8, 1.75)):  # 王冠尖齿
        o.append(poly([p(x - 0.36, 1.05), p(x, h), p(x + 0.36, 1.05)], GOLD, f'stroke="{GOLD_D}" stroke-width="1.5"'))
        q = p(x, h)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.13*s:.1f}" fill="#FFF4C2" stroke="{GOLD_D}" stroke-width="1"/>')
    o.append(rect(p, -2.25, 0.35, 2.25, 1.05, "#D88A14", f'stroke="{GOLD_L}" stroke-width="1.5"'))
    o.append(rect(p, -2.25, 0.38, 2.25, 0.5, "url(#rainbowH)"))
    for x, col in ((-1.4, "#FF5E7A"), (0, "#4F8BFF"), (1.4, "#3BD85C")):
        q = p(x, 0.72)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.19*s:.1f}" fill="{col}" stroke="{GOLD_L}" stroke-width="1.5"/>'
                 f'<circle cx="{q[0]-0.06*s:.1f}" cy="{q[1]-0.06*s:.1f}" r="{0.06*s:.1f}" fill="#FFFFFF"/>')
    o.append(rect(p, -2.2, 0, 2.2, 0.35, GOLD_D))
    o.append(shards(p, s, 0, 1.7, 3.1, 1.25, 5, 3))
    return "".join(o)


# ================================================================ 燃料舱
def solar_wing(p, s, sg):
    o = []
    o.append(rect(p, sg * 2.0, 4.4, sg * 2.6, 5.9, C["graphite"], 'rx="3"'))
    o.append(rect(p, sg * 2.18, 4.7, sg * 2.42, 5.6, "#4FD8FF", 'opacity="0.85"'))
    j = p(sg * 2.9, 5.15)
    o.append(f'<circle cx="{j[0]:.1f}" cy="{j[1]:.1f}" r="{0.36*s:.1f}" fill="#9AA3B5" stroke="{GOLD}" stroke-width="2"/>')
    for y in (4.95, 5.35):
        o.append(rect(p, sg * 3.2, y - 0.07, sg * 4.25, y + 0.07, "#C9D1E0"))
    for k in range(3):
        a, b = p(sg * (3.2 + k * 0.35), 4.95), p(sg * (3.2 + (k + 1) * 0.35), 5.35)
        o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="#8E96A8" stroke-width="2"/>')
    o.append(rect(p, sg * 4.25, 4.85, sg * 4.45, 5.45, C["graphite2"]))
    for seg in range(2):
        x0 = 4.5 + seg * 1.95
        o.append(rect(p, sg * x0, 3.85, sg * (x0 + 1.85), 6.45, "#C9D1E0"))
        for i in range(3):
            for j2 in range(2):
                cx0 = x0 + 0.08 + i * 0.57
                y0 = 3.95 + j2 * 1.22
                o.append(rect(p, sg * cx0, y0, sg * (cx0 + 0.52), y0 + 1.15, "url(#cellBlue)"))
        o.append(rect(p, sg * x0, 6.35, sg * (x0 + 1.85), 6.47, "#7FF3FF", 'filter="url(#glowS)"'))
    o.append(rect(p, sg * 8.4, 4.2, sg * 8.62, 6.1, C["graphite"]))
    q = p(sg * 8.51, 6.3)
    o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.16*s:.1f}" fill="#7FF3FF" filter="url(#glowS)"/>')
    return "".join(o)


def tank_cryo(cx, by, s):
    p = L(cx, by, s)
    o = []
    for sg in (-1, 1):
        o.append(solar_wing(p, s, sg))
    for y in (2.0, 6.0):
        o.append(ring_back(p(0, y), 2.6 * s, 0.45 * s, EPIC_L, 0.1 * s))
    o.append(rect(p, -2, 0.35, 2, 7.65, "url(#whiteBody)"))
    for y in (1.2, 6.4):
        o.append(rect(p, -2, y, 2, y + 0.55, "#D7ECFF", 'stroke="#A9D6FF" stroke-width="1"'))
        rng = random.Random(int(y * 10))
        for _ in range(9):
            q = p(rng.uniform(-1.85, 1.85), y + rng.uniform(0.08, 0.47))
            o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{rng.uniform(1.2,2.6):.1f}" fill="#FFFFFF" opacity="0.9"/>')
    o.append(rect(p, -0.62, 2.15, 0.62, 5.85, "#1B1250", f'rx="{0.55*s:.1f}" stroke="{C["graphite3"]}" stroke-width="{0.12*s:.1f}"'))
    o.append(rect(p, -0.52, 2.25, 0.52, 4.9, "url(#epicLiquid)", f'rx="{0.45*s:.1f}"'))
    for x, y, r in ((-0.2, 2.8, 0.09), (0.18, 3.4, 0.07), (-0.1, 4.1, 0.06), (0.22, 4.5, 0.05)):
        q = p(x, y)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{r*s:.1f}" fill="#FFE0FF" opacity="0.8"/>')
    o.append(rect(p, 0.25, 4.0, 0.38, 5.6, "#FFFFFF", 'opacity="0.35"'))
    for y in (0, 7.65):
        o.append(rect(p, -2.2, y, 2.2, y + 0.35, C["graphite"]))
    for y in (2.0, 6.0):
        o.append(ring_front(p(0, y), 2.6 * s, 0.45 * s, EPIC_L, 0.1 * s))
    for x, y, r, op in ((-1.6, -0.3, 0.55, 0.5), (1.4, -0.45, 0.65, 0.45), (-0.4, -0.7, 0.5, 0.35), (2.2, 0.1, 0.4, 0.4)):
        q = p(x, y)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{r*s:.1f}" fill="#EAF6FF" opacity="{op}" filter="url(#blur8)"/>')
    for x in (-1.3, -0.5, 0.7, 1.5):
        o.append(poly([p(x - 0.1, 1.2), p(x + 0.1, 1.2), p(x, 0.85)], "#D7ECFF"))
    return "".join(o)


def tank_anti(cx, by, s):
    p = L(cx, by, s)
    o = []
    g = p(0, 4)
    o.append(f'<circle cx="{g[0]:.1f}" cy="{g[1]:.1f}" r="{3.2*s:.1f}" fill="#FF9A2E" opacity="0.15" filter="url(#blur30)"/>')
    o.append(ring_back(p(0, 5.6), 2.25 * s, 0.38 * s, GOLD, 0.16 * s, 0.7))
    o.append(ring_back(p(0, 2.4), 2.25 * s, 0.38 * s, GOLD, 0.16 * s, 0.7))
    o.append(rect(p, -2, 0.35, 2, 7.65, "url(#whiteBody)"))
    for x in (-1.55, 1.55):
        o.append(rect(p, x - 0.11, 0.35, x + 0.11, 2.3, "url(#goldBody)"))
        o.append(rect(p, x - 0.11, 5.7, x + 0.11, 7.65, "url(#goldBody)"))
    o.append(rect(p, -2, 0.95, 2, 1.25, "url(#rainbowH)"))
    o.append(rect(p, -2, 6.75, 2, 7.05, "url(#rainbowH)"))
    # 约束舱
    o.append(rect(p, -2.02, 2.4, 2.02, 5.6, "#120E33"))
    c = p(0, 4.0)
    o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{1.25*s:.1f}" fill="none" stroke="url(#rainbowH)" stroke-width="{0.12*s:.1f}" opacity="0.75" filter="url(#glowS)"/>')
    o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{0.95*s:.1f}" fill="url(#antiOrb)"/>')
    for (x0, y0), (x1, y1), col in (((-1.3, 5.45), (-0.55, 4.6), "#9FF3FF"), ((1.2, 5.45), (0.6, 4.7), "#FF8AD8"),
                                     ((-1.1, 2.55), (-0.5, 3.35), "#FF8AD8"), ((1.35, 2.55), (0.62, 3.3), "#9FF3FF")):
        a, b = p(x0, y0), p(x1, y1)
        mx, my = (a[0] + b[0]) / 2 + 0.25 * s, (a[1] + b[1]) / 2 - 0.1 * s
        o.append(f'<path d="M{a[0]:.1f},{a[1]:.1f} L{mx:.1f},{my:.1f} L{mx-0.3*s:.1f},{my+0.2*s:.1f} L{b[0]:.1f},{b[1]:.1f}" fill="none" stroke="{col}" stroke-width="2.2" filter="url(#glowS)"/>')
    o.append(rect(p, 1.2, 2.6, 1.4, 5.4, "#FFFFFF", 'opacity="0.14"'))
    for y in (0, 7.65):
        o.append(rect(p, -2.2, y, 2.2, y + 0.35, "url(#goldBody)", f'stroke="{GOLD_D}" stroke-width="1"'))
    for y in (2.4, 5.6):
        o.append(ring_front(p(0, y), 2.25 * s, 0.38 * s, GOLD, 0.18 * s))
    o.append(shards(p, s, 0, 4.2, 3.15, 1.0, 6, 7, 0.28))
    return "".join(o)


# ================================================================ 发动机（by = 发动机底面）
def engine_ion(cx, by, s):
    p = L(cx, by, s)
    o = []
    o.append(poly([p(-2.0, 0.25), p(2.0, 0.25), p(2.1, -5.2), p(-2.1, -5.2)], "url(#ionBeam)"))
    o.append(poly([p(-0.8, 0.25), p(0.8, 0.25), p(0.75, -4.6), p(-0.75, -4.6)], "url(#ionCore)"))
    rng = random.Random(5)
    for _ in range(18):
        q = p(rng.uniform(-1.8, 1.8), rng.uniform(-4.5, 0))
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{rng.uniform(1.5,3.2):.1f}" fill="#FFE0FF" opacity="{rng.uniform(0.4,0.9):.2f}"/>')
    o.append(poly([p(-1.6, 1.6), p(1.6, 1.6), p(2.2, 0.25), p(-2.2, 0.25)], "url(#darkBell)"))
    e = p(0, 0.25)
    gid = nid("grid")
    o.append(f'<clipPath id="{gid}"><ellipse cx="{e[0]:.1f}" cy="{e[1]:.1f}" rx="{2.2*s:.1f}" ry="{0.45*s:.1f}"/></clipPath>')
    o.append(f'<ellipse cx="{e[0]:.1f}" cy="{e[1]:.1f}" rx="{2.2*s:.1f}" ry="{0.45*s:.1f}" fill="#2A1550" stroke="{EPIC_L}" stroke-width="2"/>')
    cells = []
    for i in range(-7, 8):
        for j in range(-2, 3):
            x, y = e[0] + i * 0.3 * s + (j % 2) * 0.15 * s, e[1] + j * 0.17 * s
            cells.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{0.07*s:.1f}" fill="#F0B8FF"/>')
    o.append(f'<g clip-path="url(#{gid})" filter="url(#glowS)">' + "".join(cells) + "</g>")
    o.append(rect(p, -2, 1.6, 2, 3.05, "url(#whiteBody)"))
    for y in (2.05, 2.65):
        o.append(rect(p, -2.05, y, 2.05, y + 0.22, EPIC, 'filter="url(#glowS)"'))
    for x in (-1.2, -0.4, 0.4, 1.2):
        o.append(rect(p, x - 0.12, 1.75, x + 0.12, 1.95, C["graphite2"]))
    o.append(rect(p, -2.2, 3.05, 2.2, 3.4, C["graphite"]))
    return "".join(o)


def engine_warp(cx, by, s):
    p = L(cx, by, s)
    o = []
    for y, rx, op in ((-3.4, 4.0, 0.22), (-1.4, 3.55, 0.4)):
        q = p(0, y)
        o.append(f'<ellipse cx="{q[0]:.1f}" cy="{q[1]:.1f}" rx="{rx*s:.1f}" ry="{0.8*s:.1f}" fill="none" stroke="{GOLD}" stroke-width="{0.1*s:.1f}" opacity="{op}"/>')
    o.append(ring_back(p(0, 0.9), 3.1 * s, 0.7 * s, GOLD, 0.22 * s, 0.6))
    flame = [p(-2.0, 0.2), p(-2.15, -1.6), p(-1.2, -4.2), p(0, -6.0), p(1.2, -4.2), p(2.15, -1.6), p(2.0, 0.2)]
    d = f"M{flame[0][0]:.1f},{flame[0][1]:.1f} C{flame[1][0]:.1f},{flame[1][1]:.1f} {flame[2][0]:.1f},{flame[2][1]:.1f} {flame[3][0]:.1f},{flame[3][1]:.1f} C{flame[4][0]:.1f},{flame[4][1]:.1f} {flame[5][0]:.1f},{flame[5][1]:.1f} {flame[6][0]:.1f},{flame[6][1]:.1f} Z"
    o.append(f'<path d="{d}" fill="#FFB347" opacity="0.35" filter="url(#blur8)" transform="translate(0 4)"/>')
    o.append(f'<path d="{d}" fill="url(#warpFlame)" stroke="url(#rainbowV)" stroke-width="{0.1*s:.1f}" stroke-opacity="0.8"/>')
    inner = [p(-1.0, 0.2), p(-1.1, -1.4), p(-0.5, -3.2), p(0, -4.3), p(0.5, -3.2), p(1.1, -1.4), p(1.0, 0.2)]
    d2 = f"M{inner[0][0]:.1f},{inner[0][1]:.1f} C{inner[1][0]:.1f},{inner[1][1]:.1f} {inner[2][0]:.1f},{inner[2][1]:.1f} {inner[3][0]:.1f},{inner[3][1]:.1f} C{inner[4][0]:.1f},{inner[4][1]:.1f} {inner[5][0]:.1f},{inner[5][1]:.1f} {inner[6][0]:.1f},{inner[6][1]:.1f} Z"
    o.append(f'<path d="{d2}" fill="#FFF4C2" opacity="0.95"/>')
    o.append(poly([p(-1.5, 1.6), p(1.5, 1.6), p(2.3, 0.2), p(-2.3, 0.2)], "#3A2A12", f'stroke="{GOLD}" stroke-width="2"'))
    for x in (-1.1, 0, 1.1):
        o.append(poly([p(x * 1.0 - 0.06, 1.55), p(x * 1.45 - 0.06, 0.25), p(x * 1.45 + 0.06, 0.25), p(x * 1.0 + 0.06, 1.55)], GOLD_D))
    o.append(rect(p, -2, 1.6, 2, 3.05, "url(#whiteBody)"))
    o.append(rect(p, -2, 2.25, 2, 2.47, "url(#rainbowH)"))
    o.append(rect(p, -2.05, 1.6, 2.05, 1.8, "url(#goldBody)"))
    o.append(rect(p, -2.2, 3.05, 2.2, 3.4, "url(#goldBody)", f'stroke="{GOLD_D}" stroke-width="1"'))
    o.append(ring_front(p(0, 0.9), 3.1 * s, 0.7 * s, GOLD, 0.22 * s))
    o.append(ring_front(p(0, 0.9), 2.85 * s, 0.6 * s, "url(#rainbowH)", 0.07 * s, False))
    o.append(shards(p, s, 0, 2.0, 3.4, 1.2, 4, 11, 0.28))
    return "".join(o)


# ================================================================ 尾翼（by = 燃料舱底面，挂载区 0–3）
def fins_blade(cx, by, s, ghost=True):
    p = L(cx, by, s)
    o = []
    if ghost:
        o.append(rect(p, -2, 0, 2, 4.2, "#262062", 'stroke="#6E66B8" stroke-width="2" stroke-dasharray="7 6"'))
        q = p(0, 3.7)
        o.append(text(q[0], q[1], "燃料舱", 14, "#8C86BE", 700, "middle"))
    o.append(ring_back(p(0, 1.0), 2.55 * s, 0.42 * s, EPIC_L, 0.09 * s))
    for sg in (-1, 1):
        blade = [p(sg * 2.0, 3.4), p(sg * 2.7, 2.3), p(sg * 3.7, 0.5), p(sg * 4.75, -1.35), p(sg * 3.35, -0.45), p(sg * 2.0, 0.2)]
        o.append(poly(blade, "url(#bladeDark)", f'stroke="{C["graphite"]}" stroke-width="1.5"'))
        edge = [p(sg * 2.0, 3.4), p(sg * 2.7, 2.3), p(sg * 3.7, 0.5), p(sg * 4.75, -1.35)]
        o.append(f'<path d="M{pts(edge)}" fill="none" stroke="{EPIC_L}" stroke-width="{0.14*s:.1f}" stroke-linecap="round" filter="url(#glowS)"/>')
        sl = [p(sg * 2.35, 1.6), p(sg * 3.3, 0.2)]
        o.append(f'<path d="M{pts(sl)}" stroke="{EPIC}" stroke-width="{0.06*s:.1f}" stroke-linecap="round"/>')
    o.append(rect(p, -0.13, -1.1, 0.13, 2.2, C["graphite"], f'stroke="{EPIC_L}" stroke-width="1.5"'))
    o.append(ring_front(p(0, 1.0), 2.55 * s, 0.42 * s, EPIC_L, 0.09 * s))
    return "".join(o)


def fins_star(cx, by, s, ghost=True):
    p = L(cx, by, s)
    o = []
    if ghost:
        o.append(rect(p, -2, 0, 2, 4.2, "#262062", 'stroke="#6E66B8" stroke-width="2" stroke-dasharray="7 6"'))
        q = p(0, 3.7)
        o.append(text(q[0], q[1], "燃料舱", 14, "#8C86BE", 700, "middle"))
    for sg in (-1, 1):
        for (ry0, ry1, tx, ty) in ((3.3, 2.5, 5.0, 1.45), (2.3, 1.5, 4.55, -0.3), (1.3, 0.4, 3.55, -1.45)):
            a, b, t = p(sg * 2.0, ry0), p(sg * 2.0, ry1), p(sg * tx, ty)
            c1 = p(sg * (2.0 + (tx - 2.0) * 0.55), ry0 + 0.15)
            c2 = p(sg * (2.0 + (tx - 2.0) * 0.4), ry1 - 0.55)
            d = f"M{a[0]:.1f},{a[1]:.1f} Q{c1[0]:.1f},{c1[1]:.1f} {t[0]:.1f},{t[1]:.1f} Q{c2[0]:.1f},{c2[1]:.1f} {b[0]:.1f},{b[1]:.1f} Z"
            o.append(f'<path d="{d}" fill="url(#featherG)" stroke="url(#rainbowH)" stroke-width="{0.07*s:.1f}"/>')
            o.append(star4(t[0], t[1], 0.32 * s, "#FFFFFF", 1.0))
            o.append(f'<circle cx="{t[0]:.1f}" cy="{t[1]:.1f}" r="{0.35*s:.1f}" fill="#FFF4C2" opacity="0.4" filter="url(#blur8)"/>')
        o.append(rect(p, sg * 2.0 - (0.22 if sg > 0 else 0), 0.3, sg * 2.0 + (0.22 if sg < 0 else 0), 3.45, "url(#goldBody)"))
    o.append(shards(p, s, 0, 1.0, 4.2, 0.9, 4, 17, 0.24))
    return "".join(o)


# ================================================================ 卡片
PARTS = [
    # (档, 部位, 名称, 价格, 属性, 画法, 缩放, 基线偏移, notes)
    (4, "鼻锥", "流星鼻锥", "4,000", "质量 0.8 · 阻力 0.5 · 金币 ×1.8", nose_meteor, 60, 46,
     ["细长尖锥 + 紫色斜纹，两侧彗星小翼", "尖端紫晶「流星核」，底部一道斜紫能量环", "特效：尖端拖出紫色彗尾光点"]),
    (4, "燃料舱", "冷凝燃料舱", "5,000", "质量 3.0 · 燃料 15", tank_cryo, 21.5, 92,
     ["白色舱体 + 两道霜白冷凝带 + 竖窗紫色燃料", "两侧太阳能翼板（第三档预留的那套）", "特效：底部冷雾 + 两道紫色能量环慢转"]),
    (4, "发动机", "离子发动机", "5,600", "质量 1.9 · 推力 36 · 效率 ×1.65", engine_ion, 37, -1,
     ["白色机匣 + 两道紫色线圈，宽口扁喷管", "喷口是蜂窝栅格，喷出直筒紫色离子束", "尾焰 E05CFF / FFE0FF，束里有离子光点"]),
    (4, "尾翼", "鳍刃尾翼", "3,200", "质量 0.5 · 稳定 3.0 · PERFECT ±0.36 s", fins_blade, 39, 98,
     ["深石墨刀刃形尾翼 + 中间一片腹鳍", "前缘是紫色发光刃口，根部一道能量环", "特效：刃口流光，PERFECT 时闪一下"]),
    (5, "鼻锥", "王冠鼻锥", "15,000", "质量 1.4 · 阻力 0.35 · 金币 ×3.2", nose_crown, 54, 86,
     ["金色圆顶 + 王冠尖齿 + 红蓝绿三颗宝石", "顶上彩虹宝石，冠沿下一道彩虹光带", "特效：5 片金色碎片绕冠旋转"]),
    (5, "燃料舱", "反物质燃料舱", "18,000", "质量 3.6 · 燃料 22", tank_anti, 37, 34,
     ["白金舱体 + 金色竖肋，中段透明约束舱", "彩虹反物质球悬在上下两道金色磁环之间", "特效：磁环和球之间跳电弧，6 片碎片环绕"]),
    (5, "发动机", "曲率发动机", "21,000", "质量 2.1 · 推力 52 · 速度 ×2.0", engine_warp, 33, -1,
     ["白金机匣 + 彩虹光带 + 金色喷管", "喷口套一道金色曲率环，下方两圈空间涟漪", "尾焰 FFB347 / FFF4C2 + 彩虹边"]),
    (5, "尾翼", "星翼尾翼", "10,500", "质量 0.55 · 稳定 4.0 · PERFECT ±0.40 s", fins_star, 37, 92,
     ["每侧三片白金羽翼，边缘彩虹渐变", "翼尖各一颗星芒，根部金色包边", "特效：翼尖星光 + 4 片碎片随翼摆动"]),
]


def card(x, y, w, h, tier, slot, name, price, stats, fn, sc, off, notes):
    epic = tier == 4
    col = EPIC if epic else C["legend"]
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="{col}" stroke-opacity="0.75" stroke-width="2.5"/>']
    lab = "EPIC · 史诗" if epic else "LEGENDARY · 传说"
    out.append(pill(x + 18, y + 16, 150 if epic else 196, 30, col if epic else "url(#rainbowH)", None, 0, 1))
    out.append(text(x + 18 + (75 if epic else 98), y + 37, lab, 15, "#FFFFFF" if epic else "#2A1406", 900, "middle"))
    out.append(text(x + w - 18, y + 38, slot, 17, C["sub"], 800, "end"))
    out.append(text(x + 18, y + 84, name, 30, "#FFFFFF", 900))
    out.append(f'<circle cx="{x+w-112:.1f}" cy="{y+75}" r="10" fill="#FFC53D" stroke="#A26A00" stroke-width="2"/>')
    out.append(text(x + w - 18, y + 84, price, 24, "#FFD84A", 900, "end"))
    out.append(text(x + 18, y + 112, stats, 15, C["sub"], 700))
    ay0, ay1 = y + 126, y + 486
    cid = nid("cardclip")
    out.append(f'<clipPath id="{cid}"><rect x="{x+10}" y="{ay0}" width="{w-20}" height="{ay1-ay0}" rx="14"/></clipPath>')
    out.append(f'<g clip-path="url(#{cid})"><rect x="{x+10}" y="{ay0}" width="{w-20}" height="{ay1-ay0}" rx="14" fill="{"#1E1450" if epic else "#24163A"}"/>')
    out.append(f'<circle cx="{x+w/2:.1f}" cy="{(ay0+ay1)/2:.1f}" r="150" fill="{col}" opacity="0.12" filter="url(#blur30)"/>')
    by = (ay0 + 3.55 * sc + 18) if off < 0 else (ay1 - off)
    out.append(fn(x + w / 2, by, sc))
    out.append("</g>")
    ty = y + 520
    for n in notes:
        out.append(f'<circle cx="{x+26}" cy="{ty-6}" r="4" fill="{col}"/>')
        out.append(text(x + 38, ty, n, 16, "#DCD8FF", 600))
        ty += 30
    return "".join(out)


# ================================================================ 版本参数（B 版脚本覆盖这些）
VERSION = "A 版"
VERSION_SUB = "能量科技：紫色能量环 / 金色碎片"
THEME = ("紫色能量环 + 发光边", "金橙 + 彩虹光带 + 悬浮碎片")
OUT_NAME = "A-D4_第4-5档部件_A版.png"
ROCKET_LABELS = (("全史诗", "流星 · 冷凝 · 离子 · 鳍刃"), ("全传说", "王冠 · 反物质 · 曲率 · 星翼"))
RULES = [(EPIC_L, "史诗 · 第 4 档", ["紫色能量环（每件 1–2 道，慢转）+ 紫色发光边", "冷凝燃料舱挂太阳能翼板（单侧约 6.2）"]),
         ("#FFD27A", "传说 · 第 5 档", ["金橙主色 + 彩虹光带", "4–6 片悬浮碎片绕件旋转（SpinFX）"]),
         ("#9FF3FF", "尾焰", ["史诗 E05CFF / FFE0FF；传说 FFB347 / FFF4C2 + 彩虹边", "RocketKit.FLAME 第 4–5 档已按此占位"]),
         ("#7CF29A", "尺寸与预算", ["高度沿用第 3 档，组装舱和演出不用改", "每件发光件 ≤ 6、粒子发射器 ≤ 2", "部件台上悬浮展示时翼板折起"])]
EXTRA_DEFS = ""


# ================================================================ 整箭
def rocket(cx, gy, s, tier):
    if tier == 4:
        return (engine_ion(cx, gy, s) + fins_blade(cx, gy - 3.4 * s, s, False) + tank_cryo(cx, gy - 3.4 * s, s) + nose_meteor(cx, gy - 11.4 * s, s))
    return (engine_warp(cx, gy, s) + fins_star(cx, gy - 3.4 * s, s, False) + tank_anti(cx, gy - 3.4 * s, s) + nose_crown(cx, gy - 11.4 * s, s))


def side_panel(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 42, "整箭对比 · 真实比例", 26, "#FFFFFF", 800))
    out.append(text(x + 22, y + 70, "高度沿用第 3 档：鼻锥 3.4 + 燃料舱 8 + 发动机 3.4", 16, C["sub"], 600))
    s = 17
    gy = y + 432
    g = f'<rect x="{x+12}" y="{y+86}" width="{w-24}" height="{530}" rx="14" fill="#100D2E"/>'
    out.append(g)
    out.append(rocket(x + 182, gy, s, 4))
    out.append(rocket(x + 462, gy, s, 5))
    # 角色 5 studs
    cx0, cy0 = x + w - 52, gy - 3.4 * s + 3.4 * s
    k = s
    out.append(f'<rect x="{cx0-0.45*k:.1f}" y="{cy0-2.1*k:.1f}" width="{0.42*k:.1f}" height="{2.1*k:.1f}" fill="#2E3247"/>'
               f'<rect x="{cx0+0.03*k:.1f}" y="{cy0-2.1*k:.1f}" width="{0.42*k:.1f}" height="{2.1*k:.1f}" fill="#2E3247"/>'
               f'<rect x="{cx0-0.5*k:.1f}" y="{cy0-4.0*k:.1f}" width="{1.0*k:.1f}" height="{1.9*k:.1f}" fill="#3E63E0"/>'
               f'<rect x="{cx0-0.35*k:.1f}" y="{cy0-5.0*k:.1f}" width="{0.7*k:.1f}" height="{0.95*k:.1f}" rx="3" fill="#F1C99B"/>')
    out.append(text(cx0, cy0 + 20, "R15 5 格", 13, C["sub"], 700, "middle"))
    for cx, (t, sub), col in ((x + 182, ROCKET_LABELS[0], EPIC_L), (x + 462, ROCKET_LABELS[1], "#FFD27A")):
        out.append(text(cx, y + 576, t, 22, col, 900, "middle"))
        out.append(text(cx, y + 600, sub, 14, C["sub"], 700, "middle"))
    # 规则
    ry = y + 660
    out.append(text(x + 22, ry, "档次装饰规则（M1 按此实现）", 22, "#FFFFFF", 800))
    rules = RULES
    ty = ry + 38
    for col, head, lines in rules:
        out.append(f'<rect x="{x+22}" y="{ty-17}" width="6" height="{22 + 24*(len(lines)-1)}" rx="3" fill="{col}"/>')
        out.append(text(x + 38, ty, head, 17, col, 800))
        for i, l in enumerate(lines):
            out.append(text(x + 170, ty + i * 24, l, 15, "#DCD8FF", 600))
        ty += 24 * len(lines) + 16
    # 色板
    sx, sy = x + 22, y + h - 56
    for c, lab in ((EPIC, "A45CFF"), ("#E05CFF", "E05CFF"), (EPIC_L, "C78CFF"), (C["legend"], "FF9A2E"), (GOLD, "FFD050"), (GOLD_L, "FFF4C2")):
        out.append(f'<rect x="{sx}" y="{sy}" width="30" height="30" rx="8" fill="{c}" stroke="#FFFFFF" stroke-opacity="0.25"/>')
        out.append(text(sx + 36, sy + 20, lab, 13, "#8C86BE", 700))
        sx += 100
    return "".join(out)


def defs():
    return glow_filters() + """
<linearGradient id="whiteBody" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#B9C1D2"/><stop offset="0.35" stop-color="#FFFFFF"/><stop offset="0.7" stop-color="#E9ECF4"/><stop offset="1" stop-color="#A2AABD"/></linearGradient>
<linearGradient id="goldBody" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#B8761A"/><stop offset="0.35" stop-color="#FFE27A"/><stop offset="0.7" stop-color="#FFD050"/><stop offset="1" stop-color="#A8650F"/></linearGradient>
<linearGradient id="epicBody" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#C78CFF"/><stop offset="1" stop-color="#6A2FC8"/></linearGradient>
<linearGradient id="epicFade" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#E3C8FF" stop-opacity="1"/><stop offset="1" stop-color="#A45CFF" stop-opacity="0"/></linearGradient>
<linearGradient id="epicLiquid" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#E05CFF"/><stop offset="1" stop-color="#5A1FB0"/></linearGradient>
<linearGradient id="cellBlue" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#6E9BFF"/><stop offset="0.45" stop-color="#2B4FB8"/><stop offset="0.5" stop-color="#9DB8FF"/><stop offset="0.56" stop-color="#2B4FB8"/><stop offset="1" stop-color="#1B347F"/></linearGradient>
<linearGradient id="darkBell" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#1E2233"/><stop offset="0.4" stop-color="#4A5070"/><stop offset="1" stop-color="#1E2233"/></linearGradient>
<linearGradient id="ionBeam" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#E05CFF" stop-opacity="0.85"/><stop offset="1" stop-color="#E05CFF" stop-opacity="0"/></linearGradient>
<linearGradient id="ionCore" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFE0FF" stop-opacity="0.95"/><stop offset="1" stop-color="#FFE0FF" stop-opacity="0"/></linearGradient>
<linearGradient id="warpFlame" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFD27A"/><stop offset="0.6" stop-color="#FFB347"/><stop offset="1" stop-color="#FF7A1A" stop-opacity="0.4"/></linearGradient>
<linearGradient id="bladeDark" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#8A92B0"/><stop offset="0.5" stop-color="#4A5070"/><stop offset="1" stop-color="#2E3247"/></linearGradient>
<linearGradient id="featherG" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.6" stop-color="#FFF1C9"/><stop offset="1" stop-color="#FFD050"/></linearGradient>
<radialGradient id="antiOrb" cx="0.45" cy="0.42" r="0.6"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.3" stop-color="#FFD6F5"/><stop offset="0.6" stop-color="#FF8AD8"/><stop offset="0.85" stop-color="#A46BFF"/><stop offset="1" stop-color="#4F8BFF" stop-opacity="0.2"/></radialGradient>
""" + EXTRA_DEFS


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>']
    body.append(text(32, 64, "A-D4 · 第 4–5 档部件", 42, "#FFFFFF", 900))
    body.append(pill(470, 30, 110, 44, "#FFFFFF", None, 0, 1))
    body.append(text(525, 61, VERSION, 24, "#17133C", 900, "middle"))
    body.append(text(598, 60, VERSION_SUB, 22, "#FFFFFF", 800))
    body.append(text(1712, 60, "M2 原画 · 对应 M1、F4 · 价格和属性取自经济数值表 v3", 17, C["sub"], 600, "end"))
    body.append(pill(32, 88, 180, 34, EPIC, None, 0, 1))
    body.append(text(122, 111, "第 4 档 · 史诗", 17, "#FFFFFF", 900, "middle"))
    body.append(text(226, 111, THEME[0], 17, "#DCD8FF", 700))
    body.append(pill(452, 88, 180, 34, "url(#rainbowH)", None, 0, 1))
    body.append(text(542, 111, "第 5 档 · 传说", 17, "#2A1406", 900, "middle"))
    body.append(text(646, 111, THEME[1], 17, "#DCD8FF", 700))
    body.append(text(1712, 111, "单件放大展示，真实比例见右侧整箭", 16, "#8C86BE", 700, "end"))
    cw, ch, gap = (1712 - 28 - 3 * 16) / 4, 660, 16
    for i, part in enumerate(PARTS):
        r, c = i // 4, i % 4
        body.append(card(28 + c * (cw + gap), 140 + r * (ch + gap), cw, ch, *part))
    body.append(side_panel(1732, 140, 640, 1336))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / OUT_NAME
    render(build(), W, H, str(out))
    print(out)
