# Quality and skill authoring

## 15. Review the work

- Before changing behavior, trace the call sites, dependencies and configuration that rely on it. Review the changed code for wrong results, lost errors, weak tests, interface drift and needless complexity.
- Keep behavior fixed during simplification. Confirm that callers, observable outputs and failure paths still agree with the previous contract. Prefer the repository's existing interfaces over new wrappers.
- Report review findings with the file, line, reproduction conditions and user impact. Separate verified defects from suggestions. Publish a review or comment only when authorized.
- Put the result and required action first in user-facing writing. Check examples against the implementation, keep commands runnable, and remove comments that merely restate code. Preserve the author's voice and the repository's writing rules.
- Give each skill a description that identifies the tasks it should trigger on. Write a short workflow and move bulky references out of the main instructions. Exercise positive and negative triggers, compare results with a baseline in CI, and revise from observed failures.
- Load a specialized skill when it matches the task. The installed DevSkills set includes interface reviews, documentation editing and small-business document triage. Follow project and repository rules when they specify how to use tools or publish results.

The practices here are adapted from the Anthropic marketplace entries for
[feature development](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/feature-dev),
[code review](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/code-review),
[simplification](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/code-simplifier),
[PR review](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/pr-review-toolkit),
and [skill authoring](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/skill-creator).
