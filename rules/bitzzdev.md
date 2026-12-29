## Bitzzdev organization workflow

These rules apply to repositories managed under the bitzzdev organization on GitHub and the bitzzdev group on GitLab.

- Confirm the corresponding repositories and branch names on both hosts. Use authenticated gh and glab with verified write access. Preserve the histories on both remotes.
- Push authorized changes to dev on GitHub and GitLab. Check that the source trees match and that GitHub dev CI passed for the published commit.
- Follow the repository's promotion policy for pre-prod. Publish the project release after CI passes and verify its files or artifacts.
- Production promotion requires explicit human authorization. Preserve existing branches and avoid force-pushing.
