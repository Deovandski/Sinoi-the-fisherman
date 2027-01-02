# 04 — Fight-box modes (research and prototypes)

Recorded November 21, 2026 from Deovandski's brief in [issue #1](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1). **Status: built, being playtested.** This chapter tells how the first modes came about. The game now has 61 engines, 29 for fish and 32 for land and craft games: the later ones are in chapters [11](11-more-modes.md) and [13](13-land-games.md), and each one's state is its light ([Ready, Testing, Needs work](#ready-testing-needs-work-409)).

**Update 2026-12-02 ([issue #39](https://github.com/Deovandski/Sinoi-the-fisherman/issues/39)):** after playing the one-box experiment, Deovandski made **one box official** (40 px gap, 80% speed, [chapter 02](02-design-direction.md#one-box-with-an-offset-cursor-decided-2026-12-02)) and reworked the modes: Reel Spin plays on a wide disc with no gap, Shake is two plain speeds (slow and fast), the new **Wake Trail** replaces Hookset and Hold Hop, **Lost Ref is removed** (its warning became the transition between a fish's sections), Beat Notes plays with no gap, and Twin Drift's squares keep two fingers apart. Seven modes are left.

**Update 2026-12-02, later ([issue #41](https://github.com/Deovandski/Sinoi-the-fisherman/issues/41)):** Wake Trail runs 20% faster at difficulty 10 and its wake is wider on easy levels; **Shake** became one meter (just shake; harder fills faster), a breather between the hard parts of a fish; **Tap Tempo** became a drum like Taiko no Tatsujin: a note lane on top, a cyan centre and a black edge, with harder rhythms and both-at-once notes as the difficulty rises.

## The brief

On the touch-test fight box, add a carousel at the very top to pick between fight-box modes (since replaced by a drop-down, issue #16). Keep the first prototype (now **Slide Guide**) and add:

1. **Press and hold**, lift, then press and hold in a new spot. Tighter spots; the player can't stay outside the spot for long; the touch and the release are punished more than not pressing the exact spot. → **Hold Hop** (cut 2026-12-02, replaced by **Wake Trail**)
2. **Two-finger slides**: index and middle finger each keep a box that moves up, down, left and right in its own area, at varying speed. → **Twin Drift**
3. **Rhythm, closer to osu! / Project Diva**: the player sees the "notes" (taps and drags) ahead of time and matches them. → **Beat Notes**
4. **Fast tapping**: tap faster, slower or in a rhythm; where you tap in the box doesn't matter. → **Tap Tempo** (a Taiko-style drum since 2026-12-02)
5. **Flip**: the screen inverts and the player uses the top box instead of the bottom one. → first built as **Flip**, then redesigned by Deovandski as **Lost Ref** (cut 2026-12-02; its warning is now the section transition)
6. **Shake the phone**, falling back to rubbing the screen when there is no accelerometer. → **Shake**
7. Any other modes worth testing. → Claude added **Reel Spin** and **Hookset** (the "spin" and "flick" from the [mechanic vocabulary](02-design-direction.md#mechanic-vocabulary-proposal)). Hookset was cut on 2026-12-02 for Deovandski's **Wake Trail**.

## How to test

1. Open the game (website or APK) and tap Dev Mode › **Fish games** (it was "Fish games: try the modes" until #824, and "Fight box: try the modes" before that; the land games have their own screen since [#257](https://github.com/Deovandski/Sinoi-the-fisherman/issues/257), see [13 land games](13-land-games.md)).
   Its row under the stats (#616; Deo: "put the city selection behind a button on top left. The mid center will be where the LCS color pallete will be visible instead of below the season"): the spot picker on the left (the view no longer changes spot when tapped), the mini-games' look in the middle, the season on the right. The person icon by Copy opens Settings › Accessibility over the fight, to turn its options off or on ("give me the ability to turn off accessibility settings directly from there").
   Debug › **Minigame matrix** (#616; Deo: "visualize by each minigame to what fishes it is assigned. You can use the chip fish and a # to show which section of the fish fight it is assigned to"): every fish game with its light and how many fish use it, then a chip per fish, its picture and the sections it plays (#1 is the first). Read from fish.json, never typed in. **Spread out** ([#656](https://github.com/Deovandski/Sinoi-the-fisherman/issues/656); Deo: "Too many fishes on the first 4 games"): Reel Spin had 36 sections, Wake Trail 16, Shake Rub 14 and Slide Guide 11, and Cast Length, Slingshot Cast, Shadow Taps and Net Sweep had no fish. Now every game has 2 to 11. Each fish kept the game that tells its story, the starter fish kept their easy one-finger games, the cast games only open a fight, and a fish whose games changed got a new fight description. A Hash fish's extra section, always Reel Spin before, is now a game that fits the fish.
2. Pick a mode from the drop-down at the top. Its card shows the mode without words (issue #333, [chapter 14](14-touch-standard.md)): the CPU playing it, the one thing moving on the card (#368). Touch the box to start; Shake starts by itself.
3. Set the **difficulty slider** under it: 0 (easy) to 10 (hard), 5 to start. Each mode remembers its own level; moving the slider restarts the fight at the new level.
4. Play a few fish. The meter starts a quarter full: fill it to catch the fish, let it empty and the fish gets away. The row under the slider shows catches, losses, average catch time and accuracy for that mode and level.
5. Tap **Copy** and paste the results to Deovandski. They look like this:

```
Sinoi the Fisherman fight-box test, build 0.0.1, Android, screen 1080x2400, motion sensor yes, one box (gap 40, speed 80%)
mode | difficulty (0-10) | caught | lost | avg catch s | accuracy %
Slide Guide | 5 | 4 | 1 | 7.9 | 81
Slide Guide | 9 | 1 | 3 | 15.0 | 58
Twin Drift | 2 | 1 | 3 | 18.2 | 52
```

Results are kept in the save file per mode and difficulty level (`playtest.fight_modes`, save format v9, see [SAVE_FORMAT.md](../SAVE_FORMAT.md)), so they add up over several sessions and travel with an exported save. **Reset save** (Home › Debug since 0.2) clears them. The "How hard?" 1–5 rating boxes were removed (issue #16): the difficulty slider does that job, and catch time, losses and accuracy measure it. The modes, their order and every tuning number live in [`game/data/fight_modes.json`](../../game/data/fight_modes.json), so balancing doesn't need code changes.

## Research: what similar games do

Research by Deovandski and Claude: Deovandski named the games he plays (osu!, Project Diva, Taiko no Tatsujin, Stardew Valley) and Claude looked into them and the rest.

Mechanics only, never names or assets (as decided in chapter 02).

| Game | What it does | What we take |
| --- | --- | --- |
| [osu!](https://osu.ppy.sh/wiki/en/Beatmap/Approach_rate), from the DS game Osu! Tatakae! Ouendan | Circles to tap, sliders to follow, spinners to spin. Notes fade in ahead of time: 1.8 s at AR0 down to 0.45 s at AR10, 1.2 s at AR5. [Hit windows](https://osu.ppy.sh/wiki/en/Beatmap/Overall_difficulty) shrink with Overall Difficulty: 80 − 6×OD ms for a 300, 140 − 8×OD for a 100, 200 − 10×OD for a 50. | Beat Notes (1.2 s preview, perfect / good / ok windows), Reel Spin (the spinner) |
| [Elite Beat Agents / Ouendan](https://en.wikipedia.org/wiki/Elite_Beat_Agents) | Numbered hit markers in sequence; phrase markers (hold and follow a ball, sometimes reversing); spin markers. | Numbered circles and drag notes in Beat Notes |

**Reel Spin: let it go, and the other way (2026-12-06, [#379](https://github.com/Deovandski/Sinoi-the-fisherman/issues/379)).** Deo, from play testing: "When you need to 'let it go' the markers that are spinning clockwise needs to stop and the reel should turn red (like how it turns yellow when it needs to spin up faster). At harder difficulties there can be anti-clockwise spin as well. Going back and forth." While the fish runs, the arrows round the rim stand still and go red, and so does the rim (gold for "Crank it!", green while reeling). After a run or a crank, a harder fish may turn: "OTHER WAY!" pops up, the arrows point anticlockwise, and only anticlockwise reels in until it turns again. The chance is `reverse` (`[-0.4, 0.5]`: below about difficulty 4 never, up to half the turns at the hardest). The arrows got small heads so the way reads even when they stand still. The CPU and the demo reel whichever way the arrows say.

![Reel Spin at difficulty 10: reeling clockwise; a run (red rim, red arrows standing still); reeling anticlockwise after the fish turned](img/2026-12-06-reel-spin-turns.png)

**What the numbers mean (2026-12-06, [#364](https://github.com/Deovandski/Sinoi-the-fisherman/issues/364)).** A tester could play Beat Notes but didn't know what the numbers in the circles meant, and suggested a number that keeps going up. Research by Deovandski and Claude: in osu! a "new combo" changes the colour and starts the numbers again at 1, usually once a measure, and circles of one combo are joined by dotted follow points ([osu! wiki](https://osu.ppy.sh/wiki/en/Beatmapping/New_combo)). Elite Beat Agents groups its numbered markers by colour too, with dots from one to the next. The number that keeps going up in those games is the combo counter, hits in a row, in a corner. Deovandski picked the genre's way: the numbers start again with each bar, each bar has its own colour (pink, orange, purple, green in turn) with white dots from one circle to the next, and a **×N hits-in-a-row counter** sits in the pad's corner, back to 0 on a miss. The intro's demo hand now glides to the next circle and waits over it, then presses with a spreading ring, so the clip reads "1, then 2" (Deo: "the CPU hand press one then two").

**No circle inside another (2026-12-06, [#369](https://github.com/Deovandski/Sinoi-the-fisherman/issues/369)).** Deo saw a circle spawn on top of one still waiting. Each circle is placed a step from the last along a wandering walk, and nothing checked what was still on the pad, so when the walk turned back a new circle could land on an old one (about 1 pair in 6 on screen together, over 40 charts). Now a circle only goes on a free spot, a circle's width plus 4 px from every circle, drag end and drag path on the pad at the same time (from when it shows until it can't be hit any more). The walk is tried first, then the free spot nearest the walk's step. A drag that can't fit tries shorter paths, then becomes a plain circle. Only a full pad turns the beat into a rest, about 1% of notes on the smallest pad. `test_fight_modes.gd` checks charts on a small and a big pad, easy and hard.

![The same chart, seed and moment before and after #369: before, circle 1 sits on circle 3 of the bar before; after, the circles are apart](img/2026-12-06-beat-notes-apart.png)

![The intro demo over one loop: the hand waits over 1, presses, glides to 2, presses; the next bar comes in purple, and the ×2 counter counts hits in a row.](img/2026-12-06-beat-notes-demo.png)
| [Project Diva](https://projectdiva.wiki/wiki/Game_Mechanics_(Arcade)) | COOL / FINE / SAFE / SAD / WORST grades; hold notes on harder songs; [a gauge that fills on COOL and FINE and drains on SAD and WORST](https://www.hxchector.com/hatsune-miku-project-diva-f-2nd-guide). | The catch meter works the same way: good hits fill, misses drain |
| [Phigros](https://zh.moegirl.org.cn/en/Phigros) (mobile) | Tap, hold, drag and flick notes; perfect is ±80 ms for taps and holds, ±100 ms for drags, ±140 ms for flicks. The judgement line moves and rotates. | Flicks get a wider window than taps (Hookset, since cut). A moving or rotating pad is a possible later twist |
| [Rhythm Heaven (DS)](https://en.wikipedia.org/wiki/Rhythm_Heaven_(video_game)) | Tap, hold, slide and flick with the stylus. The flick took months to get right, and pairing it with sound made the timing readable ([Iwata Asks](https://iwataasks.nintendo.com/interviews/ds/rhythm-heaven/0/2)). Glee Club: hold, then lift on cue. | Hookset's flick and sound cue and Hold Hop's lift on cue (both cut), Tap Tempo's call and response |
| [WarioWare: Touched!](https://www.mariowiki.com/List_of_WarioWare:_Touched!_microgames) | 180 touch microgames (rub, spin, slice) with one-word orders like "Rotate!". | Rub as the Shake fallback; one- or two-word cues under the meter |
| [Taiko no Tatsujin](https://tvtropes.org/pmwiki/pmwiki.php/Videogame/TaikoDrumMaster) | A note lane scrolls towards a hit circle; red notes on the drum's face (don), blue on its rim (ka), big notes with both hands, drumrolls (hit as often as you can) and balloon notes (hit a set number of times). | Tap Tempo since 2026-12-02: the lane, centre and edge notes (cyan and black here, Deovandski's colours), big notes with two fingers, drumrolls |
| Stardew Valley | Keep the bar on the fish; progress fills and drains (chapter 02). | Slide Guide, the baseline |
| [Taxonomy of fishing minigames](https://gamedeveloper.com/disciplines/taxonomy-of-fishing-mini-games) (Game Developer) | Bite: a timed event. Catch: automatic, button mashing, or a "threshold fight" over line tension. | Hookset was the bite (cut); Shake and Tap Tempo = mashing; Slide Guide and Reel Spin = threshold fights |
| [Ridiculous Fishing](https://www.engadget.com/2013/03/14/ridiculous-fishing-review/) | Tilt-steered lure, praised as responsive. A [study](https://www.yorku.ca/mack/ec2017.html) found touch performs best and tilt movement comes close. | Motion stays a side flavour (Shake), never the main input |

### Human factors

- **Target size.** A one-handed thumb study recommends targets of about 9.2 mm (single taps) and 9.6 mm (series of taps) ([Parhi et al., 2006](https://www.microsoft.com/en-us/research/?p=155150)); ergonomics guides put the index-finger minimum near 7 mm ([summary](https://link.springer.com/content/pdf/10.1007/978-3-642-39241-2_6.pdf)). On a typical 1080-pixel-wide phone, one base pixel is roughly 0.38 mm (about 68 mm of screen over 180 px), so Slide Guide's ring is about 12 mm wide on the easiest level (16 px radius) and about 7 mm on the hardest (9 px), and Wake Trail's wake is about 9 mm wide when easy (14 px either side of its middle) and 5 mm when hard (7 px). The box's 40 px gap is about 13 mm (at the 0.33 mm a pixel of a typical tall phone), a little more than a fingertip.
- **Two fingers of one hand.** Neighbouring fingers move together ("enslaving") and are only independent over a small range of movement ([enslaving study](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC5167409/)). Twin Drift therefore keeps its two squares within 20 px (easy, about 8 mm) to 34 px (hard, about 13 mm) of each other vertically, and at least 46 px apart sideways, centre to centre (about 15 mm): Deovandski found two fingers couldn't track them closer than that in the middle (2026-12-02).
- **Tapping speed.** Index and middle are the fastest tapping fingers, and maximal tapping slows within seconds ([finger-tapping studies](https://www.frontiersin.org/journals/human-neuroscience/articles/10.3389/fnhum.2024.1427336/full)). Tap Tempo's "Faster!" phases last about 6 seconds and allow two fingers.
- **Touch latency.** Measured touch-to-screen delay ranged from about 46 ms to 110 ms across 2014 phones ([PhoneArena](https://www.phonearena.com/news/Funky-metrics-HTC-One-M8-has-the-fastest-46ms-phone-display-touch-response-time-so-far_id54887)) and still varies by device. Our windows are wider than osu!'s defaults, and Beat Notes has an `offset_ms` knob as a first step toward the latency calibration already decided in chapter 02.
- **Shaking.** A common Android shake detector fires at 2.7 g of total force ([example](https://devtut.github.io/android/detect-shake-event-in-android.html)). Shake removes gravity first (a high-pass filter). What's left, smoothed, over `shake_threshold` (5 m/s² easy, 8 hard) is how hard the phone is being shaken: 1.0 is a good shake, and harder earns up to 2.5 times the fill. (For a few hours on 2026-12-02 it measured tempo instead, for the slow/fast version.)
- **Motion sensors on the web.** Godot's `Input.get_accelerometer()` only works on Android and iOS ([forum answer quoting the docs](https://godotengine.org/d/34966-is-there-gyroscope-accelerometer-support-when-exporting-for-the-web)), so the web build reads the browser's `devicemotion` event through JavaScriptBridge. Desktops never report motion, so they get the rub fallback.

## The modes

The drop-down lists them roughly from simplest to most demanding (Claude's first guess at their difficulty at the middle level). The on-screen difficulty guess was replaced by the difficulty slider (2026-11-22, see [Difficulty](#difficulty)). Every mode plays in the one box at 80% speed; the touch counts 40 px above the finger except in Reel Spin and Beat Notes, where it counts right under it.

![The nine modes as first built with two boxes, mid-play: Slide Guide, Shake (rub fallback), Tap Tempo; Reel Spin, Hookset, Hold Hop; Lost Ref (bottom box out), Beat Notes, Twin Drift. The top box is the shadow pad, the bottom box the real pad. Two boxes, Hookset, Hold Hop and Lost Ref were replaced on 2026-12-02.](img/2026-11-21-fight-box-modes.png)

![The fight box since 2026-12-02, in the web build at phone size: the mode list (seven modes) and Slide Guide's card; Wake Trail (the wake with chevrons, the fish at its head, the finger in the band under the box); Slide Guide; Shake (rub fallback, matching FAST); Reel Spin on its disc (no gap); Beat Notes (no gap); Twin Drift (two cursors, squares kept apart); and the warning between a fish's sections (Bagnazu: "Section 2/2: Slide Guide", "Finger under the box"). The fish-test frames come from a test build whose sections start almost full.](img/2026-12-02-fight-box-modes.png)

![Tap Tempo as a drum (2026-12-02, issue #41), in the web build: the intro card; difficulty 5 with cyan centre notes, black edge notes and a big both-at-once note in the lane above the drum (cyan centre, black edge); and difficulty 10, with busier bars. The misses are the test script's off-beat taps.](img/2026-12-02-tap-tempo-drum.png)

| # | Mode | What the player does | Fingers | What the slider changes (easy → hard) |
| --- | --- | --- | --- | --- |
| 1 | **Slide Guide** | Keep a finger on a ring that wanders around the box; its speed swells and eases. | 1 | Ring radius 16 → 9 px, speed ×0.7 → ×1.4, bigger speed swings, drains faster |
| 2 | **Wake Trail** | **A snake game since #588** (Deo: "you are controlling the fish itself and you need to go around and eat stuff, basically the snake minigame"). Steer the fish on a grid with the four arrows under the box, the only thing a finger can press; eat the bait to fill the line and grow the wake (a hook with a small bait on it since [#1069](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1069); "food" until then); bumping the edge or your own wake drains it (biting the wake cuts it there). A controller's stick or d-pad and the arrow keys press the same arrows. Until #588: keep a finger inside the wake and follow it the way the fish went. | 1 | Grid 10 → 13 cells, a cell every 0.24 → 0.15 s, each bite fills 0.14 → 0.12 and grows the wake by 2, a bump drains 0.08 → 0.12 #612 (Deo: "give 25% more points… allow the fish to cross boundaries all loop back on the other side of the screen… the fish tail wake should reset when they catch the fish, or the current fish is lost"): each food fills 25% more; the fish swims out one side and in the other, so the only snag left is biting its own wake; and the wake starts fresh and short for each fish (`FightMode.fish_ended()`, which Debug › Fish games calls when a fish is caught or lost; a trip already starts a new game for each fish). |
| 3 | **Shake** | Just shake: one meter shows how hard, and harder fills faster. A breather between hard sections. No sensor: rub back and forth. | 0–1 | A harder shake or faster rub counts as "good", fills slower, stopping drains faster |
| 4 | **Tap Tempo** | A drum, like Taiko no Tatsujin: notes scroll along the top of the box; hit the cyan centre for cyan notes, the black edge for black notes, both at once for big notes, and drum fast on yellow rolls. No gap. | 1–2 | 90 → 130 BPM, notes cross the lane in 1.8 → 1.1 s, tighter windows, more eighths, sixteenths and both-at-once notes from the middle levels up. Since [#682](https://github.com/Deovandski/Sinoi-the-fisherman/issues/682) the drum is a Venn diagram, L and R, for everyone (Deovandski: "It makes more sense than the original idea from Taiko drums we inspired from"): tap L for cyan notes, R for black ones, both for a big note; a mouse plays L with the left click and R with the right. |
| 5 | **Reel Spin** | Slide around a wide disc the way the arrows go, inside a speed band, to reel; when the fish runs, the rim and arrows go red and still: ease off or the line snaps; when it swims at you ("Crank it!"), spin fast. No gap. | 1 | Narrower reel band, slower allowed speed on runs, tension builds faster, longer runs, harder fish turn anticlockwise and back (#379), faster cranking needed |
| 6 | **Beat Notes** | Tap numbered circles as their rings close; drag notes: hold and follow the ball. Metronome on. No gap. | 1–2 | 80 → 120 BPM, preview 1.5 → 0.8 s, smaller circles, tighter windows, drags and half-beats sooner |
| 7 | **Twin Drift** | Two thumbs (Deo, 2026-12-07, #417, asked to say "thumbs"; first index and middle) each keep a square that drifts in its half of the box, at different speeds, never closer than two fingers. | 2 | Squares 24 → 16 px, speed ×0.7 → ×1.4, squares can be 20 → 34 px apart vertically |

Cut on 2026-12-02: **Hookset** (flick the way an arrow points as a ring closes; don't flick on an X), **Hold Hop** (press a small spot as its ring closes, hold, lift on LIFT) and **Lost Ref** (Slide Guide where the reference box goes out for a while). Their descriptions as built are kept below and in the [ideas log](05-ideas-log.md).

### Difficulty

Decided by Deovandski, 2026-11-22: **every mode can be easy or hard**, so later each fish can set its own difficulty per mode.

- In `fight_modes.json`, a tuning value written as `[easy, hard]` is blended by the difficulty; a plain number stays the same at every level. Each mode has at least three values that change.
- In code, the difficulty runs from 0 (easiest) to 1 (hardest). The touch test's slider shows it as 0–10 in whole steps; 5 is the middle.
- A fish will store a difficulty per mode (for example "Slide Guide at 0.3, Wake Trail at 0.7"); his rod then takes its share off.
- Playtest results are recorded per mode **and** per level, so the ranking can compare modes at the same level and show how steep each mode's curve is.

### Details and tuning

Approximate values at the middle level (5); the easy and hard ends are in `fight_modes.json`. Meter changes are fractions of the meter.

- **Slide Guide.** Ring radius about 12 px; fills about 0.12/s on target, drains 0.10/s off it. Speed wobbles ±35% over about 17 s.
- **Wake Trail** (Deovandski's design, 2026-12-02; replaces Hookset and Hold Hop). Slide Guide "delayed": the fish (a gold head) steers on a smooth random course, turning back from the edges, and leaves a wake behind it: its path over the last 2.1 s, about 10 px either side; the fish covers 37% of the box a second (48% at difficulty 10, Deovandski: 20% faster than the first hard setting). Anywhere inside the wake counts while the finger goes the fish's way (fills 0.105/s); going back down the wake towards its tail is "Wrong way!" (drains 0.055/s); outside the wake drains 0.10/s. You don't have to catch the head, but the wake fades from its tail, so a finger that dawdles has it fade out from under it ("Keep up!" warns when you're in its last 30%). Chevrons along the wake show the way. Like a wire-loop game: stay inside the tube, go forwards.
- **Shake** (one meter since 2026-12-02, Deovandski: "the user just had to shake. Extra points for shaking harder."). How hard you shake is the phone's acceleration without gravity, smoothed, over 6.5 m/s² at the middle level: 1.0 is a good shake. From 0.3 up it fills 0.135/s times that number, up to 2.5 times (so a hard shake fills a section in about 2–3 s of fight time); below 0.3 it drains 0.045/s. The meter on the left shows it: the white line is a good shake, the gold part above it the bonus. It's meant as **relief**: a breather between the hard sections of a fish with several (Sanbi's third section). Before that, the same day, it was two speeds (SLOW and FAST, judged by tempo), and before that a SHAKE/STILL gauge with a line to hold: both too fussy. Rubbing counts while the finger keeps turning back, faster rubbing as harder; one long swipe doesn't fill it.
- **Tap Tempo** (a drum since 2026-12-02, Deovandski's design after Taiko no Tatsujin). A lane along the top of the box; notes scroll right to left and are hit as they reach the circle on the left (1.45 s from the lane's end at the middle level, 110 BPM). Below it the drum: a cyan centre and a black edge, played right under the finger. Cyan notes take the centre, black notes the edge; the wrong part is a miss (0.06). Big notes (a cyan centre in a black ring) take both at once, one finger on each, within the good window; one part only gets half marks. Yellow drumrolls take every tap (0.012 each) until they end. Perfect ±58 ms (0.0525), good ±115 ms (60% of that); a missed note drains 0.06; a tap with no note near costs nothing. The chart is made bar by bar: easy is quarter notes with rests; eighths come more often as the difficulty rises; sixteenth runs (three notes) and big notes start from about level 4 (their chances are below 0 until then). Before 2026-12-02 it was "tap anywhere" in phases (steady, faster, slower, a rhythm to repeat).
- **Reel Spin.** A wide disc, like a vinyl record (since 2026-12-02): the finger counts anywhere between the label (12% of the box from the middle) and the rim (42%), right under the finger with no gap; off the disc it doesn't reel ("Onto the disc!"). Reel band 0.8–2.2 turns/s; during a run, keep under 0.35 turns/s. Tension builds when too fast (twice as fast during a run) and a snap costs 0.25. **Since 2026-12-02 ([#52](https://github.com/Deovandski/Sinoi-the-fisherman/issues/52)):** a fish takes about 30% less time (fill 0.09 → 0.11 a second: a steady player lands one in about 8 s instead of 11-12 s, at every difficulty); between reeling spells the fish either runs or, 30-40% of the time, swims at the boat: **Crank it!** (gold rim, gold band, hurrying arrows) asks for at least 2.0-2.5 turns/s for 1.5-2.2 s, reels in 1.5x faster and can't snap; slower loses line ("Faster!"). A run now gives 0.6-0.45 s before the tension climbs: before, at difficulty 10, even stopping the instant a run started snapped the line (the spin reading takes about a third of a second to drop), about 8 snaps a fish.

  ![Reel Spin in the web build: reeling in the green band (left); "CRANK IT!": the rim, the speed band and the arrows turn gold, and the band runs to the top of the speed meter (right).](img/2026-12-02-reel-spin-crank.png)
- **Hookset** (cut 2026-12-02). The ring closes over 1.0 s at first and 0.6 s after 40 s; diagonals join after 16 s. Perfect ±0.10 s, good ±0.22 s, late or early up to 0.38 s. A flick is at least 16 px at 160 px/s or faster. X decoys (20%) start after 14 s.
- **Hold Hop** (cut 2026-12-02). Spot radius about 7 px plus 4 px of slack. The ring closes in 0.9 s; press perfect ±0.12 s, OK ±0.25 s. Hold 0.8–1.6 s, lift perfect ±0.12 s, OK ±0.25 s. Aim only scales the press reward (100% centred, 75% inside, 45% in the slack); a press outside the slack costs just 0.02. Pressing early, lifting early, or missing the spot costs 0.12, lifting late about 0.1; more than 0.3 s outside the spot breaks the hold (0.12).
- **Beat Notes.** No gap (2026-12-02): the finger taps the circle itself. 100 BPM, preview about 1.2 s, circle radius 10 px, drag follow radius 16 px. Perfect ±60 ms, good ±120 ms, OK ±180 ms; a tap on a circle earlier than that (within 350 ms) is an "Early" miss, like osu!'s. The chart is endless: sparse and quarter-note bars first, drags after about 20 s, half-beats after about 34 s. Dropping a drag costs 0.06.
  - **Easier from [#255](https://github.com/Deovandski/Sinoi-the-fisherman/issues/255)** (2026-12-04; players kept failing it in the Sanbi's fight, difficulty 5–7). At difficulty 6: circles about 12 px (radius 15 easy to 10 hard), the ring takes about 1.4 s (1.8 to 1.1), perfect about ±76 ms, good ±148 ms, OK ±240 ms. A tap hits the circle in reach that's due soonest, so a tap out of number order still counts on the circle it's on.
  - **Where the finger goes**, in every mode:
    - Every section's banner says "Finger right on the box" or "Finger under the box" (it used to say so only when the gap changed). Since #333 it shows the touch helper instead of the words ([chapter 14](14-touch-standard.md)).
    - In a no-gap mode, the ring round the finger is wider (9 px), so it shows round the fingertip.
    - A tap under the box in a no-gap mode shows "Finger right on the box", at most every 3 s. Since #333, the touch helper alone.

    ![Beat Notes at difficulty 6: the card, a finger on circle 1 with its wider ring, a section's banner with the finger note, and the nudge after a tap under the box.](img/2026-12-04-beat-notes-easier.png)
- **Lost Ref** (Deovandski's design, 2026-11-22; replaces Flip; cut 2026-12-02 with the two boxes, its pulse-then-flash warning kept as the transition between a fish's sections, [chapter 06](06-fish-fights.md)). Wraps Slide Guide (`"inner"` can name another mode). After 6–9.5 s of normal play: (1) both boxes pulse for about 1.2 s; (2) the bottom box goes out, red with an arrow pointing up, and the player plays in the top box, the only one left, for 4.5–6 s; (3) the top box flashes yellow and the red bottom box shows an arrow pointing down: for 1 s the player is back in the bottom box with no reference; (4) the top box returns as the reference. Fingers in the old box stop counting when play moves; a finger slid into the new box starts counting without lifting. The challenge is losing the reference box, not reading a turned picture.
- **Twin Drift.** Squares 20 px wide, at least 46 px apart centre to centre; each has its own speed curve, so they drift in and out of step. Both covered fills 0.10/s; one covered drains slowly (0.03/s); none drains 0.10/s. With two fingers, the left finger counts for the left square.

## Predicted ranking at the middle level (2026-12-02, kept for the record)

No playtest ranking replaced it. Since 2026-12-24 a game is judged by its light instead: Deovandski plays each one and says Ready or Needs work ([chapter 17](17-definition-of-done.md#a-mini-game-is-done)).

| Rank | Mode | Why Claude expects this |
| --- | --- | --- |
| 1 | Slide Guide | One finger, continuous, forgiving: off-target only drains slowly. |
| 2 | Shake | No precision at all: just shake (it's the breather). Rub may feel harder than shake. |
| 3 | Tap Tempo | Easy levels are a slow drum beat on a big target; hard levels (sixteenths, both-at-once notes) may belong much lower in this table. |
| 4 | Reel Spin | Continuous, but needs a feel for speed and quick reactions to runs; the wide disc makes the aim easy. |
| 5 | Wake Trail | Like Slide Guide with more room (the whole wake), but sharp turns and the fading tail punish a lazy finger. |
| 6 | Beat Notes | Reading ahead, timing, aim and drags all at once; rhythm-game players will find it easier than others. |
| 7 | Twin Drift | Two independent targets with one hand fights finger enslaving directly. |

The first ranking (2026-11-21) also had Hookset 5th, Hold Hop 6th and Lost Ref 7th.

## Interpretations and answers

Where the brief left room, Claude made a call; Deovandski's answers (2026-11-22) are recorded here and in the [ideas log](05-ideas-log.md).

- **Flip → Lost Ref:** Claude first read "the screen inverts" as swapping the boxes and turning both upside down. Deovandski: it's less of a flip and more "you lost the reference box". Rebuilt as Lost Ref (above).
- **Hold Hop:** the press got a timing (a closing ring, like osu!) so that "the touch part is more punitive" has something to judge; a press outside the spot is only a small penalty. Deovandski will check it in playtests. (Cut 2026-12-02 for Wake Trail.)
- **Wake Trail (2026-12-02):** Deovandski described a wire-loop game where the finger follows the head of a moving circle along the trail it leaves. Claude's calls: anywhere inside the wake counts (not just near the head), going back down the wake drains a little rather than being an instant fail, and the wake laid before play starts is already there so there's something to get into. The name is Claude's (a fish's wake); Deovandski can rename it.
- **Wake Trail's bait (2026-12-22, [#1069](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1069)):** Deovandski: "switch to "eat the bait" and have a hook with a small bait on it instead of an apple". The hook is white and the bait gold, so every look reads both; at the edges it's kept inside the box.

![Wake Trail with its bait on a hook, in the LCD, Old as Gabiro and Bluish looks](img/2026-12-22-eat-the-bait.png)

- **Shake slow/fast (2026-12-02):** Claude read "slow and fast shake" as tempo (how often the phone changes direction), not force, with a wide neutral zone between the two so nothing has to be exact. Replaced the same day by one meter (just shake, harder fills faster).
- **Tap Tempo as a drum (2026-12-02):** Claude's calls: notes scroll right to left to a hit circle on the left, as in Taiko; the drum is played with no gap (the lane is above it, so the hand never covers what's coming); the wrong part is a miss, as in Taiko, but a tap with no note near is free; a big note hit on one part gets half marks; drumrolls stay (they were the old "Faster!" phase); big notes and sixteenths start around level 4. There's no music yet, only the hit sounds.
- **Tap Tempo:** "more rhythmically" became call and response (the fish taps a bar, the player repeats it). Confirmed, then replaced by the drum on 2026-12-02.
- **Ratings were saved** (save format v3), then the rating boxes were removed in favour of the slider (issue #16). Results are still saved per level. Deovandski: change the save format freely until alpha (see [SAVE_FORMAT.md](../SAVE_FORMAT.md)).
- **Shake:** works in the Android app and in Chrome on Android. iPhone browsers need a permission prompt that isn't built (Android is the target).
- **Sound:** placeholder beeps made in code (metronome, hit, miss, catch) until real audio exists. The rhythm modes rely on them.

## How the modes could fit the game (proposal)

- A fight becomes a short sequence of **segments**, each a mode (now built: fish sections, see [chapter 06](06-fish-fights.md)): common fish use one or two easy modes, harder fish chain more, legendaries add two-finger segments (matching the difficulty ladder in chapter 02).
- **Each fish sets a difficulty per mode** (0–1), using the same `[easy, hard]` blend as the slider.
- ~~**Tackle edits the tuning**~~ of one mode or of single values. Not built, and dropped on 2026-12-24: a rod takes a share off every fight's difficulty instead ([chapter 02](02-design-direction.md#bait-and-tackle-decided-built)).
- **Lore fish** map onto modes: Sanbi's decoys were Hookset's X and need a new home now Hookset is cut (fake wakes in Wake Trail, perhaps); the Fihi's shock and the Ptaina's stun are fish skills over Shadow Taps and Depth Lane since 2026-12-24 ([chapter 11](11-more-modes.md)).
- Modes that rank too hard or feel bad get cut or kept for legendaries only; the ideas log records which and why.

## Art and sound needs (later)

The prototypes draw everything in code. Final art needs: ring and square sprites; a wake (tube, chevrons) with the fish at its head; a record-like disc with a handle; a shake meter; a drum (cyan centre, black edge) with its note lane and cyan, black, big and drumroll notes; a tension gauge; hit and miss bursts; the box's warning pulse and flash for section changes; the finger band under the box and the cursor ring. Sound needs a metronome, hit and miss sounds, a reel click and a line snap. These will be added to the [illustrator brief](../art/illustrator-brief.md) once the modes that survive playtesting are known.

## Ready, Testing, Needs work (#409)

Deovandski, 2026-12-07: "We should start locking some games down as \"Ready\" and avoid making further changes. On the debug menu screen for selection of games, add a red, yellow and green lights. Mark slide guide, wake trail, shake as green. Also, when a game is green, ask me before making changes on that minigame code."

- **The lights:** every fish game and land game has one, shown before its name in the Debug › Fish games and Land games pickers and at the end of its footer.
  - Green: **Ready**. The first three were Slide Guide, Wake Trail and Shake; Wake Trail went back to Testing in #588 to become a snake game (Deo: "Flip the game back to orange light").
  - Yellow: **Testing**, the default.
  - Red: **Needs work**.
- **Where:** `game/data/game_status.json`, read by `GameStatus` (`scripts/fight/game_status.gd`).
- **The lock:** a Ready game keeps a SHA-256 fingerprint of its script (a land game's engine) and of its entry in `fight_modes.json` or `land_games.json`. `python3 tools/game_status.py --check` (CI) fails when either changes.
- **How a game gets there** (Deovandski, 2026-12-24): he plays the 29 fish games first, a few at a time in Dev Mode, and says Ready or Needs work for each. Since 2027-01-02 the new fishing fight comes before them: they leave the line for it, and are judged where they go ([chapter 18](18-the-fishing-fight.md#where-the-29-fish-games-go)) *(inferred)*. Shake Rub and Slide Guide are the two Ready ones so far.
- **Changing a Ready game:** ask Deo first. With his OK, the game goes back to Testing, or gets a new fingerprint (`--lock <id>`).

## The fight clock (#449)

Deovandski, 2026-12-09, after Tap Tempo "skips ahead like it's hitching" (#447): "maybe we should cap it to the frame rate? And choose either 30, 60 or 120 based on the phone resources?" Then: "Let's make this change universal including for the games we are dealt with for the fight clock."

- **The problem:** every mini-game moves by the frame's real seconds. When a frame freezes (a shader compiling, the phone busy for a moment), the next frame carries the whole frozen time, so notes, rings and fish jump ahead at once. #447 removed the biggest freezes (the season shader's warm-up); the clock keeps any that are left from showing as jumps.
- **What the research said** (Research by Deovandski and Claude):
  - Capping the step is the standard fix, but engines use big caps against runaway slowdowns: Unity's maximum frame time (1/10 to 1/3 s), the classic "Fix Your Timestep" loop (0.25 s), some engines 50 ms. Godot only slows its clock below about 7.5 FPS, so an 80 ms freeze went straight through.
  - Rhythm games with a song follow the song's clock, so the notes stay on the music. Our games have no song to follow (the drum sounds play on the player's hits), so pausing the notes through a freeze keeps everything in step.
  - Choosing 30, 60 or 120 FPS per phone is *frame pacing* (Android's Frame Pacing library). It's about smoothness and battery, not jumps, so it's a separate choice: the Battery saver below (#451).
- **The rule:** one clock in the fight box (`FightClock`, `scripts/fight/fight_clock.gd`, used by `FightStage`), so it covers every fish game and land game, the Ready ones included (Deo's OK above). A frame moves the game by at most **twice the phone's normal frame**, where the normal frame is the median of the last 31 frames:
  - 60 FPS phone: the cap is 33 ms, so an 80 ms freeze moves the game 33 ms;
  - 30 FPS phone: the cap grows to about 67 ms, so a phone that's slow all the time is never slowed down further;
  - 120 Hz phone: the cap never drops below 1/30 s, so a missed frame there passes untouched;
  - never more than 0.1 s, however slow the phone.
  - A few freezes in a row don't change the median, so they stay capped.
- **What isn't capped:** the 30-second section timer and the session's times stay in real seconds, so a freeze never gives extra time. Normal frames are untouched, so the Ready games play exactly as before except during a freeze, and their fingerprints don't change (they cover each game's own script and entry, not the fight box).
- **Tests:** `tests/test_fight_clock.gd` (steady frames, a freeze, slow and fast phones, the ceiling, and the fight box itself: a 250 ms freeze moves the mode one cap and the section timer the full 250 ms).

### Battery saver (#451)

Deovandski, 2026-12-09: "Do that, expose that on the settings, and have that default off. If the user wants to save battery, they can turn that on."

- **The switch:** Settings (the gear) › **Battery saver**, under Language. **Off by default.** On, the game draws at most **60 frames a second** (`Engine.max_fps`); off, it draws as many as the phone shows (no cap).
- **Why 60:** a 180 x 320 pixel game looks the same at 60 as at 120, and a 120 Hz phone drawing twice as many frames uses more battery *(inferred)*. Godot's cap limits how often the game draws, not the screen's own refresh rate, so the saving is the game's work, not the screen's.
- **Why off by default:** Deo's call: the player chooses.
- **It works with the fight clock:** the mini-games' clock (above) follows any frame rate, so the games play the same at 60 or 120.
![Settings with the Battery saver row under Language, off, in English, German and Arabic](img/2026-12-09-battery-saver-settings.png)

- **Where:** `BatterySaver` (`scripts/battery_saver.gd`); the save's `settings.battery_saver` (save version 44); SaveManager applies it whenever a save loads, so the cap is right from the first screen and after an import.
