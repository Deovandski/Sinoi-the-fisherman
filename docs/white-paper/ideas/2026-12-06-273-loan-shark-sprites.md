# #273: More loan shark sprites

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-06 | Four placeholder loan sharks, none tied to anyone: the first (Sanbi), bald with a moustache (Tolerideme), eye patch (Freeish), wide-brimmed hat (Gandew) | Deovandski (#273, World Lore Q&A D6) | Done | Deo: "We need to generate a few more loan shark sprites. Not tied to anyone specifically to make it easier." | `tools/mock_art.py`, `docs/art/illustrator-brief.md` |
| 2026-12-06 | One shark per economic region, the same every visit; the danger card shows the one Sinoi owes most | Claude (#273) | Done | A region's lender feels like the same person each time, and the card warns about the debt that matters most *(inferred)* | `game/data/loans.json` (`sharks.sprite_by_region`) |
