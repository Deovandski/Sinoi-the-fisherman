# #566: tap-tempo-flash

| Date | Idea | From | Status | Why | Where |
|---|---|---|---|---|---|
| 2026-12-11 | Tap Tempo's lit edge drawn as one solid circle in the lit colour, not a see-through ring as wide as the edge | Deovandski (found the hitch on the black ring), Claude (the cause) | Kept | The wide ring was a hundred overlapping see-through segments; a phone's graphics chip blends every overlap, and the hitch came on edge taps. Software drawing here showed no cost, so it's the phone's chip *(inferred)* | `tap_tempo.gd` |
