-- Workspace-bound invitation and membership lifecycle for EGO-PERSONAL.
-- Additive migration. Historical unbound invitations remain unbound and unusable.
-- Finance tables remain owner_id-scoped; this migration does NOT grant shared finance access.

BEGIN;

CREATE SCHEMA IF NOT EXISTS ego_private;

CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.workspaces (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  workspace_type text NOT NULL CHECK (workspace_type IN ('personal','organization')),
  created_by uuid NOT NULL REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.workspace_members (
  workspace_id uuid NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role text NOT NULL CHECK (role IN ('owner','admin','finance','viewer','member')),
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','invited','suspended')),
  joined_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (workspace_id,user_id)
);

CREATE TABLE IF NOT EXISTS ego_private.workspace_invitations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email text NOT NULL,
  invited_by uuid NOT NULL REFERENCES auth.users(id),
  role text NOT NULL DEFAULT 'member'
    CHECK (role IN ('admin','finance','viewer','member')),
  expires_at timestamptz NOT NULL,
  accepted_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Additive upgrades for the already-deployed live-shape invitation table.
ALTER TABLE ego_private.workspace_invitations
  ADD COLUMN IF NOT EXISTS workspace_id uuid,
  ADD COLUMN IF NOT EXISTS accepted_user_id uuid,
  ADD COLUMN IF NOT EXISTS revoked_at timestamptz;

DO $constraints$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid='ego_private.workspace_invitations'::regclass
      AND conname='workspace_invitations_workspace_id_fkey'
  ) THEN
    ALTER TABLE ego_private.workspace_invitations
      ADD CONSTRAINT workspace_invitations_workspace_id_fkey
      FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id) ON DELETE CASCADE;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid='ego_private.workspace_invitations'::regclass
      AND conname='workspace_invitations_accepted_user_id_fkey'
  ) THEN
    ALTER TABLE ego_private.workspace_invitations
      ADD CONSTRAINT workspace_invitations_accepted_user_id_fkey
      FOREIGN KEY (accepted_user_id) REFERENCES auth.users(id)
      ON DELETE SET NULL DEFERRABLE INITIALLY DEFERRED;
  END IF;
END
$constraints$;

-- The BEFORE INSERT Auth guard binds accepted_user_id before auth.users contains
-- the new row. Defer this FK until the same Auth transaction has inserted it.
ALTER TABLE ego_private.workspace_invitations
  ALTER CONSTRAINT workspace_invitations_accepted_user_id_fkey
  DEFERRABLE INITIALLY DEFERRED;

CREATE UNIQUE INDEX IF NOT EXISTS workspace_invitations_one_pending_email
  ON ego_private.workspace_invitations (lower(email))
  WHERE accepted_at IS NULL;
CREATE UNIQUE INDEX IF NOT EXISTS workspace_invitations_accepted_user_uidx
  ON ego_private.workspace_invitations (accepted_user_id)
  WHERE accepted_user_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS workspace_invitations_workspace_lifecycle_idx
  ON ego_private.workspace_invitations (workspace_id,accepted_at,expires_at);

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workspaces ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workspace_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE ego_private.workspace_invitations ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE ego_private.workspace_invitations FROM PUBLIC, anon, authenticated;
GRANT SELECT ON TABLE public.workspaces, public.workspace_members TO authenticated;
GRANT SELECT ON TABLE public.profiles TO authenticated;
GRANT UPDATE (display_name,updated_at) ON TABLE public.profiles TO authenticated;
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER
  ON TABLE public.workspaces, public.workspace_members, public.profiles
  FROM PUBLIC, anon, authenticated;

DROP POLICY IF EXISTS profiles_self_select ON public.profiles;
CREATE POLICY profiles_self_select ON public.profiles
  FOR SELECT TO authenticated
  USING (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS profiles_self_update ON public.profiles;
CREATE POLICY profiles_self_update ON public.profiles
  FOR UPDATE TO authenticated
  USING (id = (SELECT auth.uid()))
  WITH CHECK (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS workspace_members_self_select ON public.workspace_members;
CREATE POLICY workspace_members_self_select ON public.workspace_members
  FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS workspaces_member_select ON public.workspaces;
CREATE POLICY workspaces_member_select ON public.workspaces
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM public.workspace_members AS member_row
      WHERE member_row.workspace_id = workspaces.id
        AND member_row.user_id = (SELECT auth.uid())
        AND member_row.status = 'active'
    )
  );

