#!/usr/bin/env python3
"""Draw a 32 x 32 pixel-art sprite as an inline SVG, at build time (no image file, no canvas).

Python port of the rasterizer in Deovandski/Deovandski's PixelPet.astro / PixelLoader.astro, used for the loading
screen (tools/site_parts/loader.json, #32). Shapes, later ones painting over earlier ones, coordinates 0-31:
    {"t": "ellipse", "cx", "cy", "rx", "ry", "c"}   {"t": "rect", "x", "y", "w", "h", "c"}
    {"t": "poly", "pts": [[x, y], ...], "c"}         {"t": "px", "pts": [[x, y], ...], "c"}
Every empty pixel next to a drawn one gets the outline colour (or no outline with "none"). The SVG has one <rect>
per run of same-coloured pixels in a row and is cropped to what's drawn.

    svg(shapes, outline="#111111", css_class="pixel-loader__sprite") -> str
"""
import html


def _in_poly(x, y, pts):
    inside = False
    j = len(pts) - 1
    for i in range(len(pts)):
        xi, yi = pts[i]
        xj, yj = pts[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            inside = not inside
        j = i
    return inside


def grid(shapes, outline="#111111"):
    g = [[None] * 32 for _ in range(32)]

    def put(x, y, c):
        if 0 <= x < 32 and 0 <= y < 32:
            g[y][x] = c

    for s in shapes:
        t, c = s["t"], s["c"]
        if t == "rect":
            for y in range(s["y"], s["y"] + s["h"]):
                for x in range(s["x"], s["x"] + s["w"]):
                    put(x, y, c)
        elif t == "px":
            for x, y in s["pts"]:
                put(x, y, c)
        elif t == "ellipse":
            for y in range(32):
                for x in range(32):
                    if ((x - s["cx"]) / (s["rx"] + 0.5)) ** 2 + ((y - s["cy"]) / (s["ry"] + 0.5)) ** 2 <= 1:
                        put(x, y, c)
        elif t == "poly":
            for y in range(32):
                for x in range(32):
                    if _in_poly(x + 0.5, y + 0.5, s["pts"]):
                        put(x, y, c)
    out = [row[:] for row in g]
    if outline != "none":
        for y in range(32):
            for x in range(32):
                if g[y][x]:
                    continue
                near = [g[y - 1][x] if y > 0 else None, g[y + 1][x] if y < 31 else None,
                        g[y][x - 1] if x > 0 else None, g[y][x + 1] if x < 31 else None]
                if any(near):
                    out[y][x] = outline
    return out


def svg(shapes, outline="#111111", css_class="pixel-loader__sprite"):
    runs, min_x, max_x, min_y, max_y = [], 32, 0, 32, 0
    for y, row in enumerate(grid(shapes, outline)):
        x = 0
        while x < 32:
            c = row[x]
            if not c:
                x += 1
                continue
            w = 1
            while x + w < 32 and row[x + w] == c:
                w += 1
            runs.append(f'<rect x="{x}" y="{y}" width="{w}" height="1" fill="{html.escape(c)}"/>')
            min_x, max_x, min_y, max_y = min(min_x, x), max(max_x, x + w), min(min_y, y), max(max_y, y + 1)
            x += w
    vw, vh = max(1, max_x - min_x), max(1, max_y - min_y)
    return (f'<svg class="{css_class}" viewBox="{min_x} {min_y} {vw} {vh}" width="{vw}" height="{vh}" '
            f'shape-rendering="crispEdges" aria-hidden="true">' + "".join(runs) + "</svg>")
