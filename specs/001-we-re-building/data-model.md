# Data Model — Loan Management Dashboard Foundations

## Overview
The Supabase PostgreSQL schema continues to treat Arive as the canonical source. Supabase stores synchronized projections optimized for dashboard queries while preserving Row Level Security. Manual SSN edits remain localized to the `borrowers` table and every update is audited in `ssn_audit_log`.

## Entities & Relationships

### loans
| Attribute | Type | Notes |
|-----------|------|-------|
| `id` | bigint | Primary key, Arive loan ID (immutable). |
| `originator_email` | citext | Loan officer email used by RLS filters. Indexed. |
| `loan_number` | text | Alternate human-readable identifier (unique). |
| `status` | text | Current Arive status; indexed for filters. |
| `loan_type` | text | Conventional/FHA/etc; indexed. |
| `amount` | numeric(14,2) | Current principal amount. |
| `stage` | text | Current stage label (duplicate of latest timeline entry). |
| `closing_date` | date | For filter queries and timeline. Indexed. |
| `updated_at` | timestamptz | Last sync timestamp from Arive. |
| `synced_at` | timestamptz | Last time Supabase projection was updated. |

**Relationships**:
- `loans` 1 — n `borrowers`
- `loans` 1 — 1 `properties`
- `loans` 1 — n `loan_stage_timeline`
- `loans` 1 — 1 `loan_key_dates`
- `loans` 1 — n `real_estate_owned`
- `loans` 1 — n `sync_logs`
- `loans` 1 — n `ssn_audit_log`

**Indexes & Constraints**:
- `idx_loans_originator_email`
- `idx_loans_status`
- `idx_loans_closing_date`
- `idx_loans_loan_type`
- Unique constraint on `loan_number`

**RLS**: Officers may `SELECT` where `originator_email = auth.email()`; team leads role bypass via policy.

### borrowers
| Attribute | Type | Notes |
|-----------|------|-------|
| `id` | uuid | Primary key (generated). |
| `loan_id` | bigint | FK → `loans.id` (cascade delete). |
| `role` | text | `primary` / `co-borrower`. |
| `first_name` / `last_name` | text | Borrower names. |
| `email` | citext | Contact. |
| `phone` | text | Optional. |
| `ssn_encrypted` | text | Encrypted via pgcrypto (`pgp_sym_encrypt`). |
| `ssn_last4` | char(4) | Derived for display with masking. |
| `manual_ssn_entered_at` | timestamptz | Timestamp of manual entry. |
| `manual_ssn_entered_by` | uuid | FK → `users.id` (Supabase auth). |
| `employment_summary` | jsonb | Snapshot from Arive. |
| `created_at` / `updated_at` | timestamptz | Audit timestamps. |

**Indexes**: composite on `(loan_id, role)`; partial index on `ssn_last4` for search.

**RLS**: Mirrors parent loan policy; manual SSN edits allowed only where `originator_email` matches or user has `team_lead` role.

### properties
| Attribute | Type | Notes |
|-----------|------|-------|
| `loan_id` | bigint | PK & FK → `loans.id` (1:1). |
| `address_line1` | text | |
| `address_line2` | text | Optional. |
| `city` / `state` / `zip` | text | |
| `county` | text | Optional. |
| `occupancy` | text | Primary/Secondary/Investment. |
| `property_type` | text | SFR, Condo, etc. |
| `appraised_value` | numeric(14,2) | Latest value. |
| `created_at` / `updated_at` | timestamptz | |

### loan_stage_timeline
| Attribute | Type | Notes |
|-----------|------|-------|
| `id` | uuid | Primary key. |
| `loan_id` | bigint | FK → `loans.id`. |
| `stage` | text | Stage label (e.g., `application`, `underwriting`). |
| `status` | text | `completed`, `current`, `pending`. |
| `completed_at` | timestamptz | Nullable. |
| `overdue` | boolean | Derived during sync. |
| `expected_completion` | date | For upcoming indicator. |
| `created_at` | timestamptz | |

