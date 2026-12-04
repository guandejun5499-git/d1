"""原画生成公用工具：SVG 片段、渲染到 PNG。"""
import math, os, random, subprocess, pathlib

CHROME = r"C:/Program Files/Google/Chrome/Application/chrome.exe"
FONT = "'Microsoft YaHei UI','Microsoft YaHei','PingFang SC',sans-serif"

C = dict(
    white="#F4F6FB", graphite="#2E3247", graphite2="#3A3F5A", graphite3="#4A5070",
    orange="#FF7A1A", yellow="#FFC93C", green="#3BD85C", cyan="#4FD8FF", teal="#2FD3C8",
    basic="#B8C2D1", adv="#2F8CFF", elite="#FFC53D", epic="#A45CFF", legend="#FF9A2E",
    shield="#A46BFF", shieldL="#C9A6FF", text="#EDEBFF", sub="#AFA8D8", panel="#1A1640",
)
RAINBOW = ["#FF5E7A", "#FFB33D", "#FFE45C", "#3BD85C", "#2FD3C8", "#4F8BFF", "#A46BFF"]


def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def text(x, y, s, size=24, fill=C["text"], weight=700, anchor="start", extra=""):
    return (f'<text x="{x:.1f}" y="{y:.1f}" font-family="{FONT}" font-size="{size}" '
            f'font-weight="{weight}" fill="{fill}" text-anchor="{anchor}" {extra}>{esc(s)}</text>')


def stars(w, h, n, seed=1, ymax=None):
    rng = random.Random(seed)
    out = []
    for _ in range(n):
        x, y = rng.uniform(0, w), rng.uniform(0, ymax or h)
        r = rng.choice([0.8, 1.0, 1.2, 1.6, 2.2])
        o = rng.uniform(0.35, 0.95)
        out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="#FFFFFF" opacity="{o:.2f}"/>')
    return "".join(out)


def glow_filters():
    return """
<filter id="glow" x="-60%" y="-60%" width="220%" height="220%">
  <feGaussianBlur stdDeviation="10" result="b"/>
  <feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge>
</filter>
<filter id="glowS" x="-60%" y="-60%" width="220%" height="220%">
  <feGaussianBlur stdDeviation="4" result="b"/>
  <feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge>
</filter>
<filter id="blur30" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="30"/></filter>
<filter id="blur8" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="8"/></filter>
<filter id="blur3" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="3"/></filter>
<linearGradient id="rainbowH" x1="0" y1="0" x2="1" y2="0">
""" + "".join(f'<stop offset="{i/(len(RAINBOW)-1):.3f}" stop-color="{c}"/>' for i, c in enumerate(RAINBOW)) + """
</linearGradient>
<linearGradient id="rainbowV" x1="0" y1="1" x2="0" y2="0">
""" + "".join(f'<stop offset="{i/(len(RAINBOW)-1):.3f}" stop-color="{c}"/>' for i, c in enumerate(RAINBOW)) + """
</linearGradient>
"""


def pill(x, y, w, h, fill, stroke=None, sw=2, op=1.0, r=None):
    r = h / 2 if r is None else r
    s = f' stroke="{stroke}" stroke-width="{sw}"' if stroke else ""
    return f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r:.1f}" fill="{fill}" opacity="{op}"{s}/>'


def panel(x, y, w, h, title=None, r=22):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="#16123A" opacity="0.82" stroke="#5B4FA8" stroke-width="2"/>']
    if title:
        out.append(text(x + 24, y + 42, title, 26, C["text"], 800))
    return "".join(out)


def lock_icon(cx, cy, s=1.0, fill="#F2EAFF"):
    w, h = 26 * s, 20 * s
    return (f'<path d="M{cx-8*s:.1f},{cy-h/2+1:.1f} v{-7*s:.1f} a{8*s:.1f},{8*s:.1f} 0 0 1 {16*s:.1f},0 v{7*s:.1f}" '
            f'fill="none" stroke="{fill}" stroke-width="{4*s:.1f}" stroke-linecap="round"/>'
            f'<rect x="{cx-w/2:.1f}" y="{cy-h/2:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{4*s:.1f}" fill="{fill}"/>'
            f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{3*s:.1f}" fill="#4B2C8A"/>')


def render(svg, w, h, out_png):
    html_path = pathlib.Path(out_png).with_suffix(".html")
    src_dir = pathlib.Path(__file__).parent
    html_path = src_dir / (pathlib.Path(out_png).stem + ".html")
    html = (f'<!doctype html><html><head><meta charset="utf-8"><style>html,body{{margin:0;padding:0;background:#000;}}'
            f'svg{{display:block}}</style></head><body>{svg}</body></html>')
    html_path.write_text(html, encoding="utf-8")
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    f"--window-size={w},{h}", f"--screenshot={out_png}", html_path.resolve().as_uri()],
                   check=True, capture_output=True)
    return out_png
