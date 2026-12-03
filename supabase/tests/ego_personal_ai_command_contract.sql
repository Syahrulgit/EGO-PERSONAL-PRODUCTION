\set ON_ERROR_STOP on

-- Run after 20261201033100_ego_canonical_owner_authorization.sql and
-- 20261204000100_enable_personal_ai_command_queue.sql on a disposable fixture.

BEGIN;
SET LOCAL ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',TRUE);

DO $personal_ai_contract$
DECLARE
  v_visible integer;
  v_command_id uuid;
  v_tx public.transactions%ROWTYPE;
  v_rejected public.owner_commands%ROWTYPE;
BEGIN
  IF ego_authz.is_canonical_owner() IS TRUE THEN
    RAISE EXCEPTION 'Ordinary customer was incorrectly recognized as platform Owner';
  END IF;

  SELECT count(*) INTO v_visible FROM public.owner_commands;
  IF v_visible <> 1 OR NOT EXISTS (
    SELECT 1 FROM public.owner_commands
    WHERE id = '15151515-1515-4151-8151-151515151515'
      AND owner_id = auth.uid()
  ) THEN
    RAISE EXCEPTION 'Customer cannot see exactly their own personal AI command queue';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.owner_commands
    WHERE owner_id = '11111111-1111-4111-8111-111111111111'
  ) THEN
    RAISE EXCEPTION 'Customer can see platform Owner personal commands';
  END IF;

  -- A customer can review and approve their own personal transaction draft.
  PERFORM public.save_owner_command_draft(
    '15151515-1515-4151-8151-151515151515',
    '{"transaction_type":"income","amount":1,"source_account_id":null,"destination_account_id":"cccccccc-cccc-4ccc-8ccc-cccccccccccc","transaction_date":"2026-12-04","category":"Tes pelanggan","description":"Pendapatan akun pribadi"}'::jsonb
  );
  v_tx := public.approve_owner_command(
    '15151515-1515-4151-8151-151515151515', TRUE
  );
  IF v_tx.owner_id <> auth.uid()
     OR v_tx.status <> 'posted'
     OR v_tx.owner_confirmed IS DISTINCT FROM TRUE THEN
    RAISE EXCEPTION 'Customer approval did not create a confirmed transaction in their own account';
  END IF;

  -- A customer can reject their own draft without changing a balance.
  INSERT INTO public.owner_commands (command_text)
  VALUES ('Perintah pribadi untuk ditolak')
  RETURNING id INTO v_command_id;
  v_rejected := public.reject_owner_command(v_command_id);
  IF v_rejected.owner_id <> auth.uid() OR v_rejected.status <> 'rejected' THEN
    RAISE EXCEPTION 'Customer could not reject their own personal AI draft';
  END IF;

  -- Client-supplied owner_id cannot be used to write into another account.
  BEGIN
    INSERT INTO public.owner_commands (command_text, owner_id)
    VALUES ('Percobaan lintas akun', '11111111-1111-4111-8111-111111111111');
    RAISE EXCEPTION 'Cross-account command insertion unexpectedly succeeded';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;
END
$personal_ai_contract$;

-- Switching to the canonical platform Owner must not expose customer commands.
SELECT pg_catalog.set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',TRUE);
DO $platform_owner_isolation$
BEGIN
  IF ego_authz.is_canonical_owner() IS DISTINCT FROM TRUE THEN
    RAISE EXCEPTION 'Canonical platform Owner identity was changed';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.owner_commands
    WHERE owner_id = '22222222-2222-4222-8222-222222222222'
  ) THEN
    RAISE EXCEPTION 'Platform Owner can see private AI commands belonging to another account';
  END IF;
END
$platform_owner_isolation$;

ROLLBACK;
