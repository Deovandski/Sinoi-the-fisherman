#!/usr/bin/env python3
"""How long Winga mail takes between embassies, and where every other place gets its mail, from the World Lore's rule (issue #1148).

    python3 tools/winga_days.py                          # fetches from GitHub, writes game/data/winga_days.json
    python3 tools/winga_days.py --lore ../HusbandOutWorld
    python3 tools/winga_days.py --ref some-branch        # a HusbandOutWorld branch (an open PR) or commit
    python3 tools/winga_days.py --check                  # CI: no network, the file covers every place and fits the rule

One rule for every game (HusbandOutWorld PRs #591, #594, #598, #600 and #601, World Lore Q&A › Travel › T13, T15, T16,
T18, T19, Q19 and Q20): two road circles a day, changing roads where two of them share a circle, rounded up, at least a
day; and only between towns with an embassy, so a letter for any other place waits at its nearest one. Wingas follow the
roads and the coast, never the open ocean or the open desert, but for a few straight flights of their own, and leave once
a day, at 'leaves'. The lore's storm days are left out: a draft. Hifuna has no embassy, but letters fly to One Way Camp
there, an outpost of Forway. The lore's "own_lines" (the castle's mood, from Bahyum's village to Tolerideme) carry no
letter of the game's, so they're left out too. The rule is "winga_mail" in the lore's content/travel.json and its own
tools/winga_mail.py works it out, so this runs that script (never a second copy of the rule), as tools/lore_zones.py does
with the zones, and only when someone regenerates the file: never in CI.

The game can't ask the lore when it runs, so the days ship with it. Rerun this when the lore's roads, places, embassies
or mail rule change, with tools/world_map.py and tools/travel_rules.py.
"""
import argparse
import json
import os
import re
import sys
import types

from lore_zones import read_lore

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "game", "data")
OUT = os.path.join(DATA, "winga_days.json")
RULE = ("circles_per_day", "min_days", "same_town_days", "same_town_answer_days", "leaves", "price", "storm_days", "held_by")   # the rest is in travel_rules.json


def key(name):
    """A place's id without its dashes: "Old Fuhrair" and "old-fuhrair" -> "oldfuhrair"."""
    return re.sub(r"[^a-z0-9]", "", str(name).lower())


def game_places():
    with open(os.path.join(DATA, "places.json"), encoding="utf-8") as f:
        return [str(p["id"]) for p in json.load(f)["places"]]


def flown(post, tool, towns, local, ref):
    """(ways, spots): the circles over which each letter flies, and where each of them is, for its weather."""
    zones = types.ModuleType("zones")   # the lore's script imports it by this name
    zones.__file__ = "tools/zones.py"
    exec(compile(read_lore("tools/zones.py", local, ref), "zones.py", "exec"), zones.__dict__)
    sys.modules["zones"] = zones
    zone = tool.way_zones(post, json.loads(read_lore("content/zones.json", local, ref))["zones"])
    del sys.modules["zones"]
    name = {}   # a circle, or a spot of a straight flight -> its number in 'spots'
    ways = []
    for i, a in enumerate(towns):
        row = []
        for b in towns[i + 1:]:
            way = post.way(a, b) if a < b else post.way(b, a)[::-1]   # the lore's own order, so the same way
            row.append([name.setdefault(at, len(name)) for at in way])
        ways.append(row)
    spots = []
    for at in name:
        x, y = at if isinstance(at, tuple) else post.at[at]
        spots.append([x, y, zone["%s,%s" % at if isinstance(at, tuple) else str(at)] or ""])
    return ways, spots


def build(local=None, ref="main"):
    rules, world, paths = (json.loads(read_lore("content/" + f, local, ref)) for f in ("travel.json", "world-map.json", "paths.json"))
    tool = types.ModuleType("lore_winga_mail")
    tool.__file__ = "tools/winga_mail.py"
    exec(compile(read_lore("tools/winga_mail.py", local, ref), "winga_mail.py", "exec"), tool.__dict__)
    post = tool.Post(rules["winga_mail"], world, paths["paths"])
    tool.check(post)
    ids = {key(p["id"]): p["id"] for p in world["places"] if not p.get("in")}
    places = game_places()
    missing = [p for p in places if key(p) not in ids]
    if missing:
        sys.exit("winga_days: the lore's map has no %s" % ", ".join(missing))
    name = {ids[key(p)]: p for p in places}   # the lore's id -> the game's
    lost = [e for e in post.posts if e not in name]
    if lost:
        sys.exit("winga_days: the game's map has no %s, an embassy town" % ", ".join(lost))
    towns = [p for p in places if ids[key(p)] in post.embassies]
    outposts = [p for p in places if ids[key(p)] in post.outposts]
    ways, spots = flown(post, tool, [ids[key(p)] for p in towns + outposts], local, ref)
    office = {p: post.nearest(ids[key(p)]) for p in places if p not in towns + outposts}
    return {
        "_about": [
            "Winga mail between embassies (issue #1148): the World Lore's rule for every game (HusbandOutWorld content/travel.json 'winga_mail', World Lore Q&A › Travel › T13 and Q20).",
            "Generated by tools/winga_days.py with the lore's own tools/winga_mail.py: never edit it by hand; rerun the script when the lore's roads, embassies or mail rule change.",
            "'embassies': the towns Winga mail flies between, and the places with a Forway embassy (Loans.has_embassy). 'days': days[a][b] is one way, from the a-th to the b-th of the embassies followed by the outposts.",
            "'outposts': places with no embassy that letters fly to all the same (Hifuna, to One Way Camp; HusbandOutWorld #600). Sinoi finds no desk there, and no other place's mail waits there.",
            "'nearest': the embassy that keeps the letters of every other place; somebody has to pick them up there (Deovandski, 2026-12-26). null is past the map's edge.",
            "'rule' is the part of the lore's rule the game reads; an answer flies back, so it takes twice as long, and 'same_town_answer_days' in the same town. 'leaves' is the half timehunk the day's Wingas leave in: a letter handed in later leaves the next day (Deovandski, 2026-12-26), and 'price' the pearls a letter costs its sender (T13; charged here since issue #1173).",
            "'days' are without storms. Each one of 'held_by' on the way costs a letter 'storm_days' (Q21 and Q22; Winga.held(), issue #1173). 'ways': ways[a][b - a - 1] is what a letter from the a-th to the b-th flies over, by its numbers in 'spots' (the other way round, backwards); 'spots': [x, y] on the lore's map and the zone, whose climate is in vraki_weather.json.",
        ],
        "rule": {k: post.rule[k] for k in RULE},
        "embassies": towns,
        "outposts": outposts,
        "nearest": {p: name.get(e) for p, e in office.items()},
        "days": [[post.days(ids[key(a)], ids[key(b)]) for b in towns + outposts] for a in towns + outposts],
        "ways": ways,
        "spots": spots,
    }


