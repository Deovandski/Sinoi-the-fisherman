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
| Debug screen | Dev Mode › **Fish games** | Dev Mode › **Land games** |

- **One engine.** A land game runs on its **engine**, with its own name, hint (written about Sinoi or his boat) and tuning. A land game's `tuning` replaces the engine's values for that game only, so the two kinds are tuned apart (a test checks it).
- **Land engines only** ([#733](https://github.com/Deovandski/Sinoi-the-fisherman/issues/733); Deovandski approved it on 2026-12-13): every land game runs on a `land_only` engine, never on a fish game. See "Land-only engines" below.
- **The sea counts as "land" here** (Claude's proposal; Deovandski said yes on 2026-12-24): a land game is anything off the line, so a boat outrunning smugglers is a land game too.
- **The same touch rules** bind both: touch first, at most two fingers, one-handed at the start.

## The first six land games

| Land game | Engine | On the road |
| --- | --- | --- |
| Run for It | Leap Run (Trail Climb since #733); Ride for It on his Egua (#748) | The Blue Wozens, the Walking Skin, Aldemeri bandits |
| Dodge the Herd | River Run | Bagarisa herd, sandstorm |
| Sneak Across | Current Crossing | Crocus, ~~sea fog~~ (Fog Navigation since #768) |
| ~~Scare Them Off~~ Night Watch | ~~Crab Thieves (was Tire It Out until #383)~~ Night Watch, its own (#754) | Wozen pack, the Blue Wozens at night |
| ~~Duck and Dodge~~ Greenbread Catch | ~~Deep Drop (Side Step since #733)~~ Greenbread Catch, its own (#761) | Falling greenbread |
| Ride the Swell | Wave Ride (Swell Ride since #733) | ~~Ptaina~~ (Steer Past the Ptaina since #768), smugglers |
| Into the School | Net Sweep (Net Haul since #733) | A huge school ([#375](https://github.com/Deovandski/Sinoi-the-fisherman/issues/375)) |

The names and hints are Claude's, and Deovandski is fine with them (2026-12-24).

## Land-only engines ([#733](https://github.com/Deovandski/Sinoi-the-fisherman/issues/733))

Every land game felt like fishing with a new name, because each ran on a fish game's code. The agreed rule (Deovandski, 2026-12-13, approved with no changes): a game belongs on the line when the player feels a live fish (a pull to resist, a bite to time, a direction to read), and on land when the challenge is Sinoi's body, his Egua, a tool of his trade or other people.

- **Seven fish games moved to land:** Crab Thieves, Current Crossing, Tap Tempo, River Run, Beat Notes, Reef Slide and Spinning Snag are `land_only` in `fight_modes.json`. No fish plays them any more (the fish that did got other fish games, listed in [chapter 06](06-fish-fights.md)). Sneak Across, Dodge the Herd and Scare Them Off keep them as engines, and so do the craft games on them (Braid the Rope, Bind the Brush and Roast the Beans on Tap Tempo, Salt It on Beat Notes, Tie the Charm on Spinning Snag). The festival games, Shoo the Soreno and the cave crawl they're meant for are their own tickets.
- **Land copies:** Run for It, Duck and Dodge, Into the School and Ride the Swell ran on fish games that stay on the line, so each now runs on a copy of its fish game: Trail Climb (Leap Run), Side Step (Deep Drop, gone with Duck and Dodge in #761), Net Haul (Net Sweep) and Swell Ride (Wave Ride). A copy has the same code and tuning but its own entry (`copy_of`), so it's tuned, locked and listed apart; its controller, mouse, Hold to play and accessibility settings follow the original (`FightCatalog.base()`), so it plays the same. A copy is replaced when its land ticket brings a game of its own.
- **Their own look:** a copy's box shows its `ground` instead of the water (earth for Trail Climb and Side Step, a grey-green sea for Net Haul, a storm sea for Swell Ride). On the LCD and glowing looks the screen leans that way (`ground_lcd` on a pale LCD), so a land game reads at a glance as not fishing.
- **The wide frame** (behind a switch: Dev Mode › Games › **Wide frame**, off by default, kept on the device in `user://debug.json`): land and craft games sit on a patch of trodden ground that breaks out past the fight box on both sides and takes in the meter, with grass along its top and stakes at its corners, in place of the tailor's frame (`BoxFrame.draw_land()`). Whether to turn it on for everyone is still open: Deovandski tries it in Dev Mode first (2026-12-24).

## Three more games move to land ([#1029](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1029))

The mini game review of 2026-12-22 put every fishing game to the #733 rule again. Three failed it: no fish does anything in them. Deovandski, 2026-12-22: "ok. Rearrange the fish that used those." Each already ran a craft game, so nothing is lost; they're `land_only` now, and their fish got the review's new fishing games ([chapter 06](06-fish-fights.md)).

| Game | Lives on as |
| --- | --- |
| Coral Spiral | Fill the Lantern |
| Scale Colours | Sort the Scales |
| Line Guard | Steep the Tea |

- **Knot Tying stays a fight section** (until the new fishing fight is on trips: on 2027-01-02 he picked that it leaves the line, [chapter 18](18-the-fishing-fight.md#where-the-29-fish-games-go)) though it's a close call: Deovandski ruled on it on 2026-12-12 ("Keep it as a fight section as it fun", [#692](https://github.com/Deovandski/Sinoi-the-fisherman/issues/692)).
- **Junk on the line** fought on Line Guard; it fights on Pump and Reel instead.
- **Every Trick** counts the games still on the line, so the three leave its list and the six new ones join it.

## Shoo the Soreno and the Safe Fishing Prayer ([#752](https://github.com/Deovandski/Sinoi-the-fisherman/issues/752))

Two land games on engines that moved to land in #733 (Deovandski approved both on 2026-12-13, with no changes).

- **Shoo the Soreno** (Crab Thieves' code): Sorenos, the World Lore's grain pests (Fauna.md: small mammals that eat insects and grain, a pest in large numbers, and hunters are hired to keep them in check), poke out round a grain sack; tap each one before it runs off with a mouthful. The sack is drawn in the middle instead of the hooked fish (`prize` in `land_games.json`, `FightMode.prize`). On the road: **Sorenos in the sacks** (Forway Plains and Buhraies Plains, `road_events.json` `soreno_sacks`): a farmer shares Sinoi's fire and the Sorenos pour out of his sacks at night. Let them be (an energy bar), or shoo them: won, the farmer pays 2 balls *(Claude's numbers)*; lost, two energy bars.
- **The Safe Fishing Prayer** (Tap Tempo's code): the World Lore's daily dock dance at Sanbi (Kingdoms.md, Sanbi › Festivals), where people chant to the sea so it listens. A **Pray** tile on the Sanbi place card opens it, once a day, won or lost; it counts from the moment it starts, so leaving halfway loses that day's prayer. It's call and response, Tap Tempo's new `call` tuning: the village drums a phrase (shaded notes that play themselves on the drum and count nothing), then the same phrase comes again for Sinoi to drum back. The phrase grows longer through the year (`prayer` › `phrase`: 1 bar in spring, 2 in summer and fall, 3 in winter), with a 36 s clock. Won, the sea listened: every fish fight that day starts 5% fuller (`head_start`), shown on Sinoi's page until he sleeps. A won prayer counts toward the land game achievements, like the road's. *(The blessing and the numbers are Claude's first guess.)*
    - **Three beats** ([#1063](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1063); Deovandski, 2026-12-22: "actually have three different beats generated by you in code and the on-screen interaction matches it"): *Tide* (72 beats a minute, slow and heavy like waves), *Nets* (84, a hauling song) and *Dance* (96, quick feet on the planks), in `data/prayer_beats.json`. Each has bars of its own, easier and harder, and a groove under them made at the same tempo by `tools/sound_gen.py`, so every circle is a hit of the beat. One bar of the groove counts him in. The village's drums are many and deep, Sinoi's is one and bright. The docks go through all three in every three days, in an order drawn for those days, and a day's call is the same in every game. A festival draws any of them. The bars, tempos and drums are Claude's first guess.
    - **Listen or pray** (#1063; Deovandski picked it on 2026-12-23 from three looks): while the village drums, everything Sinoi only listens to lies under a striped shade: its circles (dark, in a dashed ring), the stretch of lane they ride on, and the drum, where the village's hits show as dashed rings. A flag on the lane marks where his turn starts, four marks count the last bar down, and the drum wakes just before his first note, early enough for an early tap. Stripes as well as shade, so it reads in every mini-game look and in High contrast. Tap Tempo and the crafting games keep their look.
    - **The music makes way** ([#1073](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1073)): the song fades out as the prayer opens and fades back in where it stopped when it ends, at a festival too (`land_games.json` › `music`: `hush` fades it out and nothing more). Deovandski's own two melodies for it ([#1062](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1062)), "True Sanbi King, I'm Here" and "True Sanbi King, I'm Here Too!", play under the drums since 2026-12-23: each prayer draws one of them with an even chance, at half the music's level so the drums stay on top, and it fades out when the prayer ends. They play nowhere else ([10](10-main-loop.md), the `prayer` tag).
    - **On a controller** L1 plays the left drum and R1 the right ([#1059](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1059)), in every game on Tap Tempo's code.
## Greenbread Catch ([#761](https://github.com/Deovandski/Sinoi-the-fisherman/issues/761))

Under a falling Greenbread (the World Lore's Flora.md: a fruit the size of a person on a 15 m tree, that bursts into golden goo and seeds when it's overripe), Sinoi no longer dodges: he catches. Deovandski approved it on 2026-12-13.

- **The game** (`greenbread_catch`, its own land engine, `scripts/fight/modes/greenbread_catch.gd`): the fruit bursts up in the tree; slide the basket along the slider at the bottom to catch the falling beans and keep the heavy chunks of fruit out of it. A bean caught fills the meter, a chunk in the basket drains it, a bean dropped drains a little. Harder: faster falls, more fruit, a smaller basket. A controller's L1 and R1 or the stick move the basket (the keyboard's arrows are the stick), like Deep Drop; Generous timing widens the basket; in high contrast the beans are the colour that counts. Its box shows a forest floor (`ground`).
- **On the road:** the falling Greenbread event's choice is now **Catch the beans!**; won, 2 to 4 Greenbread Beans every time (and the core, 60%).
- **Duck and Dodge went,** with its Deep Drop copy: it played nowhere else, and a land game nobody can meet would make Every Escape impossible.
- The CPU at difficulty 3: skill 2 wins 8 of 20, skill 5 15, skill 8 17; at the hardest, 1, 4 and 8 *(the numbers are Claude's first guess)*.

## Night Watch ([#754](https://github.com/Deovandski/Sinoi-the-fisherman/issues/754))

Night at Sinoi's camp. Wozens hunt at night and their interface makes them near impossible to see or hear (the World Lore's Fauna.md), so they come in as patches darker than the dark. Deovandski approved it on 2026-12-13.

- **The game** (`night_watch`, its own land engine): drag a finger round the fire to point Sinoi's light. A Wozen held in the light a moment runs off (the meter fills, a whole pack's worth once the pack has run); one that reaches the camp snatches a bite (the meter drains). Harder: bigger packs coming from all round at once, faster, and a narrower cone. A controller's stick (or the keyboard's arrows) points the light where it points, like Reel Spin's crank. Generous timing widens the cone.
- **Seeing the dark:** in the LCD look a Wozen is a faint smudge, in full colour a patch darker than the night. High contrast makes the light the colour that counts and gives every dark patch a faint outline, so it can still be found.
- **On the road:** the Wozen pack's **Keep watch!** (Scare Them Off went: it played nowhere else, and Crab Thieves stays for Shoo the Soreno), and a new event, **The Blue Wozens at night** (Forway Plains and the Sanbi coast, half as likely as their daytime "donation"): pay them, or keep watch, with the light showing a bandit in a blue hat (`hero_bandit`).
- The CPU points straight at the nearest one, so it wins every night up to difficulty 6, most at 8, and none at 10, where three come at once; a person dragging round the fire finds it harder *(the numbers are Claude's first guess)*.

## The tavern and Wood Hammering ([#744](https://github.com/Deovandski/Sinoi-the-fisherman/issues/744))

The World Lore's tavern games are "usually done in taverns" (Sports, Games and Passtime.md), so they get one: the inn screen of any place with an inn Sinoi can pay for has a **Tavern** card, and the tavern (`TavernScreen`, `Tavern`) lists its games. Each is a land game, played once a night, won or lost (the save's `play.tavern`, version 79); won, it pays its prize. Bone Sack (#743), the inn table games (#742) and Territory Snipping (#746) joined the same list. Festivals are their own thing (Festival Day, #765). Deovandski approved Wood Hammering on 2026-12-13.

- **Wood Hammering** (`wood_hammer`, its own land engine; the lore's Isekai history is Hammerschlagen): Sinoi and two rivals, a nail each in a stump, one swing each in turn, first to sink his nail wins. Hold to raise the hammer (higher, harder), let go when the swaying nail head lines up under the gold mark. A clean hit drives it in; a glancing one bends it, and a bent nail sways wider until a clean hit straightens it (and goes only half as far). The meter is how far his nail is in, so it starts nearly empty and fills to win; a rival sinking first empties it. Harder: a faster sway, a narrower window, harder wood and better rivals. A Timing game: hold and let go anywhere, A on a controller, Space on the keyboard; Generous timing widens the window. Prize: 8 pearls.
- The CPU at the tavern's difficulty: skill 2 never wins, 5 wins 8 of 20, 8 and 10 every time *(the numbers are Claude's first guess)*.
- **Bone Sack** ([#743](https://github.com/Deovandski/Sinoi-the-fisherman/issues/743); `bone_sack`, its own land engine; the lore: small pieces of bone thrown from one spot into sacks hung at weird heights, a big gulp of your drink for every miss): three sacks swing on their ropes. Drag from Sinoi's hand the way to throw (further, harder; the first few dots of the arc show), let go. A bone in a sack fills the meter, a miss drains it a little, and every miss is a gulp that puts a little more sway in his aim (mild, and none with Generous timing on, as the ticket asks). Harder: faster swings, sacks hung higher, smaller mouths. A controller's stick (or the arrows) aims and letting it go throws. Prize: 6 pearls. The CPU at the tavern's difficulty: skill 5 wins 3 of 20, skill 8 19.

## Stealball and Flat Steel ([#742](https://github.com/Deovandski/Sinoi-the-fisherman/issues/742))

The World Lore's table games (Sports, Games and Passtime.md): balls in the middle of a square, and players flicking a Pearl ball to knock them out; Flat Steel is the fancier table version, "more common in Forway", with a Table Manager's powers on the table (bounce, slow, fasten and sink zones, ball split, a hard ball that won't move). Deovandski approved both on 2026-12-13.

- **The game** (`stealball`, one land engine for both; `flat_steel` is the same script with `tables` in its tuning): Sinoi against an inn rival, in turns, a coin toss for the break. Drag from his Pearl ball the way to flick it (further, harder) and let go; balls roll, knock and slow down, and when everything stops, every middle ball outside the square goes to whoever shot. The meter starts half full: each ball he steals fills a step, each the rival steals empties one; the first to take most of them wins (always an odd number of balls, so no ties). Harder: more balls and a sharper rival. A controller's stick (or the arrows) aims and sets the power; letting it go flicks.
- **Flat Steel's tables:** three layouts of zones (slow, fast, bounce once, split the shot once, sink, a hard ball); the night's table is a seeded roll for that day and town (#636). A ball a sink zone takes is the table's, nobody's.
- **In the tavern:** Stealball in every tavern for a 5-pearl stake, Flat Steel only in Forway for 20 (a stake is put up to play, and a win pays it back twice; no stake in his purse, no game). Long clocks (150 and 180 s), so the stage's clock now shows minutes ("2:30").
- The CPU wins about half its games at either difficulty: the break and the knocks decide a lot, as in the real thing *(the numbers are Claude's first guess)*.

## Patch the Boat ([#767](https://github.com/Deovandski/Sinoi-the-fisherman/issues/767))

The World Lore's Boat Repair (Professions.md), done in a hurry at sea. Deovandski approved it on 2026-12-13.

- **The game** (`patch_boat`, its own land engine, the boat's marker): a wave has cracked the hull. Trace each crack with the pitch from its white dot to its tip to seal it. Every open crack lets water in (the meter drains, the water rises on the planks); a sealed one fills the meter a step. Open cracks keep spreading, and a long one splits off a branch, a crack of its own, so no two hulls are the same (unlike Knot Tying's fixed line). Harder: more cracks to start, new ones sooner, faster spreading and leaking, a tighter line. Touch: drag along the crack. A controller's stick or the arrows move the brush, always down (`no_hold`). Generous timing widens the line.
- **On the road:** a new sea event, **A wave cracks the hull** (Sea & Islands, a weather event, so likelier in winter): bail and pay 15 pearls for repairs at port, or patch it; won, no repair bill, lost, the bill and an energy bar.
- The CPU at the road's difficulty: skill 2 never keeps up, 5 wins 18 of 20, 8 and 10 every time; at the hardest only 8 and 10 do *(the numbers are Claude's first guess)*.

## Read the Smoke ([#766](https://github.com/Deovandski/Sinoi-the-fisherman/issues/766))

The World Lore's Nari signal bombs (Science - Nari Bombs.md): coloured smoke whose colours Forway law made official (red help, cyan done, green safe, yellow retreat), and misusing them is punished. Bandits fake them anyway. Deovandski approved it on 2026-12-13.

- **The game** (`smoke_read`, its own land engine): smoke rises over the treeline. A real signal puffs in a steady beat, in round puffs, exactly its colour; a fake stutters, comes out lumpy and is a little off-colour. Press ✓ (real) or ✗ (fake) at the bottom of the box, or L1 / R1 on a controller. Right fills the meter, wrong drains it, not deciding in time drains a little; then the next smoke. Harder: better fakes. The colours carry meaning, so in high contrast (where they're grey) the fakes' beat and shape give them away more.
- **On the road:** a new event, **Smoke over the road** (Forway Plains and the Sanbi coast, a bandits event a little less likely than the others): go the long way round (an energy bar), or read the smoke; read right, Sinoi learns something (2 XP), read wrong, he walks into bandits (15% of his balls, at least 5).
- The CPU reads only what it can see (a lumpy puff, an uneven beat), so it's fooled where a person would be: it reads every smoke right up to difficulty 6, and half the games at the hardest *(the numbers are Claude's first guess)*.

## Territory Snipping ([#746](https://github.com/Deovandski/Sinoi-the-fisherman/issues/746))

The World Lore's dart game (Sports, Games and Passtime.md: everyone plays at once until they run out of darts; the rules are Hiromi's, in Vol 2). The board and the numbers are HusbandOutWorld's own Playground game (its `content/territory-snipping.json` and `site/js/iso-darts.js`): a round board of coloured territories, the tiny yellow centre worth 10, the ring round it 5, then 3, the big outer ones 1; 10 darts each in 25 seconds. Deovandski approved it on 2026-12-13.

- **The game** (`territory_snip`, its own land engine): tap a territory to throw a dart there (a controller moves a cursor and throws with A). A dart claims its territory; a dart where the other player's is cancels both; the smaller the territory, the more it's worth. Everyone throws at once. When the 25-second clock runs out, or every dart is thrown, more points wins; a draw loses (the house keeps the pot). The meter shows who's ahead.
- **Rivals with habits to learn:** one goes for the centre, one for the big outer ground, one works one side of the board. The tavern gives each town its own regular, the same every night (`rivals` in `land_games.json`'s tavern list, a seeded roll for the game and the town, #636), so a player who comes back learns him. Harder: a surer hand, a quicker rival, and one who keeps his last darts to snipe Sinoi's best territory at the end.
- **A land game decided by its score:** a land game's clock running out used to be a loss. `FightMode.won_at_time_up()` lets a game say who won when it does, and `clock_left` tells it how long is left; any other game loses on time as before.
- **In the tavern:** every tavern, a 7-pearl prize. Festivals are #765's.
- The CPU, which watches where the rival throws and keeps darts in hand to answer his, wins 16 of 20 nights at skill 0 and all 20 at skill 10 on the tavern's difficulty *(the numbers are Claude's first guess)*.

## Forage the Wilds ([#760](https://github.com/Deovandski/Sinoi-the-fisherman/issues/760))

Steen grows only in the wild, below about a kilometre up, and nobody has managed to farm it (Flora.md › Steen); Sinoi can't go a day without it (#435). Deovandski approved it on 2026-12-13.

- **The game** (`forage`, its own land engine): a patch of a dozen plants, a few of them Steen. Tap a Steen to pick it (a controller moves a cursor and picks with A). Each one fills the meter a step; a weed drains it a little and shakes. Pick every Steen in a patch and a new one grows. Every plant is the same green, give or take, so only the **shape** tells, as the ticket asks: Steen is a fan of seven narrow leaflets with toothed edges. The easy weeds are clover, a fern and a rosette; the close ones are a toothed fan of five and a fan of seven broad, smooth leaves. Nothing points at the Steen: telling it apart is the game.
- **By season:** the share of close look-alikes grows through the year (spring 10%, summer 25%, fall 45%, winter 65%), through a new `seasons` field on a land game, tuning the road passes for the season it's played in.
- **On the road:** a new good event, **Wild Steen** (the plains, the Freeish forests and the Sanbi coast): forage, or walk on. Won: 2 Steen bundles for his habit (a new road effect, `steen`; he chews one at once if he was going without) and 1 XP. Lost: an energy bar spent looking. The bundles only ever go to his habit: Steen is never sold (Deovandski, [#901](https://github.com/Deovandski/Sinoi-the-fisherman/issues/901): "Not a thing Sinoi would ever do"). It's a plant event (flora), likelier in summer and rarer in winter.
- The CPU looks over the patch before each pick and now and then a close look-alike fools it: at the road's difficulty it wins 17 of 20 at skill 0 and every time from skill 2, all 20 in spring and 14 in winter at skill 5 *(the numbers are Claude's first guess)*.

## Lighthouse Keeper Shift ([#758](https://github.com/Deovandski/Sinoi-the-fisherman/issues/758))

The World Lore's Lighthouse Keeper (Professions.md: "Easy job, but kinda boring, and slightly dangerous at times", pumping water into the Fost Stone and replacing it), at Forway's lighthouse, a place on the lore's map. Deovandski approved it on 2026-12-13.

- **The game** (`lighthouse_shift`, its own land engine, 30 seconds): the lighthouse at the bottom of the box, the sea above it, boats crossing both ways. The Fost Stone drinks its water: **Pump** keeps its glow in the green band on the gauge. Under the band the beam shrinks; over it, the drowned stone sputters. The beam points where the finger is. A boat in the dark loses its bearings and gets them back in the beam; one that loses too many runs on the rocks (the meter drops), one that crosses the box comes home (the meter fills). The stone wears out: it fades, then dims for good, and **Swap** puts in a fresh one, with a moment of dark while it goes in, best between boats.
- **Controls:** touch drags the beam in the box, with Pump and Swap under it (one finger can do both, two make it easier). A mouse aims with the pointer and clicks the buttons. A controller aims with the stick, pumps with A and swaps with X. Generous timing widens the beam and the boats' patience.
- **The job:** a **Lighthouse** button on Forway's place card, when Sinoi is there. One shift a day. It costs a timehunk of his time (and the energy that takes) as soon as it starts, won or lost, and a won shift pays **12 pearls**. With no energy left, the keeper sends him off to rest or eat. Saved as `play.lighthouse` (save version 80).
- Harder: more boats, faster, a thirstier stone that wears out sooner, a narrower beam. The CPU, which keeps the beam on the boat nearest the rocks, pumps under the band's middle and swaps when no boat is in trouble, wins nearly every shift at the job's difficulty and 12 to 16 of 16 at the hardest *(the numbers are Claude's first guess)*.

## Fog Navigation ([#768](https://github.com/Deovandski/Sinoi-the-fisherman/issues/768))

Steering the boat when the compass is no help: in a sea fog, or near a Ptaina, whose ultrasonic vibrations disrupt compasses and the sense of orientation (Fauna.md, Lore Consistency #271). Deovandski approved it on 2026-12-13.

- **The game** (`fog_nav`, its own land engine, 20 seconds): the boat sails up the box along a safe lane between rocks. The sea's current keeps turning the bow; sliding a finger left or right of the middle turns it back (the stick or the arrow keys on a controller or keyboard, the pointer on a mouse). On the lane the meter fills; off it, it drains a little; past the edge the boat hits the rocks (the meter drops, and the boat is pushed off).
- **What tells the way:** the **lighthouse** flashes every couple of seconds, ahead of the bow when the course is right and to the side it's off by, dimmer in thicker fog. The **surf** on the rocks near the boat sounds ("surf", a new sound, captioned "Surf nearby" for Sound cues on screen), louder and quicker the closer they are, and for a player with the sound off, white breakers show on that side (the ticket's visual twin). The **compass** in the corner wanders, no help, as the ticket asks.
- **Two land games on it:** **Fog Navigation** for the sea fog's "Steer through it!" (it took the fog from Sneak Across): won, he arrives without losing time; lost, a day and an energy bar. **Steer Past the Ptaina** for the Ptaina's "Take the wheel!" (it took the Ptaina from Ride the Swell): thin fog and a plainer light, but the bow is harder to hold and the compass spins; won, 2 XP; lost, 2 energy.
- Harder: thicker fog, fewer flashes, a stronger current, a narrower lane. The CPU, which steers towards where it last saw the light and away from the surf, wins most crossings on the road's difficulty and from 1 in 16 (skill 0) to 16 in 16 (skill 10) at the hardest *(the numbers are Claude's first guess)*.
- The sea counts as land here, as in Patch the Boat.

## Egua Gait ([#748](https://github.com/Deovandski/Sinoi-the-fisherman/issues/748))

Sinoi on his Egua, outrunning trouble (Fauna.md › Egua: the heavy horse that carries the four kingdoms' trade, and loves to be petted). Deovandski approved it on 2026-12-13, and ruled on 2026-12-17 that it plays only when Sinoi owns an Egua; on foot, Run for It stays as it is.

- **Ride for It** (`egua_gait`, its own land engine, 25 seconds): the threat comes from the left; the gap to it is the bar along the top. Four gaits, walk, trot, canter and gallop: one faster than the threat opens the gap, a slower one closes it, and the threat surges now and then. Faster gaits tire the Egua (the green breath bar), more so under a heavy load: the road tells the game how full his backpack is. At a walk it gets its breath back, faster while Sinoi pets it; spent, it drops to a walk until it's breathing again. With a good gap the meter fills; caught, it drops and the Egua breaks away.
- **Controls:** swipe up for a faster gait, down for a slower one, and hold still to pet (at a walk or a trot). A controller: up and down on the d-pad or the stick, hold A to pet; the keyboard: the arrows and Space.
- **On the road:** Run for It's events (the Blue Wozens by day, the Walking Skin, the Aldemeri bandits) play Ride for It when he owns an Egua: `mounted` on a land game names the game played on his Egua, and `load` asks for the backpack's fill. Wins and losses are the events' own.
- Harder: a faster, surging threat and a thirstier Egua. The CPU, which canters while there's breath, gallops when the threat is close and walks and pets once the gap is safe, gets away every time with a light pack, and with a full one up to the hardest, where it never does *(the numbers are Claude's first guess)*.

## Wood People Herding ([#751](https://github.com/Deovandski/Sinoi-the-fisherman/issues/751))

Wood People are trees, kinda: they map their surroundings by their vines and by ground and wind vibrations, they're drawn to fost stones, and a fost stone jammed in their tops roots them in place (Beasts.md › Wood People, which also says they can be tricked into following you like a herd). Deovandski approved it on 2026-12-13.

- **The game** (`wood_herd`, its own land engine, 25 seconds): a few Wood People amble towards the road along the bottom of the box. A tap on the ground sends a vibration that pushes the ones near it away from the tap, harder the closer they are; they also lean towards the fost stone when they're near it. One that reaches the stone roots there and the meter fills its share; one on the road drains it while it's there. Root them all to pass. A controller or the keyboard moves a cursor and taps with A.
- **On the road:** a new event, **Wood People**, on the Buhraies Plains (the Buhraie made them) and in the Freeish Forests: wait for them to wander off (an energy bar) or herd them to the stone. Won: 1 XP and, 3 times in 10, a Loose Fost Stone (junk that's already in the game). Lost: 2 energy, going round them.
- Harder: more of them, rocks in the way, and a stone that drifts. The CPU, which taps just past the one nearest the road on the far side from the stone, roots them most times on easy roads and about half the time at middling difficulty *(the numbers are Claude's first guess)*.

## Roundie Trade ([#756](https://github.com/Deovandski/Sinoi-the-fisherman/issues/756))

White Roundies can't speak Vraki but understand actions, and the better the meat, the likelier they pay the goodness back (Beasts.md › White Roundies, `data/roundies.json`). Deovandski approved it on 2026-12-13, and ruled on 2026-12-17 that Sinoi offers a real fish from his backpack, at the sea event and on the shore visits, festival included.

- **Talk with a Roundie** (`roundie_trade`, its own land engine, 25 seconds): the Roundie waves a gesture with its flipper, a few waves up, down, left or right. Then Sinoi swipes them back in the same order (the stick, the d-pad or the arrows on a controller or keyboard). All of it right fills the meter and the next gesture is a wave longer; a wrong wave drains it and the Roundie shows the same one again; too long to answer, and it gets bored.
- **At sea** (the White Roundies event): a new choice, **Talk with them first**. Understood, they take his best fish and pay it back with a trinket picked as for a fish worth half as much again, plus an ordinary one as before (a new road effect, `roundie_trade`). Not understood, they still trade a trinket for a fish, as when he just gives one.
- **On the shore:** **Talk with it first ▶** above the fish list, once a visit. Understood, the next fish he gives is likelier to be paid back (`gestures.payback_bonus`) and counts for more when the trinket is picked (`gestures.value_times`): better food, better items. Saved in the visit as `understood` (save version 81).
- Harder: longer gestures, shown faster, less patience. The CPU repeats them a wave at a time and talks with it nearly every time, down to 7 of 16 at the hardest at skill 0 *(the numbers are Claude's first guess)*.

## Fish Ball Stall ([#763](https://github.com/Deovandski/Sinoi-the-fisherman/issues/763))

Fried Fish Balls are Sanbi's street food (Kingdoms.md › Sanbi: Sanbi fish dried and ground, mixed with Domar flour, fried, ten on a wooden stick, 5 pearls a stick). Deovandski approved it on 2026-12-13, and ruled on 2026-12-17 that it's a stall job in Sanbi, once a day like the lighthouse, with no ingredients from the backpack.

- **The game** (`fish_balls`, its own land engine, 40 seconds): one stick at a time, a chain of four short steps. **Grind**: circle a finger round the mortar. **Roll**: tap, two balls a tap. **Fry**: hold to lower the basket and let go when they're golden (a gauge shows pale, golden, burnt). **Skewer**: the stick slides back and forth over the balls; tap when it's lined up. A stick's quality is its fry and its skewer: a good one sells for the lore's 5 pearls, a poor one for 3. Each stick sold fills the meter by its quality as the queue cheers up; dawdling on a step drains it. A controller or the keyboard: the stick circles the mortar, A does the rest.
- **The job:** a **Stall** tile on Sanbi's place card. One day's work a day, a timehunk of his time as it starts, and **every stick sold pays**, won or lost; won, the queue stayed happy all day. The tile row splits into two when there are four tiles (Sanbi: home, craft, the stall and the prayer). The lighthouse and the stall now share one `DayJob` (once a day, a timehunk, the day's result kept in `play[key]`, save version 82).
- **No overlap** with Grill the Fish (a fish game on the line, cooking one fish) or crafting (making things from junk): the stall is a day's work for pearls.
- Harder: a quicker skewer, a tighter golden window, a less patient queue. The CPU, which circles steadily, lifts the basket at golden and skewers in line, keeps the queue happy every time from skill 5 *(the numbers are Claude's first guess)*.

## Festival Day ([#765](https://github.com/Deovandski/Sinoi-the-fisherman/issues/765))

On a festival's days, Sinoi can take part in its games: three short land games, one after another, with a combined score, a record and a prize. Deovandski approved it on 2026-12-13, and on 2026-12-17 picked the festivals: the White Roundie festival at Freeish, Shake Belly at Tolerideme, the Great Hunter/Huntress competition at Blood, and the village festival on the road.

| Festival | Where and when | Games (from its theme) |
| --- | --- | --- |
| Great Hunter/Huntress Competition | Blood, the first two weeks of Asa (City.md: tree cutting, hunting, surviving, gathering…) | Wood Hammering, Forage the Wilds, Dodge the Herd |
| Shake Belly Festival | Tolerideme, the last three days of Adrian (Kingdoms.md: households cook, the rest shake their bellies at the doors for food) | Grill the Fish, the Safe Fishing Prayer's rhythm, Catch the Greenbread |
| White Roundie Festival | Freeish, the Roundie festival's days (#164, #272) | Talk with a Roundie, Into the School, Territory Snipping |
| Village Festival | the Freeish Forests road event ("Join the games") | Territory Snipping, Catch the Greenbread, the Safe Fishing Prayer's rhythm |

- **The runner** (`FestivalRun`): the three games in a row, each at this year's festival difficulty, with the score so far under the title. A won game scores 100 plus up to 50 for the time left; a lost one up to 80 for how full its meter got (`festival_rules`).
- **Where:** a **Festival** tile on the place card at its town on its days; the village's on the road event. Each is played once a year (the tile fades, the road's choice greys out, after).
- **Prize and record:** a pearl for every 15 points, 10 more for beating the record; the year's score and the best are kept in `play.festivals` (save version 83). The games start at 0.3 difficulty and get 0.08 harder a year since the game's first, up to 0.85.
- The calendar marks the Roundie festival already; the others aren't on it yet.

## Ride the Swell's clock ([#403](https://github.com/Deovandski/Sinoi-the-fisherman/issues/403))

Research by Deovandski and Claude. The stress test once had nobody win Ride the Swell in time. Wave Ride's retune (#338, a smooth landing fills 0.16, was 0.08) fixed that for the escape too, because the escape had no tuning of its own. That left a cliff: at the road's difficulty, a middling CPU (skill 5) won 1 ride in 30, and a good one (skill 7) won 27.

Both events offer it as a gamble against a safe choice:
- **The Ptaina:** "Hold on tight" costs 1 energy; "Take the wheel!" wins 2 XP or loses 2 energy.
- **The smugglers:** "Pay them" costs 10% of the purse; "Row away fast!" costs nothing on a win and 20% on a loss.

So Claude measured four ways (30 rides each, wins at skill 3 / 5 / 7 / 10):

| | Skill 3 | Skill 5 | Skill 7 | Skill 10 |
| --- | --- | --- | --- | --- |
| As it was | 0 | 1 | 27 | 30 (13.3 s) |
| **A. Its own 25 s clock** (picked) | 0 | 27 | 30 | 30 (13.3 s) |
| B. Meter starts at 0.50 | 0 | 24 | 28 | 30 (9.0 s) |
| C. Fill 0.22 a landing | 0 | 24 | 30 | 30 (9.0 s) |

Deo picked **A**, with its own copy of Wave Ride's tuning:
- **The clock:** a middling player wins most rides, a beginner still loses, and a good player wins in the same time as before.
- **The tuning:** retuning the fish game no longer changes the escape. `test_land_games.gd` checks both.

## Craft games, a third family ([#351](https://github.com/Deovandski/Sinoi-the-fisherman/issues/351))

Crafting ([10](10-main-loop.md)) is played the same way: each craft game runs on a fish game's code with its own name, hint and tuning, in `game/data/crafting.json` › `games`, and `LandGameRun` plays it. None runs on a Ready game. `LandGames.entries()` lists them after the land games, so Debug › Land games, the touch-standard test and the CPU stress test cover them too, and `tools/game_status.py` gives them lights.

| Craft game | Engine | Makes |
| --- | --- | --- |
| Braid the Rope | Tap Tempo | Braided Rope |
| Clean the Catch ([#745](https://github.com/Deovandski/Sinoi-the-fisherman/issues/745)) | Depth Lane | Fish Meal and the fish's parts |
| Grind the Coral | Reel Spin | White Ink |
| Cut the Bait | Weed Cut | Cut Bait |
| Set the Pearl | Harpoon Swing | Pearl Ring |
| Tie the Hook ([#750](https://github.com/Deovandski/Sinoi-the-fisherman/issues/750)) | Knot Tying | Luchuka Tooth Hook |
| Draw the Line (#750) | Ice Jig | Nutaranha Line |
| Fill the Lantern (#750) | Coral Spiral | Hotasol Lantern |
| Set the Stone (#750) | Twin Drift | Fost Lamp |
| Sort the Scales ([#757](https://github.com/Deovandski/Sinoi-the-fisherman/issues/757)) | Scale Colours | Karkoi Scale Buttons |
| Carve the Whistle (#757) | Shadow Taps | Rusiara Whistle |
| Tie the Charm (#757) | Spinning Snag | Botoruka Love Charm |
| Bind the Brush (#757) | Tap Tempo | Bagarisa Fur Toothbrush |
| Salt It ([#753](https://github.com/Deovandski/Sinoi-the-fisherman/issues/753)) | Beat Notes | Salted Sabala, Salted Tainhamu Roe |
| Roast the Beans (#753) | Tap Tempo | Roasted Greenbread Beans |
| Steep the Tea (#753) | Line Guard | Girdol Tea |
| Crack the Cocona (#753) | Slingshot Cast | Cocona Water, a Cocona Shell or a Loose Pearl |
| Open the Gosutam (#753) | Cast Length | Gosutam Flesh, or Bitter Gosutam |
| Lace the Pouch ([#759](https://github.com/Deovandski/Sinoi-the-fisherman/issues/759)) | Knot Tying | Topiela Pouch |
| Mix the Bone Wood (#759) | Reel Spin | Bone Wood |
| ~~Squeeze the Vine~~ | Cast Length | ~~Rakuja Gel~~: retired in #755, the gel comes from a Nari Gel shop |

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

- **Art** ([#262](https://github.com/Deovandski/Sinoi-the-fisherman/issues/262); Deovandski, 2026-12-04: "yes"): land games draw a 12 x 12 marker where their fish game draws the fish (`hero` in `land_games.json`). Sinoi in Run for It, Dodge the Herd, Sneak Across and Duck and Dodge, without the line in Duck and Dodge. A beast's shadow in Scare Them Off. His boat in the sea fog's Sneak Across (the event's choice set `"hero": "boat"`) until Fog Navigation took the fog (#768), which draws its own boat, turned by its heading. Ride the Swell keeps its engine's skiff. The engines draw the marker through `FightMode.draw_hero()`, so fish games are unchanged. The markers are placeholders from `tools/mock_art.py`; their sizes and names are in the [illustrator brief](../art/illustrator-brief.md).

  ![The six land games with their markers: Run for It, Dodge the Herd, Sneak Across, Scare Them Off (a beast's shadow), Duck and Dodge, Ride the Swell (the skiff).](img/2026-12-04-land-heroes.png)
- ~~**Land-only engines:** a game that makes no sense on a line (a market haggle, a festival game) can be added as a land game without being a fish mode. It needs its own engine.~~ Done in [#733](https://github.com/Deovandski/Sinoi-the-fisherman/issues/733): see "Land-only engines" above.
- **Stats and achievements kept apart,** such as "Escape the Blue Wozens 10 times": part of the achievement rebalance at 0.6 ([#961](https://github.com/Deovandski/Sinoi-the-fisherman/issues/961); Deovandski, 2026-12-24).
- ~~**A `road` music vibe** for the journey and the land games, from Deo's tracks.~~ The road plays the inn's group since [#485](https://github.com/Deovandski/Sinoi-the-fisherman/issues/485).
