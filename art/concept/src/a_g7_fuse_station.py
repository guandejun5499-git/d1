"""A-G7 合成台原画（12-11，A / B 两版）。家园里的场景物件，放在回收站（出售）旁边，走近按 E 打开合成页（U-G4 B 版一键清单）。
风格沿用 A-C4 家园店铺：白色主体 + 石墨底座 / 顶，一种主色（三店已用 绿 / 金 / 紫，合成台用品红粉）。
画面是站在家园中心朝 −X 看的正立面，左边放回收站作比例参照，和 A-C4 同一比例（52 px / 格）。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from common import text, pill, render, C  # noqa: E402
import a_c4_shops as S  # noqa: E402
from a_c4_shops import F, star4, coin, prompt, hint, character, recycler  # noqa: E402

W, H = 2400, 1292
PINK, PINK_D, GOLD = "#FF5EC8", "#B3237F", "#FFC53D"


def gold_nose(f, x, y, h, glow=True):
    """悬浮的金色鼻锥（合成产物示意）。"""
    s = f.s
    o = []
    if glow:
        c = f.P(x, y + h * 0.45)
        o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{h*0.75*s:.1f}" fill="{GOLD}" opacity="0.35" filter="url(#glow)"/>')
    w = h * 0.42
    o.append(f.poly([(x - w, y), (x + w, y), (x + w * 0.55, y + h * 0.55), (x, y + h), (x - w * 0.55, y + h * 0.55)], "url(#goldV)", 'stroke="#8A5200" stroke-width="2"'))
    o.append(f.r(x - w * 1.05, y - h * 0.16, x + w * 1.05, y, "#7A4A08", f'rx="{0.05*s:.1f}"'))
    o.append(f.circ(x, y + h * 0.42, h * 0.12, "#FFFBE6", 'stroke="#8A5200" stroke-width="2"'))
    c = f.P(x - w * 0.25, y + h * 0.6)
    o.append(f'<path d="M{c[0]:.1f},{c[1]:.1f} l{-0.1*s:.1f},{0.5*s:.1f}" stroke="#FFFBE6" stroke-width="{0.08*s:.1f}" stroke-linecap="round" opacity="0.8"/>')
    return "".join(o)


def mini_part(f, x, y, r):
    """投料座上的小部件光团（5 件相同的件）。"""
    c = f.P(x, y)
    s = f.s
    return (f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r*1.6*s:.1f}" fill="{PINK}" opacity="0.35" filter="url(#glowS)"/>'
            f'<path d="M{c[0]-r*0.6*s:.1f},{c[1]+r*0.55*s:.1f} L{c[0]:.1f},{c[1]-r*0.85*s:.1f} L{c[0]+r*0.6*s:.1f},{c[1]+r*0.55*s:.1f} Z" fill="#FFFFFF" stroke="{PINK_D}" stroke-width="2"/>'
            f'<circle cx="{c[0]:.1f}" cy="{c[1]+r*0.05*s:.1f}" r="{r*0.18*s:.1f}" fill="#3FA7FF"/>')


# ---------------------------------------------------------------- A 版：熔合炉（圆台 + 5 个投料座 + 中央玻璃舱）
def station_a(f, fx=True):
    s = f.s
    o = [f.r(-3.6, 0, 3.6, 0.45, C["graphite"], f'rx="{0.15*s:.1f}"')]
    o.append(f.poly([(-3.25, 0.45), (3.25, 0.45), (3.0, 1.3), (-3.0, 1.3)], "url(#wallW)", 'stroke="#C9CFDC" stroke-width="1.5"'))
    o.append(f.poly([(-3.16, 0.78), (3.16, 0.78), (3.11, 0.98), (-3.11, 0.98)], PINK))
    o.append(f.ell(0, 1.3, 3.0, 0.34, "#E9E6F6", 'stroke="#C9CFDC" stroke-width="1.5"'))
    # 能量导管：投料座 → 玻璃舱底
    pads = [(-2.55, 1.42), (-1.55, 1.38), (1.55, 1.38), (2.55, 1.42)]
    for x, y in pads:
        a, b = f.P(x, y + 1.05), f.P(math.copysign(1.15, x), 2.2)
        mx = (a[0] + b[0]) / 2
        o.append(f'<path d="M{a[0]:.1f},{a[1]:.1f} Q{mx:.1f},{a[1]-0.9*s:.1f} {b[0]:.1f},{b[1]:.1f}" fill="none" stroke="{C["graphite"]}" stroke-width="{0.22*s:.1f}" stroke-linecap="round"/>')
        o.append(f'<path d="M{a[0]:.1f},{a[1]:.1f} Q{mx:.1f},{a[1]-0.9*s:.1f} {b[0]:.1f},{b[1]:.1f}" fill="none" stroke="{PINK}" stroke-width="{0.08*s:.1f}" stroke-linecap="round" filter="url(#glowS)"/>')
    # 中央玻璃舱
    o.append(f.r(-1.3, 1.3, 1.3, 1.95, C["graphite"], f'rx="{0.12*s:.1f}"'))
    o.append(f.ell(0, 1.95, 1.3, 0.2, "#2A2F4A"))
    o.append(f.r(-1.0, 1.95, 1.0, 5.6, "#BFEFFF", 'opacity="0.22"'))
    if fx:
        o.append(f.r(-0.95, 1.95, 0.95, 5.6, "url(#beamPink)"))
    o.append(gold_nose(f, 0, 3.0, 1.55, fx))
    for y, rx in ((2.75, 1.25), (4.6, 1.2)):
        o.append(f.ell(0, y, rx, 0.22, "none", f'stroke="{PINK}" stroke-width="{0.07*s:.1f}" filter="url(#glowS)"'))
    a, b = f.P(-1.0, 5.6), f.P(1.0, 1.95)
    o.append(f'<rect x="{a[0]:.1f}" y="{a[1]:.1f}" width="{b[0]-a[0]:.1f}" height="{b[1]-a[1]:.1f}" fill="none" stroke="#FFFFFF" stroke-width="2.5" opacity="0.75"/>')
    o.append(f.r(-0.78, 2.1, -0.62, 5.4, "#FFFFFF", 'opacity="0.55"'))
    # 顶盖
    o.append(f.r(-1.35, 5.6, 1.35, 6.15, C["graphite"], f'rx="{0.14*s:.1f}"'))
    o.append(f.ell(0, 6.15, 1.1, 0.18, "#16162A", f'stroke="{PINK}" stroke-width="{0.09*s:.1f}" filter="url(#glowS)"'))
    o.append(f.r(-0.08, 6.15, 0.08, 6.75, C["graphite"]))
    o.append(f.circ(0, 6.85, 0.16, PINK, 'filter="url(#glowS)"'))
    # 投料座 ×5（前面正中一个挡住舱底）
    for x, y in pads + [(0, 1.05)]:
        o.append(f.r(x - 0.42, y, x + 0.42, y + 0.75, "url(#wallW)", f'rx="{0.08*s:.1f}" stroke="#C9CFDC" stroke-width="1.2"'))
        o.append(f.r(x - 0.5, y + 0.75, x + 0.5, y + 0.92, C["graphite"], f'rx="{0.05*s:.1f}"'))
        o.append(f.ell(x, y + 0.92, 0.4, 0.07, PINK, 'filter="url(#glowS)"'))
        o.append(mini_part(f, x, y + 1.35, 0.32))
    if fx:  # 5 个光点沿导管飞进玻璃舱；金件周围星芒
        rng = random.Random(7)
        for x, y in pads:
            for k in range(3):
                t = (k + 1) / 4
                px = x + (math.copysign(1.0, x) - x) * t
                py = y + 1.4 + math.sin(t * math.pi) * 0.9
                q = f.P(px, py)
                o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.09*s:.1f}" fill="#FFD6F0" opacity="{0.5+0.5*t:.2f}" filter="url(#glowS)"/>')
        for x, y, r in ((-0.6, 4.9, 0.32), (0.7, 3.4, 0.24), (0.5, 5.1, 0.18), (-0.55, 3.0, 0.2)):
            q = f.P(x, y)
            o.append(star4(q[0], q[1], r * s, "#FFF6C8"))
        for k in range(4):
            q = f.P(rng.uniform(-2.8, 2.8), rng.uniform(6.4, 7.4))
            o.append(star4(q[0], q[1], rng.uniform(0.12, 0.22) * s, PINK, 0.8))
    o.append(hint(f, 8.3, "合成台 · 5 合 1", PINK, "coin"))
    return "".join(o)


# ---------------------------------------------------------------- B 版：合成机（立柜 + 顶部漏斗 + 观察窗 + 出件口 + 拉杆）
def station_b(f, fx=True):
    s = f.s
    o = [f.r(-3.0, 0, 3.0, 0.4, C["graphite"], f'rx="{0.15*s:.1f}"')]
    # 机身
    o.append(f.r(-2.3, 0.4, 2.3, 6.2, "url(#wallW)", f'rx="{0.35*s:.1f}" stroke="#C9CFDC" stroke-width="1.5"'))
    o.append(f.r(-2.3, 0.4, -1.95, 6.2, C["graphite"], f'rx="{0.15*s:.1f}"'))
    o.append(f.r(1.95, 0.4, 2.3, 6.2, C["graphite"], f'rx="{0.15*s:.1f}"'))
    o.append(f.r(-1.95, 2.05, 1.95, 2.22, PINK))
    # 漏斗（5 件投进去）
    o.append(f.poly([(-2.75, 7.7), (2.75, 7.7), (1.25, 6.2), (-1.25, 6.2)], C["graphite"]))
    o.append(f.poly([(-2.5, 7.55), (2.5, 7.55), (1.1, 6.32), (-1.1, 6.32)], "#16162A"))
    o.append(f.ell(0, 7.7, 2.75, 0.22, "#16162A", f'stroke="{PINK}" stroke-width="{0.1*s:.1f}" filter="url(#glowS)"'))
    # 5 盏进度灯
    for i in range(5):
        x = -1.2 + i * 0.6
        o.append(f.circ(x, 5.65, 0.2, PINK, 'stroke="#16162A" stroke-width="2.5"' + (' filter="url(#glowS)"' if fx else "")))
    o.append(f.text(0, 5.05, "5 → 1", 22, "#5B5690", 900))
    # 观察窗：金件在彩虹光环里转
    a, b = f.P(-1.7, 4.55), f.P(1.7, 2.4)
    o.append(f'<rect x="{a[0]:.1f}" y="{a[1]:.1f}" width="{b[0]-a[0]:.1f}" height="{b[1]-a[1]:.1f}" rx="{0.3*s:.1f}" fill="#141838" stroke="{C["graphite"]}" stroke-width="{0.14*s:.1f}"/>')
    if fx:
        o.append(f.ell(0, 3.45, 1.15, 0.85, PINK, 'opacity="0.25" filter="url(#glow)"'))
    o.append(gold_nose(f, 0, 2.75, 1.4, fx))
    o.append(f.ell(0, 3.35, 1.25, 0.3, "none", f'stroke="url(#rainbowH)" stroke-width="{0.08*s:.1f}"'))
    o.append(f'<rect x="{a[0]+0.2*s:.1f}" y="{a[1]+0.18*s:.1f}" width="{0.14*s:.1f}" height="{(b[1]-a[1])*0.7:.1f}" rx="3" fill="#FFFFFF" opacity="0.35"/>')
    # 出件口
    a, b = f.P(-1.3, 1.65), f.P(1.3, 0.75)
    o.append(f'<rect x="{a[0]:.1f}" y="{a[1]:.1f}" width="{b[0]-a[0]:.1f}" height="{b[1]-a[1]:.1f}" rx="{0.2*s:.1f}" fill="#16162A"/>')
    o.append(f.r(-1.1, 0.85, 1.1, 1.0, PINK, 'filter="url(#glowS)"' if fx else ""))
    o.append(f.r(-1.45, 0.62, 1.45, 0.82, C["graphite"], f'rx="{0.06*s:.1f}"'))
    # 侧面拉杆（合成时自己拉下）
    o.append(f.r(2.3, 3.0, 2.6, 3.6, C["graphite"], f'rx="{0.08*s:.1f}"'))
    p0, p1 = f.P(2.5, 3.3), f.P(3.15, 4.9)
    o.append(f'<line x1="{p0[0]:.1f}" y1="{p0[1]:.1f}" x2="{p1[0]:.1f}" y2="{p1[1]:.1f}" stroke="#C9CFDC" stroke-width="{0.16*s:.1f}" stroke-linecap="round"/>')
    o.append(f.circ(3.15, 4.9, 0.3, PINK, 'stroke="#16162A" stroke-width="2.5"'))
    if fx:  # 5 个部件光团掉进漏斗
        for i, (x, y) in enumerate(((-1.8, 9.0), (-0.9, 8.55), (0.0, 9.25), (0.95, 8.6), (1.85, 9.05))):
            o.append(mini_part(f, x, y, 0.27))
            q0, q1 = f.P(x, y - 0.35), f.P(x * 0.6, 7.9)
            o.append(f'<line x1="{q0[0]:.1f}" y1="{q0[1]:.1f}" x2="{q1[0]:.1f}" y2="{q1[1]:.1f}" stroke="{PINK}" stroke-width="2" stroke-dasharray="4 6" opacity="0.7"/>')
        for x, y, r in ((-1.35, 4.2, 0.22), (1.3, 2.75, 0.2), (2.0, 1.6, 0.18), (-2.6, 2.2, 0.16)):
            q = f.P(x, y)
            o.append(star4(q[0], q[1], r * s, "#FFF6C8"))
    o.append(hint(f, 10.3, "合成台 · 5 合 1", PINK, "coin"))
    return "".join(o)


# ---------------------------------------------------------------- 版面
def scene(x, y, w, h, title, sub, fn):
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>',
         text(x + 22, y + 42, title, 26, "#FFFFFF", 900), text(x + 22, y + 72, sub, 16, C["sub"], 700)]
    s, gy = 52, y + h - 70
    o.append(f'<rect x="{x+12}" y="{y+88}" width="{w-24}" height="{h-100}" rx="14" fill="url(#skyG)"/>')
    o.append(f'<rect x="{x+12}" y="{gy:.1f}" width="{w-24}" height="{y+h-12-gy:.1f}" fill="#DEDBF0"/>')
    for k in range(-14, 15):
        gx = x + w / 2 + k * 2 * s
        if x + 12 < gx < x + w - 12:
            o.append(f'<line x1="{gx:.1f}" y1="{gy:.1f}" x2="{gx:.1f}" y2="{y+h-12:.1f}" stroke="#C9C4E6" stroke-width="1"/>')
    # 左：合成台（+Z，靠 Roll 区）；右：回收站（参照，压暗）
    cx = x + w * 0.36
    f = F(cx, gy, s)
    o.append(f'<ellipse cx="{cx:.1f}" cy="{gy+4:.1f}" rx="{4.0*s:.1f}" ry="10" fill="#000" opacity="0.15"/>')
    o.append(fn(f))
    o.append(prompt(f, 0, -0.55, "合成"))
    rx = x + w * 0.82
    o.append(f'<g opacity="0.45">{recycler(F(rx, gy, s), fx=False)}</g>')
    o.append(text(rx, gy + 46, "回收站（参照）", 15, "#5B5690", 800, "middle"))
    o.append(character(x + w * 0.62, gy, s))
    o.append(text(x + w * 0.62, gy + 22, "R15 5 格", 14, "#5B5690", 800, "middle"))
    return "".join(o)


NOTES = {
    "A": [("造型", ["矮圆台（白身 + 粉色腰带）上一座玻璃舱，", "周围 5 个投料座，各用粉色导管连到舱底", "舱里悬浮当前能合成的那件（金色 = 闪光）"]),
          ("占地", ["7.6 × 7.6 圆台，高约 7（不含提示牌）", "和三家店同一套尺寸，店位可以直接复用"]),
          ("合成演出", ["5 个座上的小件化成粉色光点，沿导管飞进舱", "舱内白闪 + 两道粉环收紧 → 新件升起慢转", "超级闪光换彩虹环 + 全屏闪（F-G2 共用）"]),
          ("闲置", ["粉环慢转、舱内光柱呼吸；邻居家园只留台和舱"])],
    "B": [("造型", ["立柜式合成机：顶部漏斗（5 件投进去）", "正面 5 盏进度灯 + 观察窗 + 底部出件口", "右侧大拉杆，合成时自己拉一下，有「机器」感"]),
          ("占地", ["约 6 × 4（比店位窄），高约 8", "可以塞进回收站和 Roll 区之间的窄位置"]),
          ("合成演出", ["5 个小件从天上掉进漏斗，进度灯逐个点亮", "拉杆拉下 → 机身一抖 → 观察窗白闪", "新件从出件口弹出，飞向背包；超级闪光彩虹环"]),
          ("闲置", ["进度灯跑马、拉杆球微光；邻居只留柜体"])],
}


def notes(x, y, w, h, key, col):
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="{col}" stroke-width="2.5"/>',
         text(x + 24, y + 46, f"{key} 版 · {'熔合炉' if key == 'A' else '合成机'}", 28, col, 900)]
    yy = y + 92
    for lab, lines in NOTES[key]:
        o.append(f'<rect x="{x+24}" y="{yy-20}" width="5" height="{26*len(lines)}" rx="2" fill="{col}"/>')
        o.append(text(x + 40, yy, lab, 19, col, 900))
        for i, ln in enumerate(lines):
            o.append(text(x + 150, yy + i * 26, ln, 18, "#FFFFFF", 700))
        yy += 26 * len(lines) + 18
    return "".join(o)


def common(x, y, w, h):
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>',
         text(x + 24, y + 46, "两版通用", 28, "#FFFFFF", 900)]
    rows = [("位置", ["回收站 +Z 侧，回收站和 Roll 部件区之间", "（卖件、合成都在部件区旁边，顺手）", "具体坐标进 Studio 先出白模再定"]),
            ("主色", ["品红粉 FF5EC8：三家店已用 绿 / 金 / 紫，", "粉色不撞色；白身 + 石墨底 / 顶同一家族"]),
            ("交互", ["E「合成」→ 合成页（U-G4 B 版一键清单）", "头顶提示牌「合成台 · 5 合 1」，靠近才显示"]),
            ("灯光", ["点光源 ≤ 2，发光靠 Neon 条和粒子"]),
            ("待定", ["演出时长、是否要等演出播完才能再合成", "（归逻辑；美术按 1.2 s 一次做）"])]
    yy = y + 92
    for lab, lines in rows:
        o.append(text(x + 24, yy, lab, 19, PINK, 900))
        for i, ln in enumerate(lines):
            o.append(text(x + 120, yy + i * 26, ln, 18, "#FFFFFF", 700))
        yy += 26 * len(lines) + 16
    return "".join(o)


def defs():
    return S.defs() + f"""
