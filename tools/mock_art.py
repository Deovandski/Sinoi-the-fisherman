#!/usr/bin/env python3
"""Mock pixel art for Sinoi the Fisherman, drawn in code (issue #43).

Placeholders at the exact final sizes in docs/art/illustrator-brief.md, so the
illustrator can paint over them and keep the names, canvases, tags and anchor
points: the game picks the final art up with no code changes.

    python3 tools/mock_art.py            # writes game/assets/placeholder/ and docs/art/mock/

What it writes (all 1x PNG, fully opaque or fully transparent pixels):
- Sprite sheets the way the brief asks Aseprite to export them: one row per
  tag (full rows when that would pass 4096 pixels), equal frames, plus JSON (Array) data with frame timings, `frameTags`
  and `slices`. Slices with per-frame keys mark points the game needs (the
  rod tip, where Sinoi's hands hold a caught fish): in Aseprite they're 1 x 1
  slices the illustrator moves frame by frame.
- Backgrounds as 320 x 400 layers, the phone's 180 in the middle (sky, clouds, far, water loop, near, fg),
  with the spot's stand line and horizon in a small JSON.
- Previews for the white paper in docs/art/mock/ (scaled up, nearest only).

Colours: ENDESGA 32 (https://lospec.com/palette-list/endesga-32), proposed as
the game's palette until Deovandski and the illustrator lock one.

Sinoi follows the series' public look (Sinoi Sanbi-East: an older man, grey
hair, always chewing Steen, blue fish-scale overalls with pockets, black
shoes). Places follow the #HusbandOutWorld world map; see
docs/white-paper/07-fishing-scene.md.
"""
import json
import math
import os
import random
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "game", "assets", "placeholder")
DOCS = os.path.join(ROOT, "docs", "art", "mock")

# ENDESGA 32, named for what they're used for here.
P = {
    "rust": "be4a2f", "orange_dk": "d77643", "sand": "ead4aa", "tan": "e4a672",
    "wood": "b86f50", "wood_dk": "733e39", "plum_dk": "3e2731", "red_dk": "a22633",
    "red": "e43b44", "orange": "f77622", "gold": "feae34", "yellow": "fee761",
    "green": "63c74d", "green_dk": "3e8948", "pine": "265c42", "teal_dk": "193c3e",
    "blue_dk": "124e89", "blue": "0099db", "cyan": "2ce8f5", "white": "ffffff",
    "grey_lt": "c0cbdc", "grey": "8b9bb4", "grey_dk": "5a6988", "navy": "3a4466",
    "navy_dk": "262b44", "ink": "181425", "pink_hot": "ff0044", "purple": "68386c",
    "pink": "b55088", "pink_lt": "f6757a", "skin_lt": "e8b796", "skin": "c28569",
    # A Cruro (issue #206; the series' Illustrations/Races/Cruros.png): dark
    # olive scales, a cream belly, a green crest, yellow eyes.
    "cruro": "4b4c3f", "cruro_dk": "33342b", "cruro_lt": "dcd7c3", "crest": "3ea65a",
    "crest_dk": "2a7a40", "cruro_eye": "e8c04a",
}
RGB = {k: tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (255,) for k, v in P.items()}
CLEAR = (0, 0, 0, 0)

# The background's layout (docs/white-paper/07-fishing-scene.md): 180 x 400,
# horizon at y 108, Sinoi's feet (or a boat's waterline) at y 150. The game
# lines the stand line up with the bottom of the space above the fight box.
W, H = 180, 400
HORIZON = 108
STAND = 150
# Spot layers are wider than the phone (issue #521): 320 x 400, with the
# phone's 180-wide column in the middle (x 70 to 250). One drawing serves
# phones, tablets and the Steam Deck's landscape view (320 x 200 = 4x).
BG_W = 320
PHONE_X = (BG_W - W) // 2
X = PHONE_X   # spot features are placed at X + their place in the phone's column


# --- Pixel helpers ------------------------------------------------------------------

def new(w, h, fill=CLEAR):
    return Image.new("RGBA", (w, h), fill)


def put(img, x, y, c):
    x, y = int(round(x)), int(round(y))
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), RGB[c] if isinstance(c, str) else c)


def rect(img, x0, y0, x1, y1, c):
    """Filled, inclusive."""
    for y in range(int(y0), int(y1) + 1):
        for x in range(int(x0), int(x1) + 1):
            put(img, x, y, c)


def line(img, x0, y0, x1, y1, c):
    x0, y0, x1, y1 = int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1))
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
    err = dx + dy
    while True:
        put(img, x0, y0, c)
        if x0 == x1 and y0 == y1:
            return
        e2 = 2 * err
        if e2 >= dy:
            err += dy
            x0 += sx
        if e2 <= dx:
            err += dx
            y0 += sy


def disc(img, cx, cy, r, c):
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                put(img, x, y, c)


def ellipse(img, cx, cy, rx, ry, c):
    for y in range(int(cy - ry - 1), int(cy + ry + 2)):
        for x in range(int(cx - rx - 1), int(cx + rx + 2)):
            if ((x - cx) / max(rx, 0.1)) ** 2 + ((y - cy) / max(ry, 0.1)) ** 2 <= 1.0:
                put(img, x, y, c)


def poly(img, pts, c):
    """Filled polygon, even-odd, sampled at pixel centres."""
    ys = [p[1] for p in pts]
    for y in range(int(min(ys)), int(max(ys)) + 1):
        yc = y + 0.5
        xs = []
        for i in range(len(pts)):
            (x0, y0), (x1, y1) = pts[i], pts[(i + 1) % len(pts)]
            if (y0 <= yc < y1) or (y1 <= yc < y0):
                xs.append(x0 + (yc - y0) * (x1 - x0) / (y1 - y0))
        xs.sort()
        for a, b in zip(xs[0::2], xs[1::2]):
            for x in range(int(math.ceil(a - 0.5)), int(math.floor(b - 0.5)) + 1):
                put(img, x, y, c)


def outline(img, c="ink"):
    """A 1 px outline around every opaque shape (4 neighbours)."""
    src = img.copy()
    px = src.load()
    for y in range(img.height):
        for x in range(img.width):
            if px[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < img.width and 0 <= ny < img.height and px[nx, ny][3]:
                    put(img, x, y, c)
                    break
    return img


def dither(img, x0, y0, x1, y1, a, b, amount):
    """Fill with colour a, and b on a 4x4 Bayer pattern where amount (0..1) says."""
    bayer = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
    for y in range(int(y0), int(y1) + 1):
        for x in range(int(x0), int(x1) + 1):
            put(img, x, y, b if (bayer[y % 4][x % 4] + 0.5) / 16 < amount else a)


def steps(img, y0, y1, colors):
    """Solid colour bands top to bottom (no dither): reads as calm water."""
    n = len(colors)
    span = max(y1 - y0 + 1, 1)
    for y in range(int(y0), int(y1) + 1):
        i = min(int((y - y0) / span * n), n - 1)
        rect(img, 0, y, img.width - 1, y, colors[i])


def bands(img, y0, y1, colors):
    """A dithered vertical gradient through `colors`, top to bottom."""
    n = len(colors) - 1
    span = max(y1 - y0, 1)
    for y in range(int(y0), int(y1) + 1):
        t = (y - y0) / span * n
        i = min(int(t), n - 1)
        dither(img, 0, y, img.width - 1, y, colors[i], colors[i + 1], t - i)


# --- Sheets (Aseprite-style JSON) -------------------------------------------------------

# The longest side a sheet may have: many phones and browsers take no texture
# wider or taller than 4096 or 8192, and draw a bigger one as solid black (the
# home screen went black while the 9600-wide bottle bobbed past).
# tests/test_assets.gd checks every picture in the game against it.
MAX_SIDE = 4096


def write_sheet(path, tags, slices=None, extra=None):
    """tags: [(name, [frames], [ms])]. One row per tag, equal frames; a sheet
    that would pass MAX_SIDE that way runs its frames on in full rows instead."""
    fw, fh = tags[0][1][0].size
    cols = max(len(t[1]) for t in tags)
    rows = len(tags)
    wrap = fw * cols > MAX_SIDE or fh * rows > MAX_SIDE
    if wrap:
        count = sum(len(t[1]) for t in tags)
        cols = min(count, MAX_SIDE // fw)
        rows = -(-count // cols)
        if fh * rows > MAX_SIDE:
            raise ValueError("%s: %d frames of %d x %d don't fit in %d x %d" % (path, count, fw, fh, MAX_SIDE, MAX_SIDE))
    sheet = new(fw * cols, fh * rows)
    frames, frame_tags = [], []
    i = 0
    name = os.path.splitext(os.path.basename(path))[0]
    for row, (tag, imgs, durations) in enumerate(tags):
        frame_tags.append({"name": tag, "from": i, "to": i + len(imgs) - 1, "direction": "forward"})
        for col, (im, ms) in enumerate(zip(imgs, durations)):
            x, y = (i % cols * fw, i // cols * fh) if wrap else (col * fw, row * fh)
            sheet.paste(im, (x, y))
            frames.append({
                "filename": "%s %d.aseprite" % (name, i),
                "frame": {"x": x, "y": y, "w": fw, "h": fh},
                "rotated": False, "trimmed": False,
                "spriteSourceSize": {"x": 0, "y": 0, "w": fw, "h": fh},
                "sourceSize": {"w": fw, "h": fh}, "duration": int(ms),
            })
            i += 1
    meta = {
        "app": "tools/mock_art.py (placeholder; replace with the Aseprite export)",
        "version": "1", "image": os.path.basename(path), "format": "RGBA8888",
        "size": {"w": sheet.width, "h": sheet.height}, "scale": "1",
        "frameTags": frame_tags, "layers": [{"name": name, "opacity": 255, "blendMode": "normal"}],
        "slices": [],
    }
    for sname, keys in (slices or {}).items():
        meta["slices"].append({"name": sname, "color": "#0000ffff", "keys": [
            {"frame": f, "bounds": {"x": int(p[0]), "y": int(p[1]), "w": 1, "h": 1}} for f, p in sorted(keys.items())]})
    if extra:
        meta.update(extra)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    sheet.save(path, optimize=True)
    with open(os.path.splitext(path)[0] + ".json", "w") as f:
        json.dump({"frames": frames, "meta": meta}, f, indent=1)
        f.write("\n")
    return sheet


def save(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)


# --- Rods, reels and tackle (issue #45) ------------------------------------------------
# 16 x 16 item icons (illustrator brief: "Item icons (bait, tackle, gels)"),
# drawn in the backpack over the piece's cells. A rod's thickness says its
# weight (light, medium, heavy); the ball on its handle and a reel's frame say
# its ball (Pearl, Amethyst, Aquamarine, Sapphire). game/data/gear.json lists them.

GEAR_BALLS = {"pearl": ("white", "grey_lt"), "amethyst": ("pink", "purple"),
              "aquamarine": ("cyan", "teal_dk"), "sapphire": ("blue", "blue_dk")}


def gear_rod_icon(weight, ball):
    img = new(16, 16)
    thick = {"light": 0, "medium": 1, "heavy": 2}[weight]
    # The blank, from the handle (bottom left) to the tip (top right).
    for i in range(13):
        x, y = 2 + i, 13 - i
        put(img, x, y, "wood_dk" if i < 4 else ("grey_dk" if thick else "grey"))
        if thick >= 1 and i < 10:
            put(img, x + 1, y, "grey" if i >= 4 else "wood")
        if thick >= 2 and i < 7:
            put(img, x, y + 1, "grey_dk" if i >= 4 else "wood_dk")
    # Line guides along it, more on heavier rods.
    for g in range(2 + thick):
        i = 6 + g * 2
        put(img, 2 + i, 12 - i, "grey_lt")
    # The line hanging from the tip.
    for y in range(2, 9):
        put(img, 15, y, "grey_lt")
    # The ball set in the handle's end.
    hi, lo = GEAR_BALLS[ball]
    rect(img, 0, 13, 2, 15, lo)
    put(img, 1, 14, hi)
    put(img, 0, 13, hi)
    return outline(img, "ink")


def gear_reel_icon(ball):
    img = new(16, 16)
    hi, lo = GEAR_BALLS[ball]
    disc(img, 7.5, 8.5, 5.4, lo)
    disc(img, 7.5, 8.5, 3.6, hi)
    disc(img, 7.5, 8.5, 1.6, "grey_dk")
    rect(img, 6, 1, 9, 2, "grey")        # the foot that clamps on the rod
    rect(img, 7, 3, 8, 3, "grey_dk")
    line(img, 8, 8, 13, 11, "grey_dk")   # the handle
    rect(img, 13, 11, 14, 13, "wood")
    return outline(img, "ink")


def gear_tackle_icon(kind):
    img = new(16, 16)
    if kind == "quality_bobber":
        disc(img, 7.5, 9.5, 4.4, "white")
        for y in range(4, 10):
            for x in range(16):
                if img.getpixel((x, y))[3]:
                    put(img, x, y, "red")
        line(img, 7, 1, 7, 4, "ink")
        # A gold star: better fish.
        for x, y in [(12, 2), (11, 3), (12, 3), (13, 3), (12, 4)]:
            put(img, x, y, "gold")
    elif kind == "gilded_hook":
        for x, y in [(8, 1), (8, 2), (8, 3), (8, 4), (8, 5), (8, 6), (8, 7), (8, 8), (8, 9), (8, 10),
                     (7, 11), (6, 12), (5, 12), (4, 11), (3, 10), (3, 9), (4, 8)]:
            put(img, x, y, "gold")
        put(img, 9, 11, "yellow")
        put(img, 8, 11, "orange")
        rect(img, 7, 1, 9, 1, "orange")   # the eye
        put(img, 5, 7, "gold")            # the barb
    elif kind == "curiosity_lure":
        disc(img, 7.5, 8.5, 3.6, "pink")
        rect(img, 4, 8, 11, 9, "pink_lt")
        put(img, 9, 7, "white")
        put(img, 10, 7, "ink")
        for x, y in [(3, 6), (2, 5), (3, 11), (2, 12)]:
            put(img, x, y, "pink")          # the tail
        put(img, 13, 8, "grey_lt")
        put(img, 14, 8, "grey_lt")
        put(img, 7, 13, "grey")              # the hook under it
        put(img, 8, 14, "grey")
    elif kind == "heat_leader":   # issue #708: a coil of wire and a Salauo-skin glove
        for k in range(10):
            a = k / 10 * 6.283
            put(img, round(5 + 3.5 * math.cos(a)), round(5 + 3.5 * math.sin(a)), "grey_lt")
        put(img, 9, 5, "grey")
        rect(img, 7, 8, 13, 14, "ink")            # the glove: black...
        for x, y in [(8, 9), (10, 10), (12, 9), (9, 12), (11, 13)]:
            put(img, x, y, "orange")              # ...and orange, like the Salauo
        for x in (7, 9, 11):
            rect(img, x, 6, x, 7, "ink")          # fingers
    return outline(img, "ink")


def gear_camp_icon(kind):
    """What Sinoi sleeps in on the road (issue #279), 16 x 16."""
    img = new(16, 16)
    if kind == "bedroll":
        ellipse(img, 7.5, 10, 6.5, 3.2, "red_dk")
        ellipse(img, 7.5, 9.5, 5.5, 2.3, "red")
        for x in (5, 10):
            line(img, x, 7, x, 13, "wood_dk")    # the straps
        disc(img, 13, 4, 1.6, "cyan")            # a fost stone
        put(img, 12, 3, "white")
    elif kind == "patched_tent":
        poly(img, [(1, 14), (8, 3), (15, 14)], "tan")
        poly(img, [(6, 14), (8, 9), (10, 14)], "wood_dk")
        rect(img, 3, 10, 5, 12, "grey")          # patches
        rect(img, 10, 6, 11, 7, "wood")
        put(img, 4, 11, "grey_dk")
    elif kind == "oiled_tent":
        poly(img, [(0, 14), (8, 2), (16, 14)], "green_dk")
        poly(img, [(3, 14), (8, 5), (13, 14)], "pine")
        poly(img, [(6, 14), (8, 9), (10, 14)], "teal_dk")
        line(img, 8, 2, 4, 7, "green")           # the oil's shine
        for x, y in [(13, 4), (14, 6), (12, 7)]:
            put(img, x, y, "blue")               # rain running off
    elif kind == "fost_pavilion":
        rect(img, 1, 7, 14, 14, "sand")
        poly(img, [(0, 8), (7.5, 1), (15, 8)], "purple")
        rect(img, 1, 8, 14, 8, "gold")           # the trim
        rect(img, 6, 10, 9, 14, "wood_dk")
        line(img, 7.5, 1, 7.5, 0, "gold")
        for x in (3, 12):
            disc(img, x, 11, 1.2, "cyan")        # fost lamps
    return outline(img, "ink")


def gear_net_icon(ball):
    """A folded fishing net (issue #349): a mesh with floats in the ball's
    colours, 16 x 16."""
    img = new(16, 16)
    hi, lo = GEAR_BALLS[ball]
    poly(img, [(1, 4), (14, 2), (15, 13), (2, 14)], "tan")
    for i in range(0, 16, 3):                 # the mesh
        line(img, 1 + i, 3, 2 + i, 14, "wood_dk")
        line(img, 1, 4 + i * 0.7, 15, 2 + i * 0.7, "wood_dk")
    line(img, 1, 4, 14, 2, "wood")            # the rope along the top
    for x in (2, 7, 12):                       # floats
        disc(img, x, 3, 1.4, hi)
        put(img, x + 1, 4, lo)
    return outline(img, "ink")


def egua_icon(kind):
    """An Egua (issue #279; World Lore Fauna.md: a heavy horse with a hippo's
    head), side on, facing right, 16 x 16. The child is smaller and lighter."""
    img = new(16, 16)
    child = kind == "child"
    body, dark = ("grey_lt", "grey") if child else ("grey", "grey_dk")
    s = 0.8 if child else 1.0
    oy = 2 if child else 0
    ellipse(img, 6.5, 8.5 + oy, 5 * s, 3 * s, body)              # the barrel
    for x in (3, 5, 8, 10) if not child else (4, 6, 8, 9):
        rect(img, x, 10 + oy, x, 14, dark)                        # legs
    ellipse(img, 12.5 - (1 if child else 0), 6 + oy, 3 * s, 2.4 * s, body)   # a hippo's head
    rect(img, 10 - (1 if child else 0), 6 + oy, 11 - (1 if child else 0), 9 + oy, body)
    put(img, 12 - (1 if child else 0), 5 + oy, "ink")            # the eye
    put(img, 15 - (2 if child else 0), 7 + oy, dark)             # nostril
    put(img, 11 - (1 if child else 0), 3 + oy, dark)             # an ear
    if not child:
        rect(img, 4, 5, 8, 6, "wood")                             # saddlebags
        rect(img, 5, 7, 7, 9, "wood_dk")
    return outline(img, "ink")


def build_gear():
    with open(os.path.join(ROOT, "game", "data", "gear.json")) as f:
        gear = json.load(f)
    out = os.path.join(OUT, "tackle")
    icons = []
    for r in gear["rods"]:
        icons.append((r["id"], gear_rod_icon(r["weight"], r["ball"])))
    for r in gear["reels"]:
        icons.append((r["id"], gear_reel_icon(r["ball"])))
    for t in gear["tackle"]:
        icons.append((t["id"], gear_tackle_icon(t["id"][len("tackle_"):])))
    for c in gear.get("camps", []):
        icons.append((c["id"], gear_camp_icon(c["id"][len("camp_"):])))
    for n in gear.get("nets", []):
        icons.append((n["id"], gear_net_icon(n["ball"])))
    with open(os.path.join(ROOT, "game", "data", "eguas.json")) as f:
        for k in json.load(f)["kinds"]:
            icons.append(("egua_" + k["id"], egua_icon(k["id"])))
    for gid, img in icons:
        save(img, os.path.join(out, "%s_icon16.png" % gid))
    sheet = new(18 * len(icons), 18, RGB["navy_dk"])
    for i, (_, img) in enumerate(icons):
        sheet.alpha_composite(img, (18 * i + 1, 1))
    save(scaled(sheet, 4), os.path.join(DOCS, "gear.png"))



# --- Take-away food (issue #712) ---------------------------------------------------------
# A 16 px picture per dish (restaurants.json 'icon'). The ones eaten on the spot have theirs since issue #1072,
# after the World Lore's own words and reference pictures (City.md and Kingdoms.md, Food/Drink).

def _bowl(img, food, light, bowl="wood", shade="wood_dk"):
    ellipse(img, 7.5, 7, 6, 2.6, food)                 # what's in it, seen a little from above
    ellipse(img, 7, 6.4, 3.4, 1, light)
    for y, x0 in ((8, 2), (9, 2), (10, 3), (11, 4), (12, 5)):
        rect(img, x0, y, 15 - x0, y, bowl)
        rect(img, 13 - x0, y, 15 - x0, y, shade)
    rect(img, 3, 8, 12, 8, food)
    rect(img, 5, 13, 10, 13, shade)


def _dish_plate(img):
    ellipse(img, 7.5, 11, 6.5, 2.6, "grey_lt")
    ellipse(img, 7.5, 10.6, 5.4, 1.8, "white")


def _mug(img, body, shade, drink, foam):
    rect(img, 3, 5, 10, 13, body)
    rect(img, 9, 5, 10, 13, shade)
    rect(img, 4, 7, 7, 11, drink)
    rect(img, 11, 7, 12, 7, body)                      # the handle
    rect(img, 11, 11, 12, 11, body)
    rect(img, 13, 8, 13, 10, body)
    ellipse(img, 6.5, 4, 4, 1.8, foam)
    put(img, 3, 6, foam); put(img, 4, 6, foam); put(img, 8, 6, foam)


def food_icon(kind):
    img = new(16, 16)
    if kind == "skewer":        # balls or fruit and meat on a stick
        line(img, 2, 13, 13, 2, "wood")
        for k, c in enumerate(("orange", "rust", "orange", "rust")):
            disc(img, 5 + 2 * k, 10 - 2 * k, 1.6, c)
    elif kind == "bar":         # Hard Mud: a brittle slab
        rect(img, 3, 6, 12, 10, "rust")
        rect(img, 3, 6, 12, 6, "tan")
        put(img, 6, 8, "wood_dk"); put(img, 10, 9, "wood_dk")
    elif kind == "wrap":
        poly(img, [(3, 11), (8, 3), (13, 11)], "tan")
        put(img, 8, 7, "purple"); put(img, 7, 9, "purple"); put(img, 9, 9, "red")
    elif kind == "tin":         # Ganyrami's food paste
        rect(img, 4, 5, 11, 12, "grey")
        rect(img, 4, 5, 11, 6, "grey_lt")
        rect(img, 5, 8, 10, 10, "green")
    elif kind == "sausage":
        for x in range(3, 13):
            put(img, x, 8 + (1 if x % 4 < 2 else 0), "red")
            put(img, x, 9 + (1 if x % 4 < 2 else 0), "red_dk")
    elif kind == "bread":       # Lonllow breadcake
        ellipse(img, 8, 9, 5, 3.5, "tan")
        ellipse(img, 8, 8, 4, 2, "orange")
    elif kind == "cake":        # a Finger Cake: yellow with red dots
        rect(img, 4, 5, 11, 11, "yellow")
        for x, y in ((6, 7), (9, 8), (7, 10)):
            put(img, x, y, "red")
    elif kind == "pack":        # the leather package of six
        rect(img, 2, 5, 13, 12, "rust")
        rect(img, 2, 5, 13, 6, "wood_dk")
        for x in (4, 7, 10):
            rect(img, x, 8, x + 1, 10, "yellow")
    elif kind == "jar":         # pickled Winga eggs
        rect(img, 5, 4, 10, 12, "cyan")
        rect(img, 5, 3, 10, 4, "wood")
        for y in (6, 9):
            ellipse(img, 7.5, y, 1.6, 1.2, "white")
    elif kind == "worm_skewer":  # Purplebread with Sandworm: fruit and meat on a stick
        line(img, 2, 13, 13, 2, "wood")
        for k, c in enumerate(("purple", "tan", "purple", "tan")):
            x, y = 5 + 2 * k, 10 - 2 * k
            disc(img, x, y, 1.6, c)
            put(img, x, y - 1, "pink" if c == "purple" else "sand")
    elif kind == "sanbi_beer":   # golden Carbey beer, a drop of fish oil shining on the foam
        _mug(img, "wood", "wood_dk", "gold", "white")
        put(img, 7, 3, "cyan"); put(img, 5, 9, "yellow"); put(img, 6, 8, "yellow")
    elif kind == "bread_beer":   # cheap and cloudy, crumbs floating in it
        _mug(img, "grey", "grey_dk", "rust", "sand")
        put(img, 5, 3, "wood"); put(img, 8, 4, "wood"); put(img, 5, 9, "tan"); put(img, 7, 8, "tan")
    elif kind == "fihi_stew":    # Fihi in yellow-green Rakuja juice
        _bowl(img, "gold", "yellow")
        ellipse(img, 6, 6, 2.4, 1.1, "orange_dk")
        ellipse(img, 10, 7, 1.7, 0.9, "orange_dk")
        put(img, 5, 5, "tan"); put(img, 8, 5, "green"); put(img, 12, 7, "green"); put(img, 3, 7, "green")
    elif kind == "fried_fish":   # breaded fish, a little bowl of Basi Pulp, a heap of Cadioca
        _dish_plate(img)
        ellipse(img, 6, 5, 4, 2, "orange")              # the breaded fish, its tail and its eye
        rect(img, 4, 3, 8, 3, "gold")
        poly(img, [(9, 5), (13, 2), (13, 8)], "orange_dk")
        rect(img, 3, 7, 8, 7, "rust")
        put(img, 3, 5, "ink"); put(img, 6, 5, "gold"); put(img, 8, 6, "gold")
        ellipse(img, 4.5, 10.4, 2.4, 1.4, "sand")       # Cadioca
        put(img, 4, 10, "yellow")
        rect(img, 9, 10, 13, 12, "wood")                # Basi Pulp in its little bowl
        ellipse(img, 11, 10, 2.4, 1, "purple")
        put(img, 10, 10, "pink")
    elif kind == "basi":         # thick purple paste, a spoon standing in it
        _bowl(img, "purple", "pink", "tan", "wood")
        line(img, 9, 6, 12, 1, "grey_lt")
        put(img, 4, 7, "plum_dk"); put(img, 6, 8, "plum_dk")
    elif kind == "floater":      # a drink in a Cocona shell, on the stream
        ellipse(img, 7.5, 9, 5, 4.4, "wood_dk")
        rect(img, 1, 3, 14, 6, CLEAR)
        ellipse(img, 7.5, 7, 5, 1.6, "sand")
        ellipse(img, 7.5, 7, 3.8, 0.9, "pink_lt")
        line(img, 9, 6, 11, 1, "green")                # a reed to drink through
        put(img, 5, 10, "wood"); put(img, 7, 11, "wood")
        rect(img, 1, 12, 14, 13, "blue")
        for x in (2, 6, 11):
            rect(img, x, 12, x + 1, 12, "cyan")
    elif kind == "nose":         # a Bagarisa's nose under melted cheese
        _dish_plate(img)
        ellipse(img, 7.5, 7, 4.8, 4, "pink_lt")
        ellipse(img, 7.5, 8, 3.4, 2.2, "pink")
        rect(img, 5, 7, 6, 9, "plum_dk"); rect(img, 9, 7, 10, 9, "plum_dk")
        ellipse(img, 7.5, 4, 4.2, 1.5, "yellow")
        put(img, 3, 6, "yellow"); put(img, 12, 6, "yellow"); put(img, 12, 7, "gold"); put(img, 7, 6, "gold")
    elif kind == "black_mead":   # a dark bottle with a pale label, a glass poured beside it
        rect(img, 8, 5, 13, 13, "plum_dk")
        rect(img, 10, 2, 11, 4, "plum_dk")
        rect(img, 10, 1, 11, 1, "wood")
        rect(img, 8, 7, 13, 10, "sand")
        rect(img, 9, 8, 12, 8, "ink"); rect(img, 10, 9, 11, 9, "gold")
        rect(img, 2, 6, 5, 10, "grey_lt")
        rect(img, 2, 7, 5, 9, "red_dk")
        rect(img, 3, 11, 4, 12, "grey_lt"); rect(img, 2, 13, 5, 13, "grey_lt")
    elif kind == "sweetlake_water":  # a bone wood bottle with a blue label, a sting and a flower on it
        rect(img, 5, 5, 10, 13, "sand")
        rect(img, 6, 3, 9, 4, "sand")
        rect(img, 6, 1, 9, 2, "blue_dk")
        rect(img, 5, 6, 10, 11, "blue")
        rect(img, 10, 6, 10, 11, "blue_dk")
        put(img, 6, 7, "yellow"); put(img, 7, 7, "ink"); put(img, 8, 7, "yellow")
        disc(img, 8, 10, 1, "pink_lt"); put(img, 8, 10, "yellow")
        put(img, 5, 12, "white")
    elif kind == "ramen":        # noodles, meat and an egg, steam off the geyser
        _bowl(img, "orange", "gold", "red", "red_dk")
        for x in range(3, 9, 2):                       # noodles
            line(img, x, 6, x + 1, 8, "yellow")
        ellipse(img, 10.5, 6, 1.9, 1.2, "white"); put(img, 10, 6, "gold")
        rect(img, 7, 6, 8, 7, "rust")
        for x in (4, 8, 12):
            put(img, x, 1, "white"); put(img, x + 1, 2, "white"); put(img, x, 3, "white")
    elif kind == "filet":        # a tall filet wrapped in bacon, on mashed Cadioca
        _dish_plate(img)
        ellipse(img, 7.5, 10, 5, 1.6, "sand")
        rect(img, 4, 5, 11, 9, "red_dk")
        rect(img, 4, 6, 11, 6, "pink_lt"); rect(img, 4, 8, 11, 8, "pink_lt")
        ellipse(img, 7.5, 5, 3.9, 1.6, "rust")
        put(img, 6, 4, "orange_dk"); put(img, 7, 5, "orange_dk"); put(img, 9, 5, "orange_dk")
        line(img, 8, 3, 10, 1, "green")
    elif kind == "honey_cheese":  # a pale wedge with a dark honey running down it
        poly(img, [(2, 8), (13, 4), (14, 8)], "sand")
        rect(img, 2, 8, 13, 12, "yellow")
        rect(img, 2, 12, 13, 12, "gold")
        for x, y in ((8, 10), (5, 11)):
            put(img, x, y, "gold")
        poly(img, [(6, 7), (13, 4), (14, 8), (6, 8)], "plum_dk")
        rect(img, 7, 8, 7, 9, "plum_dk"); rect(img, 10, 8, 11, 11, "plum_dk"); rect(img, 13, 8, 13, 9, "plum_dk")
        put(img, 11, 6, "rust"); put(img, 12, 6, "rust")
    elif kind == "crocus":       # a baked haunch, Tastyleaf on it
        _dish_plate(img)
        ellipse(img, 6.5, 7, 4.6, 3.4, "rust")
        ellipse(img, 5.5, 6, 2.6, 1.4, "orange_dk")
        line(img, 11, 6, 13, 3, "white")
        put(img, 12, 2, "white"); put(img, 14, 3, "white")
        for x, y in ((4, 7), (7, 5), (8, 8)):
            put(img, x, y, "green"); put(img, x + 1, y, "green_dk")
    elif kind == "quick_cake":   # a big slice, moist, with bits in it
        poly(img, [(2, 6), (9, 2), (14, 5), (7, 9)], "rust")
        poly(img, [(2, 6), (7, 9), (7, 14), (2, 11)], "orange_dk")
        poly(img, [(7, 9), (14, 5), (14, 10), (7, 14)], "tan")
        for x, y, c in ((9, 10, "white"), (11, 8, "red"), (12, 10, "rust"), (4, 9, "gold")):
            put(img, x, y, c)
    elif kind == "potted_wooly":  # Gandew's potted meat: a clay pot, the lid off, a gold band round it (#1120)
        rect(img, 3, 7, 12, 13, "orange_dk")
        rect(img, 11, 7, 12, 13, "rust")
        rect(img, 4, 14, 11, 14, "rust")
        rect(img, 3, 10, 12, 10, "gold")
        ellipse(img, 7.5, 6, 5.4, 1.9, "tan")
        ellipse(img, 7.5, 5.6, 4.2, 1.6, "rust")           # the meat, its fat set white on top
        put(img, 5, 5, "white"); put(img, 8, 6, "white"); put(img, 10, 5, "white")
    elif kind == "cocona_stew":  # a black stew in its shell, roots and meat in it
        _bowl(img, "plum_dk", "wood_dk", "wood_dk", "plum_dk")
        rect(img, 4, 6, 6, 7, "orange")                # roots
        rect(img, 10, 7, 11, 7, "gold")
        ellipse(img, 8.4, 6, 1.4, 0.9, "rust")         # fire-broiled meat
        rect(img, 2, 8, 13, 8, "sand")                 # the shell's white flesh at the rim
        for x in (5, 10):
            put(img, x, 2, "white"); put(img, x + 1, 3, "white")
    return outline(img, "ink")


FOOD_ICONS = ["skewer", "bar", "wrap", "tin", "sausage", "bread", "cake", "pack", "jar",
              # issue #1072
              "worm_skewer", "sanbi_beer", "bread_beer", "fihi_stew", "fried_fish", "basi", "floater", "nose", "black_mead",
              "sweetlake_water", "ramen", "filet", "honey_cheese", "crocus", "quick_cake", "cocona_stew",
              "potted_wooly"]                               # issue #1120


def build_food():
    out = os.path.join(OUT, "food")
    for kind in FOOD_ICONS:
        save(food_icon(kind), os.path.join(out, "food_%s_icon16.png" % kind))
    cols = 5                                   # all of them on one sheet, for the brief
    sheet = new(cols * 20, (len(FOOD_ICONS) + cols - 1) // cols * 20, RGB["navy_dk"])
    for i, kind in enumerate(FOOD_ICONS):
        im = food_icon(kind)
        sheet.paste(im, (i % cols * 20 + 2, i // cols * 20 + 2), im)
    save(scaled(sheet, 4), os.path.join(DOCS, "food.png"))


# --- Sinoi ------------------------------------------------------------------------------
# A 48 x 48 frame, feet at the bottom centre-left (x 20, y 46), facing right
# (towards the water). Body about 16 x 32, as in Stardew. The rod is its own
# layer (sinoi_rod) so better rods swap in.

FEET = (20, 46)


def pose(**kw):
    p = {"lean": 0, "crouch": 0, "grip": (24, 30), "angle": 45, "bend": 0.0,
         "front": None, "chew": 0, "hands_up": None, "rod_free": None,
         "steen": True, "mouth": False}
    p.update(kw)
    return p


def rod_curve(p):
    """Points along the rod from butt to tip, and the tip."""
    gx, gy = p["grip"]
    gx += p["lean"]
    gy += p["crouch"]
    a = math.radians(p["angle"])
    d = (math.cos(a), -math.sin(a))
    length = 21
    butt = (gx - d[0] * 3, gy - d[1] * 3)
    tip = (gx + d[0] * length, gy + d[1] * length)
    perp = (math.sin(a), math.cos(a))  # bends down towards the line's pull
    mid = ((butt[0] + tip[0]) / 2 + perp[0] * p["bend"] * 7, (butt[1] + tip[1]) / 2 + perp[1] * p["bend"] * 7)
    # The bent tip droops: pull it along the curve.
    tip = (tip[0] + perp[0] * p["bend"] * 5, tip[1] + perp[1] * p["bend"] * 5)
    pts = []
    for i in range(41):
        t = i / 40
        x = (1 - t) ** 2 * butt[0] + 2 * (1 - t) * t * mid[0] + t * t * tip[0]
        y = (1 - t) ** 2 * butt[1] + 2 * (1 - t) * t * mid[1] + t * t * tip[1]
        pts.append((x, y))
    return pts, (round(tip[0]), round(tip[1]))


def draw_rod(p):
    img = new(48, 48)
    if p.get("rod_free"):
        # Leaning against Sinoi while his hands are busy (catch).
        (x0, y0), (x1, y1) = p["rod_free"]
        line(img, x0, y0, x1, y1, "wood_dk")
        line(img, x0, y0, x0 + (x1 - x0) * 0.18, y0 + (y1 - y0) * 0.18, "tan")
        put(img, x1, y1, "sand")
        return img, (x1, y1)
    pts, tip = rod_curve(p)
    prev = None
    for i, (x, y) in enumerate(pts):
        c = "tan" if i < 8 else ("sand" if i > 37 else "wood_dk")
        if prev:
            line(img, prev[0], prev[1], x, y, c)
        prev = (x, y)
    # The reel: a small grey drum just ahead of the grip.
    gx, gy = p["grip"][0] + p["lean"], p["grip"][1] + p["crouch"]
    a = math.radians(p["angle"])
    rx, ry = gx + math.cos(a) * 2 + math.sin(a) * 1.5, gy - math.sin(a) * 2 + math.cos(a) * 1.5
    rect(img, rx - 1, ry - 1, rx, ry, "grey")
    put(img, rx, ry, "grey_lt")
    return img, tip


def draw_sinoi(p):
    img = new(48, 48)
    ox, oy = p["lean"], p["crouch"]
    fx, fy = FEET
    # Shoulders and hands.
    back_sh = (17 + ox, 25 + oy)
    front_sh = (23 + ox, 25 + oy)
    if p["hands_up"]:
        # Both arms up, one each side of the head (Stardew's "got a fish" pose).
        back_hand = (p["hands_up"][0] - 6 + ox, p["hands_up"][1] + oy)
        front_hand = (p["hands_up"][0] + 5 + ox, p["hands_up"][1] + oy)
    else:
        gx, gy = p["grip"][0] + ox, p["grip"][1] + oy
        a = math.radians(p["angle"])
        back_hand = (gx, gy)
        front_hand = p["front"] or (gx + math.cos(a) * 4, gy - math.sin(a) * 4)
        if p["front"]:
            front_hand = (p["front"][0] + ox, p["front"][1] + oy)
    # Back arm (behind the body).
    for d in (0, 1):
        line(img, back_sh[0], back_sh[1] + d, back_hand[0], back_hand[1] + d, "skin")
    rect(img, back_hand[0] - 1, back_hand[1], back_hand[0], back_hand[1] + 1, "skin")
    # Legs: dark blue overalls, braced apart when leaning back.
    spread = 1 if ox < -1 else 0
    for x0 in (fx - 2 - spread, fx + 1 + spread):
        rect(img, x0, 34 + oy, x0 + 2, 44, "blue_dk")
        for y in range(35 + oy, 44, 3):
            put(img, x0 + 1, y, "blue")
    # Shoes.
    rect(img, fx - 3 - spread, 45, fx, 46, "ink")
    rect(img, fx + 1 + spread, 45, fx + 4 + spread, 46, "ink")
    # Torso: the overalls/vest, fish-scale pattern, two pockets, a V neck.
    tx0, ty0 = 16 + ox, 23 + oy
    rect(img, tx0, ty0, tx0 + 8, ty0 + 11, "blue_dk")
    for y in range(ty0 + 1, ty0 + 11, 2):
        for x in range(tx0 + ((y // 2) % 2), tx0 + 9, 2):
            put(img, x, y, "blue")
    rect(img, tx0 + 1, ty0 + 4, tx0 + 2, ty0 + 5, "navy_dk")
    rect(img, tx0 + 6, ty0 + 4, tx0 + 7, ty0 + 5, "navy_dk")
    put(img, tx0 + 2, ty0 + 4, "pink")   # the pocket buttons (purple in the art)
    put(img, tx0 + 7, ty0 + 4, "pink")
    for y, (a, b) in enumerate([(3, 5), (3, 5), (4, 4)]):
        rect(img, tx0 + a, ty0 + y, tx0 + b, ty0 + y, "skin_lt")
    # Head: older face, grey hair (receding), Steen in the mouth.
    hx, hy = 17 + ox, 15 + oy
    rect(img, hx, hy, hx + 6, hy + 7, "skin_lt")
    rect(img, hx, hy + 6, hx + 6, hy + 7, "skin")          # jaw shade
    rect(img, hx, hy - 1, hx + 4, hy, "grey_lt")            # hair on top
    rect(img, hx, hy + 1, hx + 1, hy + 4, "grey_lt")        # back of the head
    put(img, hx + 2, hy + 2, "grey")                         # ear
    put(img, hx + 5, hy + 3, "ink")                          # eye (heavy-lidded)
    put(img, hx + 4, hy + 2, "grey")                         # brow
    put(img, hx + 6, hy + 4, "skin")                         # nose
    put(img, hx + 5, hy + 5, "wood_dk")                      # mouth
    if p["mouth"]:
        rect(img, hx + 5, hy + 5, hx + 6, hy + 6, "ink")     # puckered, spitting
    # Steen: a little stick he chews all day.
    sx, sy = hx + 6, hy + 5
    if not p["steen"]:
        pass
    elif p["chew"]:
        line(img, sx, sy, sx + 3, sy - 1, "wood")
    else:
        line(img, sx, sy, sx + 3, sy + 1, "wood")
    put(img, hx + 1, hy + 3, "skin")                         # neck shadow
    rect(img, hx + 2, hy + 8, hx + 4, hy + 8, "skin")       # neck
    # Front arm (in front of the body).
    for d in (0, 1):
        line(img, front_sh[0], front_sh[1] + d, front_hand[0], front_hand[1] + d, "skin_lt")
    rect(img, front_hand[0], front_hand[1], front_hand[0] + 1, front_hand[1] + 1, "skin_lt")
    outline(img, "ink")
    return img, back_hand, front_hand


# The animations: (tag, fps, [poses]). Grip = where the back hand holds the rod;
# angle = the rod's angle from horizontal (90 = straight up); bend 0..1.
def sinoi_animations():
    reel_hand = lambda i: (26 + round(2 * math.cos(i * math.pi / 2)), 27 + round(2 * math.sin(i * math.pi / 2)))
    return [
        ("idle", 6, [pose(grip=(27, 33), angle=82, chew=c, crouch=y) for c, y in [(0, 0), (1, 0), (0, 1), (1, 0)]]),
        ("cast", 12, [pose(grip=(g, 30), angle=a, lean=l) for g, a, l in
                      [(23, 115, 0), (21, 135, -1), (20, 150, -2), (20, 152, -2), (23, 95, 0), (26, 35, 2), (25, 30, 1)]]),
        ("wait", 6, [pose(grip=(25, 30), angle=a, bend=0.1, chew=c) for a, c in [(35, 0), (34, 1), (35, 0), (36, 1)]]),
        ("hook", 12, [pose(grip=(25, 30), angle=a, bend=b, lean=l) for a, b, l in [(35, 0.2, 0), (72, 0.7, -2), (62, 0.5, -1)]]),
        ("reel", 10, [pose(grip=(23, 30), angle=45, bend=b, front=reel_hand(i)) for i, b in enumerate([0.45, 0.5, 0.45, 0.4])]),
        ("strain", 10, [pose(grip=(22, 31), angle=a, bend=0.85, lean=l) for a, l in [(28, -2), (26, -3), (28, -2), (30, -3)]]),
        ("shake", 12, [pose(grip=(24, g), angle=a, bend=0.3) for a, g in [(45, 30), (56, 29), (38, 31), (52, 29)]]),
        ("tug", 10, [pose(grip=(24, 30), angle=a, bend=b) for a, b in [(40, 0.3), (40, 0.3), (54, 0.65), (45, 0.4)]]),
        ("catch", 10, [pose(hands_up=(21, y), rod_free=((15, 45), (11, 22))) for y in (22, 14, 9, 9)]),
        ("fail", 10, [pose(grip=(23, 30), angle=a, bend=b, lean=l, crouch=c) for a, b, l, c in
                      [(30, 0.8, -2, 0), (86, 0.0, -3, 0), (80, 0.0, -1, 1), (14, 0.0, 1, 2)]]),
    ]


def build_sinoi():
    body_tags, rod_tags = [], []
    tips, holds = {}, {}
    i = 0
    for tag, fps, poses in sinoi_animations():
        bodies, rods, ms = [], [], []
        for p in poses:
            body, back_hand, front_hand = draw_sinoi(p)
            rod, tip = draw_rod(p)
            bodies.append(body)
            rods.append(rod)
            ms.append(1000 / fps)
            tips[i] = tip
            if p["hands_up"]:
                holds[i] = (p["hands_up"][0], p["hands_up"][1] - 5)
            i += 1
        if tag == "catch":
            ms[-1] = 600  # hold the fish up
        body_tags.append((tag, bodies, ms))
        rod_tags.append((tag, rods, ms))
    extra = {"anchor": {"x": FEET[0], "y": FEET[1], "about": "Sinoi's feet: the same point in every frame"}}
    write_sheet(os.path.join(OUT, "characters", "sinoi.png"), body_tags, {"rod_tip": tips, "hold": holds}, extra)
    write_sheet(os.path.join(OUT, "characters", "sinoi_rod.png"), rod_tags, {"rod_tip": tips}, extra)
    return body_tags, rod_tags, tips, holds


# --- The loan shark ------------------------------------------------------------------------
# Issue #85: placeholder art, not tied to any character (Deovandski,
# 2026-12-04, issue #268: "Not tied to anyone specifically to make it
# easier"; more sharks: #273). Never named in the game.
# Short and stout: long grey hair, a wide grin, a long tan vest with a purple
# wavy trim, dark sleeves with purple cuffs, a wide belt of blue and gold
# jewels, dark boots; one hand on his hip. A 48 x 48 frame like Sinoi's, feet at the
# bottom centre, facing left (towards Sinoi). He flips a pearl while he waits.

# The regions' clothes (#658): main, dark and light shades for each, worn by the tailor and the loan sharks.
REGION_CLOTH = {
    "forway": ("navy_dk", "ink", "grey_dk"),
    "sanbi": ("blue", "blue_dk", "cyan"),
    "tolerideme": ("red", "red_dk", "pink_lt"),
    "gandew": ("gold", "orange_dk", "yellow"),
    "freeish": ("green", "green_dk", "yellow"),
}

# The other sharks (issue #273; Deovandski, 2026-12-04: "a few more loan shark
# sprites. Not tied to anyone specifically"): the same stout lender in another
# outfit, one per economic region (loans.json 'sharks.sprite_by_region'), so a
# region's shark looks the same every visit. None is anyone from the series.
SHARK_LOOKS = {
    # Each region's clothes colour (#658; Deovandski: "black clothing in Forway, blue in Sanbi region, red in
    # tolerideme, Yellow in Gandew, Green in Freeish. Make that standard apply to the loan sharks as well"): the
    # coat, sleeves and trim take the region's colour (REGION_CLOTH); each keeps his own face, hair and belt.
    # Sanbi: the first one (long grey hair).
    "loan_shark": {"cloth": "sanbi"},
    # Tolerideme: bald, a thick moustache.
    "loan_shark_2": {"cloth": "tolerideme", "hair": "bald", "hair_c": "wood_dk", "moustache": True,
                     "shirt": "ink", "belt": "wood_dk", "gem": "gold", "gem2": "orange"},
    # Freeish: short dark hair, an eye patch.
    "loan_shark_3": {"cloth": "freeish", "hair": "short", "hair_c": "ink", "patch": True, "skin": "skin", "skin_lt": "tan",
                     "shirt": "grey_lt", "belt": "grey", "gem": "red", "gem2": "cyan"},
    # Gandew: a wide-brimmed hat over a short beard.
    "loan_shark_4": {"cloth": "gandew", "hair": "hat", "hair_c": "wood", "hat_c": "wood_dk", "beard": True, "skin": "wood", "skin_lt": "skin",
                     "shirt": "sand", "belt": "wood_dk", "gem": "purple", "gem2": "pink"},
}


def draw_loan_shark(coin_y, grin=1, lean=0, look=None):
    k = {"hair": "long", "hair_c": "grey_lt", "skin": "skin", "skin_lt": "skin_lt", "vest": "tan", "trim": "purple",
         "shirt": "plum_dk", "sleeve": "grey_dk", "cuff": "purple", "belt": "gold", "gem": "blue", "gem2": "cyan"}
    k.update(look or {})
    if k.get("cloth"):
        main, dark, light = REGION_CLOTH[k["cloth"]]
        k.update({"vest": main, "sleeve": dark, "trim": light, "cuff": light})
    img = new(48, 48)
    ox = lean
    cx = 24 + ox
    # Boots and legs.
    for x0 in (cx - 4, cx + 1):
        rect(img, x0, 36, x0 + 2, 43, "navy_dk")
        rect(img, x0 - 1, 44, x0 + 3, 46, "ink")
    # Long vest down to the knees, open at the front over a dark shirt.
    rect(img, cx - 6, 22, cx + 5, 38, k["vest"])
    rect(img, cx - 1, 22, cx, 37, k["shirt"])
    rect(img, cx - 1, 22, cx, 25, k["skin"])     # the open neck
    for y in range(22, 39):                      # the wavy trim
        w = (y // 2) % 2
        put(img, cx - 6 + w, y, k["trim"])
        put(img, cx + 5 - w, y, k["trim"])
        put(img, cx - 2, y, k["trim"])
        put(img, cx + 1, y, k["trim"])
    for x in range(cx - 6, cx + 6):              # the hem
        put(img, x, 38 + (x % 2), k["trim"])
    # The wide belt: jewels set in it.
    rect(img, cx - 6, 29, cx + 5, 31, k["belt"])
    for x in range(cx - 5, cx + 5, 3):
        rect(img, x, 30, x + 1, 30, k["gem"])
    put(img, cx - 2, 30, k["gem2"])
    # Arms in sleeves with cuffs: the back one on his hip, the front one up,
    # flipping a pearl.
    for d in (0, 1):
        line(img, cx + 5, 23 + d, cx + 7, 27 + d, k["sleeve"])
    rect(img, cx + 6, 27, cx + 8, 28, k["cuff"])
    rect(img, cx + 6, 29, cx + 7, 30, k["skin"])
    for d in (0, 1):
        line(img, cx - 6, 23 + d, cx - 8, 26 + d, k["sleeve"])
    rect(img, cx - 9, 26, cx - 8, 27, k["cuff"])
    rect(img, cx - 10, 25, cx - 9, 26, k["skin"])
    disc(img, cx - 10, coin_y, 1, "white")
    put(img, cx - 10, coin_y, "grey_lt")
    # Head.
    hx, hy = cx - 4, 13
    hair = k["hair_c"]
    if k["hair"] == "long":
        rect(img, hx - 1, hy - 1, hx + 7, hy + 9, hair)      # the hair behind
        rect(img, hx + 6, hy + 6, hx + 8, hy + 12, hair)     # down his back
    rect(img, hx, hy + 1, hx + 5, hy + 8, k["skin_lt"])      # the face
    rect(img, hx, hy + 7, hx + 5, hy + 8, k["skin"])         # jaw shade
    if k["hair"] == "long":
        rect(img, hx - 1, hy - 1, hx + 6, hy, hair)          # fringe
        put(img, hx, hy + 1, hair)
    elif k["hair"] == "short":
        rect(img, hx - 1, hy - 1, hx + 6, hy + 1, hair)
        rect(img, hx + 5, hy, hx + 6, hy + 4, hair)
    elif k["hair"] == "bald":
        rect(img, hx, hy, hx + 5, hy, k["skin_lt"])         # a shiny crown
        put(img, hx + 2, hy, "white")
        rect(img, hx + 5, hy + 2, hx + 6, hy + 4, hair)     # a bit at the side
    elif k["hair"] == "hat":
        rect(img, hx + 5, hy + 1, hx + 6, hy + 4, hair)
        rect(img, hx - 3, hy, hx + 8, hy, k["hat_c"])        # the brim
        rect(img, hx - 1, hy - 4, hx + 6, hy - 1, k["hat_c"])  # the crown
        rect(img, hx - 1, hy - 2, hx + 6, hy - 2, "gold")     # the band
    put(img, hx + 1, hy + 3, "ink")                          # eyes, narrowed
    put(img, hx + 4, hy + 3, "ink")
    put(img, hx + 1, hy + 2, "grey")
    put(img, hx + 4, hy + 2, "grey")
    if k.get("patch"):                                       # an eye patch
        rect(img, hx, hy + 2, hx + 2, hy + 4, "ink")
        line(img, hx + 2, hy + 2, hx + 6, hy + 1, "ink")
    if k.get("beard"):
        rect(img, hx, hy + 7, hx + 5, hy + 9, hair)
    if grin:                                                 # the grin
        rect(img, hx + 1, hy + 6, hx + 4, hy + 6, "white")
        put(img, hx, hy + 5, "wood_dk")
        put(img, hx + 5, hy + 5, "wood_dk")
    else:
        rect(img, hx + 1, hy + 6, hx + 4, hy + 6, "wood_dk")
    if k.get("moustache"):
        rect(img, hx, hy + 5, hx + 5, hy + 5, hair)
        put(img, hx - 1, hy + 6, hair)
        put(img, hx + 6, hy + 6, hair)
    rect(img, hx + 2, hy + 9, hx + 3, hy + 9, k["skin"])     # neck
    outline(img, "ink")
    return img


def build_loan_shark():
    frames = [(25, 1), (21, 1), (19, 1), (22, 1), (25, 0), (25, 1)]
    ms = [140, 110, 110, 110, 400, 500]
    for name, look in SHARK_LOOKS.items():
        idle = [draw_loan_shark(y, grin=g, look=look) for y, g in frames]
        write_sheet(os.path.join(OUT, "characters", name + ".png"), [("idle", idle, ms)])


# --- The world map's paper (issue #660) ------------------------------------------------------
# Deovandski: "For the current option of 'parchment' world map, can you add a paper texture on it as well?" A
# 256 x 256 tile of paper, grey on white so the shader multiplies it over the map's own colours: a fine grain,
# short fibres, a few soft stains. It wraps at its edges (every mark is drawn at its place on all sides), so it
# tiles without a seam. The map paper shader repeats it over the Parchment map.

def build_map_paper():
    import random
    size = 256
    rnd = random.Random(660)
    img = Image.new("L", (size, size), 236)
    px = img.load()
    def dot(x, y, v):
        x %= size
        y %= size
        px[x, y] = max(150, min(255, px[x, y] + v))
    for _ in range(9000):                                   # the grain
        dot(rnd.randrange(size), rnd.randrange(size), rnd.choice((-14, -9, -6, 6, 9)))
    for _ in range(260):                                    # fibres
        x, y = rnd.uniform(0, size), rnd.uniform(0, size)
        a = rnd.uniform(0, math.tau)
        n = rnd.randint(4, 11)
        v = rnd.choice((-16, -11, 8))
        for k in range(n):
            dot(int(x + math.cos(a) * k), int(y + math.sin(a) * k), v)
            a += rnd.uniform(-0.25, 0.25)
    for _ in range(7):                                      # soft stains, wrapped
        cx, cy, r = rnd.uniform(0, size), rnd.uniform(0, size), rnd.uniform(14, 34)
        for yy in range(int(cy - r), int(cy + r) + 1):
            for xx in range(int(cx - r), int(cx + r) + 1):
                d = math.hypot(xx - cx, yy - cy) / r
                if d < 1.0:
                    dot(xx, yy, -int((1.0 - d) * (1.0 - d) * 18))
    out = Image.merge("RGBA", (img, img, img, Image.new("L", (size, size), 255)))
    path = os.path.join(OUT, "ui", "map_paper_texture.png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    out.save(path)


# --- The tailor (issue #658) ---------------------------------------------------------------
# Deovandski: "add animation of a tailor sewing. Use Kianna as reference"; then "Just the image of Kianna, but not
# actually her". An unnamed tailor in Kianna's shape (the series' Illustrations/Characters/Kianna.png): plump, a tall
# white bucket hat with a little branch emblem, brown hair, puffed sleeves, a laced grey corset over a full skirt with
# a pale hem. She sits behind her table, a bolt of cloth on it, and sews: her hand lifts the needle and thread, then
# dips back into the cloth. One animation in five colourings, one per region (REGION_CLOTH): the dress, the hat's band
# and emblem, and the cloth. A 48 x 48 frame like the guard's, tag "sew".

def draw_tailor(frame, cloth):
    main, dark, light = REGION_CLOTH[cloth]
    img = new(48, 48)
    cx = 22
    for y in range(30, 46):                                   # the full skirt, to the floor
        w = 7 + (y - 30) // 2
        rect(img, cx - w, y, cx + w, y, main)
    rect(img, cx - 15, 45, cx + 15, 46, "grey_lt")             # its pale hem
    for x in range(cx - 4, cx + 5, 4):                        # folds
        line(img, x, 33, x + (x - cx) // 3, 44, dark)
    rect(img, cx - 6, 22, cx + 6, 30, "grey_dk")               # the laced corset
    for y in range(23, 30, 2):
        put(img, cx - 1, y, "ink")
        put(img, cx + 1, y + 1, "ink")
    rect(img, cx - 6, 21, cx + 6, 21, main)                    # the frilly neckline
    disc(img, cx - 8, 23, 3, main)                             # puffed sleeves
    disc(img, cx + 8, 23, 3, main)
    put(img, cx - 9, 22, light)
    put(img, cx + 7, 22, light)
    hx, hy = cx - 4, 12
    rect(img, hx - 1, hy, hx + 8, hy + 9, "wood_dk")           # brown hair
    rect(img, hx, hy + 2, hx + 7, hy + 8, "skin_lt")           # face
    put(img, hx + 2, hy + 4, "ink")
    put(img, hx + 5, hy + 4, "ink")
    rect(img, hx + 3, hy + 7, hx + 4, hy + 7, "pink_lt")       # a pleased little smile
    rect(img, hx - 1, hy - 9, hx + 8, hy + 1, "white")         # the bucket hat
    rect(img, hx - 1, hy - 1, hx + 8, hy, main)                # its band
    line(img, hx + 3, hy - 7, hx + 3, hy - 3, main)            # its emblem: a little branch
    line(img, hx + 3, hy - 5, hx + 5, hy - 7, main)
    line(img, hx + 3, hy - 4, hx + 1, hy - 6, main)
    rect(img, 4, 34, 43, 36, "wood")                           # the table
    rect(img, 6, 37, 7, 46, "wood_dk")
    rect(img, 40, 37, 41, 46, "wood_dk")
    rect(img, 9, 30, 30, 33, light)                            # the bolt of cloth on it
    rect(img, 9, 33, 30, 33, dark)
    rect(img, cx - 12, 29, cx - 10, 31, "skin_lt")             # the hand holding the cloth
    lift = [0, 3, 6, 8, 6, 3][frame]                           # the needle hand rises and dips
    nx, ny = cx + 6 + lift // 2, 30 - lift
    line(img, cx + 8, 24, nx, ny, main)
    rect(img, nx - 1, ny - 1, nx + 1, ny + 1, "skin_lt")
    line(img, nx, ny - 1, nx + 1, ny - 4, "grey_lt")           # the needle
    line(img, nx + 1, ny - 4, cx - 2, 31, light)               # the thread back to the cloth
    return outline(img, "ink")


def build_tailor():
    ms = [160, 110, 110, 220, 110, 110]
    for cloth in REGION_CLOTH:
        frames = [draw_tailor(f, cloth) for f in range(6)]
        write_sheet(os.path.join(OUT, "characters", "tailor_" + cloth + ".png"), [("sew", frames, ms)])


# --- The fishmonger's stall (issue #822) ---------------------------------------------------------
# Deovandski: "a market stall with fishes and someone behind it calling the player in. It will be colored according
# to the kingdoms colors", and for Forway "Grey and black stripes" (its own clothes are too dark to read on the
# screen's dark ground). A striped awning on two posts, a counter with fish on ice and a blank price slate (no words in
# art), and the fishmonger behind it in a bandana and an apron: he cups a hand to his mouth and calls (sound lines,
# no words) while waving a fish over his head, then rests a moment. A 72 x 52 frame, tag "call", eight frames, one
# sheet per region colouring (REGION_CLOTH), like the tailor's.

STALL_AWNING = {"forway": ("grey", "ink")}   # the awning's two stripes where the region's own would not read


def _stall_fish(img, x, y, body, belly, flip=False):
    d = -1 if flip else 1                                    # a small fish lying on the ice
    ellipse(img, x, y, 4, 2, body)
    rect(img, x - 3, y + 1, x + 3, y + 1, belly)
    poly(img, [(x + 4 * d, y), (x + 7 * d, y - 2), (x + 7 * d, y + 2)], body)
    put(img, x - 2 * d, y - 1, "ink")


def draw_fishmonger(frame, cloth):
    main, dark, light = REGION_CLOTH[cloth]
    stripe_a, stripe_b = STALL_AWNING.get(cloth, (main, light))
    img = new(72, 52)
    rect(img, 5, 10, 6, 50, "wood_dk")                       # the posts
    rect(img, 65, 10, 66, 50, "wood_dk")
    cx = 36
    rect(img, cx - 7, 26, cx + 7, 38, main)                  # his shirt
    rect(img, cx - 4, 27, cx + 4, 38, "white")               # the apron and its strap
    rect(img, cx - 4, 27, cx + 4, 27, dark)
    hx, hy = cx - 4, 16
    rect(img, hx, hy, hx + 8, hy + 9, "skin")                # face
    rect(img, hx - 1, hy - 2, hx + 9, hy + 1, main)          # the bandana, its knot's tail
    put(img, hx + 9, hy + 2, main)
    put(img, hx + 10, hy + 3, light)
    put(img, hx + 2, hy + 4, "ink")
    put(img, hx + 6, hy + 4, "ink")
    mouth = [0, 1, 2, 2, 1, 0, 0, 0][frame]
    if mouth:                                                # calling out, a hand cupped by his mouth
        rect(img, hx + 3, hy + 6, hx + 5, hy + 6 + mouth, "ink")
        rect(img, hx - 3, hy + 5, hx - 1, hy + 8, "skin")
        line(img, cx - 7, 28, hx - 2, hy + 8, main)
        for i in range(mouth + 1):                           # the call's sound lines
            line(img, hx - 6 - i * 2, hy + 3 - i, hx - 6 - i * 2, hy + 9 + i, "white")
    else:
        rect(img, hx + 3, hy + 7, hx + 5, hy + 7, "red_dk")
        rect(img, cx - 10, 30, cx - 8, 34, "skin")
    wave = [0, 0, 1, 2, 3, 2, 1, 0][frame]                   # the other hand waves a fish by its tail
    ax, ay = cx + 10 + wave, 22 - wave * 2
    line(img, cx + 7, 28, ax, ay + 3, main)
    rect(img, ax - 1, ay + 2, ax + 1, ay + 4, "skin")
    ellipse(img, ax + 1, ay - 2, 2, 4, "blue")
    put(img, ax + 1, ay - 5, "ink")
    poly(img, [(ax, ay + 2), (ax - 2, ay + 4), (ax + 3, ay + 4)], "blue_dk")
    for x in range(2, 70):                                   # the striped awning, its scalloped edge
        rect(img, x, 4, x, 9, stripe_a if (x // 6) % 2 == 0 else stripe_b)
    for x in range(2, 70, 6):
        disc(img, x + 3, 10, 2, stripe_a if (x // 6) % 2 == 0 else stripe_b)
    rect(img, 2, 3, 69, 3, dark)
    rect(img, 3, 38, 68, 50, "wood")                         # the counter
    rect(img, 3, 38, 68, 39, "wood_dk")
    rect(img, 5, 41, 66, 41, "wood_dk")
    rect(img, 6, 34, 65, 38, "grey_lt")                      # the ice and the fish on it
    dither(img, 6, 34, 65, 38, "grey_lt", "white", 0.35)
    _stall_fish(img, 12, 35, "blue", "cyan")
    _stall_fish(img, 22, 36, "grey", "grey_lt", True)
    _stall_fish(img, 49, 35, "orange", "yellow")
    _stall_fish(img, 58, 36, "blue_dk", "blue", True)
    rect(img, 57, 43, 64, 48, "ink")                         # a blank price slate
    rect(img, 58, 44, 63, 47, "navy")
    return outline(img, "ink")


def build_fishmonger():
    ms = [180, 120, 120, 220, 120, 160, 260, 260]
    for cloth in REGION_CLOTH:
        frames = [draw_fishmonger(f, cloth) for f in range(8)]
        write_sheet(os.path.join(OUT, "characters", "fishmonger_" + cloth + ".png"), [("call", frames, ms)])


# --- The Nari Gel shop's vendor (issue #1071) ----------------------------------------------------
# Deovandski: "introduce an animation cycle of a vendor with several Nari gels behind them". Two shelves of gels in the
# World Lore's own vials (Science - Nari Gels: a flared glass with a thick cork, bits floating in the gel), a counter
# with a cloth in the town's colour, and the vendor behind it in round glasses and an apron. A gel is ground Nari and
# water, so they grind blue Nari in a mortar, hold the new vial up while it glows, and the gels behind them bubble.
# A 72 x 52 frame like the fishmonger's stall, tag "mix", eight frames, one sheet per region colouring (REGION_CLOTH).

GEL_COLOURS = [("cyan", "white"), ("red", "pink_lt"), ("green", "yellow"), ("gold", "yellow"), ("purple", "pink"),
               ("grey_lt", "white"), ("orange", "yellow"), ("blue", "cyan"), ("pink", "pink_lt")]


def _gel_vial(img, x, base, colour, frame):
    """A lore vial, 7 wide and 8 tall, standing on y = base; its bits rise as the frames go."""
    gel, bit = GEL_COLOURS[colour % len(GEL_COLOURS)]
    rect(img, x + 1, base - 7, x + 5, base - 5, "wood")      # the cork
    rect(img, x + 1, base - 7, x + 5, base - 7, "tan")
    rect(img, x, base - 4, x + 6, base - 4, "white")         # the flared rim
    rect(img, x, base - 3, x + 6, base - 2, gel)
    rect(img, x + 1, base - 1, x + 5, base, gel)
    put(img, x, base - 3, "white")
    k = (frame + colour * 3) % 8
    if k < 4:                                                # a bit rising through the gel
        put(img, x + 2 + colour % 3, base - k, bit)
    put(img, x + 4 - colour % 2, base - (k // 2 + colour) % 4, bit)


def draw_gel_vendor(frame, cloth):
    main, dark, light = REGION_CLOTH[cloth]
    if cloth == "forway":                                    # its black would be lost on the shelves
        main, dark, light = "grey_dk", "navy", "grey_lt"
    img = new(72, 52)
    rect(img, 3, 1, 68, 40, "plum_dk")                       # the shelves' back and sides
    rect(img, 3, 1, 4, 50, "wood_dk")
    rect(img, 67, 1, 68, 50, "wood_dk")
    rect(img, 3, 0, 68, 1, "wood")
    for y in (13, 26):
        rect(img, 5, y, 66, y, "wood")
        rect(img, 5, y + 1, 66, y + 1, "wood_dk")
    for i, x in enumerate((6, 15, 24, 59, 50)):    # room on the right for the new gel's glow
        _gel_vial(img, x, 12, i, frame)
    for i, x in enumerate((6, 15, 24, 59)):
        _gel_vial(img, x, 25, i + 5, frame)
    up = [0, 0, 0, 0, 1, 2, 2, 1][frame]                     # grinding (0 to 3), then the vial goes up to the light
    who = new(72, 52)
    cx = 36
    hx, hy = cx - 4, 12 + (1 if frame in (1, 3) else 0)      # the head dips with the grinding
    rect(who, cx - 7, 23, cx + 7, 40, main)                  # the coat
    rect(who, cx - 7, 23, cx - 6, 40, dark)
    rect(who, cx - 4, 26, cx + 4, 40, "white")               # the apron and its straps
    rect(who, cx - 4, 23, cx - 3, 26, "white")
    rect(who, cx + 3, 23, cx + 4, 26, "white")
    put(who, cx + 2, 34, "cyan"); put(who, cx + 3, 36, "red")   # gel stains
    rect(who, hx, hy, hx + 8, hy + 10, "skin_lt")            # face
    rect(who, hx - 1, hy - 1, hx + 9, hy + 2, "grey_lt")     # grey hair, a bun on top
    rect(who, hx - 1, hy + 3, hx - 1, hy + 6, "grey_lt")
    rect(who, hx + 9, hy + 3, hx + 9, hy + 6, "grey_lt")
    rect(who, cx - 1, hy - 4, cx + 1, hy - 2, "grey_lt")
    rect(who, cx - 2, hy - 3, cx + 2, hy - 2, "grey_lt")
    rect(who, cx - 2, hy - 1, cx + 2, hy - 1, main)          # tied with a ribbon
    for ex in (hx + 1, hx + 5):                              # round glasses
        rect(who, ex, hy + 4, ex + 2, hy + 6, "white")
        put(who, ex + 1, hy + (6 if up == 0 else 4), "ink")  # looking down at the mortar, or up at the vial
    put(who, hx + 4, hy + 5, "ink")
    rect(who, hx + 3, hy + 8, hx + 5, hy + 8, "red_dk")
    if up == 2:
        put(who, hx + 2, hy + 7, "red_dk"); put(who, hx + 6, hy + 7, "red_dk")   # pleased with it
    mx = 26                                                  # the mortar on the counter, and the pestle
    swing = [-1, 0, 1, 0, 0, 0, 0, 0][frame]
    rect(who, cx - 10, 27, cx - 7, 32, main)
    if up == 0:
        line(who, cx - 9, 32, mx + swing, 31, main)
        rect(who, mx + swing - 1, 29, mx + swing + 1, 31, "skin_lt")
        line(who, mx + swing, 27, mx, 34, "sand")
    else:
        line(who, cx - 9, 31, mx + 2, 33, main)
        rect(who, mx + 1, 31, mx + 3, 33, "skin_lt")         # the hand rests on the mortar's rim
        line(who, mx - 3, 28, mx - 1, 34, "sand")            # the pestle left in it
    ax, ay = cx + 11 + up // 2, 33 - up * 7                            # the other arm: on the counter, or holding the vial up
    line(who, cx + 7, 26, ax, ay + 2, main)
    line(who, cx + 7, 27, ax, ay + 3, main)
    line(who, cx + 7, 28, ax, ay + 4, dark)
    rect(who, ax - 1, ay + 1, ax + 1, ay + 3, "skin_lt")
    vial = new(72, 52)
    _gel_vial(vial, ax - 3, ay + 1, 7, frame)
    outline(vial, "ink")
    who = outline(who, "ink")
    who.alpha_composite(vial)
    if up == 2:                                              # the new gel glows, brighter and brighter
        hot = "cyan" if frame == 5 else "white"
        rect(who, ax - 2, ay - 1, ax + 2, ay + 1, "cyan")
        rect(who, ax - 1, ay - 1, ax + 1, ay, "white")
        d = 0 if frame == 5 else 1
        for sx in (-1, 1):                                   # rays round it
            line(who, ax + sx * (6 + d), ay - 2, ax + sx * (7 + d), ay - 2, hot)
            line(who, ax + sx * (5 + d), ay - 7 - d, ax + sx * (6 + d), ay - 8 - d, hot)
        line(who, ax, ay - 9 - d, ax, ay - 10 - d, hot)
    img.alpha_composite(who)
    rect(img, 1, 39, 70, 50, "wood")                         # the counter, a cloth over it
    rect(img, 1, 38, 70, 39, "tan")
    rect(img, 8, 38, 63, 44, main)
    rect(img, 8, 38, 63, 38, light)
    for x in range(8, 63, 8):
        disc(img, x + 4, 45, 3, main)
    rect(img, 1, 48, 70, 50, "wood_dk")
    m = new(72, 52)
    rect(m, mx - 4, 33, mx + 4, 36, "grey")                  # the mortar, blue Nari in it
    rect(m, mx - 3, 37, mx + 3, 38, "grey_dk")
    rect(m, mx - 3, 33, mx + 3, 33, "blue")
    put(m, mx - 1 + swing, 33, "cyan")
    img.alpha_composite(outline(m, "ink"))
    if frame in (0, 2):                                      # a little blue dust
        put(img, mx - 6, 31, "blue"); put(img, mx + 6, 30, "cyan")
    for i, x in enumerate((9, 55)):                          # two for sale on the counter
        v = new(72, 52)
        _gel_vial(v, x, 37, 2 + i, frame)
        img.alpha_composite(outline(v, "ink"))
    return outline(img, "ink")


def build_gel_vendor():
    ms = [140, 140, 140, 140, 120, 420, 420, 160]
    for cloth in REGION_CLOTH:
        frames = [draw_gel_vendor(f, cloth) for f in range(8)]
        write_sheet(os.path.join(OUT, "characters", "gel_vendor_" + cloth + ".png"), [("mix", frames, ms)])


# --- Who sells the goods, and the town's cook (white paper review, answer 18) ---------------------
# Deovandski, 2026-12-24, OK'd a vendor for the goods stall and a cook for the restaurant, animated like the Nari Gel
# shop's. The game draws the shelves, the counter and what's for sale (CounterArt), so these are only the person and what
# they work with, standing on the counter's top edge (the frame's last row). 48 x 40 frames, eight of them, one sheet per
# region colouring (REGION_CLOTH). The vendor scoops Sanbi Salt out of a sack and lets it pour back (tag "sell"); the cook
# tosses a fish in a pan (tag "cook"). Neither is anyone from the series.

def _shop_cloth(cloth):
    return ("grey_dk", "navy", "grey_lt") if cloth == "forway" else REGION_CLOTH[cloth]   # its black would be lost on the wall


def draw_goods_vendor(frame, cloth):
    main, dark, light = _shop_cloth(cloth)
    img = new(48, 40)
    cx = 20
    lift = [0, 0, 3, 7, 10, 10, 10, 4][frame]                # the scoop: down in the sack, up, pouring, back
    hx, hy = cx - 4, 9 + (1 if frame in (0, 1) else 0)
    rect(img, cx - 8, 21, cx + 8, 39, "sand")                # a plain shirt, sleeves rolled up
    rect(img, cx - 8, 21, cx - 7, 39, "tan")
    rect(img, cx - 5, 24, cx + 5, 39, main)                  # the apron, its pocket and straps
    rect(img, cx - 5, 21, cx - 4, 24, main)
    rect(img, cx + 4, 21, cx + 5, 24, main)
    rect(img, cx - 3, 32, cx + 3, 32, dark)
    rect(img, hx, hy, hx + 8, hy + 10, "skin")               # face
    rect(img, hx - 1, hy + 1, hx - 1, hy + 6, "rust")        # red hair under the hat, down to a beard
    rect(img, hx + 9, hy + 1, hx + 9, hy + 6, "rust")
    rect(img, hx, hy + 7, hx + 8, hy + 11, "rust")
    rect(img, hx + 1, hy + 12, hx + 7, hy + 12, "rust")
    rect(img, hx + 3, hy + 8, hx + 5, hy + 8, "white" if frame in (4, 5, 6) else "red_dk")   # a grin as it pours
    down = 1 if frame in (0, 1) else 0
    put(img, hx + 2, hy + 4 + down, "ink")
    put(img, hx + 6, hy + 4 + down, "ink")
    put(img, hx + 4, hy + 5, "tan")
    rect(img, hx - 5, hy - 1, hx + 13, hy, "tan")            # a wide straw hat, its band in the town's colour
    rect(img, hx - 1, hy - 5, hx + 9, hy - 1, "sand")
    rect(img, hx - 1, hy - 2, hx + 9, hy - 2, main)
    line(img, cx - 8, 23, cx - 12, 31, "sand")               # one hand on the counter
    line(img, cx - 9, 23, cx - 13, 31, "tan")
    rect(img, cx - 14, 32, cx - 11, 38, "skin")
    ax, ay = cx + 17, 29 - lift                              # the other with the scoop
    line(img, cx + 8, 23, ax - 3, ay, "sand")
    line(img, cx + 8, 24, ax - 3, ay + 1, "sand")
    line(img, cx + 8, 25, ax - 3, ay + 2, "tan")
    rect(img, ax - 3, ay - 1, ax - 1, ay + 1, "skin")
    img = outline(img, "ink")
    top = new(48, 40)
    if frame not in (0, 1):
        rect(top, ax, ay, ax + 5, ay + 1, "grey_lt")         # the scoop, salt heaped on it
        rect(top, ax, ay + 2, ax + 4, ay + 2, "grey")
        if frame in (2, 3, 4):
            rect(top, ax + 1, ay - 1, ax + 4, ay - 1, "white")
    img.alpha_composite(outline(top, "ink"))
    sack = new(48, 40)
    poly(sack, [(29, 39), (28, 31), (30, 28), (44, 28), (46, 31), (45, 39)], "tan")   # the sack, rolled open
    rect(sack, 29, 27, 45, 28, "sand")
    rect(sack, 31, 26, 43, 27, "white")
    rect(sack, 34, 25, 40, 25, "white")
    line(sack, 31, 32, 32, 38, "wood")
    line(sack, 43, 31, 42, 37, "wood")
    rect(sack, 35, 32, 39, 36, main)                         # the town's mark on it: a plain diamond
    put(sack, 35, 32, "tan"); put(sack, 39, 32, "tan"); put(sack, 35, 36, "tan"); put(sack, 39, 36, "tan")
    img.alpha_composite(outline(sack, "ink"))
    if frame in (4, 5, 6):                                   # the salt pouring back
        for y in range(ay + 2, 25):
            if (y + frame) % 3:
                put(img, ax + 5, y, "white")
            if (y * 2 + frame) % 5 == 0:
                put(img, ax + 6, y, "grey_lt")
    return img


def draw_cook(frame, cloth):
    main, dark, light = _shop_cloth(cloth)
    img = new(48, 40)
    cx = 18
    toss = [0, 0, -2, 1, 1, 0, 0, 0][frame]                  # the pan dips, then flicks up
    hx, hy = cx - 4, 12 + (1 if frame == 2 else 0)
    rect(img, cx - 8, 23, cx + 8, 39, "white")               # the jacket, buttoned
    rect(img, cx - 8, 23, cx - 7, 39, "grey_lt")
    for y in (28, 32, 36):
        put(img, cx - 2, y, "grey_dk")
        put(img, cx + 2, y, "grey_dk")
    rect(img, cx - 5, 22, cx + 5, 24, main)                  # a neckerchief in the town's colour
    poly(img, [(cx - 2, 24), (cx + 2, 24), (cx, 27)], main)
    rect(img, hx, hy, hx + 8, hy + 9, "skin_lt")             # face, a dark plait over the shoulder
    rect(img, hx - 1, hy, hx - 1, hy + 9, "wood_dk")
    rect(img, hx + 9, hy, hx + 9, hy + 4, "wood_dk")
    line(img, hx - 2, hy + 7, hx - 4, hy + 17, "wood_dk")
    line(img, hx - 3, hy + 7, hx - 5, hy + 17, "wood_dk")
    put(img, hx - 5, hy + 18, main)
    up = -1 if frame in (3, 4) else 0                        # the eyes follow the fish
    put(img, hx + 3, hy + 4 + up, "ink")
    put(img, hx + 7, hy + 4 + up, "ink")
    rect(img, hx + 4, hy + 7, hx + 6, hy + 7, "red_dk")
    if frame in (3, 4, 5):
        put(img, hx + 3, hy + 6, "red_dk"); put(img, hx + 7, hy + 6, "red_dk")
    rect(img, hx - 1, hy - 2, hx + 9, hy, main)              # the hat's band, and the puffed hat
    for dx, r in ((0, 3), (4, 4), (8, 3)):
        disc(img, hx + dx, hy - 5, r, "white")
    line(img, hx + 2, hy - 6, hx + 2, hy - 3, "grey_lt")
    line(img, hx + 6, hy - 6, hx + 6, hy - 3, "grey_lt")
    line(img, cx - 8, 25, cx - 12, 33, "white")              # one hand on the counter
    line(img, cx - 9, 25, cx - 13, 33, "grey_lt")
    rect(img, cx - 14, 34, cx - 11, 38, "skin_lt")
    ax, ay = cx + 13, 30 - toss                              # the other on the pan's handle
    line(img, cx + 8, 25, ax - 1, ay, "white")
    line(img, cx + 8, 26, ax - 1, ay + 1, "white")
    line(img, cx + 8, 27, ax - 1, ay + 2, "grey_lt")
    rect(img, ax - 1, ay, ax + 1, ay + 2, "skin_lt")
    img = outline(img, "ink")
    stove = new(48, 40)
    rect(stove, 33, 36, 46, 39, "grey_dk")                   # a little iron stove on the counter
    rect(stove, 35, 38, 44, 38, "orange" if frame % 2 else "gold")
    img.alpha_composite(outline(stove, "ink"))
    pan = new(48, 40)
    line(pan, ax + 1, ay + 1, 33, 31 - toss, "wood")
    rect(pan, 33, 31 - toss, 46, 32 - toss, "navy")
    rect(pan, 34, 33 - toss, 45, 33 - toss, "ink")
    img.alpha_composite(outline(pan, "ink"))
    fy = [29, 29, 31, 17, 11, 17, 28, 29][frame]             # the fish: in the pan, up in the air, over, and back
    turned = frame in (5, 6, 7)
    fish = new(48, 40)
    d = -1 if turned else 1
    body, belly = ("orange", "gold") if turned else ("blue", "cyan")
    if frame == 4:                                           # on its edge at the top
        ellipse(fish, 40, fy, 2, 4, "blue")
        rect(fish, 41, fy - 2, 41, fy + 2, "orange")
        poly(fish, [(40, fy + 4), (38, fy + 7), (42, fy + 7)], "blue_dk")
    else:
        ellipse(fish, 40, fy, 4, 2, body)
        rect(fish, 38, fy + 1, 42, fy + 1, belly)
        poly(fish, [(40 + 4 * d, fy), (40 + 7 * d, fy - 2), (40 + 7 * d, fy + 2)], body)
        put(fish, 40 - 2 * d, fy - 1, "ink")
    img.alpha_composite(outline(fish, "ink"))
    if frame in (0, 1, 6, 7):                                # steam while it fries
        for k, x in enumerate((37, 43)):
            y = 23 - (frame * 2 + k * 3) % 8
            line(img, x, y, x + (1 if (frame + k) % 2 else -1), y - 3, "white")
    return img


def build_counter_people():
    for cloth in REGION_CLOTH:
        write_sheet(os.path.join(OUT, "characters", "goods_vendor_" + cloth + ".png"),
                    [("sell", [draw_goods_vendor(f, cloth) for f in range(8)], [260, 200, 140, 140, 200, 200, 260, 160])])
        write_sheet(os.path.join(OUT, "characters", "cook_" + cloth + ".png"),
                    [("cook", [draw_cook(f, cloth) for f in range(8)], [320, 320, 160, 110, 150, 110, 200, 320])])


# --- The White Roundie (issue #161) ------------------------------------------------------------
# From the series (World Lore, Beasts: White Roundies; Illustrations/Beasts/
# White Roundies.png): a big seal-like mammal from Whiteland, bigger than a
# person. Grey head and back, a pale belly and tail flukes, a rusty-orange
# collar with long striped (orange and black) sensory tentacles around the
# neck, front flippers, whiskers and a gentle smile. A 64 x 40 frame, lying
# on the shore facing left (towards Sinoi). Tags: idle (breathing, the
# tentacles swaying), eat (head up, gulps a fish), purr (eyes shut, the
# tentacles trembling: the rumble when you rub its belly).

def draw_roundie(sway=0, head=0, mouth=0, fish=False, eyes=1, tremble=0):
    img = new(64, 40)
    # Tail flukes, then the body: grey back, pale belly.
    poly(img, [(50, 28), (62, 20), (60, 27), (63, 34), (50, 33)], "grey_lt")
    line(img, 56, 24, 60, 22, "grey")
    ellipse(img, 36, 28, 18, 8, "grey_lt")
    ellipse(img, 36, 25, 17, 6, "grey_dk")
    ellipse(img, 38, 31, 15, 4, "white")
    dither(img, 22, 28, 50, 30, "grey_lt", "white", 0.5)
    # Front flipper.
    poly(img, [(26, 30), (18, 38), (24, 38), (31, 33)], "grey_dk")
    # The collar.
    ellipse(img, 22, 22 - head, 5, 6, "orange_dk")
    # Head: round, grey, a paler snout, whiskers.
    hy = 15 - head
    disc(img, 15, hy, 7, "grey_dk")
    ellipse(img, 10, hy + 3, 4, 3, "grey")
    put(img, 6, hy + 2, "ink")                     # nose
    if eyes:
        put(img, 13, hy - 2, "ink")
        put(img, 14, hy - 3, "white")
    else:
        line(img, 12, hy - 2, 14, hy - 2, "ink")   # eyes shut, content
    if mouth:
        ellipse(img, 9, hy + 5, 2, 1 + mouth, "ink")
        if fish:
            poly(img, [(8, hy + 5), (1, hy + 3), (1, hy + 8)], "blue")    # a fish going down
            put(img, 2, hy + 5, "ink")
    else:
        line(img, 8, hy + 5, 11, hy + 6, "ink")     # the smile
    for k in (-1, 1):
        line(img, 8, hy + 3, 3, hy + 3 + k * 2, "grey_lt")   # whiskers
    # The sensory tentacles: long, striped orange and black, swaying back.
    for k in range(7):
        x0, y0 = 20 + (k % 3), 19 - head + k * 2
        x1 = 30 + k * 2 + sway + (tremble if k % 2 else -tremble)
        y1 = 12 - head + k * 4 + (sway if k % 2 else 0)
        n = max(abs(x1 - x0), abs(y1 - y0))
        for i in range(n + 1):
            x = round(x0 + (x1 - x0) * i / n)
            y = round(y0 + (y1 - y0) * i / n)
            put(img, x, y, "orange" if (i // 2) % 2 == 0 else "ink")
    outline(img, "ink")
    return img


def build_roundie():
    idle = [draw_roundie(sway=s) for s in (0, 1, 2, 1)]
    eat = [draw_roundie(head=2, mouth=1), draw_roundie(head=3, mouth=2, fish=True), draw_roundie(head=2, mouth=1), draw_roundie()]
    purr = [draw_roundie(eyes=0, tremble=t) for t in (0, 1, 0, 1)]
    write_sheet(os.path.join(OUT, "characters", "white_roundie.png"),
                [("idle", idle, [300, 300, 300, 300]), ("eat", eat, [180, 260, 180, 300]), ("purr", purr, [70, 70, 70, 70])])



# --- Sinoi won't go there (issue #200) -------------------------------------------------
# The map's pop-up for a place Sinoi never goes to shows him reacting: freezing
# (Fuhrair, Old Fuhrair), sweating (Gandew, Sundeath) or scared (Hifuna). The
# same 48 x 48 frame and feet as sinoi.png, no rod. Tags cold, hot, scared.

def _head_at(p):
    return 17 + p["lean"], 15 + p["crouch"]


def react_cold(i):
    shiver = (0, 1, 0, -1, 0, 1)[i]
    p = pose(grip=(22, 28), front=(18, 28), crouch=1, lean=shiver, mouth=i % 2 == 1)
    body, _, _ = draw_sinoi(p)
    body = recolour(body, {"skin": "grey"})                         # the shade goes grey-blue
    hx, hy = _head_at(p)
    put(body, hx + 6, hy + 4, "cyan")                               # a cold nose
    put(body, hx + 5, hy + 5, "blue")                               # blue lips
    put(body, hx + 4, hy + 4, "pink_lt")                            # a nipped cheek
    # Shiver marks either side of him.
    for x in ((hx - 4, hx + 10) if i % 2 else (hx - 5, hx + 11)):
        line(body, x, hy + 10, x, hy + 13, "grey_lt")
    # His breath, puffing out and drifting up.
    for k, (dx, dy) in enumerate([(2, 0), (4, -1), (6, -3)]):
        if i % 3 >= k:
            put(body, hx + 7 + dx, hy + 5 + dy, "white")
            put(body, hx + 8 + dx, hy + 5 + dy, "grey_lt")
    # Snow falling past him.
    for k, (x, y) in enumerate([(6, 4), (36, 2), (30, 14), (4, 22), (40, 26), (12, 10)]):
        put(body, x + (i + k) % 2, (y + i * 3) % 44, "white")
    return body


def react_hot(i):
    fan = (0, 2, 0, 2, 0, 2)[i]
    p = pose(grip=(18, 33), front=(28, 17 + fan), crouch=1)
    body, _, _ = draw_sinoi(p)
    body = recolour(body, {"skin_lt": "tan"})                       # sunburnt
    hx, hy = _head_at(p)
    put(body, hx + 4, hy + 4, "red")                                # flushed cheek
    # Sweat drops running down from his head.
    for k, (x, y0) in enumerate([(hx - 1, hy + 1), (hx + 3, hy - 1), (hx + 7, hy + 2)]):
        y = y0 + ((i + k * 2) % 6) * 2
        put(body, x, y, "cyan")
        put(body, x, y + 1, "blue")
    # The heat shimmering above him: two wavy lines rising.
    for k, x0 in enumerate((hx, hx + 5)):
        for j in range(7):
            x = x0 + (1 if (j + i + k) % 4 in (1, 2) else 0)
            put(body, x, hy - 3 - j, "orange" if j < 4 else "gold")
    return body


def react_scared(i):
    tremble = (0, -1, 0, -1, 0, -1)[i]
    p = pose(grip=(25, 23), front=(28, 22), lean=-2 + tremble, mouth=True, steen=i < 2)
    body, _, _ = draw_sinoi(p)
    hx, hy = _head_at(p)
    put(body, hx + 5, hy + 2, "white")                              # eyes wide
    put(body, hx + 4, hy + 3, "white")
    put(body, hx + 4, hy + 1, "grey")                               # brow up
    if i >= 2:                                                      # the Steen drops
        y = min(hy + 6 + (i - 2) * 6, 44)
        line(body, hx + 7, y, hx + 9, y + 1, "wood")
    put(body, hx - 1, hy + 2 + (i % 3), "cyan")                     # a nervous drop
    if i % 2 == 0:                                                  # a "!" over his head
        rect(body, hx + 3, hy - 9, hx + 4, hy - 5, "yellow")
        rect(body, hx + 3, hy - 3, hx + 4, hy - 2, "yellow")
    return body


def build_reactions():
    tags = [
        ("cold", [react_cold(i) for i in range(6)], [110] * 6),
        ("hot", [react_hot(i) for i in range(6)], [160] * 6),
        ("scared", [react_scared(i) for i in range(6)], [90] * 6),
        ("scribble", [react_scribble(i) for i in range(4)], [140] * 4),
    ]
    extra = {"anchor": {"x": FEET[0], "y": FEET[1], "about": "Sinoi's feet: the same point as sinoi.png"}}
    write_sheet(os.path.join(OUT, "characters", "sinoi_react.png"), tags, None, extra)
    return tags


# --- A Cruro at Cruro, bartering (issue #206) ----------------------------------------
# After the series' Illustrations/Races/Cruros.png: an alligator-like humanoid,
# dark olive scales with a cream belly and throat, a spiky green crest, yellow
# eyes, a long tail. Cruros can't speak, only grunt; the smart ones write, so he
# keeps his offers in a journal on a driftwood counter. A 64 x 64 frame, his
# head turned to the left as in the reference. Tags: write (his idle: tail
# swaying, scribbling, a blink), grunt (jaw open; the game draws the word),
# nod (a trade done).

def draw_cruro(nod=0, jaw=0, pen=0, blink=False, tail=0):
    img = new(64, 64)
    hy = nod                                       # the head bobs down on a nod
    # The tail, curling out behind him on the right.
    for k in range(16):
        x = 40 + k
        y = 44 - round(k * 0.5) + (tail if k > 10 else 0)
        rect(img, x, y, x, y + max(1, 5 - k // 3), "cruro")
        put(img, x, y + max(1, 5 - k // 3), "cruro_dk")
    # Body: dark sides, the cream belly down the middle, a scaly hatch.
    rect(img, 24, 30, 40, 52, "cruro")
    rect(img, 27, 29, 37, 52, "cruro_lt")
    for y in range(32, 50, 3):
        put(img, 25, y, "cruro_dk")
        put(img, 39, y + 1, "cruro_dk")
    line(img, 28, 36, 36, 36, "grey_lt")           # a hint of muscle
    line(img, 28, 41, 36, 41, "grey_lt")
    # Neck and throat.
    rect(img, 28, 22 + hy, 37, 30, "cruro")
    rect(img, 30, 23 + hy, 35, 30, "cruro_lt")
    # Head, turned left: the skull, then the long snout.
    rect(img, 27, 11 + hy, 39, 23 + hy, "cruro")
    rect(img, 14, 17 + hy, 28, 21 + hy, "cruro")    # upper snout
    put(img, 15, 17 + hy, "cruro_dk")               # nostril
    line(img, 27, 12 + hy, 36, 12 + hy, "cruro_dk") # brow ridge
    # The lower jaw: shut, or dropped open for a grunt.
    jy = 22 + hy + jaw
    rect(img, 15, jy, 28, jy + 1, "cruro_lt")
    if jaw:
        rect(img, 16, 22 + hy, 27, jy - 1, "plum_dk")
    for x in range(17, 28, 3):                       # teeth
        put(img, x, 21 + hy, "white")
    # The eye: yellow with a slit, or shut.
    if blink:
        line(img, 29, 15 + hy, 32, 15 + hy, "cruro_dk")
    else:
        rect(img, 29, 14 + hy, 32, 16 + hy, "cruro_eye")
        line(img, 31, 14 + hy, 31, 16 + hy, "ink")
    # The crest: green spikes swept back.
    for k, (x, h) in enumerate([(30, 6), (33, 9), (36, 8), (39, 7), (42, 5)]):
        top = 10 + hy - h
        for j in range(h):
            w = max(1, (j * 3) // h + 1)
            rect(img, x + j // 2 - w // 2, top + j, x + j // 2 + w // 2, top + j, "crest" if k % 2 else "crest_dk")
    rect(img, 29, 9 + hy, 41, 11 + hy, "crest")
    # Arms down to the counter; the right one writes.
    for d in (0, 1, 2):
        line(img, 22 + d, 30, 17 + d, 47, "cruro_dk" if d == 0 else "cruro")
        line(img, 42 - d, 30, 45 - d + pen, 46, "cruro_dk" if d == 0 else "cruro")
    rect(img, 16, 47, 20, 49, "cruro_lt")             # left hand, on the journal
    rect(img, 42 + pen, 47, 46 + pen, 49, "cruro_lt")   # right hand
    line(img, 45 + pen, 44, 43 + pen, 49, "wood_dk")    # the pen, a reed
    # The counter: a driftwood log, and his open journal on it.
    rect(img, 4, 50, 59, 63, "wood")
    for y in (53, 57, 61):
        line(img, 5, y, 58, y, "wood_dk")
    rect(img, 18, 46, 44, 51, "sand")
    line(img, 31, 46, 31, 51, "tan")
    for k in range(3):                                 # his scrawl so far
        line(img, 20, 47 + k * 2, 20 + 3 + ((k + pen) % 3) * 2, 47 + k * 2, "grey_dk")
        line(img, 33, 47 + k * 2, 35 + (k * 2 + pen) % 6, 47 + k * 2, "grey_dk")
    outline(img, "ink")
    return img


def build_cruro():
    write = [draw_cruro(pen=p, tail=t, blink=b) for p, t, b in [(0, 0, False), (1, 0, False), (2, 1, False), (1, 1, False), (0, 0, True), (2, 0, False)]]
    grunt = [draw_cruro(jaw=j) for j in (1, 3, 2, 0)]
    nod = [draw_cruro(nod=n) for n in (0, 2, 3, 1)]
    write_sheet(os.path.join(OUT, "characters", "cruro.png"),
                [("write", write, [220, 220, 220, 220, 140, 220]), ("grunt", grunt, [90, 180, 120, 160]), ("nod", nod, [140, 140, 160, 160])])
    return [("write", write), ("grunt", grunt), ("nod", nod)]


# --- The main menu: Sinoi asleep in his boat at sunset (issue #208) -------------------
# A 240 x 440 scene the main menu lays bottom-centred behind its buttons (the
# top of the screen shows sky, the buttons sit over the sea). Four frames of
# one tag, "sleep": the water shimmers, the boat bobs and he breathes and
# snores. The game draws the Zzz. The horizon is at y 252 and the boat's
# waterline at y 306, so on a 180 x 320 screen he sits in the gap between the
# title and the buttons.

MENU_W, MENU_H, MENU_HORIZON = 240, 440, 252


# The home screen's skies (issue #632): the sunset is the default; dawn,
# rain and snow are sold at the tailors. Each is the same scene and the same
# frames, so the game swaps the sheet and nothing else.
MENU_SKIES = {
    "sunset": {"bands": ["navy_dk", "purple", "pink", "pink_lt", "orange", "gold"], "sun": True, "sea": ["purple", "navy", "blue_dk", "navy_dk"]},
    "dawn": {"bands": ["navy", "grey_dk", "pink", "pink_lt", "sand", "yellow"], "sun": True, "sea": ["pink", "grey_dk", "blue_dk", "navy_dk"]},
    "rain": {"bands": ["navy_dk", "navy", "grey_dk", "grey_dk", "grey", "grey"], "sun": False, "sea": ["grey_dk", "navy", "navy", "navy_dk"]},
    "snow": {"bands": ["grey_dk", "grey", "grey", "grey_lt", "grey_lt", "white"], "sun": False, "sea": ["grey_dk", "navy", "blue_dk", "navy_dk"]},
}


def menu_sky(sky="sunset"):
    look = MENU_SKIES[sky]
    img = new(MENU_W, MENU_H)
    bands(img, 0, MENU_HORIZON, look["bands"])
    # The sun, half set, with a paler core.
    sx, sy = 168, MENU_HORIZON
    if look["sun"]:
        disc(img, sx, sy, 20, "orange")
        disc(img, sx, sy, 16, "gold")
        disc(img, sx, sy, 11, "yellow")
    # Long thin clouds catching the light.
    for x0, y, w, c in [(10, 120, 70, "pink"), (30, 126, 50, "pink_lt"), (120, 150, 90, "purple"),
                        (140, 156, 60, "pink"), (20, 196, 80, "orange_dk"), (150, 214, 70, "orange"), (40, 230, 50, "orange")]:
        rect(img, x0, y, x0 + w, y, c)
        rect(img, x0 + 6, y + 1, x0 + w - 8, y + 1, c)
    # A far island on the left, in shadow.
    for x in range(0, 96):
        h = round(10 * math.sin(x / 96 * math.pi) + 4 * math.sin(x / 9.0))
        rect(img, x, MENU_HORIZON - max(h, 1), x, MENU_HORIZON, "plum_dk")
    # The sea: warm near the horizon, deep blue below.
    bands(img, MENU_HORIZON + 1, MENU_H - 1, look["sea"])
    return img


def menu_frame(i, boat=True, sky="sunset"):
    img = menu_sky(sky)
    sx = 168
    # The sun's path on the water: broken gold lines that shimmer.
    for k, y in enumerate(range(MENU_HORIZON + 2, MENU_H, 3) if MENU_SKIES[sky]["sun"] else []):
        spread = 4 + k * 0.9
        for j in range(3):
            x0 = sx - spread + ((k * 7 + j * 11 + i * 5) % max(int(spread * 2), 1))
            w = 2 + (k + j + i) % 4
            c = "yellow" if k < 8 else ("gold" if k < 22 else "orange")
            if (k + j + i) % 3 != 0:
                rect(img, x0, y, x0 + w, y, c)
    # Small waves.
    for k in range(40):
        x = (k * 37 + i * 3) % MENU_W
        y = MENU_HORIZON + 8 + (k * 53) % (MENU_H - MENU_HORIZON - 12)
        rect(img, x, y, x + 3, y, "blue" if k % 3 else "pink")
    if sky == "rain":   # streaks falling, a step a frame
        rnd = random.Random(7)
        for k in range(90):
            x = rnd.randrange(MENU_W)
            y = (rnd.randrange(MENU_H) + i * 9) % MENU_H
            line(img, x, y, x - 1, y + 4, "grey_lt")
    elif sky == "snow":   # flakes drifting down
        rnd = random.Random(11)
        for k in range(110):
            x = (rnd.randrange(MENU_W) + (i % 2)) % MENU_W
            y = (rnd.randrange(MENU_H) + i * 3) % MENU_H
            put(img, x, y, "white")
    if not boat:
        return img
    # The old one-picture menu (Dev Mode and the website hero now layer it):
    # the sky and sea, then his rod, Sinoi, and the boat over him.
    for layer in (menu_rod_frame(i, "light", "pearl"), menu_sinoi_frame(i), menu_hull_frame(i)):
        img.alpha_composite(layer)
    return img


# --- The home screen's layers (issue #702) -----------------------------------------------
# Deovandski (2026-12-12): "the boat that appears on the main menu should link up with the
# boat color the user has picked. Let's have the fishing rod also map into the current best
# rod the player has bought." So the boat, Sinoi and his rod are their own sheets, laid over
# the sky like the sky's own canvas (240 x 440, the same frames): the game paints the hull
# with the boat paint (BoatPaint) and picks the rod's tag by the rod he carries.

def _menu_bob(i):
    return (0, 1, 1, 0)[i]


def menu_rod_frame(i, weight, ball):
    """His rod propped at the stern: thicker for a heavier rod, wrapped and capped in its ball's colours (like the
    backpack's rod icons, GEAR_BALLS)."""
    img = new(MENU_W, MENU_H)
    bob = _menu_bob(i)
    by = 306 + bob
    bx = 70
    light, dark = GEAR_BALLS[ball]
    # The blank: tan and wood, a pixel thicker for medium, two for heavy.
    extra = {"light": 0, "medium": 1, "heavy": 2}[weight]
    for k in range(2 + extra):
        line(img, bx + 70 + (k + 1) // 2 * (1 if k % 2 else 0), by - 6 + k // 2, bx + 92, by - 34, "wood" if k % 2 else "tan")
    # Wraps along it in the ball's colours, and the ball on the butt.
    for lo, hi, c in ((0.28, 0.36, light), (0.36, 0.4, dark), (0.55, 0.63, light), (0.63, 0.67, dark), (0.84, 1.0, light)):
        for step in range(13):
            t = lo + (hi - lo) * step / 12
            put(img, round(bx + 70 + 22 * t), round(by - 6 - 28 * t), c)
            if extra:
                put(img, round(bx + 71 + 22 * t), round(by - 6 - 28 * t), c)
    disc(img, bx + 69, by - 5, 1.4 + 0.4 * extra, light)
    put(img, bx + 69, by - 4, dark)
    if weight == "heavy" and ball == "sapphire":   # the legend rod: a gold tip
        put(img, bx + 92, by - 34, "gold")
        put(img, bx + 91, by - 33, "gold")
    # The line into the water, and the float.
    line(img, bx + 92, by - 34, bx + 98, by + 14, "grey_lt")
    put(img, bx + 98, by + 14 - bob, "red")
    put(img, bx + 98, by + 15 - bob, "white")
    return img


def menu_sinoi_frame(i):
    """Sinoi lying back in the boat, head on the bow, feet up on the stern, his Steen bobbing."""
    img = new(MENU_W, MENU_H)
    by = 306 + _menu_bob(i)
    bx = 70
    breath = (0, 1, 1, 0)[i]
    for x in range(bx + 18, bx + 56):                     # overalls
        for y in range(by - 10 - (breath if 26 < x - bx < 44 else 0), by - 4):
            put(img, x, y, "blue" if (x + y) % 3 == 0 else "blue_dk")
    rect(img, bx + 56, by - 9, bx + 64, by - 6, "blue_dk")   # legs up over the stern
    rect(img, bx + 64, by - 12, bx + 67, by - 6, "ink")      # shoes
    rect(img, bx + 68, by - 13, bx + 71, by - 7, "ink")
    rect(img, bx + 24, by - 12 - breath, bx + 34, by - 10 - breath, "skin_lt")  # arm on his chest
    hx, hy = bx + 10, by - 12
    ellipse(img, hx + 3, hy + 3, 5, 4, "skin_lt")
    rect(img, hx - 2, hy + 1, hx + 1, hy + 6, "grey_lt")     # hair
    rect(img, hx + 3, hy - 2, hx + 4, hy - 1, "skin_lt")     # nose up
    line(img, hx + 1, hy + 1, hx + 3, hy + 1, "ink")         # eyes shut
    snore = i in (1, 2)
    if snore:
        rect(img, hx + 6, hy + 1, hx + 7, hy + 2, "ink")
    else:
        put(img, hx + 6, hy + 2, "ink")
    line(img, hx + 7, hy + 1, hx + 9, hy - 3 + (1 if snore else 0), "wood")   # the Steen, bobbing
    return img


def menu_hull_frame(i):
    """The rowboat's hull over him and its broken reflection: the part the boat paint repaints (its wood browns)."""
    img = new(MENU_W, MENU_H)
    by = 306 + _menu_bob(i)
    bx = 70
    poly(img, [(bx, by - 6), (bx + 80, by - 7), (bx + 72, by + 6), (bx + 8, by + 6)], "wood")
    rect(img, bx + 1, by - 6, bx + 79, by - 5, "wood_dk")
    for x in range(bx + 12, bx + 72, 10):
        line(img, x, by - 3, x, by + 4, "wood_dk")
    rect(img, bx + 8, by + 6, bx + 72, by + 6, "ink")
    for y in range(by + 8, by + 14):
        for x in range(bx + 10, bx + 70, 3 + (y + i) % 3):
            put(img, x, y, "wood_dk")
    return img


# The True Sanbi King peeking in the distance (Deovandski, 2026-12-12: "add a sprite of the True
# Sanbi King peeking as a shadow in the distance once in a while (1/39 change every 9 seconds)").
# A legend of legends (World Lore, Fauna): far off, it's still longer than the boat. Its back rises
# out of the sea right of the sun's path, an eye catches the light, its grin shows, and it sinks.
KING_X, KING_Y = 196, 262          # the middle of its back at the waterline, in the art's pixels


def menu_king_frame(k):
    img = new(MENU_W, MENU_H)
    # How far it's up: rising, holding, sinking.
    up = [0, 1, 2, 4, 5, 6, 6, 6, 6, 5, 3, 1, 0][k]
    cx, cy = KING_X, KING_Y
    shadow, deep = "navy_dk", "ink"
    if up == 0:   # just rings on the water
        rect(img, cx - 10 + k % 2, cy + 1, cx + 10 - k % 2, cy + 1, "navy")
        return img
    half = 18
    for x in range(cx - half, cx + half + 1):
        h = round(up * math.sqrt(max(0.0, 1.0 - ((x - cx) / half) ** 2)))
        for y in range(cy - h, cy + 1):
            put(img, x, y, deep if y > cy - h + 1 else shadow)
    if up >= 4:   # a dorsal ridge
        line(img, cx - 4, cy - up, cx + 2, cy - up - 3, shadow)
        line(img, cx + 2, cy - up - 3, cx + 5, cy - up, shadow)
    if up >= 5:   # the eye, catching the sun, and the grin under it
        ex, ey = cx - 12, cy - up + 3
        put(img, ex, ey, "gold" if k % 3 != 2 else "yellow")
        put(img, ex + 1, ey, "orange")
        line(img, ex - 2, ey + 2, ex + 5, ey + 3, "grey_dk")
    # Its wake on either side.
    rect(img, cx - half - 4, cy + 1, cx - half - 1, cy + 1, "blue_dk")
    rect(img, cx + half + 1, cy + 1, cx + half + 4, cy + 1, "blue_dk")
    return img



# More things that pop up in the water now and then (Deovandski, 2026-12-12, on #703: "All of that.
# Have something appear at 1/39 chance in the background every 9 seconds, and then one of those will
# happen with equal probability. Keep a list in case we add more random events"). Each is its own
# sheet on the sky's canvas, tag "play"; game/data/menu_events.json lists them.

def menu_winga_frame(k, n):
    """A Winga crossing the sky with a letter (the couriers, World Lore › Fauna › Winga)."""
    img = new(MENU_W, MENU_H)
    x = -12 + (MENU_W + 24) * k / (n - 1)
    y = 226 + round(4 * math.sin(k / 2.0))
    up = k % 2 == 0
    ellipse(img, x, y, 3, 1.6, "green")              # body (a macaw's green and red)
    put(img, x + 3, y - 1, "red")                     # head
    put(img, x + 4, y - 1, "gold")                    # beak
    if up:
        line(img, x - 1, y - 1, x - 4, y - 5, "green_dk")
        line(img, x + 1, y - 1, x - 1, y - 5, "green_dk")
    else:
        line(img, x - 1, y + 1, x - 4, y + 4, "green_dk")
        line(img, x + 1, y + 1, x - 1, y + 4, "green_dk")
    line(img, x - 3, y, x - 6, y + 1, "red")          # tail
    rect(img, x, y + 2, x + 2, y + 3, "white")       # the letter
    return img


def menu_sanbi_leap_frame(k, n):
    """A Sanbi leaping off the stern and splashing back."""
    img = new(MENU_W, MENU_H)
    x0, y0 = 182, 318
    t = k / (n - 1)
    if 0.1 < t < 0.9:
        u = (t - 0.1) / 0.8
        x = x0 + 16 * u
        y = y0 - 18 * math.sin(u * math.pi)
        ellipse(img, x, y, 3, 1.5, "blue")
        put(img, x + 3, y - 1, "cyan")
        put(img, x - 3, y, "blue_dk")
        put(img, x - 4, y + (1 if u < 0.5 else -1), "blue_dk")
    for cx, at in ((x0, 0.1), (x0 + 16, 0.9)):
        if abs(t - at) < 0.15:
            r = 2 + 6 * abs(t - at) / 0.15
            rect(img, cx - r, y0 + 1, cx + r, y0 + 1, "white")
            put(img, cx, y0 - 2, "white")
    return img


def menu_dugoshi_frame(k, n):
    """A Dugoshi surfacing to breathe far off, by the island (World Lore › Fauna › Dugoshi)."""
    img = new(MENU_W, MENU_H)
    cx, cy = 36, 266
    up = [0, 1, 2, 3, 3, 3, 3, 3, 2, 1, 0, 0][k]
    if up:
        ellipse(img, cx, cy - up / 2, 6, up / 2 + 0.5, "grey_dk")
        put(img, cx + 5, cy - up, "grey")
    if 3 <= k <= 6:   # its breath
        for j in range(k - 2):
            put(img, cx + 3, cy - up - 2 - j, "grey_lt")
    rect(img, cx - 8, cy + 1, cx + 8, cy + 1, "navy")
    return img


def menu_fihi_spark_frame(k, n):
    """A Fihi's shock flickering under the water (World Lore › Fauna › Fihi)."""
    img = new(MENU_W, MENU_H)
    cx, cy = 60, 372
    if k % 2 == 0 and k < n - 2:
        pts = [(cx - 6, cy), (cx - 2, cy - 3), (cx + 1, cy + 1), (cx + 5, cy - 2), (cx + 8, cy + 1)]
        for a, b in zip(pts, pts[1:]):
            line(img, a[0], a[1] + (k % 4) // 2, b[0], b[1] + (k % 4) // 2, "yellow" if k % 4 == 0 else "cyan")
    ellipse(img, cx + 1, cy + 4, 7, 1.5, "navy")   # its dark shape under the flash
    return img


def menu_kumurso_glow_frame(k, n):
    """A Kumurso's faint green glow far out ("It glows faintly green at night, which is never a good sign")."""
    img = new(MENU_W, MENU_H)
    cx, cy = 222, 290
    a = math.sin(k / (n - 1) * math.pi)
    if a > 0.15:
        g = (99, 199, 77, int(255 * a * 0.6))
        ellipse(img, cx, cy, 4, 1.5, g)
        if a > 0.6:
            put(img, cx, cy, (190, 255, 160, int(255 * a)))
    return img


def menu_bottle_frame(k, n):
    """A bottle bobbing past on the swell (the junk he hooks)."""
    img = new(MENU_W, MENU_H)
    x = MENU_W + 6 - (MENU_W + 12) * k / (n - 1)
    y = 338 + (k % 4 in (1, 2))
    rect(img, x, y - 2, x + 5, y, "green_dk")
    rect(img, x + 6, y - 2, x + 7, y - 1, "wood")   # cork
    put(img, x + 1, y - 2, "green")
    rect(img, x - 1, y + 1, x + 7, y + 1, "navy")
    return img


def menu_burial_boat_frame(k, n):
    """A small boat drifting out with an old Sanbi aboard (Sanbi's burial custom, World Lore › Kingdoms › Sanbi)."""
    img = new(MENU_W, MENU_H)
    x = 6 + 50 * k / (n - 1)
    y = 262
    rect(img, x, y, x + 7, y, "wood_dk")
    rect(img, x + 1, y + 1, x + 6, y + 1, "wood_dk")
    rect(img, x + 2, y - 1, x + 5, y - 1, "grey_lt")   # the old one, lying back
    put(img, x + 5, y - 2, "skin_lt")
    return img


MENU_EVENTS = {
    "winga": (menu_winga_frame, 24, 110),
    "sanbi_leap": (menu_sanbi_leap_frame, 12, 110),
    "dugoshi": (menu_dugoshi_frame, 12, 200),
    "fihi_spark": (menu_fihi_spark_frame, 10, 90),
    "kumurso_glow": (menu_kumurso_glow_frame, 14, 180),
    "bottle": (menu_bottle_frame, 40, 160),
    "burial_boat": (menu_burial_boat_frame, 30, 200),
}


def build_menu_events():
    for name, (fn, n, ms) in MENU_EVENTS.items():
        frames = [fn(k, n) for k in range(n)]
        write_sheet(os.path.join(OUT, "menu", "menu_%s.png" % name), [("play", frames, [ms] * n)], None,
                    {"anchor": {"about": "A thing that pops up in the home screen's water now and then (game/data/menu_events.json), on the sky's canvas, played once."}})


def build_menu_scene():
    out = None
    for sky in MENU_SKIES:
        # The sky and the sea only (the boat, Sinoi and his rod are their own layers below).
        frames = [menu_frame(i, boat=False, sky=sky) for i in range(4)]
        write_sheet(os.path.join(OUT, "menu", "menu_%s.png" % sky), [("sleep", frames, [500, 500, 500, 500])],
                    None, {"anchor": {"about": "Laid bottom-centred behind the main menu: the sky and the sea. The boat (menu_boat), Sinoi (menu_sinoi) and his rod (menu_rod) are laid over it on the same canvas."}})
        out = [menu_frame(i, sky=sky) for i in range(4)] if sky == "sunset" else out
    ms = [500, 500, 500, 500]
    write_sheet(os.path.join(OUT, "menu", "menu_boat.png"), [("sleep", [menu_hull_frame(i) for i in range(4)], ms)],
                None, {"anchor": {"about": "The rowboat's hull and its reflection, on the sky's canvas. The game repaints its wood browns with the tailor's boat paint (BoatPaint)."}})
    write_sheet(os.path.join(OUT, "menu", "menu_sinoi.png"), [("sleep", [menu_sinoi_frame(i) for i in range(4)], ms)],
                {"zzz": {i: (80 + 13, 306 + _menu_bob(i) - 22) for i in range(4)}},
                {"anchor": {"about": "Sinoi asleep in the boat, on the sky's canvas, drawn under the hull; 'zzz' is where the game draws his snore."}})
    rods = []
    for weight in ("light", "medium", "heavy"):
        for ball in ("pearl", "amethyst", "aquamarine", "sapphire"):
            rods.append(("%s_%s" % (weight, ball), [menu_rod_frame(i, weight, ball) for i in range(4)], ms))
    write_sheet(os.path.join(OUT, "menu", "menu_rod.png"), rods, None,
                {"anchor": {"about": "His rod propped at the stern, on the sky's canvas, one tag per rod (<weight>_<ball>, gear.json): the game shows the one he carries."}})
    build_menu_events()
    king = [menu_king_frame(k) for k in range(13)]
    write_sheet(os.path.join(OUT, "menu", "menu_king.png"), [("peek", king, [180] * len(king))], None,
                {"anchor": {"about": "The True Sanbi King's shadow peeking far out at sea, on the sky's canvas: the game plays it once in a while (1 in 39 every second)."}})
    return out

# --- Dev Mode's pier (#622) -------------------------------------------------------------------
# The same sunset with no boat and no Sinoi, and a wooden pier from the left
# edge out to x 150: its deck's top at y 290, posts down into the sea with
# rings round them. Dev Mode hangs Deo's hammock (PixelHammock, drawn by the
# game) between two poles standing on the deck (Deovandski: "remove sinoi from
# the render. Also the boat too. Have me on a hammock by the pier").

DEV_PIER_DECK, DEV_PIER_END = 290, 150


def dev_pier_frame(i):
    img = menu_frame(i, boat=False)
    top, end = DEV_PIER_DECK, DEV_PIER_END
    # Posts, then the deck over them, plank by plank.
    for x in range(6, end, 18):
        rect(img, x, top + 4, x + 2, top + 30, "wood_dk")
        ring_y = top + 30 + (i + x // 18) % 2
        rect(img, x - 2, ring_y, x + 4, ring_y, "blue")
    for x in range(0, end):
        for y in range(top, top + 5):
            put(img, x, y, "wood" if (x // 6) % 2 == 0 or y > top + 3 else "tan")
        put(img, x, top + 5, "wood_dk")
        if x % 6 == 0:
            line(img, x, top, x, top + 4, "wood_dk")
    rect(img, end - 1, top, end, top + 5, "wood_dk")
    rect(img, 0, top - 1, end, top - 1, "ink")
    # Its shadow on the water.
    for y in range(top + 7, top + 12):
        for x in range(2, end - 4, 3 + (y + i) % 3):
            put(img, x, y, "navy_dk")
    return img


def build_dev_pier():
    frames = [dev_pier_frame(i) for i in range(4)]
    write_sheet(os.path.join(OUT, "menu", "dev_pier.png"), [("idle", frames, [500, 500, 500, 500])], {},
                {"anchor": {"about": "Dev Mode's top: the menu's sunset with a pier, no boat (#622). Deck top y 290, pier end x 150."}})
    return frames

# --- The Forway guard at the embassy desk ---------------------------------------------------
# Issue #118: a Forway guard (the series' Forway Guards.png in
# Deovandski/HusbandOutWorld, Legacy/Behind The Scenes/Illustrations/Guards/)
# sits behind a black desk, writing with a blue feather; now and then he looks
# up at the player. White hooded armour with a grille on the hood, black hair,
# a black suit and gloves under the plates, gold trim, the Forway colour wheel
# on his shoulder and a bow on his back. A 64 x 48 frame, facing the player.

def draw_forway_guard(look, pen):
    img = new(64, 48)
    cx = 32
    # The bow over his shoulder, behind him.
    for t in range(0, 15):
        x = cx + 10 - t // 2
        put(img, x, 8 + t, "wood")
    line(img, cx + 7, 7, cx + 12, 4, "wood_dk")       # arrows
    line(img, cx + 9, 7, cx + 13, 5, "wood_dk")
    put(img, cx + 12, 4, "grey_lt")
    put(img, cx + 13, 5, "grey_lt")
    # Shoulders and chest: white plates over black, gold trim.
    rect(img, cx - 10, 20, cx + 9, 31, "white")
    rect(img, cx - 10, 20, cx - 8, 31, "grey_lt")      # shade on the left plate
    rect(img, cx - 3, 22, cx + 2, 31, "grey_lt")       # breastplate shade
    line(img, cx - 10, 20, cx + 9, 20, "gold")
    put(img, cx - 1, 21, "gold")
    put(img, cx, 21, "gold")
    rect(img, cx + 6, 21, cx + 9, 24, "ink")           # the black sleeve with the emblem
    put(img, cx + 7, 22, "red")
    put(img, cx + 8, 22, "blue")
    put(img, cx + 7, 23, "green")
    put(img, cx + 8, 23, "yellow")
    # Head in the white hood.
    hy = 8 + (1 if not look else 0)
    rect(img, cx - 5, hy, cx + 4, hy + 11, "white")    # the hood
    rect(img, cx - 5, hy + 2, cx - 4, hy + 11, "grey_lt")
    rect(img, cx - 2, hy - 1, cx + 1, hy, "grey")      # the grille on top
    put(img, cx - 1, hy - 1, "grey_dk")
    put(img, cx + 1, hy - 1, "grey_dk")
    rect(img, cx - 3, hy + 2, cx + 2, hy + 9, "skin_lt")   # face
    rect(img, cx - 3, hy + 2, cx + 2, hy + 3, "ink")       # black hair
    put(img, cx - 3, hy + 4, "ink")
    if look:
        put(img, cx - 2, hy + 5, "blue_dk")            # eyes on the player
        put(img, cx + 1, hy + 5, "blue_dk")
        put(img, cx - 2, hy + 4, "ink")
        put(img, cx + 1, hy + 4, "ink")
        rect(img, cx - 1, hy + 8, cx, hy + 8, "wood_dk")   # a flat mouth
    else:
        rect(img, cx - 2, hy + 5, cx - 1, hy + 5, "ink")   # eyes down on the paper
        rect(img, cx + 1, hy + 5, cx + 2, hy + 5, "ink")
        rect(img, cx - 3, hy + 9, cx + 2, hy + 9, "skin")
    rect(img, cx - 1, hy + 12, cx, hy + 12, "skin")     # neck
    # The desk: black, with a lighter edge, a paper and an ink pot.
    rect(img, 4, 31, 59, 46, "ink")
    rect(img, 4, 31, 59, 32, "navy_dk")
    line(img, 4, 33, 59, 33, "grey_dk")
    rect(img, 6, 36, 57, 37, "navy_dk")
    rect(img, cx - 8, 29, cx + 5, 32, "white")          # the paper, lying flat
    for x in range(cx - 7, cx + 4, 2):
        put(img, x, 30 + (x % 2), "grey")              # his writing
    rect(img, cx + 12, 27, cx + 14, 31, "navy")         # the ink pot
    put(img, cx + 13, 27, "blue_dk")
    # Arms: black sleeves, white bracers, black gloves on the desk.
    rect(img, cx - 13, 23, cx - 10, 30, "white")        # left arm, hand on the paper
    rect(img, cx - 13, 28, cx - 10, 29, "gold")
    rect(img, cx - 9, 29, cx - 7, 31, "ink")
    px, py = cx + 1 + pen[0], 28 + pen[1]              # the writing hand
    rect(img, cx + 9, 23, cx + 12, 28, "white")
    rect(img, cx + 9, 27, cx + 12, 28, "gold")
    line(img, cx + 10, 29, px + 1, py, "ink")
    rect(img, px, py - 1, px + 2, py + 1, "ink")
    # The blue feather pen, its nib on the paper.
    line(img, px + 1, py, px + 4, py - 7, "blue")
    line(img, px + 2, py - 1, px + 5, py - 7, "cyan")
    put(img, px + 3, py - 6, "blue_dk")
    put(img, px, py + 1, "grey_dk")
    outline(img, "ink")
    return img


def build_forway_guard():
    writing = [(-3, 0), (-1, 1), (1, 0), (3, 1), (-2, 0), (0, 1), (2, 0), (4, 1)]
    frames = [draw_forway_guard(False, p) for p in writing] + [draw_forway_guard(True, (4, -2)), draw_forway_guard(True, (4, -2))]
    ms = [160] * len(writing) + [900, 700]
    write_sheet(os.path.join(OUT, "characters", "forway_guard.png"), [("idle", frames, ms)])


# --- Bobber and splash ----------------------------------------------------------------------

# The bobber skins sold at the tailors (issue #632): the cork (red over
# white) is the default; glass (cyan over blue), a carved Soreno (#644: the
# World Lore's little mouse-like Soreno, orange-brown over a white belly, with
# round pink ears and a dark snout) and a lantern float (gold cap, dark body,
# a lit window). Same
# 8 x 8 frames and tags as the cork, so any of them drops in.
BOBBERS = {
    "bobber": ("red", "white", None),
    "bobber_glass": ("cyan", "blue", None),
    "bobber_soreno": ("orange_dk", "white", "soreno"),
    "bobber_lantern": ("gold", "navy_dk", "lantern"),
}


def build_bobber():
    for name, (top, low, extra) in BOBBERS.items():
        def bob(dy, sink=0, top=top, low=low, extra=extra):
            img = new(8, 8)
            cy = 3 + dy
            disc(img, 3.5, cy + 0.5, 2.6, low)
            for y in range(0, cy + 1):
                for x in range(8):
                    if img.getpixel((x, y))[3]:
                        put(img, x, y, top)
            if extra == "soreno":
                put(img, 2, cy - 3, "pink_lt")               # its round ears
                put(img, 5, cy - 3, "pink_lt")
                put(img, 6, cy, "ink")                       # the snout
                put(img, 4, cy - 1, "ink")                   # its eye
            elif extra == "lantern":
                put(img, 3, cy + 1, "yellow")                # the lit window
                put(img, 4, cy + 1, "yellow")
                put(img, 3, cy - 3, "ink")
            else:
                put(img, 3, cy - 3, "ink")
            if sink:
                rect(img, 0, 6, 7, 7, CLEAR)
            return outline(img, "ink")
        write_sheet(os.path.join(OUT, "fx", name + ".png"), [
            ("bob", [bob(0), bob(0), bob(1), bob(1)], [166] * 4),
            ("dip", [bob(1), bob(3, 1), bob(2, 1)], [83] * 3),
        ])
    frames = []
    for f in range(6):
        img = new(16, 16)
        r = 1 + f * 1.3
        for k in range(8):
            a = k * math.pi / 4 + 0.3
            x, y = 8 + math.cos(a) * r, 11 - abs(math.sin(a)) * r * 1.2 + f * f * 0.25
            if f < 5:
                put(img, x, y, "white" if k % 2 else "grey_lt")
        if f >= 2:
            ellipse(img, 8, 13, 2 + f, 1, "cyan")
            ellipse(img, 8, 13, 1 + f, 0.4, CLEAR)
        frames.append(img)
    write_sheet(os.path.join(OUT, "fx", "splash.png"), [("splash", frames, [83] * 6)])


# --- Fish -------------------------------------------------------------------------------------

FISH = {
    "karkoi": {"back": "wood_dk", "side": "orange_dk", "belly": "tan", "fin": "rust", "height": 0.95, "whiskers": 1},
    "bagnazu": {"back": "grey_dk", "side": "grey", "belly": "grey_lt", "fin": "navy", "height": 0.75, "whiskers": 3, "flat_head": True},
    "magatum": {"back": "navy_dk", "side": "grey_dk", "belly": "grey_lt", "fin": "navy", "height": 1.0, "finlets": "gold", "crescent": True},
    "sanbi": {"back": "blue", "side": "cyan", "belly": "white", "fin": "blue_dk", "height": 1.3, "lips": "blue_dk", "whiskers": 2, "big_eye": True},  # round, big lips and eye, whiskers (series art)
}
# Fish with no Hash variant (issue #45): Sabala, a striped mackerel, and the
# Dock Sanbi, a small Sanbi in darker blues.
FISH_PLAIN = {
    "sabala": {"back": "teal_dk", "side": "grey", "belly": "white", "fin": "grey_dk", "height": 0.8, "finlets": "yellow", "crescent": True},
    "dock_sanbi": {"back": "blue_dk", "side": "blue", "belly": "cyan", "fin": "navy", "height": 1.15, "lips": "navy", "whiskers": 1, "big_eye": True},
    # Ptaina (canon, issue #271; World Lore, Fauna.md: a black drum from the
    # deeper ocean; hair on its head and chin; a jelly in its head with rays
    # of purplish light): a deep dark drum, chin barbels and a glowing jelly.
    "ptaina": {"back": "navy_dk", "side": "grey_dk", "belly": "grey", "fin": "navy_dk", "height": 1.25, "whiskers": 3, "gel": True},
}


def draw_fish(spec, n):
    """A fish facing right on an n x n canvas (12 marker, 16 icon, 32 pop-up)."""
    img = new(n, n)
    s = n / 32.0
    cx, cy = n * 0.52, n * 0.5
    rx, ry = n * 0.33, n * 0.2 * spec["height"]
    # Tail.
    tail_x = cx - rx + 1 * s
    if spec.get("crescent"):
        poly(img, [(tail_x, cy), (tail_x - 7 * s, cy - 6 * s), (tail_x - 4 * s, cy), (tail_x - 7 * s, cy + 6 * s)], spec["fin"])
    else:
        poly(img, [(tail_x + 1, cy), (tail_x - 6 * s, cy - 5 * s), (tail_x - 6 * s, cy + 5 * s)], spec["fin"])
    # Fins on the back and belly.
    poly(img, [(cx - 3 * s, cy - ry + 1), (cx + 2 * s, cy - ry - 4 * s), (cx + 5 * s, cy - ry + 1)], spec["fin"])
    if n >= 16:
        poly(img, [(cx - 2 * s, cy + ry - 1), (cx + 1 * s, cy + ry + 3 * s), (cx + 3 * s, cy + ry - 1)], spec["fin"])
    # Body: back, side, belly.
    ellipse(img, cx, cy, rx, ry, spec["side"])
    for y in range(int(cy - ry - 1), int(cy + ry + 2)):
        for x in range(img.width):
            px = img.getpixel((x, y)) if 0 <= y < n else (0, 0, 0, 0)
            if px[3] and px[:3] == RGB[spec["side"]][:3]:
                if y < cy - ry * 0.35:
                    put(img, x, y, spec["back"])
                elif y > cy + ry * 0.4:
                    put(img, x, y, spec["belly"])
    if spec.get("flat_head"):
        rect(img, cx + rx * 0.5, cy - ry * 0.7, cx + rx, cy + ry * 0.5, spec["side"])
    if spec.get("finlets") and n >= 16:
        for k in range(3):
            put(img, cx - rx * 0.6 + k * 2 * s, cy - ry * 0.8, spec["finlets"])
            put(img, cx - rx * 0.6 + k * 2 * s, cy + ry * 0.8, spec["finlets"])
    if n >= 32:
        # Scales: a light dot pattern on the side.
        for y in range(int(cy - ry * 0.3), int(cy + ry * 0.4), 2):
            for x in range(int(cx - rx * 0.6) + (y % 4) // 2, int(cx + rx * 0.4), 3):
                if img.getpixel((x, y))[3]:
                    put(img, x, y, "white" if spec["side"] in ("cyan", "grey_lt") else "sand")
        # Gill line.
        for y in range(int(cy - ry * 0.5), int(cy + ry * 0.5)):
            put(img, cx + rx * 0.45, y, spec["back"])
    # Eye.
    ex, ey = cx + rx * 0.68, cy - ry * 0.25
    if spec.get("big_eye") and n >= 16:
        disc(img, ex, ey, 1.6 * s + 0.4, "white")
        put(img, ex + 0.5, ey, "ink")
    else:
        put(img, ex, ey, "ink")
        if n >= 32:
            put(img, ex - 1, ey, "white")
    # Lips (the Sanbi's big blue lips), whiskers.
    if spec.get("lips") and n >= 16:
        rect(img, cx + rx - 1, cy - 1 * s, cx + rx + 2 * s, cy + 1 * s + 0.5, spec["lips"])
    for k in range(spec.get("whiskers", 0) if n >= 16 else 0):
        line(img, cx + rx - 1, cy + 1 + k * s, cx + rx + 3 * s, cy + 3 * s + k * 2 * s, "grey_lt" if k % 2 == 0 else "grey")
    if spec.get("gel"):
        # The jelly in its head, glowing purple (Ptaina).
        gx, gy = cx + rx * 0.4, cy - ry * 0.55
        disc(img, gx, gy, max(1.0, 2.6 * s), "purple")
        if n >= 16:
            disc(img, gx - 0.5 * s, gy - 0.6 * s, max(0.5, 0.9 * s), "pink")
    outline(img, "ink")
    if spec.get("gel") and n >= 16:
        # Its rays of purplish light, fanning up out of its head.
        gx, gy = cx + rx * 0.4, cy - ry * 0.55
        for ang in (-130, -90, -50):
            a = math.radians(ang)
            for r in range(int(3.5 * s), int(7.5 * s) + 1):
                x, y = gx + math.cos(a) * r, gy + math.sin(a) * r
                if 0 <= x < n and 0 <= y < n and not img.getpixel((int(x), int(y)))[3]:
                    put(img, x, y, "pink" if (r % 2) else "purple")
    return img


def draw_fihi(n):
    """The Fihi (canon, World Lore: a platypus-eel that stores elemental
    energy and shocks things): a long wavy eel body, a flat duck bill, a
    ribbon fin along its back, and sparks."""
    img = new(n, n)
    s = n / 32.0
    mid = n * 0.52
    x0, x1 = 2 * s, 24 * s
    for xi in range(int(x0), int(x1) + 1):
        u = (xi - x0) / (x1 - x0)                      # 0 tail .. 1 head
        cy = mid + math.sin(u * math.pi * 1.6) * 2.2 * s
        half = 0.8 + 3.2 * s * min(1.0, 0.25 + u)
        for yi in range(int(cy - half), int(cy + half) + 1):
            c = "teal_dk" if yi < cy - half * 0.3 else ("green_dk" if yi < cy + half * 0.45 else "sand")
            put(img, xi, yi, c)
        if n >= 16 and xi % 2 == 0 and u < 0.85:
            put(img, xi, cy - half - 1, "green")       # the ribbon fin
    hy = mid + math.sin(1.6 * math.pi) * 2.2 * s
    ellipse(img, 24.5 * s, hy, 3.6 * s, 3.4 * s, "green_dk")
    ellipse(img, 24.5 * s, hy - 1.8 * s, 3.2 * s, 1.4 * s, "teal_dk")
    # The bill: flat and wide, like a platypus's.
    rect(img, 27 * s, hy - 1.2 * s, 31 * s, hy + 1.0 * s, "grey_dk")
    rect(img, 27 * s, hy - 1.2 * s, 31 * s, hy - 1.2 * s + max(0, s - 1), "grey")
    put(img, 25.5 * s, hy - 1.2 * s, "ink")             # eye
    if n >= 32:
        put(img, 25.5 * s - 1, hy - 1.2 * s, "yellow")
    outline(img, "ink")
    if n >= 16:
        # Sparks: it's holding a charge.
        for sx, sy, c in ((9, 8, "yellow"), (17, 24, "cyan"), (5, 22, "cyan"), (20, 7, "yellow")):
            put(img, sx * s, sy * s, c)
            if n >= 32:
                put(img, sx * s + 1, sy * s - 1, c)
                put(img, sx * s - 1, sy * s + 1, c)
    return img


# --- Buttons (issue #577) ------------------------------------------------------------------
# Driftwood, Deovandski's pick of three mocks: a plank with a light top edge,
# a few grain lines, a nail in each corner, a dark outline and a lip under it
# (pressed sinks a pixel). 16 x 16 at 1x, 5 px corners: the game stretches the
# middle (9-slice, UiTheme), so the illustrator's UI kit drops in by name.

BUTTON_WOOD = {"normal": (138, 86, 58), "hover": (160, 104, 70), "pressed": (110, 66, 44), "disabled": (92, 70, 60)}


def button_frame(state):
    base = BUTTON_WOOD[state]
    grain = tuple(max(0, v - 28) for v in base) + (255,)
    light = tuple(min(255, v + 34) for v in base) + (255,)
    img = new(16, 16)
    down = 1 if state == "pressed" else 0

    def plate(x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if not ((x in (x0, x1)) and (y in (y0, y1))):   # rounded corners
                    put(img, x, y, c)
    if state != "pressed":
        plate(0, 1, 15, 15, (40, 24, 20, 255))                  # the lip under it
    plate(0, down, 15, 14 + down, "ink")
    plate(1, 1 + down, 14, 13 + down, base + (255,))
    for x in range(2, 14):
        put(img, x, 1 + down, light)                             # the light top edge
    for y, xs in ((5, range(3, 7)), (9, range(9, 13)), (11, range(4, 8))):
        for x in xs:
            put(img, x, y + down, grain)                         # grain
    for x, y in ((2, 3), (13, 3), (2, 11), (13, 11)):
        put(img, x, y + down, (58, 46, 46, 255))                 # nails
    return img


# The two other button styles from #577's mocks, sold at Forway's style shop
# (issue #581): Sea glass, a raised blue key, and Rope & brass, a navy panel
# in a two-tone rope frame with brass knots. Same 16 x 16 and 5 px corners as
# the driftwood, so the theme's 9-slice fits all three.
SEA_GLASS = {
    "normal": ((35, 65, 90), (111, 163, 192)),
    "hover": ((44, 86, 119), (169, 211, 232)),
    "pressed": ((23, 48, 69), (60, 94, 120)),
    "disabled": ((40, 50, 62), (78, 92, 106)),
}
ROPE = {
    "normal": ((24, 46, 72), (214, 176, 112)),
    "hover": ((32, 62, 96), (240, 206, 140)),
    "pressed": ((16, 32, 52), (190, 150, 90)),
    "disabled": ((34, 40, 50), (120, 108, 92)),
}


def _plate(img, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if not ((x in (x0, x1)) and (y in (y0, y1))):   # rounded corners
                put(img, x, y, c)


def sea_glass_frame(state):
    fill, hi = SEA_GLASS[state]
    img = new(16, 16)
    down = 2 if state == "pressed" else 0
    if state != "pressed":
        _plate(img, 0, 2, 15, 15, (12, 22, 34, 255))             # the drop under the key
    _plate(img, 0, down, 15, 13 + down, "ink")
    _plate(img, 1, 1 + down, 14, 12 + down, fill + (255,))
    for x in range(2, 14):
        put(img, x, 1 + down, hi + (255,))                       # the shine on top
        put(img, x, 12 + down, (16, 32, 48, 255))                # the lower lip
    put(img, 2, 2 + down, hi + (255,))
    return img


def rope_frame(state):
    fill, rope_a = ROPE[state]
    rope_b = tuple(max(0, v - 60) for v in rope_a) + (255,)
    rope_a = rope_a + (255,)
    brass = (255, 209, 102, 255) if state != "disabled" else (150, 132, 96, 255)
    img = new(16, 16)
    _plate(img, 0, 0, 15, 15, "ink")
    _plate(img, 1, 1, 14, 14, fill + (255,))
    for i in range(1, 15):
        put(img, i, 1, rope_a if i % 2 else rope_b)              # the rope, twisted
        put(img, i, 14, rope_a if i % 2 else rope_b)
        put(img, 1, i, rope_b if i % 2 else rope_a)
        put(img, 14, i, rope_b if i % 2 else rope_a)
    for x, y in ((1, 1), (14, 1), (1, 14), (14, 14)):
        put(img, x, y, brass)                                    # brass knots
    return img


# Three town button styles for the new tailor shops (issue #628): River stone
# (Waterfall), Coral (Triangle) and Miner's steel (Flatland, from Old
# Fuhrair's mines). Same 16 x 16 and 5 px corners as the driftwood.
RIVER_STONE = {
    "normal": ((112, 118, 124), (156, 162, 168)),
    "hover": ((130, 136, 142), (178, 184, 190)),
    "pressed": ((90, 96, 102), (120, 126, 132)),
    "disabled": ((80, 82, 86), (104, 106, 110)),
}
CORAL = {
    "normal": ((214, 110, 120), (246, 170, 170)),
    "hover": ((230, 128, 136), (255, 196, 192)),
    "pressed": ((180, 86, 98), (214, 120, 128)),
    "disabled": ((120, 92, 96), (150, 124, 126)),
}
STEEL = {
    "normal": ((70, 78, 88), (128, 138, 150)),
    "hover": ((84, 94, 106), (150, 160, 172)),
    "pressed": ((54, 60, 68), (96, 104, 114)),
    "disabled": ((60, 62, 66), (86, 88, 92)),
}


def river_stone_frame(state):
    fill, hi = RIVER_STONE[state]
    moss = (88, 140, 72, 255) if state != "disabled" else (90, 100, 86, 255)
    img = new(16, 16)
    down = 1 if state == "pressed" else 0
    if state != "pressed":
        _plate(img, 0, 1, 15, 15, (30, 34, 38, 255))             # its shadow
    _plate(img, 0, down, 15, 14 + down, "ink")
    _plate(img, 1, 1 + down, 14, 13 + down, fill + (255,))
    for x in range(3, 12):
        put(img, x, 2 + down, hi + (255,))                       # the wet shine
    for x, y in ((2, 11), (3, 12), (12, 4), (13, 5), (11, 12)):
        put(img, x, y + down, moss)                              # moss in the cracks
    for x, y in ((6, 8), (7, 8), (10, 6)):
        put(img, x, y + down, tuple(max(0, v - 30) for v in fill) + (255,))   # pits
    return img


def coral_frame(state):
    fill, hi = CORAL[state]
    sand = (232, 208, 150, 255) if state != "disabled" else (150, 140, 120, 255)
    img = new(16, 16)
    down = 2 if state == "pressed" else 0
    if state != "pressed":
        _plate(img, 0, 2, 15, 15, (90, 40, 50, 255))             # the drop under the key
    _plate(img, 0, down, 15, 13 + down, "ink")
    _plate(img, 1, 1 + down, 14, 12 + down, fill + (255,))
    for x in range(2, 14):
        put(img, x, 1 + down, hi + (255,))                       # the light top
    for x, y in ((4, 5), (7, 4), (10, 6), (5, 9), (11, 9), (8, 8)):
        put(img, x, y + down, hi + (255,))                       # coral pores
    for x, y in ((2, 11), (13, 11), (2, 2), (13, 2)):
        put(img, x, y + down, sand)                              # sand in the corners
    return img


def miners_steel_frame(state):
    fill, hi = STEEL[state]
    rivet = (196, 204, 214, 255) if state != "disabled" else (110, 112, 116, 255)
    img = new(16, 16)
    down = 1 if state == "pressed" else 0
    if state != "pressed":
        _plate(img, 0, 1, 15, 15, (18, 20, 24, 255))             # the lip under it
    _plate(img, 0, down, 15, 14 + down, "ink")
    _plate(img, 1, 1 + down, 14, 13 + down, fill + (255,))
    for x in range(2, 14):
        put(img, x, 1 + down, hi + (255,))                       # the light top edge
        put(img, x, 7 + down, tuple(max(0, v - 24) for v in fill) + (255,))   # the plates' seam
    for x, y in ((2, 3), (13, 3), (2, 11), (13, 11)):
        put(img, x, y + down, rivet)                             # rivets
    return img


def build_buttons():
    for state in BUTTON_WOOD:
        save(button_frame(state), os.path.join(OUT, "ui", "button_%s.png" % state))
        save(sea_glass_frame(state), os.path.join(OUT, "ui", "button_sea_glass_%s.png" % state))
        save(rope_frame(state), os.path.join(OUT, "ui", "button_rope_%s.png" % state))
        save(river_stone_frame(state), os.path.join(OUT, "ui", "button_river_stone_%s.png" % state))
        save(coral_frame(state), os.path.join(OUT, "ui", "button_coral_%s.png" % state))
        save(miners_steel_frame(state), os.path.join(OUT, "ui", "button_miners_steel_%s.png" % state))


# --- The reel of the new fishing fight (issue #1210) --------------------------------------
# A brass and wood reel from the side, turning: FRAMES pictures of the spool, as
# many of its handle, and the line wound on it, from little to much (see
# game/scripts/fight/reel_view.gd, which lays the three over each other). Three
# sizes, so none is ever scaled.

REEL_SIZES = (22, 16, 11)
REEL_FRAMES = 24
REEL_WOUND = 5


def reel_sheet(r):
    n = r * 2 + 1
    img = Image.new("RGBA", (n * REEL_FRAMES, n * 3), (0, 0, 0, 0))

    def cell(col, row, ink):
        for y in range(n):
            for x in range(n):
                c = ink(x - r, y - r)
                if c:
                    img.putpixel((col * n + x, row * n + y), c + (255,))

    dark = (40, 22, 26)
    for i in range(REEL_FRAMES):
        turn = i * math.tau / REEL_FRAMES
        ca, sa = math.cos(turn), math.sin(turn)

        def spool(x, y):
            d = math.hypot(x, y)
            if d > r + 0.3:
                return None
            if d > r - 1.2:
                return dark
            if d > r - max(r * 0.16, 2.2):   # the brass rim, lit from the top left
                return (240, 196, 106) if x + y < 0 else (196, 140, 58)
            for k in range(5):
                a = turn + k * math.tau / 5
                if math.hypot(x - math.cos(a) * r * 0.7, y - math.sin(a) * r * 0.7) < max(r * 0.1, 1.1):
                    return dark
            return (176, 104, 62) if y < -r * 0.2 else (150, 84, 52)

        def handle(x, y):
            u, v = x * ca + y * sa, -x * sa + y * ca
            knob = math.hypot(u - r * 0.74, v)
            big = max(r * 0.2, 2.6)
            if knob < big:
                return dark if knob >= big - 1.2 else ((255, 250, 235) if y < math.sin(turn) * r * 0.74 else (222, 205, 180))
            wide = max(r * 0.1, 1.0)
            if -r * 0.34 < u < r * 0.74 and abs(v) < wide + 1:
                return (226, 232, 240) if abs(v) < wide else dark
            if math.hypot(x, y) < r * 0.17:
                return dark
            return None

        cell(i, 0, spool)
        cell(i, 1, handle)
    for i in range(REEL_WOUND):
        line = r * (0.42 + 0.2 * i / (REEL_WOUND - 1))

        def wound(x, y):
            d = math.hypot(x, y)
            if d < r * 0.32:
                return (92, 104, 124)
            if d < line:
                return (240, 244, 250) if int(d) % 2 else (196, 206, 222)
            return dark if d < line + 0.9 else None

        cell(i, 2, wound)
    return img


def build_fishing_reel():
    for r in REEL_SIZES:
        save(reel_sheet(r), os.path.join(OUT, "ui", "fishing_reel_%d.png" % r))


def build_fish():
    out = {}
    for fid, spec in list(FISH.items()) + [("fihi", None)]:
        for n, label in ((12, "marker12"), (16, "icon16"), (32, "big32")):
            img = draw_fihi(n) if fid == "fihi" else draw_fish(spec, n)
            # Its Hash variant has no picture of its own: the game draws this one under the Hash filter
            # (FishCatalog.hash_image(), issue #484).
            save(img, os.path.join(OUT, "fish", "fish_%s_%s.png" % (fid, label)))
            out[(fid, n)] = img
    for fid, spec in FISH_PLAIN.items():
        for n, label in ((12, "marker12"), (16, "icon16"), (32, "big32")):
            img = draw_fish(spec, n)
            save(img, os.path.join(OUT, "fish", "fish_%s_%s.png" % (fid, label)))
            out[(fid, n)] = img
    # The World Lore's fish (#484) keep the placeholders already in
    # game/assets/placeholder/fish/: their drawing table went in #484.
    return out


# --- Land game markers (issue #262) ---------------------------------------------------------------
# 12 x 12, like the fish marker: what a land game draws where its fish game
# draws the fish. Sinoi (grey hair, blue overalls, seen from the side or
# above alike), his rowboat (seen from above, him in it) and a beast's dark
# shadow (the Wozens Night Watch lights up; Scare Them Off until #754).

def draw_marker_sinoi():
    img = new(12, 12)
    disc(img, 6, 3, 2, "skin")              # head
    rect(img, 4, 1, 8, 1, "grey_lt")        # grey hair
    put(img, 4, 2, "grey_lt")
    put(img, 8, 2, "grey_lt")
    put(img, 7, 4, "wood")                  # the Steen stick
    rect(img, 4, 6, 8, 9, "blue")           # fish-scale overalls
    put(img, 5, 7, "cyan")
    put(img, 7, 8, "cyan")
    rect(img, 3, 6, 3, 8, "skin")           # arms
    rect(img, 9, 6, 9, 8, "skin")
    rect(img, 4, 10, 5, 10, "ink")          # shoes
    rect(img, 7, 10, 8, 10, "ink")
    outline(img)
    return img


def draw_marker_boat():
    img = new(12, 12)
    ellipse(img, 6, 6, 3, 5, "wood")        # the hull from above
    ellipse(img, 6, 6, 2, 4, "wood_dk")
    rect(img, 4, 6, 8, 6, "wood")           # a seat
    disc(img, 6, 4, 1, "grey_lt")           # Sinoi's head
    put(img, 6, 5, "blue")
    line(img, 2, 7, 10, 5, "tan")           # the oars
    outline(img)
    return img


def draw_marker_beast():
    img = new(12, 12)
    shade = (24, 20, 37, 150)
    ellipse(img, 6, 6, 4, 2, "ink")         # body
    disc(img, 10, 5, 2, "ink")              # head
    put(img, 11, 3, "ink")                  # ear
    for x in (3, 5, 7, 9):                  # legs
        put(img, x, 8, "ink")
        put(img, x, 9, "ink")
    line(img, 2, 5, 0, 3, "ink")            # tail
    for y in range(12):
        for x in range(12):
            if img.getpixel((x, y))[3] > 0:
                img.putpixel((x, y), shade)
    return img


def draw_marker_soreno():
    """A Soreno (#752), the World Lore's grain pest: a small rat-and-shrew,
    brown-grey, with a long thin tail and a pointed snout (Fauna.md)."""
    img = new(12, 12)
    ellipse(img, 5, 7, 3, 2, "grey_dk")     # body
    ellipse(img, 5, 7, 2, 1, "grey")
    disc(img, 8, 6, 2, "grey_dk")           # head
    put(img, 10, 7, "pink_lt")              # pointed snout
    put(img, 11, 7, "pink_lt")
    put(img, 8, 3, "grey")                  # ears
    put(img, 7, 4, "grey")
    put(img, 9, 5, "ink")                   # eye
    put(img, 4, 9, "grey_dk")               # feet
    put(img, 7, 9, "grey_dk")
    line(img, 2, 7, 0, 10, "pink_lt")       # long thin tail
    outline(img)
    return img


def draw_prize_sack():
    """Shoo the Soreno's prize (#752): a grain sack, tied at the top, with
    grain spilling at its foot. 16 x 16."""
    img = new(16, 16)
    ellipse(img, 8, 10, 5, 5, "tan")        # the sack
    ellipse(img, 8, 10, 4, 4, "sand")
    rect(img, 6, 3, 10, 5, "tan")           # the neck
    rect(img, 6, 5, 10, 5, "wood_dk")       # the tie
    put(img, 5, 2, "tan")
    put(img, 11, 2, "tan")
    for x, y in ((6, 9), (9, 11), (7, 12), (10, 8)):
        put(img, x, y, "tan")               # stitches
    outline(img)
    for x in (2, 3, 13, 14):                # grain spilled at the foot
        put(img, x, 15, "gold")
    return img


def draw_marker_bandit():
    """A Blue Wozens bandit at night (#754): a shadowy figure in the
    band's blue hat, caught in Sinoi's light."""
    img = new(12, 12)
    rect(img, 3, 1, 8, 2, "blue")           # the blue hat
    rect(img, 2, 3, 9, 3, "blue")           # its brim
    disc(img, 6, 5, 2, "grey_dk")           # a face in shadow
    put(img, 5, 5, "white")                 # eyes in the light
    put(img, 7, 5, "white")
    rect(img, 4, 7, 8, 10, "navy_dk")       # a dark cloak
    put(img, 3, 8, "navy_dk")
    put(img, 9, 8, "navy_dk")
    outline(img)
    return img


def build_land_markers():
    for name, img in (("sinoi", draw_marker_sinoi()), ("boat", draw_marker_boat()), ("beast", draw_marker_beast()), ("soreno", draw_marker_soreno()), ("bandit", draw_marker_bandit())):
        save(img, os.path.join(OUT, "land", "hero_%s_marker12.png" % name))
    save(draw_prize_sack(), os.path.join(OUT, "land", "prize_sack.png"))


def draw_grill_fish():
    """Grill the Fish (issue #430): a fish on a spit, rolling, 4 frames of
    24 x 12 in a 96 x 12 strip (side, back, belly up, belly). Drawn in light,
    plain colours: the game tints it as it cooks (raw, golden, burnt), so
    every fish uses the same picture. The spit is the middle row."""
    strip = new(96, 12)
    for f in range(4):
        img = new(24, 12)
        line(img, 0, 6, 23, 6, "wood_dk")          # the spit
        if f in (0, 2):                             # side on, belly down / up
            belly = 1 if f == 0 else -1
            ellipse(img, 11, 6, 7, 3, "grey_lt")
            ellipse(img, 11, 6 + belly * 2, 5, 1, "white")
            poly(img, [(3, 6), (0, 3), (0, 9)], "grey_lt")   # tail
            put(img, 15, 6 - belly * 1, "ink")                # eye
            line(img, 9, 6 - belly * 2, 13, 6 - belly * 2, "grey")  # fin line
            for x in (7, 10, 13):                  # grill marks
                put(img, x, 6 + belly * 2, "grey")
        else:                                       # end on: a thin fish
            ellipse(img, 11, 6, 7, 2, "grey" if f == 1 else "white")
            line(img, 6, 6, 15, 6, "grey_dk" if f == 1 else "grey_lt")   # back fin / belly seam
            poly(img, [(3, 6), (0, 4), (0, 8)], "grey_lt")
        line(img, 0, 6, 2, 6, "wood_dk")
        line(img, 20, 6, 23, 6, "wood_dk")
        outline(img)
        strip.paste(img, (f * 24, 0), img)
    return strip


# --- Junk and treasure (issue #349) -----------------------------------------------------
# Drawn at 16 x 16, and 32 x 32 is the same picture at twice the size; each
# follows its World Lore entry (Natural and Crafted Resources › Junk & Treasure).

def junk_icon(name):
    img = new(16, 16)
    if name == "old_boot":
        rect(img, 4, 2, 9, 10, "wood_dk")
        poly(img, [(4, 9), (14, 10), (14, 13), (3, 13)], "wood_dk")
        rect(img, 3, 13, 14, 13, "plum_dk")
        line(img, 5, 3, 8, 3, "wood")
        for y in (5, 7):
            put(img, 9, y, "sand")             # laces
        put(img, 12, 11, "teal_dk")            # weed
        put(img, 13, 10, "green_dk")
    elif name == "half_eaten_fish":
        ellipse(img, 9, 8, 5, 3, "grey_lt")
        poly(img, [(3, 8), (0, 5), (0, 11)], "grey_lt")
        put(img, 12, 7, "ink")
        for x in range(4, 9):                  # bones where it was bitten
            put(img, x, 8, "white")
        for x in (5, 7):
            line(img, x, 6, x, 10, "white")
        rect(img, 4, 5, 8, 6, CLEAR)
        rect(img, 4, 10, 8, 11, CLEAR)
    elif name == "rubbery_vine":
        for i in range(14):
            put(img, 1 + i, 8 + round(3 * math.sin(i / 2.0)), "green_dk")
            put(img, 1 + i, 9 + round(3 * math.sin(i / 2.0)), "pine")
    elif name == "rakuja_vine":
        for i in range(14):
            put(img, 1 + i, 9 + round(2 * math.sin(i / 1.6)), "green")
        for x, y in [(4, 6), (9, 12), (12, 6)]:
            disc(img, x, y, 1.3, "yellow")      # little fruit
    elif name == "spent_nari_stone":
        poly(img, [(8, 2), (13, 7), (8, 14), (3, 7)], "white")
        poly(img, [(8, 2), (13, 7), (8, 8)], "grey_lt")
        line(img, 3, 7, 13, 7, "grey")
        put(img, 7, 5, "cyan")                 # the last of the blue
    elif name == "empty_nari_gel_vial":
        rect(img, 6, 4, 10, 14, "grey_lt")
        rect(img, 7, 5, 9, 13, "white")
        rect(img, 6, 2, 10, 3, "wood")         # the stopper
        put(img, 8, 12, "blue")
    elif name == "sweetlake_bottled_water":
        rect(img, 5, 5, 11, 14, "sand")        # bone wood
        rect(img, 7, 2, 9, 4, "sand")
        rect(img, 5, 8, 11, 11, "blue")        # the blue label
        put(img, 8, 9, "white")
    elif name == "soggy_forway_and_you":
        poly(img, [(2, 4), (13, 3), (14, 13), (3, 14)], "grey_lt")
        for y in (6, 8, 10):
            line(img, 4, y, 12, y - 1, "grey")
        rect(img, 4, 4, 8, 5, "grey_dk")       # the title, smudged
        put(img, 11, 12, "blue")
        put(img, 6, 12, "blue")
    elif name == "winga_writing_feather":
        line(img, 3, 14, 13, 2, "wood_dk")
        for i in range(8):
            put(img, 6 + i, 10 - i, "pink_lt")
            put(img, 7 + i, 11 - i, "pink")
    elif name == "cocona_shell":           # issue #749: half a Cocona shell, a drink's cup
        ellipse(img, 8, 10, 6, 4, "wood_dk")
        ellipse(img, 8, 9, 5, 2.5, "tan")
        put(img, 5, 12, "wood")
        put(img, 11, 12, "wood")
    elif name == "loose_fost_stone":       # a pale stone with a glowing seam
        disc(img, 8, 9, 5, "grey")
        disc(img, 7, 8, 3, "grey_lt")
        line(img, 5, 11, 11, 7, "cyan")
        put(img, 9, 8, "white")
    elif name == "river_glass":            # a smooth green bead of glass
        disc(img, 8, 9, 4.5, "teal_dk")
        disc(img, 8, 9, 3.2, "green")
        put(img, 6, 7, "white")
        put(img, 7, 7, "white")
    elif name == "send_away_collar":       # a ring of sea-bottom stones on a cord
        for i in range(10):
            a = math.radians(i * 36)
            disc(img, 8 + 5 * math.cos(a), 8 + 4.5 * math.sin(a), 1.3, "grey_dk" if i % 2 else "navy")
        line(img, 8, 12, 8, 15, "wood_dk")
    elif name == "soggy_bread_plate":      # a sagging round of bread
        ellipse(img, 8, 10, 7, 3.5, "tan")
        ellipse(img, 8, 9, 5, 2, "sand")
        put(img, 4, 12, "wood")
        put(img, 12, 12, "wood")
        put(img, 9, 9, "blue")
    elif name == "someones_picker":        # a carved eating picker with a painted handle
        line(img, 3, 13, 12, 4, "wood")
        line(img, 12, 4, 14, 2, "wood_dk")
        line(img, 13, 5, 14, 4, "wood_dk")
        rect(img, 3, 12, 5, 14, "red")
    elif name == "white_coral":
        line(img, 8, 14, 8, 6, "white")
        line(img, 8, 9, 4, 4, "white")
        line(img, 8, 8, 12, 3, "white")
        line(img, 5, 5, 3, 6, "white")
        line(img, 11, 4, 13, 6, "white")
        rect(img, 6, 13, 10, 14, "grey_lt")
    elif name == "gold_nugget":
        poly(img, [(4, 9), (7, 5), (12, 6), (13, 11), (8, 13), (4, 12)], "gold")
        put(img, 7, 7, "yellow")
        put(img, 8, 7, "yellow")
        put(img, 11, 10, "orange")
    elif name in ("gold_ring", "iron_ring", "pearl_ring"):
        band = {"gold_ring": "gold", "iron_ring": "grey", "pearl_ring": "grey_lt"}[name]
        disc(img, 8, 9, 4.5, band)
        disc(img, 8, 9, 2.6, CLEAR)
        if name == "pearl_ring":
            disc(img, 8, 4, 1.8, "white")
            put(img, 7, 3, "pink_lt")
        if name == "gold_ring":
            put(img, 6, 6, "yellow")
    elif name == "jewelry":
        for i in range(11):                    # a necklace
            put(img, 3 + i, 5 + round(5 * math.sin(i / 10.0 * math.pi)), "gold")
        disc(img, 8, 11, 1.8, "red")           # a stone
        put(img, 7, 10, "pink_lt")
    elif name == "leather_bag_of_balls":
        ellipse(img, 8, 10, 6, 4.5, "wood")
        rect(img, 6, 3, 10, 6, "wood")
        line(img, 5, 6, 11, 6, "wood_dk")      # the drawstring
        disc(img, 12, 13, 1.5, "white")        # a pearl ball peeking out
        disc(img, 4, 13, 1.5, "purple")
    elif name == "braided_rope":           # crafted (issue #351): two vines, braided and coiled
        for r, col in ((5.5, "pine"), (3.5, "green_dk")):
            for a in range(0, 360, 12):
                x = 8 + r * math.cos(math.radians(a))
                y = 9 + r * 0.8 * math.sin(math.radians(a))
                put(img, round(x), round(y), col if (a // 24) % 2 == 0 else "green")
        line(img, 13, 9, 15, 4, "pine")        # the loose end
    elif name == "cut_bait":               # crafted (issue #508): strips of fish on a hook
        for i, y in enumerate((5, 8, 11)):
            rect(img, 3 + i, y, 10 + i, y + 1, "grey_lt")
            put(img, 10 + i, y, "pink")
        line(img, 13, 2, 13, 13, "grey")       # the hook
        put(img, 12, 13, "grey")
        put(img, 11, 12, "grey")
    elif name == "luchuka_tooth_hook":         # crafted (issue #750): a tooth hook on braided rope
        for i in range(6):
            put(img, 3 + i, 3 + i, "pine" if i % 2 else "green_dk")
        poly(img, [(9, 9), (12, 9), (11, 14)], "white")
        line(img, 11, 14, 13, 12, "white")
    elif name == "nutaranha_line":             # crafted: a spool of pale thread
        rect(img, 4, 3, 12, 4, "wood")
        rect(img, 4, 12, 12, 13, "wood")
        rect(img, 5, 5, 11, 11, "grey_lt")
        for y in (6, 8, 10):
            line(img, 5, y, 11, y, "cyan")
        line(img, 12, 8, 15, 6, "grey_lt")
    elif name == "hotasol_lantern":            # crafted: a vial lit yellow
        rect(img, 5, 4, 11, 14, "grey_lt")
        rect(img, 6, 6, 10, 13, "yellow")
        disc(img, 8, 9, 1.5, "white")
        rect(img, 5, 2, 11, 3, "wood")
        line(img, 8, 0, 8, 2, "wood_dk")
    elif name == "fost_lamp":                  # crafted: a fost stone in glass and wood
        rect(img, 3, 2, 13, 3, "wood_dk")
        rect(img, 3, 13, 13, 14, "wood_dk")
        rect(img, 4, 4, 12, 12, "grey_lt")
        disc(img, 8, 8, 3, "white")
        disc(img, 8, 8, 1.8, "cyan")
    elif name == "black_ink":                  # crafted (issue #757): the vial, filled black
        rect(img, 6, 4, 10, 14, "grey_lt")
        rect(img, 7, 6, 9, 13, "ink")
        rect(img, 6, 2, 10, 3, "wood")
        put(img, 8, 5, "grey")
    elif name == "karkoi_scale_buttons":       # colourful round buttons with holes
        for x, y, c in [(5, 5, "orange"), (11, 5, "red"), (8, 11, "gold")]:
            disc(img, x, y, 2.6, c)
            put(img, x - 1, y, "ink")
            put(img, x + 1, y, "ink")
    elif name == "rusiara_whistle":            # a dried bladder with a mouthpiece
        ellipse(img, 7, 9, 5, 4, "tan")
        rect(img, 12, 8, 15, 10, "wood_dk")
        for x in (5, 7, 9):
            put(img, x, 8, "wood")              # the holes
    elif name == "botoruka_love_charm":        # pink frills on a rope loop
        line(img, 8, 1, 4, 6, "pine")
        line(img, 8, 1, 12, 6, "pine")
        disc(img, 8, 10, 4, "pink_lt")
        disc(img, 8, 10, 2.5, "pink")
        put(img, 8, 9, "white")
    elif name == "bagarisa_fur_toothbrush":    # a wooden handle and a brown brush
        line(img, 2, 13, 11, 4, "wood")
        line(img, 3, 13, 12, 4, "wood_dk")
        rect(img, 10, 1, 14, 5, "wood_dk")
        for x in range(10, 15):
            put(img, x, 1, "tan")
    elif name == "salt":                       # goods (issue #753): a small sack of white salt
        poly(img, [(4, 6), (12, 6), (13, 14), (3, 14)], "grey_lt")
        rect(img, 5, 4, 11, 6, "white")
        line(img, 5, 6, 11, 6, "wood")
        for x, y in [(6, 9), (9, 11), (10, 8), (5, 12)]:
            put(img, x, y, "white")
    elif name == "salted_sabala":              # a stiff salted fish, white crust
        ellipse(img, 8, 8, 6, 2.5, "blue")
        poly(img, [(2, 8), (0, 5), (0, 11)], "blue")
        for x in range(4, 13, 2):
            put(img, x, 7, "white")
            put(img, x + 1, 9, "white")
        put(img, 12, 7, "ink")
    elif name == "salted_tainhamu_roe":        # a golden slab of salted roe
        rect(img, 3, 6, 13, 11, "gold")
        for x in range(4, 13, 2):
            put(img, x, 7, "yellow")
            put(img, x + 1, 9, "orange")
        line(img, 3, 12, 13, 12, "white")
    elif name == "roasted_greenbread_beans":   # dark roasted beans
        for x, y in [(5, 6), (10, 5), (7, 10), (11, 11), (4, 12)]:
            ellipse(img, x, y, 2, 1.5, "wood_dk")
            put(img, x, y - 1, "wood")
    elif name == "girdol_tea":                 # a cup of yellow tea
        rect(img, 3, 6, 11, 13, "grey_lt")
        rect(img, 4, 7, 10, 9, "yellow")
        line(img, 12, 8, 13, 9, "grey_lt")
        line(img, 13, 10, 12, 11, "grey_lt")
        put(img, 6, 4, "white")                 # steam
        put(img, 8, 3, "white")
    elif name == "tarukapa_charm":             # the head plate on a rope loop
        line(img, 8, 1, 4, 6, "pine")
        line(img, 8, 1, 12, 6, "pine")
        ellipse(img, 8, 10, 5, 3, "green_dk")
        ellipse(img, 8, 10, 3, 1.5, "cyan")
    elif name == "cocona_water":               # a half shell of water
        ellipse(img, 8, 10, 6, 4, "wood_dk")
        ellipse(img, 8, 9, 5, 2, "cyan")
        put(img, 6, 9, "white")
    elif name == "gosutam_flesh":              # white segments in an open rind
        ellipse(img, 8, 10, 6, 4, "plum_dk")
        for x in (5, 8, 11):
            disc(img, x, 9, 1.8, "white")
    elif name == "bitter_gosutam":             # a mushed, darkened fruit
        disc(img, 8, 9, 5, "wood_dk")
        disc(img, 7, 8, 2.5, "plum_dk")
        put(img, 10, 11, "green_dk")
    elif name == "topiela_pouch":              # crafted (issue #759): a laced green-brown pouch
        poly(img, [(4, 5), (12, 5), (13, 14), (3, 14)], "green_dk")
        line(img, 4, 5, 12, 5, "pine")
        for x in (5, 8, 11):
            put(img, x, 4, "tan")               # the lacing
        line(img, 5, 3, 11, 3, "tan")
        put(img, 6, 9, "teal_dk")
        put(img, 10, 11, "teal_dk")
    elif name == "bone_wood":                  # crafted: a pale grained plank
        rect(img, 2, 6, 14, 11, "sand")
        for y in (7, 9):
            line(img, 3, y, 13, y, "grey_lt")
        put(img, 6, 8, "grey")
        put(img, 11, 10, "grey")
        rect(img, 2, 6, 3, 11, "tan")
    elif name == "rakuja_gel":             # crafted (issue #508): a jar of green gel
        rect(img, 4, 5, 12, 14, "grey_lt")
        rect(img, 5, 7, 11, 13, "green")
        put(img, 6, 8, "yellow")               # a bit of the vine's fruit colour
        rect(img, 4, 3, 12, 4, "wood")         # the lid
    elif name == "night_sight_gel":        # issue #755, from a Nari Gel shop: a vial of dark gel, a Zanfuku eye's glint
        rect(img, 6, 4, 10, 14, "grey_lt")
        rect(img, 7, 6, 9, 13, "navy")
        disc(img, 8, 9, 1.2, "yellow")         # the eye's gold
        put(img, 8, 9, "ink")
        rect(img, 6, 2, 10, 3, "wood")         # the stopper
    elif name == "lure_glow_gel":          # issue #966, from a Nari Gel shop: a vial of Hotasol glow
        rect(img, 6, 4, 10, 14, "grey_lt")
        rect(img, 7, 6, 9, 13, "gold")
        rect(img, 7, 8, 9, 11, "yellow")       # the glow, brightest in the middle
        put(img, 8, 9, "white")
        rect(img, 6, 2, 10, 3, "wood")         # the stopper
    elif name == "white_ink":              # crafted (issue #351): the vial, filled white
        rect(img, 6, 4, 10, 14, "grey_lt")
        rect(img, 7, 6, 9, 13, "white")
        rect(img, 6, 2, 10, 3, "wood")         # the stopper
        put(img, 8, 5, "grey")
    elif name == "hash_rakuja_vine":       # Hash finds (issue #721): the plain one, warped and sickly
        for i in range(14):
            put(img, 1 + i, 9 + round(3 * math.sin(i / 1.2)), "plum_dk")
            put(img, 1 + i, 8 + round(3 * math.sin(i / 1.2)), "green")
        for x, y in [(4, 5), (10, 13)]:
            disc(img, x, y, 1.8, "purple")      # swollen fruit
        put(img, 13, 5, "pink_hot")
    elif name == "hash_cocona":
        disc(img, 8, 9, 5.5, "wood_dk")
        disc(img, 10, 7, 3, "plum_dk")          # a lump that shouldn't be there
        put(img, 6, 8, "green")
        put(img, 7, 11, "green")
        put(img, 5, 10, "ink")
    elif name == "hash_steen_stick":
        line(img, 3, 13, 12, 3, "green_dk")
        line(img, 4, 13, 13, 3, "plum_dk")
        disc(img, 8, 8, 2, "purple")           # a knot gone wrong
        put(img, 11, 4, "pink_hot")
    elif name == "hash_lakata_cap":
        ellipse(img, 8, 7, 6, 3.5, "purple")
        ellipse(img, 10, 6, 2.5, 1.5, "green")
        rect(img, 7, 10, 9, 14, "sand")
        put(img, 5, 6, "white")
        put(img, 11, 8, "white")
    elif name == "hash_wooly_tuft":
        for x, y, r in ((6, 9, 3.5), (10, 8, 3.5), (8, 11, 3)):
            disc(img, x, y, r, "grey_lt")
        disc(img, 9, 9, 2, "plum_dk")          # bald patch
        put(img, 5, 7, "green")
    elif name == "hash_winga_feather":
        line(img, 3, 14, 13, 2, "wood_dk")
        for i in range(8):
            put(img, 6 + i, 10 - i, "plum_dk")
            put(img, 7 + i, 11 - i, "green")
        put(img, 9, 8, CLEAR)                  # torn
        put(img, 10, 7, CLEAR)
    elif name == "hash_egua_hoof":
        poly(img, [(4, 13), (5, 6), (11, 5), (12, 13)], "grey_dk")
        rect(img, 4, 12, 12, 13, "ink")
        rect(img, 6, 3, 10, 5, "plum_dk")      # the leg's stump
        put(img, 8, 9, "green")
    elif name == "kumurso_glow":
        disc(img, 8, 8, 5.5, "green_dk")
        disc(img, 8, 8, 3.5, "green")
        disc(img, 8, 8, 1.6, "yellow")
        put(img, 3, 13, "grey")                # a scrap of its skin
        put(img, 4, 13, "grey")
    elif name == "loose_pearl":
        disc(img, 8, 9, 3.5, "white")
        disc(img, 7, 8, 1.2, "pink_lt")
        put(img, 10, 11, "grey_lt")
    # Fish parts (issue #745): what Clean the Catch cuts from a fish.
    elif name == "fish_meal":                  # a sack of brown meal
        poly(img, [(4, 5), (12, 5), (14, 14), (2, 14)], "sand")
        rect(img, 5, 3, 11, 5, "tan")
        line(img, 5, 5, 11, 5, "wood_dk")      # the tie
        for x, y in [(5, 10), (8, 12), (10, 9), (7, 8)]:
            put(img, x, y, "wood")
    elif name == "fish_oil":                   # a stoppered jug, golden oil
        disc(img, 8, 10, 4.5, "grey_lt")
        disc(img, 8, 11, 3.2, "gold")
        rect(img, 7, 3, 9, 6, "grey_lt")
        rect(img, 7, 2, 9, 3, "wood")
        put(img, 7, 9, "yellow")
    elif name in ("sanbi_scales", "karkoi_scales", "ambiru_scales"):
        cols = {"sanbi_scales": ("blue", "cyan"), "karkoi_scales": ("orange", "red"), "ambiru_scales": ("white", "grey_lt")}[name]
        for i, (x, y) in enumerate([(4, 5), (9, 4), (6, 9), (11, 9), (8, 13)]):
            disc(img, x, y, 2.2, cols[i % 2])
            put(img, x - 1, y - 1, "white" if name != "ambiru_scales" else "grey")
    elif name in ("hotasol_bait", "tobilula_bait", "dock_sanbi_bait"):   # issue #938: a jar of cut fish
        col = {"hotasol_bait": "yellow", "tobilula_bait": "teal_dk", "dock_sanbi_bait": "grey_dk"}[name]
        rect(img, 4, 5, 11, 14, "cyan")         # the jar
        rect(img, 5, 6, 10, 13, "navy_dk")
        for i, y in enumerate((7, 9, 11)):
            rect(img, 5 + i, y, 9 + (i % 2), y + 1, col)   # cut strips inside
        rect(img, 3, 3, 12, 4, "wood_dk")       # the lid
    elif name == "grubs":                      # issue #938: a jar of wet moss and fat grubs
        rect(img, 4, 5, 11, 14, "cyan")
        rect(img, 5, 6, 10, 13, "green_dk")     # the moss
        for (x, y) in ((6, 8), (8, 10), (6, 12)):
            rect(img, x, y, x + 2, y, "sand")   # the grubs
            put(img, x + 2, y, "tan")
        rect(img, 3, 3, 12, 4, "wood_dk")
    elif name in ("fihi_roe", "sanbi_roe", "ptaina_roe", "trutawa_roe", "magatum_roe"):   # issue #938
        col = {"fihi_roe": "red", "sanbi_roe": "orange", "ptaina_roe": "pink_lt", "trutawa_roe": "orange", "magatum_roe": "gold"}[name]
        for (x, y) in ((5, 6), (8, 5), (11, 7), (4, 9), (7, 9), (10, 10), (6, 12), (9, 13)):
            disc(img, x, y, 1.6, col)
            put(img, x - 1, y - 1, "white")     # the shine on each egg
    elif name == "sabala_bait":                # a little bucket of cut fish
        poly(img, [(3, 6), (13, 6), (12, 14), (4, 14)], "grey")
        rect(img, 4, 7, 12, 8, "grey_lt")
        for x in (5, 8, 11):
            rect(img, x - 1, 4, x, 6, "blue")   # striped strips poking out
            put(img, x, 4, "grey_lt")
        line(img, 3, 6, 8, 1, "grey_dk")        # the handle
        line(img, 8, 1, 13, 6, "grey_dk")
    elif name in ("luchuka_teeth", "piraspa_teeth"):
        col = "white" if name == "luchuka_teeth" else "grey_lt"
        line(img, 2, 5, 14, 5, "wood_dk")       # strung on a cord
        for i, x in enumerate(range(3, 14, 3)):
            poly(img, [(x - 1, 6), (x + 1, 6), (x, 12 - (i % 2) * 2)], col)
    elif name == "nutaranha_slime":            # a skein of drying thread
        for i in range(5):
            line(img, 3 + i, 3, 8 + i, 13, "grey_lt" if i % 2 else "cyan")
        rect(img, 2, 12, 13, 13, "teal_dk")
    elif name == "hotasol_glow":               # a jar of glowing paste
        rect(img, 4, 5, 12, 14, "grey_lt")
        rect(img, 5, 7, 11, 13, "yellow")
        disc(img, 8, 10, 1.8, "white")
        rect(img, 4, 3, 12, 4, "wood")
    elif name == "bozumola_ink":               # a black ink pot with a quill
        rect(img, 4, 8, 12, 14, "navy_dk")
        rect(img, 5, 6, 11, 8, "grey_dk")
        line(img, 9, 7, 14, 1, "white")
        put(img, 13, 2, "grey_lt")
    elif name == "topiela_skin":               # a slimy green-brown hide
        poly(img, [(2, 4), (13, 3), (14, 12), (3, 13)], "green_dk")
        for x, y in [(5, 6), (10, 5), (8, 9), (11, 11), (4, 10)]:
            put(img, x, y, "teal_dk")
        put(img, 6, 5, "green")
    elif name == "nykuma_mane":                # a grey tangle of mane
        for i in range(6):
            line(img, 3 + i * 2, 3, 2 + i * 2, 14, "grey" if i % 2 else "grey_lt")
        rect(img, 3, 3, 13, 4, "grey_dk")
    elif name == "rusiara_bladder":            # a dried bladder whistle
        ellipse(img, 7, 9, 5, 4, "tan")
        ellipse(img, 6, 8, 2, 2, "sand")
        rect(img, 12, 8, 15, 10, "wood")
    elif name == "botoruka_frills":            # a pink frilly charm
        for i in range(4):
            ellipse(img, 8, 4 + i * 3, 5 - i, 2, "pink" if i % 2 else "pink_lt")
        line(img, 8, 1, 8, 3, "wood_dk")
    elif name == "tarukapa_dish":              # the turtle's head plate
        ellipse(img, 8, 9, 6, 4, "green_dk")
        ellipse(img, 8, 9, 4, 2, "cyan")       # the water it holds
        put(img, 6, 8, "white")
    elif name == "piratu_tongue":              # a bony grater
        poly(img, [(3, 3), (12, 3), (13, 13), (4, 14)], "sand")
        for y in range(5, 13, 2):
            for x in range(5, 12, 2):
                put(img, x + (y // 2) % 2, y, "wood")
    elif name == "zanfuku_eyes":               # two big glassy eyes
        for x in (5, 11):
            disc(img, x, 8, 3.4, "white")
            disc(img, x, 8, 1.8, "gold")
            put(img, x, 8, "ink")
    elif name == "magatum_belly":              # a fatty pink cut, marbled
        poly(img, [(1, 6), (14, 4), (15, 11), (2, 13)], "pink_lt")
        for i in range(4):
            line(img, 2 + i * 3, 7 + i, 5 + i * 3, 6 + i, "white")
        line(img, 1, 13, 15, 11, "red")
    elif name == "tainhamu_roe":               # a strip of dried, salted roe
        ellipse(img, 8, 9, 6, 3, "orange")
        for x in range(4, 13, 2):
            put(img, x, 8, "gold")
        for x in range(3, 14, 3):
            put(img, x, 10, "white")            # the salt
    # Land forage (issue #747): what the road hands over.
    elif name == "greenbread_core":            # the fruit's pale core
        ellipse(img, 8, 8, 3, 6, "sand")
        ellipse(img, 8, 8, 1, 4, "tan")
        for y in (4, 8, 12):
            put(img, 5, y, "green_dk")          # shreds of green rind
            put(img, 11, y, "green_dk")
    elif name == "greenbread_beans":           # a handful of brown seeds
        for x, y in [(5, 6), (10, 5), (7, 10), (11, 11), (4, 12)]:
            ellipse(img, x, y, 2, 1.5, "wood")
            put(img, x, y - 1, "tan")
    elif name == "bagarisa_fur":               # a shaggy hide
        poly(img, [(2, 5), (13, 3), (14, 13), (3, 14)], "wood")
        for x in range(3, 14, 2):
            line(img, x, 4, x - 1, 13, "wood_dk")
        put(img, 12, 2, "green")                # the smell, a whiff
    elif name == "cocona":                     # a big round fruit, colourful leaves
        disc(img, 8, 9, 5.5, "wood_dk")
        disc(img, 7, 8, 2.5, "wood")
        for x, c in [(5, "cyan"), (8, "pink_lt"), (11, "yellow")]:
            line(img, 8, 3, x, 1, c)
    elif name == "gosutam":                    # yellow and black skin, a green cap
        disc(img, 8, 9, 5, "gold")
        for x, y in [(6, 7), (10, 10), (7, 12), (11, 7)]:
            put(img, x, y, "ink")
        rect(img, 6, 3, 10, 4, "green_dk")
    elif name == "girdol_flowers":             # dandelion-yellow flowers
        for x, y in [(5, 6), (11, 5), (8, 9)]:
            line(img, x, y + 1, 8, 14, "green_dk")
            disc(img, x, y, 2.2, "yellow")
            put(img, x, y, "gold")
    elif name == "lehuj":                      # a tuft of blue grass
        for i in range(7):
            line(img, 8, 14, 2 + i * 2, 3 + (i % 3) * 2, "blue" if i % 2 else "cyan")
    elif name == "emerenthy":                  # a glowing orchid
        line(img, 8, 8, 8, 14, "green_dk")
        for dx, dy in [(-3, -2), (3, -2), (0, -4), (0, 1)]:
            disc(img, 8 + dx, 7 + dy, 2, "grey_lt")
        disc(img, 8, 6, 1.5, "yellow")
    elif name == "buzeta":                     # a mango-like fruit, a leaf (issue #1001)
        ellipse(img, 8, 9, 4.5, 5.5, "orange")
        ellipse(img, 7, 8, 2, 2.5, "yellow")
        line(img, 8, 3, 11, 2, "green_dk")
    elif name == "wood_yabuca":                # a big round fruit off a Wood Person (issue #1001)
        disc(img, 8, 9, 6, "red")
        disc(img, 6, 7, 2, "pink_lt")
        line(img, 8, 3, 8, 1, "wood_dk")
        put(img, 9, 2, "green_dk")
    elif name == "somebodys_false_teeth":      # a set of false teeth
        ellipse(img, 8, 8, 6, 4, "pink_lt")
        for x in range(4, 13, 2):
            rect(img, x, 6, x + 1, 9, "white")
        line(img, 3, 8, 13, 8, "grey_lt")
    return outline(img, "ink")



# --- Sinoi in the city view ----------------------------------------------------------------
# Deovandski, 2026-12-24, on the proposal's mock: "Looks awesome!". 12 x 12, two frames: standing,
# and a step, as he walks the streets of a town (CityView).

SINOI_TOWN = [
    "....OOOOO...",
    "...OWWWWWO..",
    "...OWSSSWO..",
    "...OSSSSSO..",
    "....OSSMO...",
    "...OOOSOOO..",
    "..OSBBBBBSO.",
    "..OSBCBBBSO.",
    "..OSBBBCBSO.",
    "...OBBBBBO..",
    "...OOOOOOO..",
    "....OO.OO...",
]
SINOI_TOWN_STEP = ["...OOOOOOO..", "....OO......"]
SINOI_TOWN_COLOURS = {"O": "ink", "B": "blue", "C": "cyan", "S": "skin", "M": "wood", "W": "grey_lt"}


def build_sinoi_town():
    for f, rows in enumerate([SINOI_TOWN, SINOI_TOWN[:10] + SINOI_TOWN_STEP]):
        img = new(12, 12)
        for y, row in enumerate(rows):
            for x, c in enumerate(row):
                if c != ".":
                    put(img, x, y, SINOI_TOWN_COLOURS[c])
        save(img, os.path.join(OUT, "characters", "sinoi_town_%d.png" % f))


# --- Forway's scientist (issue #721) -----------------------------------------------------
# Deovandski: "Go with Luny lookalike" (the World Lore's Luny, born in Forway and trained as a
# court scientist): her shape, long dark hair and a laced bodice, but not her, in Forway's black
# like the tailors (#658, REGION_CLOTH). 48 x 48, two frames: she holds a vial up to the light and
# it turns from green to blue. At her table: a lens and a fish.

def scientist_frame(f):
    main, dark, light = REGION_CLOTH["forway"]
    img = new(48, 48)
    poly(img, [(15, 44), (33, 44), (30, 22), (18, 22)], main)       # the long coat
    rect(img, 21, 22, 27, 30, "white")                              # the blouse
    for y in (24, 26, 28):
        line(img, 22, y, 26, y + 1, dark)                           # the laced bodice
    ellipse(img, 24, 14, 6.5, 8, "ink")                             # long dark hair
    rect(img, 18, 14, 30, 26, "ink")
    ellipse(img, 24, 15, 4.5, 5.5, "skin")
    put(img, 22, 15, "ink"); put(img, 26, 15, "ink")
    line(img, 23, 18, 25, 18, "pink")
    hx, hy = (36, 22) if f == 0 else (36, 20)
    line(img, 30, 27, hx, hy + 3, main); disc(img, hx, hy + 2, 1.5, "skin")
    rect(img, hx - 1, hy - 5, hx + 1, hy, "white")
    rect(img, hx - 1, hy - 3, hx + 1, hy, "green" if f == 0 else "cyan")
    rect(img, 4, 40, 44, 41, "wood"); rect(img, 6, 42, 8, 47, "wood_dk"); rect(img, 40, 42, 42, 47, "wood_dk")
    ellipse(img, 10, 37, 4, 2, "blue"); put(img, 7, 37, "ink")
    disc(img, 40, 36, 2.5, "cyan"); line(img, 42, 38, 44, 40, "wood_dk")
    return outline(img, "ink")


def build_scientist():
    out = os.path.join(OUT, "characters")
    for f in range(2):
        save(scientist_frame(f), os.path.join(out, "scientist_%d.png" % f))


def build_junk():
    with open(os.path.join(ROOT, "game", "data", "junk.json")) as f:
        items = json.load(f)["items"]
    out = os.path.join(OUT, "junk")
    icons = []
    for it in items:
        img = junk_icon(it["id"][len("junk_"):])
        icons.append(img)
        save(img, os.path.join(out, "%s_icon16.png" % it["id"]))
        save(scaled(img, 2), os.path.join(out, "%s_big32.png" % it["id"]))
    sheet = new(18 * len(icons), 18, RGB["navy_dk"])
    for i, img in enumerate(icons):
        sheet.alpha_composite(img, (18 * i + 1, 1))
    save(scaled(sheet, 4), os.path.join(DOCS, "junk.png"))


# --- Itanema's toys and Home (issue #729) ------------------------------------------------------
# Her gifts (game/data/itanema.json) as backpack pieces he can carry home:
# a carved wooden fish painted like the place's fish, or a rag doll in the
# place's clothes. Placeholder colours only; the illustrator's come first.

TOY_PAINT = {   # carved fish: the painted stripe, like the fish
    "carved_sanbi": "blue", "carved_karkoi": "orange", "carved_kasabodi": "teal_dk",
    "carved_hotasol": "yellow", "carved_zanfuku": "plum_dk", "carved_trutawa": "green",
    "carved_rakili": "pink",
}
TOY_DRESS = {   # rag doll: its clothes, like the place's
    "doll_sanbi": "blue_dk", "doll_tastyleaf": "wood_dk", "doll_triangle": "red",
    "doll_freeish": "white", "doll_tolerideme": "purple", "doll_blood": "green_dk",
    "doll_ganyrami": "tan", "doll_gandew": "gold", "doll_sundeath": "sand",
    "doll_forway": "pink_hot",
}


def toy_icon(gift):
    img = new(16, 16)
    if gift == "zico_gift":   # Zico's present for Itanema (issue #887): a wrapped toy
        rect(img, 2, 6, 13, 14, "red")
        rect(img, 2, 6, 13, 7, "red_dk")
        rect(img, 7, 6, 8, 14, "gold")                              # the ribbon down
        rect(img, 2, 10, 13, 10, "gold")                            # and across
        poly(img, [(7, 6), (3, 2), (4, 6)], "gold")                 # the bow
        poly(img, [(8, 6), (12, 2), (11, 6)], "gold")
        put(img, 7, 5, "yellow")
        return outline(img, "ink")
    if gift.startswith("carved_"):
        poly(img, [(2, 8), (6, 4), (11, 5), (11, 11), (6, 12)], "wood")
        poly(img, [(11, 8), (15, 4), (15, 12)], "wood_dk")          # the tail
        rect(img, 5, 7, 10, 8, TOY_PAINT.get(gift, "blue"))         # the painted stripe
        put(img, 4, 7, "ink")                                       # the eye
    else:
        disc(img, 8, 4, 2.6, "skin_lt")                             # the head
        rect(img, 6, 1, 10, 2, "wood_dk")                           # yarn hair
        put(img, 7, 4, "ink")
        put(img, 9, 4, "ink")
        poly(img, [(5, 7), (11, 7), (13, 14), (3, 14)], TOY_DRESS.get(gift, "blue"))   # the dress
        line(img, 4, 8, 2, 11, "skin_lt")                            # the arms
        line(img, 12, 8, 14, 11, "skin_lt")
        put(img, 6, 15, "skin_lt")
        put(img, 10, 15, "skin_lt")
    return outline(img, "ink")


def itanema_play(frame):
    """Home (issue #729): Itanema at 3 on the floor of their home in Sanbi,
    playing with a rag doll that hops up and down between the two frames."""
    w, h = 96, 72
    img = new(w, h)
    planks(img, 0, 0, w - 1, 47, "wood_dk", "ink", 12)              # the wall
    rect(img, 62, 8, 84, 26, "blue")                                # a window on the sea
    rect(img, 62, 20, 84, 26, "blue_dk")
    rect(img, 72, 8, 73, 26, "wood")
    rect(img, 62, 16, 84, 17, "wood")
    rect(img, 0, 48, w - 1, h - 1, "wood")                          # the floor
    for x in range(0, w, 8):
        line(img, x, 48, x, h - 1, "wood_dk")
    line(img, 0, 48, w - 1, 48, "ink")
    ellipse(img, 40, 64, 26, 5, "red_dk")                           # a little rug
    # Itanema sitting, her arms up to the doll.
    x, y = 36, 34
    rect(img, x - 5, y, x + 5, y + 12, "ink")                       # hair
    ellipse(img, x, y + 6, 4, 4, "skin_lt")
    rect(img, x - 4, y + 1, x + 4, y + 3, "ink")                    # bangs
    put(img, x - 2, y + 6, "wood_dk")
    put(img, x + 2, y + 6, "wood_dk")
    rect(img, x - 1, y + 8, x + 1, y + 8, "pink")                   # a smile
    rect(img, x - 6, y + 11, x + 6, y + 24, "blue")                 # her dress
    rect(img, x - 6, y + 11, x + 6, y + 11, "blue_dk")
    lift = 3 if frame else 0
    line(img, x + 5, y + 14, x + 12, y + 10 - lift, "skin_lt")      # her arm up to the doll
    doll = toy_icon("doll_sanbi")
    img.alpha_composite(doll, (x + 9, y - 2 - lift))
    return outline(img, "ink")


# --- The intro quest line (issue #887) ------------------------------------------------------------
# Zico Sanbi Half-Cruro, from his character sheet (HusbandOutWorld Legacy/
# Behind The Scenes/Illustrations/Characters/Zico Sanbi Half-Cruro.png): a
# dark olive Cruro, a spiky green crest under a pointed olive cap, yellow
# eyes, a cream robe laced at the neck, a gold chain, a black belt, a tail,
# and his brown notebook, which he waves to say hi (Characters.md: "He waves
# his notebook around to call attention").

def draw_zico(wave=0, jaw=False):
    img = new(64, 64)
    # The tail, out behind him to the right.
    for k in range(14):
        x, y = 38 + k, 50 + round(k * 0.6)
        rect(img, x, y, x, y + max(1, 3 - k // 5), "cruro")
    # Legs and clawed feet under the robe.
    for x0 in (26, 34):
        rect(img, x0, 50, x0 + 4, 59, "cruro")
        put(img, x0 + 1, 54, "cruro_dk")
        rect(img, x0 - 1, 60, x0 + 5, 61, "cruro_dk")
        for t in range(3):
            put(img, x0 + t * 2, 62, "cruro_dk")
    # The robe: cream, wider at the hem, laced at the neck.
    poly(img, [(24, 30), (40, 30), (44, 52), (20, 52)], "sand")
    line(img, 21, 51, 43, 51, "tan")
    line(img, 31, 31, 33, 35, "ink")                                 # the lacing
    line(img, 33, 31, 31, 35, "ink")
    rect(img, 23, 41, 41, 42, "ink")                                 # the black belt
    rect(img, 31, 42, 32, 47, "ink")                                 # its hanging end
    # The gold chain round his neck.
    for x, y in ((25, 30), (25, 32), (26, 34), (28, 36), (30, 37), (34, 37), (36, 36), (38, 34), (39, 32), (39, 30)):
        put(img, x, y, "gold")
    # The left arm down, holding the robe's side.
    rect(img, 20, 32, 22, 42, "sand")
    rect(img, 20, 43, 22, 45, "cruro")
    # The right arm up, waving his notebook (it swings with `wave`).
    hx, hy = [(46, 10), (49, 12), (46, 10), (43, 12)][wave % 4]
    for d in range(3):
        line(img, 41 + d, 32, hx + d - 1, hy + 8, "sand")
    rect(img, hx - 1, hy + 6, hx + 2, hy + 8, "cruro")             # the hand
    rect(img, hx - 3, hy - 2, hx + 4, hy + 6, "rust")               # the notebook
    rect(img, hx - 3, hy - 2, hx - 2, hy + 6, "wood_dk")            # its spine
    for k in range(3):
        line(img, hx - 1, hy + k * 2, hx + 2 - (k + wave) % 2, hy + k * 2, "wood_dk")   # his scribbles
    # The throat, and the head seen from the front.
    rect(img, 29, 26, 35, 30, "cruro_lt")
    rect(img, 24, 12, 40, 26, "cruro")
    rect(img, 25, 26, 39, 28, "cruro")                               # the wide snout
    put(img, 24, 12, "ink"); put(img, 40, 12, "ink")
    rect(img, 30, 22, 31, 22, "cruro_dk"); rect(img, 33, 22, 34, 22, "cruro_dk")   # the nostrils
    for (x, y) in ((26, 14), (37, 17), (27, 20)):
        put(img, x, y, "cruro_dk")                                   # scale scratches
    # Yellow eyes with a slit.
    for ex in (27, 35):
        rect(img, ex, 17, ex + 2, 18, "cruro_eye")
        put(img, ex + 1, 17, "ink"); put(img, ex + 1, 18, "ink")
    # The mouth: a jagged grin, or open for a grunt.
    if jaw:
        rect(img, 27, 25, 37, 27, "plum_dk")
        for x in range(28, 37, 2):
            put(img, x, 25, "white")
    else:
        for x in range(26, 38):
            put(img, x, 25 + (x % 2), "ink")
    # The crest: green spikes up and swept to his right, then the pointed cap.
    for k, (x, h) in enumerate([(28, 7), (31, 11), (34, 10), (38, 9), (41, 7), (43, 5)]):
        for j in range(h):
            w = max(1, (j * 3) // h + 1)
            yy = 11 - h + j
            rect(img, x + j // 3 - w // 2, yy, x + j // 3 + w // 2, yy, "crest" if k % 2 else "crest_dk")
    poly(img, [(25, 12), (32, 2), (39, 12)], "pine")                  # the cap
    line(img, 32, 4, 32, 11, "crest")
    put(img, 32, 2, "orange")                                        # its little bead
    return outline(img, "ink")


def draw_kiko(stroke=0, blink=False):
    """Kiko, who started the Half-Cruro guild (World Lore, Characters.md): dark
    grey-green scales, spiky green hair, golden eyes and a red robe with a dark
    flower pattern. He sits and writes, furiously."""
    img = new(64, 64)
    # The tail on the floor, out behind him to the left.
    for k in range(13):
        x, y = 20 - k, 54 + round(k * 0.4)
        rect(img, x, y, x, y + max(1, 3 - k // 5), "cruro_dk")
    # The crate he sits on, and his feet.
    rect(img, 22, 52, 42, 61, "wood")
    line(img, 22, 56, 42, 56, "wood_dk")
    for x0 in (25, 35):
        rect(img, x0, 54, x0 + 4, 60, "cruro_dk")
        rect(img, x0 - 1, 60, x0 + 5, 62, "cruro_dk")
    # The robe over his knees, its flowers, black collar, belt and hem.
    poly(img, [(23, 33), (41, 33), (45, 55), (19, 55)], "red_dk")
    for x, y in ((25, 37), (28, 44), (22, 50), (38, 38), (41, 47), (30, 52), (37, 52), (34, 36)):
        put(img, x, y, "plum_dk"); put(img, x + 1, y + 1, "plum_dk"); put(img, x - 1, y + 1, "plum_dk")
    line(img, 19, 55, 45, 55, "ink")
    line(img, 24, 32, 32, 40, "ink"); line(img, 40, 32, 32, 40, "ink")   # the collar
    line(img, 23, 32, 31, 40, "ink"); line(img, 41, 32, 33, 40, "ink")
    for x in (25, 27, 28, 30):
        put(img, x, 40, "white")                                     # the Vraki writing on his chest
    # The book on his knees, held in his left hand.
    rect(img, 24, 45, 40, 52, "wood_dk")
    rect(img, 25, 45, 31, 51, "white")
    rect(img, 33, 45, 39, 51, "white")
    for k in range(3):
        line(img, 26, 46 + k * 2, 30 - k % 2, 46 + k * 2, "grey")
    for k in range(min(stroke, 3)):
        line(img, 34, 46 + k * 2, 38 - k % 2, 46 + k * 2, "grey")
    for d in range(3):
        line(img, 22 + d, 35, 20 + d, 45, "red_dk")
    rect(img, 21, 46, 24, 48, "cruro_dk")
    # The right hand and its feather, back and forth over the page.
    hx, hy = [(36, 46), (39, 46), (35, 48), (38, 50)][stroke % 4]
    for d in range(3):
        line(img, 41 + d, 35, hx + 4 + d, hy - 1, "red_dk")
    rect(img, hx, hy - 1, hx + 3, hy + 1, "cruro_dk")
    line(img, hx, hy + 1, hx + 5, hy - 9, "white")
    line(img, hx + 4, hy - 5, hx + 6, hy - 9, "grey_lt")
    # The head, bent over the book.
    rect(img, 29, 29, 35, 33, "cruro_lt")
    rect(img, 24, 17, 40, 30, "cruro_dk")
    rect(img, 25, 18, 39, 27, "cruro")
    rect(img, 26, 30, 38, 31, "cruro_dk")
    put(img, 24, 17, "ink"); put(img, 40, 17, "ink")
    put(img, 31, 26, "ink"); put(img, 34, 26, "ink")
    for ex in (27, 35):
        if blink:
            line(img, ex, 23, ex + 2, 23, "ink")
        else:
            rect(img, ex, 22, ex + 2, 23, "cruro_eye")
            put(img, ex + 1, 23, "ink")
        line(img, ex, 21, ex + 2, 21, "cruro_dk")
    for x in range(26, 39):
        put(img, x, 28 + (x % 2), "ink")
    # The spikes: tall in the middle, then swept down behind.
    for k, (x, h) in enumerate([(26, 6), (29, 11), (32, 14), (35, 11), (39, 9), (42, 7), (43, 4)]):
        for j in range(h):
            w = max(1, (j * 3) // h + 1)
            yy = 17 - h + j + (k - 4 if k > 4 else 0) * 3
            rect(img, x + j // 4 - w // 2, yy, x + j // 4 + w // 2, yy, "crest" if k % 2 else "crest_dk")
    return outline(img, "ink")


def build_guild():
    write = [draw_kiko(s, b) for s, b in [(0, False), (1, False), (2, False), (3, False), (1, False), (2, True), (3, False)]]
    write_sheet(os.path.join(OUT, "characters", "kiko.png"), [("write", write, [110, 110, 110, 110, 110, 140, 160])])
    sheet = new(64 * 4, 72, RGB["navy_dk"])
    for i in range(3):
        sheet.alpha_composite(write[i], (64 * i, 4))
    sheet.alpha_composite(draw_zico(), (64 * 3, 4))
    save(scaled(sheet, 3), os.path.join(DOCS, "kiko.png"))


def itanema_cake(frame):
    """Home (issue #887): Itanema at 3 dreams of a Finger Cake and tugs at
    Sinoi's hand to go and get her some."""
    w, h = 96, 72
    img = new(w, h)
    planks(img, 0, 0, w - 1, 47, "wood_dk", "ink", 12)               # the wall, as when she plays
    rect(img, 6, 8, 28, 26, "blue")                                  # the window on the sea
    rect(img, 6, 20, 28, 26, "blue_dk")
    rect(img, 16, 8, 17, 26, "wood")
    rect(img, 6, 16, 28, 17, "wood")
    rect(img, 0, 48, w - 1, h - 1, "wood")                           # the floor
    for x in range(0, w, 8):
        line(img, x, 48, x, h - 1, "wood_dk")
    line(img, 0, 48, w - 1, 48, "ink")
    tug = frame % 2
    # Sinoi standing on the right, leaning a little as she pulls.
    sx = 66 - tug
    rect(img, sx - 3, 52, sx - 1, 66, "blue_dk"); rect(img, sx + 1, 52, sx + 3, 66, "blue_dk")   # legs
    rect(img, sx - 4, 67, sx - 1, 68, "ink"); rect(img, sx + 1, 67, sx + 4, 68, "ink")           # shoes
    rect(img, sx - 5, 33, sx + 5, 52, "blue_dk")                     # the overalls
    for y in range(34, 52, 2):
        for x in range(sx - 4 + (y // 2) % 2, sx + 5, 2):
            put(img, x, y, "blue")
    rect(img, sx - 4, 22, sx + 4, 32, "skin_lt")                     # his head
    rect(img, sx - 4, 30, sx + 4, 32, "skin")
    rect(img, sx - 4, 20, sx + 2, 21, "grey_lt")                     # grey hair
    rect(img, sx + 3, 22, sx + 4, 26, "grey_lt")
    put(img, sx - 2, 26, "ink")                                      # looking down at her
    put(img, sx - 4, 28, "wood_dk")
    line(img, sx - 5, 29, sx - 7, 30, "wood")                        # his Steen
    # His arm down to her, his hand in hers.
    hand = (sx - 9, 44 + tug)
    for d in (0, 1):
        line(img, sx - 5, 35 + d, hand[0], hand[1] + d, "skin_lt")
    # Itanema, leaning back as she pulls.
    ix, iy = 44 - tug, 46
    rect(img, ix - 4, iy, ix + 4, iy + 9, "ink")                    # black hair
    ellipse(img, ix, iy + 5, 3, 3, "skin_lt")
    rect(img, ix - 3, iy + 1, ix + 3, iy + 2, "ink")                 # straight bangs
    put(img, ix - 1, iy + 5, "wood_dk"); put(img, ix + 2, iy + 5, "wood_dk")
    put(img, ix, iy + 7, "pink")                                     # an O of a mouth: please!
    rect(img, ix - 5, iy + 9, ix + 4, iy + 18, "blue")               # her dress
    rect(img, ix - 3, iy + 19, ix - 2, iy + 22, "skin_lt"); rect(img, ix + 1, iy + 19, ix + 2, iy + 22, "skin_lt")
    for d in (0, 1):
        line(img, ix + 3, iy + 11 + d, hand[0], hand[1] + d, "skin_lt")   # both hands on his
    # Her thought: a bubble with a Finger Cake in it, bobbing.
    by = 14 + (frame // 2) % 2
    put(img, ix - 3, iy - 3, "white")
    rect(img, ix - 6, iy - 7, ix - 5, iy - 6, "white")
    ellipse(img, ix - 8, by + 8, 11, 9, "white")
    img.alpha_composite(food_icon("cake"), (ix - 16, by))
    return outline(img, "ink")


def home_tank(kind):
    """Home (issue #951): what Sinoi keeps live fish in, 96 x 48, water where
    home.json's "water" says, the fish drawn over it by the game: a water
    barrel, a bigger barrel, then a glass tank and a bigger one."""
    w, h = 96, 48
    img = new(w, h)
    if kind in ("barrel", "big_barrel"):
        half = 22 if kind == "barrel" else 30
        for y in range(7, 45):                                      # the staves, bulging in the middle
            b = round(4 * ((y - 26) / 19.0) ** 2)
            line(img, 48 - half + b, y, 47 + half - b, y, "wood")
            for x in range(48 - half + 4, 47 + half, 6):
                if 48 - half + b < x < 47 + half - b:
                    put(img, x, y, "wood_dk")
        for y in (11, 26, 41):                                      # the hoops
            b = round(4 * ((y - 26) / 19.0) ** 2)
            line(img, 48 - half + b, y, 47 + half - b, y, "grey_dk")
        rect(img, 48 - half + 6, 13, 47 + half - 6, 39, "blue_dk")  # the water, seen through
        rect(img, 48 - half + 6, 13, 47 + half - 6, 15, "blue")
        b = round(4 * (19 / 19.0) ** 2)
        line(img, 48 - half + b, 6, 47 + half - b, 6, "wood_dk")    # the rim
    else:
        x0, x1, y0 = (10, 85, 8) if kind == "glass_tank" else (4, 91, 6)
        rect(img, x0, y0, x1, 44, "grey_lt")                        # the glass
        rect(img, x0 + 1, y0 + 2, x1 - 1, 42, "blue_dk")            # the water
        rect(img, x0 + 1, y0 + 2, x1 - 1, y0 + 3, "blue")
        rect(img, x0 + 1, 39, x1 - 1, 42, "tan")                    # sand
        for x in range(x0 + 6, x1 - 4, 11):                         # weed
            line(img, x, 38, x + 1, 32, "green")
        rect(img, x0 - 2, 44, x1 + 2, 46, "wood_dk")                # the stand
        line(img, x0 + 3, y0 + 4, x0 + 3, y0 + 9, "white")          # a glint
    return outline(img, "ink")


def home_shelf():
    """Home (issue #960): the treasure shelf, a plank on two brackets against
    the wall, 136 x 24, room for 8 things 16 wide from x = 4; the game draws
    them standing on it (their feet at y = 18)."""
    w, h = 136, 24
    img = new(w, h)
    rect(img, 1, 18, w - 2, 20, "wood")                             # the plank
    line(img, 1, 18, w - 2, 18, "tan")
    rect(img, 1, 21, w - 2, 21, "wood_dk")
    for x in (10, w - 12):                                          # the brackets
        rect(img, x, 21, x + 1, 23, "wood_dk")
        line(img, x + 2, 21, x + 2 + 1, 22, "wood_dk")
    return outline(img, "ink")


def build_home_tanks():
    with open(os.path.join(ROOT, "game", "data", "home.json")) as f:
        kinds = [t["id"] for t in json.load(f)["tanks"]]
    sheet = new(100 * len(kinds), 52, RGB["navy_dk"])
    for i, k in enumerate(kinds):
        img = home_tank(k)
        save(img, os.path.join(OUT, "home", "tank_%s.png" % k))
        sheet.alpha_composite(img, (100 * i + 2, 2))
    save(scaled(sheet, 3), os.path.join(DOCS, "home_tanks.png"))
    save(home_shelf(), os.path.join(OUT, "home", "shelf.png"))   # issue #960


def build_intro_line():
    hi = [draw_zico(wave=w, jaw=j) for w, j in [(0, False), (1, True), (2, False), (3, True)]]
    write_sheet(os.path.join(OUT, "characters", "zico.png"), [("hi", hi, [200, 200, 200, 200])])
    for f in range(4):
        save(itanema_cake(f), os.path.join(OUT, "home", "itanema_cake_%d.png" % f))
    sheet = new(64 * 4 + 96 * 2, 72, RGB["navy_dk"])
    for i, img in enumerate(hi):
        sheet.alpha_composite(img, (64 * i, 4))
    for f in range(2):
        sheet.alpha_composite(itanema_cake(f), (256 + 96 * f, 0))
    save(scaled(sheet, 3), os.path.join(DOCS, "intro_line.png"))


def build_toys():
    with open(os.path.join(ROOT, "game", "data", "itanema.json")) as f:
        gifts = [g["id"] for g in json.load(f)["gifts"]]
    out = os.path.join(OUT, "junk")
    icons = []
    for g in gifts:
        img = toy_icon(g)
        icons.append(img)
        save(img, os.path.join(out, "junk_toy_%s_icon16.png" % g))
        save(scaled(img, 2), os.path.join(out, "junk_toy_%s_big32.png" % g))
    sheet = new(18 * len(icons), 18, RGB["navy_dk"])
    for i, img in enumerate(icons):
        sheet.alpha_composite(img, (18 * i + 1, 1))
    save(scaled(sheet, 4), os.path.join(DOCS, "toys.png"))
    for f in range(2):
        save(itanema_play(f), os.path.join(OUT, "home", "itanema_play_%d.png" % f))


def build_grill():
    save(draw_grill_fish(), os.path.join(OUT, "land", "grill_fish.png"))


# --- Boats ----------------------------------------------------------------------------------------
# Each boat has a back layer (behind Sinoi: mast, sail, cabin) and a front layer
# (the hull, over his legs), and a stand point where his feet go. The
# waterline is the bottom row of the canvas; code bobs the boat.

def build_boats():
    boats = {}
    # Rowboat: 44 x 16. Starter boat: lakes, rivers, near the shore.
    back, front = new(44, 16), new(44, 16)
    poly(front, [(0, 7), (43, 6), (38, 15), (5, 15)], "wood")
    rect(front, 1, 7, 42, 8, "wood_dk")
    for x in range(6, 40, 6):
        line(front, x, 9, x, 14, "wood_dk")
    line(back, 30, 2, 41, 12, "wood_dk")  # an oar resting across
    rect(back, 39, 11, 42, 13, "wood")
    boats["rowboat"] = (back, outline(front, "ink"), (14, 12))
    # Sail skiff: 72 x 52. Bays and the coast.
    back, front = new(72, 52), new(72, 52)
    line(back, 44, 2, 44, 41, "wood_dk")
    line(back, 45, 2, 45, 41, "wood")
    poly(back, [(46, 4), (68, 38), (46, 38)], "sand")
    poly(back, [(46, 4), (52, 14), (46, 14)], "white")
    line(back, 46, 38, 68, 38, "wood_dk")
    poly(back, [(43, 6), (30, 36), (43, 36)], "grey_lt")
    outline(back, "ink")
    poly(front, [(0, 40), (71, 38), (64, 51), (6, 51)], "white")
    rect(front, 3, 43, 67, 44, "blue_dk")
    rect(front, 1, 40, 70, 41, "grey_lt")
    boats["skiff"] = (back, outline(front, "ink"), (18, 44))
    # Sanbi fishing boat: 104 x 60. Open sea and the islands.
    back, front = new(104, 60), new(104, 60)
    rect(back, 60, 26, 84, 45, "white")
    rect(back, 60, 24, 86, 26, "red_dk")
    rect(back, 64, 30, 69, 35, "cyan")
    rect(back, 74, 30, 79, 35, "cyan")
    line(back, 92, 4, 92, 45, "wood_dk")
    line(back, 92, 8, 101, 28, "grey")       # net boom
    for k in range(4):
        line(back, 95 + k * 2, 14 + k * 4, 101, 28, "grey_dk")
    rect(back, 58, 20, 62, 24, "grey_dk")     # chimney
    outline(back, "ink")
    poly(front, [(0, 44), (103, 42), (96, 59), (8, 59)], "blue_dk")
    rect(front, 1, 44, 102, 46, "white")
    rect(front, 4, 52, 98, 53, "blue")
    disc(front, 82, 49, 2, "gold")            # a Sanbi fish badge
    boats["sanbi_boat"] = (back, outline(front, "ink"), (18, 48))
    for name, (b, f, stand) in boats.items():
        save(b, os.path.join(OUT, "boats", "boat_%s_back.png" % name))
        save(f, os.path.join(OUT, "boats", "boat_%s_front.png" % name))
        with open(os.path.join(OUT, "boats", "boat_%s.json" % name), "w") as fh:
            json.dump({"stand": {"x": stand[0], "y": stand[1]}, "size": {"w": f.width, "h": f.height},
                       "about": "Sinoi's feet go at 'stand'; the bottom row is the waterline; back draws behind Sinoi, front over him."}, fh, indent=1)
            fh.write("\n")
    return boats


# --- Backgrounds --------------------------------------------------------------------------------

def ridge(img, base, top, color, seed, rough=0.5, x0=0, x1=None, peak=None):
    """A land silhouette from y `top` (highest) down to `base`, filled."""
    x1 = img.width - 1 if x1 is None else x1
    rng = random.Random(seed)
    n = 33
    hs = [rng.random() for _ in range(n)]
    for _ in range(2):
        hs = [(hs[max(i - 1, 0)] + hs[i] * 2 + hs[min(i + 1, n - 1)]) / 4 for i in range(n)]
    for x in range(x0, x1 + 1):
        t = (x - x0) / max(x1 - x0, 1) * (n - 1)
        i = min(int(t), n - 2)
        h = hs[i] + (hs[i + 1] - hs[i]) * (t - i)
        if peak:
            px, pw, ph = peak
            h += ph * max(0.0, 1 - abs(x - px) / pw)
        y = base - (base - top) * (h * rough + (1 - rough) * 0.5)
        line(img, x, y, x, base, color)


def trees(img, base, color, seed, x0=0, x1=None, size=(4, 8), gap=(2, 5)):
    x1 = img.width - 1 if x1 is None else x1
    rng = random.Random(seed)
    x = x0
    while x < x1:
        h = rng.randint(*size)
        poly(img, [(x, base), (x + h * 0.45, base - h), (x + h * 0.9, base)], color)
        x += rng.randint(*gap)


def clouds(img, seed, count, y0, y1, colors=("white", "grey_lt")):
    rng = random.Random(seed)
    for _ in range(count):
        cx, cy = rng.randint(0, img.width), rng.randint(y0, y1)
        w = rng.randint(14, 32)
        for k in range(4):
            disc(img, (cx + k * w / 4) % img.width, cy - rng.randint(0, 3), rng.randint(3, 6), colors[0])
        rect(img, cx, cy, cx + w, cy + 2, colors[1])


def water_frames(top, deep, mid, light, sparkle, seed, frames=4, calm=False, W=BG_W):
    """A seamless 4-frame loop: bands get darker with depth, wave dashes drift
    sideways (faster near Sinoi than on the horizon) and wrap at the edges."""
    rng = random.Random(seed)
    rows = []
    y = top + 1
    while y < H:
        depth = (y - top) / (H - top)
        rows.append((y, rng.randint(0, W), 2 + int(depth * 10), 6 + int(depth * 30)))
        y += 2 + int(depth * 9)
    out = []
    for f in range(frames):
        img = new(W, H)
        steps(img, top, H - 1, [light, mid, mid, deep, deep, deep])
        for y, off, length, spacing in rows:
            shift = int(f * spacing / frames * (0.5 if calm else 1))
            x = (off + shift) % spacing - spacing
            n = 0
            while x < W:
                for k in range(length):
                    put(img, (x + k) % W, y, sparkle if (k == length // 2 and (n + f // 2) % 4 == 0) else light)
                x += spacing + length * 2
                n += 1
        out.append(img)
    return out


def dock(img, x0, x1, top, posts=True):
    rect(img, x0, top, x1, top + 3, "wood")
    for x in range(x0, x1 + 1, 7):
        line(img, x, top, x, top + 3, "wood_dk")
    rect(img, x0, top + 4, x1, top + 4, "wood_dk")
    if posts:
        for x in range(x0 + 3, x1, 16):
            rect(img, x, top + 5, x + 2, top + 18, "wood_dk")
            put(img, x + 1, top + 18, "teal_dk")


def reeds(img, x0, x1, base, seed, color="green_dk", tip="tan"):
    rng = random.Random(seed)
    for x in range(x0, x1, 2):
        h = rng.randint(6, 16)
        lean = rng.choice((-1, 0, 1))
        line(img, x, base, x + lean, base - h, color)
        if rng.random() < 0.35:
            rect(img, x + lean, base - h - 2, x + lean, base - h, tip)


def houses(img, base, seed, x0, x1, wall="sand", roof="rust", tall=(5, 10)):
    rng = random.Random(seed)
    x = x0
    while x < x1:
        w, h = rng.randint(5, 9), rng.randint(*tall)
        rect(img, x, base - h, x + w, base, wall)
        poly(img, [(x - 1, base - h), (x + w / 2, base - h - 4), (x + w + 1, base - h)], roof)
        if rng.random() < 0.5:
            put(img, x + 2, base - h + 3, "navy_dk")
        x += w + rng.randint(1, 3)


def tower(img, x, base, h, color="grey_lt", cap="red_dk", smoke=True):
    rect(img, x, base - h, x + 3, base, color)
    rect(img, x - 1, base - h - 2, x + 4, base - h, cap)
    if smoke:
        for k in range(3):
            put(img, x + 2 + k, base - h - 4 - k * 2, "grey_lt")


SPOTS = {}


def spot(name, about, vantage):
    def wrap(fn):
        SPOTS[name] = (fn, about, vantage)
        return fn
    return wrap


@spot("sanbi_docks", "Sanbi's docks on a morning: the city and its towers across the bay, fish drying on a rack.", "shore")
def bg_sanbi_docks():
    L = {k: new(BG_W, H) for k in ("sky", "clouds", "far", "near", "fg")}
    bands(L["sky"], 0, HORIZON, ["blue_dk", "blue", "pink_lt", "tan"])
    disc(L["sky"], X + 140, HORIZON - 14, 9, "yellow")
    clouds(L["clouds"], 3, 12, 20, 80, ("white", "pink_lt"))
    ridge(L["far"], HORIZON, HORIZON - 16, "green_dk", 5, x0=X + 60)
    houses(L["far"], HORIZON, 6, X + 70, BG_W - 8)          # the city runs on to the right
    tower(L["far"], X + 96, HORIZON - 6, 18)
    tower(L["far"], X + 150, HORIZON - 5, 14)
    tower(L["far"], X + 214, HORIZON - 7, 16)
    disc(L["far"], X + 124, HORIZON - 8, 4, "cyan")  # the Sanbi Fish Fountain, far off
    dock(L["near"], 0, X + 72, STAND)                  # the dock comes in from the left
    rect(L["near"], X + 48, STAND - 13, X + 49, STAND, "wood_dk")    # drying rack
    rect(L["near"], X + 64, STAND - 13, X + 65, STAND, "wood_dk")
    line(L["near"], X + 48, STAND - 12, X + 65, STAND - 12, "wood_dk")
    for k in range(4):
        rect(L["near"], X + 51 + k * 3, STAND - 11, X + 52 + k * 3, STAND - 7, "grey")
    rect(L["fg"], X + 70, STAND - 4, X + 73, STAND + 22, "wood_dk")   # a post in front
    rect(L["fg"], X - 40, STAND - 6, X - 37, STAND + 22, "wood_dk")   # and one further along the dock
    water = water_frames(HORIZON, "navy_dk", "blue_dk", "blue", "white", 9)
    return L, water, {"stand_x": 36, "vantage": "shore"}


@spot("sanbi_bay", "Out in Sanbi's bay by boat: the Triangle peninsula and a coast tower on the horizon.", "boat")
def bg_sanbi_bay():
    L = {k: new(BG_W, H) for k in ("sky", "clouds", "far", "near", "fg")}
    bands(L["sky"], 0, HORIZON, ["blue_dk", "blue", "cyan", "grey_lt"])
    clouds(L["clouds"], 11, 10, 15, 70)
    ridge(L["far"], HORIZON, HORIZON - 10, "pine", 12, x0=X + 110)
    for k, x in enumerate((X + 122, X + 140, X + 158)):
        poly(L["far"], [(x, HORIZON - 4), (x + 5, HORIZON - 12 - k * 2), (x + 10, HORIZON - 4)], "grey_dk")
    tower(L["far"], X + 170, HORIZON - 8, 12)
    ridge(L["far"], HORIZON, HORIZON - 5, "grey_dk", 13, x0=0, x1=X + 50)
    water = water_frames(HORIZON, "navy_dk", "blue_dk", "blue", "white", 14)
    return L, water, {"stand_x": 44, "vantage": "boat"}


@spot("deltacross", "Deltacross: a calm river delta between two villages, forest behind, reeds on the bank.", "shore")
def bg_deltacross():
    L = {k: new(BG_W, H) for k in ("sky", "clouds", "far", "near", "fg")}
    bands(L["sky"], 0, HORIZON, ["blue", "cyan", "grey_lt", "sand"])
    clouds(L["clouds"], 21, 9, 18, 60)
    ridge(L["far"], HORIZON, HORIZON - 14, "pine", 22)
    trees(L["far"], HORIZON, "teal_dk", 23, size=(6, 12))
    for x in (X + 30, X + 132):
        houses(L["far"], HORIZON + 2, x, x, x + 22, wall="wood", roof="wood_dk", tall=(4, 6))
    poly(L["near"], [(0, STAND - 2), (X + 64, STAND), (X + 58, STAND + 8), (0, STAND + 10)], "green_dk")
    rect(L["near"], 0, STAND - 2, X + 62, STAND, "green")
    reeds(L["fg"], 0, X + 26, STAND + 6, 24)
    reeds(L["fg"], X + 150, BG_W, STAND + 18, 25)
    water = water_frames(HORIZON, "navy_dk", "teal_dk", "grey_dk", "grey_lt", 26, calm=True)
    return L, water, {"stand_x": 36, "vantage": "shore"}


@spot("flatland_lake", "Lukewarm Lake, by Flatland, home of the Fihi: deep cold water under Fuhrair's snowy peaks.", "boat")
def bg_flatland_lake():
    L = {k: new(BG_W, H) for k in ("sky", "clouds", "far", "near", "fg")}
    bands(L["sky"], 0, HORIZON, ["navy", "blue_dk", "blue", "grey_lt"])
    clouds(L["clouds"], 31, 7, 10, 40)
    ridge(L["far"], HORIZON, HORIZON - 52, "grey_dk", 32, rough=0.8, peak=(X + 50, 40, 0.6))
    for x in range(BG_W):
        for y in range(HORIZON - 60, HORIZON - 30):
            if L["far"].getpixel((x, y))[3] and (y < HORIZON - 40 or (x * 7 + y) % 5 == 0):
                put(L["far"], x, y, "white")
    ridge(L["far"], HORIZON, HORIZON - 12, "pine", 33)
    trees(L["far"], HORIZON, "teal_dk", 34, size=(5, 9))
    water = water_frames(HORIZON, "navy_dk", "navy", "blue_dk", "grey_lt", 35, calm=True)
    return L, water, {"stand_x": 44, "vantage": "boat"}


@spot("endlessfog", "Endlessfog island from the sea: warm, wet, always misty; Endlessboil steams on the mountain.", "boat")
def bg_endlessfog():
    L = {k: new(BG_W, H) for k in ("sky", "clouds", "far", "near", "fg")}
    bands(L["sky"], 0, HORIZON, ["grey_dk", "grey", "grey_lt", "grey_lt"])
    ridge(L["far"], HORIZON, HORIZON - 40, "green_dk", 41, rough=0.6, x0=X + 70, peak=(X + 130, 30, 0.5))
    trees(L["far"], HORIZON, "pine", 42, x0=X + 70, size=(4, 8))
    for k in range(5):
        disc(L["far"], X + 127 + (k % 2) * 3, HORIZON - 50 - k * 7, 3 + k, "white")   # steam off the boiling lake
    # The fog is its own layer (code drifts it like the clouds): low banks
    # across the island and the water.
    rng = random.Random(43)
    for k in range(16):
        y = rng.randint(HORIZON - 26, HORIZON + 6)
        x = rng.randint(0, BG_W)
        w = rng.randint(30, 60)
        for j in range(0, w, 6):
            disc(L["clouds"], (x + j) % BG_W, y, rng.randint(3, 5), "white")
    water = water_frames(HORIZON, "teal_dk", "grey_dk", "grey", "grey_lt", 44, calm=True)
    return L, water, {"stand_x": 44, "vantage": "boat"}


# --- A background for every fishing place (issue #838) ---------------------------------------
# Deovandski, 2026-12-16: "placeholder first. That way it makes it easier for
# MorningSaph to tweak later. Try to keep it as lore accurate as possible."
# Each place's landmarks are the ones the World Lore's world map draws there
# (World Map (No Names).png), with Deo's own words for Tastyleaf, Old Fuhrair,
# Waterfall and Endlessboil (docs/art/backgrounds-proposal.md). A place with a
# shore and a sea has two: the shore one from its dock or bank, the sea one
# from a boat, the land farther off. Landmarks sit in the phone's column
# (X + 80 to X + 175), right of where Sinoi stands.

def new_layers():
    return {k: new(BG_W, H) for k in ("sky", "clouds", "far", "near", "fg")}


def blob_trees(img, base, seed, x0, x1, colors=("pink", "pink_lt", "purple"), r=(4, 7), gap=(4, 8), trunk="wood_dk"):
    """Round-topped trees (the map's pink Wood People forests and the like)."""
    rng = random.Random(seed)
    x = x0
    while x < x1:
        rr = rng.randint(*r)
        rect(img, x, base - rr, x + 1, base, trunk)
        cy = base - rr - rr // 2
        disc(img, x, cy, rr, colors[0])
        disc(img, x - rr // 2, cy + 1, rr * 0.6, colors[2 % len(colors)])
        disc(img, x + 1, cy - 1, rr * 0.5, colors[1 % len(colors)])
        x += rng.randint(*gap)


def lighthouse(img, x, base, h):
    """The map's lighthouses: a dark round tower, green and blue streaks, a cyan lamp."""
    rect(img, x, base - h, x + 5, base, "grey_dk")
    rect(img, x, base - h, x, base, "navy_dk")
    line(img, x + 1, base - h + 6, x + 1, base - 2, "green_dk")
    line(img, x + 4, base - h + 6, x + 4, base - 2, "blue_dk")
    for y in range(base - h + 8, base, 6):
        line(img, x, y, x + 5, y, "navy_dk")
    rect(img, x - 1, base - h - 5, x + 6, base - h - 1, "cyan")
    rect(img, x + 1, base - h - 4, x + 4, base - h - 2, "white")
    rect(img, x - 1, base - h - 7, x + 6, base - h - 6, "ink")
    put(img, x + 2, base - h - 8, "ink")
    put(img, x + 3, base - h - 8, "ink")


def rainbow_pyramid(img, cx, base, w):
    """Triangle's pyramid: a triangle of four triangles, as on the map."""
    h = w * 0.85
    top, l, r = (cx, base - h), (cx - w / 2, base), (cx + w / 2, base)
    ml, mr, mb = ((top[0] + l[0]) / 2, (top[1] + l[1]) / 2), ((top[0] + r[0]) / 2, (top[1] + r[1]) / 2), (cx, base)
    poly(img, [top, mr, ml], "red")
    poly(img, [ml, mb, l], "gold")
    poly(img, [mr, r, mb], "blue")
    poly(img, [ml, mr, mb], "green")
    line(img, l[0], l[1], top[0], top[1], "ink")
    line(img, r[0], r[1], top[0], top[1], "ink")
    line(img, l[0], l[1], r[0], r[1], "ink")


def forway_spire(img, cx, base, h):
    """Forway: the dark spire in its round plaza, coloured by the four kingdoms."""
    ellipse(img, cx, base - 1, 22, 4, "grey_lt")
    for k, c in enumerate(("red_dk", "green_dk", "blue_dk", "gold")):
        rect(img, cx - 20 + k * 10, base - 2, cx - 13 + k * 10, base, c)
    for y in range(int(base - h), base - 1):
        t = (y - (base - h)) / h
        half = 1 + t * 5
        line(img, cx - half, y, cx + half, y, "navy_dk" if (y // 5) % 2 else "plum_dk")
    rect(img, cx - 1, base - h - 4, cx + 1, base - h, "ink")
    put(img, cx, base - h - 6, "ink")
    for y in range(int(base - h + 8), base - 3, 7):
        put(img, cx, y, "cyan")


def wood_houses(img, base, seed, x0, x1, smoke=True):
    """Freeish's wooden houses with smoking chimneys."""
    rng = random.Random(seed)
    x = x0
    while x < x1:
        w, h = rng.randint(6, 9), rng.randint(5, 8)
        rect(img, x, base - h, x + w, base, "wood")
        line(img, x, base - h // 2, x + w, base - h // 2, "wood_dk")
        poly(img, [(x - 1, base - h), (x + w / 2, base - h - 4), (x + w + 1, base - h)], "wood_dk")
        rect(img, x + w - 2, base - h - 5, x + w - 1, base - h - 2, "grey_dk")
        if smoke:
            for k in range(3):
                put(img, x + w - 1 + k, base - h - 7 - k * 2, "grey_lt")
        put(img, x + 2, base - h + 3, "gold")
        x += w + rng.randint(3, 7)


def dunes(img, base, top, seed, x0=0, x1=None, color="tan", shade="orange_dk"):
    ridge(img, base, top, color, seed, rough=0.7, x0=x0, x1=x1)
    rng = random.Random(seed + 1)
    for _ in range(6):
        x = rng.randint(x0, (x1 or img.width - 1))
        y = rng.randint(top + 3, base - 2)
        if img.getpixel((min(x, img.width - 1), y))[3]:
            line(img, x, y, x + rng.randint(5, 12), y + 1, shade)


def snow_ridge(img, base, top, seed, x0=0, x1=None, peak=None):
    """A mountain ridge, grey rock with snow down its upper half."""
    ridge(img, base, top, "grey_dk", seed, rough=0.8, x0=x0, x1=x1, peak=peak)
    px = img.load()
    line_y = top + (base - top) * 0.45
    for x in range(x0, (x1 if x1 is not None else img.width - 1) + 1):
        edge = line_y + 3 * math.sin(x * 0.4) + 2 * math.sin(x * 0.13)
        for y in range(max(top - 40, 0), base):
            if px[x, y][3] and px[x, y][:3] == RGB["grey_dk"][:3] and y < edge:
                put(img, x, y, "grey_lt" if y >= edge - 1 else "white")


def pagoda(img, cx, base, floors=4):
    """Sundeath's tiered tower, as on the map."""
    y = base
    for k in range(floors):
        w = 8 - k
        rect(img, cx - w, y - 6, cx + w, y, "sand")
        rect(img, cx - w + 2, y - 4, cx - w + 3, y - 2, "wood_dk")
        rect(img, cx + w - 3, y - 4, cx + w - 2, y - 2, "wood_dk")
        rect(img, cx - w - 2, y - 7, cx + w + 2, y - 6, "wood_dk")
        y -= 7
    poly(img, [(cx - 3, y), (cx, y - 4), (cx + 3, y)], "wood_dk")


def stone_dome(img, cx, base, r):
    """Blood's round stone fort."""
    rect(img, cx - r, base - r // 2, cx + r, base, "grey")
    ellipse(img, cx, base - r // 2, r, r * 0.7, "grey")
    ellipse(img, cx, base - r // 2 - 1, r - 2, r * 0.7 - 2, "grey_lt")
    for x in range(cx - r + 2, cx + r - 1, 4):
        rect(img, x, base - r // 2 + 1, x + 1, base - r // 2 + 3, "navy_dk")
    disc(img, cx, base - r - 2, 2, "grey_dk")


def mud_huts(img, base, seed, x0, x1):
    """The Cruros' huts in the swamp: tall rounded mud huts with pink tops."""
    rng = random.Random(seed)
    x = x0
    while x < x1:
        h = rng.randint(9, 14)
        rect(img, x, base - h, x + 6, base, "tan")
        ellipse(img, x + 3, base - h, 4, 2, "tan")
        line(img, x, base - h // 2, x + 6, base - h // 2, "orange_dk")
        rect(img, x + 2, base - 4, x + 4, base, "plum_dk")
        disc(img, x + 3, base - h - 2, 3, "pink")
        put(img, x + 2, base - h - 3, "pink_lt")
        x += rng.randint(14, 24)


def lily_pads(img, y0, y1, seed, count, x0=0, x1=None):
    rng = random.Random(seed)
    for _ in range(count):
        x, y = rng.randint(x0, x1 or img.width - 1), rng.randint(y0, y1)
        rect(img, x, y, x + rng.randint(2, 4), y, "green_dk")
        if rng.random() < 0.3:
            put(img, x + 1, y - 1, "pink_lt")


def big_winga(img, cx, base):
    """Wingarest's great winged statue, pink, as the map draws it."""
    rect(img, cx - 2, base - 18, cx + 2, base, "pink")
    poly(img, [(cx - 2, base - 16), (cx - 16, base - 24), (cx - 13, base - 10)], "pink_lt")
    poly(img, [(cx + 2, base - 16), (cx + 16, base - 24), (cx + 13, base - 10)], "pink_lt")
    for k in range(3):
        line(img, cx - 4 - k * 4, base - 17 - k, cx - 6 - k * 3, base - 12, "pink")
        line(img, cx + 4 + k * 4, base - 17 - k, cx + 6 + k * 3, base - 12, "pink")
    disc(img, cx, base - 21, 3, "pink")
    put(img, cx - 1, base - 22, "ink")
    put(img, cx + 1, base - 22, "ink")


def stone_figures(img, base, x0, count):
    for k in range(count):
        x = x0 + k * 6
        rect(img, x, base - 8, x + 3, base, "grey_dk")
        disc(img, x + 1.5, base - 9, 2, "grey_dk")
        put(img, x + 1, base - 9, "ink")


def three_figures(img, cx, base):
    """Tolerideme's island statue: three pink figures."""
    ellipse(img, cx, base, 22, 4, "green_dk")
    ellipse(img, cx, base - 1, 20, 3, "green")
    for k, dx in enumerate((-11, 0, 11)):
        h = 16 if k == 1 else 13
        ellipse(img, cx + dx, base - h // 2 - 1, 5, h // 2, "pink")
        line(img, cx + dx - 3, base - h // 2, cx + dx - 3, base - 2, "purple")
        disc(img, cx + dx, base - h - 4, 4, "pink_lt")
        put(img, cx + dx - 1, base - h - 4, "plum_dk")
        put(img, cx + dx + 1, base - h - 4, "plum_dk")
    rect(img, cx - 5, base - 25, cx + 5, base - 23, "purple")   # the middle one's hat
    outline(img, "ink")


def bee_statue(img, cx, base):
    """Sweetlake's island and its giant Sweet Sting, as on the map."""
    ellipse(img, cx, base, 20, 3, "green_dk")
    trees(img, base, "pine", 7, x0=cx - 18, x1=cx + 12, size=(6, 11))
    ellipse(img, cx, base - 12, 9, 4, "gold")
    for k in range(3):
        line(img, cx - 5 + k * 4, base - 15, cx - 5 + k * 4, base - 9, "ink")
    disc(img, cx - 10, base - 12, 3, "ink")
    ellipse(img, cx - 2, base - 19, 6, 3, "white")
    ellipse(img, cx + 4, base - 18, 5, 2, "grey_lt")
    put(img, cx + 9, base - 12, "ink")
    put(img, cx + 10, base - 12, "ink")


def fire_temple(img, cx, base):
    """Ganyrami's temple, with its fire on top, as on the map."""
    rect(img, cx - 10, base - 10, cx + 10, base, "wood")
    rect(img, cx - 7, base - 16, cx + 7, base - 10, "wood_dk")
    poly(img, [(cx - 13, base - 10), (cx, base - 14), (cx + 13, base - 10)], "rust")
    poly(img, [(cx - 9, base - 16), (cx, base - 21), (cx + 9, base - 16)], "rust")
    for x in range(cx - 8, cx + 9, 4):
        rect(img, x, base - 7, x + 1, base, "wood_dk")
    disc(img, cx, base - 24, 3, "orange")
    disc(img, cx, base - 25, 2, "gold")
    put(img, cx, base - 28, "yellow")


def mill_house(img, x, base, w=12, h=9):
    """Waterfall's mills: white walls, red roofs, a wheel on the side."""
    rect(img, x, base - h, x + w, base, "white")
    line(img, x, base - h + 3, x + w, base - h + 3, "wood_dk")
    poly(img, [(x - 2, base - h), (x + w / 2, base - h - 5), (x + w + 2, base - h)], "red_dk")
    put(img, x + 3, base - h + 5, "navy_dk")
    put(img, x + w - 3, base - h + 5, "navy_dk")
    disc(img, x + w + 2, base - 3, 3, "wood_dk")
    disc(img, x + w + 2, base - 3, 1, "wood")


def mist(img, seed, count, y0, y1, x0=0, x1=None, r=(3, 6), color="white"):
    rng = random.Random(seed)
    for _ in range(count):
        disc(img, rng.randint(x0, x1 or img.width - 1), rng.randint(y0, y1), rng.randint(*r), color)


def bank(L, top_color="green", side="green_dk", reach=64):
    poly(L["near"], [(0, STAND - 2), (X + reach, STAND), (X + reach - 6, STAND + 8), (0, STAND + 10)], side)
    rect(L["near"], 0, STAND - 2, X + reach - 2, STAND, top_color)


def rocks(L, reach=60):
    poly(L["near"], [(0, STAND - 3), (X + reach - 10, STAND - 4), (X + reach, STAND + 2), (X + reach - 4, STAND + 10), (0, STAND + 12)], "grey_dk")
    rect(L["near"], 0, STAND - 3, X + reach - 10, STAND - 1, "grey")
    for x in range(8, X + reach - 12, 11):
        put(L["near"], x, STAND - 2, "grey_lt")


# -- Wave 1: the places Sinoi sees most --

def far_forway(L):
    bands(L["sky"], 0, HORIZON, ["blue_dk", "blue", "cyan", "grey_lt"])
    clouds(L["clouds"], 101, 10, 15, 70)
    ridge(L["far"], HORIZON, HORIZON - 9, "green", 102, rough=0.3)
    trees(L["far"], HORIZON, "pine", 103, x0=0, x1=X + 95, size=(6, 11))
    trees(L["far"], HORIZON, "pine", 104, x0=X + 160, size=(6, 11))
    forway_spire(L["far"], X + 128, HORIZON - 3, 56)


@spot("forway_docks", "Forway's docks on the sea to the south: the city's dark spire in its four-coloured plaza over the grass and pines.", "shore")
def bg_forway_docks():
    L = new_layers()
    far_forway(L)
    dock(L["near"], 0, X + 72, STAND)
    rect(L["near"], X + 10, STAND - 9, X + 15, STAND - 1, "wood")      # crates
    rect(L["near"], X + 16, STAND - 6, X + 20, STAND - 1, "wood_dk")
    rect(L["fg"], X + 70, STAND - 4, X + 73, STAND + 22, "wood_dk")
    water = water_frames(HORIZON, "navy_dk", "blue_dk", "blue", "white", 105)
    return L, water, {"stand_x": 36, "vantage": "shore"}


def tastyleaf_tree(img, cx, base, s=1.0):
    """The Tastyleaf Tree (Flora.md; the series' Flora/Tastyleaf.png): a huge
    cyan crown on a dark, twisted trunk."""
    tw = int(7 * s)
    poly(img, [(cx - tw - 3 * s, base), (cx - tw * 0.5, base - 22 * s), (cx + tw * 0.5, base - 22 * s), (cx + tw + 3 * s, base)], "ink")
    line(img, cx - 2 * s, base, cx - 1, base - 18 * s, "navy_dk")
    line(img, cx + 3 * s, base, cx + 1, base - 16 * s, "navy_dk")
    cy = base - 34 * s
    for dx, dy, r, c in ((0, 2, 21, "teal_dk"), (-14, 4, 12, "blue"), (14, 4, 12, "blue"), (-6, -7, 14, "cyan"),
                         (8, -6, 13, "cyan"), (0, 3, 14, "cyan"), (-15, 2, 9, "cyan"), (15, 2, 9, "cyan")):
        disc(img, cx + dx * s, cy + dy * s, r * s, c)
    rng = random.Random(int(cx))
    for _ in range(int(140 * s)):      # leaf shadows and the glow, as in the Flora picture
        a, d = rng.random() * 6.28, rng.random() * 21 * s
        put(img, cx + math.cos(a) * d, cy + math.sin(a) * d * 0.85, rng.choice(("teal_dk", "blue", "white", "white")))


def far_tastyleaf(L, s, near):
    bands(L["sky"], 0, HORIZON, ["blue_dk", "blue", "cyan", "pink_lt"])
    clouds(L["clouds"], 111, 9, 10, 55)
    ridge(L["far"], HORIZON, HORIZON - (14 if near else 8), "green_dk", 112, x0=X + 40)
    blob_trees(L["far"], HORIZON - 2, 113, X + 50, X + 100, r=(4, 6) if near else (3, 4))
    trees(L["far"], HORIZON, "pine", 114, x0=X + 40, size=(5, 9) if near else (3, 6))
    tastyleaf_tree(L["far"], X + 128, HORIZON - 1, s)
    blob_trees(L["far"], HORIZON - 1, 115, X + 150, X + 172, r=(4, 6) if near else (3, 4))
    lighthouse(L["far"], X + 178, HORIZON, 26 if near else 16)


@spot("tastyleaf_docks", "Tastyleaf's docks under the Tastyleaf Tree, 104 m tall, that lights up when it rains; pink and green woods, the lighthouse on the point.", "shore")
def bg_tastyleaf_docks():
    L = new_layers()
    far_tastyleaf(L, 1.4, True)
    dock(L["near"], 0, X + 70, STAND)
    rect(L["fg"], X + 68, STAND - 4, X + 71, STAND + 22, "wood_dk")
    water = water_frames(HORIZON, "navy_dk", "blue_dk", "blue", "white", 116)
    return L, water, {"stand_x": 36, "vantage": "shore"}


@spot("tastyleaf_sea", "Off Tastyleaf by boat: the Tastyleaf Tree over the coast, the lighthouse on the point.", "boat")
def bg_tastyleaf_sea():
    L = new_layers()
    far_tastyleaf(L, 0.8, False)
    water = water_frames(HORIZON, "navy_dk", "blue_dk", "blue", "white", 117)
    return L, water, {"stand_x": 44, "vantage": "boat"}


def far_triangle(L, s, near):
    bands(L["sky"], 0, HORIZON, ["navy", "blue_dk", "blue", "grey_lt"])
    clouds(L["clouds"], 121, 12, 10, 70, ("grey_lt", "grey"))
    ridge(L["far"], HORIZON, HORIZON - int(12 * s), "pine", 122, x0=X + 90)
    trees(L["far"], HORIZON, "green_dk", 123, x0=X + 92, size=(int(5 * s), int(10 * s)))
    rainbow_pyramid(L["far"], X + 128, HORIZON - int(6 * s), int(26 * s))
    lighthouse(L["far"], X + 96, HORIZON + 1, int(22 * s))


@spot("triangle_shore", "Triangle's rocky shore: the pyramid of four coloured triangles on the peninsula, the lighthouse in the water; storms come often.", "shore")
def bg_triangle_shore():
    L = new_layers()
    far_triangle(L, 1.2, True)
    rocks(L)
    water = water_frames(HORIZON, "navy_dk", "blue_dk", "blue", "white", 124)
    return L, water, {"stand_x": 34, "vantage": "shore"}


@spot("triangle_sea", "Off Triangle by boat: the peninsula and its pyramid, the lighthouse standing in the sea.", "boat")
def bg_triangle_sea():
    L = new_layers()
    far_triangle(L, 0.75, False)
    water = water_frames(HORIZON, "navy_dk", "blue_dk", "blue", "white", 125)
    return L, water, {"stand_x": 44, "vantage": "boat"}


def far_freeish(L, near):
    bands(L["sky"], 0, HORIZON, ["blue", "cyan", "grey_lt", "sand"])
    clouds(L["clouds"], 131, 9, 18, 60)
    ridge(L["far"], HORIZON, HORIZON - (16 if near else 9), "pine", 132)
    trees(L["far"], HORIZON, "teal_dk", 133, size=(6, 12) if near else (4, 7))
    wood_houses(L["far"], HORIZON + 1, 134, X + 84, X + 176 if near else X + 150)


@spot("freeish_river", "Freeish's riverbank: the town's wooden houses with their smoking chimneys among the pines.", "shore")
def bg_freeish_river():
    L = new_layers()
    far_freeish(L, True)
    bank(L)
    reeds(L["fg"], 0, X + 24, STAND + 6, 135)
    water = water_frames(HORIZON, "navy_dk", "teal_dk", "grey_dk", "grey_lt", 136, calm=True)
    return L, water, {"stand_x": 36, "vantage": "shore"}


@spot("freeish_sea", "Out in Freeish Bay by boat: the town's wooden houses and their chimney smoke along the wooded shore.", "boat")
def bg_freeish_sea():
    L = new_layers()
    far_freeish(L, False)
    water = water_frames(HORIZON, "navy_dk", "blue_dk", "blue", "white", 137)
    return L, water, {"stand_x": 44, "vantage": "boat"}


# -- Wave 2: lakes and rivers inland --

@spot("fuhrair_lake", "The lake under Fuhrair: desert on one side, the snowy mountain and Fuhrair's white stone hall on the ridge.", "boat")
def bg_fuhrair_lake():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["blue_dk", "blue", "cyan", "sand"])
    clouds(L["clouds"], 141, 5, 10, 40)
    dunes(L["far"], HORIZON, HORIZON - 12, 142, x0=0, x1=X + 70)
    poly(L["far"], [(X + 30, HORIZON), (X + 90, HORIZON - 36), (X + 129, HORIZON - 60), (X + 165, HORIZON - 40),
                    (X + 205, HORIZON - 50), (BG_W - 1, HORIZON - 28), (BG_W - 1, HORIZON)], "grey_dk")
    px = L["far"].load()
    for x in range(X + 30, BG_W):
        for y in range(HORIZON - 64, HORIZON - 24):
            if px[x, y][3] and px[x, y][:3] == RGB["grey_dk"][:3] and y < HORIZON - 34 + 3 * math.sin(x * 0.4):
                put(L["far"], x, y, "white")
    rect(L["far"], X + 122, HORIZON - 66, X + 136, HORIZON - 58, "white")       # Fuhrair's hall on the ridge
    rect(L["far"], X + 126, HORIZON - 71, X + 132, HORIZON - 66, "grey_lt")
    put(L["far"], X + 125, HORIZON - 62, "grey_dk")
    put(L["far"], X + 133, HORIZON - 62, "grey_dk")
    water = water_frames(HORIZON, "navy_dk", "navy", "blue_dk", "grey_lt", 144, calm=True)
    return L, water, {"stand_x": 44, "vantage": "boat"}


@spot("sundeath_lake", "A lake by Sundeath: the desert, Sundeath's tiered tower and its long low ruin, green trees at the water.", "boat")
def bg_sundeath_lake():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["blue", "cyan", "sand", "tan"])
    disc(L["sky"], X + 40, 30, 8, "yellow")
    dunes(L["far"], HORIZON, HORIZON - 22, 151)
    pagoda(L["far"], X + 132, HORIZON - 12)
    rect(L["far"], X + 92, HORIZON - 7, X + 116, HORIZON - 4, "wood")             # the long low ruin
    for x in range(X + 94, X + 116, 5):
        rect(L["far"], x, HORIZON - 4, x + 1, HORIZON - 1, "wood_dk")
    blob_trees(L["far"], HORIZON, 152, 0, BG_W, colors=("green_dk", "green", "pine"), r=(3, 5), gap=(10, 20))
    water = water_frames(HORIZON, "navy_dk", "blue_dk", "blue", "white", 153, calm=True)
    return L, water, {"stand_x": 44, "vantage": "boat"}


@spot("tolerideme_lake", "The Tolerideme Sea up on the plains: pink Wood People woods, the island with its three pink figures.", "boat")
def bg_tolerideme_lake():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["blue_dk", "blue", "pink_lt", "grey_lt"])
    clouds(L["clouds"], 161, 8, 12, 50, ("white", "pink_lt"))
    blob_trees(L["far"], HORIZON, 162, 0, BG_W, r=(5, 8), gap=(6, 10))
    trees(L["far"], HORIZON, "pine", 163, x0=X + 150, size=(6, 10))
    three_figures(L["near"], X + 122, HORIZON + 14)
    water = water_frames(HORIZON, "navy_dk", "blue_dk", "blue", "white", 164, calm=True)
    return L, water, {"stand_x": 44, "vantage": "boat"}


@spot("wingarest_lake", "Wingarest's lake: the pink woods, the great winged statue and the grey stone figures by the pools.", "boat")
def bg_wingarest_lake():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["blue_dk", "blue", "cyan", "pink_lt"])
    clouds(L["clouds"], 171, 8, 12, 50)
    blob_trees(L["far"], HORIZON, 172, 0, BG_W, r=(5, 8), gap=(6, 10))
    ridge(L["far"], HORIZON, HORIZON - 8, "grey", 173, x0=X + 140, x1=X + 180)
    stone_figures(L["far"], HORIZON - 2, X + 144, 6)
    big_winga(L["far"], X + 118, HORIZON - 2)
    water = water_frames(HORIZON, "navy_dk", "blue_dk", "blue", "white", 174, calm=True)
    return L, water, {"stand_x": 44, "vantage": "boat"}


@spot("sweetlake", "Sweetlake: a pine island in the lake with its giant Sweet Sting.", "boat")
def bg_sweetlake():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["blue_dk", "blue", "cyan", "grey_lt"])
    clouds(L["clouds"], 181, 9, 12, 55)
    ridge(L["far"], HORIZON, HORIZON - 8, "green_dk", 182)
    trees(L["far"], HORIZON, "pine", 183, size=(5, 9))
    bee_statue(L["near"], X + 122, HORIZON + 14)
    water = water_frames(HORIZON, "navy_dk", "blue_dk", "blue", "white", 184, calm=True)
    return L, water, {"stand_x": 44, "vantage": "boat"}


@spot("cruro_river", "The Cruro swamps: the Cruros' tall mud huts with pink tops, standing in the water among lily pads.", "shore")
def bg_cruro_river():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["grey_dk", "grey", "grey_lt", "grey_lt"])
    clouds(L["clouds"], 191, 6, 15, 50, ("grey_lt", "grey"))
    trees(L["far"], HORIZON, "pine", 192, size=(6, 12))
    mud_huts(L["near"], HORIZON + 14, 193, X + 78, X + 186)
    lily_pads(L["near"], HORIZON + 6, STAND - 6, 194, 26, x0=X + 60)
    bank(L, "green_dk", "pine")
    reeds(L["fg"], 0, X + 26, STAND + 6, 195)
    water = water_frames(HORIZON, "ink", "teal_dk", "pine", "green", 196, calm=True)
    return L, water, {"stand_x": 36, "vantage": "shore"}


def far_blood(L, near):
    bands(L["sky"], 0, HORIZON, ["blue_dk", "blue", "grey_lt", "sand"])
    clouds(L["clouds"], 201, 7, 12, 50)
    ridge(L["far"], HORIZON, HORIZON - (40 if near else 26), "grey_dk", 202, rough=0.8, peak=(X + 60, 40, 0.4))
    ridge(L["far"], HORIZON, HORIZON - 12, "grey", 203, rough=0.6, x0=X + 140)
    trees(L["far"], HORIZON, "pine", 204, size=(6, 11) if near else (4, 7))
    stone_dome(L["far"], X + 122, HORIZON - 2, 12 if near else 8)


@spot("blood_river", "Blood's riverbank: grey rocky mountains, the round stone fort in the pines.", "shore")
def bg_blood_river():
    L = new_layers()
    far_blood(L, True)
    bank(L)
    reeds(L["fg"], X + 150, BG_W, STAND + 18, 205)
    water = water_frames(HORIZON, "navy_dk", "teal_dk", "grey_dk", "grey_lt", 206, calm=True)
    return L, water, {"stand_x": 36, "vantage": "shore"}


@spot("blood_lake", "The Blood Lakes by boat: the rocky mountains and Blood's stone fort across the water.", "boat")
def bg_blood_lake():
    L = new_layers()
    far_blood(L, False)
    water = water_frames(HORIZON, "navy_dk", "blue_dk", "blue", "grey_lt", 207, calm=True)
    return L, water, {"stand_x": 44, "vantage": "boat"}


@spot("old_fuhrair", "Old Fuhrair: the abandoned ruins atop the cold mountain, frozen, a hole cut in the river's ice.", "shore")
def bg_old_fuhrair():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["grey_dk", "grey", "grey_lt", "white"])
    clouds(L["clouds"], 211, 10, 10, 60, ("white", "grey_lt"))
    snow_ridge(L["far"], HORIZON, HORIZON - 58, 212, x0=0, peak=(X + 120, 70, 0.7))
    # The ruins on the ridge: red tiered buildings, broken (as the map draws them).
    for k, (dx, h) in enumerate(((0, 12), (10, 17), (20, 10))):
        x, base = X + 104 + dx, HORIZON - 48 + k * 2
        rect(L["far"], x, base - h, x + 8, base, "red_dk")
        rect(L["far"], x - 1, base - h - 2, x + 9, base - h, "wood_dk")
        rect(L["far"], x + 3, base - h + 3, x + 4, base - h + 6, "ink")
        put(L["far"], x + 8, base - h - 1, "white")
    rect(L["far"], X + 114, HORIZON - 50, X + 116, HORIZON - 44, "ink")    # a broken wall
    poly(L["near"], [(0, STAND - 3), (X + 66, STAND), (X + 60, STAND + 8), (0, STAND + 10)], "grey")
    rect(L["near"], 0, STAND - 3, X + 64, STAND - 1, "white")
    line(L["near"], X + 60, STAND + 8, X + 66, STAND, "grey_dk")
    ellipse(L["near"], X + 92, STAND + 6, 9, 2, "navy_dk")       # the hole in the ice
    water = water_frames(HORIZON, "grey", "grey_lt", "grey_lt", "white", 213, calm=True)
    return L, water, {"stand_x": 36, "vantage": "shore"}


@spot("waterfall_lower", "Waterfall's lower docks: the great cliff across the sky, the falls and the mills stacked down them, always wet and misty.", "shore")
def bg_waterfall_lower():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["grey_dk", "grey", "grey_lt", "grey_lt"])
    # The cliff fills the back: the city is divided by it (Deo).
    poly(L["far"], [(0, 30), (BG_W - 1, 26), (BG_W - 1, HORIZON), (0, HORIZON)], "grey_dk")
    rng = random.Random(221)
    for _ in range(80):
        x, y = rng.randint(0, BG_W - 1), rng.randint(32, HORIZON - 2)
        line(L["far"], x, y, x + rng.randint(2, 8), y + rng.randint(-1, 1), "navy")
    blob_trees(L["far"], 32, 222, 0, X + 96, r=(4, 7))                # pink woods on the clifftop
    blob_trees(L["far"], 29, 223, X + 158, BG_W, r=(4, 7))
    for x0, w in ((X + 104, 16), (X + 140, 12)):                     # the double waterfall
        rect(L["far"], x0, 26, x0 + w, HORIZON, "grey_lt")
        for x in range(x0, x0 + w, 3):
            line(L["far"], x, 26, x, HORIZON, "white")
    for k, y in enumerate((48, 70, 92)):                              # the mills down the falls
        mill_house(L["far"], X + 106 + (k % 2) * 6, y, 13, 9)
    line(L["far"], X + 96, 30, X + 96, HORIZON, "wood_dk")             # an elevator's cables
    line(L["far"], X + 98, 30, X + 98, HORIZON, "wood_dk")
    rect(L["far"], X + 94, 66, X + 100, 72, "wood")
    mist(L["far"], 224, 30, HORIZON - 14, HORIZON, x0=X + 84, x1=X + 176)   # the falls' spray at the foot
    mist(L["near"], 226, 14, HORIZON + 1, HORIZON + 8, x0=X + 90, x1=X + 172, r=(2, 4))
    dock(L["near"], 0, X + 70, STAND)
    rect(L["fg"], X + 68, STAND - 4, X + 71, STAND + 22, "wood_dk")
    water = water_frames(HORIZON, "navy_dk", "teal_dk", "grey_dk", "white", 225)
    return L, water, {"stand_x": 36, "vantage": "shore"}


@spot("waterfall_upper", "Waterfall's upper docks: the river running to the cliff's edge between pink woods, the mills at the top of the falls, clouds below.", "shore")
def bg_waterfall_upper():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["blue_dk", "blue", "cyan", "white"])
    clouds(L["clouds"], 231, 8, 12, 50)
    mist(L["clouds"], 232, 30, HORIZON - 6, HORIZON + 2, x0=X + 90, x1=X + 180)   # the clouds the falls make, below the edge
    blob_trees(L["far"], HORIZON, 233, 0, X + 90, r=(5, 8))
    blob_trees(L["far"], HORIZON, 234, X + 172, BG_W, r=(5, 8))
    mill_house(L["far"], X + 92, HORIZON - 1, 14, 10)
    mill_house(L["far"], X + 150, HORIZON - 1, 12, 9)
    rect(L["far"], X + 118, HORIZON - 14, X + 124, HORIZON - 1, "wood")           # the elevator's top
    rect(L["far"], X + 116, HORIZON - 16, X + 126, HORIZON - 14, "wood_dk")
    dock(L["near"], 0, X + 70, STAND)
    rect(L["fg"], X + 68, STAND - 4, X + 71, STAND + 22, "wood_dk")
    water = water_frames(HORIZON, "navy_dk", "blue_dk", "blue", "white", 235)
    return L, water, {"stand_x": 36, "vantage": "shore"}


@spot("endlessboil", "The Boiling Lake on top of Endlessboil: a grey rocky crater, sulphur at the water's edge, steaming always.", "boat")
def bg_endlessboil():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["grey", "grey_lt", "grey_lt", "white"])
    ridge(L["far"], HORIZON, HORIZON - 34, "grey_dk", 241, rough=0.7)
    ridge(L["far"], HORIZON, HORIZON - 14, "grey", 242, rough=0.5)
    rng = random.Random(245)
    for x in range(BG_W):                                              # sulphur where the rock meets the water
        if rng.random() < 0.6:
            put(L["far"], x, HORIZON - 1, rng.choice(("yellow", "gold", "green")))
    for k, cx in enumerate((X + 96, X + 128, X + 158)):               # steam rising off the lake
        for j in range(5):
            disc(L["far"], cx + (j % 2) * 3 - 1, HORIZON - 4 - j * 8, 2 + j, "white" if j % 2 else "grey_lt")
    water = water_frames(HORIZON, "teal_dk", "grey_dk", "grey", "yellow", 247, calm=True)
    return L, water, {"stand_x": 44, "vantage": "boat"}


# -- Wave 3: one lighthouse village base (Deo: "Share one base") and Midridge --

def lighthouse_village(L, s, near, variant):
    """The base shared by the lighthouse villages: a wooded coast, the
    lighthouse on its point, a few houses by a pier; each village adds its own."""
    bands(L["sky"], 0, HORIZON, ["blue_dk", "blue", "cyan", "grey_lt"])
    clouds(L["clouds"], 251, 9, 12, 60)
    if variant == "cocona":                       # a small island of its own
        ellipse(L["far"], X + 124, HORIZON, int(40 * s), int(10 * s), "green_dk")
        trees(L["far"], HORIZON, "pine", 252, x0=X + 124 - int(36 * s), x1=X + 124 + int(30 * s), size=(int(5 * s), int(10 * s)))
        lighthouse(L["far"], X + 132, HORIZON, int(22 * s))
        houses(L["far"], HORIZON, 253, X + 104, X + 118, wall="sand", roof="rust", tall=(4, 6))   # the Cocona Inn
    elif variant == "sandwich":                   # the island's skinny part: water on both sides
        ridge(L["far"], HORIZON, HORIZON - int(8 * s), "green_dk", 254, x0=X + 86, x1=X + 172)
        trees(L["far"], HORIZON, "pine", 255, x0=X + 86, x1=X + 172, size=(int(5 * s), int(10 * s)))
        lighthouse(L["far"], X + 128, HORIZON, int(22 * s))
    else:                                         # Ganyrami: its wooded bay, two lighthouses, the fire temple
        ridge(L["far"], HORIZON, HORIZON - int(14 * s), "green_dk", 256)
        trees(L["far"], HORIZON, "pine", 257, size=(int(5 * s), int(10 * s)))
        fire_temple(L["far"], X + 124, HORIZON - 2, )
        lighthouse(L["far"], X + 90, HORIZON, int(20 * s))
        lighthouse(L["far"], X + 166, HORIZON, int(24 * s))
        houses(L["far"], HORIZON + 1, 258, X + 100, X + 112, wall="wood", roof="wood_dk", tall=(4, 6))


def village_spot(variant, near):
    def fn():
        L = new_layers()
        lighthouse_village(L, 1.15 if near else 0.8, near, variant)
        if near:
            dock(L["near"], 0, X + 66, STAND)
            rect(L["fg"], X + 64, STAND - 4, X + 67, STAND + 22, "wood_dk")
        water = water_frames(HORIZON, "navy_dk", "blue_dk", "blue", "white", 260 + len(variant) + (1 if near else 0))
        return L, water, {"stand_x": 36 if near else 44, "vantage": "shore" if near else "boat"}
    return fn


for _id, _variant, _near, _about in (
        ("ganyrami_shore", "ganyrami", True, "Ganyrami's pier: the wooded bay, its two lighthouses and the temple with its fire on top."),
        ("ganyrami_sea", "ganyrami", False, "Out in Ganyrami Bay by boat: the wooded shore, the fire temple and the two lighthouses."),
        ("cocona_shore", "cocona", True, "Cocona Island's pier: the small wooded island, its lighthouse and the Cocona Inn."),
        ("cocona_sea", "cocona", False, "Off Cocona Island by boat, where the Gynorami water meets the ocean: the island and its lighthouse."),
        ("sandwich_shore", "sandwich", True, "Sandwich's pier on the island's skinny part, water on both sides, the lighthouse among the pines."),
        ("sandwich_sea", "sandwich", False, "Off Sandwich by boat: the island's skinny wooded strip and its lighthouse.")):
    spot(_id, _about, "shore" if _near else "boat")(village_spot(_variant, _near))


@spot("midridge_river", "Midridge's riverbank: open grassland dotted with ponds and trees, grey rocky hills behind, a few fishermen's huts.", "shore")
def bg_midridge_river():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["blue", "cyan", "sand", "tan"])
    clouds(L["clouds"], 271, 7, 15, 50)
    ridge(L["far"], HORIZON, HORIZON - 30, "grey_dk", 272, rough=0.8, x0=X + 110)
    ridge(L["far"], HORIZON, HORIZON - 6, "tan", 273, rough=0.3)
    blob_trees(L["far"], HORIZON - 1, 274, 0, BG_W, colors=("green_dk", "green", "pine"), r=(3, 5), gap=(9, 18))
    houses(L["far"], HORIZON + 1, 275, X + 92, X + 120, wall="wood", roof="tan", tall=(3, 5))
    bank(L, "tan", "orange_dk")
    reeds(L["fg"], 0, X + 24, STAND + 6, 276)
    water = water_frames(HORIZON, "navy_dk", "teal_dk", "grey_dk", "grey_lt", 277, calm=True)
    return L, water, {"stand_x": 36, "vantage": "shore"}


@spot("flatland_lakes", "The Flatland Lakes: the ponds in Flatland's oasis, the town grown around them, Fuhrair's peaks far behind.", "boat")
def bg_flatland_lakes():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["blue_dk", "blue", "cyan", "grey_lt"])
    clouds(L["clouds"], 281, 7, 12, 45)
    ridge(L["far"], HORIZON, HORIZON - 34, "grey", 282, rough=0.7, x0=X + 100)     # Fuhrair, far off
    ridge(L["far"], HORIZON, HORIZON - 5, "green_dk", 283, rough=0.3)
    houses(L["far"], HORIZON + 1, 284, X + 70, X + 150, wall="sand", roof="rust", tall=(4, 8))   # the town around the oasis
    blob_trees(L["far"], HORIZON - 1, 285, 0, BG_W, colors=("green_dk", "green", "pine"), r=(3, 5), gap=(12, 22))
    reeds(L["far"], X + 60, X + 100, HORIZON + 1, 286)
    water = water_frames(HORIZON, "navy_dk", "teal_dk", "blue_dk", "grey_lt", 287, calm=True)
    return L, water, {"stand_x": 44, "vantage": "boat"}


@spot("minala_river", "Minala, a small village by two rivers: it floods every spring, so every house stands on stilts.", "shore")
def bg_minala_river():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["blue_dk", "blue", "cyan", "grey_lt"])
    clouds(L["clouds"], 291, 8, 12, 50)
    ridge(L["far"], HORIZON, HORIZON - 10, "green_dk", 292, rough=0.4)
    blob_trees(L["far"], HORIZON - 1, 293, 0, BG_W, colors=("green_dk", "green", "pine"), r=(4, 6), gap=(6, 12))
    for x in range(X + 80, X + 140, 11):   # the stilts, standing in the water: the river floods every spring
        rect(L["near"], x, HORIZON - 1, x + 1, HORIZON + 8, "wood_dk")
        rect(L["near"], x + 6, HORIZON - 1, x + 7, HORIZON + 8, "wood_dk")
    houses(L["near"], HORIZON - 1, 294, X + 79, X + 140, wall="wood", roof="tan", tall=(4, 6))
    bank(L, "green", "green_dk")
    reeds(L["fg"], 0, X + 24, STAND + 6, 295)
    water = water_frames(HORIZON, "navy_dk", "teal_dk", "blue_dk", "grey_lt", 296, calm=True)
    return L, water, {"stand_x": 36, "vantage": "shore"}


@spot("fork_point_river", "Fork Point, where two rivers meet: a quiet village of people who wanted a peaceful life, not too far from Forway.", "shore")
def bg_fork_point_river():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["blue_dk", "blue", "pink_lt", "tan"])
    clouds(L["clouds"], 301, 7, 12, 45, ("white", "pink_lt"))
    ridge(L["far"], HORIZON, HORIZON - 14, "green_dk", 302, rough=0.5)
    poly(L["far"], [(X + 96, HORIZON), (X + 112, HORIZON - 12), (X + 128, HORIZON)], "blue_dk")   # the other river, coming in
    blob_trees(L["far"], HORIZON - 1, 303, 0, X + 94, colors=("green_dk", "green", "pine"), r=(4, 6), gap=(7, 13))
    blob_trees(L["far"], HORIZON - 1, 304, X + 130, BG_W, colors=("green_dk", "green", "pine"), r=(4, 6), gap=(7, 13))
    houses(L["far"], HORIZON + 1, 305, X + 132, X + 170, wall="sand", roof="rust", tall=(4, 7))
    bank(L, "green", "green_dk")
    reeds(L["fg"], 0, X + 22, STAND + 6, 306)
    water = water_frames(HORIZON, "navy_dk", "teal_dk", "blue_dk", "grey_lt", 307, calm=True)
    return L, water, {"stand_x": 36, "vantage": "shore"}


# -- End Lake, and the places Sinoi never goes (Deovandski, 2026-12-24: End Lake gets a background of its own; the closed
# places stay closed, but "Let's still draw them as we can reuse in other games"). Fuhrair and Old Fuhrair are above. --

def dead_tree(img, x, base, h, seed):
    """Hifuna's bare, twisted trees, as the map draws them: dark red wood, yellow roots."""
    rng = random.Random(seed)
    lean = rng.choice((-1, 1))
    for k in range(h):
        cx = x + int(lean * 2 * math.sin(k / h * 3.1))
        w = 2 if k < h * 0.4 else 1
        rect(img, cx - w + 1, base - k, cx + 1, base - k, "red_dk")
        put(img, cx - w + 1, base - k, "plum_dk")
    for side in (-1, 1):                                               # branches, bent like claws
        for j, at in enumerate((0.5, 0.72, 0.95)):
            by = base - int(h * at)
            n = int(h * (0.45 - j * 0.1)) + 2
            for i in range(n):
                put(img, x + side * (i + 1), by - int(i * 0.5) + (1 if i % 5 == 4 else 0), "red_dk")
            line(img, x + side * n, by - n // 2, x + side * (n + 1), by - n // 2 - 3, "plum_dk")
        line(img, x + side, base, x + side * 5, base + 1, "gold")
        put(img, x + side * 6, base, "yellow")


def moody_castle(img, cx, base):
    """Bahyum's Moody Castle, as on the map: a tall dark ruin of narrow towers, a few windows lit as if it were awake."""
    for dx, w, h in ((-22, 7, 26), (-14, 8, 38), (-5, 11, 54), (7, 8, 42), (16, 7, 28)):
        x = cx + dx
        rect(img, x, base - h, x + w, base, "wood_dk")
        rect(img, x, base - h, x + 1, base, "plum_dk")
        line(img, x + w, base - h + 2, x + w, base, "wood")
        poly(img, [(x - 1, base - h), (x + w / 2, base - h - 11), (x + w + 1, base - h)], "plum_dk")
        for y in range(base - h + 5, base - 4, 8):
            rect(img, x + w // 2, y, x + w // 2, y + 2, "ink")
    rect(img, cx - 24, base - 10, cx + 25, base, "wood_dk")               # the broken outer wall
    for k, x in enumerate(range(cx - 24, cx + 24, 5)):
        rect(img, x, base - 12 - (k * 7) % 4, x + 2, base - 10, "wood_dk")
    rect(img, cx - 2, base - 7, cx + 3, base, "ink")                       # the gate, like a mouth
    for x, y in ((cx, base - 41), (cx - 11, base - 25), (cx + 11, base - 29)):
        rect(img, x, y, x + 1, y + 1, "orange")


def ruin_ring(img, cx, base):
    """Aldemeri, as on the map: a round grey ruin of low broken walls, taken back by the green."""
    ellipse(img, cx, base - 3, 40, 7, "grey_dk")
    ellipse(img, cx, base - 4, 36, 5, "green_dk")
    rng = random.Random(341)
    for k in range(13):                                                    # what's left of its walls and pillars
        a = math.pi * (k / 12)
        x = int(cx - 38 * math.cos(a))
        y = int(base - 4 - 5 * math.sin(a))
        h = rng.choice((5, 8, 12, 17))
        rect(img, x - 2, y - h, x + 2, y, "grey")
        line(img, x + 2, y - h, x + 2, y, "grey_dk")
        put(img, x - 2, y - h, "grey_lt")
        put(img, x, y - h, "green")
        put(img, x - 1, y - h // 2, "green_dk")
    rect(img, cx - 13, base - 25, cx - 9, base - 3, "grey")                  # an arch still standing
    rect(img, cx + 9, base - 25, cx + 13, base - 3, "grey")
    rect(img, cx - 15, base - 30, cx + 15, base - 25, "grey")
    rect(img, cx - 15, base - 25, cx + 15, base - 25, "grey_dk")
    rect(img, cx + 3, base - 30, cx + 7, base - 28, "green_dk")
    for x in range(cx - 14, cx + 14, 4):                                   # vines down it
        line(img, x, base - 30, x, base - 30 + rng.randint(3, 11), "green_dk")


def gandew_house(img, cx, base, floors):
    """One of Gandew's cliff towers: tan rock, a white-roofed house with a dark front on each step."""
    w = 7
    rect(img, cx - w, base - floors * 13, cx + w, base, "tan")
    line(img, cx + w, base - floors * 13, cx + w, base, "orange_dk")
    line(img, cx + w - 2, base - floors * 13 + 3, cx + w - 2, base, "orange_dk")
    for k in range(floors):
        y = base - 6 - k * 13
        rect(img, cx - 6, y - 6, cx + 6, y, "sand")
        rect(img, cx - 5, y - 5, cx + 5, y - 1, "wood_dk")
        for x in (cx - 4, cx, cx + 4):
            rect(img, x, y - 5, x, y - 1, "white")
        rect(img, cx - 8, y - 8, cx + 8, y - 7, "grey_lt")
        rect(img, cx - 7, y - 9, cx + 7, y - 9, "white")


@spot("end_lake", "End Lake, the man-made lake south of Forway where its sewage goes: a murky green pond, pipes in the wall, rubbish on the bank, the spire behind.", "shore")
def bg_end_lake():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["grey_dk", "grey", "sand", "tan"])
    clouds(L["clouds"], 311, 8, 15, 60, ("sand", "grey_lt"))
    ridge(L["far"], HORIZON, HORIZON - 12, "pine", 312, rough=0.4)
    forway_spire(L["far"], X + 134, HORIZON - 10, 62)
    trees(L["far"], HORIZON - 4, "teal_dk", 313, x0=0, x1=X + 100, size=(6, 11))
    trees(L["far"], HORIZON - 4, "teal_dk", 314, x0=X + 168, size=(6, 11))
    rect(L["far"], 0, HORIZON - 9, BG_W - 1, HORIZON, "grey_dk")               # the wall round it
    rect(L["far"], 0, HORIZON - 10, BG_W - 1, HORIZON - 9, "grey")
    for x in range(4, BG_W, 9):
        line(L["far"], x, HORIZON - 8, x, HORIZON - 5, "navy")
        line(L["far"], x + 4, HORIZON - 4, x + 4, HORIZON, "navy")
    for x in (X - 30, X + 96, X + 150, X + 214):                              # the pipes, and what comes out of them
        disc(L["near"], x, HORIZON - 3, 5, "grey_lt")
        disc(L["near"], x, HORIZON - 3, 3, "ink")
        rect(L["near"], x - 2, HORIZON - 2, x + 2, HORIZON + 9, "wood_dk")
        line(L["near"], x - 1, HORIZON - 1, x - 1, HORIZON + 8, "wood")
        rect(L["near"], x - 5, HORIZON + 9, x + 5, HORIZON + 10, "wood")
    bank(L, "wood", "wood_dk")
    rect(L["near"], X + 6, STAND - 10, X + 15, STAND - 3, "wood")              # a broken crate, a boot, a bottle
    line(L["near"], X + 6, STAND - 10, X + 15, STAND - 3, "wood_dk")
    rect(L["near"], X + 6, STAND - 10, X + 15, STAND - 10, "tan")
    rect(L["near"], X + 52, STAND - 6, X + 54, STAND - 1, "rust")
    rect(L["near"], X + 52, STAND - 2, X + 57, STAND - 1, "rust")
    for x, y, c in ((X + 84, STAND + 12, "wood"), (X + 118, STAND - 4, "sand"), (X + 150, STAND + 26, "wood"), (X - 24, STAND + 30, "sand"), (X + 200, STAND + 6, "wood")):
        rect(L["near"], x, y, x + 6, y + 2, c)                                # things afloat
        rect(L["near"], x - 2, y + 3, x + 8, y + 3, "teal_dk")
    reeds(L["fg"], 0, X - 2, STAND + 6, 316, color="pine", tip="wood")
    water = water_frames(HORIZON, "plum_dk", "teal_dk", "pine", "green", 317, calm=True)
    return L, water, {"stand_x": 36, "vantage": "shore"}


@spot("hifuna", "Hifuna, the irradiated north: barren ground under a sick sky, bare twisted trees with yellow roots, the last pink woods before it.", "shore")
def bg_hifuna():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["plum_dk", "purple", "rust", "gold"])
    clouds(L["clouds"], 321, 9, 14, 70, ("purple", "plum_dk"))
    ridge(L["far"], HORIZON, HORIZON - 46, "plum_dk", 322, rough=0.8, peak=(X + 130, 60, 0.5))
    ridge(L["far"], HORIZON, HORIZON - 20, "wood", 323, rough=0.4)
    for k, x in enumerate(range(X - 60, BG_W - 10, 34)):
        dead_tree(L["far"], x + (k * 11) % 9, HORIZON - 5 - (k * 5) % 6, 20 + (k * 7) % 12, 324 + k)
    rng = random.Random(326)
    for _ in range(46):                                                     # what glows in the ground
        x, y = rng.randint(0, BG_W - 2), rng.randint(HORIZON - 10, HORIZON - 1)
        if L["far"].getpixel((x, y))[3]:
            rect(L["far"], x, y, x + 1, y, rng.choice(("yellow", "green", "gold")))
    blob_trees(L["near"], HORIZON + 3, 327, 0, X + 70, r=(4, 7))              # the pink woods end here
    blob_trees(L["near"], HORIZON + 3, 328, X + 166, BG_W, r=(4, 7))
    rocks(L)
    dead_tree(L["near"], X + 6, STAND - 3, 34, 329)
    water = water_frames(HORIZON, "navy_dk", "plum_dk", "purple", "green", 330, calm=True)
    return L, water, {"stand_x": 36, "vantage": "shore"}


@spot("bahyum", "Bahyum's Moody Castle from the sea: a dark ruin of narrow towers in the pink Wood People woods, a few windows lit as if it were awake.", "boat")
def bg_bahyum():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["navy", "purple", "pink", "pink_lt"])
    clouds(L["clouds"], 331, 8, 12, 60, ("pink_lt", "pink"))
    ridge(L["far"], HORIZON, HORIZON - 26, "purple", 332, rough=0.5, x0=X + 40)
    moody_castle(L["far"], X + 124, HORIZON - 14)
    poly(L["far"], [(X + 56, HORIZON), (X + 70, HORIZON - 16), (X + 180, HORIZON - 18), (BG_W - 1, HORIZON - 22), (BG_W - 1, HORIZON)], "grey_dk")   # the cliff under it
    rng = random.Random(333)
    for _ in range(40):
        x, y = rng.randint(X + 76, BG_W - 10), rng.randint(HORIZON - 13, HORIZON - 2)
        line(L["far"], x, y, x, y + rng.randint(2, 5), "navy")
    blob_trees(L["far"], HORIZON - 14, 334, X + 68, X + 98, r=(5, 8))
    blob_trees(L["far"], HORIZON - 15, 335, X + 152, BG_W, r=(5, 9))
    blob_trees(L["far"], HORIZON - 10, 336, X + 80, BG_W, r=(3, 5), gap=(6, 11))
    water = water_frames(HORIZON, "navy_dk", "navy", "blue_dk", "pink_lt", 337)
    return L, water, {"stand_x": 44, "vantage": "boat"}


@spot("aldemeri", "Aldemeri, the fallen city of the plains: a round ring of broken walls the pines and vines took back, a stream running out of it.", "shore")
def bg_aldemeri():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["blue", "cyan", "grey_lt", "sand"])
    clouds(L["clouds"], 341, 8, 14, 55)
    ridge(L["far"], HORIZON, HORIZON - 22, "pine", 342, rough=0.5)
    trees(L["far"], HORIZON - 12, "teal_dk", 343, size=(9, 17))
    ridge(L["far"], HORIZON, HORIZON - 9, "green", 344, rough=0.2)
    ruin_ring(L["far"], X + 126, HORIZON - 3)
    trees(L["far"], HORIZON + 1, "pine", 345, x0=0, x1=X + 78, size=(11, 20), gap=(5, 10))
    trees(L["far"], HORIZON + 1, "pine", 346, x0=X + 172, size=(11, 20), gap=(5, 10))
    bank(L, "green", "green_dk")
    for x, h in ((X + 4, 15), (X + 18, 8)):                                  # two old pillars on the bank
        rect(L["near"], x, STAND - 2 - h, x + 5, STAND - 2, "grey")
        rect(L["near"], x - 1, STAND - 3 - h, x + 6, STAND - 2 - h, "grey_lt")
        line(L["near"], x + 5, STAND - 2 - h, x + 5, STAND - 2, "grey_dk")
        line(L["near"], x + 1, STAND - 2 - h, x + 1, STAND - 7, "green_dk")
    reeds(L["fg"], 0, X + 20, STAND + 6, 347)
    water = water_frames(HORIZON, "navy_dk", "teal_dk", "blue_dk", "grey_lt", 348, calm=True)
    return L, water, {"stand_x": 36, "vantage": "shore"}


@spot("gandew", "Gandew on its mountain over the desert: towers of white-roofed houses on tan cliffs, the snowy peak behind; the sand ripples in the wind.", "shore")
def bg_gandew():
    L = new_layers()
    bands(L["sky"], 0, HORIZON, ["cyan", "sand", "tan", "tan"])
    disc(L["sky"], X + 30, 34, 9, "yellow")
    clouds(L["clouds"], 351, 5, 12, 40, ("white", "sand"))
    poly(L["far"], [(X + 76, HORIZON - 30), (X + 126, HORIZON - 92), (X + 176, HORIZON - 30)], "grey")   # the peak
    poly(L["far"], [(X + 102, HORIZON - 60), (X + 126, HORIZON - 92), (X + 150, HORIZON - 60), (X + 138, HORIZON - 66), (X + 126, HORIZON - 58), (X + 114, HORIZON - 66)], "white")
    poly(L["far"], [(X + 44, HORIZON), (X + 62, HORIZON - 32), (X + 190, HORIZON - 32), (X + 210, HORIZON)], "orange_dk")   # the cliff
    rng = random.Random(352)
    for x in range(X + 62, X + 192, 5):                                       # its long ribs of rock
        line(L["far"], x, HORIZON - 31, x + (x - X - 126) // 9, HORIZON - 1, "tan" if rng.random() < 0.6 else "rust")
    for dx, up, floors in ((-52, 26, 2), (52, 26, 2), (-28, 28, 3), (28, 28, 3), (0, 30, 4), (-40, 16, 1), (40, 16, 1), (-14, 17, 2), (15, 17, 1)):
        gandew_house(L["far"], X + 126 + dx, HORIZON - up + 8, floors)
    for x in (X + 84, X + 126, X + 168):                                      # the gates at the foot, dark with gold frames
        rect(L["far"], x - 5, HORIZON - 9, x + 5, HORIZON, "gold")
        rect(L["far"], x - 4, HORIZON - 8, x + 4, HORIZON, "ink")
        line(L["far"], x, HORIZON - 8, x, HORIZON, "wood_dk")
    dunes(L["far"], HORIZON, HORIZON - 9, 353, x0=0, x1=X + 58)
    dunes(L["far"], HORIZON, HORIZON - 9, 354, x0=X + 196)
    poly(L["near"], [(0, STAND - 3), (X + 54, STAND - 4), (X + 66, STAND + 2), (X + 60, STAND + 10), (0, STAND + 12)], "rust")
    rect(L["near"], 0, STAND - 3, X + 56, STAND - 1, "orange_dk")
    water = water_frames(HORIZON, "orange_dk", "tan", "sand", "white", 355, calm=True)   # not water: the desert, its ripples blown along
    return L, water, {"stand_x": 36, "vantage": "shore"}


# --- Seasons (issue #154) ------------------------------------------------------------------------
# The Vraki months are the seasons (Asa spring, Paulin summer, Moacir fall,
# Adrian winter). Every spot above is drawn in summer; the other three are
# placeholder recolours of it: spring greens with blossom, fall's oranges
# and rusts (the pines stay green), winter's bare greys with snow on every
# top edge and a greyer sky and water. Spots in MILD_WINTER (warm places)
# get no snow. The files are bg_<spot>_<season>_<layer>.png and
# bg_<spot>_<season>_water; summer is the plain bg_<spot>_<layer>.

SEASONS = ["spring", "fall", "winter"]
# Warm places (the islands and the desert) get no
# snow; Old Fuhrair is winter all year (Deo: "cold. Frozen.").
MILD_WINTER = {"endlessfog", "endlessboil", "tastyleaf_docks", "tastyleaf_sea", "cocona_shore", "cocona_sea",
               "sandwich_shore", "sandwich_sea", "sundeath_lake", "gandew"}
ALWAYS_WINTER = {"old_fuhrair"}
SEASON_MAP = {
    "spring": {"green_dk": "green", "teal_dk": "pine"},
    "fall": {"green": "orange", "green_dk": "rust", "teal_dk": "wood_dk"},
    "winter": {"green": "grey_lt", "green_dk": "grey", "teal_dk": "grey_dk", "tan": "sand",
               "blue": "grey", "cyan": "grey_lt", "pink_lt": "grey_lt", "yellow": "sand", "orange": "sand", "pink": "grey"},
}
WINTER_WATER = {"blue": "grey_dk", "blue_dk": "navy", "teal_dk": "navy", "cyan": "grey_lt"}
MILD_MAP = {"green": "green_dk", "green_dk": "pine"}


def recolour(img, mapping):
    out = img.copy()
    back = {RGB[k][:3]: RGB[v] for k, v in mapping.items()}
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            c = px[x, y]
            if c[3] and c[:3] in back:
                px[x, y] = back[c[:3]]
    return out


def sprinkle(img, colors, among, every, seed):
    """Dots of `colors` on some of the pixels coloured `among` (blossom, leaves)."""
    rng = random.Random(seed)
    want = {RGB[k][:3] for k in among}
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            c = px[x, y]
            if c[3] and c[:3] in want and rng.random() < every:
                px[x, y] = RGB[rng.choice(colors)]
    return img


def snow(img, depth=2):
    """White on every top edge: each opaque pixel with nothing above it."""
    out = img.copy()
    px = img.load()
    po = out.load()
    for x in range(img.width):
        for y in range(img.height):
            if px[x, y][3] and (y == 0 or not px[x, y - 1][3]):
                for d in range(depth):
                    if y + d < img.height and px[x, y + d][3] and (d == 0 or (x + y) % 2 == 0):
                        po[x, y + d] = RGB["white"]
    return out


def season_layers(name, L, water, season):
    seed = sum(map(ord, name)) + len(season)
    if season == "winter" and name in MILD_WINTER:
        layers = {k: recolour(v, MILD_MAP) for k, v in L.items()}
        sky = recolour(L["sky"], {"grey_lt": "grey"})
        layers["sky"] = sky
        return layers, water
    if name in ALWAYS_WINTER:
        season = "winter"
    mapping = SEASON_MAP[season]
    layers = {}
    for k, v in L.items():
        img = recolour(v, mapping)
        if season == "spring" and k in ("far", "near", "fg"):
            sprinkle(img, ["pink_lt", "pink", "white"], ["green", "pine"], 0.07, seed)
        if season == "fall" and k in ("far", "near", "fg"):
            sprinkle(img, ["gold", "red_dk"], ["orange", "rust"], 0.08, seed)
        if season == "winter" and k in ("far", "near", "fg"):
            img = snow(img, 2 if k == "far" else 1)
        layers[k] = img
    if season == "winter":
        water = [recolour(f, WINTER_WATER) for f in water]
    return layers, water


def build_spots():
    built = {}
    for name, (fn, about, vantage) in SPOTS.items():
        L, water, info = fn()
        folder = os.path.join(OUT, "spots", name)
        for layer, img in L.items():
            save(img, os.path.join(folder, "bg_%s_%s.png" % (name, layer)))
        write_sheet(os.path.join(folder, "bg_%s_water.png" % name), [("loop", water, [166] * len(water))])
        for season in SEASONS:
            SL, SW = season_layers(name, L, water, season)
            for layer, img in SL.items():
                save(img, os.path.join(folder, "bg_%s_%s_%s.png" % (name, season, layer)))
            write_sheet(os.path.join(folder, "bg_%s_%s_water.png" % (name, season)), [("loop", SW, [166] * len(SW))])
        with open(os.path.join(folder, "bg_%s.json" % name), "w") as fh:
            json.dump({"about": about, "vantage": vantage, "size": {"w": BG_W, "h": H}, "phone_x": PHONE_X, "horizon": HORIZON,
                       "stand_y": STAND, "stand_x": info["stand_x"],
                       "layers": ["sky", "clouds", "far", "water", "near", "fg"],
                       "seasons": ["summer"] + SEASONS,
                       "notes": "Sinoi stands at (stand_x, stand_y), between 'near' and 'fg'. Clouds (and fog) drift in code. The water layer is a 4-frame loop. Summer is the plain bg_<spot>_<layer>; the other seasons are bg_<spot>_<season>_<layer> (and _<season>_water), and a missing one falls back to summer's (issue #154)."},
                      fh, indent=1)
            fh.write("\n")
        built[name] = (L, water, info, vantage)
    return built


# --- Intro (webcomic) -----------------------------------------------------------------------------
# Four panels (issue #57): the morning Sinoi goes fishing. Wide panels are
# 176 x 96, the two small ones in the middle row 86 x 90; each is an
# Aseprite sheet with one short looping tag. No words in the art: the game
# writes "Zzz" and the rest over the panels, so they can be translated.

INTRO_WIDE = (176, 96)
INTRO_SMALL = (86, 90)


def vgrad(img, x0, y0, x1, y1, colors):
    """bands() inside a box."""
    n = len(colors) - 1
    span = max(y1 - y0, 1)
    for y in range(int(y0), int(y1) + 1):
        t = (y - y0) / span * n
        i = min(int(t), n - 1)
        dither(img, x0, y, x1, y, colors[i], colors[i + 1], t - i)


def planks(img, x0, y0, x1, y1, base, seam, every=12):
    rect(img, x0, y0, x1, y1, base)
    for x in range(x0 + every // 2, x1, every):
        line(img, x, y0, x, y1, seam)


def panel_sleep(breath):
    """1: night, Sinoi asleep on his back, snoring."""
    w, h = INTRO_WIDE
    img = new(w, h)
    planks(img, 0, 0, w - 1, 83, "navy_dk", "ink", 14)
    rect(img, 0, 84, w - 1, h - 1, "plum_dk")
    line(img, 0, 84, w - 1, 84, "ink")
    # The window: night sky, a crescent moon, stars.
    rect(img, 112, 8, 152, 40, "wood_dk")
    rect(img, 114, 10, 150, 38, "navy")
    for sx, sy in ((118, 14), (127, 30), (144, 33), (121, 24), (135, 13)):
        put(img, sx, sy, "white")
    disc(img, 142, 20, 5, "sand")
    disc(img, 144, 18, 4, "navy")
    line(img, 132, 10, 132, 38, "wood_dk")
    line(img, 114, 24, 150, 24, "wood_dk")
    # Moonlight on the floor.
    poly(img, [(104, 95), (124, 84), (150, 84), (140, 95)], "purple")
    # The bed.
    rect(img, 8, 44, 13, 86, "wood")               # headboard
    rect(img, 8, 44, 13, 45, "tan")
    rect(img, 136, 58, 141, 86, "wood")            # footboard
    rect(img, 136, 58, 141, 59, "tan")
    rect(img, 14, 66, 135, 76, "wood_dk")          # frame
    rect(img, 14, 62, 135, 66, "grey_lt")          # sheet
    # Pillow.
    ellipse(img, 26, 58, 12, 5, "sand")
    ellipse(img, 26, 60, 11, 3, "tan")
    # The blanket over him, rising and falling.
    top = 50 - breath
    poly(img, [(40, 64), (44, 56), (60, top + 2), (90, top), (118, top + 3), (134, 58), (134, 70), (40, 70)], "blue_dk")
    for y in range(top, 71):
        for x in range(40, 135):
            if img.getpixel((x, y))[:3] == RGB["blue_dk"][:3] and y % 2 == 1 and (x + (y // 2)) % 2 == 0:
                put(img, x, y, "blue")
    line(img, 44, 56, 60, top + 2, "grey_lt")      # turned-down sheet edge
    # His head on the pillow: lying on his back, nose up, chin to the right.
    ellipse(img, 30, 53, 8, 6, "skin_lt")
    ellipse(img, 30, 57, 7, 2, "skin")
    rect(img, 21, 50, 25, 57, "grey_lt")           # hair on the pillow
    put(img, 24, 48, "grey_lt")
    put(img, 22, 49, "grey_lt")
    rect(img, 31, 45, 32, 47, "skin_lt")           # nose
    put(img, 33, 46, "skin")
    line(img, 27, 49, 29, 49, "ink")               # closed eye
    line(img, 26, 48, 29, 47, "grey")              # brow
    if breath:
        rect(img, 35, 48, 36, 50, "ink")           # snoring, mouth open
    else:
        rect(img, 35, 49, 36, 49, "ink")
    dither(img, 33, 52, 38, 55, "skin_lt", "grey", 0.25)  # stubble
    # The nightstand and his cup of Steen sticks.
    rect(img, 148, 64, 168, 84, "wood")
    rect(img, 148, 64, 168, 65, "tan")
    rect(img, 150, 72, 166, 73, "wood_dk")
    put(img, 158, 69, "gold")
    rect(img, 154, 56, 159, 63, "grey")
    rect(img, 155, 57, 158, 62, "grey_dk")
    for k, (dx, top_y) in enumerate(((0, 50), (2, 52), (4, 51))):
        line(img, 155 + dx, 56, 154 + dx + k, top_y, "wood")
    return img


def panel_wake(stage):
    """2: morning, sitting up and stretching (stage 0 half, 1 yawn, 2 awake)."""
    w, h = INTRO_SMALL
    img = new(w, h)
    planks(img, 0, 0, w - 1, h - 1, "wood_dk", "plum_dk", 12)
    # Sunrise through the window.
    rect(img, 4, 6, 34, 34, "wood")
    vgrad(img, 6, 8, 32, 32, ["blue", "pink_lt", "orange", "gold"])
    disc(img, 19, 32, 5, "yellow")
    rect(img, 6, 33, 32, 34, "wood")
    line(img, 19, 8, 19, 32, "wood")
    # Light falling across the wall.
    for y in range(36, 60):
        for x in range(10 + (y - 36) // 2, 30 + (y - 36) // 2):
            if (x + y) % 3 == 0:
                put(img, x, y, "wood")
    # Bed and blanket (his legs under it).
    rect(img, 0, 66, w - 1, 89, "wood_dk")
    rect(img, 0, 62, w - 1, 70, "blue_dk")
    for y in range(62, 71):
        for x in range(0, w):
            if y % 2 == 1 and (x + y // 2) % 2 == 0:
                put(img, x, y, "blue")
    body = new(w, h)
    # Arms, behind the head first.
    sh_l, sh_r = (41, 47), (59, 47)
    hands = {0: ((36, 36), (64, 36)), 1: ((33, 20), (67, 20)), 2: ((34, 22), (66, 22))}[stage]
    for (sx, sy), (hx, hy) in ((sh_l, hands[0]), (sh_r, hands[1])):
        for d in (-1, 0, 1):
            line(body, sx + d, sy, hx + d, hy, "skin_lt")
        rect(body, hx - 1, hy - 2, hx + 1, hy, "skin_lt")
    # Torso: the fish-scale overalls over a sleep shirt.
    rect(body, 40, 45, 60, 64, "grey_lt")
    rect(body, 42, 50, 58, 64, "blue_dk")
    for y in range(51, 65, 2):
        for x in range(42 + (y // 2) % 2, 59, 2):
            put(body, x, y, "blue")
    rect(body, 43, 45, 44, 50, "blue_dk")          # straps
    rect(body, 56, 45, 57, 50, "blue_dk")
    put(body, 44, 50, "pink")
    put(body, 56, 50, "pink")
    # Head, front view, bed hair sticking up.
    rect(body, 47, 42, 53, 45, "skin")             # neck
    ellipse(body, 50, 33, 8, 9, "skin_lt")
    ellipse(body, 50, 39, 7, 3, "skin")
    rect(body, 42, 29, 43, 36, "grey_lt")          # sides
    rect(body, 57, 29, 58, 36, "grey_lt")
    for x, y0 in ((43, 22), (46, 21), (55, 22), (57, 24)):  # tufts
        line(body, x, y0, x + 1, y0 + 5, "grey_lt")
    put(body, 41, 33, "skin")                       # ears
    put(body, 59, 33, "skin")
    rect(body, 49, 34, 51, 36, "skin")             # nose
    if stage == 2:
        rect(body, 46, 31, 47, 32, "ink")          # one eye open
        line(body, 52, 32, 54, 32, "ink")
        line(body, 47, 39, 53, 39, "wood_dk")       # a grumpy mouth
    else:
        line(body, 45, 32, 47, 32, "ink")
        line(body, 52, 32, 54, 32, "ink")
        if stage == 1:
            ellipse(body, 50, 39, 2, 2, "ink")     # yawn
            put(body, 50, 40, "red_dk")
        else:
            line(body, 49, 39, 51, 39, "wood_dk")
    line(body, 44, 29, 47, 30, "grey")              # brows
    line(body, 53, 30, 56, 29, "grey")
    dither(body, 44, 37, 56, 41, "skin_lt", "grey", 0.2)
    outline(body, "ink")
    img.alpha_composite(body)
    # The blanket edge over his lap.
    rect(img, 30, 62, 70, 64, "blue_dk")
    line(img, 30, 62, 70, 62, "grey_lt")
    return img


def panel_steen(stage):
    """3: close-up, Steen goes in (stage 0 hand coming, 1 in, 2-3 chewing)."""
    w, h = INTRO_SMALL
    img = new(w, h)
    vgrad(img, 0, 0, w - 1, h - 1, ["sand", "tan", "orange_dk"])
    head = new(w, h)
    # Shoulders and the overalls.
    poly(head, [(6, 90), (12, 74), (34, 68), (62, 70), (76, 80), (80, 90)], "grey_lt")
    poly(head, [(14, 90), (20, 78), (40, 76), (62, 78), (70, 90)], "blue_dk")
    for y in range(79, 90, 2):
        for x in range(18 + (y // 2) % 2, 68, 2):
            if head.getpixel((x, y))[:3] == RGB["blue_dk"][:3]:
                put(head, x, y, "blue")
    rect(head, 30, 60, 46, 74, "skin")             # neck
    # Head in profile, facing right.
    ellipse(head, 38, 36, 20, 23, "skin_lt")
    ellipse(head, 44, 54, 13, 7, "skin")           # jaw shade
    poly(head, [(56, 28), (64, 40), (63, 43), (56, 44)], "skin_lt")  # nose
    line(head, 57, 44, 63, 43, "skin")
    # Hair: grey, receding, thick at the back.
    ellipse(head, 26, 32, 10, 18, "grey_lt")
    poly(head, [(20, 16), (34, 12), (44, 14), (38, 18), (28, 22)], "grey_lt")
    for y in range(20, 48, 4):
        line(head, 19, y, 27, y + 2, "grey")
    # Ear.
    ellipse(head, 33, 38, 4, 6, "skin")
    ellipse(head, 33, 38, 2, 4, "skin_lt")
    # Brow, eye (heavy lid), wrinkles.
    rect(head, 46, 26, 55, 28, "grey")
    rect(head, 50, 31, 52, 33, "ink")
    line(head, 48, 30, 54, 30, "skin")
    line(head, 53, 35, 56, 36, "skin")
    line(head, 44, 22, 50, 21, "skin")
    # Stubble and the mouth.
    dither(head, 42, 46, 58, 58, "skin_lt", "grey", 0.22)
    line(head, 52, 50, 58, 50, "wood_dk")
    # The hand and the Steen stick.
    if stage == 0:
        stick = ((66, 70), (73, 60))
        hand = (70, 72)
    elif stage == 1:
        stick = ((57, 50), (67, 52))
        hand = (66, 56)
    else:
        stick = ((57, 50), (69, 46)) if stage == 2 else ((57, 50), (69, 53))
        hand = None
    line(head, stick[0][0], stick[0][1], stick[1][0], stick[1][1], "wood")
    line(head, stick[0][0], stick[0][1] + 1, stick[1][0], stick[1][1] + 1, "wood_dk")
    if hand:
        ellipse(head, hand[0], hand[1], 5, 4, "skin_lt")
        for k in range(3):
            line(head, hand[0] - 4 + k * 3, hand[1] - 3, hand[0] - 3 + k * 3, hand[1] - 5, "skin_lt")
        line(head, hand[0] - 5, hand[1] + 4, hand[0] + 2, h - 1, "skin_lt")   # wrist
        line(head, hand[0] - 4, hand[1] + 4, hand[0] + 3, h - 1, "skin_lt")
    outline(head, "ink")
    img.alpha_composite(head)
    return img


def panel_rod(stage):
    """4: at the open door, grabbing the rod off the rack (0 reach, 1-2 got it)."""
    w, h = INTRO_WIDE
    img = new(w, h)
    planks(img, 0, 0, w - 1, 85, "wood", "wood_dk", 12)
    rect(img, 0, 86, w - 1, h - 1, "wood_dk")
    line(img, 0, 86, w - 1, 86, "plum_dk")
    # The open door: morning sea and the dock outside.
    rect(img, 116, 14, 162, 86, "wood_dk")
    vgrad(img, 119, 17, 159, 46, ["blue", "cyan", "sand"])
    for y in range(47, 70):
        for x in range(119, 160):
            put(img, x, y, "blue" if y < 58 else "blue_dk")
    for sx, sy in ((124, 52), (140, 50), (151, 56), (131, 62), (146, 65)):
        line(img, sx, sy, sx + 3, sy, "cyan")
    poly(img, [(126, 86), (134, 68), (146, 68), (156, 86)], "wood")
    for y in range(70, 86, 4):
        line(img, 126 + (86 - y) // 3, y, 156 - (86 - y) // 3, y, "wood_dk")
    # Sunlight on the floor.
    poly(img, [(110, 95), (118, 87), (160, 87), (174, 95)], "tan")
    # Things on the wall: a net, a hat on a peg, the rod rack.
    for x in range(8, 30, 3):
        line(img, x, 18, x + 6, 40, "grey")
    for y in range(20, 40, 4):
        line(img, 8, y, 32, y, "grey")
    rect(img, 6, 16, 34, 17, "wood_dk")
    rect(img, 92, 44, 94, 46, "wood_dk")           # rack pegs
    rect(img, 108, 44, 110, 46, "wood_dk")
    if stage == 0:
        line(img, 72, 45, 112, 43, "wood_dk")      # the rod on its rack
        line(img, 72, 45, 78, 45, "tan")
        put(img, 112, 43, "sand")
    # Creel (fish basket) by the door.
    rect(img, 96, 74, 110, 86, "orange_dk")
    for y in range(76, 86, 3):
        line(img, 96, y, 110, y, "wood")
    rect(img, 95, 72, 111, 73, "wood")
    # Sinoi, from the game's sprite, at 1x.
    x0, y0 = 42, 86 - 46
    if stage == 0:
        body, _, _ = draw_sinoi(pose(grip=(22, 32), angle=40, front=(32, 6)))
        img.alpha_composite(body, (x0, y0))
    else:
        p = pose(grip=(24, 30), angle=78, chew=stage == 2)
        body, _, _ = draw_sinoi(p)
        rod, _ = draw_rod(p)
        img.alpha_composite(body, (x0, y0))
        img.alpha_composite(rod, (x0, y0))
    return img


def build_intro():
    out = os.path.join(OUT, "intro")
    panels = [
        ("intro_1_sleep", "sleep", [panel_sleep(0), panel_sleep(1)], [700, 700]),
        ("intro_2_wake", "wake", [panel_wake(0), panel_wake(1), panel_wake(1), panel_wake(2)], [350, 500, 300, 900]),
        ("intro_3_steen", "steen", [panel_steen(0), panel_steen(1), panel_steen(2), panel_steen(3)], [450, 450, 350, 350]),
        ("intro_4_rod", "rod", [panel_rod(0), panel_rod(1), panel_rod(2)], [600, 500, 500]),
    ]
    for name, tag, frames, ms in panels:
        write_sheet(os.path.join(out, name + ".png"), [(tag, frames, ms)])
    # The page as the game lays it out, for the illustrator.
    page = new(180, 300, RGB["ink"])
    spots_ = [(2, 2), (2, 102), (92, 102), (2, 196)]
    for (name, tag, frames, ms), at in zip(panels, spots_):
        f = frames[1] if len(frames) > 1 else frames[0]
        page.alpha_composite(f, at)
    save(scaled(page, 3), os.path.join(DOCS, "intro_page.png"))
    return panels


# --- Bedtime (issue #171) -----------------------------------------------------------------------
# Every night: Sinoi spits his Steen stick out, gets into bed and snores.
# One wide panel per place he can sleep (inns.json: home, the four inn
# tiers, rough = outside), all with the bed in the same spot, so his poses
# line up: the bed on the left (head at the left end), Sinoi standing on
# the floor to its right, facing right, where he spits the stick into a
# cup, a spittoon or the campfire. Three tags: spit, climb, snore (loops).
# No words in the art: the game writes the "Zzz".

BED_W = INTRO_WIDE
SLEEP_PLACES = ["home", "pearl", "amethyst", "aquamarine", "sapphire", "rough"]
# dy: how much lower than the intro's bed the mattress sits; target: where
# the spat stick lands; blanket and sheet colours.
BED_STYLE = {
    "home": {"dy": 8, "target": (157, 74), "blanket": ("blue_dk", "blue"), "sheet": "grey_lt", "wood": ("wood", "tan")},
    "pearl": {"dy": 12, "target": (160, 82), "blanket": ("wood_dk", "wood"), "sheet": "tan", "wood": ("wood_dk", "wood")},
    "amethyst": {"dy": 8, "target": (160, 82), "blanket": ("purple", "pink"), "sheet": "sand", "wood": ("wood", "tan")},
    "aquamarine": {"dy": 8, "target": (160, 82), "blanket": ("teal_dk", "cyan"), "sheet": "white", "wood": ("wood_dk", "gold")},
    "sapphire": {"dy": 8, "target": (160, 82), "blanket": ("blue_dk", "gold"), "sheet": "white", "wood": ("navy_dk", "gold")},
    "rough": {"dy": 18, "target": (158, 84), "blanket": ("green_dk", "pine"), "sheet": "grey_dk", "wood": None},
}
SINOI_AT = (116, 94 - 46)   # the 48 x 48 sprite's top-left; his feet at x 136


def _window(img, x0, y0, x1, y1, frame, sky="navy"):
    rect(img, x0, y0, x1, y1, frame)
    rect(img, x0 + 2, y0 + 2, x1 - 2, y1 - 2, sky)
    for sx, sy in ((x0 + 6, y0 + 6), (x0 + 15, y0 + 20), (x1 - 8, y1 - 6), (x0 + 9, y0 + 15)):
        put(img, sx, sy, "white")
    mx = (x0 + x1) // 2
    line(img, mx, y0 + 2, mx, y1 - 2, frame)
    line(img, x0 + 2, (y0 + y1) // 2, x1 - 2, (y0 + y1) // 2, frame)


def bedroom(place, fire=0):
    """The room and the bed, without Sinoi or the blanket."""
    w, h = BED_W
    st = BED_STYLE[place]
    dy = st["dy"]
    img = new(w, h)
    floor = 90
    if place == "home":
        planks(img, 0, 0, w - 1, floor - 1, "navy_dk", "ink", 14)
        rect(img, 0, floor, w - 1, h - 1, "plum_dk")
        _window(img, 60, 8, 96, 36, "wood_dk")
        disc(img, 88, 16, 4, "sand")
        disc(img, 90, 14, 3, "navy")
        # A shelf with a net and his old hat.
        rect(img, 120, 30, 150, 31, "wood_dk")
        ellipse(img, 128, 27, 6, 2, "tan")
        rect(img, 125, 23, 131, 26, "tan")
        for x in range(138, 150, 3):
            line(img, x, 32, x + 3, 44, "grey")
        # The nightstand and his cup of Steen sticks.
        rect(img, 150, 76, 170, 92, "wood")
        rect(img, 150, 76, 170, 77, "tan")
        rect(img, 152, 83, 168, 84, "wood_dk")
        put(img, 160, 80, "gold")
        rect(img, 154, 69, 160, 75, "grey")
        rect(img, 155, 70, 159, 74, "grey_dk")
        for k, (dx, top_y) in enumerate(((0, 64), (2, 66), (4, 65))):
            line(img, 155 + dx, 69, 154 + dx + k, top_y, "wood")
    elif place == "pearl":
        planks(img, 0, 0, w - 1, floor - 1, "wood_dk", "plum_dk", 10)
        for x, y in ((24, 18), (70, 30), (101, 12), (140, 40)):
            line(img, x, y, x + 2, y + 9, "ink")       # cracks
        rect(img, 0, floor, w - 1, h - 1, "plum_dk")
        dither(img, 0, floor, w - 1, h - 1, "plum_dk", "wood_dk", 0.3)
        # A fost stone lamp on a crate (Vraki has no candles: World Lore,
        # Natural and Crafted Resources › Fost Stone).
        rect(img, 146, 66, 166, 88, "wood")
        line(img, 146, 77, 166, 77, "wood_dk")
        rect(img, 154, 59, 156, 65, "sand")
        put(img, 155, 57, "gold" if fire % 2 else "yellow")
        put(img, 155, 58, "orange")
        # The bucket he spits into.
        rect(img, 155, 82, 165, 92, "grey_dk")
        rect(img, 155, 82, 165, 83, "grey")
        line(img, 155, 87, 165, 87, "ink")
    elif place == "amethyst":
        rect(img, 0, 0, w - 1, floor - 1, "sand")
        dither(img, 0, 0, w - 1, 20, "tan", "sand", 0.5)
        rect(img, 0, 56, w - 1, 57, "wood")            # dado rail
        rect(img, 0, 58, w - 1, floor - 1, "tan")
        planks(img, 0, floor, w - 1, h - 1, "wood", "wood_dk", 16)
        _window(img, 62, 8, 96, 36, "wood")
        # A table with tonight's hot meal, still steaming.
        rect(img, 120, 62, 146, 64, "wood")
        rect(img, 122, 65, 124, 88, "wood_dk")
        rect(img, 142, 65, 144, 88, "wood_dk")
        ellipse(img, 133, 60, 6, 2, "white")
        ellipse(img, 133, 59, 4, 1, "orange_dk")
        for k in range(2):
            line(img, 131 + k * 3, 56 - fire % 2, 132 + k * 3, 52 - fire % 2, "grey_lt")
        # A clay spittoon.
        ellipse(img, 160, 88, 6, 4, "orange_dk")
        ellipse(img, 160, 85, 4, 1, "wood_dk")
        rect(img, 156, 84, 164, 85, "rust")
    elif place == "aquamarine":
        rect(img, 0, 0, w - 1, floor - 1, "teal_dk")
        for x in range(0, w, 8):
            line(img, x, 0, x, floor - 1, "pine")      # striped paper
        rect(img, 0, 0, w - 1, 3, "gold")
        planks(img, 0, floor, w - 1, h - 1, "wood_dk", "plum_dk", 16)
        ellipse(img, 90, 93, 40, 3, "cyan")             # a rug
        _window(img, 62, 8, 96, 38, "gold", "navy_dk")
        # A lamp on a little table.
        rect(img, 146, 74, 162, 76, "wood_dk")
        rect(img, 152, 77, 156, 92, "wood_dk")
        poly(img, [(148, 70), (151, 62), (157, 62), (160, 70)], "yellow" if fire % 2 else "gold")
        rect(img, 153, 71, 155, 73, "gold")
        # A brass spittoon.
        ellipse(img, 166, 89, 5, 3, "gold")
        ellipse(img, 166, 86, 4, 1, "orange_dk")
    elif place == "sapphire":
        rect(img, 0, 0, w - 1, floor - 1, "blue_dk")
        for x in range(4, w, 12):
            for y in range(6, floor - 6, 12):
                put(img, x + (y // 12) % 2 * 6, y, "navy")
        rect(img, 0, 0, w - 1, 2, "gold")
        rect(img, 0, floor - 3, w - 1, floor - 1, "gold")
        rect(img, 0, floor, w - 1, h - 1, "red_dk")    # carpet
        dither(img, 0, floor + 2, w - 1, h - 1, "red_dk", "rust", 0.25)
        # Tall window with heavy drapes.
        _window(img, 128, 6, 160, 50, "gold", "navy_dk")
        poly(img, [(122, 4), (130, 4), (128, 56), (120, 58)], "purple")
        poly(img, [(158, 4), (166, 4), (168, 58), (160, 56)], "purple")
        # A stand of fost stone lamps.
        rect(img, 102, 76, 104, 89, "gold")
        line(img, 98, 76, 108, 76, "gold")
        for cx in (98, 103, 108):
            rect(img, cx, 72, cx, 75, "white")
            put(img, cx, 71 - (fire + cx) % 2, "yellow")
        # A gold spittoon.
        ellipse(img, 160, 88, 6, 4, "gold")
        ellipse(img, 160, 85, 4, 1, "orange_dk")
        rect(img, 156, 84, 164, 84, "yellow")
    else:   # rough: outside, under the stars, by a little fire
        vgrad(img, 0, 0, w - 1, 70, ["ink", "navy_dk", "navy"])
        for k in range(26):
            put(img, (k * 37) % w, (k * 23) % 60, "white" if k % 3 else "grey_lt")
        disc(img, 140, 14, 5, "sand")
        disc(img, 142, 12, 4, "navy_dk")
        ridge(img, 72, 52, "teal_dk", 5, rough=0.5, x1=w - 1)
        rect(img, 0, 72, w - 1, h - 1, "pine")
        dither(img, 0, 76, w - 1, h - 1, "pine", "green_dk", 0.2)
        trees(img, 72, "teal_dk", 3, 0, 40)
        # The campfire he spits into.
        for k, (x0, x1) in enumerate(((150, 166), (152, 164))):
            line(img, x0, 88 - k, x1, 86 + k, "wood_dk")
        flame = [(153, 86), (158, 74 - fire % 2 * 2), (163, 86)]
        poly(img, flame, "orange")
        poly(img, [(155, 86), (158, 79 - fire % 2), (161, 86)], "yellow")
        for k in range(3):
            put(img, 150 + k * 7, 70 - (fire + k) % 3 * 3, "orange")
        dither(img, 140, 80, 176, 95, "pine", "orange_dk", 0.08)
    # The bed (the same footprint everywhere; a bedroll outside).
    bl = BED_STYLE[place]["blanket"]
    if place == "rough":
        ellipse(img, 26, 63 + dy, 11, 3, "wood")       # his rolled-up coat
        rect(img, 14, 66 + dy, 121, 71 + dy, "green_dk")   # the bedroll
        line(img, 14, 66 + dy, 121, 66 + dy, "green")
        return img
    wood, trim = st["wood"]
    if place == "pearl":
        # A straw tick on a low frame.
        rect(img, 14, 66 + dy, 121, 76 + dy, "wood_dk")
        rect(img, 12, 60 + dy, 123, 66 + dy, "gold")
        for x in range(12, 124, 3):
            line(img, x, 60 + dy, x + 2, 65 + dy, "tan")
        ellipse(img, 26, 58 + dy, 11, 4, "sand")
        return img
    if place == "sapphire":
        # Four posts and a canopy.
        rect(img, 6, 14, 9, 86 + dy, wood)
        rect(img, 118, 14, 121, 86 + dy, wood)
        rect(img, 4, 10, 123, 15, bl[0])
        for x in range(4, 124, 4):
            put(img, x, 15, "gold")
        poly(img, [(10, 15), (20, 15), (12, 52)], "purple")
        poly(img, [(107, 15), (117, 15), (116, 52)], "purple")
    rect(img, 8, 44 + dy, 13, 86 + dy, wood)               # headboard
    rect(img, 8, 44 + dy, 13, 45 + dy, trim)
    rect(img, 116, 58 + dy, 121, 86 + dy, wood)            # footboard
    rect(img, 116, 58 + dy, 121, 59 + dy, trim)
    rect(img, 14, 66 + dy, 115, 76 + dy, wood if place != "home" else "wood_dk")   # frame
    rect(img, 14, 62 + dy, 115, 66 + dy, st["sheet"])     # sheet
    ellipse(img, 26, 58 + dy, 12, 5, "sand")               # pillow
    ellipse(img, 26, 60 + dy, 11, 3, "tan")
    if place in ("aquamarine", "sapphire"):
        ellipse(img, 40, 59 + dy, 9, 4, "white")           # a second pillow
    return img


def _lying_head(img, dy, snore):
    """His head on the pillow, on his back, nose up (from the intro)."""
    ellipse(img, 30, 53 + dy, 8, 6, "skin_lt")
    ellipse(img, 30, 57 + dy, 7, 2, "skin")
    rect(img, 21, 50 + dy, 25, 57 + dy, "grey_lt")
    put(img, 24, 48 + dy, "grey_lt")
    put(img, 22, 49 + dy, "grey_lt")
    rect(img, 31, 45 + dy, 32, 47 + dy, "skin_lt")
    put(img, 33, 46 + dy, "skin")
    line(img, 27, 49 + dy, 29, 49 + dy, "ink")
    line(img, 26, 48 + dy, 29, 47 + dy, "grey")
    if snore:
        rect(img, 35, 48 + dy, 36, 50 + dy, "ink")
    else:
        rect(img, 35, 49 + dy, 36, 49 + dy, "ink")
    dither(img, 33, 52 + dy, 38, 55 + dy, "skin_lt", "grey", 0.25)


def _blanket(img, place, dy, breath, end=134):
    dark, light = BED_STYLE[place]["blanket"]
    top = 50 - breath + dy
    end = min(end, 114) if place not in ("rough", "pearl") else end - 13
    poly(img, [(40, 64 + dy), (44, 56 + dy), (60, top + 2), (90, top), (end - 16, top + 3), (end, 58 + dy), (end, 70 + dy), (40, 70 + dy)], dark)
    for y in range(top, 71 + dy):
        for x in range(40, end + 1):
            if img.getpixel((x, y))[:3] == RGB[dark][:3] and y % 2 == 1 and (x + (y // 2)) % 2 == 0:
                put(img, x, y, light)
    line(img, 44, 56 + dy, 60, top + 2, BED_STYLE[place]["sheet"])


def _lying_body(img, dy, end):
    """Lying on top of the covers: the overalls and his shoes, toes up."""
    for y in range(57 + dy, 65 + dy):
        for x in range(38, end - 4):
            put(img, x, y, "blue" if (x + y) % 3 == 0 else "blue_dk")
    rect(img, 38, 55 + dy, 46, 57 + dy, "skin_lt")          # arm along his side
    rect(img, end - 5, 55 + dy, end - 2, 62 + dy, "ink")    # shoes
    rect(img, end - 9, 56 + dy, end - 6, 62 + dy, "ink")


def _sitting(img, dy):
    """Sitting up in bed on top of the covers, back to the pillow, legs out."""
    top = 62 + dy                      # the top of the mattress
    fig = new(*BED_W)
    for y in range(top - 6, top):      # legs along the bed
        for x in range(46, 104):
            put(fig, x, y, "blue" if (x + y) % 3 == 0 else "blue_dk")
    rect(fig, 104, top - 9, 107, top - 1, "ink")   # shoes, toes up
    rect(fig, 100, top - 8, 103, top - 7, "ink")
    rect(fig, 36, top - 20, 46, top - 1, "blue_dk")   # torso, upright
    for y in range(top - 19, top - 1, 2):
        for x in range(36 + (y // 2) % 2, 47, 2):
            put(fig, x, y, "blue")
    put(fig, 44, top - 15, "pink")
    rect(fig, 39, top - 20, 42, top - 19, "skin_lt")  # neck
    for d in (0, 1):                                    # arm, hand on his knee
        line(fig, 42, top - 17 + d, 54, top - 7 + d, "skin_lt")
    rect(fig, 37, top - 30, 44, top - 21, "skin_lt")  # head, facing right
    rect(fig, 37, top - 31, 42, top - 30, "grey_lt")
    rect(fig, 37, top - 29, 38, top - 25, "grey_lt")
    put(fig, 39, top - 27, "grey")
    line(fig, 42, top - 27, 43, top - 27, "ink")      # sleepy eye
    put(fig, 45, top - 26, "skin")
    put(fig, 43, top - 23, "wood_dk")
    dither(fig, 40, top - 24, 44, top - 22, "skin_lt", "grey", 0.25)
    outline(fig, "ink")
    img.alpha_composite(fig)


def _stick(img, at, k):
    x, y = at
    ends = [(3, -1), (2, 2), (-1, 3), (3, 1)]
    line(img, x, y, x + ends[k % 4][0], y + ends[k % 4][1], "wood")


def bedtime_frames(place):
    st = BED_STYLE[place]
    dy = st["dy"]
    sx, sy = SINOI_AT
    mouth = (sx + 23, sy + 20)
    tx, ty = st["target"]
    spit, climb, snore = [], [], []
    # Spit: chew, chew, wind up, ptoo, the stick flies into the cup.
    for k, (chew, lean, steen, mouth_open, flying) in enumerate((
            (0, 0, True, False, None), (1, 0, True, False, None), (0, -1, True, False, None),
            (0, 1, False, True, 0.0), (0, 1, False, False, 0.45), (0, 0, False, False, 0.8), (0, 0, False, False, 1.0))):
        img = bedroom(place, k)
        body, _, _ = draw_sinoi(pose(grip=(18, 35), front=(24, 35), angle=270, chew=chew, lean=lean, steen=steen, mouth=mouth_open))
        img.alpha_composite(body, (sx, sy))
        if flying is not None:
            t = flying
            x = mouth[0] + (tx - mouth[0]) * t
            y = mouth[1] + (ty - mouth[1]) * t - math.sin(t * math.pi) * 14
            _stick(img, (round(x), round(y)), k)
        spit.append(img)
    # Climb: turn to the bed, sit up in it, lie back, pull the blanket up.
    img = bedroom(place, 7)
    body, _, _ = draw_sinoi(pose(grip=(18, 35), front=(24, 35), angle=270, steen=False))
    img.alpha_composite(body.transpose(Image.FLIP_LEFT_RIGHT), (sx - 6, sy))
    climb.append(img)
    img = bedroom(place, 8)
    _sitting(img, dy)
    climb.append(img)
    img = bedroom(place, 9)
    _lying_body(img, dy, 118)
    _lying_head(img, dy, False)
    climb.append(img)
    img = bedroom(place, 10)
    _lying_head(img, dy, False)
    _blanket(img, place, dy, 0)
    climb.append(img)
    # Snore: breathing under the blanket, mouth open on the way in.
    for k, breath in enumerate((0, 1)):
        img = bedroom(place, 11 + k)
        _lying_head(img, dy, breath)
        _blanket(img, place, dy, breath)
        snore.append(img)
    return spit, climb, snore


def build_bedtime():
    out = os.path.join(OUT, "bedtime")
    sheets = {}
    for place in SLEEP_PLACES:
        spit, climb, snore = bedtime_frames(place)
        # Slices for the game's words: "mouth" where the Zzz start (snore,
        # frames 11 and 12) and where the "*ptoo*" goes (spit, frame 3).
        dy = BED_STYLE[place]["dy"]
        sx, sy = SINOI_AT
        write_sheet(os.path.join(out, "bedtime_%s.png" % place), [
            ("spit", spit, [350, 350, 300, 160, 110, 110, 450]),
            ("climb", climb, [450, 600, 550, 650]),
            ("snore", snore, [800, 800]),
        ], slices={"mouth": {3: (sx + 23, sy + 20), 11: (36, 48 + dy)}})
        sheets[place] = (spit, climb, snore)
    # One page with every place, for the illustrator: spit, climb, snore.
    page = new(3 * 180 + 4, len(SLEEP_PLACES) * 100 + 4, RGB["ink"])
    for row, place in enumerate(SLEEP_PLACES):
        spit, climb, snore = sheets[place]
        for col, f in enumerate((spit[4], climb[1], snore[1])):
            page.alpha_composite(f, (4 + col * 180, 4 + row * 100))
    save(scaled(page, 2), os.path.join(DOCS, "bedtime_page.png"))


# --- Itanema taken (issue #152) ------------------------------------------------------------------
# The morning after the sharks' roll goes bad. A Winga (World Lore, Fauna:
# big macaw-like birds, the backbone of Forway's Winga mail) flies in with
# a blue Winga mail (postcard size, black Forway seal: Vol 2, Lab Soreno).
# Then three panels, like the intro: the loan shark at Sinoi's door in
# Sanbi at night; little Itanema (3 in 1015 A.G.; black hair with straight
# bangs, as in the series' art) in bed as his shadow fills the doorway; and
# the shark walking off with her over his shoulder. No words in the art.

TAKEN_WIDE = (176, 96)
TAKEN_SMALL = (86, 90)


def draw_winga(flap):
    """A red Winga flying left, a blue Winga mail in its claws. flap 0..3."""
    img = new(40, 30)
    # Tail: long, red with a blue tip.
    poly(img, [(23, 11), (38, 15), (38, 18), (23, 14)], "red")
    line(img, 35, 16, 38, 16, "blue")
    line(img, 35, 17, 38, 17, "blue_dk")
    # Body and head.
    ellipse(img, 17, 12, 7, 4, "red")
    ellipse(img, 17, 14, 5, 2, "red_dk")
    disc(img, 10, 10, 3, "red")
    put(img, 10, 9, "white")
    put(img, 9, 9, "ink")
    put(img, 11, 10, "white")
    poly(img, [(7, 9), (4, 11), (6, 13), (8, 12)], "grey_lt")   # the hooked beak
    put(img, 5, 12, "ink")
    # Legs down to the letter.
    line(img, 15, 16, 15, 20, "grey")
    line(img, 19, 16, 19, 20, "grey")
    # The Winga mail: a blue envelope, a black Forway seal.
    rect(img, 11, 20, 23, 27, "blue")
    line(img, 11, 20, 17, 24, "blue_dk")
    line(img, 23, 20, 17, 24, "blue_dk")
    disc(img, 17, 24, 1, "ink")
    # The wing: red at the shoulder, a yellow band, blue tips.
    tip = [(19, 0), (27, 4), (21, 21), (27, 4)][flap]
    poly(img, [(13, 10), (22, 10), tip], "red")
    mid = ((13 + tip[0]) // 2 + 2, (10 + tip[1]) // 2)
    poly(img, [((13 + mid[0]) // 2, (10 + mid[1]) // 2), ((22 + mid[0]) // 2, (10 + mid[1]) // 2), mid], "gold")
    poly(img, [mid, (mid[0] + 3, mid[1]), tip], "blue")
    outline(img, "ink")
    return img


def _night(img, w, h, ground):
    vgrad(img, 0, 0, w - 1, ground, ["ink", "navy_dk", "navy", "purple"])
    for sx, sy in ((12, 6), (40, 14), (63, 4), (101, 9), (130, 18), (150, 5), (77, 20), (24, 22)):
        if sx < w and sy < ground - 10:
            put(img, sx, sy, "grey_lt")
    rect(img, 0, ground, w - 1, h - 1, "navy_dk")
    for y in range(ground + 2, h, 4):
        for x in range((y // 4) % 2 * 4, w, 8):
            rect(img, x, y, x + 5, y + 1, "navy")


def panel_door(open_):
    """1: night in Sanbi; Sinoi's house, its door shut or forced open."""
    w, h = TAKEN_WIDE
    img = new(w, h)
    _night(img, w, h, 78)
    disc(img, 150, 18, 6, "sand")
    disc(img, 152, 16, 5, "navy_dk")
    # The neighbours, dark.
    rect(img, 100, 46, 128, 78, "navy")
    poly(img, [(96, 48), (114, 34), (132, 48)], "plum_dk")
    rect(img, 136, 52, 175, 78, "navy")
    poly(img, [(132, 54), (156, 40), (176, 54)], "plum_dk")
    # Sinoi's house: moonlit walls, a dark red roof, the net he mends.
    rect(img, 14, 42, 88, 78, "grey")
    for y in range(44, 78, 5):
        line(img, 14, y, 88, y, "grey_dk")
    poly(img, [(8, 44), (51, 20), (94, 44)], "red_dk")
    line(img, 8, 44, 94, 44, "plum_dk")
    rect(img, 22, 50, 36, 62, "wood_dk")
    rect(img, 23, 51, 35, 61, "navy_dk")
    line(img, 29, 51, 29, 61, "wood_dk")
    line(img, 23, 56, 35, 56, "wood_dk")
    for y in range(48, 66, 3):                    # the net on the wall
        for x in range(72 + (y // 3) % 2, 86, 3):
            put(img, x, y, "grey_lt")
    rect(img, 54, 56, 68, 78, "wood_dk")
    if open_:
        rect(img, 56, 58, 66, 78, "ink")
        poly(img, [(56, 58), (60, 56), (60, 80), (56, 78)], "wood")   # the door, swung in
    else:
        rect(img, 56, 58, 66, 78, "wood")
        line(img, 61, 58, 61, 78, "wood_dk")
        put(img, 64, 68, "gold")
    outline(img, "ink")
    return img


def draw_itanema_small(img, x, y, scared):
    """Itanema at 3, sitting up: black hair with straight bangs, a blue
    nightdress, her little fish toy. (x, y) is the top of her head."""
    rect(img, x - 5, y, x + 5, y + 12, "ink")                # hair, to the shoulders
    ellipse(img, x, y + 6, 4, 4, "skin_lt")                  # face
    rect(img, x - 4, y + 1, x + 4, y + 3, "ink")             # straight bangs
    if scared:
        put(img, x - 2, y + 5, "white")
        put(img, x + 2, y + 5, "white")
    put(img, x - 2, y + 6, "wood_dk")
    put(img, x + 2, y + 6, "wood_dk")
    if scared == 2:
        put(img, x - 2, y + 8, "cyan")                        # a tear
    rect(img, x - 1, y + 8, x, y + 9, "plum_dk" if scared else "pink")
    rect(img, x - 5, y + 11, x + 5, y + 20, "blue")          # nightdress
    rect(img, x - 5, y + 11, x + 5, y + 11, "blue_dk")
    ellipse(img, x + 5, y + 16, 3, 2, "grey_lt")             # the fish toy
    put(img, x + 8, y + 15, "grey_lt")
    put(img, x + 8, y + 17, "grey_lt")
    put(img, x + 4, y + 16, "ink")


def _silhouette(img):
    """The loan shark as a shadow in a doorway: dark, but the grin shows."""
    out = new(img.width, img.height)
    for yy in range(img.height):
        for xx in range(img.width):
            r, g, b, a = img.getpixel((xx, yy))
            if a == 0:
                continue
            if (r, g, b) == RGB["white"][:3]:
                out.putpixel((xx, yy), RGB["white"])
            else:
                out.putpixel((xx, yy), RGB["ink"])
    return out


def panel_grab(stage):
    """2: Itanema in bed as the shark's shadow fills the doorway."""
    w, h = TAKEN_SMALL
    img = new(w, h)
    planks(img, 0, 0, w - 1, 71, "navy_dk", "ink", 12)
    rect(img, 0, 72, w - 1, h - 1, "plum_dk")
    line(img, 0, 72, w - 1, 72, "ink")
    # The doorway, moonlight spilling in and the shadow across the floor.
    rect(img, 54, 22, 80, 72, "wood_dk")
    rect(img, 56, 24, 78, 72, "purple")
    poly(img, [(56, 72), (78, 72), (60 - stage * 6, 89), (30 - stage * 6, 89)], "purple")
    shark = _silhouette(draw_loan_shark(25, grin=1))
    img.alpha_composite(shark, (43 - stage * 3, 25))
    poly(img, [(54, 73), (66, 73), (46 - stage * 8, 89), (28 - stage * 8, 89)], "ink")
    # Her little bed.
    rect(img, 4, 58, 44, 70, "wood_dk")
    rect(img, 4, 52, 8, 70, "wood")
    rect(img, 6, 60, 44, 64, "blue_dk")
    draw_itanema_small(img, 22, 37 + stage, 2 if stage else 1)
    rect(img, 10, 57, 44, 62, "blue_dk")                    # the blanket over her legs
    for x in range(10, 45, 2):
        put(img, x, 58 + (x // 2) % 2, "blue")
    outline(img, "ink")
    return img


def panel_away(step, night=True):
    """3: the shark walks off into the night with Itanema over his shoulder.
    Without the night (`night=False`), just the house, him and her, for the
    sharks' drawing (letter_drawing)."""
    w, h = TAKEN_SMALL
    img = new(w, h)
    if night:
        _night(img, w, h, 74)
    rect(img, 0, 40, 22, 74, "grey_dk")                      # Sinoi's house behind
    poly(img, [(0, 42), (10, 32), (26, 42)], "plum_dk")
    rect(img, 8, 54, 16, 74, "ink")                          # its open door
    shark = draw_loan_shark(25, grin=1).transpose(Image.FLIP_LEFT_RIGHT)
    bob = step % 2
    sx, sy = 30, 34 + bob
    img.alpha_composite(shark, (sx, sy))
    # Itanema tucked under his arm at his side: her head towards home, her
    # legs kicking in front, one arm reaching back. Her own layer, outlined.
    girl = new(w, h)
    y0 = sy + 26                                            # his belt line
    rect(girl, sx + 15, y0, sx + 29, y0 + 5, "blue")        # nightdress, lying along his side
    rect(girl, sx + 15, y0 + 5, sx + 29, y0 + 5, "blue_dk")
    kick = step % 2
    line(girl, sx + 30, y0 + 1, sx + 35, y0 - 1 + kick * 3, "skin_lt")   # legs, kicking
    line(girl, sx + 30, y0 + 3, sx + 35, y0 + 4 - kick * 3, "skin_lt")
    rect(girl, sx + 5, y0 - 3, sx + 15, y0 + 6, "ink")       # her black hair
    ellipse(girl, sx + 10, y0 + 2, 3, 3, "skin_lt")         # her face, looking back at us
    rect(girl, sx + 7, y0 - 2, sx + 13, y0 - 1, "ink")       # straight bangs
    put(girl, sx + 9, y0 + 1, "ink")
    put(girl, sx + 11, y0 + 1, "ink")
    put(girl, sx + 9, y0 + 2, "cyan")                       # tears
    put(girl, sx + 11, y0 + 3, "cyan")
    rect(girl, sx + 10, y0 + 4, sx + 10, y0 + 4, "plum_dk")  # crying
    reach = [(sx + 1, y0 - 9), (sx + 2, y0 - 6)][kick]
    for d in (0, 1):
        line(girl, sx + 7, y0 + 1 + d, reach[0], reach[1] + d, "skin_lt")
    for d in (0, 1):                                        # his arm over her
        line(girl, sx + 22 + d, y0 - 4, sx + 21 + d, y0 + 5, "grey_dk")
    rect(girl, sx + 20, y0 + 5, sx + 22, y0 + 6, "skin")
    outline(girl, "ink")
    img.alpha_composite(girl)
    return img


def _sketch(src, seed):
    """Redraws `src` in charcoal for a sheet of paper: outlines, inner lines
    and dark parts in ink, mid tones hatched, light parts left as paper
    (transparent), and a scribbled ground line, a little uneven."""
    w, h = src.size
    px = src.load()
    img = new(w, h)
    ink = (24, 20, 37, 255)
    grey = (24, 20, 37, 150)
    rng = random.Random(seed)

    def lum(c):
        return (0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]) / 255.0

    for y in range(h):
        for x in range(w):
            c = px[x, y]
            if c[3] == 0:
                continue
            l = lum(c)
            edge = False
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if not (0 <= nx < w and 0 <= ny < h) or px[nx, ny][3] == 0:
                    edge = True
                elif dx + dy > 0 and abs(lum(px[nx, ny]) - l) > 0.22:   # an inner line
                    edge = True
            if edge or l < 0.3:
                img.putpixel((x, y), ink)
            elif l < 0.78 and (x + y) % 3 == 0:          # hatching
                img.putpixel((x, y), grey)
    y = h - 6
    for x in range(2, w - 2):
        if rng.random() < 0.85:
            img.putpixel((x, y + (1 if rng.random() < 0.2 else 0)), ink)
    return img


def letter_drawing():
    """The taking (issue #276; Deovandski, 2026-12-04: "a drawing which is
    basically a black and white of the guy stealing the daughter"): panel 3
    without the night, in charcoal. Since issue #274 it's the ending's
    picture (game over: closer to 1025 A.G. the sharks took her)."""
    # The house's door and the two of them, twice the size (140 x 104).
    src = panel_away(0, night=False).crop((8, 28, 78, 80))
    return _sketch(src.resize((src.width * 2, src.height * 2), Image.NEAREST), 276)


def letter_threat():
    """The sharks' threat (issue #274, option B; Deovandski, 2026-12-04: "Love
    the B"): the Winga mail Sinoi gets in 1015 A.G. is a charcoal drawing of
    the loan shark standing over Itanema's bed while she sleeps, grinning.
    Sinoi can't read, so the message is a picture: we know where she sleeps."""
    w, h = 70, 52
    src = new(w, h)
    # Her little bed: a tall headboard, the frame on short legs, a pillow.
    rect(src, 1, 20, 5, 47, "wood")
    rect(src, 2, 21, 4, 24, "wood_dk")
    rect(src, 5, 37, 42, 43, "wood_dk")
    rect(src, 6, 44, 7, 47, "wood_dk")
    rect(src, 40, 44, 41, 47, "wood_dk")
    rect(src, 6, 33, 42, 37, "white")                      # the mattress
    ellipse(src, 11, 31, 5, 3, "white")                    # the pillow
    # Itanema asleep: black hair with bangs on the pillow, her face, eyes shut.
    ellipse(src, 11, 28, 5, 5, "ink")
    ellipse(src, 12, 29, 4, 4, "skin_lt")
    rect(src, 8, 25, 15, 26, "ink")
    put(src, 11, 29, "ink")
    put(src, 14, 29, "ink")
    # The blanket over her, with the bump of her knees.
    ellipse(src, 26, 32, 14, 4, "blue_dk")
    rect(src, 16, 32, 41, 36, "blue_dk")
    for x in range(17, 41, 3):
        put(src, x, 34, "blue")
    # Her fish toy, held by the blanket's edge.
    ellipse(src, 18, 30, 2, 1, "blue")
    put(src, 15, 30, "blue")
    # The loan shark at the foot of the bed, leaning in, grinning.
    shark = draw_loan_shark(25, grin=1).transpose(Image.FLIP_LEFT_RIGHT)
    src.alpha_composite(shark, (24, h - 48))
    outline(src, "ink")
    return _sketch(src.resize((w * 2, h * 2), Image.NEAREST), 274)


def _wobbly(img, pts, c, rng, wobble=1):
    """A hand-drawn line through `pts`: each stretch drawn a little off, as
    by an unsteady hand."""
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        line(img, x0 + rng.randint(-wobble, wobble), y0 + rng.randint(-wobble, wobble),
             x1 + rng.randint(-wobble, wobble), y1 + rng.randint(-wobble, wobble), c)


def _ring_pts(cx, cy, rx, ry, n=14, start=0.0, end=2 * math.pi):
    return [(cx + rx * math.cos(start + (end - start) * k / n), cy + ry * math.sin(start + (end - start) * k / n)) for k in range(n + 1)]


def letter_plea():
    """Sinoi's Winga mail to a loan shark (issue #399; Deovandski, 2026-12-06:
    "a rough sketch of Sinoi crying with hands on front"). Sinoi can't
    write, so he draws, and badly: a big round head, tears streaming, a
    wailing mouth, his hands clasped in front of him, begging. Pencil on
    paper (transparent), 140 x 104 like the sharks' drawing."""
    w, h = 140, 104
    img = new(w, h)
    rng = random.Random(399)
    ink = (24, 20, 37, 255)
    soft = (24, 20, 37, 150)
    cx, cy = 70, 32
    _wobbly(img, _ring_pts(cx, cy, 17, 16, 18), ink, rng)          # the head
    for x in range(cx - 13, cx + 12, 2):                           # scribbled hair on top
        _wobbly(img, [(x, cy - 15), (x + 3, cy - 20 + (x % 3))], soft, rng)
    for side_ in (-1, 1):                                          # eyes squeezed shut: > <
        ex = cx + side_ * 7
        _wobbly(img, [(ex - 3 * side_, cy - 4), (ex + 2 * side_, cy - 1), (ex - 3 * side_, cy + 2)], ink, rng, 0)
        _wobbly(img, [(ex - 4 * side_, cy - 9), (ex + 3 * side_, cy - 7)], ink, rng, 0)   # brows up in the middle
        for k in range(5):                                         # tears streaming down his cheeks
            tx = ex + side_ * (2 + k)
            y = cy + 3 + k * 4
            _wobbly(img, [(tx, y), (tx + side_, y + 3)], ink, rng, 0)
        put(img, ex + side_ * 9, cy + 25, ink)                     # drops falling off his chin
        put(img, ex + side_ * 10, cy + 29, ink)
    _wobbly(img, _ring_pts(cx, cy + 9, 4, 3, 10), ink, rng, 0)     # mouth open, wailing
    put(img, cx, cy + 9, soft)
    put(img, cx + 13, cy - 8, ink)                                 # a drop flying off
    put(img, cx + 15, cy - 10, ink)
    # The body: a lumpy trapezoid, the overalls' straps.
    _wobbly(img, [(cx - 12, cy + 17), (cx - 18, cy + 58), (cx + 18, cy + 58), (cx + 12, cy + 17)], ink, rng)
    _wobbly(img, [(cx - 6, cy + 18), (cx - 8, cy + 34)], soft, rng)
    _wobbly(img, [(cx + 6, cy + 18), (cx + 8, cy + 34)], soft, rng)
    # Both arms bent in to the middle: hands clasped in front of his chest.
    _wobbly(img, [(cx - 12, cy + 20), (cx - 20, cy + 32), (cx - 4, cy + 30)], ink, rng)
    _wobbly(img, [(cx + 12, cy + 20), (cx + 20, cy + 32), (cx + 4, cy + 30)], ink, rng)
    _wobbly(img, _ring_pts(cx, cy + 29, 5, 4, 10), ink, rng, 0)
    for x in (cx - 2, cx, cx + 2):                                 # fingers laced
        put(img, x, cy + 27, ink)
    # Legs, feet, and a scribbled ground.
    _wobbly(img, [(cx - 8, cy + 58), (cx - 9, cy + 68), (cx - 15, cy + 69)], ink, rng)
    _wobbly(img, [(cx + 8, cy + 58), (cx + 9, cy + 68), (cx + 15, cy + 69)], ink, rng)
    for x in range(14, w - 14, 3):
        if rng.random() < 0.8:
            put(img, x, h - 6 + rng.randint(0, 1), ink)
    # Stray marks where the pencil slipped.
    for _ in range(6):
        x, y = rng.randint(10, w - 10), rng.randint(10, h - 10)
        if abs(x - cx) > 26:
            _wobbly(img, [(x, y), (x + rng.randint(-4, 4), y + rng.randint(1, 4))], soft, rng, 0)
    return img


def _thumb(up):
    """A loan shark's fist with the thumb up (or down), for his answer."""
    w, h = 40, 44
    src = new(w, h)
    rect(src, 10, 18, 30, 36, "skin")                              # the fist
    for y in (22, 26, 30):                                         # curled fingers
        line(src, 12, y, 28, y, "wood_dk")
    rect(src, 26, 18, 30, 36, "skin_lt")                           # the knuckles' light
    rect(src, 12, 4, 17, 18, "skin")                               # the thumb, up
    rect(src, 13, 4, 16, 6, "skin_lt")                             # its nail
    rect(src, 10, 36, 30, 43, "purple")                            # his cuff
    for x in range(11, 30, 3):
        put(src, x, 39, "pink")
    outline(src, "ink")
    if not up:
        src = src.transpose(Image.FLIP_TOP_BOTTOM)
    return src


def _middle_finger():
    """A loan shark's no (Deovandski, 2026-12-13: "have it be a skwtch of a
    middle finger instead"): the back of his fist, the middle finger up."""
    w, h = 40, 44
    src = new(w, h)
    rect(src, 9, 22, 31, 36, "skin")                               # the fist
    disc(src, 12.5, 21, 3.5, "skin")                               # the curled fingers' knuckles:
    disc(src, 25, 21, 3, "skin")                                   # the index on one side,
    disc(src, 29.5, 22.5, 2.5, "skin")                             # the ring and the little finger
    line(src, 27, 21, 27, 27, "wood_dk")                           # the gap between those two
    for x0, x1 in ((10, 15), (23, 26), (28, 30)):                  # the folded fingertips
        line(src, x0, 28, x1, 28, "wood_dk")
    rect(src, 16, 2, 22, 22, "skin")                               # the middle finger, up
    rect(src, 17, 2, 21, 5, "skin_lt")                             # its nail
    line(src, 17, 9, 21, 9, "wood_dk")                             # its knuckle creases
    line(src, 17, 15, 21, 15, "wood_dk")
    rect(src, 4, 27, 9, 34, "skin")                                # the thumb, tucked at the side
    line(src, 5, 30, 9, 30, "wood_dk")
    rect(src, 27, 20, 31, 36, "skin_lt")                           # the light on the hand's edge
    rect(src, 9, 36, 31, 43, "purple")                             # his cuff
    for x in range(10, 31, 3):
        put(src, x, 39, "pink")
    outline(src, "ink")
    return src


def letter_reply(up):
    """The shark's answer (issue #399): no words, Sinoi can't read. A
    charcoal thumbs up (more time), or his middle finger for no, 140 x 104."""
    img = new(140, 104)
    hand = _thumb(True) if up else _middle_finger()
    img.alpha_composite(_sketch(hand.resize((80, 88), Image.NEAREST), 400 if up else 401), (30, 8))
    return img


def react_scribble(i):
    """Sinoi at a crate, drawing his plea (issue #399): the pencil hand
    scratches across the paper, tongue out, and the marks grow."""
    hand = [(28, 31), (31, 30), (33, 31), (30, 30)][i]
    p = pose(grip=(25, 31), front=hand, lean=1, crouch=1, steen=False)
    body, _, _ = draw_sinoi(p)
    img = new(48, 48)
    rect(img, 23, 33, 42, 34, "wood")                              # the crate, its top
    rect(img, 24, 35, 41, 46, "wood_dk")
    for y in (38, 42):
        line(img, 24, y, 41, y, "wood")
    rect(img, 26, 31, 39, 32, "white")                             # the paper on it
    for k in range(i + 1):                                         # the drawing, growing
        put(img, 28 + k * 3, 31, "ink")
        put(img, 29 + k * 3, 32, "ink")
    img.alpha_composite(body)
    hx, hy = _head_at(p)
    put(img, hx + 6, hy + 6, "pink_lt")                            # tongue out, concentrating
    line(img, hand[0] + 1, hand[1], hand[0] + 3, hand[1] - 4, "yellow")   # the pencil
    put(img, hand[0] + 1, hand[1] + 1, "ink")
    return img


# --- A road event's picture (issue #1090) ---------------------------------------------------------
# Perderhora asleep in a burrow at the forest's edge: two bare feet out of the ground and nothing else.
# 144 x 48, the width of the road's card, eight frames ("idle"): the toes rest, twitch and curl; the grass stirs.

# The series' picture (Illustrations/Characters/Perderhora Sanbi): grey skin, thin legs, long narrow feet.
FOOT, FOOT_DK = (190, 184, 174, 255), (142, 136, 128, 255)
TOES = ["........oo.", "......o.ooo", "....o.o.ooo", "..o.o.o.ooo", "o.o.o.o.oos"]   # the sole of a left foot
SOLE = ["ooooooooooo", "oooooooooos", "ossssooooos", "ooooooooos.", ".oooooooos.", ".ooooooos..", "..oooooos..",
        "..oooooos..", "..oooooos..", "...ooooos..", "...ooooos..", "..oooooos..", "..oooooos..", "..osoooss..",
        "...oooos...", "...oooos...", "...oooos...", "...oooos..."]


def _foot(img, x, y, mirror, curl):
    """A thin grey leg up out of the ground, its foot's sole to us; (x, y) is the bottom left. `curl` 0 to 2 bends the toes."""
    for rows, top in ((TOES, y - len(SOLE) - len(TOES) + 1 + curl), (SOLE, y - len(SOLE) + 1)):
        for j, row in enumerate(rows):
            for i, c in enumerate(reversed(row) if mirror else row):
                if c != ".":
                    put(img, x + i, top + j, FOOT if c == "o" else FOOT_DK)
    put(img, x + 5, y - 7, "wood")                            # earth on the heel, and a scratch
    put(img, x + 4, y - 6, "wood")
    put(img, x + 5, y - 2, "pink_lt")


def draw_perderhora(frame):
    PW, PH = 144, 48
    img = new(PW, PH, RGB["teal_dk"])
    rnd = random.Random(1090)
    for x in range(-4, PW + 6, 9):                            # the forest behind, two rows of pines
        h = rnd.randint(22, 32)
        poly(img, [(x, 32 - h), (x - 7, 34), (x + 8, 34)], "pine")
    rect(img, 0, 30, PW - 1, PH - 1, "teal_dk")
    for x in list(range(2, 46, 13)) + list(range(100, PW + 4, 13)):
        h = rnd.randint(26, 34)
        rect(img, x - 1, 30, x + 1, 36, "wood_dk")
        for t in range(3):
            top = 34 - h + t * 8
            poly(img, [(x, top), (x - 5 - t * 2, top + 12), (x + 6 + t * 2, top + 12)], "green_dk" if t % 2 == 0 else "pine")
    rect(img, 0, 34, PW - 1, PH - 1, "green_dk")              # the clearing
    for x in range(0, PW, 3):
        put(img, x + rnd.randint(0, 2), 33, "green_dk")
    for _ in range(40):
        put(img, rnd.randint(0, PW - 1), rnd.randint(36, PH - 1), "green" if rnd.random() < 0.5 else "pine")
    ellipse(img, 72, 41, 25, 5, "wood_dk")                    # the dug-up earth and the hole
    ellipse(img, 72, 40, 22, 4, "wood")
    ellipse(img, 72, 41, 16, 3, "plum_dk")
    feet = new(PW, PH)
    curl_l = [0, 0, 0, 1, 2, 1, 0, 0][frame]
    curl_r = [0, 0, 0, 0, 0, 1, 2, 1][frame]
    _foot(feet, 57, 41, False, curl_l)
    _foot(feet, 76, 41, True, curl_r)
    img.alpha_composite(outline(feet, "ink"))
    rect(img, 56, 42, 88, 43, "wood")                         # earth in front of the ankles
    for x in range(54, 92, 4):
        put(img, x, 41, "wood")
        put(img, x + 1, 44, "wood_dk")
    sway = [0, 0, 1, 1, 1, 0, 0, 0][frame]
    for gx in (40, 46, 97, 104, 118, 24):                     # tufts of grass
        line(img, gx, 44, gx - 2 + sway, 39, "green")
        line(img, gx + 1, 44, gx + 1 + sway, 38, "green")
        line(img, gx + 2, 44, gx + 4 + sway, 40, "green")
    return img


def build_perderhora():
    write_sheet(os.path.join(OUT, "road", "perderhora.png"), [("idle", [draw_perderhora(f) for f in range(8)], [900, 700, 160, 120, 200, 120, 200, 140])])


# --- The True Sanbi King (issue #690) -----------------------------------------------------
# Four frames, 180 x 150, for the encounter's story scene: still night water
# under Sinoi's boat, the water bulging, his back, eye and grin breaking the
# surface close by (drawn like the main menu's peek, Deo 2026-12-13), and
# the ripples he leaves. No words in the pictures (the scene writes them).

def true_king_back(img, cx, cy, half, up, eye=True):
    """The King's back at the waterline (cy), drawn like the main menu's peek (menu_king_frame),
    only close: a dark hump, a ridge fin, an eye catching the light and the grin under it."""
    s = half / 18.0
    for x in range(int(cx - half), int(cx + half) + 1):
        h = round(up * math.sqrt(max(0.0, 1.0 - ((x - cx) / half) ** 2)))
        for y in range(cy - h, cy + 1):
            put(img, x, y, "ink" if y > cy - h + max(1, round(s)) else "navy_dk")
    if up >= 4 * s:   # the ridge fin
        top = cy - up
        poly(img, [(cx - 4 * s, top + 1), (cx + 2 * s, top - 3 * s), (cx + 5 * s, top + 1)], "navy_dk")
    if eye:   # the eye catching the light, and the grin under it
        ex, ey = cx - 12 * s, cy - up + 3 * s
        ellipse(img, ex, ey, 1.6 * s, 0.9 * s, "gold")
        ellipse(img, ex + 0.9 * s, ey, 0.8 * s, 0.7 * s, "orange")
        rect(img, round(ex), round(ey - 0.8 * s), round(ex), round(ey + 0.8 * s), "ink")   # the slit
        put(img, round(ex - s), round(ey - 0.5 * s), "yellow")
        gx0, gy0, gx1, gy1 = ex - 2 * s, ey + 2 * s, ex + 6 * s, ey + 3 * s
        line(img, round(gx0), round(gy0), round(gx1), round(gy1), "grey_dk")
        for k in range(1, 8):   # small teeth along the grin
            tx = round(gx0 + (gx1 - gx0) * k / 8)
            ty = round(gy0 + (gy1 - gy0) * k / 8)
            put(img, tx, ty + 1, "grey_lt")
    # Its wake on either side, as on the menu.
    rect(img, round(cx - half - 4 * s), cy + 1, round(cx - half - s), cy + 1, "blue")
    rect(img, round(cx + half + s), cy + 1, round(cx + half + 4 * s), cy + 1, "blue")


def true_king_frame(n):
    W2, H2 = 180, 150
    img = new(W2, H2, RGB["navy_dk"])
    sea_top = 46
    for y in range(sea_top):   # a night sky, darker up top
        rect(img, 0, y, W2 - 1, y, "navy_dk" if y < 20 else "navy")
    for sx, sy in ((14, 8), (40, 15), (71, 5), (122, 11), (150, 20), (166, 6)):
        put(img, sx, sy, "white")
    rect(img, 0, sea_top, W2 - 1, H2 - 1, "teal_dk")
    for y in range(sea_top + 8, H2, 9):   # swell lines
        for x in range((y * 7) % 13, W2, 13):
            rect(img, x, y, x + 4, y, "blue_dk")
    bx, by = 90, sea_top - 2
    # The King comes up in front of the boat, close: his back alone is far longer than the boat.
    # Same look as the main menu's peek (menu_king_frame), only near.
    kx, ky, half = 96, 104, 72
    if n == 1:   # rising: the water bulges and darkens, rings on the water
        for y in range(ky, ky + 14):   # his shadow under the surface
            w = round(half * math.sqrt(max(0.0, 1.0 - ((y - ky - 3) / 11.0) ** 2)))
            rect(img, kx - w, y, kx + w, y, "navy_dk")
        true_king_back(img, kx, ky, half, 7, eye=False)
    if n == 2:   # his back, his eye and his grin clear the water
        true_king_back(img, kx, ky, half, 30)
    if n == 3:   # ripples where he went down
        for r in (40, 26, 14):
            ellipse(img, kx, ky, r * 1.7, r * 0.4, "blue")
            ellipse(img, kx, ky, r * 1.7 - 1.5, r * 0.4 - 1, "teal_dk")
    # The boat and Sinoi, small, the float on the water.
    poly(img, [(bx - 16, by - 3), (bx + 16, by - 3), (bx + 12, by + 3), (bx - 12, by + 3)], "wood")
    rect(img, bx - 16, by - 3, bx + 16, by - 3, "wood_dk")
    rect(img, bx - 2, by - 12, bx + 2, by - 4, "grey")
    disc(img, bx, by - 14, 2.5, "skin")
    line(img, bx + 2, by - 10, bx + 22, by - 22, "wood_dk")
    fy = sea_top + 6 if n != 3 else sea_top + 9
    line(img, bx + 22, by - 22, bx + 30, fy, "grey_lt")
    disc(img, bx + 30, fy, 1.5, "red")
    return img


def build_true_king():
    out = os.path.join(OUT, "story")
    for n in range(4):
        save(true_king_frame(n), os.path.join(out, "true_king_%d.png" % n))


def build_taken():
    out = os.path.join(OUT, "taken")
    save(letter_drawing(), os.path.join(out, "letter_drawing.png"))
    save(letter_threat(), os.path.join(out, "letter_threat.png"))
    save(letter_plea(), os.path.join(out, "letter_plea.png"))
    save(letter_reply(True), os.path.join(out, "letter_yes.png"))
    save(letter_reply(False), os.path.join(out, "letter_no.png"))
    write_sheet(os.path.join(out, "winga_mail.png"), [("fly", [draw_winga(i) for i in range(4)], [110, 90, 110, 90])])
    panels = [
        ("taken_1_door", [("shut", [panel_door(False)], [500]), ("open", [panel_door(True)], [500])]),
        ("taken_2_grab", [("grab", [panel_grab(0), panel_grab(1)], [700, 700])]),
        ("taken_3_away", [("away", [panel_away(0), panel_away(1)], [320, 320])]),
    ]
    for name, tags in panels:
        write_sheet(os.path.join(out, name + ".png"), tags)
    page = new(180, 210, RGB["ink"])
    page.alpha_composite(panel_door(True), (2, 2))
    page.alpha_composite(panel_grab(1), (2, 102))
    page.alpha_composite(panel_away(0), (92, 102))
    page.alpha_composite(draw_winga(0), (130, 160))
    save(scaled(page, 3), os.path.join(DOCS, "taken_page.png"))


# --- Previews for the white paper ------------------------------------------------------------------

def _phone(img):
    """A spot layer's middle: what a 180-wide phone shows."""
    if img.width == W:
        return img
    x = (img.width - W) // 2
    return img.crop((x, 0, x + W, img.height))


def scaled(img, k):
    return img.resize((img.width * k, img.height * k), Image.NEAREST)


def compose_scene(L, water_img, frame, info, sinoi=None, rod=None, tip=None, boat=None, bob=0, height=H, offset=0):
    """The spot as a phone shows it (its middle 180 of 320, #521), Sinoi (and
    boat) placed, offset vertically."""
    img = new(W, H, RGB["ink"])
    for layer in ("sky", "clouds", "far"):
        img.alpha_composite(_phone(L[layer] if layer != "clouds" else _shift(L[layer], frame * 3)))
    img.alpha_composite(_phone(water_img))
    img.alpha_composite(_phone(L["near"]))
    sx, sy = info["stand_x"], STAND
    if boat:
        back, front, stand = boat
        bx, by = sx - stand[0], sy + 2 - stand[1] + bob
        img.alpha_composite(back, (bx, by))
        feet_y = by + stand[1]
    else:
        feet_y = sy
    if sinoi:
        ox, oy = sx - FEET[0], feet_y - FEET[1]
        img.alpha_composite(sinoi, (ox, oy))
        img.alpha_composite(rod, (ox, oy))
        if tip:
            tx, ty = tip[0] + ox, tip[1] + oy
            line(img, tx, ty, 120, STAND + 30, "grey_lt")
    if boat:
        img.alpha_composite(front, (bx, by))
    img.alpha_composite(_phone(L["fg"]))
    out = new(W, height, RGB["blue_dk"])
    out.alpha_composite(img, (0, offset))
    return out


def _shift(img, dx):
    out = new(img.width, img.height)
    dx %= img.width
    out.alpha_composite(img.crop((img.width - dx, 0, img.width, img.height)), (0, 0))
    out.alpha_composite(img.crop((0, 0, img.width - dx, img.height)), (dx, 0))
    return out


def screen_mock(scene_img, height):
    """The real-game screen: HUD row, the scene, meter, fight box, finger band."""
    hud = 16
    stage_h = height - hud
    side = int(min(W - 16, (stage_h - 24) / 2))
    box_y = hud + max(22, stage_h - side - 46)
    meter_y = box_y - 19
    stand_target = meter_y - 8
    out = new(W, height, RGB["ink"])
    out.alpha_composite(scene_img.crop((0, 0, W, height)), (0, 0))
    rect(out, 0, 0, W - 1, hud - 1, "navy_dk")
    rect(out, 4, 4, 9, 9, "white")
    rect(out, W - 14, 3, W - 4, 11, "wood")       # backpack button
    bx = (W - side) // 2
    rect(out, bx, meter_y, bx + side - 1, meter_y + 4, "navy")
    rect(out, bx, meter_y, bx + side // 3, meter_y + 4, "green")
    rect(out, bx, box_y, bx + side - 1, box_y + side - 1, "navy_dk")
    for x in (bx, bx + side - 1):
        line(out, x, box_y, x, box_y + side - 1, "grey")
    line(out, bx, box_y, bx + side - 1, box_y, "grey")
    line(out, bx, box_y + side - 1, bx + side - 1, box_y + side - 1, "grey")
    rect(out, bx, box_y + side, bx + side - 1, min(box_y + side + 40, height - 1), "teal_dk")
    return out, stand_target, hud, meter_y


def build_previews(body_tags, rod_tags, tips, holds, fish, boats, spots):
    os.makedirs(DOCS, exist_ok=True)
    # 1. Sinoi: every tag, at 4x, one row each, with the line drawn from the rod tip.
    rows = []
    i = 0
    for (tag, bodies, ms), (_, rods, _) in zip(body_tags, rod_tags):
        strip = new(48 * 8, 48, RGB["navy_dk"])
        for k, (b, r) in enumerate(zip(bodies, rods)):
            cell = new(48, 48, RGB["navy_dk"])
            cell.alpha_composite(b)
            cell.alpha_composite(r)
            if tag == "catch" and i in holds:
                hx, hy = holds[i]
                cell.alpha_composite(fish[("magatum", 16)], (hx - 8, max(hy - 8, 0)))
            elif tag not in ("idle", "catch", "fail") and i in tips and not (tag == "cast" and k < 5):
                line(cell, tips[i][0], tips[i][1], 47, 47, "grey_lt")
            strip.paste(cell, (k * 48, 0))
            i += 1
        rows.append((tag, strip))
    sheet = new(48 * 8 + 40, 48 * len(rows), RGB["navy_dk"])
    for r, (tag, strip) in enumerate(rows):
        sheet.paste(strip, (40, r * 48))
        for k, ch in enumerate(tag):
            pass
    save(scaled(sheet, 3), os.path.join(DOCS, "sinoi_tags.png"))
    # Animated GIFs per tag, 4x.
    i = 0
    for (tag, bodies, ms), (_, rods, _) in zip(body_tags, rod_tags):
        frames = []
        for b, r in zip(bodies, rods):
            cell = new(64, 56, RGB["navy_dk"])
            cell.alpha_composite(b, (4, 4))
            cell.alpha_composite(r, (4, 4))
            if tag == "catch" and i in holds:
                cell.alpha_composite(fish[("magatum", 16)], (holds[i][0] - 4, max(holds[i][1] - 4, 0)))
            elif tag not in ("idle", "catch", "fail") and not (tag == "cast" and len(frames) < 5):
                line(cell, tips[i][0] + 4, tips[i][1] + 4, 63, 55, "grey_lt")
            frames.append(scaled(cell.convert("RGB"), 4))
            i += 1
        frames[0].save(os.path.join(DOCS, "sinoi_%s.gif" % tag), save_all=True, append_images=frames[1:],
                       duration=[int(m) for m in ms], loop=0, disposal=2)
    # 2. Fish at 12, 16 and 32 px.
    fs = new(4 * 40 + 8, 3 * 36 + 8, RGB["navy_dk"])
    for c, fid in enumerate(FISH):
        for r, n in enumerate((32, 16, 12)):
            fs.alpha_composite(fish[(fid, n)], (6 + c * 40, 6 + r * 36))
    save(scaled(fs, 4), os.path.join(DOCS, "fish.png"))
    # 3. Boats.
    bs = new(240, 64, RGB["blue_dk"])
    x = 4
    for name in ("rowboat", "skiff", "sanbi_boat"):
        back, front, stand = boats[name]
        y = 62 - front.height
        bs.alpha_composite(back, (x, y))
        body = draw_sinoi(pose(grip=(25, 30), angle=35, bend=0.1))[0]
        rod = draw_rod(pose(grip=(25, 30), angle=35, bend=0.1))[0]
        bs.alpha_composite(body, (x + stand[0] - FEET[0], y + stand[1] - FEET[1]))
        bs.alpha_composite(rod, (x + stand[0] - FEET[0], y + stand[1] - FEET[1]))
        bs.alpha_composite(front, (x, y))
        x += front.width + 8
    save(scaled(bs, 3), os.path.join(DOCS, "boats.png"))
    # 4. Each spot: the whole 320 x 400 (the phone's 180 marked), what a phone shows, and on a 180 x 400 and a 180 x 320 phone.
    reel_i = next(i for i, f in enumerate(_frames_index(body_tags)) if f[0] == "reel")
    tiles = []
    for name, (L, water, info, vantage) in spots.items():
        boat = None
        if vantage == "boat":
            boat = boats["sanbi_boat" if name in ("endlessfog",) else ("skiff" if name == "sanbi_bay" else "rowboat")]
        body, rod = _frame(body_tags, rod_tags, reel_i)
        full = compose_scene(L, water[0], 0, info, body, rod, tips[reel_i], boat)
        save(scaled(full, 2), os.path.join(DOCS, "spot_%s_full.png" % name))
        # The whole 320-wide layer set (#521), the phone's column between the two marks.
        wide = new(BG_W, H, RGB["ink"])
        for layer in ("sky", "clouds", "far"):
            wide.alpha_composite(L[layer])
        wide.alpha_composite(water[0])
        for layer in ("near", "fg"):
            wide.alpha_composite(L[layer])
        for y in range(0, H, 4):
            for x in (PHONE_X - 1, PHONE_X + W):
                put(wide, x, y, "yellow")
                put(wide, x, y + 1, "yellow")
        save(scaled(wide, 2), os.path.join(DOCS, "spot_%s_wide.png" % name))
        phones = []
        for height in (400, 320):
            _, stand_target, hud, meter_y = screen_mock(new(W, height), height)
            off = stand_target - STAND
            scene = compose_scene(L, water[0], 0, info, body, rod, tips[reel_i], boat, height=height, offset=off)
            shot, _, _, _ = screen_mock(scene, height)
            phones.append(shot)
        pair = new(W * 2 + 12, 400, RGB["ink"])
        pair.alpha_composite(phones[0], (0, 0))
        pair.alpha_composite(phones[1], (W + 12, 40))
        save(scaled(pair, 2), os.path.join(DOCS, "spot_%s_phones.png" % name))
        tiles.append(phones[0])
    # All spots side by side at phone size.
    strip = new(len(tiles) * (W + 6), 400, RGB["ink"])
    for k, t in enumerate(tiles):
        strip.alpha_composite(t, (k * (W + 6), 0))
    save(scaled(strip, 2), os.path.join(DOCS, "spots_all.png"))
    # 5. An animated screen: Sanbi docks, Sinoi reeling, water and clouds moving.
    L, water, info, vantage = spots["sanbi_docks"]
    _, stand_target, _, _ = screen_mock(new(W, 400), 400)
    frames = []
    reel_frames = [i for i, f in enumerate(_frames_index(body_tags)) if f[0] == "reel"]
    for f in range(8):
        k = reel_frames[f % len(reel_frames)]
        body, rod = _frame(body_tags, rod_tags, k)
        scene = compose_scene(L, water[f % 4], f, info, body, rod, tips[k], None, height=400, offset=stand_target - STAND)
        shot, _, _, _ = screen_mock(scene, 400)
        frames.append(scaled(shot.crop((0, 0, W, 200)).convert("RGB"), 3))
    frames[0].save(os.path.join(DOCS, "scene_sanbi_docks.gif"), save_all=True, append_images=frames[1:], duration=120, loop=0)


def _frames_index(body_tags):
    out = []
    for tag, bodies, ms in body_tags:
        for k in range(len(bodies)):
            out.append((tag, k))
    return out


def _frame(body_tags, rod_tags, i):
    k = 0
    for (tag, bodies, ms), (_, rods, _) in zip(body_tags, rod_tags):
        if i < k + len(bodies):
            return bodies[i - k], rods[i - k]
        k += len(bodies)
    raise IndexError(i)


def main():
    body_tags, rod_tags, tips, holds = build_sinoi()
    build_map_paper()
    build_tailor()
    build_fishmonger()
    build_gel_vendor()
    build_counter_people()
    build_loan_shark()
    build_forway_guard()
    build_roundie()
    build_reactions()
    build_cruro()
    build_menu_scene()
    build_dev_pier()
    build_bobber()
    build_gear()
    build_food()
    build_buttons()
    build_fishing_reel()
    fish = build_fish()
    build_land_markers()
    build_grill()
    build_junk()
    build_toys()
    build_intro_line()
    build_guild()
    build_home_tanks()          # issue #951
    build_scientist()
    build_sinoi_town()
    boats = build_boats()
    spots = build_spots()
    build_intro()
    build_taken()
    build_true_king()
    build_perderhora()
    build_bedtime()
    if "--no-previews" not in sys.argv:
        build_previews(body_tags, rod_tags, tips, holds, fish, boats, spots)
    print("wrote mock art to %s and previews to %s" % (os.path.relpath(OUT, ROOT), os.path.relpath(DOCS, ROOT)))


if __name__ == "__main__":
    main()
