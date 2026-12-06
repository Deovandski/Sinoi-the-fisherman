# #313: The AI disclosure, and links that open a real browser tab

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-05 | The disclosure's rules follow the decisions: seasons and day and night change which fish bite, moved by play | Deovandski (#313) | Done | Deo: "need to update the AI info to map such as the decision on Seasons" | `AI-DISCLOSURE.md` |
| 2026-12-05 | The disclosure credits Deo with the repository's architecture and system design | Deovandski (#313) | Done | Deo: "you need to include the fact that the architecture of the repo, system design etc were done by me" | `AI-DISCLOSURE.md` |
| 2026-12-05 | The white paper linked from the AI disclosure | Deovandski (#313) | Done | Deo: "it would be great to have the white paper linked on the AI tab" | `AI-DISCLOSURE.md`, `site/ai.html` |
| 2026-12-05 | The game's AI info button opens the website's AI disclosure; the in-game AI info and full disclosure screens (#102, #109) go | Deovandski (#313) | Done | Deo: "It should send people directly to the website since there's a page for it there" | `game/scripts/main.gd` |
| 2026-12-03 | AI info screen and in-game full disclosure | Deo (#102, #109) | Replaced (#313) | The website's page replaces them | — |
| 2026-12-05 | Every outside link (AI info, the website, GitHub, the rest) opens in a new browser tab, never a browser inside the game | Deovandski (#313) | Done | Deo: "have it so that it opens a new tab instead of a browser within the game", then "Same thing with the website and GitHub links" | `game/scripts/credits.gd` |
| 2026-12-05 | In the installed app on Android, an intent hands the link to Chrome (with the page itself as the fallback) | Claude (#313) | Done | An installed web app opens links in a browser view inside the app; a web page has no other way to open the real browser *(inferred)* | `game/scripts/credits.gd` |

Research by Deovandski and Claude.
