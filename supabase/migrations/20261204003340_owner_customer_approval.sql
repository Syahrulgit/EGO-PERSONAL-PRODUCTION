-- Owner-mediated customer approval for EGO Personal AI.
-- New signups are pending until the canonical Owner approves them.
-- Financial table RLS enforces approval independently of the UI.

CREATE TABLE IF NOT EXISTS ego_authz.customer_approvals (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  status text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'approved', 'rejected')),
  decided_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  decided_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT customer_approval_decision_consistency CHECK (
    (status = 'pending' AND decided_by IS NULL AND decided_at IS NULL)
    OR (status IN ('approved', 'rejected') AND decided_by IS NOT NULL AND decided_at IS NOT NULL)
  )
);

ALTER TABLE ego_authz.customer_approvals ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE ego_authz.customer_approvals FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION ego_authz.is_customer_approved()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT auth.uid() IS NOT NULL
     AND (
       ego_authz.is_canonical_owner()
       OR EXISTS (
         SELECT 1
         FROM ego_authz.customer_approvals AS approval
         WHERE approval.user_id = auth.uid()
           AND approval.status = 'approved'
       )
     );
$function$;

CREATE OR REPLACE FUNCTION ego_authz.can_access_financial_data()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT ego_authz.is_customer_approved();
$function$;

GRANT USAGE ON SCHEMA ego_authz TO authenticated;
GRANT EXECUTE ON FUNCTION ego_authz.is_customer_approved() TO authenticated;
GRANT EXECUTE ON FUNCTION ego_authz.can_access_financial_data() TO authenticated;

CREATE OR REPLACE FUNCTION public.get_my_customer_approval_status()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT CASE
    WHEN auth.uid() IS NULL THEN NULL
    WHEN ego_authz.is_canonical_owner() THEN 'approved'
    ELSE COALESCE(
      (SELECT approval.status
       FROM ego_authz.customer_approvals AS approval
       WHERE approval.user_id = auth.uid()),
      'pending'
    )
  END;
$function$;

