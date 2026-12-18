"""Draws the DMG window's background: white, an arrow from the app to
Applications, a hint, and the RePass Cloud logo.

    python3 scripts/dmg/background.py <out-dir> <version>

Writes background.png (660 x 420) and background@2x.png (1320 x 840).
make-dmg.sh joins them into one TIFF so Retina screens get the sharp one.
Every drawing is made at 4x and scaled down, so edges stay smooth.
Positions must match icon_locations in settings.py. White, because Finder
draws the icon labels dark on any background picture, even in Dark Mode.
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
LOGO = ROOT / "assets/brand/repasscloud-logo-white.png"
FONT = "/System/Library/Fonts/SFNS.ttf"

WIDTH, HEIGHT = 660, 420  # the window's content, in points
APP_X, APPS_X, ICON_Y = 170, 490, 170  # icon centres; see settings.py
SCALE = 4  # drawn at 4x, saved at 1x and 2x

BACKGROUND = (255, 255, 255)
HINT = (92, 92, 100)
FAINT = (150, 150, 158)
INK = (24, 24, 28)  # the wordmark, white in the logo file
WORDMARK_X = 218  # where the wordmark starts in the logo file
# The RePass Cloud mark's gradient, from its corners.
ORANGE, PINK, PURPLE = (248, 176, 40), (226, 94, 150), (176, 52, 228)


def font(size: float, weight: str) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(FONT, round(size * SCALE))
    f.set_variation_by_name(weight)
    return f


def gradient(t: float) -> tuple[int, int, int]:
    a, b, t = (ORANGE, PINK, t * 2) if t < 0.5 else (PINK, PURPLE, t * 2 - 1)
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def arrow(img: Image.Image) -> None:
    """A rounded shaft and head between the icons, in the logo's colours."""
    s = SCALE
    left, right, y = (APP_X + 92) * s, (APPS_X - 92) * s, ICON_Y * s
    thick, head = 7 * s, 20 * s
    mask = Image.new("L", img.size)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle(
        (left, y - thick / 2, right - head * 0.6, y + thick / 2), radius=thick / 2, fill=255
    )
    draw.polygon([(right - head, y - head * 0.8), (right, y), (right - head, y + head * 0.8)], fill=255)
    paint = Image.new("RGB", img.size)
    px = ImageDraw.Draw(paint)
    for x in range(left, right + 1):
        px.line([(x, 0), (x, img.height)], fill=gradient((x - left) / (right - left)))
    img.paste(paint, mask=mask)


def text(img: Image.Image, y: float, words: str, size: float, colour, weight: str) -> None:
    draw = ImageDraw.Draw(img)
    draw.text((WIDTH * SCALE / 2, y * SCALE), words, font=font(size, weight), fill=colour, anchor="mm")


def logo(img: Image.Image) -> None:
    mark = Image.open(LOGO).convert("RGBA")
    words = mark.crop((WORDMARK_X, 0, mark.width, mark.height))
    ink = Image.new("RGBA", words.size, INK + (255,))
    ink.putalpha(words.getchannel("A"))
    mark.paste(ink, (WORDMARK_X, 0))
    w = 150 * SCALE  # points wide
    mark = mark.resize((w, round(mark.height * w / mark.width)), Image.LANCZOS)
    img.paste(mark, ((img.width - mark.width) // 2, 355 * SCALE - mark.height // 2), mark)


def main() -> None:
    out, version = Path(sys.argv[1]), sys.argv[2]
    img = Image.new("RGB", (WIDTH * SCALE, HEIGHT * SCALE), BACKGROUND)
    arrow(img)
    text(img, 290, "Drag My Little CRM to Applications to install", 13, HINT, "Regular")
    text(img, 312, f"Version {version}", 11, FAINT, "Regular")
    logo(img)
    for factor, name in ((1, "background.png"), (2, "background@2x.png")):
        img.resize((WIDTH * factor, HEIGHT * factor), Image.LANCZOS).save(out / name, dpi=(72 * factor,) * 2)


if __name__ == "__main__":
    main()
