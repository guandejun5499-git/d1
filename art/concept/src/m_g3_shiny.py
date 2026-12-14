"""M-G3 闪光材质效果对比稿（12-10）：原版 / 闪光 / 超级闪光，按「Roblox 里真能做出来的样子」画。
沿用 A-G2 方向（金色金属 + 掠光 + 闪烁星点 / 彩虹流动 + 光环），但：
  - 掠光不滚 UV：每件套一道斜着的白色 Neon 细环，SpinFX 绕部件轴转，正面看亮线上下扫（腹舱扫描环同款做法）；
  - 彩虹不是平滑渐变：RainbowFX 一个零件一个颜色，按零件高度错开色相 → 按零件分段的色带往上流。
演示两套：火星 · 赤沙（星球套装）、全精英（原厂第 3 档，照 BuildLib）。实现方案同时写进美术清单 M-G3 行。"""
import random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import a_d4_parts_final as F4  # noqa: E402,F401  先导入：把 a_d4_parts 的全局参数换成定稿（和 A-G6 一致）
import a_g1_sets as G1  # noqa: E402
import a_g6_overview as G6  # noqa: E402
from a_d4_parts import star4, nid, L  # noqa: E402
from common import C, RAINBOW, text, pill, glow_filters, render  # noqa: E402

W, H = 2860, 1640
GOLD_RAMP = ("#5A3200", "#B8760F", "#FFC531", "#FFE98A", "#FFFBE6")
S = 27

ROWS = [  # (名字, 品级色, 品级字, 画法, 作用域前缀, 尾焰另画?)
    ("火星 · 赤沙", "#FFC53D", "精英 · 星球套装", lambda cx, gy, s: G1.rocket(cx, gy, s, "mars", flame=False),
     lambda cx, gy, s: G1.mars_flame(L(cx, gy, s), s), "g1"),
    ("全精英", "#FFC53D", "精英 · 原厂套装", lambda cx, gy, s: no_flame(G6.rocket_t(3), cx, gy, s),
     lambda cx, gy, s: G6.flame_t(L(cx, gy, s), s, 3, 4.6), "t"),
]
def no_flame(fn, cx, gy, s):
    """原厂整箭去掉尾焰（尾焰不跟着变金 / 变彩虹，单独画）"""
    keep = G6.flame_t
    G6.flame_t = lambda *a, **k: ""
    try:
        return fn(cx, gy, s)
    finally:
        G6.flame_t = keep


VARS = [("normal", "原版", None, "#FFFFFF"), ("shiny", "闪光", "SHINY", "#FFD84A"), ("super", "超级闪光", "SUPER SHINY", "#FF9AD6")]


def sparkles(cx, cy, rx, ry, n, seed, cols, k=1.0):
    rng = random.Random(seed)
    o = []
    for i in range(n):
        x, y = cx + rng.uniform(-rx, rx), cy + rng.uniform(-ry, ry)
        r = rng.choice([7, 10, 13, 17, 22]) * k  # 12-11：小卡按比例缩小
        o.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r*0.9:.1f}" fill="#FFFFFF" opacity="0.16" filter="url(#blur8)"/>')
        o.append(star4(x, y, r, cols[i % len(cols)], rng.uniform(0.6, 1.0)))
    return "".join(o)


def arc(cx, cy, rx, ry, tilt, back, col, w, op, extra=""):
    """绕竖轴的环，从略上方看：back = 后半（上弧，被机身挡住的那半），否则前半（下弧）"""
    sweep = 1 if back else 0
    return (f'<path d="M{-rx:.1f},0 A{rx:.1f},{ry:.1f} 0 0 {sweep} {rx:.1f},0" transform="translate({cx:.1f},{cy:.1f}) rotate({tilt})" '
            f'fill="none" stroke="{col}" stroke-width="{w:.1f}" stroke-linecap="round" opacity="{op}" {extra}/>')


def body_mask(fn, cx, gy, s):
    mid = nid("bm")
    return mid, (f'<mask id="{mid}" maskUnits="userSpaceOnUse" x="0" y="0" width="{W}" height="{H}">'
                 f'<g filter="url(#toWhite)">{fn(cx, gy, s)}</g></mask>')


