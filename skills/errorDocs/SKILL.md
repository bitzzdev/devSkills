---
name: errorDocs
description: Search official documentation, changelogs, and GitHub issues before writing or editing code that depends on libraries, APIs, frameworks, or tools.
trigger: every build, compile, syntax, lint, install, test, runtime, or CI failure
personal: false
---

# Error Docs Lookup

When a build or run fails, fix it from current, verifiable sources instead of memory. Training knowledge is frozen in time, while frameworks, build tools, and APIs keep shipping breaking changes. A fix recalled from memory is often right for a version the project no longer uses, and an invented flag or API wastes several rebuild cycles. Looking it up costs a minute; guessing wrong costs far more.

Work autonomously: do not ask the user for permission to search, fetch, edit, or re-run. Only stop and report when the failure rules below say to.

## Workflow

### 1. Capture the failure exactly
- Re-run the failing command if you do not already have its full output. Record the exact command, exit code, and the full error text (first error, not just the last line, since later errors are often cascades).
- Identify the toolchain and versions in play: read the manifest and lockfile (`package.json`, `pnpm-lock.yaml`, `requirements.txt`, `Cargo.toml`, `go.mod`, `build.gradle*`, `gradle.properties`, `fabric.mod.json`, etc.) and the runtime (`node -v`, `python --version`, and so on). The version is what decides which documentation applies.
- Read the file and line the error points at. Local context makes the search query sharper and the fix smaller.

### 2. Always search
Always search the web for the specific failure, including simple syntax and configuration errors. Use the exact error text, tool or library name, and installed version. Do not skip research because an error looks trivial or familiar.

### 3. Search with a clean query
- Strip project-specific noise: absolute paths, usernames, line numbers, hashes.
- Keep: the tool or library name, its version, the error code or message core, and the language or framework.
- Run 2 to 3 differently-worded queries rather than one.

### 4. Pick and read sources
Prefer, in this order:
1. Official documentation and error-code references for the exact version in use
2. Official changelogs, release notes, and migration guides
3. The project's GitHub issues, discussions, and release pages
4. Stack Overflow and similar Q&A, only when the answer's date and version match the project
5. Blog posts and tutorials, as a last resort

Fetch and actually read the page for any source you plan to rely on. Confirm that it applies to the installed version.

### 5. Apply the smallest fix
- Change only what the documentation justifies. Do not refactor or "improve" unrelated code while fixing.
- Re-run the exact failing command to verify. A fix is not done until the command passes.
- If a new error appears, treat it as a new loop from step 1.

### 6. Report briefly
After each fix, record: Error, Cause, Fix, Source, Verified.

## Honesty rules
- Never fabricate URLs, API names, config keys, CLI flags, package names, or version numbers. Every fix must cite a source you actually opened.
- Fail loudly. If search returns nothing useful, say so plainly. Never quietly fall back to a memory-based fix and present it as researched.
- Bounded retries: up to 3 distinct fix attempts per error. After that, stop and report what was tried.
- No silent scope creep. Do not downgrade dependencies, delete lockfiles, or disable lint/type checks just to get green, unless a source supports it.

## Do
- Search the web for the exact versioned error
- Open official versioned documentation before editing
- Read language reference, changelog, migration guide, or maintainer issue
- Fix root cause, not just symptoms
- Record exact command, exit code, and full error text
- Identify toolchain and versions in play
- Re-run the exact failing command to verify the fix

## Don't
- Do not fix from model memory or search snippets alone
- Do not skip opening official documentation for version-specific errors
- Do not refactor unrelated code while fixing an error
- Do not fabricate URLs, API names, or version numbers
- Do not silently fall back to a memory-based fix and present it as researched
- Do not disable lint/type checks just to get green unless a source supports it
