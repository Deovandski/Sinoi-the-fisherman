# #375: a huge school passes the boat

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-06 | On boat trips, once in a while a huge school passes and Sinoi casts into it for a bigger fish from where the boat is | Deovandski (#375) | Done | Play testing: sea trips had nothing for a fisherman to do; this gives "some action" *(inferred)* | [09 world map](../09-world-map.md), `road_events.json` |
| 2026-12-06 | It plays a land game, Into the School, on Net Sweep's engine, instead of a full fish fight | Claude (#375) | Done | Road events already play land games; Net Sweep's leaping fish look like a school going by. A full fish fight on the road is possible later, Deo's call *(inferred)* | `land_games.json` |
| 2026-12-06 | Bigger kinds likelier (bite x size over the smallest kind's), always an adult, size rolled as on a 5-catch streak | Claude (#375) | Done | Deo: "a higher than normal chance to get bigger fishes"; the streak roll already pushes sizes up *(inferred)* | `road_events.gd` (`school_fish`) |
| 2026-12-06 | The fish are the open-ocean ones that bite at the nearer port, by day, this season | Claude (#375) | Done | Deo: "based on where they are" | `road_events.gd` (`near_place`) |
