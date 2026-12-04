"""M8 拾取物贴图（按原画 A-E4「拾取物」栏）。输出到 art/textures/：
  pk_coin.png      光球里的金币币面：奶白外圈 + 左上亮右下橙的渐变 + 深色内圈线 + 平涂金心
  pk_clover.png    幸运药水正面的四叶草：四个白色圆 + 中心绿点
  pk_scale.png     鲲鳞正面：上圆下尖的鳞片，白边，左上浅蓝 → 淡紫 → 右下粉渐变，竖脉 + 弧线，右上四角星
  pk_scale_rim.png 鲲鳞同形状的纯白剪影（叠在正反面之间做出白色厚边）
全部透明底、4 倍超采样抗锯齿。
"""
import math
import os

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..")
SS = 4


def hexc(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32)


def grid(n):
    """返回 -1..1 的 x, y 网格（超采样）。"""
    m = n * SS
    c = (np.arange(m) + 0.5) / m * 2 - 1
    return np.meshgrid(c, c)


def save(rgb, a, n, name):
    img = np.dstack([np.clip(rgb, 0, 255), np.clip(a, 0, 1) * 255]).astype(np.float32)
    img = img.reshape(n, SS, n, SS, 4)
    # 预乘 alpha 下采样，避免透明边发黑
    al = img[..., 3:4] / 255.0
    col = (img[..., :3] * al).mean(axis=(1, 3))
    al = al.mean(axis=(1, 3))
    col = np.where(al > 0, col / np.maximum(al, 1e-6), 0)
    out = np.dstack([col, al * 255]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(os.path.join(OUT, name))
    print("wrote", name)


def mix(a, b, t):
    t = np.clip(t, 0, 1)[..., None]
    return a * (1 - t) + b * t


def coin(n=512):
    x, y = grid(n)
    r = np.hypot(x, y)
    a = (r <= 0.97).astype(np.float32)
    # 主体：左上亮（近白）→ 金 → 右下橙
    d = (x + y) / 2 * 0.5 + 0.5  # 0 左上 → 1 右下
    hl = np.exp(-(((x + 0.35) ** 2 + (y + 0.4) ** 2) / 0.12))
    rgb = mix(hexc("FFD45A"), hexc("F7962A"), (d - 0.35) / 0.65)
    rgb = mix(rgb, hexc("FFF8E2"), hl * 0.95)
    # 奶白外圈
    rim = (r > 0.86).astype(np.float32)
    rgb = mix(rgb, hexc("FFF1C2"), rim)
    rgb = mix(rgb, hexc("FFE6A0"), ((r > 0.84) & (r <= 0.86)).astype(np.float32))
    # 内圈：深棕描线 + 平涂金心
    inner = r <= 0.46
    rgb = np.where(inner[..., None], hexc("FFC23A"), rgb)
    ring = (r > 0.43) & (r <= 0.49)
    rgb = np.where(ring[..., None], hexc("9C6A12"), rgb)
    save(rgb, a, n, "pk_coin.png")


def clover(n=256):
    x, y = grid(n)
    a = np.zeros_like(x)
    rgb = np.zeros(x.shape + (3,), np.float32) + hexc("EFFFF2")
    for cx, cy in ((-0.42, -0.42), (0.42, -0.42), (-0.42, 0.42), (0.42, 0.42)):
        a = np.maximum(a, (np.hypot(x - cx, y - cy) <= 0.5).astype(np.float32))
    core = np.hypot(x, y) <= 0.16
    a = np.maximum(a, (np.hypot(x, y) <= 0.3).astype(np.float32))
    rgb = np.where(core[..., None], hexc("38C862"), rgb)
    save(rgb, a, n, "pk_clover.png")


def scale_mask(x, y, grow=0.0):
    """鳞片形状：上端圆尖、下端锐尖，最宽处略偏上。y 向下为正，-1 顶 → 1 底。"""
    yy = y / 0.96
    w = np.where(yy < -0.15,
                 np.clip(1 - ((yy + 0.15) / 0.85) ** 2, 0, None) ** 0.62,
                 np.clip(1 - ((yy + 0.15) / 1.15) ** 2, 0, None) ** 1.05)
    w = w * 0.74 + grow
    return (np.abs(x) <= w) & (np.abs(yy) <= 1 + grow)


def scale(n=512):
    x, y = grid(n)
    outer = scale_mask(x, y)
    # 内缩一圈做白边
    inner = scale_mask(x / 0.92, (y - 0.01) / 0.93)
    d = (x * 0.55 + y * 0.45) * 0.5 + 0.5  # 左上 0 → 右下 1
    rgb = mix(hexc("AFC6FF"), hexc("C9A0FF"), d / 0.45)
    rgb = mix(rgb, hexc("FF78C8"), (d - 0.45) / 0.4)
    # 白边
    rgb = np.where((outer & ~inner)[..., None], hexc("FFFFFF"), rgb)
    lc = hexc("F3E6FF")
    # 竖脉
    vein = inner & (np.abs(x - 0.0) <= 0.014) & (y > -0.72) & (y < 0.74)
    # 弧线（笑脸弧）：两端 y≈-0.15、中间最低 y≈0，和竖脉交叉
    arc = inner & (np.abs(x) <= 0.56) & (np.abs(y - (0.02 - 0.55 * x ** 2)) <= 0.014)
    rgb = mix(rgb, lc, (vein | arc).astype(np.float32) * 0.9)
    # 右上四角星
    sx, sy = x - 0.36, y + 0.42
    ax, ay = np.abs(sx), np.abs(sy)
    star = (np.sqrt(ax) + np.sqrt(ay)) <= math.sqrt(0.2)
    rgb = np.where((star & inner)[..., None], hexc("FFFFFF"), rgb)
    save(rgb, outer.astype(np.float32), n, "pk_scale.png")
    save(np.zeros(x.shape + (3,), np.float32) + 255, outer.astype(np.float32), n, "pk_scale_rim.png")


if __name__ == "__main__":
    coin()
    clover()
    scale()
