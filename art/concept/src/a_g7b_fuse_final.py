"""A-G7b 熔合炉成品方案（12-12，交总控审）。白模（12-12 代验收通过，组装舱北侧）→ 成品：
玻璃舱加实、舱内光柱、光点沿导管飞、金件转动上下浮、导管改弧形、投料座冒小件；附合成演出 1.2 s 关键帧和接口约定。
画面是站在家园中心朝熔合炉看的正立面，比例同 A-G7（52 px / 格，1 倍尺寸；Studio 里整体 ScaleTo 1.6）。"""
import math, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from common import text, pill, render, C  # noqa: E402
import a_c4_shops as S  # noqa: E402
from a_c4_shops import F, star4, prompt, hint, character  # noqa: E402
from a_g7_fuse_station import gold_nose, mini_part, PINK, PINK_D, GOLD  # noqa: E402

W, H = 2400, 1400
PADS = [(-2.55, 1.42), (-1.55, 1.38), (1.55, 1.38), (2.55, 1.42)]


def qpt(a, c, b, t):
    return ((1 - t) ** 2 * a[0] + 2 * (1 - t) * t * c[0] + t * t * b[0],
            (1 - t) ** 2 * a[1] + 2 * (1 - t) * t * c[1] + t * t * b[1])


def conduit(x, y):
    """投料座顶 → 舱底的弧形导管（格坐标）：起点、控制点、终点。"""
    a = (x, y + 1.05)
    b = (math.copysign(1.15, x), 2.2)
    return a, ((a[0] + b[0]) / 2, a[1] + 0.9), b


def badge(f, x, y, n, tx, ty):
    """编号圆标 + 引线（格坐标：先指向点 (x, y)，标放在 (tx, ty)）。"""
    a, b = f.P(x, y), f.P(tx, ty)
    return (f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="#FFFFFF" stroke-width="2" opacity="0.7"/>'
            f'<circle cx="{a[0]:.1f}" cy="{a[1]:.1f}" r="4" fill="#FFFFFF"/>'
            f'<circle cx="{b[0]:.1f}" cy="{b[1]:.1f}" r="17" fill="{PINK}" stroke="#FFFFFF" stroke-width="2.5"/>'
            + text(b[0], b[1] + 7, str(n), 19, "#FFFFFF", 900, "middle"))


