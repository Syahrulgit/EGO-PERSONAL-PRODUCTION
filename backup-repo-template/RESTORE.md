# Panduan Pemulihan Darurat (RESTORE.md) — EGO-PERSONAL

Dokumen ini menjelaskan cara menguji ulang, mendekripsi, dan memulihkan cadangan database PostgreSQL `EGO-PERSONAL` (`teudnrqmadbrxpguoqug`, PostgreSQL `17.12`) dari arsip terenkripsi `AES-256-GCM` (`EGOAEAD1`).

> **PERINGATAN:** Jangan pernah menjalankan restore ke database produksi yang sedang aktif tanpa persiapan *maintenance window* dan persetujuan eksplisit Owner. Selalu uji restore terlebih dahulu pada proyek uji terpisah atau instance PostgreSQL 17 kosong.

---

## 1. Apa yang Tercakup vs Tidak Tercakup dalam Backup

### Tercakup penuh dalam bundel terenkripsi (`*.tar.gz.enc`)
- `01_roles_custom.sql` — Definisi role kustom non-sistem (tanpa hash password).
- `02_schema_public_and_authz.sql` — Struktur seluruh tabel pada schema `public` & `ego_authz`, view (`account_balances`), tipe, constraint (`PK`, `FK`, `CHECK`, `UNIQUE`), index, fungsi/RPC, trigger, grant/revoke, serta seluruh policy **Row Level Security (RLS)**.
- `03_data_public_and_authz.sql` — Seluruh baris data pada schema `public` & `ego_authz`.
- `04_supabase_migrations.sql` — Riwayat migrasi pada `supabase_migrations` (jika ada).
- `05_manifest.json` — Daftar struktur, constraint, fungsi, RLS, trigger, dan jumlah baris tiap tabel saat ekspor.
- `SHA256SUMS.txt` — Checksum integritas seluruh berkas dalam bundel.

### Tidak tercakup secara otomatis (dikelola Supabase Platform)
- Schema internal `auth.*` (`auth.users`, `auth.identities`, hash password, refresh token, sesi login).
- Schema `storage.*` (hasil audit aplikasi saat ini menunjukkan aplikasi **tidak memakai** Supabase Storage).
- Pengaturan proyek di Dashboard Supabase (Auth Redirect URLs `https://ego-personal-ai.ai.studio/auth`, SMTP, API keys, dan Secrets).

*(Catatan: Untuk memulihkan data JSON per-akun di dalam aplikasi, gunakan fitur Restore JSON bawaan aplikasi yang memanggil RPC `public.ego_restore_backup` — dokumen ini untuk pemulihan penuh level database PostgreSQL.)*

---

## 2. Uji Validasi Ulang Artifact Kapan Saja dari iPhone (Tanpa Laptop)

Jika Anda ingin memverifikasi bahwa artifact lama masih utuh, belum rusak/dimodifikasi, dan masih bisa di-restore ke PostgreSQL 17:

1. Buka repository `Syahrulgit/EGO-PERSONAL-BACKUP` di iPhone $\rightarrow$ tab **Actions**.
2. Catat **Run ID** dari URL run backup sebelumnya (angka di akhir URL `/actions/runs/<RUN_ID>`) serta **nama artifact** (mis. `ego-personal-encrypted-backup-20261201T000000Z`).
3. Pilih workflow **Verify Encrypted Backup Artifact** $\rightarrow$ **Run workflow**.
4. Masukkan `backup_run_id` dan `artifact_name`, lalu jalankan.
5. Workflow akan mengunduh artifact, memverifikasi `SHA-256`, mendekripsi `AES-256-GCM` (memastikan Auth Tag & AAD sah), lalu me-restore ke kontainer `postgres:17` kosong dan memeriksa **6 aspek**: struktur, constraint, fungsi, RLS, trigger, dan jumlah baris.

---

## 3. Langkah Dekripsi & Restore ke Proyek PostgreSQL 17 / Supabase Baru

Langkah berikut dijalankan di lingkungan aman yang memiliki Node.js >= 20 dan PostgreSQL 17 client (`psql` versi 17):

### Langkah A — Verifikasi Hash & Dekripsi AEAD
```bash
# 1. Verifikasi checksum file terenkripsi
sha256sum -c ego-personal-backup-TIMESTAMP.tar.gz.enc.sha256

# 2. Dekripsi dengan AES-256-GCM (masukkan passphrase tanpa menuliskannya di riwayat shell)
read -rs EGO_BACKUP_PASSPHRASE
export EGO_BACKUP_PASSPHRASE
node scripts/aead-crypto.mjs decrypt \
  ego-personal-backup-TIMESTAMP.tar.gz.enc \
  bundle.tar.gz
unset EGO_BACKUP_PASSPHRASE

# 3. Ekstrak dan verifikasi checksum isi bundel
mkdir -p restore_payload
tar -C restore_payload -xzf bundle.tar.gz
(cd restore_payload && sha256sum -c SHA256SUMS.txt)
```
*Jika tag autentikasi GCM gagal, hentikan proses—file korup, salah passphrase, atau telah dimodifikasi.*

