# -*- coding: utf-8 -*-
"""星图入口卡片专用小图标（12-09 美术，用户选改法 A）。

问题：入口卡片 RouteRow 的起点（发射台大图）和终点（虚线问号未知星球）都是 256 px 的面板大图，
缩到 18 px 后糊成一团，深色底 + 细虚线在深蓝卡片上看不见。
做法：卡片显示 26 px，另画一套「小尺寸专用」图标：实心底、白色粗描边、粗问号、每颗星只留一两个大特征。

输出（128 × 128 透明 PNG，颜色画进贴图，ImageColor3 用白色）：
  art/textures/star_map_card/card_home.png            起点：还没到过任何星（火箭）
  art/textures/star_map_card/card_unknown_<星>.png     终点：下一颗未到达的星（6 张）
  art/textures/star_map_card/card_wormhole.png         终点：六星都到过（下一个星系）
  art/textures/star_map_card/_preview_card_x1.png / _x3.png   卡片新旧对比（实际像素 / 放大 3 倍）
SVG 源在 art/textures/star_map_card/src/。只在本地出图，不上传（上传由用户确认）。

用法：python tools/art/star_map_card_icons.py
"""
import os
import subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "art", "textures", "star_map_card")
SRC = os.path.join(OUT, "src")
# 预览里用到的现有星图贴图（彩色星球、旧图标），在 star-map-art worktree 里
OLD = os.path.join(os.path.dirname(ROOT), "star-map-art", "art", "textures", "star_map")
CHROME = [
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
]

S = 128          # 贴图尺寸
C = 64           # 圆心
R = 52           # 星球半径（描边外沿约 58，留 6 px 给抗锯齿）
INK = "#16162A"  # 和 STAR MAP 图标同一种深色描边
WHITE = "#FFFFFF"
LINE = 7         # 描边宽（v2：深色描边代替白色粗描边）

# v2（12-09 用户：白色线条和图标不搭）：画风对齐 STAR MAP 图标——深色描边 + 渐变球体 + 左上高光 + 小星芒。
# 未知星球仍是单色（用户 12-09：未到达的星不要颜色和纹理），用蓝紫全息色，特征用深一档
BODY = "url(#holo)"
MARK = "#5560C8"
LIGHT = "#C9D3FF"

GRADS = (
    '<radialGradient id="holo" cx="0.36" cy="0.3" r="0.8"><stop offset="0" stop-color="#C4D0FF"/><stop offset="0.5" stop-color="#8391F0"/>'
    '<stop offset="1" stop-color="#4A3FC4"/></radialGradient>'
    '<radialGradient id="orange" cx="0.36" cy="0.3" r="0.8"><stop offset="0" stop-color="#FFD27A"/><stop offset="0.5" stop-color="#FF9A3C"/>'
    '<stop offset="1" stop-color="#E0531E"/></radialGradient>'
    '<radialGradient id="purple" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#14062E"/><stop offset="0.35" stop-color="#5A22C8"/>'
    '<stop offset="0.8" stop-color="#9A5CFF"/><stop offset="1" stop-color="#B98BFF"/></radialGradient>'
    '<linearGradient id="shade" x1="0" y1="0" x2="1" y2="1"><stop offset="0.45" stop-color="#000" stop-opacity="0"/>'
    '<stop offset="1" stop-color="#1A1060" stop-opacity="0.45"/></linearGradient>'
    '<filter id="soft" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="4"/></filter>'
)


def svg(body, defs=""):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{S}" height="{S}" viewBox="0 0 {S} {S}">'
            f'<defs><clipPath id="disc"><circle cx="{C}" cy="{C}" r="{R}"/></clipPath>{GRADS}{defs}</defs>{body}</svg>')


