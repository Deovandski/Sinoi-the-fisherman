# Save format

Saves are plain JSON, so players can back them up, move them between the browser and Android, and read them. `game/scripts/autoload/save_manager.gd` owns the format.

## Where saves live

| Platform | Automatic save | Export | Import |
| --- | --- | --- | --- |
| Browser | `user://save.json` (browser IndexedDB for this site) | Downloads `sinoi-save-YYYYMMDD-HHMMSS.json` | File picker |
| Android | `user://save.json` (private app storage) | System file picker; clipboard if that fails | System file picker, or *Paste save* |
| Desktop (editor) | `user://save.json` | Native file dialog | Native file dialog, or paste |

## Format policy until the Official Alpha

Decided by Deovandski, 2026-11-22, and changed on 2026-12-02, 2026-12-11 and 2026-12-12:

- **Until the Official Alpha: no migrations, and an older save starts a fresh game** (2026-12-02: "We can completely blow up the save mode and not have to worry about migrations and such until we hit V1 and launch."; 2026-12-11, issue #514: "Anyone that has an older version has to start a fresh game. We're still a ways from 1.0. Keep it that way until we hit 1.0 then that's when we have to implement save versioning."). Change the format freely and bump `VERSION`.
  - **The line moved from 1.0 to the Official Alpha** (2026-12-12: "let's tweak the save system handling from v1 to Official Alpha. I will say when that will happen most likely closer to 0.7 or 0.8. Save system accross updates will only be supported when Alpha is released and all features are stabilized. then the focus is playtesting, bug hunting, user feedback etc.").
  - **The game's own save:** an older version's doesn't load. The game keeps the file as `user://save.older.json` and starts a new game from the intro. The home screen says so once ("A new game").
  - **An import:** an older save is refused with a message saying it's from an older version.
  - **Before #514** (versions up to 52), an older save kept whatever still fit.
- **Heading into the Official Alpha** (Deo names the version): the features are stable, so review every key, remove placeholders and write the final version of this page.
- **What a new game keeps** (issue #726): the save is one file for the player, and a game over doesn't empty it. "Start again" keeps the achievements, the Journal (`journal`), his XP, level and skills (`play.progress`), the merchants' hearts (`play.hearts`) and the Half-Cruro guild's (`play.half_cruros`); everything else starts over. They live in the same file, so Export, Import and (later) cloud saves carry them too. An older save that starts fresh (above) loses them, like everything else, until the Official Alpha. Settings › Save has two resets (Deovandski: "Let's have a soft reset and hard reset. Soft reset basically resets the save as if it is a instant game over"): **Soft reset** starts a new game the same way (`SaveManager.soft_reset()`), **Hard reset** empties the whole save (`SaveManager.reset()`). A game loaded from Dev Mode's ready-made saves keeps nothing (Deovandski: "Dev mode games require a full fresh start (Hard reset) once one of its saves are loaded"): its Start again and its soft reset clear the whole save too (`play.ready_made`, `DevMode.ready_made()`).
- **From the Official Alpha on:** saves carry over every update. Changes must be additive and always migrate (`_migrate()` comes back then, with tests from the alpha's format on); the work turns to playtesting, bug hunting and players' feedback.

## Version 106 (current)

```json
{
  "format": "sinoi-save",
  "version": 106,
  "game_version": "0.2",
  "created_at": "2026-11-08T13:00:00",
  "updated_at": "2026-11-08T13:05:12",
  "pearls": 12,
  "location": "Sanbi",
  "play": {
    "intro_seen": true,
    "day": 3,
    "energy": 6,
    "clock": 630.0,
    "bar_used": 12.5,
    "trip": { "place": "Sanbi", "kind": "shore", "spot": "sanbi_docks", "night": false },
    "loans": { "forway": { "owed": 72.4, "since_day": 2, "paid": 35, "borrowed": 50, "last_paid": 9 }, "sharks": { "gandew": { "owed": 267.5, "due_day": 12, "late": 0 } }, "hidden_until": 0, "evasion": 0, "threatened": 0, "threat_letter": {}, "bounties_done": ["3|Sanbi|0"], "contacted": ["gandew"], "pleas": { "gandew": { "sent": 9, "arrives": 12, "ok": true } }, "asked": { "gandew": 1 }, "bought": { "gandew": 1 } },
    "bank": { "stored": 152.3, "out": [{ "amount": 20, "place": "Sanbi", "ready": 5 }], "lent": [{ "amount": 9, "due": 7, "pays": false }], "back": [], "broken": [] },
    "game_over": false,
    "made_it": 0,
    "buff": "amethyst",
    "trinkets": { "winga_feather": 2, "cocona_shell": 1 },
    "roundie": { "day": 9, "place": "Sanbi", "given": 1 },
    "news_seen": ["festival|328|20"],
    "barter_done": ["9|Cruro|1"],
    "progress": { "xp": 3, "level": 2, "points": 1, "skills": { "energy": 0, "barter": 0, "sense": 0, "danger": 0, "hook": 0 } },
    "journey": {},
    "egua": { "kind": "child" },
    "hearts": { "Sanbi": 340, "Forway": 120 },
    "offer": { "at": "Sanbi", "day": 11, "to": "Forway" },
    "offer_rolled": "Sanbi|11",
    "tab_colors": [5, -1, 3],
    "steen": { "sticks": 4, "without": 0 },
    "zones": { "Triangle": "S3" },
    "bag": "canvas",
    "backpack": {
      "size": [7, 12],
      "page": 4,
      "pieces": [
        { "item": "rod_light_pearl", "rot": 0, "x": 6, "y": 0 },
        { "item": "camp_patched_tent", "rot": 0, "x": 3, "y": 9 },
        { "item": "sanbi", "rot": 0, "x": 0, "y": 0, "data": { "fish": "sanbi", "quality": 1, "size_cm": 73.2, "value": 20, "night": false, "place": "Sanbi", "caught_at": "2026-12-02T20:30:00" } }
      ]
    }
  },
  "catches": [
    { "fish": "magatum", "pearls": 14, "quality": 2, "size_cm": 142.0, "streak": 4, "caught_at": "2026-11-08T13:04:50", "day": 3, "place": "Sanbi", "night": false }
  ],
  "catch_days": {
    "1": { "count": 2, "fish": { "sanbi": 2 }, "places": ["Sanbi"], "night": 0 }
  },
  "catches_rolled": 2,
  "journal": {
    "magatum": { "caught": 1, "pearls_total": 14, "biggest_cm": 142.0, "biggest_quality": 2, "best_quality": 2, "first_caught_at": "2026-11-08T13:04:50", "last_caught_at": "2026-11-08T13:04:50" }
  },
  "seen_modes": ["reel_spin", "land:run_for_it"],
  "styles": {"owned": ["sea_glass"], "buttons": "sea_glass"},
  "settings": {
    "timing_forgiveness": 0,
    "left_handed": false,
    "music_volume": 1.0,
    "sounds_volume": 0.6,
    "language": "",
    "battery_saver": false,
    "day_review": true,
    "trip_review": true,
    "home_song": ""
  },
  "playtest": {
    "fight_modes": {
      "wake_trail": {
        "difficulty": 7,
        "levels": {
          "5": { "catches": 4, "escapes": 0, "catch_seconds": 38.0, "good": 20.5, "judged": 24.0 },
          "7": { "catches": 2, "escapes": 1, "catch_seconds": 21.5, "good": 8.0, "judged": 10.0 }
        }
      }
    },
    "fish": {
      "magatum": { "catches": 1, "escapes": 3, "catch_seconds": 41.2, "good": 30.0, "judged": 52.5, "best_size_cm": 142.0, "best_quality": 2 }
    },
    "streak": { "current": 2, "best": 5 },
    "backpack": {
      "size": [9, 9],
      "pieces": [
        { "item": "magatum", "rot": 0, "x": 0, "y": 0 },
        { "item": "karkoi", "rot": 1, "x": -1, "y": -1 }
      ]
    }
  }
}
```

| Key | Type | Meaning |
| --- | --- | --- |
| `format` | string | Always `sinoi-save`. Anything else is rejected. |
| `version` | int | Save format version. Newer than the game's = rejected; older = a fresh game before the Official Alpha (see the policy above). |
| `game_version` | string | Game version that last wrote the save (informational). |
| `created_at`, `updated_at` | string | UTC timestamps, ISO 8601 without zone. |
| `pearls` | int | Money, in pearls (the base coin of Vraki). A new game starts with 25 (`data/trips.json`), set again when Play starts the game (issue #72). |
| `location` | string | Where Sinoi is: a place id from `game/data/places.json`. A new game starts at Sanbi; travelling on the world map changes it (issue #47). Sweetlake was written "SweetLake" until 2026-12-22; loading a save rewrites the old spelling everywhere in it, so the version stays the same. |
| `play.intro_seen` | bool | Play's webcomic intro has been shown (it plays on the first Play; Debug › Intro replays it). Issue #57. |
| `play.day` | int | The game's own day, from 1. Sleeping starts the next (issue #59), and so does a sunrise he's awake for (fishing through it, or waiting for it; issue #467). |
| `play.clock` | float | The Time Keeper (issue #467): the game's time of day, in the world's minutes after midnight (0 up to 1440). Sunnalow, sunrise, is 360; Monnalow, sunset, 1080 (`data/time_keeper.json`). It moves while he waits for a bite and plays the fight box (`timehunk_seconds` in `data/trips.json` to a timehunk), and when he waits or rests until dusk or dawn; sleeping sets it to sunrise. Missing means sunrise. |
| `play.bar_used` | float | Seconds of fishing used of the energy bar in use (issue #467): at `timehunk_seconds` the bar is gone and the next starts at 0. A circle of travel uses half a bar of it (#783), and a night's bed that gives less than he has leaves it as it was. Missing means 0. |
| `play.energy` | int | Energy bars left, from 0 up to his full energy: 8 (`data/trips.json`; 10 before version 47) plus the Energy skill, less grief; a better inn wakes him with a few more (`data/inns.json`). Each timehunk of fishing uses one (the Time Keeper, issue #467; each fish hooked did before), and every two circles of travel one more (#783); sleeping, or resting until dusk, refills them. |
| `play.trip` | object | The trip in progress (`{}` when none): `place`, `kind` (shore, lake, river, ocean), `spot` (the background, from `spots.json`) and `night` (whether it was night by the Time Keeper as he set out; the trip follows the clock from there, issue #467); out at sea, `water`: the ocean zone he sailed to (an id in `waters.json`, issue #432; missing means the spot's own water); `energy_rate`, how much faster his energy goes on this water (2 on Endlessboil's Boiling Lake, issue #708; missing means 1). |
| `play.loans` | object | `forway`: the Forway loan (`{}` when none): `owed` (pearls, grows by the daily rate each night), `since_day` and `paid` (pearls paid on it so far, at the embassy and as Forway's cut of sales; the market's bar shows `paid` of `paid` + `owed`, issue #373; since version 39) (and `to_pay_sharks`: true when it was lent to pay the sharks while they threatened Itanema, issues #152, #274). Since version 50 (issue #327, `ForwayDebt`, `forway.call_in` in `data/loans.json`): `borrowed` (what he borrowed), `last_paid` (the last day he paid anything, at the embassy or through a sale's share), `warned_day` (the day Forway's notice came: 2x what he borrowed or 15 days unpaid; a payment clears it), `default_day` (the day Forway called the debt in: 3x or 30 days; the interest stops and Forway takes 90% of every sale) and `seized` (what the guards took: `purse`, `stored`, `gear`, `egua`, `bag`, `trinkets`, `worth`, `hearts`). `forway_banned`: true once he paid off a loan Forway had called in (no more Forway loans). `forway_notice`: the notice the map shows next (`warning`, `default` or `paid`), and `forway_seized`: what was taken when the guards' haul covered the whole debt. `sharks`: loan shark loans by economic region (the World Lore's: `sanbi`, `tolerideme`, `freeish`, `gandew`, since version 32), each `owed` (grows each night), `due_day` (the final deadline) and `late` (nights late Sinoi wasn't hidden). `hidden_until`: the last day a Fake Skin gel hides him (0: never). `evasion`: Fake Skin gels used since the sharks were last paid off. `threatened`: the day Sinoi got the loan sharks' threat against Itanema (0: no threat); Sinoi has `threat.days` (10) days from it to pay every shark loan: paying them all ends the threat, and running out is game over (issues #152, #274). Since version 106 (issue #1176): `threat_letter`, their threat while it waits for him at an embassy (`{}` for none; `arrives` is the day it landed), `threat_by_hand` and `forway_by_hand`, true when a Forway official brought him the last threat or notice. Issue #85. `bounties_done`: the bounty keys already handed in (`day|place|n`). Issue #84, `data/loans.json`. `contacted`: the regions whose loan shark Sinoi has borrowed from, the ones he can send Winga mail to; `pleas`: his drawings asking a shark for more time, by region, each `sent` (day), `arrives` (the day the answer comes back) and `ok` (the answer, settled when sent); `asked`: how many times he has asked each region's shark (issue #399, since version 40). `bought`: how many months he has bought from each region's shark on its loan, by paying 20%, 40%, 60%, then 80% of what he owes (issue #429, since version 42; cleared when that loan is paid off). Since version 57 (issue #680): `deals` (how many times a shark took over another shark's debt), `first_deal` (the day of the first, which picks the hidden count at which the sharks organize), `united` (the region holding the one debt every shark collects once they've organized; `""` before, and again once it's paid off) and `united_notice` (true until the map has told him). `forway.letter`: Forway's warning or call-in on its way by Winga, `kind` (`warning` or `default`) and `arrives` (the day it lands; dropped if it no longer holds then). |
| `play.bank` | object | Balls stored with Forway (issue #270, `data/loans.json` › `bank`; since version 48). `stored`: pearls stored (a float: interest of 0.5% a day is added each new day; shown whole). `out`: what he asked to take out, each `amount`, `place` (the embassy he asked at, where it's collected) and `ready` (the day it can be collected: a Winga to Forway and back from the embassy it was asked at, a day at Forway itself; two days before version 57). `lent`: the stranger's loans on a blood contract (the road event `stranger_loan`), each `amount`, `due` (the day it falls due), `pays` (whether it comes back, rolled when lent) and `quest` (its quest's id in `play.quests`, since version 62). `back`: what kept contracts paid back (three times what was lent), collected at any embassy. `broken`: contracts that never came back (told on their quest since version 62; cleared when the embassy opens). Missing means nothing stored. |
| `play.craft_seen` | array | Crafting (issue #351, `data/crafting.json`; since version 52): every material (a `junk_…` item) Sinoi has held; a recipe shows once he has held each of its materials. Missing means none. |
| `play.crafted` | object | What's on the line (issue #351; since version 52): `bait`, how many more bites come sooner (a Cut Bait from the backpack went on the hook), and `gel`, true while a Rakuja Gel from the backpack is on the reel (snow adds nothing to his fights; it wears off when a fishing trip ends). Since issue #508 both are backpack items (`junk_cut_bait`, `junk_rakuja_gel`) that a trip uses by itself; nothing in the format changed. Missing means nothing. Since version 89 (issue #938, bait): `bait_item`, which bait is on the hook (a junk id; missing means the Cut Bait), `bait_pick`, the bait he last picked (it goes on by itself when the last one's done), and `cast_bait`, the bait the last cast went out with (what draws the bite that follows). |
| `play.cruro_hearts` | object | Points with each Cruro (issue #959, `Barter.hearts`, `barter.json` › `hearts`; since version 94), by place: every trade adds its worth (kept between 10 and 40), every 100 make a heart, up to 10. More hearts, the Cruro asks less, gives more and counts a Hash, shiny or young fish closer to a whole one. Kept over a new game, like the merchants' hearts. Missing means none. |
| `play.buff` | string | The inn whose buff Sinoi has (`amethyst`, `aquamarine`, `sapphire`; `data/inns.json`), or `""`. It lasts until he sleeps again (the next bed sets it, or clears it). Issues #126, #132. |
| `play.trinkets` | object | Trinkets the White Roundies gave Sinoi, by id (`data/roundies.json`), and treasures from Cruro trades (`treasures` in `data/barter.json`, issue #206): how many he has. Markets buy them. Issue #161. |
| `play.barter_done` | array | The Cruro trades already taken: `day\|place\|n` (each offer once a day). Issue #206. |
| `play.roundie` | object | Today's White Roundie visit: `day`, `place` and `given` (fish it has eaten today; it takes `gifts_per_visit`), and `understood` once Sinoi has talked with it in gestures (Roundie Trade, #756). A new day or place starts it again. Issue #161. |
| `play.news_seen` | array | Heads-ups already shown, so each shows once: `festival|<first day>|<days before>` for the White Roundie festival (20 and 10 days before). Issue #164. |
| `seen_modes` | array | The mini-games the player has met (issue #347): a fight mode's id (`reel_spin`), or `land:<id>` for a land game. The first time one shows, its intro card holds 3 s whatever the player touches. A game over keeps it. |
| `styles` | object | Looks bought with balls at a style shop (issue #581, `data/styles.json`; since version 54): `owned` (the ids bought; a default style, Driftwood, is owned without being listed) and one key per kind of look with the id in use (`buttons`: every screen's buttons; `minigames`: the fight box's look, issue #576, `lcd` by default). A style he doesn't own, or one no longer in the data, falls back to the default. A game over keeps it. The same record is also kept on the device, apart from the save, in `user://styles.json` (Deovandski: "do both. Both save and device."): anything it owns is owned in every save, and a save with no `styles` uses its picks, so a new game or a reset (#514) keeps what was bought. Missing means nothing bought and the defaults in use. |
| `true_king` | object | The True Sanbi King's encounter (issue #690; since version 60): `met_day` (the game day Sinoi met him) and `met_at` (the time, UTC). Empty until then. Once he's met, every Sanbi (and Hash Sanbi, never Dock Sanbi) lands a quality better, and the Journal shows the King as Met. A game over keeps it. |
| `achievements` | object | Achievements (issue #136, `data/achievements.json`): `stats` (counts such as `fish_caught`, `night_caught`, `hash_caught`, `fish_sold`, `bounties`, `circles`, `forway_repaid`, `shark_repaid`, `sapphire_inn`, `slept_outside`; highest values `pearls_held`, `level`, `day`; and the lists `species` and `places`) and `unlocked` (achievement id: the date it was unlocked). A game over keeps it. |
| `play.forway_escort` | string | A Forway escort for the road (issue #968, `ForwayEscort`, `road_events.json` › `forway_escort`; since version 95): `"booked"` at an embassy for the next trip (its price is added to the fare), `"on"` while it travels with him (bandits who stop travellers are waved off), `""` or missing for none. |
| `play.game_over` | bool | The loan sharks came, or his soul left when he collapsed: Play shows the game over screen until the player starts again from zero. |
| `play.game_over_why` | string | Why the game is over: `"soul"` when his soul left as he collapsed (issue #814, since version 63); missing or `""` for the loan sharks. |
| `play.gear_wear` | object | Gear wear (issue #950, `Wear`, `gear.json` › `wear`; since version 93): each carried rod's and reel's condition by gear id, 0 to 100. Missing means new. Below 25 it's worn (fights are harder); at 0 it breaks and is taken out of the backpack. A repair or a new one takes it off the list. The starter rod never wears. |
| `play.woke` | number | When Sinoi last woke (issue #814, since version 63; `data/sleep.json`), in minutes on the Time Keeper counted from day 0's sunrise (`Awake.now()`): day × 1440 plus the minutes since sunrise. Any night's sleep sets it to now; the days since pick his stage (rested, tired, exhausted, delirious), and at 5 days he collapses. |
| `play.level` | string | At a place split in two levels (`places.json` `levels`: Waterfall's Lower and Upper Docks, issue #848, since version 67), the one Sinoi is on: `"lower"`, `"upper"`, or `""` for the place's default. Set on arriving (by the side he came from) and by the elevator or the Cliff Walk (`Levels`). |
| `play.made_it` | int | The day the good ending was shown (0: not yet): Sinoi made it to the date in `data/calendar.json` `good_ending` (Asa 1st, 1025 A.G.) without a game over, and the Play map showed it once. Issue #321. |
| `play.progress` | object | Sinoi's `xp` (toward the next level), `level`, unspent skill `points` and `skills` (`energy`, `barter`, `sense`, `danger` and `hook` points; Danger sense since issue #253, Hooking since issue #674). Issue #82, `data/skills.json`. |
| `play.home` | object | The tank at home in Sanbi (issue #951, `HomeTank`, `data/home.json`; since version 99): `tank` (which one he has, its place in `home.json` › `tanks`: 0 the Water Barrel) and `fish` (the live fish in it, each `{"item": the backpack piece's item, "data": its catch data}`). Since version 100, `shelf`: the treasure shelf beside it (issue #960, `HomeShelf`), the things on it, each `{"item", "data"}` like a backpack piece. Missing means the Water Barrel, empty, and an empty shelf. |
| `play.journey` | object | A trip between towns under way (issue #253, `{}` when none): `from`, `to`, `day` (the day he set out, which fixes every circle's roll, `data/road_events.json`), `set_out` (since version 106: the day whose open roads the trip goes by, the road past Bahyum among them; the same but for a climb past midnight at Waterfall), `at` (the stop he's at: 0 the start, 1 to N the circles), `slips` (encounters slipped past with Danger sense), `nights` (nights slept on the road), `back` (true while he's heading back, issue #260), `walked` (circles walked so far, either way: the next circle's roll is on day `day` + `walked`), `step` (since version 102: what's left of the circle he's on, `event`, `night` or `""` for nothing) and `extra` (nights that circle's trouble cost him), `sleep` (the kind of night he picked last: `inn`, `campfire`, `rough`, `deck` (on deck at sea, issue #282), `wagon` (a bunk on a private or merchant's wagon or boat) or `camp:<camp id>` (his own camp, `+fire` by a campfire), what he slept in last), `camp` (`merchants` when the travelling merchants invited him tonight) `way` (how he travels, `places.json` `ways`: `shared`, `walk`, `private`, `ride`, `ride_escort` or `merchant`; missing means `shared`; issues #279, #282) and `slept` (where he slept at each circle he has reached: the circle's number from 0 → the night's id (`campfire`, `rough`, `deck`, `merchants`, `wagon`, an inn tier, or `camp:<camp id>`), drawn on that circle's stone on the journey's map; missing means none yet; issue #456). `location` becomes where he ends up when he arrives; the Play map resumes the journey until it's done. |
| `play.road_met` | object | How often he has met each road event with dice of its own (`road_events.json` › `own_dice`: Perderhora, issue #1175; since version 106): the event's id → times. Missing means never. |
| `play.water_read` | object | Read the Water (issue #740; since version 102): `day` and `spots`, the spots read that day (`"day|place|kind|spot|water"`), each offered once a day. |
| `play.hearts` | object | Points with each town's merchants (issue #282, `data/merchants.json`): one per pearl of fish sold at its market; every 100 make a heart, up to 10. They never drop. |
| `play.offer` | object | A free ride merchants offered today (issue #282; `{}` when none): `at` (the town), `day` and `to` (where they're heading). It stands while Sinoi is in that town on that day, and is used up when he takes it. |
| `play.offer_rolled` | string | The town and day the tavern's offer was last rolled (`"Sanbi|11"`), so it's rolled once a day. |
| `play.egua` | object | Sinoi's Egua (issue #279, `data/eguas.json`; `{}` when none): `kind`, `child` or `adult`. It cuts every fare, adds its saddlebag tabs to the backpack (child 1, adult 2; issue #307), makes trouble on the road rarer, and costs a pearl each night. Markets sell and buy them back. |
| `play.bag` | string | The backpack Sinoi has: an id from `bags` in `data/backpack.json` (`woven`, `canvas`, `leather`, `oilskin`, `voyager`). `""` or an unknown id means the first, `woven` (one tab). Markets sell the ones with more tabs. Issues #192, #307. |
| `play.backpack` | object | The play backpack, as `playtest.backpack`, in tabs (issue #307): `page` is a tab's rows (4), and `size` is a tab's 7 columns by 4 rows per tab, the bag's tabs plus the Egua's saddlebag tabs, stacked (`y` 0-3 is the first tab, 4-7 the second…); a piece always sits inside one tab; each piece also keeps its catch in `data`: `fish`, `quality`, `size_cm`, `value` (pearls before the market's price), `night`, `place`, `caught_at`. A piece's `item` can also be gear from `data/gear.json` (`rod_…`, `reel_…`, `tackle_…`, `camp_…`, no `data`): what Sinoi carries is what he fishes with, one rod, at most one reel, each tackle once (issue #45); camps (issue #279) can be carried more than once. A new game's backpack starts with the starter rod (`rod_light_pearl`); a save with no rod fishes with it. A young fish's piece is `<fish id>_young` (half the adult's cells) and its `data` has `"young": true`; a legend's is `<fish id>_legend` (a row more) with `"legend": true` (issue #269, since version 41). Junk and treasure from the water (issue #349, since version 49) are pieces too: `item` is an id from `data/junk.json` (`junk_old_boot`), and `data` has `fish` (the same id), `"junk": true`, `value` (its worth, rolled when landed; 0 means nobody buys it), `place` and `caught_at`, no quality or size. A net (`net_…`, issue #349) is gear, at most one. Take-away food from a restaurant (issue #712, since version 59) is `food_<dish id>`, its `data` holding `left`, the bites left. |
| `play.quests` | object | The Quests list in the Journal (issue #723; since version 62). `list`: each quest's `id`, `kind` (`contract`, the stranger's blood contract; `achievement`, a step toward the achievement `ach`; `rumour`, word on the road of a legendary `fish` seen at `place`, holding until day `until`, since version 65, #828, and `from`, where Sinoi heard it: `road`, `inn` or `meal`, since version 86, #728, or `finger`, when Perderhora pointed the way, #1090 (missing means the road); `intro`, a step of the intro quest line, `step` from `data/intro_quests.json`, its `stage`, done once its counter passes `base` or the game reports it (`happened`), since version 77, #887; it was `first` from version 66, #840; `science`, since version 104, a request of Forway's scientist the player pinned: its id in `request`, its `items` (each `id` and `count`), the last day she takes it in `until`, and what she `paid`). The quests also keep `intro`: `stage` (the last stage handed out) and `end` (the end card was shown), `state` (`open`, `done` or `failed`), `tracked` (shown on the world map and the fishing screen; at most 5 open ones, since version 64, #826), `news` (true until the player has looked at the list), `day` (the game day it was added) and the kind's own fields (a contract's `amount`, `due` and, once kept, `back`). `next`: the next id. Missing means no quests. |
| `play.competitions` | object | Fishing competitions he took part in (issue #725, `data/competitions.json`; since version 87), by competition id, for the year he last fished one: `year` (the Vraki year it was held in), `count` (fish caught there and then), `kinds` (the fish ids), `biggest` (cm), `first` (the world's minutes after sunrise his first fish was landed; -1 for none), `legend` (a legend landed), and once told on the map: `told`, `rank` (1 to 3, 4 for no ribbon) and `prize` (pearls paid). Missing means none. |
| `play.ribbons` | array | His placings in the top three of fishing competitions, oldest first (issue #725; since version 87): each `id` (the competition), `year` and `rank` (1 to 3). The Journal's Ribbons card shows them. Missing means none. |
| `play.ledger` | object | The day in review (issue #937, `DayLedger`; since version 90): `in` and `out`, the pearls the purse gained and lost today (counted each time the game is saved and at dawn), `last`, the purse when it was last counted, and `debt`, what he owed (Forway and every loan shark) when the day began. `in` and `out` start over at dawn. Since version 103, `trip`: the trip under way, for the end of trip card, there only while he's on one: `kind` (`fishing` or `road`, between towns), `place` (where he set out), `spot` and `water` (a fishing trip's), `day` and `minute` (when he set out), `in` and `out` (the trip's pearls so far), `debt` (what he owed then) and `caught` (how many fish he had caught in this game by then). Missing means a fresh count from now. |
| `play.lines` | object | Lines (or pots) set from a boat, to run on a later trip (issue #737, `Lines`, `trips.json` › `lines`; since version 88), by `place|spot`: `set` (the day it was set) and, since version 89, `bait` (the bait it took from the hook, issue #938; missing for none). It can be run from the next day for 3 days; after that the catch has rotted (only junk). Gone once run, or lost if it snaps. Missing means none. |
| `play.science` | object | Forway's scientist (issue #721; since version 61): the ids of this month's requests already handed over, under the month's key (`"1024-Asa"`). Only the current month is kept. Missing means none. |
| `play.standing` | object | Standing on the road (issue #969, `Factions`; since version 98): points with `forway` and `wozens` (road choices, and Forway loans paid in time or called in), every 3 a heart, up to 5. Since version 101 (issue #983), every faction of the lore map too, by its key in `road_events.json` › `standing` › `factions` (`bagarisa`, `beer_balls`, `black_magina`, `black_sapphires`, `fallen_tree`, `hidden_soreno`, `pps`, `red_winga`, `triangle_lovers`, `wood_people_guild`): a faction he has met is there, at 0 if he earned nothing. The Cruros' standing is `play.cruro_hearts`. Missing means none. |
| `play.half_cruros` | object | The Half-Cruro guild (`HalfCruros`, `data/half_cruro.json`; since version 105): `points`, every 3 a heart, up to 5, and `met`, true once he has been to its house in Sanbi. A friend (three hearts, and met) rides on its boat. A new game keeps it. |
| `play.guild` | object | The guild's week (since version 105): `week` (the game day of its Freeday), `done` (`write`, `dinner` and `parcel`, once each a week) and `parcel` (where the parcel he carries goes, `""` none; it stays with him past the week). `news`, there only until the map tells it: the parcel just handed over (`place`, and `hearts`, how many it filled). `{}` until the first good turn. |
| `play.steen` | object | Sinoi's Steen habit (issue #435, since version 43; `data/steen.json`): `sticks` (the bundles he carries, a day each; a new game starts with 5) and `without` (days since he last chewed: 0 when he chewed this morning). Every night he chews one if he has one, else `without` grows; it picks the stage (calm, out of Steen, itchy, craving, withdrawn). Missing means a fresh habit. |
| `play.zones` | object | The ocean zone he picked last at each city (issue #432): place id → water id (`waters.json`), where *Go fishing* goes until he picks another on the boat chart. Missing means each city's first zone. |
| `play.tab_colors` | array | The colour of each backpack tab, in order (issue #307): an index into the tab palette (`BackpackView.TAB_COLOURS`, 0-7), or -1 for the plain one. Missing entries are plain. Painted from the tab bar. |
| `catches` | array | Catch log, filled by fishing trips and the fish test. Each entry: `fish` (id), `pearls` earned (0 for a trip catch until it is sold), `quality` (tier index into `rewards.quality_names` in `fish.json`: 0 Normal … 3 Prime), `size_cm`, `streak` (catches already in a row when it was caught) and `caught_at` (the real time). A trip catch also has `day` (the game day, `play.day`: the calendar shows it on that day, issue #146), `place` and `night`, and `young: true` when the fish was young (issue #45), `legend: true` when it was a legend (issue #269, since version 41), `shiny: true` when it was a shiny one from Fost Run (issue #360, since version 51); and `spot`, the fishing spot (issue #727, since version 84), and `water`, the World Lore water region fished (a sea zone sailed to, else the spot's own water; "" in none, issue #923, since version 85); fish-test catches and catches from older saves have no `day` and stay off the calendar. Only the newest 1,000 are kept whole (`CatchLog.KEEP`, issue #636): past 1,100, the oldest are rolled into `catch_days` and `catches_rolled`. Add to it with `CatchLog.add()`, never `append`. |
| `catch_days` | object | The days of the catches rolled out of `catches` (issue #636, since version 55): one key per game day, as text, with `count`, `fish` (id to how many), `places` (in the order he fished them) and `night` (how many at night). The calendar adds the log's own catches to these and shows an old day's fish by kind. |
| `catches_rolled` | int | How many catches were rolled out of `catches` (issue #636, since version 55), fish-test catches included: the home screen's count is this plus the log's length (`CatchLog.total()`). |
| `journal` | object | The fishing journal, one entry per fish id caught. Average payoff = `pearls_total` ÷ `caught`. |
| `journal.<id>.caught`, `.pearls_total` | int | How many of that fish were caught, and the pearls they paid in total. |
| `journal.<id>.biggest_cm`, `.biggest_quality` | float, int | The biggest catch and that catch's quality tier. |
| `journal.<id>.biggest` | object | Where and when the biggest was caught (issue #727, since version 84): its catch's `day`, `place` and `spot`, and `night`, `shiny` and `legend` when true. Take a pic poses Sinoi there with it; a Journal from before version 84 has none until a bigger one is caught. |
| `journal.<id>.waters` | array | The World Lore water regions (waters.json ids) it was caught in, in the order first caught there (issue #923, since version 85). The Journal's water chips show those first, in gold; an entry from before has none until the next catch. |
| `album` | array | The Photo album (issue #952, `PhotoAlbum`; since version 97): each picture's recipe, oldest first: `{"fish", "pose", "spot", "day", "entry" (the catch's `caught`, `biggest_cm`, `biggest_quality`, `biggest`, `first_day` when it was taken), "fav"}`. Up to `photo.json` › `album_max`; past it the oldest that isn't a favourite goes. Kept over a new game, like the Journal. |
| `songs_heard` | array | Deo's songs heard so far (issue #953, the song collection; since version 91): track ids from `game/data/music.json`, in the order first heard. Kept over a new game, like the Journal. Missing means none. |
| `journal.<id>.places` | object | Its records at each place (issue #954, since version 92), by place id: `caught`, `biggest_cm`, `best_quality` and `first_day` (the game day of its first catch there). The catch card's "New record!" and the Journal's Records by place read it; an entry from before has none until the next catch. |
| `journal.<id>.best_quality` | int | The best quality tier caught. |
| `journal.<id>.first_caught_at`, `.last_caught_at` | string | When the first and latest were caught. |
| `settings.timing_forgiveness` | int | Accessibility timing window (0 = default). |
| `settings.left_handed` | bool | Mirror the fight box. |
| `settings.music_volume`, `settings.sounds_volume` | float | Music and sound effects volume, 0 to 1 (0 = off; the home screen's gear; issue #91). |
| `settings.language` | string | The game's language: `""` follows the device's language (English when the game doesn't have it), or `zh`, `ja`, `pt`, `es`, `ar`, `ko`, `ms`, `th`, `de`, `vi`, `it`, `fr`, `hi`, `id`, `en` (Settings; issue #212). |
| `settings.battery_saver` | bool | Battery saver: at most 60 frames a second (Settings; issue #451). Off (`false`) by default and when missing. |
| `settings.home_song` | string | The home screen's song (issue #953; Settings › Sounds › Home screen song): a track id from `game/data/music.json` the player has heard, or `""` (by vibe, the default and when missing). |
| `settings.day_review` | bool | The day in review before bed (issue #937; Settings › Accessibility › Day in review, or the card's "Don't show again"). On (`true`) by default and when missing. |
| `settings.trip_review` | bool | The end of trip card, back from fishing or off the road (since version 103; Settings › Accessibility › End of trip, or the card's "Don't show again"). On (`true`) by default and when missing. |
| `playtest.fight_modes` | object | Fight-box test results, keyed by mode id (`game/data/fight_modes.json`). Only modes that were played or rated appear. |
| `….fight_modes.<id>.difficulty` | int | The mode's difficulty slider level, 0 (easy) to 10 (hard); 5 is the middle. |
| `….fight_modes.<id>.levels` | object | Results per difficulty level, keyed by the level as a string (`"0"` to `"10"`). |
| `….levels.<level>.catches`, `.escapes` | int | Fish caught and fish that got away at that level. |
| `….levels.<level>.catch_seconds` | float | Total seconds spent on caught fish (average = this ÷ catches). |
| `….levels.<level>.good`, `.judged` | float | Accuracy totals: accuracy = good ÷ judged. |
| `playtest.fish` | object | Fish-test results, keyed by fish id (`game/data/fish.json`): `catches`, `escapes`, `catch_seconds`, `good`, `judged`, as above, plus `best_size_cm` and `best_quality`. Catches made in the fish test are also added to `catches`, `journal` and `pearls`. |
| `playtest.streak.current`, `.best` | int | Fish-test catches in a row (across fish), now and best. An escape resets `current`. |
| `playtest.backpack` | object | The backpack test screen's backpack: `size` [columns, rows], and `pieces`, each with `item` (a fish id), `rot` (quarter turns clockwise, 0-3) and the cell `x`, `y` of its box's top-left (-1, -1 = waiting in the hand). Pieces that no longer fit go back to the hand when it loads. |

## Version history

| Version | Change |
| --- | --- |
| 1 | First format: pearls, catch log, settings. |
| 2 | Adds `playtest.fight_modes` (fight-box ratings and results). Version 1 saves get an empty `playtest` section. |
| 3 | Fight-box results are split by difficulty level (`difficulty` + `levels`). Version 2 results move to level 5, the middle (they were played at the fixed tuning). |
| 4 | Drops the "How hard?" `feel` ratings (the difficulty slider replaced them) and adds `playtest.fish` for the fish test. |
| 5 | Adds `playtest.streak` (fish-test catch streak). |
| 6 | Catches record `quality`, `size_cm` and `streak` (older catches get 0); `playtest.fish` entries gain `best_size_cm` and `best_quality`. |
| 7 | Adds the `journal`, built from the catch log when an older save loads. |
| 8 | Playtest results move under `playtest.layouts.<layout id>`, one set per fight-box layout. Migrations are dropped until 1.0: older saves keep what fits and their playtest results start fresh. |
| 9 | One fight box is official (2026-12-02), so playtest results are flat again: `playtest.fight_modes` and `playtest.fish`. Older saves keep what fits; their playtest results start fresh. |
| 10 | Adds `playtest.backpack` (the backpack test screen, issue #44). |
| 11 | Adds `location`, where Sinoi is on the world map (issue #47). Older saves start at Sanbi. |
| 12 | Adds the `play` section with `intro_seen` (issue #57). |
| 13 | A new game starts with 30 pearls; `play` gains `day`, `energy`, `trip` and `backpack` (fishing trips, issue #59). Catches from trips go in `catches` and `journal` with 0 pearls until they're sold; selling at a market (issue #60) fills in the catch's `pearls` and adds them to the journal's `pearls_total`. |
| 14 | `settings` gains `music` and `sounds` (issue #74). |
| 15 | `play` gains `loan` and `game_over` (issue #49). |
| 16 | `play` gains `progress`: XP, level and skills (issue #82). |
| 17 | `play.loan` (the placeholder lender) becomes `play.loans` (Forway, the loan sharks, bounties handed in; issue #84). |
| 18 | `play.loans` gains the loan sharks' loans, `hidden_until`, `evasion` and `itanema_died` (issue #85). |
| 19 | `settings.music` and `settings.sounds` (on/off) become `settings.music_volume` and `settings.sounds_volume` (0 to 1; issue #91). |
| 20 | `play.buff`: an inn's buff (issue #126). |
| 21 | `achievements`: the stats behind the achievements and when each was unlocked (issue #136). |
| 22 | Trip catches gain `day`, `place` and `night`, for the calendar (issue #146). |
| 23 | `play.loans.itanema_died` becomes `itanema_taken`: the sharks take Itanema instead of killing her, and grief is gone (issue #152). |
| 24 | `play` gains `trinkets` and `roundie`: the White Roundies' winter visits (issue #161). |
| 25 | `play` gains `news_seen`: the festival heads-ups already shown (issue #164). |
| 26 | `play` gains `bag`: the backpack Sinoi has (issue #192). The play backpack's size now comes from it (the first is 6 x 4), so an older save's 9 x 9 backpack loads at 6 x 4 and fish that don't fit wait in the hand. |
| 27 | `play` gains `barter_done`: the Cruro trades taken (issue #206). `play.trinkets` also holds the Cruros' treasures. |
| 28 | `settings` gains `language`: "" (the device's language) or a language code (issue #212). |
| 29 | `play.backpack` can hold gear (rods, reels, tackle from `data/gear.json`), and a new game's backpack starts with the starter rod in it (issue #45). An older save with no rod fishes with the starter. Fish come young or adult: a young one's backpack piece is `<id>_young`, and its catch-log entry and piece `data` have `"young": true` (missing means adult). |
| 30 | `play` gains `journey`: a trip between towns takes days and rolls events on the road, and is resumed if the game closes mid-way; `play.progress.skills` gains `danger` (Danger sense). Issue #253. |
| 31 | `play.journey` gains `back`, `walked`, `sleep` and `camp`: a night at every circle (campfires, road inns, the merchants' campfire) and turning back. Issue #260. |
| 32 | `play.loans.sharks` is keyed by the World Lore's economic regions (`sanbi`, `tolerideme`, `freeish`, `gandew`) instead of the game's old price regions; a loan from a region that's gone is dropped. Issue #268. |
| 33 | `play.loans.itanema_taken` becomes `threatened`: in 1015 A.G. the sharks only threaten Itanema, and the taking is the game over's ending, as the World Lore has it closer to 1025 (issue #274, option B). A Forway loan lent to pay the sharks has `to_pay_sharks` instead of `ransom`. |
| 34 | `play` gains `egua` (Sinoi's Egua, which adds saddlebag rows to the backpack); `play.journey` gains `way` (walk, wagon or escort) and `sleep` can be `wagon` or `camp:<id>`; the backpack can carry camps (`camp_…`). Issue #279. |
| 35 | `play` gains `hearts`, `offer` and `offer_rolled` (merchant friendship and free rides); `play.journey.way` is now `shared`, `walk`, `private`, `ride`, `ride_escort` or `merchant`, and `sleep` can be `deck`. Issue #282. |
| 36 | The backpack is in tabs (issue #307): every tab is 7 x 4, a bag has 1 to 5 tabs and an Egua adds 1 or 2 (they were rows); `play.backpack` gains `page` (a tab's rows) and its `size` is the tabs stacked; `play` gains `tab_colors` (the colour Sinoi painted each tab: an index into the palette, -1 for the plain one). An older save's pieces load into the tabs where they fit; the rest wait in the hand. |
| 37 | `play` gains `made_it` (the day the good ending was shown, issue #321). |
| 38 | `seen_modes`: the mini-games the player has met, so each one's intro card holds 3 s only the first time (issue #347). |
| 39 | `play.loans.forway` gains `paid`: what Sinoi has paid on the Forway loan so far, for the market's debt bar (issue #373). An older save's loan starts counting from 0. |
| 40 | `play.loans` gains `contacted`, `pleas` and `asked`: Winga mail to the loan sharks asking for more time (issue #399). An older save's open shark loans count as contacted. |
| 41 | A catch can be a legend (issue #269): its catch-log entry and backpack piece `data` have `"legend": true`, and its piece is `<id>_legend` (a row more than the adult's cells). Missing means not a legend. |
| 42 | `play.loans` gains `bought`: the months bought from each region's loan shark (issue #429). Missing means none. Shark loans are now due in 30 days at a lower rate (data only). |
| 43 | `play` gains `steen`: Sinoi's Steen habit, the bundles he carries and the days since he last chewed (issue #435). Missing means a fresh habit (5 bundles, chewed this morning). |
| 44 | `settings` gains `battery_saver`: the Battery saver switch, at most 60 frames a second (issue #451). Missing means off. |
| 45 | `play.journey` gains `slept`: where he slept at each circle, shown on the journey's map (issue #456). Missing means none yet. |
| 46 | `play` gains `zones` (the ocean zone picked last at each city) and `play.trip` gains `water` (the zone he sailed to; issue #432). Missing means each city's first zone. |
| 47 | `play` gains `clock` (the Time Keeper's time of day) and `bar_used` (seconds used of the energy bar in use); full energy goes from 10 to 8 (issue #467). Missing means sunrise and a fresh bar. |
| 48 | `play` gains `bank`: balls stored with Forway, what he asked to take out, and the stranger's blood contracts (issue #270). Missing means nothing stored. |
| 49 | `play.backpack` can hold junk and treasure (`junk_…` items with `"junk": true` in their `data`) and a net (`net_…`); issue #349. |
| 50 | `play.loans.forway` gains `borrowed`, `last_paid`, `warned_day`, `default_day` and `seized`, and `play.loans` gains `forway_banned`, `forway_notice` and `forway_seized`: Forway calls in the debt (issue #327). An older loan counts what it owes as borrowed and its first day as the last payment. |
| 51 | Shiny fish from Fost Run (issue #360): a catch-log entry and a backpack piece's data can have `"shiny": true`, its backpack item ends in `_shiny` (`karkoi_shiny`, `karkoi_young_shiny`), and a journal entry can count `shiny`. Nothing changes in an older save. |
| 52 | Crafting (issue #351): `play` gains `craft_seen` (the materials Sinoi has held, so their recipes show) and `crafted` (what a craft left on the line: `bait`, the bites cut bait still makes sooner, and `gel`, Rakuja gel on the reel until the fishing trip ends). A made item in `play.backpack` is a junk piece whose `data` adds `"crafted": true` and its `quality`. Missing means nothing seen and nothing on the line. |
| 53 | The reset (issue #514; Deovandski, 2026-12-11: "Anyone that has an older version has to start a fresh game"). Nothing in the format changed. Until 1.0 a save from an older version no longer loads: the game keeps it as `user://save.older.json`, starts fresh and says so once; an import says it's from an older version. |
| 54 | `styles`: the looks bought at a style shop and the one in use for each kind (issue #581: Forway sells the Sea glass and Rope & brass buttons). |
| 55 | `catch_days` and `catches_rolled`: the catch log keeps its newest 1,000 catches and rolls older ones into each day's totals (issue #636: every save is written after a catch, and a log that only grew made a long game's saves slow). The local file is also written as compact JSON, through `save.json.tmp`, with the save before it kept as `save.bak.json`. |
| 56 | `play.progress.skills` gains `hook` (Hooking): what a tap on a nibble does, and what a missed bite costs, once Sinoi watches his float for the bite (issue #674). |
| 57 | Winga mail takes time (issue #680): `play.loans` gains `deals`, `first_deal`, `united` and `united_notice` (loan sharks taking over each other's debts, and organizing), and `forway` may hold a `letter` on its way. |
| 58 | `play.trip` gains `energy_rate` (issue #708): Endlessboil's Boiling Lake burns his energy twice as fast. Sundeath and Endlessboil open to him; nothing else in the format changed. |
| 59 | Restaurants (issue #712): `play.backpack` can hold take-away food (`food_<dish id>`, from `data/restaurants.json`), with `data.left`, the bites left in it (6 in Waterfall's Finger Cake Pack, 1 in any other dish). Eaten during a fishing trip for energy; never sold. |
| 60 | `true_king`: the True Sanbi King's encounter (issue #690), `{"met_day", "met_at"}` once Sinoi has met him (empty before). From then on his blessing lifts every Sanbi a quality. A game over keeps it. |
| 61 | `play.science`: the requests handed over to Forway's scientist this month, `{"<year>-<month>": [request ids]}` (issue #721). `play.backpack` can hold Hash finds (`junk_hash_…`, `"junk": true`; no market buys them, only the scientist) and the Kumurso glow (`junk_kumurso_glow`). |
| 62 | `play.quests`: the Quests list (issue #723). `play.bank.lent` entries gain `quest`. |
| 63 | `play.woke` and `play.game_over_why`: the sleep tracker (issue #814). |
| 64 | `play.quests`: a quest's `pinned` is now `tracked`, at most 5 open ones; no more `goal` quests (issue #826). |
| 65 | `play.quests`: `rumour` quests, word of a legend from the road, with `fish`, `place` and `until` (issue #828). |
| 66 | `play.quests`: `first` quests (catch a fish, sell a fish, go to sleep) with `step` and `base`, and `first` / `first_told` on the quests (issue #840). |
| 67 | `play.level`: at a place split in two (Waterfall's lower and upper docks), the one Sinoi is on: `"lower"`, `"upper"`, or `""` for the place's default (issue #848). |
| 68 | `play.itanema`: Itanema at home, `happy` (0 to 100), `owed` (pearls owed for her keep), `last_gift` (day) and `mail` (gifts on their way by Winga: `gift`, `arrives`) (issue #839). |
| 69 | `play.itanema` gains `intro`: true once the "Take care of Itanema on the go!" pop-up has shown, the first time Sinoi is away from Sanbi (issue #849). |
| 70 | `play.guide`: first catch guidance, `0` before his first trip (the Go fishing button flashes in Sanbi), `1` once he has gone fishing, `2` once the suggestions after his first fish have shown (issue #724). |
| 71 | `play.dev`: true once Dev Mode is unlocked for this game (no achievements earned; a new game locks it again), and `play.dev_stats`, the achievement counts made meanwhile, for the quests only (issue #731). |
| 72 | A journal entry gains `first_day` (the game day the fish was first caught), since the Journal now outlives a game over and the catch log doesn't. A new game (`Trip.start_over`, `Trip.begin_game`) keeps `journal`, `play.progress` and `play.hearts` (issue #726). And `play.ready_made`: true in a game loaded from Dev Mode's ready-made saves, which starts over from nothing (a game over's Start again or a soft reset clears the whole save, as the hard reset does). |
| 73 | `play.crafted` may hold `night`: true while a Night-Sight Gel is on, until the trip ends (issue #755). The Nari Gel shops keep nothing in the save. |
| 74 | `play.crafted` may hold `hook` (fights left with a Luchuka Tooth Hook) and `hook_start` (its head start), `lantern` (true while a Hotasol Lantern is lit, until the trip ends) and `line_used` (a Nutaranha Line gave a fish a second try this trip). A Fost Lamp's backpack data has `until`, the day it goes dark (issue #750). |
| 75 | `achievements.stats` gains two lists: `cleaned` (the kinds of fish cleaned at the craft bench) and `craft_games` (the craft games won), for A Cut Above and Busy Hands. |
| 76 | `play.bite_misses`: how many bites in a row slipped away since the last fish was hooked; from 3 the float's helpers show again (issue #882). |
| 77 | `play.quests.intro` (`stage`, `end`): the intro quest line (issue #887). Its steps are quests of kind `intro` (was `first`), with `step`, `stage`, `base` and, for a step the game reports, `happened`. Zico's gift is the toy `junk_toy_zico_gift`. |
| 78 | `play.prayer` (`day`, `won`): the day Sinoi last joined the Safe Fishing Prayer at the Sanbi docks, and whether the sea listened; won, every fish fight that day starts a little fuller (issue #752). |
| 79 | `play.tavern` (`day`, `played`): the tavern games Sinoi played tonight (issue #744); each is played once a night, won or lost. |
| 80 | `play.lighthouse` (`day`, `won`): the day Sinoi last worked a shift at Forway's lighthouse, and whether it went well; one a day, and a won shift paid the keeper's pearls (issue #758). |
| 81 | `play.roundie.understood`: on a White Roundie visit, whether Sinoi talked with it in gestures (Roundie Trade) and it understood him; there only once he's tried, once a visit; true until the next fish he gives, which it pays back more gladly (issue #756). |
| 82 | `play.fish_balls` (`day`, `won`, `paid`): the day Sinoi last worked a Fried Fish Balls stall in Sanbi, whether the queue stayed happy, and the takings paid; once a day (issue #763). `play.lighthouse` keeps `paid` too: both are DayJob jobs. |
| 83 | `play.festivals` (`{id: {year, score, best}}`): for each festival Sinoi took part in (Festival Day), the year he last played its games, that year's combined score and his record; once a year each (issue #765). |
| 84 | `journal.<id>.biggest` (`day`, `place`, `spot`, and `night`, `shiny`, `legend` when true): where and when the biggest of each fish was caught, so Take a pic can pose Sinoi there with it; trip catches in `catches` keep their `spot` (issue #727). |
| 85 | `journal.<id>.waters`: the water regions each fish was caught in, for the Journal's water chips; trip catches in `catches` keep their `water` (issue #923). |
| 86 | `play.quests` rumour quests gain `from` (`road`, `inn` or `meal`): word of a legend is heard at an inn and over a meal too (issue #728). |
| 87 | `play.competitions` and `play.ribbons`: the fishing competitions he took part in and his ribbons (issue #725). |
| 88 | `play.lines`: lines or pots set at a spot, run on a later trip (issue #737). |
| 89 | `play.crafted` may hold `bait_item`, `bait_pick` and `cast_bait`, and a line in `play.lines` may hold `bait` (issue #938). |
| 90 | `play.ledger`: the day's balls in and out and what he owed at its start, and `settings.day_review` (issue #937). |
| 91 | `songs_heard` and `settings.home_song`: the song collection and the home screen's pick (issue #953). |
| 92 | `journal.<id>.places`: each fish's records at each place (issue #954). |
| 93 | `play.gear_wear`: each rod's and reel's condition (issue #950). |
| 94 | `play.cruro_hearts`: hearts with each Cruro (issue #959); a Cruro's offer may want junk or give gear (issue #958). |
| 95 | `play.forway_escort`: a Forway escort booked for the next trip, or with him (issue #968). |
| 96 | `play.quests`: a new kind, `"wish"` (Itanema wants a toy, issue #962), with `w`, `gift`, `cheap`, `dear` and `until`. |
| 97 | `album`: the Photo album, each picture's recipe (issue #952). |
| 98 | `play.standing`: standing with Forway and the Blue Wozens (issue #969). |
| 99 | `play.home`: the tank at home and its fish (issue #951). |
| 100 | `play.home` gains `shelf`: the treasure shelf at home (issue #960). |
| 101 | `play.standing`: every faction on the lore map, and the ones he has met (issue #983). |
| 102 | `play.journey` gains `step` and `extra` (what's left of the circle he's on, so closing the game skips neither its event nor its night); `play.water_read` (the spots whose water was read today). |
| 103 | `play.ledger` gains `trip` (the trip under way: where and when he set out, and the pearls in and out since), and `settings.trip_review`: the end of trip card. |
| 104 | `play.quests`: a new kind, `"science"` (a request of Forway's scientist, pinned as a quest), with `request`, `items`, `until` and, once handed over, `paid`. |
| 105 | `play.half_cruros` (the Half-Cruro guild's hearts, kept over a new game) and `play.guild` (its good turns of the week and the parcel he carries). |
| 106 | `play.loans` gains `threat_letter`, `threat_by_hand` and `forway_by_hand` (letters he has to receive, issue #1176), `play.journey` gains `set_out` (issue #1174), and `play.road_met` counts Perderhora (issue #1175). |

## Import rules

- Must parse as a JSON object, under 32 MB (imports only, issue #134: the game's own local save has no size limit, so a long game is never thrown away; 32 MB is about 200,000 catches), with `format` = `sinoi-save` and a `version` from 1 to the current version (105). A picked file over the limit is turned away by its size, before it's read (issue #636).
- Missing keys are filled with defaults. Values of the wrong type fall back to the default. Unknown keys are kept, so newer fields survive a round trip through an older build of the same version.
- A rejected import leaves the current save untouched.
- The local save is written safely (issue #636): to `user://save.json.tmp` first, then the save before it becomes `user://save.bak.json` and the new one takes the name `user://save.json`. The app closed halfway through leaves the last good save, never a half-written one. It's compact JSON (no indents); an export stays indented for people to read.
- A local save the game can't read (damaged, or from a newer version) is copied to `user://save.unreadable.json`. A damaged one then falls back to `save.bak.json`, one save back; with no backup that loads, a fresh game starts, and the fresh game's first save doesn't destroy the unreadable one. No `save.json` but a `save.bak.json` (stopped between the two renames) loads the backup.

## Changing the format

1. Bump `VERSION` in `save_manager.gd`.
2. Update `default_data()`, this page (including the version history) and `tests/test_save_manager.gd`.
3. No migration step until the Official Alpha (policy above): a version bump starts every older save fresh, so there's nothing to carry over. From the Official Alpha on, every change adds a `_migrate()` step.
