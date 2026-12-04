# AI Disclosure

This project is built with an AI assistant, **Claude** (by Anthropic), working under the direction of Deovandski Skibinski Junior. This page says plainly which parts are human work, which parts the AI wrote, and how the two fit together. It follows the same approach as the [Vraki West March Campaign's disclosure](https://github.com/Deovandski/Vraki-West-March-Campaign-D-D/blob/main/AI-DISCLOSURE.md).

<!-- "At a glance" is also the game's AI info screen: tools/sync_site.py copies it into game/data/ai_info.json. Keep each line short. -->
## At a glance

### Made by people

- The #HusbandOutWorld world: its lore, places, characters and names (Deovandski).
- The series art (Mitsukiven and Feiourm).
- The game's idea, its rules and every design decision (Deovandski).
- The final art, drawn by the illustrator over the placeholders.
- Directing, playtesting and approving every change (Deovandski).

### Made with AI (Claude)

- The game's code and tests, the website and the build.
- The research, and the drafts of the white paper and the illustrator brief.
- The placeholder art and sound effects, made in code until the final versions arrive.
- The website's translations, marked as AI-translated.

### Made with AI by Deovandski

- The music: his own tracks, made with Suno, an AI music generator.

## In more detail

- **The world is human-made.** The #HusbandOutWorld world, its lore, kingdoms, characters and names come from Deovandski Skibinski Junior. The series illustrations are by **Mitsukiven** and **Feiourm**.
- **The game concept and design decisions are human.** Deovandski set the concept (an active, touch-first fishing game in the world of Vraki), the rules (no seasons, day and night only as play time, no idle play, free with no ads or purchases, the fish-naming method) and every design decision recorded in the white paper (the fight box, one-to-two-finger play, the shadow pad and then the one box with an offset cursor, forgiveness settings, bait and tackle as the intended counter, the main loop, markets, loans and Hash fish).
- **Much of the code and writing is AI-assisted.** The research, the white paper drafts, the illustrator brief, the Godot code, the website and the build workflows were written by Claude following Deovandski's direction.
- **Placeholder art and sound are made by the AI; final art is human.** During pre-production, Claude draws the placeholder sprites, backgrounds and the intro webcomic in code (`tools/mock_art.py`, `tools/world_map.py`) and makes the placeholder sound effects in code too (`tools/sound_gen.py`; it made placeholder music as well, until Deovandski's tracks replaced it). The money icons are the series' own ball art, scaled down by code (`tools/ball_icons.py`). The project's illustrator draws the final art over those templates. In the game, Debug › Assets shows a light for every picture: **AI** (a placeholder), **Illustrator WIP** or **Done!**; Debug › Music shows **AI**, **Deo Review** or **Suno (AI)** for each track, and Debug › Sound effects **AI**, **Deo Review** or **TBD** for each sound.
- **The soundtrack is AI-generated, by Deovandski.** He makes all of the game's music with [Suno](https://suno.com/@deovandski), an AI music generator, and picks where each track plays.
- **The photos and series art on the game's Support us screen** are Deovandski's own photo and the series' illustration, not AI.
- **Translations are AI-written.** The website's translations are written by Claude ahead of time, and every translated page says so in a banner.
- **A human decides.** Deovandski directs the work, reviews it and chooses what is committed. If something here contradicts the #HusbandOutWorld series, **the series wins**: please open an issue.

## Attribution statement

> **AI system:** Claude, a large language model by Anthropic, used as an assistant with access to this repository and the #HusbandOutWorld repositories (from November 2026).
> **Human contribution:** the world, lore and characters; the series art; the game concept, requirements and design decisions; direction, playtesting and approval of the work; final art (illustrator).
> **AI contribution:** market and technical research; drafting the white paper and the illustrator brief; writing the Godot project, tests, website and workflows; placeholder art, sounds and music; the website's translations.
> **AI system (music):** Suno, an AI music generator, used by Deovandski to make the soundtrack (from December 2026).
> **Accountability:** Deovandski Skibinski Junior.
