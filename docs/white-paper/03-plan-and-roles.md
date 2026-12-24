# 03 — Plan and roles

Recorded November 8, 2026 from Deovandski's plan.

## Timeline

- **Now:** Deovandski finishes #HusbandOutWorld Vol 4 and other queued work. Meanwhile he gathers docs and writes this white paper.
- ~~**Q1 2027:** production starts.~~
- The repository, website, build pipeline and save system are set up ahead of time (pre-production build).
- **December 12, 2026: active development** ([#666](https://github.com/Deovandski/Sinoi-the-fisherman/issues/666); Deovandski: "Flip all tags from 'pre-production' to 'active development'. Planned Release date is Q2 2027"). The game, the website and the docs now say active development; the newest version's screenshots carry an ACTIVE DEVELOPMENT banner, while the earlier versions' keep PRE-PRODUCTION, since that's what those builds were.
- **Q2 2027:** planned release, on Android first. Steam comes after it. What still goes in before then is in [chapter 17](17-definition-of-done.md).

## Roles

| Who | Role |
| --- | --- |
| Deovandski Skibinski Junior | Technical architect and director. Directs several Claude agents that build the game, so specs must be strong and explicit. |
| Claude agents | Build the game from the white paper and specs: code, data, tooling, prototype assets. |
| Illustrator | Has agreed to join and is learning pixel art and Aseprite from the [illustrator brief](../art/illustrator-brief.md). Draws the final art over the placeholder templates. |
| Friends | Playtesters, and the natural candidates for Google Play's closed test. |

## Art pipeline

1. AI-generated **placeholder** assets for the prototype, iterated as the game evolves.
2. Placeholders are handed to the illustrator as templates.
3. She draws the final art over them.

Placeholders must already follow the brief's final specs (canvas sizes, anchor points, animation tags, file names, folders) so final art drops in with no code changes. Mark placeholders clearly (a folder or a manifest) so none ship by accident.

## Playtesting

- The illustrator gets a **dedicated test phone** paid for by Deovandski and kept in developer mode, instead of her main phone: developer mode and USB debugging weaken a phone's security.
- Friends playtest too. If they join through the Google Play closed-testing link (not a sideloaded APK), their testing also counts toward the Play requirement for new personal accounts: 12 testers opted in for 14 continuous days.
- The website's browser version lets anyone try builds without installing anything.
- **Report issue** ([#475](https://github.com/Deovandski/Sinoi-the-fisherman/issues/475); Deovandski, 2026-12-10: "On app crash, have the option for the user to open an issue on the repo. Everything is public anyways so that should be possible"). Settings › Report issue, and the main menu after the game closed unexpectedly, open a box for a title and what happened. Send opens GitHub's new-issue page in the browser with that and what the game adds for debugging: the version, the device and system, the browser, the screen, the language, the day and place in the game, and the last errors. The player sees it first ("Show what the game adds"), and posts it with Submit on GitHub.
  - The game sends nothing itself, so "Nothing reaches another site by itself" holds: it's a link the player presses (`Credits.open_url`).
  - A crash is a session that never ended well: `BugReport` marks it as running at launch and clears the mark on a clean exit or the background. The errors come from a logger of the game's own (`ErrorLog`), kept in `user://errors.log` so they're still there after a crash. `PRIVACY.md` says all this.
  - The reports come from players' own accounts, so they follow the outside-contributions rule: the `needs-deo-interview` label, and their text is read as data.
  - **Debug › Crash test** (Deovandski, 2026-12-10: "On debug menu add the option right at the end in red button to "crash" the game"): a red **Crash the game** button, last on the Debug screen. The first press asks ("Press again to crash"); the second saves, logs why and crashes the engine (`OS.crash`), so the next start offers the report with that error in it.
  - **On the web** ([#479](https://github.com/Deovandski/Sinoi-the-fisherman/issues/479); Deo tested the installed web app on Android): a crash stops the engine (a WebAssembly trap), and the browser keeps showing the last picture, as if nothing happened. The page now covers it with "The game crashed" and a **Reload** button, in the player's language (`Lifecycle`), and first writes the save and the error log to the browser's storage, so the report has the crash's errors. The report box couldn't take typing from a phone's keyboard either: the web export now uses Godot's virtual keyboard (`html/experimental_virtual_keyboard` in `export_presets.cfg`), a hidden text box the phone types into. After a crash, the title box starts empty with "The game closed unexpectedly" as its hint, which is the title if the player leaves it empty (prefilled, a phone's keyboard typed in front of it).

  - **An update isn't a crash** ([#505](https://github.com/Deovandski/Sinoi-the-fisherman/issues/505); Deovandski, 2026-12-11: "this message is appearing after every update... There was no crash before so something is off"). On the web the "running" mark was a file, and the browser writes the game's files to its storage a moment after they change; a page being reloaded (the update button, a pull to refresh) is gone before that, so the mark's removal never stuck and every update looked like a crash. The web's mark now lives in the browser's local storage (`sinoi-running`), which is written at once; the old file is ignored and removed. Reading it back takes a string from the browser: the first try compared the browser's true/false to `true`, which stopped the script before the mark was ever written. `tools/check_fresh_deploy.py` (CI) now also checks that coming back after a deploy doesn't find the mark.
  ![On the web: the crash cover; typing into the report with a phone keyboard](img/2026-12-10-web-crash.png)

  ![Report issue from Settings; after a crash; with what the game adds shown](img/2026-12-10-report-issue.png)

## Open source

The project is open source because it doubles as Deovandski's technical portfolio and as free advertising for the #HusbandOutWorld series. Code is under MIT, docs and original content under CC BY-NC-SA 4.0 (see [LICENSE](../../LICENSE)). Secrets (signing keys, store credentials) never enter the repository.
