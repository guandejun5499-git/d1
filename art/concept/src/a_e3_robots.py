"""A-E3 维修机器人 16 款 + 3 个蛋。
常规 12 款 = 月球蛋 / 木星蛋 / 海王星蛋 × 普通 / 稀有 / 史诗 / 传说；限定 3 款（Robux）；活动 1 款「鲲宝」。
加成数值取自经济数值表 v3 第 6 节；名字为美术提案，待用户确认。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from common import *

W, H = 2400, 1500
RAR = {"普通": "#B8C2D1", "稀有": "#2F8CFF", "史诗": "#A45CFF", "传说": "#FF9A2E", "限定": "#FFC53D", "活动": "#4FD8FF"}
uid = [0]


def nid(p):
    uid[0] += 1
    return f"{p}{uid[0]}"


def pts(seq):
    return " L".join(f"{a:.1f},{b:.1f}" for a, b in seq)


def star4(x, y, r, col, op=1.0):
    k = 0.26
    return (f'<path d="M{x:.1f},{y-r:.1f} L{x+r*k:.1f},{y-r*k:.1f} L{x+r:.1f},{y:.1f} L{x+r*k:.1f},{y+r*k:.1f} '
            f'L{x:.1f},{y+r:.1f} L{x-r*k:.1f},{y+r*k:.1f} L{x-r:.1f},{y:.1f} L{x-r*k:.1f},{y-r*k:.1f} Z" fill="{col}" opacity="{op:.2f}"/>')


TOP = {"round": -1.0, "capsule": -1.15, "box": -0.95, "pod": -0.85, "dome": -1.0}
BOT = {"round": 1.0, "capsule": 1.05, "box": 0.95, "pod": 0.85, "dome": 0.95}


def body_path(P, u, shape):
    if shape == "round":
        c = P(0, 0)
        return f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{u:.1f}"/>', ("circle", c, u)
    if shape == "capsule":
        a = P(-0.85, -1.15)
        return f'<rect x="{a[0]:.1f}" y="{a[1]:.1f}" width="{1.7*u:.1f}" height="{2.2*u:.1f}" rx="{0.85*u:.1f}"/>', None
    if shape == "box":
        a = P(-1, -0.95)
        return f'<rect x="{a[0]:.1f}" y="{a[1]:.1f}" width="{2*u:.1f}" height="{1.9*u:.1f}" rx="{0.42*u:.1f}"/>', None
    if shape == "pod":
        c = P(0, 0)
        return f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{1.25*u:.1f}" ry="{0.85*u:.1f}"/>', None
    a, b = P(-1, 0.6), P(1, 0.6)
    return (f'<path d="M{a[0]:.1f},{a[1]:.1f} L{a[0]:.1f},{P(0,0)[1]:.1f} A{u:.1f},{u:.1f} 0 0 1 {b[0]:.1f},{P(0,0)[1]:.1f} L{b[0]:.1f},{b[1]:.1f} '
            f'Q{b[0]:.1f},{P(0,0.95)[1]:.1f} {P(0.6,0.95)[0]:.1f},{P(0,0.95)[1]:.1f} L{P(-0.6,0.95)[0]:.1f},{P(0,0.95)[1]:.1f} Q{a[0]:.1f},{P(0,0.95)[1]:.1f} {a[0]:.1f},{a[1]:.1f} Z"/>'), None


def shape_el(svg_el, fill, extra=""):
    # 把 body_path 返回的元素换上 fill
    return svg_el.replace("/>", f' fill="{fill}" {extra}/>', 1)


def tool(P, u, kind, c2, c3):
    hx, hy = 1.6, 0.25
    o = []
    h = P(hx, hy)
    if kind == "wrench":
        a, b = P(hx - 0.05, hy + 0.05), P(hx + 0.55, hy - 0.55)
        o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="#9AA3B5" stroke-width="{0.16*u:.1f}" stroke-linecap="round"/>')
        o.append(f'<circle cx="{b[0]:.1f}" cy="{b[1]:.1f}" r="{0.2*u:.1f}" fill="#9AA3B5"/><circle cx="{b[0]+0.08*u:.1f}" cy="{b[1]-0.08*u:.1f}" r="{0.1*u:.1f}" fill="#14112F"/>')
    elif kind == "hammer":
        a, b = P(hx, hy + 0.1), P(hx + 0.35, hy - 0.6)
        o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="#8A6248" stroke-width="{0.12*u:.1f}" stroke-linecap="round"/>')
        o.append(f'<rect x="{b[0]-0.28*u:.1f}" y="{b[1]-0.16*u:.1f}" width="{0.56*u:.1f}" height="{0.3*u:.1f}" rx="{0.06*u:.1f}" fill="{c2}" transform="rotate(-25 {b[0]:.1f} {b[1]:.1f})"/>')
    elif kind == "torch":
        a, b = P(hx, hy), P(hx + 0.5, hy - 0.15)
        o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="#4A5070" stroke-width="{0.18*u:.1f}" stroke-linecap="round"/>')
        o.append(f'<path d="M{b[0]:.1f},{b[1]-0.1*u:.1f} L{b[0]+0.55*u:.1f},{b[1]+0.02*u:.1f} L{b[0]:.1f},{b[1]+0.1*u:.1f} Z" fill="{c3}" filter="url(#glowS)"/>')
        for k in range(4):
            o.append(star4(b[0] + (0.6 + 0.12 * k) * u, b[1] - (0.2 - 0.14 * k) * u, 0.07 * u, "#FFF6C8"))
    elif kind == "claw":
        for sg, (x, y) in ((1, (hx, hy)), (-1, (-hx, hy))):
            q = P(x, y)
            o.append(f'<path d="M{q[0]:.1f},{q[1]:.1f} q{sg*0.45*u:.1f},{-0.45*u:.1f} {sg*0.15*u:.1f},{-0.75*u:.1f}" fill="none" stroke="{c2}" stroke-width="{0.16*u:.1f}" stroke-linecap="round"/>')
            o.append(f'<path d="M{q[0]:.1f},{q[1]:.1f} q{sg*0.55*u:.1f},{-0.05*u:.1f} {sg*0.6*u:.1f},{-0.45*u:.1f}" fill="none" stroke="{c2}" stroke-width="{0.16*u:.1f}" stroke-linecap="round"/>')
    elif kind in ("lens", "beam"):
        w0, w1 = (0.12, 0.45) if kind == "lens" else (0.15, 0.7)
        a = P(hx + 0.15, hy)
        b0, b1 = P(hx + 1.25, hy + 0.55 - w1), P(hx + 1.25, hy + 0.55 + w1)
        o.append(f'<path d="M{a[0]:.1f},{a[1]-w0*u:.1f} L{b0[0]:.1f},{b0[1]:.1f} L{b1[0]:.1f},{b1[1]:.1f} L{a[0]:.1f},{a[1]+w0*u:.1f} Z" fill="{c3}" opacity="0.35"/>')
        o.append(f'<circle cx="{a[0]:.1f}" cy="{a[1]:.1f}" r="{0.17*u:.1f}" fill="{c2}" stroke="#FFFFFF" stroke-width="1.5"/>')
        if kind == "beam":
            for k in range(3):
                o.append(star4(b0[0] - 0.2 * u * k, b0[1] + (0.4 + 0.3 * k) * u, 0.09 * u, "#FFFFFF"))
    elif kind == "spark":
        q = P(hx + 0.3, hy - 0.2)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.26*u:.1f}" fill="{c3}" filter="url(#glowS)"/>')
        o.append(f'<path d="M{q[0]+0.2*u:.1f},{q[1]-0.3*u:.1f} l{0.25*u:.1f},{-0.2*u:.1f} l{-0.1*u:.1f},{0.2*u:.1f} l{0.3*u:.1f},{-0.15*u:.1f}" fill="none" stroke="#FFFFFF" stroke-width="2"/>')
    elif kind == "trident":
        a, b = P(hx + 0.1, hy + 0.9), P(hx + 0.1, hy - 1.5)
        o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="#FFC53D" stroke-width="{0.1*u:.1f}"/>')
        for dx in (-0.25, 0, 0.25):
            t0, t1 = P(hx + 0.1 + dx, hy - 1.45), P(hx + 0.1 + dx, hy - 1.85 - (0.12 if dx == 0 else 0))
            o.append(f'<line x1="{t0[0]:.1f}" y1="{t0[1]:.1f}" x2="{t1[0]:.1f}" y2="{t1[1]:.1f}" stroke="{c3}" stroke-width="{0.09*u:.1f}" stroke-linecap="round" filter="url(#glowS)"/>')
        o.append(f'<line x1="{P(hx-0.17,hy-1.45)[0]:.1f}" y1="{P(0,hy-1.45)[1]:.1f}" x2="{P(hx+0.37,hy-1.45)[0]:.1f}" y2="{P(0,hy-1.45)[1]:.1f}" stroke="#FFC53D" stroke-width="{0.09*u:.1f}"/>')
        tp = P(hx + 0.1, hy - 1.75)
        o.append(f'<circle cx="{tp[0]:.1f}" cy="{tp[1]:.1f}" r="{0.45*u:.1f}" fill="{c3}" opacity="0.45" filter="url(#blur8)"/>')
        o.append(star4(tp[0], tp[1] - 0.15 * u, 0.3 * u, "#FFFFFF"))
    elif kind == "spray":
        a = P(hx + 0.35, hy - 0.05)
        o.append(f'<rect x="{h[0]:.1f}" y="{h[1]-0.12*u:.1f}" width="{0.4*u:.1f}" height="{0.24*u:.1f}" rx="{0.06*u:.1f}" fill="{c2}"/>')
        for k in range(7):
            o.append(f'<circle cx="{a[0]+(0.3+0.12*k)*u:.1f}" cy="{a[1]+math.sin(k)*0.15*u:.1f}" r="{(0.08+0.02*k)*u:.1f}" fill="#FFFFFF" opacity="{0.8-0.1*k:.2f}"/>')
    return "".join(o)


def robot(cx, cy, u, sp):
    P = lambda x, y: (cx + x * u, cy + y * u)
    shape, c1, c2, c3 = sp["body"], sp["c1"], sp["c2"], sp["c3"]
    ex = sp.get("extras", [])
    top, bot = TOP[shape], BOT[shape]
    o = []
    if "aura" in ex:
        c = P(0, 0)
        o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{1.9*u:.1f}" fill="{c3}" opacity="0.28" filter="url(#blur30)"/>')
        for k, (x, y) in enumerate(((-1.7, -1.3), (1.9, -1.5), (-1.9, 0.9), (2.1, 1.1), (0.2, -2.3))):
            q = P(x, y)
            o.append(star4(q[0], q[1], (0.14 if k % 2 else 0.1) * u, "#FFF6C8", 0.95))
    if "aura_s" in ex:
        c = P(0, 0)
        o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{1.45*u:.1f}" fill="{c3}" opacity="0.2" filter="url(#blur8)"/>')
        for x, y in ((-1.5, -1.1), (1.6, -1.2)):
            q = P(x, y)
            o.append(star4(q[0], q[1], 0.09 * u, "#FFF6C8", 0.8))
    if "aura_big" in ex:
        c = P(0, 0)
        o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{2.4*u:.1f}" fill="{c3}" opacity="0.32" filter="url(#blur30)"/>')
        o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{2.05*u:.1f}" fill="none" stroke="{c3}" stroke-width="2" stroke-dasharray="3 9" opacity="0.7"/>')
        for k in range(10):
            a = 2 * math.pi * k / 10 + 0.3
            q = (c[0] + math.cos(a) * 2.2 * u, c[1] + math.sin(a) * 2.2 * u)
            o.append(star4(q[0], q[1], (0.15 if k % 2 else 0.09) * u, "#FFFFFF", 0.95))
    if "storm" in ex:  # 木星大红斑风暴旋涡（背后慢转）
        c = P(0, 0.05)
        for k, (col, w, op) in enumerate((("#FF6B3D", 0.16, 0.75), ("#FFB347", 0.09, 0.85))):
            seq = []
            for i in range(90):
                t = i / 89 * 5.2 * math.pi + k * 0.9
                rr = (0.35 + 1.65 * i / 89) * u
                seq.append((c[0] + math.cos(t) * rr * 1.15, c[1] + math.sin(t) * rr * 0.85))
            o.append(f'<path d="M{pts(seq)}" fill="none" stroke="{col}" stroke-width="{w*u:.1f}" stroke-linecap="round" opacity="{op}" filter="url(#glowS)"/>')
        o.append(f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{2.1*u:.1f}" ry="{1.6*u:.1f}" fill="#C4493A" opacity="0.18" filter="url(#blur8)"/>')
    if "ice_wings" in ex:  # 冰晶翼：每侧 5 片晶刺扇形展开
        for sg in (-1, 1):
            for k, (ang, ln) in enumerate(((-62, 1.2), (-35, 1.7), (-8, 1.9), (18, 1.55), (42, 1.1))):
                a = math.radians(ang)
                b0 = P(sg * 0.7, -0.15)
                dx, dy = sg * math.cos(a), math.sin(a)
                tip = (b0[0] + dx * ln * u * 1.15, b0[1] + dy * ln * u)
                nx, ny = -dy, dx
                wdt = 0.2 * u
                mid = (b0[0] + dx * ln * u * 0.62, b0[1] + dy * ln * u * 0.55)
                o.append(f'<path d="M{b0[0]:.1f},{b0[1]:.1f} L{mid[0]+nx*wdt:.1f},{mid[1]+ny*wdt:.1f} L{tip[0]:.1f},{tip[1]:.1f} L{mid[0]-nx*wdt:.1f},{mid[1]-ny*wdt:.1f} Z" '
                         f'fill="url(#iceShard)" stroke="#E6FBFF" stroke-width="1.5" filter="url(#glowS)"/>')
    if "cape" in ex:  # 海浪披风
        a, b = P(-0.75, -0.35), P(0.75, -0.35)
        d = (f"M{a[0]:.1f},{a[1]:.1f} C{P(-1.6,0.4)[0]:.1f},{P(0,0.4)[1]:.1f} {P(-1.9,1.3)[0]:.1f},{P(0,1.3)[1]:.1f} {P(-1.3,1.9)[0]:.1f},{P(0,1.9)[1]:.1f} "
             f"Q{P(-0.6,1.55)[0]:.1f},{P(0,1.55)[1]:.1f} {P(0,1.95)[0]:.1f},{P(0,1.95)[1]:.1f} Q{P(0.6,1.55)[0]:.1f},{P(0,1.55)[1]:.1f} {P(1.3,1.9)[0]:.1f},{P(0,1.9)[1]:.1f} "
             f"C{P(1.9,1.3)[0]:.1f},{P(0,1.3)[1]:.1f} {P(1.6,0.4)[0]:.1f},{P(0,0.4)[1]:.1f} {b[0]:.1f},{b[1]:.1f} Z")
        o.append(f'<path d="{d}" fill="url(#capeG)" opacity="0.92"/>')
        for k in range(3):
            q = P(-1.1 + k * 1.1, 1.65 + (0.1 if k == 1 else 0))
            o.append(f'<path d="M{q[0]-0.25*u:.1f},{q[1]:.1f} q{0.12*u:.1f},{-0.15*u:.1f} {0.25*u:.1f},0 t{0.25*u:.1f},0" fill="none" stroke="#DFF6FF" stroke-width="2" opacity="0.8"/>')
    if "vortex" in ex:  # 冰环后半
        c = P(0, 0.05)
        for rot, rx in ((-18, 1.9), (22, 1.7)):
            o.append(f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{rx*u:.1f}" ry="{0.4*u:.1f}" fill="none" stroke="{c3}" stroke-width="{0.08*u:.1f}" opacity="0.45" transform="rotate({rot} {c[0]:.1f} {c[1]:.1f})"/>')
    if "glow" in ex:
        c = P(0, 0)
        o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{1.6*u:.1f}" fill="{c2}" opacity="0.22" filter="url(#blur8)"/>')
    # 拖尾（跟随时）
    tr = sp.get("trail")
    if tr:
        a = P(-1.0, 0.35)
        col = "url(#trailRainbow)" if tr == "rainbow" else tr
        o.append(f'<path d="M{a[0]:.1f},{a[1]-0.25*u:.1f} L{a[0]-1.4*u:.1f},{a[1]+0.05*u:.1f} L{a[0]:.1f},{a[1]+0.25*u:.1f} Z" fill="{col}" opacity="0.55"/>')
    # 背后装饰
    if "wings_crescent" in ex:
        for sg in (-1, 1):
            q = P(sg * 1.35, -0.35)
            o.append(f'<path d="M{q[0]:.1f},{q[1]-0.95*u:.1f} A{0.95*u:.1f},{0.95*u:.1f} 0 1 {1 if sg>0 else 0} {q[0]:.1f},{q[1]+0.95*u:.1f} '
                     f'A{0.7*u:.1f},{0.95*u:.1f} 0 1 {0 if sg>0 else 1} {q[0]:.1f},{q[1]-0.95*u:.1f} Z" fill="{c2}" stroke="#FFF4C2" stroke-width="2" filter="url(#glowS)"/>')
    if "wings_pixel" in ex:
        for sg in (-1, 1):
            for i, (x, y) in enumerate(((1.1, -0.6), (1.4, -0.9), (1.7, -1.2), (1.4, -0.6), (1.7, -0.9), (1.7, -0.6), (2.0, -1.2))):
                q = P(sg * x, y)
                o.append(f'<rect x="{q[0]-0.15*u:.1f}" y="{q[1]-0.15*u:.1f}" width="{0.3*u:.1f}" height="{0.3*u:.1f}" fill="{c2 if i % 2 else c3}"/>')
    if "tail" in ex:
        a = P(-1.15, 0.1)
        o.append(f'<path d="M{a[0]:.1f},{a[1]:.1f} Q{a[0]-0.7*u:.1f},{a[1]-0.1*u:.1f} {a[0]-0.9*u:.1f},{a[1]-0.6*u:.1f} Q{a[0]-0.75*u:.1f},{a[1]:.1f} {a[0]-1.0*u:.1f},{a[1]+0.45*u:.1f} Q{a[0]-0.5*u:.1f},{a[1]+0.2*u:.1f} {a[0]:.1f},{a[1]+0.35*u:.1f} Z" fill="{c2}" opacity="0.9"/>')
    if "ring" in ex:
        c = P(0, 0.05)
        o.append(f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{1.75*u:.1f}" ry="{0.38*u:.1f}" fill="none" stroke="{c2}" stroke-width="{0.1*u:.1f}" opacity="0.5" transform="rotate(-12 {c[0]:.1f} {c[1]:.1f})"/>')
    # 悬浮推进
    b = P(0, bot - 0.05)
    o.append(f'<path d="M{b[0]-0.3*u:.1f},{b[1]:.1f} L{b[0]+0.3*u:.1f},{b[1]:.1f} L{b[0]+0.2*u:.1f},{b[1]+0.25*u:.1f} L{b[0]-0.2*u:.1f},{b[1]+0.25*u:.1f} Z" fill="#3A3F5A"/>')
    o.append(f'<path d="M{b[0]-0.17*u:.1f},{b[1]+0.25*u:.1f} Q{b[0]:.1f},{b[1]+1.0*u:.1f} {b[0]+0.17*u:.1f},{b[1]+0.25*u:.1f} Z" fill="{c3}" opacity="0.85" filter="url(#glowS)"/>')
    # 耳朵（身后）
    ears = sp.get("ears")
    if ears == "bunny":
        for sg in (-1, 1):
            q = P(sg * 0.42, top - 0.55)
            o.append(f'<ellipse cx="{q[0]:.1f}" cy="{q[1]:.1f}" rx="{0.2*u:.1f}" ry="{0.62*u:.1f}" fill="{c1}" stroke="#C9CFDC" stroke-width="1.5" transform="rotate({sg*12} {q[0]:.1f} {q[1]:.1f})"/>')
            o.append(f'<ellipse cx="{q[0]:.1f}" cy="{q[1]:.1f}" rx="{0.09*u:.1f}" ry="{0.42*u:.1f}" fill="{c2}" transform="rotate({sg*12} {q[0]:.1f} {q[1]:.1f})"/>')
    elif ears == "cat":
        for sg in (-1, 1):
            o.append(f'<path d="M{P(sg*0.25,top+0.15)[0]:.1f},{P(0,top+0.15)[1]:.1f} L{P(sg*0.7,top-0.55)[0]:.1f},{P(0,top-0.55)[1]:.1f} L{P(sg*0.9,top+0.35)[0]:.1f},{P(0,top+0.35)[1]:.1f} Z" fill="{c1}" stroke="{c2}" stroke-width="2.5" filter="url(#glowS)"/>')
    elif ears == "fin":
        for sg in (-1, 1):
            o.append(f'<path d="M{P(sg*0.7,-0.5)[0]:.1f},{P(0,-0.5)[1]:.1f} L{P(sg*1.45,-1.0)[0]:.1f},{P(0,-1.0)[1]:.1f} L{P(sg*0.95,-0.05)[0]:.1f},{P(0,-0.05)[1]:.1f} Z" fill="{c2}"/>')
    if "horns" in ex:
        for sg in (-1, 1):
            for k in range(3):
                q = P(sg * (0.5 + 0.12 * k), top - 0.15 - 0.22 * k)
                o.append(f'<rect x="{q[0]-0.12*u:.1f}" y="{q[1]-0.12*u:.1f}" width="{0.24*u:.1f}" height="{0.24*u:.1f}" fill="{c2}"/>')
    # 天线
    ant = sp.get("antenna")
    t = P(0, top)
    if ant in ("ball", "propeller"):
        o.append(f'<line x1="{t[0]:.1f}" y1="{t[1]:.1f}" x2="{t[0]:.1f}" y2="{t[1]-0.45*u:.1f}" stroke="#9AA3B5" stroke-width="{0.08*u:.1f}"/>')
        if ant == "ball":
            o.append(f'<circle cx="{t[0]:.1f}" cy="{t[1]-0.52*u:.1f}" r="{0.14*u:.1f}" fill="{c3}" filter="url(#glowS)"/>')
        else:
            for sg in (-1, 1):
                o.append(f'<ellipse cx="{t[0]+sg*0.4*u:.1f}" cy="{t[1]-0.48*u:.1f}" rx="{0.4*u:.1f}" ry="{0.09*u:.1f}" fill="{c2}"/>')
            o.append(f'<circle cx="{t[0]:.1f}" cy="{t[1]-0.48*u:.1f}" r="{0.08*u:.1f}" fill="#3A3F5A"/>')
    elif ant == "crescent":
        q = (t[0], t[1] - 0.5 * u)
        o.append(f'<path d="M{q[0]-0.1*u:.1f},{q[1]-0.38*u:.1f} A{0.38*u:.1f},{0.38*u:.1f} 0 1 0 {q[0]-0.1*u:.1f},{q[1]+0.38*u:.1f} A{0.28*u:.1f},{0.38*u:.1f} 0 1 1 {q[0]-0.1*u:.1f},{q[1]-0.38*u:.1f} Z" fill="#FFE27A" filter="url(#glowS)"/>')
    elif ant == "crown":
        cr = [P(-0.5, top + 0.1), P(-0.5, top - 0.35), P(-0.25, top - 0.15), P(0, top - 0.5), P(0.25, top - 0.15), P(0.5, top - 0.35), P(0.5, top + 0.1)]
        o.append(f'<path d="M{pts(cr)} Z" fill="#FFD050" stroke="#A8650F" stroke-width="1.5"/>')
    elif ant == "ice_crown":
        for dx, hh, rot in ((-0.55, 0.5, -28), (-0.28, 0.8, -14), (0, 1.15, 0), (0.28, 0.8, 14), (0.55, 0.5, 28)):
            q = P(dx, top + 0.12)
            o.append(f'<path d="M{q[0]-0.12*u:.1f},{q[1]:.1f} L{q[0]:.1f},{q[1]-hh*u:.1f} L{q[0]+0.12*u:.1f},{q[1]:.1f} Z" fill="url(#iceShard)" stroke="#FFFFFF" stroke-width="1.5" transform="rotate({rot} {q[0]:.1f} {q[1]:.1f})" filter="url(#glowS)"/>')
        q = P(0, top - 0.1)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.13*u:.1f}" fill="#FFC53D" stroke="#FFFFFF" stroke-width="1.5"/>')
    elif ant == "ice":
        for dx, hh, rot in ((-0.3, 0.55, -18), (0, 0.8, 0), (0.3, 0.55, 18)):
            q = P(dx, top + 0.1)
            o.append(f'<path d="M{q[0]-0.1*u:.1f},{q[1]:.1f} L{q[0]:.1f},{q[1]-hh*u:.1f} L{q[0]+0.1*u:.1f},{q[1]:.1f} Z" fill="#DFF6FF" stroke="{c3}" stroke-width="1.5" transform="rotate({rot} {q[0]:.1f} {q[1]:.1f})"/>')
    # 左臂（右臂由工具接上）
    for sg in (-1, 1):
        a, b = P(sg * 0.95, 0.15), P(sg * 1.5, 0.3 if sg > 0 else 0.45)
        o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="#4A5070" stroke-width="{0.14*u:.1f}" stroke-linecap="round"/>')
        o.append(f'<circle cx="{b[0]:.1f}" cy="{b[1]:.1f}" r="{0.15*u:.1f}" fill="{c2}"/>')
    # 身体
    el, _ = body_path(P, u, shape)
    cid = nid("bd")
    o.append(f'<clipPath id="{cid}">{el}</clipPath>')
    if "nebula" in ex:
        o.append(shape_el(el, "url(#nebulaBody)", 'opacity="0.92"'))
    else:
        o.append(shape_el(el, c1))
    g = [f'<g clip-path="url(#{cid})">']
    if "stripes" in ex:
        for k, yy in enumerate((-0.7, -0.15, 0.45)):
            q = P(-2, yy)
            g.append(f'<rect x="{q[0]:.1f}" y="{q[1]:.1f}" width="{4*u:.1f}" height="{0.22*u:.1f}" fill="{c2}" opacity="{0.55 if k % 2 else 0.8}"/>')
    if "craters" in ex:
        rng = random.Random(len(sp["name"]))
        for _ in range(5):
            q = P(rng.uniform(-0.8, 0.8), rng.uniform(0.15, 0.8))
            g.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{rng.uniform(0.07,0.14)*u:.1f}" fill="#000" opacity="0.12"/>')
    if "nebula" in ex:
        rng = random.Random(8)
        for _ in range(12):
            q = P(rng.uniform(-1.1, 1.1), rng.uniform(-0.7, 0.7))
            g.append(star4(q[0], q[1], rng.uniform(0.05, 0.11) * u, "#FFFFFF", rng.uniform(0.5, 1)))
    if "gold" in ex:
        q = P(-0.55, -0.55)
        g.append(f'<ellipse cx="{q[0]:.1f}" cy="{q[1]:.1f}" rx="{0.3*u:.1f}" ry="{0.15*u:.1f}" fill="#FFFFFF" opacity="0.55" transform="rotate(-35 {q[0]:.1f} {q[1]:.1f})"/>')
    g.append(shape_el(el, "url(#botShade)"))
    g.append("</g>")
    o += g
    if "neon" in ex:
        o.append(shape_el(el, "none", f'stroke="{c2}" stroke-width="{0.07*u:.1f}" filter="url(#glowS)"'))
    else:
        o.append(shape_el(el, "none", 'stroke="#14112F" stroke-opacity="0.25" stroke-width="2"'))
    # 身前腰带
    if shape in ("capsule", "box", "round"):
        q0, q1 = P(-0.95 if shape != "capsule" else -0.85, 0.42), P(0.95 if shape != "capsule" else 0.85, 0.42)
        o.append(f'<line x1="{q0[0]+0.1*u:.1f}" y1="{q0[1]:.1f}" x2="{q1[0]-0.1*u:.1f}" y2="{q1[1]:.1f}" stroke="{c2}" stroke-width="{0.12*u:.1f}" stroke-linecap="round" opacity="0.9"/>')
    # 脸
    face = sp.get("face", "visor")
    fy = -0.2 if shape != "pod" else -0.08
    if face == "visor":
        a = P(-0.7, fy - 0.3)
        o.append(f'<rect x="{a[0]:.1f}" y="{a[1]:.1f}" width="{1.4*u:.1f}" height="{0.58*u:.1f}" rx="{0.25*u:.1f}" fill="#14183A"/>')
        for sg in (-1, 1):
            q = P(sg * 0.3, fy)
            o.append(f'<ellipse cx="{q[0]:.1f}" cy="{q[1]:.1f}" rx="{0.12*u:.1f}" ry="{0.16*u:.1f}" fill="{sp.get("eye", c3)}" filter="url(#glowS)"/>')
    elif face == "screen":
        a = P(-0.62, fy - 0.33)
        o.append(f'<rect x="{a[0]:.1f}" y="{a[1]:.1f}" width="{1.24*u:.1f}" height="{0.66*u:.1f}" rx="{0.14*u:.1f}" fill="#14183A" stroke="{c2}" stroke-width="2"/>')
        for sg in (-1, 1):
            q = P(sg * 0.28, fy)
            o.append(f'<path d="M{q[0]-0.13*u:.1f},{q[1]+0.06*u:.1f} L{q[0]:.1f},{q[1]-0.08*u:.1f} L{q[0]+0.13*u:.1f},{q[1]+0.06*u:.1f}" fill="none" stroke="{c3}" stroke-width="{0.07*u:.1f}" stroke-linecap="round" filter="url(#glowS)"/>')
        m = P(0, fy + 0.18)
        o.append(f'<path d="M{m[0]-0.08*u:.1f},{m[1]:.1f} q{0.08*u:.1f},{0.08*u:.1f} {0.16*u:.1f},0" fill="none" stroke="{c3}" stroke-width="2"/>')
    elif face == "mono":
        q = P(0, fy)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.42*u:.1f}" fill="#14183A" stroke="{c2}" stroke-width="{0.08*u:.1f}"/>')
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.24*u:.1f}" fill="{sp.get("eye", c3)}" filter="url(#glowS)"/>')
        o.append(f'<circle cx="{q[0]-0.07*u:.1f}" cy="{q[1]-0.07*u:.1f}" r="{0.07*u:.1f}" fill="#FFFFFF"/>')
    elif face == "cute":
        for sg in (-1, 1):
            q = P(sg * 0.38, fy)
            o.append(f'<ellipse cx="{q[0]:.1f}" cy="{q[1]:.1f}" rx="{0.15*u:.1f}" ry="{0.2*u:.1f}" fill="#14183A"/>'
                     f'<circle cx="{q[0]-0.04*u:.1f}" cy="{q[1]-0.07*u:.1f}" r="{0.06*u:.1f}" fill="#FFFFFF"/>')
            b2 = P(sg * 0.62, fy + 0.25)
            o.append(f'<ellipse cx="{b2[0]:.1f}" cy="{b2[1]:.1f}" rx="{0.13*u:.1f}" ry="{0.07*u:.1f}" fill="#FF8AD8" opacity="0.7"/>')
    elif face == "pixel":
        for sg in (-1, 1):
            q = P(sg * 0.32, fy)
            o.append(f'<rect x="{q[0]-0.13*u:.1f}" y="{q[1]-0.13*u:.1f}" width="{0.26*u:.1f}" height="{0.26*u:.1f}" fill="#14183A"/>'
                     f'<rect x="{q[0]-0.06*u:.1f}" y="{q[1]-0.1*u:.1f}" width="{0.09*u:.1f}" height="{0.09*u:.1f}" fill="#FFFFFF"/>')
    # 前景装饰
    if "fins" in ex:
        for sg in (-1, 1):
            o.append(f'<path d="M{P(sg*1.15,0.0)[0]:.1f},{P(0,0.0)[1]:.1f} L{P(sg*1.55,0.45)[0]:.1f},{P(0,0.45)[1]:.1f} L{P(sg*1.05,0.45)[0]:.1f},{P(0,0.45)[1]:.1f} Z" fill="{c2}"/>')
    if "bubbles" in ex:
        for x, y, r in ((-0.8, -1.3, 0.12), (-0.55, -1.65, 0.08), (-1.0, -1.85, 0.06)):
            q = P(x, y)
            o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{r*u:.1f}" fill="none" stroke="#BFF6FF" stroke-width="1.5"/>')
    if "wind" in ex:
        for y in (-0.8, 0.0, 0.7):
            a = P(-2.1, y)
            o.append(f'<path d="M{a[0]:.1f},{a[1]:.1f} q{0.5*u:.1f},{-0.15*u:.1f} {0.9*u:.1f},0" fill="none" stroke="#DDE8FF" stroke-width="2.5" stroke-linecap="round" opacity="0.7"/>')
    if "moons" in ex:
        c = P(0, 0.1)
        o.append(f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{1.85*u:.1f}" ry="{0.45*u:.1f}" fill="none" stroke="#FFD050" stroke-width="1.5" stroke-dasharray="4 5" opacity="0.7"/>')
        for k, col in enumerate(("#E9D27A", "#F2EDE4", "#B8A68E", "#8C7A66")):
            tt = math.pi * (0.15 + 0.5 * k)
            q = (c[0] + 1.85 * u * math.cos(tt), c[1] + 0.45 * u * math.sin(tt))
            o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.15*u:.1f}" fill="{col}" stroke="#FFFFFF" stroke-opacity="0.5"/>')
    if "lightning" in ex:
        c = P(0, 0.1)
        mp = [(c[0] + 1.85 * u * math.cos(math.pi * (0.15 + 0.5 * k)), c[1] + 0.45 * u * math.sin(math.pi * (0.15 + 0.5 * k))) for k in range(4)]
        for a, b in ((mp[0], mp[1]), (mp[3], mp[0]), (mp[1], P(0.0, -0.1))):
            mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
            o.append(f'<path d="M{a[0]:.1f},{a[1]:.1f} L{mx+0.2*u:.1f},{my-0.25*u:.1f} L{mx-0.15*u:.1f},{my+0.05*u:.1f} L{b[0]:.1f},{b[1]:.1f}" fill="none" stroke="#FFF1B0" stroke-width="2.5" filter="url(#glowS)"/>')
    if "vortex" in ex:
        c = P(0, 0.05)
        for rot, rx in ((-18, 1.9), (22, 1.7)):
            seq = [(c[0] + rx * u * math.cos(t2), c[1] + 0.4 * u * math.sin(t2)) for t2 in [math.pi * i / 24 for i in range(25)]]
            o.append(f'<path d="M{pts(seq)}" fill="none" stroke="{c3}" stroke-width="{0.09*u:.1f}" transform="rotate({rot} {c[0]:.1f} {c[1]:.1f})" filter="url(#glowS)"/>')
    if "snow" in ex:
        rng = random.Random(31)
        for _ in range(9):
            q = P(rng.uniform(-2.3, 2.3), rng.uniform(-2.0, 1.8))
            r = rng.uniform(0.08, 0.14) * u
            o.append(f'<g stroke="#FFFFFF" stroke-width="1.6" opacity="0.9">' + "".join(
                f'<line x1="{q[0]-math.cos(a)*r:.1f}" y1="{q[1]-math.sin(a)*r:.1f}" x2="{q[0]+math.cos(a)*r:.1f}" y2="{q[1]+math.sin(a)*r:.1f}"/>' for a in (0, math.pi / 3, 2 * math.pi / 3)) + "</g>")
    if "ring" in ex:
        c = P(0, 0.05)
        seq = [(c[0] + 1.75 * u * math.cos(t2), c[1] + 0.38 * u * math.sin(t2)) for t2 in [math.pi * i / 24 for i in range(25)]]
        o.append(f'<path d="M{pts(seq)}" fill="none" stroke="{c2}" stroke-width="{0.1*u:.1f}" transform="rotate(-12 {c[0]:.1f} {c[1]:.1f})" filter="url(#glowS)"/>')
    o.append(tool(P, u, sp["tool"], c2, c3))
    return "".join(o)


# ---------------------------------------------------------------- 名单
ROWS = [
    ("moon", "月球蛋", "进游戏就有", "500", [
        dict(name="扳手豆", rar="普通", bonus="金币 +5%", body="round", c1="#E4E8F2", c2="#9AA3B5", c3="#7FD8FF", face="visor", antenna="ball", tool="wrench", extras=["craters"], rep="扳手拧紧"),
        dict(name="月兔修理员", rar="稀有", bonus="金币 +10%", body="capsule", c1="#F4F6FB", c2="#2F8CFF", c3="#7FD8FF", face="screen", ears="bunny", tool="hammer", extras=[], rep="小锤敲打", trail="#7FB8FF"),
        dict(name="环坑扫描仪", rar="史诗", bonus="金币 +15% · 幸运 +0.1x", body="pod", c1="#C9CFE0", c2="#A45CFF", c3="#D2A8FF", face="mono", tool="lens", extras=["craters", "ring", "glow"], rep="扫描光束", trail="#B46BFF"),
        dict(name="月辉骑士", rar="传说", bonus="金币 +25% · 幸运 +0.25x", body="capsule", c1="#FFFFFF", c2="#FFC53D", c3="#FFF4C2", face="visor", antenna="crescent", tool="beam", extras=["wings_crescent", "aura"], rep="月光光锥", trail="rainbow"),
    ]),
    ("jupiter", "木星蛋", "首次飞到木星", "10,000", [
        dict(name="条纹焊工", rar="普通", bonus="金币 +8%", body="round", c1="#E3C79F", c2="#B4703F", c3="#FF9A2E", face="visor", antenna="ball", tool="torch", extras=["stripes"], rep="焊枪点焊"),
        dict(name="风暴螺旋桨", rar="稀有", bonus="金币 +15%", body="box", c1="#F1DFC0", c2="#2F8CFF", c3="#7FD8FF", face="screen", antenna="propeller", tool="wrench", extras=["stripes"], rep="扳手拧紧", trail="#7FB8FF"),
        dict(name="红斑巨钳", rar="史诗", bonus="金币 +25% · 幸运 +0.2x", body="pod", c1="#D9B48A", c2="#A45CFF", c3="#FF8A5C", eye="#FF5E5E", face="mono", tool="claw", extras=["stripes", "glow"], rep="双钳夹合", trail="#B46BFF"),
        dict(name="木卫指挥官", rar="传说", bonus="金币 +40% · 幸运 +0.5x", body="dome", c1="#F6E6C8", c2="#FF9A2E", c3="#FFD050", face="visor", antenna="crown", tool="spark", extras=["storm", "stripes", "moons", "lightning", "aura"], rep="木卫之间放电焊接", trail="rainbow", scale=1.08),
    ]),
    ("neptune", "海王星蛋", "首次飞到海王星", "300,000", [
        dict(name="冰晶小锤", rar="普通", bonus="金币 +15%", body="round", c1="#7FA6FF", c2="#2F5BD8", c3="#BFE9FF", face="visor", antenna="ice", tool="hammer", extras=[], rep="冰锤敲打"),
        dict(name="深海潜修", rar="稀有", bonus="金币 +25%", body="pod", c1="#2F5BD8", c2="#FFC53D", c3="#7FF3FF", face="mono", tool="wrench", extras=["fins", "bubbles"], rep="扳手拧紧", trail="#7FB8FF"),
        dict(name="极风修补者", rar="史诗", bonus="金币 +40% · 幸运 +0.3x", body="capsule", c1="#3E6FE6", c2="#A45CFF", c3="#DDE8FF", face="screen", ears="fin", tool="spray", extras=["wind", "glow"], rep="修补喷雾", trail="#B46BFF"),
        dict(name="海王三叉", rar="传说", bonus="金币 +60% · 幸运 +0.75x", body="box", c1="#1E3FA8", c2="#FFC53D", c3="#9FF3FF", face="visor", antenna="ice_crown", tool="trident", extras=["aura_big", "ice_wings", "cape", "vortex", "snow"], rep="三叉戟召来冰潮修复", trail="rainbow", scale=1.12),
    ]),
]
SPECIAL = [
    dict(name="黄金工匠", rar="限定", bonus="同传说档 · R$", body="box", c1="#FFD050", c2="#A8650F", c3="#FFF4C2", face="visor", antenna="ball", tool="wrench", extras=["gold", "aura"], rep="金扳手", trail="rainbow"),
    dict(name="霓虹喵", rar="限定", bonus="同传说档 · R$", body="round", c1="#2A1A5E", c2="#FF5EC8", c3="#4FD8FF", face="screen", ears="cat", tool="spark", extras=["neon", "aura"], rep="猫爪电光", trail="rainbow"),
    dict(name="像素龙", rar="限定", bonus="同传说档 · R$", body="box", c1="#3BD85C", c2="#FFC53D", c3="#FF7A1A", face="pixel", tool="torch", extras=["wings_pixel", "horns", "aura"], rep="喷火焊接", trail="rainbow"),
    dict(name="鲲宝", rar="活动", bonus="金币 +50% · 幸运 +0.5x", body="pod", c1="#6C8CFF", c2="#C9A6FF", c3="#FFFFFF", face="cute", tool="beam", extras=["nebula", "tail", "aura"], rep="吐出光球修复", trail="#C9A6FF"),
]
EGG = {"moon": ("#E4E8F2", "银白 + 环形坑纹，裂成 5 片"), "jupiter": ("#D9B48A", "条带 + 红斑，裂成 6 片"), "neptune": ("#2F5BD8", "深蓝 + 冰晶，裂成 6 片冰壳")}


def egg(cx, cy, hgt, kind):
    wid = hgt * 0.74
    hh, ww = hgt, wid
    d = (f"M{cx:.1f},{cy-hh*0.55:.1f} C{cx+ww*0.62:.1f},{cy-hh*0.55:.1f} {cx+ww*0.55:.1f},{cy+hh*0.45:.1f} {cx:.1f},{cy+hh*0.45:.1f} "
         f"C{cx-ww*0.55:.1f},{cy+hh*0.45:.1f} {cx-ww*0.62:.1f},{cy-hh*0.55:.1f} {cx:.1f},{cy-hh*0.55:.1f} Z")
    cid = nid("egg")
    base = EGG[kind][0]
    o = [f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{hgt*0.6:.1f}" fill="{base}" opacity="0.25" filter="url(#blur30)"/>',
         f'<clipPath id="{cid}"><path d="{d}"/></clipPath><path d="{d}" fill="{base}"/>', f'<g clip-path="url(#{cid})">']
    if kind == "moon":
        rng = random.Random(5)
        for _ in range(9):
            x, y, r = cx + rng.uniform(-0.4, 0.4) * ww, cy + rng.uniform(-0.45, 0.4) * hh, rng.uniform(0.05, 0.11) * ww
            o.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="#C5CADA"/><circle cx="{x+r*0.15:.1f}" cy="{y+r*0.15:.1f}" r="{r*0.7:.1f}" fill="#A7AEC3"/>')
    elif kind == "jupiter":
        for yy, col, hgt2 in ((-0.38, "#9A6A48", 0.08), (-0.2, "#F1DFC0", 0.1), (-0.02, "#B4703F", 0.1), (0.15, "#EAD5B0", 0.1), (0.3, "#8A6248", 0.07)):
            o.append(f'<rect x="{cx-ww:.1f}" y="{cy+yy*hh:.1f}" width="{2*ww:.1f}" height="{hgt2*hh:.1f}" fill="{col}"/>')
        o.append(f'<ellipse cx="{cx+ww*0.16:.1f}" cy="{cy+0.2*hh:.1f}" rx="{ww*0.18:.1f}" ry="{hh*0.06:.1f}" fill="#C4493A"/>')
    else:
        rng = random.Random(9)
        for _ in range(8):
            x, y = cx + rng.uniform(-0.38, 0.38) * ww, cy + rng.uniform(-0.4, 0.35) * hh
            r = rng.uniform(0.06, 0.12) * ww
            o.append(f'<path d="M{x:.1f},{y-r*1.6:.1f} L{x+r*0.6:.1f},{y:.1f} L{x:.1f},{y+r*1.6:.1f} L{x-r*0.6:.1f},{y:.1f} Z" fill="#BFE9FF" opacity="0.85"/>')
        o.append(f'<ellipse cx="{cx+ww*0.12:.1f}" cy="{cy+0.12*hh:.1f}" rx="{ww*0.2:.1f}" ry="{hh*0.07:.1f}" fill="#16246A"/>')
    # 开蛋裂缝（虚线示意）
    zz = [(cx - ww * 0.6, cy - hh * 0.02), (cx - ww * 0.3, cy - hh * 0.1), (cx - ww * 0.1, cy + hh * 0.02), (cx + ww * 0.15, cy - hh * 0.12), (cx + ww * 0.35, cy), (cx + ww * 0.6, cy - hh * 0.08)]
    o.append(f'<path d="M{pts(zz)}" fill="none" stroke="#FFFFFF" stroke-width="2.5" stroke-dasharray="6 5" opacity="0.85"/>')
    o.append(f'<ellipse cx="{cx-ww*0.18:.1f}" cy="{cy-hh*0.22:.1f}" rx="{ww*0.1:.1f}" ry="{hh*0.14:.1f}" fill="#FFFFFF" opacity="0.4"/>')
    o.append(f'<rect x="{cx-ww:.1f}" y="{cy-hh:.1f}" width="{2*ww:.1f}" height="{2*hh:.1f}" fill="url(#eggShade)"/></g>')
    return "".join(o)


def card(x, y, w, h, sp, u):
    col = RAR[sp["rar"]]
    out = [f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="18" fill="#17133C" stroke="{col}" stroke-opacity="0.8" stroke-width="2.5"/>']
    lab = {"普通": "普通", "稀有": "稀有", "史诗": "史诗", "传说": "传说", "限定": "限定", "活动": "活动"}[sp["rar"]]
    cw = 30 + len(lab) * 17
    out.append(pill(x + 14, y + 14, cw, 28, col if sp["rar"] != "传说" else "url(#rainbowH)", None, 0, 1))
    out.append(text(x + 14 + cw / 2, y + 34, lab, 15, "#101326" if sp["rar"] in ("普通", "传说", "限定", "活动") else "#FFFFFF", 900, "middle"))
    out.append(text(x + w - 16, y + 36, sp["name"], 24 if w > 300 else 21, "#FFFFFF", 900, "end"))
    ay0, ay1 = y + 52, y + h - 70
    out.append(f'<rect x="{x+10:.1f}" y="{ay0:.1f}" width="{w-20:.1f}" height="{ay1-ay0:.1f}" rx="12" fill="#100D2E"/>')
    cid = nid("cc")
    out.append(f'<clipPath id="{cid}"><rect x="{x+10:.1f}" y="{ay0:.1f}" width="{w-20:.1f}" height="{ay1-ay0:.1f}" rx="12"/></clipPath><g clip-path="url(#{cid})">')
    uu = u * sp.get("scale", 1.0)
    out.append(robot(x + w / 2 - 0.1 * uu, (ay0 + ay1) / 2 - 0.05 * uu, uu, sp))
    out.append("</g>")
    out.append(text(x + 16, y + h - 42, sp["bonus"], 16, "#FFD84A", 800))
    out.append(text(x + 16, y + h - 16, "修理：" + sp["rep"], 15, "#DCD8FF", 600))
    return "".join(out)


def egg_panel(x, y, w, h, key, nm, unlock, price):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="18" fill="#1E1850" stroke="#7C74C9" stroke-width="2"/>']
    out.append(text(x + w / 2, y + 40, nm, 26, "#FFFFFF", 900, "middle"))
    out.append(egg(x + w / 2, y + 160, 150, key))
    out.append(text(x + w / 2, y + 278, unlock, 16, C["sub"], 700, "middle"))
    out.append(f'<circle cx="{x+w/2-48:.1f}" cy="{y+303}" r="9" fill="#FFC53D" stroke="#A26A00" stroke-width="2"/>')
    out.append(text(x + w / 2 - 34, y + 310, price, 20, "#FFD84A", 900))
    out.append(text(x + w / 2, y + 340, "单抽价 · 3 抽 ×3", 13, "#8C86BE", 700, "middle"))
    out.append(text(x + w / 2, y + 372, EGG[key][1], 13, "#DCD8FF", 600, "middle"))
    out.append(text(x + w / 2, y + 398, "60 / 28 / 10 / 2%", 14, "#DCD8FF", 700, "middle"))
    return "".join(out)


def rules(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 40, "通用规则（M2 / M3 / F5 / F6）", 22, "#FFFFFF", 800))
    items = [(C["cyan"], "体量", ["身高约 2.5 格（角色一半），20–60 件", "传说、限定更精细，带光晕和星芒"]),
             ("#7CF29A", "跟随", ["右后方悬浮、轻微上下浮动", "拖尾：普通无 · 稀有蓝 · 史诗紫 · 传说彩虹"]),
             ("#FFD27A", "修理 F6", ["坠毁时最好的那只飞到发射台", "约 2 秒，用卡片上写的工具修好"]),
             ("#D2A8FF", "开蛋 F5", ["蛋壳按虚线裂开成 5–6 片", "机器人飞出转一圈，按稀有度光柱"]),
             ("#FF9A2E", "传说递进", ["月球 < 木星 < 海王星：特效逐蛋加码", "月：月牙翼；木：风暴 + 电弧；海：冰翼 + 冰潮"]),
             ("#FF8AD8", "图鉴", ["卡底色按稀有度：银蓝 / 蓝 / 紫 / 金橙", "未拥有显示黑剪影"])]
    ty = y + 76
    for col, head, ls in items:
        out.append(f'<rect x="{x+22}" y="{ty-16}" width="5" height="{20 + 24*(len(ls)-1)}" rx="2.5" fill="{col}"/>')
        out.append(text(x + 36, ty, head, 16, col, 800))
        for i, l in enumerate(ls):
            out.append(text(x + 126, ty + i * 24, l, 15, "#DCD8FF", 600))
        ty += 24 * len(ls) + 14
    out.append(text(x + 22, y + h - 18, "名字为美术提案，待用户确认", 14, "#FF9AA8", 700))
    return "".join(out)


def defs():
    return glow_filters() + """
