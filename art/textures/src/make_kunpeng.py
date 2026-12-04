"""M7 星际鲲鹏（12-02，按 art/concept/A-E4b_星际鲲鹏_参考.webp）贴图：PIL + numpy 生成，输出到 art/textures/kp_*.png。
kp_body / kp_body_galaxy：2:1 等距柱状投影，给 UV 球网格（SpecialMesh FileMesh 14255874510）用；
  U = 绕身体一圈（u = 0.5 是背脊），V = 沿身体前后（两极 = 椭球前后端）。上 2/3 深蓝金边碎甲，下 1/3 珍珠白腹 + 纵向鲸喉褶。
  galaxy 版在两侧体侧（u = 0.25 / 0.75）各画一个粉紫旋涡星系。
kp_feather：横向飞羽（左 = 羽根，右 = 羽尖），透明底，上边金缘、白羽轴、羽枝、星点。
kp_membrane：能量翼膜，半透明蓝 + 发光翼脉 + 星座连线。
kp_strand：Beam 用的星尘流线（横向可无缝平铺）。"""
import math, pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = pathlib.Path(__file__).resolve().parents[1]
rng = np.random.default_rng(7)


def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32) / 255


def save(name, rgba):
    img = Image.fromarray((np.clip(rgba, 0, 1) * 255).astype(np.uint8), "RGBA")
    p = OUT / f"{name}.png"
    img.save(p)
    print(p.name, img.size, p.stat().st_size)


# ---------------------------------------------------------------- 鲸身
def voronoi_edges(W, H, nx, ny, seed):
    """横向无缝的 Voronoi（抖动网格取点，避免两点重合出现大块金楔）：返回 (d2-d1, 最近点编号)。
    在半分辨率上算再放大，省时间。"""
    r = np.random.default_rng(seed)
    w, h = W // 2, H // 2
    gx, gy = np.meshgrid(np.arange(nx), np.arange(ny))
    pts = np.stack([(gx + 0.5 + (r.random(gx.shape) - 0.5) * 0.7) * w / nx, (gy + 0.5 + (r.random(gy.shape) - 0.5) * 0.7) * h / ny], -1).reshape(-1, 2)
    n = len(pts)
    allp = np.concatenate([pts, pts - [w, 0], pts + [w, 0]])
    ids = np.concatenate([np.arange(n)] * 3)
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    d1 = np.full((h, w), 1e9, np.float32)
    d2 = np.full((h, w), 1e9, np.float32)
    idx = np.zeros((h, w), np.int32)
    cw = w / nx * 1.6
    for k, (px, py) in enumerate(allp):
        x0, x1 = int(max(0, px - cw * 2)), int(min(w, px + cw * 2))
        if x1 <= x0:
            continue
        d = np.sqrt((xs[:, x0:x1] - px) ** 2 + ((ys[:, x0:x1] - py) * 0.7) ** 2)
        D1, D2, I = d1[:, x0:x1], d2[:, x0:x1], idx[:, x0:x1]
        closer = d < D1
        d2[:, x0:x1] = np.where(closer, D1, np.minimum(D2, d))
        idx[:, x0:x1] = np.where(closer, ids[k], I)
        d1[:, x0:x1] = np.where(closer, d, D1)
    e = Image.fromarray(np.clip((d2 - d1) * 4, 0, 255).astype(np.uint8)).resize((W, H), Image.BILINEAR)
    i = Image.fromarray(idx.astype(np.int32)).resize((W, H), Image.NEAREST)
    return np.array(e, np.float32) / 4 * 2, np.array(i, np.int32)


