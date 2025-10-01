# README - Project Setup & Quick Start

# Jared Loan Management System

> Production-grade loan management dashboard syncing Arive data to Supabase via scheduled cron jobs, built with Next.js 14, Inngest, and Vercel.
> 

---

## 🎯 Project Overview

This system provides Jared and the loan officer team with a fast, searchable interface to view and manage all Arive loans in one place. It treats Arive as the single source of truth while maintaining a local Supabase database for fast queries, advanced filtering, and custom features like manual SSN entry.

**Key Features:**

- 📊 View all loans with current status, borrower info, and property details
- 🔍 Search by borrower name, loan ID, or property address
- 📈 Loan stage timeline and key dates tracking
- 🔐 Role-based access (Team Leads see all, Officers see only their loans)
- ⚡ Sub-1-second page loads even with thousands of loans
- 🔄 Automatic daily sync from Arive at 2 AM via Inngest cron jobs
- 🔒 Encrypted SSN storage with manual entry capability

---

## 🛠 Tech Stack

**Frontend:**

- Next.js 14 (App Router)
- TypeScript (strict mode)
- Tailwind CSS
- shadcn/ui components
- TanStack Table
- React Query

**Backend:**

- Next.js API Routes (serverless)
- Inngest (background jobs & cron scheduling)
- Supabase (PostgreSQL database)

**Infrastructure:**

- Vercel (hosting & deployment)
- Supabase (database hosting)
- Inngest Cloud (function execution)

**External APIs:**

- Arive API (loan data source)

---

## 📋 Prerequisites

Before you begin, ensure you have:

- Node.js 18+ installed
- npm or yarn package manager
- Vercel account
- Supabase account and project
- Inngest account and project
- Arive API credentials (Client ID, Secret Key, API Key)

---

## 🚀 Quick Start

### 1. Clone the Repository

```bash
git clone <repository-url>
cd jared-loan-management
```

### 2. Install Dependencies

```bash
npm install
```

### 3. Set Up Environment Variables

Copy the provided `.env.example` template and fill in your secrets:

```bash
cp .env.example .env.local
```

Update the new `.env.local` with your Supabase keys, Arive OAuth credentials, encryption key, and Inngest signing key. The `NEXT_PUBLIC_APP_VERSION` value is used by the `/api/health` endpoint to report build metadata.

**🔐 Security Note:** Never commit `.env.local` to Git. The `.env.example` file exists solely as a template without secrets.

### 4. Set Up Supabase Database

Run the database migrations to create all tables:

```sql
-- See: docs/database-schema.sql
-- Run this in Supabase SQL Editor
```

**Tables created:**

- `loans` - Main loan records
- `borrowers` - Borrower/co-borrower information
- `properties` - Property details
- `loan_stages` - Loan stage history
- `loan_key_dates` - Important dates tracker
- `real_estate_owned` - REO information
- `sync_logs` - Sync operation audit trail
- `reconciliation_runs` - Reconciliation job history

### 5. Run Development Server

```bash
npm run dev
```

