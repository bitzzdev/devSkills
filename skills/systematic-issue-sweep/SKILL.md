---
name: systematic-issue-sweep
description: Find and repair recurring instances of a confirmed defect. Use when a bug pattern may repeat across modules, paths, or platforms.
---

# Systematic Issue Sweep

Describe the invariant the failing case violates.
Search related symbols, aliases, configurations, entry points, and tests with project tools such as rg.
Inspect each hit and identify direct recurrences, related variants, and intentional fixtures.
Repair affected sites without broad blind replacements.
Add a central guard or focused regression where appropriate.
Check the affected paths in CI and report which sites were verified.
