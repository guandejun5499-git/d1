"""U-G4 合成页 · 版式（12-11，用户 12-10 选 B 版：一键清单，价格就是按钮）。在合成台（A-G7 A 版熔合炉，12-11 用户选）按 E「FUSE」打开。
规则：5 件相同原版 → 1 件闪光；5 件相同闪光 → 1 件超级闪光；收金币（价格占位，等经济表）。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ul_kit import *  # noqa: E402,F403
from ul_kit import (ALL, TIER, PAGE, defs, stars_bg, OUT_DIR, screen, world_bg, hud, page, sheet_header, spec, callout,  # noqa: E402
                    glass, button, rlabel, T, pill, vicon, text, render, C)
from u_g4_fuse import part_icon  # noqa: E402

W, H = 2400, 1300
# (部位, 名字, 品级, 变体, 数量, 价格)
ROWS = [("nose", "RED DUNE NOSE", 3, "normal", 7, "2,000"), ("engine", "RED DUNE ENGINE", 3, "normal", 5, "2,000"),
        ("nose", "RED DUNE NOSE", 3, "shiny", 5, "20,000"), ("fins", "ADVANCED FINS", 2, "normal", 12, "800")]
ALMOST = "ALMOST:  STORM TANK 3/5  ·  ADVANCED TANK 4/5  ·  STORM FINS 2/5"
TIER_EN = {2: "ADVANCED", 3: "ELITE", 4: "EPIC"}


def fuse_row(x, y, w, it, afford=True):
    slot, name, lvl, var, n, price = it
    tc = TIER[lvl][3]
    to = "super" if var == "shiny" else "shiny"
    h = 108
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="16" fill="url(#rowG)" stroke="{tc}" stroke-width="2.5"/>',
         f'<rect x="{x+12}" y="{y+10}" width="88" height="88" rx="14" fill="#1A1F48" stroke="{tc}" stroke-width="3"/>' + part_icon(slot, x + 56, y + 54, 66, var)]
    o.append(rlabel(x + 118, y + 44, name, 24, anchor="start"))
    tag = TIER_EN[lvl] + (" · SHINY" if var == "shiny" else "")
    tw = 16 + len(tag) * 10
    o.append(pill(x + 118, y + 58, tw, 26, tc, "#16162A", 2.5) + T(x + 118 + tw / 2, y + 77, tag, 14, "#16162A", 900, "middle"))
    o.append(T(x + 128 + tw, y + 78, f"×{n}", 22, "#7CF29A", 900, stroke="#16162A", sw=4))
    ax = x + 410
    for i in range(5):
        cx = ax + i * 30
        o.append(f'<circle cx="{cx}" cy="{y+54}" r="15" fill="#1A1F48" stroke="{tc}" stroke-width="2"/>' + part_icon(slot, cx, y + 54, 20, var))
    o.append(T(ax + 160, y + 64, "→", 30, "#FFD84A", 900, "middle"))
    rc = "#2A1E12" if to == "shiny" else "#1E1644"
    rs = "#FFE98A" if to == "shiny" else "url(#rainbowH)"
    o.append(f'<circle cx="{ax+222}" cy="{y+54}" r="40" fill="{rc}" stroke="{rs}" stroke-width="4"/>' + part_icon(slot, ax + 222, y + 54, 58, to))
    o.append(rlabel(ax + 270, y + 48, "SHINY" if to == "shiny" else "SUPER SHINY", 19, "#FFD84A" if to == "shiny" else "#FF9AD6", "start"))
    o.append(vicon("coin", ax + 280, y + 72, 20) + T(ax + 294, y + 79, "+2% COINS" if to == "shiny" else "+5% COINS", 16, "#E6E3FF", 800))
    if afford:
        o.append(button(x + w - 222, y + 22, 200, 64, price, "ember", icon="coin", size=28))
    else:
        o.append(button(x + w - 222, y + 16, 200, 64, price, "slate", icon="coin", size=28))
        o.append(T(x + w - 122, y + 100, "NEED 12,400", 15, "#FF5A6E", 900, "middle"))
    return "".join(o)


def fuse_page():
    x0, y0, w, h = PAGE
    o = [world_bg(), hud("38.2K"), page("FUSE", "5 of the same part → 1 shinier part", coins="38.2K")]
    ry = y0 + 82
    for i, it in enumerate(ROWS):
        o.append(fuse_row(x0 + 24, ry + i * 122, w - 48, it, afford=(i != 2)))
    ay = ry + len(ROWS) * 122 + 4
    o.append(f'<rect x="{x0+24}" y="{ay}" width="{w-48}" height="54" rx="14" fill="#141838" stroke="#2A2F66" stroke-width="2"/>'
             + T(x0 + 46, ay + 35, ALMOST, 17, "#6E76A8", 800))
    o.append(T(x0 + w / 2, y0 + h - 40, "Equipped parts are not used · Set parts and normal parts can both be fused", 16, "#8C93C8", 700, "middle"))
    return "".join(o)


def result_pop(x, y):
    """合成成功的结果小窗（实际大小 420 × 400）"""
    w, h = 420, 400
    o = [f'<circle cx="{x+w/2}" cy="{y+150}" r="150" fill="#FFC531" opacity="0.18" filter="url(#blur30)"/>', glass(x, y, w, h, op=0.98)]
    o.append(rlabel(x + w / 2, y + 52, "FUSED!", 36, "#FFD84A"))
    o.append(f'<circle cx="{x+w/2}" cy="{y+160}" r="80" fill="#2A1E12" stroke="#FFE98A" stroke-width="5"/>' + part_icon("nose", x + w / 2, y + 160, 120, "shiny"))
    o.append(rlabel(x + w / 2, y + 278, "SHINY RED DUNE NOSE", 24))
    o.append(vicon("coin", x + w / 2 - 70, y + 308, 24) + T(x + w / 2 - 52, y + 316, "+2% COINS when equipped", 16, "#E6E3FF", 800))
    o.append(button(x + 70, y + 332, 130, 54, "OK", "boost", size=24) + button(x + 220, y + 332, 130, 54, "EQUIP", "emerald", size=24))
    return "".join(o)


def empty_page(x, y):
    w, h = 420, 230
    o = [glass(x, y, w, h, op=0.98), rlabel(x + 22, y + 44, "FUSE", 26, anchor="start")]
    o.append(f'<circle cx="{x+w/2}" cy="{y+110}" r="34" fill="#1A1F48" stroke="#5A64A0" stroke-width="3" stroke-dasharray="6 5"/>' + T(x + w / 2, y + 122, "5", 30, "#5A64A0", 900, "middle"))
    o.append(T(x + w / 2, y + 176, "Nothing to fuse yet", 20, "#FFFFFF", 900, "middle") + T(x + w / 2, y + 202, "Collect 5 of the same part", 16, "#8C93C8", 800, "middle"))
    return "".join(o)


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>', stars_bg(W, H)]
    body.append(sheet_header(W, "U-G4", "合成页", "用户 12-10 选 B 版：一键清单，价格就是按钮 · 合成台 A 版熔合炉按 E「FUSE」打开 · 金币价格是占位，等经济表",
                             "M2 UI 版式 · D1_星球套装方案 v0.3 第 2 节 · 控件同 A-F1 出售页"))
    sx, sy, sc = 40, 170, 0.75
    body.append(screen(sx, sy, sc, fuse_page(), "① 合成页（全页面板 1114 × 843，同出售页；屏幕 1920 × 1080 按 75% 显示）"))
    x0, y0 = PAGE[0], PAGE[1]
    body.append(callout(sx + (x0 + 1000) * sc, sy + (y0 + 100) * sc, sx + 1180 * sc, sy + 70 * sc, "价格按钮 200 × 64 = 合成"))
    body.append(callout(sx + (x0 + 600) * sc, sy + (y0 + 136) * sc, sx + 260 * sc, sy + 70 * sc, "一行 1066 × 108：5 个 → 1 个"))
    body.append(callout(sx + (x0 + 980) * sc, sy + (y0 + 445) * sc, sx + 1200 * sc, sy + 1000 * sc, "买不起：灰按钮 + 红字 NEED"))
    body.append(callout(sx + (x0 + 300) * sc, sy + (y0 + 600) * sc, sx + 80 * sc, sy + 1010 * sc, "不够 5 件的折成一行灰字"))
    rx = 1520
    body.append(text(rx, sy - 18, "② 合成成功（实际大小，弹在面板中间）", 18, C["sub"], 700))
    body.append(result_pop(rx, sy))
    body.append(text(rx + 460, sy - 18, "③ 一件都不够 5 个时", 18, C["sub"], 700))
    body.append(empty_page(rx + 450, sy))
    s0, _ = spec(rx + 450, sy + 290, 400, "成功演出", [
        ("页面", ["不关；该行数量 −5，变 0 就移走", "结果小窗 + 金光，OK / EQUIP"]),
        ("场景", ["熔合炉同时播 1.2 s 合成演出", "超级闪光：全屏闪（F-G2 共用）"])], "#FF5EC8")
    body.append(s0)
    by = sy + 1080 * sc + 70
    s1, _ = spec(40, by, 700, "清单", [
        ("列什么", ["够 5 件的每种件一行（部件和套装件都算，原版 / 闪光分开）", "排序：能合成超级闪光的在前，然后按品级从高到低"]),
        ("一行", ["图标（品级色框，闪光件金色）+ 名字 + 品级 / 变体标签 + 数量", "5 个小图标 → 结果（闪光金圈 / 超级彩虹圈）+ 加成",
                  "右边价格按钮 = 合成一次；数量 ≥ 10 也只合一次"])])
    s2, _ = spec(780, by, 700, "其它状态", [
        ("买不起", ["按钮变灰 + 下面红字 NEED 差多少（同出售页）"]),
        ("不够 5", ["折成底部一行灰字「ALMOST」，最多列 4 种"]),
        ("手机", ["只按横屏（12-11 制作人定），最小看低端横屏机；不做竖屏"])], "#FFD84A")
    s3, _ = spec(1520, by, 840, "交给逻辑", [
        ("数据", ["每种件的原版 / 闪光数量（不含装在火箭上的那件）", "合成价格（原版 → 闪光、闪光 → 超级两档，等经济表）"]),
        ("命令", ["fuse(partId, variant) → 结果（给结果小窗）"]),
        ("美术", ["结果小窗、合成台演出（熔合炉建模时一起做）"])], "#9FF3FF")
    body += [s1, s2, s3]
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs(())}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    out = OUT_DIR / "U-G4_合成页_版式.png"
    svg = build()
    (pathlib.Path(__file__).parent / "U-G4_合成页_版式.html").write_text(svg, encoding="utf-8")
    render(svg, W, H, str(out))
    print(out)
