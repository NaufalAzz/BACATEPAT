# Audit font asli designbaru

Keputusan: **Arimo lokal dipertahankan**. Font asli referensi belum dapat diidentifikasi secara terverifikasi. Tidak ada perubahan typography, komposisi, UI, dependency, route, backend, database, atau audio.

## Bukti sumber

- `designbaru/` hanya berisi 48 PNG, satu README, dan satu manifest. Seluruh checksum PNG cocok dengan manifest; seluruh PNG tidak memiliki metadata teks, EXIF, atau identitas font.
- README menjelaskan ekspor dan palet; manifest hanya judul, jumlah gambar, nama file, dimensi, dan SHA-256. Keduanya tidak menyebut font maupun URL sumber desain.
- Riwayat Git `designbaru` hanya satu commit (`1152ad3`, `desember`), berisi ekspor yang sama. Tidak tersedia CSS, HTML, konfigurasi font, file Figma/Sketch/XD, ataupun font di folder referensi.
- `design-pages.rar` hanya memuat 38 PNG referensi lama dan direktori. `web/README.md` dan dokumen proyek yang diperiksa tidak memberikan sumber desain/font.
- Font di `mobile/assets/fonts/` adalah aset implementasi (Arimo, Andika, Nunito Sans), bukan bukti font pembuat referensi. `mobile/web/index.html` adalah bootstrap Flutter, bukan source desain.
- Kemiripan raster dengan Arial tidak membuktikan identitas font. Identitas maupun izin bundling Arial sebagai font asli tidak dapat ditetapkan dari PNG; tidak ada font proprietary yang disalin.

## Font yang tetap digunakan

Arimo dibundel di `assets/fonts/Arimo-Variable.ttf`, dideklarasikan dalam `pubspec.yaml`, dan dipakai oleh `AppTheme`. SHA-256 font dalam build screenshot sama dengan aset sumber. Tidak ada font baru yang diunduh atau diganti pada pekerjaan ini.

