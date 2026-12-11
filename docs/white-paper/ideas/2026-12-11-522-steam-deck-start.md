# #522: steam-deck-start

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-11 | Say on the website that Steam is planned alongside the Android and iPhone apps | Deovandski | Kept | Deo: "write on the website that we will target steam alongside iPhones and android apps" | `site/index.html` (hero, the "Android, iPhone and Steam" card) |
| 2026-12-11 | Play on a Steam Deck today: the web version in Chrome, added as a non-Steam game, full screen with `--kiosk` | Deovandski (play it in the browser first), Claude (the steps) | Kept | Nothing to build: the game is touch first and the Deck has a touchscreen *(inferred)* | `docs/STEAM-DECK.md`, the site's Steam Deck card |
| 2026-12-11 | A Linux debug build in CI, from the pinned official templates, one file with the pack inside | Deovandski ("then we can get a debug build in to test"), Claude | Kept | Official templates and no encryption avoid the failures Godot users reported on the Deck; one file is easiest to copy over *(inferred)* | `.github/workflows/steam-deck.yml`, `docs/BUILDING.md` |
