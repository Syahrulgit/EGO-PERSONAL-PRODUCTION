-- Roll back 20261204000200_enforce_personal_finance_reference_ownership.sql.
-- Use only on a disposable test database or as part of an approved rollback.

BEGIN;

DROP TRIGGER IF EXISTS trg_ego_budget_alert_same_owner ON public.budget_alert_logs;
DROP TRIGGER IF EXISTS trg_ego_reminder_log_same_owner ON public.financial_reminder_logs;
DROP TRIGGER IF EXISTS trg_ego_reminder_account_same_owner ON public.financial_reminders;
DROP TRIGGER IF EXISTS trg_ego_reminder_debt_same_owner ON public.financial_reminders;
DROP TRIGGER IF EXISTS trg_ego_reminder_bill_same_owner ON public.financial_reminders;
DROP TRIGGER IF EXISTS trg_ego_reminder_goal_same_owner ON public.financial_reminders;
DROP TRIGGER IF EXISTS trg_ego_recurring_bill_account_same_owner ON public.recurring_bills;
DROP TRIGGER IF EXISTS trg_ego_savings_goal_account_same_owner ON public.savings_goals;

DROP FUNCTION IF EXISTS public.ego_assert_personal_reference();

COMMIT;
