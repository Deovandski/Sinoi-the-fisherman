# #327: Forway calls in the debt

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-06 | Punish a debtor who only owes Forway: hearts gone, belongings taken, no embassy, most of his pay taken; paid off, the embassy again but no more loans | Deovandski (#327) | Done | Deo: "Sinoi would get punished if his debt got to a point where he couldn't pay off, like if he just keeps traveling and completely lose out all the money" | [10](../10-main-loop.md), `ForwayDebt` |
| 2026-12-10 | A warning at 2× what he borrowed or 15 days unpaid; default at 3× or 30 days, whichever comes first | Claude proposed, Deovandski picked (#327) | Done | He picked both triggers, so a player who borrows and never sells is caught as well as one whose debt balloons | `loans.json` › `forway` › `call_in` |
| 2026-12-10 | Any payment, a sale's share included, resets the clock | Claude (#327) | Done | Selling is how a Forway debtor pays; it shouldn't count as ignoring the loan *(inferred)* | `ForwayDebt.paid()` |
| 2026-12-10 | Hearts gone in every town | Claude asked, Deovandski picked (#327) | Done | His pick: Forway flags his badge and tells the guilds | `ForwayDebt.call_in()` |
| 2026-12-10 | Belongings count against the debt at half value | Claude asked, Deovandski picked (#327) | Done | His pick; the Forway Law asks for a punishment "of equal or similar value" | `forway.call_in.seize_share` |
| 2026-12-10 | Forway takes 90% of every sale after a default | Claude asked, Deovandski picked (#327) | Done | His pick, after the revival debt in the lore, which takes from everything earned until it's repaid | `forway.call_in.garnish` |
| 2026-12-10 | The interest stops at the default | Claude asked, Deovandski picked (#327) | Done | His pick, so a defaulted debt can actually be paid off | `Loans.overnight()` |
| 2026-12-10 | A flagged badge can still pay at the embassy window | Claude asked, Deovandski picked (#327) | Done | His pick, over no service at all | `embassy_screen.gd` |
| 2026-12-10 | Balls stored with Forway are seized against the debt | Claude asked, Deovandski picked (#327) | Done | His pick: Forway holds them already | `ForwayDebt.call_in()` |
| 2026-12-10 | Default never ends the game | Claude asked, Deovandski picked (#327) | Done | His pick: only the sharks end it | — |
| 2026-12-10 | He keeps the starter rod | Claude (#327) | Done | Without a rod he couldn't fish to pay the debt off *(inferred)* | `ForwayDebt.call_in()` |
| 2026-12-10 | A ready-made save one night before the default | Claude (#327) | Done | The repo's rule: a new big moment gets a ready-made save | `debug_saves.gd` |
