---
name: deployChecklist
description: Pre-deployment verification checklist before shipping a release, deploying changes with database migrations or feature flags.
trigger: before deploy, release, or promotion to production
personal: false
---

# Deploy Checklist

Verify every checklist item has evidence for the exact commit. Confirm the passing SHA equals the development branch head. Check CI status for the exact SHA before promoting. Verify rollback plan exists.

Do not promote to production without explicit human verification. Do not deploy without verifying CI passed for the exact commit.

## Do
- Verify every checklist item has evidence for the exact commit
- Confirm the passing SHA equals the development branch head
- Check CI status for the exact SHA before promoting
- Verify rollback plan exists

## Don't
- Do not promote to production without explicit human verification
- Do not deploy without verifying CI passed for the exact commit
