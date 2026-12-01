"""A-E4 星鲲：东方神话巨鲲（半透明星云身体、光点鳞片），以及拾取物：光球、幸运药水、鲲鳞。
主画面是巡游现场（木星轨道附近），右栏是身体结构、拾取物和事件流程。数值取自经济数值表 v3 第 8 节。"""
import math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from common import *

W, H = 2400, 1500
uid = [0]


def nid(p):
    uid[0] += 1
    return f"{p}{uid[0]}"


def pts(seq):
    return " L".join(f"{a:.1f},{b:.1f}" for a, b in seq)


def star4(x, y, r, col, op=1.0):
    k = 0.26
    return (f'<path d="M{x:.1f},{y-r:.1f} L{x+r*k:.1f},{y-r*k:.1f} L{x+r:.1f},{y:.1f} L{x+r*k:.1f},{y+r*k:.1f} '
            f'L{x:.1f},{y+r:.1f} L{x-r*k:.1f},{y+r*k:.1f} L{x-r:.1f},{y:.1f} L{x-r*k:.1f},{y-r*k:.1f} Z" fill="{col}" opacity="{op:.2f}"/>')


def bez(p0, p1, p2, p3, t):
    u = 1 - t
    return (u ** 3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t ** 3 * p3[0],
            u ** 3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t ** 3 * p3[1])


def spine_pts(ctrl, n=60):
    """ctrl：多段三次贝塞尔控制点（首尾相接，长度 3k+1）。"""
    out = []
    segs = (len(ctrl) - 1) // 3
    for s in range(segs):
        p0, p1, p2, p3 = ctrl[3 * s:3 * s + 4]
        for i in range(n):
            out.append(bez(p0, p1, p2, p3, i / n))
    out.append(ctrl[-1])
    return out


