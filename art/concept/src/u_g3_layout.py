"""U-G3 新火箭图鉴 · 版式（12-11，用户 12-10 选 A 版：一张表看全，列 = 套装、行 = 原版 / 闪光 / 超级闪光，下面限定行）。
沿用现有图鉴（IndexView，12-08 版）的全页面板、左侧三类入口和底部进度栏，只换 ROCKETS 页的内容。
示例：已拥有 全高级（原版、闪光）、全精英、赤沙；传说 / 土星 / 天王星 / 海王星未解锁。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ul_kit import *  # noqa: E402,F403
from ul_kit import (ALL, TIER, EN, SHORT, TIER_EN, PLANET_EN, PAGE, card, rocket, defs, stars_bg, OUT_DIR, screen, world_bg, hud,  # noqa: E402
                    page, slots, sheet_header, spec, callout, glass, button, rlabel, T, pill, vicon, lock_icon, text, render, C)

W, H = 2400, 1300
COLS = ["adv", "elite", "epic", "leg", "mars", "jupiter", "saturn", "uranus", "neptune"]
VARS = ["normal", "shiny", "super"]
OWN = {("adv", "normal"), ("adv", "shiny"), ("elite", "normal"), ("mars", "normal")}
LOCK = {"leg": "SATURN", "saturn": "SATURN", "uranus": "URANUS", "neptune": "NEPTUNE"}
COND = {"normal": "4 PARTS", "shiny": "4 SHINY", "super": "4 SUPER"}
CW, CH = 89, 128


def cell(x, y, key, var, w=CW, h=CH):
    if key in LOCK:
        return card(x, y, w, h, key, var, "lock", sub="REACH" if var == "normal" else " ", label=LOCK[key] if var == "normal" else " ", en=True)
    if (key, var) in OWN:
        return card(x, y, w, h, key, var, "own", label=SHORT[key], en=True)
    return card(x, y, w, h, key, var, "dim", sub=COND[var], label=SHORT[key], en=True)


def var_tag(x, y, var):
    if var == "normal":
        return T(x, y + 5, "NORMAL", 13, "#A5ADD6", 900, "middle")
    fill = "url(#goldTag)" if var == "shiny" else "url(#rainbowH)"
    lab = "SHINY" if var == "shiny" else "SUPER"
    return pill(x - 30, y - 11, 60, 22, fill, "#16162A", 2.5) + T(x, y + 5, lab, 12, "#3A2008", 900, "middle")


def codex_page():
    x0, y0, w, h = PAGE
    o = [world_bg(), hud(), page("INDEX", "Collect full sets to light up cards")]
    # 左侧三类入口（同 A-F1-3）
    for i, (ic, lab, act, dot) in enumerate((("rocket", "ROCKETS", True, 1), ("bot", "ROBOTS", False, 0), ("planet", "PLANETS", False, 0))):
        ty = y0 + 78 + i * 140
        if act:
            o.append(f'<rect x="{x0+16}" y="{ty-8}" width="118" height="132" rx="16" fill="#22306A" stroke="#4FD8FF" stroke-width="2"/>')
        o.append(vicon(ic, x0 + 75, ty + 46, 84) + rlabel(x0 + 75, ty + 112, lab, 17))
        if dot:
            o.append(f'<circle cx="{x0+118}" cy="{ty+8}" r="13" fill="#FF3B4E" stroke="#16162A" stroke-width="3"/>' + T(x0 + 118, ty + 14, str(dot), 15, "#FFFFFF", 900, "middle"))
    gx = x0 + 150 + 64  # 行标签 64
    gap = (1114 - 150 - 24 - 64 - 12 - 9 * CW) / 8
    colx = []
    for i, k in enumerate(COLS):
        colx.append(gx + i * (CW + gap) + (12 if i >= 4 else 0))
    hy = y0 + 76
    # 分组标题
    o.append(T((colx[0] + colx[3] + CW) / 2, hy, "FACTORY", 15, "#A5ADD6", 900, "middle"))
    o.append(T((colx[4] + colx[8] + CW) / 2, hy, "PLANET SETS", 15, "#A5ADD6", 900, "middle"))
    o.append(f'<line x1="{colx[4]-9}" y1="{hy-14}" x2="{colx[4]-9}" y2="{y0+650}" stroke="#2A2F66" stroke-width="2"/>')
    for i, k in enumerate(COLS):
        lvl = ALL[k][3]
        tc = TIER[lvl][3]
        nm = {"adv": "ADV.", "elite": "ELITE", "epic": "EPIC", "leg": "LEGEND"}.get(k, EN[k])
        o.append(T(colx[i] + CW / 2, hy + 28, nm, 14, "#FFFFFF", 900, "middle", stroke="#16162A", sw=4))
        o.append(f'<rect x="{colx[i]+8}" y="{hy+36}" width="{CW-16}" height="5" rx="2.5" fill="{tc}"/>')
    ry = hy + 54
    for r, var in enumerate(VARS):
        y = ry + r * (CH + 12)
        o.append(var_tag(gx - 34, y + CH / 2, var))
        for i, k in enumerate(COLS):
            o.append(cell(colx[i], y, k, var))
    # 限定行
    ly = ry + 3 * (CH + 12) + 6
    o.append(f'<rect x="{x0+150}" y="{ly-6}" width="{1114-174}" height="{CH+20}" rx="16" fill="#0E2A2A" opacity="0.55" stroke="#5CFFC0" stroke-opacity="0.45" stroke-width="2"/>')
    o.append(pill(x0 + 164, ly + 8, 100, 26, "#5CFFC0", "#16162A", 2.5) + T(x0 + 214, ly + 27, "LIMITED", 14, "#0B3A2A", 900, "middle"))
    o.append(T(x0 + 166, ly + 62, "STAR KUN", 18, "#FFFFFF", 900, stroke="#16162A", sw=4) + T(x0 + 166, ly + 86, "Event only", 14, "#8CF5D0", 800)
             + T(x0 + 166, ly + 106, "Not counted", 14, "#8CF5D0", 800))
    for j, var in enumerate(VARS):
        kx = colx[2] + j * (CW + gap) + 30
        st = "own" if var == "normal" else "dim"
        o.append(card(kx, ly + 4, CW, CH, "kun", var, st, sub="TRADE" if st == "dim" else None, label="STAR KUN", en=True))
    o.append(T(colx[6], ly + 54, "STAR KUN SEASON", 18, "#5CFFC0", 900, stroke="#16162A", sw=4)
             + T(colx[6], ly + 80, "Trade Kun Scales at the", 15, "#C9F7E6", 700) + T(colx[6], ly + 100, "event booth", 15, "#C9F7E6", 700))
    # 底部进度栏（同 12-08 版）
    by = y0 + h - 118
    o.append(f'<rect x="{x0+150}" y="{by}" width="{1114-174}" height="96" rx="16" fill="#0B0E26" stroke="#16162A" stroke-width="3"/>')
    o.append(vicon("book", x0 + 196, by + 48, 56) + rlabel(x0 + 232, by + 60, "4 / 27", 32, anchor="start"))
    bx0, bx1 = x0 + 380, x0 + 1114 - 170
    o.append(f'<rect x="{bx0}" y="{by+38}" width="{bx1-bx0}" height="20" rx="10" fill="#1A1F48" stroke="#16162A" stroke-width="3"/>'
             f'<rect x="{bx0}" y="{by+38}" width="{(bx1-bx0)*4/27:.1f}" height="20" rx="10" fill="url(#barG)" stroke="#16162A" stroke-width="3"/>')
    for f, lab in ((0.25, "+3%"), (0.5, "+6%"), (0.75, "+10%"), (1.0, "+15%")):
        nx = bx0 + (bx1 - bx0) * f
        o.append(f'<g opacity="0.5">{vicon("gift", nx, by + 46, 40)}</g>' + T(nx, by + 88, lab, 16, "#8C93C8", 900, "middle"))
    o.append(vicon("coin", x0 + 1114 - 136, by + 48, 34) + rlabel(x0 + 1114 - 112, by + 60, "+0%", 26, "#FFD84A", "start"))
    return "".join(o)


def popover(x, y):
    """点卡片弹出的详情小窗（实际大小 360 × 470）"""
    w, h = 360, 470
    o = [glass(x, y, w, h, close=True, op=0.98)]
    o.append(card(x + 70, y + 30, 220, 300, "mars", "shiny", "dim", name=False))
    o.append(rlabel(x + w / 2, y + 366, "RED DUNE · SHINY", 24))
    o.append(T(x + w / 2, y + 394, "Own all 4 parts as SHINY", 16, "#A5ADD6", 800, "middle"))
    o.append(slots(x + 96, y + 436, "mars", {"nose"}, 40, 56))
    return "".join(o)


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>', stars_bg(W, H)]
    body.append(sheet_header(W, "U-G3", "新火箭图鉴", "用户 12-10 选 A 版：一张表看全（列 = 9 套，行 = 原版 / 闪光 / 超级闪光）+ 限定行 · 沿用现有图鉴面板和底部进度栏，只换 ROCKETS 页",
                             "M2 UI 版式 · D1_星球套装方案 v0.3 第 3 节 · 控件同 A-F1 / 12-08 图鉴"))
    sx, sy, sc = 40, 170, 0.75
    body.append(screen(sx, sy, sc, codex_page(), "① 图鉴 · ROCKETS 页（全页面板 1114 × 843，屏幕 1920 × 1080 按 75% 显示）"))
    x0, y0 = PAGE[0], PAGE[1]
    body.append(callout(sx + (x0 + 330) * sc, sy + (y0 + 250) * sc, sx + 240 * sc, sy + 60 * sc, "卡片 89 × 128，9 列不用横向滚动"))
    body.append(callout(sx + (x0 + 160) * sc, sy + (y0 + 640) * sc, sx + 60 * sc, sy + 1010 * sc, "限定行单独一条，不算进度分母"))
    body.append(callout(sx + (x0 + 700) * sc, sy + (y0 + 790) * sc, sx + 1180 * sc, sy + 1040 * sc, "底栏同 12-08 版：火箭总数 18 → 27"))
    # 右栏：卡片状态（1.5 倍）+ 详情小窗
    rx = 1520
    body.append(text(rx, sy - 18, "② 卡片 5 种状态（放大 1.5 倍）", 18, C["sub"], 700))
    sts = [("elite", "normal", "own", "已拥有"), ("adv", "shiny", "own", "闪光"), ("mars", "super", "own", "超级闪光"),
           ("jupiter", "normal", "dim", "没点亮"), ("saturn", "normal", "lock", "未解锁")]
    for i, (k, v, st, cap) in enumerate(sts):
        cx = rx + i * 168
        if st == "own":
            c = card(0, 0, CW, CH, k, v, "own", label=SHORT[k], en=True)
        elif st == "dim":
            c = card(0, 0, CW, CH, k, v, "dim", sub="4 PARTS", label=SHORT[k], en=True)
        else:
            c = card(0, 0, CW, CH, k, v, "lock", sub="REACH", label="SATURN", en=True)
        body.append(f'<g transform="translate({cx} {sy+14}) scale(1.5)">{c}</g>' + text(cx + CW * 0.75, sy + 236, cap, 17, "#FFFFFF", 800, "middle"))
    body.append(text(rx, sy + 300, "③ 点卡片：详情小窗（实际大小，靠近卡片弹出）", 18, C["sub"], 700))
    body.append(popover(rx, sy + 318))
    s0, _ = spec(rx + 400, sy + 340, 440, "详情小窗", [
        ("内容", ["整箭大图 + 名字 · 变体", "点亮条件一句话", "4 个部位有没有"]),
        ("没点亮", ["剪影 + 条件，部位格照常亮"]),
        ("锁定", ["只显示「REACH SATURN」"])])
    body.append(s0)
    by = sy + 1080 * sc + 70
    s1, _ = spec(40, by, 700, "ROCKETS 页", [
        ("表格", ["列 = 9 套：原厂 4（ADV. / ELITE / EPIC / LEGEND）", "  + 星球 5；中间一道竖线分组，列头 = 名字 + 品级色条",
                  "行 = NORMAL / SHINY / SUPER，行头是变体标签"]),
        ("卡片", ["89 × 128；卡框 = 品级色；闪光金光 + 角标，超级彩虹光", "没点亮：剪影 + 条件（4 PARTS / 4 SHINY / 4 SUPER）",
                  "锁定：虚线框 + 锁，只在原版那行写 REACH 星球"])])
    s2, _ = spec(780, by, 700, "限定行 · 底栏", [
        ("限定", ["青绿底条 + LIMITED 标签；星鲲号 3 张", "不算进 27 的分母；活动外显示「Event only」"]),
        ("底栏", ["和 12-08 版一样：书 + 4 / 27 + 进度条", "25 / 50 / 75 / 100% 礼物节点 + 当前加成"]),
        ("手机", ["只按横屏设计、横屏检查（12-11 制作人定），", "最小看低端横屏机；不做竖屏"])], "#FFD84A")
    s3, _ = spec(1520, by, 840, "交给逻辑", [
        ("数据", ["27 张卡每张的状态：own / dim / lock", "（点亮条件见方案第 3 节表格）", "限定 3 张单独给，不进 index 进度"]),
        ("美术", ["卡面整箭：ViewportFrame 静态模型 + B.applyShiny", "  （闪光 / 超级先按高度填好静态彩虹，卡里不动）",
                  "卡框光 / 角标做进 UIStyle（U-G1 品级色同一批）"])], "#9FF3FF")
    body += [s1, s2, s3]
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    out = OUT_DIR / "U-G3_火箭图鉴_版式.png"
    svg = build()
    (pathlib.Path(__file__).parent / "U-G3_火箭图鉴_版式.html").write_text(svg, encoding="utf-8")
    render(svg, W, H, str(out))
    print(out)
