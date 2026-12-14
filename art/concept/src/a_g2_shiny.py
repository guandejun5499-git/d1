"""A-G2 两重闪光变体：原版 / 闪光 SHINY / 超级闪光 SUPER SHINY 三张对比（拿火星 · 赤沙整套演示）。
方案：docs/D1_星球套装方案.md v0.3 第 2 节。变体不是品级：任何品级都能有闪光版；原版不标字。
做法示意：闪光 = 原件转灰度后按亮度映射成金色金属 + 闪烁星点；超级闪光 = 灰度底 + 彩虹流动色层 + 背后光环。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import a_g1_sets as G
from a_d4_parts import L, star4, nid
from common import *

W, H = 2400, 1500
GOLD_RAMP = ("#5A3200", "#B8760F", "#FFC531", "#FFE98A", "#FFFBE6")


def sparkles(cx, cy, rx, ry, n, seed, cols=("#FFFFFF", "#FFF1B0", "#FFD84A")):
    rng = random.Random(seed)
    o = []
    for i in range(n):
        x, y = cx + rng.uniform(-rx, rx), cy + rng.uniform(-ry, ry)
        r = rng.choice([8, 11, 14, 18, 24])
        o.append(star4(x, y, r, cols[i % len(cols)], rng.uniform(0.6, 1.0)))
        o.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r*0.9:.1f}" fill="#FFFFFF" opacity="0.18" filter="url(#blur8)"/>')
    return "".join(o)


def rocket_body(cx, gy, s):
    return G.rocket(cx, gy, s, "mars", flame=False)


def flame(cx, gy, s):
    return G.mars_flame(L(cx, gy, s), s)


def variant(kind, cx, gy, s):
    o = []
    if kind == "normal":
        o.append(flame(cx, gy, s) + rocket_body(cx, gy, s))
    elif kind == "shiny":
        o.append(f'<circle cx="{cx}" cy="{gy-8*s:.1f}" r="{7*s:.1f}" fill="#FFC531" opacity="0.16" filter="url(#blur30)"/>')
        o.append(flame(cx, gy, s))
        o.append(f'<g filter="url(#goldify)">{rocket_body(cx, gy, s)}</g>')
        mid = nid("shmask")  # 金属掠光：斜向白条，只留在火箭形状里
        o.append(f'<mask id="{mid}" maskUnits="userSpaceOnUse" x="0" y="0" width="{W}" height="{H}"><g filter="url(#toWhite)">{rocket_body(cx, gy, s)}</g></mask>')
        o.append(f'<g mask="url(#{mid})"><rect x="{cx-6*s:.1f}" y="{gy-16*s:.1f}" width="{12*s:.1f}" height="{14*s:.1f}" fill="url(#glint)" '
                 f'transform="rotate(-24 {cx} {gy-8*s:.1f})"/></g>')
        o.append(sparkles(cx, gy - 8 * s, 5.2 * s, 7.5 * s, 18, 5))
    else:
        o.append(f'<circle cx="{cx}" cy="{gy-8.5*s:.1f}" r="{7.6*s:.1f}" fill="none" stroke="url(#rainbowH)" stroke-width="{0.5*s:.1f}" opacity="0.55" filter="url(#blur8)"/>')
        o.append(f'<circle cx="{cx}" cy="{gy-8.5*s:.1f}" r="{7.6*s:.1f}" fill="none" stroke="url(#rainbowH)" stroke-width="{0.14*s:.1f}" opacity="0.95"/>')
        o.append(f'<circle cx="{cx}" cy="{gy-8.5*s:.1f}" r="{6.6*s:.1f}" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-dasharray="4 14" opacity="0.7"/>')
        o.append(f'<circle cx="{cx}" cy="{gy-8*s:.1f}" r="{6.5*s:.1f}" fill="#A46BFF" opacity="0.16" filter="url(#blur30)"/>')
        o.append(flame(cx, gy, s))
        o.append(f'<g filter="url(#silver)">{rocket_body(cx, gy, s)}</g>')
        mid = nid("ssmask")
        o.append(f'<mask id="{mid}" maskUnits="userSpaceOnUse" x="0" y="0" width="{W}" height="{H}"><g filter="url(#toWhite)">{rocket_body(cx, gy, s)}</g></mask>')
        r = (f'<rect x="{cx-8*s:.1f}" y="{gy-20*s:.1f}" width="{16*s:.1f}" height="{24*s:.1f}" fill="url(#rainbowFlow)"/>')
        # 混合模式挂在外层组上（组内是隔离的），这样彩虹只换颜色、保留明暗细节
        o.append(f'<g mask="url(#{mid})" style="mix-blend-mode:color" opacity="0.92">{r}</g>')
        o.append(f'<g mask="url(#{mid})" style="mix-blend-mode:overlay" opacity="0.45">{r}</g>')
        o.append(sparkles(cx, gy - 8 * s, 5.6 * s, 7.8 * s, 22, 9, ("#FFFFFF", "#9FF3FF", "#FF9AD6", "#FFE45C")))
    return "".join(o)


# 每栏五行规格：外观 / 材质 / 纹理 / 特效 / 揭晓（做法对所有部件、套装件通用）
VARIANTS = [
    ("normal", "原版", None, "#8C86BE", [
        ("外观", ["原样，卡片和揭晓都不标字"]),
        ("材质", ["保持原件材质（各套装自己的 Material）"]),
        ("纹理", ["原贴图"]),
        ("特效", ["只有原件自带的特效"]),
        ("揭晓", ["按品级的常规揭晓（F4）"])],
     [("掉落", "—"), ("合成", "—"), ("装上加成", "—"), ("卖价", "× 1")]),
    ("shiny", "闪光", "SHINY", "#FFD84A", [
        ("外观", ["整件金色金属 + 掠光；尾焰不变"]),
        ("材质", ["非发光件改 Metal，Color 金 FFC531", "Reflectance 0.25；Neon 件改金白 FFF1B0"]),
        ("纹理", ["原贴图保留，Color3 乘金色调（不另做贴图）"]),
        ("特效", ["星点 fx_sparkle Particle ×1（现有）", "掠光 Beam 斜扫，3 s 一次"]),
        ("揭晓", ["台上多一道金光柱 + 金色星芒"])],
     [("掉落", "每件 2%"), ("合成", "5 件相同原版 → 1"), ("装上加成", "金币 +2%"), ("卖价", "× 3")]),
    ("super", "超级闪光", "SUPER SHINY", "#FF9AD6", [
        ("外观", ["彩虹流动材质 + 背后光环 + 彩色星点"]),
        ("材质", ["非发光件改 SmoothPlastic 银白 E8ECFF", "光环 Neon 细环（透明 0.3）慢转"]),
        ("纹理", ["fx_rainbow 彩虹贴图（现有）", "Texture 叠在原贴图上，UV 斜向滚动 4 s 一圈"]),
        ("特效", ["彩色星点 Particle ×1 · 光环 SpinFX"]),
        ("揭晓", ["全屏闪光 + 专属音效 + 全服公告"])],
     [("掉落", "每件 0.2%"), ("合成", "5 件相同闪光 → 1"), ("装上加成", "金币 +5%"), ("卖价", "× 10")]),
]

SPEC_COL = {"外观": "#FFFFFF", "材质": "#FF9A5A", "纹理": "#7FE3FF", "特效": "#7CF29A", "揭晓": "#FFD84A"}


def tag(x, y, label, kind):
    if kind == "shiny":
        return (pill(x, y, 112, 30, "url(#goldTag)", "#FFF4C2", 2) + text(x + 56, y + 21, label, 15, "#5A3200", 900, "middle"))
    return (pill(x, y, 172, 30, "url(#rainbowH)", "#FFFFFF", 2) + text(x + 86, y + 21, label, 15, "#2A1406", 900, "middle"))


def column(x, y, w, h, kind, name, label, col, notes, stats):
    out = []
    glow = ""
    if kind == "shiny":
        out.append(f'<rect x="{x-6}" y="{y-6}" width="{w+12}" height="{h+12}" rx="26" fill="none" stroke="#FFD84A" stroke-width="10" opacity="0.35" filter="url(#blur8)"/>')
    elif kind == "super":
        out.append(f'<rect x="{x-6}" y="{y-6}" width="{w+12}" height="{h+12}" rx="26" fill="none" stroke="url(#rainbowH)" stroke-width="12" opacity="0.55" filter="url(#blur8)"/>')
    border = {"normal": G.ELITE, "shiny": "#FFE98A", "super": "url(#rainbowH)"}[kind]
    out.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="22" fill="#17133C" stroke="{border}" stroke-width="{3 if kind=="normal" else 4}"/>')
    out.append(pill(x + 20, y + 18, 158, 30, G.ELITE, None, 0, 1))
    out.append(text(x + 99, y + 39, "ELITE · 精英", 15, "#3A2400", 900, "middle"))
    if label:
        out.append(tag(x + 190, y + 18, label, kind))
    out.append(text(x + w - 20, y + 42, "火星 · 赤沙", 18, C["sub"], 800, "end"))
    out.append(text(x + 20, y + 96, name, 38, col if kind != "normal" else "#FFFFFF", 900))
    ay0, ay1 = y + 120, y + 860
    cid = nid("colclip")
    bg = {"normal": "#22142A", "shiny": "#2A1E12", "super": "#1E1644"}[kind]
    out.append(f'<clipPath id="{cid}"><rect x="{x+12}" y="{ay0}" width="{w-24}" height="{ay1-ay0}" rx="16"/></clipPath>')
    out.append(f'<g clip-path="url(#{cid})"><rect x="{x+12}" y="{ay0}" width="{w-24}" height="{ay1-ay0}" rx="16" fill="{bg}"/>')
    out.append(stars_in(x + 12, ay0, w - 24, ay1 - ay0, 40, {"normal": 3, "shiny": 5, "super": 7}[kind]))
    out.append(variant(kind, x + w / 2, ay0 + 560, 31))
    out.append("</g>")
    ty = ay1 + 42
    for key, lines in notes:
        kc = SPEC_COL[key]
        out.append(pill(x + 20, ty - 19, 56, 27, kc, None, 0, 0.16))
        out.append(text(x + 48, ty, key, 16, kc, 900, "middle"))
        for i, l in enumerate(lines):
            out.append(text(x + 90, ty + i * 24, l, 17, "#DCD8FF", 600))
        ty += 24 * len(lines) + 12
    sy = y + h - 132
    out.append(f'<rect x="{x+12}" y="{sy}" width="{w-24}" height="118" rx="14" fill="#100D2E"/>')
    cw = (w - 24) / 4
    for i, (k, v) in enumerate(stats):
        cx = x + 12 + cw * i + cw / 2
        out.append(text(cx, sy + 44, k, 15, C["sub"], 700, "middle"))
        out.append(text(cx, sy + 84, v, 20 if len(v) < 8 else 16, "#FFFFFF" if v != "—" else "#6E66B8", 900, "middle"))
    return "".join(out)


def stars_in(x, y, w, h, n, seed):
    rng = random.Random(seed)
    return "".join(f'<circle cx="{x+rng.uniform(0,w):.1f}" cy="{y+rng.uniform(0,h):.1f}" r="{rng.choice([0.8,1.2,1.6,2.2])}" '
                   f'fill="#FFFFFF" opacity="{rng.uniform(0.25,0.8):.2f}"/>' for _ in range(n))


def defs():
    table = lambda i: " ".join(f"{int(c[1+2*i:3+2*i],16)/255:.3f}" for c in GOLD_RAMP)
    return G.defs() + f"""
