#!/usr/bin/env bash
set -euo pipefail
set +x

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

if [[ -z "${EGO_PERSONAL_READONLY_DB_URL:-}" ]]; then
  echo "ERROR: EGO_PERSONAL_READONLY_DB_URL belum diset." >&2
  exit 1
fi
if [[ -z "${EGO_BACKUP_PASSPHRASE:-}" ]]; then
  echo "ERROR: EGO_BACKUP_PASSPHRASE belum diset." >&2
  exit 1
fi

# Validasi format URI Session Pooler (port 5432, region ap-southeast-1) tanpa mencetak secret
node "${SCRIPT_DIR}/validate-db-url.mjs"

# Catatan keamanan: PGOPTIONS default_transaction_read_only=on hanyalah guardrail
# tingkat sesi (client session guard), BUKAN pengganti hak akses role DB least-privilege.
export PGOPTIONS="-c default_transaction_read_only=on -c statement_timeout=120000 -c lock_timeout=10000"

WORK_BASE="${RUNNER_TEMP:-/tmp}/ego_backup_work"
rm -rf "${WORK_BASE}"
mkdir -p "${WORK_BASE}/payload" "${WORK_BASE}/out" "${WORK_BASE}/verify_decrypt"
chmod 700 "${WORK_BASE}" "${WORK_BASE}/payload" "${WORK_BASE}/out" "${WORK_BASE}/verify_decrypt"

TS="$(date -u +%Y%m%dT%H%M%SZ)"
PAYLOAD_DIR="${WORK_BASE}/payload"
OUT_DIR="${WORK_BASE}/out"

echo "INFO: Mengecek versi pg_dump..."
PG_DUMP_VER="$(pg_dump --version)"
echo "INFO: ${PG_DUMP_VER}"
if [[ ! "${PG_DUMP_VER}" =~ [[:space:]]17\. ]]; then
  echo "ERROR: pg_dump wajib versi 17.x agar kompatibel dengan PostgreSQL 17.12." >&2
  exit 1
fi

echo "INFO: Memeriksa schema yang tersedia secara read-only..."
SCHEMA_ARGS=("--schema=public")
HAS_EGO_AUTHZ="$(psql "${EGO_PERSONAL_READONLY_DB_URL}" -X -t -A -v ON_ERROR_STOP=1 -c "SELECT EXISTS(SELECT 1 FROM pg_catalog.pg_namespace WHERE nspname = 'ego_authz');")"
if [[ "${HAS_EGO_AUTHZ}" == "t" ]]; then
  SCHEMA_ARGS+=("--schema=ego_authz")
fi

HAS_SUPABASE_MIGRATIONS="$(psql "${EGO_PERSONAL_READONLY_DB_URL}" -X -t -A -v ON_ERROR_STOP=1 -c "SELECT EXISTS(SELECT 1 FROM pg_catalog.pg_namespace WHERE nspname = 'supabase_migrations');")"

echo "INFO: Mengekspor definisi custom role (non-system, tanpa hash password)..."
psql "${EGO_PERSONAL_READONLY_DB_URL}" -X -t -A -v ON_ERROR_STOP=1 -c "
  SELECT pg_catalog.format(
    'DO \$\$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = %L) THEN CREATE ROLE %I%s%s%s%s; END IF; END \$\$;',
    r.rolname,
    r.rolname,
    CASE WHEN r.rolcanlogin THEN ' LOGIN' ELSE ' NOLOGIN' END,
    CASE WHEN r.rolinherit THEN ' INHERIT' ELSE ' NOINHERIT' END,
    CASE WHEN r.rolcreatedb THEN ' CREATEDB' ELSE ' NOCREATEDB' END,
    CASE WHEN r.rolcreaterole THEN ' CREATEROLE' ELSE ' NOCREATEROLE' END
  )
  FROM pg_catalog.pg_roles r
  WHERE r.rolname NOT LIKE 'pg\_%'
    AND r.rolname NOT IN (
      'anon','authenticated','service_role','authenticator',
      'supabase_admin','supabase_auth_admin','supabase_storage_admin',
      'supabase_realtime_admin','supabase_replication_admin',
      'supabase_read_only_user','supabase_functions_admin',
      'dashboard_user','pgbouncer','postgres','cli_login_postgres'
    )
  ORDER BY r.rolname;
" > "${PAYLOAD_DIR}/01_roles_custom.sql"

echo "INFO: Mengekspor struktur schema, constraint, fungsi/RPC, trigger, grant, dan RLS..."
pg_dump "${EGO_PERSONAL_READONLY_DB_URL}" \
  "${SCHEMA_ARGS[@]}" \
  --schema-only \
  --no-owner \
  --file="${PAYLOAD_DIR}/02_schema_public_and_authz.sql"

