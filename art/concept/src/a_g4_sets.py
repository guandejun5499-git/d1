"""A-G4 星球套装 · 第二期（12-09 用户：第一期通过，第二期也画 A / B 两版对比）。
土星 · 星环（传说）、天王星 · 冰晶（神话）、海王星 · 深渊（神话），每套 4 件。
用法：python a_g4_sets.py A|B|F → rocket_sets/A-G4_土星天王星海王星套装_A版.png / _B版.png / _定稿.png（F = 12-09 用户选件）
规则同第一期 v2：只锁接口环 4.4 和堆叠高度（鼻锥 3.4、燃料舱 8、发动机 3.4），宽 ≤ 6、翼展 ≤ 9.5。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from g_kit import *  # noqa: F401,F403
import g_kit as K

# ---------------------------------------------------------------- 颜色
SAT_C, SAT_T, SAT_B, SAT_N = "#F2DDA4", "#D8B27A", "#A87A44", "#FFD66B"
SAT_E = "#6E4A1E"
ICE, ICE_M, ICE_D, ICE_N, ICE_E = "#BFF4FF", "#6FDCEB", "#2F8FB0", "#7FF7FF", "#0E4A63"
ABY_D, ABY_M, ABY_L, BIO, BIO2, ABY_E = "#0A1640", "#1B3A9A", "#3F7BFF", "#3BF0FF", "#C04BFF", "#050B26"


def sat_layers(w):
    return [(1.0, "#E9D7AE", w, 0.95), (0.9, "#C9A66E", w * 0.8, 0.95), (0.81, "#F7ECCF", w * 0.6, 0.9), (0.73, "#A9874F", w * 0.4, 0.8)]


def barrel(r0, bulge, y0=0.35, y1=7.65, n=16):
    side = [(r0 + bulge * math.sin(math.pi * (y - y0) / (y1 - y0)), y) for y in [y0 + (y1 - y0) * i / n for i in range(n + 1)]]
    return [(-x, y) for x, y in side] + [(x, y) for x, y in reversed(side)]


def circ(x, y, r, n=36):
    return [(x + r * math.cos(t), y + r * math.sin(t)) for t in [2 * math.pi * i / n for i in range(n)]]


def bell(top=1.4, mid=1.55, bot=2.4, yb=0.25):
    return [(-top, 3.05), (-mid, 2.35), (-bot * 0.93, 0.8), (-bot, yb), (bot, yb), (bot * 0.93, 0.8), (mid, 2.35), (top, 3.05)]


def rpt(c, x, y, ang):
    a = math.radians(ang)
    dx, dy = x - c[0], y - c[1]
    return (c[0] + dx * math.cos(a) - dy * math.sin(a), c[1] + dx * math.sin(a) + dy * math.cos(a))


def snowflake(p, s, x, y, r, col=ICE_N, w=None, ang=0):
    w = w or 0.07 * s
    o = []
    for k in range(6):
        a = math.radians(ang + k * 60)
        tip = (x + r * math.cos(a), y + r * math.sin(a))
        o.append(neon(p, [(x, y), tip], col, w, smooth=False))
        for t, l in ((0.55, 0.38), (0.8, 0.24)):
            b = (x + r * t * math.cos(a), y + r * t * math.sin(a))
            for sg in (-1, 1):
                a2 = a + sg * math.radians(55)
                o.append(line(p, [b, (b[0] + r * l * math.cos(a2), b[1] + r * l * math.sin(a2))], col, w * 0.8, smooth=False))
    return "".join(o)


# ================================================================ 土星 · 星环  A
def sat_nose_a(cx, by, s):
    """六角极涡鼻锥：六棱台，顶面是土星北极的六角风暴，腰上绕一道小环。"""
    p = L(cx, by, s)
    o = [halo(p, s, 0, 2, 2.4, SAT_N, 0.18)]
    c = p(0, 1.25)
    o.append(ring_set(c, 2.75 * s, 0.5 * s, sat_layers(0.12 * s), "back", -8))
    out = [(-2.1, 0.35), (-0.85, 2.75), (0.85, 2.75), (2.1, 0.35)]
    inner = "".join(band(p, y, y + h, col, -3, 3, 0.05, int(y * 10)) for y, h, col in
                    ((0.6, 0.25, SAT_T), (1.1, 0.12, SAT_B), (1.5, 0.3, SAT_T), (2.1, 0.1, SAT_B), (2.4, 0.15, "#E8C890")))
    inner += poly([p(-2.1, 0.35), p(-0.85, 2.75), p(-0.42, 2.75), p(-1.05, 0.35)], "#000000", 'opacity="0.18"')
    inner += poly([p(2.1, 0.35), p(0.85, 2.75), p(0.42, 2.75), p(1.05, 0.35)], "#3A2214", 'opacity="0.35"')
    o.append(clipped(p, out, "url(#satBody)", inner, SAT_E, 2.2, smooth=False))
    for x0, x1 in ((-1.05, -0.42), (1.05, 0.42)):
        o.append(line(p, [(x0, 0.35), (x1, 2.75)], "#FFF3D0", 1.6, 0.6, smooth=False))
    hexa = [(-0.85, 2.75), (-0.42, 2.97), (0.42, 2.97), (0.85, 2.75), (0.42, 2.53), (-0.42, 2.53)]
    o.append(poly([p(*q) for q in hexa], "url(#hexStorm)", f'stroke="{SAT_N}" stroke-width="2.4" filter="url(#glowS)"'))
    o.append(swirl(p, s, 0, 2.75, 0.62, 1.6, "#E8FCFF", 2, 0.9, 0.3))
    o.append(neon(p, [(0, 2.8), (0.05, 3.15), (-0.04, 3.45)], "#9FF3FF", 0.06 * s))
    o.append(ring_set(c, 2.75 * s, 0.5 * s, sat_layers(0.12 * s), "front", -8))
    o.append(sparkles(p, s, 0, 1.25, 2.7, 0.45, 9, 3, ("#FFFFFF", "#CFE6FF")))
    o.append(iface(p, 0, SAT_E, SAT_N))
    return "".join(o)


def sat_tank_a(cx, by, s):
    """星环舱：土星条带的鼓形舱，腰上套一圈多道星环（中间有卡西尼缝），环上挂土卫六。"""
    p = L(cx, by, s)
    o = [halo(p, s, 0, 4, 3.4, SAT_N, 0.16)]
    c, tilt = p(0, 4.4), -8
    o.append(ring_set(c, 3.0 * s, 0.62 * s, sat_layers(0.2 * s), "back", tilt))
    inner = "".join(band(p, y, y + h, col, -3, 3, 0.07, int(y * 10)) for y, h, col in
                    ((1.0, 0.5, SAT_T), (1.9, 0.18, SAT_B), (2.6, 0.7, "#E8C890"), (3.7, 0.25, SAT_B), (5.2, 0.6, SAT_T),
                     (6.1, 0.15, SAT_B), (6.6, 0.45, "#E8C890")))
    inner += f'<rect x="{p(-3,8)[0]:.1f}" y="{p(-3,8)[1]:.1f}" width="{6*s:.1f}" height="{8*s:.1f}" fill="url(#tubeShade)"/>'
    o.append(clipped(p, barrel(1.95, 0.3), SAT_C, inner, SAT_E, 2.2, smooth=False))
    o.append(ring_set(c, 3.0 * s, 0.62 * s, sat_layers(0.2 * s), "front", tilt))
    m = rpt(c, c[0] + 3.0 * s * 0.92 * math.cos(0.55), c[1] + 0.62 * s * 0.92 * math.sin(0.55), tilt)
    o.append(sphere(m, 0.32 * s, "#E89A4A", "#7A4A1E"))
    o.append(sparkles(p, s, 0, 4.3, 3.0, 0.6, 12, 4, ("#FFFFFF", "#CFE6FF")))
    for y in (0, 7.65):
        o.append(iface(p, y, SAT_E, SAT_N))
    return "".join(o)


def sat_engine_a(cx, by, s, flame_=True):
    """环形塞式喷口：中间一根塞锥，外面一圈环当喷口，火从环里一圈喷出贴着塞锥收拢。"""
    p = L(cx, by, s)
    o = []
    if flame_:
        o.append(flame(p, s, 2.3, 6.6, "satFlame", "#FFFFFF", 1.2, core_w=0.28, glow_col=SAT_N))
        o.append(sparkles(p, s, 0, -2.6, 2.4, 2.4, 16, 7, ("#FFFFFF", "#CFE6FF", SAT_N)))
    c = p(0, 1.6)
    o.append(ring_half(c, 2.55 * s, 0.55 * s, SAT_B, 0.5 * s, "back"))
    o.append(shape(p, [(-1.75, 3.05), (-1.95, 2.25), (1.95, 2.25), (1.75, 3.05)], "url(#satMetal)", SAT_E, smooth=False))
    o.append(poly([p(-1.05, 2.3), p(1.05, 2.3), p(0.16, -0.55), p(-0.16, -0.55)], "url(#satMetal)", f'stroke="{SAT_E}" stroke-width="2"'))
    o.append(f'<ellipse cx="{c[0]:.1f}" cy="{c[1]+0.05*s:.1f}" rx="{2.1*s:.1f}" ry="{0.4*s:.1f}" fill="none" stroke="#FFF4C8" stroke-width="{0.12*s:.1f}" filter="url(#glowS)"/>')
    o.append(ring_half(c, 2.55 * s, 0.55 * s, SAT_B, 0.5 * s, "front"))
    o.append(ring_set(c, 2.55 * s, 0.55 * s, sat_layers(0.14 * s), "front"))
    o.append(dots(p, s, 0, 1.25, 2.3, 0.2, 10, 8, ("#FFFFFF", "#DDE8FF")))
    o.append(iface(p, 3.05, SAT_E, SAT_N))
    return "".join(o)


def sat_fins_a(cx, by, s, ghost_=True):
    """环片尾翼：每侧一片弯月形环片，片上是星环的同心条纹和卡西尼缝。"""
    p = L(cx, by, s)
    o = [ghost(p)] if ghost_ else []
    seq = [(2.0, 2.9), (3.0, 2.78), (3.9, 2.05), (4.45, 0.85), (4.5, -0.4), (4.2, -1.3)]
    wid = [0.42, 0.55, 0.55, 0.45, 0.3, 0.04]
    for sg in (-1, 1):
        sq = [(sg * x, y) for x, y in seq]
        outl = ribbon(sq, wid)
        inner = (line(p, offset(sq, -0.22 * sg), "#C9A66E", 0.16 * s) + line(p, offset(sq, 0.02 * sg), "#2A2050", 0.05 * s, 0.8)
                 + line(p, offset(sq, 0.2 * sg), "#F7ECCF", 0.12 * s))
        o.append(clipped(p, outl, "#E9D7AE", inner, SAT_E, 2))
        edge = ribbon(sq, wid)[:len(sq)]
        o.append(line(p, edge if sg > 0 else ribbon(sq, wid)[len(sq):][::-1], SAT_N, 0.06 * s, 0.9, extra='filter="url(#glowS)"'))
        o.append(sparkles(p, s, sg * 4.3, -0.6, 0.5, 0.8, 4, 20 + sg, ("#FFFFFF", "#CFE6FF")))
    vs = [(0, 2.0), (0.22, 0.8), (0.12, -0.5), (-0.25, -1.2)]
    o.append(clipped(p, ribbon(vs, [0.3, 0.3, 0.2, 0.03]), "#E9D7AE", line(p, vs, "#C9A66E", 0.12 * s), SAT_E, 2))
    return "".join(o)


# ================================================================ 土星 · 星环  B
def sat_nose_b(cx, by, s):
    """土星球鼻锥：短锥座上托一颗带环的小土星，两颗小卫星。"""
    p = L(cx, by, s)
    o = [halo(p, s, 0, 2.3, 2.3, SAT_N, 0.2)]
    o.append(clipped(p, [(-2.1, 0.35), (-1.65, 1.15), (-0.75, 1.7), (0.75, 1.7), (1.65, 1.15), (2.1, 0.35)], "url(#satMetal)",
                     band(p, 0.75, 0.9, SAT_N, -3, 3, 0.02, 1, 0.7), SAT_E, 2.2, smooth=False))
    c, tilt, r = p(0, 2.45), -18, 0.95
    o.append(ring_set(c, 1.9 * s, 0.42 * s, sat_layers(0.11 * s), "back", tilt))
    o.append(clipped(p, circ(0, 2.45, r), SAT_C, "".join(band(p, 2.45 + d, 2.45 + d + h, col, -2, 2, 0.04, k)
                                                       for k, (d, h, col) in enumerate(((-0.7, 0.2, SAT_T), (-0.35, 0.1, SAT_B), (0.05, 0.28, SAT_T), (0.5, 0.12, SAT_B))))
                     + f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r*s:.1f}" fill="url(#roundShade)"/>', SAT_E, 2, smooth=False))
    o.append(ring_set(c, 1.9 * s, 0.42 * s, sat_layers(0.11 * s), "front", tilt))
    for x, y, rr, col in ((-1.75, 3.1, 0.14, "#E89A4A"), (1.6, 1.95, 0.1, "#DDE8FF")):
        o.append(sphere(p(x, y), rr * s, col))
    o.append(sparkles(p, s, 0, 2.5, 2, 0.8, 7, 11, ("#FFFFFF",)))
    o.append(iface(p, 0, SAT_E, SAT_N))
    return "".join(o)


def sat_tank_b(cx, by, s):
    """层叠环舱：细芯柱上叠五层星环盘，中间那层最大，像一座环塔。"""
    p = L(cx, by, s)
    o = [halo(p, s, 0, 4, 3.3, SAT_N, 0.15)]
    disks = [(1.2, 2.5), (2.55, 2.8), (3.95, 3.0), (5.35, 2.8), (6.75, 2.5)]
    for y, rx in disks:
        o.append(ring_set(p(0, y), rx * s, 0.5 * s, sat_layers(0.24 * s), "back"))
    o.append(clipped(p, [(-1.25, 0.35), (-1.25, 7.65), (1.25, 7.65), (1.25, 0.35)], "url(#satMetal)",
                     neon(p, [(0, 0.5), (0, 7.5)], SAT_N, 0.06 * s, smooth=False), SAT_E, 2, smooth=False))
    for k, (y, rx) in enumerate(disks):
        c = p(0, y)
        o.append(ring_set(c, rx * s, 0.5 * s, sat_layers(0.24 * s), "front"))
        rng = random.Random(30 + k)
        for _ in range(5):
            t = rng.uniform(0.3, 2.8)
            q = (c[0] + rx * s * 0.86 * math.cos(t), c[1] + 0.5 * s * 0.86 * math.sin(t))
            o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{rng.uniform(1.4,2.6):.1f}" fill="#FFFFFF" opacity="0.8"/>')
    for y in (0, 7.65):
        o.append(iface(p, y, SAT_E, SAT_N))
    return "".join(o)


def sat_engine_b(cx, by, s, flame_=True):
    """冰环护卫喷口：金色钟形喷口，外面一圈冰块环绕着转。"""
    p = L(cx, by, s)
    o = []
    if flame_:
        o.append(flame(p, s, 2.1, 6.0, "satFlame", "#FFFFFF", 0.25, glow_col=SAT_N))
        o.append(sparkles(p, s, 0, -2.6, 2.2, 2.3, 12, 9, ("#FFFFFF", "#CFE6FF")))
    c, tilt = p(0, 1.45), -12
    rng = random.Random(4)
    chunks = []
    for k in range(14):
        t = 2 * math.pi * k / 14 + rng.uniform(-0.1, 0.1)
        q = rpt(c, c[0] + 2.85 * s * math.cos(t), c[1] + 0.6 * s * math.sin(t), tilt)
        r = rng.uniform(0.17, 0.3) * s
        poly_ = [(q[0] + r * math.cos(a) * rng.uniform(0.7, 1.1), q[1] + r * math.sin(a) * rng.uniform(0.7, 1.1)) for a in [i * math.pi / 3 for i in range(6)]]
        chunks.append((math.sin(t), poly(poly_, "#E6F0FF", 'stroke="#7A8FC0" stroke-width="1.6"')))
    o.append(ring_half(c, 2.85 * s, 0.6 * s, "#CFE6FF", 2, "back", tilt, 0.5))
    o += [d for sn, d in chunks if sn < 0]
    o.append(clipped(p, bell(), "url(#satMetal)", "".join(band(p, y, y + 0.1, SAT_N, -3, 3, 0.01, int(y * 10), 0.8) for y in (2.6, 1.6, 0.7)),
                     SAT_E, 2.2, smooth=False))
    e = p(0, 0.25)
    o.append(f'<ellipse cx="{e[0]:.1f}" cy="{e[1]:.1f}" rx="{2.25*s:.1f}" ry="{0.36*s:.1f}" fill="#FFF4C8" stroke="{SAT_E}" stroke-width="2" filter="url(#glowS)"/>')
    o.append(ring_half(c, 2.85 * s, 0.6 * s, "#CFE6FF", 2, "front", tilt, 0.7))
    o += [d for sn, d in chunks if sn >= 0]
    o.append(iface(p, 3.05, SAT_E, SAT_N))
    return "".join(o)


def sat_fins_b(cx, by, s, ghost_=True, layer="all"):
    """环翼：一整圈星环绕在燃料舱底部当尾翼，三根支杆连着舱体。"""
    p = L(cx, by, s)
    o = []
    c = p(0, 1.0)
    lay = sat_layers(0.36 * s)
    if layer in ("all", "back"):
        if ghost_:
            o.append(ghost(p))
        o.append(ring_set(c, 4.5 * s, 1.0 * s, lay, "back"))
        for sg in (-1, 1):
            o.append(line(p, [(sg * 1.9, 2.2), (sg * 3.1, 1.75), (sg * 4.1, 1.15)], SAT_E, 0.26 * s) + line(p, [(sg * 1.9, 2.2), (sg * 3.1, 1.75), (sg * 4.1, 1.15)], SAT_T, 0.13 * s))
    if layer in ("all", "front"):
        o.append(line(p, [(0, 0.4), (0, 0.05)], SAT_E, 0.26 * s, smooth=False) + line(p, [(0, 0.4), (0, 0.05)], SAT_T, 0.13 * s, smooth=False))
        o.append(ring_set(c, 4.5 * s, 1.0 * s, lay, "front"))
        o.append(ring_half(c, 4.5 * s * 1.06, 1.0 * s * 1.06, SAT_N, 0.05 * s, "front", 0, 0.9, True))
        o.append(sparkles(p, s, 0, 0.2, 4.2, 0.4, 10, 13, ("#FFFFFF", "#CFE6FF")))
    return "".join(o)


# ================================================================ 天王星 · 冰晶  A
def ura_nose_a(cx, by, s):
    """冰晶簇鼻锥：五根六棱冰晶从雪堆里长出来，中间最高，芯里透青光。"""
    p = L(cx, by, s)
    o = [halo(p, s, 0, 2, 2.4, ICE_N, 0.22)]
    for x, h, w, a in ((-1.7, 0.95, 0.5, 40), (1.75, 0.85, 0.5, -42), (-1.0, 1.75, 0.85, 22), (1.05, 1.55, 0.8, -24)):
        o.append(crystal(p, x, 0.65, w, h, a))
    o.append(crystal(p, 0, 0.7, 1.25, 2.75))
    o.append(neon(p, [(0.05, 1.0), (0.05, 2.75)], ICE_N, 0.07 * s, smooth=False))
    o.append(shape(p, [(-2.2, 0.35), (-2.05, 0.75), (-1.2, 1.0), (0, 1.1), (1.2, 1.0), (2.05, 0.75), (2.2, 0.35)], "#F2FDFF", "#5FA8C8", 2))
    o.append(sparkles(p, s, 0, 2.2, 2.2, 1.4, 10, 5, ("#FFFFFF", ICE_N)))
    o.append(dots(p, s, 0, 2.0, 2.2, 1.5, 14, 6, ("#FFFFFF",), (1, 2.2)))
    o.append(iface(p, 0, ICE_E, ICE_N))
    return "".join(o)


def ura_tank_a(cx, by, s):
    """冰封舱：发光的青色舱芯被冻在一块不规则冰块里，冰面有裂纹，底部挂冰柱。"""
    p = L(cx, by, s)
    o = [halo(p, s, 0, 4, 3.3, ICE_N, 0.2)]
    o.append(clipped(p, [(-1.45, 0.6), (-1.45, 7.4), (1.45, 7.4), (1.45, 0.6)], "url(#iceCore)",
                     snowflake(p, s, 0, 4.0, 1.15, "#FFFFFF", 0.07 * s) + band(p, 1.6, 1.7, "#FFFFFF", -2, 2, 0.02, 3, 0.5) + band(p, 6.3, 6.4, "#FFFFFF", -2, 2, 0.02, 4, 0.5),
                     ICE_E, 2, smooth=False))
    shell = jitter([(-2.55, 0.9), (-2.7, 2.6), (-2.45, 4.2), (-2.75, 5.9), (-2.5, 7.3), (-1.2, 7.55), (1.3, 7.5), (2.6, 7.2),
                    (2.75, 5.6), (2.45, 4.0), (2.7, 2.4), (2.5, 0.9), (1.0, 0.72), (-1.1, 0.76)], 0.05, 2)
    facets = "".join(poly([p(*a), p(*b), p(*c)], "#FFFFFF", f'opacity="{op}"') for a, b, c, op in
                     (((-2.7, 2.6), (-1.6, 3.4), (-2.45, 4.2), 0.3), ((2.75, 5.6), (1.7, 6.2), (2.6, 7.2), 0.25), ((-2.5, 7.3), (-1.2, 7.55), (-1.6, 6.6), 0.35),
                      ((2.7, 2.4), (1.8, 1.7), (2.5, 0.9), 0.2)))
    cracks = (line(p, [(-2.45, 4.2), (-1.6, 4.5), (-1.2, 5.2)], "#FFFFFF", 2, 0.7, smooth=False)
              + line(p, [(2.45, 4.0), (1.7, 3.5), (1.5, 2.6), (0.9, 2.3)], "#FFFFFF", 2, 0.7, smooth=False))
    o.append(clipped(p, shell, "#BFF4FF", facets + cracks, "#E8FDFF", 2.6, smooth=False).replace('fill="#BFF4FF"', 'fill="#BFF4FF" fill-opacity="0.42"', 1))
    o.append(shape(p, [(-2.5, 7.3), (-1.8, 7.6), (-0.6, 7.72), (0.6, 7.7), (1.8, 7.55), (2.6, 7.2), (2.0, 7.1), (0.8, 7.3), (-0.6, 7.28), (-1.8, 7.12)], "#F2FDFF", "#5FA8C8", 1.6))
    for x, ln in ((-2.2, 0.5), (-1.5, 0.35), (-0.6, 0.45), (0.4, 0.3), (1.3, 0.5), (2.1, 0.38)):
        o.append(poly([p(x - 0.17, 0.9), p(x + 0.17, 0.88), p(x + 0.02, 0.88 - ln)], "#DFFBFF", f'stroke="#5FA8C8" stroke-width="1.4"'))
    o.append(sparkles(p, s, 0, 4, 2.7, 3.6, 8, 9, ("#FFFFFF",)))
    for y in (0, 7.65):
        o.append(iface(p, y, ICE_E, ICE_N))
    return "".join(o)


def ura_engine_a(cx, by, s, flame_=True):
    """霜雾喷口：冻住的钟形喷口，口沿结冰挂冰柱，两边冒白色冷雾，喷的是冷光焰夹雪花。"""
    p = L(cx, by, s)
    o = []
    if flame_:
        o.append(flame(p, s, 2.1, 6.2, "frostFlame", "#FFFFFF", 0.25, glow_col=ICE_N))
        for k, (x, y, r) in enumerate(((-1.2, -1.6, 0.35), (1.1, -2.6, 0.3), (-0.6, -4.0, 0.25), (1.6, -0.8, 0.22), (0.3, -5.0, 0.2))):
            o.append(snowflake(p, s, x, y, r, "#FFFFFF", 0.04 * s, k * 12))
    o.append(clipped(p, bell(), "url(#iceBody)", band(p, 1.8, 1.95, "#FFFFFF", -3, 3, 0.04, 2, 0.5) + band(p, 0.9, 1.0, "#FFFFFF", -3, 3, 0.04, 3, 0.4), ICE_E, 2.2, smooth=False))
    crust = jitter([(-2.5, 0.15), (-2.45, 0.75), (-1.6, 0.95), (-0.6, 0.78), (0.5, 0.98), (1.5, 0.8), (2.45, 0.95), (2.5, 0.15)], 0.05, 3)
    o.append(poly([p(*q) for q in crust], "#E8FDFF", f'stroke="#5FA8C8" stroke-width="1.6" stroke-linejoin="round"'))
    e = p(0, 0.2)
    o.append(f'<ellipse cx="{e[0]:.1f}" cy="{e[1]:.1f}" rx="{2.2*s:.1f}" ry="{0.34*s:.1f}" fill="#DFFBFF" stroke="{ICE_E}" stroke-width="2" filter="url(#glowS)"/>')
    for x, ln in ((-2.2, 0.6), (-1.3, 0.4), (-0.3, 0.7), (0.8, 0.45), (1.8, 0.65)):
        o.append(poly([p(x - 0.15, 0.1), p(x + 0.15, 0.1), p(x, 0.1 - ln)], "#F2FDFF", 'stroke="#5FA8C8" stroke-width="1.2"'))
    for sg in (-1, 1):
        for k, (dx, dy, r) in enumerate(((2.7, 0.6, 0.55), (3.0, 1.2, 0.4), (2.6, 1.6, 0.35))):
            q = p(sg * dx, dy)
            o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{r*s:.1f}" fill="#FFFFFF" opacity="0.5" filter="url(#blur3)"/>')
    o.append(iface(p, 3.05, ICE_E, ICE_N))
    return "".join(o)


def ura_fins_a(cx, by, s, ghost_=True):
    """雪花尾翼：每侧半朵大雪花，三根主枝带分叉，根部六角冰核发光。"""
    p = L(cx, by, s)
    o = [ghost(p, "#1A2A3A", "#6A8A9C", "#8AB0C0")] if ghost_ else []

    def arm(a, b, w):
        return (line(p, [a, b], ICE_E, w * 1.45, smooth=False) + line(p, [a, b], ICE, w, smooth=False)
                + line(p, [a, b], "#FFFFFF", w * 0.3, 0.9, smooth=False))
    for sg in (-1, 1):
        hub = (sg * 2.15, 2.3)
        for ang, ln in ((35, 1.7), (-8, 2.5), (-52, 2.95)):
            a = math.radians(ang if sg > 0 else 180 - ang)
            tip = (hub[0] + ln * math.cos(a), hub[1] + ln * math.sin(a))
            for t, l in ((0.45, 0.75), (0.72, 0.5)):
                b = (hub[0] + ln * t * math.cos(a), hub[1] + ln * t * math.sin(a))
                for d in (-1, 1):
                    a2 = a + d * math.radians(55)
                    o.append(arm(b, (b[0] + l * math.cos(a2), b[1] + l * math.sin(a2)), 0.13 * s))
            o.append(arm(hub, tip, 0.2 * s))
            q = p(*tip)
            o.append(star4(q[0], q[1], 0.25 * s, "#FFFFFF") + f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.25*s:.1f}" fill="{ICE_N}" opacity="0.5" filter="url(#blur8)"/>')
        hx = [p(hub[0] + 0.38 * math.cos(t), hub[1] + 0.38 * math.sin(t)) for t in [i * math.pi / 3 for i in range(6)]]
        o.append(poly(hx, "url(#iceCore)", f'stroke="{ICE_E}" stroke-width="2"'))
    o.append(arm((0, 1.9), (0, -0.9), 0.2 * s))
    for t in (0.5, 1.4):
        for d in (-1, 1):
            o.append(arm((0, 1.9 - t), (d * 0.55, 1.9 - t - 0.45), 0.12 * s))
    return "".join(o)


# ================================================================ 天王星 · 冰晶  B
def ura_nose_b(cx, by, s):
    """极光冰锥：透明冰锥裹着极光带，一道竖着的星环绕着它（天王星是躺着转的）。"""
    p = L(cx, by, s)
    o = [halo(p, s, 0, 2, 2.4, ICE_N, 0.2)]
    c = p(0, 1.75)
    lay = [(1.0, "#9FF6FF", 0.16 * s, 0.95), (0.86, "#5FC8E0", 0.1 * s, 0.85), (0.76, "#DFFFFF", 0.05 * s, 0.8)]
    o.append(ring_set(c, 1.95 * s, 0.72 * s, lay, "back", -78))
    cone = [(-2.1, 0.35), (-1.85, 1.25), (-1.35, 2.05), (-0.7, 2.75), (0, 3.4), (0.7, 2.75), (1.35, 2.05), (1.85, 1.25), (2.1, 0.35)]
    inner = (line(p, [(-2.4, 0.9), (-1, 1.3), (0.6, 0.9), (2.4, 1.35)], "#7CFFB0", 0.28 * s, 0.45)
             + line(p, [(-2.4, 1.8), (-0.8, 2.25), (0.8, 1.9), (2.4, 2.3)], "#C98BFF", 0.22 * s, 0.4)
             + line(p, [(-2, 2.7), (-0.4, 2.95), (1.2, 2.6)], ICE_N, 0.16 * s, 0.5)
             + line(p, [(0, 3.4), (-0.85, 0.35)], "#FFFFFF", 2, 0.55, smooth=False) + line(p, [(0, 3.4), (0.65, 0.35)], "#FFFFFF", 1.5, 0.4, smooth=False))
    o.append(clipped(p, cone, "url(#iceBody)", inner, ICE_E, 2.2, smooth=False))
    o.append(ring_set(c, 1.95 * s, 0.72 * s, lay, "front", -78))
    m = rpt(c, c[0] + 1.95 * s * math.cos(0.9), c[1] + 0.72 * s * math.sin(0.9), -78)
    o.append(sphere(m, 0.13 * s, "#DFFBFF"))
    t = p(0, 3.4)
    o.append(star4(t[0], t[1], 0.35 * s, "#FFFFFF") + f'<circle cx="{t[0]:.1f}" cy="{t[1]:.1f}" r="{0.35*s:.1f}" fill="{ICE_N}" opacity="0.5" filter="url(#blur8)"/>')
    o.append(iface(p, 0, ICE_E, ICE_N))
    return "".join(o)


def ura_tank_b(cx, by, s):
    """冰棱柱舱：六棱透明冰柱（侧看三面），柱心冻着一朵发光的大雪花，棱角结霜。"""
    p = L(cx, by, s)
    o = [halo(p, s, 0, 4, 3.3, ICE_N, 0.2)]
    o.append(rect(p, -2.4, 0.35, 2.4, 7.65, "#0C2E48"))
    g = p(0, 4)
    o.append(f'<circle cx="{g[0]:.1f}" cy="{g[1]:.1f}" r="{2.0*s:.1f}" fill="{ICE_N}" opacity="0.35" filter="url(#blur30)"/>')
    o.append(snowflake(p, s, 0, 4, 1.75, "#DFFFFF", 0.09 * s, 0))
    for x0, x1, col, op in ((-2.4, -1.2, ICE_M, 0.45), (-1.2, 1.2, ICE, 0.3), (1.2, 2.4, ICE_D, 0.5)):
        o.append(rect(p, x0, 0.35, x1, 7.65, col, f'fill-opacity="{op}"'))
    for x in (-1.2, 1.2):
        o.append(line(p, [(x, 0.4), (x, 7.6)], "#FFFFFF", 2.4, 0.8, smooth=False))
    o.append(rect(p, -1.0, 0.6, -0.75, 7.4, "#FFFFFF", 'opacity="0.2"'))
    o.append(rect(p, -2.4, 0.35, 2.4, 7.65, "none", f'stroke="{ICE_E}" stroke-width="2.2"'))
    for y0, sg in ((7.65, -1), (0.35, 1)):
        fr = jitter([(-2.45, y0)] + [(-2.4 + 0.4 * i, y0 + sg * (0.45 if i % 2 else 0.2)) for i in range(13)] + [(2.45, y0)], 0.04, int(y0 * 10))
        o.append(poly([p(*q) for q in fr], "#F2FDFF", 'stroke="#5FA8C8" stroke-width="1.4"'))
    o.append(sparkles(p, s, 0, 4, 2.2, 3.4, 8, 15, ("#FFFFFF",)))
    for y in (0, 7.65):
        o.append(iface(p, y, ICE_E, ICE_N))
    return "".join(o)


def ura_engine_b(cx, by, s, flame_=True):
    """冰晶簇喷口：结霜底板下倒挂四根冰晶，每根晶尖喷一道细冷光。"""
    p = L(cx, by, s)
    o = []
    cr = [(-1.7, 1.35, 0.8, 8), (-0.55, 2.0, 0.95, 3), (0.6, 1.85, 0.95, -3), (1.72, 1.3, 0.8, -8)]
    if flame_:
        for x, h, w, a in cr:
            tip = rpt((x, 2.3), x, 2.3 - h, a)
            o.append(flame(p, s, 0.38, 4.6 - h * 0.4, "frostFlame", "#FFFFFF", tip[1] + 0.1, cx=tip[0], core_w=0.5, glow_col=ICE_N))
        o.append(sparkles(p, s, 0, -2.4, 2.4, 2.2, 14, 17, ("#FFFFFF", ICE_N)))
    for x, h, w, a in cr:
        o.append(crystal(p, x, 2.3, w, h, 180 + a))
    o.append(shape(p, jitter([(-2.45, 2.15), (-1.2, 2.3), (0, 2.2), (1.2, 2.32), (2.45, 2.15), (2.2, 3.05), (-2.2, 3.05)], 0.04, 5), "#DFFBFF", "#5FA8C8", 2, smooth=False))
    o.append(iface(p, 3.05, ICE_E, ICE_N))
    return "".join(o)


def ura_fins_b(cx, by, s, ghost_=True):
    """冰刃尾翼：每侧一长一短两片冰刃往后掠，切面分明，外缘青光。"""
    p = L(cx, by, s)
    o = [ghost(p, "#1A2A3A", "#6A8A9C", "#8AB0C0")] if ghost_ else []
    for sg in (-1, 1):
        for seq, wid in (([(2.0, 1.4), (2.8, 0.6), (3.3, -0.3), (3.55, -1.25)], [0.35, 0.32, 0.22, 0.0]),
                         ([(2.0, 3.0), (3.2, 2.2), (4.2, 0.6), (4.75, -1.6)], [0.45, 0.48, 0.36, 0.0])):
            sq = [(sg * x, y) for x, y in seq]
            outl = ribbon(sq, wid)
            half = outl[:len(sq)] + sq[::-1]
            o.append(shape(p, outl, ICE_M, None, smooth=False))
            o.append(shape(p, half, ICE, None, smooth=False))
            o.append(line(p, sq, "#FFFFFF", 1.6, 0.8, smooth=False))
            o.append(shape(p, outl, "none", ICE_E, 2, smooth=False))
            edge = outl[:len(sq)] if sg > 0 else outl[len(sq):][::-1]
            o.append(line(p, edge, ICE_N, 0.05 * s, 0.9, smooth=False, extra='filter="url(#glowS)"'))
    vs = [(0, 1.9), (0, 0.4), (0, -1.3)]
    outl = ribbon(vs, [0.3, 0.25, 0.0])
    o.append(shape(p, outl, ICE, ICE_E, 2, smooth=False) + line(p, vs, "#FFFFFF", 1.5, 0.8, smooth=False))
    return "".join(o)


# ================================================================ 海王星 · 深渊  A
def nep_nose_a(cx, by, s):
    """鮟鱇灯鼻锥：深蓝圆锥像深海鱼头，顶上伸出一根灯杆挂着发光诱饵，侧线一排生物光点。"""
    p = L(cx, by, s)
    o = [halo(p, s, 1.2, 3.5, 1.6, BIO, 0.35)]
    cone = [(-2.1, 0.35), (-2.0, 1.0), (-1.5, 1.9), (-0.7, 2.6), (0.1, 2.85), (0.9, 2.55), (1.6, 1.9), (2.0, 1.0), (2.1, 0.35)]
    inner = (line(p, [(-1.9, 0.9), (-1.3, 1.7), (-0.4, 2.25), (0.6, 2.25), (1.4, 1.7), (1.9, 0.9)], "#050B26", 0.05 * s, 0.6)
             + f'<rect x="{p(-3,3)[0]:.1f}" y="{p(-3,3)[1]:.1f}" width="{6*s:.1f}" height="{3*s:.1f}" fill="url(#tubeShade)" opacity="0.6"/>')
    o.append(clipped(p, cone, "url(#abyssBody)", inner, ABY_E, 2.2))
    for x, y in ((-1.75, 1.05), (-1.3, 1.6), (-0.75, 2.0), (-0.15, 2.2), (0.45, 2.15), (1.0, 1.9), (1.5, 1.45), (1.85, 0.95)):
        q = p(x, y)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.09*s:.1f}" fill="{BIO}" filter="url(#glowS)"/>')
    stalk = [(0.1, 2.8), (0.0, 3.35), (0.35, 3.85), (0.95, 3.98), (1.3, 3.7)]
    o.append(line(p, stalk, ABY_E, 0.17 * s) + line(p, stalk, ABY_M, 0.09 * s))
    q = p(1.36, 3.45)
    o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.75*s:.1f}" fill="{BIO}" opacity="0.4" filter="url(#blur8)"/>'
             f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.3*s:.1f}" fill="#BFFFF4" stroke="#FFFFFF" stroke-width="2"/>'
             f'<circle cx="{q[0]-0.08*s:.1f}" cy="{q[1]-0.08*s:.1f}" r="{0.1*s:.1f}" fill="#FFFFFF"/>')
    for x, y, r in ((-1.2, 3.0, 0.12), (-0.8, 3.5, 0.08), (-1.5, 3.7, 0.06), (1.9, 2.6, 0.07)):
        q = p(x, y)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{r*s:.1f}" fill="none" stroke="{BIO}" stroke-width="1.6" opacity="0.7"/>')
    o.append(iface(p, 0, ABY_E, BIO))
    return "".join(o)


def nep_tank_a(cx, by, s):
    """深潜舱：深蓝潜艇舱，铆钉接缝，三个发光舷窗里是深海（气泡和小鱼影），两侧生物光条。"""
    p = L(cx, by, s)
    o = [halo(p, s, 0, 4, 3.2, BIO, 0.14)]
    inner = "".join(line(p, [(-3, y), (3, y)], ABY_E, 2.2, 0.8, smooth=False) for y in (1.9, 3.6, 6.3))
    for y in (1.9, 3.6, 6.3):
        for k in range(9):
            q = p(-2.1 + k * 0.52, y + 0.15)
            inner += f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="1.8" fill="#8FB4FF" opacity="0.8"/>'
    inner += f'<rect x="{p(-3,8)[0]:.1f}" y="{p(-3,8)[1]:.1f}" width="{6*s:.1f}" height="{8*s:.1f}" fill="url(#tubeShade)" opacity="0.7"/>'
    o.append(clipped(p, barrel(2.15, 0.25), "url(#abyssBody)", inner, ABY_E, 2.2, smooth=False))
    for sg in (-1, 1):
        o.append(neon(p, [(sg * 2.0, 1.0), (sg * 2.25, 4.0), (sg * 2.0, 7.0)], BIO, 0.05 * s))
    for x, y, r in ((0, 4.95, 0.95), (-1.05, 2.65, 0.52), (1.05, 2.65, 0.52)):
        c = p(x, y)
        win = f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r*s:.1f}" fill="url(#portGlow)"/>'
        rng = random.Random(int(x * 10 + y))
        for _ in range(4):
            q = (c[0] + rng.uniform(-0.6, 0.6) * r * s, c[1] + rng.uniform(-0.6, 0.6) * r * s)
            win += f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{rng.uniform(1.5,3.5):.1f}" fill="none" stroke="#FFFFFF" stroke-width="1.2" opacity="0.8"/>'
        if r > 0.8:
            fx, fy = c[0] - 0.2 * s, c[1] + 0.1 * s
            win += (f'<path d="M{fx-0.3*s:.1f},{fy:.1f} Q{fx:.1f},{fy-0.18*s:.1f} {fx+0.3*s:.1f},{fy:.1f} Q{fx:.1f},{fy+0.18*s:.1f} {fx-0.3*s:.1f},{fy:.1f} Z '
                    f'M{fx+0.3*s:.1f},{fy:.1f} L{fx+0.48*s:.1f},{fy-0.14*s:.1f} L{fx+0.48*s:.1f},{fy+0.14*s:.1f} Z" fill="#0A1640" opacity="0.75"/>')
        o.append(win + f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r*s:.1f}" fill="none" stroke="#9FB4D8" stroke-width="{0.16*s:.1f}"/>'
                 f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{(r+0.08)*s:.1f}" fill="none" stroke="{ABY_E}" stroke-width="2"/>')
    for x, y, r in ((2.7, 5.8, 0.15), (2.85, 6.5, 0.1), (-2.75, 3.2, 0.13), (-2.9, 3.9, 0.08), (2.6, 2.0, 0.09)):
        q = p(x, y)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{r*s:.1f}" fill="none" stroke="{BIO}" stroke-width="1.6" opacity="0.7"/>')
    for y in (0, 7.65):
        o.append(iface(p, y, ABY_E, BIO))
    return "".join(o)


def nep_engine_a(cx, by, s, flame_=True):
    """漩涡喷口：喷口里是一个旋转的深海漩涡（海王星大暗斑），尾焰绕着螺旋喷出。"""
    p = L(cx, by, s)
    o = []
    if flame_:
        o.append(flame(p, s, 2.1, 6.3, "abyssFlame", "#E8FFFF", 0.25, glow_col=BIO))
        for ph, col in ((0, BIO), (math.pi, BIO2)):
            seq = [(math.sin(ph + t * 2.2) * 1.9 * (1 - t / 6.5), 0.2 - t) for t in [i * 0.2 for i in range(31)]]
            o.append(line(p, seq, col, 0.07 * s, 0.85, extra='filter="url(#glowS)"'))
    o.append(clipped(p, bell(), "url(#abyssBody)", "", ABY_E, 2.2, smooth=False))
    o.append(ring_half(p(0, 1.55), 1.95 * s, 0.32 * s, BIO, 0.05 * s, "front", 0, 0.9, True))
    e = p(0, 0.25)
    o.append(f'<ellipse cx="{e[0]:.1f}" cy="{e[1]:.1f}" rx="{2.3*s:.1f}" ry="{0.45*s:.1f}" fill="url(#darkSpot)" stroke="{ABY_E}" stroke-width="2"/>')
    o.append(swirl(p, s, 0, 0.25, 2.0, 2.4, BIO, 2.4, 0.9, 0.22))
    o.append(f'<ellipse cx="{e[0]:.1f}" cy="{e[1]:.1f}" rx="{0.35*s:.1f}" ry="{0.09*s:.1f}" fill="#FFFFFF" filter="url(#glowS)"/>')
    o.append(iface(p, 3.05, ABY_E, BIO))
    return "".join(o)


def nep_fins_a(cx, by, s, ghost_=True):
    """触手尾翼：每侧两条深海触手往外卷，内侧一排发光吸盘。"""
    p = L(cx, by, s)
    o = [ghost(p, "#141A3A", "#5A6A9C", "#8A9AC0")] if ghost_ else []
    tents = [([(2.0, 2.6), (3.0, 2.5), (3.9, 1.7), (4.3, 0.5), (4.0, -0.6), (3.4, -1.0), (3.05, -0.6), (3.3, -0.2)],
              [0.45, 0.48, 0.42, 0.34, 0.24, 0.15, 0.08, 0.03]),
             ([(2.0, 1.2), (2.8, 0.6), (3.0, -0.5), (2.6, -1.3), (2.2, -1.15)], [0.36, 0.32, 0.22, 0.1, 0.03])]
    for sg in (-1, 1):
        for seq, wid in tents:
            sq = [(sg * x, y) for x, y in seq]
            o.append(shape(p, ribbon(sq, wid), "url(#tentacle)", ABY_E, 2))
            inner = offset(sq, -0.16 * sg)
            for k, (x, y) in enumerate(inner[:-2]):
                q = p(x, y)
                r = 0.1 * s * (wid[k] / 0.45 + 0.3)
                o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{r:.1f}" fill="{BIO}" opacity="0.9" filter="url(#glowS)"/>')
    vs = [(0, 1.9), (0.25, 0.6), (-0.1, -0.6), (0.3, -1.3), (0.55, -1.0)]
    o.append(shape(p, ribbon(vs, [0.32, 0.28, 0.18, 0.08, 0.02]), "url(#tentacle)", ABY_E, 2))
    o.append(dots(p, s, 0, 0.5, 4.2, 2.0, 10, 21, (BIO, BIO2), (1.4, 2.6)))
    return "".join(o)


# ================================================================ 海王星 · 深渊  B
def nep_nose_b(cx, by, s):
    """三叉戟鼻锥：浪花底座托一柄海神三叉戟，戟尖发光。"""
    p = L(cx, by, s)
    o = [halo(p, s, 0, 2.6, 2.2, BIO, 0.22)]
    base = [(-2.1, 0.35), (-1.9, 0.9), (-1.0, 1.25), (0, 1.35), (1.0, 1.25), (1.9, 0.9), (2.1, 0.35)]
    waves = "".join(line(p, [(x - 0.5, 0.6), (x - 0.1, 0.95), (x + 0.25, 0.8), (x + 0.1, 0.62)], "#BFEFFF", 0.06 * s, 0.8) for x in (-1.3, 0, 1.3))
    o.append(clipped(p, base, "url(#abyssBody)", waves, ABY_E, 2.2))
    tri = [(-0.22, 1.25), (-0.22, 1.75), (-1.0, 1.85), (-1.25, 2.2), (-1.35, 2.85), (-1.6, 2.7), (-1.25, 3.25), (-0.95, 2.75), (-1.05, 2.25),
           (-0.25, 2.15), (-0.25, 3.0), (-0.5, 2.95), (0, 3.65), (0.5, 2.95), (0.25, 3.0), (0.25, 2.15), (1.05, 2.25), (0.95, 2.75), (1.25, 3.25),
           (1.6, 2.7), (1.35, 2.85), (1.25, 2.2), (1.0, 1.85), (0.22, 1.75), (0.22, 1.25)]
    o.append(shape(p, tri, "url(#trident)", ABY_E, 2.2, smooth=False))
    o.append(line(p, [(0, 1.8), (0, 3.3)], "#FFFFFF", 2, 0.6, smooth=False))
    for x, y in ((0, 3.65), (-1.25, 3.25), (1.25, 3.25)):
        q = p(x, y)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.35*s:.1f}" fill="{BIO}" opacity="0.5" filter="url(#blur8)"/>' + star4(q[0], q[1], 0.22 * s, "#FFFFFF"))
    o.append(dots(p, s, 0, 2.3, 2.2, 1.2, 8, 31, (BIO, "#FFFFFF"), (1.2, 2.4)))
    o.append(iface(p, 0, ABY_E, BIO))
    return "".join(o)


def nep_tank_b(cx, by, s):
    """暗斑风暴舱：深蓝舱身上是海王星的超音速风带，一个大暗斑带着白色伴云，外面绕着风线。"""
    p = L(cx, by, s)
    o = [halo(p, s, 0, 4, 3.2, ABY_L, 0.16)]
    inner = "".join(line(p, [(-3, y - 0.5), (-1, y - 0.2), (1, y + 0.1), (3, y + 0.35)], col, w * s, op) for y, col, w, op in
                    ((1.3, "#6F9BFF", 0.22, 0.45), (2.2, "#BFDFFF", 0.06, 0.6), (3.2, "#2F5BD0", 0.3, 0.6), (6.2, "#6F9BFF", 0.25, 0.45), (7.0, "#BFDFFF", 0.07, 0.6)))
    sp = p(-0.45, 4.7)
    inner += f'<ellipse cx="{sp[0]:.1f}" cy="{sp[1]:.1f}" rx="{1.15*s:.1f}" ry="{0.68*s:.1f}" fill="url(#darkSpot)" stroke="#2F5BD0" stroke-width="2"/>'
    inner += swirl(p, s, -0.45, 4.7, 0.95, 1.8, BIO, 2, 0.7, 0.58)
    inner += shape(p, [(-1.4, 5.5), (-0.6, 5.75), (0.5, 5.65), (0.9, 5.45), (0.1, 5.35), (-0.9, 5.35)], "#FFFFFF", None, extra='opacity="0.85"')
    inner += shape(p, [(1.0, 3.6), (1.6, 3.75), (2.2, 3.6), (1.6, 3.48)], "#FFFFFF", None, extra='opacity="0.7"')
    inner += f'<rect x="{p(-3,8)[0]:.1f}" y="{p(-3,8)[1]:.1f}" width="{6*s:.1f}" height="{8*s:.1f}" fill="url(#tubeShade)" opacity="0.7"/>'
    o.append(clipped(p, barrel(2.0, 0.35), "url(#abyssBody)", inner, ABY_E, 2.2, smooth=False))
    for y, rx in ((2.5, 2.85), (6.0, 2.75)):
        c = p(0, y)
        o.append(f'<path d="M{c[0]-rx*s:.1f},{c[1]:.1f} A{rx*s:.1f},{0.4*s:.1f} 0 0 0 {c[0]+rx*s:.1f},{c[1]:.1f}" fill="none" stroke="#DFF3FF" '
                 f'stroke-width="{0.06*s:.1f}" stroke-dasharray="{0.9*s:.0f} {0.35*s:.0f}" stroke-linecap="round" opacity="0.8" transform="rotate(-6 {c[0]:.1f} {c[1]:.1f})"/>')
    for y in (0, 7.65):
        o.append(iface(p, y, ABY_E, BIO))
    return "".join(o)


def nep_tank_ocean(cx, by, s):
    """怒海风暴舱（12-10 用户改设计）：半透明玻璃舱里装着一舱翻滚的深海——浪头卷着白沫、海里有小漩涡和气泡，
    外面绕着白色伴云和风线。"""
    p = L(cx, by, s)
    o = [halo(p, s, 0, 4, 3.4, "#3F9BFF", 0.18)]
    g = ('<defs><linearGradient id="seaDeep" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#06184F"/>'
         '<stop offset="0.55" stop-color="#1D52C8"/><stop offset="1" stop-color="#3FA8FF"/></linearGradient>'
         '<linearGradient id="glassTube" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#9FD8FF" stop-opacity="0.55"/>'
         '<stop offset="0.3" stop-color="#E8F8FF" stop-opacity="0.2"/><stop offset="0.75" stop-color="#9FD8FF" stop-opacity="0.12"/>'
         '<stop offset="1" stop-color="#4F8FD8" stop-opacity="0.55"/></linearGradient></defs>')
    o.append(g)
    # 海水：浪面在 y≈6.3，往下是翻滚的几层浪
    def wave(y, amp, ph, k=1.6):
        return [(x / 10, y + amp * math.sin(k * x / 10 + ph)) for x in range(-30, 31, 3)]
    top = wave(6.3, 0.4, 0.4)
    inner = shape(p, top + [(3, 0), (-3, 0)], "url(#seaDeep)", None, smooth=False, extra='opacity="0.82"')
    # 浪层：越往下越深、越窄
    for y, amp, ph, col, op in ((5.4, 0.48, 1.9, "#4FB4FF", 0.6), (4.2, 0.5, 3.1, "#2F7BE8", 0.6), (2.9, 0.42, 0.7, "#1B4FB8", 0.65), (1.6, 0.34, 2.4, "#0F3590", 0.65)):
        band_ = wave(y, amp, ph, 2.1) + [(3, y - 1.0), (-3, y - 1.0)]
        inner += shape(p, band_, col, None, smooth=False, extra=f'opacity="{op}"')
        inner += line(p, wave(y, amp, ph, 2.1), "#FFFFFF", 0.09 * s, 0.85)
    # 卷浪：浪头往前卷、带白沫
    for x, y, r, flip in ((-1.2, 6.3, 0.7, 1), (1.1, 5.4, 0.65, -1), (-0.6, 4.2, 0.6, 1), (1.3, 2.9, 0.5, -1)):
        inner += swirl(p, s, x, y - r * 0.4, r, 1.2, "#FFFFFF", 0.1 * s, 0.9, 0.75)
        inner += dots(p, s, x + flip * r * 0.6, y + 0.12, r * 0.7, 0.12, 6, int(x * 10 + y * 7) + 40, ("#FFFFFF", "#DFF6FF"), (1.4, 2.6))
    # 海里小漩涡 + 往上冒的气泡
    inner += swirl(p, s, 0.2, 3.5, 0.55, 1.6, "#7FE6FF", 0.05 * s, 0.6, 0.6)
    rng = random.Random(77)
    for _ in range(14):
        q = p(rng.uniform(-1.8, 1.8), rng.uniform(0.8, 6.0))
        r = rng.uniform(1.6, 3.6)
        inner += f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{r:.1f}" fill="#E8FAFF" fill-opacity="0.25" stroke="#FFFFFF" stroke-width="1" opacity="0.8"/>'
    # 浪面以上是空的玻璃（浅），玻璃高光
    inner += line(p, [(-1.65, 1.0), (-1.75, 4), (-1.65, 7.0)], "#FFFFFF", 0.14 * s, 0.35)
    inner += line(p, [(-1.25, 1.4), (-1.3, 3.0)], "#FFFFFF", 0.06 * s, 0.5)
    o.append(clipped(p, barrel(2.0, 0.35), "url(#glassTube)", inner, "#2F5BD0", 2.4, smooth=False))
    # 外围：风线（虚线弧，绕到舱前）+ 白色伴云
    for y, rx, rot in ((2.2, 2.9, -7), (5.0, 2.95, 5), (6.9, 2.7, -4)):
        c = p(0, y)
        o.append(f'<path d="M{c[0]-rx*s:.1f},{c[1]:.1f} A{rx*s:.1f},{0.42*s:.1f} 0 0 0 {c[0]+rx*s:.1f},{c[1]:.1f}" fill="none" stroke="#EAF6FF" '
                 f'stroke-width="{0.06*s:.1f}" stroke-dasharray="{0.9*s:.0f} {0.35*s:.0f}" stroke-linecap="round" opacity="0.85" transform="rotate({rot} {c[0]:.1f} {c[1]:.1f})"/>')
    for x, y, k in ((-2.35, 3.0, 1.0), (2.3, 5.7, 0.85), (2.1, 1.5, 0.6)):
        puffs = [(x - 0.45 * k, y, 0.32 * k), (x, y + 0.18 * k, 0.42 * k), (x + 0.48 * k, y + 0.02, 0.3 * k), (x + 0.15 * k, y - 0.12 * k, 0.3 * k)]
        for px, py, r in puffs:
            q = p(px, py)
            o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{r*s:.1f}" fill="#FFFFFF" opacity="0.92"/>')
        q = p(x, y - 0.05 * k)
        o.append(f'<ellipse cx="{q[0]:.1f}" cy="{q[1]+0.12*k*s:.1f}" rx="{0.75*k*s:.1f}" ry="{0.14*k*s:.1f}" fill="#C8DCF5" opacity="0.8"/>')
    for y in (0, 7.65):
        o.append(iface(p, y, ABY_E, BIO))
    return "".join(o)


def nep_engine_b(cx, by, s, flame_=True):
    """水母喷口：半透明水母伞当喷口，伞沿一圈光点，尾焰是一束等离子 + 拖着发光触须。"""
    p = L(cx, by, s)
    o = []
    if flame_:
        rng = random.Random(8)
        for k in range(9):
            x0 = -1.9 + k * 0.475
            col = BIO if k % 2 else BIO2
            ln = rng.uniform(4.0, 5.8)
            seq = [(x0 * (1 - t / 9) + 0.35 * math.sin(t * 1.6 + k), 0.4 - t) for t in [i * ln / 12 for i in range(13)]]
            o.append(line(p, seq, col, 0.06 * s, 0.75, extra='filter="url(#glowS)"'))
        o.append(flame(p, s, 0.9, 5.2, "abyssFlame", "#FFFFFF", 0.4, glow_col=BIO))
    rim = [(-2.4 + 0.4 * i, 0.5 if i % 2 == 0 else 0.25) for i in range(13)]
    dome = [(-2.4, 0.5), (-2.3, 1.4), (-1.8, 2.3), (-1.0, 2.9), (0, 3.05), (1.0, 2.9), (1.8, 2.3), (2.3, 1.4), (2.4, 0.5)]
    seq = dome + rim[::-1][1:-1]
    ribs = "".join(line(p, [(0, 3.05), (x * 0.5, 1.8), (x, 0.4)], "#FFFFFF", 1.5, 0.35) for x in (-2.0, -1.0, 0, 1.0, 2.0))
    ribs += shape(p, [(-0.8, 1.6), (-0.4, 2.1), (0, 1.8), (0.4, 2.1), (0.8, 1.6), (0, 1.25)], BIO2, None, extra='opacity="0.6" filter="url(#glowS)"')
    o.append(clipped(p, seq, "url(#jellyBell)", ribs, BIO, 2.2, smooth=False))
    for x, y in rim[1::2]:
        q = p(x, y)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.1*s:.1f}" fill="#FFFFFF" filter="url(#glowS)"/>')
    o.append(iface(p, 3.05, ABY_E, BIO))
    return "".join(o)


def nep_fins_b(cx, by, s, ghost_=True):
    """蝠鲼鳍：每侧一片宽大的蝠鲼翼，翼尖微卷，背上一排排生物光斑；腹下一根细尾刺。"""
    p = L(cx, by, s)
    o = [ghost(p, "#141A3A", "#5A6A9C", "#8A9AC0")] if ghost_ else []
    wing = [(2.0, 3.0), (3.2, 2.75), (4.3, 1.65), (4.75, 0.55), (4.4, 0.42), (4.05, 0.8), (3.4, 0.55), (2.6, 0.32), (2.0, 0.4)]
    for sg in (-1, 1):
        w = [(sg * x, y) for x, y in wing]
        spots = ""
        rng = random.Random(40 + sg)
        for row, (y, n) in enumerate(((2.3, 3), (1.6, 4), (1.0, 3))):
            for k in range(n):
                x = sg * (2.4 + k * 0.55 + row * 0.15)
                q = p(x, y - k * 0.12)
                spots += f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{rng.uniform(0.07,0.12)*s:.1f}" fill="{BIO}" filter="url(#glowS)"/>'
        o.append(clipped(p, w, "url(#mantaTop)", spots, ABY_E, 2.2))
        o.append(line(p, w[:5], BIO, 0.06 * s, 0.9, extra='filter="url(#glowS)"'))
    o.append(line(p, [(0, 1.6), (0, -1.3)], ABY_E, 0.16 * s, smooth=False) + line(p, [(0, 1.6), (0, -1.3)], ABY_L, 0.07 * s, smooth=False))
    q = p(0, -1.3)
    o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.12*s:.1f}" fill="{BIO}" filter="url(#glowS)"/>')
    return "".join(o)


# ================================================================ 套装和说明
SETS = {
    "saturn": dict(col=LEGEND, lab="LEGEND · 传说", lab_dark=True, price="15,000", bg="#2A2030", inner="rainbowH", glow=SAT_N,
                   pill="土星 · 星环 · 传说", short="土星 · 星环", effect="PERFECT 窗口 +0.10 s",
                   flame=("星环尾焰", "FFFBEA / FFE08A / E8B860 + 冰晶 CFE6FF", ["#FFFBEA", "#FFE08A", "#E8B860", "#CFE6FF"])),
    "uranus": dict(col=MYTHIC, lab="MYTHIC · 神话", lab_dark=False, price="40,000", bg="#14283A", inner="mythicH", glow=ICE_N,
                   pill="天王星 · 冰晶 · 神话", short="天王星 · 冰晶", effect="狂热门槛 3 → 2 次",
                   flame=("冰晶尾焰", "FFFFFF / CFFBFF / 6FDCEB + 雪花", ["#FFFFFF", "#CFFBFF", "#6FDCEB", "#3F7BFF"])),
    "neptune": dict(col=MYTHIC, lab="MYTHIC · 神话", lab_dark=False, price="100,000", bg="#0C1438", inner="mythicH", glow=BIO,
                    pill="海王星 · 深渊 · 神话", short="海王星 · 深渊", effect="接住奖金 +40%",
                    flame=("深渊尾焰", "E8FFFF / 6FF0FF / 2F6BFF + 紫光 C04BFF", ["#E8FFFF", "#6FF0FF", "#2F6BFF", "#C04BFF"])),
}

V = {
    "A": dict(
        theme={"saturn": "六角极涡 + 星环舱 + 环形塞式喷口 + 环片", "uranus": "冰晶簇 + 冰封舱 + 霜雾 + 雪花", "neptune": "鮟鱇灯 + 深潜舱 + 漩涡 + 触手"},
        parts=[
            ("saturn", "鼻锥", "六角极涡鼻锥", sat_nose_a, 54, 40, [
                ("造型", ["六棱台，顶面是土星北极六角风暴，腰上一道环"]),
                ("材质", ["锥体 SmoothPlastic 条带 · 顶面 Glass 青", "环 SmoothPlastic 奶白 / 金 · 边 Neon 金"]),
                ("纹理", ["tx_sat_bands 条带 · tx_sat_rings 环（新做）"]),
                ("特效", ["顶面漩涡 UV 转 · 极光柱 Beam", "环 SpinFX 慢转 · 冰晶 Particle ×1"])]),
            ("saturn", "燃料舱", "星环舱", sat_tank_a, 29, 40, [
                ("造型", ["条带鼓形舱 + 多道星环（卡西尼缝）+ 土卫六"]),
                ("材质", ["舱 SmoothPlastic · 环 SmoothPlastic 半透明", "土卫六 SmoothPlastic 橙"]),
                ("纹理", ["tx_sat_bands · tx_sat_rings（新做）"]),
                ("特效", ["环 SpinFX 慢转，土卫六跟着绕", "冰晶 Particle ×1"])]),
            ("saturn", "发动机", "环形塞式喷口", sat_engine_a, 37, -1, [
                ("造型", ["中间塞锥 + 外圈星环当喷口"]),
                ("材质", ["塞锥 / 颈 Metal 金 · 环 SmoothPlastic", "喉部光圈 Neon 金白"]),
                ("纹理", ["tx_sat_rings（新做）"]),
                ("特效", ["环形火 Beam ×2 交叉成锥", "冰晶 Particle ×1 · 环 SpinFX"])]),
            ("saturn", "尾翼", "环片尾翼", sat_fins_a, 39, 98, [
                ("造型", ["每侧一片弯月形环片，带同心条纹"]),
                ("材质", ["环片 SmoothPlastic 奶白 · 外缘 Neon 金"]),
                ("纹理", ["tx_sat_rings 同心条纹（新做）"]),
                ("特效", ["外缘 Neon 呼吸 · 翼尖冰晶", "Particle ×1"])]),
            ("uranus", "鼻锥", "冰晶簇鼻锥", ura_nose_a, 54, 40, [
                ("造型", ["五根六棱冰晶从雪堆里长出来"]),
                ("材质", ["冰晶 Glass 青（透明 0.3）· 雪堆 Snow", "芯线 Neon 青 7FF7FF"]),
                ("纹理", ["无，靠切面明暗（MeshPart 硬边）"]),
                ("特效", ["冰雾 Particle ×1 · 晶尖闪光", "青色 PointLight"])]),
            ("uranus", "燃料舱", "冰封舱", ura_tank_a, 29, 40, [
                ("造型", ["发光舱芯冻在不规则冰块里，底挂冰柱"]),
                ("材质", ["冰块 Glass（透明 0.55）· 舱芯 Neon 青", "雪顶 Snow · 冰柱 Ice"]),
                ("纹理", ["tx_ice_crack 冰裂纹（新做）"]),
                ("特效", ["舱芯雪花 Neon 慢转 · 冰柱滴水", "Particle ×1"])]),
            ("uranus", "发动机", "霜雾喷口", ura_engine_a, 37, -1, [
                ("造型", ["冻住的钟形喷口，口沿结冰挂冰柱"]),
                ("材质", ["喷口 Ice 蓝 · 冰壳 Glass · 口 Neon"]),
                ("纹理", ["tx_ice_crack（新做）"]),
                ("特效", ["冷光焰 Beam + 雪花 Particle ×1", "口沿白雾 Smoke ×1"])]),
            ("uranus", "尾翼", "雪花尾翼", ura_fins_a, 39, 98, [
                ("造型", ["每侧半朵大雪花，三根主枝带分叉"]),
                ("材质", ["枝 Ice（MeshPart）· 冰核 Neon 青"]),
                ("纹理", ["无"]),
                ("特效", ["枝尖星芒闪 · 冰核呼吸", "飘雪 Particle ×1"])]),
            ("neptune", "鼻锥", "鮟鱇灯鼻锥", nep_nose_a, 54, 40, [
                ("造型", ["深海鱼头圆锥 + 灯杆挂发光诱饵"]),
                ("材质", ["锥 SmoothPlastic 深蓝 · 灯杆 Metal", "诱饵 / 光点 Neon 青 3BF0FF"]),
                ("纹理", ["tx_abyss_skin 深海皮纹（新做）"]),
                ("特效", ["诱饵 PointLight 青 + 轻摆", "气泡 Particle ×1"])]),
            ("neptune", "燃料舱", "深潜舱", nep_tank_a, 29, 40, [
                ("造型", ["潜艇舱 + 三个舷窗看得到深海"]),
                ("材质", ["舱 Metal 深蓝 · 舷窗 Glass + Neon", "光条 Neon 青"]),
                ("纹理", ["舷窗 tx_deep_sea 鱼影气泡（新做）"]),
                ("特效", ["舷窗贴图 UV 慢漂 · 光条呼吸", "气泡 Particle ×1"])]),
            ("neptune", "发动机", "漩涡喷口", nep_engine_a, 37, -1, [
                ("造型", ["喷口里一个旋转的深海漩涡"]),
                ("材质", ["喷口 SmoothPlastic 深蓝 · 口 Neon 青"]),
                ("纹理", ["fx_swirl 换蓝色（现有改色）"]),
                ("特效", ["漩涡 UV 转 · 双螺旋 Trail ×2", "气泡 Particle ×1"])]),
            ("neptune", "尾翼", "触手尾翼", nep_fins_a, 39, 98, [
                ("造型", ["每侧两条往外卷的触手 + 腹触手"]),
                ("材质", ["触手 SmoothPlastic 靛蓝 · 吸盘 Neon 青"]),
                ("纹理", ["无（MeshPart 分段）"]),
                ("特效", ["触手轻摆（骨骼动画）· 吸盘", "依次亮起"])]),
        ]),
    "B": dict(
        theme={"saturn": "土星球 + 层叠环塔 + 冰环护卫 + 环翼", "uranus": "极光冰锥 + 冰棱柱 + 冰晶簇 + 冰刃", "neptune": "三叉戟 + 暗斑风暴 + 水母 + 蝠鲼"},
        parts=[
            ("saturn", "鼻锥", "土星球鼻锥", sat_nose_b, 54, 40, [
                ("造型", ["短锥座托一颗带环小土星 + 两颗卫星"]),
                ("材质", ["锥座 Metal 金 · 星球 SmoothPlastic", "环 SmoothPlastic 半透明"]),
                ("纹理", ["tx_sat_bands · tx_sat_rings（新做）"]),
                ("特效", ["星球自转 + 环 SpinFX", "卫星绕转 · 星芒 Particle ×1"])]),
            ("saturn", "燃料舱", "层叠环塔舱", sat_tank_b, 29, 40, [
                ("造型", ["细芯柱叠五层星环盘，中间最大"]),
                ("材质", ["芯柱 Metal 金 · 环盘 SmoothPlastic", "芯线 Neon 金"]),
                ("纹理", ["tx_sat_rings（新做）"]),
                ("特效", ["五层环交替正反转 SpinFX", "冰屑 Particle ×1"])]),
            ("saturn", "发动机", "冰环护卫喷口", sat_engine_b, 37, -1, [
                ("造型", ["金色钟形喷口 + 一圈环绕的冰块"]),
                ("材质", ["喷口 Metal 金 · 冰块 Ice（MeshPart）"]),
                ("纹理", ["无"]),
                ("特效", ["冰块环 SpinFX · 金焰 Beam", "冰晶 Particle ×1"])]),
            ("saturn", "尾翼", "星环翼", sat_fins_b, 39, 98, [
                ("造型", ["一整圈星环绕在舱底当尾翼，三根支杆"]),
                ("材质", ["环 SmoothPlastic 奶白 · 外缘 Neon 金", "支杆 Metal"]),
                ("纹理", ["tx_sat_rings（新做）"]),
                ("特效", ["环 SpinFX 慢转（支杆不转）", "冰晶 Particle ×1"])]),
            ("uranus", "鼻锥", "极光冰锥", ura_nose_b, 54, 40, [
                ("造型", ["透明冰锥裹极光带 + 一道竖环"]),
                ("材质", ["锥 Glass 青（透明 0.35）· 环 Neon", "极光带 Neon 绿 / 紫（透明 0.5）"]),
                ("纹理", ["tx_aurora 极光带（新做）"]),
                ("特效", ["极光贴图 UV 流动 · 竖环", "SpinFX · 尖端星芒"])]),
            ("uranus", "燃料舱", "冰棱柱舱", ura_tank_b, 29, 40, [
                ("造型", ["六棱透明冰柱，柱心冻着发光大雪花"]),
                ("材质", ["冰柱 Glass（透明 0.5）· 雪花 Neon", "霜边 Snow"]),
                ("纹理", ["无（切面靠 MeshPart）"]),
                ("特效", ["雪花 Neon 慢转 + 呼吸", "青色 PointLight"])]),
            ("uranus", "发动机", "冰晶簇喷口", ura_engine_b, 37, -1, [
                ("造型", ["结霜底板倒挂四根冰晶当喷口"]),
                ("材质", ["冰晶 Glass 青 · 底板 Snow"]),
                ("纹理", ["无"]),
                ("特效", ["四道细冷光 Beam ×4", "雪花 Particle ×1"])]),
            ("uranus", "尾翼", "冰刃尾翼", ura_fins_b, 39, 98, [
                ("造型", ["每侧一长一短两片后掠冰刃"]),
                ("材质", ["冰刃 Glass 青 · 外缘 Neon"]),
                ("纹理", ["无"]),
                ("特效", ["外缘 Neon 流光 · 刃尖", "冰雾 Particle ×1"])]),
            ("neptune", "鼻锥", "三叉戟鼻锥", nep_nose_b, 54, 40, [
                ("造型", ["浪花底座托一柄海神三叉戟"]),
                ("材质", ["戟 Metal 银蓝 · 戟尖 Neon 青", "底座 SmoothPlastic 深蓝"]),
                ("纹理", ["tx_wave 浪花（新做）"]),
                ("特效", ["戟尖电光 Beam · 星芒", "水珠 Particle ×1"])]),
            ("neptune", "燃料舱", "暗斑风暴舱", nep_tank_b, 29, 40, [
                ("造型", ["超音速风带 + 大暗斑 + 白色伴云"]),
                ("材质", ["舱 SmoothPlastic 深蓝 · 暗斑 Glass", "风线 Neon 白（透明 0.4）"]),
                ("纹理", ["tx_nep_bands 风带（新做）· fx_swirl 蓝"]),
                ("特效", ["风带 UV 横向快滚 · 暗斑转", "风线 Trail ×2"])]),
            ("neptune", "发动机", "水母喷口", nep_engine_b, 37, -1, [
                ("造型", ["半透明水母伞当喷口，拖发光触须"]),
                ("材质", ["伞 Glass 青（透明 0.5）· 伞沿 Neon", "触须 Beam"]),
                ("纹理", ["tx_jelly 伞纹（新做）"]),
                ("特效", ["伞一张一缩（Tween）· 触须", "Beam ×6 摆动 · 等离子 Beam"])]),
            ("neptune", "尾翼", "蝠鲼鳍", nep_fins_b, 39, 98, [
                ("造型", ["每侧一片蝠鲼翼，背上生物光斑"]),
                ("材质", ["翼 SmoothPlastic 深蓝 · 光斑 Neon 青"]),
                ("纹理", ["tx_abyss_skin（新做）"]),
                ("特效", ["翼尖缓慢起伏 · 光斑依次亮", "尾刺光点"])]),
        ]),
}


def _pick():
    """12-09 用户定稿：土星 = A 鼻锥 + B 燃料舱 / 发动机 / 尾翼；天王星全 A；海王星全 B。"""
    a = {(k, slot): pt for pt in V["A"]["parts"] for k, slot in [pt[:2]]}
    b = {(k, slot): pt for pt in V["B"]["parts"] for k, slot in [pt[:2]]}
    src = {"saturn": {"鼻锥": a, "燃料舱": b, "发动机": b, "尾翼": b}, "uranus": dict.fromkeys(("鼻锥", "燃料舱", "发动机", "尾翼"), a),
           "neptune": dict.fromkeys(("鼻锥", "燃料舱", "发动机", "尾翼"), b)}
    return [src[k][slot][(k, slot)] for k in ("saturn", "uranus", "neptune") for slot in ("鼻锥", "燃料舱", "发动机", "尾翼")]


V["F"] = dict(theme={"saturn": "六角极涡 + 层叠环塔 + 冰环护卫 + 星环翼", "uranus": V["A"]["theme"]["uranus"], "neptune": V["B"]["theme"]["neptune"]},
              parts=_pick())
# 12-10 用户改设计：海王星燃料舱换成半透明海洋舱（海水翻滚 + 外围白色伴云和风线），替换原「暗斑风暴舱」
V["F"]["theme"]["neptune"] = "三叉戟 + 怒海风暴 + 水母 + 蝠鲼"
V["F"]["parts"] = [("neptune", "燃料舱", "怒海风暴舱", nep_tank_ocean, 29, 40, [
    ("造型", ["半透明玻璃舱装一舱深海，浪头翻滚", "外围白色伴云 + 风线"]),
    ("材质", ["舱壳 Glass（透明 0.6）· 海水 蓝（透明 0.3）", "白沫 / 伴云 白 · 风线 Neon 白"]),
    ("纹理", ["tx_wave 浪花（新做，与鼻锥共用）"]),
    ("特效", ["浪面 UV 滚动 + 海面起伏 · 气泡 Particle ×1", "伴云 + 风线绕舱慢转 · 风线 Trail ×2"])])
    if pt[0] == "neptune" and pt[1] == "燃料舱" else pt for pt in V["F"]["parts"]]


def compose(eng, fins, tank, nose, layered=False):
    def f(cx, gy, s):
        if layered:
            return (eng(cx, gy, s) + fins(cx, gy - 3.4 * s, s, False, "back") + tank(cx, gy - 3.4 * s, s)
                    + fins(cx, gy - 3.4 * s, s, False, "front") + nose(cx, gy - 11.4 * s, s))
        return eng(cx, gy, s) + fins(cx, gy - 3.4 * s, s, False) + tank(cx, gy - 3.4 * s, s) + nose(cx, gy - 11.4 * s, s)
    return f


def rockets(v):
    by = {}
    for kind, slot, name, fn, *_ in V[v]["parts"]:
        by.setdefault(kind, {})[slot] = fn
    out = []
    for kind in ("saturn", "uranus", "neptune"):
        d = by[kind]
        out.append((compose(d["发动机"], d["尾翼"], d["燃料舱"], d["鼻锥"], d["尾翼"] is sat_fins_b), SETS[kind]))
    return out


def defs_g4():
    return K.defs_common() + """