<filter id="goldify" color-interpolation-filters="sRGB">
  <feColorMatrix type="matrix" values="0.30 0.59 0.11 0 0  0.30 0.59 0.11 0 0  0.30 0.59 0.11 0 0  0 0 0 1 0"/>
  <feComponentTransfer><feFuncR type="table" tableValues="{table(0)}"/><feFuncG type="table" tableValues="{table(1)}"/><feFuncB type="table" tableValues="{table(2)}"/></feComponentTransfer>
</filter>
<filter id="silver" color-interpolation-filters="sRGB">
  <feColorMatrix type="matrix" values="0.30 0.59 0.11 0 0  0.30 0.59 0.11 0 0  0.30 0.59 0.11 0 0  0 0 0 1 0"/>
  <feComponentTransfer><feFuncR type="linear" slope="0.8" intercept="0.25"/><feFuncG type="linear" slope="0.8" intercept="0.25"/><feFuncB type="linear" slope="0.8" intercept="0.28"/></feComponentTransfer>
</filter>
<filter id="toWhite"><feColorMatrix type="matrix" values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  0 0 0 1 0"/></filter>
<linearGradient id="glint" x1="0" y1="0" x2="1" y2="0"><stop offset="0.38" stop-color="#FFFFFF" stop-opacity="0"/><stop offset="0.46" stop-color="#FFFFFF" stop-opacity="0.75"/>
  <stop offset="0.5" stop-color="#FFFFFF" stop-opacity="0.15"/><stop offset="0.56" stop-color="#FFFFFF" stop-opacity="0.6"/><stop offset="0.62" stop-color="#FFFFFF" stop-opacity="0"/></linearGradient>