def kun(ctrl, scale, seed=1, simple=False):
    """头在 ctrl[0]，尾在 ctrl[-1]。scale = 身体最粗处的半宽（px）。"""
    sp = spine_pts(ctrl)
    n = len(sp)
    # 每个点的法线
    nor = []
    for i in range(n):
        a, b = sp[max(0, i - 1)], sp[min(n - 1, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        l = math.hypot(dx, dy) or 1
        nor.append((-dy / l, dx / l))

    def width(t):  # 鲸形：钝圆大头、胸腹最粗，过了中段才快速收细到尾柄
        if t < 0.06:
            return scale * (0.8 + 0.2 * math.sin(t / 0.06 * math.pi / 2))
        if t < 0.3:
            return scale
        return scale * (1.0 - 0.88 * ((t - 0.3) / 0.7) ** 1.25)
    up = [(sp[i][0] + nor[i][0] * width(i / (n - 1)), sp[i][1] + nor[i][1] * width(i / (n - 1))) for i in range(n)]
    dn = [(sp[i][0] - nor[i][0] * width(i / (n - 1)) * 0.85, sp[i][1] - nor[i][1] * width(i / (n - 1)) * 0.85) for i in range(n)]
    # 头部圆弧
    head = [(sp[0][0] - (sp[1][0] - sp[0][0]) * 0 + nor[0][0] * 0, sp[0][1])]
    tdx, tdy = sp[0][0] - sp[3][0], sp[0][1] - sp[3][1]
    tl = math.hypot(tdx, tdy) or 1
    tdx, tdy = tdx / tl, tdy / tl
    w0 = width(0)
    cap = []
    for k in range(13):
        a = math.pi * k / 12
        cx = sp[0][0] + tdx * w0 * 0.5 * math.sin(a)
        cy = sp[0][1] + tdy * w0 * 0.5 * math.sin(a)
        cap.append((cx + nor[0][0] * w0 * math.cos(a) * (1 if k < 7 else 0.85 / 1) , cy + nor[0][1] * w0 * math.cos(a)))
    outline = list(reversed(cap)) + up + [sp[-1]] + list(reversed(dn))
    o = []
    cid = nid("kun")
    o.append(f'<clipPath id="{cid}"><path d="M{pts(outline)} Z"/></clipPath>')
    # 外发光
    o.append(f'<path d="M{pts(outline)} Z" fill="#7FA6FF" opacity="0.35" filter="url(#blur30)"/>')
    # 鳍（身后）：胸鳍两片飘带 + 背鳍
    if not simple:
        for k, (ti, side, ln, col) in enumerate(((0.16, 1, 2.4, "url(#finG)"), (0.2, -1, 2.0, "url(#finG)"), (0.45, 1, 1.5, "url(#finG)"))):
            i = int(ti * (n - 1))
            base = sp[i]
            nx, ny = nor[i]
            j = min(n - 1, i + 25)
            bx, by = sp[j][0] - base[0], sp[j][1] - base[1]
            tip = (base[0] + nx * side * scale * ln + bx * 0.9, base[1] + ny * side * scale * ln + by * 0.9)
            c1 = (base[0] + nx * side * scale * ln * 0.9 - bx * 0.2, base[1] + ny * side * scale * ln * 0.9 - by * 0.2)
            c2 = (base[0] + nx * side * scale * 0.6 + bx * 1.3, base[1] + ny * side * scale * 0.6 + by * 1.3)
            e = sp[min(n - 1, i + 18)]
            d = (f"M{base[0]:.1f},{base[1]:.1f} Q{c1[0]:.1f},{c1[1]:.1f} {tip[0]:.1f},{tip[1]:.1f} Q{c2[0]:.1f},{c2[1]:.1f} {e[0]:.1f},{e[1]:.1f} Z")
            o.append(f'<path d="{d}" fill="{col}" opacity="0.75"/>')
            for r in range(3):
                f2 = 0.35 + r * 0.22
                q = (base[0] + (tip[0] - base[0]) * f2, base[1] + (tip[1] - base[1]) * f2)
                o.append(f'<path d="M{base[0]:.1f},{base[1]:.1f} Q{(base[0]+q[0])/2+nx*side*8:.1f},{(base[1]+q[1])/2+ny*side*8:.1f} {q[0]:.1f},{q[1]:.1f}" fill="none" stroke="#E6DBFF" stroke-width="1.5" opacity="0.6"/>')
        # 尾鳍：大扇形飘带
        tl_ = sp[-1]
        bx, by = sp[-1][0] - sp[-12][0], sp[-1][1] - sp[-12][1]
        bl = math.hypot(bx, by) or 1
        bx, by = bx / bl, by / bl
        nx, ny = -by, bx
        F = scale * 2.0
        lobes = [(tl_[0] + bx * F * 0.9 + nx * F * 0.9, tl_[1] + by * F * 0.9 + ny * F * 0.9),
                 (tl_[0] + bx * F * 0.55, tl_[1] + by * F * 0.55),
                 (tl_[0] + bx * F * 0.9 - nx * F * 0.9, tl_[1] + by * F * 0.9 - ny * F * 0.9)]
        d = (f"M{tl_[0]:.1f},{tl_[1]:.1f} Q{tl_[0]+nx*F*0.5:.1f},{tl_[1]+ny*F*0.5:.1f} {lobes[0][0]:.1f},{lobes[0][1]:.1f} "
             f"Q{lobes[1][0]+nx*F*0.15:.1f},{lobes[1][1]+ny*F*0.15:.1f} {lobes[1][0]:.1f},{lobes[1][1]:.1f} "
             f"Q{lobes[1][0]-nx*F*0.15:.1f},{lobes[1][1]-ny*F*0.15:.1f} {lobes[2][0]:.1f},{lobes[2][1]:.1f} "
             f"Q{tl_[0]-nx*F*0.5:.1f},{tl_[1]-ny*F*0.5:.1f} {tl_[0]:.1f},{tl_[1]:.1f} Z")
        o.append(f'<path d="{d}" fill="url(#finG)" opacity="0.8"/>')
        for lb in lobes:
            o.append(f'<path d="M{tl_[0]:.1f},{tl_[1]:.1f} L{lb[0]:.1f},{lb[1]:.1f}" stroke="#E6DBFF" stroke-width="1.5" opacity="0.6"/>')
    # 身体
    o.append(f'<path d="M{pts(outline)} Z" fill="url(#kunBody)" opacity="0.92"/>')
    g = [f'<g clip-path="url(#{cid})">']
    rng = random.Random(seed)
    for _ in range(14):  # 星云团
        i = rng.randrange(n)
        c = sp[i]
        g.append(f'<circle cx="{c[0]+rng.uniform(-1,1)*scale*0.5:.1f}" cy="{c[1]+rng.uniform(-1,1)*scale*0.5:.1f}" r="{rng.uniform(0.3,0.7)*scale:.1f}" '
                 f'fill="{rng.choice(["#FF8AD8", "#9FF3FF", "#B46BFF", "#FFFFFF"])}" opacity="{rng.uniform(0.15,0.3):.2f}" filter="url(#blur8)"/>')
    # 腹部亮带
    belly = [(sp[i][0] - nor[i][0] * width(i / (n - 1)) * 0.5, sp[i][1] - nor[i][1] * width(i / (n - 1)) * 0.5) for i in range(0, n, 2)]
    g.append(f'<path d="M{pts(belly)}" fill="none" stroke="#DFF6FF" stroke-width="{scale*0.35:.1f}" opacity="0.25" stroke-linecap="round"/>')
    # 光点鳞片：沿脊柱的鳞片排
    for i in range(int(n * 0.1), n - 4, 5 if not simple else 9):
        t = i / (n - 1)
        wdt = width(t)
        for r in (-0.55, -0.15, 0.25, 0.6):
            q = (sp[i][0] + nor[i][0] * wdt * r, sp[i][1] + nor[i][1] * wdt * r)
            rr = max(1.4, wdt * 0.07)
            if (i // 5 + int(r * 10)) % 2:
                g.append(star4(q[0], q[1], rr * 1.6, "#FFFFFF", 0.9))
            else:
                g.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{rr:.1f}" fill="#FFF6C8" opacity="0.85"/>')
    # 祥云纹（金）
    if not simple:
        for ti in (0.28, 0.5):
            i = int(ti * (n - 1))
            c = (sp[i][0] + nor[i][0] * width(ti) * 0.35, sp[i][1] + nor[i][1] * width(ti) * 0.35)
            r = width(ti) * 0.22
            g.append(f'<path d="M{c[0]-r*1.6:.1f},{c[1]:.1f} a{r*0.6:.1f},{r*0.6:.1f} 0 1 1 {r*1.1:.1f},{-r*0.2:.1f} a{r*0.8:.1f},{r*0.8:.1f} 0 1 1 {r*1.5:.1f},{r*0.1:.1f} '
                     f'a{r*0.5:.1f},{r*0.5:.1f} 0 1 1 {r*0.7:.1f},{r*0.6:.1f}" fill="none" stroke="#FFD27A" stroke-width="{max(2, r*0.25):.1f}" opacity="0.85" stroke-linecap="round"/>')
    g.append("</g>")
    o += g
    # 背脊光线
    ridge = [(sp[i][0] + nor[i][0] * width(i / (n - 1)) * 0.92, sp[i][1] + nor[i][1] * width(i / (n - 1)) * 0.92) for i in range(int(n * 0.06), n - 2, 2)]
    o.append(f'<path d="M{pts(ridge)}" fill="none" stroke="#BFFBFF" stroke-width="{max(2, scale*0.06):.1f}" opacity="0.8" filter="url(#glowS)"/>')
    # 头：眼睛 + 须
    h0, h1 = sp[2], sp[8]
    nx, ny = nor[4]
    w0 = width(0.03)
    eye = (h0[0] + nx * w0 * 0.25 + (h1[0] - h0[0]) * 0.6, h0[1] + ny * w0 * 0.25 + (h1[1] - h0[1]) * 0.6)
    er = max(3, scale * 0.13)
    o.append(f'<circle cx="{eye[0]:.1f}" cy="{eye[1]:.1f}" r="{er*1.6:.1f}" fill="#FFF6C8" opacity="0.4" filter="url(#blur8)"/>')
    o.append(f'<ellipse cx="{eye[0]:.1f}" cy="{eye[1]:.1f}" rx="{er:.1f}" ry="{er*0.8:.1f}" fill="#14183A" stroke="#FFF6C8" stroke-width="{max(1.5, er*0.25):.1f}"/>')
    o.append(f'<circle cx="{eye[0]-er*0.3:.1f}" cy="{eye[1]-er*0.25:.1f}" r="{er*0.3:.1f}" fill="#FFFFFF"/>')
    if not simple:
        mouth = (sp[0][0] + tdx * w0 * 0.45 - nx * w0 * 0.25, sp[0][1] + tdy * w0 * 0.45 - ny * w0 * 0.25)
        for k in range(2):  # 金色长须：从嘴角向后、向下飘
            L_ = scale * (1.7 - k * 0.45)
            p1 = (mouth[0] - tdx * L_ * 0.25, mouth[1] - tdy * L_ * 0.25 + L_ * 0.45)
            p2 = (mouth[0] - tdx * L_ * 0.85, mouth[1] - tdy * L_ * 0.85 + L_ * 0.35 + k * 8)
            o.append(f'<path d="M{mouth[0]:.1f},{mouth[1]:.1f} Q{p1[0]:.1f},{p1[1]:.1f} {p2[0]:.1f},{p2[1]:.1f}" fill="none" stroke="#FFD27A" stroke-width="{max(1.5, scale*0.045):.1f}" stroke-linecap="round" opacity="0.9"/>')
        # 额头金色印记
        mk = (h0[0] + nx * w0 * 0.7 + (h1[0] - h0[0]) * 0.3, h0[1] + ny * w0 * 0.7 + (h1[1] - h0[1]) * 0.3)
        o.append(star4(mk[0], mk[1], scale * 0.16, "#FFD27A"))
    return "".join(o), sp, nor, width


def orb(x, y, r, state="on"):
    if state == "gray":
        return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="#6E6A8C" opacity="0.55"/>'
                f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r*1.6:.1f}" fill="none" stroke="#8C86BE" stroke-width="1.5" stroke-dasharray="3 4" opacity="0.6"/>')
    o = [f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r*2.2:.1f}" fill="#FFD050" opacity="0.3" filter="url(#blur8)"/>',
         f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="url(#orbG)" stroke="#FFF6C8" stroke-width="{max(1.2, r*0.12):.1f}"/>']
    if r > 9:
        o.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r*0.45:.1f}" fill="#FFC53D" stroke="#A26A00" stroke-width="{max(1, r*0.08):.1f}"/>')
    return "".join(o)


def potion(x, y, s):
    o = [f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{s*1.3:.1f}" fill="#3BD85C" opacity="0.25" filter="url(#blur8)"/>']
    o.append(f'<path d="M{x-s*0.25:.1f},{y-s*0.95:.1f} L{x+s*0.25:.1f},{y-s*0.95:.1f} L{x+s*0.25:.1f},{y-s*0.55:.1f} '
             f'Q{x+s*0.85:.1f},{y-s*0.3:.1f} {x+s*0.8:.1f},{y+s*0.3:.1f} Q{x+s*0.75:.1f},{y+s*0.85:.1f} {x:.1f},{y+s*0.85:.1f} '
             f'Q{x-s*0.75:.1f},{y+s*0.85:.1f} {x-s*0.8:.1f},{y+s*0.3:.1f} Q{x-s*0.85:.1f},{y-s*0.3:.1f} {x-s*0.25:.1f},{y-s*0.55:.1f} Z" '
             f'fill="#DFF6FF" fill-opacity="0.35" stroke="#FFFFFF" stroke-width="{max(1.5,s*0.06):.1f}"/>')
    o.append(f'<path d="M{x-s*0.72:.1f},{y+s*0.1:.1f} Q{x:.1f},{y-s*0.1:.1f} {x+s*0.72:.1f},{y+s*0.1:.1f} Q{x+s*0.7:.1f},{y+s*0.8:.1f} {x:.1f},{y+s*0.8:.1f} Q{x-s*0.7:.1f},{y+s*0.8:.1f} {x-s*0.72:.1f},{y+s*0.1:.1f} Z" fill="#3BD85C" opacity="0.9"/>')
    for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        o.append(f'<circle cx="{x+dx*s*0.12:.1f}" cy="{y+s*0.42+dy*s*0.12:.1f}" r="{s*0.13:.1f}" fill="#E6FFE9"/>')
    o.append(f'<rect x="{x-s*0.3:.1f}" y="{y-s*1.15:.1f}" width="{s*0.6:.1f}" height="{s*0.25:.1f}" rx="{s*0.06:.1f}" fill="#8A6248"/>')
    o.append(f'<ellipse cx="{x-s*0.35:.1f}" cy="{y-s*0.1:.1f}" rx="{s*0.1:.1f}" ry="{s*0.25:.1f}" fill="#FFFFFF" opacity="0.6"/>')
    return "".join(o)


def scale_item(x, y, s):
    d = (f"M{x:.1f},{y-s:.1f} Q{x+s*0.95:.1f},{y-s*0.6:.1f} {x+s*0.75:.1f},{y+s*0.25:.1f} Q{x+s*0.4:.1f},{y+s*0.95:.1f} {x:.1f},{y+s*1.1:.1f} "
         f"Q{x-s*0.4:.1f},{y+s*0.95:.1f} {x-s*0.75:.1f},{y+s*0.25:.1f} Q{x-s*0.95:.1f},{y-s*0.6:.1f} {x:.1f},{y-s:.1f} Z")
    return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{s*1.5:.1f}" fill="#B46BFF" opacity="0.3" filter="url(#blur8)"/>'
            f'<path d="{d}" fill="url(#scaleG)" stroke="#FFFFFF" stroke-width="{max(1.5,s*0.07):.1f}"/>'
            f'<path d="M{x:.1f},{y-s*0.7:.1f} L{x:.1f},{y+s*0.85:.1f} M{x-s*0.45:.1f},{y-s*0.1:.1f} Q{x:.1f},{y+s*0.2:.1f} {x+s*0.45:.1f},{y-s*0.1:.1f}" fill="none" stroke="#FFFFFF" stroke-width="{max(1,s*0.05):.1f}" opacity="0.7"/>'
            + star4(x + s * 0.3, y - s * 0.4, s * 0.25, "#FFFFFF"))


def rocket_small(x, y, s, ang=-35):
    return (f'<g transform="translate({x:.1f} {y:.1f}) rotate({ang})">'
            f'<path d="M0,{-s*2.2:.1f} Q{s*0.6:.1f},{-s*1.4:.1f} {s*0.55:.1f},{s*0.6:.1f} L{-s*0.55:.1f},{s*0.6:.1f} Q{-s*0.6:.1f},{-s*1.4:.1f} 0,{-s*2.2:.1f} Z" fill="#F4F6FB"/>'
            f'<path d="M{-s*0.55:.1f},{s*0.2:.1f} l{-s*0.45:.1f},{s*0.6:.1f} l{s*0.45:.1f},0 Z M{s*0.55:.1f},{s*0.2:.1f} l{s*0.45:.1f},{s*0.6:.1f} l{-s*0.45:.1f},0 Z" fill="#2F8CFF"/>'
            f'<path d="M{-s*0.35:.1f},{s*0.6:.1f} Q0,{s*2.4:.1f} {s*0.35:.1f},{s*0.6:.1f} Z" fill="#FF9A2E" filter="url(#glowS)"/>'
            f'<circle cx="0" cy="{-s*0.9:.1f}" r="{s*0.22:.1f}" fill="#7FD8FF"/></g>')


def main_view():
    VW = 1540
    out = [f'<clipPath id="mv"><rect width="{VW}" height="{H}"/></clipPath><g clip-path="url(#mv)">',
           f'<rect width="{VW}" height="{H}" fill="url(#skyK)"/>']
    for (x, y, r, c, op) in ((300, 300, 420, "#6C3BD1", 0.4), (1200, 500, 460, "#1E6C9E", 0.35), (700, 1150, 480, "#8E2F9E", 0.3)):
        out.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}" opacity="{op}" filter="url(#blur30)"/>')
    out.append(stars(VW, H, 300, 21))
    # 木星 + 轨道
    jx, jy = 1240, 1180
    out.append(f'<ellipse cx="{jx}" cy="{jy}" rx="760" ry="230" fill="none" stroke="#FFFFFF" stroke-width="2.5" stroke-dasharray="12 10" opacity="0.45" transform="rotate(-8 {jx} {jy})"/>')
    out.append(f'<circle cx="{jx}" cy="{jy}" r="210" fill="url(#jupG)"/>')
    for yy, col in ((-0.5, "#9A6A48"), (-0.15, "#F1DFC0"), (0.15, "#B4703F"), (0.45, "#EAD5B0")):
        out.append(f'<ellipse cx="{jx}" cy="{jy+yy*210:.0f}" rx="{210*math.sqrt(1-yy*yy):.0f}" ry="22" fill="{col}" opacity="0.6"/>')
    out.append(f'<circle cx="{jx}" cy="{jy}" r="210" fill="url(#shadeK)"/>')
    # 星鲲
    ctrl = [(1330, 250), (1180, 170), (1040, 430), (820, 410), (600, 390), (470, 250), (280, 300), (170, 330), (90, 410), (10, 450)]
    body, sp, nor, width = kun(ctrl, 125, 3)
    out.append(body)
    # 掉落的光球 + 抢夺
    rng = random.Random(7)
    drops = []
    for i in range(18):
        k = int((0.12 + 0.82 * i / 17) * (len(sp) - 1))
        x, y = sp[k]
        dy = rng.uniform(130, 420)
        drops.append((x + rng.uniform(-40, 40), y + dy))
    for i, (x, y) in enumerate(drops):
        out.append(f'<line x1="{x:.1f}" y1="{y-70:.1f}" x2="{x:.1f}" y2="{y-14:.1f}" stroke="#FFD050" stroke-width="2" opacity="0.35"/>')
        out.append(orb(x, y, 13 if i % 3 else 10, "gray" if i in (5, 11) else "on"))
    # 火箭在轨道上
    out.append(rocket_small(560, 900, 22, -30))
    out.append(rocket_small(980, 840, 18, -60))
    # 点击爆开
    bx, by = drops[8]
    out.append(f'<circle cx="{bx:.1f}" cy="{by:.1f}" r="46" fill="none" stroke="#FFF6C8" stroke-width="4" filter="url(#glowS)"/>')
    for k in range(8):
        a = 2 * math.pi * k / 8
        out.append(f'<line x1="{bx+math.cos(a)*24:.1f}" y1="{by+math.sin(a)*24:.1f}" x2="{bx+math.cos(a)*62:.1f}" y2="{by+math.sin(a)*62:.1f}" stroke="#FFD050" stroke-width="4" stroke-linecap="round"/>')
    out.append(f'<path d="M{bx:.1f},{by:.1f} Q{bx-80:.1f},{by+40:.1f} 590,880" fill="none" stroke="#FFD050" stroke-width="3" stroke-dasharray="6 6" opacity="0.8"/>')
    out.append(f'<path d="M{bx+18:.1f},{by+22:.1f} l0,34 l9,-9 l7,15 l6,-3 l-7,-15 l12,0 Z" fill="#FFFFFF" stroke="#14112F" stroke-width="2"/>')
    out.append("</g>")
    # 横幅（U17）
    out.append(pill(370, 26, 800, 70, "#2A1A5E", "#C9A6FF", 3, 0.95, 20))
    out.append(text(400, 72, "星鲲将在 20 秒后游过木星轨道！", 30, "#FFFFFF", 900))
    out.append(pill(990, 40, 160, 42, "#FFD050", None, 0, 1, 12))
    out.append(text(1070, 69, "00:20", 24, "#2A1406", 900, "middle"))
    # 标注
    out.append(callout(sp[6], (1130, 640), "鲲头", "钝圆大头、大眼、金色长须、额头金印"))
    out.append(callout(sp[int(len(sp) * 0.45)], (60, 1080), "半透明星云身体", "内部星云团流动 + 光点鳞片"))
    out.append(callout((bx, by), (830, 1360), "点击光球 → 爆开飞向火箭", "灰色虚圈 = 被别人抢走，变灰消散"))
    return "".join(out)


def callout(p, t, title, sub):
    tw = max(len(title) * 22, len(sub) * 15.5) + 30
    return (f'<line x1="{p[0]:.1f}" y1="{p[1]:.1f}" x2="{t[0]:.1f}" y2="{t[1]:.1f}" stroke="#FFFFFF" stroke-width="2" opacity="0.7"/>'
            f'<circle cx="{p[0]:.1f}" cy="{p[1]:.1f}" r="5" fill="#FFFFFF"/>'
            + pill(t[0], t[1] - 22, tw, 66, "#120E33", "#7C74C9", 2, 0.92, 14)
            + text(t[0] + 15, t[1] + 6, title, 20, "#FFFFFF", 800) + text(t[0] + 15, t[1] + 32, sub, 15, C["sub"], 600))


def anatomy(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 40, "身体结构（M7）", 23, "#FFFFFF", 800))
    out.append(text(x + 210, y + 39, "多段骨节沿曲线游动，远景用简化版", 16, C["sub"], 600))
    ctrl = [(x + 130, y + 180), (x + 250, y + 140), (x + 360, y + 220), (x + 460, y + 185), (x + 520, y + 160), (x + 560, y + 170), (x + 600, y + 185)]
    body, sp, nor, width = kun(ctrl, 52, 5)
    out.append(body)
    n = len(sp)
    for k in range(12):  # 骨节标记
        i = int((0.05 + 0.9 * k / 11) * (n - 1))
        out.append(f'<circle cx="{sp[i][0]:.1f}" cy="{sp[i][1]:.1f}" r="5" fill="#FFD050" stroke="#2A1406" stroke-width="1.5"/>')
    out.append(text(x + 22, y + h - 62, "• 头 + 12 节身体 + 尾鳍；骨节沿样条曲线依次跟随（像龙舞）", 15, "#DCD8FF", 600))
    out.append(text(x + 22, y + h - 38, "• 全长约 300 格、最粗处约 40 格（比木星直径略长），半透明 Neon + 贴图星云", 15, "#DCD8FF", 600))
    out.append(text(x + 22, y + h - 14, "• 胸鳍、背鳍、尾鳍是飘带（Beam / 薄片），游动时摆动；远景版去掉鳍和须", 15, "#DCD8FF", 600))
    return "".join(out)


