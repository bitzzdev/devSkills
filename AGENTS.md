# devSkills repository instructions

Read [the shared agent rules](rules/AGENTS.md) and [the Bitzzdev repository rules](rules/bitzzdev.md) when working in this repository. Project-specific instructions take precedence over shared defaults.

- Track standing repository decisions in cstate/rules.json.
- Read and update .progress.md and CURRENT_ISSUES.md as work progresses. Use context-rich commit messages for substantive changes.
- Before changing installation paths or rule formats, verify the agent's documented native format. Test against a temporary home and workspace.
- Keep policy in rules/AGENTS.md and rules/bitzzdev.md. Keep specialized workflows in skills/<name>/SKILL.md and use them when relevant.
- Review the diff for credentials before pushing. Run the repository verifier and full headless installer tests in CI on the exact development commit.
- Push changes to dev on both organization remotes. After GitHub dev CI passes for the exact commit, promote the matching source to pre-prod.
- Distribute devSkills from the repository checkout. Keep release publication disabled.
