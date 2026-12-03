-- Disposable-fixture rollback for 20261203160000_ego_workspace_finance_isolation.sql.
-- Never run this rollback against the hosted EGO-PERSONAL production project.
BEGIN;

DROP POLICY IF EXISTS ego_workspace_finance_read ON public.accounts;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.accounts;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.assets;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.assets;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.budget_alert_logs;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.budget_alert_logs;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.category_budgets;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.category_budgets;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.debt_payment_logs;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.debt_payment_logs;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.debts;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.debts;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.financial_health_scores;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.financial_health_scores;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.financial_reminder_logs;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.financial_reminder_logs;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.financial_reminders;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.financial_reminders;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.recurring_bills;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.recurring_bills;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.savings_goals;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.savings_goals;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.transactions;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.transactions;
DROP POLICY IF EXISTS ego_workspace_finance_read ON public.whatif_scenarios;
DROP POLICY IF EXISTS ego_canonical_owner_finance_all ON public.whatif_scenarios;

ALTER TABLE public.accounts ALTER COLUMN workspace_id DROP DEFAULT;
ALTER TABLE public.assets ALTER COLUMN workspace_id DROP DEFAULT;
ALTER TABLE public.budget_alert_logs ALTER COLUMN workspace_id DROP DEFAULT;
ALTER TABLE public.category_budgets ALTER COLUMN workspace_id DROP DEFAULT;
ALTER TABLE public.debt_payment_logs ALTER COLUMN workspace_id DROP DEFAULT;
ALTER TABLE public.debts ALTER COLUMN workspace_id DROP DEFAULT;
ALTER TABLE public.financial_health_scores ALTER COLUMN workspace_id DROP DEFAULT;
ALTER TABLE public.financial_reminder_logs ALTER COLUMN workspace_id DROP DEFAULT;
ALTER TABLE public.financial_reminders ALTER COLUMN workspace_id DROP DEFAULT;
ALTER TABLE public.recurring_bills ALTER COLUMN workspace_id DROP DEFAULT;
ALTER TABLE public.savings_goals ALTER COLUMN workspace_id DROP DEFAULT;
ALTER TABLE public.transactions ALTER COLUMN workspace_id DROP DEFAULT;
ALTER TABLE public.whatif_scenarios ALTER COLUMN workspace_id DROP DEFAULT;

ALTER TABLE public.transactions DROP CONSTRAINT IF EXISTS transactions_source_account_workspace_fkey;
ALTER TABLE public.transactions DROP CONSTRAINT IF EXISTS transactions_destination_account_workspace_fkey;
ALTER TABLE public.debt_payment_logs DROP CONSTRAINT IF EXISTS debt_payment_logs_debt_workspace_fkey;
ALTER TABLE public.debt_payment_logs DROP CONSTRAINT IF EXISTS debt_payment_logs_transaction_workspace_fkey;
ALTER TABLE public.financial_reminder_logs DROP CONSTRAINT IF EXISTS financial_reminder_logs_reminder_workspace_fkey;
ALTER TABLE public.financial_reminders DROP CONSTRAINT IF EXISTS financial_reminders_account_workspace_fkey;
ALTER TABLE public.financial_reminders DROP CONSTRAINT IF EXISTS financial_reminders_goal_workspace_fkey;
ALTER TABLE public.financial_reminders DROP CONSTRAINT IF EXISTS financial_reminders_debt_workspace_fkey;
ALTER TABLE public.financial_reminders DROP CONSTRAINT IF EXISTS financial_reminders_bill_workspace_fkey;
ALTER TABLE public.recurring_bills DROP CONSTRAINT IF EXISTS recurring_bills_account_workspace_fkey;
ALTER TABLE public.savings_goals DROP CONSTRAINT IF EXISTS savings_goals_account_workspace_fkey;
ALTER TABLE public.budget_alert_logs DROP CONSTRAINT IF EXISTS budget_alert_logs_budget_workspace_fkey;

