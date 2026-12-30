#!/usr/bin/env python3
"""The pictures of the mini-games and the medals for Tight Lines, the magazine guide (issue #1167).

Runs game/tests/magazine_shots.tscn under a virtual display (xvfb-run) and writes game/assets/magazine/game_<id>.png,
land_<id>.png and medal_<id>.png. The website's copies (site/img/magazine/) are made by tools/sync_site.py.

    python3 tools/magazine_shots.py            # needs godot, xvfb-run and Pillow; then godot --import and sync_site.py

Run it after adding a fish game, a land game or an achievement (sync_site.py stops and says so when one has no
picture), or when a game's look changes. A picture that comes out the same is left alone.
"""
import pathlib
import subprocess
import sys
import tempfile

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import field_guide  # noqa: E402

OUT = ROOT / "game/assets/magazine"


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        run = subprocess.run(["xvfb-run", "-a", "godot", "--path", str(ROOT / "game"), "--rendering-driver", "opengl3",
                              "res://tests/magazine_shots.tscn", "--", tmp], capture_output=True, text=True, timeout=300)
        shots = sorted(pathlib.Path(tmp).glob("*.png"))
        if "MAGAZINE SHOTS" not in run.stdout or not shots:
            sys.stderr.write(run.stdout[-3000:] + run.stderr[-3000:])
            sys.exit("magazine_shots: no pictures")
        changed = 0
        for src in shots:
            # Medals keep their see-through corners; the games fill their square.
            mode = "RGBA" if src.name.startswith("medal_") else "RGB"
            small = pathlib.Path(tmp) / ("small_" + src.name + ".tmp")
            Image.open(src).convert(mode).save(small, "PNG", optimize=True)
            data, dest = small.read_bytes(), OUT / src.name
            if not dest.exists() or not field_guide.same_picture(dest.read_bytes(), data):
                dest.write_bytes(data)
                changed += 1
        for old in OUT.glob("*.png"):   # a game or an achievement that's gone
            if old.name.split("_")[0] in ("game", "land", "medal") and old.name not in {s.name for s in shots}:
                old.unlink()
                changed += 1
    print(f"magazine_shots: {len(shots)} pictures, {changed} changed")


if __name__ == "__main__":
    main()
