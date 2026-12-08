"""A-F1 M2 UI 套件 ②：机器人与出售（U5 开蛋页、U6 开蛋结果、U7 机器人背包 / 装备、U4 出售页）。
控件来自 ui_kit（Roblox 粗黑描边图标 / 按钮 + 夜空面板）；机器人和蛋来自 A-E3；数值取自经济数值表 v3 第 6 节、设计方案 4.2 / 4.3。"""
import re, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ui_kit import *
import a_c5_roll_area as R5
import a_e3_robots as E3

W, H = 2400, 1560
MOON, JUP, NEP = E3.ROWS[0][4], E3.ROWS[1][4], E3.ROWS[2][4]
PCT = {"普通": "60%", "稀有": "28%", "史诗": "10%", "传说": "2%"}


def egg(cx, cy, hgt, kind):
    """A-E3 的蛋，去掉开蛋裂缝虚线（UI 里不需要）。"""
    return re.sub(r'<path d="[^"]*" fill="none" stroke="#FFFFFF" stroke-width="2.5" stroke-dasharray="6 5" opacity="0.85"/>', "", E3.egg(cx, cy, hgt, kind))


def section(x, y, label):
    return f'<rect x="{x}" y="{y-17}" width="5" height="22" rx="2" fill="#56E0FF"/>' + T(x + 14, y, label, 19, INK, 900)


def arrow_btn(cx, cy, r, d=1):
    """左右切换按钮：白圆 + 粗黑描边 + 黑色箭头。"""
    k = r * 0.38
    pts_ = f"M{cx-k*d*0.5:.1f},{cy-k:.1f} L{cx+k*d*0.7:.1f},{cy:.1f} L{cx-k*d*0.5:.1f},{cy+k:.1f}"
    return (f'<circle cx="{cx:.1f}" cy="{cy+r*0.12:.1f}" r="{r:.1f}" fill="{OUT}"/>'
            f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}" fill="#FFFFFF" stroke="{OUT}" stroke-width="{r*0.14:.1f}"/>'
            f'<path d="{pts_}" fill="none" stroke="{OUT}" stroke-width="{r*0.22:.1f}" stroke-linecap="round" stroke-linejoin="round"/>')


def tab(x, y, w, h, label, active, dot=None):
    if active:
        return button(x, y, w, h, label, "blue", size=int(h * 0.46), glow=False) + (reddot(x + w - 6, y + 4, dot) if dot else "")
    return (f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{h/2:.1f}" fill="#1A1F48" stroke="{OUT}" stroke-width="3"/>'
            + T(x + w / 2, y + h / 2 + h * 0.17, label, int(h * 0.44), MUTED, 900, "middle") + (reddot(x + w - 6, y + 4, dot) if dot else ""))


def check(x, y, s, on):
    o = f'<rect x="{x:.1f}" y="{y:.1f}" width="{s:.1f}" height="{s:.1f}" rx="{s*0.25:.1f}" fill="{"#2FD36B" if on else "#1A1F48"}" stroke="{OUT}" stroke-width="3"/>'
    if on:
        o += f'<path d="M{x+s*0.22:.1f},{y+s*0.52:.1f} L{x+s*0.42:.1f},{y+s*0.72:.1f} L{x+s*0.78:.1f},{y+s*0.3:.1f}" fill="none" stroke="#FFFFFF" stroke-width="{s*0.16:.1f}" stroke-linecap="round" stroke-linejoin="round"/>'
    return o


def rtag(x, y, rar, size=13):
    col = RAR[rar]
    w = len(rar) * size + 16
    fill = "url(#rainbowH)" if rar == "传说" else col
    return (f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{size+10:.1f}" rx="{(size+10)/2:.1f}" fill="{fill}" stroke="{OUT}" stroke-width="2.5"/>'
            + rlabel(x + w / 2, y + size + 3, rar, size))


