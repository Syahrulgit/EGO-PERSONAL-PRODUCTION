-- Disposable PostgreSQL fixture matching the EGO-PERSONAL core finance schema.
-- Synthetic IDs only. Never point this fixture at a production database.
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA IF NOT EXISTS auth;

DO $roles$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'anon') THEN
    CREATE ROLE anon NOLOGIN;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'authenticated') THEN
    CREATE ROLE authenticated NOLOGIN;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'supabase_admin') THEN
    CREATE ROLE supabase_admin NOLOGIN;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'authenticator') THEN
    CREATE ROLE authenticator LOGIN NOINHERIT PASSWORD 'ego_postgrest_test_only';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'postgres') THEN
    CREATE ROLE postgres NOLOGIN;
  END IF;
END
$roles$;

GRANT anon, authenticated TO authenticator;

DO $auth_fixture$
BEGIN
  -- Reuse Supabase Local's native auth.users and auth.uid(); create compatible
  -- stand-ins only when this fixture runs on plain PostgreSQL.
  IF pg_catalog.to_regclass('auth.users') IS NULL THEN
    CREATE TABLE auth.users (id uuid PRIMARY KEY);
  END IF;
  IF pg_catalog.to_regprocedure('auth.uid()') IS NULL THEN
    EXECUTE $function$
      CREATE FUNCTION auth.uid()
      RETURNS uuid
      LANGUAGE sql
      STABLE
      AS $body$
        SELECT COALESCE(
          NULLIF(pg_catalog.current_setting('request.jwt.claim.sub', TRUE), '')::uuid,
          (NULLIF(pg_catalog.current_setting('request.jwt.claims', TRUE), '')::jsonb ->> 'sub')::uuid
        )
      $body$
    $function$;
  END IF;
END
$auth_fixture$;

INSERT INTO auth.users (id) VALUES
  ('11111111-1111-4111-8111-111111111111'),
  ('22222222-2222-4222-8222-222222222222')
ON CONFLICT (id) DO NOTHING;

-- Model the legacy invite-only single-owner signup blocker. The signup
-- migration must remove this BEFORE INSERT trigger before public GoTrue signup.
CREATE OR REPLACE FUNCTION public.ego_single_owner_guard()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF EXISTS (SELECT 1 FROM auth.users) THEN
    RAISE EXCEPTION 'EGO: second account registration blocked by legacy single-owner guard.';
  END IF;
  RETURN NEW;
END;
$function$;
DROP TRIGGER IF EXISTS trg_ego_single_owner_guard ON auth.users;
CREATE TRIGGER trg_ego_single_owner_guard
BEFORE INSERT ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.ego_single_owner_guard();

-- Canonical Owner identity used by isolated authorization contract tests.
CREATE SCHEMA IF NOT EXISTS ego_authz;
CREATE TABLE IF NOT EXISTS ego_authz.owner_identity (
  singleton boolean PRIMARY KEY DEFAULT TRUE CHECK (singleton IS TRUE),
  owner_id uuid NOT NULL REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);
INSERT INTO ego_authz.owner_identity (singleton, owner_id)
VALUES (TRUE, '11111111-1111-4111-8111-111111111111'::uuid)
ON CONFLICT (singleton) DO NOTHING;

CREATE TABLE public.accounts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  account_name text NOT NULL,
  account_type text NOT NULL CHECK (account_type IN ('cash','bank','e_wallet','other')),
  opening_balance numeric NOT NULL DEFAULT 0,
  currency text NOT NULL DEFAULT 'IDR',
  is_active boolean NOT NULL DEFAULT TRUE,
  created_at timestamptz NOT NULL DEFAULT now(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id)
);

CREATE TABLE public.debts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  creditor text NOT NULL,
  description text,
  original_amount numeric NOT NULL CHECK (original_amount >= 0),
  outstanding_balance numeric NOT NULL CHECK (outstanding_balance >= 0),
  due_date date,
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','paid')),
  notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id),
  debt_type text,
  interest_rate numeric,
  installment_amount numeric CHECK (installment_amount >= 0),
  interest_rate_annual numeric NOT NULL DEFAULT 0,
  monthly_fee numeric NOT NULL DEFAULT 0,
  payment_frequency text NOT NULL DEFAULT 'monthly'
);