def rainbow_bands(cx, gy, s, phase=0.0, band=1.25, top=16.5):
    """按零件分段的彩虹：每段 ≈ 一个零件高（1.25 格），色相按高度错开"""
    o, y, i = [], 0.0, 0
    while y < top:
        col = RAINBOW[int(i + phase) % len(RAINBOW)]
        o.append(f'<rect x="{cx-7*s:.1f}" y="{gy-(y+band)*s:.1f}" width="{14*s:.1f}" height="{band*s+1:.1f}" fill="{col}"/>')
        y += band
        i += 1
    return "".join(o)


def variant(kind, fn, flame, cx, gy, s):
    o = []
    fl = flame(cx, gy, s) if flame else ""
    cy = gy - 7.4 * s  # 燃料舱腰部
    if kind == "normal":
        return fl + fn(cx, gy, s)
    if kind == "shiny":
        o.append(f'<circle cx="{cx}" cy="{cy:.1f}" r="{6.5*s:.1f}" fill="#FFC531" opacity="0.14" filter="url(#blur30)"/>')
        o.append(arc(cx, cy, 3.3 * s, 0.9 * s, -24, True, "#FFF6D0", 0.16 * s, 0.35))
        o.append(fl + f'<g filter="url(#goldify)">{fn(cx, gy, s)}</g>')
        o.append(arc(cx, cy, 3.3 * s, 0.9 * s, -24, False, "#FFFFFF", 0.42 * s, 0.35, 'filter="url(#blur8)"'))
        o.append(arc(cx, cy, 3.3 * s, 0.9 * s, -24, False, "#FFFFFF", 0.13 * s, 0.9))
        o.append(sparkles(cx, cy, 4.6 * s, 7 * s, 16, 5, ("#FFFFFF", "#FFF1B0", "#FFD84A")))
        return "".join(o)
    # super
    o.append(f'<circle cx="{cx}" cy="{cy:.1f}" r="{6.8*s:.1f}" fill="#A46BFF" opacity="0.16" filter="url(#blur30)"/>')
    for tilt, r in ((16, 4.3), (-12, 4.0)):
        o.append(arc(cx, cy, r * s, 1.05 * s, tilt, True, "url(#rainbowH)", 0.16 * s, 0.45))
    mid, mask = body_mask(fn, cx, gy, s)
    o.append(mask)
    o.append(fl + f'<g filter="url(#silver)">{fn(cx, gy, s)}</g>')
    bands = rainbow_bands(cx, gy, s)
    o.append(f'<g mask="url(#{mid})" style="mix-blend-mode:color" opacity="0.72">{bands}</g>')
    o.append(f'<g mask="url(#{mid})" style="mix-blend-mode:overlay" opacity="0.3">{bands}</g>')
    for tilt, r in ((16, 4.3), (-12, 4.0)):
        o.append(arc(cx, cy, r * s, 1.05 * s, tilt, False, "url(#rainbowH)", 0.5 * s, 0.4, 'filter="url(#blur8)"'))
        o.append(arc(cx, cy, r * s, 1.05 * s, tilt, False, "url(#rainbowH)", 0.16 * s, 0.95))
    o.append(sparkles(cx, cy, 5 * s, 7.4 * s, 20, 9, ("#FFFFFF", "#9FF3FF", "#FF9AD6", "#FFE45C")))
    o.append(star4(cx + 2.6 * s, cy - 3.6 * s, 1.3 * s, "#FFFFFF", 0.95))  # 星芒闪
    return "".join(o)


def tag(x, y, label, kind, h=30, fs=15):
    if kind == "shiny":
        w = 14 + 9.4 * len(label)
        return pill(x, y, w, h, "url(#goldTag)", "#FFF4C2", 2) + text(x + w / 2, y + h * 0.7, label, fs, "#5A3200", 900, "middle")
    w = 14 + 9.4 * len(label)
    return pill(x, y, w, h, "url(#rainbowH)", "#FFFFFF", 2) + text(x + w / 2, y + h * 0.7, label, fs, "#2A1406", 900, "middle")