def sparkle(x, y, r, col=WHITE):
    k = 0.28
    return (f'<path d="M{x},{y - r} L{x + r * k:.1f},{y - r * k:.1f} L{x + r},{y} L{x + r * k:.1f},{y + r * k:.1f} L{x},{y + r} '
            f'L{x - r * k:.1f},{y + r * k:.1f} L{x - r},{y} L{x - r * k:.1f},{y - r * k:.1f} Z" fill="{col}" stroke="{INK}" stroke-width="2.5" '
            f'paint-order="stroke" stroke-linejoin="round"/>')


def shell(fill, marks, glow="#8FA8FF"):
    """球壳：柔光 + 渐变球 + 特征 + 右下暗部 + 左上高光弧 + 深色描边。"""
    return (f'<circle cx="{C}" cy="{C}" r="{R + 4}" fill="{glow}" opacity="0.45" filter="url(#soft)"/>'
            f'<circle cx="{C}" cy="{C}" r="{R}" fill="{fill}"/>'
            f'<g clip-path="url(#disc)">{marks}<circle cx="{C}" cy="{C}" r="{R}" fill="url(#shade)"/></g>'
            f'<path d="M {C - R + 12} {C - 8} A {R - 12} {R - 12} 0 0 1 {C - 8} {C - R + 12}" fill="none" stroke="{WHITE}" '
            f'stroke-width="5" stroke-linecap="round" opacity="0.6"/>'
            f'<circle cx="{C}" cy="{C}" r="{R}" fill="none" stroke="{INK}" stroke-width="{LINE}"/>')


def question(cx=C, cy=C, k=1.0):
    """粗问号：深色底描边 + 白色。k 缩放（土星球小一些）。"""
    def p(x, y):
        return f"{cx + (x - 64) * k:.1f} {cy + (y - 64) * k:.1f}"
    d = f"M {p(50, 50)} C {p(50, 31)}, {p(79, 31)}, {p(79, 49)} C {p(79, 61)}, {p(64, 61)}, {p(64, 74)}"
    dot = f"{cx:.1f}", f"{cy + 26 * k:.1f}"
    return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{22 * k:.1f}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<circle cx="{dot[0]}" cy="{dot[1]}" r="{11 * k:.1f}" fill="{INK}"/>'
            f'<path d="{d}" fill="none" stroke="{WHITE}" stroke-width="{13 * k:.1f}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<circle cx="{dot[0]}" cy="{dot[1]}" r="{6.8 * k:.1f}" fill="{WHITE}"/>')


def disc(marks):
    """渐变球 + 特征（裁在球内）+ 高光 + 深色描边 + 问号 + 右上小星芒。"""
    return svg(shell(BODY, marks) + question() + sparkle(102, 26, 11))


# ---------------------------------------------------------------- 6 颗未知星（每颗一两个大特征，和面板大图的标志对应）
def moon():
    craters = [(36, 88, 11), (94, 44, 9), (96, 90, 7), (30, 48, 6), (66, 106, 6)]
    return disc("".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{MARK}"/>'
                        f'<path d="M {x - r * 0.7:.1f} {y - r * 0.5:.1f} A {r} {r} 0 0 1 {x + r * 0.7:.1f} {y - r * 0.5:.1f}" fill="none" '
                        f'stroke="{LIGHT}" stroke-width="2" opacity="0.7"/>' for x, y, r in craters))


def mars():
    return disc(f'<ellipse cx="{C}" cy="10" rx="40" ry="16" fill="{LIGHT}"/>'
                f'<ellipse cx="{C}" cy="120" rx="34" ry="14" fill="{LIGHT}" opacity="0.8"/>'
                f'<path d="M 12 84 L 30 79 L 42 90 L 60 83 L 76 94 L 96 85 L 118 90" fill="none" stroke="{MARK}" stroke-width="6" stroke-linejoin="round"/>')


def jupiter():
    return disc(f'<rect x="0" y="22" width="{S}" height="9" fill="{MARK}" opacity="0.8"/>'
                f'<rect x="0" y="36" width="{S}" height="4" fill="{LIGHT}" opacity="0.6"/>'
                f'<rect x="0" y="94" width="{S}" height="8" fill="{MARK}" opacity="0.8"/>'
                f'<ellipse cx="90" cy="98" rx="14" ry="8" fill="{MARK}" stroke="{LIGHT}" stroke-width="2.5"/>')


