---
name: independent-ideas
description: Use on every task. Generate independent ideas that advance the user's objective, especially when given an example optimization, feature, or tool. Inspect the project, choose changes that fit the authorized scope, and verify the value of each implemented idea.
---

## Check for skill folder updates

Run `git status --short --branch` in the shared skills checkout and check
its configured origin when network access is available. Preserve local
edits. Use the installed copy if the shared checkout is unavailable.

# Independent ideas

Every request gets a brief opportunity check. For a narrow or mechanical
request, make that check quickly and complete the requested work. For
open-ended implementation, optimization, or feature work, develop
task-specific ideas beyond the supplied examples before choosing an approach.

## Turn examples into options

1. Identify the outcome, required behavior, and constraints. Work out
   what principle the example illustrates and where else it applies.
   Respect explicit requirements to reproduce an example exactly.
2. Read the relevant code, workflows, performance data, or user-facing
   entry points. Generate distinct candidates from what you find. For
   performance, check repeated work, allocations, unnecessary I/O, and
   work done for inactive inputs. For feature groups, check inverse
   operations, missing steps, batch use, and reuse of existing components.
3. Compare the candidates by expected user benefit, evidence, integration
   cost, compatibility, and how you can verify them. Choose the smallest
   set that advances the objective. If there is no useful idea, continue
   with the requested work.
4. Implement worthwhile ideas when the request grants that discretion and
   they fit the current scope. If an idea changes scope materially, keep
   the requested work moving and raise it separately when it would help
   the user decide. Follow explicit limits on files, features, dependencies,
   and behavior.
5. Verify each implemented improvement through the normal entry points.
   For optimizations, compare the same workload before and after and
   verify comparable behavior. Attribute any performance claims to
   measured results. For features, check representative inputs and failure
   cases. Report which additional work was implemented and what verified it.

## Examples

- **Minecraft performance mod.** If the request cites reducing entity work,
  trace where CPU time goes and look for other independent opportunities.
  Consider skipping repeated scans when the inputs are unchanged or reducing
  allocations on a measured hot path. Choose a change that fits the mod's
  compatibility rules and compare tick timings under equivalent conditions.
- **File conversion toolkit.** If the request cites image-to-PDF as part of
  a conversion suite, inspect the existing image codecs and PDF support.
  Consider PDF-to-image export, page selection, or batch conversion where
  the current libraries and interface support them. For a request limited
  to a single route, finish and verify that route.
