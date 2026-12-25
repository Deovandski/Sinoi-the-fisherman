# 15 — Button prompts for controller players

Proposal, December 11, 2026 ([#534](https://github.com/Deovandski/Sinoi-the-fisherman/issues/534)). Research by Deovandski and Claude.

Deovandski: "make a proposal for the entire ux to have buttons showing when the user is using a controller. I want you to look at Dave the diver for comparison. That game has one of the best controllers experiences I've ever seen."

**Since December 22, 2026, [chapter 16](16-controls-and-screens.md) goes further**: the legend has a line of its own, the selection starts on what matters, and moving the mouse is enough to switch to it.

**Status: decided** (Deo, 2026-12-11, answering the questions at the end: "1) yes 2) yes 3) yes 4) yes!", and "The mock looks good so you can start building now. And I do agree that we should have let the user override the controller type on the settings."). The work builds on what's already in the game: controllers and the keyboard ([#520](https://github.com/Deovandski/Sinoi-the-fisherman/issues/520), [chapter 14](14-touch-standard.md#controllers-the-keyboard-and-the-mouse-520)), remapping in Settings › Controls ([#528](https://github.com/Deovandski/Sinoi-the-fisherman/issues/528)), the world map's L1/R1 tabs ([#532](https://github.com/Deovandski/Sinoi-the-fisherman/issues/532)), and the Steam release ([#518](https://github.com/Deovandski/Sinoi-the-fisherman/issues/518)).

## The idea in one picture

![The Play map on a 1280 x 720 screen with a controller: B on the Home button, L1 and R1 at the ends of the panel's tabs, and the legend at the bottom left: Move, A Open, Y What's this?, B Home](img/2026-12-11-controller-prompts-map.png)

*Mock, drawn over a real screenshot.* When a controller is in use, the screen says which button does what. B sits where the Home button's arrow was. L1 and R1 sit at the ends of the tabs. A short legend at the bottom lists this screen's buttons. With touch or a mouse, the screen looks exactly as it does now.

## What Dave the Diver does

These points come from its patch notes, reviews and its Steam page (sources at the end):

- **It knows your controller.** It picks up the controller that's plugged in and shows its buttons for in-game events. From the August 2023 update, you can also choose the controller type yourself: Xbox, DualShock 4, DualSense or Switch Pro.
- **Steam Deck buttons on the Deck.** It's Steam Deck Verified, and Valve's checks include "This game shows Steam Deck controller icons".
- **No mouse cursor for controller players.** The same update hid the cursor once a controller is in use.
- **Remapping by place.** Controls can be changed for both keyboard and controller, on separate tabs: Underwater, On Land and UI.
- **One button at a time.** An accessibility review notes that only one button is ever needed at once, plus the sticks.
- **"Automate button tapping."** Its button-mashing fights drew many complaints. The answer was a setting that turns mashing into holding one button.
- **Bigger UI for the Deck.** The same update made the UI bigger on PC and Steam Deck.

**From Deovandski's own play** (2026-12-22): "Dave the Diver is so intuitive, easy to navigate, and everything just makes sense from an UX standpoint." [Chapter 16](16-controls-and-screens.md) builds on that. Claude also remembers button hints next to the things you can use, and LB/RB at the ends of tabs on Dave's phone, but couldn't confirm them in a source.

## What Valve asks for (Steam Deck Verified)

- The default controller layout must reach everything in the game.
- The game shows the Deck's own button icons.
- Text must be readable on the Deck.
- When a game needs typed text, it must open the on-screen keyboard. Sinoi has two, the title and the description in Report issue ([#475](https://github.com/Deovandski/Sinoi-the-fisherman/issues/475)), so the Steam build has to open it there.
- Valve's guide names a mixed-input problem to avoid: button prompts that keep flipping between controller and keyboard/mouse icons.

## The rules for Sinoi (proposed)

1. **Prompts only for a controller or the keyboard.** `PadInput.kind` already tracks what was used last. Touch and mouse players see the game as it is today, with no prompts and no legend. The keyboard gets keycaps instead of pad buttons.
2. **No flicker.** Prompts change on a deliberate press, never on a stray mouse move or a Steam Deck trackpad nudge. This is Valve's mixed-input point. Only a mouse click or a real touch switches back to touch.
3. **A prompt shows what the action is bound to now.** A prompt names an action (`finger_1`, `ui_cancel` and so on), never a button. If a player remaps Back to R4 in Settings › Controls, every Back prompt shows R4.
4. **The controller's own look.** The game picks the button style from the controller (by its maker's ID), and Steam's own icons once GodotSteam is in (#518). Settings › Controls gets a **Button style** row like Dave's controller types: Automatic, Xbox, PlayStation, Switch, Steam Deck.
5. **Positions, not letters.** In Godot, `A` is always the bottom face button. So Select is always the bottom button and Back is always the right one, on every controller. A Switch Pro shows its own letters there (B at the bottom, A on the right), the way Steam Input does.
6. **One set of glyphs, drawn in code at 1x**, like the achievement medals ([#517](https://github.com/Deovandski/Sinoi-the-fisherman/issues/517)): `ButtonGlyph`, 9 x 9 game pixels for face buttons, a little wider for shoulders, triggers and keycaps. No words inside a glyph: Menu, View and Options are drawn as icons, so nothing in a glyph needs translating. The words beside them (Open, Back, What's this?) go through `tr()` like any text. The illustrator can restyle them at feature complete if Deo wants.

![The proposed glyphs for Xbox, PlayStation, Switch, Steam Deck and the keyboard: the four face buttons, the shoulders and triggers, the d-pad, and the Menu and View buttons](img/2026-12-11-controller-glyphs.png)

*Mock at 4x; the real ones are drawn at 1x. Menu and View become icons in the real set.*

7. **One legend per screen, in one place.** `PromptBar` is a small strip at the bottom left, over the footer, listing the screen's buttons: "✥ Move · A Open · Y What's this? · B Home". Each screen says what goes in it (a `prompts()` method). Only the buttons that do something there are listed, with at most four or five.
8. **Glyphs in place of the touch symbols:**
   - Back buttons: the `<` becomes B.
   - A pop-up's X becomes B.
   - Tabs (`SegmentSwitch`, the journal's tabs, the map's panel) get L1 and R1 at their ends, and the shoulders switch them. The map's `uses_shoulders` becomes the general rule for any screen with tabs.
9. **Hold-to-explain on Y.** Touch players hold a row to read its sentence (`Explain`, used by 19 scripts). A controller player presses Y on the focused row. The legend says "Y What's this?" wherever it works.
10. **Buttons inside text.** A sentence can hold a token such as `{btn:finger_1}`. A rich-text label draws it as the glyph, the way `MoneyText` draws coins. Translations must keep each token, and `game_i18n.py apply` checks that, as it does for `%d`.
11. **Mini-games keep "no help text"** ([chapter 14](14-touch-standard.md)). Glyphs aren't help text:
    - The intro card puts each finger's glyph on its cursor ring (left stick with L1, right stick with R1, or whatever they're bound to).
    - The hold-to-start ring fills around that glyph.
    - The mouse helper's purple finger keeps its own look.

## Screen by screen

A controller reaches every screen with focus, A and B (the pointer went in #560: the right stick scrolls lists and pans the map), and the backpack has a cursor of its own (#579), below. This list adds the prompts.

| Screen | What the prompts add |
| --- | --- |
| Home (main menu) | Legend: A Select. "Better on 🎮" hides itself once a controller is in |
| Settings, Controls | B on the X. Controls shows glyphs instead of the names "L1", "R2" and so on. A new Button style row |
| Play map | On the strip: A by the button, L2 and R2 by the ways, Y on the small picture (#1118). Legend: Move, L2 R2 How he travels, A Hold to travel (A Go in for his own town), Y Picture, X Today's fish, L1 R1 Sinoi, B his town or Home |
| Trip (fishing scene) | Legend: A Cast and B Back, with the glyphs on the Shore/Ocean and day/night switches. The watch opens with Y |
| Fight (every fish game and land game) | The finger glyphs on the cursor rings on the intro card, and the hold-to-start ring around them. No legend during play: the screen stays clear |
| Catch dialog, fish pop-ups | A Keep, B Let go. Y on a fish chip opens its pop-up |
| Backpack | A cursor of its own (#579; Deo: "Fix the backpack too w/ controller as well"): a gold frame on a cell. The d-pad moves it over the cells, the hand below and the tab bar above, and past the edge the focus goes on to the buttons around it. A picks a piece up and drops it (the landing shows green or red as for a finger; a spot with no room says so and keeps it carried), X (R on keys) turns it, B puts it back where it was, L1/R1 change tab, Y explains it in the market. In the market A sends the piece across, as a tap does. The legend lists these while the backpack has the focus. Done |
| Market, barter, embassy, inn, loans, crafting | Back and close glyphs, tabs on L1/R1, Y for the explain rows. Prices and buttons stay as they are |
| Journal, calendar, achievements | Tabs on L1/R1, B Back, Y What's this? |
| Story scenes (intro, Itanema, the endings, bedtime, Winga's mail) | A small "A ▸" where a tap goes on today |
| Journey and road events | The choice buttons as they are. Legend: A Choose |
| Support us, Report issue | B Back. Links open as they do today |
| Debug screens | Left as they are (tools for Deo, not for players) |

## Phases

**Now (groundwork, while the illustrator waits for feature complete).** One PR each, smallest first:

1. `ButtonGlyph`, picking the button style, and the Button style row in Settings › Controls.
2. `PromptBar` and the screens' `prompts()`, plus B on the Back buttons and X's, and L1/R1 on every tab switch.
3. Y for hold-to-explain.
4. `{btn:…}` tokens in text, with the translation check.
5. Glyphs on the mini-games' intro cards and cursor rings.

**At feature complete, with #518.**

- ~~The backpack's controller mode.~~ Done early, in #579.
- Steam Input's own glyphs through GodotSteam.
- A Deck Verified pass on a real Deck.
- Per-game controller tuning from the measurement in [chapter 14](14-touch-standard.md).

**Tests.** `text_fit` runs every screen with prompts on, in every language, so a longer legend can't run off the screen. A new `test_prompts.gd` checks:

- every screen's legend matches what its buttons do;
- remapping changes the glyphs;
- touch never shows a prompt.

## Deo's answers (2026-12-11)

1. **The glyphs are drawn in code by us**, at 1x like the medals.
2. **The legend always shows** while a controller or the keyboard is in use.
3. **The button style is picked by itself, and Settings › Controls can override it** ("I do agree that we should have let the user override the controller type on the settings").
4. **"Hold instead of tap": yes!** Its own issue, for the fast-tap games.
5. Nothing more from Dave the Diver for now.

## A on the focused button, and the d-pad that goes where it points (#556)

Deo, after playing it: "can we have (A) or the equivalent of selection appear by the button text of the current button we are focusing on … You literally do that on the back of the debug menu, so we need to standardize that", and "If I flip right on the stick it needs to go to the button to the right of it … Play should be focused if I press down."

- **A by the focused button**, on every screen: the select button's glyph next to its words, on the reading-start side (after them when an icon is there, on the right in Arabic), or on the corner of a button with no words. Back and close buttons keep their B. Like Dave the Diver, the button you're on says what pressing does.
- **Directions go where they point**, on every screen: the nearest button in line (the same row for left and right, the same column for up and down), else the nearest that way, the sideways distance counting less (Android's focus finder weighs them 13 to 1). Nothing that way: focus stays put. Godot's own search picked by distance alone, so right from Achievements went down to Play.

## The travel reel, and a frame on everything focused (#816)

The reel on the map went with the panel it was in: since [#1118](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1118) the ways turn in [the strip](09-world-map.md#choosing-a-town), still on L2 and R2, and A is held to travel. The rest of this section stands.

Deovandski (2026-12-13), on a controller: the route line ("Sanbi ››› 3 places ››› Blood") "is not highlighted", and "When the user presses A on a place to travel to on the world map, it highlights the options on travel here And the user can use the left/right on dpad, and have LB/LT on the buttons of the carousel to go back/forth between the options. Have the A button appear on the current selection and the button below 'Travel'".

- **A frame on anything focused.** A control that explains itself (`Explain.attach`) can take a controller's focus even when it isn't a button: the route line, the chips. It now shows that with the frame a focused button has (`Explain._draw_focus`). A control that draws its own focus sets the meta `own_focus_look`.
- **A on another place goes straight to how he travels.** The place panel's focus lands on the travel reel. Left and right on the d-pad, and the shoulders (L1 and R1, LB and RB on an Xbox pad), turn it; their glyphs take the place of ‹ ›. On that panel the shoulders turn the reel instead of switching back to the map; B goes back to the map. I read "LB/LT" as the two shoulders, since the left trigger is a finger in the fight box *(inferred)*.
- **A shows on the card in view and on the Travel button,** and A on the reel travels (`ReelPicker.chosen`). With no money for the way, the button is greyed and A does nothing. The legend says "L1 R1 How he travels" and "A Travel".
- **Since [#836](https://github.com/Deovandski/Sinoi-the-fisherman/issues/836) the triggers turn the reel,** L2 and R2, as they turn every carousel, and L1 and R1 change the panel's tab.
- **For any screen:** a control can take A itself with `pad_accept() -> bool` (PadInput asks it first) and say where the legend's A goes with `select_spot(glyph)` (Prompts asks it).

## Hold to play (#541)

Deo's answer to question 4 ("yes!"), and on which games: "It will be good to test the variant of it on these" (the three Ready games then; Wake Trail left the list in [#588](https://github.com/Deovandski/Sinoi-the-fisherman/issues/588), when it became a snake game a held finger can't steer). Like Dave the Diver's "Automate button tapping", it's for everyone, touch and controller alike:

- **Settings › Accessibility › Hold to play** (off by default). It's kept with the controls, so the save needs no new version, and Reset to default keeps it.
- **Shake Rub** (`rub`): a finger held down anywhere rubs back and forth by itself, at a good, steady rub. On a phone it stands in for shaking.
- **Slide Guide** (`follow`): the held finger glides towards where the game wants it, at 0.9 box widths a second. The player can still steer, and a purple ring shows where the finger plays.
- The list of games and the glide speed are in `game/data/hold_to_play.json`. `FightStage` does the work, so no game's own script or entry changed, and the Ready lights stay green.
- Measured (`tests/test_hold_to_play.gd`, a finger held still in a corner for 8 seconds, difficulty 0.4): Shake Rub −0.27 off, +0.84 on; Slide Guide −0.59 off, +0.72 on.

## Sources

- TechPlugged and TechRadar on the August 2023 quality-of-life update: the controller is detected and its buttons shown, the cursor is hidden, and QTEs can be done with one button.
- Gameswelt on the same update: the controller type can be chosen (Xbox, DualShock 4, DualSense, Switch Pro).
- SteamDB: the game shows Steam Deck controller icons (Deck Verified).
- Game Accessibility Nexus review: remapping for keyboard and controller on Underwater, On Land and UI tabs, and "Automate button tapping".
- Family Gaming Database: "No Simultaneous Buttons".
- Steam community threads on button mashing (2023).
- Valve, "Getting your game ready for Steam Deck": the default controller layout, the on-screen keyboard, and prompts flipping between input types.