def uranus():
    return disc(f'<circle cx="{C}" cy="14" r="30" fill="{LIGHT}" opacity="0.85"/>'
                f'<rect x="0" y="98" width="{S}" height="6" fill="{MARK}" opacity="0.8"/>')


def neptune():
    return disc(f'<ellipse cx="38" cy="94" rx="14" ry="8" fill="#2E2A8C" opacity="0.75"/>'
                f'<path d="M 74 26 Q 90 20 104 28" fill="none" stroke="{LIGHT}" stroke-width="5" stroke-linecap="round"/>'
                f'<path d="M 84 100 Q 94 96 104 100" fill="none" stroke="{LIGHT}" stroke-width="4" stroke-linecap="round"/>')


def saturn():
    """带环：球小一些，环压在球前后两层；整体塞进 128 方框（卡片上不再放大 1.7 倍）。"""
    br, rx, ry, rot = 32, 58, 16, -18
    ring = f'transform="rotate({rot} {C} {C})"'

    def half(sweep):
        d = f"M {C - rx} {C} A {rx} {ry} 0 0 {sweep} {C + rx} {C}"
        return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="15" stroke-linecap="round" {ring}/>'
                f'<path d="{d}" fill="none" stroke="#A9B6FF" stroke-width="8" stroke-linecap="round" {ring}/>'
                f'<path d="{d}" fill="none" stroke="{MARK}" stroke-width="2" {ring}/>')
    ball = (f'<circle cx="{C}" cy="{C}" r="{br + 4}" fill="#8FA8FF" opacity="0.45" filter="url(#soft)"/>'
            f'<circle cx="{C}" cy="{C}" r="{br}" fill="{BODY}"/>'
            f'<g clip-path="url(#ball)"><rect x="{C - br}" y="{C - br + 8}" width="{2 * br}" height="6" fill="{MARK}" opacity="0.8"/>'
            f'<circle cx="{C}" cy="{C}" r="{br}" fill="url(#shade)"/></g>'
            f'<circle cx="{C}" cy="{C}" r="{br}" fill="none" stroke="{INK}" stroke-width="{LINE - 1}"/>')
    return svg(half(1) + ball + half(0) + question(C, C - 2, 0.62) + sparkle(100, 30, 9),
               f'<clipPath id="ball"><circle cx="{C}" cy="{C}" r="{br}"/></clipPath>')


# ---------------------------------------------------------------- 起点：火箭（还没到过任何星）
def home():
    body = "M 64 22 C 79 35 83 57 79 80 L 49 80 C 45 57 49 35 64 22 Z"
    fins = "M 49 62 L 35 84 L 49 80 Z M 79 62 L 93 84 L 79 80 Z"
    rocket = (f'<path d="M 54 82 Q 64 110 74 82 Z" fill="#FFE27A" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>'
              f'<path d="{fins}" fill="#FF6A4A" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>'
              f'<path d="{body}" fill="{WHITE}" stroke="{INK}" stroke-width="4.5" stroke-linejoin="round"/>'
              f'<path d="M 64 22 C 70 27 74 32 76 38 L 52 38 C 54 32 58 27 64 22 Z" fill="#FF6A4A"/>'
              f'<path d="{body}" fill="none" stroke="{INK}" stroke-width="4.5" stroke-linejoin="round"/>'
              f'<circle cx="64" cy="54" r="7.5" fill="#7FD8FF" stroke="{INK}" stroke-width="3.5"/>')
    return svg(shell("url(#orange)", "", "#FFB070") + rocket + sparkle(102, 28, 10))


