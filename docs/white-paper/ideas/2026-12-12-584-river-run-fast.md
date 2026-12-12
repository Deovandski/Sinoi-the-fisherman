# #584: river-run-fast

| Date | Idea | From | Status | Why | Where |
|---|---|---|---|---|---|
| 2026-12-12 | River Run has 3 lanes at every level (it was 4 from the middle level up) | Deo (#584) | Done | Deo: "make it only 3 lanes instead of 4." On the diagonal, 4 lanes made the river and its pieces small on a phone *(inferred)* | [11 more modes](../11-more-modes.md) |
| 2026-12-12 | The isometric river is drawn as a few batched triangle lists, its floor and the LCD's ghosts built once and kept | Claude (#584) | Done | Deo: "the new river run is too slow performance wise" (14 fps on his phone). Hundreds of separate shapes a frame, each triangulated on the CPU, became about ten calls; its drawing work fell to a tenth on a computer *(inferred)* | [11 more modes](../11-more-modes.md) |
