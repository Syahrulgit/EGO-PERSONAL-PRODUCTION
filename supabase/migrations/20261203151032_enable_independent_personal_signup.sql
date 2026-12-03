-- Enable public self-service signup for independent EGO personal accounts.
-- Syahrul remains the sole canonical platform Owner through ego_authz.owner_identity.
-- Each new auth user still receives their own profile and Personal workspace via
-- ego_private.handle_new_auth_user(); finance RLS remains scoped to auth.uid().
--
-- The legacy BEFORE INSERT guard required an invitation from the canonical Owner,
-- which prevented public customer registration. Remove only that trigger. Keep the
-- function itself untouched as inert legacy code so this migration is reversible.

BEGIN;

DROP TRIGGER IF EXISTS trg_ego_single_owner_guard ON auth.users;

COMMENT ON FUNCTION public.ego_single_owner_guard() IS
  'Legacy invite-only signup guard; trigger intentionally removed to permit independent public EGO personal-account registration. Canonical platform Owner authorization remains enforced by ego_authz.owner_identity.';

COMMIT;
