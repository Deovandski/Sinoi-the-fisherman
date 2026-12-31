#!/usr/bin/env python3
"""Finish Godot's web (PWA) export so the game installs cleanly and works offline.

Run after every web export:
    python3 tools/web_postexport.py site/play

1. Manifest: Godot 4.7 writes name, start_url, display, orientation,
   background_color and icons. This adds a short home-screen name, a stable
   id and scope, a description and the theme color.
2. Service worker, network first (issue #18): Godot's worker answers from its
   saved copy first, so after a deploy players kept the old game until they
   tapped "update", and its install step fetched through the browser's HTTP
   cache (GitHub Pages lets browsers keep files for 10 minutes), so a new
   worker could even save the *old* files. Now:
   - the page and every game file are fetched from the network first, with
     `cache: 'no-cache'` (a cheap "not modified" when nothing changed), and
     the saved copy is used only offline (or, for the page, after 4 s);
   - install pre-caches the full game (wasm + pck too, so one online visit
     is enough for offline play), also with `no-cache`;
   - a new worker takes over at once (skipWaiting + clients.claim), so no
     stale "new version ready" prompt appears for a game that's already new;
   - the folder URL (/play/) falls back to the saved index.html offline;
   - a page visit that the server sends elsewhere is handed to the browser as
     it is (redirect: 'manual'): a worker that follows the redirect itself
     gets an answer the browser refuses to show for a page, so players coming
     back to the site's old address would see an error, not the new address.
   Every export gets a new CACHE_VERSION from Godot (a timestamp), so old
   saved copies are dropped when the new worker activates.
3. Service worker scope stays play/: the landing page and privacy page are
   never served by it.
4. Landing page: writes site/manifest.webmanifest, the same app as seen from
   the site root, so "Install" also works from the landing page. Both
   manifests share one id and one scope (the whole site), so installing from
   either page gives the same app, which opens straight into the game.
5. Play page: replaces Godot's bare <noscript> line with a message (the game needs JavaScript and
   WebGL) with a link home, so readers that don't run scripts see what the
   page is, adds the meta description, and loads index.js as
   index.js?v=<CACHE_VERSION>: a new name each export, so the browser's
   in-memory copy of the old script can't run with a new page. The title
   screen also reads that ?v= to tell whether a newer deploy is out (#107).
6. Engine script: exposes Godot's file system and audio objects to the
   page as window.sinoiGodot, so the game can, when the app goes to the
   background, write its save to the browser's storage at once and suspend
   the sound (issue #119; the browser stops Godot's frames in the
   background, so Godot can't do either itself).
7. Loading screen (issue #704; Deovandski: "check if we can modify the Godot loading screen? If so, can we
   have Sinoi there? We would still have the Godot logo, but have with 'built with' by it"): while the game
   downloads, Godot's overlay (#status) shows Sinoi chewing his Steen under the website loader's bubble (the
   same sprite and words, tools/site_parts/loader.json, drawn by tools/pixel_sprite.py, styled by
   site/pixel-loader.css, written into the page so it works offline), then "Built with" over Godot's own
   splash (index.png, which the export makes from the engine's logo), smaller, then Godot's progress bar.
The name and one-line description come from game/data/credits.json, the one
source the game and the website share (CLAUDE.md, "One source").
"""
import html
import json
import pathlib
import re
import sys
import urllib.parse

CREDITS = json.loads((pathlib.Path(__file__).resolve().parent.parent / "game/data/credits.json").read_text(encoding="utf-8"))
NAME = CREDITS["name"]
TAGLINE = CREDITS["tagline"]

# The id is resolved against the site's origin. It names the game because the
# site began on deovandski.github.io, which other Deovandski sites share; it's
# only a name, so it needn't be a page. Never change it once players have
# installed the app: a new id is a new app. (A new origin is one too, so an app
# installed from the old address has to be installed again.)
APP_ID = "/Sinoi-the-fisherman/"

