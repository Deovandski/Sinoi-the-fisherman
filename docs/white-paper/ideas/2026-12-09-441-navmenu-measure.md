# #441: The header menu measures itself

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-09 | The menu switches to its drop-down whenever its links don't fit, measured, not at a fixed 640px | Claude (#440, #441), Deovandski ("For the menu. Sure.") | Done | The row already wrapped onto two lines at 1280px in Spanish and French, and the Field guide link made it wrap in 9 languages; Deovandski/Deovandski and HusbandOutWorld already measure, so a fix travels between the copies | `site/nav-menu.js`, `site/nav-menu.css`, `site/style.css` |
| 2026-12-09 | Wider than 640px, the links get the whole line under the logo and the gear (it was 641-1000px only) | Claude (#441) | Done | Beside the logo they only had about 750px, so even English would have turned into the drop-down at 1280 *(inferred)*; the line under them keeps the row for English, Chinese, Japanese, Korean, Thai and Hindi | `site/style.css` |
| 2026-12-09 | The Field guide joins the menu, before History | Claude (#431) | Done | It's the site's reference page; with the measuring menu it no longer pushes anything onto a second line | `tools/site_parts/nav.json` |
