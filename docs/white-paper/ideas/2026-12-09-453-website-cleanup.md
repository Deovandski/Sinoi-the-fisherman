# #453: Website: remove the music and three home sections, Saves gets its own page, a tidier header

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-09 | The home page's night music goes: the button, its script and style, the track's copy and tools/site_music.py | Deo (#453) | Done | Deo: "Removed the music as most browsers are not playing auto and we are adding the playlist on Issue #421 you will work next so the user clicks to play on YT." | `site/index.html`, PRIVACY.md |
| 2026-12-09 | The "Or play in your browser" section goes; the hero's line under Install now opens the prototype itself | Deo (#453) | Done | Deo: "as there is the hyperlink above to play the prototype". Its touch-screen note went with it | `site/index.html` |
| 2026-12-09 | The "Where it stands" section goes | Deo (#453) | Done | Deo: "Remove the \"Where it stands\" section". It repeated the hero's badge and went stale fast *(inferred)* | `site/index.html` |
| 2026-12-09 | "Your saves" moves from the home page to its own page, saves.html, and the header's Saves opens it | Deo (#453) | Done | Deo asked to remove the section "as there is a saves page"; the header's Saves only jumped to that section, so Deo chose to move it to a page instead of dropping the link | `site/saves.html` |
| 2026-12-09 | The header drops AI disclosure too; it stays in the footer and the home page's Docs cards | Deo (#421) | Done | Deo: "And do the same with AI disclosure", the same reason as Privacy: it's in the footer | `tools/site_parts/nav.json` |
| 2026-12-09 | The header drops About and Privacy, and sits on one row again: logo, links at the end of the line, gear; the drop-down when the links don't fit | Deo (#453) | Done | Deo: the header looked "jank because of too many items"; Privacy "is on the footer". The links' own row under the logo (#441) left a wide gap and looked off *(inferred)* | `tools/site_parts/nav.json`, `site/style.css` |
