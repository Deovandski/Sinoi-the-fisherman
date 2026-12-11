# Illustrator workflow

How the illustrator (**MorningSaph** on GitHub) delivers art, and how Deo reviews it (issue #433; Deovandski, 2026-12-08).

Deo: *"we need to setup a workflow for MorningSaph to be able to branch off, change art assets, then merge back in with a PR, and have her PRs labelled "Illustrator" which will also update the related assets tags to "illustrator WIP" once it merges and when I review and approve I create a new PR that says the given illustration is done (or the illustrator may submit a new WIP version as needed until I say it is done)."*

## The steps

1. **Branch off.** Fork the repository (or make a branch, if Deo gave you access), starting from the latest `main`.
2. **Find the placeholder.** Every picture in the game is in `game/assets/placeholder/`, and **Home › Debug › Assets** in the game shows them all. `docs/art/illustrator-brief.md` gives each one's size, frames, tags and anchor point.
3. **Draw your version** at the same size, keeping the same canvas, frames, tags and anchor.
4. **Put it in `game/assets/illustrations/`**, under the same folder and file name as the placeholder:
   - `placeholder/characters/sinoi.png` becomes `illustrations/characters/sinoi.png`;
   - an Aseprite sheet needs both its `.png` and its `.json`.
   - achievement medals (#517) have no placeholder file, because the game draws them from its other art: yours go in `illustrations/achievements/ach_<id>_32.png` (32 x 32, the ids are in `game/data/achievements.json`), and `docs/art/mock/achievements.png` shows the game's version of each. They aren't in Debug › Assets.
5. **Open a pull request** into `main`, with the asset names in the title (for example "Illustration: Sinoi (idle, cast, reel)").
   - It gets the **Illustrator** label by itself (`.github/workflows/illustrator.yml`, then `illustrator-label.yml`).
   - Touch only `game/assets/illustrations/`. A PR that changes anything else is flagged for Deo to look at first.
6. **Deo reviews and merges.**
   - The game then uses your version instead of the placeholder.
   - In Debug › Assets its light turns to **Illustrator WIP** by itself. Nothing else needs changing.
7. **More versions.** Send a new PR with the same file names whenever you have a new version. Each merge replaces the last.
8. **Done.** When Deo approves the final version, he (or Claude, at his request) opens a PR that sets the asset to `"done"` in `game/data/asset_status.json`. Its light turns **Done!**.

## Using Claude or another AI

You can ask an AI to help with the repository work: making the branch, putting the files in the right folders, checking names and sizes against the brief, and opening the PR.

- **Claude:** the skill `.claude/skills/illustrator/SKILL.md` tells Claude Code how.
- **Another AI:** point it at this page.

The AI handles files and Git only. The art is yours: it never draws, edits or regenerates your pictures.

## Why it's safe to merge

An illustration is a picture and its Aseprite data, not code. Every other change from someone other than Deo still goes through his interview first (CLAUDE.md, "Outside contributions").
