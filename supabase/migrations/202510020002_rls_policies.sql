-- Loan visibility policies
create policy if not exists loans_owner_select on public.loans
  for select
  using (
    auth.jwt() ->> 'email' = originator_email
    or exists (
      select 1
      from auth.users u
      where u.id = auth.uid()
        and coalesce((u.raw_user_meta_data ->> 'role'), '') = 'team_lead'
    )
  );

create policy if not exists loans_owner_update on public.loans
  for update
  using (auth.jwt() ->> 'email' = originator_email);

-- Borrowers mirror loan access rules, but only team leads can edit SSN metadata directly
create policy if not exists borrowers_read on public.borrowers
  for select using (
    auth.jwt() ->> 'email' = (
      select originator_email from public.loans where loans.id = loan_id
    )
    or exists (
      select 1 from auth.users u
      where u.id = auth.uid()
        and coalesce((u.raw_user_meta_data ->> 'role'), '') = 'team_lead'
    )
  );

create policy if not exists borrowers_update_manual_ssn on public.borrowers
  for update using (
    auth.jwt() ->> 'email' = (
      select originator_email from public.loans where loans.id = loan_id
    )
    or exists (
      select 1 from auth.users u
      where u.id = auth.uid()
        and coalesce((u.raw_user_meta_data ->> 'role'), '') = 'team_lead'
    )
  ) with check (true);

-- SSN audit log is read-only; allow select for compliance roles
create policy if not exists ssn_audit_log_read on public.ssn_audit_log
  for select using (
    exists (
      select 1 from auth.users u
      where u.id = auth.uid()
        and coalesce((u.raw_user_meta_data ->> 'role'), '') in ('team_lead', 'compliance')
    )
  );
