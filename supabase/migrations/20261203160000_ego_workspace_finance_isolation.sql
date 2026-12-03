-- EGO workspace finance isolation.
-- Additive only: existing finance rows stay private (workspace_id NULL) until
-- the canonical Owner previews and explicitly confirms a one-time workspace link.
BEGIN;

CREATE TABLE IF NOT EXISTS ego_authz.owner_finance_workspace (
  owner_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE RESTRICT,
  workspace_id uuid NOT NULL UNIQUE REFERENCES public.workspaces(id) ON DELETE RESTRICT,
  linked_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  linked_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE ego_authz.owner_finance_workspace ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE ego_authz.owner_finance_workspace FROM PUBLIC,anon,authenticated;

ALTER TABLE public.accounts ADD COLUMN IF NOT EXISTS workspace_id uuid;
ALTER TABLE public.assets ADD COLUMN IF NOT EXISTS workspace_id uuid;
ALTER TABLE public.budget_alert_logs ADD COLUMN IF NOT EXISTS workspace_id uuid;
ALTER TABLE public.category_budgets ADD COLUMN IF NOT EXISTS workspace_id uuid;
ALTER TABLE public.debt_payment_logs ADD COLUMN IF NOT EXISTS workspace_id uuid;
ALTER TABLE public.debts ADD COLUMN IF NOT EXISTS workspace_id uuid;
ALTER TABLE public.financial_health_scores ADD COLUMN IF NOT EXISTS workspace_id uuid;
ALTER TABLE public.financial_reminder_logs ADD COLUMN IF NOT EXISTS workspace_id uuid;
ALTER TABLE public.financial_reminders ADD COLUMN IF NOT EXISTS workspace_id uuid;
ALTER TABLE public.recurring_bills ADD COLUMN IF NOT EXISTS workspace_id uuid;
ALTER TABLE public.savings_goals ADD COLUMN IF NOT EXISTS workspace_id uuid;
ALTER TABLE public.transactions ADD COLUMN IF NOT EXISTS workspace_id uuid;
ALTER TABLE public.whatif_scenarios ADD COLUMN IF NOT EXISTS workspace_id uuid;

DO $fk_accounts$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='accounts_workspace_id_fkey'
      AND conrelid='public.accounts'::regclass
  ) THEN
    ALTER TABLE public.accounts
      ADD CONSTRAINT accounts_workspace_id_fkey
      FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id)
      ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_accounts$;

DO $fk_assets$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='assets_workspace_id_fkey'
      AND conrelid='public.assets'::regclass
  ) THEN
    ALTER TABLE public.assets
      ADD CONSTRAINT assets_workspace_id_fkey
      FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id)
      ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_assets$;

DO $fk_budget_alert_logs$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='budget_alert_logs_workspace_id_fkey'
      AND conrelid='public.budget_alert_logs'::regclass
  ) THEN
    ALTER TABLE public.budget_alert_logs
      ADD CONSTRAINT budget_alert_logs_workspace_id_fkey
      FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id)
      ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_budget_alert_logs$;

DO $fk_category_budgets$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='category_budgets_workspace_id_fkey'
      AND conrelid='public.category_budgets'::regclass
  ) THEN
    ALTER TABLE public.category_budgets
      ADD CONSTRAINT category_budgets_workspace_id_fkey
      FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id)
      ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_category_budgets$;

DO $fk_debt_payment_logs$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='debt_payment_logs_workspace_id_fkey'
      AND conrelid='public.debt_payment_logs'::regclass
  ) THEN
    ALTER TABLE public.debt_payment_logs
      ADD CONSTRAINT debt_payment_logs_workspace_id_fkey
      FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id)
      ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_debt_payment_logs$;

DO $fk_debts$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='debts_workspace_id_fkey'
      AND conrelid='public.debts'::regclass
  ) THEN
    ALTER TABLE public.debts
      ADD CONSTRAINT debts_workspace_id_fkey
      FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id)
      ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_debts$;

DO $fk_financial_health_scores$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='financial_health_scores_workspace_id_fkey'
      AND conrelid='public.financial_health_scores'::regclass
  ) THEN
    ALTER TABLE public.financial_health_scores
      ADD CONSTRAINT financial_health_scores_workspace_id_fkey
      FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id)
      ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_financial_health_scores$;

DO $fk_financial_reminder_logs$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='financial_reminder_logs_workspace_id_fkey'
      AND conrelid='public.financial_reminder_logs'::regclass
  ) THEN
    ALTER TABLE public.financial_reminder_logs
      ADD CONSTRAINT financial_reminder_logs_workspace_id_fkey
      FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id)
      ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_financial_reminder_logs$;

DO $fk_financial_reminders$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='financial_reminders_workspace_id_fkey'
      AND conrelid='public.financial_reminders'::regclass
  ) THEN
    ALTER TABLE public.financial_reminders
      ADD CONSTRAINT financial_reminders_workspace_id_fkey
      FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id)
      ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_financial_reminders$;

DO $fk_recurring_bills$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='recurring_bills_workspace_id_fkey'
      AND conrelid='public.recurring_bills'::regclass
  ) THEN
    ALTER TABLE public.recurring_bills
      ADD CONSTRAINT recurring_bills_workspace_id_fkey
      FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id)
      ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_recurring_bills$;

DO $fk_savings_goals$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='savings_goals_workspace_id_fkey'
      AND conrelid='public.savings_goals'::regclass
  ) THEN
    ALTER TABLE public.savings_goals
      ADD CONSTRAINT savings_goals_workspace_id_fkey
      FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id)
      ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_savings_goals$;

DO $fk_transactions$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='transactions_workspace_id_fkey'
      AND conrelid='public.transactions'::regclass
  ) THEN
    ALTER TABLE public.transactions
      ADD CONSTRAINT transactions_workspace_id_fkey
      FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id)
      ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_transactions$;

