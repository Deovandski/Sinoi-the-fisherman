# #415: Beat Notes 20% faster

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-07 | Beat Notes 20% faster: the beat (bpm 96–144) and the closing ring (preempt 1.5–0.92 s) | Deovandski (#415: "Scale up beat notes speed by 20%. Too easy right now") | Testing | Deo found it too easy | `fight_modes.json` › `beat_notes` |
| 2026-12-07 | Each hit fills 20% less (gain 0.042, drag tick 0.0083), so a perfect player fills the meter no faster than before | Claude (#415) | Testing | With 20% more notes a second and the same gain per hit, faster notes made it easier for a good player: the CPU at skill 5 started catching at difficulty 5. With the gain scaled, only the speed changes *(inferred)* | `fight_modes.json` › `beat_notes` |
