# Playing on a Steam Deck (testing)

Sinoi the Fisherman will come to Steam alongside the Android and iPhone apps (issue #518). Until then, there are two ways to play it on a Steam Deck. Both are for testing. The game plays with the Deck's controls (#520), and on its landscape screen it fills the view at 3x, with the home screen and the fishing laid out side by side (#552).

1. **The web version in Chrome** works today, with the touchscreen.
2. **The debug build** runs the game itself on the Deck. It's closer to what a Steam release would be.

## 1. The web version in Chrome

The game's website is <https://deovandski.github.io/Sinoi-the-fisherman/>, and the game itself is at `/play/`.

### Add Chrome to Steam (once)
- **From Game Mode:** Library › the **Non-Steam** tab (R1 to switch tabs) › **Add Chrome**. Steam installs it for you.
- **Or from Desktop Mode** (STEAM button › Power › Switch to Desktop):
  1. open **Discover** (the shopping bag) and install **Google Chrome**;
  2. open **Steam** › **Library** › **Add a Game** (bottom left) › **Add a Non-Steam Game**;
  3. tick **Google Chrome** › **Add Selected Programs**;
  4. back to Game Mode with the **Return to Gaming Mode** icon on the desktop.

### Make a "Sinoi the Fisherman" shortcut
1. In Game Mode, open the Chrome shortcut's **Properties** (the gear on its page, or the Options button on it in the Library).
2. Change its name to **Sinoi the Fisherman**.
3. In **Launch Options**, leave what's there and add this at the end, after a space:

   ```
   --window-size=1024,640 --force-device-scale-factor=1.25 --device-scale-factor=1.25 --kiosk "https://deovandski.github.io/Sinoi-the-fisherman/play/"
   ```

   `--kiosk` opens the page full screen with no tabs or address bar; the other options fit it to the Deck's screen.
4. Press **Play**. To leave, press the STEAM button › **Exit game**.

To keep plain Chrome too, add Chrome again as another non-Steam game (step 3 of Desktop Mode).

### Playing it
- **Touch the screen** to play, the same as on a phone. The fight box takes two fingers when a fish asks for it.
- The **trackpads and sticks** work as a mouse in Chrome for now, which plays as one finger. Once #520 lands, a mouse player gets the CPU playing the second finger. Then, in the shortcut's **Controller Settings**, pick the **Gamepad** layout so the game sees the Deck as a controller.
- The game is laid out for a phone, so some screens look wide and empty until the landscape layout (#518).
- Saves are kept by Chrome, separate from your phone's. Move one with Settings › Save › **Export save** and **Import save**.

## 2. The debug build (the game itself)

Every change to the game builds a Linux version for the Deck: GitHub › **Actions** › **Steam Deck debug build** › the latest run › **Artifacts** › `sinoi-the-fisherman-steam-deck-debug` (you need to be signed in to GitHub). It's a test build, not a Steam release.

### Put it on the Deck (Desktop Mode)
1. Download the artifact in Chrome or Firefox on the Deck, or on a computer and copy it over (a USB stick or a microSD card).
2. Unzip it into a folder of its own, for example `Home/Games/Sinoi/`. You get one file, `sinoi-the-fisherman.x86_64`.
3. Make it runnable: right-click it › **Properties** › **Permissions** › tick **Is executable**. (Downloads from GitHub lose that tick; in a terminal it's `chmod +x sinoi-the-fisherman.x86_64`.)
4. Open **Steam** › **Add a Game** › **Add a Non-Steam Game** › **Browse…**, pick the file, then **Add Selected Programs**.
5. Back in Game Mode, it's in the **Non-Steam** tab. Rename it **Sinoi the Fisherman** in its Properties if you like.

For a newer build, replace the file with the new one (and tick **Is executable** again). The Steam shortcut keeps working.

### Playing it
- It opens **fullscreen** (#547), in landscape at 3x (#552): bigger pixels than a phone's. A 4K screen gets the same view at 9x. Since #558 it starts fullscreen from its first frame, and the last fraction of a pixel is stretched away, so there's no black frame. **Quit game** is at the bottom of Settings (the gear).
- On **Debug › Fish games** (and the other test screens) the controller plays the fight; **View** (⧉) opens the screen's menus, and **B** goes back to the box. **F11** or **Alt+Enter** switches to a window and back (on the Deck, a keyboard or Steam's on-screen keyboard).
- **Touch the screen**, or use the Deck's controls (#520): the sticks and the shoulder buttons are the fingers in a fight, and the d-pad, A and B work the menus.
- Its saves are on the Deck, in `Home/.local/share/godot/app_userdata/Sinoi the Fisherman/` (separate from Chrome's).
- It's a debug build: if something breaks, **Report issue** in Settings fills in a GitHub issue with what the game saw.

## Next
- #520: the controller, the trackpads and the gyro, and menus with the buttons.
- #518: the landscape layout and the Steam release itself, once the game is feature complete.
