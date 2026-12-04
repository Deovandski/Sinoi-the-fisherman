# 09 — The world map and travel

Prototype, Dec 2, 2026 ([issue #47](https://github.com/Deovandski/Sinoi-the-fisherman/issues/47)).

What it covers: the world map screen, where the routes and their prices come from, where each place sits on the map, and what's still open.

## What Deo asked for

Deovandski (2026-12-02): download the world map and scan it visually for reference. Put the world map in the app; the player taps a place to travel there. Everyone starts at Sanbi. Travel costs money by the circles on the Vraki West March travel map, reusing all that work, at a flat cost per circle for now. Boats and how much they carry are for later.

## The screen

Home › **Play** (for now; the intro and the place's pop-up come in [#57](https://github.com/Deovandski/Sinoi-the-fisherman/issues/57) and [#58](https://github.com/Deovandski/Sinoi-the-fisherman/issues/58)), or Home › Debug › **World map**.

- The map fills the screen between a top bar (Back, where Sinoi is and his pearls) and a panel at the bottom. Drag to pan; tap a place to pick it.
- A picked place shows its way from here, drawn along the map: the circles, the stops (`Sanbi > Forway > Bahyum`), what water there is, and its fishing spots ("No fishing spot here yet" for most).
- **Travel: N pearls** pays and moves Sinoi there. Without the pearls, the button says how many are needed. The home screen shows where he is.
- **+50 (test)** in the top bar adds pearls, so testers can travel without fishing first. It goes when trips and money come in (#49).
- Gold dot and ring: where Sinoi is. Cyan: the picked place.

![The world map in the web build: Waterfall picked from Sanbi, 5 circles for 25 pearls (left); after travelling there, the map dragged east toward Cruro and Endlessfog (right).](img/2026-12-02-world-map.png)

## Routes and price (one source: the Vraki route table)

The Vraki campaign's [route table](https://github.com/Deovandski/Vraki-West-March-Campaign-D-D/blob/main/Maps/README.md#route-lengths) counts the circles on every road and sea lane between its 22 places (35 routes, plus 5 lanes that run off the map). Its website finds the fewest circles between two places; the game does the same (`Travel.find()`, Dijkstra).

- `tools/world_map.py` reads that table and writes `game/data/routes.json`, plus the travel map as the placeholder picture (`game/assets/placeholder/map/world_map.png`, 720 x 360). The game can't read another repository when it runs, so these are **generated copies**: rerun the script when the Vraki table or map changes. The table stays the one source.
- **The route as chevrons** ([#251](https://github.com/Deovandski/Sinoi-the-fisherman/issues/251); Deovandski, 2026-12-04: "instead of the 'direct yellow line' are you able to have 'chevrons' over the circle path between cities?"). The map draws a dark lane over each leg's circles, in place of a straight line from town to town. When a place is picked, the lane draws itself out from where Sinoi is to the destination, and white chevrons ride it like a conveyor, appearing at the start and fading out at the end (Deovandski, 2026-12-04: "chevrons be on a rails and have movement… a black lane below it… Chevrons in white"). `tools/world_map.py` traces the circles the way the Vraki campaign counted them (its PR #10): it finds every circle on the 5000 px Vraki map by its flat fill colour (261 of them), then follows each route from town to town through circles of the route's own colours (the table's "On the map" column, so a sea lane never cuts across a road), filling in a circle hidden under a tower, and writes each route's `path` (its towns and circles, as fractions of the map) into `routes.json`. A lane that runs off the map's edge stops there. 19 of the 35 traced counts match the table exactly and the rest are a circle or a few off (hidden circles, or where a town's end is counted), so the chevrons are spaced evenly along the path rather than one per found circle, and the table stays the source for the price. Drawing: `MapView._route()`; paths: `Travel.path()`; tests: `test_world_map.gd`.

  ![The route from Sanbi to Tastyleaf through Cruro: the lane drawing itself out, then white chevrons riding it, and closer in.](img/2026-12-04-route-chevrons.png)
- **Price: 5 pearls a circle**, flat (`places.json` › `travel`). 5 pearls is the Vraki campaign's price of passage on a merchant boat *(inferred as a fair starting point; tune with the economy)*.
- Examples: Sanbi to Forway 6 circles (30 pearls); Sanbi to Endlessfog 13 (65); Forway to Cruro 16 (80), through Sanbi.
- The lanes off the map (toward Newland and the far south and west) aren't travelled yet.

## Where places sit (map scan)

The Vraki code stores routes, not positions, so each place's icon was found by eye on the 2400 x 1200 travel map and stored as a fraction of its width and height (`game/data/places.json`), so a bigger or redrawn map still lines up. Checked by drawing the dots back onto the map.

<!-- Since #58 each place's fishing (kind + spot) is in places.json; the table keeps the scan. -->
| Place | x, y (px of 2400 x 1200) | Water | Spots so far |
| --- | --- | --- | --- |
| Sanbi | 1442, 608 | Sea, harbour | Sanbi docks, Sanbi bay |
| Forway | 1056, 492 | Coast | |
| Waterfall | 1398, 342 | Falls, river | |
| Cruro | 1764, 336 | Swamp, channels | |
| Aldemeri | 1651, 498 | None (the fallen plains) | |
| Tastyleaf | 1950, 156 | Coast | |
| Hifuna | 1416, 24 | None (the irradiated north) | |
| Tolerideme | 1368, 144 | Lakes | |
| Wingarest | 1572, 150 | Lakes | |
| Bahyum | 1128, 204 | None (fish from Tolerideme) | |
| Flatland | 876, 276 | Lukewarm Lake | Lukewarm Lake (`flatland_lake`) |
| Fuhrair | 870, 48 | Big lake (north end) | |
| Old Fuhrair | 792, 378 | Rivers | |
| Gandew | 228, 100 | None (desert) | |
| Sundeath | 222, 630 | None (desert edge) | |
| SweetLake | 90, 912 | Lake | |
| Blood | 426, 942 | Rivers, mountain lakes | |
| Freeish | 720, 852 | Rivers | |
| Ganyrami | 858, 954 | Coast | |
| Deltacross | 906, 690 | River delta | Deltacross |
| Triangle | 1392, 1026 | Stormy coast | |
| Endlessfog | 1854, 822 | Open sea, island | Endlessfog |
| Endlessboil | 2010, 918 | A boiling lake | |

- **Lukewarm Lake** (Buhraies Lake), home of the Fihi, is the lake by Flatland (Deovandski, 2026-12-02; it isn't named on the map). Its spot keeps the id `flatland_lake`, shown as Lukewarm Lake.
- Hifuna, Gandew and Sundeath have no water to fish; they stay on the map because the routes pass through Gandew and Sundeath, and Hifuna is where the Hash variants come from (#48). Hifuna is off limits (Deovandski, 2026-12-03, #131: too dangerous for Sinoi): no trip goes there or through it.
- **Place names** ([#202](https://github.com/Deovandski/Sinoi-the-fisherman/issues/202); Deovandski, 2026-12-03): every name sits on a dark box (black, 72%) so it reads over sand, forest and water alike. The four kingdoms' names are in their colours from the colour wheel at the bottom of the Forway logo (the series' `Illustrations/Emblems/Forway Alternate Logo - Color.png`, the same as each kingdom's emblem): **Sanbi** blue `#5574bb` (the fish), **Gandew** orange `#cc894f` (the mountain), **Freeish** green `#017c01` (the stars), **Tolerideme** red `#9f4a4d` (the grain). A picked place's name still turns cyan. The colours live in `kingdoms` in `places.json`.
- **Aldemeri** ([#204](https://github.com/Deovandski/Sinoi-the-fisherman/issues/204); Deovandski, 2026-12-03: "too dangerous for Sinoi to go. There's no market, nothing there. Just danger like Hifuna"): the fallen kingdom's plains between Sanbi and Cruro, placed where Deo marked it. It has no road on the Vraki route table, no fishing, no market, no embassy and no inn; like Hifuna, it's on the map only to say Sinoi won't go.
- **More places Sinoi won't go** ([#200](https://github.com/Deovandski/Sinoi-the-fisherman/issues/200); Deovandski, 2026-12-03): **Fuhrair** and **Old Fuhrair** are too cold for him; **Gandew**, **Sundeath** and **Endlessboil** too hot; **Bahyum** too dangerous, like Hifuna. No trip goes to or through them (every other place can still be reached), and Every Port doesn't count them. Tapping one on the Play map opens a pop-up with only Sinoi reacting and why: freezing (hugging himself, shivering, breath and snow), sweating (fanning his face, sweat and heat rising) or scared (hands up, eyes wide, his Steen dropping), then "Too cold / Too hot / Too dangerous for Sinoi. He'll never go there." The reasons live in `places.json` (`travel.off_limits`: place → `danger`, `cold` or `hot`); the animation is `characters/sinoi_react` (`SinoiReaction`).

## Save

`location` (a place id, `Sanbi` in a new game), save version 11 ([save format](../SAVE_FORMAT.md)).

## Still open

- **Time:** travelling should move the game's clock (day and night, [#48](https://github.com/Deovandski/Sinoi-the-fisherman/issues/48)): a time per circle.
- **Trips, energy and loans** ([#49](https://github.com/Deovandski/Sinoi-the-fisherman/issues/49)): what a trip costs beyond the fare, and running out of pearls on the way.
- **Boats and capacity:** later (Deo, 2026-12-02). Sea lanes may need a boat of your own, or a passage fare.
- **Fishing from the map:** a place's spots open from the panel once more places have spots.
- **Pinch to zoom:** the map is shown at one size for now; dragging is enough at 720 x 360.
- **Final art:** the illustrator's pixel map, with the names drawn by the game (no text baked into art, so it can be translated) — see the [illustrator brief](../art/illustrator-brief.md).
