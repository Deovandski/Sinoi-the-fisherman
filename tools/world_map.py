#!/usr/bin/env python3
"""The game's world map and travel routes, from the Vraki West March travel map (issue #47) and the lore site's map data (issue #456).

    python3 tools/world_map.py                       # fetches from GitHub
    python3 tools/world_map.py --vraki ../Vraki-West-March-Campaign-D-D --lore ../HusbandOutWorld

The Vraki West March campaign (Deovandski/Vraki-West-March-Campaign-D-D) counts
the circles along the roads and sea lanes of the #HusbandOutWorld world map in
its "Route lengths" table (Maps/README.md); its website reads that table and
finds the fewest circles between places. This game travels the same way, so
the table stays the one source for how far a trip is. This script writes

- game/data/routes.json: every road and sea lane with its circle count (and
  the lanes that run off the map), and each one's "path": its towns and its
  circles, as fractions of the map; and the lands past the map's edge
  ("edge_lands", the lore's places with 'off_map', #1002) with which way each
  lies and its nature level;
- game/assets/placeholder/map/world_map.webp: the map at 2400 x 1200 (#574), a
  placeholder until the illustrator's pixel map.

Where the circles are comes from the lore site's map data (issue #456),
Deovandski/HusbandOutWorld content/world-map.json: every road circle by number
and position, and every route as the circles it passes ("ids"), which the lore
site, the Vraki campaign and this game all read. A path is the route's first
town, then exactly as many circles as the table counts, then its other town
(a lane off the map ends at its last circle), so the journey can stop Sinoi
on each circle. Where the lore file counts a road differently from the table,
the script spaces the table's count evenly along the lore circles and says so.
Each circle keeps its colour name ("looks", with the colours themselves in
the top-level "looks").

Each circle also gets the World Lore's land areas it touches ("lands", issue
#999), from Deovandski/HusbandOutWorld content/habitats.json (HusbandOutWorld
#445): the areas whose shape holds it, or whose edge is within LANDS_TOUCH of
the lore map's pixels (a circle is a day's walk, and a road on a river or a
lake shore still passes its banks). Road events and roadside finds that name
their lore entry happen only there (scripts/map/road_events.gd), with each
entry's 'main' and 'also' from game/data/habitats.json (tools/habitats.py).

Every border of the lore map is a zone's since 2026-12-24 (content/zones.json):
tools/lore_zones.py fills the lore's files in with the lore's own script.

The map picture is the lore repo's World Map (No Names), which has the roads
but no circles (Deovandski, 2026-12-09, issue #456: the game draws the circles
itself, only while Sinoi travels). --map picks another picture.

The game can't read another repository when it runs, so these are generated
copies: rerun this script when the Vraki table, the lore map data or the map
picture changes. Where places sit on the map is in game/data/places.json.
"""
import argparse
import io
import json
import math
import os
import re
import sys
import urllib.request

from lore_zones import lore_files

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = "https://raw.githubusercontent.com/Deovandski/Vraki-West-March-Campaign-D-D/main/"
README = "Maps/README.md"
MAP = "Maps/web/west-march-map-2400.jpg"
# The lore site's map data and its picture without circles or names (issue #456).
LORE_RAW = "https://raw.githubusercontent.com/Deovandski/HusbandOutWorld/main/"
LORE_PLAIN = "Legacy/Behind The Scenes/Illustrations/World Map/World Map (No Names).png"
## How near a circle may be to a land area's edge, in the lore map's pixels, to
## count as touching it (circles sit about 50 to 100 pixels apart; issue #999).
LANDS_TOUCH = 25
PLACES = os.path.join(ROOT, "game", "data", "places.json")
TRAVEL_RULES = os.path.join(ROOT, "game", "data", "travel_rules.json")   # the lore's own (tools/travel_rules.py)
OUT_ROUTES = os.path.join(ROOT, "game", "data", "routes.json")
OUT_MAP = os.path.join(ROOT, "game", "assets", "placeholder", "map", "world_map.webp")
## The map's own layout (places and roads are worked out on it) stays 720 x
## 360; the picture is the lore's own size (2400 x 1200), drawn smoothly, so
## it's sharp on a 4K screen (issue #574).
MAP_SIZE = (2400, 1200)


