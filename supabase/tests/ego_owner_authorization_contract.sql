\set ON_ERROR_STOP on

-- Run only after ego_canonical_owner_authorization migration in a disposable
-- EGO-PERSONAL fixture. The fixture seeds 1111... as the canonical Owner.
DO $owner_rpc_contract$
DECLARE
  v_name text;
  v_oid oid;
  v_proc record;
  v_expected text[] := ARRAY[
    'create_confirmed_transaction(uuid,text,uuid,uuid,numeric,date,text,text,boolean)',
    'ego_pay_debt_atomic(uuid,uuid,numeric,uuid,boolean,date,text)',
    'save_owner_command_draft(uuid,jsonb)',
    'approve_owner_command(uuid,boolean)',
    'reject_owner_command(uuid)',
    'cancel_confirmed_transaction(uuid,boolean)',
    'ego_restore_backup(jsonb,boolean)'
  ];
BEGIN
  IF (SELECT count(*) FROM ego_private.owner_identity WHERE singleton IS TRUE) <> 1
     OR NOT EXISTS (
       SELECT 1 FROM ego_private.owner_identity
       WHERE singleton IS TRUE AND owner_id = '11111111-1111-4111-8111-111111111111'
     ) THEN
    RAISE EXCEPTION 'Canonical Owner identity fixture is not configured as expected';
  END IF;

  IF pg_catalog.has_table_privilege('authenticated','ego_private.owner_identity','SELECT')
     OR pg_catalog.has_table_privilege('authenticated','ego_private.owner_identity','INSERT')
     OR pg_catalog.has_table_privilege('authenticated','ego_private.owner_identity','UPDATE')
     OR pg_catalog.has_table_privilege('authenticated','ego_private.owner_identity','DELETE') THEN
    RAISE EXCEPTION 'authenticated has direct access to canonical Owner identity';
  END IF;
  IF pg_catalog.has_function_privilege('authenticated','ego_private.is_canonical_owner()','EXECUTE') THEN
    RAISE EXCEPTION 'authenticated can invoke the private Owner identity helper';
  END IF;
  IF pg_catalog.to_regprocedure('public.cancel_confirmed_transaction(uuid)') IS NOT NULL THEN
    RAISE EXCEPTION 'Legacy cancellation RPC without explicit confirmation still exists';
  END IF;

  FOREACH v_name IN ARRAY v_expected LOOP
    v_oid := pg_catalog.to_regprocedure('public.' || v_name);
    IF v_oid IS NULL THEN
      RAISE EXCEPTION 'Required Owner RPC is missing: %', v_name;
    END IF;
    SELECT p.*, r.rolname AS owner_name INTO v_proc
    FROM pg_catalog.pg_proc AS p
    JOIN pg_catalog.pg_roles AS r ON r.oid = p.proowner
    WHERE p.oid = v_oid;
    IF v_proc.prosecdef IS DISTINCT FROM TRUE THEN
      RAISE EXCEPTION 'Owner RPC must be SECURITY DEFINER: %', v_name;
    END IF;
    IF NOT (COALESCE(v_proc.proconfig, ARRAY[]::text[]) @> ARRAY['search_path=""']) THEN
      RAISE EXCEPTION 'Owner RPC must pin search_path to empty: %', v_name;
    END IF;
    IF v_proc.owner_name IN ('anon','authenticated','PUBLIC') THEN
      RAISE EXCEPTION 'Owner RPC has untrusted function owner: %', v_name;
    END IF;
    IF pg_catalog.has_function_privilege('anon',v_oid,'EXECUTE')
       OR EXISTS (
         SELECT 1
         FROM pg_catalog.aclexplode(
           COALESCE(v_proc.proacl, pg_catalog.acldefault('f',v_proc.proowner))
         ) AS acl
         WHERE acl.grantee = 0 AND acl.privilege_type = 'EXECUTE'
       ) THEN
      RAISE EXCEPTION 'Owner RPC is executable by anon or PUBLIC: %', v_name;
    END IF;
    IF NOT pg_catalog.has_function_privilege('authenticated',v_oid,'EXECUTE') THEN
      RAISE EXCEPTION 'authenticated cannot reach intended Owner RPC: %', v_name;
    END IF;
  END LOOP;

  IF pg_catalog.has_function_privilege(
       'authenticated',
       'public.save_owner_command_draft_owner_internal(uuid,jsonb)',
       'EXECUTE'
     )
     OR pg_catalog.has_function_privilege(
       'authenticated',
       'public.approve_owner_command_owner_internal(uuid,boolean)',
       'EXECUTE'
     )
     OR pg_catalog.has_function_privilege(
       'authenticated',
       'public.reject_owner_command_owner_internal(uuid)',
       'EXECUTE'
     )
     OR pg_catalog.has_function_privilege(
       'authenticated',
       'public.cancel_confirmed_transaction_owner_internal(uuid)',
       'EXECUTE'
     ) THEN
    RAISE EXCEPTION 'authenticated can execute a privileged internal implementation directly';
  END IF;
END
$owner_rpc_contract$;

