# devSkills repository instructions

Read [the shared agent rules](rules/AGENTS.md) and [the Bitzzdev release rules](rules/bitzzdev.md) when working in this repository. Project-specific instructions take precedence over shared defaults.

- Track standing repository decisions in cstate/rules.json.
- Before changing installation paths or rule formats, verify the agent's documented native format. Test against a temporary home and workspace.
- Keep policy in rules/AGENTS.md and rules/bitzzdev.md. Keep specialized workflows in skills/<name>/SKILL.md and use them when relevant.
- Run the repository verifier and installer tests before publishing.
- Publish to both organization remotes. After GitHub dev CI passes, promote the matching source to pre-prod and publish the devSkills source release.
