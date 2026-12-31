#!/usr/bin/env python3
"""Tight Lines as a PDF to download and print (issue #1167): site/tight-lines.pdf, and one in each translated language
the website offers (site/<lang>/tight-lines.pdf).

    python3 tools/sync_site.py                 # the page, from tools/site_parts/magazine.json and the game's data
    python3 tools/i18n.py build site           # the translated pages (for their PDFs)
    python3 tools/magazine_pdf.py site         # needs playwright (pip install playwright) and Chrome or Chromium
    python3 tools/magazine_pdf.py site --lang de --lang ar      # just those ("en" for English)

It prints site/magazine.html itself, so the PDF can't say anything the page doesn't. CI makes them before every deploy
(.github/workflows/pages.yml); they aren't committed. It fails when a page's text doesn't fit its sheet at a size
people can read (magazine.js), or when the PDF hasn't one sheet for each page of the magazine.

A language's page links to the English PDF until its own is made here, so the link always works.
"""
import argparse
import asyncio
import functools
import http.server
import os
import pathlib
import re
import shutil
import sys
import threading

ROOT = pathlib.Path(__file__).resolve().parent.parent
PAGE = "magazine.html"
FONTS = ROOT / "game/assets/fonts"
# The game's own Noto fonts, for scripts the machine that prints may have no font for (they hold every character the
# game's translations use, the magazine's among them).
EXTRA = {"zh": "noto_sans_sc.otf", "ja": "noto_sans_jp.otf", "ko": "noto_sans_kr.otf", "ar": "noto_sans_arabic.ttf",
         "th": "noto_sans_thai.ttf", "hi": "noto_sans_devanagari.ttf"}


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args) -> None:
        pass


def chrome() -> str:
    for name in ("google-chrome", "chromium", "chromium-browser", "chrome"):
        if shutil.which(name):
            return shutil.which(name)
    sys.exit("magazine_pdf: no Chrome or Chromium found")


def offered(site: pathlib.Path) -> list:
    """The languages the page is offered in (tools/i18n.py), with a built copy."""
    m = re.search(r'<meta name="site-langs" content="([^"]*)"', (site / PAGE).read_text(encoding="utf-8"))
    return [c for c in (m.group(1).split() if m else []) if (site / c / PAGE).exists()]


async def print_one(browser, base: str, site: pathlib.Path, lang: str, bad: list) -> None:
    """One language's PDF; what's wrong with it goes into `bad`."""
    folder = site if lang == "en" else site / lang
    context = await browser.new_context(viewport={"width": 816, "height": 1056}, java_script_enabled=True)
    page = await context.new_page()
    if lang in EXTRA:
        await page.route("**/mg-extra-font", lambda route, _r, f=FONTS / EXTRA[lang]: route.fulfill(path=str(f)))
    await page.goto(f"{base}{'' if lang == 'en' else lang + '/'}{PAGE}", wait_until="load")
    await page.emulate_media(media="print")
    if lang in EXTRA:
        await page.add_style_tag(content='@font-face { font-family: "Mg Extra"; src: url("/mg-extra-font"); }'
                                         '.mg-page { font-family: "Liberation Sans", Arial, "Mg Extra", sans-serif; }')
    # Every picture in, and the fonts, before the text is sized.
    await page.evaluate("""async () => {
        for (const i of document.querySelectorAll('.mg-page img')) { i.loading = 'eager'; await i.decode().catch(() => {}) }
        await Promise.all([...document.fonts].map(f => f.load().catch(() => {})))
        await document.fonts.ready
    }""")
    crowded = await page.evaluate("magazineLayOut(true)")
    sheets = await page.locator(".mg-page").count()
    sizes = await page.evaluate("[...document.querySelectorAll('.mg-body')].map(b => [parseFloat(getComputedStyle(b).fontSize) * 0.75, b.closest('.mg-page').id])")
    missing = await page.evaluate("[...document.querySelectorAll('.mg-page img')].filter(i => !i.naturalWidth).map(i => i.src)")
    out = folder / "tight-lines.pdf"
    await page.pdf(path=str(out), prefer_css_page_size=True, print_background=True, tagged=True, outline=True)
    await context.close()
    made = len(re.findall(rb"/Type\s*/Page\b", out.read_bytes()))
    print(f"{lang}: {out.relative_to(site.parent)}, {made} pages, {out.stat().st_size // 1024} KB, text sizes " + ", ".join(f"{i} {z:.1f}" for z, i in sorted(sizes)[:6]) + " pt …")
    if crowded:
        bad.append(f"{lang}: the text doesn't fit on: {', '.join(crowded)}")
    if missing:
        bad.append(f"{lang}: no picture at {', '.join(missing[:3])}")
    if made != sheets:
        bad.append(f"{lang}: {made} sheets for {sheets} pages")
    if lang != "en":
        built = folder / PAGE
        built.write_text(built.read_text(encoding="utf-8").replace('href="../tight-lines.pdf"', 'href="tight-lines.pdf"'), encoding="utf-8")


async def make(site: pathlib.Path, langs: list) -> list:
    from playwright.async_api import async_playwright
    handler = functools.partial(Quiet, directory=str(site))
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    bad = []
    async with async_playwright() as p:
        browser = await p.chromium.launch(executable_path=chrome(), args=["--no-sandbox"])
        turn = asyncio.Semaphore(os.cpu_count() or 1)   # as many languages at once as the machine has cores

        async def one(lang: str) -> None:
            async with turn:
                await print_one(browser, f"http://127.0.0.1:{server.server_port}/", site, lang, bad)

        await asyncio.gather(*(one(lang) for lang in langs))
        await browser.close()
    server.shutdown()
    return bad


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("site", nargs="?", default=str(ROOT / "site"))
    ap.add_argument("--lang", action="append", help="only this language (en for English); can be repeated")
    a = ap.parse_args()
    site = pathlib.Path(a.site).resolve()
    bad = asyncio.run(make(site, a.lang or ["en", *offered(site)]))
    if bad:
        sys.exit("magazine_pdf: " + "\nmagazine_pdf: ".join(bad))


if __name__ == "__main__":
    main()