<radialGradient id="botShade" cx="0.35" cy="0.3" r="0.8"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.45"/><stop offset="0.4" stop-color="#FFFFFF" stop-opacity="0"/><stop offset="0.85" stop-color="#0B0830" stop-opacity="0.25"/><stop offset="1" stop-color="#0B0830" stop-opacity="0.45"/></radialGradient>
<radialGradient id="eggShade" cx="0.35" cy="0.3" r="0.8"><stop offset="0.5" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#0B0830" stop-opacity="0.45"/></radialGradient>
<linearGradient id="iceShard" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.5" stop-color="#9FF3FF"/><stop offset="1" stop-color="#3E6FE6"/></linearGradient>
<linearGradient id="capeG" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2F5BD8"/><stop offset="0.6" stop-color="#4FA8FF"/><stop offset="1" stop-color="#9FF3FF"/></linearGradient>
<radialGradient id="nebulaBody" cx="0.4" cy="0.35" r="0.8"><stop offset="0" stop-color="#E6DBFF"/><stop offset="0.45" stop-color="#8A9CFF"/><stop offset="1" stop-color="#5A3BC8"/></radialGradient>
<linearGradient id="trailRainbow" x1="1" y1="0" x2="0" y2="0">""" + "".join(f'<stop offset="{i/6:.3f}" stop-color="{c}"/>' for i, c in enumerate(RAINBOW)) + """</linearGradient>
"""


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>']
    body.append(text(32, 64, "A-E3 · 维修机器人 16 款 + 3 个蛋", 42, "#FFFFFF", 900))
    body.append(text(720, 62, "M2 原画 · 对应 M2 机器人、M3 蛋、F5 开蛋、F6 修理 · 加成取自经济数值表 v3 第 6 节", 19, C["sub"], 600))
    y0, rh, gap = 96, 448, 12
    ex, ew = 28, 250
    cx0, cw = ex + ew + 12, (1840 - (ex + ew + 12) - 3 * 10) / 4
    for r, (key, nm, unlock, price, bots) in enumerate(ROWS):
        y = y0 + r * (rh + gap)
        body.append(egg_panel(ex, y, ew, rh, key, nm, unlock, price))
        for c, sp in enumerate(bots):
            body.append(card(cx0 + c * (cw + 10), y, cw, rh, sp, 64))
    rx, rw = 1856, 516
    body.append(text(rx + 4, y0 + 22, "限定（Robux）· 活动", 20, "#FFD27A", 800))
    sw, sh = (rw - 12) / 2, 318
    for i, sp in enumerate(SPECIAL):
        body.append(card(rx + (i % 2) * (sw + 12), y0 + 36 + (i // 2) * (sh + 12), sw, sh, sp, 44))
    ry = y0 + 36 + 2 * (sh + 12)
    body.append(rules(rx, ry, rw, H - 24 - ry))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / "A-E3_维修机器人与蛋.png"
    render(build(), W, H, str(out))
    print(out)
