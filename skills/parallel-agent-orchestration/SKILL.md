---
name: parallel-agent-orchestration
description: Coordinate explicitly authorized parallel agents for independent research or implementation. Use when work can be divided into bounded tasks with separate ownership.
---

# Parallel Agent Orchestration

Define each worker's goal, allowed files, inputs, acceptance criteria, and report format.
Use separate worktrees or disjoint write scopes.
Avoid parallelizing steps with direct dependencies or shared mutable state.
Track which worker owns each decision.
Inspect every returned diff and distinguish verified results from claims.
Integrate in dependency order and run full CI against the combined revision.
