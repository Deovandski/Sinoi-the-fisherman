# #987: Second Triangle to Endlessfog road, by Sandwich

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-19 | Two roads can join the same two places, told apart by the place one passes ("via"): Triangle to Endlessfog is 15 circles by the north or 17 by Sandwich. `routes.json` keeps both; a trip leg carries its road's `via`, and its path, circles and water come from that road. | Deo (HusbandOutWorld #426, #987) | Done | Deo ruled the second road on the lore map; the game follows the Vraki table and the lore map. Without the `via`, a 15-circle trip would draw the 17-circle road's circles *(inferred)*. | [tools/world_map.py](../../../tools/world_map.py), `scripts/map/travel.gd` |
| 2026-12-19 | Until there's a way to choose, a trip takes the shorter of two roads (the northern one, 15), as the fewest-circles rule already does. | Claude (#987) | Testing | The issue leaves the choice to Deo; the fewest circles is the game's travel rule already *(inferred)*. | `scripts/map/travel.gd` `find()` |
| 2026-12-19 | How the world map and the travel reel offer two ways to Endlessfog from Triangle (the southern one past Sandwich). | #987 | Open | Why: ask Deo. Choosing a road would add the `via` to `play.journey` (a save version). | — |
