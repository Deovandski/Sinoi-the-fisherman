#!/usr/bin/env python3
"""The website's address, in one place, and the address the site really has when it's built.

The address is written once, `links.website` in game/data/credits.json; tools/i18n.py, tools/build_llms_full.py and
the workflow read it from here. A few files need it written out (the other links in credits.json, the play page's
canonical link in game/export_presets.cfg, the pages' heads, sitemap.xml and llms.txt).

GitHub Pages decides where the site is served (Settings > Pages > Custom domain), so CI asks GitHub first and writes
that address into its own copy before the export. The same commit is then right on deovandski.github.io and on the
custom domain: a change of address needs a new run of the workflows, not a change here.

    python3 tools/site_address.py                 # prints the address
    python3 tools/site_address.py --stamp <url>   # CI, before the export: writes <url> into the build's copy (not
                                                  # committed); an empty <url> keeps the address as it is
    python3 tools/site_address.py --check         # CI: every file that writes the address out has this one

To move the site for good: run --stamp with the new address, put the old one in OLD, run tools/sync_site.py, change the
files --check names, and commit.
"""
import json
import pathlib
import re
import sys
import urllib.parse

ROOT = pathlib.Path(__file__).resolve().parent.parent
CREDITS = ROOT / "game/data/credits.json"
# Addresses the site had before. Nothing may use them any more; GitHub sends their visitors on.
OLD = ["https://deovandski.github.io/Sinoi-the-fisherman/"]
# What the build writes the address into: these files, and every page, .xml and .txt in site/ (not the export).
STAMPED = ["game/data/credits.json", "game/export_presets.cfg"]
# Files for people and tools that name the address too: --check reads them, --stamp leaves them.
NAMED = ["README.md", "PRIVACY.md", "TERMS.md", "docs/BUILDING.md", "docs/STEAM-DECK.md", "tools/outbound.json"]


def address() -> str:
    return json.loads(CREDITS.read_text(encoding="utf-8"))["links"]["website"]


def normal(url: str) -> str:
    """https, whatever GitHub says: until its certificate is ready it gives a custom domain as http. One / at the end."""
    parts = urllib.parse.urlsplit(url.strip())
    if parts.scheme not in ("http", "https") or not re.fullmatch(r"[A-Za-z0-9.-]+\.[A-Za-z]{2,}", parts.netloc) or parts.query or parts.fragment:
        sys.exit(f"site_address: {url!r} isn't a website's address")
    return f"https://{parts.netloc}{parts.path.rstrip('/')}/"


def shown(url: str) -> str:
    """The address as people read it: no https://, no / at the end."""
    return url.removeprefix("https://").rstrip("/")


def stamped_files() -> list:
    pages = [p for p in sorted((ROOT / "site").rglob("*")) if p.suffix in (".html", ".xml", ".txt") and p.is_file()
             and p.relative_to(ROOT / "site").parts[0] != "play"]
    return [ROOT / f for f in STAMPED] + pages


def stamp(url: str) -> None:
    now = address()
    if not url.strip():
        print(f"::warning::GitHub didn't say where the site is; this build uses {now}")
        return
    new = normal(url)
    if new == now:
        print(f"site address: {now}, as in the repository")
        return
    count = 0
    for path in stamped_files():
        text = path.read_text(encoding="utf-8")
        if now in text:
            # The magazine's back cover also shows it as people read it, without https://.
            text = text.replace(now, new).replace(f">{shown(now)}<", f">{shown(new)}<")
            path.write_text(text, encoding="utf-8")
            count += 1
    print(f"site address: {new} written into {count} files (the repository has {now})")


def check() -> int:
    now, wrong = address(), []
    if normal(now) != now:
        wrong.append(f"game/data/credits.json: the website's address should be {normal(now)}, not {now}")
    for path in stamped_files() + [ROOT / f for f in NAMED]:
        name = path.relative_to(ROOT).as_posix()
        text = path.read_text(encoding="utf-8")
        for old in OLD:
            for n, line in enumerate(text.split("\n"), 1):
                if shown(old).lower() in line.lower():
                    wrong.append(f"{name}:{n}: still has the old address, {old}")
        if name in STAMPED + NAMED + ["site/sitemap.xml", "site/llms.txt"] and now not in text:
            wrong.append(f"{name}: doesn't have the website's address, {now}")
        for m in re.finditer(r"""rel=\\?["']canonical\\?["'] href=\\?["']([^"'\\]+)""", text):
            if not m.group(1).startswith(now):
                wrong.append(f"{name}: its canonical link is {m.group(1)}, not under {now}")
    if wrong:
        print("The website's address (links.website in game/data/credits.json) isn't the same everywhere:")
        print("\n".join("  " + w for w in wrong))
        return 1
    print(f"site address: {now} everywhere")
    return 0


if __name__ == "__main__":
    if "--check" in sys.argv:
        sys.exit(check())
    if "--stamp" in sys.argv:
        at = sys.argv.index("--stamp") + 1
        if at >= len(sys.argv):
            sys.exit("site_address: --stamp needs an address")
        stamp(sys.argv[at])
    else:
        print(address())