def pickups(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 40, "拾取物（M8）· 发光、自转，也用作 UI 图标", 23, "#FFFFFF", 800))
    cw = (w - 44 - 24) / 3
    items = [("光球", "每颗光球都有", ["金币 = 目的地每圈基础", "× 1.5 × 机器人金币倍率", "金色玻璃球，里面一枚金币"], "orb"),
             ("幸运药水", "每颗光球 5%", ["幸运 ×1.5，持续 5 分钟", "绿色三叶草药水瓶", "生效：脚下三叶草光环（F11）"], "potion"),
             ("鲲鳞", "每颗光球 1%", ["集齐 10 片 → 活动机器人鲲宝", "彩虹珠光鳞片 + 星芒", "图鉴「活动」页显示进度"], "scale")]
    for i, (nm, rate, lines, kind) in enumerate(items):
        cx = x + 22 + i * (cw + 12)
        out.append(f'<rect x="{cx:.1f}" y="{y+58}" width="{cw:.1f}" height="{h-74}" rx="14" fill="#100D2E"/>')
        mx, my = cx + cw / 2, y + 140
        if kind == "orb":
            out.append(orb(mx, my, 36))
        elif kind == "potion":
            out.append(potion(mx, my + 5, 46))
        else:
            out.append(scale_item(mx, my, 40))
        out.append(text(mx, y + 226, nm, 21, "#FFFFFF", 900, "middle"))
        out.append(text(mx, y + 250, rate, 14, "#FFD84A", 800, "middle"))
        for k, l in enumerate(lines):
            out.append(text(mx, y + 278 + k * 22, l, 13, "#DCD8FF", 600, "middle"))
    return "".join(out)


