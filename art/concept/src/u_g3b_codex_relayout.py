"""U-G3b · 图鉴 ROCKETS 页重排 · 版式（12-14，制作人实测反馈：9 列 × 3 行小格子挤在中间、左右大片空白、火箭太小，LIMITED 行又宽又空）。
原因：现在 ROCKETS 页放在 Pages.split 左 60% 栏里，整张 956 × 612 的表按高度缩，PC 上只剩约 0.6 倍。
两版都让 ROCKETS 页占满整块面板（右边进度栏挪到底栏，和 U-G3 原版式一样），原厂 / 星球套装分组，闪光 / 超级闪光不再各占一行：
  A 一排 9 张大卡 + 顶部 NORMAL / SHINY / SUPER 切换（27 格 → 9 格），LIMITED 收进底栏；
  B 两排分组（原厂 4 + LIMITED / 星球 5），卡内左边整箭、右边三个变体角标（一张卡看全三种）。
每版 PC（1920 × 1080，面板 1114 × 843）+ Galaxy A06 横屏（705 × 338 GUI 点）。示例：已有 全高级（原版、闪光）、全精英、赤沙；传说 / 土星 / 天王星 / 海王星未解锁。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ul_kit import *  # noqa: E402,F403
from ul_kit import (ALL, TIER, PAGE, card, rocket, defs, stars_bg, OUT_DIR, screen, world_bg, hud, page, sheet_header,  # noqa: E402
                    glass, rlabel, T, pill, vicon, lock_icon, text, render, C)

W, H = 2400, 2260
COLS = ["adv", "elite", "epic", "leg", "mars", "jupiter", "saturn", "uranus", "neptune"]
NAME = {"adv": "ADV.", "elite": "ELITE", "epic": "EPIC", "leg": "LEGEND", "mars": "MARS", "jupiter": "JUPITER", "saturn": "SATURN",
        "uranus": "URANUS", "neptune": "NEPTUNE", "kun": "STAR KUN"}
VARS = ["normal", "shiny", "super"]
OWN = {("adv", "normal"), ("adv", "shiny"), ("elite", "normal"), ("mars", "normal")}
LOCK = {"leg": "SATURN", "saturn": "SATURN", "uranus": "URANUS", "neptune": "NEPTUNE"}
COND = {"normal": "4 PARTS", "shiny": "4 SHINY", "super": "4 SUPER"}
VLAB = {"normal": "NORMAL", "shiny": "SHINY", "super": "SUPER"}
FAC_BG, PLA_BG, LIM_BG = "#1E2A5A", "#3A1F4E", "#0E3A3A"
GOLD, RB = "#FFD84A", "url(#rainbowH)"


def state_of(key, var):
    if key in LOCK:
        return "lock"
    return "own" if (key, var) in OWN else "dim"


def best_var(key):
    for v in ("super", "shiny", "normal"):
        if (key, v) in OWN:
            return v
    return "normal"


def tabs(x, y, s=1.0, active="ROCKETS"):
    o = []
    for i, lab in enumerate(("ROCKETS", "ROBOTS", "PLANETS")):
        w, h = 150 * s, 38 * s
        bx = x + i * (w + 8 * s)
        on = lab == active
        o.append(pill(bx, y, w, h, "#2B3570" if on else "#151A3C", GOLD if on else "#3A4380", 3 * s if on else 2 * s)
                 + T(bx + w / 2, y + h * 0.68, lab, 17 * s, "#FFFFFF" if on else "#8A93C8", 900, "middle", stroke="#16162A" if on else None, sw=3 * s))
    return "".join(o)


def toggle(x, y, s=1.0, active="normal", counts=(4, 1, 0)):
    """A：变体切换（分段按钮）。"""
    o = []
    w, h = 158 * s, 40 * s
    o.append(pill(x - 4 * s, y - 4 * s, 3 * w + 8 * s, h + 8 * s, "#0B0E26", "#3A4380", 2 * s))
    for i, v in enumerate(VARS):
        bx = x + i * w
        on = v == active
        fill = {"normal": "#3B4A9A", "shiny": "url(#goldTag)", "super": RB}[v] if on else "#141836"
        o.append(pill(bx + 2 * s, y, w - 4 * s, h, fill, "#16162A" if on else None, 3 * s))
        dot = {"normal": "#C9D2FF", "shiny": GOLD, "super": "#FF8AD8"}[v]
        o.append(f'<circle cx="{bx+20*s:.1f}" cy="{y+h/2:.1f}" r="{6*s:.1f}" fill="{dot}" stroke="#16162A" stroke-width="{2*s:.1f}"/>'
                 + T(bx + 32 * s, y + h * 0.68, VLAB[v], 16 * s, "#FFFFFF" if on else "#8A93C8", 900, stroke="#16162A" if on else None, sw=3 * s)
                 + T(bx + w - 14 * s, y + h * 0.68, f"{counts[i]}/9", 15 * s, "#FFFFFF" if on else "#6E76A8", 900, "end"))
    return "".join(o)


def group_band(x, y, w, h, title, bg, col, s=1.0, sub=None):
    o = [f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{12*s:.1f}" fill="{bg}" opacity="0.85"/>',
         f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{4*s:.1f}" rx="{2*s:.1f}" fill="{col}"/>',
         T(x + 12 * s, y + 24 * s, title, 15 * s, col, 900)]
    if sub:
        o.append(T(x + w - 12 * s, y + 24 * s, sub, 13 * s, "#A5ADD6", 800, "end"))
    return "".join(o)


def pips(cx, y, key, s=1.0):
    """A：卡下三颗变体小点（亮 = 已收集），一眼看出这一套三种变体的进度。"""
    o = []
    for i, v in enumerate(VARS):
        px = cx + (i - 1) * 18 * s
        got = (key, v) in OWN
        col = {"normal": "#C9D2FF", "shiny": GOLD, "super": "#FF8AD8"}[v]
        o.append(f'<circle cx="{px:.1f}" cy="{y:.1f}" r="{6*s:.1f}" fill="{col if got else "#1A1F48"}" stroke="{"#16162A" if got else "#4A5290"}" stroke-width="{2*s:.1f}"/>')
    return "".join(o)


def a_card(x, y, w, h, key, var, s=1.0, short=False):
    st = state_of(key, var)
    sub = (LOCK[key] if short else f"REACH {LOCK[key]}") if st == "lock" else COND[var]
    return card(x, y, w, h, key, var, st, sub=sub, label=NAME[key], en=True)


def b_card(x, y, w, h, key, s=1.0, limited=False):
    """B：卡内左边整箭（最高已收集的变体；一种都没有 = 剪影），右边三个变体角标（✓ 已收集 / 条件 / 锁）。"""
    lock = key in LOCK
    v = best_var(key)
    st = "lock" if lock else ("own" if (key, v) in OWN else "dim")
    lvl = ALL[key][3]
    tc = TIER[lvl][3]
    o = [f'<rect x="{x:.1f}" y="{y+4*s:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{16*s:.1f}" fill="#16162A"/>',
         f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{16*s:.1f}" fill="{LIM_BG if limited else "#141836"}" '
         f'stroke="{tc}" stroke-width="{3*s:.1f}" stroke-opacity="{0.9 if st == "own" else 0.45}"{" stroke-dasharray=\"8 6\"" if lock else ""}/>']
    lw = w * 0.6
    o.append(card(x + 5 * s, y + 5 * s, lw, h - 10 * s, key, v, st, sub=(f"REACH {LOCK[key]}" if lock else "4 PARTS"), label=NAME[key], en=True))
    # 右栏：三个变体
    rx, rw = x + lw + 12 * s, w - lw - 18 * s
    bh = min(34 * s, (h - 24 * s) / 3 - 6 * s)
    for i, vv in enumerate(VARS):
        by = y + 12 * s + i * (bh + (h - 24 * s - 3 * bh) / 2)
        got = (key, vv) in OWN
        col = {"normal": "#C9D2FF", "shiny": GOLD, "super": "#FF8AD8"}[vv]
        fill = ({"normal": "#3B4A9A", "shiny": "url(#goldTag)", "super": RB}[vv]) if got else "#10142E"
        o.append(pill(rx, by, rw, bh, fill, "#16162A" if got else "#3A4380", 2.5 * s))
        fs = max(8, min(13 * s, bh * 0.4))
        gr = bh * 0.3
        gx, gyy = rx + bh * 0.45, by + bh / 2
        # 变体宝石：NORMAL 蓝白 / SHINY 金 / SUPER 彩虹（图例见说明），右边 ✓ 或条件
        o.append(f'<circle cx="{gx:.1f}" cy="{gyy:.1f}" r="{gr:.1f}" fill="{({"normal": "#C9D2FF", "shiny": GOLD, "super": RB}[vv]) if (got or not lock) else "#2A3060"}" '
                 f'stroke="#16162A" stroke-width="{1.8*s:.1f}" opacity="{1 if got else 0.55}"/>')
        tx = gx + gr + 5 * s
        if lock:
            o.append(lock_icon(tx + (rx + rw - tx) / 2, gyy, 0.36 * s))
        elif got:
            o.append(f'<circle cx="{rx+rw-bh*0.42:.1f}" cy="{gyy:.1f}" r="{bh*0.3:.1f}" fill="#2FD36B" stroke="#16162A" stroke-width="{2*s:.1f}"/>'
                     + f'<path d="M{rx+rw-bh*0.55:.1f},{gyy:.1f} l{bh*0.1:.1f},{bh*0.11:.1f} l{bh*0.2:.1f},{-bh*0.2:.1f}" fill="none" stroke="#FFFFFF" stroke-width="{2.2*s:.1f}" stroke-linecap="round"/>')
        elif rw > 60:
            o.append(T(tx, gyy + fs * 0.36, ({"normal": "4 PARTS", "shiny": "4 SHINY", "super": "4 SUPER"}[vv]) if not limited else "EVENT", fs, "#8A93C8", 800))
    return "".join(o)


def foot(x, y, w, s=1.0, limited_in=False):
    """底栏：书 + 4 / 27 + 进度条（25 / 50 / 75 / 100% 礼物节点）+ 当前加成；A 版把 LIMITED 收进右端。"""
    h = 56 * s
    o = [pill(x, y, w, h, "#0B0E26", "#2A3170", 2 * s, 0.9), vicon("book", x + 30 * s, y + h / 2, 34 * s),
         rlabel(x + 56 * s, y + h * 0.68, "4 / 27", 24 * s, "#FFFFFF", "start")]
    bx, bw = x + 150 * s, w - (480 if limited_in else 290) * s
    o.append(pill(bx, y + h / 2 - 6 * s, bw, 12 * s, "#1A1F48", None, 0) + pill(bx, y + h / 2 - 6 * s, bw * 4 / 27, 12 * s, "#5CE1FF", None, 0))
    for i, (p, lab) in enumerate(((0.25, "+3%"), (0.5, "+6%"), (0.75, "+10%"), (1.0, "+15%"))):
        gx = bx + bw * p
        o.append(f'<rect x="{gx-9*s:.1f}" y="{y+h/2-11*s:.1f}" width="{18*s:.1f}" height="{18*s:.1f}" rx="{4*s:.1f}" fill="#FF5E7A" stroke="#16162A" stroke-width="{2*s:.1f}"/>'
                 + T(gx, y + h - 3 * s, lab, 10 * s, "#A5ADD6", 800, "middle"))
    o.append(T(bx + bw + 16 * s, y + h * 0.66, "+0%", 18 * s, GOLD, 900, stroke="#16162A", sw=3 * s))
    if limited_in:
        lx = x + w - 250 * s
        o.append(f'<rect x="{lx:.1f}" y="{y+5*s:.1f}" width="{244*s:.1f}" height="{h-10*s:.1f}" rx="{12*s:.1f}" fill="{LIM_BG}" stroke="#3FE0C8" stroke-width="{2*s:.1f}"/>'
                 + pill(lx + 8 * s, y + 13 * s, 70 * s, 18 * s, "#3FE0C8", None, 0) + T(lx + 43 * s, y + 26 * s, "LIMITED", 11 * s, "#0E3A3A", 900, "middle")
                 + T(lx + 8 * s, y + h - 12 * s, "STAR KUN 0/3", 13 * s, "#BFFFF2", 900))
        for i in range(3):
            o.append(f'<g opacity="0.85">{card(lx + 120 * s + i * 40 * s, y + 7 * s, 36 * s, h - 14 * s, "kun", VARS[i], "dim", sub="", name=False)}</g>')
    return "".join(o)


# ---------------------------------------------------------------- PC（面板 1114 × 843）
def pc_page(ver):
    o = [world_bg(), hud(), page("INDEX", "Collect full sets to light up cards")]
    px, py, pw, ph = PAGE
    x0, cw = px + 20, pw - 40
    o.append(tabs(x0, py + 62))
    if ver == "A":
        o.append(toggle(px + pw - 40 - 474, py + 62))
        gy = py + 116
        cwid = (cw - 26 - 7 * 10) / 9
        o.append(group_band(x0 - 4, gy, 4 * cwid + 3 * 10 + 8, 36, "FACTORY", FAC_BG, "#8FB6FF", sub="ADV. → LEGEND"))
        o.append(group_band(x0 + 4 * cwid + 3 * 10 + 26 - 4, gy, 5 * cwid + 4 * 10 + 8, 36, "PLANET SETS", PLA_BG, "#FF9A6A", sub="MARS → NEPTUNE"))
        ch = 530
        for i, key in enumerate(COLS):
            x = x0 + i * (cwid + 10) + (26 if i >= 4 else 0)
            o.append(a_card(x, gy + 48, cwid, ch, key, "normal"))
            o.append(pips(x + cwid / 2, gy + 48 + ch + 22, key))
        o.append(foot(x0, py + ph - 84, cw, limited_in=True))
    else:
        lab_w = 34
        gx0 = x0 + lab_w + 8
        cwid = (cw - lab_w - 8 - 4 * 14 - 18) / 5
        rh = (ph - 62 - 46 - 84 - 30) / 2
        for r, (title, bg, col, keys) in enumerate((("FACTORY", FAC_BG, "#8FB6FF", COLS[:4]), ("PLANET SETS", PLA_BG, "#FF9A6A", COLS[4:]))):
            ry = py + 116 + r * (rh + 14)
            o.append(f'<rect x="{x0-4}" y="{ry-6:.1f}" width="{cw+8}" height="{rh+12:.1f}" rx="16" fill="{bg}" opacity="0.6"/>'
                     f'<rect x="{x0-4}" y="{ry-6:.1f}" width="6" height="{rh+12:.1f}" rx="3" fill="{col}"/>'
                     f'<text x="{x0+lab_w/2+2:.1f}" y="{ry+rh/2:.1f}" font-family="Arial Black" font-size="16" font-weight="900" fill="{col}" text-anchor="middle" '
                     f'transform="rotate(-90 {x0+lab_w/2+2:.1f} {ry+rh/2:.1f})" dominant-baseline="middle">{title}</text>')
            for i, key in enumerate(keys):
                o.append(b_card(gx0 + i * (cwid + 14), ry, cwid, rh, key))
            if r == 0:  # LIMITED：原厂那排第 5 格，单独青色框，不算进度
                lx = gx0 + 4 * (cwid + 14) + 18
                o.append(f'<line x1="{lx-16:.1f}" y1="{ry+6:.1f}" x2="{lx-16:.1f}" y2="{ry+rh-6:.1f}" stroke="#3FE0C8" stroke-width="2" stroke-dasharray="6 5"/>')
                o.append(b_card(lx, ry, cwid, rh, "kun", limited=True))
                o.append(pill(lx + 8, ry + rh - 4, cwid - 16, 22, "#3FE0C8", "#16162A", 2.5) + T(lx + cwid / 2, ry + rh + 11, "LIMITED · NOT COUNTED", 11, "#0E3A3A", 900, "middle"))
        o.append(foot(x0, py + ph - 84, cw))
    return "".join(o)


# ---------------------------------------------------------------- A06（705 × 338 GUI 点）
PW, PH, TOP = 705, 338, 58


def phone_page(ver):
    o = [f'<rect width="{PW}" height="{PH}" fill="#2A2560"/>', stars_bg(PW, PH, 40, 4),
         f'<rect width="{PW}" height="{TOP}" fill="#000" opacity="0.35"/>',
         '<rect x="14" y="14" width="30" height="30" rx="8" fill="#FFFFFF" opacity="0.6"/><rect x="52" y="14" width="30" height="30" rx="8" fill="#FFFFFF" opacity="0.6"/>']
    px, py, pw, ph = 8, TOP + 4, PW - 16, PH - TOP - 8
    o.append(glass(px, py, pw, ph, close=True, r=14, op=0.97) + rlabel(px + 12, py + 24, "INDEX", 18, anchor="start"))
    x0, cw = px + 10, pw - 20
    s = 0.5
    if ver == "A":
        o.append(tabs(px + 92, py + 7, 0.52))
        o.append(toggle(px + pw - 300, py + 7, 0.5))
        gy = py + 34
        cwid = (cw - 14 - 8 * 5) / 9
        o.append(group_band(x0 - 2, gy, 4 * cwid + 3 * 5 + 4, 18, "FACTORY", FAC_BG, "#8FB6FF", s=0.62))
        o.append(group_band(x0 + 4 * cwid + 15 + 14 - 2, gy, 5 * cwid + 20 + 4, 18, "PLANET SETS", PLA_BG, "#FF9A6A", s=0.62))
        ch = ph - 34 - 24 - 48
        for i, key in enumerate(COLS):
            x = x0 + i * (cwid + 5) + (14 if i >= 4 else 0)
            o.append(a_card(x, gy + 24, cwid, ch - 14, key, "normal", short=True))
            o.append(pips(x + cwid / 2, gy + 24 + ch - 4, key, 0.55))
        o.append(foot(x0, py + ph - 36, cw, s=0.56, limited_in=True))
    else:
        o.append(tabs(px + 92, py + 7, 0.52))
        o.append(T(px + pw - 60, py + 22, "4 / 27  ·  +0%", 13, "#FFFFFF", 900, "end", stroke="#16162A", sw=2.5))
        lab_w = 16
        gx0 = x0 + lab_w + 4
        cwid = (cw - lab_w - 4 - 4 * 6 - 10) / 5
        rh = (ph - 36 - 14) / 2
        for r, (title, bg, col, keys) in enumerate((("FACTORY", FAC_BG, "#8FB6FF", COLS[:4]), ("PLANETS", PLA_BG, "#FF9A6A", COLS[4:]))):
            ry = py + 34 + r * (rh + 6)
            o.append(f'<rect x="{x0-2}" y="{ry-2:.1f}" width="{cw+4}" height="{rh+4:.1f}" rx="9" fill="{bg}" opacity="0.6"/>'
                     f'<text x="{x0+lab_w/2:.1f}" y="{ry+rh/2:.1f}" font-family="Arial Black" font-size="9" fill="{col}" text-anchor="middle" '
                     f'transform="rotate(-90 {x0+lab_w/2:.1f} {ry+rh/2:.1f})" dominant-baseline="middle">{title}</text>')
            for i, key in enumerate(keys):
                o.append(b_card(gx0 + i * (cwid + 6), ry, cwid, rh, key, s=0.5))
            if r == 0:
                lx = gx0 + 4 * (cwid + 6) + 10
                o.append(b_card(lx, ry, cwid, rh, "kun", s=0.5, limited=True))
                o.append(pill(lx + 6, ry + rh - 6, cwid - 12, 12, "#3FE0C8", "#16162A", 1.5) + T(lx + cwid / 2, ry + rh + 3, "LIMITED", 8, "#0E3A3A", 900, "middle"))
    return "".join(o)


def pc_crop(x, y, sc, body, label):
    """PC 画面只截面板那一块（四周留 20），放大看清。"""
    px, py, pw, ph = PAGE
    m = 20
    w, h = (pw + 2 * m) * sc, (ph + 2 * m) * sc
    cid = f"pc{int(x)}_{int(y)}"
    return (f'<rect x="{x-8}" y="{y-8}" width="{w+16:.1f}" height="{h+16:.1f}" rx="18" fill="#05040F" stroke="#3B3580" stroke-width="3"/>'
            f'<clipPath id="{cid}"><rect x="{x}" y="{y}" width="{w:.1f}" height="{h:.1f}" rx="10"/></clipPath>'
            f'<g clip-path="url(#{cid})"><g transform="translate({x - (px - m) * sc:.1f} {y - (py - m) * sc:.1f}) scale({sc})">{body}</g></g>'
            + text(x, y - 18, label, 18, C["sub"], 700))


def phone_screen(x, y, sc, body, label):
    w, h = PW * sc, PH * sc
    cid = f"ph{int(x)}_{int(y)}"
    return (f'<rect x="{x-10}" y="{y-10}" width="{w+20:.1f}" height="{h+20:.1f}" rx="26" fill="#05040F" stroke="#3B3580" stroke-width="3"/>'
            f'<clipPath id="{cid}"><rect x="{x}" y="{y}" width="{w:.1f}" height="{h:.1f}" rx="14"/></clipPath>'
            f'<g clip-path="url(#{cid})"><g transform="translate({x} {y}) scale({sc})">{body}</g></g>'
            + text(x, y - 18, label, 18, C["sub"], 700))


def spec_block(x, y, title, lines, col):
    o = [text(x, y, title, 22, "#FFFFFF", 900)]
    for i, ln in enumerate(lines):
        o.append(f'<circle cx="{x+6}" cy="{y+34+i*27}" r="4" fill="{col}"/>' + text(x + 18, y + 40 + i * 27, ln, 16, "#E6E3FF", 600))
    return "".join(o)


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B26"/>', stars_bg(W, H, 140, 5)]
    body.append(sheet_header(W, "U-G3b", "图鉴 ROCKETS 页重排",
                             "制作人 12-14 实测：9 × 3 小格子挤在中间、两边空、火箭太小，LIMITED 行宽而空。两版都占满面板（进度挪到底栏），原厂 / 星球分组，变体不再各占一行",
                             "12-14 美术 · 示例：已有 全高级（原版 + 闪光）、全精英、赤沙"))
    sc = 0.92
    body.append(pill(40, 136, 64, 40, "#FFC53D", None, 0) + text(72, 165, "A", 28, "#16162A", 900, "middle")
                + text(118, 166, "一排 9 张大卡 + 顶部 NORMAL / SHINY / SUPER 切换：格子 27 → 9，卡高约 6 倍；卡下三颗小点 = 这一套三种变体收了几种；LIMITED 收进底栏", 24, "#FFFFFF", 900))
    body.append(pc_crop(40, 222, sc, pc_page("A"), "PC 1920 × 1080 只截面板（按 92%）· 面板 1114 × 843 · 卡 108 × 530（现在约 57 × 82）"))
    body.append(phone_screen(1150, 222, 1.58, phone_page("A"), "A06 横屏 705 × 338（按 158%）· 卡约 69 × 152，一屏看全不用滚"))
    by = 1110
    body.append(pill(40, by, 64, 40, "#5CE1FF", None, 0) + text(72, by + 29, "B", 28, "#16162A", 900, "middle")
                + text(118, by + 30, "两排分组：上排原厂 4 + LIMITED（青色框、不算进度），下排星球 5；卡内左整箭、右三个变体角标，一张卡看全三种", 24, "#FFFFFF", 900))
    body.append(pc_crop(40, by + 86, sc, pc_page("B"), "PC 只截面板 · 卡 186 × 300（整箭约 250 高）；宝石 = 变体（蓝白原版 / 金闪光 / 彩虹超级闪光）"))
    body.append(phone_screen(1150, by + 86, 1.58, phone_page("B"), "A06 · 两排一屏放下；进度只留标题右边一行字（底栏省掉）"))
    sy = 2060
    body.append(spec_block(40, sy, "A 要点", ["火箭最大的一版之一，PC / A06 都一屏看全，不用滚",
                                              "切换按钮上写每种变体收了几张（4/9、1/9、0/9）",
                                              "代价：要点一下才看得到闪光 / 超级闪光那一面",
                                              "锁定列照旧虚线框 + 锁 + REACH 星球"], "#FFC53D"))
    body.append(spec_block(820, sy, "B 要点", ["不用切换：9 张卡 × 3 个角标 = 27 个状态全在一屏",
                                               "分组最清楚（两排各一组，竖排组名 + 底色）",
                                               "卡里的整箭 = 收到的最高变体（闪光就金光）",
                                               "A06 上卡小一些（约 72 × 120），底栏进度要省成一行字"], "#5CE1FF"))
    body.append(spec_block(1600, sy, "两版共用 · 待制作人定", ["ROCKETS 页不再用左右分栏（右栏进度挪到底栏），逻辑要改 IndexView",
                                                         "列头 = 卡上名字（ADV. … NEPTUNE），组带标 FACTORY / PLANET SETS",
                                                         "点卡照旧弹 SetUI.detail（4 个部位有没有）",
                                                         "建议 A：卡最大、两种屏都不挤；要一眼看全三种就选 B"], "#7CF29A"))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    out = OUT_DIR / "U-G3b_图鉴火箭页重排_版式.png"
    render(build(), W, H, str(out))
    print(out)
