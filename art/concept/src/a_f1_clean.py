"""A-F1 简洁版对比稿：同一批界面（Roll 升级、开蛋、背包、出售、图鉴、HUD）改成「画面简洁」的做法，供用户和 A-F1 ①–④ 对比。
规则：保留 Roblox 粗黑描边图标 / 按钮、白字黑描边；去掉外发光、渐变、高光条、光芒、装饰星和说明文字；面板和卡片用纯色；每屏只留关键信息。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ui_kit import *
import a_c5_roll_area as R5
import a_e3_robots as E3
from a_f1_2_bots_sell import egg as egg2

W, H = 2400, 1500
BG, PNL, ROW, LINE = "#0B0A26", "#161B3D", "#1F2552", "#2C3366"
FLAT = {"orange": "#FF9A1F", "green": "#2FD36B", "blue": "#2F8CFF", "gray": "#8C92AA", "red": "#FF3B5C", "gold": "#FFC21F"}
RARF = {"普通": "#8E9AB0", "稀有": "#2F7BE8", "史诗": "#8A4DE8", "传说": "#F08A1F", "限定": "#E8B21F", "活动": "#2FB8D8"}


def fpanel(x, y, w, h, title, close=True):
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="24" fill="{PNL}" stroke="{OUT}" stroke-width="5"/>',
         rlabel(x + 28, y + 52, title, 30, "#FFFFFF", "start")]
    if close:
        cx, cy = x + w - 34, y + 36
        o.append(f'<circle cx="{cx}" cy="{cy}" r="20" fill="#FF3B4E" stroke="{OUT}" stroke-width="4"/>'
                 f'<path d="M{cx-7},{cy-7} L{cx+7},{cy+7} M{cx+7},{cy-7} L{cx-7},{cy+7}" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round"/>')
    return "".join(o)


def fbtn(x, y, w, h, label, col="orange", icon=None, size=None):
    """纯色按钮：一种颜色 + 粗黑描边 + 底部厚边，白字黑描边；无渐变、无高光、无外发光。"""
    size = size or int(h * 0.44)
    fill = FLAT[col]
    o = [f'<rect x="{x}" y="{y+5}" width="{w}" height="{h}" rx="{h/2}" fill="{OUT}"/>',
         f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{h/2}" fill="{fill}" stroke="{OUT}" stroke-width="4"/>']
    cx = x + w / 2
    if icon:
        tw = len(label) * size * (0.72 if all(ord(c) < 128 for c in label) else 1.0)
        o.append(vicon(icon, cx - tw / 2 - size * 0.4, y + h / 2, size * 1.3))
        cx += size * 0.5
    fg = "#3A3F55" if col == "gray" else "#FFFFFF"
    o.append(rlabel(cx, y + h / 2 + size * 0.36, label, size, fg) if fg == "#FFFFFF" else T(cx, y + h / 2 + size * 0.36, label, size, fg, 900, "middle"))
    return "".join(o)


def fcard(x, y, w, h, col, dim=False):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="16" fill="{"#11142E" if dim else col}" stroke="{OUT}" stroke-width="4"/>'


def frow(x, y, w, h):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="16" fill="{ROW}" stroke="{OUT}" stroke-width="3"/>'


def head(x, y, s):
    return f'<rect x="{x}" y="{y-17}" width="5" height="22" rx="2" fill="#56E0FF"/>' + T(x + 14, y, s, 19, INK, 900)


# ---------------------------------------------------------------- 1 Roll 升级
def s_roll(x, y, w, h):
    o = [fpanel(x, y, w, h, "ROLL 升级")]
    rows = [("clover", "幸运", "1x", "1.25x", "800"), ("dice", "点位", "1", "2", "5,000")]
    for i, (ic, nm, a, b, pr) in enumerate(rows):
        ry = y + 96 + i * 196
        o.append(frow(x + 24, ry, w - 48, 176))
        o.append(vicon(ic, x + 96, ry + 88, 100))
        o.append(rlabel(x + 170, ry + 70, nm, 28, "#FFFFFF", "start"))
        o.append(rlabel(x + 170, ry + 128, f"{a} → {b}", 40, "#7CF29A", "start"))
        o.append(fbtn(x + w - 260, ry + 56, 210, 66, pr, "orange", icon="coin", size=26))
    o.append(fbtn(x + 24, y + h - 90, w - 48, 60, "幸运 ×2　·　额外点位", "green", icon="robux", size=22))
    return "".join(o)


# ---------------------------------------------------------------- 2 开蛋
def s_egg(x, y, w, h):
    o = [fpanel(x, y, w, h, "木星蛋")]
    o.append(egg2(x + 190, y + 250, 210, "jupiter"))
    o.append(f'<circle cx="{x+44}" cy="{y+250}" r="22" fill="#FFFFFF" stroke="{OUT}" stroke-width="4"/><path d="M{x+49},{y+240} L{x+39},{y+250} L{x+49},{y+260}" fill="none" stroke="{OUT}" stroke-width="5" stroke-linecap="round"/>')
    o.append(f'<circle cx="{x+336}" cy="{y+250}" r="22" fill="#FFFFFF" stroke="{OUT}" stroke-width="4"/><path d="M{x+331},{y+240} L{x+341},{y+250} L{x+331},{y+260}" fill="none" stroke="{OUT}" stroke-width="5" stroke-linecap="round"/>')
    bots = E3.ROWS[1][4]
    for i, sp in enumerate(bots):
        bx = x + 390 + (i % 2) * 170
        by = y + 96 + (i // 2) * 190
        o.append(fcard(bx, by, 156, 176, RARF[sp["rar"]], dim=i >= 2))
        g = E3.robot(bx + 78, by + 78, 32 * sp.get("scale", 1.0), sp)
        o.append(g if i < 2 else silhouette(g))
        o.append(rlabel(bx + 78, by + 160, ["60%", "28%", "10%", "2%"][i], 26))
    o.append(fbtn(x + 24, y + h - 92, (w - 64) / 2, 64, "抽 1 个", "orange", size=26))
    o.append(fbtn(x + 40 + (w - 64) / 2, y + h - 92, (w - 64) / 2, 64, "抽 3 个", "orange", size=26))
    o.append(rlabel(x + 24 + (w - 64) / 4, y + h - 104, "10,000", 18, "#FFD84A"))
    o.append(rlabel(x + 40 + 3 * (w - 64) / 4, y + h - 104, "30,000", 18, "#FFD84A"))
    return "".join(o)


# ---------------------------------------------------------------- 3 背包
def s_bag(x, y, w, h):
    o = [fpanel(x, y, w, h, "机器人")]
    eq = [E3.ROWS[1][4][3], E3.ROWS[1][4][2], None]
    for i, sp in enumerate(eq):
        bx = x + 24 + i * 170
        by = y + 90
        if sp:
            o.append(fcard(bx, by, 156, 156, RARF[sp["rar"]]))
            o.append(E3.robot(bx + 78, by + 78, 32 * sp.get("scale", 1.0), sp))
        else:
            o.append(fcard(bx, by, 156, 156, "", dim=True) + lock_icon(bx + 78, by + 70, 1.4))
            o.append(fbtn(bx + 14, by + 106, 128, 38, "+1", "green", icon="robux", size=18))
    o.append(rlabel(x + 560, y + 140, "金币 +65%", 28, "#FFD84A", "start"))
    o.append(rlabel(x + 560, y + 190, "幸运 +0.7x", 28, "#7CF29A", "start"))
    o.append(f'<line x1="{x+24}" y1="{y+272}" x2="{x+w-24}" y2="{y+272}" stroke="{LINE}" stroke-width="3"/>')
    items = [E3.ROWS[0][4][2], E3.ROWS[0][4][1], E3.ROWS[1][4][1], E3.ROWS[0][4][0], E3.ROWS[1][4][0], E3.SPECIAL[3], E3.SPECIAL[0], E3.SPECIAL[1]]
    for i, sp in enumerate(items):
        bx = x + 24 + (i % 4) * ((w - 48 - 36) / 4 + 12)
        by = y + 292 + (i // 4) * 150
        cw = (w - 48 - 36) / 4
        o.append(fcard(bx, by, cw, 136, RARF[sp["rar"]]))
        o.append(E3.robot(bx + cw / 2, by + 68, 28 * sp.get("scale", 1.0), sp))
    return "".join(o)


# ---------------------------------------------------------------- 4 出售
def s_sell(x, y, w, h):
    o = [fpanel(x, y, w, h, "回收站")]
    parts = [(0, 3, "黄金鼻锥", "600", "×1"), (1, 2, "大燃料舱", "200", "×2"), (2, 4, "离子发动机", "2,240", "×1"), (3, 2, "后掠尾翼", "120", "×3"),
             (3, 3, "栅格尾翼", "400", "×1"), (0, 2, "气动鼻锥", "160", "×2")]
    parts = parts[:max(4, int((h - 200) / 92))]
    for i, (sl, t, nm, pr, n) in enumerate(parts):
        ry = y + 90 + i * 92
        o.append(frow(x + 24, ry, w - 48, 80))
        o.append(f'<rect x="{x+36}" y="{ry+10}" width="60" height="60" rx="12" fill="{RARF[["普通","稀有","传说","史诗","传说"][t-1]] if t != 3 else "#E8B21F"}" stroke="{OUT}" stroke-width="3"/>')
        o.append(R5.part_icon(sl, t, x + 66, ry + 62, 9))
        o.append(rlabel(x + 112, ry + 50, nm, 22, "#FFFFFF", "start"))
        o.append(rlabel(x + w - 260, ry + 50, n, 22, "#FFFFFF", "end"))
        o.append(vicon("coin", x + w - 200, ry + 40, 34) + rlabel(x + w - 176, ry + 51, pr, 24, "#FFD84A", "start"))
    o.append(rlabel(x + 28, y + h - 50, "合计", 22, MUTED, "start"))
    o.append(vicon("coins", x + 120, y + h - 60, 44) + rlabel(x + 148, y + h - 46, "3,600", 34, "#FFD84A", "start"))
    o.append(fbtn(x + w - 250, y + h - 92, 222, 64, "卖出", "red", size=28))
    return "".join(o)


# ---------------------------------------------------------------- 5 图鉴
def s_codex(x, y, w, h):
    o = [fpanel(x, y, w, h, "图鉴")]
    rh = (h - 90 - 110) / 3          # 每行高度随面板高度缩放
    k = (rh - 12) / 116
    ts, gap = (108, 130) if rh < 200 else (150, 180)   # 大面板时左栏也放大
    for i, (ic, col) in enumerate((("rocket", "#FF9A1F"), ("bot", "#2F8CFF"), ("planet", "#8A4DE8"))):
        cy = y + 86 + ts / 2 + i * gap
        o.append(f'<rect x="{x+24}" y="{cy-ts/2}" width="{ts}" height="{ts}" rx="22" fill="{col if i == 1 else ROW}" stroke="{OUT}" stroke-width="4"/>')
        o.append(vicon(ic, x + 24 + ts / 2, cy, ts * 0.7))
    o.append(reddot(x + 18 + ts, y + 92, 2))
    gx = x + 52 + ts
    cw = (w - (gx - x) - 24 - 36) / 4
    for r in range(3):
        for c in range(4):
            sp = E3.ROWS[r][4][c]
            own = (r == 0 and c < 3) or (r == 1 and c < 2)
            bx = gx + c * (cw + 12)
            by = y + 90 + r * rh
            ch = rh - 12
            o.append(fcard(bx, by, cw, ch, RARF[sp["rar"]], dim=not own))
            g = E3.robot(bx + cw / 2, by + ch / 2, 24 * min(k, cw / 140) * sp.get("scale", 1.0), sp)
            o.append(g if own else silhouette(g))
            if r == 2:
                o.append(lock_icon(bx + cw / 2, by + ch / 2, min(k, 2.0)))
    py = y + h - 70
    bw = w - (gx - x) - 60
    o.append(f'<rect x="{gx}" y="{py}" width="{bw}" height="24" rx="12" fill="{ROW}" stroke="{OUT}" stroke-width="3.5"/>')
    o.append(f'<rect x="{gx}" y="{py}" width="{bw*0.42:.1f}" height="24" rx="12" fill="#56E0FF" stroke="{OUT}" stroke-width="3.5"/>')
    for k, (f, lab) in enumerate(((0.25, "+3%"), (0.5, "+6%"), (0.75, "+10%"), (1.0, "+15%"))):
        nx = gx + bw * f
        o.append(f'<circle cx="{nx:.1f}" cy="{py+12}" r="16" fill="{"#2FD36B" if k == 0 else ("#FFC21F" if k == 1 else ROW)}" stroke="{OUT}" stroke-width="4"/>')
        o.append(rlabel(nx, py - 14, lab, 17, "#FFD84A" if k < 2 else MUTED))
    o.append(rlabel(x + 24 + ts / 2, py + 22, "5/12", 22 if ts < 150 else 28, "#FFFFFF"))
    return "".join(o)


# ---------------------------------------------------------------- 6 HUD
def s_hud(x, y, w, h):
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="24" fill="#1C2260" stroke="{OUT}" stroke-width="5"/>']
    o.append(f'<path d="M{x+5},{y+h*0.68} L{x+w-5},{y+h*0.6} L{x+w-5},{y+h-24} Q{x+w-5},{y+h-5} {x+w-24},{y+h-5} L{x+24},{y+h-5} Q{x+5},{y+h-5} {x+5},{y+h-24} Z" fill="#323D78"/>')
    # 横幅
    o.append(f'<rect x="{x+w/2-250}" y="{y+22}" width="500" height="56" rx="28" fill="{PNL}" stroke="{OUT}" stroke-width="4"/>')
    o.append(rlabel(x + w / 2 - 70, y + 60, "星鲲 20 秒后到达", 22, "#FFFFFF"))
    o.append(rlabel(x + w / 2 + 180, y + 60, "00:20", 24, "#FFD84A"))
    # 计数器
    o.append(f'<rect x="{x+w-250}" y="{y+100}" width="226" height="56" rx="28" fill="{PNL}" stroke="{OUT}" stroke-width="4"/>')
    o.append(vicon("coins", x + w - 220, y + 128, 46) + rlabel(x + w - 190, y + 140, "124.9K", 28, "#FFD84A", "start"))
    o.append(f'<circle cx="{x+w-50}" cy="{y+128}" r="20" fill="#2FD36B" stroke="{OUT}" stroke-width="4"/><path d="M{x+w-50},{y+118} L{x+w-50},{y+138} M{x+w-60},{y+128} L{x+w-40},{y+128}" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round"/>')
    # 入口栏
    for i, (ic, lab, col) in enumerate((("book", "图鉴", "#2F8CFF"), ("bot", "背包", "#FF9A1F"), ("basket", "商店", "#FF3B8E"))):
        cy = y + 150 + i * 132
        o.append(f'<rect x="{x+26}" y="{cy-48}" width="96" height="96" rx="22" fill="{col}" stroke="{OUT}" stroke-width="4"/>')
        o.append(vicon(ic, x + 74, cy - 6, 68) + rlabel(x + 74, cy + 52, lab, 20))
    o.append(reddot(x + 116, y + 108, 2))
    o.append(vicon("rocket", x + w * 0.6, y + h * 0.48, 200))
    return "".join(o)


def defs():
    return defs_ui() + SIL_FILTER + E3.defs()


def build():
    o = [f'<rect width="{W}" height="{H}" fill="{BG}"/>']
    o.append(T(32, 64, "A-F1 · 简洁版（对比稿）", 40, "#FFFFFF", 900))
    o.append(T(34, 100, "同一批界面换成「画面简洁」：保留粗黑描边图标 / 按钮和白字黑描边；去掉外发光、渐变、光芒、装饰和说明字；纯色面板和卡片；每屏只留关键信息", 18, MUTED, 700))
    cw, ch = 760, 660
    xs = [32, 32 + cw + 24, 32 + 2 * (cw + 24)]
    ys = [150, 150 + ch + 30]
    items = [("Roll 升级（U1）", s_roll), ("开蛋（U5）", s_egg), ("机器人背包（U7）", s_bag),
             ("回收站（U4）", s_sell), ("图鉴（U8）", s_codex), ("HUD（U13 / U14 / U17）", s_hud)]
    for i, (lab, f) in enumerate(items):
        x, y = xs[i % 3], ys[i // 3]
        o.append(head(x, y - 12, lab))
        o.append(f(x, y, cw, ch - 30))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(o)}</svg>'


if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / "A-F1_简洁版对比.png"
    render(build(), W, H, str(out))
    print(out)
