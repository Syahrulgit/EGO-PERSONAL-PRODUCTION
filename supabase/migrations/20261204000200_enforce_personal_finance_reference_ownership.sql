-- Enforce same-account ownership for personal-finance foreign-key references.
-- RLS protects row visibility; these guards also prevent cross-account links and
-- cross-account side effects from ON DELETE SET NULL actions.

BEGIN;

CREATE OR REPLACE FUNCTION public.ego_assert_personal_reference()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $function$
DECLARE
  v_reference_id uuid;
  v_reference_owner uuid;
BEGIN
  v_reference_id := NULLIF(pg_catalog.to_jsonb(NEW)->>TG_ARGV[0], '')::uuid;
  IF v_reference_id IS NULL THEN
    RETURN NEW;
  END IF;

  -- SECURITY INVOKER is intentional: parent-table RLS hides other users' rows.
  EXECUTE pg_catalog.format(
    'SELECT owner_id FROM public.%I WHERE id = $1',
    TG_ARGV[1]
  )
  INTO v_reference_owner
  USING v_reference_id;

  IF v_reference_owner IS DISTINCT FROM NEW.owner_id THEN
    RAISE EXCEPTION 'Referensi tidak ditemukan atau bukan milik akun ini.'
      USING ERRCODE = '23503';
  END IF;

  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_ego_budget_alert_same_owner ON public.budget_alert_logs;
CREATE TRIGGER trg_ego_budget_alert_same_owner
BEFORE INSERT OR UPDATE ON public.budget_alert_logs
FOR EACH ROW EXECUTE FUNCTION public.ego_assert_personal_reference('budget_id','category_budgets');

DROP TRIGGER IF EXISTS trg_ego_reminder_log_same_owner ON public.financial_reminder_logs;
CREATE TRIGGER trg_ego_reminder_log_same_owner
BEFORE INSERT OR UPDATE ON public.financial_reminder_logs
FOR EACH ROW EXECUTE FUNCTION public.ego_assert_personal_reference('reminder_id','financial_reminders');

DROP TRIGGER IF EXISTS trg_ego_reminder_account_same_owner ON public.financial_reminders;
CREATE TRIGGER trg_ego_reminder_account_same_owner
BEFORE INSERT OR UPDATE ON public.financial_reminders
FOR EACH ROW EXECUTE FUNCTION public.ego_assert_personal_reference('linked_account_id','accounts');

DROP TRIGGER IF EXISTS trg_ego_reminder_debt_same_owner ON public.financial_reminders;
CREATE TRIGGER trg_ego_reminder_debt_same_owner
BEFORE INSERT OR UPDATE ON public.financial_reminders
FOR EACH ROW EXECUTE FUNCTION public.ego_assert_personal_reference('linked_debt_id','debts');

DROP TRIGGER IF EXISTS trg_ego_reminder_bill_same_owner ON public.financial_reminders;
CREATE TRIGGER trg_ego_reminder_bill_same_owner
BEFORE INSERT OR UPDATE ON public.financial_reminders
FOR EACH ROW EXECUTE FUNCTION public.ego_assert_personal_reference('linked_bill_id','recurring_bills');

DROP TRIGGER IF EXISTS trg_ego_reminder_goal_same_owner ON public.financial_reminders;
CREATE TRIGGER trg_ego_reminder_goal_same_owner
BEFORE INSERT OR UPDATE ON public.financial_reminders
FOR EACH ROW EXECUTE FUNCTION public.ego_assert_personal_reference('linked_goal_id','savings_goals');

DROP TRIGGER IF EXISTS trg_ego_recurring_bill_account_same_owner ON public.recurring_bills;
CREATE TRIGGER trg_ego_recurring_bill_account_same_owner
BEFORE INSERT OR UPDATE ON public.recurring_bills
FOR EACH ROW EXECUTE FUNCTION public.ego_assert_personal_reference('account_id','accounts');

DROP TRIGGER IF EXISTS trg_ego_savings_goal_account_same_owner ON public.savings_goals;
CREATE TRIGGER trg_ego_savings_goal_account_same_owner
BEFORE INSERT OR UPDATE ON public.savings_goals
FOR EACH ROW EXECUTE FUNCTION public.ego_assert_personal_reference('linked_account_id','accounts');

COMMENT ON FUNCTION public.ego_assert_personal_reference() IS
  'Rejects cross-account foreign-key references using caller-scoped parent RLS.';

COMMIT;
