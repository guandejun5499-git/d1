"""A-G6 火箭品级总览（12-10）：原厂整箭（第 1–5 档）+ 星球套装定稿，按品级排成一张，真实比例。
第 1–3 档照 studio/shared/BuildLib.lua 的 B.nose / B.tank / B.engine / B.fins 画正立面（高度 B.NOSE_H / TANK_H / ENGINE_H）；
第 4–5 档取 A-D4 定稿；套装取 A-G1 v4、A-G4 定稿、A-G5 定稿（B 版）。
各来源脚本的渐变 id 有重名（例如 featherG），这里按来源给 id 加前缀再拼进同一张图。"""
import re, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import a_d4_parts_final as F4  # noqa: E402  先导入：会把 a_d4_parts 的全局参数换成定稿
import a_g1_sets as G1  # noqa: E402
import g_kit as K  # noqa: E402
import a_g4_sets as G4  # noqa: E402
import a_g5_kun as G5  # noqa: E402
from common import C, text, pill, glow_filters, render  # noqa: E402
from a_d4_parts import L, poly, rect  # noqa: E402

W, H = 3000, 1580
WHITE, GRAPH, GRAPH2 = "#F4F6FB", "#2E3247", "#3B4060"
BASIC_C, ADV_C, ELITE_C, ELITE_D, CYAN, NOZ = "#B8C2D1", "#2F8CFF", "#FFC53D", "#C8901E", "#4FE3F0", "#5A6178"
HOME = "#3BD85C"  # 燃料舱顶一圈家园色（示意用绿色家园）
FLAME = {1: ("#FF8A1F", "#FFE36B"), 2: ("#2F9BFF", "#D9F3FF"), 3: ("#B14DFF", "#FFD7FF")}
NOSE_H, TANK_H, ENGINE_H = {1: 3, 2: 4, 3: 3.4}, {1: 4, 2: 6, 3: 8}, {1: 3, 2: 3.4, 3: 3.4}


# ================================================================ 第 1–3 档（照 BuildLib）
def ellipse(c, rx, ry, fill="none", extra=""):
    return f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{rx:.1f}" ry="{ry:.1f}" fill="{fill}" {extra}/>'


def porthole(p, s, y, rim):
    c = p(0, y)
    return f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{0.42*s:.1f}" fill="#7FD8FF" stroke="{rim}" stroke-width="{0.12*s:.1f}"/>' \
           f'<circle cx="{c[0]-0.12*s:.1f}" cy="{c[1]-0.12*s:.1f}" r="{0.1*s:.1f}" fill="#FFFFFF" opacity="0.8"/>'


def ogive(p, y0, h, fill, edge):
    a, b = p(-2, y0), p(2, y0)
    c1, c2, t = p(-2, y0 + h * 0.55), p(-0.95, y0 + h * 0.97), p(0, y0 + h)
    d1, d2 = p(0.95, y0 + h * 0.97), p(2, y0 + h * 0.55)
    return (f'<path d="M{a[0]:.1f},{a[1]:.1f} C{c1[0]:.1f},{c1[1]:.1f} {c2[0]:.1f},{c2[1]:.1f} {t[0]:.1f},{t[1]:.1f} '
            f'C{d1[0]:.1f},{d1[1]:.1f} {d2[0]:.1f},{d2[1]:.1f} {b[0]:.1f},{b[1]:.1f} Z" fill="{fill}" stroke="{edge}" stroke-width="1.5"/>')


