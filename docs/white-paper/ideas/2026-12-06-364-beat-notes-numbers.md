# #364: Beat Notes, what the numbers mean

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-06 | The circle numbers start again at 1 with each bar, each bar with its own colour and dots joining its circles | Deovandski (#364), from a tester's feedback | Done | A tester didn't know what the numbers meant. Research by Deovandski and Claude: osu! and Elite Beat Agents start the numbers again with each group and show the group by colour and follow points; Deo picked "Reset per group" | [04 fight-box modes](../04-fight-box-modes.md), `beat_notes.gd` |
| 2026-12-06 | Numbers that count up forever | the tester (#364) | Cut | Two- and three-digit numbers don't fit a 10 to 15 px circle at 1x, and no game in the genre does it; the number that keeps going up is the hits-in-a-row counter | |
| 2026-12-06 | Numbers 1 to 9 (or 10), then wrap | Deovandski (#364) | Cut | It doesn't follow the music, so a group could start on 7 *(inferred)* | |
| 2026-12-06 | A ×N hits-in-a-row counter in the pad's corner, reset by a miss | Claude, chosen by Deovandski (#364) | Done | osu!'s combo counter: the number that keeps going up | `beat_notes.gd` (`streak`) |
| 2026-12-06 | The demo hand glides to the next circle, waits over it, then presses with a spreading ring | Deovandski (#364) | Done | Deo: "the CPU hand press one then two"; the old hand showed only the moment of each tap | `mode_preview.gd` |
