# 08 — The backpack (research and prototype)

Recorded December 2, 2026 from Deovandski's brief in [issue #44](https://github.com/Deovandski/Sinoi-the-fisherman/issues/44). **Status: prototype to play.** Decided items are marked.

## The brief

Deovandski (2026-12-02): a backpack system like Dredge's inventory. Each fish takes a different amount of the grid, and part of the game is fitting them into the space you have: a puzzle, and a reason to spend money on a bigger backpack. A third test screen to add fish, try backpack sizes, and turn and pack them. Rods, reels and tackle take space too, so packing gets harder over time ([issue #45](https://github.com/Deovandski/Sinoi-the-fisherman/issues/45)).

Answers (2026-12-02):

- **Gear takes cells too, like Dredge.**
- **The test screen starts with a 9 x 9 grid and two fish.**
- **Throwing a fish back pays nothing**: it's how the player makes room on a trip, mostly letting the small ones go. The tension is choosing what to keep while the energy runs out ([chapter 02](02-design-direction.md#trips-energy-and-loans-decided-2026-12-02-numbers-open)).
- **Boats and how much they carry:** settled on 2026-12-18: they add no room (Deovandski: "let's ignore capacity. Backpack takes care of that").

## Research: Dredge's cargo hold

How Dredge (Black Salt Games, 2023) does it, the parts that matter here:

