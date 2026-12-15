"""Export platform PNGs from the approved Paper masters.

Run after export_paper_icon.py: python tool/rook_art/export_paper_platform.py
Android vectors live separately in res/drawable because they are hand-translated
from the same SVG geometry.
"""

from pathlib import Path
from shutil import copyfile

from PIL import Image


ROOT = Path(__file__).resolve().parents[2]
PAPER = ROOT / "assets/brand/paper"
RES = ROOT / "android/app/src/main/res"
WEB = ROOT / "web"


def resized(source: Path, target: Path, size: int, *, white: bool = False) -> None:
    with Image.open(source) as original:
        image = original.convert("RGBA").resize((size, size), Image.Resampling.LANCZOS)
    if white:
        canvas = Image.new("RGBA", (size, size), "#FFFFFF")
        canvas.alpha_composite(image)
        image = canvas.convert("RGB")
    target.parent.mkdir(parents=True, exist_ok=True)
    image.save(target)
    print(target.relative_to(ROOT))


def main() -> None:
    icon = PAPER / "rooko-paper-icon-1024.png"
    eyes = PAPER / "rooko-paper-eyes-1024.png"
    foreground = PAPER / "rooko-paper-foreground-432.png"

    for density, size in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96),
                          ("xxhdpi", 144), ("xxxhdpi", 192)):
        folder = RES / f"mipmap-{density}"
        resized(icon, folder / "ic_launcher.png", size)
        resized(foreground, folder / "ic_launcher_foreground.png", int(size * 2.25))

    # The Android 12 splash icon uses a 240 dp box with a 160 dp circular mask.
    # The adaptive foreground master keeps both eyes inside that inner circle.
    resized(foreground, RES / "drawable-nodpi/rook_splash_icon_foreground.png", 240)
    resized(eyes, RES / "drawable-mdpi/rook_splash_logo.png", 240)

    copyfile(PAPER / "rooko-paper-play-512.png", ROOT / "playstore/icon-512.png")
    resized(icon, WEB / "favicon.png", 32)
    for size in (192, 512):
        resized(icon, WEB / f"icons/Icon-{size}.png", size)
        resized(foreground, WEB / f"icons/Icon-maskable-{size}.png", size, white=True)


if __name__ == "__main__":
    main()
