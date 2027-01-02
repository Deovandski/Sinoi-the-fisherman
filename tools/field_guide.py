#!/usr/bin/env python3
"""The website's Field guide (site/field-guide.html, issue #431), built from the game's own data.

Every fish, place and mini-game comes from game/data/*.json, the files the game itself reads, so the page always
says what the game does. tools/sync_site.py writes it into the page (the `field-guide` piece) and copies each fish's
picture into site/img/fish/ (the illustrator's version first, like Art.find() in the game).

    import field_guide
    field_guide.piece()          # the page's HTML
    field_guide.pictures()       # [(site copy, bytes)] for every fish picture

Words: the page's own labels live in tools/site_parts/field_guide.json. Everything shown from the game's data
(fish names, lore, places, water kinds, mini-game names and hints) is a segment of its own, with exactly the
game's English, so `python3 tools/i18n.py from-game` can take its translation from the game's .po files
("One wording, game and website", CLAUDE.md).
"""
import html
import json
import pathlib

import habitats  # tools/habitats.py: where each fish lives, from the World Lore (issue #998)

ROOT = pathlib.Path(__file__).resolve().parent.parent
GAME = ROOT / "game"
DATA = GAME / "data"
PARTS = ROOT / "tools/site_parts"
PICTURES = "img/fish"   # under site/
KINDS = {"shore": "Shore", "lake": "Lake", "river": "River", "ocean": "Ocean"}
TIMES = {"day": "Day", "dusk": "Dusk", "night": "Night"}
SEASONS = ["spring", "summer", "fall", "winter"]


def _data(name: str) -> dict:
    return json.loads((DATA / name).read_text(encoding="utf-8"))


def _e(text: str) -> str:
    return html.escape(str(text), quote=False)


def _a(text: str) -> str:
    return html.escape(str(text), quote=True)


def words() -> dict:
    return json.loads((PARTS / "field_guide.json").read_text(encoding="utf-8"))


def fish() -> list:
    """Every fish, with its 'habitat' from the World Lore (game/data/habitats.json), as FishCatalog gives it."""
    data = _data("fish.json")
    return hash_pearls(habitats.apply(data.get("fish", []), _data("habitats.json")), data.get("rules", {}))


def hash_pearls(entries: list, rules: dict) -> list:
    """A Hash fish is worth its plain fish's range times rules.hash_price.times, and never less than its own
    'pearls', its bounty. The game's FishCatalog._apply_hash_prices() does the same."""
    times = float(rules.get("hash_price", {}).get("times", 1.0))
    by_id = {f["id"]: f for f in entries}
    for f in entries:
        plain = by_id.get(f.get("hash_of", ""))
        if plain:
            f["pearls"] = [max(own, int(p * times + 0.5)) for own, p in zip(f["pearls"], plain["pearls"])]
    return entries


def season_names() -> dict:
    """'summer' -> 'Summer', from the Vraki calendar (the game shows the same words)."""
    return {str(m["season"]).lower(): str(m["season"]) for m in _data("calendar.json").get("months", [])}


def places() -> list:
    """The places Sinoi can go (off-limits ones and the ones the game leaves out, 'left_out', left out), A to Z by name."""
    p = _data("places.json")
    off = {**p.get("travel", {}).get("off_limits", {}), **p.get("travel", {}).get("left_out", {})}
    return sorted((pl for pl in p.get("places", []) if pl["id"] not in off), key=lambda pl: pl["name"].lower())


def waters() -> dict:
    w = _data("waters.json")
    return {x["id"]: x for x in w.get("waters", [])}


def hash_band(spot: dict) -> int:
    """Like Waters.band(): 0 where no Hash fish lives, -1 when the water isn't known."""
    w = waters().get(str(spot.get("water", "")), {})
    if not w:
        return -1
    if w.get("no_hash"):
        return 0
    return int(spot.get("band", w.get("band", 3)))


