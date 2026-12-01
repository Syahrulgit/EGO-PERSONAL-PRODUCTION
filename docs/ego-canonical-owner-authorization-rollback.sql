-- CI-only rollback for the canonical Owner authorization migration.
-- Use only in a disposable database immediately after its contract test.
-- Never use this rollback on EGO-PERSONAL production.
BEGIN;

DROP FUNCTION IF EXISTS public.save_owner_command_draft(uuid,jsonb);
DROP FUNCTION IF EXISTS public.approve_owner_command(uuid,boolean);
DROP FUNCTION IF EXISTS public.reject_owner_command(uuid);
DROP FUNCTION IF EXISTS public.cancel_confirmed_transaction(uuid,boolean);

ALTER FUNCTION public.save_owner_command_draft_owner_internal(uuid,jsonb)
  RENAME TO save_owner_command_draft;
ALTER FUNCTION public.approve_owner_command_owner_internal(uuid,boolean)
  RENAME TO approve_owner_command;
ALTER FUNCTION public.reject_owner_command_owner_internal(uuid)
  RENAME TO reject_owner_command;
ALTER FUNCTION public.cancel_confirmed_transaction_owner_internal(uuid)
  RENAME TO cancel_confirmed_transaction;

GRANT EXECUTE ON FUNCTION public.save_owner_command_draft(uuid,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.approve_owner_command(uuid,boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.reject_owner_command(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.cancel_confirmed_transaction(uuid) TO authenticated;

COMMIT;
