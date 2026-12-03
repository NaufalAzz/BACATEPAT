# Production setup

Tidak ada deployment atau perubahan `.env` pengguna. Konfigurasi lokal tetap lokal; keberhasilan unit fixture bukan konektivitas production.

## Pemisahan environment

| Target | Template / penggunaan |
| --- | --- |
| API development | `api/.env.example`: local, loopback, secret kosong. Jangan deploy sebagai production. |
| API QA | `api/.env.qa.example`: testing, port 3308 dan DB clone QA, tanpa credential. Simpan salinan privat `.env.qa` atau inject env. |
| API production | `api/.env.production.example`: production/debug false, domain/DB/key/mail/origin kosong. Lengkapi dengan data milik pemilik, bukan contoh fiktif. |
| Mobile development | `mobile/config/development.example.json`: alamat emulator development. |
| Mobile QA | `mobile/config/qa.example.json`: alamat QA emulator 8008. Ponsel fisik memerlukan staging HTTPS yang dapat dijangkau. |
| Mobile/web production | `mobile/config/production.example.json`: API kosong, demo false; copy ke production.local.json, isi origin HTTPS sebenarnya. |

File env privat, keystore dan config *.local.json diabaikan Git. Jangan menaruh secret API/backend dalam dart-define: bundle aplikasi dapat dibaca. API_BASE_URL adalah konfigurasi publik, bukan secret. Web menggunakan build-time API_BASE_URL; source existing juga mendukung same-origin `/api/v1`, sehingga deployment frontend/API yang satu origin tidak bergantung localhost. Wrapper rilis resmi mewajibkan URL eksplisit untuk menghindari asal QA yang tidak disengaja.

## Backend fail-closed

Pada APP_ENV=production, bootstrap menolak debug enabled, APP_KEY tidak valid, APP_URL bukan HTTPS/non-loopback, identitas DB kosong/root atau tanpa password, CORS kosong/wildcard/tidak HTTPS/origin berpath, storage lokal bukan privat, serta config retensi invalid atau aktivasi tanpa approval. Notify aktif juga memerlukan delivery transport/sender/host yang sesuai. Diagnostic hanya nama setting dan masalah, bukan nilai secret; debug dimatikan sebelum exception production.

DB_HOST boleh loopback bila database memang berada di mesin server yang sama: ini bukan ketergantungan localhost untuk client mobile. User DB harus terpisah dan berhak minimum yang diperlukan, bukan root. Validasi offline tidak membuktikan ownership domain, DNS, sertifikat TLS, koneksi DB, atau delivery email.

Setelah kredensial pemilik tersedia, periksa dari `api`:

```powershell
php artisan release:check --env=production
php artisan migrate:status --env=production
php artisan migrate --pretend --env=production
```

APP_KEY existing wajib dipertahankan; jangan menjalankan key:generate pada deployment/data existing. Provisioning secret deployment baru dilakukan pemilik melalui secret manager/prosedur terpercaya. Guard sengaja gagal selama setting wajib kosong; tidak ada bypass debug untuk production.

Migrasi aktual memerlukan izin pemilik, backup DB dan `storage/app/private`, maintenance dan verification sesuai [runbook sebelumnya](../release-readiness/MIGRATION-GUIDE.md). Tambahkan migrasi tiga kolom notice; periksa prasyarat/migration pending, jangan migrate:fresh/refresh/seed demo. Kode baru harus dideploy bersama schema yang kompatibel. Setelah konfigurasi lengkap dan deployment disetujui, config:cache, restart worker dan scheduler sesuai hosting; jangan menganggap env yang diedit sudah berlaku pada proses lama.

## Build mobile/web

```powershell
cd mobile
# Salin template, isi URL sebenarnya; langkah ini belum dijalankan pada production.
Copy-Item config/production.example.json config/production.local.json
powershell -File tool/build_release.ps1 -Target web -CheckOnly
powershell -File tool/build_release.ps1 -Target web
```

Wrapper menolak file hilang, URL kosong/HTTP/loopback/bercredential/query/fragment, path bukan /api/v1 dan demo true. APK/AAB juga memerlukan approved app ID dan guard signing Gradle. CheckOnly tidak membangun/menghubungi endpoint. Raw `flutter build web` tidak menjalankan wrapper; gunakan wrapper dalam CI/release pipeline. Jangan menyatakan raw compile saja membuktikan production configuration/deployment aman.

## Hosting, privasi dan operasional

- HTTPS valid untuk frontend/API; allowlist WEB_ORIGINS tepat scheme/host/port. Hindari wildcard. Header auth bearer existing, bukan credential CORS wildcard. TLS/proxy/CSP di hosting belum diuji.
- Webroot API hanya `api/public`; jangan expose repo, env, dump, review, tooling, model cache, `.dart_tool`, atau `storage/app/private`. Akses audio melalui endpoint authenticated dengan ownership dan consent; signed/unsigned public URL bukan jalur distribusi rekaman.
- Jalankan scheduler tiap menit (`php artisan schedule:run`) dengan satu deployment/lock cache yang konsisten, serta monitoring failure. Default job retensi preview; aktivasi mengikuti runbook owner. Queue worker hanya jika fitur queued existing dipakai. Demo seeder sudah menolak environment production.
- FFprobe wajib tersedia di PATH server; timeout probe 8 detik. Upload dibatasi 5 MB dan 1–60 detik. Sesuaikan reverse proxy/PHP post_max_size dan upload_max_filesize tanpa membuka public storage. Jalankan probe dengan privileges minimum.
- Log production daily/warning, retensi contoh 14 hari; jangan log request body, token, suara/transkrip, password atau env. AI worker existing memakai ringkasan error generik, bukan payload pribadi. Tinjau log/infrastruktur nyata sebelum rilis.
- Backup terenkripsi, akses storage/DB minimum, penghapusan backup dan secure storage native memerlukan pembuktian operasional. Android Auto Backup dinonaktifkan; efek OEM/device transfer dan iOS perlu perangkat. Metadata/AI transcript bukan otomatis terhapus ketika MP3/WAV expired.

## Bukti dan batas audit security

[Secret scan](secret-scan.json) memeriksa file tracked/untracked non-ignored teks <=8 MB dan pola pada commit lokal yang reachable; melaporkan lokasi tanpa nilai. Tidak ada kandidat ditemukan pada run tercatat. Ini heuristic, tidak mencakup kredensial di layanan remote, binary/steganography, semua format secret, atau validitas secret yang sudah dicabut. Tidak menulis ulang Git history atau mencabut credential pengguna.

Tidak ditemukan debug/phpinfo/dump endpoint pada route/controller yang diperiksa. Health hanya service/status. Login throttle 5 per username dan 60 per IP/menit; authenticated API 60/menit. Role aktif/ownership/consent diuji pada endpoint nyata. Production TLS, brute-force/load pentest, filesystem ACL dan proxy masih memerlukan hosting; tidak diklaim PASS.

Bug header stream yang terbukti diperbaiki: BinaryFileResponse default public menimpa directive private dari header constructor. Response kini memanggil setPrivate setelah konstruktor dan menyertakan nosniff; no-store tetap ada. Tes aktual sebelum fix gagal, sesudah fix lulus. Tidak menyimpulkan bahwa data pernah bocor atau benar-benar dicache.
