"""A-F1 M2 UI 套件的公用控件（SVG）。颜色和按钮色调直接取自 studio/shared/UIStyle.lua，
新增 robux（R$ 绿）、danger（买不起红）两个色调；稀有度颜色和 A-C5 / A-E3 一致。"""
import math
from common import *

INK, MUTED, PANEL, EDGE = "#F6F3FF", "#A5ADD6", "#0F122C", "#7884C4"
# { 上, 下, 发光, 文字描边 } —— 与 UIStyle.TONES 一致
TONES = {
    "ember": ("#FF9E52", "#EC3E68", "#FF705A", "#781630"),
    "emerald": ("#60F6B6", "#0AAA94", "#40ECAA", "#065446"),
    "amber": ("#FFDE68", "#F4921C", "#FFC440", "#7A4206"),
    "boost": ("#56E0FF", "#7C58FF", "#6EAAFF", "#1E186E"),
    "catch": ("#8CFFDC", "#24BAE2", "#60ECE0", "#085060"),
    "gold": ("#FFE88C", "#F0A024", "#FFD25A", "#6E4006"),
    "slate": ("#5C6696", "#343A62", "#5A64A0", "#12142C"),
    "robux": ("#86FFB2", "#16B06A", "#5CF2A0", "#08452A"),   # 新增：Robux 按钮
    "danger": ("#FF8A8A", "#D8344C", "#FF5E6E", "#5A0E1A"),  # 新增：买不起 / 警告
}
# 部件 5 档（与 A-C5 TIER 一致）
PART = {1: ("基础", "#B8C2D1", "#8E9AB0", "#3B4258"), 2: ("高级", "#2F8CFF", "#2F8CFF", "#102C6E"),
        3: ("精英", "#FFC53D", "#FFC53D", "#3A2508"), 4: ("史诗", "#A45CFF", "#A45CFF", "#2A0F5E"),
        5: ("传说", "#FF9A2E", "#FF9A2E", "#4A1A06")}
# 机器人稀有度（与 A-E3 RAR 一致）
RAR = {"普通": "#B8C2D1", "稀有": "#2F8CFF", "史诗": "#A45CFF", "传说": "#FF9A2E", "限定": "#FFC53D", "活动": "#4FD8FF"}
RAR_DARK = {"普通": "#2E3550", "稀有": "#0E2A66", "史诗": "#2A0F5E", "传说": "#4A1A06", "限定": "#4A3206", "活动": "#0B3A52"}
_uid = [0]


def uid(p="u"):
    _uid[0] += 1
    return f"{p}{_uid[0]}"


def fmt(n):
    """大数字缩写：12.4K / 1.2M（U13）。"""
    if n >= 1_000_000:
        v = n / 1_000_000
        return f"{v:.1f}M".replace(".0M", "M")
    if n >= 10_000:
        v = n / 1000
        return f"{v:.1f}K".replace(".0K", "K")
    return f"{n:,}"


def T(x, y, s, size=20, fill=INK, weight=800, anchor="start", stroke=None, sw=3, extra=""):
    ex = extra
    if stroke:
        ex += f' stroke="{stroke}" stroke-width="{sw}" paint-order="stroke" stroke-linejoin="round"'
    return text(x, y, s, size, fill, weight, anchor, ex)


def defs_ui():
    o = [glow_filters()]
    for k, (a, b, g, s) in TONES.items():
        o.append(f'<linearGradient id="btn_{k}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>')
    o.append('<linearGradient id="edgeG" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#D4DAFF" stop-opacity="0.95"/>'
             '<stop offset="0.5" stop-color="#7884C4" stop-opacity="0.55"/><stop offset="1" stop-color="#7884C4" stop-opacity="0.2"/></linearGradient>')
    o.append('<linearGradient id="sheenG" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.10"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/></linearGradient>')
    o.append('<linearGradient id="hiG" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.55"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0.05"/></linearGradient>')
    o.append('<linearGradient id="rowG" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#1D2350"/><stop offset="1" stop-color="#151A3E"/></linearGradient>')
    for k, c in RAR.items():
        o.append(f'<linearGradient id="rar_{k}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{c}"/><stop offset="1" stop-color="{RAR_DARK[k]}"/></linearGradient>')
    for k, (_, c, top, bot) in PART.items():
        o.append(f'<linearGradient id="part_{k}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bot}"/></linearGradient>')
    o.append('<radialGradient id="coinG" cx="0.35" cy="0.3" r="0.8"><stop offset="0" stop-color="#FFF4B8"/><stop offset="0.5" stop-color="#FFC53D"/><stop offset="1" stop-color="#E08A00"/></radialGradient>')
    o.append('<linearGradient id="barG" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#56E0FF"/><stop offset="1" stop-color="#7C58FF"/></linearGradient>')
    o.append('<linearGradient id="barGold" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#FFE88C"/><stop offset="1" stop-color="#F0A024"/></linearGradient>')
    return "".join(o)


