# BACATEPAT Website

Frontend ES modules/CSS dan Node 20.18+, tanpa dependency npm. Sebelumnya `web` hanya rencana; tidak ada framework aktif yang diganti. Logo, ikon, ilustrasi dan Arimo berasal dari aset existing. Business logic tetap pada Laravel di `api`.

## Menjalankan lokal

```powershell
cd C:\laragon\www\BACATEPAT\web
Copy-Item .env.example .env
# Sesuaikan API_UPSTREAM di .env dengan API Laravel existing yang berjalan.
npm run dev
```

Buka **http://127.0.0.1:5174**. Node membaca `.env`; environment proses memiliki prioritas. Token disimpan di sessionStorage, data bisnis selalu dari API. Tidak ada frontend dengan data simulasi.

Melanjutkan lingkungan QA dari baseline, terminal terpisah:

```powershell
cd C:\laragon\www\BACATEPAT
powershell -ExecutionPolicy Bypass -File web/tool/start-qa.ps1
```

DB QA harus sudah tersedia: **3308 / bacatepat_qa_20261203**. Script tidak membuat DB, seed, atau migrasi. Atur `API_UPSTREAM=http://127.0.0.1:8009` pada `.env` website. Worker memuat kode Laravel existing, cache QA terisolasi, AI dan retensi nonaktif. Jangan arahkan pengujian ke DB pengguna. Login memakai akun sebenarnya yang diberikan sekolah atau akun QA existing.

## Verifikasi dan build

```powershell
npm run lint
npm test
npm run build
npm run preview
```

Hasil di `dist/`; bundle source dan 52 MP3 memiliki fingerprint. Tanpa `APP_ENV=production`, hasil adalah build lokal/QA. Production wajib memiliki `PUBLIC_SITE_URL` dan `PUBLIC_API_BASE` HTTPS yang benar-benar dikelola pemilik. Server preview production juga membutuhkan `API_UPSTREAM` HTTPS eksplisit. Tidak ada domain/kredensial production bawaan. Untuk hosting statis, pasang HTTPS, CSP sesuai API origin, no-cache HTML/config, dan CORS pada backend. Jangan menayangkan folder `tool`, `test`, `.env`, atau `review`.

**Rilis publik HOLD:** hak distribusi voice/output Sofia dan konfigurasi production belum disahkan. Tidak ada deployment. Retensi 30 hari/pemberitahuan 7 hari tetap nonaktif.

QA browser memakai Python/Pillow/websocket-client yang sudah tersedia pada tooling proyek. Tidak memasang dependency baru. Screenshot/comparison berada di `review/visual-qa/`. Script integrasi dan recording hanya untuk DB QA di atas. Fixture kredensial QA dan profile browser diabaikan Git. Hasil aktual dan batas pengujian: [review/SUMMARY.md](review/SUMMARY.md).