CREATE OR REPLACE FUNCTION public.owner_list_customers()
RETURNS TABLE (
  user_id uuid,
  email text,
  full_name text,
  registered_at timestamptz,
  approval_status text,
  decided_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
  IF NOT ego_authz.is_canonical_owner() THEN
    RAISE EXCEPTION 'Hanya Owner EGO yang dapat melihat daftar pelanggan.'
      USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT
    auth_user.id,
    auth_user.email::text,
    COALESCE(
      auth_user.raw_user_meta_data ->> 'full_name',
      auth_user.raw_user_meta_data ->> 'name',
      profile.display_name,
      split_part(auth_user.email, '@', 1)
    )::text,
    auth_user.created_at,
    approval.status,
    approval.decided_at
  FROM auth.users AS auth_user
  JOIN ego_authz.customer_approvals AS approval
    ON approval.user_id = auth_user.id
  LEFT JOIN public.profiles AS profile
    ON profile.id = auth_user.id
  WHERE NOT EXISTS (
    SELECT 1
    FROM ego_authz.owner_identity AS owner_identity
    WHERE owner_identity.singleton IS TRUE
      AND owner_identity.owner_id = auth_user.id
  )
  ORDER BY
    CASE approval.status WHEN 'pending' THEN 0 WHEN 'approved' THEN 1 ELSE 2 END,
    auth_user.created_at DESC;
END;
$function$;

CREATE OR REPLACE FUNCTION public.owner_set_customer_approval(
  p_customer_id uuid,
  p_status text
)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_owner_id uuid := auth.uid();
BEGIN
  IF v_owner_id IS NULL OR NOT ego_authz.is_canonical_owner() THEN
    RAISE EXCEPTION 'Hanya Owner EGO yang dapat mengubah persetujuan pelanggan.'
      USING ERRCODE = '42501';
  END IF;

  IF p_status NOT IN ('approved', 'rejected') THEN
    RAISE EXCEPTION 'Status persetujuan tidak valid.'
      USING ERRCODE = '22023';
  END IF;

  IF p_customer_id = v_owner_id OR EXISTS (
    SELECT 1
    FROM ego_authz.owner_identity AS owner_identity
    WHERE owner_identity.singleton IS TRUE
      AND owner_identity.owner_id = p_customer_id
  ) THEN
    RAISE EXCEPTION 'Identitas Owner tidak dapat diubah melalui persetujuan pelanggan.'
      USING ERRCODE = '42501';
  END IF;

  UPDATE ego_authz.customer_approvals
  SET status = p_status,
      decided_by = v_owner_id,
      decided_at = now(),
      updated_at = now()
  WHERE user_id = p_customer_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Pelanggan tidak ditemukan.'
      USING ERRCODE = 'P0002';
  END IF;

  UPDATE public.workspace_members
  SET status = CASE WHEN p_status = 'approved' THEN 'active' ELSE 'suspended' END
  WHERE user_id = p_customer_id
    AND role = 'owner';

  RETURN p_status;
END;
$function$;

REVOKE ALL ON FUNCTION public.get_my_customer_approval_status() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.owner_list_customers() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.owner_set_customer_approval(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_customer_approval_status() TO authenticated;
GRANT EXECUTE ON FUNCTION public.owner_list_customers() TO authenticated;
GRANT EXECUTE ON FUNCTION public.owner_set_customer_approval(uuid, text) TO authenticated;

-- Existing accounts are migrated explicitly: the canonical Owner stays active;
-- all customer accounts wait for Owner approval.
INSERT INTO ego_authz.customer_approvals (
  user_id, status, decided_by, decided_at
)
SELECT
  auth_user.id,
  CASE WHEN owner_identity.owner_id IS NOT NULL THEN 'approved' ELSE 'pending' END,
  CASE WHEN owner_identity.owner_id IS NOT NULL THEN owner_identity.owner_id ELSE NULL END,
  CASE WHEN owner_identity.owner_id IS NOT NULL THEN now() ELSE NULL END
FROM auth.users AS auth_user
LEFT JOIN ego_authz.owner_identity AS owner_identity
  ON owner_identity.singleton IS TRUE
 AND owner_identity.owner_id = auth_user.id
ON CONFLICT (user_id) DO UPDATE
SET status = EXCLUDED.status,
    decided_by = EXCLUDED.decided_by,
    decided_at = EXCLUDED.decided_at,
    updated_at = now();

UPDATE public.workspace_members AS membership
SET status = CASE
  WHEN approval.status = 'approved' THEN 'active'
  WHEN approval.status = 'rejected' THEN 'suspended'
  ELSE 'invited'
END
FROM ego_authz.customer_approvals AS approval
WHERE approval.user_id = membership.user_id
  AND membership.role = 'owner';

-- New Auth users get a pending approval record and an invited workspace membership.
CREATE OR REPLACE FUNCTION ego_private.handle_new_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_workspace_id uuid;
  v_is_canonical_owner boolean;
BEGIN
  SELECT EXISTS (
    SELECT 1
    FROM ego_authz.owner_identity AS identity
    WHERE identity.singleton IS TRUE
      AND identity.owner_id = new.id
  ) INTO v_is_canonical_owner;

  INSERT INTO public.profiles (id, display_name)
  VALUES (
    new.id,
    COALESCE(
      new.raw_user_meta_data ->> 'full_name',
      new.raw_user_meta_data ->> 'name',
      split_part(new.email, '@', 1)
    )
  )
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO public.workspaces (name, workspace_type, created_by)
  VALUES (
    COALESCE(
      new.raw_user_meta_data ->> 'full_name',
      new.raw_user_meta_data ->> 'name',
      split_part(new.email, '@', 1)
    ) || ' Personal',
    'personal',
    new.id
  )
  RETURNING id INTO v_workspace_id;

  INSERT INTO public.workspace_members (workspace_id, user_id, role, status)
  VALUES (
    v_workspace_id,
    new.id,
    'owner',
    CASE WHEN v_is_canonical_owner THEN 'active' ELSE 'invited' END
  );

  INSERT INTO ego_authz.customer_approvals (
    user_id, status, decided_by, decided_at
  )
  VALUES (
    new.id,
    CASE WHEN v_is_canonical_owner THEN 'approved' ELSE 'pending' END,
    CASE WHEN v_is_canonical_owner THEN new.id ELSE NULL END,
    CASE WHEN v_is_canonical_owner THEN now() ELSE NULL END
  );

  RETURN new;
END;
$function$;

-- Require Owner approval for every financial-data RLS policy.
DO $block$
DECLARE
  v_table text;
  v_policy text;
BEGIN
  FOR v_table, v_policy IN
    SELECT * FROM (VALUES
      ('accounts', 'ego_accounts_owner_access'),
      ('assets', 'ego_assets_owner_access'),
      ('budget_alert_logs', 'ego_budget_alert_logs_owner_all'),
      ('category_budgets', 'ego_category_budgets_owner_all'),
      ('debt_payment_logs', 'ego_debt_payment_logs_owner_all'),
      ('debts', 'ego_debts_owner_access'),
      ('financial_health_scores', 'ego_financial_health_scores_owner_all'),
      ('financial_reminder_logs', 'ego_financial_reminder_logs_owner_all'),
      ('financial_reminders', 'ego_financial_reminders_owner_all'),
      ('owner_commands', 'ego_commands_owner_access'),
      ('recurring_bills', 'ego_recurring_owner_access'),
      ('savings_goals', 'ego_goals_owner_access'),
      ('transactions', 'ego_transactions_owner_access'),
      ('whatif_scenarios', 'ego_whatif_scenarios_owner_all')
    ) AS policy_map(table_name, policy_name)
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', v_policy, v_table);
    EXECUTE format(
      'CREATE POLICY %I ON public.%I FOR ALL TO authenticated USING (owner_id = (SELECT auth.uid()) AND ego_authz.can_access_financial_data()) WITH CHECK (owner_id = (SELECT auth.uid()) AND ego_authz.can_access_financial_data())',
      v_policy,
      v_table
    );
  END LOOP;
END;
$block$;
