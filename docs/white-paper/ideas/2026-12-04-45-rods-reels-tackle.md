# #45: Rods, reels and tackle

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-04 | Rods in 3 weights (which fish they land) x 4 balls (price and easier fights), reels, tackle, all taking backpack room | Deo (#45) | Done | Deo: "not every Rod can catch every fish… the rod basically act as a way to decrease the difficulty"; tackle "gives extra benefits like extra currency, fish quality, rarity"; space "more challenging over time" | `game/data/gear.json`, chapter 02 |
| 2026-12-04 | What's in the backpack is what Sinoi fishes with: no separate gear menu or save field | Claude (#45) | Done | One source for what he carries, and the space trade-off is right there in the grid, like Dredge *(inferred)* | `scripts/backpack/gear.gd` |
| 2026-12-04 | A fish too heavy for the rod snaps the line: shown, no energy spent, never twice in a row | Claude (#45) | Changed | Deo: "should still cost energy if the line snaps"; it now costs the bar, and the next bite is still one the rod can land | `scripts/trip_screen.gd` |
| 2026-12-04 | The first backpack grows from 6 x 4 to 7 x 4 | Claude (#45) | Done | Deo sized it to hold exactly 4 Sanbi; with the starter rod in it, it would hold 3 *(inferred)* | `data/backpack.json`, chapter 08 |
| 2026-12-04 | Magatum is a medium fish (needs a medium rod) | Claude (#45) | Done | A tuna is heavy, but it's an early Sanbi fish worth little, so a 100-pearl medium rod opens it *(inferred)* | `data/fish.json` |
| 2026-12-04 | Gear is never sold, bartered, given away or thrown back; a new rod or reel replaces the old one | Claude (#45) | Done | Keeps "one rod" simple and stops gear vanishing by accident *(inferred)* | `scripts/backpack/gear.gd`, `backpack_view.gd` |
| 2026-12-04 | Bait (which fish bite, how fast) | Deo (2026-11-08, chapter 02) | Built (#938) | Not part of #45's checklist; tackle came first Built in #938: each bait draws its fish 3 times as often. | chapter 02 |
| 2026-12-04 | A smaller Sanbi for the pearl rods: the Dock Sanbi | Deo (#45) | Done | Deo: "a new variant of the Sanbi fish, like a smaller version of it. That should be more compatible with the pearl rods" | `data/fish.json`, chapter 06 |
| 2026-12-04 | Easier fish in the Sanbi Kingdom, especially by day: Sabala (mackerel: saba + cavala) | Deo (#45), fish by Claude | Done | Deo: "We need to ensure some easier fish in Sanbi Kingdom as well. Especially during the day. Since that is the start place" | `data/fish.json`, chapter 06 |
| 2026-12-04 | Every fish young or adult; young is 50% of everything (size, pearls, difficulty, cells) | Deo (#45) | Done | Deo: "Young version put it at 50% everything compared to the adult" | `scripts/fight/fish_catalog.gd`, chapter 06 |
| 2026-12-04 | A young fish is a weight class lighter, half the XP, half in a barter, and no bounty | Claude (#45) | Done | "50% everything" read through: a weight class is the nearest half, and a bounty wants proof of a grown Hash fish *(inferred)* | chapter 06 |
| 2026-12-04 | Fish sense also reads whether the school is mostly young or adult, by day and at night | Deo (#45) | Done | Deo: "That way we add more reason for the sense skill to be added" | `scripts/skills.gd`, chapter 10 |
| 2026-12-04 | Fish sense's cap goes from 10 to 12 | Claude (#45) | Done | One point per fish, and there are 12 now *(inferred)* | `data/skills.json` |
