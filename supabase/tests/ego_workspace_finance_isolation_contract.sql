\set ON_ERROR_STOP on
BEGIN;

-- Canonical Owner identity is the synthetic fixture user 1111...1111.
SET ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',TRUE);

SELECT public.owner_create_organization_workspace('Finance Share Contract Test') AS workspace_id \gset
SELECT pg_catalog.set_config('ego.test_workspace_id', :'workspace_id', TRUE);

-- Four invitees exercise finance, viewer, member, and suspended roles.
SELECT public.owner_create_workspace_invitation(
  :'workspace_id'::uuid,'finance.share@example.invalid','finance',now()+interval '1 hour'
);
SELECT public.owner_create_workspace_invitation(
  :'workspace_id'::uuid,'viewer.share@example.invalid','viewer',now()+interval '1 hour'
);
SELECT public.owner_create_workspace_invitation(
  :'workspace_id'::uuid,'member.share@example.invalid','member',now()+interval '1 hour'
);
SELECT public.owner_create_workspace_invitation(
  :'workspace_id'::uuid,'suspended.share@example.invalid','finance',now()+interval '1 hour'
);
RESET ROLE;

INSERT INTO auth.users(id,email,email_confirmed_at,raw_user_meta_data)
VALUES
 ('33333333-3333-4333-8333-333333333334','finance.share@example.invalid',NULL,'{}'::jsonb),
 ('44444444-4444-4444-8444-444444444444','viewer.share@example.invalid',NULL,'{}'::jsonb),
 ('55555555-5555-4555-8555-555555555555','member.share@example.invalid',NULL,'{}'::jsonb),
 ('66666666-6666-4666-8666-666666666666','suspended.share@example.invalid',NULL,'{}'::jsonb);

UPDATE auth.users
SET email_confirmed_at=now()
WHERE id IN (
 '33333333-3333-4333-8333-333333333334',
 '44444444-4444-4444-8444-444444444444',
 '55555555-5555-4555-8555-555555555555',
 '66666666-6666-4666-8666-666666666666'
);

UPDATE public.workspace_members
SET status='suspended'
WHERE workspace_id=current_setting('ego.test_workspace_id')::uuid
  AND user_id='66666666-6666-4666-8666-666666666666';

-- Owner creates one representative row in each of the 13 finance tables.
SET ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',TRUE);

INSERT INTO public.accounts(account_name,account_type,opening_balance)
VALUES('Share contract account','bank',100000)
RETURNING id AS test_account_id \gset
SELECT pg_catalog.set_config('ego.test_account_id', :'test_account_id', TRUE);

INSERT INTO public.transactions(
  transaction_type,source_account_id,destination_account_id,amount,
  transaction_date,category,status,owner_confirmed
)
VALUES(
  'income',NULL,:'test_account_id'::uuid,50000,
  CURRENT_DATE,'Share contract income','posted',TRUE
)
RETURNING id AS test_transaction_id \gset
SELECT pg_catalog.set_config('ego.test_transaction_id', :'test_transaction_id', TRUE);

INSERT INTO public.debts(creditor,debt_type,original_amount,outstanding_balance,due_date)
VALUES('Share contract creditor','paylater',30000,20000,CURRENT_DATE+30)
RETURNING id AS test_debt_id \gset
SELECT pg_catalog.set_config('ego.test_debt_id', :'test_debt_id', TRUE);

INSERT INTO public.assets(name,category,quantity,unit,current_value)
VALUES('Share contract asset','gold',1,'gram',150000);

INSERT INTO public.savings_goals(
  title,goal_type,target_amount,current_amount,target_date,status,linked_account_id
)
VALUES(
  'Share contract goal','savings_target',200000,50000,CURRENT_DATE+90,'active',
  :'test_account_id'::uuid
)
RETURNING id AS test_goal_id \gset
SELECT pg_catalog.set_config('ego.test_goal_id', :'test_goal_id', TRUE);

INSERT INTO public.recurring_bills(
  title,transaction_type,amount,category,frequency,next_due_date,is_active,account_id
)
VALUES(
  'Share contract bill','expense',25000,'Utilities','monthly',CURRENT_DATE+10,TRUE,
  :'test_account_id'::uuid
)
RETURNING id AS test_bill_id \gset
SELECT pg_catalog.set_config('ego.test_bill_id', :'test_bill_id', TRUE);