DO $fk_whatif_scenarios$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='whatif_scenarios_workspace_id_fkey'
      AND conrelid='public.whatif_scenarios'::regclass
  ) THEN
    ALTER TABLE public.whatif_scenarios
      ADD CONSTRAINT whatif_scenarios_workspace_id_fkey
      FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id)
      ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_whatif_scenarios$;

CREATE INDEX IF NOT EXISTS accounts_workspace_id_idx ON public.accounts(workspace_id);
CREATE INDEX IF NOT EXISTS assets_workspace_id_idx ON public.assets(workspace_id);
CREATE INDEX IF NOT EXISTS budget_alert_logs_workspace_id_idx ON public.budget_alert_logs(workspace_id);
CREATE INDEX IF NOT EXISTS category_budgets_workspace_id_idx ON public.category_budgets(workspace_id);
CREATE INDEX IF NOT EXISTS debt_payment_logs_workspace_id_idx ON public.debt_payment_logs(workspace_id);
CREATE INDEX IF NOT EXISTS debts_workspace_id_idx ON public.debts(workspace_id);
CREATE INDEX IF NOT EXISTS financial_health_scores_workspace_id_idx ON public.financial_health_scores(workspace_id);
CREATE INDEX IF NOT EXISTS financial_reminder_logs_workspace_id_idx ON public.financial_reminder_logs(workspace_id);
CREATE INDEX IF NOT EXISTS financial_reminders_workspace_id_idx ON public.financial_reminders(workspace_id);
CREATE INDEX IF NOT EXISTS recurring_bills_workspace_id_idx ON public.recurring_bills(workspace_id);
CREATE INDEX IF NOT EXISTS savings_goals_workspace_id_idx ON public.savings_goals(workspace_id);
CREATE INDEX IF NOT EXISTS transactions_workspace_id_idx ON public.transactions(workspace_id);
CREATE INDEX IF NOT EXISTS whatif_scenarios_workspace_id_idx ON public.whatif_scenarios(workspace_id);

CREATE UNIQUE INDEX IF NOT EXISTS accounts_workspace_id_id_uidx ON public.accounts(workspace_id,id);
CREATE UNIQUE INDEX IF NOT EXISTS debts_workspace_id_id_uidx ON public.debts(workspace_id,id);
CREATE UNIQUE INDEX IF NOT EXISTS transactions_workspace_id_id_uidx ON public.transactions(workspace_id,id);
CREATE UNIQUE INDEX IF NOT EXISTS category_budgets_workspace_id_id_uidx ON public.category_budgets(workspace_id,id);
CREATE UNIQUE INDEX IF NOT EXISTS financial_reminders_workspace_id_id_uidx ON public.financial_reminders(workspace_id,id);
CREATE UNIQUE INDEX IF NOT EXISTS recurring_bills_workspace_id_id_uidx ON public.recurring_bills(workspace_id,id);
CREATE UNIQUE INDEX IF NOT EXISTS savings_goals_workspace_id_id_uidx ON public.savings_goals(workspace_id,id);

DO $fk_1$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='transactions_source_account_workspace_fkey' AND conrelid='public.transactions'::regclass
  ) THEN
    ALTER TABLE public.transactions   ADD CONSTRAINT transactions_source_account_workspace_fkey   FOREIGN KEY (workspace_id,source_account_id)   REFERENCES public.accounts(workspace_id,id)   DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_1$;

DO $fk_2$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='transactions_destination_account_workspace_fkey' AND conrelid='public.transactions'::regclass
  ) THEN
    ALTER TABLE public.transactions   ADD CONSTRAINT transactions_destination_account_workspace_fkey   FOREIGN KEY (workspace_id,destination_account_id)   REFERENCES public.accounts(workspace_id,id)   DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_2$;

DO $fk_3$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='debt_payment_logs_debt_workspace_fkey' AND conrelid='public.debt_payment_logs'::regclass
  ) THEN
    ALTER TABLE public.debt_payment_logs   ADD CONSTRAINT debt_payment_logs_debt_workspace_fkey   FOREIGN KEY (workspace_id,debt_id)   REFERENCES public.debts(workspace_id,id)   ON DELETE CASCADE DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_3$;

DO $fk_4$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='debt_payment_logs_transaction_workspace_fkey' AND conrelid='public.debt_payment_logs'::regclass
  ) THEN
    ALTER TABLE public.debt_payment_logs   ADD CONSTRAINT debt_payment_logs_transaction_workspace_fkey   FOREIGN KEY (workspace_id,transaction_id)   REFERENCES public.transactions(workspace_id,id)   ON DELETE SET NULL (transaction_id) DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_4$;

DO $fk_5$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='financial_reminder_logs_reminder_workspace_fkey' AND conrelid='public.financial_reminder_logs'::regclass
  ) THEN
    ALTER TABLE public.financial_reminder_logs   ADD CONSTRAINT financial_reminder_logs_reminder_workspace_fkey   FOREIGN KEY (workspace_id,reminder_id)   REFERENCES public.financial_reminders(workspace_id,id)   ON DELETE SET NULL (reminder_id) DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_5$;

DO $fk_6$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='financial_reminders_account_workspace_fkey' AND conrelid='public.financial_reminders'::regclass
  ) THEN
    ALTER TABLE public.financial_reminders   ADD CONSTRAINT financial_reminders_account_workspace_fkey   FOREIGN KEY (workspace_id,linked_account_id)   REFERENCES public.accounts(workspace_id,id)   ON DELETE SET NULL (linked_account_id) DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_6$;

DO $fk_7$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='financial_reminders_goal_workspace_fkey' AND conrelid='public.financial_reminders'::regclass
  ) THEN
    ALTER TABLE public.financial_reminders   ADD CONSTRAINT financial_reminders_goal_workspace_fkey   FOREIGN KEY (workspace_id,linked_goal_id)   REFERENCES public.savings_goals(workspace_id,id)   ON DELETE SET NULL (linked_goal_id) DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_7$;

