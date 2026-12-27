# #349: Junk, treasure, End Lake and the net

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-10 | Junk on the line: vines, boots, a half-eaten fish, more of it in the ocean | Deovandski (#349) | Done | Deo, from watching his dad play: "add the option for 'catching' vines, trash, boots, or a half-eaten fish sometimes too (more of an ocean thing)" | [10](../10-main-loop.md), `junk.json` |
| 2026-12-10 | Junk gets one short, easy section, so it's a surprise | Claude proposed, Deovandski picked (#349) | Done | Deo: "one easy section, so it's still the game and you don't know it's junk until it's landed" | `Junk.as_catch()` |
| 2026-12-10 | Every junk item and treasure goes into the World Lore first | Deovandski (#349) | Done | Deo: "every junk item (and treasure) is written into the World Lore first, like a new fish" | HusbandOutWorld#226 |
| 2026-12-10 | End Lake, Forway's sewage lake, as a spot where nearly everything is junk | Claude proposed, Deovandski picked (#349) | Done | Deo: "YES! Add it!" | `places.json`, `spots.json` |
| 2026-12-10 | Treasure: a loose pearl, a gold nugget, rings, jewelry, a rare leather bag of balls | Deovandski (#349) | Done | Deo: "trinkets treasure like pearl, gold, iron rings, and jewelry, and a rare find of a leather bag of balls in with money inside"; asked which reading, he picked both | `junk.json` |
| 2026-12-10 | Junk bounties at the embassies | Deovandski (#349) | Done | Deo: "junk bounties (an embassy or market pays for cleaning up junk)" | `Junk.hand_in()`, `embassy_screen.gd` |
| 2026-12-10 | Stone buyers in the kingdoms' capitals pay more for spent nari stones | Deovandski (#349), places picked 2026-12-10 | Replaced 2026-12-26 (25 pearls, 35 in Forway) | The World Lore sells spent stones in bulk to be melted into glass; Deo picked the capitals | `junk.json` › `stone_buyers` |
| 2026-12-10 | Crafting with junk | Deovandski (#349) | Kept | Deo: "Crafting System with its own minigames for variety. Can be done at anytime and cost energy." Its own ticket. Built (#351) | — |
| 2026-12-10 | A net: the same fight, several catches at once, lower quality, more junk | Deovandski (#349) | Done | Deo: "a way to catch more fish, but usually less quality, more at the same time and more thrash too. In a way making the user play more of the 'backpack minigame'" | `gear.json` › `nets` |
| 2026-12-10 | The net only from a boat, light and medium fish, never Hash | Claude proposed, Deovandski decided (#349) | Done | His limits: no Hash, light and medium only, boats only | `Trip.net_can_haul()` |
| 2026-12-10 | The net drains energy twice as fast | Deovandski (#349), on 2026-12-10 | Done | He set "two energy bars a cast"; once energy followed the Time Keeper he picked twice as fast | `TimeKeeper.play()` |
| 2026-12-10 | A haul's XP is the fought fish's only | Claude (#349) | Done | So the net isn't a faster way to level up than the rod *(inferred)* | `trip_screen.gd` |
| 2026-12-10 | Nets on the tackle stall, a better one replacing the old | Claude (#349) | Done | A net is gear like a reel: one at a time, better balls better *(inferred)* | `Gear.offers()` |
