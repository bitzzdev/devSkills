---
name: code-review
description: Review a change for correctness, security, reliability, performance, and maintainability. Use for reviewing a diff, PR, or proposed patch.
---

# Code Review

Read the diff against its intended base and trace changed behavior through real callers, registrations, and configuration.
Review authorization, validation, data integrity, concurrency, failure paths, compatibility, and observable behavior.
Inspect tests for the affected paths and distinguish static checks from functional coverage.
Before calling code unused, check dynamic and configuration references.
Report actionable findings by severity with a file and line, trigger, user impact, and suggested correction.
Separate evidence-backed issues from unanswered questions.
