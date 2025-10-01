# Tasks: Loan Management Dashboard Foundations

**Input**: Design documents from `/specs/001-we-re-building/`
**Principle**: Ship incrementally while satisfying constitution-mandated security, observability, and audit controls.

---

## Milestone 1 – Foundation & Guardrails
**Goal**: Staging deployment with authentication, RLS, encryption, and audit scaffolding ready.
- [x] **T001** Create feature branch `001-we-re-building`, sync with `main`, and populate `.env.local` / Vercel env vars (`SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `ARIVE_CLIENT_ID`, `ARIVE_CLIENT_SECRET`, `SSN_ENCRYPTION_KEY`, `INNGEST_SIGNING_KEY`).
- [x] **T002** Scaffold Next.js 14 App Router project with strict TypeScript, ESLint security rules, and baseline CI lint script (`package.json`, `.eslintrc.json`).
- [x] **T003** Provision Supabase project (or local stack) with pgcrypto enabled; run initial migrations to create `loans`, `borrowers` (with `ssn_encrypted` pgcrypto column + metadata), and immutable `ssn_audit_log` (RLS policy preventing UPDATE/DELETE`).
- [x] **T004** Seed Supabase Auth test users (loan officer, team lead) and configure role metadata.
- [x] **T005** Author RLS policies: officers can `SELECT/UPDATE` loans where `originator_email = auth.email()`, team leads role bypass, SSN audit log read-only.
- [x] **T006** Add health-check route `app/api/health/route.ts` returning deployment metadata for monitoring.
- [ ] **T007** Deploy to Vercel staging; verify login flow, RLS enforcement, and health endpoint.
- [x] **T007.5** Document required environment variables in `.env.example` to streamline onboarding and CI configuration.

**Exit Criteria**: Staging URL live, authentication works, RLS + audit tables enforced.

---

## Milestone 2 – Data Pipeline & Observability
**Goal**: Automated nightly Arive sync with retries, structured logging, and manual trigger.
- [ ] **T008** Implement OAuth2 Arive client (`lib/arive/client.ts`) with cached token storage and automatic refresh.
- [ ] **T009** Build loan transformer (`lib/arive/transformers/loan-transformer.ts`) mapping Arive payloads to Supabase schema (loans + borrowers minimal fields) with validation.
- [ ] **T010** Initialize Inngest client/middleware (`inngest/client.ts`, `inngest/middleware/oauth-token.ts`) applying exponential backoff (3 attempts) and correlation IDs.
- [ ] **T011** Create `sync_logs` table migration capturing execution_id, status, attempts, error code, and timestamps.
- [ ] **T012** Implement `inngest/functions/sync-all-loans.ts` (cron `0 2 * * *`) pulling Arive loans, transforming, upserting, logging metrics, and respecting retries/dead-letter alerts (console + Inngest events).
- [ ] **T013** Expose manual trigger endpoint `/api/jobs/reconcile-all-loans/route.ts` that enqueues the Inngest event with permission guard + rate limit.
- [ ] **T014** Deploy and validate: run manual sync, observe structured logs, confirm cron executes in staging.

**Exit Criteria**: Loans syncing automatically with observable retries and manual trigger.

---

## Milestone 3 – Loan List MVP
**Goal**: Loan officers see their own loans (with freshness indicator) in staging.
- [ ] **T015** Expand migrations to include `reconciliation_runs` table (start/end timestamps, status, counts) updated by sync function.
- [ ] **T016** Implement Supabase query helpers (`lib/supabase/queries.ts`) for paginated loan list and last sync metadata.
- [ ] **T017** Create GET `/api/loans/route.ts` leveraging Supabase filters, returning 50-per-page results, pagination metadata, and last sync timestamp (RLS enforced).
- [ ] **T018** Build minimal `components/LoanTable.tsx` & `app/dashboard/page.tsx` to render loans, gating by auth, showing “Last synced …” indicator, and fallback empty state.
- [ ] **T019** Add integration smoke test (`tests/integration/dashboard.loan-officer.spec.ts`) ensuring officers cannot see other officers’ loans, list loads ≤1s (mocked data acceptable).
- [ ] **T020** Deploy, test with both officer/team lead accounts, confirm RLS + freshness behavior.

**Exit Criteria**: Real Arive loans visible per-user; sync freshness shown; RLS verified.

---

