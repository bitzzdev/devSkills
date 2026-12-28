---
name: credentialSafety
description: Prevent agents from committing or pushing API keys, passwords, tokens, private keys, certificates, or other credentials.
trigger: before commits, pushes, releases, or credential changes
personal: false
---

# Credential Safety

Inspect staged, unstaged, and untracked files for secrets before pushing. Check commits being pushed, not only the current working tree. Use repository-approved secret scanners and review full results. Use repository secrets for authenticated steps; never inline credentials.

Never commit API keys, access tokens, passwords, connection strings, or private keys. Do not inline credentials in workflow files or logs. Do not push secrets to any remote repository.

## Do
- Inspect staged, unstaged, and untracked files for secrets before pushing
- Check commits being pushed, not only the current working tree
- Use repository-approved secret scanners and review full results
- Use repository secrets for authenticated steps; never inline credentials

## Don't
- Do not commit API keys, access tokens, passwords, connection strings, or private keys
- Do not inline credentials in workflow files or logs
- Do not push secrets to any remote repository
