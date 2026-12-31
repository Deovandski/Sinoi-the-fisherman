# 16 — Controls and screens: the same four answers in any hands

Decided December 22, 2026. Research by Deovandski and Claude, from a proposal with a playable mock-up.

Deovandski on the reference, Dave the Diver: "so intuitive, easy to navigate, and everything just makes sense from an UX standpoint." On the seven questions the proposal asked: "I agree with it all. Go for it".

[Chapter 14](14-touch-standard.md) stays the rule for the fight box, and [chapter 15](15-controller-prompts.md) for how buttons are drawn. This chapter is about the screens: where a player starts, how they leave, and that touch, a mouse, a controller and the keyboard reach the same things.

## Why

Measured before the change with simulated controller presses at 1280 x 800, on 22 screens:

- On 13 of them the first press landed on the button that leaves.
- Selling three fish took 14 presses.
- The button strip covered something that can be pressed on 8 of them.
- On a phone, 95 of 121 buttons were under 21 game pixels tall or wide.

## Four questions every screen answers

1. **What did he come for?** The selection is there when the screen opens, so the first press counts. Where A would sign a loan or destroy something, it starts on the safe choice (a loan shark: paying back if he owes, else the way out; a warning: Cancel).
2. **How does he leave?** B, Esc, the top left button, Android's back or the mouse's side button.
3. **What else is here?** Tabs on L1 and R1 (Q and E), and at most one shortcut on X (F).
4. **What is this?** Hold it, point at it, or press Y (I). It's the same explanation every time.

## One set of controls

| To | Touch | Mouse | Controller | Keys |
| --- | --- | --- | --- | --- |
| Pick | Tap | Left click | A | Enter |
| Go back | The top left button, or Android's back | The same button, or the side button | B | Esc |
| Change tab, stall or month | Tap it | Click it | L1, R1 | Q, E |
| Ask what this is | Hold | Point at it for a moment, or right click | Y | I |
| Do it all at once | The button by the main one | The same button | X | F |
| Turn a carried piece | Tap with a second finger | Right click or wheel | X | R |
| Scroll | Drag | Wheel | Right stick | Arrows |
| Settings | The gear | The gear | Menu | P |

