---
name: testing-strategy
description: Design a test plan or extend automated coverage across a project. Use for coverage gaps, CI matrices, regression planning, and headless functional testing.
---

# Testing Strategy

Inventory the public behavior and map each important contract to a test at the right layer.
Reuse the project's frameworks.
Cover normal, invalid, boundary, and failure cases.
Use unit checks for logic, integration checks for real interfaces, and headless end-to-end flows on supported platforms.
Test installers in isolated environments and exercise upgrade and uninstall paths when supported.
For build and packaging tasks, verify dependency resolution, artifact integrity, and startup in CI, then run required functional gates before promotion.
List each check with fixtures, platforms, CI jobs, and coverage gaps.