def flow(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 40, "巡游流程（F7）· 全服每 4 分钟一次，约 15 秒", 23, "#FFFFFF", 800))
    fw = (w - 44 - 36) / 4
    frames = [("① 预告 20 s", ["全服横幅 + 倒计时", "天空掠过巨大影子", "低沉鲸鸣"]),
              ("② 游来", ["从远空星云游出", "穿过几颗星的轨道", "天空色调偏紫"]),
              ("③ 抢夺", ["身后不断掉光球", "点中 → 爆开飞向火箭", "被抢 → 变灰消散"]),
              ("④ 离去", ["游入星云，天空恢复", "公告抢得最多的玩家", "全服镜头轻震结束"])]
    for i, (hd, ls) in enumerate(frames):
        fx = x + 22 + i * (fw + 12)
        out.append(f'<rect x="{fx:.1f}" y="{y+58}" width="{fw:.1f}" height="{h-74}" rx="14" fill="#221C55"/>')
        cx, cy = fx + fw / 2, y + 130
        if i == 0:
            out.append(f'<path d="M{cx-70:.1f},{cy+10:.1f} Q{cx-20:.1f},{cy-30:.1f} {cx+30:.1f},{cy:.1f} Q{cx+60:.1f},{cy+15:.1f} {cx+75:.1f},{cy-5:.1f} L{cx+70:.1f},{cy+20:.1f} Q{cx:.1f},{cy+40:.1f} {cx-70:.1f},{cy+10:.1f} Z" fill="#000" opacity="0.55"/>')
            out.append(pill(cx - 70, cy - 60, 140, 26, "#2A1A5E", "#C9A6FF", 2, 1, 8) + text(cx, cy - 42, "20 秒后游过…", 13, "#FFFFFF", 800, "middle"))
        else:
            c2 = [(cx + 80, cy - 25), (cx + 40, cy - 45), (cx + 10, cy + 10), (cx - 30, cy + 5), (cx - 60, cy), (cx - 75, cy - 15), (cx - 90, cy - 10)]
            body, sp, nor, width = kun(c2, 14, 9 + i, simple=True)
            if i == 3:
                out.append(f'<circle cx="{cx-70:.1f}" cy="{cy-10:.1f}" r="45" fill="#B46BFF" opacity="0.5" filter="url(#blur8)"/>')
            out.append(f'<g opacity="{0.55 if i == 3 else 1}">{body}</g>')
            if i == 2:
                for k, (dx, dy) in enumerate(((-30, 40), (0, 55), (30, 38), (55, 50))):
                    out.append(orb(cx + dx, cy + dy, 7, "gray" if k == 2 else "on"))
        out.append(text(fx + 12, y + 214, hd, 16, "#FFFFFF", 800))
        for k, l in enumerate(ls):
            out.append(text(fx + 12, y + 240 + k * 21, l, 13, C["sub"], 600))
    return "".join(out)


