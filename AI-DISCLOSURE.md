# AI Disclosure

This project is built with an AI assistant, **Claude** (by Anthropic), working under the direction of Deovandski Skibinski Junior. This page says plainly which parts are human work, which parts the AI wrote, and how the two fit together. It follows the same approach as the [Vraki West March Campaign's disclosure](https://github.com/Deovandski/Vraki-West-March-Campaign-D-D/blob/main/AI-DISCLOSURE.md).

<!-- "At a glance" is also the game's AI info screen: tools/sync_site.py copies it into game/data/ai_info.json. Keep each line short. -->
## At a glance

### Made by people

- The #HusbandOutWorld world: its lore, places, characters and names (Deovandski).
- The series art (Mitsukiven and Feiourm).
- The game's idea, its rules and every design decision (Deovandski).
- The architecture and system design: how the game, website, saves, translations and build fit together (Deovandski).
- The final art, drawn by the illustrator over the placeholders.
- Directing, playtesting and approving every change (Deovandski).

### Made with AI (Claude)

- The game's code and tests, the website and the build.
- The research, and the drafts of the white paper and the illustrator brief.
- The placeholder art and sound effects, made in code until the final versions arrive.
- The translations of the game and the website.

### Made with AI by Deovandski

- The music: his own tracks, made with Suno, an AI music generator.

## In more detail

- **The world is human-made.** The #HusbandOutWorld world, its lore, kingdoms, characters and names come from Deovandski Skibinski Junior. The series illustrations are by **Mitsukiven** and **Feiourm**.
- **The world map was drawn by people, and its seasons were made with AI.** Mitsukiven and Feiourm drew the original world map of the series. On top of it, AI was used to change the map's own layers, so that it has a spring, a fall, a winter and snowy days, and above all to turn one season into the next. No image model was used, and the original map is unchanged. How and why is in [The Writers' Room](https://husbandoutworld.com/writers-room/#seasons).
- **The game concept and design decisions are human.** Deovandski set the concept (an active, touch-first fishing game in the world of Vraki), the rules (the Vraki months as the seasons and the time of day both changing which fish bite, moved by playing and never by the real clock; no idle play; free with no ads or purchases; the fish-naming method, and new fish written into the World Lore first) and every design decision recorded in the white paper (the fight box, one-to-two-finger play, the shadow pad and then the one box with an offset cursor, forgiveness settings, bait and tackle as the intended counter, the main loop, markets, loans, Hash fish, travel and the road, the backpack's tabs).
- **The architecture and system design are human.** Deovandski is the project's technical architect. He designed how the repository is organised and how the parts work together: the game, the website, the save format and its versions, the translations, the build and the deploy. He also set the rules they follow, such as one source for anything shown twice. Claude writes the code inside that design.
- **Every decision, and why, is in the [white paper](https://github.com/Deovandski/Sinoi-the-fisherman/tree/main/docs/white-paper).** Its ideas log keeps every idea that was proposed, with who raised it, whether it was kept or cut, and the reason. Its research is credited to Deovandski and Claude: he brings the games and what he wants from them, and Claude looks them up.
- **Much of the code and writing is AI-assisted.** The research, the white paper drafts, the illustrator brief, the Godot code, the Android app's share plugin (Java), the website and the build workflows were written by Claude following Deovandski's direction.
- **Placeholder art and sound are made by the AI; final art is human.** During development, Claude draws the placeholder sprites, backgrounds and the intro webcomic in code (`tools/mock_art.py`, `tools/world_map.py`) and makes the placeholder sound effects in code too (`tools/sound_gen.py`; it made placeholder music as well, until Deovandski's tracks replaced it). The money icons are the series' own ball art, scaled down by code (`tools/ball_icons.py`). The project's illustrator draws the final art over those templates. In the game, Debug › Assets shows a light for every picture: **AI** (a placeholder), **Illustrator WIP** or **Done!**; Debug › Music shows **AI**, **Deo Review** or **Suno (AI)** for each track, and Debug › Sound effects **AI**, **Deo Review** or **TBD** for each sound.
- **The soundtrack is AI-generated, by Deovandski.** He makes all of the game's music with [Suno](https://suno.com/@deovandski), an AI music generator, and picks where each track plays.
- **Bands are welcome to play it for real.** If your band wants to record a real-life version of one of the game's tracks, get in touch with Deovandski through [deovandski.com](https://deovandski.com/) and he'll share the song. He uses Suno because there's only so much he can do alone: the game is free, with no ads, and brings in no money, because its true purpose is to be a way into his world and the #HusbandOutWorld novels.
- **The photos and series art on the game's Support us screen** are Deovandski's own photo and the series' illustration, not AI.
- **Translations are AI-written.** The translations of the game and the website are written by Claude ahead of time, and every translated page of the website says so in a banner.
- **A human decides.** Deovandski directs the work, reviews it and chooses what is committed. If something here contradicts the #HusbandOutWorld series, **the series wins**: please open an issue.

## Attribution statement

> **AI system:** Claude, a large language model by Anthropic, used as an assistant with access to this repository and the #HusbandOutWorld repositories (from November 2026).
> **Human contribution:** the world, lore and characters; the series art; the game concept, requirements and design decisions; the repository's architecture and system design; direction, playtesting and approval of the work; final art (illustrator).
> **AI contribution:** market and technical research; drafting the white paper and the illustrator brief; writing the Godot project, tests, website and workflows; placeholder art, sounds and music; the translations of the game and the website.
> **AI system (music):** Suno, an AI music generator, used by Deovandski to make the soundtrack (from December 2026).
> **Accountability:** Deovandski Skibinski Junior.