def seg_ring(p, s, y, rx, ry, col, tilt, half):
    """全息分段环（B.fx.haloRing）：half = back / front。"""
    c = p(0, y)
    if half == "back":
        return ellipse(c, rx * s, ry * s, "none", f'stroke="{col}" stroke-width="{0.14*s:.1f}" stroke-dasharray="{0.5*s:.1f} {0.32*s:.1f}" '
                                                 f'opacity="0.45" transform="rotate({tilt} {c[0]:.1f} {c[1]:.1f})"')
    a, b = (c[0] - rx * s, c[1]), (c[0] + rx * s, c[1])
    return (f'<path d="M{a[0]:.1f},{a[1]:.1f} A{rx*s:.1f},{ry*s:.1f} 0 0 0 {b[0]:.1f},{b[1]:.1f}" fill="none" stroke="{col}" '
            f'stroke-width="{0.16*s:.1f}" stroke-dasharray="{0.5*s:.1f} {0.32*s:.1f}" filter="url(#glowS)" '
            f'transform="rotate({tilt} {c[0]:.1f} {c[1]:.1f})"/>')


def nose_t(tier, cx, by, s):
    p = L(cx, by, s)
    H_ = NOSE_H[tier]
    o = []
    if tier == 3:
        o.append(seg_ring(p, s, H_ * 0.42, 2.7, 0.5, "#FFD45A", -14, "back"))
    o.append(rect(p, -2.15, 0, 2.15, 0.3, GRAPH))
    if tier == 1:  # 白色子弹头
        o.append(ogive(p, 0.3, H_ - 0.3, "url(#whiteBody)", "#9AA3B8"))
        o.append(porthole(p, s, 1.3, GRAPH))
        q = p(0, H_ - 0.12)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.21*s:.1f}" fill="{GRAPH}"/>')
    elif tier == 2:  # 白色尖锥 + 蓝锥尖 + 蓝底环 + 导流小翼 + 尖针
        h = H_ - 0.3
        top = 0.3 + h
        for sg in (-1, 1):
            o.append(poly([p(sg * 1.7, 0.5), p(sg * 2.45, 0.5), p(sg * 1.95, 1.8)], ADV_C, 'stroke="#1A5FC0" stroke-width="1.2"'))
        cone = [p(-2, 0.3), p(0, top), p(2, 0.3)]
        o.append(poly(cone, "url(#whiteBody)", 'stroke="#9AA3B8" stroke-width="1.5"'))
        y0 = 0.3 + h * 0.58
        r0 = 2 * (1 - (y0 - 0.3) / h)
        o.append(poly([p(-r0, y0), p(0, top), p(r0, y0)], ADV_C))
        o.append(rect(p, -2.08, 0.3, 2.08, 0.62, ADV_C))
        o.append(rect(p, -0.08, top - 0.1, 0.08, top + 0.45, ADV_C))
        q = p(0, top + 0.5)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.13*s:.1f}" fill="#FFFFFF" stroke="{ADV_C}" stroke-width="1.2"/>')
        o.append(porthole(p, s, 1.15, GRAPH))
    else:  # 黄金子弹头 + 发光底环 + 竖棱 + 金框舷窗 + 顶灯 + 金色全息环
        o.append(rect(p, -2.1, 0.3, 2.1, 0.45, "#FFE08A", 'filter="url(#glowS)"'))
        h = H_ - 0.45
        o.append(ogive(p, 0.45, h, "url(#goldBody)", ELITE_D))
        for x in (-1.25, -0.45, 0.45, 1.25):  # 竖棱（沿锥面）
            a, b = p(x * 1.05, 0.45 + h * 0.38), p(x * 0.55, 0.45 + h * 0.8)
            o.append(f'<path d="M{a[0]:.1f},{a[1]:.1f} L{b[0]:.1f},{b[1]:.1f}" stroke="{ELITE_D}" stroke-width="{0.14*s:.1f}" stroke-linecap="round"/>')
        o.append(porthole(p, s, 1.2, ELITE_D))
        o.append(rect(p, -0.38, H_ - 0.2, 0.38, H_ + 0.02, ELITE_D))
        q = p(0, H_ + 0.28)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.7*s:.1f}" fill="#FFE08A" opacity="0.5" filter="url(#blur8)"/>'
                 f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.31*s:.1f}" fill="#FFFFFF"/>')
        o.append(seg_ring(p, s, H_ * 0.42, 2.7, 0.5, "#FFD45A", -14, "front"))
    return "".join(o)


