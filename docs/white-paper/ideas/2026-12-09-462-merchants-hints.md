# #462: Merchants page with hint chips and a zoomed-out map of the merchants

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-09 | The Merchants page shows hints as chips instead of the pearls to the next heart and the free-ride percentage | Deovandski (#462) | Done | Deo: "transform the text "x of x pearls to the next heart" and "free ride offered" into chips? And don't give exacts, but hints on the merchants?" Words for the cut-offs approved ("Yes") | [09](../09-world-map.md), `HintChip`, `merchants.json` `hints` |
| 2026-12-09 | A world map of the merchants on the page, zoomed out, nothing to press, Sinoi's town or circle ringed | Deovandski (#462) | Done | Deo: "let's have a world map view of them, more zoom out and nothing is clickable. The current city Sinoi, or travel circle, he is in is highlited" | `MerchantsMap` |
| 2026-12-09 | Map A: the whole world, hearts only | Claude (#462) | Done | Deo picked A | [mockup](../img/2026-12-09-merchants-mockup.png) |
| 2026-12-09 | Map B: twice as close, centred on Sinoi, with names | Claude (#462) | Cut | Deo picked A | [mockup](../img/2026-12-09-merchants-mockup.png) |
| 2026-12-09 | A Journal button on the journey screen, so the ring can show his circle | Claude (#462) | Done | Deo: "Sure." The Journal could only be opened from the Play map and a fish pop-up | `journey_screen.gd` |
| 2026-12-09 | Debug › Journal keeps the exact numbers, for tuning | Claude (#462) | Done | Deo: "Yes." | `journal_screen.gd` `_numbers()` |
