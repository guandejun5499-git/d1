"""U-H1 手机横屏 HUD 统一整理（12-13）：草图（分区）+ 版式（A06 / iPhone 7 / iPhone 17 Pro 横屏，现状 vs 新版）。
坐标单位 = Roblox GUI 点（UDim2 offset）。现状按代码取值（WorkshopView / StarMap / Notice / FirstFlight / SetUI），
Roblox 顶栏按 58 点、iPhone 17 Pro 左右安全区 62、底部 21 估，逻辑出 hud_landscape_inventory.md 后再对。
游戏里的字用英文，图外说明用中文。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ui_kit import *  # noqa: F401,F403
from ui_kit import tile, vicon, reddot, rlabel, T, OUT, FONT_EN, MUTED, INK, defs_ui  # noqa: E402
from common import text, render, C, esc  # noqa: E402

OUT_DIR = pathlib.Path(__file__).resolve().parents[1] / "rocket_sets"
TOPBAR = 58
# 名字, 屏宽, 屏高, 左安全区, 右安全区, 底安全区
DEVS = [("Galaxy A06", 705, 338, 0, 0, 0), ("iPhone 7", 666, 374, 0, 0, 0), ("iPhone 17 Pro", 874, 402, 62, 62, 21)]
VER = "v0.3"
RED, CYAN, GREEN, GOLD = "#FF4D6A", "#5CE1FF", "#3BD85C", "#FFC53D"
NAVY, NAVY2 = "#141A3A", "#1E2650"
TILES = [("INDEX", "blue", "book"), ("ROBOTS", "orange", "bot"), ("PARTS", "yellow", "bag"), ("SHOP", "pink", "basket")]


def g(d):
    """GUI 区域：x0, y0, 宽, 高"""
    name, w, h, l, r, b = d
    return l, TOPBAR, w - l - r, h - TOPBAR - b


# ---------------------------------------------------------------- 世界背景 + Roblox 自带控件
def world(w, h):
    o = [f'<linearGradient id="skyG" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2A1E6E"/><stop offset="0.55" stop-color="#4A3A9A"/>'
         f'<stop offset="0.56" stop-color="#C9CBE8"/><stop offset="1" stop-color="#9EA3CC"/></linearGradient>',
         f'<rect width="{w}" height="{h}" fill="url(#skyG)"/>']
    for i in range(26):
        x, y = (i * 137) % w, (i * 53) % int(h * 0.5)
        o.append(f'<circle cx="{x}" cy="{y}" r="{1 + i % 2}" fill="#FFFFFF" opacity="0.6"/>')
    # 地面网格感 + 远处的发射塔剪影
    o.append(f'<rect x="{w*0.62:.0f}" y="{h*0.18:.0f}" width="14" height="{h*0.38:.0f}" fill="#E8E9F6" opacity="0.55"/>')
    o.append(f'<rect x="{w*0.22:.0f}" y="{h*0.26:.0f}" width="10" height="{h*0.30:.0f}" fill="#E8E9F6" opacity="0.4"/>')
    # 角色（中间偏下）
    cx, cy = w * 0.5, h * 0.62
    o.append(f'<g opacity="0.95"><rect x="{cx-11:.0f}" y="{cy-40:.0f}" width="22" height="20" rx="4" fill="#1A1A22"/>'
             f'<rect x="{cx-14:.0f}" y="{cy-19:.0f}" width="28" height="30" rx="3" fill="#1A1A22"/>'
             f'<rect x="{cx-12:.0f}" y="{cy+11:.0f}" width="10" height="24" fill="#2A3A8A"/><rect x="{cx+2:.0f}" y="{cy+11:.0f}" width="10" height="24" fill="#2A3A8A"/></g>')
    return "".join(o)


def roblox(d, zones=False):
    name, w, h, l, r, b = d
    o = [f'<rect width="{w}" height="{TOPBAR}" fill="#000000" opacity="0.18"/>']
    for i in range(2):
        x = l + 10 + i * 52
        o.append(f'<rect x="{x}" y="9" width="42" height="40" rx="12" fill="#1B1B22" opacity="0.75"/>'
                 f'<rect x="{x+13}" y="21" width="16" height="16" rx="3" fill="none" stroke="#FFFFFF" stroke-width="3"/>')
    x0, y0, gw, gh = g(d)
    # 摇杆（经典样式示意）+ 跳跃键
    jx, jy = w - r - 62, h - b - 58
    o.append(f'<circle cx="{x0+96}" cy="{y0+gh-82}" r="50" fill="#FFFFFF" opacity="0.10" stroke="#FFFFFF" stroke-opacity="0.35" stroke-width="2"/>'
             f'<circle cx="{x0+96}" cy="{y0+gh-82}" r="20" fill="#FFFFFF" opacity="0.28"/>')
    o.append(f'<circle cx="{jx}" cy="{jy}" r="36" fill="#000000" opacity="0.35" stroke="#FFFFFF" stroke-opacity="0.55" stroke-width="2.5"/>'
             f'<path d="M{jx-13},{jy+6} L{jx},{jy-9} L{jx+13},{jy+6}" fill="none" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>')
    if zones:
        zw, zh = gw * 0.4, gh * 2 / 3
        o.append(f'<rect x="{x0}" y="{y0+gh-zh:.0f}" width="{zw:.0f}" height="{zh:.0f}" fill="#FFFFFF" opacity="0.07" stroke="#FFFFFF" stroke-opacity="0.5" '
                 f'stroke-width="2" stroke-dasharray="8 6"/>')
        o.append(text(x0 + 8, y0 + gh - zh + 18, "摇杆区", 14, "#FFFFFF", 800, extra=' opacity="0.8"'))
    if l:
        o.append(f'<rect x="0" y="0" width="{l}" height="{h}" fill="#000000" opacity="0.55"/><rect x="{w-r}" y="0" width="{r}" height="{h}" fill="#000000" opacity="0.55"/>'
                 f'<rect x="{l+w*0.32:.0f}" y="{h-b+8}" width="{w*0.25:.0f}" height="5" rx="2.5" fill="#FFFFFF" opacity="0.7"/>')
    return "".join(o)


# ---------------------------------------------------------------- HUD 控件（GUI 坐标，外面套 translate(x0, y0)）
def panel(x, y, w, h, r=12, fill=NAVY, op=0.92, sw=3):
    return (f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r}" fill="{fill}" opacity="{op}" stroke="{OUT}" stroke-width="{sw}"/>'
            f'<rect x="{x+2:.1f}" y="{y+2:.1f}" width="{w-4:.1f}" height="{h*0.42:.1f}" rx="{r-2}" fill="#FFFFFF" opacity="0.06"/>')


def en(x, y, s, size, fill=INK, anchor="start", stroke=True):
    ex = f' stroke="{OUT}" stroke-width="{size*0.2:.1f}" paint-order="stroke" stroke-linejoin="round"' if stroke else ""
    return (f'<text x="{x:.1f}" y="{y:.1f}" font-family="{FONT_EN}" font-size="{size:.1f}" font-weight="900" fill="{fill}" '
            f'text-anchor="{anchor}"{ex}>{esc(s)}</text>')


def star_card(x, y, w, h, title, line, dot=True):
    k = h / 84
    ic = h * 0.72
    o = [panel(x, y, w, h, r=14 * k + 2),
         f'<circle cx="{x+8+ic/2:.1f}" cy="{y+h/2:.1f}" r="{ic/2:.1f}" fill="#3A2E8A" stroke="{OUT}" stroke-width="2.5"/>',
         vicon("planet", x + 8 + ic / 2, y + h / 2, ic * 0.8),
         en(x + 16 + ic, y + h * 0.40, "STAR MAP", title)]
    bx, by, bw = x + 16 + ic, y + h * 0.52, w - ic - 30
    o.append(f'<rect x="{bx:.1f}" y="{by:.1f}" width="{bw:.1f}" height="{max(4, 7*k):.1f}" rx="3" fill="#0A0E24"/>'
             f'<rect x="{bx:.1f}" y="{by:.1f}" width="{bw*0.22:.1f}" height="{max(4, 7*k):.1f}" rx="3" fill="{CYAN}"/>')
    o.append(en(bx, y + h * 0.88, "Δv 285/1,350 → SATURN", line, "#DDE3FF", stroke=False))
    if dot:
        o.append(reddot(x + w - 4, y + 4))
    return "".join(o)


def coins(x, y, w, h, val="12.4K"):
    r = h / 2
    return "".join([panel(x, y, w, h, r=r, op=0.9),
                    vicon("coin", x + r + 2, y + r, h * 0.82),
                    en(x + h * 1.05 + 4, y + h * 0.7, val, h * 0.52, GOLD),
                    f'<circle cx="{x+w-r:.1f}" cy="{y+r:.1f}" r="{r*0.86:.1f}" fill="{GREEN}" stroke="{OUT}" stroke-width="3"/>',
                    vicon("plus", x + w - r, y + r, h * 0.62)])


def boost(x, y, s):
    return (f'<rect x="{x:.1f}" y="{y:.1f}" width="{s}" height="{s}" rx="{s*0.22:.1f}" fill="{NAVY}" stroke="{GREEN}" stroke-width="3"/>'
            + vicon("potion", x + s / 2, y + s / 2, s * 0.8) + en(x + s / 2, y + s + 13, "4:59", 13, anchor="middle"))


def neighbors(x, y, w, h, size):
    return (f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{h/2:.1f}" fill="#1E2650" stroke="{OUT}" stroke-width="2.5"/>'
            + en(x + w / 2 - size * 0.4, y + h / 2 + size * 0.36, "NEIGHBORS", size, "#FFFFFF", "middle", stroke=False)
            + en(x + w - h * 0.45, y + h / 2 + size * 0.36, "▾", size, "#9FF3FF", "middle", stroke=False))


def star_mini(x, y, w, h):
    """紧凑星图卡：图标 + STAR MAP + 进度条 + 「21% → SATURN」（Δv 数字点开看）"""
    ic = h * 0.74
    bx, bw = x + 14 + ic, w - ic - 24
    return "".join([panel(x, y, w, h, r=12),
                    f'<circle cx="{x+7+ic/2:.1f}" cy="{y+h/2:.1f}" r="{ic/2:.1f}" fill="#3A2E8A" stroke="{OUT}" stroke-width="2.5"/>',
                    vicon("planet", x + 7 + ic / 2, y + h / 2, ic * 0.8),
                    en(bx, y + 19, "STAR MAP", 15),
                    f'<rect x="{bx:.1f}" y="{y+25:.1f}" width="{bw:.1f}" height="5" rx="2.5" fill="#0A0E24"/>'
                    f'<rect x="{bx:.1f}" y="{y+25:.1f}" width="{bw*0.21:.1f}" height="5" rx="2.5" fill="{CYAN}"/>',
                    en(bx, y + 45, "21% → SATURN", 14, "#DDE3FF", stroke=False),
                    reddot(x + w - 4, y + 4)])


def notice(cx, y, w, h, s, size):
    return (f'<rect x="{cx-w/2:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{h/2:.1f}" fill="#0E1230" opacity="0.85" stroke="{OUT}" stroke-width="2.5"/>'
            + vicon("star", cx - w / 2 + h * 0.62, y + h / 2, h * 0.62)
            + en(cx - w / 2 + h * 1.1, y + h / 2 + size * 0.36, s, size, "#FFFFFF", stroke=False))


def chip(cx, by, sc):
    w, h = 440 * sc, 76 * sc
    x, y = cx - w / 2, by - h
    o = [panel(x, y, w, h, r=h / 2, op=0.92, sw=max(2, 4 * sc)),
         f'<circle cx="{x+h/2:.1f}" cy="{y+h/2:.1f}" r="{h*0.36:.1f}" fill="#C8502E" stroke="{OUT}" stroke-width="2"/>',
         en(x + h * 1.0, y + h * 0.45, "CHASING", 18 * sc, "#9FF3FF", stroke=False),
         en(x + h * 1.0, y + h * 0.84, "MARS", 26 * sc, "#FFFFFF", stroke=False)]
    for i in range(4):
        px = x + w * 0.52 + i * 40 * sc
        o.append(f'<rect x="{px:.1f}" y="{y+h*0.28:.1f}" width="{30*sc:.1f}" height="{30*sc:.1f}" rx="{6*sc:.1f}" '
                 f'fill="{"#FFC53D" if i == 0 else "#2A3060"}" stroke="{OUT}" stroke-width="1.5"/>')
    tx = x + w - 54 * sc
    o.append(f'<rect x="{tx-30*sc:.1f}" y="{y+h*0.26:.1f}" width="{66*sc:.1f}" height="{34*sc:.1f}" rx="{17*sc:.1f}" fill="#2A3060" stroke="{OUT}" stroke-width="1.5"/>'
             + en(tx + 3 * sc, y + h * 0.26 + 24 * sc, "1/4", 22 * sc, "#FFFFFF", "middle", stroke=False))
    return "".join(o)


def test_btn(x, y):
    return (f'<rect x="{x}" y="{y}" width="96" height="40" rx="20" fill="#2F8CFF" stroke="{OUT}" stroke-width="3" opacity="0.8"/>'
            + en(x + 48, y + 27, "TEST", 18, anchor="middle"))


def mark(x, y, n):
    return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="13" fill="{RED}" stroke="#FFFFFF" stroke-width="3"/>'
            + text(x, y + 5.5, str(n), 15, "#FFFFFF", 900, "middle"))


def warn_box(x, y, w, h):
    return f'<rect x="{x-3:.1f}" y="{y-3:.1f}" width="{w+6:.1f}" height="{h+6:.1f}" rx="10" fill="none" stroke="{RED}" stroke-width="3" stroke-dasharray="7 5"/>'


# ---------------------------------------------------------------- 现状 / 新版
def current(d):
    """按代码：磁贴 74 @ x14，中心 y = 36% + i × 100；星图卡矮屏 (98, 56) 282 × 84；金币 250 × 54；提示条 y 10 高 40；
    追套胶囊在 1400 × 800 缩放层（下限 0.4）。"""
    name, w, h, l, r, b = d
    x0, y0, gw, gh = g(d)
    o, marks, notes = [], [], []
    hud = []
    off = []
    for i, (lab, col, ic) in enumerate(TILES):
        cy = 0.36 * gh + i * 100
        hud.append(tile(14 + 37, cy, 74, ic, lab, col, dot=1 if i == 0 else None))
        if cy + 37 > gh:
            off.append(lab)
    hud.append(star_card(98, 56, 282, 84, 26, 14))
    hud.append(coins(gw - 14 - 250, 12, 250, 54))
    hud.append(boost(gw - 14 - 44, 74, 44))
    hud.append(neighbors(gw - 112, 4, 108, 28, 8))
    nw = 250
    hud.append(notice(gw / 2, 10, nw, 40, "UPDATED · TRY AGAIN", 17))
    sc = max(0.4, min(1, min(gw / 1400, gh / 800)))
    hud.append(chip(gw / 2, gh - 18 * sc, sc))
    hud.append(test_btn(14, gh - 54))
    o.append(f'<g transform="translate({x0} {y0})">{"".join(hud)}</g>')
    # 问题标记（屏幕坐标）
    marks.append(mark(x0 + 98 + 282 - 2, y0 + 48, 1))
    marks.append(mark(x0 + 14 + 74 + 4, y0 + 0.36 * gh + 100 - 30, 2))
    o.append(f'<g transform="translate({x0} {y0})">{warn_box(14, 0.36*gh+100-37, 74, 74)}</g>')
    if off:
        marks.append(mark(x0 + 30, y0 + gh - 8, 3))
    marks.append(mark(x0 + gw / 2 + 220 * sc + 10, y0 + gh - 60 * sc, 4))
    marks.append(mark(x0 + gw - 14 - 250 - 8, y0 + 14, 5))
    marks.append(mark(x0 + gw - 118, y0 + 8, 6))
    o += marks
    notes = dict(off=off, sc=sc, chip_px=26 * sc, coin_pct=250 / gw)
    return "".join(o), notes


TS, TGAP, TX = 40, 6, 6  # v0.3 左侧磁贴：边长、间距、左边距


def zone_y(gh):
    return gh / 3


def tiles_col(y0, zy):
    """左侧竖排磁贴（PC 同序：INDEX / ROBOTS / PARTS / SHOP 从上到下），返回 svg、和摇杆区重叠的高度、底边"""
    o, ov, warn = [], 0, []
    for i, (lab, col, ic) in enumerate(TILES):
        top = y0 + i * (TS + TGAP)
        o.append(tile(TX + TS / 2, top + TS / 2, TS, ic, None, col, dot=1 if i == 0 else None))
        o.append(en(TX + TS / 2, top + TS + 5, lab, 12, "#FFFFFF", "middle"))
        h = max(0, top + TS - max(top, zy))
        if h > 0:
            ov += h
            yy = max(top, zy)
            warn.append(f'<rect x="{TX-3}" y="{yy-1:.1f}" width="{TS+6}" height="{h+2:.1f}" rx="6" fill="{RED}" fill-opacity="0.22" '
                        f'stroke="{RED}" stroke-width="2.5" stroke-dasharray="6 4"/>')
    bottom = y0 + 3 * (TS + TGAP) + TS + 8
    return "".join(o), "".join(warn), ov, bottom


def right_side(gw, gh, chip_at=0.58):
    """v0.2 保留：金币 190 × 44、NEIGHBORS 在金币下、Buff 再下；提示条第二行居中；追套胶囊固定像素 240 × 44"""
    hud = [coins(gw - 10 - 190, 6, 190, 44), neighbors(gw - 10 - 124, 56, 124, 32, 14), boost(gw - 10 - 34, 96, 34)]
    nw = min(400, 2 * (gw - 10 - 124 - 12 - gw / 2))
    hud.append(notice(gw / 2, 60, nw, 32, "UPDATED · TRY AGAIN", 15))
    cx, by = gw * chip_at, gh - 8
    x, y = cx - 120, by - 44
    hud.append(panel(x, y, 240, 44, r=22, op=0.92) +
               f'<circle cx="{x+22}" cy="{y+22}" r="15" fill="#C8502E" stroke="{OUT}" stroke-width="2"/>' +
               en(x + 44, y + 18, "CHASING", 12, "#9FF3FF", stroke=False) + en(x + 44, y + 37, "MARS", 16, "#FFFFFF", stroke=False) +
               "".join(f'<rect x="{x+112+i*21}" y="{y+13}" width="17" height="17" rx="4" fill="{"#FFC53D" if i == 0 else "#2A3060"}" stroke="{OUT}" stroke-width="1.5"/>' for i in range(4)) +
               f'<rect x="{x+196}" y="{y+11}" width="36" height="22" rx="11" fill="#2A3060" stroke="{OUT}" stroke-width="1.5"/>' +
               en(x + 214, y + 27, "1/4", 14, "#FFFFFF", "middle", stroke=False))
    return "".join(hud), nw


def compact(d, variant="A", chip_at=0.58):
    """v0.3（GUI 高 < 520）：入口磁贴回到 PC 的左侧竖排。
    A（推荐）：磁贴从顶上排（y 6 起），星图卡紧凑版挪到磁贴右边（现有代码矮屏本来就把星图卡右移）。
    B（和 PC 上下关系一样）：星图卡在左上，磁贴在它下面（y 64 起）。"""
    name, w, h, l, r, b = d
    x0, y0, gw, gh = g(d)
    zy = zone_y(gh)
    if variant == "A":
        col, warn, ov, bottom = tiles_col(6, zy)
        star = star_mini(TX + TS + 8, 6, 196, 52)
    else:
        col, warn, ov, bottom = tiles_col(64, zy)
        star = star_mini(TX, 6, 196, 52)
    rs, nw = right_side(gw, gh, chip_at)
    zw = gw * 0.4
    m = dict(ov=ov, area=ov * TS, pct=ov * TS / (zw * (gh - zy)), bottom=bottom, gap=nw, zy=zy, off=bottom > gh)
    return f'<g transform="translate({x0} {y0})">{star}{col}{rs}{warn}</g>', m


# ---------------------------------------------------------------- PC 现状（参照）
PC = ("PC（桌面）", 1566, 1092, 0, 0, 0)


def pc_body(final=False):
    name, w, h, *_ = PC
    gw, gh = w, h - TOPBAR
    hud = [star_card(14, 56, 282, 84, 26, 14)]
    for i, (lab, col, ic) in enumerate(TILES):
        hud.append(tile(14 + 37, 335 + 37 + i * 100, 74, ic, lab, col, dot=1 if i == 0 else None))
    hud.append(coins(gw - 14 - 250, 12, 250, 54))
    if final:  # 定稿：NEIGHBORS 挪到金币栏正下方（1432–1552 / 74–108），Buff 顺移到 y 116
        hud.append(neighbors(gw - 14 - 120, 74, 120, 34, 15))
        hud.append(boost(gw - 14 - 44, 116, 44))
    else:
        hud.append(boost(gw - 14 - 44, 74, 44))
        hud.append(neighbors(gw - 112, 4, 108, 28, 8))
    hud.append(notice(gw / 2, 10, 250, 40, "UPDATED · TRY AGAIN", 17))
    hud.append(chip(gw / 2, gh - 18, 1))
    top = f'<rect width="{w}" height="{TOPBAR}" fill="#000000" opacity="0.18"/>' + "".join(
        f'<rect x="{10+i*52}" y="9" width="42" height="40" rx="12" fill="#1B1B22" opacity="0.75"/>'
        f'<rect x="{23+i*52}" y="21" width="16" height="16" rx="3" fill="none" stroke="#FFFFFF" stroke-width="3"/>' for i in range(2))
    return top + f'<g transform="translate(0 {TOPBAR})">{"".join(hud)}</g>'


# ---------------------------------------------------------------- 版式图
S = 1.15
PAD = 60


def frame(x, y, d, body, label, sub=None, sc=None):
    sc = sc or S
    name, w, h, *_ = d
    cid = f"c{int(x)}_{int(y)}"
    return "".join([
        f'<rect x="{x-10}" y="{y-10}" width="{w*sc+20:.0f}" height="{h*sc+20:.0f}" rx="26" fill="#05040F" stroke="#3B3580" stroke-width="3"/>',
        f'<clipPath id="{cid}"><rect x="{x}" y="{y}" width="{w*sc:.0f}" height="{h*sc:.0f}" rx="16"/></clipPath>',
        f'<g clip-path="url(#{cid})"><g transform="translate({x} {y}) scale({sc})">{world(w, h)}{body}</g></g>',
        text(x, y - 22, label, 22, C["text"], 800),
        text(x + 14 + len(label) * 16, y - 22, sub or "", 16, C["sub"], 700)])


def layout():
    colw = max(d[1] for d in DEVS) * S + 60
    W = int(PAD * 2 + colw * 3)
    body = []
    # 第 1 行：PC 现状参照
    y = 290
    SP = 0.62
    body.append(frame(PAD, y, PC, pc_body(), "PC 现状（参照）", "1566 × 1092 · HUD 1566 × 1034 · 图按 0.62 倍", sc=SP))
    lx = PAD + PC[1] * SP + 70
    pc_notes = [("左上", "星图卡 282 × 84（14–296 / 56–140）"),
                ("左侧竖排", "INDEX / ROBOTS / PARTS / SHOP，磁贴 74，x 14，从屏高 36%（y 335）起每格 100"),
                ("右上", "金币 250 × 54；NEIGHBORS 压在金币右端（要修）；Buff 在金币下"),
                ("顶部中间", "提示条；底部中间 = 追套胶囊（缩放 1.0）"),
                ("手机 v0.3 照搬的", "磁贴在左边、竖排、顺序从上到下不变；红点在 INDEX 右上角"),
                ("手机上变的", "磁贴 74 → 40、间距 100 → 46（等比缩小 + 收紧）；星图卡缩成 196 × 52"),
                ("PC 要改的一处", "NEIGHBORS 挪到金币栏正下方（1432–1552 / 74–108），Buff 顺移到 y 116，其余不动")]
    yy = y + 20
    for k, v in pc_notes:
        body.append(text(lx, yy, k, 19, GOLD, 900))
        body.append(text(lx, yy + 30, v, 17, C["text"], 600))
        yy += 76
    y += PC[2] * SP + 120
    for d in DEVS:
        name, w, h, l, r, b = d
        x0, y0, gw, gh = g(d)
        cur, n = current(d)
        a, ma = compact(d, "A")
        bb, mb = compact(d, "B")
        sub = f"{w} × {h} · HUD {gw} × {gh}" + ("（安全区 左右 62、底 21）" if l else "")
        body.append(frame(PAD, y, d, roblox(d, True) + cur, f"{name} · 现状", sub))
        body.append(frame(PAD + colw, y, d, roblox(d, True) + a, f"{name} · v0.3 A（推荐）", sub))
        body.append(frame(PAD + colw * 2, y, d, roblox(d, True) + bb, f"{name} · v0.3 B（同 PC 上下）", sub))
        ty = y + h * S + 36
        tips = [f"出屏：{' / '.join(n['off'])}" if n["off"] else "不出屏",
                f"胶囊字 CHASING 约 {18*n['sc']:.0f} px"]
        body.append(text(PAD, ty, "　".join(tips), 16, "#FFB3C0", 700))
        for k, (mm, lab) in enumerate(((ma, "A"), (mb, "B"))):
            body.append(text(PAD + colw * (k + 1), ty,
                             f"磁贴 40 / 间距 6 · 底边 y {mm['bottom']:.0f}（HUD 高 {gh}，{'出屏' if mm['off'] else '不出屏'}）", 16, "#9FF3FF", 700))
            body.append(text(PAD + colw * (k + 1), ty + 24,
                             f"摇杆区上沿 y {mm['zy']:.0f} · 压摇杆区 {mm['ov']:.0f} 点高 × 40 宽 = {mm['area']:.0f} 点²（摇杆区的 {mm['pct']*100:.1f}%）",
                             16, "#FFB3C0", 700))
        y += h * S + 120
    head = [text(PAD, 70, f"U-H1 手机横屏 HUD 统一整理 · 版式（草案 {VER}）", 40, C["text"], 900),
            text(PAD, 112, "制作人意见：手机布局参考 PC，INDEX / ROBOTS / PARTS / SHOP 的位置和 PC 差不多。→ v0.3 磁贴回到左侧竖排（PC 同序），"
                 "等比缩小 + 收紧间距；不再用 v0.2 的顶部横排。", 18, "#9FF3FF", 700),
            text(PAD, 142, "数值：逻辑 hud_landscape_inventory.md 实测（A06 顶栏 58、HUD 705 × 280；摇杆区 = 左 40%、HUD 上沿 1/3 以下）。"
                 "单位 = GUI 点；手机图按 1.15 倍画。", 18, C["sub"], 700),
            text(PAD, 172, "红色虚线框 = 磁贴压在摇杆区的部分。左侧竖排在矮屏上躲不开摇杆区，只能压到最少：A 压 2 个（PARTS、SHOP），B 压 3 个半。", 18, "#FFB3C0", 700),
            text(PAD, 202, "压在摇杆区的影响：点磁贴照常能点（按钮优先）；在磁贴上按住拖动会带起摇杆。磁贴贴最左边 6–46，摇杆一般在拇指自然落点（x 80–220），实际影响小。", 18, C["sub"], 700)]
    ry = y
    rules = [
        ("A / B 怎么选", ["A（推荐）：磁贴从顶上排，星图卡挪到磁贴右边。INDEX、ROBOTS 全在摇杆区以上，只压 PARTS、SHOP（A06 80 点高，约 6%）",
                         "B：星图卡在左上、磁贴在它下面，和 PC 的上下关系完全一样，但磁贴整体往下 58，压 3 个半（A06 131 点高，约 10%）",
                         "两版磁贴都在最左边竖排、顺序不变，换设备都能凭记忆找到；差别只在星图卡在磁贴上面还是右边"]),
        ("磁贴", ["边长 74 → 40（≥ 38 能点的底线），间距 100 → 46（缝 6），左边距 14 → 6，标签 12 px 压在磁贴下沿（同 PC 磁贴），红点跟着 INDEX",
                 "A06 / iPhone 7 / iPhone 17 Pro 都放得下：A 底边 y 192、B 底边 y 250（最矮的 A06 HUD 280）",
                 "试过 44：A 压 95 点高（A06 约 8%），B 底边 266 太贴底；所以取 40"]),
        ("v0.2 保留", ["NEIGHBORS 挪到金币栏正下方（124 × 32，字 14）；金币栏 190 × 44；Buff 34 再往下",
                      "提示条第二行居中、最宽 400（A06 x 152–552），离磁贴列（x ≤ 46）和星图卡都不碰",
                      "追套胶囊固定像素 240 × 44（CHASING 12、星名 16、1/4 14），屏宽 58% 贴底，A06 x 289–529，在磁贴列和跳跃键之间",
                      "飞行中 BACK 183 × 15 → ≥ 200 × 40"]),
        ("v0.2 去掉", ["顶部横排磁贴（制作人要和 PC 一样）；星图卡紧凑版保留，但位置改成磁贴右边（A）或左上（B）"]),
        ("冲突", ["和 v0.2 其他改动没有冲突。唯一的取舍就是磁贴压摇杆区，上面已标点数，交制作人判断"]),
        ("不在本稿", ["全屏面板（BUILD / SELL 0.69、CHOOSE A SET 小胶囊 10 px）；点火条、结算单、狂热边框等实飞截图后再出；TEST 只在 Studio"]),
        ("改谁的文件", ["磁贴 / 胶囊层 WorkshopView、星图卡 StarMap、提示条 Notice、金币 FirstFlight、NEIGHBORS HarborView = 逻辑；胶囊固定像素版 SetUI.chip = 美术"]),
    ]
    body.append(text(PAD, ry + 20, "规则（交制作人确认）", 26, C["text"], 900))
    yy = ry + 60
    for k, lines in rules:
        body.append(text(PAD, yy, k, 18, GOLD, 900))
        for ln in lines:
            body.append(text(PAD + 140, yy, "· " + ln, 17, C["text"], 600))
            yy += 28
        yy += 8
    H = int(yy + 40)
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs_ui()}</defs>'
           f'<rect width="{W}" height="{H}" fill="#0B0A1F"/>{"".join(head)}{"".join(body)}</svg>')
    return svg, W, H


# ---------------------------------------------------------------- 草图（A06 分区，v0.3 A）
def sketch():
    d = DEVS[0]
    name, w, h, *_ = d
    x0, y0, gw, gh = g(d)
    SS = 1.9
    zones = [  # GUI 坐标
        (TX, 6, TS, 186, "入口", "#5CE1FF"), (TX + TS + 8, 6, 196, 52, "星图卡", "#5CE1FF"),
        (gw - 200, 6, 190, 44, "金币", GOLD), (gw - 134, 56, 124, 32, "NEIGHBORS", GOLD), (gw - 120, 96, 110, 48, "Buff", GOLD),
        (gw / 2 - 200, 60, 400, 32, "提示条 / 大横幅（第二行）", "#FFFFFF"),
        (gw * 0.58 - 120, gh - 52, 240, 44, "追套胶囊", "#C46BFF"),
        (gw * 0.42, gh * 0.4, gw * 0.4, gh * 0.42, "角色 / 世界", "#8E9AB0"),
    ]
    o = []
    for x, y, zw, zh, lab, col in zones:
        o.append(f'<rect x="{x:.0f}" y="{y:.0f}" width="{zw:.0f}" height="{zh:.0f}" rx="8" fill="{col}" fill-opacity="0.16" stroke="{col}" stroke-width="2.5" stroke-dasharray="7 5"/>'
                 + text(x + zw / 2, y + zh / 2 + 5, lab, 13, "#FFFFFF", 800, "middle"))
    zy = zone_y(gh)
    o.append(f'<rect x="{TX-2}" y="{zy:.0f}" width="{TS+4}" height="{6+186-zy:.0f}" rx="6" fill="{RED}" fill-opacity="0.25" stroke="{RED}" stroke-width="2"/>')
    inner = roblox(d, True) + f'<g transform="translate({x0} {y0})">{"".join(o)}</g>'
    inner += text(w - 62, h - 102, "跳跃键", 13, "#FFFFFF", 800, "middle")
    inner += text(130, 30, "Roblox 顶栏（58）", 13, "#FFFFFF", 800)
    W, H = int(w * SS + 860), int(h * SS + 220)
    fx, fy = 50, 150
    cid = "sk"
    body = [f'<rect width="{W}" height="{H}" fill="#0B0A1F"/>',
            text(50, 64, f"U-H1 手机横屏 HUD · 草图 {VER}（分区，以 Galaxy A06 705 × 338 为准）", 34, C["text"], 900),
            text(50, 104, "入口磁贴回到 PC 的左侧竖排（等比缩小 + 收紧）。红色 = 磁贴压在摇杆区的部分（PARTS、SHOP，80 点高）。", 18, C["sub"], 700),
            f'<rect x="{fx-10}" y="{fy-10}" width="{w*SS+20:.0f}" height="{h*SS+20:.0f}" rx="26" fill="#05040F" stroke="#3B3580" stroke-width="3"/>',
            f'<clipPath id="{cid}"><rect x="{fx}" y="{fy}" width="{w*SS:.0f}" height="{h*SS:.0f}" rx="16"/></clipPath>',
            f'<g clip-path="url(#{cid})"><g transform="translate({fx} {fy}) scale({SS})"><rect width="{w}" height="{h}" fill="#2A2560"/>{inner}</g></g>']
    tx = fx + w * SS + 50
    items = [("左边一列", "INDEX / ROBOTS / PARTS / SHOP 竖排，和 PC 同一位置、同一顺序"),
             ("左上（磁贴右边）", "星图卡紧凑版；B 版放在磁贴上面"),
             ("右上", "金币；下面 NEIGHBORS，再下 Buff"),
             ("第二行中间", "提示条 / 大横幅"),
             ("底部中间偏右", "追套胶囊：在磁贴列和跳跃键之间"),
             ("左下 / 右下", "Roblox 摇杆 / 跳跃键：除磁贴列外不放东西")]
    yy = fy + 20
    for k, v in items:
        body.append(text(tx, yy, k, 20, GOLD, 900))
        body.append(text(tx, yy + 30, v, 17, C["text"], 600))
        yy += 74
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs_ui()}</defs>{"".join(body)}</svg>')
    return svg, W, H


# ---------------------------------------------------------------- 定稿（12-13 制作人：A 方案 + 追套胶囊水平居中）
def chip_overlap(d):
    x0, y0, gw, gh = g(d)
    zx, zy = gw * 0.4, zone_y(gh)
    cx0, cx1, cy0, cy1 = gw / 2 - 120, gw / 2 + 120, gh - 52, gh - 8
    ow = max(0, min(cx1, zx) - cx0)
    oh = max(0, cy1 - max(cy0, zy))
    return dict(x0=cx0, x1=cx1, y0=cy0, y1=cy1, zx=zx, ow=ow, oh=oh, area=ow * oh)


def final_layout():
    SF = 1.15
    colw = max(d[1] for d in DEVS) * SF + 70
    W = int(PAD * 2 + colw * 2)
    body = []
    head = [text(PAD, 70, "U-H1 手机横屏 HUD · 版式定稿（12-13 制作人定：A 方案 + 追套胶囊水平居中）", 40, C["text"], 900),
            text(PAD, 112, "入口磁贴回到 PC 的左侧竖排（等比缩小 + 收紧）；磁贴压摇杆区已接受；追套胶囊从屏宽 58% 改成水平居中。"
                 "单位 = GUI 点；手机图按 1.15 倍、PC 按 0.62 倍画。", 18, "#9FF3FF", 700),
            text(PAD, 142, "红色虚线 = 压在摇杆区（左 40%、HUD 上沿 1/3 以下）的部分，只标数字，不改方案。数值来自逻辑 hud_landscape_inventory.md。", 18, "#FFB3C0", 700)]
    y = 230
    SP = 0.62
    body.append(frame(PAD, y, PC, pc_body(True), "PC 定稿", "1566 × 1092 · 只改 NEIGHBORS 一处", sc=SP))
    cells = [(PAD + colw, y, DEVS[0]), (PAD, y + PC[2] * SP + 150, DEVS[1]), (PAD + colw, y + PC[2] * SP + 150, DEVS[2])]
    pcy = y + PC[2] * SP + 36
    body.append(text(PAD, pcy, "NEIGHBORS 从压在金币栏右端挪到金币栏正下方（1432–1552 / 74–108，字 8 → 15），Buff 顺移到 y 116；其余不动", 16, "#9FF3FF", 700))
    ymax = 0
    for cx, cy, d in cells:
        name, w, h, l, r, b = d
        x0, y0, gw, gh = g(d)
        body_svg, m = compact(d, "A", chip_at=0.5)
        co = chip_overlap(d)
        warn = (f'<rect x="{co["x0"]-3:.1f}" y="{co["y0"]-3:.1f}" width="{co["ow"]+3:.1f}" height="{co["oh"]+6:.1f}" rx="8" fill="{RED}" fill-opacity="0.22" '
                f'stroke="{RED}" stroke-width="2.5" stroke-dasharray="6 4"/>') if co["ow"] > 0 else ""
        inner = roblox(d, True) + body_svg + f'<g transform="translate({x0} {y0})">{warn}</g>'
        sub = f"{w} × {h} · HUD {gw} × {gh}" + ("（安全区 左右 62、底 21）" if l else "")
        body.append(frame(cx, cy, d, inner, f"{name} · 定稿", sub, sc=SF))
        ty = cy + h * SF + 36
        body.append(text(cx, ty, f"磁贴 40 / 间距 6 · 底边 y {m['bottom']:.0f}（HUD 高 {gh}，不出屏）· 压摇杆区 {m['ov']:.0f} 点高 × 40（{m['pct']*100:.1f}%）", 16, "#9FF3FF", 700))
        body.append(text(cx, ty + 24, f"追套胶囊 240 × 44 居中：x {co['x0']:.0f}–{co['x1']:.0f}；摇杆区 x < {co['zx']:.0f} → 压 {co['ow']:.0f} 宽 × {co['oh']:.0f} 高 = {co['area']:.0f} 点²"
                         f"（胶囊的 {co['area']/(240*44)*100:.0f}%）", 16, "#FFB3C0", 700))
        ymax = max(ymax, ty + 24)
    ry = ymax + 50
    rules = [
        ("分区", ["左边一列 = INDEX / ROBOTS / PARTS / SHOP（PC 同序）；左上磁贴右边 = 星图卡紧凑版；右上 = 金币，下面 NEIGHBORS、再下 Buff",
                 "第二行中间 = 提示条 / 大横幅；底部正中 = 追套胶囊；左下摇杆、右下跳跃键除磁贴列和胶囊左端外不放东西"]),
        ("尺寸", ["磁贴 40、间距 46（缝 6）、左边距 6，标签 12 px 压在磁贴下沿，红点在 INDEX 右上；星图卡 196 × 52（STAR MAP 15、「21% → SATURN」14）",
                 "金币栏 190 × 44；NEIGHBORS 124 × 32（字 14）；Buff 34；提示条第二行居中最宽 400、字 15"]),
        ("胶囊", ["追套胶囊固定像素版 240 × 44（CHASING 12、星名 16、1/4 14），贴底 8，水平居中（制作人 12-13）",
                 "居中后左端压到摇杆区（A06 约 50 宽，见上图数字）：胶囊是按钮，点得到；从胶囊上按住拖动会带起摇杆。只标数字，不改方案"]),
        ("飞行中", ["BACK（ReturnToHome）183 × 15 → ≥ 200 × 40；点火条、结算单、狂热边框等实飞截图后再看"]),
        ("PC", ["只改 NEIGHBORS（挪到金币栏正下方）和 Buff 顺移，其他不动"]),
        ("改谁的文件", ["磁贴 / 胶囊层 WorkshopView、星图卡 StarMap、提示条 Notice、金币 FirstFlight、NEIGHBORS HarborView = 逻辑；胶囊固定像素版 SetUI.chip = 美术"]),
    ]
    body.append(text(PAD, ry, "定稿规则", 26, C["text"], 900))
    yy = ry + 40
    for k, lines in rules:
        body.append(text(PAD, yy, k, 18, GOLD, 900))
        for ln in lines:
            body.append(text(PAD + 120, yy, "· " + ln, 17, C["text"], 600))
            yy += 28
        yy += 8
    H = int(yy + 40)
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs_ui()}</defs>'
           f'<rect width="{W}" height="{H}" fill="#0B0A1F"/>{"".join(head)}{"".join(body)}</svg>')
    return svg, W, H


if __name__ == "__main__":
    import sys as _s
    if "final" in _s.argv:
        s, w, h = final_layout()
        print(render(s, w, h, str(OUT_DIR / "U-H1_手机横屏HUD_版式_定稿.png")))
    else:
        s, w, h = sketch()
        print(render(s, w, h, str(OUT_DIR / f"U-H1_手机横屏HUD_草图_{VER}.png")))
        s, w, h = layout()
        print(render(s, w, h, str(OUT_DIR / f"U-H1_手机横屏HUD_版式_{VER}.png")))
