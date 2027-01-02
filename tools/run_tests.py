#!/usr/bin/env python3
"""Run the game's tests side by side: every core plays a different one, each with a user folder of its own.

    python3 tools/run_tests.py                        # all of them, as many at once as the machine has cores
    python3 tools/run_tests.py road_guards city_view  # just those with these words in their name
    python3 tools/run_tests.py --shard 2/4            # the second of four even parts (CI plays each on its own machine)
    python3 tools/run_tests.py --list                 # what would run, longest first
    python3 tools/run_tests.py --check                # is every test scene in game/tests/suite.json? (CI)
    python3 tools/run_tests.py --junit tests.xml      # the results as a file too, for the badge on the README (CI)
    python3 tools/run_tests.py --coverage game.lcov   # on a copy of the game that counts the lines they reach (CI)

Every game/tests/test_*.gd runs by itself: a new one needs no line anywhere. A test scene (.tscn) needs its line in
game/tests/suite.json, which says the words it prints when it passes; --check fails on one that's in neither list there.

Import the project first (godot --headless --path game --import). Godot is $GODOT, else ~/godot/godot
(tools/get_godot.py), else `godot` on your PATH.

A test passes when it exits with 0, prints its words (a scene), and logs no error on the way: a script error, a format
string that didn't fit, a lambda whose node was freed (#636). What a failed one printed is shown at the end.

The game's clock is Godot's fixed one (--fixed-fps 60): each frame is 1/60 s however long it took, so nothing waits for
the real clock and a busy machine can't change a result. A test that reads the real clock (Time.get_ticks_msec) says
`"clock": "real"` in suite.json.
"""
import argparse
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import time
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor, as_completed

import gd_coverage

ROOT = pathlib.Path(__file__).resolve().parent.parent
TESTS = ROOT / "game/tests"
ERRORS = re.compile(r"SCRIPT ERROR|Parse Error|String formatting error|Lambda capture at index")
USUAL = 3        # seconds a test takes when suite.json doesn't say
LONGEST = 600    # seconds before a test counts as stuck


def suite() -> dict:
    return json.loads((TESTS / "suite.json").read_text(encoding="utf-8"))


def languages() -> list:
    """The game's languages, from the game's own list."""
    text = (ROOT / "game/scripts/autoload/languages.gd").read_text(encoding="utf-8")
    codes = re.findall(r'^\t"(\w+)":', re.search(r"^const LIST\b.*?^}", text, re.M | re.S)[0], re.M)
    if len(codes) < 2:
        sys.exit("run_tests: no languages found in game/scripts/autoload/languages.gd")
    return codes


def every_test() -> list:
    """Each run: its name, Godot's arguments, the words a scene prints, seconds, and which clock."""
    data = suite()
    runs = [{"name": f.stem, "args": ["-s", f"res://tests/{f.name}"], "ok": "", "seconds": data["seconds"].get(f.stem, USUAL),
             "clock": "fixed"} for f in sorted(TESTS.glob("test_*.gd"))]
    for s in data["scenes"]:
        langs = languages() if s.get("languages") == "all" else s.get("languages", [""])
        for lang in langs:   # a run for each language, so they can go side by side
            args = [*s.get("args", []), *([lang] if lang else [])]
            runs.append({"name": " ".join([s["scene"], *args]), "ok": s["ok"], "seconds": s.get("seconds", USUAL),
                         "args": [f"res://tests/{s['scene']}.tscn", *(["--", *args] if args else [])], "clock": s.get("clock", "fixed")})
    return sorted(runs, key=lambda r: (-r["seconds"], r["name"]))


def part(runs: list, which: int, of: int) -> list:
    """The longest first, each to the part with the least to do so far: always the same split."""
    parts = [[0.0, []] for _ in range(of)]
    for r in runs:
        least = min(parts, key=lambda p: p[0])
        least[0] += r["seconds"]
        least[1].append(r)
    return parts[which - 1][1]


def check() -> None:
    data = suite()
    known = {s["scene"] for s in data["scenes"]} | set(data["by_hand"])
    there = {f.stem for f in TESTS.glob("*.tscn")}
    scripts = {f.stem for f in TESTS.glob("test_*.gd")}
    bad = [f"game/tests/{n}.tscn is in no list: add it to \"scenes\" (CI runs it) or \"by_hand\"" for n in sorted(there - known)]
    bad += [f"{n} is listed, but there's no game/tests/{n}.tscn" for n in sorted(known - there)]
    bad += [f"{n} has seconds, but there's no game/tests/{n}.gd" for n in sorted(set(data["seconds"]) - scripts)]
    if bad:
        sys.exit("game/tests/suite.json:\n  " + "\n  ".join(bad))
    print(f"suite.json: {len(scripts)} test scripts and {len(data['scenes'])} scenes run in CI, {len(data['by_hand'])} by hand")


def godot() -> str:
    for g in (os.environ.get("GODOT"), str(pathlib.Path.home() / "godot/godot"), shutil.which("godot")):
        if g and pathlib.Path(g).exists():
            return g
    sys.exit("run_tests: no Godot found (python3 tools/get_godot.py, or set GODOT)")