def station(f, mode="idle"):
    """mode：white 白模现状 / idle 成品闲置 / feed 投料 / fly 飞入 / form 成形 / done 出件。"""
    s = f.s
    white = mode == "white"
    o = [f.r(-3.6, 0, 3.6, 0.45, C["graphite"], f'rx="{0.15*s:.1f}"')]
    o.append(f.poly([(-3.25, 0.45), (3.25, 0.45), (3.0, 1.3), (-3.0, 1.3)], "url(#wallW)", 'stroke="#C9CFDC" stroke-width="1.5"'))
    o.append(f.poly([(-3.16, 0.78), (3.16, 0.78), (3.11, 0.98), (-3.11, 0.98)], PINK))
    o.append(f.ell(0, 1.3, 3.0, 0.34, "#E9E6F6", 'stroke="#C9CFDC" stroke-width="1.5"'))
    # 导管：白模是直管，成品改弧形（石墨外管 + 粉色 Neon 芯）
    for x, y in PADS:
        a, c, b = conduit(x, y)
        pa, pc, pb = f.P(*a), f.P(*c), f.P(*b)
        if white:
            d = f"M{pa[0]:.1f},{pa[1]:.1f} L{pb[0]:.1f},{pb[1]:.1f}"
        else:
            d = f"M{pa[0]:.1f},{pa[1]:.1f} Q{pc[0]:.1f},{pc[1]:.1f} {pb[0]:.1f},{pb[1]:.1f}"
        o.append(f'<path d="{d}" fill="none" stroke="{C["graphite"]}" stroke-width="{0.22*s:.1f}" stroke-linecap="round"/>')
        o.append(f'<path d="{d}" fill="none" stroke="{PINK}" stroke-width="{0.08*s:.1f}" stroke-linecap="round"'
                 + ('' if white else ' filter="url(#glowS)"') + '/>')
    # 舱座
    o.append(f.r(-1.3, 1.3, 1.3, 1.95, C["graphite"], f'rx="{0.12*s:.1f}"'))
    o.append(f.ell(0, 1.95, 1.3, 0.2, "#2A2F4A"))
    # 玻璃舱：白模透明 0.6（远看几乎没有）；成品透明 0.35 + 淡紫白 + 高光条 + 磨砂环
    if white:
        o.append(f.r(-1.0, 1.95, 1.0, 5.6, "#BFEFFF", 'opacity="0.10"'))
    else:
        o.append(f.r(-1.0, 1.95, 1.0, 5.6, "#E4E0FF", 'opacity="0.42"'))
        bright = {"idle": 0.38, "feed": 0.38, "fly": 0.55, "form": 0.95, "done": 0.5}[mode]
        o.append(f.r(-0.7, 1.95, 0.7, 5.6, "url(#colPink)", f'opacity="{bright:.2f}"'))
        if mode == "form":
            o.append(f.ell(0, 3.8, 1.6, 2.2, "#FFFFFF", 'opacity="0.55" filter="url(#glow)"'))
        o.append(f.r(-0.82, 2.15, -0.64, 5.4, "#FFFFFF", 'opacity="0.75"'))
        o.append(f.r(0.5, 2.6, 0.6, 5.0, "#FFFFFF", 'opacity="0.45"'))
        for y in (2.05, 5.45):
            o.append(f.r(-1.0, y - 0.12, 1.0, y + 0.12, "#F4F2FF", 'opacity="0.7"'))
    # 金件（当前能合出的那件）
    nose_y = {"white": 3.0, "idle": 3.15, "feed": 3.15, "fly": 3.15, "form": 2.4, "done": 3.0}[mode]
    if mode != "form":
        o.append(gold_nose(f, 0, nose_y, 1.55, not white))
    # 两道粉环（成形时收紧）
    rings = ((2.75, 1.25), (4.6, 1.2)) if mode != "form" else ((3.2, 0.8), (4.2, 0.78))
    for y, rx in rings:
        o.append(f.ell(0, y, rx, 0.22, "none", f'stroke="{PINK}" stroke-width="{0.07*s:.1f}"' + ('' if white else ' filter="url(#glowS)"')))
    a, b = f.P(-1.0, 5.6), f.P(1.0, 1.95)
    o.append(f'<rect x="{a[0]:.1f}" y="{a[1]:.1f}" width="{b[0]-a[0]:.1f}" height="{b[1]-a[1]:.1f}" fill="none" stroke="#FFFFFF" '
             f'stroke-width="2.5" opacity="{0.3 if white else 0.9}"/>')
    # 顶盖 + 天线
    o.append(f.r(-1.35, 5.6, 1.35, 6.15, C["graphite"], f'rx="{0.14*s:.1f}"'))
    o.append(f.ell(0, 6.15, 1.1, 0.18, "#16162A", f'stroke="{PINK}" stroke-width="{0.09*s:.1f}"'))
    o.append(f.r(-0.08, 6.15, 0.08, 6.75, C["graphite"]))
    o.append(f.circ(0, 6.85, 0.16, "#FFFFFF" if mode == "form" else PINK, '' if white else 'filter="url(#glowS)"'))
    # 投料座 ×5
    for x, y in PADS + [(0, 1.05)]:
        o.append(f.r(x - 0.42, y, x + 0.42, y + 0.75, "url(#wallW)", f'rx="{0.08*s:.1f}" stroke="#C9CFDC" stroke-width="1.2"'))
        o.append(f.r(x - 0.5, y + 0.75, x + 0.5, y + 0.92, C["graphite"], f'rx="{0.05*s:.1f}"'))
        o.append(f.ell(x, y + 0.92, 0.4, 0.07, PINK, '' if white else 'filter="url(#glowS)"'))
        if white:
            o.append(f.r(x - 0.2, y + 1.0, x + 0.2, y + 1.4, "#9AA0B8"))
        elif mode == "feed":
            o.append(mini_part(f, x, y + 1.35, 0.32))
    # 光点：闲置每根 1 颗，飞入时每根 3 颗
    if mode in ("idle", "fly", "done"):
        ts = (0.55,) if mode != "fly" else (0.3, 0.6, 0.88)
        for x, y in PADS:
            a, c, b = conduit(x, y)
            for t in ts:
                q = f.P(*qpt(a, c, b, t))
                r = 0.1 if mode != "fly" else 0.14
                o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{r*s:.1f}" fill="#FFE3F5" filter="url(#glowS)"/>')
    if mode == "done":
        for x, y, r in ((-0.6, 4.9, 0.32), (0.7, 3.4, 0.24), (0.5, 5.1, 0.18), (-0.55, 3.0, 0.2)):
            q = f.P(x, y)
            o.append(star4(q[0], q[1], r * s, "#FFF6C8"))
        q = f.P(0, 4.0)
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{1.5*s:.1f}" fill="{GOLD}" opacity="0.28" filter="url(#glow)"/>')
    return "".join(o)


def motion_marks(f):
    """闲置动效示意：金件转圈箭头 + 上下浮箭头 + 光柱呼吸。"""
    s = f.s
    c = f.P(0, 3.85)
    o = [f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{1.45*s:.1f}" ry="{0.32*s:.1f}" fill="none" stroke="{GOLD}" '
         f'stroke-width="3" stroke-dasharray="10 7" marker-end="url(#arrG)"/>']
    a, b = f.P(1.75, 3.1), f.P(1.75, 4.6)
    o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{GOLD}" stroke-width="3" '
             f'marker-start="url(#arrG)" marker-end="url(#arrG)"/>')
    return "".join(o)


