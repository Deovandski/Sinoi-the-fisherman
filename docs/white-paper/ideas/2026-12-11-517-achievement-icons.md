# #517: achievement-icons

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-11 | A round 32 x 32 pixel medal per achievement, for the game and both stores | Deovandski asked for icons for the game, Google Play and iPhone; Claude proposed the medal | Kept | Both stores cut achievement pictures to a circle, and 32 px grows by whole numbers to Play's 512 and Game Center's 1024, so the pixel art stays crisp *(inferred)* | `scripts/achievements/medals.gd`, ch. 10 › Achievements |
| 2026-12-11 | The rim is the points tier, in the series' balls (Pearl, Amethyst, Aquamarine, Sapphire) plus gold for 40 | Claude | Kept | Deo picked it over one rim for all and a rim by kind. The balls are already the game's money and gear tiers, so players read them at a glance *(inferred)*; there are only four balls, so the fifth tier is gold | `TIERS` in `medals.gd` |
| 2026-12-11 | The middle reuses art the game already has (fish, junk, gear, balls, map icons, weather, seasons) | Claude | Kept | Deo picked it over briefing MorningSaph straight away: every medal works today, and each one gets her art as it arrives. She can still draw whole medals later | `"icon"` in `achievements.json` |
| 2026-12-11 | The medal at 32 px in the Achievements list | Claude | Kept | Deo picked it over a small 16 px badge, which would need a second drawing of each | `achievements_screen.gd` |
| 2026-12-11 | The store package (512 and 1024 PNGs, Play's import CSVs in 14 languages) built by CI | Claude | Kept | Deo picked it now rather than later; made from the same code, never committed. Play's CSVs allow no commas, so the few descriptions with one are listed to type by hand | `tools/achievement_store.py`, `docs/BUILDING.md` |
