#!/usr/bin/env python3
"""The game's fallback fonts for scripts its default font lacks (#212).

The game's text uses Godot's default font, which covers Latin (English,
Portuguese, Spanish, Malay, German, Vietnamese, Italian, French, Indonesian).
Chinese, Japanese, Korean, Arabic, Thai and Hindi need Noto Sans fallbacks,
which the Languages autoload adds behind it. Whole Noto fonts are tens of
megabytes, so each is cut down to the characters the game actually uses: every
character in that language's .po, plus every language's name (the Settings
list shows them all).

    python3 tools/game_fonts.py           # rewrite game/assets/fonts/ (needs fontTools and the Noto sources)
    python3 tools/game_fonts.py --check   # exit 1 if a translation uses a character its font lacks (CI)

Run it after every translation batch. Sources (all SIL Open Font License 1.1,
see game/assets/fonts/OFL.txt):
- Noto Sans CJK (SC, JP, KR): the system's NotoSansCJK-Regular.ttc (fonts-noto-cjk),
  or --cjk <path>; also on https://github.com/notofonts/noto-cjk.
- Noto Sans Arabic, Thai, Devanagari: downloaded from https://github.com/google/fonts
  into the cache folder (--cache, default /tmp/sinoi-fonts) when missing.
"""
import argparse
import re
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "game" / "assets" / "fonts"
I18N = ROOT / "game" / "i18n"
sys.path.insert(0, str(ROOT / "tools"))
from game_i18n import LANGUAGES  # noqa: E402

GOOGLE = "https://raw.githubusercontent.com/google/fonts/main/ofl/"
# font file -> (source, languages whose text it carries)
FONTS = {
    "noto_sans_sc.otf": (("cjk", "Noto Sans CJK SC"), ["zh"]),
    "noto_sans_jp.otf": (("cjk", "Noto Sans CJK JP"), ["ja"]),
    "noto_sans_kr.otf": (("cjk", "Noto Sans CJK KR"), ["ko"]),
    "noto_sans_arabic.ttf": (("google", "notosansarabic/NotoSansArabic%5Bwdth,wght%5D.ttf"), ["ar"]),
    "noto_sans_thai.ttf": (("google", "notosansthai/NotoSansThai%5Bwdth,wght%5D.ttf"), ["th"]),
    "noto_sans_devanagari.ttf": (("google", "notosansdevanagari/NotoSansDevanagari%5Bwdth,wght%5D.ttf"), ["hi"]),
}
COMMON = "0123456789 .,:;!?%()[]-+/'\"’…—×·"


def po_text(lang: str) -> str:
    path = I18N / f"{lang}.po"
    if not path.exists():
        return ""
    return "".join(re.findall(r'^msgstr(?:\[\d+\])? "(.*)"$', path.read_text(encoding="utf-8"), re.M))


def names() -> str:
    return "".join(v[2] for v in LANGUAGES.values())


def wanted(langs: list) -> set:
    text = "".join(po_text(l) for l in langs) + names() + COMMON
    return {c for c in text if ord(c) > 32}


def needs_font(c: str) -> bool:
    """Characters Godot's default font doesn't have: CJK, Hangul, kana, Arabic, Thai, Devanagari."""
    o = ord(c)
    return (0x0600 <= o <= 0x06FF or 0x0750 <= o <= 0x077F or 0xFB50 <= o <= 0xFEFF or 0x0E00 <= o <= 0x0E7F
            or 0x0900 <= o <= 0x097F or 0x3000 <= o <= 0x30FF or 0x3400 <= o <= 0x9FFF or 0xAC00 <= o <= 0xD7AF
            or 0x1100 <= o <= 0x11FF or 0x3130 <= o <= 0x318F or 0xFF00 <= o <= 0xFFEF)


def source_font(src: tuple, cjk: str, cache: Path):
    from fontTools.ttLib import TTCollection, TTFont
    kind, ref = src
    if kind == "cjk":
        for f in TTCollection(cjk).fonts:
            if f["name"].getDebugName(4) == ref:
                return f
        raise SystemExit(f"{ref} isn't in {cjk}")
    cache.mkdir(parents=True, exist_ok=True)
    path = cache / ref.split("/")[-1].replace("%5B", "[").replace("%5D", "]")
    if not path.exists():
        urllib.request.urlretrieve(GOOGLE + ref, path)
    font = TTFont(path)
    if "fvar" in font:
        from fontTools.varLib import instancer
        font = instancer.instantiateVariableFont(font, {"wght": 400, "wdth": 100})
    return font


def build(cjk: str, cache: Path) -> None:
    from fontTools import subset
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (src, langs) in FONTS.items():
        font = source_font(src, cjk, cache)
        chars = wanted(langs)
        # Every CJK font also carries the other CJK languages' names, for the Settings list.
        options = subset.Options()
        options.layout_features = ["*"]      # Arabic joining, Thai and Devanagari marks
        options.name_IDs = ["*"]
        options.notdef_outline = True
        options.drop_tables += ["DSIG"]
        sub = subset.Subsetter(options)
        sub.populate(unicodes=[ord(c) for c in chars])
        sub.subset(font)
        font.flavor = None
        font.save(OUT / name)
        print(f"{name}: {len(chars)} characters, {(OUT / name).stat().st_size // 1024} KB")


def check() -> int:
    from fontTools.ttLib import TTFont
    covered = {}
    for name in FONTS:
        path = OUT / name
        covered[name] = set(TTFont(path).getBestCmap().keys()) if path.exists() else set()
    everything = set().union(*covered.values())
    bad = 0
    for lang in LANGUAGES:
        missing = sorted({c for c in po_text(lang) + names() if needs_font(c) and ord(c) not in everything})
        if missing:
            bad += 1
            print(f"{lang}: no font has {''.join(missing[:40])}{'…' if len(missing) > 40 else ''} (run python3 tools/game_fonts.py)")
    if not bad:
        print("game fonts cover every translation")
    return 1 if bad else 0


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--cjk", default="/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc")
    ap.add_argument("--cache", default="/tmp/sinoi-fonts")
    args = ap.parse_args()
    if args.check:
        sys.exit(check())
    build(args.cjk, Path(args.cache))


if __name__ == "__main__":
    main()