def play(exe: str, run: dict, copy=None) -> dict:
    home = tempfile.mkdtemp(prefix="sinoi-test-")   # user:// of its own: tests side by side never meet each other's saves
    clock = ["--fixed-fps", "60"] if run["clock"] == "fixed" else []
    game, more = (copy.game, {gd_coverage.NOTES: str(copy.notes)}) if copy else (ROOT / "game", {})
    start = time.monotonic()
    try:
        done = subprocess.run([exe, "--headless", *clock, "--path", str(game), *run["args"]], stdin=subprocess.DEVNULL,
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=LONGEST,
                              env={**os.environ, "XDG_DATA_HOME": home, "APPDATA": home, **more})
        out, code = done.stdout.decode("utf-8", "replace"), done.returncode
    except subprocess.TimeoutExpired as e:
        out, code = (e.stdout or b"").decode("utf-8", "replace"), None
    finally:
        shutil.rmtree(home, ignore_errors=True)
    why = []
    if code is None:
        why.append(f"still running after {LONGEST} s")
    elif code != 0:
        why.append(f"exit code {code}")
    if run["ok"] and run["ok"] not in out:
        why.append(f'never printed "{run["ok"]}"')
    if ERRORS.search(out):
        why.append("logged an error")
    return {**run, "took": time.monotonic() - start, "out": out, "why": ", ".join(why)}


def write_junit(path: str, results: list) -> None:
    """One testcase a run, in JUnit's XML: what Deovandski/Repo-Badges counts for the README."""
    root = ET.Element("testsuite", name="Sinoi the Fisherman", tests=str(len(results)), failures=str(sum(bool(r["why"]) for r in results)))
    for r in sorted(results, key=lambda r: r["name"]):
        case = ET.SubElement(root, "testcase", classname="game.tests", name=r["name"], time=f"{r['took']:.1f}")
        if r["why"]:
            ET.SubElement(case, "failure", message=r["why"])
    pathlib.Path(path).parent.mkdir(parents=True, exist_ok=True)
    ET.ElementTree(root).write(path, encoding="utf-8", xml_declaration=True)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("names", nargs="*", help="only the tests with one of these in their name")
    ap.add_argument("--shard", help="one part of several, such as 2/4")
    ap.add_argument("--jobs", type=int, default=os.cpu_count() or 1, help="how many at once (the number of cores)")
    ap.add_argument("--logs", help="keep what each test printed in this folder")
    ap.add_argument("--junit", help="write the results to this file, as JUnit XML")
    ap.add_argument("--coverage", help="count the lines of the game they reach, into this file, as LCOV (tools/gd_coverage.py)")
    ap.add_argument("--list", action="store_true", help="say what would run, and stop")
    ap.add_argument("--check", action="store_true", help="check game/tests/suite.json, and stop")
    a = ap.parse_args()
    if a.check:
        return check()
    runs = [r for r in every_test() if not a.names or any(n in r["name"] for n in a.names)]
    if not runs:
        sys.exit("run_tests: no test has that in its name")
    if a.shard:
        m = re.fullmatch(r"(\d+)/(\d+)", a.shard)
        if not m or not 1 <= int(m[1]) <= int(m[2]):
            sys.exit("run_tests: --shard is a part of the whole, such as 2/4")
        runs = part(runs, int(m[1]), int(m[2]))
    if a.list:
        print("\n".join(f"{r['seconds']:>4} s  {r['name']}" for r in runs))
        return print(f"{len(runs)} runs, about {sum(r['seconds'] for r in runs)} s one after another")
    if not (ROOT / "game/.godot/imported").exists():
        sys.exit("run_tests: import the project first: godot --headless --path game --import")
    copy = gd_coverage.Copy(ROOT / f"build/coverage/{os.getpid()}") if a.coverage else None
    exe, start, failed, results = godot(), time.monotonic(), [], []
    print(f"{len(runs)} runs, {a.jobs} at once", flush=True)
    with ThreadPoolExecutor(max(1, a.jobs)) as pool:
        for job in as_completed([pool.submit(play, exe, r, copy) for r in runs]):
            r = job.result()
            results.append(r)
            print(f"{'FAIL' if r['why'] else 'ok  '} {r['took']:6.1f} s  {r['name']}" + (f": {r['why']}" if r["why"] else ""), flush=True)
            if a.logs:
                folder = pathlib.Path(a.logs)
                folder.mkdir(parents=True, exist_ok=True)
                (folder / (re.sub(r"\W+", "_", r["name"]) + ".log")).write_text(r["out"], encoding="utf-8")
            if r["why"]:
                failed.append(r)
    if a.junit:
        write_junit(a.junit, results)
    if copy:
        ran, lines = copy.write(pathlib.Path(a.coverage))
        shutil.rmtree(copy.game.parent, ignore_errors=True)
    ci = os.environ.get("GITHUB_ACTIONS") == "true"
    for r in failed:
        print(f"\n===== {r['name']}: {r['why']} =====\n{r['out']}")
        if ci:
            print(f"::error title={r['name']}::{r['why']} (its output is above)")
    print(f"\n{len(runs) - len(failed)} of {len(runs)} passed in {time.monotonic() - start:.0f} s ({sum(r['took'] for r in results):.0f} s one after another)")
    if copy:
        print(f"They reach {ran} of the game's {lines} lines ({100 * ran / lines:.1f}%)")
    if failed:
        sys.exit("Failed: " + ", ".join(r["name"] for r in failed) + "\nAgain: python3 tools/run_tests.py " + " ".join(sorted({r["name"].split()[0] for r in failed})))


if __name__ == "__main__":
    main()
