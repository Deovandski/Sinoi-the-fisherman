# White paper (in progress)

This folder is the foundation the game is built on. Deovandski Skibinski Junior is writing the white paper as technical architect; the chapters below are the research and decisions gathered so far. Agents building the game treat **decided** items as settled.

| Chapter | Status |
| --- | --- |
| [01 — Research analysis](01-research-analysis.md): market, lore, Claude's capabilities, tech stack, tools, publishing | Research by Deovandski and Claude, Nov 7, 2026 |
| [02 — Design direction](02-design-direction.md): active play, direction without rails (the engagement review, #732), the fight box, bait and tackle | Decisions, Nov 8, 2026; Dec 13, 2026 |
| [03 — Plan and roles](03-plan-and-roles.md): timeline, who does what, art pipeline, playtesting | Plan, Nov 8, 2026 |
| [04 — Fight-box modes](04-fight-box-modes.md): research on similar games, nine prototype modes, predicted ranking, how to playtest | Prototypes, Nov 21, 2026 |
| [05 — Ideas log](05-ideas-log.md) and [ideas/](ideas/) (one file per issue from 2026-12-03): every idea so far, kept or cut, and why | Kept up to date |
| [06 — Fish fights](06-fish-fights.md): fish sections (a mode and a difficulty range each), the fish data, the fish test | Prototype, Nov 22, 2026 |
| [07 — The fishing scene](07-fishing-scene.md): the space above the fight box, Sinoi's animations, shore and boats, backgrounds from the world map, fish art, the catch dialog, mock art for the illustrator | Proposal, Dec 2, 2026 |
| [08 — The backpack](08-backpack.md): Dredge's cargo hold, fish shapes, packing by touch, the backpack test screen | Prototype, Dec 2, 2026 |
| [09 — The world map and travel](09-world-map.md): the map screen, routes and prices from the Vraki route table, where each place sits, what's open | Prototype, Dec 2, 2026 |
| [10 — The main loop](10-main-loop.md): Play, trips with 10 energy, day or night, markets by place and day, sleep; later gear, places' items, who gives quests (the Quests list, #732) | Decisions and plan, Dec 2, 2026 |
| [11 — More fight-box modes](11-more-modes.md): research on 18 mobile games and Deovandski's own mini-games, 24 proposed modes (a Flappy Bird style run and a lane runner first), the order to prototype | Proposal, Dec 3, 2026 |
| [12 — Inspired by](12-inspired-by.md): every game and work the ideas come from, and what we took from each | Kept up to date |
| [13 — Land games and fish games](13-land-games.md): the two kinds of minigames, land games built on fish games' code, the first six, the debug screens | Proposal and prototype, Dec 4, 2026 |
| [14 — One touch language](14-touch-standard.md): no help text on the intro card, six kinds of touch with the same feedback in every mode, a CPU player for the preview, the Debug playtest and stress tests; [the options page](research/2026-12-06-333-touch-standard/index.html) | Decisions, Dec 6, 2026 |
| [15 — Button prompts for controller players](15-controller-prompts.md): what Dave the Diver does, the rules for Sinoi, screen by screen, the phases, Deo's answers | Decisions, Dec 11, 2026 |
| [16 — Controls and screens](16-controls-and-screens.md): the four questions every screen answers, one set of controls for touch, mouse, controller and keys, the build order | Decisions, Dec 22, 2026 |

Research notes: [the touch standard's options](research/2026-12-06-333-touch-standard/index.html) (Dec 6, 2026); [engagement mechanics](research/2026-12-13-engagement-mechanics.md): what keeps players coming back, Deo's decisions (#723 to #731), what was turned down and why, and the patterns to avoid (Dec 13, 2026, [#732](https://github.com/Deovandski/Sinoi-the-fisherman/issues/732)).

Related: [illustrator brief](../art/illustrator-brief.md), [building](../BUILDING.md), [save format](../SAVE_FORMAT.md).

## Chapters still to write

- Game design document: full loop, economy, progression curves, regions and fish tables.
- Technical architecture: scenes, data files and schemas, systems and their boundaries.
- Definition of done per feature, test plan, playtest plan.
- Content: fish list per region, gear list, Winga events, travel fares (once the West March travel map is finished).

## Fixed requirements (from the project brief)

- Android first (phones and tablets), plus the browser version on the website. Free, no ads, no in-app purchases.
- Active play for a few minutes at a time: no idle mechanics, no background progress.
- Based on Stardew Valley's fishing, taken further. Loop: fish, sell, upgrade gear and abilities, catch harder fish, travel.
- Set in the #HusbandOutWorld world; players fish different regions; travel costs money (exact costs once the West March travel map is done).
- A random mechanic that pushes players to act, such as going somewhere else.
- No seasons. Day and night: added 2026-12-02 (Deovandski): the time of day changes which fish bite, and night brings harder ones. The clock moves with play, never with real time.
- New fish are based on real fish, named by translating into two languages, chopping and joining.
- Pixel art like Stardew Valley.
- Credits text: "Brought to you by Deovandski, Author of #HusbandOutWorld series and CEO/Founder of Wizard Deo Solutions. Have Fun! And if you want to support me, buy the eBooks on amazon, or host a West March D&D Campaign using the World Lore", linking to https://www.amazon.com/dp/B0BT5XM4QC.
