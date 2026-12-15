"""U-G5d · 胶囊槽位放大（12-15 制作人：槽位图标太挤、太小，手指点上去会盖住相邻槽位）· 版式。
现状（SetUI 74753）：PC 440 × 76、槽位 30 / 槽距 38、虚线圈 Ø36（相邻圈只隔 2 px）、点按区 38 × 46；
A06 矮屏 240 × 44、槽位 17 / 槽距 21、虚线圈 Ø20、点按区 21 × 32。
两种改法：A 胶囊不变宽、星球圆盘和文字区收窄；B 胶囊加宽（PC 520、A06 320），文字区不动。
手指按下面积按 Ø44（约 7 mm）画。颜色只用现有 UI 色。游戏里的字英文，图外说明中文。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ul_kit import (slot_glyph, sheet_header, T, pill, rlabel, text, render, stars_bg, OUT_DIR)  # noqa: E402
from u_g5_setmark import gdefs, set_icon  # noqa: E402
from u_g5c_chip_buy import dash_ring, bubble, cursor  # noqa: E402

W, H = 2400, 1990
OUT = "#16162A"
YEL = "#FFD84A"
RED = "#FF6B6B"
SLOTS4 = ("nose", "tank", "engine", "fins")
STATE = {"nose": "own", "tank": "own", "engine": "pad", "fins": "pad"}  # 截图里的情况：鼻锥、燃料舱已有，发动机、尾翼台上有

# w, h, 圆盘直径 / 左距, 文字起点 / 宽, CHASING 字号, 星名字号（最小）, 槽位, 槽距, 右距, 圈倍数, 点按区高
GEO = {
    "cur_L": dict(w=440, h=76, disc=56, discX=10, textX=80, textW=200, small=14, name=28, nameMin=28, slot=30, gap=38, right=22, ring=1.2, hitH=46),
    "cur_S": dict(w=240, h=44, disc=34, discX=5, textX=46, textW=100, small=11, name=16, nameMin=12, slot=17, gap=21, right=10, ring=1.2, hitH=32),
    "A_L": dict(w=440, h=76, disc=48, discX=12, textX=68, textW=146, small=13, name=24, nameMin=18, slot=40, gap=52, right=16, ring=1.15, hitH=64),
    "A_S": dict(w=240, h=44, disc=30, discX=4, textX=38, textW=84, small=10, name=14, nameMin=11, slot=22, gap=28, right=6, ring=1.12, hitH=44),
    "B_L": dict(w=520, h=76, disc=56, discX=10, textX=80, textW=200, small=14, name=28, nameMin=20, slot=42, gap=56, right=20, ring=1.15, hitH=64),
    "B_S": dict(w=320, h=44, disc=34, discX=5, textX=46, textW=100, small=11, name=16, nameMin=12, slot=28, gap=42, right=10, ring=1.15, hitH=44),
}


def name_size(g, name):
    s = g["name"]
    while s > g["nameMin"] and len(name) * s * 0.6 > g["textW"]:
        s -= 1
    return s


def chip(x, y, k, g, short, name="RED DUNE", ask=None, hits=False, finger=None, bad=False):
    """胶囊左上角 (x, y)。返回 (svg, 槽位中心表, 上沿 y, 宽)"""
    w, h = g["w"] * k, g["h"] * k
    o = [f'<rect x="{x:.1f}" y="{y+5*k:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{h/2:.1f}" fill="{OUT}"/>',
         f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{h/2:.1f}" fill="#1D2350" stroke="{OUT}" stroke-width="{(2.5 if short else 4)*k:.1f}"/>',
         f'<rect x="{x+10*k:.1f}" y="{y+6*k:.1f}" width="{w-20*k:.1f}" height="{h*0.28:.1f}" rx="{h*0.14:.1f}" fill="#FFFFFF" opacity="0.07"/>']
    o.append(set_icon(x + (g["discX"] + g["disc"] / 2) * k, y + h / 2, g["disc"] / 2 * 0.93 * k, "mars"))
    ns = name_size(g, name)
    tx = x + g["textX"] * k
    if short:
        o.append(T(tx, y + 16 * k, "CHASING", g["small"] * k, "#A5ADD6", 800)
                 + T(tx, y + 34 * k, name, ns * k, "#FFFFFF", 900, stroke=OUT, sw=2.5 * k))
    else:
        o.append(T(tx, y + 26 * k, "CHASING", g["small"] * k, "#A5ADD6", 800) + rlabel(tx, y + 58 * k, name, ns * k, "#FFFFFF", "start"))
    size, gap = g["slot"], g["gap"]
    fx = x + w - (g["right"] + gap * 3 + size) * k
    cy = y + h / 2
    centers = {}
    for i, sl in enumerate(SLOTS4):
        cx = fx + (size / 2 + i * gap) * k
        centers[sl] = cx
        ss = size * k
        if STATE[sl] == "pad":
            o.append(dash_ring(cx, cy, ss * g["ring"] / 2, k * (0.6 if short else 1), bright=(sl == ask)))
            o.append(slot_glyph(sl, cx, cy, ss * 1.12, "#FFFFFF", False).replace('stroke-dasharray="4 3"', '')
                     .replace('fill="#1A1F48"', 'fill="#FFFFFF"').replace('stroke="#5A64A0"', f'stroke="{OUT}"'))
        else:
            o.append(slot_glyph(sl, cx, cy, ss * 1.12, "#FFFFFF", True))
    if hits:  # 亮槽位的点按区（黄虚线框）：宽 = 槽距，相邻两个刚好挨着、不重叠
        for sl in SLOTS4:
            if STATE[sl] == "pad":
                hw, hh = gap * k, g["hitH"] * k
                o.append(f'<rect x="{centers[sl]-hw/2+1:.1f}" y="{cy-hh/2:.1f}" width="{hw-2:.1f}" height="{hh:.1f}" rx="{4*k:.1f}" fill="{YEL}" fill-opacity="0.08" '
                         f'stroke="{RED if bad else YEL}" stroke-width="2" stroke-dasharray="6 4"/>')
    if finger:  # 手指按下 ≈ Ø44 屏幕像素
        r = 22 * k
        cx = centers[finger]
        o.append(f'<circle cx="{cx:.1f}" cy="{cy+4*k:.1f}" r="{r:.1f}" fill="#FFC9A8" fill-opacity="0.38" stroke="#FFB08A" stroke-width="3"/>'
                 + text(cx, cy + 4 * k + r + 22, "手指 Ø44", 16, "#FFC9A8", 800, "middle"))
    return "".join(o), centers, y, w


def frame(x, y, w, h, tag, title, col, body):
    return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="22" fill="#141238" stroke="#2C2870" stroke-width="3"/>'
            + pill(x + 18, y + 16, 26 + len(tag) * 16, 36, col, None, 0) + text(x + 31 + len(tag) * 8, y + 41, tag, 20, OUT, 900, "middle")
            + text(x + 58 + len(tag) * 16, y + 42, title, 22, "#FFFFFF", 900) + body)


def facts(x, y, lines, col="#E6E3FF"):
    return "".join(text(x, y + i * 26, ln, 17, col, 700) for i, ln in enumerate(lines))


def build():
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">', gdefs(),
         f'<rect width="{W}" height="{H}" fill="#0E0B26"/>', stars_bg(W, H, 120, 9)]
    o.append(sheet_header(W, "U-G5d", "胶囊槽位放大 · 两种改法",
                          "制作人 12-15：槽位图标太挤、太小，虚线圈互相贴着，手指点上去会盖住相邻槽位。要求：手机上好点，相邻点按区不重叠；气泡 / 横幅光点 / 跳一下跟着走",
                          "12-15 美术 · 示例：追火星，已有鼻锥 + 燃料舱，发动机 / 尾翼在台上；黄虚线框 = 点按区"))
    rows = [
        ("现状", "#A5ADD6", "cur", "SetUI 74753（截图里的样子）",
         ["槽位 30 · 槽距 38 · 虚线圈 Ø36，相邻圈只隔 2 px", "点按区 38 × 46；图标只占胶囊右边 1/3"],
         ["槽位 17 · 槽距 21 · 圈 Ø20，图标小到只剩轮廓", "点按区 21 × 32，手指一按盖住左右两个"], True),
        ("A", "#7CF29A", "A", "胶囊不变宽：圆盘和文字区收窄，让给槽位",
         ["圆盘 56 → 48；星名 28 → 24（长名自动缩到 18）", "槽位 30 → 40 · 槽距 38 → 52 · 圈 Ø46，圈间隙 6", "点按区 52 × 64"],
         ["圆盘 34 → 30；CHASING 10、星名 14（长名缩到 11）", "槽位 17 → 22 · 槽距 21 → 28 · 圈间隙 3", "点按区 28 × 44：比现在大，但手指仍会压到邻格"], False),
        ("B", "#5CE1FF", "B", "胶囊加宽：文字区不动，多出的宽度全给槽位（推荐）",
         ["胶囊 440 → 520（1080p 下仍不到屏宽 1/3）", "槽位 30 → 42 · 槽距 38 → 56 · 圈 Ø48，圈间隙 8", "点按区 56 × 64"],
         ["胶囊 240 → 320（A06 705 宽：x 192–512，居中）", "槽位 17 → 28 · 槽距 21 → 42 · 圈 Ø32，圈间隙 10", "点按区 42 × 44：手指基本只压一格"], False),
    ]
    y0, rh, gapy = 140, 400, 22
    for r, (tag, col, key, title, pcl, sl, bad) in enumerate(rows):
        fy = y0 + r * (rh + gapy)
        # PC：按 150%
        k = 1.5
        g = GEO[key + "_L"]
        cx0 = 60
        c, cen, top, cw = chip(cx0, fy + 140, k, g, False, ask="engine", hits=True, bad=bad)
        c += bubble(cen["engine"], top, k, "12,400", cx0, cw)
        c += cursor(cen["fins"] + 4, fy + 140 + 46 * k)
        c += facts(cx0, fy + 140 + 76 * k + 46, pcl, "#FFB4B4" if bad else "#E6E3FF")
        o.append(frame(30, fy, 1230, rh, tag, f"PC · {title}", col, c))
        # A06：按 220%，上：RED DUNE + 气泡 + 手指；下：长星名
        k2 = 2.2
        g2 = GEO[key + "_S"]
        ax = 1300
        c, cen, top, cw = chip(ax + 40, fy + 108, k2, g2, True, ask="engine", hits=True, finger="engine", bad=bad)
        c += bubble(cen["engine"], top, k2, "12,400", ax + 40, cw, short=True)
        c2, _, _, _ = chip(ax + 40, fy + 262, k2 * 0.62, g2, True, name="RINGED SATURN")
        c += c2 + text(ax + 40 + g2["w"] * k2 * 0.62 + 14, fy + 262 + 22, "长星名", 16, "#A5ADD6", 700)
        c += facts(ax + 40 + g2["w"] * k2 * 0.62 + 14, fy + 262 + 48, sl[:1], "#FFB4B4" if bad else "#E6E3FF")
        c += facts(ax + 40, fy + 262 + 44 * k2 * 0.62 + 40, sl[1:], "#FFB4B4" if bad else "#E6E3FF")
        o.append(frame(1290, fy, 1080, rh, tag, "A06 矮屏", col, c))
    # ---------------- 底部：A06 整屏示意 + 跟着走的东西
    by = y0 + 3 * (rh + gapy)
    sc = 1.0
    sw_, sh_ = 705 * sc, 338 * sc
    sx, sy = 60, by + 64
    body = [f'<rect x="{sx}" y="{sy}" width="{sw_}" height="{sh_}" rx="12" fill="#1B1F4A" stroke="#3B3580" stroke-width="3"/>']
    # 左侧入口磁贴 / 右上金币 / 摇杆 / 跳跃（Roblox 默认，示意）
    for i in range(4):
        body.append(f'<rect x="{sx+10}" y="{sy+60+i*52}" width="44" height="44" rx="10" fill="#2A2F66" stroke="{OUT}" stroke-width="2"/>')
    body.append(pill(sx + sw_ - 200, sy + 10, 190, 40, "#0F122C", OUT, 2))
    body.append(f'<circle cx="{sx+130}" cy="{sy+sh_-80}" r="56" fill="#FFFFFF" fill-opacity="0.08" stroke="#FFFFFF" stroke-opacity="0.35" stroke-width="3"/>'
                + text(sx + 130, sy + sh_ - 76, "摇杆", 15, "#A5ADD6", 700, "middle"))
    body.append(f'<circle cx="{sx+sw_-80}" cy="{sy+sh_-74}" r="36" fill="#FFFFFF" fill-opacity="0.08" stroke="#FFFFFF" stroke-opacity="0.35" stroke-width="3"/>'
                + text(sx + sw_ - 80, sy + sh_ - 70, "跳", 15, "#A5ADD6", 700, "middle"))
    g = GEO["B_S"]
    c, cen, top, cw = chip(sx + (705 - g["w"]) / 2 * sc, sy + sh_ - (8 + g["h"]) * sc, sc, g, True, ask="engine")
    c += bubble(cen["engine"], top, sc, "12,400", sx + (705 - g["w"]) / 2 * sc, cw, short=True)
    body.append(c)
    gc = GEO["cur_S"]
    body.append(f'<rect x="{sx+(705-gc["w"])/2*sc:.1f}" y="{sy+sh_-(8+gc["h"])*sc:.1f}" width="{gc["w"]*sc:.1f}" height="{gc["h"]*sc:.1f}" rx="{gc["h"]/2*sc:.1f}" '
                f'fill="none" stroke="#FF6B6B" stroke-width="2" stroke-dasharray="5 4"/>')
    body.append(text(sx, sy - 14, "Galaxy A06 横屏 705 × 338（1 : 1）：B 方案 320 × 44 居中、离底 8；红虚线 = 现在的 240 宽", 17, "#C9C4F2", 700))
    body.append(text(sx, sy + sh_ + 30, "两边离摇杆 / 跳跃键都还有空；摇杆、跳跃键位置按 Roblox 默认示意，进 Studio 后在 A06 模拟里实测", 16, "#A5ADD6", 600))
    o.append(f'<rect x="30" y="{by}" width="790" height="560" rx="22" fill="#141238" stroke="#2C2870" stroke-width="3"/>' + "".join(body))
    nx = 860
    o.append(f'<rect x="{nx}" y="{by}" width="1510" height="560" rx="22" fill="#141238" stroke="#2C2870" stroke-width="3"/>')
    notes = [
        ("跟着走（都按槽位中心算，不用另改）", "#7CF29A", [
            "确认气泡：尖对准槽位中心；靠右的尾翼照样往左收，右沿最多超出胶囊 6 px",
            "横幅光点：飞向各槽位中心（实时取格子位置），落点自动跟新位置；光点 26 → 12 的大小不变",
            "跳一下（-74 → -84 → -74）不变；虚线圈脉动、悬停变亮、按下缩 0.85 都不变",
            "点按区 = 槽距 × 胶囊内高（PC 64、A06 44），相邻两个刚好挨着、永不重叠"]),
        ("顺带一起改", "#FFD84A", [
            "已拥有的绿勾缩到图标的 0.32、挪到右下角外沿，不再压住燃料舱的横杠",
            "4/4 ✓ / NEW 角标位置不变（右上角）；CHOOSE A SET（没追套）时整条照旧"]),
        ("要逻辑配合", "#5CE1FF", [
            "B 方案：WorkshopView 的 CHIP_SHORT 240 × 44 → 320 × 44（矮屏胶囊尺寸是逻辑给的 ChipFixed）",
            "A 方案：逻辑不用改；PC 两个方案逻辑都不用改（胶囊宽度美术自己定）"]),
        ("建议", "#FF9BD5", [
            "选 B：A06 点按区 42 宽，手指基本只压一格；A 在 A06 上只到 28，比现在好但还是会压邻格",
            "也可以 PC 用 A（胶囊不变宽）、A06 用 B；两端看起来比例会不一样，不太推荐"]),
    ]
    yy = by + 46
    for head, col, lines in notes:
        o.append(f'<rect x="{nx+24}" y="{yy-20}" width="5" height="{30+26*len(lines)}" rx="2" fill="{col}"/>' + text(nx + 40, yy, head, 20, col, 900))
        for i, ln in enumerate(lines):
            o.append(text(nx + 40, yy + 30 + i * 26, ln, 17, "#E6E3FF", 600))
        yy += 30 + 26 * len(lines) + 22
    o.append("</svg>")
    return "".join(o)


if __name__ == "__main__":
    out = OUT_DIR / "U-G5d_胶囊槽位放大_两种改法_版式.png"
    render(build(), W, H, str(out))
    (pathlib.Path(__file__).parent / "U-G5d_胶囊槽位放大_两种改法_版式.html").write_text(
        f'<!doctype html><meta charset="utf-8"><body style="margin:0;background:#0E0B26">{build()}</body>', encoding="utf-8")
    print(out)