-- Backfill profiles only; do not guess or reassign any historical invitation.
INSERT INTO public.profiles (id,display_name)
SELECT u.id, COALESCE(u.raw_user_meta_data->>'name',split_part(COALESCE(u.email,''),'@',1))
FROM auth.users AS u
ON CONFLICT (id) DO NOTHING;

-- Preserve an existing Owner workspace. Create a Personal workspace only if the
-- canonical Owner has no active Owner membership at all.
WITH canonical_owner AS (
  SELECT owner_id
  FROM ego_authz.owner_identity
  WHERE singleton IS TRUE
),
created_workspace AS (
  INSERT INTO public.workspaces (name,workspace_type,created_by)
  SELECT 'EGO Personal Workspace','personal',owner.owner_id
  FROM canonical_owner AS owner
  WHERE NOT EXISTS (
    SELECT 1
    FROM public.workspace_members AS membership
    WHERE membership.user_id=owner.owner_id
      AND membership.role='owner'
      AND membership.status='active'
  )
  RETURNING id,created_by
)
INSERT INTO public.workspace_members (workspace_id,user_id,role,status)
SELECT id,created_by,'owner','active'
FROM created_workspace
ON CONFLICT (workspace_id,user_id) DO NOTHING;

CREATE OR REPLACE FUNCTION public.ego_single_owner_guard()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_owner_id uuid;
  v_invitation_id uuid;
  v_workspace_id uuid;
  v_role text;
BEGIN
  SELECT identity.owner_id INTO v_owner_id
  FROM ego_authz.owner_identity AS identity
  WHERE identity.singleton IS TRUE;

  IF v_owner_id IS NULL THEN
    RAISE EXCEPTION 'EGO: identitas Owner utama belum dikonfigurasi.'
      USING ERRCODE='42501';
  END IF;

  -- The canonical Owner already exists in the Auth table. This branch preserves
  -- the Owner's identity if an administrative recovery flow replays that ID.
  IF NEW.id = v_owner_id THEN
    RETURN NEW;
  END IF;

  SELECT invitation.id, invitation.workspace_id, invitation.role
    INTO v_invitation_id, v_workspace_id, v_role
  FROM ego_private.workspace_invitations AS invitation
  JOIN public.workspaces AS workspace
    ON workspace.id=invitation.workspace_id
   AND workspace.created_by=v_owner_id
  JOIN public.workspace_members AS owner_membership
    ON owner_membership.workspace_id=workspace.id
   AND owner_membership.user_id=v_owner_id
   AND owner_membership.role='owner'
   AND owner_membership.status='active'
  WHERE lower(trim(invitation.email))=lower(trim(NEW.email))
    AND invitation.invited_by=v_owner_id
    AND invitation.workspace_id IS NOT NULL
    AND invitation.accepted_at IS NULL
    AND invitation.accepted_user_id IS NULL
    AND invitation.revoked_at IS NULL
    AND invitation.expires_at > now()
    AND invitation.role IN ('finance','viewer','member')
  FOR UPDATE OF invitation;

  IF v_invitation_id IS NULL OR v_workspace_id IS NULL THEN
    RAISE EXCEPTION 'EGO: akun baru hanya dapat dibuat melalui undangan Owner terikat workspace yang masih berlaku.'
      USING ERRCODE='42501';
  END IF;

  UPDATE ego_private.workspace_invitations
     SET accepted_at=now(),
         accepted_user_id=NEW.id
   WHERE id=v_invitation_id
     AND accepted_at IS NULL
     AND accepted_user_id IS NULL
     AND revoked_at IS NULL;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'EGO: undangan sudah digunakan, dicabut, atau kedaluwarsa.'
      USING ERRCODE='42501';
  END IF;

  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION ego_private.handle_new_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_owner_id uuid;
  v_workspace_id uuid;
  v_invited_role text;
