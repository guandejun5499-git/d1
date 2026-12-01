"""A-C3 对比稿：L6 星环支架改用 B 版传说语言（和 A-D4 定稿的传说部件一致）。
白金流线 + 背后日冕光轮 + 星座刻纹；柱腰悬日核 + 陀螺环（同反物质燃料舱）；硬光 C 形爪（同星翼尾翼）；柱顶棱镜（同曲率发动机）。
彩虹只出现在棱镜和光边上。其余版面沿用 a_c3_brackets.py。"""
import math, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import a_c3_brackets as Cb
from a_c3_brackets import pts, star4, ring_parts, LG, LG_L, LG_D
from common import *

_pad = Cb.pad
_defs = Cb.defs


def stars_line(A, nodes, col=LG_D, op=0.95):
    o = []
    for a, b in zip(nodes, nodes[1:]):
        pa, pb = A.P(*a), A.P(*b)
        o.append(f'<line x1="{pa[0]:.1f}" y1="{pa[1]:.1f}" x2="{pb[0]:.1f}" y2="{pb[1]:.1f}" stroke="{col}" stroke-width="1.3" opacity="{op*0.7:.2f}"/>')
    for k, n in enumerate(nodes):
        q = A.P(*n)
        o.append(star4(q[0], q[1], (0.14 if k % 2 else 0.09) * A.s, col, op))
    return "".join(o)


def corona(A, u, y, r0, r1, n=24, op=0.75):
    c = A.P(u, y)
    o = [f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r1*A.s*1.05:.1f}" fill="url(#sunDiskC)"/>',
         f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r0*A.s:.1f}" fill="none" stroke="{LG}" stroke-width="{max(2,0.07*A.s):.1f}" opacity="{op}"/>']
    for i in range(n):
        t = 2 * math.pi * i / n
        rr = r1 if i % 2 == 0 else (r0 + r1) / 2
        a = (c[0] + math.cos(t) * r0 * A.s * 1.05, c[1] + math.sin(t) * r0 * A.s * 1.05)
        b = (c[0] + math.cos(t) * rr * A.s, c[1] + math.sin(t) * rr * A.s)
        o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{LG}" stroke-width="{max(1.5,0.05*A.s):.1f}" stroke-linecap="round" opacity="{op}"/>')
    return "".join(o)


