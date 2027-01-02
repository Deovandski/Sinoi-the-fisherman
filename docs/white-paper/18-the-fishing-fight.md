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

Deovandski, 2027-01-02: "introduce a new mechanic of 'Pull in' the reel". Turn it one way to **reel the fish in**, the other way to **let line out**, or hold it still. It's there from the first fish, and plays with the other hand.

The first one was a strip with arrows pointing up and down, and a playtester read them as a way to move inside the fight box. So since [#1210](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1210) it's **a real reel that turns**: a spool with its handle, the line running from it to the hook, and round arrows on its rim. ([The proposal](https://claude.ai/artifact/S4Q4sMJysXYKjcPhJgTrNk), ten questions, all answered A: "Agreed on all of it".)

| The fish asks | The reel shows | The plate says | From strength |
| --- | --- | --- | --- |
| Nothing: reel in as you like | One blue round arrow | Reel in as you like | Up to 20 (8 of the 71 fish) |
| Hold the reel still | Brakes on the rim | Hold still | 21 |
| Reel in slowly | One round arrow | Reel in | 21 |
| Let line out | One round arrow the other way | Let out | 30 |
| Reel in fast | Three round arrows | Reel in, fast! | 40 |
| Let line out, fast | Three the other way | Let out, fast! | 58 |

- **His words:** "for the easy fish the user can just 'pull' at will"; "a half state where the use should not pull or let line go", after Reel Spin, which turns one way and then the other; and "intensity as a factor to differentiate slower vers fast pulls".
- **What it does to the gauge.** Reeling in as it asks fills it on top of the hook, more when it's fast. Holding and letting out fill nothing, they keep the line safe.
- **When it changes.** Every 2 to 4 seconds, reeling in and not reeling in take turns, each with a second or so to change over (a better reel gives a little more). Never while the bar is about to turn; right after a turn the fish runs, so it never asks to be reeled in then.
- **The bar calms down while he reels in**, to a third of its speed, so two hands never have to be quick at once.
- **The line shows what it's doing:** it's drawn from the reel to the hook, and the spool fills up as the fish comes in.

### Who turns it

| Playing with | Turns the reel | Beside the reel |
| --- | --- | --- |
| A mouse | The wheel | A wheel that rolls |
| A trackpad, or the keyboard | S reels in, W lets out, Shift for fast | The two keys, the one to press lit |
| A controller | The stick on the reel's side, in circles | A stick going round |
| A controller, Two buttons | The triggers: R2 reels in, L2 lets out, deeper is faster | The two triggers |
| A finger, Circles | The thumb going round anywhere in the corner, at any size | The ring it's drawing |
| A finger, Two buttons | Let out and Reel in, held; a tap and then a hold is fast | The two buttons |
| A finger, Slide up and down | The thumb on a track, as in Ice Jig: down reels in | The track |
| By itself | Nobody | |

- **Turning the reel** (Settings › Accessibility; Deovandski, 2027-01-02: "We give the user the option for the reel thumb to switch between circles anywhere, two buttons and slide up and down on accessibility and even auto play"): Circles, Two buttons, Slide up and down, or By itself. Hold to play picks the buttons where it was on Circles, and One-hand play on a touch screen turns the reel by itself. The row shows in Settings only in Dev Mode until the fight is on trips.
- **No room is lost on a phone.** Held upright, the reel and its thumb's corner sit in a deck under the box. On a wide screen they're beside it.
- **Trackpads** (Deovandski, 2027-01-02: "trackpads which is like mouse but worse so scrolling does not work"). One hand can't move the pointer and scroll at once, so a trackpad gets S and W. A pointer that hasn't scrolled yet gets them too, because the keys work with either.
  - **Which one it is can only be guessed.** Browsers don't tell a page (the W3C has open requests for it, [pointerevents #462](https://github.com/w3c/pointerevents/issues/462)), and Godot doesn't either. `PointerGuess` (`scripts/autoload/pointer_guess.gd`) goes by how a scroll starts: a wheel in whole notches, two fingers with a few pixels. It's wrong for some: a mouse with a smooth wheel, an old trackpad that sends notches, a Mac's mouse.
  - **The player overrules it** in Settings › Controls › Mouse or trackpad: Automatic (it says what it found), Mouse or Trackpad.
  - Some laptops pause the trackpad while a letter key is down, so nobody rests a palm on it by accident. To look at in the playtest.
- **Its side is the turning hand's** (Deovandski, 2027-01-02): left for a mouse, a trackpad and the keyboard, where W and S are; right for a thumb and a controller. The stick on that side turns it and the other moves the hook, so moving the reel moves its stick too. Left-handed layout turns that round. Settings › Controls › Side of the reel sets it to Left or Right for good.

### The line can snap

Deovandski, 2027-01-02: "I need you to add line strength and to actually have the line flash yellow into red", and "if they do not take action, it actually snaps and the fish gets loose".

- **What strains it:** turning the reel the wrong way, turning it too fast, and not reeling in when the fish asks for it, which strains it half as quickly. A weak fish's line lasts 6.5 seconds of that, the strongest one's 2.6.
- **What mends it:** turning the reel as the fish asks gives back about a seventh of its strength a second.
- **What he sees:** the line turns yellow at 45% of its strain, then blinks red from 75%, the reel shakes, a creak sounds ("The line strains!" as a caption) and a controller rumbles. Then it snaps, and the card says why. With Reduce flashing and motion it holds red instead of blinking; in High contrast it goes from grey to white.
- **The strain is on the line, not the gauge.** Before, a wrong turn made the gauge drop; now the gauge is the hook's and the reel's pull, and the line has its own end.
- On a trip a snap will cost the fish and 20 m of line.

### Decided, and built after the playtest

The ten answers of [#1210](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1210) cover these too. They come once he has played the reel and the snap in Dev Mode:

- **Four lines**, "different line weights that gives more head room" with the tough fish, of different strength and weight, sold at the market and kept in the backpack, where they take room. Names, prices and numbers are first guesses.
- **Running out of line:** a snap costs 20 m, and with no line there's no fishing. With no pearls either he borrows, or makes a vine line from 2 Rubbery Vines.
- **Cheap lines tangle**, "a common fisherman frustration": on the cast (untie it with Knot Tying, or cut it) and on the reel (let line out to free it).
- **Steen:** the longer Sinoi goes without chewing it, the more often a cheap line tangles.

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

1. **The fight, in Dev Mode only.** Built, with the reel that turns and the line that snaps. He plays it on his phone and with a controller, and nothing after this starts before he has. "If the swing onto a diagonal isn't fun there, the rest doesn't matter."
2. Rods, reels, bobbers and level on the bar.
3. Sanbi's 16 fish, as a real first hour of play.
4. Every fish, with its lines and strength in the Journal, on the map, in the shop and on the catch card.
5. The side games move to their new homes, a few at a time. Every Trick ("Land a fish with every fish game") needs a new goal by then ([#961](https://github.com/Deovandski/Sinoi-the-fisherman/issues/961)).
6. The rest of the white paper, the magazine, the Field guide and the translations.

## Step one, as built

- **Where:** Dev Mode › Games › New fishing fight (`scripts/line_test.gd`). Pick any fish, weakest first, or a legend; one of four sets of gear; and another rod if you like. After each fight the card offers the next thing to try: a stronger fish, an easier one, or the rod that can follow. The save is never touched.
- **The numbers** are all in `game/data/line_fight.json`, and `LineRules` (`scripts/fight/line_rules.gd`) turns a fish and a set of gear into what the fight needs. The bobbers are only in that file: none can be bought yet.
- **The reel** is `LineReel` (`scripts/fight/line_reel.gd`): what the fish asks, how it turns and the line's strain. `ReelView` (`scripts/fight/reel_view.gd`) draws it, from `ui/fishing_reel_<radius>` (`build_fishing_reel()` in `tools/mock_art.py`), and `SpinReader` (`scripts/fight/spin_reader.gd`) turns circles of a thumb or a stick into speed. Any game can have such a strip beside the box, or a deck under it: `FightMode.strip_part()` and `draw_strip()`.
- **The fight** is a mode of the fight box (`scripts/fight/modes/line_fight.gd`), marked `"dev": true` in `fight_modes.json`. That keeps it out of every list of fish games, the website's among them, until fish use it. The box shows the scene behind it (`FightMode.draws_water()`).
- **Accessibility:** Generous timing widens the bar. Hold to play lets the hook find the bar while a finger, the mouse's button or A is held. Reduce flashing and motion turns the bar at once. High contrast draws the bar in white on the plain dark box. Turning the reel has four ways, one of them by itself. Left-handed layout puts it on the other side. Game speed works as in every game.
- **What a pretend player says.** A steady one, who reacts late and drifts, lands at least half the time 14 of the 71 fish with day-one gear, 38 with the Amethyst set, 68 with Aquamarine and all 71 with Sapphire. One who leaves the reel alone snaps the line on a Sanbi. No person has played these numbers yet.
- **Tests:** `tests/test_line_fight.gd` (`-- reach` prints that table again).

Still to look at in the playtest: how the swing onto a diagonal feels, whether the hook has too much weight or too little, whether two hands at once are fun or too much, how circles feel with a thumb and a stick, how fast a fast pull has to be, whether the line snaps too soon or never, and whether a fish is too hard or too easy for its gear.