MANIFEST_EXTRA = {
    "short_name": "Sinoi",
    "id": APP_ID,
    # The app covers the whole site (landing page + game), so the landing
    # page can offer the install and links between them stay in the app.
    "scope": "../",
    "description": TAGLINE,
    "theme_color": "#10243a",
    "lang": "en",
    "categories": ["games"],
}

SW_PATCHES = [
    # (what Godot writes, what we want, why)
    ("event.waitUntil(caches.open(CACHE_NAME).then((cache) => cache.addAll(CACHED_FILES)));",
     "event.waitUntil(caches.open(CACHE_NAME)\n\t\t.then((cache) => cache.addAll(FULL_CACHE.map((name) => new Request(name, { cache: 'no-cache' }))))\n\t\t.then(() => self.skipWaiting()));",
     "install pre-caches the full game, skipping the HTTP cache, and takes over at once"),
    ("return ('navigationPreload' in self.registration) ? self.registration.navigationPreload.enable() : Promise.resolve();",
     "return ('navigationPreload' in self.registration) ? self.registration.navigationPreload.disable() : Promise.resolve();\n\t}).then(function () {\n\t\treturn self.clients.claim();",
     "no navigation preload (it could use the HTTP cache); claims open pages"),
]

# Godot's fetch handler (cache first) is replaced as a whole, from this line
# up to the 'message' handler.
SW_FETCH_START = "self.addEventListener(\n\t'fetch',"
SW_FETCH_END = "self.addEventListener('message'"
SW_FETCH_MARK = "Sinoi: network first"
SW_FETCH = """// Sinoi: network first (tools/web_postexport.py, issue #18). The page and the
// game files come from the network with cache: 'no-cache' (a cheap 304 when
// nothing changed), so the first visit after a deploy runs the new game. The
// saved copy is used only offline, or for the page after NETWORK_TIMEOUT_MS.
// Game files have no timeout: they're big and must match the page.
// A page visit doesn't follow a redirect here (the site moved): the browser
// does, since it refuses a redirected answer from a worker for a page.
const NETWORK_TIMEOUT_MS = 4000;

function fetchFresh(cache, url, key, isNavigate) {
	const timeout = isNavigate ? NETWORK_TIMEOUT_MS : 0;
	const fresh = fetch(url, { cache: 'no-cache', credentials: 'same-origin', redirect: isNavigate ? 'manual' : 'follow' }).then((response) => {
		if (response.ok) {
			cache.put(key, response.clone());
		}
		return response;
	});
	if (!timeout) {
		return fresh;
	}
	const late = new Promise((resolve, reject) => setTimeout(() => reject(new Error('network timeout')), timeout));
	return Promise.race([fresh, late]);
}

self.addEventListener('fetch', (event) => {
	const isNavigate = event.request.mode === 'navigate';
	const scope = self.registration.scope;
	const url = event.request.url || '';
	if (!url.startsWith(scope)) {
		return;
	}
	const local = url.slice(scope.length).split('#')[0].split('?')[0];
	if (!isNavigate && !FULL_CACHE.includes(local)) {
		return;
	}
	// A navigation request can't be copied with new options, hence its URL.
	const key = isNavigate ? CACHED_FILES[0] : local;
	event.respondWith((async () => {
		const cache = await caches.open(CACHE_NAME);
		try {
			return await fetchFresh(cache, url, key, isNavigate);
		} catch (e) {
			const saved = await cache.match(key);
			if (saved) {
				return saved;
			}
			if (isNavigate) {
				const offline = await caches.match(OFFLINE_URL);
				if (offline) {
					return offline;
				}
			}
			throw e;
		}
	})());
});

"""


def patch_manifest(path: pathlib.Path) -> dict:
    manifest = json.loads(path.read_text(encoding="utf-8"))
    manifest.update(MANIFEST_EXTRA)
    path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"manifest: {', '.join(sorted(manifest))}")
    return manifest


