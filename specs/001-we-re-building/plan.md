# Implementation Plan: Loan Management Dashboard Foundations

**Branch**: `001-we-re-building` | **Date**: 2025-10-02 | **Spec**: [spec.md](./spec.md)  
**Input**: Feature specification from `/specs/001-we-re-building/spec.md`

## Execution Flow (/plan command scope)
```
1. Load feature spec from Input path ✓
2. Fill Technical Context (scan for NEEDS CLARIFICATION) ✓
3. Fill the Constitution Check section based on the content of the constitution document ✓
4. Evaluate Constitution Check section below ✓
5. Execute Phase 0 → research.md ✓
6. Execute Phase 1 → contracts/, data-model.md, quickstart.md, agent file ✓
7. Re-evaluate Constitution Check section ✓
8. Plan Phase 2 → Describe task generation approach ✓
9. STOP - Ready for /tasks command
```

## Summary
Primary objective is to deliver a blazing-fast, role-aware loan management dashboard so loan officers and team leads can inspect Arive loan data without leaving Jared’s platform. We will synchronize Arive into Supabase via Inngest, expose a searchable/filtered loan list and rich detail view in Next.js 14, surface sync health in-app, and support manual SSN edits with immutable auditing. Technical execution leans on typed transformer pipelines, RLS-backed Supabase queries, TanStack Query caching, and in-app observability consistent with constitution guardrails.

## Technical Context
**Language/Version**: TypeScript 5.x (strict) on Next.js 14 App Router  
**Primary Dependencies**: React 18, Next.js server actions, Inngest 3.x, Supabase JS client, TanStack Query, Tailwind CSS + shadcn/ui, pgcrypto, OAuth 2.0 client credentials  
**Storage**: Supabase PostgreSQL (RLS enforced, pgcrypto enabled, materialized views for search)  
**Testing**: Vitest (unit/transformers), Testing Library + Playwright (UI), Inngest test harness (workflow), Supabase row-level security regression suite  
**Target Platform**: Vercel serverless (Edge/Node runtimes) + Supabase managed Postgres + Inngest cloud  
**Project Type**: Web application (Next.js frontend with serverless APIs + background workers)  
**Performance Goals**: ≤1s perceived load for loan list & search, ≤200ms API P95, sync recovery <15 minutes after outage  
**Constraints**: Enforce RLS and least-privilege access, encrypt SSNs with pgcrypto key rotation, maintain 180-day observability retention, respect Vercel 13s execution time and Supabase connection limits  
**Scale/Scope**: ~5k active loans, 30 officers + leads, daily 02:00 cron + ad-hoc manual sync, throughput spikes during business hours

## Constitution Check
*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- [x] **Arive Canonical Data Ownership** — Sync keeps Arive authoritative, Supabase remains projection, manual SSN workflow logs Arive identifiers & reconciliation.
- [x] **Integrity, Logging, and Audit Trails** — Transformer tests, structured sync logs, immutable `ssn_audit_log`, and reconciliation metrics documented.
- [x] **Self-Healing Automation & Observability** — Inngest retries, manual trigger, banner alerts, centralized logging, and dashboard metrics outlined.
- [x] **Security-First Access Control** — RLS policies, encrypted SSNs, privileged manual sync/SSN endpoints, and audit coverage captured.
- [x] **Performance-Driven, Focused Delivery** — Plan enforces ≤1s UX targets, pagination, indices, strict TypeScript, and minimal MVP scope.
- [x] **Operational Guardrails** — Cron cadence, log retention, runbook alignment, and transformer regression strategy detailed.
- [x] **Development Workflow & Quality Gates** — Branching, staged deploys, test-before-merge, and constitution checks embedded in quickstart/tasks strategy.

