#!/usr/bin/env python3
"""The money icons: the four balls of #HusbandOutWorld's currency (issue #73).

    python3 tools/ball_icons.py                        # fetches from GitHub
    python3 tools/ball_icons.py --hoow ../HusbandOutWorld

The series draws each ball as a gemstone sphere wrapped in a gold swirl
(Legacy/Behind The Scenes/Illustrations/Natural and Crafted Resources/
Pearl.png, Amethyst.png, Aquamarine.png, Sapphire.png, 500 x 500). Shrunk to
the 9 px the game's text needs, the gold drowns the gem's colour and the four
look alike, so this script reads each ball's colours from the series art (its
gem in three shades, and its gold) and draws it as pixel art: a gem-coloured
ball with a gold swirl, at 9 px (inline with text) and 16 px (the money
panel). Rerun it if the series art changes; the illustrator's own icons can
replace these (game/assets/ui/ wins over game/assets/placeholder/ui/).
"""
import argparse
import colorsys
import io
import math
import os
import urllib.parse
import urllib.request

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = "https://raw.githubusercontent.com/Deovandski/HusbandOutWorld/main/"
ART = "Legacy/Behind The Scenes/Illustrations/Natural and Crafted Resources/%s.png"
OUT = os.path.join(ROOT, "game", "assets", "placeholder", "ui")
BALLS = ["Pearl", "Amethyst", "Aquamarine", "Sapphire"]
SIZES = (9, 16)
INK = (24, 20, 37, 255)


def load(name, hoow):
    rel = ART % name
    if hoow:
        return Image.open(os.path.join(hoow, rel)).convert("RGBA")
    url = RAW + urllib.parse.quote(rel)
    with urllib.request.urlopen(url) as r:
        return Image.open(io.BytesIO(r.read())).convert("RGBA")


def colours(img):
    """(dark, mid, light) of the gem and the gold, from the series art."""
    small = img.resize((120, 120))
    gold, gem = [], []
    for r, g, b, a in small.getdata():
        if a < 200:
            continue
        h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        (gold if 0.08 < h < 0.17 and s > 0.25 else gem).append((r, g, b))
    gem.sort(key=sum)
    q = max(len(gem) // 4, 1)

    def avg(px):
        n = max(len(px), 1)
        return tuple(sum(p[i] for p in px) // n for i in range(3)) + (255,)
    return avg(gem[:q]), avg(gem[q:3 * q]), avg(gem[3 * q:]), avg(gold)


def draw(size, dark, mid, light, gold):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    c = (size - 1) / 2.0
    r = size / 2.0 - 1.0
    deep_gold = tuple(int(v * 0.72) for v in gold[:3]) + (255,)
    for y in range(size):
        for x in range(size):
            dx, dy = x - c, y - c
            d = math.hypot(dx, dy)
            if d > r + 0.3:
                continue
            # Light from the top left.
            shade = (dx + dy) / (2 * r)
            px[x, y] = light if shade < -0.35 else (dark if shade > 0.3 else mid)
            # The gold swirl: arms of a spiral from the middle.
            ang = math.atan2(dy, dx)
            arms = 3
            phase = (ang * arms / (2 * math.pi) + d / r * 0.9) % 1.0
            if d > r * 0.25 and phase < (0.24 if size > 12 else 0.3):
                px[x, y] = gold if shade < 0.2 else deep_gold
            if d <= r * 0.28:
                px[x, y] = gold
    # A highlight and the outline.
    hl = int(round(c - r * 0.5))
    px[hl, hl] = (255, 255, 255, 255)
    out = img.copy()
    src = img.load()
    for y in range(size):
        for x in range(size):
            if src[x, y][3]:
                continue
            for ddx, ddy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + ddx, y + ddy
                if 0 <= nx < size and 0 <= ny < size and src[nx, ny][3]:
                    out.putpixel((x, y), INK)
                    break
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--hoow", help="a local copy of Deovandski/HusbandOutWorld")
    args = ap.parse_args()
    os.makedirs(OUT, exist_ok=True)
    for name in BALLS:
        dark, mid, light, gold = colours(load(name, args.hoow))
        for size in SIZES:
            path = os.path.join(OUT, "ball_%s_%d.png" % (name.lower(), size))
            draw(size, dark, mid, light, gold).save(path, optimize=True)
            print("wrote", os.path.relpath(path, ROOT))


if __name__ == "__main__":
    main()