CREATE TABLE public.transactions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  transaction_date date NOT NULL DEFAULT CURRENT_DATE,
  transaction_type text NOT NULL CHECK (transaction_type IN ('income','expense','transfer')),
  category text NOT NULL,
  amount numeric NOT NULL CHECK (amount > 0),
  source_account_id uuid REFERENCES public.accounts(id),
  destination_account_id uuid REFERENCES public.accounts(id),
  description text,
  owner_confirmed boolean NOT NULL DEFAULT FALSE,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','posted','cancelled')),
  recorded_at timestamptz NOT NULL DEFAULT now(),
  source_command text,
  created_at timestamptz NOT NULL DEFAULT now(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id),
  CONSTRAINT transactions_posted_requires_owner_confirmation
    CHECK (status <> 'posted' OR owner_confirmed IS TRUE),
  CONSTRAINT transactions_account_shape CHECK (
    (transaction_type = 'income' AND source_account_id IS NULL AND destination_account_id IS NOT NULL)
    OR (transaction_type = 'expense' AND source_account_id IS NOT NULL AND destination_account_id IS NULL)
    OR (transaction_type = 'transfer' AND source_account_id IS NOT NULL
      AND destination_account_id IS NOT NULL AND source_account_id <> destination_account_id)
  )
);

CREATE TABLE public.debt_payment_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id),
  debt_id uuid NOT NULL REFERENCES public.debts(id),
  transaction_id uuid REFERENCES public.transactions(id),
  amount numeric NOT NULL CHECK (amount > 0),
  principal_paid numeric NOT NULL DEFAULT 0 CHECK (principal_paid >= 0),
  interest_paid numeric NOT NULL DEFAULT 0 CHECK (interest_paid >= 0),
  remaining_after numeric NOT NULL DEFAULT 0 CHECK (remaining_after >= 0),
  notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  request_id uuid
);
CREATE UNIQUE INDEX debt_payment_logs_owner_request_id_uidx
  ON public.debt_payment_logs(owner_id, request_id)
  WHERE request_id IS NOT NULL;

CREATE TABLE public.owner_commands (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  command_text text NOT NULL,
  command_type text,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','processed','rejected')),
  owner_confirmed boolean NOT NULL DEFAULT FALSE,
  created_at timestamptz NOT NULL DEFAULT now(),
  processed_at timestamptz,
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id),
  parsed_draft jsonb
);

-- Minimal personal-reference tables for cross-account integrity contracts.
CREATE TABLE public.category_budgets (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id)
);
CREATE TABLE public.budget_alert_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id),
  budget_id uuid REFERENCES public.category_budgets(id) ON DELETE SET NULL
);
CREATE TABLE public.recurring_bills (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id),
  account_id uuid REFERENCES public.accounts(id) ON DELETE SET NULL
);
CREATE TABLE public.savings_goals (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id),
  linked_account_id uuid REFERENCES public.accounts(id) ON DELETE SET NULL
);
CREATE TABLE public.financial_reminders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id),
  linked_account_id uuid REFERENCES public.accounts(id) ON DELETE SET NULL,
  linked_goal_id uuid REFERENCES public.savings_goals(id) ON DELETE SET NULL,
  linked_debt_id uuid REFERENCES public.debts(id) ON DELETE SET NULL,
  linked_bill_id uuid REFERENCES public.recurring_bills(id) ON DELETE SET NULL
);
CREATE TABLE public.financial_reminder_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id),
  reminder_id uuid REFERENCES public.financial_reminders(id) ON DELETE SET NULL
);

ALTER TABLE public.accounts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.debts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.debt_payment_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.owner_commands ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.category_budgets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.budget_alert_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recurring_bills ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.savings_goals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.financial_reminders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.financial_reminder_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY accounts_owner ON public.accounts
  FOR ALL TO authenticated USING (owner_id = auth.uid()) WITH CHECK (owner_id = auth.uid());
CREATE POLICY debts_owner ON public.debts
  FOR ALL TO authenticated USING (owner_id = auth.uid()) WITH CHECK (owner_id = auth.uid());
CREATE POLICY transactions_owner ON public.transactions
  FOR ALL TO authenticated USING (owner_id = auth.uid()) WITH CHECK (owner_id = auth.uid());
CREATE POLICY debt_logs_owner ON public.debt_payment_logs
  FOR ALL TO authenticated USING (owner_id = auth.uid()) WITH CHECK (owner_id = auth.uid());