INSERT INTO public.financial_reminders(
  title,reminder_type,transaction_type,amount,due_date,frequency,is_active,is_read,
  linked_account_id,linked_goal_id,linked_debt_id,linked_bill_id
)
VALUES(
  'Share contract reminder','tagihan_bulanan','expense',25000,CURRENT_DATE+10,
  'monthly',TRUE,FALSE,:'test_account_id'::uuid,:'test_goal_id'::uuid,
  :'test_debt_id'::uuid,:'test_bill_id'::uuid
)
RETURNING id AS test_reminder_id \gset
SELECT pg_catalog.set_config('ego.test_reminder_id', :'test_reminder_id', TRUE);

INSERT INTO public.category_budgets(category,period_month,limit_amount)
VALUES('Share contract food','2026-12',100000)
RETURNING id AS test_budget_id \gset
SELECT pg_catalog.set_config('ego.test_budget_id', :'test_budget_id', TRUE);

INSERT INTO public.budget_alert_logs(
  budget_id,category,period_month,threshold_level,spent_amount,limit_amount,usage_pct
)
VALUES(
  :'test_budget_id'::uuid,'Share contract food','2026-12',50,50000,100000,50
);

INSERT INTO public.debt_payment_logs(
  debt_id,transaction_id,amount,principal_paid,interest_paid,remaining_after
)
VALUES(
  :'test_debt_id'::uuid,:'test_transaction_id'::uuid,5000,5000,0,15000
);

INSERT INTO public.financial_reminder_logs(reminder_id,reminder_title,event_type)
VALUES(:'test_reminder_id'::uuid,'Share contract reminder','triggered');

INSERT INTO public.financial_health_scores(
  period_month,total_score,grade,available_weight,is_data_incomplete,components
)
VALUES('2026-12',85,'Sehat',100,FALSE,'[]'::jsonb);

INSERT INTO public.whatif_scenarios(title,scenario_type,params,risk_level)
VALUES('Share contract scenario','cash_purchase','{}'::jsonb,'aman');

-- All 13 finance tables remain Owner-only before the explicit share action.
DO $private_before_link$
DECLARE v_total integer;
BEGIN
  SELECT
    (SELECT count(*) FROM public.accounts) +
    (SELECT count(*) FROM public.assets) +
    (SELECT count(*) FROM public.budget_alert_logs) +
    (SELECT count(*) FROM public.category_budgets) +
    (SELECT count(*) FROM public.debt_payment_logs) +
    (SELECT count(*) FROM public.debts) +
    (SELECT count(*) FROM public.financial_health_scores) +
    (SELECT count(*) FROM public.financial_reminder_logs) +
    (SELECT count(*) FROM public.financial_reminders) +
    (SELECT count(*) FROM public.recurring_bills) +
    (SELECT count(*) FROM public.savings_goals) +
    (SELECT count(*) FROM public.transactions) +
    (SELECT count(*) FROM public.whatif_scenarios)
  INTO v_total;
  IF v_total<>13 THEN
    RAISE EXCEPTION 'Owner fixture should contain 13 finance rows before share; got %',v_total;
  END IF;
END
$private_before_link$;

DO $preview_contract$
DECLARE v_preview jsonb;
BEGIN
  v_preview:=public.owner_preview_finance_workspace_share(current_setting('ego.test_workspace_id')::uuid);
  IF (v_preview->>'can_link')::boolean IS NOT TRUE
     OR (v_preview->>'total_rows')::bigint<>13
     OR (v_preview->>'finance_members')::integer<>1
     OR (v_preview->>'viewer_members')::integer<>1 THEN
    RAISE EXCEPTION 'Finance share preview is incomplete: %',v_preview;
  END IF;
END
$preview_contract$;

-- The Owner explicitly confirms the one-time link. This updates workspace_id
-- only; all financial amounts, IDs, and owner_id values must remain unchanged.
SELECT public.owner_link_finance_data_to_workspace(
  current_setting('ego.test_workspace_id')::uuid,
  TRUE,
  'BAGIKAN DATA KEUANGAN'
) AS link_result \gset

