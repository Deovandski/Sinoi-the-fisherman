# 12 — Inspired by

Started December 4, 2026 at Deovandski's request ([#245](https://github.com/Deovandski/Sinoi-the-fisherman/issues/245)). **Kept up to date:** whenever an idea comes from another game (or a book, a site, anything else), it gets a line here.

A good chunk of Sinoi the Fisherman comes from Deovandski playing all kinds of games for thousands of hours, and from his AuDHD eventually data-crunching that massive pile of experiences into what you see and play. Many ideas have no single source; they come out of that pile. This chapter keeps track of the ones we can name.

The research behind the game is done by both of us: Deovandski brings the games he has played and what he wants from them, and Claude looks them up and digs into the details ([chapter 01](01-research-analysis.md), [04](04-fight-box-modes.md), [11](11-more-modes.md)).

**The rule** ([chapter 02](02-design-direction.md)): we take mechanics and feelings only, never names, characters or assets.

## The foundation

| Source | What we took | Where |
| --- | --- | --- |
| **#HusbandOutWorld** (Deovandski's series) and its World Lore | The whole world: Sanbi and its canon fish, the Hash creatures, the balls as money, travel in circles, the Vraki calendar, Forway, the Cruros, the White Roundies | [01](01-research-analysis.md), [09](09-world-map.md), [10](10-main-loop.md) |
| **The Vraki West March campaign** (Deovandski's D&D 5e campaign in the same world) | Road events: a roll per circle on long trips, an encounter table per region, signs and omens, its rumours; the Blue Wozens' toll, Forway patrols and the White Roundies on the road | [09](09-world-map.md) |
| **A friend of Deovandski's**, playtesting in a bar | Buying a tent and an Egua for the road (cheaper trips, better nights), and an abandoned bandit camp that may hide an Egua, or a trap | [09](09-world-map.md#camps-eguas-and-ways-to-travel) |
| **Stardew Valley** | The closest to the idea: fishing where the catch is the point and some fish are truly hard; its bait and tackle; its fish behaviours (mixed, dart, smooth, sinker, floater) as path styles; the pixel-art look; holding the catch up over the head; its friendship hearts, for the merchants' hearts (#282); one bait slot and Targeted Bait made from roe, for bait that picks the fish (#938); and since 2027-01-02 its fishing bar itself, turned onto sideways and diagonal lines, which Deovandski first thought of in college | [02](02-design-direction.md), [07](07-fishing-scene.md), [18](18-the-fishing-fight.md), [09](09-world-map.md#ways-to-travel-v2-shared-wagons-merchant-hearts-and-free-rides) |
| **Fisch** (Roblox) | Its rods: one number sets the bar's size, another calms the fish, and a maximum weight says which fish it can land. It showed that a rod can be both a gate and a feel, for the new fishing fight | [18](18-the-fishing-fight.md) |
| **Final Fantasy XV** | A fishing line with a strength of its own, and different lines to buy, for the new fishing fight (#1210). Research by Deovandski and Claude | [18](18-the-fishing-fight.md#the-line-can-snap) |
| **The steering law** (research on how fast a hand can follow a path) | The speed a person can follow grows with the width of the path, so a thicker bar lands faster fish | [18](18-the-fishing-fight.md) |
| **DREDGE** | The backpack as a cargo grid of shaped fish packed by hand; gear that takes room in it; rods that can't land every fish; the market as a counter with the backpack under it (the fishmonger and the shipwright); baited crab pots, for baited lines (#938) | [02](02-design-direction.md), [08](08-backpack.md), [10](10-main-loop.md) |
| **Dave the Diver** | Night brings harder fish (night dives, here the Hash variants); a fight after the hit; the bar for controller play (Deo: "one of the best controllers experiences I've ever seen"): the controller's own buttons on screen, a choice of button style, no cursor for controller players, "Automate button tapping" (#534; here Hold to play, #541); every screen making sense at once (Deo: "so intuitive, easy to navigate, and everything just makes sense from an UX standpoint"): the same two buttons turning every page, and buttons shown only as needed | [02](02-design-direction.md), [11](11-more-modes.md), [15](15-controller-prompts.md), [16](16-controls-and-screens.md) |
| **Fields of Mistria** | A morning hint of where a legendary fish is that day: legend rumours that become quests (#728) | [research note](research/2026-12-13-engagement-mechanics.md) |
| **Outer Wilds** (the ship log), **Hades** and New Game Plus | A record that carries over into a new game: the Journal, XP and merchant hearts (#726) | [research note](research/2026-12-13-engagement-mechanics.md) |
| **Deovandski's PhotoShoot** (his website) | A picture of Sinoi with his catch, stamped with the stats and logos; a held pose in a viewfinder, a white flash skipped with reduced motion, a picture saved bigger and crisp, nothing sent (#727) | [10](10-main-loop.md#take-a-pic-built-727), [research note](research/2026-12-13-engagement-mechanics.md) |
| **ARK: Survival Evolved** | The radial menu: every choice a slice around the middle, picked by direction with a mouse or the stick, and a button held, pointed and let go (Deovandski: "it works really well when there's tons of options"), for home, the craft bench and the beds (the shops had it too until 2026-12-31, when each got a building of its own); a wheel within a wheel with a Back slice; the picked thing shown in the middle | [16](16-controls-and-screens.md#the-wheel) |
| **Celeste** | Assist mode: game speed and other help a player turns on, with no penalty (here Settings › Accessibility, #610: Game speed, Generous timing and the rest) | [14](14-touch-standard.md) |

## The fight box

| Source | What we took | Where |
| --- | --- | --- |
| **osu!** and **Osu! Tatakae! Ouendan / Elite Beat Agents** | Circles, sliders and spinners; approach timing; the feel of following under a finger; combo colours, follow points and the hits-in-a-row counter that make the numbers readable (#364); the audio offset wizard behind the Timing offset's tap test (#941) | [02](02-design-direction.md), [04](04-fight-box-modes.md), [14](14-touch-standard.md#accessibility-610) |
| **Project Diva** | Hit grades and a forgiving gauge: the forgiveness settings | [02](02-design-direction.md), [04](04-fight-box-modes.md) |
| **Taiko no Tatsujin** | Tap Tempo's drum: a note lane, a centre and an edge | [04](04-fight-box-modes.md) |
| **Phigros**, **Rhythm Heaven**, **WarioWare: Touched!** | Timing windows for taps, holds, drags and flicks; touch microgames with one-word orders | [04](04-fight-box-modes.md) |
| **Sonic 3D Blast** on the Tiger Electronics LCD handheld (#576) | River Run's 2:1 isometric camera, the river on the diagonal; and the LCD look that every mini-game starts in: dark segments over a printed backdrop, faint ghosts of every segment (River Run draws them itself). Research by Deovandski and Claude | [11](11-more-modes.md) |
| **Ridiculous Fishing** | Deep Drop (dodging on the way down) and Leaping Catch | [04](04-fight-box-modes.md), [11](11-more-modes.md) |
| **Radica's Castmaster Bass Fishin'** (a rod-and-reel handheld) and anglers' own habits (#1023, #1025, #1026) | A jumping fish needs an answer at once: here you let go, as anglers bow to a leaping tarpon (Bow to It); a snag breaks the line (Off the Rocks); the tension meter and easing off as it climbs (Pump and Reel). Research by Deovandski and Claude | [11](11-more-modes.md) |
| **Legend of the River King 2** and **Link's Awakening's fishing pond** on the Game Boy (#1024) | The lure level with the fish's eyes, and the wiggle in front of its face (Tempt the Fish). Research by Deovandski and Claude | [11](11-more-modes.md) |
| **Egg** and **Octopus** on Nintendo's Game & Watch (#1027, #1028) | Four places to watch, each moving a step at a time (Four Rods); reaching the prize under moving arms and choosing how long to stay (Down and Back). Research by Deovandski and Claude | [11](11-more-modes.md) |
| **Flappy Bird**, **Jetpack Joyride** | Leap Run and its hold-to-rise variant | [11](11-more-modes.md) |
| **Subway Surfers** | River Run, the lane runner | [11](11-more-modes.md) |
| **Crossy Road**, **Fruit Ninja**, **Stick Hero**, **Knife Hit**, **Angry Birds**, **Cut the Rope**, **Duet**, **Color Switch**, **Helix Jump**, **Rise Up**, **Tomb of the Mask**, **Piano Tiles**, **Tiny Wings** | One mode idea each (Current Crossing, Net Sweep, Cast Length, Spinning Snag, Slingshot Cast, Weed Cut, Twin Lures, Scale Colours, Coral Spiral, Line Guard, Reef Slide, Shadow Taps, Wave Ride) | [11](11-more-modes.md) |
| **Deovandski's own games**: IceFlasher, PaperPlane, PerfectEgg, GoldPan, DinoAmbush, WhackAMole, StageKaraoke, IsoDarts | Ice Jig, Knot Tying, Harpoon Swing, Sand Sift, Tire It Out (cut, #383), Crab Thieves, Depth Lane | [11](11-more-modes.md) |
| **Stardew Valley's trash** | Trash on the line (the Soggy Newspaper, "This is trash."), commoner where few kinds of fish live: the model for junk on the line | [#349](https://github.com/Deovandski/Sinoi-the-fisherman/issues/349) |
| **Deovandski's dad, playing the prototype** | Junk on the line and a fishing net that hauls several catches at once | [#349](https://github.com/Deovandski/Sinoi-the-fisherman/issues/349) |
| **FLO** (mobile) | A tick or a cross by the line, and a tapping hand when you're wrong: the touch standard's red arrow and green tick | [14](14-touch-standard.md) |
| **WarioWare** | Microgames taught in seconds by a word and the picture: the intro card that shows the game instead of explaining it | [14](14-touch-standard.md) |
| **Roblox's onboarding guide**, the **game accessibility guidelines** | Highlight where to look instead of describing it; no essential information by colour alone | [14](14-touch-standard.md) |
| The old **Nintendo** magazines that guided players through a game (Deovandski, #1167: "tips and secrets, etc.") | Tight Lines, the magazine guide: its cover, the coloured page headers, the tip and secret boxes, the letters, and how to earn every achievement; ours has its own words and pictures | [10](10-main-loop.md#tight-lines-the-magazine-guide-built-1167) |

## What we chose not to be

Inspiration works both ways: these showed us what to avoid.

| Source | What we learned | Where |
| --- | --- | --- |
| **Clash of Critters** | A loop built on collecting and gacha: rejected as a model | [02](02-design-direction.md) |
| Retention patterns in mobile and live-service games: real-time timers, login rewards and streaks, content gone forever if missed, lottery-style spending, padding, endless treadmills, social obligation, nagging notifications | None of them, ever (Deo: "I hate those patterns as well."), nor fight grades, daily challenges, leaderboards, Workshop or trading cards (#732) | [02](02-design-direction.md), [research note](research/2026-12-13-engagement-mechanics.md) |
| Free-to-play fishing games (**Fishing Clash**, **Let's Fish**, **Tiny Fishing**, idle fishing games) | Ads, pay-to-win and idle play are what players complain about; an offline mode is what they ask for. Hence free, no ads, no purchases, active play only | [01](01-research-analysis.md) |

## Adding to this chapter

When an idea comes from somewhere, add a row in the right table: the source, what we took (the mechanic or the feeling, in a few words) and the chapter that describes it. Keep the idea's row in the ideas log too ([chapter 05](05-ideas-log.md)).
