# 02 — Design direction

Recorded November 8, 2026 from Deovandski. Items marked **decided** are settled; the rest are proposals to refine.

## Core pillar: active play

- The loop is about **catching fish**, not collecting. Some fish should be truly hard to catch, as in Stardew Valley.
- No gacha, idle or collection-driven progression.

### Direction without rails (decided 2026-12-13, [#732](https://github.com/Deovandski/Sinoi-the-fisherman/issues/732))

From Deo's engagement mechanics review ([the research note](research/2026-12-13-engagement-mechanics.md)): the game gives direction without pushing the player down one path. "The idea of the game here is to not got rail the user towards something. It should let them explore."

- **Approved:** a Quests list in the Journal, game-made and player-made, any of them ignorable (#723); a nudge to the first catch, then the player is let loose (#724); about 20 fishing competitions a year all over the map (#725); the Journal, XP and merchant hearts carried into a new game (#726); a picture of Sinoi with his catch (#727); legend rumours that become quests (#728); a Home in Sanbi with Itanema (#729); cloud saves (#730); Dev Mode blocking achievements (#731).
- **Turned down, so it isn't proposed again:** people's requests and bonds ("already have that", Sinoi doesn't care for requests), mastery stars for each fish, yearly chapters ("Too much scope for this game"), grades for each fight ("Too many games does that, it's cliche"), a welcome-back recap ("the game already does tell that plainly"), a daily challenge with leaderboards ("It's cliche"), leaderboards, Steam Workshop and trading cards.
- **Patterns to avoid**, all of them (Deo: "On the patterns to avoid, I have all that connected because I hate those patterns as well."): real-time timers, login rewards and streaks, content gone forever if missed, lottery-style spending, padding, endless treadmills, social obligation and nagging notifications.

## References

- **Stardew Valley — closest to the idea.** The loop centers on the catch, and some fish are hard to land. We also borrow its **bait and tackle system** and their effects.
- **Clash of Critters — rejected as a model.** Too gacha, and actual play isn't varied enough; its loop centers on collecting.
- **osu! and Project Diva (rhythm games) — inspiration for the fight input and the forgiveness settings.** Mechanics only, never names or assets.

## The fight box (decided)

- The fight happens in a **2D box that works like a trackpad**. It replaces Stardew's single bar; vertical, horizontal and diagonal sliders become path shapes inside the box.
- The player fights the fish by **sliding finger(s) across the box**, combined with tap and release, flicks, holds and other gestures, in the style of osu!.

### Fingers and hands (decided)

- **Start of the game: one finger, one hand.**
- **Progression goes up to at most 2 fingers**, sized so the **index and middle finger of one hand** can move independently. The box stays small enough for that.
- Two hands are allowed, especially on **tablets, which are supported**, but never required.

### One box with an offset cursor (decided, 2026-12-02)

Decided by Deovandski on 2026-12-02 after playing the experiment below ([issue #39](https://github.com/Deovandski/Sinoi-the-fisherman/issues/39)): "Make it official. 1 box. 40px gap. 80%". It replaces the two-pad layout.

- **One box**, low on the screen (in thumb reach), with the meter and the live cue above it.
- **The touch counts 40 px above the finger** (about 13 mm on a typical phone), so the finger rests under what it plays and never covers it. A band under the box, as tall as the gap, shows where fingers rest; a ring marks where each finger plays, with a thin line down to the finger.
- **Some modes play with no gap**, right under the finger: Reel Spin (its disc is a wide track to slide in) and Beat Notes. A mode sets this with `"gap": 0` in `game/data/fight_modes.json`. The box stays in the same place for every mode, so it doesn't jump when a fish changes mode; the band under it dims while it isn't used.
- **Every fight runs at 80% speed** for leeway: the fight's own clock, so everything moves and judges slower, including beats and timing windows. Session times stay in real seconds.
- **Changing mode** (a fish's next section) pulses the box red while the next mode is named, then flashes it yellow as play starts: the warning Lost Ref used, kept when that mode was cut ([chapter 06](06-fish-fights.md)).
- Fish, line tension and progress also sit in the upper area.
- The settings live in `"box"` in `game/data/fight_modes.json` (`gap`, `speed`); the box keeps the size it had in the two-box layout, so the modes' tuning in pixels still feels the same.

### Two-pad layout (decided 2026-11; replaced 2026-12-02)

- **Interactive pad** at the bottom of the screen, where the fingers go.
- **Shadow pad** above it that mirrors the targets, paths and finger positions, so the player watches the shadow while their fingers cover the real pad.
- Replaced by the one box above: the gap between the finger and the point it plays solves the same visibility problem with one box, and frees the room the shadow pad took.

### Experiment: one box with an offset cursor (2026-12-02, decided the same day)

Deovandski asked to try one box instead of two: the finger rests just **below** what it plays, so the gap keeps the finger out of the way and the second (shadow) box may not be needed. He saw it in Idle Obelisk Miner's Christmas event. Everything slows down 15-20% for leeway. It was built as a switch so both layouts could be played side by side (PR #38); after playing it he picked one box with a 40 px gap at 80% speed (above), and the switch was removed.

- **What it is:** the *offset cursor*, an established touch technique: a pointer drawn a fixed distance above the finger's contact point, so the finger never hides it ([Vogel & Baudisch, *Shift*, CHI 2007](https://projects.csail.mit.edu/hci-reading/papers/chi2007-vogel.pdf)). Mobile shoot 'em ups face the same problem (drag the ship and your finger covers it), and offset or relative-touch controls are what players ask for there ([TouchArcade on *Magenta Arcade*](https://toucharcade.com/2015/03/13/magenta-arcade-trailer/), [*Thumb Space* feedback](https://toucharcade.com/community/threads/thumb-space-pixel-art-shmup-launching-05-05-16.285876/)).
- **Known costs**, from the same research: the cursor can't reach the bottom edge unless the touch area extends below the box (hence the band under the box, as tall as the gap), and offset pointing is slower than direct touch for big targets (*Shift*'s study). The slowdown is meant to pay for that.
- **Absolute, not relative:** the touch counts exactly `gap` pixels above where the finger is. Relative touch (the cursor moves by how far the finger moves, from wherever it started) suits steering a ship, but several modes are "tap this spot" (Beat Notes, then also Hold Hop and Hookset), and those need an absolute point.
- **What was compared:** 2 boxes; 1 box with the finger 24, 32 or 40 px below at 85% or 80% speed; a big box (32 px, 85%) using the room the shadow box freed; and 1 box with no gap as the baseline. Results were kept per layout so they could be compared. In Lost Ref the gap went away instead of a box. After playing it (his screenshot: Reel Spin with the 40 px gap), Deovandski took the gap off Reel Spin and Beat Notes, and asked for Twin Drift's squares to stay further apart in the middle, where two fingers couldn't track them. That circling around a point you can't touch was awkward with the gap is Claude's reading *(inferred)*.

### Forgiveness and accessibility (decided)

- Timing-forgiveness settings like osu! and Project Diva, plus latency calibration (built: Generous timing, #610, and Timing offset, #941, [chapter 14](14-touch-standard.md#accessibility-610)).
- **Design intent: players beat hard fish with bait and tackle, not settings.** The settings exist for accessibility.
- Warning shown when the forgiveness settings are changed (Deovandski's wording): "Use this for accessibility, not to cheese the game! Otherwise you only have yourself to blame when you're bored" (built, [#949](https://github.com/Deovandski/Sinoi-the-fisherman/issues/949): every time Generous timing, Hold to play or a slower Game speed is switched on; the Timing offset is calibration and doesn't warn).

### Mechanic vocabulary (proposal)

Prototypes of these, plus the modes from issue #1, are in [chapter 04](04-fight-box-modes.md).

| Mechanic | Input | Fishing meaning |
| --- | --- | --- |
| Trace | Keep a finger on a moving marker along a path | Following the fish as it swims |
| Tap / release | Tap a target in its timing window, or lift on cue | Setting the hook; easing line tension |
| Flick | Fast swipe in a shown direction | Yanking against a sudden run |
| Hold / brace | Press and hold; release at the right moment | Bracing against a big pull |
| Spin | Circle a finger around a center point | Reeling in |
| Two-finger | Index + middle: two traces, or hold + trace | Hard and legendary fish only |

### Lore fish as pattern twists (proposal)

- **Sanbi:** decoy targets (fake lips and tails) that cost progress if tapped.
- **Ptaina:** ultrasonic stun briefly freezes the box. Built as the fish skill Stun ([chapter 11](11-more-modes.md)).
- **Fihi:** shock pulses; fingers must be lifted during a shock. Built as the fish skill Shock ([chapter 11](11-more-modes.md)).
- **Stardew behaviors (mixed, dart, smooth, sinker, floater)** map to path styles.

## Bait and tackle (direction decided; item list proposed)

With no seasons deciding which fish bite (the seasons came back on 2026-12-03, issue #154, but so far only change the backgrounds), **bait and region become the main levers for which fish bite** (and, since 2026-12-02, the time of day: see [Day and night](#day-and-night-decided-2026-12-02)), and **tackle becomes the main lever for difficulty**. Stardew's items, translated to the fight box (verify Stardew details against the [Stardew Valley Wiki](https://stardewvalleywiki.com/Fishing) before final balancing):

| Stardew item | Stardew effect | Fight-box version |
| --- | --- | --- |
| Bait | Fish bite faster | Shorter wait for a bite |
| Wild Bait | Chance of catching two fish | Chance of a double catch |
| Magnet | More treasure | More treasure chests during fights |
| Magic Bait | Ignores season, time and weather | Attracts any fish in the region |
| Targeted Bait | Attracts one specific fish | Attracts one species (journal completion, quests) |
| Challenge Bait | More fish, lost with each mistake | Bonus fish for a perfect fight; each miss removes one |
| Cork Bobber | Bigger catch bar | Larger targets, wider path tolerance |
| Trap Bobber | Progress drains slower when the fish escapes | Progress drains slower when off-path |
| Lead Bobber | Bar doesn't bounce | Paths don't recoil or snap back |
| Barbed Hook | Bar clings to the fish | Marker pulls gently toward your finger |
| Spinner / Dressed Spinner | Faster bites | Faster bites |
| Treasure Hunter | Treasure easier to grab | Treasure targets bigger or linger longer |
| Curiosity Lure | Rare fish more likely | Rare fish more likely |
| Sonar Bobber | Shows the hooked fish | Previews the next pattern or the species |
| Quality Bobber | Better fish quality | Better fish quality |

No gear against the Fihi's shock or the Ptaina's stun (an insulated line and ear-plugs, once proposed here): cut on 2026-12-24, when the two skills were approved.

## Rods, reels and tackle (decided 2026-12-02; built 2026-12-04)

Deovandski (2026-12-02, [#45](https://github.com/Deovandski/Sinoi-the-fisherman/issues/45)): "not every Rod can catch every fish. Just like in the dredge system but just not as complicated. I am thinking of having weight-based rods with three different tier systems. And using the same currency mechanic like pearls as the quality of the rod. In some sense the rod basically act as a way to decrease the difficulty". Tackle adds pearls, quality and rarity, and gear takes room in the backpack, so space gets tighter as Sinoi buys more.

- **Rods: 3 weights x 4 balls.** Light, Medium, Heavy decide which fish a rod can land: its own weight class or lighter. Each fish has a `weight` in `fish.json` (Karkoi and Sanbi light; Bagnazu, Magatum and the Hash Karkoi and Sanbi medium; Fihi and the other Hash fish heavy). The ball a rod is made with (Pearl, Amethyst, Aquamarine, Sapphire) sets its price and takes 0, 5, 10 or 15% off every fight's difficulty, like a night or a storm adds to it.
- **A fish too heavy for the rod snaps the line.** It shows what bit and which rod it takes, and it costs the bite's energy bar (Deovandski, 2026-12-04: "should still cost energy if the line snaps"); the next bite is always one the rod can land, so it never happens twice in a row. Young fish are a weight class lighter ([chapter 06](06-fish-fights.md)), so the starter rod lands young medium fish.
- **Reels** give a hooked fish a head start (3, 6, 10 or 15% of the meter). **Tackle** (from Stardew's list above): a Quality bobber (better quality), a Gilded hook (+20% pearls), a Curiosity lure (fish that bite less often bite more).
- **Everything Sinoi carries is a piece in the backpack**, and what's in the backpack is what he fishes with: one rod, at most one reel, each tackle once. Gear can be moved and turned but never sold, bartered, given away or thrown back ("Sinoi keeps his gear"). A new game starts with the Light pearl rod upright in the backpack's last column; the first backpack grew from 6 x 4 to 7 x 4 so it still holds 4 Sanbi beside it ([chapter 08](08-backpack.md)).
- **Every market sells gear**, on its Rods, Reels and Tackle stalls (the counter, [#245](https://github.com/Deovandski/Sinoi-the-fisherman/issues/245), [chapter 10](10-main-loop.md)): rods no worse than his in weight and ball (cheapest first, six at most), better reels, and the tackle he doesn't carry. Gear is dragged (or tapped) down into the backpack, so it must fit; a new rod or reel replaces his, and the old one is left on the counter.
- **The fish test** has a rod button: tap it to try each rod's ease, and a fish too heavy for it says so.
- **Gear wear** ([#950](https://github.com/Deovandski/Sinoi-the-fisherman/issues/950); Deovandski, 2026-12-18: "1 and 2. We give the warning and if the user does not fix.... Breaks."; from Dredge's hull and Minecraft's tools). The rod and reel he carries wear in fights, from 100%: more for a heavier fish, a legend, a Hash fish, a long fight or a snapped line, less for a better ball; the reel wears less than the rod. Below a quarter they're **worn**: a red ! on the piece in the backpack, a line when a trip starts, its condition when held, and each worn piece makes fights a bit harder. At 0 it **breaks**: gone from the backpack, with a card; with no rod he fishes with the starter, which never wears. The Rods and Reels stalls **repair** them (a button with the price, paid at once, by how worn and what the piece cost). A bought piece is new. Junk, a net, a line and the CPU's fights wear nothing. Numbers in `gear.json` › `wear` (Claude's first guess); code `scripts/backpack/wear.gd`; test `test_gear_wear.gd`. Repair on the road (the World Lore's Boat Repair profession) is still a question for Deo.
- All numbers (prices, ease, head starts, tackle, shapes, which fish is which weight) are Claude's first guess, in `game/data/gear.json`. Bait (which fish bite, how fast) isn't built yet. Code: `scripts/backpack/gear.gd`; tests: `tests/test_gear.gd`.

## Day and night (decided 2026-12-02)

Deovandski (2026-12-02), replacing "no day/night cycle": "Let's go for day night rule. Because we can change what fishes appears, and even have a night, like Dave the Diver, harder type of fish appears."

- **The time of day changes which fish bite.** Night brings harder fish, including **Hash** variants: in the World Lore (Beasts), "Hash {X}" is the "bigger & more veracious version" of a creature "that lived in the Hifuna for long enough" (Hifuna is the irradiated far north). Their meat is "unsuitable for consumption", and hunters bring back a piece "to prove the hunt was completed", so a Hash fish could pay a bounty instead of a market price. (Deovandski remembered the prefix as Hifuna; the lore's prefix is Hash.) Since 2026-12-04 (#254, World Lore Q&A Q6) a creature needn't go into Hifuna: its radiation leeched into the ocean, mostly east of it, and spread through the ecosystem, so any fauna or flora can turn Hash, more rarely the farther from Hifuna.
- **The clock is the game's own**, moved by playing (each fish, each trip, travel), never by real time: the active-play rule still holds. *(inferred; to confirm)* The Vraki campaign's four shifts (Graveyard, Morning, Afternoon, Night) are a ready-made, canon way to split the day.
- Each spot needs a night look (art). Details in [issue #48](https://github.com/Deovandski/Sinoi-the-fisherman/issues/48).

## Trips, energy and loans (decided 2026-12-02; numbers open)

Deovandski (2026-12-02): going out fishing costs money; Sinoi only has so much energy per trip and only so much room to carry fish, so the player has to pick and choose. That's the management side, on top of the random rewards: keep this fish, or throw it back and gamble on a better one, knowing the energy is running out.

- **Throwing a fish back earns nothing.** It's how the player makes room, mostly by letting the small ones go; the risk is throwing everything back while waiting for a big one, and running out of energy.
- **Energy** is spent by fishing and restored by playing (resting in town, which costs), never by waiting real time (no energy timers).
- **Out of energy and out of money: take a loan.** **Don't pay the loan back and the loan sharks kill Sinoi: game over**, and the player starts again from zero.
- Details in [issue #49](https://github.com/Deovandski/Sinoi-the-fisherman/issues/49): trip costs, how much energy a fish takes, loan sizes and deadlines, who the lenders are in the lore.

## The world map and travel (decided 2026-12-02)

- The game has the **world map**: the player taps a place to go there. **Everyone starts at Sanbi.**
- **Travel costs money, by circles**, from the Vraki West March travel map (the world map with circles drawn along the roads and sea lanes; its route table counts the circles between places). For now, **a flat cost per circle**.
- Details in [issue #47](https://github.com/Deovandski/Sinoi-the-fisherman/issues/47); the prototype (5 pearls a circle, routes generated from the Vraki table) is in [chapter 09](09-world-map.md).

## The backpack (decided 2026-12-02)

- A **Dredge-style grid**: each fish takes a shape of cells, and the player fits them in, rotating them. Rods, reels and tackle take cells too. A bigger backpack costs money.
- **The test screen starts with a 9 x 9 grid and two fish.** Details in [issue #44](https://github.com/Deovandski/Sinoi-the-fisherman/issues/44).
- **Boats and how much they carry: to figure out later.**

## Difficulty ladder (proposal)

Common fish: one finger, slow traces and a few taps → mid-tier: flicks and holds, faster paths → legendaries: two-finger (index + middle) sections, orientation changes and lore twists. The tackle loadout is the intended counter to each step.

**Walls of difficulty (decided, 2026-11-22).** A region whose fish are harder than the player's gear should feel like a wall that pushes them to buy better rods and tackle. Fights don't get more forgiving to smooth the wall away. A player skilled enough to crank through anyway is allowed to (carry-over between fish sections helps them, see [chapter 06](06-fish-fights.md)).

## Constraints

- **Touch latency varies by phone:** forgiving windows, calibration, and judging mostly on staying on the path rather than frame-exact timing.
- **Box size:** small enough for index-and-middle spacing; start around 160 x 160 base pixels and confirm in playtests, including tablets.
- **Tablets:** supported, because a bigger screen adds little extra work: about the same as supporting a touch-screen laptop. The layout scales to wider screens, and the pad's physical size stays finger-sized rather than growing with the screen.
- **Engine:** Godot reports each finger separately (touch index on screen-touch and screen-drag events). The pre-production touch test already tracks two fingers on web and Android.
- **Text fits every language (decided 2026-12-06, [#346](https://github.com/Deovandski/Sinoi-the-fisherman/issues/346)):** the game is in fifteen languages, and on Deo's phone and his dad's, in Portuguese, text was cut off and ran past the screen's edge. Every piece of text fits the narrowest phone (180 base pixels wide) in every language, and is one of three kinds: a **paragraph** always wraps; a **line** (a title, a status line) shrinks a font size at a time, never below 6, then wraps; a **button** is one line when there's room, otherwise its words wrap and it grows taller. Rows of buttons flow onto a second line. Money inside words is one rich text label with the coins in it, so it wraps between words like any text and a coin stays pressable (Deo's pick). Picture tiles' captions shrink, then wrap, and the row grows (Deo's pick; no short forms). Nothing is cut or ends in "...". The test `tests/text_fit.tscn` checks every screen and pop-up in every language on each build. The old rule, "leave room for text 30% longer than English", wasn't enough: Malay, Portuguese and Italian run longer.