def body(galaxy):
    W, H = 2048, 1024
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = xs / W, ys / H
    th = (u - 0.5) * 2 * math.pi  # 0 = 背脊，±π = 腹中线
    a = np.abs(th)
    edge, idx = voronoi_edges(W, H, 56, 18, 11)
    rr = np.random.default_rng(3).random(1000)
    # 碎甲底色：深蓝，每块略有明暗 / 偏紫
    navy, navy2, blue = hexc("16216A"), hexc("26368F"), hexc("4A63D8")
    shade = rr[idx % 1000][..., None]
    plate = navy * (1 - shade) + navy2 * shade
    # 每块上缘一抹亮蓝高光（像甲片的反光）
    plate = plate + (blue - plate) * (np.clip(1 - edge / 9, 0, 1) * 0.35)[..., None]
    lit = rr[(idx * 7) % 1000] > 0.94  # 少数甲片发青光
    plate = np.where(lit[..., None], plate * 0.78 + hexc("5FD4FF") * 0.22, plate)
    gold = hexc("FFC94D")
    gl = np.clip(1 - (edge - 0.8) / 1.6, 0, 1)[..., None]  # 金色碎甲缝
    plate = plate * (1 - gl) + gold * gl
    # 腹部：珍珠白 + 纵向喉褶（等 U 间距的竖线）
    belly = hexc("EEF1FA") * 0.92 + hexc("D9DEF5") * 0.08
    groove_phase = (u * 2048 / 22) % 1
    groove = np.clip(1 - np.abs(groove_phase - 0.5) / 0.09, 0, 1)
    belly = belly * (1 - groove[..., None] * 0.32) + hexc("9AA6D6") * (groove[..., None] * 0.32)
    # 腹 / 背分界：|θ| 约 118° 往下是白腹，中间一道金线
    t = np.clip((a - math.radians(112)) / math.radians(10), 0, 1)[..., None]
    col = plate * (1 - t) + belly * t
    line = np.clip(1 - np.abs(a - math.radians(114)) / math.radians(1.6), 0, 1)[..., None]
    col = col * (1 - line * 0.9) + gold * line * 0.9
    # 背上星点
    stars = np.zeros((H, W), np.float32)
    n = 900
    sx, sy = rng.integers(0, W, n), rng.integers(0, H, n)
    for x, y in zip(sx, sy):
        if abs((x / W - 0.5) * 360) < 110:
            stars[y, x] = rng.random() * 0.8 + 0.2
    st = np.array(Image.fromarray((stars * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)), np.float32) / 255 * 3
    col = col + np.clip(st, 0, 1)[..., None] * hexc("DDE6FF")
    if galaxy:
        for cu in (0.272, 0.728):
            col = add_galaxy(col, u, v, cu, 0.5, 0.11, 0.24, cu < 0.5)
    rgba = np.concatenate([np.clip(col, 0, 1), np.ones((H, W, 1), np.float32)], axis=2)
    return rgba


def add_galaxy(col, u, v, cu, cv, ru, rv, flip):
    du = (u - cu) / ru
    dv = (v - cv) / rv
    r = np.sqrt(du ** 2 + dv ** 2)
    phi = np.arctan2(dv, du) * (-1 if flip else 1)
    arms = 0.5 + 0.5 * np.cos(2 * phi - 5.2 * np.log(r + 1e-3))
    arms = arms ** 3
    fall = np.exp(-(r / 0.55) ** 2)
    core = np.exp(-(r / 0.13) ** 2)
    halo = np.exp(-(r / 0.7) ** 2) * 0.22
    inside = (r < 1.0)
    pink, violet, white = hexc("FF6FD8"), hexc("A46BFF"), hexc("FFFFFF")
    mix = np.clip(r * 1.4, 0, 1)[..., None]
    armc = pink * (1 - mix) + violet * mix
    glow = (arms * fall * 1.3)[..., None] * armc + core[..., None] * white * 1.4 + halo[..., None] * violet
    glow = glow * inside[..., None]
    # 星系里的亮星
    g = col + glow
    return g


