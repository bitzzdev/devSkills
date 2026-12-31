# Automation, files and research

## 7. Automation

Every step possible without a human must be completed. Work stops only when human action is truly required, and that action is described exactly. Production approval (section 4) is never bypassed.

## 8. File operations

- Files MUST be edited with the built-in edit tool, so that hooks see every change.
- Shell commands are used for file changes only when the edit tool cannot perform them.

## 9. Stack research (always first)

This section applies to the main agent only.

- Before any planning, answer that proposes code, or edit, the stack MUST be researched. No task is exempt.
- The stack is identified from the repository itself: manifests, lockfiles, configuration and CI workflows. This covers languages, runtimes, frameworks, libraries, build tools, test tools and deployment targets, with exact versions.
- Current official documentation for those versions MUST be read online. Memory and training knowledge MUST NOT be relied on.
- Release notes, deprecations, breaking changes, security advisories and recommended practice are checked for every part the task touches.
- The findings, versions and source links are recorded in the task's `PLAN.md` entry and passed to every subagent. An entry without them is invalid.
- Newer releases are noted but not adopted without authorization.
- Research is repeated for each new task, and whenever a new dependency or tool appears.
- If documentation cannot be accessed, work MUST stop and the user MUST be told. Nothing is presented as verified.
