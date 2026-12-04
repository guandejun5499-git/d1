"""M1 / S4 还原用贴图（12-01）：按 A-B4（六星）和 A-D4（第 4–5 档部件）定稿配色生成 PNG，输出到 art/textures/。
星球贴图是 2:1 等距柱状投影（给 SpecialMesh Sphere 的 TextureId 用），左右边用 feTurbulence stitchTiles 无缝。
其余是透明底贴花 / 粒子 / Beam 贴图。渲染用 Chrome 无头 + 透明背景。"""
import math, random, subprocess, pathlib

CHROME = r"C:/Program Files/Google/Chrome/Application/chrome.exe"
OUT = pathlib.Path(__file__).resolve().parents[1]
TMP = pathlib.Path(__file__).parent / "_tex.html"


def render(name, svg, w, h, transparent=True):
    html = (f'<!doctype html><html><head><meta charset="utf-8"><style>html,body{{margin:0;background:transparent}}svg{{display:block}}</style>'
            f'</head><body><svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{svg}</svg></body></html>')
    TMP.write_text(html, encoding="utf-8")
    out = OUT / f"{name}.png"
    args = [CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1", f"--window-size={w},{h}", f"--screenshot={out}", TMP.resolve().as_uri()]
    if transparent:
        args.insert(4, "--default-background-color=00000000")
    subprocess.run(args, check=True, capture_output=True)
    print(out.name, out.stat().st_size)


def noise(id_, freq, oct_, seed, op, color="#000"):
    """可无缝平铺的斑驳噪声层（灰度 → 指定颜色的透明度）。"""
    return (f'<filter id="{id_}" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="{freq}" numOctaves="{oct_}" seed="{seed}" stitchTiles="stitch"/>'
            f'<feColorMatrix type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 {op} 0"/></filter>')


def wavy_band(W, H, y0, y1, col, amp, freq, phase, op=1.0):
    """横向条带，上下边缘正弦起伏；左右无缝（周期整除宽度）。"""
    n = 128
    top = [(W * i / n, y0 + amp * math.sin(2 * math.pi * freq * i / n + phase)) for i in range(n + 1)]
    bot = [(W * i / n, y1 + amp * math.sin(2 * math.pi * freq * i / n + phase + 1.7)) for i in reversed(range(n + 1))]
    d = "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in top + bot) + " Z"
    return f'<path d="{d}" fill="{col}" opacity="{op}"/>'


def spot(cx, cy, rx, ry, cols, swirl=True):
    o = [f'<ellipse cx="{cx}" cy="{cy}" rx="{rx*1.25}" ry="{ry*1.35}" fill="{cols[0]}" opacity="0.5"/>',
         f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{cols[1]}"/>',
         f'<ellipse cx="{cx}" cy="{cy}" rx="{rx*0.62}" ry="{ry*0.6}" fill="{cols[2]}"/>']
    if swirl:
        pts = []
        for k in range(80):
            t = k / 79 * 3.2 * math.pi
            r = 0.1 + 0.85 * k / 79
            pts.append((cx + math.cos(t) * rx * r, cy + math.sin(t) * ry * r))
        o.append(f'<path d="M' + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts) + f'" fill="none" stroke="{cols[3]}" stroke-width="{ry*0.12:.1f}" opacity="0.7"/>')
    return "".join(o)


# ---------------------------------------------------------------- 星球（2048 × 1024）
W, H = 2048, 1024


def planet_mars():
    rng = random.Random(2)
    o = [noise("n1", "0.006 0.012", 5, 3, 0.55), noise("n2", "0.03", 3, 7, 0.35),
         f'<rect width="{W}" height="{H}" fill="#D9643A"/>']
    o.append(f'<rect width="{W}" height="{H}" filter="url(#n1)" fill="#000" opacity="0.6"/>')
    o.append(wavy_band(W, H, 470, 520, "#F0935F", 14, 3, 0.4, 0.55))
    # 大峡谷
    o.append(wavy_band(W, H, 540, 572, "#8E3220", 10, 4, 1.2, 0.9))
    o.append(wavy_band(W, H, 548, 562, "#5E1A10", 6, 5, 2.0, 0.8))
    for _ in range(70):
        x, y, r = rng.uniform(0, W), rng.uniform(150, 880), rng.uniform(6, 26)
        o.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r:.0f}" fill="#8E3220" opacity="0.55"/><circle cx="{x-r*0.2:.0f}" cy="{y-r*0.2:.0f}" r="{r*0.7:.0f}" fill="#F0935F" opacity="0.35"/>')
    o.append(f'<rect width="{W}" height="{H}" filter="url(#n2)" fill="#000" opacity="0.5"/>')
    # 极冠
    o.append(wavy_band(W, H, -40, 70, "#FFF4EE", 16, 6, 0, 1))
    o.append(wavy_band(W, H, 950, 1100, "#FFF4EE", 14, 5, 1, 1))
    return "".join(o)


