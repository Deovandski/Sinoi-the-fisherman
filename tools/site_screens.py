#!/usr/bin/env python3
"""Screenshots of the game for the website (issue #158).

Runs game/tests/site_screens.tscn under a virtual display (xvfb-run), then
puts a banner across the top of each screenshot (Deovandski, 2026-12-03:
"On those screenshots on the website do tag 'PRE-PRODUCTION' banner up top";
since #666, "Flip all tags from 'pre-production' to 'active development'":
ACTIVE DEVELOPMENT) and writes them to site/img/screens/<MAJOR.MINOR>/ (0.3/,
from config/version in game/project.godot). The banner is part of the
picture, so it stays when the picture is opened full size or shared.

    python3 tools/site_screens.py          # needs godot, xvfb-run and Pillow

Run it again whenever the screens change. Each version keeps its own folder
(Deovandski, 2026-12-04, issues #230 and #232), listed with its captions in
tools/site_parts/history.json: the newest version's pictures are the home
page's screenshots, and every version's are on the History page
(site/history.html), both written by tools/sync_site.py. When a version
ends, its pictures are frozen: this script's game/tests/site_screens.gd is
copied to tools/history_screens/pr<N>.gd and tools/history_screens.py takes
them from that commit (issue #234; "History page" in CLAUDE.md).
"""
import os
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import version  # noqa: E402

OUT = os.path.join(ROOT, "site", "img", "screens", version.base())
NAMES = ["home", "fight", "minigame", "town", "map", "journey", "market", "tailor", "calendar", "journal", "embassy"]
BANNER = "ACTIVE DEVELOPMENT"   # the version being built now (#666)
OLD_BANNER = "PRE-PRODUCTION"   # versions built before #666 keep theirs (history_screens.py)
BANNER_H = 34
RED = (228, 59, 68)
INK = (24, 20, 37)


def font(size):
    for path in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
                 "/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf",
                 "/Library/Fonts/Arial Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default(size)


def stamp(src, dst, banner=BANNER):
    shot = Image.open(src).convert("RGB")
    out = Image.new("RGB", (shot.width, shot.height + BANNER_H), RED)
    out.paste(shot, (0, BANNER_H))
    d = ImageDraw.Draw(out)
    # Hazard stripes at both ends, the word in the middle.
    for x in range(-BANNER_H, shot.width + BANNER_H, 24):
        if x < 34 or x > shot.width - 54:
            d.polygon([(x, BANNER_H), (x + 12, BANNER_H), (x + 12 + BANNER_H, 0), (x + BANNER_H, 0)], fill=INK)
    f = font(19)
    w = d.textlength(banner, font=f)
    d.rectangle([(shot.width - w) / 2 - 10, 4, (shot.width + w) / 2 + 10, BANNER_H - 5], fill=RED)
    d.text(((shot.width - w) / 2, 6), banner, font=f, fill=(255, 255, 255))
    d.line([(0, BANNER_H - 1), (shot.width, BANNER_H - 1)], fill=INK, width=2)
    out.save(dst, optimize=True)


def main():
    os.makedirs(OUT, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        cmd = ["xvfb-run", "-a", "godot", "--path", os.path.join(ROOT, "game"), "--rendering-driver", "opengl3",
               "res://tests/site_screens.tscn", "--", tmp]
        run = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
        missing = [n for n in NAMES if not os.path.exists(os.path.join(tmp, n + ".png"))]
        if missing:
            sys.stderr.write(run.stdout[-3000:] + run.stderr[-3000:])
            sys.exit("site_screens: no screenshot for %s" % ", ".join(missing))
        for n in NAMES:
            stamp(os.path.join(tmp, n + ".png"), os.path.join(OUT, n + ".png"))
    print("wrote %d screenshots to %s" % (len(NAMES), os.path.relpath(OUT, ROOT)))


if __name__ == "__main__":
    main()