def cell(x, y, w, h, kind, name, label, col, row):
    rname, tc, tl, fn, flame, pfx = row
    o = []
    if kind == "shiny":
        o.append(f'<rect x="{x-5}" y="{y-5}" width="{w+10}" height="{h+10}" rx="24" fill="none" stroke="#FFD84A" stroke-width="9" opacity="0.32" filter="url(#blur8)"/>')
    elif kind == "super":
        o.append(f'<rect x="{x-5}" y="{y-5}" width="{w+10}" height="{h+10}" rx="24" fill="none" stroke="url(#rainbowH)" stroke-width="11" opacity="0.5" filter="url(#blur8)"/>')
    border = {"normal": tc, "shiny": "#FFE98A", "super": "url(#rainbowH)"}[kind]
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="{border}" stroke-width="{3 if kind=="normal" else 4}"/>')
    o.append(text(x + 20, y + 44, name, 30, col, 900))
    if label:
        o.append(tag(x + 20 + 34 * len(name) + 4, y + 18, label, kind))
    o.append(text(x + w - 18, y + 42, rname, 17, C["sub"], 800, "end"))
    ay0, ay1 = y + 62, y + h - 12
    cid = nid("cc")
    bg = {"normal": "#1A1438", "shiny": "#2A1E12", "super": "#1E1644"}[kind]
    o.append(f'<clipPath id="{cid}"><rect x="{x+10}" y="{ay0}" width="{w-20}" height="{ay1-ay0}" rx="14"/></clipPath>')
    o.append(f'<g clip-path="url(#{cid})"><rect x="{x+10}" y="{ay0}" width="{w-20}" height="{ay1-ay0}" rx="14" fill="{bg}"/>')
    o.append(stars_in(x + 10, ay0, w - 20, ay1 - ay0, 36, {"normal": 3, "shiny": 5, "super": 7}[kind]))
    gy = ay0 + 470
    o.append(G6.scoped(pfx, variant(kind, fn, flame, x + w / 2, gy, S)).replace(f'url(#{pfx}_goldify)', 'url(#goldify)')
             .replace(f'url(#{pfx}_silver)', 'url(#silver)').replace(f'url(#{pfx}_toWhite)', 'url(#toWhite)')
             .replace(f'url(#{pfx}_rainbowH)', 'url(#rainbowH)').replace(f'url(#{pfx}_blur8)', 'url(#blur8)')
             .replace(f'url(#{pfx}_blur30)', 'url(#blur30)'))
    o.append("</g>")
    return "".join(o)


def stars_in(x, y, w, h, n, seed):
    rng = random.Random(seed)
    return "".join(f'<circle cx="{x+rng.uniform(0,w):.1f}" cy="{y+rng.uniform(0,h):.1f}" r="{rng.choice([0.8,1.2,1.6,2.2])}" '
                   f'fill="#FFFFFF" opacity="{rng.uniform(0.25,0.8):.2f}"/>' for _ in range(n))


# ---------------------------------------------------------------- 右栏：Roblox 实现
SPEC = [
    ("shiny", "闪光 SHINY", "#FFD84A", [
        ("颜色", "非发光零件按原色亮度映射成金色（暗 5A3200 → FFC531 → 亮 FFFBE6），明暗层次保留"),
        ("材质", "Material = Metal，Reflectance 0.2；Neon 发光件改金白 FFF1B0，仍是 Neon"),
        ("贴图", "原贴图保留，Texture.Color3 乘金色 FFD873，不用另做贴图"),
        ("掠光", "每件套一道斜 24° 的白色 Neon 细环（透明 0.5），SpinFX 绕部件轴转：正面看亮线上下扫过"),
        ("星点", "ParticleEmitter ×1：金白四芒星，3 / s，飘的时候忽大忽小地闪"),
    ]),
    ("super", "超级闪光 SUPER SHINY", "#FF9AD6", [
        ("颜色", "非发光零件改珍珠银底 + RainbowFX 标签：RainbowOffset = 零件高度比例 × 0.6，色相按高度错开，整体往上流（约 4 s 一圈）"),
        ("材质", "SmoothPlastic，Reflectance 0.15；Neon 件同样上彩虹"),
        ("贴图", "Texture.Color3 改白，花纹保留，底色跟着彩虹变"),
        ("光环", "两道彩虹 Neon 细环（斜 +16° / −12°，反向慢转）+ PointLight"),
        ("星点", "彩色四芒星 ×1 + 星芒闪 ×1（星鲲号限定光环同款做法）"),
    ]),
]
NOTES = [
    ("#FF9A5A", "彩虹按零件分段：RainbowFX 一个零件一个颜色，所以是一段一段的色带往上走，不是平滑渐变（图里照实画）"),
    ("#7FE3FF", "不滚 UV：掠光用转动的斜环，彩虹用 RainbowFX 换色，两样都是 RocketFX 现有标签，客户端不用新代码"),
    ("#7CF29A", "卡片（ViewportFrame）里粒子、Beam 不显示，零件颜色也不会被刷新 → 建模时先按高度填好静态彩虹；卡片外框加金光 / 彩虹光"),
    ("#FFD84A", "预算：每件最多多 2 个发射器 + 1–2 个环；RocketFX 远处对象本来就跳过"),
    ("#B9B2FF", "待 Studio 验证：Metal 金在家园灯光下够不够亮、斜环套在鼻锥和尾翼上好不好看、彩虹流动速度"),
]


