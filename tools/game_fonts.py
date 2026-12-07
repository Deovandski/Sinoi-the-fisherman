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

Every fallback's line metrics are set to the default font's (ascent 1.069 em,
descent 0.293 em, no line gap; issue #220): Godot takes a line's height from
the tallest font in the chain, and Noto Sans Arabic's tall line made every
button in the game taller, in every language.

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
# The default font's line, in em (Godot's built-in font: 8 + 3 px at size 7).
ASCENT = 1.069
DESCENT = 0.293
COMMON = "0123456789 .,:;!?%()[]-+/'\"’…—×·"


def po_text(lang: str) -> str:
    path = I18N / f"{lang}.po"
    if not path.exists():
        return ""
    return "".join(re.findall(r'^msgstr(?:\[\d+\])? "(.*)"$', path.read_text(encoding="utf-8"), re.M))


def names() -> str:
    return "".join(v[2] for v in LANGUAGES.values())


def _codec_range(codec: str, rows: range, cols=range(0xA1, 0xFF)) -> str:
    """Every character a two-byte codec has in these rows (lead bytes)."""
    out = []
    for hi in rows:
        for lo in cols:
            try:
                out.append(bytes([hi, lo]).decode(codec))
            except UnicodeDecodeError:
                pass
    return "".join(out)


def _block(first: int, last: int) -> str:
    return "".join(chr(o) for o in range(first, last + 1))


# A fixed set of characters for each font, cut in whether the translations use
# them yet or not (#407): the fonts then change only when a translation brings
# a rare character, so PRs with new translations stop conflicting on them.
#   SC: GB 2312 level 1 (the 3,755 common hanzi) and its punctuation;
#   JP: kana, JIS X 0208 level 1 kanji (2,965) and punctuation;
#   KR: the 2,350 common hangul of KS X 1001 and punctuation;
#   Arabic, Thai, Devanagari: their whole blocks.
BASE = {
    "noto_sans_sc.otf": lambda: _codec_range("gb2312", range(0xA1, 0xA4)) + _codec_range("gb2312", range(0xB0, 0xD8)),
    "noto_sans_jp.otf": lambda: _codec_range("euc_jp", range(0xA1, 0xA6)) + _codec_range("euc_jp", range(0xB0, 0xD0)),
    "noto_sans_kr.otf": lambda: _codec_range("euc_kr", range(0xA1, 0xA4)) + _codec_range("euc_kr", range(0xB0, 0xC9)),
    "noto_sans_arabic.ttf": lambda: _block(0x0600, 0x06FF),
    "noto_sans_thai.ttf": lambda: _block(0x0E00, 0x0E7F),
    "noto_sans_devanagari.ttf": lambda: _block(0x0900, 0x097F),
}


def wanted(langs: list, name: str = "") -> set:
    text = "".join(po_text(l) for l in langs) + names() + COMMON + (BASE[name]() if name in BASE else "")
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


def fit_metrics(font) -> None:
    """Gives the font the default font's line (ascent, descent, no gap)."""
    upm = font["head"].unitsPerEm
    asc, desc = round(ASCENT * upm), round(DESCENT * upm)
    hhea = font["hhea"]
    hhea.ascent, hhea.descent, hhea.lineGap = asc, -desc, 0
    os2 = font["OS/2"]
    os2.sTypoAscender, os2.sTypoDescender, os2.sTypoLineGap = asc, -desc, 0
    os2.usWinAscent, os2.usWinDescent = asc, desc
    if os2.version >= 4:
        os2.fsSelection |= 1 << 7   # USE_TYPO_METRICS


def metrics_fit(font) -> bool:
    upm = font["head"].unitsPerEm
    return font["hhea"].ascent == round(ASCENT * upm) and font["hhea"].descent == -round(DESCENT * upm) and font["hhea"].lineGap == 0


def build(cjk: str, cache: Path) -> None:
    from fontTools import subset
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (src, langs) in FONTS.items():
        font = source_font(src, cjk, cache)
        chars = wanted(langs, name)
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
        fit_metrics(font)
        # The same characters give the same file, byte for byte (#407): no
        # "modified" stamp of today, which made every run a new font.
        font.recalcTimestamp = False
        font["head"].modified = font["head"].created
        font.save(OUT / name)
        print(f"{name}: {len(chars)} characters, {(OUT / name).stat().st_size // 1024} KB")


def check() -> int:
    from fontTools.ttLib import TTFont
    covered = {}
    bad = 0
    for name in FONTS:
        path = OUT / name
        font = TTFont(path) if path.exists() else None
        covered[name] = set(font.getBestCmap().keys()) if font else set()
        if font and not metrics_fit(font):
            bad += 1
            print(f"{name}: its line is taller than the default font's, so every button grows (run python3 tools/game_fonts.py)")
    everything = set().union(*covered.values())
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