def read(rel, local, raw=RAW):
    """A file from a repo: a local clone when given, otherwise GitHub."""
    if local:
        with open(os.path.join(local, rel), "rb") as f:
            return f.read()
    with urllib.request.urlopen(raw + urllib.request.quote(rel), timeout=120) as r:
        return r.read()


def table_after(text, heading):
    """Rows (lists of cells) of the first Markdown table after `heading`."""
    i = text.find(heading)
    if i < 0:
        sys.exit("world_map: no '%s' in %s" % (heading, README))
    rows = []
    for line in text[i:].splitlines()[1:]:
        line = line.strip()
        if line.startswith("|"):
            cells = [c.strip() for c in line.strip("|").split("|")]
            if not set("".join(cells)) <= set("-: "):
                rows.append(cells)
        elif rows:
            break
    return rows[1:]  # drop the header


def split_via(cell):
    """A second road between the same two places names a place it passes (issue #987):
    "Triangle (by Sandwich)" -> ("Triangle", "Sandwich"); otherwise (cell, "")."""
    m = re.match(r"^(.*?)\s*\((?:by|via)\s+([^)]+)\)\s*$", cell.strip(), re.I)
    return (m.group(1).strip(), m.group(2).strip()) if m else (cell.strip(), "")


def routes_from(readme):
    routes = []
    for cells in table_after(readme, "## Route lengths"):
        if len(cells) < 3 or not cells[2].isdigit():
            continue
        (a, via_a), (b, via_b) = split_via(cells[0]), split_via(cells[1])
        r = {"from": a, "to": b, "circles": int(cells[2]),
             "look": cells[3] if len(cells) > 3 else "", "region": cells[4] if len(cells) > 4 else ""}
        if via_a or via_b:
            r["via"] = via_a or via_b   # which of two roads joining the same places (issue #987)
        routes.append(r)
    edges = []
    for cells in table_after(readme, "### Off the edge of the map"):
        if len(cells) >= 3 and cells[2].isdigit():
            edges.append({"from": cells[0], "heading": cells[1], "circles": int(cells[2])})
    if len(routes) < 10:
        sys.exit("world_map: found only %d routes; has the table changed?" % len(routes))
    return routes, edges


# --- The circles (issues #251, #456) ----------------------------------------------------

def key(name):
    """A place's id as the lore file writes it: "Sweetlake" -> "sweetlake"."""
    return re.sub(r"[^a-z0-9]", "", name.lower())


def spread(points, n):
    """`n` points evenly along the polyline `points` (the ends excluded)."""
    import math
    lengths = [0.0]
    for p, q in zip(points, points[1:]):
        lengths.append(lengths[-1] + math.dist(p, q))
    out = []
    for k in range(1, n + 1):
        at = lengths[-1] * k / (n + 1)
        i = next(i for i in range(1, len(points)) if lengths[i] >= at)
        f = (at - lengths[i - 1]) / max(lengths[i] - lengths[i - 1], 1e-9)
        p, q = points[i - 1], points[i]
        out.append((p[0] + (q[0] - p[0]) * f, p[1] + (q[1] - p[1]) * f))
    return out


# --- Danger and factions along the roads (Sinoi #983, HusbandOutWorld #426) --------------

def in_shapes(x, y, shapes):
    """Whether the point is inside an area's shapes. A shape inside another, running the other way, is a
    hole in it (a lake in a forest): the lore's zones leave them out."""
    return sum((1 if winds(p) else -1) for p in shapes if inside(x, y, p)) != 0


def winds(poly):
    """Which way round a polygon runs: True for an outline, False for a hole."""
    return sum(poly[i - 1][0] * poly[i][1] - poly[i][0] * poly[i - 1][1] for i in range(len(poly))) > 0


def inside(x, y, poly):
    """Whether the point is inside the polygon (a ray cast)."""
    hit = False
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            hit = not hit
        j = i
    return hit


def factions_at(lore, x, y):
    """(the factions whose ground the point is on, those of them that only reach into it), each A to Z
    (the lore map's Factions layer: a faction holds some zones and only reaches into others), leaving
    out a faction that's gone (Broken Tip, history)."""
    here, reaches = [], []
    for f in lore.get("factions", []):
        if f.get("gone"):
            continue
        on = [bool(a.get("reaches")) for a in f.get("areas", []) if in_shapes(x, y, a.get("shapes", []))]
        if on:
            here.append(f["id"])
            if all(on):
                reaches.append(f["id"])
    return here, reaches


