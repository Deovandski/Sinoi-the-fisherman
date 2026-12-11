# #491: the Time Keeper is the series' own picture, with the highlight drawn on top

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-10 | The watch shows the series' Time Keeper picture, shrunk to each watch's size, and draws only the lit half timehunk, the dimmed rest and the hand on top | Deovandski (#491) | Done | Deo: "import from the actual time keeper and draw code on top of it for the highlight? The illustrator has finished that illustration"; the website already lights the same picture this way, so the game and the site now look alike | `tools/time_keeper_art.py`, `time_keeper_watch.gd`, [10](../10-main-loop.md) |
| 2026-12-10 | No hand on the small watches (the map's and a trip's) | Claude | Done | At 7 and 10 pixels the dark hand covered the lit half timehunk it's meant to point into *(inferred)* | `time_keeper_watch.gd` |
