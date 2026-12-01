"""A-E4 星鲲（鲲鹏形态第 3 版，11-30 按用户参考图「星际鲲鹏」重做）：修长斜游的鲸身、背上一对后掠鹏翼、长胸鳍、金白冠刃、金纹碎甲、白下颌、体侧星系、分叉尾 + 星云流带；以及拾取物：光球、幸运药水、鲲鳞。
主画面是巡游现场（木星轨道附近），右栏是身体结构、拾取物和事件流程。数值取自经济数值表 v3 第 8 节。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from common import *

W, H = 2400, 1500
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


def bez(p0, p1, p2, p3, t):
    u = 1 - t
    return (u ** 3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t ** 3 * p3[0],
            u ** 3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t ** 3 * p3[1])


def spine_pts(ctrl, n=60):
    """ctrl：多段三次贝塞尔控制点（首尾相接，长度 3k+1）。"""
    out = []
    segs = (len(ctrl) - 1) // 3
    for s in range(segs):
        p0, p1, p2, p3 = ctrl[3 * s:3 * s + 4]
        for i in range(n):
            out.append(bez(p0, p1, p2, p3, i / n))
    out.append(ctrl[-1])
    return out


def _ang(v):
    return math.atan2(v[1], v[0])


def _alerp(a, b, t):
    d = (b - a + math.pi) % (2 * math.pi) - math.pi
    return a + d * t


def feather(base, ang, L, w, fill, stroke, op=0.95, vein=None, side=1):
    """尖叶形羽片：base 为羽根，沿 ang 伸出 L，最宽 w（偏前缘）；side 决定宽的一侧。"""
    c, s = math.cos(ang), math.sin(ang)
    px, py = -s * side, c * side
    tip = (base[0] + c * L, base[1] + s * L)
    m1 = (base[0] + c * L * 0.45 + px * w, base[1] + s * L * 0.45 + py * w)
    m2 = (base[0] + c * L * 0.55 - px * w * 0.35, base[1] + s * L * 0.55 - py * w * 0.35)
    o = (f'<path d="M{base[0]:.1f},{base[1]:.1f} Q{m1[0]:.1f},{m1[1]:.1f} {tip[0]:.1f},{tip[1]:.1f} '
         f'Q{m2[0]:.1f},{m2[1]:.1f} {base[0]:.1f},{base[1]:.1f} Z" fill="{fill}" stroke="{stroke}" '
         f'stroke-width="{max(0.8, w*0.08):.1f}" opacity="{op}" stroke-linejoin="round"/>')
    if vein:
        q = (base[0] + c * L * 0.85, base[1] + s * L * 0.85)
        o += (f'<path d="M{base[0]+c*L*0.1:.1f},{base[1]+s*L*0.1:.1f} L{q[0]:.1f},{q[1]:.1f}" stroke="{vein}" '
              f'stroke-width="{max(0.6, w*0.07):.1f}" opacity="0.75" stroke-linecap="round"/>')
    return o, tip


def vrot(B, N, deg):
    """B = 朝尾方向，N = 朝外（背侧 / 体侧）方向；deg > 0 往 N 偏。"""
    a = math.radians(deg)
    return (B[0] * math.cos(a) + N[0] * math.sin(a), B[1] * math.cos(a) + N[1] * math.sin(a))


def vadd(p, v, k):
    return (p[0] + v[0] * k, p[1] + v[1] * k)


def qbez(p0, p1, p2, t):
    u = 1 - t
    return (u * u * p0[0] + 2 * u * t * p1[0] + t * t * p2[0], u * u * p0[1] + 2 * u * t * p1[1] + t * t * p2[1])


def pwing(root, B, N, span, seed, simple=False, near=False, lift=14, nf=11):
    """后掠鹏翼：前缘骨从翼根先抬起再向后上方伸到翼尖，飞羽沿前缘朝后下方垂挂，翼尖最尖。"""
    rng = random.Random(seed)
    tip = vadd(root, vrot(B, N, lift), span)
    ctl = vadd(root, vrot(B, N, 58), span * 0.3)
    edge = [qbez(root, ctl, tip, i / 30) for i in range(31)]
    fe = []
    for k in range(nf):
        s = 0.1 + 0.88 * k / (nf - 1)
        base = qbez(root, ctl, tip, s)
        d = vrot(B, N, lift - 30 + 26 * s)
        Lf = span * (0.4 * (1 - s) ** 0.7 + 0.08)
        fe.append((s, base, d, Lf))
    ftips = [vadd(b, d, Lf) for (_, b, d, Lf) in fe]
    o = []
    # 能量翼膜（半透明）
    o.append(f'<path d="M{pts(edge + list(reversed(ftips)) + [root])} Z" fill="url(#memG)" opacity="{0.75 if near else 0.6}"/>')
    # 飞羽：从翼尖往翼根画，靠根的压在上面
    fw = span * 0.055
    for (s, b, d, Lf) in reversed(fe):
        f, _ = feather(b, _ang(d), Lf, fw * (1.25 - 0.5 * s), "url(#primG)", "#FFD27A", 0.92 if near else 0.85,
                       None if simple else "#CFEFFF", side=-1)
        o.append(f)
    if not simple:
        # 覆羽：短、亮
        for (s, b, d, Lf) in reversed([f for f in fe[::2] if f[0] < 0.7]):
            d2 = vrot(B, N, lift - 18 + 20 * s)
            f, _ = feather(b, _ang(d2), Lf * 0.45, fw * 1.1, "url(#covertG)", "#FFE3A0", 0.95, side=-1)
            o.append(f)
        # 星纹：沿羽片的发光细线 + 星点
        for (s, b, d, Lf) in fe[1::2]:
            e = vadd(b, d, Lf * 0.75)
            o.append(f'<path d="M{b[0]:.1f},{b[1]:.1f} L{e[0]:.1f},{e[1]:.1f}" stroke="#8FE6FF" stroke-width="{max(1, span*0.006):.1f}" opacity="0.8" filter="url(#glowS)"/>')
        for _ in range(int(span / 22)):
            k = rng.randrange(nf)
            s, b, d, Lf = fe[k]
            p = vadd(b, d, Lf * rng.uniform(0.2, 0.8))
            o.append(star4(p[0], p[1], rng.uniform(2, 5) * span / 400 + 1.2, "#FFFFFF", rng.uniform(0.6, 0.95)))
    # 前缘金骨
    sw = max(1.6, span * 0.013)
    o.append(f'<path d="M{pts(edge)}" fill="none" stroke="#FFD27A" stroke-width="{sw:.1f}" stroke-linecap="round"/>')
    o.append(f'<path d="M{pts(edge[2:27])}" fill="none" stroke="#FFF6D8" stroke-width="{sw*0.35:.1f}" stroke-linecap="round" opacity="0.9"/>')
    return "".join(o)


def flipper(root, B, N, L, w, deg, seed, simple=False, near=True):
    """长胸鳍（座头鲸式）：主鳍刃 + 后缘几片羽状分片，金色前缘。"""
    d = vrot(B, N, deg)
    o = []
    if not simple:
        for k, (f, dd, lk) in enumerate(((0.25, 14, 0.55), (0.45, 12, 0.5), (0.65, 10, 0.4))):
            b = vadd(root, d, L * f)
            d2 = vrot(B, N, deg + dd)
            sub, _ = feather(b, _ang(d2), L * lk, w * 0.55, "url(#primG)", "#FFD27A", 0.9, None, side=-1)
            o.append(sub)
    main, tip = feather(root, _ang(d), L, w, "url(#finG2)", "#FFD27A", 0.97 if near else 0.85, None if simple else "#FFFFFF", side=-1)
    o.append(main)
    return "".join(o)


def ribbons(tail, B, N, scale, L, seed, simple=False):
    """尾迹：几条宽窄起伏的星云流带（游戏里用 Trail / Beam），从尾柄末端向后飘。"""
    rng = random.Random(seed)
    o = []
    cols = ["#7A5CFF", "#4FA8FF", "#C06BFF", "#6FD8FF", "#9A7BFF", "#5C7CFF"]
    cnt = 3 if simple else 6
    for k in range(cnt):
        off = (k - (cnt - 1) / 2) * scale * 0.16
        amp = scale * rng.uniform(0.35, 0.75)
        ph = rng.uniform(0, 6.28)
        ln = L * rng.uniform(0.7, 1.05)
        fr = rng.uniform(4.0, 6.5)
        seq, hw = [], []
        for i in range(49):
            t = i / 48
            dd = ln * t
            w = math.sin(t * fr + ph) * amp * t ** 0.8 + off * (0.3 + t * 2.2)
            seq.append(vadd(vadd(tail, B, dd), N, w))
            hw.append(scale * 0.07 * (0.35 + 0.65 * abs(math.sin(t * 3.3 + ph))) * (1 - 0.6 * t) * (0.6 + 0.4 * min(1, t * 6)))
        left, right = [], []
        for i in range(49):
            a, b = seq[max(0, i - 1)], seq[min(48, i + 1)]
            dx, dy = b[0] - a[0], b[1] - a[1]
            l = math.hypot(dx, dy) or 1
            nx, ny = -dy / l, dx / l
            left.append((seq[i][0] + nx * hw[i], seq[i][1] + ny * hw[i]))
            right.append((seq[i][0] - nx * hw[i], seq[i][1] - ny * hw[i]))
        col = cols[k % len(cols)]
        o.append(f'<path d="M{pts(seq)}" fill="none" stroke="{col}" stroke-width="{scale*0.2:.1f}" opacity="0.22" filter="url(#blur8)" stroke-linecap="round"/>')
        o.append(f'<path d="M{pts(left + list(reversed(right)))} Z" fill="url(#ribG)" opacity="0.8"/>')
        o.append(f'<path d="M{pts(seq[:36])}" fill="none" stroke="#E6F4FF" stroke-width="{max(0.6, scale*0.012):.1f}" opacity="0.8" stroke-linecap="round"/>')
        if not simple:
            for i in range(3, 46, 3):
                p = seq[i]
                r = rng.uniform(1, 2.8) * scale / 90 + 0.6
                o.append(f'<circle cx="{p[0]+rng.uniform(-6,6):.1f}" cy="{p[1]+rng.uniform(-6,6):.1f}" r="{r:.1f}" fill="#FFFFFF" opacity="{rng.uniform(0.5,0.95):.2f}"/>')
            for _ in range(2):
                p = seq[rng.randrange(8, 44)]
                o.append(star4(p[0], p[1], scale * 0.06 + 1, "#BFE9FF", 0.9))
    return "".join(o)


def _interp(tab, u):
    """Catmull-Rom 插值（轮廓表）。"""
    for k in range(len(tab) - 1):
        (u0, v0), (u1, v1) = tab[k], tab[k + 1]
        if u <= u1:
            t = (u - u0) / (u1 - u0) if u1 > u0 else 0
            vm = tab[k - 1][1] if k > 0 else v0 - (v1 - v0)
            vp = tab[k + 2][1] if k + 2 < len(tab) else v1 + (v1 - v0)
            hm = tab[k - 1][0] if k > 0 else u0 - (u1 - u0)
            hp = tab[k + 2][0] if k + 2 < len(tab) else u1 + (u1 - u0)
            m0 = (v1 - vm) / (u1 - hm) * (u1 - u0)
            m1 = (vp - v0) / (hp - u0) * (u1 - u0)
            t2, t3 = t * t, t * t * t
            return (2 * t3 - 3 * t2 + 1) * v0 + (t3 - 2 * t2 + t) * m0 + (-2 * t3 + 3 * t2) * v1 + (t3 - t2) * m1
    return tab[-1][1]


# 侧视轮廓（单位 = scale）：背侧高度、腹侧深度、白腹分界（> 0 在脊线上方）
TOP = [(0, 0.0), (0.012, 0.16), (0.04, 0.36), (0.09, 0.56), (0.16, 0.7), (0.26, 0.76), (0.36, 0.7), (0.5, 0.54),
       (0.62, 0.38), (0.72, 0.25), (0.82, 0.16), (0.91, 0.11), (1, 0.08)]
BOT = [(0, 0.0), (0.012, 0.14), (0.04, 0.4), (0.09, 0.76), (0.16, 1.0), (0.23, 1.08), (0.32, 0.98), (0.42, 0.8),
       (0.52, 0.6), (0.62, 0.42), (0.72, 0.27), (0.82, 0.17), (0.91, 0.11), (1, 0.08)]
VB = [(0, 0.0), (0.06, 0.06), (0.14, 0.02), (0.25, -0.16), (0.4, -0.36), (0.55, -0.36), (0.7, -0.2), (0.85, -0.11), (1, -0.06)]


def kun(ctrl, scale=None, seed=1, simple=False, streamL=None, wingK=1.0):
    """星鲲（鲲鹏形态，按用户参考图「星际鲲鹏」）：头在 ctrl[0]，尾柄末端在 ctrl[-1]。
    修长鲸身斜向游动；头顶金白冠刃后掠、蓝色发光眼、白色下颌和鲸喉褶；背深蓝金纹碎甲 + 体侧旋涡星系；
    背上一对后掠鹏翼（飞羽 + 能量翼膜）；腹前一对长胸鳍；尾柄细长带小鳍、分叉尾，拖出星云流带。
    scale = 身体厚度单位（px），默认按体长 / 10.5。"""
    sp = spine_pts(ctrl)
    n = len(sp)
    Lb = sum(math.hypot(sp[i + 1][0] - sp[i][0], sp[i + 1][1] - sp[i][1]) for i in range(n - 1))
    if scale is None:
        scale = Lb / 10.5
    tan, nor = [], []
    for i in range(n):
        a, b = sp[max(0, i - 1)], sp[min(n - 1, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        l = math.hypot(dx, dy) or 1
        tan.append((dx / l, dy / l))
        nor.append((-dy / l, dx / l))
    if sum(v[1] for v in nor) > 0:  # 背侧朝屏幕上方
        nor = [(-x, -y) for x, y in nor]

    def idx(u):
        f = max(0.0, min(1.0, u)) * (n - 1)
        i = min(n - 2, int(f))
        return i, f - i

    def Q(u, v):
        i, t = idx(u)
        x = sp[i][0] * (1 - t) + sp[i + 1][0] * t
        y = sp[i][1] * (1 - t) + sp[i + 1][1] * t
        nx = nor[i][0] * (1 - t) + nor[i + 1][0] * t
        ny = nor[i][1] * (1 - t) + nor[i + 1][1] * t
        return (x + nx * v * scale, y + ny * v * scale)

    def BN(u):
        i, _ = idx(u)
        return tan[i], nor[i]

    def D(u, deg):
        B, N = BN(u)
        return vrot(B, N, deg)

    top = lambda u: _interp(TOP, u)
    bot = lambda u: _interp(BOT, u)
    vb = lambda u: _interp(VB, u)
    US = [i / 140 for i in range(141)]
    up = [Q(u, top(u)) for u in US]
    dn = [Q(u, -bot(u)) for u in US]
    outline = up + list(reversed(dn))
    rng = random.Random(seed)
    o = []
    cid = nid("kun")
    o.append(f'<clipPath id="{cid}"><path d="M{pts(outline)} Z"/></clipPath>')
    # 尾迹
    Bt, Nt = BN(0.99)
    o.append(ribbons(sp[-1], Bt, Nt, scale, streamL or Lb * 0.7, seed + 3, simple))
    o.append(f'<path d="M{pts(outline)} Z" fill="#5C7CFF" opacity="0.4" filter="url(#blur30)"/>')
    # 远侧胸鳍（身体后面）
    B, N = BN(0.25)
    o.append(flipper(Q(0.25, -bot(0.25) * 0.55), B, N, scale * 2.3, scale * 0.3, -52, seed + 5, simple, near=False))
    # 远侧鹏翼（身体后面，较高）
    B, N = BN(0.3)
    o.append(pwing(Q(0.3, top(0.3) * 0.85), B, N, Lb * 0.56 * wingK, seed + 1, simple, near=False, lift=17, nf=7 if simple else 12))
    # 尾柄小鳍 + 分叉尾
    for (u, sgn, L, deg) in ((0.64, -1, 0.75, -38), (0.74, 1, 0.55, 34), (0.8, -1, 0.5, -34), (0.88, 1, 0.38, 30)):
        if simple and u in (0.8, 0.88):
            continue
        B, N = BN(u)
        base = Q(u, top(u) * 0.8 if sgn > 0 else -bot(u) * 0.8)
        f, _ = feather(base, _ang(vrot(B, N, deg)), scale * L, scale * 0.13, "url(#primG)", "#FFD27A", 0.95, None, side=(1 if sgn < 0 else -1))
        o.append(f)
    for deg in (24, -24):
        f, _ = feather(sp[-1], _ang(D(1.0, deg)), scale * 1.15, scale * 0.15, "url(#primG)", "#FFD27A", 0.95,
                       None if simple else "#CFEFFF", side=(-1 if deg > 0 else 1))
        o.append(f)
    # 背棘：沿背脊后掠的小刃
    if not simple:
        for k in range(9):
            u = 0.3 + 0.07 * k
            if u > 0.88:
                break
            B, N = BN(u)
            base = Q(u, top(u) * 0.92)
            f, _ = feather(base, _ang(vrot(B, N, 22)), scale * (0.42 - 0.025 * k), scale * 0.07, "url(#primG)", "#FFD27A", 0.95, None, side=-1)
            o.append(f)
    # 身体
    o.append(f'<path d="M{pts(outline)} Z" fill="url(#kunBack)"/>')
    g = [f'<g clip-path="url(#{cid})">']
    # 碎甲：行间裂缝起伏、列缝错位后掠，像金缮碎瓷；部分甲片提亮
    nw = 2 if simple else 4
    du = 0.06 if simple else 0.032
    ph = [rng.uniform(0, 6.28) for _ in range(nw + 1)]

    def rb(b, u):
        if b == 0:
            return vb(u)
        if b == nw:
            return top(u) * 1.05
        j = 0.09 * math.sin(u * 70 + ph[b]) + 0.05 * math.sin(u * 151 + ph[b] * 2)
        return vb(u) + (top(u) * 1.05 - vb(u)) * (b / nw + j / nw)
    lw = max(0.6, scale * 0.016)
    for b in range(nw):
        us = []
        u = 0.1 + (b % 2) * du * 0.5 + rng.uniform(0, du * 0.3)
        while u < 0.97:
            us.append(u)
            u += du * rng.uniform(0.75, 1.3)
        sl = du * 0.35
        for k in range(len(us) - 1):
            u0, u1 = us[k], us[k + 1]
            cell = [Q(u0, rb(b, u0)), Q(u0 + sl, rb(b + 1, u0 + sl)), Q(u1 + sl, rb(b + 1, u1 + sl)), Q(u1, rb(b, u1))]
            r = rng.random()
            if r < 0.4:
                g.append(f'<path d="M{pts(cell)} Z" fill="{"#4A7BFF" if r < 0.3 else "#8FC2FF"}" fill-opacity="{0.4 if r < 0.3 else 0.35}"/>')
            if not simple and r > 0.85:
                g.append(f'<path d="M{pts(cell[:2])}" fill="none" stroke="#BFE9FF" stroke-width="{lw*2.5:.1f}" opacity="0.5" filter="url(#glowS)"/>')
            m = (cell[0][0] * 0.5 + cell[1][0] * 0.5 + rng.uniform(-1, 1) * scale * 0.03, cell[0][1] * 0.5 + cell[1][1] * 0.5 + rng.uniform(-1, 1) * scale * 0.03)
            g.append(f'<path d="M{cell[0][0]:.1f},{cell[0][1]:.1f} L{m[0]:.1f},{m[1]:.1f} L{cell[1][0]:.1f},{cell[1][1]:.1f}" fill="none" stroke="#FFD27A" stroke-width="{lw:.1f}" opacity="0.9" stroke-linejoin="round"/>')
        if b > 0:
            seq = [Q(u, rb(b, u)) for u in [0.1 + i * 0.0045 for i in range(196)]]
            g.append(f'<path d="M{pts(seq)}" fill="none" stroke="#FFD27A" stroke-width="{lw*1.1:.1f}" opacity="0.9"/>')
    # 蓝色能量脉络
    if not simple:
        for _ in range(5):
            u0 = rng.uniform(0.2, 0.7)
            seq = []
            wv = rng.uniform(0.2, 0.8)
            for k in range(12):
                u = u0 + k * 0.025
                seq.append(Q(u, vb(u) + (top(u) - vb(u)) * (wv + rng.uniform(-0.08, 0.08))))
            g.append(f'<path d="M{pts(seq)}" fill="none" stroke="#8FE6FF" stroke-width="{scale*0.025:.1f}" opacity="0.75" filter="url(#glowS)"/>')
    # 白色下颌 + 腹
    vbl = [Q(u, vb(u)) for u in US]
    far = [Q(u, -bot(u) - 0.5) for u in reversed(US)]
    g.append(f'<path d="M{pts(vbl + far)} Z" fill="url(#kunBelly)"/>')
    if not simple:  # 鲸喉褶
        for k in (0.22, 0.42, 0.62, 0.8):
            seq = [Q(u, vb(u) + (-bot(u) - vb(u)) * k) for u in US if 0.03 <= u <= 0.5]
            g.append(f'<path d="M{pts(seq)}" fill="none" stroke="#A9B8E6" stroke-width="{max(0.8, scale*0.016):.1f}" opacity="0.85"/>')
    # 体侧旋涡星系
    gu = 0.46
    gc = Q(gu, vb(gu) + (top(gu) - vb(gu)) * 0.15)
    B, _ = BN(gu)
    ga = _ang(B)
    R = scale * 1.05
    rot = f'transform="rotate({math.degrees(ga):.1f} {gc[0]:.1f} {gc[1]:.1f})"'
    # 星云盘：径向渐变底 + 外圈蓝紫雾
    g.append(f'<ellipse cx="{gc[0]:.1f}" cy="{gc[1]:.1f}" rx="{R*1.2:.1f}" ry="{R*0.8:.1f}" fill="#120C40" opacity="0.75" filter="url(#blur8)" {rot}/>')
    g.append(f'<ellipse cx="{gc[0]:.1f}" cy="{gc[1]:.1f}" rx="{R*1.4:.1f}" ry="{R*0.95:.1f}" fill="#6A5CFF" opacity="0.4" filter="url(#blur8)" {rot}/>')
    g.append(f'<ellipse cx="{gc[0]:.1f}" cy="{gc[1]:.1f}" rx="{R*1.1:.1f}" ry="{R*0.68:.1f}" fill="url(#galG)" {rot}/>')

    def arm_pts(arm, k0, k1, off=0.0):
        seq = []
        for k in range(k0, k1):
            th = k / 69 * 4.2 * math.pi
            rr = R * 0.05 * math.exp(0.23 * th) * (1 + off)
            if rr > R * 1.05:
                break
            x0, y0 = rr * math.cos(th + arm * math.pi), rr * math.sin(th + arm * math.pi) * 0.62
            seq.append((gc[0] + x0 * math.cos(ga) - y0 * math.sin(ga), gc[1] + x0 * math.sin(ga) + y0 * math.cos(ga)))
        return seq
    for arm in range(2):
        # 旋臂分段：中段最粗最亮，内段细、外段渐隐
        for (k0, k1, wk, op) in ((10, 42, 0.55, 1.0), (40, 60, 1.0, 1.0), (58, 70, 0.7, 0.7)):
            seq = arm_pts(arm, k0, k1)
            if len(seq) < 2:
                continue
            g.append(f'<path d="M{pts(seq)}" fill="none" stroke="#C06BFF" stroke-width="{R*0.4*wk:.1f}" opacity="{0.7*op:.2f}" stroke-linecap="round" filter="url(#blur3)"/>')
            g.append(f'<path d="M{pts(seq)}" fill="none" stroke="#FF8AD8" stroke-width="{R*0.16*wk:.1f}" opacity="{0.9*op:.2f}" stroke-linecap="round"/>')
            g.append(f'<path d="M{pts(seq)}" fill="none" stroke="#FFFFFF" stroke-width="{max(0.6, R*0.045*wk):.1f}" opacity="{0.85*op:.2f}" stroke-linecap="round"/>')
        # 伴生蓝色细臂
        seq = arm_pts(arm, 20, 66, 0.22)
        if len(seq) > 1:
            g.append(f'<path d="M{pts(seq)}" fill="none" stroke="#7FD0FF" stroke-width="{max(0.6, R*0.04):.1f}" opacity="0.7" stroke-linecap="round"/>')
        # 星尘
        for k in range(4, 66, 2 if not simple else 6):
            q = arm_pts(arm, k, k + 1, rng.uniform(-0.12, 0.12))
            if q:
                g.append(f'<circle cx="{q[0][0]+rng.uniform(-3,3):.1f}" cy="{q[0][1]+rng.uniform(-3,3):.1f}" r="{max(0.6, R*rng.uniform(0.012,0.03)):.1f}" fill="#FFFFFF" opacity="{rng.uniform(0.5,0.95):.2f}"/>')
    g.append(f'<ellipse cx="{gc[0]:.1f}" cy="{gc[1]:.1f}" rx="{R*0.42:.1f}" ry="{R*0.28:.1f}" fill="#FFE2F8" opacity="0.85" filter="url(#blur8)" {rot}/>')
    g.append(f'<circle cx="{gc[0]:.1f}" cy="{gc[1]:.1f}" r="{R*0.1:.1f}" fill="#FFFFFF" filter="url(#glowS)"/>')
    for _ in range(6 if simple else 30):  # 星点
        u = rng.uniform(0.1, 0.95)
        p = Q(u, vb(u) + (top(u) - vb(u)) * rng.uniform(0.05, 0.95))
        if rng.random() < 0.35:
            g.append(star4(p[0], p[1], max(1.5, scale * 0.05), "#FFFFFF", 0.9))
        else:
            g.append(f'<circle cx="{p[0]:.1f}" cy="{p[1]:.1f}" r="{max(0.8, scale*0.016):.1f}" fill="#BFE9FF" opacity="0.9"/>')
    g.append("</g>")
    o += g
    # 轮廓亮边（背侧蓝光 + 金线）、白腹分界金线
    ridge = up[2:-2]
    o.append(f'<path d="M{pts(ridge)}" fill="none" stroke="#8FD8FF" stroke-width="{max(1.5, scale*0.05):.1f}" opacity="0.55" filter="url(#glowS)"/>')
    o.append(f'<path d="M{pts(ridge)}" fill="none" stroke="#FFE3A0" stroke-width="{max(1, scale*0.022):.1f}" opacity="0.9"/>')
    o.append(f'<path d="M{pts([Q(u, vb(u)) for u in US if u <= 0.92])}" fill="none" stroke="#FFD27A" stroke-width="{max(1, scale*0.026):.1f}" opacity="0.95"/>')
    o.append(f'<path d="M{pts(dn[3:])}" fill="none" stroke="#DDE6FF" stroke-width="{max(0.8, scale*0.015):.1f}" opacity="0.6"/>')
    # 嘴角
    m0, m1, m2 = Q(0.13, 0.03), Q(0.16, -0.02), Q(0.175, 0.07)
    o.append(f'<path d="M{m0[0]:.1f},{m0[1]:.1f} Q{m1[0]:.1f},{m1[1]:.1f} {m2[0]:.1f},{m2[1]:.1f}" fill="none" stroke="#141A4A" stroke-width="{max(1, scale*0.03):.1f}" stroke-linecap="round"/>')
    # 头冠：金白冠刃后掠，层层叠压；眉上一排短甲
    crest = [(0.02, 0.6, 1.2, 1.0), (0.05, 0.8, 1.6, 1.3), (0.09, 0.9, 1.8, 1.5), (0.13, 0.95, 1.6, 1.4), (0.18, 0.97, 1.25, 1.2), (0.23, 0.98, 0.9, 1.0)]
    if simple:
        crest = crest[1:4]
    for (u, f, Lk, wk) in crest:
        base = Q(u, top(u) * f)
        dd = D(u, 22 + 30 * u)
        cf, _ = feather(base, _ang(dd), scale * Lk, scale * 0.2 * wk, "url(#crestG)", "#E8B85A", 0.98,
                        None if simple else "#FFFFFF", side=-1)
        o.append(cf)
    if not simple:
        for (u, Lk) in ((0.07, 0.6), (0.11, 0.7), (0.15, 0.6), (0.19, 0.5)):
            base = Q(u, top(u) * 0.5)
            cf, _ = feather(base, _ang(D(u, 6)), scale * Lk, scale * 0.07, "url(#crestG)", "#E8B85A", 0.95, None, side=-1)
            o.append(cf)
    # 眼
    eye = Q(0.115, 0.28)
    er = max(1.6, scale * 0.075)
    o.append(f'<circle cx="{eye[0]:.1f}" cy="{eye[1]:.1f}" r="{er*3.2:.1f}" fill="#4FD8FF" opacity="0.5" filter="url(#blur8)"/>')
    o.append(f'<ellipse cx="{eye[0]:.1f}" cy="{eye[1]:.1f}" rx="{er*1.3:.1f}" ry="{er*0.85:.1f}" fill="#0A1240" stroke="#FFD27A" stroke-width="{max(0.8, er*0.2):.1f}" '
             f'transform="rotate({math.degrees(_ang(BN(0.115)[0]))+180:.1f} {eye[0]:.1f} {eye[1]:.1f})"/>')
    o.append(f'<circle cx="{eye[0]:.1f}" cy="{eye[1]:.1f}" r="{er*0.65:.1f}" fill="#7FEAFF" filter="url(#glowS)"/>')
    o.append(f'<circle cx="{eye[0]:.1f}" cy="{eye[1]:.1f}" r="{er*0.3:.1f}" fill="#FFFFFF"/>')
    # 近侧鹏翼（压在身体前面，略低、略小）
    B, N = BN(0.36)
    o.append(pwing(Q(0.34, top(0.34) * 0.75), B, N, Lb * 0.42 * wingK, seed + 2, simple, near=True, lift=12, nf=6 if simple else 10))
    # 近侧胸鳍
    B, N = BN(0.22)
    o.append(flipper(Q(0.22, -bot(0.22) * 0.35), B, N, scale * 2.7, scale * 0.36, -60, seed + 6, simple, near=True))
    return "".join(o), sp, nor, Q


def top_view(cx, cy, L, seed=11):
    """俯视（三视图之一）：头朝右，一对鹏翼向两侧展开、略后掠，尾分叉 + 流带。"""
    B = (-1.0, 0.0)
    scale = L / 10.5
    head = (cx + L / 2, cy)
    Qt = lambda u, v: (head[0] - L * u, cy - v * scale)
    hw = lambda u: 0.8 * max(_interp(TOP, u), _interp(BOT, u) * 0.85)
    o = [ribbons((head[0] - L, cy), B, (0, -1), scale, L * 0.55, seed, True)]
    for side in (1, -1):
        N = (0.0, -side)
        o.append(pwing(Qt(0.33, side * hw(0.33) * 0.9), B, N, L * 0.44, seed + side, True, near=True, lift=50, nf=8))
        o.append(flipper(Qt(0.22, side * hw(0.22) * 0.8), B, N, scale * 1.6, scale * 0.25, 40, seed, True))
        f, _ = feather(Qt(1.0, 0), _ang(vrot(B, N, 22)), scale * 1.1, scale * 0.15, "url(#primG)", "#FFD27A", 0.95, None, side=side)
        o.append(f)
    US = [i / 80 for i in range(81)]
    outline = [Qt(u, hw(u)) for u in US] + [Qt(u, -hw(u)) for u in reversed(US)]
    o.append(f'<path d="M{pts(outline)} Z" fill="url(#kunBack)" stroke="#FFD27A" stroke-width="1.2"/>')
    o.append(f'<path d="M{pts([Qt(u, 0) for u in US if 0.04 < u < 0.95])}" fill="none" stroke="#FFE3A0" stroke-width="1.6"/>')
    for k in range(5):
        u = 0.04 + 0.04 * k
        for side in (1, -1):
            f, _ = feather(Qt(u, side * hw(u) * 0.3), _ang(vrot(B, (0, -side), 14)), scale * 0.9, scale * 0.08, "url(#crestG)", "#E8B85A", 0.95, None, side=-side)
            o.append(f)
    gc = Qt(0.46, 0)
    o.append(f'<circle cx="{gc[0]:.1f}" cy="{gc[1]:.1f}" r="{scale*0.65:.1f}" fill="#FF8AD8" opacity="0.7" filter="url(#blur3)"/>')
    return "".join(o)


def orb(x, y, r, state="on"):
    if state == "gray":
        return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="#6E6A8C" opacity="0.55"/>'
                f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r*1.6:.1f}" fill="none" stroke="#8C86BE" stroke-width="1.5" stroke-dasharray="3 4" opacity="0.6"/>')
    o = [f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r*2.2:.1f}" fill="#FFD050" opacity="0.3" filter="url(#blur8)"/>',
         f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="url(#orbG)" stroke="#FFF6C8" stroke-width="{max(1.2, r*0.12):.1f}"/>']
    if r > 9:
        o.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r*0.45:.1f}" fill="#FFC53D" stroke="#A26A00" stroke-width="{max(1, r*0.08):.1f}"/>')
    return "".join(o)


def potion(x, y, s):
    o = [f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{s*1.3:.1f}" fill="#3BD85C" opacity="0.25" filter="url(#blur8)"/>']
    o.append(f'<path d="M{x-s*0.25:.1f},{y-s*0.95:.1f} L{x+s*0.25:.1f},{y-s*0.95:.1f} L{x+s*0.25:.1f},{y-s*0.55:.1f} '
             f'Q{x+s*0.85:.1f},{y-s*0.3:.1f} {x+s*0.8:.1f},{y+s*0.3:.1f} Q{x+s*0.75:.1f},{y+s*0.85:.1f} {x:.1f},{y+s*0.85:.1f} '
             f'Q{x-s*0.75:.1f},{y+s*0.85:.1f} {x-s*0.8:.1f},{y+s*0.3:.1f} Q{x-s*0.85:.1f},{y-s*0.3:.1f} {x-s*0.25:.1f},{y-s*0.55:.1f} Z" '
             f'fill="#DFF6FF" fill-opacity="0.35" stroke="#FFFFFF" stroke-width="{max(1.5,s*0.06):.1f}"/>')
    o.append(f'<path d="M{x-s*0.72:.1f},{y+s*0.1:.1f} Q{x:.1f},{y-s*0.1:.1f} {x+s*0.72:.1f},{y+s*0.1:.1f} Q{x+s*0.7:.1f},{y+s*0.8:.1f} {x:.1f},{y+s*0.8:.1f} Q{x-s*0.7:.1f},{y+s*0.8:.1f} {x-s*0.72:.1f},{y+s*0.1:.1f} Z" fill="#3BD85C" opacity="0.9"/>')
    for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        o.append(f'<circle cx="{x+dx*s*0.12:.1f}" cy="{y+s*0.42+dy*s*0.12:.1f}" r="{s*0.13:.1f}" fill="#E6FFE9"/>')
    o.append(f'<rect x="{x-s*0.3:.1f}" y="{y-s*1.15:.1f}" width="{s*0.6:.1f}" height="{s*0.25:.1f}" rx="{s*0.06:.1f}" fill="#8A6248"/>')
    o.append(f'<ellipse cx="{x-s*0.35:.1f}" cy="{y-s*0.1:.1f}" rx="{s*0.1:.1f}" ry="{s*0.25:.1f}" fill="#FFFFFF" opacity="0.6"/>')
    return "".join(o)


def scale_item(x, y, s):
    d = (f"M{x:.1f},{y-s:.1f} Q{x+s*0.95:.1f},{y-s*0.6:.1f} {x+s*0.75:.1f},{y+s*0.25:.1f} Q{x+s*0.4:.1f},{y+s*0.95:.1f} {x:.1f},{y+s*1.1:.1f} "
         f"Q{x-s*0.4:.1f},{y+s*0.95:.1f} {x-s*0.75:.1f},{y+s*0.25:.1f} Q{x-s*0.95:.1f},{y-s*0.6:.1f} {x:.1f},{y-s:.1f} Z")
    return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{s*1.5:.1f}" fill="#B46BFF" opacity="0.3" filter="url(#blur8)"/>'
            f'<path d="{d}" fill="url(#scaleG)" stroke="#FFFFFF" stroke-width="{max(1.5,s*0.07):.1f}"/>'
            f'<path d="M{x:.1f},{y-s*0.7:.1f} L{x:.1f},{y+s*0.85:.1f} M{x-s*0.45:.1f},{y-s*0.1:.1f} Q{x:.1f},{y+s*0.2:.1f} {x+s*0.45:.1f},{y-s*0.1:.1f}" fill="none" stroke="#FFFFFF" stroke-width="{max(1,s*0.05):.1f}" opacity="0.7"/>'
            + star4(x + s * 0.3, y - s * 0.4, s * 0.25, "#FFFFFF"))


def rocket_small(x, y, s, ang=-35):
    return (f'<g transform="translate({x:.1f} {y:.1f}) rotate({ang})">'
            f'<path d="M0,{-s*2.2:.1f} Q{s*0.6:.1f},{-s*1.4:.1f} {s*0.55:.1f},{s*0.6:.1f} L{-s*0.55:.1f},{s*0.6:.1f} Q{-s*0.6:.1f},{-s*1.4:.1f} 0,{-s*2.2:.1f} Z" fill="#F4F6FB"/>'
            f'<path d="M{-s*0.55:.1f},{s*0.2:.1f} l{-s*0.45:.1f},{s*0.6:.1f} l{s*0.45:.1f},0 Z M{s*0.55:.1f},{s*0.2:.1f} l{s*0.45:.1f},{s*0.6:.1f} l{-s*0.45:.1f},0 Z" fill="#2F8CFF"/>'
            f'<path d="M{-s*0.35:.1f},{s*0.6:.1f} Q0,{s*2.4:.1f} {s*0.35:.1f},{s*0.6:.1f} Z" fill="#FF9A2E" filter="url(#glowS)"/>'
            f'<circle cx="0" cy="{-s*0.9:.1f}" r="{s*0.22:.1f}" fill="#7FD8FF"/></g>')


def main_view():
    VW = 1540
    out = [f'<clipPath id="mv"><rect width="{VW}" height="{H}"/></clipPath><g clip-path="url(#mv)">',
           f'<rect width="{VW}" height="{H}" fill="url(#skyK)"/>']
    for (x, y, r, c, op) in ((300, 300, 420, "#6C3BD1", 0.4), (1200, 500, 460, "#1E6C9E", 0.35), (700, 1150, 480, "#8E2F9E", 0.3)):
        out.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}" opacity="{op}" filter="url(#blur30)"/>')
    out.append(stars(VW, H, 300, 21))
    # 木星 + 轨道
    jx, jy = 1240, 1180
    out.append(f'<ellipse cx="{jx}" cy="{jy}" rx="760" ry="230" fill="none" stroke="#FFFFFF" stroke-width="2.5" stroke-dasharray="12 10" opacity="0.45" transform="rotate(-8 {jx} {jy})"/>')
    out.append(f'<circle cx="{jx}" cy="{jy}" r="210" fill="url(#jupG)"/>')
    for yy, col in ((-0.5, "#9A6A48"), (-0.15, "#F1DFC0"), (0.15, "#B4703F"), (0.45, "#EAD5B0")):
        out.append(f'<ellipse cx="{jx}" cy="{jy+yy*210:.0f}" rx="{210*math.sqrt(1-yy*yy):.0f}" ry="22" fill="{col}" opacity="0.6"/>')
    out.append(f'<circle cx="{jx}" cy="{jy}" r="210" fill="url(#shadeK)"/>')
    # 星鲲
    ctrl = [(1475, 228), (1200, 300), (900, 455), (520, 590)]
    body, sp, nor, Q = kun(ctrl, None, 3, streamL=720)
    out.append(body)
    # 掉落的光球 + 抢夺
    rng = random.Random(7)
    drops = []
    for i in range(18):
        k = int((0.36 + 0.64 * i / 17) * (len(sp) - 1))
        x, y = sp[k]
        dy = rng.uniform(150, 330)
        drops.append((x + rng.uniform(-40, 40), y + dy))
    for i, (x, y) in enumerate(drops):
        out.append(f'<line x1="{x:.1f}" y1="{y-70:.1f}" x2="{x:.1f}" y2="{y-14:.1f}" stroke="#FFD050" stroke-width="2" opacity="0.35"/>')
        out.append(orb(x, y, 13 if i % 3 else 10, "gray" if i in (5, 11) else "on"))
    # 火箭在轨道上
    out.append(rocket_small(560, 960, 22, -30))
    out.append(rocket_small(980, 900, 18, -60))
    # 点击爆开
    bx, by = drops[8]
    out.append(f'<circle cx="{bx:.1f}" cy="{by:.1f}" r="46" fill="none" stroke="#FFF6C8" stroke-width="4" filter="url(#glowS)"/>')
    for k in range(8):
        a = 2 * math.pi * k / 8
        out.append(f'<line x1="{bx+math.cos(a)*24:.1f}" y1="{by+math.sin(a)*24:.1f}" x2="{bx+math.cos(a)*62:.1f}" y2="{by+math.sin(a)*62:.1f}" stroke="#FFD050" stroke-width="4" stroke-linecap="round"/>')
    out.append(f'<path d="M{bx:.1f},{by:.1f} Q{bx-80:.1f},{by+40:.1f} 590,940" fill="none" stroke="#FFD050" stroke-width="3" stroke-dasharray="6 6" opacity="0.8"/>')
    out.append(f'<path d="M{bx+18:.1f},{by+22:.1f} l0,34 l9,-9 l7,15 l6,-3 l-7,-15 l12,0 Z" fill="#FFFFFF" stroke="#14112F" stroke-width="2"/>')
    out.append("</g>")
    # 横幅（U17）
    out.append(pill(370, 26, 800, 70, "#2A1A5E", "#C9A6FF", 3, 0.95, 20))
    out.append(text(400, 72, "星鲲将在 20 秒后游过木星轨道！", 30, "#FFFFFF", 900))
    out.append(pill(990, 40, 160, 42, "#FFD050", None, 0, 1, 12))
    out.append(text(1070, 69, "00:20", 24, "#2A1406", 900, "middle"))
    # 标注
    out.append(callout(Q(0.1, 0.3), (1160, 700), "鲲头 + 长胸鳍", "金白冠刃后掠、蓝色发光眼、白色下颌鲸喉褶"))
    out.append(callout(Q(0.46, 0.1), (60, 1080), "鲸身 + 体内星系", "深蓝金纹碎甲、珍珠白腹，体侧旋涡星系"))
    out.append(callout(Q(0.62, 1.6), (40, 150), "鹏翼（背上一对，后掠）", "金色前缘骨 + 垂挂飞羽 + 能量翼膜，慢扇"))
    out.append(callout(sp[-1], (40, 860), "尾柄 + 星云尾迹", "细长尾柄带小鳍、分叉尾，拖出 6 条星云流带"))
    out.append(callout((bx, by), (830, 1360), "点击光球 → 爆开飞向火箭", "灰色虚圈 = 被别人抢走，变灰消散"))
    return "".join(out)


def callout(p, t, title, sub):
    tw = max(len(title) * 22, len(sub) * 15.5) + 30
    return (f'<line x1="{p[0]:.1f}" y1="{p[1]:.1f}" x2="{t[0]:.1f}" y2="{t[1]:.1f}" stroke="#FFFFFF" stroke-width="2" opacity="0.7"/>'
            f'<circle cx="{p[0]:.1f}" cy="{p[1]:.1f}" r="5" fill="#FFFFFF"/>'
            + pill(t[0], t[1] - 22, tw, 66, "#120E33", "#7C74C9", 2, 0.92, 14)
            + text(t[0] + 15, t[1] + 6, title, 20, "#FFFFFF", 800) + text(t[0] + 15, t[1] + 32, sub, 15, C["sub"], 600))


def anatomy(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 40, "身体结构（M7）", 23, "#FFFFFF", 800))
    out.append(text(x + 210, y + 39, "多段骨节沿曲线游动，远景用简化版", 16, C["sub"], 600))
    ctrl = [(x + 470, y + 120), (x + 380, y + 130), (x + 280, y + 150), (x + 160, y + 172)]
    body, sp, nor, Q = kun(ctrl, None, 5, streamL=150)
    out.append(body)
    n = len(sp)
    for k in range(12):  # 骨节标记
        i = int((0.05 + 0.9 * k / 11) * (n - 1))
        out.append(f'<circle cx="{sp[i][0]:.1f}" cy="{sp[i][1]:.1f}" r="3.5" fill="#FFD050" stroke="#2A1406" stroke-width="1.2"/>')
    out.append(text(x + 300, y + 248, "侧视", 14, C["sub"], 700, "middle"))
    out.append(top_view(x + 700, y + 150, 170))
    out.append(text(x + 700, y + 248, "俯视", 14, C["sub"], 700, "middle"))
    out.append(text(x + 22, y + h - 62, "• 头 + 12 节鲸身 + 细尾柄，骨节沿样条依次跟随；背上一对后掠鹏翼（12 + 10 片飞羽，慢扇），腹前一对长胸鳍", 14, "#DCD8FF", 600))
    out.append(text(x + 22, y + h - 38, "• 全长约 300 格（不含尾迹）、最粗约 55 格；背深蓝金纹碎甲、白下颌 + 鲸喉褶，体侧星系贴图", 14, "#DCD8FF", 600))
    out.append(text(x + 22, y + h - 14, "• 翼膜、尾迹用半透明 Neon / Beam / Trail；远景版去掉羽片细节和尾迹，只留剪影 + 星系", 14, "#DCD8FF", 600))
    return "".join(out)


def pickups(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 40, "拾取物（M8）· 发光、自转，也用作 UI 图标", 23, "#FFFFFF", 800))
    cw = (w - 44 - 24) / 3
    items = [("光球", "每颗光球都有", ["金币 = 目的地每圈基础", "× 1.5 × 机器人金币倍率", "金色玻璃球，里面一枚金币"], "orb"),
             ("幸运药水", "每颗光球 5%", ["幸运 ×1.5，持续 5 分钟", "绿色三叶草药水瓶", "生效：脚下三叶草光环（F11）"], "potion"),
             ("鲲鳞", "每颗光球 1%", ["集齐 10 片 → 活动机器人鲲宝", "彩虹珠光鳞片 + 星芒", "图鉴「活动」页显示进度"], "scale")]
    for i, (nm, rate, lines, kind) in enumerate(items):
        cx = x + 22 + i * (cw + 12)
        out.append(f'<rect x="{cx:.1f}" y="{y+58}" width="{cw:.1f}" height="{h-74}" rx="14" fill="#100D2E"/>')
        mx, my = cx + cw / 2, y + 140
        if kind == "orb":
            out.append(orb(mx, my, 36))
        elif kind == "potion":
            out.append(potion(mx, my + 5, 46))
        else:
            out.append(scale_item(mx, my, 40))
        out.append(text(mx, y + 226, nm, 21, "#FFFFFF", 900, "middle"))
        out.append(text(mx, y + 250, rate, 14, "#FFD84A", 800, "middle"))
        for k, l in enumerate(lines):
            out.append(text(mx, y + 278 + k * 22, l, 13, "#DCD8FF", 600, "middle"))
    return "".join(out)


def flow(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 40, "巡游流程（F7）· 全服每 4 分钟一次，约 15 秒", 23, "#FFFFFF", 800))
    fw = (w - 44 - 36) / 4
    frames = [("① 预告 20 s", ["全服横幅 + 倒计时", "天空掠过巨大影子", "低沉鲸鸣"]),
              ("② 游来", ["从远空星云游出", "穿过几颗星的轨道", "天空色调偏紫"]),
              ("③ 抢夺", ["身后不断掉光球", "点中 → 爆开飞向火箭", "被抢 → 变灰消散"]),
              ("④ 离去", ["游入星云，天空恢复", "公告抢得最多的玩家", "全服镜头轻震结束"])]
    for i, (hd, ls) in enumerate(frames):
        fx = x + 22 + i * (fw + 12)
        out.append(f'<rect x="{fx:.1f}" y="{y+58}" width="{fw:.1f}" height="{h-74}" rx="14" fill="#221C55"/>')
        cx, cy = fx + fw / 2, y + 130
        if i == 0:
            out.append(f'<path d="M{cx-70:.1f},{cy+10:.1f} Q{cx-20:.1f},{cy-30:.1f} {cx+30:.1f},{cy:.1f} Q{cx+60:.1f},{cy+15:.1f} {cx+75:.1f},{cy-5:.1f} L{cx+70:.1f},{cy+20:.1f} Q{cx:.1f},{cy+40:.1f} {cx-70:.1f},{cy+10:.1f} Z" fill="#000" opacity="0.55"/>')
            out.append(pill(cx - 70, cy - 60, 140, 26, "#2A1A5E", "#C9A6FF", 2, 1, 8) + text(cx, cy - 42, "20 秒后游过…", 13, "#FFFFFF", 800, "middle"))
        else:
            c2 = [(cx + 78, cy - 28), (cx + 30, cy - 18), (cx - 20, cy - 2), (cx - 72, cy + 12)]
            body, sp, nor, Q = kun(c2, None, 9 + i, simple=True, streamL=60)
            if i == 3:
                out.append(f'<circle cx="{cx-70:.1f}" cy="{cy-10:.1f}" r="45" fill="#B46BFF" opacity="0.5" filter="url(#blur8)"/>')
            out.append(f'<g opacity="{0.55 if i == 3 else 1}">{body}</g>')
            if i == 2:
                for k, (dx, dy) in enumerate(((-30, 40), (0, 55), (30, 38), (55, 50))):
                    out.append(orb(cx + dx, cy + dy, 7, "gray" if k == 2 else "on"))
        out.append(text(fx + 12, y + 214, hd, 16, "#FFFFFF", 800))
        for k, l in enumerate(ls):
            out.append(text(fx + 12, y + 240 + k * 21, l, 13, C["sub"], 600))
    return "".join(out)


def fx_panel(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 38, "药水生效（F11）· 横幅与公告（U17）", 22, "#FFFFFF", 800))
    # 左：角色脚下三叶草光环 + 屏幕边药水图标倒计时
    bx, by = x + 150, y + 220
    out.append(f'<ellipse cx="{bx}" cy="{by}" rx="80" ry="20" fill="none" stroke="#3BD85C" stroke-width="5" filter="url(#glowS)"/>')
    for k in range(6):
        a = 2 * math.pi * k / 6
        cx, cy = bx + math.cos(a) * 80, by + math.sin(a) * 20
        for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
            out.append(f'<circle cx="{cx+dx*4:.1f}" cy="{cy+dy*4:.1f}" r="4.5" fill="#7CF29A"/>')
    k = 22
    out.append(f'<rect x="{bx-0.45*k:.1f}" y="{by-2.1*k:.1f}" width="{0.42*k:.1f}" height="{2.1*k:.1f}" fill="#2E3247"/><rect x="{bx+0.03*k:.1f}" y="{by-2.1*k:.1f}" width="{0.42*k:.1f}" height="{2.1*k:.1f}" fill="#2E3247"/>'
               f'<rect x="{bx-0.5*k:.1f}" y="{by-4.0*k:.1f}" width="{1.0*k:.1f}" height="{1.9*k:.1f}" fill="#3E63E0"/><rect x="{bx-0.35*k:.1f}" y="{by-5.0*k:.1f}" width="{0.7*k:.1f}" height="{0.95*k:.1f}" rx="3" fill="#F1C99B"/>')
    out.append(pill(x + 250, y + 70, 150, 64, "#101326", "#3BD85C", 2.5, 0.95, 14))
    out.append(potion(x + 285, y + 104, 18))
    out.append(text(x + 312, y + 98, "幸运 ×1.5", 15, "#7CF29A", 900))
    out.append(text(x + 312, y + 121, "04:32", 17, "#FFFFFF", 900))
    out.append(text(x + 250, y + 162, "脚下光环 + 屏幕边倒计时", 14, C["sub"], 600))
    # 右：结束公告
    out.append(pill(x + 440, y + 64, 344, 58, "#2A1A5E", "#C9A6FF", 2.5, 0.95, 16))
    out.append(text(x + 458, y + 90, "星鲲离去 · 本次抢得最多", 14, "#C9A6FF", 800))
    out.append(text(x + 458, y + 112, "Player_42 抢到 12 颗光球！", 18, "#FFFFFF", 900))
    out.append(pill(x + 440, y + 136, 344, 44, "#2A1A5E", "#C9A6FF", 2, 0.95, 14))
    out.append(text(x + 458, y + 164, "星鲲将在 20 秒后游过木星轨道！", 16, "#FFFFFF", 800))
    out.append(text(x + 440, y + 204, "横幅用 UIStyle 夜空玻璃 + 紫色描边；倒计时金色胶囊", 14, C["sub"], 600))
    out.append(text(x + 440, y + 228, "公告停留 4 秒，名字取当次抢得最多的玩家", 14, C["sub"], 600))
    return "".join(out)


def defs():
    return glow_filters() + """
