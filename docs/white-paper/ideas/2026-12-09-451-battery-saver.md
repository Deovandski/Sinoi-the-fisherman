# #451: Settings: a Battery saver switch (60 FPS cap), off by default

| Date | Idea | From | Status | Why | Where |
|---|---|---|---|---|---|
| 2026-12-09 | Battery saver in Settings: at most 60 frames a second when on, off by default | Deovandski ("expose that on the settings, and have that default off. If the user wants to save battery, they can turn that on.") | Done | The player chooses: a 180 x 320 pixel game looks the same at 60, and a 120 Hz phone drawing twice the frames uses more battery *(inferred)*. Off by default by Deo's call. The fight clock (#449) keeps the mini-games the same at any frame rate | [04, Battery saver](../04-fight-box-modes.md#battery-saver-451), `scripts/battery_saver.gd` |
