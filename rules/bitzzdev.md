## Bitzzdev repository workflow

Check the owner or top-level group of the target repository. This workflow applies to the `bitzzdev` and `xehhq` organizations on GitHub and their groups on GitLab.

- Confirm the corresponding repositories on both hosts. Use authenticated `gh` and `glab` with verified write access. Push to each verified counterpart that exists and preserve its history.
- Always push authorized changes to `dev` first. Verify the source trees match across the corresponding remotes.
- Monitor dev CI for every revision pushed to `dev`. When CI is green for the exact SHA, promote that source to `pre-prod` on all remotes. Production is promoted only with explicit human verification of the exact `pre-prod` revision.
- Watch the required `dev` CI for the exact revision. After it passes, promote that same source to `pre-prod` on the corresponding remotes. Fix failed CI on `dev` and verify the new revision before promotion.
- Before any push to `prod`, obtain explicit human verification and approval for the exact `pre-prod` revision. Preserve existing branches and avoid force-pushing.

- Fix branch diversions across remotes without force-pushing: fetch the remote branch, integrate it locally (fast-forward or merge), verify the source trees match across remotes, then push only a forward-moving revision. Never rewrite shared history.

## Maximum CI/CD testing

For all projects under this personal policy, install dependencies, build, and test only in configured CI/CD runners. Run the full applicable headless suite across supported targets: dependency checks, builds, lint, types, unit, integration, regression, and end-to-end. Cover real entry points, invalid input, recovery, upgrades, and built artifacts. Use isolated fixtures and headless browsers or emulators as needed. Fix failures on dev and verify each new revision.

## Documentation and change tracking

Track progress as issues in `PROGRESS.md` with `CURRENT_ISSUES.md`. Keep `PROGRESS.md`,
`CURRENT_ISSUES.md`, `CHANGELOG.md`, `README.md`, and `docs/` current with every code
change. Record every confirmed bug, regression, build failure, CI failure, or pending
decision in `CURRENT_ISSUES.md` before committing the work that addresses it. Move an
item to Resolved once the fix is committed and verified (CI green for the exact SHA).
On every new prompt, check whether any rules were added or changed and apply them before
editing.

