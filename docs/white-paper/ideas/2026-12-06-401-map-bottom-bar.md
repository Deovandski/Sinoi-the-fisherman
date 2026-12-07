# #401: the world map's bottom bar, the Settings panel and the city pop-up

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-06 | Remove the weather button from the map's bottom bar | Deovandski (#401) | Done | "the panel of the city gives that info anyways" | [09 world map](../09-world-map.md), `play_map.gd` |
| 2026-12-06 | Move the Backpack and level/Skills buttons from the top bar to the bottom, with a new Journal button | Deovandski (#401) | Done | Play testing *(inferred: the top bar was crowded, and the bottom is where the thumb is)* | `play_map.gd`, `hud_icons.gd` (`journal`) |
| 2026-12-06 | No Journal button on the Skills screen | Deovandski (#401) | Done | The map's bottom bar opens it now | `sinoi_screen.gd` |
| 2026-12-06 | Overlay panels fit themselves again when their contents change size | Claude (#401) | Done | The Settings panel stayed as tall as its first, wrongly wrapped layout | `ui/overlay_panel.gd` |
| 2026-12-06 | The city pop-up keeps no room for a scroll bar; it scrolls by dragging | Claude (#401) | Done | Deo saw the gap down its right side; a bar coming and going used to freeze the game (#291), so it never shows | `play_map.gd` |