# ---------------------------------------------------------------- 面板
def glass(x, y, w, h, title=None, sub=None, close=False, r=20, op=0.92):
    """面板：夜空深蓝底 + 粗黑外描边（Roblox 常见做法）+ 内侧亮边；标题白字黑描边；关闭 = 红圆白叉。"""
    o = [f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r}" fill="{PANEL}" opacity="{op}" stroke="#16162A" stroke-width="5"/>',
         f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{min(h, 90):.1f}" rx="{r}" fill="url(#sheenG)"/>',
         f'<rect x="{x+3:.1f}" y="{y+3:.1f}" width="{w-6:.1f}" height="{h-6:.1f}" rx="{r-3}" fill="none" stroke="url(#edgeG)" stroke-width="2"/>']
    if title:
        o.append(rlabel(x + 24, y + 44, title, 28, anchor="start"))
        if sub:
            o.append(T(x + 34 + len(title) * 28, y + 42, sub, 15, MUTED, 700))
    if close:
        cx, cy = x + w - 26, y + 24
        o.append(f'<circle cx="{cx:.1f}" cy="{cy+3:.1f}" r="22" fill="#16162A"/>'
                 f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="22" fill="#FF3B4E" stroke="#16162A" stroke-width="4"/>'
                 f'<path d="M{cx-8:.1f},{cy-8:.1f} L{cx+8:.1f},{cy+8:.1f} M{cx+8:.1f},{cy-8:.1f} L{cx-8:.1f},{cy+8:.1f}" stroke="#16162A" stroke-width="10" stroke-linecap="round"/>'
                 f'<path d="M{cx-8:.1f},{cy-8:.1f} L{cx+8:.1f},{cy+8:.1f} M{cx+8:.1f},{cy-8:.1f} L{cx-8:.1f},{cy+8:.1f}" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round"/>')
    return "".join(o)


