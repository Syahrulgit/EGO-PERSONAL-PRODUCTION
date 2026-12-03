\set ON_ERROR_STOP on

-- Run after 20261204000200 on the disposable EGO schema fixture.

BEGIN;
SET LOCAL ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',TRUE);

DO $personal_reference_contract$
BEGIN
  -- Cross-account references must be rejected even when the child row itself
  -- has the caller's owner_id and would otherwise pass its own RLS policy.
  BEGIN
    INSERT INTO public.budget_alert_logs (budget_id)
    VALUES ('a1a1a1a1-a1a1-41a1-81a1-a1a1a1a1a1a1');
    RAISE EXCEPTION 'Cross-account budget reference unexpectedly succeeded';
  EXCEPTION WHEN foreign_key_violation THEN NULL;
  END;

  BEGIN
    INSERT INTO public.financial_reminder_logs (reminder_id)
    VALUES ('a2a2a2a2-a2a2-42a2-82a2-a2a2a2a2a2a2');
    RAISE EXCEPTION 'Cross-account reminder-log reference unexpectedly succeeded';
  EXCEPTION WHEN foreign_key_violation THEN NULL;
  END;

  BEGIN
    INSERT INTO public.financial_reminders (linked_account_id)
    VALUES ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa');
    RAISE EXCEPTION 'Cross-account reminder account reference unexpectedly succeeded';
  EXCEPTION WHEN foreign_key_violation THEN NULL;
  END;

  BEGIN
    INSERT INTO public.financial_reminders (linked_debt_id)
    VALUES ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee');
    RAISE EXCEPTION 'Cross-account reminder debt reference unexpectedly succeeded';
  EXCEPTION WHEN foreign_key_violation THEN NULL;
  END;

  BEGIN
    INSERT INTO public.financial_reminders (linked_bill_id)
    VALUES ('c1c1c1c1-c1c1-41c1-81c1-c1c1c1c1c1c1');
    RAISE EXCEPTION 'Cross-account reminder bill reference unexpectedly succeeded';
  EXCEPTION WHEN foreign_key_violation THEN NULL;
  END;

  BEGIN
    INSERT INTO public.financial_reminders (linked_goal_id)
    VALUES ('e1e1e1e1-e1e1-41e1-81e1-e1e1e1e1e1e1');
    RAISE EXCEPTION 'Cross-account reminder goal reference unexpectedly succeeded';
  EXCEPTION WHEN foreign_key_violation THEN NULL;
  END;

  BEGIN
    INSERT INTO public.recurring_bills (account_id)
    VALUES ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa');
    RAISE EXCEPTION 'Cross-account recurring-bill account reference unexpectedly succeeded';
  EXCEPTION WHEN foreign_key_violation THEN NULL;
  END;

  BEGIN
    INSERT INTO public.savings_goals (linked_account_id)
    VALUES ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa');
    RAISE EXCEPTION 'Cross-account savings-goal account reference unexpectedly succeeded';
  EXCEPTION WHEN foreign_key_violation THEN NULL;
  END;

  -- Valid references within the customer's own personal account remain usable.
  INSERT INTO public.budget_alert_logs (budget_id)
  VALUES ('b2b2b2b2-b2b2-42b2-82b2-b2b2b2b2b2b2');
  INSERT INTO public.financial_reminder_logs (reminder_id)
  VALUES ('b3b3b3b3-b3b3-43b3-83b3-b3b3b3b3b3b3');
  INSERT INTO public.financial_reminders (
    linked_account_id, linked_debt_id, linked_bill_id, linked_goal_id
  ) VALUES (
    'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
    '99999999-9999-4999-8999-999999999999',
    'd2d2d2d2-d2d2-42d2-82d2-d2d2d2d2d2d2',
    'f2f2f2f2-f2f2-42f2-82f2-f2f2f2f2f2f2'
  );
  INSERT INTO public.recurring_bills (account_id)
  VALUES ('cccccccc-cccc-4ccc-8ccc-cccccccccccc');
  INSERT INTO public.savings_goals (linked_account_id)
  VALUES ('cccccccc-cccc-4ccc-8ccc-cccccccccccc');
END
$personal_reference_contract$;

ROLLBACK;