def fx_panel(x, y, w, h):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#17133C" stroke="#4E4596" stroke-width="2"/>']
    out.append(text(x + 22, y + 38, "药水生效（F11）· 横幅与公告（U17）", 22, "#FFFFFF", 800))
    # 左：角色脚下三叶草光环 + 屏幕边药水图标倒计时
    bx, by = x + 150, y + 220
    out.append(f'<ellipse cx="{bx}" cy="{by}" rx="80" ry="20" fill="none" stroke="#3BD85C" stroke-width="5" filter="url(#glowS)"/>')
    for k in range(6):
        a = 2 * math.pi * k / 6
        cx, cy = bx + math.cos(a) * 80, by + math.sin(a) * 20
        for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
            out.append(f'<circle cx="{cx+dx*4:.1f}" cy="{cy+dy*4:.1f}" r="4.5" fill="#7CF29A"/>')
    k = 22
    out.append(f'<rect x="{bx-0.45*k:.1f}" y="{by-2.1*k:.1f}" width="{0.42*k:.1f}" height="{2.1*k:.1f}" fill="#2E3247"/><rect x="{bx+0.03*k:.1f}" y="{by-2.1*k:.1f}" width="{0.42*k:.1f}" height="{2.1*k:.1f}" fill="#2E3247"/>'
               f'<rect x="{bx-0.5*k:.1f}" y="{by-4.0*k:.1f}" width="{1.0*k:.1f}" height="{1.9*k:.1f}" fill="#3E63E0"/><rect x="{bx-0.35*k:.1f}" y="{by-5.0*k:.1f}" width="{0.7*k:.1f}" height="{0.95*k:.1f}" rx="3" fill="#F1C99B"/>')
    out.append(pill(x + 250, y + 70, 150, 64, "#101326", "#3BD85C", 2.5, 0.95, 14))
    out.append(potion(x + 285, y + 104, 18))
    out.append(text(x + 312, y + 98, "幸运 ×1.5", 15, "#7CF29A", 900))
    out.append(text(x + 312, y + 121, "04:32", 17, "#FFFFFF", 900))
    out.append(text(x + 250, y + 162, "脚下光环 + 屏幕边倒计时", 14, C["sub"], 600))
    # 右：结束公告
    out.append(pill(x + 440, y + 64, 344, 58, "#2A1A5E", "#C9A6FF", 2.5, 0.95, 16))
    out.append(text(x + 458, y + 90, "星鲲离去 · 本次抢得最多", 14, "#C9A6FF", 800))
    out.append(text(x + 458, y + 112, "Player_42 抢到 12 颗光球！", 18, "#FFFFFF", 900))
    out.append(pill(x + 440, y + 136, 344, 44, "#2A1A5E", "#C9A6FF", 2, 0.95, 14))
    out.append(text(x + 458, y + 164, "星鲲将在 20 秒后游过木星轨道！", 16, "#FFFFFF", 800))
    out.append(text(x + 440, y + 204, "横幅用 UIStyle 夜空玻璃 + 紫色描边；倒计时金色胶囊", 14, C["sub"], 600))
    out.append(text(x + 440, y + 228, "公告停留 4 秒，名字取当次抢得最多的玩家", 14, C["sub"], 600))
    return "".join(out)


