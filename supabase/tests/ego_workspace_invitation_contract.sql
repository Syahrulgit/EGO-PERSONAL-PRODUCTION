-- Disposable EGO-PERSONAL fixture only. No production Auth users or invitations.
BEGIN;

-- Canonical Owner creates an explicitly selected Organization workspace.
SET ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',TRUE);
SELECT public.owner_create_organization_workspace('EGO Test Organization') AS workspace_id \gset
SELECT public.owner_create_workspace_invitation(
  :'workspace_id'::uuid,
  ' Finance.Invitee@Example.Invalid ',
  'finance',
  now()+interval '1 hour'
) AS invitation_id \gset
SELECT pg_catalog.set_config('ego.test_workspace_id', :'workspace_id', TRUE);
SELECT pg_catalog.set_config('ego.test_invitation_id', :'invitation_id', TRUE);

DO $owner_contract$
DECLARE
  v_personal_count integer;
  v_workspace_count integer;
BEGIN
  BEGIN
    PERFORM 1 FROM ego_private.workspace_invitations;
    RAISE EXCEPTION 'TEST FAILURE: authenticated can directly read private invitations';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  IF NOT pg_catalog.has_table_privilege('authenticated','public.workspace_members','SELECT') THEN
    RAISE EXCEPTION 'Authenticated cannot read its own membership';
  END IF;
  SELECT count(*) INTO v_personal_count
  FROM public.workspaces WHERE workspace_type='personal';
  SELECT count(*) INTO v_workspace_count FROM public.workspaces;
  IF v_personal_count<>1 OR v_workspace_count<>2 THEN
    RAISE EXCEPTION 'Owner Personal workspace was converted or unexpected workspace created';
  END IF;
  IF (SELECT count(*) FROM public.owner_list_workspace_members(current_setting('ego.test_workspace_id')::uuid))<>1 THEN
    RAISE EXCEPTION 'Owner workspace member list does not include the canonical Owner';
  END IF;
  IF (SELECT count(*) FROM public.owner_list_workspace_invitations(current_setting('ego.test_workspace_id')::uuid))<>1 THEN
    RAISE EXCEPTION 'Owner workspace invitation list did not include the new invitation';
  END IF;
END
$owner_contract$;

-- Owner role is never assignable. Duplicate normalized email and invalid expiry fail.
DO $owner_negative$
BEGIN
  BEGIN
    PERFORM public.owner_create_workspace_invitation(
      current_setting('ego.test_workspace_id')::uuid,'owner.role@example.invalid','owner',now()+interval '1 hour'
    );
    RAISE EXCEPTION 'TEST FAILURE: Owner role was assignable';
  EXCEPTION WHEN SQLSTATE '22023' THEN NULL;
  END;

  BEGIN
    PERFORM public.owner_create_workspace_invitation(
      current_setting('ego.test_workspace_id')::uuid,'admin.role@example.invalid','admin',now()+interval '1 hour'
    );
    RAISE EXCEPTION 'TEST FAILURE: elevated admin role was assignable';
  EXCEPTION WHEN SQLSTATE '22023' THEN NULL;
  END;

  BEGIN
    PERFORM public.owner_create_workspace_invitation(
      current_setting('ego.test_workspace_id')::uuid,'finance.invitee@example.invalid','viewer',now()+interval '1 hour'
    );
    RAISE EXCEPTION 'TEST FAILURE: duplicate normalized pending email was accepted';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;

  BEGIN
    PERFORM public.owner_create_workspace_invitation(
      current_setting('ego.test_workspace_id')::uuid,'expired-create@example.invalid','viewer',now()-interval '1 minute'
    );
    RAISE EXCEPTION 'TEST FAILURE: expired invitation was created';
  EXCEPTION WHEN SQLSTATE '22023' THEN NULL;
  END;
END
$owner_negative$;

-- An expired historical pending row is retired automatically before reissue.
RESET ROLE;
INSERT INTO ego_private.workspace_invitations(email,invited_by,role,expires_at,workspace_id)
VALUES('expired.reissue@example.invalid','11111111-1111-4111-8111-111111111111',
       'viewer',now()-interval '1 minute',current_setting('ego.test_workspace_id')::uuid);
SET ROLE authenticated;
SELECT public.owner_create_workspace_invitation(
  current_setting('ego.test_workspace_id')::uuid,
  'expired.reissue@example.invalid',
  'viewer',
  now()+interval '1 hour'
) AS reissued_invitation_id \gset
DO $expired_reissue$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM public.owner_list_workspace_invitations(current_setting('ego.test_workspace_id')::uuid) AS invitation
    WHERE invitation.email='expired.reissue@example.invalid'
      AND invitation.revoked_at IS NOT NULL
      AND invitation.accepted_at IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'Expired pending invitation was not retired before reissue';
  END IF;
END
$expired_reissue$;

-- A noncanonical authenticated user cannot issue invitations.
SELECT pg_catalog.set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',TRUE);
DO $non_owner$
BEGIN
  BEGIN
    PERFORM public.owner_create_workspace_invitation(
      current_setting('ego.test_workspace_id')::uuid,'intruder.invitee@example.invalid','viewer',now()+interval '1 hour'
    );
    RAISE EXCEPTION 'TEST FAILURE: noncanonical user created an invitation';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END