# ---------------------------------------------------------------- 飞羽
def feather():
    W, H = 1024, 256
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    x = xs / W
    # 羽片轮廓：根部窄、中段宽、羽尖尖
    half = (np.sin(np.clip(x, 0, 1) * math.pi) ** 0.7) * (1 - x ** 6) * 0.46 + 0.04 * (x < 0.08)
    cy = 0.47 + 0.03 * x  # 羽轴略下弯
    dy = (ys / H - cy)
    inside = np.abs(dy) < half
    edgeDist = (half - np.abs(dy)) * H
    base, mid, tip = hexc("3048C8"), hexc("8FA8FF"), hexc("EAE4FF")
    t = x[..., None]
    col = np.where(t < 0.55, base * (1 - t / 0.55) + mid * (t / 0.55), mid * (1 - (t - 0.55) / 0.45) + tip * ((t - 0.55) / 0.45))
    # 羽枝：斜向细纹
    barb = 0.5 + 0.5 * np.sin((xs * 0.9 + np.abs(dy * H) * 1.6) * 0.32)
    col = col * (0.86 + 0.14 * barb[..., None])
    # 上缘金边，下缘亮紫边
    top = inside & (dy < 0) & (edgeDist < 7)
    bot = inside & (dy > 0) & (edgeDist < 5)
    col = np.where(top[..., None], hexc("FFD36A"), col)
    col = np.where(bot[..., None], hexc("C9B8FF"), col)
    # 白羽轴
    shaft = np.abs(dy * H) < (3.2 * (1 - x * 0.7))
    col = np.where((shaft & inside & (x < 0.96))[..., None], hexc("FFFFFF"), col)
    alpha = np.where(inside, 0.88 - 0.25 * (x > 0.85) * (x - 0.85) / 0.15, 0)
    alpha = np.where(top | bot | (shaft & inside), 1.0, alpha)
    rgba = np.concatenate([col, alpha[..., None]], axis=2).astype(np.float32)
    # 星点
    for _ in range(70):
        px, py = rng.integers(0, W), rng.integers(0, H)
        if inside[py, px]:
            s = rng.random() * 2.2 + 0.8
            y0, y1, x0, x1 = max(0, int(py - s)), min(H, int(py + s) + 1), max(0, int(px - s)), min(W, int(px + s) + 1)
            rgba[y0:y1, x0:x1, :3] = 1
            rgba[y0:y1, x0:x1, 3] = 1
    save("kp_feather", rgba)


# ---------------------------------------------------------------- 能量翼膜
def membrane():
    W, H = 1024, 512
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    x, y = xs / W, ys / H
    col = hexc("3A5BE0") * (1 - y[..., None]) + hexc("7D6BFF") * y[..., None]
    alpha = 0.42 + 0.18 * (1 - y)
    # 发光翼脉：从左上（翼根前缘）往右下呈扇形发散的曲线
    veins = np.zeros((H, W), np.float32)
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)
    for k in range(9):
        a0 = 0.06 + k * 0.11
        pts = []
        for i in range(60):
            t = i / 59
            px = t * W
            py = (0.04 + a0 * t ** 0.8 + 0.03 * math.sin(t * 7 + k)) * H
            pts.append((px, py))
        d.line(pts, fill=255, width=3)
    # 星座：亮点 + 细连线
    stars = [(rng.random() * W, rng.random() * H) for _ in range(26)]
    for i in range(len(stars) - 1):
        if math.dist(stars[i], stars[i + 1]) < 260:
            d.line([stars[i], stars[i + 1]], fill=120, width=1)
    for sx, sy in stars:
        d.ellipse([sx - 3, sy - 3, sx + 3, sy + 3], fill=255)
    veins = np.array(img, np.float32) / 255
    glow = np.array(img.filter(ImageFilter.GaussianBlur(5)), np.float32) / 255
    col = col + (veins * 0.9 + glow * 0.8)[..., None] * hexc("BFE8FF")
    alpha = np.clip(alpha + veins * 0.5 + glow * 0.3, 0, 1)
    # 细碎星尘
    dust = (rng.random((H, W)) > 0.9975).astype(np.float32)
    col = col + dust[..., None]
    alpha = np.clip(alpha + dust, 0, 1)
    # 四周渐隐
    fade = np.clip(np.minimum.reduce([x / 0.05, (1 - x) / 0.08, y / 0.04, (1 - y) / 0.12]), 0, 1)
    rgba = np.concatenate([np.clip(col, 0, 1), (alpha * fade)[..., None]], axis=2)
    save("kp_membrane", rgba)


