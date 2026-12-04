# #45: Rods, reels and tackle

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-04 | Rods in 3 weights (which fish they land) x 4 balls (price and easier fights), reels, tackle, all taking backpack room | Deo (#45) | Done | Deo: "not every Rod can catch every fish… the rod basically act as a way to decrease the difficulty"; tackle "gives extra benefits like extra currency, fish quality, rarity"; space "more challenging over time" | `game/data/gear.json`, chapter 02 |
| 2026-12-04 | What's in the backpack is what Sinoi fishes with: no separate gear menu or save field | Claude (#45) | Done | One source for what he carries, and the space trade-off is right there in the grid, like Dredge *(inferred)* | `scripts/backpack/gear.gd` |
| 2026-12-04 | A fish too heavy for the rod snaps the line: shown, no energy spent, never twice in a row | Claude (#45) | Done | Shows the wall and what to buy without punishing a new player's first trips; **Why: ask Deo** whether it should cost the energy bar | `scripts/trip_screen.gd` |
| 2026-12-04 | The first backpack grows from 6 x 4 to 7 x 4 | Claude (#45) | Done | Deo sized it to hold exactly 4 Sanbi; with the starter rod in it, it would hold 3 *(inferred)* | `data/backpack.json`, chapter 08 |
| 2026-12-04 | Magatum is a medium fish (needs a medium rod) | Claude (#45) | Done | A tuna is heavy, but it's an early Sanbi fish worth little, so a 100-pearl medium rod opens it *(inferred)* | `data/fish.json` |
| 2026-12-04 | Gear is never sold, bartered, given away or thrown back; a new rod or reel replaces the old one | Claude (#45) | Done | Keeps "one rod" simple and stops gear vanishing by accident *(inferred)* | `scripts/backpack/gear.gd`, `backpack_view.gd` |
| 2026-12-04 | Bait (which fish bite, how fast) | Deo (2026-11-08, chapter 02) | Later | Not part of #45's checklist; tackle came first | chapter 02 |