BEGIN
  SELECT identity.owner_id INTO v_owner_id
  FROM ego_authz.owner_identity AS identity
  WHERE identity.singleton IS TRUE;

  INSERT INTO public.profiles (id,display_name)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'name',split_part(COALESCE(NEW.email,''),'@',1))
  )
  ON CONFLICT (id) DO NOTHING;

  IF NEW.id = v_owner_id THEN
    IF NOT EXISTS (
      SELECT 1 FROM public.workspace_members
      WHERE user_id=NEW.id AND role='owner' AND status='active'
    ) THEN
      INSERT INTO public.workspaces (name,workspace_type,created_by)
      VALUES (
        COALESCE(NEW.raw_user_meta_data->>'name',split_part(COALESCE(NEW.email,''),'@',1)) || ' Personal',
        'personal',
        NEW.id
      )
      RETURNING id INTO v_workspace_id;

      INSERT INTO public.workspace_members (workspace_id,user_id,role,status)
      VALUES (v_workspace_id,NEW.id,'owner','active');
    END IF;
    RETURN NEW;
  END IF;

  SELECT invitation.workspace_id,invitation.role
    INTO v_workspace_id,v_invited_role
  FROM ego_private.workspace_invitations AS invitation
  WHERE invitation.accepted_user_id=NEW.id
    AND invitation.accepted_at IS NOT NULL
    AND invitation.revoked_at IS NULL;

  IF v_workspace_id IS NULL OR v_invited_role IS NULL THEN
    RAISE EXCEPTION 'EGO: undangan workspace tidak ditemukan untuk akun Auth ini.'
      USING ERRCODE='42501';
  END IF;

  INSERT INTO public.workspace_members (workspace_id,user_id,role,status)
  VALUES (
    v_workspace_id,
    NEW.id,
    v_invited_role,
    CASE WHEN NEW.email_confirmed_at IS NULL THEN 'invited' ELSE 'active' END
  );

  -- Invited users never receive a new Personal workspace or Owner membership.
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION ego_private.activate_invited_workspace_member()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF OLD.email_confirmed_at IS NULL AND NEW.email_confirmed_at IS NOT NULL THEN
    UPDATE public.workspace_members AS membership
       SET status='active'
     WHERE membership.user_id=NEW.id
       AND membership.status='invited'
       AND EXISTS (
         SELECT 1
         FROM ego_private.workspace_invitations AS invitation
         WHERE invitation.accepted_user_id=NEW.id
           AND invitation.revoked_at IS NULL
       );
  END IF;
  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION public.ego_single_owner_guard() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION ego_private.handle_new_auth_user() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION ego_private.activate_invited_workspace_member() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_ego_single_owner_guard ON auth.users;
CREATE TRIGGER trg_ego_single_owner_guard
  BEFORE INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.ego_single_owner_guard();

DROP TRIGGER IF EXISTS ego_handle_new_auth_user ON auth.users;
CREATE TRIGGER ego_handle_new_auth_user
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION ego_private.handle_new_auth_user();

DROP TRIGGER IF EXISTS ego_activate_invited_workspace_member ON auth.users;
CREATE TRIGGER ego_activate_invited_workspace_member
  AFTER UPDATE OF email_confirmed_at ON auth.users
  FOR EACH ROW EXECUTE FUNCTION ego_private.activate_invited_workspace_member();