# ---------------------------------------------------------------- 星尘流线（Beam）
def strand():
    W, H = 1024, 128
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)
    for k in range(7):
        amp = 10 + k * 4
        ph = k * 1.3
        f = (k % 3) + 1  # 整数周期 → 横向无缝
        w = 3 if k < 3 else 2
        pts = [(x, H / 2 + amp * math.sin(2 * math.pi * f * x / W + ph)) for x in range(0, W + 1, 4)]
        d.line(pts, fill=255 if k < 3 else 170, width=w)
    lines = np.array(img, np.float32) / 255
    glow = np.array(img.filter(ImageFilter.GaussianBlur(6)), np.float32) / 255
    ys = np.mgrid[0:H, 0:W][0].astype(np.float32) / H
    env = np.clip(1 - np.abs(ys - 0.5) / 0.5, 0, 1) ** 0.8
    col = hexc("B9B2FF") * (1 - lines[..., None]) + hexc("FFFFFF") * lines[..., None]
    a = np.clip(lines + glow * 0.9, 0, 1) * env
    # 星点
    st = np.zeros((H, W), np.float32)
    for _ in range(60):
        st[rng.integers(8, H - 8), rng.integers(0, W)] = 1
    st = np.array(Image.fromarray((st * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.3)), np.float32) / 255 * 4
    a = np.clip(a + st, 0, 1)
    col = col + st[..., None]
    save("kp_strand", np.concatenate([np.clip(col, 0, 1), a[..., None]], axis=2))