def arm6b(A, h, f, col, big=False):
    yt = h - f
    o = []
    ay = h - 1.1
    # 柱顶背后的日冕光轮（慢转）
    o.append(corona(A, 0, h + 0.4, 1.45, 2.2))
    # 地脚：白金圆台 + 金边 + 底部光边，正面刻星座
    o.append(A.r(-1.5, 0, 1.5, f, "url(#whiteBodyC)", f'rx="{0.3*A.s:.1f}" stroke="{LG}" stroke-width="2"'))
    o.append(A.r(-1.55, -0.04, 1.55, 0.05, LG_L, 'filter="url(#glowS)"'))
    # 立柱：下段 + 上段，中间断开悬日核
    gap0, gap1 = f + yt * 0.40, f + yt * 0.58
    o.append(A.poly([(-0.72, f), (0.72, f), (0.64, gap0), (-0.64, gap0)], "url(#whiteBodyC)", 'stroke="#B9C1D2" stroke-width="1.5"'))
    o.append(A.poly([(-0.62, gap1), (0.62, gap1), (0.52, h - 0.5), (-0.52, h - 0.5)], "url(#whiteBodyC)", 'stroke="#B9C1D2" stroke-width="1.5"'))
    o.append(stars_line(A, [(-0.4, f + 0.7), (0.1, f + 1.6), (-0.25, f + 2.5), (0.35, f + 3.2)]))
    o.append(stars_line(A, [(0.3, gap1 + 0.5), (-0.2, gap1 + 1.3), (0.25, gap1 + 2.0)]))
    for y in (gap0, gap1):
        o.append(A.r(-0.78, y - 0.14, 0.78, y + 0.14, "url(#goldBodyC)", f'stroke="{LG_D}" stroke-width="1"'))
    o.append(A.r(-0.18, gap0, 0.18, gap1, "url(#pillarC)"))
    cy = (gap0 + gap1) / 2
    c = A.P(0, cy)
    o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{1.0*A.s:.1f}" fill="{LG_L}" opacity="0.35" filter="url(#blur8)"/>')
    for rot in (0, 60, -60):  # 陀螺环（同反物质燃料舱）
        o.append(f'<ellipse cx="{c[0]:.1f}" cy="{c[1]:.1f}" rx="{1.2*A.s:.1f}" ry="{0.32*A.s:.1f}" fill="none" stroke="{LG}" stroke-width="{0.1*A.s:.1f}" transform="rotate({rot} {c[0]:.1f} {c[1]:.1f})"/>')
    o.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{0.5*A.s:.1f}" fill="url(#sunOrbC)"/>')
    # 白臂 + 金脊 + 底边光边 + 星座刻纹
    o.append(A.poly([(0, ay - 0.38), (3.4, ay - 0.27), (3.4, ay + 0.27), (0, ay + 0.42)], "url(#whiteBodyC)", 'stroke="#B9C1D2" stroke-width="1.5"'))
    o.append(A.poly([(0.4, ay + 0.4), (2.6, ay + 0.3), (0.9, ay + 0.95)], "url(#goldBodyC)", f'stroke="{LG_D}" stroke-width="1"'))
    o.append(A.r(0.4, ay - 0.4, 3.35, ay - 0.32, LG_L, 'filter="url(#glowS)"'))
    o.append(stars_line(A, [(0.7, ay + 0.05), (1.4, ay - 0.15), (2.1, ay + 0.1), (2.8, ay - 0.1)]))
    o.append(A.circ(0, ay, 0.6, "url(#goldBodyC)", f'stroke="{LG_D}" stroke-width="1.5"'))
    o.append(A.circ(0, ay, 0.25, LG_L))
    # 硬光 C 形爪（同星翼尾翼）：半透明金 + 金框 + 彩虹内边，两端星芒
    cc = A.P(4.35, ay)
    r_out, r_in = 1.05 * A.s, 0.62 * A.s
    toward = A.d
    ang = [math.radians(a) for a in range(40, 321, 8)]
    outer = [(cc[0] + toward * r_out * math.cos(t), cc[1] + r_out * math.sin(t)) for t in ang]
    inner = [(cc[0] + toward * r_in * math.cos(t), cc[1] + r_in * math.sin(t)) for t in reversed(ang)]
    o.append(f'<path d="M{pts(outer + inner)} Z" fill="url(#hardLightC)" stroke="{LG}" stroke-width="{0.08*A.s:.1f}" stroke-linejoin="round"/>')
    mid = [(cc[0] + toward * r_in * 1.1 * math.cos(t), cc[1] + r_in * 1.1 * math.sin(t)) for t in ang]
    o.append(f'<path d="M{pts(mid)}" fill="none" stroke="url(#rainbowH)" stroke-width="{0.05*A.s:.1f}" opacity="0.9"/>')
    for t in (ang[0], ang[-1]):
        q = (cc[0] + toward * (r_out + r_in) / 2 * math.cos(t), cc[1] + (r_out + r_in) / 2 * math.sin(t))
        o.append(star4(q[0], q[1], 0.28 * A.s, "#FFFFFF"))
        o.append(f'<circle cx="{q[0]:.1f}" cy="{q[1]:.1f}" r="{0.3*A.s:.1f}" fill="{LG_L}" opacity="0.45" filter="url(#blur8)"/>')
    # 柱顶棱镜（同曲率发动机），向上散一小束彩虹
    top = h - 0.5
    o.append(A.r(-0.7, top - 0.1, 0.7, top + 0.2, "url(#goldBodyC)", f'stroke="{LG_D}" stroke-width="1"'))
    for i, colr in enumerate(RAINBOW):
        u = (i - 3) / 3
        a, b = A.P(u * 0.12, top + 1.1), A.P(u * 0.75, top + 2.4)
        o.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{colr}" stroke-width="{0.12*A.s:.1f}" stroke-linecap="round" opacity="0.7"/>')
    o.append(A.poly([(-0.5, top + 0.2), (0.5, top + 0.2), (0, top + 1.15)], "#EAF6FF", 'stroke="#FFFFFF" stroke-width="2" opacity="0.92"'))
    q = A.P(0, top + 1.15)
    o.append(star4(q[0], q[1], 0.32 * A.s, "#FFFFFF"))
    return "".join(o)


def pad_b(cx, gy, s, half=8.0, level=1):
    if level != 6:
        return _pad(cx, gy, s, half, level)
    o = [_pad(cx, gy, s, half, 0)]
    y = gy - Cb.DECK * s
    o.append(f'<ellipse cx="{cx:.1f}" cy="{y:.1f}" rx="{(half-0.4)*s:.1f}" ry="{0.55*s:.1f}" fill="none" stroke="{LG}" stroke-width="{max(2,0.14*s):.1f}" filter="url(#glowS)"/>')
    for i in range(14):
        t = math.pi * (0.06 + 0.88 * i / 13)
        x, yy = cx + (half - 0.4) * s * math.cos(t), y + 0.55 * s * math.sin(t)
        o.append(star4(x, yy, max(4, 0.16 * s) * (1.3 if i % 3 == 0 else 0.8), "#FFFFFF", 0.95))
    return "".join(o)


def defs_b():
    return _defs() + f"""
<radialGradient id="sunDiskC" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="{LG_L}" stop-opacity="0.5"/><stop offset="0.6" stop-color="{LG}" stop-opacity="0.16"/><stop offset="1" stop-color="{LG}" stop-opacity="0"/></radialGradient>
<radialGradient id="sunOrbC" cx="0.42" cy="0.38" r="0.65"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.45" stop-color="{LG_L}"/><stop offset="0.8" stop-color="#FFB347"/><stop offset="1" stop-color="#FF7A1A"/></radialGradient>
<linearGradient id="pillarC" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{LG}" stop-opacity="0.2"/><stop offset="0.5" stop-color="#FFFFFF"/><stop offset="1" stop-color="{LG}" stop-opacity="0.2"/></linearGradient>
<linearGradient id="hardLightC" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{LG_L}" stop-opacity="0.6"/><stop offset="1" stop-color="{LG}" stop-opacity="0.22"/></linearGradient>
"""


Cb.ARMS[5] = arm6b
Cb.pad = pad_b
Cb.defs = defs_b
Cb.DETAIL[6] = dict(
    title="L6 · 星环支架", col="#FF9A2E", s=28, sub="B 版传说语言（同 A-D4 定稿传说件）· 臂高 13，连棱镜约 16 · 满级",
    notes=[("造型", ["白金流线立柱 + 细金环，柱身刻星座连线", "柱腰断开悬一颗日核，三道金色陀螺环绕着转",
                    "白臂金脊，上沿一条光边，臂上刻星座", "硬光 C 形爪：半透明金 + 金框 + 彩虹内边，两端星芒",
                    "柱顶一块棱镜向上散彩虹，背后日冕光轮慢转"]),
           ("对应", ["日核 + 陀螺环 = 反物质燃料舱；硬光爪 = 星翼尾翼", "棱镜 = 曲率发动机；日冕光轮 = 王冠鼻锥"]),
           ("台面", ["发射台外圈一道金环，环上点缀一圈星芒（只有 L6 有）"]),
           ("待机", ["光轮慢转，陀螺环绕日核转，星座逐颗点亮"]),
           ("接住", ["硬光爪合拢时星座连线一闪，棱镜向上射出一束彩虹", "金环冲击波从爪子向外扩散"]),
           ("做法", ["光轮用一张贴图（Decal / Beam），陀螺环 SpinFX", "彩虹只在棱镜和光边；配色 FFD050 · FFF4C2 · F4F6FB"])],
    swatch=["#FF9A2E", LG, LG_L, C["white"]])

if __name__ == "__main__":
    svg = Cb.build().replace(">M2 原画 · 对应 M6 支架", ">L6 B 版对比稿 · M2 原画 · 对应 M6 支架")
    out = pathlib.Path(__file__).resolve().parents[1] / "A-C3_发射台与回收支架_L6-B版.png"
    render(svg, Cb.W, Cb.H, str(out))
    print(out)
