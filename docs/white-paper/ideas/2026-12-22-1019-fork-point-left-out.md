# #1019: Remove Fork Point as a travel option on the map

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-22 | Fork Point is no longer a place Sinoi can go: left off the map, no trip to or through it, its roads dropped when the game reads them (places.json `travel.left_out`) | Deovandski ("Remove ForkPoint as a travel option on the map.") | Built | Deo: "Remove ForkPoint as a travel option on the map." Why: ask Deo | [09 › Waterways by the circle](../09-world-map.md) |
| 2026-12-22 | Leave it out with one line in places.json, not by deleting its entry or its roads | Claude | Built | The lore map keeps Fork Point and its lanes, and `tools/world_map.py` writes routes.json from it, so a deleted road would come back on the next run; one line keeps the place's entry as it was, so taking the line out brings it back *(inferred)* | [09 › Waterways by the circle](../09-world-map.md) |
| 2026-12-22 | A save standing at Fork Point wakes in Minala, the village next to it on the same river | Claude | Built | No save version bump (that would start every player over before the Official Alpha); Minala fishes the same Forkwaters (F5) *(inferred)* | [09 › Waterways by the circle](../09-world-map.md) |
| 2026-12-22 | Not passed through either, so Minala to Forway goes by Deltacross (10 circles instead of 4) | Claude | Testing | A place that isn't on the map has no inn, market or stop to show on the road *(inferred)*; Deo may prefer the boat lane to keep running past it | [09 › Waterways by the circle](../09-world-map.md) |
