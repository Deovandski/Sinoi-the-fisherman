"""Tight Lines, the game's old-school magazine guide (issue #1167; Deovandski: "generate a magazine-like guide for this
game. I want to have it on the game itself, where it shows like a magazine and the user flips the page to read through,
but also have it on the website generating a PDF for the user to download and print. So the source of truth for this
will live in the website").

One source: tools/site_parts/magazine.json (the words, the pages and the tips), filled in from the game's own data
(game/data/*.json): every {number}, fish, mini-game, bait, recipe, competition and achievement. From it come:

- piece(): the pages of site/magazine.html (the "magazine" piece of tools/sync_site.py), which tools/magazine_pdf.py
  prints to the PDF at every deploy;
- game_copy(): game/data/magazine.json, which the game's magazine reads (scripts/magazine/magazine.gd);
- pictures(): game/assets/magazine/pic_<name>.png, put together from the game's own art (the illustrator's version
  first), and the website's copies of every picture in site/img/magazine/;
- strings(): the texts for the game's translations (tools/game_pot.py). A {number} stays in the text there, so a
  number that changes never makes a translation stale; from_game() gives the website the same translations.

Run python3 tools/sync_site.py after a change. It stops when a {number} doesn't exist, when an achievement has no tip,
or when a mini-game or a medal has no picture (python3 tools/magazine_shots.py takes those).
"""

import functools
import html
import io
import json
import pathlib
import re
import sys

import field_guide
import hero_art
import version

ROOT = pathlib.Path(__file__).resolve().parent.parent
GAME = ROOT / "game"
SOURCE = ROOT / "tools/site_parts/magazine.json"
COPY = GAME / "data/magazine.json"
ART = GAME / "assets/magazine"
SITE_ART = ROOT / "site/img/magazine"
TOKEN = re.compile(r"\{([a-z_]+)\}")
LAYERS = ["sky", "clouds", "far", "water", "near"]   # FishingScene's order; "fg" goes in front of Sinoi
COMPETITION_WINS = {   # Competitions.type_text(): the same words, so the same translations
    "biggest": "The biggest single fish wins.", "most": "The most fish in the day wins.",
    "fastest": "The first fish landed after sunrise wins.", "kinds": "The most kinds of fish in the day wins.",
    "legend": "Land a legend during its days."}
HIDDEN = "Hidden achievement"   # achievements_screen.gd


def _stop(why: str) -> None:
    sys.exit("magazine: " + why)


def _data(name: str) -> dict:
    return json.loads((GAME / "data" / name).read_text(encoding="utf-8"))


@functools.lru_cache(maxsize=None)
def source() -> dict:
    return json.loads(SOURCE.read_text(encoding="utf-8"))


# ------------------------------------------------------------------ the numbers

def _number(spec: str) -> str:
    if spec == "@fish_games":
        return str(len(field_guide.modes()))
    where, _, how = spec.partition("|")
    file, _, path = where.partition(":")
    value = _data(file)
    for key in path.split("."):
        if isinstance(value, list):
            # A list's entry by its "id", or by its place.
            by_id = [v for v in value if isinstance(v, dict) and v.get("id") == key]
            value = by_id[0] if by_id else value[int(key)] if key.isdigit() and int(key) < len(value) else None
        else:
            value = value.get(key) if isinstance(value, dict) else None
        if value is None:
            _stop(f"no {spec} in the game's data")
    if how == "count":
        return str(len(value))
    if how == "percent":
        value = value * 100
    elif how == "times":
        value = (value - 1) * 100
    value = round(float(value), 2)
    return str(int(value)) if value == int(value) else str(value)


@functools.lru_cache(maxsize=None)
def numbers() -> dict:
    return {k: _number(v) for k, v in source()["numbers"].items()}


def fill(text: str) -> str:
    """`text` with its {numbers} in place."""
    def one(m):
        if m.group(1) not in numbers():
            _stop(f"unknown number {m.group(0)} in: {text}")
        return numbers()[m.group(1)]
    return TOKEN.sub(one, text)


# ------------------------------------------------------------------ the pages, filled in
# A card is {"pic", "name", "facts": [parts], "text": [strings], "tip"}. A part is a string (translated), {"raw": …}
# (numbers and signs, the same in every language) or {"pearls": …} (an amount, with the coin). A picture is "kind/name":
# fish/<id>, item/<junk id>, game/<id>, land/<id>, medal/<id> or pic/<name of source()["pictures"]>.

