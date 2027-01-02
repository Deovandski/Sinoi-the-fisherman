#!/usr/bin/env python3
"""The website's History page: every version's numbers, worked out from git and GitHub (issue #232).

    python3 tools/site_history.py           # refresh the numbers in tools/site_parts/history.json
    python3 tools/site_history.py --check   # fails if a version in history.json lacks its numbers (CI)

tools/site_parts/history.json lists each version (Deovandski, 2026-12-04:
"This is history in the making so I want to preserve the progress"): its
name, where it starts and ends in git ('from' and 'to': commits on main; the
newest has 'to': null, which means today's main), what was in it, and its
screenshots (site/img/screens/<id>/, from tools/site_screens.py). This
script adds the numbers: the dates, commits, merged pull requests, issues
opened and closed in those days, lines of code at the end of the version,
tests, fish, fight-box modes, places, achievements, tracks and languages.
tools/sync_site.py then writes the History page (site/history.html) and the
newest version's screenshots on the home page from the same file.

A finished version's numbers never change. The newest version's do, so CI
runs this before every deploy (the numbers sit in translate="no" spans, so
translations don't go stale). Needs the full git history; issues come from
the GitHub API through the gh command (GH_TOKEN in CI) and are left as they
were if it can't be reached.
"""
import json
import re
import subprocess
import sys
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "tools" / "site_parts" / "history.json"
REPO = "Deovandski/Sinoi-the-fisherman"
# What counts as code, by kind (paths as git sees them).
CODE = {
    "gdscript": ["game/*.gd", "game/**/*.gd"],
    "python": ["tools/*.py", "tools/**/*.py"],
    "web": ["site/*.html", "site/*.js", "site/*.css", "site/debug/*.html", "site/debug/*.js"],
}


def git(*args: str) -> str:
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()


def show_json(rev: str, path: str):
    try:
        return json.loads(git("show", f"{rev}:{path}"))
    except (subprocess.CalledProcessError, json.JSONDecodeError):
        return None


def lines(rev: str, patterns: list) -> int:
    try:
        # glob magic, so "site/*.html" stays out of site/<lang>/ and the like
        out = git("grep", "-c", "", rev, "--", *[":(glob)" + p for p in patterns])
    except subprocess.CalledProcessError:
        return 0   # nothing matched
    return sum(int(line.rsplit(":", 1)[1]) for line in out.splitlines() if line)


def files(rev: str, prefix: str, suffix: str) -> int:
    return sum(1 for p in git("ls-tree", "-r", "--name-only", rev).splitlines()
               if p.startswith(prefix) and p.endswith(suffix))


def game_strings(rev: str) -> int:
    """The game's strings to translate at `rev`: every msgid in messages.pot but the empty header."""
    try:
        return max(git("show", f"{rev}:game/i18n/messages.pot").count("\nmsgid ") - 1, 0)
    except subprocess.CalledProcessError:
        return 0


def save_version(rev: str) -> int:
    try:
        m = re.search(r"const VERSION := (\d+)", git("show", f"{rev}:game/scripts/autoload/save_manager.gd"))
    except subprocess.CalledProcessError:
        return 0
    return int(m.group(1)) if m else 0


def issues() -> list:
    """Every issue (not pull requests) with when it was opened and closed, or None offline."""
    try:
        out = subprocess.run(["gh", "api", "--paginate", f"repos/{REPO}/issues?state=all&per_page=100",
                              "--jq", '.[] | select(.pull_request == null) | [.created_at, .closed_at] | @json'],
                             cwd=ROOT, capture_output=True, text=True, check=True, timeout=120).stdout
    except (subprocess.CalledProcessError, FileNotFoundError, subprocess.TimeoutExpired):
        return None
    return [json.loads(line) for line in out.splitlines() if line]


def when(rev: str) -> datetime:
    return datetime.fromisoformat(git("log", "-1", "--format=%cI", rev))


def stats(start: str, end: str, before: str, all_issues) -> dict:
    """The numbers for a version that runs from `start` to `end` (after `before`, the last version's end)."""
    t0, t1 = when(start), when(end)
    span = f"{before}..{end}" if before else end
    merges = [s for s in git("log", "--first-parent", "--format=%s", span).splitlines() if s.startswith("Merge pull request #")]
    fish = show_json(end, "game/data/fish.json") or {}
    modes = show_json(end, "game/data/fight_modes.json") or {}
    places = show_json(end, "game/data/places.json") or {}
    achievements = show_json(end, "game/data/achievements.json") or {}
    music = show_json(end, "game/data/music.json") or {}
    n = {
        "start": t0.date().isoformat(),
        "end": t1.date().isoformat(),
        "commit": git("rev-parse", "--short", end),
        "days": (t1.date() - t0.date()).days + 1,
        "commits": int(git("rev-list", "--count", span)),
        "commits_total": int(git("rev-list", "--count", end)),
        "pull_requests": len(merges),
        "lines_gdscript": lines(end, CODE["gdscript"]),
        "lines_python": lines(end, CODE["python"]),
        "lines_web": lines(end, CODE["web"]),
        "tests": files(end, "game/tests/test_", ".gd"),
        "fish": len(fish.get("fish", [])),
        "modes": len([m for m in modes.get("modes", []) if not m.get("land_only") and not m.get("dev")]),  # fish games (#602)
        "places": len([p for p in places.get("places", []) if p["id"] not in places.get("travel", {}).get("left_out", {})]),
        "achievements": len(achievements.get("achievements", [])),
        "tracks": len(music.get("tracks", {})),
        "game_languages": 1 + files(end, "game/i18n/", ".po"),
        "site_languages": 1 + files(end, "i18n/", "/meta.json"),
        # For the Tech Specs page (issue #314): counted here, before each deploy, so a pull request that adds a
        # game string doesn't leave the page out of date.
        "game_strings": game_strings(end),
        "save_version": save_version(end),
    }
    if all_issues is not None:
        def inside(stamp):
            return stamp is not None and (before is None or datetime.fromisoformat(stamp.replace("Z", "+00:00")) > when(before)) \
                and datetime.fromisoformat(stamp.replace("Z", "+00:00")) <= t1
        n["issues_opened"] = sum(1 for o, _ in all_issues if inside(o))
        n["issues_closed"] = sum(1 for _, c in all_issues if inside(c))
        n["issues_total"] = sum(1 for o, _ in all_issues if datetime.fromisoformat(o.replace("Z", "+00:00")) <= t1)
    return n


def main() -> None:
    data = json.loads(DATA.read_text(encoding="utf-8"))
    versions = data["versions"]
    if "--check" in sys.argv[1:]:
        missing = [v["id"] for v in versions if "stats" not in v]
        if missing:
            sys.exit(f"site_history: no numbers yet for {', '.join(missing)}: run python3 tools/site_history.py")
        print(f"site history: {len(versions)} versions, all with their numbers")
        return
    all_issues = issues()
    before = None
    for v in versions:
        end = v["to"] or "HEAD"
        old = v.get("stats", {})
        if v["to"] and old and old.get("commit") and not v.get("refresh"):
            before = v["to"]
            continue   # a finished version keeps its numbers
        new = stats(v["from"], end, before, all_issues)
        if all_issues is None:
            for k in ("issues_opened", "issues_closed", "issues_total"):
                if k in old:
                    new[k] = old[k]
        v["stats"] = new
        v.pop("refresh", None)
        before = v["to"]
    DATA.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")   # as committed
    print(f"wrote {DATA.relative_to(ROOT)}: " + ", ".join(f"{v['id']} ({v['stats']['commits']} commits)" for v in versions))


if __name__ == "__main__":
    main()