**Indexes**: `(loan_id, stage)` unique; filtered index on `overdue = true` to speed alerts.

### loan_key_dates
| Attribute | Type | Notes |
|-----------|------|-------|
| `loan_id` | bigint | PK & FK → `loans.id`. |
| `application_submitted_at` | date | |
| `appraisal_ordered_at` | date | |
| `title_received_at` | date | |
| `closing_scheduled_at` | date | |
| `funded_at` | date | |
| `created_at` / `updated_at` | timestamptz | |

### real_estate_owned
| Attribute | Type | Notes |
|-----------|------|-------|
| `id` | uuid | Primary key. |
| `loan_id` | bigint | FK → `loans.id`. |
| `address` | text | |
| `value` | numeric(12,2) | |
| `liability` | numeric(12,2) | |
| `created_at` / `updated_at` | timestamptz | |

### sync_logs
| Attribute | Type | Notes |
|-----------|------|-------|
| `id` | uuid | Primary key. |
| `loan_id` | bigint | Nullable for batch operations. |
| `execution_id` | uuid | Groups retries. |
| `status` | text | `success`, `retrying`, `failed`. |
| `attempt` | int | Retry count. |
| `started_at` / `finished_at` | timestamptz | |
| `error_code` | text | Nullable error identifier. |
| `payload` | jsonb | Redacted snapshot for troubleshooting (PII stripped). |
| `created_at` | timestamptz | |

**Indexes**: `(status, created_at)`; `(loan_id, created_at)`; TTL policy not applied (retained ≥180 days per constitution).

### reconciliation_runs
| Attribute | Type | Notes |
|-----------|------|-------|
| `id` | uuid | Primary key. |
| `started_at` | timestamptz | Cron start time. |
| `finished_at` | timestamptz | |
| `status` | text | `success`, `warning`, `failed`. |
| `loans_processed` | int | |
| `failures` | int | |
| `notes` | text | Manual review notes. |

### ssn_audit_log
| Attribute | Type | Notes |
|-----------|------|-------|
| `id` | uuid | Primary key. |
| `borrower_id` | uuid | FK → `borrowers.id`. |
| `loan_id` | bigint | FK → `loans.id`. |
| `changed_by_user_id` | uuid | FK → `auth.users`. |
| `changed_by_email` | citext | Cached email.
| `old_ssn_encrypted` | text | May be null for first entry. |
| `new_ssn_encrypted` | text | Never null. |
| `change_reason` | text | Optional free text. |
| `ip_address` | text | Logged from request context. |
| `user_agent` | text | |
| `created_at` | timestamptz | Default `now()`. |

**Constraints**: No UPDATE/DELETE allowed (enforced via RLS policy `FOR UPDATE/DELETE USING false`).

### users (Auth metadata overlay)
- The feature relies on Supabase Auth; plan assumes existing `auth.users` table with metadata for roles (`team_lead`, `loan_officer`).
- Additional profile table optional, not modified here.

## Derived Views & Materializations
- **`loan_search_view`**: Materialized view combining `loans`, `borrowers`, and `properties` for full-text search (indexed `tsvector`). Refresh triggered post-sync.
- **`loan_status_metrics`**: View summarizing counts per status and officer for dashboard filters.

## Data Flow Notes
1. **Sync pipeline**: Inngest handler fetches Arive data, runs transformer, upserts into `loans`, child tables, updates views, and records entries in `sync_logs` and `reconciliation_runs`.
2. **Manual SSN update**: Next.js action encrypts SSN, updates `borrowers`, inserts `ssn_audit_log`, and triggers alert checks for suspicious patterns.
3. **In-app banner**: UI queries `reconciliation_runs` + trailing `sync_logs` to determine current failure streak.

## Compliance & Retention
- All tables retain history ≥180 days in line with constitution.
- Audit tables are immutable; access controlled with policies logging read access for compliance (future enhancement).
- PII encryption uses pgcrypto with keys stored in Supabase vault (HashiCorp). Keys rotate quarterly.
