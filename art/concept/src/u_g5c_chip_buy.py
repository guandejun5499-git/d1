"""U-G5c · 点胶囊直接买（12-14 制作人定：推翻 U-G5「不在胶囊上买」，要二次确认）· 版式。
胶囊平时不显示金额；第一下点亮着的槽位 → 上沿外弹「BUY [金币] 1,500」确认气泡（胶囊上唯一显示价格的时候）→
再点气泡或同一槽位才买；3 s 没点 / 点别处取消。成功：图标沿弧线飞向左边 PARTS（背包）；失败：槽位红一下 + 抖。
尺寸按 SetUI 实际数值：PC 胶囊 440 × 76、槽位 30 / 槽距 38；矮屏（A06）240 × 44、槽位 17 / 槽距 21。颜色只用现有 UI 色（白 / 现有绿 / 金币黄）。
游戏里的字英文，图外说明中文。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ul_kit import (slot_glyph, sheet_header, T, pill, vicon, rlabel, text, render, stars_bg, OUT_DIR)  # noqa: E402
from u_g5_setmark import gdefs, set_icon, coin  # noqa: E402

W, H = 2400, 1560
GREEN = "#7CF29A"  # SetUI GREEN = R.GREEN
OUT = "#16162A"
SLOTS4 = ("nose", "tank", "engine", "fins")
# 示例：追火星，已有鼻锥；燃料舱、发动机、尾翼台上有
STATE = {"nose": "own", "tank": "pad", "engine": "pad", "fins": "pad"}
PRICE = {"tank": "1,500", "engine": "12,400", "fins": "1,500"}


def dash_ring(cx, cy, r, k, bright=False):
    fill_op = 0.5 if bright else 0.18
    return (f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}" fill="#FFFFFF" opacity="{fill_op}"/>'
            f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}" fill="none" stroke="#FFFFFF" stroke-width="{2.5*k:.1f}" stroke-dasharray="{5*k:.1f} {4*k:.1f}"/>')


def bubble(cx_slot, top, k, price, chip_x, chip_w, short=False, shrink=1.0):
    """确认气泡：底边在胶囊上沿外 9 px（矮屏 6），尖对准槽位；靠右时往左收（右沿最多超出胶囊 6 px）。"""
    h = (24 if short else 38) * k
    fs = (13 if short else 19) * k
    cr = (7 if short else 10) * k
    pad = (8 if short else 12) * k
    gap = (3 if short else 5) * k
    wb = len("BUY") * fs * 0.62
    wp = len(price) * fs * 0.58
    w = pad * 2 + wb + gap + cr * 2 + gap + wp
    left = min(max(cx_slot - w / 2, chip_x), chip_x + chip_w + 6 * k - w)
    bottom = top - (6 if short else 9) * k
    y = bottom - h
    p = (6 if short else 9) * k
    o = []
    if shrink != 1.0:
        o.append(f'<g transform="translate({left+w/2:.1f} {y+h/2:.1f}) scale({shrink}) translate({-(left+w/2):.1f} {-(y+h/2):.1f})">')
    o.append(f'<path d="M{cx_slot-p:.1f},{bottom-2*k:.1f} L{cx_slot:.1f},{bottom+p:.1f} L{cx_slot+p:.1f},{bottom-2*k:.1f} Z" fill="{GREEN}" stroke="#FFFFFF" '
             f'stroke-width="{(2 if short else 3)*k:.1f}" stroke-linejoin="round"/>')
    o.append(pill(left, y, w, h, GREEN, "#FFFFFF", (2 if short else 3) * k))
    tx = left + pad
    o.append(T(tx, y + h / 2 + fs * 0.36, "BUY", fs, "#FFFFFF", 900, stroke=OUT, sw=(2 if short else 3) * k))
    o.append(coin(tx + wb + gap + cr, y + h / 2, cr))
    o.append(T(tx + wb + gap * 2 + cr * 2, y + h / 2 + fs * 0.36, price, fs, "#FFFFFF", 900, stroke=OUT, sw=(2 if short else 3) * k))
    if shrink != 1.0:
        o.append("</g>")
    return "".join(o)


def chip(x, y, k, short=False, state=None, hover=None, ask=None, busy=None, failed=None, bought=None):
    """胶囊左上角 (x, y)，k = 放大倍数。返回 (svg, 槽位中心表, 胶囊上沿 y, 胶囊宽)"""
    state = dict(state or STATE)
    w, h = (240, 44) if short else (440, 76)
    w, h = w * k, h * k
    o = [f'<rect x="{x:.1f}" y="{y+5*k:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{h/2:.1f}" fill="{OUT}"/>',
         f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{h/2:.1f}" fill="#1D2350" stroke="{OUT}" stroke-width="{(2.5 if short else 4)*k:.1f}"/>',
         f'<rect x="{x+10*k:.1f}" y="{y+6*k:.1f}" width="{w-20*k:.1f}" height="{h*0.28:.1f}" rx="{h*0.14:.1f}" fill="#FFFFFF" opacity="0.07"/>']
    if short:
        o.append(set_icon(x + 22 * k, y + h / 2, 15 * k, "mars"))
        o.append(T(x + 46 * k, y + 16 * k, "CHASING", 11 * k, "#A5ADD6", 800) + T(x + 46 * k, y + 34 * k, "MARS", 16 * k, "#FFFFFF", 900, stroke=OUT, sw=2.5 * k))
        size, gap, right = 17, 21, 10
    else:
        o.append(set_icon(x + 38 * k, y + h / 2, 26 * k, "mars"))
        o.append(T(x + 80 * k, y + 28 * k, "CHASING", 14 * k, "#A5ADD6", 800) + rlabel(x + 80 * k, y + 62 * k, "MARS", 28 * k, "#FFFFFF", "start"))
        size, gap, right = 30, 38, 22
    fx = x + w - right * k - (gap * 3 + size) * k
    centers = {}
    for i, sl in enumerate(SLOTS4):
        cx, cy = fx + (size / 2 + i * gap) * k, y + h / 2
        centers[sl] = cx
        st = state.get(sl, "none")
        if sl == bought:
            st = "own"
        ss = size * k
        if st == "pad":
            if sl != busy:
                o.append(dash_ring(cx, cy, ss * 0.6, k * (0.6 if short else 1), bright=(sl == hover or sl == ask)))
            col = "#FF6B6B" if sl == failed else "#FFFFFF"
            g = slot_glyph(sl, cx + (5 * k if sl == failed else 0), cy, ss * 0.95, col, False).replace('stroke-dasharray="4 3"', '') \
                .replace('fill="#1A1F48"', f'fill="{col}"').replace('stroke="#5A64A0"', f'stroke="{OUT}"')
            if sl == busy:
                g = f'<g opacity="0.45">{g}</g>'
            o.append(g)
            if sl == failed:
                o.append(f'<path d="M{cx-ss*0.75:.1f},{cy+ss*0.75:.1f} q{-4*k:.1f},{-6*k:.1f} 0,{-12*k:.1f} M{cx+ss*0.75:.1f},{cy+ss*0.75:.1f} q{4*k:.1f},{-6*k:.1f} 0,{-12*k:.1f}" '
                         f'fill="none" stroke="#FF6B6B" stroke-width="{2*k:.1f}" stroke-linecap="round"/>')
        else:
            o.append(slot_glyph(sl, cx, cy, ss * 0.95, "#FFFFFF" if st == "own" else "#FFFFFF", st == "own"))
    return "".join(o), centers, y, w


def cursor(x, y, k=1.0):
    return (f'<path d="M{x},{y} l0,{26*k} l{7*k},{-6*k} l{5*k},{11*k} l{5*k},{-2*k} l{-5*k},{-11*k} l{9*k},0 Z" fill="#FFFFFF" stroke="{OUT}" '
            f'stroke-width="{2*k:.1f}" stroke-linejoin="round"/>')


def tap(x, y, k=1.0, n=None):
    o = [f'<circle cx="{x}" cy="{y}" r="{16*k}" fill="none" stroke="#FFD84A" stroke-width="{3*k}" opacity="0.9"/>',
         f'<circle cx="{x}" cy="{y}" r="{7*k}" fill="#FFD84A" opacity="0.85"/>']
    if n:
        o.append(T(x + 20 * k, y - 14 * k, n, 18 * k, "#FFD84A", 900, stroke=OUT, sw=3))
    return "".join(o)


def frame(x, y, w, h, num, title, sub, body, col="#7CF29A"):
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="22" fill="#141238" stroke="#2C2870" stroke-width="3"/>',
         f'<circle cx="{x+30}" cy="{y+34}" r="17" fill="{col}"/>' + text(x + 30, y + 41, num, 20, OUT, 900, "middle"),
         text(x + 58, y + 42, title, 24, "#FFFFFF", 900), text(x + 24, y + h - 22, sub, 16, "#C9C4F2", 600), body]
    return "".join(o)


def build():
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">', gdefs(),
         f'<rect width="{W}" height="{H}" fill="#0E0B26"/>', stars_bg(W, H, 120, 7)]
    o.append(sheet_header(W, "U-G5c", "点胶囊直接买 · 确认气泡和购买反馈",
                          "制作人 12-14：胶囊平时不显示金额；点亮着的槽位弹「BUY 1,500」气泡（唯一显示价格的时候），再点一下才买，3 s 没点或点别处取消",
                          "12-14 美术 · 示例：追火星，已有鼻锥；燃料舱 / 发动机 / 尾翼在台上"))
    # ---------------- 第一排：PC，胶囊按 150%
    k = 1.5
    fw, fh, fy = 740, 330, 130
    xs = [40, 830, 1620]
    c, cen, top, cw = chip(xs[0] + 40, fy + 160, k)
    o.append(frame(xs[0], fy, fw, fh, "1", "平时：亮着 = 台上有、能点", "槽位亮起 + 白虚线圈脉动（1.0 ↔ 1.15，0.8 s）；没有任何金额", c))
    c, cen, top, cw = chip(xs[1] + 40, fy + 160, k, hover="engine")
    c += cursor(cen["engine"] + 6, fy + 160 + 40 * k)
    o.append(frame(xs[1], fy, fw, fh, "2", "PC 悬停 / 按下", "悬停：圈里变亮；按下：图标缩到 0.85 再弹回；鼠标离开恢复", c))
    c, cen, top, cw = chip(xs[2] + 40, fy + 160, k, ask="engine")
    c += bubble(cen["engine"], top, k, PRICE["engine"], xs[2] + 40, cw) + tap(cen["engine"], fy + 160 + 38 * k, 1, "①")
    o.append(frame(xs[2], fy, fw, fh, "3", "第一下：弹确认气泡", "气泡在胶囊上沿外面，尖对准槽位，不挡任何槽位；绿底白边 + 金币", c))
    # ---------------- 第二排
    fy2 = fy + fh + 30
    c, cen, top, cw = chip(xs[0] + 40, fy2 + 160, k, ask="fins")
    c += bubble(cen["fins"], top, k, PRICE["fins"], xs[0] + 40, cw) + tap(cen["fins"], fy2 + 160 + 38 * k, 1, "①")
    o.append(frame(xs[0], fy2, fw, fh, "4", "最右的槽位：气泡往左收", "气泡右沿最多超出胶囊 6 px，尖仍对准尾翼；同一时间只有一个气泡", c))
    k5 = 0.74
    c, cen, top, cw = chip(xs[1] + 24, fy2 + 170, k5, ask="engine")
    c += bubble(cen["engine"], top, k5, PRICE["engine"], xs[1] + 24, cw, shrink=0.8) + tap(cen["engine"], top - 26, 0.8, "②")
    c += T(xs[1] + 24 + cw + 4, fy2 + 205, "→", 30, "#FFD84A", 900)
    c2, cen2, _, _ = chip(xs[1] + 24 + cw + 40, fy2 + 170, k5, busy="engine")
    o.append(frame(xs[1], fy2, fw, fh, "5", "第二下（点气泡或同一槽位）", "气泡缩一下收起 → 请求在路上：槽位半透明、圈先不亮、不响应", c + c2))
    # 失败
    c, cen, top, cw = chip(xs[2] + 40, fy2 + 160, k, failed="engine")
    c += pill(xs[2] + 170, fy2 + 62, 400, 40, "#0F122C", "#FF6B6B", 3) + T(xs[2] + 370, fy2 + 89, "NEED 500 MORE COINS", 19, "#FF8A8A", 900, "middle", stroke=OUT, sw=3)
    o.append(frame(xs[2], fy2, fw, fh, "6", "失败：红一下 + 左右抖 0.25 s", "原因文字由逻辑走提示条（钱不够 / 台上已经没了 / 站太远）", c, "#FF6B6B"))
    # ---------------- 第三排：成功（PC 整屏缩图）+ A06
    fy3 = fy2 + fh + 30
    sw_, sh_ = 1150, 560
    sx, sy = 40, fy3
    sc = 0.52
    body = [f'<rect x="{sx+20}" y="{sy+64}" width="{1920*sc:.0f}" height="{1080*sc*0.78:.0f}" rx="14" fill="#1B1F4A"/>']
    # 左侧入口（简化 HUD：INDEX / ROBOTS / PARTS / SHOP 磁贴）
    for i, (ic, lab) in enumerate((("book", "INDEX"), ("bot", "ROBOTS"), ("bag", "PARTS"), ("basket", "SHOP"))):
        cy = sy + 120 + i * 82
        hl = lab == "PARTS"
        if hl:
            body.append(f'<circle cx="{sx+64}" cy="{cy}" r="44" fill="#FFFFFF" opacity="0.25"/><circle cx="{sx+64}" cy="{cy}" r="56" fill="none" stroke="#FFFFFF" stroke-width="3" opacity="0.5"/>')
        body.append(vicon(ic, sx + 64, cy, 58) + rlabel(sx + 64, cy + 38, lab, 14))
    cx0 = sx + 20 + 1920 * sc / 2 - 440 * 0.8 / 2
    c, cen, top, cw = chip(cx0, sy + 64 + 1080 * sc * 0.78 - 90, 0.8, bought="engine")
    body.append(c)
    fx_, fy_ = cen["engine"], sy + 64 + 1080 * sc * 0.78 - 90 + 30
    tx_, ty_ = sx + 64, sy + 120 + 2 * 82
    mx, my = (fx_ + tx_) / 2, min(fy_, ty_) - 150
    body.append(f'<path d="M{fx_:.0f},{fy_:.0f} Q{mx:.0f},{my:.0f} {tx_:.0f},{ty_:.0f}" fill="none" stroke="#FFFFFF" stroke-width="3" stroke-dasharray="10 8" opacity="0.8"/>')
    for t, s in ((0.3, 1.5), (0.62, 1.1)):
        px = (1 - t) ** 2 * fx_ + 2 * (1 - t) * t * mx + t * t * tx_
        py = (1 - t) ** 2 * fy_ + 2 * (1 - t) * t * my + t * t * ty_
        body.append(f'<circle cx="{px:.0f}" cy="{py:.0f}" r="{26*s:.0f}" fill="#FFFFFF" opacity="0.28"/>'
                    + slot_glyph("engine", px, py, 26 * s, "#FFFFFF", False).replace('stroke-dasharray="4 3"', '').replace('fill="#1A1F48"', 'fill="#FFFFFF"').replace('stroke="#5A64A0"', f'stroke="{OUT}"'))
    body.append(pill(sx + 360, sy + 90, 560, 40, "#0F122C", GREEN, 3) + T(sx + 640, sy + 117, "BOUGHT · Mars Engine is in your bag", 18, "#FFFFFF", 900, "middle", stroke=OUT, sw=3))
    o.append(frame(sx, sy, sw_, sh_, "7", "成功：图标沿弧线飞进 PARTS（背包）",
                   "0.6 s 弧线（先放大 1.5 倍再缩到 0.6）+ 发光，落到 PARTS 磁贴时一圈白光；槽位变绿勾、弹一下；提示条由逻辑发", "".join(body)))
    # A06
    ax, aw = 1220, 1140
    k2 = 2.0
    c, cen, top, cw = chip(ax + 40, sy + 170, k2, short=True)
    a1 = c
    c, cen, top, cw = chip(ax + 40 + 240 * k2 + 60, sy + 170, k2, short=True, ask="fins")
    a1 += c + bubble(cen["fins"], top, k2, PRICE["fins"], ax + 40 + 240 * k2 + 60, cw, short=True) + tap(cen["fins"], sy + 170 + 30 * k2, 0.8, "①")
    c, cen, top, cw = chip(ax + 40, sy + 380, k2, short=True, ask="tank")
    a1 += c + bubble(cen["tank"], top, k2, PRICE["tank"], ax + 40, cw, short=True)
    a1 += text(ax + 40 + 240 * k2 + 60, sy + 380, "矮屏：气泡高 24、字 13、金币 14；", 18, "#E6E3FF", 700)
    a1 += text(ax + 40 + 240 * k2 + 60, sy + 410, "槽距只有 21，所以气泡一定放在胶囊上沿外，", 18, "#E6E3FF", 700)
    a1 += text(ax + 40 + 240 * k2 + 60, sy + 440, "不压左右槽位；尾翼气泡同样往左收", 18, "#E6E3FF", 700)
    a1 += text(ax + 40 + 240 * k2 + 60, sy + 470, "点按区：每个亮槽位 21 × 32（PC 38 × 46）", 18, "#E6E3FF", 700)
    o.append(frame(ax, sy, aw, sh_, "8", "A06 横屏（胶囊 240 × 44，按 200%）", "平时 / 弹气泡；悬停没有，按下照样有缩一下的反馈", a1, "#5CE1FF"))
    # 说明
    ly = sy + sh_ + 50
    o.append(text(40, ly, "接口（逻辑定流程，美术只出表现）：点亮槽位 → onSlot(slot)；点气泡 → onConfirm(slot)；confirmShow(slot, price) / confirmOk / confirmCancel；"
                  "busy(slot, on)；bought(slot)；failed(slot)；ctl.bubble 给逻辑判断「点别处」", 18, "#C9C4F2", 600))
    o.append(text(40, ly + 32, "颜色：气泡沿用以前价格角标的绿（R.GREEN）+ 白边 + 金币黄；虚线圈白色；不用套装色", 18, "#C9C4F2", 600))
    o.append("</svg>")
    return "".join(o)


if __name__ == "__main__":
    out = OUT_DIR / "U-G5c_点胶囊直接买_确认气泡_版式.png"
    render(build(), W, H, str(out))
    print(out)
