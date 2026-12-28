---
name: simplicity
description: Apply Karpathy coding principles: simplest change that fully fixes the problem while preserving all behavior.
trigger: coding, reviewing, or refactoring code
personal: false
---

# Andrej Karpathy Coding Guidelines

Think before coding. Surface assumptions and verify architecture before writing code. Prefer simple implementations over speculative abstractions. Keep changes scoped to the task.

## Core principles
- Define observable success criteria and verify them
- Reproduce the defect before fixing; inspect the complete execution path
- Identify and state the root cause before editing
- Repair the cause at the correct layer; preserve intended behavior
- Add a regression test that fails before the fix and passes after
- Prefer the smallest complete change; do not add speculative features or unnecessary abstractions

## What to avoid
- Do not remove a feature, file, route, dependency, or test just to get a green build
- Do not delete code until the error disappears without fixing the root cause
- Do not skip regression tests
- Do not add speculative features or unnecessary abstractions

## Do
- Think before coding; surface assumptions and verify architecture
- Prefer simple implementations over speculative abstractions
- Keep changes scoped to the task
- Define observable success criteria and verify them
- Reproduce the defect before fixing; inspect the complete execution path
- Identify and state the root cause before editing
- Repair the cause at the correct layer; preserve intended behavior
- Add a regression test that fails before the fix and passes after

## Don't
- Do not remove a feature, file, route, dependency, or test just to get a green build
- Do not delete code until the error disappears without fixing the root cause
- Do not add speculative features or unnecessary abstractions
- Do not skip regression tests
