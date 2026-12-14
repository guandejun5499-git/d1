"""A-G5 星鲲号（限定）· A / B 两版同一张对比（12-09 第二期）。
方案：D1_星球套装方案 v0.3 第 2.5 节 —— 鲲头鼻锥、鲲身燃料舱（鳞片 + 星斑）、鲲尾发动机（尾焰做成鲸尾摆动）、鳍翼尾翼，专属尾焰星尘水花。
风格沿用 A-E4 星鲲：深蓝金纹鳞甲、白腹喉褶、金白冠刃、蓝色发光眼、体侧旋涡星系、金边飞羽。
A 版：贴近 A-E4 星鲲本体（鲲鹏形态）；B 版：圆润的「星海鲸」（玻璃肚子里装着宇宙）。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from g_kit import *  # noqa: F401,F403
import g_kit as K

KD, KM, KL, GOLD, BELLY, EYE = "#16206E", "#2F4BD0", "#7F9CFF", "#F5C86A", "#EEF2FF", "#7FE8FF"
PINK, VIO, AQUA = "#FF8AD8", "#9F8CFF", "#7FFFE8"
KE = "#0A0E3A"


def lattice(p, s, x0, x1, y0, y1, step=0.55, col=GOLD, op=0.55):
    """鳞甲网格：两组斜线交成菱形。"""
    o = []
    n = int((x1 - x0 + y1 - y0) / step) + 2
    for k in range(-n, n):
        a = (x0 + k * step, y0)
        o.append(line(p, [a, (a[0] + (y1 - y0), y1)], col, 1.3, op, smooth=False))
        o.append(line(p, [a, (a[0] - (y1 - y0), y1)], col, 1.3, op, smooth=False))
    return "".join(o)


def galaxy(p, s, x, y, r):
    c = p(x, y)
    return (f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r*s:.1f}" fill="url(#galaxyG)"/>'
            + swirl(p, s, x, y, r * 0.85, 1.8, "#FFE0F6", 2.4, 0.9, 0.62) + swirl(p, s, x, y, r * 0.6, 1.4, PINK, 2, 0.8, 0.62)
            + f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r*0.18*s:.1f}" fill="#FFFFFF" filter="url(#glowS)"/>')


def eye(p, s, x, y, r):
    c = p(x, y)
    return (f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r*2.2*s:.1f}" fill="{EYE}" opacity="0.35" filter="url(#blur8)"/>'
            f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{r*1.25*s:.1f}" ry="{r*s:.1f}" fill="#E8FCFF" stroke="{GOLD}" stroke-width="2"/>'
            f'<circle cx="{c[0]+0.1*r*s:.1f}" cy="{c[1]:.1f}" r="{r*0.62*s:.1f}" fill="{EYE}"/>'
            f'<circle cx="{c[0]+0.1*r*s:.1f}" cy="{c[1]:.1f}" r="{r*0.3*s:.1f}" fill="{KE}"/>'
            f'<circle cx="{c[0]-0.15*r*s:.1f}" cy="{c[1]-0.3*r*s:.1f}" r="{r*0.2*s:.1f}" fill="#FFFFFF"/>')


def blade(p, s, root, ang, ln, w):
    a = math.radians(ang)
    tip = (root[0] + ln * math.cos(a), root[1] + ln * math.sin(a))
    n = (-math.sin(a) * w, math.cos(a) * w)
    seq = [root, (root[0] + (tip[0] - root[0]) * 0.5 + n[0], root[1] + (tip[1] - root[1]) * 0.5 + n[1]), tip,
           (root[0] + (tip[0] - root[0]) * 0.45 - n[0] * 0.3, root[1] + (tip[1] - root[1]) * 0.45 - n[1] * 0.3)]
    return shape(p, seq, "url(#crownG)", "#8A5A14", 1.6, smooth=False) + line(p, [root, tip], "#FFFFFF", 1.2, 0.7, smooth=False)


# ================================================================ A 版：鲲鹏本体
def kun_nose_a(cx, by, s):
    """鲲头鼻锥：鲸头朝上，深蓝金纹鳞甲、白色下颚带喉褶，侧面一只蓝色发光眼，头顶金白冠刃往后掠。"""
    p = L(cx, by, s)
    o = [halo(p, s, 0, 2, 2.5, VIO, 0.22)]
    for ang, ln in ((128, 1.5), (140, 1.25), (152, 1.0)):
        o.append(blade(p, s, (-0.3, 3.2), ang, ln, 0.18))
    head = [(-2.15, 0.35), (-2.2, 1.2), (-1.9, 2.2), (-1.2, 3.0), (-0.3, 3.4), (0.6, 3.3), (1.4, 2.8), (2.0, 1.9), (2.2, 1.0), (2.15, 0.35)]
    jaw = [(0.2, 3.36), (1.0, 2.75), (1.6, 1.85), (1.95, 0.9), (1.98, 0.35), (3, 0.35), (3, 3.6)]
    inner = lattice(p, s, -2.4, 2.4, 0.35, 3.5)
    inner += shape(p, jaw, "url(#bellyG)", None, smooth=False)
    inner += "".join(line(p, [(0.5 + k * 0.32, 3.1 - k * 0.48), (2.4, 2.9 - k * 0.5)], "#9FB0E8", 1.6, 0.8, smooth=False) for k in range(6))
    inner += line(p, [(0.2, 3.36), (1.0, 2.75), (1.6, 1.85), (1.95, 0.9), (1.98, 0.35)], KE, 0.06 * s)
    inner += f'<rect x="{p(-3,4)[0]:.1f}" y="{p(-3,4)[1]:.1f}" width="{6*s:.1f}" height="{4*s:.1f}" fill="url(#tubeShade)" opacity="0.5"/>'
    o.append(clipped(p, head, "url(#kunBody)", inner, KE, 2.2))
    o.append(eye(p, s, -0.85, 1.95, 0.3))
    o.append(line(p, [(-1.9, 1.0), (-1.4, 1.35), (-0.95, 1.4)], GOLD, 0.05 * s, 0.9))
    o.append(sparkles(p, s, 0, 2.4, 2.4, 1.2, 9, 41, ("#FFFFFF", AQUA, PINK)))
    o.append(iface(p, 0, KE, GOLD))
    return "".join(o)


def kun_tank_a(cx, by, s):
    """鲲身舱：深蓝金纹鳞甲，侧面一个旋涡星系，右侧白腹带喉褶，星斑点点。"""
    p = L(cx, by, s)
    o = [halo(p, s, 0, 4, 3.3, VIO, 0.18)]
    body = [(-2.05, 0.35), (-2.3, 2.0), (-2.4, 4.0), (-2.3, 6.0), (-2.05, 7.65), (2.05, 7.65), (2.3, 6.0), (2.4, 4.0), (2.3, 2.0), (2.05, 0.35)]
    inner = lattice(p, s, -2.6, 2.6, 0.35, 7.65)
    inner += shape(p, [(1.0, 0.0), (1.2, 2.0), (1.05, 4.0), (1.2, 6.0), (1.0, 8.0), (3, 8), (3, 0)], "url(#bellyG)", None)
    inner += "".join(line(p, [(1.15, 0.7 + k * 0.6), (2.6, 0.75 + k * 0.6)], "#9FB0E8", 1.5, 0.8, smooth=False) for k in range(12))
    inner += galaxy(p, s, -0.55, 4.3, 1.15)
    inner += sparkles(p, s, -0.8, 4, 1.4, 3.4, 12, 43, ("#FFFFFF", GOLD, AQUA), (0.06, 0.14))
    inner += f'<rect x="{p(-3,8)[0]:.1f}" y="{p(-3,8)[1]:.1f}" width="{6*s:.1f}" height="{8*s:.1f}" fill="url(#tubeShade)" opacity="0.55"/>'
    o.append(clipped(p, body, "url(#kunBody)", inner, KE, 2.2, smooth=False))
    for y in (1.2, 6.8):
        o.append(neon(p, [(-2.3, y), (0, y - 0.12), (1.0, y - 0.08)], GOLD, 0.05 * s))
    for y in (0, 7.65):
        o.append(iface(p, y, KE, GOLD))
    return "".join(o)


def fluke_flame(p, s):
    seq = [(-1.3, 0.5), (-1.6, -1.5), (-1.5, -3.3), (-2.7, -5.4), (-0.9, -4.7), (0, -4.0), (0.9, -4.7), (2.7, -5.4), (1.5, -3.3), (1.6, -1.5), (1.3, 0.5)]
    sc = [p(*q) for q in seq]
    d = curve(sc)
    o = f'<path d="{d}" fill="{VIO}" opacity="0.45" filter="url(#blur8)"/><path d="{d}" fill="url(#kunFlame)"/>'
    c = p(0, -1.4)
    o += f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{0.55*s:.1f}" ry="{1.8*s:.1f}" fill="#FFFFFF" opacity="0.9"/>'
    rng = random.Random(51)
    for _ in range(16):  # 星尘水花：往两边甩的水珠
        sg = rng.choice((-1, 1))
        t = rng.uniform(0, 1)
        x, y = sg * (1.4 + t * 1.7), -0.8 - t * 3.6 + rng.uniform(-0.3, 0.3)
        q = p(x, y)
        o += f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{rng.uniform(1.8,4.2):.1f}" fill="{rng.choice((AQUA, PINK, "#FFFFFF", VIO))}" opacity="0.9"/>'
    o += sparkles(p, s, 0, -2.8, 2.8, 2.6, 12, 52, ("#FFFFFF", AQUA, PINK))
    return o


def kun_engine_a(cx, by, s, flame_=True):
    """鲲尾发动机：尾柄收窄接一对鲸尾，尾鳍边金色；尾焰也是鲸尾形，甩出星尘水花。"""
    p = L(cx, by, s)
    o = [fluke_flame(p, s)] if flame_ else []
    o.append(clipped(p, [(-2.0, 3.05), (-1.6, 2.5), (-0.85, 2.05), (0.85, 2.05), (1.6, 2.5), (2.0, 3.05)], "url(#kunBody)",
                     lattice(p, s, -2.2, 2.2, 1.9, 3.1), KE, 2, smooth=False))
    fl = [(0, 2.25), (-0.7, 1.75), (-1.8, 1.35), (-2.9, 1.45), (-2.6, 0.95), (-1.6, 0.6), (-0.5, 0.5), (0, 0.78), (0.5, 0.5), (1.6, 0.6),
          (2.6, 0.95), (2.9, 1.45), (1.8, 1.35), (0.7, 1.75)]
    inner = "".join(line(p, [(sg * 0.3, 1.6), (sg * 1.5, 1.0), (sg * 2.6, 1.1)], "#BFD0FF", 1.5, 0.6) for sg in (-1, 1))
    o.append(clipped(p, fl, "url(#kunBody)", inner, KE, 2))
    o.append(line(p, fl[1:5], GOLD, 0.06 * s, 1, extra='filter="url(#glowS)"') + line(p, fl[10:14], GOLD, 0.06 * s, 1, extra='filter="url(#glowS)"'))
    e = p(0, 0.62)
    o.append(f'<ellipse cx="{e[0]:.1f}" cy="{e[1]:.1f}" rx="{0.75*s:.1f}" ry="{0.16*s:.1f}" fill="#FFFFFF" stroke="{AQUA}" stroke-width="2" filter="url(#glowS)"/>')
    o.append(iface(p, 3.05, KE, GOLD))
    return "".join(o)


def kun_fins_a(cx, by, s, ghost_=True):
    """鹏翼尾翼：每侧一组金边飞羽扇形展开（同 A-E4 鹏翼），金色翼骨，羽尖星芒。"""
    p = L(cx, by, s)
    o = [ghost(p, "#161A44", "#6A70B0", "#9AA0D0")] if ghost_ else []
    root = (2.0, 2.8)
    for sg in (-1, 1):
        for ang, ln in ((-72, 2.3), (-52, 2.75), (-32, 3.0), (-12, 2.9), (8, 2.4)):
            a = math.radians(ang)
            r0 = (sg * root[0], root[1])
            tip = (r0[0] + sg * ln * math.cos(a), r0[1] + ln * math.sin(a))
            seq = [r0, (r0[0] + (tip[0] - r0[0]) * 0.35, r0[1] + (tip[1] - r0[1]) * 0.35), (r0[0] + (tip[0] - r0[0]) * 0.7, r0[1] + (tip[1] - r0[1]) * 0.7), tip]
            o.append(shape(p, ribbon(seq, [0.12, 0.3, 0.3, 0.0]), "url(#featherG)", GOLD, 1.8))
            o.append(line(p, seq, GOLD, 1.6, 0.9, smooth=False))
            q = p(*tip)
            o.append(star4(q[0], q[1], 0.18 * s, "#FFFFFF"))
        o.append(line(p, [(sg * 2.0, 2.8), (sg * 3.2, 3.3), (sg * 4.6, 2.7)], "#8A5A14", 0.17 * s) + line(p, [(sg * 2.0, 2.8), (sg * 3.2, 3.3), (sg * 4.6, 2.7)], GOLD, 0.09 * s))
    vs = [(0, 2.0), (0.05, 0.6), (0, -1.0)]
    o.append(shape(p, ribbon(vs, [0.12, 0.3, 0.0]), "url(#featherG)", GOLD, 1.8) + line(p, vs, GOLD, 1.6, 0.9, smooth=False))
    return "".join(o)


# ================================================================ B 版：星海鲸
def kun_nose_b(cx, by, s):
    """星海鲸头：圆润的鲸鱼脑袋，正面一对大眼睛和微笑，头顶气孔喷出一股星星泉。"""
    p = L(cx, by, s)
    o = [halo(p, s, 0, 2.6, 2.4, AQUA, 0.2)]
    for sg in (-1, 1):  # 星星泉
        seq = [(0, 3.05), (sg * 0.15, 3.8), (sg * 0.7, 4.25), (sg * 1.35, 4.0), (sg * 1.75, 3.45)]
        o.append(line(p, seq, AQUA, 0.14 * s, 0.35, extra='filter="url(#blur3)"') + line(p, seq, "#FFFFFF", 0.05 * s, 0.9))
        for k, (x, y) in enumerate(seq[2:]):
            q = p(x, y)
            o.append(star4(q[0], q[1], (0.22 - k * 0.04) * s, (PINK, AQUA, "#FFFFFF")[k]))
    q = p(0, 3.85)
    o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.2*s:.1f}" fill="#FFFFFF" filter="url(#glowS)"/>')
    head = [(-2.15, 0.35), (-2.1, 1.4), (-1.6, 2.4), (-0.8, 2.95), (0, 3.05), (0.8, 2.95), (1.6, 2.4), (2.1, 1.4), (2.15, 0.35)]
    inner = shape(p, [(-3, 0), (-3, 0.9), (-1.5, 1.05), (0, 1.1), (1.5, 1.05), (3, 0.9), (3, 0)], "url(#bellyG)", None, smooth=False)
    inner += "".join(line(p, [(x, 0.35), (x * 1.02, 0.95)], "#9FB0E8", 1.5, 0.8, smooth=False) for x in (-1.2, -0.6, 0, 0.6, 1.2))
    inner += sparkles(p, s, 0, 2.3, 1.8, 0.6, 8, 61, ("#FFFFFF", GOLD), (0.05, 0.1))
    inner += f'<rect x="{p(-3,4)[0]:.1f}" y="{p(-3,4)[1]:.1f}" width="{6*s:.1f}" height="{4*s:.1f}" fill="url(#roundShade)"/>'
    o.append(clipped(p, head, "url(#kunBodyB)", inner, KE, 2.2))
    for sg in (-1, 1):
        o.append(eye(p, s, sg * 0.85, 1.75, 0.32))
        c = p(sg * 1.45, 1.35)
        o.append(f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{0.28*s:.1f}" ry="{0.15*s:.1f}" fill="{PINK}" opacity="0.6"/>')
    o.append(line(p, [(-0.35, 1.3), (0, 1.15), (0.35, 1.3)], KE, 0.05 * s))
    o.append(iface(p, 0, KE, AQUA))
    return "".join(o)


def kun_tank_b(cx, by, s):
    """宇宙鲸腹舱：透明的鲸肚子里装着一片星云和一个小星系，金色鲸骨一道道弯过去。"""
    p = L(cx, by, s)
    o = [halo(p, s, 0, 4, 3.3, PINK, 0.16)]
    body = [(-2.1, 0.35), (-2.35, 2.0), (-2.4, 4.0), (-2.35, 6.0), (-2.1, 7.65), (2.1, 7.65), (2.35, 6.0), (2.4, 4.0), (2.35, 2.0), (2.1, 0.35)]
    inner = rect(p, -3, 0, 3, 8, "#0C0A30")
    for x, y, r, col in ((-0.8, 5.6, 1.6, PINK), (0.9, 2.6, 1.7, VIO), (0.4, 4.4, 1.2, AQUA)):
        q = p(x, y)
        inner += f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{r*s:.1f}" fill="{col}" opacity="0.45" filter="url(#blur30)"/>'
    inner += galaxy(p, s, 0.1, 4.2, 1.0)
    inner += dots(p, s, 0, 4, 2.2, 3.6, 40, 71, ("#FFFFFF", "#FFE0F6", AQUA), (0.8, 2.0))
    inner += sparkles(p, s, 0, 4, 2.0, 3.3, 8, 72, ("#FFFFFF",), (0.08, 0.16))
    for y in (1.3, 2.7, 5.5, 6.8):
        c = p(0, y)
        inner += (f'<path d="M{c[0]-2.6*s:.1f},{c[1]-0.2*s:.1f} A{2.6*s:.1f},{0.5*s:.1f} 0 0 0 {c[0]+2.6*s:.1f},{c[1]-0.2*s:.1f}" fill="none" '
                  f'stroke="{GOLD}" stroke-width="{0.1*s:.1f}" opacity="0.85"/>')
    inner += rect(p, -1.75, 0.6, -1.4, 7.4, "#FFFFFF", 'opacity="0.16"')
    o.append(clipped(p, body, "url(#kunGlass)", inner, None, smooth=False))
    o.append(shape(p, body, "none", "url(#limitedH)", 0.1 * s, smooth=False, extra='filter="url(#glowS)"'))
    o.append(shape(p, body, "none", KE, 2, smooth=False))
    for y in (0, 7.65):
        o.append(iface(p, y, KE, AQUA))
    return "".join(o)


def kun_engine_b(cx, by, s, flame_=True):
    """极光纱尾喷口：圆尾柄 + 发光喷口，尾焰是三条极光纱尾往下飘，夹着星尘水花。"""
    p = L(cx, by, s)
    o = []
    if flame_:
        for seq in ([(-0.6, 0.8), (-1.6, -1.2), (-2.6, -3.0), (-2.3, -5.0)], [(0, 0.8), (0.3, -2.0), (-0.2, -4.0), (0.2, -6.0)],
                    [(0.6, 0.8), (1.6, -1.2), (2.6, -3.0), (2.3, -5.0)]):
            outl = ribbon(seq, [0.3, 0.85, 0.9, 0.08])
            o.append(shape(p, outl, "url(#auroraV)", None, extra='opacity="0.6"') + line(p, seq, "#FFFFFF", 1.6, 0.6))
        o.append(K.flame(p, s, 0.85, 4.6, "kunFlame", "#FFFFFF", 0.8, glow_col=AQUA))
        o.append(dots(p, s, 0, -2.6, 2.6, 2.6, 18, 81, (AQUA, PINK, "#FFFFFF", VIO), (1.8, 3.8)))
        o.append(sparkles(p, s, 0, -2.8, 2.6, 2.6, 10, 82, ("#FFFFFF", AQUA)))
    bulb = [(-2.0, 3.05), (-2.2, 2.4), (-1.6, 1.4), (-0.9, 0.8), (0.9, 0.8), (1.6, 1.4), (2.2, 2.4), (2.0, 3.05)]
    o.append(clipped(p, bulb, "url(#kunBodyB)", lattice(p, s, -2.4, 2.4, 0.7, 3.1, 0.5, AQUA, 0.35)
                     + f'<rect x="{p(-3,3.2)[0]:.1f}" y="{p(-3,3.2)[1]:.1f}" width="{6*s:.1f}" height="{2.5*s:.1f}" fill="url(#tubeShade)" opacity="0.5"/>', KE, 2.2))
    e = p(0, 0.8)
    o.append(f'<ellipse cx="{e[0]:.1f}" cy="{e[1]:.1f}" rx="{0.95*s:.1f}" ry="{0.2*s:.1f}" fill="#FFFFFF" stroke="{AQUA}" stroke-width="2.4" filter="url(#glowS)"/>')
    o.append(iface(p, 3.05, KE, AQUA))
    return "".join(o)


def kun_fins_b(cx, by, s, ghost_=True):
    """座头鲸长鳍：每侧一条长长的胸鳍，前缘一串圆疙瘩，极光渐变，白色斑点。"""
    p = L(cx, by, s)
    o = [ghost(p, "#161A44", "#6A70B0", "#9AA0D0")] if ghost_ else []
    seq = [(2.0, 2.6), (3.0, 2.3), (3.9, 1.3), (4.45, 0.0), (4.65, -1.3)]
    wid = [0.5, 0.58, 0.5, 0.38, 0.05]
    for sg in (-1, 1):
        sq = [(sg * x, y) for x, y in seq]
        outl = ribbon(sq, wid)
        edge = outl[:len(sq)] if sg > 0 else outl[len(sq):][::-1]
        bumps = []
        for k in range(len(edge) - 1):
            for t in (0.25, 0.75):
                x = edge[k][0] + (edge[k + 1][0] - edge[k][0]) * t
                y = edge[k][1] + (edge[k + 1][1] - edge[k][1]) * t
                q = p(x, y)
                bumps.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.15*s*(1-k/5):.1f}" fill="{AQUA}" stroke="{KE}" stroke-width="1.6"/>')
        spots = dots(p, s, sg * 3.3, 1.0, 0.9, 1.0, 9, 90 + sg, ("#FFFFFF",), (1.5, 3.2))
        o.append(clipped(p, outl, "url(#auroraFin)", spots, KE, 2))
        o.append(line(p, offset(sq, 0.12 * sg), "#FFFFFF", 1.4, 0.5))
        o += bumps
    vs = [(0, 1.8), (0.15, 0.6), (0, -0.8)]
    o.append(shape(p, ribbon(vs, [0.25, 0.3, 0.0]), "url(#auroraFin)", KE, 2))
    return "".join(o)


# ================================================================ 套装和说明
ST = dict(col=LIMITED, lab="LIMITED · 限定", lab_dark=True, price="40", cur="scale", bg="#141A4A", inner="limitedH", glow=VIO,
          sub="活动限定 · 不改性能 · 可套在任意档位的")
STA = dict(ST, short="星鲲号 · A 版", effect="星鲲伴飞：10% 本趟金币 ×2",
           flame=("A 星尘水花", "FFFFFF / BFF4FF / 9F8CFF + 水花 FF8AD8", ["#FFFFFF", "#BFF4FF", "#9F8CFF", "#FF8AD8"]))
STB = dict(ST, short="星鲲号 · B 版", effect="星鲲伴飞：10% 本趟金币 ×2",
           flame=("B 极光纱尾", "7FFFE8 / 9F8CFF / FF8AD8 + 星尘", ["#7FFFE8", "#9F8CFF", "#FF8AD8", "#FFFFFF"]))

PARTS = [
    (STA, "鼻锥", "鲲头鼻锥", kun_nose_a, 54, 40, [
        ("造型", ["鲸头朝上：鳞甲、白下颚、发光眼、金冠刃"]),
        ("材质", ["头 SmoothPlastic 深蓝 · 下颚白", "冠刃 Metal 金 · 眼 Neon 青"]),
        ("纹理", ["tx_kun_scale 金纹鳞甲（A-E4 同款）"]),
        ("特效", ["眼睛眨眼（Decal 换帧）· 冠刃", "星芒 Particle ×1"])], "A 版"),
    (STA, "燃料舱", "鲲身舱", kun_tank_a, 29, 40, [
        ("造型", ["鳞甲身 + 体侧旋涡星系 + 白腹喉褶"]),
        ("材质", ["身 SmoothPlastic 深蓝 · 腹白", "金线 Neon 金"]),
        ("纹理", ["tx_kun_scale · 星系 fx_swirl 粉紫"]),
        ("特效", ["星系 UV 转 · 星斑闪", "Particle ×1"])], "A 版"),
    (STA, "发动机", "鲲尾发动机", kun_engine_a, 37, -1, [
        ("造型", ["尾柄收窄接一对金边鲸尾"]),
        ("材质", ["尾 SmoothPlastic 深蓝 · 尾边 Neon 金"]),
        ("纹理", ["tx_kun_scale"]),
        ("特效", ["鲸尾上下摆（Tween ±12°）", "鲸尾形尾焰 Beam + 水花 Particle ×1"])], "A 版"),
    (STA, "尾翼", "鹏翼尾翼", kun_fins_a, 39, 98, [
        ("造型", ["每侧五片金边飞羽扇形展开 + 金翼骨"]),
        ("材质", ["羽 Glass 蓝紫（透明 0.3）· 羽边 Neon 金", "翼骨 Metal 金"]),
        ("纹理", ["tx_kun_feather 羽纹（新做）"]),
        ("特效", ["飞羽慢扇（Tween）· 羽尖星芒", "Particle ×1"])], "A 版"),
    (STB, "鼻锥", "星海鲸头", kun_nose_b, 54, 40, [
        ("造型", ["圆脑袋 + 大眼睛微笑 + 头顶星星泉"]),
        ("材质", ["头 SmoothPlastic 蓝 · 下巴白 · 眼 Neon", "腮红 SmoothPlastic 粉"]),
        ("纹理", ["tx_kun_face 表情（Decal，新做）"]),
        ("特效", ["星星泉 Particle ×1（往上喷再落）", "眼睛眨眼 · 腮红"])], "B 版"),
    (STB, "燃料舱", "宇宙鲸腹舱", kun_tank_b, 29, 40, [
        ("造型", ["透明鲸肚子里装着星云和小星系"]),
        ("材质", ["外壳 Glass（透明 0.4）· 鲸骨 Metal 金", "边 Neon 极光渐变"]),
        ("纹理", ["舱内 tx_nebula 星云（新做）"]),
        ("特效", ["星云 UV 慢漂 · 星系 SpinFX", "星点 Particle ×1"])], "B 版"),
    (STB, "发动机", "极光纱尾喷口", kun_engine_b, 37, -1, [
        ("造型", ["圆尾柄 + 三条极光纱尾往下飘"]),
        ("材质", ["尾柄 SmoothPlastic 蓝 · 喷口 Neon", "纱尾 Beam 极光色"]),
        ("纹理", ["tx_aurora 极光带（土星 / 天王星共用）"]),
        ("特效", ["纱尾 Beam ×3 波动 · 星尘水花", "Particle ×1"])], "B 版"),
    (STB, "尾翼", "座头鲸长鳍", kun_fins_b, 39, 98, [
        ("造型", ["每侧一条长胸鳍，前缘一串圆疙瘩"]),
        ("材质", ["鳍 SmoothPlastic 极光渐变 · 疙瘩 Neon 青"]),
        ("纹理", ["tx_aurora · 白斑 Decal"]),
        ("特效", ["长鳍缓慢划水（Tween）", "疙瘩依次亮"])], "B 版"),
]


def compose(e, f, t, n):
    return lambda cx, gy, s: e(cx, gy, s) + f(cx, gy - 3.4 * s, s, False) + t(cx, gy - 3.4 * s, s) + n(cx, gy - 11.4 * s, s)


def defs_g5():
    return K.defs_common() + f"""
