# #28: The game's translations, finished

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-04 | "Want a language added?" under Settings' language list, opening issue #2 | Claude (#28) | Done | The issue's to-do list asked for it, so players can ask for their language *(inferred)* | `scripts/ui/settings_panel.gd`, `credits.json` `links.languages` |
| 2026-12-04 | Every screen checked in German (the longest) and Arabic (right to left), with a test scene that photographs each screen in a chosen language | Claude (#28) | Done | The issue's "nothing clipped at 180×320" and "Arabic, checked screen by screen"; a scene makes the check repeatable *(inferred)* | `game/tests/lang_screens.gd` |
| 2026-12-04 | Long words grow their room: Skip grows leftwards, the Debug save buttons wrap, the market and Sounds headers push their lists down, the status lights' labels end in "…" | Claude (#28) | Done | German "Überspringen" and "Spielstand importieren" were cut off, and wrapped help lines ran into the lists *(inferred)* | `intro.gd`, `itanema.gd`, `debug_menu.gd`, `market_screen.gd`, `sounds_screen.gd`, `ui/status_lights.gd` |
| 2026-12-04 | The fish test's difficulty curve ("climb", "bell") shows in the player's language | Claude (#28) | Done | It was the one English word left on a translated screen *(inferred)* | `scripts/fish_test.gd` |
| 2026-12-04 | The Google Play listing in the 14 languages moves to its own issue | Claude (#28) | Moved to #236 | It can't be done until the store listing exists, so #28 can close *(inferred)* | #236 |