ALTER TABLE public.accounts DROP CONSTRAINT IF EXISTS accounts_workspace_id_fkey;
ALTER TABLE public.assets DROP CONSTRAINT IF EXISTS assets_workspace_id_fkey;
ALTER TABLE public.budget_alert_logs DROP CONSTRAINT IF EXISTS budget_alert_logs_workspace_id_fkey;
ALTER TABLE public.category_budgets DROP CONSTRAINT IF EXISTS category_budgets_workspace_id_fkey;
ALTER TABLE public.debt_payment_logs DROP CONSTRAINT IF EXISTS debt_payment_logs_workspace_id_fkey;
ALTER TABLE public.debts DROP CONSTRAINT IF EXISTS debts_workspace_id_fkey;
ALTER TABLE public.financial_health_scores DROP CONSTRAINT IF EXISTS financial_health_scores_workspace_id_fkey;
ALTER TABLE public.financial_reminder_logs DROP CONSTRAINT IF EXISTS financial_reminder_logs_workspace_id_fkey;
ALTER TABLE public.financial_reminders DROP CONSTRAINT IF EXISTS financial_reminders_workspace_id_fkey;
ALTER TABLE public.recurring_bills DROP CONSTRAINT IF EXISTS recurring_bills_workspace_id_fkey;
ALTER TABLE public.savings_goals DROP CONSTRAINT IF EXISTS savings_goals_workspace_id_fkey;
ALTER TABLE public.transactions DROP CONSTRAINT IF EXISTS transactions_workspace_id_fkey;
ALTER TABLE public.whatif_scenarios DROP CONSTRAINT IF EXISTS whatif_scenarios_workspace_id_fkey;

DROP INDEX IF EXISTS public.accounts_workspace_id_id_uidx;
DROP INDEX IF EXISTS public.debts_workspace_id_id_uidx;
DROP INDEX IF EXISTS public.transactions_workspace_id_id_uidx;
DROP INDEX IF EXISTS public.category_budgets_workspace_id_id_uidx;
DROP INDEX IF EXISTS public.financial_reminders_workspace_id_id_uidx;
DROP INDEX IF EXISTS public.recurring_bills_workspace_id_id_uidx;
DROP INDEX IF EXISTS public.savings_goals_workspace_id_id_uidx;
DROP INDEX IF EXISTS public.accounts_workspace_id_idx;
DROP INDEX IF EXISTS public.assets_workspace_id_idx;
DROP INDEX IF EXISTS public.budget_alert_logs_workspace_id_idx;
DROP INDEX IF EXISTS public.category_budgets_workspace_id_idx;
DROP INDEX IF EXISTS public.debt_payment_logs_workspace_id_idx;
DROP INDEX IF EXISTS public.debts_workspace_id_idx;
DROP INDEX IF EXISTS public.financial_health_scores_workspace_id_idx;
DROP INDEX IF EXISTS public.financial_reminder_logs_workspace_id_idx;
DROP INDEX IF EXISTS public.financial_reminders_workspace_id_idx;
DROP INDEX IF EXISTS public.recurring_bills_workspace_id_idx;
DROP INDEX IF EXISTS public.savings_goals_workspace_id_idx;
DROP INDEX IF EXISTS public.transactions_workspace_id_idx;
DROP INDEX IF EXISTS public.whatif_scenarios_workspace_id_idx;

ALTER TABLE public.accounts DROP COLUMN IF EXISTS workspace_id;
ALTER TABLE public.assets DROP COLUMN IF EXISTS workspace_id;
ALTER TABLE public.budget_alert_logs DROP COLUMN IF EXISTS workspace_id;
ALTER TABLE public.category_budgets DROP COLUMN IF EXISTS workspace_id;
ALTER TABLE public.debt_payment_logs DROP COLUMN IF EXISTS workspace_id;
ALTER TABLE public.debts DROP COLUMN IF EXISTS workspace_id;
ALTER TABLE public.financial_health_scores DROP COLUMN IF EXISTS workspace_id;
ALTER TABLE public.financial_reminder_logs DROP COLUMN IF EXISTS workspace_id;
ALTER TABLE public.financial_reminders DROP COLUMN IF EXISTS workspace_id;
ALTER TABLE public.recurring_bills DROP COLUMN IF EXISTS workspace_id;
ALTER TABLE public.savings_goals DROP COLUMN IF EXISTS workspace_id;
ALTER TABLE public.transactions DROP COLUMN IF EXISTS workspace_id;
ALTER TABLE public.whatif_scenarios DROP COLUMN IF EXISTS workspace_id;