$non_owner$;
RESET ROLE;

-- Create an unrelated workspace as the privileged fixture connection.
INSERT INTO public.workspaces(id,name,workspace_type,created_by)
VALUES(
  '33333333-3333-4333-8333-333333333333',
  'Unrelated workspace',
  'personal',
  '22222222-2222-4222-8222-222222222222'
);
INSERT INTO public.workspace_members(workspace_id,user_id,role,status)
VALUES(
  '33333333-3333-4333-8333-333333333333',
  '22222222-2222-4222-8222-222222222222',
  'owner',
  'active'
);

SET ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',TRUE);
DO $wrong_workspace$
BEGIN
  BEGIN
    PERFORM public.owner_create_workspace_invitation(
      '33333333-3333-4333-8333-333333333333',
      'wrong.workspace@example.invalid',
      'viewer',
      now()+interval '1 hour'
    );
    RAISE EXCEPTION 'TEST FAILURE: invitation to unrelated workspace succeeded';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END
$wrong_workspace$;
RESET ROLE;

-- Auth creates the invited user. BEFORE INSERT consumes and binds the invitation;
-- AFTER INSERT creates an invited membership, not a new Personal workspace.
DO $trigger_inventory$
DECLARE
  v_triggers text;
BEGIN
  SELECT string_agg(tg.tgname || ' => ' || pg_get_triggerdef(tg.oid), ' | ')
    INTO v_triggers
  FROM pg_trigger AS tg
  WHERE tg.tgrelid IN (
    'auth.users'::regclass,
    'public.workspace_members'::regclass,
    'public.workspaces'::regclass
  ) AND NOT tg.tgisinternal;
  RAISE NOTICE 'Auth user triggers before invitation: %', v_triggers;
  RAISE NOTICE 'Canonical Owner fixture ID: %',
    (SELECT owner_id FROM ego_authz.owner_identity WHERE singleton IS TRUE);
END
$trigger_inventory$;
INSERT INTO auth.users(id,email,email_confirmed_at,raw_user_meta_data)
VALUES(
  '33333333-3333-4333-8333-333333333334',
  'finance.invitee@example.invalid',
  NULL,
  '{"name":"Finance Invitee"}'::jsonb
);
DO $invited_membership$
DECLARE
  v_count integer;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.workspace_members
    WHERE workspace_id=current_setting('ego.test_workspace_id')::uuid
      AND user_id='33333333-3333-4333-8333-333333333334'
      AND role='finance'
      AND status='invited'
  ) THEN
    RAISE EXCEPTION 'Invitee was not bound to the selected workspace as invited finance';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.workspace_members
    WHERE user_id='33333333-3333-4333-8333-333333333334'
      AND role='owner'
  ) THEN
    RAISE EXCEPTION 'Invitee received Owner membership';
  END IF;
  SELECT count(*) INTO v_count FROM public.workspaces WHERE workspace_type='personal';
  RAISE NOTICE 'Personal workspaces after invite: %; workspace rows: %',
    v_count,
    (SELECT string_agg(workspace_type || ':' || created_by::text, ',')
     FROM public.workspaces);
  IF v_count<>1 THEN
    RAISE EXCEPTION 'Invitee creation provisioned another Personal workspace (count=%)',v_count;
  END IF;
  IF NOT EXISTS (
    SELECT 1
    FROM public.owner_list_workspace_invitations(current_setting('ego.test_workspace_id')::uuid)
    WHERE id=current_setting('ego.test_invitation_id')::uuid
      AND accepted_at IS NOT NULL
      AND accepted_user_id='33333333-3333-4333-8333-333333333334'
      AND revoked_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Invitation was not atomically bound to the new Auth user';
  END IF;
END
$invited_membership$;

-- Before email confirmation, the invitee can see only its own pending
-- membership row and cannot see the workspace itself.
SET ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','33333333-3333-4333-8333-333333333334',TRUE);
DO $pending_member$
BEGIN
  IF (SELECT count(*) FROM public.workspace_members WHERE user_id=auth.uid() AND status='invited')<>1 THEN
    RAISE EXCEPTION 'Invitee cannot see its pending membership status';
  END IF;
  IF (SELECT count(*) FROM public.workspaces WHERE id=current_setting('ego.test_workspace_id')::uuid)<>0 THEN
    RAISE EXCEPTION 'Unconfirmed invitee can already see the workspace';
  END IF;
END
$pending_member$;
RESET ROLE;

-- Confirming the invite activates membership. It does not grant access to the
-- canonical Owner's owner_id-scoped finance tables.
UPDATE auth.users
SET email_confirmed_at=now()
WHERE id='33333333-3333-4333-8333-333333333334';

SET ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','33333333-3333-4333-8333-333333333334',TRUE);
DO $member_access$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.workspace_members
    WHERE workspace_id=current_setting('ego.test_workspace_id')::uuid
      AND user_id=auth.uid()
      AND role='finance'
      AND status='active'
  ) THEN
    RAISE EXCEPTION 'Confirmed invitee membership did not become active';
  END IF;
  IF (SELECT count(*) FROM public.workspaces WHERE id=current_setting('ego.test_workspace_id')::uuid)<>1 THEN
    RAISE EXCEPTION 'Active member cannot read the explicitly joined workspace';
  END IF;
  IF (SELECT count(*) FROM public.accounts WHERE owner_id='11111111-1111-4111-8111-111111111111')<>0 THEN
    RAISE EXCEPTION 'Workspace membership exposed canonical Owner finance rows';
  END IF;
  BEGIN
    INSERT INTO public.workspace_members(workspace_id,user_id,role,status)
    VALUES(current_setting('ego.test_workspace_id')::uuid,auth.uid(),'owner','active');
    RAISE EXCEPTION 'TEST FAILURE: member directly inserted their own Owner membership';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END