def row(x, y, w, h, r=14, stroke="#323A78"):
    return f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r}" fill="url(#rowG)" stroke="{stroke}" stroke-width="1.5"/>'


def tag(x, y, label, col, size=13, dark="#101326"):
    w = len(label) * size * 0.95 + 16
    return pill(x, y, w, size + 10, col, None, 0, 1) + T(x + w / 2, y + size + 4, label, size, dark, 900, "middle")


# ---------------------------------------------------------------- 按钮（Roblox 常见样式：粗黑描边 + 底部厚边 + 亮色渐变 + 黑色粗体字）
OUT = "#16162A"   # 统一描边色
FONT_EN = "'Arial Black','Microsoft YaHei UI','Microsoft YaHei',sans-serif"
# { 左上, 右下, 文字色 } —— 11-30 改为 Roblox 常见风格；文字统一白字粗黑描边（参考商店截图 Buy 1 / Buy 3），只有禁用灰按钮用深灰字
BTN = {
    "ember": ("#FFE14D", "#FF8A1F", "#FFFFFF"),     # 主操作（金币购买）
    "gold": ("#FFF27A", "#FFB21F", "#FFFFFF"),      # 领取
    "emerald": ("#C6FF5C", "#2FD36B", "#FFFFFF"),   # 确认 / 装备
    "robux": ("#8CFFC0", "#19C46A", "#FFFFFF"),     # Robux
    "boost": ("#86F3FF", "#5C8BFF", "#FFFFFF"),     # 次要 / 信息
    "catch": ("#9CFFE6", "#2FC8E8", "#FFFFFF"),
    "amber": ("#FFE88C", "#FF9A2E", "#FFFFFF"),
    "danger": ("#FF9A9A", "#FF3B5C", "#FFFFFF"),
    "slate": ("#D2D6E2", "#8C92AA", "#3A3F55"),  # 禁用 / 买不起
    "lime_orange": ("#C6F05C", "#FFA62B", "#FFFFFF"),  # 参考图 +10 LUCK
    "blue": ("#6FD2FF", "#1F7BFF", "#FFFFFF"),     # 参考图 Buy 1 / Buy 3：白字黑描边
    "sun_sky": ("#FFE45C", "#4FE0FF", "#FFFFFF"),      # 参考图 X4 MONEY
}


def button(x, y, w, h, label, tone="ember", icon=None, size=None, glow=True, sub=None):
    """Roblox 风格胶囊按钮：粗黑描边、底部加厚（立体感）、左上→右下亮色渐变、上半高光、白字粗黑描边（禁用灰按钮为深灰字）。"""
    a, b, tc = BTN[tone]
    gid = uid("bg")
    sw = max(2.5, h * 0.085)
    dep = max(2.5, h * 0.1)
    size = size or int(h * 0.44)
    o = [f'<linearGradient id="{gid}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>',
         f'<rect x="{x:.1f}" y="{y+dep:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{h/2:.1f}" fill="{OUT}" stroke="{OUT}" stroke-width="{sw:.1f}"/>',
         f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{h/2:.1f}" fill="url(#{gid})" stroke="{OUT}" stroke-width="{sw:.1f}"/>',
         f'<rect x="{x+h*0.22:.1f}" y="{y+h*0.1:.1f}" width="{max(0, w-h*0.44):.1f}" height="{h*0.32:.1f}" rx="{h*0.16:.1f}" fill="#FFFFFF" opacity="0.38"/>']
    cx = x + w / 2
    ty = y + h / 2 + size * 0.36 - (size * 0.35 if sub else 0)
    ascii_ = all(ord(c) < 128 for c in label)
    tw = len(label) * size * (0.72 if ascii_ else 1.0)
    if icon:
        isz = size * 1.35
        ix = cx - tw / 2 - isz * 0.42
        cx += isz * 0.45
        iy = y + h / 2 - (size * 0.35 if sub else 0)
        o.append(vicon({"coin": "coin", "robux": "robux", "lock": "lock", "plus": "plus"}[icon], ix, iy, isz))
    fam = FONT_EN if ascii_ else FONT
    stroke = f' stroke="{OUT}" stroke-width="{size*0.24:.1f}" paint-order="stroke" stroke-linejoin="round"' if tc == "#FFFFFF" else ""
    o.append(f'<text x="{cx:.1f}" y="{ty:.1f}" font-family="{fam}" font-size="{size}" font-weight="900" fill="{tc}" text-anchor="middle"{stroke}>{esc(label)}</text>')
    if sub:
        o.append(f'<text x="{x+w/2:.1f}" y="{ty+size*0.95:.1f}" font-family="{FONT}" font-size="{int(size*0.62)}" font-weight="900" fill="{tc}" text-anchor="middle"{stroke}>{esc(sub)}</text>')
    return "".join(o)


def rlabel(x, y, s, size=22, fill="#FFFFFF", anchor="middle"):
    """Roblox 风格标签字：白色粗体 + 粗黑描边（参考图 INDEX / SHOP）。"""
    fam = FONT_EN if all(ord(c) < 128 for c in s) else FONT
    return (f'<text x="{x:.1f}" y="{y:.1f}" font-family="{fam}" font-size="{size}" font-weight="900" fill="{fill}" text-anchor="{anchor}" '
            f'stroke="{OUT}" stroke-width="{size*0.24:.1f}" paint-order="stroke" stroke-linejoin="round">{esc(s)}</text>')


def round_btn(cx, cy, r, icon, tone=None, dot=None, label=None):
    """入口按钮（U14）：大图标 + 压在底部的白字黑描边标签 + 红点（参考图 INDEX）。icon 为 vicon 名称。"""
    o = [vicon(icon, cx, cy - r * 0.12, r * 2.0)]
    if label:
        o.append(rlabel(cx, cy + r * 0.95, label, int(r * 0.5)))
    if dot is not None:
        o.append(reddot(cx + r * 0.78, cy - r * 0.8, dot))
    return "".join(o)


# ---------------------------------------------------------------- 图标（Roblox 常见「矢量卡通」风格）
# 每个图标画在 100 × 100 的框里：主体 = 粗黑描边 + 向下的厚边 + 底部暗面 + 左上高光；细节层只描细边。
def _circ(cx, cy, r):
    return f"M{cx-r},{cy} a{r},{r} 0 1 0 {2*r},0 a{r},{r} 0 1 0 {-2*r},0 Z"


def _rrect(x, y, w, h, r):
    return f"M{x+r},{y} h{w-2*r} a{r},{r} 0 0 1 {r},{r} v{h-2*r} a{r},{r} 0 0 1 {-r},{r} h{-(w-2*r)} a{r},{r} 0 0 1 {-r},{-r} v{-(h-2*r)} a{r},{r} 0 0 1 {r},{-r} Z"


def _poly(pts_):
    return "M" + " L".join(f"{a:.1f},{b:.1f}" for a, b in pts_) + " Z"


def _star(cx, cy, r, k=0.48, n=5, rot=-90):
    p = []
    for i in range(2 * n):
        a = math.radians(rot + i * 180 / n)
        rr = r if i % 2 == 0 else r * k
        p.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    return _poly(p)


def _body(d, base, dark, sw=7, dep=6, hl=None):
    cid = uid("vc")
    o = [f'<path d="{d}" transform="translate(0,{dep})" fill="{OUT}" stroke="{OUT}" stroke-width="{sw}" stroke-linejoin="round"/>',
         f'<path d="{d}" fill="{OUT}" stroke="{OUT}" stroke-width="{sw}" stroke-linejoin="round"/>',
         f'<clipPath id="{cid}"><path d="{d}"/></clipPath><g clip-path="url(#{cid})">',
         f'<path d="{d}" fill="{dark}"/><path d="{d}" transform="translate(0,{-dep*1.15})" fill="{base}"/>']
    if hl:
        hx, hy, rx, ry, rot = hl
        o.append(f'<ellipse cx="{hx}" cy="{hy}" rx="{rx}" ry="{ry}" fill="#FFFFFF" opacity="0.45" transform="rotate({rot} {hx} {hy})"/>')
    o.append("</g>")
    return "".join(o)


def _det(d, fill, sw=4, stroke=OUT):
    return f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round"/>'


def _icon_layers(name):
    if name == "coin":
        return (_body(_circ(50, 46, 38), "#FFC93C", "#E8890A", hl=(34, 28, 12, 7, -35))
                + _det(_circ(50, 44, 24), "#FFD95A", 4, "#C47A00") + _det(_star(50, 44, 13), "#FFF2B0", 3, "#C47A00"))
    if name == "coins":  # 金币堆（金币计数器）
        return (_body(_circ(36, 58, 28), "#FFC93C", "#E8890A") + _det(_circ(36, 56, 17), "#FFD95A", 3.5, "#C47A00")
                + _body(_circ(64, 40, 28), "#FFC93C", "#E8890A", hl=(54, 26, 9, 5, -35)) + _det(_circ(64, 38, 17), "#FFD95A", 3.5, "#C47A00")
                + _det(_star(64, 38, 9), "#FFF2B0", 2.5, "#C47A00"))
    if name == "robux":
        hx = [(50 + 40 * math.cos(math.radians(30 + 60 * k)), 46 + 40 * math.sin(math.radians(30 + 60 * k))) for k in range(6)]
        hi = [(50 + 18 * math.cos(math.radians(30 + 60 * k)), 46 + 18 * math.sin(math.radians(30 + 60 * k))) for k in range(6)]
        return _body(_poly(hx), "#3FE07A", "#1E9E4E", hl=(34, 26, 10, 6, -30)) + _det(_poly(hi), "#1E9E4E", 4.5)
    if name == "clover":
        d = "".join(_circ(50 + dx * 17, 42 + dy * 17, 19) for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)))
        return (f'<path d="M50,44 Q60,72 76,88" fill="none" stroke="{OUT}" stroke-width="13" stroke-linecap="round"/>'
                f'<path d="M50,44 Q60,72 76,88" fill="none" stroke="#2A9E45" stroke-width="6" stroke-linecap="round"/>'
                + _body(d, "#4CD964", "#2A9E45", hl=(30, 22, 7, 5, -30)) + _det(_circ(50, 42, 6), "#2A9E45", 3))
    if name == "dice":
        return (_body(_rrect(14, 10, 72, 72, 16), "#FFFFFF", "#C3C9DC", hl=(30, 22, 10, 5, -20))
                + "".join(_det(_circ(50 + dx * 19, 44 + dy * 19, 7), OUT, 0) for dx, dy in ((-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1))))
    if name == "book":  # 参考图 INDEX：蓝色书
        return (_body(_poly([(22, 18), (78, 10), (84, 76), (28, 86)]), "#1F6FD6", "#164FA8")
                + _det(_poly([(28, 80), (82, 72), (84, 80), (30, 88)]), "#FFFFFF", 3.5)
                + _body(_poly([(16, 14), (72, 6), (78, 72), (22, 80)]), "#43A8FF", "#2A80E8", sw=6, dep=3, hl=(30, 20, 10, 5, -10))
                + _det(_poly([(28, 20), (62, 15), (64, 36), (30, 41)]), "#8FD0FF", 3, "#2A80E8"))
    if name == "bag":  # 参考图背包：棕色皮质 + 金扣
        return (f'<path d="M36,22 Q36,6 50,6 Q64,6 64,22" fill="none" stroke="{OUT}" stroke-width="13"/><path d="M36,22 Q36,6 50,6 Q64,6 64,22" fill="none" stroke="#8A4A22" stroke-width="6"/>'
                + _body(_rrect(14, 20, 72, 64, 16), "#B8642E", "#7A3E1A", hl=(28, 32, 8, 5, -20))
                + _det(_rrect(8, 44, 14, 30, 6), "#9A5226", 4) + _det(_rrect(78, 44, 14, 30, 6), "#9A5226", 4)
                + _det("M14,40 Q14,24 30,24 L70,24 Q86,24 86,40 L86,52 Q50,62 14,52 Z", "#C97A3E", 4)
                + _det(_rrect(40, 46, 20, 16, 4), "#FFC93C", 4) + _det(_rrect(46, 51, 8, 6, 2), "#7A3E1A", 2))
    if name == "basket":  # 参考图 SHOP：红色购物篮
        return (f'<path d="M24,40 Q50,0 76,40" fill="none" stroke="{OUT}" stroke-width="13" stroke-linecap="round"/><path d="M24,40 Q50,0 76,40" fill="none" stroke="#C21F35" stroke-width="6" stroke-linecap="round"/>'
                + _body(_poly([(8, 38), (92, 38), (82, 84), (18, 84)]), "#FF3B4E", "#C21F35", hl=(26, 46, 12, 4, 0))
                + _det(_rrect(4, 32, 92, 14, 7), "#FF6B78", 4)
                + "".join(_det(_rrect(26 + k * 14, 54, 7, 20, 3.5), "#9E1428", 0) for k in range(4)))
    if name == "egg":
        d = "M50,6 C80,6 86,52 86,62 C86,84 70,92 50,92 C30,92 14,84 14,62 C14,52 20,6 50,6 Z"
        return (_body(d, "#F6F7FC", "#C5CBE0", hl=(34, 28, 8, 13, -20))
                + _det(_circ(40, 50, 8), "#7FD8FF", 3.5) + _det(_circ(62, 66, 6), "#FFC93C", 3.5) + _det(_circ(58, 34, 5), "#A46BFF", 3))
    if name == "potion":
        return (_det(_rrect(38, 4, 24, 14, 4), "#A86A3E", 4)
                + _body("M40,16 L60,16 L60,32 Q86,42 86,66 Q86,92 50,92 Q14,92 14,66 Q14,42 40,32 Z", "#E6FAFF", "#A9DDEB")
                + _det("M18,62 Q50,52 82,62 Q84,88 50,88 Q16,88 18,62 Z", "#3BD85C", 0)
                + f'<ellipse cx="32" cy="52" rx="5" ry="10" fill="#FFFFFF" opacity="0.7"/>')
    if name == "rocket":
        return (_det("M38,70 Q50,100 62,70 Z", "#FFB347", 4)
                + _det(_poly([(30, 50), (16, 76), (34, 72)]), "#FF4D5E", 4) + _det(_poly([(70, 50), (84, 76), (66, 72)]), "#FF4D5E", 4)
                + _body("M50,4 Q74,24 70,72 L30,72 Q26,24 50,4 Z", "#FFFFFF", "#C3C9DC", hl=(42, 24, 5, 12, 0))
                + _det(_circ(50, 38, 10), "#4FD8FF", 4))
    if name == "planet":
        return (f'<ellipse cx="50" cy="50" rx="46" ry="14" fill="none" stroke="{OUT}" stroke-width="14" transform="rotate(-18 50 50)"/>'
                + _body(_circ(50, 46, 32), "#B07BFF", "#7444D8", hl=(38, 32, 9, 6, -30))
                + f'<path d="M6,58 Q50,82 94,40" fill="none" stroke="{OUT}" stroke-width="14" stroke-linecap="round" transform="rotate(0)"/>'
                + f'<path d="M6,58 Q50,82 94,40" fill="none" stroke="#FFD25A" stroke-width="6" stroke-linecap="round"/>')
    if name == "x2":
        return (_body(_circ(50, 46, 40), "#FFD25A", "#F0A024", hl=(34, 26, 10, 6, -35))
                + f'<text x="50" y="62" font-family="{FONT_EN}" font-size="40" font-weight="900" fill="{OUT}" text-anchor="middle">x2</text>')
    if name == "lock":
        return (f'<path d="M30,44 L30,30 Q30,8 50,8 Q70,8 70,30 L70,44" fill="none" stroke="{OUT}" stroke-width="18"/>'
                f'<path d="M30,44 L30,30 Q30,8 50,8 Q70,8 70,30 L70,44" fill="none" stroke="#C9D1E0" stroke-width="8"/>'
                + _body(_rrect(16, 40, 68, 48, 12), "#FFC93C", "#E8890A", hl=(30, 50, 8, 4, 0))
                + _det("M50,54 m-7,0 a7,7 0 1 0 14,0 a7,7 0 1 0 -14,0 M47,60 L45,74 L55,74 L53,60 Z", OUT, 0))
    if name == "gift":
        return (_body(_rrect(14, 42, 72, 46, 8), "#FF4D7A", "#C21F55")
                + _body(_rrect(8, 28, 84, 20, 7), "#FF6B92", "#D23060", dep=3, hl=(24, 34, 10, 3, 0))
                + _det(_rrect(43, 28, 14, 60, 2), "#FFD25A", 3.5)
                + _det("M50,28 Q30,4 22,18 Q20,28 50,28 Z M50,28 Q70,4 78,18 Q80,28 50,28 Z", "#FFD25A", 4))
    if name == "trophy":
        return (_det(_rrect(30, 78, 40, 14, 4), "#A86A3E", 4) + _det(_rrect(44, 62, 12, 18, 2), "#E8890A", 4)
                + f'<path d="M24,22 Q6,22 10,38 Q14,52 30,50 M76,22 Q94,22 90,38 Q86,52 70,50" fill="none" stroke="{OUT}" stroke-width="12"/>'
                + f'<path d="M24,22 Q6,22 10,38 Q14,52 30,50 M76,22 Q94,22 90,38 Q86,52 70,50" fill="none" stroke="#FFC93C" stroke-width="5"/>'
                + _body("M22,10 L78,10 L74,40 Q70,64 50,64 Q30,64 26,40 Z", "#FFC93C", "#E8890A", hl=(36, 22, 6, 10, 0)))
    if name == "star":
        return _body(_star(50, 50, 44), "#FFD25A", "#F0A024", hl=(40, 34, 8, 5, -30))
    if name == "crown":
        return (_body(_poly([(10, 30), (30, 52), (50, 18), (70, 52), (90, 30), (82, 82), (18, 82)]), "#FFC93C", "#E8890A", hl=(30, 60, 10, 4, 0))
                + _det(_circ(50, 64, 7), "#FF4D7A", 3.5) + _det(_circ(28, 68, 5), "#4FD8FF", 3) + _det(_circ(72, 68, 5), "#4FD8FF", 3))
    if name == "gear":
        p = []
        for t in range(8):  # 8 个齿，每齿 4 个点（齿顶平）
            c = math.radians(t * 45)
            for da, rr in ((-0.30, 33), (-0.17, 44), (0.17, 44), (0.30, 33)):
                p.append((50 + rr * math.cos(c + da), 48 + rr * math.sin(c + da)))
        return _body(_poly(p), "#D2D8E6", "#8C94AE", hl=(36, 30, 8, 5, -30)) + _det(_circ(50, 48, 13), "#5A6180", 4)
    if name == "plus":
        return (_body(_circ(50, 46, 40), "#FFFFFF", "#C3C9DC")
                + _det("M50,26 L50,66 M30,46 L70,46", "none", 12, "#19C46A"))
    if name == "wrench":
        return _body("M64,8 Q86,6 92,26 L80,34 L70,24 L62,32 L72,42 L66,54 Q48,60 40,46 L14,72 Q8,84 20,88 Q30,92 34,82 L58,56 Q44,44 50,30 Q52,10 64,8 Z", "#D2D8E6", "#8C94AE", hl=(62, 18, 6, 4, -30))
    if name == "bot":  # 维修机器人头（机器人栏 / 背包）
        return (f'<path d="M50,20 L50,6" stroke="{OUT}" stroke-width="10" stroke-linecap="round"/><path d="M50,20 L50,6" stroke="#C3C9DC" stroke-width="4"/>'
                + _det(_circ(50, 8, 7), "#FFC93C", 4)
                + _body(_rrect(10, 18, 80, 66, 24), "#F2F5FF", "#B9C1DA", hl=(28, 30, 10, 5, -20))
                + _det(_rrect(20, 34, 60, 32, 14), "#1E2A6E", 4)
                + _det(_circ(37, 50, 7), "#56E0FF", 0) + _det(_circ(63, 50, 7), "#56E0FF", 0)
                + _det(_rrect(2, 42, 10, 22, 4), "#FF9E52", 4) + _det(_rrect(88, 42, 10, 22, 4), "#FF9E52", 4))
    # ---- 12-01 补：四个部位（取代 rocket / gear / star 凑数）
    if name == "nose":  # 鼻锥：白色尖锥 + 蓝色斜纹 + 舷窗 + 石墨接口环
        d = "M50,6 Q82,38 82,74 L18,74 Q18,38 50,6 Z"
        cid = uid("vc")
        return (_body(d, "#FFFFFF", "#C3C9DC", hl=(40, 30, 5, 12, 20))
                + f'<clipPath id="{cid}"><path d="{d}"/></clipPath><g clip-path="url(#{cid})">'
                + f'<path d="M10,58 L90,40 L90,50 L10,68 Z" fill="#2F8CFF"/></g>'
                + _det(_circ(50, 40, 9), "#4FD8FF", 4) + _body(_rrect(12, 72, 76, 16, 5), "#4A5070", "#2E3247", sw=6, dep=3))
    if name == "tank":  # 燃料舱：白色圆柱 + 石墨端盖 + 绿 / 蓝色带
        return (_body(_rrect(22, 12, 56, 76, 10), "#FFFFFF", "#C3C9DC", hl=(34, 30, 5, 14, 0))
                + _det(_rrect(18, 6, 64, 12, 5), "#4A5070", 4) + _det(_rrect(18, 82, 64, 12, 5), "#4A5070", 4)
                + _det(_rrect(22, 32, 56, 9, 2), "#3BD85C", 3.5) + _det(_rrect(22, 58, 56, 9, 2), "#2F8CFF", 3.5))
    if name == "engine":  # 发动机：白色机匣 + 石墨喷管 + 橙色尾焰
        return (_det("M24,54 Q50,104 76,54 Z", "#FF9A2E", 4) + _det("M36,54 Q50,86 64,54 Z", "#FFE45C", 0)
                + _body(_poly([(34, 30), (66, 30), (80, 56), (20, 56)]), "#5A6180", "#2E3247", sw=6, dep=4)
                + _body(_rrect(18, 2, 64, 32, 8), "#FFFFFF", "#C3C9DC", hl=(32, 10, 8, 4, 0))
                + _det(_rrect(18, 14, 64, 8, 2), "#2F8CFF", 3.5))
    if name == "fins":  # 尾翼：石墨机身段 + 两片后掠翼（蓝）+ 中间腹鳍
        return (_body(_poly([(38, 20), (10, 74), (10, 88), (38, 70)]), "#43A8FF", "#1F6FD6", sw=6, dep=4, hl=(22, 62, 4, 10, 30))
                + _body(_poly([(62, 20), (90, 74), (90, 88), (62, 70)]), "#43A8FF", "#1F6FD6", sw=6, dep=4)
                + _body(_rrect(36, 6, 28, 76, 8), "#5A6180", "#2E3247", sw=6, dep=4, hl=(44, 18, 3, 8, 0))
                + _det(_rrect(46, 60, 8, 32, 3), "#FF4D5E", 3.5))
    # ---- 12-01 补：三颗蛋（M3 / A-E3 造型）
    if name in ("egg_moon", "egg_jupiter", "egg_neptune"):
        d = "M50,6 C80,6 86,52 86,62 C86,84 70,92 50,92 C30,92 14,84 14,62 C14,52 20,6 50,6 Z"
        base, dark = {"egg_moon": ("#EEF1F8", "#B9C0D2"), "egg_jupiter": ("#E8C9A0", "#B4825A"), "egg_neptune": ("#3E6FE6", "#1E3FA8")}[name]
        cid = uid("vc")
        inner = []
        if name == "egg_moon":  # 环形坑纹
            for x, y, r in ((36, 40, 9), (62, 30, 6), (60, 60, 11), (34, 70, 6), (72, 76, 5)):
                inner.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#C5CADA" stroke="#9AA3B5" stroke-width="2.5"/>'
                             f'<circle cx="{x+1.5}" cy="{y+1.5}" r="{r*0.6:.1f}" fill="#A7AEC3"/>')
        elif name == "egg_jupiter":  # 条带 + 红斑
            for y, h, col in ((24, 8, "#9A6A48"), (38, 10, "#F6E6C8"), (52, 9, "#B4703F"), (66, 10, "#F1DFC0"), (80, 8, "#8A6248")):
                inner.append(f'<rect x="0" y="{y}" width="100" height="{h}" fill="{col}"/>')
            inner.append(f'<ellipse cx="62" cy="58" rx="11" ry="6" fill="#C4493A" stroke="{OUT}" stroke-width="2.5"/>')
        else:  # 深蓝冰晶 + 暗斑
            for x, y, r in ((34, 34, 8), (64, 46, 10), (40, 70, 7), (70, 74, 6)):
                inner.append(f'<path d="M{x},{y-r*1.5} L{x+r*0.6},{y} L{x},{y+r*1.5} L{x-r*0.6},{y} Z" fill="#BFE9FF" stroke="#FFFFFF" stroke-width="2"/>')
            inner.append(f'<ellipse cx="52" cy="60" rx="10" ry="5" fill="#16246A"/>')
        return (_body(d, base, dark, hl=(32, 26, 7, 12, -20)).replace("</g>", "", 0)
                + f'<clipPath id="{cid}"><path d="{d}"/></clipPath><g clip-path="url(#{cid})">' + "".join(inner)
                + f'<ellipse cx="32" cy="26" rx="7" ry="12" fill="#FFFFFF" opacity="0.4" transform="rotate(-20 32 26)"/></g>'
                + f'<path d="{d}" fill="none" stroke="{OUT}" stroke-width="5"/>')
    raise KeyError(name)