def defs():
    return glow_filters() + """
<linearGradient id="skyK" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0A0624"/><stop offset="0.6" stop-color="#2A1260"/><stop offset="1" stop-color="#3D1F78"/></linearGradient>
<linearGradient id="kunBody" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#9FF3FF" stop-opacity="0.85"/><stop offset="0.35" stop-color="#6C8CFF" stop-opacity="0.8"/><stop offset="0.75" stop-color="#7A4BE0" stop-opacity="0.8"/><stop offset="1" stop-color="#FF8AD8" stop-opacity="0.7"/></linearGradient>
<linearGradient id="finG" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#C9A6FF" stop-opacity="0.85"/><stop offset="1" stop-color="#4FD8FF" stop-opacity="0.15"/></linearGradient>
<radialGradient id="orbG" cx="0.35" cy="0.3" r="0.75"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.45" stop-color="#FFE27A"/><stop offset="1" stop-color="#FF9A2E"/></radialGradient>
<linearGradient id="scaleG" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#9FF3FF"/><stop offset="0.35" stop-color="#C9A6FF"/><stop offset="0.7" stop-color="#FF8AD8"/><stop offset="1" stop-color="#FFE27A"/></linearGradient>
<radialGradient id="jupG" cx="0.4" cy="0.35" r="0.8"><stop offset="0" stop-color="#F1DFC0"/><stop offset="1" stop-color="#B4703F"/></radialGradient>
<radialGradient id="shadeK" cx="0.35" cy="0.3" r="0.8"><stop offset="0.55" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#0B0830" stop-opacity="0.6"/></radialGradient>
"""


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>', main_view()]
    RX = 1570
    body.append(text(RX + 4, 62, "A-E4 · 星鲲", 40, "#FFFFFF", 900))
    body.append(text(RX + 6, 98, "M2 原画 · 对应 M7 星鲲、M8 拾取物、F7 巡游、F11 药水、U17 横幅", 18, C["sub"], 600))
    body.append(anatomy(RX, 118, 808, 340))
    body.append(pickups(RX, 470, 808, 400))
    body.append(flow(RX, 882, 808, 316))
    body.append(fx_panel(RX, 1210, 808, 266))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs()}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / "A-E4_星鲲.png"
    render(build(), W, H, str(out))
    print(out)
