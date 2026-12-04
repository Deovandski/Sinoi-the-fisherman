# #230: Website screenshots by version, Install front and center, night music

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-04 | New screenshots on the website under "Version 0.3.x", and the old ones kept in a History section under "Version 0.2.x" | Deo (#230) | Done | Deo: "for the existing ones, can you have a history section and have that under version 0.2.x" | `site/index.html`, `tools/site_screens.py` |
| 2026-12-04 | Each version's screenshots live in their own folder (site/img/screens/<MAJOR.MINOR>/), taken by tools/site_screens.py from the project's version | Claude (#230) | Done | Older versions stay as they were, with no renaming at each bump *(inferred)* | `tools/site_screens.py` |
| 2026-12-04 | The Install app block front and center in the hero, under Play (the same block as in Install and Settings) | Deo (#230) | Done | Deo: "have the install button right front and center on the website" | `site/index.html`, `tools/sync_site.py` (a piece can now sit in two places on a page) |
| 2026-12-04 | A night track plays on the home page at 30% volume, by itself where the browser allows, else from the first tap or key; a button turns it off and that's remembered | Deo (#230) | Done | Deo: "add on the website at 30% volume one of the night bossa nova game sounds to automatically play". Browsers block sound until a visitor interacts, so the first tap starts it *(inferred)* | `site/site-music.js`, `PRIVACY.md` |
| 2026-12-04 | The track is Sincera, made small (64 kbps AAC, 1.3 MB) by tools/site_music.py from the game's file | Claude (#230) | Done | Sincera is one of the three night tracks; which one is a bossa nova is Deo's call. **Why: ask Deo** (Sincera, Sincera Too or Sway do Banjo?) | `tools/site_music.py` |