def planet_jupiter():
    o = [noise("n1", "0.003 0.03", 4, 11, 0.4), f'<rect width="{W}" height="{H}" fill="#E9D4AE"/>']
    bands = [(0, 90, "#B98A63"), (130, 190, "#9A6A48"), (250, 300, "#F1DFC0"), (330, 400, "#C08A5E"), (430, 470, "#F5E6CA"),
             (500, 560, "#B4703F"), (600, 650, "#EAD5B0"), (690, 760, "#A96B45"), (800, 840, "#F1DFC0"), (880, 940, "#9A6A48"), (970, 1024, "#B98A63")]
    for i, (a, b, c) in enumerate(bands):
        o.append(wavy_band(W, H, a, b, c, 3.5, 5 + i % 4, i * 0.9, 0.95))
    # 条带边的小涡流
    rng = random.Random(5)
    for _ in range(40):
        x, y = rng.uniform(0, W), rng.choice([300, 470, 560, 650, 760])
        o.append(f'<ellipse cx="{x:.0f}" cy="{y + rng.uniform(-8, 8):.0f}" rx="{rng.uniform(16, 40):.0f}" ry="{rng.uniform(5, 10):.0f}" fill="#FFF4E0" opacity="0.45"/>')
    o.append(f'<rect width="{W}" height="{H}" filter="url(#n1)" fill="#000" opacity="0.5"/>')
    o.append(spot(1300, 640, 130, 62, ("#E8B48A", "#C4493A", "#E0705A", "#7A2418")))
    return "".join(o)


def planet_saturn():
    o = [noise("n1", "0.002 0.04", 3, 21, 0.25), f'<rect width="{W}" height="{H}" fill="#E6CF97"/>']
    for i, (a, b, c) in enumerate([(0, 120, "#C9A869"), (160, 220, "#B99A62"), (300, 360, "#EFE0B4"), (440, 470, "#C9A869"),
                                   (560, 600, "#EFE0B4"), (660, 720, "#C9A869"), (800, 860, "#B99A62"), (920, 1024, "#C9A869")]):
        o.append(wavy_band(W, H, a, b, c, 4, 4 + i % 3, i, 0.9))
    o.append(f'<rect width="{W}" height="{H}" filter="url(#n1)" fill="#000" opacity="0.5"/>')
    # 北极六边形（极区在贴图最上方会被压成一圈，这里画成一条青色细带）
    o.append(wavy_band(W, H, 30, 52, "#8AD5DC", 3, 6, 0, 0.5))
    return "".join(o)


def planet_uranus():
    o = [noise("n1", "0.002 0.03", 3, 31, 0.18), f'<rect width="{W}" height="{H}" fill="#9FE3E8"/>']
    for i, (a, b, c, op) in enumerate([(120, 200, "#8AD5DC", 0.7), (380, 430, "#B4EEF2", 0.6), (600, 660, "#8AD5DC", 0.6), (820, 900, "#8AD5DC", 0.7)]):
        o.append(wavy_band(W, H, a, b, c, 5, 3 + i, i, op))
    o.append(wavy_band(W, H, -20, 60, "#D6FBFF", 6, 4, 0, 0.8))
    o.append(f'<rect width="{W}" height="{H}" filter="url(#n1)" fill="#000" opacity="0.4"/>')
    return "".join(o)


