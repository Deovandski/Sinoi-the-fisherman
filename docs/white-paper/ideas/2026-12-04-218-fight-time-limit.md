# #218: A time limit per fishing minigame

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-04 | A 30-second time limit per minigame: when it runs out, the fish escapes | Deo (#218) | Done | Deo: "introduce a 30-second Time limit per minigame. If the time runs out, the fish will escape" | [06 fish fights](../06-fish-fights.md) |
| 2026-12-04 | "Per minigame" read as per section (each section is one fight-box mode), so a four-section Sanbi gets 30 s for each, not 30 s in all | Claude (#218) | Done | Each section is its own minigame, and four minigames in 30 s would be out of reach *(inferred)*; Deo to confirm | `scripts/fight/fish_fight.gd` |
| 2026-12-04 | The clock counts real seconds of play only: not on the intro card, during a section's warning, or while holding a catch; shown as a line under the meter and "0:23" at its end, red for the last 10, blinking for the last 5 | Claude (#218) | Done | Waiting screens shouldn't eat the player's time; a warning before it runs out is fair *(inferred)* | `scripts/fight/fight_stage.gd` |
| 2026-12-04 | `time_limit` lives in fish.json's rules, so it can be tuned (or set per fish later) without code | Claude (#218) | Done | Data goes in data files (CLAUDE.md) *(inferred)* | `game/data/fish.json` |
