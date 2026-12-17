# 10 — The main loop

Decisions and plan, Dec 2, 2026 ([issue #55](https://github.com/Deovandski/Sinoi-the-fisherman/issues/55)).

What it covers: how the prototypes (fight box, fishing scene, backpack, world map) stitch into the game's loop: Play, trips, energy, day or night, markets, sleep, and what comes after (gear, places' items, gifts and bonds).

## What Deo asked for

Deovandski (2026-12-02): "the main loop of the game is the user getting better equipment, better fish, more money (balls), and then getting more equipment and doing better." With the prototypes as they stand, stitch the loop together:

- Home has **Play** and **Debug** (the test screens) ([#54](https://github.com/Deovandski/Sinoi-the-fisherman/issues/54)).
- Play opens with a **webcomic intro**: Sinoi asleep and snoring, waking, putting a stick in his mouth, grabbing his rod ([#57](https://github.com/Deovandski/Sinoi-the-fisherman/issues/57)).
- The **world map** comes into view and zooms in to where Sinoi is. A small pop-up above his place offers fishing nearby (shore, lake or ocean, as the place has them) and **day or night** ([#58](https://github.com/Deovandski/Sinoi-the-fisherman/issues/58)).
- A fishing **trip** has **10 energy bars**, shown on the left behind Sinoi. Each catch is sorted into the **backpack**; when the energy runs out, the trip is over ([#59](https://github.com/Deovandski/Sinoi-the-fisherman/issues/59)). Since [#467](https://github.com/Deovandski/Sinoi-the-fisherman/issues/467) it's 8 bars, a timehunk of fishing each, on the Time Keeper (below, "Day or night").
- **Freedom with consequences:** the player can go anywhere and do anything, and pays for it, such as fishing at night in a place known for hard fish.

His answers the same day:

- One bar per fish hooked, caught or lost.
- At the end of a trip, sell the backpack at the place's market, then Sinoi sleeps and the energy refills. "Different markets want different types of fish": each fish has a base price per region, and the price varies from it daily ([#60](https://github.com/Deovandski/Sinoi-the-fisherman/issues/60)).
- A new game starts with 30 pearls; each trip costs 5 pearls. Later that evening: **25 pearls**, given when the player presses Play ([#72](https://github.com/Deovandski/Sinoi-the-fisherman/issues/72)).

## The intro (built, #57)

Four panels come in one after another (tap for the next sooner, Skip to go straight on), then the world map. It plays on the first Play; Debug › Intro replays it.

![The intro in the web build: panel 1 with the snores; panel 2 comes in; all four; then the world map.](img/2026-12-02-intro.png)

## The Play map (built, #58)

From Home (Play, and after the intro) the world map opens on the whole world and zooms in to where Sinoi is (a tap skips the zoom). After a trip, the map opens at the road's framing, drifts to its usual spot and the destination's pop-up zooms up softly ([#299](https://github.com/Deovandski/Sinoi-the-fisherman/issues/299)). From anywhere else (the market, an inn, the Journal, a fishing trip) it opens in place with his pop-up open ([#297](https://github.com/Deovandski/Sinoi-the-fisherman/issues/297); `MapOpening`, `scripts/map/map_opening.gd`). A pop-up above his place offers **Go fishing nearby**: a sliding switch under **Where** for the kinds of water the place has (Shore, Lake, River, Ocean; a place with one says "Shore only"), a **Day | Night** switch under **When** that starts on Day each time the map opens ([#241](https://github.com/Deovandski/Sinoi-the-fisherman/issues/241)), and Go fishing. A switch flips with a tap or a slide of its thumb, and mirrors in right-to-left languages (`scripts/ui/segment_switch.gd`). Tapping another place moves the pop-up there with the way, its circles, what can be fished there and **Travel** (or how many pearls are missing); tapping empty map goes back to Sinoi's place. Places with no water say "Nothing to fish here yet". The top bar has Home, where Sinoi is with his pearls, and the Journal.

Each place lists its fishing in `places.json` (`fishing`: kind + the spot whose background it uses). Only Sanbi, Flatland, Deltacross and Endlessfog have backgrounds of their own; the rest borrow one that looks alike until the illustrator draws theirs.

![The Play map in the web build: zooming in from the whole world; Sanbi's pop-up (Shore or Ocean, Day or Night); and Triangle picked, 17 circles away.](img/2026-12-02-play-map.png)

**Top bar and bottom row** (Deovandski, 2026-12-03, [#186](https://github.com/Deovandski/Sinoi-the-fisherman/issues/186)): top right, a **backpack** button (how many fish are in it, then a backpack icon, like the money) that opens the backpack over the map, then a **level** button (Sinoi's level and rank chevrons that turn gold, with an arrow up, when a skill point is waiting; it opens Sinoi's screen). The chevrons were one of three icons Claude proposed, with a hook badge and a star (Deo: "Chevrons are perfect!"; `HudIcons` in `scripts/ui/hud_icons.gd`). The map sits right under the top bar, and the **season**, the **day** and the **weather** sit side by side in the middle of the space under it: the season and the day open the calendar, and the weather (its icon and name) opens Sinoi's place pop-up, which says what it does to the fishing and, with fish sense, the days ahead. Since [#188](https://github.com/Deovandski/Sinoi-the-fisherman/issues/188) that row is a **footer**: its own dark strip at the bottom that the map stops above and a place's pop-up never covers (a pop-up too tall for the space scrolls), and the weather button names where Sinoi is, "Sanbi | Clear" (Deo: "on the weather button have it say {Name of the city | Clear}"). Today (Deovandski, 2026-12-10, [#490](https://github.com/Deovandski/Sinoi-the-fisherman/issues/490): "can you put \"Winter - Adrian 46\" Into a single button on the left? And have the journal the same button size as the other buttons in the footer?") the footer is one button on the left, the season and the day together, "Winter - Adrian 46" with the season's icon (it opens the calendar; hold it for both explained), and on the right the backpack, the level and the journal, all three the same size (the journal, only an icon, was smaller). The weather button went in #401.

![The map footer: "Winter - Adrian 49" on the left, the backpack, level and journal on the right, the same size.](img/2026-12-10-footer-day.png)

**Panning and the back gesture** ([#196](https://github.com/Deovandski/Sinoi-the-fisherman/issues/196)): on phones, a swipe that starts at the screen's edge is the system's back gesture. Panning the map across, then swiping in again from the edge, used to take Sinoi home. Now a back that comes while the map is being dragged, or within 0.9 s of a drag, does nothing; a back after that closes the pop-up or goes home as before (`MapView.panning()`).

**The place pop-up, as icons** (Deovandski, 2026-12-03, #186): at Sinoi's place the market, the inn (or his home in Sanbi), the Forway embassy and the loan shark are a row of icon buttons rather than named ones ("we are letting the user associate symbol to name"); each screen says its name. The market's icon carries a gold notice when it buys Hash fish (other places still say it in words). The energy moved to the top bar (a bolt and "4/10", by the money), and a gold line headed "Go fishing nearby" separates the places from the fishing.

**The town's rows up top, the fishing's under its heading** (Deovandski, 2026-12-13, [#775](https://github.com/Deovandski/Sinoi-the-fisherman/issues/775): "move all the fishing related chips to under the \"Go fishing nearby\" so that any chips that appear up to is tied to the city itself. Like market, events."): at Sinoi's own place, the weather's and the season's fish chips and the senses' rows now sit under "Go fishing nearby". Up top stay the town's own chips (its market, shiny fish, the White Roundie festival). Other places show their chips as before.

**The Market's menu** (same issue: "Under Market let's add a second menu with buttons"): the Market button opens a menu of its own over the map. **Fishmonger** (fish and trinkets; first called Market, renamed with its own icon, a cleaver over a fish, in [#787](https://github.com/Deovandski/Sinoi-the-fisherman/issues/787): Deovandski, "the only thing within it is selling fish"), **Fishing Store ♥** (rods, reels and tackle; the heart is the merchants' hearts), **Camping** (camps and backpacks: "Move the backpack store items under camps buttons and rename to camping"), **Steen Sellers** and **Eguas** each open the market screen with only their stalls (`markets.json` › `sections`, `Market.section`), and **Tailor** and **Eat** moved here from the pop-up. Back from a section comes back to the menu. After a trip, the market still opens with every stall, so Sinoi can sell and buy before he sleeps. Code: `MarketMenu` (`scripts/ui/market_menu.gd`).

**The fishmonger's stall** ([#822](https://github.com/Deovandski/Sinoi-the-fisherman/issues/822); Deovandski, 2026-12-13: "a 'city view' that will appear above the buttons? Like the animation that appears on Forway. Taylor. I am thinking of a market stall with fishes and someone behind it calling the player in. It will be colored according to the kingdoms colors"). At the top of the Market's menu, at twice the size: a striped awning, fish on ice and a fishmonger in a bandana and apron who cups a hand to his mouth and calls, waving a fish over his head. He wears the town's colours, from the same table as the tailor (`Styles.cloth()`); Forway's awning is grey and black stripes (Deo: "Okay"), since its black doesn't read on the dark screen. Under the stall, his call on a sign like the tailor's (Deo: "Yes"): one of three, the day's (the same in every game). Reduce flashing and motion keeps him still. The sprite is `characters/fishmonger_<region>` (72 x 52, tag `call`), from `tools/mock_art.py`, so the illustrator's version drops in.

## Trips (built, #59)

**Hold to explain** ([#247](https://github.com/Deovandski/Sinoi-the-fisherman/issues/247); Deovandski, 2026-12-04: "Add option to hold on stuff to get an explainer… Everything simple language, straight forward"). Press and hold almost anything for a moment and a dialog says what it is and what to do with it, in a few plain sentences; a quick tap still does what it always did, and a hold never does it. On the map: the loan sharks' card (the shark and the bar above him), the backpack and level buttons, the money, the energy, the season, the date, the weather, every place button, the Where and When switches, Go fishing and Travel. On a trip: the backpack button and the sharks' card. In the market: every stall tab, All fish, the Deal button and every piece. The words live in one place (`scripts/ui/explainers.gd`), the hold in `scripts/ui/explain.gd` (`Explain.attach(control, …)`), the dialog in `scripts/ui/explain_dialog.gd`.

**The market's ? box** (same issue: "a question mark box the user can drag stuff into that explains it… If it is a tackle, rod, it compares with the one we have equipped"): next to "Your backpack". Drag a fish or a piece of gear onto it (or hold the piece) and the dialog shows its stats. A fish: its lore line, quality, size, weight, whether his rod lands it, and today's price and trend here. A rod or reel: side by side with the one Sinoi carries (what it lands, how much easier fights are, head start, room), better in green and worse in red, with its price. Tackle: what his tackle adds up to now and with it. Tapping the ? box says what it's for.

**The trash can, and a yellow ? box** (Deovandski, 2026-12-06, [#374](https://github.com/Deovandski/Sinoi-the-fisherman/issues/374): "allow the user to drag a fish into 'throw away'... a trash can square two spots below the question mark and mark it red. When the user hovers it, the trash can opens. The question mark is yellow, and if the user hovers it with something the question mark grows"). A red square with a trash can sits beside his backpack, two spots under the ? box (it follows the ? box, so it's on the left in Arabic). Drag one of his fish onto it, from his backpack or off the crate, and the fish is gone at once, saved straight away whatever else is on the counter, with the throw-back sound and "Threw away Sanbi". It's for fish no market here wants, like a Hash fish where it's "not wanted". The lid opens while a fish is over it; gear over it gets a red stroke instead, and isn't taken ("Only fish can be thrown away"). The ? is yellow, and grows (1.35x) while something is dragged over it. The can is drawn in code (`TrashBox`, `scripts/ui/trash_box.gd`); the rule is `MarketCounter.throw_away()`.

![The market's trash can: shut; a fish over it (lid open, the ? box grown); after "Threw away Sanbi", with gear over it (a red stroke); in Arabic, on the left under the ? box](img/2026-12-06-market-trash.png)

![Hold to explain: a rod on the counter compared with Sinoi's; a Sanbi's stats and price; the loan sharks' card explained on the map; the Gilded hook in Arabic.](img/2026-12-04-hold-to-explain.png)

**Go fishing: 5 pearls** in the pop-up pays the fee and opens the trip at that place's spot, by day or by night (night tints the scene until the night art exists). Energy bars stand on the left, behind Sinoi. Each bite uses one, caught or lost: the card says "Something's biting!" with the first section's hint, and the fish's name shows only when it's caught. A catch can be **kept**, which opens the backpack to pack it (Done once the hand is empty), or **thrown back**. **Bag** in the top bar opens the backpack between fish. When the bars run out, "Out of energy" sums up the trip and **Sleep** refills them, starts the next day and goes back to the map; the market comes first in #60. **< Map** leaves early: the trip ends, the fee is spent and the energy left stays. With no energy, the pop-up offers Sleep; without 5 pearls, it says so (loans come with #49).

Which fish bite comes from `fish.json`: each fish's `waters` (shore, lake, river, ocean) and `times` (day, night). With four fish: Magatum and Sanbi on shores and the ocean (Magatum by day only), Karkoi and Bagnazu in lakes and rivers. Night adds 0.15 to every fight's difficulty and pays 1.2x (`trips.json`).



**Out of energy, he picks** ([#802](https://github.com/Deovandski/Sinoi-the-fisherman/issues/802); Deovandski, 2026-12-13: "instead of forcing the user to the market or to sleep when Sinoi runs out of energy, We show the Fishmonger, eat, sleep buttons then below it \"Back to X\" with X being the location they are in", and "The buttons needs to have the icons and layout like the city menu ones"). The Out of energy card has the city menu's icon tiles: **Fishmonger** (where the town has a market: its fish section, with the trip still open; Back from it returns to this card, [#812](https://github.com/Deovandski/Sinoi-the-fisherman/issues/812)), **Eat** (where it has a restaurant: over the trip, and the card comes back after) and **Sleep** (home or an inn), with **Back to <town>** under them, to the world map. It used to have one button, To the market or Sleep. Under the tiles, **the snacks in his backpack** (Deovandski: "Yes" to eating one and fishing on, then "Option A. Go for it. Have a carousel system like the travel options so we support multiple options"): a reel like the travel options' (`ReelPicker`), a card per kind (its backpack art, its name, the energy a bite gives as a share of the battery, the bites left), and **Eat and keep fishing**, which puts him back on the line with no new fee. So the trip stays open until he leaves (Fishmonger, Sleep or Back), and a meal at the restaurant that gives energy puts him back on the line too.

**Eat several, then pick; an X to stand by** ([#818](https://github.com/Deovandski/Sinoi-the-fisherman/issues/818); Deovandski, 2026-12-13: "Have a X on top right of the panel. The user can come back to the fishing screen but Sinoi will just stand by as time continue to pass by until they go back to the map", and "Remove \"Eat and keep fishing\" since we are making the change and standardizing these carousal selection. I want to allow players to eat multiple items then take another action"). Eat and keep fishing is gone. A tap on the snack in view eats it (A on a controller, with L1 and R1 turning the reel, like the travel reel, #816), and so does a meal at the restaurant: either way the card stays, retitled **Energy back**, with his energy as a percentage and "Close this card to keep fishing", so he can eat several before picking Fishmonger, Sleep or Back. The card's **X** (B on a controller) puts him back on the line when he has energy. With none, he **stands by**: the fishing screen with no bites, the Time Keeper going on (sunsets, sunrises and the night's dangers, with no energy spent), and an **Out of energy** button in the middle of the fight box to bring the card back. "< Map" leaves as always.
**Energy is a battery** ([#798](https://github.com/Deovandski/Sinoi-the-fisherman/issues/798); Deovandski, 2026-12-13: "Let's standardize the energy. No more bars anywhere but rather a battery indicator with sinoi's face by it both on main world map and during travel mode. On the fight screen it will still be the same battery render but larger. Green when above 40%. Yellow when below 40 20%. Red when below 20%. Flashing red when below 10%"). One piece of code (`Battery`, `scripts/ui/battery.gd`) draws his face and a battery filled by the energy he has left, the bar in use counted by what's left of it: in the world map's top bar and travel mode's top row with the percentage beside it, and over his head on a fishing trip at twice the size. Green from 40%, yellow from 20%, red under 20%, flashing red under 10% (steady with Reduce flashing and motion). The words say percent too ("Wake with 75% energy", "+25% energy", "Each circle of the road drains 6%"), and the Energy skill says how many timehunks a full battery lasts. Underneath, the save still counts bars (one a timehunk of fishing); only how they're shown changed. The bars described in this chapter's older paragraphs are this battery now.

**Itanema at home, as a handheld pet** ([#839](https://github.com/Deovandski/Sinoi-the-fisherman/issues/839); Deovandski: "we push the angle of Itanema 'being fine' is the core of keeping Sinoi fine, I think we can implement a new Tamagotchi dynamic so that Itanema is always visible, in the background"; from the Deovandski site's PixelPet). A little egg-shaped handheld sits at the world map's bottom left (`ItanemaHandheld`), its shell and screen in the fight box look he's chosen, her face on it showing her mood (happy, fine, sad with a tear), blinking now and then; a tap opens her panel (`ItanemaPanel`). Her happiness (0 to 100, `data/itanema.json`) drops a little each morning because she misses him, and her **3 pearls a day** come out of his purse ("Itanema will require 3 pearls a day, everyday, plus gifts"); a day he can't pay costs her more and is **owed**, paid first the next morning (Deo picked both when asked). **Gifts** come from a **toy store** in every market, each with its own stock ("Market will have a new 'toy store' button on all cities"), and go home by **Winga mail**, landing a few days later (at once in Sanbi); a gift about every 20 days keeps her steady ("I am proposing a gift per 20 days"). **Sad, she weighs on him** like his Steen: his fights are harder and he tires faster, more when she's very sad (Deo: both), with a heart card among his warnings and a chip on the fishing screen. **The gifts are the World Lore's toys** (Deo: "claim the lore. Carved fishes from different places. Rag dolls in different clothing."; HusbandOutWorld's Q&A P16): a **carved fish** of each place's own fish (a Sanbi in Sanbi, a Trutawa on the Tolerideme Sea…) for 12 pearls, and a **rag doll** in each place's clothing (fish leather and a bandana in Sanbi, white with embroidery in Freeish…) for 18. A market whose place has neither has no toy store. #729's Home screen in Sanbi is still to come.

![The world map with Itanema's warning card and handheld, her panel with Forway's toy store, and the Toy store tile in Forway's market.](img/2026-12-16-itanema-handheld.png)

**Itanema's handheld waits until Sinoi leaves home** ([#849](https://github.com/Deovandski/Sinoi-the-fisherman/issues/849); Deovandski: "let's have the itanema Tamagotchi "pause" while in Sanbi. As in it does not appear on screen. The cost is still there, And it will appear on screen if her happiness is too low … This way we introduce mechanics over time rather than everything at once"). In Sanbi the handheld is hidden, but her 3 pearls a day and her happiness keep running, and it comes out there when she's sad or very sad (the same stages that give the heart card). The first time Sinoi is away from Sanbi, the map dims around the handheld and a card over it, its arrow pointing down at it, says **"Take care of Itanema on the go!"** (his words), with an OK; it shows once per game (`play.itanema.intro`). The card is `PointerTip`, a pop-up that points at a thing on the screen, ready for the next mechanic brought in this way.

![Left: the first time away from Sanbi, the pop-up points at Itanema's handheld. Right: in Sanbi the handheld shows only when she's sad.](img/2026-12-16-itanema-on-the-go.png)

**Home in Sanbi** ([#729](https://github.com/Deovandski/Sinoi-the-fisherman/issues/729); Deovandski: "a "home" button in Sanbi. The user will Now have a new screen with Itanema up top playing with a doll. Then there's going to be the options to give a gift to Itanema (which can be something that Sinoi has in the backpack, and we're also going to add additional options on the markets throughout the kingdoms for Sinoi to buy for her) and Sleep option as well"). In Sanbi the place pop-up's **Home** button (it was "Sleep at home") opens Home (`HomePanel`): Itanema on the floor playing with a rag doll (`home/itanema_play`, two frames, still with Reduce flashing and motion), how she is, **Give a gift**, the **Toy store** and **Sleep**. The markets' gifts are #839's toy stores; each toy can now be **bought and carried** as well as sent by Winga, a backpack piece of its own (`junk_toy_<gift>`, made from `itanema.json`, never on the line, never sold). Given at home it's hers at once, with **5 more happiness** than the same toy by Winga (Deo picked "Toys, plus a bonus"; `in_person` in `itanema.json`).

![Sanbi's Home button; Home with two toys carried; after giving the Tolerideme rag doll.](img/2026-12-16-home.png)

**Sinoi's battery holds white fire** ([#836](https://github.com/Deovandski/Sinoi-the-fisherman/issues/836); Deovandski: "Let's have a white flame inside the battery that drains … so that Sinoi's battery is not visually close to the standard battery notification", then "a liquid white flame that empties from top to bottom instead of right to left. You can see descriptions of the flame on Vol 1 Prologue, Chapter 1", and, picking the upright one of two drafts, "Can you add cyan glimmer on the edge of the flame for extra flare?"). His battery stands up, its nub on top, and holds the soul fire of Vol 1 ("harmless white fire", a "flaming white ooze"): white ooze whose level sinks from the top as he tires, flames licking off its surface (three high when rested, two when tired, one near empty; they flicker a few times a second, and stand still with Reduce flashing and motion), a cyan glimmer along its edge, a wisp of smoke when it's out. Its outline warns instead of the fill: silver, yellow under 40%, red under 20%, flashing under 10%. The device's battery at the map's top right stays the plain one lying down. The map's card keeps its width (the warning chips') and grows to 22 pixels tall, and so do the chips under it (Deovandski, picking B of two renders: "use B for the card stacks"). The inn's buff fills its taller card (option 2 of three drafts): the bowl, three pips under it lit for the inn (Well fed, Well rested, Pampered), and what it gives as small icons on the right (a star for XP, an eye for fish sense, a coin for market prices).

**Sinoi's cards are a group** (#836; Deovandski: "make sinoi warnings a group of its own where the user can select with LB/RB and press A to view a popup that gives more details of each info. On the dialog a carousel style the user can navigate will select the warnings, and below it there will be more info, and below it any actionable buttons"). On the world map, L1/R1 go round three tabs, world, place and Sinoi; on the Sinoi tab the d-pad moves down his battery and warning cards, and A (or a tap on a card, for touch) opens **his panel** (`SinoiPanel`): a carousel of the cards, what the one in view means under it, and under that what he can do about it here: Sleep for his battery and for staying up (and Eat where a restaurant stands), the Market for his Steen, the Embassy for what he stored with Forway. **Every carousel turns on L2/R2** now (#836: "All carousels will now be shifted left/right with LT/RT instead of LB/RB"): the travel reel, the out-of-energy snacks and his panel; the map's travel reel takes them only on the place tab ("once the user presses A to Open a place or uses LB/RB to highlight the Place menu items").

![Drafts for the white fire battery: C lying down, D standing up (picked), at seven levels.](img/2026-12-13-battery-liquid-flame.png)

**The map's two batteries** ([#804](https://github.com/Deovandski/Sinoi-the-fisherman/issues/804)): "On the world map, the top right battery icon will now be the actual battery of the device the user has, so remove the sinoi icon from there", "Instead add the same sinoi + battery icon from the fight screen to the top left of the map. Have an yellow border on it to standardize", and "on the world map debug screen, show all sinoi and warnings on screen of the world map". So the map's top left has Sinoi's battery as a card, twice the size in a yellow frame, the same card that floats over his head on a trip, with his status beside it; the top bar shows the device's own battery (`DeviceBattery`: Android's BatteryManager, the browser's Battery Status API, Linux's power supply), hidden where the device doesn't say; and Debug › World map shows every card at once (Sinoi's card nearly empty, his status with every chip, the sharks' and Forway's cards) from a ready-made save built in code, with a Warnings button to hide them.

**The map's corners** ([#808](https://github.com/Deovandski/Sinoi-the-fisherman/issues/808); Deovandski, 2026-12-13: "For the loan warnings have it be on the edge touching the header and be stacked horizontally", "have Sinoi warnings all be the same size and stacked vertically on the top left right below the header", then "have the battery match the size of the other warnings", and "On the world map debug screen move the map and warnings buttons to the footer"). Top right: the sharks' card and Forway's touch the top bar, side by side from the edge (the sharks' first). Top left: Sinoi's battery card and his warning chips are one size (31 x 15, the battery at its 1x size, `Battery.card_size(1)`), stacked under the top bar, battery first (`SinoiStatus.column`); each bad chip's frame flips red and orange itself. The fight screen keeps its card twice that size, and his status there stays a row. Debug › World map's Plain map and Warnings buttons sit in its footer.

**Watch the float** ([#674](https://github.com/Deovandski/Sinoi-the-fisherman/issues/674); Deovandski, 2026-12-12: "a bobber on the water appears, and if a fish bits the user has to press A, click or touch the bobber to start fishing. Give the user 4 seconds to take action or the fish slips away"). While he waits for a bite, the fight box shows his float (the skin he has on) bobbing on the water, drawn through the box's look. Now and then it dips on a nibble, with no prompt; a tap on a nibble is the Hooking skill's (above). When something bites, the float goes under with a splash, "Bite!", and a ring drains over **4 seconds** (6 with Generous timing, longer with Game speed). A, a click or a touch near the float hooks it, and the fight starts; within a second it's a **Quick hook!**, +5% on the meter (Deovandski: "Yes!"). When the ring runs out, "It slipped away": the miss costs energy (Hooking), and he waits again. The clock runs all the while. Hold to play hooks by itself. It's part of the trip, not a fish game, so it has no game light. `scripts/fight/bite_watch.gd`, the numbers in `trips.json` › `clock` › `bite_watch`.

![Watch the float: a nibble tapped ("It's curious…"), a bite with its ring draining, and a bite that slipped away.](img/2026-12-12-watch-the-float.png)

![A trip: night picked on the map, the night-tinted dock with the energy bars, the first bite; then a catch, the backpack to pack it, and out of energy.](img/2026-12-02-trip.png)

### Junk, treasure and the net (built, [#349](https://github.com/Deovandski/Sinoi-the-fisherman/issues/349))

Deovandski (2026-12-06, from watching his dad play the prototype): "add the option for 'catching' vines, trash, boots, or a half-eaten fish sometimes too (more of an ocean thing). See other things from the world lore that can become thrash." And: "Also add a net option. Will be same minigames, but it's a way to catch more fish, but usually less quality, more at the same time and more thrash too. In a way making the user play more of the 'backpack minigame' rather than the fishing game." His answers on the issue settled the rest.

- **Junk on the line.** Sometimes a bite isn't a fish: 12% in the ocean, 8% on the shore, 7% in rivers, 6% in lakes (`junk.json` › `chance`). It's still the game: one easy section of a mini-game (Deo: "you don't know it's junk until it's landed"). Landed, it says "Junk: Old Boot" with its line of lore and what it's worth, and he keeps it or tosses it.
- **From the World Lore.** Every item was written into the World Lore first (Deovandski/HusbandOutWorld#226, Natural and Crafted Resources › Junk & Treasure): an old boot, a half-eaten fish (ocean and shore), a rubbery vine, a Rakuja vine (cold waters, mostly winter), a spent nari stone, an empty nari gel vial, Sweetlake Bottled Water, a soggy *Forway and You*, a Winga writing feather and white coral (near Cruroland).
- **Treasure**, a tenth of what comes up (Deo: "trinkets treasure like pearl, gold, iron rings, and jewelry, and a rare find of a leather bag of balls in with money inside"; he picked both readings): a loose pearl, a gold nugget, iron, gold and pearl rings, jewelry, and the rare leather bag, whose balls go straight into his purse.
- **The backpack decides.** Junk takes room like a fish. Worth something, it sells at any market at its worth (no daily swing); worth nothing, "Nobody buys that: toss it". The trash can and the pack's Throw back take it.
- **Stone buyers** (Deo, 2026-12-10: the kingdoms' capitals; the lore: spent stones are sold in bulk to be melted into glass): Forway, Sanbi, Tolerideme, Freeish and Gandew pay 4 times a spent nari stone's worth, and the market says "stone buyers here".
- **Junk bounties** (Deo: "an embassy or market pays for cleaning up junk"): every embassy has "Clean up the waters" and pays 2 pearls a piece of junk (not treasure), up to 3 a day each. Forway takes its share while he owes it.
- **End Lake** (Deo: "YES! Add it!"), Forway's sewage lake (World Lore: City › Forway › End Lake). Forway's pop-up now has two waters, the coast and End Lake, fished from the bank. 90% of what bites there is junk, with a little more treasure (15%). Until it has art, it borrows Deltacross's banks, tinted a murky green (`spots.json` `tint`).
- **The net** (gear, on the tackle stall): one per ball, pearl to sapphire, like the rods. With one in the backpack, a trip from a boat gets a Rod / Net switch (Deo: boats only). With the net out:
  - the bite is the same fight, but only light and medium fish bite, never a Hash fish or a legend (Deo);
  - winning it hauls 2 to 5 catches at once (more with a better net), "Hauled in 3 catches!". He keeps them all, and the pack opens with them in the hand: the backpack game Deo asked for. Or he throws them all back;
  - net fish roll lower quality, and the net brings up more junk (both less so with a better net);
  - energy drains twice as fast while the net is out (Deo: two energy bars a cast; on 2026-12-10, since energy follows the Time Keeper, twice as fast);
  - only the fish fought for gives XP. The rest count in the journal and the achievements.
- **New line junk** ([#749](https://github.com/Deovandski/Sinoi-the-fisherman/issues/749); HusbandOutWorld Q&A P15, Natural and Crafted Resources › Junk & Treasure): a **Cocona Shell** (the Drink Floaters' cups, downstream of Deltacross), a **Loose Fost Stone** (the riverbed between Waterfall and Sanbi, 6 to 12), **River Glass** (the Cruro swamp channels, 4 to 8), a **Soggy Bread Plate** (near the towns' docks, worthless but cleaner water) and **Someone's Picker** (anywhere). They have `junk_` ids of their own: the Roundies' Cocona Shell trinket and the Cruros' Fost Stone and River Glass treasures stay things to trade.
- **The Send Away Collar** (Deo, Q6: "add it"; the lore: "it can't be sold: a fisher who hooks one lets it go back to the sea, out of respect"): rare, only on Sanbi's ocean. When it comes up, the only button is **Let it go**, and a net lets it go too (`release` in `junk.json`).
- Crafting with junk came next (Deo: "Crafting System with its own minigames for variety. Can be done at anytime and cost energy"): see below. Not yet: End Lake's own art.
- Numbers in `junk.json` and `gear.json` › `nets`; the code is `Junk` (`scripts/fight/junk.gd`) and the trip screen. Save version 49: junk pieces in the backpack.

![End Lake, then a gold ring on the line; from a boat with a net: the Rod / Net switch, "Hauled in 3 catches!", and the pack with the haul in the hand.](img/2026-12-10-junk-and-net.png)

### Hash finds and Forway's scientist (built, [#721](https://github.com/Deovandski/Sinoi-the-fisherman/issues/721))

Deovandski on [#691](https://github.com/Deovandski/Sinoi-the-fisherman/issues/691) (2026-12-13): the Hash finds are "a good start. It tracks to the lore"; a bounty on the pieces "If there is a bounty, then sure"; and "just like the embassy/tailor tab, let's create a scientist tab. Forway will have it and it will be basically bounties for random fish, but given by a scientist in Forway. Pull a look-alike from world lore for the UX proposal. Prices are 3x market if you bring the specific combo of fish the scientist wants." His later answers: "Go with Luny lookalike. Closed on Forrday? Yes. … Have it be monthly/seasonal so there is enough time to go back around. Should he ask for the Hash pieces too? Yes. XP for handing one over? Yes." The finds are in the World Lore's Q&A ([HusbandOutWorld#245](https://github.com/Deovandski/HusbandOutWorld/pull/245)).

- **Hash finds on the line.** On Hash water some of the junk is a Hash find instead: 30% of it on band-1 water, 20% on band 2, 8% on band 3, none further out (`junk.json` › `rules.hash.share`). Four Hash plants that grow by the water (a Hash Rakuja vine, mostly in winter like the Rakuja; a Hash Cocona by the sea; a Hash Lakata cap by lakes and rivers; a Hash Steen stick), three pieces of drowned Hash creatures (a Wooly tuft, a Winga feather, an Egua hoof) and, at Flatland's lake only, a Kumurso's glow.
- **Unfit, so no market buys them** (the lore: Hash flora is unfit to eat). They take room in the backpack like any find; only the scientist buys them (`"market": false`).
- **Proof for a Hash bounty.** The three pieces are proof: any embassy pays 15 for one, two a day at each embassy (the embassy's Bounties, next to the cleanup bounty).
- **The scientist** sits in Forway, a Luny look-alike (not Luny) in Forway's black, holding up a vial that glows green, then blue. Her tile is in Forway's pop-up beside the Embassy and the Tailor; she's closed on Forrday.
- **Monthly requests:** three a month, the same in every game (seeded by the month and Forway). One is a pair of fish in season, one a Hash fish with its plain kind, one a pair of Hash finds. Sinoi brings all of one at once and she pays three times Forway's market for it (a find no market buys counts at its own worth), through Forway's and the sharks' cut like any sale, and he gets XP for each piece. A request done is done for the month.
- **No quality asked for:** a request takes the fish at any quality (Deovandski, 2026-12-13: "No. Otherwise too specific.").
- Rules: `Science` (`scripts/map/science.gd`), `data/scientist.json`, `ScientistPanel`; the finds in `junk.json` and `Junk`. Save version 61: `play.science`. Tests: `test_scientist.gd`.

### Crafting (built, [#351](https://github.com/Deovandski/Sinoi-the-fisherman/issues/351))

Research by Deovandski and Claude. Claude proposed recipes from each junk item's *Usage* line in the World Lore, and three places to craft; Deo picked the recipes and the rules (2026-12-11).

- **Where** (Deo: "while traveling, home (inn, campfire, home, in a city, or on boat travelling) so not from backpack"): ~~a **Craft** card on the inn screen~~ (gone in [#646](https://github.com/Deovandski/Sinoi-the-fisherman/issues/646); Deovandski: "Under City > Sleep menu, remove the craft from it since we now have a dedicated craft menu on the city"), a **Craft** tile in a city's place pop-up on the map (Sanbi is home; Deo asked for Sleep and Craft on a row of their own, always, under Market, Embassy and Loans), a **Craft** tile on the **Night falls** card wherever a fire is among the nights (it was "Craft something" on a second "By the fire" card; Deovandski, 2026-12-13, [#783](https://github.com/Deovandski/Sinoi-the-fisherman/issues/783): "Remove the craft option under campfire and just have it on the Night Falls screen. One less clicking"; after crafting, the card asks again), and a **Craft** button on the journey screen, on deck at sea and by the fire on land (land since #783, when nights without an inn began picking themselves). Each opens the craft bench (`CraftPanel`): every recipe he knows, what it takes (and how many he holds), what it does, its craft game, and a Craft button.
- **What it costs:** one energy bar, and the Time Keeper moves on a timehunk, the same as fishing. No energy, no crafting.
- **A failed craft loses its materials** (Deo: "lose them"). They leave the backpack before the game starts.
- **The score sets the quality:** the share of the craft game's clock still left when the meter fills (half or more: Prime; 30%: Great; 15%: Fine; else Normal), and the quality sets the worth, from the bottom of the item's range at Normal to the top at Prime.
- **Every recipe shows, and the bench always opens** (Deo: "allow the user to go into craft but just disable the stuff Sinoi doesn't know (and give a small reason as to why it is disabled)"). A recipe is known once Sinoi has held each of its materials (`play.craft_seen`); until then it's greyed out with "Not known yet: Sinoi has never held …". A known one he can't make now says what's missing, or that he has no energy left. "Craft something" is on every fire's card.

| Recipe | Made from | What it does | From the lore | Craft game (engine) |
| --- | --- | --- | --- | --- |
| Braided Rope | 2 Rubbery Vine | Sells for 4 to 6 (the lore: ~5), against 1 to 2 a vine | Rubbery vine: "Used as rope" | Braid the Rope (Tap Tempo) |
| White Ink | White Coral + an Empty Nari Gel Vial | Sells for 8 to 12 (the lore: ~10 a bottle) | Inks/Dyes: white ink from Cruroland coral, about 10 pearls; the vial "for the glass" | Grind the Coral (Reel Spin) |
| Cut Bait | Half-eaten Fish | Carried (~1). On a trip it goes on the hook by itself: the next 3 bites come after half the wait | "Scraps or bait" | Cut the Bait (Weed Cut) |
| Pearl Ring | Iron Ring + Loose Pearl | The Pearl Ring treasure, 40 to 80 | Jewelry: "Sold to jewelers" | Set the Pearl (Harpoon Swing) |
| Cut Bait ([#750](https://github.com/Deovandski/Sinoi-the-fisherman/issues/750)) | Sabala Bait | The same Cut Bait | Cut Bait: "Or cut from Sabala bait" | Cut the Bait (Weed Cut) |
| Luchuka Tooth Hook (#750) | 2 Luchuka Teeth + Braided Rope | Carried (8 to 12). On a trip it goes on the line by itself: the next 3 fights start 2% further along (2.5% if Prime), under the cheapest reel's 3% | "A sharper fish hook" | Tie the Hook (Knot Tying) |
| Nutaranha Line (#750) | 2 Nutaranha Slime | Carried (12 to 18). The first fish that gets away on a trip is fought again, once ("The Nutaranha Line holds! Once more!"); not when he's too tired | "Fishing line that rarely snaps" | Draw the Line (Ice Jig) |
| Hotasol Lantern (#750) | Hotasol Glow + an Empty Nari Gel Vial or a Cocona Shell | Carried (10 to 15). Lit once it's night: night bites come at 0.8 of the wait for the rest of the trip (not on top of a Night-Sight Gel) | "Light for fishing at night", without oil or flame | Fill the Lantern (Coral Spiral) |
| Fost Lamp (#750) | Loose Fost Stone + River Glass + Greenbread Core or Nykuma Mane | Carried (18 to 22), never used up. For 30 days after it's made, half the beasts on any road keep away (Wozens, Blue Wozens, Bagarisa, the Walking Skin, the Crocus; Deo: "Fost lamp keeps beasts away anywhere") | Household › Fost Lamp; Fost Stone; P17: lit with salt water, ocean water the quick way | Set the Stone (Twin Drift) |
| Black Ink ([#757](https://github.com/Deovandski/Sinoi-the-fisherman/issues/757)) | Bozumola Ink + an Empty Nari Gel Vial | Sells for 5 to 8 (the lore: ~5 a bottle) | Crafted from Junk › Black Ink | Grind the Coral (Reel Spin) |
| Karkoi Scale Buttons (#757) | 3 Karkoi Scales | Sells for 10 to 14 (~12) | "Buttons and trinkets, sold to tailors" | Sort the Scales (Scale Colours) |
| Rusiara Whistle (#757) | Rusiara Bladder | Sells for 8 to 12 (~10) | "A musical whistle" | Carve the Whistle (Shadow Taps) |
| Botoruka Love Charm (#757) | 2 Botoruka Frills + Braided Rope | Sells for 10 to 15 (~12), twice that in Deltacross | "Worth the most in Deltacross" | Tie the Charm (Spinning Snag) |
| Bagarisa Fur Toothbrush (#757) | 2 Bagarisa Fur + Someone's Picker (the wood) | Sells for 10 to 12 (~12) | Household › Bathroom: Bagarisa/Wood | Bind the Brush (Tap Tempo) |
| ~~Rakuja Gel~~ | ~~Rakuja Vine~~ | Moved to the Nari Gel shops in [#755](https://github.com/Deovandski/Sinoi-the-fisherman/issues/755) (below) | | ~~Squeeze the Vine (Cast Length)~~, retired |

- **Rakuja Gel** was Claude's proposal for Deo's "propose a recipe"; he picked it. The lore's other use, the gel that kills Wood People, waits for a Wood People road event.
- **Nari gels come from a Nari Gel shop** ([#755](https://github.com/Deovandski/Sinoi-the-fisherman/issues/755); Deovandski: "Let's make it so he cannot craft Nari gels, but he can bring these items for a Nari Gel Shop to get them to craft it for him at a cheaper price than just buying the gel. House we're going to add Nari Gel shop on all kingdoms and Forway", and "yes for Rakuja Gel as well"; the World Lore's Science - Nari Gels › Nari Gel shops, HusbandOutWorld Q&A P15). Sanbi, Freeish, Tolerideme, Forway (and Gandew, where he never goes) have one, a **Nari gels** tile in the market's menu (`GelShop`, `GelShopPanel`, `data/gel_shop.json`). Each gel sells at full price, or for 40% when he brings its ingredient; it goes in the backpack and on by itself on a trip, like Cut Bait. **Rakuja Gel** (20, or 8 with a Rakuja Vine) left the craft bench, and its craft game, Squeeze the Vine, was retired. The **Night-Sight Gel** (35, or 14 with a Zanfuku; Fauna › Zanfuku Eyes: "Dried and ground for night-sight nari gels") goes on once it's night: night bites come after 80% of the usual wait until the trip ends, smaller than gear's help (Deo, Q5). Until cleaning the catch ([#745](https://github.com/Deovandski/Sinoi-the-fisherman/issues/745)) gives Zanfuku eyes as a part, the shop takes a whole Zanfuku. Hotasol glow is a gel ingredient in the lore too, but no gel made from it is named yet, so the shop doesn't take it.

  ![Sanbi's market menu with the Nari gels tile, and the Nari Gel shop with a Zanfuku in the backpack.](img/2026-12-16-gel-shop.png)
- **Made items** are junk pieces of their own kind, `crafted` (`junk.json`): they never come up on the line, sell at any market at their worth, and the embassy's junk bounty doesn't take them. Their World Lore entries are Natural and Crafted Resources › Crafted from Junk (Deovandski/HusbandOutWorld#238, Q&A P14, approved by Deo): Braided Rope ~5 Pearls, Cut Bait ~1, Rakuja Gel ~8, White Ink ~10 a bottle, a hand-set line on the Pearl Ring (~60), and Professions › Fisherman ("makes do with what the water gives"). The crosscheck ([#508](https://github.com/Deovandski/Sinoi-the-fisherman/issues/508)) centred the made items' worth on those prices and took their lines from the entries. Cut Bait and Rakuja Gel then became things he carries and can sell, at the lore's prices (Deo: "Do the followup"): on a trip, a cut bait goes on the hook whenever none is on it, and a Rakuja gel on the reel when it snows, each with a card saying so (`Crafting.use_carried`).
- **Never at a loss** ([#757](https://github.com/Deovandski/Sinoi-the-fisherman/issues/757)): a made item is worth at least what went into it, plus 5% (Normal) to 20% (Prime), or its own range if that's more (`worth_over`). Parts take their worth from the fish they're cut from, so ink from a 200-pearl Bozumola makes black ink worth well over its usual 5 to 8.
- **Craft games** are a third family, next to fish games and land games ([13](13-land-games.md)).
- **Clean the Catch** ([#745](https://github.com/Deovandski/Sinoi-the-fisherman/issues/745); Deo, 2026-12-13: "I agree with all of it."): a card on the craft bench, above the recipes, with a button for each kind of fish (and quality) he holds that has parts. It costs a bar and a timehunk like any craft, and its game is **Clean the Catch** on Depth Lane ("Follow the spine."). Won, the fish becomes **Fish Meal** plus its parts; failed, the fish is lost.
  - **Parts** are the World Lore's (Fauna.md, Q&A P13 and P15), a new junk kind `part`: Fish Oil (Sanbi, Fihi, Ptaina), Sanbi, Karkoi and Ambiru Scales, Sabala Bait (Sabala, Dock Sanbi), Luchuka and Piraspa Teeth, Nutaranha Slime, Hotasol Glow, Bozumola Ink, Topiela Skin, Nykuma Mane, Rusiara Bladder, Botoruka Frills, Tarukapa Dish, Piratu Tongue, Zanfuku Eyes, Magatum Belly and Tainhamu Roe. 21 fish have parts (`fish.json` › `parts`); the rest, and every Hash fish, can't be cleaned *(Claude's call: Fish Meal alone would only lose him money)*.
  - **How many:** one part at Normal, one or two at Fine and Great, two at Prime. A fish with two parts gives the first, then the second (a Prime Sanbi: scales and oil).
  - **Worth:** the pieces are worth 1.1 times the whole fish between them, so cleaning is a choice, not a must (Fish Meal 0 or 1, the rest split by each part's usual worth). Sanbi pays half again for Sanbi Scales and Magatum Belly; Gandew and Tolerideme buy Fish Meal at 3 times its worth (the lore: Sanbi exports it to them for farming).
  - **Tainhamu's pouch:** a Prime Tainhamu's second piece is a pouch find (Fauna › Tainhamu: "lost rings, Pearls and somebody's false teeth"): **Somebody's False Teeth**, an Iron Ring, a Loose Pearl or, rarely, a Gold Ring, worth its own roll.
  - The same in every game: seeded by the day, the place, the fish, its size and quality. Parts never come up on the line, and the embassies' junk bounty doesn't take them. A cleaning counts as a craft for the achievements, not as a recipe.
  - Parts as recipe materials (buttons, hooks, charms) come next ([#750](https://github.com/Deovandski/Sinoi-the-fisherman/issues/750)).

- Numbers in `crafting.json` (Claude's first guess, to tune by playing); the code is `Crafting` (`scripts/map/crafting.gd`) and `CraftPanel` (`scripts/ui/craft_panel.gd`). Save version 52: `play.craft_seen` and `play.crafted`.

![Crafting: the Craft tile in Sanbi's pop-up, the craft bench, a Prime Braided Rope made, the inn's Craft card, and "Craft something" by the fire.](img/2026-12-11-crafting.png)

![The craft bench in Sanbi: the Clean the Catch card with a button for each fish, after cleaning a Magatum into Fish Meal and its belly.](img/2026-12-16-clean-the-catch.png)

### Shiny fish from Fost Run (built, [#360](https://github.com/Deovandski/Sinoi-the-fisherman/issues/360))

Deovandski (2026-12-06, World Lore Q&A › World Map W4): "there is no Hash fish there at all. Also have fish there develop a shiner version of themselves. Sinoi game will need to account for. It's just a shinier texture but does not affect texture or meat. Some merchants and people like it more purely for the looks." The World Lore has it in Land.md › Water Regions.

- **1 in 4** fish caught in Fost Run (Waterfall's river) is the shiny version (Deovandski, 2026-12-10; `waters.json` › `shiny`). Nowhere else.
- **The same fish** in everything but its look: size, pearls, weight, backpack room and fight. A young one can be shiny too. Its piece is `<item>_shiny`, named "Shiny Sabala".
- **The look is drawn in code,** like a legend's crown: every colour a third of the way to white (the dark outline stays), and a small sparkle at its top left. So the illustrator's fish get it too.
- **Some markets pay more** (Deovandski picked "some markets pay more" over every market or none, then named them on 2026-12-10): Forway and Gandew pay double, Freeish 1.5 times (`markets.json` › `shiny`). Elsewhere it sells like any other.
- **Cruros dislike them** (Deovandski, 2026-12-10: "Cruro dislike the shiny fish, preferring hash"): at Cruro's barter a shiny fish counts a quarter of a plain one, less than a Hash one's half, so it goes last when he pays (`barter.json` › `shiny_counts`).
- **Where it shows:** the catch card ("A shiny one!"), the market's line for it ("+100% here for its looks"), its pop-up, a chip on the place rows of Waterfall (where they bite), the three markets (gold ▲) and Cruro (orange ▼), and the journal's count of shiny ones per fish.
- Save version 51: `shiny` in a catch, its piece's data and the journal.

![Plain and shiny Sabala and Karkoi; Waterfall's pop-up with the shiny chip; its inns (no sapphire); the journal's shiny count](img/2026-12-10-shiny-fish.png)

## The loop

```
Play ─► intro (first time) ─► map, at Sinoi's place
            ▲                    │  pop-up: fish here (shore / lake / ocean), Day or Night, or travel (5 pearls a circle)
            │                    ▼
          sleep ◄── market ◄── trip: 5 pearls, 8 energy, one bar per timehunk fished (#467),
     (energy back,  (sell the     catches packed into the backpack (throw back what won't fit)
      next day)     backpack)
            │
            └─► spend pearls on gear (#45): harder fish, better places, more pearls
```

- **Trip.** Pick a spot at the place Sinoi is in, pay 5 pearls, fish. The Time Keeper runs while he waits for a bite and plays the fight box, and every timehunk of that (40 seconds) uses one of 8 energy bars ([#467](https://github.com/Deovandski/Sinoi-the-fisherman/issues/467); it was one of 10 per fish hooked). A catch goes into the backpack, where the player packs it (Dredge-style, [chapter 08](08-backpack.md)) or throws it back. When the bars are gone, the trip ends.
- **Market.** The backpack is sold at the place's market, or kept for a better one. Prices differ by place and change every game day (below).
- **Sleep.** Sinoi sleeps, the energy refills to 8, and a new game day starts at sunrise (Sunnalow). The clock moves only by playing (CLAUDE.md, hard rules); no real-time waiting.
- **Money.** Start 25 pearls, a trip 5, travel 5 a circle ([chapter 09](09-world-map.md)). Running out leads to loans and the loan sharks ([#49](https://github.com/Deovandski/Sinoi-the-fisherman/issues/49)).
- **No freshness.** Fish don't spoil (Deovandski, 2026-12-02): packing the backpack is enough to manage.

### The same rolls in every game: redoing the past (decided, [#636](https://github.com/Deovandski/Sinoi-the-fisherman/issues/636))

Deovandski, 2026-12-12: "Let's solidify the concept of same rolls in every game. Gives an interesting concept of 'redoing the past' rather than starting fresh."

The world's rolls had come from the day and the place since the markets (#60) and the weather (#145), so a reload couldn't change them and Fish sense and Danger sense could see ahead. This makes it a rule: **the world is the same in every game, and only Sinoi's choices change.** A new game after a game over isn't a new world but the same Vraki of 1015 A.G., lived again with what the player has learned.

- **Rolled from the day and the place**, never from a game's own seed or the real clock: the weather, market prices, barter, the road's events and omens, the road inns, merchants, Eguas, Roundies, Forway's bounties, the sharks' answers to a plea, and (since #636) the sharks' nightly roll (`Loans.night_dice()`). Two games that owe the same on the same night get the same answer; owing less lowers the chance the dice have to beat.
- **Live, from play:** what happens on the line (which fish bites, its size and quality, a shiny one), the fights, Sinoi's mumbles and the scenery.
- A new world roll is seeded the same way: a `RandomNumberGenerator` whose seed is a hash of what it's for, the day and the place (`hash("weather|%d|%s" % [day, climate])`), plus anything the player chose that should count (how many times he's asked).

## Sinoi's XP and skills (built, #82)

Deovandski (2026-12-03): every fish caught is XP (a Hash fish counts double). Level 1 takes 5 fish, then each level takes 5 more (10, 15, 20, 25, 30, 35), and 35 a level after that. Each level gives one skill point (`data/skills.json`):

- **Energy:** +1 bar a point (up to 10 more).
- **Bartering:** markets pay 5% more and loan rates are 1% lower a point (never under 1%).
- **Fish sense:** each point gives a sense for one more fish (Karkoi, Bagnazu, Magatum, Sanbi, the Dock Sanbi, Sabala, Fihi, Ptaina, then the Hash variants; up to 15 points, five fish a point since #484 and #708): where and when it bites. From the first point it also senses whether the school biting at a place is **mostly young, mixed or mostly adult**, by day and at night (Deovandski, 2026-12-04, #45: "that will vary per day and per night. That way we add more reason for the sense skill"): after the badges in a place's pop-up, and before the badges while fishing. It shows under a place's pop-up on the Play map (Day and Night rows of fish badges), in the Journal ("Fish sense: Lake, day and night, only at Flatland"), and top right while fishing (badges of what Sinoi senses can bite there now).
  - **Hash fish here** (#254): from the first point, a place's night row also has a Hash fish chip, from the Hash band of its waters in the World Lore's water regions (`game/data/waters.json`, the commonest where a place has two): ▲ red in band 1 (most), ▲ orange in band 2, a dot in 3, ▼ in 4 and 5 (rarest), ✕ where none lives (Fost Run, kept clean by its Fost stone). Hold it for the sentence.

- **Hooking** ([#674](https://github.com/Deovandski/Sinoi-the-fisherman/issues/674); Deovandski, 2026-12-12: "allowing Sinoi to go from scaring fish if he clicks on the bobber to making it faster for fish to hit", and "Every lost hook costs a energy bar but it becomes nothing as user levels up the new skill"): up to 4 points. A tap on a nibble while he watches his float (see "Watch the float" under Trips): at 0 points it scares the fish (the bite comes 2 s later), at 1 it does nothing, from 2 it brings the bite sooner (1, 1.5, then 2 s; never closer than a second), like Stardew Valley's tackle that brings bites sooner. A missed bite costs 1, ¾, ½, ¼ of an energy bar, then nothing.

The map's top bar shows Sinoi's level (with "!" when a point is waiting) and opens the Sinoi screen: level, XP bar, points and the three skills; the Journal opens from there.

![The Sinoi screen at level 4; Flatland's pop-up with fish sense by day and night; a night trip on Lukewarm Lake with the sense badges top right.](img/2026-12-03-skills.png)

## Money on screen (built, #73)

Deovandski (2026-12-02): no ball names in the UI; every amount shows the balls themselves, like 30 (pearl) 2 (amethyst), and tapping it tells the names and the exchange rates. One piece does it everywhere (`scripts/ui/money.gd`): the home screen, the Play map, fares, the trip fee, catches, the market, the Journal and the test screens. An amount is split into balls biggest first (1 sapphire = 10 aquamarines, 1 aquamarine = 10 amethysts, 1 amethyst = 50 pearls, `data/balls.json`). Tapping an amount that isn't on a button opens the money panel: the balls it's made of, by name, the total in pearls and the exchange rates.

The icons (9 px with text, 16 px in the panel) come from the series' own ball art (Pearl, Amethyst, Aquamarine and Sapphire in HusbandOutWorld's Natural and Crafted Resources): shrunk to 9 px the gold swirl drowns the gem and the four look alike, so `tools/ball_icons.py` reads each ball's colours from the series art and draws it as pixel art, a gem-coloured ball in a gold swirl.

![Money as balls: the home screen, the Play map's status, the money panel (names and rates), and the market's prices and Sell button.](img/2026-12-02-money.png)

## Sound (built, #74)

Placeholder chiptune sound, made by `tools/sound_gen.py` (square, triangle and noise voices, fixed seeds, so a rerun writes the same files) until a composer's tracks and real recordings replace it (same names in `game/assets/music/` and `game/assets/sfx/`).

- **Music** (loops, 15–25 s each, faded from one to the next): `title` (home, Debug), `map` (the Play map), `fishing_day` and `fishing_night` (trips), `market`. These placeholders are gone: the music is Deo's now (below).
- **Sound effects:** taps, a coin and a heap of coins (selling), the cast, a bite (a zap when it's a Fihi), the catch fanfare and splash, an escape, packing, throwing back, out of energy, the sleep lullaby, the travel bell, and the intro's snore and yawn, and a White Roundie's rumbling purr. The fight box keeps its own code-made blips.
- **Loudness:** the sound effects play at 15% of their level even with their slider at 100% (Deovandski, 2026-12-03, [#184](https://github.com/Deovandski/Sinoi-the-fisherman/issues/184): they were so loud he had them at 20% to hear the music; 30% was still too loud, so half that). `Sound.SFX_LEVEL` sets it.
- **Switches:** Debug › Settings › Music and Sound (saved in `settings`, save v14). **Debug › Music** and **Debug › Sound effects** (two views since [#249](https://github.com/Deovandski/Sinoi-the-fisherman/issues/249); one Debug › Sounds before) play every track, or every effect and the fight box's blips, like Debug › Assets for the art. Their lights are named for sound (Deovandski, 2026-12-04): music is **AI / Deo Review / Suno (AI)** (his tracks are made with Suno, and reviewing is on him), sound effects **AI / Deo Review / TBD** (where the final ones come from is still open).
- **The soundtrack is Deo's, made with Suno** (Deovandski, 2026-12-03, [#182](https://github.com/Deovandski/Sinoi-the-fisherman/issues/182): "We're officially making the soundtrack of this game AI generated"; his profile: [suno.com/@deovandski](https://suno.com/@deovandski)). Why Suno, and an open door for bands ([#344](https://github.com/Deovandski/Sinoi-the-fisherman/issues/344); Deo: "if any band wants to do the real life version of it to get in touch with me and I can share the song. The reason I'm using Suno AI for this is because there's only so much bandwidth I have and the game is free of ads and doesn't really bring any revenue because the true purpose of the game is an entry point for people into my world and the novel series"): the AI disclosure says so too. His tracks replaced all the placeholder music: they live in `game/assets/music/` as Ogg Vorbis (converted from his files), named by their titles, and `game/data/music.json` tags each with the **vibes** it plays in:
  - `title`: the main menu, a roster of three taking turns: Deo's first track, "Blue Scales (slow)" (Deo: "Use the first song I sent as the main menu music"), and since 2026-12-07 "Fish for Life" and "Fish for Life (Bossa Style)" ([#419](https://github.com/Deovandski/Sinoi-the-fisherman/issues/419): "Add this music for Day fishing, main menu"; [#423](https://github.com/Deovandski/Sinoi-the-fisherman/issues/423): "We're building a rooster"; [#426](https://github.com/Deovandski/Sinoi-the-fisherman/issues/426): Blue Scales back after #423 took it off by mistake: "Add that back on the rooster").
  - **Debug › Music** lists, after every track, each group and the tracks that play in it (#419), marking those it gets from `any` as "(anywhere)". Last comes **"Not used anywhere"** in red ([#428](https://github.com/Deovandski/Sinoi-the-fisherman/issues/428): "have that in red to make sure we always set that"): tracks with no vibes, or only vibes no screen asks for (`MusicCatalog.unused()`). `test_sounds` fails while any is left.
  - `world`: the map, the market, the loan sharks, the inn and every other menu outside fishing and the main menu (other screens keep the map's music playing).
  - `day` and `night`: day and night fishing. Both "Fish for Life" tracks are `day` (#419). "Life's Good (Whistling Away)" is `day` only ([#424](https://github.com/Deovandski/Sinoi-the-fisherman/issues/424): "Add this to only day fishing").
  - `inn`: the inn and the road (an inn's room, the journey between towns and its land games). At first only the inn, for the tracks Deo labelled "night/inn"; the road had its own `road` group ([#257](https://github.com/Deovandski/Sinoi-the-fisherman/issues/257)), which played the `any` tracks because none were tagged for it. Deo merged the two on 2026-12-10 ([#485](https://github.com/Deovandski/Sinoi-the-fisherman/issues/485): "merge the inn and road groups").
  - `trouble`: every screen tied to Itanema and every ending ([#434](https://github.com/Deovandski/Sinoi-the-fisherman/issues/434); Deo, 2026-12-09: "Music for when Itanema is threatened ... It is a heavy departure from the rest of the game but that's the whole point"): the sharks' threat and the taking (`itanema.gd`, which used to stop the music), the loan sharks' screen while they threaten her, game over and the good ending. Deo's "Dies Irie" is its one track, and like `title` it never mixes in the `any` ones (`MusicCatalog.OWN_ONLY`).
  - `any`: anywhere but the main menu (Deo: "The ones I did not label night can go anywhere randomly"). "Blue Scales (slow)", "Fishing for a Future" and "Pequenos e Grandes Peixes" are `any`; "Sincera" and "Sway do Reggae Banjo" ([#340](https://github.com/Deovandski/Sinoi-the-fisherman/issues/340): "slower paced so night") are `night`; "Sway do Banjo", "Sincera Too" and "Nocturnal Haze" ([#485](https://github.com/Deovandski/Sinoi-the-fisherman/issues/485): "Add this song under night fishing and inn/road") are `night` and `inn`; "Life's Good" ([#342](https://github.com/Deovandski/Sinoi-the-fisherman/issues/342)) and "Life's Good Too" ([#344](https://github.com/Deovandski/Sinoi-the-fisherman/issues/344)) are `world`.
  - A vibe plays its tracks and the `any` ones in a random order, each fading into the next, never the same one twice in a row. Every song starts at its beginning. The **halfway alts** of [#342](https://github.com/Deovandski/Sinoi-the-fisherman/issues/342) (each long track also played from halfway as a song of its own) were **undone** in [#371](https://github.com/Deovandski/Sinoi-the-fisherman/issues/371) after play testing (Deo: "It's jarring despite the fade in and causes games hitches"). A vibe can be narrowed to a place or season (`world_winter`, `night_sanbi_summer`): `Sound.music_for()` uses the closest that has tracks. Deo is making more for each vibe; the sound effects stay placeholders for now.

- **Music by vibe: tags, not places** ([#498](https://github.com/Deovandski/Sinoi-the-fisherman/issues/498); Deovandski, 2026-12-11: "Instead of how we had before where we set the music by \"where it should play\" by we're now going to do by vibe. That way we can let songs play through different screens if the vibe match, and only change it if the vibe needs to be different"). The groups above are history: each song now has **tags**, and each screen **needs** some and **prefers** others (`game/data/music.json`, `MusicCatalog`).
  - **The tags:** `intro` (the main menu), `chill`, `fast`, `intense`, `dark`, `voiced`, `instrumental`, `day`, `night`. Deo tagged his three new songs, "Sway do Banjo (Fast)" and "Bossa do Banjo" (fast, instrumental, day; the first came as "Sway of the Banjo" and got its name in [#503](https://github.com/Deovandski/Sinoi-the-fisherman/issues/503): Deo, "One of them is fast. The latest \"dupe\" I added needs to be renamed Sway do Banjo (Fast)") and "Half-Time Shadow" (fast, instrumental, night), and "Dies Irie" (instrumental, intense, dark, day and night). Claude proposed the rest from the audio (tempo, key, and how much the pitch glides like a singing voice, since it can't listen), and Deo corrected voiced and instrumental: "Blue Scales (slow)", "Fishing for a Future", "Life's Good" and "Life's Good Too" are voiced, and so is "Life's Good (Whistling Away)" ("it's kinda more to voice than compared to instrumental"); "Sincera", "Sincera Too" and "Nocturnal Haze" are not.
  - **The screens:** the main menu needs `intro` and prefers `chill`; day fishing needs `day` and prefers `chill` and `voiced` (Deo); night fishing needs `night` and prefers `chill` and `instrumental`; the map and the menus need the Time Keeper's `day` or `night` and prefer `instrumental` but accept `voiced` (Deo: "that way it doesn't cut off a voiced song that is chill"); the inn and the road need the time of day and prefer `chill` and `instrumental` (night fishing, the inn and the road: calm instrumental songs, Deovandski, 2026-12-12); Hash waters and big fights need `fast` (below); Itanema's screens and the endings need `intense` and `dark` (Deo), which only Dies Irie has. A song tagged `intense` or `dark` plays only where a screen asks for it.
  - **Fast songs for the Hash and the legends** (Deovandski, 2026-12-11: "Regions high on hash fish, or with challenge fish when the user enter the fight screen, or the user will fight a legendary fish requires the \"fast\" tag"; he picked Hash and bounty fish as the challenge fish, and Hash bands 1 and 2 as the high ones). A trip in water of Hash band 1 or 2 (the ▲ of the map's Fish sense: Lukewarm Lake, its north end by Fuhrair, …) plays the `hash_waters` screen, and the fight with a legend or a Hash fish the `big_fight` screen (every Forway bounty is a Hash fish): both need `fast` and the trip's day or night. After the fight the trip's own screen comes back, and a fast song that still fits plays on. At night "Half-Time Shadow" is the only fast song, so it loops there until more come.
  - **"Week or Weekend Feeling High"** and **"Week or Weekend"** joined on 2026-12-11 (Deo's tags for both: voiced, chill, day). "Week or Weekend" is an `intro` song too, so it also plays on the main menu (Deovandski, 2026-12-11, [#500](https://github.com/Deovandski/Sinoi-the-fisherman/issues/500): "tag week or weekend song as intro as well").
  - **Five more joined on 2026-12-16** ([#842](https://github.com/Deovandski/Sinoi-the-fisherman/issues/842); Deo: "They are all instrumental except Steen on the dock. That one is voiced and fast (and day tag ad well). Nocturnal Panduri are both night. Chill. Both life's good fishing away are chill and day."): "Nocturnal Panduri" and "Nocturnal Panduri (Steen Fused)" (chill, instrumental, night), "Life's Good Fishing Away" and "Life's Good Fishing Away Too" (chill, instrumental, day), and "Steen On The Dock" (fast, voiced, day: a fast day song, so it plays where the water is high on Hash fish or a legend or Hash fish is on the line by day).
  - **The vibe only changes when it has to:** a new screen keeps the song that's playing when it has every tag the screen needs, and fades to another only when it doesn't. A preferred tag only makes a song likelier to come next (three times for each).
  - **What changed with it:** places and seasons narrowing a group (`world_winter`) went (no track used them); "Life's Good (Whistling Away)", day fishing only since #424, now plays wherever a chill daytime song fits, the map by day included.
  - **Debug › Music** shows each track's tags as chips under it, and then each screen (by day and at night where it follows the clock) with the tags it needs and prefers and the tracks that fit it; tracks no screen plays stay in red at the end (#428).

  ![Debug › Music: every track with its tag chips, and the music by screen.](img/2026-12-11-music-tags.png)

- **Between screens** ([#255](https://github.com/Deovandski/Sinoi-the-fisherman/issues/255); Deovandski, 2026-12-04, answering on #259):
  - **The song keeps going** when the new screen's vibe has the track that's playing: the map, a trip, the market and the road share the `any` tracks (the road, with the inn, since #485). "Fair."
  - **A real crossfade:** a new track fades in over 1.5 s while the old one fades out, on two players with an equal-power curve (cos and sin), so there's no dip and no silence between them. Within a vibe, the next track starts 1.5 s before the last one ends. "Yes."
  - **Coming back to a vibe** starts a track over; it doesn't pick up where it left off. "I agree."
  - **Trouble on the road** (Deo: "When 'bad' random events on the road happens have the sound effect of music scratch to a halt and fade out. When the event is done, fade in and continue"): a record scratch (a placeholder `scratch` effect), and the track slows and fades to a stop. After the event, the same track fades back in where it stopped. Good events (`good` in `road_events.json`) don't stop it. Debug › Road events does the same.
  - Code: `scripts/autoload/audio.gd` (`scratch()`, `unscratch()`), `Sound.scratch()`; tests in `test_sounds.gd`.

![Debug with the Music and Sound switches, and Debug › Sounds.](img/2026-12-02-sounds.png)

## Day or night

- The player picked **Day** or **Night** for each trip until the Time Keeper (below) made it the clock's: nothing stops a night trip at a hard place except its fish.
- Night brings harder fish, and every fight is a notch harder and pays 1.2x (`trips.json`).
- **Hash variants** (built, [#48](https://github.com/Deovandski/Sinoi-the-fisherman/issues/48)): every fish has one (Hash Karkoi, Hash Bagnazu, Hash Magatum, Hash Sanbi, Hash Fihi). The World Lore's Hash {creature} is bigger, lopsided, far more aggressive, its meat irradiated and unfit to eat. Hifuna's radiation leeched into the ocean, mostly east of it, and spread through the ecosystem, so any creature can turn Hash, more rarely the farther from Hifuna (Deovandski, 2026-12-04, [#254](https://github.com/Deovandski/Sinoi-the-fisherman/issues/254); World Lore Q&A Q6). So a Hash fish bites **only at night**, where its fish lives, about 1 bite in 3 there (`bite` 0.4), times how near the place is to Hifuna: twice as often right by it, a quarter as often at the farthest place (SweetLake), and 1.5 times more on the shore and at sea east of it (Sanbi, Tastyleaf, Endlessfog), measured on the map (`fish.json` rules › `hash_spread`, `Trip.hash_spread()`; Claude's first numbers, Deo's to set); its fight is the same fish's, harder; it's bigger (size and backpack shape); and it counts double for XP. Hash fish are **trophies** (Deovandski, 2026-12-03): only some places' markets buy them, and those pay 1.6x (with the day's swing; `markets.json` › `hash`): Sanbi, Forway, Tolerideme, Freeish, Ganyrami and Endlessfog (Cruro, which has no market, and Fuhrair and Gandew, where Sinoi never goes, came off the list in [#268](https://github.com/Deovandski/Sinoi-the-fisherman/issues/268)). Elsewhere they're "not wanted" and stay in the backpack. The map pop-up says which places buy them, another reason to travel. Forway embassies post bounties for them ([#84](https://github.com/Deovandski/Sinoi-the-fisherman/issues/84)): Hash fish damage the ecology, so Forway pays to keep the waters safe for fishers and hunters, and adventurers fish for the big ones too (Deovandski, 2026-12-04, #268). Cruros barter for them at half the plain fish's worth ([#206](https://github.com/Deovandski/Sinoi-the-fisherman/issues/206), now official in the lore), and people may want one to raise a bond (later).

  ![A Hash Sanbi at Sanbi's market (a trophy, paid extra) and at Flatland's (not wanted).](img/2026-12-03-hash-markets.png)
 Mock art: the same fish in sickly greens and purples, patchy, with a glowing pink eye and a green glow.
- The fishing scene gets a night tint until the night art exists ([chapter 07](07-fishing-scene.md)).

### The Time Keeper (built, [#467](https://github.com/Deovandski/Sinoi-the-fisherman/issues/467))

The game's clock is the series' **Time Keeper** (Deovandski, 2026-12-10: "instead of the 30s within the minigame we display the time keeper itself on top right of the fight mode"). A Vraki day is sixteen **half timehunks**, Sunnalow at sunrise to Monnuhigh before the next; eight are Daytime, eight Nighttime. Research by Deovandski and Claude.
- **From the World Lore, ported once:** the names, parts, comparisons and colours come from Deovandski's workbook through HusbandOutWorld's `tools/time_keeper.py` (`game/data/time_keeper.json`), and the dial maths from its `time-keeper.js` (`TimeKeeper`): the first half timehunk starts at 6 o'clock and they run clockwise. Deovandski: "since the timekeeper code won't change, you can port the code directly from #husbandOutWorld repo".
- **A timehunk is 40 seconds of fishing, and one energy bar** (Deovandski: "I am thinking 40 seconds to start with, and each time hunk = 1 energy bar (instead of 1 fish = 1 energy bar)"). The clock runs only while he **waits for a bite** (4 to 8 seconds a bite, so tackle can shorten it later; Deovandski: "have waiting for a bit count as time. That way we can add value for having different type of tackles") and while the **fight box** is played, through the fight clock, so a frozen frame can't eat his time ([#449](https://github.com/Deovandski/Sinoi-the-fisherman/issues/449)). The cards, dialogs, the backpack and panels stop it. A snapped line costs 20 seconds. Energy went from 10 bars to **8**, a whole day and night of fishing (Deovandski: "Tune the bars on this PR"; Claude's number). It's still active play only: nothing moves while he isn't playing.
- **No time limit on a fish** (Deovandski: "If the user is not failing but not winning either let them stall until the run out of energy or give up"): the 0:29 went (`fish.json` `time_limit` 0); a fish gets away when its meter runs dry. The CPU stress test still aims for **25 seconds** a game ("as benchmark", `BotStress.FISH_TIME`).
- **Out of energy mid-fight, the fish slips off** (Deovandski: "slip off. Bad energy management on the player. Have Sinoi say additional phrases with being tired, and have the energy bar flashing red behind him"): on his last bar the bars flash red behind him and his lines are tired ones (`sinoi_lines.json` `tired`).
- **The watch** sits at the top right of the scene, over the water above the meter, with the half timehunk's name (on a wide screen, where there's room beside the fight box, in the bottom-right corner instead: Deovandski, 2026-12-11, #530); the one it is now is lit (no hand since [#668](https://github.com/Deovandski/Sinoi-the-fisherman/issues/668); Deovandski: "The info the player should get is the highlight itself. Time keepers do not have the clock pointers"). Tap it for its panel: the watch large, the name, Daytime or Nighttime and the hours it's like, and when the sun turns next. It was **pixel art drawn in code** (Deovandski: "pixel watch") until the series' own picture was finished: now **the watch is the series' Time Keeper picture** ([#491](https://github.com/Deovandski/Sinoi-the-fisherman/issues/491); Deovandski, 2026-12-10: "import from the actual time keeper and draw code on top of it for the highlight? The illustrator has finished that illustration"), HusbandOutWorld's `Legacy/Public/images/048.png` (the one the website shows), shrunk by `tools/time_keeper_art.py` so its dial is the watch's size (`game/assets/lore/time_keeper_<radius>.png`), and the code draws only the highlight on top, as the series' website does: the lit half timehunk a touch brighter with a white edge, and the rest of the ring dimmed. A watch of a size with no picture still draws the pixel one.

  ![The series' Time Keeper with the lit half timehunk drawn on top: the panel's watch at four times of day, and the small watches of the map and a trip.](img/2026-12-10-time-keeper-picture.png)
- **Sunset and sunrise:** the scene's light follows the clock: over the whole timehunk before Monnalow (40 seconds of fishing) it goes from day to the sunset's orange to the night's blue, full night as the watch turns, and a card says "Sunset · Monnalow · Nighttime"; over the timehunk before Sunnalow, back through the sunrise's pink to day (#834, Deovandski: "it's transitioning too fast. The transition start 1 time hunk before the switch from \"monna\" \"sunna\" time. Same from day to night"; until then it turned over 3 seconds at the switch). `FishingScene.tint_at()` is the one rule, for the trip and Dev Mode's scenery test. **The night is the lore's** ([#838](https://github.com/Deovandski/Sinoi-the-fisherman/issues/838); Deovandski: "night cycle needs to be lore accurate. See illustrations on Vol 1 and also world lore on night tint. It's into greenish"): the World Lore's Vraki Night says "The night sky uses the color palette in the Moon section. #61f878", Vol 1's moonlit night illustration lights its scene the same green (blue about half of green in both), and Vol 2 sees "a greenish blue or bluish green hue from the moon": so the night tint is that moonlit green, not blue. **Clouds follow the weather** (#838: "have clouds show up on cloudy weather, and also make nighttime darker if cloudy... the clouds that currently appear on the bg needs to be detached into their own layer for better control of the animation"): the scene's clouds layer is drawn as `clouds` in `weather.json` says: none when it's clear, two passes (the second lower and slower) when cloudy, greyer and faster in rain, dark and racing in a storm, pale in snow, faint in fog; under clouds the night darkens by `night_dark`, eased in with the dusk. **Endlessfog is always foggy**, on top of the day's weather (`spots.json` `always`; "endlessfog need the fog applied by default+ any other effect"). A background for every fishing place is proposed in `docs/art/backgrounds-proposal.md`.

![Sanbi's docks on a clear, cloudy and stormy day, a clear and a cloudy night in the moon's green, and Endlessfog in fog on a clear day.](img/2026-12-16-weather-and-night.png) The fish on the line stays; the night's fish, difficulty and pay come from the next bite, and the night's music after the song playing ends. **He can fish on through sunrise into the next day** (Deovandski: "keep fishing, and also go into the next day"): that's a new day without sleep, the loans grow and his morning Steen comes, and if the sharks come then the trip ends with their scene.
- **The pop-up's When** became the clock: the watch, the half timehunk and its part, and the ways to move it on (Deovandski: "allow both. Free and paid (to restore energy)"): by day **Wait until dusk** (free) and **Rest until dusk** (8 pearls, his energy back); by night **Wait until dawn** (free, a new day he's awake for). Sleeping is the place's Sleep, and he wakes at sunrise.
  - **One row** ([#482](https://github.com/Deovandski/Sinoi-the-fisherman/issues/482); Deovandski, 2026-12-10: "there are too many buttons. We also have a lot of empty space on the right side of the layout"; he picked option A of three). When is now the watch, the half timehunk and its part, and one free **Wait until dusk** (by night **Wait until dawn**) on the right. When the button's words don't fit beside the clock (German, Malay), it goes on its own line under it, and the half timehunk's name keeps its size. **Rest until dusk** moved to **Sleep**, as a gold card above the beds: the same 8 pearls, waking at Monnalow with full energy. Sleep is in every place's buttons and is where he gets his energy back. So **Sleep at home in Sanbi opens the Sleep screen by day** (rest, or sleep till morning) and still goes straight to bed at night.

  ![One row: When by day and by night in English, in German and Malay (the button under the clock), in Arabic; and Sleep with Rest until dusk.](img/2026-12-10-when-row.png)
- **The website too** (Deovandski: "add on the Website too!"): the lore's Time Keeper sits in the bottom corner of every page, its script and styles ported from HusbandOutWorld (`site/time-keeper.js`, `.css`; the part that loads it from another file left out, so nothing is fetched) and its half timehunks from the game's own `time_keeper.json`, written into the footer by `tools/sync_site.py`. There it follows the visitor's device clock, as on the lore site, and shows the series' painting.
- Save version 47: `play.clock` and `play.bar_used` ([save format](../SAVE_FORMAT.md)).

![The proposal: the pop-up's When as the clock, the watch by day, the sunset, the night, the watch's panel.](img/2026-12-10-time-keeper-mockup.png)

![As built: the pop-up by day (Wait until dusk, Rest until dusk) and by night (Wait until dawn), waiting for a bite at Sunnuhigh with the watch over the meter, the sunset card, and the watch's panel.](img/2026-12-10-time-keeper.png)

![The website's Time Keeper, open, on the home page.](img/2026-12-10-time-keeper-website.png)

**Dev Mode › Background & Day/Night Cycle** ([#824](https://github.com/Deovandski/Sinoi-the-fisherman/issues/824); Deovandski, 2026-12-13: "the fight mode without the fight but with the timekeeper and sinoi standing not fishing in the left side. The goal is to see the day/night cycles and change sceneries"). The fishing scene fills the screen with no fight box. Sinoi stands on the left without his rod, and the Time Keeper sits big at the bottom right with the half timehunk's name and Daytime or Nighttime under it. The scene takes a trip's tints as its own clock runs: white by day, the sunset's orange into the night's blue, the sunrise's pink back to day, an timehunk before each (`FishingScene.tint_at()`, the trip screen's own rule, since #834). The rows on top pick the scenery (every spot), the season and the weather, and how fast time runs: paused, 1x (a trip's own pace) up to 600x, or a half timehunk at a time with Next. The save is never touched. With it, the fish test screens lost their scenery and season switches (Deo: "remove the option to switch backgrounds and seasons on the Fish Test and fish games"): they follow the game's own season, and the Fish test's scenery follows the fish. Their buttons lost "try them" too: Fish games, Land games, Road events.

## Markets: prices by place and day (built, #60)

- Each fish has a **base price per region** (`data/markets.json`): a fish from far away is worth more where it's rare, and local fish are cheap at home. The regions are the World Lore's four economic regions (Economy.md; Deovandski, 2026-12-04, [#268](https://github.com/Deovandski/Sinoi-the-fisherman/issues/268): "follow the lore"; until then the game had its own four, which stay as the weather's climates):
  - **Sanbi:** Forway, Sanbi, Waterfall, Triangle, Tastyleaf, Endlessfog (and Endlessboil). It exports Sanbi and fish, so sea fish are cheap there.
  - **Tolerideme:** Forway, Tolerideme, Waterfall, Tastyleaf, Wingarest (and Bahyum). Lake fish are cheap.
  - **Freeish:** Forway, Triangle, Deltacross, Freeish, Blood, SweetLake, Sundeath (and Ganyrami).
  - **Gandew:** Forway, Flatland, Gandew, Sundeath (and Fuhrair, Old Fuhrair). Inland and dry: every fish is dear.
  - Places in brackets are Claude's placement ("any other village within its shared boundaries").
  - A place in two or more regions (Forway is in all four) averages their prices, and `home` says whose loan shark works there: Forway, Triangle and Tastyleaf have Sanbi's, Waterfall Tolerideme's, Sundeath Gandew's.
  - The factors are Claude's first guess: Magatum 0.9x in Sanbi and 1.5x in Gandew, Karkoi 0.8x around Tolerideme and Freeish and 1.3x in Sanbi.
- Every game day the price moves from the base by up to ±25%. The roll comes from the day, the place and the fish, so a price doesn't change by reloading, and travelling to a better market is a real choice.
- A fish's price = its catch value (quality and size from its pearl range, [chapter 06](06-fish-fights.md), 1.2x at night) × the region's factor × the day's swing.
- **The market is one counter** ([#245](https://github.com/Deovandski/Sinoi-the-fisherman/issues/245); Deovandski, 2026-12-04: "Too much text", "something like Dredge where the user [has] their backpack and the seller backpack and they move stuff through then press sell"; he picked option B of two). Icon tabs pick a stall (fish, rods, reels, tackle, backpacks, trinkets when he has some); the stall's counter is on top and Sinoi's backpack below. **Tap a piece, or drag it**, to move it across: fish go up onto the buyer's crate, gear comes down into the backpack (the green and red cells show whether it fits). Fish left in the backpack are kept, for a market that pays more. **All fish** moves every fish the market buys onto the crate. The fish stall's chips show today's price against this market's usual one (green above, red below; a Hash fish shows a trophy price or ✕); a gear stall's chips show what the picked piece does (weight, % easier, head start, quality, +pearls, rarer fish), and tapping a chip says it in a line. A line under the backpack names the touched piece and its price. **One button settles everything**: "Sell 2 fish: 23", "Buy: …", or "Deal: you get / you pay …" when there's both; nothing changes until it's pressed, and leaving puts every piece back. A bigger backpack and trinkets are picked from cards: a picked backpack grows the grid at once and is paid at the deal. Rules: `scripts/map/market_counter.gd` (tested in `test_markets.gd`); screen: `market_screen.gd`; two backpack views trade pieces (`BackpackView.trades`). After a trip it ends with **Sleep**; the Play map's pop-up at Sinoi's place always has the market (**Market: sell N fish** when the backpack has fish, #123). Every place has a market except Hifuna.
- Selling adds the pearls to the catch log and the journal, so the Journal's average payoff counts trip catches too.
- **Cruro barters instead** ([#206](https://github.com/Deovandski/Sinoi-the-fisherman/issues/206); Deovandski, 2026-12-03: "Cruro has no market. They just barter items for items so Sinoi could trade fish for other fish or even items/treasures"). Cruro's pop-up has a barter button (a Cruro's head over a two-way arrow) in place of the market. A Cruro behind a driftwood counter keeps **3 offers a day** in his journal (Cruros can't speak, only grunt; the smart ones write), the same all day: each wants 1 to 3 of one fish (any quality; dear fish one at a time) and gives something worth about 1.25 times as much: **another fish** (into the backpack's hand), a **White Roundie trinket**, or a **Cruro treasure**: river glass, a Cruro tooth, a bone hook, a fost stone, iron ore or a gold nugget (Deovandski, 2026-12-04, #268: "fost stone alongside river glass. Gold nugget, ores, and more. Yes."; the blurbs are Claude's). Each offer can be taken once a day. A **Hash fish counts as half** (Deo: "Accept it but lower the rate. Not every Cruro wants to eat it"), and the plain fish are paid first. Treasures are kept with the trinkets, and any market buys them. Gear comes later (#45). Tap the Cruro and he grunts. Data: `game/data/barter.json`; rules: `scripts/map/barter.gd`; screen: `barter_screen.gd`; art: `characters/cruro` (after the series' `Illustrations/Races/Cruros.png`).
- **Camps and Eguas** ([#279](https://github.com/Deovandski/Sinoi-the-fisherman/issues/279), a friend's idea): every market has a **Camps** stall (bedroll to pavilion, carried in the backpack, sold back for half) and an **Eguas** stall (a child or an adult Egua, at the lore's price in the stables of Forway and the kingdoms, dearer elsewhere; its saddlebags add backpack rows). See [chapter 09](09-world-map.md#camps-eguas-and-ways-to-travel).
- **Backpacks** ([#192](https://github.com/Deovandski/Sinoi-the-fisherman/issues/192)): every market's Backpacks stall shows Sinoi's backpack and sells the bigger ones, each card with a small picture of its grid. He starts with room for 4 Sanbi ([chapter 08](08-backpack.md)).

![The end of a trip, rendered natively: Out of energy → To the market; the Sanbi market with today's prices (-14% today); sold; after Sleep, day 2 on the map. This was the first market, a list; the counter below replaced it.](img/2026-12-02-market.png)

![The market counter (#245): two Sanbi moved up onto the crate (Sell 2 fish); a Light amethyst rod moved down, with the old rod left dimmed on the counter (Deal: you pay); a bigger backpack picked from its card, the grid grown below; the fish stall in Arabic.](img/2026-12-04-market-counter.png)

## Loans: Forway and the loan sharks

Deovandski (2026-12-02): out of money, Sinoi takes a loan, and an unpaid one ends badly. On 2026-12-03 he gave two ways to borrow, both about choice: a player can borrow a lot at the start and bet on buying what they need quickly. (The first version, one unnamed lender with a 5-day deadline, is replaced.)

### Forway embassies (built, #84)

Every named city and kingdom on the map has a Forway embassy (not Hifuna); the World Lore's embassies bank, lend and post quests. The map pop-up at Sinoi's place opens it.

**A clerk menu** ([#495](https://github.com/Deovandski/Sinoi-the-fisherman/issues/495); Deovandski, 2026-12-10: "there is a lot of text in the embassy. Make a proposal based on the current standards of how to make the Forway embassy better"). Claude proposed three layouts: A, a switch between Loan, Store and Bounties, with the rules as chips; B, compact cards on one scroll; C, a clerk menu. Deo: "Go with C on the forway redesign". Under the guard, one line from him ("What can Forway do for you?") and four tiles, **Loan, Store, Bounties and Junk**, each with its own pixel icon (a contract signed in blood, a strongbox under gold balls, a notice with a Hash fish pinned up, an old boot by the water). A tile shows a badge when something waits there: a red ! for Forway's notice or a called-in debt (and a stranger who never came back, on Store), a gold ! while a loan is owed, a green ! when stored balls are ready to collect, and the number of bounties or pieces of junk Sinoi can hand in now. A tap opens the service in its own pop-up (`EmbassyPanel`), with its rule, where it stands and its buttons; a deal fills it again and updates the badges and the purse. Holding a tile says what it's for. With the badge flagged only the Loan tile shows; on Forrday the closed sign.

**Tabs on one panel** ([#820](https://github.com/Deovandski/Sinoi-the-fisherman/issues/820); Deovandski, 2026-12-13: "On forway screen I am thinking a tabbed system. Loan is selected by default and shows its contents in a panel below the buttons. See the panel system I use on Deovandski website for 'Links' or the tabbed option on spreadsheets, except the tabs are up top"). The four tiles are now tabs over one panel, and the pop-ups are gone: the screen opens on Loan with its contents already showing, and a tap (or L1 and R1 on a controller) switches service. The picked tab opens into the panel in the service's colour (blue for Loan and Store, pink for Bounties, green for Junk); the others sit behind the panel's top line, like folder tabs. Badges and the hold that explains a service stay on the tabs. The tabs are a reusable piece (`FolderTabs`, `scripts/ui/folder_tabs.gd`), for any screen with a few sections that show one at a time.

![The embassy as a clerk menu, and each tile's pop-up: the loan (with Forway's notice), storing balls, today's Hash bounties, cleaning up the waters.](img/2026-12-10-embassy-tiles.png)

- **One Forway loan at a time:** 50, 100 or 200 pearls, at **3% a game day** on what's owed (each night's sleep adds it; Bartering takes 1% off a point, never under 1%).
- **A Forway worker:** while it's owed, **70% of everything Sinoi sells or hands in** goes to Forway; the market says "Sold for 20; Forway took 14". He can also pay it off at any embassy. No deadline, no danger.
- **The market shows the cut** (Deovandski, 2026-12-06, [#373](https://github.com/Deovandski/Sinoi-the-fisherman/issues/373): "we need a notification when Forway is taking 70% of the cut"). While he owes Forway, a line right under the merchants' hearts says "Forway takes 70% of every sale until the loan is paid". A bar under it shows what's paid of the loan, with "Paid X of Y" under that. The whole is what's been paid plus what's still owed, so the interest makes it longer instead of eating the share paid. With fish (or anything else for sale) on the counter, a green part of the bar and "+X if you sell" show what Forway's share of the deal would pay off. Holding the line explains it. The bar is the reusable `DebtBar` (`scripts/ui/debt_bar.gd`). The loan remembers what's been paid (`paid`, save version 39).

![The Sanbi market with a Forway loan: nothing on the counter (the bar shows 42 of 200 paid); a Sanbi on the counter (the green part, +15 if you sell); the same in Arabic, filling from the right](img/2026-12-06-forway-debt-bar.png)
- **Hash bounties:** each embassy posts two bounties a day, the same all day and different at each embassy (`loans.json` › `bounties`): a Hash fish and a reward (about 2.5× its top pearl value). Hand in a matching Hash fish from the backpack to collect; each bounty pays once. Forway takes its 70% of bounties too while it's owed.

![The Sanbi embassy: borrow 50, 100 or 200 and today's two Hash bounties; after borrowing 100 and handing in a Hash Karkoi (Forway took its 70% of the reward off the debt); the map pop-up with the debt and the embassy button.](img/2026-12-03-forway.png)

### Storing balls with Forway (built, [#270](https://github.com/Deovandski/Sinoi-the-fisherman/issues/270))

Deovandski (2026-12-04, World Lore Q&A P2): "we need to add banking services, and interest for storing money with Forway instead of carrying around. The benefit is having less balls for bandits to steal, but you might also miss certain events (not sure exactly but thinking of a random event where you lend a stranger balls and have the chance to make it big or never returned... Contract signed in blood.)" His numbers came on 2026-12-10. The World Lore has it in Embassies & Guilds › Banking Services.

- **Storing** at any embassy is at once, with buttons for 10, 50, 100 or all. What's stored grows **0.5% a game day** (Deo), counted in fractions and shown whole. No fee, no limit (Deo).
- **Taking it out waits for a Winga to Forway and back** (it was two days, Deo; the lore: "It takes a few days for the money to become available" while the embassy checks with Forway; since [#680](https://github.com/Deovandski/Sinoi-the-fisherman/issues/680), Winga mail takes real time, and Deo: "Forway is always back to Forway for 'crosscheck'"): 6 days at Sanbi, a day at Forway itself. What he asks for leaves the store at once and stops growing. He collects it at the embassy he asked at, once it's there; the embassy says how long before he asks. Other embassies say where it waits.
- **Bandits only take what he carries.** Every road event that costs balls takes them from his purse, never from Forway.
- **The stranger's loan** is a new road event on every land road (`stranger_loan`). A well-dressed stranger asks to borrow some balls for a sure thing, on a blood contract. Lending gives him 10% to 25% of what Sinoi carries (at least 5). Whether it comes back is rolled at once, and told only when it's due, 3 to 6 days later. **One in three come back three times over** (Deo), collected at any embassy; the rest never return, and the next embassy says so once. Everything banked means less to lend, which is the event he'd miss.
- **On the map**, Sinoi's row gets a green chip with what's stored, gold when something is ready to collect.
- Numbers in `loans.json` › `bank`; the code is `Bank` (`scripts/map/bank.gd`). Save version 48: `play.bank`.

### Winga mail takes real time (built, [#680](https://github.com/Deovandski/Sinoi-the-fisherman/issues/680))

Deovandski (2026-12-12): "it would take half as many circles/days for a winga to travel the distance", then "Formalize everything communication wise to take into account Winga mail. Except Forway is always back to Forway for 'crosscheck'". The World Lore has every embassy send Winga mail and Wingas remember landscapes and faces, but gives no speed: this is Deo's ruling.

- **A Winga flies 2 road circles a day**, along the same roads and sea lanes as Sinoi, over places he won't go too (Gandew). One way takes half the circles, rounded up to whole days; there and back is twice that, and never under a day. `game/data/winga.json`, `scripts/map/winga.gd`.
- **Who writes to whom:** a plea flies to the shark's home and back; taking balls out of Forway flies to Forway and back; Forway's warning and the guards' order fly from Forway to where Sinoi is.

| From | Sanbi's shark | Tolerideme's | Freeish's | Gandew's | Forway (and back) |
| --- | --- | --- | --- | --- | --- |
| Sanbi | 1 day | 8 | 18 | 24 | 6 |
| Forway | 6 | 14 | 12 | 18 | 1 |
| Deltacross | 14 | 22 | 6 | 24 | 8 |
| Flatland | 14 | 22 | 20 | 10 | 8 |

### Loan sharks take over each other's debts (built, [#680](https://github.com/Deovandski/Sinoi-the-fisherman/issues/680))

Deovandski (2026-12-12): "Offer the option on a loan shark to 'deal with' another loan shark and get the debt paid of with the og loan shark at a discount a new loan be set. That way we can let the player/juggle things around if they want... But keep a tracker hidden in the background, after about 2/3 times of this, the loan sharks will start to organize and talk with each other, and then suddenly the debt will be universal so to speak, and every loan shark will be going against Sinoi."

- **A deal:** at a shark Sinoi owes nothing, "Take over Freeish's debt": that shark squares it with the other for **20% less**, and Sinoi owes him that, due in 30 days from today.
- **Hidden:** after **2 or 3 deals** (picked by the day of the first, so the same choices give the same count), the sharks talk. The map tells him once ("The sharks have organized"): **every shark debt is one**, held by the region he owed most, due on the earliest day; **any shark collects it**; none lends, deals or says yes to a plea while it's owed; and the danger counts **1.5×**. Paid off, they go back to their own, but a next deal sets them off again.
- Numbers in `loans.json` › `sharks` › `deal` and `home_by_region`; tested in `tests/test_winga.gd`.

![A loan shark at Forway offering to take over Freeish's debt; the map's notice when the sharks have organized](img/2026-12-12-shark-deals.png)

### Forway calls in the debt (built, [#327](https://github.com/Deovandski/Sinoi-the-fisherman/issues/327))

Deovandski (2026-12-06): "Sinoi would get punished if his debt got to a point where he couldn't pay off, like if he just keeps traveling and completely lose out all the money... The punishment here I think would include losing out their hearts from the markets, losing all his expensive belonging, not being able to use any Forway embassies, and still getting a lot of his pay when selling fishes deducted. And if the player actually pays that off, he would get access to the embassy again but not be able to get any more loans." His answers of 2026-12-10 set the rest. Before this, a Forway loan had no deadline, so a player who borrowed and kept travelling never felt it. The lore side is HusbandOutWorld [#229](https://github.com/Deovandski/HusbandOutWorld/issues/229).

- **Forway's letters fly by Winga** ([#680](https://github.com/Deovandski/Sinoi-the-fisherman/issues/680)): Forway decides in Forway, and the warning or the guards' order lands where Sinoi is once the Winga gets there (the same night at Forway, 3 days later at Sanbi). If he's paid by then, Forway's crosscheck drops it.
- **A warning first.** At **2× what he borrowed, or 15 days with no payment** (whichever comes first, Deo), a Winga brings Forway's blue envelope with the black seal. The map shows the notice once, and Sinoi's row turns red: the Forway chip, and a chip with the days left. The embassy says how many days and how much. Any payment, at an embassy or through a sale's share, starts the clock again and lifts the warning.
- **Default** at **3×, or 30 days** (Deo). Forway guards find Sinoi wherever he sleeps, and the map shows what they took:
  - **His hearts with every market are gone** (Deo: every town), and the merchants' offer with them.
  - **His belongings are seized at half value** (Deo): gear above the starter rod (he keeps a rod to fish with), camps, treasure, his Egua (at what a market pays), a bigger bag (back to the first bag; what doesn't fit is lost) and his trinkets.
  - **His purse and the balls he stored with Forway pay at full value** (Deo: stored balls are seized against the debt).
  - **The interest stops** (Deo), so the debt can be paid off. **Forway takes 90%** of every sale and bounty (Deo), up from 70%.
  - **The embassy only takes payments** (Deo chose this over no service at all): "Your badge is flagged.", the debt and the pay buttons. No banking, bounties or loans, and no loan to pay the sharks.
  - **It never ends the game** (Deo). Only the sharks do that.
- **Paid off after a default:** "Contract fulfilled". His badge is clear and the embassies serve him again, but Forway never lends to him again (Deo). If what the guards took covers the whole debt, the same happens at once.
- Numbers in `loans.json` › `forway` › `call_in`; the code is `ForwayDebt` (`scripts/map/forway_debt.gd`), checked each night after the interest. Debug › Story has a ready-made save one night before the default. Save version 50.

![Forway calls in the debt: the notice, the guards' haul, "Contract fulfilled", the embassy with Forway's notice, and the embassy once the debt is called in](img/2026-12-10-forway-calls-in.png)

### Loan sharks (#85)

Deovandski (2026-12-03): "They can get a bunch of loans at the start for mass amount of money and bet they can quickly buy all they need." The loan shark is the risky option. Built in [#85](https://github.com/Deovandski/Sinoi-the-fisherman/issues/85):

- **Where:** a loan shark works every economic region (Sanbi, Tolerideme, Freeish, Gandew, the World Lore's since [#268](https://github.com/Deovandski/Sinoi-the-fisherman/issues/268)); the button is in the map pop-up at any place with a market. He's unnamed: loan sharks aren't a faction of their own, but private lenders or people from the factions (Deovandski, 2026-12-04: "Loan sharks can also be people involved into factions, often they are... Some are just private lenders."). His sprite is placeholder art, not tied to anyone (Deovandski: "Not tied to anyone specifically"; more sprites: [#273](https://github.com/Deovandski/Sinoi-the-fisherman/issues/273)).
- **Loans:** one per region, so four at most, of 100, 250 or 500 pearls. **4%+ a day, due in 30 days** since [#429](https://github.com/Deovandski/Sinoi-the-fisherman/issues/429) (Deovandski, 2026-12-07: "Let's have the initial payment to be 30 days with lower rate instead of 10 so that it gives that sensation of 'no problem' but in reality shit does compound"; the rates are Claude's pick): more the farther from Sanbi (Sanbi 4%, Tolerideme 4.5%, Freeish 5%, Gandew 5.5%; it was 7% to 10% due in 10 days); each Bartering point takes 1% off, never under 3%. Easier than Forway, but there's still paperwork: Sinoi signs in blood (Deovandski, 2026-12-03), as for every contract in the world, Forway's included (Deovandski, 2026-12-04: "All contracts are signed in blood"). Nothing is taken from sales. Each loan has **only a final deadline**: all of it is due 10 days after borrowing, paid back at a shark in the same region.
- **Fake Skin** (75 pearls, from the shark; it was "Nari Gel" at 30 until [#268](https://github.com/Deovandski/Sinoi-the-fisherman/issues/268)): the World Lore's Fake Skin nari gel, made from someone else's skin, so Sinoi wears a stranger's face for 3 nights. The lore prices it at 25 to 350+ pearls, depending on the body part and whose; 75 is Claude's pick (Deovandski: "adjust price and lore to #HusbandOutWorld"). While he's hidden, the days late stop counting and the sharks don't roll, unless the danger is already high: a gel doesn't work forever. Every gel adds to his **evasion**, which raises the danger. Evasion clears when every shark is paid off.
- **The danger bar** (a small dark-blue card in the top right corner of the map and the shark's screen; not while fishing since #429, Deo: "hide the loan shark screen during gameplay. It should only appear on the world map": a thin horizontal meter with the loan shark flipping his pearl under it, issue #216; tap it for the loan sharks' screen, below) shows while he owes a shark. It starts counting once a loan is late: overdue pearls / 50 + days late x 2 + evasion x 4. Low under 8, medium from 8, high from 20.
- **The nightly roll:** each night after the deadline the sharks may threaten his daughter **Itanema**: 3% at low, 10% at medium, 30% at high. The dice are the night's own, the same in every game (#636, "redoing the past", above).
- **The loan sharks' screen, and Winga mail asking for more time** (Deovandski, 2026-12-06, [#399](https://github.com/Deovandski/Sinoi-the-fisherman/issues/399): "only show the loan sharks Sinoi have already contacted as 'communicable'… Loan sharks will be tolerant in the start but the debt will increase more").
  - **The screen:** tapping the danger card opens it (holding still explains the card). It replaces the card's little note.
    - **On top:** the danger: its level and tonight's chance, the Fake Skin nights left, or the threat's countdown.
    - **Below:** every region's loan shark. The ones Sinoi has borrowed from are **communicable**: what he owes, the rate, when it's due or how late, and any Winga mail on its way. The ones he's never met are greyed out ("Not met yet").
  - **Buy time** ([#429](https://github.com/Deovandski/Sinoi-the-fisherman/issues/429); Deo: "allow the option for Sinoi to do a 20% payment to get them to give more time. They will give a month... And then it would be 40%. The goal is to get the user stuck in a cycle of debt and push-pull, with the loan sharks extracting as much money as possible"): at the shark, pay 20% of what he owes for 30 more days; the next month costs 40%, then 60%, then 80% from then on, and the count starts over once that loan is paid off. While they threaten Itanema, a bought month moves the threat's last day on a month too.
  - **Ask for more time:** from any Forway embassy (the Winga are Forway's couriers), to a communicable shark he owes, one Winga mail at a time per shark, even while they threaten Itanema since #429 (Deo: "I should be able to ask for more time regardless if Itanema was threatened or not"), when a yes also moves the threat's last day on. Otherwise the button is greyed with the reason under it.
  - **The plea:** Sinoi scribbles at a crate (`sinoi_react` › `scribble`, drawn at 2x). The paper fills the screen: a rough pencil sketch *by Sinoi*, himself crying, eyes squeezed shut, hands clasped in front, begging (`taken/letter_plea`). It slides into the blue envelope, the flap shuts, and a Winga swoops in, takes it and flies off: the sharks' Winga mail run backwards.
  - **The answer:** it flies back after a few days, by how far the shark is. Since [#680](https://github.com/Deovandski/Sinoi-the-fisherman/issues/680) every shark lives in his region's capital (Sanbi, Tolerideme, Freeish, Gandew), and the plea flies there and back at the Winga's speed (below): from Forway to Sanbi's shark, 6 days, not one (Deovandski: "it needs to account the travel time it takes for Wingas to get to and from Sanbi"). From far away it's slow, and that's on purpose (Deovandski: "It's part of the world map being being. It grounds realism."). The shark's card says how long an answer takes from where he is, before he sends. The next time Sinoi's on the map, the Winga mail plays as the threat's does, with a charcoal thumbs up for yes (`taken/letter_yes`) or, for no, the shark's middle finger (`letter_no`; Deovandski, 2026-12-13: "have it be a skwtch of a middle finger instead").
    - **A yes:** 5 more days on that loan (from today if it was late, and the days late start again), and the debt goes up 10% times the number of times he has asked that shark: 10%, then 20%, 30%…
    - **A no:** changes nothing.
    - **Tolerant at the start:** a shark says yes 90% of the time the first time, then 65%, 40% and 15%. The answer is settled when the drawing goes, so reloading can't change it.
  - **Rules and art:** `loans.json` › `plea` (Claude's first numbers), `Loans.send_plea()` and `open_reply()`, the screen `SharkStatus`, the cutscene `WingaMailScreen`. The Winga, the envelope and the paper are drawn by `WingaMailArt` for both mails (one source). Debug › Story plays the plea, a yes and a no.

  ![The loan sharks' screen at Forway: two sharks met, one with Winga mail on its way, two not met yet](img/2026-12-06-loan-sharks-screen.png)

  ![Winga mail to a loan shark: Sinoi scribbling; his sketch; the Winga taking it; sent; and a no, with the thumbs down; the screen in Arabic](img/2026-12-06-winga-plea.png)
- **In 1015 A.G. they threaten her; the taking is the ending** ([#274](https://github.com/Deovandski/Sinoi-the-fisherman/issues/274), option B; Deovandski, 2026-12-04: "Love the B. Make it official"). The World Lore's timeline: "Sinoi was going out fishing in 1015, things got bad enough that Itanema was captured closer to 1025", and Neferteri paid off Forway and the sharks around 1030. Before this, the bad roll took her in 1015 (issue #152: "The threat of having the 3 year old child alive and kidnapped until Sinoi pays is stronger than just killing her"), and before that she died.
  - **The threat:** the morning after a bad roll, a **Winga mail** arrives. A red Winga (World Lore, Fauna: the backbone of Forway's courier service) brings a blue Winga mail with a black Forway seal (the series, Vol 2).
    - It opens on a **drawing**, since Sinoi can't read (World Lore, Characters › Sinoi; #268: "good call! Drawing"): the loan shark standing over Itanema's bed while she sleeps, grinning, in charcoal (`taken/letter_threat`).
    - No caption under it: the drawing speaks for itself, and the warning comes right after ([#329](https://github.com/Deovandski/Sinoi-the-fisherman/issues/329); it said "Sinoi can't read, but the drawing is plain: they know where Itanema sleeps." for about a second).
    - Then the warning: pay them everything you owe **within 10 days**, by the date shown, "or they'll take her". Short of pearls? A Forway embassy can lend the rest.
  - **While they threaten:** no more rolls, no shark loans, no Fake Skin. The danger bar becomes a red countdown that empties as the days run out, and the loan sharks' screen says what's owed and by when. The shark's screen says it too: "Sweet girl you have. Sleeps like a stone. Pay us everything by …, or next time we take her."
  - **Forway lends what he's short:** if Sinoi has no Forway loan yet, any embassy (not on Forrday) lends exactly what he's short of paying every shark, as a normal Forway loan (3% a day, 70% of sales).
  - **Paying every shark ends the threat** ("A pleasure doing business. Give your girl our best.").
  - **If the 10 days run out, the ending:**
    - Three panels, like the intro: the loan shark at Sinoi's door in Sanbi at night; little Itanema in bed as his shadow fills the doorway ("Papa?"); the shark walking off with her under his arm ("PAPA!").
    - Then **game over**, told as the lore tells it: the sharks' charcoal drawing of the taking (`taken/letter_drawing`, [#276](https://github.com/Deovandski/Sinoi-the-fisherman/issues/276): "basically a black and white of the guy stealing the daughter") and "The loan sharks took Itanema away, and Sinoi kept fumbling things until not even Forway would help him." (Deo's wording, [#318](https://github.com/Deovandski/Sinoi-the-fisherman/issues/318); it was "The days ran out… closer to 1025 A.G. they took Itanema.")
    - "Find out what happens next on the #HusbandOutWorld website. Or play again!", with a **What happens next** button (the series' website) and **Start again from zero** ([#318](https://github.com/Deovandski/Sinoi-the-fisherman/issues/318)).
    - **Starting again keeps his record** ([#726](https://github.com/Deovandski/Sinoi-the-fisherman/issues/726); Deovandski: "Have it so, sinoi carry over journal and XP and merchant hearts. With that said, add the journal button to the main menu."). The new game keeps the **Journal** (every fish, its records and shiny count, and the day it was first caught, now kept in the Journal itself), his **XP, level and skills**, and the **merchants' hearts**, as the achievements already were. The purse, debts, gear, backpack, catch log and date start over. The game over screen says so in a yellow line over the button. The home screen has a **Journal** button under the trophy, so the Journal opens without loading a game. It fits "the same rolls in every game" ([#636](https://github.com/Deovandski/Sinoi-the-fisherman/issues/636)): the world replays the same days, and Sinoi brings what he learned. The game over button is now **Start again** (it was "Start again from zero"). Settings › Save has two resets instead of one (Deovandski: "Let's have a soft reset and hard reset. Soft reset basically resets the save as if it is a instant game over"): **Soft reset** starts a new game as a game over would, keeping the same record; **Hard reset** erases everything, the achievements too. Each asks first. **A ready-made save keeps nothing** (Deovandski: "Dev mode games require a full fresh start (Hard reset) once one of its saves are loaded"): in a game loaded from Dev Mode's ready-made saves, Start again and the soft reset erase everything, as the hard reset does, and the game over screen, the soft reset's question and Dev Mode's ready-made page say so.

      ![The home screen with the Journal button under the trophy, and the game over screen's new line.](img/2026-12-16-carry-over.png)

    ![The threat: the Winga mail's drawing of the shark over Itanema's bed and the warning; the ending's three panels; game over with the drawing of the taking; the warning in Arabic.](img/2026-12-04-threat-and-ending.png)
  - Art: `assets/placeholder/taken/` (`tools/mock_art.py`, `build_taken()`); the page as laid out is `docs/art/mock/taken_page.png`. Screen: `itanema.gd`.
  - **The good ending: making it to 1025 A.G.** ([#321](https://github.com/Deovandski/Sinoi-the-fisherman/issues/321); Deo, 2026-12-06): the World Lore has Sinoi deep in debt by then and the sharks taking Itanema, so a player still going on Asa 1st, 1025 A.G. (`good_ending` in `data/calendar.json`) did better than Sinoi. The Play map shows it once (`play.made_it`), then the game goes on.
    - The cast of the series bows to the player (the Support us picture), and the game congratulates them on doing a much better job than Sinoi did in the books.
    - What really happened, in Deo's words: Sinoi was deep in debt; it got so bad that the loan sharks took Itanema, his own daughter, and even Forway stopped helping him; he got lucky that Queen Neferteri helped him.
    - **Keep playing** (or back) goes on with the game; **Share** and **Read the series** sit under it, with "We truly appreciate it all. Spread the word!"

    ![The good ending: the cast bowing under the title, the congratulations, what happened in the books, and Keep playing.](img/2026-12-06-good-ending.png)
  - Screen: `good_ending.gd`.

The numbers (amounts, 10 days, gel price and nights, the danger weights, the roll chances) are Claude's first guesses, in `game/data/loans.json`, to tune in playtests.

## Inns (built, #126)

Deovandski (2026-12-03): Sinoi sleeps at his house in Sanbi for free and wakes with full energy. Anywhere else he takes an inn, by quality (sleep and food), which restores different amounts of energy and can give buffs for his next trips, lasting until his energy runs out and he has to sleep again. Deovandski (2026-12-03, #132): the buff lasts until Sinoi rests again. The inns follow the ball scale; Deovandski asked Claude to propose the costs from the game's other numbers.

| Inn | Price | Wakes with | Buff (until he sleeps again) |
| --- | --- | --- | --- |
| Home (Sanbi only) | free | full | none |
| Sleep outside | free | 30% of full (never less than he had) | none |
| Pearl inn: a straw bed and bread | 10 pearls | 60% (never less than he had; half until #789) | none |
| Amethyst inn: a real bed and a hot meal | 1 amethyst (50) | full + 1 bar | Well fed |
| Aquamarine inn: a private room and a feast | 1 aquamarine (500) | full + 2 bars | Well rested: +1 XP a fish, +1 fish sense |
| Sapphire inn: the finest suite and a royal banquet | 1 sapphire (5,000) | full + 3 bars | Pampered: +2 XP a fish, +2 fish sense, +10% market prices |

Why these prices: early on a trip costs 5 pearls and a day's catch is roughly 20 to 50 pearls (Karkoi and Bagnazu sell for 2 to 6), so the pearl inn is a cheap night and the amethyst inn about a good day's catch. The aquamarine and sapphire inns are for later, when Sanbi and Fihi (10 to 25 pearls), Hash fish, bounties and loans bring in hundreds. Sleeping outside is there so Sinoi is never stuck far from home without pearls. Hifuna (no market) has only the pearl inn. All of it is in `game/data/inns.json`.

Where: every Sleep button (the map's place pop-up, a trip's end, the market) goes home in Sanbi, or to the inn screen anywhere else. Rules: `game/scripts/map/inn.gd`; the screen: `inn_screen.gd`; tests: `test_inns.gd`.

**Bedtime** (Deovandski, 2026-12-03, [#171](https://github.com/Deovandski/Sinoi-the-fisherman/issues/171): "just him spitting his chewing stick, getting into bed, and snoring. We will have different beds/bg depending on the inn, plus another also being his home."). Every night opens a short scene before the map (or the sharks' visit, or game over): Sinoi spits his Steen stick into a cup, a spittoon or the campfire, gets into bed, and snores. Each place has its own room and bed: home in Sanbi, the four inns (straw on a low frame; a plain room with tonight's hot meal; a private room with a lamp; a four-poster suite) and outside under the stars. A tap or Back goes on at once; otherwise it goes on after a few snores. The screen: `bedtime.gd`; the art: `assets/placeholder/bedtime/` (one sheet per place, tags `spit`, `climb`, `snore`).

**Names** ([#261](https://github.com/Deovandski/Sinoi-the-fisherman/issues/261), [#128](https://github.com/Deovandski/Sinoi-the-fisherman/issues/128)): each town's inns by tier, in `inns.json` › `names`.
- From the World Lore: Waterfall's Longing for Sun Hotel (pearl), Halfway Inn (amethyst) and Above the Clouds Hotel (aquamarine), and the Sleepy Jona guild's beds in Wingarest (amethyst).
- Deovandski (2026-12-04) confirmed that the Broken Knuckle in Forway and the Falling Rock Tavern in Old Fuhrair rent beds (pearl).
- ~~Every other town and tier is `{to-do}` until the series has a name~~: done in [#360](https://github.com/Deovandski/Sinoi-the-fisherman/issues/360). Deovandski settled every town's places to sleep and their tiers on 2026-12-10 ([Deovandski/HusbandOutWorld#176](https://github.com/Deovandski/HusbandOutWorld/issues/176), its World Lore Q&A › Places to Sleep), and `names` now holds them all.
- **A town has only the tiers the lore gives it.** Waterfall has no sapphire inn. Cruro, Aldemeri, Hifuna and Fuhrair keep their one or two cheap places (Deovandski: "good as-is"), and Endlessboil has one camp. Only Forway, Tolerideme, Freeish, Gandew and Sanbi (his home, where he sleeps free) have a sapphire one.
- **The name, then the level** (Deovandski, 2026-12-10: "Put up the names for them in game instead of the name. Have the inn level by the name"): the inn screen shows each inn's own name with its level under it, the night's tile on the road says the inn's name, and the bedtime scene says where he sleeps by name.
- **Named road inns:** the nine the lore puts on the main roads (Long Bridge Rest, North Light Inn, Glowing Harbor Inn, To Bed Inn, Shore Cast Inn, First Steam Inn, Banhia Traveler's Inn, Blocked Road Inn, Dry Wagon Inn) stand at the circle nearest their point on the lore's map (`inns.json` › `road` › `names`). That circle always has an inn, and tonight's choice says its name.
- Debug › **Inns: where they are** lists every inn, the town ones and the road ones ([09](09-world-map.md)), with the road inns' names. Pressing one shows it on the map.

![The Debug menu in groups, Debug › Inns (a town inn, then a road inn on its road), and Debug › Road events (the Blue Wozens' card, then its result on a copy of the save).](img/2026-12-04-debug-road-inns.png)

## Sinoi's Steen habit (built, #435)

Deovandski ([#435](https://github.com/Deovandski/Sinoi-the-fisherman/issues/435)) wanted Sinoi's chewing stick to matter: going without it for a few days should hurt, so the player keeps buying it, even on debt. The World Lore already has it (Research by Deovandski and Claude): **Steen** (`Flora.md`) is a wild, calming herb that Sanbi citizens chew all day, with Cannabis sativa as its real-world twin, and Sinoi is "Steen dependent, he loves the stuff too much. He chews on it all day long" (`Characters.md`). Deo's answers (2026-12-09): follow the lore; he chews by himself each morning; plateau or fade, Claude's call; "sell it everywhere but increase price according to transport in other kingdoms ... 3 pearl for a bundle of sticks that lasts 1 days for someone as heavy usage as Sinoi".

- **Each morning** (every night's sleep) he chews a bundle if he has one. A new game starts with 5.
- **The moment he gets some, if he went without** ([#488](https://github.com/Deovandski/Sinoi-the-fisherman/issues/488); Deovandski, 2026-12-10: "Sinoi needs to consume the steen if he is feeling itchy, and I just bought some from the market"): he chews a bundle at once and is calm again (`Steen.add()`), and the market says "Sinoi chews a bundle at once and calms down" with the days he has left.
- **Days without** pick the stage, after real cannabis withdrawal (it starts 1 to 3 days after stopping and peaks on days 2 to 6):

| Days without | Stage | What it does |
| --- | --- | --- |
| 0 | Calm | nothing |
| 1 | Out of Steen | he grumbles (his mumbles while fishing), nothing else |
| 2 to 3 | Itchy | +0.1 to every fight's difficulty (night adds 0.15) |
| 4 to 6 | Craving | +0.2, a night's sleep gives a bar less, and his hands shake (the box's picture, 1 px) |
| 7 on | Withdrawn | +0.3, a bar less, markets pay 15% less, and his hands shake harder (2 px) |

- **A plateau:** it stops growing on day 7 and never wears off, because Sinoi never quits (lore). Chewing again brings him back at once. Claude recommended the plateau over getting worse until the game is lost, and Deo took it.
- **The price:** 3 pearls a bundle in the Sanbi region, where it grows wild (Forway counts too: it's in every region). Elsewhere a bundle travels from the nearest Sanbi-region place, a quarter of a pearl a circle, rounded up: Tolerideme 4, Deltacross and Flatland 5, Freeish 6, Blood and Ganyrami 7, SweetLake 9. That fits the World Lore (the Pearl tier: common food and beer) and the West March campaign (a day's ration is 2 to 5 pearls, and its rope costs three times as much away from Tolerideme).
- **Where it shows:** a Steen stall in every market (a day's bundle, a week's, and what's on the counter); a chip in Sinoi's row on the map (days of Steen left, or how long he's gone without, orange then red); a chip on a trip when the fights are harder; the road's escape games get harder too.
- **Shaky hands** (Deovandski, 2026-12-12: "Go for it. Seems interesting.", for every game, the Ready ones included): while he craves, the fight box's picture jumps 1 px (2 px when withdrawn) in short bursts, about 0.6 s every 3 to 6 s, in fish fights and the road's games. Only the picture moves; the game reads the finger against where the box really is, so it plays like a shaky hand. Reduce flashing and motion keeps it still. Numbers: `shake` and `tremor` in `steen.json`; code: `FightStage.shake`.
- **Left out:** chewing more than one a day (with chewing automatic, it can't happen).

Rules: `game/scripts/map/steen.gd`, numbers in `game/data/steen.json`, tests in `test_steen.gd`. Debug › Ready-made saves › *A night before Steen withdrawal* starts one night from the plateau.

## Sleep: how long Sinoi stays up (built, #814)

Deovandski ([#814](https://github.com/Deovandski/Sinoi-the-fisherman/issues/814), 2026-12-13): "Sinoi gets more and more tired if he justs eats and fishes. He can stay up for 1.5 days, but after that he gets tired and needs to sleep. If the player keeps pushing SInoi, he drains energy faster and faster, games gets harder and harder and by day 5 Sinoi will collapse. There is a chance for gameover with Sinoi Soul dying rather than waking up if he collapses." Since the restaurants and snacks (#712, #803) let him fill up mid-trip, eating alone could keep him fishing forever; this is the brake.

- **Counted on the Time Keeper,** so it moves only while he plays (fishing, the road, crafting, waiting for dusk), never in real time. **Any night's sleep resets it** (Deo's pick): home, an inn, a camp or campfire, the deck, a wagon bunk. Resting until dusk and waiting for the dawn don't.
- **Stages** (Claude's first numbers, in `sleep.json`):

| Days awake | Stage | Energy goes | Fights |
| --- | --- | --- | --- |
| 0 to 1.5 | Rested | as usual | as usual |
| 1.5 to 2.5 | Tired | 1.25× | +0.05 |
| 2.5 to 3.5 | Exhausted | 1.5× | +0.10 |
| 3.5 to 5 | Delirious | 2× | +0.20, and he looks worn out on the trip screen |
| 5 | Collapse | | |

- The faster drain covers fishing and each circle of the road; the harder fights cover fish and the road's games, on top of Steen and night.
- **Collapse:** wherever the clock reaches day 5 (a trip, the map after crafting or resting), the trip ends and he falls. One roll from the day (the same in every game, #636): **1 in 4 his soul leaves** (Deo's pick), and that's a game over of its own, with Sinoi lying where he fell and a small light rising from him. Otherwise **he wakes the next morning where he is**, rested but on a quarter of his energy, and maybe robbed of part of the balls he carried and maybe a fish short (Deo: "Chance of getting robbed or lost a catch. Will wake up the next day with low energy"). Each is a 1 in 2 chance; robbery takes 20 to 50%.
- **Where it shows:** a "zzz" chip in Sinoi's status (from Tired, orange; red when Delirious), with the days awake; holding it says the stage and how long until he collapses.
- **The game over's words** are Claude's draft, waiting for Deo's say: "Sinoi pushed on through five days without sleep, until he fell where he stood. This time his soul drifted away instead of waking."

Rules: `game/scripts/map/awake.gd`, numbers in `game/data/sleep.json`, the scene `collapse_screen.gd`, tests in `test_awake.gd`. Debug › Story plays both endings of a collapse; Debug › Ready-made saves › *A timehunk before Sinoi collapses*.

## Achievements (built, #136)

Deovandski (2026-12-03): add achievements; Claude makes up the list; a new option on the main menu; trackers implemented; Google Play achievements later.

- **Dev Mode earns nothing** ([#731](https://github.com/Deovandski/Sinoi-the-fisherman/issues/731); Deovandski: "have it so "dev mode" blocks archivements from being earned. Have the dev mode say that while hidding all the buttons, and if the user swipes a "switch" the dev mode unlocks. If the user starts a new game fresh the dev mode locks again since it tied to the saves, not the overall profile. That way the sample saves within the dev mode doesn't affect achievements."). Dev Mode opens locked: Deo's hammock, his words and the GitHub link, then a yellow warning and a **Locked | Unlocked** switch (the sliding `SegmentSwitch`, swiped or tapped, with padlock icons), and none of its groups but **Performance** (Deovandski: "allow performance button outside the lock switch since it does not alter the game in any meaningful way": Show performance only draws frame times). Unlocked, the groups appear, and **this game** earns no achievements: the trackers count into a scratch copy (`play.dev_stats`) that only the first-step quests read, nothing unlocks and nothing goes to Google Play. The switch can't be turned back: a **new game** locks it (`play.dev`, `DevMode`). Every ready-made save is in Dev Mode.

  ![Dev Mode locked, then unlocked for this game.](img/2026-12-16-dev-mode-lock.png)

- **Tabs by type** ([#678](https://github.com/Deovandski/Sinoi-the-fisherman/issues/678); Deovandski, 2026-12-12: "group the achievements by type and have those as buttons on the page that then the user clicks and the related achievements appear below"): the screen has a button for each group, **Fishing, Collection, Money, Road, Life** (they wrap onto a second line on a phone), with the open group's tally under them ("Fishing: 3 of 20") and its achievements below. Each achievement's `group` and the `groups` list are in `achievements.json`. On the home screen the trophy is as wide as the gear across from it, with no count (Deovandski: "Can we have the achievements and settings buttons be the same width? As if we can remove the x/x counter").

- **The list** is in `game/data/achievements.json` (72: 25 to start, 3 with the Roundies, 43 more in #513, Chewy Skin in #690; names and lines are Claude's, so rename, add or cut freely, but keep an id once Google Play has it). One per line in the file, so open PRs don't collide.

| Achievement | How | Play points |
| --- | --- | --- |
| First Bite | Catch your first fish. | 5 |
| Full Net | Catch 50 fish. | 10 |
| Old Hand | Catch 500 fish. | 25 |
| Night Shift | Catch a fish at night. | 5 |
| Hash Hunter | Catch a Hash fish. | 10 |
| Trophy Wall | Catch 10 Hash fish. | 15 |
| Namesake | Catch a Sanbi. | 5 |
| Lukewarm Catch | Catch a Fihi. | 5 |
| Every Fin | Catch every kind of fish. | 40 |
| First Sale | Sell a fish at a market. | 5 |
| Amethyst Purse | Hold an amethyst's worth: 50 pearls. | 5 |
| Aquamarine Purse | Hold an aquamarine's worth: 500 pearls. | 10 |
| Sapphire Purse | Hold a sapphire's worth: 5,000 pearls. | 25 |
| Wanderer | Visit 5 places. | 10 |
| Every Port | Visit every place Sinoi can go. | 40 |
| Long Haul | Travel 100 circles. | 15 |
| Seasoned | Reach level 5. | 10 |
| Master Fisher | Reach level 10. | 25 |
| Bounty Paid | Hand in a Hash bounty at a Forway embassy. | 10 |
| Debt Free | Pay back a Forway loan. | 10 |
| Close Call | Pay back a loan shark. | 10 |
| Royal Treatment | Stay at a sapphire inn. | 15 |
| Under the Stars | Sleep outside. | 5 |
| First Week | Reach day 7. | 5 |
| A Month Out | Reach day 30. | 15 |
| Roundie Friend | Give a White Roundie a fish. | 5 |
| Festival Friend | Give a White Roundie a fish at the festival in Freeish. | 10 |
| Trinket Collector | Get every kind of trinket from the White Roundies. | 25 |
| Prime Catch | Catch a Prime fish. | 5 |
| Prime Time | Catch 25 Prime fish. | 15 |
| Night Owl | Catch 50 fish at night. | 10 |
| Half the Journal | Catch 30 kinds of fish. | 15 |
| Shiny Scales | Catch a shiny fish in Fost Run. | 10 |
| Shiny Shelf | Catch 10 shiny fish. | 15 |
| Legend Landed | Land a legend. | 15 |
| Legend Keeper | Land 5 legends. | 40 |
| Hash Heap | Catch 50 Hash fish. | 25 |
| Any Weather | Catch a fish in every kind of weather. | 15 |
| Storm Rider | Catch a fish in a storm. | 5 |
| Snow on the Line | Catch a fish in the snow. | 5 |
| Four Seasons | Catch a fish in Asa, Paulin, Moacir and Adrian. | 10 |
| Every Trick | Land a fish with every fish game. | 25 |
| Open Water | Go ocean fishing. | 5 |
| Not a Fish | Reel in junk. | 5 |
| Lucky Line | Reel in a treasure. | 10 |
| Every Treasure | Reel in every kind of treasure. | 25 |
| Clean Waters | Hand in 10 junk at a Forway embassy's cleanup. | 10 |
| Handmade | Craft something. | 5 |
| Prime Work | Make a Prime craft. | 10 |
| Jack of All Trades | Make every recipe. | 15 |
| Cold Hands | Fish the snow with Rakuja gel on the reel. | 5 |
| Road Runner | Win 10 land games on the road. | 10 |
| Every Escape | Win every land game. | 15 |
| By the Fire | Grill a fish to a turn. | 5 |
| Hot Meals | Grill 10 fish to a turn. | 10 |
| Eventful | Meet 25 encounters on the road. | 10 |
| Slipped Past | Slip past an encounter with Danger sense. | 10 |
| Saddled Up | Ride an egua. | 10 |
| Sea Legs | Cross the sea on a boat. | 5 |
| Far and Wide | Travel 500 circles. | 25 |
| Haggler | Barter with a Cruro 10 times. | 10 |
| Market Regular | Sell 500 fish. | 15 |
| Bounty Board | Hand in 10 Hash bounties. | 15 |
| Savings | Store balls with Forway. | 5 |
| Top Rod | Own a rod that can land a legend. | 15 |
| Fully Rigged | Own a sapphire rod, reel and net. | 25 |
| A Good Tent | Own the Fost-lit pavilion. | 10 |
| Sharp Senses | Put 5 points into Fish sense. | 10 |
| Old Salt | Reach level 15. | 25 |
| A Hundred Days | Reach day 100. | 25 |
| Made It (hidden) | Reach the good ending. | 40 |

- **Points** (#513, Deo: "I agree with all of it including the point redistribution"): five tiers, by how long or how hard it takes: 5 (it happens while playing), 10 (a little effort), 15 (a goal to chase), 25 (a long haul), 40 (the whole game). 970 of Play's 1,000, so there's room for a few more later. A test fails on a value that isn't a tier.
- **Kinds of goal:** a count (catch 50 fish), a highest value (reach level 10), or a set (`goal: "all"` means every member: every kind of fish, weather, season, fish game, treasure, recipe, land game, sapphire piece). `member` asks for one member of a set (a fish in a storm: `weathers` with `member: "storm"`; the Fost-lit pavilion: `camps`).
- **Hidden** (`"hidden": true`): shows as "Hidden achievement" until it's unlocked, so the good ending stays a surprise. Google Play and Game Center have the same state.
- **Trackers** count the stats behind them in the save (`achievements.stats`), where things happen: a catch (night, Hash, kind, Prime, shiny, legend, the weather, the season and the fish game), junk and treasure on the line, a sale, a bounty, junk handed in, a craft (and a Prime one, and the recipe), Rakuja gel used, a trip between places (circles, places, the boat, the egua), an encounter on the road (met, slipped past with Danger sense, a land game won, a fish grilled), a barter, a bank deposit, gear bought (a rod that can land a legend, the sapphire set, the camps), Fish sense points, a night's sleep (the day, the sapphire inn, sleeping outside), a level, a loan paid off, the purse after anything that pays, and the good ending. `game/scripts/achievements/achievements.gd`. New stats are new keys in that open map, so they need no save version: an old count simply starts at 0.
- **Medals** (#517; Deo, 2026-12-11: "propose icons for the achievements (to use in the game version, but also prep for Google/iPhone version of achievements if needed)", then picked every recommendation): each achievement has a round 32 x 32 pixel medal (`scripts/achievements/medals.gd`). The rim is its points tier in the series' balls (5 Pearl, 10 Amethyst, 15 Aquamarine, 25 Sapphire, 40 gold with sparkles); the middle is a picture the game already has, named by `"icon"` in the data (a fish, junk, gear, a ball, a map icon, the weather, a season), so the illustrator's art shows up in the medals by itself. Round because Google Play and Game Center both cut it to a circle; 32 px because it grows by whole numbers to both stores (x16 = 512, x32 = 1024). The list shows it at 32 px, grey until it's earned (as Play does) and a **?** while hidden; the toast shows it beside the name. Her own medals, when she draws them, replace the game's (`illustrations/achievements/ach_<id>_32.png`).
- **For the stores:** `tools/achievement_store.py` draws the same medals at 512 (Play) and 1024 (Game Center), and writes Play's import zip with the 14 translations; CI keeps it with each Android build. Steps in `docs/BUILDING.md`.
- **Unlocks** show as a short "Achievement unlocked" toast over any screen (the `AchievementToasts` autoload), and stay through a game over.
- **The screen**: "Achievements: N of 71" under Play on the home screen opens the list: unlocked ones lit with their date, the rest dim with a progress bar for the ones that take many steps.
- **Google Play, later**: each achievement has a `play_games_id` (empty) and its Play points. `game/scripts/achievements/play_games.gd` already reports unlocks and progress (incremental for goals over 1) once a Play Games plugin is in the Android export and the IDs are filled in; until then it does nothing. Steps in `docs/BUILDING.md`.

## The calendar (built, #144)

Deovandski (2026-12-03): the game takes place in **1015 A.G.**, starting on **Adrian 39th**, on the Vraki calendar (World Lore, *02 - Time, Calendar & Units*).

- A year is 365 days in four months: Asa (85 days), Paulin (110), Moacir (85) and Adrian (85). Weeks have five days: Freeday, Tollday, Sannday, Gannday and Forrday. Every month is whole weeks, so each starts on a Freeday: Adrian 39th, 1015 A.G. is a Gannday.
- `play.day` 1 is the start, and each night moves it on. Day 47 is Adrian 85th, and day 48 is Asa 1st, 1016 A.G.
- The map's top bar shows the date ("Adrian 39"), and the market writes it the lore's way ("Adrian 39th, 1015 A.G.").
- **Forrday is the rest day: embassies are closed to the public** (lore). The map's embassy button and the embassy screen say so, and it opens again the next day.
- The months are the seasons (issue #154): Asa spring, Paulin summer, Moacir fall, Adrian winter. See "Seasons" below.
- **Ages in 1015 A.G.:** Itanema (born 1012 A.G. Asa 24th) is 3, and Sinoi (born 965 A.G. Asa 12th) is 50. So the loan sharks threaten her, and in the ending take her, rather than kill her (Deovandski, #152 and #274; see Loan sharks).
- Data: `game/data/calendar.json`. Rules: `game/scripts/map/vraki_date.gd`. Tests: `test_calendar.gd`.

### The calendar screen (built, #146)

- The date on the map's top bar opens it; back goes to the map.
- One month at a time, in five-day weeks (Freeday to Forrday; the rest day's column is gold). `<` and `>` step from the start month (Adrian 1015 A.G.) to today's. It opens on today, which has a gold border.
- Each day shows the fish Sinoi caught most that day and how many fish in all, plus the weather: today's where he is, and on past days where he fished. Days before the story starts (Adrian 1st to 38th, 1015) are dimmed.
- Tap a day for its date, weather and every fish caught (fish, quality, size, and "(night)").
- Trip catches now record the game `day`, `place` and `night` (save v22). Fish-test catches and catches from older saves have no day, so they stay off the calendar.
- Code: `calendar_screen.gd`, `ui/calendar_day.gd` (a day), `ui/calendar_day_panel.gd` (a day, opened), `map/day_log.gd` (catches by day). Tests: `test_calendar.gd`, `back_nav`.

### Seasons (built, #154)

Deovandski (2026-12-03): "Because we are [now] implementing the calendar, we will have to activate seasons." The Vraki months are the seasons: Asa spring, Paulin summer, Moacir fall, Adrian winter. The game starts in winter (Adrian 39th).

- **The world map stays the same all year.** A season badge (icon and name) sits at its top left, and pressing it opens the calendar.
- **The fishing backgrounds follow the season.** Every spot has spring, summer, fall and winter versions. The placeholders are recolours of summer: blossom in spring, oranges and rusts in fall (the pines stay green), and bare greys with snow on every top edge and greyer water in winter. Warm Endlessfog gets no snow.
- **Debug › Assets** has a season toggle and a day / night toggle at the top; every preview below follows them. It starts on the game's own season. Night is the game's night tint until night art exists (#48). Debug › Sounds shows everything, as before.
- **Seasons change the fish and the weather** (issue #160; Deovandski: "Yes"). Each fish has a season factor in `fish.json` (`seasons`; Claude's first guess):

| Fish | Spring | Summer | Fall | Winter |
|---|---|---|---|---|
| Karkoi | more (1.3) | more (1.2) | as usual | fewer (0.6) |
| Bagnazu | as usual | more (1.4) | a few more (1.1) | fewer (0.5) |
| Magatum | as usual | more (1.5) | more (1.2) | few (0.4) |
| Sanbi | a few fewer (0.9) | as usual | as usual | more (1.4) |
| Fihi | as usual | as usual | as usual | more (1.2) |

  Hash fish keep to the night and don't follow the seasons. The weather's odds change too (`weather.json` `seasons`): rainier springs, clearer and stormier summers, foggy falls, grey winters, and in winter most of the rain falls as **snow** (not on the islands, in Endlessfog or in the desert). Snow makes fights a little harder (+0.06), brings more Sanbi and Fihi, and keeps the Bagnazu away; flakes drift over the scene. A place's map pop-up says what the season does ("Winter: More Sanbi, Fihi. Fewer Karkoi, Bagnazu, Magatum.").
- **The fight box follows the season too** (issue #173; Deovandski: "add season palette coloring to the minigames as well"). A shader on the box recolours every minigame. The box's water is teal in spring, a dark sunny orange in summer, wine-red in fall and a dark purple in winter (Deovandski: "more orangy/sunny but dark for summer. More dark purply for winter"); leafy greens go fresher in spring, orange in fall and grey in winter; a light tint goes over the rest (gold in summer and fall, purple in winter, pink in spring). The fight's signal colours (good, bad, the target, touches) never change, so play reads the same all year. The numbers are in `fight_modes.json` (`box` › `seasons`). Debug › Fight box and Debug › Fish fights have a season button (top right of the scene) that switches the background and the box together; they start on the game's own season.
- Code: `Seasons` (`scripts/map/seasons.gd`), `FishingScene.season`, `FightStage.season` (`shaders/season_box.gdshader`). Art: `bg_<spot>_<season>_<layer>` (`tools/mock_art.py`, `season_layers()`).

### White Roundies, a winter visitor (built, #161)

Deovandski (2026-12-03): "a special event on winters where a mammal that comes from the south will appear on the shore and Sinoi will be able to give it fish in exchange for trinkets... There's an entry about it on #HusbandOutWorld lore."

From the series (World Lore, Beasts: **White Roundies**; art in `Illustrations/Beasts/White Roundies.png`): gentle, very intelligent seal-like mammals from Whiteland in the far south. In winter they come up to the shores of Freeish, and sometimes as far as Sanbi, to eat fish. They can't speak Vraki but understand actions; "they might seem to exchange items randomly, but the better the meat, the higher chances they will try to payback the goodness." Rubbing their belly makes the hair on their neck rumble like a purr.

- **When and where:** only in winter. Each day there's a 60% chance one is on the shore at Freeish, 25% at Sanbi and Endlessfog, and 15% at Triangle, the same all day. Endlessfog and Triangle came from the World Lore (City.md; Deovandski, 2026-12-04, [#268](https://github.com/Deovandski/Sinoi-the-fisherman/issues/268): "yes"); Triangle's people keep their distance, and its Roundie screen says so. The place's map pop-up then shows "A White Roundie is on the shore!", which opens its screen.
- **Giving fish:** pick a fish from the backpack. It eats up to three a day. A fish worth v pearls brings a trinket back with a 30% + 2.5% × v chance (95% at most), and better fish make the rarer trinkets likelier. Tap the Roundie to rub its belly: it purrs (a rumble), and nothing else happens.
- **Trinkets** (all from the lore): a cocona shell (3 pearls), a Steen stick (4), a Winga feather (12), a White Roundie hair strand (40; Nari Gel is made with these) and an old sigil (90; made before 987 A.G., collectors' items). They're listed on Sinoi's screen, and any market buys them one at a time; Forway takes its share while you owe it.
- **Achievements:** Roundie Friend (feed one), Festival Friend (feed one at the festival) and Trinket Collector (every kind of trinket).
- **The White Roundie festival** (issue #164; the lore: "there's a whole festival around their arrival in Freeish Kingdom you cannot miss out on"). It starts on the first Forrday after the White Roundies show up in winter (Deovandski, 2026-12-04, [#272](https://github.com/Deovandski/Sinoi-the-fisherman/issues/272): "Whenever the White Roundies start to show up... In the game we can have that first Forrday"), and lasts five days. Every month starts on a Freeday, so that's Adrian 5th to 9th; the first one is Adrian 5th, 1016 A.G. (day 332). Until #272 it was Adrian 1st to 5th, Claude's guess. During it a White Roundie is always on Freeish's shore, eats up to six fish a day, and pays back more often (+20%). Freeish's map pop-up says when it starts (from 20 days out) and that it's on; the calendar marks its days with a gold pennant.
- **Heads-ups** (Deovandski: "20 days before it happens then again at 10"): "Word from Freeish" opens on the map 20 days before and again 10 days before, once each (`play.news_seen`). One missed while away (asleep at an inn, travelling) still shows while it's inside its window.
- The odds, the three a day and the prices are Claude's first guesses, in `game/data/roundies.json`. Rules: `game/scripts/map/roundies.gd`; screen: `roundie_screen.gd`; art: `characters/white_roundie` (idle, eat, purr); sound: `sfx/rumble`; tests: `test_roundies.gd`. Save v24 (`play.trinkets`, `play.roundie`).

## Weather (built, #145)

Deovandski (2026-12-03): weather changes fishing; some fish are easier, some harder, some don't show up at all and others are more likely to bite. Sensing the next days' weather belongs to Fish sense (#147).

- Five weathers: **clear, cloudy, rain, storm, fog**. Each game day every place has one, the same all day, drawn from the day and the place's climate, so reloading or looking again never changes it.
- **Climates:** by the game's own climates (`weather.json` › `climate_of`: the Sanbi coast, the islands, the north lakes and the west, the old price regions, kept for the weather when the markets moved to the lore's regions in #268), with places of their own: Triangle's stormy coast, Endlessfog (mostly fog), and the desert (Gandew, Sundeath: nearly always clear). The rest use `default`.
- **Effects** (Claude's first guess, to tune in `game/data/weather.json`):

| Weather | Fights | More | Fewer | None |
|---|---|---|---|---|
| Clear | as usual | | | |
| Cloudy | as usual | Magatum, Sanbi | | |
| Rain | a little harder (+0.03) | Karkoi, Bagnazu | Magatum | |
| Storm | harder (+0.12) | Sanbi, Hash fish | | Magatum, Karkoi |
| Fog | easier (-0.05) | Hash fish, Fihi | | Magatum |

- "Harder" adds to every fight's difficulty, the same way night does. If the weather keeps every fish of that water away, the trip falls back to the usual fish.
- **Where it shows:** the map's top bar has today's weather icon for where Sinoi is; a place's pop-up shows it as chips (#284; held, it says "Storm today. Harder fights. More Sanbi, Hash fish. No Magatum, Karkoi."); the trip's title names it, and the scene shows it (rain streaks, a darker storm with the odd lightning flash, drifting fog, a grey cloudy tint), stopping above the fight box.
- The weather follows the seasons (issue #160): see Seasons above.
- Data: `game/data/weather.json`. Rules: `game/scripts/map/weather.gd`. Drawing: `game/scripts/ui/weather_overlay.gd`. Tests: `test_weather.gd`.

### Weather and season chips (built, [#284](https://github.com/Deovandski/Sinoi-the-fisherman/issues/284))

Deo, 2026-12-05: "there's too much text on the more magtun, more Sanbi. Fewer Sabala. Also, winter info already exists on the bottom so we don't have to say winter again, just have the icon and The icon of a green arrow up or red arrow down and the icon of the fish." He picked option C, chips ("Perfect idea!"), and asked for fish not caught yet to stay dark "unless sinoi sense is high enough", and for the same rows on the other screens.

- **A chip row** (`FishChips`, `scripts/ui/fish_chips.gd`) is the weather or season icon with no word (the bottom bar names them), then a small tile per fish: its 12 px marker with a badge in the corner.
  - A **green ▲** means more of it, a **red ▼** fewer, and a **grey ✕** none.
  - A **hook** chip means the weather changes the fights: a red ▲ for harder, a green ▼ for easier.
  - The "Hash fish" group uses the Hash Sanbi's marker.
- **Dark until known:** a fish Sinoi hasn't caught is a dark silhouette, unless his Fish sense covers it (`Skills.sensed`, the same order as Fish sense's fish).
- **Hold a row** (hold to explain, #247) for the full sentence ("Storm today. Harder fights. More Sanbi, Hash fish. No Magatum, Karkoi."). When nothing changes, the row just says "Fish bite as usual." beside the icon.
- **Where:**
  - A place's pop-up: today's weather row and the season row, replacing the two sentences.
  - The fishing screen: both rows at the top left of the scene, across from Fish sense's badges. The rows take the room beside them before wrapping, and in landscape they can reach over the sky above the fight box when each fits on one line there; Fish sense moves under them when a full row wouldn't fit beside it ([#672](https://github.com/Deovandski/Sinoi-the-fisherman/issues/672); Deovandski: "Chips should keep using more horizontal space when there is instead of wrapping"). The scene no longer writes the place's name (the header has it), and the header no longer says Day or Night (the Time Keeper does).
  - The calendar: a day Fish sense reaches shows that day's weather chips.
  - "Sensed ahead": each day's icon explains itself when held.
- **Only the ▲ fish on the map and a trip** ([#494](https://github.com/Deovandski/Sinoi-the-fisherman/issues/494); Deovandski, 2026-12-10: "On both world map and play, don't show tickets for fishes with a negative marker. Only do the positive one because there's too many chips on screen"; a winter trip at Freeish showed 4 green ▲ and about 20 red ▼). A place's pop-up and the fishing screen show only the fish there will be more of, and the hook when the fights change (`FishChips.new(…, true)`); the ▼ and ✕ fish are left out, and holding the row still gives the whole sentence. A season row with no ▲ fish isn't shown; the weather's row keeps its icon. The calendar's rows still show every fish.

  ![Only the ▲ fish: a place's pop-up in winter and a winter trip.](img/2026-12-10-positive-chips.png)
- **A trip's chips are the spot's fish** ([#800](https://github.com/Deovandski/Sinoi-the-fisherman/issues/800); Deovandski, 2026-12-13: "On the fight screen, we only show the fish chips that are up to the location we are fishing right now"): the weather's and the season's rows on a trip list only the fish that can bite at that spot now, the same pool the next bite comes from (its place, kind of water, zone at sea and the hour, with #796's other hour where nothing of the hour lives; `Trip.changes_here`). A row with none left is hidden, unless it changes the fights. Like the map's rows (#785).
- Rules: `Weather.changes()` and `Seasons.changes()`. Tests: `test_weather.gd`.

![Chips: Cruro's pop-up (cloudy and winter rows), Tastyleaf's (rain with the hook, winter), a sensed clear day in the calendar, and the fishing screen.](img/2026-12-05-fish-chips.png)

**On the map, under each place's name** ([#785](https://github.com/Deovandski/Sinoi-the-fisherman/issues/785); Deovandski, 2026-12-13: "The fish chips, can we move them under the location they appear in in the world map? Right below a travelable spot name? I think that makes way more sense than having it under city card. And just the fish chips, not the weather/season info as that appears when the user clicks the chip of the fish"). His picks: every travelable place, and one row each, no repeats. Under every place Sinoi can go and fish, the map shows today's fish biting more there, from its weather and the season, each fish once and only fish that live there (`MapFish`). Tapping one opens its pop-up, priced at that place's market, with the weather or the season as the reason. The weather's and the season's rows left the place's card; only a weather that changes the fights (a storm's harder ones) keeps its icon and hook there. **With a controller** ([#789](https://github.com/Deovandski/Sinoi-the-fisherman/issues/789); Deovandski: "instead of a step by step thing, it opens the fish chips within a city as a group"): **Today's fish** (X, or F on the keyboard; remappable in Settings › Controls) opens the picked place's row in a panel (`MapFishPanel`), where the d-pad moves between the fish and A opens one.

### Notices as chips (built, [#305](https://github.com/Deovandski/Sinoi-the-fisherman/issues/305))

Deo, 2026-12-05: "For the 'market buys hash fish....' And any other place that would cause a similar notification, let's have it be the same chip style and below the season." Then he picked B (grouped rows), the Hash chip at Sinoi's place too ("for consistency"), money owed as chips with an "orange/red call-out", and option 3 for the trip's numbers.

- **The rows** (`NoticeChips`, `scripts/ui/notice_chips.gd`). They sit under the weather and season rows in a place's pop-up. Each row is led by a group icon, and shows only when it has something.
  - **The place** (a pin):
    - A Hash market (the Hash marker with a gold ▲).
    - The White Roundie festival (a gold pennant with a dot while it's on, or **13d** to go).
    - A White Roundie on the shore. A tap opens its screen, in place of the old wide button.
    - At another place, the waters it has. A place with none shows a hook with a grey ✕, at his own place too.
  - **Sinoi** (his face): ~~in the pop-up at his place~~; since [#476](https://github.com/Deovandski/Sinoi-the-fisherman/issues/476), at the top left of the map (below).
    - The inn's buff (a gold steaming bowl).
    - What he owes, as call-outs: Forway in orange (**100**), and the region's loan shark in red (**55**) with the days left (**3d**, red on the last day or when late).
  - **The senses** (the eye): the weather ahead, then the fish he senses by day and at night (after the day and night icons), with whether the school is mostly young or adult. A sensed fish opens its fish pop-up (#290).
  - **The road** (the map's chevrons), under the way there: the circles and nights as an icon and a plain number each (the nights turn gold when walking adds some), and Danger sense as a chip (the number of encounters in red, or a green ✓).
- **A tile** is a 9 px icon in a framed box, with a corner mark (▲ ▼ ✕ ✓ or a dot) or a short number in 3 x 5 pixel digits beside it. Its tone (gold, orange or red) colours the frame and the number.
- **Tap or hold** a tile for the sentence it replaced: the same words, one source. A money call-out shows the amount in balls.
- **Elsewhere:** the calendar's festival line is a pennant chip. Its "Fish sense: Cloudy at Sanbi." became the eye before the weather chips, with that sentence on hold. The inn's buff line is the bowl chip.
- **Kept as words:** the warnings by a button (out of energy, a trip costs more than he has, the embassy lends), "No way there from here", why Sinoi won't go somewhere, the way's line under the travel reel, and the other screens' own story text.
- Tests: `test_notice_chips.gd`.
- **Sinoi's status at the top left** ([#476](https://github.com/Deovandski/Sinoi-the-fisherman/issues/476); Deovandski, 2026-12-10: "Let's remove all Sinoi status from the city/kingdom panel and put it on top left. If a status is bad Sinoi appears on the top left and the chips appears to the right of him since there could be multiple status."):
  - His row left the place pop-up. It shows at the top left of the map, his face and then his chips (his Steen, the buff, what he stored), wrapping under him.
  - It only shows while one of them is bad news: his Steen running out or gone.
  - **It flashes, and it's on the fight screen too** ([#640](https://github.com/Deovandski/Sinoi-the-fisherman/issues/640); Deovandski, 2026-12-12: "Sinoi status should appear on the fight screen as well, but flashing upper left. Have it flash on all screens as well to call out attention"). While it shows, its frame flips between red and orange every half second, starting on the worst chip's colour (never on and off: [#670](https://github.com/Deovandski/Sinoi-the-fisherman/issues/670); Deovandski: "Sinoi warnings should flip between a red and orange border instead of yes/no border"), on the map and at the top left of the trip screen, above the weather and season chips. With Reduce flashing and motion on ([#610](https://github.com/Deovandski/Sinoi-the-fisherman/issues/610)) the frame stays on the worst chip's colour instead. It's one reusable part, `SinoiStatus` (`scripts/ui/sinoi_status.gd`), so both screens show the same chips.

    ![Sinoi three days without Steen: his status at the top left of the map and of the trip screen, lit and dim](img/2026-12-12-sinoi-status-flash.png)
  - **No debt on it** (Deovandski, 2026-12-10: "Don't show debt info on the Sinoi panel. Have the forway/Loanshark display that instead"): what he owes and the days left are on the two cards, in a band along their bottom.
  - **The cards at the top right:** the loan sharks' danger card is smaller (30 x 41, with what he owes the sharks and the most urgent loan's days along its bottom: **650 -2d**), and **Forway's card** sits under it while he owes Forway, with what he owes and the notice's days left (**460 12d**; **!** once called in) (Deovandski: "We need a forway debt status as well, so reduce the loan shark warning on top right and have the forway below it"). A Forway guard under a meter of what he owes against the 3x limit: green, orange past the notice's 2x. Its edge is gold, orange once the notice has come, and a pulsing red once Forway has called the debt in. Tap or hold it for where the loan stands (`ForwayCard`).
  - The place pop-up stays clear of both: it opens under the status row, and slides left while it's beside the cards.
  - Debug › Ready-made saves has **Behind on Forway and a shark**, to see it all.

  ![Behind on Forway and a shark: Sinoi's status at the top left, the smaller shark card and Forway's under it, and the pop-up clear of them; and Forway's notice alone](img/2026-12-10-sinoi-status.png)

![Notice chips: Freeish at the festival (Hash market, festival, a White Roundie, the buff, Forway and a loan shark), Freeish from Forway (13 days to the festival, the road's 12 circles, 12 nights and an encounter), the same in Arabic and in German.](img/2026-12-05-notice-chips.png)

### The fish pop-up: Sinoi says it (built, [#290](https://github.com/Deovandski/Sinoi-the-fisherman/issues/290))

Deo, 2026-12-05: "Now when the user presses on a fish show a popup explaining about the fish in question." Of the three proposals he picked C: "Sinoi says it!"

- **Tap a fish chip** to open its pop-up (`FishPopup`, `scripts/ui/fish_popup.gd`). A quick press is a tap. A press held past the hold time, or a finger that slides, isn't a tap, so **holding the row** still explains the whole row. Tapping the **hook** chip explains the row too.
- **Sinoi** stands at the top (his fishing sprite's idle loop) with a speech bubble. He mumbles a line in his Vol. 2 voice that fits the chip: `fish_more`, `fish_fewer`, `fish_none` or `fish_unknown` in `sinoi_lines.json`. His slur is only flavour: every fact is in the card under him.
- **The card** has:
  - The fish's 32 px art, its name and where it's found.
  - Once caught, the Journal's lore teaser.
  - For a fish only Fish sense covers, the Fish sense line.
  - One coloured line for every chip row beside it that names the fish ("Winter: fewer bite", "Cloudy today: more bite").
  - Today's price at that place's market ("Sells here today: 7 to 18"), when the market buys it.
- **A dark fish** (not caught, and Fish sense doesn't cover it) stays "???" with its silhouette and no price: "Catch it, or grow Fish sense, to learn more."
- **Journal** opens the Journal scrolled to that fish, with its card ringed in gold, and the Journal's Back comes back. On the fishing screen there's no Journal button, because leaving would end the trip. **Close**, a tap outside, or Back (#108) shuts the pop-up.
- **Where:** a place's pop-up on the map (priced at that place), the fishing screen and the calendar, which are everywhere the chips are. Other fish pictures (the market, the backpack) don't open it yet.
- Tests: `test_fish_popup.gd`.

![The fish pop-up: a caught Sanbi on Sanbi's map pop-up, an uncaught Fihi ("???"), a Magatum on the fishing screen (no Journal button), and the Sanbi in Arabic (mirrored; the new words are still English).](img/2026-12-05-fish-popup.png)

### Sensing the weather ahead (built, #147)

- Fish sense now also senses the weather: each point (and an inn's sense bonus) adds one more day ahead, up to 10 (`forecast_days` and `forecast_max` in `skills.json`). With no points Sinoi only knows today's weather.
- A place's map pop-up shows "Sensed ahead:" with an icon for each day; hovering one gives its date and weather.
- The calendar shows those days' weather where Sinoi is, and tapping one says what it does to the fishing ("Fish sense: Cloudy at Sanbi. More Magatum, Sanbi."). The `>` button reaches next month once the forecast does.
- Sinoi's screen says how far ahead he senses it.
- Rules: `Skills.forecast_days()` and `Skills.forecast()`. Tests: `test_skills.gd`.

## The True Sanbi King (built, #690)

Deovandski (2026-12-12): "True Sanbi King will never 'fight' Sinoi. If the user catches 100 Sanbi fish, and filled his journal with all species, then let's have a special encounter with the True Sanbi King … after this event happens, Sinoi will get a 'True King's blessing' that will give him a boost to all Sanbi fish quality." His answers on [#690](https://github.com/Deovandski/Sinoi-the-fisherman/issues/690) (2026-12-13) set the rest.

- **When:** 100 Sanbi caught in all (the Sanbi and the Hash Sanbi, from the Journal's totals) and every species in the Journal. "Every species. Hash and legendary are variants of the fish. Just like the Shiny variant", so a species is any fish but a Hash variant. Then his **next bite on the Sanbi ocean** is the King, **any time** of day, once per game.
- **The scene** (`TrueKingScene`, four pictures in `placeholder/story/`): the float goes still, the shadow rises, far bigger than the boat, and its eye and grin clear the water, to the endings' dark music (Deo: "Yes! Just like the endings"). The King says the novel's own lines ("Humans taste good." "Old humans taste the best! Hmmm… chewy skin!"), then the deal for Sinoi's skin when his soul goes back to the sea, and Sinoi mumbles the promise back (two lines written for the game, approved by Deo on 2026-12-13: "Yes!"), as Deo asked: "with the promise Sinoi will give his old rubbery skin to the True King as well when he soul dies." Lines and their sources: `data/true_king.json`.
- **The gift:** the Sanbi that bites at once, a sure catch at Prime and always a big one, the deal's "dumb young one" (Deo: yes, and "Yes!" to always big).
- **The blessing:** every Sanbi he lands after it (the Hash Sanbi, a legend and a shiny one too) is a quality step better, never past Prime (`CatchReward` `quality_step`). "Only Sanbi. True King despises Dock Sanbi because it's a worthless fish, off-branch from his genetics." That goes into the World Lore too ([HusbandOutWorld#244](https://github.com/Deovandski/HusbandOutWorld/issues/244)).
- **Kept:** the save's `true_king` (the day and time he met him), outside `play`, so a game over keeps it, like the styles. The Journal gets the King's page, marked **Met, not caught**; Sinoi's screen shows the blessing; the hidden achievement **Chewy Skin** (25 points, the last that fit under Google Play's 1,000) counts it.
- **Debug:** Story › The True Sanbi King plays the scene; the ready-made save "Three Sanbi before the True Sanbi King" has every species and 97 Sanbi.
- Rules: `TrueKing` (`scripts/map/true_king.gd`). Tests: `test_true_king.gd`.

## Places hold their own items (idea, later)

Deovandski (2026-12-02): certain places hold certain items, another reason to travel. A tackle shop that only Cruro has, a bait only sold at Deltacross, a treasure only found off Endlessfog. Comes with gear ([#45](https://github.com/Deovandski/Sinoi-the-fisherman/issues/45)).

## Gifts, quests and bonds (replaced)

**Replaced** (Deovandski, 2026-12-13): "We shifted over to the heart system and selling to merchants etc. We could have built more story and characters, but decided to not go down that path because Sinoi is a lone wolf type."

**Who gives quests (decided 2026-12-13, [#732](https://github.com/Deovandski/Sinoi-the-fisherman/issues/732)):** not people's requests ("already have that", and Sinoi doesn't care for requests). Quests come from the **Quests list** in the Journal ([#723](https://github.com/Deovandski/Sinoi-the-fisherman/issues/723)): the game adds them from what already happens (a legend rumour, [#728](https://github.com/Deovandski/Sinoi-the-fisherman/issues/728); the stranger who borrows money), and the player pins them, adds their own (a step toward an achievement, or a free goal) or ignores them. Nothing is required and nothing expires in real time: "The idea of the game here is to not got rail the user towards something. It should let them explore." Gifts survive in one place: Itanema, at the new Home in Sanbi ([#729](https://github.com/Deovandski/Sinoi-the-fisherman/issues/729)). The whole engagement review, with what was turned down and why, is in [research/2026-12-13-engagement-mechanics.md](research/2026-12-13-engagement-mechanics.md).

What follows is the old idea, kept for the record.

Deovandski (2026-12-02): to unlock some things, give **treasures** (found while fishing) and/or fish to specific people.

- Everything in a store can **always be bought outright** with pearls.
- Gifts and quests **raise the bond** with a person and **lower their prices**.
- **Cosmetics** unlock only through bonds.
- Errands can send Sinoi far from home. Sinoi would normally stay around the Sanbi Kingdom; giving the player control of him is where the game takes liberties. Example from Deo: Queen Neferteri asking him to do something. (The World Lore's Notable People lists Queen Neferteri Sanbi Royal as the runaway heir of Sundeath's Pharaohs, which would make a Sundeath errand fit.)

## Quests

**The Quests list (built, [#723](https://github.com/Deovandski/Sinoi-the-fisherman/issues/723))**, from the Journal's bottom right (a gold dot there, and on the map's Journal button, while a quest has news). Rules in `Quests` (`scripts/map/quests.gd`), the list in `QuestsList` (a page of the Journal since #826); the save's `play.quests` (version 62).
- **Kinds:** the stranger's **blood contract**, added (pinned) when Sinoi lends to him, and told on the quest when it falls due: kept ("collect it at any Forway embassy", then done once collected) or broken (Deovandski on #723: "If the person pays or not, is notified on the quest, not on the embassy screen"; the embassy keeps only its Collect button). A step **toward an achievement**, picked in the builder from those not unlocked yet, with a bar toward its goal, done when it unlocks. **The player's own goal**, written in the builder, done when they say so. Word of a legend from the road (#828, the road half of #728) is a quest of its own; the inn and restaurant rumours are still to come.
- **Pin, Done, Remove:** pinned quests come first, finished ones last; any quest can be removed ("the option to ignore quests"). Nothing expires in real time.
- Not yet: tracked quests at bedtime (the end-of-day ledger's pointers), left for a later ask.

**A page of the Journal, tracked on the map and while fishing** ([#826](https://github.com/Deovandski/Sinoi-the-fisherman/issues/826); Deovandski, 2026-12-13: "Have it be part of the switch like Fish/Merchants. It appears by default. Remove the option for custom goals/your own goals as supporting that whole custom system is simply too much for this game. On the 'Towards an achivement' only show locked achivements, and also show a progress bar on the right side of the button. Allow the user to track up to 5 quests (by selecting a active quest and having it highlight) then it will appear on the main world map and fishing combat screens").
- **Quests is the Journal's first page** (Quests | Fish | Merchants), open when the Journal opens; the Quests button and its pop-up went (`QuestsList`). A fish asked for from its pop-up still opens the Fish page.
- **No goals of the player's own.** Quests come from the game (the stranger's contract) or from an achievement the player aims at: **Add a quest** lists only the achievements still locked, each with its medal, its name and, on the right, a bar over "n / goal".
- **Track up to 5** (`Quests.MAX_TRACKED`): the pin on an open quest's right lights it gold ("Tracked"), pressed again it stops (#830, Deovandski: "Let have a \"pin\" icon on the right side to highlight and track quests. Remove the on click to track as it does not work with the scroll": a tap on the card itself tracked a quest whenever a drag to scroll ended on it, so the card takes no tap now); a sixth says to stop one first. Pin became track (the save's `tracked`, version 64). A new contract or achievement quest starts tracked while there's room.
- **A new game's first steps** ([#840](https://github.com/Deovandski/Sinoi-the-fisherman/issues/840); Deovandski: "Catch a fish. Sell a fish. Go to sleep. Those 3 quests basically stablish the barebone of the game. Once those 3 quests are done, we display a pop-up"): a new game hands out three quests, tracked: **Catch a fish**, **Sell a fish** and **Go to sleep** (at home, at an inn or on the road). Each is done when its counter moves past where it stood when it was handed out (fish caught, fish sold, when he last woke), so a counter carried from an earlier game doesn't tick it off. Once all three are done, the map says so once: "What to do next? The world is yours! Unsure? See the quests!", with a Journal button and the usual X.
- **First catch guidance** ([#724](https://github.com/Deovandski/Sinoi-the-fisherman/issues/724); Deovandski: "The game itself will not have first week goals. But, we're going to implement something small from this. On the first startup of a new game, the fish button within Sanbi will be flashing yellow So that we are guiding the user to just go fish. And then once they're done catching their first fish, we're going to give a pop-up "Fish until you drop" or " Go to the market" or "sleep" And then from there we just let the user "loose""). In a new game, Sanbi's **Go fishing** button glows yellow on and off (steady yellow with Reduce flashing and motion) until his first trip. After his first fish, a card says "Your first fish! What's next is up to you." with three tiles: **Fish** (the trip goes on), **Market** (the trip ends and the map opens on the market's menu) and **Sleep** (to bed), the Go fishing button's glow going round them in turn ([#854](https://github.com/Deovandski/Sinoi-the-fisherman/issues/854); Deovandski: "Can we just have the text say "Fish", "Market", "Sleep" and cycle the highlight through them, same one used on the fishing on the game start screen"; they said "Fish until you drop" and "Go to the market" at first; `Glow`, steady with Reduce flashing and motion). It comes once per game (`FirstCatch`, `play.guide`), and Dev Mode's ready-made saves skip it. They line up with the first steps above: catch, sell, sleep.

  ![Left: a new game's Go fishing button in Sanbi, glowing. Right: the three suggestions after the first fish.](img/2026-12-16-first-catch.png)

  ![The first fish card's tiles, Fish, Market and Sleep, with the glow on Fish, then Market, then Sleep.](img/2026-12-16-first-fish-tiles.png)
- **The tracker's progress is LEDs** ([#830](https://github.com/Deovandski/Sinoi-the-fisherman/issues/830); Deovandski: "Instead of showing numbers, have a spectrum white led bar that fills up. The idea is to use small space. On Large screen we show the numbers and and bar", after the Deovandski site's LED painting): a row of round white LEDs (`LedBar`, lit white with a soft glow, grey when off) under each quest's name on the map, and beside its icon on the fishing screen; a large screen (landscape) adds "3/10" beside them. The fishing screen's card has no heading and stacks its quests one under another, as tall as it holds ("the quest layout is using up too much space on the fight screen"; "have the quests being tracked verticall stacked always"). The Journal's cards keep their bar and numbers: they have the room.
- **Where they show** (`QuestTracker`): on the world map, a card under Sinoi's cards on the left, a row per quest (icon, name, "n/goal"); a tap opens the Journal. On the fishing screen, a compact card at the top right of the scene, under the chips and Fish sense: each quest a chip (icon and "n/goal"), held to read it, so it stays clear of the Time Keeper. **A quest with no count gets a single light** ([#855](https://github.com/Deovandski/Sinoi-the-fisherman/issues/855); Deovandski asked why a new game's quests showed no text there, picked "Icons, plus a check", then: "Instead of a check, use a single off/on light"): one LED beside its icon, on the fishing screen and the map, off until it's done. A new game's first steps stay on the tracker once done, their lights on, and leave it together when all three are done.

  ![The fishing screen's quest card in a new game: Catch a fish done, its light on; Sell a fish and Go to sleep still off.](img/2026-12-16-quest-lights.png)
- **Names on the fishing screen when there's room** ([#859](https://github.com/Deovandski/Sinoi-the-fisherman/issues/859); Deovandski: "On the quests, there seems to be enough space to show the text on the quests in the fight mode"): the fishing screen's card shows each quest's name over its LEDs, as the map's does, when it fits: as wide as the map's card (84, 104 on a large screen), clear of Sinoi's battery and status at the left, and with its quests above the Time Keeper (first an estimate, then a check once the names have wrapped). Otherwise it stays the icons. On a 201-wide phone the names show; on the narrowest (180 x 320), in landscape and in Arabic (where the card sits over the battery's side) it's the icons.

  ![The fishing screen on a phone with five tracked quests, their names showing above the Time Keeper.](img/2026-12-16-quest-names.png)
- **Dev Mode › World › Journal** (Deovandski: "here all possible quests will be active. Show an id per quest as well"): the button is the world map's Journal icon, and its Quests page shows every quest there can be (a step toward every achievement, the stranger's contract out, kept and broken) on a copy of a fresh game, each with its id (`#12 trophy_wall`). The player's save is never touched (`Quests.every_quest()`).

## Places with nothing to do yet

Gandew, Hifuna and Bahyum have no water to fish (Sundeath fishes the Midridge Ponds since [#708](https://github.com/Deovandski/Sinoi-the-fisherman/issues/708), and Endlessboil is a fishing spot) (Bahyum: Deovandski, 2026-12-02; Sinoi fishes from Tolerideme instead). They stay on the map, but Sinoi never goes to any of them, or to Fuhrair, Old Fuhrair or Endlessboil: too dangerous, too cold or too hot ([#200](https://github.com/Deovandski/Sinoi-the-fisherman/issues/200), [chapter 09](09-world-map.md)). Something to do there comes later (errands, above).

## Restaurants: energy back mid-trip

Deovandski (2026-12-13), on whether energy can be raised mid-trip by food or gear: "Food and gear. Both. Let's create a restaurant option, and have different places offer different options from the world lore." ([#712](https://github.com/Deovandski/Sinoi-the-fisherman/issues/712))

- A town's pop-up has **Eat** beside Sleep and Craft, where the town serves food: its own dishes from the World Lore's Food/Drink lists (`game/data/restaurants.json`). Villages and fishing spots have no restaurant.
- **Eat here:** energy bars back now, never past his full energy. Forway's Wooly Filet Mignon fills him up.
- **Take away:** a snack goes in the backpack as a piece (`food_<dish>`) and he eats it during a fishing trip with the trip screen's **Eat** button (between bites, never in a fight). Markets never buy food.
- **The gear that feeds him:** Waterfall's Finger Cake Pack, a leather package of six (68 pearls, the lore's price), feeds him six times and stays in the backpack once empty; Waterfall refills it for 42 (the lore's refill price).
- Prices are the lore's where it gives one; the rest, and every dish's energy, are first guesses to tune in play.
- Rules: `Food` (`scripts/map/food.gd`), `RestaurantPanel`. Tests: `test_restaurants.gd`.

## Save

The `play` section of the save ([save format](../SAVE_FORMAT.md)): whether the intro was seen, the game day, energy, the trip in progress (place, kind, spot, day or night), the play backpack (kept apart from the Backpack test's, with each fish's catch data), the loans (Forway, the loan sharks, bounties handed in, Itanema), whether the game is over, Sinoi's XP, level and skills, and an inn's buff. The music and sound effects volumes are in `settings`.

## Still open

- What treasures are for, beyond selling them (ask Deo as gear and people come in).
- Who gives quests: **settled** on 2026-12-13 (#732): the Quests list and rumours, not people's requests (see "Gifts, quests and bonds" above).
