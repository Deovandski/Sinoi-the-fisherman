# 02 — Design direction

Recorded November 8, 2026 from Deovandski. Items marked **decided** are settled; the rest are proposals to refine.

## Core pillar: active play

- The loop is about **catching fish**, not collecting. Some fish should be truly hard to catch, as in Stardew Valley.
- No gacha, idle or collection-driven progression.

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

- Timing-forgiveness settings like osu! and Project Diva, plus latency calibration.
- **Design intent: players beat hard fish with bait and tackle, not settings.** The settings exist for accessibility.
- Warning shown when the forgiveness settings are changed (Deovandski's wording): "Use this for accessibility, not to cheese the game! Otherwise you only have yourself to blame when you're bored"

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
- **Ptaina:** ultrasonic stun briefly freezes the box.
- **Fihi:** shock pulses; fingers must be lifted during a shock.
- **Stardew behaviors (mixed, dart, smooth, sinker, floater)** map to path styles.

## Bait and tackle (direction decided; item list proposed)

With no seasons and no day/night cycle, **bait and region become the main levers for which fish bite**, and **tackle becomes the main lever for difficulty**. Stardew's items, translated to the fight box (verify Stardew details against the [Stardew Valley Wiki](https://stardewvalleywiki.com/Fishing) before final balancing):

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

Lore gear on top: for example an insulated line that blocks Fihi shocks, or ear-plugs that cancel Ptaina stuns.

## Difficulty ladder (proposal)

Common fish: one finger, slow traces and a few taps → mid-tier: flicks and holds, faster paths → legendaries: two-finger (index + middle) sections, orientation changes and lore twists. The tackle loadout is the intended counter to each step.

**Walls of difficulty (decided, 2026-11-22).** A region whose fish are harder than the player's gear should feel like a wall that pushes them to buy better rods and tackle. Fights don't get more forgiving to smooth the wall away. A player skilled enough to crank through anyway is allowed to (carry-over between fish sections helps them, see [chapter 06](06-fish-fights.md)).

## Constraints

- **Touch latency varies by phone:** forgiving windows, calibration, and judging mostly on staying on the path rather than frame-exact timing.
- **Box size:** small enough for index-and-middle spacing; start around 160 x 160 base pixels and confirm in playtests, including tablets.
- **Tablets:** supported, because a bigger screen adds little extra work: about the same as supporting a touch-screen laptop. The layout scales to wider screens, and the pad's physical size stays finger-sized rather than growing with the screen.
- **Engine:** Godot reports each finger separately (touch index on screen-touch and screen-drag events). The pre-production touch test already tracks two fingers on web and Android.
