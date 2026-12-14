"""U-G4 合成页草图（12-10，A / B 两版）。规则：D1_星球套装方案 v0.3 第 2 节——5 件相同原版件 → 1 件闪光，
5 件相同闪光件 → 1 件超级闪光，收金币（金币数待经济表，图里用占位）。合成台是家园出售店旁边的场景物件，走近按 E 打开本页。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ug_kit import *  # noqa: E402,F403
from ug_kit import ALL, TIER, defs, stars_bg, header, note, OUT_DIR  # noqa: E402
from common import text, render, C  # noqa: E402

W, H = 2400, 910
# (部位图标, 名字, 品级, 变体, 数量)
ITEMS = [
    ("nose", "赤沙鼻锥", 3, "normal", 7), ("engine", "赤沙发动机", 3, "normal", 5), ("tank", "黄金燃料舱", 3, "normal", 3),
    ("fins", "风暴尾翼", 4, "normal", 2), ("nose", "赤沙鼻锥", 3, "shiny", 5), ("engine", "离子发动机", 4, "shiny", 1),
    ("fins", "后掠尾翼", 2, "normal", 12), ("tank", "大燃料舱", 2, "normal", 4),
]
PRICE = {"normal": "2,000", "shiny": "20,000"}  # 占位


def part_icon(slot, cx, cy, size, var="normal"):
    ic = vicon(slot, cx, cy, size)
    if var == "shiny":
        return (f'<circle cx="{cx}" cy="{cy}" r="{size*0.45:.1f}" fill="#FFC531" opacity="0.3" filter="url(#blur8)"/>'
                f'<g filter="url(#goldify)">{ic}</g>')
    if var == "super":
        return (f'<circle cx="{cx}" cy="{cy}" r="{size*0.48:.1f}" fill="none" stroke="url(#rainbowH)" stroke-width="{size*0.07:.1f}" opacity="0.9"/>'
                f'<g filter="url(#silver)">{ic}</g>'
                f'<rect x="{cx-size/2:.1f}" y="{cy-size/2:.1f}" width="{size:.1f}" height="{size:.1f}" fill="url(#rainbowH)" opacity="0.35" style="mix-blend-mode:color"/>')
    return ic


def slot_card(x, y, w, h, item, sel=False):
    slot, name, lvl, var, n = item
    tc = TIER[lvl][3]
    o = []
    if sel:
        o.append(f'<rect x="{x-6}" y="{y-6}" width="{w+12}" height="{h+12}" rx="18" fill="none" stroke="#7CF29A" stroke-width="5"/>')
    ok = n >= 5
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="14" fill="#1A1F48" stroke="{tc}" stroke-width="3"/>')
    if var == "shiny":
        o.append(f'<rect x="{x+5}" y="{y+5}" width="{w-10}" height="{h-10}" rx="10" fill="none" stroke="#FFE98A" stroke-width="2"/>')
    o.append(part_icon(slot, x + w / 2, y + h * 0.42, h * 0.52, var))
    o.append(pill(x + w - 54, y + 8, 46, 26, "#7CF29A" if ok else "#16162A", "#16162A", 2.5, 1 if ok else 0.8)
             + T(x + w - 31, y + 27, f"×{n}", 15, "#16162A" if ok else "#FFFFFF", 900, "middle"))
    if var == "shiny":
        o.append(pill(x + 6, y + 8, 48, 20, "url(#goldTag)", "#16162A", 2) + T(x + 30, y + 23, "闪光", 11, "#3A2008", 900, "middle"))
    o.append(T(x + w / 2, y + h - 12, name, 14, "#FFFFFF", 800, "middle"))
    return "".join(o)


# ---------------------------------------------------------------- A 版：左边挑件，右边 5 个槽 → 结果
def version_a(x, y, w, h):
    o = [text(x, y, "A 版 · 左边挑件，右边 5 个槽合成（看得到「5 合 1」的过程）", 24, "#FFFFFF", 900),
         text(x, y + 30, "左栏只列套装件和部件里数量 ≥ 1 的，够 5 件的数字变绿；点一件 → 右边 5 个槽填满 → 按金币按钮", 16, C["sub"], 700)]
    py = y + 52
    o.append(glass(x, py, w, h - 52, "合成台", "5 件相同 → 1 件更高变体", close=True))
    # 左栏
    o.append(pill(x + 24, py + 70, 96, 34, "url(#btn_boost)", "#16162A", 3) + T(x + 72, py + 93, "全部", 16, "#FFFFFF", 900, "middle", stroke="#16162A"))
    o.append(pill(x + 128, py + 70, 120, 34, "#1D2350", "#3B4090", 2) + T(x + 188, py + 93, "可合成 3", 16, "#A5ADD6", 900, "middle"))
    cw, ch, gap = 132, 132, 14
    for i, it in enumerate(ITEMS):
        cx = x + 24 + (i % 4) * (cw + gap)
        cy = py + 120 + (i // 4) * (ch + gap)
        o.append(slot_card(cx, cy, cw, ch, it, sel=(i == 0)))
    # 右栏
    rx = x + 24 + 4 * (cw + gap) + 30
    rw = x + w - 24 - rx
    o.append(f'<rect x="{rx}" y="{py+70}" width="{rw}" height="{h-52-100}" rx="18" fill="#141838" stroke="#2A2F66" stroke-width="2"/>')
    o.append(rlabel(rx + rw / 2, py + 110, "赤沙鼻锥 · 原版 → 闪光", 22))
    sx0 = rx + (rw - 5 * 62) / 2 + 31
    for i in range(5):
        cx = sx0 + i * 62
        o.append(f'<circle cx="{cx}" cy="{py+168}" r="27" fill="#1A1F48" stroke="#FFC53D" stroke-width="3"/>' + part_icon("nose", cx, py + 168, 40))
    o.append(T(rx + rw / 2, py + 222, "▼", 26, "#FFD84A", 900, "middle"))
    o.append(f'<circle cx="{rx+rw/2}" cy="{py+290}" r="62" fill="#2A1E12" stroke="#FFE98A" stroke-width="4"/>'
             + part_icon("nose", rx + rw / 2, py + 290, 92, "shiny"))
    o.append(T(rx + rw / 2, py + 378, "剩 2 件原版", 15, "#A5ADD6", 700, "middle"))
    o.append(button(rx + (rw - 220) / 2, py + 398, 220, 62, PRICE["normal"], "ember", icon="coin"))
    o.append(T(rx + rw / 2, py + 494, "金币不够：按钮变灰 + 红字还差多少", 14, "#8C93C8", 700, "middle"))
    return "".join(o)


# ---------------------------------------------------------------- B 版：一键清单（价格就是按钮）
def version_b(x, y, w, h):
    o = [text(x, y, "B 版 · 一键清单：一行一件能合成的，价格就是按钮", 24, "#FFFFFF", 900),
         text(x, y + 30, "只列够 5 件的（不够的折叠成一行灰字）；每行「5 个 → 1 个」+ 金币按钮，点一下就合成", 16, C["sub"], 700)]
    py = y + 52
    o.append(glass(x, py, w, h - 52, "合成台", "5 件相同 → 1 件更高变体", close=True))
    ry = py + 76
    rows = [it for it in ITEMS if it[4] >= 5]
    for it in rows:
        slot, name, lvl, var, n = it
        tc = TIER[lvl][3]
        to = "super" if var == "shiny" else "shiny"
        o.append(row(x + 24, ry, w - 48, 112, 16, tc))
        o.append(f'<rect x="{x+38}" y="{ry+12}" width="88" height="88" rx="12" fill="#1A1F48" stroke="{tc}" stroke-width="2.5"/>' + part_icon(slot, x + 82, ry + 56, 66, var))
        o.append(rlabel(x + 142, ry + 46, name, 22, anchor="start"))
        o.append(T(x + 142, ry + 80, f"{'原版' if var == 'normal' else '闪光'} ×{n}", 16, "#7CF29A", 800))
        # 5 → 1
        ax = x + 360
        for i in range(5):
            o.append(f'<circle cx="{ax+i*26}" cy="{ry+56}" r="13" fill="#1A1F48" stroke="{tc}" stroke-width="2"/>' + part_icon(slot, ax + i * 26, ry + 56, 18, var))
        o.append(T(ax + 150, ry + 64, "→", 26, "#FFD84A", 900, "middle"))
        o.append(f'<circle cx="{ax+205}" cy="{ry+56}" r="36" fill="{"#2A1E12" if to == "shiny" else "#1E1644"}" stroke="{"#FFE98A" if to == "shiny" else "url(#rainbowH)"}" stroke-width="3.5"/>'
                 + part_icon(slot, ax + 205, ry + 56, 52, to))
        o.append(T(ax + 260, ry + 50, "闪光" if to == "shiny" else "超级闪光", 17, "#FFD84A" if to == "shiny" else "#FF9AD6", 900))
        o.append(T(ax + 260, ry + 74, "金币 +2%" if to == "shiny" else "金币 +5%", 14, "#A5ADD6", 700))
        o.append(button(x + w - 230, ry + 28, 190, 58, PRICE[var], "ember", icon="coin"))
        ry += 126
    o.append(row(x + 24, ry, w - 48, 52, 14))
    o.append(T(x + 44, ry + 33, "还差一点：黄金燃料舱 3/5 · 大燃料舱 4/5 · 风暴尾翼 2/5 · 离子发动机 闪光 1/5", 15, "#6E76A8", 800))
    return "".join(o)


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>', stars_bg(W, H)]
    body.append(header(W, "U-G4", "合成页（5 合 1）", "5 件相同原版 → 1 件闪光；5 件相同闪光 → 1 件超级闪光；收金币（金币数是占位，等经济表）；部件和套装件都能合",
                       "M2 UI 草图 · D1_星球套装方案 v0.3 第 2 节 · 风格同 A-F1"))
    cw = (W - 64 - 40) / 2
    body.append(version_a(32, 150, cw, H - 180))
    body.append(version_b(32 + cw + 40, 150, cw, H - 180))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs(())}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    out = OUT_DIR / "U-G4_合成页_草图.png"
    svg = build()
    (pathlib.Path(__file__).parent / "U-G4_合成页_草图.html").write_text(svg, encoding="utf-8")
    render(svg, W, H, str(out))
    print(out)
