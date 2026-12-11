#!/usr/bin/env python3
"""Achievements for the stores (issue #517): medals and Google Play's import zip.

    python3 tools/achievement_store.py                      # into build/store/achievements/
    python3 tools/achievement_store.py --godot ~/godot/godot --out <folder>
    python3 tools/achievement_store.py --sheet              # also redraw docs/art/mock/achievements.png

Godot draws every medal with the game's own code (game/tests/store_medals.gd),
so nothing is drawn twice. This script then writes, into the folder:

  play-achievements.zip   Google Play Console > Play Games Services >
                          Achievements > Import: AchievementsMetadata.csv,
                          AchievementsLocalizations.csv (the 14 languages from
                          game/i18n/*.po), AchievementsIconsMappings.csv and
                          the 512 x 512 icons. No header rows, no subfolders.
  game-center/<id>.png    1024 x 1024, RGB, 72 ppi, for App Store Connect.
  READ-ME.txt             what to do with them, and the few texts Play's
                          import can't take (its CSVs allow no commas): type
                          those into Play Console by hand.

Standard library only (CI installs nothing for it). The folder is a build
output: it's in .gitignore and CI keeps it as an artifact of the Android build.
"""
import argparse
import csv
import io
import json
import re
import shutil
import struct
import subprocess
import sys
import zipfile
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GAME = ROOT / "game"
SHEET = ROOT / "docs" / "art" / "mock" / "achievements.png"

# Play's locale codes for the game's languages (the default, English, is not listed:
# Play takes it from AchievementsMetadata.csv).
PLAY_LOCALES = {
    "zh": "zh-CN", "ja": "ja-JP", "ko": "ko-KR", "ar": "ar", "th": "th", "hi": "hi-IN",
    "pt": "pt-BR", "es": "es-ES", "de": "de-DE", "fr": "fr-FR", "it": "it-IT",
    "ms": "ms-MY", "id": "id", "vi": "vi",
}
NAME_MAX = 100
ABOUT_MAX = 500
STEPS_MAX = 10000


def po_entries(path: Path) -> dict:
    """msgid -> msgstr from a .po file (singular entries only)."""
    out = {}
    text = path.read_text(encoding="utf-8")
    escapes = {"n": "\n", "t": "\t", '"': '"', "\\": "\\"}
    unq = lambda s: re.sub(r"\\(.)", lambda m: escapes.get(m.group(1), m.group(1)), "".join(re.findall(r'"((?:[^"\\]|\\.)*)"', s)))
    for block in text.split("\n\n"):
        mid = re.search(r'^msgid ((?:".*"\n?)+)', block, re.M)
        ms = re.search(r'^msgstr ((?:".*"\n?)+)', block, re.M)
        if mid and ms:
            out[unq(mid.group(1))] = unq(ms.group(1))
    return out


def set_ppi(png: Path, ppi: int = 72) -> None:
    """Put a pHYs chunk (pixels per metre) right after the PNG's header."""
    data = png.read_bytes()
    assert data[:8] == b"\x89PNG\r\n\x1a\n", png
    ihdr_end = 8 + 8 + 13 + 4
    body = b"pHYs" + struct.pack(">IIB", round(ppi / 0.0254), round(ppi / 0.0254), 1)
    chunk = struct.pack(">I", 9) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)
    png.write_bytes(data[:ihdr_end] + chunk + data[ihdr_end:])


