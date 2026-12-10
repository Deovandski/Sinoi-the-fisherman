# #479: a web crash shows itself, and the report takes a phone's typing

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-10 | On the web, cover a crashed game with "The game crashed" and a Reload button | Claude (#479) | Done | Deo pressed Crash the game and saw nothing: the engine stopped but the last picture stayed on screen | [03](../03-plan-and-roles.md), `Lifecycle` |
| 2026-12-10 | Write the save and the error log to the browser's storage when the web game crashes | Claude (#479) | Done | Deo's report (#480) said "Last errors: none": Godot writes to the browser's storage on its next frame, which a crashed game never gets | `Lifecycle` |
| 2026-12-10 | Leave the crashed engine alone when the page is hidden or closed | Claude (#479) | Done | Its "going to the background" step would call into an engine that no longer runs *(inferred)* | `Lifecycle` |
| 2026-12-10 | Turn on Godot's web virtual keyboard | Claude (#479) | Done | Deo couldn't type the title or what happened on his phone: without it Godot listens only for composed text on a hidden box it keeps refocusing | `export_presets.cfg` |
| 2026-12-10 | After a crash, "The game closed unexpectedly" is the title box's hint, used when it's left empty, not prefilled text | Claude (#479) | Done | On a phone, typing into the prefilled title put the words in front of it | `ReportPanel.title_text()` |
