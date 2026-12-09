# Illustrations

The illustrator's art goes here (issue #433). Each file has **the same path and name as the placeholder it replaces** in `game/assets/placeholder/`. For example:

| Placeholder | Illustration |
| --- | --- |
| `game/assets/placeholder/characters/sinoi.png` + `sinoi.json` | `game/assets/illustrations/characters/sinoi.png` + `sinoi.json` |
| `game/assets/placeholder/fish/fish_karkoi_big32.png` | `game/assets/illustrations/fish/fish_karkoi_big32.png` |
| `game/assets/placeholder/spots/bg_sanbi_far.png` | `game/assets/illustrations/spots/bg_sanbi_far.png` |

- **The game uses the illustration when there is one**, and the placeholder otherwise (`Art.find()` in `game/scripts/art/art.gd`).
- **An Aseprite sheet** (`.png` + `.json`) counts only when both files are here.
- **The light:** once an illustration is merged, the asset shows as **Illustrator WIP** in Home › Debug › Assets. When Deo approves it, he marks it **Done** in `game/data/asset_status.json`.
- **Sizes, tags and anchors:** keep them as `docs/art/illustrator-brief.md` describes, so the art drops in with no code change.

The whole workflow, step by step, is in [`docs/art/ILLUSTRATOR-WORKFLOW.md`](../../../docs/art/ILLUSTRATOR-WORKFLOW.md).
