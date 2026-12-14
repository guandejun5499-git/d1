"""套装原画通用画板（12-09 第二期起用）：卡片、整箭面板、多行版式 + 常用造型工具。
画法和 a_g1_sets.py 一致（局部单位 y 向上，L(cx, by, s) 映射到 SVG），第一期的部件不改。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import a_g1_sets as G
from a_g1_sets import *  # noqa: F401,F403

OUT_DIR = G.OUT_DIR
LEGEND, MYTHIC, LIMITED = "#FF9A2E", "#FF4D6A", "#5CFFC0"  # 12-10 A-G3 v2：神话纯红、限定青绿
SPEC_COL = {"造型": "#FFFFFF", "材质": "#FF9A5A", "纹理": "#7FE3FF", "特效": "#7CF29A"}


# ---------------------------------------------------------------- 造型工具
def _norms(seq):
    out = []
    for i in range(len(seq)):
        a = seq[max(i - 1, 0)]
        b = seq[min(i + 1, len(seq) - 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        l = math.hypot(dx, dy) or 1
        out.append((-dy / l, dx / l))
    return out


def offset(seq, d):
    return [(x + nx * d, y + ny * d) for (x, y), (nx, ny) in zip(seq, _norms(seq))]


def ribbon(seq, widths):
    """沿中心线按半宽生成闭合轮廓（局部单位）。"""
    ns = _norms(seq)
    left = [(x + nx * w, y + ny * w) for (x, y), (nx, ny), w in zip(seq, ns, widths)]
    right = [(x - nx * w, y - ny * w) for (x, y), (nx, ny), w in zip(seq, ns, widths)]
    return left + right[::-1]


def curve(sc, closed=True, t=0.5):
    """屏幕坐标点 → Catmull-Rom 平滑路径。"""
    n = len(sc)
    if n < 3:
        return "M" + pts(sc)
    d = f"M{sc[0][0]:.1f},{sc[0][1]:.1f}"
    rng = range(n) if closed else range(n - 1)
    for i in rng:
        p0 = sc[(i - 1) % n] if closed or i > 0 else sc[0]
        p1, p2 = sc[i], sc[(i + 1) % n]
        p3 = sc[(i + 2) % n] if closed or i + 2 < n else sc[-1]
        c1 = (p1[0] + (p2[0] - p0[0]) * t / 3, p1[1] + (p2[1] - p0[1]) * t / 3)
        c2 = (p2[0] - (p3[0] - p1[0]) * t / 3, p2[1] - (p3[1] - p1[1]) * t / 3)
        d += f" C{c1[0]:.1f},{c1[1]:.1f} {c2[0]:.1f},{c2[1]:.1f} {p2[0]:.1f},{p2[1]:.1f}"
    return d + (" Z" if closed else "")


def shape(p, seq, fill, stroke=None, sw=2.2, smooth=True, extra=""):
    sc = [p(*q) for q in seq]
    d = curve(sc) if smooth else "M" + pts(sc) + " Z"
    st = f'stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round"' if stroke else ""
    return f'<path d="{d}" fill="{fill}" {st} {extra}/>'


def clipped(p, seq, fill, inner, stroke=None, sw=2.2, smooth=True):
    """填充 + 在轮廓内画 inner（字符串）+ 描边。"""
    sc = [p(*q) for q in seq]
    d = curve(sc) if smooth else "M" + pts(sc) + " Z"
    cid = nid("cl")
    o = f'<clipPath id="{cid}"><path d="{d}"/></clipPath><path d="{d}" fill="{fill}"/><g clip-path="url(#{cid})">{inner}</g>'
    if stroke:
        o += f'<path d="{d}" fill="none" stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round"/>'
    return o


def line(p, seq, col, w, op=1.0, smooth=True, extra=""):
    sc = [p(*q) for q in seq]
    d = curve(sc, closed=False) if smooth and len(sc) > 2 else "M" + pts(sc)
    return f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w:.1f}" stroke-linecap="round" stroke-linejoin="round" opacity="{op}" {extra}/>'


def neon(p, seq, col, w, core="#FFFFFF", smooth=True):
    return (line(p, seq, col, w * 2.6, 0.35, smooth, 'filter="url(#blur3)"') + line(p, seq, col, w, 1, smooth)
            + line(p, seq, core, w * 0.35, 0.85, smooth))


def ring_half(c, rx, ry, col, w, half, tilt=0, op=1.0, glow=False):
    """椭圆环的后半（上半弧）或前半（下半弧），可倾斜。"""
    a0, a1 = (math.pi, 2 * math.pi) if half == "back" else (0, math.pi)
    seq = [(c[0] + rx * math.cos(t), c[1] + ry * math.sin(t)) for t in [a0 + (a1 - a0) * i / 40 for i in range(41)]]
    f = 'filter="url(#glowS)"' if glow else ""
    return (f'<path d="M{pts(seq)}" fill="none" stroke="{col}" stroke-width="{w:.1f}" opacity="{op}" stroke-linecap="butt" {f} '
            f'transform="rotate({tilt} {c[0]:.1f} {c[1]:.1f})"/>')


def ring_set(c, rx, ry, layers, half, tilt=0):
    """多道同心环（layers：[(缩放, 颜色, 线宽, 不透明度)]）。"""
    return "".join(ring_half(c, rx * k, ry * k, col, w, half, tilt, op) for k, col, w, op in layers)


def sphere(c, r, grad, stroke=None, sw=2):
    st = f'stroke="{stroke}" stroke-width="{sw}"' if stroke else ""
    return (f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r:.1f}" fill="{grad}" {st}/>'
            f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r:.1f}" fill="url(#roundShade)"/>')


def crystal(p, x, y, w, h, ang=0, fills=("#E8FCFF", "#8FE6F5", "#3FB2CF"), edge="#0E4A63", sw=2):
    """六棱冰晶侧视：柱身 + 尖头，左中右三个面。"""
    pts_ = [(-w / 2, 0), (-w / 2, h * 0.72), (0, h), (w / 2, h * 0.72), (w / 2, 0)]
    mid = [(-w * 0.12, 0), (-w * 0.12, h * 0.75), (0, h), (w * 0.18, h * 0.75), (w * 0.18, 0)]
    R = lambda seq: [p(*q) for q in rot([(x + a, y + b) for a, b in seq], ang, x, y)]
    o = poly(R([pts_[0], pts_[1], pts_[2], mid[1], mid[0]]), fills[0])
    o += poly(R([mid[0], mid[1], pts_[2], mid[3], mid[4]]), fills[1])
    o += poly(R([mid[4], mid[3], pts_[2], pts_[3], pts_[4]]), fills[2])
    o += f'<path d="M{pts(R(pts_))} Z" fill="none" stroke="{edge}" stroke-width="{sw}" stroke-linejoin="round"/>'
    return o


def flame(p, s, w, ln, grad, core, y0=0.3, cx=0.0, core_w=0.45, glow_col=None):
    seq = [p(cx - w, y0), p(cx - w * 1.15, y0 - ln * 0.28), p(cx - w * 0.55, y0 - ln * 0.75), p(cx, y0 - ln),
           p(cx + w * 0.55, y0 - ln * 0.75), p(cx + w * 1.15, y0 - ln * 0.28), p(cx + w, y0)]
    d = (f"M{seq[0][0]:.1f},{seq[0][1]:.1f} C{seq[1][0]:.1f},{seq[1][1]:.1f} {seq[2][0]:.1f},{seq[2][1]:.1f} {seq[3][0]:.1f},{seq[3][1]:.1f} "
         f"C{seq[4][0]:.1f},{seq[4][1]:.1f} {seq[5][0]:.1f},{seq[5][1]:.1f} {seq[6][0]:.1f},{seq[6][1]:.1f} Z")
    o = ""
    if glow_col:
        o += f'<path d="{d}" fill="{glow_col}" opacity="0.45" filter="url(#blur8)"/>'
    o += f'<path d="{d}" fill="url(#{grad})"/>'
    c = p(cx, y0 - ln * 0.36)
    o += f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{w*core_w*s:.1f}" ry="{ln*0.36*s:.1f}" fill="{core}" opacity="0.9"/>'
    return o


def sparkles(p, s, cx, cy, rx, ry, n, seed, cols=("#FFFFFF",), size=(0.08, 0.2)):
    rng = random.Random(seed)
    o = []
    for _ in range(n):
        q = p(cx + rng.uniform(-rx, rx), cy + rng.uniform(-ry, ry))
        o.append(star4(q[0], q[1], rng.uniform(*size) * s, rng.choice(cols), rng.uniform(0.6, 1)))
    return "".join(o)


def dots(p, s, cx, cy, rx, ry, n, seed, cols, r=(1.2, 3.0)):
    rng = random.Random(seed)
    o = []
    for _ in range(n):
        q = p(cx + rng.uniform(-rx, rx), cy + rng.uniform(-ry, ry))
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{rng.uniform(*r):.1f}" fill="{rng.choice(cols)}" opacity="{rng.uniform(0.55,1):.2f}"/>')
    return "".join(o)


def halo(p, s, x, y, r, col, op=0.2):
    q = p(x, y)
    return f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{r*s:.1f}" fill="{col}" opacity="{op}" filter="url(#blur30)"/>'


def iface(p, y, fill, edge):
    """接口环（上下 4.4 宽，锁定）。"""
    return rect(p, -2.2, y, 2.2, y + 0.35, fill, f'stroke="{edge}" stroke-width="1.2"')


def ghost(p, bg="#2A1E3A", edge="#8A7A9C", tc="#A89AB8"):
    q = p(0, 3.7)
    return rect(p, -2, 0, 2, 4.2, bg, f'stroke="{edge}" stroke-width="2" stroke-dasharray="7 6"') + text(q[0], q[1], "燃料舱", 14, tc, 700, "middle")


# ---------------------------------------------------------------- 版式
def card(x, y, w, h, st, slot, name, fn, sc, off, spec, tag=None):
    col = st["col"]
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="{col}" stroke-opacity="0.85" stroke-width="2.5"/>']
    if st.get("inner"):
        o.append(f'<rect x="{x+5}" y="{y+5}" width="{w-10}" height="{h-10}" rx="16" fill="none" stroke="url(#{st["inner"]})" stroke-width="2" opacity="0.75"/>')
    o.append(pill(x + 18, y + 16, 168, 30, col, None, 0, 1))
    o.append(text(x + 102, y + 37, st["lab"], 15, "#3A2400" if st["lab_dark"] else "#FFFFFF", 900, "middle"))
    if tag:
        o.append(pill(x + 194, y + 16, 64, 30, "#FFFFFF", None, 0, 0.14) + text(x + 226, y + 37, tag, 15, "#FFFFFF", 900, "middle"))
    o.append(text(x + w - 18, y + 38, slot, 17, C["sub"], 800, "end"))
    o.append(text(x + 18, y + 84, name, 30, "#FFFFFF", 900))
    pw = 15 * len(st["price"]) * 0.62 + (60 if st.get("cur") == "scale" else 0)
    if st.get("cur") == "scale":
        ix, iy = x + w - 18 - 13.5 * len(st["price"]) - 18, y + 75
        o.append(f'<path d="M{ix},{iy-12} C{ix+11},{iy-10} {ix+11},{iy+2} {ix},{iy+12} C{ix-11},{iy+2} {ix-11},{iy-10} {ix},{iy-12} Z" fill="#FF8AD8" stroke="#FFFFFF" stroke-width="2"/>')
        o.append(text(x + w - 18, y + 84, st["price"], 24, "#FF9AE0", 900, "end"))
    else:
        o.append(f'<circle cx="{x+w-18-14.2*len(st["price"])-16:.1f}" cy="{y+75}" r="10" fill="#FFC53D" stroke="#A26A00" stroke-width="2"/>')
        o.append(text(x + w - 18, y + 84, st["price"], 24, "#FFD84A", 900, "end"))
    o.append(text(x + 18, y + 112, st.get("sub", "外观层 · 不改性能 · 可套在任意档位的") + slot, 15, C["sub"], 700))
    ay0, ay1 = y + 126, y + 446
    cid = nid("cardclip")
    o.append(f'<clipPath id="{cid}"><rect x="{x+10}" y="{ay0}" width="{w-20}" height="{ay1-ay0}" rx="14"/></clipPath>')
    o.append(f'<g clip-path="url(#{cid})"><rect x="{x+10}" y="{ay0}" width="{w-20}" height="{ay1-ay0}" rx="14" fill="{st["bg"]}"/>')
    o.append(f'<circle cx="{x+w/2:.1f}" cy="{(ay0+ay1)/2:.1f}" r="150" fill="{st.get("glow", col)}" opacity="0.12" filter="url(#blur30)"/>')
    by = (ay0 + 3.55 * sc + 18) if off < 0 else (ay1 - off)
    o.append(fn(x + w / 2, by, sc))
    o.append("</g>")
    ty = y + 476
    for key, lines in spec:
        kc = SPEC_COL[key]
        o.append(pill(x + 16, ty - 17, 50, 24, kc, None, 0, 0.16))
        o.append(text(x + 41, ty, key, 14, kc, 900, "middle"))
        for i, l in enumerate(lines):
            o.append(text(x + 76, ty + i * 21, l, 15, "#DCD8FF", 600))
        ty += 21 * len(lines) + 9
    return "".join(o)


def human(cx0, cy0, k):
    return (f'<rect x="{cx0-0.45*k:.1f}" y="{cy0-2.1*k:.1f}" width="{0.42*k:.1f}" height="{2.1*k:.1f}" fill="#2E3247"/>'
            f'<rect x="{cx0+0.03*k:.1f}" y="{cy0-2.1*k:.1f}" width="{0.42*k:.1f}" height="{2.1*k:.1f}" fill="#2E3247"/>'
            f'<rect x="{cx0-0.5*k:.1f}" y="{cy0-4.0*k:.1f}" width="{1.0*k:.1f}" height="{1.9*k:.1f}" fill="#3E63E0"/>'
            f'<rect x="{cx0-0.35*k:.1f}" y="{cy0-5.0*k:.1f}" width="{0.7*k:.1f}" height="{0.95*k:.1f}" rx="3" fill="#F1C99B"/>'
            + text(cx0, cy0 + 20, "R15 5 格", 13, C["sub"], 700, "middle"))


def blocks(x, ty, items, col_x=130):
    o = []
    for col, head, lines in items:
        o.append(f'<rect x="{x+22}" y="{ty-17}" width="6" height="{22 + 24*(len(lines)-1)}" rx="3" fill="{col}"/>')
        o.append(text(x + 38, ty, head, 17, col, 800))
        for i, l in enumerate(lines):
            o.append(text(x + col_x, ty + i * 24, l, 15, "#DCD8FF", 600))
        ty += 24 * len(lines) + 14
    return "".join(o), ty


def side_panel(x, y, w, h, rockets, sets, rules, tex, s=17, rh=530, title="整箭 · 真实比例"):
    """rockets：[(画整箭的函数 f(cx, gy, s), 套装 dict)]。"""
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    o.append(text(x + 22, y + 42, title, 26, "#FFFFFF", 800))
    o.append(text(x + 22, y + 70, "4 件装齐：套装效果 + 专属尾焰 + 组装时专属演出", 16, C["sub"], 600))
    o.append(f'<rect x="{x+12}" y="{y+86}" width="{w-24}" height="{rh}" rx="14" fill="#100D2E"/>')
    gy = y + 86 + rh - 7.0 * s - 62
    n = len(rockets)
    span = w - 110
    for i, (fn, st) in enumerate(rockets):
        cx = x + 20 + span * (i + 0.5) / n
        o.append(fn(cx, gy, s))
        o.append(text(cx, y + 86 + rh - 44, st["short"], 21, st["col"], 900, "middle"))
        o.append(text(cx, y + 86 + rh - 20, st["effect"], 13, C["sub"], 700, "middle"))
    o.append(human(x + w - 46, gy, s))
    ry = y + 86 + rh + 46
    o.append(text(x + 22, ry, "专属尾焰（4 件装齐才换）", 22, "#FFFFFF", 800))
    ty = ry + 22
    for st in sets:
        name, codes, cols = st["flame"]
        o.append(text(x + 22, ty + 30, name, 18, st["col"], 900))
        sx = x + 130
        for c in cols:
            o.append(f'<rect x="{sx}" y="{ty+12}" width="28" height="28" rx="7" fill="{c}" stroke="#FFFFFF" stroke-opacity="0.25"/>')
            sx += 34
        o.append(text(sx + 8, ty + 32, codes, 14, "#8C86BE", 700))
        ty += 44
    ty += 34
    o.append(text(x + 22, ty, "套装件制作规则", 22, "#FFFFFF", 800))
    b, ty = blocks(x, ty + 36, rules)
    o.append(b)
    ty += 16
    o.append(text(x + 22, ty, "贴图与材质表", 22, "#FFFFFF", 800))
    b, ty = blocks(x, ty + 34, tex, 150)
    o.append(b)
    return "".join(o)


RULES = [(ELITE, "尺寸", ["只锁接口：上下接口环 4.4，各部位堆叠高度不变", "轮廓自由：宽 ≤ 6，翼展 ≤ 9.5"]),
         ("#FF8A4A", "外观层", ["整件替换部件外观；性能仍看底下那件部件的档位", "空着外观格 = 部件原样"]),
         ("#9FF3FF", "认星球", None),
         ("#7CF29A", "预算", ["每件发光件 ≤ 6、粒子发射器 ≤ 2；岩块 / 冰块用 MeshPart", "环、条带、漩涡用贴图，转动走 UV / SpinFX"])]


def header(title, subtitle, sets, note, W, badge="草稿"):
    o = [text(32, 64, title, 42, "#FFFFFF", 900)]
    tw = 42 * 0.98 * len(title.replace(" ", "")) * 0.95
    px = 32 + tw + 24
    o.append(pill(px, 30, 110, 44, "#FFFFFF", None, 0, 1) + text(px + 55, 61, badge, 24, "#17133C", 900, "middle"))
    o.append(text(px + 128, 60, subtitle, 22, "#FFFFFF", 800))
    o.append(text(W - 690, 60, "M2 原画 · 对应 D1_星球套装方案 v0.3 · 价格取自 1.2 / 2.5 节", 17, C["sub"], 600, "end"))
    x = 32
    for st in sets:
        o.append(pill(x, 88, 214, 34, st["col"], None, 0, 1))
        o.append(text(x + 107, 111, st["pill"], 17, "#3A2400" if st["lab_dark"] else "#FFFFFF", 900, "middle"))
        o.append(text(x + 226, 111, st["theme"], 16, "#DCD8FF", 700))
        x += 226 + 16 * 0.98 * len(st["theme"]) + 30
    o.append(text(W - 690, 111, note, 16, "#8C86BE", 700, "end"))
    return "".join(o)


def sheet(W, H, head, parts, side, defs_extra):
    """parts：[(st, slot, name, fn, sc, off, spec, tag)]，每行 4 张。"""
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>', head]
    cw, ch, gap = (W - 688 - 28 - 3 * 16) / 4, 660, 16
    for i, pt in enumerate(parts):
        r, c = i // 4, i % 4
        body.append(card(28 + c * (cw + gap), 140 + r * (ch + gap), cw, ch, *pt))
    body.append(side)
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{G.defs()}{defs_extra}</defs>{"".join(body)}</svg>'


def defs_common():
    return """
<linearGradient id="mythicH" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.5" stop-color="#FF3B5C"/><stop offset="1" stop-color="#FFC2CC"/></linearGradient>
<linearGradient id="limitedH" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#5CFFC0"/><stop offset="0.5" stop-color="#9F8CFF"/><stop offset="1" stop-color="#FF8AD8"/></linearGradient>
"""
