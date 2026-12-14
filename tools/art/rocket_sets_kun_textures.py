"""
星鲲号（原画 A-G5 定稿 B 版）贴图 · 1024 高清
  tx_kun_nebula_v  宇宙鲸腹舱舱内星云：深空 0C0A30 底 + 粉 / 紫 / 青三色星云（域扭曲 fbm，亮芯 + 暗尘带）+ 多层星点（带辉光、亮星十字芒）；
                   四方向可平铺，已转 90°（躺着建的圆柱侧面 U 轴朝上）
  tx_kun_galaxy    舱内小星系（透明底）：双旋臂对数螺旋 + 团块 + 白亮核，粉 → 紫渐变，臂上星点；一片贴满一块圆盘（第一版，已被 galaxy2 替换）
  tx_kun_hex       全息六角网格（透明底）：青色细线 + 辉光，亮度按大尺度噪声起伏（局部渐隐），零星几格淡填充 + 节点亮点；四方向可平铺
  tx_kun_lattice   尾柄菱形鳞格（透明底）：青色斜交细线 + 交点小亮点，四方向可平铺（原画 kun_engine_b 的 lattice）
  tx_kun_aurora    极光纱带（透明底，Beam 用）：横向 = 沿纱带长度（可平铺），纵向 = 横跨纱带：青 → 紫 → 粉渐变 + 竖向光帘丝 + 柔边
  tx_kun_fin       座头鲸长鳍：极光对角渐变 7FFFE8 → 9F8CFF → FF8AD8 + 珠光噪声 + 顺翼展细纹 + 白色圆斑（一片盖满一片鳍）
  tx_kun_galaxy2   （12-10 第二轮，照原画）斜看的椭圆星系：紫粉柔光 + 白亮核 + 两道细白粉旋臂 + 小星，替换 tx_kun_galaxy
  tx_kun_ribband_v （12-10 第二轮）鲸骨金边带：金属倒角 + 刻线 + 铆钉，横躺环带侧面用（U = 带宽）
  tx_kun_belly_bg_v（12-10 第三轮，照原画）腹舱背景：深空底 + 粉 / 紫 / 青三团大柔光 + 星点 + 少量四芒星，替换 tx_kun_nebula_v
  tx_kun_skin      鲸皮：蓝色斑驳 + 细小金 / 白星屑 + 淡淡的鳞光（叠在 SmoothPlastic 蓝上，四方向可平铺）
输出：art/textures/rocket_sets/*.png，以及 _preview_kun.png 总览
用法：python tools/art/rocket_sets_kun_textures.py
"""
import os
import sys
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rocket_sets_textures import OUT, hexc, fbm, ramp, save  # noqa: E402

N = 1024


def sample(f, x, y):
    """双线性取样（坐标单位 = 像素，环绕）"""
    n = f.shape[0]
    x0 = np.floor(x).astype(np.int64)
    y0 = np.floor(y).astype(np.int64)
    fx, fy = x - x0, y - y0
    x0 %= n
    y0 %= n
    x1, y1 = (x0 + 1) % n, (y0 + 1) % n
    return (f[y0, x0] * (1 - fx) * (1 - fy) + f[y0, x1] * fx * (1 - fy) + f[y1, x0] * (1 - fx) * fy + f[y1, x1] * fx * fy)


def warped(rng, g, octaves, amt):
    base = fbm(N, g, octaves, rng)
    wx = fbm(N, 3, 4, rng) - 0.5
    wy = fbm(N, 3, 4, rng) - 0.5
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    return sample(base, xx + wx * amt * N, yy + wy * amt * N)


def blur(a, r):
    im = Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(r)), np.float32) / 255


def wrap_blur(a, r):
    """环绕模糊：先三倍平铺再裁中间，接缝处不断"""
    t = np.tile(a, (3, 3))
    b = blur(t, r)
    n = a.shape[0]
    return b[n:2 * n, n:2 * n]


