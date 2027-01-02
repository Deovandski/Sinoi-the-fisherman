# 06 — Fish fights (sections)

Recorded November 22, 2026 from Deovandski's brief in [issue #16](https://github.com/Deovandski/Sinoi-the-fisherman/issues/16). **Status: built, being playtested.** The numbers are still being tuned; the structure (sections, a mode and a difficulty range each) is Deovandski's direction.

**One fight replaces the sections** (approved 2027-01-02): see [chapter 18](18-the-fishing-fight.md). Until its later steps are built, fish on a trip fight as written here.

## The brief

- Replace the title screen's **Cast (placeholder)** with a screen, like the fight-box test, for testing every fish.
- Pick the fish from a **drop-down** of every fish in the game. **No difficulty slider**: difficulty is set per fish.
- Every fish has a **section bar** that fills in. Some fish have one section, others several. **Each section is a fight-box mode with a difficulty range.**
- On the fight-box test, swap the carousel for the same kind of drop-down and remove the "How hard?" boxes (the slider does that job).

## How a fish fight works

- The meter has one segment per section. The first segment starts a quarter full (`rules.start`); the others start empty.
- Each section plays one fight-box mode ([chapter 04](04-fight-box-modes.md)). Filling the current segment moves on to the next section, which switches mode with a **warning** (Deovandski, 2026-12-02: the animation Lost Ref used, kept when that mode was cut): for about 1.4 s the box pulses red and nothing is judged, while a banner names the next mode ("Section 2/3: Reel Spin") beside its touch helper, which shows how it's played (issue #333, [chapter 14](14-touch-standard.md); it used to say "Finger right on the box" or "Finger under the box"); then the box flashes yellow as play starts. Fingers already down count again as soon as they move.
- Filling the last segment **catches** the fish. If the current segment empties, the fish **gets away**, and the fight starts again from the first section.
- **30 seconds a section** (decided by Deovandski, 2026-12-04, issue #218). Each section, one minigame, has to be won within `rules.time_limit` seconds of play (30), or the fish **gets away** ("Out of time! It got away"). The clock starts again with every section and only runs while the box is in play: not on the intro card, during a section's warning pulse, or while Sinoi holds a catch. It shows as a line under the meter that runs out and the seconds left at the meter's end ("0:23"), red for the last 10 and blinking for the last 5. Real seconds, not the fight's 80% clock.
- **Difficulty follows the fish's curve** (decided by Deovandski, 2026-11-22). Each fish sets `curve`:
  - `climb`: difficulty rises from the low end of the section's range to the high end as the segment fills, so the fish fights harder as it tires. Deovandski: it makes sense from a UX perspective.
  - `bell`: difficulty rises to the high end halfway through the segment and eases back to the low end, for fish that burn out (Magatum for now).
- **A strong section carries over** (decided by Deovandski, 2026-11-22). Finishing a section hands the next one a head start of up to `carry_max` (25% of the segment), scaled by the accuracy of the section just finished: nothing at or below `carry_threshold` (50%), the full head start at 100%. The banner says so ("Strong finish! Head start +20%"). Why: it rewards a good section right away (a hit of dopamine), and makes catch streaks easier to keep while chasing harder fish.
- **Streak:** catches in a row, kept across fish (so a streak can be carried to a harder fish) and reset by an escape. The stats row shows it, the catch banner shows the best, and it's saved.
- **No extra forgiveness in later sections** (decided by Deovandski, 2026-11-22). The game keeps **walls of difficulty**: a region harder than the player's gear should push them to buy better rods and reels. Players who are good enough can still crank through, helped by carry-over. See the difficulty ladder in [chapter 02](02-design-direction.md#difficulty-ladder).

## What a catch earns

Decided by Deovandski (2026-11-22): **a streak earns higher quality, bigger fish and bonus pearls.** The numbers are in `fish.json` under `rewards`; "streak" below means the catches already in a row before this one.

- **Quality** has four tiers, Normal, Fine, Great and Prime (names in `quality_names`). The roll is a random 0–1, plus 0.25 per streak catch, plus up to 0.5 for accuracy above 50% over the whole fight; the whole number picks the tier. With no streak, a catch is usually Normal (sometimes Fine with very clean play); a streak of 4 guarantees at least Fine; 12 reaches Prime.
- **Size** is rolled in the fish's `size_cm` range. Each streak catch pushes the roll toward the top of the range (`size_per_streak`), so long streaks bring in the big ones.
- **Pearls** follow the size: the bigger the fish within its `size_cm` range, the nearer the top of its pearl range (since 2026-12-06, #268: the World Lore prices a fish by its weight, and Magatum runs 10 to 400 pearls; before, the price was rolled anywhere in the range), multiplied by the tier (×1, ×1.25, ×1.5, ×2) and by a streak bonus of +10% per streak catch, capped at +100%.
- The catch banner shows it all ("Caught Magatum! / Great, 142.0 cm, +14 pearls (+40%) / Streak 5 (best 5)"). Each catch in the save records its quality, size and streak, and each fish keeps its best size and quality.
- A catch adds the fish and a random reward from its pearl range to the save (what the old Cast button did), so the title screen's Pearls and Catches keep counting.

## Journal

Decided by Deovandski (2026-11-22): **the game keeps a journal with every fish caught: how many, the biggest catch, and the average payoff in pearls.**

![The title screen with the Journal button after importing a sample save, and the Journal: Karkoi and Magatum caught, each with count, best quality, biggest catch, average payoff in balls, first catch date, region, a lore teaser and a Read more button; the two fish not caught yet show "???" and where they're seen.](img/2026-11-22-journal.png)

- **Home › Debug › Journal** (on the title screen before 0.2) lists every fish in `fish.json` order. The top line counts species found and total catches.
- A caught fish shows (Deovandski asked for all of these, 2026-11-22): how many were caught and the **best quality**; the biggest catch (size and that catch's quality); the **average payoff in balls** (pearls, shown as amethysts and up once it reaches 50: "1 amethyst, 2.8 pearls", from `data/balls.json`); the **first catch date**; the **region**; and a **lore teaser** (it had a "Read more on husbandoutworld.com" button until #458; Deovandski asked for it to go).
- Fish not caught yet show "???" and where they're seen ("Seen around Sanbi Dockyard"), a nudge to go there. Their lore stays hidden until caught. (Replaced by the water chips below: nothing until it's known.)
- **Its waters as chips** ([#923](https://github.com/Deovandski/Sinoi-the-fisherman/issues/923); Deovandski, 2026-12-18: "List the water zones as chips instead?", after the lore review widened six fishes' waters). The region line became a row of chips (`WaterChips`, over the reusable `HintChip`), one per World Lore water region in the fish's `habitat`: a lake icon on pale blue for fresh water, an ocean icon on cyan for salt, the names the game already translates. Hold one (or Y) for its sentence: caught there or not, the places Sinoi fishes it from or sails to it from, and its Hash band. His picks:
  - **The first 3, then "+N"**, which opens the rest.
  - **Where he's caught it, first and in gold.** The Journal keeps each fish's waters (`journal.<id>.waters`, save version 85; each trip catch says its `water`).
  - **Nothing until it's known:** a fish not caught yet shows "Not caught yet.", and its chips only once Fish sense knows it.
  - **The Journal and the website's Field guide** (its "Home waters", salt and fresh told apart); the fish pop-up keeps its "Found around" line.
  - A fish kept to places (the Sanbi, the Dock Sanbi, the Sabala) gets a chip per place, gold where he's caught it; one that lives in any water of its kind (the Ptaina) an "Any ocean" chip. `region` stays in fish.json for Fish sense's sentence, the photo and the website.

  ![The Journal's water chips: the Magatum's first three (Sanbi Bay and Midwater in gold, where he caught it) and +5; the same opened to all eight; in Arabic; and place chips for the Sanbi and an "Any ocean" chip for the Ptaina.](img/2026-12-18-water-chips.png)
- **Lore teasers follow the "nudge, don't dump" rule** (CLAUDE.md): a line or two from canon, enough to bait curious players to the website. Regions are the World Lore's waters, from each fish's Habitat line ([#484](https://github.com/Deovandski/Sinoi-the-fisherman/issues/484)).
- The journal is saved as its own section (`journal`, save format v7): one entry per fish with the count, total pearls, biggest size and its quality, best quality, and first and last catch times. Keeping totals (rather than reading the catch log each time) keeps the journal right even if the catch log is trimmed later. Older saves get a journal built from their catch log.
- Fish-test catches fill it for now; real fishing will use the same `Journal.record()`.

## The data

Every fish is in [`game/data/fish.json`](../../game/data/fish.json), easiest first:

```json
{
  "id": "magatum",
  "name": "Magatum",
  "based_on": "tuna (Japanese maguro + Portuguese atum)",
  "pearls": [10, 400],
  "size_cm": [60, 200],
  "curve": "bell",
  "description": "Fast and strong, but it burns out: ...",
  "sections": [
    {"mode": "wake_trail", "difficulty": [0.3, 0.5]},
    {"mode": "reel_spin", "difficulty": [0.4, 0.6]},
    {"mode": "tap_tempo", "difficulty": [0.4, 0.6]}
  ]
}
```

- `mode` is a mode id from `fight_modes.json`; `difficulty` is `[from, to]` on the 0 (easy) to 1 (hard) scale, the same scale as the fight-box test's slider (shown there as 0–10).
- `curve` is `climb` (default) or `bell`; `size_cm` is the size range `[min, max]`.
- The top-level `rules` apply to every fish: `{"start": 0.25, "carry_max": 0.25, "carry_threshold": 0.5}`; `rewards` holds the quality tiers and streak bonuses.
- The mode's `[easy, hard]` tuning pairs are blended at the section's current difficulty, so tuning a mode once tunes it for every fish.

## The fish so far

The game's first eight fish. The first four began as the Cast button's placeholder catches. This table and the one for the World Lore's fish were last matched to the game on 2026-12-24; `game/data/fish.json` and the website's Field guide always have today's fights and prices.

| Fish | Based on | Region | Sections (difficulty 0–10) | Curve | Pearls | Size (cm) |
| --- | --- | --- | --- | --- | --- | --- |
| Karkoi | carp (Karpfen + koi) | Freeish Bay, Forkwaters and Lukewarm Lake | Slide Guide 1–3, Fish Catch Fish 1–2.5 | climb | 2–5 | 25–80 |
| Bagnazu | catfish (bagre + namazu) | Cruro Swamps and Forkwaters | Cast Length 2–4, Reel Spin 3–5, Lean and Drag 3–5, Net It 3–5 | climb | 2–6 | 30–120 |
| Magatum | tuna (maguro + atum) | Sanbi Bay and Aldemeri Reach | Slingshot Cast 3–5, Wave Ride 4–6, Pump and Reel 4–6, Net It 4–6 | bell | 10–400 | 60–200 |
| Sanbi (canon) | #HusbandOutWorld | Sanbi Bay and Aldemeri Reach: young by the shore, adult in the ocean | Wake Trail 5–7, Fake Lips 5–7, Shake 3–5, Twin Drift 6–8, Net It 6–8 | climb | 10–25 | 40–110 |
| Fihi (canon) | #HusbandOutWorld (a platypus-eel) | Lukewarm Lake and the Tolerideme Sea | Shadow Taps 4.5–7, Harpoon Swing 5.5–8, Chum Line 6.5–9, Net It 6.5–9 | climb | 8–20 | 80–300 |
| Ptaina (canon) | #HusbandOutWorld (a black drum) | Deep ocean, near the deltas | Shake 4–6, Depth Lane 4–6, Reel Spin 5–7, Net It 5–7 | climb | 4–80 | 50–120 |
| Sabala | mackerel (saba + cavala) | Sanbi Kingdom | Slide Guide 0.5–2 | climb | 1–2 | 20–45 |
| Dock Sanbi ("Rock Sanbi") | an offshoot of the Sanbi (World Lore Q&A Q9) | Sanbi Dockyard | Fake Lips 1–2.5, Shake 1–2.5 | climb | 1–4 | 25–45 |

**Easier fish at the start** (Deovandski, 2026-12-04, [#45](https://github.com/Deovandski/Sinoi-the-fisherman/issues/45): "a new variant of the Sanbi fish, like a smaller version of it… more compatible with the pearl rods. We need to ensure some easier fish in Sanbi Kingdom as well. Especially during the day. Since that is the start place"). The Sanbi itself is one of the hardest fights in the game, and the first fish a new player meets. Two light, easy fish now bite in the Sanbi Kingdom: **Sabala**, a striped mackerel, by day on the shore and at sea (Sanbi, Tastyleaf, Triangle, Endlessfog; it bites a little more often than most), and the **Dock Sanbi**, a small Sanbi of the docks, by day and night on the shore (Sanbi, Tastyleaf, Triangle). Both are first in `fish.json` ("easiest first"); the numbers and the mock art are Claude's.

**The Sanbi by the lore** (Deovandski, 2026-12-04, [#268](https://github.com/Deovandski/Sinoi-the-fisherman/issues/268), World Lore Q&A D4 and Q9):
- "Have younger and rock sanbi by Sanbi Kingdom shore and adult Sanbi in the ocean. The getting into Hash at night."
  - The Sanbi keeps to the Sanbi Kingdom (Sanbi, Tastyleaf, Triangle, Endlessfog).
  - By the shore it's always young; in the ocean always adult (`age_by_water` in `fish.json`).
  - An adult is a medium fish ("adult Sanbi yes"), so it needs a medium rod. The young one is a class lighter, so the starter rod lands it.
  - The Hash Sanbi is out in the ocean at night, and it's heavy.
- **The Dock Sanbi** is "an offshot from Sanbi fish that grew smaller and lost most of its Sanbi quality and became kinda of a meh fish, now basically food for the poor because the fish kinda tastes like shit, partly because it literally eats a lot of human shit". The game says it for all ages: it "eats whatever the city tips into the water, and tastes like it". Its price fell to 1–4 pearls.
- **"Rock Sanbi"** is another way of saying Dock Sanbi (Deo: "Like cultural lingo evolution"). The journal shows it as "Also called: Rock Sanbi" (`aka`).
- **New fish come from the World Lore now:** Deo is documenting 30 new fish there, and the game takes them from there (CLAUDE.md). The five game fish get full lore entries too.

**Prices and sizes from the World Lore** (Deovandski, 2026-12-06, #268 and Deovandski/HusbandOutWorld#177, #183). He approved the game's fish list as lore, then set four numbers after a price check against his Economy sheet (2 to 2.7 pearls a kilo of whole fish): **Sabala 1–2 pearls**, **Dock Sanbi 1–4**, **Magatum 10–400**, and an adult **Sanbi 40–110 cm** (a 25 kg Sanbi body pays 50 pearls in his sheet). Karkoi (2–5) and Bagnazu (2–6) stay as they were and are now lore too. Legends (150–200% of an adult) are #269.

**Young and adult** (Deovandski, 2026-12-04, #45: "for all fish, we should have two sizes, young and adult. Young version put it at 50% everything compared to the adult"). Every bite is young or adult. A young fish is half the adult in everything: size, pearls, fight difficulty and backpack cells (`FishCatalog.young()` cuts the shape's rows or columns, whichever lands nearer half), and a weight class lighter, so the starter rod lands a young Magatum. It's "Young Sanbi" wherever it's named, half the XP (at least 1), counts half in a Cruro barter, and doesn't claim a Hash bounty. How much of the school is young is set by place and day, and differs between day and night (15–85%, `rules.young` in `fish.json`); Fish sense reads it ([chapter 10](10-main-loop.md)). A young piece in the backpack is `<id>_young`; its catch has `"young": true` (save version 29).

**Legends** (Deovandski, 2026-12-04, [#269](https://github.com/Deovandski/Sinoi-the-fisherman/issues/269): "Add a third option, young, adult & legend. True King Old Sanbi fish is a legend of its own, but there are a handful of hash fish and creatures that get into that status for a reason. For this game have them at 150-200% size and difficulty. Only the top rod/tackle can handle those legends"; 2026-12-06, #268: "150% to 200% of an adult is the norm, with some being the legend of legends like the True Sanbi King"; 2026-12-07: "any of them can have a legend, but definitely more of the hash variety"). Any adult bite can be a legend: 1% of the time for a plain fish and 5% for a Hash fish (`rules.legend.chance`), twice that with the Curiosity lure (tackle that draws rarer fish). A legend is a roll between 1.5 and 2 times the adult (`rules.legend.scale`) in size, bounty and fight difficulty (the 0–10 scale stops at 10, so a Hash Sanbi legend fights at the top), fights one more section (its last again, at its hardest), takes a row more in the backpack (so it still fits a tab), gives that many times the XP, and is called "Legendary Hash Sanbi" (`FishCatalog.legend()`, `Trip.age_roll()`). It looks like its adult with a **sapphire king's crown** on its head, drawn in code (Deo, 2026-12-07: "re-use it but add a sapphire king crown to its head. That way we have the variant display through code instead"; `FishCatalog.art()` with `<id>_legend`), in the catch dialog, the backpack and its explanations. Only the top rod, the heavy sapphire rod (`gear.json` `"legend": true`), lands one (Deo, 2026-12-07: "Keep it like that"); any other rod snaps ("Only a heavy sapphire rod can hold a legend."), so a player meets a legend before they can land it. The True Sanbi King (World Lore, Novels › The True Sanbi King: the massive Sanbi that told a young fisherman "Old humans taste the best", the one Deo calls the Old Sanbi King), the legend of legends, never fights: it's a once-a-game encounter (chapter 10, [#690](https://github.com/Deovandski/Sinoi-the-fisherman/issues/690)). Debug › Fish test lists every fish's legend after the fish. Saves since version 41 mark a legend's catch and backpack piece.

**The Fihi** (added 2026-12-02, [#70](https://github.com/Deovandski/Sinoi-the-fisherman/issues/70), Deovandski's go-ahead). The World Lore (Fauna) calls it a platypus-eel fish that absorbs and releases elemental energy and shocks things; the huge ones in Lukewarm Lake (the lake by Flatland) eat people, and Freeish grills the small ones in Rakuja sauce. Its fight is Claude's reading: follow it as it swims (Wake Trail), ride out its shocks (Tap Tempo's drum), then haul it in (Reel Spin). It bites only at Lukewarm Lake, by day or night, half as often as the common fish there (`places` and `bite` in `fish.json`). Its backpack shape is a long eel (6 + 3 cells). Mock art: a wavy green eel, a flat grey bill, a ribbon fin and sparks.

![The Fihi's mock art next to the Sanbi: 32, 16 and 12 px.](img/2026-12-02-fihi.png)

**Ptaina** (added 2026-12-06, [#271](https://github.com/Deovandski/Sinoi-the-fisherman/issues/271); Deovandski, 2026-12-04: "check world lore. I'm pretty sure it already exist."). The World Lore (Fauna › Ptaina) has it from the deeper oceans, mostly near deltas: a black drum that tastes like tuna, with a gelatinous thing in its head whose purplish rays send ultrasonic vibrations that can tear your insides in the water, mess with a compass and your sense of direction, and give you a headache; poor folk stew it, rich folk call it a delicacy. Its fight is Claude's reading of that: ride out its hum (Shake), keep to its depth while your sense of direction swims (Depth Lane), then haul it in (Reel Spin). It bites in the ocean, day and night, a little less often than the common fish (`bite` 0.6). Its size (50–120 cm, a black drum's) and price (4–80 pearls: the Economy sheet's 2–2.7 pearls a kilo of a 2–30 kg drum) are Claude's first guess, for Deovandski to cross-check like the other fish (Deovandski/HusbandOutWorld#177). The game has no water near a delta at sea yet, so it bites wherever there's ocean; the water regions (#254) may narrow it. Mock art: a deep dark drum with chin barbels (the lore's interface is the hair on its head and chin) and a glowing purple jelly with rays. Fish sense gains a 13th point for it.

![Ptaina's mock art: 32, 16 and 12 px.](img/2026-12-06-ptaina.png)

**The World Lore's fish** (2026-12-10, [#484](https://github.com/Deovandski/Sinoi-the-fisherman/issues/484), [#29](https://github.com/Deovandski/Sinoi-the-fisherman/issues/29); Deovandski/HusbandOutWorld#233, all 35 approved by Deovandski that day: "All Approved"). Deovandski asked for 30 new fish in the World Lore first, with him as their creator, and full entries for the game's first five; the game takes them from there. The ideas come from Deovandski: from him, his life, the Vraki world, and different world lores mixed in the blender. Claude helped with the naming and the interfaces, based on the rules of the world and the rest of the sandbox Deovandski created, and with the economy balancing and revising, and proposed the food chains.
- **From the lore:** each new fish's name, size, price, seasons, day or night, and waters come straight from its Fauna.md entry; its lore teaser is cut from its Website Description; its "based on" is the entry's Scientific History.
- **Claude's first guess:** each fight (picked from its Skills: the Luchuka's reeds are Weed Cut, the Zanfuku is fished through the ice with Ice Jig, the Piraspa's swarm bolts down River Run, the Nykuma's sticky mane is Knot Tying), its weight class, how often it bites and its backpack shape.
- **Which fish live where** (#29) is now the World Lore's: a fish's `habitat` is the water regions its Habitat line names (`waters.json` ids), and it bites only at a spot on one of them, and at sea only in a zone that is one of them (`FishCatalog.lives_at()`). The Fihi moved from "only at Flatland" to Lukewarm Lake. The older fish whose Habitat line is general ("lakes and rivers", "the ocean and the shore") still bite anywhere of their kind. The lore-consistency review widened six fishes' waters (HusbandOutWorld #275; [#893](https://github.com/Deovandski/Sinoi-the-fisherman/issues/893), [#905](https://github.com/Deovandski/Sinoi-the-fisherman/issues/905)): the Karkoi also in Lukewarm Lake; the Bagnazu also in the lowland rivers (the Forkwaters, Freeish Bay, the Shared Delta), and only young, small ones in Fost Run (a water's id in `age_by_water`); the Magatum along the coast and bays (Midwater, Ganyrami Bay, Deltamouth) and in the open sea (Newland Crossing, Eastreach, Stormwater); the Trutawa in the Blood Lakes and Sweetlake; the Medgarupa in Midwater; the Tobilula in Stormwater. Each Hash fish follows its plain fish. A water doesn't change how a fish fights; The Deep still pushes sizes up ([chapter 10](10-main-loop.md)).
  - **One source** ([#998](https://github.com/Deovandski/Sinoi-the-fisherman/issues/998); Deovandski, 2026-12-21: "pull from HusbandOutWorld and update the game accordingly"): the waters aren't written in `fish.json` any more. `tools/habitats.py` copies HusbandOutWorld's `content/habitats.json` (where every Fauna, Flora and Beasts entry lives: `main`, and `also`, "also found, fewer, sometimes") into `game/data/habitats.json`, and `FishCatalog` gives each fish the waters of its lore `main` when the game loads. What the game adds on top stays in `fish.json` and `habitats.py --check` (CI) lists it: `places` (the Dock Sanbi, the Sabala and the Sanbi), `habitat_add` (a water at full bite that the lore's `main` doesn't name: the Magatum's and the Bagnazu's Q18 waters, the Piratu's Shared Delta, the Rakili's Flatland Lakes) and `habitat_lore: false` (the Ptaina, for now). The Kumurso gains the Hifuna Lakes, which no spot fishes.
  - **Also found, fewer** ([#996](https://github.com/Deovandski/Sinoi-the-fisherman/issues/996); Deovandski, 2026-12-21: "yes. For the world map chips, only where the f given is most prevalent it will appear. That way we avoid preventing showing too many chips."): a fish also bites in its lore `also` waters (the waters touching its own, HusbandOutWorld ruling L6) at a third of its usual bite (`waters.json` `also`, `FishCatalog.habitat_bite()`). The Magatum's coast and open sea and the Bagnazu's Fost Run drop to that rate; the Sabala and the Sanbi leave `places` for the lore's waters (so a Sanbi now and then at Forway, Sandwich and Cocona Island, and fewer in Triangle's and Tastyleaf's farther zones); the Fihi went into the Tolerideme Sea as an `also` water (HusbandOutWorld #490, by Deovandski's rule of 2026-12-22: "The game needs to obey the world lore always, if there is something discrepant we will need to fix on HusbandOutWorld"), and then became a home water there, at its full bite beside Lukewarm Lake (Deovandski, 2026-12-22: "Yes for Fihi."; HusbandOutWorld #491, [#1015](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1015)). The world map's fish, the Journal's fish map and water chips and Fish sense show only where a fish lives (`FishCatalog.at_place()`); a water it is only also found in shows as a gold chip once he has caught it there.
  - **The delta fish** ([#997](https://github.com/Deovandski/Sinoi-the-fisherman/issues/997); HusbandOutWorld ruling L13; Deovandski, 2026-12-21: "sure"): the **Ptaina** lives in Deltamouth and the Shared Delta, so it bites from Deltacross's river spot too (`waters` gains `river`), and is also found, fewer, in every other sea and the Forkwaters; it still leans to Deltamouth. The **Piratu** lives in the Cruro Swamps and only at the Shared Delta's mouth by Deltacross (the lore's `delta-mouth`, a land-side area), pinned to Deltacross's spot with `spots`, as the Bagnazu is to End Lake: never upstream.
- **Not in yet:** the **Gufajira** ("it can't be caught with a rod: whalers hunt it, rarely"). The **Rakili**, the **Salauo** and the **Kumurso** waited here too, until [#708](https://github.com/Deovandski/Sinoi-the-fisherman/issues/708) brought them in. The **Lyngame** is always young ("the big ones are left alone"). Each has a Hash variant (below).
- **Fish sense** reveals more than one fish a point now (one a point would take more points than the game's 35): see the Hash filter below.
- **Prototype art:** `tools/mock_art.py` draws all 30 at 12, 16 and 32 px (`draw_lore_fish()`), working from Claude's prototype renders on the `prototype/lore-fish-renders` branch (reference only, never for `main`) and the lore entries. They show as AI placeholders in Debug › Assets, for MorningSaph to comb over; her art comes first, as always.

| Fish | Waters (World Lore) | Spots | When | Sections (difficulty 0–10) | Pearls | Size (cm) |
| --- | --- | --- | --- | --- | --- | --- |
| Hotasol | Freeish Bay, Forkwaters, Lukewarm Lake | lake, river | day | Four Rods 0.5–2 | 1–2 | 10–25 |
| Galokamp | Deltamouth, Sanbi Bay | shore, ocean | day | Twin Drift 1–2.5 | 1–1 | 6–15 |
| Tobilula | Newland Crossing, Aldemeri Reach, Eastreach | ocean | day | Leap Run 1–2.5, Net Sweep 1–2.5 | 1–2 | 15–35 |
| Kasabodi | Ganyrami Bay | shore, ocean | day | Off the Rocks 1–2.5, Glow Spear 1–2.5 | 1–3 | 10–25 |
| Piraspa | Cruro Swamps, Forkwaters | river | day | Four Rods 1.5–3 | 1–3 | 15–30 |
| Tainhamu | Sanbi Bay, Midwater | shore | day | Slide Guide 1.5–3, Shake 1.5–3, Fish Catch Fish 1.5–3 | 2–5 | 30–70 |
| Trutawa | Tolerideme Sea, Fost Run | lake, river | day | Leap Run 2–4, Glow Spear 2–4 | 3–9 | 30–70 |
| Topiela | Cruro Swamps, Lukewarm Lake | river, lake | night | Wake Trail 2–4 | 2–5 | 30–70 |
| Ambiru | Stormwater, Otherside Strait | ocean | day | Wave Ride 2.5–4.5 | 3–8 | 25–55 |
| Zanfuku | Blood Lakes, Sweetlake | lake, river | night | Ice Jig 2.5–4.5, Leap Run 3–5 | 3–10 | 30–90 |
| Nutaranha | Midwater, Otherside Strait, Newland Crossing | ocean | night | Weed Cut 3–5, Down and Back 3.5–5.5, Net It 3.5–5.5 | 3–10 | 50–120 |
| Luchuka | Forkwaters, Freeish Bay | river | day | Weed Cut 3–5, Tempt the Fish 3.5–5.5, Net It 3.5–5.5 | 4–25 | 50–140 |
| Ormorea | Midwater, Otherside Strait | shore, ocean | night | Off the Rocks 3.5–5.5, Knot Tying 4–6, Net It 4–6 | 6–40 | 100–250 |
| Seijau | Whiteland Sea | ocean | day and night | Ice Jig 3.5–5.5, Pump and Reel 4–6, Net It 4–6 | 8–70 | 60–180 |
| Tarukapa | Forkwaters, Freeish Bay | river | day and night | Reel Spin 4–6, Bow to It 4–6, Net It 4–6 | 10–40 | 50–120 |
| Rusiara | Sweetlake, Freeish Bay | lake, river | dusk and night | Leap Run 4–6, Shadow Taps 4.5–6.5, Net It 4.5–6.5 | 20–80 | 60–140 |
| Selazara | Fogwater, Whiteland Sea | ocean | day | Wave Ride 4–6, Twin Drift 4.5–6.5, Net It 4.5–6.5 | 30–120 | 100–200 |
| Nykuma | Blood Lakes, Tolerideme Sea | lake, river | night | Knot Tying 4–6, Deep Drop 4.5–6.5, Net It 4.5–6.5 | 30–120 | 150–250 |
| Serrame | Midwater, Eastreach | ocean | day | Wave Ride 4–6, Bow to It 4.5–6.5, Harpoon Swing 5–7, Net It 5–7 | 20–150 | 100–300 |
| Samiena | Badwater, Eastreach | shore, ocean | night | Harpoon Swing 4.5–6.5, Pump and Reel 5–7, Lean and Drag 5–7, Net It 5–7 | 10–60 | 150–350 |
| Dugoshi | Ganyrami Bay, Midwater | shore, ocean | day | Weed Cut 4.5–6.5, Shake 4.5–6.5, Wake Trail 5–7, Net It 5–7 | 50–250 | 150–300 |
| Medgarupa | Otherside Strait, Aldemeri Reach | ocean | day | Off the Rocks 4.5–6.5, Depth Lane 5.5–7.5, Shake 4–6, Net It 4–6 | 30–250 | 100–250 |
| Botoruka | Shared Delta, Forkwaters, Deltamouth | river, ocean | day and night | Tempt the Fish 4.5–6.5, Shadow Taps 5–7, Depth Lane 5–7, Net It 5–7 | 40–150 | 150–250 |
| Bozumola | Whiteland Sea, Stormwater | ocean | night | Deep Drop 4.5–6.5, Down and Back 5–7, Reel Spin 5.5–7.5, Net It 5.5–7.5 | 30–200 | 150–300 |
| Piratu | Cruro Swamps, Shared Delta | river | day | Harpoon Swing 5–7, Leap Run 5–7, Chum Line 6–8, Net It 6–8 | 60–400 | 150–300 |
| Lyngame | Fogwater, Aldemeri Reach | ocean | day and night | Depth Lane 5–7, Deep Drop 5.5–7.5, Twin Drift 6–8, Net It 6–8 | 40–900 | 200–600 |

![The World Lore's 30 new fish as prototype pixel art (32 px, shown three times bigger). * = art only, not in the game yet.](img/2026-12-10-lore-fish.png)

**Hash variants** (2026-12-02, [#48](https://github.com/Deovandski/Sinoi-the-fisherman/issues/48)): one per fish, night only, a bounty instead of a market price ([chapter 10](10-main-loop.md#day-or-night)). Since 2026-12-24 a Hash fish is worth its plain fish's price range, and never less than its bounty in the tables below (`fish.json` › `rules.hash_price`): before that 12 of the 34 earned less than the plain fish, a Hash Magatum 14 to 30 against 10 to 400. A market that buys Hash fish still pays 1.6 times that. They come from Hifuna's radiation spreading through the ecosystem, so they bite more the nearer the place is to Hifuna and most on the sea east of it (#254).

**Hash variants of the World Lore's fish, and the Hash filter** (Deovandski, 2026-12-10, [#484](https://github.com/Deovandski/Sinoi-the-fisherman/issues/484): "Also do the hash version of the fishes. Instead of generating new art, let's have a filter placed on the base fish, like the shiny version and the legend version that has a crown on it. The goal is to reduce how much busy work the illustrator has to do").
- **26 more Hash fish,** one for each new fish, made by one rule (Claude's first guess, like the first five):
  - night only, on its plain fish's waters, `bite` 0.4;
  - twice its size, a weight class heavier, a column more in the backpack (up to 7 wide);
  - every section 0.25 harder, with a Reel Spin to finish when it had one section;
  - a bounty of about 2 + 30 × its plain fish's middle difficulty, up to twice that.
- **Shared words:** they all use the Hash Karkoi's teaser and one shared description, so the 26 add only their names to translate.
- **No Hash fish has a picture of its own now,** the first five included: the game draws its plain fish under the **Hash filter** (`FishCatalog.hash_image()`). That's sickly purples and greens by how light each part is, a few dark blotches in the same spots every time, a glowing pink eye and a green glow around it (not at 12 px). It works on the illustrator's art as well, so she draws each fish once.
  - The five old `fish_hash_*` placeholders are gone, and so is their entry in Debug › Assets.
  - A legend of a Hash fish gets its crown on top of the filter.
  - The website's field guide draws the same filter (`tools/field_guide.py`, change both).
- Fish sense reveals 5 fish a point now: 13 points for all 65.

![Plain fish (top) and the same fish under the Hash filter at 32 and 12 px (bottom); the last is a Hash Lyngame legend, crowned.](img/2026-12-10-hash-filter.png)

| Fish | Sections (difficulty 0–10) | Curve | Bounty | Size (cm) |
| --- | --- | --- | --- | --- |
| Hash Karkoi | Slide Guide 3.5–6, Tap Tempo 3–5 | climb | 8–16 | 60–160 |
| Hash Bagnazu | Cast Length 4.5–6.5, Reel Spin 5–7, Wake Trail 5–7 | climb | 10–20 | 70–240 |
| Hash Magatum | Slingshot Cast 5.5–7.5, Wave Ride 6–8, Tap Tempo 6–8 | bell | 14–30 | 140–400 |
| Hash Sanbi | Wake Trail 7–9, Beat Notes 7–9, Shake 4.5–6.5, Twin Drift 8–9.5 | climb | 30–60 | 80–220 |
| Hash Fihi | Shadow Taps 6.5–9, Tap Tempo 7.5–10, Reel Spin 8–10 | climb | 30–70 | 200–600 |

![The fish and their Hash variants (mock art, before the Hash filter of #484), and a Hash Sanbi at the market, paid as a bounty.](img/2026-12-02-hash.png)

The "based on" pairs for Karkoi and Bagnazu are Claude's reading of the existing names under the two-language rule; Magatum's is the example in CLAUDE.md. Sanbi's fight is a placeholder until the lore is checked. On 2026-12-02 Hookset, Hold Hop and Lost Ref were cut ([chapter 04](04-fight-box-modes.md)): Magatum's first section became Wake Trail ("follow its wake"), and Sanbi's (Hookset with decoys, Hold Hop, Lost Ref) became Wake Trail, Beat Notes and Twin Drift. Claude's pick: a chase, a rhythm and a two-finger finish, harder each time *(inferred)*. Sanbi's decoys have no mode to live in for now. Later that day Shake became a **breather** (Deovandski: it acts as relief when reeling in harder fish with several sections), so Sanbi got an easy Shake section (3–5) before its two-finger finish.

## Seven fish games moved to land ([#733](https://github.com/Deovandski/Sinoi-the-fisherman/issues/733))

Deovandski approved the rule on 2026-12-13: a game belongs on the line when the player feels a live fish (a pull to resist, a bite to time, a direction to read), and on land when the challenge is Sinoi's body, his Egua, a tool of his trade or other people. Crab Thieves, Current Crossing, Tap Tempo, River Run, Beat Notes, Reef Slide and Spinning Snag failed it, so they're `land_only` in `fight_modes.json` and no fish plays them. The tables above still show the fights as they were written; each moved section became a fish game already in the box, picked by the fish's lore line *(Claude's picks, until the new fishing game tickets land)*. Every fish keeps the same number of sections, at the same difficulties.

| Fish (and its Hash) | Was | Now | Why |
| --- | --- | --- | --- |
| Magatum | Tap Tempo | Scale Colours | it runs where Fostwater's harbor glows |
| Fihi | Tap Tempo | Harpoon Swing | the big ones eat people |
| Hash Karkoi | Tap Tempo | Reel Spin | the Karkoi's own fight is a steady haul |
| Sanbi | Beat Notes | Reel Spin | it takes a strong fisher to land two a day |
| Rusiara | Beat Notes | Shadow Taps | a singer over Sweetlake at dusk, never seen |
| Salauo | Beat Notes | Shake | too hot to hold |
| Galokamp | Reef Slide | Twin Drift | two of them fight in a bowl |
| Medgarupa | Reef Slide | Coral Spiral | it sits in its reef cave |
| Kasabodi | Crab Thieves | Scale Colours | a thief of shiny things |
| Lyngame | Crab Thieves | Deep Drop | light a fire on it and it dives |
| Piraspa | River Run | Shadow Taps | the whole school knows |
| Piratu | River Run | Leap Run | it comes up for air every twenty minutes |
| Hash Trutawa | River Run | Cast Length | it leaps out to snatch insects |
| Topiela | Current Crossing | Wake Trail | it crawls out on its fin-legs |
| Tarukapa | Current Crossing | Line Guard | it drags drinking Eguas under at the fords |
| Nutaranha | Spinning Snag | Weed Cut | it spins sticky webs in the Deep |

Junk on the line fought on Tap Tempo or Beat Notes now fights on Line Guard or Weed Cut (`junk.json` `fight.modes`), and the Every Trick achievement counts only the games still on the line.

## The review's new fishing games ([#1023](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1023) to [#1029](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1029))

The mini game review of 2026-12-22 found 26 fishing games next to 45 land and craft games. Deovandski: "From what I can tell it seems that we need more fishing games and we're doing very good on the other mini games", then, of the six proposed, "go for it all". What each game is: [chapter 11](11-more-modes.md). Which fish got which, from each fish's lore line (Claude's pick; a Hash fish follows its plain fish unless it's named):

| Fish | Was | Now | Why |
| --- | --- | --- | --- |
| Tarukapa | Line Guard | Bow to It | it drags drinking Eguas under, "until you bow" |
| Serrame | Line Guard | Bow to It | it launches out of the water and races your ship |
| Botoruka | Scale Colours | Tempt the Fish | a charming stranger, on its own terms |
| Luchuka | Net Sweep | Tempt the Fish | an ambush hunter that lies in the reeds like a log |
| Hash Galokamp | Coral Spiral | Tempt the Fish | a fighter: it only needs provoking |
| Tobilula | (new second section) | Net Sweep | hundreds of them burst out of the waves at once |
| Ormorea | Coral Spiral | Off the Rocks | it lives in the rocks under Forway's lighthouse |
| Medgarupa | Coral Spiral | Off the Rocks | it sits in its reef cave |
| Kasabodi | Scale Colours | Off the Rocks | fishermen follow it home to its rock nest |
| Magatum | Scale Colours | Pump and Reel | a tuna, the fish anglers pump in |
| Seijau | Line Guard | Pump and Reel | a heavy cod, straight up from the cold |
| Samiena | Line Guard | Pump and Reel | up to 3.5 m of shark |
| Hotasol | Scale Colours | Four Rods | the shallows light up with them |
| Piraspa | Shadow Taps | Four Rods | one smells blood and the whole school knows it |
| Nutaranha | Deep Drop | Down and Back | it spins sticky webs in the Deep and waits |
| Bozumola | Shadow Taps | Down and Back | an octopus's ink and sucker cheeks |

That left Coral Spiral, Scale Colours and Line Guard with no fish, and they moved to land ([#1029](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1029), [chapter 13](13-land-games.md)). There are 29 fishing games now.

## The fish test screen

![The fish test in the web build (2026-11-22, still with two boxes): the title screen's new Fish test button, the fish drop-down, Bagnazu's intro card (two sections), and Bagnazu's first section (Reel Spin) with the two-segment meter between the boxes.](img/2026-11-22-fish-test.png)

- **Home › Debug › Fish test** (on the title screen before 0.2). A drop-down at the top lists every fish with its section count; under it, Back, the stats for that fish (won, lost, the streak, current difficulty) and **Copy**.
- The intro card shows the fish's description, its sections and their difficulty ranges, its curve and its pearl range.
- Copy puts a results table on the clipboard:

```
Sinoi the Fisherman fish test, build 0.0.1, Android, screen 1080x2400, motion sensor yes, one box (gap 40, speed 80%)
streak: 2 now, best 5
fish | sections | caught | lost | avg catch s | accuracy % | best
Magatum | Wake Trail 3-5, Reel Spin 4-6, Tap Tempo 4-6 (bell) | 1 | 3 | 41.2 | 57 | Great, 142.0 cm
```

- Results per fish and the streak are saved (`playtest.fish` and `playtest.streak`, save format v9, see [SAVE_FORMAT.md](../SAVE_FORMAT.md)). **Reset save** clears them.

## Code

- `scripts/fight/fight_stage.gd` — the fight box shared by both test screens: the box, segmented meter, cue, intro card, banners, the section warning (`switch_to`), touch routing, sensor, sounds.
- `scripts/fight/fish_fight.gd` — sections, segment fills, difficulty curves, carry-over, catch and escape.
- `scripts/fight/fish_catalog.gd` — reads `fish.json`.
- `scripts/fight/catch_reward.gd` — rolls a catch's quality, size and pearls from the streak and accuracy.
- `scripts/journal.gd` — records catches into the journal and works out averages; `scripts/journal_screen.gd` + `scenes/journal.tscn` show it; `scripts/balls.gd` formats pearls into the ball currency.
- `scripts/fish_test.gd` + `scenes/fish_test.tscn` — the screen.
- `tests/test_fish_fights.gd` — data checks, section flow, climb and bell curves, carry-over, streak rewards, the journal, escape, and every fish's sections running.

## Answered (2026-11-22)

- **Difficulty inside a section:** climbing is right; some fish follow a bell curve instead, set per fish.
- **Meter between sections:** a strong finish carries over, to reward good play and make streaks easier to keep while chasing harder fish.
- **Drop-downs instead of carousels:** they take less screen, which is kept free for the tooling and debugging that playtests will add.

- **Streak rewards:** higher quality, bigger fish and bonus pearls.
- **Later sections more forgiving?** No: walls of difficulty push players toward better gear; skilled players can crank through anyway.
- **Do quality and size matter beyond pearls?** Yes, in the journal: every fish caught records how many, the biggest catch and the average payoff.

- **What else should the journal show?** All of it: best quality, first catch date, region and lore text (with the nudge rule above).

## Open questions

- ~~Which fish live in which region?~~ Answered by the World Lore's Habitat lines ([#29](https://github.com/Deovandski/Sinoi-the-fisherman/issues/29), [#484](https://github.com/Deovandski/Sinoi-the-fisherman/issues/484)): see "The World Lore's fish" above.
- ~~Bring in the Rakili, Salauo and Kumurso, and the True Sanbi King?~~ Deovandski, 2026-12-12: Sinoi may go to Sundeath (the Rakili) and Endlessboil (the Salauo, with a Sapphire rod and Endlessfog's tackle, at twice the energy), and the Kumurso is a rare bite on Lukewarm Lake by Flatland. The True Sanbi King never fights: it's a once-a-game encounter ([#690](https://github.com/Deovandski/Sinoi-the-fisherman/issues/690)).
- ~~Fish beyond these four?~~ The Fihi came in #70, Ptaina in #271, the World Lore's 30 new fish in #484 (26 of them catchable then), and the Rakili, Salauo and Kumurso in #708 (Sundeath's Midridge Ponds, Endlessboil's Boiling Lake, and a rare Kumurso on Lukewarm Lake at Flatland), each with its Hash variant. The True Sanbi King comes as an encounter, not a catch ([#690](https://github.com/Deovandski/Sinoi-the-fisherman/issues/690)).
