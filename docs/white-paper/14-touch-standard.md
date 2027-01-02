# 14 — One touch language for every mini-game

Decided December 6, 2026 ([#333](https://github.com/Deovandski/Sinoi-the-fisherman/issues/333)). Research by Deovandski and Claude.

**The options page**, with the captures and the looping previews rendered by the game, is kept in this repo for anyone researching it later: [research/2026-12-06-333-touch-standard/](research/2026-12-06-333-touch-standard/index.html) ([open it rendered](https://htmlpreview.github.io/?https://github.com/Deovandski/Sinoi-the-fisherman/blob/main/docs/white-paper/research/2026-12-06-333-touch-standard/index.html), or open `index.html` from a clone). Its `capture.gd` is the script that made the pictures.

![The four touch-feedback states in the fight box: a gap mode off target (red ring with an arrow) and on target (green with a tick), a no-gap slide off target (a big red ring under the finger), and a tap mode's corner arrows round the next note](research/2026-12-06-333-touch-standard/fb_follow_off.png)

## The problem

Every fight-box mode (and every land game, [chapter 13](13-land-games.md)) opened with a card of help text. Deovandski: "Nobody reads that shit. We need to come up with an universal explainer... Also an universal ux methodology." Players should learn a mode by seeing it, and every mode should tell the finger where to go the same way.

## The decision

**No help text on the intro card.** Only the mode's name stays. The card shows, from left to right:
1. **The touch helper:** a small looping picture of the mode's kind of touch, the same picture for every mode of that kind.
2. **A divider.**
3. **The CPU playing the mode:** the real mode, played by its own CPU player on a seeded loop of about 2.5 seconds, on its own small pad drawn at 1x, with no sound and no score.

Under the box, a pulsing finger shows where to touch to start; "Touch under the box to start" goes. When a fish's fight moves to its next section, the red banner shows the helper instead of "Finger under the box". The hint text stays in `fight_modes.json` for screen readers (Godot's support is still experimental) and for the Debug touch test.

**The finger is drawn in code, for good** (Deovandski: no art for it, so art and code-drawn pictures never mix and every tweak stays in one place). It isn't in the illustrator brief.

**As built** (PR 3): `TouchHelper` (`scripts/fight/touch_helper.gd`) draws the finger, the six helpers and the marks in one place, and `ModePreview` (`scripts/fight/mode_preview.gd`) plays a copy of the mode the box is about to play: its own pad at 1x, the CPU at full skill, seed 7, a 3-second loop after a second of warm-up (until [the lesson](#the-lesson) replaced the loop in December 2026; longer for Beat Notes and Net Sweep: `"preview": {"warm"}` in `fight_modes.json`). Coral Spiral, Reef Slide and Knot Tying play their demo at half speed, looping over the same stretch of play, so it runs twice as long (`"preview": {"speed": 0.5}`; Deovandski, 2026-12-06, [#381](https://github.com/Deovandski/Sinoi-the-fisherman/issues/381): "playing the game too fast"). Between taps, the CPU's finger rests faintly where it last touched, so a tap mode's clip is never empty. In Arabic the card mirrors, the helper on the reading side. A caller's footer stays when it's news, not help: the energy left on a trip, the difficulty in the Debug tests. The land games lost their "Fill the meter before time runs out!" line. A tap under the box in a no-gap mode shows the helper alone, without "Finger right on the box".

![Every mode's intro card as built, in the fight box: the title, the touch helper on the left, the divider, the CPU playing the mode on the right, and the pulsing finger under the box (or on it); first, a fish's section banner with the Tap helper beside "Section 2/3: Crab Thieves"](img/2026-12-06-intro-cards.png)

![Wake Trail's intro card, looping: the CPU rides the wake with the green line from its finger up to the cursor](img/2026-12-06-intro-card-wake-trail.gif) ![Beat Notes' intro card, looping: corner arrows round the circles coming due and the CPU's finger tapping them](img/2026-12-06-intro-card-beat-notes.gif) ![River Run's intro card, looping: the swipe helper and the CPU swiping between lanes](img/2026-12-06-intro-card-river-run.gif)

**The first time, the card holds** (Deovandski, 2026-12-06, [#347](https://github.com/Deovandski/Sinoi-the-fisherman/issues/347): "to prevent mindless tapping away and not reading the clear intuitive"). The first time a player meets a mini-game (a fish fight's mode, or a land game on the road), its card stays up for 3 seconds whatever they touch. A thick yellow border runs down around it until it lets go; then the finger shows where to touch, as usual. The save remembers which mini-games the player has met (`seen_modes`, save version 38), so it happens once per mini-game, and a game over doesn't reset it. The Debug test screens never hold.

![The first-time hold on a trip's card: the yellow border runs down clockwise at 0.3, 1.5 and 2.6 seconds; at 3.4 seconds it's gone and the finger under the box shows where to touch](img/2026-12-06-first-hold.png)

**One thing moving, one call-out** (Deovandski, 2026-12-06, [#368](https://github.com/Deovandski/Sinoi-the-fisherman/issues/368): "only the hand within the Box is moving. Everything else is not. We only have one big 'attention call-out.'"). The card had too much going on: the touch helper looping beside the demo, and a blinking finger under the box that read as a second hand playing far below the first. Both went. The card is now the title, the CPU playing the mode (centred, with room under its square for the demo's finger so it never covers the footer), the footer and the bar that fills. The one call-out is the yellow border of the first-time hold. The helper still shows on a section's red banner and on a tap in the wrong spot; touching the box still starts, and the bar still starts play by itself.

**A controller starts the fight from the card too** (2026-12-23, found while reviewing [#1064](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1064)): no button got past the card, so on a controller it always ran its 7 seconds. A, a finger's button or one of the game's own starts it now, as a touch does, with a small A at the end of the bar once it works. A button still down from the screen before (the A that hooked the fish) has to be let go first, and the first-time hold holds for a controller too. During the card and the fight, A and the directions no longer reach a button behind the box: A on the backpack button opened it in the middle of a fight.

### The lesson

**The demo is a lesson now** ([#1064](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1064); Deovandski, 2026-12-22: "Right now the demo box only does the touch play. So we need to introduce the other for on screen help", and "some of the demo play occurs too fast, or not probably showing on screen what is happening"). Of the 61 old clips, 19 hid presses (a tap lasted a frame or two), 16 ran too fast, 7 never showed a success and 3 left the arrows or the Hold button out of the picture. It replaces the 3-second loop described above. His answers to [the proposal](https://claude.ai/artifact/JAbxjcLG6QPBEM3W2L8Pxj), 2026-12-24:

| Question | Answer |
| --- | --- |
| How slow? | "About 60% speed, slower still at the press" |
| Which difficulty? | "Always an easy round" |
| The first time you meet a game | "Keep the 3 seconds, but never start by itself before the lesson has played once", and "have the countdown timing be more visible. It's kinda small. Maybe officially make it a border that counts down, yellow color?" |
| Again during a fight? | "Yes, a 'How to play' button in the paused menu" |
| Shake & Rub and Slide Guide (Ready games) | Yes, they get the new card; their play stays as it was |

As built:

- **It shows one thing that works.** `Lesson` (`scripts/fight/lesson.gd`) plays the real game ahead, unseen, a few milliseconds a frame, and picks a stretch with a lead-in, up to three presses and a success. Then it plays that stretch for the eyes: the hand is already on its way to the next press, time slows down before it, and every press stays on the picture for 0.4 seconds. Where letting go is half of the game (a cast, Depth Lane's Hold), the finger lifting is shown the same way. It ends with a green border and a tick, and starts over.
- **Picked by hand where it picks badly:** `data/lessons.json` has the rules (speeds, seconds, the easy round's difficulty) and, for about half of the games, the stretch to show. It's a file of its own because the Ready games' entries in `fight_modes.json` are locked.
- **It's played with what the player has in hand** (`LessonHands`, `scripts/fight/lesson_hands.gd`), and changes at once when they pick up something else: a finger; a pointer and a small mouse whose button lights; a controller's sticks leaning and its buttons lit, as bound and in the player's button style, only the ones that game uses (`FightMode.pad_lesson()` for a game on buttons of its own); the keyboard's keys. It follows Hold to play (the finger rests, the game moves), One-hand play and the mouse helper (the second finger is marked CPU), the left-handed layout, Game speed and Reduce flashing and motion.
- **The game's own arrows and buttons are in the picture,** under it, and light when pressed.
- **The countdown is the yellow border** round the card, 4 pixels thick, running down clockwise; the thin bar at the card's foot went. Once a press can start the fight, a small arrow (or A) shows in the corner. A first card waits as long as its lesson, 2 to 10 seconds.
- **How to play** is at the top of Settings while a fight waits behind it: the lesson larger, with the game's rules in words. Closing it goes back to the fight. A finger or a mouse had no way to pause a fight, so the box's header has a small pause button for them; a controller has Menu, the keyboard P.
- **Dev Mode's Demo and the banner between sections** show the same hands.
- **The CPU plays some games more like a person** so there's something to copy: Leap Run holds and lets go instead of fluttering, Egua Gait waits between swipes, Net Sweep waits for the leap, and in a lesson the throwing games drag from the ball.
- `tests/test_lessons.gd` plays every lesson of every fish game and land game and fails when a press shows for less than a quarter of a second, when it doesn't end well, when it's rushed or longer than 11 seconds, or when a controller's or the keyboard's lesson lights nothing.

![The intro card's lesson in the pocket LCD look: Wake Trail and Depth Lane played by fingers on their own buttons, Tap Tempo with the mouse's right button, Shadow Taps on a controller's Y, Harpoon Swing on the keyboard's space bar; and How to play over a fight, Four Rods on a controller's B with its rules underneath](img/2026-12-24-lessons.png)

**The scenery holds still too** ([#964](https://github.com/Deovandski/Sinoi-the-fisherman/issues/964); Deovandski, 2026-12-18: "yes" to the #368 proposal): while the card shows on a trip, the water, the clouds, the float and the weather (rain, snow, fog, a storm's flashes) stop where they are, and go on once the fight starts (`FishingScene` stops its clock; `WeatherOverlay.still`). Sinoi himself goes on moving: a card that opens as he casts would otherwise leave him frozen mid-cast. Tests: `test_fishing_scene.gd`.

![The intro card since #368, on a trip: Wake Trail, Beat Notes and Twin Drift, each with only the CPU's hand moving in the centred demo, the footer clear under it](img/2026-12-06-intro-one-callout.png)

**Above difficulty 7 the guides go** (Deovandski, 2026-12-06, [#384](https://github.com/Deovandski/Sinoi-the-fisherman/issues/384): "make this universal change: Above difficulty 7, the 'guides' like the arrows are turned off"). In the fight box, above difficulty 7 (`FightStage.GUIDES_UNTIL`, 0.7), there are no corner arrows round the spots to tap, no arrow from a finger that's off to where it should be, and no tick. They follow the fight's difficulty as it climbs, so a section that gets harder turns them off. What stays: the rings under the fingers (red when off, green when on, white with no gap), the swipe trails, the section banner's helper and the wrong-spot nudge, and every guide in the intro card's demo, since it's teaching.

## Six kinds of touch

Each mode names its `kind` in `fight_modes.json` and reports where fingers should be: `targets()` gives circles (one per finger, or the spots to tap), and `finger_aim()` says whether a finger is right and where it should go, for targets that aren't circles (a wake, a disc, a slider). Slide Guide already had a `target()`. The fight box (`FightStage`) draws the feedback from them, the same for every mode, land games included:

| Kind | What the player does | What the box shows | Modes |
| --- | --- | --- | --- |
| **Follow** (gap) | Drags a cursor that sits 40 px above the finger onto a moving target | A thick line from the finger to the cursor. Off target: red, with an arrow in the ring pointing at the target. On target: green, with a tick | Slide Guide, Wake Trail, Twin Drift, Line Guard |
| **Slide** (no gap) | Drags right under the finger: a slider, a disc, a lane, a trace | A bigger ring under the finger: red with an arrow when off, nothing extra when right | Reel Spin, Deep Drop, Coral Spiral, Depth Lane, Ice Jig, Knot Tying, Slingshot Cast |
| **Tap** a spot | Taps where something is | No red or green: four arrows at the corners of each spot to tap, pointing at its centre | Beat Notes, Tap Tempo, Shadow Taps, Crab Thieves |
| **Timing** | Taps or holds anywhere; only *when* counts | The helper only; the mode's own picture (the aim, the ring) already says when. These modes drop their unused gap | Harpoon Swing, Spinning Snag, Scale Colours, Cast Length, Leap Run, Wave Ride |
| **Swipe** | Flicks in a direction | A short fading trail behind the finger | River Run, Current Crossing, Reef Slide, Net Sweep, Weed Cut |
| **Shake** | Shakes the phone (or rubs, with no motion sensor) | A shaking-phone helper; the rub fallback follows the Slide rule | Shake |

Ice Jig and Slingshot Cast are Slide modes with no one spot to point at (a jig, a pull), so they keep the plain ring. Line Guard only points while a piece is heading for the bobber, and Deep Drop first at its slider, then, while something is about to hit the lure, at the safest spot.

The first three are Deovandski's rules. The other three came out of reading every mode's code: six modes ignore where the finger lands, though four of them still had the 40 px gap.

![The touch standard as built, in the fight box with touches fed in: Slide Guide off its ring (red line and ring with an arrow) and on it (green with a tick); Twin Drift with the left finger on its square and the right one off (red, its arrow pointing at the green square); Deep Drop touched off the slider (a big red ring, its arrow pointing down at the slider); Reel Spin on its disc (the plain ring); Beat Notes and Crab Thieves with corner arrows; River Run with a swipe's trail](img/2026-12-06-touch-standard-built.png)

**Not colour alone:** about 1 in 12 men can't tell red from green, so off target always has an arrow and on target a tick. The rings used to be gold for the left finger and green for the right (#242). Now they mean right or wrong, and which finger is which shows on the targets (as Twin Drift's squares already do).

## One CPU player, three uses

`CpuPlayer` wraps a mode's `autoplay()` (#168) with one skill dial from 0 to 10: reaction delay, aim wobble and the chance of a slip, scaled together.
1. **The intro preview:** full skill, seeded, looping.
2. **Debug playtest:** the touch test's Demo with a skill slider, to watch a clumsy player or a good one.
3. **Stress test:** headless, every mode × difficulty 0, 5 and 10 × skill, giving catch rate and time to catch, as a table in Debug and a check in CI.

21 of the 28 modes had an autoplay. Seven needed one, and now have it: Slide Guide, Wake Trail, Twin Drift, Reel Spin, Beat Notes, Tap Tempo and Shake (its rub, for phones and previews without a motion sensor).

**As built** (`scripts/fight/cpu_player.gd`): at skill 0 the player reacts 0.25 s late (about an average person's reaction time), its aim wobbles up to 8 px, and it slips (lets go for 0.3 s) about once every 2.5 seconds; all three shrink to nothing at skill 10. A late player doesn't tap the same spot twice for one note. Over all 28 modes at difficulty 5, skill 0 slowly loses the fish, 5 lands in the middle and 10 plays well (`tests/test_cpu_player.gd`, which also checks that skill 10 beats doing nothing in every mode at difficulty 0, 5 and 10). The Debug Demo already plays through it.

## The stress test

**As built** (PR 4): Debug › **CPU stress test** plays every fish game and land game at difficulty 0, 5 and 10 and skill 0, 5 and 10, three real fights each: the meter starts where a fight starts it, the box runs at its 80% speed, and the clock is the section's (30 s, or the land game's own). The table shows the fights caught out of three; pressing a square gives its numbers (with the average time to catch). It plays a little each frame, so the screen stays live (about half a minute for the 918 fights). `tests/test_stress.gd` plays the same grid once in CI, prints the table, and fails if more skill ever catches less. The Debug touch test's **Demo** has a skill dial (Clumsy to Expert), and the CPU's finger shows in the box.

![Debug › CPU stress test after a run: a row per fish game and land game, three squares per difficulty (CPU skill 0, 5 and 10), green when all three fights were caught, gold for some, red for none; and the Debug touch test's Demo at skill 4, its finger off Slide Guide's ring](img/2026-12-06-cpu-stress-test.png)

**First findings** (2026-12-06), for balancing:
- **Wave Ride, Scale Colours, Ice Jig and Ride the Swell** (a land game on Wave Ride) aren't caught inside their clocks by the CPU even at full skill and difficulty 0. Either they fill too slowly for the 30-second section (#218 came after them) or their autoplay plays them worse than a person would. Each needs a look.
- **Harpoon Swing and Run for It** aren't caught at difficulty 10 even at full skill.
- Followed up in [#338](https://github.com/Deovandski/Sinoi-the-fisherman/issues/338).
- Over all the games, skill 0 / 5 / 10 catch 31 / 48 / 87 of 102 single fights: the dial does what it says.

**Retuned** ([#338](https://github.com/Deovandski/Sinoi-the-fisherman/issues/338), 2026-12-10), against the 25-second benchmark (#467):
- They didn't lose: the full-skill CPU filled the meter steadily, just too slowly for the clock. Each success was worth too little for a 25 s fight. So the fix is mostly what a success fills (`fill` in `fight_modes.json`), not the autoplay. Times below are the full-skill CPU's average catch at difficulty 0 / 10, before → after.
- **Wave Ride** (and Ride the Swell on it): a smooth landing fills 0.16 / 0.14 (was 0.08 / 0.06). Never → 14 s / 21 s. Ride the Swell then got its own copy of these numbers and a 25 s clock ([#403](https://github.com/Deovandski/Sinoi-the-fisherman/issues/403), [chapter 13](13-land-games.md)).
- **Scale Colours:** a ring passed fills 0.25 / 0.19 (was 0.112 / 0.084). Never → 14 s / 13 s.
- **Ice Jig:** the reel takes 1.2 / 1.6 s of reeling (was 2.5 / 3.5), and a hook and a landing fill 0.18 / 0.16 together times 2.5 (was 0.09 / 0.07). Holding and easing off take turns, so the reel lasts about twice its reel time; a whole jig, flick and reel was 11 s, a quarter of a fish. Never → 13 s / 17 s.
- **Harpoon Swing** at difficulty 10: the aim bobs less (0.5, was 0.8), the fish is a little bigger (8, was 7) and dives after 4 s (was 3.5); a hit fills 0.11 (was 0.09). Its autoplay now takes any hit once half its patience is gone, instead of waiting for the middle until the fish dives. Never → 19 s at difficulty 10.
- **Leap Hold** (and Run for It on it) and **Deep Drop** fill 0.08 / 0.065 (were 0.07 / 0.05): their hard fights ended a hair short. **Duck and Dodge** (on Deep Drop) fills 0.09 / 0.08 of its own, for its 20-second land clock.
- Now every game is caught by the full-skill CPU at every difficulty, and skill 0 / 5 / 10 catch 34 / 52 / 105 of 105.

**Health pass** (2026-12-18, [#935](https://github.com/Deovandski/Sinoi-the-fisherman/issues/935)), after the Dec 13 batch of games: 71 games, four fights a square, plus each land game eight times at its own difficulty, and the frame times of every fish game in the trip screen.
- No script errors, and no game's frames stood out: run alone, every fish game's median was 13 to 17 ms in the software renderer, with no hitch.
- **Harpoon Swing's autoplay** threw the moment the aim came within reach, so it hit the fish's edge: the full-skill CPU won Set the Pearl (a crafting game on it) 5 times in 8, fewer than at skill 5. It now throws as the aim passes closest to the middle, and wins every time.
- **What the CPU can't tell us.** Its lag is the same on every press, so in a game whose beat or swing can be seen coming (Tap Tempo, Knot Tying, Shadow Taps, Beat Notes, Harpoon Swing) skill 5 misses windows a person would hit by playing ahead. Its spinning and steering are exact, so speed games (Reel Spin, Line Guard) read easier than they are. These are notes for playtesting, not retuning.

**Playing ahead** ([#942](https://github.com/Deovandski/Sinoi-the-fisherman/issues/942), 2026-12-18), from the health pass's notes. Only the CPU changed: nobody plays any game differently. The rules are in `data/cpu_play.json`.
- **Moves it can see coming** (a beat, a closing ring, a swing, a rhythm: Tap Tempo, Beat Notes, Knot Tying, Shadow Taps, Harpoon Swing, Scale Colours, Leap Hold, Cast Length, Wave Ride and their land copies, 15 games): a person plays ahead there, so the CPU's lag is now uneven and shorter, 0.3 to 0.8 of its reaction time, random each press. Reacting to a surprise keeps the full reaction time.
- **Cranking** (Reel Spin): its crank runs up to 45% too fast or too slow at skill 0, drifting, instead of always at the band's middle.
- **Reaching** (Line Guard, Deep Drop, Lean and Drag): its finger slides where it's needed no faster than 400 pixels a second (the box is 120 across), 60% slower at skill 0, instead of jumping there.
- **What changed in the table** (4 fights a square, against the health pass's):
  - Many timing games now show a slope from clumsy to good, instead of only skill 10 winning (skill 0 / 5 / 10 at difficulty 0): Knot Tying 0/0/4 → 0/4/4, Leap Hold 0/2/4 → 0/4/4, the Safe Fishing Prayer 0/3/4 → 0/4/4 (and 0/0/4 → 0/4/4 at difficulty 5), Into the School 0/0/4 → 3/4/4.
  - Shadow Taps, and the craft games on Tap Tempo (Braid the Rope, Bind the Brush, Roast the Beans), still go only to skill 10: their windows are tighter than even a player who plays ahead. Those are the ones to try by hand.
  - Reel Spin's hardest fish now beat a clumsy player (skill 0 at difficulty 10: 4 → 0).
  - Line Guard and Deep Drop stay easy even at a hand's speed: those two really are easy, not just for the CPU.
  - Over every game, skill 0 / 5 / 10 catch 312 / 557 / 809 of 852 fights (316 / 483 / 805 before).
- Ride the Swell's check (#403) said skill 3 mostly loses. With the CPU playing ahead on the swell, skill 3 wins 9 rides in 10 and only skill 0 mostly loses, so the check now uses skill 0.

## Zone lights (#411)

Deovandski, 2026-12-07, looking at Tap Tempo's corner arrows on the drum: "instead of using the arrow markers, let's have a highlight of the actual section. Like a light turned on behind it. This is a deviation, but it will become a new way to "guide" the player in some games where they touch in areas."

- **What it looks like:** a tap target can name its whole area as a `zone`: `{"circle": [centre, r]}`, `{"ring": [centre, r0, r1]}` or `{"rect": Rect2}`. The fight box then lights that area in place of the four corner arrows (`TouchHelper.zone_light()`): a warm light that pulses gently over the whole section, with a bright rim.
- **Tap Tempo** is the first to use it:
  - a cyan note lights the centre;
  - a black note lights the whole rim ring;
  - a big note lights both;
  - a drum roll lights the centre.
- **Other games** keep their arrows until they give their targets a zone.
- **Above difficulty 7** the light turns off with the other guides (#384).

## The box's header: every game's words in one place (#686)

Deovandski (2026-12-12): "We need to standardize the text that appears on minigames to be on a "header" of the fight box so that nothing blocks it, and it is easily reable." Every mini-game's words now sit in one dark strip right on top of the box, as wide as it: the game's cue in the middle ("Back into the wave.", shrinking a size at a time to fit), and its newest pop ("Miss", "Perfect", "Snag!", "Wrong") at the start side, in its colour, fading. Pops no longer float over the play area, where a finger or a moving piece could hide them. A section's clock keeps its seconds at the header's end. On the Debug test screens in landscape, the box starts under the screen's own rows (`FightLayout.top_under`), so the pickers never cover the meter or the header. `FightStage._draw_header()`, `FightMode.last_pop()`.

![The header on Debug › Mini-games in landscape, under the pickers, and on a phone](img/2026-12-12-fight-box-header.png)

## Controllers, the keyboard and the mouse (#520)

Deovandski (2026-12-11, for the Steam release, #518): "we will aim for full compatibility", and "For the 'two finger games' have one of them auto play if it is a mouse so get it compatible". Touch stays first; the rest is added on top, in one place (`PadInput`, `scripts/autoload/pad_input.gd`).

- **One entry point.** No mini-game reads the screen: `FightStage` turns touches into fingers on the pad (`touch()` and the `fingers` map), and every fish game and land game reads only those. So a controller is two **virtual fingers** fed into the same `_press()` and `_drag()` as a real finger, with the same rules (the intro hold, the finger limit, the guides). No mini-game changed.
- **The sticks:** finger 1 is the left stick (or the d-pad, or the arrow keys) with A, LB or LT (or Space); finger 2 is the right stick with RB or RT. A one-finger game takes either stick and any of those buttons. A stick held all the way crosses the pad in 0.6 s, slower near the middle for aiming. A dim ring shows where each cursor would touch down.
- **The mouse helper:** a mouse is one finger, so in a two-finger game the CPU player plays the **second finger**: whenever the game needs two fingers at once, the one farther from the mouse is the CPU's (skill 8, in purple); every other touch is the player's. A first try split the pad into halves; Tap Tempo's two-at-once notes (the drum's middle and its rim, side by side) showed why that's wrong.
- **The gyro:** a shake game reads `MotionSensor`, which now also takes a controller's accelerometer (the Steam Deck's, a DualSense's).
- **Menus:** once a controller or the keyboard is used, every button can take focus (touch players never see a focus outline). The d-pad moves it, A presses, and B (or Esc) is back through BackNav, which does nothing on the home screen. A control made for a tap that isn't a Button sets the `pad_focus` meta and A taps it. A with nothing to focus taps the middle of the screen (the story pages). There's no pointer since #560 (Deo: the right stick "should only serve for in game fight box, or in the menus as the up/down scroll in list and to help pan in the world map"): outside a fight the right stick scrolls the list the focus is in, else pans the map. The world map has its own tabs (#532, [chapter 09](09-world-map.md)): L1/R1 switch between the map, where the d-pad hops from place to place, and the place panel. The backpack has its own cursor (#579, chapter 15): the d-pad moves it cell by cell, A picks up and drops, X turns, B puts a piece back.

### Games played the controller's own way (#590)

Deovandski (2026-12-12) went through the games that played badly on a stick cursor, one by one. Each now plays the controller's own way, while touch and the mouse play as before. The rules sit in `game/data/pad_play.json` and `scripts/fight/pad_play.gd` (`PadPlay`), plus a hook or two on `FightMode`, so no game's own touch code changed:
- **Beat Notes, like Project Diva:** "if on a controller, the 'Numbers' becomes Keypad actions". Each circle shows a face button (A, B, X, Y in turn by its number) instead of its number; press that button as the ring closes, wherever the circle is, and hold it through a drag while the ball runs its path. The wrong button hits nothing. (`FightMode.face_buttons()`, `face_spot()`; the stage's `_pad_face()`. While a fight plays these, B is the button, not back.)
- **Reel Spin:** "the left thumbstick itself is valid for the rotation rather than having a 'Mouse point'". The stick's angle is the finger's spot on the track, so turning the stick round winds the reel; let go to ease off. (`pad_direct()`, `pad_spot()`, like Wake Trail's arrows.)
- **Slide Guide: aim assist, a point easier.** "the left thumbstick is not as accurate as mouse/touch". A cursor within 30% of the pad of where the game wants it is drawn onto it (`aim_assist` in pad_play.json, for every Follow and Slide game), and the game plays 0.1 easier while a controller plays it (`easier`), back to its own on touch. The game's own script didn't change, so its Ready light stays green.
- **Twin Drift:** "there is no 'rb/a' hold. the user has to use both thumbsticks to keep them inline". Both cursors touch down by themselves (`no_hold`), with the same aim assist.
- **Games on buttons of their own** (#592): River Run changes lane on L1 and R1 and jumps on A; Deep Drop and Coral Spiral steer on L1 and R1 held, or the stick; Wave Ride's accelerator is L1 and its dive A; Current Crossing plays on Wake Trail's arrows. (`FightMode.pad_buttons()`, `pad_button()`, `pad_axis()`; the stage's `_pad_buttons()`. Keys: Q and E for L1 and R1, Space or K for A.) The intro card shows those buttons.
- **Two sides** ([#1059](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1059); Deovandski, of the Safe Fishing Prayer: "it's using a and R1 when it's supposed to be L1 and R1"): a two-finger game with a left and a right side (`FightMode.pad_sides()`: Tap Tempo and every game on its code) plays them on L1 and R1, or Q and E, with no cursor. A, L2 and R2 still work, and a remapped finger plays and shows its own button (`ButtonGlyph.for_side()`).
- **Press and hold, shown as A** (#594; Deo: "Show the (A) button in and flashing instead of this generic blob to give the user the intuition to press A"): in a Timing game (hold anywhere: Leap Hold, Cast Length) a controller shows no cursor, only its button, twice the size and flashing until it's pressed. And every button drawn inside the box uses the Steam Deck's light-on-dark style when the controller is an Xbox one (`ButtonGlyph.box_style()`): the box's looks ink colours, and Xbox's green A had turned into the grey blob Deo saw.
- **Fixed-spot games** (#600; Deo: "Disable the ability to move the input around since the player is fixed to a spot on mouse and controller"): every Timing game without buttons of its own (Scale Colours, Spinning Snag, Harpoon Swing, Cast Length, Leap Hold) is played at `FightMode.fixed_spot()`: the lure, the waiting hook, the aim, the rod, the fish. On a controller A presses there, with no cursor, and a flashing A sits beside it (on Harpoon Swing it rides with the aim); a mouse click lands there wherever the pointer is, with a flashing ring on the spot.
- **More games on their own buttons** (#600): Shadow Taps' lanes are X, Y, A, B; Crab Thieves' six holes are Y, R1, B, A, X, L1, as the holes sit round the fish; Depth Lane holds with A and steers with the stick; Ice Jig plays on the stick alone (`FightMode.pad_stick_only()`), its height the finger's. B is a game button there, not Back. The keys for X, Y and B are J, I and L.
- **No mouse helper** (#600, `no_helper` in `pad_play.json`): Crab Thieves, Net Sweep and Shadow Taps are played by the mouse alone, with no CPU on a second finger.
- **Both mouse buttons** (#604; Deo: "on mouse the user can use the left click for center click, and right click for outer click"): in Tap Tempo, and Braid the Rope on it, the left click plays the drum's centre and the right click its edge, wherever the pointer is (`FightMode.mouse_spots()`). One mouse plays both parts, so the helper stays out of these too. Since [#682](https://github.com/Deovandski/Sinoi-the-fisherman/issues/682) a mouse player doesn't see the drum at all (Deovandski: "The outer click is literally saying wrong... If this is a mouse input we need have a ven diagram instead. and have a \"L\" and \"R\" on them and the the incoming beats above it"): two overlapping circles under the lane, **L** in the centre's cyan and **R** in the edge's black, each lit when its button is pressed; each note in the lane carries its letter (L, R, or LR for a big note), and the next one's circle lights up. Then for everyone, on touch and controllers too (Deovandski: "have this mouse interface apply for all modes. It makes more sense than the original idea from Taiko drums we inspired from"): the drum is gone; tap L or R, a finger on each for a big note.
- **No finger gap off touch** (#592; Deo: "The finger gap mechanic is only needed on touch"): the gap lifts what a finger plays above the finger so it isn't hidden. A mouse and a controller's cursor hide nothing, so for them the gap is 0 and the band under the box isn't drawn (`FightStage.on_touch()`).
- **Aim assist coaches, it doesn't play** (#612; Deo: "Auto aim is too strong right now on Slide guide. The idea is to not replace user input, but to coach the user towards it"): the nudge comes only while the stick is pushed, as strong as the push, fuller when the push already heads for the target, up to 0.35 box widths a second within a quarter of the box (it was 1.4 a second, even with the stick at rest).
- **Aim assist is a setting:** Settings › Controls › Aim assist: On (the default) or Off, kept in `user://controls.json` with the rest (`PadInput.aim_assist`).

### Settings › Controls and "Better on 🎮" (#528)

Deovandski (2026-12-11): "have a controller notification on top right by settings \"better on 🎮\"", and "on settings allow for remapping of controls".
- **Controls** (Settings, `ControlsPanel`): finger 1, finger 2, select and back, each with its controller buttons and its key. Press one, then the new button or key (6 seconds, or press it again to give up). Swap the sticks; Reset to default. Buttons are named as the Steam Deck labels them (A, L1, R2, L4…).
- The choices are kept in `user://controls.json`, apart from the save: putting them in the save would mean a new save version, and under #514 every older save would start fresh.
- **"Better on 🎮"** sits by the gear on the main menu on a computer (not a phone or tablet: the browser's coarse pointer, or a mobile build; Godot's own touchscreen check says yes everywhere because the project emulates touch from the mouse) until a controller connects. It opens Controls. In a narrow window only the controller icon shows.

### Settings in groups (#608)

Deovandski (2026-12-12): "We need to do something similar to debug screen with the button layouts. One for Sounds. One for Language. One for Controls. One for Performance. One for Accessibility. Below them there will be close game in a button (put a red filter on top of it) for the linux build and below it the report issue." Settings opens on a list of group buttons, each with its icon ("add icons by each button as well"): **Sounds** (Music, Sound effects, the soundtrack), **Language**, **Controls** (its own panel, as before), **Performance** (Battery saver, and Show performance, the same switch as Debug's), **Accessibility** (Hold to play). Under them, Quit game in red on a computer build, then Report issue. A group shows its settings under "Settings › Sounds" with a < Back; B, Esc and Android's back go to the list first, then close (BackNav asks a panel's `back()` before `close()`).

**Save** joined the groups in [#648](https://github.com/Deovandski/Sinoi-the-fisherman/issues/648) (Deovandski, 2026-12-12: "move the Save from Dev mode into the main settings menu since there is export/import and reset options inside. Make the reset the same button style as crashing or closing the game. On reset also open a dialog asking the user if they are sure of it"): Export save, Import save, Paste save (not on the web) and **Reset save**, red like Quit game. Reset asks first in a `ConfirmPanel` ("Reset save?", what is erased, then Cancel and a red Reset save; Cancel has the focus, so a stray press is the safe one). A reset or an import away from the home screen goes back to the home screen, so no screen goes on showing the old game. Dev Mode kept its ready-made saves.

![Settings with its Save group; the Save group; "Reset save?"; the same two in Arabic](img/2026-12-12-settings-save.png)

**About** is the last group (Deovandski, 2026-12-25, picking "Build all five" for Google Play's trader rules): **Privacy policy** and **Terms of Service** open the website's pages in a browser tab, and **Licenses** shows Godot's notice, the fonts' and those of the parts inside Godot, each license in full a press away. The engine gives the list, so a new Godot brings its own. The legal texts stay in English.

![Settings with About, the About group, and the licenses](img/2026-12-25-settings-about.png)

Report issue's details now say what plays the game (#608: "also add info on controller, inputs"): each connected controller (name, maker and product IDs), whether there's a touch screen, the last input (touch, mouse, pad, keys), the button style (and what Automatic found), swap sticks, aim assist, hold to play, and which actions are remapped (`BugReport.input_lines()`).

### Accessibility (#610)

Claude proposed the common needs and Deovandski picked (2026-12-12): High contrast (his idea: "the scale will shift to grayscale, and use the 'match color' as no color while everything else is black"), Game speed, Reduce flashing and motion, Generous timing, Sound cues on screen, One-hand play on touch, Left-handed layout and Larger text, beside Hold to play. Not picked: a red-green or blue-yellow safe palette, and shapes on the signal colours.
- **High contrast:** the fight box in greys on dark; the colour that counts now (`contrast_match()`: green, the "on target" colour, by default; Scale Colours' lure colour) white; the other signal colours mid grey. Over any look, and a game with a look of its own (River Run's LCD) draws plainly.
- **Game speed:** 100, 90, 80 or 70% for the fight box's clock, so every fish game and land game slows alike (Celeste's assist mode).
- **Generous timing:** 30% wider for the windows `data/access.json` lists (Beat Notes, Tap Tempo, the Grill, Ice Jig's flick, Knot Tying's trace, Crab Thieves' reach, the casts' rings, Leap Hold's wave). Never a Ready game's.
- **Reduce flashing and motion:** the box's switch border and the start flash hold steady, and the world map opens without zooming in.
- **Sound cues on screen:** a word at the bottom for each sound that tells something: Bite!, Caught!, Snap!, It got away, Miss, Out of energy, Trouble!, Splash, Fanfare. Shown with the sound off too.
- **One-hand play:** on a touch screen, the CPU plays the second finger in two-finger games, as it does for a mouse (not where `no_helper` keeps it out).
- **Left-handed layout:** Depth Lane's slider, Wave Ride's boxes, Ice Jig's track and the new fishing fight's reel move to the other side.
- **Turning the reel** (Deovandski, 2027-01-02: "We give the user the option for the reel thumb to switch between circles anywhere, two buttons and slide up and down on accessibility and even auto play"; replaces Automatic reel): how the reel turns in [the new fishing fight](18-the-fishing-fight.md#who-turns-it). Circles, Two buttons (a controller's triggers), Slide up and down, or By itself. Hold to play picks the buttons, and One-hand play on touch turns it by itself.
- **Timing offset** ([#941](https://github.com/Deovandski/Sinoi-the-fisherman/issues/941); the "latency calibration" decided in [chapter 02](02-design-direction.md#forgiveness-and-accessibility-decided), from osu! and Project Diva's audio offset): how many ms this device's taps land late, from -100 to +250 in steps of 10. Bluetooth headphones, a TV or a slow screen put the beat behind the finger, so a player who taps on the beat they hear lands late every time.
  - **The tap test** (`TimingTestPanel`, `scripts/ui/timing_test_panel.gd`): twelve beats at 100 bpm that you hear (a tick) and see (the pad lights). The player taps the pad with them, with a finger, a click or A. The median of each tap's distance to its nearest beat is the offset, rounded to 10 ms; taps more than a third of a beat off don't count, and fewer than 6 on the beat gives no result. **Use it** keeps it, **Try again** starts over.
  - **The slider** sets it by hand, and **Reset** puts it back to 0.
  - **What it shifts:** the games where timing is the skill, listed in `data/access.json` › `offset` › `games`: Beat Notes, Grill the Fish, Shadow Taps and Tap Tempo. Each judges a tap that much earlier (`FightMode.late()`): Beat Notes and Tap Tempo on a judging clock behind the drawing one, Grill the Fish's beat window, Shadow Taps' shadows where they were. Only the judging moves, never what's drawn (moving both would cancel out), and never while the CPU plays (a demo, the stress test, the CPU player; the mouse helper's game keeps the player's offset). Never a Ready game's.
  - Kept on the device in `user://access.json` (`timing_offset`), not the save, like the rest. Tests: `test_timing_offset.gd`.
- **Deo's warning** ([#949](https://github.com/Deovandski/Sinoi-the-fisherman/issues/949), decided in [chapter 02](02-design-direction.md#forgiveness-and-accessibility-decided)): every time Generous timing, Hold to play or a slower Game speed (from 100%) is switched on, "A word from Deo" says: "Use this for accessibility, not to cheese the game! Otherwise you only have yourself to blame when you're bored". OK closes it and the setting stays on. Switching one off, the next slower speed, and the Timing offset (calibration) don't warn. `SettingsPanel.warn_forgiveness()`; test: `forgiveness_warning.tscn`.
- **Larger text:** every text a size up (7 to 8, 8 to 10, 10 to 12) as it comes onto the screen, a FitLabel's full size too, so it still shrinks to fit; the market's deal row now wraps, a long button wraps inside its card, and the trip screen's bag button shows a backpack instead of the word. `text_fit.tscn -- large` checks it, in CI for the languages that run longest.

### What a stick costs each game (the measurement)

`tests/pad_stress.gd` plays every game at difficulty 5, three tries each: the CPU player at skill 10 and 5, next to `PadBot`, a player who knows the best move (the autoplay) but has to reach it with a stick cursor and touch down only once it's there. The results (Research by Deovandski and Claude; 2026-12-11):

- **Fine with the 0.6 s cursor (25 of 40):** every game where a finger follows something or holds, among them Slide Guide, Wake Trail, Shake & Rub, Twin Drift, River Run, Net Sweep and most land games.
- **Fine with a faster cursor (0.3 s), so a tuning question (9):** Tap Tempo, Reel Spin, Beat Notes, Wave Ride, Ice Jig, Grill the Fish, Braid the Rope, Grind the Coral, Dodge the Herd.
- **Need their own controller design (6):** Slingshot Cast, Shadow Taps, Weed Cut, Crab Thieves, Scare Them Off, Cut the Bait. Their targets appear anywhere on the pad faster than a cursor travels. Ideas for the feature-complete pass: snap the cursor to the nearest target, or one face button per target. Since then Slingshot Cast (the stick pulls, A lets fly) and Weed Cut (a face button on each strand) have theirs, and the land games on their code (Crack the Cocona, Cut the Bait) with them ([16](16-controls-and-screens.md), step 7).
- The Steam Deck's trackpads, read as absolute positions through Steam Input (#518), play like a finger, so on a Deck most of this gap should close.

The per-game tuning, and re-locking the Ready games after it, wait for feature complete (#518).

## Godot

Nothing here comes near an engine limit. A second copy of a mode beside the fight costs next to nothing (modes are plain objects drawing lines and circles), and the `canvas_items` stretch draws everything at the phone's own resolution. The preview needs its own clipped area, mutes its sounds and restarts from a seed so the loop is the same every time.

## The plan

| PR | What |
| --- | --- |
| 1 · Touch standard (built: `tests/test_touch_standard.gd` checks every mode's kind, that a good player is mostly where the mode says, and that Tap modes point at spots in the pad) | `kind` and `targets()` for every mode; the box draws red, green, arrows, corner arrows and swipe trails; Timing modes lose their gap |
| 2 · CPU player (built) | `CpuPlayer` with its skill dial; the seven missing autoplays; the tests play all 28 modes |
| 3 · Intro card (built) | Helper, divider and preview; the help text and "touch to start" words go; the section banner shows the helper |
| 4 · Debug bots (built) | A skill slider on the Demo; the stress-test screen and its headless run |

## Where the ideas come from

- **FLO** (mobile): a tick or a cross by the line, and a tapping hand when you're on the wrong side.
- **WarioWare**: microgames of a few seconds taught by one word and the picture.
- **Roblox's onboarding guide**: highlighting where to look beats describing it in text.
- **The game accessibility guidelines**: no essential information by colour alone.
