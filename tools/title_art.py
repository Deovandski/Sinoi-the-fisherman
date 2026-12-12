#!/usr/bin/env python3
"""The game's title, drawn in the series' own type (issue #553).

    python3 tools/title_art.py --lore ../HusbandOutWorld

Deovandski (2026-12-11), after the illustrator read the home screen as if
Sinoi were the husband out of this world: "have Sinoi the Fisherman as the
bigger title ... using the fonts from my series ... And then below it in a
smaller font 'from the series' and then that's where the logo would show up."

The title is set like the series' logo ("A Husband OUT OF THIS World"):
"Sinoi" and "Fisherman" in Jazzier, a small "THE" in Brioso Pro, cream with a
dark outline. The fonts are the series' (HusbandOutWorld, Legacy/Behind The
Scenes/Logo and Font/); they are read from a local clone and never copied into
this repo: only the picture is committed, as the series' logo picture is.

Writes game/assets/credits/sinoi_title.png (the home screen shows it with
linear filtering, like the series' logo: painted lettering, not pixel art).
The same fonts and colours give the same picture, byte for byte.
"""
import argparse
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "game", "assets", "credits", "sinoi_title.png")
FONTS = os.path.join("Legacy", "Behind The Scenes", "Logo and Font")
BIG = "Jazzier-Regular.ttf"
SMALL = "BriosoPro-Bold.otf"
FILL = (243, 227, 179, 255)   # the game's title cream (#f3e3b3)
INK = (26, 28, 44, 255)       # the outline (#1a1c2c)
WIDTH = 640                   # like the series' logo picture (640 wide)


def word(text, font_path, size, stroke):
    font = ImageFont.truetype(font_path, size)
    left, top, right, bottom = font.getbbox(text, stroke_width=stroke)
    im = Image.new("RGBA", (right - left + 2, bottom - top + 2), (0, 0, 0, 0))
    ImageDraw.Draw(im).text((-left + 1, -top + 1), text, font=font, fill=FILL, stroke_width=stroke, stroke_fill=INK)
    return im


def stack(parts, gap):
    w = max(p.width for p in parts)
    h = sum(p.height for p in parts) + gap * (len(parts) - 1)
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    y = 0
    for p in parts:
        im.alpha_composite(p, ((w - p.width) // 2, y))
        y += p.height + gap
    return im


def title(fonts):
    big = os.path.join(fonts, BIG)
    small = os.path.join(fonts, SMALL)
    parts = [word("Sinoi", big, 150, 7), word("THE", small, 54, 5), word("Fisherman", big, 150, 7)]
    im = stack(parts, -6)
    scale = WIDTH / im.width
    return im.resize((WIDTH, round(im.height * scale)), Image.LANCZOS)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--lore", default=os.path.join(ROOT, "..", "HusbandOutWorld"), help="a local clone of Deovandski/HusbandOutWorld")
    args = ap.parse_args()
    fonts = os.path.join(args.lore, FONTS)
    for f in (BIG, SMALL):
        if not os.path.exists(os.path.join(fonts, f)):
            raise SystemExit(f"{f} not found in {fonts}: pass --lore with a HusbandOutWorld clone")
    title(fonts).save(OUT, optimize=False)
    print("wrote", os.path.relpath(OUT, ROOT))


if __name__ == "__main__":
    main()