def wrap(s, n):
    out, cur = [], ""
    for ch in s:
        cur += ch
        if len(cur) >= n and ch in "，；：、）。 ":
            out.append(cur)
            cur = ""
    if cur:
        out.append(cur)
    for i in range(1, len(out)):
        while out[i] and out[i][0] in "，；：、）。 ":
            out[i - 1] += out[i][0]
            out[i] = out[i][1:]
    return [l for l in out if l]


def spec_panel(x, y, w, h):
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#14113A" stroke="#4E4596" stroke-width="2"/>']
    o.append(text(x + 24, y + 46, "Roblox 里怎么做", 28, "#FFFFFF", 900))
    o.append(text(x + 250, y + 45, "所有部件、套装件、星鲲号通用 · B.applyShiny(part, level)", 17, C["sub"], 700))
    ty = y + 92
    for kind, title, col, rows in SPEC:
        o.append(tag(x + 24, ty - 22, title.split(" ", 1)[1], kind) if False else "")
        o.append(text(x + 24, ty, title, 22, col, 900))
        ty += 14
        for k, v in rows:
            lines = wrap(v, 40)
            o.append(pill(x + 24, ty + 6, 58, 26, col, None, 0, 0.16) + text(x + 53, ty + 25, k, 15, col, 900, "middle"))
            for i, l in enumerate(lines):
                o.append(text(x + 96, ty + 25 + i * 24, l, 16, "#DCD8FF", 600))
            ty += 24 * len(lines) + 10
        ty += 26
    o.append(text(x + 24, ty, "要注意", 22, "#FFFFFF", 900))
    ty += 12
    for col, v in NOTES:
        lines = wrap(v, 44)
        o.append(f'<circle cx="{x+32}" cy="{ty+19}" r="5" fill="{col}"/>')
        for i, l in enumerate(lines):
            o.append(text(x + 46, ty + 25 + i * 24, l, 16, "#DCD8FF", 600))
        ty += 24 * len(lines) + 10
    return "".join(o), ty


def motion_strip(x, y, w):
    """动效示意：斜环转 1/3 圈 → 亮线上下扫；彩虹色带往上走"""
    o = [text(x, y, "动效示意", 22, "#FFFFFF", 900)]
    s = 9
    y0 = y + 30
    o.append(text(x, y0 + 18, "掠光：斜环转 1/3 圈，正面亮线从左高扫到右高", 15, C["sub"], 700))
    for i, tilt in enumerate((-24, 0, 24)):
        cx, cy = x + 70 + i * 150, y0 + 120
        o.append(f'<rect x="{cx-2.6*s:.1f}" y="{cy-4.2*s:.1f}" width="{5.2*s:.1f}" height="{8.4*s:.1f}" rx="10" fill="url(#goldBodyM)"/>')
        o.append(arc(cx, cy, 3.4 * s, 0.9 * s, tilt, False, "#FFFFFF", 3, 0.95))
        o.append(arc(cx, cy, 3.4 * s, 0.9 * s, tilt, True, "#FFFFFF", 2, 0.3))
        if i < 2:
            o.append(text(cx + 75, cy + 6, "→", 22, "#8C86BE", 900, "middle"))
    x2 = x + 500
    o.append(text(x2, y0 + 18, "超级闪光：色带一格一格往上换", 15, C["sub"], 700))
    for i in range(3):
        cx, cy = x2 + 60 + i * 150, y0 + 120
        for j in range(6):
            col = RAINBOW[(j - i) % len(RAINBOW)]
            o.append(f'<rect x="{cx-2.6*s:.1f}" y="{cy+4.2*s-(j+1)*1.4*s:.1f}" width="{5.2*s:.1f}" height="{1.4*s+0.5:.1f}" fill="{col}"/>')
        o.append(f'<rect x="{cx-2.6*s:.1f}" y="{cy-4.2*s:.1f}" width="{5.2*s:.1f}" height="{8.4*s:.1f}" rx="4" fill="none" stroke="#FFFFFF" stroke-opacity="0.5" stroke-width="2"/>')
        if i < 2:
            o.append(text(cx + 75, cy + 6, "→", 22, "#8C86BE", 900, "middle"))
    return "".join(o)


