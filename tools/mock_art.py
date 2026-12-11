#!/usr/bin/env python3
"""Mock pixel art for Sinoi the Fisherman, drawn in code (issue #43).

Placeholders at the exact final sizes in docs/art/illustrator-brief.md, so the
illustrator can paint over them and keep the names, canvases, tags and anchor
points: the game picks the final art up with no code changes.

    python3 tools/mock_art.py            # writes game/assets/placeholder/ and docs/art/mock/

What it writes (all 1x PNG, fully opaque or fully transparent pixels):
- Sprite sheets the way the brief asks Aseprite to export them: one row per
  tag, equal frames, plus JSON (Array) data with frame timings, `frameTags`
  and `slices`. Slices with per-frame keys mark points the game needs (the
  rod tip, where Sinoi's hands hold a caught fish): in Aseprite they're 1 x 1
  slices the illustrator moves frame by frame.
- Backgrounds as 180 x 400 layers (sky, clouds, far, water loop, near, fg),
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

def write_sheet(path, tags, slices=None, extra=None):
    """tags: [(name, [frames], [ms])]. One row per tag, equal frames."""
    fw, fh = tags[0][1][0].size
    cols = max(len(t[1]) for t in tags)
    sheet = new(fw * cols, fh * len(tags))
    frames, frame_tags = [], []
    i = 0
    name = os.path.splitext(os.path.basename(path))[0]
    for row, (tag, imgs, durations) in enumerate(tags):
        frame_tags.append({"name": tag, "from": i, "to": i + len(imgs) - 1, "direction": "forward"})
        for col, (im, ms) in enumerate(zip(imgs, durations)):
            sheet.paste(im, (col * fw, row * fh))
            frames.append({
                "filename": "%s %d.aseprite" % (name, i),
                "frame": {"x": col * fw, "y": row * fh, "w": fw, "h": fh},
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

# The other sharks (issue #273; Deovandski, 2026-12-04: "a few more loan shark
# sprites. Not tied to anyone specifically"): the same stout lender in another
# outfit, one per economic region (loans.json 'sharks.sprite_by_region'), so a
# region's shark looks the same every visit. None is anyone from the series.
SHARK_LOOKS = {
    # Sanbi: the first one (long grey hair, tan vest with purple trim).
    "loan_shark": {},
    # Tolerideme: bald, a thick moustache, a green coat with gold trim.
    "loan_shark_2": {"hair": "bald", "hair_c": "wood_dk", "moustache": True,
                     "vest": "green_dk", "trim": "gold", "shirt": "ink", "sleeve": "green_dk", "cuff": "gold",
                     "belt": "wood_dk", "gem": "red", "gem2": "orange"},
    # Freeish: short dark hair, an eye patch, a red waistcoat with a black trim.
    "loan_shark_3": {"hair": "short", "hair_c": "ink", "patch": True, "skin": "skin", "skin_lt": "tan",
                     "vest": "red_dk", "trim": "ink", "shirt": "grey_lt", "sleeve": "navy_dk", "cuff": "red",
                     "belt": "grey", "gem": "green", "gem2": "cyan"},
    # Gandew: a wide-brimmed hat over a short beard, a navy coat with teal trim.
    "loan_shark_4": {"hair": "hat", "hair_c": "wood", "hat_c": "wood_dk", "beard": True, "skin": "wood", "skin_lt": "skin",
                     "vest": "navy", "trim": "cyan", "shirt": "sand", "sleeve": "navy_dk", "cuff": "cyan",
                     "belt": "gold", "gem": "purple", "gem2": "pink"},
}


def draw_loan_shark(coin_y, grin=1, lean=0, look=None):
    k = {"hair": "long", "hair_c": "grey_lt", "skin": "skin", "skin_lt": "skin_lt", "vest": "tan", "trim": "purple",
         "shirt": "plum_dk", "sleeve": "grey_dk", "cuff": "purple", "belt": "gold", "gem": "blue", "gem2": "cyan"}
    k.update(look or {})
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


def menu_sky():
    img = new(MENU_W, MENU_H)
    bands(img, 0, MENU_HORIZON, ["navy_dk", "purple", "pink", "pink_lt", "orange", "gold"])
    # The sun, half set, with a paler core.
    sx, sy = 168, MENU_HORIZON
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
    bands(img, MENU_HORIZON + 1, MENU_H - 1, ["purple", "navy", "blue_dk", "navy_dk"])
    return img


def menu_frame(i):
    img = menu_sky()
    sx = 168
    # The sun's path on the water: broken gold lines that shimmer.
    for k, y in enumerate(range(MENU_HORIZON + 2, MENU_H, 3)):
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
    # The boat, bobbing, with Sinoi asleep in it.
    bob = (0, 1, 1, 0)[i]
    by = 306 + bob
    bx = 70
    # His rod, propped up at the stern, its line down into the water.
    line(img, bx + 70, by - 6, bx + 92, by - 34, "tan")
    line(img, bx + 71, by - 6, bx + 93, by - 34, "wood")
    line(img, bx + 92, by - 34, bx + 98, by + 14, "grey_lt")
    put(img, bx + 98, by + 14 - bob, "red")
    put(img, bx + 98, by + 15 - bob, "white")
    # Sinoi lying back, head on the bow, feet up on the stern.
    breath = (0, 1, 1, 0)[i]
    for x in range(bx + 18, bx + 56):                     # overalls
        for y in range(by - 10 - (breath if 26 < x - bx < 44 else 0), by - 4):
            put(img, x, y, "blue" if (x + y) % 3 == 0 else "blue_dk")
    rect(img, bx + 56, by - 9, bx + 64, by - 6, "blue_dk")   # legs up over the stern
    rect(img, bx + 64, by - 12, bx + 67, by - 6, "ink")      # shoes
    rect(img, bx + 68, by - 13, bx + 71, by - 7, "ink")
    rect(img, bx + 24, by - 12 - breath, bx + 34, by - 10 - breath, "skin_lt")  # arm on his chest
    # The head: on his back, nose up, grey hair, the Steen in his mouth.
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
    # The hull over him: a rowboat, wood planks, dark rim.
    poly(img, [(bx, by - 6), (bx + 80, by - 7), (bx + 72, by + 6), (bx + 8, by + 6)], "wood")
    rect(img, bx + 1, by - 6, bx + 79, by - 5, "wood_dk")
    for x in range(bx + 12, bx + 72, 10):
        line(img, x, by - 3, x, by + 4, "wood_dk")
    rect(img, bx + 8, by + 6, bx + 72, by + 6, "ink")
    # Its reflection, broken by the water.
    for y in range(by + 8, by + 14):
        for x in range(bx + 10, bx + 70, 3 + (y + i) % 3):
            put(img, x, y, "wood_dk")
    return img


def build_menu_scene():
    frames = [menu_frame(i) for i in range(4)]
    write_sheet(os.path.join(OUT, "menu", "menu_sunset.png"), [("sleep", frames, [500, 500, 500, 500])],
                {"zzz": {i: (80 + 13, 306 + (0, 1, 1, 0)[i] - 22) for i in range(4)}},
                {"anchor": {"about": "Laid bottom-centred behind the main menu; 'zzz' is where the game draws his snore."}})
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

def build_bobber():
    def bob(dy, sink=0):
        img = new(8, 8)
        cy = 3 + dy
        disc(img, 3.5, cy + 0.5, 2.6, "white")
        for y in range(0, cy + 1):
            for x in range(8):
                if img.getpixel((x, y))[3]:
                    put(img, x, y, "red")
        put(img, 3, cy - 3, "ink")
        if sink:
            rect(img, 0, 6, 7, 7, CLEAR)
        return outline(img, "ink")
    write_sheet(os.path.join(OUT, "fx", "bobber.png"), [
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


def hashify(img, n):
    """A Hash variant (World Lore: a creature that lived too long in the
    Hifuna: bigger, patchy, lopsided, far more aggressive): the same fish in
    sickly greens and purples, patchy, with a glowing pink eye and a green
    glow around it."""
    out = img.copy()
    px = out.load()
    swap = {"blue": "green_dk", "cyan": "green", "white": "grey_lt", "blue_dk": "purple", "navy": "purple",
            "navy_dk": "plum_dk", "grey_dk": "purple", "grey": "pink", "grey_lt": "grey", "orange_dk": "green_dk",
            "tan": "grey", "rust": "purple", "wood_dk": "plum_dk", "teal_dk": "purple", "green_dk": "pink",
            "sand": "grey", "gold": "pink_hot", "yellow": "pink_hot"}
    lookup = {RGB[k][:3]: RGB[v] for k, v in swap.items()}
    for y in range(n):
        for x in range(n):
            c = px[x, y]
            if c[3] and c[:3] in lookup:
                px[x, y] = lookup[c[:3]]
    # Patchy: a few dark blotches; the eye glows.
    rng = random.Random(n)
    for _ in range(max(1, n // 6)):
        x, y = rng.randrange(n), rng.randrange(n)
        if px[x, y][3] and px[x, y][:3] != RGB["ink"][:3]:
            put(out, x, y, "plum_dk")
    for y in range(n):
        for x in range(n):
            if px[x, y][:3] == RGB["ink"][:3] and px[x, y][3] and 0 < x < n - 1:
                # The eye: the ink pixel well inside the body, near the head.
                if x > n * 0.6 and px[x - 1, y][3] and px[x + 1, y][3] and px[x, y - 1][3] and px[x, y + 1][3] \
                        and px[x - 1, y][:3] != RGB["ink"][:3] and px[x + 1, y][:3] != RGB["ink"][:3]:
                    put(out, x, y, "pink_hot")
    if n >= 16:
        glow = out.copy()
        g = glow.load()
        for y in range(n):
            for x in range(n):
                if g[x, y][3]:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < n and 0 <= ny < n and g[nx, ny][3] and (x + y) % 2 == 0:
                        put(out, x, y, (99, 199, 77, 140))
                        break
    return out


# --- The World Lore's fish (issue #484) --------------------------------------------------------
# The 30 new fish of Deovandski/HusbandOutWorld#233, as prototype pixel art drawn from Claude's prototype
# renders (the prototype/lore-fish-renders branch, reference only) and their Fauna.md entries, for
# MorningSaph to comb over. Every fish faces right on an n x n canvas (12 marker, 16 icon, 32 pop-up);
# coordinates are in the 32 px grid, scaled by s. A spec gives the body ('profile', its ends x0 and x1, its
# half height h), its colours (back, side, belly, fin), tail, back fin, pattern, eye, and features drawn
# before the outline (outlined with the body) or after it.

def _body(img, spec, s, x0, x1, cy, h):
    """The body from the tail end x0 to the snout x1, half height h at its widest: back, side and belly
    colours, a profile that rounds to the head and thins to the tail ('profile': 'fish', 'long', 'round',
    'blunt'). Returns the half height at each column (for patterns)."""
    prof = spec.get("profile", "fish")
    top_k, bot_k = spec.get("top", 1.0), spec.get("bottom", 1.0)
    halves = {}
    for xi in range(int(math.floor(x0)), int(math.ceil(x1)) + 1):
        u = min(1.0, max(0.0, (xi - x0) / max(1.0, x1 - x0)))   # 0 tail .. 1 snout
        if prof == "long":
            f = math.sin(math.pi * (0.05 + 0.9 * u)) ** 0.45
        elif prof == "round":
            f = math.sqrt(max(0.0, 1 - (2 * u - 1) ** 2))
        elif prof == "blunt":
            f = math.sin(math.pi * (0.08 + 0.86 * u) ** 0.75) ** 0.45
        else:
            f = math.sin(math.pi * (0.06 + 0.9 * u) ** 0.85) ** 0.6
        # The back rises in a curve and the belly sags less, like the renders.
        top_k2 = top_k * (0.85 + 0.25 * math.sin(math.pi * u))
        f = max(f, 0.22 if prof != "round" else 0.0)
        top, bot = cy - h * f * top_k2, cy + h * f * bot_k
        halves[xi] = (top, bot)
        for yi in range(int(round(top)), int(round(bot)) + 1):
            t = (yi - top) / max(1.0, bot - top)
            c = spec["back"] if t < spec.get("back_to", 0.38) else (spec["side"] if t < spec.get("belly_from", 0.62) else spec["belly"])
            put(img, xi, yi, c)
    return halves


def _tail(img, spec, s, x, cy, h):
    kind, c = spec.get("tail", "fork"), spec["fin"]
    k = spec.get("tail_size", 1.0) * s
    if kind == "fork":
        poly(img, [(x + 1, cy), (x - 5 * k, cy - 5 * k), (x - 3 * k, cy), (x - 5 * k, cy + 5 * k)], c)
    elif kind == "round":
        ellipse(img, x - 2.2 * k, cy, 2.6 * k, 3.6 * k, c)
    elif kind == "fan":
        poly(img, [(x + 1, cy), (x - 6 * k, cy - 6 * k), (x - 7 * k, cy), (x - 6 * k, cy + 6 * k)], c)
    elif kind == "three":
        for dy in (-4, 0, 4):
            line(img, x, cy, x - 5 * k, cy + dy * k, c)
            put(img, x - 5 * k, cy + dy * k, c)
    elif kind == "fluke":
        poly(img, [(x + 1, cy - 1 * k), (x - 4 * k, cy - 4 * k), (x - 2 * k, cy), (x - 4 * k, cy + 3 * k), (x + 1, cy + 1 * k)], c)
    elif kind == "point":
        poly(img, [(x + 2 * k, cy - 1.5 * k), (x - 3 * k, cy), (x + 2 * k, cy + 1.5 * k)], c)


def _fins(img, spec, s, x0, x1, cy, h):
    c = spec.get("dorsal_c", spec["fin"])
    L = x1 - x0
    d = spec.get("dorsal", "small")
    if d == "small":
        dx = x0 + L * 0.55
        poly(img, [(dx - 3 * s, cy - h * 0.8), (dx + 1 * s, cy - h - 3 * s), (dx + 3 * s, cy - h * 0.8)], c)
    elif d == "spiky":
        for k in range(5):
            fx = x0 + L * (0.35 + 0.08 * k)
            poly(img, [(fx - 1.2 * s, cy - h * 0.85), (fx, cy - h - 3.2 * s), (fx + 1.2 * s, cy - h * 0.85)], c)
    elif d == "sail":    # big wing or veil (Trutawa, Serrame, Rusiara)
        dx = x0 + L * spec.get("sail_at", 0.5)
        poly(img, [(dx - 5 * s, cy - h * 0.6), (dx + 1 * s, cy - h - 6 * s), (dx + 6 * s, cy - h - 4 * s), (dx + 4 * s, cy - h * 0.5)], c)
    elif d == "ridge":   # a low fin along the back (eels)
        for xi in range(int(x0 + L * 0.15), int(x0 + L * 0.85)):
            put(img, xi, cy - h - 1, c)
    if spec.get("belly_fin", True) and h > 2 * s:
        bx = x0 + L * 0.45
        poly(img, [(bx - 2 * s, cy + h * 0.8), (bx, cy + h + 2.5 * s), (bx + 2 * s, cy + h * 0.8)], spec["fin"])


def _pattern(img, spec, s, halves, x0, x1, rng):
    pat = spec.get("pattern")
    L = x1 - x0
    for xi, (top, bot) in halves.items():
        u = (xi - x0) / max(1.0, L)
        if pat == "bands" and 0.12 < u < 0.82:
            if int(round((xi - x0) / (spec.get("band_w", 2.0) * s))) % 2 == 0:
                for yi in range(int(round(top)), int(round(bot)) + 1):
                    if img.getpixel((xi, yi))[3] if 0 <= yi < img.height else False:
                        put(img, xi, yi, spec["band_c"])
        elif pat == "stripe" and 0.1 < u < 0.85:
            put(img, xi, (top + bot) / 2, spec["band_c"])
    if pat in ("spots", "glow", "rings"):
        count = int(spec.get("spots", 14) * (s ** 2 if s < 1 else s))
        cells = [(xi, yi) for xi, (top, bot) in halves.items() if 0.1 < (xi - x0) / L < 0.9
                 for yi in range(int(top) + 1, int(bot)) if (yi - top) / max(1, bot - top) < spec.get("spot_to", 0.9)
                 and (yi - top) / max(1, bot - top) > spec.get("spot_from", 0.0)]
        rng.shuffle(cells)
        for (xi, yi) in cells[:max(1, count)]:
            put(img, xi, yi, spec["spot_c"])


def draw_lore_fish(spec, n):
    """A new World Lore fish facing right on an n x n canvas (issue #484)."""
    img = new(n, n)
    s = n / 32.0
    rng = random.Random(spec["name"] + str(n))
    cy = n * spec.get("cy", 0.52)
    x0 = spec.get("x0", 6) * s
    x1 = spec.get("x1", 27) * s
    h = spec.get("h", 6) * s
    if spec.get("shape") == "turtle":
        return _turtle(spec, n, s, cy)
    _tail(img, spec, s, x0 + 1, cy, h)
    _fins(img, spec, s, x0, x1, cy, h)
    halves = _body(img, spec, s, x0, x1, cy, h)
    _pattern(img, spec, s, halves, x0, x1, rng)
    hx, hy = x1, cy + spec.get("mouth_dy", 0.0) * s      # the snout
    for feat in spec.get("before", []):
        feat(img, s, x0, x1, cy, h, n)
    # Eye.
    ex, ey = x1 - spec.get("eye_back", 3.5) * s, cy - h * spec.get("eye_up", 0.3)
    er = spec.get("eye", 0)
    if er and n >= 16:
        if spec.get("disc"):
            disc(img, ex, ey, er * s + 1.2 * s, spec["disc"])
        disc(img, ex, ey, er * s, "white")
        put(img, ex + 0.5, ey, "ink")
        if n >= 32 and er >= 2:
            put(img, ex + 0.5, ey + 1, "ink")
    else:
        put(img, ex, ey, "ink")
        if n >= 32:
            put(img, ex - 1, ey, "white")
    outline(img, "ink")
    for feat in spec.get("after", []):
        feat(img, s, x0, x1, cy, h, n)
    return img


def _turtle(spec, n, s, cy):
    """Turtles (Tarukapa, Lyngame): a domed shell, a head out front, flippers or clawed legs."""
    img = new(n, n)
    sx0, sx1 = spec.get("x0", 5) * s, spec.get("x1", 24) * s
    top = cy - spec.get("dome", 8) * s
    base = cy + 2 * s
    # Flippers or legs under the shell.
    for fx in (sx0 + (sx1 - sx0) * 0.25, sx0 + (sx1 - sx0) * 0.75):
        poly(img, [(fx - 2 * s, base), (fx + 2 * s, base), (fx + (3.5 if spec.get("flippers") else 1) * s, base + 4 * s), (fx - 1 * s, base + 3.5 * s)], spec["skin"])
    # Head and neck.
    ellipse(img, sx1 + 3 * s, cy - 0.5 * s, 3.6 * s, 2.4 * s, spec["skin"])
    if spec.get("beak"):
        put(img, sx1 + 6.5 * s, cy + 0.5 * s, spec["beak"])
    # Shell: a dome, belly plate under it.
    for xi in range(int(sx0), int(sx1) + 1):
        u = (xi - sx0) / max(1.0, sx1 - sx0)
        t = top + (base - top) * (1 - math.sqrt(max(0.0, 1 - (2 * u - 1) ** 2)))
        for yi in range(int(t), int(base) + 1):
            put(img, xi, yi, spec["shell"] if yi < base - 1 * s else spec["plate"])
    # Shell plates or seaweed and shells on the back.
    rng = random.Random(spec["name"] + str(n))
    if n >= 16:
        if spec.get("seaweed"):
            for _ in range(int(10 * s * s) + 2):
                xi = rng.uniform(sx0 + 2 * s, sx1 - 2 * s)
                u = (xi - sx0) / max(1.0, sx1 - sx0)
                t = top + (base - top) * (1 - math.sqrt(max(0.0, 1 - (2 * u - 1) ** 2)))
                put(img, xi, t + rng.uniform(0, 3 * s), rng.choice(spec["seaweed"]))
        else:
            for k in (0.3, 0.55, 0.8):
                xi = sx0 + (sx1 - sx0) * k
                line(img, xi, top + 2 * s, xi - 1 * s, base - 2 * s, spec["shell_dk"])
    # Eye.
    put(img, sx1 + 4 * s, cy - 1.2 * s, "ink")
    outline(img, "ink")
    if spec.get("dish") and n >= 16:
        # The kappa's dish of water on its head (Tarukapa).
        rect(img, sx1 + 1.5 * s, cy - 4.2 * s, sx1 + 4.5 * s, cy - 3.2 * s, "cyan")
        line(img, sx1 + 1.5 * s, cy - 3.2 * s, sx1 + 4.5 * s, cy - 3.2 * s, "blue_dk")
    if spec.get("hands") and n >= 16:
        for k in range(3):
            put(img, sx0 + (sx1 - sx0) * 0.25 - 1 * s + k * s, base + 4.5 * s, "ink")
    return img


# --- Features: (img, s, x0, x1, cy, h, n), drawn before the outline or after it -----------------------

def snout(length, c, width=1.0, teeth=None):
    def f(img, s, x0, x1, cy, h, n):
        w = max(0.6, width * s)
        rect(img, x1 - 1 * s, cy - w, x1 + length * s, cy + w * 0.6, c)
        if teeth and n >= 32:
            for k in range(1, int(length), 2):
                put(img, x1 + k * s, cy + w + 0.5, teeth)
    return f


def saw(length, c):
    def f(img, s, x0, x1, cy, h, n):
        rect(img, x1, cy - 0.8 * s, x1 + length * s, cy + 0.6 * s, c)
    return f


def saw_teeth(length):
    def f(img, s, x0, x1, cy, h, n):
        if n < 16:
            return
        for k in range(1, int(length), 2):
            put(img, x1 + k * s, cy - 1.8 * s, "white")
            put(img, x1 + k * s, cy + 1.6 * s, "white")
    return f


def beak(c, length=3):
    def f(img, s, x0, x1, cy, h, n):
        poly(img, [(x1 - 0.5 * s, cy - 1.4 * s), (x1 + length * s, cy + 0.2 * s), (x1 - 0.5 * s, cy + 1.4 * s)], c)
    return f


def tusks(c="white", length=5):
    def f(img, s, x0, x1, cy, h, n):
        if n < 16:
            return
        line(img, x1 - 1.5 * s, cy + 1 * s, x1 - 1 * s, cy + length * s, c)
        if n >= 32:
            line(img, x1 - 2.5 * s, cy + 1 * s, x1 - 2 * s, cy + length * s, c)
    return f


def whiskers(c="grey_lt"):
    def f(img, s, x0, x1, cy, h, n):
        if n < 16:
            return
        for k in range(2):
            line(img, x1, cy + 0.5 * s + k * s, x1 + 3 * s, cy + 2 * s + k * 1.5 * s, c)
    return f


def teeth(c="white"):
    def f(img, s, x0, x1, cy, h, n):
        if n < 32:
            return
        for k in range(3):
            put(img, x1 - 1 - k * 2, cy + 1, c)
    return f


def comb(c="red", wattle="red"):
    def f(img, s, x0, x1, cy, h, n):
        bx = x1 - 4 * s
        for k in range(3):
            poly(img, [(bx + k * 1.4 * s - 0.8 * s, cy - h * 0.75), (bx + k * 1.4 * s, cy - h - 2.5 * s), (bx + k * 1.4 * s + 0.8 * s, cy - h * 0.75)], c)
        if n >= 16:
            ellipse(img, x1 - 1.5 * s, cy + h * 0.75, 0.9 * s, 1.5 * s, wattle)
    return f


def mane(c, c2):
    def f(img, s, x0, x1, cy, h, n):
        L = x1 - x0
        for xi in range(int(x0 + L * 0.2), int(x1 - 4 * s)):
            k = (xi - x0) / L
            put(img, xi, cy - h * 0.95 - 1, c if xi % 2 == 0 else c2)
            if n >= 16 and xi % 2 == 0:
                put(img, xi, cy - h * 0.95 - 2, c2)
    return f


def horse_head(c, c2):
    def f(img, s, x0, x1, cy, h, n):
        # A horse's head held up (Nykuma): a neck rising from the body, a long face pointing forward and
        # down, an ear.
        poly(img, [(x1 - 5 * s, cy - h * 0.6), (x1 - 1 * s, cy - h - 4 * s), (x1 + 1.5 * s, cy - h - 3 * s), (x1 - 1 * s, cy + h * 0.2)], c)
        poly(img, [(x1 - 1 * s, cy - h - 4 * s), (x1 + 5 * s, cy - h + 0.5 * s), (x1 + 4.5 * s, cy - h + 2.5 * s), (x1 - 0.5 * s, cy - h - 0.5 * s)], c)
        poly(img, [(x1 - 0.5 * s, cy - h - 3.5 * s), (x1 + 0.5 * s, cy - h - 6 * s), (x1 + 1.5 * s, cy - h - 3.5 * s)], c2)
    return f


def frills(c):
    def f(img, s, x0, x1, cy, h, n):
        gx = x1 - 7 * s
        for k in range(3):
            line(img, gx + k * 1.2 * s, cy - h * 0.6, gx + k * 1.2 * s + 1 * s, cy - h - 2.5 * s, c)
    return f


def melon(c):
    def f(img, s, x0, x1, cy, h, n):
        ellipse(img, x1 - 3 * s, cy - h * 0.35, 3 * s, h * 0.6, c)
    return f


def pouch(c):
    def f(img, s, x0, x1, cy, h, n):
        ellipse(img, x1 - 4 * s, cy + h * 0.65, 2.6 * s, 2.2 * s, c)
    return f


def legs(c, at=(0.55, 0.72)):
    def f(img, s, x0, x1, cy, h, n):
        for k in at:
            lx = x0 + (x1 - x0) * k
            poly(img, [(lx - 1 * s, cy + h * 0.7), (lx + 1 * s, cy + h * 0.7), (lx + 2 * s, cy + h + 3 * s), (lx - 0.5 * s, cy + h + 3 * s)], c)
    return f


def hump(c):
    def f(img, s, x0, x1, cy, h, n):
        ellipse(img, x0 + (x1 - x0) * 0.55, cy - h * 0.85, 4 * s, 2.2 * s, c)
    return f


def barb(c):
    def f(img, s, x0, x1, cy, h, n):
        poly(img, [(x0 + 3 * s, cy - h * 0.5), (x0 + 1 * s, cy - h - 3 * s), (x0 + 4 * s, cy - h * 0.55)], c)
    return f


def wings(c, c2):
    """Clear wing-fins over the body (Tobilula's four, Trutawa's two)."""
    def f(img, s, x0, x1, cy, h, n):
        L = x1 - x0
        for k, dy in ((0.55, -0.2), (0.35, 0.25)):
            wx = x0 + L * k
            poly(img, [(wx + 3 * s, cy + dy * h), (wx - 6 * s, cy + dy * h - 4 * s), (wx - 7 * s, cy + dy * h - 2 * s)], c)
            if n >= 32:
                line(img, wx + 3 * s, cy + dy * h, wx - 6 * s, cy + dy * h - 4 * s, c2)
    return f


def ears(c):
    def f(img, s, x0, x1, cy, h, n):
        ex = x1 - 5 * s
        disc(img, ex, cy - h * 0.92, 1.2 * s, c)
    return f


def threads(c):
    """The Nutaranha's slime threads, hanging under it."""
    def f(img, s, x0, x1, cy, h, n):
        if n < 16:
            return
        for k in range(4):
            tx = x0 + (x1 - x0) * (0.2 + 0.2 * k)
            for yi in range(int(cy + h + 2), int(min(n - 1, cy + h + 7 * s))):
                if yi % 2 == 0:
                    put(img, tx, yi, c)
    return f


def spout(c):
    def f(img, s, x0, x1, cy, h, n):
        if n < 16:
            return
        bx = x1 - 6 * s
        for k in range(int(5 * s)):
            put(img, bx + (k % 2), cy - h - 2 - k, c)
    return f


def steam(c):
    def f(img, s, x0, x1, cy, h, n):
        if n < 16:
            return
        for k in range(3):
            sx = x0 + (x1 - x0) * (0.3 + 0.25 * k)
            for j in range(int(3 * s)):
                put(img, sx + (j % 2), cy - h - 2 - j * 1.3, c)
    return f


def ink(c):
    def f(img, s, x0, x1, cy, h, n):
        if n < 16:
            return
        rng = random.Random(n)
        for _ in range(int(10 * s)):
            px, py = x0 - rng.uniform(1, 4) * s, cy + rng.uniform(-3, 3) * s
            if 0 <= px < n and 0 <= py < n and not img.getpixel((int(px), int(py)))[3]:
                put(img, px, py, c)
    return f


def suckers(c):
    def f(img, s, x0, x1, cy, h, n):
        if n < 32:
            return
        for k in range(3):
            put(img, x1 - 4 * s - k * 1.5 * s, cy + h * 0.35, c)
    return f


def skin_flap(c):
    """The Selazara's coat, slipping off behind it."""
    def f(img, s, x0, x1, cy, h, n):
        if n < 16:
            return
        for k in range(int(4 * s)):
            put(img, x0 + 6 * s - k, cy + h + 1 + k * 0.4, c)
    return f


def bristles(c):
    def f(img, s, x0, x1, cy, h, n):
        if n < 16:
            return
        L = x1 - x0
        for xi in range(int(x0 + L * 0.45), int(x0 + L * 0.8), 2):
            put(img, xi, cy - h - 2, c)
    return f


def lure(c):
    """The Rusiara's throat sac (its singing swim bladder)."""
    def f(img, s, x0, x1, cy, h, n):
        ellipse(img, x1 - 4 * s, cy + h * 0.75, 1.8 * s, 1.5 * s, c)
    return f


def scutes(c):
    def f(img, s, x0, x1, cy, h, n):
        L = x1 - x0
        step = max(2, int(3 * s))
        for xi in range(int(x0 + L * 0.2), int(x1 - 3 * s), step):
            put(img, xi, cy - h * 0.85 - 1, c)
            if n >= 32:
                put(img, xi, cy - h * 0.85 - 2, c)
    return f


LORE_FISH = {
    # Fresh water.
    "luchuka": {"name": "Luchuka", "profile": "long", "x0": 5, "x1": 22, "h": 3.2, "back": "green_dk", "side": "pine", "belly": "sand",
                "fin": "wood_dk", "tail": "round", "tail_size": 0.8, "dorsal": "none", "pattern": "spots", "spot_c": "sand", "spots": 8, "spot_to": 0.5,
                "before": [snout(8, "green_dk", 0.9)], "after": [scutes("pine")]},
    "zanfuku": {"name": "Zanfuku", "x0": 6, "x1": 26, "h": 5.5, "back": "wood_dk", "side": "wood", "belly": "sand", "fin": "wood_dk",
                "dorsal": "spiky", "pattern": "spots", "spot_c": "wood_dk", "spots": 5, "spot_to": 0.35, "eye": 2, "disc": "tan", "eye_back": 4},
    "hotasol": {"name": "Hotasol", "profile": "round", "x0": 9, "x1": 25, "h": 8, "back": "pine", "side": "green_dk", "belly": "gold",
                "fin": "pine", "tail": "fan", "dorsal": "spiky", "pattern": "glow", "spot_c": "yellow", "spots": 10, "spot_from": 0.55, "eye": 1.5},
    "piratu": {"name": "Piratu", "profile": "long", "x0": 4, "x1": 28, "h": 3.6, "back": "cruro_dk", "side": "cruro", "belly": "rust",
               "fin": "rust", "tail": "round", "tail_size": 0.8, "dorsal": "none", "pattern": "bands", "band_c": "cruro_dk", "band_w": 2.5,
               "back_to": 0.45, "belly_from": 0.6},
    "piraspa": {"name": "Piraspa", "profile": "round", "x0": 9, "x1": 25, "h": 8, "back": "grey", "side": "grey", "belly": "orange_dk",
                "fin": "ink", "tail": "fan", "dorsal": "small", "pattern": "bands", "band_c": "gold", "band_w": 1.5, "eye": 1.5,
                "before": [barb("ink")], "after": [teeth()]},
    "botoruka": {"name": "Botoruka", "profile": "blunt", "x0": 5, "x1": 23, "h": 4.6, "back": "pink", "side": "pink_lt", "belly": "skin_lt",
                 "fin": "pink", "tail": "fluke", "dorsal": "small", "before": [melon("pink_lt"), snout(6, "pink_lt", 0.7), frills("pink_hot")]},
    "nykuma": {"name": "Nykuma", "profile": "blunt", "x0": 6, "x1": 23, "h": 4.6, "back": "grey_dk", "side": "grey", "belly": "grey_lt",
               "fin": "grey_dk", "tail": "round", "dorsal": "none", "pattern": "spots", "spot_c": "grey_lt", "spots": 6, "spot_to": 0.5,
               "before": [horse_head("grey", "grey_dk")], "after": [mane("white", "grey_dk")], "eye_back": -1.5, "eye_up": 1.25},
    "topiela": {"name": "Topiela", "profile": "blunt", "x0": 6, "x1": 26, "h": 4.8, "back": "pine", "side": "green_dk", "belly": "grey",
                "fin": "pine", "tail": "round", "dorsal": "none", "pattern": "spots", "spot_c": "pine", "spots": 9, "belly_fin": False,
                "before": [legs("pine")], "eye_up": 0.6},
    "rusiara": {"name": "Rusiara", "x0": 9, "x1": 26, "h": 5.6, "back": "navy", "side": "blue_dk", "belly": "grey_lt", "fin": "grey",
                "tail": "fan", "dorsal": "sail", "sail_at": 0.45, "eye": 1.2, "before": [lure("pink_lt")]},
    "salauo": {"name": "Salauo", "profile": "long", "x0": 6, "x1": 26, "h": 3.4, "back": "ink", "side": "navy_dk", "belly": "orange",
               "fin": "orange", "tail": "round", "dorsal": "none", "pattern": "spots", "spot_c": "gold", "spots": 10, "spot_to": 0.6,
               "before": [legs("orange", (0.45, 0.65))], "after": [steam("grey_lt")], "belly_fin": False},
    "trutawa": {"name": "Trutawa", "x0": 6, "x1": 26, "h": 4.6, "back": "green_dk", "side": "grey", "belly": "sand", "fin": "wood",
                "dorsal": "small", "pattern": "stripe", "band_c": "pink_lt", "after": [], "before": [wings("wood", "wood_dk")],
                "spots": 6, "spot_c": "ink"},
    "rakili": {"name": "Rakili", "profile": "blunt", "x0": 8, "x1": 25, "h": 5, "back": "wood", "side": "tan", "belly": "sand",
               "fin": "orange", "tail": "round", "dorsal": "none", "pattern": "spots", "spot_c": "blue", "spots": 7,
               "before": [hump("wood")], "eye": 1},
    "kumurso": {"name": "Kumurso", "profile": "blunt", "x0": 7, "x1": 25, "h": 6.2, "back": "pine", "side": "green_dk", "belly": "grey_lt",
                "fin": "pine", "tail": "round", "dorsal": "small", "pattern": "glow", "spot_c": "green", "spots": 9, "spot_from": 0.5, "eye": 1.2},
    "tarukapa": {"name": "Tarukapa", "shape": "turtle", "x0": 6, "x1": 23, "dome": 8, "skin": "green_dk", "shell": "pine", "shell_dk": "teal_dk",
                 "plate": "sand", "beak": "gold", "dish": True, "hands": True},
    # Salt water.
    "gufajira": {"name": "Gufajira", "x0": 4, "x1": 29, "h": 4.8, "back": "navy_dk", "side": "grey_dk", "belly": "grey_lt", "fin": "navy_dk",
                 "tail": "fluke", "dorsal": "small", "pattern": "spots", "spot_c": "grey_lt", "spots": 10, "spot_to": 0.45, "eye_back": 7, "eye_up": -0.1,
                 "after": [spout("white")]},
    "lyngame": {"name": "Lyngame", "shape": "turtle", "x0": 4, "x1": 24, "dome": 9, "skin": "cruro", "shell": "navy", "shell_dk": "navy_dk",
                "plate": "sand", "flippers": True, "beak": "gold", "seaweed": ["green", "green_dk", "white", "tan"]},
    "ambiru": {"name": "Ambiru", "x0": 8, "x1": 24, "h": 5, "back": "grey", "side": "grey_lt", "belly": "white", "fin": "grey",
               "tail": "three", "dorsal": "small", "eye": 1, "before": [beak("gold", 4)]},
    "bozumola": {"name": "Bozumola", "profile": "round", "x0": 9, "x1": 26, "h": 9, "back": "navy_dk", "side": "grey_dk", "belly": "grey",
                 "fin": "navy_dk", "tail": "none", "dorsal": "none", "belly_fin": False, "eye": 2.2, "eye_back": 5,
                 "before": [lambda img, s, x0, x1, cy, h, n: (poly(img, [(x0 + 6 * s, cy - h + 1), (x0 + 9 * s, cy - h - 5 * s), (x0 + 11 * s, cy - h + 2)], "navy_dk"),
                                                             poly(img, [(x0 + 6 * s, cy + h - 1), (x0 + 9 * s, cy + h + 5 * s), (x0 + 11 * s, cy + h - 2)], "navy_dk"),
                                                             rect(img, x0 - 1 * s, cy - h * 0.6, x0 + 1 * s, cy + h * 0.6, "navy_dk"))],
                 "after": [suckers("pink_lt"), ink("ink")]},
    "dugoshi": {"name": "Dugoshi", "profile": "blunt", "x0": 5, "x1": 25, "h": 5.2, "back": "wood_dk", "side": "wood", "belly": "skin_lt",
                "fin": "wood_dk", "tail": "fluke", "dorsal": "none", "after": [tusks("white", 6)]},
    "galokamp": {"name": "Galokamp", "x0": 10, "x1": 24, "h": 5, "back": "red_dk", "side": "red", "belly": "orange", "fin": "purple",
                 "tail": "fan", "tail_size": 1.2, "dorsal": "sail", "sail_at": 0.3, "dorsal_c": "purple", "eye": 1, "before": [comb("red", "red")]},
    "serrame": {"name": "Serrame", "profile": "long", "x0": 6, "x1": 22, "h": 3.4, "back": "navy", "side": "grey_dk", "belly": "grey_lt",
                "fin": "navy", "tail": "fork", "dorsal": "sail", "sail_at": 0.55, "before": [saw(9, "grey")], "after": [saw_teeth(9)]},
    "tainhamu": {"name": "Tainhamu", "x0": 7, "x1": 25, "h": 6, "back": "grey_dk", "side": "grey", "belly": "grey_lt", "fin": "grey_dk",
                 "tail": "fork", "dorsal": "spiky", "pattern": "stripe", "band_c": "grey_lt", "eye": 1.2, "before": [pouch("sand")]},
    "nutaranha": {"name": "Nutaranha", "profile": "long", "x0": 4, "x1": 27, "h": 2.8, "back": "plum_dk", "side": "purple", "belly": "pink",
                  "fin": "plum_dk", "tail": "point", "dorsal": "ridge", "belly_fin": False, "after": [threads("grey_lt")]},
    "tobilula": {"name": "Tobilula", "x0": 7, "x1": 25, "h": 4.2, "back": "blue_dk", "side": "blue", "belly": "white", "fin": "cyan",
                 "tail": "fork", "dorsal": "none", "after": [wings("cyan", "white")]},
    "samiena": {"name": "Samiena", "x0": 5, "x1": 27, "h": 4.8, "back": "wood_dk", "side": "tan", "belly": "sand", "fin": "wood_dk",
                "tail": "fork", "dorsal": "small", "pattern": "spots", "spot_c": "wood_dk", "spots": 12, "spot_to": 0.6,
                "after": [bristles("ink"), teeth()]},
    "seijau": {"name": "Seijau", "profile": "blunt", "x0": 6, "x1": 26, "h": 6, "back": "wood_dk", "side": "grey_dk", "belly": "sand",
               "fin": "wood_dk", "tail": "round", "dorsal": "small", "pattern": "spots", "spot_c": "grey", "spots": 9, "spot_to": 0.45,
               "eye": 1, "after": [tusks("sand", 6), whiskers("grey_lt")]},
    "selazara": {"name": "Selazara", "profile": "blunt", "x0": 6, "x1": 25, "h": 6, "back": "grey_dk", "side": "grey", "belly": "grey_lt",
                 "fin": "grey_dk", "tail": "fluke", "dorsal": "none", "pattern": "spots", "spot_c": "navy", "spots": 8, "eye": 2, "eye_back": 4,
                 "after": [skin_flap("sand")]},
    "ormorea": {"name": "Ormorea", "profile": "long", "x0": 3, "x1": 27, "h": 3, "back": "pine", "side": "green_dk", "belly": "sand",
                "fin": "pine", "tail": "point", "dorsal": "ridge", "belly_fin": False, "pattern": "rings", "spot_c": "gold", "spots": 10,
                "after": [teeth()]},
    "medgarupa": {"name": "Medgarupa", "profile": "blunt", "x0": 6, "x1": 26, "h": 7, "back": "wood_dk", "side": "wood", "belly": "tan",
                  "fin": "wood_dk", "tail": "round", "dorsal": "spiky", "pattern": "spots", "spot_c": "wood_dk", "spots": 10, "eye": 1.2,
                  "before": [ears("wood_dk")]},
    "kasabodi": {"name": "Kasabodi", "x0": 8, "x1": 25, "h": 5, "back": "ink", "side": "navy_dk", "belly": "white", "fin": "blue_dk",
                 "tail": "round", "dorsal": "small", "dorsal_c": "blue_dk", "back_to": 0.5, "belly_from": 0.55, "eye": 1},
}


def build_fish():
    out = {}
    for fid, spec in list(FISH.items()) + [("fihi", None)]:
        for n, label in ((12, "marker12"), (16, "icon16"), (32, "big32")):
            img = draw_fihi(n) if fid == "fihi" else draw_fish(spec, n)
            # Its Hash variant (issue #48).
            save(hashify(img, n), os.path.join(OUT, "fish", "fish_hash_%s_%s.png" % (fid, label)))
            save(img, os.path.join(OUT, "fish", "fish_%s_%s.png" % (fid, label)))
            out[(fid, n)] = img
    for fid, spec in FISH_PLAIN.items():
        for n, label in ((12, "marker12"), (16, "icon16"), (32, "big32")):
            img = draw_fish(spec, n)
            save(img, os.path.join(OUT, "fish", "fish_%s_%s.png" % (fid, label)))
            out[(fid, n)] = img
    # The World Lore's new fish (issue #484), with no Hash variant yet.
    for fid, spec in LORE_FISH.items():
        for n, label in ((12, "marker12"), (16, "icon16"), (32, "big32")):
            img = draw_lore_fish(spec, n)
            save(img, os.path.join(OUT, "fish", "fish_%s_%s.png" % (fid, label)))
            out[(fid, n)] = img
    return out


# --- Land game markers (issue #262) ---------------------------------------------------------------
# 12 x 12, like the fish marker: what a land game draws where its fish game
# draws the fish. Sinoi (grey hair, blue overalls, seen from the side or
# above alike), his rowboat (seen from above, him in it) and a beast's dark
# shadow (the wozens that Scare Them Off chases back).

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


def build_land_markers():
    for name, img in (("sinoi", draw_marker_sinoi()), ("boat", draw_marker_boat()), ("beast", draw_marker_beast())):
        save(img, os.path.join(OUT, "land", "hero_%s_marker12.png" % name))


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
    elif name == "loose_pearl":
        disc(img, 8, 9, 3.5, "white")
        disc(img, 7, 8, 1.2, "pink_lt")
        put(img, 10, 11, "grey_lt")
    return outline(img, "ink")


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

def ridge(img, base, top, color, seed, rough=0.5, x0=0, x1=W - 1, peak=None):
    """A land silhouette from y `top` (highest) down to `base`, filled."""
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


def trees(img, base, color, seed, x0=0, x1=W - 1, size=(4, 8), gap=(2, 5)):
    rng = random.Random(seed)
    x = x0
    while x < x1:
        h = rng.randint(*size)
        poly(img, [(x, base), (x + h * 0.45, base - h), (x + h * 0.9, base)], color)
        x += rng.randint(*gap)


def clouds(img, seed, count, y0, y1, colors=("white", "grey_lt")):
    rng = random.Random(seed)
    for _ in range(count):
        cx, cy = rng.randint(0, W), rng.randint(y0, y1)
        w = rng.randint(14, 32)
        for k in range(4):
            disc(img, (cx + k * w / 4) % W, cy - rng.randint(0, 3), rng.randint(3, 6), colors[0])
        rect(img, cx, cy, cx + w, cy + 2, colors[1])


def water_frames(top, deep, mid, light, sparkle, seed, frames=4, calm=False):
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
    L = {k: new(W, H) for k in ("sky", "clouds", "far", "near", "fg")}
    bands(L["sky"], 0, HORIZON, ["blue_dk", "blue", "pink_lt", "tan"])
    disc(L["sky"], 140, HORIZON - 14, 9, "yellow")
    clouds(L["clouds"], 3, 7, 20, 80, ("white", "pink_lt"))
    ridge(L["far"], HORIZON, HORIZON - 16, "green_dk", 5, x0=60, x1=W - 1)
    houses(L["far"], HORIZON, 6, 70, 176)
    tower(L["far"], 96, HORIZON - 6, 18)
    tower(L["far"], 150, HORIZON - 5, 14)
    disc(L["far"], 124, HORIZON - 8, 4, "cyan")  # the Sanbi Fish Fountain, far off
    dock(L["near"], 0, 72, STAND)
    rect(L["near"], 48, STAND - 13, 49, STAND, "wood_dk")    # drying rack
    rect(L["near"], 64, STAND - 13, 65, STAND, "wood_dk")
    line(L["near"], 48, STAND - 12, 65, STAND - 12, "wood_dk")
    for k in range(4):
        rect(L["near"], 51 + k * 3, STAND - 11, 52 + k * 3, STAND - 7, "grey")
    rect(L["fg"], 70, STAND - 4, 73, STAND + 22, "wood_dk")   # a post in front
    water = water_frames(HORIZON, "navy_dk", "blue_dk", "blue", "white", 9)
    return L, water, {"stand_x": 36, "vantage": "shore"}


@spot("sanbi_bay", "Out in Sanbi's bay by boat: the Triangle peninsula and a coast tower on the horizon.", "boat")
def bg_sanbi_bay():
    L = {k: new(W, H) for k in ("sky", "clouds", "far", "near", "fg")}
    bands(L["sky"], 0, HORIZON, ["blue_dk", "blue", "cyan", "grey_lt"])
    clouds(L["clouds"], 11, 6, 15, 70)
    ridge(L["far"], HORIZON, HORIZON - 10, "pine", 12, x0=110, x1=W - 1)
    for k, x in enumerate((122, 140, 158)):
        poly(L["far"], [(x, HORIZON - 4), (x + 5, HORIZON - 12 - k * 2), (x + 10, HORIZON - 4)], "grey_dk")
    tower(L["far"], 170, HORIZON - 8, 12)
    ridge(L["far"], HORIZON, HORIZON - 5, "grey_dk", 13, x0=0, x1=50)
    water = water_frames(HORIZON, "navy_dk", "blue_dk", "blue", "white", 14)
    return L, water, {"stand_x": 44, "vantage": "boat"}


@spot("deltacross", "Deltacross: a calm river delta between two villages, forest behind, reeds on the bank.", "shore")
def bg_deltacross():
    L = {k: new(W, H) for k in ("sky", "clouds", "far", "near", "fg")}
    bands(L["sky"], 0, HORIZON, ["blue", "cyan", "grey_lt", "sand"])
    clouds(L["clouds"], 21, 5, 18, 60)
    ridge(L["far"], HORIZON, HORIZON - 14, "pine", 22)
    trees(L["far"], HORIZON, "teal_dk", 23, size=(6, 12))
    for x in (30, 132):
        houses(L["far"], HORIZON + 2, x, x, x + 22, wall="wood", roof="wood_dk", tall=(4, 6))
    poly(L["near"], [(0, STAND - 2), (64, STAND), (58, STAND + 8), (0, STAND + 10)], "green_dk")
    rect(L["near"], 0, STAND - 2, 62, STAND, "green")
    reeds(L["fg"], 0, 26, STAND + 6, 24)
    reeds(L["fg"], 150, 180, STAND + 18, 25)
    water = water_frames(HORIZON, "navy_dk", "teal_dk", "grey_dk", "grey_lt", 26, calm=True)
    return L, water, {"stand_x": 36, "vantage": "shore"}


@spot("flatland_lake", "Lukewarm Lake, by Flatland, home of the Fihi: deep cold water under Fuhrair's snowy peaks.", "boat")
def bg_flatland_lake():
    L = {k: new(W, H) for k in ("sky", "clouds", "far", "near", "fg")}
    bands(L["sky"], 0, HORIZON, ["navy", "blue_dk", "blue", "grey_lt"])
    clouds(L["clouds"], 31, 4, 10, 40)
    ridge(L["far"], HORIZON, HORIZON - 52, "grey_dk", 32, rough=0.8, peak=(50, 40, 0.6))
    for x in range(W):
        for y in range(HORIZON - 60, HORIZON - 30):
            if L["far"].getpixel((x, y))[3] and (y < HORIZON - 40 or (x * 7 + y) % 5 == 0):
                put(L["far"], x, y, "white")
    ridge(L["far"], HORIZON, HORIZON - 12, "pine", 33)
    trees(L["far"], HORIZON, "teal_dk", 34, size=(5, 9))
    water = water_frames(HORIZON, "navy_dk", "navy", "blue_dk", "grey_lt", 35, calm=True)
    return L, water, {"stand_x": 44, "vantage": "boat"}


@spot("endlessfog", "Endlessfog island from the sea: warm, wet, always misty; Endlessboil steams on the mountain.", "boat")
def bg_endlessfog():
    L = {k: new(W, H) for k in ("sky", "clouds", "far", "near", "fg")}
    bands(L["sky"], 0, HORIZON, ["grey_dk", "grey", "grey_lt", "grey_lt"])
    ridge(L["far"], HORIZON, HORIZON - 40, "green_dk", 41, rough=0.6, x0=70, x1=W - 1, peak=(130, 30, 0.5))
    trees(L["far"], HORIZON, "pine", 42, x0=70, size=(4, 8))
    for k in range(5):
        disc(L["far"], 127 + (k % 2) * 3, HORIZON - 50 - k * 7, 3 + k, "white")   # steam off the boiling lake
    # The fog is its own layer (code drifts it like the clouds): low banks
    # across the island and the water.
    rng = random.Random(43)
    for k in range(9):
        y = rng.randint(HORIZON - 26, HORIZON + 6)
        x = rng.randint(0, W)
        w = rng.randint(30, 60)
        for j in range(0, w, 6):
            disc(L["clouds"], (x + j) % W, y, rng.randint(3, 5), "white")
    water = water_frames(HORIZON, "teal_dk", "grey_dk", "grey", "grey_lt", 44, calm=True)
    return L, water, {"stand_x": 44, "vantage": "boat"}


# --- Seasons (issue #154) ------------------------------------------------------------------------
# The Vraki months are the seasons (Asa spring, Paulin summer, Moacir fall,
# Adrian winter). Every spot above is drawn in summer; the other three are
# placeholder recolours of it: spring greens with blossom, fall's oranges
# and rusts (the pines stay green), winter's bare greys with snow on every
# top edge and a greyer sky and water. Spots in MILD_WINTER (warm places)
# get no snow. The files are bg_<spot>_<season>_<layer>.png and
# bg_<spot>_<season>_water; summer is the plain bg_<spot>_<layer>.

SEASONS = ["spring", "fall", "winter"]
MILD_WINTER = {"endlessfog"}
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
            json.dump({"about": about, "vantage": vantage, "size": {"w": W, "h": H}, "horizon": HORIZON,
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


def letter_reply(up):
    """The shark's answer (issue #399): no words, Sinoi can't read. A
    charcoal thumbs up (more time) or thumbs down, 140 x 104."""
    img = new(140, 104)
    thumb = _sketch(_thumb(up).resize((80, 88), Image.NEAREST), 400 if up else 401)
    img.alpha_composite(thumb, (30, 8))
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

def scaled(img, k):
    return img.resize((img.width * k, img.height * k), Image.NEAREST)


def compose_scene(L, water_img, frame, info, sinoi=None, rod=None, tip=None, boat=None, bob=0, height=H, offset=0):
    """The spot at full size, Sinoi (and boat) placed, offset vertically."""
    img = new(W, H, RGB["ink"])
    for layer in ("sky", "clouds", "far"):
        img.alpha_composite(L[layer] if layer != "clouds" else _shift(L[layer], frame * 3))
    img.alpha_composite(water_img)
    img.alpha_composite(L["near"])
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
    img.alpha_composite(L["fg"])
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
    # 4. Each spot, full 180 x 400, and as it shows on a 180 x 400 and a 180 x 320 phone.
    wait_i = next(i for i, f in enumerate(_frames_index(body_tags)) if f[0] == "wait")
    reel_i = next(i for i, f in enumerate(_frames_index(body_tags)) if f[0] == "reel")
    boat_for = {"shore": None, "boat": None}
    tiles = []
    for name, (L, water, info, vantage) in spots.items():
        boat = None
        if vantage == "boat":
            boat = boats["sanbi_boat" if name in ("endlessfog",) else ("skiff" if name == "sanbi_bay" else "rowboat")]
        body, rod = _frame(body_tags, rod_tags, reel_i)
        full = compose_scene(L, water[0], 0, info, body, rod, tips[reel_i], boat)
        save(scaled(full, 2), os.path.join(DOCS, "spot_%s_full.png" % name))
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
    build_loan_shark()
    build_forway_guard()
    build_roundie()
    build_reactions()
    build_cruro()
    build_menu_scene()
    build_bobber()
    build_gear()
    fish = build_fish()
    build_land_markers()
    build_grill()
    build_junk()
    boats = build_boats()
    spots = build_spots()
    build_intro()
    build_taken()
    build_bedtime()
    if "--no-previews" not in sys.argv:
        build_previews(body_tags, rod_tags, tips, holds, fish, boats, spots)
    print("wrote mock art to %s and previews to %s" % (os.path.relpath(OUT, ROOT), os.path.relpath(DOCS, ROOT)))


if __name__ == "__main__":
    main()
