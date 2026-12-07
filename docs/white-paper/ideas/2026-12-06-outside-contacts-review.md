# Outside contacts review

Deovandski (2026-12-06) asked Claude to review every place the website and the game contact another site, then to fix the three findings. No issue number: the review and the request were made in conversation.

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-06 | The privacy policy names every outside site a link goes to (it only said Amazon and GitHub), and CI fails when a link, a loaded file or a network request isn't agreed in `tools/outbound.json` | Claude's review, Deo: "Fix those three" | Done | The policy has to be true, and a check keeps it true after the next new link *(inferred)* | [BUILDING](../../BUILDING.md#what-the-builds-trust), `PRIVACY.md` |
| 2026-12-06 | CI installs Godot only when the download matches a SHA-512 kept in the repo (`tools/godot.sha512`), which is also the one place the Godot version is written | Claude's review, Deo: "Fix those three" | Done | A plain `curl` ran whatever the download returned; the checksums are committed so a version change is a reviewed diff *(inferred)* | [BUILDING](../../BUILDING.md#what-the-builds-trust) |
| 2026-12-06 | Every GitHub Action is pinned to a commit, with its release in a comment | Claude's review, Deo: "Fix those three" | Done | A tag like `@v7` can be moved to other code, which would then run with the repo's token *(inferred)* | [BUILDING](../../BUILDING.md#what-the-builds-trust) |
| 2026-12-06 | Dependabot to keep the pinned actions up to date | Claude | Not done | Its pull requests come from an account that isn't Deovandski, which the outside-contributions rule (#362) says to flag and not run; `tools/pin_actions.py --update` does the same job by hand *(inferred)*. **Ask Deo** if he wants it anyway | `tools/pin_actions.py` |
| 2026-12-06 | Stats for nerds makes a link only from an address on this site or an `https://` one | Claude's review, Deo: "Fix those three" | Done | `stats.json` is our own build's file, but the page treats it as data: a `javascript:` address in it would have run on a press *(inferred)* | `site/debug/debug.js` |
| 2026-12-06 | The checked download, the action pinning and the outside-contacts check also live in Deovandski/Deo-Scripts, for other projects | Deo: "Add any shareable scripts into Deo-Scripts repo" | Done | Deo's words | Deo-Scripts `Python/` |