def lives_at(f: dict, place: str, spot: dict) -> bool:
    """Like FishCatalog.lives_at(): a 'places' list keeps a fish to those places, a 'spots' list adds those spots, a
    'habitat' list (World Lore water regions) to spots on those waters, a sea spot counting any zone it reaches
    (issues #29, #484)."""
    if f.get("places") and place not in f["places"]:
        return False
    if spot.get("spot") in f.get("spots", []):   # a spot it lives at whatever its water (End Lake; the Piratu at Deltacross, #997)
        return True
    habitat = f.get("habitat", [])
    if not habitat:
        return True
    here = [str(spot.get("water", ""))] + [str(z.get("water", "")) for z in spot.get("zones", [])]
    return any(w in habitat for w in here)


def lives_in(f: dict) -> list:
    """The places Sinoi can go where a fish with a 'places' or 'habitat' list bites, A to Z."""
    return [pl for pl in places() if any(sp["kind"] in f.get("waters", []) and lives_at(f, pl["id"], sp) for sp in pl.get("fishing", []))]


def pool(place: str, spot: dict, time: str) -> list:
    """The fish that bite at a spot by day or night, like Trip.pool() (Hash fish only where the water has them)."""
    out = []
    for f in fish():
        if spot["kind"] not in f.get("waters", []) or time not in f.get("times", []):
            continue
        if not lives_at(f, place, spot):
            continue
        if f.get("hash_of") and hash_band(spot) == 0:
            continue
        out.append(f)
    return out


def modes() -> list:
    # A land game's own engine ("land_only", Grill the Fish's spit, #602)
    # isn't a fish game: the land games list shows it.
    return [m for m in _data("fight_modes.json").get("modes", []) if not m.get("land_only") and not m.get("dev")]


def land_games() -> list:
    return _data("land_games.json").get("games", [])


def craft_games() -> list:
    return _data("crafting.json").get("games", [])   # issue #351


def recipes() -> dict:
    """craft game id -> its recipe (crafting.json)."""
    return {r["game"]: r for r in _data("crafting.json").get("recipes", [])}


def picture_source(fish_id: str) -> pathlib.Path:
    name = f"fish/fish_{fish_id}_big32.png"
    mine = GAME / "assets/illustrations" / name
    return mine if mine.exists() else GAME / "assets/placeholder" / name


# The Hash filter (issue #484), the same as FishCatalog.hash_image() in the game (change both): a Hash fish is its
# plain fish in sickly purples and greens by how light each part is, a few dark blotches, a glowing pink eye and a
# green glow around it.
HASH_RAMP = [(0.0, (0x3e, 0x27, 0x31)), (0.35, (0x68, 0x38, 0x6c)), (0.6, (0x3e, 0x89, 0x48)), (0.85, (0x63, 0xc7, 0x4d)), (1.0, (0xc0, 0xcb, 0xdc))]
HASH_MIX = 0.75


def _lum(c) -> float:
    return (0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]) / 255.0


def _ramp(lum: float) -> tuple:
    for (a, ca), (b, cb) in zip(HASH_RAMP, HASH_RAMP[1:]):
        if lum <= b:
            t = (lum - a) / max(b - a, 0.001)
            return tuple(ca[i] + (cb[i] - ca[i]) * t for i in range(3))
    return HASH_RAMP[-1][1]


