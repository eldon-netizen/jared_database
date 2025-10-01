-- Seed Supabase auth users for local development/testing
-- Requires Supabase CLI `supabase db remote commit` or SQL execution with elevated privileges.

insert into auth.users (id, email, raw_user_meta_data)
values
  ('00000000-0000-0000-0000-000000000001', 'officer@example.com', jsonb_build_object('role', 'loan_officer')),
  ('00000000-0000-0000-0000-000000000002', 'lead@example.com', jsonb_build_object('role', 'team_lead'))
ON CONFLICT (id) DO NOTHING;

insert into auth.identities (id, provider, user_id, identity_data)
values
  ('10000000-0000-0000-0000-000000000001', 'email', '00000000-0000-0000-0000-000000000001', jsonb_build_object('sub', '00000000-0000-0000-0000-000000000001', 'email', 'officer@example.com')),
  ('10000000-0000-0000-0000-000000000002', 'email', '00000000-0000-0000-0000-000000000002', jsonb_build_object('sub', '00000000-0000-0000-0000-000000000002', 'email', 'lead@example.com'))
ON CONFLICT (id) DO NOTHING;
