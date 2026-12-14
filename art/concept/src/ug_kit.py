"""U-G 火箭套装 UI 草图的公用件（12-10）：9 套 + 限定的整箭图（取 A-G6 同一批画法）、三种变体（原版 / 闪光 / 超级闪光，
画法同 M-G3）、三种状态（已拥有 / 没点亮 / 锁定），以及图鉴卡。控件取 ui_kit（A-F1 系列同一套）。"""
import random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import a_d4_parts_final as F4  # noqa: E402  先导入（和 A-G6 一致）
import a_g1_sets as G1  # noqa: E402
import g_kit as K  # noqa: E402
import a_g6_overview as G6  # noqa: E402
import m_g3_shiny as M3  # noqa: E402
from a_d4_parts import nid  # noqa: E402
from ui_kit import *  # noqa: E402,F401
from ui_kit import defs_ui, SIL_FILTER, T, rlabel, lock_icon  # noqa: E402
from common import RAINBOW  # noqa: E402

OUT_DIR = G1.OUT_DIR
TIER = {lvl: (en, cn, cols, tc, inner) for lvl, en, cn, cols, tc, inner in G6.TIERS}

_ST = G6.sets_by_tier()
_P = {name: (fam, fn) for lvl, items in _ST.items() for fam, fn, name, *_ in items}
# (key, 卡上名字, 短名, 品级, 解锁星, 家族, 画法)
ORIG = [
    ("adv", "全高级", "高级", 2, None, "t", G6.rocket_t(2)),
    ("elite", "全精英", "精英", 3, None, "t", G6.rocket_t(3)),
    ("epic", "全史诗", "史诗", 4, None, "d4", lambda cx, gy, s: F4.rocket_final(cx, gy, s, 4)),
    ("leg", "全传说", "传说", 5, None, "d4", lambda cx, gy, s: F4.rocket_final(cx, gy, s, 5)),
]
PLANET = [
    ("mars", "火星 · 赤沙", "赤沙", 3, "火星", *_P["火星 · 赤沙"]),
    ("jupiter", "木星 · 风暴", "风暴", 4, "木星", *_P["木星 · 风暴"]),
    ("saturn", "土星 · 星环", "星环", 5, "土星", *_P["土星 · 星环"]),
    ("uranus", "天王星 · 冰晶", "冰晶", 6, "天王星", *_P["天王星 · 冰晶"]),
    ("neptune", "海王星 · 深渊", "深渊", 6, "海王星", *_P["海王星 · 深渊"]),
]
KUN = ("kun", "星鲲号", "星鲲", 0, None, *_P["星鲲号"])
ALL = {s[0]: s for s in ORIG + PLANET + [KUN]}
VAR_NAME = {"normal": "", "shiny": "闪光", "super": "超级闪光"}
VAR_TAG = {"shiny": "SHINY", "super": "SUPER SHINY"}

_SHARED = ("goldify", "silver", "toWhite", "rainbowH", "blur8", "blur30", "silF", "goldTag")


def _scoped(fam, svg):
    out = G6.scoped(fam, svg)
    for k in _SHARED:
        out = out.replace(f"url(#{fam}_{k})", f"url(#{k})")
    return out


