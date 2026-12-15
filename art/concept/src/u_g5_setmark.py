"""U-G5 · 套装件标识 + 追套胶囊联动 · 版式（12-14，D1_星球套装方案 5.2 第 4、7 条；第 6 条变体角标一起画，不是新设计）。
示例玩家：在追火星「赤沙」套（已有鼻锥、发动机），这次 Roll 第 2 台出了赤沙燃料舱（未拥有），第 4 台出了普通史诗发动机。
游戏里的文字英文；图外说明中文。卡片尺寸按游戏里的价格卡（BillboardGui 6.4 × 3.3 格 / 紧凑卡 4.8 × 2.2 格）比例画。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ul_kit import *  # noqa: E402,F403
from ul_kit import (screen, world_bg, hud, slot_glyph, sheet_header, spec, callout, rlabel, T, pill, vicon, text, render, C,  # noqa: E402
                    stars_bg, OUT_DIR)

W, H = 2400, 1640
# 套装色（新）：和品级色分开，品级色管卡底，套装色管边框 / 光环 / 图标 / 槽位
SET = {"mars": ("#FF6B3D", "MARS SET"), "jupiter": ("#F2A65A", "JUPITER SET"), "saturn": ("#F4D27A", "SATURN SET"),
       "uranus": ("#8FEAFF", "URANUS SET"), "neptune": ("#5B7CFF", "NEPTUNE SET")}
# 品级卡底（PartPad RAR，神话按 U-G1）
TIERC = {"basic": ("#8E9AB0", "#3B4258", "#D7DEEA"), "adv": ("#2F8CFF", "#102C6E", "#6DB5FF"), "elite": ("#FFC53D", "#3A2508", "#FFE08A"),
         "epic": ("#A45CFF", "#2A0F5E", "#D2A8FF"), "leg": ("#FF9A2E", "#4A1A06", "#FFD27A"), "myth": ("#FF3B5C", "#4A0A18", "#FF9AAE")}
RB = ("#FF5E7A", "#FFB33D", "#FFE14D", "#3BD85C", "#3EA0FF", "#A46BFF")


def gdefs():
    o = ["<defs>"]
    for k, (a, b, _) in TIERC.items():
        o.append(f'<linearGradient id="tc_{k}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>')
    stops = "".join(f'<stop offset="{i/5:.2f}" stop-color="{c}"/>' for i, c in enumerate(RB))
    o.append(f'<linearGradient id="rb" x1="0" y1="0" x2="1" y2="0">{stops}</linearGradient>')
    o.append('<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF4B8"/><stop offset="1" stop-color="#E8A317"/></linearGradient>')
    o.append('<radialGradient id="glowR"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.9"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/></radialGradient>')
    o.append("</defs>")
    return "".join(o)


def set_icon(cx, cy, r, key="mars", flash=False):
    """套装图标：套装色星球 + 白描边 + 一道星环（远处看得见的圆章）。"""
    col = SET[key][0]
    o = []
    if flash:
        o.append(f'<circle cx="{cx}" cy="{cy}" r="{r*2.1:.1f}" fill="url(#glowR)" opacity="0.8"/>'
                 f'<circle cx="{cx}" cy="{cy}" r="{r*1.6:.1f}" fill="none" stroke="#FFFFFF" stroke-width="{r*0.12:.1f}" opacity="0.8"/>')
    o.append(f'<circle cx="{cx}" cy="{cy}" r="{r:.1f}" fill="#16162A"/>'
             f'<circle cx="{cx}" cy="{cy}" r="{r*0.86:.1f}" fill="{col}" stroke="#FFFFFF" stroke-width="{r*0.12:.1f}"/>'
             f'<circle cx="{cx-r*0.25:.1f}" cy="{cy-r*0.25:.1f}" r="{r*0.22:.1f}" fill="#FFFFFF" opacity="0.45"/>'
             f'<ellipse cx="{cx}" cy="{cy+r*0.05:.1f}" rx="{r*1.25:.1f}" ry="{r*0.32:.1f}" fill="none" stroke="#16162A" stroke-width="{r*0.2:.1f}" transform="rotate(-18 {cx} {cy})"/>'
             f'<ellipse cx="{cx}" cy="{cy+r*0.05:.1f}" rx="{r*1.25:.1f}" ry="{r*0.32:.1f}" fill="none" stroke="#FFFFFF" stroke-width="{r*0.09:.1f}" transform="rotate(-18 {cx} {cy})"/>')
    return "".join(o)


def coin(cx, cy, r):
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="#FFC53D" stroke="#A26A00" stroke-width="{max(1.5, r*0.18):.1f}"/>'


def var_badge(x, y, var, s=1.0):
    """第 6 条（U-G1 已确认）：SHINY 金色角标 / SUPER 彩虹角标，压在卡左上角。"""
    w, h = (96 if var == "super" else 90) * s, 30 * s
    fill = "url(#rb)" if var == "super" else "url(#gold)"
    lab = "SUPER" if var == "super" else "SHINY"
    return (f'<rect x="{x}" y="{y}" width="{w:.1f}" height="{h:.1f}" rx="{h/2:.1f}" fill="{fill}" stroke="#16162A" stroke-width="{3*s:.1f}"/>'
            + T(x + w / 2, y + h * 0.72, lab, 17 * s, "#FFFFFF", 900, "middle", stroke="#16162A", sw=4 * s))


def price_card(x, y, w, tier, name, price, key=None, var=None, new=False, need=False, compact=False):
    """世界价格卡（BillboardGui 示意）。key = 套装件：套装色粗边框 + 外光 + 第一行「MARS SET」+ 套装图标；
    var = shiny / super：变体角标 + 金 / 彩虹外光；卡底色永远按品级。"""
    h = w * (2.2 / 4.8 if compact else 3.3 / 6.4)
    fh = h * 0.86
    top, bot, stroke = TIERC[tier]
    rx = fh * 0.2
    s = w / 320
    o = []
    if var:  # 变体外光（在套装外光外面一圈）
        o.append(f'<rect x="{x-9*s:.1f}" y="{y-9*s:.1f}" width="{w+18*s:.1f}" height="{fh+18*s:.1f}" rx="{rx+9*s:.1f}" fill="none" '
                 f'stroke="{"url(#rb)" if var == "super" else "#FFD34A"}" stroke-width="{8*s:.1f}" opacity="0.75"/>')
    if key:
        col = SET[key][0]
        o.append(f'<rect x="{x-4*s:.1f}" y="{y-4*s:.1f}" width="{w+8*s:.1f}" height="{fh+8*s:.1f}" rx="{rx+4*s:.1f}" fill="none" stroke="{col}" stroke-width="{10*s:.1f}" opacity="0.45"/>')
    # 尖角
    o.append(f'<rect x="{x+w/2-10*s:.1f}" y="{y+fh-12*s:.1f}" width="{20*s:.1f}" height="{20*s:.1f}" fill="{bot}" transform="rotate(45 {x+w/2:.1f} {y+fh-2*s:.1f})"/>')
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{fh:.1f}" rx="{rx:.1f}" fill="url(#tc_{tier})" '
             f'stroke="{SET[key][0] if key else stroke}" stroke-width="{(7 if key else 4)*s:.1f}"/>')
    rows = []
    if key:
        rows.append(("set", 0.30))
    rows += [("name", 0.30 if key else 0.40), ("price", 0.30 if key else 0.40)]
    yy = y + fh * (0.08 if key else 0.1)
    for kind, share in rows:
        rh = fh * share * 0.84
        cy = yy + rh * 0.78
        if kind == "set":
            col = SET[key][0]
            tw = len(SET[key][1]) * rh * 0.62
            ix = x + w / 2 - tw / 2 - rh * 0.55
            o.append(set_icon(ix, yy + rh * 0.5, rh * 0.42, key)
                     + T(ix + rh * 0.62, cy, SET[key][1], rh * 0.86, col, 900, "start", stroke="#16162A", sw=5 * s))
        elif kind == "name":
            o.append(T(x + w / 2, cy, name, rh * (0.8 if len(name) < 16 else 0.66), "#FFFFFF", 900, "middle", stroke="#16162A", sw=5 * s))
        else:
            if price is None:
                o.append(T(x + w / 2, cy, "FREE", rh * 0.85, "#E6ECF5", 900, "middle", stroke="#16162A", sw=5 * s))
            else:
                pw = len(price) * rh * 0.55
                o.append(coin(x + w / 2 - pw / 2 - rh * 0.25, yy + rh * 0.5, rh * 0.36)
                         + T(x + w / 2 - pw / 2 + rh * 0.25, cy, price, rh * 0.86, "#FF4D5E" if need else "#FFD84A", 900, "start", stroke="#101326", sw=5 * s))
        yy += fh * share
    if var:
        o.append(var_badge(x - 10 * s, y - 16 * s, var, s * 1.05))
    if new:
        o.append(pill(x + w - 60 * s, y - 16 * s, 70 * s, 30 * s, "#FF3B4E", "#16162A", 3 * s)
                 + T(x + w - 25 * s, y + 6 * s, "NEW", 17 * s, "#FFFFFF", 900, "middle", stroke="#16162A", sw=4 * s))
    return "".join(o)


def pad(cx, cy, s, item=None, key=None, tier="elite", ring=False, top_icon=False, card=None, flash=False, idle=False):
    """世界里的部件台（示意，1920 坐标）：底座 + 台面；ring = 套装色细光环；top_icon = 台上方套装图标。"""
    o = [f'<ellipse cx="{cx}" cy="{cy+30*s}" rx="{86*s}" ry="{24*s}" fill="#2C2E52"/>',
         f'<path d="M{cx-70*s},{cy} L{cx-70*s},{cy+28*s} A{70*s},{18*s} 0 0 0 {cx+70*s},{cy+28*s} L{cx+70*s},{cy} Z" fill="#B9B5DA" stroke="#6D68A8" stroke-width="2"/>',
         f'<ellipse cx="{cx}" cy="{cy}" rx="{70*s}" ry="{18*s}" fill="#E9E6F6" stroke="#8C86C4" stroke-width="2"/>']
    if idle:
        o.append(f'<ellipse cx="{cx}" cy="{cy}" rx="{46*s}" ry="{11*s}" fill="none" stroke="#7FD8FF" stroke-width="2" opacity="0.45"/>')
        return "".join(o)
    tcol = TIERC[tier][0]
    if ring:
        col = SET[key][0]
        o.append(f'<ellipse cx="{cx}" cy="{cy}" rx="{62*s}" ry="{15*s}" fill="none" stroke="{col}" stroke-width="{9*s}" opacity="0.35"/>'
                 f'<ellipse cx="{cx}" cy="{cy}" rx="{62*s}" ry="{15*s}" fill="none" stroke="{col}" stroke-width="{3.5*s}"/>')
    else:
        o.append(f'<ellipse cx="{cx}" cy="{cy}" rx="{52*s}" ry="{12*s}" fill="none" stroke="{tcol}" stroke-width="{3*s}" opacity="0.7"/>')
    if item:  # 悬浮部件（部位小图标放大，套装件用套装色）
        o.append(slot_glyph(item, cx, cy - 58 * s, 70 * s, SET[key][0] if key else tcol, False).replace('stroke-dasharray="4 3"', '')
                 .replace('fill="#1A1F48"', f'fill="{SET[key][0] if key else tcol}"').replace('stroke="#5A64A0"', 'stroke="#16162A"'))
    if top_icon:
        o.append(set_icon(cx, cy - 340 * s, 24 * s, key, flash))
    if card:
        o.append(card)
    return "".join(o)


def chip(cx, y, slots_state, key="mars", w=440, h=76, jump=0, tags=True, short=False):
    """追套胶囊（U-H1 定稿：屏幕下方正中）。slots_state[slot] = own / pad / none；pad = 台上有、未拥有：亮 + 脉动外圈 + 价格 / BUY 角标。"""
    x = cx - w / 2
    y = y - jump
    col = SET[key][0]
    k = h / 76
    o = [f'<rect x="{x}" y="{y+5*k}" width="{w}" height="{h}" rx="{h/2}" fill="#16162A"/>',
         f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{h/2}" fill="#1D2350" stroke="#16162A" stroke-width="{5*k}"/>',
         f'<rect x="{x+12*k}" y="{y+8*k}" width="{w-24*k}" height="{22*k}" rx="{11*k}" fill="#FFFFFF" opacity="0.08"/>']
    if not short:
        o.append(set_icon(x + 40 * k, y + h / 2, 22 * k, key))
        o.append(T(x + 76 * k, y + 30 * k, "CHASING", 15 * k, "#A5ADD6", 800) + rlabel(x + 76 * k, y + 62 * k, "RED DUNE", 26 * k, "#FFFFFF", "start"))
        sx, gap, ss = x + 262 * k, 40 * k, 30 * k
    else:
        o.append(T(x + 16, y + 18, "CHASING", 12, "#A5ADD6", 800) + T(x + 16, y + 36, "RED DUNE", 16, "#FFFFFF", 900))
        sx, gap, ss = x + 130, 27, 19
    for i, sl in enumerate(("nose", "tank", "engine", "fins")):
        st = slots_state.get(sl, "none")
        cx2 = sx + i * gap
        if st == "pad":
            o.append(f'<circle cx="{cx2}" cy="{y+h/2}" r="{ss*0.78:.1f}" fill="{col}" opacity="0.28"/>'
                     f'<circle cx="{cx2}" cy="{y+h/2}" r="{ss*0.72:.1f}" fill="none" stroke="#FFFFFF" stroke-width="{2.4*k:.1f}" stroke-dasharray="{3*k:.1f} {2.5*k:.1f}"/>')
            g = slot_glyph(sl, cx2, y + h / 2, ss, col, False).replace('stroke-dasharray="4 3"', '').replace('fill="#1A1F48"', f'fill="{col}"').replace('stroke="#5A64A0"', 'stroke="#16162A"')
            o.append(g)
            if tags:
                if short:
                    o.append(f'<circle cx="{cx2+9}" cy="{y+5}" r="8" fill="#2FD36B" stroke="#16162A" stroke-width="2.5"/>'
                             + T(cx2 + 9, y + 9, "$", 11, "#FFFFFF", 900, "middle"))
                else:
                    o.append(pill(cx2 - 30 * k, y - 26 * k, 60 * k, 26 * k, "#2FD36B", "#16162A", 3 * k)
                             + coin(cx2 - 16 * k, y - 13 * k, 7 * k) + T(cx2 + 6 * k, y - 6 * k, "180", 15 * k, "#FFFFFF", 900, "middle", stroke="#16162A", sw=3))
        else:
            o.append(slot_glyph(sl, cx2, y + h / 2, ss, col, st == "own"))
    return "".join(o)


def toast(cx, y, msg="MARS SET PIECE!", key="mars", s=1.0):
    col = SET[key][0]
    w = (len(msg) * 21 + 90) * s
    return (pill(cx - w / 2, y, w, 54 * s, "#16162A", col, 4 * s, 0.95) + set_icon(cx - w / 2 + 32 * s, y + 27 * s, 17 * s, key)
            + T(cx + 16 * s, y + 38 * s, msg, 28 * s, col, 900, "middle", stroke="#16162A", sw=5 * s))


def scene_main():
    o = [world_bg("home"), hud()]
    # 一排 5 台（第 1 排）：①礼物台已买 → 空置；②赤沙燃料舱（套装件）；③普通精英；④普通史诗；⑤空置
    xs = [520, 760, 1000, 1240, 1480]
    y0 = 760
    c2 = price_card(760 - 120, 470, 240, "elite", "Red Dune Tank", "180", key="mars", new=True)
    c3 = price_card(1000 - 105, 500, 210, "elite", "Mega Fuel Tank", "180", compact=True)
    c4 = price_card(1240 - 105, 500, 210, "epic", "Ion Engine", "5,600", compact=True)
    o.append(pad(xs[0], y0, 1.0, idle=True))
    o.append(pad(xs[1], y0, 1.0, "tank", "mars", "elite", ring=True, top_icon=True, card=c2))
    o.append(pad(xs[2], y0, 1.0, "tank", None, "elite", card=c3))
    o.append(pad(xs[3], y0, 1.0, "engine", None, "epic", card=c4))
    o.append(pad(xs[4], y0, 1.0, idle=True))
    o.append(toast(960, 790))
    o.append(chip(960, 930, {"nose": "own", "engine": "own", "tank": "pad"}, jump=10))
    return "".join(o)


def scene_locate(step):
    """点槽位找台：① 点亮着的槽位 ② 那台上方套装图标闪 + 屏幕边缘箭头（台在画面外时）"""
    o = [world_bg("home")]
    if step == 1:
        o.append(pad(760, 760, 1.0, "tank", "mars", "elite", ring=True, top_icon=True))
        o.append(chip(960, 930, {"nose": "own", "engine": "own", "tank": "pad"}))
        o.append('<circle cx="1002" cy="968" r="46" fill="#FFFFFF" opacity="0.25"/>'
                 '<path d="M1010,1000 l0,-40 l26,26 l-12,2 l8,18 l-8,4 l-8,-18 l-8,8 Z" fill="#FFFFFF" stroke="#16162A" stroke-width="3"/>')
    elif step == 2:
        o.append(pad(760, 760, 1.0, "tank", "mars", "elite", ring=True, top_icon=True, flash=True))
        o.append(chip(960, 930, {"nose": "own", "engine": "own", "tank": "pad"}))
        o.append(f'<path d="M760,330 v-60" stroke="{SET["mars"][0]}" stroke-width="10" stroke-linecap="round" opacity="0.5"/>')
    else:
        o.append(chip(960, 930, {"nose": "own", "engine": "own", "tank": "pad"}))
        o.append(f'<path d="M110,520 l60,-48 v28 h70 v40 h-70 v28 Z" fill="{SET["mars"][0]}" stroke="#16162A" stroke-width="5"/>'
                 + set_icon(290, 520, 26, "mars") + T(330, 530, "RED DUNE TANK", 30, "#FFFFFF", 900, stroke="#16162A", sw=6))
    return "".join(o)


def build():
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">', gdefs(),
         f'<rect width="{W}" height="{H}" fill="#0E0B26"/>', stars_bg(W, H, 140, 5)]
    o.append(sheet_header(W, "U-G5", "套装件标识 + 追套胶囊联动",
                          "D1_星球套装方案 5.2 第 4 条（套装件一眼看出）、第 7 条（胶囊槽位三态 + 点槽位找台）；价格卡变体角标按第 6 条（U-G1 已确认）一起画",
                          "12-14 美术 · 示例：追赤沙、已有鼻锥 + 发动机，这次第 2 台出了赤沙燃料舱"))
    # 主画面
    sc = 0.62
    o.append(screen(40, 170, sc, scene_main(), "① 揭晓落定后（1920 × 1080 → 缩放 0.62）：套装件台 = 套装色光环 + 台上方套装图标 + 套装卡；胶囊跳一下、燃料舱槽位亮起；提示条 1.5 s"))
    X0, Y0 = 40, 170
    k = sc
    o.append(callout(511, 430, 200, 300, "台上方套装图标（远处可见）", "#FF6B3D"))
    o.append(callout(548, 641, 60, 885, "台面套装色细光环（买走 / 下次 Roll 前常亮）", "#FF6B3D"))
    o.append(callout(660, 500, 720, 300, "普通件照旧：品级卡、品级色台灯", "#9CA6D8"))
    o.append(callout(470, 683, 60, 935, "MARS SET PIECE! 1.5 s（追的那套才出）", "#FFD84A"))
    o.append(callout(686, 750, 640, 885, "胶囊整体跳 10 px，燃料舱槽位亮起 + 价格角标", "#7CF29A"))

    # 右栏 A：价格卡
    RX = 1300
    o.append(text(RX, 205, "A · 世界价格卡（大卡 6.4 × 3.3 格；第 2–4 排紧凑卡同样规则）", 22, "#FFFFFF", 900))
    cards = [
        (price_card(RX + 10, 250, 300, "elite", "Red Dune Tank", "180", key="mars", new=True), "套装件（火星套 = 精英）", ["卡底 = 品级色（精英金）", "粗边框 + 外光 = 套装色", "第一行「MARS SET」+ 套装图标", "未拥有：右上 NEW"]),
        (price_card(RX + 360, 250, 300, "elite", "Red Dune Tank", "180", key="mars", var="shiny"), "套装件 · 闪光", ["左上金色 SHINY 角标 + 金光", "名字不加前缀（第 6 条）", "已拥有：不挂 NEW"]),
        (price_card(RX + 710, 250, 300, "myth", "Frost Engine", "42K", key="uranus", var="super", need=True), "套装件 · 超级闪光", ["彩虹 SUPER 角标 + 彩虹光", "神话 = 红卡；买不起价格变红", "三层不打架：角标 / 套装行 / 品级卡"]),
    ]
    for svg, title, lines in cards:
        o.append(svg)
    for i, (_, title, lines) in enumerate(cards):
        x = RX + 10 + i * 350
        o.append(text(x, 445, title, 17, "#FFD84A", 900))
        for j, ln in enumerate(lines):
            o.append(text(x, 471 + j * 23, "· " + ln, 15, "#E6E3FF", 600))
    o.append(price_card(RX + 10, 590, 220, "epic", "Ion Engine", "5,600", compact=True)
             + price_card(RX + 260, 590, 220, "elite", "Red Dune Tank", "180", key="mars", new=True, compact=True)
             + text(RX + 510, 612, "紧凑卡（第 2–4 排）：套装件同样换边框，", 15, "#E6E3FF", 600)
             + text(RX + 510, 636, "第一行改「MARS SET」，名字缩一号放第二行，", 15, "#E6E3FF", 600)
             + text(RX + 510, 660, "价格行不变（卡高 + 15%）。", 15, "#E6E3FF", 600))

    # 右栏 B：台上标记
    o.append(text(RX, 740, "B · 台上标记（3D，套装件独有，不走品级特效）", 22, "#FFFFFF", 900))
    o.append(f'<rect x="{RX}" y="760" width="300" height="240" rx="16" fill="#1A1640" stroke="#3B3580" stroke-width="2"/>')
    o.append(pad(RX + 150, 930, 0.9, "tank", "mars", "elite", ring=True, top_icon=False))
    o.append(set_icon(RX + 150, 800, 22, "mars"))
    sv, _ = spec(RX + 330, 780, 700, "", [
        ("台面光环", ["套装色 Neon 细环（宽 0.25 格，透明度 0.3），绕全息盘外一圈；", "替代品级色环灯；买走 / 下次 Roll / 台子空置时收掉"]),
        ("台上方图标", ["BillboardGui 套装图标（星球 + 星环），离台面 9 格、上下浮 0.3 格；", "MaxDistance 200（比价格卡 90 远），远处一眼看到哪台出了套装件"]),
        ("落定瞬间", ["光环从 0 扩到全尺寸 0.3 s + 图标弹一下；不发光柱、不爆点（按第 3 条）", "套装件同时是闪光 / 超级闪光：材质照旧，特效按第 3 条那档"]),
    ], "#FF6B3D")
    o.append(sv)

    # 胶囊三态
    o.append(text(40, 1010, "C · 追套胶囊 4 个槽位三态（U-H1 定稿：屏幕下方正中；PC 440 × 76，矮屏 240 × 44）", 22, "#FFFFFF", 900))
    o.append(f'<rect x="40" y="1030" width="1220" height="200" rx="16" fill="#120F33" stroke="#3B3580" stroke-width="2"/>')
    o.append(chip(300, 1090, {"nose": "own", "engine": "own", "tank": "pad"}))
    o.append(chip(820, 1110, {"nose": "own", "engine": "own", "tank": "pad"}, w=240, h=44, short=True))
    o.append(text(60, 1210, "PC：亮着的槽位上挂金币 + 价格角标（绿底，买不起时灰底红字）", 15, "#E6E3FF", 600)
             + text(700, 1210, "矮屏：槽位太小，只挂绿色「$」小圆点；价格看台上的卡", 15, "#E6E3FF", 600))
    st = [("已拥有", "own", "套装色实心 + 绿勾（现有样式，颜色从品级色改成套装色）"),
          ("台上有、未拥有", "pad", "套装色实心 + 白虚线外圈脉动（1.0 ↔ 1.15，0.8 s 一次）+ 价格 / $ 角标；可点"),
          ("没有", "none", "暗色空心虚线（现有样式）；点了没反应")]
    for i, (lab, s_, desc) in enumerate(st):
        y = 1290 + i * 62
        if s_ == "pad":
            g = (f'<circle cx="80" cy="{y}" r="24" fill="#FF6B3D" opacity="0.28"/><circle cx="80" cy="{y}" r="22" fill="none" stroke="#FFFFFF" stroke-width="2.4" stroke-dasharray="3 2.5"/>'
                 + slot_glyph("tank", 80, y, 32, "#FF6B3D", False).replace('stroke-dasharray="4 3"', '').replace('fill="#1A1F48"', 'fill="#FF6B3D"').replace('stroke="#5A64A0"', 'stroke="#16162A"'))
        else:
            g = slot_glyph("tank", 80, y, 32, "#FF6B3D", s_ == "own")
        o.append(g + text(120, y + 7, lab, 19, "#FFD84A", 900) + text(300, y + 7, desc, 16, "#E6E3FF", 600))
    o.append(text(60, 1490, "状态切换：揭晓落定 → 台上有；在台前按 E 买下 → 已拥有（槽位弹一下，ctl:pop）；下次 Roll 被替换 / 台子空置 → 回到没有。", 15, C["sub"], 600))
    o.append(text(60, 1514, "胶囊跳一下：有槽位变成「台上有」时整体上跳 10 px、0.25 s 回落，和提示条同时；同一次 Roll 只跳一次。", 15, C["sub"], 600))

    # D：点槽位找台
    o.append(text(RX, 1050, "D · 点亮着的槽位 → 帮玩家找到台（不在胶囊上买，买还是走到台前按 E）", 22, "#FFFFFF", 900))
    for i, (lab) in enumerate(["① 点燃料舱槽位", "② 那台上方图标闪 3 下（0.9 s）+ 光柱提示", "③ 台在画面外：屏幕边缘出套装色箭头 2 s"]):
        x = RX + i * 360
        o.append(screen(x + 8, 1100, 0.17, scene_locate(i + 1)) + text(x + 8, 1310, lab, 15, "#E6E3FF", 700))
    o.append(text(RX, 1350, "· 箭头贴屏幕边缘、指向台的方向，跟着镜头转；走到台 20 格内自动消失。", 15, C["sub"], 600))
    o.append(text(RX, 1374, "· 只有「台上有」的槽位能点；已拥有 / 没有的点了不响应（不弹提示，避免误触）。", 15, C["sub"], 600))

    # 待确认
    o.append(text(RX, 1430, "请制作人确认", 22, "#7CF29A", 900))
    for j, ln in enumerate(["1. 套装色是新加的一组颜色（火星 #FF6B3D 赤沙橙），和品级色分开：品级色管卡底，套装色管边框 / 光环 / 图标 / 槽位。",
                            "2. 矮屏槽位只挂「$」小圆点不写价格。",
                            "3. 台在画面外时用屏幕边缘箭头；镜头不自动转过去（保持玩家控制）。",
                            "4. 胶囊槽位亮起的颜色从品级色改成套装色（五套颜色见 SET 表）。"]):
        o.append(text(RX, 1464 + j * 26, ln, 15, "#E6E3FF", 600))
    o.append("</svg>")
    return "".join(o)


if __name__ == "__main__":
    out = OUT_DIR / "U-G5_套装件标识_追套胶囊联动_版式.png"
    render(build(), W, H, str(out))
    print(out)