def galaxy_overlay():
    """12-03 v2：体侧「体内星云」（按原画细节图：倾斜的椭圆旋涡星系，暖白核心 → 粉紫内臂 → 蓝色外臂，
    臂上串着星点；盘底透明，只留旋臂、核心和星点）。透明底，两侧各一个（左右镜像）。
    贴在 Seg_4 外的 UV 球壳上：壳宽约 56.5（周长按 177 算）、长 118、中心比星系靠前 10 格，
    所以星系中心 v = 0.5 + 10/118，v 增大 = 往尾。星系完全收在壳高出鲸身的范围里（沿身体 ±26 格内淡出到 0），
    不会再被相邻鲸身切出直边。"""
    W, H = 2048, 1024
    CIRC, LEN = 177.0, 118.0
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = (xs + 0.5) / W, (ys + 0.5) / H
    s_ = (v - (0.5 + 10 / LEN)) * LEN  # 沿身体（格），+ = 往尾
    A, B, tilt = 27.0, 16.5, math.radians(12)  # 半长轴（沿身体）、半短轴（绕身体）、前端上翘
    core_c, pink, violet, blue, deep = hexc("FFF1E0"), hexc("FF86D6"), hexc("A86BFF"), hexc("5C7CFF"), hexc("120C3E")
    prem = np.zeros((H, W, 3), np.float32)
    alpha = np.zeros((H, W), np.float32)
    srng = np.random.default_rng(21)
    for cu in (0.272, 0.728):
        up = 1 if cu < 0.5 else -1  # u 往 0.5 走 = 往背上
        h_ = (u - cu) * CIRC * up  # 绕身体（格），+ = 往背
        e1 = (-math.cos(tilt), math.sin(tilt))  # 长轴：往头 + 微微往上
        e2 = (math.sin(tilt), math.cos(tilt))
        x = (s_ * e1[0] + h_ * e1[1]) / A
        y = (s_ * e2[0] + h_ * e2[1]) / B
        r = np.sqrt(x * x + y * y)
        phi = np.arctan2(y, x) * (1 if cu < 0.5 else -1)
        lr = np.log(r + 1e-3)
        arms = (0.5 + 0.5 * np.cos(2 * phi - 6.5 * lr)) ** 4  # 两条主臂，卷 2 圈多
        fil = (0.5 + 0.5 * np.cos(2 * phi - 6.5 * lr + 1.2)) ** 10 * 0.45  # 主臂旁的细丝
        fine = 0.75 + 0.25 * np.sin(phi * 9 + r * 40)  # 臂上的明暗颗粒
        prof = np.exp(-(r / 0.9) ** 2)
        core = np.exp(-(r / 0.09) ** 2) + 0.35 * np.exp(-(r / 0.2) ** 2)
        edge = np.clip((1.0 - r) / 0.3, 0, 1) ** 2  # r 0.7 → 1.0 柔和淡出，壳边缘以内就到 0
        t = np.clip(r / 0.95, 0, 1)[..., None]
        armc = np.where(t < 0.35, core_c * (1 - t / 0.35) + pink * (t / 0.35),
                        np.where(t < 0.65, pink * (1 - (t - 0.35) / 0.3) + violet * ((t - 0.35) / 0.3),
                                 violet * (1 - (t - 0.65) / 0.35) + blue * ((t - 0.65) / 0.35)))
        ga = np.clip(((arms + fil) * fine * prof * 1.9 + core * 1.4) * edge, 0, 1)
        glow = armc * ((arms + fil) * fine * prof * 1.9)[..., None] + core_c * core[..., None] * 1.3
        glow = glow * edge[..., None]
        ad = 0 * edge  # 12-03 用户：星系后面不要黑底，盘底完全透明（原为 0.62 的深色盘）
        prem = prem + deep * ad[..., None] * (1 - ga[..., None]) + glow
        alpha = np.maximum(alpha, np.clip(ad + ga, 0, 1))
        # 星点：顺着旋臂撒，外圈偏蓝白、内圈偏粉
        wgt = ((arms + fil) * np.exp(-(r / 0.8) ** 2) * (r < 0.95)).ravel()
        wgt = wgt / wgt.sum()
        pick = srng.choice(W * H, 520, p=wgt)
        st = np.zeros((H, W), np.float32)
        st.ravel()[pick] = srng.random(520) * 0.7 + 0.3
        st = np.array(Image.fromarray((st * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.0)), np.float32) / 255 * 4
        st = np.clip(st, 0, 1)
        sc = np.where(t < 0.5, pink * 0.4 + 0.6, blue * 0.35 + 0.65)
        prem = prem + sc * st[..., None]
        alpha = np.maximum(alpha, st)
    col = np.where(alpha[..., None] > 1e-4, prem / np.maximum(alpha[..., None], 1e-4), 0)
    save("kp_galaxy", np.concatenate([np.clip(col, 0, 1), alpha[..., None]], axis=2))