def panel(x, y, w, h, title, sub, col="#4E4596"):
    return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="{col}" stroke-width="2"/>'
            + text(x + 22, y + 42, title, 26, "#FFFFFF", 900) + (text(x + 22, y + 72, sub, 16, C["sub"], 700) if sub else ""))


def ground(x0, x1, gy, y1, s, cx):
    o = [f'<rect x="{x0}" y="{gy:.1f}" width="{x1-x0}" height="{y1-gy:.1f}" fill="#DEDBF0"/>']
    for k in range(-20, 21):
        gx = cx + k * 2 * s
        if x0 < gx < x1:
            o.append(f'<line x1="{gx:.1f}" y1="{gy:.1f}" x2="{gx:.1f}" y2="{y1:.1f}" stroke="#C9C4E6" stroke-width="1"/>')
    return "".join(o)


def compare(x, y, w, h):
    o = [panel(x, y, w, h, "① 白模 → 成品（正立面，1 倍尺寸）", "左：12-12 白模现状（代验收通过的位置不变）　右：成品，编号见下方「外观改动」")]
    s, gy = 52, y + h - 70
    o.append(f'<rect x="{x+12}" y="{y+88}" width="{w-24}" height="{h-100}" rx="14" fill="url(#skyG)"/>')
    o.append(ground(x + 12, x + w - 12, gy, y + h - 12, s, x + w / 2))
    cw = x + w * 0.24
    fw = F(cw, gy, s)
    o.append(f'<g opacity="0.8">{station(fw, "white")}</g>')
    o.append(text(cw, y + 128, "白模（现状）", 22, "#C9C4E6", 900, "middle"))
    o.append(text(cw, gy + 44, "玻璃透明 0.6，远看几乎没有；导管直管；无动效", 15, "#5B5690", 800, "middle"))
    cf = x + w * 0.66
    ff = F(cf, gy, s)
    o.append(f'<ellipse cx="{cf:.1f}" cy="{gy+4:.1f}" rx="{4.0*s:.1f}" ry="10" fill="#000" opacity="0.15"/>')
    o.append(station(ff, "idle"))
    o.append(motion_marks(ff))
    o.append(hint(ff, 8.3, "FUSE", PINK))
    o.append(prompt(ff, 0, -0.55, "FUSE"))
    o.append(text(cf, y + 128, "成品（闲置）", 22, "#FFFFFF", 900, "middle"))
    for n, (px, py, tx, ty) in enumerate([(-0.9, 5.0, -3.6, 6.4), (0.3, 2.3, 3.9, 2.0), (-2.0, 2.75, -4.4, 3.6),
                                          (-2.55, 2.4, -4.6, 1.6), (0.0, 3.9, 3.9, 5.0), (0.15, 6.85, 2.3, 7.2)], 1):
        o.append(badge(ff, px, py, n, tx, ty))
    o.append(character(x + w * 0.93, gy, s))
    o.append(text(x + w * 0.93, gy + 22, "R15 5 格", 14, "#5B5690", 800, "middle"))
    return "".join(o)