<linearGradient id="beamPink" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="{PINK}" stop-opacity="0.4"/><stop offset="1" stop-color="{PINK}" stop-opacity="0"/></linearGradient>
<linearGradient id="rainbowH" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#FF5E7A"/><stop offset="0.25" stop-color="#FFD84A"/><stop offset="0.5" stop-color="#5CFF9A"/><stop offset="0.75" stop-color="#4FD8FF"/><stop offset="1" stop-color="#C46BFF"/></linearGradient>
"""


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>']
    body.append(text(32, 64, "A-G7 · 合成台", 42, "#FFFFFF", 900))
    body.append(pill(330, 30, 120, 46, "#FFFFFF", None, 0, 1, 23) + text(390, 62, "A / B", 24, "#16162A", 900, "middle"))
    body.append(text(476, 62, "M2 原画 · 火箭套装 5 合 1 的场景物件 · 回收站旁边 · 风格同 A-C4 家园店铺", 19, C["sub"], 600))
    hw = (2400 - 56 - 20) / 2
    body.append(scene(28, 92, hw, 740, "A 版 · 熔合炉", "圆台 + 5 个投料座 + 中央玻璃舱：「5 件合成 1 件」一眼看懂，和三家店一个家族", station_a))
    body.append(scene(28 + hw + 20, 92, hw, 740, "B 版 · 合成机", "立柜 + 顶部漏斗 + 观察窗 + 出件口 + 拉杆：更像一台机器，占地更小", station_b))
    nw = (2400 - 56 - 40) / 3
    body.append(notes(28, 848, nw, 420, "A", PINK))
    body.append(notes(28 + nw + 20, 848, nw, 420, "B", "#FF9AD6"))
    body.append(common(28 + 2 * (nw + 20), 848, nw, 420))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / "rocket_sets" / "A-G7_合成台_AB版.png"
    svg = build()
    (pathlib.Path(__file__).parent / "A-G7_合成台_AB版.html").write_text(svg, encoding="utf-8")
    render(svg, W, H, str(out))
    print(out)
