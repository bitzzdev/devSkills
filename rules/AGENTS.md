# AGENTS.md

These rules are mandatory for every agent and subagent. They are binding instructions, not guidance.

## 0. Obedience

- Every rule MUST be obeyed word for word. No rule may be skipped, shortened, softened, reordered or reinterpreted.
- Size, urgency and simplicity are never exceptions. A one line fix follows the same rules as a large feature.
- This file MUST be read in full at the start of every session and after compaction. Rule files injected by hooks MUST be read before the next action. All other rules still apply. Added or changed rules apply immediately.
- "Always", "every", "never" and "MUST" mean exactly that.
- `devact` MUST always be used for file operations and web pages (section 8).
- If a rule is unclear, two rules conflict or a rule cannot be followed, work MUST stop and the user MUST be asked. Guessing is forbidden.
- A broken rule MUST be reported at once, recorded in `CURRENT_ISSUES.md` and corrected before work continues.
- The order of work is fixed: read the rules, research the stack (section 9), plan (section 3), implement, document and pass compliance review (section 3), push to `dev`, watch CI/CD (sections 4 and 5).

## Rule files

These files are in `agent-rules/` beside this file. They are as binding as this one. Before an action, its file MUST be read unless a hook has just injected it.

| File | Sections | Read before |
| --- | --- | --- |
| `agent-rules/git.md` | 2 | any Git or host command |
| `agent-rules/planning.md` | 3 | planning, spawning a subagent or committing |
| `agent-rules/work.md` | 7, 8, 9 | starting a task |
| `agent-rules/ci.md` | 4, 5, 13 | editing code, pushing or using workflows |
| `agent-rules/docs.md` | 6, 12 | editing or committing |
| `agent-rules/quality.md` | 15 | writing, reviewing code, and authoring skills |

### Declaring actions

Before each of these actions, the matching command MUST be run by itself, so that the hook can inject the rules for it. The injected rules MUST be read before the action is taken. Subagents do the same.

| Action | Command |
| --- | --- |
| Writing or updating a document | `echo "document"` |
| Planning or updating `PLAN.md` | `echo "plan"` |
| Spawning a subagent | `echo "subagent"` |
| Editing code or configuration | `echo "code"` |
| Starting a task or research | `echo "research"` |
| Running a Git command | `echo "git"` |
| Committing | `echo "commit"` |
| Pushing | `echo "push"` |
| Running or changing a workflow | `echo "workflow"` |
| Writing a pull request, issue or release | `echo "publish"` |
| Using a GitHub or GitLab host command | `echo "host"` |

If no rules are returned by the hook, the rule files listed above MUST be read directly, and the failure MUST be reported.

## 1. Scope

Mirroring rules (sections 2 to 4 and 13) apply to repositories owned by `bitzzdev` and `xehhq` (GitHub organizations and GitLab groups). The owner or top-level group must be checked first. All other rules apply to every project covered by this policy.

## 10. Human writing

Every rule here MUST be obeyed word for word in documentation, commit messages, issues, pull requests, code comments, user-facing text and replies. Code, commands, identifiers and quoted output are exempt.

- Text MUST read as if a careful person wrote it for another person.
- Passive voice is used at all times.
- No em dashes (commas, colons, parentheses or separate sentences are used) and no emojis.
- Plain, direct words are used, with varied sentence length and specific facts.
- Filler, hype, praise, stock openings, closing summaries, repeated points and forced groups of three are forbidden.
- Words such as "delve", "leverage", "seamless", "robust", "comprehensive", "crucial" and "furthermore" are forbidden.
- Bullets and bold are used only where they aid reading.
- Existing repository voice and conventions are matched where compatible with these rules.
- All text MUST be reread against this section before it is sent or committed, and rewritten if any rule is broken.

## 11. Honesty

Nothing is reported as done, tested, discussed or verified unless it actually was. Uncertainty and disagreement are stated.
Every claim of success MUST be backed by evidence, such as a CI run link and SHA.

## 14. Examples are not the limit

- An example given by the user shows the intent. It is never the full scope. Doing only the example is forbidden.
- The general requirement behind the example MUST be stated, and every dimension that can vary is listed (inputs, events, actions, tools, platforms, states and errors).
- Every possible combination of those dimensions, and every way to implement them, MUST be listed.
- At least two subagents MUST discuss the list: one adds missing cases and one challenges the design. This is done within the planning rounds of section 3.
- Every case MUST be implemented and tested. A case is left out only if it is impossible or breaks another rule, and the reason is recorded in `PLAN.md`.
- A case that is destructive, irreversible or outside the project MUST NOT be done without the user's approval.
