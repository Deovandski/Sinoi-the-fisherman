# #1021: Take the travel numbers from the World Lore

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-22 | The game's travel numbers (fares by the circle, main roads, the ways, Eguas, inn tiers) become the World Lore's, and the game checks itself against them | Deovandski (HusbandOutWorld #519) | Testing | Deo: "synch up some of the cost from the sinoi game for travel here and make official too … then have Sinoi synch up to it"; the lore is the source of truth | [09 world map](../09-world-map.md), `tools/travel_rules.py` |
| 2026-12-22 | A copy of the lore's rules in `game/data/travel_rules.json`, and a CI check that fails where a game number differs | Claude (#1021) | Testing | The game can't read the lore when it runs, as with the habitats (#998); a check makes a new ruling impossible to miss *(inferred)* | `tools/travel_rules.py` |