## Project Structure
```
app/
├── dashboard/
│   └── page.tsx
├── loans/
│   ├── layout.tsx
│   ├── page.tsx
│   └── [id]/
│       └── page.tsx
├── api/
│   ├── loans/
│   │   ├── route.ts
│   │   └── [id]/
│   │       └── ssn/route.ts
│   └── jobs/
│       └── reconcile-all-loans/route.ts
├── layout.tsx
└── globals.css

components/
├── loans/
│   ├── LoanTable.tsx
│   ├── LoanFilters.tsx
│   ├── LoanStatusBadges.tsx
│   └── LoanTimeline.tsx
├── ssn/
│   └── SsnField.tsx
└── ui/
    ├── AlertBanner.tsx
    ├── DataCard.tsx
    └── LoadingState.tsx

lib/
├── arive/
│   ├── client.ts
│   └── transformers/
│       └── loan-transformer.ts
├── supabase/
│   ├── client.ts
│   ├── queries.ts
│   └── rls.ts
├── inngest/
│   └── events.ts
├── auth.ts
└── metrics.ts

inngest/
├── client.ts
├── middleware/
│   └── oauth-token.ts
└── functions/
    ├── sync-all-loans.ts
    ├── sync-loan-from-arive.ts
    └── manual-reconcile.ts

types/
└── loans.d.ts

tests/
├── contract/
│   └── loans.contract.test.ts
├── integration/
│   ├── dashboard.spec.ts
│   └── loan-detail.spec.ts
├── security/
│   └── rls.spec.ts
└── performance/
    └── dashboard.lighthouse.ts
```

**Structure Decision**: Single Next.js App Router project with co-located API routes and shared `lib/` utilities, plus dedicated `inngest/` workers and multi-layer test suite driven by Supabase RLS constraints.

## Phase 0: Outline & Research
Delivered [`research.md`](./research.md) resolving open questions:
- Validated Inngest-centric sync strategy with cached OAuth tokens and transformer modules.
- Chose TanStack Query + indexed Supabase pagination to meet ≤1s UX target without over-engineering.
- Finalized post-change SSN audit flow (immediate apply, immutable log, weekly review) per clarification.
- Defined in-app sync health signaling (warning vs critical) and deferred Slack/email to later phases.
- Confirmed RLS enforcement pattern (originator-email filter + team lead bypass) and logging requirements.

**Outcome**: No remaining NEEDS CLARIFICATION items.

## Phase 1: Design & Contracts
Artifacts produced to guide implementation:
- [`data-model.md`](./data-model.md) enumerates loans, borrowers, properties, timelines, sync logs, reconciliation runs, SSN audit log, and supporting views with indexes and RLS expectations.
- [`contracts/loans.openapi.yaml`](./contracts/loans.openapi.yaml) defines REST endpoints for loan list, loan detail, SSN update, and manual sync trigger, including schema payloads and security requirements.
- [`quickstart.md`](./quickstart.md) outlines environment setup, verification steps, and observability checks for QA and review.
- Agent context updated via `.specify/scripts/powershell/update-agent-context.ps1 -AgentType copilot` capturing new tech touchpoints (Next.js App Router, Inngest workflow hooks, SSN audit approach).

Post-design constitution check re-run → PASS (see section above).

## Phase 2: Task Planning Approach
The `/tasks` command will:
- Derive contract test tasks from each OpenAPI operation (list, detail, SSN update, manual sync).
- Map entities in `data-model.md` to migration + Supabase client tasks (models, views, indexes, RLS policies).
- Generate transformer/unit test tasks before implementation, then service/UI tasks to satisfy them.
- Add observability tasks for Inngest logging, banner alerts, and SSN audit review surfaces.
- Ensure sequencing: migrations → transformers/tests → API routes → UI components → observability wiring → performance validation.

Expected output: 28–32 ordered tasks with explicit file paths, `[P]` marks for independent work streams, and constitution gate checks embedded.

## Phase 3+: Future Implementation
- **Phase 3**: Execute generated task list with strict TDD and constitution checkpoints.
- **Phase 4**: Implement features, run migration scripts, deploy to staging.
- **Phase 5**: Validate via automated tests, manual quickstart flow, and performance/observability smoke tests.

## Complexity Tracking
| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|---------------------------------------|
| *(none)* | | |

## Progress Tracking
**Phase Status**:
- [x] Phase 0: Research complete (/plan command)
- [x] Phase 1: Design complete (/plan command)
- [x] Phase 2: Task planning complete (/plan command)
- [ ] Phase 3: Tasks generated (/tasks command)
- [ ] Phase 4: Implementation complete
- [ ] Phase 5: Validation passed

**Gate Status**:
- [x] Initial Constitution Check: PASS
- [x] Post-Design Constitution Check: PASS
- [x] All NEEDS CLARIFICATION resolved
- [ ] Complexity deviations documented

---
*Based on Constitution v1.0.0 – See `.specify/memory/constitution.md`*
