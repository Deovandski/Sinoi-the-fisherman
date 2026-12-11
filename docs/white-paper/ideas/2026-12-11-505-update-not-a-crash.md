# #505: an update isn't a crash

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-11 | On the web, the "the game is running" mark lives in the browser's local storage instead of a file | Claude (#505) | Done | Deo: "this message is appearing after every update... There was no crash before so something is off". The web's files reach the browser's storage a moment after they change, and a reloaded page is gone before that, so every update (and pull to refresh) left the mark behind; local storage is written at once | `BugReport`, [03](../03-plan-and-roles.md) |
| 2026-12-11 | The fake-deploy check in CI also checks that coming back after a deploy doesn't find the mark | Claude (#505) | Done | So a later change to the page's exit can't bring the false crash back unseen *(inferred)* | `tools/check_fresh_deploy.py` |