DO $fk_8$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='financial_reminders_debt_workspace_fkey' AND conrelid='public.financial_reminders'::regclass
  ) THEN
    ALTER TABLE public.financial_reminders   ADD CONSTRAINT financial_reminders_debt_workspace_fkey   FOREIGN KEY (workspace_id,linked_debt_id)   REFERENCES public.debts(workspace_id,id)   ON DELETE SET NULL (linked_debt_id) DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_8$;

DO $fk_9$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='financial_reminders_bill_workspace_fkey' AND conrelid='public.financial_reminders'::regclass
  ) THEN
    ALTER TABLE public.financial_reminders   ADD CONSTRAINT financial_reminders_bill_workspace_fkey   FOREIGN KEY (workspace_id,linked_bill_id)   REFERENCES public.recurring_bills(workspace_id,id)   ON DELETE SET NULL (linked_bill_id) DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_9$;

DO $fk_10$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='recurring_bills_account_workspace_fkey' AND conrelid='public.recurring_bills'::regclass
  ) THEN
    ALTER TABLE public.recurring_bills   ADD CONSTRAINT recurring_bills_account_workspace_fkey   FOREIGN KEY (workspace_id,account_id)   REFERENCES public.accounts(workspace_id,id)   ON DELETE SET NULL (account_id) DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_10$;

DO $fk_11$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='savings_goals_account_workspace_fkey' AND conrelid='public.savings_goals'::regclass
  ) THEN
    ALTER TABLE public.savings_goals   ADD CONSTRAINT savings_goals_account_workspace_fkey   FOREIGN KEY (workspace_id,linked_account_id)   REFERENCES public.accounts(workspace_id,id)   ON DELETE SET NULL (linked_account_id) DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_11$;

DO $fk_12$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conname='budget_alert_logs_budget_workspace_fkey' AND conrelid='public.budget_alert_logs'::regclass
  ) THEN
    ALTER TABLE public.budget_alert_logs   ADD CONSTRAINT budget_alert_logs_budget_workspace_fkey   FOREIGN KEY (workspace_id,budget_id)   REFERENCES public.category_budgets(workspace_id,id)   ON DELETE SET NULL (budget_id) DEFERRABLE INITIALLY DEFERRED NOT VALID;
  END IF;
END
$fk_12$;

CREATE OR REPLACE FUNCTION ego_authz.current_owner_finance_workspace_id()
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path=''
AS $function$
  SELECT link.workspace_id
  FROM ego_authz.owner_finance_workspace AS link
  JOIN ego_authz.owner_identity AS identity
    ON identity.owner_id=link.owner_id
   AND identity.singleton IS TRUE
  WHERE identity.singleton IS TRUE
$function$;
ALTER FUNCTION ego_authz.current_owner_finance_workspace_id() OWNER TO postgres;
REVOKE ALL ON FUNCTION ego_authz.current_owner_finance_workspace_id() FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION ego_authz.current_owner_finance_workspace_id() TO authenticated;

ALTER TABLE public.accounts ALTER COLUMN workspace_id SET DEFAULT ego_authz.current_owner_finance_workspace_id();
ALTER TABLE public.assets ALTER COLUMN workspace_id SET DEFAULT ego_authz.current_owner_finance_workspace_id();
ALTER TABLE public.budget_alert_logs ALTER COLUMN workspace_id SET DEFAULT ego_authz.current_owner_finance_workspace_id();
ALTER TABLE public.category_budgets ALTER COLUMN workspace_id SET DEFAULT ego_authz.current_owner_finance_workspace_id();
ALTER TABLE public.debt_payment_logs ALTER COLUMN workspace_id SET DEFAULT ego_authz.current_owner_finance_workspace_id();
ALTER TABLE public.debts ALTER COLUMN workspace_id SET DEFAULT ego_authz.current_owner_finance_workspace_id();
ALTER TABLE public.financial_health_scores ALTER COLUMN workspace_id SET DEFAULT ego_authz.current_owner_finance_workspace_id();
ALTER TABLE public.financial_reminder_logs ALTER COLUMN workspace_id SET DEFAULT ego_authz.current_owner_finance_workspace_id();
ALTER TABLE public.financial_reminders ALTER COLUMN workspace_id SET DEFAULT ego_authz.current_owner_finance_workspace_id();
ALTER TABLE public.recurring_bills ALTER COLUMN workspace_id SET DEFAULT ego_authz.current_owner_finance_workspace_id();
ALTER TABLE public.savings_goals ALTER COLUMN workspace_id SET DEFAULT ego_authz.current_owner_finance_workspace_id();
ALTER TABLE public.transactions ALTER COLUMN workspace_id SET DEFAULT ego_authz.current_owner_finance_workspace_id();
ALTER TABLE public.whatif_scenarios ALTER COLUMN workspace_id SET DEFAULT ego_authz.current_owner_finance_workspace_id();