def csv_text(rows: list) -> bytes:
    buf = io.StringIO()
    w = csv.writer(buf, lineterminator="\n", quoting=csv.QUOTE_MINIMAL)
    for r in rows:
        w.writerow(r)
    return buf.getvalue().encode("utf-8")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--godot", default="godot")
    ap.add_argument("--out", default=str(ROOT / "build" / "store" / "achievements"))
    ap.add_argument("--sheet", action="store_true", help="also redraw docs/art/mock/achievements.png")
    args = ap.parse_args()
    out = Path(args.out).expanduser().resolve()
    if out.exists():
        shutil.rmtree(out)
    out.mkdir(parents=True)
    work = out / "_medals"

    cmd = [str(Path(args.godot).expanduser()), "--headless", "--path", str(GAME), "-s", "res://tests/store_medals.gd", "--", str(work)]
    if args.sheet:
        cmd.append(str(SHEET))
    r = subprocess.run(cmd, capture_output=True, text=True)
    print("\n".join(l for l in (r.stdout + r.stderr).splitlines() if "STORE MEDALS" in l or "ERROR" in l))
    if r.returncode != 0 or not (work / "achievements.json").exists():
        print("store_medals.gd failed", file=sys.stderr)
        return 1
    meta = json.loads((work / "achievements.json").read_text(encoding="utf-8"))
    po = {lang: po_entries(GAME / "i18n" / f"{lang}.po") for lang in PLAY_LOCALES}

    problems, by_hand = [], []
    metadata, localizations, icons, files = [], [], [], {}
    seen = {}
    for order, a in enumerate(meta, start=1):
        name, about = a["name"], a["about"]
        if "," in name or len(name) > NAME_MAX:
            problems.append(f"{a['id']}: the name can't go to Play as it is ({name!r})")
        if name in seen:
            problems.append(f"{a['id']}: the name {name!r} is also {seen[name]}'s")
        seen[name] = a["id"]
        steps = int(a["steps"])
        if a["incremental"] and not 1 < steps <= STEPS_MAX:
            problems.append(f"{a['id']}: {steps} steps (Play allows 2 to {STEPS_MAX})")
        if a["points"] % 5 or not 5 <= a["points"] <= 200:
            problems.append(f"{a['id']}: {a['points']} points (Play: 5 to 200, in fives)")
        desc = about
        if "," in about or len(about) > ABOUT_MAX:
            by_hand.append(("en-US", name, about))
            desc = ""
        metadata.append([name, desc, "True" if a["incremental"] else "False",
                         str(steps) if a["incremental"] else "", "Hidden" if a["hidden"] else "Revealed",
                         str(a["points"]), str(order)])
        icon = f"{a['id']}.png"
        icons.append([name, icon])
        files[icon] = (work / "play" / icon).read_bytes()
        for lang, locale in PLAY_LOCALES.items():
            t_name = po[lang].get(name, "")
            t_about = po[lang].get(about, "")
            if not t_name:
                continue   # untranslated: Play shows the English
            if "," in t_name or len(t_name) > NAME_MAX:
                problems.append(f"{a['id']} ({lang}): the name can't go to Play as it is ({t_name!r})")
                continue
            if "," in t_about or len(t_about) > ABOUT_MAX:
                by_hand.append((locale, t_name, t_about))
                t_about = ""
            localizations.append([name, t_name, t_about, locale])
    if problems:
        print("Play's import would refuse:\n  " + "\n  ".join(problems), file=sys.stderr)
        return 1

    with zipfile.ZipFile(out / "play-achievements.zip", "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("AchievementsMetadata.csv", csv_text(metadata))
        z.writestr("AchievementsLocalizations.csv", csv_text(localizations))
        z.writestr("AchievementsIconsMappings.csv", csv_text(icons))
        for icon, data in files.items():
            assert len(data) < 1024 * 1024, icon
            z.writestr(icon, data)

    (out / "game-center").mkdir(exist_ok=True)
    for png in sorted((work / "game-center").glob("*.png")):
        dest = out / "game-center" / png.name
        png.replace(dest)
        set_ppi(dest)

    lines = [
        "Sinoi the Fisherman: achievements for the stores (issue #517). Made by tools/achievement_store.py.",
        "",
        f"{len(meta)} achievements, {sum(a['points'] for a in meta)} points.",
        "",
        "Google Play: Play Console > Play Games Services > Achievements > Import, and choose play-achievements.zip.",
        "Then copy each achievement ID Play gives into its play_games_id in game/data/achievements.json (docs/BUILDING.md).",
        "",
        "Game Center: in App Store Connect, each achievement takes its image from game-center/<id>.png (1024 x 1024).",
        "",
    ]
    if by_hand:
        lines += ["Play's import allows no commas, so these descriptions were left blank in the zip.",
                  "Type them into Play Console by hand (Achievements > the achievement > its translations):", ""]
        lines += [f"  [{loc}] {name}: {about}" for loc, name, about in by_hand]
    (out / "READ-ME.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
    shutil.rmtree(work)
    print(f"{len(meta)} achievements: {out / 'play-achievements.zip'}, {len(list((out / 'game-center').glob('*.png')))} Game Center images, "
          f"{len(by_hand)} descriptions to type by hand (READ-ME.txt)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
