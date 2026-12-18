# #442: The Illustrator label without pull_request_target

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-09 | Split the Illustrator workflow: a `pull_request` run with a read-only token, then a `workflow_run` labeller with a write token that finds the PR through the API and reads only its file names | Claude (#442), after Deovandski spotted the failing runs ("Something is off on the pipelines") | Done | From 2026-12-02 GitHub blocks `pull_request_target` in public repositories unless an Actions event policy allows it, so every Illustrator run failed at startup. GitHub's advice is to split the work; it needs no change to the repo's settings, and the labeller still never checks out the PR | `.github/workflows/illustrator.yml`, `.github/workflows/illustrator-label.yml` |
| 2026-12-09 | Allow `pull_request_target` with an Actions event policy instead | Claude (#442) | Cut | It would bring the old workflow back as it was, but only Deo can change the setting, and the split works without it *(inferred)* Deovandski, 2026-12-18: "keep split." | Repo settings |