def card_strip(x, y, w):
    """卡片（ViewportFrame）里：粒子 / Beam / 斜环流动都看不到，靠卡框金光 / 彩虹光 + 角标区分"""
    o = [text(x, y, "卡片里（ViewportFrame）", 22, "#FFFFFF", 900),
         text(x + 300, y - 1, "粒子和流动看不到：模型颜色 + 卡框光 + 角标", 15, C["sub"], 700)]
    row = ROWS[0]
    cw, chh = 146, 180
    for i, (kind, name, label, col) in enumerate(VARS):
        cx0 = x + i * (cw + 40)
        cy0 = y + 22
        if kind == "shiny":
            o.append(f'<rect x="{cx0-4}" y="{cy0-4}" width="{cw+8}" height="{chh+8}" rx="16" fill="none" stroke="#FFD84A" stroke-width="8" opacity="0.4" filter="url(#blur8)"/>')
        elif kind == "super":
            o.append(f'<rect x="{cx0-4}" y="{cy0-4}" width="{cw+8}" height="{chh+8}" rx="16" fill="none" stroke="url(#rainbowH)" stroke-width="9" opacity="0.6" filter="url(#blur8)"/>')
        o.append(f'<rect x="{cx0}" y="{cy0}" width="{cw}" height="{chh}" rx="14" fill="#1A1438" stroke="{row[1]}" stroke-width="4"/>')
        if kind != "normal":
            o.append(f'<rect x="{cx0+5}" y="{cy0+5}" width="{cw-10}" height="{chh-10}" rx="10" fill="none" stroke="{"#FFE98A" if kind == "shiny" else "url(#rainbowH)"}" stroke-width="2.5"/>')
        cid = nid("mc")
        o.append(f'<clipPath id="{cid}"><rect x="{cx0+4}" y="{cy0+4}" width="{cw-8}" height="{chh-8}" rx="10"/></clipPath><g clip-path="url(#{cid})">')
        v = variant(kind if kind == "normal" else kind, row[3], None, cx0 + cw / 2, cy0 + chh - 24, 9.5)
        if kind != "normal":  # 卡片里只有模型颜色：去掉星点和环（静态截图里环还在，但很细，这里略去）
            v = f'<g filter="url(#{"goldify" if kind == "shiny" else "silver"})">{row[3](cx0 + cw / 2, cy0 + chh - 24, 9.5)}</g>'
            if kind == "super":
                mid, mask = body_mask(row[3], cx0 + cw / 2, cy0 + chh - 24, 9.5)
                bands = rainbow_bands(cx0 + cw / 2, cy0 + chh - 24, 9.5)
                v = mask + v + f'<g mask="url(#{mid})" style="mix-blend-mode:color" opacity="0.72">{bands}</g>'
        o.append(G6.scoped("g1", v).replace('url(#g1_goldify)', 'url(#goldify)').replace('url(#g1_silver)', 'url(#silver)')
                 .replace('url(#g1_toWhite)', 'url(#toWhite)'))
        o.append("</g>")
        if label:
            o.append(tag(cx0 + cw - 14 - (14 + 9.4 * len(label)) * 0.78, cy0 + 10, label, kind, 22, 11))
        o.append(text(cx0 + cw / 2, cy0 + chh + 28, name, 16, col, 900, "middle"))
    nx = x + 3 * (cw + 40) + 10
    for i, l in enumerate(["卡框 = 品级色（不变）", "闪光：外加金光 + 金色内圈 + SHINY 角标", "超级闪光：外加彩虹光 + 彩虹内圈", "+ SUPER SHINY 角标", "详细做法放进 U-G1 / 图鉴草图"]):
        o.append(text(nx, y + 60 + i * 28, l, 15, "#DCD8FF" if i < 4 else C["sub"], 700))
    return "".join(o)


