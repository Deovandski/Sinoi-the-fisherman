# Sinoi the Fisherman

[![Group](https://raw.githubusercontent.com/Deovandski/Sinoi-the-fisherman/badges/group.svg)](https://github.com/Deovandski/Repo-Badges#who-uses-it) [![Tests](https://raw.githubusercontent.com/Deovandski/Sinoi-the-fisherman/badges/tests.svg)](https://github.com/Deovandski/Sinoi-the-fisherman/actions/workflows/pages.yml) [![Game coverage](https://raw.githubusercontent.com/Deovandski/Sinoi-the-fisherman/badges-game/coverage.svg)](https://github.com/Deovandski/Sinoi-the-fisherman/actions/workflows/game-coverage.yml) [![Python coverage](https://raw.githubusercontent.com/Deovandski/Sinoi-the-fisherman/badges/coverage.svg)](https://github.com/Deovandski/Sinoi-the-fisherman/actions/workflows/pages.yml)

An active, touch-first pixel-art fishing game set in the world of the [#HusbandOutWorld](https://github.com/Deovandski/HusbandOutWorld) series. Free, no ads, no in-app purchases, and open source.

**Website and browser version:** https://sinoi.husbandoutworld.com/ · **Status:** active development, release planned for Q2 2027

> **Made for touch screens.** The game is designed first for Android phones and tablets, and later fights need up to two fingers at once. A mouse plays one finger, and in a two-finger game the CPU plays the second. Controllers and the keyboard work too, for the Steam release to come (#520).

## What the game is

- **Short, full-attention sessions.** Play for a few minutes, then put it down. No idle progress, no timers, no gacha: every catch is earned by playing.
- **The fight box.** Fish are fought on a small trackpad-like box: follow the fish and its wake, tap on cue, shake, spin to reel, and later use two fingers (index and middle). The finger rests just under the box and plays a little above itself (a 40 px gap), so it never hides the fish. Inspired by Stardew Valley's fishing and by rhythm games such as osu!.
- **Bait and tackle.** Like Stardew Valley, the right bait decides what bites and the right tackle is how you beat the hardest fish. Timing-forgiveness settings exist for accessibility, not as the way to win.
- **The world of Vraki.** Regions, fish and hazards from canon lore: the docks of Sanbi, the man-eating Fihi of Lukewarm Lake, the Ptaina of the deep and the legendary True Sanbi King. Lore summaries live in the [Vraki West March Campaign](https://github.com/Deovandski/Vraki-West-March-Campaign-D-D).
- **One Godot project, every build.** Godot 4.7 exports the Android app and the browser version on the website. The iPhone app and a Steam release for the Steam Deck will come from the same project (#518); a Linux debug build for testing on a Deck is already made ([docs/STEAM-DECK.md](docs/STEAM-DECK.md)).

## What's in this build

The current build is in active development; it started as a shell that proves the pipeline:

- a **fish test**: pick any fish in the game from a drop-down and fight it. Each fish fights in one or more **sections** (a segmented meter); each section is a fight-box mode with its own difficulty range. Strong sections give the next a head start, and a catch streak earns better quality, bigger fish and bonus pearls, all saved (see [chapter 06](docs/white-paper/06-fish-fights.md));
- a **fight-box playground** with seven modes to try and rank (Slide Guide, Wake Trail, Shake, Tap Tempo, Reel Spin, Beat Notes, Twin Drift), picked from a drop-down at the top. A **difficulty slider** (0 easy to 10 hard) sets how hard each mode plays. Each plays in the one fight box, with a catch meter, results kept in the save, and a **Copy** button that puts your results on the clipboard to send back (see [chapter 04](docs/white-paper/04-fight-box-modes.md));
- a **journal** of every fish caught: how many, best quality, the biggest catch, the average payoff in balls, the first catch date, the region and a short lore teaser that links to [husbandoutworld.com](https://husbandoutworld.com/);
- **JSON save export and import** on the web (download / file picker) and on Android (system file picker, with a clipboard fallback);
- automatic local saving (browser storage on the web, private app storage on Android);
- **install as an app** from the browser (a PWA): it opens straight into the game, works with no signal after the first load, and offers an in-game button when a new version is ready.

## Repository layout

```
game/                 Godot 4.7 project (GDScript)
  scenes/             scenes (.tscn)
  assets/             placeholder art, the illustrator's art (illustrations/), music, sounds and fonts
  data/               data files (fight_modes.json: fight-box modes and tuning; fish.json: every fish, its sections, region and lore; balls.json: the currency)
  scripts/            game scripts; scripts/autoload/save_manager.gd handles saves,
                      scripts/fight/ holds the fight-box modes
  i18n/               the game's translations (messages.pot and one .po per language)
  tests/              headless tests, run in CI
android/              the app's own Android plugin (the share sheet) and the Gradle checksums
i18n/                 the website's translations (the rules and glossaries are the Vraki Atlas's: https://atlas.husbandoutworld.com/translations/)
site/                 the website (GitHub Pages); CI exports the game into site/play/ (installable app)
  google0c08003a2b869d98.html  Google Search Console verification: never remove or edit it
docs/
  white-paper/        research and design direction (the white paper in progress)
  art/                illustrator brief and workflow: sprite sizes, animation, Godot export rules
  BUILDING.md         how to build, test and sign the web and Android versions
  STEAM-DECK.md       how to play the test versions on a Steam Deck
  SAVE_FORMAT.md      the JSON save format
tools/                web_postexport.py: finishes the PWA export (manifest, network-first offline worker);
                      check_fresh_deploy.py: fake-deploy test; sync_site.py: shared site pieces from one source
.github/workflows/    web build + Pages deploy, nightly Android and Steam Deck (Linux) debug builds
```

## Build and run

You need [Godot 4.7](https://godotengine.org) (standard build, not .NET).

- **Run:** open `game/project.godot` in Godot and press F5.
- **Test:** `python3 tools/run_tests.py` (all of them, side by side), or one alone: `godot --headless --path game -s res://tests/test_save_manager.gd`
- **Web build:** `mkdir -p site/play && godot --headless --path game --export-release "Web" ../site/play/index.html && python3 tools/web_postexport.py site/play`, then serve `site/` with any static server.
- **Android:** see [docs/BUILDING.md](docs/BUILDING.md) for the Android SDK, JDK 17 and signing setup. A debug APK is also built every night that `main` has moved (Actions tab > *Nightly Android and Steam Deck builds* > the latest run that built > Artifacts).
- **Steam Deck:** play the web version in Chrome, or copy the Linux debug build onto the Deck (Actions > *Nightly Android and Steam Deck builds* > the latest run that built > Artifacts). Steps in [docs/STEAM-DECK.md](docs/STEAM-DECK.md).

### Google Search Console file

`site/google0c08003a2b869d98.html` proves to Google Search Console that this site is ours. **Never remove, rename or edit it.** Google re-checks it, and if it's gone the site stops being verified. CI fails the deploy if it's missing.

## Documentation

- [White paper (in progress)](docs/white-paper/README.md): market research, lore mapping, the fight box, bait and tackle, plan and roles.
- [Illustrator brief](docs/art/illustrator-brief.md): what to draw, at what size, and how to deliver it to Godot.
- [Building](docs/BUILDING.md) · [Save format](docs/SAVE_FORMAT.md) · [Contributing](CONTRIBUTING.md)

## Who makes it

Directed by Deovandski Skibinski Junior, author of #HusbandOutWorld and CEO/Founder of Wizard Deo Solutions, as technical architect. The code and docs are built with Claude agents under his direction ([AI disclosure](AI-DISCLOSURE.md)); final art is by the project's illustrator.

## Support

Brought to you by Deovandski, author of the #HusbandOutWorld series and CEO/Founder of Wizard Deo Solutions. Have fun! If you want to support me, buy the [eBooks on Amazon](https://www.amazon.com/dp/B0BT5XM4QC), or host a [West March D&D campaign](https://github.com/Deovandski/Vraki-West-March-Campaign-D-D) using the World Lore.

## License

- Game code: [MIT](LICENSE).
- Docs and original game content (art, fish designs, writing): CC BY-NC-SA 4.0, the same license as the #HusbandOutWorld source files. See [LICENSE](LICENSE) for what isn't covered, trademarks and permissions.
- [Privacy](PRIVACY.md) · [Terms](TERMS.md) · [Security](SECURITY.md)