def write_site_manifest(play_manifest: dict, play_dir: pathlib.Path) -> None:
    """Same app, with URLs relative to the site root instead of /play/."""
    prefix = play_dir.name + "/"
    site = dict(play_manifest)
    site["start_url"] = prefix + play_manifest["start_url"].removeprefix("./")
    site["scope"] = "./"
    site["icons"] = [dict(icon, src=prefix + icon["src"]) for icon in play_manifest["icons"]]
    out = play_dir.parent / "manifest.webmanifest"
    out.write_text(json.dumps(site, indent=2) + "\n", encoding="utf-8")
    print(f"site manifest: {out} (start_url {site['start_url']})")


def patch_service_worker(path: pathlib.Path) -> None:
    text = path.read_text(encoding="utf-8")
    if "const ENSURE_CROSSORIGIN_ISOLATION_HEADERS = false;" not in text:
        sys.exit(f"service worker: {path} expects cross-origin isolation headers; the network-first handler doesn't add them")
    for before, after, why in SW_PATCHES:
        if after in text:
            print(f"service worker: already patched ({why})")
            continue
        if text.count(before) != 1:
            sys.exit(f"service worker: expected one '{before}' in {path}; Godot's template changed, update this script")
        text = text.replace(before, after)
        print(f"service worker: {why}")
    if SW_FETCH_MARK in text:
        print("service worker: already network first")
    else:
        start, end = text.find(SW_FETCH_START), text.find(SW_FETCH_END)
        if start < 0 or end < start:
            sys.exit(f"service worker: couldn't find Godot's fetch handler in {path}; Godot's template changed, update this script")
        text = text[:start] + SW_FETCH + text[end:]
        print("service worker: page and game files network first (no-cache), saved copy offline")
    path.write_text(text, encoding="utf-8")


NOSCRIPT_MARK = "data-sinoi-noscript"
NOSCRIPT_TEXT = (
    f'<p {NOSCRIPT_MARK} style="color:#eef6fa;font-family:system-ui,sans-serif;padding:1rem">'
    f"{html.escape(NAME)}: {html.escape(TAGLINE)} This page runs the game, which needs JavaScript and WebGL. "
    '<a style="color:#f3e3b3" href="../">About the game, install steps and docs</a>.'
    "</p>"
)
META_DESCRIPTION = f'<meta name="description" content="{html.escape(NAME)}: {html.escape(TAGLINE)} Made for touch screens.">'



GODOT_NOSCRIPT = "Your browser does not support JavaScript."


GODOT_SCRIPT_TAG = '<script src="index.js"></script>'


BOOT_MARK = "data-sinoi-boot"
GODOT_SPLASH = '<img id="status-splash" class="show-image--true fullsize--true use-filter--true" src="index.png" alt="">'


def boot_screen() -> str:
    """Sinoi and "Built with", for Godot's loading overlay (issue #704)."""
    sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
    import pixel_sprite
    root = pathlib.Path(__file__).resolve().parent.parent
    loader = json.loads((root / "tools/site_parts/loader.json").read_text(encoding="utf-8"))
    css = (root / "site/pixel-loader.css").read_text(encoding="utf-8")
    sprite = pixel_sprite.svg(loader["shapes"], loader.get("outline", "#111111"))
    return (
        f'<style {BOOT_MARK}>{css}\n'
        ".sinoi-boot { --_px: var(--loader-px, 5px); display: flex; flex-direction: column; align-items: center; margin-bottom: 1.2rem; }\n"
        ".sinoi-boot__built { margin: 1.4rem 0 0; color: #c0cbdc; font: 600 14px/1 system-ui, sans-serif; letter-spacing: 0.04em; }\n"
        "#status #status-splash { position: static; width: min(60vw, 280px); height: auto; margin: -1.6rem 0 0; }\n"
        "</style>\n"
        f'<div class="sinoi-boot" {BOOT_MARK}>'
        f'<p class="pixel-loader__bubble">{html.escape(loader["text"])}<span class="pixel-loader__dots" aria-hidden="true"><i>.</i><i>.</i><i>.</i></span></p>'
        f"{sprite}"
        '<span class="pixel-loader__shadow" aria-hidden="true"></span>'
        '<p class="sinoi-boot__built" translate="no">Built with</p>'
        "</div>"
    )