def bot_card(x, y, w, h, sp, u, state="own", sub=None, top=None):
    """机器人卡：稀有度底 + 机器人 + 名字（白字黑描边）+ 一行副文字。"""
    o = [rar_card(x, y, w, h, sp["rar"], 14, "own" if state in ("own", "new") else state)]
    uu = u * sp.get("scale", 1.0)
    cy = y + h * 0.42
    if state in ("own", "new"):
        o.append(E3.robot(x + w / 2, cy, uu, sp))
        o.append(rlabel(x + w / 2, y + h - 30, sp["name"], max(13, int(w * 0.11))))
    else:
        o.append(silhouette(E3.robot(x + w / 2, cy, uu, sp)))
        o.append(rlabel(x + w / 2, y + h - 30, "???", max(13, int(w * 0.11)), MUTED))
    if sub:
        o.append(T(x + w / 2, y + h - 10, sub, max(11, int(w * 0.08)), "#FFE88C", 800, "middle", stroke=OUT, sw=3))
    if top:
        o.append(top)
    return "".join(o)


# ---------------------------------------------------------------- U5 开蛋页
def egg_page(x, y, w, h):
    o = [glass(x, y, w, h, "开蛋", "左右切换已解锁的蛋 · 金币购买", close=True)]
    # 金币余额
    o.append(pill(x + w - 270, y + 16, 190, 40, "#1A1F48", OUT, 3, 1) + vicon("coins", x + w - 252, y + 36, 34) + rlabel(x + w - 228, y + 46, "12,860", 22, "#FFD84A", "start"))
    cx = x + 330
    # 旋转台 + 蛋
    o.append(f'<ellipse cx="{cx}" cy="{y+430}" rx="170" ry="34" fill="#4FD8FF" opacity="0.25" filter="url(#blur8)"/>')
    o.append(f'<ellipse cx="{cx}" cy="{y+430}" rx="150" ry="28" fill="#1A1F48" stroke="{OUT}" stroke-width="4"/>')
    o.append(f'<ellipse cx="{cx}" cy="{y+424}" rx="150" ry="28" fill="#2A3270" stroke="#56E0FF" stroke-width="3"/>')
    for k in range(10):
        a = math.radians(-90 + k * 36)
        o.append(star(cx + math.cos(a) * 200, y + 260 + math.sin(a) * 150, 7 + (k % 3) * 2))
    o.append(egg(cx, y + 290, 250, "jupiter"))
    o.append(rlabel(cx, y + 110, "木星蛋", 36))
    o.append(T(cx, y + 138, "首次飞到木星解锁 · 已解锁", 14, "#7CF29A", 800, "middle"))
    # 左右：月球蛋（已解锁，半透明）/ 海王星蛋（锁）
    o.append(f'<g opacity="0.55">{egg(x + 90, y + 300, 110, "moon")}</g>' + rlabel(x + 90, y + 392, "月球蛋", 16))
    o.append(f'<g filter="url(#silF)">{egg(x + 575, y + 300, 110, "neptune")}</g>' + lock_icon(x + 575, y + 300, 1.1)
             + rlabel(x + 575, y + 392, "海王星蛋", 16) + T(x + 575, y + 414, "飞到海王星解锁", 12, MUTED, 800, "middle"))
    o.append(arrow_btn(x + 170, y + 300, 24, -1) + arrow_btn(x + 492, y + 300, 24, 1))
    # 页点
    for k in range(3):
        o.append(f'<circle cx="{cx-30+k*30}" cy="{y+478}" r="7" fill="{"#FFFFFF" if k == 1 else "#3A4080"}" stroke="{OUT}" stroke-width="2.5"/>')
    # 按钮
    o.append(button(cx - 280, y + h - 98, 260, 70, "抽 1 个", "ember", size=26, sub="10,000 金币"))
    o.append(button(cx + 20, y + h - 98, 260, 70, "抽 3 个", "ember", size=26, sub="30,000 金币"))
    # 右：4 款机器人 + 概率
    gx = x + 680
    o.append(T(gx, y + 110, "这颗蛋里有", 18, INK, 900))
    o.append(T(gx + 112, y + 110, "· 3 抽 = 3 倍价，一次开 3 个省时间", 13, MUTED, 700))
    cw, ch = 205, 250
    for i, sp in enumerate(JUP):
        bx = gx + (i % 2) * (cw + 14)
        by = y + 128 + (i // 2) * (ch + 14)
        own = i < 2
        o.append(bot_card(bx, by, cw, ch, sp, 40, "own" if own else "dim",
                          top=rtag(bx + 10, by + 10, sp["rar"]) + rlabel(bx + cw - 12, by + 30, PCT[sp["rar"]], 22, "#FFFFFF", "end")))
        bonus = sp["bonus"].replace(" · ", "  ")
        o.append(T(bx + cw / 2, by + ch - 8, bonus, 12, "#FFE88C", 800, "middle", stroke=OUT, sw=3))
    return "".join(o)


# ---------------------------------------------------------------- U6 开蛋结果
def result_page(x, y, w, h):
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#05061A" opacity="0.6"/>']
    cx, cy = x + w / 2, y + 300
    gid = uid("ray")
    o.append(f'<radialGradient id="{gid}" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#FFE88C" stop-opacity="0.6"/><stop offset="1" stop-color="#FFE88C" stop-opacity="0"/></radialGradient>')
    for k in range(18):
        a0, a1 = math.radians(k * 20), math.radians(k * 20 + 9)
        o.append(f'<path d="M{cx},{cy} L{cx+math.cos(a0)*520:.1f},{cy+math.sin(a0)*520:.1f} L{cx+math.cos(a1)*520:.1f},{cy+math.sin(a1)*520:.1f} Z" fill="url(#{gid})" opacity="0.5"/>')
    o.append(rlabel(cx, y + 78, "获得 3 个机器人！", 46, "#FFE45C"))
    cards = [(JUP[0], "金币 +8%", False, "own"), (JUP[2], "金币 +25%  幸运 +0.2x", True, "new"), (JUP[0], "重复 · 可出售", False, "own")]
    cw, ch = 270, 330
    for i, (sp, sub, new, st) in enumerate(cards):
        bx = cx - 1.5 * cw - 30 + i * (cw + 30)
        by = y + 120 + (0 if i == 1 else 30)
        if i == 1:
            o.append(f'<rect x="{bx-14}" y="{by-14}" width="{cw+28}" height="{ch+28}" rx="26" fill="#A45CFF" opacity="0.55" filter="url(#blur30)"/>')
        top = rtag(bx + 12, by + 12, sp["rar"], 15)
        if new:
            top += (f'<rect x="{bx+cw-78}" y="{by-14}" width="70" height="30" rx="15" fill="#FF3B5C" stroke="{OUT}" stroke-width="3"/>' + rlabel(bx + cw - 43, by + 8, "NEW", 17))
        o.append(bot_card(bx, by, cw, ch, sp, 58, st, top=top))
        o.append(T(bx + cw / 2, by + ch + 30, sub, 17, "#FFE88C" if i < 2 else MUTED, 900, "middle", stroke=OUT, sw=3))
    o.append(button(cx - 270, y + h - 92, 250, 66, "装备", "emerald", size=28))
    o.append(button(cx + 20, y + h - 92, 250, 66, "好的", "blue", size=28))
    o.append(T(cx, y + h - 6, "装备：直接换上加成最高的那只；单抽时只显示中间一张卡", 14, MUTED, 700, "middle"))
    return "".join(o)


# ---------------------------------------------------------------- U7 机器人背包 / 装备
def bag_page(x, y, w, h):
    o = [glass(x, y, w, h, "机器人", None, close=True)]
    # 左：装备位
    lx, ly = x + 24, y + 72
    o.append(f'<rect x="{lx}" y="{ly}" width="360" height="{h-96}" rx="16" fill="#141836" stroke="{OUT}" stroke-width="3"/>')
    o.append(rlabel(lx + 18, ly + 36, "装备 2 / 3", 22, "#FFFFFF", "start"))
    eq = [(JUP[3], "修火箭", "默认"), (JUP[2], None, "飞到木星送")]
    for i, (sp, tagt, src) in enumerate(eq):
        by = ly + 56 + i * 124
        o.append(rar_card(lx + 16, by, 328, 112, sp["rar"], 14))
        o.append(E3.robot(lx + 76, by + 56, 28 * sp.get("scale", 1.0), sp))
        o.append(rlabel(lx + 140, by + 38, sp["name"], 20, "#FFFFFF", "start"))
        o.append(T(lx + 140, by + 66, sp["bonus"].split(" · ")[0], 15, "#FFE88C", 900, stroke=OUT, sw=3))
        if " · " in sp["bonus"]:
            o.append(T(lx + 140, by + 88, sp["bonus"].split(" · ")[1], 15, "#7CF29A", 900, stroke=OUT, sw=3))
        if tagt:
            o.append(vicon("wrench", lx + 312, by + 28, 34))
    # 第 3 格（Robux）
    by = ly + 56 + 2 * 124
    o.append(rar_card(lx + 16, by, 328, 112, "普通", 14, "lock"))
    o.append(lock_icon(lx + 76, by + 52, 1.3))
    o.append(button(lx + 136, by + 34, 170, 44, "+1", "robux", icon="robux", size=20))
    # 加成汇总
    sy_ = ly + 56 + 3 * 124 + 6
    o.append(f'<rect x="{lx+16}" y="{sy_}" width="328" height="{ly+h-96-sy_-14}" rx="14" fill="#1D2350" stroke="{OUT}" stroke-width="3"/>')
    o.append(vicon("coins", lx + 52, sy_ + 44, 38) + rlabel(lx + 80, sy_ + 56, "金币 +65%", 26, "#FFD84A", "start"))
    o.append(vicon("clover", lx + 52, sy_ + 92, 36) + rlabel(lx + 80, sy_ + 104, "幸运 +0.7x", 26, "#7CF29A", "start"))
    # 右：背包网格
    gx, gy = x + 408, y + 72
    for i, (lab, act) in enumerate((("全部", True), ("月球", False), ("木星", False), ("海王星", False))):
        o.append(tab(gx + i * 128, gy, 118, 40, lab, act))
    o.append(button(x + w - 230, gy, 200, 40, "装备最好的", "emerald", size=16))
    items = [(JUP[3], 1, "eq"), (JUP[2], 1, "eq"), (MOON[2], 1, None), (MOON[1], 2, None), (JUP[1], 1, None), (MOON[0], 3, None),
             (JUP[0], 2, "new"), (E3.SPECIAL[3], 1, None), (E3.SPECIAL[0], 1, None), (E3.SPECIAL[1], 1, None)]
    cw, ch = 132, 196
    for i, (sp, n, st) in enumerate(items):
        bx = gx + (i % 5) * (cw + 14)
        by = gy + 62 + (i // 5) * (ch + 16)
        top = ""
        if st == "eq":
            top += f'<circle cx="{bx+cw-20}" cy="{by+20}" r="15" fill="#2FD36B" stroke="{OUT}" stroke-width="3"/><path d="M{bx+cw-27},{by+20} L{bx+cw-21},{by+26} L{bx+cw-12},{by+14}" fill="none" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round"/>'
        if st == "new":
            top += reddot(bx + cw - 14, by + 12, None)
        if n > 1:
            top += f'<rect x="{bx+8}" y="{by+8}" width="44" height="26" rx="13" fill="{OUT}"/>' + rlabel(bx + 30, by + 28, f"×{n}", 17)
        o.append(bot_card(bx, by, cw, ch, sp, 30, "own", top=top))
    # 说明
    return "".join(o)


# ---------------------------------------------------------------- U4 出售页
def sell_page(x, y, w, h):
    o = [glass(x, y, w, h, "回收站", "卖掉多余的部件和机器人", close=True)]
    o.append(tab(x + 24, y + 70, 150, 44, "部件", True) + tab(x + 184, y + 70, 150, 44, "机器人", False))
    o.append(button(x + w - 330, y + 70, 300, 44, "一键卖出重复件", "amber", size=17))
    o.append(T(x + w - 330, y + 132, "每种保留 1 件，不动已装备 / 待组装", 12, MUTED, 700))
    parts = [(2, 3, "黄金鼻锥", 600, 2, 1, None), (1, 2, "大燃料舱", 200, 3, 2, None), (2, 4, "离子发动机", 2240, 1, 1, None),
             (3, 2, "后掠尾翼", 120, 4, 3, None), (0, 2, "气动鼻锥", 160, 2, 0, None), (1, 4, "冷凝燃料舱", 2000, 1, 0, "待组装"),
             (2, 1, "基础发动机", 0, 1, 0, "基础件不可卖"), (3, 3, "栅格尾翼", 400, 1, 0, None)]
    cw, ch = 255, 196
    for i, (slot, tier, nm, price, have, sel, why) in enumerate(parts):
        bx = x + 24 + (i % 4) * (cw + 12)
        by = y + 150 + (i // 4) * (ch + 14)
        lab, c, top_, bot = PART[tier]
        dis = why is not None
        o.append(f'<rect x="{bx}" y="{by+4}" width="{cw}" height="{ch}" rx="14" fill="{OUT}"/>')
        o.append(f'<rect x="{bx}" y="{by}" width="{cw}" height="{ch}" rx="14" fill="{"#1A1D36" if dis else "url(#part_%d)" % tier}" stroke="{OUT}" stroke-width="4"/>')
        g = R5.part_icon(slot, tier, bx + 70, by + 120, 17)
        o.append(f'<g opacity="0.35">{g}</g>' if dis else g)
        o.append(rlabel(bx + 132, by + 40, nm, 17, "#FFFFFF" if not dis else MUTED, "start"))
        o.append(T(bx + 132, by + 62, f"{lab} · 有 {have} 件", 13, "#FFFFFF" if not dis else MUTED, 800, stroke=OUT, sw=2.5))
        if dis:
            o.append(f'<rect x="{bx+12}" y="{by+ch-46}" width="{cw-24}" height="34" rx="17" fill="#2A0E1A" stroke="#FF5E6E" stroke-width="2"/>')
            o.append(T(bx + cw / 2, by + ch - 23, "不可卖：" + why, 13, "#FFB3B3", 900, "middle"))
        else:
            o.append(vicon("coin", bx + 146, by + 92, 24) + rlabel(bx + 162, by + 100, f"{price:,}", 19, "#FFD84A", "start"))
            o.append(T(bx + 232, by + 99, "/件", 11, "#FFFFFF", 800, "end", stroke=OUT, sw=2))
            # 数量
            o.append(check(bx + 14, by + 14, 30, sel > 0))
            sx_ = bx + 132
            o.append(f'<rect x="{sx_}" y="{by+ch-50}" width="{cw-146}" height="38" rx="19" fill="#141836" stroke="{OUT}" stroke-width="3"/>')
            o.append(rlabel(sx_ + 18, by + ch - 24, "−", 22) + rlabel(sx_ + (cw - 146) - 18, by + ch - 24, "+", 22))
            o.append(rlabel(sx_ + (cw - 146) / 2, by + ch - 24, f"{sel}/{have}", 18, "#FFFFFF" if sel else MUTED))
    # 底栏
    fy = y + h - 104
    o.append(f'<rect x="{x+24}" y="{fy}" width="{w-48}" height="82" rx="18" fill="#141836" stroke="{OUT}" stroke-width="3"/>')
    total = 600 * 1 + 200 * 2 + 2240 * 1 + 120 * 3
    o.append(T(x + 48, fy + 34, "已选 7 件", 18, INK, 900))
    o.append(T(x + 48, fy + 60, "回收价 = 买入价 40%（占位，游戏测试时定）", 13, MUTED, 700))
    o.append(T(x + 470, fy + 34, "合计", 15, MUTED, 800))
    o.append(vicon("coins", x + 486, fy + 56, 40) + rlabel(x + 512, fy + 68, f"{total:,}", 34, "#FFD84A", "start"))
    o.append(button(x + w - 280, fy + 12, 236, 60, "卖出", "danger", icon="coin", size=26))
    return "".join(o)


def defs():
    return defs_ui() + SIL_FILTER + E3.defs()


def build():
    o = [f'<rect width="{W}" height="{H}" fill="#0B0A26"/>', stars(W, H, 160, 19)]
    o.append(T(32, 64, "A-F1 · M2 UI 套件 ②　机器人与出售", 40, "#FFFFFF", 900))
    o.append(T(34, 100, "对应 U5 开蛋页、U6 开蛋结果、U7 机器人背包 / 装备、U4 出售页 · 控件同 ①（Roblox 粗黑描边图标 / 按钮 + 夜空面板）· 数值取自经济数值表 v3 第 6 节", 18, MUTED, 700))
    o.append(section(32, 146, "U5 · 开蛋页（蛋台按 E 打开）"))
    o.append(egg_page(28, 164, 1150, 640))
    o.append(section(1214, 146, "U6 · 开蛋结果（抽 3 个）"))
    o.append(result_page(1210, 164, 1162, 640))
    o.append(section(32, 846, "U7 · 机器人背包 / 装备（左侧入口栏「背包」）"))
    o.append(bag_page(28, 864, 1150, 672))
    o.append(section(1214, 846, "U4 · 出售页（简洁版，11-30 用户选定）"))
    from a_f1_clean import s_sell
    o.append(s_sell(1210, 864, 1162, 672))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(o)}</svg>'


if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / "A-F1-2_机器人与出售.png"
    render(build(), W, H, str(out))
    print(out)
