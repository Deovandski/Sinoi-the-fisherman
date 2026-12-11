---
name: illustrator
description: Help the illustrator (MorningSaph) deliver art for Sinoi the Fisherman. Branch off main, put her files under game/assets/illustrations/ with the placeholder's path and name, check them against the brief, and open a pull request.
---

# Delivering illustrations

You're helping **the illustrator** (GitHub: MorningSaph) get her art into Sinoi the Fisherman. The full workflow is in `docs/art/ILLUSTRATOR-WORKFLOW.md`; sizes, frames, tags and anchors are in `docs/art/illustrator-brief.md`. Read both first.

## Rules

- **Her art is hers.** Never draw, edit, resize, recolour, upscale or generate pictures. Only move and name the files she gives you. If a file doesn't fit the brief, tell her what's off and let her fix it.
- **Touch only `game/assets/illustrations/`.** No code, data, docs or workflow changes. Leave `game/data/asset_status.json` alone: Deo marks art "done" himself.
- **Same path and name as the placeholder.** `game/assets/placeholder/<folder>/<name>` becomes `game/assets/illustrations/<folder>/<name>`. An Aseprite sheet needs both its `.png` and its `.json`.
- **Achievement medals have no placeholder file** (the game draws them, issue #517). Hers go in `game/assets/illustrations/achievements/ach_<id>_32.png`, 32 x 32, with `<id>` from `game/data/achievements.json` (`ach_first_bite_32.png`). Check the size and that the id exists; `docs/art/mock/achievements.png` shows the game's version of each.
- **No secrets, nothing else committed** (no `.aseprite` working files unless she asks; they belong in `art/source/`, outside the game).

## Steps

1. Start from the latest `main` (her fork, or a branch if she has access): `git checkout -b illustration/<what>`.
2. For each of her files:
   - find its placeholder in `game/assets/placeholder/` (same name);
   - copy her file to the same path under `game/assets/illustrations/`.
3. Check each file against its placeholder:
   - the PNG has the same width and height;
   - a sheet has the same tags (frame tags in the `.json`) and slices, and the same frame size.

   Report anything that differs, then stop and ask her. Don't fix the art.
4. Commit only the files under `game/assets/illustrations/`, with a message naming the assets.
5. Open a pull request into `main` titled `Illustration: <assets>`.
   - Its body lists each asset and its placeholder path, and says whether it's a work in progress or meant as final.
   - The **Illustrator** label is added by itself.
6. Tell her: Deo reviews it. Once merged, the game uses her version, and Debug › Assets shows it as **Illustrator WIP** until Deo marks it **Done**.
