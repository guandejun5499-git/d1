"""A-G3 品级阶梯色板：现有五档 + 神话 MYTHIC + 星耀 CELESTIAL（预留）+ 宇宙 COSMIC（预留）+ 限定 LIMITED。
方案：docs/D1_星球套装方案.md v0.3 第 1.6 节。卡片样式照游戏里 UIStyle.R.card：上亮下暗的竖向渐变 + 深色粗描边，
传说在里面多一圈彩虹描边；新品级同样用「内圈描边」区分，闪光 / 超级闪光是变体，在卡片外面再加金光 / 彩虹光。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import a_g1_sets as G
from a_d4_parts import L, poly, rect, star4, nid
from common import *

W, H = 2400, 1500
OUT = "#16162A"

# (级, 英文, 中文, 渐变色[上→下], 内圈描边, 用在哪里, 色值说明)
TIERS = [
    (1, "BASIC", "基础", ["#8E9AB0", "#3B4258"], None, "部件", "8E9AB0 → 3B4258（沿用）"),
    (2, "ADVANCED", "高级", ["#2F8CFF", "#102C6E"], None, "部件", "2F8CFF → 102C6E（沿用）"),
    (3, "ELITE", "精英", ["#FFC53D", "#3A2508"], None, "部件 · 火星套装", "FFC53D → 3A2508（沿用）"),
    (4, "EPIC", "史诗", ["#A45CFF", "#2A0F5E"], None, "部件 · 全史诗 · 木星套装", "A45CFF → 2A0F5E（沿用）"),
    (5, "LEGEND", "传说", ["#FF9A2E", "#4A1A06"], "rainbow", "部件 · 全传说 · 土星套装", "FF9A2E → 4A1A06 + 彩虹内圈（沿用）"),
    (6, "MYTHIC", "神话", ["#FF4D6A", "#C8102E", "#3A0410"], "mythic", "天王星、海王星套装", "FF4D6A → C8102E → 3A0410，红白内圈"),
    (7, "CELESTIAL", "星耀", ["#FFFFFF", "#C9D4FF", "#2A2F6E"], "celestial", "关卡 2（预留）", "FFFFFF → C9D4FF → 2A2F6E，白金内圈 + 星芒"),
    (8, "COSMIC", "宇宙", ["#2A1E66", "#0C0828", "#020108"], "cosmic", "关卡 2 新星系（预留）", "2A1E66 → 0C0828 → 020108 暗夜底，星点 + 星云内圈"),
    (0, "LIMITED", "限定", ["#5CFFC0", "#12A884", "#042E28"], "limited", "星鲲号等活动款（不排级）", "5CFFC0 → 12A884 → 042E28 青绿，极光内圈"),
]


ACCENT = {7: "#9FB4FF", 8: "#B9A4FF"}  # 鼻锥图标斜纹色（顶色太浅 / 太暗的档）
LABEL = {7: "#E6ECFF", 8: "#B9A4FF"}  # 名字文字色


def grad(gid, cols, x2=0, y2=1):
    stops = "".join(f'<stop offset="{i/(len(cols)-1):.3f}" stop-color="{c}"/>' for i, c in enumerate(cols))
    return f'<linearGradient id="{gid}" x1="0" y1="0" x2="{x2}" y2="{y2}">{stops}</linearGradient>'


INNER = {  # 内圈描边的渐变（左 → 右）
    "rainbow": RAINBOW,
    "mythic": ["#FFFFFF", "#FF3B5C", "#FFC2CC", "#FF3B5C", "#FFFFFF"],
    "celestial": ["#FFFFFF", "#C9D4FF", "#FFFFFF", "#9FB4FF", "#FFFFFF"],
    "cosmic": ["#3BD8FF", "#7C3BFF", "#FF5EC8", "#7C3BFF", "#3BD8FF"],
    "limited": ["#5CFFC0", "#9F8CFF", "#FF8AD8", "#9F8CFF", "#5CFFC0"],
}


def nose_icon(cx, by, s, col):
    # 通用鼻锥图标：白色锥体 + 品级色斜纹 + 舷窗，卡片样例里只看边框，图标统一
    p = L(cx, by, s)
    cone = (f"M{p(-2,0.35)[0]:.1f},{p(-2,0.35)[1]:.1f} C{p(-1.95,1.4)[0]:.1f},{p(-1.95,1.4)[1]:.1f} {p(-0.8,3.0)[0]:.1f},{p(-0.8,3.0)[1]:.1f} {p(0,3.4)[0]:.1f},{p(0,3.4)[1]:.1f} "
            f"C{p(0.8,3.0)[0]:.1f},{p(0.8,3.0)[1]:.1f} {p(1.95,1.4)[0]:.1f},{p(1.95,1.4)[1]:.1f} {p(2,0.35)[0]:.1f},{p(2,0.35)[1]:.1f} Z")
    cid = nid("ni")
    return (f'<clipPath id="{cid}"><path d="{cone}"/></clipPath><path d="{cone}" fill="url(#whiteBody)" stroke="{OUT}" stroke-width="3"/>'
            f'<g clip-path="url(#{cid})">' + poly([p(-2.3, 0.85), p(2.3, 1.95), p(2.3, 2.4), p(-2.3, 1.3)], col) + "</g>"
            + rect(p, -2.2, 0, 2.2, 0.35, C["graphite"])
            + f'<circle cx="{p(0,1.5)[0]:.1f}" cy="{p(0,1.5)[1]:.1f}" r="{0.36*s:.1f}" fill="#7FD8FF" stroke="{C["graphite"]}" stroke-width="{0.1*s:.1f}"/>')


def card(x, y, w, h, t, variant=None, small=False):
    lvl, en, cn, cols, inner, use, codes = t
    gid = nid("cg")
    o = [grad(gid, cols)]
    if variant == "shiny":
        o.append(f'<rect x="{x-8}" y="{y-8}" width="{w+16}" height="{h+16}" rx="24" fill="none" stroke="#FFD84A" stroke-width="12" opacity="0.6" filter="url(#blur8)"/>')
    elif variant == "super":
        o.append(f'<rect x="{x-8}" y="{y-8}" width="{w+16}" height="{h+16}" rx="24" fill="none" stroke="url(#rainbowH)" stroke-width="14" opacity="0.75" filter="url(#blur8)"/>')
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="16" fill="url(#{gid})" stroke="{OUT}" stroke-width="5"/>')
    if inner == "cosmic":  # 暗夜底 + 星云 + 星点
        cid = nid("cc")
        o.append(f'<clipPath id="{cid}"><rect x="{x}" y="{y}" width="{w}" height="{h}" rx="16"/></clipPath><g clip-path="url(#{cid})">'
                 f'<circle cx="{x+w*0.3:.1f}" cy="{y+h*0.3:.1f}" r="{w*0.35:.1f}" fill="#7C3BFF" opacity="0.45" filter="url(#blur30)"/>'
                 f'<circle cx="{x+w*0.75:.1f}" cy="{y+h*0.65:.1f}" r="{w*0.3:.1f}" fill="#FF5EC8" opacity="0.3" filter="url(#blur30)"/>'
                 f'<circle cx="{x+w*0.6:.1f}" cy="{y+h*0.2:.1f}" r="{w*0.2:.1f}" fill="#3BD8FF" opacity="0.3" filter="url(#blur30)"/></g>')
        rng = random.Random(lvl)
        o.append("".join(f'<circle cx="{x+rng.uniform(10,w-10):.1f}" cy="{y+rng.uniform(10,h-10):.1f}" r="{rng.choice([1,1.4,2])}" fill="#FFFFFF" '
                         f'opacity="{rng.uniform(0.4,0.9):.2f}"/>' for _ in range(26)))
    if inner == "limited":  # 极光飘带
        a, b = y + h * 0.28, y + h * 0.5
        o.append(f'<path d="M{x+6},{a:.1f} C{x+w*0.35:.1f},{a-30:.1f} {x+w*0.6:.1f},{b:.1f} {x+w-6},{a-10:.1f}" fill="none" stroke="#FFFFFF" stroke-width="10" opacity="0.18" filter="url(#blur3)"/>')
    if inner:
        iid = nid("ig")
        o.append(grad(iid, INNER[inner], 1, 1))
        o.append(f'<rect x="{x+6}" y="{y+6}" width="{w-12}" height="{h-12}" rx="11" fill="none" stroke="url(#{iid})" stroke-width="4"/>')
    if inner == "celestial":
        for cx, cy, r in ((x + 8, y + 8, 18), (x + w - 8, y + h - 8, 14), (x + w - 22, y + 28, 9)):
            o.append(star4(cx, cy, r, "#FFFFFF") + f'<circle cx="{cx}" cy="{cy}" r="{r*0.8}" fill="#FFFFFF" opacity="0.35" filter="url(#blur8)"/>')
    if inner == "mythic":
        o.append(f'<rect x="{x+6}" y="{y+6}" width="{w-12}" height="{h-12}" rx="11" fill="none" stroke="#FF8A9E" stroke-width="6" opacity="0.4" filter="url(#blur3)"/>')
    sc = 22 if small else 34
    o.append(f'<circle cx="{x+w/2:.1f}" cy="{y+h*0.47:.1f}" r="{w*0.36:.1f}" fill="#FFFFFF" opacity="0.18" filter="url(#blur30)"/>')
    o.append(nose_icon(x + w / 2, y + h * (0.66 if small else 0.62), sc, ACCENT.get(lvl, cols[0])))
    fs = 15 if small else 20
    o.append(f'<text x="{x+w/2:.1f}" y="{y+h-(14 if small else 22):.1f}" font-family="{FONT}" font-size="{fs}" font-weight="900" fill="#FFFFFF" '
             f'text-anchor="middle" stroke="{OUT}" stroke-width="{4 if small else 5}" paint-order="stroke" stroke-linejoin="round">{esc(en)}</text>')
    if not small:
        o.append(f'<text x="{x+16}" y="{y+34}" font-family="{FONT}" font-size="18" font-weight="900" fill="#FFFFFF" stroke="{OUT}" stroke-width="4" '
                 f'paint-order="stroke" stroke-linejoin="round">{lvl if lvl else "—"}</text>')
    if variant:
        if variant == "shiny":
            o.append(pill(x + w / 2 - 44, y - 14, 88, 26, "url(#goldTag)", OUT, 2.5) + text(x + w / 2, y + 4, "SHINY", 13, "#5A3200", 900, "middle"))
            sx = [(x + 14, y + 60, 12), (x + w - 18, y + h * 0.42, 10), (x + w * 0.3, y + h * 0.8, 8)]
            o.append("".join(star4(a, b, r, "#FFF4C2") for a, b, r in sx))
        else:
            o.append(pill(x + w / 2 - 68, y - 14, 136, 26, "url(#rainbowH)", OUT, 2.5) + text(x + w / 2, y + 4, "SUPER SHINY", 13, "#2A1406", 900, "middle"))
            sx = [(x + 14, y + 60, 12, "#9FF3FF"), (x + w - 18, y + h * 0.42, 10, "#FF9AD6"), (x + w * 0.3, y + h * 0.8, 8, "#FFE45C")]
            o.append("".join(star4(a, b, r, c) for a, b, r, c in sx))
    return "".join(o)


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>']
    body.append(text(32, 64, "A-G3 · 品级阶梯色板", 42, "#FFFFFF", 900))
    body.append(pill(452, 30, 110, 44, "#FFFFFF", None, 0, 1))
    body.append(text(507, 61, "草稿", 24, "#17133C", 900, "middle"))
    body.append(text(580, 60, "8 级 + 限定 · 卡片边框样例（照游戏里的 R.card：上亮下暗渐变 + 深色粗描边 + 内圈描边）", 22, "#FFFFFF", 800))
    body.append(text(W - 32, 60, "M2 原画 · 对应 D1_星球套装方案 v0.3 第 1.6 节", 17, C["sub"], 600, "end"))
    body.append(text(32, 108, "1–5 级沿用现有颜色不动；6–8 级和限定是新增（v2 12-10 拉开相近色：神话纯红、宇宙暗夜黑、限定青绿）。闪光 / 超级闪光不是品级，品级边框不变，外面加金光 / 彩虹光。", 18, "#DCD8FF", 700))
    # 第一排：9 张卡 + 色值
    n = len(TIERS)
    gap = 18
    cw = (W - 64 - gap * (n - 1)) / n
    for i, t in enumerate(TIERS):
        x = 32 + i * (cw + gap)
        y = 150
        lvl, en, cn, cols, inner, use, codes = t
        new = lvl >= 6 or lvl == 0
        if new:
            body.append(pill(x + cw / 2 - 30, y, 60, 24, "#FF5E7A", None, 0, 1) + text(x + cw / 2, y + 17, "新增", 13, "#FFFFFF", 900, "middle"))
        body.append(card(x + 8, y + 40, cw - 16, 330, t))
        ty = y + 410
        body.append(text(x + cw / 2, ty, f"{cn} {en}", 22, LABEL.get(lvl, cols[0]), 900, "middle"))
        body.append(text(x + cw / 2, ty + 28, use, 14, "#DCD8FF", 700, "middle"))
        # 色条
        bid = nid("bar")
        body.append(grad(bid, cols, 1, 0))
        body.append(f'<rect x="{x+12:.1f}" y="{ty+44}" width="{cw-24:.1f}" height="18" rx="9" fill="url(#{bid})" stroke="#FFFFFF" stroke-opacity="0.25"/>')
        for k, line in enumerate(wrap(codes, 13)):
            body.append(text(x + cw / 2, ty + 86 + k * 20, line, 13, "#8C86BE", 700, "middle"))
    # 第二排：变体叠加 + 规则
    y2 = 760
    body.append(f'<rect x="32" y="{y2}" width="1300" height="710" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>')
    body.append(text(56, y2 + 46, "变体叠加样例：原版 / 闪光 / 超级闪光", 26, "#FFFFFF", 800))
    body.append(text(56, y2 + 76, "同一张卡，品级边框不变；闪光外加金光 + SHINY 标签，超级闪光外加彩虹光 + SUPER SHINY 标签", 16, C["sub"], 600))
    picks = [TIERS[2], TIERS[5]]
    for r, t in enumerate(picks):
        yy = y2 + 120 + r * 290
        body.append(text(56, yy + 130, f"{t[2]}", 22, t[3][0], 900))
        for c, v in enumerate((None, "shiny", "super")):
            body.append(card(180 + c * 380, yy + 18, 210, 240, t, v, small=True))
            body.append(text(180 + c * 380 + 105 + 140, yy + 140, ("原版", "闪光", "超级闪光")[c], 18, "#DCD8FF", 800, "middle"))
    rx = 1360
    body.append(f'<rect x="{rx}" y="{y2}" width="{W-rx-32}" height="710" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>')
    body.append(text(rx + 24, y2 + 46, "用法和注意", 26, "#FFFFFF", 800))
    rules = [
        ("#FFC53D", "颜色用在哪", ["卡片边框、台上揭晓光、图鉴、出售页统一用这套颜色", "套装件的边框 = 品级色，不是星球主色"]),
        ("#FF4D6A", "神话 MYTHIC", ["纯红（亮红 → 深红）+ 红白内圈，内圈慢速流光", "不再带金，和精英金 / 传说橙拉开；揭晓：红光爆裂"]),
        ("#C9D4FF", "星耀 CELESTIAL", ["白金底 + 白金内圈，四角星芒闪烁（预留，关卡 2）", "揭晓：星芒放射"]),
        ("#B9A4FF", "宇宙 COSMIC", ["暗夜黑底 + 星云 + 星点（预留，关卡 2）", "全档唯一的暗卡，和星耀白一明一暗"]),
        ("#5CFFC0", "限定 LIMITED", ["青绿底 + 极光内圈，不排级，图鉴里单独一行", "青绿是其他档没用过的色相；揭晓：极光飘带 + 星尘水花"]),
        ("#FF9AD6", "和闪光不冲突", ["传说彩虹在边框里面一圈；超级闪光彩虹在卡片外面发光", "标签只给闪光版，原版不标字"]),
    ]
    ty = y2 + 96
    for col, head, lines in rules:
        body.append(f'<rect x="{rx+24}" y="{ty-17}" width="6" height="{22 + 24*(len(lines)-1)}" rx="3" fill="{col}"/>')
        body.append(text(rx + 40, ty, head, 17, col, 800))
        for i, l in enumerate(lines):
            body.append(text(rx + 210, ty + i * 24, l, 15, "#DCD8FF", 600))
        ty += 24 * len(lines) + 22
    ty += 4
    body.append(text(rx + 24, ty, "并排检查（顶色 / 灰度）", 17, "#FFFFFF", 800))
    sw = (W - rx - 32 - 48 - 8 * 8) / 9
    for i, t in enumerate(TIERS):
        c = t[3][0]
        r_, g_, b_ = int(c[1:3], 16), int(c[3:5], 16), int(c[5:7], 16)
        lum = int(0.299 * r_ + 0.587 * g_ + 0.114 * b_)
        sx = rx + 24 + i * (sw + 8)
        body.append(f'<rect x="{sx:.1f}" y="{ty+14}" width="{sw:.1f}" height="34" rx="7" fill="{c}" stroke="#FFFFFF" stroke-opacity="0.3"/>')
        body.append(f'<rect x="{sx:.1f}" y="{ty+54}" width="{sw:.1f}" height="22" rx="6" fill="#{lum:02X}{lum:02X}{lum:02X}" stroke="#FFFFFF" stroke-opacity="0.3"/>')
        body.append(text(sx + sw / 2, ty + 96, t[2], 13, "#DCD8FF", 700, "middle"))
    defs = G.defs() + '<linearGradient id="goldTag" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFF4C2"/><stop offset="0.5" stop-color="#FFD050"/><stop offset="1" stop-color="#E0A020"/></linearGradient>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs}</defs>{"".join(body)}</svg>'


def wrap(s, n):
    # 色值说明先按「，」分段，每段再按空格分词换行，不把色值切断
    out = []
    for part in s.replace("（", "，（").split("，"):
        line = ""
        for w in part.split(" "):
            if line and len(line) + 1 + len(w) > n + 8:
                out.append(line)
                line = w
            else:
                line = (line + " " + w).strip()
        if line:
            out.append(line)
    return out

if __name__ == "__main__":
    G.OUT_DIR.mkdir(exist_ok=True)
    out = G.OUT_DIR / "A-G3_品级阶梯色板.png"
    render(build(), W, H, str(out))
    print(out)