def planet_neptune():
    rng = random.Random(9)
    o = [noise("n1", "0.003 0.03", 4, 41, 0.35), f'<rect width="{W}" height="{H}" fill="#2F5BD8"/>']
    for i, (a, b, c, op) in enumerate([(80, 160, "#2448B8", 0.8), (300, 360, "#3B6BE8", 0.7), (480, 520, "#2448B8", 0.6), (700, 760, "#3B6BE8", 0.7), (880, 960, "#2448B8", 0.8)]):
        o.append(wavy_band(W, H, a, b, c, 7, 4 + i, i, op))
    o.append(f'<rect width="{W}" height="{H}" filter="url(#n1)" fill="#000" opacity="0.5"/>')
    o.append(spot(820, 600, 120, 58, ("#7FA6FF", "#16246A", "#0E1850", "#3B6BE8")))
    for _ in range(14):  # 白色高云（拉长的亮条）
        x, y = rng.uniform(0, W), rng.uniform(250, 800)
        L = rng.uniform(60, 180)
        o.append(f'<path d="M{x:.0f},{y:.0f} q{L/2:.0f},-10 {L:.0f},0" fill="none" stroke="#DDE8FF" stroke-width="{rng.uniform(5, 12):.0f}" stroke-linecap="round" opacity="0.85"/>')
    o.append('<path d="M760,650 q60,22 140,0" fill="none" stroke="#DDE8FF" stroke-width="12" stroke-linecap="round"/>')
    return "".join(o)


# ---------------------------------------------------------------- 环（1024 方形透明，中心为星体）
def ring(name, bands):
    S = 1024
    o = []
    for r0, r1, col, op in bands:
        o.append(f'<circle cx="512" cy="512" r="{(r0 + r1) / 2 * 512:.1f}" fill="none" stroke="{col}" stroke-width="{(r1 - r0) * 512:.1f}" opacity="{op}"/>')
    render(name, "".join(o), S, S)


# ---------------------------------------------------------------- 护盾六边形纹（等距柱状，透明）
def hex_shield():
    o = []
    s = 64
    hgt = s * math.sqrt(3)
    for row in range(-1, int(H / hgt * 2) + 2):
        for col in range(-1, int(W / (s * 1.5)) + 2):
            cx = col * s * 1.5
            cy = row * hgt / 2 * 2 + (hgt / 2 if col % 2 else 0)
            pts = [(cx + s * math.cos(math.radians(60 * k)), cy + s * math.sin(math.radians(60 * k))) for k in range(6)]
            o.append('<path d="M' + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts) + ' Z" fill="none" stroke="#D2B4FF" stroke-width="7" opacity="0.95"/>')
    render("shield_hex", "".join(o), W, H)


# ---------------------------------------------------------------- 部件贴花
def corona():
    S = 512
    o = ['<defs><radialGradient id="g" cx="0.5" cy="0.5" r="0.5"><stop offset="0.28" stop-color="#FFF4C2" stop-opacity="0.9"/>'
         '<stop offset="0.5" stop-color="#FFD050" stop-opacity="0.35"/><stop offset="1" stop-color="#FF9A2E" stop-opacity="0"/></radialGradient></defs>',
         '<circle cx="256" cy="256" r="256" fill="url(#g)"/>']
    for k in range(24):
        a = math.radians(k * 15)
        L = 250 if k % 2 == 0 else 190
        w = 6 if k % 2 == 0 else 3
        o.append(f'<line x1="{256 + math.cos(a) * 120:.1f}" y1="{256 + math.sin(a) * 120:.1f}" x2="{256 + math.cos(a) * L:.1f}" y2="{256 + math.sin(a) * L:.1f}" stroke="#FFE88C" stroke-width="{w}" stroke-linecap="round" opacity="0.85"/>')
    o.append('<circle cx="256" cy="256" r="150" fill="none" stroke="#FFD050" stroke-width="5" opacity="0.8"/>')
    render("fx_corona", "".join(o), S, S)