CREATE OR REPLACE FUNCTION public.owner_create_organization_workspace(p_name text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_owner_id uuid := auth.uid();
  v_workspace_id uuid;
BEGIN
  IF v_owner_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM ego_authz.owner_identity AS identity
    WHERE identity.singleton IS TRUE AND identity.owner_id=v_owner_id
  ) THEN
    RAISE EXCEPTION 'Hanya Owner utama yang dapat membuat workspace organisasi.'
      USING ERRCODE='42501';
  END IF;
  IF p_name IS NULL OR length(trim(p_name)) < 2 OR length(trim(p_name)) > 80 THEN
    RAISE EXCEPTION 'Nama workspace harus 2-80 karakter.'
      USING ERRCODE='22023';
  END IF;

  INSERT INTO public.workspaces (name,workspace_type,created_by)
  VALUES (trim(p_name),'organization',v_owner_id)
  RETURNING id INTO v_workspace_id;

  INSERT INTO public.workspace_members (workspace_id,user_id,role,status)
  VALUES (v_workspace_id,v_owner_id,'owner','active');

  RETURN v_workspace_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.owner_create_workspace_invitation(
  p_workspace_id uuid,
  p_email text,
  p_role text,
  p_expires_at timestamptz
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_owner_id uuid := auth.uid();
  v_email text := lower(trim(COALESCE(p_email,'')));
  v_invitation_id uuid;
BEGIN
  IF v_owner_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM ego_authz.owner_identity AS identity
    WHERE identity.singleton IS TRUE AND identity.owner_id=v_owner_id
  ) THEN
    RAISE EXCEPTION 'Hanya Owner utama yang dapat mengundang anggota.'
      USING ERRCODE='42501';
  END IF;
  IF v_email !~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'
     OR length(v_email) > 254 THEN
    RAISE EXCEPTION 'Alamat email undangan tidak valid.'
      USING ERRCODE='22023';
  END IF;
  IF p_role IS NULL OR p_role NOT IN ('finance','viewer','member') THEN
    RAISE EXCEPTION 'Peran undangan hanya finance, viewer, atau member.'
      USING ERRCODE='22023';
  END IF;
  IF p_expires_at IS NULL OR p_expires_at <= now() OR p_expires_at > now()+interval '2 days' THEN
    RAISE EXCEPTION 'Masa berlaku undangan harus maksimal dua hari.'
      USING ERRCODE='22023';
  END IF;
  IF EXISTS (SELECT 1 FROM auth.users AS auth_user WHERE lower(auth_user.email)=v_email) THEN
    RAISE EXCEPTION 'Email sudah memiliki akun. Undangan email baru tidak dapat digunakan.'
      USING ERRCODE='23505';
  END IF;
  IF NOT EXISTS (
    SELECT 1
    FROM public.workspaces AS workspace
    JOIN public.workspace_members AS membership
      ON membership.workspace_id=workspace.id
     AND membership.user_id=v_owner_id
     AND membership.role='owner'
     AND membership.status='active'
    WHERE workspace.id=p_workspace_id
      AND workspace.created_by=v_owner_id
  ) THEN
    RAISE EXCEPTION 'Workspace tujuan bukan workspace yang dikelola Owner.'
      USING ERRCODE='42501';
  END IF;

  -- Expired pending rows are retired before a fresh invitation for the same email.
  UPDATE ego_private.workspace_invitations
     SET accepted_at=COALESCE(accepted_at,now()),
         revoked_at=COALESCE(revoked_at,now())
   WHERE lower(trim(email))=v_email
     AND accepted_at IS NULL
     AND expires_at <= now()
     AND revoked_at IS NULL;

  INSERT INTO ego_private.workspace_invitations
    (email,invited_by,role,expires_at,workspace_id)
  VALUES (v_email,v_owner_id,p_role,p_expires_at,p_workspace_id)
  RETURNING id INTO v_invitation_id;

  RETURN v_invitation_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.owner_revoke_workspace_invitation(p_invitation_id uuid)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_owner_id uuid := auth.uid();
  v_user_id uuid;
  v_workspace_id uuid;
BEGIN
  IF v_owner_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM ego_authz.owner_identity AS identity
    WHERE identity.singleton IS TRUE AND identity.owner_id=v_owner_id
  ) THEN
    RAISE EXCEPTION 'Hanya Owner utama yang dapat mencabut undangan.'
      USING ERRCODE='42501';
  END IF;

  SELECT invitation.accepted_user_id,invitation.workspace_id
    INTO v_user_id,v_workspace_id
  FROM ego_private.workspace_invitations AS invitation
  JOIN public.workspaces AS workspace
    ON workspace.id=invitation.workspace_id
   AND workspace.created_by=v_owner_id
  WHERE invitation.id=p_invitation_id
    AND invitation.invited_by=v_owner_id
    AND invitation.revoked_at IS NULL
  FOR UPDATE OF invitation;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Undangan tidak ditemukan atau sudah dicabut.'
      USING ERRCODE='P0002';
  END IF;

  IF v_user_id IS NOT NULL
     AND EXISTS (
       SELECT 1 FROM auth.users AS auth_user
       WHERE auth_user.id=v_user_id AND auth_user.email_confirmed_at IS NOT NULL
     )
     AND NOT EXISTS (
       SELECT 1 FROM public.workspace_members AS membership
       WHERE membership.workspace_id=v_workspace_id
         AND membership.user_id=v_user_id
         AND membership.status='invited'
     ) THEN
    RAISE EXCEPTION 'Akun sudah aktif atau telah dikeluarkan dari workspace; kelola keanggotaan secara terpisah.'
      USING ERRCODE='42501';
  END IF;

  UPDATE ego_private.workspace_invitations
     SET accepted_at=COALESCE(accepted_at,now()),
         revoked_at=now()
   WHERE id=p_invitation_id
     AND revoked_at IS NULL;

  RETURN v_user_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.owner_list_workspace_members(p_workspace_id uuid)
