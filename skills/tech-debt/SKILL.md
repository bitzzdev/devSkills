---
name: tech-debt
description: Identify, categorize, and prioritize technical debt.
trigger: code health reviews, refactoring priorities, maintenance backlogs
personal: false
---

# Tech Debt Management

Inspect repository: TODO/FIXME markers, dependency age, test coverage, CI failures. Record each item with evidence (file path, command output, link). Score items: Impact (1-5), Risk (1-5), Effort (1-5). Priority = (Impact + Risk) x (6 - Effort).

Do not record items without evidence. Do not prioritize without scoring impact, risk, and effort.

## Do
- Inspect repository: TODO/FIXME markers, dependency age, test coverage, CI failures
- Record each item with evidence (file path, command output, link)
- Score items: Impact (1-5), Risk (1-5), Effort (1-5)
- Priority = (Impact + Risk) x (6 - Effort)

## Don't
- Do not record items without evidence
- Do not prioritize without scoring impact, risk, and effort
