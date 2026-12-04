# #255: Music between screens (and Beat Notes, next PR)

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-04 | Keep the song when the next screen's vibe has it | Claude (#255), from a player's feedback | Done | A player: the music cut in and out between screens; Deo: "fair" | [10 main loop](../10-main-loop.md) |
| 2026-12-04 | An equal-power crossfade of 1.5 s on two players | Claude (#255) | Done | Deo: "yes"; fade-out, silence, start sounded like stop and start to the player *(inferred)* | `scripts/autoload/audio.gd` |
| 2026-12-04 | A vibe starts its track over when you come back to it | Claude (#255) | Done | Deo: "I agree" (the default) | `scripts/autoload/audio.gd` |
| 2026-12-04 | Bad road events scratch the music to a stop; it fades back in where it stopped | Deovandski (#255, on #259) | Done | Deo: "have the sound effect of music scratch to a halt and fade out. When the event is done, fade in and continue" | `scripts/journey_screen.gd` |
| 2026-12-04 | A `road` vibe for the journey and its land games, playing the `any` tracks until Deo tags some | Claude (#257) | Done | Deo: "yes" | `game/data/music.json` |
