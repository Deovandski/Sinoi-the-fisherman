#!/usr/bin/env python3
"""The game's translations: game/i18n/<lang>.po, made from game/i18n/messages.pot (#212).

English is the source (the POT, written by tools/game_pot.py). Each language
keeps its translations in its own .po, which Godot reads directly
(project.godot, internationalization/locale/translations). A string with no
translation shows in English, so a half-translated language still works.

    python3 tools/game_i18n.py status                         how much of each language is done
    python3 tools/game_i18n.py todo --lang ja [--max 150] > work.json
                                                              strings still to translate, with the
                                                              translator notes from the POT
    python3 tools/game_i18n.py apply work.json                save the "t" fields of a work file
    python3 tools/game_i18n.py build                          rewrite every .po from the POT, keeping
                                                              translations, dropping ones whose English is gone
    python3 tools/game_i18n.py build --check                  exit 1 if a .po is out of step with the POT (CI)

Work files: {"lang": "ja", "items": [{"id": "...", "plural": "..." or null,
"note": "...", "t": ""}]}, with a "context" where the same English means two
things (tr("OK", "a hit")). Fill "t" with the translation (for a plural, a list
with one form per plural form of the language, in its order). Text in work
files is plain (not PO-escaped). The rules for translating, and how each name is
written in each language, are the Vraki Atlas's (tools/translation_rules.py has
the addresses, and `todo` puts them in every work file); what's only the game's
is in CLAUDE.md (Translations).
"""
import argparse
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import game_pot  # noqa: E402  (sort_key: the order of the entries, #407)
import translation_rules  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
POT = ROOT / "game" / "i18n" / "messages.pot"
DIR = ROOT / "game" / "i18n"

# The series' languages (HusbandOutWorld): code -> (Godot locale, Plural-Forms, name).
LANGUAGES = {
    "zh": ("zh_CN", "nplurals=1; plural=0;", "中文（简体）"),
    "ja": ("ja", "nplurals=1; plural=0;", "日本語"),
    "pt": ("pt_BR", "nplurals=2; plural=(n > 1);", "Português (Brasil)"),
    "es": ("es_ES", "nplurals=2; plural=(n != 1);", "Español (España)"),
    "ar": ("ar", "nplurals=6; plural=(n==0 ? 0 : n==1 ? 1 : n==2 ? 2 : n%100>=3 && n%100<=10 ? 3 : n%100>=11 ? 4 : 5);", "العربية"),
    "ko": ("ko", "nplurals=1; plural=0;", "한국어"),
    "ms": ("ms", "nplurals=1; plural=0;", "Bahasa Melayu"),
    "th": ("th", "nplurals=1; plural=0;", "ไทย"),
    "de": ("de", "nplurals=2; plural=(n != 1);", "Deutsch"),
    "vi": ("vi", "nplurals=1; plural=0;", "Tiếng Việt"),
    "it": ("it", "nplurals=2; plural=(n != 1);", "Italiano"),
    "fr": ("fr", "nplurals=2; plural=(n > 1);", "Français"),
    "hi": ("hi", "nplurals=2; plural=(n != 1);", "हिन्दी"),
    "id": ("id", "nplurals=1; plural=0;", "Bahasa Indonesia"),
}


def nplurals(lang: str) -> int:
    return int(re.search(r"nplurals=(\d+)", LANGUAGES[lang][1]).group(1))


def unescape(s: str) -> str:
    out, i = [], 0
    while i < len(s):
        c = s[i]
        if c == "\\" and i + 1 < len(s):
            n = s[i + 1]
            out.append({"n": "\n", "t": "\t", '"': '"', "\\": "\\"}.get(n, "\\" + n))
            i += 2
            continue
        out.append(c)
        i += 1
    return "".join(out)


def escape(s: str) -> str:
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\t", "\\t")