RETURNS TABLE(user_id uuid,display_name text,role text,status text,joined_at timestamptz)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE v_owner_id uuid := auth.uid();
BEGIN
  IF v_owner_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM ego_authz.owner_identity AS identity
    WHERE identity.singleton IS TRUE AND identity.owner_id=v_owner_id
  ) THEN
    RAISE EXCEPTION 'Hanya Owner utama yang dapat melihat daftar anggota.'
      USING ERRCODE='42501';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.workspaces AS workspace
    WHERE workspace.id=p_workspace_id AND workspace.created_by=v_owner_id
  ) THEN
    RAISE EXCEPTION 'Workspace bukan milik Owner.'
      USING ERRCODE='42501';
  END IF;

  RETURN QUERY
  SELECT membership.user_id,COALESCE(profile.display_name,'Anggota'),
         membership.role,membership.status,membership.joined_at
  FROM public.workspace_members AS membership
  LEFT JOIN public.profiles AS profile ON profile.id=membership.user_id
  WHERE membership.workspace_id=p_workspace_id
  ORDER BY CASE membership.role WHEN 'owner' THEN 0 ELSE 1 END,
           membership.joined_at ASC;
END;
$function$;

CREATE OR REPLACE FUNCTION public.owner_list_workspace_invitations(p_workspace_id uuid)
RETURNS TABLE(
  id uuid,email text,role text,workspace_id uuid,accepted_user_id uuid,
  expires_at timestamptz,accepted_at timestamptz,revoked_at timestamptz,created_at timestamptz
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE v_owner_id uuid := auth.uid();
BEGIN
  IF v_owner_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM ego_authz.owner_identity AS identity
    WHERE identity.singleton IS TRUE AND identity.owner_id=v_owner_id
  ) THEN
    RAISE EXCEPTION 'Hanya Owner utama yang dapat melihat undangan.'
      USING ERRCODE='42501';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.workspaces AS workspace
    WHERE workspace.id=p_workspace_id AND workspace.created_by=v_owner_id
  ) THEN
    RAISE EXCEPTION 'Workspace bukan milik Owner.'
      USING ERRCODE='42501';
  END IF;

  RETURN QUERY
  SELECT invitation.id,invitation.email,invitation.role,invitation.workspace_id,
         invitation.accepted_user_id,invitation.expires_at,invitation.accepted_at,
         invitation.revoked_at,invitation.created_at
  FROM ego_private.workspace_invitations AS invitation
  WHERE invitation.workspace_id=p_workspace_id
    AND invitation.invited_by=v_owner_id
  ORDER BY invitation.created_at DESC;
END;
$function$;

CREATE OR REPLACE FUNCTION public.owner_remove_workspace_member(
  p_workspace_id uuid,
  p_user_id uuid
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE v_owner_id uuid := auth.uid();
BEGIN
  IF v_owner_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM ego_authz.owner_identity AS identity
    WHERE identity.singleton IS TRUE AND identity.owner_id=v_owner_id
  ) THEN
    RAISE EXCEPTION 'Hanya Owner utama yang dapat mengelola keanggotaan.'
      USING ERRCODE='42501';
  END IF;
  IF p_user_id=v_owner_id THEN
    RAISE EXCEPTION 'Owner utama tidak dapat menghapus keanggotaannya sendiri.'
      USING ERRCODE='42501';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.workspaces AS workspace
    WHERE workspace.id=p_workspace_id AND workspace.created_by=v_owner_id
  ) THEN
    RAISE EXCEPTION 'Workspace bukan milik Owner.'
      USING ERRCODE='42501';
  END IF;

  DELETE FROM public.workspace_members AS membership
  WHERE membership.workspace_id=p_workspace_id
    AND membership.user_id=p_user_id
    AND membership.role <> 'owner';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Keanggotaan tidak ditemukan atau tidak dapat dicabut.'
      USING ERRCODE='P0002';
  END IF;
END;
$function$;

REVOKE ALL ON FUNCTION public.owner_create_organization_workspace(text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.owner_create_workspace_invitation(uuid,text,text,timestamptz) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.owner_revoke_workspace_invitation(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.owner_list_workspace_members(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.owner_list_workspace_invitations(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.owner_remove_workspace_member(uuid,uuid) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.owner_create_organization_workspace(text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.owner_create_workspace_invitation(uuid,text,text,timestamptz) TO authenticated;
GRANT EXECUTE ON FUNCTION public.owner_revoke_workspace_invitation(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.owner_list_workspace_members(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.owner_list_workspace_invitations(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.owner_remove_workspace_member(uuid,uuid) TO authenticated;

COMMIT;
