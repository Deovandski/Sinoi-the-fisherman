# 07 — The fishing scene above the box (proposal)

Recorded December 2, 2026 from Deovandski's brief in [issue #43](https://github.com/Deovandski/Sinoi-the-fisherman/issues/43). **Status: proposal with playable mock art.** Nothing here is decided except where marked; the mocks exist so Deovandski can react to something real, and so the illustrator gets exact sizes, poses and timings to paint over.

What it covers: how much room there is above the fight box, Sinoi and what he does as the fight goes, where he fishes from (shore and boats), backgrounds proposed from the #HusbandOutWorld world map, the fish art, and the catch dialog. The backpack ([#44](https://github.com/Deovandski/Sinoi-the-fisherman/issues/44)) and rods, reels and tackle ([#45](https://github.com/Deovandski/Sinoi-the-fisherman/issues/45)) come next.

## The brief

Deovandski (2026-12-02): now that the fight box's size is known, propose how to fill the space above it. Sinoi reacts to what's happening to the fish, with a set of animations. The illustrator makes the final art; Claude makes mock drafts that become the requests the illustrator works from. Research whether Claude can draw ("almost like black and white or very just shape of solid colors, or maybe more if you can"). Animate the background, have different backgrounds, and have Sinoi fish from the shore and from boats, better ones as he earns more. Propose backgrounds from the world map and the fishing spots there (ocean, lakes). Do the same for the fish, which appear in a dialog when caught, with options from throwing it back to keeping it; the test screens get that dialog with just an OK button.

Answers (2026-12-02): the mock Sinoi follows the series' Sinoi Sanbi-East, public facts only; this chapter and its art come first, then the backpack, then gear.

## Screen space