def frames(x, y, w, h):
    o = [panel(x, y, w, h, "② 合成演出 · 1.2 s 关键帧", "E「FUSE」→ 合成页确认 → 逻辑回结果 → 播这一段；闪光 / 超级闪光在第 4 帧加料")]
    keys = [("0.00–0.15 s", "投料座，冒出 5 个小件", "feed"), ("0.15–0.60 s", "小件化光点，沿导管飞进舱底", "fly"),
            ("0.60–0.80 s", "舱内白闪，粉环收紧，光柱变亮", "form"), ("0.80–1.20 s", "新件升起，快转→减速停住，闪光：金色爆点", "done")]
    fw, fh = (w - 24 * 2 - 20) / 2, 268
    for i, (t, lab, mode) in enumerate(keys):
        fx = x + 24 + (i % 2) * (fw + 20)
        fy = y + 92 + (i // 2) * (fh + 16)
        o.append(f'<rect x="{fx:.1f}" y="{fy:.1f}" width="{fw:.1f}" height="{fh}" rx="14" fill="url(#skyG)" stroke="#2E2A66" stroke-width="2"/>')
        s, gy = 30, fy + fh - 34
        o.append(ground(fx, fx + fw, gy, fy + fh - 2, s, fx + fw * 0.7))
        f = F(fx + fw * 0.7, gy, s)
        o.append(station(f, mode))
        o.append(pill(fx + 14, fy + 14, 150, 34, PINK, None, 0, 1, 17) + text(fx + 89, fy + 38, t, 17, "#FFFFFF", 900, "middle"))
        for j, ln in enumerate(lab.split("，")):
            o.append(text(fx + 18, fy + 82 + j * 26, ln, 18, "#FFFFFF", 800))
        o.append(text(fx + 18, fy + fh - 16, f"第 {i+1} 帧", 15, "#5B5690", 800))
    # 时间轴
    ty = y + 92 + 2 * (fh + 16) + 30
    x0, x1 = x + 40, x + w - 40
    segs = [(0, 0.15, "#FF9AD6"), (0.15, 0.6, PINK), (0.6, 0.8, "#FFFFFF"), (0.8, 1.2, GOLD)]
    for a, b, col in segs:
        o.append(f'<rect x="{x0+(x1-x0)*a/1.2:.1f}" y="{ty}" width="{(x1-x0)*(b-a)/1.2-3:.1f}" height="16" rx="8" fill="{col}"/>')
    for t in (0, 0.15, 0.6, 0.8, 1.2):
        px = x0 + (x1 - x0) * t / 1.2
        o.append(text(px, ty + 42, f"{t:g} s", 15, C["sub"], 800, "middle"))
    o.append(text(x0, ty - 12, "超级闪光：第 4 帧换彩虹环 + 全屏「SUPER SHINY!」（复用 RollReveal.superShinyFX，不另做）", 16, "#FFD84A", 800))
    return "".join(o)


def notes(x, y, w, h, title, col, rows, labw=120):
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="{col}" stroke-width="2.5"/>',
         text(x + 24, y + 46, title, 26, col, 900)]
    yy = y + 88
    for lab, lines in rows:
        o.append(f'<rect x="{x+24}" y="{yy-19}" width="5" height="{25*len(lines)}" rx="2" fill="{col}"/>')
        o.append(text(x + 38, yy, lab, 17, col, 900))
        for i, ln in enumerate(lines):
            o.append(text(x + 38 + labw, yy + i * 25, ln, 16, "#FFFFFF", 700))
        yy += 25 * len(lines) + 12
    return "".join(o)


