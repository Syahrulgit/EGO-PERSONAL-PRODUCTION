-- Canonical Owner authorization for EGO-PERSONAL Owner-command RPCs.
-- Personal finance RPCs remain scoped to auth.uid() so invited users can manage
-- their own Personal workspace. Shared-workspace permissions require a separate
-- workspace-aware authorization layer before shared finance data is enabled.
BEGIN;

CREATE SCHEMA IF NOT EXISTS ego_private;

-- The singleton is writable only by the database owner/migration role.
-- In production it is seeded with the existing canonical Owner identity.
-- Test fixtures may pre-seed the singleton with a synthetic Owner.
CREATE TABLE IF NOT EXISTS ego_private.owner_identity (
  singleton boolean PRIMARY KEY DEFAULT TRUE CHECK (singleton IS TRUE),
  owner_id uuid NOT NULL REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);

INSERT INTO ego_private.owner_identity (singleton, owner_id)
VALUES (TRUE, 'a20acd2c-ffdf-4d58-a52e-7247447c9b16'::uuid)
ON CONFLICT (singleton) DO NOTHING;

ALTER TABLE ego_private.owner_identity ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON SCHEMA ego_private FROM PUBLIC, anon, authenticated;
REVOKE ALL ON TABLE ego_private.owner_identity FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION ego_private.is_canonical_owner()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $function$
  SELECT auth.uid() IS NOT NULL
     AND EXISTS (
       SELECT 1
       FROM ego_private.owner_identity AS identity
       WHERE identity.singleton IS TRUE
         AND identity.owner_id = auth.uid()
     );
$function$;

REVOKE ALL ON FUNCTION ego_private.is_canonical_owner() FROM PUBLIC, anon, authenticated;

-- Owner-command records represent the global Owner control plane. Keep their
-- existing implementations as inaccessible internals and expose guarded RPCs.
ALTER FUNCTION public.save_owner_command_draft(uuid,jsonb)
  RENAME TO save_owner_command_draft_owner_internal;
REVOKE ALL ON FUNCTION public.save_owner_command_draft_owner_internal(uuid,jsonb)
  FROM PUBLIC, anon, authenticated;

ALTER FUNCTION public.approve_owner_command(uuid,boolean)
  RENAME TO approve_owner_command_owner_internal;
REVOKE ALL ON FUNCTION public.approve_owner_command_owner_internal(uuid,boolean)
  FROM PUBLIC, anon, authenticated;

ALTER FUNCTION public.reject_owner_command(uuid)
  RENAME TO reject_owner_command_owner_internal;
REVOKE ALL ON FUNCTION public.reject_owner_command_owner_internal(uuid)
  FROM PUBLIC, anon, authenticated;

-- Cancellation is still scoped to the authenticated user's own transaction,
-- but it now requires a separate explicit confirmation signal.
ALTER FUNCTION public.cancel_confirmed_transaction(uuid)
  RENAME TO cancel_confirmed_transaction_owner_internal;
REVOKE ALL ON FUNCTION public.cancel_confirmed_transaction_owner_internal(uuid)
  FROM PUBLIC, anon, authenticated;

CREATE FUNCTION public.save_owner_command_draft(p_command_id uuid, p_draft jsonb)
RETURNS public.owner_commands
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Autentikasi Owner diperlukan.' USING ERRCODE = '28000';
  END IF;
  IF NOT ego_private.is_canonical_owner() THEN
    RAISE EXCEPTION 'Hanya Owner utama EGO yang dapat mengelola perintah Owner.' USING ERRCODE = '42501';
  END IF;
  RETURN public.save_owner_command_draft_owner_internal(p_command_id, p_draft);
END;
$function$;

CREATE FUNCTION public.approve_owner_command(p_command_id uuid, p_owner_confirmed boolean)
RETURNS public.transactions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Autentikasi Owner diperlukan.' USING ERRCODE = '28000';
  END IF;
  IF NOT ego_private.is_canonical_owner() THEN
    RAISE EXCEPTION 'Hanya Owner utama EGO yang dapat menyetujui perintah.' USING ERRCODE = '42501';
  END IF;
  RETURN public.approve_owner_command_owner_internal(p_command_id, p_owner_confirmed);
END;
$function$;

CREATE FUNCTION public.reject_owner_command(p_command_id uuid)
RETURNS public.owner_commands
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Autentikasi Owner diperlukan.' USING ERRCODE = '28000';
  END IF;
  IF NOT ego_private.is_canonical_owner() THEN
    RAISE EXCEPTION 'Hanya Owner utama EGO yang dapat menolak perintah.' USING ERRCODE = '42501';
  END IF;
  RETURN public.reject_owner_command_owner_internal(p_command_id);
END;
$function$;

CREATE FUNCTION public.cancel_confirmed_transaction(p_id uuid, p_owner_confirmed boolean)
RETURNS public.transactions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Autentikasi diperlukan.' USING ERRCODE = '28000';
  END IF;
  IF p_owner_confirmed IS DISTINCT FROM TRUE THEN
    RAISE EXCEPTION 'Konfirmasi eksplisit pemilik akun wajib sebelum membatalkan transaksi.' USING ERRCODE = '42501';
  END IF;
  RETURN public.cancel_confirmed_transaction_owner_internal(p_id);
END;
$function$;

REVOKE ALL ON FUNCTION public.save_owner_command_draft(uuid,jsonb) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.approve_owner_command(uuid,boolean) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.reject_owner_command(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.cancel_confirmed_transaction(uuid,boolean) FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.save_owner_command_draft(uuid,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.approve_owner_command(uuid,boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.reject_owner_command(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.cancel_confirmed_transaction(uuid,boolean) TO authenticated;

-- create_confirmed_transaction, ego_pay_debt_atomic, and ego_restore_backup
-- retain their existing auth.uid()-bound, explicit-confirmation implementations.
COMMIT;
