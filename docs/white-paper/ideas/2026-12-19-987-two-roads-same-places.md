# #987: Second Triangle to Endlessfog road, by Sandwich

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-19 | Two roads can join the same two places, told apart by the place one passes ("via"): Triangle to Endlessfog is 15 circles by the north or 17 by Sandwich. `routes.json` keeps both; a trip leg carries its road's `via`, and its path, circles and water come from that road. | Deo (HusbandOutWorld #426, #987) | Done | Deo ruled the second road on the lore map; the game follows the Vraki table and the lore map. Without the `via`, a 15-circle trip would draw the 17-circle road's circles *(inferred)*. | [tools/world_map.py](../../../tools/world_map.py), `scripts/map/travel.gd` |
| 2026-12-19 | A trip takes the shorter of two roads (the northern one, 15), as the fewest-circles rule already does. | Claude (#987) | Done | Deo: "Sandwich is a village so players don't pick the road, but the destination". | `scripts/map/travel.gd` `find()` |
| 2026-12-19 | How the world map and the travel reel offer two ways to Endlessfog from Triangle (the southern one past Sandwich). | #987 | Cut | Deo: "Sandwich is a village so players don't pick the road, but the destination". No road choice, so no save change. | — |
| 2026-12-19 | Triangle to Sandwich, its own village road of 8 circles (269, 248, 244, 241, 238, 229, 221, 268): going to Sandwich takes the southern road. | Deo (#987, HusbandOutWorld #429) | Done | Deo ruled the circles: "269, 248, 244, 241, 238, 229, 221, 268". | `tools/world_map.py` `VILLAGES` |
