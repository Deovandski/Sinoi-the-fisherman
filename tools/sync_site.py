#!/usr/bin/env python3
"""Keep the website's shared pieces in step with their one source.

    python3 tools/sync_site.py          # rewrite the pieces in site/*.html
    python3 tools/sync_site.py --check  # exit 1 if any piece is out of date (CI)

Each piece sits between markers in the page:
    <!-- one-source:NAME -->  ...  <!-- /one-source:NAME -->
and is rebuilt from:
    loader       tools/site_parts/loader.html (every page, first in <body>): the
                 loading screen, its sprite drawn by tools/pixel_sprite.py from
                 tools/site_parts/loader.json, which also holds its words
    header       tools/site_parts/header.html (every page): the top bar (with the
                 main menu built from tools/site_parts/nav.json), the
                 gear and the Settings dialog (Language, App with Install app and
                 Share this page from tools/site_parts/share-page.html, Stats for nerds);
                 the language list comes from i18n/<lang>/meta.json
    languages    in each page's <head>: which translations are ready (for
                 lang.js) and, on indexed pages, hreflang links for search
                 engines, worked out by tools/i18n.py from i18n/<lang>/
    footer       tools/site_parts/footer.html (every page)
    install-app  tools/site_parts/install-app.html: the Install app button,
                 also in the Settings App row (landing page)
    support      game/data/credits.json, the support text and links the game's
                 title screen shows too (landing page)
    description  "description" in game/data/credits.json: the landing page's
                 meta description and link preview (og:description)
    hero         the same "description": the landing page's hero paragraph
    privacy      PRIVACY.md, the privacy policy (privacy page), rendered by
                 markdown_html(): headings, paragraphs, lists, bold, links,
                 inline code, "> " quotes and HTML comments (dropped)
    terms        TERMS.md, the Terms of Service (terms.html), the same way
    ai           AI-DISCLOSURE.md, the AI disclosure (ai.html), the same way
    screens      tools/site_parts/history.json: the newest version's screenshots
                 and the History card on the landing page (issue #232)
    history      the same file: every version, newest first, with what was in
                 it, its numbers (tools/site_history.py) and its screenshots
                 (history.html)
    tech-specs   tools/site_parts/tech_specs.json: the Tech Specs page, its
                 flowcharts drawn by tools/flow_chart.py and its stats counted
                 from the repo (tech-specs.html, issue #314)
    field-guide  game/data/*.json and tools/site_parts/field_guide.json: every
                 fish, place and mini-game, built by tools/field_guide.py
    magazine, magazine-intro
                 tools/site_parts/magazine.json and game/data/*.json: Tight
                 Lines, the magazine guide (tools/magazine.py). It also writes
                 the game's copy, game/data/magazine.json, and the pictures
                 (field-guide.html, issue #431); each fish's picture is copied
                 into site/img/fish/ too
Outside the pages it also writes "description" into the summary line of
site/llms.txt (the "> " line under the title), "tagline" into
config/description in game/project.godot. (The game's AI info button opens
the website's AI disclosure in a new tab, issue #313; the game keeps no copy.)
Pieces are written without indentation; each one is indented like its
opening marker. In a piece, {root} is the way back to the site root from that
page ("./" or "../") and {home} the landing page before a #link ("" on the
landing page itself, so its links stay in-page).
See CLAUDE.md, "One source".
"""
import html
import json
import os
import pathlib
import re
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import flow_chart  # noqa: E402  (tools/flow_chart.py, the reusable FlowChart)
import field_guide  # noqa: E402  (tools/field_guide.py, the Field guide page, issue #431)
import hero_art  # noqa: E402  (tools/hero_art.py, the hero's art from the game's own, issue #652)
import magazine  # noqa: E402  (tools/magazine.py, Tight Lines, the magazine guide, issue #1167)

