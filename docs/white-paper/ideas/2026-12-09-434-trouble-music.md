# #434: Trouble music: Dies Irie

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-09 | A new music group, `trouble`, for every screen tied to Itanema and every ending, played by Deo's "Dies Irie" | Deovandski (#434: "Music for when Itanema is threatened ... It is a heavy departure from the rest of the game but that's the whole point") | Done | Deo's call: the threat to Itanema should feel different from the rest of the game | `game/data/music.json`, [10 main loop](../10-main-loop.md) |
| 2026-12-09 | The screens: the threat and the taking (`itanema.gd`), the loan sharks' screen only while they threaten her, game over and the good ending | Claude (#434) | Testing | "All screens tied to Itanema": the shark screen is about the loans most days, so it joins only while she's threatened; "all ending screens" includes the good ending, which played the main menu music *(inferred)* | `itanema.gd`, `shark_screen.gd`, `game_over.gd`, `good_ending.gd` |
| 2026-12-09 | `trouble`, like the main menu, plays only its own tracks, never the `any` ones | Claude (#434) | Done | A cheerful track in the middle of the threat would undo the "heavy departure" *(inferred)* | `MusicCatalog.OWN_ONLY` |