DROP FUNCTION IF EXISTS public.owner_link_finance_data_to_workspace(uuid,boolean,text);
DROP FUNCTION IF EXISTS public.owner_preview_finance_workspace_share(uuid);
DROP FUNCTION IF EXISTS ego_authz.current_owner_finance_workspace_id();
DROP TABLE IF EXISTS ego_authz.owner_finance_workspace;

CREATE POLICY ego_accounts_owner_access ON public.accounts
  FOR ALL TO authenticated
  USING (owner_id=(SELECT auth.uid()))
  WITH CHECK (owner_id=(SELECT auth.uid()));

CREATE POLICY ego_assets_owner_access ON public.assets
  FOR ALL TO authenticated
  USING (owner_id=(SELECT auth.uid()))
  WITH CHECK (owner_id=(SELECT auth.uid()));

CREATE POLICY ego_budget_alert_logs_owner_all ON public.budget_alert_logs
  FOR ALL TO authenticated
  USING (owner_id=(SELECT auth.uid()))
  WITH CHECK (owner_id=(SELECT auth.uid()));

CREATE POLICY ego_category_budgets_owner_all ON public.category_budgets
  FOR ALL TO authenticated
  USING (owner_id=(SELECT auth.uid()))
  WITH CHECK (owner_id=(SELECT auth.uid()));

CREATE POLICY ego_debt_payment_logs_owner_all ON public.debt_payment_logs
  FOR ALL TO authenticated
  USING (owner_id=(SELECT auth.uid()))
  WITH CHECK (owner_id=(SELECT auth.uid()));

CREATE POLICY ego_debts_owner_access ON public.debts
  FOR ALL TO authenticated
  USING (owner_id=(SELECT auth.uid()))
  WITH CHECK (owner_id=(SELECT auth.uid()));

CREATE POLICY ego_financial_health_scores_owner_all ON public.financial_health_scores
  FOR ALL TO authenticated
  USING (owner_id=(SELECT auth.uid()))
  WITH CHECK (owner_id=(SELECT auth.uid()));

CREATE POLICY ego_financial_reminder_logs_owner_all ON public.financial_reminder_logs
  FOR ALL TO authenticated
  USING (owner_id=(SELECT auth.uid()))
  WITH CHECK (owner_id=(SELECT auth.uid()));

CREATE POLICY ego_financial_reminders_owner_all ON public.financial_reminders
  FOR ALL TO authenticated
  USING (owner_id=(SELECT auth.uid()))
  WITH CHECK (owner_id=(SELECT auth.uid()));

CREATE POLICY ego_recurring_owner_access ON public.recurring_bills
  FOR ALL TO authenticated
  USING (owner_id=(SELECT auth.uid()))
  WITH CHECK (owner_id=(SELECT auth.uid()));

CREATE POLICY ego_goals_owner_access ON public.savings_goals
  FOR ALL TO authenticated
  USING (owner_id=(SELECT auth.uid()))
  WITH CHECK (owner_id=(SELECT auth.uid()));

CREATE POLICY ego_transactions_owner_access ON public.transactions
  FOR ALL TO authenticated
  USING (owner_id=(SELECT auth.uid()))
  WITH CHECK (owner_id=(SELECT auth.uid()));

CREATE POLICY ego_whatif_scenarios_owner_all ON public.whatif_scenarios
  FOR ALL TO authenticated
  USING (owner_id=(SELECT auth.uid()))
  WITH CHECK (owner_id=(SELECT auth.uid()));

COMMIT;