$member_access$;
RESET ROLE;

-- Owner can revoke a member. The member immediately loses workspace visibility
-- and cannot self-rejoin because membership writes are server/RPC-only.
SET ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',TRUE);
SELECT public.owner_remove_workspace_member(
  current_setting('ego.test_workspace_id')::uuid,
  '33333333-3333-4333-8333-333333333334'
);
RESET ROLE;

SET ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','33333333-3333-4333-8333-333333333334',TRUE);
DO $member_revocation$
BEGIN
  IF (SELECT count(*) FROM public.workspaces WHERE id=current_setting('ego.test_workspace_id')::uuid)<>0 THEN
    RAISE EXCEPTION 'Removed member can still see the workspace';
  END IF;
  BEGIN
    INSERT INTO public.workspace_members(workspace_id,user_id,role,status)
    VALUES(current_setting('ego.test_workspace_id')::uuid,auth.uid(),'finance','active');
    RAISE EXCEPTION 'TEST FAILURE: removed member rejoined themselves';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END
$member_revocation$;
RESET ROLE;

-- Revocation before Auth user creation makes the invite unusable.
SET ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',TRUE);
SELECT public.owner_create_workspace_invitation(
  current_setting('ego.test_workspace_id')::uuid,
  'revoked.invitee@example.invalid',
  'viewer',
  now()+interval '1 hour'
) AS revoked_invitation_id \gset
SELECT public.owner_revoke_workspace_invitation(:'revoked_invitation_id'::uuid);
RESET ROLE;
DO $revoked_invite$
BEGIN
  BEGIN
    INSERT INTO auth.users(id,email,email_confirmed_at,raw_user_meta_data)
    VALUES(
      '44444444-4444-4444-8444-444444444444',
      'revoked.invitee@example.invalid',
      NULL,
      '{}'::jsonb
    );
    RAISE EXCEPTION 'TEST FAILURE: revoked invitation created an Auth user';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END
$revoked_invite$;

-- Historical unbound and expired invitation rows remain unassigned and unusable.
INSERT INTO ego_private.workspace_invitations(email,invited_by,role,expires_at)
VALUES('historical.invitee@example.invalid','11111111-1111-4111-8111-111111111111',
       'viewer',now()+interval '1 hour');
INSERT INTO ego_private.workspace_invitations(email,invited_by,role,expires_at,workspace_id)
VALUES('expired.invitee@example.invalid','11111111-1111-4111-8111-111111111111',
       'viewer',now()-interval '1 minute',current_setting('ego.test_workspace_id')::uuid);

DO $historical_and_expired$
BEGIN
  BEGIN
    INSERT INTO auth.users(id,email,email_confirmed_at,raw_user_meta_data)
    VALUES('55555555-5555-4555-8555-555555555555',
           'historical.invitee@example.invalid',NULL,'{}'::jsonb);
    RAISE EXCEPTION 'TEST FAILURE: historical unbound invitation was accepted';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    INSERT INTO auth.users(id,email,email_confirmed_at,raw_user_meta_data)
    VALUES('66666666-6666-4666-8666-666666666666',
           'expired.invitee@example.invalid',NULL,'{}'::jsonb);
    RAISE EXCEPTION 'TEST FAILURE: expired invitation was accepted';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END
$historical_and_expired$;

DO $final_invariants$
BEGIN
  IF (SELECT count(*) FROM ego_authz.owner_identity WHERE singleton IS TRUE)<>1
     OR (SELECT owner_id FROM ego_authz.owner_identity WHERE singleton IS TRUE)
       <>'11111111-1111-4111-8111-111111111111'::uuid THEN
    RAISE EXCEPTION 'Canonical Owner identity changed';
  END IF;
  IF (SELECT count(*) FROM public.workspace_members WHERE role='owner' AND user_id='11111111-1111-4111-8111-111111111111')<>2 THEN
    RAISE EXCEPTION 'Canonical Owner memberships were unexpectedly changed';
  END IF;
  IF (SELECT count(*) FROM public.workspaces WHERE workspace_type='personal')<>2 THEN
    RAISE EXCEPTION 'Unexpected Personal workspace was created or converted';
  END IF;
END
$final_invariants$;

ROLLBACK;
SELECT 'EGO WORKSPACE-BOUND INVITATION CONTRACT PASSED' AS result;
