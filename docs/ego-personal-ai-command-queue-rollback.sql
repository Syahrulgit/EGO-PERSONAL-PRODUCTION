-- Restore canonical-Owner-only command queue behavior.
-- Use only to roll back 20261204000100 on a disposable/test database.

BEGIN;

DROP POLICY IF EXISTS ego_commands_owner_access ON public.owner_commands;
CREATE POLICY ego_commands_owner_access ON public.owner_commands
  FOR ALL TO authenticated
  USING (ego_authz.is_canonical_owner() AND owner_id = auth.uid())
  WITH CHECK (ego_authz.is_canonical_owner() AND owner_id = auth.uid());

CREATE OR REPLACE FUNCTION public.save_owner_command_draft(
  p_command_id uuid,
  p_draft jsonb
)
RETURNS public.owner_commands
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Autentikasi Owner diperlukan.' USING ERRCODE = '28000';
  END IF;
  IF NOT ego_authz.is_canonical_owner() THEN
    RAISE EXCEPTION 'Hanya Owner utama EGO yang dapat mengelola perintah Owner.' USING ERRCODE = '42501';
  END IF;
  RETURN public.save_owner_command_draft_owner_internal(p_command_id, p_draft);
END;
$function$;

CREATE OR REPLACE FUNCTION public.approve_owner_command(
  p_command_id uuid,
  p_owner_confirmed boolean
)
RETURNS public.transactions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Autentikasi Owner diperlukan.' USING ERRCODE = '28000';
  END IF;
  IF NOT ego_authz.is_canonical_owner() THEN
    RAISE EXCEPTION 'Hanya Owner utama EGO yang dapat menyetujui perintah.' USING ERRCODE = '42501';
  END IF;
  RETURN public.approve_owner_command_owner_internal(p_command_id, p_owner_confirmed);
END;
$function$;

CREATE OR REPLACE FUNCTION public.reject_owner_command(p_command_id uuid)
RETURNS public.owner_commands
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Autentikasi Owner diperlukan.' USING ERRCODE = '28000';
  END IF;
  IF NOT ego_authz.is_canonical_owner() THEN
    RAISE EXCEPTION 'Hanya Owner utama EGO yang dapat menolak perintah.' USING ERRCODE = '42501';
  END IF;
  RETURN public.reject_owner_command_owner_internal(p_command_id);
END;
$function$;

COMMIT;