ROOT = pathlib.Path(__file__).resolve().parent.parent
SITE = ROOT / "site"
# Every page with shared pieces, and its {root}: the way back to site/.
PAGES = {"index.html": "./", "privacy.html": "./", "terms.html": "./", "ai.html": "./", "history.html": "./", "tech-specs.html": "./",
         "field-guide.html": "./", "magazine.html": "./", "saves.html": "./", "debug/index.html": "../"}
PARTS = ROOT / "tools/site_parts"


def part(name: str) -> str:
    return (PARTS / name).read_text(encoding="utf-8").rstrip("\n")


def indent(text: str, by: str) -> str:
    return "\n".join(by + line if line.strip() else line for line in text.split("\n"))


def credits() -> dict:
    return json.loads((ROOT / "game/data/credits.json").read_text(encoding="utf-8"))


def i18n():
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import i18n as module  # tools/i18n.py (needs lxml)
    return module


def language_options() -> str:
    tools = i18n()
    options = ['<option value="en" lang="en">English</option>']
    for code in tools.codes():
        meta = tools.load_meta(code)
        options.append(f'<option value="{code}" lang="{html.escape(meta.get("html_lang", code))}">{html.escape(meta.get("name", code))}</option>')
    return "\n".join(options)


def navmenu(page: str) -> str:
    """The main menu (NavMenu, site/nav-menu.css): the same links as a row and as the phone drop-down."""
    nav = json.loads((PARTS / "nav.json").read_text(encoding="utf-8"))
    here = next((i for i in nav["items"] if i.get("page") == page), None)

    def links() -> list:
        out = []
        for i in nav["items"]:
            current = ' aria-current="page"' if i is here else ""
            out.append(f'    <li><a href="{html.escape(i["href"])}"{current}>{html.escape(i["label"], quote=False)}</a></li>')
        return out

    return "\n".join([
        f'<nav class="navmenu{" navmenu--end" if nav.get("align") == "end" else ""}" aria-label="{html.escape(nav["label"])}" data-navmenu>',
        '  <ul class="navmenu__row">', *links(), "  </ul>",
        '  <details class="navmenu__drop">',
        f'    <summary><span class="navmenu__here">{html.escape(here["label"] if here else nav["menu"], quote=False)}</span>'
        '<span class="navmenu__caret" aria-hidden="true">▾</span></summary>',
        '    <ul class="navmenu__list">', *["  " + line for line in links()], "    </ul>",
        "  </details>",
        "</nav>",
    ])


def piece_header(page: str = "") -> str:
    text = part("header.html")
    for line in text.split("\n"):
        if line.strip() == "{navmenu}":
            text = text.replace(line, indent(navmenu(page), line[: len(line) - len(line.lstrip())]))
    for line in text.split("\n"):
        if line.strip() == "{language_options}":
            text = text.replace(line, indent(language_options(), line[: len(line) - len(line.lstrip())]))
    for line in text.split("\n"):
        if line.strip() == "{share_page}":
            text = text.replace(line, indent(part("share-page.html"), line[: len(line) - len(line.lstrip())]))
    for line in text.split("\n"):
        if line.strip() == "{install_app}":
            text = text.replace(line, indent(part("install-app.html"), line[: len(line) - len(line.lstrip())]))
    return text


def piece_loader() -> str:
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import pixel_sprite
    data = json.loads((PARTS / "loader.json").read_text(encoding="utf-8"))
    text = part("loader.html")
    for line in text.split("\n"):
        if line.strip() == "{sprite}":
            text = text.replace(line, line[: len(line) - len(line.lstrip())] + pixel_sprite.svg(data["shapes"], data.get("outline", "#111111")))
    return text.replace("{label}", html.escape(data["label"])).replace("{text}", html.escape(data["text"], quote=False))


def piece_footer() -> str:
    text = part("footer.html")
    for line in text.split("\n"):
        if line.strip() == "{time_keeper}":
            text = text.replace(line, indent(piece_time_keeper(), line[: len(line) - len(line.lstrip())]))
    return text