- **Everything is a shape on one grid.** Fish, dredged materials and loot each take a fixed shape of tiles: a mackerel is a straight 2, an eel a straight 3, a cod an L ([GameSkinny](https://www.gameskinny.com/i0ll7/dredge-fishing-guide-how-to-catch-fish)); bigger, more valuable fish take more tiles in stranger shapes ([TheGamer](https://www.thegamer.com/dredge-review/)). Reviewers compare it to Tetris and to Resident Evil 4's case.
- **Equipment shares the space.** Rods, engines, lights, nets and pots sit in the same grid, so the player chooses between better gear and room for fish ([PC Gamer](https://www.pcgamer.com/dredge-review/)). Rods take 2 to 4 slots, and each rod only catches some kinds of water ([Gamepressure](https://www.gamepressure.com/dredge-pc/all-rods/za10a53)).
- **Turning.** Pieces turn in 90-degree steps while being placed (right mouse button, or the shoulder buttons on a controller).
- **Upgrades make room.** Upgrading the boat expands the hold ([Wikipedia](https://en.wikipedia.org/wiki/Dredge_(video_game))).
- **Time pauses while you pack.** Dredge's clock stops while you find room for a catch, which reviewers called a nice touch ([NME](https://www.nme.com/reviews/dredge-review-3418763)). Worth copying once our clock exists ([issue #48](https://github.com/Deovandski/Sinoi-the-fisherman/issues/48)).
- Fish in Dredge also go stale and rot over time. **Not copied:** here the pressure is energy and the trip's cost, not a clock.

## The design (proposal, except where marked)

- **A grid of cells**, starting at 9 x 9 in the test screen (**decided**). One cell is 16 px on screen, the size of a fish icon, so the grid is 144 px wide: it fits the 180-wide screen with room to spare, and 16 px cells match the art grid.
- **Every item has a shape**, written as rows of `X` in the data: each fish's `shape` in `game/data/fish.json`, and gear's in its own data next ([#45](https://github.com/Deovandski/Sinoi-the-fisherman/issues/45)). The first shapes follow the real fish's build:

| Fish | Shape | Cells |
| --- | --- | --- |
| Karkoi (carp) | `XX` / `XX` | 4 |
| Bagnazu (catfish) | `XXX` / `XX.` | 5 |
| Sanbi | `XXX` / `XXX` | 6 |
| Magatum (tuna) | `XXXX` / `XXX.` | 7 |

- **A catch arrives in the hand** (the box under the grid), like Dredge's catch waiting to be placed. Several can wait; the hand shows the next and "+2 more".
- **Packing by touch:**
  - **Drag** a piece from the hand or the grid. It **floats 20 px above the finger**, the same idea as the fight box's offset touch, so the finger never hides where it's going. The cells it would land on light **green** where it fits and **red** where it doesn't.
  - **Let go** to drop it. A bad drop puts it back where it was; dropping on the hand puts it back in the hand.
  - **Drops guess what the player meant** ([#190](https://github.com/Deovandski/Sinoi-the-fisherman/issues/190); Deo: quick drags to the corners weren't landing, so the system should "guess" more from the hovering). A piece let go a little past an edge or corner, or partly over another fish, snaps to the nearest spot it fits, up to 1.25 cells away, and the green cells show that spot while dragging. A quick flick that ends somewhere it can't go lands where it last showed green, if that was in the last quarter second. Whether it goes back to the hand is judged by where the piece is, not the finger (the finger is 20 px under the piece, so on the bottom row it used to be over the hand already). Dragged well off the grid and held there, it still goes back. `SNAP` and `HOVER_MS` in `backpack_view.gd`.
  - **Tap** a piece to select it; then **Turn** (clockwise; in the grid only if it still fits there) or **Throw back**. With nothing selected, the buttons act on the piece in the hand.
  - **While dragging, a tap with a second finger turns the piece.** Two fingers of one hand, as the fight box allows.
- **Throw back** removes the fish: no pearls (**decided**).
- **A bigger backpack costs pearls** (**decided**). If a backpack shrinks or a save changes, anything that no longer fits goes back to the hand instead of vanishing.
- **The play backpacks** ([#192](https://github.com/Deovandski/Sinoi-the-fisherman/issues/192); Deo, 2026-12-03: "reduce the default backpack size to hold 4 sanbi fish. The rest is done through upgraded by purchasing better quality backpack on the market"). Sinoi starts with a **Woven backpack, 7 x 4** (6 x 4 until gear took cells, [#45](https://github.com/Deovandski/Sinoi-the-fisherman/issues/45)): his rod upright in the last column, and beside it exactly 4 Sanbi (3 x 2 each); a fifth doesn't fit either way round. Every market sells the bigger ones, in the market's Backpacks list; buying one keeps every fish where it was. With 10 energy a day, the starting backpack is now what limits a trip, until he buys a bigger one. The names, sizes past the first and prices are Claude's first guess (`bags` in `data/backpack.json`); how many Sanbi each holds was worked out by trying every packing:

| Backpack | Size | Sanbi | Pearls |
|---|---|---|---|
| Woven | 7 x 4 | 4, with the starter rod | (the start) |
| Canvas | 6 x 6 | 6 | 120 |
| Leather | 8 x 6 | 8 | 300 |
| Oilskin | 9 x 8 | 12 | 600 |
| Voyager's | 9 x 9 | 13 | 1000 |

  **Saddlebags** ([#279](https://github.com/Deovandski/Sinoi-the-fisherman/issues/279)): an Egua adds rows under whatever backpack he has, one for a child and two for an adult (Deo: "add backpack slot too. Makes sense for the price"); selling it takes them away, so the counter asks him to empty them first. **Camps** are gear pieces too (2 x 1 to 3 x 3), and he can carry more than one ([chapter 09](09-world-map.md#camps-eguas-and-ways-to-travel)).
  Which one he has is `play.bag` in the save (version 26). An older save's 9 x 9 backpack loads at 7 x 4, and the fish that don't fit wait in the hand. `scripts/backpack/bags.gd`.

### In the game (proposal)

After a catch, **Keep** (the catch dialog, [chapter 07](07-fishing-scene.md#the-catch-dialog)) opens the backpack with the fish in the hand. The player packs it, or makes room by throwing others back, or throws it back instead. The fishing clock (when it exists) waits while the backpack is open, as in Dredge. Back in town, the market buys what's in the backpack. Whether fish size changes a fish's shape (a 200 cm Magatum taking more cells than a 60 cm one) is open.

## Tabs, and one sheet in the middle (built, [#307](https://github.com/Deovandski/Sinoi-the-fisherman/issues/307))

Deo, 2026-12-05, on the pack's buttons sitting at the bottom of the screen: "Make a proposal for a better UX on this, and take into account the different backpack sizes". Then: "What if we handle the backpack sizes getting bigger by having a tabbed approach? Each backpack upgrade adds additional tabs. That way the backpack size is always constant and allow the user to sort between screens as well. They would be able to sort the backpack whichever way they chose, and paint the tabs to whatever color they want." He picked one more tab per backpack, each costing more than the last ("A bit more than a flat curve increase"), one saddlebag tab for a child Egua and two for an adult, and layout B, centred: "Go with B but can you add do gap in the bottom so the buttons are not so far down? Like center on screen?"

- **Every tab is 7 x 4**, the Woven backpack's size. The longest piece (the Hash Fihi, 7 cells) fits lying down, and a piece always sits inside one tab. In code, the backpack is its tabs stacked (`Backpack.page_rows`: a 3-tab backpack is 7 x 12, rows 0-3 the first tab).
- **Backpacks are tabs** (`data/backpack.json`: `tab`, and each bag's `tabs`): Woven 1, Canvas 2 (150), Leather 3 (350), Oilskin 4 (700), Voyager 5 (1,250). Each tab costs more than the last: +150, +200, +350, +550. **Egua saddlebags** are tabs too: +1 for a child, +2 for an adult (`data/eguas.json`: `tabs`).
- **The tab bar** sits over the grid: a tab each, in its colour, with its number and a dot when it holds a fish. The open tab is raised and ringed in gold, and the grid's frame takes its colour.
  - **Tap** a tab to open it.
  - **Tap the open tab** to paint it, from 8 colours of the game's palette or plain (`TabPalette`). The colours are saved as `play.tab_colors`.
  - **Hold** a tab for what's in it.
  - **Drag** a piece onto a tab (the finger on the tab, not the piece floating above it: a top-row piece slid sideways used to land in another tab, [#309](https://github.com/Deovandski/Sinoi-the-fisherman/issues/309)) and it drops into that tab's first free spot (trying each turn). In the market, a piece dragged from the stall onto one of your tabs goes into that tab, and the view opens the tab where a piece lands. Hold it over the tab a moment and the tab opens, so you can place it exactly. Sorting is the player's: nothing sorts itself.
- **The fishing pack is one sheet in the middle of the screen** (`PackOverlay`). It holds the title (which tab, and its cells), the tab bar and one tab, the hand, then Turn | Throw back and Done right under them. The dimmed fishing scene shows above and below, and the sheet is the same size for every backpack.
  - Throw back and Turn are greyed out until there's something to throw or turn.
  - Done says "Pack the fish first" while a fish waits in the hand.
- **The market's sheet** has the stall tabs, the counter, your backpack (one tab, with its tab bar) and All fish | Deal, in the middle of the space under the title and hearts.
  - A tap sends a piece into the tab you're looking at first.
  - "All fish" takes fish from every tab.
  - The Backpacks stall shows each bag's tabs as little pictures ("3 tabs").
- **Saves:** version 36 (`docs/SAVE_FORMAT.md`). An older save's pieces load into the tabs where they fit, and the rest wait in the hand.
- Tests: `test_backpack.gd` (tabs in the model and the view), `test_camps_eguas.gd` (saddlebag tabs), `test_save_manager.gd`.

![The fishing pack and the market with a 4-tab backpack (Leather and a child Egua), in English, Arabic and German.](img/2026-12-05-backpack-tabs.png)

## The Pocket: what Sinoi uses by himself (built, [#510](https://github.com/Deovandski/Sinoi-the-fisherman/issues/510))

Deovandski, 2026-12-11: "No need to make it manual to use. Let's have like Steen where it just auto consumed as needed for the sake of reducing micro management. Propose something on the backpack UX on Steen, and items like these so the user knows it's auto use." Claude proposed two layouts; he picked **A, Pocket + badges**.
- **The Pocket**, under the backpack's title, "Used by himself":
  - It shows Steen, as the days it lasts. It's the same chip as on the map, orange or red when he's going without.
  - Then each kind of item he uses by himself, gold, with how many he carries: Cut Bait and Rakuja Gel, the items with a `use` in `junk.json`.
  - Tapping or holding a chip says when he uses it.
- **What's in use now:** a green line under the chips, such as "Bait on the hook: 2 bites left." or "Rakuja gel on the reel.".
- **In the grid,** those items keep their cells and still sell. Each gets a gold **A** tag in its top-right corner, here and at the market, and holding one says when he uses it.
- **Option B, not picked:** the items leave the grid and live in the Pocket like Steen, with no room taken, sold from the Pocket and capped.
- **Code:** `Pocket` (`scripts/backpack/pocket.gd`) builds the row with `NoticeChips`. `PackOverlay` shows it, and `BackpackView` draws the tag. The icons (`auto`, `cut_bait`, `rakuja_gel`) are drawn in `HudIcons`.

![The backpack with the Pocket: Steen for 5 days, 2 cut baits and a Rakuja gel, "Bait on the hook: 2 bites left.", and the A tags in the grid.](img/2026-12-11-pocket.png)

## The test screen

![The backpack test in the web build: a Magatum and a turned Karkoi packed in the 9 x 9 grid with a Karkoi waiting in the hand (left); a Karkoi dragged above the finger, its landing cells lit green (right).](img/2026-12-02-backpack.png)

**Home › Debug › Backpack test** (on the title screen as *Backpack: pack your catch* before 0.2).

- **Top:** a size picker (9 x 9, 7 x 7, 5 x 5, 9 x 6), then Back, "11/81 cells, ~10 pearls" (what's packed is worth, at each fish's average price), and Copy (the grid as text: `M`, `K`, `.`).
- **Middle:** the grid, and the hand under it.
- **Bottom:** "Add Karkoi" and "Add Magatum" (Deovandski's two fish to start; `game/data/backpack.json` lists the sizes and fish), then Turn, Throw back and Empty.
- What's packed is kept in the save (`playtest.backpack`, save format v10).

## Art

Each fish needs **backpack art the size of its shape**, 16 px per cell (a Magatum's is 64 x 32, with its empty corner left clear), drawn so it still reads when turned. Until then the prototype shows the 16 px icon in the middle of the piece. The cell, the piece's frame and the green and red highlights are UI-kit pieces.

## How it's built

- `scripts/backpack/backpack.gd` (`Backpack`): the grid model. Shapes, turning, fitting, the hand, saving. No drawing.
- `scripts/backpack/backpack_view.gd` (`BackpackView`): draws it and handles touch; reusable in the game's catch flow.
- `scripts/backpack_test.gd`, `scenes/backpack_test.tscn`: the test screen; `data/backpack.json`: its sizes and fish.
- `tests/test_backpack.gd`: shapes (every fish's fits 9 x 9 and is one piece), turning, fitting and overlaps, 16 carp packing a 9 x 9, saving and shrinking, and dragging, bad drops, the drop guess at edges, corners and quick flicks, tapping, turning and the second-finger turn in the view.

## Open questions

- ~~Whether a boat adds room?~~ No (2026-12-18, above). Backpack sizes and prices were settled in #192.
- ~~Gear shapes~~ Built in [#45](https://github.com/Deovandski/Sinoi-the-fisherman/issues/45) (`gear.json`).
- ~~Does a bigger fish take more cells?~~ Yes: each fish's shape follows its build (#44), and size shows in its quality and price.
- ~~Where you sell~~ Fish by fish: the market sells what you pick, and the rest stays packed for a better market (#60).