LOOKS = [("① 玻璃舱", ["【12-12 实做】SmoothPlastic 近白、透明 0.6（不用 Glass：", "Glass 背后的半透明件不渲染）+ 高光条 + 磨砂环"]),
         ("② 舱内光柱", ["【12-12 实做】改成 Ø0.6 细芯（Ø1.4 会把金件染粉白）", "透明 0.45 ↔ 0.65 呼吸；舱灯挪到舱座里、亮度 0.6"]),
         ("③ 弧形导管", ["每根 5 段拼成弧：石墨外管 + 粉色 Neon 芯", "正前那根照旧省掉，不挡金件"]),
         ("④ 投料座", ["平时只亮粉色光盘（白模的灰块占位删掉）", "合成时冒 5 个 0.35 倍的投入件（RocketKit 现成件）"]),
         ("⑤ 金件", ["显示当前能合出的那件；金色 = 闪光", "没得合就藏起来，只剩光柱"]),
         ("⑥ 天线球", ["闲置慢闪；合成第 3 帧跟着白闪"]),
         ("粉环", ["【12-12 实做】白模是实心圆盘、会横切光柱 → 12 段空心环"])]
MOTION = [("光柱", ["透明 0.45 ↔ 0.65，2 s 一呼吸（12-12 细芯后）"]),
          ("光点", ["每根导管每 1.6 s 飞 1 颗（4 根错开），0.6 s 走完"]),
          ("金件", ["6 s 转一圈；上下浮 ±0.25 格，2.4 s 一个来回"]),
          ("粉环", ["两道反向慢转，8 s 一圈"]),
          ("合成", ["1.2 s 一次（上面 4 帧）；连点就打断重播", "闪光：金色爆点 + 星芒；超级：彩虹环 + 全屏闪"]),
          ("音效", ["复用 SoundBank 现有音效，不新增上传"]),
          ("邻居", ["简化版只留光柱呼吸，不跑光点 / 金件"])]
IMPL = [("新模块", ["FuseFX（shared，美术）：", "idle(station) 开闲置循环", "play(station, {inputs, result, shiny})", "setProduct(station, model / nil)"]),
        ("客户端", ["FuseStation.client（美术）：只跑自家 + 120 格内", "的闲置；超出距离停掉，省性能"]),
        ("逻辑接", ["E Prompt 距离 8–10（已转逻辑）；拿到合成结果", "后调 FuseFX.play，和 RollReveal onExtra 同一套路"]),
        ("预算", ["零件 141 → 约 200；点光源 1 个（自家才有）", "粒子 2 组；Neon 只做细条，不过曝"]),
        ("工期", ["方案审过后：Studio 约 1 个时段（建模 + FX）", "不保存、不提交、不上传，交总控代验收"])]


def defs():
    return S.defs() + f"""
<linearGradient id="colPink" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="{PINK}" stop-opacity="0.95"/><stop offset="0.7" stop-color="#FF9AD6" stop-opacity="0.75"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0.3"/></linearGradient>
<marker id="arrG" viewBox="0 0 10 10" refX="5" refY="5" markerWidth="5" markerHeight="5" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 Z" fill="{GOLD}"/></marker>
"""


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>']
    body.append(text(32, 64, "A-G7b · 熔合炉成品方案", 42, "#FFFFFF", 900))
    body.append(pill(520, 30, 130, 46, "#3BD85C", None, 0, 1, 23) + text(585, 62, "已审", 24, "#FFFFFF", 900, "middle"))
    body.append(text(676, 62, "A 版熔合炉 · 位置 = 组装舱北侧（12-12 代验收通过）· 本图只定外观和动效，位置 / 尺寸不变", 19, C["sub"], 600))
    body.append(compare(28, 92, 1190, 770))
    body.append(frames(1238, 92, 1134, 770))
    nw = (2400 - 56 - 40) / 3
    body.append(notes(28, 882, nw, 490, "外观改动（编号对应 ①）", PINK, LOOKS))
    body.append(notes(28 + nw + 20, 882, nw, 490, "动效", "#FF9AD6", MOTION, 70))
    body.append(notes(28 + 2 * (nw + 20), 882, nw, 490, "实现 · 接口 · 预算", "#4FD8FF", IMPL, 80))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / "rocket_sets" / "A-G7b_熔合炉_成品方案.png"
    render(build(), W, H, str(out))
    print(out)
