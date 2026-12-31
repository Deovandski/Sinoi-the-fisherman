#!/usr/bin/env python3
"""Fake-deploy check for the web build's offline worker (issue #18).

After an export and the post-export step:
    python3 tools/check_fresh_deploy.py site [--chrome /usr/bin/google-chrome]

It copies site/ to a temp folder, serves it like GitHub Pages does (browsers
may keep files for 10 minutes), installs the game's service worker in a fresh
headless Chrome, then "deploys": changes play/index.html, play/index.js and
the worker's CACHE_VERSION (as every real export does). It checks that:
  1. the first visit after the deploy runs the new page and script;
  2. once the browser updates the worker, the saved copies are the new ones;
  3. the game still opens offline;
  4. the landing page isn't controlled by the game's worker;
  5. coming back after a deploy isn't taken for a crash (issue #505): the
     game's "running" mark (local storage) is gone when the next page starts;
  6. once the site has moved to another address and the old one only sends
     visitors on (as GitHub Pages does after a custom domain is set), a player
     who comes back to the old address gets the game at the new one, and the
     game installs its worker there and opens offline.
It's served as it is on github.io, in a folder named after the repository, and
after the move at the root of another origin, as on a custom domain.
Prints a table and exits 1 if any check fails. Needs Python Playwright
(pip install playwright) and Chrome or Chromium.
"""
import argparse
import asyncio
import functools
import http.server
import pathlib
import re
import shutil
import sys
import tempfile
import threading
import time

MARK = "__sinoiDeploy"
FOLDER = "/Sinoi-the-fisherman/"


class PagesLikeHandler(http.server.SimpleHTTPRequestHandler):
    """max-age=600 and Last-Modified, like GitHub Pages; once the site has moved, everything is sent on."""

    def send_head(self):
        to = getattr(self.server, "moved_to", None)
        if not to:
            return super().send_head()
        self.send_response(301)
        self.send_header("Location", to + self.path.removeprefix(FOLDER))
        self.send_header("Content-Length", "0")
        self.end_headers()
        return None

    def end_headers(self):
        self.send_header("Cache-Control", "max-age=600")
        self.send_header("Access-Control-Allow-Origin", "*")
        super().end_headers()

    def log_message(self, *args):
        pass


def fake_deploy(play: pathlib.Path) -> None:
    html = (play / "index.html").read_text(encoding="utf-8")
    html = html.replace("</head>", '<meta name="sinoi-deploy" content="2"></head>', 1)
    # A real export renames the script too (index.js?v=<new CACHE_VERSION>).
    html = re.sub(r'src="index\.js\?v=([^"]*)"', r'src="index.js?v=\1-deploy2"', html, count=1)
    (play / "index.html").write_text(html, encoding="utf-8")
    with open(play / "index.js", "a", encoding="utf-8") as f:
        f.write(f"\n;self.{MARK} = 2;\n")
    sw = (play / "index.service.worker.js").read_text(encoding="utf-8")
    (play / "index.service.worker.js").write_text(
        re.sub(r"const CACHE_VERSION = '([^']*)';", r"const CACHE_VERSION = '\1-deploy2';", sw, count=1), encoding="utf-8")


STATE_JS = """async () => {
    const saved = [];
    for (const key of await caches.keys()) {
        const r = await (await caches.open(key)).match('index.js');
        saved.push(r ? (await r.text()).includes('MARK') : null);
    }
    return {
        page: document.querySelector('meta[name="sinoi-deploy"]') ? 2 : 1,
        script: self.MARK || 1,
        saved_new: saved.length > 0 && saved.every((v) => v === true),
        caches: saved.length,
        controlled: !!navigator.serviceWorker.controller,
        engine: typeof Engine !== 'undefined',
        crash_mark: self.__sinoiMarkAtStart || null,
    };
}""".replace("MARK", MARK)

# The game runs (it has set its "running" mark, issue #505), under its worker, and the worker has finished saving.
RUNS_JS = """async () => {
    const r = await navigator.serviceWorker.getRegistration();
    return typeof Engine !== 'undefined' && !!localStorage.getItem('sinoi-running')
        && !!navigator.serviceWorker.controller && !!r && !r.installing && !r.waiting && r.active.state === 'activated';
}"""
# The newest worker has taken over, and only its saved copy is left.
UPDATED_JS = """async () => {
    const r = await navigator.serviceWorker.getRegistration('play/');
    await r.update();
    const keys = await caches.keys();
    return !r.installing && !r.waiting && r.active.state === 'activated' && keys.length === 1 && keys[0].endsWith('-deploy2');
}"""
LONGEST = 60   # seconds to wait for any of these; then the checks below say what's wrong


async def until(page, js: str) -> None:
    """Wait until `js` is true, and no longer than it takes (a page on its way to another one counts as not yet)."""
    end = time.monotonic() + LONGEST
    while time.monotonic() < end:
        try:
            if await page.evaluate(js):
                return
        except Exception:
            pass
        await page.wait_for_timeout(200)
    print(f"(still waiting after {LONGEST} s at {page.url})")


