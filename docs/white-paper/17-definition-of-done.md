# 17 — Definition of done

Decided December 24, 2026. Deovandski answered the open questions of the white paper review and agreed to write this chapter, the only one left of the four once planned.

What it covers: when a feature is done, when a mini-game is done, what still goes in before the game is feature complete, the order of the releases, and how all of it is tested. Most of the rules were already followed. Here they are in one place, each with a link to the chapter that explains it.

## A feature is done

1. **It's written down.** The decision is in its chapter, and the idea has its row in the [ideas log](ideas/README.md) with the reason.
2. **It follows the world.** Names and facts come from the World Lore. Where the game and the lore disagree, the lore wins.
3. **It's active play.** No timers on the real clock, no ads, no purchases. What the world decides for a day and a place is the same in every game ([chapter 10](10-main-loop.md)).
4. **It works in any hands:** touch, a mouse, a controller and the keyboard, with at most two fingers. Every new screen answers the four questions of [chapter 16](16-controls-and-screens.md).
5. **It respects the accessibility settings** that touch it ([chapter 14](14-touch-standard.md#accessibility-610)).
6. **Its text fits** the narrowest phone in all fifteen languages. A missing translation doesn't hold it back: the text shows in English until the next batch.
7. **Its pictures follow the [illustrator brief](../art/illustrator-brief.md),** so the final art drops in with no code change. A placeholder is enough.
8. **Its numbers are in the data files,** and a change to the save comes with a new save version and an updated [save format](../SAVE_FORMAT.md).
9. **It has a test,** and every check passes on its pull request.
10. **Deovandski merged it.** A first guess at a number can still be tuned after that.

## A mini-game is done

A mini-game is done when its light is green: **Ready** ([chapter 04](04-fight-box-modes.md#ready-testing-needs-work-409)). Only Deovandski turns it green, after playing it.

- **He plays the new fishing fight first** ([chapter 18](18-the-fishing-fight.md); since January 2, 2027 *(inferred)*). The 29 fish games leave the line for it, so each is judged once it's in its new home, a few at a time in Dev Mode, Ready or Needs work. The 32 land and craft games can be played any time.
- **Ready locks it.** Its code and settings don't change again without his OK, and CI fails if they do.
- **Needs work** comes with what's wrong. The game goes back to Testing once that's fixed.
- On December 31, 2026, Shake Rub and Slide Guide are the two Ready games out of 61.

## The game is feature complete

The game is feature complete when everything in this list is in. **Anything not on it waits until after release,** unless Deovandski adds it. Fixing bugs and tuning go on all the time and don't need to be on the list *(inferred)*.

Checked against the game on January 2, 2027: everything on the list is built except cloud saves and the new fishing fight, which Deovandski added that day.

| What goes in | State | More |
| --- | --- | --- |
| New demos before every mini-game, with a clearer countdown and How to play in the paused menu | Built | [#1064](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1064) |
| Read the Water waits for the first catch, and can be replayed in Dev Mode | Built | [Chapter 11](11-more-modes.md) |
| The Fihi's shock and the Ptaina's stun, as fish skills | Built | [Chapter 02](02-design-direction.md#lore-fish-as-pattern-twists-proposal) |
| Hash fish priced from their plain fish | Built | [Chapter 06](06-fish-fights.md) |
| End Lake's own background, and backgrounds for the six places Sinoi can't visit, to reuse in other games | Built | [Chapter 07](07-fishing-scene.md) |
| A vendor at the goods stall and a cook at the restaurant | Built | [Chapter 16](16-controls-and-screens.md#the-counter) |
| A Wardrobe, to change looks without going back to a shop | Built | [Chapter 09](09-world-map.md) |
| The remaining screen layouts: the market, the inn, barter, and the story, card and list screens | Built | [Chapter 16](16-controls-and-screens.md#build-order), step 6 |
| Slingshot Cast, Weed Cut and Glow Spear played a controller's own way, and rumble | Built | [Chapter 16](16-controls-and-screens.md#build-order), step 7 |
| Text that fits with Larger text on, in every language | Built. The tests check Larger text in German, Spanish, French and Italian; the other ten and English were checked by hand on December 31 | [Chapter 14](14-touch-standard.md#accessibility-610) |
| The new fishing fight: one bar on vertical, horizontal and diagonal lines for every fish, gear that changes it, and new homes for the 29 fish games | **Left.** Approved January 2, 2027. Step one of six is built, in Dev Mode; the next waits for his playtest | [Chapter 18](18-the-fishing-fight.md) |
| The reel that turns and the line that snaps, four lines to buy that take room and run out, tangles, and Steen ([#1210](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1210)) | **Left.** Approved January 2, 2027. The reel and the snap are built, in Dev Mode; the rest waits for his playtest | [Chapter 18](18-the-fishing-fight.md#the-line-can-snap) |
| Cloud saves | **Left.** Nobody has started it; its open questions are on the ticket | [#730](https://github.com/Deovandski/Sinoi-the-fisherman/issues/730) |
| The city view: walking through the town instead of picking from buttons | Built | [#1103](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1103), [chapter 09](09-world-map.md#the-city-view) |
| The Half-Cruro guild in Sanbi, its hearts and its boat | Built | [Chapter 09](09-world-map.md#the-half-cruro-guild) |
| Perderhora as a road event | Built | [#1090](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1090) |

**Already named for after release:** a favourite photo on the Journal's cover ([#952](https://github.com/Deovandski/Sinoi-the-fisherman/issues/952)), a fishing treasure as Itanema's wish ([#962](https://github.com/Deovandski/Sinoi-the-fisherman/issues/962)), and helping a newcomer at the Half-Cruro guild pick a name ([chapter 09](09-world-map.md#the-half-cruro-guild)).

**Still open:** how fast money should come in ([#1094](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1094)). Deovandski wants to playtest more before he sets it. The land games' wide frame waits for him to try it in Dev Mode ([chapter 13](13-land-games.md)).

**What waits for feature complete:**

- **Version 0.6** and its achievement rebalance, which also takes in the land games' stats and achievements ([#961](https://github.com/Deovandski/Sinoi-the-fisherman/issues/961)).
- **The final art** over the placeholders.
- **The Steam pass:** tuning each game for a controller ([chapter 14](14-touch-standard.md)), then the Steam build.

## The order of the releases

1. **Android,** planned for Q2 2027 ([chapter 03](03-plan-and-roles.md)). The browser version stays on the website all along.
2. **Steam, after Android** ([#518](https://github.com/Deovandski/Sinoi-the-fisherman/issues/518)). It aims for Steam Deck **Verified**, not only Playable, and has Steam achievements.

When work on the store listing starts ([#236](https://github.com/Deovandski/Sinoi-the-fisherman/issues/236)), three things get settled together: the tone and content rating, how much of the series the game may give away, and whether the support text counts as an ad.

## Test plan

**By itself, on every pull request that changes the game, the website or the tools** (`.github/workflows/pages.yml`; one that only changes `docs/` runs none of it):

- a test for each part of the game's rules, and one that opens every screen;
- the CPU playing every mini-game at three difficulties and three skills;
- the text of every screen and pop-up, in all fifteen languages;
- controller, keyboard and mouse presses, simulated;
- the data against the World Lore's copies, the Ready games against their locks, and the website against its sources;
- the web build itself, opened fresh and offline.

The tests run side by side, on a clock that never waits for the real one, so a pull request has its answer in minutes (`tools/run_tests.py`, 2026-12-31). The Android and Steam Deck builds are made at night, not on a pull request ([BUILDING](../BUILDING.md), "What CI builds, and when").

**By hand,** because no test can judge it:

- how a fight feels, and whether a fish is too hard;
- a real controller, a Steam Deck and phones of different sizes;
- how the music and sounds sit together;
- whether a new player understands what to do without being told.

## Playtest plan

- **Deovandski** plays on a phone, a computer with an Xbox controller and a Steam Deck. What he finds becomes tickets, one for each thing, as in [#1075](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1075).
- **Friends** play the browser version, and the Android build before release ([chapter 03](03-plan-and-roles.md#playtesting)).
- **Anyone** can send what went wrong with Report issue, in Settings.
- **Dev Mode** has what a playtest needs: every mini-game at any difficulty, every story scene, ready-made saves, and results to copy.
