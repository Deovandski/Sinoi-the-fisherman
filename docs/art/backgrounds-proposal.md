# A background for every fishing place (proposal)

Issue #838. Deovandski: "we need to add a background for every fishing location. Propose that."

**Status: proposal.** Nothing here is built yet. Deo picks what to keep, and anything marked *ask Deo* needs his word first.

## Where we are

The game has **31 fishing places** (a place and its water, `game/data/places.json`), but only **6 backgrounds** (`game/data/spots.json`). The other 25 borrow one:

| Background | Used by |
| --- | --- |
| `sanbi_docks` | Sanbi, Forway, Tastyleaf, Ganyrami, Triangle, Cocona Island, Sandwich (shore) |
| `sanbi_bay` | Sanbi, Tastyleaf, Freeish, Ganyrami, Triangle, Cocona Island, Sandwich (ocean) |
| `deltacross` | Deltacross, Waterfall, Cruro, Old Fuhrair, Blood, Freeish, Midridge (river) |
| `flatland_lake` | Flatland, Tolerideme, Wingarest, Fuhrair, Sundeath, SweetLake, Blood, Endlessboil (lake) |
| `end_lake` | Forway (End Lake, Deltacross's banks tinted) |
| `endlessfog` | Endlessfog (ocean) |

## How a background is made

Same as today: 320 x 400 in layers (`sky`, `clouds`, `far`, `near`, `water`, `fg`), with a season version of each (spring, summer, fall, winter). Placeholders come from `tools/mock_art.py`. The illustrator's file with the same name drops in over a placeholder. Since #838 the clouds layer follows the weather, so a new background only draws its own clouds once.

## The proposal

One background per place and water, in three waves. Each scene comes from what the World Lore says about the place.

### Wave 1: the places Sinoi sees most

| Place, water | What the lore gives us | Proposed scene |
| --- | --- | --- |
| Forway, shore | City.md: the capital that runs the embassies; guards, adventurers | Forway's stone docks, with the city and its embassy behind |
| Tastyleaf, shore and ocean | City.md: clothing like Tolerideme's; Tastyleaf Cadioca sold there | *ask Deo*: the lore has no look for the town yet |
| Triangle, shore and ocean | City.md: an island run by three royal guilds; tsunamis; only humans in the city | An island town on the shore, triangle shapes on its roofs, a tsunami wall |
| Freeish, river and ocean | Kingdoms.md: bone-wood armour, Nari bombs | A harbour with bone-wood posts and Freeish guards on the pier |

### Wave 2: lakes and rivers inland

| Place, water | What the lore gives us | Proposed scene |
| --- | --- | --- |
| Fuhrair, lake | City.md: the Sand Sea guild works the desert; the Outballs/Inballs resort | A desert lake, dunes behind, the resort on the far shore |
| Sundeath, lake | Pharaohs lead its cities | A desert lake under Sundeath's pharaoh-era buildings |
| Tolerideme, lake | City.md: Wood People structures; the Sleepy Jona bed guild | A calm lake with Wood People wooden buildings on the bank |
| Wingarest, lake | World Timeline: home of the Big Wingas; Wood People forests on the Buhraies plains | A lake under tall trees, Big Wingas on the branches |
| SweetLake, lake | City.md: woodland, Nari caves | A forest lake with a Nari cave mouth glowing on the far side |
| Cruro, river | City.md: people worship a tree for its protection against the beasts | A river beside Cruro's great tree |
| Blood, river and lake | Kingdoms.md: hunting on the outskirts, farming and fishing in the middle | Fields and fishing huts along the river; the lake with hunters' hides |
| Old Fuhrair, river | *ask Deo* (no look in the lore yet) | |
| Waterfall, river | The name only | A river at the foot of a waterfall: *ask Deo* what Waterfall looks like |
| Endlessboil, lake | *ask Deo* (no look in the lore yet) | A steaming lake, if the name is literal |

### Wave 3: villages that share a look

These can share a base drawing with small changes per village, so they cost less art.

| Place, water | What the lore gives us | Proposed scene |
| --- | --- | --- |
| Ganyrami, shore and ocean | Villages.md: a small village off Gynorami Bay, with a lighthouse | Village pier with its lighthouse |
| Cocona Island, shore and ocean | Villages.md: a small village where the Gynorami water meets the ocean, with a lighthouse; the Cocona Inn | The same lighthouse base, with the inn on the shore |
| Sandwich, shore and ocean | Villages.md: the village on the island's skinny part | The same base, with water on both sides |
| Midridge, river | Villages.md: north-west of Freeish, "a good place for fishing enthusiasts" | A quiet river with a few fishermen's huts |

## Questions for Deo

1. Is three waves the right order, or should a place you care about most come first?
2. What do Tastyleaf, Old Fuhrair, Waterfall and Endlessboil look like?
3. Should the three lighthouse villages share one base drawing (cheaper), or each get their own?
4. Placeholders first from `tools/mock_art.py`, or straight to MorningSaph for the final art?
