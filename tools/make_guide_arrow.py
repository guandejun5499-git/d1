# 新手引导箭头贴图 v2（12-07 用户给参考图）：细、扁的宽角 ^ 形，白色主体 + 青色描边 + 青色柔光，透明底。
# 输出 art/ui/guide_arrow_v2.png（512×256），打印贴图覆盖的格数（BillboardGui 尺寸用）
import math
from PIL import Image, ImageDraw, ImageFilter

HALF = math.radians(62)               # 臂和中线的夹角（两臂夹角 124°）
S, W, M, GLOW = 1.58, 0.24, 0.08, 0.22  # 外边长、臂宽、描边宽、柔光半径（格）
WHITE, CYAN, GLOWC = (244, 248, 255, 255), (79, 227, 240, 255), (79, 227, 240, 150)
NW, NH, SS = 512, 256, 4

def poly(apex_y, w, s):
    sn, cs = math.sin(HALF), math.cos(HALF)
    A = (0, apex_y); R = (s * sn, apex_y + s * cs); L = (-R[0], R[1])
    Rin = (R[0] - w * cs, R[1] + w * sn); Lin = (-Rin[0], Rin[1])
    Ain = (0, apex_y + w / sn)
    return [A, R, Rin, Ain, Lin, L]

sn, cs = math.sin(HALF), math.cos(HALF)
white = poly(0, W, S)
edge = poly(-M / sn, W + 2 * M, S + M * cs / sn + M)
xs = [p[0] for p in edge]; ys = [p[1] for p in edge]
EXT_W = (max(xs) - min(xs)) + 2 * GLOW * 1.6
EXT_H = EXT_W * NH / NW
cy = (min(ys) + max(ys)) / 2
bw, bh = NW * SS, NH * SS
k = bw / EXT_W
def px(p): return (p[0] * k + bw / 2, (p[1] - cy) * k + bh / 2)

glow = Image.new("RGBA", (bw, bh), (0, 0, 0, 0))
ImageDraw.Draw(glow).polygon([px(p) for p in edge], fill=GLOWC)
glow = glow.filter(ImageFilter.GaussianBlur(GLOW * k * 0.6))
img = Image.new("RGBA", (bw, bh), (0, 0, 0, 0))
img.alpha_composite(glow)
d = ImageDraw.Draw(img)
d.polygon([px(p) for p in edge], fill=CYAN)
d.polygon([px(p) for p in white], fill=WHITE)
img = img.resize((NW, NH), Image.LANCZOS)
img.save("art/ui/guide_arrow_v2.png")
print("EXT studs W=%.3f H=%.3f" % (EXT_W, EXT_H))

# 预览：深 / 浅底，半透明 0.35；右侧一列模拟一串（近大远小）
prev = Image.new("RGB", (NW * 2, NW), (0, 0, 0))
for i, bg in enumerate([(30, 28, 60), (205, 200, 230)]):
    tile = Image.new("RGBA", (NW, NW), bg + (255,))
    for j in range(5):
        s = 1 - j * 0.16
        a = img.resize((int(NW * 0.7 * s), int(NH * 0.7 * s)), Image.LANCZOS)
        a.putalpha(a.getchannel("A").point(lambda v: int(v * 0.65)))
        tile.alpha_composite(a, (int((NW - a.width) / 2), int(NW - 130 - j * 95)))
    prev.paste(tile.convert("RGB"), (i * NW, 0))
prev.save("art/ui/review/guide_arrow_v2_preview.png")
