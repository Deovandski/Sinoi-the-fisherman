#!/usr/bin/env python3
"""The game's world map and travel routes, from the Vraki West March travel map (issue #47).

    python3 tools/world_map.py                       # fetches from GitHub
    python3 tools/world_map.py --vraki ../Vraki-West-March-Campaign-D-D

The Vraki West March campaign (Deovandski/Vraki-West-March-Campaign-D-D) draws
circles along the roads and sea lanes of the #HusbandOutWorld world map and
counts them in its "Route lengths" table (Maps/README.md); its website reads
that table and finds the fewest circles between places. This game travels the
same way, so the table stays the one source: this script reads it and writes

- game/data/routes.json: every road and sea lane with its circle count (and
  the lanes that run off the map), plus where they came from;
- game/assets/placeholder/map/world_map.png: the travel map (circles drawn)
  at 720 x 360, a placeholder until the illustrator's pixel map. It's drawn
  from Deovandski's version without the printed names (issue #228:
  docs/art/source/world-map-no-text.jpg, the same picture as the Vraki map
  to the pixel, minus the names), since the game writes the names on top;
  --map picks another picture.

The game can't read another repository when it runs, so these are generated
copies: rerun this script when the Vraki table or map changes. Where places
sit on the map is in game/data/places.json (hand-placed from a visual scan of
the map; the Vraki code doesn't store positions).

Each route also gets its "path" (issue #251): where its circles are, so the
map can draw chevrons over them instead of a straight line. Like the Vraki
campaign's own count (its PR #10), the script finds every circle on the
full-size map by its flat fill colour, then traces each route from town to
town through circles of the route's colours (the table's "On the map"
column), bridging a circle hidden under a tower. The path is the towns and
the circles between them, as fractions of the map; its circle count can be a
circle or two off the table's where a town's end is counted differently, so
the table stays the source for how far a trip is. Needs numpy and scipy;
--no-paths skips it.
"""
import argparse
import io
import json
import os
import re
import sys
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = "https://raw.githubusercontent.com/Deovandski/Vraki-West-March-Campaign-D-D/main/"
README = "Maps/README.md"
MAP = "Maps/web/west-march-map-2400.jpg"
MAP_BIG = "Maps/web/west-march-map-5000.jpg"   # where the circles are found
PLACES = os.path.join(ROOT, "game", "data", "places.json")
# The same map without the printed names (Deovandski, 2026-12-04, issue #228).
MAP_NO_TEXT = os.path.join(ROOT, "docs", "art", "source", "world-map-no-text.jpg")
OUT_ROUTES = os.path.join(ROOT, "game", "data", "routes.json")
OUT_MAP = os.path.join(ROOT, "game", "assets", "placeholder", "map", "world_map.png")
MAP_SIZE = (720, 360)


def read(rel, vraki):
    if vraki:
        with open(os.path.join(vraki, rel), "rb") as f:
            return f.read()
    with urllib.request.urlopen(RAW + rel.replace(" ", "%20"), timeout=60) as r:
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


def routes_from(readme):
    routes = []
    for cells in table_after(readme, "## Route lengths"):
        if len(cells) < 3 or not cells[2].isdigit():
            continue
        routes.append({"from": cells[0], "to": cells[1], "circles": int(cells[2]),
                       "look": cells[3] if len(cells) > 3 else "", "region": cells[4] if len(cells) > 4 else ""})
    edges = []
    for cells in table_after(readme, "### Off the edge of the map"):
        if len(cells) >= 3 and cells[2].isdigit():
            edges.append({"from": cells[0], "heading": cells[1], "circles": int(cells[2])})
    if len(routes) < 10:
        sys.exit("world_map: found only %d routes; has the table changed?" % len(routes))
    return routes, edges


# --- The circles (issue #251) ------------------------------------------------------------

# The circles' flat fills on the Vraki map, by the names the table uses.
CIRCLE_COLOURS = {
    "grey": (84, 84, 84), "white": (254, 254, 254), "yellow": (254, 252, 69), "blue": (81, 122, 242),
    "red": (169, 40, 23), "orange": (254, 148, 68), "light blue": (89, 219, 253), "green": (72, 254, 65),
    "purple": (176, 80, 254),
}
UNIT = (112.0, 62.0)   # a circle's spacing across and down, in pixels of the 5000 px map


