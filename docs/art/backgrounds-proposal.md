# A background for every fishing place (proposal)

Issue #838. Deovandski: "we need to add a background for every fishing location. Propose that."

**Status: built as placeholders** (2026-12-16). Deo approved it ("All good", "Everything else is good so go for it"): three waves in this order, placeholders first from `tools/mock_art.py` ("That way it makes it easier for MorningSaph to tweak later. Try to keep it as lore accurate as possible."), and Waterfall drawn twice, its two fishing zones joined by the elevator (#848). What was built is in the white paper, [07 › A background for every fishing place](../white-paper/07-fishing-scene.md).

## Where we are

The game has **31 fishing places** (a place and its water, `game/data/places.json`), but only **6 backgrounds** (`game/data/spots.json`). The other 25 borrow one:

| Background | Used by |
| --- | --- |
| `sanbi_docks` | Sanbi, Forway, Tastyleaf, Ganyrami, Triangle, Cocona Island, Sandwich (shore) |
| `sanbi_bay` | Sanbi, Tastyleaf, Freeish, Ganyrami, Triangle, Cocona Island, Sandwich (ocean) |
| `deltacross` | Deltacross, Waterfall, Cruro, Old Fuhrair, Blood, Freeish, Midridge (river) |
| `flatland_lake` | Flatland, Tolerideme, Wingarest, Fuhrair, Sundeath, Sweetlake, Blood, Endlessboil (lake) |
| `end_lake` | Forway (End Lake, Deltacross's banks tinted until 2026-12-24, its own since) |
| `endlessfog` | Endlessfog (ocean) |

## How a background is made

Same as today: 320 x 400 in layers (`sky`, `clouds`, `far`, `near`, `water`, `fg`), with a season version of each (spring, summer, fall, winter). Placeholders come from `tools/mock_art.py`. The illustrator's file with the same name drops in over a placeholder. Since #838 the clouds layer follows the weather, so a new background only draws its own clouds once.

## The proposal

One background per place and water, in three waves. Each scene comes from what the World Lore says about the place.

### Wave 1: the places Sinoi sees most

| Place, water | What the lore gives us | Proposed scene |
| --- | --- | --- |
| Forway, shore | City.md: the capital that runs the embassies; guards, adventurers | Forway's stone docks, with the city and its embassy behind |
| Tastyleaf, shore and ocean | Flora.md: the Tastyleaf Tree, 104 m tall, lights up when it rains; the town lives under it (Deo: "Tastyleaf has the big tree in the background") | The giant cyan tree fills the back of the scene over the docks, pink and green woods around it and the lighthouse on the point, as on the world map. In rain its leaves glow |
| Triangle, shore and ocean | City.md: an island run by three royal guilds; tsunamis; only humans in the city | An island town on the shore, triangle shapes on its roofs, a tsunami wall |
| Freeish, river and ocean | Kingdoms.md: bone-wood armour, Nari bombs | A harbour with bone-wood posts and Freeish guards on the pier |

### Wave 2: lakes and rivers inland

| Place, water | What the lore gives us | Proposed scene |
| --- | --- | --- |
| Fuhrair, lake | City.md: the Sand Sea guild works the desert; the Outballs/Inballs resort | A desert lake, dunes behind, the resort on the far shore |
| Sundeath, lake | Pharaohs lead its cities | A desert lake under Sundeath's pharaoh-era buildings |
| Tolerideme, lake | City.md: Wood People structures; the Sleepy Jona bed guild | A calm lake with Wood People wooden buildings on the bank |
| Wingarest, lake | World Timeline: home of the Big Wingas; Wood People forests on the Buhraies plains | A lake under tall trees, Big Wingas on the branches |
| Sweetlake, lake | City.md: woodland, Nari caves | A forest lake with a Nari cave mouth glowing on the far side |
| Cruro, river | City.md: people worship a tree for its protection against the beasts | A river beside Cruro's great tree |
| Blood, river and lake | Kingdoms.md: hunting on the outskirts, farming and fishing in the middle | Fields and fishing huts along the river; the lake with hunters' hides |
| Old Fuhrair, river | City.md: the largest mining town, built among the ruins. Deo: "Abandoned ruins atop a mountain, cold. Frozen." | Snowy ruins on a mountain ridge, the river frozen with a hole cut in the ice. Snow falls in every season |
| Waterfall, river | City.md: grain mills on the falls, fishmeal and flour. Deo: "a city divided by a massive cliff. Lots of watermills boat, rainy often, specially in the bottom." | Seen from the lower docks: the cliff wall across the whole back, the falls coming down it, the mill houses stacked on the falls, boats at the docks. Rain more often than elsewhere |
| Endlessboil, lake | Land.md: the Boiling Lake on top of the mountain, always boiling and making clouds and mist; Fauna.md: the Salauo. Deo: "Big rocky mountain with boiling big lake in the center. Some sulphuric water. Steaming always." | A grey rocky crater, yellow-green sulphur at the water's edge, bubbles on the lake. Steam always on, like Endlessfog's fog |

### Wave 3: villages that share a look

Deo: "Share one base." One lighthouse village drawing, with small changes per village, so they cost less art.

| Place, water | What the lore gives us | Proposed scene |
| --- | --- | --- |
| Ganyrami, shore and ocean | Villages.md: a small village off Gynorami Bay, with a lighthouse | Village pier with its lighthouse |
| Cocona Island, shore and ocean | Villages.md: a small village where the Gynorami water meets the ocean, with a lighthouse; the Cocona Inn | The same lighthouse base, with the inn on the shore |
| Sandwich, shore and ocean | Villages.md: the village on the island's skinny part | The same base, with water on both sides |
| Midridge, river | Villages.md: north-west of Freeish, "a good place for fishing enthusiasts" | A quiet river with a few fishermen's huts |

### Added on 2026-12-24

End Lake, which borrowed Deltacross's banks, and the closed places. Deovandski: "Let's still draw them as we can reuse in other games."

| Place | What the lore gives us | Scene |
| --- | --- | --- |
| End Lake | City.md: the man-made lake south of Forway where its sewage is dumped | A dam with sewer pipes across the back, Forway's spire behind it, murky green water, rubbish afloat |
| Hifuna | The irradiated north, barren on the map past the last pink woods | Bare twisted trees with yellow roots, a burning sky, sick purple water |
| Bahyum | The Moody Castle, in the Wood People's woods on the map | The castle from the sea: a dark ruin of narrow towers in pink woods, a few windows lit as if it were awake |
| Aldemeri | The fallen city of the plains, a ring of ruins on the map | A round ring of broken walls the pines and vines took back |
| Gandew | The mountain city over the desert | Towers of white-roofed houses on tan cliffs, the snowy peak behind, sand instead of water; the same in winter |

## What the map shows

The world map (HusbandOutWorld, `World Map (No Names).png`) around the four places Deo described, and the Tastyleaf Tree from the Flora illustrations.

| Tastyleaf | Waterfall | Old Fuhrair | Endlessboil |
| --- | --- | --- | --- |
| ![Tastyleaf on the world map: the big cyan tree among pink and green woods, a lighthouse on the coast](img/backgrounds/map_tastyleaf.png) | ![Waterfall on the world map: the city's mills stacked down the falls of a cliff](img/backgrounds/map_waterfall.png) | ![Old Fuhrair on the world map: buildings on a snowy mountain ridge](img/backgrounds/map_old_fuhrair.png) | ![Endlessboil on the world map: a grey crater lake in the forest, with mist](img/backgrounds/map_endlessboil.png) |

![The Tastyleaf Tree: a huge tree with cyan leaves and a dark twisted trunk](img/backgrounds/tastyleaf_tree.png)

## Weather that comes with a place

Three of Deo's answers are weather, so they use the `always` list #838 added (`spots.json`, which already gives Endlessfog its fog):

- **Endlessboil:** `"always": ["fog"]` drawn as steam (a warmer, whiter fog).
- **Old Fuhrair:** `"always": ["snow"]`, and the water drawn frozen.
- **Waterfall:** not always, but more rain: a new `rain_odds` on the spot that raises the weather's chance of rain there.
- **Tastyleaf:** no new weather. Its tree glows when it rains (Flora.md).

## Answered (2026-12-16)

- Tastyleaf: "Tastyleaf has the big tree in the background. Watch the tree on the world map and reference pics."
- Old Fuhrair: "Abandoned ruins atop a mountain, cold. Frozen."
- Waterfall: "It's a city divided by a massive cliff. Lots of watermills boat, rainy often, specially in the bottom. See picture on world map."
- Endlessboil: "Big rocky mountain with boiling big lake in the center. Some sulphuric water. Steaming always."
- Lighthouse villages: share one base.

## His answers to the last three (2026-12-16)

1. Three waves, in this order: "yes".
2. "placeholder first. That way it makes it easier for MorningSaph to tweak later. Try to keep it as lore accurate as possible."
3. Waterfall: "do both. Actually, make a ticket as the player to pay a tool to ride the waterfall ride uptown. So technically there are two fishing zones." (#848)