DO $linked_rows$
DECLARE v_total integer;
BEGIN
  IF EXISTS (
    SELECT 1 FROM public.accounts WHERE owner_id=auth.uid() AND workspace_id IS DISTINCT FROM current_setting('ego.test_workspace_id')::uuid
    UNION ALL SELECT 1 FROM public.assets WHERE owner_id=auth.uid() AND workspace_id IS DISTINCT FROM current_setting('ego.test_workspace_id')::uuid
    UNION ALL SELECT 1 FROM public.budget_alert_logs WHERE owner_id=auth.uid() AND workspace_id IS DISTINCT FROM current_setting('ego.test_workspace_id')::uuid
    UNION ALL SELECT 1 FROM public.category_budgets WHERE owner_id=auth.uid() AND workspace_id IS DISTINCT FROM current_setting('ego.test_workspace_id')::uuid
    UNION ALL SELECT 1 FROM public.debt_payment_logs WHERE owner_id=auth.uid() AND workspace_id IS DISTINCT FROM current_setting('ego.test_workspace_id')::uuid
    UNION ALL SELECT 1 FROM public.debts WHERE owner_id=auth.uid() AND workspace_id IS DISTINCT FROM current_setting('ego.test_workspace_id')::uuid
    UNION ALL SELECT 1 FROM public.financial_health_scores WHERE owner_id=auth.uid() AND workspace_id IS DISTINCT FROM current_setting('ego.test_workspace_id')::uuid
    UNION ALL SELECT 1 FROM public.financial_reminder_logs WHERE owner_id=auth.uid() AND workspace_id IS DISTINCT FROM current_setting('ego.test_workspace_id')::uuid
    UNION ALL SELECT 1 FROM public.financial_reminders WHERE owner_id=auth.uid() AND workspace_id IS DISTINCT FROM current_setting('ego.test_workspace_id')::uuid
    UNION ALL SELECT 1 FROM public.recurring_bills WHERE owner_id=auth.uid() AND workspace_id IS DISTINCT FROM current_setting('ego.test_workspace_id')::uuid
    UNION ALL SELECT 1 FROM public.savings_goals WHERE owner_id=auth.uid() AND workspace_id IS DISTINCT FROM current_setting('ego.test_workspace_id')::uuid
    UNION ALL SELECT 1 FROM public.transactions WHERE owner_id=auth.uid() AND workspace_id IS DISTINCT FROM current_setting('ego.test_workspace_id')::uuid
    UNION ALL SELECT 1 FROM public.whatif_scenarios WHERE owner_id=auth.uid() AND workspace_id IS DISTINCT FROM current_setting('ego.test_workspace_id')::uuid
  ) THEN
    RAISE EXCEPTION 'Not every canonical Owner finance row was linked to the selected workspace';
  END IF;

  SELECT
    (SELECT count(*) FROM public.accounts) +
    (SELECT count(*) FROM public.assets) +
    (SELECT count(*) FROM public.budget_alert_logs) +
    (SELECT count(*) FROM public.category_budgets) +
    (SELECT count(*) FROM public.debt_payment_logs) +
    (SELECT count(*) FROM public.debts) +
    (SELECT count(*) FROM public.financial_health_scores) +
    (SELECT count(*) FROM public.financial_reminder_logs) +
    (SELECT count(*) FROM public.financial_reminders) +
    (SELECT count(*) FROM public.recurring_bills) +
    (SELECT count(*) FROM public.savings_goals) +
    (SELECT count(*) FROM public.transactions) +
    (SELECT count(*) FROM public.whatif_scenarios)
  INTO v_total;
  IF v_total<>13 THEN RAISE EXCEPTION 'Finance row count changed during workspace link'; END IF;

  IF (SELECT opening_balance FROM public.accounts WHERE id=current_setting('ego.test_account_id')::uuid)<>100000
     OR (SELECT amount FROM public.transactions WHERE id=current_setting('ego.test_transaction_id')::uuid)<>50000
     OR (SELECT outstanding_balance FROM public.debts WHERE id=current_setting('ego.test_debt_id')::uuid)<>20000 THEN
    RAISE EXCEPTION 'Workspace link changed financial values';
  END IF;
END
$linked_rows$;