CREATE OR REPLACE FUNCTION public.owner_preview_finance_workspace_share(p_workspace_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path=''
AS $function$
DECLARE
  v_owner_id uuid := auth.uid();
  v_workspace_name text;
  v_linked_workspace_id uuid;
  v_active_members integer;
  v_finance_members integer;
  v_viewer_members integer;
  v_counts jsonb;
  v_total bigint;
BEGIN
  IF v_owner_id IS NULL OR NOT ego_authz.is_canonical_owner() THEN
    RAISE EXCEPTION 'Hanya Owner utama yang dapat melihat pratinjau berbagi keuangan.'
      USING ERRCODE='42501';
  END IF;

  SELECT workspace.name INTO v_workspace_name
  FROM public.workspaces AS workspace
  JOIN public.workspace_members AS membership
    ON membership.workspace_id=workspace.id
   AND membership.user_id=v_owner_id
   AND membership.role='owner'
   AND membership.status='active'
  WHERE workspace.id=p_workspace_id
    AND workspace.created_by=v_owner_id;
  IF v_workspace_name IS NULL THEN
    RAISE EXCEPTION 'Workspace tujuan bukan workspace aktif yang dikelola Owner.'
      USING ERRCODE='42501';
  END IF;

  SELECT link.workspace_id INTO v_linked_workspace_id
  FROM ego_authz.owner_finance_workspace AS link
  WHERE link.owner_id=v_owner_id;

  SELECT
    count(*) FILTER (WHERE role IN ('finance','viewer'))::integer,
    count(*) FILTER (WHERE role='finance')::integer,
    count(*) FILTER (WHERE role='viewer')::integer
  INTO v_active_members,v_finance_members,v_viewer_members
  FROM public.workspace_members
  WHERE workspace_id=p_workspace_id AND status='active';

  SELECT jsonb_build_object(
    'accounts',(SELECT count(*) FROM public.accounts WHERE owner_id=v_owner_id),
    'assets',(SELECT count(*) FROM public.assets WHERE owner_id=v_owner_id),
    'budget_alert_logs',(SELECT count(*) FROM public.budget_alert_logs WHERE owner_id=v_owner_id),
    'category_budgets',(SELECT count(*) FROM public.category_budgets WHERE owner_id=v_owner_id),
    'debt_payment_logs',(SELECT count(*) FROM public.debt_payment_logs WHERE owner_id=v_owner_id),
    'debts',(SELECT count(*) FROM public.debts WHERE owner_id=v_owner_id),
    'financial_health_scores',(SELECT count(*) FROM public.financial_health_scores WHERE owner_id=v_owner_id),
    'financial_reminder_logs',(SELECT count(*) FROM public.financial_reminder_logs WHERE owner_id=v_owner_id),
    'financial_reminders',(SELECT count(*) FROM public.financial_reminders WHERE owner_id=v_owner_id),
    'recurring_bills',(SELECT count(*) FROM public.recurring_bills WHERE owner_id=v_owner_id),
    'savings_goals',(SELECT count(*) FROM public.savings_goals WHERE owner_id=v_owner_id),
    'transactions',(SELECT count(*) FROM public.transactions WHERE owner_id=v_owner_id),
    'whatif_scenarios',(SELECT count(*) FROM public.whatif_scenarios WHERE owner_id=v_owner_id)
  ) INTO v_counts;
  SELECT COALESCE(sum(value::bigint),0) INTO v_total
  FROM jsonb_each_text(v_counts);

  RETURN jsonb_build_object(
    'target_workspace_id',p_workspace_id,
    'workspace_name',v_workspace_name,
    'linked_workspace_id',v_linked_workspace_id,
    'can_link',v_linked_workspace_id IS NULL OR v_linked_workspace_id=p_workspace_id,
    'active_finance_viewer_members',v_active_members,
    'finance_members',v_finance_members,
    'viewer_members',v_viewer_members,
    'row_counts',v_counts,
    'total_rows',v_total,
    'share_mode','read_only',
    'owner_remains_only_writer',true
  );
END
$function$;
ALTER FUNCTION public.owner_preview_finance_workspace_share(uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.owner_preview_finance_workspace_share(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.owner_preview_finance_workspace_share(uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.owner_link_finance_data_to_workspace(
  p_workspace_id uuid,
  p_confirm boolean,
  p_confirmation_phrase text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path=''
AS $function$
DECLARE
  v_owner_id uuid := auth.uid();
  v_workspace_name text;
  v_existing_workspace_id uuid;
  v_linked_at timestamptz;
  v_accounts_rows bigint := 0;
  v_assets_rows bigint := 0;
  v_budget_alert_logs_rows bigint := 0;
  v_category_budgets_rows bigint := 0;
  v_debt_payment_logs_rows bigint := 0;
  v_debts_rows bigint := 0;
  v_financial_health_scores_rows bigint := 0;
  v_financial_reminder_logs_rows bigint := 0;
  v_financial_reminders_rows bigint := 0;
  v_recurring_bills_rows bigint := 0;
  v_savings_goals_rows bigint := 0;
  v_transactions_rows bigint := 0;
  v_whatif_scenarios_rows bigint := 0;
BEGIN
  IF v_owner_id IS NULL OR NOT ego_authz.is_canonical_owner() THEN
    RAISE EXCEPTION 'Hanya Owner utama yang dapat membagikan data keuangan.'
      USING ERRCODE='42501';
  END IF;
  IF p_confirm IS DISTINCT FROM TRUE
     OR p_confirmation_phrase IS DISTINCT FROM 'BAGIKAN DATA KEUANGAN' THEN
    RAISE EXCEPTION 'Konfirmasi eksplisit Owner tidak lengkap.'
      USING ERRCODE='42501';
  END IF;

  PERFORM 1
  FROM ego_authz.owner_identity AS identity
  WHERE identity.singleton IS TRUE AND identity.owner_id=v_owner_id
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Identitas Owner utama tidak ditemukan.' USING ERRCODE='42501';
  END IF;

  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('ego_finance_workspace_link:'||v_owner_id::text));

  SELECT workspace.name INTO v_workspace_name
  FROM public.workspaces AS workspace
  JOIN public.workspace_members AS membership
    ON membership.workspace_id=workspace.id
   AND membership.user_id=v_owner_id
   AND membership.role='owner'
   AND membership.status='active'
  WHERE workspace.id=p_workspace_id
    AND workspace.created_by=v_owner_id;
  IF v_workspace_name IS NULL THEN
    RAISE EXCEPTION 'Workspace tujuan bukan workspace aktif yang dikelola Owner.'
      USING ERRCODE='42501';
  END IF;

  SELECT link.workspace_id,link.linked_at
    INTO v_existing_workspace_id,v_linked_at
  FROM ego_authz.owner_finance_workspace AS link
  WHERE link.owner_id=v_owner_id
  FOR UPDATE;
  IF v_existing_workspace_id IS NOT NULL AND v_existing_workspace_id<>p_workspace_id THEN
    RAISE EXCEPTION 'Data keuangan sudah ditautkan ke workspace lain; pemindahan otomatis dilarang.'
      USING ERRCODE='23514';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.accounts WHERE owner_id=v_owner_id AND workspace_id IS NOT NULL AND workspace_id<>p_workspace_id
    UNION ALL SELECT 1 FROM public.assets WHERE owner_id=v_owner_id AND workspace_id IS NOT NULL AND workspace_id<>p_workspace_id
    UNION ALL SELECT 1 FROM public.budget_alert_logs WHERE owner_id=v_owner_id AND workspace_id IS NOT NULL AND workspace_id<>p_workspace_id
    UNION ALL SELECT 1 FROM public.category_budgets WHERE owner_id=v_owner_id AND workspace_id IS NOT NULL AND workspace_id<>p_workspace_id
    UNION ALL SELECT 1 FROM public.debt_payment_logs WHERE owner_id=v_owner_id AND workspace_id IS NOT NULL AND workspace_id<>p_workspace_id
    UNION ALL SELECT 1 FROM public.debts WHERE owner_id=v_owner_id AND workspace_id IS NOT NULL AND workspace_id<>p_workspace_id
    UNION ALL SELECT 1 FROM public.financial_health_scores WHERE owner_id=v_owner_id AND workspace_id IS NOT NULL AND workspace_id<>p_workspace_id
    UNION ALL SELECT 1 FROM public.financial_reminder_logs WHERE owner_id=v_owner_id AND workspace_id IS NOT NULL AND workspace_id<>p_workspace_id
    UNION ALL SELECT 1 FROM public.financial_reminders WHERE owner_id=v_owner_id AND workspace_id IS NOT NULL AND workspace_id<>p_workspace_id
    UNION ALL SELECT 1 FROM public.recurring_bills WHERE owner_id=v_owner_id AND workspace_id IS NOT NULL AND workspace_id<>p_workspace_id
    UNION ALL SELECT 1 FROM public.savings_goals WHERE owner_id=v_owner_id AND workspace_id IS NOT NULL AND workspace_id<>p_workspace_id
    UNION ALL SELECT 1 FROM public.transactions WHERE owner_id=v_owner_id AND workspace_id IS NOT NULL AND workspace_id<>p_workspace_id
    UNION ALL SELECT 1 FROM public.whatif_scenarios WHERE owner_id=v_owner_id AND workspace_id IS NOT NULL AND workspace_id<>p_workspace_id
  ) THEN
    RAISE EXCEPTION 'Ditemukan data yang sudah terikat ke workspace berbeda; tidak ada data yang diubah.'
      USING ERRCODE='23514';
  END IF;

  SET CONSTRAINTS ALL DEFERRED;

  UPDATE public.accounts
     SET workspace_id=p_workspace_id
   WHERE owner_id=v_owner_id
     AND workspace_id IS DISTINCT FROM p_workspace_id;
  GET DIAGNOSTICS v_accounts_rows = ROW_COUNT;
  UPDATE public.assets
     SET workspace_id=p_workspace_id
   WHERE owner_id=v_owner_id
     AND workspace_id IS DISTINCT FROM p_workspace_id;
  GET DIAGNOSTICS v_assets_rows = ROW_COUNT;
  UPDATE public.budget_alert_logs
     SET workspace_id=p_workspace_id
   WHERE owner_id=v_owner_id
     AND workspace_id IS DISTINCT FROM p_workspace_id;
  GET DIAGNOSTICS v_budget_alert_logs_rows = ROW_COUNT;
  UPDATE public.category_budgets
     SET workspace_id=p_workspace_id
   WHERE owner_id=v_owner_id
     AND workspace_id IS DISTINCT FROM p_workspace_id;
  GET DIAGNOSTICS v_category_budgets_rows = ROW_COUNT;
  UPDATE public.debt_payment_logs
     SET workspace_id=p_workspace_id
   WHERE owner_id=v_owner_id
     AND workspace_id IS DISTINCT FROM p_workspace_id;
  GET DIAGNOSTICS v_debt_payment_logs_rows = ROW_COUNT;
  UPDATE public.debts
     SET workspace_id=p_workspace_id
   WHERE owner_id=v_owner_id
     AND workspace_id IS DISTINCT FROM p_workspace_id;
  GET DIAGNOSTICS v_debts_rows = ROW_COUNT;
  UPDATE public.financial_health_scores
     SET workspace_id=p_workspace_id
   WHERE owner_id=v_owner_id
     AND workspace_id IS DISTINCT FROM p_workspace_id;
  GET DIAGNOSTICS v_financial_health_scores_rows = ROW_COUNT;
  UPDATE public.financial_reminder_logs
     SET workspace_id=p_workspace_id
   WHERE owner_id=v_owner_id
     AND workspace_id IS DISTINCT FROM p_workspace_id;
  GET DIAGNOSTICS v_financial_reminder_logs_rows = ROW_COUNT;
  UPDATE public.financial_reminders
     SET workspace_id=p_workspace_id
   WHERE owner_id=v_owner_id
     AND workspace_id IS DISTINCT FROM p_workspace_id;
  GET DIAGNOSTICS v_financial_reminders_rows = ROW_COUNT;
  UPDATE public.recurring_bills
     SET workspace_id=p_workspace_id
   WHERE owner_id=v_owner_id
     AND workspace_id IS DISTINCT FROM p_workspace_id;
  GET DIAGNOSTICS v_recurring_bills_rows = ROW_COUNT;
  UPDATE public.savings_goals
     SET workspace_id=p_workspace_id
   WHERE owner_id=v_owner_id
     AND workspace_id IS DISTINCT FROM p_workspace_id;
  GET DIAGNOSTICS v_savings_goals_rows = ROW_COUNT;
  UPDATE public.transactions
     SET workspace_id=p_workspace_id
   WHERE owner_id=v_owner_id
     AND workspace_id IS DISTINCT FROM p_workspace_id;
  GET DIAGNOSTICS v_transactions_rows = ROW_COUNT;
  UPDATE public.whatif_scenarios
     SET workspace_id=p_workspace_id
   WHERE owner_id=v_owner_id
     AND workspace_id IS DISTINCT FROM p_workspace_id;
  GET DIAGNOSTICS v_whatif_scenarios_rows = ROW_COUNT;

  IF EXISTS (SELECT 1 FROM public.accounts WHERE owner_id=v_owner_id AND workspace_id IS DISTINCT FROM p_workspace_id) THEN
    RAISE EXCEPTION 'Workspace linking incomplete for accounts' USING ERRCODE='23514';
  END IF;
  IF EXISTS (SELECT 1 FROM public.assets WHERE owner_id=v_owner_id AND workspace_id IS DISTINCT FROM p_workspace_id) THEN
    RAISE EXCEPTION 'Workspace linking incomplete for assets' USING ERRCODE='23514';
  END IF;
  IF EXISTS (SELECT 1 FROM public.budget_alert_logs WHERE owner_id=v_owner_id AND workspace_id IS DISTINCT FROM p_workspace_id) THEN
    RAISE EXCEPTION 'Workspace linking incomplete for budget_alert_logs' USING ERRCODE='23514';
  END IF;
  IF EXISTS (SELECT 1 FROM public.category_budgets WHERE owner_id=v_owner_id AND workspace_id IS DISTINCT FROM p_workspace_id) THEN
    RAISE EXCEPTION 'Workspace linking incomplete for category_budgets' USING ERRCODE='23514';
  END IF;
  IF EXISTS (SELECT 1 FROM public.debt_payment_logs WHERE owner_id=v_owner_id AND workspace_id IS DISTINCT FROM p_workspace_id) THEN
    RAISE EXCEPTION 'Workspace linking incomplete for debt_payment_logs' USING ERRCODE='23514';
  END IF;
  IF EXISTS (SELECT 1 FROM public.debts WHERE owner_id=v_owner_id AND workspace_id IS DISTINCT FROM p_workspace_id) THEN
    RAISE EXCEPTION 'Workspace linking incomplete for debts' USING ERRCODE='23514';
  END IF;
  IF EXISTS (SELECT 1 FROM public.financial_health_scores WHERE owner_id=v_owner_id AND workspace_id IS DISTINCT FROM p_workspace_id) THEN
    RAISE EXCEPTION 'Workspace linking incomplete for financial_health_scores' USING ERRCODE='23514';
  END IF;
  IF EXISTS (SELECT 1 FROM public.financial_reminder_logs WHERE owner_id=v_owner_id AND workspace_id IS DISTINCT FROM p_workspace_id) THEN
    RAISE EXCEPTION 'Workspace linking incomplete for financial_reminder_logs' USING ERRCODE='23514';
  END IF;
  IF EXISTS (SELECT 1 FROM public.financial_reminders WHERE owner_id=v_owner_id AND workspace_id IS DISTINCT FROM p_workspace_id) THEN
    RAISE EXCEPTION 'Workspace linking incomplete for financial_reminders' USING ERRCODE='23514';
  END IF;
  IF EXISTS (SELECT 1 FROM public.recurring_bills WHERE owner_id=v_owner_id AND workspace_id IS DISTINCT FROM p_workspace_id) THEN
    RAISE EXCEPTION 'Workspace linking incomplete for recurring_bills' USING ERRCODE='23514';
  END IF;
  IF EXISTS (SELECT 1 FROM public.savings_goals WHERE owner_id=v_owner_id AND workspace_id IS DISTINCT FROM p_workspace_id) THEN
    RAISE EXCEPTION 'Workspace linking incomplete for savings_goals' USING ERRCODE='23514';
  END IF;
  IF EXISTS (SELECT 1 FROM public.transactions WHERE owner_id=v_owner_id AND workspace_id IS DISTINCT FROM p_workspace_id) THEN
    RAISE EXCEPTION 'Workspace linking incomplete for transactions' USING ERRCODE='23514';
  END IF;
  IF EXISTS (SELECT 1 FROM public.whatif_scenarios WHERE owner_id=v_owner_id AND workspace_id IS DISTINCT FROM p_workspace_id) THEN
    RAISE EXCEPTION 'Workspace linking incomplete for whatif_scenarios' USING ERRCODE='23514';
  END IF;

  INSERT INTO ego_authz.owner_finance_workspace(owner_id,workspace_id,linked_by)
  VALUES(v_owner_id,p_workspace_id,v_owner_id)
  ON CONFLICT(owner_id) DO NOTHING;

  SELECT link.linked_at INTO v_linked_at
  FROM ego_authz.owner_finance_workspace AS link
  WHERE link.owner_id=v_owner_id AND link.workspace_id=p_workspace_id;

  -- Force every new workspace relationship to validate before this RPC succeeds.
  SET CONSTRAINTS
    accounts_workspace_id_fkey,
    assets_workspace_id_fkey,
    budget_alert_logs_workspace_id_fkey,
    category_budgets_workspace_id_fkey,
    debt_payment_logs_workspace_id_fkey,
    debts_workspace_id_fkey,
    financial_health_scores_workspace_id_fkey,
    financial_reminder_logs_workspace_id_fkey,
    financial_reminders_workspace_id_fkey,
    recurring_bills_workspace_id_fkey,
    savings_goals_workspace_id_fkey,
    transactions_workspace_id_fkey,
    whatif_scenarios_workspace_id_fkey,
    transactions_source_account_workspace_fkey,
    transactions_destination_account_workspace_fkey,
    debt_payment_logs_debt_workspace_fkey,
    debt_payment_logs_transaction_workspace_fkey,
    financial_reminder_logs_reminder_workspace_fkey,
    financial_reminders_account_workspace_fkey,
    financial_reminders_goal_workspace_fkey,
    financial_reminders_debt_workspace_fkey,
    financial_reminders_bill_workspace_fkey,
    recurring_bills_account_workspace_fkey,
    savings_goals_account_workspace_fkey,
    budget_alert_logs_budget_workspace_fkey
  IMMEDIATE;

  RETURN jsonb_build_object(
    'workspace_id',p_workspace_id,
    'workspace_name',v_workspace_name,
    'linked_at',v_linked_at,
    'row_counts',jsonb_build_object(
    'accounts',v_accounts_rows,
    'assets',v_assets_rows,
    'budget_alert_logs',v_budget_alert_logs_rows,
    'category_budgets',v_category_budgets_rows,
    'debt_payment_logs',v_debt_payment_logs_rows,
    'debts',v_debts_rows,
    'financial_health_scores',v_financial_health_scores_rows,
    'financial_reminder_logs',v_financial_reminder_logs_rows,
    'financial_reminders',v_financial_reminders_rows,
    'recurring_bills',v_recurring_bills_rows,
    'savings_goals',v_savings_goals_rows,
    'transactions',v_transactions_rows,
    'whatif_scenarios',v_whatif_scenarios_rows
    ),
    'share_mode','read_only',
    'owner_remains_only_writer',true
  );
END
$function$;
ALTER FUNCTION public.owner_link_finance_data_to_workspace(uuid,boolean,text) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.owner_link_finance_data_to_workspace(uuid,boolean,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.owner_link_finance_data_to_workspace(uuid,boolean,text) TO authenticated;

ALTER TABLE public.accounts ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ego_accounts_owner_access ON public.accounts;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.accounts;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.accounts;
CREATE POLICY ego_canonical_owner_finance_all ON public.accounts
  FOR ALL TO authenticated
  USING (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  )
  WITH CHECK (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  );
CREATE POLICY ego_workspace_finance_read ON public.accounts
  FOR SELECT TO authenticated
  USING (
    workspace_id IS NOT NULL
    AND workspace_id=(SELECT ego_authz.current_owner_finance_workspace_id())
    AND EXISTS (
      SELECT 1
      FROM public.workspace_members AS membership
      WHERE membership.workspace_id=accounts.workspace_id
        AND membership.user_id=(SELECT auth.uid())
        AND membership.status='active'
        AND membership.role IN ('finance','viewer')
    )
  );

ALTER TABLE public.assets ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ego_assets_owner_access ON public.assets;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.assets;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.assets;
CREATE POLICY ego_canonical_owner_finance_all ON public.assets
  FOR ALL TO authenticated
  USING (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  )
  WITH CHECK (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  );
CREATE POLICY ego_workspace_finance_read ON public.assets
  FOR SELECT TO authenticated
  USING (
    workspace_id IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.workspace_members AS membership
      WHERE membership.workspace_id=assets.workspace_id
        AND membership.user_id=(SELECT auth.uid())
        AND membership.status='active'
        AND membership.role IN ('finance','viewer')
    )
  );

ALTER TABLE public.budget_alert_logs ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ego_budget_alert_logs_owner_all ON public.budget_alert_logs;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.budget_alert_logs;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.budget_alert_logs;
CREATE POLICY ego_canonical_owner_finance_all ON public.budget_alert_logs
  FOR ALL TO authenticated
  USING (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  )
  WITH CHECK (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  );
CREATE POLICY ego_workspace_finance_read ON public.budget_alert_logs
  FOR SELECT TO authenticated
  USING (
    workspace_id IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.workspace_members AS membership
      WHERE membership.workspace_id=budget_alert_logs.workspace_id
        AND membership.user_id=(SELECT auth.uid())
        AND membership.status='active'
        AND membership.role IN ('finance','viewer')
    )
  );

ALTER TABLE public.category_budgets ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ego_category_budgets_owner_all ON public.category_budgets;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.category_budgets;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.category_budgets;
CREATE POLICY ego_canonical_owner_finance_all ON public.category_budgets
  FOR ALL TO authenticated
  USING (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  )
  WITH CHECK (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  );
CREATE POLICY ego_workspace_finance_read ON public.category_budgets
  FOR SELECT TO authenticated
  USING (
    workspace_id IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.workspace_members AS membership
      WHERE membership.workspace_id=category_budgets.workspace_id
        AND membership.user_id=(SELECT auth.uid())
        AND membership.status='active'
        AND membership.role IN ('finance','viewer')
    )
  );

ALTER TABLE public.debt_payment_logs ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ego_debt_payment_logs_owner_all ON public.debt_payment_logs;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.debt_payment_logs;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.debt_payment_logs;
CREATE POLICY ego_canonical_owner_finance_all ON public.debt_payment_logs
  FOR ALL TO authenticated
  USING (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  )
  WITH CHECK (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  );
CREATE POLICY ego_workspace_finance_read ON public.debt_payment_logs
  FOR SELECT TO authenticated
  USING (
    workspace_id IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.workspace_members AS membership
      WHERE membership.workspace_id=debt_payment_logs.workspace_id
        AND membership.user_id=(SELECT auth.uid())
        AND membership.status='active'
        AND membership.role IN ('finance','viewer')
    )
  );

