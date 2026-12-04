# #241: Sliding switches on the fishing pop-up

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-04 | Day and Night as a switch instead of two buttons, starting on Day | Deovandski (#241) | Done | A switch makes it plain that one of the two is always picked and that the player has to choose | `scripts/play_map.gd`, `scripts/ui/segment_switch.gd` |
| 2026-12-04 | The kinds of water (Shore, Lake, River, Ocean) as a switch too | Deovandski (#241) | Done | Same reason as Day and Night | `scripts/play_map.gd` |
| 2026-12-04 | Option A of three proposals: a pill with a sliding thumb, an icon and a word on each side, under "Where" and "When" headings (B and C were a toggle with labels outside and a lever) | Claude, picked by Deovandski (#241) | Done | Deo: "A looks perfect!" | `scripts/ui/segment_switch.gd` |
| 2026-12-04 | A place with one kind of water shows "Shore only" with its icon instead of a one-sided switch | Claude (#241) | Done | A switch with one side has nothing to switch *(inferred)* | `scripts/play_map.gd` |
| 2026-12-04 | The switch is one reusable piece: tap flips (two sides) or picks the side tapped (three or more), the thumb can be slid, it plays the tap sound and mirrors right to left | Claude (#241) | Done | Touch first, and Arabic reads right to left; the same piece can serve other two-way choices later *(inferred)* | `scripts/ui/segment_switch.gd`, `tests/test_world_map.gd` |