def parse_po(path: Path) -> list:
    """Entries in file order: {"comments": [...], "flags": [...], "context", "id", "plural", "str": str | [str]}.
    Strings are PO-escaped as written (single-line, as tools/game_pot.py and this tool write them)."""
    entries, cur = [], None
    for line in path.read_text(encoding="utf-8").split("\n"):
        if line.startswith("#") and not line.startswith("#,"):
            if cur is None or "id" in cur:
                if cur is not None:
                    entries.append(cur)
                cur = {"comments": [], "flags": []}
            cur["comments"].append(line)
            continue
        if line.startswith("#,"):
            if cur is None or "id" in cur:
                if cur is not None:
                    entries.append(cur)
                cur = {"comments": [], "flags": []}
            cur["flags"].append(line)
            continue
        m = re.match(r'^msgctxt "(.*)"$', line)
        if m:
            if cur is None or "id" in cur:
                if cur is not None:
                    entries.append(cur)
                cur = {"comments": [], "flags": []}
            cur["context"] = m.group(1)
            continue
        m = re.match(r'^msgid "(.*)"$', line)
        if m:
            if cur is None or "id" in cur:
                if cur is not None:
                    entries.append(cur)
                cur = {"comments": [], "flags": []}
            cur["id"] = m.group(1)
            continue
        m = re.match(r'^msgid_plural "(.*)"$', line)
        if m:
            cur["plural"] = m.group(1)
            continue
        m = re.match(r'^msgstr "(.*)"$', line)
        if m:
            cur["str"] = m.group(1)
            continue
        m = re.match(r'^msgstr\[(\d+)\] "(.*)"$', line)
        if m:
            cur.setdefault("strs", {})[int(m.group(1))] = m.group(2)
            continue
    if cur is not None and "id" in cur:
        entries.append(cur)
    return entries


def pot_entries() -> list:
    return [e for e in parse_po(POT) if e.get("id")]


def key(e: dict) -> str:
    return e["id"] + ("\x00" + e["plural"] if e.get("plural") else "") + ("\x00context: " + e["context"] if e.get("context") else "")


def translations(lang: str) -> dict:
    """key -> msgstr (str) or [msgstr forms]; only translated ones."""
    path = DIR / f"{lang}.po"
    if not path.exists():
        return {}
    out = {}
    for e in parse_po(path):
        if not e.get("id"):
            continue
        if e.get("plural"):
            forms = [e.get("strs", {}).get(i, "") for i in range(nplurals(lang))]
            if all(forms):
                out[key(e)] = forms
        elif e.get("str"):
            out[key(e)] = e["str"]
    return out


def render(lang: str, done: dict) -> str:
    locale, plural_forms, _ = LANGUAGES[lang]
    out = [
        f"# Sinoi the Fisherman: the game's strings in {LANGUAGES[lang][2]}.",
        "# Written with tools/game_i18n.py from messages.pot (#212); see CLAUDE.md, \"Translations\".",
        'msgid ""',
        'msgstr ""',
        '"Project-Id-Version: Sinoi the Fisherman\\n"',
        f'"Language: {locale}\\n"',
        '"MIME-Version: 1.0\\n"',
        '"Content-Type: text/plain; charset=UTF-8\\n"',
        '"Content-Transfer-Encoding: 8bit\\n"',
        f'"Plural-Forms: {plural_forms}\\n"',
        "",
    ]
    # Sorted by the English text like messages.pot, and without its "#: scripts/…"
    # lines (#407): a string used in one more script, or new strings for the
    # same screen in two PRs, no longer change the same lines of all 14 files.
    for e in sorted(pot_entries(), key=lambda e: game_pot.sort_key(e["id"], e.get("plural"), e.get("context"))):
        out += [c for c in e["comments"] if not c.startswith("#:")] + e["flags"]
        if e.get("context"):
            out.append(f'msgctxt "{e["context"]}"')
        out.append(f'msgid "{e["id"]}"')
        t = done.get(key(e))
        if e.get("plural"):
            out.append(f'msgid_plural "{e["plural"]}"')
            forms = t if isinstance(t, list) else [""] * nplurals(lang)
            for i in range(nplurals(lang)):
                out.append(f'msgstr[{i}] "{forms[i] if i < len(forms) else ""}"')
        else:
            out.append(f'msgstr "{t or ""}"')
        out.append("")
    return "\n".join(out)


def cmd_build(check: bool) -> int:
    stale = []
    for lang in LANGUAGES:
        path = DIR / f"{lang}.po"
        if not path.exists():
            continue
        text = render(lang, translations(lang))
        if path.read_text(encoding="utf-8") != text:
            if check:
                stale.append(path.name)
            else:
                path.write_text(text, encoding="utf-8")
    wrong = []
    for lang in LANGUAGES:
        done = translations(lang)
        for e in pot_entries():
            t = done.get(key(e))
            if not t:
                continue
            wants = [placeholders(unescape(e["id"]))] + ([placeholders(unescape(e["plural"]))] if e.get("plural") else [])
            wrong += [f"{lang}: placeholders differ: {f[:60]}" for f in (t if isinstance(t, list) else [t]) if placeholders(unescape(f)) not in wants]
    if wrong:
        print("\n".join(wrong))
        return 1
    if stale:
        print("out of step with messages.pot: " + ", ".join(stale) + ". Run python3 tools/game_i18n.py build and commit.")
        return 1
    if check:
        print("game translations are in step with messages.pot")
    return 0


