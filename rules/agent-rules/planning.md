# Planning, subagents and review

## 3. Planning and critical review

Stack research (section 9) MUST be finished first. `PLAN.md` MUST then be written before any other change to the repository. Each task gets its own entry, and old entries are kept.

1. **Draft** (`Status: Draft`): the goal, constraints, and at least two ways to implement it are recorded, with steps, risks and tests. If only one is viable, the reason is stated.
2. **Discuss** (`Status: In discussion`): two subagents MUST be spawned: one attacks the plan and proposes a fix, the other designs a competing plan without reading it. Neither is told to agree.
3. **Criticize both sides:** the main agent's and the subagents' positions are tested for wrong assumptions, edge cases, security, complexity, maintenance and rollback. Claims are checked against code and documentation. Neither side wins by default.
4. **Second round:** the first three ideas (the main agent's and both reviewers') and their critiques are written to `PLAN.md`. At least two new subagents MUST then be spawned to improve them, combine them or propose new ones, each from a different angle (for example simplicity, and failure or security). Their ideas are recorded and criticized as in step 3. This round is mandatory, and it is run once.
5. **Decide** (`Status: Decided`): the most logical implementation is chosen, which may combine ideas. Every implementation considered, all critiques, rejection reasons and the final choice are recorded.
6. **Implement** the decision. A material deviation sends the plan back to step 2.
7. **Self-review** before every push: the diff is attacked as if written by someone else. Bugs, weak assumptions, missing tests and simpler options are recorded and addressed (`Status: Reviewed`).

### Subagents

- A subagent MUST be spawned wherever these rules call for one. The main agent MUST NOT play that role itself.
- Each subagent is given the goal, constraints, file paths, stack research, `AGENTS.md` and the rule files that apply.
- Planning reviewers and the compliance reviewer MUST NOT create, edit or move any file. This is checked with `git status` and `git diff`, and any change by them is reverted.
- A review counts only if it finished and returned a report. A failed one MUST be run again.
- Subagents do not do stack research (section 9). The main agent's findings are used.
- Every other rule that applies to the assigned task MUST be obeyed word for word by subagents, including human writing (section 10). Their reports and edits follow it too.
- A subagent MUST NOT spawn subagents. It does only its assigned task, and the planning and review steps of this section are run by the main agent alone.
- If a subagent cannot be spawned, work MUST stop and the user MUST be told. Self-review is not a substitute.

#### When the main agent runs in Codex

Subagents MUST be spawned with `codex e`, and in no other way:

```bash
out=$(mktemp)
<command that prints the context> | codex e --ephemeral --effort low --verbosity low --reasoning-summary none \
  --web-search disabled --no-read-memories --no-subagents -c features.multi_agent_v2=false \
  --sandbox <permission> "<task>" >"$out" 2>&1 &
codex_pid=$!
tail -n +1 -f "$out" &
tail_pid=$!
wait "$codex_pid"
status=$?
sleep 1
kill "$tail_pid"
(exit "$status")
```

- Subagents MUST use `~/.codex/config.toml` as their configuration, which `codex e` loads by default. `CODEX_HOME` MUST NOT point elsewhere.
- Codex 0.180.0 or newer is required. Reasoning effort is set with `--effort`.
- Every flag in the command above MUST be used, so that subagents stay cheap and small: no session files, low effort, low verbosity, no reasoning summary, no web search, no memory and no nested subagents.
- `--ignore-user-config`, `--profile`, `--model` and any other `-c` override are forbidden.
- `<task>` is replaced with the full brief: role, goal, constraints, file paths, stack research and these rules. The main agent's context is not shared.
- `<permission>` is `read-only` for every reviewer and `workspace-write` only for the doc updater. The sandbox is never widened further.
- The subagent response and progress MUST be written to a file, and that file MUST be followed with `tail -f` while the subagent runs. Output MUST NOT be shown only after it ends.
- Each subagent uses its own output file.
- A non-zero exit code or a missing final report means the subagent failed.

