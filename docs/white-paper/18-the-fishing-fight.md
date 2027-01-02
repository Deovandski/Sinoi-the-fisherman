# 18 — The fishing fight

Approved January 2, 2027 by Deovandski ("holy shit we're cooking! New fishing fight: 1A, 2A, 3A, 4A, 5A, 6A, 7A, 8A, 9A. Approved!"), from [the proposal he could play](https://claude.ai/artifact/QKBQwJe3roWCwNq8cdSxvB). Research by Deovandski and Claude. **Status: step one of the build order is built, in Dev Mode only.** On a trip, fish still fight as [chapter 06](06-fish-fights.md) says until he has played it.

## The idea

Deovandski had it in college: Stardew Valley's fishing, on more than one line. Up and down at first, then left and right, then the diagonals, with different fish on each. The LCD games work well for the side content, but on the line they feel disconnected, and fishing "seems to just be missing something". So every fish gets one fight that grows with Sinoi: "basically being Stardew Valley, but on steroids".

- **The rod decides the directions.** It sets how many degrees of freedom he has, and a fish that needs more is lost.
- **The bobber decides how thick the bar is**, where the hand has to be.
- **Bait and tackle** decide what bites, and how fast the bar moves.
- **Progress and difficulty are things you see**, from one fish to the next.

## How it's played

A line runs through the water. The fish drags a bar along it, and the hook has to stay inside the bar. In the bar the gauge fills, a third faster in its gold middle; outside, it drains.

| Rod | Lines | Fish |
| --- | --- | --- |
| Light | Up and down | 14 |
| Medium | And left and right | 24 more |
| Heavy | And both diagonals | 33 more |
| Heavy sapphire | Any way: legends leave the lines for open water | The legends |

- **The turn.** The next line shows in yellow for about a second, the fish comes to the middle, and the bar swings onto it. Nothing is judged while it swings, and the fish makes a run right after.
- **Marks on the gauge.** There's one for each line past the first. The gauge waits at a mark until the fish has turned onto a line it hasn't used, so nobody lands a fish without following all its lines.
- **A line the rod can't follow** goes red, strains and snaps, and the card says why: "It ran sideways. Only a medium rod or a heavy one can follow."
- **The hook has a little weight.** It follows a finger, a mouse, a stick and the arrow keys the same way, so no hand has the better one. A mouse needs no press.
- **Strength, 1 to 100,** is the average of the fish's difficulties in `fish.json`, so the balancing so far carries over. A legend has half as much again, up to 100.
- **Six ways to swim:** steady (end to end), wanderer, darter (short bursts), sinker, riser and bolter (waits, then runs). Hash fish swim as their plain fish do.
- **It's drawn in the scene's own water and colours.** The tailor's looks, the LCD among them, are for the side games.

## What each piece of gear does

| Piece | On the bar |
| --- | --- |
| Rod weight | The lines he can follow |
| Rod ball | The gauge drops up to 30% slower outside the bar |
| Reel | The bar runs up to 18% slower |
| Bobber | The bar is 3, 6, 9 or 12 units wider, of 120. This replaces "Tackle doesn't ease a fight" (2026-12-24) |
| Sinoi's level | One unit wider every 2 levels, up to 8 |

The bar starts at 24 of 120 (20%; Stardew's covers 17% at level 0) and ends at 44 (37%).

Prices wait for his first playtest, and go with the economy ([#1094](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1094)).

## What stays

Watching the float, the hooking skill, Read the Water, bait, energy and the fish's lore skills. Net It stays as the landing of every fish of 1 m or more.

## Where the 29 fish games go

None is deleted. Fourteen have a second home in the game already and only leave the line; the others get a place that fits what Sinoi is doing. A few at a time, in step five.

| Game | New home |
| --- | --- |
| Slide Guide | The open water fight with legends, its idea only: its code stays as it is (Ready) |
| Net It | Stays on the line: the landing of every fish of 1 m or more |
| Wake Trail | A game on Itanema's own handheld, played with her to lift her mood |
| Shake Rub | The Monica Swarm on the road: shake the butterflies off |
| Deep Drop | The Cliff Walk at Waterfall: climb down between falling rocks |
| Glow Spear | A hunt with the Cruro hunters on the road, for standing with them |
| Chum Line | Feeding the fish in the tank at home |
| Tempt the Fish | The giant Sanbi on the road: stare back until it swims off |
| Bow to It | A new event at a ford: a Tarukapa splashes past |
| Lean and Drag | Tug-of-war at the village festival |
| Pump and Reel | The bilge pump, after a wave cracks the hull |
| Off the Rocks | A paid job on the Deltacross ferry |
| Four Rods | Fishing with the off-duty guards |
| Down and Back | Pearl diving in the Cruro swamps, a paid job |
| Fake Lips | Which cup hides the pearl, in taverns and at the festival |
| Reel Spin, Harpoon Swing, Cast Length, Slingshot Cast, Fish Catch Fish, Twin Drift, Depth Lane, Shadow Taps, Weed Cut, Ice Jig, Knot Tying, Leap Run, Wave Ride, Net Sweep | The land and craft games that already run on them ([chapter 13](13-land-games.md)) |

Knot Tying leaves the line too, and keeps its two craft games. That replaces his ruling of 2026-12-12 ([#692](https://github.com/Deovandski/Sinoi-the-fisherman/issues/692)).

## The build order

1. **The fight, in Dev Mode only.** Built. He plays it on his phone and with a controller, and nothing after this starts before he has. "If the swing onto a diagonal isn't fun there, the rest doesn't matter."
2. Rods, reels, bobbers and level on the bar.
3. Sanbi's 16 fish, as a real first hour of play.
4. Every fish, with its lines and strength in the Journal, on the map, in the shop and on the catch card.
5. The side games move to their new homes, a few at a time. Every Trick ("Land a fish with every fish game") needs a new goal by then ([#961](https://github.com/Deovandski/Sinoi-the-fisherman/issues/961)).
6. The rest of the white paper, the magazine, the Field guide and the translations.

## Step one, as built

- **Where:** Dev Mode › Games › New fishing fight (`scripts/line_test.gd`). Pick any fish, weakest first, or a legend; one of four sets of gear; and another rod if you like. After each fight the card offers the next thing to try: a stronger fish, an easier one, or the rod that can follow. The save is never touched.
- **The numbers** are all in `game/data/line_fight.json`, and `LineRules` (`scripts/fight/line_rules.gd`) turns a fish and a set of gear into what the fight needs. The bobbers are only in that file: none can be bought yet.
- **The fight** is a mode of the fight box (`scripts/fight/modes/line_fight.gd`), marked `"dev": true` in `fight_modes.json`. That keeps it out of every list of fish games, the website's among them, until fish use it. The box shows the scene behind it (`FightMode.draws_water()`).
- **Accessibility:** Generous timing widens the bar. Hold to play lets the hook find the bar while a finger, the mouse's button or A is held. Reduce flashing and motion turns the bar at once. High contrast draws the bar in white on the plain dark box. Game speed works as in every game.
- **What a pretend player says.** A steady one, who reacts late and drifts, lands at least half the time 13 of the 71 fish with day-one gear, 37 with the Amethyst set, 68 with Aquamarine and all 71 with Sapphire. No person has played these numbers yet.
- **Tests:** `tests/test_line_fight.gd` (`-- reach` prints that table again).

Still to look at in the playtest: how the swing onto a diagonal feels, whether the hook has too much weight or too little, and whether a fish is too hard or too easy for its gear.
