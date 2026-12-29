---
name: debug
description: Diagnose and fix bugs by reproducing the failure, reading versioned sources, and applying the smallest root-cause fix.
trigger: bug fix, debugging, diagnosing failures, or resolving incorrect behavior
personal: false
---

# Debug

Diagnose and fix bugs by reproducing the failure, reading versioned sources, and applying the smallest root-cause fix. Do not guess from memory; verify every step.

## Workflow

### 1. Reproduce the failure
Run the exact failing command or test and capture the full output: command, exit code, stack trace, and first error line. Reproduce locally before changing anything.

### 2. Isolate the cause
Read the file and line the error points at. Check the toolchain and versions in play (manifests, lockfiles, runtime versions). Reduce the failure to the smallest reproducible case.

### 3. Search versioned sources
Search the web for the exact versioned error. Prefer official documentation, changelogs, migration guides, and project issues over Q&A snippets. Confirm sources apply to the installed version.

### 4. Apply the smallest fix
Change only what the diagnosis justifies. Do not refactor unrelated code while fixing a bug.

### 5. Verify
Re-run the exact failing command or test until it passes. If a new error appears, treat it as a new loop from step 1.

## Do
- Reproduce the failure before editing
- Read versioned official sources for the error
- Fix root cause, not just symptoms
- Re-run the exact failing command to verify
- Record Error, Cause, Fix, Source, Verified

## Don't
- Do not fix from model memory or search snippets alone
- Do not skip opening official documentation for version-specific errors
- Do not refactor unrelated code while fixing a bug
- Do not disable lint/type checks just to get green unless a source supports it
- Do not silently fall back to a memory-based fix and present it as researched