CREATE POLICY owner_commands_owner ON public.owner_commands
  FOR ALL TO authenticated USING (owner_id = auth.uid()) WITH CHECK (owner_id = auth.uid());
CREATE POLICY category_budgets_owner ON public.category_budgets
  FOR ALL TO authenticated USING (owner_id = auth.uid()) WITH CHECK (owner_id = auth.uid());
CREATE POLICY budget_alert_logs_owner ON public.budget_alert_logs
  FOR ALL TO authenticated USING (owner_id = auth.uid()) WITH CHECK (owner_id = auth.uid());
CREATE POLICY recurring_bills_owner ON public.recurring_bills
  FOR ALL TO authenticated USING (owner_id = auth.uid()) WITH CHECK (owner_id = auth.uid());
CREATE POLICY savings_goals_owner ON public.savings_goals
  FOR ALL TO authenticated USING (owner_id = auth.uid()) WITH CHECK (owner_id = auth.uid());
CREATE POLICY financial_reminders_owner ON public.financial_reminders
  FOR ALL TO authenticated USING (owner_id = auth.uid()) WITH CHECK (owner_id = auth.uid());
CREATE POLICY financial_reminder_logs_owner ON public.financial_reminder_logs
  FOR ALL TO authenticated USING (owner_id = auth.uid()) WITH CHECK (owner_id = auth.uid());

GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT USAGE ON SCHEMA auth TO authenticated;
GRANT EXECUTE ON FUNCTION auth.uid() TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.accounts, public.debts, public.transactions,
  public.debt_payment_logs, public.owner_commands TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.category_budgets, public.budget_alert_logs,
  public.recurring_bills, public.savings_goals, public.financial_reminders,
  public.financial_reminder_logs TO authenticated;
GRANT DELETE ON public.debt_payment_logs TO authenticated;

-- Model the live PERSONAL column-only grants separately from table grants.
REVOKE INSERT, UPDATE ON TABLE public.transactions, public.debt_payment_logs,
  public.owner_commands FROM authenticated;
GRANT INSERT (id, transaction_date, transaction_type, category, amount,
  source_account_id, destination_account_id, description, owner_confirmed,
  status, recorded_at, source_command, created_at, owner_id),
  UPDATE (id, transaction_date, transaction_type, category, amount,
  source_account_id, destination_account_id, description, owner_confirmed,
  status, recorded_at, source_command, created_at, owner_id)
ON TABLE public.transactions TO authenticated;
GRANT INSERT (id, owner_id, debt_id, transaction_id, amount, principal_paid,
  interest_paid, remaining_after, notes, created_at, request_id),
  UPDATE (id, owner_id, debt_id, transaction_id, amount, principal_paid,
  interest_paid, remaining_after, notes, created_at, request_id)
ON TABLE public.debt_payment_logs TO authenticated;
GRANT INSERT (id, command_text, command_type, status, owner_confirmed,
  created_at, processed_at, owner_id, parsed_draft),
  UPDATE (id, command_text, command_type, status, owner_confirmed,
  created_at, processed_at, owner_id, parsed_draft)
ON TABLE public.owner_commands TO authenticated;

-- Seed the known over-broad Supabase default ACLs so the candidate must remove them.
GRANT MAINTAIN, TRUNCATE, TRIGGER, REFERENCES ON ALL TABLES IN SCHEMA public TO anon, authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  GRANT MAINTAIN, TRUNCATE, TRIGGER, REFERENCES ON TABLES TO anon, authenticated;
-- The Local Stack's postgres role is intentionally not a member of
-- supabase_admin. Seed this creator's default ACL only where the fixture
-- executor has the same membership required to alter it.
DO $default_acl_fixture$
BEGIN
  IF pg_catalog.pg_has_role(current_user, 'supabase_admin', 'MEMBER') THEN
    ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public
      GRANT TRUNCATE, TRIGGER, REFERENCES ON TABLES TO anon, authenticated;
  END IF;
END
$default_acl_fixture$;

CREATE TABLE public.security_privilege_probe (id integer PRIMARY KEY);
GRANT MAINTAIN, TRUNCATE, TRIGGER, REFERENCES ON public.security_privilege_probe TO anon, authenticated;