def vicon(name, cx, cy, size):
    """Roblox 风格图标，size = 外框边长（px）。"""
    k = size / 100
    return f'<g transform="translate({cx-size/2:.1f} {cy-size/2:.1f}) scale({k:.4f})">{_icon_layers(name)}</g>'


# 兼容旧接口（r = 半径）
def coin(x, y, r):
    return vicon("coin", x, y, r * 2.4)


def robux(x, y, r, col=None, inner=None):
    return vicon("robux", x, y, r * 2.4)


def plus(x, y, r):
    return vicon("plus", x, y, r * 2.4)


def reddot(x, y, n=None):
    if n is None or n == 0:
        return f'<circle cx="{x:.1f}" cy="{y:.1f}" r="9" fill="#FF3B5C" stroke="{OUT}" stroke-width="3.5"/>'
    s = str(n)
    w = max(26, 14 + len(s) * 11)
    return (f'<rect x="{x-w/2:.1f}" y="{y-13:.1f}" width="{w:.1f}" height="26" rx="13" fill="#FF3B5C" stroke="{OUT}" stroke-width="3.5"/>'
            + rlabel(x, y + 6, s, 16))


def clover(x, y, s, col=None):
    return vicon("clover", x, y, s * 2.6)


def dice(x, y, s):
    return vicon("dice", x, y, s * 2.4)


