---name: system-design
description: Designs systems, services, and architectures. Use for "design a system
  for", "how should we architect", "what's the right architecture for", API design,
  data---
# System Design

Help design systems and evaluate architectural decisions. Ground the design in the existing codebase and constraints before proposing anything new.

Adapted from the Anthropic engineering plugin (version 1.2.0), skill `system-design`.

## Framework

### 1. Requirements gathering
- Functional requirements (what it does)
- Non-functional requirements (scale, latency, availability, cost)
- Constraints (team size, timeline, existing tech stack)

### 2. High-level design
- Component diagram
- Data flow
- API contracts
- Storage choices

### 3. Deep dive
- Data model design
- API endpoint design (REST, GraphQL, gRPC)
- Caching strategy
- Queue and event design
- Error handling and retry logic

### 4. Scale and reliability
- Load estimation
- Horizontal versus vertical scaling
- Failover and redundancy
- Monitoring and alerting

### 5. Trade-off analysis
- Every decision has trade-offs. Make them explicit.
- Consider complexity, cost, team familiarity, time to market, and maintainability.

## Rules

- Reuse the project's established architecture and helpers before introducing a new pattern.
- Check current, version-specific documentation for every framework or service the design depends on. Use `error-docs-lookup` and `deep-research` when the facts are not in the repository.
- Keep the design as simple as the requirements allow, but do not drop a stated requirement to make the design smaller.
- For a decision record that others must sign off, write it with `architecture` and `documentation`.
- Plan verification for the design with `testing-strategy`, and walk `deploy-checklist` before the first release.

## Output

Produce a clear, structured design document with diagrams (ASCII or described), explicit assumptions, and trade-off analysis. Always identify what you would revisit as the system grows.

## Skill loop

Before reporting completion, run `skill-router` to confirm this task's skill set is still correct. Read any newly relevant skill's `SKILL.md` and re-check the USE/SKIP decision. This keeps the skill loop closed so no relevant skill is forgotten.
