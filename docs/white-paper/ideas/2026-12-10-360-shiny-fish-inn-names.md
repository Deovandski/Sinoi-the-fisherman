# #360: Shiny fish from Fost Run, and the World Lore's places to sleep

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-06 | Fish in Fost Run have a shinier version, for the looks only | Deovandski (World Lore Q&A › World Map W4) | Done | Deo: "It's just a shinier texture but does not affect texture or meat. Some merchants and people like it more purely for the looks" | [10](../10-main-loop.md), `FishCatalog.shiny()` |
| 2026-12-10 | 1 in 4 fish there is shiny | Claude asked, Deovandski picked (#360) | Done | His pick over 1 in 10 and every fish | `waters.json` › `shiny` |
| 2026-12-10 | Some markets pay more for a shiny fish; the rest pay the usual price | Claude asked, Deovandski picked (#360) | Done | His pick over every market a bit more, or looks only | `markets.json` › `shiny` |
| 2026-12-10 | Forway and Waterfall pay double | Claude (#360) | Replaced | Claude's first pick from City.md (Forway's Fashion Show, Waterfall's tourists); Deovandski set the markets himself the same day | — |
| 2026-12-10 | Forway and Gandew pay double, Freeish 1.5 times | Deovandski (#360) | Done | His call | `markets.json` › `shiny` |
| 2026-12-10 | Cruros dislike shiny fish, preferring Hash: a shiny one counts a quarter at the barter | Deovandski (#360); the quarter is Claude's | Done | Deo: "Cruro dislike the shiny fish, preferring hash"; a quarter is less than a Hash fish's half *(inferred)* | `barter.json` › `shiny_counts` |
| 2026-12-10 | The shine is drawn in code: lighter colours and a sparkle | Claude (#360) | Done | Like the legend's crown, so every fish has it with no new art, the illustrator's too *(inferred)* | `FishCatalog._shined()` |
| 2026-12-10 | The journal counts the shiny ones per fish | Claude (#360) | Done | Collectors want to know which they have *(inferred)* | `journal_screen.gd` |
| 2026-12-10 | Every town's places to sleep come from the World Lore, and only the tiers it gives | Deovandski (HusbandOutWorld#176, Places to Sleep), Claude (#360) | Done | Deo settled the names and tiers; a sapphire inn in a town without one would be invented lore *(inferred)* | `inns.json` › `names`, `Inn.tiers_at()` |
| 2026-12-10 | Inns show their own name, with the level by it | Deovandski (#360) | Done | Deo: "Put up the names for them in game instead of the name. Have the inn level by the name" | `inn_screen.gd`, `journey_screen.gd`, `bedtime.gd` |
| 2026-12-10 | Fewer inns where the lore has fewer | Deovandski (#360) | Done | Deo: "Keep it in sync with lore. Less ins is not an issue." | `Inn.tiers_at()` |
| 2026-12-10 | The nine named road inns stand at the circle nearest their map point | Claude asked, Deovandski picked (#360) | Done | He picked "towns and main-road inns" | `inns.json` › `road` › `names` |
