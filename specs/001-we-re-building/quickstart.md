# Quickstart — Loan Management Dashboard Foundations

## Prerequisites
1. **Environment variables**
   - Populate `.env.local` with Supabase anonymous/service keys, Inngest signing keys, Arive OAuth client credentials, and encryption secret `SSN_ENCRYPTION_KEY`.
   - Ensure Supabase Row Level Security policies and pgcrypto extension are enabled.
2. **Database migrations**
   - Apply schema updates for `ssn_audit_log`, timeline tables, search indexes, and materialized views.
   - Run seed script to insert sample loans and borrowers for one officer and one team lead.
3. **Install dependencies**
   ```powershell
   pnpm install
   ```

## Local Development Flow
1. **Launch Supabase & Inngest emulators (optional but recommended)**
   ```powershell
   pnpm supabase start
   pnpm inngest dev
   ```
2. **Start Next.js dev server**
   ```powershell
   pnpm dev
   ```
3. **Authenticate as test users**
   - Loan officer: `officer@example.com`
   - Team lead: `lead@example.com`
   - Use Supabase Auth UI or magic link seed utilities.

## Verification Checklist
1. **Loan list rendering**
   - Visit `/dashboard` and confirm paginated table renders ≤1 second with officer-specific loans.
   - Toggle filters (status, loan type, date range) and search by borrower name; expect TanStack Query cache to update instantly.
2. **Loan detail view**
   - Navigate to `/loans/{loan_id}`.
   - Confirm borrower, property, timeline, and key dates sections populate from Supabase joins.
   - Ensure timeline highlights current stage and marks overdue milestones.
3. **Manual SSN update flow**
   - As officer, edit SSN field with masked input; provide optional reason.
   - Verify toast success, `borrowers` table encrypted value updated, and `ssn_audit_log` row appended with actor metadata.
   - Switch to team lead, check audit history sidebar lists entry.
4. **Sync freshness indicator**
   - Confirm “Last synced” timestamp matches latest `reconciliation_runs.finished_at`.
   - Simulate failure by inserting three consecutive failed `sync_logs`; banner escalates from warning to critical and shows “Retry Sync” button.
5. **Manual sync trigger**
   - Click “Retry Sync” (or call `/api/jobs/reconcile-all-loans`); ensure Inngest function enqueues run and banner clears after success.
6. **RLS enforcement sanity**
   - Attempt to fetch another officer’s loan via direct URL; expect 404/permission error for loan officer role while team lead can view.
7. **Observability hooks**
   - Validate sync and SSN updates produce structured logs (console/Logflare) and metrics counters.

## Deployment Notes
- Deploy Next.js project to Vercel with preview environment connected to Supabase project.
- Configure scheduled Inngest cron at 02:00 data-center time and manual trigger endpoint.
- Add uptime alert for dashboard banner staying in critical state >30 minutes.
- Schedule weekly review to export `ssn_audit_log` diffs for compliance sign-off.
