# Building Sinoi the Fisherman

One Godot 4.7 project (`game/`) builds both versions:

| Version | Preset | Output | Made by |
| --- | --- | --- | --- |
| Browser | `Web` | `index.html` + `.wasm` + `.pck` | CI on every push to `main` (deployed to GitHub Pages), or locally |
| Android (testing) | `Android`, debug | debug-signed `.apk` | CI artifact, every night that `main` has moved, or locally |
| Android (Google Play) | `Android`, release, Gradle + AAB | release-signed `.aab` | Locally only, with the private release keystore |

## Tools

- [Godot 4.7.x](https://godotengine.org) standard build (not .NET), plus its export templates (Editor > Manage Export Templates > Download). Or let `python3 tools/get_godot.py --templates web android` fetch the exact version CI uses into `~/godot` (Windows, macOS and Linux): it installs a download only when its SHA-512 matches `tools/godot.sha512` (see "What the builds trust" below).
- For Android: OpenJDK 17 (e.g. Eclipse Temurin) and the Android SDK (Android Studio's SDK Manager: platform-tools, build-tools 36.1.0, platform 36, command-line tools), with `ANDROID_HOME` set to it. In Godot: Editor > Editor Settings > Export > Android, set the Java SDK and Android SDK paths. The app is a **Gradle build** (#215): run `python3 tools/android_build.py` once before exporting (see "Android debug build").

## Run and test

```
godot --path game                                                  # open the editor
godot --headless --path game --import                              # import assets (first run)
python3 tools/run_tests.py                                         # every test, side by side; exit code 1 on failure
godot --headless --path game -s res://tests/test_save_manager.gd   # just one
```

## Web build (installable app)

```
mkdir -p site/play
godot --headless --path game --export-release "Web" ../site/play/index.html
python3 tools/web_postexport.py site/play
cd site && python3 -m http.server 8000                             # open http://localhost:8000/play/
```

- The `Web` preset is **single-threaded** (`variant/thread_support=false`), so it runs on GitHub Pages and any static host without special headers.
- It's a **PWA** (Progressive Web App): Godot writes `index.manifest.json`, `index.service.worker.js`, `index.offline.html` and the 144, 180 and 512 px icons from `game/web/`. Options: fullscreen, portrait, theme `#10243a`, offline page `game/web/offline.html`. `game/web/` has a `.gdignore`, so Godot doesn't import those files as game assets.
- `tools/web_postexport.py` must run after every export. It:
  - adds the short name, id, scope, description and theme color to the manifest;
  - writes `site/manifest.webmanifest`, the same app seen from the landing page, so *Install* works on `/` as well as `/play/`. Both share the id `/Sinoi-the-fisherman/` and the whole site as scope, so either page installs the same app, which opens into the game. **Never change the id**: a new id makes installed players' app a different app (it's only a name, so it stays the same on the custom domain, where no such folder exists);
  - makes the service worker **network first** (issue #18): the page and every game file are fetched with `cache: 'no-cache'` (a cheap "not modified" when nothing changed), and the saved copy is used only offline (or, for the page, after 4 seconds). One online visit still caches the whole game, and the `/play/` folder URL works offline;
  - loads `index.js` as `index.js?v=<CACHE_VERSION>`, so a new page never runs the browser's in-memory copy of an old script;
  - takes the play page's meta description, the manifest description and the `<noscript>` text from `game/data/credits.json`.
- **Updates:** every export gets a new `CACHE_VERSION` (Godot stamps the time). The first visit after a deploy runs the new game, because pages and game files come from the network first. The new worker takes over at once and drops the old saved copies. Nothing progresses while the app is closed; only the files are cached. In the background (another app, the home screen, the screen off), the game saves, writes the save to the browser's storage at once and suspends its sound; back in front, the sound resumes (`scripts/autoload/lifecycle.gd`, issue #119; `tools/web_postexport.py` exposes Godot's file and audio objects as `window.sinoiGodot` for it). If a deploy lands while the game is open, the title screen shows *New version ready: tap to update*: the page compares the version it's running (`index.js?v=<CACHE_VERSION>`) with the deployed worker's `CACHE_VERSION`, and the tap saves and reloads (issue #107). It never shows on a launch that already runs the newest game.
- **Fake-deploy check:** `python3 tools/check_fresh_deploy.py site` (after the export) serves the site like GitHub Pages, installs the worker in headless Chrome, changes the page, the script and the worker, and checks the first visit picks them up, the saved copies update, offline still works and the landing page isn't controlled by the game's worker. Then it moves the site to another address and checks that a player who comes back to the old one gets the game at the new one. CI runs it on every build; it needs playwright (`pip install --require-hashes -r tools/requirements-ci.txt` installs it and the other tools' packages, pinned, #636) and Chrome.
- The worker's scope is `play/` only: the landing page and `privacy.html` are plain pages. GitHub Pages lets browsers keep any page for up to 10 minutes, which we can't change.
- `site/play/` and `site/manifest.webmanifest` are generated (by CI or locally) and ignored by git.
- The engine download is about 10 MB gzipped; the first load can take a few seconds on phones.

### The website's address

The site is moving from this repository's address on `deovandski.github.io` to **`https://sinoi.husbandoutworld.com/`** (Deovandski, 2026-12-30).

- The address is written once, `links.website` in `game/data/credits.json`. `python3 tools/site_address.py --check` (CI) fails when a file that names it has another one, or the old one.
- GitHub decides where the site is served (repository Settings › Pages › Custom domain), so the website and Android workflows ask it and build with that address (`tools/site_address.py --stamp`, not committed). The same commit works before and after a move. No `CNAME` file: GitHub ignores it for a site published by a workflow.
- **To move the site:** first deploy a build whose offline worker lets a redirect through (`redirect: 'manual'` in `tools/web_postexport.py`, since the pull request of this section), and give players time to visit once: a browser that still has an older worker shows an error at `/play/` on the old address, not the new site. Then set the custom domain, run **Website and web build** again from the Actions tab, and tick **Enforce HTTPS** when GitHub offers it (up to 24 hours). The game needs HTTPS, so it doesn't start at the new address before the certificate is there.
- GitHub sends every visit to the old address on to the same page at the new one.
- **What stays behind:** a browser keeps saves, controls, looks and the language per address. *Export save* before the move and *Import save* after it carry the save over, nothing else. An installed web app has to be installed again.
- **Outside the repository:** the website field on the repository's page, the terms and privacy links in Play Console (below), and the new address in Google Search Console and Bing Webmaster Tools.

### Install app button

- The landing page's **Install app** button is `site/install-app.js` + `site/install-app.css`, ported from Deovandski/Deovandski's `InstallApp.astro` (issue #20). It shows the button only when the browser offers to install the site right now (`beforeinstallprompt`), and otherwise a hint: open the page in Chrome (Android, where links opened from WhatsApp, Instagram or Gmail have no install option), Share → Add to Home Screen (iPhone/iPad), or which browsers can install it. Inside the installed app it says so, with a **Play** button that opens the game, the same as Menu › Play (the app can land on the landing page too; issue #311), and right after installing it shows Play as well.
- It works on the landing page because the site manifest's scope is the whole site (`./`, same id as the game's), so installing from `/` installs the same app that opens into the game.
- It's on the landing page (`#install`) and in Settings › App on every page; both come from `tools/site_parts/install-app.html`.
- Its words live in the page (the button and a hidden strings block), so translating the page translates it. Load `install-app.js` in `<head>` without `defer`, so it catches an early install offer.

### Shared pieces (one source)

- The landing page's support block, every page's header (top bar, gear, Settings dialog) and footer, and the Install app block are rebuilt from one source by `python3 tools/sync_site.py`: the support text and links from `game/data/credits.json` (the same file the game's title screen reads), the game's description (landing page meta description, link preview, hero paragraph, the summary line of `llms.txt`, and `config/description` in `project.godot`) from `credits.json` too, the privacy page's text from `PRIVACY.md`, the rest from `tools/site_parts/`. A new page gets the header and footer by adding empty markers and listing it in `PAGES` with its way back to the site root. The pieces sit between `<!-- one-source:NAME -->` markers; don't edit them in the page. CI fails if they're out of date (`--check`).
- The Tech Specs page (`tech-specs.html`, issue #314) is a piece too: its text and flowcharts come from `tools/site_parts/tech_specs.json`, drawn by `tools/flow_chart.py` (the reusable FlowChart, styled by `site/flow-chart.css`).

### Pages for AI readers and search engines

- `site/llms.txt` (an index in the [llms.txt](https://llmstxt.org/) format) and `site/sitemap.xml` are **hand-written**, except the summary line of `llms.txt`, which `tools/sync_site.py` writes from `credits.json`. Update both when a page is added to `site/` or a doc moves.
- `site/llms-full.txt` is **generated** at deploy time by `tools/build_llms_full.py` from the pages listed in its `PAGES` list (text only: no navigation, scripts or photo viewer). Add new pages to that list. Locally: `python3 tools/build_llms_full.py site` after the web export.
- Every page's head carries `<link rel="canonical">`, `<link rel="alternate" type="text/markdown" href="llms.txt">` and the sitemap link; the Play page gets them from the Web preset's `html/head_include`, and `tools/web_postexport.py` adds its meta description and replaces Godot's bare `<noscript>` line with a description and a link home.
- The site has no `robots.txt` (on `github.io` crawlers only read the domain root's, so it was never of use), so the sitemap has to be submitted by hand: Bing Webmaster Tools and Google Search Console.

### Share this page

- Inside the installed app there's no address bar, so Settings › App has a **Share this page** button (`site/share-page.js` + `.css`, ported from Deovandski/Deovandski's `SharePage.astro`). It opens the device's share sheet with the page's title and full address (query and hash too); with no share sheet it copies the address and says "Link copied. Paste it anywhere.", and if the clipboard is refused it shows the address. Closing the share sheet says nothing. It saves and sends nothing, and shows only in the installed app (`display-mode: standalone`, or iOS's home-screen app). Its words are in `tools/site_parts/share-page.html`, so the translations reach them.

### Header menu

- The main menu is a row of links while they fit, and one "Menu ▾" button (or the current page's name) that drops down every link when they don't: it measures itself (#441), so a narrow window or a long language switches it. It shares one row with the logo and the gear (#453); without JavaScript, phones get the drop-down. The links live in `tools/site_parts/nav.json`; the component is `site/nav-menu.css` + `site/nav-menu.js`. See "Header menu" in CLAUDE.md.

### Loading screen

- Every page starts behind a full-screen cover (Sinoi chewing his Steen under a "Wai’... jus’lax’" bubble) that lifts once the page has laid out and its fonts are in, at most 8 s in all, so visitors never see a half-drawn page. Without JavaScript it never shows; the game at `/play/` keeps Godot's loading screen.
- It's a shared piece (`tools/site_parts/loader.html`, sprite and words in `loader.json`, drawn by `tools/pixel_sprite.py`) with its styles in `site/pixel-loader.css`. See "Loading screen" in CLAUDE.md.

### Settings and Stats for nerds

- The gear (top right) opens Settings (`site/settings.js`): Language (with a "Want a language added?" link to #2), an App row (Install app, and inside the installed app a **Share this page** button, `site/share-page.js`, from `tools/site_parts/share-page.html`) and Stats for nerds, whose **DEBUG** button opens `site/debug/`. The × or Esc closes it, and so does a tap on the backdrop.
- The debug page reads `site/stats.json`, written by `python3 tools/build_stats.py site` after the web export (CI does it; locally run it yourself, or the page says stats.json is missing). See "Stats for nerds" in CLAUDE.md for how to add a line.

### Translations

- The pages are written in English; `python3 tools/i18n.py build site` (CI, after the export) writes a translated copy of every page listed in `PAGES` of `tools/i18n.py` for each language at `site/<lang>/`, from the stores in `i18n/<lang>/`. They aren't committed. Links to the game, styles and files point back at the one copy; links between pages stay inside the language.
- Each translated page gets the language's `<html lang>` and direction (Arabic runs right to left), the AI-translation banner with a link back to English, its own canonical address and `hreflang` links. A language under 90% for a page is built but marked `noindex`; one with nothing translated isn't built.
- The English pages carry the same `hreflang` links and a `<meta name="site-langs">` list, written by `python3 tools/sync_site.py` from the stores. `site/lang.js` reads that list to open the visitor's language on a first visit.
- The game: `python3 tools/game_pot.py` writes `game/i18n/messages.pot` from every `tr()` string and the shown data. `python3 tools/game_i18n.py build` keeps the fourteen `game/i18n/<lang>.po` files in step with it (issue #212); Godot loads them from `[internationalization]` in `project.godot`. The `Languages` autoload sets the language from Settings (or the device) and puts the Noto fallback fonts in `game/assets/fonts/` behind the default font, the current language's first; `python3 tools/game_fonts.py` cuts those fonts down to each script's common characters and any others the translations use (about 4.3 MB in all; #407: a fixed set, so new translations seldom change the fonts, and the same characters always give the same file). The `.po` files and `messages.pot` are sorted by the English text, and the `.po` files leave out the `#: scripts/…` lines, so two PRs adding strings rarely touch the same lines (#407).
- How to translate, and the rules: "Translations" in CLAUDE.md.

### Testing the PWA

- Chrome DevTools > Application > Manifest at `/` and at `/play/`: no installability errors, and the same *Computed App ID*.
- Load `/play/` once online, then turn the connection off (DevTools > Network > Offline) and reload: the game must start.
- Install it (browser menu > *Install app* / *Add to Home screen*) and check the fight-box touch test with two fingers.

## Version numbers

The version is MAJOR.MINOR.PATCH (0.2.41). People set MAJOR.MINOR in `game/project.godot` (`config/version`) and `game/export_presets.cfg` (`version/name`). The PATCH is never stored. `tools/version.py` counts the pull requests merged into main since MAJOR.MINOR last changed, and CI stamps the result into each build before exporting it. That covers the title screen, the debug page's `stats.json`, and the APK's version name and version code (MAJOR × 1,000,000 + MINOR × 10,000 + PATCH, so it always grows). Raising MAJOR or MINOR starts the count again at 0. A PR's build shows the number it would get, with `-pr`. CI needs the full git history for this (`fetch-depth: 0`). `python3 tools/version.py --check` fails if a patch number is ever written into the repo.

## What CI builds, and when

| When | What | Workflow |
| --- | --- | --- |
| A pull request | Every test, and the website with the web game | `pages.yml` |
| A push to `main` | The same, then the website is deployed | `pages.yml` |
| A push to `main` that changes the game | The tests again, counting the lines they run, for the game coverage badge. Nothing waits for it | `game-coverage.yml` |
| 3:39 AM in Chicago, if `main` has moved since the last ones | The Android and Steam Deck debug builds | `nightly.yml`, which runs `android.yml` and `steam-deck.yml` |

- **An Android or Steam Deck build right now,** of any branch: Actions > *Android debug build* or *Steam Deck debug build* > Run workflow. Do it for a pull request that changes `android/`, the export presets or the Godot version: its own checks don't build either one.
- **"Has moved"** means `main` is at another commit than the last nightly run that went well. A night that failed doesn't count, so the next one tries again.
- **3:39 is when GitHub is asked.** It starts scheduled runs when it has room: this repository's have started seven to eleven hours late (December 2026). *Run workflow* on the nightly one doesn't wait.
- **The tests** run on four machines, each playing one test per core (`tools/run_tests.py`; its parts are evened out by the seconds in `game/tests/suite.json`). The website and the web game are built next to them, and `main` deploys only when everything passed.
- **The tests badge** at the top of `README.md` is drawn again after each push to `main`, by the `badge` job of `pages.yml` with [Repo-Badges](https://github.com/Deovandski/Repo-Badges). It counts the runs (a test played in 15 languages is 15), from the files `run_tests.py --junit` writes, and keeps the picture on a branch of its own, `badges`. The group badge in front of it names the Claude project that looks after this repository (`group` in the same job).
- **The game coverage badge** says how much of the game's own code (`game/scripts/`) the tests run. Godot has no way of its own to measure that, so `python3 tools/run_tests.py --coverage game.lcov` plays every test on a copy of the game in which each line notes that it was reached (`tools/gd_coverage.py`).
  - **What counts:** every statement inside a function. A script's own variables, `func`, `else:` and `elif …:` lines and a match's patterns don't, because there's no spot in them to note anything. A script no test opens counts as 0%.
  - **What it means:** the line ran during a test. It doesn't mean that a test checked what it did, and code for the browser or a phone never runs there. The number can move a little by itself, since some tests play with real chance.
  - **Where:** `game-coverage.yml`, on its own so that the website never waits for it. Each run's summary lists every script, the least covered first. Its picture is on the branch `badges-game`, because Repo-Badges draws one coverage badge a branch. To see which lines of a script count: `python3 tools/gd_coverage.py --lines game/scripts/map/travel.gd`.
- **The python coverage badge** says how much of the Python in `tools/` runs in CI's "Shared site pieces" step: `tools/test_city_views.py`, `tools/test_gd_coverage.py` and every `--check` there. A tool that none of them runs counts as 0%, and `mock_art.py`, which draws the placeholder art, is nearly half of all the lines. It says nothing about the game, which has its own badge. What counts is in `tools/coverage.ini`, and each run of `pages.yml` lists every tool's share. To measure one check on your computer: `mkdir -p build/coverage`, then `COVERAGE_PROCESS_START=$PWD/tools/coverage.ini python3 tools/sync_site.py --check`, then `python3 -m coverage combine --rcfile=tools/coverage.ini` and the same with `report`.

## What the builds trust

Nothing the website or the game does reaches another site by itself, and CI only runs tools it can check. These checks keep that true (the outside-contacts review of 2026-12-06):

- **Godot:** `python3 tools/get_godot.py` downloads the editor and the export templates from Godot's GitHub releases and installs a file only when its SHA-512 matches the line for it in `tools/godot.sha512`. A swapped, damaged or cut-off download stops the build and is deleted. Every workflow that runs Godot uses it, and they cache what it installed under a key made from that file. The file is also the one place the Godot version is written (the stats page reads it from there). To change the version: `python3 tools/get_godot.py --pin 4.7.3-stable`, compare the new lines with the release's `SHA512-SUMS.txt` on GitHub, and commit the change. `sha512sum --check tools/godot.sha512` checks files you downloaded yourself.
- **GitHub Actions:** every `uses:` in `.github/workflows/` names a commit, with the release in a comment (`actions/checkout@3d3c… # v7.0.1`). A tag like `@v7` can be moved to other code; a commit can't. The one exception is Deovandski's own `Deovandski/Repo-Badges@main` (`OWN` in `pin_actions.py`), which draws the README's badge. `python3 tools/pin_actions.py --write` pins a newly added action, `--update` (with `--write`) moves them all to the newest release of the same major version, and CI runs `--check`. Dependabot does the updating once a month.
- **Python packages:** what CI installs is in `tools/requirements-ci.txt`, every version with its hashes, and `pip` refuses a file that doesn't match. Dependabot updates it once a month, and right away for a security fix. By hand: the command at the top of `tools/requirements-ci.in`.
- **Dependabot** (`.github/dependabot.yml`) follows [the security standard](https://github.com/Deovandski/Deovandski-repo-template/blob/main/docs/SECURITY-STANDARD.md) of all Deovandski's repositories. It doesn't know Godot, and the Gradle files move with Godot's build template, so those two are updated by hand.
- **Gradle (the Android app, #215):** the plugin (`android/sinoi-share/`) and Godot's build template use Gradle 8.11.1 through Gradle's own wrapper jar (its SHA-256 from gradle.org's release checksums, checked by `tools/android_build.py`), and the Gradle download is pinned with `distributionSha256Sum`. Every library and Gradle plugin they fetch from Google's and Maven Central's repositories is checked against `android/sinoi-share/gradle/verification-metadata.xml` and `android/godot-build/verification-metadata.xml` (Gradle's dependency verification): a library that isn't listed, or doesn't match, stops the build. Those checksums were written by Gradle from the first download (`--write-verification-metadata sha256`; `python3 tools/android_build.py --write-verification` for the template's) and are kept from then on. After a Godot or Gradle upgrade, write them again and read the diff before committing it. The Android SDK comes from Google's `sdkmanager`, which checks each package against Google's own list.
- **Outside contacts:** `python3 tools/check_outbound.py --config tools/outbound.json` lists every file the pages load from another site (none), every network request and link-opening call in `site/` and `game/scripts/`, and every outside site a link goes to. With `--check` (CI) it fails on anything not agreed in `tools/outbound.json`: a file loaded from another site, a link to a site that isn't listed there and named in `PRIVACY.md`, or a file whose number of requests or link-opening calls changed. It reads the source, not the exported engine in `site/play/`.

## Google Play achievements (later)

The achievements (`game/data/achievements.json`, issue #136) already unlock in the game. To send them to Google Play Games as well:
1. In Google Play Console, create each achievement with the same name and description. Make the ones with a goal over 1 **incremental**, with that many steps. Use the same points (all of Play's 1,000: a new achievement's points come from another's). Mark the ones with `"hidden": true` as **Hidden**, the rest as **Revealed**. The translations are already in `game/i18n/<lang>.po`, for Play's localized names and descriptions.
2. Copy each achievement ID that Play gives into its `play_games_id` in `achievements.json`.
3. Add a Play Games Services plugin for Godot 4 to the Android export. `game/scripts/achievements/play_games.gd` finds the plugin by its engine singleton, then unlocks achievements (or sets their steps) as they happen.

The web build and phones without Play keep working as they do now.

**Icons and the import zip (#517).** `python3 tools/achievement_store.py` (needs Godot; `--godot <path>` if it isn't on your PATH) writes `build/store/achievements/`, which CI also keeps as the **achievements-for-the-stores** artifact of every Android build:
- `play-achievements.zip`: Play Console › Play Games Services › Achievements › Import. It holds the three CSVs Play reads (names, descriptions, points, incremental steps, hidden or revealed, and the 14 translations from `game/i18n/*.po`) and a 512 x 512 medal for each achievement.
- `game-center/<id>.png`: 1024 x 1024, RGB, 72 ppi, for each achievement in App Store Connect (Game Center), if the game goes to iPhone.
- `READ-ME.txt`: Play's CSVs allow no commas, so the few descriptions with one are left blank in the zip and listed here, to type into Play Console by hand.

The medals are the game's own (`game/scripts/achievements/medals.gd`), drawn by `game/tests/store_medals.gd`: nothing is drawn twice. `--sheet` also redraws `docs/art/mock/achievements.png` for the illustrator.

## Android debug build (test phones)

The app is built with Gradle so it can carry the game's own Android plugin, the phone's share sheet (#215; `android/sinoi-share/`, a few lines of Java). Before the first export, and after a Godot upgrade:

```
python3 tools/get_godot.py --templates android    # the export templates, checked
python3 tools/android_build.py                    # builds the plugin, installs Godot's build template into game/android/
```

`android_build.py` builds `sinoi-share.aar` into `game/addons/sinoi_share/bin/` (the export plugin there adds it to the app) and installs Godot's Android build template from the checked export templates, with its Gradle pinned like the plugin's (see "What the builds trust"). Without the AAR the app still builds, and its Share button saves the picture or copies the link instead. Both folders are ignored by git.

Godot creates a debug keystore automatically the first time you export. With a phone in developer mode and USB debugging on:

- One click: the Android button in the editor's top-right toolbar builds and installs on the connected phone.
- Command line: `godot --headless --path game --export-debug "Android" ../build/android/sinoi-debug.apk`, then `adb install -r build/android/sinoi-debug.apk`.
- From CI: Actions > *Nightly Android and Steam Deck builds* > the latest run that built > Artifacts > `sinoi-the-fisherman-debug-apk`. Unzip and install with `adb install -r`.

Debug builds can't be uploaded to Google Play.

## Steam Deck debug build (Linux)

A Linux build for testing on a Steam Deck (#522; the Steam release itself is #518). Built every night that `main` has moved: Actions > *Nightly Android and Steam Deck builds* > the latest run that built > Artifacts > `sinoi-the-fisherman-steam-deck-debug`. How to put it on a Deck: [STEAM-DECK.md](STEAM-DECK.md).

- By hand: `python3 tools/get_godot.py --templates linux`, then `godot --headless --path game --export-debug "Linux" ../build/linux/sinoi-the-fisherman.x86_64`. One file, with the game packed inside (`embed_pck`).
- Only the official templates from the pinned download: builds made from self-built or dev templates can fail on the Deck. The pack is never encrypted, since encrypted packs have failed under Steam's Linux runtime.
- Nothing in it talks to Steam yet. GodotSteam, Steam Input and the store come with #518.

## Android release build (Google Play)

Release signing happens **only on the maintainer's machine**. The release keystore and its passwords must never be committed or added to CI unless as encrypted GitHub secrets, decided deliberately.

1. Create the release keystore once and back it up in two offline places plus a password manager (losing it blocks future updates):
   ```
   keytool -genkeypair -v -keystore ~/keys/sinoi-release.keystore -alias sinoi -keyalg RSA -keysize 2048 -validity 10000
   ```
2. Run `python3 tools/android_build.py` (the preset already uses the **Gradle build**; don't use Project > Install Android Build Template, which installs it without the pinned Gradle), and set the export format to **AAB**. The installed `game/android/` folder is ignored by git.
3. Provide the keystore through environment variables (preferred) instead of typing it into the preset:
   ```
   export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=~/keys/sinoi-release.keystore
   export GODOT_ANDROID_KEYSTORE_RELEASE_USER=sinoi
   export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=...
   godot --headless --path game --export-release "Android" ../build/android/sinoi.aab
   ```
   If you enter them in the editor instead, Godot stores them in `game/.godot/export_credentials.cfg`, which is ignored by git. Check `git status` before committing anyway.
4. Google Play requires new apps and updates to target **Android 16 (API 36)** since August 31, 2026; Godot 4.7's template targets API 36. The requirement rises every August.

## Trader status (Google Play)

The game goes on Google Play from a new organization account for Wizard Deo Solutions, LLC, declared as a trader, and not from the account in Deovandski's own name (Deovandski, 2026-12-25; [Google's rules](https://support.google.com/googleplay/android-developer/answer/17594752)). A new account declares trader status when it's created. Then the game needs its own steps, when it's added to Play Console:

1. **The account:** an organization account needs a D-U-N-S number (free from Dun & Bradstreet, but it can take up to 30 days), a website, and a developer email that isn't a personal or generic address ([what Google asks for](https://support.google.com/googleplay/android-developer/answer/13628312)). Its legal name and address come from the Google payments profile and must match the Dun & Bradstreet record. The company named in `TERMS.md` and `PRIVACY.md` is the one on the account.
2. **Trader status for the game:** Play Console › the game › Monitor and improve › Policy and programs › App content. Confirm it, certify that the game follows the law, and give the terms link: `https://sinoi.husbandoutworld.com/terms.html`.
3. **Privacy policy link**, on the same App content page: `https://sinoi.husbandoutworld.com/privacy.html`. Google also wants it inside the app: Settings › About.

From March 1, 2027 Google shows the account's address and phone number on the game's page. They live in Play Console only: never write them in this repository, the website or the game.

## Package name

The Android package name is `com.deovandski.sinoithefisherman` (in `game/export_presets.cfg`). It becomes permanent once the app is uploaded to Google Play, so confirm it before the first upload.
