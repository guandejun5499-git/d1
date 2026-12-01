"""A-B4 太阳系六星：从家园仰望的构图 + 四颗新星球的造型 / 配色 / 锁定态。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from common import *

W, H = 2400, 2200
MH = 1500   # 上半（主画面 + 右栏）高度，下面是特效拆解带
uid = [0]


def nid(p):
    uid[0] += 1
    return f"{p}{uid[0]}"


# ---------------------------------------------------------------- 星球
PAL = {
    "moon": dict(base="#DFE3EE", dark="#A7AEC3", rim="#C8D7FF"),
    "mars": dict(base="#D9643A", dark="#8E3220", light="#F0935F", cap="#FFF4EE", rim="#FF8A5C"),
    "jupiter": dict(base="#C49A74", rim="#F3C98F",
                    bands=[("#8A6248", -0.78, 0.10), ("#D9C3A0", -0.55, 0.14), ("#B4703F", -0.30, 0.13),
                           ("#E3D2B0", -0.06, 0.14), ("#8A6248", 0.18, 0.11), ("#C98A55", 0.40, 0.12),
                           ("#D9C3A0", 0.60, 0.10), ("#8A6248", 0.78, 0.08)], spot="#C4493A"),
    "saturn": dict(base="#E6CF97", rim="#FFE9B0",
                   bands=[("#D2B272", -0.62, 0.12), ("#F3E4BC", -0.38, 0.14), ("#C9A869", -0.12, 0.10),
                          ("#EFDDAE", 0.12, 0.16), ("#D7B977", 0.40, 0.12), ("#C49F60", 0.66, 0.10)],
                   ring=["#EFE0B4", "#CDB27C", "#F6EBCB", "#B99A62"]),
    "uranus": dict(base="#9FE3E8", rim="#D6FBFF",
                   bands=[("#B9F0F2", -0.45, 0.22), ("#8AD5DC", 0.05, 0.18), ("#B2ECEF", 0.48, 0.20)],
                   ring=["#E2FCFF", "#9EE6EE"]),
    "neptune": dict(base="#2F5BD8", rim="#7FA6FF",
                    bands=[("#3E6FE6", -0.50, 0.16), ("#2A4FC2", -0.15, 0.14), ("#4777EA", 0.30, 0.13), ("#2546B0", 0.62, 0.12)],
                    spot="#16246A", cloud="#DDE8FF"),
}


def shade_defs():
    return """
<radialGradient id="shade" cx="0.34" cy="0.30" r="0.78">
  <stop offset="0" stop-color="#FFFFFF" stop-opacity="0.30"/>
  <stop offset="0.45" stop-color="#FFFFFF" stop-opacity="0"/>
  <stop offset="0.80" stop-color="#0B0830" stop-opacity="0.35"/>
  <stop offset="1" stop-color="#0B0830" stop-opacity="0.72"/>
</radialGradient>
<radialGradient id="shieldFill" cx="0.5" cy="0.5" r="0.5">
  <stop offset="0.55" stop-color="#A46BFF" stop-opacity="0.05"/>
  <stop offset="0.92" stop-color="#A46BFF" stop-opacity="0.30"/>
  <stop offset="1" stop-color="#C9A6FF" stop-opacity="0.55"/>
</radialGradient>
<radialGradient id="haloG" cx="0.5" cy="0.5" r="0.5">
  <stop offset="0.6" stop-color="#FFFFFF" stop-opacity="0.35"/>
  <stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/>
</radialGradient>
<pattern id="hexpat" width="34" height="58.9" patternUnits="userSpaceOnUse">
  <path d="M17,0 L34,9.8 L34,29.4 L17,39.3 L0,29.4 L0,9.8 Z M17,39.3 L17,58.9" fill="none" stroke="#D7BFFF" stroke-width="1.6" opacity="0.55"/>