def circle_levels(v):
    """A circle's [bandits, nature], 1 to 3. Before HusbandOutWorld #435 the lore map kept
    [bandits, beasts, nature]; beasts went when Hash replaced them."""
    v = list(v or [1, 1])
    return [v[0], v[2]] if len(v) == 3 else v


def hash_bands(lore):
    """Every road circle's and city's Hash band, 1 Most to 5 Rarest (Danger types › Hash,
    HusbandOutWorld #435): {"circles": {id: band}, "places": {id: band}}. They're the lore's zones'
    (tools/lore_zones.py fills them in)."""
    bands = lore["danger"]["hash"]["bands"]
    return {"circles": {str(k): int(v) for k, v in bands["circles"].items()},
            "places": {str(k): int(v) for k, v in bands["places"].items()}}


def edge_distance(x, y, poly):
    """How far the point is from the polygon's edge."""
    best = math.inf
    for i in range(len(poly)):
        (x1, y1), (x2, y2) = poly[i], poly[(i + 1) % len(poly)]
        dx, dy = x2 - x1, y2 - y1
        t = 0.0 if dx == dy == 0 else max(0.0, min(1.0, ((x - x1) * dx + (y - y1) * dy) / (dx * dx + dy * dy)))
        best = min(best, math.hypot(x - x1 - t * dx, y - y1 - t * dy))
    return best


def lands_at(areas, x, y):
    """The lore's land areas (habitats.json "areas") a circle at x, y touches: inside a shape, or
    within LANDS_TOUCH of its edge, A to Z by id (issue #999)."""
    return sorted(a["id"] for a in areas
                  if in_shapes(x, y, a["shapes"]) or any(edge_distance(x, y, s) <= LANDS_TOUCH for s in a["shapes"]))


def add_lands(r, areas, size):
    """Puts a route's "lands" in: for each of its circles (its path without its towns), the lore's
    land areas it touches."""
    W, H = size
    path = r.get("path", [])
    r["lands"] = [lands_at(areas, path[k + 1][0] * W, path[k + 1][1] * H) if k + 1 < len(path) else []
                  for k in range(int(r["circles"]))]


