"""The website hero's art (issue #652; Deovandski: "change the hero card to match the main menu of the game, sinoi
sleeping and all? If we can reuse all the existing assets so that when the illustrator tweaks them it just replaces
it"). Nothing is drawn here: every picture is made from the game's own files, the illustrator's version first (like
Art.find() in the game and the Field guide's fish), so her art reaches the website the next time sync_site.py runs.

- img/hero/menu.png: the main menu's sheet (menu/menu_sunset, tag "sleep"), each frame carried on to both sides with
  mirrored strips from its own edges, the way MenuScene fills a wide screen, with his rod (the starter's, tag
  "light_pearl"), Sinoi and the bare boat laid over it (#702: they are layers now), then the frames stacked top to
  bottom for a CSS steps() animation.
- img/hero/title.png and img/hero/series.png: the game's title and the series logo (assets/credits), at the size the
  hero shows them.

    import hero_art
    hero_art.pictures()   # [(where its copy goes, its bytes)]
    hero_art.scene()      # the numbers the hero's CSS needs (frames, timing, where the Zzz goes)
"""

import io
import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
GAME = ROOT / "game"
OUT = ROOT / "site" / "img" / "hero"
SHEET = "menu/menu_sunset"          # MenuScene.SHEET
TAG = "sleep"                       # MenuScene's tag
# The layers over the sky, in MenuScene's order (#702): (sheet, tag).
LAYERS = [("menu/menu_rod", "light_pearl"), ("menu/menu_sinoi", TAG), ("menu/menu_boat", TAG)]
SNORER = "menu/menu_sinoi"          # the sheet with the "zzz" slice
STRIP = 32                          # MenuScene.EDGE: the width of each mirrored strip
SIDE_STRIPS = 12                    # strips on each side: wide enough for the page at its tallest hero
TITLE = "credits/sinoi_title.png"   # main.gd's TITLE
SERIES = "credits/husbandoutworld_logo.png"   # main.gd's LOGO
TITLE_W = 480                       # the widest the hero shows the title (CSS px, 1x)
SERIES_W = 120


def _find(rel: str) -> pathlib.Path:
    """The illustrator's file first, then the game's own (placeholder or credits)."""
    for base in ("assets/illustrations", "assets/placeholder", "assets"):
        p = GAME / base / rel
        if p.exists():
            return p
    raise FileNotFoundError(rel)


def _sheet(rel: str = SHEET) -> tuple:
    png = _find(rel + ".png")
    meta = png.with_suffix(".json")
    if not meta.exists():   # her picture alone: same layout as the placeholder's
        meta = GAME / "assets/placeholder" / (rel + ".json")
    return png, json.loads(meta.read_text(encoding="utf-8"))


def _tag_frames(data: dict, tag: str = TAG) -> list:
    for t in data["meta"].get("frameTags", []):
        if t["name"] == tag:
            return data["frames"][t["from"]:t["to"] + 1]
    return data["frames"]


def scene() -> dict:
    """What the hero's CSS needs: frame count, one frame's time, the art's size and the Zzz's spot (MenuScene's
    "zzz" slice on the first frame), all in the art's own pixels."""
    _, data = _sheet()
    frames = _tag_frames(data)
    w, h = frames[0]["frame"]["w"], frames[0]["frame"]["h"]
    zzz = None
    for s in _sheet(SNORER)[1]["meta"].get("slices", []) + data["meta"].get("slices", []):
        if s["name"] == "zzz":
            zzz = s["keys"][0]["bounds"]
    return {"frames": len(frames), "ms": int(sum(f.get("duration", 100) for f in frames) / len(frames)),
            "w": w, "h": h, "wide": w + 2 * SIDE_STRIPS * STRIP,
            "zzz": (zzz["x"], zzz["y"]) if zzz else None}


def _png(img) -> bytes:
    buf = io.BytesIO()
    img.save(buf, "PNG")
    return buf.getvalue()


def _menu() -> bytes:
    from PIL import Image, ImageOps
    png, data = _sheet()
    sheet = Image.open(png).convert("RGBA")
    frames = _tag_frames(data)
    info = scene()
    w, h, wide = info["w"], info["h"], info["wide"]
    out = Image.new("RGBA", (wide, h * len(frames)))
    for k, f in enumerate(frames):
        r = f["frame"]
        art = sheet.crop((r["x"], r["y"], r["x"] + w, r["y"] + h))
        x0 = SIDE_STRIPS * STRIP
        left = art.crop((0, 0, STRIP, h))
        right = art.crop((w - STRIP, 0, w, h))
        for rel, tag in LAYERS:   # the rod, Sinoi and the boat over the sky (#702)
            lpng, ldata = _sheet(rel)
            lframes = _tag_frames(ldata, tag)
            lr = lframes[k % len(lframes)]["frame"]
            art.alpha_composite(Image.open(lpng).convert("RGBA").crop((lr["x"], lr["y"], lr["x"] + w, lr["y"] + h)))
        out.paste(art, (x0, k * h))
        # Outward from the art: flipped first, so each seam meets its mirror image (MenuScene._draw_sides).
        for i in range(SIDE_STRIPS):
            flip = i % 2 == 0
            out.paste(ImageOps.mirror(left) if flip else left, (x0 - (i + 1) * STRIP, k * h))
            out.paste(ImageOps.mirror(right) if flip else right, (x0 + w + i * STRIP, k * h))
    return _png(out.convert("RGB").quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE))


def _scaled(rel: str, width: int) -> bytes:
    from PIL import Image
    img = Image.open(_find(rel)).convert("RGBA")
    if img.width > width:
        img = img.resize((width, round(img.height * width / img.width)), Image.LANCZOS)
    return _png(img)


def pictures() -> list:
    return [(OUT / "menu.png", _menu()), (OUT / "title.png", _scaled(TITLE, TITLE_W)),
            (OUT / "series.png", _scaled(SERIES, SERIES_W))]


def sizes() -> dict:
    """Width and height of the title and series pictures as the hero ships them, for their <img> tags."""
    from PIL import Image
    out = {}
    for name, data in (("title", _scaled(TITLE, TITLE_W)), ("series", _scaled(SERIES, SERIES_W))):
        img = Image.open(io.BytesIO(data))
        out[name] = img.size
    return out