ALTER TABLE public.debts ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ego_debts_owner_access ON public.debts;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.debts;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.debts;
CREATE POLICY ego_canonical_owner_finance_all ON public.debts
  FOR ALL TO authenticated
  USING (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  )
  WITH CHECK (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  );
CREATE POLICY ego_workspace_finance_read ON public.debts
  FOR SELECT TO authenticated
  USING (
    workspace_id IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.workspace_members AS membership
      WHERE membership.workspace_id=debts.workspace_id
        AND membership.user_id=(SELECT auth.uid())
        AND membership.status='active'
        AND membership.role IN ('finance','viewer')
    )
  );

ALTER TABLE public.financial_health_scores ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ego_financial_health_scores_owner_all ON public.financial_health_scores;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.financial_health_scores;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.financial_health_scores;
CREATE POLICY ego_canonical_owner_finance_all ON public.financial_health_scores
  FOR ALL TO authenticated
  USING (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  )
  WITH CHECK (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  );
CREATE POLICY ego_workspace_finance_read ON public.financial_health_scores
  FOR SELECT TO authenticated
  USING (
    workspace_id IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.workspace_members AS membership
      WHERE membership.workspace_id=financial_health_scores.workspace_id
        AND membership.user_id=(SELECT auth.uid())
        AND membership.status='active'
        AND membership.role IN ('finance','viewer')
    )
  );