def _fish_cards(hashed: bool) -> list:
    weights = {w["id"]: w["name"] for w in _data("gear.json")["weights"]}
    out = []
    for f in field_guide.fish():
        if bool(f.get("hash_of")) != hashed:
            continue
        facts = []
        if not hashed:   # a Hash fish lives where its plain fish does, and bites at night
            facts = [field_guide.KINDS[k] for k in f.get("waters", [])] + [field_guide.TIMES[t] for t in field_guide.TIMES if t in f["times"]]
        facts.append(weights[f.get("weight", "light")])
        lo, hi = f["pearls"]
        facts.append({"pearls": str(lo) if lo == hi else f"{lo}–{hi}"})
        out.append({"pic": "fish/" + f["id"], "name": f["name"], "facts": facts})
    return out


def _game_cards(block: dict) -> list:
    land = block["games"] == "land"
    games = field_guide.land_games() if land else field_guide.modes()
    tips = source()["game_tips"]
    if not land:
        for gid in tips:
            if gid not in {g["id"] for g in games}:
                _stop(f"game_tips has {gid}, which isn't a fish game")
    out = []
    for g in games[block["from"]:block["to"]]:
        card = {"pic": ("land/" if land else "game/") + g["id"], "name": g["name"], "text": [g["hint"]]}
        if not land:
            if g["id"] not in tips:
                _stop(f"the fish game {g['id']} has no line in game_tips")
            card["tip"] = tips[g["id"]]
        out.append(card)
    return out


def _bait_cards() -> list:
    items = {i["id"]: i for i in _data("junk.json")["items"]}
    names = {f["id"]: f["name"] for f in field_guide.fish()}
    return [{"pic": "item/" + bid, "name": items[bid]["name"], "facts": [names[f] for f in draws]}
            for bid, draws in _data("bait.json")["draws"].items()]


def _recipe_cards() -> list:
    names = {i["id"]: i["name"] for i in _data("junk.json")["items"]} | {f["id"]: f["name"] for f in field_guide.fish()}
    out = []
    for r in _data("crafting.json")["recipes"]:
        facts = []
        for item, n in r["from"].items():
            if n > 1:
                facts.append({"raw": f"{n} ×"})
            facts.append(names[item])
        out.append({"pic": "item/" + r["makes"], "name": r["name"], "facts": facts, "text": [r["what"]]})
    return out


def _competition_rows() -> dict:
    places = _data("places.json")
    names = {p["id"]: p["name"] for p in places["places"]}
    shut = places["travel"]["off_limits"]
    rows = []
    for c in _data("competitions.json")["competitions"]:
        if c["place"] in shut:
            continue   # Sinoi doesn't go there
        last = c["day"] + int(c.get("days", 1)) - 1
        day = str(c["day"]) if last == c["day"] else f"{c['day']}–{last}"
        rows.append([[c["month"], {"raw": day}], c["name"], names[c["place"]], COMPETITION_WINS[c["type"]]])
    return {"head": ["Date", "Competition", "Place", "What wins"], "rows": rows}


def _achievement_cards(group: str) -> list:
    data = _data("achievements.json")["achievements"]
    tips = source()["achievement_tips"]
    ids = {a["id"] for a in data}
    if ids - set(tips):
        _stop("no line in achievement_tips for: " + ", ".join(sorted(ids - set(tips))))
    if set(tips) - ids:
        _stop("achievement_tips has unknown achievements: " + ", ".join(sorted(set(tips) - ids)))
    out = []
    for a in data:
        if a["group"] != group:
            continue
        if a.get("hidden"):
            out.append({"pic": "medal/" + a["id"], "name": HIDDEN, "tip": tips[a["id"]], "id": a["id"]})
        else:
            out.append({"pic": "medal/" + a["id"], "name": a["name"], "text": [a["about"]], "tip": tips[a["id"]], "id": a["id"]})
    if not out:
        _stop(f"no achievements in the group {group}")
    return out