async def run(base: str, new_base: str, move, play: pathlib.Path, chrome: str, profile: str) -> list:
    from playwright.async_api import async_playwright
    rows = []
    async with async_playwright() as p:
        ctx = await p.chromium.launch_persistent_context(profile, executable_path=chrome, args=[
            "--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"])
        # What the game's "running" mark was as each page started (issue #505).
        await ctx.add_init_script("try { self.__sinoiMarkAtStart = localStorage.getItem('sinoi-running'); } catch (e) {}")
        page = ctx.pages[0]

        async def visit(label: str):
            await page.goto(base + "play/")
            await until(page, RUNS_JS)
            rows.append((label, await page.evaluate(STATE_JS)))

        await page.goto(base + "play/")
        await until(page, RUNS_JS)   # the worker installs
        await visit("before the deploy")
        fake_deploy(play)
        await visit("1st visit after the deploy")
        # From the landing page: Chrome keeps an update waiting about a minute while the game itself is open.
        await page.goto(base)
        await until(page, UPDATED_JS)
        await visit("after the worker updates")
        await ctx.set_offline(True)
        await visit("offline")
        await ctx.set_offline(False)
        await page.goto(base)
        await page.wait_for_timeout(1500)
        rows.append(("landing page", {"controlled": await page.evaluate("!!navigator.serviceWorker.controller")}))

        async def visit_moved(label: str, address: str):
            error = ""
            try:
                await page.goto(address + "play/")
            except Exception as e:   # what the player would see as the browser's error page
                error = str(e).split("\n")[0]
            if not error:
                await until(page, RUNS_JS)
            state = {} if error else await page.evaluate(STATE_JS)
            rows.append((label, {"moved": True, "at_new": page.url.startswith(new_base + "play/"), "error": error,
                                 "engine": state.get("engine", False), "controlled": state.get("controlled", False)}))

        move()
        await visit_moved("old address, after the move", base)
        await ctx.set_offline(True)
        await visit_moved("new address, offline", new_base)
        await ctx.close()
    return rows


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("site")
    parser.add_argument("--chrome", default="/usr/bin/google-chrome")
    args = parser.parse_args()
    tmp = pathlib.Path(tempfile.mkdtemp(prefix="sinoi-deploy-"))
    site = tmp / "root" / FOLDER.strip("/")
    shutil.copytree(args.site, site)

    def serve(folder: pathlib.Path) -> http.server.ThreadingHTTPServer:
        server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(PagesLikeHandler, directory=str(folder)))
        threading.Thread(target=server.serve_forever, daemon=True).start()
        return server

    old, new = serve(tmp / "root"), serve(site)   # the same files at two addresses: only one is in use at a time
    base, new_base = f"http://127.0.0.1:{old.server_address[1]}{FOLDER}", f"http://127.0.0.1:{new.server_address[1]}/"
    try:
        rows = asyncio.run(run(base, new_base, lambda: setattr(old, "moved_to", new_base), site / "play", args.chrome, str(tmp / "profile")))
    finally:
        old.shutdown()
        new.shutdown()
        shutil.rmtree(tmp, ignore_errors=True)
    state = dict(rows)
    checks = [
        ("1st visit after a deploy runs the new page", state["1st visit after the deploy"]["page"] == 2),
        ("1st visit after a deploy runs the new script", state["1st visit after the deploy"]["script"] == 2),
        ("after the worker updates, saved copies are new", state["after the worker updates"]["saved_new"]),
        ("offline: the new game still opens", state["offline"]["engine"] and state["offline"]["script"] == 2),
        ("landing page isn't controlled by the game's worker", not state["landing page"]["controlled"]),
        ("coming back after a deploy isn't taken for a crash", not state["1st visit after the deploy"]["crash_mark"]
         and not state["after the worker updates"]["crash_mark"]),
        ("after the site moves, the old address opens the game at the new one", state["old address, after the move"]["at_new"]
         and state["old address, after the move"]["engine"]),
        ("at the new address, the game opens offline", state["new address, offline"]["engine"] and state["new address, offline"]["controlled"]),
    ]
    print("| Step | Page | Script | Saved copies new | Controlled |")
    print("| --- | --- | --- | --- | --- |")
    for label, s in rows:
        if "page" in s:
            print(f"| {label} | v{s['page']} | v{s['script']} | {'yes' if s['saved_new'] else 'no'} ({s['caches']} cache) | {'yes' if s['controlled'] else 'no'} |")
        else:
            page = "" if "moved" not in s else s["error"] or ("the new address" if s["at_new"] else "the old address")
            print(f"| {label} | {page} | | | {'yes' if s['controlled'] else 'no'} |")
    print()
    for label, ok in checks:
        print(("PASS " if ok else "FAIL ") + label)
    if not all(ok for _, ok in checks):
        sys.exit(1)


if __name__ == "__main__":
    main()
