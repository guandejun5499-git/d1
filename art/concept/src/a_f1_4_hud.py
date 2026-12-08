"""A-F1 M2 UI 套件 ④：HUD 与组装（U13 金币计数器、U14 左侧入口栏、U17 星鲲横幅、U18 Buff 图标、U19 解锁提示、U20 引导箭头、
U16 结算单、U15 掠过门判定、U11 组装舱面板、U12 支架升级牌）。数值取自经济数值表 v3 第 1、2、5 节（结算单为示例）。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ui_kit import *
import a_c5_roll_area as R5
import a_e3_robots as E3
from a_f1_2_bots_sell import section, tab, egg as egg2
from a_f1_3_codex_shop import planet, PLANETS

W, H = 2400, 1560


def utag(x, y, s):
    """标注小牌：U 编号。"""
    w = len(s) * 11 + 18
    return f'<rect x="{x}" y="{y}" width="{w}" height="24" rx="12" fill="#FF3B8E" stroke="{OUT}" stroke-width="2.5"/>' + rlabel(x + w / 2, y + 18, s, 14)


def counter(x, y, txt):
    return (f'<rect x="{x}" y="{y+4}" width="300" height="64" rx="32" fill="{OUT}"/>'
            f'<rect x="{x}" y="{y}" width="300" height="64" rx="32" fill="#141836" stroke="{OUT}" stroke-width="4"/>'
            + vicon("coins", x + 36, y + 32, 58) + rlabel(x + 72, y + 46, txt, 36, "#FFD84A", "start")
            + f'<circle cx="{x+268}" cy="{y+35}" r="24" fill="{OUT}"/>'
            + f'<circle cx="{x+268}" cy="{y+32}" r="24" fill="#2FD36B" stroke="{OUT}" stroke-width="4"/>'
            + f'<path d="M{x+268},{y+20} L{x+268},{y+44} M{x+256},{y+32} L{x+280},{y+32}" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round"/>')


def buff(cx, cy, icon, label, sub=None, col="#2FD36B"):
    o = [f'<rect x="{cx-30}" y="{cy-26}" width="60" height="60" rx="14" fill="{OUT}"/>',
         f'<rect x="{cx-30}" y="{cy-30}" width="60" height="60" rx="14" fill="#141836" stroke="{col}" stroke-width="4"/>',
         vicon(icon, cx, cy - 2, 44)]
    if label:
        o.append(rlabel(cx + 18, cy + 26, label, 15, "#FFFFFF", "middle"))
    if sub:
        o.append(rlabel(cx, cy + 52, sub, 16, "#7CF29A"))
    return "".join(o)


# ---------------------------------------------------------------- HUD 合成画面
def hud(x, y, w, h):
    o = [f'<clipPath id="hudc"><rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20"/></clipPath><g clip-path="url(#hudc)">']
    gid = uid("sky")
    o.append(f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0E1240"/><stop offset="0.6" stop-color="#2A2A7A"/><stop offset="1" stop-color="#4A3A9A"/></linearGradient>')
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="url(#{gid})"/>')
    o.append(f'<g transform="translate({x} {y})">{stars(w, h * 0.55, 90, 5)}</g>')
    # 地面 + 家园道具
    gy = y + h * 0.66
    o.append(f'<path d="M{x},{gy} L{x+w},{gy-40} L{x+w},{y+h} L{x},{y+h} Z" fill="#3A4A7A"/>')
    o.append(f'<path d="M{x},{gy} L{x+w},{gy-40}" stroke="#6A7ABF" stroke-width="4"/>')
    for k in range(9):
        xx = x + k * w / 8
        o.append(f'<path d="M{xx},{gy-k*5} L{xx-120},{y+h}" stroke="#2E3B66" stroke-width="2"/>')
    # 发射台 + 火箭
    px, py = x + w * 0.84, gy - 40
    o.append(f'<ellipse cx="{px}" cy="{py+20}" rx="120" ry="26" fill="#2A3360" stroke="{OUT}" stroke-width="4"/>')
    o.append(vicon("rocket", px, py - 90, 190))
    # 蛋台（U20 指向）
    ex, ey = x + 330, gy + 70
    o.append(f'<ellipse cx="{ex}" cy="{ey+40}" rx="90" ry="22" fill="#2A3360" stroke="{OUT}" stroke-width="4"/>')
    o.append(f'<ellipse cx="{ex}" cy="{ey+34}" rx="90" ry="22" fill="#4A5AA8" stroke="#56E0FF" stroke-width="3"/>')
    o.append(egg2(ex, ey - 26, 110, "moon"))
    # 玩家
    bx, by = x + 520, gy + 60
    o.append(f'<rect x="{bx-14}" y="{by-50}" width="28" height="34" rx="4" fill="#3E63E0" stroke="{OUT}" stroke-width="3"/>'
             f'<rect x="{bx-11}" y="{by-76}" width="22" height="24" rx="4" fill="#F1C99B" stroke="{OUT}" stroke-width="3"/>'
             f'<rect x="{bx-13}" y="{by-16}" width="12" height="28" fill="#2E3247" stroke="{OUT}" stroke-width="3"/><rect x="{bx+1}" y="{by-16}" width="12" height="28" fill="#2E3247" stroke="{OUT}" stroke-width="3"/>')
    o.append("</g>")
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="none" stroke="{OUT}" stroke-width="5"/>')
    # U17 横幅
    o.append(f'<rect x="{x+w/2-330}" y="{y+22}" width="660" height="70" rx="20" fill="{OUT}"/>')
    o.append(f'<rect x="{x+w/2-330}" y="{y+18}" width="660" height="70" rx="20" fill="#2A1A5E" stroke="{OUT}" stroke-width="4"/>')
    o.append(f'<rect x="{x+w/2-322}" y="{y+24}" width="644" height="20" rx="10" fill="#FFFFFF" opacity="0.12"/>')
    o.append(rlabel(x + w / 2 - 300, y + 64, "星鲲将在 20 秒后游过木星轨道！", 26, "#FFFFFF", "start"))
    o.append(button(x + w / 2 + 170, y + 30, 140, 46, "00:20", "gold", size=22, glow=False))
    o.append(utag(x + w / 2 - 330, y + 96, "U17 横幅"))
    # U13 金币计数器 + U18 buff
    o.append(counter(x + w - 330, y + 22, "124.9K"))
    o.append(utag(x + w - 330, y + 94, "U13 「+」打开金币包"))
    o.append(buff(x + w - 300, y + 160, "potion", None, "04:32"))
    o.append(buff(x + w - 220, y + 160, "coins", "×2", None, "#FFD25A"))
    o.append(buff(x + w - 140, y + 160, "clover", "×2", None, "#7CF29A"))
    o.append(utag(x + w - 330, y + 228, "U18 药水倒计时 · 通行证生效"))
    # U14 入口栏
    for i, (ic, lab, col, dot) in enumerate((("book", "图鉴", "blue", 2), ("bot", "背包", "orange", None), ("basket", "商店", "pink", "!"))):
        o.append(tile(x + 80, y + 200 + i * 150, 96, ic, lab, col, dot if dot != "!" else None))
        if dot == "!":
            o.append(reddot(x + 124, y + 156 + i * 150, None))
    o.append(utag(x + 24, y + 640, "U14 入口栏 · 红点"))
    # U19 解锁提示（中央）
    cx, cy = x + w / 2 + 40, y + 330
    for k in range(16):
        a0, a1 = math.radians(k * 22.5), math.radians(k * 22.5 + 9)
        o.append(f'<path d="M{cx},{cy} L{cx+math.cos(a0)*300:.1f},{cy+math.sin(a0)*170:.1f} L{cx+math.cos(a1)*300:.1f},{cy+math.sin(a1)*170:.1f} Z" fill="#FFE88C" opacity="0.18"/>')
    o.append(planet(cx - 210, cy - 6, 44, *PLANETS[2][1:]))
    o.append(rlabel(cx + 30, cy + 4, "木星已解锁！", 58, "#FFE45C"))
    o.append(rlabel(cx + 30, cy + 52, "新的机器人蛋开放 · 装备位 +1", 26, "#FFFFFF"))
    o.append(utag(cx - 120, cy + 70, "U19 屏幕中央弹一次，2.5 秒"))
    # U20 引导箭头 → 蛋台
    ax, ay = ex, ey - 150
    o.append(f'<path d="M{ax-26},{ay-70} L{ax+26},{ay-70} L{ax+26},{ay-10} L{ax+50},{ay-10} L{ax},{ay+40} L{ax-50},{ay-10} L{ax-26},{ay-10} Z" fill="{OUT}" transform="translate(0 5)"/>')
    o.append(f'<path d="M{ax-26},{ay-70} L{ax+26},{ay-70} L{ax+26},{ay-10} L{ax+50},{ay-10} L{ax},{ay+40} L{ax-50},{ay-10} L{ax-26},{ay-10} Z" fill="#FFE45C" stroke="{OUT}" stroke-width="5" stroke-linejoin="round"/>')
    o.append(f'<rect x="{ax-150}" y="{ay-150}" width="300" height="62" rx="18" fill="#FFFFFF" stroke="{OUT}" stroke-width="4"/>')
    o.append(T(ax, ay - 124, "机器人蛋台在这里！", 20, OUT, 900, "middle"))
    o.append(T(ax, ay - 100, "攒到 500 金币抽一个", 14, "#5A6080", 800, "middle"))
    o.append(utag(ax + 60, ay - 30, "U20 引导箭头（各弹一次）"))
    o.append(T(x + w - 20, y + h - 16, "同屏元素仅为示意，实际 U17 / U19 / U20 不会同时出现", 13, "#FFFFFF", 700, "end", stroke=OUT, sw=3))
    return "".join(o)


# ---------------------------------------------------------------- U16 结算单
def receipt(x, y, w, h, crash=False):
    o = [glass(x, y, w, h)]
    if not crash:
        o.append(rlabel(x + w / 2, y + 54, "木星 ✓", 34, "#7CF29A"))
        rows = [("掠过门 ×2", "+450"), ("绕木星 3 圈", "+4,800"), ("回收", "+2,060")]
        ry = y + 92
        for lab, v in rows:
            o.append(rlabel(x + 24, ry + 26, lab, 20, "#FFFFFF", "start") + rlabel(x + w - 24, ry + 28, v, 24, "#FFD84A", "end"))
            ry += 50
        ry += 6
        o.append(rlabel(x + 24, ry + 18, "加成", 18, "#56E0FF", "start"))
        chips = [("bot", "机器人 +65%"), ("book", "图鉴 +18%"), ("coins", "金钱 ×2")]
        cx = x + 24
        ry += 30
        for ic, lab in chips:
            cw = len(lab) * 11 + 42
            o.append(f'<rect x="{cx}" y="{ry}" width="{cw}" height="38" rx="19" fill="#1A1F48" stroke="{OUT}" stroke-width="3"/>' + vicon(ic, cx + 20, ry + 19, 28) + T(cx + 36, ry + 25, lab, 12, INK, 900))
            cx += cw + 6
        ry += 58
        o.append(f'<rect x="{x+16}" y="{ry}" width="{w-32}" height="76" rx="18" fill="#2A2010" stroke="#FFD25A" stroke-width="3"/>')
        o.append(T(x + 32, ry + 46, "合计", 20, "#FFE88C", 900))
        o.append(vicon("coins", x + w - 230, ry + 38, 50) + rlabel(x + w - 32, ry + 54, "26,755", 40, "#FFD84A", "end"))
        o.append(button(x + w / 2 - 110, y + h - 74, 220, 56, "领取", "gold", size=24))
    else:
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#3A0E1A" opacity="0.35"/>')
        o.append(vicon("wrench", x + w / 2, y + 120, 110))
        o.append(rlabel(x + w / 2, y + 230, "坠毁", 44, "#FF6B7A"))
        o.append(f'<rect x="{x+16}" y="{y+300}" width="{w-32}" height="96" rx="18" fill="#2A2010" stroke="#FFD25A" stroke-width="3"/>')
        o.append(T(x + w / 2, y + 334, "保底金币", 18, "#FFE88C", 900, "middle"))
        o.append(vicon("coins", x + w / 2 - 90, y + 368, 44) + rlabel(x + w / 2 - 60, y + 382, "+600", 38, "#FFD84A", "start"))
        o.append(button(x + w / 2 - 110, y + h - 74, 220, 56, "好的", "blue", size=24))
    return "".join(o)


# ---------------------------------------------------------------- U15 掠过门判定
def gate_fx(x, y, w, h):
    o = [glass(x, y, w, h)]
    half = w / 2
    for i, (title, scale, word, coin_, col) in enumerate((("绕圈门（现有）", 1.0, "PERFECT", "+1,200", "#7CF29A"), ("掠过门（新）· 小一号", 0.72, "PERFECT", "+300", "#7CF29A"))):
        cx = x + half * i + half / 2
        o.append(T(cx, y + 36, title, 16, INK if i else MUTED, 900, "middle"))
        r = 66 * scale
        cy = y + 132
        o.append(f'<circle cx="{cx}" cy="{cy}" r="{r:.1f}" fill="none" stroke="{OUT}" stroke-width="{14*scale:.1f}"/>')
        o.append(f'<circle cx="{cx}" cy="{cy}" r="{r:.1f}" fill="none" stroke="#56E0FF" stroke-width="{7*scale:.1f}"/>')
        for k in range(3):
            o.append(f'<circle cx="{cx-24*scale+k*24*scale:.1f}" cy="{cy+r+24*scale:.1f}" r="{7*scale:.1f}" fill="{"#FFE45C" if k == 2 else "#FFFFFF"}" stroke="{OUT}" stroke-width="2.5"/>')
        o.append(rlabel(cx, cy - 8, word, int(40 * scale), col))
        o.append(vicon("coin", cx - 34 * scale, cy + 30 * scale, 34 * scale) + rlabel(cx - 14 * scale, cy + 42 * scale, coin_, int(28 * scale), "#FFD84A", "start"))
    o.append(T(x + w / 2, y + h - 16, "节拍提示「嘀、嘀、叮」和判定同绕圈门；飘字缩到 72%；进入狂热时字变彩虹", 13, MUTED, 700, "middle"))
    return "".join(o)


# ---------------------------------------------------------------- U11 组装舱
def workshop(x, y, w, h):
    o = [glass(x, y, w, h, "组装舱", None, close=True)]
    for i, (lab, act) in enumerate((("鼻锥", False), ("燃料舱", False), ("发动机", True), ("尾翼", False))):
        o.append(tab(x + 24 + i * 132, y + 70, 122, 40, lab, act))
    cards = [(1, "基础发动机", "推力 14", "×∞", False), (2, "涡轮发动机", "推力 22", "×1", False), (3, "等离子发动机", "推力 20 · 效率 ×1.35", "×2", False),
             (4, "离子发动机", "推力 36 · 速度 ×1.75", "×1", True), (5, "曲率发动机", "推力 52 · 速度 ×2.0", "×1", False)]
    cw = 176
    for i, (t, nm, st, cnt, eq) in enumerate(cards):
        bx = x + 24 + i * (cw + 12)
        by = y + 128
        ch = 230
        if t >= 4:
            o.append(f'<rect x="{bx-5}" y="{by-5}" width="{cw+10}" height="{ch+10}" rx="20" fill="{PART[t][1] if t == 4 else "#FF9A2E"}" opacity="0.45" filter="url(#blur8)"/>')
        o.append(f'<rect x="{bx}" y="{by+4}" width="{cw}" height="{ch}" rx="16" fill="{OUT}"/>')
        o.append(f'<rect x="{bx}" y="{by}" width="{cw}" height="{ch}" rx="16" fill="url(#part_{t})" stroke="{OUT}" stroke-width="4"/>')
        if t == 5:
            o.append(f'<rect x="{bx+4}" y="{by+4}" width="{cw-8}" height="{ch-8}" rx="13" fill="none" stroke="url(#rainbowH)" stroke-width="4"/>')
        o.append(R5.part_icon(2, t, bx + cw / 2, by + 120, 18))
        o.append(rlabel(bx + cw / 2, by + 160, nm, 17))
        o.append(f'<rect x="{bx+8}" y="{by+8}" width="50" height="26" rx="13" fill="{OUT}"/>' + rlabel(bx + 33, by + 27, cnt, 15))
        if eq:
            o.append(f'<circle cx="{bx+cw-20}" cy="{by+20}" r="18" fill="#2FD36B" stroke="{OUT}" stroke-width="4"/><path d="M{bx+cw-29},{by+20} L{bx+cw-22},{by+27} L{bx+cw-10},{by+13}" fill="none" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round"/>')
    # 航线预览
    rx = x + 24 + 5 * (cw + 12) + 10
    rw = x + w - 24 - rx
    o.append(f'<rect x="{rx}" y="{y+70}" width="{rw}" height="{h-94}" rx="16" fill="#141836" stroke="{OUT}" stroke-width="3"/>')
    o.append(rlabel(rx + 18, y + 106, "航线", 22, "#FFFFFF", "start"))
    ly = y + 178
    o.append(f'<line x1="{rx+40}" y1="{ly}" x2="{rx+rw-40}" y2="{ly}" stroke="{OUT}" stroke-width="10" stroke-linecap="round"/>')
    seg = (rw - 80) / 5
    o.append(f'<line x1="{rx+40}" y1="{ly}" x2="{rx+40+seg*2}" y2="{ly}" stroke="#FFD25A" stroke-width="5" stroke-linecap="round"/>')
    for i, (nm, base, dark, ring) in enumerate(PLANETS):
        px = rx + 40 + seg * i
        r = 30 if i == 2 else (14 if i < 2 else 12)
        o.append(planet(px, ly, r, base, dark, ring if i == 2 else None, sil=i > 2))
        o.append(T(px, ly + 56 if i == 2 else ly + 40, nm, 13, "#FFFFFF" if i <= 2 else MUTED, 900, "middle"))
    o.append(rlabel(rx + 40 + seg * 2, ly - 42, "×3 圈", 18, "#FFD84A"))
    # Δv 条
    dy = y + 300
    o.append(T(rx + 18, dy - 12, "Δv", 16, INK, 900) + rlabel(rx + 50, dy - 10, "1,120", 18, "#FFFFFF", "start"))
    bw = rw - 36
    o.append(f'<rect x="{rx+18}" y="{dy}" width="{bw}" height="24" rx="12" fill="#1A1F48" stroke="{OUT}" stroke-width="3"/>')
    f = 1120 / 2400
    o.append(f'<rect x="{rx+18}" y="{dy}" width="{bw*f:.1f}" height="24" rx="12" fill="url(#barG)" stroke="{OUT}" stroke-width="3"/>')
    for (nm, base, _, _), th in zip(PLANETS, (270, 600, 900, 1350, 1780, 2200)):
        mx = rx + 18 + bw * th / 2400
        o.append(f'<line x1="{mx:.1f}" y1="{dy-4}" x2="{mx:.1f}" y2="{dy+28}" stroke="{OUT}" stroke-width="4"/><line x1="{mx:.1f}" y1="{dy-2}" x2="{mx:.1f}" y2="{dy+26}" stroke="{base}" stroke-width="2"/>')
    o.append(button(rx + rw / 2 - 120, y + h - 84, 240, 60, "发射！", "ember", size=26))
    return "".join(o)


# ---------------------------------------------------------------- U12 支架升级牌
def bracket_sign(x, y, w, h):
    o = [glass(x, y, w, h)]
    o.append(rlabel(x + 24, y + 46, "回收支架", 26, "#FFFFFF", "start"))
    o.append(rlabel(x + 24, y + 96, "L5 极光支架", 24, "#C9A6FF", "start"))
    o.append(rlabel(x + 220, y + 96, "→", 28, "#7CF29A", "start"))
    o.append(rlabel(x + 262, y + 96, "L6 星环支架", 24, "#FFD84A", "start"))
    rows = [("固定奖金", "3,000", "9,000"), ("绕行金币分成", "20%", "25%"), ("完美接住窗口", "0.42 s", "0.48 s")]
    ry = y + 120
    for lab, a, b in rows:
        o.append(f'<rect x="{x+20}" y="{ry}" width="{w-40}" height="40" rx="12" fill="#1A1F48" stroke="{OUT}" stroke-width="3"/>')
        o.append(T(x + 38, ry + 27, lab, 15, INK, 900))
        o.append(T(x + w - 190, ry + 27, a, 16, MUTED, 900, "end"))
        o.append(T(x + w - 170, ry + 27, "→", 16, "#7CF29A", 900))
        o.append(rlabel(x + w - 40, ry + 29, b, 20, "#7CF29A", "end"))
        ry += 46
    o.append(button(x + 24, y + h - 64, 260, 50, "300,000", "ember", icon="coin", size=21))
    return "".join(o)


def defs():
    return defs_ui() + SIL_FILTER + E3.defs()


def build():
    o = [f'<rect width="{W}" height="{H}" fill="#0B0A26"/>', stars(W, H, 160, 39)]
    o.append(T(32, 64, "A-F1 · M2 UI 套件 ④　HUD 与组装", 40, "#FFFFFF", 900))
    o.append(T(34, 100, "对应 U13 / U14 / U17 / U18 / U19 / U20（HUD 合成画面）、U16 结算单、U15 掠过门判定、U11 组装舱、U12 支架升级牌 · 控件同 ① · 数值取自经济数值表 v3（结算单为示例）", 18, MUTED, 700))
    o.append(section(32, 146, "HUD 合成画面（家园里）"))
    o.append(hud(28, 164, 1490, 820))
    o.append(section(32, 1024, "U11 · 组装舱面板（WorkshopView 升级）"))
    o.append(workshop(28, 1042, 1490, 494))
    RX = 1546
    o.append(section(RX + 4, 146, "U16 · 结算单（正常 / 坠毁 · 保底金币）"))
    o.append(receipt(RX, 164, 410, 640))
    o.append(receipt(RX + 416, 164, 410, 640, crash=True))
    o.append(section(RX + 4, 844, "U15 · 掠过门判定"))
    o.append(gate_fx(RX, 862, 826, 270))
    o.append(section(RX + 4, 1166, "U12 · 支架升级牌（支持 L6）"))
    o.append(bracket_sign(RX, 1184, 826, 352))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(o)}</svg>'


if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / "A-F1-4_HUD与组装.png"
    render(build(), W, H, str(out))
    print(out)
