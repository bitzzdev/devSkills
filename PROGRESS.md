# Progress

## Done
- [x] Fixed jq `label` reserved-keyword failure in `codex --personal` install (`b8d5e06`)
- [x] Added documentation and change-tracking rules to `rules/AGENTS.md` and `rules/bitzzdev.md` (`cfddfd8`)
- [x] Renamed `.progress.md` to `PROGRESS.md` todo list, removed `cstate/` (`00afdcd`)
- [x] Clarified bitzzdev docs rules: PROGRESS.md issues with CURRENT_ISSUES.md (`1aec005`)
- [x] Added bitzzdev rule to fix branch diversions without force-pushing (`49293da`)
- [x] Created universal devskills CLI (`scripts/devskills`): self-installs, persists flags, auto-refreshes from GitHub, runs installer with saved flags, no push/promote (`c07debf`)
- [x] Fixed validate.sh byte limit so CI passes with documentation rules (`83679b4`)
- [x] CI green for `83679b4` on GitHub dev

## In progress
- [ ] Sync GitLab `dev` with GitHub `dev` (lineages diverged - neither is ancestor of the other; cannot force-push per no-force-push rule)

## Future plans
- [ ] Promote `83679b4` to `pre-prod` (CI green, awaiting GitLab sync resolution)
- [ ] Promote to `prod` only with explicit human verification of the exact `pre-prod` revision
- [ ] Keep PROGRESS.md, CURRENT_ISSUES.md, CHANGELOG.md, README.md, docs/ current with every code change