def book(x, y, s, col=None):
    return vicon("book", x, y, s * 2.3)


def bag(x, y, s):
    return vicon("bag", x, y, s * 2.4)


def shop(x, y, s):
    return vicon("basket", x, y, s * 2.4)


def egg_icon(x, y, s, col=None, spot=None):
    return vicon("egg", x, y, s * 2.2)


def potion_icon(x, y, s):
    return vicon("potion", x, y, s * 2.2)


def rocket_icon(x, y, s, col=None):
    return vicon("rocket", x, y, s * 2.2)


def planet_icon(x, y, s, col=None, ring=None):
    return vicon("planet", x, y, s * 2.2)


def x2_badge(x, y, s, col=None, label="×2"):
    return vicon("x2", x, y, s * 2.3)


def star(x, y, r, col=None):
    return vicon("star", x, y, r * 2.2)


def lock_icon(cx, cy, s=1.0, fill=None):
    return vicon("lock", cx, cy, 34 * s)


# ---------------------------------------------------------------- 条 / 卡
def bar(x, y, w, h, f, grad="barG", bg="#1A1F48"):
    return (f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{h/2:.1f}" fill="{bg}" stroke="#323A78" stroke-width="1.2"/>'
            + (f'<rect x="{x:.1f}" y="{y:.1f}" width="{max(h, w*f):.1f}" height="{h:.1f}" rx="{h/2:.1f}" fill="url(#{grad})"/>' if f > 0 else "")
            + f'<rect x="{x+h*0.3:.1f}" y="{y+h*0.15:.1f}" width="{max(0, w*f-h*0.6):.1f}" height="{h*0.3:.1f}" rx="{h*0.15:.1f}" fill="#FFFFFF" opacity="0.3"/>')


