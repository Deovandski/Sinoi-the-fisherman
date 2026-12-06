# #254: Hash variants spread from Hifuna

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-04 | Hifuna's radiation leeched into the ocean (mostly east of it) and spread through the ecosystem; any fauna or flora can turn Hash, more rarely the farther from Hifuna | Deovandski (#254, World Lore Q&A Q6) | Done (wording, fish) | Deo: "radiation poisoning on Hifuna land leeched into the ocean... any fauna, flora too, can get a mutation but it's more rare the father away you are from Hifuna" | [10 main loop](../10-main-loop.md), `game/data/fish.json` |
| 2026-12-06 | Hash bites scale with the map distance to Hifuna: ×2 beside it down to ×0.25 at the farthest place, ×1.5 on the shore or at sea east of it | Claude (#254) | Testing | The ruling gives the shape, not the numbers; a straight line on the map is the simplest reading, and the east coast is where the lore says the radiation went *(inferred)*. Numbers: ask Deo | `fish.json` rules › `hash_spread`, `Trip.hash_spread()` |
| 2026-12-06 | Fish sense tells how likely a Hash bite is at a place | Claude (#254) | Proposed | Why: ask Deo | |
| 2026-12-06 | Hash flora and other fauna | Deovandski (#254) | Proposed | Nothing in the game uses them yet; kept for trinkets, treasures and junk (#349) *(inferred)* | |
