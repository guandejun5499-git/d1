"""A-F1 简洁版对比稿 ②：其余页面（U2 价格卡、U3 概率牌、U6 开蛋结果、U9 金币包、U10 通行证、U16 结算单、
U11 组装舱、U12 支架升级牌、U15 / U18 / U19 / U20 提示类）。规则同简洁版 ①（a_f1_clean.py）。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from a_f1_clean import *
from a_f1_3_codex_shop import planet, PLANETS

W, H = 2400, 1620
TIERF = {1: ("基础", "#8E9AB0"), 2: ("高级", "#2F7BE8"), 3: ("精英", "#E8B21F"), 4: ("史诗", "#8A4DE8"), 5: ("传说", "#F08A1F")}


# ---------------------------------------------------------------- U2 价格卡
def s_price(x, y, w, h):
    o = []
    cards = [(2, "后掠尾翼", "300", None), (3, "黄金鼻锥", "1,500", None), (4, "离子发动机", "5,600", None),
             (1, "基础尾翼", None, None), (5, "王冠鼻锥", "15,000", None), (5, "曲率发动机", "21,000", "18,600")]
    cw, ch = (w - 2 * 20) / 3, 150
    for i, (t, nm, pr, short) in enumerate(cards):
        bx = x + (i % 3) * (cw + 20)
        by = y + 10 + (i // 3) * (ch + 50)
        o.append(f'<rect x="{bx:.1f}" y="{by+5}" width="{cw:.1f}" height="{ch}" rx="18" fill="{OUT}"/>')
        o.append(f'<rect x="{bx:.1f}" y="{by}" width="{cw:.1f}" height="{ch}" rx="18" fill="{TIERF[t][1]}" stroke="{OUT}" stroke-width="4"/>')
        o.append(rlabel(bx + cw / 2, by + 56, nm, 26))
        if pr is None:
            o.append(rlabel(bx + cw / 2, by + 108, "不出售", 22, "#E6ECF5"))
        else:
            tw = len(pr) * 15
            o.append(vicon("coin", bx + cw / 2 - tw / 2 - 14, by + 98, 34) + rlabel(bx + cw / 2 - tw / 2 + 6, by + 110, pr, 30, "#FF6B6B" if short else "#FFE45C", "start"))
        if short:
            o.append(rlabel(bx + 10, by + ch + 36, f"还差 {short}", 18, "#FF8A8A", "start"))
            o.append(fbtn(bx + cw - 120, by + ch + 12, 120, 36, "获取", "green", size=17))
    return "".join(o)


# ---------------------------------------------------------------- U3 概率牌
def s_odds(x, y, w, h):
    o = [fpanel(x, y, w, h, "概率", close=False)]
    o.append(vicon("clover", x + w - 110, y + 40, 40) + rlabel(x + w - 26, y + 52, "1x", 26, "#7CF29A", "end"))
    for i, pc in enumerate((48.8, 32.0, 13.0, 5.0, 1.2)):
        nm, col = TIERF[i + 1]
        ry = y + 86 + i * 64
        o.append(f'<circle cx="{x+44}" cy="{ry+24}" r="13" fill="{col}" stroke="{OUT}" stroke-width="3.5"/>')
        o.append(rlabel(x + 70, ry + 34, nm, 24, "#FFFFFF", "start"))
        o.append(rlabel(x + w - 28, ry + 36, f"{pc}%", 28, col if i else "#C9D1E0", "end"))
    return "".join(o)


# ---------------------------------------------------------------- U6 开蛋结果
def s_result(x, y, w, h):
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="24" fill="#070820" stroke="{OUT}" stroke-width="5"/>']
    o.append(rlabel(x + w / 2, y + 62, "获得！", 44, "#FFE45C"))
    cards = [(E3.ROWS[1][4][0], False), (E3.ROWS[1][4][2], True), (E3.ROWS[1][4][0], False)]
    cw, ch = 230, 250
    for i, (sp, new) in enumerate(cards):
        bx = x + w / 2 - 1.5 * cw - 24 + i * (cw + 24)
        by = y + 90
        o.append(fcard(bx, by, cw, ch, RARF[sp["rar"]]))
        o.append(E3.robot(bx + cw / 2, by + 110, 48 * sp.get("scale", 1.0), sp))
        o.append(rlabel(bx + cw / 2, by + ch - 24, sp["name"], 24))
        if new:
            o.append(f'<rect x="{bx+cw-76}" y="{by-14}" width="70" height="30" rx="15" fill="#FF3B5C" stroke="{OUT}" stroke-width="3"/>' + rlabel(bx + cw - 41, by + 8, "NEW", 17))
    o.append(fbtn(x + w / 2 - 240, y + h - 82, 220, 60, "装备", "green", size=26))
    o.append(fbtn(x + w / 2 + 20, y + h - 82, 220, 60, "好的", "blue", size=26))
    return "".join(o)


# ---------------------------------------------------------------- U9 金币包
def s_coins(x, y, w, h):
    o = [fpanel(x, y, w, h, "金币包")]
    packs = [("30K", "#2F7BE8", 1), ("90K", "#8A4DE8", 2), ("240K", "#F08A1F", 3)]
    cw = (w - 48 - 32) / 3
    for i, (amt, col, n) in enumerate(packs):
        bx = x + 24 + i * (cw + 16)
        by = y + 86
        chh = h - 110
        o.append(fcard(bx, by, cw, chh, col))
        for k in range(n):
            o.append(vicon("coins", bx + cw / 2 + (k - (n - 1) / 2) * 44, by + 110 - (k % 2) * 16, 70 + (n - 1) * 6))
        o.append(rlabel(bx + cw / 2, by + 210, amt, 42, "#FFE45C"))
        o.append(fbtn(bx + 16, by + chh - 72, cw - 32, 54, "R$", "green", icon="robux", size=22))
    return "".join(o)


# ---------------------------------------------------------------- U10 通行证
def s_pass(x, y, w, h):
    o = [fpanel(x, y, w, h, "通行证")]
    rows = [("coins", "金钱", "×2", False), ("clover", "幸运", "×2", False), ("dice", "额外点位", "+1", True), ("bot", "装备位", "+1", False)]
    for i, (ic, nm, ef, own) in enumerate(rows):
        ry = y + 84 + i * 88
        o.append(frow(x + 24, ry, w - 48, 76))
        o.append(vicon(ic, x + 72, ry + 38, 56))
        o.append(rlabel(x + 116, ry + 50, nm, 26, "#FFFFFF", "start"))
        o.append(rlabel(x + w - 250, ry + 52, ef, 32, "#7CF29A", "end"))
        if own:
            o.append(fbtn(x + w - 214, ry + 14, 170, 48, "已拥有", "gray", size=20))
        else:
            o.append(fbtn(x + w - 214, ry + 14, 170, 48, "R$", "green", icon="robux", size=20))
    return "".join(o)


# ---------------------------------------------------------------- U16 结算单
def s_receipt(x, y, w, h, crash=False):
    o = [fpanel(x, y, w, h, "坠毁" if crash else "木星 ✓", close=False)]
    if not crash:
        rows = [("门和圈", "+5,250"), ("回收", "+2,060"), ("加成", "×1.83 ×2")]
        for i, (a, b) in enumerate(rows):
            ry = y + 86 + i * 56
            o.append(rlabel(x + 28, ry + 30, a, 22, MUTED, "start") + rlabel(x + w - 28, ry + 30, b, 24, "#FFFFFF", "end"))
        o.append(f'<line x1="{x+24}" y1="{y+262}" x2="{x+w-24}" y2="{y+262}" stroke="{LINE}" stroke-width="3"/>')
        o.append(vicon("coins", x + 60, y + 312, 54) + rlabel(x + w - 28, y + 328, "26,755", 46, "#FFD84A", "end"))
        o.append(fbtn(x + 24, y + h - 84, w - 48, 60, "领取", "gold", size=26))
    else:
        o.append(vicon("wrench", x + w / 2, y + 150, 110))
        o.append(rlabel(x + w / 2, y + 250, "保底", 24, MUTED))
        o.append(vicon("coins", x + w / 2 - 80, y + 302, 50) + rlabel(x + w / 2 - 48, y + 318, "+600", 46, "#FFD84A", "start"))
        o.append(fbtn(x + 24, y + h - 84, w - 48, 60, "好的", "blue", size=26))
    return "".join(o)


# ---------------------------------------------------------------- U11 组装舱
def s_workshop(x, y, w, h):
    o = [fpanel(x, y, w, h, "组装舱")]
    for i, (ic, act) in enumerate((("鼻锥", False), ("燃料舱", False), ("发动机", True), ("尾翼", False))):
        bx = x + 180 + i * 130
        o.append(f'<rect x="{bx}" y="{y+22}" width="118" height="40" rx="20" fill="{FLAT["blue"] if act else ROW}" stroke="{OUT}" stroke-width="3.5"/>'
                 + rlabel(bx + 59, y + 50, ic, 18, "#FFFFFF" if act else MUTED))
    cw = 128
    for i, (t, nm) in enumerate(((1, "基础"), (2, "涡轮"), (3, "等离子"), (4, "离子"), (5, "曲率"))):
        bx = x + 24 + i * (cw + 12)
        by = y + 86
        o.append(fcard(bx, by, cw, 170, TIERF[t][1]))
        o.append(R5.part_icon(2, t, bx + cw / 2, by + 100, 13))
        o.append(rlabel(bx + cw / 2, by + 150, nm, 20))
        if t == 4:
            o.append(f'<circle cx="{bx+cw-16}" cy="{by+16}" r="16" fill="#2FD36B" stroke="{OUT}" stroke-width="3.5"/><path d="M{bx+cw-24},{by+16} L{bx+cw-18},{by+22} L{bx+cw-8},{by+10}" fill="none" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round"/>')
    # 航线
    rx = x + 24 + 5 * (cw + 12) + 16
    rw = x + w - 24 - rx
    ly = y + 130
    seg = (rw - 40) / 5
    o.append(f'<line x1="{rx+20}" y1="{ly}" x2="{rx+rw-20}" y2="{ly}" stroke="{OUT}" stroke-width="10" stroke-linecap="round"/>')
    o.append(f'<line x1="{rx+20}" y1="{ly}" x2="{rx+20+seg*2}" y2="{ly}" stroke="#FFD25A" stroke-width="5" stroke-linecap="round"/>')
    for i, (nm, base, dark, ring) in enumerate(PLANETS):
        px = rx + 20 + seg * i
        o.append(planet(px, ly, 26 if i == 2 else 11, base, dark, None, sil=i > 2))
    o.append(rlabel(rx + 20 + seg * 2, ly + 62, "木星 ×3", 22, "#FFD84A"))
    # Δv
    dy = y + 230
    o.append(f'<rect x="{rx}" y="{dy}" width="{rw}" height="22" rx="11" fill="{ROW}" stroke="{OUT}" stroke-width="3.5"/>')
    o.append(f'<rect x="{rx}" y="{dy}" width="{rw*1120/2400:.1f}" height="22" rx="11" fill="#56E0FF" stroke="{OUT}" stroke-width="3.5"/>')
    for th in (270, 600, 900, 1350, 1780, 2200):
        mx = rx + rw * th / 2400
        o.append(f'<line x1="{mx:.1f}" y1="{dy-4}" x2="{mx:.1f}" y2="{dy+26}" stroke="#FFFFFF" stroke-width="3"/>')
    o.append(rlabel(rx, dy - 10, "Δv 1,120", 18, "#FFFFFF", "start"))
    o.append(fbtn(x + w / 2 - 150, y + h - 88, 300, 66, "发射！", "orange", size=30))
    return "".join(o)


# ---------------------------------------------------------------- U12 支架升级牌
def s_bracket(x, y, w, h):
    o = [fpanel(x, y, w, h, "回收支架 L6", close=False)]
    for i, (a, b) in enumerate((("固定奖金", "9,000"), ("分成", "25%"), ("完美窗口", "0.48 s"))):
        ry = y + 84 + i * 74
        o.append(frow(x + 24, ry, w - 48, 62))
        o.append(rlabel(x + 44, ry + 41, a, 22, MUTED, "start") + rlabel(x + w - 44, ry + 43, b, 28, "#7CF29A", "end"))
    o.append(fbtn(x + 24, y + h - 84, w - 48, 62, "300,000", "orange", icon="coin", size=26))
    return "".join(o)


# ---------------------------------------------------------------- 提示类（U15 / U18 / U19 / U20）
def s_tips(x, y, w, h):
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="24" fill="#1C2260" stroke="{OUT}" stroke-width="5"/>']
    # U19
    o.append(f'<rect x="{x+24}" y="{y+24}" width="{w-48}" height="110" rx="20" fill="{PNL}" stroke="{OUT}" stroke-width="4"/>')
    o.append(planet(x + 84, y + 79, 30, *PLANETS[2][1:]))
    o.append(rlabel(x + 136, y + 76, "木星已解锁！", 34, "#FFE45C", "start"))
    o.append(rlabel(x + 136, y + 114, "新蛋开放 · 装备位 +1", 20, "#FFFFFF", "start"))
    o.append(T(x + w - 34, y + 158, "U19", 14, MUTED, 900, "end"))
    # U18
    for i, (ic, lab, col) in enumerate((("potion", "04:32", "#2FD36B"), ("coins", "×2", "#FFC21F"), ("clover", "×2", "#2FD36B"))):
        bx = x + 40 + i * 92
        o.append(f'<rect x="{bx}" y="{y+180}" width="76" height="76" rx="18" fill="{PNL}" stroke="{OUT}" stroke-width="4"/>')
        o.append(vicon(ic, bx + 38, y + 214, 52) + rlabel(bx + 38, y + 280, lab, 18, "#FFFFFF"))
    o.append(T(x + 40, y + 316, "U18", 14, MUTED, 900))
    # U15
    o.append(rlabel(x + w - 150, y + 224, "PERFECT", 34, "#7CF29A"))
    o.append(vicon("coin", x + w - 196, y + 258, 30) + rlabel(x + w - 176, y + 270, "+300", 28, "#FFD84A", "start"))
    o.append(T(x + w - 34, y + 316, "U15 掠过门（小一号）", 14, MUTED, 900, "end"))
    # U20
    ax, ay = x + w / 2 + 20, y + h - 70
    o.append(f'<path d="M{ax-20},{ay-60} L{ax+20},{ay-60} L{ax+20},{ay-14} L{ax+40},{ay-14} L{ax},{ay+26} L{ax-40},{ay-14} L{ax-20},{ay-14} Z" fill="#FFE45C" stroke="{OUT}" stroke-width="5" stroke-linejoin="round"/>')
    o.append(rlabel(ax - 60, ay - 20, "蛋台", 24, "#FFFFFF", "end"))
    o.append(T(ax + 60, ay - 20, "U20", 14, MUTED, 900))
    return "".join(o)


def build():
    o = [f'<rect width="{W}" height="{H}" fill="{BG}"/>']
    o.append(T(32, 64, "A-F1 · 简洁版（对比稿 ②：其余页面）", 40, "#FFFFFF", 900))
    o.append(T(34, 100, "规则同简洁版 ①：保留粗黑描边图标 / 按钮和白字黑描边；去掉外发光、渐变、光芒、装饰和说明字；纯色；每屏只留关键信息", 18, MUTED, 700))
    r1, r2, r3 = 158, 650, 1142
    hh = 450
    o.append(head(32, r1 - 14, "U2 · 部件价格卡（含买不起）"))
    o.append(s_price(32, r1, 760, hh))
    o.append(head(816, r1 - 14, "U3 · 概率牌"))
    o.append(s_odds(816, r1, 420, hh))
    o.append(head(1260, r1 - 14, "U6 · 开蛋结果"))
    o.append(s_result(1260, r1, 1108, hh))
    o.append(head(32, r2 - 14, "U9 · 金币包"))
    o.append(s_coins(32, r2, 720, hh))
    o.append(head(776, r2 - 14, "U10 · 通行证"))
    o.append(s_pass(776, r2, 720, hh))
    o.append(head(1520, r2 - 14, "U16 · 结算单（正常 / 坠毁）"))
    o.append(s_receipt(1520, r2, 412, hh))
    o.append(s_receipt(1956, r2, 412, hh, crash=True))
    o.append(head(32, r3 - 14, "U11 · 组装舱"))
    o.append(s_workshop(32, r3, 1180, hh))
    o.append(head(1236, r3 - 14, "U12 · 支架升级牌"))
    o.append(s_bracket(1236, r3, 470, hh))
    o.append(head(1730, r3 - 14, "提示类（U19 / U18 / U15 / U20）"))
    o.append(s_tips(1730, r3, 638, hh))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(o)}</svg>'


if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / "A-F1_简洁版对比_2.png"
    render(build(), W, H, str(out))
    print(out)