-- New Owner inserts inherit the single linked workspace automatically.
INSERT INTO public.accounts(account_name,account_type,opening_balance)
VALUES('Post-link Owner account','bank',25000)
RETURNING workspace_id AS new_account_workspace_id \gset
SELECT pg_catalog.set_config('ego.test_new_account_workspace_id', :'new_account_workspace_id', TRUE);
DO $default_workspace$
BEGIN
  IF current_setting('ego.test_new_account_workspace_id')::uuid IS DISTINCT FROM current_setting('ego.test_workspace_id')::uuid THEN
    RAISE EXCEPTION 'New Owner rows did not inherit the linked workspace';
  END IF;
END
$default_workspace$;

-- Optional linked records remain valid when their parent ID is NULL.
INSERT INTO public.financial_reminders(
  title,reminder_type,transaction_type,amount,due_date,frequency,is_active,is_read
)
VALUES(
  'Optional-link reminder','tagihan_bulanan','expense',0,CURRENT_DATE+10,
  'once',TRUE,FALSE
);

-- A second Owner-created workspace and account are used to prove composite
-- foreign keys reject cross-workspace references.
SELECT public.owner_create_organization_workspace('Other isolated workspace') AS other_workspace_id \gset
SELECT pg_catalog.set_config('ego.test_other_workspace_id', :'other_workspace_id', TRUE);
DO $one_time_link$
DECLARE v_preview jsonb;
BEGIN
  v_preview:=public.owner_preview_finance_workspace_share(current_setting('ego.test_other_workspace_id')::uuid);
  IF (v_preview->>'can_link')::boolean IS NOT FALSE THEN
    RAISE EXCEPTION 'Owner preview allowed switching the linked finance workspace';
  END IF;
  BEGIN
    PERFORM public.owner_link_finance_data_to_workspace(
      current_setting('ego.test_other_workspace_id')::uuid,TRUE,'BAGIKAN DATA KEUANGAN'
    );
    RAISE EXCEPTION 'TEST FAILURE: Owner switched finance workspace without migration';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  BEGIN
    PERFORM public.owner_link_finance_data_to_workspace(
      current_setting('ego.test_workspace_id')::uuid,FALSE,'BAGIKAN DATA KEUANGAN'
    );
    RAISE EXCEPTION 'TEST FAILURE: finance share accepted without explicit confirmation';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END
$one_time_link$;
RESET ROLE;
INSERT INTO public.accounts(id,owner_id,workspace_id,account_name,account_type,opening_balance)
VALUES(
  '77777777-7777-4777-8777-777777777777',
  '11111111-1111-4111-8111-111111111111',
  current_setting('ego.test_other_workspace_id')::uuid,
  'Other workspace account','bank',1000
);
SET ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',TRUE);

DO $cross_workspace_fk$
BEGIN
  BEGIN
    INSERT INTO public.transactions(
      transaction_type,source_account_id,destination_account_id,amount,
      transaction_date,category,status,owner_confirmed
    )
    VALUES(
      'income',NULL,'77777777-7777-4777-8777-777777777777',1000,
      CURRENT_DATE,'Cross-workspace attempt','posted',TRUE
    );
    SET CONSTRAINTS transactions_destination_account_workspace_fkey IMMEDIATE;
    RAISE EXCEPTION 'TEST FAILURE: cross-workspace account reference was accepted';
  EXCEPTION WHEN foreign_key_violation THEN NULL;
  END;
END
$cross_workspace_fk$;

