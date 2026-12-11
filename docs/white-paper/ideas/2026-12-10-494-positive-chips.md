# #494: only the fish there will be more of, on the map and a trip

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-10 | The map's place pop-up and the fishing screen show only the green ▲ fish chips (and the hook); the red ▼ and grey ✕ fish are left out | Deovandski (#494) | Done | Deo: "don't show tickets for fishes with a negative marker. Only do the positive one because there's too many chips on screen"; with the World Lore's fish (#484) a winter season row had about 20 red ▼ | `FishChips`, [10](../10-main-loop.md) |
| 2026-12-10 | The grey ✕ (no bites at all) counts as negative too, and the calendar keeps every chip | Claude | Done | A ✕ is the strongest "fewer"; the calendar is where a player plans ahead, with room for the full row *(inferred)* | `FishChips`, `calendar_day_panel.gd` |
