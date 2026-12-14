"""
火箭套装（M-G1）贴图：火星 · 赤沙 / 木星 · 风暴
  tx_lava_crust  冷却熔岩层（玄武岩黑褐色层理 + 微弱余烬裂缝），四方向可平铺
  tx_lava_crack  发光熔岩裂纹（透明底，核心奶黄 → 橙 → 红橙辉光），四方向可平铺
  tx_jup_bands   木星云带（奶油 / 棕褐 / 深棕 + 细红带，湍流卷边），四方向可平铺
  fx_bolt        闪电光束（透明底，横向，左右端点在中线上，可沿 Beam 平铺滚动）
输出：art/textures/rocket_sets/*.png，以及 _preview.png 总览
用法：python tools/art/rocket_sets_textures.py
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "art", "textures", "rocket_sets")
os.makedirs(OUT, exist_ok=True)
N = 512


def hexc(s):
    s = s.lstrip("#")
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32) / 255


def vnoise(n, g, rng):
    """可平铺的值噪声：g×g 格点，smoothstep 插值，返回 n×n，0–1"""
    lat = rng.random((g, g)).astype(np.float32)
    t = np.arange(n, dtype=np.float32) * g / n
    i0 = np.floor(t).astype(int) % g
    i1 = (i0 + 1) % g
    f = t - np.floor(t)
    f = f * f * (3 - 2 * f)
    a = lat[i0][:, i0] * (1 - f)[None, :] + lat[i0][:, i1] * f[None, :]
    b = lat[i1][:, i0] * (1 - f)[None, :] + lat[i1][:, i1] * f[None, :]
    return a * (1 - f)[:, None] + b * f[:, None]


def fbm(n, g0, octaves, rng, gain=0.5):
    out = np.zeros((n, n), np.float32)
    amp, tot, g = 1.0, 0.0, g0
    for _ in range(octaves):
        out += amp * vnoise(n, g, rng)
        tot += amp
        amp *= gain
        g *= 2
    return out / tot


def worley(n, cells, rng, warp=0.0):
    """可平铺的 Worley：返回 F1、F2（单位 = 格宽）；warp = 坐标扭曲幅度（格宽），让裂纹走向不规则"""
    gy, gx = np.mgrid[0:cells, 0:cells]
    jit = rng.random((cells, cells, 2))
    px = (gx + jit[..., 0]).ravel()
    py = (gy + jit[..., 1]).ravel()
    ys, xs = np.mgrid[0:n, 0:n].astype(np.float32) * cells / n
    if warp:
        xs = xs + warp * (fbm(n, 4, 4, rng) - 0.5) * 2
        ys = ys + warp * (fbm(n, 4, 4, rng) - 0.5) * 2
    f1 = np.full((n, n), 9.0, np.float32)
    f2 = np.full((n, n), 9.0, np.float32)
    for ox in (-cells, 0, cells):
        for oy in (-cells, 0, cells):
            for x0, y0 in zip(px + ox, py + oy):
                if x0 < -1.5 or x0 > cells + 1.5 or y0 < -1.5 or y0 > cells + 1.5:
                    continue
                d = np.hypot(xs - x0, ys - y0)
                m = d < f1
                f2 = np.where(m, f1, np.minimum(f2, d))
                f1 = np.where(m, d, f1)
    return f1, f2


def ramp(v, stops):
    """v 0–1 → RGB，stops = [(t, '#hex'), ...]"""
    v = np.clip(v, 0, 1)
    out = np.zeros(v.shape + (3,), np.float32)
    ts = [s[0] for s in stops]
    cs = [hexc(s[1]) for s in stops]
    for i in range(len(stops) - 1):
        a, b = ts[i], ts[i + 1]
        m = (v >= a) & (v <= b)
        k = ((v - a) / max(b - a, 1e-6))[..., None]
        out = np.where(m[..., None], cs[i] * (1 - k) + cs[i + 1] * k, out)
    return out


def save(name, rgb, alpha=None):
    rgb = np.clip(rgb * 255, 0, 255).astype(np.uint8)
    if alpha is None:
        im = Image.fromarray(rgb, "RGB")
    else:
        a = np.clip(alpha * 255, 0, 255).astype(np.uint8)
        im = Image.fromarray(np.dstack([rgb, a]), "RGBA")
    p = os.path.join(OUT, name + ".png")
    im.save(p)
    return im


# ---------------------------------------------------------------- tx_lava_crust
def lava_crust():
    rng = np.random.default_rng(11)
    y = np.mgrid[0:N, 0:N][0].astype(np.float32) / N
    warp = fbm(N, 4, 4, rng)
    grain = fbm(N, 16, 4, rng)
    # 层理：横向条带，被噪声扭曲（周期整数，上下可平铺）
    strata = 0.5 + 0.5 * np.sin(2 * np.pi * (6 * y + 1.6 * warp))
    strata = strata ** 3
    base = 0.35 * grain + 0.45 * strata + 0.2 * fbm(N, 32, 3, rng)
    rgb = ramp(base, [(0, "#140906"), (0.35, "#2E1712"), (0.6, "#4A2A1E"), (0.85, "#6E4430"), (1, "#8A5A40")])
    # 余烬裂缝：Worley 边缘，只留一点点暗橙
    f1, f2 = worley(N, 6, rng, warp=0.5)
    edge = np.clip(1 - (f2 - f1) / 0.06, 0, 1) ** 2
    edge *= (fbm(N, 4, 2, rng) > 0.5)
    rgb = rgb * (1 - 0.7 * edge[..., None]) + hexc("#C2381A") * 0.7 * edge[..., None]
    return save("tx_lava_crust", rgb)


# ---------------------------------------------------------------- tx_lava_crack
def lava_crack():
    rng = np.random.default_rng(23)
    f1, f2 = worley(N, 4, rng, warp=0.55)
    d = f2 - f1
    wob = fbm(N, 16, 3, rng) - 0.5
    d = np.abs(d + 0.06 * wob)
    wid = 0.025 + 0.035 * fbm(N, 4, 2, rng)  # 裂缝粗细不均
    core = np.clip(1 - d / wid, 0, 1)
    glow = np.clip(1 - d / 0.2, 0, 1) ** 2
    # 次级细裂
    g1, g2 = worley(N, 9, rng, warp=0.8)
    d2 = np.abs(g2 - g1 + 0.06 * (fbm(N, 16, 2, rng) - 0.5))
    fine = np.clip(1 - d2 / 0.03, 0, 1) * (fbm(N, 6, 2, rng) > 0.45)
    heat = np.maximum(core, 0.7 * fine)
    rgb = ramp(np.maximum(heat, 0.55 * glow), [(0, "#7A1406"), (0.35, "#FF3A12"), (0.6, "#FF5A1F"), (0.8, "#FFB347"), (1, "#FFF1C2")])
    alpha = np.clip(np.maximum(heat, 0.8 * glow), 0, 1)
    return save("tx_lava_crack", rgb, alpha)


# ---------------------------------------------------------------- tx_jup_bands
def jup_bands():
    rng = np.random.default_rng(37)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N
    turb = fbm(N, 4, 5, rng) - 0.5
    shear = 0.012 * np.sin(2 * np.pi * 3 * xx) + 0.035 * turb
    v = yy + shear
    bands = 0.5 + 0.4 * np.sin(2 * np.pi * 4 * v) + 0.12 * np.sin(2 * np.pi * 9 * v + 1.3)
    detail = fbm(N, 16, 4, rng)
    val = np.clip(0.75 * bands + 0.25 * detail, 0, 1)
    rgb = ramp(val, [(0, "#9A5A32"), (0.3, "#C08050"), (0.5, "#D9A86A"), (0.72, "#F3E2C0"), (1, "#FFF6E2")])
    # 细红带
    red = np.clip(1 - np.abs(np.sin(2 * np.pi * 2 * (v + 0.06))) / 0.05, 0, 1) * 0.45
    rgb = rgb * (1 - red[..., None]) + hexc("#D9583A") * red[..., None]
    # 卷边高光
    hi = np.clip((fbm(N, 32, 2, rng) - 0.62) * 4, 0, 1) * 0.25
    rgb = rgb + hi[..., None] * (hexc("#FFFFFF") - rgb)
    # 竖排版：圆柱 / 圆台在 Roblox 里是横躺后转 90° 摆的，侧面贴图的 U 轴朝上，横带会变竖条，所以实际贴的是转 90° 的这张
    save("tx_jup_bands_v", np.rot90(rgb).copy())
    return save("tx_jup_bands", rgb)


# ---------------------------------------------------------------- fx_bolt
def bolt():
    W, H = 512, 128
    rng = np.random.default_rng(5)

    def path(x0, y0, x1, y1, disp, depth):
        pts = [(x0, y0), (x1, y1)]
        for _ in range(depth):
            nxt = [pts[0]]
            for (ax, ay), (bx, by) in zip(pts, pts[1:]):
                mx, my = (ax + bx) / 2, (ay + by) / 2 + rng.uniform(-disp, disp)
                nxt += [(mx, my), (bx, by)]
            pts = nxt
            disp *= 0.55
        return pts

    main = path(0, H / 2, W, H / 2, 46, 7)
    branches = []
    for _ in range(4):
        i = rng.integers(8, len(main) - 20)
        ax, ay = main[i]
        bx = ax + rng.uniform(50, 110)
        by = ay + rng.choice([-1, 1]) * rng.uniform(20, 40)
        branches.append(path(ax, ay, bx, min(max(by, 6), H - 6), 12, 5))

    def layer(width, blur):
        im = Image.new("L", (W, H), 0)
        d = ImageDraw.Draw(im)
        d.line(main, fill=255, width=width, joint="curve")
        for b in branches:
            d.line(b, fill=200, width=max(1, width - 2), joint="curve")
        return np.asarray(im.filter(ImageFilter.GaussianBlur(blur)) if blur else im, np.float32) / 255

    core = layer(6, 0.8)
    glow = layer(14, 6)
    halo = layer(24, 14)
    a = np.clip(core + 0.8 * glow + 0.5 * halo, 0, 1)
    w = np.clip(core * 1.2, 0, 1)[..., None]
    rgb = hexc("#7FD8FF") * (1 - w) + hexc("#FFFFFF") * w
    rgb = rgb * 0 + rgb  # 保持形状
    img = save("fx_bolt", np.broadcast_to(rgb, (H, W, 3)), a)
    return img


def preview(ims):
    tiles = []
    for name, im in ims:
        bg = Image.new("RGBA", (300, 300), (26, 22, 52, 255))
        t = im.convert("RGBA").copy()
        t.thumbnail((280, 280))
        bg.alpha_composite(t, ((300 - t.width) // 2, (300 - t.height) // 2))
        tiles.append(bg)
    sheet = Image.new("RGBA", (300 * len(tiles), 300), (0, 0, 0, 255))
    for i, t in enumerate(tiles):
        sheet.paste(t, (300 * i, 0))
    sheet.save(os.path.join(OUT, "_preview.png"))


# ---------------------------------------------------------------- 第二版（12-10 用户反馈：裂纹太密、云带难看）
def lava_crack2():
    """tx_lava_crack2：稀疏的几道主裂纹（大格 Worley，约 2/3 的边保留，断续不成网），细芯 + 收紧的辉光，透明底"""
    rng = np.random.default_rng(71)
    f1, f2 = worley(N, 3, rng, warp=0.45)
    d = f2 - f1
    d = np.abs(d + 0.05 * (fbm(N, 16, 3, rng) - 0.5))
    keep = np.clip((fbm(N, 3, 3, rng) - 0.36) * 5, 0, 1)  # 低频遮罩：一部分裂纹断开
    wid = (0.02 + 0.03 * fbm(N, 4, 2, rng)) * keep
    core = np.clip(1 - d / np.maximum(wid, 1e-4), 0, 1) * (keep > 0.05)
    glow = np.clip(1 - d / 0.12, 0, 1) ** 2 * keep
    rgb = ramp(np.maximum(core, 0.6 * glow), [(0, "#8A1C08"), (0.4, "#FF4A16"), (0.75, "#FFA238"), (1, "#FFF0B8")])
    alpha = np.clip(np.maximum(core, 0.8 * glow), 0, 1)
    return save("tx_lava_crack2", rgb, alpha)


def jup_bands2():
    """tx_jup_bands2：木星云带改版——2 组宽而柔和的带（奶油 / 浅褐 / 中褐，低对比），带边被低频湍流拉成大波浪，
    带内是沿横向拉长的细丝层次（像木星照片里的细纹），去掉细红线、碎噪点"""
    rng = np.random.default_rng(53)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N
    w1 = fbm(N, 2, 3, rng) - 0.5
    v = yy + 0.07 * w1 + 0.015 * np.sin(2 * np.pi * (xx + 2 * w1))
    b = 0.5 + 0.5 * np.sin(2 * np.pi * 2 * v)  # 2 组宽带
    # 横向细丝：一维噪声沿 v 取样（整行一致），再被 x 方向轻微扰动
    k = 64
    lat = rng.random(k).astype(np.float32)
    t = (v % 1) * k
    i0 = np.floor(t).astype(int) % k
    f = t - np.floor(t); f = f * f * (3 - 2 * f)
    fil = lat[i0] * (1 - f) + lat[(i0 + 1) % k] * f
    val = 0.8 * b + 0.2 * fil
    rgb = ramp(val, [(0, "#B07448"), (0.35, "#CF9A66"), (0.6, "#E7C590"), (0.85, "#F5E3C0"), (1, "#FBF2DE")])
    save("tx_jup_bands2_v", np.rot90(rgb).copy())
    return save("tx_jup_bands2", rgb)


def preview2():
    """新旧对比：每张贴图按游戏里的底色叠 2×2 平铺"""
    rows = []
    for old, new, bg in [("tx_lava_crack", "tx_lava_crack2", (40, 22, 18)), ("tx_jup_bands", "tx_jup_bands2", (235, 200, 138))]:
        tiles = []
        for name in (old, new):
            im = Image.open(os.path.join(OUT, name + ".png")).convert("RGBA").resize((200, 200))
            sheet = Image.new("RGBA", (400, 400), bg + (255,))
            for i in range(2):
                for j in range(2):
                    sheet.alpha_composite(im, (200 * i, 200 * j))
            tiles.append(sheet)
        row = Image.new("RGBA", (820, 400), (20, 16, 40, 255))
        row.paste(tiles[0], (0, 0)); row.paste(tiles[1], (420, 0))
        rows.append(row)
    out = Image.new("RGBA", (820, 820), (20, 16, 40, 255))
    out.paste(rows[0], (0, 0)); out.paste(rows[1], (0, 420))
    out.save(os.path.join(OUT, "_preview_v2.png"))


if __name__ == "__main__":
    ims = [("crust", lava_crust()), ("crack", lava_crack()), ("bands", jup_bands()), ("bolt", bolt())]
    preview(ims)
    lava_crack2()
    jup_bands2()
    preview2()
    print("ok", OUT)