def pips(x, y, n, k, r=7, gap=20, on="#7CF29A", robux_last=False):
    """等级小点：n 格，已到 k 格；robux_last 时最后一格是 R$ 格。"""
    o = []
    for i in range(n):
        cx = x + i * gap
        if robux_last and i == n - 1:
            o.append(f'<circle cx="{cx:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="#0F3A26" stroke="#5CF2A0" stroke-width="1.6"/>'
                     + robux(cx, y, r * 0.55, "#5CF2A0", "#0F3A26"))
        elif i < k:
            o.append(f'<circle cx="{cx:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="{on}" stroke="#FFFFFF" stroke-width="1.4"/>')
        else:
            o.append(f'<circle cx="{cx:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="#1A1F48" stroke="#5A64A0" stroke-width="1.4"/>')
    return "".join(o)


def rar_card(x, y, w, h, rar, r=14, state="own"):
    """稀有度卡底：state = own（彩色）/ dim（未拥有，暗）/ lock（未解锁）。传说用彩虹描边。"""
    col = RAR.get(rar, "#7884C4")
    o = []
    if state == "own":
        if rar in ("史诗", "传说", "限定", "活动"):
            o.append(f'<rect x="{x-4:.1f}" y="{y-4:.1f}" width="{w+8:.1f}" height="{h+8:.1f}" rx="{r+4}" fill="{col}" opacity="0.35" filter="url(#blur8)"/>')
        o.append(f'<rect x="{x:.1f}" y="{y+4:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r}" fill="#16162A" stroke="#16162A" stroke-width="4"/>')
        o.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r}" fill="url(#rar_{rar})" stroke="#16162A" stroke-width="4"/>')
        o.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r}" fill="none" '
                 f'stroke="{"url(#rainbowH)" if rar == "传说" else "#FFFFFF"}" stroke-opacity="{1 if rar == "传说" else 0.55}" stroke-width="{3.5 if rar == "传说" else 2}"/>')
    else:
        o.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r}" fill="#141836" stroke="{col}" stroke-opacity="0.55" stroke-width="2"'
                 f'{" stroke-dasharray=\"6 5\"" if state == "lock" else ""}/>')
    return "".join(o)


