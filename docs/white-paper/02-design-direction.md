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

### Two-pad layout (decided)

- **Interactive pad** at the bottom of the screen, where the fingers go.
- **Shadow pad** above it that mirrors the targets, paths and finger positions, so the player watches the shadow while their fingers cover the real pad.
- Fish, line tension and progress also sit in the upper area.
- Open: how much the real pad shows (the pre-production touch test uses minimal visuals on the real pad, full visuals plus ghost finger dots on the shadow).

### Experiment: one box with an offset cursor (2026-12-02, open)

Deovandski asked to try one box instead of two: the finger rests just **below** what it plays, so the gap keeps the finger out of the way and the second (shadow) box may not be needed. He saw it in Idle Obelisk Miner's Christmas event. Everything slows down 15-20% for leeway. It's built as a switch so both layouts can be played side by side; the two-pad layout above stays the decision until he picks.

- **What it is:** the *offset cursor*, an established touch technique: a pointer drawn a fixed distance above the finger's contact point, so the finger never hides it ([Vogel & Baudisch, *Shift*, CHI 2007](https://projects.csail.mit.edu/hci-reading/papers/chi2007-vogel.pdf)). Mobile shoot 'em ups face the same problem (drag the ship and your finger covers it), and offset or relative-touch controls are what players ask for there ([TouchArcade on *Magenta Arcade*](https://toucharcade.com/2015/03/13/magenta-arcade-trailer/), [*Thumb Space* feedback](https://toucharcade.com/community/threads/thumb-space-pixel-art-shmup-launching-05-05-16.285876/)).
- **Known costs**, from the same research: the cursor can't reach the bottom edge unless the touch area extends below the box (here a band under the box, as tall as the gap), and offset pointing is slower than direct touch for big targets (*Shift*'s study). The slowdown is meant to pay for that.
- **Absolute, not relative:** the touch counts exactly `gap` pixels above where the finger is. Relative touch (the cursor moves by how far the finger moves, from wherever it started) suits steering a ship, but several modes are "tap this spot" (Beat Notes, Hold Hop, Flick Hookset), and those need an absolute point.
- **How it's built:** `game/data/fight_layouts.json` lists the layouts to compare: 2 boxes; 1 box with the finger 24, 32 or 40 px below at 85% or 80% speed; and 1 box with no gap (finger on top) as the baseline. On a typical phone 1 game pixel is about 0.33 mm, so 24/32/40 px is about 8/10.5/13 mm (a fingertip is about 10 mm wide). The box is the same size in both layouts, so tuning in pixels feels the same; it sits low on the screen, with the meter and cue above it and the finger band under it. A ring marks where each finger plays, with a thin line down to the finger. The fight's clock runs at the layout's speed; the session times stay in real seconds. In Lost Ref the gap goes away instead of a box (the box turns red and the touch counts under the finger), then comes back.
- **Big box (Deo, 2026-12-02):** one more layout, *1 big box, 32 px gap, 85% speed*, uses the room the shadow box frees: the box grows to the screen's width (2 px margin each side) or as tall as fits above the finger band, whichever is smaller. It stays square, because the modes are tuned for a square box. On a tall phone the normal box is already 164 of the 180 game pixels wide, so the big box is only about 7% bigger there; it gains more on wider screens and tablets, where the normal box is held back by the height. A taller, non-square box would need every mode reworked, so it's left as a follow-up for Deo to decide.
- **How to test:** the drop-down at the top right of the fight-box test and the fish test switches layout and restarts the fight. The choice lasts while the game is open (not saved). **Results are kept per layout** (Deo, 2026-12-02): each layout has its own difficulty choice and results per mode, level and fish, so switching shows that layout's numbers, and *Copy results* lists every layout played. The fish-test streak is shared.
- **Open:** which gap and speed feel right; whether the big box is worth it; whether the shadow box goes away for good.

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
