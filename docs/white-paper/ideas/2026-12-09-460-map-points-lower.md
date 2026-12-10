# #460: World map: draw the place points at the base of each town's drawing

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-09 | Draw every place's point and name 5 px (of the 360 px map) lower, at the foot of its town's drawing, with the roads and the journey ending there | Deovandski (#460) | Done | Deo: "I want the points to appear at the base of the respective simbolic point". Drawn lower rather than moved in places.json, which matches the lore map's points exactly *(inferred)* | [09](../09-world-map.md), `Travel.point()` |
| 2026-12-09 | Some towns go lower than 5 px, each to where Deo marked it: a 'foot' per place in places.json | Deovandski (#460) | Done | Deo marked seven towns on the map: "For your reference, some of it should go lower like Forway. See black dots on this map", then eleven more: "Few more tweaks. Compare against the black dots" | `places.json` `foot` |