# The Time Keeper (issue #467): the pocket watch in the bottom corner of every page, from the World Lore. The markup is
# HusbandOutWorld's tools/time_keeper.py time_keeper_html(), ported; its script and styles are site/time-keeper.js
# and .css, copies of the lore's; the half timehunks come from the game's own game/data/time_keeper.json (one source
# for the game and the site), and the picture is the series' Time Keeper, shrunk (site/img/time-keeper.webp). It goes
# by the visitor's device clock (the game's goes by its own); nothing is saved or sent.
TIME_KEEPER_WORDS = {
    "title": "Time Keeper", "open": "Time Keeper: what time is it in half timehunks?", "close": "Close",
    "now": "Right now it is", "picked": "Half timehunk", "back": "Back to the time right now",
    "note": "It goes by your device’s clock. Nothing is saved or sent.",
}
TIME_KEEPER_MORE = ("https://husbandoutworld.com/lore/the-world/", "How to read a Time Keeper")


def piece_time_keeper() -> str:
    e = lambda v: html.escape(str(v), quote=True)  # noqa: E731
    w = TIME_KEEPER_WORDS
    tk = json.loads((ROOT / "game/data/time_keeper.json").read_text(encoding="utf-8"))
    hunks, dial, pic = tk["hunks"], tk["dial"], tk["picture"]
    src = "{root}img/time-keeper.webp"
    parts = []
    for h in hunks:
        if h["part"] not in parts:
            parts.append(h["part"])
    out = [f'<div class="time-keeper" data-time-keeper-root data-start="{int(tk["start"])}" '
           f'data-dial="{dial["cx"]},{dial["cy"]},{dial["inner"]},{dial["outer"]}" data-no-zoom>',
           f'  <button type="button" class="time-keeper__btn" aria-expanded="false" aria-controls="time-keeper-panel" aria-label="{e(w["open"])}" title="{e(w["title"])}">'
           f'<img src="{src}" width="{int(pic["w"])}" height="{int(pic["h"])}" alt="" loading="lazy" decoding="async"></button>',
           f'  <div class="time-keeper__panel" id="time-keeper-panel" role="dialog" aria-label="{e(w["title"])}" hidden>',
           f'    <div class="time-keeper__top"><h2 class="time-keeper__title">{e(w["title"])}</h2>'
           f'<button type="button" class="time-keeper__close" aria-label="{e(w["close"])}">'
           '<svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true"><path fill="currentColor" d="M6.4 5 12 10.6 17.6 5 19 6.4 13.4 12l5.6 5.6-1.4 1.4-5.6-5.6L6.4 19 5 17.6l5.6-5.6L5 6.4 6.4 5Z"/></svg></button></div>',
           f'    <div class="time-keeper__main"><div class="time-keeper__face"><img src="{src}" width="{int(pic["w"])}" height="{int(pic["h"])}" '
           f'alt="{e(pic["alt"])}" loading="lazy" decoding="async" data-no-zoom>'
           f'<svg class="time-keeper__glow" viewBox="0 0 {int(pic["w"])} {int(pic["h"])}" aria-hidden="true"><path class="time-keeper__dim" fill-rule="evenodd"/><path class="time-keeper__lit"/></svg></div>',
           '      <p class="time-keeper__say" aria-live="polite">'
           f'<span class="time-keeper__lead" data-tk-lead="now">{e(w["now"])}</span>'
           f'<span class="time-keeper__lead" data-tk-lead="picked" hidden>{e(w["picked"])}</span>'
           '<strong class="time-keeper__current" data-tk-name></strong>'
           '<span class="time-keeper__detail"><span data-tk-part></span> · <span data-tk-range translate="no"></span></span></p></div>',
           '    <div class="time-keeper__lists">']
    for part_name in parts:
        out.append(f'      <section class="time-keeper__part"><h3>{e(part_name)}</h3><ul>')
        for i, h in enumerate(hunks):
            if h["part"] != part_name:
                continue
            sw = f' style="background:linear-gradient(90deg,{h["colors"][0]},{h["colors"][1]})"' if h.get("colors") else ""
            out.append(f'        <li><button type="button" class="time-keeper__pick" data-tk-pick="{i}" data-tk-en="{e(h["name"])}">'
                       f'<span class="time-keeper__swatch"{sw}></span><span class="time-keeper__name">{e(h["name"])}</span>'
                       f'<span class="time-keeper__range" translate="no">{e(h["compare"])}</span></button></li>')
        out.append("      </ul></section>")
    out += ["    </div>",
            f'    <p class="time-keeper__foot"><button type="button" class="time-keeper__back" data-tk-now hidden>{e(w["back"])}</button>'
            f'<a class="time-keeper__more" href="{e(TIME_KEEPER_MORE[0])}">{e(TIME_KEEPER_MORE[1])}</a></p>',
            f'    <p class="time-keeper__note">{e(w["note"])}</p>',
            "  </div>",
            "</div>",
            '<link rel="stylesheet" href="{root}time-keeper.css">',
            '<script src="{root}time-keeper.js" defer></script>']
    return "\n".join(out)


