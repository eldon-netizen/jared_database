<!--
Sync Impact Report
Version change: N/A → 1.0.0
Modified principles:
- Arive Canonical Data Ownership
- Integrity, Logging, and Audit Trails
- Self-Healing Automation & Observability
- Security-First Access Control
- Performance-Driven, Focused Delivery
Added sections:
- Operational Guardrails
- Development Workflow & Quality Gates
Removed sections:
- None
Templates requiring updates:
- .specify/templates/plan-template.md ✅ updated
- .specify/templates/spec-template.md ✅ updated
- .specify/templates/tasks-template.md ✅ updated
- .specify/templates/agent-file-template.md ✅ updated
Follow-up TODOs:
- None
-->
# Jared Loan Management System Constitution

## Core Principles

### Arive Canonical Data Ownership
- MUST treat Arive as the single source of truth for every customer-facing record; Supabase holds synchronized projections only.
- MUST route any manual data capture (e.g., SSNs) through tracked workflows that record the Arive identifiers, actor, timestamp, and justification.
- MUST block ad-hoc Supabase writes that would cause divergence from Arive; reconciliation jobs SHALL remediate any drift before close of business.
*Rationale: Prevents data skew so Jared’s team always makes decisions on authoritative loan information.*

### Integrity, Logging, and Audit Trails
- MUST log every sync, reconciliation, and manual override with structured context that links back to the loan, user, and Arive payload version.
- MUST cover all transformers and utilities with automated tests that assert schema fidelity, type safety, and failure handling before production deployment.
- MUST persist immutable audit trails for high-risk actions (encryption events, admin overrides) with retention matching compliance requirements.
*Rationale: Guarantees we can reconstruct the full data journey and defend the system’s accuracy during audits.*

### Self-Healing Automation & Observability
- MUST orchestrate synchronization via Inngest with idempotent handlers, retries, and dead-letter alerts for every failure scenario.
- MUST monitor cron jobs, API error rates, and queue backlogs through Inngest and Vercel dashboards with alerting thresholds defined in runbooks.
- MUST provide a manual trigger that replays reconciliation end-to-end and records outcome metrics for incident review.
*Rationale: Keeps the platform resilient so transient Arive or infrastructure issues auto-recover without manual firefighting.*

### Security-First Access Control
- MUST encrypt sensitive fields (SSNs, PII) at rest and in transit, using managed secrets stores for keys—rotated at least quarterly.
- MUST enforce Supabase Row Level Security policies that map to Jared’s role model; reviewers SHALL reject any code path that bypasses RLS.
- MUST gate administrative APIs and manual sync endpoints behind authenticated, audited access with least-privilege tokens.
*Rationale: Protects borrower trust and ensures regulatory compliance for sensitive financial data.*

### Performance-Driven, Focused Delivery
- MUST design UI and API interactions to respond in under one second via pagination, indexed queries, and caching aligned with observed workloads.
- MUST ship only validated, high-impact features—each initiative SHALL cite the user feedback or operational metric it addresses.
- MUST maintain strict TypeScript typing, defensive error handling, and instrumentation so regressions surface immediately during review.
*Rationale: Keeps the product fast, understandable, and aligned with real team needs instead of speculative scope.*

## Operational Guardrails
- Daily Inngest reconciliation SHALL run at 02:00 local data-center time, with weekly deep validation at 03:00 every Sunday; both MUST report metrics into `reconciliation_runs` and monitoring dashboards.
- Manual sync triggers MUST log actor identity, reason, and outcome, and trigger a follow-up data validation checklist when discrepancies exceed thresholds defined in emergency runbooks.
- All pipeline logs MUST stream to a centralized sink with retention ≥ 180 days and support incident queries within five minutes of an alert.
- Emergency runbooks (see `Emergency Runbooks.md`) MUST stay current within one sprint of any architectural change and SHALL be exercised in quarterly game days.
- Data transformation code MUST ship alongside fixture-based regression tests to detect Arive schema changes before they reach production.

## Development Workflow & Quality Gates
- Work MUST flow through feature branches, peer review, and staging deployment before merging to `main`; reviewers SHALL confirm constitution compliance in plan/spec/task documents.
- Every feature plan MUST document how it satisfies core principles, surface any intentional deviations, and capture monitoring hooks before implementation begins.
- Code contributions MUST keep TypeScript in strict mode, include fail-first tests for transformers/utilities, and provide inline documentation for non-obvious decisions.
- Deployments MUST verify performance budgets (sub-1s interactions) and security controls (RLS, encryption) via automated checks or documented manual validation.
- Post-incident reviews MUST translate into backlog tasks within one sprint, with owners assigned and tracked through completion.

## Governance
- Amendments require sign-off from Jared (product owner) and Eldon Rey Bayacag (lead engineer) after demonstrating updated templates and tooling remain constitution-compliant.
- Versioning follows Semantic Versioning: MAJOR for breaking principle or governance changes, MINOR for new principles/sections or materially expanded guidance, PATCH for clarifications.
- Compliance reviews occur at `/plan` Constitution Check gates and during code review; violations SHALL block merge until remediated or formally waived in Progress Tracking.
- Any amendment SHALL update dependent templates (`plan-template.md`, `spec-template.md`, `tasks-template.md`, `agent-file-template.md`) and announce changes in the next engineering sync.

**Version**: 1.0.0 | **Ratified**: 2025-10-02 | **Last Amended**: 2025-10-02