def find_circles(img):
    """Every circle on the map: [(x, y, colour)], in pixels of `img` (the 5000 px map)."""
    import numpy as np
    from scipy import ndimage
    rgb = np.asarray(img.convert("RGB"), dtype=np.float32)
    # A circle is flat: little change over a few pixels.
    smooth = ndimage.uniform_filter(rgb, size=(5, 5, 1))
    mean = ndimage.uniform_filter(smooth, size=(7, 7, 1))
    var = ndimage.uniform_filter(smooth * smooth, size=(7, 7, 1)) - mean * mean
    flat = np.sqrt(np.maximum(var, 0)).max(axis=2) < 16
    found = []
    for name, colour in CIRCLE_COLOURS.items():
        near = np.sqrt(((rgb - np.array(colour, dtype=np.float32)) ** 2).sum(axis=2)) < 38
        mask = ndimage.binary_opening(near & flat, structure=np.ones((5, 5)))
        labels, n = ndimage.label(mask)
        for i, box in enumerate(ndimage.find_objects(labels), start=1):
            h = box[0].stop - box[0].start
            w = box[1].stop - box[1].start
            area = int((labels[box] == i).sum())
            if area < 1200 or w > 190 or h > 110 or w < 40 or h < 25 or area / (w * h) < 0.5:
                continue
            y, x = ndimage.center_of_mass(labels[box] == i)
            found.append((float(x + box[1].start), float(y + box[0].start), name, area))
    found.sort(key=lambda c: -c[3])
    keep = []
    for c in found:   # one circle found twice: keep the bigger
        if all((c[0] - k[0]) ** 2 + (c[1] - k[1]) ** 2 > 35 ** 2 for k in keep):
            keep.append(c)
    return [(x, y, name) for x, y, name, _ in keep]


def route_colours(look):
    out, rest = set(), look
    for name in sorted(CIRCLE_COLOURS, key=len, reverse=True):   # "light blue" before "blue"
        if name in rest:
            out.add(name)
            rest = rest.replace(name, "")
    return out


def trace(circles, a, b, colours, reach=4.0, near=1.4, gap=2.6):
    """The circles from town `a` to town `b` (pixel points) through circles of
    `colours`: [(x, y)], with a circle hidden under a tower filled in; None
    when no chain joins them. Towns link to circles within `reach` spacings,
    at four times the cost of a step, so a trip starts at a town's own circle."""
    import heapq
    import math
    pts = [(x, y) for x, y, c in circles if c in colours]
    n = len(pts)

    def d(p, q):
        return math.hypot((p[0] - q[0]) / UNIT[0], (p[1] - q[1]) / UNIT[1])

    def nbrs(u):
        if u == n:
            for i, p in enumerate(pts):
                if d(a, p) <= reach:
                    yield i, d(a, p) * 4.0
            return
        for i, p in enumerate(pts):
            if i != u:
                k = d(pts[u], p)
                if k <= near:
                    yield i, k
                elif k <= gap:
                    yield i, k * 1.6
        if d(pts[u], b) <= reach:
            yield n + 1, d(pts[u], b) * 4.0

    dist, prev, queue = {n: 0.0}, {}, [(0.0, n)]
    while queue:
        cost, u = heapq.heappop(queue)
        if u == n + 1:
            break
        if cost > dist.get(u, 1e18):
            continue
        for v, w in nbrs(u):
            if cost + w < dist.get(v, 1e18):
                dist[v], prev[v] = cost + w, u
                heapq.heappush(queue, (cost + w, v))
    if n + 1 not in prev:
        return None
    chain, u = [], prev[n + 1]
    while u != n:
        chain.append(u)
        u = prev[u]
    chain.reverse()
    out = []
    for k, i in enumerate(chain):
        if k:
            p, q = pts[chain[k - 1]], pts[i]
            hidden = max(0, round(d(p, q)) - 1) if d(p, q) > near else 0
            for g in range(hidden):
                f = (g + 1) / (hidden + 1)
                out.append((p[0] + (q[0] - p[0]) * f, p[1] + (q[1] - p[1]) * f))
        out.append(pts[i])
    return out


