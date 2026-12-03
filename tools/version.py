#!/usr/bin/env python3
"""The game's version: MAJOR.MINOR by hand, PATCH counted by the build (issue #97).

People set MAJOR.MINOR in game/project.godot (config/version = "0.2") in a
PR, like any other change. The PATCH number is never written in the repo: it
is the number of pull requests merged into main since MAJOR.MINOR last
changed (first-parent commits on main), so every merge gets the next
number by itself, two PRs never fight over it, and no bot pushes commits.

    python3 tools/version.py            # prints the full version, e.g. 0.2.41
    python3 tools/version.py --check    # fails if the repo holds anything but MAJOR.MINOR
    python3 tools/version.py --stamp    # CI, before an export: writes the full version and
                                        # the Android version code into the project (not committed)

In a pull request's build the number is the one it would get when merged,
with "-pr" after it (0.2.42-pr). Needs the full history (actions/checkout
with fetch-depth: 0); without git it falls back to .0.
"""
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROJECT = ROOT / "game" / "project.godot"
PRESETS = ROOT / "game" / "export_presets.cfg"
BASE_RE = re.compile(r'^config/version="([^"]*)"', re.M)


def base() -> str:
    m = BASE_RE.search(PROJECT.read_text(encoding="utf-8"))
    return m.group(1) if m else ""


def git(*args: str) -> str:
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()


def patch() -> int:
    """Merges into main since the commit that last changed config/version."""
    try:
        since = git("log", "--first-parent", "-1", "--format=%H", "-G", r"^config/version=", "HEAD", "--", "game/project.godot")
        if not since:
            return 0
        return int(git("rev-list", "--count", "--first-parent", f"{since}..HEAD"))
    except (subprocess.CalledProcessError, FileNotFoundError, ValueError):
        return 0


def full() -> str:
    v = f"{base()}.{patch()}"
    if os.environ.get("GITHUB_EVENT_NAME") == "pull_request":
        v += "-pr"
    return v


def version_code(version: str) -> int:
    """Android's versionCode, always growing: MAJOR x 1,000,000 + MINOR x 10,000 + PATCH."""
    nums = [int(n) for n in re.findall(r"\d+", version)[:3]] + [0, 0, 0]
    return nums[0] * 1_000_000 + nums[1] * 10_000 + min(nums[2], 9_999)


def check() -> int:
    b = base()
    if not re.fullmatch(r"\d+\.\d+", b):
        print(f'game/project.godot: config/version must be "MAJOR.MINOR" (like "0.2"), not "{b}". '
              "The build adds the patch number by itself (tools/version.py, issue #97).")
        return 1
    presets = PRESETS.read_text(encoding="utf-8")
    name = re.search(r'^version/name="([^"]*)"', presets, re.M)
    if name and name.group(1) != b:
        print(f'game/export_presets.cfg: version/name is "{name.group(1)}" but the game is "{b}"; keep them the same.')
        return 1
    print(f"version: {b} (patch added by the build)")
    return 0


def stamp() -> None:
    v = full()
    text = PROJECT.read_text(encoding="utf-8")
    PROJECT.write_text(BASE_RE.sub(f'config/version="{v}"', text, count=1), encoding="utf-8")
    presets = PRESETS.read_text(encoding="utf-8")
    presets = re.sub(r'^version/name="[^"]*"', f'version/name="{v}"', presets, flags=re.M)
    presets = re.sub(r"^version/code=\d+", f"version/code={version_code(v)}", presets, flags=re.M)
    PRESETS.write_text(presets, encoding="utf-8")
    print(f"stamped {v} (Android version code {version_code(v)})")


if __name__ == "__main__":
    if "--check" in sys.argv:
        sys.exit(check())
    if "--stamp" in sys.argv:
        stamp()
    else:
        print(full())
