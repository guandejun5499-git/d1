"""A-F1 M2 UI 套件 ①：控件规范 + Roll 升级（U1 升级面板、U2 部件价格卡、U3 概率牌）。
控件全部来自 ui_kit（颜色取自 UIStyle）；数值取自经济数值表 v3 第 3、4 节。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ui_kit import *
import a_c5_roll_area as R5
import a_e3_robots as E3

W, H = 2400, 1780


def section(x, y, label):
    return (f'<rect x="{x}" y="{y-17}" width="5" height="22" rx="2" fill="#56E0FF"/>' + T(x + 14, y, label, 19, INK, 900))


def spec(x, y, w, h):
    o = [glass(x, y, w, h, "控件规范", "夜空面板 + Roblox 常见粗黑描边图标 / 按钮（A-F1 全部 4 张通用）")]
    # 色板
    sx, sy = x + 28, y + 92
    o.append(section(sx, sy, "色板"))
    base = [("ink 主文字", INK), ("muted 次要", MUTED), ("panel 面板底", PANEL), ("edge 描边", EDGE)]
    for i, (lab, c) in enumerate(base):
        cx = sx + 30 + i * 118
        o.append(f'<circle cx="{cx}" cy="{sy+40}" r="20" fill="{c}" stroke="#FFFFFF" stroke-opacity="0.4" stroke-width="1.5"/>')
        o.append(T(cx, sy + 80, lab, 13, MUTED, 700, "middle"))
        o.append(T(cx, sy + 98, c, 12, "#7884C4", 700, "middle"))
    tx = sx + 500
    names = [("ember", "主操作"), ("gold", "领取"), ("emerald", "确认"), ("blue", "通用"), ("robux", "Robux"), ("danger", "警告"), ("slate", "禁用"), ("sun_sky", "通行证")]
    for i, (k, lab) in enumerate(names):
        cx = tx + (i % 4) * 112
        cy = sy + 14 + (i // 4) * 58
        o.append(button(cx, cy, 96, 28, k.upper()[:6], k, size=12, glow=False))
        o.append(T(cx + 48, cy + 50, lab, 12, MUTED, 700, "middle"))
    # 按钮
    by = sy + 150
    o.append(section(sx, by, "按钮"))
    o.append(button(sx, by + 22, 170, 54, "800", "ember", icon="coin"))
    o.append(T(sx + 85, by + 98, "金币购买（主操作）", 13, MUTED, 700, "middle"))
    o.append(button(sx + 190, by + 22, 150, 54, "领取", "gold"))
    o.append(T(sx + 265, by + 98, "领取 / 完成", 13, MUTED, 700, "middle"))
    o.append(button(sx + 360, by + 22, 150, 54, "装备", "emerald"))
    o.append(T(sx + 435, by + 98, "确认 / 装备", 13, MUTED, 700, "middle"))
    o.append(button(sx + 530, by + 22, 150, 54, "99", "robux", icon="robux"))
    o.append(T(sx + 605, by + 98, "Robux 购买", 13, MUTED, 700, "middle"))
    o.append(button(sx + 700, by + 22, 150, 54, "1M", "slate", icon="coin", glow=False))
    o.append(T(sx + 775, by + 98, "买不起：灰底", 13, MUTED, 700, "middle"))
    o.append(f'<text x="{sx+812}" y="{by+58}" font-family="{FONT}" font-size="0"></text>')
    # 买不起状态细节
    b2 = by + 118
    o.append(button(sx, b2, 170, 44, "1M", "slate", icon="coin", glow=False, size=20))
    o.append(T(sx + 182, b2 + 20, "还差 876K", 16, "#FF8A8A", 900))
    o.append(T(sx + 182, b2 + 40, "价格变红 + 还差多少", 12, MUTED, 700))
    o.append(button(sx + 360, b2, 150, 44, "获取金币", "robux", icon="plus", size=17))
    o.append(T(sx + 520, b2 + 20, "金币不够才出现，", 13, MUTED, 700))
    o.append(T(sx + 520, b2 + 38, "打开 Robux 金币包页（U9）", 13, MUTED, 700))
    o.append(button(sx + 740, b2, 110, 44, "MAX", "slate", glow=False, size=18))
    # 稀有度
    ry = b2 + 96
    o.append(section(sx, ry, "稀有度底色"))
    o.append(T(sx + 130, ry, "部件 5 档（价格卡、组装舱）　·　机器人 4 档 + 限定 + 活动（开蛋、背包、图鉴）", 13, MUTED, 700))
    for i in range(1, 6):
        cx = sx + i * 92 - 50
        lab, c, top, bot = PART[i]
        o.append(f'<rect x="{cx-38}" y="{ry+20}" width="76" height="86" rx="12" fill="url(#part_{i})" '
                 f'stroke="{"url(#rainbowH)" if i == 5 else "#FFFFFF"}" stroke-opacity="{1 if i == 5 else 0.5}" stroke-width="{3.5 if i == 5 else 1.6}"/>')
        o.append(R5.part_icon(2, i, cx, ry + 80, 13))
        o.append(T(cx, ry + 126, lab, 13, c if i < 5 else "#FFB347", 900, "middle"))
    bots = [E3.ROWS[0][4][0], E3.ROWS[0][4][1], E3.ROWS[0][4][2], E3.ROWS[0][4][3], E3.SPECIAL[1], E3.SPECIAL[3]]
    for i, sp in enumerate(bots):
        cx = sx + 490 + i * 72
        o.append(rar_card(cx - 32, ry + 20, 64, 86, sp["rar"], 12))
        o.append(E3.robot(cx, ry + 62, 14, sp))
        o.append(T(cx, ry + 126, sp["rar"], 13, RAR[sp["rar"]], 900, "middle"))
    # 卡片状态
    cy0 = ry + 166
    o.append(section(sx, cy0, "卡片状态（开蛋、背包、图鉴通用）"))
    sp = E3.ROWS[1][4][2]
    states = [("已拥有", "彩色 · 缓慢自转", "own"), ("未拥有", "黑剪影 · ??? · R$ 价", "dim"), ("未解锁", "剪影 + 锁 + 条件", "lock"), ("新获得", "红点 NEW · 看过消失", "new")]
    for i, (lab, d, st) in enumerate(states):
        cx = sx + 70 + i * 210
        x0, y0 = cx - 62, cy0 + 20
        o.append(rar_card(x0, y0, 124, 156, sp["rar"], 14, "own" if st in ("own", "new") else st))
        if st in ("own", "new"):
            o.append(E3.robot(cx, y0 + 66, 26, sp))
            o.append(T(cx, y0 + 128, sp["name"], 15, "#FFFFFF", 900, "middle", stroke="#1A0840", sw=3))
            o.append(T(cx, y0 + 147, "金币 +25%", 12, "#FFE88C", 800, "middle"))
            if st == "new":
                o.append(pill(x0 + 76, y0 - 10, 58, 24, "#FF3B5C", "#FFFFFF", 2, 1) + T(x0 + 105, y0 + 7, "NEW", 13, "#FFFFFF", 900, "middle"))
        elif st == "dim":
            o.append(silhouette(E3.robot(cx, y0 + 66, 26, sp)))
            o.append(T(cx, y0 + 124, "???", 17, MUTED, 900, "middle"))
            o.append(button(x0 + 18, y0 + 132, 88, 26, "49", "robux", icon="robux", size=14, glow=False))
        else:
            o.append(silhouette(E3.robot(cx, y0 + 66, 26, E3.ROWS[2][4][2])))
            o.append(lock_icon(cx, y0 + 66, 1.2))
            o.append(T(cx, y0 + 124, "???", 17, MUTED, 900, "middle"))
            o.append(T(cx, y0 + 146, "飞到海王星解锁", 12, MUTED, 700, "middle"))
        o.append(T(cx, y0 + 184, lab, 15, INK, 900, "middle"))
        o.append(T(cx, y0 + 203, d, 12, MUTED, 700, "middle"))
    # 图标
    iy = cy0 + 256
    o.append(section(sx, iy, "图标（Roblox 常见矢量卡通风：粗黑描边 + 底部厚边 + 左上高光）"))
    icons = [("金币", "coin"), ("金币堆", "coins"), ("Robux", "robux"), ("幸运", "clover"), ("点位", "dice"), ("图鉴", "book"), ("背包", "bag"),
             ("商店", "basket"), ("蛋", "egg"), ("药水", "potion"), ("火箭", "rocket"), ("星球", "planet"), ("×2", "x2"), ("锁", "lock"),
             ("礼包", "gift"), ("奖杯", "trophy"), ("皇冠", "crown"), ("星", "star"), ("维修", "wrench"), ("设置", "gear")]
    for i, (lab, nm) in enumerate(icons):
        cx = sx + 32 + (i % 10) * 92
        cy = iy + 48 + (i // 10) * 92
        o.append(vicon(nm, cx, cy, 58))
        o.append(T(cx, cy + 46, lab, 12, MUTED, 700, "middle"))
    o.append(reddot(sx + 900, iy - 6, 3))
    # 分类方块按钮
    ty_ = iy + 230
    o.append(section(sx, ty_, "分类方块按钮（左侧入口栏 U14、商店页签；白字黑描边标签压在底边）"))
    for i, (ic, lab, col, dot) in enumerate((("book", "图鉴", "blue", 2), ("bag", "背包", "orange", None), ("basket", "商店", "pink", None),
                                             ("egg", "开蛋", "yellow", None), ("gift", "通行证", "green", None), ("coins", "金币包", "purple", None))):
        o.append(tile(sx + 56 + i * 150, ty_ + 82, 96, ic, lab, col, dot))
    # 进度条 / 数字
    py = ty_ + 186
    o.append(section(sx, py, "进度条 · 等级点 · 大数字"))
    o.append(bar(sx, py + 22, 300, 18, 0.62))
    o.append(T(sx + 310, py + 37, "62%", 15, INK, 900))
    o.append(pips(sx + 380, py + 31, 5, 2))
    o.append(T(sx + 480, py + 37, "金币等级", 12, MUTED, 700))
    o.append(pips(sx + 560, py + 31, 4, 2, robux_last=True))
    o.append(T(sx + 640, py + 37, "最后一格 = Robux", 12, MUTED, 700))
    for i, (a, b) in enumerate(((1234, "1,234"), (12400, "12.4K"), (240000, "240K"), (1000000, "1M"))):
        cx = sx + 20 + i * 210
        o.append(vicon("coins", cx, py + 74, 30) + rlabel(cx + 20, py + 84, fmt(a), 24, "#FFD84A", "start"))
        o.append(T(cx + 120, py + 82, f"← {a:,}", 12, MUTED, 700))
    o.append(T(sx, py + 116, "规则：不到 1 万写全数（1,234）；1 万起 K（12.4K），100 万起 M（1.2M）；飘字和计数器都用这套", 13, MUTED, 700))
    # 动效
    my = py + 166
    o.append(section(sx, my, "动效（UIStyle 已有，M2 沿用）"))
    # 按下
    o.append(button(sx, my + 26, 120, 44, "购买", "ember", size=18))
    o.append(button(sx + 136, my + 30, 108, 38, "购买", "ember", size=16, glow=False))
    o.append(f'<rect x="{sx+136}" y="{my+30}" width="108" height="38" rx="19" fill="#FFFFFF" opacity="0.45"/>')
    o.append(T(sx + 122, my + 98, "按下缩小 + 闪白，松开回弹", 12, MUTED, 700, "middle"))
    # burst
    bx, byy = sx + 340, my + 48
    for rr, op in ((40, 0.25), (54, 0.15)):
        o.append(f'<rect x="{bx-60-rr+40}" y="{byy-22-(rr-40)/2}" width="{120+2*(rr-40)}" height="{44+(rr-40)}" rx="{22+(rr-40)/2}" fill="none" stroke="#FFFFFF" stroke-width="3" opacity="{op}"/>')
    o.append(button(bx - 60, byy - 22, 120, 44, "领取", "gold", size=18))
    o.append(T(bx, my + 98, "成功：burst 白闪 + 外扩环", 12, MUTED, 700, "middle"))
    # 金币飞入
    fx = sx + 500
    o.append(f'<path d="M{fx},{my+70} Q{fx+60},{my+10} {fx+150},{my+34}" fill="none" stroke="#FFE88C" stroke-width="2" stroke-dasharray="4 5" opacity="0.8"/>')
    for k, (dx, dy) in enumerate(((0, 70), (40, 42), (85, 28), (125, 30))):
        o.append(coin(fx + dx, my + dy, 9 + k))
    o.append(pill(fx + 150, my + 20, 96, 30, "#1A1F48", "#FFD25A", 1.5, 1) + coin(fx + 168, my + 35, 10) + T(fx + 182, my + 41, "12.4K", 15, "#FFE88C", 900))
    o.append(T(fx + 120, my + 98, "金币飞入计数器，计数器跳一下", 12, MUTED, 700, "middle"))
    # 数字滚动
    rx_ = sx + 790
    o.append(T(rx_, my + 34, "1x", 18, MUTED, 900, "middle", extra='opacity="0.45"'))
    o.append(T(rx_, my + 66, "1.25x", 26, "#7CF29A", 900, "middle", stroke="#0A3A1A", sw=3))
    o.append(f'<path d="M{rx_+50},{my+26} L{rx_+50},{my+60} M{rx_+44},{my+52} L{rx_+50},{my+60} L{rx_+56},{my+52}" stroke="#7CF29A" stroke-width="2.5" fill="none"/>')
    o.append(T(rx_, my + 98, "数值从旧值滚到新值", 12, MUTED, 700, "middle"))
    return "".join(o)


# ---------------------------------------------------------------- U1
def roll_panel(x, y, w, h, state):
    """U1 Roll 升级面板（屏幕版）。state: buy（金币够） / poor（买不起 + 满级）。"""
    o = [glass(x, y, w, h, "ROLL 升级", None, close=True)]
    o.append(T(x + 168, y + 41, "幸运越高越容易开出好部件 · 点位 = 每个部位的台数", 14, MUTED, 700))
    rows = []
    if state == "buy":
        rows = [dict(ic="clover", name="幸运", en="TOTAL LUCK", a="1x", b="1.25x", lv=(5, 0), price="800", poor=None, pass_="幸运 ×2"),
                dict(ic="dice", name="点位", en="ROLLS", a="1", b="2", lv=(3, 1), price="5,000", poor=None, pass_="额外点位")]
    else:
        rows = [dict(ic="clover", name="幸运", en="TOTAL LUCK", a="2.5x", b="3x", lv=(5, 4), price="1M", poor="还差 876K", pass_="幸运 ×2"),
                dict(ic="dice", name="点位", en="ROLLS", a="3", b=None, lv=(3, 3), price=None, poor=None, pass_="额外点位")]
    ry = y + 70
    rh = (h - 90) / 2 - 8
    for r in rows:
        o.append(row(x + 18, ry, w - 36, rh))
        icx, icy = x + 62, ry + rh / 2
        tone = "#1E6B3A" if r["ic"] == "clover" else "#2A3070"
        o.append(f'<rect x="{icx-34}" y="{icy-34}" width="68" height="68" rx="16" fill="{tone}" stroke="#FFFFFF" stroke-opacity="0.35" stroke-width="1.5"/>')
        o.append(clover(icx, icy - 4, 15) if r["ic"] == "clover" else dice(icx, icy, 18))
        tx = x + 112
        o.append(T(tx, ry + 34, r["name"], 21, INK, 900) + T(tx + 50, ry + 33, r["en"], 13, MUTED, 800))
        if r["b"]:
            o.append(T(tx, ry + 74, r["a"], 30, "#FFFFFF", 900, stroke="#0A0C22", sw=3))
            aw = len(r["a"]) * 17 + 10
            o.append(T(tx + aw, ry + 72, "→", 24, "#7CF29A", 900))
            o.append(T(tx + aw + 30, ry + 74, r["b"], 30, "#7CF29A", 900, stroke="#0A3A1A", sw=3))
        else:
            o.append(T(tx, ry + 74, r["a"], 30, "#FFFFFF", 900, stroke="#0A0C22", sw=3))
            o.append(T(tx + 30, ry + 72, "金币已满", 16, "#FFE88C", 900))
        n, k = r["lv"]
        o.append(pips(tx + 8, ry + rh - 20, n + (1 if r["ic"] == "dice" else 0), k, robux_last=r["ic"] == "dice"))
        bx = x + w - 214
        if r["price"] and not r["poor"]:
            o.append(button(bx, ry + 16, 178, 52, r["price"], "ember", icon="coin"))
        elif r["poor"]:
            o.append(button(bx, ry + 12, 178, 46, r["price"], "slate", icon="coin", glow=False, size=20))
            o.append(f'<rect x="{bx+28}" y="{ry+12}" width="0" height="0"/>')
            o.append(T(bx + 89, ry + 76, r["poor"], 15, "#FF8A8A", 900, "middle"))
        else:
            o.append(button(bx, ry + 16, 178, 52, "MAX", "slate", glow=False))
        # Robux 通行证（右下）
        pw = 178
        if r["poor"]:
            o.append(button(bx - 160, ry + 12, 148, 46, "获取金币", "robux", icon="plus", size=17))
            o.append(button(bx, ry + rh - 44, pw, 34, r["pass_"], "robux", icon="robux", size=15, glow=False))
        else:
            o.append(button(bx, ry + rh - 44, pw, 34, r["pass_"], "robux", icon="robux", size=15, glow=False))
        ry += rh + 16
    return "".join(o)


# ---------------------------------------------------------------- U3
ODDS = {1: (48.8, 32.0, 13.0, 5.0, 1.2), 3: (10.4, 32.0, 39.0, 15.0, 3.6)}


def odds_panel(x, y, w, h, luck, chips):
    o = [glass(x, y, w, h)]
    o.append(T(x + 22, y + 40, "概率", 22, INK, 900) + T(x + 82, y + 40, f"TOTAL LUCK {luck}x", 18, "#7CF29A", 900))
    o.append(clover(x + w - 40, y + 32, 11))
    for i, pc in enumerate(ODDS[luck]):
        lab, c, _, _ = PART[i + 1]
        yy = y + 70 + i * 40
        o.append(f'<rect x="{x+22}" y="{yy}" width="12" height="28" rx="4" fill="{c if i < 4 else "url(#rainbowV)"}"/>')
        o.append(T(x + 44, yy + 21, lab, 16, INK, 800))
        o.append(bar(x + 96, yy + 7, w - 210, 14, pc / 50, "barG" if i < 4 else "barGold"))
        o.append(T(x + w - 22, yy + 22, f"{pc}%", 17, c if i < 4 else "#FFB347", 900, "end"))
    cy = y + 282
    o.append(f'<line x1="{x+22}" y1="{cy-10}" x2="{x+w-22}" y2="{cy-10}" stroke="#323A78" stroke-width="1.5"/>')
    o.append(T(x + 22, cy + 12, "幸运来源", 14, MUTED, 800))
    cx = x + 22
    cy += 24
    for lab, col in chips:
        cw = len(lab) * 13.5 + 20
        if cx + cw > x + w - 16:
            cx = x + 22
            cy += 34
        o.append(pill(cx, cy, cw, 26, "#1A1F48", col, 1.5, 1) + T(cx + cw / 2, cy + 18, lab, 13, col, 800, "middle"))
        cx += cw + 8
    return "".join(o)


def defs():
    return defs_ui() + SIL_FILTER + E3.defs()


def build():
    o = [f'<rect width="{W}" height="{H}" fill="#0B0A26"/>', stars(W, H, 160, 9)]
    o.append(T(32, 64, "A-F1 · M2 UI 套件 ①　控件规范 + Roll 升级", 40, "#FFFFFF", 900))
    o.append(T(34, 100, "对应 U1 升级面板、U2 部件价格卡、U3 概率牌 · 图标 / 按钮 / 标签字改为 Roblox 常见风格（粗黑描边），面板沿用 UIStyle 夜空底色 · 数值取自经济数值表 v3", 18, MUTED, 700))
    o.append(spec(28, 124, 1000, 1630))
    RX = 1054
    # U1
    o.append(section(RX, 150, "U1 · Roll 升级面板（屏幕版；世界里的全息板见 A-C5）"))
    o.append(roll_panel(RX, 168, 650, 400, "buy"))
    o.append(T(RX + 4, 594, "金币够：橙色价格按钮 + 下一级绿字；下方 R$ 按钮是通行证入口", 14, MUTED, 700))
    o.append(roll_panel(RX + 670, 168, 650, 400, "poor"))
    o.append(T(RX + 674, 594, "买不起：价格按钮变灰、红字「还差」+「获取金币」；金币满级后只剩 R$ 格", 14, MUTED, 700))
    # U2
    o.append(section(RX, 650, "U2 · 部件价格卡（BillboardGui，浮在部件上方）"))
    o.append(glass(RX, 668, 1320, 330, op=0.6))
    cards = [(1, "基础尾翼", None, None), (2, "后掠尾翼", "300", None), (3, "黄金鼻锥", "1,500", None), (4, "离子发动机", "5,600", None), (5, "王冠鼻锥", "15,000", None)]
    slots = {"尾翼": 3, "鼻锥": 0, "燃料舱": 1, "发动机": 2}
    for i, (t, nm, pr, sh) in enumerate(cards):
        cx = RX + 110 + i * 196
        o.append(price_card(cx, 800, t, nm, pr, sh))
        sl = next(v for k, v in slots.items() if nm.endswith(k))
        o.append(R5.part_icon(sl, t, cx, 900, 15))
    cx = RX + 1160
    o.append(price_card(cx, 800, 5, "曲率发动机", "21,000", "18,600"))
    o.append(R5.part_icon(2, 5, cx, 930, 12))
    o.append(T(RX + 1160, 960, "买不起（新）", 15, "#FF8A8A", 900, "middle"))
    o.append(T(RX + 22, 980, "5 档底色同 A-C5；史诗紫、传说彩虹描边 + 外发光。买不起：价格变红，下面一行「还差 18,600」+ 绿色「获取金币」（打开 U9）", 14, MUTED, 700))
    o.append(f'<line x1="{RX+1040}" y1="700" x2="{RX+1040}" y2="960" stroke="#323A78" stroke-width="2" stroke-dasharray="6 6"/>')
    # U3
    o.append(section(RX, 1040, "U3 · 概率牌（Roll 按钮旁常驻；幸运变化时数字滚动刷新）"))
    o.append(odds_panel(RX, 1058, 420, 410, 1, [("金币等级 1x", "#7CF29A")]))
    o.append(T(RX + 210, 1490, "新玩家 · 1x", 14, MUTED, 800, "middle"))
    o.append(odds_panel(RX + 440, 1058, 420, 410, 3, [("金币等级 1.5x", "#7CF29A"), ("机器人 +0.5x", "#56E0FF"), ("幸运药水 ×1.5", "#3BD85C")]))
    o.append(T(RX + 650, 1490, "（1.5 + 0.5）× 1.5 = 3x", 14, MUTED, 800, "middle"))
    # 说明
    nx = RX + 880
    o.append(glass(nx, 1058, 440, 410, "规则备注"))
    notes = ["• 概率按「总幸运」实时算，牌上永远显示", "  当前值（付费随机物品政策要求公示）",
             "• 幸运来源逐项列成小胶囊：金币等级、", "  机器人、图鉴、Robux ×2、幸运药水",
             "• 药水、Robux 这类乘法项用 ×，", "  加法项用 +，玩家一眼看懂怎么叠",
             "• 传说行用金色进度条 + 彩虹色块，", "  和价格卡的传说彩虹描边呼应",
             "• 升级成功：数字从旧值滚到新值，", "  按钮 burst（白闪 + 外扩环），", "  幸运行的三叶草转一圈"]
    for i, l in enumerate(notes):
        o.append(T(nx + 22, 1132 + i * 29, l, 15, INK if l.startswith("•") else MUTED, 700))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(o)}</svg>'


if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / "A-F1-1_控件规范与Roll升级.png"
    render(build(), W, H, str(out))
    print(out)
