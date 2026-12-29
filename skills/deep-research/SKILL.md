---
name: deep-research
description: Reconstruct a feature's behavior and integration context from a user-provided repository before implementing changes.
trigger: reconstruct feature behavior from a repository before porting or adapting
personal: false
---

# Deep Research

Read repository files and run ls to understand structure. Read package.json or equivalent dependency files. Build context from real repo state, not previous checkpoints. Check git history for how the feature evolved.

Do not copy previous checkpoints blindly; keep what is still true, drop what is stale. Do not fix from memory or guess; open versioned docs.

## Do
- Read repository files and run ls to understand structure
- Read package.json or equivalent dependency files
- Build context from real repo state, not previous checkpoints
- Check git history for how the feature evolved

## Don't
- Do not copy previous checkpoints blindly; keep what is still true, drop what is stale
- Do not fix from memory or guess; open versioned docs