# ---------------------------------------------------------------- 终点：虫洞（下一个星系）
def wormhole():
    arcs = "".join(
        f'<path d="M {C} {C - r} A {r} {r} 0 0 1 {C + r * 0.87:.1f} {C + r * 0.5:.1f}" fill="none" stroke="#E6D6FF" '
        f'stroke-width="{w}" stroke-linecap="round" opacity="{op}" transform="rotate({a} {C} {C})"/>'
        for r, w, a, op in ((40, 6, 0, .9), (40, 6, 120, .9), (40, 6, 240, .9), (24, 5, 60, .75), (24, 5, 180, .75), (24, 5, 300, .75)))
    return svg(shell("url(#purple)", arcs + f'<circle cx="{C}" cy="{C}" r="10" fill="#0A0420"/>', "#B98BFF")
               + sparkle(102, 26, 11) + sparkle(24, 100, 6, "#E6D6FF"))


ICONS = {
    "card_home": home,
    "card_unknown_moon": moon, "card_unknown_mars": mars, "card_unknown_jupiter": jupiter,
    "card_unknown_saturn": saturn, "card_unknown_uranus": uranus, "card_unknown_neptune": neptune,
    "card_wormhole": wormhole,
}


def chrome():
    for c in CHROME:
        if os.path.exists(c):
            return c
    raise SystemExit("找不到 Chrome / Edge")


def shot(html, png, w, h, scale=1):
    path = os.path.join(SRC, "_render.html")
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(html)
    subprocess.run([chrome(), "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--force-device-scale-factor={scale}",
                    "--default-background-color=00000000", f"--window-size={w},{h}", f"--screenshot={png}",
                    "file:///" + path.replace("\\", "/")], check=True, capture_output=True)
    os.remove(path)


def url(p):
    return "file:///" + p.replace("\\", "/")


# ---------------------------------------------------------------- 预览：卡片实尺寸新旧对比（照 StarMap.lua buildCard 的尺寸）
CARD_CSS = """
body{margin:0;background:#0d1030;font-family:'Arial Black','Segoe UI',sans-serif;color:#fff}
.wrap{padding:14px 18px;display:grid;grid-template-columns:300px 300px;gap:10px 18px}
.h{font:700 12px 'Microsoft YaHei',sans-serif;color:#aab4e8;grid-column:span 1}
.card{position:relative;width:282px;height:84px;border-radius:16px;background:linear-gradient(#3B4CC4,#26217A);overflow:visible}
.edge{position:absolute;left:16px;top:1px;width:250px;height:2px;border-radius:2px;background:rgba(170,190,255,.55)}
.icon{position:absolute;left:7px;top:7px;width:70px;height:70px}
.title{position:absolute;left:88px;top:6px;font-size:22px;line-height:32px}
.row{position:absolute;left:88px;width:186px}
.row img{position:absolute;top:0}
.bar{position:absolute;height:6px;border-radius:3px;background:#161A52;overflow:visible}
.fill{position:absolute;left:0;top:0;height:6px;border-radius:3px}
.line{position:absolute;left:0;font:700 14px 'Segoe UI',sans-serif;white-space:nowrap}
.ring{position:absolute;border:1.5px solid rgba(63,216,255,.7);border-radius:50%}
"""


def card_old(frm, to, fill, color, text):
    return (f'<div class="card"><div class="edge"></div><img class="icon" src="{url(os.path.join(OLD, "starmap_icon.png"))}">'
            f'<div class="title">STAR MAP</div><div class="row" style="top:40px;height:40px">'
            f'<img src="{frm}" style="left:0;width:18px;height:18px">'
            f'<div class="bar" style="left:24px;top:6px;width:134px"><div class="fill" style="width:{fill * 100}%;background:{color}"></div></div>'
            f'<img src="{to}" style="left:164px;width:18px;height:18px"><div class="ring" style="left:161px;top:-3px;width:22px;height:22px"></div>'
            f'<div class="line" style="top:20px">{text}</div></div></div>')


