#!/usr/bin/env bash
set -euo pipefail
set +x

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

ENC_PATH="${1:-${EGO_BACKUP_ARCHIVE_PATH:-}}"
TARGET_DB_URL="${VERIFY_DB_URL:-postgresql://ego_verify:ego_verify_only@127.0.0.1:5432/ego_restore_verify}"

if [[ -z "${ENC_PATH}" || ! -f "${ENC_PATH}" ]]; then
  echo "ERROR: File arsip terenkripsi tidak ditemukan." >&2
  exit 1
fi
if [[ -z "${EGO_BACKUP_PASSPHRASE:-}" ]]; then
  echo "ERROR: EGO_BACKUP_PASSPHRASE wajib tersedia untuk uji dekripsi dan restore." >&2
  exit 1
fi

VERIFY_WORK="${RUNNER_TEMP:-/tmp}/ego_verify_restore_$$"
rm -rf "${VERIFY_WORK}"
mkdir -p "${VERIFY_WORK}/extracted"
chmod 700 "${VERIFY_WORK}" "${VERIFY_WORK}/extracted"

cleanup() {
  rm -rf "${VERIFY_WORK}"
}
trap cleanup EXIT

echo "INFO: Menguji dekripsi AES-256-GCM (AEAD) dan verifikasi tag autentikasi..."
node "${SCRIPT_DIR}/aead-crypto.mjs" decrypt "${ENC_PATH}" "${VERIFY_WORK}/bundle.tar.gz"
tar -C "${VERIFY_WORK}/extracted" -xzf "${VERIFY_WORK}/bundle.tar.gz"
rm -f "${VERIFY_WORK}/bundle.tar.gz"

(
  cd "${VERIFY_WORK}/extracted"
  sha256sum -c SHA256SUMS.txt
)

# Pastikan seluruh SQL pada container uji memakai koneksi lokal terisolasi (bukan produksi)
if [[ "${TARGET_DB_URL}" == *"supabase.co"* || "${TARGET_DB_URL}" == *"pooler.supabase.com"* ]]; then
  echo "ERROR: verify-restore.sh DILARANG diarahkan ke endpoint Supabase produksi!" >&2
  exit 1
fi

echo "INFO: Menyiapkan bootstrap role & auth stub terisolasi di PostgreSQL 17 lokal..."
psql "${TARGET_DB_URL}" -X -v ON_ERROR_STOP=1 <<'SQL'
CREATE SCHEMA IF NOT EXISTS extensions;
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;
CREATE SCHEMA IF NOT EXISTS auth;

DO $$
DECLARE
  r text;
BEGIN
  FOREACH r IN ARRAY ARRAY[
    'anon','authenticated','service_role','authenticator',
    'supabase_admin','supabase_auth_admin','supabase_storage_admin',
    'dashboard_user','postgres'
  ] LOOP
    IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = r) THEN
      EXECUTE format('CREATE ROLE %I NOLOGIN', r);
    END IF;
  END LOOP;
END $$;

GRANT anon, authenticated, service_role TO authenticator;

CREATE TABLE IF NOT EXISTS auth.users (
  id uuid PRIMARY KEY
);

CREATE OR REPLACE FUNCTION auth.uid()
RETURNS uuid
LANGUAGE sql
STABLE
AS $$
  SELECT COALESCE(
    NULLIF(pg_catalog.current_setting('request.jwt.claim.sub', true), '')::uuid,
    (NULLIF(pg_catalog.current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub')::uuid
  );
$$;

CREATE OR REPLACE FUNCTION auth.role()
RETURNS text
LANGUAGE sql
STABLE
AS $$
  SELECT COALESCE(
    NULLIF(pg_catalog.current_setting('request.jwt.claim.role', true), ''),
    'authenticated'
  );
$$;

CREATE OR REPLACE FUNCTION auth.jwt()
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
  SELECT COALESCE(
    NULLIF(pg_catalog.current_setting('request.jwt.claims', true), '')::jsonb,
    '{}'::jsonb
  );
$$;

GRANT USAGE ON SCHEMA auth TO anon, authenticated, service_role;
GRANT USAGE ON SCHEMA extensions TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION auth.uid(), auth.role(), auth.jwt() TO anon, authenticated, service_role;
SQL

echo "INFO: Mengekstrak UUID owner_id dari data terdekripsi untuk stub auth.users lokal (tanpa log)..."
node -e '
const fs = require("node:fs");
const sql = fs.readFileSync(process.argv[1], "utf8");
const uuids = new Set();
const lines = sql.split(/\r?\n/);
let ownerColIdx = -1;
for (const line of lines) {
  const copyMatch = line.match(/^COPY\s+\S+\s+\(([^)]+)\)\s+FROM\s+stdin;/i);
  if (copyMatch) {
    const cols = copyMatch[1].split(",").map((c) => c.trim().replace(/^"|"$/g, ""));
    ownerColIdx = cols.indexOf("owner_id");
    continue;
  }
  if (line === "\\.") {
    ownerColIdx = -1;
    continue;
  }
  if (ownerColIdx >= 0 && line.trim() !== "") {
    const parts = line.split("\t");
    const val = (parts[ownerColIdx] || "").trim();
    if (/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(val)) {
      uuids.add(val);
    }
  }
}
const out = [...uuids].map((id) => `INSERT INTO auth.users (id) VALUES ('\''${id}'\''::uuid) ON CONFLICT (id) DO NOTHING;`).join("\n");
fs.writeFileSync(process.argv[2], out + "\n", { mode: 0o600 });
' "${VERIFY_WORK}/extracted/03_data_public_and_authz.sql" "${VERIFY_WORK}/seed_auth_users.sql"

if [[ -s "${VERIFY_WORK}/seed_auth_users.sql" ]]; then
  psql "${TARGET_DB_URL}" -X -q -v ON_ERROR_STOP=1 -f "${VERIFY_WORK}/seed_auth_users.sql" >/dev/null
fi

echo "INFO: Menjalankan restore custom roles, schema, data, dan riwayat migrasi ke PostgreSQL 17 lokal..."
if [[ -s "${VERIFY_WORK}/extracted/01_roles_custom.sql" ]]; then
  psql "${TARGET_DB_URL}" -X -v ON_ERROR_STOP=1 -f "${VERIFY_WORK}/extracted/01_roles_custom.sql"
fi

psql "${TARGET_DB_URL}" -X -v ON_ERROR_STOP=1 -f "${VERIFY_WORK}/extracted/02_schema_public_and_authz.sql"
psql "${TARGET_DB_URL}" -X -v ON_ERROR_STOP=1 -f "${VERIFY_WORK}/extracted/03_data_public_and_authz.sql"

if [[ -s "${VERIFY_WORK}/extracted/04_supabase_migrations.sql" ]]; then
  psql "${TARGET_DB_URL}" -X -v ON_ERROR_STOP=1 -f "${VERIFY_WORK}/extracted/04_supabase_migrations.sql"
fi

echo "INFO: Mengumpulkan manifest hasil restore dan membandingkan 6 aspek integritas..."
psql "${TARGET_DB_URL}" -X -t -A -v ON_ERROR_STOP=1 -f "${SCRIPT_DIR}/collect-manifest.sql" > "${VERIFY_WORK}/restored_manifest.json"
node "${SCRIPT_DIR}/compare-manifests.mjs" "${VERIFY_WORK}/extracted/05_manifest.json" "${VERIFY_WORK}/restored_manifest.json"

echo "RESTORE_VERIFY_ALL_6_CHECKS=PASS"
