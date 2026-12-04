# #251: Chevrons along the circle path

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-04 | Chevrons over the circles between towns instead of a straight yellow line | Deovandski (#251) | Done | Deo asked for it: the trip follows the roads and lanes the map draws | `scripts/map/map_view.gd` |
| 2026-12-04 | Trace the circles as the Vraki campaign did: find every circle by its flat fill colour, then follow each route through circles of its own colours | Deovandski's pointer to the Vraki repo; built by Claude (#251) | Done | The Vraki repo's PR #10 counted the circles this way, but didn't keep the script; the route table's colour column keeps a sea lane from cutting across a road *(inferred)* | `tools/world_map.py` |
| 2026-12-04 | Chevrons evenly spaced along the traced path, marching towards the destination, rather than one per found circle | Claude (#251) | Done | Some circles are hidden under towers, so one per found circle would leave holes; the march shows the direction *(inferred)* | `scripts/map/map_view.gd` |
| 2026-12-04 | A lane that runs off the map's edge stops at the edge | Claude (#251) | Done | Otherwise a long straight line crossed the map to Hifuna's marker *(inferred)* | `tools/world_map.py` |
| 2026-12-04 | The route table stays the source for a trip's circles and price; the traced count is only for drawing | Claude (#251) | Done | The traced counts are a circle or a few off on 16 routes, where a town's end is counted differently or a circle is hidden *(inferred)* | [09 world map](../09-world-map.md) |
| 2026-12-04 | Chevrons on rails: a dark lane under them, white chevrons moving from the start to the destination, the lane drawn out from the start when a place is picked | Deovandski (#251) | Done | Deo asked for it after seeing the first version: the thin gold chevrons broke up into odd shapes at small sizes *(inferred)* | `scripts/map/map_view.gd` |
