# #331: The website in Support us, and Support us on one screen

Research by Deovandski and Claude.

![Support us in English, German and Arabic: the cast, the game's menu art with the website section, and the throne, all on one screen](../img/2026-12-06-support-website.png)

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-06 | The home screen's GitHub, Website and AI info buttons go; Support us gets a section between the series and Deovandski saying the game has an official website (technical information, the open-source code, the AI disclosure of AI versus human art and engineering), with one link to it | Deovandski (#331) | Done | Deo: "remove the GitHub, website, AI info buttons from home and instead have a new section ... Then just link to the website". The website already links the code and the disclosure, so one link covers all three *(inferred)* | `game/scripts/support_screen.gd`, `game/data/credits.json` |
| 2026-12-06 | AI disclosure in the website's header menu | Deovandski (#331) | Done | Deo: "make sure to add the link to the header". The page (`site/ai.html`) already existed, so only the menu item was new | `tools/site_parts/nav.json` |
| 2026-12-06 | Support us fits one phone screen with no scrolling: smaller pictures, the column centred | Deovandski (#331) | Done | Deo: "center while reducing the pictures sizes so that we can fit everything in one screen and have no scroll needed" | `game/scripts/support_screen.gd` |
| 2026-12-06 | The website section's picture is the main menu (sky, series logo and title), cut from the top; every Support us picture is cut to 16:9 | Deovandski (#331) | Done | Deo: "use a screenshot of the game menu screen as his panel picture (crop it to upper top so that all pics have the same 16:9 scale)" | `game/assets/credits/sinoi_menu.png` |
| 2026-12-06 | The menu picture leaves out the top bar and the buttons | Claude (#331) | Done | Buttons in a picture look like buttons you can press, and their words would stay English in every language; the title is already English in every language *(inferred)* | `game/assets/credits/sinoi_menu.png` |
