# #234: The History page's screenshots, from the builds Deo chose

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-04 | 0.2.x's screenshots come from the game as of #124 (c34bf38): home, webcomic intro, world map, a fight, market, Forway embassy, loan shark, journal | Deo (#234) | Done | Deo: "0.2.x screenshots are still wrong. Use the code from PR #124" | `site/img/screens/0.2/`, `tools/history_screens/pr124.gd` |
| 2026-12-04 | 0.1.x's screenshots come from the game as of #40 (95f5e05): home, fish test, fight box modes, journal (all the screens it had) | Deo (#234) | Done | Deo: "For 0.1.x use pr #40" | `site/img/screens/0.1/`, `tools/history_screens/pr40.gd` |
| 2026-12-04 | The History page says which pull request each finished version's pictures come from, with a link to it | Claude (#234) | Done | The pictures come from one build, not from the end of the version, so the page says which *(inferred)* | `tools/sync_site.py`, `tools/site_parts/history.json` (`shots`) |
| 2026-12-04 | The capture scripts are kept in the repo, with tools/history_screens.py to run one in a checkout of its commit | Deo (#234) | Done | Deo: "save the capture scripts on the repo and such so that we can use it later too" | `tools/history_screens.py`, `tools/history_screens/` |
| 2026-12-04 | Every MAJOR.MINOR bump (like 0.4) comes with the History page work: close the old version, freeze its screenshots with a saved script, add the new one | Deo (#234) | Done | Deo: "whenever I ask for a 0.x upgrade, like when I tell you later on to upgrade to 0.4, to also do the same history writing you're doing now" | CLAUDE.md, "History page" |
