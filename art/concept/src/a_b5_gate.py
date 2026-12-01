"""A-B5 虫洞之门 Wormhole Gate（12-01 由「星系之门」改名）：太阳系边缘的虫洞（M9）+ 关卡 2 预告镜头（F10）。
11-30 加外侧虫洞特效，出两版对比：A 版贴合当前美术主题（克制、可常驻），B 版夸张（只在预告镜头里开）。
主画面是预告镜头的最后一帧（电影黑边 + 字幕）；右栏是虫洞分层、分镜和摆放。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from common import *

W, H = 2400, 1500
TEAL, MAG, GOLD = "#2FD3C8", "#FF5EC8", "#FFD050"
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


def E(cx, cy, rx, ry, rot, t):
    x, y = rx * math.cos(t), ry * math.sin(t)
    a = math.radians(rot)
    return (cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a))


def strange_planet(cx, cy, r):
    """第二星系的陌生星球剪影：晶体星球 + 斜环 + 两颗小卫星，边缘被品红 / 青色轮廓光勾出。"""
    o = [f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r*1.5:.1f}" fill="{MAG}" opacity="0.25" filter="url(#blur8)"/>']
    o.append(f'<ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{r*1.9:.1f}" ry="{r*0.35:.1f}" fill="none" stroke="{TEAL}" stroke-width="{r*0.08:.1f}" opacity="0.5" transform="rotate(-20 {cx:.1f} {cy:.1f})"/>')
    rng = random.Random(4)
    poly_ = []
    for k in range(14):
        a = 2 * math.pi * k / 14
        rr = r * (1 + (0.18 if k % 2 else -0.05) * rng.uniform(0.5, 1))
        poly_.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    o.append(f'<path d="M{pts(poly_)} Z" fill="url(#crystalP)" stroke="{MAG}" stroke-width="{max(2, r*0.06):.1f}" filter="url(#glowS)"/>')
    for i in range(0, 14, 2):  # 晶面：从中心到外缘的棱线，左上受光
        a, b = poly_[i], poly_[(i + 5) % 14]
        o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{TEAL}" stroke-width="1.5" opacity="0.55"/>')
    o.append(f'<path d="M{pts(poly_[8:13])}" fill="none" stroke="#FFFFFF" stroke-width="{max(2, r*0.05):.1f}" opacity="0.7"/>')
    seq = [E(cx, cy, r * 1.9, r * 0.35, -20, t) for t in [math.pi * i / 24 for i in range(25)]]
    o.append(f'<path d="M{pts(seq)}" fill="none" stroke="{TEAL}" stroke-width="{r*0.08:.1f}" filter="url(#glowS)"/>')
    for dx, dy, rr in ((1.6, -0.9, 0.16), (-1.5, 0.8, 0.11)):
        o.append(f'<circle cx="{cx+dx*r:.1f}" cy="{cy+dy*r:.1f}" r="{rr*r:.1f}" fill="#0A0620" stroke="{TEAL}" stroke-width="1.5"/>')
    return "".join(o)


def vortex(cx, cy, R, k=0.72, rot=-12, core=True, speed_lines=True, detail=1.0):
    o = [f'<ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{R*1.35:.1f}" ry="{R*1.35*k:.1f}" fill="#7A4BE0" opacity="0.35" filter="url(#blur30)" transform="rotate({rot} {cx:.1f} {cy:.1f})"/>']
    # 外圈吸积环（后半）
    for rr, col, w, op in ((1.0, GOLD, 0.07, 0.6), (0.9, "#4FD8FF", 0.05, 0.5)):
        seq = [E(cx, cy, R * rr, R * rr * k, rot, t) for t in [math.pi + math.pi * i / 40 for i in range(41)]]
        o.append(f'<path d="M{pts(seq)}" fill="none" stroke="{col}" stroke-width="{R*w:.1f}" opacity="{op}"/>')
    # 旋臂（4 条）
    for arm in range(4):
        seq = []
        for i in range(70):
            f_ = i / 69
            r = R * (0.42 + 0.55 * f_)
            t = arm * math.pi / 2 + f_ * 3.2
            seq.append(E(cx, cy, r, r * k, rot, t))
        o.append(f'<path d="M{pts(seq)}" fill="none" stroke="url(#armG)" stroke-width="{R*0.06*detail:.1f}" stroke-linecap="round" opacity="0.85"/>')
        o.append(f'<path d="M{pts(seq)}" fill="none" stroke="#FFFFFF" stroke-width="{max(1, R*0.012):.1f}" opacity="0.6"/>')
    # 星云内核（第二星系）
    cid = nid("core")
    o.append(f'<clipPath id="{cid}"><ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{R*0.44:.1f}" ry="{R*0.44*k:.1f}" transform="rotate({rot} {cx:.1f} {cy:.1f})"/></clipPath>')
    o.append(f'<g clip-path="url(#{cid})"><rect x="{cx-R:.1f}" y="{cy-R:.1f}" width="{2*R:.1f}" height="{2*R:.1f}" fill="url(#galaxy2)"/>')
    rng = random.Random(11)
    for _ in range(int(40 * detail) + 6):
        x, y = cx + rng.uniform(-0.45, 0.45) * R, cy + rng.uniform(-0.35, 0.35) * R
        o.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{rng.uniform(0.6,2.2)*max(0.5,detail):.1f}" fill="#FFFFFF" opacity="{rng.uniform(0.4,1):.2f}"/>')
    for x, y, rr, col in ((-0.2, -0.1, 0.25, MAG), (0.15, 0.12, 0.22, TEAL), (0.05, -0.18, 0.15, GOLD)):
        o.append(f'<circle cx="{cx+x*R:.1f}" cy="{cy+y*R:.1f}" r="{rr*R:.1f}" fill="{col}" opacity="0.35" filter="url(#blur8)"/>')
    if core:
        o.append(strange_planet(cx + R * 0.06, cy + R * 0.02, R * 0.17))
    o.append("</g>")
    o.append(f'<ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{R*0.44:.1f}" ry="{R*0.44*k:.1f}" fill="none" stroke="#FFFFFF" stroke-width="{max(2, R*0.015):.1f}" opacity="0.8" transform="rotate({rot} {cx:.1f} {cy:.1f})" filter="url(#glowS)"/>')
    # 外圈吸积环（前半）
    for rr, col, w in ((1.0, GOLD, 0.07), (0.9, "#4FD8FF", 0.05)):
        seq = [E(cx, cy, R * rr, R * rr * k, rot, t) for t in [math.pi * i / 40 for i in range(41)]]
        o.append(f'<path d="M{pts(seq)}" fill="none" stroke="{col}" stroke-width="{R*w:.1f}" filter="url(#glowS)"/>')
    # 吸入粒子
    if speed_lines:
        rng = random.Random(3)
        for _ in range(int(26 * detail)):
            t = rng.uniform(0, 2 * math.pi)
            r0 = R * rng.uniform(1.05, 1.5)
            a = E(cx, cy, r0, r0 * k, rot, t)
            b = E(cx, cy, r0 * 0.82, r0 * 0.82 * k, rot, t + 0.25)
            o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="#DFF6FF" stroke-width="2" stroke-linecap="round" opacity="{rng.uniform(0.3,0.8):.2f}"/>')
    return "".join(o)


MODE = ["A"]  # A = 主题一致版，B = 夸张版，F = 定稿（常驻 A，F10 推近时升到 B 强度）


def arc(cx, cy, r0, r1, k, rot, t0, t1, n=24):
    """沿椭圆螺旋：半径从 r0 渐变到 r1，角度 t0 → t1。"""
    return [E(cx, cy, r0 + (r1 - r0) * i / n, (r0 + (r1 - r0) * i / n) * k, rot, t0 + (t1 - t0) * i / n) for i in range(n + 1)]


def bolt(a, b, rng, segs=7, jit=0.18):
    dx, dy = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dy) or 1
    nx, ny = -dy / L, dx / L
    seq = [a]
    for i in range(1, segs):
        f = i / segs
        j = rng.uniform(-1, 1) * L * jit
        seq.append((a[0] + dx * f + nx * j, a[1] + dy * f + ny * j))
    seq.append(b)
    return seq


def outer_fx(cx, cy, R, k, rot, front, detail=1.0, mode=None):
    """虫洞之门外侧的虫洞特效。front=False 画在门后面，True 画在门前面。"""
    mode = mode or MODE[0]
    if mode == "F":
        mode = "B"
    rng = random.Random(77 if front else 76)
    o = []
    big = mode == "B"
    if not front:
        # 时空网格漏斗：同心椭圆 + 扭向中心的经线
        rs = (1.12, 1.26, 1.44, 1.68, 1.98, 2.35) if not big else (1.1, 1.22, 1.36, 1.54, 1.76, 2.04, 2.4, 2.85)
        col = "#8C7CFF" if not big else "#5FE0FF"
        for i, rr in enumerate(rs):
            op = (0.42 if not big else 0.55) * (1 - i / len(rs) * 0.75)
            seq = [E(cx, cy, R * rr, R * rr * k, rot, 2 * math.pi * j / 90) for j in range(91)]
            dash = ' stroke-dasharray="6 8"' if not big else ""
            o.append(f'<path d="M{pts(seq)}" fill="none" stroke="{col}" stroke-width="{1.4 if not big else 2.2:.1f}" opacity="{op:.2f}"{dash}/>')
        nm = int((20 if not big else 32) * max(0.5, detail))
        tw = 0.55 if not big else 1.1
        for m in range(nm):
            t0 = 2 * math.pi * m / nm
            seq = arc(cx, cy, R * rs[-1], R * 1.06, k, rot, t0, t0 + tw)
            o.append(f'<path d="M{pts(seq)}" fill="none" stroke="{col}" stroke-width="{1.2 if not big else 1.8:.1f}" opacity="{0.16 if not big else 0.35:.2f}"/>')
        if big:
            # 满屏星光漩涡：长弧光带往中心卷
            for _ in range(int(70 * detail)):
                t0 = rng.uniform(0, 2 * math.pi)
                r0 = R * rng.uniform(1.3, 3.4)
                span = rng.uniform(0.5, 1.3)
                seq = arc(cx, cy, r0, r0 * rng.uniform(0.72, 0.86), k, rot, t0, t0 + span, 30)
                c = rng.choice(["#FFFFFF", "#C9A6FF", "#7FE6FF", "#FF9AE0", "#FFE08A"])
                w = rng.uniform(1.2, 4.5) * max(0.4, detail)
                if rng.random() < 0.35:
                    o.append(f'<path d="M{pts(seq)}" fill="none" stroke="{c}" stroke-width="{w*4:.1f}" opacity="0.25" filter="url(#blur8)" stroke-linecap="round"/>')
                o.append(f'<path d="M{pts(seq)}" fill="none" stroke="{c}" stroke-width="{w:.1f}" opacity="{rng.uniform(0.35,0.85):.2f}" stroke-linecap="round"/>')
            # 冲击波
            for rr, op in ((1.5, 0.7), (1.85, 0.45), (2.3, 0.25)):
                seq = [E(cx, cy, R * rr, R * rr * k, rot, 2 * math.pi * j / 90) for j in range(91)]
                o.append(f'<path d="M{pts(seq)}" fill="none" stroke="#FFFFFF" stroke-width="{R*0.05:.1f}" opacity="{op*0.35:.2f}" filter="url(#blur8)"/>')
                o.append(f'<path d="M{pts(seq)}" fill="none" stroke="#E6D8FF" stroke-width="{max(1.5, R*0.008):.1f}" opacity="{op:.2f}"/>')
        # 引力透镜光晕
        seq = [E(cx, cy, R * 1.13, R * 1.13 * k, rot, 2 * math.pi * j / 90) for j in range(91)]
        if not big:
            o.append(f'<path d="M{pts(seq)}" fill="none" stroke="#9FD8FF" stroke-width="{R*0.12:.1f}" opacity="0.18" filter="url(#blur8)"/>')
            o.append(f'<path d="M{pts(seq)}" fill="none" stroke="#FFFFFF" stroke-width="{max(1.2, R*0.006):.1f}" opacity="0.55"/>')
        else:
            o.append(f'<path d="M{pts(seq)}" fill="none" stroke="#FFFFFF" stroke-width="{R*0.2:.1f}" opacity="0.28" filter="url(#blur30)"/>')
            for dx, c in ((-R * 0.012, "#FF3CA8"), (R * 0.012, "#2FE6FF"), (0, "#FFFFFF")):
                s2 = [(x + dx, y - dx * 0.5) for x, y in seq]
                o.append(f'<path d="M{pts(s2)}" fill="none" stroke="{c}" stroke-width="{R*0.022:.1f}" opacity="0.9" filter="url(#glowS)"/>')
        # 被透镜拉成弧的星光
        for _ in range(int((36 if not big else 60) * detail)):
            t0 = rng.uniform(0, 2 * math.pi)
            rr = R * rng.uniform(1.04, 1.45 if not big else 1.7)
            span = rng.uniform(0.03, 0.1) * (1 if not big else 2.2)
            seq = arc(cx, cy, rr, rr, k, rot, t0, t0 + span, 8)
            o.append(f'<path d="M{pts(seq)}" fill="none" stroke="#FFFFFF" stroke-width="{rng.uniform(1.2,2.6)*max(0.5,detail):.1f}" opacity="{rng.uniform(0.45,0.9):.2f}" stroke-linecap="round"/>')
        # 上喷流（B）：门后半段
        if big:
            o.append(jet(cx, cy, R, rot, -1))
    else:
        # 吸入星尘流：几股粒子从远处螺旋卷进吸积环
        ns = 3 if not big else 6
        cols = [GOLD, "#7FE6FF", "#C9A6FF", "#FF9AE0", GOLD, "#7FE6FF"]
        for s in range(ns):
            t0 = 2 * math.pi * s / ns + 0.4
            r0 = R * (2.3 if not big else 2.9)
            n = int(34 * max(0.4, detail))
            for i in range(n):
                f = i / (n - 1)
                rr = r0 + (R * 1.02 - r0) * f
                p = E(cx, cy, rr, rr * k, rot, t0 + f * (1.6 if not big else 2.4))
                rad = (1.2 + 3.2 * f) * max(0.45, detail) * (1 if not big else 1.3)
                o.append(f'<circle cx="{p[0]+rng.uniform(-4,4):.1f}" cy="{p[1]+rng.uniform(-4,4):.1f}" r="{rad:.1f}" fill="{cols[s]}" opacity="{0.35+0.55*f:.2f}"/>')
            if big:
                seq = arc(cx, cy, r0, R * 1.02, k, rot, t0, t0 + 2.4, 40)
                o.append(f'<path d="M{pts(seq)}" fill="none" stroke="{cols[s]}" stroke-width="{R*0.03:.1f}" opacity="0.35" filter="url(#blur8)"/>')
        if big:
            o.append(jet(cx, cy, R, rot, 1))
            # 电弧
            for _ in range(int(12 * max(0.5, detail))):
                t = rng.uniform(0, 2 * math.pi)
                a = E(cx, cy, R * 0.98, R * 0.98 * k, rot, t)
                b = E(cx, cy, R * rng.uniform(1.25, 1.5), R * rng.uniform(1.25, 1.5) * k, rot, t + rng.uniform(-0.25, 0.25))
                seq = bolt(a, b, rng)
                c = rng.choice([MAG, "#7FE6FF", "#FFFFFF"])
                o.append(f'<path d="M{pts(seq)}" fill="none" stroke="{c}" stroke-width="{max(1.5, R*0.012):.1f}" filter="url(#glowS)" stroke-linejoin="round"/>')
                br = bolt(seq[3], (seq[3][0] + rng.uniform(-1, 1) * R * 0.12, seq[3][1] + rng.uniform(-1, 1) * R * 0.12), rng, 4)
                o.append(f'<path d="M{pts(br)}" fill="none" stroke="{c}" stroke-width="{max(1, R*0.006):.1f}" opacity="0.8"/>')
            # 被撕扯的碎石（拉长 + 拖尾）
            for _ in range(int(14 * max(0.4, detail))):
                t = rng.uniform(0, 2 * math.pi)
                rr = R * rng.uniform(1.3, 2.2)
                p = E(cx, cy, rr, rr * k, rot, t)
                q = E(cx, cy, rr * 0.9, rr * 0.9 * k, rot, t + 0.12)
                dx, dy = q[0] - p[0], q[1] - p[1]
                L = math.hypot(dx, dy) or 1
                ux, uy = dx / L, dy / L
                s = R * rng.uniform(0.025, 0.06)
                tail = (p[0] - ux * s * 6, p[1] - uy * s * 6)
                o.append(f'<line x1="{tail[0]:.1f}" y1="{tail[1]:.1f}" x2="{p[0]:.1f}" y2="{p[1]:.1f}" stroke="#FFB8F0" stroke-width="{s*0.8:.1f}" opacity="0.35" stroke-linecap="round" filter="url(#blur3)"/>')
                poly_ = []
                for j in range(7):
                    a = 2 * math.pi * j / 7
                    r_ = s * rng.uniform(0.7, 1.1)
                    lx, ly = math.cos(a) * r_ * 2.2, math.sin(a) * r_  # 沿运动方向拉长
                    poly_.append((p[0] + lx * ux - ly * uy, p[1] + lx * uy + ly * ux))
                o.append(f'<path d="M{pts(poly_)} Z" fill="#3A2A6A" stroke="#FF9AE0" stroke-width="1.5"/>')
        else:
            # 外圈慢速脉冲光环（Beam），两道
            for rr, op in ((1.3, 0.45), (1.55, 0.25)):
                seq = [E(cx, cy, R * rr, R * rr * k, rot, math.pi * j / 45) for j in range(46)]
                o.append(f'<path d="M{pts(seq)}" fill="none" stroke="#C9A6FF" stroke-width="{max(1.5, R*0.008):.1f}" opacity="{op}" filter="url(#glowS)"/>')
    return "".join(o)


def jet(cx, cy, R, rot, sgn):
    """喷流：沿盘面法线（屏幕上近似竖直）射出的锥形光束 + 光结。sgn=-1 向上，1 向下。"""
    a = math.radians(rot + 90)
    ux, uy = math.cos(a) * sgn, math.sin(a) * sgn
    px, py = -uy, ux
    L = R * 1.45
    w0, w1 = R * 0.1, R * 0.025
    base = (cx + ux * R * 0.36, cy + uy * R * 0.36)  # 从内核边缘射出，不挡第二星系

    tip = (base[0] + ux * L, base[1] + uy * L)
    poly_ = [(base[0] + px * w0, base[1] + py * w0), (tip[0] + px * w1 * 3, tip[1] + py * w1 * 3),
             (tip[0] - px * w1 * 3, tip[1] - py * w1 * 3), (base[0] - px * w0, base[1] - py * w0)]
    gid = nid("jetG")
    o = [f'<linearGradient id="{gid}" gradientUnits="userSpaceOnUse" x1="{base[0]:.1f}" y1="{base[1]:.1f}" x2="{tip[0]:.1f}" y2="{tip[1]:.1f}">'
         f'<stop offset="0" stop-color="#FFFFFF"/><stop offset="0.35" stop-color="#7FE6FF"/><stop offset="1" stop-color="#C06BFF" stop-opacity="0"/></linearGradient>']
    o.append(f'<path d="M{pts(poly_)} Z" fill="url(#{gid})" opacity="0.5" filter="url(#blur8)"/>')
    core = [(base[0] + px * w0 * 0.4, base[1] + py * w0 * 0.4), (tip[0], tip[1]), (base[0] - px * w0 * 0.4, base[1] - py * w0 * 0.4)]
    o.append(f'<path d="M{pts(core)} Z" fill="url(#{gid})" opacity="0.95"/>')
    for f, r in ((0.25, 0.05), (0.45, 0.04), (0.65, 0.03), (0.82, 0.022)):
        q = (base[0] + ux * L * f, base[1] + uy * L * f)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{R*r:.1f}" fill="#FFFFFF" opacity="0.85" filter="url(#glowS)"/>')
    return "".join(o)


def gate(cx, cy, R, k=0.72, rot=-12, core=True, speed_lines=True, detail=1.0, fx=True, m=None):
    if not fx or MODE[0] == "O":
        return vortex(cx, cy, R, k, rot, core, speed_lines, detail)
    return outer_fx(cx, cy, R, k, rot, False, detail, m) + vortex(cx, cy, R, k, rot, core, speed_lines, detail) + outer_fx(cx, cy, R, k, rot, True, detail, m)


def neptune(cx, cy, r):
    o = [f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r*1.1:.1f}" fill="#4F8BFF" opacity="0.25" filter="url(#blur30)"/>',
         f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}" fill="url(#nepG)"/>']
    cid = nid("nep")
    o.append(f'<clipPath id="{cid}"><circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}"/></clipPath><g clip-path="url(#{cid})">')
    for yy, col in ((-0.5, "#3E6FE6"), (-0.15, "#2A4FC2"), (0.3, "#4777EA")):
        o.append(f'<ellipse cx="{cx:.1f}" cy="{cy+yy*r:.1f}" rx="{r*1.1:.1f}" ry="{r*0.09:.1f}" fill="{col}" opacity="0.7"/>')
    o.append(f'<ellipse cx="{cx-r*0.2:.1f}" cy="{cy+r*0.15:.1f}" rx="{r*0.25:.1f}" ry="{r*0.13:.1f}" fill="#16246A"/>')
    o.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}" fill="url(#shadeB)"/></g>')
    o.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r-1:.1f}" fill="none" stroke="#7FA6FF" stroke-width="{max(2,r*0.02):.1f}" opacity="0.7"/>')
    return "".join(o)


def rocket(x, y, s, ang):
    return (f'<g transform="translate({x:.1f} {y:.1f}) rotate({ang})">'
            f'<path d="M0,{-s*2.2:.1f} Q{s*0.6:.1f},{-s*1.4:.1f} {s*0.55:.1f},{s*0.6:.1f} L{-s*0.55:.1f},{s*0.6:.1f} Q{-s*0.6:.1f},{-s*1.4:.1f} 0,{-s*2.2:.1f} Z" fill="#F4F6FB"/>'
            f'<path d="M{-s*0.55:.1f},{s*0.2:.1f} l{-s*0.45:.1f},{s*0.6:.1f} l{s*0.45:.1f},0 Z M{s*0.55:.1f},{s*0.2:.1f} l{s*0.45:.1f},{s*0.6:.1f} l{-s*0.45:.1f},0 Z" fill="#FF9A2E"/>'
            f'<path d="M{-s*0.35:.1f},{s*0.6:.1f} Q0,{s*2.4:.1f} {s*0.35:.1f},{s*0.6:.1f} Z" fill="#FFB347" filter="url(#glowS)"/></g>')


def main_view():
    VW = 1540
    out = [f'<clipPath id="mv"><rect width="{VW}" height="{H}"/></clipPath><g clip-path="url(#mv)">',
           f'<rect width="{VW}" height="{H}" fill="url(#skyB)"/>']
    for (x, y, r, c, op) in ((1100, 500, 520, "#3A1E8A", 0.5), (300, 300, 380, "#1E3A8A", 0.4), (1300, 1100, 380, "#6A1E7A", 0.35)):
        out.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}" opacity="{op}" filter="url(#blur30)"/>')
    out.append(stars(VW, H, 360, 41))
    out.append(gate(960, 600, 430))
    out.append(neptune(150, 1240, 430))
    out.append(rocket(520, 1020, 20, 50))
    out.append(f'<path d="M500,1000 Q420,940 380,900" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-dasharray="5 7" opacity="0.5"/>')
    out.append("</g>")
    # 电影黑边 + 字幕
    out.append(f'<rect x="0" y="0" width="{VW}" height="86" fill="#000000" opacity="0.88"/>')
    out.append(f'<rect x="0" y="{H-110}" width="{VW}" height="110" fill="#000000" opacity="0.88"/>')
    out.append(text(VW / 2, H - 140, "新的星系即将开放", 54, "#FFFFFF", 900, "middle", 'filter="url(#glowS)"'))
    out.append(text(VW / 2, H - 46, "关卡 2 · 敬请期待", 24, "#C9A6FF", 800, "middle"))
    out.append(pill(28, 22, 520, 46, "#120E33", "#5B4FA8", 2, 0.9, 14))
    out.append(text(48, 54, "关卡 2 预告 · 首次到达海王星那一趟", 22, "#FFFFFF", 800))
    # 标注
    def co(p, t, title, sub):
        tw = max(len(title) * 21, len(sub) * 15) + 30
        return (f'<line x1="{p[0]}" y1="{p[1]}" x2="{t[0]}" y2="{t[1]}" stroke="#FFFFFF" stroke-width="2" opacity="0.7"/><circle cx="{p[0]}" cy="{p[1]}" r="5" fill="#FFFFFF"/>'
                + pill(t[0], t[1] - 22, tw, 64, "#120E33", "#7C74C9", 2, 0.9, 14) + text(t[0] + 14, t[1] + 6, title, 19, "#FFFFFF", 800) + text(t[0] + 14, t[1] + 30, sub, 14, C["sub"], 600))
    out.append(co((1350, 470), (1140, 160), "外圈吸积环", "金 + 青两道，慢转"))
    out.append(co((990, 610), (1110, 960), "星云内核", "第二星系 + 陌生星球剪影"))
    out.append(co((700, 420), (120, 170), "4 条旋臂", "预告时加速旋转"))
    if MODE[0] == "A":
        out.append(co((400, 560), (40, 640), "外侧时空扰动", "网格漏斗 + 透镜光晕 + 星尘吸入"))
    elif MODE[0] == "B":
        out.append(co((400, 560), (40, 640), "外侧夸张特效", "星光漩涡、喷流、电弧、碎石、冲击波"))
    elif MODE[0] == "F":
        out.append(co((400, 560), (40, 640), "外侧特效 · 预告推近 = B 强度", "平时常驻 A 版：网格漏斗 + 透镜光晕"))
    return "".join(out)


def layers(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 40, "虫洞分层（M9）", 23, "#FFFFFF", 800))
    out.append(text(x + 200, y + 39, "从外到内 4 层，全部是特效件，不碰撞", 16, C["sub"], 600))
    cx, cy = x + 200, y + 236
    cid = nid("lay")
    out.append(f'<clipPath id="{cid}"><rect x="{x+6}" y="{y+56}" width="384" height="{h-62}" rx="14"/></clipPath>')
    out.append(f'<g clip-path="url(#{cid})">' + gate(cx, cy, 120, detail=0.6, m=("A" if MODE[0] == "F" else None)) + "</g>")
    items = [(GOLD, "① 吸积环", ["两道细环（金 / 青），Beam 圆环 + SpinFX 慢转"]),
             ("#C9A6FF", "② 旋臂", ["4 条螺旋带，贴图旋转；预告时转速 ×3"]),
             (MAG, "③ 星云内核", ["圆盘贴第二星系贴图，UV 缓慢平移"]),
             ("#DFF6FF", "④ 吸入粒子", ["外圈粒子沿螺旋吸进内核"])]
    if MODE[0] == "A":
        items.append(("#7FE6FF", "⑤ 外侧时空扰动（A 版）", ["时空网格漏斗（虚线）+ 透镜光晕 + 星光拉弧",
                                                       "3 股金 / 青 / 紫星尘螺旋吸入，两道慢脉冲光环"]))
    elif MODE[0] == "F":
        items.append(("#7FE6FF", "⑤ 外侧特效：常驻 A / 预告 B", ["常驻（左图）：网格漏斗 + 透镜光晕 + 星尘吸入",
                                                       "F10 推近：加星光漩涡、喷流、电弧、碎石、冲击波"]))
    elif MODE[0] == "B":
        items.append(("#FF9AE0", "⑤ 外侧夸张特效（B 版）", ["满屏星光漩涡 + 色散爱因斯坦环 + 上下喷流",
                                                       "电弧 ×12、被撕扯拉长的碎石、三道冲击波"]))
    ty = y + 92
    for col, hd, ds in items:
        out.append(f'<circle cx="{x+402}" cy="{ty-6}" r="7" fill="{col}"/>')
        out.append(text(x + 418, ty, hd, 17, col, 800))
        for j, d in enumerate(ds):
            out.append(text(x + 418, ty + 24 + j * 21, d, 14, "#DCD8FF", 600))
        ty += 56
    return "".join(out)


def storyboard(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 40, "预告镜头（F10）· 约 6 秒，只在第一次到达海王星时播", 22, "#FFFFFF", 800))
    fw = (w - 44 - 12) / 2
    fh = (h - 74 - 12) / 2
    frames = [("① 0–1 s · 绕完海王星", "返航前镜头停住，HUD 淡出"),
              ("② 1–2.5 s · 转向边缘", "镜头转向太阳系外，远处一点紫光"),
              ("③ 2.5–4 s · 推近", "外侧特效从 A 升到 B，旋臂加速，低频嗡鸣" if MODE[0] == "F" else "虫洞填满画面，旋臂加速，低频嗡鸣"),
              ("④ 4–6 s · 闪过第二星系", "陌生星球 + 1–2 件关卡 2 部件剪影 + 字幕")]
    for i, (hd, ds) in enumerate(frames):
        fx = x + 22 + (i % 2) * (fw + 12)
        fy = y + 58 + (i // 2) * (fh + 12)
        cid = nid("fr")
        out.append(f'<clipPath id="{cid}"><rect x="{fx:.1f}" y="{fy:.1f}" width="{fw:.1f}" height="{fh-56:.1f}" rx="12"/></clipPath>')
        out.append(f'<rect x="{fx:.1f}" y="{fy:.1f}" width="{fw:.1f}" height="{fh:.1f}" rx="12" fill="#221C55"/>')
        out.append(f'<g clip-path="url(#{cid})"><rect x="{fx:.1f}" y="{fy:.1f}" width="{fw:.1f}" height="{fh:.1f}" fill="#0A0624"/>')
        out.append(f'<g transform="translate({fx:.1f} {fy:.1f})">' + stars(int(fw), int(fh), 40, 50 + i) + "</g>")
        cx, cy = fx + fw / 2, fy + (fh - 56) / 2
        if i == 0:
            out.append(neptune(cx - 20, cy + 10, 70))
            out.append(rocket(cx + 70, cy - 30, 9, 120))
        elif i == 1:
            out.append(neptune(fx + 30, fy + fh - 70, 80))
            out.append(vortex(cx + 90, cy - 20, 26, detail=0.3, speed_lines=False, core=False))
            out.append(f'<path d="M{cx-60:.1f},{cy+40:.1f} q60,-30 120,-50" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-dasharray="5 6" opacity="0.6"/>')
        elif i == 2:
            out.append(gate(cx, cy, 95, detail=0.5, core=False))
        else:
            out.append(gate(cx, cy, 170, detail=0.6))
            for k, px in enumerate((cx - 120, cx + 120)):
                py = cy + 10
                if k == 0:
                    out.append(f'<path d="M{px-14:.1f},{py+16:.1f} L{px:.1f},{py-26:.1f} L{px+14:.1f},{py+16:.1f} Z" fill="#000" stroke="{TEAL}" stroke-width="2"/>')
                else:
                    out.append(f'<rect x="{px-12:.1f}" y="{py-20:.1f}" width="24" height="36" rx="5" fill="#000" stroke="{MAG}" stroke-width="2"/>')
            out.append(f'<rect x="{fx:.1f}" y="{fy+fh-56-30:.1f}" width="{fw:.1f}" height="30" fill="#000" opacity="0.8"/>')
            out.append(text(cx, fy + fh - 56 - 9, "新的星系即将开放", 16, "#FFFFFF", 900, "middle"))
        out.append("</g>")
        out.append(text(fx + 12, fy + fh - 32, hd, 15, "#FFFFFF", 800))
        out.append(text(fx + 12, fy + fh - 10, ds, 13, C["sub"], 600))
    return "".join(out)


def placement(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 40, "摆放与状态", 22, "#FFFFFF", 800))
    lines = [("位置", "海王星外侧约 450 格（建议 c = (650, 1150, −1050) × S），直径约 300"),
             ("预告前", "不显示；第一次到达海王星那一趟才出现"),
             ("预告后", "常驻太阳系边缘，旋转变慢、内核压暗，悬一块「即将开放」牌" + ("；外侧 A 版" if MODE[0] == "F" else "")),
             ("配色", "外圈金 FFD050 / 青 4FD8FF；第二星系青绿 2FD3C8 + 品红 FF5EC8"),
             ("性能", "远景静态一层贴图 + 1 个粒子发射器；预告时才开全部 4 层" if MODE[0] == "A" else "预告时才开全部特效；常驻时只留 A 版的网格 + 光晕")]
    if MODE[0] == "F":
        lines[-1] = ("常驻", "A 版外侧：网格漏斗、透镜光晕各一张贴图 + 1 个星尘发射器")
        lines.append(("F10", "推近时约 1 秒升到 B（漩涡、喷流 ×2、电弧 ×12、碎石 ×14）；结束 2 秒退回 A"))
    elif MODE[0] == "A":
        lines.append(("外侧", "网格漏斗、透镜光晕各一张贴图 + 1 个星尘发射器，可常驻"))
    elif MODE[0] == "B":
        lines.append(("外侧", "喷流 Beam ×2、电弧 ×12、碎石 ×14、星光漩涡贴图；只在 F10 里开"))
    else:
        lines[-1] = ("性能", "远景静态一层贴图 + 1 个粒子发射器；预告时才开全部 4 层")
    ty = y + 74
    for hd, ds in lines:
        out.append(text(x + 22, ty, hd, 16, C["cyan"], 800))
        out.append(text(x + 100, ty, ds, 15, "#DCD8FF", 600))
        ty += 29
    return "".join(out)


def defs():
    return glow_filters() + f"""