def patch_play_page(path: pathlib.Path) -> None:
    text = path.read_text(encoding="utf-8")
    sw = (path.parent / "index.service.worker.js").read_text(encoding="utf-8")
    version = re.search(r"const CACHE_VERSION = '([^']*)';", sw)
    if not version:
        sys.exit("play page: no CACHE_VERSION in the service worker; Godot's template changed, update this script")
    if 'src="index.js?v=' in text:
        print("play page: index.js already versioned")
    elif text.count(GODOT_SCRIPT_TAG) != 1:
        sys.exit(f"play page: expected Godot's '{GODOT_SCRIPT_TAG}' in {path}; Godot's template changed, update this script")
    else:
        text = text.replace(GODOT_SCRIPT_TAG, '<script src="index.js?v=%s"></script>' % urllib.parse.quote(version.group(1), safe=""), 1)
        print("play page: index.js loads with this export's version")
    if NOSCRIPT_MARK in text:
        print("play page: <noscript> message already set")
    elif text.count(GODOT_NOSCRIPT) != 1:
        sys.exit(f"play page: expected Godot's '{GODOT_NOSCRIPT}' in {path}; Godot's template changed, update this script")
    else:
        text = text.replace(GODOT_NOSCRIPT, NOSCRIPT_TEXT, 1)
        print("play page: replaced Godot's <noscript> line with a description and a link home")
    if 'name="description"' in text:
        print("play page: meta description already set")
    else:
        if text.count("</title>") != 1:
            sys.exit(f"play page: expected one </title> in {path}")
        text = text.replace("</title>", "</title>\n\t\t" + META_DESCRIPTION, 1)
        print("play page: added the meta description")
    if BOOT_MARK in text:
        print("play page: loading screen already has Sinoi")
    elif text.count(GODOT_SPLASH) != 1:
        sys.exit(f"play page: expected Godot's splash image tag in {path}; Godot's template changed, update this script")
    else:
        splash = GODOT_SPLASH.replace("fullsize--true", "fullsize--false").replace('alt=""', 'alt="Godot Engine"')
        text = text.replace(GODOT_SPLASH, boot_screen() + "\n\t\t\t" + splash, 1)
        print("play page: loading screen shows Sinoi chewing his Steen, and \"Built with\" Godot")
    path.write_text(text, encoding="utf-8")


ENGINE_HOOK_BEFORE = "var GodotOS={request_quit"
ENGINE_HOOK = "globalThis.sinoiGodot={get fs(){return GodotFS},get audio(){return GodotAudio}};"


def patch_engine(path: pathlib.Path) -> None:
    text = path.read_text(encoding="utf-8")
    if ENGINE_HOOK in text:
        print("engine: already exposes window.sinoiGodot")
        return
    if text.count(ENGINE_HOOK_BEFORE) != 1:
        sys.exit(f"engine: expected one '{ENGINE_HOOK_BEFORE}' in {path}; Godot's engine script changed, update this script")
    path.write_text(text.replace(ENGINE_HOOK_BEFORE, ENGINE_HOOK + ENGINE_HOOK_BEFORE, 1), encoding="utf-8")
    print("engine: exposes Godot's file system and audio as window.sinoiGodot (background save and sound)")


def main(folder: str) -> None:
    base = pathlib.Path(folder)
    manifest = patch_manifest(base / "index.manifest.json")
    write_site_manifest(manifest, base)
    patch_service_worker(base / "index.service.worker.js")
    patch_play_page(base / "index.html")
    patch_engine(base / "index.js")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