def dump(data):
    """One row a line, so a changed road shows as the rows it changes."""
    lists = ("days", "ways", "spots")
    head = json.dumps({k: v for k, v in data.items() if k not in lists}, ensure_ascii=False, indent="\t")
    return head[:-2] + "".join(',\n\t"%s": [\n%s\n\t]' % (k, ",\n".join("\t\t" + json.dumps(row) for row in data[k])) for k in lists) + "\n}\n"


def problems(data):
    """What's wrong with the file, without the network."""
    out = []
    towns, days, rule, nearest = data["embassies"], data["days"], data["rule"], data["nearest"]
    places = towns + data["outposts"]   # the rows and columns of the days
    if sorted(places + list(nearest)) != sorted(game_places()):
        out.append("its embassies, outposts and 'nearest' together aren't the places of places.json")
    for p, e in nearest.items():
        if e is not None and e not in towns:
            out.append("%s has its mail at %s, which has no embassy" % (p, e))
    if len(days) != len(places) or any(len(row) != len(places) for row in days):
        return out + ["a row or a column is missing"]
    for i, a in enumerate(places):
        for j, b in enumerate(places):
            n = days[i][j]
            if not isinstance(n, int):
                out.append("%s to %s has no days" % (a, b))
            elif n != days[j][i]:
                out.append("%s to %s isn't the same both ways" % (a, b))
            elif (n != rule["same_town_days"]) if i == j else (n < rule["min_days"]):
                out.append("%s to %s is %d days" % (a, b, n))
    pace, ways, spots = rule["circles_per_day"], data["ways"], data["spots"]
    if [len(row) for row in ways] != list(range(len(places) - 1, -1, -1)):
        return out + ["a way is missing"]
    for i, row in enumerate(ways):
        for j, way in enumerate(row, i + 1):
            if max(rule["min_days"], -(-len(way) // pace)) != days[i][j]:
                out.append("the way from %s to %s is %d circles, and its days are %d" % (places[i], places[j], len(way), days[i][j]))
            if any(not 0 <= at < len(spots) for at in way):
                out.append("the way from %s to %s has a spot that isn't in 'spots'" % (places[i], places[j]))
    with open(os.path.join(DATA, "vraki_weather.json"), encoding="utf-8") as f:
        climates = {z for ids in json.load(f)["zones"].values() for z in ids}
    for x, y, zone in spots:
        if zone not in climates:
            print("winga_days: (said) the spot %s, %s is in no zone with a climate, so it has the coast's weather" % (x, y))
    with open(os.path.join(DATA, "travel_rules.json"), encoding="utf-8") as f:
        lore = json.load(f).get("winga_mail", {})
    at = {key(p): i for i, p in enumerate(places)}
    for k in RULE:
        if lore.get(k) != rule[k]:
            out.append("rule.%s is %s, travel_rules.json has %s" % (k, rule[k], lore.get(k)))
    for a, b, _circles, n in lore.get("examples", []) + lore.get("way_examples", []):
        if key(a) in at and key(b) in at and days[at[key(a)]][at[key(b)]] != n:
            out.append("%s to %s is %s days, the lore's example says %d" % (a, b, days[at[key(a)]][at[key(b)]], n))
    for place, e in lore.get("nearest_examples", []):
        here = next((p for p in nearest if key(p) == key(place)), None)
        if here and key(nearest[here] or "") != key(e):
            out.append("%s has its mail at %s, the lore's example says %s" % (here, nearest[here], e))
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--lore", help="a local clone of Deovandski/HusbandOutWorld")
    ap.add_argument("--ref", default="main", help="a HusbandOutWorld branch or commit (default main)")
    ap.add_argument("--check", action="store_true", help="check the file without the network; with --lore, also that it's up to date")
    a = ap.parse_args()
    if not a.check:
        text = dump(build(a.lore, a.ref))   # first, so a failure leaves the file as it was
        with open(OUT, "w", encoding="utf-8") as f:
            f.write(text)
        print("winga_days: wrote %s" % os.path.relpath(OUT, ROOT))
    with open(OUT, encoding="utf-8") as f:
        text = f.read()
    bad = problems(json.loads(text))
    if a.check and a.lore and text != dump(build(a.lore)):
        bad.append("out of date with the lore; rerun the script")
    for line in bad:
        print("winga_days: " + line)
    if bad:
        sys.exit(1)
    print("winga_days: OK (%d embassies)" % len(json.loads(text)["embassies"]))


if __name__ == "__main__":
    main()