def silhouette(svg):
    """把一段图形整体压成黑剪影（未拥有）。"""
    return f'<g filter="url(#silF)">{svg}</g>'


SIL_FILTER = ('<filter id="silF"><feColorMatrix type="matrix" values="0 0 0 0 0.04  0 0 0 0 0.05  0 0 0 0 0.12  0 0 0 1 0"/></filter>')


def price_card(cx, by, tier, name, price=None, short=None, w=176, h=92):
    """U2 部件价格卡（屏幕示意）：A-C5 价格卡的改良版，档位标签改为白字深描边，保证在同色底上可读。"""
    lab, rc, top, bot = PART[tier]
    en = {1: "BASIC", 2: "ADVANCED", 3: "ELITE", 4: "EPIC", 5: "LEGENDARY"}[tier]
    x, y = cx - w / 2, by - h
    o = []
    if tier >= 3:
        o.append(f'<rect x="{x-6:.1f}" y="{y-6:.1f}" width="{w+12:.1f}" height="{h+12:.1f}" rx="24" fill="{top if tier < 5 else "url(#rainbowH)"}" opacity="0.45" filter="url(#blur8)"/>')
    o.append(f'<rect x="{x:.1f}" y="{y+4:.1f}" width="{w:.1f}" height="{h:.1f}" rx="18" fill="#16162A" stroke="#16162A" stroke-width="5"/>')
    o.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="18" fill="#16162A" stroke="#16162A" stroke-width="5"/>')
    o.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="18" fill="url(#part_{tier})" '
             f'stroke="{"url(#rainbowH)" if tier == 5 else "#FFFFFF"}" stroke-opacity="{1 if tier == 5 else 0.55}" stroke-width="{5 if tier == 5 else 2}"/>')
    o.append(f'<path d="M{cx-9:.1f},{by-1:.1f} L{cx:.1f},{by+10:.1f} L{cx+9:.1f},{by-1:.1f} Z" fill="{bot}"/>')
    lw = 112 if tier < 5 else 136
    o.append(pill(cx - lw / 2, y - 11, lw, 22, "#101326", rc if tier < 5 else "#FFB347", 1.5, 1))
    o.append(T(cx, y + 5, f"{en} · {lab}", 12, rc if tier < 5 else "#FFB347", 900, "middle"))
    o.append(T(cx, y + 42, name, 21, "#FFFFFF", 900, "middle", stroke="#101326", sw=3))
    if price is None:
        o.append(T(cx, y + 72, "背包不限量 · 不出售", 13, "#E6ECF5", 800, "middle", stroke="#101326", sw=2))
    else:
        col = "#FF6B6B" if short else "#FFE88C"
        tw = len(price) * 12
        o.append(coin(cx - tw / 2 - 6, y + 66, 9))
        o.append(T(cx - tw / 2 + 8, y + 74, price, 21, col, 900, stroke="#101326", sw=3))
    if short:
        o.append(pill(x - 8, by + 14, w + 16, 34, "#2A0E1A", "#FF5E6E", 2, 0.95))
        o.append(T(x + 4, by + 37, f"还差 {short}", 15, "#FFB3B3", 900))
        o.append(button(x + w - 86, by + 17, 92, 28, "获取金币", "robux", size=13, glow=False))
    return "".join(o)