def add_paths(routes, edges, lore):
    """Puts each route's "path" (its towns and circles, as fractions of the map) and its circles'
    "looks" in, from the lore map's data."""
    W, H = lore["size"]
    circles = {c["id"]: c for c in lore["circles"]}
    with open(PLACES) as f:
        places = {key(p["id"]): (p["x"], p["y"]) for p in json.load(f)["places"]}
    # A road is its two ends and, where two roads join the same places, the place it passes (issue #987).
    by_ends = {}
    for r in lore["routes"]:
        v = key(r.get("via", ""))
        by_ends[(key(r["from"]), key(r["to"]), v)] = r["ids"]
        by_ends[(key(r["to"]), key(r["from"]), v)] = list(reversed(r["ids"]))

    def fill(r, ids, a, b):
        pts = [(circles[i]["x"] / W, circles[i]["y"] / H) for i in ids]
        looks = [circles[i]["look"] for i in ids]
        # Each circle's danger, [bandits, nature], 1 to 3, and its Hash band, 1 to 5 (the lore map's
        # Danger types layer: HusbandOutWorld #426 and #435), and the factions whose ground it's on
        # (its Factions layer).
        levels = (lore.get("danger", {}) or {}).get("circles", {})
        danger = [circle_levels(levels.get(str(i))) for i in ids]
        bands = [int(lore["hash_bands"]["circles"].get(str(i), 5)) for i in ids]
        groups, reaches = ([g[n] for g in (factions_at(lore, circles[i]["x"], circles[i]["y"]) for i in ids)] for n in (0, 1))
        # A circle in one of the lore map's zones rolls that zone's West March table instead of the road's
        # (HusbandOutWorld World Lore Q&A › World Map, M29 and M31; Deovandski, 2026-12-22: the desert's edge, and
        # Sea & Islands on the sea, Lakes & Rivers on a lake or a river, Cruro Swamps & Sanbi Coast in the swamps).
        # Every zone names its table since 2026-12-24 (World Lore Q&A › World Zoning); one that's the road's own is left "".
        zone_of = {i: z["table"] for z in lore["zones"] for i in z["ids"]}
        zones = [zone_of[i] if zone_of[i] != r.get("region") else "" for i in ids]
        if len(pts) != r["circles"]:
            print("  %s - %s: the lore map has %d circles, the table %d; spaced evenly"
                  % (r["from"], r.get("to", r.get("heading")), len(pts), r["circles"]))
            ends = [a] + pts + ([b] if b else [])
            pts = spread(ends if b else ends + [pts[-1]], r["circles"])
            looks = [looks[min(round(k * len(looks) / r["circles"]), len(looks) - 1)] for k in range(r["circles"])]
            danger = [danger[min(round(k * len(danger) / r["circles"]), len(danger) - 1)] for k in range(r["circles"])]
            bands = [bands[min(round(k * len(bands) / r["circles"]), len(bands) - 1)] for k in range(r["circles"])]
            groups, reaches = ([g[min(round(k * len(g) / r["circles"]), len(g) - 1)] for k in range(r["circles"])] for g in (groups, reaches))
            zones = [zones[min(round(k * len(zones) / r["circles"]), len(zones) - 1)] for k in range(r["circles"])]
        r["path"] = [[round(x, 4), round(y, 4)] for x, y in [a] + pts + ([b] if b else [])]
        r["looks"] = looks
        r["danger"] = danger
        r["hash"] = bands
        r["factions"] = groups
        r["reaches"] = reaches   # those of a circle's factions that only reach into its zone, met there less often
        if any(zones):
            r["zones"] = zones   # the zone's table on each circle in one, "" on the others
        # By boat (#994; Deovandski, 2026-12-19: "standardize all waterways with a deep blue color"; since
        # 2026-12-22, HusbandOutWorld M31, the sea is deep blue, a lake or a river teal, the Cruro swamps deep green):
        # 1 for each circle on the water, 0 on land.
        r["water"] = [1 if l in ("deep blue", "teal", "deep green") else 0 for l in looks]
        add_lands(r, lore.get("land_areas", []), (W, H))

    for r in routes:
        a, b = places.get(key(r["from"])), places.get(key(r["to"]))
        ids = by_ends.get((key(r["from"]), key(r["to"]), key(r.get("via", ""))))
        if a is None or b is None or not ids:
            print("  no lore route for %s - %s%s" % (r["from"], r["to"], " by " + r["via"] if r.get("via") else ""))
            continue
        # A lane that runs off the map's edge ("to the north edge") stops at its
        # last circle, not with a line across the map to the town's marker.
        fill(r, ids, a, None if "edge" in r["look"] else b)
    # A lane off the map is the lore lane from the same town whose heading starts the same way, as
    # the Vraki campaign's tools/world-map.js matches them (laneFor): the two write a lane's heading
    # in their own words ("south, toward Whiteland" in the table, "south" in the lore file).
    lanes = [l for l in lore.get("lanes", []) if l.get("from")]
    # A lane may start at a village the game has no place for (Byblood, HusbandOutWorld #488): it
    # starts at the lore map's own point for it.
    lore_places = {key(p["id"]): (p["x"] / W, p["y"] / H) for p in lore.get("places", [])}
    for e in edges:
        ids = next((l["ids"] for l in lanes if key(l["from"]) == key(e["from"])
                    and key(l["heading"]).startswith(key(e["heading"])[:4])), None)
        a = places.get(key(e["from"]), lore_places.get(key(e["from"])))
        if ids and a is not None:
            fill(e, ids, a, None)
        else:
            print("  no lore lane for %s, %s" % (e["from"], e["heading"]))