<linearGradient id="skyB" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#05031A"/><stop offset="0.6" stop-color="#160A3A"/><stop offset="1" stop-color="#240C40"/></linearGradient>
<linearGradient id="armG" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.4" stop-color="#C9A6FF"/><stop offset="1" stop-color="#4FD8FF" stop-opacity="0.2"/></linearGradient>
<radialGradient id="galaxy2" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#FFE9F7"/><stop offset="0.25" stop-color="{MAG}"/><stop offset="0.55" stop-color="#1E8C8A"/><stop offset="1" stop-color="#06182A"/></radialGradient>
<radialGradient id="crystalP" cx="0.35" cy="0.3" r="0.8"><stop offset="0" stop-color="#3A2A7A"/><stop offset="0.6" stop-color="#1A0E3A"/><stop offset="1" stop-color="#0A0620"/></radialGradient>
<radialGradient id="nepG" cx="0.4" cy="0.35" r="0.8"><stop offset="0" stop-color="#4F7FF0"/><stop offset="1" stop-color="#1B3398"/></radialGradient>
<radialGradient id="shadeB" cx="0.35" cy="0.3" r="0.8"><stop offset="0.55" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#05031A" stop-opacity="0.7"/></radialGradient>
"""


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>', main_view()]
    RX = 1570
    body.append(text(RX + 4, 62, "A-B5 · 虫洞之门 Wormhole Gate" + {"O": "", "A": "（A 版）", "B": "（B 版）", "F": "（定稿）"}[MODE[0]], 36, "#FFFFFF", 900))
    body.append(text(RX + 6, 98, "M2 原画 · 对应 M9 虫洞、F10 关卡 2 预告镜头", 18, C["sub"], 600))
    body.append(layers(RX, 118, 808, 420))
    body.append(storyboard(RX, 550, 808, 660))
    body.append(placement(RX, 1222, 808, 254))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    # O = 无外侧特效的原版（留档）；A / B 两版对比稿；F = 定稿（常驻 A、F10 推近升到 B）
    for m in ("O", "A", "B", "F"):
        MODE[0] = m
        uid[0] = 0
        out = pathlib.Path(__file__).resolve().parents[1] / {"O": "A-B5_虫洞之门.png", "F": "A-B5_虫洞之门_定稿.png"}.get(m, f"A-B5_虫洞之门_{m}版.png")
        render(build(), W, H, str(out))
        print(out)
