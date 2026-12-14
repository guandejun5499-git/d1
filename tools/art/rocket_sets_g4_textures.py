"""
火箭套装第二期（A-G4 定稿）贴图：土星 · 星环 / 天王星 · 冰晶 / 海王星 · 深渊
  tx_sat_bands_v  六角极涡鼻锥的土星条带（奶油底 + 浅褐 / 深褐 / 淡金几道带，带边轻微起伏），已转 90°（截顶锥侧面 U 轴朝上）
  tx_sat_rings    星环细纹（透明底：只在半径 0.9–1.0 的环带里画几道同心细槽 + 冰屑白点；一片贴图盖满一块环的顶面）
  tx_ice_crack    冰裂纹（透明底，白色细裂纹 + 淡青辉边，稀疏，四方向可平铺）
  tx_wave         浪花（透明底：白色浪线 + 卷浪 + 白沫点，横向可平铺），给鼻锥浪花底座（圆顶，V 轴朝上）
  tx_wave_v       同上转 90°，给燃料舱海水圆柱（侧面 U 轴朝上）
  tx_jelly        水母伞纹（透明底：从顶心往下散开的伞肋 + 伞沿一圈扇贝光边）
  tx_abyss_skin   蝠鲼皮（深蓝底 + 浅蓝斑驳 + 细小亮点，四方向可平铺）
输出：art/textures/rocket_sets/*.png，以及 _preview_g4.png 总览
用法：python tools/art/rocket_sets_g4_textures.py
"""
import os
import sys
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rocket_sets_textures import OUT, N, hexc, fbm, worley, ramp, save  # noqa: E402


def sat_bands_v():
    rng = np.random.default_rng(11)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N
    wob = 0.004 * np.sin(2 * np.pi * (xx * 2 + 0.3)) + 0.008 * (fbm(N, 4, 3, rng) - 0.5)
    v = yy + wob
    val = np.full((N, N), 0.55, np.float32)  # 奶油底
    # 照原画鼻锥：0.6 / 1.1 / 1.5 / 2.1 / 2.4（0.35–2.75 区间里的比例）
    for y0, h, tone in ((0.10, 0.10, 0.25), (0.31, 0.05, 0.0), (0.48, 0.12, 0.25), (0.73, 0.04, 0.0), (0.85, 0.06, 0.8)):
        m = np.clip(1 - np.abs(v - (y0 + h / 2)) / (h / 2), 0, 1)
        m = np.clip(m * 3, 0, 1)
        val = val * (1 - m) + tone * m
    val += 0.05 * (fbm(N, 32, 2, rng) - 0.5)
    rgb = ramp(val, [(0, "#A87A44"), (0.25, "#D8B27A"), (0.55, "#F2DDA4"), (0.8, "#E8C890"), (1, "#FFF3D0")])
    return save("tx_sat_bands_v", np.rot90(rgb).copy())


def sat_rings():
    rng = np.random.default_rng(23)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    r = np.hypot(xx - N / 2 + 0.5, yy - N / 2 + 0.5) / (N / 2)
    band = (r > 0.9) & (r < 1.0)
    groove = np.zeros((N, N), np.float32)
    for r0, w in ((0.918, 0.004), (0.94, 0.007), (0.962, 0.003), (0.982, 0.005)):
        groove = np.maximum(groove, np.clip(1 - np.abs(r - r0) / w, 0, 1))
    speck = (rng.random((N, N)) > 0.9965).astype(np.float32)
    speck = np.asarray(Image.fromarray((speck * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)), np.float32) / 255
    rgb = np.where(speck[..., None] > 0.5, hexc("#FFFFFF"), hexc("#6E4A1E"))
    alpha = np.maximum(groove * 0.55, speck * 0.95) * band
    return save("tx_sat_rings", rgb, alpha)


def ice_crack():
    rng = np.random.default_rng(37)
    f1, f2 = worley(N, 3, rng, warp=0.35)
    d = np.abs(f2 - f1 + 0.04 * (fbm(N, 16, 3, rng) - 0.5))
    keep = np.clip((fbm(N, 3, 3, rng) - 0.4) * 5, 0, 1)
    core = np.clip(1 - d / 0.012, 0, 1) * keep
    glow = np.clip(1 - d / 0.06, 0, 1) ** 2 * keep
    rgb = ramp(core, [(0, "#9FF3FF"), (1, "#FFFFFF")])
    alpha = np.clip(np.maximum(core, 0.45 * glow), 0, 1)
    return save("tx_ice_crack", rgb, alpha)