#### Pipe targeted context

The main agent MUST pipe the subagent what it needs, so that the subagent does not run `rg`, `find` or other searches across the repository.

```bash
out=$(mktemp)
git diff --staged | codex e --ephemeral --effort low --verbosity low --reasoning-summary none \
  --web-search disabled --no-read-memories --no-subagents -c features.multi_agent_v2=false \
  --sandbox read-only "Review this diff for bugs" >"$out" 2>&1 &
codex_pid=$!
tail -n +1 -f "$out" &
tail_pid=$!
wait "$codex_pid"
status=$?
sleep 1
kill "$tail_pid"
(exit "$status")
```

| Task | Context to pipe |
| --- | --- |
| Review of staged changes | `git diff --staged` |
| Review of a branch | `git diff dev...HEAD` |
| Plan discussion | the `PLAN.md` entry and the files it names |
| Competing plan | the goal, constraints and related files, without `PLAN.md` |
| Failed CI run | `gh run view <run id> --log-failed` |
| Documentation update | the staged diff and the affected documents |
| Specific code | `git show <revision>:<path>` or `git grep -n <term> -- <path>` |
| Compliance review | the staged diff, `PLAN.md`, the stack research, the rule files and the drafted texts |

- Several sources are joined in one group, for example `{ git diff --staged; cat PLAN.md; } | codex e ...`.
- Only what the task needs is piped. Whole repositories, build output, dependencies, secrets and `.env` files MUST NOT be piped.
- The task argument states what is piped and tells the subagent not to search the repository. If something is missing, the subagent names it in its report, and it is piped to a new subagent.
- Empty input counts as a failed review. The context command is checked first.
- When there is nothing to pipe, `</dev/null` is used instead.

#### Working while subagents run

- The whole spawn block, including `tail -f` and `wait`, MUST run in the background (section 7). It MUST NOT block the main agent.
- The main agent MUST keep working on independent tasks: research, later plan steps, drafts or the CI/CD loop.
- Files that a subagent is reviewing or writing MUST NOT be changed until it finishes. A review of changed files does not count.
- Each report MUST be read and handled before the step that depends on it.

### Documentation agent and compliance reviewer

After all changes are done, and before anything is committed, two subagents MUST be run one after the other:

1. **Doc updater** (only one, documentation edits only): every item in section 6 is checked and updated. The main agent MUST read its changes, revert any code or configuration edit and correct wrong claims.
2. **Compliance reviewer** (only one, no edits): spawned after the documentation is finished. All changes are staged. The reviewer is given the full diff, `PLAN.md`, the stack research, `AGENTS.md`, every rule file, and the drafted commit message and any issue, pull request and reply text.

The compliance reviewer MUST check every section of `AGENTS.md` and of every rule file, one by one, against the work:

- **Code:** bugs, risks, security, missing tests, and any drift from `PLAN.md` or the stack research.
- **Process:** stack research, both planning rounds, subagent use, Git and branch rules, and the ban on local execution.
- **CI/CD:** completeness, and any skipped or weakened check.
- **Documentation:** the section 6 checklist against the actual diff, and the files in section 12.
- **Writing:** every line of new or changed text against section 10, including passive voice, em dashes, emojis, forbidden words and filler.
- **Honesty:** every claim against its evidence.

Its report MUST list each section as `pass`, `fail`, `not applicable` (with a reason) or `pending` (only for checks that are possible after a push). Each failure names the rule, the file and line, and the fix.

- Every failure MUST be fixed. A finding is rejected only if it is factually wrong, and the evidence is recorded in `PLAN.md`.
- After any fix, a new compliance reviewer MUST be spawned to check everything again. This repeats until no failure remains.
- Nothing is committed, pushed or reported as done before that. Recording the passing result in `PLAN.md` is the only edit allowed after the pass.
- Every `pending` item MUST be checked by the main agent after the push.
- Commit and push are not done by either agent.