### Langkah B — Pemetaan Akun `auth.users` pada Target Supabase Baru
Karena `public.*` dan `ego_authz.owner_identity` memiliki `FOREIGN KEY (owner_id) REFERENCES auth.users(id)`:
1. Pada proyek Supabase tujuan yang baru, daftarkan ulang akun Owner (atau buat akun via Supabase Dashboard $\rightarrow$ Authentication $\rightarrow$ Users).
2. Jika UUID pengguna di proyek baru **berbeda** dengan UUID `owner_id` lama pada `03_data_public_and_authz.sql`:
   - Catat UUID baru `NEW_OWNER_UUID` dan UUID lama `OLD_OWNER_UUID`.
   - Lakukan penyesuaian `owner_id` secara terkontrol setelah restore di dalam transaksi, **atau** pada instance uji PostgreSQL murni buat `auth.users` stub dengan UUID lama terlebih dahulu.

### Langkah C — Urutan Eksekusi Restore (`ON_ERROR_STOP=1`)
Gunakan **Session Pooler port `5432`** (region `ap-southeast-1`) atau koneksi langsung yang kompatibel, dengan `psql` versi **17**:

```bash
TARGET_DB_URL="postgresql://postgres.<NEW_REF>:<PASSWORD>@<SESSION_POOLER_HOST>:5432/postgres?sslmode=require"

# 1. Custom roles (jika ada)
psql "$TARGET_DB_URL" -X -v ON_ERROR_STOP=1 -f restore_payload/01_roles_custom.sql

# 2. Schema, constraints, views, functions/RPCs, triggers, grants, dan RLS
psql "$TARGET_DB_URL" -X -v ON_ERROR_STOP=1 -f restore_payload/02_schema_public_and_authz.sql

# 3. Data tabel aplikasi
psql "$TARGET_DB_URL" -X -v ON_ERROR_STOP=1 -f restore_payload/03_data_public_and_authz.sql

# 4. Riwayat migrasi Supabase (opsional untuk proyek Supabase baru; sesuaikan agar tidak bentrok)
psql "$TARGET_DB_URL" -X -v ON_ERROR_STOP=1 -f restore_payload/04_supabase_migrations.sql
```

### Langkah D — Verifikasi 6 Aspek Pasca-Restore
```bash
psql "$TARGET_DB_URL" -X -t -A -v ON_ERROR_STOP=1 -f scripts/collect-manifest.sql > restored_manifest.json
node scripts/compare-manifests.mjs restore_payload/05_manifest.json restored_manifest.json
```
Pastikan keenam indikator bernilai `PASS`:
- `VERIFY_STRUCTURE=PASS`
- `VERIFY_CONSTRAINTS=PASS`
- `VERIFY_FUNCTIONS=PASS`
- `VERIFY_RLS=PASS`
- `VERIFY_TRIGGERS=PASS`
- `VERIFY_ROWCOUNTS=PASS`

### Langkah E — Pulihkan Konfigurasi Non-SQL
1. Di Dashboard Supabase proyek baru $\rightarrow$ **Authentication $\rightarrow$ URL Configuration**, pastikan `Redirect URLs` mencakup `https://ego-personal-ai.ai.studio/auth`.
2. Aktifkan *Leaked password protection* sesuai rekomendasi keamanan EGO.
3. Hapus seluruh berkas dekripsi sementara (`rm -rf restore_payload bundle.tar.gz restored_manifest.json`) setelah selesai.

---

## 4. Referensi Opsional: Role Read-Only Khusus (Belum Dijalankan — Hanya untuk Tinjauan Owner)

Sebagai pengingat, `PGOPTIONS="-c default_transaction_read_only=on"` hanyalah pengaman tingkat sesi, bukan pembatasan hak akses di sisi server. Jika suatu hari Owner ingin membuat role read-only khusus secara eksplisit di SQL Editor Supabase (terpisah dari tugas saat ini), pola minimalnya adalah:

```sql
-- DOKUMENTASI REFERENSI SAJA — JANGAN DIJALANKAN TANPA PERSETUJUAN TERPISAH OWNER
-- CREATE ROLE ego_backup_ro WITH LOGIN PASSWORD '...';
-- GRANT USAGE ON SCHEMA public, ego_authz TO ego_backup_ro;
-- GRANT SELECT ON ALL TABLES IN SCHEMA public, ego_authz TO ego_backup_ro;
-- ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO ego_backup_ro;
```
*(Catatan: pada PostgreSQL Supabase, `pg_dump` atas definisi fungsi/view/policy tetap berjalan selama `SELECT` pada katalog `pg_catalog` tersedia, namun dump penuh `supabase_migrations` atau beberapa tabel sistem mungkin memerlukan grant eksplisit `USAGE/SELECT`.)*
