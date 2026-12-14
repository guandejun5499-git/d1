"""星间飞行互动 A 引力弹弓 + C 漂流补给舱 · 分镜 / 版式（12-13，给制作人确认）。
依据：主目录 docs/D1_星间飞行互动_设计方案.md v0.2 第 5.3 / 5.5 / 9 / 10 节；美术可行性意见（共享笔记）。
手机画面按 Galaxy A06 横屏（705 × 338，Roblox 顶栏 58，GUI 705 × 280），HUD 按 U-H1 定稿（飞行时隐藏磁贴和星图卡）。
游戏里的字用英文，图外说明用中文。用法：python t_transit_story.py [a|c]（不带参数两张都出）。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ui_kit import vicon, T, OUT, FONT_EN, defs_ui, button  # noqa: E402
from common import text, render, C, esc, glow_filters, pill  # noqa: E402

OUT_DIR = pathlib.Path(__file__).resolve().parents[1] / "transit"
OUT_DIR.mkdir(exist_ok=True)
W, H, TOP = 705, 338, 58          # A06 横屏
GW, GH = W, H - TOP
GOLD, CYAN, GREEN, VIO, RED = "#FFC53D", "#5CE1FF", "#3BD85C", "#9F8CFF", "#FF4D6A"
NAVY = "#141A3A"
KD, KM, KL, KGOLD, BELLY, EYE, PINK, AQUA = "#16206E", "#2F4BD0", "#7F9CFF", "#F5C86A", "#EEF2FF", "#7FE8FF", "#FF8AD8", "#7FFFE8"


def en(x, y, s, size, fill="#FFFFFF", anchor="start", stroke=True, op=1):
    ex = f' stroke="{OUT}" stroke-width="{size*0.2:.1f}" paint-order="stroke" stroke-linejoin="round"' if stroke else ""
    return (f'<text x="{x:.1f}" y="{y:.1f}" font-family="{FONT_EN}" font-size="{size:.1f}" font-weight="900" fill="{fill}" '
            f'text-anchor="{anchor}" opacity="{op}"{ex}>{esc(s)}</text>')


def cn(x, y, s, size=17, fill=C["text"], weight=700, anchor="start"):
    return text(x, y, s, size, fill, weight, anchor)


def para(x, y, lines, size=16, fill=C["sub"], lh=1.5, weight=600):
    return "".join(text(x, y + i * size * lh, s, size, fill, weight) for i, s in enumerate(lines))


# ---------------------------------------------------------------- 场景零件（设备坐标）
def space(seed=1, tint="#2A1E6E"):
    rng = random.Random(seed)
    o = [f'<radialGradient id="sp{seed}" cx="0.6" cy="0.35" r="0.9"><stop offset="0" stop-color="{tint}"/><stop offset="1" stop-color="#05061A"/></radialGradient>',
         f'<rect width="{W}" height="{H}" fill="url(#sp{seed})"/>',
         f'<ellipse cx="{W*0.3:.0f}" cy="{H*0.7:.0f}" rx="260" ry="70" fill="#7C3AFF" opacity="0.10" filter="url(#blur30)"/>']
    for _ in range(70):
        o.append(f'<circle cx="{rng.uniform(0, W):.1f}" cy="{rng.uniform(0, H):.1f}" r="{rng.choice([0.7, 1, 1.3, 1.8])}" fill="#FFFFFF" opacity="{rng.uniform(0.3, 0.9):.2f}"/>')
    return "".join(o)


def planet(cx, cy, r, kind="moon", glow=0.0):
    cols = {"moon": ("#E9ECF5", "#9AA0B8", "#5B6180"), "mars": ("#FFB27A", "#E0582E", "#7A2410"), "jup": ("#F6DDB8", "#D59A5E", "#6E4422")}[kind]
    gid = f"pl{kind}{int(cx)}{int(cy)}"
    o = []
    if glow:
        o.append(f'<circle cx="{cx}" cy="{cy}" r="{r*1.9:.1f}" fill="{VIO}" opacity="{0.18*glow:.2f}" filter="url(#blur30)"/>'
                 f'<circle cx="{cx}" cy="{cy}" r="{r*1.35:.1f}" fill="{CYAN}" opacity="{0.22*glow:.2f}" filter="url(#blur8)"/>')
    o.append(f'<radialGradient id="{gid}" cx="0.35" cy="0.3" r="0.85"><stop offset="0" stop-color="{cols[0]}"/><stop offset="0.6" stop-color="{cols[1]}"/>'
             f'<stop offset="1" stop-color="{cols[2]}"/></radialGradient><circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#{gid})"/>')
    if kind == "moon" and r > 14:
        for dx, dy, rr in ((-0.3, -0.1, 0.16), (0.25, 0.3, 0.12), (0.1, -0.4, 0.09)):
            o.append(f'<circle cx="{cx+dx*r:.1f}" cy="{cy+dy*r:.1f}" r="{rr*r:.1f}" fill="#7E849C" opacity="0.45"/>')
    return "".join(o)


def rocket(cx, cy, ang, s=1.0, flame=1.0, op=1):
    """侧视小火箭，ang = 机头朝向（度，0 = 向右）。"""
    f = (f'<path d="M-26,-5 Q{-26-30*flame:.1f},0 -26,5 Z" fill="#FFB33D" filter="url(#glowS)"/>'
         f'<path d="M-26,-3 Q{-26-16*flame:.1f},0 -26,3 Z" fill="#FFF4C8"/>') if flame else ""
    return (f'<g transform="translate({cx:.1f} {cy:.1f}) rotate({ang:.1f}) scale({s})" opacity="{op}">{f}'
            f'<path d="M-24,-7 L-30,-14 L-14,-7 Z M-24,7 L-30,14 L-14,7 Z" fill="#2F6BFF" stroke="{OUT}" stroke-width="1.5"/>'
            f'<path d="M-26,-7 L10,-7 Q24,-7 30,0 Q24,7 10,7 L-26,7 Z" fill="#F4F6FB" stroke="{OUT}" stroke-width="2"/>'
            f'<path d="M14,-6.2 Q24,-6 30,0 Q24,6 14,6.2 Z" fill="#E8453C"/>'
            f'<circle cx="2" cy="0" r="3.2" fill="#5CC8FF" stroke="{OUT}" stroke-width="1.2"/></g>')


def gate(cx, cy, r, state="normal", op=1):
    col = {"normal": (CYAN, VIO), "hot": ("#C6FF5C", GREEN), "perfect": ("#FFF4B8", GOLD), "dim": ("#8C92AA", "#4A5070")}[state]
    return (f'<g opacity="{op}"><ellipse cx="{cx}" cy="{cy}" rx="{r*0.42:.1f}" ry="{r:.1f}" fill="none" stroke="{col[1]}" stroke-width="{r*0.22:.1f}" opacity="0.5" filter="url(#glowS)"/>'
            f'<ellipse cx="{cx}" cy="{cy}" rx="{r*0.42:.1f}" ry="{r:.1f}" fill="none" stroke="{col[0]}" stroke-width="{r*0.09:.1f}"/></g>')


def arc_pts(cx, cy, r, a0, a1, n=40):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def poly(pts, col, w, op=1, dash=None, glow=False):
    d = "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts)
    da = f' stroke-dasharray="{dash}"' if dash else ""
    fl = ' filter="url(#glowS)"' if glow else ""
    return f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w}" stroke-linecap="round" opacity="{op}"{da}{fl}/>'


# 弹弓弧线：绕月球（中心 PC，半径 PR）从左下进、右上出，末端 = 掠过门
PC, PR, AR = (410, 196), 44, 80          # 星球中心、星球半径、弧线半径
A0, A1 = 160, 330                         # 弧线角度（度，SVG 坐标 y 向下）


def sling(progress=0.0, held=False, state="normal", fever=False, gate_state="normal", rocket_at=None, pull=0.0, show_arc=True, gate_op=1):
    """月球掠过段：弧线（未走过的虚线、走过的实线）、引力光、门、火箭。progress 0–1 = 火箭在弧线上的位置。"""
    o = [planet(*PC, PR, "moon", glow=pull)]
    pts = arc_pts(*PC, AR - 14 * pull, A0, A1)
    k = int(progress * (len(pts) - 1))
    if show_arc:
        col = "url(#rainbowH)" if fever else (CYAN if held else "#FFFFFF")
        if state == "dim":
            o.append(poly(pts, "#8C92AA", 3, 0.35, "2 9"))
        else:
            o.append(poly(pts[k:], col, 3, 0.75 if held else 0.55, "3 9", glow=held))
            if held and k > 0:
                o.append(poly(pts[:k + 1], "url(#rainbowH)" if fever else CYAN, 6, 0.95, glow=True))
        # 末端绿区（门两侧一段弧）
        if state != "dim":
            z = arc_pts(*PC, AR - 14 * pull, A1 - 22, A1, 10)
            o.append(poly(z, "#C6FF5C", 9, 0.55 if held else 0.3, glow=True))
    gx, gy = pts[-1]
    o.append(gate(gx, gy, 26, gate_state, gate_op))
    if pull > 0:  # 引力线：星球表面 → 火箭
        rx, ry = pts[k]
        for i, da in enumerate((-18, 0, 18)):
            a = math.atan2(ry - PC[1], rx - PC[0]) + math.radians(da)
            sx, sy = PC[0] + PR * math.cos(a), PC[1] + PR * math.sin(a)
            mx, my = (sx + rx) / 2 + 8 * (i - 1), (sy + ry) / 2
            o.append(f'<path d="M{sx:.1f},{sy:.1f} Q{mx:.1f},{my:.1f} {rx:.1f},{ry:.1f}" fill="none" stroke="{VIO if i != 1 else CYAN}" '
                     f'stroke-width="{2.5*pull:.1f}" opacity="{0.8*pull:.2f}" filter="url(#glowS)"/>')
        o.append(f'<circle cx="{rx:.1f}" cy="{ry:.1f}" r="{20*pull:.1f}" fill="{CYAN}" opacity="{0.3*pull:.2f}" filter="url(#blur8)"/>')
    if rocket_at is None:
        rx, ry = pts[k]
        a2 = A0 + (A1 - A0) * progress
        o.append(rocket(rx, ry, a2 + 90, 0.9))
    return "".join(o)


# ---------------------------------------------------------------- HUD（GUI 坐标，外面 translate(0, TOP)）
def coins(x=GW - 200, y=6):
    w, h = 190, 44
    r = h / 2
    return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{NAVY}" opacity="0.9" stroke="{OUT}" stroke-width="3"/>'
            + vicon("coin", x + r + 2, y + r, h * 0.82) + en(x + h * 1.05 + 4, y + h * 0.7, "12.4K", h * 0.5, GOLD)
            + f'<circle cx="{x+w-24}" cy="{y+r}" r="20" fill="{GREEN}" stroke="{OUT}" stroke-width="3"/>' + vicon("plus", x + w - 24, y + r, 26))


def notice(s, w=300, y=6, col="#FFFFFF", big=False):
    x = GW / 2 - w / 2
    h = 40 if big else 32
    fill = "#3A2A06" if big else "#0E1230"
    st = GOLD if big else OUT
    return (f'<rect x="{x:.1f}" y="{y}" width="{w}" height="{h}" rx="{h/2}" fill="{fill}" opacity="0.88" stroke="{st}" stroke-width="{3 if big else 2.5}"/>'
            + en(GW / 2, y + h / 2 + (7 if big else 5.5), s, 19 if big else 15, col, "middle", stroke=big))


def action(label, tone="boost", w=324, h=38):
    return button(GW / 2 - w / 2, GH - 12 - h, w, h, label, tone, size=18)


def meter(fill, ptr, fever=False, label="HOLD", flash=False, tone_lbl="#FFFFFF", w=340, h=40, x=None, y=None):
    """弹弓时的主按钮 = 时机线（按住的就是它；屏幕右侧空白处按住也算）：时间从左往右走，指针 = 现在；
    按住时左段亮起；右端绿区 = 掠过门窗口（GOOD 浅绿、PERFECT 翡翠，狂热时彩虹）。"""
    x = GW / 2 - w / 2 if x is None else x
    y = GH - 12 - h if y is None else y
    r = h / 2
    o = [f'<rect x="{x:.1f}" y="{y+3:.1f}" width="{w}" height="{h}" rx="{r}" fill="{OUT}"/>',
         f'<rect x="{x:.1f}" y="{y:.1f}" width="{w}" height="{h}" rx="{r}" fill="#0B0E26" stroke="{OUT}" stroke-width="3.5"/>']
    cid = f"mc{int(x)}{int(y)}{int(ptr*100)}"
    o.append(f'<clipPath id="{cid}"><rect x="{x:.1f}" y="{y:.1f}" width="{w}" height="{h}" rx="{r}"/></clipPath><g clip-path="url(#{cid})">')
    gx0, gx1 = x + w * 0.70, x + w * 0.92
    px0, px1 = x + w * 0.77, x + w * 0.85
    if fill > 0:
        o.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w*min(fill, ptr):.1f}" height="{h}" fill="url(#barG)" opacity="0.9"/>')
    o.append(f'<rect x="{gx0:.1f}" y="{y:.1f}" width="{gx1-gx0:.1f}" height="{h}" fill="#C6FF5C" opacity="0.45"/>')
    o.append(f'<rect x="{px0:.1f}" y="{y:.1f}" width="{px1-px0:.1f}" height="{h}" fill="{"url(#rainbowH)" if fever else "#22E39A"}" opacity="0.95"/>')
    o.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w}" height="{h*0.4:.1f}" fill="#FFFFFF" opacity="0.10"/></g>')
    o.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w}" height="{h}" rx="{r}" fill="none" stroke="{"#FFF4B8" if flash else OUT}" stroke-width="{4 if flash else 3.5}"'
             f'{" filter=\"url(#glowS)\"" if flash else ""}/>')
    pxx = x + w * ptr
    o.append(f'<rect x="{pxx-3.5:.1f}" y="{y-5:.1f}" width="7" height="{h+10}" rx="3.5" fill="#FFFFFF" stroke="{OUT}" stroke-width="2"/>')
    o.append(en(x + w * 0.36, y + h / 2 + 7, label, 19, tone_lbl, "middle"))
    return "".join(o)


def joystick_zone(op=1):
    zw, zh = GW * 0.4, GH * 2 / 3
    return (f'<g opacity="{op}"><circle cx="96" cy="{GH-82}" r="50" fill="#FFFFFF" opacity="0.10" stroke="#FFFFFF" stroke-opacity="0.35" stroke-width="2"/>'
            f'<circle cx="96" cy="{GH-82}" r="20" fill="#FFFFFF" opacity="0.28"/>'
            f'<circle cx="{GW-62}" cy="{GH-58}" r="36" fill="#000000" opacity="0.35" stroke="#FFFFFF" stroke-opacity="0.55" stroke-width="2.5"/>'
            f'<path d="M{GW-75},{GH-52} L{GW-62},{GH-67} L{GW-49},{GH-52}" fill="none" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round"/></g>')


def topbar():
    return (f'<rect width="{W}" height="{TOP}" fill="#000000" opacity="0.18"/>'
            + "".join(f'<rect x="{10+i*52}" y="9" width="42" height="40" rx="12" fill="#1B1B22" opacity="0.75"/>'
                      f'<rect x="{23+i*52}" y="21" width="16" height="16" rx="3" fill="none" stroke="#FFFFFF" stroke-width="3"/>' for i in range(2)))


def phone(x, y, sc, scene, hud, label, sub=None, seed=1, tint="#2A1E6E"):
    cid = f"ph{int(x)}_{int(y)}"
    return "".join([
        f'<rect x="{x-9}" y="{y-9}" width="{W*sc+18:.0f}" height="{H*sc+18:.0f}" rx="22" fill="#05040F" stroke="#3B3580" stroke-width="3"/>',
        f'<clipPath id="{cid}"><rect x="{x}" y="{y}" width="{W*sc:.0f}" height="{H*sc:.0f}" rx="14"/></clipPath>',
        f'<g clip-path="url(#{cid})"><g transform="translate({x} {y}) scale({sc})">{space(seed, tint)}{scene}{topbar()}'
        f'<g transform="translate(0 {TOP})">{hud}</g></g></g>',
        text(x, y - 20, label, 21, C["text"], 800),
        para(x, y + H * sc + 32, sub if isinstance(sub, list) else [sub or ""], 15, C["sub"], 1.45)])


def sheet_head(w, title, sub):
    return (f'<rect width="{w}" height="100%" fill="#0B0A22"/>' + text(60, 70, title, 38, "#FFFFFF", 900)
            + text(60, 108, sub, 18, C["sub"], 600))


def callout(x, y, n, col=RED):
    return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="13" fill="{col}" stroke="#FFFFFF" stroke-width="3"/>'
            + text(x, y + 5.5, str(n), 15, "#FFFFFF", 900, "middle"))


def box(x, y, w, h, title, col="#3B3580"):
    return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="18" fill="#130F36" stroke="{col}" stroke-width="2.5"/>'
            + text(x + 22, y + 38, title, 22, "#FFFFFF", 900))


# ---------------------------------------------------------------- A · 引力弹弓
def warp_scene(t, dest_r, flash=0.0, ring=0.0, cam=1.0, speed=3.0):
    """WARP：从画面中心（灭点）往外的星线；t 越大星线越长；dest = 目的地火星从灭点长大。"""
    vx, vy = W * 0.52, H * 0.46
    rng = random.Random(7)
    o = []
    for i in range(90):
        a = rng.uniform(0, math.tau)
        d0 = rng.uniform(40, 420)
        ln = d0 * 0.16 * speed * (0.4 + t)
        x0, y0 = vx + d0 * math.cos(a), vy + d0 * 0.62 * math.sin(a)
        x1, y1 = vx + (d0 + ln) * math.cos(a), vy + (d0 + ln) * 0.62 * math.sin(a)
        col = rng.choice(["#FFFFFF", "#BFEFFF", CYAN, VIO])
        o.append(f'<line x1="{x0:.1f}" y1="{y0:.1f}" x2="{x1:.1f}" y2="{y1:.1f}" stroke="{col}" stroke-width="{rng.uniform(1, 2.6):.1f}" '
                 f'stroke-linecap="round" opacity="{rng.uniform(0.45, 0.95):.2f}"/>')
    # 跃迁光线（H.warp）：几条长青紫光带
    for i in range(6):
        a = math.radians(-160 + i * 62)
        o.append(f'<line x1="{vx+60*math.cos(a):.1f}" y1="{vy+40*math.sin(a):.1f}" x2="{vx+700*math.cos(a):.1f}" y2="{vy+430*math.sin(a):.1f}" '
                 f'stroke="{VIO if i % 2 else CYAN}" stroke-width="{10*speed/3:.1f}" opacity="{0.10*speed:.2f}" filter="url(#blur8)"/>')
    o.append(planet(vx, vy, dest_r, "mars", glow=0.6))
    # 火箭（镜头拉远 → 变小），机头朝灭点
    s = 0.9 / cam
    o.append(f'<ellipse cx="{vx-110/cam:.1f}" cy="{vy+70/cam:.1f}" rx="{60/cam:.1f}" ry="{14/cam:.1f}" fill="{CYAN}" opacity="0.25" filter="url(#blur8)"/>')
    o.append(rocket(vx - 70 / cam, vy + 46 / cam, -32, s, flame=1.6))
    if ring:
        o.append(f'<ellipse cx="{vx-70/cam:.1f}" cy="{vy+46/cam:.1f}" rx="{90*ring:.1f}" ry="{55*ring:.1f}" fill="none" stroke="#FFF4B8" '
                 f'stroke-width="{8*(1.3-ring):.1f}" opacity="{1.1-ring*0.7:.2f}" filter="url(#glowS)"/>')
    if flash:
        o.append(f'<rect width="{W}" height="{H}" fill="#FFFFFF" opacity="{flash}"/>')
    # 镜头拉远提示：四角暗角加重
    o.append(f'<rect width="{W}" height="{H}" fill="none" stroke="#000000" stroke-width="{40*(cam-1)+6:.0f}" opacity="0.35" filter="url(#blur8)"/>')
    return "".join(o)


def chip(x, y, s, col=GOLD, w=None):
    w = w or len(s) * 11 + 26
    return pill(x - w / 2, y, w, 30, "#0F122C", col, 2.5, 0.92) + en(x, y + 21, s, 15, col, "middle", stroke=False)


def hand(cx, cy, pressed=True, s=1.0):
    ring = (f'<circle cx="{cx}" cy="{cy}" r="{30*s}" fill="none" stroke="#FFFFFF" stroke-width="3" opacity="0.7"/>'
            f'<circle cx="{cx}" cy="{cy}" r="{46*s}" fill="none" stroke="#FFFFFF" stroke-width="2" opacity="0.35"/>') if pressed else ""
    return (ring + f'<g transform="translate({cx} {cy}) scale({s})">'
            f'<path d="M-6,-4 L-6,-34 Q-6,-42 1,-42 Q8,-42 8,-34 L8,-14 L22,-12 Q32,-10 32,0 L30,22 Q28,34 16,34 L-2,34 Q-10,34 -14,26 L-26,6 Q-30,-2 -22,-4 Q-16,-5 -10,2 Z" '
            f'fill="#FFFFFF" stroke="{OUT}" stroke-width="3.5" stroke-linejoin="round"/></g>')


def sheet_a():
    SW_, SC = 2260, 0.93
    pw, ph = W * SC, H * SC
    xs = [70, 70 + pw + 70, 70 + 2 * (pw + 70)]
    RG = 150                                   # 行距（画面下 2 行说明）
    y1, y2 = 200, 200 + ph + RG
    o = [sheet_head(SW_, "A-T1 · 引力弹弓（替换掠过门判定）· 分镜 / 版式 v0.2",
                    "12-13 美术 · v0.2 加 WARP 按段长伸缩（逻辑模拟 interstellar_report）· 依据设计方案 v0.2 第 5.3、9、10 节 · 掠过窗口 2.0 s、门在正中 · PERFECT 转场 −35% / GOOD −10% / MISS 不变 · 画面按 Galaxy A06 横屏（705 × 338）")]
    hud0 = coins()
    pts = arc_pts(*PC, AR - 14, A0, A1)
    # ① 预告
    o.append(phone(xs[0], y1, SC, sling(progress=0.0, held=False, gate_op=0.9),
                   hud0 + notice("MOON AHEAD · HOLD TO SWING", 300) + meter(0, 0.05) + joystick_zone(0.9),
                   "① 预告（掠过前约 2 s）",
                   ["绕星虚线弧出现，末端 = 掠过门 + 绿区（门照用 OrbitGate skim）。",
                    "底部主按钮变成时机线（HOLD），指针开始从左往右走。"], seed=2))
    # ② 按住
    o.append(phone(xs[1], y1, SC, sling(progress=0.48, held=True, pull=0.9),
                   hud0 + notice("KEEP HOLDING...", 220) + meter(0.48, 0.48) + joystick_zone(0.9),
                   "② 按住：贴星蓄力",
                   ["走过的弧线变实线亮起；火箭向星球内收（半径 −14%）；",
                    "引力光 3 根 + 星球光晕变亮；时机线左段跟着蓄满。"], seed=2))
    # ③ PERFECT
    rx, ry = pts[int(0.82 * 40)]
    burst = (f'<circle cx="{rx:.1f}" cy="{ry:.1f}" r="40" fill="none" stroke="#FFF4B8" stroke-width="6" opacity="0.9" filter="url(#glowS)"/>'
             + "".join(f'<line x1="{rx+16*math.cos(a):.1f}" y1="{ry+16*math.sin(a):.1f}" x2="{rx+54*math.cos(a):.1f}" y2="{ry+54*math.sin(a):.1f}" '
                       f'stroke="#FFE88C" stroke-width="4" stroke-linecap="round"/>' for a in [i * math.tau / 10 for i in range(10)]))
    o.append(phone(xs[2], y1, SC, sling(progress=0.82, held=True, pull=1.0, gate_state="perfect") + burst,
                   hud0 + en(190, 120, "PERFECT!", 44, "#FFE88C", "middle") + chip(190, 134, "WARP  −35%") + meter(0.81, 0.81, label="PERFECT!", flash=True, tone_lbl="#FFE88C") + joystick_zone(0.9),
                   "③ 在绿区松手 → PERFECT",
                   ["门变金、火箭处金色爆点 + 冲击环 + 镜头一顿；",
                    "判定照用掠过门的档位 / 连击 / 狂热 / 金币，只是点一下换成按住再松手。"], seed=2))
    # ④⑤⑥ WARP
    o.append(phone(xs[0], y2, SC, warp_scene(0.1, 6, flash=0.4, ring=0.5, cam=1.15, speed=1.5), hud0 + notice("WARP!", 160, col="#FFE88C", big=True),
                   "④ WARP 0–0.2 s：甩出 + 后拉",
                   ["白闪 0.15 s（≤ 40% 不透明，手机不刺眼）、冲击环（ShowFX.ring）；",
                    "FOV 70 → 92、镜头后拉（FlightCamera boostKick 加强）；速度 1× → 3×。"], seed=3, tint="#1A1660"))
    o.append(phone(xs[1], y2, SC, warp_scene(0.9, 16, cam=1.35, speed=3.0), hud0 + notice("WARP  ·  TO MARS", 220, col="#9FF3FF") + chip(GW / 2, 46, "−35%", CYAN, 80),
                   "⑤ WARP 0.2–0.9 s：3 倍速冲刺",
                   ["星线拉长（H.stars ×3）、跃迁光带（H.warp）加亮、尾焰拉长；",
                    "火星从灭点快速长大。整个 1.2 s 跑完约 70% 路程。"], seed=3, tint="#1A1660"))
    o.append(phone(xs[2], y2, SC, warp_scene(0.25, 52, cam=1.05, speed=1.1), hud0 + notice("TO MARS!", 180),
                   "⑥ WARP 0.9–1.2 s：减速到达",
                   ["星线收回成点、FOV 回 70、镜头回到追尾位；",
                    "剩下约 30% 按正常速度（约 1.1 s），接火星绕圈。"], seed=3, tint="#1A1660"))
    # ---- 第 3 行
    y3 = y2 + ph + RG
    o.append(box(70, y3, pw, ph + 60, "松手时机线（三档反馈）"))
    o.append(f'<g transform="translate({70+(pw-595)/2:.1f} {y3+70}) scale(1.75)">{meter(0.5, 0.5, x=0, y=0)}</g>')
    o.append(text(70 + 40, y3 + 172, "← 时间从左往右走（白色指针 = 现在）　　绿区 = 掠过门窗口 →", 15, C["sub"], 600))
    for i, (lab, col, sub) in enumerate((("PERFECT!", "#FFE88C", "门变金 · 爆点 + 冲击环 · WARP −35%"),
                                         ("GOOD", "#9CFFE6", "青色环 · 小加速 · 转场 −10%"),
                                         ("MISS", "#8C92AA", "弧线变灰淡出 · 照常飞过 · 不扣钱"))):
        yy = y3 + 192 + i * 70
        o.append(f'<rect x="{70+28}" y="{yy}" width="{pw-56:.0f}" height="58" rx="14" fill="#1B1F48" stroke="#323A78" stroke-width="1.5"/>')
        o.append(en(70 + 50, yy + 40, lab, 26 if i == 0 else 23, col))
        o.append(cn(70 + 240, yy + 36, sub, 17, "#E6E3FF"))
    o.append(para(70 + 30, y3 + 410, ["狂热中：弧线和绿区换彩虹（同狂热门）。", "没按住、只在门处点一下怎么算：待逻辑定（建议按 GOOD 封顶）。"], 14))
    s7 = sling(progress=0.2, held=True, pull=0.5) + hand(600, 150, True, 0.8) + en(600, 214, "HOLD", 24, "#FFFFFF", "middle")
    gxp, gyp = pts[-1]
    s7 += (f'<path d="M{gxp-26:.1f},{gyp-4:.1f} q-40,-4 -60,-30" fill="none" stroke="#C6FF5C" stroke-width="3" stroke-dasharray="5 5"/>'
           + en(gxp - 96, gyp - 40, "LET GO HERE", 15, "#C6FF5C", "middle"))
    o.append(phone(xs[1], y3 + 40, SC, s7, hud0 + notice("NEW! GRAVITY SLINGSHOT", 300, col="#FFE88C", big=True) + meter(0.2, 0.2) + joystick_zone(0.9),
                   "⑦ 首次教学（第一次飞火星的月球掠过）",
                   ["上一段转场就出金色横幅；右侧手势「HOLD」脉动，门旁「LET GO HERE」。",
                    "只出一次；不慢放（服务器时刻不能停）。建议首次绿区放宽，由逻辑定。"], seed=4))
    zone = (f'<rect x="{GW*0.4:.0f}" y="48" width="{GW*0.6-8:.0f}" height="{GH-48-60:.0f}" rx="12" fill="#22E39A" opacity="0.13" stroke="#22E39A" stroke-width="2.5" stroke-dasharray="8 6"/>'
            f'<rect x="0" y="{GH/3:.0f}" width="{GW*0.4:.0f}" height="{GH*2/3:.0f}" fill="#FF4D6A" opacity="0.12" stroke="#FF4D6A" stroke-width="2" stroke-dasharray="6 5"/>'
            + en(GW * 0.4 + 12, 68, "HOLD ANYWHERE HERE", 14, "#7DFFC8", stroke=False)
            + en(10, GH / 3 + 20, "JOYSTICK", 13, "#FF9AAE", stroke=False))
    o.append(phone(xs[2], y3 + 40, SC, sling(progress=0.3, held=True, pull=0.6), hud0 + zone + meter(0.3, 0.3) + joystick_zone(1),
                   "⑧ 手机横屏：在哪按",
                   ["绿：右侧空白处按住都算（和现在飞行中点空白处一样）；红：摇杆区的触摸被摇杆吃掉。",
                    "底部时机线 340 × 40 本身也能按（≥ 38 可点底线）；PC 用鼠标或 Space。"], seed=4))
    # ---- 时间轴
    y4 = y3 + 40 + ph + RG
    o.append(box(70, y4, SW_ - 140, 280, "时间轴（月球 → 火星，1 倍速）"))
    x0, sc_t = 290, 225
    rows = [("PERFECT", [("弧线出现 · 可按住 2.0 s", 2.0, "#3A3F7A"), ("掠过前半 1.0 s", 1.0, "#2F6BFF"), ("WARP 1.2 s", 1.2, "#F0A024"), ("正常 1.1 s", 1.1, "#2E3247")], "转场合计约 2.3 s"),
            ("MISS", [("弧线出现 · 可按住 2.0 s", 2.0, "#3A3F7A"), ("掠过前半 1.0 s", 1.0, "#2F6BFF"), ("掠过后半 1.0 s", 1.0, "#2F6BFF"), ("转场 3.6 s（和现在一样）", 3.6, "#2E3247")], "")]
    for r_, (lab, segs, end) in enumerate(rows):
        yy = y4 + 74 + r_ * 70
        o.append(en(100, yy + 32, lab, 22, "#FFE88C" if r_ == 0 else "#8C92AA", stroke=False))
        xx = x0
        for s_, d, col in segs:
            w = d * sc_t
            o.append(f'<rect x="{xx:.0f}" y="{yy}" width="{w-4:.0f}" height="46" rx="10" fill="{col}" stroke="#5B5FA8" stroke-width="1.5"/>'
                     + text(xx + 12, yy + 30, s_, 16, "#FFFFFF", 800))
            xx += w
        if end:
            o.append(text(xx + 14, yy + 30, end, 17, "#FFE88C", 800))
    gx = x0 + 3.0 * sc_t
    o.append(f'<line x1="{gx}" y1="{y4+62}" x2="{gx}" y2="{y4+200}" stroke="#C6FF5C" stroke-width="3" stroke-dasharray="6 5"/>'
             + text(gx + 8, y4 + 222, "门 = 松手点（掠过窗口正中）", 15, "#C6FF5C", 700))
    o.append(text(x0, y4 + 258, "WARP 速度：0–0.15 s 升到 3×，保持到 0.45 s，再缓降回 1×（平均约 2×）；精确曲线按逻辑的新时刻反推。", 15, C["sub"], 600))
    # ---- WARP 按段长伸缩（12-13 逻辑模拟：2 倍速时 PERFECT 后「月 → 火」只剩 0.66 s）
    y5 = y4 + 310
    o.append(box(70, y5, SW_ - 140, 420, "WARP 按段长伸缩（不跨进下一道门）"))
    o.append(text(110, y5 + 70, "规则：WARP 时长 = 缩短后段长 × 0.65，限制在 0.45–1.2 s；甩出 0.15 s 固定，冲刺和减速按比例缩。全屏效果（白闪、星线、跃迁光带、FOV）一定在本段结束前收完，"
                  "下一道门的弧线照常出现。", 16, "#E6E3FF", 700))
    o.append(text(110, y5 + 96, "只有火箭自身的尾焰拉长 / 残影可以带进下一段 ≤ 0.4 s（不挡弧线和门）。逻辑的 GREAT = 图里的 GOOD；OK 和 MISS 都不缩、不放 WARP，OK 只出小字。", 16, C["sub"], 600))
    sc5 = 330
    cases = [("1× 月→火", 2.34, [("甩", 0.15, "#FFF4B8"), ("冲刺 3× 0.45", 0.45, "#F0A024"), ("减速 0.6", 0.6, "#B8741A"), ("正常 1.14", 1.14, "#2E3247")], "段长 2.34 s → WARP 1.2 s（封顶）"),
             ("2× 月→火", 0.66, [("甩出", 0.15, "#FFF4B8"), ("冲刺", 0.15, "#F0A024"), ("减速", 0.15, "#B8741A"), ("正常", 0.21, "#2E3247")], "段长 0.66 s → WARP 0.45 s（保底），余 0.21 s"),
             ("2× 跳段（远航）", 0.66, [("甩出", 0.15, "#FFF4B8"), ("冲", 0.15, "#F0A024"), ("减", 0.15, "#B8741A"), ("", 0.21, "#2E3247")], "月→火跳段 1.01 s −35% = 0.66 s，同上"),
             ("有小行星的段", 0, [("迷你", 0.3, "#FFF4B8")], "不缩短；只放甩出闪光 + 冲击环 + 尾焰拉长，不出星线和跃迁光带，不挡小行星")]
    for i, (lab, seg, parts, note) in enumerate(cases):
        yy = y5 + 130 + i * 68
        o.append(en(110, yy + 31, lab, 19, "#FFE88C" if i < 3 else "#9CFFE6", stroke=False))
        xx = 400
        for s_, d, col in parts:
            w = max(d * sc5, 6)
            o.append(f'<rect x="{xx:.0f}" y="{yy}" width="{w-3:.0f}" height="44" rx="8" fill="{col}" stroke="#5B5FA8" stroke-width="1.5"/>'
                     + (text(xx + 8, yy + 28, s_, 14, "#16162A" if col == "#FFF4B8" else "#FFFFFF", 800) if s_ else ""))
            xx += w
        o.append(f'<line x1="{xx+2:.0f}" y1="{yy-6}" x2="{xx+2:.0f}" y2="{yy+50}" stroke="#C6FF5C" stroke-width="3" stroke-dasharray="5 4"/>' if i < 3 else "")
        o.append(text(max(xx + 20, 1300), yy + 29, note, 16, "#E6E3FF", 700))
    o.append(text(400, y5 + 408, "绿色虚线 = 下一段（掠过窗口）开始：全屏效果到这里一定收完。B 上线后远航线只有「月→火」能缩，弹弓主要靠手感和演出，迷你 WARP 保证每道门都有爽感。", 15, "#C6FF5C", 700))
    total_h = int(y5 + 460)
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{SW_}" height="{total_h}" viewBox="0 0 {SW_} {total_h}"><defs>{defs_ui()}</defs>{"".join(o)}</svg>', SW_, total_h


# ---------------------------------------------------------------- C · 漂流补给舱
def pod(cx, cy, s=1.0, cracks=0, open_=False, chute=True, lamp=True, shake=0, op=1, tilt=-8):
    """补给舱：星鲲深蓝鳞甲舱身（金色菱格）+ 白腹带 + 舱门星系窗 + 蓝眼闪灯 + 极光纱降落伞。正面朝镜头，s = 1 时舱身约 70 px 高。"""
    o = [f'<g transform="translate({cx+shake:.1f} {cy:.1f}) rotate({tilt}) scale({s})" opacity="{op}">']
    if chute:
        o.append('<path d="M-62,-96 Q0,-150 62,-96 Q40,-104 20,-96 Q0,-106 -20,-96 Q-40,-104 -62,-96 Z" fill="url(#aurora)" stroke="#FFFFFF" stroke-width="2" opacity="0.92"/>'
                 '<path d="M-62,-96 L-22,-36 M-20,-96 L-10,-36 M20,-96 L10,-36 M62,-96 L22,-36" stroke="#DDE6FF" stroke-width="1.4" opacity="0.8"/>')
    o.append(f'<circle cx="0" cy="0" r="62" fill="{VIO}" opacity="0.22" filter="url(#blur8)"/>')
    if open_:
        o.append('<path d="M-30,-34 Q0,-70 30,-34 Z" fill="#FFF4C8" opacity="0.9" filter="url(#glow)"/>'
                 f'<g transform="translate(-18 -38) rotate(-38)"><rect x="-22" y="-8" width="44" height="14" rx="6" fill="{KM}" stroke="{OUT}" stroke-width="2.5"/></g>')
    o.append(f'<rect x="-32" y="-36" width="64" height="72" rx="24" fill="url(#kunShell)" stroke="{OUT}" stroke-width="3"/>')
    # 金色鳞甲菱格
    o.append('<clipPath id="podc"><rect x="-32" y="-36" width="64" height="72" rx="24"/></clipPath><g clip-path="url(#podc)" opacity="0.6">'
             + "".join(f'<path d="M{k*12-40},-40 l80,80 M{k*12+40},-40 l-80,80" stroke="{KGOLD}" stroke-width="1.1"/>' for k in range(-3, 8)) + '</g>')
    o.append(f'<rect x="-32" y="6" width="64" height="16" fill="{BELLY}" opacity="0.92"/>'
             f'<rect x="-32" y="6" width="64" height="16" fill="none" stroke="{KGOLD}" stroke-width="1.5"/>')
    if not open_:
        o.append(f'<rect x="-31" y="-38" width="62" height="12" rx="6" fill="{KM}" stroke="{OUT}" stroke-width="2.5"/>')
    # 舱门星系窗
    o.append(f'<circle cx="0" cy="-10" r="13" fill="#1B0F4A" stroke="{KGOLD}" stroke-width="3"/>'
             f'<path d="M-8,-10 a8,5 20 1 1 16,0 a5,3 20 1 1 -10,0" fill="none" stroke="{PINK}" stroke-width="2"/><circle cx="0" cy="-10" r="2.5" fill="#FFFFFF"/>')
    # 蓝眼闪灯
    if lamp:
        o.append(f'<circle cx="0" cy="-40" r="9" fill="{EYE}" opacity="0.5" filter="url(#glowS)"/><circle cx="0" cy="-40" r="4.5" fill="#FFFFFF"/>')
    # 裂纹
    cr = ["M-24,-20 l10,8 l-4,10 l9,6", "M22,-22 l-8,10 l6,8 l-10,10", "M-6,28 l4,-10 l-6,-8 l8,-10"]
    for i in range(cracks):
        o.append(f'<path d="{cr[i]}" fill="none" stroke="#FFF4C8" stroke-width="3" filter="url(#glowS)"/>')
    o.append('</g>')
    return "".join(o)


def taps(cx, y, n):
    return "".join(f'<circle cx="{cx-28+i*28}" cy="{y}" r="9" fill="{"#FFE88C" if i < n else "#2A3060"}" stroke="{OUT}" stroke-width="2.5"/>' for i in range(3))


def timer_ring(cx, cy, r, frac):
    a = math.tau * frac
    x1, y1 = cx + r * math.sin(a), cy - r * math.cos(a)
    big = 1 if frac > 0.5 else 0
    return (f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="#2A3060" stroke-width="5" opacity="0.8"/>'
            f'<path d="M{cx},{cy-r} A{r},{r} 0 {big} 1 {x1:.1f},{y1:.1f}" fill="none" stroke="{CYAN}" stroke-width="5" stroke-linecap="round" filter="url(#glowS)"/>')


def transfer_scene(seed=5):
    """转场画面（追尾）：中下方火箭背影 + 尾焰，远处目的地。"""
    return (planet(W * 0.30, H * 0.34, 16, "mars", 0.4)
            + f'<ellipse cx="{W*0.46:.0f}" cy="{H*0.70:.0f}" rx="22" ry="40" fill="#FFB33D" opacity="0.5" filter="url(#blur8)"/>'
            + rocket(W * 0.46, H * 0.64, -80, 1.25, flame=1.3))


def reward_card(x, y, kind, sc=1.0):
    """奖励卡（版式）：260 × 96，金边小窗（同熔合结果小窗的光晕 + 卡片），左边 PickupKit 图标，右边名称 + 数值；2.0 s 自动收进计数器，不挡操作。"""
    w, h = 260, 96
    data = {"coins": ("coin", "COINS", "+3,720", GOLD, "#FFD36A"),
            "potion": ("potion", "LUCK POTION", "×1.25 · 3:00", "#7DFFA0", "#49E27F"),
            "roll": ("dice", "FREE ROLL", "×1", CYAN, "#5CE1FF"),
            "set": ("gift", "SET CHANCE", "NEXT ROLL ×2", "#FFB3EC", "#D9A6FF")}[kind]
    ic, name, val, vcol, glow = data
    return (f'<g transform="translate({x} {y}) scale({sc})">'
            f'<circle cx="52" cy="48" r="60" fill="{glow}" opacity="0.35" filter="url(#blur8)"/>'
            f'<rect x="0" y="0" width="{w}" height="{h}" rx="20" fill="#0F122C" opacity="0.95" stroke="{OUT}" stroke-width="4"/>'
            f'<rect x="3" y="3" width="{w-6}" height="{h-6}" rx="17" fill="none" stroke="{glow}" stroke-width="2.5"/>'
            f'<rect x="12" y="12" width="72" height="72" rx="14" fill="#1B1F48" stroke="#323A78" stroke-width="1.5"/>'
            + vicon(ic, 48, 48, 60)
            + en(98, 40, "SUPPLY POD", 12, "#9FF3FF", stroke=False) + en(98, 62, name, 18, "#FFFFFF")
            + en(98, 84, val, 17, vcol, stroke=True) + '</g>')


def sheet_c():
    SW_, SC = 2260, 0.93
    pw, ph = W * SC, H * SC
    xs = [70, 70 + pw + 70, 70 + 2 * (pw + 70)]
    o = [sheet_head(SW_, "C-T1 · 漂流补给舱 · 分镜 / 版式 v0.1",
                    "12-13 美术 · 依据设计方案 v0.2 第 5.5 节 · 约每 6 趟一次（新手第 2–3 趟保底）· 点 3 下打开（2.5 s 内）· 个人的，邻居看得见、抢不了")]
    # ---- 第 1 行：舱体设计（复用星鲲）+ 奖励卡版式
    y1 = 170
    o.append(box(70, y1, 1000, 560, "舱体：复用星鲲的视觉语言"))
    o.append(f'<g transform="translate(330 {y1+330}) scale(2.3)">{pod(0, 0, 1.0, tilt=0)}</g>')
    notes = [("① 舱身", "星鲲鳞甲：深蓝渐变 + 金色菱格（和 KunPeng 同色）"),
             ("② 白腹带", "星鲲白腹喉褶的白（#EEF2FF）+ 金边"),
             ("③ 舱门窗", "体侧旋涡星系（粉白旋臂）缩小成舱门圆窗"),
             ("④ 闪灯", "星鲲蓝色发光眼（#7FE8FF）→ 顶部信标，1 Hz 闪"),
             ("⑤ 降落伞", "极光纱尾喷口的配色（粉 → 紫 → 青）"),
             ("⑥ 舱周", "LimitedAura 的闪烁星光 + 星芒（发射器参数照抄，数量减半）"),
             ("⑦ 奖励图标", "PickupKit 金币光球 / 幸运药水 / 鲲鳞；药水计时和星鲲共用 PotionFX")]
    for i, (a, b) in enumerate(notes):
        yy = y1 + 92 + i * 62
        o.append(text(600, yy, a, 19, "#FFE88C", 900) + text(600, yy + 26, b, 15, C["sub"], 600))
    for (px, py, n) in ((330 + 60, y1 + 330 - 30, 1), (330 + 75, y1 + 330 + 34, 2), (330 - 10, y1 + 330 - 26, 3), (330 + 20, y1 + 330 - 98, 4), (330 + 110, y1 + 330 - 250, 5), (330 - 150, y1 + 330 - 60, 6)):
        o.append(callout(px, py, n, "#FF8AD8"))
    o.append(para(100, y1 + 530, ["新做：舱体（零件拼，约 30 件，不上传网格）、降落伞、裂纹 3 段、开舱爆光；没有新贴图。"], 15, "#C9CFF2"))
    # 奖励卡版式
    bx = 1110
    o.append(box(bx, y1, SW_ - bx - 70, 560, "奖励卡（新 UI，版式待确认）"))
    for i, k in enumerate(("coins", "potion", "roll", "set")):
        o.append(reward_card(bx + 40 + (i % 2) * 520, y1 + 80 + (i // 2) * 140, k, 1.7 if False else 1.0))
    o.append(para(bx + 40, y1 + 370, [
        "· 260 × 96（手机 GUI 点，PC 放大到 1.25 倍）：左 PickupKit 图标（ViewportFrame 72），右 SUPPLY POD / 名称 / 数值。",
        "· 外观 = 熔合结果小窗的同一套「拿到东西」：深底、黑粗边、内侧彩边、背后柔光（金币金、药水绿、Roll 青、套装粉紫）。",
        "· 位置：金币栏下方、右侧（不进中间，不挡飞行判定和主按钮）；不可点，输入穿透。",
        "· 出现 0.25 s 弹入 → 停 1.5 s → 0.3 s 缩小飞向对应位置：金币飞进金币栏，药水飞进 Buff 栏，其余淡出。",
        "· 奖励池：金币 60% / 幸运药水 25%（3 分钟 ×1.25，和星鲲共用计时）/ 免费 Roll 10% / 套装件机会 5%。"], 15, "#C9CFF2", 1.65))
    # ---- 第 2、3 行：分镜
    y2 = y1 + 560 + 90
    y3 = y2 + ph + 110
    hud0 = coins()
    base = transfer_scene()
    PX, PY = 420, 196   # 舱在画面右上（远离摇杆、不挡火箭）
    o.append(phone(xs[0], y2, SC, base + pod(PX + 130, PY + 4, 0.75, op=0.85, tilt=-14)
                   + f'<path d="M{PX+250},{PY-40} q-40,20 -70,36" stroke="#FFFFFF" stroke-width="2" stroke-dasharray="4 6" opacity="0.6" fill="none"/>'
                   + en(PX + 186, PY - 30, "!", 34, "#FFE88C", "middle"),
                   hud0 + notice("SUPPLY POD!  TAP IT 3 TIMES", 300), "① 漂入（0.8 s）", "从右上方画外漂进来，伞摆动、闪灯闪；头顶「!」跳一下 + 提示条。音效复用 SoundBank claim 前奏。", seed=5, tint="#22185E"))
    o.append(phone(xs[1], y2, SC, base + timer_ring(PX, PY, 62, 0.85) + pod(PX, PY, 1.0, cracks=1, shake=4) + taps(PX, PY + 86, 1) + hand(PX + 40, PY + 40, True, 0.6),
                   hud0 + notice("TAP!  1 / 3", 160), "② 第 1 下：抖 + 一道裂", "舱身横抖 0.12 s、一道金色裂纹；圆环倒计时 2.5 s 开始走；下方 3 个点亮 1 个。", seed=5, tint="#22185E"))
    o.append(phone(xs[2], y2, SC, base + timer_ring(PX, PY, 62, 0.5) + pod(PX, PY, 1.08, cracks=2, shake=-5)
                   + f'<circle cx="{PX}" cy="{PY}" r="40" fill="#FFF4C8" opacity="0.25" filter="url(#blur8)"/>' + taps(PX, PY + 86, 2),
                   hud0 + notice("TAP!  2 / 3", 160), "③ 第 2 下：两道裂 + 漏光", "舱身放大 8%、裂缝透出暖光，闪灯变快；点击判定球 = 外形 1.5 倍（屏幕上 ≥ 70 px）。", seed=5, tint="#22185E"))
    burst = (f'<circle cx="{PX}" cy="{PY}" r="70" fill="#FFF4C8" opacity="0.55" filter="url(#glow)"/>'
             + "".join(f'<line x1="{PX+30*math.cos(a):.1f}" y1="{PY+30*math.sin(a):.1f}" x2="{PX+95*math.cos(a):.1f}" y2="{PY+95*math.sin(a):.1f}" stroke="#FFE88C" stroke-width="4" stroke-linecap="round"/>'
                       for a in [i * math.tau / 12 for i in range(12)])
             + vicon("coin", PX - 20, PY - 70, 44))
    o.append(phone(xs[0], y3, SC, base + pod(PX, PY + 20, 1.1, open_=True, chute=False) + burst + taps(PX, PY + 106, 3),
                   hud0 + notice("OPENED!", 140, col="#FFE88C"), "④ 第 3 下：弹开", "舱盖弹飞、爆光 + 12 道光芒 + 星芒；奖励图标从舱里升起 0.4 s（PickupKit 光球 / 药水）。", seed=5, tint="#22185E"))
    o.append(phone(xs[1], y3, SC, base + pod(PX + 60, PY + 40, 0.8, open_=True, chute=False, lamp=False, op=0.6),
                   hud0 + reward_card(GW - 268, 58, "coins", 1.0)
                   + f'<path d="M{GW-150},{60} q30,-20 40,-26" stroke="{GOLD}" stroke-width="3" stroke-dasharray="4 5" fill="none"/>',
                   "⑤ 奖励卡（2.0 s，不挡操作）", "卡片在金币栏下方弹出，1.5 s 后缩小飞进金币栏（金币栏跳数字）；空舱壳往后漂走、淡出。", seed=5, tint="#22185E"))
    o.append(phone(xs[2], y3, SC, base + pod(PX + 170, PY - 6, 0.65, cracks=1, lamp=False, op=0.55, tilt=18)
                   + f'<path d="M{PX+40},{PY+10} q60,-10 100,-20" stroke="#FFFFFF" stroke-width="2" stroke-dasharray="4 6" opacity="0.4" fill="none"/>',
                   hud0 + notice("IT DRIFTED AWAY", 200, col="#C9CFF2"), "⑥ 没点开：飘走", "2.5 s 到时没点满：裂纹合上、闪灯熄、伞收拢，1.2 s 往右后方漂出画面；不扣钱、不提示失败音。", seed=5, tint="#22185E"))
    # ---- 第 4 行：时间轴 + 邻居
    y4 = y3 + ph + 110
    o.append(box(70, y4, SW_ - 140, 250, "时间轴与邻居视角"))
    segs = [("漂入 0.8 s", 0.8, "#3A3F7A"), ("可点 2.5 s（第 1 下后计时）", 2.5, "#2F6BFF"), ("开舱 0.5 s", 0.5, "#F0A024"), ("奖励卡 2.0 s", 2.0, "#7C3AFF")]
    xx = 300
    o.append(en(110, y4 + 112, "OPENED", 20, "#FFE88C", stroke=False))
    for s, d, col in segs:
        w = d * 230
        o.append(f'<rect x="{xx:.0f}" y="{y4+80}" width="{w-4:.0f}" height="46" rx="10" fill="{col}" stroke="#5B5FA8" stroke-width="1.5"/>' + text(xx + 12, y4 + 110, s, 16, "#FFFFFF", 800))
        xx += w
    o.append(en(110, y4 + 188, "MISSED", 20, "#8C92AA", stroke=False))
    xx = 300
    for s, d, col in (("漂入 0.8 s", 0.8, "#3A3F7A"), ("可点 2.5 s", 2.5, "#2F6BFF"), ("飘走 1.2 s", 1.2, "#2E3247")):
        w = d * 230
        o.append(f'<rect x="{xx:.0f}" y="{y4+156}" width="{w-4:.0f}" height="46" rx="10" fill="{col}" stroke="#5B5FA8" stroke-width="1.5"/>' + text(xx + 12, y4 + 186, s, 16, "#FFFFFF", 800))
        xx += w
    o.append(para(1700, y4 + 90, ["邻居视角：只播舱漂过（无粒子、无提示），", "点不了；开舱时远处一点金光。", "出现时机：不和弹弓 / 门的判定窗口重叠", "（逻辑排在转场中段或返航前段）。"], 15, "#C9CFF2"))
    total_h = int(y4 + 290)
    defs = (defs_ui() + '<linearGradient id="aurora" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#FF8AD8"/><stop offset="0.5" stop-color="#9F8CFF"/>'
            '<stop offset="1" stop-color="#7FFFE8"/></linearGradient>'
            f'<linearGradient id="kunShell" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{KL}"/><stop offset="0.45" stop-color="{KM}"/><stop offset="1" stop-color="{KD}"/></linearGradient>')
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{SW_}" height="{total_h}" viewBox="0 0 {SW_} {total_h}"><defs>{defs}</defs>{"".join(o)}</svg>', SW_, total_h


if __name__ == "__main__":
    which = sys.argv[1] if len(sys.argv) > 1 else "ac"
    if "a" in which:
        s, w, h = sheet_a()
        print(render(s, w, h, str(OUT_DIR / "A-T1_引力弹弓_分镜.png")))
    if "c" in which:
        s, w, h = sheet_c()
        print(render(s, w, h, str(OUT_DIR / "C-T1_漂流补给舱_分镜.png")))
