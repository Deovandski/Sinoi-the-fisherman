#!/usr/bin/env python3
"""The white paper's ideas log: the old table plus one file per issue (#200).

    python3 tools/ideas_log.py          # print the whole log, in date order (Markdown)
    python3 tools/ideas_log.py --check  # exit 1 if a file in ideas/ is malformed,
                                        # or rows were added to the old table (CI)

Every PR used to add its row at the bottom of docs/white-paper/05-ideas-log.md,
so any two open PRs conflicted there. New rows now go in their own file,
docs/white-paper/ideas/YYYY-MM-DD-<issue>-<slug>.md (see ideas/README.md), and
the old table is closed to new rows (status changes to old rows are fine).
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PAPER = ROOT / "docs" / "white-paper"
OLD = PAPER / "05-ideas-log.md"
FOLDER = PAPER / "ideas"
# Rows in the old table when it was closed (2026-12-03, #200).
OLD_ROWS = 347
HEADER = "| Date | Idea | From | Status | Why | Where |"
NAME = re.compile(r"^\d{4}-\d{2}-\d{2}-[a-z0-9][a-z0-9-]*\.md$")
DATE = re.compile(r"^\d{4}-\d{2}-\d{2}$")


def cells(row: str) -> list:
    """A table row's cells; `\\|` inside a cell isn't a separator."""
    parts = re.split(r"(?<!\\)\|", row.strip())
    return [c.strip() for c in parts[1:-1]]


def rows_of(text: str) -> list:
    return [line for line in text.split("\n") if re.match(r"^\| \d{4}-\d{2}-\d{2} \|", line)]


def files() -> list:
    return sorted(p for p in FOLDER.glob("*.md") if p.name != "README.md")


def check() -> list:
    problems = []
    old = rows_of(OLD.read_text(encoding="utf-8"))
    if len(old) > OLD_ROWS:
        problems.append(f"{OLD.relative_to(ROOT)} has {len(old) - OLD_ROWS} new row(s): put them in a file in ideas/ instead (see ideas/README.md)")
    for path in files():
        rel = path.relative_to(ROOT)
        if not NAME.match(path.name):
            problems.append(f"{rel}: name it YYYY-MM-DD-<issue>-<slug>.md (lower case)")
        text = path.read_text(encoding="utf-8")
        if HEADER not in text:
            problems.append(f"{rel}: missing the table header: {HEADER}")
        rows = rows_of(text)
        if not rows:
            problems.append(f"{rel}: no rows")
        for row in rows:
            c = cells(row)
            if len(c) != 6:
                problems.append(f"{rel}: a row has {len(c)} cells, not 6: {row[:60]}...")
            elif not DATE.match(c[0]):
                problems.append(f"{rel}: bad date {c[0]!r}")
    return problems


def full_log() -> str:
    rows = [(cells(r)[0], i, r) for i, r in enumerate(rows_of(OLD.read_text(encoding="utf-8")))]
    n = len(rows)
    for path in files():
        for r in rows_of(path.read_text(encoding="utf-8")):
            # Links in the folder's files point up a level; from here they don't.
            rows.append((cells(r)[0], n, r.replace("](../", "](").replace("](README.md)", "](ideas/README.md)")))
            n += 1
    rows.sort(key=lambda t: (t[0], t[1]))
    return "\n".join([HEADER, "| --- | --- | --- | --- | --- | --- |"] + [r for _, _, r in rows])


def main() -> None:
    if "--check" in sys.argv:
        problems = check()
        for p in problems:
            print(p)
        if problems:
            sys.exit(1)
        print(f"ideas log OK: {len(files())} file(s) in ideas/")
        return
    print(full_log())


if __name__ == "__main__":
    main()