def galaxy_cap():
    """12-03 v3：会转的体内星云（用户「星云可以转」）。星系画在 UV 球的赤道点（u = 0.5, v = 0.5，
    对应 texEll 的 cf +Y）周围：星云球半径 30，绕穿过这一点的轴转动时几何不变、贴图跟着转。
    （不画在极点：极点处网格三角形挤成一圈，核心会糊掉、星点看不见。）
    星系半径 RG = 20 格，正面圆形旋涡；暖白核心 → 粉 → 浅紫 → 浅蓝两条主臂 + 细丝 + 星点，底透明，r 0.75 → 1 淡出。
    先在正方形盘面图里画，再按球面角距离精确重采样成等距柱状（星点不会被拉扁）。"""
    RC, RG = 30.0, 20.0
    N = 1024
    g = (np.mgrid[0:N, 0:N].astype(np.float32) + 0.5) / N * 2.1 - 1.05  # 盘面坐标，单位 = RG
    y, x = g[0], g[1]
    r = np.sqrt(x * x + y * y)
    phi = np.arctan2(y, x)
    lr = np.log(r + 1e-3)
    core_c, pink, violet, blue = hexc("FFF1E0"), hexc("FF8EDA"), hexc("D2A6FF"), hexc("B8D4FF")
    arms = (0.5 + 0.5 * np.cos(2 * phi - 6.5 * lr)) ** 4
    fil = (0.5 + 0.5 * np.cos(2 * phi - 6.5 * lr + 1.2)) ** 10 * 0.45
    fine = 0.75 + 0.25 * np.sin(phi * 9 + r * 40)
    prof = np.exp(-(r / 1.3) ** 2)
    core = np.exp(-(r / 0.08) ** 2) + 0.3 * np.exp(-(r / 0.18) ** 2)
    edge = np.clip((1.0 - r) / 0.25, 0, 1) ** 2
    t = np.clip(r / 0.95, 0, 1)[..., None]
    armc = np.where(t < 0.35, core_c * (1 - t / 0.35) + pink * (t / 0.35),
                    np.where(t < 0.65, pink * (1 - (t - 0.35) / 0.3) + violet * ((t - 0.35) / 0.3),
                             violet * (1 - (t - 0.65) / 0.35) + blue * ((t - 0.65) / 0.35)))
    ga = np.clip(((arms + fil) * fine * prof * 2.3 + core * 1.4) * edge, 0, 1)
    prem = (armc * ((arms + fil) * fine * prof * 2.3)[..., None] + core_c * core[..., None] * 1.3) * edge[..., None]
    alpha = ga
    srng = np.random.default_rng(21)
    wgt = ((arms + fil) * np.exp(-(r / 0.8) ** 2) * (r < 0.92)).ravel()
    pick = srng.choice(N * N, 650, p=wgt / wgt.sum())
    st = np.zeros((N, N), np.float32)
    st.ravel()[pick] = srng.random(650) * 0.7 + 0.3
    st = np.clip(np.array(Image.fromarray((st * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.6)), np.float32) / 255 * 5, 0, 1)
    sc = np.where(t < 0.5, pink * 0.4 + 0.6, blue * 0.35 + 0.65)
    prem = prem + sc * st[..., None]
    alpha = np.maximum(alpha, st)
    disc = np.concatenate([prem, alpha[..., None]], axis=2)
    # 等距柱状 → 球面方向（cf 坐标：+Z 是 v = 0 的极点，u = 0.5 是 +Y）→ 到 +Y 的角距离 α、绕 +Y 的方位 β
    W, H = 2048, 1024
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = (xs + 0.5) / W, (ys + 0.5) / H
    psi = v * math.pi
    az = (u - 0.5) * 2 * math.pi
    dx, dy, dz = np.sin(psi) * np.sin(az), np.sin(psi) * np.cos(az), np.cos(psi)
    alpha_ang = np.arccos(np.clip(dy, -1, 1))
    beta = np.arctan2(dz, dx)
    d = alpha_ang * RC / RG  # 到星系中心的弧长，单位 = RG
    px = d * np.cos(beta)
    py = d * np.sin(beta)
    fx = (px + 1.05) / 2.1 * N - 0.5
    fy = (py + 1.05) / 2.1 * N - 0.5
    inside = (d < 1.04)
    x0 = np.clip(np.floor(fx).astype(int), 0, N - 2)
    y0 = np.clip(np.floor(fy).astype(int), 0, N - 2)
    ax = np.clip(fx - x0, 0, 1)[..., None]
    ay = np.clip(fy - y0, 0, 1)[..., None]
    smp = (disc[y0, x0] * (1 - ax) * (1 - ay) + disc[y0, x0 + 1] * ax * (1 - ay)
           + disc[y0 + 1, x0] * (1 - ax) * ay + disc[y0 + 1, x0 + 1] * ax * ay)
    smp = smp * inside[..., None]
    a = smp[..., 3]
    col = np.where(a[..., None] > 1e-4, smp[..., :3] / np.maximum(a[..., None], 1e-4), 0)
    save("kp_galaxy_cap", np.concatenate([np.clip(col, 0, 1), np.clip(a, 0, 1)[..., None]], axis=2))
    # 盘面预览
    return disc


if __name__ == "__main__":
    save("kp_body", body(False))
    save("kp_body_galaxy", body(True))
    feather()
    membrane()
    strand()
    galaxy_overlay()
    galaxy_cap()