The fight box sits low (thumb reach), with the meter just above it and the finger band under it ([chapter 02](02-design-direction.md#one-box-with-an-offset-cursor-decided-2026-12-02)). Everything above the meter is the scene. Measured with the box's own layout rules (`FightStage`), with a 16 px row at the top for the game's HUD (pearls, backpack):

| Phone (pixels) | Game screen | Box | Scene above the meter (game) | Test screens (2 rows of controls) |
| --- | --- | --- | --- | --- |
| 1080 x 1920 (16:9) | 180 x 320 | 140 | **97 px** | 89 px |
| 1080 x 2160 (18:9) | 180 x 360 | 160 | **117 px** | 109 px |
| 1080 x 2340 (19.5:9) | 180 x 390 | 164 | **143 px** | 126 px |
| 1080 x 2400 / 1440 x 3200 (20:9) | 180 x 400 | 164 | **153 px** | 136 px |
| 1536 x 2048 tablet (4:3) | 240 x 320 | 140 | **97 px**, 240 wide | 89 px |

Most phones sold now are 19.5:9 or taller, so the usual scene is about **180 x 140 to 180 x 155**; the smallest is 180 x 97.

**The layout rule (proposed):**

- Backgrounds are **400 tall in layers**, as the brief says, and **320 wide** since #521: the phone shows the middle 180, and a wider screen shows more (the Steam Deck's landscape view, #518; tablets, which used to repeat a 180 layer side by side). The game works the phone's part out from each layer's width, so a 180-wide layer still lines up. Each has a **stand line** (y 150), where Sinoi's feet or his boat's waterline go, and a **horizon** (y 108, 42 px above it).
- **Landscape** (#552, from Deovandski's mock): three columns. The fight box dead centre at the stage's full height (`FightStage.beside`); Sinoi on the left, about a third of the way across and 60% of the way down, the line coming into the box at its side; the Time Keeper big on the right, its name under it.
- The game puts the stand line **7 px above the meter**, so Sinoi and the water's edge are always just above the box. A short phone crops the top of the sky; a tall phone shows more of it. Above the art, code fills in the sky's top colour.
- So **everything that matters sits within about 80 px above the stand line**: the horizon, the far land, landmarks. Sinoi's 48 x 48 frame needs 56 of those. Higher up is sky, clouds, the sun: nice to have.
- **The water carries on behind the fight box** (it's opaque, so the water shows around it). The line goes from the rod tip down into the box: the fish is in there.
- **Wider screens** (tablets) tile the layers sideways, so their left and right edges should join up, or fade to plain sky and water.

![The Sanbi docks spot as it shows on a 180 x 400 phone (left) and a 180 x 320 phone (right): HUD row, scene, meter, fight box, finger band.](../art/mock/spot_sanbi_docks_phones.png)

## Can Claude draw?

Yes, at this size, in code. There's no image generator in this workflow, but pixel art at 1x is small enough to place pixel by pixel: [`tools/mock_art.py`](../../tools/mock_art.py) draws every placeholder from shapes, poses and a palette, with outlines, dithered skies and seamless water loops, and writes them in the exact formats the brief asks for. It's well past black and white: the mocks use the 32 colours of [ENDESGA 32](https://lospec.com/palette-list/endesga-32), **now the game's palette** (Deovandski, 2026-12-02).

What code-drawn mocks are good for: sizes, silhouettes, poses, timing, layering, how a scene reads on a phone. What they can't do: painterly detail, expression, the series' style. That's the illustrator's job, and the mocks are built to be painted over (see [What the illustrator gets](#what-the-illustrator-gets)).

## Sinoi

**Look.** The series already has him: **Sinoi Sanbi-East**, an older man with grey, receding hair, always chewing Steen, in blue fish-scale overalls with pockets (purple buttons), sleeveless, black shoes (series illustration: `Legacy/Behind The Scenes/Illustrations/Characters/Sinoi Sanbi-East.png` in [HusbandOutWorld](https://github.com/Deovandski/HusbandOutWorld)). Publicly he works odd jobs in his retirement, keeps to himself, and doesn't talk much: a quiet fisher fits. Only public facts are used; his story notes stay out of the game.

**The mock**: a 16 x 32 figure on the brief's 48 x 48 canvas, feet at (20, 46) in every frame, facing the water (right). The rod is its own layer (`sinoi_rod`), so better rods swap in. Two kinds of 1 x 1 slices mark points the game reads per frame: `rod_tip` (where the line starts) and `hold` (where a caught fish is held up).

![Every animation, one row per tag: idle, cast, wait, hook, reel, strain, shake, tug, catch, fail.](../art/mock/sinoi_tags.png)

| Tag | Frames | Speed | Loops | When it plays |
| --- | --- | --- | --- | --- |
| `idle` | 4 | 6 fps | yes | No fish on: rod upright, breathing, chewing Steen |
| `cast` | 7 | 12 fps | no | Before every fish: wind-up, whip, release (the line appears on frame 6) |
| `wait` | 4 | 6 fps | yes | The fish's intro card: rod out, bobber bobbing on the water |
| `hook` | 3 | 12 fps | no | The player touches the box: the strike |
| `reel` | 4 | 10 fps | yes | The fight going well (meter steady or rising); Reel Spin |
| `strain` | 4 | 10 fps | yes | The fish pulling away (meter falling for a moment), and the box's warning between sections: leaning back, rod bent hard |
| `shake` | 4 | 12 fps | yes | Shake: rattling the rod |
| `tug` | 4 | 10 fps | yes | Tap Tempo and Beat Notes: tugs to the beat |
| `catch` | 4 (last held) | 10 fps | no | Caught: holds the fish up over his head (Stardew's pose) until the dialog closes |
| `fail` | 4 | 10 fps | no | Got away: the line snaps, he stumbles back and slumps |

`strain`, `shake` and `tug` are new; the brief's list had the other seven. Animated previews: [idle](../art/mock/sinoi_idle.gif), [cast](../art/mock/sinoi_cast.gif), [wait](../art/mock/sinoi_wait.gif), [hook](../art/mock/sinoi_hook.gif), [reel](../art/mock/sinoi_reel.gif), [strain](../art/mock/sinoi_strain.gif), [shake](../art/mock/sinoi_shake.gif), [tug](../art/mock/sinoi_tug.gif), [catch](../art/mock/sinoi_catch.gif), [fail](../art/mock/sinoi_fail.gif).

**How the game picks** (`scripts/scene/fishing_scene.gd`): one-shots (`cast`, `hook`, `catch`, `fail`) play to the end; otherwise it reads the fight box: the intro card means `wait`, the section warning means `strain`, then the mode (Shake → `shake`, Tap Tempo and Beat Notes → `tug`, Reel Spin → `reel`), and for the rest which way the meter is moving (`strain` when it falls faster than 1.5% a second, else `reel`).

**Ideas for more personality (not built):** chewing Steen faster as a fight gets close; wiping his brow on long fights; a small nod at a streak of 5; wide eyes when a rare fish bites; dozing off if the player leaves him idle; a glance up when the Winga messenger flies in.

## Where Sinoi fishes from: shore and boats

**The spot sets the boat** (decided 2026-12-24, Deovandski). Every spot comes with the way he fishes there: from the shore, a rowboat on lakes, a skiff off the coast, the Sanbi fishing boat at Endlessfog (`boat` in `spots.json`). He never buys one: the trip's fee covers it, with more for an ocean zone farther out. The first plan had him buy bigger boats as he earned; bags, nets and gear already give him plenty to save up for. Boats add no room either (Deovandski, 2026-12-18: "let's ignore capacity. Backpack takes care of that").

| Vantage | Mock size | Reaches | Notes |
| --- | --- | --- | --- |
| **From the shore** | (part of the spot) | Docks, banks, rocks | Where everyone starts |
| **Rowboat** | 44 x 16 | Lakes, rivers, near the shore | An oar resting across it |
| **Sail skiff** | 72 x 52 | Bays, along the coast | Mast and sail behind Sinoi |
| **Sanbi fishing boat** | 104 x 60 | The open sea and the islands | Cabin, chimney, net boom, a Sanbi fish badge; Sanbi is the fishing hub ("As Sanbi became a hub for fishing, boat repairs became necessary": World Lore, Professions) |

Each boat is two layers: **back** (mast, sail, cabin; behind Sinoi) and **front** (the hull, over his legs, so he stands *in* it), plus a JSON `stand` point for his feet. The bottom row is the waterline; code bobs the boat a pixel.

![Sinoi in the rowboat, the sail skiff and the Sanbi fishing boat.](../art/mock/boats.png)

## Backgrounds from the world map (proposal)

From the [world map](https://github.com/Deovandski/HusbandOutWorld/blob/main/Legacy/Behind%20The%20Scenes/Illustrations/World%20Map/World%20Map%20(Final).png) and the World Lore's places (Land, City, Kingdoms, Economy). The Sanbi region "focus[es] on exporting Sanbi, fish-related products" (Economy), so it's the natural first region, as the brief already says. Each spot keeps its weather and character; since 2026-12-02 there is **day and night** ([chapter 02](02-design-direction.md#day-and-night-decided-2026-12-02)), so each spot also needs a **night look**: night versions of the `sky`, `far` and `water` layers, lights in the windows, the moon (a code tint can stand in until the art exists).

**Built as mocks (playable in the test screens):**

| Spot | Water | From | In the picture |
| --- | --- | --- | --- |
| **Sanbi docks** | Sea, harbour | Shore | Dawn (Sanbi prays to the sea every morning): the city across the bay with its towers and the Sanbi Fish Fountain far off, fish drying on a rack on the dock |
| **Deltacross** | River delta | Shore | Calm murky water between two villages that ferry people across; forest behind, reeds on the bank |
| **Flatland lake** | Big cold lake | Rowboat | The large lake by Flatland under Fuhrair's snowy peaks (Fuhrair: "too cold and tall for anyone to live in") |
| **Sanbi bay** | Bay | Sail skiff | Open water; the Triangle peninsula's triangular rocks and a coast tower on the horizon |
| **Endlessfog** | Open sea, island | Sanbi boat | "Warm and humid all year long"; misty, fog banks drifting; Endlessboil steaming on the mountain |

![The five mock spots on a 180 x 400 phone: Sanbi docks, Sanbi bay, Deltacross, Flatland lake, Endlessfog.](../art/mock/spots_all.png)

**A background for every fishing place** ([#838](https://github.com/Deovandski/Sinoi-the-fisherman/issues/838), 2026-12-16). Deovandski: "we need to add a background for every fishing location." Before, 31 fishing places shared six backgrounds. Now every place and water has its own, 26 new ones, drawn as placeholders. Deo: "placeholder first. That way it makes it easier for MorningSaph to tweak later. Try to keep it as lore accurate as possible."
- **The proposal** is [docs/art/backgrounds-proposal.md](../art/backgrounds-proposal.md), in three waves, approved as written.
- **The look** of each place comes from what the World Lore's world map draws there: Forway's spire in its four-coloured plaza, Triangle's pyramid, the pink Wood People woods of Tolerideme and Wingarest, the Cruros' mud huts, Blood's stone fort, Ganyrami's fire temple. For four places it comes from Deo's own words:
  - **Tastyleaf:** "Tastyleaf has the big tree in the background", the Tastyleaf Tree, 104 m tall, from its Flora picture.
  - **Old Fuhrair:** "Abandoned ruins atop a mountain, cold. Frozen." It is winter there in every season, the river iced over.
  - **Waterfall:** "a city divided by a massive cliff. Lots of watermills boat, rainy often, specially in the bottom." It is drawn twice, the lower docks under the cliff and the upper docks on top, its two fishing zones, joined by the elevator ([#848](https://github.com/Deovandski/Sinoi-the-fisherman/issues/848): "make a ticket as the player to pay a tool to ride the waterfall ride uptown. So technically there are two fishing zones.")
  - **Endlessboil:** "Big rocky mountain with boiling big lake in the center. Some sulphuric water. Steaming always."
- **A place with a shore and a sea** gets two: the shore from its dock or bank, the sea from a boat, with the land farther off. Each keeps the boat it had (shore, rowboat on lakes, skiff at sea).
- **The three lighthouse villages** (Ganyrami, Cocona Island, Sandwich) share one base drawing (Deo: "Share one base"), changed a little for each: Ganyrami's bay with its two lighthouses and the temple, Cocona's small island with its inn, Sandwich's skinny strip of land.
- **Weather that comes with a place** goes in `spots.json` `always`:
  - The Boiling Lake always steams (`steam`, drawn by `WeatherOverlay`: warm puffs that rise and fade; not a weather of its own).
  - Old Fuhrair always snows.
  - Waterfall rains more than anywhere (its climate in Vraki's shared weather).
- **Seasons:** the warm places (the islands and Sundeath) get no snow in winter, like Endlessfog.
- **For MorningSaph:** every one is a placeholder at the final size and layers. Drawing over them keeps the names (`spots/<spot>/bg_<spot>_<layer>.png`).
- **Lights in Dev Mode › Background & Day/Night Cycle.** Every background in the scenery picker has a light. Deo: "add a yellow light on all these backgrounds. They will become green when the illustrator finishes overriding them." It is yellow while it's a placeholder or her work in progress, and green once her final version is marked `done` in `asset_status.json` (`AssetStatus.light()`).
- **Waterfall's Upper Docks** are its second fishing zone, reached by the elevator or the Cliff Walk (#848, [09 › Waterfall's two halves](09-world-map.md)).

![Every fishing place's background, the phone's part of each, summer.](img/2026-12-16-every-place-background.png)

**End Lake and the closed places** (2026-12-24). End Lake borrowed Deltacross's banks until now; it has its own background (approved by Deovandski). Hifuna, Bahyum, Aldemeri and Gandew are drawn too, though Sinoi never fishes there: "Let's still draw them as we can reuse in other games" (Deovandski). Fuhrair and Old Fuhrair already had theirs. The four are marked `scenery` in `spots.json` and show only in Dev Mode › Background & Day/Night Cycle.
- **What each shows**, from the World Lore and its map: End Lake's dam and sewer pipes with Forway's spire behind; Hifuna's bare twisted trees and sick purple water, the last pink woods before it; Bahyum's Moody Castle from the sea, a few windows lit; Aldemeri's ring of broken walls, taken back by the pines and vines; Gandew's white-roofed houses on their mountain over the desert.
- **Seasons:** each has all four. Gandew gets no snow in winter.

![End Lake, Hifuna, Bahyum, Aldemeri and Gandew, summer on the left and winter on the right.](img/2026-12-24-closed-places.png)

**More to consider** (from the map and the World Lore):

| Spot | Water | Hook from the lore | Notes |
| --- | --- | --- | --- |
| **Waterfall** | Falls, river | Grinds grain; the fishmeal centre (dried Sanbi fish) of the region | Spray and mill wheels animate |
| **Cruro wetlands** | Swamp, channels | Cruros act on instinct; visitors rarely come | A danger spot; maybe where Bagnazu (catfish) lives |
| **Lukewarm Lake** (Buhraies Lake) | Lake | "Known for Fihi, who developed a taste for human flesh" | Fihi is a canon fish; the lake is the one by Flatland (Deovandski, 2026-12-02) |
| **Sweetlake** | Lake | An island of Sweet Sting nests, "extremely dangerous" | Big flowers, buzzing; a late-game spot |
| **Tolerideme lakes** | Lakes | Pink trees, the Tolerideme kingdom | Soft pink palette, a calm, pretty spot |
| **Triangle** | Stormy coast | Triangle-shaped buildings that "survived the harsh storms from the sea" | Rain and big waves |
| **Ganyrami ruins** | Coast | Ruins where locals and bandits live side by side | Broken walls in the water |
| **Tastyleaf coast** | Coast | East coast past the Cruro lands | Greenery, coast towers |
| **Open sea / Newland strait** | Open ocean | Newland: "giant sloths are ruling the place" | Huge sloth silhouettes on the far shore |
| **Whiteland** | Ice | The south pole; "white roundies live there" | Ice fishing through a hole: a different vantage altogether |

**What moves:** the water (a 4-frame loop per spot), clouds and fog (one layer, drifted by code), the boat (bob), Sinoi, the bobber. Proposed next: smoke from the towers, a Winga crossing the sky now and then, drying fish swinging, reeds swaying, the waterfall's spray.

**Layers** per spot, all 320 x 400 with the phone's 180 in the middle (#521; [the whole width of each mock spot](../art/mock/spot_sanbi_docks_wide.png)): `sky`, `clouds` (drifts), `far`, `water` (4-frame sheet), `near` (dock, bank), `fg` (posts, reeds in front of Sinoi), plus `bg_<spot>.json` with the stand line, horizon and Sinoi's x. Spots live in [`game/data/spots.json`](../../game/data/spots.json) with their vantage and, for the test screens, which fish regions show there (fish live where the World Lore says, by water: [#484](https://github.com/Deovandski/Sinoi-the-fisherman/issues/484)).

## The fish

Each fish has three pieces of art, the brief's sizes: **32 x 32** for the catch dialog and journal (legendaries 48), **16 x 16** for the backpack, shop and when Sinoi holds it up, and **12 x 12** for a marker inside the fight box. The mocks follow the real fish and, for the Sanbi, the series' fauna art (round, pale blue, big blue lips, a big eye, whiskers):

![Karkoi (carp), Bagnazu (catfish), Magatum (tuna) and the Sanbi, at 32, 16 and 12 px.](../art/mock/fish.png)

The backpack will add each fish's **shape** in grid cells ([#44](https://github.com/Deovandski/Sinoi-the-fisherman/issues/44)); its icon has to read at 16 px inside that shape.

## The catch dialog

When a fish is landed, the fight pauses, Sinoi holds the fish up, and a dialog opens over the fight box (where the player's eyes already are): the fish's 32 px art, "Caught Magatum!", its quality and size, the pearls (and streak bonus), the streak.

- **Now, in the test screens:** one button, **OK** (built; the fight-box test shows the catch time and accuracy instead of a fish).
- **In the game:** **Keep** opens the backpack to place it ([#44](https://github.com/Deovandski/Sinoi-the-fisherman/issues/44)); **Throw back** lets it go: it still counts in the journal, and **pays nothing** (Deovandski, 2026-12-02). Throwing back is how the player makes room on a trip: mostly the small fish, but throw back too much while waiting for a big one and the energy runs out ([chapter 02](02-design-direction.md#trips-energy-and-loans-decided-2026-12-02-numbers-open)). If the backpack is full, Keep asks what to drop.

## What the illustrator gets

Everything is in `game/assets/placeholder/`, drawn at 1x by `python3 tools/mock_art.py` (which also redraws the previews in `docs/art/mock/`):

| Folder | Files | Format |
| --- | --- | --- |
| `characters/` | `sinoi.png` + `.json`, `sinoi_rod.png` + `.json` | One row per tag, 48 x 48 frames, Aseprite JSON (Array) with frame timings, `frameTags`, the slices `rod_tip` and `hold`, and the feet anchor |
| `fx/` | `bobber` (tags `bob`, `dip`), `splash` | 8 x 8 and 16 x 16 sheets |
| `boats/` | `boat_<name>_back.png`, `boat_<name>_front.png`, `boat_<name>.json` | Back and front layers, the stand point |
| `spots/<spot>/` | `bg_<spot>_<layer>.png`, `bg_<spot>_water.png` + `.json`, `bg_<spot>.json` | 320 x 400 layers (the phone's 180 in the middle), a 4-frame water loop, stand line and horizon |
| `fish/` | `fish_<id>_big32.png`, `_icon16.png`, `_marker12.png` | Per fish, three sizes |

**To replace one:** keep the file name, canvas size, tags, the anchor and the slices (move `rod_tip` and `hold` with the art in each frame), and export from Aseprite as the brief says. Put the final art in the matching folder outside `placeholder/` (for fish, the game already looks in `assets/fish/` first); the game reads the JSON, so timings and new frames need no code.

## How it's built

- `scripts/art/sheet.gd` (`Sheet`): reads any Aseprite-exported sheet (frames, timings, tags, slices) and draws a frame.
- `scripts/scene/spot_catalog.gd` (`SpotCatalog`) and `data/spots.json`: the spots and boats.
- `scripts/scene/fishing_scene.gd` (`FishingScene`): draws the spot behind the whole screen (stand line 7 px above the meter), the boat, Sinoi, the line and bobber, and picks his animation from the fight. Tapping the view in the test screens shows the next spot.
- `scripts/ui/catch_dialog.gd` (`CatchDialog`): the catch dialog, with any buttons (OK now; Keep and Throw back later). `FightStage.held` pauses the fight while it's open.
- `tests/test_fishing_scene.gd`: the sheets, spots, Sinoi's reactions, the dialog.

## Decided since (2026-12-02)

- **Palette: ENDESGA 32.**
- **Day and night** replaces "a fixed time of day per spot": each spot needs a night look.
- **Throwing back pays nothing**; it's for making room.
- **Boats:** nothing to buy and no room added (settled 2026-12-18 and 2026-12-24, [above](#where-sinoi-fishes-from-shore-and-boats)).
- **The world map in the game**, travel by circles from Sanbi ([issue #47](https://github.com/Deovandski/Sinoi-the-fisherman/issues/47)). Lukewarm Lake is the lake by Flatland (Deovandski, 2026-12-02); see [chapter 09](09-world-map.md).

## Open questions

- ~~Which spots, and in what order after Sanbi?~~ Every place with water has its spot (`game/data/spots.json`), opened by travel, not by order.

## Sinoi mumbles (built, [#210](https://github.com/Deovandski/Sinoi-the-fisherman/issues/210))

Deovandski (2026-12-03): "Read up on Vol 2 where Sinoi appears. You will see he has a very specific way to speak. Very mumbled. Have him say stuff while fishing." In *A Husband Out of This World*, Vol. 2, Sinoi chews a stick with his eyes barely open, coughs and spits, and talks in clipped words run together with apostrophes ("Get'in", "I'wil'rop'y'off'fath'awa'—jus'lax'", "Wa'?"), shouting in capitals when he's cross ("FIN'", "I'NOT'PAYIN'A'SIN'BAL!").

- Now and then a line shows in a small bubble over his head for 2.6 s: casting ("Ou’ya’go’"), watching the bobber ("Fis’ar’slee’pin’too’", every 7 to 13 s), hooking ("GOT’CHA’!"), a hard pull ("STA’PUT’!"), a catch ("Tha’ll’sell’"), a Great or Prime catch ("WHOA’—bi’un’!"), a lost fish ("FIN’. G’on’ then’").
- Catches and losses always get a line; the others about half the time, at most one every 6 s, so it stays a nudge, not chatter.
- The 27 lines are Claude's, made up in his voice (some nod to the book: "Wor’mor’n’a’sin’bal’"). Each has a `means` in plain English for translators; the rule for translating him is in CLAUDE.md (Translations), ported from the series' glossaries.
- Data: `game/data/sinoi_lines.json`; drawing and timing: `FishingScene.say()`.

