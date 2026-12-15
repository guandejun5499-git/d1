"""U-G5b · Roll 出套装件时追套胶囊提示加强 · 版式（12-14，制作人实测反馈：胶囊「CHASING MARS」只有白圈 + 1,500 小角标，太弱）。
两版：A 胶囊主导（胶囊弹大 + 光晕 + 光线飞向价格卡）；B 横幅主导（顶部大横幅列出这次出的套装件，3 s 后缩进胶囊）。
每版 PC（1920 × 1080）+ Galaxy A06 横屏（705 × 338 GUI 点，顶栏 58）。示例：追火星赤沙，已有鼻锥；这次第 2 台出赤沙燃料舱、第 4 台出赤沙尾翼。
游戏里的字英文，图外说明中文。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ul_kit import *  # noqa: E402,F403
from ul_kit import (screen, world_bg, hud, slot_glyph, sheet_header, callout, rlabel, T, pill, vicon, text, render, C,  # noqa: E402
                    stars_bg, OUT_DIR)
from u_g5_setmark import gdefs, set_icon, coin, SET, TIERC  # noqa: E402

W, H = 2400, 2110
MARS = SET["mars"][0]
GREEN = "#2FD36B"
SLOTS4 = ("nose", "tank", "engine", "fins")
# 这次 Roll：第 1 排 5 台（世界坐标同 ul_kit.world_bg("roll")：cx = 560 + 200 i）
PADS = [("adv", "Mega Nose", "40", None), ("elite", "Mars Tank", "1,500", "tank"), ("epic", "Ion Engine", "5,600", None),
        ("elite", "Mars Fins", "1,500", "fins"), ("adv", "Big Fins", "30", None)]


# ---------------------------------------------------------------- 公用件
def mini_card(cx, y, w, tier, name, price, setpiece=False, flash=False):
    """世界价格卡（现状 12-14 版：套装件第一行「MARS SET」+ NEW，卡底按品级，不加套装色）。flash = 光线到达那一下的白闪。"""
    top, bot, stroke = TIERC[tier]
    h = w * 0.5
    x = cx - w / 2
    s = w / 200
    o = []
    if flash:
        o.append(f'<rect x="{x-10*s:.1f}" y="{y-10*s:.1f}" width="{w+20*s:.1f}" height="{h+20*s:.1f}" rx="{24*s:.1f}" fill="#FFFFFF" opacity="0.35"/>')
    o.append(f'<rect x="{cx-8*s:.1f}" y="{y+h-12*s:.1f}" width="{16*s:.1f}" height="{16*s:.1f}" fill="{bot}" transform="rotate(45 {cx:.1f} {y+h-4*s:.1f})"/>'
             f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{18*s:.1f}" fill="url(#tc_{tier})" stroke="{"#FFFFFF" if flash else stroke}" stroke-width="{(5 if flash else 3)*s:.1f}"/>')
    if setpiece:
        o.append(set_icon(x + 40 * s, y + 22 * s, 9 * s, "mars") + T(x + 56 * s, y + 29 * s, "MARS SET", 17 * s, top, 900, stroke="#101326", sw=3 * s))
        o.append(T(cx, y + 56 * s, name, 19 * s, "#FFFFFF", 900, "middle", stroke="#101326", sw=4 * s))
        o.append(coin(cx - 30 * s, y + 79 * s, 8 * s) + T(cx - 18 * s, y + 86 * s, price, 20 * s, "#FFD84A", 900, stroke="#101326", sw=4 * s))
        o.append(pill(x + w - 46 * s, y - 12 * s, 58 * s, 24 * s, "#FF3B4E", "#16162A", 2.5 * s) + T(x + w - 17 * s, y + 5 * s, "NEW", 14 * s, "#FFFFFF", 900, "middle"))
    else:
        o.append(T(cx, y + 30 * s, {"adv": "ADVANCED", "elite": "ELITE", "epic": "EPIC"}[tier], 16 * s, top, 900, "middle", stroke="#101326", sw=3 * s))
        o.append(T(cx, y + 58 * s, name, 19 * s, "#FFFFFF", 900, "middle", stroke="#101326", sw=4 * s))
        o.append(coin(cx - 22 * s, y + 81 * s, 8 * s) + T(cx - 10 * s, y + 88 * s, price, 20 * s, "#FFD84A", 900, stroke="#101326", sw=4 * s))
    return "".join(o)


def slot_icon(sl, cx, cy, ss, state, k=1.0, boost=False):
    """槽位：own 绿勾 / pad 台上有（boost = 加强版：套装色实心 + 双圈）/ none 暗。"""
    if state == "pad":
        o = []
        if boost:
            o.append(f'<circle cx="{cx}" cy="{cy}" r="{ss*1.05:.1f}" fill="{MARS}" opacity="0.30"/>'
                     f'<circle cx="{cx}" cy="{cy}" r="{ss*0.92:.1f}" fill="none" stroke="#FFFFFF" stroke-width="{3.2*k:.1f}"/>'
                     f'<circle cx="{cx}" cy="{cy}" r="{ss*1.18:.1f}" fill="none" stroke="{MARS}" stroke-width="{2.4*k:.1f}" opacity="0.8"/>')
            col = MARS
        else:
            o.append(f'<circle cx="{cx}" cy="{cy}" r="{ss*0.72:.1f}" fill="none" stroke="#FFFFFF" stroke-width="{2.4*k:.1f}"/>')
            col = "#FFFFFF"
        g = slot_glyph(sl, cx, cy, ss, col, False).replace('stroke-dasharray="4 3"', '').replace('fill="#1A1F48"', f'fill="{col}"').replace('stroke="#5A64A0"', 'stroke="#16162A"')
        return "".join(o) + g
    return slot_glyph(sl, cx, cy, ss, MARS if state == "own" else "#FFFFFF", state == "own")


def chip(cx, cy, state, scale=1.0, halo=False, tags="small", short=False, price="1,500", swap=None):
    """追套胶囊（PC 440 × 76 / 矮屏 240 × 44），以中心点画；scale = 落定那一下的放大。
    tags：small = 现状绿底小角标 / big = 加强版套装色大角标 / dollar = 矮屏「$」/ dollar_big = 矮屏加强版 / none"""
    w, h = (240, 44) if short else (440, 76)
    w, h = w * scale, h * scale
    k = h / (44 if short else 76)
    x, y = cx - w / 2, cy - h / 2
    o = []
    if halo:
        for i, (r, op) in enumerate(((1.0, 0.16), (0.72, 0.22), (0.45, 0.3))):
            o.append(f'<rect x="{x-26*k*r*2:.1f}" y="{y-20*k*r*2:.1f}" width="{w+52*k*r*2:.1f}" height="{h+40*k*r*2:.1f}" rx="{(h/2+40*k*r):.1f}" fill="{MARS}" opacity="{op}"/>')
        o.append(f'<rect x="{x-6*k:.1f}" y="{y-6*k:.1f}" width="{w+12*k:.1f}" height="{h+12*k:.1f}" rx="{h/2+6*k:.1f}" fill="none" stroke="{MARS}" stroke-width="{4*k:.1f}"/>')
    o += [f'<rect x="{x:.1f}" y="{y+5*k:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{h/2:.1f}" fill="#16162A"/>',
          f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{h/2:.1f}" fill="#1D2350" stroke="{"#FFFFFF" if halo else "#16162A"}" stroke-width="{(3 if halo else 5)*k:.1f}"/>',
          f'<rect x="{x+12*k:.1f}" y="{y+7*k:.1f}" width="{w-24*k:.1f}" height="{h*0.28:.1f}" rx="{h*0.14:.1f}" fill="#FFFFFF" opacity="0.08"/>']
    if short:
        if swap:  # A06 A：落定 3 s 内胶囊自己的字换成提示（不另加横幅，省地方）
            o.append(T(x + 14 * k, y + 18 * k, "MARS SET", 11 * k, "#FFE2C8", 900) + T(x + 14 * k, y + 36 * k, swap, 15 * k, MARS, 900, stroke="#16162A", sw=3))
        else:
            o.append(T(x + 16 * k, y + 18 * k, "CHASING", 11 * k, "#A5ADD6", 800) + T(x + 16 * k, y + 36 * k, "MARS", 16 * k, "#FFFFFF", 900))
        sx, gap, ss = x + 120 * k, 28 * k, 19 * k
    else:
        o.append(set_icon(x + 40 * k, y + h / 2, 22 * k, "mars"))
        o.append(T(x + 76 * k, y + 30 * k, "CHASING", 15 * k, "#A5ADD6", 800) + rlabel(x + 76 * k, y + 62 * k, "MARS", 26 * k, "#FFFFFF", "start"))
        sx, gap, ss = x + 252 * k, 46 * k, 30 * k
    boost = tags in ("big", "dollar_big")
    for i, sl in enumerate(SLOTS4):
        st = state.get(sl, "none")
        c2 = sx + i * gap
        o.append(slot_icon(sl, c2, y + h / 2, ss, st, k, boost))
        if st != "pad":
            continue
        if tags == "small":
            o.append(pill(c2 - 30 * k, y - 22 * k, 60 * k, 22 * k, GREEN, "#16162A", 2.5 * k) + coin(c2 - 17 * k, y - 11 * k, 6 * k)
                     + T(c2 + 5 * k, y - 5 * k, price, 12 * k, "#FFFFFF", 900, "middle", stroke="#16162A", sw=2.5))
        elif tags == "big":
            # 加强：套装色实心 + 白粗描边 + 金币 + 价格 18 号字 + 往下指的小尖，压在槽位正上方
            bw, bh = 86 * k, 34 * k
            o.append(f'<path d="M{c2-7*k:.1f},{y-12*k:.1f} L{c2+7*k:.1f},{y-12*k:.1f} L{c2:.1f},{y-3*k:.1f} Z" fill="{MARS}" stroke="#16162A" stroke-width="{2*k:.1f}"/>')
            o.append(pill(c2 - bw / 2, y - 12 * k - bh, bw, bh, MARS, "#FFFFFF", 3.5 * k) + coin(c2 - bw / 2 + 17 * k, y - 12 * k - bh / 2, 9 * k)
                     + T(c2 + 9 * k, y - 12 * k - bh / 2 + 7 * k, price, 19 * k, "#FFFFFF", 900, "middle", stroke="#16162A", sw=4 * k))
        elif tags == "dollar":
            o.append(f'<circle cx="{c2+9*k:.1f}" cy="{y+5*k:.1f}" r="{7*k:.1f}" fill="{GREEN}" stroke="#16162A" stroke-width="2"/>'
                     + T(c2 + 9 * k, y + 9 * k, "$", 10 * k, "#FFFFFF", 900, "middle"))
        elif tags == "dollar_big":
            o.append(pill(c2 - 19 * k, y - 21 * k, 38 * k, 18 * k, MARS, "#FFFFFF", 2 * k) + T(c2, y - 7.5 * k, "1.5K", 12 * k, "#FFFFFF", 900, "middle", stroke="#16162A", sw=2.5))
    return "".join(o), (sx, gap, y + h / 2)


def beam(x1, y1, x2, y2, k=1.0):
    """槽位 → 价格卡的光线（屏幕层彗星，0.5 s 一次）：亮头 + 渐隐尾 + 到达处星芒。"""
    mx, my = (x1 + x2) / 2 + (x2 - x1) * 0.1, min(y1, y2) + (max(y1, y2) - min(y1, y2)) * 0.35
    d = f"M{x1:.1f},{y1:.1f} Q{mx:.1f},{my:.1f} {x2:.1f},{y2:.1f}"
    return (f'<path d="{d}" fill="none" stroke="{MARS}" stroke-width="{16*k:.1f}" opacity="0.28" stroke-linecap="round"/>'
            f'<path d="{d}" fill="none" stroke="#FFE2C8" stroke-width="{5*k:.1f}" opacity="0.95" stroke-linecap="round" stroke-dasharray="{60*k:.1f} {14*k:.1f} {24*k:.1f} {14*k:.1f}"/>'
            f'<circle cx="{x2:.1f}" cy="{y2:.1f}" r="{20*k:.1f}" fill="url(#glowR)"/>'
            + star4(x2, y2, 16 * k))


def star4(cx, cy, r):
    return (f'<path d="M{cx},{cy-r} L{cx+r*0.22:.1f},{cy-r*0.22:.1f} L{cx+r},{cy} L{cx+r*0.22:.1f},{cy+r*0.22:.1f} L{cx},{cy+r} '
            f'L{cx-r*0.22:.1f},{cy+r*0.22:.1f} L{cx-r},{cy} L{cx-r*0.22:.1f},{cy-r*0.22:.1f} Z" fill="#FFFFFF"/>')


def ribbon(cx, y, msg, s=1.0, sub=None):
    """胶囊上沿的横幅（A）：套装色带 + 白字黑描边 + 两端燕尾。"""
    w = (len(msg) * 19 + 110) * s
    h = 46 * s
    x = cx - w / 2
    o = [f'<path d="M{x-24*s:.1f},{y+8*s:.1f} L{x+6*s:.1f},{y+8*s:.1f} L{x+6*s:.1f},{y+h+6*s:.1f} L{x-24*s:.1f},{y+h+6*s:.1f} L{x-12*s:.1f},{y+h/2+7*s:.1f} Z" fill="#B8401E" stroke="#16162A" stroke-width="{3*s:.1f}"/>',
         f'<path d="M{x+w+24*s:.1f},{y+8*s:.1f} L{x+w-6*s:.1f},{y+8*s:.1f} L{x+w-6*s:.1f},{y+h+6*s:.1f} L{x+w+24*s:.1f},{y+h+6*s:.1f} L{x+w+12*s:.1f},{y+h/2+7*s:.1f} Z" fill="#B8401E" stroke="#16162A" stroke-width="{3*s:.1f}"/>',
         pill(x, y, w, h, MARS, "#16162A", 4 * s), f'<rect x="{x+10*s:.1f}" y="{y+5*s:.1f}" width="{w-20*s:.1f}" height="{14*s:.1f}" rx="{7*s:.1f}" fill="#FFFFFF" opacity="0.25"/>',
         set_icon(x + 28 * s, y + h / 2, 14 * s, "mars"),
         T(cx + 14 * s, y + h * 0.7, msg, 26 * s, "#FFFFFF", 900, "middle", stroke="#16162A", sw=5 * s)]
    if sub:
        o.append(T(cx, y + h + 26 * s, sub, 17 * s, "#FFE2C8", 900, "middle", stroke="#16162A", sw=4 * s))
    return "".join(o)


def banner_b(cx, y, s=1.0, short=False):
    """B 版顶部大横幅：深底 + 套装色粗边 + 标题 +（PC）这次出的两件小卡（部位图标 + 价格）。"""
    if short:
        w, h = 400, 52
    else:
        w, h = 900, 132
    w, h = w * s, h * s
    x = cx - w / 2
    gl = 4 if short else 14
    o = [f'<rect x="{x-gl*s:.1f}" y="{y-gl*s:.1f}" width="{w+2*gl*s:.1f}" height="{h+2*gl*s:.1f}" rx="{30*s:.1f}" fill="{MARS}" opacity="0.22"/>',
         f'<rect x="{x:.1f}" y="{y+6*s:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{22*s:.1f}" fill="#16162A"/>',
         f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{22*s:.1f}" fill="#1A1440" stroke="{MARS}" stroke-width="{5*s:.1f}"/>',
         f'<rect x="{x+4*s:.1f}" y="{y+4*s:.1f}" width="{w-8*s:.1f}" height="{h*0.42:.1f}" rx="{18*s:.1f}" fill="{MARS}" opacity="0.28"/>']
    if short:
        o.append(set_icon(x + 28 * s, y + h / 2, 15 * s, "mars"))
        o.append(T(x + 52 * s, y + 24 * s, "MARS SET PIECES!", 21 * s, "#FFFFFF", 900, stroke="#16162A", sw=4 * s))
        o.append(T(x + 52 * s, y + 43 * s, "TANK + FINS ON THE PADS", 13 * s, "#FFE2C8", 900))
        for i, sl in enumerate(("tank", "fins")):
            c2 = x + w - 62 * s + i * 34 * s
            o.append(f'<circle cx="{c2:.1f}" cy="{y+h/2:.1f}" r="{15*s:.1f}" fill="{MARS}" stroke="#FFFFFF" stroke-width="{2.5*s:.1f}"/>'
                     + slot_icon(sl, c2, y + h / 2, 18 * s, "own").replace(f'fill="{MARS}"', 'fill="#FFFFFF"').split('<circle')[0])
        return "".join(o)
    o.append(set_icon(x + 62 * s, y + 56 * s, 34 * s, "mars"))
    o.append(T(x + 118 * s, y + 58 * s, "MARS SET PIECES!", 42 * s, "#FFFFFF", 900, stroke="#16162A", sw=7 * s))
    o.append(T(x + 120 * s, y + 98 * s, "2 pieces you don't have are on the pads", 20 * s, "#FFE2C8", 800))
    for i, sl in enumerate(("tank", "fins")):
        bx = x + w - 236 * s + i * 116 * s
        o.append(f'<rect x="{bx:.1f}" y="{y+16*s:.1f}" width="{104*s:.1f}" height="{100*s:.1f}" rx="{16*s:.1f}" fill="url(#tc_elite)" stroke="#FFFFFF" stroke-width="{3.5*s:.1f}"/>')
        o.append(slot_glyph(sl, bx + 52 * s, y + 50 * s, 44 * s, MARS, False).replace('stroke-dasharray="4 3"', '').replace('fill="#1A1F48"', f'fill="{MARS}"').replace('stroke="#5A64A0"', 'stroke="#16162A"'))
        o.append(coin(bx + 26 * s, y + 96 * s, 9 * s) + T(bx + 60 * s, y + 103 * s, "1,500", 19 * s, "#FFFFFF", 900, "middle", stroke="#16162A", sw=4 * s))
        o.append(pill(bx + 64 * s, y + 6 * s, 50 * s, 20 * s, "#FF3B4E", "#16162A", 2 * s) + T(bx + 89 * s, y + 21 * s, "NEW", 12 * s, "#FFFFFF", 900, "middle"))
    return "".join(o)


# ---------------------------------------------------------------- PC 场景（1920 × 1080）
def pc_scene(ver):
    o = [world_bg("roll"), hud()]
    for i, (tier, name, price, sp) in enumerate(PADS):
        cx = 560 + i * 200
        o.append(mini_card(cx, 470 + i * 6, 184, tier, name, price, sp is not None, flash=(ver == "A" and sp is not None)))
    state = {"nose": "own", "tank": "pad", "fins": "pad"}
    if ver == "A":
        svg, (sx, gap, sy) = chip(960, 990, state, scale=1.3, halo=True, tags="big")
        o.append(svg)
        o.append(ribbon(960, 790, "MARS SET PIECE x2!", 1.25))
        for sl, pad_i in (("tank", 1), ("fins", 3)):
            i = SLOTS4.index(sl)
            o.append(beam(sx + i * gap, sy - 70, 560 + pad_i * 200, 470 + pad_i * 6 + 96, 1.3))
    else:
        o.append(banner_b(960, 138, 1.0))
        # 横幅 3 s 后缩成一颗光点飞进胶囊（虚线示意），胶囊不放大，只跳 10 px + 槽位弹一下
        o.append(f'<path d="M960,290 Q1060,640 1080,930" fill="none" stroke="#FFE2C8" stroke-width="4" stroke-dasharray="10 10" opacity="0.7"/>'
                 f'<circle cx="1080" cy="930" r="22" fill="url(#glowR)"/>')
        svg, _ = chip(960, 1000, state, scale=1.0, tags="big")
        o.append(svg)
    return "".join(o)


# ---------------------------------------------------------------- A06 场景（705 × 338 GUI 点）
PW, PH, TOP = 705, 338, 58


def phone_bg():
    o = [f'<rect width="{PW}" height="{PH}" fill="#140F3A"/>', stars_bg(PW, 150, 40, 9),
         f'<path d="M0,170 L{PW},158 L{PW},{PH} L0,{PH} Z" fill="#CFCBEA"/>', f'<path d="M0,170 L{PW},158 L{PW},163 L0,175 Z" fill="#9C96D0"/>']
    for k in range(-4, 10):
        o.append(f'<line x1="{k*80}" y1="{PH}" x2="{200+k*52}" y2="166" stroke="#B9B3DE" stroke-width="1.2"/>')
    for i in range(5):
        cx = 170 + i * 82
        o.append(f'<ellipse cx="{cx}" cy="{226+i*2}" rx="30" ry="9" fill="#2C2E52"/>'
                 f'<rect x="{cx-22}" y="{186+i*2}" width="44" height="40" rx="5" fill="#E9E6F6" stroke="#8C86C4" stroke-width="1.5"/>'
                 f'<rect x="{cx-22}" y="{181+i*2}" width="44" height="9" rx="3" fill="#3A3D66"/>')
    o.append(f'<rect x="{590}" y="{196}" width="46" height="46" rx="7" fill="#FFB33D" stroke="#16162A" stroke-width="2.5"/>'
             + T(613, 224, "ROLL", 12, "#FFFFFF", 900, "middle", stroke="#16162A", sw=3))
    o.append('<rect x="360" y="250" width="16" height="28" fill="#2E3247"/><rect x="357" y="222" width="22" height="29" fill="#3E63E0"/><rect x="362" y="207" width="12" height="15" rx="2" fill="#F1C99B"/>')
    # Roblox 顶栏、摇杆、跳跃键（示意）
    o.append(f'<rect width="{PW}" height="{TOP}" fill="#000" opacity="0.35"/>'
             '<rect x="14" y="14" width="30" height="30" rx="8" fill="#FFFFFF" opacity="0.6"/><rect x="52" y="14" width="30" height="30" rx="8" fill="#FFFFFF" opacity="0.6"/>')
    o.append(f'<circle cx="80" cy="{PH-64}" r="46" fill="#FFFFFF" opacity="0.10" stroke="#FFFFFF" stroke-opacity="0.35" stroke-width="2"/>'
             f'<circle cx="80" cy="{PH-64}" r="20" fill="#FFFFFF" opacity="0.30"/>'
             f'<circle cx="{PW-62}" cy="{PH-62}" r="34" fill="#FFFFFF" opacity="0.18" stroke="#FFFFFF" stroke-opacity="0.5" stroke-width="2"/>'
             + T(PW - 62, PH - 57, "JUMP", 12, "#FFFFFF", 900, "middle"))
    # HUD：左磁贴列（U-H1 A）、右上金币
    for i, (lab, col) in enumerate((("INDEX", "#3E8BFF"), ("ROBOTS", "#FF9A2E"), ("PARTS", "#FFC53D"), ("SHOP", "#FF5EC8"))):
        o.append(f'<rect x="6" y="{TOP+6+i*40}" width="36" height="36" rx="8" fill="{col}" stroke="#16162A" stroke-width="2"/>'
                 + T(24, TOP + 47 + i * 40, lab, 7, "#FFFFFF", 900, "middle", stroke="#16162A", sw=2))
    o.append(pill(PW - 150, TOP + 6, 142, 30, "#0F122C", "#16162A", 2.5, 0.92) + vicon("coin", PW - 132, TOP + 21, 22) + rlabel(PW - 116, TOP + 29, "124.9K", 18, "#FFD84A", "start"))
    return "".join(o)


def phone_scene(ver):
    o = [phone_bg()]
    for i, (tier, name, price, sp) in enumerate(PADS):
        cx = 170 + i * 82
        o.append(mini_card(cx, 126 + i * 2, 74, tier, name, price, sp is not None, flash=(ver == "A" and sp is not None)))
    state = {"nose": "own", "tank": "pad", "fins": "pad"}
    ccx, ccy = 409, PH - 30
    if ver == "A":
        svg, (sx, gap, sy) = chip(ccx, ccy - 6, state, scale=1.25, halo=True, tags="dollar_big", short=True, swap="PIECE x2!")
        o.append(svg)
        for sl, pad_i in (("tank", 1), ("fins", 3)):
            i = SLOTS4.index(sl)
            o.append(beam(sx + i * gap, sy - 34, 170 + pad_i * 82, 126 + pad_i * 2 + 36, 0.5))
    else:
        o.append(banner_b(352, TOP + 8, 1.0, short=True))
        svg, _ = chip(ccx, ccy, state, scale=1.0, tags="dollar_big", short=True)
        o.append(svg)
    return "".join(o)


def phone_screen(x, y, sc, body, label):
    w, h = PW * sc, PH * sc
    cid = f"ph{int(x)}_{int(y)}"
    return (f'<rect x="{x-10}" y="{y-10}" width="{w+20:.1f}" height="{h+20:.1f}" rx="26" fill="#05040F" stroke="#3B3580" stroke-width="3"/>'
            f'<clipPath id="{cid}"><rect x="{x}" y="{y}" width="{w:.1f}" height="{h:.1f}" rx="14"/></clipPath>'
            f'<g clip-path="url(#{cid})"><g transform="translate({x} {y}) scale({sc})">{body}</g></g>'
            + text(x, y - 18, label, 18, C["sub"], 700))


def timeline(x, y, w, steps, col):
    """时间轴：steps = [(秒, 标签)]"""
    o = [f'<line x1="{x}" y1="{y}" x2="{x+w}" y2="{y}" stroke="#3B3580" stroke-width="4" stroke-linecap="round"/>']
    tmax = steps[-1][0]
    for i, (t, lab) in enumerate(steps):
        px = x + w * t / tmax
        o.append(f'<circle cx="{px:.1f}" cy="{y}" r="9" fill="{col}" stroke="#16162A" stroke-width="3"/>'
                 + text(px, y - 18, f"{t:g} s", 15, col, 900, "middle")
                 + text(px, y + 32 + (i % 2) * 24, lab, 15, "#E6E3FF", 700, "middle"))
    return "".join(o)


def spec_block(x, y, title, lines, col):
    o = [text(x, y, title, 22, "#FFFFFF", 900)]
    for i, ln in enumerate(lines):
        o.append(f'<circle cx="{x+6}" cy="{y+34+i*27}" r="4" fill="{col}"/>' + text(x + 18, y + 40 + i * 27, ln, 16, "#E6E3FF", 600))
    return "".join(o)


def build():
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">', gdefs(),
         f'<rect width="{W}" height="{H}" fill="#0E0B26"/>', stars_bg(W, H, 140, 5)]
    o.append(sheet_header(W, "U-G5b", "Roll 出套装件 · 追套胶囊提示加强",
                          "制作人 12-14 实测：胶囊「CHASING MARS」只有白圈 + 1,500 小角标，太弱。两版加强方案，PC 和 A06 横屏都要清楚、不挡 ROLL 键和价格卡",
                          "12-14 美术 · 示例：追赤沙、已有鼻锥；这次第 2 台出燃料舱、第 4 台出尾翼"))
    # A
    o.append(pill(40, 136, 64, 40, MARS, None, 0) + text(72, 165, "A", 28, "#FFFFFF", 900, "middle")
             + text(118, 166, "胶囊主导：落定那一下胶囊弹大 1.3 倍 + 套装色光晕，槽位亮起并各飞出一道光到那张价格卡；横幅贴在胶囊上沿", 24, "#FFFFFF", 900))
    sc = 0.56
    o.append(screen(40, 222, sc, pc_scene("A"), "PC 1920 × 1080（按 56%）· 落定后 0.4 s 那一帧"))
    o.append(phone_screen(1176, 222, 1.58, phone_scene("A"), "Galaxy A06 横屏 705 × 338（按 158%）· 同一帧；矮屏不加横幅，胶囊自己的字换成提示 3 s"))
    o.append(timeline(120, 900, 2100, [(0, "落定（和价格卡同拍）"), (0.25, "胶囊 1.0 → 1.3（Back）+ 光晕 + 横幅弹出"),
                                        (0.8, "两道光飞到价格卡，卡白闪一下"), (3.0, "横幅收起、胶囊回 1.0、光晕灭"), (3.4, "之后常驻：大角标 + 双圈脉动")], MARS))
    # B
    by = 1000
    o.append(pill(40, by, 64, 40, "#5CE1FF", None, 0) + text(72, by + 29, "B", 28, "#16162A", 900, "middle")
             + text(118, by + 30, "横幅主导：屏幕上方大横幅列出这次出的套装件（部位 + 价格 + NEW），停 3 s 后缩成光点飞进胶囊；胶囊不放大，只换大角标", 24, "#FFFFFF", 900))
    o.append(screen(40, by + 86, sc, pc_scene("B"), "PC · 落定后 0.5 s（横幅停留中，虚线 = 3 s 后飞进胶囊的路线）"))
    o.append(phone_screen(1176, by + 86, 1.58, phone_scene("B"), "A06 · 横幅放在提示条位置（第二行居中、宽 400，U-H1 定的）"))
    o.append(timeline(120, by + 766, 2100, [(0, "落定"), (0.2, "横幅从上方落下（Back）"), (3.0, "横幅停 3 s（点一下提前收）"),
                                             (3.4, "缩成光点飞进胶囊，胶囊跳 10 px"), (3.6, "槽位各弹一下，之后常驻大角标")], "#5CE1FF"))
    # 说明
    sy = 1990
    o.append(spec_block(40, sy - 40, "A 要点", ["最显眼：动的就是玩家已经在看的胶囊，不新增屏幕位置",
                                              "光线把「胶囊槽位」和「台上哪张卡」连起来，玩家知道去哪买",
                                              "放大 1.3 倍后 PC 572 宽、A06 300 宽，仍在 ROLL 键和跳跃键之间"], MARS))
    o.append(spec_block(820, sy - 40, "B 要点", ["信息最全：一次看清出了几件、哪两件、多少钱",
                                               "顶部横幅不压世界里的卡（卡在屏幕中线附近）",
                                               "A06 横幅只写标题 + 部位小图标，价格看卡；会和其他提示条抢位置"], "#5CE1FF"))
    o.append(spec_block(1600, sy - 40, "两版共用 · 待制作人定", ["槽位角标加大：PC 86 × 34 套装色底 + 金币 + 价格；A06 从「$」改成「1.5K」",
                                                       "光晕 / 角标用了套装色（U-G5 审过「不加套装色」，这里要重新确认；不行就用白 + 品级色）",
                                                       "建议 A：改动小、两种屏都清楚；横幅停留按 3 s（现在 1.5 s）"], "#7CF29A"))
    o.append("</svg>")
    return "".join(o)


if __name__ == "__main__":
    out = OUT_DIR / "U-G5b_追套胶囊提示加强_版式.png"
    render(build(), W, H, str(out))
    print(out)
