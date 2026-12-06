# #301: The flash at the end of a trip

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-05 | Get rid of the flash at the end of a trip, or cover it with a dark fade | Deovandski (#301) | Done | Deo: "The screen did some sort of flash right at the end of the travel and the pop-up appearing. If you can't get rid of that flash or whatever is changing very quickly, put up a dark fade to handle it" | [09 world map](../09-world-map.md#on-the-road-road-events) |
| 2026-12-05 | The cause: one empty frame at the scene change, then one frame of the map's top left corner (Gandew's desert) before the map placed itself | Claude (#301) | Found | Caught frame by frame | `game/scripts/play_map.gd` |
| 2026-12-05 | The map stays hidden until it has placed itself, on every opening | Claude (#301) | Done | The corner frame flashed on Play from Home and on every way back to the map too *(inferred)* | `game/scripts/play_map.gd` |
| 2026-12-05 | After a trip: a short fade to dark on the road (0.2 s), and the dark lifts on the map (0.3 s) | Deovandski (#301) | Done | Godot's empty frame between scenes can't be skipped with change_scene; under the dark it can't be seen *(inferred)* | `game/scripts/ui/screen_fade.gd` |
| 2026-12-05 | The fade and the empty frame between screens are black, not the game's dark blue | Deovandski (#303) | Done | Deo: "Instead of the dark blue shade for the 'flicker' screen can we have a black screen? Makes better sense" | `game/scripts/ui/screen_fade.gd`, `game/project.godot` |

Research by Deovandski and Claude.
