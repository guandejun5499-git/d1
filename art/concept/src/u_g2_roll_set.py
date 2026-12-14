"""U-G2 Roll 台「选择要追的套装」草图（12-10，A / B 两版）。规则：D1_星球套装方案 v0.3 1.3 节——选一套，掉落只出这一套；
不选就不掉套装件；只显示已解锁的套装；每套显示 4 件收集进度。示例玩家：已到木星（赤沙 2 / 4、风暴 0 / 4）。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ug_kit import *  # noqa: E402,F403
from ug_kit import ALL, TIER, rocket, defs, stars_bg, header, note, OUT_DIR  # noqa: E402
from common import text, render, C  # noqa: E402

W, H = 2400, 1090
SLOTS = ("nose", "tank", "engine", "fins")
SLOT_CN = {"nose": "鼻锥", "tank": "燃料舱", "engine": "发动机", "fins": "尾翼"}
OWN = {"mars": {"nose", "engine"}, "jupiter": set()}


def slot_glyph(slot, cx, cy, s, col, owned):
    """部位小图标：有 = 品级色实心 + 绿勾；没有 = 深色空心虚线"""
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
    o = [f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round"'
         f'{"" if owned else " stroke-dasharray=\"4 3\""}/>']
    if owned:
        o.append(f'<circle cx="{cx+13*k:.1f}" cy="{cy+12*k:.1f}" r="{7*k:.1f}" fill="#2FD36B" stroke="#16162A" stroke-width="2.5"/>'
                 f'<path d="M{cx+9.5*k:.1f},{cy+12*k:.1f} l{2.6*k:.1f},{2.8*k:.1f} l{4.6*k:.1f},{-5.4*k:.1f}" fill="none" stroke="#FFFFFF" stroke-width="2.6" stroke-linecap="round"/>')
    return "".join(o)


def slot_row(x, cy, key, s=40, gap=56, labels=False):
    col = TIER[ALL[key][3]][3]
    o = []
    for i, sl in enumerate(SLOTS):
        cx = x + i * gap
        o.append(slot_glyph(sl, cx, cy, s, col, sl in OWN.get(key, set())))
        if labels:
            o.append(T(cx, cy + s * 0.75, SLOT_CN[sl], 12, "#8C93C8", 700, "middle"))
    return "".join(o)


# ---------------------------------------------------------------- A 版：Roll 台旁世界内面板
def version_a(x, y, w, h):
    o = [text(x, y, "A 版 · Roll 台旁的世界内面板（SurfaceGui，走近点选）", 24, "#FFFFFF", 900),
         text(x, y + 30, "立在 Roll 台左侧，和概率牌同一排；点一行就换追的套装，不弹窗", 16, C["sub"], 700)]
    py = y + 56
    o.append(f'<rect x="{x}" y="{py}" width="{w}" height="{h-56}" rx="22" fill="#0B0A22" stroke="#2A2560" stroke-width="2"/>')
    # 背景：Roll 台示意（灰白模）
    bx, by = x + w - 250, py + h - 160
    o.append(f'<rect x="{bx-150}" y="{by}" width="360" height="70" rx="14" fill="#1E2250" stroke="#3B4090" stroke-width="2"/>'
             + text(bx + 30, by + 44, "Roll 台（示意）", 18, "#6E76A8", 800, "middle"))
    # 面板
    px, pw, ph = x + 40, 660, 560
    pyy = py + 40
    o.append(glass(px, pyy, pw, ph, "追套装", "只掉你选的这一套", close=False))
    ry = pyy + 82
    for key, sel in (("mars", True), ("jupiter", False)):
        _, cname, short_, lvl, planet, _, _ = ALL[key]
        en, cn, cols, tc, inner = TIER[lvl]
        rh = 150
        if sel:
            o.append(f'<rect x="{px+16}" y="{ry-4}" width="{pw-32}" height="{rh+8}" rx="18" fill="none" stroke="#7CF29A" stroke-width="4"/>')
        o.append(row(px + 20, ry, pw - 40, rh, 16, tc))
        o.append(f'<rect x="{px+30}" y="{ry+10}" width="110" height="{rh-20}" rx="12" fill="#120F30"/>')
        cid = nid("rc")
        s = (rh - 24) / 23.5
        o.append(f'<clipPath id="{cid}"><rect x="{px+30}" y="{ry+10}" width="110" height="{rh-20}" rx="12"/></clipPath>'
                 f'<g clip-path="url(#{cid})">{rocket(key, px + 85, ry + 12 + 17.2 * s, s)}</g>')
        o.append(rlabel(px + 160, ry + 42, cname, 26, anchor="start"))
        o.append(tag(px + 160 + 28 * len(cname) * 0.86, ry + 20, f"{cn} {en}", tc, 12))
        n = len(OWN.get(key, set()))
        o.append(slot_row(px + 180, ry + 95, key, 38, 56, labels=True))
        o.append(rlabel(px + 430, ry + 104, f"{n} / 4", 26, "#7CF29A" if n else "#FFFFFF"))
        if sel:
            o.append(button(px + pw - 160, ry + rh / 2 - 26, 120, 52, "追踪中", "emerald"))
        else:
            o.append(button(px + pw - 160, ry + rh / 2 - 26, 120, 52, "追这套", "blue"))
        ry += rh + 22
    # 不追
    o.append(row(px + 20, ry, pw - 40, 64, 16))
    o.append(T(px + 44, ry + 40, "不追（不掉套装件，只出普通部件）", 18, "#A5ADD6", 800))
    o.append(button(px + pw - 160, ry + 8, 120, 48, "选这个", "slate"))
    ry += 86
    o.append(T(px + 30, ry + 6, "🔒 到达土星解锁下一套", 17, "#6E76A8", 800))
    # 说明
    nx = px + pw + 40
    o.append(note(nx, pyy + 30, [
        "A 版要点",
        "• 一行一套：整箭小图、名字、品级、",
        "  4 个部位格（有的亮 + 绿勾）、n / 4",
        "• 按钮就是选择：「追这套」/「追踪中」",
        "• 只列已解锁的；下一套只露一行",
        "  「到达土星解锁」，不剧透外观",
        "• 「不追」放最下面，默认选中",
        "  （新玩家到火星前看不到这块面板）",
        "",
        "好处：和概率牌一起看，",
        "Roll 的时候不用开任何窗口",
        "风险：套装多了（5 套）面板",
        "会变高，要做成两列",
    ], size=17, gap=28))
    return "".join(o)


# ---------------------------------------------------------------- B 版：屏幕弹窗 + HUD 胶囊
def version_b(x, y, w, h):
    o = [text(x, y, "B 版 · Roll 按钮旁的胶囊 + 屏幕弹窗（大卡）", 24, "#FFFFFF", 900),
         text(x, y + 30, "HUD 上常驻一个小胶囊显示正在追的套装；点开换套，选好自动关", 16, C["sub"], 700)]
    py = y + 56
    o.append(f'<rect x="{x}" y="{py}" width="{w}" height="{h-56}" rx="22" fill="#0B0A22" stroke="#2A2560" stroke-width="2"/>')
    # HUD 底部：Roll 按钮 + 胶囊
    hy = py + h - 150
    o.append(button(x + w / 2 - 110, hy, 220, 78, "ROLL", "ember", size=36))
    cx0 = x + w / 2 + 140
    o.append(f'<rect x="{cx0}" y="{hy+12}" width="250" height="56" rx="28" fill="#1D2350" stroke="#16162A" stroke-width="4"/>')
    o.append(slot_row(cx0 + 30, hy + 40, "mars", 26, 30))
    o.append(rlabel(cx0 + 180, hy + 49, "赤沙 2/4", 20, "#FFE27A"))
    o.append(T(cx0 + 125, hy + 98, "↑ 点胶囊打开上面的弹窗", 15, "#8C93C8", 700, "middle"))
    # 弹窗
    px, pw, ph = x + 40, w - 80, 590
    pyy = py + 30
    o.append(glass(px, pyy, pw, ph, "选择要追的套装", "Roll 时只掉这一套", close=True))
    tw, th = 300, 420
    tx = px + 30
    ty = pyy + 84
    for key, sel in (("mars", True), ("jupiter", False)):
        _, cname, short_, lvl, planet, _, _ = ALL[key]
        tc = TIER[lvl][3]
        o.append(card(tx, ty, tw, th - 110, key, "normal", "own", name=False, selected=sel))
        o.append(rlabel(tx + tw / 2, ty + th - 76, cname, 24))
        o.append(slot_row(tx + tw / 2 - 84, ty + th - 30, key, 36, 56))
        n = len(OWN.get(key, set()))
        if sel:
            o.append(pill(tx + 14, ty + 14, 120, 32, "#2FD36B", "#16162A", 3) + T(tx + 74, ty + 37, "✓ 追踪中", 16, "#FFFFFF", 900, "middle", stroke="#16162A", sw=3))
        o.append(pill(tx + tw - 84, ty + 14, 70, 32, "#16162A", None, 0, 0.75) + T(tx + tw - 49, ty + 37, f"{n}/4", 17, "#7CF29A" if n else "#FFFFFF", 900, "middle"))
        tx += tw + 30
    # 下一套（锁）+ 不追
    o.append(f'<rect x="{tx}" y="{ty}" width="{tw*0.62:.0f}" height="{th-110}" rx="14" fill="#141836" stroke="#5A64A0" stroke-opacity="0.5" stroke-width="2.5" stroke-dasharray="7 6"/>')
    o.append(lock_icon(tx + tw * 0.31, ty + 120, 1.6) + T(tx + tw * 0.31, ty + 190, "到达土星", 17, "#6E76A8", 800, "middle")
             + T(tx + tw * 0.31, ty + 214, "解锁下一套", 15, "#5E66A0", 700, "middle"))
    o.append(button(tx, ty + th - 82, tw * 0.62, 54, "不追", "slate", size=22))
    o.append(note(px + 30, pyy + ph - 34, ["点卡片 = 选这套（绿框 + ✓ 追踪中）；右上角 n/4；卡下 4 个部位格"], C["sub"], 15))
    return "".join(o)


def build():
    body = [f'<rect width="{W}" height="{H}" fill="#0E0B2C"/>', stars_bg(W, H)]
    body.append(header(W, "U-G2", "Roll 台 · 选择要追的套装", "只显示已解锁的套装 · 每套 4 件收集进度 · 示例：玩家已到木星（赤沙有鼻锥和发动机 2 / 4，风暴 0 / 4）",
                       "M2 UI 草图 · D1_星球套装方案 v0.3 第 1.3 节 · 风格同 A-F1"))
    cw = (W - 64 - 40) / 2
    body.append(version_a(32, 160, cw, H - 190))
    body.append(version_b(32 + cw + 40, 160, cw, H - 190))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs(("g1",))}</defs>{"".join(body)}</svg>'


if __name__ == "__main__":
    out = OUT_DIR / "U-G2_Roll台选套装_草图.png"
    svg = build()
    (pathlib.Path(__file__).parent / "U-G2_Roll台选套装_草图.html").write_text(svg, encoding="utf-8")
    render(svg, W, H, str(out))
    print(out)
