#!/usr/bin/env python3
"""Write game/i18n/messages.pot: every player-visible English string in the game (#2).

    python3 tools/game_pot.py          # rewrite game/i18n/messages.pot
    python3 tools/game_pot.py --check  # exit 1 if it's out of date (CI)

The POT is the English source for the game's translations (gettext, which
Godot reads natively). Translations go in game/i18n/<lang>.po later; making
them from this file keeps every existing translation and marks only new or
changed strings.

What it collects
- From game/scripts/**/*.gd: the string literal in tr("…"), tr_n("…", "…", n),
  TranslationServer.translate("…") and translate_plural("…", "…", n). Strings
  built at run time can't be found, so always pass tr() a literal (format it
  after: tr("Caught %d") % n).
- The same English meaning two things gets a context: tr("OK", "a hit") is an
  entry of its own (msgctxt), apart from the OK on a button.
- From game/data/*.json, the fields the game shows through tr(): gear names (gear.json), style names (styles.json), fish names,
  regions, descriptions and lore; quality names; fight mode names and hints;
  spot and boat names; place names and waters; the sea zones' names and where they are; inn names, blurbs and buffs; backpack names and blurbs; the tagline; Sinoi's mumbles (with what each means); ball names (as "%d sapphire" / "%d sapphires", see balls.gd); the support text.
The file has no creation date, so it only changes when the strings do.
"""
import json
import pathlib
import re
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import magazine   # tools/magazine.py
import translation_rules

ROOT = pathlib.Path(__file__).resolve().parent.parent
GAME = ROOT / "game"
OUT = GAME / "i18n" / "messages.pot"
LIT = r'"((?:[^"\\\n]|\\.)*)"'
# Each call's pattern, and what its groups are.
CALLS = [
    (re.compile(r"\btr\(\s*" + LIT + r"\s*\)"), ("id",)),
    (re.compile(r"\bTranslationServer\.translate\(\s*" + LIT + r"\s*\)"), ("id",)),
    (re.compile(r"\b(?:tr|TranslationServer\.translate)\(\s*" + LIT + r"\s*,\s*" + LIT + r"\s*\)"), ("id", "context")),
    (re.compile(r"\btr_n\(\s*" + LIT + r"\s*,\s*" + LIT), ("id", "plural")),
    (re.compile(r"\bTranslationServer\.translate_plural\(\s*" + LIT + r"\s*,\s*" + LIT), ("id", "plural")),
]


# A table inside the call: its strings are literals, but the patterns above can't
# see them, so they'd show in English in every language (the travel reel's names did).
TABLE = re.compile(r"\b(?:tr|TranslationServer\.translate)\(\s*[{\[]")


def tables() -> list:
    """Where a call translates a table's pick: {"a": "…"}[k]."""
    out = []
    for path in sorted((GAME / "scripts").rglob("*.gd")):
        for number, line in enumerate(path.read_text(encoding="utf-8").split("\n"), 1):
            if not line.lstrip().startswith("#") and TABLE.search(line):
                out.append(f"{path.relative_to(ROOT).as_posix()}:{number}")
    return out


def po_escape(text: str) -> str:
    return text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\t", "\\t")