- X keeps the jobs it had: Today's fish on the map, turning a piece in the backpack.
- L2 and R2 turn every carousel (#836), and in a trade they change the backpack's tab, since L1 and R1 change the stall.
- **At the market** X puts all the fish on the counter and moves to the deal, so selling everything is X, then A. The d-pad goes from piece to piece there. Carrying a piece in the backpack still moves cell by cell.
- **Settings** opens over any screen and the game waits behind it, a fight included. The Wardrobe is there too, and what's behind it follows. The language and the save stay on the home screen and the map, where leaving loses nothing.
- **A nudge isn't a switch.** Moving the mouse about 12 game pixels makes it the mouse's turn. This replaces chapter 15's rule that only a click does, because pointing now says something.
- **A card that has just come up** ignores A for 0.3 s, so a press meant for the screen behind never answers it.
- **A game that's over gives the buttons back** (#1056): the card and the backpack over it have them, though its last picture stays in the box.
- **A landed fish packs itself with A:** the backpack opens with the fish already carried, over the first place it fits. A drops it there, and then Done has the selection. B puts it back in the hand, to throw it back.
- **His town is a picture he walks through** (#1103, [chapter 09](09-world-map.md#the-city-view)): the d-pad or a push of the stick goes to the pin that way, one at a time, A goes in, X goes fishing. B is the world map there, and B on the map is Home.
- **The map starts in his town** (#1065): in its picture, on the pin he left by, from every other screen; from Home on the map with his town picked, one A away.
- **Choosing a town** (#1118, [chapter 09](09-world-map.md#choosing-a-town)): the one picked is in a strip with its picture, L2 and R2 (Z and C) turn the ways to travel, Y opens the picture big, and **A is held to travel**, since a trip costs days and pearls. L1 and R1 go to Sinoi's battery and cards and back.
- **B on the map goes to his town first, then Home** (#1058, #1067). From another place, or while choosing one, the top left button says the town's name instead of Home, and the map glides back to where it was, at the zoom it had.
- **The left stick hops one place a push** (#1061), towards where it points, slants too. The next hop needs the stick back near the middle. Held, it waits half a second, then goes on about three places a second. The d-pad stays one place a press, and the right stick pans.
- **What only informs takes no selection:** the way there and the day he arrives ("Arrives Adrian 66 (27 days)", #1066). Holding the way there, in the big picture, still lists its stops and circles.
- **What's open has the stick** (#1057): behind a panel or a card, the map doesn't hear the controller.
- **Folder tabs all show their names** (#1060), at the embassy and wherever they're used. Only when the names don't fit at the smallest text (a narrow phone in a long language) do the closed ones shrink to their icons.
- **Lists wrap** from the last row to the first, and a held direction repeats.

## The button strip

It has a line of its own at the bottom of the screen, and the screen ends above it, so it covers nothing. It lists only what works right now: no Move with one thing to press, no Back where B does nothing. With touch or a mouse it isn't there and the screen uses the line. In a fight and on the trip screen it floats in a corner, as before.

## Phone buttons

- On an upright screen every button with words is at least 22 game pixels tall, about 49 dp on a Pixel 8 Pro (Google asks for 48). The switches (Shore and Ocean, the Journal's pages) are too.
- A small icon (an X, an arrow, the gear) keeps its look and answers a press in a 22 x 22 area around it. Two close together share the room between them, so a press goes to the nearer one. A button scrolled out of its list has no share.
- On a map pop-up taller than the room there is, the rest scrolls and "Go fishing" or "Travel" stays at the bottom, where a thumb reaches.
- A wide window keeps the buttons' own heights: the Steam Deck has 240 to 266 game pixels from top to bottom. The Debug test screens that pack their tools over the fight box keep theirs too.

## Words

One wording for every input: "Pick a zone", not "Tap a zone"; "Put a fish here", not "Drag a fish here". No second set of words for each input.

## The counter

One shape for every place where someone or something is on one side and the choices are on the other (#1070; Deovandski: "look closer to how the four-way tabbed screen does"): the embassy, the Nari Gel shop, the goods stall, the market, the tavern, a Cruro's barter, the White Roundie and the boat chart. The restaurant, the tailor and the loan shark have it [over the town](#over-the-town). Home, the craft bench and the inn had it too, until they became [wheels](#the-wheel) on 2026-12-26.

- **The picture** with a line or two under it, and the choices as folder tabs. Upright, one stands under the other and they scroll together. On a wide screen the picture stays on the left and the tabs have the right.
- **The purse** is at the end of the top bar, the same on all of them.
- **The selection** starts on the first thing to buy or do in the open tab, and goes there again when L1 or R1 turns it. Where A could sign something it waits on the tab, or on the desk's name in the embassy, whose desks have no tabs (#1131).
- **A badge** on a tab says how many things he can do there now.

| Screen | Tabs |
| --- | --- |
| Nari gels | One for each gel |
| Goods | One for each thing sold |
| Market | One for each stall, with the fishmonger and what he says beside them on a wide screen. What's carried and the deal keep their places |
| Tavern | For a prize, For a stake. A game, once begun, has the whole screen |
| Barter | Trades (with how many he can make), What he likes |
| White Roundie | Talk, Give a fish. X rubs its belly |
| Boat chart | No tabs: the zones in a list beside the chart |

### Over the town

Deovandski, 2026-12-31: "move away from the radial selection on shops and instead have physical shops on each map" ([#1179](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1179)). Going into the restaurant, the tailor's or the loan shark's opens their counter in a panel over the town's picture, which stays in sight around it, darker. From 2026-12-26 until then they were wheels.

![The loan shark, the restaurant and the tailor as counters over their towns](img/2026-12-31-shop-counters.png)

| Shop | Tabs | Behind the counter |
| --- | --- | --- |
| Restaurant | Eat here, Take away. Full of energy, it starts on Take away | The cook |
| Loan shark | Loan, Fake Skin, Deals. The last two say why while they're no use. A never signs by itself: it starts on the tab, or on paying back | The shark, flipping a pearl |
| Tailor | One for each kind of look sold there | The tailor, sewing |

A deal shows on the purse at once, and the tab stays open on the same button. B, the button at the top left or a press on the town beside it leaves, back at the shop's door.

The goods stall and the tavern have nobody drawn behind them yet, so their picture is a counter with what's in the open tab on it.

## The wheel

Several things to do at one spot open as a wheel around it: home, the craft bench, the beds, and related shops that stand together in a town of Sanbi's or Gandew's culture ([chapter 9](09-world-map.md#the-markets-of-each-region)). It began with the market, whose shops have had [buildings of their own](09-world-map.md#the-shops) since 2026-12-31, and what follows is how it was made for it. Deovandski, 2026-12-25, on the market: "it's going to pop up a radio style menu around that for the user to select What they want to do.... For reference,, see ark Survival Evolved. And how that menu works On both mouse and controller, and copycat that Because it works really well when there's tons of options."

![Sanbi's market as a wheel on a wide screen, until 2026-12-31](img/2026-12-26-market-wheel.png)

- **What's on it:** every choice is a slice with its picture and its name, and the picked one shows in the middle. They are all one press away, so nothing is behind a second menu.
- **Where:** around the place's pin, or as near it as the whole wheel fits on the screen. The town stays in sight behind it, darker.
- **Controller:** the left stick points at a slice, which lights up in gold and stays lit when the stick is let go. A goes in. ARK's own way works too: keep A held from the press that opened the wheel, point, and let go. The d-pad goes round it a slice at a time, Y explains, B closes.
- **Mouse:** the slice the pointer is on lights up, a click goes in, the right button explains, a click outside closes.
- **Touch** *(Claude's proposal; ARK's is for a mouse and a controller)*: a tap goes in. A finger can also slide over the wheel, which lights each slice, and lift on the one he wants. A hold explains, a tap outside closes.
- **Names** are all one size, the biggest that fits every slice. On the narrowest phone, in every language, they stay inside.

What we know of ARK's wheel is from its [wiki](https://ark.wiki.gg/fr/wiki/Menu_radial) and [a player's controller guide](https://steamcommunity.com/app/346110/discussions/0/594821545173602197): hold E or Y to open it, one sector for each choice, a click takes it, and on a controller letting Y go does. ARK puts its longer lists in further wheels with a Back sector, as the beds do here.

### The places on a wheel

Deovandski, 2026-12-26: "we can implement the same new radio system that we have on the street markets into the loan shark into the home, also into the craft and also the restaurant as well too... Basically turning the tabs into the radio system to better integrate into the city view." The loan shark, the restaurant and the tailor left it for [a counter](#over-the-town) on 2026-12-31.

![Home with the bed picked and the beds of Freeish; and the loan shark and the tailor as they were until 2026-12-31](img/2026-12-26-more-wheels.png)

What was a tab is a slice, and taking it opens a dialog over the wheel with what the tab had, so the town stays in sight. After a deal the dialog stays open on the same button. B (or the X) goes back to the wheel, on that slice.

| Place | Slices | In the middle |
| --- | --- | --- |
| Shops side by side | The shops of that group: the fishmonger, the Fishing Store and the Steen sellers of a Fish market | The fishmonger calling from his stall, or what the picked shop sells |
| Home | Itanema, Tank, Shelf, Bed. X goes to bed from any of them | Itanema at play; the picked one's tank, shelf or bed |
| Craft | Clean, For trips, Food, To sell, each with how many things he can make now. It starts on the first with one | What the picked one makes |
| Sleep | Bed, Rest until dusk, Tavern. At home it's the beds at once, from Home's Bed | The room |

- **The beds are a wheel of their own**, as ARK's longer lists are (Deovandski: "have a sub-radio menu on the bed option … with the options of the beds and to go back. And when the user switches the options, the center preview shows a different Thumbnail"). Each inn is a slice with its price, next to sleeping outside and a Back slice. The middle shows the picked bed's room, and the sign beside the wheel says what a night there gives.
- **On touch the first tap on a bed shows it**, and a second one, there or on the middle, sleeps in it *(Claude's proposal: a finger can't point without pressing, and a night can't be taken back)*. A mouse and a stick show it as they point.
- **A dialog instead of the whole screen** for every slice with something to do.
- **The way there from elsewhere:** Sleep at a trip's end or in the market goes to his town with this wheel open, since the inn has no screen of its own any more. So does coming back from the tavern.
- **On a narrow phone** an inn whose own name is too long for its slice goes by its level there ("Pearl inn"), and the sign gives its name.

The code is `RadialMenu` (`scripts/ui/radial_menu.gd`), which any screen can open, and `WheelMenu` (`scripts/ui/wheel_menu.gd`) for a place in town: the bar, the wheel around the pin, the sign, the dialogs (`WheelDialog`) and wheels within it. `HomePanel`, `CraftPanel` and `SleepMenu` each say what's on theirs. The ring is a small shader drawn in whole game pixels. Tests: `tests/radial_menu.tscn`, `tests/wheel_menus.tscn`.

## The list

One shape for the screens that list things: the Journal's three pages, the achievements and Sinoi's skills.

- **On a wide screen** the rows are on the left and the picked one is explained on the right. Moving the selection shows the next one at once, with nothing to open. A goes on to what can be pressed there (a skill's +, a quest's pin, a fish's camera), and back lands on the same row. The right stick scrolls a long explanation.
- **Upright** every row is its whole card, one under the other, as before.
- **The selection** starts on the first row, and goes there again when L1 or R1 turns the page or the group.
- **A skill point** takes two presses, the row and then its +, so none is spent by accident.
- **The calendar** is the same with the month in place of the rows: it starts on today, and the picked day is beside it.
- **The photo album, the camera and Support us** put the picture on the left and what goes with it on the right.
- **Settings** stays a menu of groups on a panel, and starts on its first group.

## The story

The picture, and nothing in its way: the opening, bedtime, the Winga mails, Itanema's scenes, the True Sanbi King, the collapse, the game over and the good ending.

- Upright, the words stand under the picture. On a wide screen the picture has the left half and the words the right, so neither covers the other.
- A goes on.
- **B is held to skip** (or Esc), a little over half a second, while a line fills along the button strip. A tap does nothing, so nobody skips a scene by accident. Android's back, the browser's back and the mouse's side button still go at once, and so does the Skip button.

## The card

Over the screen, and it has every button until it's answered: the road's events and nights, a catch, out of energy, "are you sure?". They already worked this way. On a wide screen a road event is wider, so its story takes fewer lines, and the day in review puts Tomorrow beside Today.

## Rumble

A controller shakes for three things, and nothing else: a bite (two short taps), a snapped line (one hard jolt that trails off) and a catch (one soft, longer hum). They're in `data/rumble.json`, so their feel can be tuned without code, and `PadInput.buzz(id)` plays them on the controller used last.

- **The switch** is Settings › Controls › Rumble, on by default, kept on the device. Turning it on gives a shake.
- **Only a controller:** touch, a mouse and keys never rumble.
- **In a browser** the page asks the controller itself, since Godot can't there. Firefox doesn't offer it, so it stays still.

## Build order

| Step | What | State |
| --- | --- | --- |
| 1 | The four answers, with a test that opens every screen (`tests/first_press.tscn`) | Built |
| 2 | The strip on its own line, one wording | Built |
| 3 | Tabs and shortcuts, lists that wrap, Menu for Settings | Built |
| 4 | The mouse: point, right click, wheel, side button (`tests/mouse_play.tscn`) | Built |
| 5 | Phone buttons at least 22 game pixels tall (about 49 dp on a Pixel 8 Pro); small icons keep their size and answer a larger area (`tests/tap_size.tscn`) | Built |
| | *Deovandski plays it on a Steam Deck, a phone and a computer* | |
| 6 | Four shapes for the screens, each with a tall and a wide version: story, card, counter, list | Built: the counter (#1070, `tests/shop_tabs.tscn`), the list and the story (`tests/list_screens.tscn`); the cards had it already (`tests/pad_cards.tscn`) |
| 7 | Slingshot Cast (pull the stick back, A lets fly), Weed Cut (a face button on each strand) and Glow Spear (a cursor twice as fast, one point easier) on a controller; rumble for a bite, a snapped line and a catch, with a switch in Settings | Built |

Shake Rub and Slide Guide, the Ready games, stay as they are.

## For the code

A screen says what matters on it; `PadInput` and `Prompts` do the rest.

- A button's height and tap area come by themselves (`TapSizer`, `TapSize`). Something laid out at a fixed height under the top bar says `TapSize.under_bar(control)`, since the bar is taller on a phone.
- `set_meta("pad_start", true)` on the control the selection starts on, or `pad_first() -> Control` when it depends on something. Without either, it's the first control that isn't the way out.
- `pad_waits() -> bool`: nothing to press yet (the map zooming in, the trip while he fishes).
- `pad_shortcut() -> Array`: `[words, what it does]`, for X.
- `add_to_group(PadTabs.GROUP)` and `PadTabs.step(event)` for tabs of a screen's own. `SegmentSwitch` and `FolderTabs` already do it.
- `ShopCounter` (`scripts/ui/shop_counter.gd`) for a shop that opens over the town: say its tabs, who is behind the counter, what they say and what each tab holds.
- `WheelMenu` (`scripts/ui/wheel_menu.gd`) for a place in town with several things to do that isn't a shop: say its slices, the picture in the middle, the words beside it and what each dialog holds.
- `ShopFrame` (`scripts/ui/shop_frame.gd`) for a counter: give it a picture, the tabs and what fills them, and it does the layout, the badges and where the selection goes. `CounterArt` is the picture when nobody is drawn, `SheetArt` an animated sheet.
  A list with no tabs asks for its `rows()`, and `bare(true)` leaves only the title and the purse while a mini-game is played there.
- `ListPair` (`scripts/ui/list_pair.gd`) for a list: `add(row, make)`, where `make` builds the row's explanation. Upright it shows them all; on a wide screen, the picked one.
- `StoryFrame` (`scripts/ui/story_frame.gd`) for a scene with a picture and words. `holds_back() -> bool` on a scene asks for a held B.
- `no_pad_focus` on what a controller reaches another way (the map's + and -, the stalls).
- `prompts()` only when a screen's buttons do something of their own.
- `hover_info() -> Dictionary` on a control that draws several things (the backpack), for the mouse's card. Everything with an `Explain` or a tooltip has one already.

## Not checked

The counts and tests use simulated presses. A real controller, a Steam Deck and a phone are still to be tried by hand.