<linearGradient id="satBody" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#8A6234"/><stop offset="0.35" stop-color="#F2DDA4"/><stop offset="0.7" stop-color="#D8B27A"/><stop offset="1" stop-color="#7A5228"/></linearGradient>
<linearGradient id="satMetal" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#6E4A1E"/><stop offset="0.38" stop-color="#FFE7A8"/><stop offset="0.7" stop-color="#B8863E"/><stop offset="1" stop-color="#5A3A14"/></linearGradient>
<linearGradient id="satFlame" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFBEA"/><stop offset="0.4" stop-color="#FFE08A"/><stop offset="0.75" stop-color="#E8B860"/><stop offset="1" stop-color="#C9A2FF" stop-opacity="0.15"/></linearGradient>
<radialGradient id="hexStorm" cx="0.5" cy="0.5" r="0.6"><stop offset="0" stop-color="#CFF4FF"/><stop offset="0.6" stop-color="#4FB8D0"/><stop offset="1" stop-color="#1E5A78"/></radialGradient>
<linearGradient id="iceBody" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#2F8FB0"/><stop offset="0.35" stop-color="#DFFBFF"/><stop offset="0.7" stop-color="#8FE6F5"/><stop offset="1" stop-color="#2A7896"/></linearGradient>
<radialGradient id="iceCore" cx="0.5" cy="0.5" r="0.65"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.45" stop-color="#8FFFF4"/><stop offset="1" stop-color="#1EA8C8"/></radialGradient>
<linearGradient id="frostFlame" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.35" stop-color="#CFFBFF"/><stop offset="0.7" stop-color="#6FDCEB"/><stop offset="1" stop-color="#3F7BFF" stop-opacity="0.15"/></linearGradient>
<linearGradient id="abyssBody" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#050B26"/><stop offset="0.35" stop-color="#2F5BD0"/><stop offset="0.7" stop-color="#1B3A9A"/><stop offset="1" stop-color="#050B26"/></linearGradient>
<linearGradient id="abyssFlame" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#E8FFFF"/><stop offset="0.35" stop-color="#6FF0FF"/><stop offset="0.7" stop-color="#2F6BFF"/><stop offset="1" stop-color="#6A2BFF" stop-opacity="0.15"/></linearGradient>
<radialGradient id="darkSpot" cx="0.5" cy="0.5" r="0.55"><stop offset="0" stop-color="#02040F"/><stop offset="0.7" stop-color="#0A1640"/><stop offset="1" stop-color="#1B3A9A"/></radialGradient>
<radialGradient id="portGlow" cx="0.45" cy="0.4" r="0.6"><stop offset="0" stop-color="#BFFFF8"/><stop offset="0.5" stop-color="#2FC8E8"/><stop offset="1" stop-color="#0A2A6A"/></radialGradient>
<linearGradient id="tentacle" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#4A3AC8"/><stop offset="1" stop-color="#14206A"/></linearGradient>
<linearGradient id="trident" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#2F4BA0"/><stop offset="0.4" stop-color="#E8F4FF"/><stop offset="0.7" stop-color="#7FA8E8"/><stop offset="1" stop-color="#2F4BA0"/></linearGradient>
<radialGradient id="jellyBell" cx="0.5" cy="0.3" r="0.75"><stop offset="0" stop-color="#9FF8FF" stop-opacity="0.9"/><stop offset="0.6" stop-color="#3F8BFF" stop-opacity="0.6"/><stop offset="1" stop-color="#1B2A8A" stop-opacity="0.45"/></radialGradient>
<linearGradient id="mantaTop" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#2F5BD0"/><stop offset="1" stop-color="#0A1640"/></linearGradient>
"""


TEX = [("#7FE3FF", "新做贴图", ["tx_sat_bands 条带 · tx_sat_rings 星环（带卡西尼缝）", "tx_ice_crack 冰裂纹 · tx_abyss_skin 深海皮纹", "tx_aurora · tx_wave · tx_nep_bands · tx_jelly（B 版）"]),
       ("#7FE3FF", "现有贴图", ["fx_swirl_red 改蓝做漩涡 / 暗斑 · fx_sparkle 星芒"]),
       ("#FF9A5A", "Roblox 材质", ["土星 SmoothPlastic / Metal 金", "天王星 Glass / Ice / Snow；海王星 Metal / Glass", "发光一律 Neon"])]


TEX_F = [("#7FE3FF", "新做贴图", ["tx_sat_bands 条带 · tx_sat_rings 星环（带卡西尼缝）", "tx_ice_crack 冰裂纹 · tx_abyss_skin 深海皮纹", "tx_wave 浪花 · tx_nep_bands 风带 · tx_jelly 伞纹"]),
         ("#7FE3FF", "现有贴图", ["fx_swirl_red 改蓝做暗斑 · fx_sparkle 星芒"]),
         ("#FF9A5A", "Roblox 材质", ["土星 SmoothPlastic / Metal 金 / Ice", "天王星 Glass / Ice / Snow；海王星 Metal / Glass", "发光一律 Neon"])]


def build(v):
    sets = [SETS[k] for k in ("saturn", "uranus", "neptune")]
    for k in SETS:
        SETS[k]["theme"] = V[v]["theme"][k]
    W, H = 2400, 2190
    head = K.header("A-G4 · 第二期 · 定稿" if v == "F" else f"A-G4 · 第二期 · {v} 版", "", [], "", W, "定稿" if v == "F" else "草稿")
    x = 32
    for st in sets:
        head += pill(x, 88, 214, 34, st["col"], None, 0, 1) + text(x + 107, 111, st["pill"], 17, "#3A2400" if st["lab_dark"] else "#FFFFFF", 900, "middle")
        head += text(x + 226, 111, st["theme"], 15, "#DCD8FF", 700)
        x += 226 + 15 * len(st["theme"]) * 0.92 + 26
    rules = [r if r[2] else (r[0], r[1], ["土星：环 / 条带 / 六角风暴；天王星：冰晶 / 雪 / 极光", "海王星：深海 / 漩涡 / 暗斑；边框 = 品级色"]) for r in K.RULES]
    parts = [(SETS[k], slot, name, fn, sc, off, spec, None) for k, slot, name, fn, sc, off, spec in V[v]["parts"]]
    side = K.side_panel(1732, 140, 640, 3 * 660 + 2 * 16, rockets(v), sets, rules, TEX_F if v == "F" else TEX, s=18, rh=640)
    return K.sheet(W, H, head, parts, side, defs_g4())


if __name__ == "__main__":
    v = (sys.argv[1] if len(sys.argv) > 1 else "A").upper()
    out = OUT_DIR / ("A-G4_土星天王星海王星套装_定稿.png" if v == "F" else f"A-G4_土星天王星海王星套装_{v}版.png")
    svg = build(v)
    render(svg, 2400, 2190, str(out))
    print(out)