ALTER TABLE public.financial_reminder_logs ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ego_financial_reminder_logs_owner_all ON public.financial_reminder_logs;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.financial_reminder_logs;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.financial_reminder_logs;
CREATE POLICY ego_canonical_owner_finance_all ON public.financial_reminder_logs
  FOR ALL TO authenticated
  USING (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  )
  WITH CHECK (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  );
CREATE POLICY ego_workspace_finance_read ON public.financial_reminder_logs
  FOR SELECT TO authenticated
  USING (
    workspace_id IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.workspace_members AS membership
      WHERE membership.workspace_id=financial_reminder_logs.workspace_id
        AND membership.user_id=(SELECT auth.uid())
        AND membership.status='active'
        AND membership.role IN ('finance','viewer')
    )
  );

ALTER TABLE public.financial_reminders ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ego_financial_reminders_owner_all ON public.financial_reminders;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.financial_reminders;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.financial_reminders;
CREATE POLICY ego_canonical_owner_finance_all ON public.financial_reminders
  FOR ALL TO authenticated
  USING (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  )
  WITH CHECK (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  );
CREATE POLICY ego_workspace_finance_read ON public.financial_reminders
  FOR SELECT TO authenticated
  USING (
    workspace_id IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.workspace_members AS membership
      WHERE membership.workspace_id=financial_reminders.workspace_id
        AND membership.user_id=(SELECT auth.uid())
        AND membership.status='active'
        AND membership.role IN ('finance','viewer')
    )
  );

