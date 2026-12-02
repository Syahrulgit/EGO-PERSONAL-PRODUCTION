-- Read-only metadata and aggregate row count snapshot (zero PII / zero financial values).
-- Targets schemas: public, ego_authz.
WITH
tables_cte AS (
  SELECT
    n.nspname AS schema,
    c.relname AS "table",
    a.attname AS "column",
    pg_catalog.format_type(a.atttypid, a.atttypmod) AS data_type,
    a.attnotnull AS not_null
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  JOIN pg_catalog.pg_attribute a ON a.attrelid = c.oid
  WHERE n.nspname IN ('public', 'ego_authz')
    AND c.relkind IN ('r', 'p')
    AND a.attnum > 0
    AND NOT a.attisdropped
  ORDER BY 1, 2, a.attnum
),
views_cte AS (
  SELECT
    n.nspname AS schema,
    c.relname AS view
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname IN ('public', 'ego_authz')
    AND c.relkind IN ('v', 'm')
  ORDER BY 1, 2
),
constraints_cte AS (
  SELECT
    n.nspname AS schema,
    c.relname AS "table",
    con.conname AS name,
    con.contype::text AS type,
    con.convalidated AS validated
  FROM pg_catalog.pg_constraint con
  JOIN pg_catalog.pg_class c ON c.oid = con.conrelid
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname IN ('public', 'ego_authz')
    AND con.contype IN ('p', 'f', 'c', 'u')
  ORDER BY 1, 2, 3
),
functions_cte AS (
  SELECT
    n.nspname AS schema,
    p.proname AS name,
    pg_catalog.pg_get_function_identity_arguments(p.oid) AS args,
    p.prosecdef AS security_definer
  FROM pg_catalog.pg_proc p
  JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname IN ('public', 'ego_authz')
    AND p.prokind IN ('f', 'p')
  ORDER BY 1, 2, 3
),
rls_tables_cte AS (
  SELECT
    n.nspname AS schema,
    c.relname AS "table",
    c.relrowsecurity AS rls_enabled,
    c.relforcerowsecurity AS rls_forced
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname IN ('public', 'ego_authz')
    AND c.relkind IN ('r', 'p')
  ORDER BY 1, 2
),
rls_policies_cte AS (
  SELECT
    schemaname AS schema,
    tablename AS "table",
    policyname AS policy,
    cmd,
    permissive,
    array_to_string(roles, ',') AS roles
  FROM pg_catalog.pg_policies
  WHERE schemaname IN ('public', 'ego_authz')
  ORDER BY 1, 2, 3
),
triggers_cte AS (
  SELECT
    n.nspname AS schema,
    c.relname AS "table",
    t.tgname AS trigger,
    t.tgenabled::text AS enabled
  FROM pg_catalog.pg_trigger t
  JOIN pg_catalog.pg_class c ON c.oid = t.tgrelid
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname IN ('public', 'ego_authz')
    AND NOT t.tgisinternal
  ORDER BY 1, 2, 3
),
row_counts_cte AS (
  SELECT
    n.nspname AS schema,
    c.relname AS "table",
    (pg_catalog.xpath(
      '/row/cnt/text()',
      pg_catalog.query_to_xml(
        pg_catalog.format('SELECT count(*) AS cnt FROM %I.%I', n.nspname, c.relname),
        false,
        true,
        ''
      )
    ))[1]::text::bigint AS row_count
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname IN ('public', 'ego_authz')
    AND c.relkind IN ('r', 'p')
  ORDER BY 1, 2
)
SELECT pg_catalog.jsonb_pretty(
  pg_catalog.jsonb_build_object(
    'generatedAt', pg_catalog.now(),
    'serverVersion', pg_catalog.current_setting('server_version'),
    'tables', COALESCE((SELECT pg_catalog.jsonb_agg(row_to_json(tables_cte)) FROM tables_cte), '[]'::jsonb),
    'views', COALESCE((SELECT pg_catalog.jsonb_agg(row_to_json(views_cte)) FROM views_cte), '[]'::jsonb),
    'constraints', COALESCE((SELECT pg_catalog.jsonb_agg(row_to_json(constraints_cte)) FROM constraints_cte), '[]'::jsonb),
    'functions', COALESCE((SELECT pg_catalog.jsonb_agg(row_to_json(functions_cte)) FROM functions_cte), '[]'::jsonb),
    'rlsTables', COALESCE((SELECT pg_catalog.jsonb_agg(row_to_json(rls_tables_cte)) FROM rls_tables_cte), '[]'::jsonb),
    'rlsPolicies', COALESCE((SELECT pg_catalog.jsonb_agg(row_to_json(rls_policies_cte)) FROM rls_policies_cte), '[]'::jsonb),
    'triggers', COALESCE((SELECT pg_catalog.jsonb_agg(row_to_json(triggers_cte)) FROM triggers_cte), '[]'::jsonb),
    'rowCounts', COALESCE((SELECT pg_catalog.jsonb_agg(row_to_json(row_counts_cte)) FROM row_counts_cte), '[]'::jsonb)
  )
);