def piece_install_app() -> str:
    return part("install-app.html")


def piece_support() -> str:
    c = credits()
    links = c["links"]
    return "\n".join([
        '<div class="support">',
        f'  <p>{html.escape(c["support_text"], quote=False)}</p>',
        '  <div class="actions">',
        f'    <a class="btn" href="{html.escape(links["amazon"])}">eBooks on Amazon</a>',
        f'    <a class="btn" href="{html.escape(links["world_lore"])}">Host a West March campaign</a>',
        "  </div>",
        "</div>",
    ])


def piece_soundtrack() -> str:
    """The home page's Soundtrack buttons (issue #421): Deovandski's playlists, from credits.json, which the game's
    Settings opens too."""
    links = credits()["links"]
    return "\n".join([
        '<div class="actions">',
        f'  <a class="btn" href="{html.escape(links["soundtrack_youtube"])}">Listen on YouTube</a>',
        f'  <a class="btn" href="{html.escape(links["soundtrack_suno"])}">Listen on Suno</a>',
        "</div>",
    ])


def inline(text: str) -> str:
    """**bold**, `code` and [links](url) in one line of Markdown, HTML-escaped."""
    parts = re.split(r"(`[^`]+`)", text)
    out = []
    for part in parts:
        if part.startswith("`") and part.endswith("`") and len(part) > 1:
            out.append(f"<code>{html.escape(part[1:-1], quote=False)}</code>")
            continue
        s = html.escape(part, quote=False)
        s = re.sub(r"\[([^\]]+)\]\(([^)\s]+)\)", lambda m: f'<a href="{html.escape(m.group(2))}">{m.group(1)}</a>', s)
        s = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", s)
        out.append(s)
    return "".join(out)


def markdown_html(text: str) -> str:
    """The small Markdown subset PRIVACY.md, TERMS.md and AI-DISCLOSURE.md use, as a page's HTML: "# " is the page's <h2>,
    "## " an <h3>, "### " an <h4>, "- " list items, "> " lines a quote (one line each), other lines paragraphs.
    The first paragraph is the lede and "Last updated …" is muted."""
    text = re.sub(r"<!--.*?-->", "", text, flags=re.S)
    out, para, items, quote = [], [], [], []

    def flush():
        if quote:
            out.append('<blockquote class="note">' + "<br>\n".join(inline(q) for q in quote) + "</blockquote>")
            quote.clear()
        if para:
            body = inline(" ".join(para))
            cls = ' class="lede"' if not any(line.startswith("<p") for line in out) else (
                ' class="muted"' if para[0].startswith("Last updated") else "")
            out.append(f"<p{cls}>{body}</p>")
            para.clear()
        if items:
            out.append('<ul class="plain">')
            out.extend(f"  <li>{inline(i)}</li>" for i in items)
            out.append("</ul>")
            items.clear()

    for line in text.split("\n"):
        s = line.strip()
        if not s:
            flush()
        elif s.startswith("### "):
            flush()
            out.append(f"<h4>{inline(s[4:])}</h4>")
        elif s.startswith("## "):
            flush()
            out += ["", f"<h3>{inline(s[3:])}</h3>"]
        elif s.startswith("> ") or s == ">":
            if para or items:
                flush()
            quote.append(s[2:])
        elif s.startswith("# "):
            flush()
            out.append(f"<h2>{inline(s[2:])}</h2>")
        elif s.startswith("- "):
            if para:
                flush()
            items.append(s[2:])
        elif items:
            items[-1] += " " + s
        else:
            para.append(s)
    flush()
    return "\n".join(out)


