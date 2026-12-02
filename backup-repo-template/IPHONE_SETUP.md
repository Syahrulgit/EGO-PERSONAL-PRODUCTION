# Panduan Setup & Menjalankan Backup dari iPhone (Tanpa Laptop/PC)

Panduan ini dirancang khusus agar Owner dapat menyiapkan repository **PRIVATE** `Syahrulgit/EGO-PERSONAL-BACKUP`, mengatur Secrets dengan aman, dan menjalankan backup database `EGO-PERSONAL` hanya dari **iPhone** (Safari atau aplikasi GitHub iOS), dengan biaya **Rp0**.

> **ATURAN KERAS:** Jangan pernah menempelkan password database, URI koneksi lengkap, atau passphrase enkripsi ke chat AI, commit Git, catatan publik, atau Issue GitHub.

---

## Bagian 1 — Buat Repository PRIVATE di GitHub (iPhone)

1. Buka Safari di iPhone $\rightarrow$ masuk ke **https://github.com** (login sebagai akun `Syahrulgit`).
2. Ketuk ikon **`+`** di kanan atas $\rightarrow$ pilih **New repository**.
3. Isi:
   - **Repository name:** `EGO-PERSONAL-BACKUP`
   - **Visibility:** Pilih **Private** (WAJIB Private — jangan pernah pilih Public!).
   - Centang **Add a README file** agar cabang `main` langsung terbentuk.
4. Ketuk **Create repository**.
5. Pastikan di *Settings $\rightarrow$ Collaborators* **tidak ada** kolaborator lain.

---

## Bagian 2 — Salin URI Session Pooler Port 5432 (Region Singapore `ap-southeast-1`)

> Jangan menebak hostname (`aws-0-...` vs `aws-1-...`). Salin langsung dari Dashboard Supabase proyek Anda.

1. Di tab Safari baru, buka **https://supabase.com/dashboard** $\rightarrow$ pilih proyek **`EGO-PERSONAL`** (`teudnrqmadbrxpguoqug`, Region **Singapore / `ap-southeast-1`**).
2. Ketuk tombol **Connect** di bagian atas (atau *Project Settings $\rightarrow$ Database $\rightarrow$ Connection string*).
3. Pada bagian **Connection String / URI**:
   - Pilih tab **URI**.
   - Pada dropdown mode koneksi, **WAJIB pilih `Session pooler`** (bukan *Direct connection* karena IPv6-only, dan bukan *Transaction pooler* port `6543`).
4. Periksa URI yang muncul sebelum disalin:
   - Hostname berakhiran `.pooler.supabase.com` dan mengandung `ap-southeast-1`.
   - Port bernilai **`:5432`**.
   - Username berakhiran `.teudnrqmadbrxpguoqug` (mis. `postgres.teudnrqmadbrxpguoqug`).
5. Salin ke Notes sementara di iPhone hanya untuk mengganti bagian `[YOUR-PASSWORD]` dengan password database Anda, lalu **segera hapus catatan sementara itu** setelah dimasukkan ke GitHub Secrets di Bagian 3.
   - *Tips jika password mengandung karakter spesial (`@`, `#`, `?`, `/`, `%`, `&`):* URL-encode karakter spesial tersebut agar parser URI tidak gagal.

---

## Bagian 3 — Siapkan Passphrase Enkripsi AEAD & Simpan 2 GitHub Secrets

1. Buat passphrase acak yang kuat **minimal 16 karakter** (disarankan 24–32 karakter acak).
2. Simpan passphrase tersebut di tempat aman pribadi Anda (mis. **Apple Passwords / iCloud Keychain**). **Jika passphrase hilang, file backup terenkripsi tidak dapat dibuka selamanya.**
3. Kembali ke halaman repository **PRIVATE** `Syahrulgit/EGO-PERSONAL-BACKUP` di Safari.
4. Masuk ke **Settings** $\rightarrow$ **Secrets and variables** $\rightarrow$ **Actions** $\rightarrow$ **New repository secret**.
5. Tambahkan Secret #1:
   - **Name:** `EGO_PERSONAL_READONLY_DB_URL`
   - **Secret:** Tempel URI **Session Pooler port `5432`** yang sudah berisi password Anda.
   - Ketuk **Add secret**.
