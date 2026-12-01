"""A-D4 第 4–5 档部件 · B 版（和 A 版对比选择）。
史诗：紫晶切面 + 深色装甲，能量从晶体缝里透出；传说：白金流线 + 背后日冕光轮 + 星座连线，彩虹只在棱镜和光边。
版面、卡片、整箭对比沿用 a_d4_parts.py。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import a_d4_parts as A
from a_d4_parts import L, poly, rect, star4, ring_back, ring_front, nid, pts, EPIC, EPIC_L, GOLD, GOLD_L, GOLD_D
from common import *

ARMOR, ARMOR_L = "#2B2350", "#4A3C86"


def crystal(p, s, x, y, ln, w, rot, fill="url(#crystalG)"):
    a = math.radians(rot)
    loc = [(-w / 2, 0), (w / 2, 0), (w / 2, ln * 0.72), (0, ln), (-w / 2, ln * 0.72)]
    seq = [p(x + u * math.cos(a) - v * math.sin(a), y + u * math.sin(a) + v * math.cos(a)) for u, v in loc]
    mid = [p(x, y), p(x - ln * math.sin(a), y + ln * math.cos(a))]
    return (poly(seq, fill, 'stroke="#F0DCFF" stroke-width="1.5"')
            + f'<line x1="{mid[0][0]:.1f}" y1="{mid[0][1]:.1f}" x2="{mid[1][0]:.1f}" y2="{mid[1][1]:.1f}" stroke="#FFFFFF" stroke-width="1.2" opacity="0.6"/>')


def seam(p, a, b, w=2.5):
    pa, pb = p(*a), p(*b)
    return f'<line x1="{pa[0]:.1f}" y1="{pa[1]:.1f}" x2="{pb[0]:.1f}" y2="{pb[1]:.1f}" stroke="{EPIC_L}" stroke-width="{w}" stroke-linecap="round" filter="url(#glowS)"/>'


def corona(p, s, cx, cy, r0, r1, n=20, col=GOLD, op=0.8, disk=True):
    c = p(cx, cy)
    o = []
    if disk:
        o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r1*s*1.05:.1f}" fill="url(#sunDisk)"/>')
    o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r0*s:.1f}" fill="none" stroke="{col}" stroke-width="{max(2,0.06*s):.1f}" opacity="{op}"/>')
    for i in range(n):
        t = 2 * math.pi * i / n
        rr = r1 if i % 2 == 0 else (r0 + r1) / 2
        a = (c[0] + math.cos(t) * r0 * s * 1.04, c[1] + math.sin(t) * r0 * s * 1.04)
        b = (c[0] + math.cos(t) * rr * s, c[1] + math.sin(t) * rr * s)
        o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{col}" stroke-width="{max(1.5,0.05*s):.1f}" stroke-linecap="round" opacity="{op}"/>')
    return "".join(o)


def constellation(p, s, nodes, edges, col="#FFFFFF", op=0.85):
    o = []
    for i, j in edges:
        a, b = p(*nodes[i]), p(*nodes[j])
        o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{col}" stroke-width="1.3" opacity="{op*0.6:.2f}"/>')
    for k, n in enumerate(nodes):
        q = p(*n)
        o.append(star4(q[0], q[1], (0.16 if k % 2 else 0.1) * s, col, op))
    return "".join(o)


# ================================================================ 史诗 · 紫晶装甲
def nose_facet(cx, by, s):
    p = L(cx, by, s)
    o = []
    g = p(0, 2.2)
    o.append(f'<circle cx="{g[0]:.1f}" cy="{g[1]:.1f}" r="{2.2*s:.1f}" fill="{EPIC}" opacity="0.16" filter="url(#blur30)"/>')
    B = [(-2, 0.35), (-1, 0.35), (0, 0.35), (1, 0.35), (2, 0.35)]
    M = [(-1.65, 1.7), (0, 2.0), (1.65, 1.7)]
    T = (0, 3.25)
    tris = [(B[0], B[1], M[0], "#E9E4F7"), (B[1], M[1], M[0], "#C9BEEA"), (B[1], B[2], M[1], "#F6F3FC"), (B[2], B[3], M[1], "#DDD5F2"),
            (B[3], M[2], M[1], "#B7A8E3"), (B[3], B[4], M[2], "#CFC5EE"), (M[0], M[1], T, "#C78CFF"), (M[1], M[2], T, "#7A3BE0")]
    for a, b, c, col in tris:
        o.append(poly([p(*a), p(*b), p(*c)], col, 'stroke="#9C8CD8" stroke-width="1"'))
    for a, b in ((M[0], M[1]), (M[1], M[2]), (M[1], T), (B[2], M[1])):
        o.append(seam(p, a, b, 2.2))
    q = p(0, 1.15)
    o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.34*s:.1f}" fill="#7FD8FF" stroke="{ARMOR}" stroke-width="{0.09*s:.1f}"/>')
    o.append(crystal(p, s, -0.32, 2.95, 0.95, 0.38, 28))
    o.append(crystal(p, s, 0.34, 2.95, 0.85, 0.36, -30))
    o.append(crystal(p, s, 0, 3.0, 1.45, 0.5, 0))
    o.append(rect(p, -2.25, 0, 2.25, 0.38, ARMOR, f'stroke="{ARMOR_L}" stroke-width="1.5"'))
    o.append(rect(p, -2.25, 0.15, 2.25, 0.22, EPIC_L, 'filter="url(#glowS)"'))
    rng = random.Random(9)
    for sg in (-1, 1):
        for k in range(5):
            q = p(sg * (0.9 + k * 0.45 + rng.uniform(-0.1, 0.1)), 3.9 - k * 0.55)
            o.append(A.diamond(q[0], q[1], s * (0.16 - k * 0.02), "#E3C8FF", rng.uniform(-30, 30), None, 0.9 - k * 0.15))
    return "".join(o)


def fan_array(p, s, sg):
    o = []
    hub = (sg * 3.3, 5.2)
    o.append(rect(p, sg * 2.0, 4.85, sg * 3.3, 5.55, ARMOR, f'stroke="{ARMOR_L}" stroke-width="1.5"'))
    for k in range(5):
        a0 = math.radians(-78 + k * 32)
        a1 = a0 + math.radians(28)
        r0, r1 = 0.55, 3.0
        seq = [p(hub[0] + sg * r0 * math.cos(a0), hub[1] + r0 * math.sin(a0)), p(hub[0] + sg * r1 * math.cos(a0), hub[1] + r1 * math.sin(a0)),
               p(hub[0] + sg * r1 * math.cos((a0 + a1) / 2), hub[1] + r1 * math.sin((a0 + a1) / 2)),
               p(hub[0] + sg * r1 * math.cos(a1), hub[1] + r1 * math.sin(a1)), p(hub[0] + sg * r0 * math.cos(a1), hub[1] + r0 * math.sin(a1))]
        o.append(poly(seq, "url(#cellBlue)", 'stroke="#C9D1E0" stroke-width="2"'))
        m0 = p(hub[0] + sg * 1.6 * math.cos(a0), hub[1] + 1.6 * math.sin(a0))
        m1 = p(hub[0] + sg * 1.6 * math.cos(a1), hub[1] + 1.6 * math.sin(a1))
        o.append(f'<line x1="{m0[0]:.1f}" y1="{m0[1]:.1f}" x2="{m1[0]:.1f}" y2="{m1[1]:.1f}" stroke="#C9D1E0" stroke-width="1.2"/>')
        tip = p(hub[0] + sg * 3.0 * math.cos((a0 + a1) / 2), hub[1] + 3.0 * math.sin((a0 + a1) / 2))
        o.append(f'<circle cx="{tip[0]:.1f}" cy="{tip[1]:.1f}" r="{0.09*s:.1f}" fill="#7FF3FF" filter="url(#glowS)"/>')
    h = p(*hub)
    o.append(f'<circle cx="{h[0]:.1f}" cy="{h[1]:.1f}" r="{0.55*s:.1f}" fill="{ARMOR}" stroke="{EPIC_L}" stroke-width="2.5"/>')
    o.append(f'<circle cx="{h[0]:.1f}" cy="{h[1]:.1f}" r="{0.2*s:.1f}" fill="{EPIC_L}" filter="url(#glowS)"/>')
    return "".join(o)


def tank_crystal(cx, by, s):
    p = L(cx, by, s)
    o = []
    for sg in (-1, 1):
        o.append(fan_array(p, s, sg))
    o.append(rect(p, -2, 0.35, 2, 7.65, "url(#armorBody)"))
    for y in (2.15, 5.85):
        o.append(seam(p, (-2, y), (2, y), 2.4))
    for x in (-1.25, 1.25):
        o.append(f'<line x1="{p(x,0.5)[0]:.1f}" y1="{p(x,0.5)[1]:.1f}" x2="{p(x,7.5)[0]:.1f}" y2="{p(x,7.5)[1]:.1f}" stroke="#1A1535" stroke-width="2"/>')
    for k in range(2):  # 冷凝盘管（上下各两圈）
        for y0 in (0.6 + k * 0.75, 5.95 + k * 0.75):
            a, b = p(-2, y0), p(2, y0 + 0.55)
            o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="#7FF3FF" stroke-width="{0.16*s:.1f}" stroke-linecap="round" filter="url(#glowS)"/>')
    hexr = 1.55
    hx = [p(hexr * math.cos(math.pi / 3 * i), 4.0 + hexr * math.sin(math.pi / 3 * i)) for i in range(6)]
    o.append(poly(hx, "#140F30", 'stroke="#C9D1E0" stroke-width="3"'))
    o.append(crystal(p, s, 0, 2.75, 2.4, 0.85, 0))
    o.append(crystal(p, s, -0.5, 2.9, 1.6, 0.6, 22))
    o.append(crystal(p, s, 0.55, 2.9, 1.7, 0.6, -20))
    c = p(0, 4.0)
    o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{1.2*s:.1f}" fill="{EPIC}" opacity="0.28" filter="url(#blur8)"/>')
    for y in (0, 7.65):
        o.append(rect(p, -2.2, y, 2.2, y + 0.35, ARMOR, f'stroke="{ARMOR_L}" stroke-width="1"'))
    for x, y, r, op in ((-1.5, -0.3, 0.5, 0.45), (1.3, -0.4, 0.6, 0.4)):
        q = p(x, y)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{r*s:.1f}" fill="#EAF6FF" opacity="{op}" filter="url(#blur8)"/>')
    return "".join(o)


def engine_tri(cx, by, s):
    p = L(cx, by, s)
    o = []
    o.append(poly([p(-1.3, 0.2), p(1.3, 0.2), p(0.55, -5.2), p(-0.55, -5.2)], "url(#ionBeam)"))
    o.append(poly([p(-0.55, 0.2), p(0.55, 0.2), p(0.2, -4.4), p(-0.2, -4.4)], "url(#ionCore)"))
    for y, rx, op in ((-1.4, 1.5, 0.8), (-2.8, 1.15, 0.55), (-4.1, 0.8, 0.35)):
        q = p(0, y)
        o.append(f'<ellipse cx="{q[0]:.1f}" cy="{q[1]:.1f}" rx="{rx*s:.1f}" ry="{0.28*s:.1f}" fill="none" stroke="{EPIC_L}" stroke-width="{0.09*s:.1f}" opacity="{op}" filter="url(#glowS)"/>')
    rings = ((1.65, 1.9, 0.32), (0.95, 2.35, 0.38), (0.25, 2.8, 0.44))
    for y, rx, ry in rings:
        o.append(ring_back(p(0, y), rx * s, ry * s, EPIC_L, 0.13 * s))
    o.append(poly([p(-1.0, 1.95), p(1.0, 1.95), p(1.4, 0.2), p(-1.4, 0.2)], "url(#darkBell)"))
    o.append(rect(p, -1.8, 1.95, 1.8, 3.05, "url(#armorBody)", f'stroke="{ARMOR_L}" stroke-width="2"'))
    o.append(seam(p, (-1.8, 2.5), (1.8, 2.5), 2.4))
    o.append(rect(p, -2.2, 3.05, 2.2, 3.4, ARMOR, f'stroke="{ARMOR_L}" stroke-width="1"'))
    for y, rx, ry in rings:
        o.append(ring_front(p(0, y), rx * s, ry * s, EPIC_L, 0.13 * s))
    return "".join(o)


def fins_sail(cx, by, s, ghost=True):
    p = L(cx, by, s)
    o = []
    if ghost:
        o.append(rect(p, -2, 0, 2, 4.2, "#262062", 'stroke="#6E66B8" stroke-width="2" stroke-dasharray="7 6"'))
        q = p(0, 3.7)
        o.append(text(q[0], q[1], "燃料舱", 14, "#8C86BE", 700, "middle"))
    for sg in (-1, 1):
        mem = [p(sg * 2.0, 3.3), p(sg * 4.9, -1.0), p(sg * 3.6, -1.45), p(sg * 2.0, 0.4)]
        o.append(poly(mem, "url(#membrane)", 'opacity="0.85"'))
        for k in (0.33, 0.66):
            a = p(sg * 2.0, 3.3 - k * 2.9)
            b = p(sg * (4.9 - k * 1.3), -1.0 - k * 0.45)
            o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="#F0DCFF" stroke-width="1.4" opacity="0.7"/>')
        for (x0, y0), (x1, y1) in (((2.0, 3.3), (4.9, -1.0)), ((2.0, 0.4), (3.6, -1.45))):
            a, b = p(sg * x0, y0), p(sg * x1, y1)
            o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{ARMOR}" stroke-width="{0.26*s:.1f}" stroke-linecap="round"/>')
            o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{EPIC_L}" stroke-width="{0.06*s:.1f}" stroke-linecap="round" filter="url(#glowS)"/>')
        o.append(crystal(p, s, sg * 4.9, -1.0, 0.75, 0.32, sg * 150))
    o.append(rect(p, -2.15, 0, 2.15, 0.7, ARMOR, f'stroke="{ARMOR_L}" stroke-width="1.5"'))
    o.append(rect(p, -2.15, 0.3, 2.15, 0.38, EPIC_L, 'filter="url(#glowS)"'))
    o.append(rect(p, -0.13, -1.2, 0.13, 2.2, ARMOR, f'stroke="{EPIC_L}" stroke-width="1.5"'))
    return "".join(o)


# ================================================================ 传说 · 日冕天体
def nose_corona(cx, by, s):
    p = L(cx, by, s)
    o = [corona(p, s, 0, 2.0, 2.05, 3.0, 24)]
    o.append(ring_back(p(0, 2.3), 1.55 * s, 0.34 * s, GOLD, 0.16 * s, 0.7))
    cid = nid("cor")
    cone = (f"M{p(-2,0.35)[0]:.1f},{p(-2,0.35)[1]:.1f} C{p(-1.95,1.5)[0]:.1f},{p(-1.95,1.5)[1]:.1f} {p(-0.7,3.0)[0]:.1f},{p(-0.7,3.0)[1]:.1f} {p(0,3.55)[0]:.1f},{p(0,3.55)[1]:.1f} "
            f"C{p(0.7,3.0)[0]:.1f},{p(0.7,3.0)[1]:.1f} {p(1.95,1.5)[0]:.1f},{p(1.95,1.5)[1]:.1f} {p(2,0.35)[0]:.1f},{p(2,0.35)[1]:.1f} Z")
    o.append(f'<clipPath id="{cid}"><path d="{cone}"/></clipPath><path d="{cone}" fill="url(#whiteBody)"/>')
    o.append(f'<g clip-path="url(#{cid})">' + rect(p, -2.2, 2.75, 2.2, 3.7, "url(#goldBody)") + rect(p, -2.2, 2.68, 2.2, 2.78, "url(#rainbowH)") + "</g>")
    o.append(constellation(p, s, [(-1.2, 0.9), (-0.6, 1.5), (0.2, 1.1), (0.9, 1.7), (1.3, 0.85)], [(0, 1), (1, 2), (2, 3), (3, 4)], GOLD_D, 0.9))
    o.append(rect(p, -2.2, 0, 2.2, 0.35, "url(#goldBody)", f'stroke="{GOLD_D}" stroke-width="1"'))
    o.append(rect(p, -2.2, 0.12, 2.2, 0.22, "url(#rainbowH)"))
    o.append(ring_front(p(0, 2.3), 1.55 * s, 0.34 * s, GOLD, 0.16 * s))
    for k, t in enumerate([math.pi * (0.15 + 0.175 * i) for i in range(5)]):  # 冠环前半上的小尖齿
        x0, y0 = p(0, 2.3)
        x, y = x0 + 1.55 * s * math.cos(t), y0 + 0.34 * s * math.sin(t)
        o.append(f'<path d="M{x-0.13*s:.1f},{y:.1f} L{x:.1f},{y-0.42*s:.1f} L{x+0.13*s:.1f},{y:.1f} Z" fill="{GOLD}" stroke="{GOLD_D}" stroke-width="1"/>')
        if k in (1, 3):
            o.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{0.1*s:.1f}" fill="{["#FF5E7A", "#4F8BFF"][k//2]}" stroke="#FFFFFF" stroke-width="1"/>')
    t = p(0, 3.6)
    o.append(star4(t[0], t[1], 0.55 * s, "#FFFFFF", 1.0))
    o.append(f'<circle cx="{t[0]:.1f}" cy="{t[1]:.1f}" r="{0.5*s:.1f}" fill="{GOLD_L}" opacity="0.5" filter="url(#blur8)"/>')
    return "".join(o)


def tank_gyro(cx, by, s):
    p = L(cx, by, s)
    o = [corona(p, s, 0, 4.0, 2.75, 3.45, 28, GOLD, 0.55)]
    for y0, y1 in ((0.35, 3.0), (5.0, 7.65)):
        o.append(rect(p, -2, y0, 2, y1, "url(#whiteBody)"))
    o.append(constellation(p, s, [(-1.3, 6.9), (-0.5, 6.3), (0.4, 6.75), (1.2, 6.0), (0.7, 5.4)], [(0, 1), (1, 2), (2, 3), (3, 4)], GOLD_D))
    o.append(constellation(p, s, [(-1.2, 1.0), (-0.3, 1.7), (0.6, 1.2), (1.3, 2.1)], [(0, 1), (1, 2), (2, 3)], GOLD_D))
    c = p(0, 4.0)
    o.append(rect(p, -0.32, 3.0, 0.32, 5.0, "url(#pillarG)"))
    o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{1.3*s:.1f}" fill="{GOLD_L}" opacity="0.35" filter="url(#blur8)"/>')
    for rot in (0, 60, -60):
        o.append(f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{1.55*s:.1f}" ry="{0.42*s:.1f}" fill="none" stroke="{GOLD}" stroke-width="{0.12*s:.1f}" transform="rotate({rot} {c[0]:.1f} {c[1]:.1f})"/>')
    o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{0.68*s:.1f}" fill="url(#sunOrb)"/>')
    o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{0.85*s:.1f}" fill="none" stroke="url(#rainbowH)" stroke-width="{0.07*s:.1f}" opacity="0.9"/>')
    for y in (2.85, 5.0):
        o.append(rect(p, -2.15, y - 0.0, 2.15, y + 0.15, "url(#goldBody)", f'stroke="{GOLD_D}" stroke-width="1"'))
    for y in (0, 7.65):
        o.append(rect(p, -2.2, y, 2.2, y + 0.35, "url(#goldBody)", f'stroke="{GOLD_D}" stroke-width="1"'))
    o.append(rect(p, -2, 2.7, 2, 2.82, "url(#rainbowH)"))
    o.append(rect(p, -2, 5.18, 2, 5.3, "url(#rainbowH)"))
    return "".join(o)


def engine_prism(cx, by, s):
    p = L(cx, by, s)
    o = [corona(p, s, 0, 1.5, 2.55, 3.3, 24, GOLD, 0.7)]
    n = len(RAINBOW)
    for i, col in enumerate(RAINBOW):  # 棱镜分光：彩虹细条向外散开
        u = (i - (n - 1) / 2) / ((n - 1) / 2)
        a, b = p(u * 0.5, -0.3), p(u * 2.3, -5.6)
        o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{col}" stroke-width="{0.26*s:.1f}" stroke-linecap="round" opacity="0.65"/>')
    flame = [p(-1.3, -0.2), p(-1.4, -1.6), p(-0.8, -3.6), p(0, -5.0), p(0.8, -3.6), p(1.4, -1.6), p(1.3, -0.2)]
    d = f"M{flame[0][0]:.1f},{flame[0][1]:.1f} C{flame[1][0]:.1f},{flame[1][1]:.1f} {flame[2][0]:.1f},{flame[2][1]:.1f} {flame[3][0]:.1f},{flame[3][1]:.1f} C{flame[4][0]:.1f},{flame[4][1]:.1f} {flame[5][0]:.1f},{flame[5][1]:.1f} {flame[6][0]:.1f},{flame[6][1]:.1f} Z"
    o.append(f'<path d="{d}" fill="url(#warpFlame)"/>')
    o.append(poly([p(-0.55, -0.2), p(0.55, -0.2), p(0.15, -3.0), p(-0.15, -3.0)], "#FFF4C2", 'opacity="0.95"'))
    o.append(poly([p(-0.75, 0.25), p(0.75, 0.25), p(0, -0.55)], "#EAF6FF", 'stroke="#FFFFFF" stroke-width="2" opacity="0.9"'))
    o.append(poly([p(-1.4, 1.6), p(1.4, 1.6), p(1.9, 0.25), p(-1.9, 0.25)], "url(#goldBody)", f'stroke="{GOLD_D}" stroke-width="1.5"'))
    for sg in (-1, 1):
        o.append(poly([p(sg * 1.55, 1.4), p(sg * 2.6, 0.5), p(sg * 2.5, 0.1), p(sg * 1.75, 0.6)], GOLD, f'stroke="{GOLD_D}" stroke-width="1.5"'))
    o.append(rect(p, -2, 1.6, 2, 3.05, "url(#whiteBody)"))
    o.append(constellation(p, s, [(-1.3, 2.0), (-0.5, 2.6), (0.4, 2.1), (1.3, 2.7)], [(0, 1), (1, 2), (2, 3)], GOLD_D))
    o.append(rect(p, -2.05, 1.6, 2.05, 1.8, "url(#goldBody)"))
    o.append(rect(p, -2.2, 3.05, 2.2, 3.4, "url(#goldBody)", f'stroke="{GOLD_D}" stroke-width="1"'))
    return "".join(o)


def fins_light(cx, by, s, ghost=True):
    p = L(cx, by, s)
    o = []
    if ghost:
        o.append(rect(p, -2, 0, 2, 4.2, "#262062", 'stroke="#6E66B8" stroke-width="2" stroke-dasharray="7 6"'))
        q = p(0, 3.7)
        o.append(text(q[0], q[1], "燃料舱", 14, "#8C86BE", 700, "middle"))
    for sg in (-1, 1):
        wing = [(2.0, 3.4), (3.6, 3.0), (5.1, 1.9), (5.3, 0.3), (4.3, -1.25), (3.1, -0.6), (2.0, 0.3)]
        o.append(poly([p(sg * x, y) for x, y in wing], "url(#hardLight)", f'stroke="{GOLD}" stroke-width="{0.09*s:.1f}" stroke-linejoin="round"'))
        inner = [(2.2, 3.1), (3.55, 2.75), (4.85, 1.8), (5.02, 0.35), (4.2, -0.95), (3.15, -0.35), (2.2, 0.5)]
        o.append(f'<path d="M{pts([p(sg*x, y) for x, y in inner])} Z" fill="none" stroke="url(#rainbowH)" stroke-width="{0.04*s:.1f}" opacity="0.8"/>')
        for tx, ty in ((5.1, 1.9), (5.3, 0.3), (4.3, -1.25)):
            a, b = p(sg * 2.05, 1.8), p(sg * tx, ty)
            o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{GOLD}" stroke-width="1.2" opacity="0.55"/>')
        o.append(constellation(p, s, [(sg * 2.7, 2.6), (sg * 3.6, 2.1), (sg * 4.3, 1.0), (sg * 4.0, -0.3), (sg * 3.2, 0.4)], [(0, 1), (1, 2), (2, 3), (3, 4), (4, 1)], "#FFFFFF"))
        for tx, ty in ((5.1, 1.9), (4.3, -1.25)):
            q = p(sg * tx, ty)
            o.append(star4(q[0], q[1], 0.3 * s, "#FFFFFF"))
            o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.3*s:.1f}" fill="{GOLD_L}" opacity="0.45" filter="url(#blur8)"/>')
        o.append(rect(p, sg * 2.0 - (0.24 if sg > 0 else 0), 0.25, sg * 2.0 + (0.24 if sg < 0 else 0), 3.5, "url(#goldBody)"))
    return "".join(o)


# ================================================================ 覆盖 A 版参数
A.PARTS = [
    (4, "鼻锥", "流星鼻锥", "4,000", "质量 0.8 · 阻力 0.5 · 金币 ×1.8", nose_facet, 62, 50,
     ["多面切割锥，上半两块紫晶面", "尖端三根晶簇，切缝透出紫光", "特效：晶尘沿两侧往后飘"]),
    (4, "燃料舱", "冷凝燃料舱", "5,000", "质量 3.0 · 燃料 15", tank_crystal, 22, 88,
     ["深紫装甲板 + 六边形晶核窗", "两侧扇形太阳能阵（翼板的另一种形态）", "特效：冷凝盘管发光 + 晶核脉动 + 冷雾"]),
    (4, "发动机", "离子发动机", "5,600", "质量 1.9 · 推力 36 · 效率 ×1.65", engine_tri, 38, -1,
     ["装甲机匣 + 细喷口，外套三道由小到大的紫环", "离子束收窄成一道光柱", "特效：光环一圈圈沿离子束往下推"]),
    (4, "尾翼", "鳍刃尾翼", "3,200", "质量 0.5 · 稳定 3.0 · PERFECT ±0.36 s", fins_sail, 39, 100,
     ["两根装甲骨架之间张一面紫色能量帆", "骨架外缘发光，翼尖一根晶刺", "特效：能量帆波纹流动，PERFECT 时变亮"]),
    (5, "鼻锥", "王冠鼻锥", "15,000", "质量 1.4 · 阻力 0.35 · 金币 ×3.2", nose_corona, 52, 70,
     ["白金流线锥 + 金色锥尖 + 悬浮冠环", "冠环带尖齿和宝石，背后日冕光轮", "特效：光轮慢转，锥尖星芒闪烁"]),
    (5, "燃料舱", "反物质燃料舱", "18,000", "质量 3.6 · 燃料 22", tank_gyro, 35, 40,
     ["舱体上下分开，中间悬一颗日核", "三道金色陀螺环绕日核转动", "特效：光柱连通上下舱，背后日冕光轮"]),
    (5, "发动机", "曲率发动机", "21,000", "质量 2.1 · 推力 52 · 速度 ×2.0", engine_prism, 35, -1,
     ["白金机匣 + 星座刻纹 + 金色侧鳍", "喷口一块棱镜，尾焰分出彩虹光谱", "特效：背后日冕光轮，尾焰金核 + 彩虹散光"]),
    (5, "尾翼", "星翼尾翼", "10,500", "质量 0.55 · 稳定 4.0 · PERFECT ±0.40 s", fins_light, 37, 96,
     ["半透明硬光翼，金色翼框 + 彩虹内边", "翼面刻星座连线，翼尖两颗星芒", "特效：星座逐颗点亮，翼面呼吸"]),
]


def rocket_b(cx, gy, s, tier):
    if tier == 4:
        return engine_tri(cx, gy, s) + fins_sail(cx, gy - 3.4 * s, s, False) + tank_crystal(cx, gy - 3.4 * s, s) + nose_facet(cx, gy - 11.4 * s, s)
    return engine_prism(cx, gy, s) + fins_light(cx, gy - 3.4 * s, s, False) + tank_gyro(cx, gy - 3.4 * s, s) + nose_corona(cx, gy - 11.4 * s, s)


A.rocket = rocket_b
A.VERSION = "B 版"
A.VERSION_SUB = "紫晶装甲 / 日冕天体"
A.THEME = ("紫晶切面 + 深色装甲", "白金流线 + 日冕光轮 + 星座连线")
A.OUT_NAME = "A-D4_第4-5档部件_B版.png"
A.RULES = [(EPIC_L, "史诗 · 第 4 档", ["紫晶切面 + 深紫装甲，能量从切缝透出", "冷凝燃料舱挂扇形太阳能阵（伸出约 6.3）"]),
           ("#FFD27A", "传说 · 第 5 档", ["白金流线 + 背后日冕光轮（慢转）", "星座连线刻纹；彩虹只在棱镜和光边"]),
           ("#9FF3FF", "尾焰", ["史诗收窄成光柱 + 环脉冲；传说金核 + 彩虹分光", "颜色同 A 版：E05CFF / FFE0FF，FFB347 / FFF4C2"]),
           ("#7CF29A", "尺寸与预算", ["高度沿用第 3 档，组装舱和演出不用改", "光轮用一张贴图（Decal / Beam），省发光件", "部件台上悬浮展示时扇形阵收拢"])]
A.EXTRA_DEFS = """
<linearGradient id="crystalG" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#F0DCFF"/><stop offset="0.45" stop-color="#B46BFF"/><stop offset="1" stop-color="#5A1FB0"/></linearGradient>
<linearGradient id="armorBody" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#1E1838"/><stop offset="0.35" stop-color="#4A3C86"/><stop offset="0.7" stop-color="#332A62"/><stop offset="1" stop-color="#16122C"/></linearGradient>
<linearGradient id="membrane" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#D2A8FF" stop-opacity="0.9"/><stop offset="1" stop-color="#8A4BF0" stop-opacity="0.55"/></linearGradient>
<radialGradient id="sunDisk" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#FFF4C2" stop-opacity="0.55"/><stop offset="0.6" stop-color="#FFD050" stop-opacity="0.18"/><stop offset="1" stop-color="#FFD050" stop-opacity="0"/></radialGradient>
<radialGradient id="sunOrb" cx="0.42" cy="0.38" r="0.65"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.45" stop-color="#FFF4C2"/><stop offset="0.8" stop-color="#FFB347"/><stop offset="1" stop-color="#FF7A1A"/></radialGradient>
<linearGradient id="pillarG" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#FFD050" stop-opacity="0.2"/><stop offset="0.5" stop-color="#FFFFFF"/><stop offset="1" stop-color="#FFD050" stop-opacity="0.2"/></linearGradient>
<linearGradient id="hardLight" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFF4C2" stop-opacity="0.55"/><stop offset="1" stop-color="#FFD050" stop-opacity="0.18"/></linearGradient>
"""
A.ROCKET_LABELS = (("全史诗 · B", "晶切 · 晶核 · 三环 · 能量帆"), ("全传说 · B", "日冕 · 陀螺 · 棱镜 · 光翼"))

if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / A.OUT_NAME
    render(A.build(), A.W, A.H, str(out))
    print(out)