ALTER TABLE public.recurring_bills ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ego_recurring_owner_access ON public.recurring_bills;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.recurring_bills;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.recurring_bills;
CREATE POLICY ego_canonical_owner_finance_all ON public.recurring_bills
  FOR ALL TO authenticated
  USING (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  )
  WITH CHECK (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  );
CREATE POLICY ego_workspace_finance_read ON public.recurring_bills
  FOR SELECT TO authenticated
  USING (
    workspace_id IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.workspace_members AS membership
      WHERE membership.workspace_id=recurring_bills.workspace_id
        AND membership.user_id=(SELECT auth.uid())
        AND membership.status='active'
        AND membership.role IN ('finance','viewer')
    )
  );

ALTER TABLE public.savings_goals ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ego_goals_owner_access ON public.savings_goals;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.savings_goals;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.savings_goals;
CREATE POLICY ego_canonical_owner_finance_all ON public.savings_goals
  FOR ALL TO authenticated
  USING (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  )
  WITH CHECK (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  );
CREATE POLICY ego_workspace_finance_read ON public.savings_goals
  FOR SELECT TO authenticated
  USING (
    workspace_id IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.workspace_members AS membership
      WHERE membership.workspace_id=savings_goals.workspace_id
        AND membership.user_id=(SELECT auth.uid())
        AND membership.status='active'
        AND membership.role IN ('finance','viewer')
    )
  );

ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ego_transactions_owner_access ON public.transactions;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.transactions;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.transactions;
CREATE POLICY ego_canonical_owner_finance_all ON public.transactions
  FOR ALL TO authenticated
  USING (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  )
  WITH CHECK (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  );
