"""U-G3 新火箭图鉴草图（12-10，A / B 两版）。规则：D1_星球套装方案 v0.3 第 3 节 + 12-10 用户定——
原厂 4 套（全高级 / 全精英 / 全史诗 / 全传说）+ 星球 5 套，各有原版 / 闪光 / 超级闪光 3 张 = 27 张；
限定（星鲲号 3 张）单独一行、不算进度分母；没点亮 = 剪影 + 条件文字，锁定 = 虚线框 + 锁 +「到达 XX」。
示例玩家：已到木星（全传说、土星、天王星、海王星锁着；全高级原版 + 闪光、全精英原版、赤沙原版已点亮 = 4 / 27）。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ug_kit import *  # noqa: E402,F403
from ug_kit import ALL, ORIG, PLANET, KUN, TIER, card, rocket, defs, stars_bg, header, note, OUT_DIR  # noqa: E402
from common import text, render, C  # noqa: E402

W, H = 2400, 1640
VARS = ("normal", "shiny", "super")
OWN = {("adv", "normal"), ("adv", "shiny"), ("elite", "normal"), ("mars", "normal")}
LOCK = {"leg": "到达土星", "saturn": "到达土星", "uranus": "到达天王星", "neptune": "到达海王星"}
COND = {"normal": "集齐 4 件", "shiny": "4 件闪光", "super": "4 件超级闪光"}
SETS = [s[0] for s in ORIG + PLANET]


def state_of(key, var):
    if key in LOCK:
        return "lock", LOCK[key]
    if (key, var) in OWN:
        return "own", None
    if key == "kun":
        return "dim", "活动限定"
    return "dim", COND[var]


def side_nav(x, y):
    o = [f'<rect x="{x}" y="{y}" width="104" height="132" rx="18" fill="#1D2A5A"/>',
         tile(x + 52, y + 56, 76, "rocket", "火箭", "orange", 2),
         tile(x + 52, y + 196, 76, "bot", "机器人", "blue"),
         tile(x + 52, y + 336, 76, "planet", "星球", "purple")]
    return "".join(o)


def progress(x, y, w, n, total):
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="96" rx="18" fill="#141838" stroke="#2A2F66" stroke-width="2"/>',
         vicon("book", x + 46, y + 48, 50), rlabel(x + 84, y + 60, f"{n} / {total}", 34, anchor="start")]
    bx, bw = x + 250, w - 300
    o.append(bar(bx, y + 38, bw, 20, n / total))
    for i, (f, lab) in enumerate(((0.25, "+3%"), (0.5, "+6%"), (0.75, "+10%"), (1.0, "+15%"))):
        cx = bx + bw * f
        o.append(vicon("gift", cx, y + 46, 40) + T(cx, y + 88, lab, 15, "#A5ADD6", 800, "middle"))
    return "".join(o)


# ---------------------------------------------------------------- A 版：一张表看全（列 = 套装，行 = 原版 / 闪光 / 超级闪光）
def version_a(x, y, w, h):
    o = [text(x, y, "A 版 · 一张表看全：列 = 套装，行 = 原版 / 闪光 / 超级闪光", 24, "#FFFFFF", 900),
         text(x, y + 30, "27 张同屏，不用翻页；同一套的三张竖着对齐，一眼看出还差哪张", 16, C["sub"], 700)]
    py = y + 52
    o.append(glass(x, py, w, h - 52, "图鉴", "火箭 · 套装火箭", close=True))
    o.append(side_nav(x + 18, py + 78))
    gx0 = x + 140
    cw, ch, gap = 92, 172, 8
    # 列头：原厂 4 / 星球 5
    hy = py + 82
    ox = gx0 + 56
    o.append(pill(ox, hy, 4 * (cw + gap) - gap, 30, "#2A2F66", None, 0, 1) + T(ox + 2 * (cw + gap), hy + 21, "原厂套装", 16, "#DCD8FF", 900, "middle"))
    px_ = ox + 4 * (cw + gap) + 14
    o.append(pill(px_, hy, 5 * (cw + gap) - gap, 30, "#2A2F66", None, 0, 1) + T(px_ + 2.5 * (cw + gap), hy + 21, "星球套装", 16, "#DCD8FF", 900, "middle"))
    ry = hy + 50
    for vi, var in enumerate(VARS):
        lab = {"normal": "原版", "shiny": "闪光", "super": "超级\n闪光"}[var]
        col = {"normal": "#FFFFFF", "shiny": "#FFD84A", "super": "#FF9AD6"}[var]
        for li, l in enumerate(lab.split("\n")):
            o.append(rlabel(gx0 + 26, ry + ch / 2 + 8 + (li - (len(lab.split("\n")) - 1) / 2) * 24, l, 20, col))
        cx = ox
        for si, key in enumerate(SETS):
            if si == 4:
                cx += 14
            st, sub = state_of(key, var)
            o.append(card(cx, ry, cw, ch, key, var, st, sub=sub))
            cx += cw + gap
        ry += ch + 22
    # 限定行
    o.append(f'<line x1="{gx0}" y1="{ry-4}" x2="{x+w-24}" y2="{ry-4}" stroke="#3B4090" stroke-width="2" stroke-dasharray="6 6"/>')
    ry += 12
    o.append(rlabel(gx0 + 26, ry + ch / 2 - 4, "限定", 20, TIER[0][3]) + T(gx0 + 26, ry + ch / 2 + 20, "不计进度", 13, "#8C93C8", 700, "middle"))
    cx = ox
    for var in VARS:
        st, sub = state_of("kun", var)
        o.append(card(cx, ry, cw, ch, "kun", var, st, sub=sub))
        cx += cw + gap
    o.append(note(cx + 20, ry + 30, ["星鲲号 · 活动限定", "活动后进来的玩家", "照样能把图鉴做满"], "#8C93C8", 15, 24))
    o.append(progress(gx0, py + h - 52 - 120, w - (gx0 - x) - 24, 4, 27))
    return "".join(o)


# ---------------------------------------------------------------- B 版：一套一张大卡（3 个变体小格）
def version_b(x, y, w, h):
    o = [text(x, y, "B 版 · 一套一张大卡，卡底 3 个小格 = 原版 / 闪光 / 超级闪光", 24, "#FFFFFF", 900),
         text(x, y + 30, "整箭图更大；大卡显示拿到的最高变体，点开看 3 张详情（右下）", 16, C["sub"], 700)]
    py = y + 52
    o.append(glass(x, py, w, h - 52, "图鉴", "火箭 · 套装火箭", close=True))
    o.append(side_nav(x + 18, py + 78))
    gx0 = x + 150
    cw, ch, gap = 168, 250, 14
    hy = py + 80

    def big(cx, cy, key):
        best = None
        for var in VARS:
            if (key, var) in OWN:
                best = var
        st, sub = ("own", None) if best else state_of(key, "normal")
        oo = [card(cx, cy, cw, ch - 46, key, best or "normal", st, sub=sub)]
        # 三个变体小格
        for i, var in enumerate(VARS):
            bx = cx + 14 + i * 50
            lit = (key, var) in OWN
            fill = {"normal": "#DCE3F5", "shiny": "url(#goldTag)", "super": "url(#rainbowH)"}[var]
            oo.append(f'<rect x="{bx}" y="{cy+ch-38}" width="40" height="30" rx="8" fill="{fill if lit else "#1A1F48"}" stroke="{"#16162A" if lit else "#3B4090"}" stroke-width="{3 if lit else 2}"'
                      f'{"" if lit else " stroke-dasharray=\"4 3\""}/>')
            oo.append(T(bx + 20, cy + ch - 17, ("原", "闪", "超")[i], 14, "#16162A" if lit else "#5A64A0", 900, "middle"))
        return "".join(oo)

    o.append(T(gx0, hy + 20, "原厂套装", 17, "#DCD8FF", 900))
    for i, s in enumerate(ORIG):
        o.append(big(gx0 + i * (cw + gap), hy + 34, s[0]))
    hy2 = hy + 34 + ch + 28
    o.append(T(gx0, hy2 + 20, "星球套装", 17, "#DCD8FF", 900))
    for i, s in enumerate(PLANET):
        if i < 4:
            o.append(big(gx0 + i * (cw + gap), hy2 + 34, s[0]))
    hy3 = hy2 + 34 + ch + 18
    o.append(big(gx0, hy3, PLANET[4][0]))
    # 限定
    lx = gx0 + (cw + gap) + 30
    o.append(f'<line x1="{lx-16}" y1="{hy3}" x2="{lx-16}" y2="{hy3+ch}" stroke="#3B4090" stroke-width="2" stroke-dasharray="6 6"/>')
    o.append(T(lx, hy3 + 20, "限定 · 不计进度", 17, TIER[0][3], 900))
    o.append(big(lx, hy3 + 34, "kun").replace(f'y="{hy3+34+ch-38}"', f'y="{hy3+34+ch-38}"'))
    # 详情弹层（点开全精英）
    dx, dy, dw, dh = x + w - 470, hy3 + 14, 440, 330
    o.append(f'<rect x="{dx}" y="{dy}" width="{dw}" height="{dh}" rx="18" fill="#0F122C" stroke="#FFC53D" stroke-width="3"/>')
    o.append(rlabel(dx + 20, dy + 38, "全精英", 24, anchor="start") + T(dx + 130, dy + 36, "点大卡打开", 14, "#8C93C8", 700))
    for i, var in enumerate(VARS):
        st, sub = state_of("elite", var)
        o.append(card(dx + 20 + i * 140, dy + 60, 124, 190, "elite", var, st, sub=sub))
    o.append(T(dx + 20, dy + dh - 30, "原版：拥有 4 件 · 闪光：4 件闪光 · 超级：4 件超级闪光", 13, "#A5ADD6", 700))
    o.append(progress(gx0, py + h - 52 - 120, w - (gx0 - x) - 24, 4, 27))
    return "".join(o)


def legend(x, y):
    o = [text(x, y, "卡片状态（两版通用）", 20, "#FFFFFF", 900)]
    cx = x
    for key, var, st, sub, lab in (("mars", "normal", "own", None, "已点亮：彩色整箭 + 品级卡框"),
                                   ("adv", "shiny", "own", None, "闪光：金光 + 金内圈 + SHINY 角标"),
                                   ("jupiter", "normal", "dim", "集齐 4 件", "没点亮：剪影 + 条件文字"),
                                   ("saturn", "normal", "lock", "到达土星", "锁定：虚线框 + 锁 + 到达 XX")):
        o.append(card(cx, y + 20, 110, 160, key, var, st, sub=sub))
        o.append(note(cx + 124, y + 70, [l for l in lab.split("：")], "#DCD8FF", 15, 22))
        cx += 360
    return "".join(o)


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>', stars_bg(W, H)]
    body.append(header(W, "U-G3", "新火箭图鉴", "27 张 = 原厂 4 套 + 星球 5 套，各有原版 / 闪光 / 超级闪光；限定行单独放、不算进度；示例：玩家已到木星，点亮 4 / 27",
                       "M2 UI 草图 · D1_星球套装方案 v0.3 第 3 节 · 风格同 A-F1-3 图鉴"))
    cw = (W - 64 - 40) / 2
    vh = H - 160 - 230
    body.append(version_a(32, 150, cw, vh))
    body.append(version_b(32 + cw + 40, 150, cw, vh))
    body.append(legend(32, H - 210))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    out = OUT_DIR / "U-G3_火箭图鉴_草图.png"
    svg = build()
    (pathlib.Path(__file__).parent / "U-G3_火箭图鉴_草图.html").write_text(svg, encoding="utf-8")
    render(svg, W, H, str(out))
    print(out)