TILE = {"orange": ("#FFB23D", "#FF5A1F"), "yellow": ("#FFF04D", "#FFB21F"), "blue": ("#5CD6FF", "#1F7BFF"),
        "green": ("#7CFFB0", "#19C46A"), "purple": ("#D08CFF", "#7C3BFF"), "pink": ("#FF9AD6", "#FF3B8E")}


def tile(cx, cy, s, icon, label, col="orange", dot=None):
    """分类方块按钮：亮色渐变方块 + 粗黑描边 + 大图标 + 压在底边的白字黑描边标签（参考图 Shop 左栏）。"""
    a, b = TILE[col]
    gid = uid("tg")
    x, y = cx - s / 2, cy - s / 2
    o = [f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>',
         f'<rect x="{x:.1f}" y="{y+s*0.05:.1f}" width="{s:.1f}" height="{s:.1f}" rx="{s*0.2:.1f}" fill="{OUT}" stroke="{OUT}" stroke-width="{s*0.05:.1f}"/>',
         f'<rect x="{x:.1f}" y="{y:.1f}" width="{s:.1f}" height="{s:.1f}" rx="{s*0.2:.1f}" fill="url(#{gid})" stroke="{OUT}" stroke-width="{s*0.05:.1f}"/>',
         f'<rect x="{x+s*0.1:.1f}" y="{y+s*0.06:.1f}" width="{s*0.8:.1f}" height="{s*0.22:.1f}" rx="{s*0.11:.1f}" fill="#FFFFFF" opacity="0.35"/>',
         vicon(icon, cx, cy - s * 0.06, s * 0.7)]
    if label:
        o.append(rlabel(cx, y + s + s * 0.08, label, int(s * 0.22)))
    if dot is not None:
        o.append(reddot(x + s - 4, y + 6, dot))
    return "".join(o)
