# 09 — The world map and travel

Prototype, Dec 2, 2026 ([issue #47](https://github.com/Deovandski/Sinoi-the-fisherman/issues/47)).

What it covers: the world map screen, where the routes and their prices come from, where each place sits on the map, and what's still open.

## What Deo asked for

Deovandski (2026-12-02): download the world map and scan it visually for reference. Put the world map in the app; the player taps a place to travel there. Everyone starts at Sanbi. Travel costs money by the circles on the Vraki West March travel map, reusing all that work, at a flat cost per circle for now. Boats and how much they carry are for later.

## The screen

Home › **Play** (for now; the intro and the place's pop-up come in [#57](https://github.com/Deovandski/Sinoi-the-fisherman/issues/57) and [#58](https://github.com/Deovandski/Sinoi-the-fisherman/issues/58)), or Home › Debug › **World map**.

- The map fills the screen between a top bar (Back, where Sinoi is and his pearls) and a panel at the bottom. Drag to pan; tap a place to pick it.
- **The bottom bar** (Deovandski, 2026-12-06, [#401](https://github.com/Deovandski/Sinoi-the-fisherman/issues/401)): the season and the date (both open the calendar), then the Backpack (how many fish, opens it), Sinoi's level (opens his Skills; gold when a point waits) and the Journal. The backpack and level buttons moved down from the top bar. The weather button went: the place pop-up already says what the weather does there. The Skills screen lost its own Journal button.
- A picked place shows its way from here, drawn along the map: the circles, the stops (`Sanbi > Forway > Bahyum`), what water there is, and its fishing spots ("No fishing spot here yet" for most).
- **Travel: N pearls** pays and moves Sinoi there. Without the pearls, the button says how many are needed. The home screen shows where he is.
- **+50 (test)** in the top bar adds pearls, so testers can travel without fishing first. It goes when trips and money come in (#49).
- Gold dot and ring: where Sinoi is. Cyan: the picked place.

![The world map in the web build: Waterfall picked from Sanbi, 5 circles for 25 pearls (left); after travelling there, the map dragged east toward Cruro and Endlessfog (right).](img/2026-12-02-world-map.png)

## Routes and price (one source: the Vraki route table)

The Vraki campaign's [route table](https://github.com/Deovandski/Vraki-West-March-Campaign-D-D/blob/main/Maps/README.md#route-lengths) counts the circles on every road and sea lane between its 22 places (35 routes, plus 5 lanes that run off the map). Its website finds the fewest circles between two places; the game does the same (`Travel.find()`, Dijkstra).

- `tools/world_map.py` reads that table and writes `game/data/routes.json`, plus the travel map as the placeholder picture (`game/assets/placeholder/map/world_map.webp`; 720 x 360 until #574, now the lore's own 2400 x 1200, drawn smoothly behind the places so it's sharp on a 4K screen, while places, roads and circles keep their 720 x 360 layout, `MapView.LAYOUT`). The game can't read another repository when it runs, so these are **generated copies**: rerun the script when the Vraki table or map changes. The table stays the one source for how far a trip is. Since #456 the circles' positions come from the lore site's map data, and the picture from the lore repo's map without circles (below).
- **The route as chevrons** ([#251](https://github.com/Deovandski/Sinoi-the-fisherman/issues/251); Deovandski, 2026-12-04: "instead of the 'direct yellow line' are you able to have 'chevrons' over the circle path between cities?"). The map draws a dark lane over each leg's circles, in place of a straight line from town to town. When a place is picked, the lane draws itself out from where Sinoi is to the destination, and white chevrons ride it like a conveyor, appearing at the start and fading out at the end (Deovandski, 2026-12-04: "chevrons be on a rails and have movement… a black lane below it… Chevrons in white"). `tools/world_map.py` traces the circles the way the Vraki campaign counted them (its PR #10): it finds every circle on the 5000 px Vraki map by its flat fill colour (261 of them), then follows each route from town to town through circles of the route's own colours (the table's "On the map" column, so a sea lane never cuts across a road), filling in a circle hidden under a tower, and writes each route's `path` (its towns and circles, as fractions of the map) into `routes.json`. A lane that runs off the map's edge stops there. 19 of the 35 traced counts match the table exactly and the rest are a circle or a few off (hidden circles, or where a town's end is counted), so the chevrons are spaced evenly along the path rather than one per found circle, and the table stays the source for the price. Drawing: `MapView._route()`; paths: `Travel.path()`; tests: `test_world_map.gd`.

  ![The route from Sanbi to Tastyleaf through Cruro: the lane drawing itself out, then white chevrons riding it, and closer in.](img/2026-12-04-route-chevrons.png)
- **The circles, only on the road** ([#456](https://github.com/Deovandski/Sinoi-the-fisherman/issues/456); Deovandski, 2026-12-09: "I think we should draw the circles themselves only when Sinoi is traveling", after reading Vraki-West-March-Campaign-D-D#55, which makes the lore site's Interactive World Map the one the other sites take).
  - **The data:** the lore site's `content/world-map.json` (Deovandski/HusbandOutWorld) holds every road circle by number and position and every route as the circles it passes; the lore site, the Vraki campaign and this game all read it. `tools/world_map.py` writes each route's `path` from it (its town, one point per circle, its other town) with each circle's colour (`looks`), in place of the colour tracing of #251. Every route matches the table circle for circle.
  - **The picture:** the placeholder map is the lore repo's *World Map (No Names)*: the roads, no circles, no names ("Yes to make map from that"). The illustrator's map doesn't need circles either.
  - **Picking a trip:** the clean map, with the chevron lane as before.
  - **On the road** (the journey screen), Deovandski picked B from a mockup of two looks ("B. Stepping stones. No #s on the UX to make it cleaner"): the trip's circles, drawn as stepping stones in their road's colour, with narrow chevrons in the gaps towards where he's going (they turn round when he does). Sinoi stops on each circle, where the lore map has it (before, the stops were spread evenly along the line).
  - **Where he slept:** a circle he has slept at turns a darker shade of its colour (plain grey would look like a sea lane's own grey circles *(inferred)*), with the night's icon above it: campfire, road inn, rough, tent, bunk or deck ("Yes Please!"). Saved in `play.journey.slept`.
  - **Road inns ahead:** the circles with a road inn show the inn icon before he gets there: "paint the known circles that has inns since those are known ahead of time regardless of Sinoi's sense".
  - **Closer:** the map is twice as close on the road (`JourneyScreen.ZOOM`, "Yes please!"), so the circles, about 16 px apart on the map, are 32 px apart on screen.
  - Code: `MapView._stones()`, `JourneyScreen._show_stones()`, `Travel.circles()`; test: `tests/route_stones.tscn`.

  ![The mockup Deovandski picked from: today, picking a trip on the clean map, A (rings on a thin lane) and B (stepping stones).](img/2026-12-09-route-circles-mockup.png)

  ![On the road to Sanbi, to Endlessfog by sea, and heading back to Sanbi from the Tastyleaf road: stones in their road's colour, darker with a night's icon where he slept, inns ahead, chevrons in the gaps.](img/2026-12-09-route-stones.png)
- **Price: 5 pearls a circle**, flat (`places.json` › `travel`). 5 pearls is the Vraki campaign's price of passage on a merchant boat *(inferred as a fair starting point; tune with the economy)*.
- Examples: Sanbi to Forway 6 circles (30 pearls); Sanbi to Endlessfog 13 (65); Forway to Cruro 16 (80), through Sanbi.
- The lanes off the map (toward Newland and the far south and west) aren't travelled yet.

## On the road (road events)

[#253](https://github.com/Deovandski/Sinoi-the-fisherman/issues/253); Deovandski, 2026-12-04: "Have B! Love it! Have events roll like weather, and we have a new skill 'danger sense'. Lost can be money, tackle, fish and experience. Also energy. And yes for travel taking days. And for the west March groups, anything but [one group], as this is a kid friendly game... Mostly friendly to all ages." Research by Deovandski and Claude: the Vraki West March campaign's [Events & Encounters](https://github.com/Deovandski/Vraki-West-March-Campaign-D-D/blob/main/D%26D%20Campaign/07%20-%20Events%20%26%20Encounters.md) rolls once per circle on long trips (1 in 6 an encounter from the region's d12 table, 1 in 6 a sign or omen).

- **Travel is a journey now.** After paying the fare, the journey screen follows Sinoi's gold marker along the route's chevrons, from circle to circle ("Circle 3 of 13 · Adrian 43"). **Hurry** speeds it up. Closing the game keeps the journey: the Play map sends him back on the road where he was (`play.journey` in the save).
- **A circle is a day and a night** (Deovandski, 2026-12-04: "1 circle = 1 day", then "1 circle = 1 night", [#260](https://github.com/Deovandski/Sinoi-the-fisherman/issues/260)). The circles on the map are the stops between towns: Sinoi walks from town to the first circle, sleeps there, walks on, and after the last circle's night walks into town. Sanbi to Forway (6 circles) is 6 nights, Sanbi to Endlessfog (13) is 13. The place's pop-up says how many nights the trip takes. Every night moves the day on, and loans and the loan sharks count it as any night.
- **Where he sleeps** ([#260](https://github.com/Deovandski/Sinoi-the-fisherman/issues/260); Deovandski: "add campfires and more inns on main roads … On other routes have inns every other circle. Also on the road only a few inns are of higher quality and they are a bit more expensive compared to city ones"). Each night a card asks; with Hurry on he picks what he picked last night, if it's there and he can pay.
  - A **campfire** on a main road: free, waking with at least 40% energy (rough is 30%).
  - A **road inn**: at every circle of a main road, every other circle elsewhere. Most are pearl inns at the town price; about 15% are amethyst and 5% aquamarine, at 1.5 times the town price. Where they stand never changes, whichever way he walks (`RoadNights`, `inns.json` › `road`).
  - **Sleeping rough**, anywhere, free.
  - **The travelling merchants' campfire**, a new road event: free, and as good as an amethyst inn (full energy, an extra bar, Well fed).
  - **Grill a fish by the fire** ([#430](https://github.com/Deovandski/Sinoi-the-fisherman/issues/430); Deovandski, 2026-12-10: "When travelling we give sinoi the option to grill a fish on a campfire and Sinoi had to play a minigame of rolling the fish in the fire. Sinoi can use small or medium fish for it. We will play the same animation regardless of the fish."). After he picks a night by a fire (a main road's campfire, the merchants' campfire, or his camp pitched by one), a **By the fire** card offers up to three kinds of fish from his backpack, the most filling first, and **Not tonight**. Only small and medium fish (`fish.json` weight light or medium, so a young heavy fish counts), never a Hash one: its meat is unfit to eat (World Lore, Beasts.md › Hash). The land game **Grill the Fish** runs on Reel Spin: turn the spit round the disc, ease off when the fire flares (the red rim), turn fast when the coals die down. Over the fight box a campfire flickers and the same fish turns on its spit for every kind: it turns as the meter fills, browns as it cooks, and goes black with smoke if it burns. Grilled well, he eats it and wakes with **+2 bars** (small) or **+3** (medium) on top of the night's energy, never more than full; burnt, the fish is lost. Either way the fish leaves the backpack (the smallest of that kind). Not offered with Hurry on, so a hurried trip stays quick *(inferred)*. The reward and its numbers are Claude's first guess, to tune by playing (`inns.json` › `road` › `grill`; `Grill` in `scripts/map/grill.gd`, `GrillView` in `scripts/land/grill_view.gd`). Debug › Land games and Debug › Road events (after a night by a fire) play it too.
  - **A perfect rhythm** ([#602](https://github.com/Deovandski/Sinoi-the-fisherman/issues/602); Deovandski, 2026-12-12: "Tweak the minigame to be about keeping a \"perfect\" rhytm. Also add Sound FX of steam/cooking as the user gets into the rhytm"). Grill the Fish now has its own game, the Grill Spit (`grill_spit`, a land game's engine that no fish plays: `"land_only"` in `fight_modes.json`): a ring closes on the spit's handle with each beat, and a tap as it meets the handle turns the spit a quarter. On the beat is a Perfect, near it a Good; a beat let go scorches that side, a tap between beats is off the beat. Perfects in a row build the rhythm (three steps, the pips under the handle): the sizzle grows with it, steam puffs rise from the second step and hiss at the third, and the meter fills more. Harder fish beat quicker and the beat drifts. On a mouse or a controller it's played at the handle, with a flashing A.
  - **Nights that pick themselves** ([#624](https://github.com/Deovandski/Sinoi-the-fisherman/issues/624); Deovandski, 2026-12-12: "If Sinoi pays for private wagon, the travel map just auto advances each night as it makes sense to just click 'Bunk' option everyday. The travel map is only halted if an event happens. Similar to hiring an escort when Sinoi has an egua. Similar to private boat"). On the Private Wagon or Boat he takes the bunk every night; riding with an escort he takes the road inn again after a night at one (if he can pay), else the best free night: his own camp (by a fire when there is one), a campfire, the deck at sea, or rough (`RoadNights.auto_night`, `places.json` › `ways` › `auto_nights`). The road stops only for an encounter. The merchant's free ride still asks *(its bunk would fit too: ask Deo)*.
- **Main roads** are the roads between the kingdoms (Forway, Sanbi, Tolerideme, Freeish, and Gandew's road as far as Flatland, since Gandew is off limits): Forway–Sanbi, Sanbi–Waterfall, Waterfall–Tolerideme, Forway–Flatland, Forway–Deltacross and Deltacross–Freeish (`places.json` › `travel.main_roads`). A circle costs **3 pearls** there and **5** on every other road (Deovandski: "make it 3 pearls for kingdom routes, 5 everything else").
- **Arriving** ([#297](https://github.com/Deovandski/Sinoi-the-fisherman/issues/297), [#299](https://github.com/Deovandski/Sinoi-the-fisherman/issues/299); Deovandski, 2026-12-05, on the jump back to the map: "It's jarring"; then, after a first try with a punch-in: "Can we not the zoom in that it does? And instead the just the soft zoom up as the pop-up of the destination opens?"). "Sinoi made it to …" shows for 1 s, then the screen fades to black (0.2 s; [#301](https://github.com/Deovandski/Sinoi-the-fisherman/issues/301), Deovandski: "put up a dark fade to handle it", for the frames that flashed at the hand-over). The Play map opens under the black at the road's own framing, with the place on the same spot of the screen; the black lifts (0.3 s) as the map drifts to its usual spot (0.6 s) and the destination's pop-up zooms up softly (it grows from 90% and fades in, 0.3 s). `ScreenFade` (`scripts/ui/screen_fade.gd`) does the black, and the empty frame between screens is black too ([#303](https://github.com/Deovandski/Sinoi-the-fisherman/issues/303), Deovandski: "can we have a black screen? Makes better sense"; it was the dark blue). It no longer opens on the whole world after a trip; that opener stays for Play from Home.

  ![Arriving at Waterfall: the road screen, fading to black, the hand-over, the black lifting on the same framing with the pop-up zooming up, and settled.](img/2026-12-05-map-arrival.png)

- **Turning back** (Deovandski: "He can turn back"): **Turn back** walks him back the way he came, with nights and events on the way, and **Go on to …** turns him round again. The fare isn't given back. Back on the phone says to use Turn back.
- **Events roll like the weather.** Each circle rolls once from the day, the road and the circle (`RoadEvents.roll()`, seeded like `Weather.at`): about **10%** an encounter, else **7%** an omen, else nothing. Reloading changes nothing, and that's what lets Danger sense see ahead. Walking back, a circle rolls again on the day he reaches it.
- **The seasons tilt the odds** (Deovandski: "with ebbs and flows depending on the season. More fauna issues on spring, more bandits on summer"): each event has a kind (fauna, bandits, people, weather). Encounters are 20% likelier in summer and 20% rarer in winter, and one kind is twice as likely in each season: fauna in spring, bandits in summer, people in fall, weather in winter (`road_events.json` › `seasons`).
- **Encounters** come from the region the road runs through (the regions in `routes.json`): 25 of them, adapted from the West March tables for a fisherman and an all-ages game, such as the Blue Wozens' toll, a Forway patrol, a Bagarisa herd, a sandstorm, the White Roundies, a sea fog, a giant Sanbi. Each is a card with two or three choices. Some choices are played (marked ▶): a 20-second **land game** ([13](13-land-games.md)), where the meter starts a third full and must fill before time runs out. Every event names the West March row it comes from (`source`).
- **What can be lost or won** (Deo's list): balls (a fixed amount or a share of the purse), a fish (the best one, or any), a piece of tackle (rods and reels are never taken), experience (never below the current level), energy, a day (one more night on the road); and sometimes something good, like balls, experience or a White Roundie trinket. Never a game over. A "good" event (the festival, the merchants' campfire, the Saynas…) is marked `good` in the data.
- **A huge school** (Deovandski, 2026-12-06, [#375](https://github.com/Deovandski/Sinoi-the-fisherman/issues/375): "once in a while there is a massive school passing by and Sinoi sees an opportunity to get some action... a higher than normal chance to get bigger fishes based on where they are"). It's a good encounter of the Sea & Islands region, so only a boat meets it, and the music keeps playing. **▶ Cast into the school!** plays *Into the School* (Net Sweep's engine, a busier school). Won, Sinoi lands a fish: one of the open-ocean fish that bite by day at the port the boat is nearer, this season. Bigger kinds are likelier (each kind's chance is its bite times how much bigger it gets than the smallest one there), it's always an adult, and its size and quality are rolled as on a 5-catch streak, so on average about two thirds up its size range. It counts like any catch (journal, achievements, XP) and goes into the backpack, or waits in the hand if there's no room. Lost, the school swims off. **Just watch** gives 1 XP. The numbers are in `road_events.json` › `school` (Claude's first guess).

  ![A huge school: the event card; after the win ("Caught a Ptaina: Fine, 95.0 cm. +1 XP."); Into the School mid-play](img/2026-12-06-passing-school.png)
- **Omens** are one line on the road (tracks, smoke, travellers) or one of the West March rumours: a nudge to the series, not a summary.
- **Danger sense**, a new skill (`skills.json` › `danger`, up to 5): at 1 the place's pop-up counts the encounters waiting on the way, at 2 it names them, from 3 Sinoi can **slip past** one encounter a trip (two at 4, three at 5) with an extra choice on the card.
- **Debug › Road events: try them** ([#261](https://github.com/Deovandski/Sinoi-the-fisherman/issues/261)): pick any event, or a night on a main road, and play its card as the road does, land games and the slip included. What it costs or gives lands on a copy of the save. The line under the picker says where the event happens, its kind, the season it's likelier in, and its West March source.
- **Kept out:** one West March group, by Deo's ruling, since the game is for all ages.
- One source: `game/data/road_events.json` (events, omens, odds, seasons), `inns.json` › `road` (nights), `places.json` › `travel` (main roads, fares); code in `scripts/map/road_events.gd`, `scripts/map/road_nights.gd`, `scripts/journey_screen.gd`, `scripts/ui/road_event_card.gd`, `scripts/land/land_game_run.gd`; tests in `test_road_events.gd`. Every number is a first guess, to tune by playing.

![On the road from Sanbi to Endlessfog: the pop-up with Danger sense's forecast, the journey screen, a sea fog encounter with a played choice and the slip, the escape (Current Crossing), and the result.](img/2026-12-04-road-events.png)

![Road v2, Sanbi to Forway: the place's pop-up, the road with Turn back and Hurry, the first night's card (a road inn, the campfire, rough), heading back to Sanbi, the travelling merchants, and the night card and heading back in Arabic.](img/2026-12-04-road-v2.png)

## Camps, Eguas and ways to travel

[#279](https://github.com/Deovandski/Sinoi-the-fisherman/issues/279); the idea came from **a friend of Deovandski's, while playtesting in a bar**. Deo's answers, 2026-12-05: "use lore prices. Let's also offer Sinoi the option to travel by wagon, have an adventurer scort", "add backpack slot too. Makes sense for the price", "egua often also travels on boat with people", "Let have overall maintenance cost per day of one pearl … If the user has an egua reduce the random events by 5%", "the user could buy multiple times if they want … I do want you to implement different types of camps", "on Forway and kingdoms … the ones from the lore everywhere else you can increase a bit and add some random Factor on the price".

- **Three ways to travel** (#279), reworked in [#282](https://github.com/Deovandski/Sinoi-the-fisherman/issues/282): see [Ways to travel v2](#ways-to-travel-v2-shared-wagons-merchant-hearts-and-free-rides) below. #279 had **Walk** (the plain fare), **Wagon** (1.6 times the fare, a bunk every night, 3% less trouble) and **Escort** (8 pearls a circle; **Leave it to the escort** on any trouble, nothing lost, the event's good side not won either).
- **Eguas** (World Lore, Fauna.md and Economy.md: a heavy horse with a hippo's head, the foundation of trade across the four kingdoms; they walk on water and travel on boats with people, the series' Vol. 4, so sea routes count too). Every market has an **Eguas** stall; Sinoi has one at a time (`eguas.json`, `Egua` in `scripts/map/egua.gd`):

  | | Price (the lore's) | Fare | Saddlebags | |
  | --- | --- | --- | --- | --- |
  | Child Egua | 500 pearls (an aquamarine) | half | +1 backpack row | |
  | Adult Egua | 5,000 pearls (a sapphire) | free | +2 backpack rows | |

  - The lore's price at the stables of **Forway, Tolerideme, Sanbi, Freeish and Gandew** (the card says *Stable*); every other market asks 10% to 40% more, a price that changes with the day and the place.
  - With an Egua, trouble on the road is **5% less likely** at every circle (10% becomes 5%; "sinoi is traveling faster"), and a land game on the road starts with a head start (+10% on the meter).
  - **A pearl a night** to keep it, whatever night it is (no hay). Never below zero pearls.
  - A market buys his back for half the lore's price; buying the other kind takes his in part payment. No road event ever takes or hurts an Egua (all ages, and the lore's respect for them).
  - The fare cut comes first, then the way's: a child Egua on a wagon pays 0.5 x 1.6 of the fare; an escort's pay isn't cut.
- **Camps** are gear in the backpack, on a **Camps** stall at every market, as many as he likes (`gear.json` › `camps`):

  | Camp | Size | Wakes him with at least | Pearls |
  | --- | --- | --- | --- |
  | Bedroll | 2 x 1 | 45% | 40 |
  | Patched tent | 2 x 2 | 60% | 120 |
  | Oiled canvas tent | 3 x 2 | 75% | 300 |
  | Fost-lit pavilion | 3 x 3 | 90% | 900 |

  Each night on the road offers his best camp after the road inn: **Pitch the … (free)**, and by a main road's campfire **… by the campfire**, 10% better. One he doesn't want goes up on the Camps stall and sells back for half.
- **Bandits' leftovers**, a new road event (a friend of Deovandski's and Deovandski, #279; a quarter of the usual odds, on every land road): an abandoned bandit camp, maybe a trap. **Go through it all** plays Sneak Across; won, there are 15 pearls and, tied behind the cart, a tamed child Egua, his if he has none; lost, it was a trap (10% of his pearls, at least 10). **Push on: it's a trap** leaves it. The same event was proposed for the Vraki West March campaign ([Vraki-West-March-Campaign-D-D#43](https://github.com/Deovandski/Vraki-West-March-Campaign-D-D/issues/43)).
- Every number but the Egua prices, the 5% and the pearl a night is Claude's first guess, to tune by playing. Save version 34: `play.egua`, and `play.journey.way`.

![Camps and Eguas: the place's pop-up walking and on a wagon (with a child Egua, so half the fare), the Camps stall, the Eguas stall at Sanbi's stable, and at Cruro, dearer.](img/2026-12-05-tents-eguas.png)

## Ways to travel v2: Shared Wagons, merchant hearts and free rides

[#282](https://github.com/Deovandski/Sinoi-the-fisherman/issues/282). These are Deo's words, 2026-12-05:

> Instead of walk, have "Public Wagon" or whatever the name for the public transport the kingdom offers. See Vol 2. Then there's private Wagon that comes with escort. Have on city rolls random events where Sinoi would get a free ride to X place as he overhears a merchants travelling to X on bar. And he can also get free rides by selling more to merchants and build friendships … Like Star few Valley by having the heart system … Then if Sinoi buys his Egua, then the options became "Ride" and "Ride with Escort" and the merchant option would basically offer free "ride with escort" plus cheaper stays.

His answers on the issue added more. Use "Shared Boat" on the water, and the water paths (like Triangle's) have no inns. Add a free but slower Walk with more trouble. Hearts stay generic, tied to each city, with an overview in the Journal and the hearts shown on the merchant store. The merchants' campfire on the road offers rides too. The picker is option A, the reel.

- **The lore.** The series' Vol. 2 (*Lab Soreno*) calls it a **Shared Wagon**: kingdom-funded stops, a company's name on the side (*Pamto's Shared Wagon*), one passing every day. Out at sea it's the **Shared Boat**.
- **The ways** (`places.json` › `travel.ways`; `Travel.ways_for`):

  | Sinoi has | Way | Fare | What he gets |
  | --- | --- | --- | --- |
  | no Egua | **Shared Wagon / Boat** | the plain fare | Nights at road inns, campfires, his camp or rough; on deck at sea |
  | no Egua, land only | **Walk** | free | Every other circle takes an extra night (paid again, or slept rough), and 5% more trouble at every circle |
  | no Egua | **Private Wagon / Boat** | 1.6× the fare + 8 pearls a circle | A bunk every night (≥55% energy), guards (3% less trouble) and an escort (*Leave it to the escort*) |
  | an Egua | **Ride** | the Egua's fare (child half, adult free) | 5% less trouble, a head start in land games |
  | an Egua | **Ride with Escort** | the Egua's fare + 8 pearls a circle | The above, plus the escort |
  | an offer | **Merchant's Wagon** | free | The escort, guards and road inns at half price; a bunk too, without an Egua |

- **Out at sea** (`water_regions`: the Sea & Islands lanes) there are no road inns, campfires or room to pitch a camp. Sinoi sleeps **on deck** (≥35% energy), or in his bunk on a private or merchant's boat. A trip that's all water calls the ways boats, and a mixed one says "Shared Wagon and Boat".
- **Merchant hearts** (`merchants.json`, `Merchants` in `scripts/map/merchants.gd`), as in Stardew Valley:
  - Every pearl of fish sold at a town's market is a point with its merchants. 100 points make a heart, up to 10, and hearts never drop.
  - **Where they show:** a row under the market's title (hold it for the explainer), "+♥" after a deal that fills one, and the Journal's new **Merchants** page. That page lists every market town with its hearts, the pearls to the next one and the free-ride odds there.
  - **Hints, not numbers, and a map** ([#462](https://github.com/Deovandski/Sinoi-the-fisherman/issues/462); Deovandski, 2026-12-09: "transform the text … into chips? And don't give exacts, but hints on the merchants? Also let's have a world map view of them, more zoom out and nothing is clickable. The current city Sinoi, or travel circle, he is in is highlited"). He picked the whole-world map (A) and said yes to the hint words, a Journal button on the road and the numbers kept in Debug.
    - **The map** (`MerchantsMap`): the whole world across the page, every market town with its hearts on a badge, nothing to press; a gold ring on Sinoi's town, or on the road on the circle he's at.
    - **The chips** (`HintChip`, reusable): the next heart is *Just begun*, *Halfway*, *Almost*, *Any sale now* or *All hearts*; free rides are *Rides: rare*, *sometimes*, *often* or *very often*; and a green *Here* where he is. Holding one says it in a sentence, still without numbers. The cut-offs are in `merchants.json` › `hints` (Claude's first guess).
    - **The Journal from the road:** the journey's top bar has a Journal button (not while a card or a night is showing), and Back comes back to the road.
    - **Debug › Journal** still shows the pearls to the next heart and the day's free-ride chance under each town, for tuning.

  ![The Merchants page from the map, in Arabic from the road (the ring on the circle), and the journey's Journal button.](img/2026-12-09-merchants-hints.png)
- **Overheard at the tavern.**
  - Each new day Sinoi starts in a town, there's a **5% + 3% per heart** chance (35% at 10 hearts) that he overhears merchants heading to a neighbouring place, never an off-limits one. It's rolled from the place and the day, like the weather.
  - A card offers **Ride along**, which opens the reel on the Merchant's Wagon, or **Not now**, which keeps the offer on the reel for the rest of the day.
- **At the merchants' campfire.** After a night at the travelling merchants' campfire (a road event), there's a **20% + 3% per heart** chance (hearts with the place he's heading to) that they offer him the rest of the way. Taking it makes the trip a Merchant's Wagon from then on.
- **The picker** is a **reel**, ported from Deovandski/Deovandski's ReelPicker laid flat (as its ThemeGallery does on the Photographer tab): `scripts/ui/reel_picker.gd`, a reusable component.
  - One card is in view with slivers of its neighbours. Drag, swipe or tap ‹ › and it snaps.
  - Each card has a little looping pixel scene (`TravelScene`): wheels turning, the Egua trotting, the escort walking, Sinoi walking with his rod, the boat bobbing, hearts floating up from the merchants' wagon. Then come the name, the fare and what the way gives.
  - It sits under a yellow separator titled **Travel here**, as "Go fishing nearby" does, and the nights, the Danger sense line and the Travel button follow the picked card.
- **The town's buttons** have a word under each icon: Market, Trader, Sleep, Embassy, Loans, Styles.
- **The tailor shop** (#576, #581; named after the World Lore's Tailor and Artisan Tailors, Deo: "Check the lore. I believe we would just call it Taylor shop"; Deo: "Different kingdoms have different styles. Does not use up backpack. So have it a separated store button like Forway, loan."): a Tailor button where a kingdom sells looks (`data/styles.json`). They are bought with balls and kept in the save's `styles`, not the backpack, and a game over keeps them. Forway sells the two other button styles from #577's mocks, Sea glass and Rope & brass (Deo: "add the other two buttons types as possible stuff to buy at Forway new shop"). Driftwood is the default and can always be picked again. Each style's button in the shop wears that style, and buying one puts it in use. Since #576 each kingdom also sells one mini-game look in its own colour (Sanbi Bluish, Gandew Desert, Freeish Greenish, Tolerideme Red; Deo's names), and Forway sells Old as Gabiro, the full-colour look (chapter 11). The Pocket LCD look is everyone's at the start. A kingdom with a tailor shows its town's tiles on two rows, so their words fit.
- **The way there** reads **Cruro ›››› Tastyleaf**, with the map's own marching chevrons on a dark lane between the stops (`RouteChevrons`). The count moves to the next line: "5 circles · 5 nights on the road".
- Save version 35: `play.hearts`, `play.offer`, `play.offer_rolled`. Every number but Deo's is Claude's first guess, to tune by playing.

![Ways to travel v2: Cruro's buttons with their words; the reel at Cruro (Shared Wagon, Private Wagon); walking to Waterfall; the Shared Boat to Endlessfog; a Merchant's Wagon to Forway; the tavern's offer; riding a child Egua; the market's hearts; the Journal's Merchants page.](img/2026-12-05-ways-v2.png)

## Where places sit (map scan)

The Vraki code stores routes, not positions, so each place's icon was found by eye on the 2400 x 1200 travel map and stored as a fraction of its width and height (`game/data/places.json`), so a bigger or redrawn map still lines up. Checked by drawing the dots back onto the map.

**Drawn at the foot of the town** ([#460](https://github.com/Deovandski/Sinoi-the-fisherman/issues/460); Deovandski, 2026-12-09: "move all points down ~5px? Basically I want the points to appear at the base of the respective simbolic point"). The map draws each place's dot and name at the base of its tower or houses: where Deovandski marked it on the map, in two rounds (Forway, Sanbi, Aldemeri, Tolerideme, Deltacross, Freeish, Endlessfog: "some of it should go lower like Forway"; then Waterfall, Tastyleaf, Bahyum, Flatland, Old Fuhrair, Gandew, SweetLake, Blood, Ganyrami, Triangle, Endlessboil: "Few more tweaks"), stored as each place's `foot` in `places.json` (pixels of the 720 x 360 map, so it scales with the map), and 5 pixels lower for the rest (`Travel.POINT_DROP`). The roads and the journey start and end there (`Travel.point()`). The points themselves stay as they are: they match the lore map's own points exactly.

![The Play map and the world map with every place's dot at the foot of its town.](img/2026-12-09-map-points-lower.png)

<!-- Since #58 each place's fishing (kind + spot) is in places.json; the table keeps the scan. -->
| Place | x, y (px of 2400 x 1200) | Water | Spots so far |
| --- | --- | --- | --- |
| Sanbi | 1442, 608 | Sea, harbour | Sanbi docks, Sanbi bay |
| Forway | 1056, 492 | Coast | |
| Waterfall | 1398, 342 | Falls, river | |
| Cruro | 1764, 336 | Swamp, channels | |
| Aldemeri | 1651, 498 | None (the fallen plains) | |
| Tastyleaf | 1950, 156 | Coast | |
| Hifuna | 1416, 24 | None (the irradiated north) | |
| Tolerideme | 1368, 144 | Lakes | |
| Wingarest | 1572, 150 | Lakes | |
| Bahyum | 1128, 204 | None (fish from Tolerideme) | |
| Flatland | 876, 276 | Lukewarm Lake | Lukewarm Lake (`flatland_lake`) |
| Fuhrair | 870, 48 | Big lake (north end) | |
| Old Fuhrair | 792, 378 | Rivers | |
| Gandew | 228, 100 | None (desert) | |
| Sundeath | 222, 630 | None (desert edge) | |
| SweetLake | 90, 912 | Lake | |
| Blood | 426, 942 | Rivers, mountain lakes | |
| Freeish | 720, 852 | Rivers | |
| Ganyrami | 858, 954 | Coast | |
| Deltacross | 906, 690 | River delta | Deltacross |
| Triangle | 1392, 1026 | Stormy coast | |
| Endlessfog | 1854, 822 | Open sea, island | Endlessfog |
| Endlessboil | 2010, 918 | A boiling lake | |

- **Lukewarm Lake** (Buhraies Lake), home of the Fihi, is the lake by Flatland (Deovandski, 2026-12-02; it isn't named on the map). Its spot keeps the id `flatland_lake`, shown as Lukewarm Lake.
- Hifuna, Gandew and Sundeath have no water to fish; they stay on the map because the routes pass through Gandew and Sundeath, and Hifuna is where the Hash variants come from (#48): its radiation spread through the ecosystem, so Hash fish bite by the Hash band of the water a spot is in (#254, [chapter 10](10-main-loop.md)). Hifuna is off limits (Deovandski, 2026-12-03, #131: too dangerous for Sinoi): no trip goes there or through it.
- **Water regions** (#254; Deovandski, 2026-12-07: "see the fishing zones. That has been set on #HusbandOutWorld by the amount of radiation"): every fishing spot names the World Lore water region it's in (`places.json` fishing `water`, the regions in `game/data/waters.json`, from HusbandOutWorld's water regions, approved 2026-12-06). Each region has a Hash band, 1 (most: Hifuna Lakes, Badwater) to 5 (rarest), and Fost Run has none at all, so a Hash fish bites ×2, ×1.5, ×1, ×0.5 or ×0.25 as often as usual there (`Waters.hash_factor()`, the numbers are Claude's). The spots: Sanbi's shore Sanbi Bay and its ocean Aldemeri Reach; Forway Midwater; Waterfall Fost Run; Cruro Cruro Swamps; Tastyleaf Eastreach; Tolerideme and Wingarest the Tolerideme Sea; Flatland Lukewarm Lake, and Fuhrair its north end (band 1); Old Fuhrair, up in the mountains, Forkwaters (its rivers run down to them); SweetLake Sweetlake; Blood the Blood Lakes; Freeish Freeish Bay; Ganyrami Ganyrami Bay; Deltacross the Shared Delta; Triangle, shore and ocean, Stormwater; Endlessfog Fogwater; Endlessboil the Boiling Lake. The Hifuna Lakes have no spot yet; Badwater is a sea zone from Tastyleaf (below).
- **Ocean zones** ([#432](https://github.com/Deovandski/Sinoi-the-fisherman/issues/432); Deovandski, 2026-12-10: "#husbandOutWorld repo already has the fishing zones backed. Your proposal makes sense, specifically the city sea zones", then "B that opens the boat chart"): at a city with ocean fishing, Sinoi picks the sea zone he sails to, and each zone fishes as its own water. What the World Lore gives, used as it is:
  - **Which zones:** measured on the map from the lore's water regions, the zones near each city (`places.json` ocean `zones`): **Triangle** Stormwater, Midwater, Whiteland Sea and Otherside Strait, the most to choose from; **Tastyleaf** Eastreach and Badwater (band 1, the most Hash fish); **Endlessfog** Fogwater (still its first, Deo: "yes"), Aldemeri Reach and Otherside Strait; **Ganyrami** Ganyrami Bay and Deltamouth; **Sanbi** Aldemeri Reach and Sanbi Bay. Tastyleaf, Ganyrami and Freeish got their ocean with this (Deo: "yes. Ganyrami and Freeish share the same region"), so Freeish sails Ganyrami's zones. A city whose ocean has one zone keeps today's pop-up.
  - **What a zone changes:** its **Hash band** (as every water's, above); **The Deep** (W6: mid-Midwater, Otherside Strait, Newland Crossing), where heavier fish bite more (light ×0.5, medium ×1.25, heavy ×1.5) and run bigger (the size roll is pushed up as by 1.7 catches in a row); and the **fish that lean** to it, ×2, read from each fish's Habitat line in Fauna.md: the Sanbi "mainly on the ocean to the right of Sanbi Kingdom" (Aldemeri Reach, Eastreach), the Ptaina "mostly near Deltas" (Deltamouth), the Magatum that "runs off Fostwater" (Sanbi Bay). A Hash fish leans the way its plain fish does (`waters.json` `zones`, `deep`, `lean`; `Waters.zone_bite()`, `size_push()`; the numbers are Claude's first guess). Deo: "ok" to The Deep.
  - **What a zone costs** (Deo: "yes. Both day and cost"): each zone has steps out (Claude's guess from the distances on the map; the first zone is always 0), and each step adds 1 pearl to the trip's fee and a day at sea: a night on deck before he fishes, as on a sea lane, so the loans grow and his morning Steen comes as on any night, and a night on deck never takes energy away. If the sharks come in one of those nights, the trip is off and their scene shows (`Trip.fee_for()`, `days_for()`, `start()`; `waters.json` `zones.step`).
  - **The pop-up:** when Where is Ocean, a **Zone** button with the zone's name opens the boat chart, with the nights on deck under it for a zone farther out; *Go fishing* goes to the zone picked last (`play.zones`, save version 46), its fee included.
  - **The boat chart** (`BoatChart`, `ZoneMap`): the sea around the city, each zone tinted in the lore's colour and named, the picked one in gold; then a card per zone with its chips (Hash fish ▲▼ as on the map, The Deep, the leaning fish, the days at sea), and the picked one's line from the lore about where it is; *Set sail* with the fee. Tap a zone on the chart or its card. Back goes back to the map with Ocean picked. The zones' shapes are a generated copy of the lore's (`tools/water_zones.py` writes `game/data/water_map.json`; it stops if a name or band differs from `waters.json`). The trip's title names the zone.
  - Option A, a small zone map inside the pop-up, was cut: it pushed *Go fishing* off the bottom of a 180-wide phone, and its zones were too small to tap.

![The proposal: today, option A (a zone map in the pop-up) and option B (a Zone line that opens the boat chart), at Triangle.](img/2026-12-10-ocean-zones-mockup.png)

![The boat chart as built: Triangle's pop-up with the Zone button and the night on deck, Triangle's chart, Tastyleaf's in Japanese with Badwater picked, and Triangle's in Arabic.](img/2026-12-10-ocean-zones.png)
- **Place names** ([#202](https://github.com/Deovandski/Sinoi-the-fisherman/issues/202); Deovandski, 2026-12-03): every name sits on a dark box (black, 72%) so it reads over sand, forest and water alike. The four kingdoms' names are in their colours from the colour wheel at the bottom of the Forway logo (the series' `Illustrations/Emblems/Forway Alternate Logo - Color.png`, the same as each kingdom's emblem): **Sanbi** blue `#5574bb` (the fish), **Gandew** orange `#cc894f` (the mountain), **Freeish** green `#017c01` (the stars), **Tolerideme** red `#9f4a4d` (the grain). A picked place's name still turns cyan. The colours live in `kingdoms` in `places.json`.
- **Aldemeri** ([#204](https://github.com/Deovandski/Sinoi-the-fisherman/issues/204); Deovandski, 2026-12-03: "too dangerous for Sinoi to go. There's no market, nothing there. Just danger like Hifuna"): the fallen kingdom's plains between Sanbi and Cruro, placed where Deo marked it. It has no road on the Vraki route table, no fishing, no market, no embassy and no inn; like Hifuna, it's on the map only to say Sinoi won't go.
- **More places Sinoi won't go** ([#200](https://github.com/Deovandski/Sinoi-the-fisherman/issues/200); Deovandski, 2026-12-03): **Fuhrair** and **Old Fuhrair** are too cold for him; **Gandew**, **Sundeath** and **Endlessboil** too hot; **Bahyum** too dangerous, like Hifuna. No trip goes to or through them (every other place can still be reached), and Every Port doesn't count them. Tapping one on the Play map opens a pop-up with only Sinoi reacting and why: freezing (hugging himself, shivering, breath and snow), sweating (fanning his face, sweat and heat rising) or scared (hands up, eyes wide, his Steen dropping), then "Too cold / Too hot / Too dangerous for Sinoi. He'll never go there." The reasons live in `places.json` (`travel.off_limits`: place → `danger`, `cold` or `hot`); the animation is `characters/sinoi_react` (`SinoiReaction`).

- **Wide screens: the place panel on the right** ([#532](https://github.com/Deovandski/Sinoi-the-fisherman/issues/532); Deovandski, 2026-12-11: "on bigger screens I think we should standardize to the city screen on the right side as a panel. The user 'tabs' from the world and city panel with R1/L1."): once the map keeps at least 220 px beside it, the place pop-up docks on the right, full height between the top bar and the footer, and the map uses the rest. It always shows a place: Sinoi's own unless another is picked, and its X (and Back) go back to his. The sharks' and Forway's cards move left of it. Phones keep the floating pop-up. With a controller, **L1/R1** switch tabs: on the **world** tab the d-pad, the left stick or the arrow keys hop to the nearest place that way (within 60°) and the panel follows, and A moves to the panel; on the **place** tab its buttons take focus, and B goes back to the world tab. The panel's border is bright on the place tab and dim on the world tab. On this screen the shoulders are the tabs, so the pointer clicks with R2 only.
  - **It slides in with the zoom** ([#606](https://github.com/Deovandski/Sinoi-the-fisherman/issues/606); Deovandski, 2026-12-12: "On larger screen when going to the world there is an empty nothing on the right side… have it slide in during the zoom in"): coming from home, the map starts with the whole width and the panel slides in from the right as the map zooms in, landing docked as the zoom ends (a tap ends both at once).

## Save

`location` (a place id, `Sanbi` in a new game), save version 11 ([save format](../SAVE_FORMAT.md)). A trip under way is `play.journey` (where from and to, the day it set out, the circle reached, slips used and nights slept), and Danger sense is `danger` in the skills, both from save version 30. His Egua is `play.egua` and the way he travels `play.journey.way`, from version 34. The ocean zone picked last at each city is `play.zones`, and a trip's zone `play.trip.water`, from version 46.

## Still open

- **Time:** done for days ([#253](https://github.com/Deovandski/Sinoi-the-fisherman/issues/253): a circle is a day, nights on the road); the time of day within a trip isn't moved yet.
- **Trips, energy and loans** ([#49](https://github.com/Deovandski/Sinoi-the-fisherman/issues/49)): what a trip costs beyond the fare, and running out of pearls on the way.
- **Boats and capacity:** later (Deo, 2026-12-02). Sea lanes may need a boat of your own, or a passage fare.
- **Fishing from the map:** a place's spots open from the panel once more places have spots.
- **Pinch to zoom:** the map is shown at one size for now; dragging is enough at 720 x 360.
- **Final art:** the illustrator's pixel map, with the names drawn by the game (no text baked into art, so it can be translated) — see the [illustrator brief](../art/illustrator-brief.md).
