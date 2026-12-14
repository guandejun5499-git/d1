"""U-G 版式公用件（12-11）：在 1920 × 1080 的「屏幕」坐标里画（游戏实际 UI 尺寸，px @1080p），整屏按比例缩进版式图；
游戏里的文字一律英文（和现有 UI 一致），图外的说明用中文。控件取 ui_kit / ug_kit（A-F1 同一套）。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ug_kit import *  # noqa: E402,F403
from ug_kit import ALL, TIER, card, rocket, defs, stars_bg, OUT_DIR  # noqa: E402
from ui_kit import glass, button, rlabel, T, pill, vicon, lock_icon, coin, row  # noqa: E402
from common import text, render, C  # noqa: E402

SW, SH = 1920, 1080
EN = {"adv": "ALL ADVANCED", "elite": "ALL ELITE", "epic": "ALL EPIC", "leg": "ALL LEGEND",
      "mars": "RED DUNE", "jupiter": "STORM", "saturn": "RING", "uranus": "FROST", "neptune": "ABYSS", "kun": "STAR KUN"}
SHORT = {"adv": "ADVANCED", "elite": "ELITE", "epic": "EPIC", "leg": "LEGEND",
         "mars": "RED DUNE", "jupiter": "STORM", "saturn": "RING", "uranus": "FROST", "neptune": "ABYSS", "kun": "STAR KUN"}
PLANET_EN = {"mars": "MARS", "jupiter": "JUPITER", "saturn": "SATURN", "uranus": "URANUS", "neptune": "NEPTUNE"}
TIER_EN = {2: "ADVANCED", 3: "ELITE", 4: "EPIC", 5: "LEGEND", 6: "MYTHIC", 0: "LIMITED"}
SLOTS = ("nose", "tank", "engine", "fins")
PAGE = (403, 118, 1114, 843)  # 全页面板：宽 = clamp(屏宽 × 0.58, 760, 1200)，高 = min(宽 / 1.32, 屏高 × 0.8)，居中（WorkshopView bayShares）


def screen(x, y, scale, body, label=None):
    """把 1920 × 1080 的屏幕内容缩放后放进版式图，带屏幕外框。"""
    w, h = SW * scale, SH * scale
    o = [f'<rect x="{x-8}" y="{y-8}" width="{w+16:.1f}" height="{h+16:.1f}" rx="18" fill="#05040F" stroke="#3B3580" stroke-width="3"/>',
         f'<clipPath id="scr{int(x)}_{int(y)}"><rect x="{x}" y="{y}" width="{w:.1f}" height="{h:.1f}" rx="10"/></clipPath>',
         f'<g clip-path="url(#scr{int(x)}_{int(y)})"><g transform="translate({x} {y}) scale({scale})">{body}</g></g>']
    if label:
        o.append(text(x, y - 18, label, 18, C["sub"], 700))
    return "".join(o)


def world_bg(kind="home"):
    """游戏画面底（示意）：夜空 + 家园地面；kind = roll 时画 Roll 台。"""
    o = [f'<rect width="{SW}" height="{SH}" fill="#140F3A"/>', stars_bg(SW, 560, 120, 3),
         f'<path d="M0,600 L1920,560 L1920,1080 L0,1080 Z" fill="#CFCBEA"/>',
         f'<path d="M0,600 L1920,560 L1920,575 L0,615 Z" fill="#9C96D0"/>']
    for k in range(-6, 14):
        o.append(f'<line x1="{k*160}" y1="1080" x2="{560+k*100}" y2="590" stroke="#B9B3DE" stroke-width="2"/>')
    if kind == "roll":  # Roll 部件区：一排部件台（灰白模）
        for i in range(5):
            cx = 560 + i * 200
            o.append(f'<ellipse cx="{cx}" cy="{720+i*6}" rx="78" ry="22" fill="#2C2E52"/>'
                     f'<rect x="{cx-58}" y="{620+i*6}" width="116" height="100" rx="10" fill="#E9E6F6" stroke="#8C86C4" stroke-width="3"/>'
                     f'<rect x="{cx-58}" y="{606+i*6}" width="116" height="22" rx="6" fill="#3A3D66"/>')
        o.append(f'<rect x="1440" y="640" width="120" height="120" rx="14" fill="#FFB33D" stroke="#16162A" stroke-width="4"/>'
                 + T(1500, 712, "ROLL", 28, "#FFFFFF", 900, "middle", stroke="#16162A", sw=6))
    # 角色
    o.append('<rect x="905" y="760" width="40" height="70" fill="#2E3247"/><rect x="898" y="690" width="54" height="72" fill="#3E63E0"/>'
             '<rect x="910" y="652" width="30" height="36" rx="5" fill="#F1C99B"/>')
    return "".join(o)


def hud(coins="124.9K"):
    """常驻 HUD：右上金币、左侧入口栏（A-F1-4 U13 / U14）。"""
    o = [pill(1520, 26, 370, 72, "#0F122C", "#16162A", 5, 0.92),
         vicon("coin", 1568, 62, 58), rlabel(1610, 80, coins, 46, "#FFD84A", "start"),
         f'<circle cx="1842" cy="62" r="26" fill="#2FD36B" stroke="#16162A" stroke-width="4"/>',
         '<path d="M1842,48 v28 M1828,62 h28" stroke="#FFFFFF" stroke-width="7" stroke-linecap="round"/>']
    for i, (ic, lab) in enumerate((("book", "INDEX"), ("bag", "BAG"), ("basket", "SHOP"))):
        cy = 300 + i * 150
        o.append(vicon(ic, 90, cy, 100) + rlabel(90, cy + 62, lab, 22))
    return "".join(o)


def prompt(cx, cy, key, action, obj=""):
    """Roblox ProximityPrompt 样式（示意）。"""
    w = 260
    return (f'<rect x="{cx-w/2}" y="{cy-36}" width="{w}" height="72" rx="10" fill="#000" opacity="0.55"/>'
            f'<rect x="{cx-w/2+12}" y="{cy-24}" width="48" height="48" rx="8" fill="none" stroke="#FFFFFF" stroke-width="3"/>'
            + T(cx - w / 2 + 36, cy + 10, key, 26, "#FFFFFF", 900, "middle")
            + T(cx - w / 2 + 76, cy - 4, obj, 15, "#C9CCE0", 700) + T(cx - w / 2 + 76, cy + 22, action, 24, "#FFFFFF", 900))


def page(title, sub=None, coins=None):
    """全页面板（R.panel）：标题、副标题、右上金币条、关闭。"""
    x, y, w, h = PAGE
    o = [f'<rect width="{SW}" height="{SH}" fill="#05040F" opacity="0.45"/>', glass(x, y, w, h, close=True, op=0.96),
         rlabel(x + 22, y + 46, title, 30, anchor="start")]
    if sub:
        o.append(T(x + 34 + len(title) * 24, y + 42, sub, 16, "#A5ADD6", 700))
    if coins:
        bx = x + w - 66 - 190
        o.append(pill(bx, y + 14, 190, 40, "#0F122C", "#16162A", 3.5) + vicon("coin", bx + 22, y + 34, 32)
                 + rlabel(bx + 44, y + 44, coins, 24, "#FFD84A", "start"))
    return "".join(o)


def slot_glyph(slot, cx, cy, s, col, owned):
    """部位小图标：有 = 品级色实心 + 绿勾；没有 = 深色空心虚线（同 U-G2 草图）"""
    fill, stroke = (col, "#16162A") if owned else ("#1A1F48", "#5A64A0")
    sw = 3 if owned else 2
    k = s / 40
    if slot == "nose":
        d = f"M{cx},{cy-16*k} C{cx+10*k},{cy-6*k} {cx+12*k},{cy+6*k} {cx+12*k},{cy+14*k} L{cx-12*k},{cy+14*k} C{cx-12*k},{cy+6*k} {cx-10*k},{cy-6*k} {cx},{cy-16*k} Z"
    elif slot == "tank":
        d = f"M{cx-11*k},{cy-15*k} h{22*k} v{30*k} h{-22*k} Z"
    elif slot == "engine":
        d = f"M{cx-9*k},{cy-14*k} h{18*k} l{5*k},{20*k} h{-28*k} Z M{cx-6*k},{cy+8*k} h{12*k} l{-6*k},{9*k} Z"
    else:
        d = (f"M{cx-6*k},{cy-14*k} L{cx-16*k},{cy+6*k} L{cx-16*k},{cy+15*k} L{cx-6*k},{cy+8*k} Z "
             f"M{cx+6*k},{cy-14*k} L{cx+16*k},{cy+6*k} L{cx+16*k},{cy+15*k} L{cx+6*k},{cy+8*k} Z M{cx-4*k},{cy-12*k} h{8*k} v{24*k} h{-8*k} Z")
    dash = "" if owned else ' stroke-dasharray="4 3"'
    o = [f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round"{dash}/>']
    if owned:
        o.append(f'<circle cx="{cx+13*k:.1f}" cy="{cy+12*k:.1f}" r="{7*k:.1f}" fill="#2FD36B" stroke="#16162A" stroke-width="2.5"/>'
                 f'<path d="M{cx+9.5*k:.1f},{cy+12*k:.1f} l{2.6*k:.1f},{2.8*k:.1f} l{4.6*k:.1f},{-5.4*k:.1f}" fill="none" stroke="#FFFFFF" stroke-width="2.6" stroke-linecap="round"/>')
    return "".join(o)


def slots(x, cy, key, owned, s=40, gap=56):
    col = TIER[ALL[key][3]][3]
    return "".join(slot_glyph(sl, x + i * gap, cy, s, col, sl in owned) for i, sl in enumerate(SLOTS))


def sheet_header(W, code, title, sub, right):
    full = f"{code} · {title}"
    tw = 32 + sum(42 if ord(ch) > 127 else 25 for ch in full) + 24
    return (text(32, 64, full, 42, "#FFFFFF", 900) + pill(tw, 30, 110, 44, "#7CF29A", None, 0, 1)
            + text(tw + 55, 61, "版式", 24, "#16162A", 900, "middle")
            + text(32, 104, sub, 19, "#DCD8FF", 700) + text(W - 32, 60, right, 17, C["sub"], 600, "end"))


def spec(x, y, w, title, items, col="#7CF29A"):
    """右栏说明块：items = [(标签, [行…])]；返回 (svg, 底部 y)。"""
    o = [text(x, y, title, 22, "#FFFFFF", 900)]
    yy = y + 38
    for lab, lines in items:
        o.append(f'<rect x="{x}" y="{yy-17}" width="4" height="{24*len(lines)-4}" rx="2" fill="{col}"/>' + text(x + 14, yy, lab, 16, col, 900))
        for i, ln in enumerate(lines):
            o.append(text(x + 104, yy + i * 24, ln, 16, "#E6E3FF", 600))
        yy += 24 * len(lines) + 12
    return "".join(o), yy


def callout(x1, y1, x2, y2, label, col="#FF5EC8"):
    """尺寸 / 说明标注线（版式图坐标）。"""
    return (f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{col}" stroke-width="2" stroke-dasharray="5 4"/>'
            f'<circle cx="{x1}" cy="{y1}" r="5" fill="{col}"/>'
            + pill(x2 - 4, y2 - 15, 14 + len(label) * 15.5, 30, "#16162A", col, 2) + text(x2 + 6, y2 + 6, label, 15, col, 800))
