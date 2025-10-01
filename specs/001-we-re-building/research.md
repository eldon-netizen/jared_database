# Research — Loan Management Dashboard Foundations

## Data Synchronization & Resiliency
- **Decision**: Use Inngest cron at 02:00 plus manual trigger endpoint to orchestrate Arive pulls with idempotent upserts into Supabase.
- **Rationale**: Aligns with existing automation stack, supports retries, and keeps Arive as canonical source while Supabase remains optimized projection.
- **Alternatives Considered**:
  - Webhook-based sync → Rejected because Arive API access for webhooks is unreliable for this team.
  - Direct Supabase scheduled functions → Rejected due to limited retry visibility and weaker observability than Inngest.

## API Authentication & Token Handling
- **Decision**: Maintain OAuth 2.0 client credentials flow with cached tokens stored in Supabase keyed by environment, refreshed via Inngest middleware before expiry.
- **Rationale**: Matches Arive requirements, avoids token refresh storms, and centralizes credentials for audit logging.
- **Alternatives Considered**:
  - Refresh token per request → Adds latency and load on Arive; unnecessary with caching.
  - Store tokens in Vercel environment variables → Harder to rotate dynamically without redeploying.

## Data Transformation & Validation
- **Decision**: Normalize Arive camelCase payloads via dedicated transformer modules that coerce to snake_case DTOs, validate required fields, and guard against schema drift with snapshot tests.
- **Rationale**: Keeps transformation logic testable, ensures Supabase schema compatibility, and surfaces drift early.
- **Alternatives Considered**:
  - Inline mapping inside Inngest handlers → Risks duplication and makes testing harder.
  - Rely on Supabase JSON operators → Less type-safe, harder to enforce invariants.

## Search, Filtering & Performance
- **Decision**: Execute server-side Supabase queries with indexed columns (status, closing_date, loan_type, originator_email) and paginate results; hydrate client via TanStack Query with SWR to keep perceived latency under one second.
- **Rationale**: Preserves strong consistency with RLS enforcement, minimizes payload size, and leverages existing caching layer.
- **Alternatives Considered**:
  - Client-side filtering of full dataset → Breaks scalability for thousands of loans and exposes more data than needed.
  - Custom ElasticSearch cluster → Overkill for current dataset size and operational scope.

## SSN Handling & Audit Trail
- **Decision**: Allow immediate SSN edits gated by RLS, encrypt values with `pgcrypto`, and append immutable audit records containing actor metadata and optional change reason.
- **Rationale**: Balances workflow speed with constitution’s security requirements and provides compliance-ready audit history.
- **Alternatives Considered**:
  - Pre-approval workflow → Adds friction and delays during borrower calls.
  - Storing SSNs in application memory only → Fails persistence and audit mandates.

## Observability & Alerting
- **Decision**: Surface sync health via in-app banners (warning after first failure, critical after three), stream Inngest logs to centralized sink, and send high-severity retry exhaustion events to alerting pipeline.
- **Rationale**: Meets constitution guardrails, keeps MVP simple, and enables proactive incident response.
- **Alternatives Considered**:
  - Immediate Slack/email integration → Deferred until team feedback indicates need.
  - Rely solely on dashboards without UI alerts → Risk that loan officers miss stale data signals.

## Access Control & Privacy
- **Decision**: Enforce Supabase RLS policies keyed by `originator_email`, with admin bypass for team leads; all manual overrides logged with actor ID and IP.
- **Rationale**: Aligns with constitution’s security-first access control while supporting oversight needs.
- **Alternatives Considered**:
  - Application-layer filtering without RLS → Too easy to bypass via direct queries and violates policy.
  - Separate databases per officer → Operationally complex and unnecessary.

## Frontend Rendering & UX
- **Decision**: Use Next.js App Router with React Server Components for initial load, client components for interactive filters, and shadcn/ui for banners and SSN forms.
- **Rationale**: Provides fast time-to-first-byte, keeps bundle size low, and matches existing stack conventions.
- **Alternatives Considered**:
  - CSR-only implementation → Slower initial render and less SEO friendly.
  - Fully server-rendered without hydration → Limits interactivity for filters/search.