def hash_png(src: pathlib.Path, seed_text: str) -> bytes:
    """The Hash filter on a fish picture, as PNG bytes (the same every time)."""
    import io
    from PIL import Image
    img = Image.open(src).convert("RGBA")
    w, h = img.size
    s = img.load()
    out = img.copy()
    o = out.load()
    dark = lambda c: _lum(c) <= 0.12
    for y in range(h):
        for x in range(w):
            c = s[x, y]
            if c[3] and not dark(c):
                r = _ramp(_lum(c))
                o[x, y] = tuple(round(c[i] + (r[i] - c[i]) * HASH_MIX) for i in range(3)) + (c[3],)
    box = img.getbbox() or (0, 0, w, h)
    for y in range(1, h - 1):
        for x in range(max(1, box[0] + (box[2] - box[0]) * 6 // 10), w - 1):
            c = s[x, y]
            if c[3] > 127 and dark(c) and all(s[x + dx, y + dy][3] > 127 and not dark(s[x + dx, y + dy]) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                o[x, y] = (0xff, 0x00, 0x44, 255)
    state = 0
    for ch in seed_text.encode():
        state = (state * 31 + ch) % 2147483647
    for _ in range(max(1, w // 6)):
        state = (state * 1103515245 + 12345) % 2147483648
        bx = state % w
        state = (state * 1103515245 + 12345) % 2147483648
        by = state % h
        if s[bx, by][3] > 127 and not dark(s[bx, by]):
            o[bx, by] = (0x3e, 0x27, 0x31, 255)
    if w >= 16:
        for y in range(h):
            for x in range(w):
                if s[x, y][3] or (x + y) % 2:
                    continue
                if any(0 <= x + dx < w and 0 <= y + dy < h and s[x + dx, y + dy][3] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    o[x, y] = (99, 199, 77, 140)
    buf = io.BytesIO()
    out.save(buf, "PNG")
    return buf.getvalue()


def same_picture(a: bytes, b: bytes) -> bool:
    """The same file, or (for a picture made here, which another machine may encode differently) the same pixels."""
    if a == b:
        return True
    import io
    from PIL import Image
    try:
        x, y = Image.open(io.BytesIO(a)).convert("RGBA"), Image.open(io.BytesIO(b)).convert("RGBA")
    except OSError:
        return False
    return x.size == y.size and x.tobytes() == y.tobytes()


def pictures() -> list:
    """Every picture the page shows, as (where its copy goes, its bytes): each fish (a Hash fish is its plain fish
    under the Hash filter, unless the illustrator drew one), and the pearl coin."""
    out = []
    for f in fish():
        dest = ROOT / "site" / PICTURES / f"{f['id']}.png"
        mine = GAME / "assets/illustrations" / f"fish/fish_{f['id']}_big32.png"
        if f.get("hash_of") and not mine.exists():
            out.append((dest, hash_png(picture_source(f["hash_of"]), f["hash_of"])))
        else:
            out.append((dest, picture_source(f["id"]).read_bytes()))
    coin = "ui/ball_pearl_16.png"
    mine = GAME / "assets/illustrations" / coin
    out.append((ROOT / "site" / PICTURES / "pearl.png", (mine if mine.exists() else GAME / "assets/placeholder" / coin).read_bytes()))
    return out


def counts() -> dict:
    return {"fish": len(fish()), "places": len(places()), "modes": len(modes()), "land": len(land_games()), "craft": len(craft_games())}


# ------------------------------------------------------------------ the page

def _chips(items: list) -> str:
    """Words from the game, each its own element (so each is a segment the game's translation fills)."""
    return " ".join(f'<span class="fg-chip">{_e(t)}</span>' for t in items)


def _fish_links(items: list) -> str:
    return " ".join(f'<a class="fg-chip" href="#fish-{f["id"]}">{_e(f["name"])}</a>' for f in items)


def _fish_card(f: dict, w: dict) -> list:
    seasons = season_names()
    more = [seasons.get(s, s.title()) for s in SEASONS if float(f.get("seasons", {}).get(s, 1.0)) > 1.0]
    fewer = [seasons.get(s, s.title()) for s in SEASONS if float(f.get("seasons", {}).get(s, 1.0)) < 1.0]
    lo, hi = f.get("size_cm", [0, 0])
    p_lo, p_hi = f.get("pearls", [0, 0])
    out = [f'<article class="fg-fish{" fg-fish--hash" if f.get("hash_of") else ""}" id="fish-{f["id"]}" aria-labelledby="fish-{f["id"]}-h">',
           f'  <img class="fg-fish__pic" src="{PICTURES}/{f["id"]}.png" width="96" height="96" alt="{_a(f["name"])}" data-no-zoom loading="lazy">',
           '  <div class="fg-fish__text">',
           f'    <h3 id="fish-{f["id"]}-h">{_e(f["name"])}</h3>']
    if f.get("aka"):
        out.append(f'    <p class="fg-aka">{_e(f["aka"])}</p>')
    out.append(f'    <p>{_e(f.get("description", ""))}</p>')
    if f.get("lore"):
        out.append(f'    <p class="fg-lore">{_e(f["lore"])}</p>')
    out.append('    <dl class="fg-facts">')
    out += [f'      <dt>{_e(w["water"])}</dt>', f'      <dd>{_chips([KINDS[k] for k in f.get("waters", [])])}</dd>',
            f'      <dt>{_e(w["when"])}</dt>', f'      <dd>{_chips([TIMES[t] for t in TIMES if t in f.get("times", [])])}</dd>',
            f'      <dt>{_e(w["where"])}</dt>']
    if f.get("places") or f.get("habitat"):
        out.append(f'      <dd>{_chips([pl["name"] for pl in lives_in(f)])}</dd>')
    else:
        out.append(f'      <dd>{_e(w["anywhere"])}</dd>')
    if f.get("habitat"):
        # Its waters as chips, salt and fresh apart (issue #923), as the game's Journal shows them.
        all_waters = waters()
        chips = []
        for wid in f["habitat"]:
            wat = all_waters.get(wid, {})
            kind = "salt" if wat.get("group") == "salt" else "fresh"
            chips.append(f'<span class="fg-chip fg-chip--{kind}">{_e(wat.get("name", wid))}</span>')
        out += [f'      <dt>{_e(w["region"])}</dt>', f'      <dd>{" ".join(chips)}</dd>']
    elif f.get("region"):
        out += [f'      <dt>{_e(w["region"])}</dt>', f'      <dd>{_chips([f["region"]])}</dd>']
    if more:
        out += [f'      <dt>{_e(w["more_in"])}</dt>', f'      <dd>{_chips(more)}</dd>']
    if fewer:
        out += [f'      <dt>{_e(w["fewer_in"])}</dt>', f'      <dd>{_chips(fewer)}</dd>']
    out += [f'      <dt>{_e(w["size"])}</dt>', f'      <dd translate="no"><bdi dir="ltr">{lo}–{hi} cm</bdi></dd>',
            f'      <dt>{_e(w["pearls"])}</dt>', f'      <dd><bdi dir="ltr" translate="no">{p_lo}–{p_hi}</bdi> <img class="fg-ball" src="{PICTURES}/pearl.png" width="16" height="16" alt="{_a(w["pearls_alt"])}" data-no-zoom></dd>']
    used = [m for m in modes() if any(s.get("mode") == m["id"] for s in f.get("sections", []))]
    if used:
        out += [f'      <dt>{_e(w["fights"])}</dt>',
                "      <dd>" + " ".join(f'<a class="fg-chip" href="#game-{m["id"]}">{_e(m["name"])}</a>' for m in used) + "</dd>"]
    out += ["    </dl>", "  </div>", "</article>"]
    return out


def piece() -> str:
    w = words()
    c = counts()
    out = ['<header class="fg-head">',
           f'  <p class="fg-kicker">{_e(w["kicker"])}</p>',
           f'  <h1>{_e(w["title"])}</h1>',
           f'  <p class="fg-lede">{_e(w["lede"])}</p>',
           '  <ul class="fg-stats">']
    for key, label in w["stats"]:
        out.append(f'    <li><b translate="no">{c[key]}</b><span>{_e(label)}</span></li>')
    out += ["  </ul>", '  <nav class="fg-toc" aria-labelledby="fg-toc-h">', f'    <h2 id="fg-toc-h">{_e(w["toc"])}</h2>', "    <ol>"]
    for sid in ("fish", "hash", "places", "games", "land", "craft"):
        out.append(f'      <li><a href="#{sid}">{_e(w["sections"][sid]["title"])}</a></li>')
    out += ["    </ol>", "  </nav>", "</header>"]

    def section(sid: str) -> list:
        s = w["sections"][sid]
        return [f'<section class="fg-section" id="{sid}" aria-labelledby="{sid}-h">', f'  <h2 id="{sid}-h">{_e(s["title"])}</h2>',
                f'  <p class="fg-intro">{s["intro"]}</p>']

    for sid, hashed in (("fish", False), ("hash", True)):
        out += section(sid)
        out.append('  <div class="fg-grid">')
        for f in fish():
            if bool(f.get("hash_of")) == hashed:
                out += ["    " + line for line in _fish_card(f, w)]
        out += ["  </div>", "</section>"]

    out += section("places")
    out.append('  <div class="fg-grid">')
    for pl in places():
        out += [f'    <article class="fg-place" id="place-{pl["id"].lower().replace(" ", "-")}" aria-labelledby="place-{pl["id"].lower().replace(" ", "-")}-h">',
                f'      <h3 id="place-{pl["id"].lower().replace(" ", "-")}-h">{_e(pl["name"])}</h3>']
        if pl.get("water"):
            out.append(f'      <p class="fg-aka">{_e(pl["water"])}</p>')
        spots = pl.get("fishing", [])
        if not spots:
            out.append(f'      <p>{_e(w["nothing"])}</p>')
        else:
            out.append('      <dl class="fg-facts">')
            for spot in spots:
                # An ocean spot names every sea zone he can sail to (issue #432).
                ids = [str(z.get("water", "")) for z in spot.get("zones", [])] or [str(spot.get("water", ""))]
                regions = [waters().get(i, {}).get("name", "") for i in ids]
                if spot.get("name"):   # a spot with its own name (End Lake, issue #349)
                    regions = [spot["name"]]
                out.append(f'        <dt>{_e(KINDS[spot["kind"]])}</dt>')
                out.append("        <dd>")
                for region in regions:
                    if region:
                        out.append(f'          <p class="fg-water">{_e(region)}</p>')
                for time in ("day", "night"):
                    caught = pool(pl["id"], spot, time)
                    if caught:
                        out.append(f'          <p class="fg-when"><span class="fg-time">{_e(TIMES[time])}</span> {_fish_links(caught)}</p>')
                out.append("        </dd>")
            out.append("      </dl>")
        out.append("    </article>")
    out += ["  </div>", "</section>"]

    out += section("games")
    out.append('  <div class="fg-grid fg-grid--games">')
    for m in modes():
        users = [f for f in fish() if any(s.get("mode") == m["id"] for s in f.get("sections", []))]
        out += [f'    <article class="fg-game" id="game-{m["id"]}" aria-labelledby="game-{m["id"]}-h">',
                f'      <h3 id="game-{m["id"]}-h">{_e(m["name"])}</h3>',
                f'      <p>{_e(m.get("hint", ""))}</p>']
        if users:
            out.append(f'      <p class="fg-when"><span class="fg-time">{_e(w["fought_by"])}</span> {_fish_links(users)}</p>')
        out.append("    </article>")
    out += ["  </div>", "</section>"]

    out += section("land")
    out.append('  <div class="fg-grid fg-grid--games">')
    for g in land_games():
        out += [f'    <article class="fg-game" id="land-{g["id"]}" aria-labelledby="land-{g["id"]}-h">',
                f'      <h3 id="land-{g["id"]}-h">{_e(g["name"])}</h3>',
                f'      <p>{_e(g.get("hint", ""))}</p>',
                "    </article>"]
    out += ["  </div>", "</section>"]

    # Crafting (issue #351): each craft game under the recipe it makes.
    out += section("craft")
    out.append('  <div class="fg-grid fg-grid--games">')
    made = recipes()
    for g in craft_games():
        r = made.get(g["id"], {})
        out += [f'    <article class="fg-game" id="craft-{g["id"]}" aria-labelledby="craft-{g["id"]}-h">',
                f'      <h3 id="craft-{g["id"]}-h">{_e(g["name"])}</h3>']
        if r:
            out.append(f'      <p class="fg-aka">{_e(r["name"])}</p>')
            out.append(f'      <p>{_e(r["what"])}</p>')
        out += [f'      <p>{_e(g.get("hint", ""))}</p>',
                "    </article>"]
    out += ["  </div>", "</section>"]
    out.append(f'<p class="fg-more">{w["more"]}</p>')
    return "\n".join(out)