def collect() -> dict:
    """(msgid, msgid_plural or None, context or None) -> list of reference lines. msgids are PO-escaped."""
    found: dict = {}

    def add(msgid, plural, ref, context=None):
        if msgid:
            refs = found.setdefault((msgid, plural, context), [])
            if ref not in refs:
                refs.append(ref)

    for path in sorted((GAME / "scripts").rglob("*.gd")):
        rel = path.relative_to(GAME).as_posix()
        for number, line in enumerate(path.read_text(encoding="utf-8").split("\n"), 1):
            if line.lstrip().startswith("#"):
                continue
            for pattern, groups in CALLS:
                for m in pattern.finditer(line):
                    said = dict(zip(groups, m.groups()))
                    # GDScript and gettext escape strings the same way (\n, \", \\), so the literal is the msgid.
                    # The file only, no line number (issue #200): a line number
                    # changes whenever code above it moves, so every PR rewrote
                    # the POT and two open PRs always conflicted in it.
                    add(said["id"], said.get("plural"), f"#: {rel}", said.get("context"))

    def data(name):
        return json.loads((GAME / "data" / name).read_text(encoding="utf-8"))

    fish = data("fish.json")
    for f in fish.get("fish", []):
        for key in ("name", "aka", "region", "description", "lore"):
            if f.get(key):
                add(po_escape(f[key]), None, f"#. data/fish.json: {f['id']}.{key}")
    for q in fish.get("rewards", {}).get("quality_names", []):
        add(po_escape(q), None, "#. data/fish.json: rewards.quality_names")
    for m in data("fight_modes.json").get("modes", []):
        for key in ("name", "hint"):
            if m.get(key):
                add(po_escape(m[key]), None, f"#. data/fight_modes.json: {m['id']}.{key}")
    for pl in data("places.json").get("places", []):
        add(po_escape(pl["name"]), None, f"#. data/places.json: {pl['id']}.name")
        for f in pl.get("fishing", []):   # a spot with its own name (End Lake, issue #349)
            if f.get("name"):
                add(po_escape(f["name"]), None, f"#. data/places.json: {pl['id']}.fishing name (a place in the World Lore: write it as the glossary does)")
            if f.get("energy_about"):
                add(po_escape(f["energy_about"]), None, f"#. data/places.json: {pl['id']}.fishing energy_about (what this water does to him)")
        if pl.get("water"):
            add(po_escape(pl["water"]), None, f"#. data/places.json: {pl['id']}.water")
    for e in data("routes.json").get("edge_lands", []):   # the lands past the map's edge (#1002)
        add(po_escape(e["name"]), None, f"#. data/routes.json: edge_lands.{e['id']}.name (a land in the World Lore: write it as the glossary does)")
    # The Time Keeper's half timehunks (issue #467): their names (Vraki words,
    # written by sound) and the hours each compares to.
    for st in data("styles.json").get("styles", []):   # issue #581
        for key in ("name", "about"):
            if st.get(key):
                add(po_escape(st[key]), None, f"#. data/styles.json: {st['id']}.{key} (a look sold at a style shop)")
    for h in data("time_keeper.json").get("hunks", []):
        add(po_escape(h["name"]), None, "#. data/time_keeper.json: a half timehunk's name (a Vraki word: write it by sound, as the series' glossaries spell it)")
        add(po_escape(h["compare"]), None, f"#. data/time_keeper.json: the hours {h['name']} compares to")
    # The sea zones on the boat chart and the trip's title (issue #432): their
    # names, and the World Lore's line about where each one is.
    for w in data("waters.json").get("waters", []):   # the fresh ones too: the Journal's water chips (issue #923)
        add(po_escape(w["name"]), None, f"#. data/waters.json: {w['id']}.name (a water region: write it as the glossary's landmarks do)")
    for t in data("barter.json").get("treasures", []):   # what a Cruro trades
        for key in ("name", "about"):
            add(po_escape(t[key]), None, f"#. data/barter.json: treasures.{t['id']}.{key} (a Cruro's treasure)")
    for z in data("water_map.json").get("zones", []):
        add(po_escape(z["where"]), None, f"#. data/water_map.json: {z['id']}.where")
    spots = data("spots.json")
    for s in spots.get("spots", []):
        add(po_escape(s["name"]), None, f"#. data/spots.json: {s['id']}.name")
    for b in spots.get("boats", []):
        add(po_escape(b["name"]), None, f"#. data/spots.json: boats.{b['id']}.name")
    for b in data("balls.json").get("balls", []):
        if b.get("pearls", 1) > 1:
            add(po_escape(f"%d {b['name']}"), po_escape(f"%d {b['name']}s"), f"#. data/balls.json: {b['name']} (count)")
    for place, names in data("inns.json").get("names", {}).items():   # issue #261
        for tier, name in names.items():
            if name != "{to-do}":
                add(po_escape(name), None, f"#. data/inns.json: names.{place}.{tier} (an inn's name: plain words are translated, a coined one inside stays coined: write it as the glossary's landmarks do)")
    city = data("city_points.json")   # issue #1103
    for sid, s in city.get("services", {}).items():
        add(po_escape(s["line"]), None, f"#. data/city_points.json: services.{sid}.line (what a spot of the town is for, on its card in the city view)")
        add(po_escape(s["go"]), None, f"#. data/city_points.json: services.{sid}.go (the button that goes in there)")
    for g in city.get("markets", {}).get("groups", []):   # issue #1181
        add(po_escape(g["name"]), None, f"#. data/city_points.json: markets.groups.{g['id']} (the button that shops side by side in a town share: the title over a wheel of them)")
    for who, why in city.get("access", {}).items():   # issue #1123
        if why:
            add(po_escape(why), None, f"#. data/city_points.json: access.{who} (on the card of a place Sinoi doesn't go into, instead of what it's for)")
    inns = {name for names in data("inns.json").get("names", {}).values() if isinstance(names, dict) for name in names.values()}
    views = data("city_views.json")
    for place, view in {**views.get("places", {}), **views.get("views", {})}.items():
        doors = {d.get("point") for d in view.get("doors", [])}
        for p in view["points"] + view.get("doors", []) + view.get("floors", []):
            opens = city["landmarks"].get(p["id"], city["kinds"].get(p.get("kind"), "")) or p["id"] in doors or p in view.get("doors", []) or p in view.get("floors", []) or city["access"].get(p.get("access", "public"), "?")
            if p.get("name") and opens and p["name"] not in inns:   # an inn's name is inns.json's
                add(po_escape(p["name"]), None, f"#. data/city_views.json: a landmark in {place} (the World Lore's: write it as the glossary's landmarks do)")
    for n in data("inns.json").get("road", {}).get("names", []):   # issue #360
        add(po_escape(n["name"]), None, f"#. data/inns.json: road.names {n['from']}-{n['to']} (a road inn's name: plain words are translated, a coined one inside stays coined: write it as the glossary's landmarks do)")
    for t in data("inns.json").get("tiers", []):
        for key in ("name", "about"):
            if t.get(key):
                add(po_escape(t[key]), None, f"#. data/inns.json: {t['id']}.{key}")
        if t.get("buff", {}).get("name"):
            add(po_escape(t["buff"]["name"]), None, f"#. data/inns.json: {t['id']}.buff.name")
    cal = data("calendar.json")
    for m in cal.get("months", []):
        add(po_escape(m["name"]), None, "#. data/calendar.json: month (a name: written by sound)")
        add(po_escape(m["season"]), None, "#. data/calendar.json: season")
    for w in cal.get("weekdays", []):
        add(po_escape(w), None, "#. data/calendar.json: weekday (a name: written by sound)")
    if cal.get("era"):
        add(po_escape(cal["era"]), None, "#. data/calendar.json: era (After Ganyrami)")
    for c in data("competitions.json").get("competitions", []):   # issue #725
        add(po_escape(c["name"]), None, f"#. data/competitions.json: {c['id']}.name (a fishing competition's name: plain words translated, a place's name written as the glossary does)")
    for k, sk in data("fish_skills.json").get("skills", {}).items():   # issue #741
        add(po_escape(sk["name"]), None, f"#. data/fish_skills.json: {k}.name (a fish's skill in the World Lore, Fauna.md: plain words, translated)")
    for k, n in data("weather.json").get("names", {}).items():
        add(po_escape(n), None, f"#. data/weather.json: weather {k}")
    for t in data("roundies.json").get("trinkets", []):
        for key in ("name", "about"):
            add(po_escape(t[key]), None, f"#. data/roundies.json: {t['id']}.{key}")
    for b in data("backpack.json").get("bags", []):
        for key in ("name", "about"):
            if b.get(key):
                add(po_escape(b[key]), None, f"#. data/backpack.json: bags.{b['id']}.{key}")
    gear = data("gear.json")
    for w in gear.get("weights", []):
        add(po_escape(w["name"]), None, f"#. data/gear.json: weights.{w['id']}.name")
    for group in ("rods", "reels", "tackle", "camps", "nets"):
        for g in gear.get(group, []):
            for key in ("name", "about"):
                if g.get(key):
                    add(po_escape(g[key]), None, f"#. data/gear.json: {g['id']}.{key}")
    for k in data("eguas.json").get("kinds", []):   # issue #279
        for key in ("name", "about"):
            add(po_escape(k[key]), None, f"#. data/eguas.json: {k['id']}.{key} (an Egua: a heavy horse with a hippo's head; the name is written by sound)")
    for st in data("steen.json").get("stages", []):   # issue #435
        for key in ("name", "about"):
            add(po_escape(st[key]), None, f"#. data/steen.json: stages.{st['id']}.{key} (Steen: the World Lore's calming herb Sinoi chews; the name is written by sound)")
    itanema = data("itanema.json")   # issue #839
    for m in itanema.get("moods", []):
        add(po_escape(m["name"]), None, f"#. data/itanema.json: moods.{m['id']}")
    for g in itanema.get("gifts", []):
        for key in ("name", "about"):
            add(po_escape(g[key]), None, f"#. data/itanema.json: gifts.{g['id']}.{key}")
    for t in data("home.json").get("tanks", []):   # issue #951
        add(po_escape(t["name"]), None, f"#. data/home.json: tanks.{t['id']}.name")
    intro = data("intro_quests.json")   # issue #887
    for sid, st in intro.get("steps", {}).items():
        for key in ("title", "text"):
            add(po_escape(st[key]), None, f"#. data/intro_quests.json: steps.{sid}.{key}")
    for cid, c in intro.get("cards", {}).items():
        for i, text in enumerate([c["title"]] + c.get("lines", []) + [c["button"]]):
            add(po_escape(text), None, f"#. data/intro_quests.json: cards.{cid}")
    for st in data("sleep.json").get("stages", []):   # issue #814
        for key in ("name", "about"):
            if st.get(key):
                add(po_escape(st[key]), None, f"#. data/sleep.json: stages.{st['id']}.{key} (how long Sinoi has gone without sleep)")
    for line in data("true_king.json").get("lines", []):   # issue #690
        if line.get("who") == "sinoi":
            add(po_escape(line["text"]), None, f"#. data/true_king.json: Sinoi mumbles to the True Sanbi King. It means: {line.get('means', '')} Translate the meaning, then mumble it as he does: words clipped and run together with apostrophes (see CLAUDE.md).")
        else:
            add(po_escape(line["text"]), None, f"#. data/true_king.json: the True Sanbi King's encounter ({line.get('who')}, {line.get('source')})")
    lines = data("sinoi_lines.json").get("lines", {})
    for moment, said in lines.items():
        for line in said:
            add(po_escape(line["say"]), None, f"#. data/sinoi_lines.json: Sinoi mumbles ({moment}). It means: {line.get('means', '')} Translate the meaning, then mumble it as he does: words clipped and run together with apostrophes, CAPITALS when he shouts (see CLAUDE.md).")
    road = data("road_lines.json").get("lines", {})   # issue #626
    for moment, said in road.items():
        for line in said:
            add(po_escape(line["say"]), None, f"#. data/road_lines.json: Sinoi mumbles on the road ({moment}). It means: {line.get('means', '')} Translate the meaning, then mumble it as he does: words clipped and run together with apostrophes, CAPITALS when he shouts (see CLAUDE.md).")
    for g in data("achievements.json").get("groups", []):
        add(po_escape(g["name"]), None, f"#. data/achievements.json: the {g['id']} group (a tab on the Achievements screen)")
    for a in data("achievements.json").get("achievements", []):
        for key in ("name", "about"):
            add(po_escape(a[key]), None, f"#. data/achievements.json: {a['id']}.{key}")
    for j in data("junk.json").get("items", []):   # issue #349
        add(po_escape(j["name"]), None, f"#. data/junk.json: {j['id']}.name (junk or treasure from the World Lore)")
        add(po_escape(j["lore"]), None, f"#. data/junk.json: {j['id']}.lore (a line about it)")
    for g in data("land_games.json").get("games", []):   # issue #257
        add(po_escape(g["name"]), None, f"#. data/land_games.json: {g['id']}.name (a land game: Sinoi off the line)")
        add(po_escape(g["hint"]), None, f"#. data/land_games.json: {g['id']}.hint (how to play it)")
    for pose in data("photo.json").get("poses", []):   # issue #727
        add(po_escape(pose["name"]), None, f"#. data/photo.json: poses.{pose['id']} (a pose for the Journal's photo)")
    for fid, f in data("land_games.json").get("festivals", {}).items():   # issue #765
        add(po_escape(f["name"]), None, f"#. data/land_games.json: festivals.{fid}.name (a festival with games Sinoi can take part in)")
    restaurants = data("restaurants.json")   # issue #712
    for d in restaurants.get("dishes", []):
        add(po_escape(d["name"]), None, f"#. data/restaurants.json: {d['id']}.name (a dish from the World Lore, served at {', '.join(d['places'])})")
        add(po_escape(d["about"]), None, f"#. data/restaurants.json: {d['id']}.about (what the dish is)")
    crafting = data("crafting.json")   # issue #351
    for r in crafting.get("recipes", []):
        add(po_escape(r["name"]), None, f"#. data/crafting.json: {r['id']}.name (a recipe: something Sinoi makes out of junk)")
        add(po_escape(r["what"]), None, f"#. data/crafting.json: {r['id']}.what (what it does)")
    for g in crafting.get("games", []):
        add(po_escape(g["name"]), None, f"#. data/crafting.json: {g['id']}.name (a craft game: how Sinoi makes something)")
        add(po_escape(g["hint"]), None, f"#. data/crafting.json: {g['id']}.hint (how to play it)")
    road = data("road_events.json")   # issue #253
    for e in road.get("events", []):
        for key in ("title", "text"):
            add(po_escape(e[key]), None, f"#. data/road_events.json: {e['id']}.{key} (an event on the road; kid friendly, plain words)")
        for c in e.get("choices", []):
            add(po_escape(c["text"]), None, f"#. data/road_events.json: {e['id']}: a choice (a button)")
            for effects in ("do", "win", "lose"):
                if c.get(effects, {}).get("says"):
                    add(po_escape(c[effects]["says"]), None, f"#. data/road_events.json: {e['id']}: what happens after \"{c['text']}\"")
    for o in road.get("omens", []):
        add(po_escape(o["text"]), None, f"#. data/road_events.json: omens.{o['id']} (a sign or a rumour on the road)")
    for f in road.get("standing", {}).get("factions", []):   # issue #983
        add(po_escape(f["name"]), None, f"#. data/road_events.json: standing.factions.{f['id']}.name (a faction from the World Lore, as in Factions.md)")
        add(po_escape(f["about"]), None, f"#. data/road_events.json: standing.factions.{f['id']}.about (what standing with them does, in the Journal)")
        if f.get("friend"):
            add(po_escape(f["friend"]["text"]), None, f"#. data/road_events.json: standing.factions.{f['id']}.friend (a choice, a button: they know Sinoi)")
    tagline = data("credits.json").get("tagline")
    if tagline:
        add(po_escape(tagline), None, "#. data/credits.json: tagline (the text the main menu's Share sends)")
    for line in data("credits.json").get("attribution", []):
        add(po_escape(line), None, "#. data/credits.json: attribution (the home screen's footer, one line each; the series title and the names stay in English)")
    # Sound cues on screen (#610): the words for each sound.
    for sound, words in data("access.json").get("captions", {}).items():
        add(po_escape(words), None, "#. data/access.json: captions (Sound cues on screen, the %s sound)" % sound)
    ps = data("credits.json").get("attribution_ps")
    if ps:
        add(po_escape(ps), None, "#. data/credits.json: attribution_ps (Claude's reply under the footer's joke, smaller)")
    support = data("credits.json").get("support_text")
    if support:
        add(po_escape(support), None, "#. data/credits.json: support_text")
    for part, words in data("credits.json").get("support_screen", {}).items():
        add(po_escape(words), None, f"#. data/credits.json: support_screen.{part}")
    # Tight Lines, the magazine guide (issue #1167): written once, in tools/site_parts/magazine.json.
    for text, note in magazine.strings():
        add(po_escape(text), None, f"#. data/magazine.json: {note}. Keep every {{name}} as it is: the game puts a number there" if "{" in text else f"#. data/magazine.json: {note}")
    return found


