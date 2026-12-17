"""App Store product page artwork (header and search results), from the App
Store screenshots in docs/app-store/screenshots. No text, so it suits every
language. Key content sits inside Apple's safe area for each size; the rest is
background that may be cropped.

    python3 tool/store_listing/app_store_art.py [--guides]

--guides also writes copies with the safe area outlined, for checking.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
SHOTS = ROOT / 'docs/app-store/screenshots'
OUT = ROOT / 'docs/app-store/artwork'

# name: (size, safe area as x, y, width, height), from Apple's "Creative assets
# specifications" (17 December 2026).
ASSETS = {
    'universal-5244x2950': ((5244, 2950), (1921, 660, 1402, 962)),
    'header-3840x1646': ((3840, 1646), (1097, 493, 1646, 661)),
    'search-3840x2560': ((3840, 2560), (836, 765, 2168, 1030)),
}

TOP = (49, 93, 206)      # AppTheme.seed
BOTTOM = (18, 34, 92)


def background(size):
    w, h = size
    img = Image.new('RGB', (1, 2))
    img.putpixel((0, 0), TOP)
    img.putpixel((0, 1), BOTTOM)
    return img.resize((w, h), Image.BILINEAR)


def card(shot, height, radius_ratio):
    """A screenshot scaled to [height], with rounded corners and a shadow."""
    img = Image.open(shot).convert('RGB')
    width = round(img.width * height / img.height)
    img = img.resize((width, height), Image.LANCZOS)
    radius = round(width * radius_ratio)
    mask = Image.new('L', img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, width - 1, height - 1), radius, fill=255)
    pad = round(height * 0.08)
    shadow = Image.new('RGBA', (width + 2 * pad, height + 2 * pad), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        (pad, pad + pad // 3, pad + width, pad + height + pad // 3), radius, fill=(0, 0, 0, 110))
    shadow = shadow.filter(ImageFilter.GaussianBlur(pad / 3))
    shadow.paste(img, (pad, pad), mask)
    return shadow, pad


def paste(canvas, item, centre_x, centre_y):
    img, _ = item
    canvas.paste(img, (round(centre_x - img.width / 2), round(centre_y - img.height / 2)), img)


def shot(model, name):
    """An English screenshot: {number}-{model}-{language}-{screen}.png."""
    number, screen = name.split('-', 1)
    return SHOTS / model / f'{number}-{model}-en-{screen}.png'


def glow(canvas, centre, radius, colour, opacity):
    layer = Image.new('RGBA', canvas.size, (0, 0, 0, 0))
    x, y = centre
    ImageDraw.Draw(layer).ellipse((x - radius, y - radius, x + radius, y + radius), fill=colour + (opacity,))
    canvas.alpha_composite(layer.filter(ImageFilter.GaussianBlur(radius / 2.2)))


def compose(size, safe):
    w, h = size
    sx, sy, sw, sh = safe
    canvas = background(size).convert('RGBA')
    cx, cy = sx + sw / 2, sy + sh / 2
    # Soft light in the logo's colours.
    glow(canvas, (cx - sw * 0.55, cy - sh * 0.35), sh * 0.9, (64, 200, 240), 120)
    glow(canvas, (cx + sw * 0.6, cy + sh * 0.45), sh * 0.8, (120, 150, 255), 110)

    # Key content, inside the safe area: an iPad and an iPhone, side by side.
    def pair(ipad_h, phone_h, gap):
        ipad = card(shot('ipad-13', '05-party-history'), ipad_h, 0.05)
        phone = card(shot('iphone-large', '01-interactions'), phone_h, 0.12)
        iw = ipad[0].width - 2 * ipad[1]
        pw = phone[0].width - 2 * phone[1]
        return ipad, phone, iw, pw, iw + gap + pw

    ipad_h, phone_h, gap = sh * 1.0, sh * 0.9, sh * 0.06
    ipad, phone, iw, pw, total = pair(round(ipad_h), round(phone_h), gap)
    if total > sw:
        k = sw / total
        ipad, phone, iw, pw, total = pair(round(ipad_h * k), round(phone_h * k), gap * k)
    left = cx - total / 2

    # Either side, for wide screens only (may be cropped): more phone screens.
    ph = phone[0].height - 2 * phone[1]
    step = gap * 1.2
    for direction, names in ((-1, ['03-follow-ups', '04-parties']), (1, ['06-search', '05-party-history'])):
        edge = left if direction < 0 else left + total
        for n, name in enumerate(names):
            c = card(shot('iphone-large', name), round(ph * (0.9 - 0.08 * n)), 0.12)
            cw = c[0].width - 2 * c[1]
            edge += direction * (step + cw / 2)
            paste(canvas, c, edge, cy + sh * 0.03)
            edge += direction * cw / 2

    paste(canvas, ipad, left + iw / 2, cy)
    paste(canvas, phone, left + total - pw / 2, cy + sh * 0.03)
    return canvas.convert('RGB')


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    guides = '--guides' in sys.argv
    for name, (size, safe) in ASSETS.items():
        img = compose(size, safe)
        img.save(OUT / f'{name}.png', optimize=True)
        if name == 'search-3840x2560':
            img.resize((1920, 1280), Image.LANCZOS).save(OUT / 'search-1920x1280.png', optimize=True)
        if guides:
            g = img.copy()
            x, y, sw, sh = safe
            ImageDraw.Draw(g).rectangle((x, y, x + sw, y + sh), outline=(255, 60, 60), width=8)
            g.save(Path(sys.argv[sys.argv.index('--guides') + 1]) / f'{name}-guides.png')
        print(f'{name}.png')


if __name__ == '__main__':
    main()