BEGIN;
SET LOCAL ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',TRUE);

DO $owner_behavior_test$
DECLARE
  v_tx public.transactions%ROWTYPE;
  v_member_tx public.transactions%ROWTYPE;
  v_member_payment jsonb;
BEGIN
  -- The canonical Owner can post a confirmed transaction.
  v_tx := public.create_confirmed_transaction(
    '71717171-7171-4171-8171-717171717171',
    'expense',
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    NULL,
    10,
    CURRENT_DATE,
    'Owner authorization test',
    'Owner can post',
    TRUE
  );
  IF v_tx.status <> 'posted' OR v_tx.owner_confirmed IS DISTINCT FROM TRUE THEN
    RAISE EXCEPTION 'Canonical Owner transaction was not posted as confirmed';
  END IF;

  -- A cancellation cannot proceed without the explicit confirmation flag.
  BEGIN
    PERFORM public.cancel_confirmed_transaction(v_tx.id, FALSE);
    RAISE EXCEPTION 'Cancellation unexpectedly succeeded without confirmation';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  v_tx := public.cancel_confirmed_transaction(v_tx.id, TRUE);
  IF v_tx.status <> 'cancelled' THEN
    RAISE EXCEPTION 'Canonical Owner could not cancel a confirmed transaction';
  END IF;

  -- An authenticated member is not the canonical Owner. Client-supplied TRUE
  -- flags must not grant privileged finance, command, or restore operations.
  PERFORM pg_catalog.set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',TRUE);

  -- A member may still manage their own Personal workspace ledger.
  v_member_tx := public.create_confirmed_transaction(
    '72727272-7272-4272-8272-727272727272','income',
    NULL,'cccccccc-cccc-4ccc-8ccc-cccccccccccc',1,CURRENT_DATE,
    'Member personal','Own workspace income',TRUE
  );
  IF v_member_tx.status <> 'posted' OR v_member_tx.owner_id <> '22222222-2222-4222-8222-222222222222' THEN
    RAISE EXCEPTION 'Member could not post a transaction in their own Personal workspace';
  END IF;
  v_member_tx := public.cancel_confirmed_transaction(v_member_tx.id,TRUE);
  IF v_member_tx.status <> 'cancelled' THEN
    RAISE EXCEPTION 'Member could not cancel their own confirmed transaction';
  END IF;

  -- Cross-owner cancellation remains blocked by the row-owner check.
  BEGIN
    PERFORM public.cancel_confirmed_transaction(v_tx.id,TRUE);
    RAISE EXCEPTION 'Member unexpectedly cancelled the canonical Owner transaction';
  EXCEPTION WHEN no_data_found THEN NULL;
  END;

  -- Member-owned debt and account remain usable in the member's own workspace.
  INSERT INTO public.accounts (id,account_name,account_type,opening_balance)
  VALUES ('74747474-7474-4474-8474-747474747474','Member test cash','cash',1000);
  v_member_payment := public.ego_pay_debt_atomic(
    '73737373-7373-4373-8373-737373737373',
    '99999999-9999-4999-8999-999999999999',
    1,'74747474-7474-4474-8474-747474747474',TRUE,CURRENT_DATE,'Member personal debt payment'
  );
  IF (v_member_payment->>'replayed')::boolean IS DISTINCT FROM FALSE THEN
    RAISE EXCEPTION 'Member personal debt payment did not complete';
  END IF;

  BEGIN
    PERFORM public.create_confirmed_transaction(
      '72727272-7272-4272-8272-727272727272','expense',
      'cccccccc-cccc-4ccc-8ccc-cccccccccccc',NULL,1,CURRENT_DATE,'Member','Denied',TRUE
    );
    RAISE EXCEPTION 'Non-Owner transaction creation unexpectedly succeeded';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    PERFORM public.ego_pay_debt_atomic(
      '73737373-7373-4373-8373-737373737373',
      '99999999-9999-4999-8999-999999999999',
      1,'cccccccc-cccc-4ccc-8ccc-cccccccccccc',TRUE,CURRENT_DATE,NULL
    );
    RAISE EXCEPTION 'Non-Owner debt payment unexpectedly succeeded';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    PERFORM public.save_owner_command_draft(
      '15151515-1515-4151-8151-151515151515','{"amount":1}'::jsonb
    );
    RAISE EXCEPTION 'Non-Owner draft update unexpectedly succeeded';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    PERFORM public.approve_owner_command('15151515-1515-4151-8151-151515151515',TRUE);
    RAISE EXCEPTION 'Non-Owner command approval unexpectedly succeeded';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    PERFORM public.reject_owner_command('15151515-1515-4151-8151-151515151515');
    RAISE EXCEPTION 'Non-Owner command rejection unexpectedly succeeded';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    PERFORM public.cancel_confirmed_transaction(v_tx.id,TRUE);
    RAISE EXCEPTION 'Non-Owner cancellation unexpectedly succeeded';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  PERFORM pg_catalog.set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',TRUE);
END
$owner_behavior_test$;

ROLLBACK;
SELECT 'EGO canonical Owner authorization contract passed' AS result;