CREATE POLICY ego_workspace_finance_read ON public.transactions
  FOR SELECT TO authenticated
  USING (
    workspace_id IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.workspace_members AS membership
      WHERE membership.workspace_id=transactions.workspace_id
        AND membership.user_id=(SELECT auth.uid())
        AND membership.status='active'
        AND membership.role IN ('finance','viewer')
    )
  );

ALTER TABLE public.whatif_scenarios ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ego_whatif_scenarios_owner_all ON public.whatif_scenarios;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.whatif_scenarios;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.whatif_scenarios;
CREATE POLICY ego_canonical_owner_finance_all ON public.whatif_scenarios
  FOR ALL TO authenticated
  USING (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  )
  WITH CHECK (
    (SELECT ego_authz.is_canonical_owner())
    AND owner_id=(SELECT auth.uid())
    AND workspace_id IS NOT DISTINCT FROM (SELECT ego_authz.current_owner_finance_workspace_id())
  );
CREATE POLICY ego_workspace_finance_read ON public.whatif_scenarios
  FOR SELECT TO authenticated
  USING (
    workspace_id IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.workspace_members AS membership
      WHERE membership.workspace_id=whatif_scenarios.workspace_id
        AND membership.user_id=(SELECT auth.uid())
        AND membership.status='active'
        AND membership.role IN ('finance','viewer')
    )
  );

COMMIT;