def tank_shell(p, s, H_):
    o = [rect(p, -2.15, 0, 2.15, 0.35, GRAPH), rect(p, -2.06, 0.35, 2.06, 0.5, GRAPH2),
         rect(p, -2, 0.5, 2, H_ - 0.5, "url(#whiteBody)"), rect(p, -2.06, H_ - 0.5, 2.06, H_ - 0.35, GRAPH2),
         rect(p, -2.2, H_ - 0.35, 2.2, H_, GRAPH), rect(p, -2.01, H_ - 1.05, 2.01, H_ - 0.7, HOME)]
    return o


def power_cell(p, s, sg, y0, h):
    x = sg * 3.1
    o = [rect(p, sg * 1.95, y0 + 0.5, sg * 2.6, y0 + 0.74, ELITE_C), rect(p, sg * 1.95, y0 + h - 0.74, sg * 2.6, y0 + h - 0.5, ELITE_C)]
    o.append(rect(p, x - 0.72, y0, x + 0.72, y0 + 0.3, GRAPH))
    o.append(rect(p, x - 0.65, y0 + 0.3, x + 0.65, y0 + h - 0.3, GRAPH2))
    o.append(rect(p, x - 0.72, y0 + h - 0.3, x + 0.72, y0 + h, GRAPH))
    for i in (1, 2, 3):
        yy = y0 + 0.3 + (h - 0.6) * i / 4
        o.append(rect(p, x - 0.68, yy - 0.09, x + 0.68, yy + 0.09, CYAN, 'filter="url(#glowS)"'))
    o.append(rect(p, x + sg * 0.6 - 0.06, y0 + 0.45, x + sg * 0.6 + 0.06, y0 + h - 0.45, WHITE))
    for yy in (0.62, h - 0.62):
        o.append(rect(p, x - 0.73, y0 + yy - 0.12, x + 0.73, y0 + yy + 0.12, ELITE_C))
    return "".join(o)


def tank_t(tier, cx, by, s):
    p = L(cx, by, s)
    H_ = TANK_H[tier]
    o = []
    if tier == 3:
        o.append(seg_ring(p, s, H_ * 0.55, 4.3, 0.75, CYAN, 8, "back"))
        for sg in (-1, 1):
            o.append(power_cell(p, s, sg, H_ * 0.3, 3.4))
    o += tank_shell(p, s, H_)
    if tier == 1:
        o.append(rect(p, -2.01, 1.0, 2.01, 1.4, BASIC_C))
        for x in (-1.98, 0, 1.98):
            o.append(rect(p, x - (0.06 if abs(x) > 1 else 0.25), 1.75, x + (0.06 if abs(x) > 1 else 0.25), 2.25, BASIC_C))
    elif tier == 2:
        for f in (0.28, 0.52):
            o.append(rect(p, -2.01, H_ * f, 2.01, H_ * f + 0.5, ADV_C))
        for x in (-1.23, 1.23):
            o.append(rect(p, x - 0.1, H_ * 0.5 - (H_ - 2.6) / 2, x + 0.1, H_ * 0.5 + (H_ - 2.6) / 2, "#5FB8FF", 'filter="url(#glowS)"'))
        c = p(0, H_ * 0.74)
        o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{0.6*s:.1f}" fill="{ADV_C}"/>')
        o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]+0.08*s:.1f}" r="{0.21*s:.1f}" fill="#FFFFFF"/>'
                 + poly([(c[0] - 0.19 * s, c[1] + 0.02 * s), (c[0], c[1] - 0.36 * s), (c[0] + 0.19 * s, c[1] + 0.02 * s)], "#FFFFFF"))
    else:
        for f in (0.3, 0.45, 0.6):
            o.append(rect(p, -2.01, H_ * f, 2.01, H_ * f + 0.5, ELITE_C))
        for x in (-1.48, 1.48):  # 卡箍 + 金色发光槽 + 卡箍脚
            o.append(rect(p, x - 0.35, 0.8, x + 0.35, H_ - 0.8, GRAPH))
            o.append(rect(p, x - 0.09, 1.5, x + 0.09, H_ - 1.5, "#FFD45A", 'filter="url(#glowS)"'))
            for yy in (1.0, H_ - 1.15):
                o.append(rect(p, x - 0.45, yy - 0.25, x + 0.45, yy + 0.25, GRAPH2))
        o.append(seg_ring(p, s, H_ * 0.55, 4.3, 0.75, CYAN, 8, "front"))
    return "".join(o)


