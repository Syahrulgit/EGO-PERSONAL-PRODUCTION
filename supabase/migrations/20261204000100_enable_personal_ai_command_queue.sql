-- Make the existing EGO AI command queue personal to each authenticated user.
-- Platform Owner identity remains canonical and is not changed by this migration.
-- Each user's commands and transaction approvals are scoped to auth.uid().

BEGIN;

DROP POLICY IF EXISTS ego_commands_owner_access ON public.owner_commands;
DROP POLICY IF EXISTS owner_commands_owner ON public.owner_commands;

CREATE POLICY ego_commands_owner_access ON public.owner_commands
  FOR ALL TO authenticated
  USING (owner_id = (SELECT auth.uid()))
  WITH CHECK (owner_id = (SELECT auth.uid()));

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
    RAISE EXCEPTION 'Autentikasi diperlukan.' USING ERRCODE = '28000';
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
    RAISE EXCEPTION 'Autentikasi diperlukan.' USING ERRCODE = '28000';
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
    RAISE EXCEPTION 'Autentikasi diperlukan.' USING ERRCODE = '28000';
  END IF;
  RETURN public.reject_owner_command_owner_internal(p_command_id);
END;
$function$;

REVOKE ALL ON FUNCTION public.save_owner_command_draft(uuid,jsonb) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.approve_owner_command(uuid,boolean) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.reject_owner_command(uuid) FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.save_owner_command_draft(uuid,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.approve_owner_command(uuid,boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.reject_owner_command(uuid) TO authenticated;

COMMENT ON POLICY ego_commands_owner_access ON public.owner_commands IS
  'Each authenticated EGO customer can read and manage only their own personal AI command queue.';

COMMIT;
