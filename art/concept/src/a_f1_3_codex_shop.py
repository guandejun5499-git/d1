"""A-F1 M2 UI 套件 ③：图鉴与商店（U8 图鉴、U9 Robux 金币包页、U10 通行证页）。
控件来自 ui_kit；图鉴布局按设计方案 4.4；金币包数额按经济数值表 v3 第 8 节（木星档）；Robux 价格是占位，商业化阶段定。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ui_kit import *
import a_e3_robots as E3
from a_f1_2_bots_sell import bot_card, rtag, tab, section, egg as egg2

W, H = 2400, 1560
ROWS = E3.ROWS
R_PRICE = {"普通": "9", "稀有": "19", "史诗": "49", "传说": "99"}
PLANETS = [("月球", "#C9CFE0", "#8E96B0", None), ("火星", "#E8714A", "#A8402A", None), ("木星", "#E3C08F", "#B4703F", None),
           ("土星", "#F0D98A", "#C49A3A", "#FFE9A8"), ("天王星", "#8FF0EC", "#3EB4C8", "#CFFFFA"), ("海王星", "#5C8BFF", "#2A4FC2", None)]


def planet(cx, cy, r, base, dark, ring=None, sil=False):
    o = []
    if ring:
        o.append(f'<ellipse cx="{cx}" cy="{cy}" rx="{r*1.7:.1f}" ry="{r*0.45:.1f}" fill="none" stroke="{OUT}" stroke-width="{r*0.28:.1f}" transform="rotate(-15 {cx} {cy})"/>')
    o.append(f'<circle cx="{cx}" cy="{cy+r*0.08:.1f}" r="{r:.1f}" fill="{OUT}" stroke="{OUT}" stroke-width="{r*0.12:.1f}"/>')
    o.append(f'<circle cx="{cx}" cy="{cy}" r="{r:.1f}" fill="{dark if not sil else "#0A0C1E"}" stroke="{OUT}" stroke-width="{r*0.12:.1f}"/>')
    if not sil:
        o.append(f'<circle cx="{cx-r*0.08:.1f}" cy="{cy-r*0.1:.1f}" r="{r*0.88:.1f}" fill="{base}"/>')
        o.append(f'<ellipse cx="{cx-r*0.35:.1f}" cy="{cy-r*0.4:.1f}" rx="{r*0.28:.1f}" ry="{r*0.16:.1f}" fill="#FFFFFF" opacity="0.5" transform="rotate(-30 {cx-r*0.35:.1f} {cy-r*0.4:.1f})"/>')
    if ring:
        o.append(f'<path d="M{cx-r*1.62:.1f},{cy+r*0.42:.1f} Q{cx:.1f},{cy+r*0.95:.1f} {cx+r*1.62:.1f},{cy-r*0.42:.1f}" fill="none" stroke="{OUT}" stroke-width="{r*0.28:.1f}" stroke-linecap="round"/>'
                 f'<path d="M{cx-r*1.62:.1f},{cy+r*0.42:.1f} Q{cx:.1f},{cy+r*0.95:.1f} {cx+r*1.62:.1f},{cy-r*0.42:.1f}" fill="none" stroke="{ring if not sil else "#1A1D36"}" stroke-width="{r*0.12:.1f}" stroke-linecap="round"/>')
    return "".join(o)


# ---------------------------------------------------------------- U8 图鉴
def codex(x, y, w, h):
    o = [glass(x, y, w, h, "图鉴", None, close=True)]
    # 左栏分类
    for i, (ic, lab, col, dot) in enumerate((("rocket", "火箭", "orange", 2), ("bot", "机器人", "blue", 1), ("planet", "星球", "purple", None))):
        cy = y + 160 + i * 190
        if i == 1:
            o.append(f'<rect x="{x+18}" y="{cy-82}" width="166" height="190" rx="22" fill="#56E0FF" opacity="0.18" stroke="#56E0FF" stroke-width="3"/>')
        o.append(tile(x + 101, cy, 118, ic, lab, col, dot))
    gx = x + 210
    # 页签
    for i, (lab, act, dot) in enumerate((("常规", True, None), ("活动", False, 1), ("限定", False, None))):
        o.append(tab(gx + i * 150, y + 74, 138, 46, lab, act, dot))
    # 网格：3 行（蛋）× 4 列（稀有度）
    cw, ch = 262, 290
    gx2 = gx + 150
    rows = [("moon", "月球蛋", ["own", "own", "own", "dim"]), ("jupiter", "木星蛋", ["own", "own", "dim", "dim"]), ("neptune", "海王星蛋", ["lock"] * 4)]
    for r, (key, nm, st) in enumerate(rows):
        ry = y + 140 + r * (ch + 16)
        o.append(f'<g>{egg2(gx + 64, ry + 120, 120, key)}</g>' if r < 2 else f'<g filter="url(#silF)">{egg2(gx + 64, ry + 120, 120, key)}</g>' + lock_icon(gx + 64, ry + 120, 1.1))
        o.append(rlabel(gx + 64, ry + 222, nm, 18, "#FFFFFF" if r < 2 else MUTED))
        for c in range(4):
            sp = ROWS[r][4][c]
            bx = gx2 + c * (cw + 14)
            s_ = st[c]
            top = rtag(bx + 10, ry + 10, sp["rar"], 14) if s_ != "lock" else ""
            if s_ == "own" and r == 0 and c == 2:
                top += reddot(bx + cw - 12, ry + 12, None)
            o.append(bot_card(bx, ry, cw, ch, sp, 50, s_, top=top))
            if s_ == "dim":
                o.append(button(bx + cw / 2 - 64, ry + ch - 92, 128, 36, R_PRICE[sp["rar"]], "robux", icon="robux", size=17, glow=False))
            elif s_ == "lock":
                o.append(lock_icon(bx + cw / 2, ry + ch * 0.42, 1.3))
    # 进度条
    py = y + h - 190
    o.append(f'<rect x="{gx}" y="{py}" width="{w-gx+x-24}" height="166" rx="18" fill="#141836" stroke="{OUT}" stroke-width="3"/>')
    o.append(vicon("book", gx + 50, py + 56, 64))
    o.append(rlabel(gx + 96, py + 66, "5 / 12", 34, "#FFFFFF", "start"))
    bx0, bw = gx + 330, w - (gx - x) - 330 - 80
    o.append(f'<rect x="{bx0}" y="{py+42}" width="{bw}" height="26" rx="13" fill="#1A1F48" stroke="{OUT}" stroke-width="3.5"/>')
    o.append(f'<rect x="{bx0}" y="{py+42}" width="{bw*0.42:.1f}" height="26" rx="13" fill="url(#barG)" stroke="{OUT}" stroke-width="3.5"/>')
    o.append(f'<rect x="{bx0+10}" y="{py+46}" width="{bw*0.42-20:.1f}" height="7" rx="3.5" fill="#FFFFFF" opacity="0.4"/>')
    nodes = [(0.25, "+3%", "done"), (0.5, "+6%", "ready"), (0.75, "+10%", "lock"), (1.0, "+15%", "lock")]
    for f, lab, st in nodes:
        nx = bx0 + bw * f
        if st == "ready":
            o.append(f'<circle cx="{nx:.1f}" cy="{py+55}" r="38" fill="#FFD25A" opacity="0.5" filter="url(#blur8)"/>')
            for k in range(8):
                a = math.radians(k * 45)
                o.append(f'<line x1="{nx+math.cos(a)*34:.1f}" y1="{py+55+math.sin(a)*34:.1f}" x2="{nx+math.cos(a)*46:.1f}" y2="{py+55+math.sin(a)*46:.1f}" stroke="#FFE45C" stroke-width="4" stroke-linecap="round"/>')
        icon = "gift" if st != "done" else "star"
        o.append(f'<g opacity="{0.55 if st == "lock" else 1}">{vicon(icon, nx, py + 52, 56 if st == "ready" else 46)}</g>')
        if st == "done":
            o.append(f'<circle cx="{nx+16:.1f}" cy="{py+68}" r="12" fill="#2FD36B" stroke="{OUT}" stroke-width="3"/><path d="M{nx+10:.1f},{py+68} L{nx+15:.1f},{py+73} L{nx+22:.1f},{py+63}" fill="none" stroke="#FFFFFF" stroke-width="3.5" stroke-linecap="round"/>')
        o.append(rlabel(nx, py + 108, lab, 22, "#FFD84A" if st != "lock" else MUTED))
        if st == "ready":
            o.append(button(nx - 56, py + 124, 112, 32, "领取", "gold", size=16, glow=False))
    return "".join(o)


# ---------------------------------------------------------------- U9 金币包
def coin_pile(cx, by, n):
    """金币堆：n 层，越大越高（小 / 中 / 大）。"""
    o = []
    rows = {1: [3], 2: [4, 3, 1], 3: [5, 4, 3, 2, 1]}[n]
    s = 46
    for r, k in enumerate(rows):
        for i in range(k):
            x = cx + (i - (k - 1) / 2) * s * 0.62
            y = by - r * s * 0.42 - (i % 2) * 4
            o.append(vicon("coin", x, y, s))
    if n == 3:
        o.append(vicon("star", cx + 70, by - 150, 30) + vicon("star", cx - 80, by - 110, 22))
    return "".join(o)


def coin_shop(x, y, w, h):
    o = [glass(x, y, w, h, "金币包", "数额按你到过的最远星球变化", close=True)]
    o.append(pill(x + 24, y + 70, 300, 34, "#1A1F48", OUT, 3, 1) + planet(x + 44, y + 87, 11, "#E3C08F", "#B4703F") + T(x + 64, y + 93, "当前最远：木星", 15, INK, 900))
    packs = [("小包", 30000, "5 趟", 1, "R$ 占位"), ("中包", 90000, "15 趟", 2, "R$ 占位"), ("大包", 240000, "40 趟", 3, "R$ 占位")]
    cw = (w - 48 - 28) / 3
    for i, (nm, amt, trips, n, pr) in enumerate(packs):
        bx = x + 24 + i * (cw + 14)
        by = y + 120
        chh = h - 150
        gid = uid("pk")
        o.append(f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{["#3A6BFF", "#7C3BFF", "#FF8A1F"][i]}"/><stop offset="1" stop-color="{["#1A2A8A", "#3A1A8A", "#A8380A"][i]}"/></linearGradient>')
        o.append(f'<rect x="{bx:.1f}" y="{by+5}" width="{cw:.1f}" height="{chh}" rx="20" fill="{OUT}"/>')
        o.append(f'<rect x="{bx:.1f}" y="{by}" width="{cw:.1f}" height="{chh}" rx="20" fill="url(#{gid})" stroke="{OUT}" stroke-width="4"/>')
        o.append(f'<rect x="{bx+12:.1f}" y="{by+8}" width="{cw-24:.1f}" height="34" rx="17" fill="#FFFFFF" opacity="0.2"/>')
        o.append(rlabel(bx + cw / 2, by + 40, nm, 26))
        if i == 2:
            o.append(f'<g transform="rotate(12 {bx+cw-30:.1f} {by+8})"><rect x="{bx+cw-92:.1f}" y="{by-8}" width="112" height="32" rx="8" fill="#FF3B5C" stroke="{OUT}" stroke-width="3"/>{rlabel(bx+cw-36, by+15, "最划算", 17)}</g>')
        o.append(coin_pile(bx + cw / 2, by + 220, n))
        o.append(rlabel(bx + cw / 2, by + 290, fmt(amt), 40, "#FFD84A"))
        o.append(T(bx + cw / 2, by + 318, f"≈ 木星飞 {trips}", 14, "#FFFFFF", 800, "middle", stroke=OUT, sw=3))
        o.append(button(bx + 22, by + chh - 70, cw - 44, 54, pr, "robux", icon="robux", size=20))
    return "".join(o)


# ---------------------------------------------------------------- U10 通行证
def pass_page(x, y, w, h):
    o = [glass(x, y, w, h, "通行证", None, close=True)]
    rows = [("x2", "coins", "金钱", "本趟全部金币 ×2（和机器人加成相乘）", "sun_sky", False),
            ("x2", "clover", "幸运", "总幸运 ×2，例如 1.5x 变 3x", "lime_orange", False),
            ("+1", "dice", "额外点位", "每个部位多 1 座部件台（最多 4 台）", "blue", True),
            ("+1", "bot", "机器人装备位", "装备位 +1（最多 3 个）", "pink", False)]
    ry = y + 78
    rh = (h - 100) / 4
    for i, ((badge, ic, nm, desc, tone, owned), price) in enumerate(zip(rows, ("99", "149", "99", "79"))):
        cy = ry + i * rh + rh / 2 - 10
        # 左：R$ 价格（参考图：小 Robux 图标 + 价格）
        if owned:
            o.append(f'<circle cx="{x+70}" cy="{cy}" r="22" fill="#2FD36B" stroke="{OUT}" stroke-width="4"/><path d="M{x+59},{cy} L{x+67},{cy+8} L{x+82},{cy-8}" fill="none" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>')
        else:
            o.append(vicon("robux", x + 50, cy, 34) + rlabel(x + 70, cy + 9, price, 22, "#7CF29A", "start"))
        # 右：大渐变胶囊（参考图 X4 MONEY / +10 LUCK）
        bx = x + 150
        bw = w - 150 - 24
        if tone == "pink":
            o.append(button(bx, cy - 40, bw, 80, "", "danger", glow=False))
        else:
            o.append(button(bx, cy - 40, bw, 80, "", tone if not owned else "slate", glow=False))
        o.append(vicon(ic, bx + 58, cy - 2, 62))
        o.append(rlabel(bx + 104, cy + 12, nm, 34, "#FFFFFF", "start"))
        if owned:
            o.append(rlabel(bx + bw - 30, cy + 10, "已拥有", 24, "#7CF29A", "end"))
        else:
            o.append(rlabel(bx + bw - 30, cy + 14, badge.replace("x", "×"), 40, "#FFFFFF", "end"))
    return "".join(o)


# ---------------------------------------------------------------- 火箭 / 星球栏缩略
def other_tabs(x, y, w, h):
    o = [glass(x, y, w, h)]
    o.append(rlabel(x + 22, y + 38, "星球栏", 20, "#FFFFFF", "start") + T(x + 110, y + 37, "一行 6 张大卡，卡底 = 星球颜色", 13, MUTED, 700))
    cw = (w - 44 - 50) / 6
    for i, (nm, base, dark, ring) in enumerate(PLANETS):
        bx = x + 22 + i * (cw + 10)
        sil = i == 5
        o.append(f'<rect x="{bx:.1f}" y="{y+56}" width="{cw:.1f}" height="{h-72}" rx="14" fill="{dark if not sil else "#141836"}" stroke="{OUT}" stroke-width="3.5"/>')
        o.append(planet(bx + cw / 2, y + 108, 26, base, dark, ring, sil))
        o.append(rlabel(bx + cw / 2, y + h - 26, nm if not sil else "???", 15, "#FFFFFF" if not sil else MUTED))
    o.append(T(x + w - 22, y + 37, "火箭栏：6 列（星球）× 3 行（满圈号 / 富豪号 / 精工号），卡底按星球主色", 12, MUTED, 700, "end"))
    return "".join(o)


def defs():
    return defs_ui() + SIL_FILTER + E3.defs()


def build():
    o = [f'<rect width="{W}" height="{H}" fill="#0B0A26"/>', stars(W, H, 160, 29)]
    o.append(T(32, 64, "A-F1 · M2 UI 套件 ③　图鉴与商店", 40, "#FFFFFF", 900))
    o.append(T(34, 100, "对应 U8 图鉴、U9 Robux 金币包页、U10 通行证页 · 控件同 ① · 图鉴按设计方案 4.4，金币包按经济数值表 v3 第 8 节（图中为木星档）；Robux 价格商业化阶段定", 18, MUTED, 700))
    o.append(section(32, 146, "U8 · 图鉴（机器人栏 · 常规页）"))
    o.append(codex(28, 164, 1490, 1372))
    RX = 1546
    o.append(section(RX + 4, 146, "U9 · 金币包（「+」/ 获取金币 / 礼包台打开）"))
    o.append(coin_shop(RX, 164, 826, 560))
    o.append(section(RX + 4, 764, "U10 · 通行证（R$ 价格为占位）"))
    o.append(pass_page(RX, 782, 826, 540))
    o.append(other_tabs(RX, 1340, 826, 196))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(o)}</svg>'


if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / "A-F1-3_图鉴与商店.png"
    render(build(), W, H, str(out))
    print(out)
