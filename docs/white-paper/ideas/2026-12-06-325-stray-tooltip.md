# #325: A finger doesn't hover

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-06 | The "Achievements" tooltip turning up on the home screen now and then | Deovandski (#325) | Done | Deo: "once in awhile the 'hover' action seems to appear on the achievements menu button… goes away when I click on the screen" | `game/scripts/autoload/touch_scroll.gd` |
| 2026-12-06 | When a finger lifts, the resting mouse moves off the screen, so nothing stays hovered; a real mouse keeps its hover | Claude (#325) | Done | Godot keeps the last tap's spot as where the mouse rests; Back on Achievements is where the trophy is, so the trophy was hovered after going back (reproduced in the smoke test) | `game/scripts/autoload/touch_scroll.gd`, `game/tests/smoke_scenes.gd` |

Research by Deovandski and Claude.
