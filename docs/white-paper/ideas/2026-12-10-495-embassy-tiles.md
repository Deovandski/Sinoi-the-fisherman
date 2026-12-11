# #495: the Forway embassy as a clerk menu of four tiles

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-10 | A: a switch (Loan, Store, Bounties) with the rules as hold-to-read chips | Claude | Cut | Deo picked C | [10](../10-main-loop.md) |
| 2026-12-10 | B: compact cards on one scroll, rules as chips | Claude | Cut | Deo picked C | [10](../10-main-loop.md) |
| 2026-12-10 | C: the guard, one line from him, and four tiles (Loan, Store, Bounties, Junk), each opening its service in a pop-up | Claude, picked by Deovandski | Done | Deo: "there is a lot of text in the embassy"; then "Go with C on the forway redesign". The calmest first look: a sentence or two only once a service is opened | `embassy_screen.gd`, `EmbassyPanel`, [10](../10-main-loop.md) |
| 2026-12-10 | Badges on the tiles: red ! for Forway's notice or a called-in debt, gold ! while a loan is owed, green for balls ready or things to hand in (with how many) | Claude | Done | With the services behind tiles, a player would otherwise miss that a bounty can be paid or a notice came *(inferred)* | `embassy_screen.gd` `_badge_for()` |
