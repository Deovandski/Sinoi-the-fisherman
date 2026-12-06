# #307: Backpack tabs, and the pack as one sheet

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-05 | The pack's buttons were at the bottom of the screen, far from the grid; a better layout for every backpack size | Deovandski (#307) | Done | Deo: "On the backpack the buttons for actions are all the way in the bottom… take into account the different backpack sizes" | [08 backpack](../08-backpack.md#tabs-and-one-sheet-in-the-middle-built-307) |
| 2026-12-05 | A: buttons under the hand, everything at the top | Claude (#307) | Cut | Deo picked B | — |
| 2026-12-05 | B: the pack as a bottom sheet | Claude proposed, Deovandski picked (#307) | Changed | Deo: "Go with B but can you add do gap in the bottom so the buttons are not so far down? Like center on screen?" | `game/scripts/backpack/pack_overlay.gd` |
| 2026-12-05 | B, centred: the sheet in the middle of the screen, the same for the market | Deovandski (#307) | Done | Deo: "Like center on screen?" | `game/scripts/backpack/pack_overlay.gd`, `game/scripts/market_screen.gd` |
| 2026-12-05 | C: Turn and Throw back on the picked piece, Done at the top | Claude (#307) | Cut | Deo picked B | — |
| 2026-12-05 | The market treated in the same go | Deovandski (#307) | Done | Deo: "show me the Market UX for 2 so that we treat both in one go" | `game/scripts/market_screen.gd` |
| 2026-12-05 | Tabs: a better backpack adds tabs, each always the same size, sorted however the player likes and painted any colour | Deovandski (#307) | Done | Deo: "That way the backpack size is always constant and allow the user to sort between screens as well… paint the tabs to whatever color they want" | `game/scripts/backpack/backpack.gd`, `backpack_view.gd`, `tab_palette.gd` |
| 2026-12-05 | A tab is 7 x 4, the Woven backpack's size | Claude (#307) | Done | The longest piece (the Hash Fihi, 7) fits lying down, and the first backpack stays as it was *(inferred)* | `game/data/backpack.json` |
| 2026-12-05 | One more tab per backpack, 1 to 5 | Claude proposed, Deovandski (#307) | Done | Deo: "yes" | `game/data/backpack.json` |
| 2026-12-05 | Each new tab costs more than the last (150, 350, 700, 1,250) | Deovandski (#307) | Done | Deo: "have it so each new tab cost additionally. A bit more than a flat curve increase." The numbers are Claude's first guess | `game/data/backpack.json` |
| 2026-12-05 | Egua saddlebags as tabs: 1 for a child, 2 for an adult | Claude asked, Deovandski (#307) | Done | Deo: "1 for child egua, and 2 for adult egua" | `game/data/eguas.json` |
| 2026-12-05 | Drag onto a tab to drop into its first free spot; hold over a tab to open it | Claude (#307) | Done | Moving between tabs without leaving the drag *(inferred)* | `game/scripts/backpack/backpack_view.gd` |
| 2026-12-05 | Throw back greyed out until there's something to throw; Done says "Pack the fish first" | Claude (#307) | Done | A disabled button alone doesn't say why *(inferred)* | `game/scripts/backpack/pack_overlay.gd` |

Research by Deovandski and Claude.