def cmd_status() -> None:
    entries = pot_entries()
    words = sum(len(unescape(e["id"]).split()) for e in entries)
    print(f"English: {len(entries)} strings, {words:,} words")
    for lang in LANGUAGES:
        done = translations(lang)
        n = sum(1 for e in entries if key(e) in done)
        print(f"{lang}: {100 * n // max(len(entries), 1)}% ({n}/{len(entries)})")  # rounded down: 100% only when complete


def cmd_todo(lang: str, maximum: int) -> None:
    done = translations(lang)
    items = []
    for e in pot_entries():
        if key(e) in done:
            continue
        note = " ".join(c[3:] for c in e["comments"] if c.startswith("#. "))
        refs = " ".join(c[3:] for c in e["comments"] if c.startswith("#: "))
        items.append({"id": unescape(e["id"]), "plural": unescape(e["plural"]) if e.get("plural") else None,
                      **({"context": unescape(e["context"])} if e.get("context") else {}),
                      "note": (note + (" (" + refs + ")" if refs else "")).strip(), "t": ""})
        if maximum and len(items) >= maximum:
            break
    json.dump({"lang": lang, **translation_rules.for_work_file(lang), "items": items}, sys.stdout, ensure_ascii=False, indent=1)
    print()


def placeholders(s: str) -> list:
    """The % placeholders in order (GDScript's % fills them by position, so a
    translation must keep their order), then any {named} ones, including the
    {btn:…} button glyphs (issue #539). A % right after a {name} is a percent
    sign ("{quick}% further"): those texts are never filled in with GDScript's %."""
    return re.findall(r"(?<!\})%[-+ #0]*\d*(?:\.\d+)?[dsfiuxX%]", s) + sorted(re.findall(r"\{[a-z_]+(?::[a-z_0-9]+)?\}", s))


def cmd_apply(path: str) -> int:
    work = json.loads(Path(path).read_text(encoding="utf-8"))
    lang = work["lang"]
    if lang not in LANGUAGES:
        print(f"unknown language {lang}")
        return 1
    done = translations(lang)

    def item_key(i: dict) -> str:
        return key({"id": escape(i["id"]), "plural": escape(i.get("plural") or ""), "context": escape(i.get("context") or "")})

    ids = {item_key(i) for i in work["items"]}
    known = {key(e) for e in pot_entries()}
    bad = 0
    for item in work["items"]:
        t = item.get("t")
        if not t:
            continue
        k = item_key(item)
        if k not in known:
            print(f"not in the POT (skipped): {item['id'][:60]}")
            continue
        if item.get("plural"):
            forms = t if isinstance(t, list) else [t]
            if len(forms) != nplurals(lang):
                print(f"{lang} needs {nplurals(lang)} plural forms: {item['id'][:60]}")
                bad += 1
                continue
            wrong = [f for f in forms if placeholders(f) != placeholders(item["id"]) and placeholders(f) != placeholders(item["plural"])]
            if wrong:
                print(f"placeholders differ: {item['id'][:60]} -> {wrong[0][:60]}")
                bad += 1
                continue
            done[k] = [escape(f) for f in forms]
        else:
            if placeholders(t) != placeholders(item["id"]):
                print(f"placeholders differ: {item['id'][:60]} -> {t[:60]}")
                bad += 1
                continue
            done[k] = escape(t)
    (DIR / f"{lang}.po").write_text(render(lang, done), encoding="utf-8")
    n = sum(1 for k in ids if k in done)
    print(f"{lang}: saved {n} of {len(ids)}" + (f", {bad} refused" if bad else ""))
    return 1 if bad else 0


def main() -> None:
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("status")
    t = sub.add_parser("todo")
    t.add_argument("--lang", required=True, choices=sorted(LANGUAGES))
    t.add_argument("--max", type=int, default=0)
    a = sub.add_parser("apply")
    a.add_argument("work")
    b = sub.add_parser("build")
    b.add_argument("--check", action="store_true")
    args = ap.parse_args()
    if args.cmd == "status":
        cmd_status()
    elif args.cmd == "todo":
        cmd_todo(args.lang, args.max)
    elif args.cmd == "apply":
        sys.exit(cmd_apply(args.work))
    elif args.cmd == "build":
        sys.exit(cmd_build(args.check))


if __name__ == "__main__":
    main()
