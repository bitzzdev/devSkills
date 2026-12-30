# Progress

## Done
- [x] Fixed jq `label` reserved-keyword failure in `codex --personal` install (`b8d5e06`)
- [x] Added documentation and change-tracking rules to `rules/AGENTS.md` and `rules/bitzzdev.md` (`cfddfd8`)
- [x] Renamed `.progress.md` to `PROGRESS.md` todo list, removed `cstate/` (`00afdcd`)
- [x] Clarified bitzzdev docs rules: PROGRESS.md issues with CURRENT_ISSUES.md (`1aec005`)
- [x] Added bitzzdev rule to fix branch diversions without force-pushing (`49293da`)
- [x] Created universal devskills CLI (`scripts/devskills`): self-installs, persists flags, auto-refreshes from GitHub, runs installer with saved flags, no push/promote (`c07debf`)
- [x] Fixed validate.sh byte limit so CI passes with documentation rules (`83679b4`)
- [x] CI green for all commits on GitHub dev
- [x] Merged GitLab dev lineage into local dev without force-pushing (`92faf49`)
- [x] Pushed merge to both GitHub and GitLab dev (both fast-forwards)
- [x] Promoted dev commits to pre-prod on both GitHub and GitLab (`b1baf75`)
- [x] Codex `--personal` UserPromptSubmit hook prints both AGENTS.md and bitzdev.md personal rules (`scripts/install-prompt-hooks.sh`)
- [x] Added branch and promotion automation rules to `rules/AGENTS.md` and `rules/bitzzdev.md`
- [x] Added documentation-always-current rule to `rules/AGENTS.md` and `rules/bitzzdev.md`
- [x] Added MCP servers (filesystem, sequentialthinking) with yolo access to Codex hooks.json when `--personal` (`scripts/install-prompt-hooks.sh`)
- [x] Added MCP servers for writing and thinking rule to `rules/AGENTS.md` and `rules/bitzzdev.md`
- [x] Added `npm install -g` of MCP servers to install.sh when `--personal` is passed (`scripts/install-files.sh`)
- [x] All branches (dev, pre-prod) synced on GitHub and GitLab without force-pushing

## In progress
- [ ] None

## Future plans
- [ ] Promote to prod only with explicit human verification of the exact `pre-prod` revision (`4272367`)
- [ ] Keep PROGRESS.md, CURRENT_ISSUES.md, CHANGELOG.md, README.md, docs/ current with every code change