def star_layer(rng, count, rmin, rmax, spikes=0):
    """星点层（环绕）：返回亮度 0–1"""
    S = 2
    W = N * S
    im = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(im)
    for _ in range(count):
        x, y = rng.random() * W, rng.random() * W
        r = (rmin + (rmax - rmin) * rng.random() ** 3) * S
        v = int(160 + 95 * rng.random())
        for ox in (-W, 0, W):
            for oy in (-W, 0, W):
                d.ellipse([x + ox - r, y + oy - r, x + ox + r, y + oy + r], fill=v)
                if spikes and r > rmax * S * 0.55:
                    L = r * 7
                    d.line([(x + ox - L, y + oy), (x + ox + L, y + oy)], fill=v // 2, width=max(1, int(r * 0.35)))
                    d.line([(x + ox, y + oy - L), (x + ox, y + oy + L)], fill=v // 2, width=max(1, int(r * 0.35)))
    im = im.resize((N, N), Image.LANCZOS)
    a = np.asarray(im, np.float32) / 255
    return np.clip(a + 0.9 * wrap_blur(a, 2.5) + 0.5 * wrap_blur(a, 7), 0, 1)


# ---------------------------------------------------------------- 星云
def nebula_v():
    rng = np.random.default_rng(501)
    base = hexc("#0C0A30") * np.ones((N, N, 3), np.float32)
    deep = ramp(fbm(N, 2, 3, rng), [(0, "#07061F"), (0.5, "#0C0A30"), (1, "#1A1250")])
    rgb = base * 0.4 + deep * 0.6
    for col, g, thr, gain, seed_amt in (("#FF6FD0", 3, 0.5, 1.35, 0.35), ("#8F6CFF", 2, 0.47, 1.15, 0.45), ("#5FFFE0", 4, 0.6, 1.0, 0.3)):
        n = warped(rng, g, 6, seed_amt)
        n = (n - n.min()) / (n.max() - n.min())
        m = np.clip((n - thr) / (1 - thr), 0, 1) ** 1.3 * gain
        core = np.clip((n - thr - 0.18) / 0.2, 0, 1) ** 2
        rgb = rgb + hexc(col) * m[..., None] * 0.9 + hexc("#FFF4FF") * (core * 0.4)[..., None]
    # 暗尘带
    dust = warped(rng, 5, 5, 0.25)
    rgb *= (1 - 0.55 * np.clip((dust - 0.55) / 0.2, 0, 1))[..., None]
    # 星
    s1 = star_layer(rng, 2600, 0.5, 1.1)
    s2 = star_layer(rng, 260, 1.0, 2.0)
    s3 = star_layer(rng, 22, 1.8, 3.2, spikes=1)
    tint = ramp(fbm(N, 6, 2, rng), [(0, "#BFEFFF"), (0.5, "#FFFFFF"), (1, "#FFD6F2")])
    rgb = rgb + tint * (0.55 * s1 + 0.85 * s2 + s3)[..., None]
    rgb = 1 - np.exp(-rgb * 1.15)  # 柔和压高光
    return save("tx_kun_nebula_v", np.rot90(rgb).copy())


# ---------------------------------------------------------------- 腹舱背景（12-10 第三轮，照原画 kun_tank_b）
def belly_bg_v():
    """原画腹舱背景：深空 0C0A30 底 + 三团大柔光（粉 / 紫 / 青，糊开不成云絮）+ 白 / 浅粉 / 青星点 + 少量四芒星；
    四方向可平铺，转 90°（躺着建的圆柱侧面 U 轴朝上），和 tx_kun_nebula_v 同用法"""
    rng = np.random.default_rng(503)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N
    rgb = hexc("#0C0A30") * np.ones((N, N, 3), np.float32)
    rgb = rgb * (0.85 + 0.3 * fbm(N, 2, 2, rng))[..., None]
    def blob(cx, cy, r, col, amt):
        dx = np.minimum(np.abs(xx - cx), 1 - np.abs(xx - cx))
        dy = np.minimum(np.abs(yy - cy), 1 - np.abs(yy - cy))
        return hexc(col) * (amt * np.exp(-(dx * dx + dy * dy) / (r * r)))[..., None]
    soft = 0.75 + 0.5 * fbm(N, 3, 3, rng)
    for cx, cy, r, col, amt in ((0.3, 0.28, 0.2, "#FF8AD8", 0.8), (0.68, 0.7, 0.22, "#9F6BFF", 0.85),
                                (0.55, 0.45, 0.14, "#5FE8FF", 0.55), (0.05, 0.8, 0.13, "#5FE8FF", 0.35), (0.85, 0.15, 0.12, "#FF8AD8", 0.45)):
        rgb = rgb + blob(cx, cy, r, col, amt) * soft[..., None]
    s1 = star_layer(rng, 700, 0.6, 1.3)
    s2 = star_layer(rng, 110, 1.3, 2.4)
    s3 = star_layer(rng, 14, 2.0, 3.2, spikes=1)
    tint = ramp(fbm(N, 5, 2, rng), [(0, "#9FF3FF"), (0.5, "#FFFFFF"), (1, "#FFD6F2")])
    rgb = rgb + tint * (0.6 * s1 + 0.9 * s2 + s3)[..., None]
    rgb = 1 - np.exp(-rgb * 1.2)
    return save("tx_kun_belly_bg_v", np.rot90(rgb).copy())


# ---------------------------------------------------------------- 星系
def galaxy():
    rng = np.random.default_rng(502)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    dx, dy = (xx - N / 2 + 0.5) / (N / 2), (yy - N / 2 + 0.5) / (N / 2)
    r = np.hypot(dx, dy) + 1e-4
    th = np.arctan2(dy, dx)
    clump = fbm(N, 8, 5, rng)
    arm = 0.5 + 0.5 * np.cos(2 * (th - 2.6 * np.log(r)) + 0.6 * (clump - 0.5) * 6)
    arm = arm ** 1.6
    disk = np.exp(-r / 0.5)
    dens = arm * disk * (0.6 + 0.9 * clump) * 1.1 + np.exp(-(r / 0.08) ** 2) * 1.2 + 0.18 * np.exp(-r / 0.3)
    fade = np.clip((1 - r) / 0.25, 0, 1) ** 1.5
    dens *= fade
    col = ramp(np.clip(r / 0.95, 0, 1), [(0, "#FFFFFF"), (0.12, "#FFE8F8"), (0.32, "#FF8AE0"), (0.6, "#B05CFF"), (1, "#6A4CFF")])
    stars = star_layer(rng, 900, 0.5, 1.4) * np.clip(arm * 2, 0, 1) * fade
    rgb = np.clip(col * np.clip(dens * 1.4, 0, 1.2)[..., None] + stars[..., None] * 0.9, 0, 1)
    alpha = np.clip(dens * 1.3 + stars * 0.8, 0, 1)
    return save("tx_kun_galaxy", rgb, alpha)


# ---------------------------------------------------------------- 全息六角网格
def hexgrid():
    rng = np.random.default_rng(503)
    nx, ny = 7, 4  # 横 7 个、竖 4 组（尖顶六角，竖向周期 3s，横向 √3 s），微调到正好平铺
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    u = xx / N * nx * math.sqrt(3)
    v = yy / N * ny * 3
    # 到最近六角中心的距离（两套错位格点）
    best = np.full((N, N), 9.0, np.float32)
    second = np.full((N, N), 9.0, np.float32)
    cid = np.zeros((N, N), np.int64)
    k = 0
    for ox, oy in ((0, 0), (math.sqrt(3) / 2, 1.5)):
        for cy in range(-1, ny * 2 + 2):
            for cx in range(-1, nx + 2):
                px, py = cx * math.sqrt(3) + ox, cy * 3 + oy
                # 尖顶六角距离：max(|x|·√3/2 + |y|/2, |y|)
                ax, ay = np.abs(u - px), np.abs(v - py)
                d = np.maximum(ax * math.sqrt(3) / 2 + ay / 2, ay)
                m = d < best
                second = np.where(m, best, np.minimum(second, d))
                best = np.where(m, d, best)
                cid = np.where(m, (cx % nx) * 97 + (cy % (ny * 2)) * 13 + k, cid)
        k += 5000
    gap = second - best  # 两个最近中心的距离差：六角边上 = 0
    edge = np.clip(1 - gap / 0.05, 0, 1)
    glow = np.clip(1 - gap / 0.3, 0, 1) ** 3
    node = np.zeros((N, N), np.float32)
    cells = np.unique(cid)
    fill = np.zeros((N, N), np.float32)
    lit = set(rng.choice(cells, size=max(3, len(cells) // 9), replace=False).tolist())
    for c in lit:
        fill = np.where(cid == c, 1.0, fill)
    fill = fill * np.clip(gap / 0.6, 0, 1)
    vary = np.clip((fbm(N, 3, 3, rng) - 0.3) * 2.2, 0.15, 1)
    # 节点：六角的角（离中心最远处）且在边上
    node = np.clip((best - 0.97) / 0.03, 0, 1) * (gap < 0.04)
    node = np.clip(wrap_blur(node.astype(np.float32), 2) * 4, 0, 1)
    a = np.clip((edge * 0.85 + glow * 0.35 + fill * 0.16) * vary + np.clip(node, 0, 1) * 0.9 * vary, 0, 1)
    rgb = ramp(edge * vary, [(0, "#3FE8FF"), (1, "#E8FFFF")])
    return save("tx_kun_hex", rgb, a)


# ---------------------------------------------------------------- 菱形鳞格
def lattice():
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N
    cells = 6
    a = (xx + yy) * cells
    b = (xx - yy) * cells
    da = np.abs(a - np.round(a))
    db = np.abs(b - np.round(b))
    w = 0.025
    line = np.maximum(np.clip(1 - da / w, 0, 1), np.clip(1 - db / w, 0, 1))
    glow = np.maximum(np.clip(1 - da / 0.12, 0, 1), np.clip(1 - db / 0.12, 0, 1)) ** 3
    node = np.clip(1 - np.hypot(da, db) / 0.07, 0, 1) ** 2
    alpha = np.clip(line * 0.8 + glow * 0.3 + node, 0, 1)
    rgb = ramp(np.clip(line + node, 0, 1), [(0, "#4FE6FF"), (1, "#EFFFFF")])
    return save("tx_kun_lattice", rgb, alpha)


# ---------------------------------------------------------------- 极光纱带（Beam）
def aurora():
    rng = np.random.default_rng(505)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    v = yy / N  # 横跨纱带 0–1
    col = ramp(v, [(0, "#7FFFE8"), (0.45, "#9F8CFF"), (1, "#FF8AD8")])
    edge = np.clip(np.sin(np.pi * v), 0, 1) ** 0.8
    # 竖向光帘丝：沿长度（x）可平铺的细丝，宽窄不一
    f = np.zeros(N, np.float32)
    for k in (8, 13, 21, 34, 55):
        f += rng.random() * np.cos(2 * np.pi * (k * np.arange(N) / N + rng.random()))
    f = (f - f.min()) / (f.max() - f.min())
    curtain = (0.45 + 0.55 * f[None, :] ** 2) * np.ones((N, 1), np.float32)
    flow = fbm(N, 4, 4, rng)
    alpha = np.clip(edge * curtain * (0.6 + 0.6 * flow), 0, 1)
    alpha = np.clip(alpha * 1.25, 0, 1)
    core = np.clip(1 - np.abs(v - 0.35) / 0.1, 0, 1) * 0.18
    rgb = np.clip(col * (0.85 + 0.3 * curtain[..., None]) + core[..., None], 0, 1)
    return save("tx_kun_aurora", rgb, alpha)


# ---------------------------------------------------------------- 长鳍
def fin():
    rng = np.random.default_rng(506)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N
    t = np.clip((xx + yy) / 2 + 0.06 * (fbm(N, 3, 4, rng) - 0.5), 0, 1)
    rgb = ramp(t, [(0, "#7FFFE8"), (0.5, "#9F8CFF"), (1, "#FF8AD8")])
    pearl = fbm(N, 6, 5, rng)
    rgb = rgb * (0.88 + 0.24 * pearl[..., None])
    # 顺翼展细纹
    vein = 0.5 + 0.5 * np.sin(2 * np.pi * ((xx - yy) * 14 + 0.6 * fbm(N, 4, 3, rng)))
    rgb = rgb * (0.97 + 0.03 * vein[..., None])
    # 白斑（原画 dots，大小不一）
    im = Image.new("L", (N * 2, N * 2), 0)
    d = ImageDraw.Draw(im)
    for _ in range(34):
        x, y = rng.random() * N * 2, rng.random() * N * 2
        r = (5 + 11 * rng.random()) * 2
        d.ellipse([x - r, y - r, x + r, y + r], fill=int(150 + 60 * rng.random()))
    spots = np.asarray(im.resize((N, N), Image.LANCZOS), np.float32) / 255
    spots = np.clip(spots + 0.4 * blur(spots, 4), 0, 1)
    rgb = rgb * (1 - spots[..., None]) + hexc("#FFFFFF") * spots[..., None]
    return save("tx_kun_fin", rgb)


# ---------------------------------------------------------------- 鲸皮
def skin():
    rng = np.random.default_rng(507)
    mott = fbm(N, 5, 6, rng)
    rgb = ramp(mott, [(0, "#22339E"), (0.5, "#3552D8"), (1, "#5E7CFF")])
    sheen = 0.5 + 0.5 * np.sin(2 * np.pi * (fbm(N, 3, 3, rng) * 3))
    rgb = rgb * (0.92 + 0.12 * sheen[..., None])
    gold = star_layer(rng, 380, 0.6, 1.3)
    white = star_layer(rng, 260, 0.5, 1.1)
    rgb = rgb + hexc("#F5C86A") * (gold * 0.7)[..., None] + hexc("#FFFFFF") * (white * 0.6)[..., None]
    return save("tx_kun_skin", np.clip(rgb, 0, 1))



# ---------------------------------------------------------------- 星系 v2（12-10 用户：参考原画）
def galaxy2():
    """照原画 kun_tank_b：斜看的椭圆星系——大片紫粉柔光 + 白亮核 + 两道细的白粉旋臂（外圈一道长弧甩出去）+ 周围几颗小星"""
    S = 2
    W = N * S
    c = W / 2
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32)
    r = np.hypot(xx - c, yy - c) / (W / 2)
    glow = np.exp(-(r / 0.42) ** 2)
    inner = np.exp(-(r / 0.18) ** 2)
    core = np.exp(-(r / 0.075) ** 2)
    col = ramp(np.clip(r / 0.6, 0, 1), [(0, "#FFFFFF"), (0.12, "#FFFFFF"), (0.22, "#FFC8F4"), (0.45, "#E070FF"), (1, "#8A5CFF")])
    alpha = np.clip(glow * 0.8 + inner * 0.6 + core * 1.2, 0, 1)
    # 旋臂：两道对数螺旋细线（白 → 粉），由粗到细
    arm = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(arm)
    for ph, t1 in ((0.0, 1.25), (math.pi, 1.05)):
        pts = []
        steps = 160
        for i in range(steps + 1):
            t = i / steps * t1
            a = ph + t * 2 * math.pi
            rr = 0.09 * math.exp(1.25 * t) * W / 2
            pts.append((c + rr * math.cos(a), c + rr * math.sin(a), i / steps))
        for (x0, y0, k0), (x1, y1, k1) in zip(pts, pts[1:]):
            w = int((0.022 * (1 - k0) + 0.006) * W / 2)
            d.line([(x0, y0), (x1, y1)], fill=int(255 * (1 - 0.45 * k0)), width=max(2, w))
    armA = np.asarray(arm, np.float32) / 255
    armA = np.clip(armA + 0.6 * blur(armA, 10), 0, 1)
    acol = ramp(np.clip(r / 0.55, 0, 1), [(0, "#FFFFFF"), (0.5, "#FFE6FA"), (1, "#FF9BE6")])
    rgb = col * (1 - armA[..., None]) + acol * armA[..., None]
    alpha = np.clip(np.maximum(alpha, armA), 0, 1)
    rng = np.random.default_rng(508)
    st = Image.new("L", (W, W), 0)
    ds = ImageDraw.Draw(st)
    for _ in range(40):
        a, rr = rng.random() * 2 * math.pi, (0.25 + 0.6 * rng.random()) * W / 2
        x, y = c + rr * math.cos(a), c + rr * math.sin(a)
        q = (1.5 + 3 * rng.random() ** 3) * S
        ds.ellipse([x - q, y - q, x + q, y + q], fill=255)
    stA = np.asarray(st, np.float32) / 255
    stA = np.clip(stA + 0.8 * blur(stA, 4), 0, 1) * np.clip((1 - r) / 0.2, 0, 1)
    rgb = rgb * (1 - stA[..., None]) + stA[..., None]
    alpha = np.maximum(alpha, stA)
    im = Image.fromarray(np.dstack([np.clip(rgb * 255, 0, 255), np.clip(alpha * 255, 0, 255)]).astype(np.uint8), "RGBA")
    # 斜看：竖向压成 0.6、再转 -12°（原画的椭圆）
    im = im.resize((W, int(W * 0.6)), Image.LANCZOS)
    pad = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    pad.paste(im, (0, (W - im.height) // 2))
    pad = pad.rotate(12, resample=Image.BICUBIC).resize((N, N), Image.LANCZOS)
    pad.save(os.path.join(OUT, "tx_kun_galaxy2.png"))
    return pad


# ---------------------------------------------------------------- 鲸骨金边带（12-10 用户：鲸骨改成横贴在肚子上的金边）
def ribband_v():
    """横向 = 带宽方向（贴到横躺的环带侧面 U 轴 = 竖直），纵向 = 沿腰一圈可平铺：金属倒角（两边暗金、中间亮线）+ 两道刻线 + 一排小铆钉"""
    Wd, Ht = 256, 512
    x = (np.arange(Wd, dtype=np.float32) + 0.5) / Wd
    prof = np.clip(1 - np.abs(x - 0.5) / 0.5, 0, 1) ** 0.6  # 中间亮、两边暗
    hl = np.exp(-((x - 0.42) / 0.07) ** 2) * 0.6  # 偏上一道高光
    groove = np.exp(-((x - 0.14) / 0.02) ** 2) + np.exp(-((x - 0.86) / 0.02) ** 2)
    v = np.clip(prof * 0.75 + hl - groove * 0.5, 0, 1.2)
    rgb = ramp(np.clip(v, 0, 1), [(0, "#6E4A16"), (0.35, "#B8862E"), (0.7, "#F5C86A"), (1, "#FFF1C2")])
    rgb = np.repeat(rgb[None, :, :], Ht, axis=0)
    rng = np.random.default_rng(509)
    rgb = rgb * (0.95 + 0.06 * (fbm(512, 16, 3, rng)[:Ht, :Wd, None]))
    # 铆钉：每片两颗（纵向 1/4、3/4），在中线
    yy, xx = np.mgrid[0:Ht, 0:Wd].astype(np.float32)
    for cy in (Ht * 0.25, Ht * 0.75):
        dd = np.hypot((xx - Wd / 2) / Wd, (yy - cy) / Wd)
        dot = np.clip(1 - dd / 0.09, 0, 1)
        shade = np.clip(0.5 + (-(xx - Wd / 2) - (yy - cy)) / (Wd * 0.18), 0, 1)
        m = (dot > 0)[..., None]
        rivet = ramp(shade, [(0, "#8A5E20"), (0.6, "#F5C86A"), (1, "#FFF6D8")])
        rgb = np.where(m, rgb * (1 - dot[..., None] ** 0.3) + rivet * dot[..., None] ** 0.3, rgb)
    im = Image.fromarray(np.clip(rgb * 255, 0, 255).astype(np.uint8), "RGB")
    im.save(os.path.join(OUT, "tx_kun_ribband_v.png"))
    return im

def preview(items):
    T = 300
    W = T * 4 + 50
    canvas = Image.new("RGB", (W, T * 2 + 30), (20, 18, 48))
    for i, (name, im) in enumerate(items):
        x, y = 10 + (i % 4) * (T + 10), 10 + (i // 4) * (T + 10)
        bg = Image.new("RGB", (T, T), (34, 30, 80))
        checker = ImageDraw.Draw(bg)
        for cx in range(0, T, 20):
            for cy in range(0, T, 20):
                if (cx + cy) // 20 % 2:
                    checker.rectangle([cx, cy, cx + 19, cy + 19], fill=(44, 40, 96))
        t = im.resize((T, T), Image.LANCZOS)
        if t.mode == "RGBA":
            bg.paste(t, (0, 0), t)
        else:
            bg = t.convert("RGB")
        canvas.paste(bg, (x, y))
    canvas.save(os.path.join(OUT, "_preview_kun.png"))


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "r3":  # 12-10 第三轮：腹舱背景照原画（预览叠第一轮星系）
        bgi, g = belly_bg_v(), Image.open(os.path.join(OUT, "tx_kun_galaxy.png")).convert("RGBA")
        T = 420
        cv = Image.new("RGB", (T * 2 + 30, T + 20), (20, 18, 48))
        cv.paste(bgi.convert("RGB").resize((T, T), Image.LANCZOS), (10, 10))
        comp = bgi.convert("RGB").resize((T, T), Image.LANCZOS)
        gg = g.resize((int(T * 0.62), int(T * 0.62)), Image.LANCZOS)
        comp.paste(gg, ((T - gg.width) // 2, (T - gg.height) // 2), gg)
        cv.paste(comp, (T + 20, 10))
        cv.save(os.path.join(OUT, "_preview_kun_r3.png"))
        print("ok r3")
    elif len(sys.argv) > 1 and sys.argv[1] == "r2":  # 12-10 第二轮：星系照原画 + 鲸骨金边带
        g, rb = galaxy2(), ribband_v()
        T = 360
        cv = Image.new("RGB", (T * 2 + 30, T + 20), (20, 18, 48))
        bg = Image.new("RGB", (T, T), (12, 10, 48))
        t = g.resize((T, T), Image.LANCZOS)
        bg.paste(t, (0, 0), t)
        cv.paste(bg, (10, 10))
        cv.paste(rb.resize((T // 3, T)), (T + 20, 10))
        cv.save(os.path.join(OUT, "_preview_kun_r2.png"))
        print("ok r2")
    else:
        items = [("nebula", nebula_v()), ("galaxy", galaxy()), ("hex", hexgrid()), ("lattice", lattice()),
                 ("aurora", aurora()), ("fin", fin()), ("skin", skin())]
        preview(items)
        print("ok", [n for n, _ in items])
