# 18 — The fishing fight

Approved January 2, 2027 by Deovandski ("holy shit we're cooking! New fishing fight: 1A, 2A, 3A, 4A, 5A, 6A, 7A, 8A, 9A. Approved!"), from [the proposal he could play](https://claude.ai/artifact/QKBQwJe3roWCwNq8cdSxvB). Research by Deovandski and Claude. **Status: step one of the build order is built, in Dev Mode only; he played it the same day and asked for the reel and an earlier turn sideways, which are in it now.** On a trip, fish still fight as [chapter 06](06-fish-fights.md) says until he has played it.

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
| Light | Up and down, left and right | 14 (the two weakest, Hotasol and Sabala, only go up and down) |
| Medium | And the first diagonal | 24 more |
| Heavy | And the other diagonal | 33 more |
| Heavy sapphire | Any way: legends leave the lines for open water | The legends |

- **Sideways comes early** (Deovandski, 2027-01-02, after playing step one: "I think we should introduce the shift from vertical to horizontal earlier on"). Read both ways: the light rod already follows it, so the third fish of the list does it, and in a fight the first turn comes after about 4 seconds. It was the medium rod's until then, and the heavy rod had both diagonals.
- **The turn.** The next line shows in yellow for about a second, the fish comes to the middle, and the bar swings onto it. Nothing is judged while it swings, and the fish makes a run right after.
- **Marks on the gauge.** There's one for each line past the first. The gauge waits at a mark until the fish has turned onto a line it hasn't used, so nobody lands a fish without following all its lines.
- **A line the rod can't follow** goes red, strains and snaps, and the card says why: "It ran on a diagonal. Only a medium rod or a heavy one can follow."
- **The hook has a little weight.** It follows a finger, a mouse, a stick and the arrow keys the same way, so no hand has the better one. A mouse needs no press.
- **Strength, 1 to 100,** is the average of the fish's difficulties in `fish.json`, so the balancing so far carries over. A legend has half as much again, up to 100.
- **Six ways to swim:** steady (end to end), wanderer, darter (short bursts), sinker, riser and bolter (waits, then runs). Hash fish swim as their plain fish do.
- **It's drawn in the scene's own water and colours.** The tailor's looks, the LCD among them, are for the side games.

## The reel

Deovandski, 2027-01-02: "introduce a new mechanic of 'Pull in' the reel". A strip beside the box is the spool: **spin it down to pull the fish in, up to give it line**. It's there from the first fish, and plays with the other hand.

| The fish asks | The strip shows | From strength |
| --- | --- | --- |
| Nothing: reel in as you like | One blue arrow down | Up to 20 (8 of the 71 fish) |
| Hold the reel still | Two bars | 21 |
| Reel in slowly | One arrow down | 21 |
| Give it line | One arrow up | 30 |
| Reel in fast | Three arrows down | 40 |
| Give line, fast | Three arrows up | 58 |

- **His words:** "for the easy fish the user can just 'pull' at will"; "a half state where the use should not pull or let line go", after Reel Spin, which turns one way and then the other; and "intensity as a factor to differentiate slower vers fast pulls". Holding still isn't in Reel Spin; the turning round is.
- **What it does to the gauge.** Pulling as it asks fills it on top of the hook, more when it's fast. Holding and giving line fill nothing, they keep the line safe. The wrong way, or too fast, strains the line: the strip goes red and the gauge drops. Too little of a pull costs nothing and brings nothing.
- **When it changes.** Every 2 to 4 seconds, pulling and not pulling take turns, each with a second or so to change over (a better reel gives a little more). Never while the bar is about to turn; right after a turn the fish runs, so it never asks for a pull then.
- **Who turns it:** the right thumb on the strip, which is Ice Jig's track with a spool on it; the mouse's wheel, or a drag on the strip; the right stick; or S and W, with Shift for fast, which also work while a mouse or a trackpad has the hook.
- **Trackpads** (Deovandski, 2027-01-02: "trackpads which is like mouse but worse so scrolling does not work"). One hand can't move the pointer and scroll at once, so a trackpad gets W and S on the strip, the one to press lit. A pointer that hasn't scrolled yet gets them too, because the keys work with either.
  - **Which one it is can only be guessed.** Browsers don't tell a page (the W3C has open requests for it, [pointerevents #462](https://github.com/w3c/pointerevents/issues/462)), and Godot doesn't either. `PointerGuess` (`scripts/autoload/pointer_guess.gd`) goes by how a scroll starts: a wheel in whole notches, two fingers with a few pixels. It's wrong for some: a mouse with a smooth wheel, an old trackpad that sends notches, a Mac's mouse.
  - **The player overrules it** in Settings › Controls › Mouse or trackpad: Automatic (it says what it found), Mouse or Trackpad.
  - Some laptops pause the trackpad while a letter key is down, so nobody rests a palm on it by accident. To look at in the playtest.
- **Its side is the turning hand's** (Deovandski, 2027-01-02): left for a mouse, a trackpad and the keyboard, where W and S are; right for a thumb and the right stick (left with Swap the sticks). Left-handed layout turns that round. Settings › Controls › Side of the reel sets it to Left or Right for good.
- **Automatic reel** (Settings › Accessibility) turns it by itself, and so does One-hand play on a touch screen. Its row shows in Settings only in Dev Mode until the fight is on trips.
- It isn't Hold to play: that helps the hook, and leaves the thumb on the strip alone.

## What each piece of gear does

| Piece | On the bar |
| --- | --- |
| Rod weight | The lines he can follow |
| Rod ball | The gauge drops up to 30% slower outside the bar |
| Reel | The bar runs up to 18% slower, and there's up to 0.2 s more to change over when the fish asks for something else |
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
- **The reel** is `LineReel` (`scripts/fight/line_reel.gd`). Any game can have such a strip: `FightMode.strip_part()` and `draw_strip()`, with the thumb in `fingers`, the wheel in `wheel()` and the second stick in `pad_second()`; the box gets narrower to make room.
- **The fight** is a mode of the fight box (`scripts/fight/modes/line_fight.gd`), marked `"dev": true` in `fight_modes.json`. That keeps it out of every list of fish games, the website's among them, until fish use it. The box shows the scene behind it (`FightMode.draws_water()`).
- **Accessibility:** Generous timing widens the bar. Hold to play lets the hook find the bar while a finger, the mouse's button or A is held. Reduce flashing and motion turns the bar at once. High contrast draws the bar in white on the plain dark box. Automatic reel turns the reel. Left-handed layout puts it on the other side. Game speed works as in every game.
- **What a pretend player says.** A steady one, who reacts late and drifts, lands at least half the time 14 of the 71 fish with day-one gear, 38 with the Amethyst set, 70 with Aquamarine and all 71 with Sapphire. One who never touches the reel lands about 9, 21, 45 and 63, so it matters most while his gear is modest. No person has played these numbers yet.
- **Tests:** `tests/test_line_fight.gd` (`-- reach` prints that table again).

Still to look at in the playtest: how the swing onto a diagonal feels, whether the hook has too much weight or too little, whether two hands at once are fun or too much, how fast a fast pull has to be with a thumb, a wheel and a stick, and whether a fish is too hard or too easy for its gear.
