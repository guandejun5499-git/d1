"""A-G1 B 版（12-09 用户：再设计一个版本对比，星球主题不变）。
火星仍是火山熔岩、木星仍是雷暴，但 8 件换一套思路，和 A 版（a_g1_sets.py v3）并排对比：
  火星：黑曜石尖刺鼻锥 / 黑曜晶柱舱（熔岩冒泡）/ 三联火山喷口 / 熔岩龙翼
  木星：气旋钻鼻锥 / 等离子球舱 / 电浆环加速器 / 雷鸟羽翼
卡片、整箭、规则面板沿用 a_g1_sets.py，只换部件函数和说明。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import a_g1_sets as G
from a_g1_sets import *  # noqa: F401,F403  画法工具和颜色

# ================================================================ 火星 B
def b_mars_nose(cx, by, s):
    """黑曜石尖刺：一根多面黑曜石尖，棱线里渗熔岩，根部两根小尖，周围一圈火星。"""
    p = L(cx, by, s)
    o = []
    g = p(0, 2.2)
    o.append(f'<circle cx="{g[0]:.1f}" cy="{g[1]:.1f}" r="{2.5*s:.1f}" fill="{LAVA}" opacity="0.2" filter="url(#blur30)"/>')
    ring = p(0, 1.5)
    o.append(f'<ellipse cx="{ring[0]:.1f}" cy="{ring[1]:.1f}" rx="{2.8*s:.1f}" ry="{0.5*s:.1f}" fill="none" stroke="{LAVA_H}" stroke-width="{0.06*s:.1f}" stroke-dasharray="4 10" opacity="0.6"/>')
    for base, h, w, a in (((-1.25, 0.4), 1.7, 0.55, 30), ((1.25, 0.4), 1.4, 0.5, -34)):
        sq = rot([(base[0] - w / 2, base[1]), (base[0], base[1] + h), (base[0] + w / 2, base[1])], a, *base)
        o.append(shard(p, sq, [GLASS_M, GLASS_D], 1))
    main = [(-2.0, 0.35), (-1.7, 1.2), (-0.9, 2.6), (0.15, 4.45), (1.2, 2.3), (1.8, 1.1), (2.0, 0.35)]
    o.append(shard(p, main, [GLASS_M, GLASS_D, "#5A1E34", GLASS_D, GLASS_M], 3))
    o.append(lava(p, [(0.15, 4.2), (-0.3, 2.9), (-0.65, 1.6), (-0.9, 0.5)], 0.09 * s))
    o.append(lava(p, [(0.15, 3.9), (0.75, 2.4), (1.05, 1.2)], 0.07 * s, 0.85))
    hl = [p(-0.55, 2.7), p(-0.05, 3.9)]  # 玻璃高光
    o.append(f'<line x1="{hl[0][0]:.1f}" y1="{hl[0][1]:.1f}" x2="{hl[1][0]:.1f}" y2="{hl[1][1]:.1f}" stroke="#FFFFFF" stroke-width="4" opacity="0.45" stroke-linecap="round"/>')
    t = p(0.15, 4.45)
    o.append(f'<circle cx="{t[0]:.1f}" cy="{t[1]:.1f}" r="{0.4*s:.1f}" fill="{LAVA_H}" opacity="0.55" filter="url(#blur8)"/>')
    seq = [p(2.8 * math.cos(a), 1.5 + 0.5 * math.sin(a)) for a in [math.pi * i / 20 for i in range(21)]]
    o.append(f'<path d="M{pts(seq)}" fill="none" stroke="{LAVA_H}" stroke-width="{0.07*s:.1f}" stroke-dasharray="8 9" stroke-linecap="round"/>')
    o.append(embers(p, s, 0, 1.5, 2.8, 0.5, 14, 8))
    o.append(rect(p, -2.2, 0, 2.2, 0.35, OBS_D, f'stroke="{LAVA}" stroke-width="1.2"'))
    return "".join(o)


b_mars_tank = G.mars_tank  # 12-09 已并入 A 版


TRI = [(-1.55, 0.55, 1.15, 16), (0.0, 0.2, 1.5, 0), (1.55, 0.55, 1.15, -16)]  # (x, 口高度, 口半宽, 外倾角)


def b_mars_flame(p, s):
    o = []
    for x, y, w, a in TRI:  # 三股喷发焰
        tip = rot([(x, y - 4.4 - (0.8 if x == 0 else 0))], a, x, y)[0]
        l, r = (x - w * 0.8, y), (x + w * 0.8, y)
        c1 = rot([(x - w * 1.2, y - 2.2)], a, x, y)[0]
        c2 = rot([(x + w * 1.2, y - 2.2)], a, x, y)[0]
        d = (f"M{p(*l)[0]:.1f},{p(*l)[1]:.1f} Q{p(*c1)[0]:.1f},{p(*c1)[1]:.1f} {p(*tip)[0]:.1f},{p(*tip)[1]:.1f} "
             f"Q{p(*c2)[0]:.1f},{p(*c2)[1]:.1f} {p(*r)[0]:.1f},{p(*r)[1]:.1f} Z")
        o.append(f'<path d="{d}" fill="{LAVA}" opacity="0.45" filter="url(#blur8)"/><path d="{d}" fill="url(#eruptFlame)"/>')
        it = rot([(x, y - 2.4)], a, x, y)[0]
        o.append(f'<ellipse cx="{p(*it)[0]:.1f}" cy="{p(*it)[1]:.1f}" rx="{w*0.35*s:.1f}" ry="{1.3*s:.1f}" fill="{LAVA_W}" opacity="0.9" '
                 f'transform="rotate({-a} {p(*it)[0]:.1f} {p(*it)[1]:.1f})"/>')
    for k, (x, y, r) in enumerate(((-2.6, -2.0, 0.16), (2.5, -2.6, 0.14), (0.9, -5.2, 0.12))):
        o.append(bomb(p, x, y, r, 80 + k))
    o.append(smoke(p, s, [(-2.4, -4.2, 0.45), (2.3, -4.6, 0.42)]))
    o.append(embers(p, s, 0, -2.6, 2.6, 2.4, 22, 34))
    return "".join(o)


def b_mars_engine(cx, by, s, flame=True):
    """三联火山喷口：一块岩板下挂三座倒扣的小火山，中间大、两侧外倾，各自喷发。"""
    p = L(cx, by, s)
    o = []
    if flame:
        o.append(b_mars_flame(p, s))
    for x, y, w, a in sorted(TRI, key=lambda t: -abs(t[0])):
        top = 2.3
        cone = [(x - 0.55, top), (x - w, y + 0.15), (x - w * 0.6, y), (x - w * 0.15, y + 0.12), (x + w * 0.3, y), (x + w, y + 0.12), (x + 0.55, top)]
        cone = rot(cone, a, x, top)
        cid = nid("tc")
        d = path_d([p(*q) for q in cone])
        o.append(f'<clipPath id="{cid}"><path d="{d}"/></clipPath><path d="{d}" fill="url(#obsidian)"/>')
        o.append(f'<g clip-path="url(#{cid})">' + lava(p, rot([(x - 0.2, top), (x - 0.45, (top + y) / 2), (x - 0.7, y + 0.2)], a, x, top), 0.06 * s, 0.9) + "</g>")
        o.append(f'<path d="{d}" fill="none" stroke="{OBS_D}" stroke-width="2" stroke-linejoin="round"/>')
        e = p(*rot([(x, y + 0.05)], a, x, top)[0])
        o.append(f'<ellipse cx="{e[0]:.1f}" cy="{e[1]:.1f}" rx="{w*0.85*s:.1f}" ry="{0.2*s:.1f}" fill="{LAVA}" stroke="{OBS_D}" stroke-width="2" '
                 f'transform="rotate({-a} {e[0]:.1f} {e[1]:.1f})" filter="url(#glowS)"/>')
        o.append(f'<ellipse cx="{e[0]:.1f}" cy="{e[1]:.1f}" rx="{w*0.5*s:.1f}" ry="{0.1*s:.1f}" fill="{LAVA_W}" transform="rotate({-a} {e[0]:.1f} {e[1]:.1f})"/>')
    plate = jitter([(-2.5, 2.15), (2.5, 2.15), (2.35, 2.75), (2.0, 3.05), (-2.0, 3.05), (-2.35, 2.75)], 0.04, 6)
    o.append(poly([p(*q) for q in plate], "url(#obsidian)", f'stroke="{OBS_D}" stroke-width="2"'))
    o.append(lava(p, [(-2.3, 2.5), (-0.8, 2.6), (0.6, 2.45), (2.25, 2.55)], 0.05 * s, 0.85))
    o.append(rect(p, -2.2, 3.05, 2.2, 3.4, OBS_D, f'stroke="{LAVA}" stroke-width="1.2"'))
    return "".join(o)


def b_mars_fins(cx, by, s, ghost=True):
    """熔岩龙翼：黑曜石骨架撑开一片发光的熔岩翼膜，下沿是弧形扇贝边，骨尖带爪。"""
    p = L(cx, by, s)
    o = []
    if ghost:
        o.append(rect(p, -2, 0, 2, 4.2, "#2A1830", 'stroke="#8A5A60" stroke-width="2" stroke-dasharray="7 6"'))
        q = p(0, 3.7)
        o.append(text(q[0], q[1], "燃料舱", 14, "#B08A8C", 700, "middle"))
    root = (2.0, 3.0)
    tips = [(4.7, 1.9), (4.55, -0.2), (3.45, -1.45)]
    for sg in (-1, 1):
        def m(q):
            return p(sg * q[0], q[1])
        # 翼膜：根 → 骨尖 1 → 扇贝 → 骨尖 2 → 扇贝 → 骨尖 3 → 回根部下沿
        d = f"M{m(root)[0]:.1f},{m(root)[1]:.1f} L{m(tips[0])[0]:.1f},{m(tips[0])[1]:.1f} "
        for a, b in ((tips[0], tips[1]), (tips[1], tips[2])):
            mid = ((a[0] + b[0]) / 2 - 0.55, (a[1] + b[1]) / 2 + 0.1)
            d += f"Q{m(mid)[0]:.1f},{m(mid)[1]:.1f} {m(b)[0]:.1f},{m(b)[1]:.1f} "
        d += f"Q{m((2.6, -0.2))[0]:.1f},{m((2.6, -0.2))[1]:.1f} {m((2.0, 0.6))[0]:.1f},{m((2.0, 0.6))[1]:.1f} Z"
        fid = nid("wing")
        o.append(f'<clipPath id="{fid}"><path d="{d}"/></clipPath><path d="{d}" fill="url(#lavaWing)" opacity="0.95"/>')
        o.append(f'<g clip-path="url(#{fid})">')
        for t in tips:  # 翼膜脉络
            o.append(f'<path d="M{pts([m((2.4, 1.8)), m(((2.4 + t[0]) / 2 + 0.1, (1.8 + t[1]) / 2 - 0.2)), m(t)])}" fill="none" stroke="{LAVA_W}" stroke-width="1.5" opacity="0.55"/>')
        o.append("</g>")
        o.append(f'<path d="{d}" fill="none" stroke="{LAVA}" stroke-width="2.4" filter="url(#glowS)"/>')
        for t in tips:  # 骨架
            o.append(f'<path d="M{pts([m(root), m(((root[0] + t[0]) / 2, (root[1] + t[1]) / 2 + 0.25)), m(t)])}" fill="none" stroke="#050204" stroke-width="{0.26*s:.1f}" stroke-linecap="round" stroke-linejoin="round"/>')
            o.append(f'<path d="M{pts([m(root), m(((root[0] + t[0]) / 2, (root[1] + t[1]) / 2 + 0.25)), m(t)])}" fill="none" stroke="{GLASS_M}" stroke-width="{0.12*s:.1f}" stroke-linecap="round" stroke-linejoin="round"/>')
            c = [m(t), m((t[0] + 0.25, t[1] - 0.15)), m((t[0] + 0.05, t[1] + 0.2))]
            o.append(poly(c, "#050204"))
        q = m(root)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.28*s:.1f}" fill="{GLASS_D}" stroke="{LAVA}" stroke-width="2"/>')
    o.append(f'<path d="M{pts([p(0, 2.0), p(0.12, 0.6), p(0, -1.1)])}" fill="none" stroke="#050204" stroke-width="{0.3*s:.1f}" stroke-linecap="round"/>')
    o.append(f'<path d="M{pts([p(0, 2.0), p(0.12, 0.6), p(0, -1.1)])}" fill="none" stroke="{GLASS_M}" stroke-width="{0.13*s:.1f}" stroke-linecap="round"/>')
    o.append(poly([p(0, -1.1), p(0.3, -1.3), p(0.05, -0.85)], "#050204"))
    return "".join(o)


# ================================================================ 木星 B
def b_jup_nose(cx, by, s):
    """气旋钻鼻锥：条带拧成螺旋的锥，像一个旋转的风暴钻头，侧面大红斑当风眼，尖端电光。"""
    p = L(cx, by, s)
    o = []
    g = p(0, 2.0)
    o.append(f'<circle cx="{g[0]:.1f}" cy="{g[1]:.1f}" r="{2.5*s:.1f}" fill="{JUP_NEON}" opacity="0.18" filter="url(#blur30)"/>')
    cone = (f"M{p(-2,0.35)[0]:.1f},{p(-2,0.35)[1]:.1f} C{p(-1.9,1.6)[0]:.1f},{p(-1.9,1.6)[1]:.1f} {p(-0.6,3.4)[0]:.1f},{p(-0.6,3.4)[1]:.1f} {p(0,4.3)[0]:.1f},{p(0,4.3)[1]:.1f} "
            f"C{p(0.6,3.4)[0]:.1f},{p(0.6,3.4)[1]:.1f} {p(1.9,1.6)[0]:.1f},{p(1.9,1.6)[1]:.1f} {p(2,0.35)[0]:.1f},{p(2,0.35)[1]:.1f} Z")
    cid = nid("drill")
    o.append(f'<clipPath id="{cid}"><path d="{cone}"/></clipPath><path d="{cone}" fill="{CREAM}"/>')
    o.append(f'<g clip-path="url(#{cid})">')
    cols = [TAN, BROWN, TAN, "#E8C890"]
    for k in range(9):  # 螺旋条带：斜向弯曲的宽带
        y0 = -0.6 + k * 0.6
        seq_top = [p(x, y0 + 0.32 + 0.35 * x + 0.08 * math.sin(x * 2)) for x in [-2.2 + i * 0.22 for i in range(21)]]
        seq_bot = [p(x, y0 + 0.35 * x + 0.08 * math.sin(x * 2)) for x in [2.2 - i * 0.22 for i in range(21)]]
        o.append(f'<path d="M{pts(seq_top + seq_bot)} Z" fill="{cols[k % 4]}"/>')
    gr = p(-0.85, 1.25)
    o.append(f'<ellipse cx="{gr[0]:.1f}" cy="{gr[1]:.1f}" rx="{0.62*s:.1f}" ry="{0.36*s:.1f}" fill="url(#cycloneG)" stroke="{SPOT_L}" stroke-width="2"/>'
             + swirl(p, s, -0.85, 1.25, 0.55, 1.8, SPOT_L, 2.2, 0.95, 0.58))
    o.append(f'<rect x="{p(-2.2,4.4)[0]:.1f}" y="{p(-2.2,4.4)[1]:.1f}" width="{4.4*s:.1f}" height="{4.1*s:.1f}" fill="url(#tubeShade)"/></g>')
    o.append(f'<path d="{cone}" fill="none" stroke="{JUP_NEON}" stroke-width="2.2" filter="url(#glowS)"/>')
    for k, (a, b) in enumerate((((1.3, 1.3), (2.4, 2.1)), ((-1.6, 0.6), (-2.6, 1.0)))):  # 旋转的风线
        o.append(f'<path d="M{pts([p(*a), p((a[0]+b[0])/2, (a[1]+b[1])/2 + 0.25), p(*b)])}" fill="none" stroke="{CREAM}" stroke-width="3" stroke-linecap="round" opacity="0.7"/>')
    t = p(0, 4.35)
    o.append(f'<circle cx="{t[0]:.1f}" cy="{t[1]:.1f}" r="{0.5*s:.1f}" fill="#8C6BFF" opacity="0.45" filter="url(#blur8)"/>'
             f'<circle cx="{t[0]:.1f}" cy="{t[1]:.1f}" r="{0.14*s:.1f}" fill="#FFFFFF" stroke="{BOLT}" stroke-width="2" filter="url(#glowS)"/>')
    o.append(bolt(p, (0, 4.35), (-0.8, 4.9), seed=31, w=2) + bolt(p, (0, 4.35), (0.75, 4.85), seed=32, w=2))
    o.append(rect(p, -2.2, 0, 2.2, 0.35, BROWN, f'stroke="{CREAM}" stroke-width="1"'))
    return "".join(o)


b_jup_tank = G.jup_tank  # 12-09 已并入 A 版


RINGS = [(1.95, 1.75, 0.34), (1.2, 2.25, 0.42), (0.45, 2.8, 0.5)]  # (y, rx, ry) 线圈环


def b_jup_flame(p, s):
    o = []
    flame = [p(-2.4, 0.3), p(-2.7, -1.6), p(-1.3, -4.6), p(0, -6.3), p(1.3, -4.6), p(2.7, -1.6), p(2.4, 0.3)]
    d = (f"M{flame[0][0]:.1f},{flame[0][1]:.1f} C{flame[1][0]:.1f},{flame[1][1]:.1f} {flame[2][0]:.1f},{flame[2][1]:.1f} {flame[3][0]:.1f},{flame[3][1]:.1f} "
         f"C{flame[4][0]:.1f},{flame[4][1]:.1f} {flame[5][0]:.1f},{flame[5][1]:.1f} {flame[6][0]:.1f},{flame[6][1]:.1f} Z")
    o.append(f'<path d="{d}" fill="#8C6BFF" opacity="0.35" filter="url(#blur8)"/><path d="{d}" fill="url(#stormFlame)" opacity="0.85"/>')
    core = [p(-0.7, 0.4), p(-0.55, -5.2), p(0, -6.0), p(0.55, -5.2), p(0.7, 0.4)]  # 青白等离子束
    o.append(f'<path d="M{pts(core)} Z" fill="{BOLT}" opacity="0.5" filter="url(#blur3)"/>')
    o.append(f'<path d="M{pts([p(-0.35, 0.4), p(-0.25, -4.8), p(0, -5.4), p(0.25, -4.8), p(0.35, 0.4)])} Z" fill="#FFFFFF"/>')
    for y, rx in ((-1.6, 1.5), (-3.0, 1.15), (-4.3, 0.8)):  # 冲出去的电浆环
        q = p(0, y)
        o.append(f'<ellipse cx="{q[0]:.1f}" cy="{q[1]:.1f}" rx="{rx*s:.1f}" ry="{0.28*s:.1f}" fill="none" stroke="{BOLT}" stroke-width="{0.09*s:.1f}" opacity="0.8" filter="url(#glowS)"/>')
    o.append(bolt(p, (-1.5, -0.8), (-2.5, -3.0), seed=51) + bolt(p, (1.4, -1.8), (2.4, -3.9), seed=52))
    return "".join(o)


def b_jup_engine(cx, by, s, flame=True):
    """电浆环加速器：短颈下面三道越来越大的线圈环，中间一束等离子，环与环之间跳电弧。"""
    p = L(cx, by, s)
    o = []
    if flame:
        o.append(b_jup_flame(p, s))
    o.append(poly([p(-1.5, 3.05), p(1.5, 3.05), p(1.1, 2.0), p(-1.1, 2.0)], "url(#brownBell)", f'stroke="{CREAM}" stroke-width="1.5"'))
    beam = [p(-0.55, 2.1), p(0.55, 2.1), p(0.7, 0.3), p(-0.7, 0.3)]
    o.append(f'<path d="M{pts(beam)} Z" fill="{BOLT}" opacity="0.55" filter="url(#blur3)"/>')
    o.append(f'<path d="M{pts([p(-0.25, 2.1), p(0.25, 2.1), p(0.3, 0.3), p(-0.3, 0.3)])} Z" fill="#FFFFFF"/>')
    for y, rx, ry in RINGS:  # 后半环
        q = p(0, y)
        o.append(f'<path d="M{q[0]-rx*s:.1f},{q[1]:.1f} A{rx*s:.1f},{ry*s:.1f} 0 0 1 {q[0]+rx*s:.1f},{q[1]:.1f}" fill="none" stroke="{BROWN}" stroke-width="{0.32*s:.1f}"/>')
    for (y0, rx0, _), (y1, rx1, _) in zip(RINGS, RINGS[1:]):  # 环间电弧
        o.append(bolt(p, (-rx0 * 0.9, y0), (-rx1 * 0.9, y1), seed=int(y0 * 10), w=1.8, n=3) + bolt(p, (rx0 * 0.9, y0), (rx1 * 0.9, y1), seed=int(y0 * 10) + 1, w=1.8, n=3))
    for y, rx, ry in RINGS:  # 前半环：奶油条带 + 青色电光边
        q = p(0, y)
        dfront = f"M{q[0]-rx*s:.1f},{q[1]:.1f} A{rx*s:.1f},{ry*s:.1f} 0 0 0 {q[0]+rx*s:.1f},{q[1]:.1f}"
        o.append(f'<path d="{dfront}" fill="none" stroke="{BROWN}" stroke-width="{0.36*s:.1f}" stroke-linecap="round"/>')
        o.append(f'<path d="{dfront}" fill="none" stroke="{CREAM}" stroke-width="{0.26*s:.1f}" stroke-linecap="round"/>')
        o.append(f'<path d="{dfront}" fill="none" stroke="{TAN}" stroke-width="{0.07*s:.1f}"/>')
        o.append(f'<path d="M{q[0]-rx*s:.1f},{q[1]+0.13*s:.1f} A{rx*s:.1f},{ry*s:.1f} 0 0 0 {q[0]+rx*s:.1f},{q[1]+0.13*s:.1f}" fill="none" stroke="{BOLT}" stroke-width="2.5" filter="url(#glowS)"/>')
    o.append(rect(p, -2.2, 3.05, 2.2, 3.4, BROWN, f'stroke="{CREAM}" stroke-width="1"'))
    return "".join(o)


FEATHERS = [(12, 2.5), (-14, 2.85), (-40, 2.85), (-66, 2.5)]  # (方向角, 长度)，从根部往外下方展开


def feather(p, sg, root, ang, ln, k):
    a = math.radians(ang)
    ux, uy = math.cos(a), math.sin(a)
    nx, ny = -uy, ux
    def at(t, w):
        return p(sg * (root[0] + ux * ln * t + nx * w), root[1] + uy * ln * t + ny * w)
    top = [at(t, w) for t, w in ((0, 0.22), (0.3, 0.38), (0.6, 0.36), (0.85, 0.2), (1.0, 0))]
    bot = [at(t, -w) for t, w in ((0.92, 0.12), (0.8, 0.3), (0.7, 0.16), (0.55, 0.36), (0.42, 0.18), (0.28, 0.34), (0.12, 0.2), (0, 0.2))]  # 下沿锯齿 = 闪电
    seq = top + bot
    fid = nid("fe")
    d = f"M{pts(seq)} Z"
    o = [f'<clipPath id="{fid}"><path d="{d}"/></clipPath><path d="{d}" fill="{CREAM}"/>',
         f'<g clip-path="url(#{fid})">']
    for t0, t1, col in ((0.25, 0.4, TAN), (0.55, 0.68, BROWN), (0.8, 1.0, "#9FE8FF")):
        o.append(f'<path d="M{pts([at(t0, 0.5), at(t1, 0.5), at(t1, -0.5), at(t0, -0.5)])} Z" fill="{col}" opacity="0.85"/>')
    o.append("</g>")
    o.append(f'<path d="M{pts([at(0, 0), at(0.95, 0)])}" fill="none" stroke="{BROWN}" stroke-width="2" opacity="0.7"/>')
    o.append(f'<path d="{d}" fill="none" stroke="{BOLT}" stroke-width="2.2" stroke-linejoin="round" filter="url(#glowS)"/>')
    return "".join(o)


def b_jup_fins(cx, by, s, ghost=True):
    """雷鸟羽翼：每侧四根扇形展开的羽毛，下沿锯齿像闪电，羽尖青白发光；腹鳍一根长羽。"""
    p = L(cx, by, s)
    o = []
    if ghost:
        o.append(rect(p, -2, 0, 2, 4.2, "#2A1E3A", 'stroke="#8A7A9C" stroke-width="2" stroke-dasharray="7 6"'))
        q = p(0, 3.7)
        o.append(text(q[0], q[1], "燃料舱", 14, "#A89AB8", 700, "middle"))
    root = (2.0, 2.4)
    for sg in (-1, 1):
        for k, (ang, ln) in enumerate(reversed(FEATHERS)):
            o.append(feather(p, sg, root, ang, ln, k))
        q = p(sg * root[0], root[1])
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.35*s:.1f}" fill="{BROWN}" stroke="{JUP_NEON}" stroke-width="2.2"/>')
        tip = p(sg * (root[0] + math.cos(math.radians(-14)) * 2.85), root[1] + math.sin(math.radians(-14)) * 2.85)
        o.append(f'<circle cx="{tip[0]:.1f}" cy="{tip[1]:.1f}" r="{0.35*s:.1f}" fill="{BOLT}" opacity="0.5" filter="url(#blur8)"/>')
    o.append(feather(p, 1, (0, 2.0), -90, 3.0, 9))
    return "".join(o)


# ================================================================ 说明和出图
PARTS_B = [
    ("mars", "鼻锥", "黑曜石尖刺", b_mars_nose, 54, 40, [
        ("造型", ["多面黑曜石尖 + 两根小尖，棱线渗熔岩"]),
        ("材质", ["晶体 Glass 黑 120810（反光 0.3）", "熔岩棱线 Neon 橙 FF5A1F"]),
        ("纹理", ["无贴图，靠切面明暗（MeshPart 硬边）"]),
        ("特效", ["绕尖一圈火星 Particle ×1", "尖端橙 PointLight 闪烁"])]),
    ("mars", "燃料舱", "黑曜晶柱舱", b_mars_tank, 29, 40, [
        ("造型", ["六棱黑曜石柱，正面裂口像熔岩灯"]),
        ("材质", ["柱体 Glass 黑 · 小晶 Glass", "熔岩泡 Neon · 裂口边 Neon 橙"]),
        ("纹理", ["tx_lava_crack 裂缝（新做）"]),
        ("特效", ["熔岩泡上下漂（客户端 Tween）", "裂口 Neon 呼吸 · 无粒子"])]),
    ("mars", "发动机", "三联火山喷口", b_mars_engine, 37, -1, [
        ("造型", ["岩板下三座倒扣小火山，两侧外倾"]),
        ("材质", ["火山 Basalt · 岩板 Slate · 口 Neon"]),
        ("纹理", ["tx_lava_crust 冷却层纹（新做）"]),
        ("特效", ["三股喷发焰 Beam ×3", "火山弹 Particle ×1 · 黑烟 Smoke ×1"])]),
    ("mars", "尾翼", "熔岩龙翼", b_mars_fins, 39, 98, [
        ("造型", ["黑曜石骨架撑开发光熔岩翼膜"]),
        ("材质", ["骨架 Glass 黑 · 翼膜 Neon（透明 0.25）"]),
        ("纹理", ["tx_lava_vein 翼膜脉络（新做）"]),
        ("特效", ["翼膜贴图 UV 慢流 · 骨尖火星", "Particle ×1"])]),
    ("jupiter", "鼻锥", "气旋钻鼻锥", b_jup_nose, 56, 40, [
        ("造型", ["条带拧成螺旋的锥，大红斑当风眼"]),
        ("材质", ["锥体 SmoothPlastic · 尖端电球 Neon"]),
        ("纹理", ["tx_jup_spiral 螺旋条带（新做）", "风眼 fx_swirl_red（现有）"]),
        ("特效", ["整锥慢转 SpinFX（像钻头）", "尖端电弧 Beam 2 道 · 风线 Trail"])]),
    ("jupiter", "燃料舱", "等离子球舱", b_jup_tank, 29, 40, [
        ("造型", ["上下条带舱盖 + 中间等离子玻璃球"]),
        ("材质", ["球 Glass 紫（透明 0.4）· 舱盖 SmoothPlastic", "支柱 Metal · 电极 Neon"]),
        ("纹理", ["tx_jup_bands 舱盖条带（新做）"]),
        ("特效", ["电丝 Beam 6–7 道随机跳", "球内 PointLight 青紫"])]),
    ("jupiter", "发动机", "电浆环加速器", b_jup_engine, 33, -1, [
        ("造型", ["短颈 + 三道由小到大的线圈环"]),
        ("材质", ["线圈 SmoothPlastic 条带 · 边 Neon 青"]),
        ("纹理", ["tx_jup_bands（新做）"]),
        ("特效", ["环间电弧 Beam · 中心等离子 Beam", "尾焰冲出电浆环 Particle ×1"])]),
    ("jupiter", "尾翼", "雷鸟羽翼", b_jup_fins, 39, 98, [
        ("造型", ["每侧四根扇形羽，下沿锯齿像闪电"]),
        ("材质", ["羽面 SmoothPlastic · 描边 Neon 青白"]),
        ("纹理", ["tx_jup_bands 羽面条带（新做）"]),
        ("特效", ["羽尖青白闪 · 飞行时羽毛轻摆", "电光沿边 Beam"])]),
]


def rocket_b(cx, gy, s, kind, flame=True):
    if kind == "mars":
        return (b_mars_engine(cx, gy, s, flame) + b_mars_fins(cx, gy - 3.4 * s, s, False) + b_mars_tank(cx, gy - 3.4 * s, s)
                + b_mars_nose(cx, gy - 11.4 * s, s))
    return (b_jup_engine(cx, gy, s, flame) + b_jup_fins(cx, gy - 3.4 * s, s, False) + b_jup_tank(cx, gy - 3.4 * s, s)
            + b_jup_nose(cx, gy - 11.4 * s, s))


def build_b():
    G.rocket = rocket_b
    G.PARTS = PARTS_B
    G.SETS["mars"]["theme"] = "火山熔岩 B：黑曜石 + 熔岩灯 + 三联火山"
    G.SETS["jupiter"]["theme"] = "雷暴 B：气旋钻 + 等离子球 + 雷鸟羽"
    G.SETS["mars"]["flame"] = ("赤沙尾焰", "三股喷发 FFE9A8 / FFB347 / FF5A1F + 黑烟", ["#FFE9A8", "#FFB347", "#FF5A1F", "#4A3A3C"])
    G.SETS["jupiter"]["flame"] = ("风暴尾焰", "等离子束 FFFFFF / C9F2FF + 金橙外焰 FFB36B", ["#FFFFFF", "#C9F2FF", "#FFB36B", "#8C6BFF"])
    svg = G.build()
    svg = svg.replace("A-G1 · 星球套装 · 第一期", "A-G1 · B 版 · 第一期")
    svg = svg.replace("v4 · 燃料舱取 B 版（黑曜晶柱 / 等离子球）", "B 版 · 和 A 版同主题、换一套造型对比")
    svg = svg.replace("tx_lava_crust 冷却层纹 · tx_lava_crack 龟裂发光", "tx_lava_crust · tx_lava_crack · tx_lava_vein")
    svg = svg.replace("tx_jup_bands 云带（都是 256²，可平铺）", "tx_jup_bands · tx_jup_spiral（都是 256²）")
    return svg


def defs_b():
    return f"""
<linearGradient id="lavaWing" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFB347"/><stop offset="0.5" stop-color="#FF5A1F"/><stop offset="1" stop-color="#7A1206"/></linearGradient>
"""


if __name__ == "__main__":
    old_defs = G.defs
    G.defs = lambda: old_defs() + defs_b()
    out = G.OUT_DIR / "A-G1b_火星赤沙_木星风暴_B版.png"
    render(build_b(), G.W, G.H, str(out))
    print(out)