INSERT INTO public.accounts (id, account_name, account_type, owner_id, opening_balance, is_active) VALUES
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','Owner cash','cash','11111111-1111-4111-8111-111111111111',100000,TRUE),
  ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','Owner bank','bank','11111111-1111-4111-8111-111111111111',50000,TRUE),
  ('cccccccc-cccc-4ccc-8ccc-cccccccccccc','Other owner bank','bank','22222222-2222-4222-8222-222222222222',0,TRUE),
  ('dddddddd-dddd-4ddd-8ddd-dddddddddddd','Inactive account','bank','11111111-1111-4111-8111-111111111111',0,FALSE);

INSERT INTO public.debts (id, owner_id, creditor, original_amount, outstanding_balance, status) VALUES
  ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee','11111111-1111-4111-8111-111111111111','Test creditor',100.00,100.00,'active'),
  ('ffffffff-ffff-4fff-8fff-ffffffffffff','11111111-1111-4111-8111-111111111111','Concurrent creditor',50.00,50.00,'active'),
  ('99999999-9999-4999-8999-999999999999','22222222-2222-4222-8222-222222222222','Other owner debt',100.00,100.00,'active');

INSERT INTO public.category_budgets (id,owner_id) VALUES
  ('a1a1a1a1-a1a1-41a1-81a1-a1a1a1a1a1a1','11111111-1111-4111-8111-111111111111'),
  ('b2b2b2b2-b2b2-42b2-82b2-b2b2b2b2b2b2','22222222-2222-4222-8222-222222222222');
INSERT INTO public.recurring_bills (id,owner_id,account_id) VALUES
  ('c1c1c1c1-c1c1-41c1-81c1-c1c1c1c1c1c1','11111111-1111-4111-8111-111111111111','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
  ('d2d2d2d2-d2d2-42d2-82d2-d2d2d2d2d2d2','22222222-2222-4222-8222-222222222222','cccccccc-cccc-4ccc-8ccc-cccccccccccc');
INSERT INTO public.savings_goals (id,owner_id,linked_account_id) VALUES
  ('e1e1e1e1-e1e1-41e1-81e1-e1e1e1e1e1e1','11111111-1111-4111-8111-111111111111','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
  ('f2f2f2f2-f2f2-42f2-82f2-f2f2f2f2f2f2','22222222-2222-4222-8222-222222222222','cccccccc-cccc-4ccc-8ccc-cccccccccccc');
INSERT INTO public.financial_reminders
  (id,owner_id,linked_account_id,linked_goal_id,linked_debt_id,linked_bill_id) VALUES
  ('a2a2a2a2-a2a2-42a2-82a2-a2a2a2a2a2a2','11111111-1111-4111-8111-111111111111','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','e1e1e1e1-e1e1-41e1-81e1-e1e1e1e1e1e1','eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee','c1c1c1c1-c1c1-41c1-81c1-c1c1c1c1c1c1'),
  ('b3b3b3b3-b3b3-43b3-83b3-b3b3b3b3b3b3','22222222-2222-4222-8222-222222222222','cccccccc-cccc-4ccc-8ccc-cccccccccccc','f2f2f2f2-f2f2-42f2-82f2-f2f2f2f2f2f2','99999999-9999-4999-8999-999999999999','d2d2d2d2-d2d2-42d2-82d2-d2d2d2d2d2d2');

INSERT INTO public.owner_commands (id, owner_id, command_text, status, parsed_draft) VALUES
  ('12121212-1212-4121-8121-121212121212','11111111-1111-4111-8111-111111111111',
   'Tes persetujuan perintah', 'pending',
   '{"transaction_type":"expense","amount":5,"source_account_id":"aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa","destination_account_id":null,"transaction_date":"2026-11-26","category":"Tes","description":"Draf uji"}'),
  ('13131313-1313-4131-8131-131313131313','11111111-1111-4111-8111-111111111111',
   'Perintah sudah ditolak', 'rejected', NULL),
  ('14141414-1414-4141-8141-141414141414','11111111-1111-4111-8111-111111111111',
   'Perintah untuk uji penolakan', 'pending', NULL);

INSERT INTO public.owner_commands (id, owner_id, command_text, status, parsed_draft) VALUES
  ('15151515-1515-4151-8151-151515151515','22222222-2222-4222-8222-222222222222',
   'Perintah privat Owner kedua', 'pending', NULL);
