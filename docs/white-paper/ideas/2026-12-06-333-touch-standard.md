# #333: One touch language for every mini-game

Research by Deovandski and Claude. The summary is [chapter 14](../14-touch-standard.md); the options page is in [research/](../research/2026-12-06-333-touch-standard/index.html).

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-06 | No help text on a mini-game's intro card | Deovandski (#333) | Decided | Deo: "Nobody reads that shit. We need to come up with an universal explainer" | [14](../14-touch-standard.md) |
| 2026-12-06 | Gap modes: a thicker line from finger to cursor, red with a pointer to where it should go when off, green when on | Deovandski (#333) | Decided | Deo: "This should be a standardized across all minigames" | [14](../14-touch-standard.md#six-kinds-of-touch) |
| 2026-12-06 | No-gap slides: a bigger ring under the finger, red only | Deovandski (#333) | Decided | Deo's rule; nothing extra when right keeps the box calm *(inferred)* | [14](../14-touch-standard.md#six-kinds-of-touch) |
| 2026-12-06 | Tap modes: four corner arrows pointing into the spot to tap, no red or green | Deovandski (#333) | Decided | Deo's rule, from the numbered circles of Beat Notes | [14](../14-touch-standard.md#six-kinds-of-touch) |
| 2026-12-06 | Three more kinds (Timing, Swipe, Shake): helper only, a swipe trail; Timing modes drop their unused gap | Claude (#333) | Decided | Reading every mode's code: six modes ignore where the finger lands, so there's no spot to point at | [14](../14-touch-standard.md#six-kinds-of-touch) |
| 2026-12-06 | Off target has an arrow, on target a tick; the rings stop meaning left and right finger (#242), the targets carry that | Claude (#333) | Decided | About 1 in 12 men can't tell red from green; no essential information by colour alone | [14](../14-touch-standard.md#six-kinds-of-touch) |
| 2026-12-06 | Each mode reports where fingers belong (`targets()`) rather than borrowing the CPU player's finger | Claude (#333) | Decided | The CPU picks one good spot where a player may have several *(inferred)* | [14](../14-touch-standard.md#six-kinds-of-touch) |
| 2026-12-06 | The intro card: the touch helper on the left, a divider, the game on the right | Deovandski (#333) | Decided | Deo: "That way we always making it evident what type of interaction it is" | [14](../14-touch-standard.md#the-decision) |
| 2026-12-06 | The right side is a CPU player playing the real mode, not a drawn animation | Deovandski (#333) | Decided | Deo: "we can actually reuse that same system on the debug menu for play testing and stress testing" | [14](../14-touch-standard.md#one-cpu-player-three-uses) |
| 2026-12-06 | The preview runs on its own small pad at 1x | Claude (#333) | Decided | Sharp and simple; the real pad drawn smaller would shrink sprites by an odd amount *(inferred)* | [14](../14-touch-standard.md#the-decision) |
| 2026-12-06 | The finger is drawn in code, for good; no illustrator art for it | Deovandski (#333) | Decided | Deo: "so that we don't have to deal with mixing art and code generated art... any tweaks we do it makes easier for you to keep control" | [14](../14-touch-standard.md#the-decision) |
| 2026-12-06 | Only the mode's name stays on the card; the hint stays in the data for screen readers and the Debug touch test | Claude (#333) | Decided | Players can still name a mode, and nothing translated is thrown away *(inferred)* | [14](../14-touch-standard.md#the-decision) |
| 2026-12-06 | One CPU skill dial (0 to 10) for the Debug playtest and the stress test | Claude (#333) | Decided | Easy to read ("skill 3 catches 40% at difficulty 7") *(inferred)* | [14](../14-touch-standard.md#one-cpu-player-three-uses) |
| 2026-12-06 | The options page kept in the repo as an HTML page, linked from the white paper | Deovandski (#333) | Done | Deo: "so that anybody in the future can come back and play with the artifact if somebody's doing research" | [research/](../research/2026-12-06-333-touch-standard/index.html) |