<linearGradient id="kunBody" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#0A0E3A"/><stop offset="0.35" stop-color="#3552D8"/><stop offset="0.7" stop-color="#2A40B8"/><stop offset="1" stop-color="#0A0E3A"/></linearGradient>
<linearGradient id="kunBodyB" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#6F8CFF"/><stop offset="0.5" stop-color="#3552D8"/><stop offset="1" stop-color="#16206E"/></linearGradient>
<linearGradient id="bellyG" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#C9D2F5"/></linearGradient>
<radialGradient id="galaxyG" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.3" stop-color="#FF8AE0"/><stop offset="0.65" stop-color="#B05CFF"/><stop offset="1" stop-color="#B05CFF" stop-opacity="0"/></radialGradient>
<linearGradient id="kunFlame" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.3" stop-color="#BFF4FF"/><stop offset="0.65" stop-color="#9F8CFF"/><stop offset="1" stop-color="#FF8AD8" stop-opacity="0.15"/></linearGradient>
<linearGradient id="crownG" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.5" stop-color="{GOLD}"/><stop offset="1" stop-color="#B8862E"/></linearGradient>
<linearGradient id="featherG" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#9FB4FF" stop-opacity="0.95"/><stop offset="1" stop-color="#3A3AB8" stop-opacity="0.85"/></linearGradient>
<linearGradient id="kunGlass" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#1A1A5A"/><stop offset="1" stop-color="#0C0A30"/></linearGradient>
<linearGradient id="auroraV" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#7FFFE8"/><stop offset="0.5" stop-color="#9F8CFF"/><stop offset="1" stop-color="#FF8AD8" stop-opacity="0.2"/></linearGradient>
<linearGradient id="auroraFin" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#7FFFE8"/><stop offset="0.5" stop-color="#9F8CFF"/><stop offset="1" stop-color="#FF8AD8"/></linearGradient>
"""


def build():
    W, H = 2400, 1500
    head = K.header("A-G5 · 星鲲号（限定）", "", [], "", W)
    head += pill(32, 88, 214, 34, LIMITED, None, 0, 1) + text(139, 111, "星鲲号 · 限定 · A 版", 17, "#3A2400", 900, "middle")
    head += text(258, 111, "鲲鹏本体：鲲头 + 鳞甲星系 + 鲸尾 + 鹏翼", 16, "#DCD8FF", 700)
    head += pill(760, 88, 214, 34, LIMITED, None, 0, 1) + text(867, 111, "星鲲号 · 限定 · B 版", 17, "#3A2400", 900, "middle")
    head += text(986, 111, "星海鲸：圆脑袋 + 宇宙鲸腹 + 极光纱尾 + 长鳍", 16, "#DCD8FF", 700)
    rules = [K.RULES[0],
             ("#FF8AD8", "获得", ["活动兑换台用鲲鳞换，暂定 40 / 件（4 件约 150）", "不卖 Robux；可重复兑换合成闪光"]),
             ("#9FF3FF", "认星鲲", ["沿用 A-E4 星鲲：深蓝金纹鳞甲、白腹、金冠、星系", "边框 = 限定极光色（不排级）"]),
             K.RULES[3]]
    tex = [("#7FE3FF", "新做贴图", ["tx_kun_scale 金纹鳞甲（和 M7 星鲲共用）", "tx_kun_feather · tx_kun_face · tx_nebula"]),
           ("#7FE3FF", "现有贴图", ["fx_swirl 改粉紫做星系 · fx_sparkle 星芒"]),
           ("#FF9A5A", "Roblox 材质", ["SmoothPlastic 深蓝 / 白 · Metal 金 · Glass", "发光一律 Neon"])]
    side = K.side_panel(1732, 140, 640, 1336, [(compose(kun_engine_a, kun_fins_a, kun_tank_a, kun_nose_a), STA),
                                               (compose(kun_engine_b, kun_fins_b, kun_tank_b, kun_nose_b), STB)],
                        [STA, STB], rules, tex, s=17, rh=530)
    parts = [(st, slot, name, fn, sc, off, spec, tag) for st, slot, name, fn, sc, off, spec, tag in PARTS]
    return K.sheet(W, H, head, parts, side, defs_g5())


def exploded(x, y, w, h):
    """分件建模参考：4 件同一比例并排，标堆叠高度和接口环。"""
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="{LIMITED}" stroke-opacity="0.6" stroke-width="2"/>']
    o.append(text(x + 22, y + 42, "分件 · 建模参考（同一比例，1 格 = 38 px）", 26, "#FFFFFF", 800))
    o.append(text(x + 22, y + 70, "只锁接口环 4.4 和堆叠高度；轮廓、长鳍、纱尾都按图做，飞行时纱尾 / 长鳍 / 星星泉动起来", 16, C["sub"], 600))
    s = 38
    gy = y + h - 120
    o.append(f'<rect x="{x+12}" y="{y+86}" width="{w-24}" height="{h-98}" rx="14" fill="#100D2E"/>')
    o.append(f'<line x1="{x+30}" y1="{gy}" x2="{x+w-30}" y2="{gy}" stroke="#4E4596" stroke-width="2" stroke-dasharray="8 8"/>')
    items = [(kun_nose_b, "鼻锥 · 星海鲸头", "高 3.4（星星泉另外 +1.2）", 0, 0.22),
             (kun_tank_b, "燃料舱 · 宇宙鲸腹", "高 8 · 宽 4.8", 0, 0.42),
             (kun_engine_b, "发动机 · 极光纱尾喷口", "高 3.4 · 纱尾长约 6", 6.3, 0.62),
             (kun_fins_b, "尾翼 · 座头鲸长鳍", "翼展 9.3 · 挂在燃料舱底 0–3.4", 1.5, 0.84)]
    for fn, name, dim, lift, fx in items:
        cx = x + w * fx - 60
        by = gy - lift * s
        o.append(fn(cx, by, s))
        o.append(text(cx, gy + 42, name, 19, LIMITED, 900, "middle"))
        o.append(text(cx, gy + 68, dim, 15, "#DCD8FF", 700, "middle"))
        top = by - (8 if fn is kun_tank_b else 3.4) * s
        if fn is not kun_fins_b:
            lx = cx - 3.0 * s
            o.append(f'<line x1="{lx:.1f}" y1="{by:.1f}" x2="{lx:.1f}" y2="{top:.1f}" stroke="#8C86BE" stroke-width="1.6"/>'
                     f'<line x1="{lx-6:.1f}" y1="{by:.1f}" x2="{lx+6:.1f}" y2="{by:.1f}" stroke="#8C86BE" stroke-width="1.6"/>'
                     f'<line x1="{lx-6:.1f}" y1="{top:.1f}" x2="{lx+6:.1f}" y2="{top:.1f}" stroke="#8C86BE" stroke-width="1.6"/>')
    return "".join(o)


def build_final():
    W, H = 2400, 1500
    head = K.header("A-G5 · 星鲲号 · 定稿", "", [], "", W, "定稿")
    head += pill(32, 88, 214, 34, LIMITED, None, 0, 1) + text(139, 111, "星鲲号 · 限定 · B 版", 17, "#3A2400", 900, "middle")
    head += text(258, 111, "星海鲸：圆脑袋星星泉 + 宇宙鲸腹 + 极光纱尾 + 座头鲸长鳍（12-09 用户选 B 版）", 16, "#DCD8FF", 700)
    rules = [K.RULES[0],
             ("#FF8AD8", "获得", ["活动兑换台用鲲鳞换，暂定 40 / 件（4 件约 150）", "不卖 Robux；可重复兑换合成闪光"]),
             ("#9FF3FF", "认星鲲", ["星鲲的 Q 版：蓝身白下巴、金色鲸骨、星系、极光", "边框 = 限定极光色（不排级）"]),
             K.RULES[3]]
    tex = [("#7FE3FF", "新做贴图", ["tx_kun_face 表情 Decal · tx_nebula 星云", "tx_aurora 极光带（纱尾 / 长鳍共用）"]),
           ("#7FE3FF", "现有贴图", ["fx_swirl 改粉紫做星系 · fx_sparkle 星芒"]),
           ("#FF9A5A", "Roblox 材质", ["SmoothPlastic 蓝 / 白 / 粉 · Metal 金 · Glass", "发光一律 Neon"])]
    stb = dict(STB, short="星鲲号 · B 版")
    side = K.side_panel(1732, 140, 640, 1336, [(compose(kun_engine_b, kun_fins_b, kun_tank_b, kun_nose_b), stb)],
                        [stb], rules, tex, s=18, rh=530)
    parts = [pt for pt in PARTS if pt[-1] == "B 版"]
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>', head]
    cw = (W - 688 - 28 - 3 * 16) / 4
    for i, pt in enumerate(parts):
        body.append(K.card(28 + i * (cw + 16), 140, cw, 660, *pt[:-1], None))
    body.append(exploded(28, 816, 1688, 660))
    body.append(side)
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{G.defs()}{defs_g5()}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    final = len(sys.argv) > 1 and sys.argv[1].upper() == "F"
    out = OUT_DIR / ("A-G5_星鲲号_定稿.png" if final else "A-G5_星鲲号_AB版.png")
    render(build_final() if final else build(), 2400, 1500, str(out))
    print(out)
