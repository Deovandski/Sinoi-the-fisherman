# #379: Reel Spin, let it go and the other way

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-06 | While the fish runs, Reel Spin's arrows stop and the rim and arrows turn red | Deovandski (#379) | Done | Play testing: the arrows kept spinning clockwise while the game wanted him to let go, so they said the opposite; red matches the gold of "Crank it!" | [04 fight-box modes](../04-fight-box-modes.md), `reel_spin.gd` |
| 2026-12-06 | Harder fish turn: reeling can go anticlockwise, back and forth | Deovandski (#379) | Done | More to read at higher difficulty *(inferred)* | `fight_modes.json` (`reverse`) |
| 2026-12-06 | A turn happens only when a run or a crank ends, and never below about difficulty 4 | Claude (#379) | Done | A turn mid-reel would be a surprise with no cue; the pop-up "OTHER WAY!" and the arrows give one *(inferred)* | `reel_spin.gd` |
