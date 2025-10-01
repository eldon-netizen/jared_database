-- Enable required extensions
create extension if not exists pgcrypto with schema public;
create extension if not exists citext with schema public;

-- Loans table stores projected data synced from Arive
create table if not exists public.loans (
  id bigint primary key,
  originator_email citext not null,
  loan_number text unique,
  status text not null,
  loan_type text,
  amount numeric(14,2),
  stage text,
  closing_date date,
  updated_at timestamptz default now() not null,
  synced_at timestamptz default now() not null,
  created_at timestamptz default now() not null
);

create index if not exists idx_loans_originator_email on public.loans (originator_email);
create index if not exists idx_loans_status on public.loans (status);
create index if not exists idx_loans_closing_date on public.loans (closing_date);
create index if not exists idx_loans_loan_type on public.loans (loan_type);

-- Borrowers table captures borrower/co-borrower information with encrypted SSN
create table if not exists public.borrowers (
  id uuid primary key default gen_random_uuid(),
  loan_id bigint references public.loans(id) on delete cascade,
  role text check (role in ('primary', 'co-borrower')),
  first_name text,
  last_name text,
  email citext,
  phone text,
  ssn_encrypted bytea,
  ssn_last4 char(4),
  manual_ssn_entered_at timestamptz,
  manual_ssn_entered_by uuid,
  employment_summary jsonb,
  created_at timestamptz default now() not null,
  updated_at timestamptz default now() not null
);

create index if not exists idx_borrowers_loan_role on public.borrowers (loan_id, role);
create index if not exists idx_borrowers_ssn_last4 on public.borrowers (ssn_last4);

-- Immutable SSN audit log records every change
create table if not exists public.ssn_audit_log (
  id uuid primary key default gen_random_uuid(),
  borrower_id uuid references public.borrowers(id),
  loan_id bigint references public.loans(id),
  changed_by_user_id uuid not null,
  changed_by_email citext not null,
  old_ssn_encrypted bytea,
  new_ssn_encrypted bytea not null,
  change_reason text,
  ip_address text,
  user_agent text,
  created_at timestamptz default now() not null
);

comment on table public.ssn_audit_log is 'Immutable log for borrower SSN edits';

-- Immutability enforcement: disable updates/deletes at table level
create policy if not exists ssn_audit_log_no_update on public.ssn_audit_log
  for update using (false);

create policy if not exists ssn_audit_log_no_delete on public.ssn_audit_log
  for delete using (false);

-- Row Level Security enablement
alter table public.loans enable row level security;
alter table public.borrowers enable row level security;
alter table public.ssn_audit_log enable row level security;