def rocket(key, cx, gy, s, var="normal", state="own", flame=True):
    """整箭图：var = normal / shiny / super；state = own / dim（没点亮：剪影）/ lock（锁定：更暗的剪影）"""
    _, _, _, _, _, fam, fn = ALL[key]
    body = _scoped(fam, fn(cx, gy, s))
    if state != "own":
        op = 0.85 if state == "dim" else 0.45
        return f'<g filter="url(#silF)" opacity="{op}">{body}</g>'
    if var == "normal":
        return body
    cy = gy - 7.4 * s
    if var == "shiny":
        return (f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{6.5*s:.1f}" fill="#FFC531" opacity="0.18" filter="url(#blur30)"/>'
                f'<g filter="url(#goldify)">{body}</g>' + M3.sparkles(cx, cy, 4.2 * s, 6.5 * s, 6, 3, ("#FFFFFF", "#FFF1B0", "#FFD84A"), min(1.0, s / 12)))
    mid = nid("ugm")
    mask = (f'<mask id="{mid}" maskUnits="userSpaceOnUse" x="{cx-20*s:.1f}" y="{gy-24*s:.1f}" width="{40*s:.1f}" height="{34*s:.1f}">'
            f'<g filter="url(#toWhite)">{body}</g></mask>')
    bands = M3.rainbow_bands(cx, gy, s)
    return (mask + f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{6.8*s:.1f}" fill="#A46BFF" opacity="0.2" filter="url(#blur30)"/>'
            f'<g filter="url(#silver)">{body}</g><g mask="url(#{mid})" style="mix-blend-mode:color" opacity="0.72">{bands}</g>'
            + M3.sparkles(cx, cy, 4.6 * s, 6.8 * s, 7, 9, ("#FFFFFF", "#9FF3FF", "#FF9AD6", "#FFE45C"), min(1.0, s / 12)))


def tier_frame_col(lvl):
    return TIER[lvl][3]


def card(x, y, w, h, key, var="normal", state="own", sub=None, name=True, selected=False, label=None, en=False):
    """图鉴卡：卡框 = 品级色（神话 / 传说 / 限定另有内圈渐变）；闪光加金光 + 金内圈 + 角标，超级闪光加彩虹光 + 彩虹内圈 + 角标。
    state：own 彩色整箭 / dim 剪影 + 条件文字（sub）/ lock 虚线框 + 更暗剪影 + 锁 + 「到达 XX」"""
    _, cname, short_, lvl, planet, _, _ = ALL[key]
    en, cn, cols, tc, inner = TIER[lvl]
    o = []
    r = 14
    if state == "own" and var == "shiny":
        o.append(f'<rect x="{x-5:.1f}" y="{y-5:.1f}" width="{w+10:.1f}" height="{h+10:.1f}" rx="{r+5}" fill="none" stroke="#FFD84A" stroke-width="9" opacity="0.45" filter="url(#blur8)"/>')
    elif state == "own" and var == "super":
        o.append(f'<rect x="{x-5:.1f}" y="{y-5:.1f}" width="{w+10:.1f}" height="{h+10:.1f}" rx="{r+5}" fill="none" stroke="url(#rainbowH)" stroke-width="10" opacity="0.6" filter="url(#blur8)"/>')
    if selected:
        o.append(f'<rect x="{x-7:.1f}" y="{y-7:.1f}" width="{w+14:.1f}" height="{h+14:.1f}" rx="{r+7}" fill="none" stroke="#7CF29A" stroke-width="5"/>')
    gid = nid("cg")
    stops = "".join(f'<stop offset="{i/(len(cols)-1):.2f}" stop-color="{c}"/>' for i, c in enumerate(cols))
    o.append(f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1">{stops}</linearGradient>')
    if state == "own":
        o.append(f'<rect x="{x:.1f}" y="{y+4:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r}" fill="#16162A"/>')
        o.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r}" fill="url(#{gid})" stroke="#16162A" stroke-width="4"/>')
        o.append(f'<rect x="{x+7:.1f}" y="{y+7:.1f}" width="{w-14:.1f}" height="{h-40:.1f}" rx="{r-5}" fill="#120F30" opacity="0.72"/>')
        if inner:
            o.append(f'<rect x="{x+4:.1f}" y="{y+4:.1f}" width="{w-8:.1f}" height="{h-8:.1f}" rx="{r-3}" fill="none" stroke="url(#k_{inner})" stroke-width="3"/>')
        if var != "normal":
            o.append(f'<rect x="{x+9:.1f}" y="{y+9:.1f}" width="{w-18:.1f}" height="{h-44:.1f}" rx="{r-6}" fill="none" '
                     f'stroke="{"#FFE98A" if var == "shiny" else "url(#rainbowH)"}" stroke-width="2.5"/>')
    else:
        dash = ' stroke-dasharray="7 6"' if state == "lock" else ""
        o.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r}" fill="#141836" stroke="{tc}" stroke-opacity="{0.6 if state == "dim" else 0.35}" stroke-width="2.5"{dash}/>')
    # 整箭
    ah = h - (46 if name else 14)
    s = ah / 23.5
    cid = nid("cc")
    o.append(f'<clipPath id="{cid}"><rect x="{x+6:.1f}" y="{y+6:.1f}" width="{w-12:.1f}" height="{ah:.1f}" rx="{r-5}"/></clipPath>')
    o.append(f'<g clip-path="url(#{cid})">{rocket(key, x + w / 2, y + 8 + 17.2 * s, s, var, state)}</g>')
    if state == "lock":
        o.append(lock_icon(x + w / 2, y + ah * 0.48, w / 110))
    if name:
        label = label or (short_ + ("" if var == "normal" else f" · {VAR_NAME[var]}"))  # 12-11 版式：可传英文名
        if state == "own":
            o.append(rlabel(x + w / 2, y + h - 14, label, max(13, int(w / 9.5))))
        else:
            o.append(T(x + w / 2, y + h - 30, sub or ("???" if state == "dim" else f"到达{planet or ''}"), max(11, int(w / 13)), "#A5ADD6" if state == "dim" else "#6E76A8", 800, "middle"))
            o.append(T(x + w / 2, y + h - 11, label, max(11, int(w / 13)), "#5E66A0", 800, "middle"))
    if state == "own" and var != "normal":
        lab = "SUPER" if (en and w < 110 and var == "super") else VAR_TAG[var]  # 小卡放不下 SUPER SHINY 时只写 SUPER
        tw = 10 + 7.2 * len(lab)
        fill = "url(#goldTag)" if var == "shiny" else "url(#rainbowH)"
        o.append(pill(x + w - tw - 6, y - 10, tw, 20, fill, "#16162A", 2.5) + T(x + w - tw / 2 - 6, y + 4.5, lab, 11, "#3A2008", 900, "middle"))
    return "".join(o)