def defs():
    table = lambda i: " ".join(f"{int(c[1+2*i:3+2*i],16)/255:.3f}" for c in GOLD_RAMP)
    rb = "".join(f'<stop offset="{i/(len(RAINBOW)-1):.3f}" stop-color="{c}"/>' for i, c in enumerate(RAINBOW))
    return glow_filters() + f"""
<filter id="blur8" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="8"/></filter>
<filter id="blur30" x="-80%" y="-80%" width="260%" height="260%"><feGaussianBlur stdDeviation="30"/></filter>
<filter id="goldify" color-interpolation-filters="sRGB">
  <feColorMatrix type="matrix" values="0.30 0.59 0.11 0 0  0.30 0.59 0.11 0 0  0.30 0.59 0.11 0 0  0 0 0 1 0"/>
  <feComponentTransfer><feFuncR type="table" tableValues="{table(0)}"/><feFuncG type="table" tableValues="{table(1)}"/><feFuncB type="table" tableValues="{table(2)}"/></feComponentTransfer>
</filter>
<filter id="silver" color-interpolation-filters="sRGB">
  <feColorMatrix type="matrix" values="0.30 0.59 0.11 0 0  0.30 0.59 0.11 0 0  0.30 0.59 0.11 0 0  0 0 0 1 0"/>
  <feComponentTransfer><feFuncR type="linear" slope="0.8" intercept="0.25"/><feFuncG type="linear" slope="0.8" intercept="0.25"/><feFuncB type="linear" slope="0.8" intercept="0.28"/></feComponentTransfer>
</filter>
<filter id="toWhite"><feColorMatrix type="matrix" values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  0 0 0 1 0"/></filter>
<linearGradient id="rainbowH" x1="0" y1="0" x2="1" y2="0">{rb}</linearGradient>
<linearGradient id="goldTag" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFF4C2"/><stop offset="0.5" stop-color="#FFD050"/><stop offset="1" stop-color="#E0A020"/></linearGradient>
<linearGradient id="goldBodyM" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#8A5208"/><stop offset="0.4" stop-color="#FFE27A"/><stop offset="0.7" stop-color="#FFC53D"/><stop offset="1" stop-color="#8A5208"/></linearGradient>
"""


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>']
    body.append(text(32, 64, "M-G3 · 闪光材质效果对比", 42, "#FFFFFF", 900))
    body.append(pill(540, 30, 110, 44, "#FFFFFF", None, 0, 1) + text(595, 61, "草稿", 24, "#17133C", 900, "middle"))
    body.append(text(668, 60, "原版 / 闪光 / 超级闪光 · 按 Roblox 里能做出来的样子画", 22, "#FFFFFF", 800))
    body.append(text(W - 32, 60, "沿用 A-G2 方向 · D1_星球套装方案 v0.3 第 2 节 · 接口 eq.shiny = { nose = 0 | 1 | 2, … }", 17, C["sub"], 600, "end"))
    body.append(text(32, 106, "闪光是变体不是品级：品级边框不变，卡片外框再加金光 / 彩虹光；原版不标字。两行分别演示星球套装（火星 · 赤沙）和原厂套装（全精英）。", 18, "#DCD8FF", 700))
    lx, top, cw, ch, gap = 32, 136, 560, 700, 22
    for r, row in enumerate(ROWS):
        for i, (kind, name, label, col) in enumerate(VARS):
            body.append(cell(lx + i * (cw + gap), top + r * (ch + gap), cw, ch, kind, name, label, col, row))
    px = lx + 3 * (cw + gap) + 8
    pw = W - px - 32
    panel, ty = spec_panel(px, top, pw, 0)
    ph = ty - top + 14
    body.append(panel.replace(f'height="0"', f'height="{ph}"', 1))
    my = top + ph + 20
    body.append(f'<rect x="{px}" y="{my}" width="{pw}" height="{top+ch*2+gap-my}" rx="20" fill="#14113A" stroke="#4E4596" stroke-width="2"/>')
    body.append(motion_strip(px + 24, my + 44, pw - 48))
    body.append(card_strip(px + 24, my + 262, pw - 48))
    used = {"g1": G1.defs(), "t": G6.T_DEFS}
    all_defs = defs() + "".join(G6.scoped(p, d) for p, d in used.items())
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{all_defs}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    out = G1.OUT_DIR / "M-G3_闪光材质效果对比.png"
    svg = build()
    (pathlib.Path(__file__).parent / "M-G3_闪光材质效果对比.html").write_text(svg, encoding="utf-8")
    render(svg, W, H, str(out))
    print(out)
