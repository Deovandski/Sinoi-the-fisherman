#!/usr/bin/env python3
"""The Time Keeper's picture for the game (issue #491).

    python3 tools/time_keeper_art.py                         # fetches from GitHub
    python3 tools/time_keeper_art.py --lore ../HusbandOutWorld

The game's Time Keeper is the series' own picture (HusbandOutWorld
Legacy/Public/images/048.png, the illustration the website shows too), shrunk
so its dial is exactly as big as each Time Keeper in the game, and the game
draws only the lit half timehunk and the dimmed rest on top of it
(scripts/ui/time_keeper_watch.gd), as the series' website does. The picture
and where its dial sits in it are 'picture' and 'dial' in
game/data/time_keeper.json, the one source.

It writes game/assets/lore/time_keeper_<radius>.png for every dial radius in
SIZES (the radius TimeKeeperWatch.new() is given). A new size of watch in the
game needs its radius here and this script run again; the watch falls back to
its drawn pixel dial for a size that has no picture.
"""
import argparse
import io
import json
import os
import urllib.parse
import urllib.request

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = "https://raw.githubusercontent.com/Deovandski/HusbandOutWorld/main/"
DATA = os.path.join(ROOT, "game", "data", "time_keeper.json")
OUT = os.path.join(ROOT, "game", "assets", "lore")
# The map's place pop-up (7), a trip's top bar (10) and the Time Keeper panel (36).
SIZES = (7, 10, 36)


def load(rel, lore):
    if lore:
        return Image.open(os.path.join(lore, rel)).convert("RGBA")
    url = RAW + urllib.parse.quote(rel)
    with urllib.request.urlopen(url, timeout=120) as r:
        return Image.open(io.BytesIO(r.read())).convert("RGBA")


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--lore", help="a local clone of Deovandski/HusbandOutWorld (default: fetch from GitHub)")
    args = ap.parse_args()
    tk = json.load(open(DATA, encoding="utf-8"))
    pic, dial = tk["picture"], tk["dial"]
    src = load(pic["source"], args.lore)
    if src.size != (pic["w"], pic["h"]):
        raise SystemExit(f"{pic['source']} is {src.size}, time_keeper.json says {pic['w']} x {pic['h']}")
    os.makedirs(OUT, exist_ok=True)
    for r in SIZES:
        s = r / dial["outer"]
        size = (round(pic["w"] * s), round(pic["h"] * s))
        # Shrink in steps (a big jump in one go loses the thin silver lines).
        img = src
        while img.size[0] > size[0] * 3:
            img = img.resize((img.size[0] // 2, img.size[1] // 2), Image.LANCZOS)
        img = img.resize(size, Image.LANCZOS)
        # Pixel art: no half-see-through edge pixels.
        a = img.getchannel("A").point(lambda v: 255 if v >= 128 else 0)
        img.putalpha(a)
        path = os.path.join(OUT, f"time_keeper_{r}.png")
        img.save(path)
        print(f"{os.path.relpath(path, ROOT)}  {size[0]} x {size[1]}")


if __name__ == "__main__":
    main()
