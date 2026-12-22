# #1002: The lands past the map's edge on the world map

| Date | Idea | From | Status | Why | Where |
|---|---|---|---|---|---|
| 2026-12-21 | Leave the lands past the map's edge (Newland, Whiteland, Woodland, Sunland) off the game's map until the lanes off the map are travelled | Claude (#1002), Deovandski ("nah" to showing them) | Replaced | Replaced the next day by his "we can still port it over" | [09 › Travel](../09-world-map.md) |
| 2026-12-22 | Show the four lands at the edge of the world map, where the lore map puts them, as an arrow the way each lies and its name; pickable like a place, and picking one shows "Too dangerous for Sinoi" | Deovandski ("You know what, we can still port it over, and let the user pick it, but show the "Too dangerous for Sinoi" warning.") | Built | His ruling; the points and their nature levels come from the lore map (HusbandOutWorld content/world-map.json) through tools/world_map.py, so they move when the lore does | [09 › Travel](../09-world-map.md) |
| 2026-12-22 | The pop-up adds one line: which way the land lies and, where the lore gives one, its nature level (Low, Watch out, High) | Claude (#1002) | Built | "Nudge the lore, don't dump it": a hook from the lore's own data, no story *(inferred)* | [09 › Travel](../09-world-map.md) |
