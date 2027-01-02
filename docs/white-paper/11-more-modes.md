# 11 — More fight-box modes (research and proposal)

Recorded December 3, 2026 from Deovandski's brief in [issue #166](https://github.com/Deovandski/Sinoi-the-fisherman/issues/166). **Status: being built as prototypes** ([issue #168](https://github.com/Deovandski/Sinoi-the-fisherman/issues/168); Deovandski, 2026-12-03: "Add all of it! Nothing better than playing it live! There's a reason we're doing pre-production"). Each idea becomes a mode on the fight-box test screen (Debug › Fight box, the drop-down) and is ranked by playtests, like the first modes. See [Build status](#build-status-issue-168).

> I want you to go on a research spree of other mobile games, specifically ones that have interactive play. Propose at least 15 more gimmicks for the "fishing". One of them I want is a flappy bird style play. Another will be like those games where you're running in place and the roads are coming from up down and you have to keep changing lines due to obstacles. We're packing all kinds of mini games here. Also look at the gimmicks on Deovandski repo for reference.

## Ground rules every new mode keeps

These come from the decisions already made (chapters 02 and 04), so a new mode drops into a fish's sections without new rules.

- **One box**, low on the screen, with the touch counting 40 px above the finger (or `"gap": 0` for modes you touch directly). Base width 180 px; the view can be wider (201 px on a Pixel 8 Pro), so modes lay out with anchors.
- **The catch meter** is the score: good moves fill it, mistakes drain it, full = caught, empty = it got away. No mode has its own "game over"; a crash is a drain, and the fish swims on. This turns endless-runner deaths into a tension the player can recover from.
- **At most two fingers**, index and middle of one hand, and every mode must be playable one-handed at the start.
- **Difficulty 0–10** blends an `[easy, hard]` pair for every number in `fight_modes.json`, so each fish can set its own level, and tackle can soften one.
- **Touch first; motion only as a side flavour** with a touch fallback (Shake's rule).
- **Mechanics only, never names or assets** from other games (chapter 02). The proposed names below are working titles.

## Research: what mobile games do with touch

Research by Deovandski and Claude: Deovandski asked for a Flappy Bird style run and a lane runner and pointed to his own mini-games; Claude went through the rest.

| Game | The interaction | What we'd take |
| --- | --- | --- |
| Flappy Bird | Tap anywhere and the bird flaps up; stop and it falls. Pipes come from the right with a small gap. Researchers at NYU showed that gravity, flap speed, gap size and spacing alone move it from impossible to easy. | **Leap Run** (Deo's request): tap-to-rise through gaps, tuned by the same few numbers |
| Jetpack Joyride | Hold anywhere to rise, release to fall; only the height is yours, the speed is not. Lasers are telegraphed by a thin warning beam. | **Hold-to-rise** variant of Leap Run; warning beams for incoming snags |
| Subway Surfers | Three lanes: swipe left or right to change lane, up to jump, down to roll; swipes still work mid-jump. The studio balances it with collider sizes and how fast a swipe registers. | **River Run** (Deo's request): the lane runner |
| Crossy Road | Tap to hop forward one row, swipe to sidestep, and hop backwards to dodge. Rivers have logs and lily pads, and the screen pushes you on if you wait too long. | **Current Crossing** |
| Ridiculous Fishing | Three phases: tilt to dodge fish while the lure sinks, catch every fish you can on the way up, then tap to shoot them out of the air. | **Deep Drop** and **Leaping Catch** |
| Fruit Ninja | Swipe to slice; three or more in one swipe is a combo; bombs end the run, so you learn to abort a swipe. | **Net Sweep** |
| Stick Hero | Hold to grow a stick, release to drop it as a bridge: too short or too long and you fall. | **Cast Length** |
| Knife Hit | Tap to throw a knife into a spinning log, never into a knife already stuck in it. | **Spinning Snag** |
| Angry Birds | Drag back and release: the slingshot's pull sets direction and power, and the pull feels more tactile on glass than on a stick. | **Slingshot Cast** |
| Cut the Rope | Swipe across ropes to cut them, so the candy swings and falls into the mouth. | **Weed Cut** |
| Duet | Two dots on one ring; touch left or right to turn it, and neither dot may touch the falling blocks. | **Twin Lures** |
| Color Switch | Tap to bounce up and pass only through the part of each spinning ring that matches your colour. | **Scale Colours** |
| Helix Jump | Drag sideways to turn the tower so the ball drops through gaps; red segments end the run; three gaps in a row make a fireball. | **Coral Spiral** |
| Rise Up | You don't steer the balloon; you drag a shield that pushes obstacles out of its way, and swatting too hard sends debris flying. | **Line Guard** |
| Tomb of the Mask | Swipe and you slide until you hit a wall; you can queue the next turn before you stop. | **Reef Slide** |
| Piano Tiles | Tap the black tiles as they scroll, never the white ones; arcade mode keeps a steady speed and a missed tile ends it. | **Shadow Taps** |
| Tiny Wings | Hold to dive down a hill, release to fly off the next crest. | **Wave Ride** |
| Dave the Diver | Harpoon fishing with a fight minigame after the hit (a bar, mashing, or a timed key sequence). | Confirms the "fight after the hit" structure; the sequence-of-keys idea sits in **Knot Tying** |

### From Deovandski's own games

`Deovandski/Deovandski` keeps its mini-games in `src/components/reusable/` (README there). The ones that point at fishing:

| Deo's game | What it does | Where it leads here |
| --- | --- | --- |
| **IceFlasher** | Ice fishing with a working three-colour flasher: jig by scrolling or swiping, flick hard when the rod tip flashes, then reel with the line gauge in the green. | **Ice Jig**, a winter mode for Adrian |
| **PaperPlane** | Fold a paper plane, then throw it: precision decides the distance. | **Knot Tying**, a precision step before a cast |
| **PerfectEgg** | Four steps, each one of six tap mechanics (beat, mash, hold, release, stop the swing, exact count); misses fill one Chaos meter for the whole run. | The fish's sections are already this shape; "stop the swing" and "exact count" become **Harpoon Swing** and part of **Knot Tying** |
| **GoldPan** | Shake to settle the layers, tilt-and-wash the top off (too steep loses the gold), then a gentle swirl. | **Sand Sift**, for clams and pearls on the shore |
| **DinoAmbush** | The endless runner reversed: the dino dodges on its own and you spend mana throwing things at it. | **Tire It Out**, the fish runs and you throw |
| **WhackAMole** | Hit the character in a corner before it hides, faster for 30 s. | **Crab Thieves**, crabs stealing the bait |
| **StageKaraoke** | Bars scroll in on a pitch lane; steer by dragging. | **Depth Lane**: follow a depth line as the fish dives |
| **IsoDarts** (now in HusbandOutWorld) | A swaying aim on a board of territories. | The swaying aim of **Harpoon Swing** |

## The proposals

Twenty-four ideas, in four groups. The two Deo asked for come first. "Meter" says what fills and what drains it.

### Deo's two

| # | Working title | What the player does | Fingers | Meter | Difficulty 0 → 10 | Where it fits |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | **Leap Run** (Flappy Bird style) | The hooked fish swims upstream; tap anywhere in the box to make it kick up, let go and it sinks. Rocks and falls come from the right with a gap to slip through. A **hold-to-rise** variant (Jetpack-style) swaps taps for holding. | 1 | Each gap passed fills; touching a rock drains and the fish wobbles for a moment (no game over) | Gap 46 → 26 px, scroll ×0.7 → ×1.3, stronger gravity and kick, gaps vary more in height | Salmon-style runs up rivers and falls (Waterfall, Freeish's rivers); a natural "it's escaping upstream" section |
| 2 | **River Run** (lane runner) | Seen from behind the fleeing fish as the river rushes at you: **swipe left or right** to change lane (3 lanes, 4 on hard), **swipe up** to lift the line over a log, **swipe down** to drop it under a branch. Swipes count mid-jump. Bubbles in a lane are slack: grab them. | 1 | Bubbles and clean dodges fill; a snag drains and costs a lane change cooldown | Speed ×0.7 → ×1.5, more obstacles per second, logs and branches mixed in sooner, a fourth lane, shorter warning | River and delta spots (Deltacross); the "it's running downstream" section |

### Movement and dodging

| # | Working title | What the player does | Fingers | Meter | Where it fits |
| --- | --- | --- | --- | --- | --- |
| 3 | **Current Crossing** (Crossy Road) | Tap to make the fish hop forward one row across currents, swipe sideways to sidestep, and back-hop to dodge drifting logs and boats. The current pushes you on if you wait too long. | 1 | Each row crossed fills; a hit drains | Busy harbours (Sanbi's docks), the Triangle's currents |
| 4 | **Deep Drop** (Ridiculous Fishing's dive) | The lure sinks through the box; drag it left and right to **dodge** fish and jellies on the way down. Deeper = a better fish. | 1 | Depth reached fills; every bump drains | The start of a deep-sea fight, before the hook is set |
| 5 | **Coral Spiral** (Helix Jump) | The lure falls down a coral column; drag sideways to turn the rings and drop through the gaps. Red (stinging) segments drain; three gaps in a row make a "dive" that breaks the next ring. | 1 | Rings passed fill | Reefs and the islands |
| 6 | **Reef Slide** (Tomb of the Mask) | Swipe a direction and the fish slides until it hits a wall in a little reef maze; queue the next swipe early. Reach the open water (the hook) before the tide timer. | 1 | Pearls collected and reaching the exit fill | A puzzle-ish breather between fast sections |
| 7 | **Twin Lures** (Duet) | Two lures on one ring at the bottom of the box: press the left half to turn it one way, the right half the other; neither lure may touch the falling debris. | 1–2 | Debris passed fills; a hit drains | Two-hook rigs; a hard section for legendary fish |
| 8 | **Line Guard** (Rise Up) | The line rises to the surface on its own; drag a hand (Sinoi's net) to push driftwood and ice away from it. Pushing too hard sends debris spinning. | 1 | Height fills; a cut line drains a lot | Storms and the White Roundies' winter ice |
| 9 | **Wave Ride** (Tiny Wings) | In a storm, Sinoi's skiff rides the swell while the fish pulls: **hold** on the way down a wave, **release** to lift off the crest. | 1 | Clean launches fill; a bad landing drains | Storm weather (#145), the Triangle |

### Timing and aim

| # | Working title | What the player does | Fingers | Meter | Where it fits |
| --- | --- | --- | --- | --- | --- |
| 10 | **Cast Length** (Stick Hero) | Hold to pay out line, release to cast: the lure must land inside the ripple where the fish is. Too short or long and the fish moves. | 1 | A landing in the ripple fills (centre = more) | The bite, before the fight; also good for Fish sense |
| 11 | **Slingshot Cast** (Angry Birds) | Drag back from the rod and let go: the pull sets the angle and power. The day's wind (weather) bends the arc. | 1 | Landing near the fish fills | Casting on the open sea; ties the weather in |
| 12 | **Harpoon Swing** (Deo's IsoDarts swaying aim, PerfectEgg's "stop the swing") | An aim sways back and forth over a fish circling below; tap to throw when it's over the fish. | 1 | Hits fill (the fish's middle = more) | Big, slow fish; spearfishing off the rocks |
| 13 | **Spinning Snag** (Knife Hit) | A whirlpool spins a knot of kelp; tap to throw hooks into it, never into a hook already stuck there. | 1 | Hooks set fill; a clash drains | Whirlpools in the Triangle |
| 14 | **Scale Colours** (Color Switch) | Tap to bounce the lure up through rings of fish scales; it only passes the segment of its own colour, and its colour changes as it goes. | 1 | Rings passed fill | Night and Hash fish (their glow) |
| 15 | **Shadow Taps** (Piano Tiles) | Four lanes of water scroll down; tap the dark fish shadows, never the empty ripples. | 1–2 | Shadows tapped fill; an empty ripple drains | Schools of small fish; a rhythm section that isn't Tap Tempo's drum |
| 16 | **Depth Lane** (Deo's StageKaraoke pitch lane) | The fish's depth scrolls in as a lane; drag the line up and down to stay on it. | 1 | Time on the lane fills | Deep divers; it's Slide Guide in one dimension, so an easy section |

### Gestures and Deo's games

| # | Working title | What the player does | Fingers | Meter | Where it fits |
| --- | --- | --- | --- | --- | --- |
| 17 | **Net Sweep** (Fruit Ninja) | Fish leap out of the water; swipe through them to scoop them into the net. Three in one swipe is a combo. Spiny fish are the "bombs": stop the swipe. | 1–2 | Fish scooped fill; a spiny one drains | Schools jumping at dusk; the end of a big catch |
| 18 | **Leaping Catch** (Ridiculous Fishing's last phase) | As the fish breaks the surface it flips into the air; tap it at the top of its jump to grab it. | 1 | Each grab fills | The final moment of a fight |
| 19 | **Weed Cut** (Cut the Rope) | The fish is tangled in weed strands; swipe to cut them in the right order so it swings into the net. | 1 | The fish reaching the net fills | Swamps and lakes |
| 20 | **Ice Jig** (Deo's IceFlasher) | Winter ice fishing: swipe up and down to jig, flick hard when the rod tip flashes, then reel with the line gauge in the green. | 1 | Flicks on time and the gauge in the green fill | Winter (Adrian) lakes, a seasonal mode (#154) |
| 21 | **Knot Tying** (Deo's PaperPlane, PerfectEgg's "exact count") | Before a big cast, follow the path of a knot with a finger, then tap the exact number of wraps. A neat knot makes the line stronger for the fight. | 1 | Not a fight section: it sets the next fight's line strength | Before legendary fish |
| 22 | **Sand Sift** (Deo's GoldPan) | Shake (or rub) to settle the sand, tilt to wash the top off, swirl gently: clams and pearls stay at the bottom. Too steep and they wash out. | 1 + motion | What's left at the end | Shore digging, a side activity (Freeish, Sanbi's beach) |
| 23 | **Crab Thieves** (Deo's WhackAMole) | Crabs pop out of holes around the bait box; tap them before they steal the bait. | 1–2 | Each crab tapped fills | A waiting game while the bobber sits |
| 24 | ~~**Tire It Out**~~ (Deo's DinoAmbush; cut, #383) | The fish runs on its own and dodges; you spend stamina throwing pebbles and splashes to turn it back towards the net. | 1 | The fish tiring fills; wasted throws drain stamina | A reversal: the fish is the runner |

## Suggested order to prototype

1. **Leap Run** and **River Run** (Deo's two).
2. **Cast Length**, **Harpoon Swing** and **Net Sweep**: cheap to build, and each is a new verb (hold-and-release, stop the swing, swipe through).
3. **Ice Jig** and **Wave Ride**: they tie modes to the seasons and the weather that were just added.
4. The rest, as fish need them.

The cheap test for each: does it feel like **this fish** doing something (running upstream, diving, leaping), and is it readable in under three seconds?

## Build status (issue #168)

Every new mode is in `game/data/fight_modes.json`, can be picked on the fight-box test screen, and has a **Demo** (the toggle next to the drop-down): the mode plays itself with its own autoplay, so you can watch how it's meant to go before trying it. Demo catches don't count in the results. The same autoplay is what `game/tests/test_more_modes.gd` uses to check that good play fills the meter and doing nothing doesn't, at difficulty 0, 5 and 10. Swipes are read by one shared helper, `scripts/fight/swipe.gd`: a swipe counts as soon as the finger has gone 12 px within 0.45 s (mid-move, like Subway Surfers), or on release for a shorter flick.

| # | Mode | Status |
| --- | --- | --- |
| 1 | **Leap Run** (was Leap Run: Hold; id `leap_hold`) | Built (batch 1), then changed after Deo's playtest (#177): no longer gaps between rocks but a wave of current to follow. Hold anywhere to swim up, let go to sink, and keep the fish inside the wave (Wave Trail turned round). No finger gap. The tap version (Leap Run) is cut |
| 2 | River Run | Built (batch 1): 3 lanes at every level since #584 (Deo: "make it only 3 lanes instead of 4"; it was 4 from the middle level up). No finger gap (#177). **Isometric since #576** (Deo: "Check into making it isometric, but still keeping the vibe that we currently have. Something akin to the Tiger Electronics Sonic 3D Blast"): a 2:1 camera with the river from the box's top-right corner to the bottom-left, raised banks, trees and branches over the water, the fish's own sprite (Sinoi in Dodge the Herd) lifted off its shadow over a log and only its fin showing under a branch. The logic didn't change, only the drawing. In the LCD look it draws its own handheld screen: black segments stepping from slot to slot over a printed backdrop, faint ghosts of every segment #592 (Deo: "too close to the 'jumpiness' of the tiger LCD", and "Remove the 'Duck' option so that the only items is jump and evade left-right"): no branches to duck; the LCD's slots are `step` apart, from 0.25 (easy, nearly smooth) to 0.8 (hard), not 1.6, and the fish glides between lanes and arcs over a log in every look; on a controller L1 and R1 change lane and A jumps (the stick flicked does the same) |
| 3 | Current Crossing | Built (batch 2): tap to hop a row, swipe to sidestep or hop back; dawdling lets the current drag at the line. No finger gap (#177) #592: played on Wake Trail's four arrows under the box (Deo: "Add the same up/down/left/right buttons"), one hop a press, and the CPU moves at half its old pace, every 0.15 s (Deo: "The demo player is playing the game too fast. Slow that down by 50%") #614: redrawn so every look shows it (Deo: "Current crossing is currently broken. No obstacles or roads appear", on Sanbi Bluish): the river is the box's own water, the banks and driftwood stand out from it by brightness, the fish is the gold signal colour, with thin lines between rows. Its old dark blues, browns and greens all came out the same on a glowing look. |
| 4 | Deep Drop | Built (batch 2): steer the sinking lure around the fish and jellies coming up with the slider at the bottom of the box (#177: only the slider steers, so it's clear where the finger goes; no finger gap); every few metres without a bump fills the meter #592: on a controller, L1 and R1 (held) or the stick move the slider |
| 5 | Coral Spiral | A land game's engine since [#1029](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1029). Built (batch 2): slide along the strip at the top of the box to turn the coral (#177: only the strip turns it; no finger gap); three gaps in a row make a dive through the next ring; four bounces on the same coral drain a little #592: on a controller, L1 and R1 (held) or the left stick turn the rings (Deo: "let the left thumbstick left/right movement allow for control") |
| 6 | Reef Slide | Built (batch 2): swipe and slide to the wall, pick up pearls, reach the hook while the tide drains the meter. No finger gap (#177) #596 (Deo: "add a predictor for when the player gets themselves stuck, and have the section auto fail, consume time/energy and restart"): after each slide the game searches every slide from where the fish stopped; with no way to the hook it says "Stuck!", the maze shows red for a second, the meter drains (`stuck`), the trip loses `stuck_seconds` (10 s) on the Time Keeper, and a new reef starts. #650 (Deo: "reduce the time it takes to catch the fish by giving 30% more points for completing a reef, specially under 3 seconds (as bonus)"): the hook fills 30% more (`fill` 0.234 to 0.182), a reef finished within `quick_time` (3 s) adds `quick` on top with a "Quick!" pop, and the "No way to the hook" cue goes when the new reef starts |
| 7 | ~~Twin Lures~~ | Built (batch 2), cut after Deo's playtest (#177): "it seemed boring. Too much waiting around to take action" |
| 8 | Line Guard | A land game's engine since [#1029](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1029). Built (batch 2): drag the net to push driftwood and ice away from the bobber. The net grows with the difficulty, and waves slide past for a sense of motion (#177). #385 ("too easy"): every piece has its own speed, comes in at its own angle (from the top or a top corner), and some are heavy (darker, with a rim: 2.5 times as hard to shove, and a snag with one drains double); they aim closer to the bobber as the difficulty rises. Before, doing nothing at all filled the meter (+0.86 in 30 s at every difficulty); now it does only when easy (+0.38), and loses at 5 (-0.54) and 10 (-2.88). [#684](https://github.com/Deovandski/Sinoi-the-fisherman/issues/684) (Deovandski: "have the line in the center and objcets flying in from all directions"): the bobber sits in the middle of the box with its line running up out of it, ripples spread from it, and the pieces come from every side and corner, aimed near it, crossing the box and leaving on the far side; the net goes between the bobber and the nearest piece heading for it |
| 9 | Wave Ride | Built (batch 2). After Deo's playtests: a dive box at the bottom left (#177 added two boxes; #180 took the top one away). Press it to dive (faster down the slopes, keeps the skiff on the water), let go to fly off a crest; it glows when it's time to dive. No finger gap. Land along the downslope after a crest to fill. #386: an accelerator box above the dive box (Deo: "the accelerator button above the bottom button"): hold it on the water to push the skiff faster (`accel`); it glows green when the skiff is slow. With it the CPU at full skill now catches at difficulty 0, where before it caught at none #592: on a controller, L1 is the accelerator and A the dive (Deo: "Map >> button to RL and \/ to A"); the boxes show those buttons |
| 10 | Cast Length | Built (batch 3): hold to pay out line, let go to cast into the ripple; the middle fills more; the ripple drifts at higher levels. #387: reed beds up both sides (each 27% of the pad, the blades swaying and leaning in), so the eye stays on the cast straight up the open water (Deo: "so that the screen is more focused on just the vertical control") |
| 11 | Slingshot Cast | Built (batch 3): press, drag back, let go; the wind arrow pushes the lure sideways. The wind is random for each cast for now; tying it to the day's weather is a follow-up. #180: targets are only where a full pull can reach, wind included (corner targets had been out of reach, so the lure fell short). #382: no finger gap (the finger is right on the pull) #598 (Deo: "The top down style makes it hard to gauge how hard or easy it is to pull"): seen isometric, like River Run. The slingshot stands on the near bank at the bottom left and the water runs to the top right; dotted rings on the water mark a quarter, a half, three quarters and all of a full pull's reach, and a tension gauge beside the box fills as you pull, with a tick for each ring. A drag is as strong as it is long whichever way it goes, and the lure arcs over its shadow. The game underneath is unchanged. On a controller since 2026-12-24: the stick pulls the band back, as far as it's pushed, and A lets fly; a d-pad or the arrow keys walk the pouch about |
| 12 | Harpoon Swing | Built (batch 3): the aim swings side to side across the fish's line (and bobs off it at higher levels); tap when it's over the fish #614 (Deo: "Add a \"Launch harpoon\" button with an icon. Available on controller/mouse/touch. That way touch users can use the button and have the screen visible"): a Launch harpoon button with a harpoon icon along the bottom of the box throws (a tap anywhere still does); a mouse click and a controller's A press it, and on a controller the button shows A in place of the icon. Each fight picks the bouncing swing or (half the time, `wrap_chance`) one that sweeps one way off the edge and back in the other side, as fast on average. |
| 13 | Spinning Snag | Built (batch 3): tap to throw hooks into the spinning kelp; set enough and the knot is tied; it reverses now and then at higher levels. #180: the difficulty sets how many hooks are already in the knot (none when easy, up to 4), and they count towards the hooks a knot needs #618 (Deo: "colored sections tied to chunks of the wood, and nails of different colors. A cartridge showing the colors and how the nails will appear to the right of the launcher"): the knot is cut into coloured sections (two colours, four sections, when easy; four colours when hard) and every hook has a colour; a hook holds only in its own colour (within `edge`), and in other wood glances off and drains (`wrong_drain`). The cartridge right of the launcher shows the next four hooks in order; a hook whose wood is already full is swapped for one with room. For the accessibility options ("take into account the options we are offering as well"): each colour also has its shape (dot, triangle, square, diamond) on its wood, the waiting hook and the cartridge, so no colour has to be told by colour alone; the wood is drawn in the exact signal colours, so every look and High contrast give each its own ink, and High contrast lights the waiting hook's colour; Generous timing widens `edge`; Left-handed layout puts the cartridge on the left. |
| 14 | Scale Colours | A land game's engine since [#1029](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1029). Built (batch 3): tap to kick; get in through the bottom of a ring in your colour, hover inside until the top comes round to it, kick out. Glowing fish between rings change the colour. The four colours are the fight's signal colours, so they look the same in every season. #180: the rings shrink and the kick gets bouncier with the difficulty, and rings and the room between them are 5% bigger all round. #382: fills 40% faster (Deo: "Took me nearly 1 min to finish it") |
| 15 | Shadow Taps | Built (batch 3): four lanes, up to two fingers, touched right where the finger is (no gap). #180: 25% faster. #382: 30% faster again, and as the difficulty rises some fish come in other colours (blue, green, rust, purple): still fish to tap, so the eye goes by shape #600: trash (a can, an old boot) floats down now and then; tapping it costs more than a ripple (Deo: "add a piece of trash that acts against the player"). On a controller the lanes are X, Y, A, B; a mouse plays alone, with no CPU second finger #614 (Deo: "too easy. Increase spawn of thrash by 30% and speed by 10%"): trash 0.156–0.39 a fish, speed 89.4–169.8. |
| 16 | Depth Lane | Built (batch 3): drag up and down to stay in the lane. #180: no finger gap. #388: a slider down the left side, a dark grooved strip like Reel Spin's record (Deo: "a vynil slider on the left for the user to slide thier finger"); only a finger on it steers, as Deep Drop's slider, and a knob on it shows the lure's depth #600 (Deo: "When the lane dissapears, the user has to stop holding A, when the lane appears again they need to go into it and press A again… Harder means there's more 'jumping' around"): the lane breaks every `gap_every` world pixels for `gap_len` and comes back up or down by up to `jump` of the box; hold (a finger on the slider, or A) on the lane, let go in a gap (holding there drains, and the hold counts again only after a fresh press). The lane fills faster to make up for the gaps. On a controller the stick moves the lure #614: each stretch drawn from its exact start to its exact end (Deo: "the \"end of the lanes\" are flickering"), with a red X past each end and a green > before each start; the first stretch ends in a gap like the rest. A Hold button under the box takes the second finger on touch while the first steers (Deo: "In touch the user will press and hold on that with the other finger while the first uses the slider"); One-hand play presses it by itself and lets go in the gaps; on a mouse the slider follows the pointer and the left button holds; a controller is unchanged (stick and A). |
| 17 | Net Sweep | Built (batch 4): swipe through leaping fish, up to two fingers, touched right under the finger; three in one swipe is a combo; lift before a spiny one #600: the fish hit box is 30% wider on a controller (not the spiny fish); a mouse plays alone, with no CPU second finger |
| 18 | ~~Leaping Catch~~ | Built (batch 4), cut after Deo's playtest (#180): Net Sweep has most of it and is more fun |
| 19 | Weed Cut | Built (batch 4): swipe across strands to cut them; the fish swings on the rest (real rope physics); cut the last so it drops into the net. #180: the net is 25% bigger #600: on a controller A cuts the strand by the cursor (a stick can't swipe); since 2026-12-24 each strand has its own face button drawn on it instead, X on the left, B on the right and Y between |
| 20 | Ice Jig | Built (batch 4): jig by moving the finger up and down, flick up hard on the flash, then hold and let go to keep the gauge in the green. Not yet tied to winter: a fish or a place can pick it like any mode. #180: the fixed line gauge on the right is gone; a vinyl track there shows what to do (grooves sliding up and down with the jig, only up as the flick comes, and with the reel) and says Slow or Faster; no finger gap. #389: the jig scores the rhythm (Deo: "the rhythm of the user going up/down consistently"): each turn draws the fish in by `jig` times how steady the last few strokes were (each about as long as the last), from a quarter for a ragged jig to a little over full for a steady one, and the track says "Steady" when the rhythm wanders; the flick's window is 0.4 s longer (`window` [1.0, 0.75]) #600: the rhythm check is 20% more forgiving (`strict` 2.0, was 2.5); on a controller there's no button: the stick's height is the finger, jig it, flick it up to the top on the flash, hold it down to reel |
| 21 | Knot Tying | Built (batch 4) as a fight section for now: trace the knot, then tap the exact number of wraps. Whether it becomes a step before legendary fish that sets the line's strength is still an open question below. #180: the wraps step (counting coils on the hook's shank) is gone, and the paths spin and squiggle more: a spiral, a figure of eight or a row of loops #600: no timer of its own ("Too slow" went: the time is paid on the Time Keeper like any fight), and the CPU traces at half its old pace |
| 22 | ~~Sand Sift~~ | Built (batch 4), cut after Deo's playtest (#180): the sifting, and what to keep, isn't easy to notice |
| 23 | Crab Thieves | Built (batch 4): six holes round the bait box, up to two fingers. #180: the bait box in the middle is now the fish on the hook, and the crabs take bites of it #600: on a controller each hole has a button placed as the holes are (Y top, R1 upper right, B lower right, A bottom, X lower left, L1 upper left); a mouse plays alone, with no CPU second finger |
| 24 | ~~Tire It Out~~ | Built (batch 4): tap ahead of the fish to throw a pebble; a close splash turns it back to the net; throws cost stamina. Cut after Deo's play testing (#383): "The play is more frustrating than fun, and it's more like a lossing game as the fish will always be able to slip by." Scare Them Off, the land game on its engine, moved to Crab Thieves' engine, with the Wozens popping out of the holes |

Every chapter 11 mode still in (five were cut after playtests: Twin Lures, Leaping Catch, Sand Sift, the tap Leap Run and Tire It Out) is playable on the fight-box test screen, with a Demo. None is in a fish's sections yet: which ones stay, and for which fish, comes from the playtests.

## Fake Lips ([#735](https://github.com/Deovandski/Sinoi-the-fisherman/issues/735))

From the minigame proposals of 2026-12-13 (item F2), approved by Deovandski with no changes. The World Lore's Sanbi grow fake lips and tails as decoys, and the Dock Sanbi spits fake lips (Fauna › Sanbi), so this is their game: telling a real bite from a fake one.
- **How it plays:** three to six pairs of lips flicker on spots round the hook; one is real. Now and then it bites: it snaps shut and down. Tap it while it bites (a "Hooked!" fills the meter); a tap on a decoy drains it, a tap on the real one before it bites drains a little, and a bite let go by drains too. After each bite the lips move to new spots.
- **Harder:** more decoys, shorter bites, and decoys that twitch too. A decoy's twitch is a sideways shimmy with its mouth open, never the real one's snap shut and down: told apart by motion, not colour, so every look and High contrast read it.
- **Touch:** one finger, a tap (a Tap game: with the guides on, up to difficulty 7, the biting lip gets the corner arrows). **Controller:** a button per spot, placed as the spots are round the hook, as in Crab Thieves (Y the top, R1 upper right, B lower right, A the bottom, X lower left, L1 upper left). **Generous timing** widens the bite.
- **Which fish:** the Dock Sanbi (in place of Wake Trail) and the Sanbi and Hash Sanbi (in place of Reel Spin): Claude's pick, since the decoys are theirs in the lore. Wake Trail is in Testing to become a snake game (#588), and Reel Spin was the most used game (17 fish).
- **Balance** (the CPU player, 6 fights a cell): difficulty 0 caught by every skill; difficulty 5 four in six at skill 0; difficulty 10 none at skill 0, all at skill 5 and 10. Claude's first numbers in `fight_modes.json`.
## Chum Line ([#739](https://github.com/Deovandski/Sinoi-the-fisherman/issues/739))

From the minigame proposals of 2026-12-13 (item F6), approved by Deovandski with no changes: a game of restraint before a big fish. Nothing else in the fight box punishes doing too much. The scraps are the Fried Fish Balls' (World Lore, Kingdoms.md); chumming itself isn't in the lore.
- **How it plays:** tap to drop chum, and the big shadow swims closer. Each handful also brings small fish round the bait; too many at once (they turn red as it gets close) and the big one leaves, draining the meter. It drifts away again if the chum stops. When it sits in the gold ring, hold to set the hook: a green arc fills, and "Hooked!" fills the meter. Holding too early spooks it.
- **Harder:** a smaller safe chum budget, a shyer fish that drifts away faster, a smaller ring and a longer hold.
- **Touch, mouse, controller:** one finger, tapped or held anywhere (a Timing game: a mouse and a controller's A play it at the box's middle, #600). A press under 0.22 s drops chum; a longer one is the hold. **Generous timing** widens the ring.
- **Which fish:** the Fihi and the Piratu, and their Hash versions, in place of Reel Spin: Claude's pick, big fish that suit a slow approach, and Reel Spin was the most used game.
- **Balance** (the CPU player, 6 fights a cell): difficulty 0 caught by every skill; difficulty 5 five in six at skill 0; difficulty 10 none at skill 0, all at skill 5 and 10. Claude's first numbers in `fight_modes.json`.
- The mode fuzz test (`test_fight_modes.gd`) now pokes each game with its own seed, so adding a game no longer changes the others' runs (with one shared seed, a new game made Knot Tying's run fail).

## Glow Spear ([#738](https://github.com/Deovandski/Sinoi-the-fisherman/issues/738))

From the minigame proposals of 2026-12-13 (item F5), approved by Deovandski with no changes: spearfishing where the fish shows where the light bends it, not where it is. Fost stones glow with water and salt, and the Kasabodi has a Shine Sense (World Lore, Fauna.md and Natural and Crafted Resources.md).
- **How it plays:** a fish swims across under the surface; what you see is its glow, bent by the light. Its real body is a little ahead of the glow and below it, the more the deeper it swims. Tap there to spear it. A hit flashes the real fish green and fills the meter; a miss shows in red where it really was, and drains a little; a fish that swims off drains a little too. Unlike Harpoon Swing (timing a swing), this is aiming at a point you work out.
- **Easy end:** a faint ring and line show where the fish really is, so it's learned in a try or two, and the guides' corner arrows point there. From the middle up neither shows: working the bend out is the game.
- **Harder:** deeper fish (a bigger bend), faster fish, and a ripple that shifts the bend as it goes.
- **Touch, controller:** one finger, a tap (a Tap game); a controller moves the finger with the stick, twice as fast as in other games, and throws with A, a point easier. **Generous timing** widens the hit.
- **Which fish:** a second section for the Kasabodi (its Shine Sense) and the Trutawa (Fost Run's shiny ones), and their Hash versions: Claude's pick. The ticket suggested the Kasabodi's Crab Thieves sections, which became Scale Colours when Crab Thieves turned into a land game.
- **Balance** (the CPU player, 6 fights a cell): difficulty 0 caught by every skill; difficulty 5 two in six at skill 0; difficulty 10 none at skill 0, all at skill 5 and 10. Claude's first numbers in `fight_modes.json`.

## Fish Catch Fish ([#736](https://github.com/Deovandski/Sinoi-the-fisherman/issues/736))

From the minigame proposals of 2026-12-13 (item F3), approved by Deovandski with no changes: catching a fish by hand, the World Lore's sport of the same name (Sports, Games and Passtime.md: "Fish, while being able to swim, is the Fish Catch Fish"). Mode id `hand_tickle`.
- **How it plays:** a fish rests in the shallows. Stroke it slowly along its body and its calm bar fills; stroke too fast and it bolts to another spot, losing most of its calm and draining the meter a little. When it's calm a gold ring counts the grab window down: flick up to grab it, and a good grab fills the meter in one go (two or three grabs land it). Too late and it wakes. The only game that wants slow and gentle, then fast once.
- **Its own stroke check:** the hand's speed, smoothed over a quarter of a second, against a safe speed. Shake Rub's code (Ready, locked) isn't touched or reused.
- **Harder:** a narrower safe speed, a fish that drifts about while you work, and a shorter grab window.
- **Touch, controller, keyboard:** one finger strokes, then flicks up (a Follow game, with the finger right on the fish). A controller moves its hand with the stick and grabs with A (#592); the keyboard's arrows and Space or K do the same. The hand's top speed is below the safe speed up to about difficulty 6.7, so the arrows can be held there; above it, push gently or tap them. **Generous timing** widens the grab window.
- **Which fish:** a second (or third) section for the **Karkoi** ("a lazy pond fish"; lakes and rivers) and the **Tainhamu** (a dock mullet in the shallows), and their Hash versions: Claude's pick, for "shallow spots and rivers".
- **Balance** (the CPU player, 6 fights a cell): difficulty 0 caught by every skill; difficulty 5 four in six at skill 0; difficulty 10 none at skill 0, five in six at skill 5, all at skill 10. Claude's first numbers in `fight_modes.json`.

## Lean and Drag ([#734](https://github.com/Deovandski/Sinoi-the-fisherman/issues/734))

From the minigame proposals of 2026-12-13 (item F1), approved by Deovandski with no changes: read which way the fish runs and lean the rod against it. The World Lore's Fisherman profession (Professions.md), and Sinoi's Wozefaries blood that senses fish (Characters.md). Mode id `lean_drag`.
- **How it plays:** the fish runs left or right across the top of the box; the rod stands at the bottom, and the line is green while it leans against the run, red while it leans with it. Leaning against fills the meter; leaning with it drains it. The fish turns now and then, its head flicking first.
- **The drag, from difficulty 6:** the line's tension spikes. A warning bar flashes, then a second finger must hold to loosen the drag until the spike is over ("Eased!"). Not held, or let go too early, and it snaps progress back ("Snap!"). Holding it with no spike lets the fish take line, a slow drain. Below difficulty 6 it's a one-finger game.
- **Harder:** more frequent turns, fake flicks (the head flicks and it doesn't turn), and the drag.
- **Touch, controller, keyboard:** the first finger leans (where it is across the box), a second one loosens (a Follow game). A controller leans with the stick and loosens with R1 or A (#592); the keyboard's arrows and E, Space or K do the same. The ticket asked for the right trigger; a game's own buttons are buttons, so it's R1 (a trigger can't be read by a game yet). A mouse player gets the mouse helper for the second finger. **Generous timing** gives a longer warning before each spike.
- **Which fish:** strong runners, the ticket's pick. A third section for the **Bagnazu** (a heavy catfish) and the **Samiena** (the laughing shark), and a fourth and third for their Hash versions; the Samiena and the Hash versions reach the drag. Claude's pick.
- **Balance** (the CPU player, 6 fights a cell): difficulties 0 and 5 caught by every skill; difficulty 6 (the drag comes in) five in six at skill 0; difficulty 10 two in six at skill 0, five in six at skill 5, all at skill 10. Claude's first numbers in `fight_modes.json`.

## Net It and Read the Water ([#740](https://github.com/Deovandski/Sinoi-the-fisherman/issues/740))

From the minigame proposals of 2026-12-13 (items F8 and F9), approved by Deovandski with no changes: two short beats around a fight. His picks on 2026-12-18 are below.

**Net It** (mode id `net_it`): the finish of a big fish's fight. Carrying the catch out of the boat is the World Lore's Fisherman (Professions.md).
- **How it plays:** the tired fish breaches beside the boat, from a swirl in the water to where it will land. Hold a finger to put the landing net in the water, slide it under where the fish will land, and let go to lift as it drops in. Netted, the meter fills a big step; two good nets land most fish. A miss (lifted too soon, too late, or in the wrong place) drains it, and the fish leaps again: the "one more short section" of the proposal, inside the same section.
- **Easy:** a faint ripple shows where it will land, a big net and a long lift window. **Harder:** a faster breach, a smaller net and a shorter window.
- **Touch, controller, keyboard:** a Slide game, one finger. A controller slides the net with the stick and lifts with A (#592); the keyboard's arrows and Space or K do the same. **Generous timing** widens the lift window.
- **Which fish** (Deovandski: "Heavy fish 1 m and up"): the last section of every fish whose size reaches 100 cm, and of the Hash versions of those, at the range of the fish's own last section. That's 48 fish.
- **Balance** (the CPU player, 6 fights a cell): every skill lands it at difficulties 0 and 5; at 10, all at skills 5 and 10, none at skill 0. A short finisher, easy until the hard end. Claude's first numbers in `fight_modes.json`.

**Read the Water** (`scripts/fight/water_read.gd`): before the cast, not a fight-box game. Sinoi's Wozefaries blood senses fish and weather (Characters.md).
- **When** (Deovandski): before the first cast at a spot each day, kept in the save (`play.water_read`). Not before a new game's first fish ([#1068](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1068)): the first trips go straight to the float, so the first thing a player learns is the bite. The spots fished until then count as read that day.
- **How it plays:** the fight box shows the water and its signs: a seam where two currents meet (a dark line), a line of foam (white dots), the shade of a bank (a dark patch). Cast where they meet. "Fish hold here!" shows the spot, and that the bite comes sooner; a pick elsewhere shows "Not there" and the spot.
- **One thing with the wait** (#1068; Deovandski, 2026-12-22: "it's almost like I was playing a different game for a little bit and then it suddenly flipped back into watching the tackle on top of the water"): his float drops where he picked, and comes closer from there until it fills the box for Watch the Float. With Reduce flashing and motion it goes there at once.

![Read the Water on a phone, left to right: the signs with "Cast where the signs meet", the float dropping onto the pick, "Fish hold here! The bite comes sooner", then the float coming closer until it fills the box](img/2026-12-22-read-the-water-cast.png)

- **A good read** (Deovandski: both): the bite comes sooner (the wait × 0.6) and the fish's first section is a little easier (0.1 off its difficulty). Both numbers are in `trips.json` › `clock` › `water_read`.
- **Harder** at night and on water high on Hash fish: fewer signs, fainter, and up to two decoys.
- **Skippable:** a Skip button, and B or Esc. No time passes while reading.
- **Rolls:** the signs are a seeded roll of the day and the spot (#636), the same in every game.
- **Controller:** a cursor on the stick (the keyboard's arrows), A (Enter, Space) picks. **Generous timing** widens a good read.
- **In Dev Mode** (Dev Mode › Games › Read the water; Deovandski, 2026-12-24: "so that I can review it over and over", since something about it "is not quite there yet"): the read, the float and the bite over and over, by day, at night or on Hash water at night. Again shows the same water, Next a new one (`scripts/water_test.gd`).

## Fish skills ([#741](https://github.com/Deovandski/Sinoi-the-fisherman/issues/741))

From the minigame proposals of 2026-12-13 (item F10), approved by Deovandski with no changes: a fish's lore skill (World Lore, Fauna.md) as a short twist over whatever game its section plays, so each fish feels like itself without a new game per fish. His picks on 2026-12-18 are below.
- **How it works:** a fish section in `fish.json` names a skill with `"skill"`; the skills and their numbers are in `data/fish_skills.json`. `FishFight` hands the skill to the mode it makes, and `FightStage` steps it and draws it over the box (`scripts/fight/fish_skill.gd`). No game's own code changes, and the controls are the host game's. Each skill starts only once the section's difficulty reaches its `from`, and its first burst shows its name in a banner.
- **Stillwater** (Luchuka and Hash Luchuka, on Weed Cut): the water goes still and hides the game for a moment.
- **Flash School** (Sabala, on Slide Guide): silver decoy flashes across the box. Slide Guide is Ready, so this needed Deovandski's OK, given on 2026-12-18 ("Overlay on Slide Guide"); its code is unchanged. Steady, dimmer flashes with Reduce flashing and motion.
- **Heat Bloom** (Salauo and Hash Salauo, on Reel Spin, never Shake Rub): a boiling zone drifts about the box, and a finger in it drains the meter.
- **Tremor** (Bagnazu and Hash Bagnazu, on Reel Spin): the box shakes for a moment. Off with Generous timing and with Reduce flashing and motion.
- **Shock** (Fihi and Hash Fihi, on Shadow Taps; Deovandski, 2026-12-24): the box's edge lights up as a warning, then bolts cross it. A finger still on the box takes the shock once and loses a little of the meter; a lifted one loses nothing. Generous timing gives a longer warning, and the bolts stand still with Reduce flashing and motion.
- **Stun** (Ptaina, on Depth Lane; Deovandski, 2026-12-24): its hum freezes the whole game for half a second, fish and all, so only the rhythm breaks. Off with Generous timing.
- **No gear against them:** the insulated line and ear-plugs of chapter 02 are cut.
- **Fog:** Sea Steam is the Gufajira's, and a Gufajira can't be caught with a rod, so its fog goes on foggy weather (Deovandski, 2026-12-18): while the weather is Fog, or at Endlessfog, the box's edges dim in any fight. Off with Generous timing.
- **Left out:** Rusiara's song, which would pull at the player's controls; that fights the touch and accessibility rules (the ticket).
- The CPU stress tables don't see the skills (they're the stage's, not the game's), so how much harder each makes a fight is to tune by playing. Claude's first numbers.

## Bow to It ([#1023](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1023))

From the mini game review of 2026-12-22 (item N3), approved by Deovandski ("go for it all"). The first fish game where the skill is giving line. The Tarukapa's lore line asks for it ("until you bow"), and anglers do the same for a leaping tarpon. Mode id `bow_to_it`.
- **How it plays:** hold to keep the line tight (a slow fill). A shadow rises under a gold ring, and the fish leaps: let go, so the line hangs slack, and hold again as it splashes down. "Bowed!" fills a big step. Holding through the leap, or pulling again while it's in the air, snaps progress back. A slack line while it swims drains slowly.
- **Harder:** a shorter warning and leap, shadows that turn back, and a second leap right after the first.
- **Touch, mouse, controller:** one finger, held anywhere (a Timing game, played at a fixed spot on a mouse and a controller, #600). **Generous timing** widens both windows.
- **Not Leaping Catch** (cut, #180), which was tapping the top of the jump. Here the right move is to let go.
- **The fish's own picture leaps** (`fish_art`, as in River Run), so each fish's fight looks like that fish.
- **Balance** (the CPU player, 6 fights a cell): caught by every skill at every difficulty, in 16 to 24 seconds. Claude's first numbers in `fight_modes.json`.

![Bow to It in the LCD and full-colour looks: a shadow rising under its ring with the line tight, then the fish in the air with the line slack.](img/2026-12-22-bow-to-it.png)

## Tempt the Fish ([#1024](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1024))

From the mini game review of 2026-12-22 (item N1), approved by Deovandski ("go for it all"). Working a lure in front of a fish you can see, which nothing in the fight box did. Mode id `tempt_fish`.
- **How it plays:** slide up and down to bring the lure level with the fish's eyes, and twitch it there. Each twitch raises its interest (the bar over its head). When the bar is full its mouth opens: hold still, a ring closes round the lure, and it strikes. Too much twitching, before or after, puts it off: it turns away and the meter drains. Twitches at the wrong depth do nothing.
- **Harder:** it drifts up and down more, its eye level is narrower, it bores sooner, and it's easier to put off. Its eye level is drawn in up to difficulty 5.
- **Touch, controller, keyboard:** one finger, only its height counts, so it can stay at the edge clear of the picture (a Slide game). A controller moves the lure with the stick, the keyboard with its arrows. **Generous timing** widens the eye level.
- **Not Depth Lane** (stay on a line) **or Chum Line** (count your taps): this reads a mood.
- **Net Sweep moved** from the Luchuka to the Tobilula, as a second section: hundreds of them burst out of the waves at once.
- **Balance** (the CPU player, 6 fights a cell): caught by nearly every skill at every difficulty, in 15 to 29 seconds. Claude's first numbers in `fight_modes.json`.

![Tempt the Fish in the LCD and full-colour looks: the fish striking the lure, and the lure held still while the ring closes.](img/2026-12-22-tempt-fish.png)

## Off the Rocks ([#1025](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1025))

From the mini game review of 2026-12-22 (item N4), approved by Deovandski ("go for it all"). A hooked fish heads for cover to cut the line. Mode id `off_the_rocks`.
- **How it plays:** seen from above, the boat draws the fish along and rocks come down the box. The fish always leans towards the nearest one, and now and then it flicks (a gold ring) and bolts for it. Drag the way you want to pull it: the farther the finger, the harder the pull. Open water fills the meter; the line rubbing on a rock drains it.
- **Harder:** more and bigger rocks, faster water, stronger and more frequent bolts, a shorter flick. New rocks always leave a way through (a test checks it).
- **Touch, controller, keyboard:** one finger (a Slide game). The ticket said Follow; Slide leaves out the green tick, which would sit on the fish. A controller pulls with the stick, the keyboard with its arrows. **Generous timing** lengthens the flick.
- **Not Lean and Drag,** which is left or right only.
- **Balance** (the CPU player, 6 fights a cell): 13 to 25 seconds up to difficulty 8; at 10, four in six at skill 0 and all from skill 5. Claude's first numbers in `fight_modes.json`.

![Off the Rocks in the LCD and full-colour looks: the fish led between the rocks, and bolting with a ring round it.](img/2026-12-22-off-the-rocks.png)

## Pump and Reel ([#1026](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1026))

From the mini game review of 2026-12-22 (item N2), approved by Deovandski ("go for it all"). How a heavy fish comes in on a real rod. Mode id `pump_reel`.
- **How it plays:** slide up slowly to lift the rod and draw the fish closer, then slide down to wind that line in, which is what fills the meter. The track at the side scrolls arrows at the fastest safe pace, up or down. Lift too fast and the tension climbs until the line snaps progress back. Lower too fast and the slack is lost, and that lift with it. When the fish runs, the track shows crosses: rest until it's over. A finger that only wobbles through a run is fine.
- **Harder:** slower safe paces, more and longer runs, less warning, more strain.
- **Touch, controller, keyboard:** one finger, only its height counts (a Slide game). A controller moves the rod with the stick, the keyboard with its arrows. **Generous timing** widens the safe paces; **Left-handed layout** moves the track across.
- **Not Reel Spin,** which is one steady circle.
- **Junk on the line** that fought on Line Guard fights on this now (`junk.json`): hauling up dead weight is its game.
- **Balance** (the CPU player, 6 fights a cell): caught by every skill at every difficulty, in 15 to 29 seconds. Claude's first numbers in `fight_modes.json`.

![Pump and Reel in the LCD and full-colour looks: lifting with the arrows going up, then winding in with the arrows going down.](img/2026-12-22-pump-reel.png)

## Four Rods ([#1027](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1027))

From the mini game review of 2026-12-22 (item N5), approved by Deovandski ("go for it all"). Splitting your eyes over four floats. Mode id `four_rods`.
- **How it plays:** four rods on the rail, four floats. A float dips a step at a time: tap it on the third dip, while its gold ring runs down. Too soon scares the fish, too late and the bait's gone; both drain.
- **Harder:** quicker dips, up to four floats at once, and nibbles that stop at the second dip and come back up.
- **The old LCD handhelds' way:** each float has four fixed places, with faint ghosts of the other three.
- **Touch, mouse, controller:** one finger, a tap anywhere in a rod's lane (a Tap game). A controller has a button per rod, X, Y, A and B, as in Shadow Taps. **Generous timing** widens the third dip.
- **Not Watch the Float** (#674), the wait before a fight: one float, one bite.
- **Balance** (the CPU player, 6 fights a cell): caught by every skill at every difficulty, in 16 to 23 seconds. Claude's first numbers in `fight_modes.json`.

![Four Rods in the LCD and full-colour looks: four floats at different dips, one on its third dip with its ring running down.](img/2026-12-22-four-rods.png)

## Down and Back ([#1028](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1028))

From the mini game review of 2026-12-22 (item N6), approved by Deovandski ("go for it all"). The only game where you choose when to stop. Mode id `down_and_back`.
- **How it plays:** hold to lower the bait past slime swaying across the way, down to the big one. Every nibble there is worth more than the last, but none count until the line is back at the top ("Banked!"). The webs close in from both sides, a step at a time and never quite evenly; at the fifth step, or on touching the slime, the bait is tangled and its nibbles are lost.
- **Harder:** two lots of slime, quicker webs and slower nibbles.
- **Touch, mouse, controller:** one finger, held or lifted (a Timing game, played at a fixed spot on a mouse and a controller, #600). **Generous timing** slows the webs.
- **Which fish:** the Nutaranha's Deep Drop and the Bozumola's Shadow Taps gave way: small shadows in lanes suit small schooling fish better than a 3 m one.
- **Balance** (the CPU player, 6 fights a cell): 15 to 27 seconds up to difficulty 2 and at skill 8 and 10 everywhere; at 10, one in six at skill 0 and four at skill 5. Claude's first numbers in `fight_modes.json`.

![Down and Back in the LCD and full-colour looks: the bait among the nibbles at the bottom, with the webs closing in from both sides.](img/2026-12-22-down-and-back.png)

## Five games that feel more like fishing ([#1030](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1030))

From the mini game review of 2026-12-22 (section 5), approved by Deovandski ("go for it all"). The games underneath are as they were unless it says so.
- **Slingshot Cast:** the fish leaps where the lure should land, and rings spread from it, fading as it gets ready to move on. Drawing only.
- **Deep Drop:** every four marks, the small fry stops coming and the big fish comes up out of the dark, mouth open. Steer the lure into it ("It bit!") for a big step; miss, and the next stretch begins with nothing lost. About the same length for an average player (20 to 26 seconds; 18 to 20 before).
- **Wave Ride:** the hooked fish races the swell, drawn with its own picture, in place of the skiff. The skiff lives on in Ride the Swell. Drawing only.
- **Twin Drift:** a fish on its own line in each square: a double hook-up. Drawing only.
- **Knot Tying** fills faster: 16 to 39 seconds for an average player (the CPU at skill 5), where it took up to 54.
- **Length** (Deovandski, 2026-12-22): "no hard minimum. If the game makes sense to be shorter at like 8 secs then it's okay." So Glow Spear, Slingshot Cast, Twin Drift and Wake Trail stay quick; Wake Trail's points are his own number (#612).
- **The land and craft games on the same code are unchanged,** and a test checks it: Crack the Cocona (`rise` 0), Set the Stone (`fish` 0), Tie the Hook and Lace the Pouch (their old `fill`), Ride the Swell (a land engine, so it draws the skiff).
- **To playtest:** Shadow Taps. The average CPU loses it at every level since #614; that may be the CPU and not the game.

![In the full-colour look: the fish leaping where Slingshot Cast's lure should land, the big fish coming up in Deep Drop, the fish racing the swell in Wave Ride, and Twin Drift's two hooked fish.](img/2026-12-22-more-like-fishing.png)

## Open questions for Deovandski

- ~~Which 5 to 8 to prototype first?~~ Deo: "Add all of it!" (#168); every one was built.
- ~~Should some be **events outside the fight**?~~ The road's escapes became land games (#257); Knot Tying stays a fight section (Deovandski, 2026-12-12: "Keep it as a fight section as it fun"), until the new fishing fight takes its place on the line (2027-01-02, [chapter 18](18-the-fishing-fight.md)).
- ~~A two-finger version for others?~~ Settled game by game in the touch standard (chapter 14); a mouse or a controller plays the second finger (#520).

## Sources

Every row in the research table comes from public descriptions of those games, collected for issue #166:
[Flappy Bird design (Game Developer)](https://gamedeveloper.com/business/a-flappy-case-of-a-flappy-bird),
[NYU Game Center's Flappy Bird study (Technical.ly)](https://technical.ly/uncategorized/nyu-game-center-flappy-bird-case-study),
[Jetpack Joyride (Wikipedia)](https://wikipedia.com/wiki/Jetpack_Joyride),
[Subway Surfers controls (Poki)](https://www.poki.com/en/g/subway-surfers),
[Subway Surfers balancing (Unity)](https://unity.com/resources/subway-surfers),
[Crossy Road (MobyGames)](https://www.mobygames.com/game/70612/),
[Ridiculous Fishing (Destructoid)](https://www.destructoid.com/reviews/review-ridiculous-fishing/),
[Fruit Ninja (Wikipedia)](https://en.wikipedia.org/wiki/Fruit_Ninja),
[Stick Hero (Phaser)](https://phaser.io/news/2019/07/stick-hero-tutorial-part-1),
[Knife Hit (itch.io)](https://autumnmeaning.itch.io/knife-hit),
[slingshots on touch (Pocket Gamer)](https://www.pocketgamer.com/angry-birds/the-best-5-iphone-and-android-games-for-angry-birds-fans-a-celebration-of-the-ca/),
[Cut the Rope (Gamezebo)](https://www.gamezebo.com/reviews/cut-the-rope-review/),
[Duet (MobyGames)](https://www.mobygames.com/game/duet),
[Color Switch (itch.io)](https://lethe.itch.io/color-switch),
[Helix Jump (CrazyGames)](https://www.crazygames.com/game/helix-jump),
[Rise Up (Kiz10)](https://kiz10.com/rise-up),
[Tomb of the Mask (Game Developer)](https://gamedeveloper.com/design/tomb-of-the-mask-enemy-analysis),
[Piano Tiles (MobyGames)](https://www.mobygames.com/game/70662?s=platform),
[Tiny Wings (Pocket Gamer)](https://www.pocketgamer.com/tiny-wings-hd/review/),
[Dave the Diver mini-games (Gamepressure)](https://www.gamepressure.com/dave-the-diver/mini-games/z010d74),
and `Deovandski/Deovandski`'s `src/components/reusable/README.md`.

## Looks: every mini-game in a style (#576)

Deo, 2026-12-11: "do the same LCD style as the default for all minigames. Then add 4 other as optional styles. The current style will be called 'Old as Gabiro' and be something the user can buy."

- **One shader for every game** (`shaders/box_style.gdshader`, settings in `data/styles.json`, kind `minigames`). No mode was redrawn, and the Ready games' scripts are untouched. The box's water becomes the screen's backdrop. Everything else becomes ink in three steps, by how much it stands out (an LCD: dark ink on a pale screen) or how bright it is (a glowing screen). The fight's own signals (the gold target, good green, bad red, cyan, the white touches) each get an ink of their own, so they still read apart.
- **Pocket LCD** is the default for every game. River Run draws its own LCD (segments in slots, ghosts), like the Tiger handhelds. Its screen leans to the season's tint (Deo: "yes" to the LCD taking one; `season_tint` in its look), in River Run too.
- **For sale at the tailor shops**, each kingdom's in its own colour, named by Deo ("gold is Gandew Desert, blue is Sanbi Bluish, red is Tolerideme Red, and green is Freeish Greenish"): **Sanbi Bluish** (white lines on blue), **Gandew Desert** (gold on dark), **Freeish Greenish** (green on black) and **Tolerideme Red** (red on black). Forway, where the kingdoms meet, sells **Old as Gabiro**: today's full colour, with the seasons' full palette.
- **Debug › Fish games** has a look button to try each without buying it, for the session (the land games' screen follows).
