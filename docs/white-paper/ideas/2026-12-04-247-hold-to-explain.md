# #247: Hold to explain, and the market's ? box

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-04 | Press and hold anything to get a dialog that explains it, in simple, straightforward language | Deovandski (#247) | Done | Deo asked for it, with the loan shark card on the map as the example: players need to know what things are without a wall of text on screen *(inferred)* | [10 main loop](../10-main-loop.md) |
| 2026-12-04 | A ? box on the market: drag something into it for its stats; a rod or tackle is compared with the one Sinoi carries | Deovandski (#247) | Done | Deo's idea, so choosing gear is easy | `scripts/market_screen.gd`, `scripts/ui/explainers.gd` |
| 2026-12-04 | A hold never does the tap's action, and a finger that moves is scrolling, not holding | Claude (#247) | Done | A player who holds to learn must not buy, sleep or travel by accident *(inferred)* | `scripts/ui/explain.gd` |
| 2026-12-04 | Holding a piece on the counter explains it too, so the ? box isn't the only way | Claude (#247) | Done | Same gesture everywhere: hold means "what is this?" *(inferred)* | `scripts/backpack/backpack_view.gd` |
| 2026-12-04 | A fish's dialog shows its lore line, not its fight description | Claude (#247) | Done | The fight descriptions were written for the test screens ("Placeholder fight…"); the lore line is a hook for players, as CLAUDE.md asks *(inferred)* | `scripts/ui/explainers.gd` |
| 2026-12-04 | Tackle is compared as totals: what his tackle adds up to now and with it | Claude (#247) | Done | Tackle doesn't replace anything, so there's no single "yours" to compare with *(inferred)* | `scripts/ui/explainers.gd` |
| 2026-12-04 | The loan sharks' card opens its note on letting go instead of on touch | Claude (#247) | Done | So a hold can explain the card without the note also opening *(inferred)* | `scripts/ui/danger_bar.gd` |
