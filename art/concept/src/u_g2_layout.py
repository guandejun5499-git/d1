"""U-G2 Roll 台选套装 · 版式（12-11，用户 12-10 选 B 版：HUD 胶囊 + 弹窗大卡）。
游戏里 Roll 不是屏幕按钮，是 Roll 台的「FREE ROLL」提示（按 E），所以胶囊放在屏幕下方正中，走进 Roll 区才出现。
示例玩家：已到木星；追赤沙（有鼻锥、发动机 2 / 4），风暴 0 / 4，下一套土星未解锁。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ul_kit import *  # noqa: E402,F403
from ul_kit import (ALL, TIER, EN, TIER_EN, PLANET_EN, card, defs, stars_bg, OUT_DIR, screen, world_bg, hud, prompt, slots,  # noqa: E402
                    sheet_header, spec, callout, glass, button, rlabel, T, pill, vicon, lock_icon, text, render, C)

W, H = 2400, 1420
OWN = {"mars": {"nose", "engine"}, "jupiter": set()}


def chip(cx, y, state="chasing", key="mars"):
    """HUD 胶囊（1920 坐标，宽 440 × 高 76）：state = chasing / none / done / new"""
    w, h = 440, 76
    x = cx - w / 2
    tc = TIER[ALL[key][3]][3]
    o = [f'<rect x="{x}" y="{y+5}" width="{w}" height="{h}" rx="{h/2}" fill="#16162A"/>',
         f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{h/2}" fill="#1D2350" stroke="#16162A" stroke-width="5"/>',
         f'<rect x="{x+12}" y="{y+8}" width="{w-24}" height="22" rx="11" fill="#FFFFFF" opacity="0.08"/>']
    if state == "none":
        o.append(f'<circle cx="{x+40}" cy="{y+h/2}" r="24" fill="#2A2F66" stroke="#16162A" stroke-width="3"/>' + T(x + 40, y + h / 2 + 9, "?", 26, "#FFFFFF", 900, "middle"))
        o.append(rlabel(x + 78, y + 49, "CHOOSE A SET", 28, "#FFD84A", "start"))
        o.append(f'<circle cx="{x+w-16}" cy="{y+10}" r="14" fill="#FF3B4E" stroke="#16162A" stroke-width="3"/>')
        return "".join(o)
    o.append(f'<circle cx="{x+40}" cy="{y+h/2}" r="25" fill="{tc}" stroke="#16162A" stroke-width="3"/>' + vicon("rocket", x + 40, y + h / 2, 40))
    o.append(T(x + 78, y + 30, "CHASING", 15, "#A5ADD6", 800) + rlabel(x + 78, y + 62, EN[key], 26, "#FFFFFF", "start"))
    own = {"nose", "tank", "engine", "fins"} if state == "done" else OWN.get(key, set())
    o.append(slots(x + 262, y + h / 2, key, own, 30, 40))
    if state == "done":
        o.append(pill(x + w - 74, y - 16, 82, 30, "#2FD36B", "#16162A", 3) + T(x + w - 33, y + 5, "4/4 ✓", 17, "#FFFFFF", 900, "middle", stroke="#16162A", sw=4))
    if state == "new":
        o.append(pill(x + w - 70, y - 16, 74, 30, "#FF3B4E", "#16162A", 3) + T(x + w - 33, y + 5, "NEW", 17, "#FFFFFF", 900, "middle", stroke="#16162A", sw=4))
    return "".join(o)


def set_card(x, y, key, sel=False):
    w, h = 240, 424
    _, _, _, lvl, _, _, _ = ALL[key]
    tc = TIER[lvl][3]
    own = OWN.get(key, set())
    o = [card(x, y, w, 300, key, "normal", "own", name=False, selected=sel)]
    o.append(rlabel(x + w / 2, y + 344, EN[key], 28))
    tw = 18 + len(TIER_EN[lvl]) * 11
    o.append(pill(x + (w - tw) / 2, y + 356, tw, 26, tc, "#16162A", 2.5) + T(x + w / 2, y + 375, TIER_EN[lvl], 15, "#16162A", 900, "middle"))
    o.append(slots(x + 36, y + 408, key, own, 34, 56))
    n = len(own)
    o.append(pill(x + w - 74, y + 12, 62, 32, "#16162A", None, 0, 0.8) + T(x + w - 43, y + 35, f"{n}/4", 18, "#7CF29A" if n else "#FFFFFF", 900, "middle"))
    if sel:
        o.append(pill(x + 12, y + 12, 128, 32, "#2FD36B", "#16162A", 3) + T(x + 76, y + 35, "CHASING", 17, "#FFFFFF", 900, "middle", stroke="#16162A", sw=4))
    return "".join(o)


def popup():
    x0, y0, w, h = 430, 210, 1060, 660
    o = [f'<rect width="1920" height="1080" fill="#05040F" opacity="0.5"/>', glass(x0, y0, w, h, close=True, op=0.97),
         rlabel(x0 + 24, y0 + 48, "CHOOSE A SET", 32, anchor="start"), T(x0 + 330, y0 + 45, "Rolls drop parts from this set only", 18, "#A5ADD6", 700)]
    cx, cy = x0 + 40, y0 + 96
    o.append(set_card(cx, cy, "mars", True))
    o.append(set_card(cx + 260, cy, "jupiter"))
    # 下一套：锁
    lx = cx + 520
    o.append(f'<rect x="{lx}" y="{cy}" width="240" height="300" rx="14" fill="#141836" stroke="#FFC53D" stroke-opacity="0.35" stroke-width="2.5" stroke-dasharray="7 6"/>')
    o.append(f'<g opacity="0.5">{rocket("saturn", lx + 120, cy + 258, 9.2, state="lock")}</g>' + lock_icon(lx + 120, cy + 150, 2.0))
    o.append(rlabel(lx + 120, cy + 344, "???", 28, "#6E76A8") + T(lx + 120, cy + 378, "REACH SATURN", 18, "#8C93C8", 900, "middle"))
    # 不追
    nx = cx + 780
    o.append(f'<rect x="{nx}" y="{cy}" width="200" height="300" rx="14" fill="#141836" stroke="#5A64A0" stroke-opacity="0.6" stroke-width="2.5"/>')
    o.append(f'<circle cx="{nx+100}" cy="{cy+130}" r="52" fill="none" stroke="#5A64A0" stroke-width="8"/>'
             f'<path d="M{nx+64},{cy+166} L{nx+136},{cy+94}" stroke="#5A64A0" stroke-width="8" stroke-linecap="round"/>')
    o.append(T(nx + 100, cy + 236, "No set parts", 17, "#8C93C8", 800, "middle") + T(nx + 100, cy + 260, "will drop", 17, "#8C93C8", 800, "middle"))
    o.append(button(nx + 10, cy + 320, 180, 64, "NONE", "slate", size=26))
    # 底部：套装效果一行
    o.append(f'<rect x="{x0+40}" y="{y0+h-78}" width="{w-80}" height="50" rx="14" fill="#141838" stroke="#2A2F66" stroke-width="2"/>')
    o.append(vicon("coin", x0 + 72, y0 + h - 53, 32) + T(x0 + 96, y0 + h - 46, "2 PARTS: +5% COINS", 18, "#FFD84A", 900)
             + T(x0 + 340, y0 + h - 46, "·   4 PARTS: SET BONUS + SET TRAIL", 18, "#E6E3FF", 800))
    return "".join(o)


def big_screen():
    return world_bg("roll") + hud() + prompt(1500, 560, "E", "FREE ROLL", "Roll") + chip(960, 930) + popup()


def small_screen():
    return world_bg("roll") + hud() + prompt(1500, 560, "E", "FREE ROLL", "Roll") + chip(960, 930)


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>', stars_bg(W, H)]
    body.append(sheet_header(W, "U-G2", "Roll 台选套装", "用户 12-10 选 B 版：屏幕下方胶囊 + 弹窗大卡 · 1920 × 1080 实际尺寸缩放显示，游戏内文字英文 · 示例：已到木星，追赤沙 2 / 4",
                             "M2 UI 版式 · D1_星球套装方案 v0.3 第 1.3 节 · 控件同 A-F1"))
    sx, sy, sc = 40, 170, 0.75
    body.append(screen(sx, sy, sc, big_screen(), "① 点胶囊打开弹窗（走进 Roll 区时 · 屏幕 1920 × 1080 按 75% 显示）"))
    # 标注
    body.append(callout(sx + 960 * sc + 220 * sc, sy + 968 * sc, sx + 1200 * sc, sy + 1040 * sc, "胶囊 440 × 76，底边离屏幕下沿 74"))
    body.append(callout(sx + 1490 * sc, sy + 230 * sc, sx + 1530 * sc, sy + 150 * sc, "弹窗 1060 × 660 居中，背后压暗 50%"))
    body.append(callout(sx + 670 * sc, sy + 330 * sc, sx + 740 * sc, sy + 120 * sc, "套装卡 240 × 424（图 240 × 300）"))
    # 右栏：小屏 + 胶囊状态
    rx = 1520
    body.append(screen(rx, sy, 0.44, small_screen(), "② 平时：只有胶囊（不挡画面）"))
    yy = sy + 1080 * 0.44 + 64
    body.append(text(rx, yy, "胶囊的 4 种状态（实际大小）", 22, "#FFFFFF", 900))
    states = [("none", "到火星后还没选：CHOOSE A SET + 红点"), ("chasing", "追踪中：套装名 + 4 个部位（有的亮 + 绿勾）"),
              ("done", "集齐：右上 4/4 ✓（提示可以换下一套）"), ("new", "新套装解锁：右上 NEW，点开看到新卡")]
    for i, (st, cap) in enumerate(states):
        cy = yy + 30 + i * 100
        body.append(f'<g transform="translate({rx-50} {cy})">{chip(270, 10, st)}</g>')
        body.append(text(rx + 470, cy + 56, cap, 16, "#DCD8FF", 700))
    # 底部说明
    by = sy + 1080 * sc + 70
    s1, _ = spec(40, by, 700, "弹窗", [
        ("内容", ["已解锁的套装各一张大卡（原厂套装不在这里）", "下一套只露锁卡「REACH SATURN」，不剧透外观", "最右「NONE」= 不追，不掉套装件"]),
        ("选择", ["点卡片 = 选这套：绿框 + 左上 CHASING", "选好 0.3 s 后自动关弹窗，胶囊同步"]),
        ("进度", ["卡右上 n/4；卡底 4 个部位（有 = 品级色 + 绿勾）"])])
    s2, _ = spec(780, by, 700, "胶囊", [
        ("出现", ["到火星前不出现（还没有套装）", "走进 Roll 区出现，离开淡出（和 FREE ROLL 提示同范围）"]),
        ("位置", ["屏幕下方正中，440 × 76；手机只按横屏（12-11 制作人定）", "游戏里没有 ROLL 屏幕按钮，所以不放「按钮旁」"]),
        ("交互", ["点胶囊打开弹窗；部位亮起时轻弹一下"])], "#FFD84A")
    s3, _ = spec(1520, yy + 470, 800, "交给逻辑", [
        ("数据", ["w.chase（当前追的套装，nil = 不追）", "每套 4 个部位有没有（原版 / 闪光都算）", "已解锁套装列表 + 下一套要到的星"]),
        ("命令", ["chaseSet(key | nil)（逻辑已实现，存档 w.chase）"]),
        ("美术", ["卡面整箭用 ViewportFrame 静态模型（同图鉴）"])], "#9FF3FF")
    body += [s1, s2, s3]
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs(("g1", "g4"))}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    out = OUT_DIR / "U-G2_Roll台选套装_版式.png"
    svg = build()
    (pathlib.Path(__file__).parent / "U-G2_Roll台选套装_版式.html").write_text(svg, encoding="utf-8")
    render(svg, W, H, str(out))
    print(out)
