# 13 — Land games and fish games

Started December 4, 2026 ([issue #257](https://github.com/Deovandski/Sinoi-the-fisherman/issues/257)).

What it covers: the two kinds of minigames, how a land game is built on a fish game's code, the first six land games, the debug screens, and what's still open.

## What Deo asked for

Deovandski (2026-12-04): "let's officially divide 'land games' vs 'fish games' as this gives us more flexibility. Make a proposal. Also add the respective debug game screens."

Why *(inferred)*: the road escapes ([#253](https://github.com/Deovandski/Sinoi-the-fisherman/issues/253)) borrowed six fight-box modes as they were, so running from the Blue Wozens told the player to "keep the fish inside the wave". The two kinds also shared their tuning, so easing an escape would have eased a fish fight, and the other way round.

## The two kinds

| | Fish games | Land games |
| --- | --- | --- |
| What | Sinoi on the line: the fight box at a fishing spot | Sinoi himself, off the line: on land or in a boat |
| Where they come up | A fish's fight ([06](06-fish-fights.md)) | Road events ([09](09-world-map.md)); later festival games, chases and the like |
| Data | `game/data/fight_modes.json` (29 modes) | `game/data/land_games.json` |
| Code | `FightCatalog`, the modes in `scripts/fight/modes/` | `LandGames` (`scripts/land/land_games.gd`), run by `LandGameRun` |
| Meter | The catch meter: fill it to land the fish, empty and it gets away | Starts a third full, must fill before the clock runs out (20 s) |
| Difficulty | From the fish's section (0 to 10) | From the land game (3 of 10 to start) |
| Debug screen | Debug › **Fish games: try the modes** | Debug › **Land games: try them** |

- **One engine.** A land game runs on a fish game's code, its **engine**, with its own name, hint (written about Sinoi or his boat) and tuning. A land game's `tuning` replaces the engine's values for that game only, so the two kinds are tuned apart (a test checks it).
- **The sea counts as "land" here** *(Claude's proposal, waiting for Deo)*: a land game is anything off the line, so a boat outrunning smugglers is a land game too.
- **The same touch rules** bind both: touch first, at most two fingers, one-handed at the start.

## The first six land games

| Land game | Engine | On the road |
| --- | --- | --- |
| Run for It | Leap Run | The Blue Wozens, the Walking Skin, Aldemeri bandits |
| Dodge the Herd | River Run | Bagarisa herd, sandstorm |
| Sneak Across | Current Crossing | Crocus, sea fog |
| Scare Them Off | Crab Thieves (was Tire It Out until #383) | Wozen pack |
| Duck and Dodge | Deep Drop | Falling greenbread |
| Ride the Swell | Wave Ride | Ptaina, smugglers |
| Into the School | Net Sweep | A huge school ([#375](https://github.com/Deovandski/Sinoi-the-fisherman/issues/375)) |

The names and hints are Claude's first draft *(waiting for Deo)*.

## Craft games, a third family ([#351](https://github.com/Deovandski/Sinoi-the-fisherman/issues/351))

Crafting ([10](10-main-loop.md)) is played the same way: each craft game runs on a fish game's code with its own name, hint and tuning, in `game/data/crafting.json` › `games`, and `LandGameRun` plays it. None runs on a Ready game. `LandGames.entries()` lists them after the land games, so Debug › Land games, the touch-standard test and the CPU stress test cover them too, and `tools/game_status.py` gives them lights.

| Craft game | Engine | Makes |
| --- | --- | --- |
| Braid the Rope | Tap Tempo | Braided Rope |
| Grind the Coral | Reel Spin | White Ink |
| Cut the Bait | Weed Cut | Cut Bait |
| Set the Pearl | Harpoon Swing | Pearl Ring |
| Squeeze the Vine | Cast Length | Rakuja Gel |

A craft's quality comes from how much of the game's clock is left when the meter fills (`LandGameRun.time_share()`).

## Debug › Land games

Plays every land game the way the road does. It has:
- a drop-down to pick the game, and **Play** to start it again;
- a difficulty slider, starting at the game's own level;
- the card, which says which road events use the game;
- won and lost counts for each game and level, which **Copy** sends to the clipboard.

The results last until the screen closes; they aren't saved. The Debug menu is now in groups ([#261](https://github.com/Deovandski/Sinoi-the-fisherman/issues/261)): **Games** (Fish test, Fish games, Land games, Road events), **World** (World map, Inns, Backpack test, Journal), **Art and sound** and **Save**. Code: `scripts/land_test.gd`, `scenes/land_test.tscn`. The fish games' screen is the old fight-box test, renamed.

![Debug › Land games: Run for It and Duck and Dodge, the debug menu with both screens, and Run for It in Arabic.](img/2026-12-04-land-games.png)

## Still open

- **Art** ([#262](https://github.com/Deovandski/Sinoi-the-fisherman/issues/262); Deovandski, 2026-12-04: "yes"): land games draw a 12 x 12 marker where their fish game draws the fish (`hero` in `land_games.json`). Sinoi in Run for It, Dodge the Herd, Sneak Across and Duck and Dodge, without the line in Duck and Dodge. A beast's shadow in Scare Them Off. His boat in the sea fog's Sneak Across (the event's choice sets `"hero": "boat"`). Ride the Swell keeps its engine's skiff. The engines draw the marker through `FightMode.draw_hero()`, so fish games are unchanged. The markers are placeholders from `tools/mock_art.py`; their sizes and names are in the [illustrator brief](../art/illustrator-brief.md).

  ![The six land games with their markers: Run for It, Dodge the Herd, Sneak Across, Scare Them Off (a beast's shadow), Duck and Dodge, Ride the Swell (the skiff).](img/2026-12-04-land-heroes.png)
- **Land-only engines:** a game that makes no sense on a line (a market haggle, a festival game) can be added as a land game without being a fish mode. It needs its own engine.
- **Stats and achievements kept apart,** such as "Escape the Blue Wozens 10 times".
- ~~**A `road` music vibe** for the journey and the land games, from Deo's tracks.~~ The road plays the inn's group since [#485](https://github.com/Deovandski/Sinoi-the-fisherman/issues/485).