# --- Villages off the table's roads (issue #710) ------------------------------------------
# Deovandski (2026-12-12): "I think we can add a few more spots for Sinoi to visit: Cocona Island,
# Sandwich, Midridge (new place just pushed to the official lore)". The Vraki table has no road to
# them, so each one is reached along the lore map's own circles: it sits by one circle of a road or
# lane, and its roads run along that chain to the towns at its ends. Road counts are Deo's to rule
# (HusbandOutWorld CLAUDE.md): these chains are for him to check.
#   (village, the circle it sits by, [(the town, how the chain is built)])
# A chain is a list of pieces: ("route", from, to) a lore road's circles in that direction (with
# "via" in its cut: the second road between those places, issue #987), ("lane", from) a lore lane's
# circles, ("lane_at", start circle) the unnamed lane that starts at that circle, or ("circle", n) one
# circle; each piece may be cut ("after"/"upto"/"from"/"before" a circle, "reverse").
VILLAGES = [
    ("Midridge", 155, [
        ("Freeish", [("route", "old-fuhrair", "freeish", {"after": 155})]),
        # The yellow road across from Sundeath (HusbandOutWorld #511, West March's "Village roads",
        # 8 circles, 309 to 316), taken from the lore map as it is. Open to Sinoi, unlike the desert
        # road from Flatland (Deovandski, 2026-12-22: "that horizontal path is not in the full desert
        # but rather in the transitional zone. So not terrible weather for him").
        ("Sundeath", []),
    ]),
    ("Cocona Island", 257, [
        ("Freeish", [("lane", "freeish", {"before": 257, "reverse": True})]),
    ]),
    ("Sandwich", 221, [
        # The unnamed lane from 172 into open sea is gone (HusbandOutWorld M31): its circles are the Triangle to
        # Endlessfog road by Sandwich's, so the chain takes them from there.
        ("Endlessfog", [("route", "triangle", "endlessfog", {"via": "sandwich", "after": 221, "upto": 172}), ("route", "sanbi", "endlessfog", {"from": 166})]),
        ("Sanbi", [("route", "triangle", "endlessfog", {"via": "sandwich", "after": 221, "upto": 172}), ("route", "endlessfog", "sanbi", {"from": 166})]),
        # Deovandski, 2026-12-19 (#987, HusbandOutWorld#429): "Sandwich is a village so players don't pick the
        # road, but the destination"; Triangle to Sandwich is "269, 248, 244, 241, 238, 229, 221, 268".
        ("Triangle", [("circle", 268), ("route", "triangle", "endlessfog", {"via": "sandwich", "after": 258, "upto": 221, "reverse": True})]),
    ]),
    # Deovandski, 2026-12-19 (#994, HusbandOutWorld#447): boat lanes up the rivers from Deltacross to
    # Minala to Fork Point (270 to 275), and Fork Point's road to Forway (111). The lore map has them.
    ("Minala", 272, [
        ("Deltacross", [("region", "Lakes & Rivers")]),
        ("Fork Point", [("region", "Lakes & Rivers")]),
    ]),
    ("Fork Point", 275, [
        ("Forway", [("region", "The Plains")]),
    ]),
]


def village_tables(readme):
    """The encounter table of each village road in the Vraki table's "Village roads" (Maps/README.md):
    {(village key, town key): table}, both ways round, so the game rolls the same table as the
    campaign (West March #103 renamed them after the lore's regions)."""
    out = {}
    for cells in table_after(readme, "### Village roads"):
        if len(cells) >= 5 and cells[2].isdigit():
            out[(key(cells[0]), key(cells[1]))] = out[(key(cells[1]), key(cells[0]))] = cells[4]
    return out


def village_routes(lore, tables=None):
    """The villages' roads (VILLAGES), each with the lore circles it runs along ("ids"), the look and
    region of the road or lane it follows. A road the lore map has itself (HusbandOutWorld#246,
    Deovandski's ruling of 2026-12-13: circles 266, 267 and 268 fill the gaps to the villages) is
    taken from there as it is; the chains below are only for one it doesn't have yet."""
    routes = {(key(r["from"]), key(r["to"]), key(r.get("via", ""))): r for r in lore["routes"]}
    out = []
    for village, _at, roads in VILLAGES:
        for town, pieces in roads:
            own = routes.get((key(village), key(town), ""))
            back = routes.get((key(town), key(village), "")) if not own else None
            if back:   # the lore map lists it the other way (Deltacross to Minala)
                own = dict(back, ids=list(reversed(back["ids"])))
            ids, look, region = [], "", ""
            for piece in pieces:
                cut = piece[-1] if isinstance(piece[-1], dict) else {}
                if piece[0] == "region":   # the road's region, where no road of the table runs alongside
                    region = piece[1]
                    continue
                if piece[0] == "circle":
                    ids.append(piece[1])
                    continue
                if piece[0] == "route":
                    v = key(cut.get("via", ""))
                    r = routes.get((key(piece[1]), key(piece[2]), v))
                    chain = list(r["ids"]) if r else list(reversed(routes[(key(piece[2]), key(piece[1]), v)]["ids"]))
                    parent = r or routes[(key(piece[2]), key(piece[1]), v)]
                    look = look or parent.get("look", "")
                    region = region or parent.get("table", "")
                elif piece[0] == "lane":
                    chain = next(l["ids"] for l in lore["lanes"] if l.get("from") and key(l["from"]) == key(piece[1]))
                    look, region = look or "grey", region or "Sea & Islands"
                else:
                    chain = next(l["ids"] for l in lore["lanes"] if l["ids"][0] == piece[1])
                    look, region = look or "grey", region or "Sea & Islands"
                chain = list(chain)
                if "after" in cut:
                    chain = chain[chain.index(cut["after"]) + 1:]
                if "upto" in cut:
                    chain = chain[:chain.index(cut["upto"]) + 1]
                if "from" in cut:
                    chain = chain[chain.index(cut["from"]):]
                if "before" in cut:
                    chain = chain[:chain.index(cut["before"])]
                if cut.get("reverse"):
                    chain.reverse()
                ids += chain
            if own:   # the lore map's own road wins; the region stays the one its chain runs through
                ids, look = list(own["ids"]), own.get("look", look)
            # The Vraki table's own encounter table for the road wins over the one worked out above.
            region = (tables or {}).get((key(village), key(town)), region)
            out.append({"from": village, "to": town, "circles": len(ids), "look": look,
                        "region": region, "village": True, "ids": ids})
    return out