def wave():
    """横向可平铺：两道浪线（正弦，整数周期），每道浪头往前卷一个白圈，浪线下方一串白沫点"""
    S = 4
    W = N * S
    im = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(im)
    rng = np.random.default_rng(41)
    for row, (y0, amp, ph) in enumerate(((0.3, 0.06, 0.3), (0.75, 0.05, 1.9))):
        pts = [(x, (y0 + amp * math.sin(2 * math.pi * 2 * x / W + ph)) * W) for x in range(-20, W + 21, 8)]
        d.line(pts, fill=255, width=int(0.018 * W), joint="curve")
        for k in range(2):  # 每个周期一个卷浪
            cx = (k / 2 + 0.1 + 0.25 * row) % 1 * W
            cy = (y0 + amp * math.sin(2 * math.pi * 2 * cx / W + ph)) * W - 0.05 * W
            rad = 0.05 * W
            spiral = [(cx + rad * (1 - t / 1.4) * math.cos(t * 2 * math.pi + 0.6), cy + rad * (1 - t / 1.4) * math.sin(t * 2 * math.pi + 0.6))
                      for t in [i / 40 for i in range(41)]]
            d.line(spiral, fill=255, width=int(0.012 * W), joint="curve")
            for _ in range(7):
                fx = cx + rng.uniform(0.02, 0.12) * W
                fy = cy + rng.uniform(0.02, 0.08) * W
                rr = rng.uniform(0.004, 0.009) * W
                d.ellipse([fx - rr, fy - rr, fx + rr, fy + rr], fill=230)
    im = im.resize((N, N), Image.LANCZOS)
    a = np.asarray(im, np.float32) / 255
    glow = np.asarray(im.filter(ImageFilter.GaussianBlur(6)), np.float32) / 255
    alpha = np.clip(np.maximum(a, 0.5 * glow), 0, 1)
    rgb = np.broadcast_to(np.where(a[..., None] > 0.3, hexc("#FFFFFF"), hexc("#BFEFFF")), (N, N, 3))
    save("tx_wave_v", np.rot90(rgb).copy(), np.rot90(alpha).copy())
    return save("tx_wave", rgb, alpha)


def jelly():
    S = 4
    W = N * S
    im = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(im)
    top = (W / 2, -0.1 * W)
    for k in range(-4, 5):  # 伞肋：从顶心往下散开
        bx = W / 2 + k * W / 8.5
        d.line([top, (W / 2 + k * W / 14, 0.45 * W), (bx, W * 0.98)], fill=150, width=int(0.008 * W), joint="curve")
    for k in range(9):  # 伞沿扇贝
        x0 = k * W / 8 - W / 16
        d.arc([x0, 0.86 * W, x0 + W / 8, 1.02 * W], 0, 180, fill=230, width=int(0.012 * W))
    im = im.resize((N, N), Image.LANCZOS)
    a = np.asarray(im, np.float32) / 255
    glow = np.asarray(im.filter(ImageFilter.GaussianBlur(5)), np.float32) / 255
    alpha = np.clip(np.maximum(a, 0.6 * glow), 0, 1)
    rgb = np.broadcast_to(ramp(a, [(0, "#9FF8FF"), (1, "#FFFFFF")]), (N, N, 3))
    return save("tx_jelly", rgb, alpha)


def abyss_skin():
    rng = np.random.default_rng(59)
    base = fbm(N, 4, 5, rng)
    f1, _ = worley(N, 10, rng, warp=0.3)
    mottle = np.clip(1 - f1 / 0.45, 0, 1) ** 2
    val = 0.35 + 0.45 * (base - 0.5) + 0.35 * mottle
    rgb = ramp(val, [(0, "#050B26"), (0.35, "#0A1640"), (0.6, "#1B3A9A"), (0.85, "#2F5BD0"), (1, "#5F8BE8")])
    dots = (rng.random((N, N)) > 0.9985).astype(np.float32)
    dots = np.asarray(Image.fromarray((dots * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(1.2)), np.float32) / 255
    rgb = rgb * (1 - dots[..., None]) + hexc("#7FF7FF") * dots[..., None]
    return save("tx_abyss_skin", rgb)


def preview(items):
    T = 240
    sheet = Image.new("RGBA", (len(items) * (T + 12) + 12, T + 50), (20, 16, 40, 255))
    d = ImageDraw.Draw(sheet)
    for i, (name, bg) in enumerate(items):
        im = Image.open(os.path.join(OUT, name + ".png")).convert("RGBA").resize((T, T))
        tile = Image.new("RGBA", (T, T), bg + (255,))
        tile.alpha_composite(im)
        sheet.paste(tile, (12 + i * (T + 12), 12))
        d.text((12 + i * (T + 12), T + 20), name, fill=(230, 230, 255, 255))
    sheet.save(os.path.join(OUT, "_preview_g4.png"))


if __name__ == "__main__":
    sat_bands_v()
    sat_rings()
    ice_crack()
    wave()
    jelly()
    abyss_skin()
    preview([("tx_sat_bands_v", (242, 221, 164)), ("tx_sat_rings", (233, 215, 174)), ("tx_ice_crack", (143, 230, 245)),
             ("tx_wave", (29, 82, 200)), ("tx_wave_v", (29, 82, 200)), ("tx_jelly", (63, 139, 255)), ("tx_abyss_skin", (0, 0, 0))])
    print("ok", OUT)