echo "INFO: Mengekspor data tabel aplikasi secara read-only..."
pg_dump "${EGO_PERSONAL_READONLY_DB_URL}" \
  "${SCHEMA_ARGS[@]}" \
  --data-only \
  --no-owner \
  --file="${PAYLOAD_DIR}/03_data_public_and_authz.sql"

if [[ "${HAS_SUPABASE_MIGRATIONS}" == "t" ]]; then
  echo "INFO: Mengekspor riwayat supabase_migrations..."
  pg_dump "${EGO_PERSONAL_READONLY_DB_URL}" \
    --schema=supabase_migrations \
    --no-owner \
    --file="${PAYLOAD_DIR}/04_supabase_migrations.sql"
else
  echo "-- Schema supabase_migrations tidak ditemukan pada target." > "${PAYLOAD_DIR}/04_supabase_migrations.sql"
fi

echo "INFO: Mengumpulkan manifest metadata struktural dan jumlah baris (tanpa data PII)..."
psql "${EGO_PERSONAL_READONLY_DB_URL}" \
  -X -t -A -v ON_ERROR_STOP=1 \
  -f "${SCRIPT_DIR}/collect-manifest.sql" \
  > "${PAYLOAD_DIR}/05_manifest.json"

if [[ ! -s "${PAYLOAD_DIR}/02_schema_public_and_authz.sql" || ! -s "${PAYLOAD_DIR}/05_manifest.json" ]]; then
  echo "ERROR: Berkas schema atau manifest kosong." >&2
  exit 1
fi

(
  cd "${PAYLOAD_DIR}"
  sha256sum \
    01_roles_custom.sql \
    02_schema_public_and_authz.sql \
    03_data_public_and_authz.sql \
    04_supabase_migrations.sql \
    05_manifest.json > SHA256SUMS.txt
  sha256sum -c SHA256SUMS.txt >/dev/null
)

PLAIN_TAR="${WORK_BASE}/ego-personal-backup-${TS}.tar.gz"
ENC_NAME="ego-personal-backup-${TS}.tar.gz.enc"
ENC_PATH="${OUT_DIR}/${ENC_NAME}"

tar -C "${PAYLOAD_DIR}" -czf "${PLAIN_TAR}" \
  01_roles_custom.sql \
  02_schema_public_and_authz.sql \
  03_data_public_and_authz.sql \
  04_supabase_migrations.sql \
  05_manifest.json \
  SHA256SUMS.txt

echo "INFO: Mengenkripsi arsip backup dengan AES-256-GCM (AEAD)..."
node "${SCRIPT_DIR}/aead-crypto.mjs" encrypt "${PLAIN_TAR}" "${ENC_PATH}"
(
  cd "${OUT_DIR}"
  sha256sum "${ENC_NAME}" > "${ENC_NAME}.sha256"
)

# Batas aman ukuran artifact untuk kuota 500 MB GitHub Free (maks 50 MB/arsip)
ENC_BYTES="$(wc -c < "${ENC_PATH}")"
MAX_BYTES=$((50 * 1024 * 1024))
if (( ENC_BYTES > MAX_BYTES )); then
  echo "ERROR: Ukuran arsip terenkripsi (${ENC_BYTES} bytes) melebihi batas aman 50 MB untuk GitHub Free." >&2
  exit 1
fi

# Uji dekripsi AEAD segera sebelum tahap verifikasi/upload
TEST_TAR="${WORK_BASE}/verify_decrypt/roundtrip.tar.gz"
node "${SCRIPT_DIR}/aead-crypto.mjs" decrypt "${ENC_PATH}" "${TEST_TAR}"
cmp -s "${PLAIN_TAR}" "${TEST_TAR}"
rm -f "${PLAIN_TAR}" "${TEST_TAR}"

if [[ -n "${GITHUB_ENV:-}" ]]; then
  echo "EGO_BACKUP_ARCHIVE_PATH=${ENC_PATH}" >> "${GITHUB_ENV}"
  echo "EGO_BACKUP_SHA256_PATH=${ENC_PATH}.sha256" >> "${GITHUB_ENV}"
  echo "EGO_BACKUP_OUT_DIR=${OUT_DIR}" >> "${GITHUB_ENV}"
  echo "EGO_BACKUP_TS=${TS}" >> "${GITHUB_ENV}"
  echo "EGO_BACKUP_BYTES=${ENC_BYTES}" >> "${GITHUB_ENV}"
fi

echo "BACKUP_EXPORT_AND_AEAD_OK bytes=${ENC_BYTES} timestamp=${TS}"