def _expand(block: dict) -> dict:
    if "contents" in block:
        return {"kind": "contents"}
    if "fish" in block:
        return {"kind": "cards", "look": "fish", "cards": _fish_cards(block["fish"] == "hash")}
    if "games" in block:
        return {"kind": "cards", "look": "games", "cards": _game_cards(block)}
    if "baits" in block:
        return {"kind": "cards", "look": "items", "cards": _bait_cards()}
    if "recipes" in block:
        return {"kind": "cards", "look": "items", "cards": _recipe_cards()[block["from"]:block["to"]]}
    if "achievements" in block:
        return {"kind": "cards", "look": "medals", "cards": _achievement_cards(block["achievements"])[block.get("from", 0):block.get("to")]}
    if "postcards" in block:
        return {"kind": "cards", "look": "postcards",
                "cards": [{"pic": "pic/" + c["pic"], "name": c["name"], "text": [c["text"]]} for c in block["postcards"]]}
    if "competitions" in block:
        return {"kind": "table", **_competition_rows()}
    if "table" in block:
        return {"kind": "table", **block["table"]}
    if "pic" in block:
        return {"kind": "pic", "pic": "pic/" + block["pic"], "caption": block["caption"]}
    if "letters" in block:
        return {"kind": "letters", "letters": block["letters"]}
    for kind in ("p", "h", "tip", "secret", "warn"):
        if kind in block:
            return {"kind": kind, "text": block[kind]}
    for kind in ("steps", "list"):
        if kind in block:
            return {"kind": kind, "items": block[kind]}
    _stop(f"unknown block {json.dumps(block)[:80]}")


@functools.lru_cache(maxsize=None)
def pages() -> list:
    out = []
    for p in source()["pages"]:
        if p["colour"] not in ("sea", "coral", "gold", "kelp", "hash"):
            _stop(f"the page {p['id']} has no such colour: {p['colour']}")
        out.append({**{k: p[k] for k in ("id", "tab", "kicker", "title", "colour")}, "blocks": [_expand(b) for b in p["blocks"]]})
    if len({p["id"] for p in out}) != len(out):
        _stop("two pages have the same id")
    shown = [c["pic"] for p in out for b in p["blocks"] for c in b.get("cards", [])]
    for kind, wanted in (("game", field_guide.modes()), ("land", field_guide.land_games()), ("medal", _data("achievements.json")["achievements"]),
                         ("fish", field_guide.fish())):
        for one in wanted:
            if shown.count(f"{kind}/{one['id']}") != 1:
                _stop(f"{kind}/{one['id']} is on {shown.count(kind + '/' + one['id'])} pages; it should be on one (see 'from' and 'to')")
    if len([b for p in out for b in p["blocks"] if b.get("look") == "items" for c in b["cards"]]) != len(_bait_cards()) + len(_recipe_cards()):
        _stop("a recipe or a bait is missing, or on two pages (see 'from' and 'to')")
    return out


# The small headings of the boxes, the letters and the back cover.
WORDS = {"tip": "Hot tip!", "secret": "Top secret", "warn": "Careful!",
         "letters": "Letters", "contents": "Contents", "free": "Free, with no ads and nothing to buy."}


# ------------------------------------------------------------------ every text, for the translations

def _texts(node) -> list:
    if isinstance(node, str):
        return [node]
    if isinstance(node, list):
        return [t for n in node for t in _texts(n)]
    if isinstance(node, dict):
        if "raw" in node or "pearls" in node:
            return []
        skip = ("kind", "look", "pic", "id", "colour")
        return [t for k, v in node.items() if k not in skip for t in _texts(v)]
    return []


def strings() -> list:
    """Every text the game's magazine shows, each once: (text, a note for the translator)."""
    s = source()
    seen = {}
    head = [s["strap"], s["issue"], s["price"], *s["cover"], *s["back"], *WORDS.values()]
    for t in head:
        seen.setdefault(t, "the magazine's cover and small words")
    for p in pages():
        for t in _texts(p):
            seen.setdefault(t, f"the magazine guide, page \"{p['title']}\"")
    used = {m for t in seen for m in TOKEN.findall(t)}
    for t in seen:
        fill(t)   # stops on an unknown {number}
    if set(s["numbers"]) - used:
        _stop("numbers nothing uses: " + ", ".join(sorted(set(s["numbers"]) - used)))
    return list(seen.items())


