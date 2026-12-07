# #373: Forway's cut shown in the market

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-06 | A line right under the merchants in the market says Forway takes 70% of every sale while Sinoi owes it, with a bar of the loan paid so far | Deovandski (#373) | Done | Play testing: nothing told the player Forway was taking 70% of the cut until after a sale | [10 main loop](../10-main-loop.md), `market_screen.gd`, `ui/debt_bar.gd` |
| 2026-12-06 | With fish on the counter but not sold, the bar shows in green what selling would pay off | Deovandski (#373) | Done | Deo: "it shows in green how much of the debt it would be paid off if they press sell" | `market_counter.gd` (`forway_share`) |
| 2026-12-06 | The bar's whole is what's paid plus what's still owed, kept in the save (`paid`) | Claude (#373) | Done | The loan grows 3% a night: against the amount borrowed the bar could fill and still owe, or go backwards *(inferred)* | `loans.gd`, save version 39 |
| 2026-12-06 | The bar is a reusable `DebtBar`, ready for the embassy | Claude (#373) | Done | One source: the embassy shows the same loan *(inferred)*; not added there yet, Deo's call | `ui/debt_bar.gd` |