Sumber resmi Arimo: [Google Fonts upstream](https://github.com/googlefonts/Arimo), [metadata Google Fonts](https://raw.githubusercontent.com/google/fonts/main/ofl/arimo/METADATA.pb). Upstream menyatakan kompatibilitas metrik dengan Arial dan lisensi SIL OFL 1.1. Lisensi lokal tetap tersedia pada `assets/fonts/Arimo-OFL.txt`. Informasi ini menjelaskan fallback yang sah, bukan mengidentifikasi font asli desain.

## Render dan pemeriksaan ulang

17 halaman referensi dirender ulang dari BacaTepatApp aktual di Chrome, viewport 390 x 844, DPR 2, menggunakan build release screenshot existing dan data demo yang sama. Tersedia full-page PNG, viewport PNG bila scroll, side-by-side, overlay, dan diff. [Contact sheet](contact-sheet.png), [bukti terstruktur](audit.json), [manifest capture](implementation/manifest.json).

Seluruh 17 viewport identik secara piksel dengan hasil final sebelumnya (MAE 0). Perbandingan terhadap referensi tetap memiliki selisih yang dilaporkan di bawah; ini bukan klaim pixel-perfect atau identifikasi font. Perbedaan data demo dan field wajib tetap dijelaskan di [laporan refinement](../REPORT.md).

| Halaman | Render aktual | Referensi vs aktual | MAE referensi (0-255) | MAE vs final sebelumnya |
| --- | --- | --- | ---: | ---: |
| public/01-pembuka | [PNG](implementation/public/akun/01-pembuka.png) | [Side-by-side](comparison/public/01-pembuka-side-by-side.png) | 12.773 | 0.0 |
| guru/01-login-guru | [PNG](implementation/guru/akun/01-login-guru-viewport.png) | [Side-by-side](comparison/guru/01-login-guru-side-by-side.png) | 13.358 | 0.0 |
| guru/02-ringkasan | [PNG](implementation/guru/ringkasan/02-ringkasan-viewport.png) | [Side-by-side](comparison/guru/02-ringkasan-side-by-side.png) | 11.147 | 0.0 |
| guru/03-data-siswa | [PNG](implementation/guru/siswa/03-data-siswa-viewport.png) | [Side-by-side](comparison/guru/03-data-siswa-side-by-side.png) | 7.698 | 0.0 |
| guru/04-data-kelas | [PNG](implementation/guru/kelas/04-data-kelas.png) | [Side-by-side](comparison/guru/04-data-kelas-side-by-side.png) | 7.937 | 0.0 |
| guru/05-bank-materi | [PNG](implementation/guru/materi/05-bank-materi-viewport.png) | [Side-by-side](comparison/guru/05-bank-materi-side-by-side.png) | 12.619 | 0.0 |
| guru/06-evaluasi-rekaman | [PNG](implementation/guru/evaluasi/06-evaluasi-rekaman-viewport.png) | [Side-by-side](comparison/guru/06-evaluasi-rekaman-side-by-side.png) | 15.029 | 0.0 |
| guru/07-menu-lainnya | [PNG](implementation/guru/ringkasan/07-menu-lainnya.png) | [Side-by-side](comparison/guru/07-menu-lainnya-side-by-side.png) | 7.111 | 0.0 |
| guru/08-profil-guru | [PNG](implementation/guru/akun/08-profil-guru-viewport.png) | [Side-by-side](comparison/guru/08-profil-guru-side-by-side.png) | 8.012 | 0.0 |
| guru/09-formulir | [PNG](implementation/guru/siswa/09-formulir-viewport.png) | [Side-by-side](comparison/guru/09-formulir-side-by-side.png) | 18.65 | 0.0 |
| siswa/01-login-siswa | [PNG](implementation/siswa/akun/01-login-siswa-viewport.png) | [Side-by-side](comparison/siswa/01-login-siswa-side-by-side.png) | 12.894 | 0.0 |
| siswa/02-beranda | [PNG](implementation/siswa/beranda/02-beranda-viewport.png) | [Side-by-side](comparison/siswa/02-beranda-side-by-side.png) | 14.784 | 0.0 |
| siswa/03-daftar-latihan | [PNG](implementation/siswa/belajar/03-daftar-latihan-viewport.png) | [Side-by-side](comparison/siswa/03-daftar-latihan-side-by-side.png) | 14.685 | 0.0 |
| siswa/04-kenali-huruf | [PNG](implementation/siswa/belajar/04-kenali-huruf-viewport.png) | [Side-by-side](comparison/siswa/04-kenali-huruf-side-by-side.png) | 13.362 | 0.0 |
| siswa/05-pengerjaan-latihan | [PNG](implementation/siswa/belajar/05-pengerjaan-latihan.png) | [Side-by-side](comparison/siswa/05-pengerjaan-latihan-side-by-side.png) | 13.396 | 0.0 |
| siswa/06-kemajuan | [PNG](implementation/siswa/perkembangan/06-kemajuan-viewport.png) | [Side-by-side](comparison/siswa/06-kemajuan-side-by-side.png) | 11.97 | 0.0 |
| siswa/07-profil | [PNG](implementation/siswa/akun/07-profil-viewport.png) | [Side-by-side](comparison/siswa/07-profil-side-by-side.png) | 7.179 | 0.0 |

Pemeriksaan aktual: 48 checksum referensi sesuai, 52 checksum audio Sofia tidak berubah, 31 route masih terdaftar, 17 capture berhasil, font bundel sesuai sumber. Capture mencatat 1 pembatalan navigasi dokumen (`ERR_ABORTED`, canceled=true) saat harness menavigasi ulang ke ukuran mobile; tidak ada kegagalan aset/jaringan lain atau kegagalan capture. Data event mentah tetap disimpan di audit.json.

`py_compile` dan `git diff --check` dijalankan untuk perubahan tooling/dokumentasi. Analyzer, build baru, seluruh tes aplikasi, dan tes audio tidak diulang karena tidak ada kode aplikasi atau aset produksi berubah. Tidak ada pengujian perangkat mobile fisik baru.

Untuk mengidentifikasi dan mengganti font asli dengan pasti diperlukan source desain/CSS atau nama font beserta sumber lisensinya. Sampai bukti itu tersedia, mengubah ukuran, spacing, atau font berdasarkan tebakan akan melanggar ketentuan mempertahankan komposisi.

Regenerasi audit/render: `python tool/audit_reference_font.py` dari folder mobile, dengan server lokal `python tool/audio_test_server.py` aktif dan dependensi capture existing tersedia. `--report-only` menyusun ulang laporan dari hasil capture tanpa menjalankan browser.