def constellation():
    S = 512
    rng = random.Random(12)
    o = []
    groups = [[(60, 80), (130, 60), (190, 120), (160, 190)], [(300, 70), (380, 110), (450, 60)], [(70, 300), (140, 360), (110, 440), (200, 470)],
              [(280, 280), (350, 330), (420, 300), (470, 380), (400, 450)], [(230, 200), (280, 240)]]
    for g in groups:
        o.append('<path d="M' + " L".join(f"{x},{y}" for x, y in g) + '" fill="none" stroke="#FFD050" stroke-width="4" opacity="0.95"/>')
        for x, y in g:
            o.append(f'<circle cx="{x}" cy="{y}" r="9" fill="#FFF4C2"/><circle cx="{x}" cy="{y}" r="16" fill="#FFF4C2" opacity="0.3"/>')
    for _ in range(30):
        o.append(f'<circle cx="{rng.uniform(0, S):.0f}" cy="{rng.uniform(0, S):.0f}" r="{rng.uniform(2, 4):.1f}" fill="#FFE88C" opacity="0.8"/>')
    render("fx_constellation", "".join(o), S, S)


def epic_stripe():
    S = 512
    o = []
    for k in range(-2, 6):
        x = k * 130
        o.append(f'<path d="M{x},512 L{x+60},512 L{x+300},0 L{x+240},0 Z" fill="#A45CFF" opacity="0.95"/>')
        o.append(f'<path d="M{x+64},512 L{x+76},512 L{x+316},0 L{x+304},0 Z" fill="#E05CFF" opacity="0.9"/>')
    render("fx_epic_stripe", "".join(o), S, S)


def honeycomb():
    S = 512
    o = ['<rect width="512" height="512" fill="#1A0E3A"/>']
    s = 30
    hgt = s * math.sqrt(3)
    for row in range(-1, 12):
        for col in range(-1, 14):
            cx = col * s * 1.5
            cy = row * hgt + (hgt / 2 if col % 2 else 0)
            pts = [(cx + s * 0.86 * math.cos(math.radians(60 * k)), cy + s * 0.86 * math.sin(math.radians(60 * k))) for k in range(6)]
            o.append('<path d="M' + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts) + ' Z" fill="#E05CFF" opacity="0.85"/>')
            o.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{s*0.35:.1f}" fill="#FFE6FF" opacity="0.7"/>')
    render("fx_honeycomb", "".join(o), S, S, transparent=False)


def hexwing():
    """星翼：半透明六边形光翼 + 金框 + 星座连线 + 彩虹内边 + 翼尖星芒（贴在透明薄板两面）。"""
    S = 512
    pts = [(256 + 236 * math.cos(math.radians(60 * k + 30)), 256 + 236 * math.sin(math.radians(60 * k + 30))) for k in range(6)]
    d = "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts) + " Z"
    cols = ["#FF5E7A", "#FFB33D", "#FFE45C", "#3BD85C", "#2FD3C8", "#4F8BFF", "#A46BFF"]
    o = ['<defs><linearGradient id="rb" x1="0" y1="0" x2="1" y2="1">' + "".join(f'<stop offset="{i/6:.3f}" stop-color="{c}"/>' for i, c in enumerate(cols)) + '</linearGradient>'
         '<radialGradient id="gl" cx="0.4" cy="0.35" r="0.8"><stop offset="0" stop-color="#FFF8DC" stop-opacity="0.75"/><stop offset="1" stop-color="#E8C88A" stop-opacity="0.35"/></radialGradient></defs>',
         f'<path d="{d}" fill="url(#gl)"/>', f'<path d="{d}" fill="none" stroke="url(#rb)" stroke-width="30" opacity="0.8" transform="translate(256 256) scale(0.88) translate(-256 -256)"/>',
         f'<path d="{d}" fill="none" stroke="#FFD050" stroke-width="22" stroke-linejoin="round"/>']
    g = [(150, 200), (220, 160), (290, 230), (350, 190), (330, 310), (240, 340), (180, 300)]
    o.append('<path d="M' + " L".join(f"{x},{y}" for x, y in g) + '" fill="none" stroke="#B8862A" stroke-width="5"/>')
    for x, y in g:
        o.append(f'<circle cx="{x}" cy="{y}" r="9" fill="#FFF4C2"/>')
    for x, y in (pts[0], pts[5]):
        o.append(f'<path d="M{x},{y-40} L{x+9},{y-9} L{x+40},{y} L{x+9},{y+9} L{x},{y+40} L{x-9},{y+9} L{x-40},{y} L{x-9},{y-9} Z" fill="#FFFFFF"/>')
    render("fx_hexwing", "".join(o), S, S)


