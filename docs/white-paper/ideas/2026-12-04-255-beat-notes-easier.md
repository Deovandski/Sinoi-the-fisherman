# #255: Beat Notes easier, and where the finger goes

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-04 | Every section says where the finger goes; a wider ring round the fingertip in no-gap modes; a nudge after a tap under the box | Claude (#255), from players' feedback | Testing | Players failed Beat Notes "every time"; Deo: partly because some modes have a finger gap and others don't. Default taken (Deo answered the music questions only) | [04 fight-box modes](../04-fight-box-modes.md) |
| 2026-12-04 | Beat Notes easier at difficulty 5–7: wider windows, bigger circles, a slower ring | Claude (#255) | Testing | It's in the Sanbi's fight, the first big fish players meet; default taken | `game/data/fight_modes.json` |
| 2026-12-04 | A tap hits the circle in reach that's due soonest | Claude (#255) | Testing | A tap out of number order now counts on the circle it's on; default taken | `scripts/fight/modes/beat_notes.gd` |
| 2026-12-04 | Calibration in Settings, a demo before the first section, Beat Notes later in the Sanbi's fight | Claude (#255) | Built (#941) | After playtests of the easier Beat Notes *(inferred)* Calibration built as Settings › Accessibility › Timing offset, with a tap test. | [04 fight-box modes](../04-fight-box-modes.md) |
