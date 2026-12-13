#!/usr/bin/env python3
"""Screenshots of a finished version, taken from that version's own code (issue #234).

    python3 tools/history_screens.py 0.2     # one version
    python3 tools/history_screens.py --all   # every finished version
                                             # (needs godot, xvfb-run, Pillow and the full git history)

The History page (site/history.html) shows each version's screenshots. The
version being built now gets its pictures from tools/site_screens.py, on
today's code. A finished version's pictures come from the game as it was at
one pull request (Deovandski, 2026-12-04: "0.2.x screenshots are still wrong.
Use the code from PR #124. For 0.1.x use pr #40"), named in that version's
"shots" in tools/site_parts/history.json:

    "shots": {"pr": 124, "merged": "2026-12-03", "commit": "c34bf38",
              "script": "tools/history_screens/pr124.gd"}

This script checks out that commit in a temporary git worktree, copies the
capture script into its game/tests/ (old builds don't have one, and today's
wouldn't fit their code), opens the game there under a virtual display, and
puts the version's banner on each picture (tools/site_screens.py's stamp():
`banner` in its history.json entry, else PRE-PRODUCTION, what every version
before #666 was). The pictures replace site/img/screens/<version>/, one per entry in
that version's "screens". Nothing in the checkout is kept.

The pictures are the record, so normally nothing reruns this. It's here so a
set can be taken again from the same build if a picture is ever lost, and as
the template for the next version (see "History page" in CLAUDE.md).
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from site_screens import OLD_BANNER, stamp  # noqa: E402

HISTORY = os.path.join(ROOT, "tools", "site_parts", "history.json")
SCENE = """[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://tests/_history_screens.gd" id="1"]

[node name="HistoryScreens" type="Node"]
script = ExtResource("1")
"""


def run(cmd, cwd=None, timeout=600):
    r = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=timeout)
    if r.returncode != 0:
        sys.exit(f"{' '.join(cmd)} failed:\n{r.stdout[-2000:]}\n{r.stderr[-2000:]}")
    return r


def take(version: dict) -> None:
    shots = version.get("shots")
    if not shots or not shots.get("commit") or not shots.get("script"):
        sys.exit(f"{version['id']}: no 'shots' with a commit and a script in history.json "
                 "(the version being built now uses tools/site_screens.py)")
    work = tempfile.mkdtemp(prefix="history_screens_")
    tree, raw = os.path.join(work, "tree"), os.path.join(work, "raw")
    os.makedirs(raw)
    run(["git", "worktree", "add", "--detach", tree, shots["commit"]], cwd=ROOT)
    try:
        game = os.path.join(tree, "game")
        shutil.copy(os.path.join(ROOT, shots["script"]), os.path.join(game, "tests", "_history_screens.gd"))
        with open(os.path.join(game, "tests", "_history_screens.tscn"), "w") as f:
            f.write(SCENE)
        # The first open imports the art; a fresh checkout has none imported yet.
        subprocess.run(["godot", "--headless", "--path", game, "--import"], capture_output=True, timeout=600)
        r = run(["xvfb-run", "-a", "godot", "--path", game, "--rendering-driver", "opengl3",
                 "res://tests/_history_screens.tscn", "--", raw])
        if "SCRIPT ERROR" in r.stdout + r.stderr:
            print("warning: the game printed a SCRIPT ERROR; look at the pictures", file=sys.stderr)
        out = os.path.join(ROOT, "site", "img", "screens", version["id"])
        names = [s["file"] for s in version["screens"]]
        missing = [n for n in names if not os.path.exists(os.path.join(raw, n))]
        if missing:
            sys.exit(f"{version['id']}: the capture script made no {', '.join(missing)}")
        os.makedirs(out, exist_ok=True)
        for old in os.listdir(out):
            os.remove(os.path.join(out, old))
        for n in names:
            stamp(os.path.join(raw, n), os.path.join(out, n), version.get("banner", OLD_BANNER))
        print(f"{version['id']}: {len(names)} pictures from #{shots['pr']} ({shots['commit']}) in site/img/screens/{version['id']}/")
    finally:
        run(["git", "worktree", "remove", "--force", tree], cwd=ROOT)
        shutil.rmtree(work, ignore_errors=True)


def main() -> None:
    args = sys.argv[1:]
    if not args:
        sys.exit(__doc__)
    versions = json.load(open(HISTORY, encoding="utf-8"))["versions"]
    if args == ["--all"]:
        chosen = [v for v in versions if v.get("shots")]
    else:
        chosen = [v for v in versions if v["id"] in args]
        if len(chosen) != len(args):
            sys.exit(f"unknown version in {args}; history.json has {[v['id'] for v in versions]}")
    for v in chosen:
        take(v)
    print("Now run python3 tools/sync_site.py (picture sizes are read from the files).")


if __name__ == "__main__":
    main()