-- Finance and Viewer can read only the explicitly shared workspace.
SET ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','33333333-3333-4333-8333-333333333334',TRUE);
DO $finance_read$
DECLARE v_total integer;
BEGIN
  SELECT
    (SELECT count(*) FROM public.accounts) +
    (SELECT count(*) FROM public.assets) +
    (SELECT count(*) FROM public.budget_alert_logs) +
    (SELECT count(*) FROM public.category_budgets) +
    (SELECT count(*) FROM public.debt_payment_logs) +
    (SELECT count(*) FROM public.debts) +
    (SELECT count(*) FROM public.financial_health_scores) +
    (SELECT count(*) FROM public.financial_reminder_logs) +
    (SELECT count(*) FROM public.financial_reminders) +
    (SELECT count(*) FROM public.recurring_bills) +
    (SELECT count(*) FROM public.savings_goals) +
    (SELECT count(*) FROM public.transactions) +
    (SELECT count(*) FROM public.whatif_scenarios)
  INTO v_total;
  IF v_total<>14 THEN RAISE EXCEPTION 'Finance member cannot read all shared finance tables: %',v_total; END IF;

  BEGIN
    INSERT INTO public.accounts(account_name,account_type,opening_balance,owner_id,workspace_id)
    VALUES('Forged finance write','bank',1,auth.uid(),current_setting('ego.test_workspace_id')::uuid);
    RAISE EXCEPTION 'TEST FAILURE: finance member inserted a finance account';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  UPDATE public.transactions
  SET amount=amount+1
  WHERE id=current_setting('ego.test_transaction_id')::uuid;
  IF FOUND THEN RAISE EXCEPTION 'Finance member updated an Owner transaction'; END IF;

  DELETE FROM public.accounts
  WHERE id=current_setting('ego.test_account_id')::uuid;
  IF FOUND THEN RAISE EXCEPTION 'Finance member deleted an Owner account'; END IF;

  BEGIN
    PERFORM public.owner_link_finance_data_to_workspace(
      current_setting('ego.test_workspace_id')::uuid,TRUE,'BAGIKAN DATA KEUANGAN'
    );
    RAISE EXCEPTION 'TEST FAILURE: finance member called Owner link RPC';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    PERFORM 1 FROM ego_authz.owner_finance_workspace;
    RAISE EXCEPTION 'TEST FAILURE: finance member read private finance workspace link';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END
$finance_read$;

SET ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','44444444-4444-4444-8444-444444444444',TRUE);
DO $viewer_read$
DECLARE v_total integer;
BEGIN
  SELECT
    (SELECT count(*) FROM public.accounts) +
    (SELECT count(*) FROM public.assets) +
    (SELECT count(*) FROM public.budget_alert_logs) +
    (SELECT count(*) FROM public.category_budgets) +
    (SELECT count(*) FROM public.debt_payment_logs) +
    (SELECT count(*) FROM public.debts) +
    (SELECT count(*) FROM public.financial_health_scores) +
    (SELECT count(*) FROM public.financial_reminder_logs) +
    (SELECT count(*) FROM public.financial_reminders) +
    (SELECT count(*) FROM public.recurring_bills) +
    (SELECT count(*) FROM public.savings_goals) +
    (SELECT count(*) FROM public.transactions) +
    (SELECT count(*) FROM public.whatif_scenarios)
  INTO v_total;
  IF v_total<>14 THEN RAISE EXCEPTION 'Viewer cannot read shared finance tables: %',v_total; END IF;
END
$viewer_read$;

-- Member, suspended member, and unrelated authenticated user see no finance.
SET ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','55555555-5555-4555-8555-555555555555',TRUE);
DO $member_no_finance$
BEGIN
  IF (SELECT count(*) FROM public.accounts)<>0
     OR (SELECT count(*) FROM public.transactions)<>0 THEN
    RAISE EXCEPTION 'Generic member role received finance access';
  END IF;
END
$member_no_finance$;

SET ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','66666666-6666-4666-8666-666666666666',TRUE);
DO $suspended_no_finance$
BEGIN
  IF (SELECT count(*) FROM public.accounts)<>0
     OR (SELECT count(*) FROM public.transactions)<>0 THEN
    RAISE EXCEPTION 'Suspended member retained finance access';
  END IF;
END
$suspended_no_finance$;

SET ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',TRUE);
DO $nonmember_no_finance$
BEGIN
  IF (SELECT count(*) FROM public.accounts)<>0
     OR (SELECT count(*) FROM public.transactions)<>0 THEN
    RAISE EXCEPTION 'Unrelated user received finance access';
  END IF;
END
$nonmember_no_finance$;

-- Existing view stays security-invoker and not directly granted to members.
DO $view_contract$
DECLARE v_options text;
BEGIN
  SELECT array_to_string(c.reloptions,',') INTO v_options
  FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE n.nspname='public' AND c.relname='account_balances';
  IF v_options IS NULL OR v_options NOT LIKE '%security_invoker=true%' THEN
    RAISE EXCEPTION 'account_balances view is no longer security-invoker';
  END IF;
  IF pg_catalog.has_table_privilege('authenticated','public.account_balances','SELECT') THEN
    RAISE EXCEPTION 'account_balances view unexpectedly granted to authenticated users';
  END IF;
END
$view_contract$;

ROLLBACK;
