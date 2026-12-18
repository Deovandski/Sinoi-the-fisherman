# Timing offset (#941)

| Date | Idea | From | Status | Why | Where |
|---|---|---|---|---|---|
| 2026-12-18 | Timing offset in Settings › Accessibility: a tap test (hear and see a beat, tap with it) and a slider, -100 to +250 ms | Claude (proposed), Deovandski ("Go for them!") | Built | The latency calibration decided in chapter 02 was never built; Bluetooth headphones, TVs and slow screens make every tap land late, which no amount of skill fixes *(inferred)* | [14 › Accessibility](../14-touch-standard.md#accessibility-610) |
| 2026-12-18 | Shift the judging, never the drawing | Claude | Built | Shifting both moves the whole game and changes nothing; Beat Notes' old `offset_ms` tuning does exactly that *(inferred)* | [14 › Accessibility](../14-touch-standard.md#accessibility-610) |
| 2026-12-18 | Only Beat Notes, Grill the Fish, Shadow Taps and Tap Tempo | Claude | Built | The games whose skill is hitting a moment; following, tracing and holding games aren't hurt by a steady lag *(inferred)*. More can join `access.json` › `offset` › `games` | [14 › Accessibility](../14-touch-standard.md#accessibility-610) |
| 2026-12-18 | The CPU plays without the offset | Claude | Built | The CPU has no lag; an offset on its taps would make the stress test and demos miss *(inferred)* | [14 › Accessibility](../14-touch-standard.md#accessibility-610) |