def card_new(frm, to, fill, color, text):
    return (f'<div class="card"><div class="edge"></div><img class="icon" src="{url(os.path.join(OLD, "starmap_icon.png"))}">'
            f'<div class="title">STAR MAP</div><div class="row" style="top:38px;height:44px">'
            f'<img src="{frm}" style="left:0;width:26px;height:26px">'
            f'<div class="bar" style="left:32px;top:10px;width:122px"><div class="fill" style="width:{fill * 100}%;background:{color}"></div></div>'
            f'<img src="{to}" style="left:160px;width:26px;height:26px">'
            f'<div class="line" style="top:26px">{text}</div></div></div>')


def preview():
    def old(n):
        return url(os.path.join(OLD, n + ".png"))

    def new(n):
        return url(os.path.join(OUT, n + ".png"))

    ready = '<span style="color:#FFAA2E">READY</span> · Δv 285/270 → MOON'
    states = [  # (旧起点, 旧终点, 新起点, 新终点, 进度, 颜色, 文字)
        ("starmap_launchpad", "planet_unknown_moon", "card_home", "card_unknown_moon", 1, "#3BD85C", ready),
        ("planet_moon", "planet_unknown_mars", "planet_moon", "card_unknown_mars", .55, "#3FD8FF", "Δv 520/940 → MARS"),
        ("planet_mars", "planet_unknown_jupiter", "planet_mars", "card_unknown_jupiter", .3, "#3FD8FF", "Δv 610/2,000 → ???"),
        ("planet_jupiter", "planet_unknown_saturn", "planet_jupiter", "card_unknown_saturn", .7, "#3FD8FF", "Δv 2,800/4,000 → ???"),
        ("planet_saturn", "planet_unknown_uranus", "planet_saturn", "card_unknown_uranus", .45, "#3FD8FF", "Δv 3,100/6,800 → ???"),
        ("planet_uranus", "planet_unknown_neptune", "planet_uranus", "card_unknown_neptune", .8, "#3FD8FF", "Δv 8,000/10,000 → ???"),
        ("planet_neptune", "starmap_wormhole", "planet_neptune", "card_wormhole", 1, "#FFC93C",
         '<span style="color:#FFC93C">NEXT GALAXY · coming soon</span>'),
    ]
    cells = '<div class="h">现在（18 px）</div><div class="h">改法 A（26 px 专用小图标）</div>'
    for o1, o2, n1, n2, fl, col, tx in states:
        cells += card_old(old(o1), old(o2), fl, col, tx)
        cells += card_new(new(n1) if n1.startswith("card_") else old(n1), new(n2), fl, col, tx)
    html = f'<html><head><meta charset="utf-8"><style>{CARD_CSS}</style></head><body><div class="wrap">{cells}</div></body></html>'
    w, h = 18 * 2 + 300 * 2 + 18, 14 * 2 + 20 + 7 * 94
    shot(html, os.path.join(OUT, "_preview_card_x1.png"), w, h, 1)
    shot(html, os.path.join(OUT, "_preview_card_x3.png"), w, h, 3)
    # 单张图标总览
    tiles = "".join(f'<div style="text-align:center;font:12px sans-serif;color:#aab4e8"><img src="{new(n)}" width="96"><br>{n}</div>' for n in ICONS)
    html = (f'<html><head><meta charset="utf-8"></head><body style="margin:0;background:linear-gradient(#3B4CC4,#26217A)">'
            f'<div style="display:grid;grid-template-columns:repeat(8,110px);gap:8px;padding:14px">{tiles}</div></body></html>')
    shot(html, os.path.join(OUT, "_preview_icons.png"), 8 * 118 + 28, 150, 1)


def main():
    os.makedirs(SRC, exist_ok=True)
    for name, fn in ICONS.items():
        s = fn()
        with open(os.path.join(SRC, name + ".svg"), "w", encoding="utf-8") as fh:
            fh.write(s)
        shot(f'<html><body style="margin:0;background:transparent;overflow:hidden">{s}</body></html>',
             os.path.join(OUT, name + ".png"), S, S)
        print(f"{name}.png  {S}x{S}")
    preview()
    print("preview done")


if __name__ == "__main__":
    main()
