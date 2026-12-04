"""A-D4 第 4–5 档部件 · 定稿（用户 11-30 选定）：史诗用 A 版（能量科技），传说用 B 版（日冕天体）。
版面沿用 a_d4_parts.py；A 版部件表要在导入 B 版脚本之前取出（B 版脚本导入时会覆盖 A 的全局参数）。"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import a_d4_parts as A
EPIC_A = list(A.PARTS[:4])
EPIC_RULE = A.RULES[0]
import a_d4_parts_b as B  # noqa: E402  导入即覆盖 A.PARTS / A.RULES 等
from common import render  # noqa: E402

A.PARTS = EPIC_A + list(A.PARTS[4:])


def rocket_final(cx, gy, s, tier):
    if tier == 4:
        return (A.engine_ion(cx, gy, s) + A.fins_blade(cx, gy - 3.4 * s, s, False) + A.tank_cryo(cx, gy - 3.4 * s, s)
                + A.nose_meteor(cx, gy - 11.4 * s, s))
    return (B.engine_prism(cx, gy, s) + B.fins_light(cx, gy - 3.4 * s, s, False) + B.tank_gyro(cx, gy - 3.4 * s, s)
            + B.nose_corona(cx, gy - 11.4 * s, s))


A.rocket = rocket_final
A.VERSION = "定稿"
A.VERSION_SUB = "史诗用 A 版 · 传说用 B 版（11-30 用户选定）"
A.THEME = ("紫色能量环 + 发光边", "白金流线 + 日冕光轮 + 星座连线")
A.OUT_NAME = "A-D4_第4-5档部件_定稿.png"
A.ROCKET_LABELS = (("全史诗", "流星 · 冷凝 · 离子 · 鳍刃"), ("全传说", "日冕 · 陀螺 · 棱镜 · 光翼"))
A.RULES = [EPIC_RULE,
           ("#FFD27A", "传说 · 第 5 档", ["白金流线 + 背后日冕光轮（慢转）", "星座连线刻纹；彩虹只在棱镜和光边"]),
           ("#9FF3FF", "尾焰", ["史诗直筒紫色离子束 E05CFF / FFE0FF", "传说金核 FFB347 / FFF4C2 + 棱镜彩虹分光"]),
           ("#7CF29A", "尺寸与预算", ["高度沿用第 3 档，组装舱和演出不用改", "每件发光件 ≤ 6、粒子发射器 ≤ 2；光轮用一张贴图", "部件台上悬浮展示时翼板折起"])]

if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parents[1] / A.OUT_NAME
    render(A.build(), A.W, A.H, str(out))
    print(out)