<linearGradient id="skyK" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#060A26"/><stop offset="0.6" stop-color="#1C1658"/><stop offset="1" stop-color="#341C70"/></linearGradient>
<linearGradient id="kunBack" x1="1" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2A4ACF"/><stop offset="0.5" stop-color="#18237E"/><stop offset="1" stop-color="#2A1E7A"/></linearGradient>
<linearGradient id="kunBelly" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.6" stop-color="#E4ECFF"/><stop offset="1" stop-color="#AEBDEB"/></linearGradient>
<linearGradient id="featherG" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#3D5CF0"/><stop offset="0.6" stop-color="#2533A8"/><stop offset="1" stop-color="#6A3FD8"/></linearGradient>
<linearGradient id="primG" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#9CC4FF"/><stop offset="0.45" stop-color="#5A6CF0"/><stop offset="1" stop-color="#7A4FE0"/></linearGradient>
<linearGradient id="finG2" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#E6EEFF"/><stop offset="0.4" stop-color="#7C9CFF"/><stop offset="1" stop-color="#3A3FC0"/></linearGradient>
<linearGradient id="crestG" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFF6DC"/><stop offset="0.5" stop-color="#F2D38E"/><stop offset="1" stop-color="#8FB0FF"/></linearGradient>
<linearGradient id="ribG" x1="1" y1="0" x2="0" y2="0"><stop offset="0" stop-color="#9FD8FF" stop-opacity="0.95"/><stop offset="0.5" stop-color="#7A5CFF" stop-opacity="0.8"/><stop offset="1" stop-color="#C06BFF" stop-opacity="0.1"/></linearGradient>
<linearGradient id="covertG" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#E8F1FF"/><stop offset="1" stop-color="#7FA2FF"/></linearGradient>
<linearGradient id="memG" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#7FB8FF" stop-opacity="0.75"/><stop offset="0.6" stop-color="#6A5CFF" stop-opacity="0.5"/><stop offset="1" stop-color="#C06BFF" stop-opacity="0.25"/></linearGradient>
<linearGradient id="streamG" x1="1" y1="0" x2="0" y2="0"><stop offset="0" stop-color="#B9E4FF"/><stop offset="0.5" stop-color="#7A5CFF"/><stop offset="1" stop-color="#C06BFF" stop-opacity="0"/></linearGradient>
<linearGradient id="finG" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#C9A6FF" stop-opacity="0.85"/><stop offset="1" stop-color="#4FD8FF" stop-opacity="0.15"/></linearGradient>
<radialGradient id="galG" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#FFD6F4" stop-opacity="1"/><stop offset="0.3" stop-color="#D07BFF" stop-opacity="0.8"/><stop offset="0.7" stop-color="#5A5CE8" stop-opacity="0.45"/><stop offset="1" stop-color="#2A2A9A" stop-opacity="0"/></radialGradient>
<radialGradient id="orbG" cx="0.35" cy="0.3" r="0.75"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.45" stop-color="#FFE27A"/><stop offset="1" stop-color="#FF9A2E"/></radialGradient>
<linearGradient id="scaleG" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#9FF3FF"/><stop offset="0.35" stop-color="#C9A6FF"/><stop offset="0.7" stop-color="#FF8AD8"/><stop offset="1" stop-color="#FFE27A"/></linearGradient>
<radialGradient id="jupG" cx="0.4" cy="0.35" r="0.8"><stop offset="0" stop-color="#F1DFC0"/><stop offset="1" stop-color="#B4703F"/></radialGradient>
<radialGradient id="shadeK" cx="0.35" cy="0.3" r="0.8"><stop offset="0.55" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#0B0830" stop-opacity="0.6"/></radialGradient>
"""


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>', main_view()]
    RX = 1570
    body.append(text(RX + 4, 62, "A-E4 · 星鲲（鲲鹏形态）", 40, "#FFFFFF", 900))
    body.append(text(RX + 6, 98, "M2 原画 · 对应 M7 星鲲、M8 拾取物、F7 巡游、F11 药水、U17 横幅", 18, C["sub"], 600))
    body.append(anatomy(RX, 118, 808, 340))
    body.append(pickups(RX, 470, 808, 400))
    body.append(flow(RX, 882, 808, 316))
    body.append(fx_panel(RX, 1210, 808, 266))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / "A-E4_星鲲.png"
    render(build(), W, H, str(out))
    print(out)
