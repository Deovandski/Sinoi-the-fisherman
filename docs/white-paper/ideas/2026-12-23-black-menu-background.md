# Home screen going black during an easter egg

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-23 | No picture in the game is wider or taller than 4096 pixels; a longer sprite sheet runs on in rows | Claude | Kept | Deovandski: "The background was playing just fine and then suddenly it went black for about 5 seconds." The bottle's sheet was 9600 pixels wide, and a device whose limit is lower draws it as solid black for the 6.4 seconds it plays | `tools/mock_art.py` (`MAX_SIDE`), `tests/test_assets.gd`, [illustrator brief](../../art/illustrator-brief.md) |
| 2026-12-23 | The home screen's easter eggs roll 1 in 39 every second | Deovandski | Kept | Asked again on 2026-12-23 and already so since #878 | `game/data/menu_events.json` |