# --- Places with no road (Deovandski, 2026-12-25: "Aldemeri should now be selectable by the user") ---------
# Aldemeri is ruins with no road on the lore map, so it's reached as the lore reaches a place with none
# (Economy.md › Travel › Off the Roads; World Lore Q&A › Travel, T7): along a road to its circle nearest
# the place, then off the road, a day at a time, for free and sleeping outside.
OFF_ROAD = ["Aldemeri"]


def off_road_routes(lore, zones, routes):
    """The ways to the places of OFF_ROAD, one from each town the road by its nearest circle leads to (the
    shortest where two do). Each day off the road is a circle of its own, put into `lore` with what the
    lore's zones and the place's round area say of the ground there, so add_paths() fills it in like any."""
    with open(TRAVEL_RULES) as f:
        km_per_day = json.load(f)["off_road"]["km_per_day"]
    km_per_px = (lore.get("scale") or {}).get("km_per_px", 1.5)
    tables = {(r["from"], r["to"]): r for r in routes}
    out = []
    for name in OFF_ROAD:
        p = next(p for p in lore["places"] if p["id"] == key(name))
        on_roads = {i for r in lore["routes"] for i in r["ids"]}
        near = min((c for c in lore["circles"] if c["id"] in on_roads), key=lambda c: math.dist((c["x"], c["y"]), (p["x"], p["y"])))
        far = math.dist((near["x"], near["y"]), (p["x"], p["y"]))
        days = math.ceil(far * km_per_px / km_per_day)
        area = lore["danger"]["places"].get(p["id"], {})
        walk = []
        for k, (x, y) in enumerate(spread([(near["x"], near["y"]), (p["x"], p["y"])], days), 1):
            i = "%s-%d" % (p["id"], k)
            zone = next(z for z in zones["zones"] if in_shapes(x, y, z["shapes"]))
            here = area if math.dist((x, y), (p["x"], p["y"])) <= area.get("r", 0) else zone
            lore["circles"].append({"id": i, "x": x, "y": y, "look": "grey"})
            lore["danger"]["circles"][i] = [here["bandits"], here["nature"]]
            lore["hash_bands"]["circles"][i] = here["hash"]
            next(z for z in lore["zones"] if z["id"] == zone["table"])["ids"].append(i)
            walk.append(i)
        ways = {}
        for r in lore["routes"]:
            if near["id"] not in r["ids"]:
                continue
            at = r["ids"].index(near["id"])
            for town, ids in ((r["from"], r["ids"][:at + 1]), (r["to"], r["ids"][:at - 1 if at else None:-1])):
                if town not in ways or len(ids) < len(ways[town][0]):
                    ways[town] = (ids, r)
        for town, (ids, r) in ways.items():
            row = next(t for (a, b), t in tables.items() if {key(a), key(b)} == {key(r["from"]), key(r["to"])})
            start = row["from"] if key(row["from"]) == key(town) else row["to"]
            out.append({"from": start, "to": name, "circles": len(ids) + days, "look": row["look"] + ", then off the road",
                        "region": row["region"], "ids": ids + walk, "off_road": [0] * len(ids) + [1] * days})
    return out