def piece_description() -> str:
    d = html.escape(credits()["description"])
    return f'<meta name="description" content="{d}">\n<meta property="og:description" content="{d}">'


def piece_hero() -> str:
    return f'<p class="lead">{html.escape(credits()["description"], quote=False)}</p>'


def piece_hero_scene() -> str:
    """The hero's top (issue #652): the game's main menu, Sinoi asleep in his boat at sunset, the title in the sky
    and "from the series" under it. The pictures are tools/hero_art.py's copies of the game's own art (the
    illustrator's first); the numbers its CSS needs come from the same sheet."""
    sc = hero_art.scene()
    sz = hero_art.sizes()
    zx, zy = sc["zzz"] if sc["zzz"] else (sc["w"] // 2, sc["h"] // 2)
    style = (f'--frames: {sc["frames"]}; --sleep: {sc["frames"] * sc["ms"]}ms; --art-h: {sc["h"]}; '
             f'--zzz-x: {zx - sc["w"] // 2}; --zzz-y: {zy}')
    tw, th = sz["title"]
    lw, lh = sz["series"]
    return "\n".join([
        f'<div class="hero-scene" style="{style}">',
        '  <div class="hero-art" aria-hidden="true" data-llms-skip><span class="hero-zzz" translate="no"><i>z</i><i>z</i><i>z</i></span></div>',
        f'  <h1><img src="img/hero/title.png" alt="Sinoi the Fisherman" width="{tw}" height="{th}" data-no-zoom></h1>',
        f'  <p class="hero-series"><span>from the series</span> <img src="img/hero/series.png" alt="A Husband Out of This World" width="{lw}" height="{lh}" data-no-zoom></p>',
        "</div>",
    ])


HISTORY = ROOT / "tools/site_parts/history.json"
# The History page's numbers: (label, key in a version's stats), in order.
HISTORY_STATS = [
    ("Days", "days"),
    ("Commits", "commits"),
    ("Merged pull requests", "pull_requests"),
    ("Issues opened", "issues_opened"),
    ("Issues closed", "issues_closed"),
    ("Lines of GDScript (the game and its tests)", "lines_gdscript"),
    ("Lines of Python (the tools)", "lines_python"),
    ("Lines of website code", "lines_web"),
    ("Test files", "tests"),
    ("Fish", "fish"),
    ("Fight-box modes", "modes"),
    ("Places on the map", "places"),
    ("Achievements", "achievements"),
    ("Soundtrack tracks", "tracks"),
    ("Languages in the game", "game_languages"),
    ("Languages on the website", "site_languages"),
    ("Commits since the start", "commits_total"),
]


def history() -> list:
    return json.loads(HISTORY.read_text(encoding="utf-8"))["versions"]


def png_size(path: pathlib.Path) -> tuple:
    """Width and height from a PNG's header (no Pillow needed in CI)."""
    head = path.read_bytes()[16:24]
    return int.from_bytes(head[:4], "big"), int.from_bytes(head[4:], "big")


def gallery(v: dict, indent_by: str = "") -> str:
    lines = ['<div class="screens">']
    for f in v["screens"]:
        src = f'img/screens/{v["id"]}/{f["file"]}'
        w, h = png_size(SITE / src)
        lines.append(f'  <figure><a href="{src}" data-gallery="screens-{v["id"]}"><img src="{src}" alt="{html.escape(f["alt"])}" '
                     f'width="{w}" height="{h}" loading="lazy"></a><figcaption>{html.escape(f["caption"], quote=False)}</figcaption></figure>')
    lines.append("</div>")
    return "\n".join(indent_by + line for line in lines)


def features(v: dict) -> str:
    """The home page's features (issue #638; Deovandski: "redesign the What it is to be less words, and more
    screenshots of the game's feature"): a tile per screenshot of the newest version, its picture, its caption and
    its 'line'. The pictures open in the photo viewer, one gallery."""
    lines = ['<div class="features">']
    for f in v["screens"]:
        src = f'img/screens/{v["id"]}/{f["file"]}'
        w, h = png_size(SITE / src)
        cap = html.escape(f["caption"], quote=False)
        line = f'<span>{html.escape(f["line"], quote=False)}</span>' if f.get("line") else ""
        lines.append(f'  <figure><a href="{src}" data-gallery="features"><img src="{src}" alt="{html.escape(f["alt"])}" '
                     f'width="{w}" height="{h}" loading="lazy"></a><figcaption><strong>{cap}</strong>{line}</figcaption></figure>')
    lines.append("</div>")
    return "\n".join(lines)


def piece_screens() -> str:
    """The landing page: the newest version's screenshots as the game's features (issue #638), then the History
    card (issue #232)."""
    v = history()[-1]
    return "\n".join([
        features(v),
        f'<p class="screens-note" id="screens">{html.escape(v["title"], quote=False)}, in active development, with placeholder art. The real art comes before the release, planned for Q2 2027.</p>',
        '<a class="card history-card" href="history.html">',
        '  <h3>History</h3>',
        '  <p>Every version so far: its screenshots, what was in it, and the numbers behind it.</p>',
        "</a>",
    ])


def piece_history() -> str:
    """The History page: every version, newest first (issue #232)."""
    out = []
    versions = history()
    for i, v in enumerate(reversed(versions)):
        st = v.get("stats", {})
        newest = i == 0
        out += [f'<section class="history-version" id="v{v["id"].replace(".", "-")}">',
                f'  <h2>{html.escape(v["title"], quote=False)}</h2>',
                f'  <p class="history-dates" translate="no"><bdi dir="ltr">{st.get("start", "")} – {st.get("end", "")} · {st.get("commit", "")}</bdi></p>']  # dates read left to right in Arabic too
        if newest:
            out.append('  <p class="history-now">The version being built now: its numbers grow with every change.</p>')
        out += [f'  <p class="lede">{html.escape(v["summary"], quote=False)}</p>',
                "  <h3>What was in it</h3>" if not newest else "  <h3>What's in it so far</h3>",
                '  <ul class="plain">']
        out += [f"    <li>{html.escape(a, quote=False)}</li>" for a in v["available"]]
        out += ["  </ul>", "  <h3>By the numbers</h3>", '  <dl class="history-stats">']
        for label, key in HISTORY_STATS:
            if key in st:
                out += [f'    <div><dt>{label}</dt><dd translate="no">{st[key]:,}</dd></div>']
        out += ["  </dl>", "  <h3>Screenshots</h3>"]
        shots = v.get("shots")
        if shots:   # which build a finished version's pictures come from (issue #234)
            pr = int(shots["pr"])
            out.append(f'  <p class="screens-note">From the game as of <a href="{credits()["links"]["github"]}/pull/{pr}">pull request #{pr}</a>, merged {shots["merged"]}.</p>')
        out += [gallery(v, "  "), "</section>"]
    return "\n".join(out)


def other_files() -> list:
    """(path, regex for the line, the line it should be) for one-source lines outside the pages."""
    c = credits()
    tagline = c["tagline"].replace("\\", "\\\\").replace('"', '\\"')
    return [
        (ROOT / "site/llms.txt", re.compile(r"^> .*$", re.M), "> " + c["description"]),
        (ROOT / "game/project.godot", re.compile(r'^config/description=".*"$', re.M), f'config/description="{tagline}"'),
    ]


def piece_privacy() -> str:
    return markdown_html((ROOT / "PRIVACY.md").read_text(encoding="utf-8"))


def piece_terms() -> str:
    return markdown_html((ROOT / "TERMS.md").read_text(encoding="utf-8"))


def piece_ai() -> str:
    return markdown_html((ROOT / "AI-DISCLOSURE.md").read_text(encoding="utf-8"))


def tech_specs_stats() -> dict:
    """The Tech Specs page's numbers, counted, never typed (issue #314): the newest version's stats in history.json
    (tools/site_history.py counts them again before every deploy, game strings and the save version included), so a
    pull request that changes them never leaves this page out of date."""
    st = dict(history()[-1].get("stats", {}))
    st["zero"] = 0
    return st


def piece_tech_specs() -> str:
    """The Tech Specs page (issue #314): tools/site_parts/tech_specs.json, with FlowCharts (tools/flow_chart.py)."""
    data = json.loads((PARTS / "tech_specs.json").read_text(encoding="utf-8"))
    st = tech_specs_stats()
    e = lambda t: html.escape(t, quote=False)
    out = ['<header class="specs__head">',
           f'  <p class="specs__kicker">{e(data["kicker"])}</p>',
           f'  <h1>{e(data["title"])}</h1>',
           f'  <p class="specs__lede">{e(data["lede"])}</p>',
           f'  <p>{data["intro"]}</p>',
           '  <ul class="specs__stats">']
    for key, label in data["stats"]:
        if key in st:
            out.append(f'    <li><b translate="no">{st[key]:,}</b><span>{e(label)}</span></li>')
    out += ["  </ul>", '  <nav class="specs__toc" aria-labelledby="specs-toc-h">',
            f'    <h2 id="specs-toc-h">{e(data["toc_title"])}</h2>', "    <ol>"]
    out += [f'      <li><a href="#{s["id"]}">{e(s["title"])}</a></li>' for s in data["specs"]]
    out += ["    </ol>", "  </nav>", "</header>"]
    for n, spec in enumerate(data["specs"], 1):
        out += [f'<section class="spec" id="{spec["id"]}" aria-labelledby="{spec["id"]}-h">',
                f'  <p class="spec__n" aria-hidden="true" translate="no">SPEC {n:02d}</p>',
                f'  <h2 id="{spec["id"]}-h">{e(spec["title"])}</h2>']
        for block in spec["body"]:
            if "chart" in block:
                out.append(indent(flow_chart.render(block["chart"]), "  "))
            elif "p" in block:
                out.append(f'  <p>{block["p"]}</p>')
            elif "why" in block:
                out.append('  <dl class="specs__why">')
                for term, why in block["why"]:
                    out += [f"    <dt>{e(term)}</dt>", f"    <dd>{why}</dd>"]
                out.append("  </dl>")
        out.append("</section>")
    return "\n".join(out)


PIECES = {"loader": piece_loader, "header": piece_header, "footer": piece_footer, "install-app": piece_install_app, "support": piece_support,
          "soundtrack": piece_soundtrack,
          "privacy": piece_privacy, "terms": piece_terms, "ai": piece_ai, "description": piece_description, "hero": piece_hero, "screens": piece_screens,
          "history": piece_history, "tech-specs": piece_tech_specs, "field-guide": field_guide.piece,
          "magazine-intro": magazine.intro, "magazine": magazine.piece, "hero-scene": piece_hero_scene, "languages": None}
# The languages piece counts translated text on the pages as written, so it goes in a second pass.
PASSES = [[n for n in PIECES if n != "languages"], ["languages"]]


def sync(text: str, page: str, names: list) -> tuple[str, list[str]]:
    changed = []
    root = PAGES[page]
    home = "" if page == "index.html" else root
    for name in names:
        # The content never runs past another marker of the same name, so empty
        # markers and a piece used twice on a page (issue #230) stay apart.
        pattern = re.compile(r"^([ \t]*)(<!-- one-source:%s .*?-->\n)((?:(?!<!-- /?one-source:%s ).)*?)(\n?[ \t]*<!-- /one-source:%s -->)"
                             % (re.escape(name), re.escape(name), re.escape(name)), re.S | re.M)
        matches = list(pattern.finditer(text))
        if not matches:
            continue
        built = (i18n().alternates(page) if name == "languages" else
                 PIECES[name](page) if name == "header" else PIECES[name]())
        # A piece can sit in several places on a page (the Install app block:
        # the hero and the install section, issue #230); the last goes first
        # so the earlier positions stay right.
        for match in reversed(matches):
            wanted = indent(built.replace("{root}", root).replace("{home}", home), match.group(1))
            if not match.group(4).startswith("\n"):
                wanted += "\n"   # the markers were empty and side by side
            if match.group(3) != wanted:
                text = text[:match.start(3)] + wanted + text[match.end(3):]
                if f"{page}: {name}" not in changed:
                    changed.append(f"{page}: {name}")
    return text, changed


def main() -> None:
    check = "--check" in sys.argv[1:]
    stale = []
    for names in PASSES:
        for page in PAGES:
            path = SITE / page
            text, changed = sync(path.read_text(encoding="utf-8"), page, names)
            stale += changed
            if changed and not check:
                path.write_text(text, encoding="utf-8")
    for path, pattern, wanted in other_files():
        text = path.read_text(encoding="utf-8")
        m = pattern.search(text)
        if not m:
            sys.exit(f"{path.relative_to(ROOT)}: no line matching {pattern.pattern}")
        if m.group(0) != wanted:
            stale.append(f"{path.relative_to(ROOT)}: description")
            if not check:
                path.write_text(text[:m.start()] + wanted + text[m.end():], encoding="utf-8")
    # The Field guide's pictures (issue #431): copies of the game's, the illustrator's first.
    for dest, data in field_guide.pictures():
        if not dest.exists() or not field_guide.same_picture(dest.read_bytes(), data):
            stale.append(f"{dest.relative_to(ROOT)}: picture")
            if not check:
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_bytes(data)
    # The hero's art (issue #652): copies of the game's menu, title and series logo, the illustrator's first.
    for dest, data in hero_art.pictures():
        if not dest.exists() or not field_guide.same_picture(dest.read_bytes(), data):
            stale.append(f"{dest.relative_to(ROOT)}: picture")
            if not check:
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_bytes(data)
    # Tight Lines, the magazine (issue #1167): the game's copy, then the pictures, for the game and the website.
    copy = magazine.game_copy()
    if not magazine.COPY.exists() or magazine.COPY.read_text(encoding="utf-8") != copy:
        stale.append(f"{magazine.COPY.relative_to(ROOT)}: the magazine")
        if not check:
            magazine.COPY.write_text(copy, encoding="utf-8")
    wanted = set()
    for dest, data in magazine.pictures():
        wanted.add(dest)
        if not dest.exists() or not field_guide.same_picture(dest.read_bytes(), data):
            stale.append(f"{dest.relative_to(ROOT)}: picture")
            if not check:
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_bytes(data)
    for old in sorted([*magazine.SITE_ART.glob("*.png"), *magazine.ART.glob("pic_*.png")]):
        if old not in wanted:
            stale.append(f"{old.relative_to(ROOT)}: no longer used")
            if not check:
                old.unlink()
    for item in stale:
        print(("out of date: " if check else "updated: ") + item)
    if check and stale:
        sys.exit("Run python3 tools/sync_site.py and commit the result.")
    if not stale:
        print("site: shared pieces are up to date")


if __name__ == "__main__":
    main()
