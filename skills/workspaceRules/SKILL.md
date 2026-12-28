---
name: workspaceRules
description: Create, read, and commit a workspace-specific rules file (RULES.md or cstate/rules.json).
trigger: every substantive task
personal: false
---

# Workspace Rules

Read RULES.md or cstate/rules.json before making changes. Save rule-sounding statements (should/must/always/never) to rules immediately, before committing. Apply rules: code style, commit conventions, test requirements, branch rules. Update rules before committing the work they describe.

## When to save a rule
Any user statement that sounds like a rule (should/must/always/never) must be saved to cstate/rules.json immediately, before committing. This keeps rules in force mid-session.

## What rules cover
- Code style and formatting conventions
- Commit message conventions
- Test requirements
- Branch and push rules
- CI watch and promotion rules

Never put secrets, tokens, or private data in rules files. Do not skip reading rules before editing.

## Do
- Read RULES.md or cstate/rules.json before making changes
- Save rule-sounding statements (should/must/always/never) to rules immediately
- Apply rules: code style, commit conventions, test requirements, branch rules
- Update rules before committing the work they describe

## Don't
- Do not put secrets, tokens, or private data in rules files
- Do not skip reading rules before editing