def edge_lands(lore):
    """The lands past the map's edge (Sinoi #1002): the lore's places with 'off_map', A to Z by id."""
    w, h = lore["size"]   # the map the lore's x and y are measured on (4000 x 2000)
    nature = (lore.get("danger", {}) or {}).get("off_map", {}) or {}
    if isinstance(nature, list):   # the shape before HusbandOutWorld #439: [{"name", "nature", ...}]
        nature = {key(n.get("name", "")): n for n in nature}
    out = []
    for p in sorted((p for p in lore["places"] if p.get("off_map")), key=lambda p: p["id"]):
        out.append({"id": p["id"], "name": p["name"], "toward": p["off_map"],
                    "x": round(p["x"] / w, 4), "y": round(p["y"] / h, 4),
                    "nature": int((nature.get(p["id"]) or {}).get("nature", 0))})
    return out


def dump(data):
    """routes.json's text: a path, its looks and each circle's danger, factions and lands on one line."""
    text = json.dumps(data, indent="\t", ensure_ascii=False)
    # A path or looks list on one line: [[x, y], [x, y], ...] rather than a line a number.
    text = re.sub(r"\[\s*(-?[\d.]+),\s*(-?[\d.]+)\s*\]", r"[\1, \2]", text)
    text = re.sub(r'"path": \[\s*((?:\[[^\]]*\],?\s*)+)\]', lambda m: '"path": [' + ", ".join(re.findall(r"\[[^\]]*\]", m.group(1))) + "]", text)
    text = re.sub(r'"looks": \[\s*((?:"[^"]*",?\s*)+)\]', lambda m: '"looks": [' + ", ".join(re.findall(r'"[^"]*"', m.group(1))) + "]", text)
    text = re.sub(r'"zones": \[\s*((?:"[^"]*",?\s*)+)\]', lambda m: '"zones": [' + ", ".join(re.findall(r'"[^"]*"', m.group(1))) + "]", text)
    # Each circle's danger and factions on one line, like the path.
    text = re.sub(r'\[\s*(\d),\s*(\d)\s*\]', r"[\1, \2]", text)
    text = re.sub(r'"(water|off_road)": \[\s*((?:\d,?\s*)+)\]', lambda m: '"%s": [' % m.group(1) + ", ".join(re.findall(r"\d", m.group(2))) + "]", text)
    text = re.sub(r'"hash": \[\s*((?:\d,?\s*)+)\]', lambda m: '"hash": [' + ", ".join(re.findall(r"\d", m.group(1))) + "]", text)
    text = re.sub(r'\{\s*"bandits": (\d),\s*"nature": (\d),\s*"hash": (\d)\s*\}', r'{"bandits": \1, "nature": \2, "hash": \3}', text)
    text = re.sub(r'"danger": \[\s*((?:\[[^\]]*\],?\s*)+)\]', lambda m: '"danger": [' + ", ".join(re.findall(r"\[[^\]]*\]", m.group(1))) + "]", text)
    text = re.sub(r'"(factions|reaches|lands)": \[\s*((?:\[[^\]]*\],?\s*)+)\]', lambda m: '"%s": [' % m.group(1) + ", ".join("[" + ", ".join(re.findall(r'"[^"]*"', g)) + "]" for g in re.findall(r"\[[^\]]*\]", m.group(2))) + "]", text)
    return text + "\n"


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--vraki", help="a local clone of Deovandski/Vraki-West-March-Campaign-D-D (default: fetch from GitHub)")
    ap.add_argument("--lore", help="a local clone of Deovandski/HusbandOutWorld (default: fetch from GitHub)")
    ap.add_argument("--ref", default="main", help="the HusbandOutWorld branch or commit to fetch from GitHub (default: main)")
    ap.add_argument("--no-map", action="store_true", help="only the routes")
    ap.add_argument("--map", default="lore", help="the picture to draw the map from: 'lore' (the lore repo's World Map (No Names), the default), 'vraki' (the Vraki map, circles and names on it), or a file")
    args = ap.parse_args()
    readme = read(README, args.vraki).decode("utf-8")
    routes, edges = routes_from(readme)
    lore, _waters, habitats, zones = lore_files(args.lore, args.ref)
    lore["hash_bands"] = hash_bands(lore)
    lore["land_areas"] = habitats["areas"]
    villages = village_routes(lore, village_tables(readme))
    lore = dict(lore, routes=[r for r in lore["routes"] if not str(r.get("table", "")).startswith("Village roads")]
                + [{"from": v["from"], "to": v["to"], "ids": v.pop("ids")} for v in villages])
    routes += villages
    off_road = off_road_routes(lore, zones, routes)
    lore["routes"] += [{"from": r["from"], "to": r["to"], "ids": r.pop("ids")} for r in off_road]
    routes += off_road
    add_paths(routes, edges, lore)
    data = {
        "_about": "Generated by tools/world_map.py: every road and sea lane on the West March travel map, with how many circles it takes, from the 'Route lengths' table of Deovandski/Vraki-West-March-Campaign-D-D (Maps/README.md), and its 'path': its first town, then one point per circle, then its other town (a lane off the map ends at its last circle), as fractions of the map, with each circle's colour name in 'looks'. The circles come from the lore site's map data (Deovandski/HusbandOutWorld content/world-map.json, issue #456). The map draws chevrons along the path when a trip is picked, and the journey draws the circles themselves and stops Sinoi on each. Don't edit by hand; change the sources and rerun the script. Travel takes the fewest circles between places (scripts/map/travel.gd), as on the Vraki website. Each circle's 'lands' are the World Lore's land areas it touches (Deovandski/HusbandOutWorld content/habitats.json, issue #999), for road events and roadside finds. A route's 'zones', where it has any, give each circle the West March table it rolls instead of the road's ('' for the road's own): the desert's edge (HusbandOutWorld World Lore Q&A › World Map, M29). A route's 'off_road', where it has one, is 1 on each circle past the end of the roads: the way to Aldemeri, which has none (the World Lore's Economy.md › Travel › Off the Roads).",
        "source": "https://github.com/Deovandski/Vraki-West-March-Campaign-D-D/blob/main/Maps/README.md#route-lengths",
        "circles_from": "https://github.com/Deovandski/HusbandOutWorld/blob/main/content/world-map.json",
        "looks": lore["looks"],
        "routes": routes,
        "off_the_map": edges,
        # The lands past the map's edge (Sinoi #1002, HusbandOutWorld #439): each one's point on the
        # lore map (where its name sits on the art, as fractions of the map), which way it lies and
        # its nature level (the lore's danger › off_map, 1 to 3, 0 when the lore gives none).
        # Deovandski, 2026-12-22: "we can still port it over, and let the user pick it, but show the
        # \"Too dangerous for Sinoi\" warning."
        "edge_lands": edge_lands(lore),
        # The lore map's Factions and Danger types layers (HusbandOutWorld #426, #435): every faction
        # (its name, colour and where it works, in the lore's words) and each town's danger: bandits
        # and nature, 1 to 3, and its Hash band, 1 to 5. Each route has the same for its circles
        # ("danger" [bandits, nature], "hash", "factions").
        "factions": [{"id": f["id"], "name": f["name"], "color": f["color"], "where": f.get("where", ""),
                      **({"gone": True} if f.get("gone") else {})} for f in lore.get("factions", [])],
        "town_danger": {k: {"bandits": v.get("bandits", 1), "nature": v.get("nature", 1),
                            "hash": int(lore["hash_bands"]["places"].get(k, 5))}
                        for k, v in (lore.get("danger", {}) or {}).get("places", {}).items()},
    }
    os.makedirs(os.path.dirname(OUT_ROUTES), exist_ok=True)
    text = dump(data)
    with open(OUT_ROUTES, "w") as f:
        f.write(text)
    print("wrote %s: %d routes, %d off the map" % (os.path.relpath(OUT_ROUTES, ROOT), len(routes), len(edges)))
    if not args.no_map:
        from PIL import Image
        Image.MAX_IMAGE_PIXELS = None
        if args.map == "vraki":
            source = read(MAP, args.vraki)
        elif args.map == "lore":
            source = read(LORE_PLAIN, args.lore, LORE_RAW)
        else:
            source = open(args.map, "rb").read()
        img = Image.open(io.BytesIO(source)).convert("RGB")
        if img.size != MAP_SIZE:
            img = img.resize(MAP_SIZE, Image.LANCZOS)
        # A painting, not pixel art: lossy WebP keeps it small for the web
        # build. The same picture gives the same file (no date in it).
        os.makedirs(os.path.dirname(OUT_MAP), exist_ok=True)
        img.save(OUT_MAP, "WEBP", quality=82, method=6)
        print("wrote %s (%d x %d)" % (os.path.relpath(OUT_MAP, ROOT), *MAP_SIZE))


if __name__ == "__main__":
    main()
