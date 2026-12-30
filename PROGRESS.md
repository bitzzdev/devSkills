# Progress

## Done
- [x] Fixed jq `label` reserved-keyword failure in `codex --personal` install (`b8d5e06`)
- [x] Added documentation and change-tracking rules to `rules/AGENTS.md` and `rules/bitzzdev.md` (`cfddfd8`)
- [x] Renamed `.progress.md` to `PROGRESS.md` todo list, removed `cstate/` (`00afdcd`)
- [x] Clarified bitzzdev docs rules: PROGRESS.md issues with CURRENT_ISSUES.md (`1aec005`)
- [x] Added bitzzdev rule to fix branch diversions without force-pushing (`49293da`)
- [x] Created universal devskills CLI (`scripts/devskills`): self-installs, persists flags, auto-refreshes from GitHub, runs installer with saved flags, no push/promote (`c07debf`)
- [x] Fixed validate.sh byte limit so CI passes with documentation rules (`83679b4`)
- [x] CI green for `83679b4` and `38d5f9b` on GitHub dev
- [x] Merged GitLab dev lineage into local dev without force-pushing (`92faf49`)
- [x] Pushed merge to both GitHub and GitLab dev (both fast-forwards)
- [x] CI green for merge commit `92faf49` and `a6b3905`
- [x] Promoted `a6b3905` to pre-prod on both GitHub and GitLab (`9e7c6f0`)
- [x] Codex `--personal` UserPromptSubmit hook prints both AGENTS.md and bitzdev.md personal rules (`scripts/install-prompt-hooks.sh`)
- [x] Added branch and promotion automation rules to `rules/AGENTS.md` and `rules/bitzzdev.md` (ensure branches exist, GitLab path matches GitHub, watch dev CI until green then promote to pre-prod without human confirmation, prod only with human verification, maximize automation before stopping)
- [x] Added documentation-always-current rule to `rules/AGENTS.md` and `rules/bitzzdev.md` (create docs/ if missing, update docs/, CHANGELOG.md, README.md, PROGRESS.md, CURRENT_ISSUES.md on every code change)
- [x] Pushed `6ef7144` to GitHub dev, CI green, pushed to GitLab dev
- [x] Promoted dev `6ef7144` to pre-prod on both GitHub and GitLab (`356b5fb`)

## In progress
- [ ] None

## Future plans
- [ ] Promote to prod only with explicit human verification of the exact `pre-prod` revision (`356b5fb`)
- [ ] Keep PROGRESS.md, CURRENT_ISSUES.md, CHANGELOG.md, README.md, docs/ current with every code change