def swirl(name, cols):
    S = 512
    o = [f'<circle cx="256" cy="256" r="240" fill="{cols[0]}" opacity="0.0"/>']
    for arm in range(2):
        pts = []
        for k in range(120):
            t = k / 119 * 4 * math.pi + arm * math.pi
            r = 10 + 230 * k / 119
            pts.append((256 + math.cos(t) * r, 256 + math.sin(t) * r))
        o.append('<path d="M' + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts) + f'" fill="none" stroke="{cols[1]}" stroke-width="26" stroke-linecap="round" opacity="0.85"/>')
        o.append('<path d="M' + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts) + f'" fill="none" stroke="{cols[2]}" stroke-width="8" stroke-linecap="round" opacity="0.9"/>')
    render(name, "".join(o), S, S)


def sparkle():
    S = 128
    render("fx_sparkle", '<defs><radialGradient id="g"><stop offset="0" stop-color="#fff"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs>'
           '<circle cx="64" cy="64" r="30" fill="url(#g)"/><path d="M64,2 L70,58 L126,64 L70,70 L64,126 L58,70 L2,64 L58,58 Z" fill="#FFFFFF"/>', S, S)


def snowflake():
    S = 128
    o = []
    for k in range(6):
        a = math.radians(k * 60)
        x, y = 64 + math.cos(a) * 54, 64 + math.sin(a) * 54
        o.append(f'<line x1="64" y1="64" x2="{x:.1f}" y2="{y:.1f}" stroke="#FFFFFF" stroke-width="8" stroke-linecap="round"/>')
        for f_ in (0.55,):
            bx, by = 64 + math.cos(a) * 54 * f_, 64 + math.sin(a) * 54 * f_
            for s in (-1, 1):
                b = a + s * math.radians(45)
                o.append(f'<line x1="{bx:.1f}" y1="{by:.1f}" x2="{bx+math.cos(b)*18:.1f}" y2="{by+math.sin(b)*18:.1f}" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round"/>')
    render("fx_snowflake", "".join(o), S, S)


def streak():
    render("fx_streak", '<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#fff" stop-opacity="0"/><stop offset="0.7" stop-color="#fff" stop-opacity="0.9"/>'
           '<stop offset="1" stop-color="#fff"/></linearGradient><linearGradient id="v" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity="0"/>'
           '<stop offset="0.5" stop-color="#fff"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient><mask id="m"><rect width="256" height="64" fill="url(#v)"/></mask></defs>'
           '<rect width="256" height="64" fill="url(#g)" mask="url(#m)"/>', 256, 64)


def rainbow_beam():
    cols = ["#FF5E7A", "#FFB33D", "#FFE45C", "#3BD85C", "#2FD3C8", "#4F8BFF", "#A46BFF"]
    o = []
    for i, c in enumerate(cols):
        o.append(f'<rect x="{i*256/7:.1f}" y="0" width="{256/7+1:.1f}" height="256" fill="{c}"/>')
    o.append('<defs><linearGradient id="f" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.0"/></linearGradient></defs>')
    render("fx_rainbow", "".join(o), 256, 256, transparent=False)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, f in (("planet_mars", planet_mars), ("planet_jupiter", planet_jupiter), ("planet_saturn", planet_saturn),
                    ("planet_uranus", planet_uranus), ("planet_neptune", planet_neptune)):
        render(name, f(), W, H, transparent=False)
    ring("ring_saturn", [(0.42, 0.56, "#B99A62", 0.85), (0.56, 0.60, "#2A2010", 0.15), (0.60, 0.80, "#EFE0B4", 0.95), (0.80, 0.83, "#2A2010", 0.1),
                         (0.83, 0.97, "#C9A869", 0.85)])
    ring("ring_uranus", [(0.80, 0.83, "#E2FCFF", 0.9), (0.88, 0.90, "#E2FCFF", 0.6), (0.95, 0.965, "#D6FBFF", 0.5)])
    hex_shield()
    corona()
    constellation()
    epic_stripe()
    honeycomb()
    hexwing()
    swirl("fx_swirl_red", ("#C4493A", "#E0705A", "#FFD0C0"))
    swirl("fx_swirl_dark", ("#16246A", "#2A3C9A", "#DDE8FF"))
    sparkle()
    snowflake()
    streak()
    rainbow_beam()
    TMP.unlink()


if __name__ == "__main__":
    main()