def add_paths(routes, img):
    """Puts each route's "path" in: its towns and circles, as fractions of the map."""
    W, H = img.size
    with open(PLACES) as f:
        places = {p["id"]: (p["x"] * W, p["y"] * H) for p in json.load(f)["places"]}
    circles = find_circles(img)
    print("found %d circles on the map" % len(circles))
    for r in routes:
        a, b = places.get(r["from"]), places.get(r["to"])
        if a is None or b is None:
            continue
        chain = trace(circles, a, b, route_colours(r["look"]))
        if chain is None:   # a town far from its first circle, or a lane off the map's edge
            chain = trace(circles, a, b, route_colours(r["look"]), reach=9.0)
        if chain is None:
            print("  no path for %s - %s" % (r["from"], r["to"]))
            continue
        # A lane that runs off the map's edge ("to the north edge") stops at
        # the edge, not with a line across the map to the town's marker.
        ends = [a] + chain + ([] if "edge" in r["look"] else [b])
        r["path"] = [[round(x / W, 4), round(y / H, 4)] for x, y in ends]
        if len(chain) != r["circles"]:
            print("  %s - %s: %d circles traced, %d in the table" % (r["from"], r["to"], len(chain), r["circles"]))


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--vraki", help="a local clone of Deovandski/Vraki-West-March-Campaign-D-D (default: fetch from GitHub)")
    ap.add_argument("--no-map", action="store_true", help="only the routes")
    ap.add_argument("--no-paths", action="store_true", help="don't trace the circles (keeps the paths in routes.json)")
    ap.add_argument("--map", default=MAP_NO_TEXT, help="the picture to draw the map from (default: the version without names; 'vraki' for the Vraki map)")
    args = ap.parse_args()
    readme = read(README, args.vraki).decode("utf-8")
    routes, edges = routes_from(readme)
    if args.no_paths:   # keep the paths already traced
        try:
            with open(OUT_ROUTES) as f:
                old = {(r["from"], r["to"]): r.get("path") for r in json.load(f)["routes"]}
            for r in routes:
                if old.get((r["from"], r["to"])):
                    r["path"] = old[(r["from"], r["to"])]
        except (OSError, ValueError, KeyError):
            pass
    else:
        from PIL import Image
        Image.MAX_IMAGE_PIXELS = None
        add_paths(routes, Image.open(io.BytesIO(read(MAP_BIG, args.vraki))))
    data = {
        "_about": "Generated by tools/world_map.py from the 'Route lengths' table of Deovandski/Vraki-West-March-Campaign-D-D (Maps/README.md): every road and sea lane on the West March travel map, with how many circles it takes, and its 'path': the towns and the circles between them as fractions of the map (traced from the map, issue #251; the map draws chevrons along it). Don't edit by hand; change the Vraki table and rerun the script. Travel takes the fewest circles between places (scripts/map/travel.gd), as on the Vraki website.",
        "source": "https://github.com/Deovandski/Vraki-West-March-Campaign-D-D/blob/main/Maps/README.md#route-lengths",
        "routes": routes,
        "off_the_map": edges,
    }
    os.makedirs(os.path.dirname(OUT_ROUTES), exist_ok=True)
    text = json.dumps(data, indent="\t", ensure_ascii=False)
    # A path on one line: [[x, y], [x, y], ...] rather than a line a number.
    text = re.sub(r"\[\s*(-?[\d.]+),\s*(-?[\d.]+)\s*\]", r"[\1, \2]", text)
    text = re.sub(r'"path": \[\s*((?:\[[^\]]*\],?\s*)+)\]', lambda m: '"path": [' + ", ".join(re.findall(r"\[[^\]]*\]", m.group(1))) + "]", text)
    with open(OUT_ROUTES, "w") as f:
        f.write(text + "\n")
    print("wrote %s: %d routes, %d off the map" % (os.path.relpath(OUT_ROUTES, ROOT), len(routes), len(edges)))
    if not args.no_map:
        from PIL import Image
        source = read(MAP, args.vraki) if args.map == "vraki" else open(args.map, "rb").read()
        img = Image.open(io.BytesIO(source)).convert("RGB").resize(MAP_SIZE, Image.LANCZOS)
        # 128 colours picked from the map itself: a quarter of the size, and
        # the sea stays blue (ENDESGA 32's nearest colours turn it grey).
        img = img.quantize(colors=128, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
        os.makedirs(os.path.dirname(OUT_MAP), exist_ok=True)
        img.save(OUT_MAP, optimize=True)
        print("wrote %s (%d x %d)" % (os.path.relpath(OUT_MAP, ROOT), *MAP_SIZE))


if __name__ == "__main__":
    main()