def sort_key(msgid: str, plural=None, context=None) -> tuple:
    """The order of entries in messages.pot and the .po files: by the English
    text, ignoring case and leading punctuation (#407)."""
    bare = msgid.lstrip("<>%+-*.( \\\"'")
    return (bare.casefold(), msgid, plural or "", context or "")


def render(found: dict) -> str:
    out = [
        "# Sinoi the Fisherman: every player-visible string of the game, in English.",
        "# Generated by tools/game_pot.py; don't edit by hand. How each name is",
        f"# written in each language: {translation_rules.PAGE}",
        "# (the Vraki Atlas), and CLAUDE.md, \"Translations\".",
        'msgid ""',
        'msgstr ""',
        '"Project-Id-Version: Sinoi the Fisherman\\n"',
        '"MIME-Version: 1.0\\n"',
        '"Content-Type: text/plain; charset=UTF-8\\n"',
        '"Content-Transfer-Encoding: 8bit\\n"',
        "",
    ]
    # Sorted by the English text, not by script (#407): two PRs that add
    # strings to the same screen then add them in different places, so they
    # rarely conflict.
    for (msgid, plural, context), refs in sorted(found.items(), key=lambda kv: sort_key(*kv[0])):
        out += [r for r in refs if r.startswith("#.")]
        out += [r for r in refs if r.startswith("#:")]
        if re.search(r"%[-+ #0]*\d*(?:\.\d+)?[dsfiuxX]", msgid):
            out.append("#, c-format")
        if context:
            out.append(f'msgctxt "{context}"')
        out.append(f'msgid "{msgid}"')
        if plural is None:
            out.append('msgstr ""')
        else:
            out += [f'msgid_plural "{plural}"', 'msgstr[0] ""', 'msgstr[1] ""']
        out.append("")
    return "\n".join(out)


def main() -> None:
    if tables():
        sys.exit("tr() around a table, whose strings can't be collected; put tr() around each string in it: " + ", ".join(tables()))
    text = render(collect())
    old = OUT.read_text(encoding="utf-8") if OUT.exists() else ""
    if "--check" in sys.argv[1:]:
        if text != old:
            sys.exit("game/i18n/messages.pot is out of date: run python3 tools/game_pot.py and commit it.")
        print("game/i18n/messages.pot is up to date")
        return
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(text, encoding="utf-8")
    print(f"wrote {OUT.relative_to(ROOT)}: {len(collect())} strings")


if __name__ == "__main__":
    main()
