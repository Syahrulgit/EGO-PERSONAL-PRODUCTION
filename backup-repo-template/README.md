# EGO-PERSONAL Backup Repository Template (PRIVATE ONLY)

Paket berkas siap pakai untuk repository **PRIVATE** `Syahrulgit/EGO-PERSONAL-BACKUP`, terpisah dari repository aplikasi `Syahrulgit/egobenersumpah`.

> **PENTING:** Jangan pernah mengunggah berkas backup, SQL dump, passphrase, atau URI koneksi database ke repository publik maupun ke dalam Git commit.

---

## Ringkasan Keamanan & Arsitektur (Rp0 / iPhone-Only)

1. **Pemicu Manual dari iPhone (`workflow_dispatch`)**
   - Backup dijalankan lewat tombol **Run workflow** di aplikasi GitHub iOS / Safari pada workflow `.github/workflows/backup-ego-personal.yml`.
2. **Koneksi IPv4 Session Pooler (Region Singapore `ap-southeast-1`, Port `5432`)**
   - Runner GitHub Actions (`ubuntu-latest`) tidak mendukung koneksi keluar IPv6 secara default, sedangkan host langsung Supabase (`db.*.supabase.co`) hanya IPv6 pada paket Free.
   - Port `6543` (Transaction Pooler) memutus sesi `pg_dump`. Karena itu `scripts/validate-db-url.mjs` memvalidasi bahwa URI menggunakan host `*.pooler.supabase.com` pada region `ap-southeast-1` dan **port `5432`** (Session Pooler).
   - Hostname persis (mis. `aws-0` vs `aws-1`) **tidak ditebak** — Owner menyalin URI Session Pooler resmi langsung dari Dashboard Supabase.
3. **Batasan `default_transaction_read_only=on` (Transparansi Keamanan)**
   - Skrip menjalankan `PGOPTIONS="-c default_transaction_read_only=on -c statement_timeout=120000 -c lock_timeout=10000"`.
   - **Batasan penting:** `PGOPTIONS="-c default_transaction_read_only=on"` **bukan** jaminan hak akses read-only mutlak di sisi server. Pengaturan ini hanyalah *session-level safety guardrail* untuk mencegah penulisan tidak sengaja dari sesi `pg_dump`/`psql`. Jika kredensial berhak tulis (`postgres.<ref>`) bocor dan dipakai di luar skrip ini, aktor jahat tetap bisa membuka sesi baru atau menjalankan `SET default_transaction_read_only = off`.
   - Untuk isolasi hak akses database sejati (*least-privilege*), diperlukan role khusus read-only (mis. `ego_backup_ro`) yang hanya memiliki `SELECT` — namun pembuatan role merupakan DDL (`CREATE ROLE`), sehingga **tidak dibuat otomatis** dan hanya boleh dijalankan jika Owner menyetujuinya secara terpisah di tahap lain.
4. **Authenticated Encryption (AEAD): `AES-256-GCM` + `scrypt` + AAD**
   - Menggantikan `openssl enc -aes-256-cbc` yang tidak terautentikasi.
   - `scripts/aead-crypto.mjs` menggunakan `AES-256-GCM` dengan derivasi kunci `scrypt` (`N=32768, r=8, p=1`), `salt` acak 16-byte, `iv` acak 12-byte, tag autentikasi GCM 16-byte, serta *Additional Authenticated Data (AAD)* pada header berkas (`EGOAEAD1`). Perubahan 1 bit pada header, ciphertext, atau tag akan langsung ditolak saat dekripsi.
5. **Validasi Restore 6 Aspek di PostgreSQL 17 Terisolasi**
   - `scripts/verify-restore.sh` dan `scripts/compare-manifests.mjs` menguji dekripsi dan melakukan *dry-run restore* ke kontainer lokal `postgres:17` di runner (terpisah mutlak dari produksi) untuk memverifikasi:
     1. **Struktur** (tabel, kolom, tipe data, view)
     2. **Constraint** (`PRIMARY KEY`, `FOREIGN KEY`, `CHECK`, `UNIQUE`)
     3. **Fungsi / RPC** (nama, argumen identitas, `SECURITY DEFINER`)
     4. **RLS** (`relrowsecurity` dan seluruh `pg_policies`)
     5. **Trigger** (seluruh trigger non-internal pada `public` & `ego_authz`)
     6. **Jumlah Baris** (kecocokan tepat `COUNT(*)` pada setiap tabel)
6. **Kuota Gratis GitHub Free (Rp0)**
   - **Menit runner Linux (Repo Private):** batas **2.000 menit/bulan**. Tiap run membutuhkan ~2–4 menit (sekitar 0,1%–0,2% kuota per run).
   - **Storage Artifact (Repo Private):** batas **500 MB** akumulatif. Workflow memakai retensi default **14 hari** dan batas keras **50 MB** per arsip terenkripsi.

---

## Daftar Berkas

- `.github/workflows/backup-ego-personal.yml` — Workflow backup manual (`workflow_dispatch`) + verifikasi restore 6 aspek.
- `.github/workflows/verify-encrypted-backup.yml` — Workflow uji ulang artifact terenkripsi kapan saja dari iPhone.
- `scripts/validate-db-url.mjs` — Validator format Session Pooler `ap-southeast-1` port `5432` & masking secret log.
- `scripts/aead-crypto.mjs` — Enkripsi/dekripsi terautentikasi `AES-256-GCM` + `scrypt` + AAD.
- `scripts/collect-manifest.sql` — Pengumpul metadata struktural & jumlah baris (tanpa PII/nominal transaksi).
- `scripts/compare-manifests.mjs` — Pembanding 6 aspek antara produksi (read-only) dan hasil restore uji.
- `scripts/run-backup.sh` — Orkestrator ekspor read-only (`roles`, `schema`, `data`, `supabase_migrations`, `manifest`, `SHA256SUMS.txt`).
- `scripts/verify-restore.sh` — Uji dekripsi & restore terisolasi pada `postgres:17`.
- `IPHONE_SETUP.md` — Panduan langkah demi langkah dari iPhone (Safari / GitHub iOS).
- `RESTORE.md` — Panduan pemulihan darurat & batasan cakupan Supabase Auth/Storage.