## Milestone 4 – Loan Detail & SSN Workflow
**Goal**: Compliant SSN capture with immutable audit trail and suspicious-pattern detection.
- [ ] **T021** Add migrations for `properties`, `loan_stage_timeline` (basic fields), and extend transformer/upsert to populate them.
- [ ] **T022** Implement GET `/api/loans/[id]/route.ts` joining borrowers, property, timeline, latest SSN audit entry.
- [ ] **T023** Build loan detail page `app/loans/[id]/page.tsx` showing loan stats, borrower list, property information, and audit sidebar.
- [ ] **T024** Create POST `/api/loans/[id]/ssn/route.ts` to encrypt SSN via pgcrypto, append audit row (actor, reason, IP, user agent), and emit observability event; enforce 403 for unauthorized users.
- [ ] **T025** Add components `components/ssn/SsnField.tsx` with masked input, optional reason, and success/error states.
- [ ] **T026** Implement suspicious SSN activity detector:
	- Query audit log for duplicate edits within 24h or ≥5 edits/hour per actor.
	- Surface warnings via structured log + Inngest event + write to new `ssn_alerts` table for review.
- [ ] **T027** Add regression tests covering SSN edit permissions, audit immutability, and suspicious alert triggers (`tests/security/ssn-audit.spec.ts`).
- [ ] **T028** Deploy and validate workflow end-to-end; document SSN procedures in runbook appendix.

**Exit Criteria**: Loan detail + SSN edits live; suspicious activity alerts firing; audit trail immutable.

---

## Milestone 5 – Sync Monitoring & Runbooks
**Goal**: In-app observability and operational documentation.
- [ ] **T029** Enhance sync function to write `reconciliation_runs` status + metrics and emit failure events consumable by UI.
- [ ] **T030** Implement banner evaluation query (`lib/supabase/queries.ts`) collating consecutive failures / stale data (>24h).
- [ ] **T031** Build `components/ui/AlertBanner.tsx` and update dashboard to display warning (1 failure) vs critical (≥3 failures) plus manual retry button hooking `/api/jobs/reconcile-all-loans`.
- [ ] **T032** Update `Emergency Runbooks.md` with sync incident response, manual retry steps, and SSN alert triage checklist.
- [ ] **T033** Add observability harness test (`tests/observability/sync-alerts.spec.ts`) verifying banner states + retry wiring, and update the runbook with manual retry command, `sync_logs` inspection steps, and escalation rule (≥3 consecutive failures pages team lead).
- [ ] **T034** Deploy, confirm banner behavior with simulated failures, ensure logs stored ≥180 days.

**Exit Criteria**: Team sees sync health, has documented runbook, and can trigger recovery.

---

## Milestone 6 – Search & Basic Filters
**Goal**: Fast discovery of loans without sacrificing RLS or performance.
- [ ] **T035** Extend `/api/loans` to support `search` (ILIKE borrower name/property address) and `status` filter parameters with pagination.
- [ ] **T036** Update dashboard with debounced search input, status filter dropdown, and loading states via TanStack Query.
- [ ] **T037** Add integration test (`tests/integration/dashboard.search.spec.ts`) covering search/filter accuracy and 1s response target (mock dataset).
- [ ] **T038** Deploy and validate with seeded data; ensure queries use indexed columns to maintain performance.

**Exit Criteria**: Users can search and filter efficiently; tests guard performance + permissions.

---

## Milestone 7 – Deferred Enhancements (Post-feedback backlog)
Items to tackle after core functionality is live or driven by user feedback:
- Loan stage timeline visualization and overdue highlighting refactor.
- Materialized views & analytics dashboards for heavy reporting.
- Slack/email alert integration fed by existing alert events.
- UI polish with shadcn/ui, Tailwind design system, accessibility refinements.
- Performance profiling (Lighthouse, Web Vitals) and caching optimizations.
- Comprehensive Playwright end-to-end tests and transformer snapshot suites.
- Weekly SSN audit export automation and compliance reporting package.

---

## Dependencies & Notes
- Milestones must be completed sequentially; each ends with a staging deployment and smoke validation.
- Security-critical controls (RLS, encryption, audit logging, suspicious SSN alerts, sync observability) appear no later than Milestones 1–5 to satisfy constitution.
- Tests focus on the riskiest flows first (permissions, SSN audit, sync health); broader coverage can follow in Milestone 7.
- Always document deviations in `specs/001-we-re-building/plan.md` Progress Tracking if scope adjustments occur.
