# #338: Every game can be won inside its clock

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-10 | Retune Wave Ride, Scale Colours and Ice Jig so the full-skill CPU catches them within the 25 s benchmark | Claude (#338), at Deovandski's "Do that alongside issue 338" | Done | The stress test showed they never lost meter, only filled too slowly: each success was worth too little after the 30 s section clock (#218) and the 25 s benchmark (#467) *(inferred)* | [14](../14-touch-standard.md), `fight_modes.json` |
| 2026-12-10 | Ice Jig's reel is shorter | Claude (#338) | Done | Holding and easing take turns, so the reel took twice its reel time; one jig, flick and reel ate half a fight *(inferred)* | `fight_modes.json` › `ice_jig` |
| 2026-12-10 | Harpoon Swing on hard: less bob, a bigger fish, more patience; its autoplay takes any hit late | Claude (#338) | Done | On hard the bobbing aim seldom crossed the fish's middle before it dove *(inferred)* | `harpoon_swing.gd`, `fight_modes.json` |
| 2026-12-10 | Leap Hold, Deep Drop and Duck and Dodge fill a little more | Claude (#338) | Done | Their hard fights ended a hair short of the meter *(inferred)* | `fight_modes.json`, `land_games.json` |