def flame_t(p, s, tier, ln):
    outer, inner = FLAME[tier]
    q = p(0, -ln * 0.35)
    o = [f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{1.9*s:.1f}" fill="{outer}" opacity="0.5" filter="url(#blur8)"/>']
    for w, l, col in ((1.45, ln, outer), (0.8, ln * 0.62, inner)):
        a, b, t = p(-w, 0.05), p(w, 0.05), p(0, -l)
        c1, c2 = p(-w * 0.9, -l * 0.45), p(w * 0.9, -l * 0.45)
        o.append(f'<path d="M{a[0]:.1f},{a[1]:.1f} Q{c1[0]:.1f},{c1[1]:.1f} {t[0]:.1f},{t[1]:.1f} Q{c2[0]:.1f},{c2[1]:.1f} {b[0]:.1f},{b[1]:.1f} Z" fill="{col}"/>')
    return "".join(o)


def engine_t(tier, cx, by, s):
    p = L(cx, by, s)
    H_ = ENGINE_H[tier]
    fl = FLAME[tier][0]
    o = [flame_t(p, s, tier, 4.2 if tier == 1 else 4.6)]
    if tier == 3:  # 两侧小推进舱
        for sg in (-1, 1):
            x = sg * 2.35
            o.append(rect(p, x - 0.43, 0.9, x + 0.43, 1.02, fl, 'filter="url(#glowS)"'))
            o.append(rect(p, x - 0.4, 1.0, x + 0.4, 2.3, GRAPH))
            o.append(rect(p, x - 0.3, 2.3, x + 0.3, 2.55, ELITE_C))
    o.append(poly([p(-1.55, 0), p(1.55, 0), p(0.97, 1.1), p(-0.97, 1.1)], NOZ if tier == 1 else ("#4A5270" if tier == 2 else GRAPH2)))
    o.append(rect(p, -1.59, 0, 1.59, 0.12, fl, 'filter="url(#glowS)"'))
    o.append(rect(p, -1.6, 1.1, 1.6, 1.6, GRAPH))
    o.append(rect(p, -1.9, 1.6, 1.9, 1.9, GRAPH2))
    o.append(rect(p, -2, 1.9, 2, H_ - 0.35, "url(#whiteBody)"))
    o.append(rect(p, -2.2, H_ - 0.35, 2.2, H_, GRAPH))
    if tier == 1:
        o.append(rect(p, -2.01, 2.05, 2.01, 2.33, BASIC_C))
    elif tier == 2:
        for y in (1.2, 1.42):
            o.append(rect(p, -1.63, y, 1.63, y + 0.08, fl, 'filter="url(#glowS)"'))
        o.append(rect(p, -2.01, H_ - 0.85, 2.01, H_ - 0.5, ADV_C))
        for x, w in ((-1.98, 0.06), (-1.41, 0.15), (0, 0.21), (1.41, 0.15), (1.98, 0.06)):
            o.append(rect(p, x - w, 2.08, x + w, 2.42, GRAPH))
    else:
        for y in (1.15, 1.48):
            o.append(rect(p, -1.65, y, 1.65, y + 0.06, fl, 'filter="url(#glowS)"'))
        o.append(rect(p, -1.63, 1.3, 1.63, 1.42, fl, 'filter="url(#glowS)"'))
        o.append(rect(p, -2.01, 1.95, 2.01, 2.17, ELITE_C))
        o.append(rect(p, -2.01, 2.25, 2.01, 2.6, fl, 'filter="url(#glowS)"'))
        o.append(rect(p, -2.01, 2.68, 2.01, 2.9, ELITE_C))
        for x in (-1.38, 1.38):  # 金色装甲
            o.append(rect(p, x - 0.45, 1.1, x + 0.45, 2.4, ELITE_C, f'stroke="{ELITE_D}" stroke-width="1"'))
            o.append(rect(p, x - 0.25, 1.35, x + 0.25, 2.15, ELITE_D))
    return "".join(o)


def fins_t(tier, cx, by, s):
    p = L(cx, by, s)
    o = []
    for sg in (-1, 1):
        def q(x, y):
            return p(sg * x, y)
        if tier == 1:
            o.append(poly([q(1.85, -1.4), q(2.35, -1.4), q(2.35, 1.4), q(1.85, 1.4)], GRAPH))
            o.append(poly([q(2.1, -1.4), q(3.6, -1.4), q(3.6, 0.8), q(2.1, 2.4)], "url(#finGray)", f'stroke="#7A8398" stroke-width="1.5"'))
        elif tier == 2:
            o.append(poly([q(1.85, -2.0), q(2.35, -2.0), q(2.35, 1.6), q(1.85, 1.6)], GRAPH))
            o.append(poly([q(2.1, -2.1), q(4.3, -2.1), q(4.3, -0.5), q(2.1, 2.5)], "url(#finBlue)", 'stroke="#1A5FC0" stroke-width="1.5"'))
            o.append(poly([q(2.23, -2.2), q(2.67, -2.2), q(2.67, 1.0), q(2.23, 1.0)], WHITE))
        else:
            o.append(poly([q(2.0, 1.03), q(2.9, 1.03), q(2.9, 1.37), q(2.0, 1.37)], GRAPH))
            o.append(poly([q(2.9, 0.25), q(4.8, 0.25), q(4.8, 2.15), q(2.9, 2.15)], "#1C1A3A", f'stroke="{GRAPH}" stroke-width="{0.22*s:.1f}"'))
            for off in (-0.92, -0.62, 0, 0.62, 0.92):
                o.append(poly([q(2.9, 1.2 + off - 0.07), q(4.8, 1.2 + off - 0.07), q(4.8, 1.2 + off + 0.07), q(2.9, 1.2 + off + 0.07)], ELITE_C))
                o.append(poly([q(3.85 + off - 0.07, 0.25), q(3.85 + off + 0.07, 0.25), q(3.85 + off + 0.07, 2.15), q(3.85 + off - 0.07, 2.15)], ELITE_C))
            c = q(4.85, 2.15)
            o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{0.5*s:.1f}" fill="#E8C8FF" opacity="0.5" filter="url(#blur8)"/>'
                     f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{0.21*s:.1f}" fill="#F4E6FF"/>')
    return "".join(o)


def rocket_t(tier):
    def f(cx, gy, s):
        e, t = ENGINE_H[tier], TANK_H[tier]
        return (engine_t(tier, cx, gy, s) + fins_t(tier, cx, gy - e * s, s) + tank_t(tier, cx, gy - e * s, s)
                + nose_t(tier, cx, gy - (e + t) * s, s))
    return f


T_DEFS = glow_filters() + """
<linearGradient id="whiteBody" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#B9C1D2"/><stop offset="0.35" stop-color="#FFFFFF"/><stop offset="0.7" stop-color="#E9ECF4"/><stop offset="1" stop-color="#A2AABD"/></linearGradient>
<linearGradient id="goldBody" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#B8761A"/><stop offset="0.35" stop-color="#FFE27A"/><stop offset="0.7" stop-color="#FFC53D"/><stop offset="1" stop-color="#A8650F"/></linearGradient>
<linearGradient id="finGray" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#DDE3EE"/><stop offset="1" stop-color="#8E98AE"/></linearGradient>
<linearGradient id="finBlue" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#6FB4FF"/><stop offset="1" stop-color="#1A5FC0"/></linearGradient>
"""


# ================================================================ id 前缀（不同来源的渐变同名）
def scoped(pfx, svg):
    svg = re.sub(r'id="([^"]+)"', lambda m: f'id="{pfx}_{m.group(1)}"', svg)
    svg = re.sub(r'url\(#([^)]+)\)', lambda m: f'url(#{pfx}_{m.group(1)})', svg)
    return re.sub(r'href="#([^"]+)"', lambda m: f'href="#{pfx}_{m.group(1)}"', svg)


def short(names):
    out = []
    for n in names:
        for suf in ("燃料舱", "发动机", "鼻锥", "尾翼"):
            if n.endswith(suf) and len(n) > len(suf):
                n = n[: -len(suf)]
                break
        out.append(n)
    return " · ".join(out)


def set_names(parts, key, idx_key=0):
    by = {pt[1]: pt[2] for pt in parts if pt[idx_key] == key}
    return short([by[k] for k in ("鼻锥", "燃料舱", "发动机", "尾翼")])


# 品级：(级, 英文, 中文, 渐变, 文字色, 内圈)
TIERS = [(1, "BASIC", "基础", ["#8E9AB0", "#3B4258"], "#B8C2D1", None),
         (2, "ADVANCED", "高级", ["#2F8CFF", "#102C6E"], "#5FA8FF", None),
         (3, "ELITE", "精英", ["#FFC53D", "#3A2508"], "#FFC53D", None),
         (4, "EPIC", "史诗", ["#A45CFF", "#2A0F5E"], "#C78CFF", None),
         (5, "LEGEND", "传说", ["#FF9A2E", "#4A1A06"], "#FFB35C", "rainbowH"),
         (6, "MYTHIC", "神话", ["#FF4D6A", "#C8102E", "#3A0410"], "#FF6B84", "mythicH"),
         (0, "LIMITED", "限定", ["#5CFFC0", "#12A884", "#042E28"], "#5CFFC0", "limitedH")]

ORIG = {1: ("全基础", "基础 · 基础 · 基础 · 基础", "第 1 档 · 免费不限量"),
        2: ("全高级", "气动 · 大 · 涡轮 · 后掠", "第 2 档"),
        3: ("全精英", "黄金 · 巨型 · 等离子 · 栅格", "第 3 档"),
        4: ("全史诗", "流星 · 冷凝 · 离子 · 鳍刃", "第 4 档 · A-D4 定稿"),
        5: ("全传说", "王冠 · 反物质 · 曲率 · 星翼", "第 5 档 · A-D4 定稿")}


def sets_by_tier():
    g4 = {k: f for f, k in zip([r[0] for r in G4.rockets("F")], ("saturn", "uranus", "neptune"))}
    kun = G5.compose(G5.kun_engine_b, G5.kun_fins_b, G5.kun_tank_b, G5.kun_nose_b)
    kun_parts = [pt for pt in G5.PARTS if pt[-1] == "B 版"]
    S4 = G4.SETS
    return {
        3: [("g1", lambda cx, gy, s: G1.rocket(cx, gy, s, "mars"), "火星 · 赤沙", set_names(G1.PARTS, "mars"), "单件 1,500 金币", "4 件：掠过门金币翻倍")],
        4: [("g1", lambda cx, gy, s: G1.rocket(cx, gy, s, "jupiter"), "木星 · 风暴", set_names(G1.PARTS, "jupiter"), "单件 5,000 金币", "4 件：每圈多 1 颗星尘碎片")],
        5: [("g4", g4["saturn"], "土星 · 星环", set_names(G4.V["F"]["parts"], "saturn"), "单件 15,000 金币", "4 件：" + S4["saturn"]["effect"])],
        6: [("g4", g4["uranus"], "天王星 · 冰晶", set_names(G4.V["F"]["parts"], "uranus"), "单件 40,000 金币", "4 件：" + S4["uranus"]["effect"]),
            ("g4", g4["neptune"], "海王星 · 深渊", set_names(G4.V["F"]["parts"], "neptune"), "单件 100,000 金币", "4 件：" + S4["neptune"]["effect"])],
        0: [("g5", kun, "星鲲号", short([{pt[1]: pt[2] for pt in kun_parts}[k] for k in ("鼻锥", "燃料舱", "发动机", "尾翼")]),
             "单件 40 鲲鳞（活动兑换）", "4 件：" + G5.STB["effect"])],
    }


def build():
    S = 21
    sets = sets_by_tier()
    slots = [1, 1, 1, 1, 1, 2, 1]
    x0, lab_w, gap = 28, 150, 12
    sw = (W - 2 * x0 - lab_w - gap * (len(slots) - 1)) / sum(slots)
    top, th = 140, 66
    rows = [("原厂整箭", "部件 4 件同档", top + th + 14), ("星球套装", "外观层 · 定稿", top + th + 14 + 656)]
    rh = 640
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>']
    body.append(text(32, 64, "A-G6 · 火箭品级总览", 42, "#FFFFFF", 900))
    body.append(pill(452, 30, 110, 44, "#FFFFFF", None, 0, 1) + text(507, 61, "汇总", 24, "#17133C", 900, "middle"))
    body.append(text(582, 60, "原厂整箭（第 1–5 档）+ 星球套装定稿，按品级排列 · 全部同一比例", 22, "#FFFFFF", 800))
    body.append(text(W - 32, 60, "M2 原画 · 品级色取自 A-G3 v2 · 第 1–3 档照游戏现有模型（BuildLib）", 17, C["sub"], 600, "end"))
    body.append(text(32, 108, "第 1–3 档整箭高 10 / 13.4 / 14.8 格，第 4 档起和套装统一 14.8 格（鼻锥 3.4 + 燃料舱 8 + 发动机 3.4）；套装从精英起，每档对应一颗星球", 17, "#DCD8FF", 700))
    body.append(text(W - 32, 108, "尾焰都按点火状态画；套装是 4 件装齐后的专属尾焰", 16, "#8C86BE", 700, "end"))
    defs = {"t": T_DEFS, "d4": F4.A.defs(), "g1": G1.defs(), "g4": G1.defs() + G4.defs_g4(), "g5": G1.defs() + G5.defs_g5()}
    used = set()
    tier_defs = []
    for lbl, sub, ry in rows:
        body.append(f'<rect x="{x0}" y="{ry}" width="{lab_w-10}" height="{rh}" rx="16" fill="#17133C" stroke="#4E4596" stroke-width="2"/>')
        body.append(text(x0 + (lab_w - 10) / 2, ry + 52, lbl, 24, "#FFFFFF", 900, "middle"))
        body.append(text(x0 + (lab_w - 10) / 2, ry + 80, sub, 14, C["sub"], 700, "middle"))
        gy = ry + 385
        body.append(K.human(x0 + (lab_w - 10) / 2, gy, S))
    x = x0 + lab_w
    for (lvl, en, cn, cols, tc, inner), n in zip(TIERS, slots):
        w = sw * n + gap * (n - 1)
        gid = f"tierG{lvl}"
        stops = "".join(f'<stop offset="{i/(len(cols)-1):.2f}" stop-color="{c}"/>' for i, c in enumerate(cols))
        tier_defs.append(f'<linearGradient id="{gid}" x1="0" y1="0" x2="1" y2="1">{stops}</linearGradient>')
        body.append(f'<rect x="{x:.1f}" y="{top}" width="{w:.1f}" height="{th}" rx="14" fill="url(#{gid})" stroke="#0A0820" stroke-width="4"/>')
        if inner:
            body.append(f'<rect x="{x+6:.1f}" y="{top+6}" width="{w-12:.1f}" height="{th-12}" rx="9" fill="none" stroke="url(#k_{inner})" stroke-width="3.5"/>')
        num = str(lvl) if lvl else "—"
        body.append(text(x + 22, top + 43, num, 26, "#FFFFFF", 900, "start", 'stroke="#0A0820" stroke-width="5" paint-order="stroke"'))
        body.append(text(x + w / 2 + 8, top + 43, f"{cn} {en}", 24, "#FFFFFF", 900, "middle", 'stroke="#0A0820" stroke-width="5" paint-order="stroke"'))
        for key, _, ry in rows:
            body.append(f'<rect x="{x:.1f}" y="{ry}" width="{w:.1f}" height="{rh}" rx="16" fill="#100D2E" stroke="{tc}" stroke-opacity="0.35" stroke-width="2"/>')
            gy = ry + 385
            body.append(f'<line x1="{x+16:.1f}" y1="{gy+2}" x2="{x+w-16:.1f}" y2="{gy+2}" stroke="#2A2560" stroke-width="2"/>')
            if key == "原厂整箭":
                items = [(("t" if lvl <= 3 else "d4"), rocket_t(lvl) if lvl <= 3 else (lambda cx, gy_, s, L_=lvl: F4.rocket_final(cx, gy_, s, L_)),
                          ORIG[lvl][0], ORIG[lvl][1], ORIG[lvl][2], "")] if 1 <= lvl <= 5 else []
                empty = "部件只到传说，无原厂整箭"
            else:
                items = sets.get(lvl, [])
                empty = "无套装 · 套装从精英起"
            if not items:
                body.append(text(x + w / 2, ry + rh / 2, empty, 17, "#5E5896", 800, "middle"))
                continue
            for i, (fam, fn, name, parts, l3, l4) in enumerate(items):
                cx = x + sw * (i + 0.5) + gap * i
                used.add(fam)
                body.append(f'<circle cx="{cx:.1f}" cy="{gy-7.4*S:.1f}" r="{4.2*S:.1f}" fill="{tc}" opacity="0.07" filter="url(#k_blur30)"/>')
                body.append(scoped(fam, fn(cx, gy, S)))
                body.append(text(cx, ry + 552, name, 23, tc, 900, "middle"))
                body.append(text(cx, ry + 578, parts, 14, "#DCD8FF", 700, "middle"))
                body.append(text(cx, ry + 601, l3, 14, C["sub"], 700, "middle"))
                if l4:
                    body.append(text(cx, ry + 623, l4, 14, "#7CF29A", 700, "middle"))
        x += w + gap
    all_defs = glow_filters() + K.defs_common() + "".join(tier_defs)
    all_defs = scoped("k", all_defs).replace('id="k_tierG', 'id="tierG')
    all_defs += "".join(scoped(f, defs[f]) for f in sorted(used))
    body.append(text(32, H - 22, "注：第 1–3 档无单独原画，按游戏里现有模型（studio/shared/BuildLib.lua）补画正立面；"
                     "限定不排级，图鉴里单独一行；星耀 / 宇宙（第 7–8 级）留给关卡 2，本图不列", 15, "#8C86BE", 700))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{all_defs}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    out = G1.OUT_DIR / "A-G6_火箭品级总览.png"
    svg = build()
    (pathlib.Path(__file__).parent / "A-G6_火箭品级总览.html").write_text(svg, encoding="utf-8")
    render(svg, W, H, str(out))
    print(out)