6. Tambahkan Secret #2:
   - **Name:** `EGO_BACKUP_PASSPHRASE`
   - **Secret:** Tempel passphrase enkripsi AEAD minimal 16 karakter Anda.
   - Ketuk **Add secret**.

---

## Bagian 4 — Masukkan Berkas Workflow & Skrip ke Repo Private

Salin/unggah seluruh isi folder `backup-repo-template/` berikut ke repository `Syahrulgit/EGO-PERSONAL-BACKUP` (struktur path harus persis sama):

- `.gitignore`
- `.github/workflows/backup-ego-personal.yml`
- `.github/workflows/verify-encrypted-backup.yml`
- `scripts/aead-crypto.mjs`
- `scripts/validate-db-url.mjs`
- `scripts/collect-manifest.sql`
- `scripts/compare-manifests.mjs`
- `scripts/run-backup.sh`
- `scripts/verify-restore.sh`
- `README.md`
- `IPHONE_SETUP.md`
- `RESTORE.md`

*(Di Safari iPhone, Anda dapat memakai **Add file $\rightarrow$ Create new file** atau **Upload files** sambil menyalin isi masing-masing berkas.)*

> **Penting:** Di Settings $\rightarrow$ Actions $\rightarrow$ General pada repo `EGO-PERSONAL-BACKUP`, biarkan permission default (`Read repository contents`) — workflow backup tidak pernah membutuhkan izin tulis ke repository.

---

## Bagian 5 — Cara Menjalankan Backup & Memeriksa Hasilnya dari iPhone

1. Buka repo `Syahrulgit/EGO-PERSONAL-BACKUP` di aplikasi GitHub iOS atau Safari.
2. Ketuk tab **Actions**.
3. Di daftar workflow kiri, pilih **EGO-PERSONAL Read-Only Backup**.
4. Ketuk tombol **Run workflow**:
   - `confirm_readonly_backup`: biarkan **`true`**.
   - `retention_days`: pilih **`14`** (disarankan agar tetap jauh di bawah batas 500 MB GitHub Free).
   - `verify_restore_in_ephemeral_pg17`: biarkan **`true`** (menguji dekripsi + restore penuh 6 aspek di PostgreSQL 17 sementara tanpa menyentuh produksi).
5. Ketuk **Run workflow** dan tunggu ~2–4 menit hingga status berubah hijau (**Success**).
6. Buka run yang selesai:
   - Periksa ringkasan log bahwa keenam cek (`STRUKTUR`, `CONSTRAINTS`, `FUNCTIONS`, `RLS`, `TRIGGERS`, `ROWCOUNTS`) bernilai `PASS` dan ukuran arsip tercetak aman.
   - Pada bagian **Artifacts** di bagian bawah halaman run, akan muncul satu paket terenkripsi: `ego-personal-encrypted-backup-<TIMESTAMP>`.
   - Anda dapat mengunduhnya ke aplikasi **Files (iCloud Drive)** di iPhone bila ingin menyimpan salinan offline tambahan.

---

## Bagian 6 — Memantau Kuota Gratis GitHub Free (Rp0)

1. Di Safari iPhone, buka **https://github.com/settings/billing/summary** (atau *Settings $\rightarrow$ Billing and plans*).
2. Pantau dua angka untuk akun Free:
   - **Actions minutes:** batas gratis **2.000 menit/bulan** untuk repository private.
   - **Storage for Actions and Packages:** batas gratis **500 MB**.
3. Untuk keamanan Rp0 mutlak, pastikan **Spending limit** untuk GitHub Actions tetap bernilai **$0** (default pada akun Free tanpa kartu kredit).
