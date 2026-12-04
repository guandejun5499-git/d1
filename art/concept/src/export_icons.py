"""把 ui_kit 的 Roblox 风格图标导出成 512 × 512 透明底 PNG（art/ui/icons/），供上传到 Roblox 用。"""
import sys, pathlib, subprocess
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from ui_kit import *

NAMES = ["coin", "coins", "robux", "clover", "dice", "book", "bag", "basket", "egg", "potion", "rocket", "planet",
         "x2", "lock", "gift", "trophy", "crown", "star", "wrench", "gear", "bot"]
OUTDIR = pathlib.Path(__file__).resolve().parents[2] / "ui" / "icons"
S = 512


NEW_1201 = ["nose", "tank", "engine", "fins", "egg_moon", "egg_jupiter", "egg_neptune"]  # 12-01 补：部位 4 + 蛋 3


def main(names=None):
    OUTDIR.mkdir(parents=True, exist_ok=True)
    tmp = pathlib.Path(__file__).parent / "_icon.html"
    for n in names or (NAMES + NEW_1201):
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{S}" height="{S}" viewBox="0 0 {S} {S}"><defs>{defs_ui()}</defs>'
               f'{vicon(n, S/2, S/2 - 8, S * 0.9)}</svg>')
        tmp.write_text(f'<!doctype html><html><head><meta charset="utf-8"><style>html,body{{margin:0;background:transparent}}svg{{display:block}}</style></head><body>{svg}</body></html>', encoding="utf-8")
        out = OUTDIR / f"icon_{n}.png"
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1", "--default-background-color=00000000",
                        f"--window-size={S},{S}", f"--screenshot={out}", tmp.resolve().as_uri()], check=True, capture_output=True)
        print(out.name, out.stat().st_size)
    tmp.unlink()


if __name__ == "__main__":
    main()
