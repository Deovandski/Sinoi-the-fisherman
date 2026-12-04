# Ideas log: one file per issue

The rest of the [ideas log](../05-ideas-log.md), from 2026-12-03 on. Each issue (or PR) that proposes, keeps, cuts, replaces or changes an idea gets **its own file** here, so two open PRs never edit the same lines and the log stops causing merge conflicts ([#200](https://github.com/Deovandski/Sinoi-the-fisherman/issues/200)).

- **Name:** `YYYY-MM-DD-<issue>-<slug>.md`, e.g. `2026-12-03-200-places-sinoi-wont-go.md` (the date the issue was opened, so the folder lists in order). No issue: `YYYY-MM-DD-<slug>.md`.
- **Inside:** a `# #<issue>: <title>` heading and the same table as the log, one row per idea:

```
| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-03 | ... | Deo (#200) | Testing | Deo: "..." *(inferred)* | [09 world map](../09-world-map.md) |
```

- Links from here go up a folder: `../09-world-map.md`.
- A later change to the same idea (Testing to Done, say) edits that issue's file, or adds a row to the new issue's file that changed it.
- The reason rule is the same as before: record the why; mark Claude's guesses *(inferred)*; **Why: ask Deo** when it can't be inferred.

`python3 tools/ideas_log.py` prints the whole log (the old table and these files) in date order; `--check` (run by CI) checks every file here has the table and six columns per row, and that nobody added rows to the old table.