def defs(fams=("t", "d4", "g1", "g4", "g5")):
    d = {"t": G6.T_DEFS, "d4": F4.A.defs(), "g1": G1.defs(), "g4": G1.defs() + G6.G4.defs_g4(), "g5": G1.defs() + G6.G5.defs_g5()}
    out = defs_ui() + SIL_FILTER + M3.defs()
    out += G6.scoped("k", K.defs_common())
    out += "".join(G6.scoped(f, d[f]) for f in fams)
    return out


def stars_bg(W, H, n=160, seed=7):
    rng = random.Random(seed)
    return "".join(f'<circle cx="{rng.uniform(0,W):.1f}" cy="{rng.uniform(0,H):.1f}" r="{rng.choice([0.8,1.1,1.5,2])}" fill="#FFFFFF" opacity="{rng.uniform(0.15,0.6):.2f}"/>' for _ in range(n))


def header(W, code, title, sub, right):
    from common import C, text
    full = f"{code} · {title}"
    tw = 32 + sum(42 if ord(ch) > 127 else 25 for ch in full) + 24
    return (text(32, 64, full, 42, "#FFFFFF", 900)
            + pill(tw, 30, 110, 44, "#FFFFFF", None, 0, 1)
            + text(tw + 55, 61, "草图", 24, "#17133C", 900, "middle")
            + text(32, 104, sub, 19, "#DCD8FF", 700) + text(W - 32, 60, right, 17, C["sub"], 600, "end"))


def note(x, y, lines, col="#DCD8FF", size=16, gap=25):
    from common import text
    o = []
    for i, l in enumerate(lines):
        if l.startswith("•"):
            o.append(f'<circle cx="{x+5}" cy="{y+i*gap-6}" r="4" fill="#7CF29A"/>' + text(x + 16, y + i * gap, l[1:].strip(), size, col, 600))
        else:
            o.append(text(x, y + i * gap, l, size, col, 600))
    return "".join(o)
