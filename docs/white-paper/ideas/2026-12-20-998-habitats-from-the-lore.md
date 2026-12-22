# #998: One source for where things live: HusbandOutWorld's habitats.json

| Date | Idea | From | Status | Why | Where |
|---|---|---|---|---|---|
| 2026-12-21 | The game takes where each fish lives from HusbandOutWorld's `content/habitats.json` (`tools/habitats.py` writes `game/data/habitats.json`; `FishCatalog` gives each fish its lore `main` waters), instead of a hand-copied `habitat` in `fish.json` | Claude (#998), Deovandski (picked: "pull from HusbandOutWorld and update the game accordingly") | Built | One source: the World Lore sets the truth, and a hand copy drifts from it | [06 › The World Lore's fish](../06-fish-fights.md) |
| 2026-12-21 | What the game adds on top of the lore stays in `fish.json` (`places`, `habitat_add`, `habitat_lore: false`), each with its reason, and `habitats.py --check` (CI) lists it and fails when an addition is already in the lore | Claude | Built | Deo's earlier game rules (Q18's waters, the Flatland Lakes' Rakili) must not be lost when the copy comes from the lore, and each one should show until the lore or a ruling settles it *(inferred)* | [06 › The World Lore's fish](../06-fish-fights.md) |