Open [http://localhost:3000](http://localhost:3000) in your browser.

### 6. Set Up Inngest Development Environment

In a separate terminal, run the Inngest Dev Server:

```bash
npx inngest-cli dev
```

This allows you to test Inngest functions locally.

### 7. Trigger Initial Sync

Once the app is running, trigger the initial data sync:

```bash
curl -X POST [http://localhost:3000/api/jobs/reconcile-all-loans](http://localhost:3000/api/jobs/reconcile-all-loans) \
  -H "Authorization: Bearer $ADMIN_API_KEY"
```

Monitor progress in the Inngest Dev Server UI at [http://localhost:8288](http://localhost:8288).

---

## 📁 Project Structure

```
/app                      # Next.js App Router pages
  /dashboard             # Dashboard page
  /loans                 # Loans list and detail pages
  /borrowers             # Borrowers pages
  /api                   # API routes
    /jobs                # Manual sync triggers
    /inngest             # Inngest serve endpoint
    /loans               # Loan CRUD operations
/components              # React components
  /ui                    # shadcn/ui components
  /loans                 # Loan-specific components
  /borrowers             # Borrower-specific components
/lib                     # Utility functions and clients
  /arive                 # Arive API client
  /supabase              # Supabase client and helpers
  /transformers          # Data transformation functions
  /utils                 # General utilities
/inngest                 # Inngest functions
  /client.ts             # Inngest client
  /functions             # All Inngest function definitions
    sync-all-loans.ts    # Daily cron job
    sync-loan.ts         # Individual loan sync
    deep-reconciliation.ts # Weekly validation
/types                   # TypeScript type definitions
/hooks                   # Custom React hooks
/config                  # Configuration files
/docs                    # Documentation
  /runbooks              # Emergency procedures
```

---

## 🔄 Data Synchronization

**Sync Mechanism:** Scheduled cron jobs (no webhooks)

### Automatic Sync Schedule

- **Daily reconciliation:** Every day at 2:00 AM (0 2  ** *)
- **Weekly deep validation:** Every Sunday at 3:00 AM (0 3  ** 0)

### Manual Sync

Trigger a manual sync anytime via API:

```bash
curl -X POST [https://your-domain.vercel.app/api/jobs/reconcile-all-loans](https://your-domain.vercel.app/api/jobs/reconcile-all-loans) \
  -H "Authorization: Bearer $ADMIN_API_KEY"
```

### Sync Process

1. Fetch all loan IDs from Arive API
2. Compare with Supabase loan IDs
3. Sync missing loans
4. Mark extra loans as archived
5. Update stale loan data (older than 48 hours)
6. Log all operations to `sync_logs` table

**Monitoring:** Check Inngest dashboard for sync status and errors.

---

## 👥 User Roles & Permissions

**Team Lead (Admin):**

- View all loans across all officers
- Edit any loan data including SSNs
- Access to system settings and manual sync triggers

**Loan Officer:**

- View only loans where `originator_email` matches their email
- Edit loan data for their own loans
- Add/edit SSNs for their borrowers
- No access to other officers' loans

**Implementation:** Row Level Security (RLS) policies in Supabase enforce access control.

---

## 🧪 Development Workflow

### Git Workflow

```bash
# Create feature branch
git checkout -b feature/loan-detail-page

# Make changes and commit
git add .
git commit -m "feat(loans): Add loan detail page with borrower info"

# Push and create PR
git push origin feature/loan-detail-page
```

**Branch Strategy:**

- `main` - Production
- `develop` - Development
- `feature/*` - New features
- `fix/*` - Bug fixes

**Commit Message Format:**

```
type(scope): Brief description

Types: feat, fix, docs, style, refactor, test, chore
```

### Code Review Checklist

- [ ]  Code follows TypeScript strict mode
- [ ]  No hardcoded secrets or API keys
- [ ]  Error handling is comprehensive
- [ ]  Database queries are optimized
- [ ]  Tests written (if applicable)
- [ ]  Documentation updated

### Deployment

**Staging:** Every push to `develop` auto-deploys to staging

**Production:** Merge to `main` after staging verification

```bash
# After PR approval
git checkout main
git merge develop
git push origin main
```

Vercel will automatically deploy to production.

---

## 🔧 Common Tasks

### Add a New Field to Loans Table

1. **Update Supabase schema:**

```sql
ALTER TABLE loans ADD COLUMN new_field TEXT;
```

1. **Update TypeScript types:**

```tsx
// types/supabase.types.ts
export interface SupabaseLoan {
  // ... existing fields
  new_field: string | null;
}
```

1. **Update transformer:**

```tsx
// lib/transformers/arive-to-supabase.ts
export function transformLoanData(ariveLoan: AriveLoan): SupabaseLoan {
  return {
    // ... existing mappings
    new_field: ariveLoan.newField || null,
  };
}
```

1. **Update UI components** to display the new field

### Run Manual Reconciliation

```bash
# Local
curl -X POST [http://localhost:3000/api/jobs/reconcile-all-loans](http://localhost:3000/api/jobs/reconcile-all-loans) \
  -H "Authorization: Bearer $ADMIN_API_KEY"

# Production
curl -X POST [https://your-domain.vercel.app/api/jobs/reconcile-all-loans](https://your-domain.vercel.app/api/jobs/reconcile-all-loans) \
  -H "Authorization: Bearer $ADMIN_API_KEY"
```

### Check Sync Logs

```sql
-- Recent sync operations
SELECT * FROM sync_logs
ORDER BY created_at DESC
LIMIT 50;

-- Failed syncs
SELECT * FROM sync_logs
WHERE status = 'failed'
ORDER BY created_at DESC;

-- Reconciliation history
SELECT * FROM reconciliation_runs
ORDER BY started_at DESC
LIMIT 10;
```

### Debug Inngest Functions

1. **Check Inngest dashboard** for function execution history
2. **View function logs** for detailed error messages
3. **Manually trigger a function:**

```bash
curl -X POST [http://localhost:8288/send](http://localhost:8288/send) \
  -H "Content-Type: application/json" \
  -d '{
    "name": "arive/loan.sync",
    "data": { "loanId": 12345 }
  }'
```

---

## 🚨 Emergency Procedures

For critical incidents, refer to the **Emergency Runbooks:**

1. **Arive API Outage** - API authentication failures, timeouts
2. **Supabase Connection Loss** - Database connection errors
3. **Scheduled Cron Job Failures** - Daily sync not running
4. **Data Sync Inconsistency** - Mismatched data between Arive and Supabase

**Quick Reference Commands:**

```bash
# Check system health
curl [https://your-domain.vercel.app/api/health](https://your-domain.vercel.app/api/health)

# Test Arive API
curl -X POST [https://api.arive.com/api/auth/login](https://api.arive.com/api/auth/login) \
  -H "X-API-KEY: $ARIVE_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"clientId":"...","secret":"...","apiKey":"..."}'

# Test Supabase connection
psql "$SUPABASE_CONNECTION_STRING" -c "SELECT 1;"

# Trigger manual reconciliation
curl -X POST [https://your-domain.vercel.app/api/jobs/reconcile-all-loans](https://your-domain.vercel.app/api/jobs/reconcile-all-loans) \
  -H "Authorization: Bearer $ADMIN_KEY"
```

**Emergency Contacts:**

- On-Call Engineer: Eldon Rey Bayacag ([eldon@loanark.com](mailto:eldon@loanark.com))
- Escalation: Don Stolan
- Slack: #ai-testing (fallback notifications)

---

## 📚 Additional Documentation

- **Implementation Plan** - 8-phase development roadmap
- **Project Governing Principles** - Core principles and development guidelines
- **Emergency Runbooks** - Step-by-step incident response procedures
- **Arive API Integration** - Technical specs, webhooks, reconciliation, data mapping
- **Constitution v1.0.0** - Formal governance framework (in `.specify` folder)

---

## 🧪 Testing

### Unit Tests

```bash
npm run test
```

Tests cover:

- Data transformers (`lib/transformers/*.test.ts`)
- Utility functions
- API route handlers (mocked)

### Integration Tests

```bash
npm run test:integration
```

Tests cover:

- Arive API client
- Supabase queries
- Inngest functions

### E2E Tests (Future)

```bash
npm run test:e2e
```

Will use Playwright for critical user flows:

- Login → View loans → View detail → Search

---

## 🔒 Security Considerations

**Sensitive Data:**

- SSNs encrypted at rest using Supabase pgcrypto
- API keys stored only in environment variables
- Row Level Security (RLS) enforces access control

**Authentication:**

- Supabase Auth or NextAuth.js (to be implemented)
- JWT tokens for API authentication

**Compliance:**

- PII data minimization
- Comprehensive audit logging (90-day retention)
- Regular security dependency audits

```bash
# Check for vulnerabilities
npm audit
```

---

## 📊 Monitoring & Observability

**Metrics to Track:**

1. Cron job success rate (target: 99%+)
2. Sync latency (target: <5 minutes for full reconciliation)
3. Data freshness (target: <24 hours)
4. API error rate (target: <1%)
5. Page load times (target: <1 second)

**Monitoring Tools:**

- Vercel Analytics - Frontend performance
- Inngest Dashboard - Background job monitoring
- Supabase Dashboard - Database performance
- Custom sync_logs - Data integrity auditing

**Alerts:**

- No successful sync in 24 hours → Slack #ai-testing
- 3 consecutive sync failures → Email team lead
- Database connection errors → Slack #incidents

---

## 🤝 Contributing

1. Read the **Project Governing Principles** document
2. Follow the **Git Workflow** (feature branches, conventional commits)
3. Ensure code passes linting: `npm run lint`
4. Write tests for new features
5. Update documentation
6. Request code review before merging

---

## 📝 License

[To be determined - Private/Proprietary]

---

## 📞 Support

**Technical Questions:**

- Eldon Rey Bayacag - [eldon@loanark.com](mailto:eldon@loanark.com)

**Business Questions:**

- Don Stolan
- Jared

**Slack Channels:**

- #ai-testing - Development & fallback alerts
- #incidents - Production incidents

---

**Last Updated:** 2025-10-02

**Version:** 1.0.0

**Status:** 🚧 In Development