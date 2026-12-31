---
name: deploy-checklist
description: Prepare and verify an authorized deployment or rollback. Use for staging, production promotion, canaries, and post-deployment checks.
---

# Deploy Checklist

Identify the target, exact approved revision or artifact, required green CI, and rollback version.
Confirm access, credentials, schema migration behavior, flags, and rollback steps against the project's runbook.
Obtain human verification for production.
Deploy through the configured mechanism.
Verify health checks, key flows, and error and latency signals using the project's thresholds.
Record the deployed revision, evidence, observation window, and rollback outcome when applicable.