def from_game(translations: dict) -> dict:
    """The website's text (numbers in place) -> its translation, from the game's: {text: translation}."""
    out = {}
    for t, _ in strings():
        if TOKEN.search(t) and translations.get(t):
            out[fill(t)] = fill(translations[t])
    return out


# ------------------------------------------------------------------ the game's copy

def game_copy() -> str:
    s = source()
    data = {
        "_about": ["Generated by tools/magazine.py from tools/site_parts/magazine.json and the game's data (issue #1167).",
                   "Never edit it: change the source, then run python3 tools/sync_site.py."],
        **{k: s[k] for k in ("title", "strap", "issue", "price", "cover", "cover_alt", "back")},
        "words": WORDS, "number": version.base(), "numbers": numbers(), "pages": pages()}
    return json.dumps(data, ensure_ascii=False, indent=1) + "\n"


# ------------------------------------------------------------------ the pictures

def _compose(name: str, spec: dict) -> bytes:
    from PIL import Image, ImageDraw
    w, h = spec["size"]
    out = Image.new("RGBA", (w, h), "#" + spec["ground"] if "ground" in spec else (0, 0, 0, 0))

    def layer(which: str) -> None:
        season = spec.get("season", "")
        base = f"spots/{spec['scene']}/bg_{spec['scene']}_"
        for rel in ([base + season + "_" + which] if season else []) + [base + which]:
            try:
                img = Image.open(hero_art._find(rel + ".png")).convert("RGBA")
            except FileNotFoundError:
                continue
            x, y = spec["view"]
            out.alpha_composite(img.crop((x, y, x + w, y + h)))   # the water's first frame is its first 320 px
            return
        _stop(f"the picture {name}: no {which} layer for {spec['scene']}")

    if "scene" in spec:
        for which in LAYERS:
            layer(which)
    for a in spec["add"]:
        if "line" in a:   # a fishing line, from the rod's tip to the hook
            ImageDraw.Draw(out).line([tuple(p) for p in a["line"]], fill="#" + a["colour"], width=1)
            continue
        img = Image.open(hero_art._find(a["src"] + ".png")).convert("RGBA")
        if a.get("tag") is not None:
            r = hero_art._tag_frames(hero_art._sheet(a["src"])[1], a["tag"])[0]["frame"]
            img = img.crop((r["x"], r["y"], r["x"] + r["w"], r["y"] + r["h"]))
        if "frame" in a:
            x, y, fw, fh = a["frame"]
            img = img.crop((x, y, x + fw, y + fh))
        if a.get("flip"):
            img = img.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        if a.get("times", 1) != 1:
            img = img.resize((img.width * a["times"], img.height * a["times"]), Image.NEAREST)
        at = a["at"]
        spot = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        spot.paste(img, (at[0], at[1]))
        out.alpha_composite(spot)
    if "scene" in spec:
        layer("fg")
    if "tint" in spec:
        r, g, b = spec["tint"]
        px = out.convert("RGB").split()
        out = Image.merge("RGB", [c.point(lambda v, t=t: v * t // 255) for c, t in zip(px, (r, g, b))])
    buf = io.BytesIO()
    out.save(buf, "PNG", optimize=True)
    return buf.getvalue()


@functools.lru_cache(maxsize=None)
def _art(rel: str) -> pathlib.Path:
    return hero_art._find(rel + ".png")


def _wanted() -> set:
    """Every picture the pages show."""
    out = {"pic/cover"}
    for p in pages():
        for b in p["blocks"]:
            if b["kind"] == "pic":
                out.add(b["pic"])
            out |= {c["pic"] for c in b.get("cards", [])}
    return out


def _file(pic: str) -> str:
    return pic.replace("/", "_") + ".png"


def pictures() -> list:
    """(where it goes, its bytes) of every picture: the scenes put together for the game, then the website's copies."""
    out = []
    specs = source()["pictures"]
    for pic in sorted(_wanted()):
        kind, _, name = pic.partition("/")
        if kind == "pic":
            if name not in specs:
                _stop(f"no picture called {name}")
            data = _compose(name, specs[name])
            out.append((ART / _file(pic), data))
        elif kind == "fish":
            continue   # the Field guide's copies, site/img/fish/
        elif kind == "item":
            data = _art(f"junk/{name}_big32").read_bytes()
        else:
            shot = ART / _file(pic)
            if not shot.exists():
                _stop(f"no picture of {pic}: run python3 tools/magazine_shots.py")
            data = shot.read_bytes()
        out.append((SITE_ART / _file(pic), data))
    return out


# ------------------------------------------------------------------ the website's page

def _e(text: str) -> str:
    return html.escape(fill(text), quote=False)


def _part(p, coin: bool = True) -> str:
    if isinstance(p, str):
        return f"<span>{_e(p)}</span>"
    if "raw" in p:
        return f'<b translate="no">{html.escape(p["raw"])}</b>'
    return f'<b class="mg-pearls" translate="no"><bdi dir="ltr">{p["pearls"]}</bdi> <img src="img/fish/pearl.png" width="16" height="16" alt="" data-no-zoom></b>'


def _size(pic: str) -> tuple:
    from PIL import Image
    kind, _, name = pic.partition("/")
    if kind == "pic":
        return tuple(source()["pictures"][name]["size"])
    return {"fish": (32, 32), "item": (32, 32), "medal": (32, 32)}.get(kind, (120, 120))


def _img(pic: str, alt: str = "", cls: str = "") -> str:
    w, h = _size(pic)
    src = f"img/fish/{pic[5:]}.png" if pic.startswith("fish/") else "img/magazine/" + _file(pic)
    return (f'<img{f" class={chr(34)}{cls}{chr(34)}" if cls else ""} src="{src}" width="{w * 2}" height="{h * 2}" '
            f'alt="{html.escape(fill(alt))}"{"" if alt else " data-no-zoom"} loading="lazy">')


def _card(c: dict, look: str) -> list:
    out = [f'<article class="mg-card{" mg-card--hidden" if c["name"] == HIDDEN else ""}">', "  " + _img(c["pic"]), '  <div class="mg-card__text">', f"    <h3>{_e(c['name'])}</h3>"]
    if c.get("facts"):
        out.append('    <p class="mg-facts">' + " ".join(_part(p) for p in c["facts"]) + "</p>")
    out += [f"    <p>{_e(t)}</p>" for t in c.get("text", [])]
    if c.get("tip"):
        out.append(f'    <p class="mg-pro">{_e(c["tip"])}</p>')
    return out + ["  </div>", "</article>"]


def _block(b: dict) -> list:
    kind = b["kind"]
    if kind == "p":
        return [f"<p>{_e(b['text'])}</p>"]
    if kind == "h":
        return [f"<h3>{_e(b['text'])}</h3>"]
    if kind in ("tip", "secret", "warn"):
        return [f'<aside class="mg-box mg-box--{kind}">', f"  <h3>{_e(WORDS[kind])}</h3>", f"  <p>{_e(b['text'])}</p>", "</aside>"]
    if kind in ("steps", "list"):
        tag = "ol" if kind == "steps" else "ul"
        return [f'<{tag} class="mg-{kind}">', *[f"  <li>{_e(t)}</li>" for t in b["items"]], f"</{tag}>"]
    if kind == "table":
        cell = lambda c: "".join([" ".join(_part(p) for p in c)]) if isinstance(c, list) else _e(c)
        return ['<div class="mg-scroll">', '  <table class="mg-table">',
                "    <thead><tr>" + "".join(f'<th scope="col">{_e(h)}</th>' for h in b["head"]) + "</tr></thead>", "    <tbody>",
                *["      <tr>" + "".join(f"<td>{cell(c)}</td>" for c in row) + "</tr>" for row in b["rows"]],
                "    </tbody>", "  </table>", "</div>"]
    if kind == "pic":
        return ['<figure class="mg-pic">', "  " + _img(b["pic"], b["caption"]), f"  <figcaption>{_e(b['caption'])}</figcaption>", "</figure>"]
    if kind == "letters":
        out = ['<div class="mg-letters">', f"  <h3>{_e(WORDS['letters'])}</h3>"]
        for x in b["letters"]:
            out += [f'  <p class="mg-q">{_e(x["q"])}</p>', f'  <p class="mg-from">{_e(x["from"])}</p>', f'  <p>{_e(x["a"])}</p>']
        return out + ["</div>"]
    if kind == "contents":
        out = ['<nav class="mg-contents" aria-label="' + html.escape(WORDS["contents"]) + '">', "  <ol>"]
        for i, p in enumerate(pages()):
            out.append(f'    <li><a href="#{p["id"]}"><span>{_e(p["tab"])}</span><b translate="no">{i + 2}</b></a></li>')
        return out + ["  </ol>", "</nav>"]
    if kind == "cards":
        out = [f'<div class="mg-cards mg-cards--{b["look"]}">']
        for c in b["cards"]:
            out += ["  " + line for line in _card(c, b["look"])]
        return out + ["</div>"]
    _stop(f"no way to write a {kind}")


def intro() -> str:
    """The page's own words, over the magazine: what it is, and the PDF."""
    w = source()["site"]
    return "\n".join([
        '<header class="mg-head">', f'  <p class="mg-head__kicker">{_e(w["kicker"])}</p>',
        f'  <h1 translate="no">{_e(source()["title"])}</h1>', f'  <p class="mg-head__lede">{_e(w["lede"])}</p>',
        f'  <p class="mg-head__get"><a class="btn mg-get" href="{PDF}" download>{_e(w["download"])}</a></p>',
        f'  <p class="mg-head__note"><span>{_e(w["print_hint"])}</span> <span>{_e(w["in_game"])}</span> <span>{_e(w["updated"])}</span></p>',
        "</header>"])


PDF = "tight-lines.pdf"   # written next to the page at every deploy, one per language (tools/magazine_pdf.py)


def piece() -> str:
    s = source()
    credits = _data("credits.json")
    issue = f'<span>{_e(s["issue"])}</span> <b translate="no">{version.base()}</b>'
    out = ['<div class="mg-pages">', '<section class="mg-page mg-cover" id="cover">',
           "  " + _img("pic/cover", s["cover_alt"], "mg-cover__art").replace(' loading="lazy"', ""),
           '  <div class="mg-cover__top">', f'    <h2 class="mg-logo" translate="no">{_e(s["title"])}</h2>',
           f'    <p class="mg-cover__strap">{_e(s["strap"])}</p>', "  </div>",
           '  <ul class="mg-cover__lines">', *[f"    <li>{_e(t)}</li>" for t in s["cover"]], "  </ul>",
           f'  <p class="mg-cover__issue">{issue}</p>', f'  <p class="mg-cover__price">{_e(s["price"])}</p>', "</section>"]
    for i, p in enumerate(pages()):
        out += [f'<section class="mg-page mg-page--{p["colour"]}" id="{p["id"]}" aria-labelledby="{p["id"]}-h">',
                '  <header class="mg-band">', f'    <p class="mg-kicker">{_e(p["kicker"])}</p>', f'    <h2 id="{p["id"]}-h">{_e(p["title"])}</h2>', "  </header>",
                f'  <div class="mg-body{" mg-body--wide" if any(b["kind"] == "cards" or b.get("rows") and len(b["head"]) > 3 for b in p["blocks"]) else ""}">']
        for b in p["blocks"]:
            out += ["    " + line for line in _block(b)]
        out += ["  </div>", f'  <footer class="mg-foot"><b class="mg-foot__title" translate="no">{_e(s["title"])}</b> <span class="mg-foot__issue">{issue}</span> <b class="mg-foot__page" translate="no">{i + 2}</b></footer>', "</section>"]
    links = credits["links"]
    out += ['<section class="mg-page mg-back" id="back">', '  <img src="img/hero/title.png" width="480" height="196" alt="Sinoi the Fisherman" data-no-zoom loading="lazy">',
            *[f'  <p class="mg-back__last">{_e(t)}</p>' for t in s["back"]],
            f'  <p>{html.escape(credits["support_text"], quote=False)}</p>',
            f'  <p><a href="{links["amazon"]}" translate="no">{links["amazon"].removeprefix("https://www.")}</a></p>',
            f'  <p><a href="{links["series"]}" translate="no">{links["series"].removeprefix("https://").rstrip("/")}</a></p>',
            f'  <p><a href="{links["website"]}" translate="no">{links["website"].removeprefix("https://").rstrip("/")}</a></p>',
            f'  <p>{_e(WORDS["free"])}</p>',
            *[f'  <p class="mg-back__small">{html.escape(t, quote=False)}</p>' for t in credits["attribution"][:2]],
            "</section>", "</div>"]
    return "\n".join(out)