</pattern>
"""


def bands(cx, cy, r, blist, tilt=-8):
    out = []
    for col, yc, hh in blist:
        out.append(f'<rect x="{cx-r*1.2:.1f}" y="{cy+yc*r-hh*r/2:.1f}" width="{r*2.4:.1f}" height="{hh*r:.1f}" '
                   f'fill="{col}" transform="rotate({tilt} {cx:.1f} {cy:.1f})"/>')
    return "".join(out)


def ring_ellipses(cx, cy, r, cols, rx_k, ry_k, rot, widths):
    out = []
    for i, (col, wdt) in enumerate(zip(cols, widths)):
        k = rx_k - i * 0.16
        out.append(f'<ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{r*k:.1f}" ry="{r*k*ry_k/rx_k:.1f}" fill="none" '
                   f'stroke="{col}" stroke-width="{wdt*r:.1f}" transform="rotate({rot} {cx:.1f} {cy:.1f})" opacity="0.95"/>')
    return "".join(out)


# ---------------------------------------------------------------- 星球特性特效（木星起）
def ept(cx, cy, rx, ry, rot, t):
    x, y = rx * math.cos(t), ry * math.sin(t)
    a = math.radians(rot)
    return cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a)


def earc(cx, cy, rx, ry, rot, t0, t1, n=28):
    pts = [ept(cx, cy, rx, ry, rot, t0 + (t1 - t0) * i / n) for i in range(n + 1)]
    return "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts)


def star4(x, y, s, col, op=1.0):
    k = 0.26
    return (f'<path d="M{x:.1f},{y-s:.1f} L{x+s*k:.1f},{y-s*k:.1f} L{x+s:.1f},{y:.1f} L{x+s*k:.1f},{y+s*k:.1f} '
            f'L{x:.1f},{y+s:.1f} L{x-s*k:.1f},{y+s*k:.1f} L{x-s:.1f},{y:.1f} L{x-s*k:.1f},{y-s*k:.1f} Z" fill="{col}" opacity="{op:.2f}"/>')


def flake(x, y, s, col, op):
    ls = []
    for k in range(3):
        a = math.pi / 3 * k + 0.3
        dx, dy = math.cos(a) * s, math.sin(a) * s
        ls.append(f'<line x1="{x-dx:.1f}" y1="{y-dy:.1f}" x2="{x+dx:.1f}" y2="{y+dy:.1f}"/>')
        for sg in (-1, 1):  # 小枝
            bx, by = x + sg * dx * 0.55, y + sg * dy * 0.55
            for da in (0.9, -0.9):
                ex, ey = bx + math.cos(a + da) * s * 0.32 * sg, by + math.sin(a + da) * s * 0.32 * sg
                ls.append(f'<line x1="{bx:.1f}" y1="{by:.1f}" x2="{ex:.1f}" y2="{ey:.1f}"/>')
    return f'<g stroke="{col}" stroke-width="{max(1.2, s*0.16):.1f}" stroke-linecap="round" opacity="{op:.2f}">' + "".join(ls) + "</g>"


def spiral(x, y, rmax, sx, turns, col, w, op, rot=0, cx=None, cy=None):
    n, pts = 70, []
    for i in range(n + 1):
        th = turns * 2 * math.pi * i / n
        rr = rmax * (0.12 + 0.88 * i / n)
        pts.append((x + math.cos(th) * rr * sx, y + math.sin(th) * rr))
    d = "M" + " L".join(f"{a:.1f},{b:.1f}" for a, b in pts)
    tr = f'transform="rotate({rot} {cx:.1f} {cy:.1f})"' if cx is not None else ""
    return f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w:.1f}" stroke-linecap="round" opacity="{op}" {tr}/>'


def zigzag(x, y, s, col):
    d = f"M{x:.1f},{y:.1f} l{-0.35*s:.1f},{0.55*s:.1f} l{0.3*s:.1f},0 l{-0.4*s:.1f},{0.6*s:.1f}"
    return (f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{max(2, s*0.12):.1f}" stroke-linejoin="round" filter="url(#glowS)"/>'
            f'<circle cx="{x-0.2*s:.1f}" cy="{y+0.55*s:.1f}" r="{s*0.7:.1f}" fill="{col}" opacity="0.18" filter="url(#blur8)"/>')


def fx_layers(kind, cx, cy, r):
    """返回 (back, front)：back 画在星体后面（光晕 / 后半环粒子），front 画在星体前面。"""
    back, front = [], []
    rng = random.Random({"jupiter": 3, "saturn": 5, "uranus": 8, "neptune": 13}[kind])
    big = r >= 90
    if kind == "jupiter":
        # 两极极光：北极光环 + 向上光帘，南极小光环
        for sg, k in ((-1, 1.0), (1, 0.7)):
            px, py = cx + sg * 0.115 * r, cy + sg * 0.933 * r   # 极点（星体倾斜 −7°）
            rx, ry = 0.40 * r * k, 0.10 * r * k
            if sg < 0:  # 光帘：沿后半圈向上的发光竖线，绿 → 紫渐隐
                for j in range(15):
                    x, y = ept(px, py, rx, ry, -7, math.pi + math.pi * (j + 0.5) / 15)
                    hh = r * (0.13 + 0.09 * math.sin(j * 1.7) ** 2)
                    for seg, (col, op) in enumerate((("#6CFFB0", 0.85), ("#8FE8C8", 0.5), ("#B47CFF", 0.25))):
                        y0, y1 = y - hh * seg / 3, y - hh * (seg + 1) / 3
                        front.append(f'<line x1="{x:.1f}" y1="{y0:.1f}" x2="{x:.1f}" y2="{y1:.1f}" stroke="{col}" stroke-width="{max(1.5, r*0.022):.1f}" '
                                     f'stroke-linecap="round" opacity="{op}"/>')
                front.append(f'<ellipse cx="{px:.1f}" cy="{py-0.08*r:.1f}" rx="{rx:.1f}" ry="{0.09*r:.1f}" fill="#6CFFB0" opacity="0.25" filter="url(#blur8)"/>')
            front.append(f'<ellipse cx="{px:.1f}" cy="{py:.1f}" rx="{rx:.1f}" ry="{ry:.1f}" fill="none" stroke="#6CFFB0" stroke-width="{0.05*r*k:.1f}" '
                         f'transform="rotate(-7 {px:.1f} {py:.1f})" filter="url(#glowS)" opacity="{0.9*k:.2f}"/>')
            front.append(f'<ellipse cx="{px:.1f}" cy="{py:.1f}" rx="{rx*0.8:.1f}" ry="{ry*0.8:.1f}" fill="none" stroke="#C08CFF" stroke-width="{0.022*r*k:.1f}" '
                         f'transform="rotate(-7 {px:.1f} {py:.1f})" opacity="{0.9*k:.2f}"/>')
        # 大红斑旋涡
        sx, sy = cx + r * 0.32, cy + r * 0.32
        front.append(spiral(sx, sy, r * 0.20, 1.75, 2.2, "#FFD2B0", max(1.5, r * 0.018), 0.85, -7, cx, cy))
        front.append(f'<ellipse cx="{sx:.1f}" cy="{sy:.1f}" rx="{r*0.30:.1f}" ry="{r*0.18:.1f}" fill="none" stroke="#F6C29A" stroke-width="{max(1.2, r*0.012):.1f}" '
                     f'stroke-dasharray="{r*0.12:.1f} {r*0.07:.1f}" transform="rotate(-7 {cx:.1f} {cy:.1f})" opacity="0.8"/>')
        # 雷暴闪电（背光面）
        front.append(zigzag(cx + 0.62 * r, cy - 0.12 * r, r * 0.16, "#FFF6C2"))
        front.append(zigzag(cx + 0.05 * r, cy + 0.66 * r, r * 0.12, "#FFF6C2"))
        if big:  # 云带对流箭头
            for yy, dirn in ((-0.32, 1), (-0.06, -1), (0.42, 1)):
                for xx in (-0.55, -0.1):
                    ax, ay = cx + xx * r, cy + yy * r
                    s = r * 0.05
                    front.append(f'<path d="M{ax-dirn*s:.1f},{ay-s:.1f} L{ax+dirn*s*0.6:.1f},{ay:.1f} L{ax-dirn*s:.1f},{ay+s:.1f}" fill="none" stroke="#FFFFFF" '
                                 f'stroke-width="{max(1.5, r*0.014):.1f}" opacity="0.55" transform="rotate(-7 {cx:.1f} {cy:.1f})"/>')
    elif kind == "saturn":
        ratio = 0.42 / 2.25
        n = 90 if big else 46
        for i in range(n):
            t = rng.uniform(0, 2 * math.pi)
            k = rng.uniform(1.48, 2.30)
            x, y = ept(cx, cy, k * r, k * r * ratio, -14, t)
            s = r * rng.uniform(0.014, 0.030)
            dot = f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{max(0.8, s):.1f}" fill="#FFFFFF" opacity="{rng.uniform(0.5, 0.95):.2f}"/>'
            (front if math.sin(t) > 0 else back).append(dot)
        for t in (0.6, 1.9, 2.6, 4.2, 5.3):
            x, y = ept(cx, cy, 2.0 * r, 2.0 * r * ratio, -14, t)
            (front if math.sin(t) > 0 else back).append(star4(x, y, max(4, r * 0.07), "#FFF6D8", 0.95))
        # 环面亮弧
        front.append(f'<path d="{earc(cx, cy, 1.95*r, 1.95*r*ratio, -14, 0.35, 1.35)}" fill="none" stroke="#FFFFFF" stroke-width="{max(2, r*0.04):.1f}" '
                     f'stroke-linecap="round" opacity="0.85" filter="url(#glowS)"/>')
        # 北极六边形风暴
        hx, hy = cx - 0.1935 * r, cy - 0.776 * r
        pts = [ept(hx, hy, 0.27 * r, 0.27 * r * 0.36, -14, i * math.pi / 3) for i in range(6)]
        front.append(poly_d(pts, "#8FE8FF", f'opacity="0.18"'))
        front.append(poly_d(pts, "none", f'stroke="#8FE8FF" stroke-width="{max(1.5, r*0.028):.1f}" stroke-linejoin="round" filter="url(#glowS)"'))
    elif kind == "uranus":
        back.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r*1.20:.1f}" fill="none" stroke="#D6FBFF" stroke-width="{r*0.14:.1f}" opacity="0.22" filter="url(#blur8)"/>')
        back.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r*1.34:.1f}" fill="none" stroke="#BFF6FF" stroke-width="{max(1.2, r*0.02):.1f}" '
                    f'stroke-dasharray="{r*0.05:.1f} {r*0.09:.1f}" opacity="0.45"/>')
        n = 16 if big else 10
        for i in range(n):
            a = rng.uniform(0, 2 * math.pi)
            d = rng.uniform(1.12, 1.62) * r
            x, y = cx + math.cos(a) * d, cy + math.sin(a) * d
            s = r * rng.uniform(0.045, 0.085)
            (front if i % 3 else back).append(flake(x, y, s, "#E8FDFF", rng.uniform(0.55, 0.95)))
        ratio = 0.26 / 1.6
        for t0, t1 in ((0.35, 0.85), (2.05, 2.5)):
            front.append(f'<path d="{earc(cx, cy, 1.6*r, 1.6*r*ratio, 76, t0, t1)}" fill="none" stroke="#FFFFFF" stroke-width="{max(2, r*0.045):.1f}" '
                         f'stroke-linecap="round" filter="url(#glowS)"/>')
        for gx, gy in ((-0.35, -0.42), (0.3, 0.12), (-0.15, 0.5)):
            front.append(star4(cx + gx * r, cy + gy * r, max(3, r * 0.06), "#FFFFFF", 0.85))
    elif kind == "neptune":
        for k, op in ((1.12, 0.45), (1.25, 0.28), (1.40, 0.15)):
            back.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r*k:.1f}" fill="none" stroke="#7FA6FF" stroke-width="{max(1.5, r*0.03):.1f}" opacity="{op}"/>')
        winds = [(1.30, 0.30, -6), (1.48, 0.40, -11)]
        for rx, ry, rot in winds:
            back.append(f'<path d="{earc(cx, cy, rx*r, ry*r, rot, math.pi*1.08, math.pi*1.92)}" fill="none" stroke="#DDE8FF" stroke-width="{max(1.5, r*0.022):.1f}" '
                        f'stroke-linecap="round" opacity="0.40"/>')
            for t0, t1 in ((0.15, 1.15), (1.75, 2.75)):
                front.append(f'<path d="{earc(cx, cy, rx*r, ry*r, rot, t0, t1)}" fill="none" stroke="#EEF4FF" stroke-width="{max(1.8, r*0.028):.1f}" '
                             f'stroke-linecap="round" opacity="0.85" filter="url(#glowS)"/>')
                hx, hy = ept(cx, cy, rx * r, ry * r, rot, t0)
                hx2, hy2 = ept(cx, cy, rx * r, ry * r, rot, t0 + 0.06)
                ang = math.degrees(math.atan2(hy - hy2, hx - hx2))
                s = max(5, r * 0.07)
                front.append(f'<path d="M{hx:.1f},{hy:.1f} l{-s:.1f},{-s*0.5:.1f} l0,{s:.1f} Z" fill="#EEF4FF" transform="rotate({ang:.1f} {hx:.1f} {hy:.1f})"/>')
        # 星面风痕（沿纬线）
        for lat, t0, t1 in ((-0.62, 0.3, 1.4), (-0.30, 1.6, 2.7), (0.42, 0.2, 1.2), (0.70, 1.7, 2.5)):
            rr = r * math.sqrt(1 - lat * lat)
            front.append(f'<path d="{earc(cx, cy + lat*r, rr*0.96, rr*0.16, -6, t0, t1)}" fill="none" stroke="#FFFFFF" stroke-width="{max(1.2, r*0.018):.1f}" '
                         f'stroke-linecap="round" opacity="0.6"/>')
        sx, sy = cx - r * 0.18, cy + r * 0.18
        front.append(spiral(sx, sy, r * 0.17, 1.75, 2.0, "#5C7CE8", max(1.5, r * 0.02), 0.95, -6, cx, cy))
        # 海卫一（逆行）
        tr = (1.75, 0.30, 12)
        back.append(f'<path d="{earc(cx, cy, tr[0]*r, tr[1]*r, tr[2], math.pi, 2*math.pi)}" fill="none" stroke="#C9D6FF" stroke-width="1.6" stroke-dasharray="5 6" opacity="0.55"/>')
        front.append(f'<path d="{earc(cx, cy, tr[0]*r, tr[1]*r, tr[2], 0, math.pi)}" fill="none" stroke="#C9D6FF" stroke-width="1.6" stroke-dasharray="5 6" opacity="0.7"/>')
        mx, my = ept(cx, cy, tr[0] * r, tr[1] * r, tr[2], 0.55)
        front.append(f'<circle cx="{mx:.1f}" cy="{my:.1f}" r="{max(4, r*0.09):.1f}" fill="#E9DCCB" stroke="#FFFFFF" stroke-opacity="0.6"/>')
        ax, ay = ept(cx, cy, tr[0] * r, tr[1] * r, tr[2], 1.25)
        ax2, ay2 = ept(cx, cy, tr[0] * r, tr[1] * r, tr[2], 1.35)
        ang = math.degrees(math.atan2(ay2 - ay, ax2 - ax))
        s = max(5, r * 0.06)
        front.append(f'<path d="M{ax:.1f},{ay:.1f} l{-s:.1f},{-s*0.55:.1f} l0,{s*1.1:.1f} Z" fill="#C9D6FF" transform="rotate({ang:.1f} {ax:.1f} {ay:.1f})"/>')
    return "".join(back), "".join(front)


def poly_d(pts, fill, extra=""):
    d = "M" + " L".join(f"{a:.1f},{b:.1f}" for a, b in pts) + " Z"
    return f'<path d="{d}" fill="{fill}" {extra}/>'


def planet(kind, cx, cy, r, locked=False, label=None, dv=None, halo=True, dim=0.0, orbit=True, gate=True, small=False, fx=False):
    p = PAL[kind]
    cid = nid("clip")
    out = [f'<clipPath id="{cid}"><circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}"/></clipPath>']
    # 环的前后半：先画后半
    ring = None
    if kind == "saturn":
        ring = dict(cols=p["ring"], rx=2.25, ry=0.42, rot=-14, widths=[0.16, 0.12, 0.10, 0.06])
    elif kind == "uranus":
        ring = dict(cols=p["ring"], rx=1.6, ry=0.26, rot=76, widths=[0.05, 0.035])
    # 轨道（在星球后面）
    if orbit:
        ocol = "#FFFFFF" if not locked else "#C9A6FF"
        oop = 0.55 if not locked else 0.35
        k = 2.0 if kind not in ("saturn",) else 2.7
        out.append(f'<ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{r*k:.1f}" ry="{r*k*0.30:.1f}" fill="none" stroke="{ocol}" '
                   f'stroke-width="2.4" stroke-dasharray="10 9" opacity="{oop}" transform="rotate(-8 {cx:.1f} {cy:.1f})"/>')
    if halo:
        hc = p["rim"] if not locked else "#B07CFF"
        out.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r*1.45:.1f}" fill="{hc}" opacity="{0.20 if not locked else 0.16}" filter="url(#blur30)"/>')
    fx_front = ""
    if fx and kind in ("jupiter", "saturn", "uranus", "neptune"):
        fb, ff = fx_layers(kind, cx, cy, r)
        # 锁定：只留后层（外圈光晕 / 远半环粒子），35% 透明，当作预告
        out.append(f'<g opacity="{0.35 if locked else 1}">{fb}</g>')
        fx_front = "" if locked else ff
    if ring:
        out.append(ring_ellipses(cx, cy, r, ring["cols"], ring["rx"], ring["ry"], ring["rot"], ring["widths"]))
    # 本体
    body = [f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}" fill="{p["base"]}"/>']
    g = [f'<g clip-path="url(#{cid})">']
    if kind == "moon":
        rng = random.Random(23)
        for i in range(13):
            a, d = rng.uniform(0, 6.28), rng.uniform(0.15, 0.85) * r
            cr = rng.uniform(0.05, 0.15) * r
            x, y = cx + math.cos(a) * d, cy + math.sin(a) * d
            g.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{cr:.1f}" fill="#C5CADA"/><circle cx="{x+cr*0.12:.1f}" cy="{y+cr*0.12:.1f}" r="{cr*0.72:.1f}" fill="{p["dark"]}"/>')
    elif kind == "mars":
        g.append(f'<circle cx="{cx-r*0.3:.1f}" cy="{cy+r*0.25:.1f}" r="{r*0.55:.1f}" fill="{p["light"]}" opacity="0.55"/>')
        g.append(f'<circle cx="{cx+r*0.45:.1f}" cy="{cy-r*0.15:.1f}" r="{r*0.35:.1f}" fill="#B9482A" opacity="0.6"/>')
        # 峡谷（水手号峡谷）
        g.append(f'<path d="M{cx-r*0.95:.1f},{cy+r*0.05:.1f} C{cx-r*0.4:.1f},{cy-r*0.12:.1f} {cx+r*0.15:.1f},{cy+r*0.22:.1f} {cx+r*0.9:.1f},{cy+r*0.02:.1f}" '
                 f'fill="none" stroke="{p["dark"]}" stroke-width="{r*0.11:.1f}" stroke-linecap="round"/>')
        g.append(f'<path d="M{cx-r*0.6:.1f},{cy+r*0.02:.1f} C{cx-r*0.2:.1f},{cy-r*0.06:.1f} {cx+r*0.2:.1f},{cy+r*0.16:.1f} {cx+r*0.6:.1f},{cy+r*0.06:.1f}" '
                 f'fill="none" stroke="#6E2416" stroke-width="{r*0.04:.1f}" stroke-linecap="round"/>')
        rng = random.Random(7)
        for i in range(6):
            a, d = rng.uniform(0, 6.28), rng.uniform(0.3, 0.8) * r
            cr = rng.uniform(0.05, 0.1) * r
            g.append(f'<circle cx="{cx+math.cos(a)*d:.1f}" cy="{cy+math.sin(a)*d:.1f}" r="{cr:.1f}" fill="#A94326" opacity="0.8"/>')
        # 极冠
        g.append(f'<ellipse cx="{cx-r*0.08:.1f}" cy="{cy-r*0.95:.1f}" rx="{r*0.5:.1f}" ry="{r*0.26:.1f}" fill="{p["cap"]}"/>')
        g.append(f'<ellipse cx="{cx+r*0.1:.1f}" cy="{cy+r*0.98:.1f}" rx="{r*0.32:.1f}" ry="{r*0.14:.1f}" fill="{p["cap"]}" opacity="0.85"/>')
    elif kind in ("jupiter", "saturn", "uranus", "neptune"):
        tilt = {"jupiter": -7, "saturn": -14, "uranus": 80, "neptune": -6}[kind]
        g.append(bands(cx, cy, r, p["bands"], tilt))
        if kind == "jupiter":
            g.append(f'<ellipse cx="{cx+r*0.32:.1f}" cy="{cy+r*0.32:.1f}" rx="{r*0.22:.1f}" ry="{r*0.13:.1f}" fill="{p["spot"]}" transform="rotate(-7 {cx:.1f} {cy:.1f})"/>')
            g.append(f'<ellipse cx="{cx+r*0.32:.1f}" cy="{cy+r*0.32:.1f}" rx="{r*0.12:.1f}" ry="{r*0.065:.1f}" fill="#A8352C" transform="rotate(-7 {cx:.1f} {cy:.1f})"/>')
        if kind == "neptune":
            g.append(f'<ellipse cx="{cx-r*0.18:.1f}" cy="{cy+r*0.18:.1f}" rx="{r*0.30:.1f}" ry="{r*0.17:.1f}" fill="{p["spot"]}" transform="rotate(-6 {cx:.1f} {cy:.1f})"/>')
            g.append(f'<path d="M{cx-r*0.45:.1f},{cy+r*0.02:.1f} q{r*0.25:.1f},{-r*0.1:.1f} {r*0.55:.1f},{-r*0.02:.1f}" fill="none" stroke="{p["cloud"]}" stroke-width="{r*0.06:.1f}" stroke-linecap="round" opacity="0.9"/>')
            g.append(f'<path d="M{cx+r*0.15:.1f},{cy-r*0.48:.1f} q{r*0.2:.1f},{-r*0.06:.1f} {r*0.42:.1f},0" fill="none" stroke="{p["cloud"]}" stroke-width="{r*0.04:.1f}" stroke-linecap="round" opacity="0.7"/>')
    g.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}" fill="url(#shade)"/>')
    if locked:
        g.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}" fill="#24124F" opacity="0.40"/>')
    if dim > 0:
        g.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}" fill="#1B1648" opacity="{dim}"/>')
    g.append("</g>")
    body += g
    # 大气边光
    body.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r-1:.1f}" fill="none" stroke="{p["rim"]}" stroke-width="{max(2, r*0.035):.1f}" opacity="{0.55 if not locked else 0.25}"/>')
    out += body
    if ring:  # 前半环
        fid = nid("front")
        ang = ring["rot"]
        out.append(f'<clipPath id="{fid}"><rect x="{cx-r*3:.1f}" y="{cy:.1f}" width="{r*6:.1f}" height="{r*3:.1f}" transform="rotate({ang} {cx:.1f} {cy:.1f})"/></clipPath>')
        out.append(f'<g clip-path="url(#{fid})">' + ring_ellipses(cx, cy, r, ring["cols"], ring["rx"], ring["ry"], ring["rot"], ring["widths"]) + "</g>")
        if locked:
            out.append(f'<g clip-path="url(#{fid})" opacity="0.4">' + ring_ellipses(cx, cy, r, ["#24124F"] * len(ring["cols"]), ring["rx"], ring["ry"], ring["rot"], ring["widths"]) + "</g>")
    out.append(fx_front)
    # 门
    if orbit and gate and not locked:
        k = 2.0 if kind != "saturn" else 2.7
        gx, gy = cx + r * k * 0.97, cy - r * k * 0.30 * 0.25 - r * k * 0.12
        gr = max(9, r * 0.17)
        out.append(f'<ellipse cx="{gx:.1f}" cy="{gy:.1f}" rx="{gr*0.55:.1f}" ry="{gr:.1f}" fill="none" stroke="{C["yellow"]}" stroke-width="{max(3, gr*0.28):.1f}" filter="url(#glowS)"/>')
    # 锁定护盾
    if locked:
        sr = r * (1.22 if kind not in ("saturn", "uranus") else 1.28)
        sid = nid("sh")
        out.append(f'<clipPath id="{sid}"><circle cx="{cx:.1f}" cy="{cy:.1f}" r="{sr:.1f}"/></clipPath>')
        out.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{sr:.1f}" fill="url(#shieldFill)"/>')
        out.append(f'<g clip-path="url(#{sid})"><rect x="{cx-sr:.1f}" y="{cy-sr:.1f}" width="{sr*2:.1f}" height="{sr*2:.1f}" fill="url(#hexpat)" opacity="{0.55 if not small else 0.4}"/></g>')
        out.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{sr:.1f}" fill="none" stroke="#C9A6FF" stroke-width="{max(2.5, r*0.035):.1f}" stroke-dasharray="{max(8, r*0.16):.1f} {max(6, r*0.1):.1f}" filter="url(#glowS)"/>')
        out.append(lock_icon(cx, cy, max(0.7, r / 70)))
    if label:
        ty = cy + (r * (1.28 if locked else 1.0)) + (r * 0.95 if kind == "saturn" and not locked else 0) + 34
        if kind == "uranus":
            ty = cy + r * 1.65 + 30
        tw = 36 + len(label) * 25 + (len(dv) * 12 if dv else 0)
        bg = "#2A1A5E" if locked else "#141235"
        st = "#B98CFF" if locked else "#7C74C9"
        out.append(pill(cx - tw / 2, ty - 26, tw, 38, bg, st, 2, 0.92))
        s = ("🔒 " if False else "") + label
        lx = cx - tw / 2 + 18
        if locked:
            out.append(lock_icon(lx + 8, ty - 7, 0.55, "#D7BFFF"))
            lx += 24
        out.append(text(lx, ty + 1, label, 22, "#FFFFFF" if not locked else "#E6D6FF", 800))
        if dv:
            out.append(text(cx + tw / 2 - 16, ty + 1, dv, 18, "#FFD84A" if not locked else "#C9A6FF", 700, "end"))
    return "".join(out)


# ---------------------------------------------------------------- 主画面：从家园仰望
def main_view():
    out = []
    VW = 1540
    out.append(f'<clipPath id="mainclip"><rect x="0" y="0" width="{VW}" height="{MH}"/></clipPath><g clip-path="url(#mainclip)">')
    out.append(f'<rect width="{VW}" height="{MH}" fill="url(#sky)"/>')
    for (x, y, rr, col, op) in [(300, 380, 360, "#6C3BD1", 0.45), (1100, 220, 420, "#2F4FB8", 0.35), (1300, 760, 380, "#8E2F9E", 0.35),
                                (650, 900, 420, "#3A2C9E", 0.35), (1500, 80, 240, "#1E6C9E", 0.30)]:
        out.append(f'<circle cx="{x}" cy="{y}" r="{rr}" fill="{col}" opacity="{op}" filter="url(#blur30)"/>')
    out.append(stars(VW, MH, 260, 11, 1150))
    # 航线顺序虚线（淡）
    route = [(250, 700), (560, 470), (985, 640), (1270, 375), (1035, 205), (1385, 128)]
    d = "M" + " L".join(f"{x},{y}" for x, y in route)
    out.append(f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-dasharray="3 12" stroke-linecap="round" opacity="0.28"/>')
    # 由远到近画：海王星 → 月球
    out.append(planet("neptune", 1385, 128, 46, locked=True, label="⑥ 海王星", dv="Δv 2200", dim=0.25, small=True, fx=True))
    out.append(planet("uranus", 1035, 205, 54, locked=True, label="⑤ 天王星", dv="Δv 1780", dim=0.18, small=True, fx=True))
    out.append(planet("saturn", 1270, 375, 82, locked=True, label="④ 土星", dv="Δv 1350", dim=0.10, fx=True))
    out.append(planet("jupiter", 985, 640, 138, locked=False, label="③ 木星", dv="Δv 900", fx=True))
    out.append(planet("mars", 560, 470, 58, locked=False, label="② 火星", dv="Δv 600"))
    out.append(planet("moon", 250, 700, 112, locked=False, label="① 月球", dv="Δv 270"))
    # 前景：家园地台 + 发射台 + 角色
    out.append(foreground(VW))
    out.append("</g>")
    # 标题条
    out.append(pill(28, 26, 760, 64, "#120E33", "#5B4FA8", 2, 0.88, 18))
    out.append(text(52, 70, "从家园仰望 · 中期示意", 30, "#FFFFFF", 800))
    out.append(text(392, 69, "已解锁 月 / 火 / 木　锁定 土 / 天 / 海", 21, C["sub"], 700))
    return "".join(out)


def foreground(VW):
    out = []
    # 远处广场光柱
    for x, col in [(180, "#4FD8FF"), (420, "#A46BFF"), (1180, "#FF8AD8"), (1400, "#4FD8FF")]:
        out.append(f'<rect x="{x-4}" y="820" width="8" height="380" fill="{col}" opacity="0.35" filter="url(#blur3)"/>')
        out.append(f'<rect x="{x-1.5}" y="820" width="3" height="380" fill="{col}" opacity="0.8"/>')
    # 广场远景剪影
    out.append(f'<path d="M-20,1185 L240,1150 L1320,1150 L1580,1185 L1580,1205 L-20,1205 Z" fill="#7C77B8" opacity="0.55"/>')
    # 自家地台（透视）
    floor = "M-40,1500 L-40,1262 Q770,1205 1600,1262 L1600,1500 Z"
    out.append(f'<path d="{floor}" fill="#DEDBF0"/>')
    for i in range(-14, 15):
        x0 = 770 + i * 70
        out.append(f'<line x1="{770 + i*48:.1f}" y1="1236" x2="{770 + i*150:.1f}" y2="1500" stroke="#C7C2E6" stroke-width="1.5"/>')
    for y in [1262, 1290, 1326, 1372, 1430]:
        out.append(f'<line x1="-40" y1="{y}" x2="1600" y2="{y}" stroke="#C7C2E6" stroke-width="1.5"/>')
    out.append(f'<path d="M-40,1262 Q770,1205 1600,1262" fill="none" stroke="#3BD85C" stroke-width="7"/>')
    out.append(f'<path d="M-40,1268 Q770,1211 1600,1268" fill="none" stroke="#3BD85C" stroke-width="3" opacity="0.5" filter="url(#blur3)"/>')
    # 发射台 + 火箭（右侧）
    px, py = 1160, 1335
    out.append(f'<ellipse cx="{px}" cy="{py+14}" rx="150" ry="34" fill="#2E3247"/>')
    out.append(f'<ellipse cx="{px}" cy="{py}" rx="150" ry="34" fill="#3A3F5A"/>')
    out.append(f'<ellipse cx="{px}" cy="{py}" rx="112" ry="25" fill="none" stroke="#FF7A1A" stroke-width="5" stroke-dasharray="16 10"/>')
    rx = px
    out.append(f'<rect x="{rx-26}" y="{py-200}" width="52" height="170" rx="8" fill="#F4F6FB"/>')
    out.append(f'<rect x="{rx-26}" y="{py-180}" width="52" height="10" fill="#3BD85C"/>')
    out.append(f'<rect x="{rx-26}" y="{py-120}" width="52" height="8" fill="#2F8CFF"/>')
    out.append(f'<path d="M{rx-26},{py-200} Q{rx},{py-290} {rx+26},{py-200} Z" fill="#F4F6FB"/>')
    out.append(f'<circle cx="{rx}" cy="{py-215}" r="9" fill="#7FD8FF" stroke="#2E3247" stroke-width="3"/>')
    out.append(f'<path d="M{rx-26},{py-80} l-30,50 l30,0 Z" fill="#2F8CFF"/><path d="M{rx+26},{py-80} l30,50 l-30,0 Z" fill="#2F8CFF"/>')
    out.append(f'<path d="M{rx-18},{py-30} l36,0 l-8,18 l-20,0 Z" fill="#4A5070"/>')
    for s in (-1, 1):
        out.append(f'<rect x="{px+s*95-6}" y="{py-130}" width="12" height="120" fill="#9AA3B5"/><rect x="{px+s*95 - (30 if s>0 else -6) }" y="{py-134}" width="36" height="12" fill="#9AA3B5"/>')
    # 角色（背影，仰望）
    cx, cy = 700, 1400
    out.append(f'<ellipse cx="{cx}" cy="{cy+62}" rx="46" ry="12" fill="#000" opacity="0.18"/>')
    out.append(f'<rect x="{cx-22}" y="{cy+10}" width="20" height="52" fill="#2E3247"/><rect x="{cx+2}" y="{cy+10}" width="20" height="52" fill="#2E3247"/>')
    out.append(f'<rect x="{cx-26}" y="{cy-50}" width="52" height="62" rx="4" fill="#3E63E0"/>')
    out.append(f'<rect x="{cx-44}" y="{cy-50}" width="17" height="56" rx="4" fill="#F1C99B" transform="rotate(-18 {cx-36} {cy-50})"/>')
    out.append(f'<rect x="{cx+27}" y="{cy-50}" width="17" height="56" rx="4" fill="#F1C99B" transform="rotate(28 {cx+36} {cy-50})"/>')
    out.append(f'<rect x="{cx-20}" y="{cy-92}" width="40" height="40" rx="6" fill="#F1C99B"/>')
    out.append(f'<rect x="{cx-20}" y="{cy-92}" width="40" height="14" rx="5" fill="#5A3A22"/>')
    out.append(text(cx + 60, cy - 50, "R15 · 5 studs", 18, "#5B5690", 700))
    return "".join(out)


# ---------------------------------------------------------------- 右侧：造型卡
CARDS = [
    ("mars", "火星", "Δv 600 · 第 2 颗", ["红橙主色，一道深色峡谷横贯", "南北极冠（白），表面陨坑", "解锁：扬起尘暴"],
     [("#D9643A", "主色"), ("#8E3220", "峡谷"), ("#F0935F", "亮面"), ("#FFF4EE", "极冠")]),
    ("saturn", "土星", "Δv 1350 · 第 4 颗", ["米黄条带，宽环（三层，带缝）", "环前半挡住星体，读得出体积", "特效：环上冰粒流转 + 北极六边形"],
     [("#E6CF97", "主色"), ("#C9A869", "条带"), ("#EFE0B4", "外环"), ("#B99A62", "内环")]),
    ("uranus", "天王星", "Δv 1780 · 第 5 颗", ["淡青色，条带很淡", "细环几乎竖直（自转轴侧倒）", "特效：冰晶飘雪 + 寒雾 + 竖环亮段"],
     [("#9FE3E8", "主色"), ("#8AD5DC", "条带"), ("#E2FCFF", "细环"), ("#D6FBFF", "边光")]),
    ("neptune", "海王星", "Δv 2200 · 第 6 颗", ["深蓝，太阳系最远、最暗", "大暗斑 + 白色高云", "特效：超音速风痕 + 暗斑旋涡"],
     [("#2F5BD8", "主色"), ("#16246A", "暗斑"), ("#DDE8FF", "高云"), ("#7FA6FF", "边光")]),
]


def card(x, y, w, h, kind, name, sub, notes, sw):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 44, name, 30, "#FFFFFF", 800))
    out.append(text(x + 22 + len(name) * 31 + 10, y + 42, sub, 18, C["sub"], 700))
    big = {"mars": 70, "saturn": 46, "uranus": 50, "neptune": 72}[kind]
    bx = x + (118 if kind != "saturn" else 132)
    out.append(planet(kind, bx, y + 168, big, orbit=False, halo=True))
    # 锁定态小图
    sm = {"mars": 36, "saturn": 22, "uranus": 28, "neptune": 36}[kind]
    out.append(planet(kind, x + w - 82, y + 128, sm, locked=True, orbit=False, halo=False, small=True))
    out.append(text(x + w - 82, y + 128 + max(sm * 1.6, 52) + 18, "锁定态", 16, "#C9A6FF", 700, "middle"))
    ty = y + 282
    for n in notes:
        out.append(f'<circle cx="{x+28}" cy="{ty-7}" r="4" fill="#7C74C9"/>')
        out.append(text(x + 42, ty, n, 18, "#DCD8FF", 600))
        ty += 30
    sx = x + 22
    for col, lab in sw:
        out.append(f'<rect x="{sx}" y="{y+h-56}" width="30" height="30" rx="8" fill="{col}" stroke="#FFFFFF" stroke-opacity="0.25"/>')
        out.append(text(sx + 37, y + h - 44, lab, 14, C["sub"], 700))
        out.append(text(sx + 37, y + h - 28, col, 12, "#8C86BE", 600))
        sx += 91
    return "".join(out)


def size_strip(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 40, "大小与远近（建议，S4 白模定稿）", 24, "#FFFFFF", 800))
    out.append(text(x + 22, y + 68, "越往后越大、越远、越暗：月球最近最亮，海王星最远最暗", 17, C["sub"], 600))
    items = [("moon", "月球", 36, "现有", 0.0), ("mars", "火星", 30, "", 0.0), ("jupiter", "木星", 94, "现有", 0.0),
             ("saturn", "土星", 80, "环 2.25R", 0.08), ("uranus", "天王星", 58, "", 0.15), ("neptune", "海王星", 62, "", 0.25)]
    base = y + h - 84
    xs = [x + 60, x + 150, x + 280, x + 455, x + 610, x + 730]
    k = 0.62
    for (kind, nm, rr, note, dim), cx in zip(items, xs):
        r = rr * k
        out.append(planet(kind, cx, base - r, r, orbit=False, halo=False, dim=dim))
        ly = base + 26 + (r * 0.75 if kind == "uranus" else 0)
        out.append(text(cx, ly, nm, 17, "#FFFFFF", 800, "middle"))
        out.append(text(cx, ly + 22, f"r {rr}" + (f" · {note}" if note else ""), 14, C["sub"], 600, "middle"))
    return "".join(out)


def lock_rule(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 40, "锁定态（四颗统一，沿用木星）", 24, "#FFFFFF", 800))
    lines = ["星体压暗约 22%，原色存属性 LockedColor / LockedT / LockedSize",
             "紫色 ForceField 护盾 + 六边形纹 + 虚线外圈 + 锁",
             "标签在星球下方：名称 + 所需 Δv；轨道虚线改淡紫，不显示门",
             "特性特效只留最外一层、35% 透明，隔着护盾当预告（木星起）",
             "解锁：护盾闪烁 → 裂纹 → 碎成光点 → 恢复全彩 → 特效全开"]
    ty = y + 72
    for l in lines:
        out.append(f'<circle cx="{x+28}" cy="{ty-6}" r="4" fill="#B98CFF"/>')
        out.append(text(x + 42, ty, l, 17, "#DCD8FF", 600))
        ty += 27
    return "".join(out)

# ---------------------------------------------------------------- 底部：四星特性特效拆解
FX_INFO = [
    ("jupiter", "③ 木星 · 风暴与极光", "现有模型 + 新特效", 104,
     [("大红斑旋涡", "斑上一层旋涡贴图慢转，约 20 s 一圈"),
      ("两极极光", "绿紫光环 + 向上光帘，呼吸式明暗"),
      ("云带对流", "相邻云带反向滚动（贴图 UV 滚动）"),
      ("雷暴闪电", "背光面随机闪白光，3–5 s 一次")],
     "Decal 旋转 · Beam 光帘 · 贴图滚动 · PointLight 闪烁"),
    ("saturn", "④ 土星 · 冰环与六边形", "环最宽、最亮", 66,
     [("环带冰粒", "白色光点沿环流转，近亮远暗"),
      ("环面亮弧", "一道亮弧沿环扫过，约 6 s 一圈"),
      ("北极六边形", "极区青色六边形风暴，缓慢自转"),
      ("星芒点缀", "环上偶尔闪出四角星芒")],
     "环上 2 个 ParticleEmitter · Beam 亮弧 · 六边形 Decal"),
    ("uranus", "⑤ 天王星 · 侧躺的冰巨星", "最冷的星", 80,
     [("冰晶飘雪", "六角冰晶在星球周围缓慢飘落"),
      ("寒雾外壳", "一圈淡青雾气光晕，轻微起伏"),
      ("竖环亮段", "竖直细环上两段亮光绕星转动"),
      ("冰面闪光", "星面随机冒出细小冰晶反光")],
     "球形 ParticleEmitter · 半透明外壳球 · Beam 亮段"),
    ("neptune", "⑥ 海王星 · 最强风暴", "风速全太阳系第一", 92,
     [("超音速风带", "白色风痕带箭头高速绕星"),
      ("大暗斑旋涡", "暗斑卷成旋涡，边上白色高云"),
      ("深蓝脉冲", "外圈蓝光一圈圈向外扩散"),
      ("海卫一逆行", "小卫星反方向绕行（彩蛋）")],
     "Trail 风痕 · Decal 旋涡 · 扩散环 · 小卫星模型"),
]


def fx_band(x0, y0):
    out = [f'<rect x="0" y="{y0}" width="{W}" height="{H-y0}" fill="#0B0925"/>',
           f'<line x1="28" y1="{y0+2}" x2="{W-28}" y2="{y0+2}" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(32, y0 + 56, "星球特性特效 · 木星起（M5 / F1）", 34, "#FFFFFF", 900))
    out.append(text(640, y0 + 54, "每颗星 4 层：解锁演出最后一步全部打开；锁定时只留最外一层 35% 透明当预告", 19, C["sub"], 600))
    pw, ph, gap = (W - 56 - 3 * 16) / 4, H - y0 - 104, 16
    for i, (kind, title, sub, rr, layers, how) in enumerate(FX_INFO):
        px, py = 28 + i * (pw + gap), y0 + 82
        out.append(f'<rect x="{px:.1f}" y="{py}" width="{pw:.1f}" height="{ph}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>')
        out.append(text(px + 22, py + 42, title, 26, "#FFFFFF", 800))
        out.append(text(px + pw - 20, py + 41, sub, 16, C["sub"], 700, "end"))
        cid = nid("fxclip")
        out.append(f'<clipPath id="{cid}"><rect x="{px+8:.1f}" y="{py+56}" width="{pw-16:.1f}" height="318" rx="14"/></clipPath>')
        out.append(f'<g clip-path="url(#{cid})"><rect x="{px+8:.1f}" y="{py+56}" width="{pw-16:.1f}" height="318" rx="14" fill="#100D2E"/>')
        out.append(f'<g transform="translate({px+8:.1f} {py+56})">' + stars(int(pw - 16), 318, 40, 20 + i) + "</g>")
        out.append(planet(kind, px + pw / 2, py + 56 + 162, rr, orbit=False, halo=True, fx=True))
        out.append("</g>")
        ty = py + 410
        for k, (nm, desc) in enumerate(layers):
            out.append(f'<circle cx="{px+34:.1f}" cy="{ty-7}" r="12" fill="#2A2466" stroke="#7C74C9" stroke-width="1.5"/>')
            out.append(text(px + 34, ty - 1, str(k + 1), 15, "#FFFFFF", 800, "middle"))
            out.append(text(px + 56, ty, nm, 18, "#FFD84A", 800))
            out.append(text(px + 56 + len(nm) * 18 + 12, ty, desc, 16, "#DCD8FF", 600))
            ty += 34
        out.append(text(px + 22, py + ph - 22, "做法：" + how, 14, "#8C86BE", 700))
    return "".join(out)


def build():
    defs = [glow_filters(), shade_defs(),
            '<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#090726"/>'
            '<stop offset="0.55" stop-color="#1E1352"/><stop offset="1" stop-color="#3B2477"/></linearGradient>',
            '<linearGradient id="auroraUp" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#6CFFB0" stop-opacity="0.85"/>'
            '<stop offset="0.55" stop-color="#9A7CFF" stop-opacity="0.45"/><stop offset="1" stop-color="#B47CFF" stop-opacity="0"/></linearGradient>']
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>', main_view()]
    RX = 1570
    body.append(text(RX + 4, 62, "A-B4 · 太阳系六星", 40, "#FFFFFF", 900))
    body.append(text(RX + 6, 98, "M2 原画 · 对应 M5 新星球、S4 太空布局、F1 解锁演出", 19, C["sub"], 600))
    cw, ch = 396, 418
    for i, (kind, nm, sub, notes, sw) in enumerate(CARDS):
        cx = RX + (i % 2) * (cw + 16)
        cy = 122 + (i // 2) * (ch + 16)
        body.append(card(cx, cy, cw, ch, kind, nm, sub, notes, sw))
    body.append(size_strip(RX, 122 + 2 * (ch + 16), 808, 276))
    body.append(lock_rule(RX - 1540 + 28, 0, 0, 0) if False else "")
    # 锁定规则放在主画面左下角的浮层
    body.append(lock_rule(RX, 122 + 2 * (ch + 16) + 276 + 16, 808, 1500 - (122 + 2 * (ch + 16) + 276 + 16) - 24))
    body.append(fx_band(0, MH))
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{"".join(defs)}</defs>{"".join(body)}</svg>'
    return svg


if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / "A-B4_太阳系六星.png"
    render(build(), W, H, str(out))
    print(out)
