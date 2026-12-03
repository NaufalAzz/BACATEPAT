# Regression Results

**Hasil akhir 584 PASS / 0 FAIL; 5 kelompok SKIP.** [Agregat yang dapat diperiksa](results.json). Tidak menambahkan ulang 388 hasil baseline atau mengulang suite mobile.

| Suite aktual | PASS | FAIL | Bukti |
|---|---:|---:|---|
| Chrome/Edge render, responsive, keyboard, AX tree, final palette/illustration | 235 | 0 | [checks.json](checks.json) |
| Route tambahan, form/dialog, hover/pressed, keyboard, playback dan recording | 319 | 0 | [interactions.json](interactions.json) |
| Kontras: dua token pada empat latar masing-masing | 8 | 0 | [contrast.json](contrast.json) |
| SHA-256 source/bundle 52 audio dan font Arimo | 3 | 0 | [protection.json](protection.json) |
| Syntax/source guard, build QA, negative production guard | 3 | 0 | [tooling.json](tooling.json) |
| Node unit tests, termasuk regresi baru decoder error race | 16 | 0 | [TAP](unit-tests.log) |

Setiap pasangan route/viewport dihitung sebagai satu pemeriksaan geometri, bukan satu alur bisnis penuh. Count tidak menyatakan seluruh operasi CRUD diuji ulang. Baseline integrasi database/authorization/privat recording tetap berlaku; shared backend tidak berubah sehingga suite mobile/cross-platform tidak diulang.

## Kegagalan yang ditangani

1. Skip link merusak hash route → dicegah navigasi hash, fokus main. Enter teruji di dua browser.
2. Fokus alfabet hilang setelah render → pulihkan filter/kartu/tombol yang relevan. Space/Enter teruji.
3. Modal tidak diberi nama → `aria-labelledby`; AX tree dan fokus teruji.
4. `Audio.onerror` mencatat kode, kemudian rejection `play()` menimpanya → kode `MediaError` dipertahankan. Regresi unit baru dan 404 transport aktual di dua browser membuktikan error/recovery.
5. Kartu kelas overflow, search action pecah, filter terlalu padat → koreksi flex/ellipsis/scrolling terkurung; matrix responsif lulus.

Satu kegagalan awal helper keyboard berasal dari CDP Enter tanpa karakter CR, bukan bug aplikasi tambahan. Helper dikoreksi sebelum pengulangan. Timeout pengujian 404 mengungkap bug decoder nyata pada poin 4; setelah perbaikan pengujian yang sama lulus.

## Media aktual dan perlindungan

Chrome/Edge memutar MP3 lokal sampai ended, kata terpisah, replay, klik cepat dan recovery 404. Satu player aktif, semua player berhenti saat route berubah. Pengujian ini terfokus pada sampel A/E dan kata E; 52 file tidak diputar ulang seluruhnya (hasil semua 52 per browser tetap bukti baseline). Semua 52 diverifikasi SHA-256 lagi.

Recording memakai `getUserMedia` dengan **perangkat audio virtual browser**: PCM nyata ditangkap, tombol/durasi/state diperiksa, replay, rekam ulang dan keluar halaman diuji. Seluruh MediaStreamTrack mencapai `ended` setelah keluar. Bukan validasi mikrofon fisik atau kualitas suara manusia. Hanya sesi latihan baru pada fixture DB QA; tidak mengirim rekaman atau mengarang hasil penilaian baru.

Build final `web/dist` berhasil dengan konfigurasi QA, code fingerprint `2b0cea61dfc6a9b2`. Build production tanpa URL wajib ditolak. [Build log](build.log), [lint log](lint.log), [guard log](production-guard.log). Lint adalah syntax/source guard existing, bukan ESLint; source tidak memakai TypeScript. Capture dan pemeriksaan akhir tidak mencatat exception JavaScript tak tertangani. Request MP3 404 sengaja diinjeksi untuk recovery.

Tidak ada perubahan backend/mobile/DB pengguna, deployment atau pengaktifan retensi. Lisensi output Sofia tetap HOLD.

## Lima SKIP yang diinvestigasi

| Pemeriksaan | Hasil aktual / alasan tetap SKIP |
|---|---|
| Production HTTPS/configuration nyata | Tidak ada domain/hosting/kredensial pemilik; guard konfigurasi lokal lulus. Tidak membuat domain palsu. |
| AI generation berhasil | Harness QA tetap menonaktifkan provider key. Tidak memakai kredensial/layanan berbayar; bukti recovery 503 ada pada baseline. |
| Android/iOS fisik | [ADB aktual](adb-devices.log) kosong. Tidak memulai emulator atau mengubah mobile. |
| Safari/perangkat mobile nyata | Lingkungan Windows hanya menyediakan Chrome/Edge untuk suite ini; viewport desktop tidak menggantikan hardware/Safari. |
| Full manual screen-reader/AA | Pemeriksaan AX/keyboard/kontras/motion menutup bagian otomatis, bukan audit manual penuh. |

Untuk penutupan manual: gunakan hosting QA HTTPS, uji login kedua role, filter/tabel/dialog dengan keyboard dan pembaca layar, playback huruf/kata, permission mikrofon, stop/replay/cancel/keluar halaman pada Android/iOS dan Safari. Uji production hanya setelah URL/kredensial sah tersedia dan publikasi/audio legal mendapat clearance.

## Menjalankan ulang

Dari root workspace, gunakan server QA existing melalui `web/tool/start-qa.ps1`, dev server 5174 dengan upstream 8009, dan preview build 5175 (lihat [README website](../../README.md)). Python memakai Pillow/websocket-client existing pada lingkungan QA sebelumnya.

```powershell
cd web
npm run lint
npm test
$env:APP_ENV='qa'
$env:PUBLIC_API_BASE='/api/v1'
npm run build
python tool/refinement_qa.py verify
python tool/refinement_qa.py verify --edge
python tool/refinement_interactions.py
python tool/refinement_interactions.py --edge
python tool/refinement_qa.py inspect
python tool/refinement_qa.py after
python tool/refinement_qa.py compare
```

Jangan menjalankan mode `before` pada versi baru apabila ingin mempertahankan baseline visual dalam folder ini. Harness menolak backend tanpa marker DB QA. Pengujian interaksi membuat sesi latihan QA, sehingga jangan mengarahkannya ke DB pengguna.