<linearGradient id="rainbowFlow" x1="0" y1="0" x2="1" y2="1" spreadMethod="repeat" gradientTransform="scale(0.5)">
""" + "".join(f'<stop offset="{i/(len(RAINBOW)):.3f}" stop-color="{c}"/>' for i, c in enumerate(RAINBOW + [RAINBOW[0]])) + """
</linearGradient>
<linearGradient id="goldTag" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFF4C2"/><stop offset="0.5" stop-color="#FFD050"/><stop offset="1" stop-color="#E0A020"/></linearGradient>
"""


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>']
    body.append(text(32, 64, "A-G2 · 两重闪光变体", 42, "#FFFFFF", 900))
    body.append(pill(460, 30, 110, 44, "#FFFFFF", None, 0, 1))
    body.append(text(515, 61, "草稿", 24, "#17133C", 900, "middle"))
    body.append(text(588, 60, "原版 / 闪光 / 超级闪光（用火星 · 赤沙整套演示）", 22, "#FFFFFF", 800))
    body.append(text(W - 32, 60, "M2 原画 · 对应 D1_星球套装方案 v0.3 第 2 节", 17, C["sub"], 600, "end"))
    body.append(text(32, 108, "变体不是品级：任何品级的部件、套装件都能有闪光版；品级边框保留，闪光在边框外再加金光 / 彩虹光；原版不标字。", 18, "#DCD8FF", 700))
    cw, gap = (W - 64 - 2 * 28) / 3, 28
    for i, v in enumerate(VARIANTS):
        body.append(column(32 + i * (cw + gap), 140, cw, 1330, *v))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    G.OUT_DIR.mkdir(exist_ok=True)
    out = G.OUT_DIR / "A-G2_闪光变体对比.png"
    render(build(), W, H, str(out))
    print(out)
