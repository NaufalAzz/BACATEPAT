# BACATEPAT - refinement visual

Referensi: 17 PNG viewport asli `designbaru`, Chrome 390 x 844 logical pixels, DPR 2. Semua bukti berasal dari widget Flutter aktual, bukan gambar halaman sebagai UI.

## Perubahan nyata

- Audit individual meliputi seluruh 17 referensi; palet hasil pengukuran tersedia pada `reference-audit.json`.
- Logo/wordmark, ilustrasi buku, avatar, apel, sembilan ikon navigasi, lima ikon menu, ikon akun/arrow dan waveform diekstrak dari PNG 2x asli. Label, field, kontrol, huruf dinamis dan layout tetap widget.
- Kepadatan kontrol ditetapkan standard agar rendering web mobile tidak menyusut mengikuti platform desktop. Ukuran field/CTA, judul, tab kelas, baris tabel, toggle, dan komposisi hero dikoreksi.
- Font Nunito/Andika pada area referensi diganti Arimo setelah perbandingan metrik glyph lokal. Arimo kompatibel metrik Arial; font asli tidak dapat diidentifikasi secara pasti dari PNG. Tidak ada klaim bahwa Arimo adalah font source desain.
- UTF-8 label dan separator diperiksa; tidak ada perubahan audio, backend, database atau rute.

## Bukti sebelum dan sesudah

17/17 halaman memiliki MAE lebih rendah dibanding hasil redesign sebelumnya. Angka ini bukan skor kesamaan. Perbedaan data/statistik/field wajib juga dihitung oleh diff; penurunan MAE tidak membuktikan pixel-perfect.

[Contact sheet seluruh halaman](contact-sheet-all-pages.png) - [Contact sheet 17 perbandingan](contact-sheet-reference.png)

| Halaman | Koreksi | MAE sebelum / sesudah | Bukti | Selisih yang masih ada |
|---|---|---:|---|---|
| public/01-pembuka | Ilustrasi buku/ring dan logo asli 2x; ukuran judul, sentence case, CTA beralas solid, palet. | 25.258 / 12.773 | [sebelum/sesudah](before-after/public/01-pembuka.png) / [sejajar](comparison/public/01-pembuka-side-by-side.png) / [overlay](comparison/public/01-pembuka-overlay.png) / [diff](diff/public/01-pembuka.png) | Font source tidak tersedia; Arimo dipakai sebagai padanan metrik Arial. |
| guru/01-login-guru | Logo asli; kepadatan standar; heading 36, label 16, field/tombol dan jarak vertikal. | 24.308 / 13.358 | [sebelum/sesudah](before-after/guru/01-login-guru.png) / [sejajar](comparison/guru/01-login-guru-side-by-side.png) / [overlay](comparison/guru/01-login-guru-overlay.png) / [diff](diff/guru/01-login-guru.png) | Font asli tidak disertakan; kontrol simulasi lama dipertahankan di bawah halaman. |
| guru/02-ringkasan | Logo/ikon asli, palet presisi, metrik font, ukuran kontrol, notice dan panel bersama. | 14.246 / 11.147 | [sebelum/sesudah](before-after/guru/02-ringkasan.png) / [sejajar](comparison/guru/02-ringkasan-side-by-side.png) / [overlay](comparison/guru/02-ringkasan-overlay.png) / [diff](diff/guru/02-ringkasan.png) | Data skor/aktivitas berbeda dari ilustrasi; ringkasan existing mencakup semua kelas. |
| guru/03-data-siswa | Tab bergaris; kotak pencarian/tombol setinggi referensi; baris persegi, avatar dan badge. | 12.663 / 7.698 | [sebelum/sesudah](before-after/guru/03-data-siswa.png) / [sejajar](comparison/guru/03-data-siswa-side-by-side.png) / [overlay](comparison/guru/03-data-siswa-overlay.png) / [diff](diff/guru/03-data-siswa.png) | Status sebenarnya mengikuti riwayat; contoh Maju tidak direkayasa. |
| guru/04-data-kelas | Kanvas transparan, pemisah baris, bentuk blok kelas, ukuran tombol dan heading. | 14.351 / 7.937 | [sebelum/sesudah](before-after/guru/04-data-kelas.png) / [sejajar](comparison/guru/04-data-kelas-side-by-side.png) / [overlay](comparison/guru/04-data-kelas-overlay.png) / [diff](diff/guru/04-data-kelas.png) | Nilai rata-rata berasal dari riwayat aktual; kontrol CRUD tetap tersedia. |
| guru/05-bank-materi | Baris tabel persegi tanpa jarak antarkartu, skala glyph/teks dan logo asli. | 17.762 / 12.619 | [sebelum/sesudah](before-after/guru/05-bank-materi.png) / [sejajar](comparison/guru/05-bank-materi-side-by-side.png) / [overlay](comparison/guru/05-bank-materi-overlay.png) / [diff](diff/guru/05-bank-materi.png) | Kategori suku kata serta urutan/judul materi existing dipertahankan. |
| guru/06-evaluasi-rekaman | Hierarki rubric, padding panel, consent dipindahkan ke bagian existing, header dan tipografi. | 16.393 / 15.029 | [sebelum/sesudah](before-after/guru/06-evaluasi-rekaman.png) / [sejajar](comparison/guru/06-evaluasi-rekaman-side-by-side.png) / [overlay](comparison/guru/06-evaluasi-rekaman-overlay.png) / [diff](diff/guru/06-evaluasi-rekaman.png) | Rekaman Guru masih simulasi existing; field ketepatan/kelancaran/saran wajib tetap ada. |
| guru/07-menu-lainnya | Lima baris sesuai referensi, divider/tinggi baris, avatar membuka profil existing. | 10.349 / 7.111 | [sebelum/sesudah](before-after/guru/07-menu-lainnya.png) / [sejajar](comparison/guru/07-menu-lainnya-side-by-side.png) / [overlay](comparison/guru/07-menu-lainnya-overlay.png) / [diff](diff/guru/07-menu-lainnya.png) | Font asli tidak disertakan; ikon menu memakai potongan artwork asli 2x. |
| guru/08-profil-guru | Metrik nama/label, toggle tanpa outline tebal, panel, logo/ikon navigasi asli. | 11.501 / 8.012 | [sebelum/sesudah](before-after/guru/08-profil-guru.png) / [sejajar](comparison/guru/08-profil-guru-side-by-side.png) / [overlay](comparison/guru/08-profil-guru-overlay.png) / [diff](diff/guru/08-profil-guru.png) | Retensi 90-180 hari dan identitas akun mengikuti aturan/data existing. |
| guru/09-formulir | Nama dan kelas ditampilkan terlebih dahulu; palet/font/field/header dikoreksi; field wajib tetap dirender. | 18.693 / 18.650 | [sebelum/sesudah](before-after/guru/09-formulir.png) / [sejajar](comparison/guru/09-formulir-side-by-side.png) / [overlay](comparison/guru/09-formulir-overlay.png) / [diff](diff/guru/09-formulir.png) | Username, kata sandi, wali dan dua persetujuan wajib membuat formulir lebih tinggi. |
| siswa/01-login-siswa | Logo asli, font/label/field berukuran referensi; kepadatan standar dan alas tombol. | 25.617 / 12.894 | [sebelum/sesudah](before-after/siswa/01-login-siswa.png) / [sejajar](comparison/siswa/01-login-siswa-side-by-side.png) / [overlay](comparison/siswa/01-login-siswa-overlay.png) / [diff](diff/siswa/01-login-siswa.png) | Font asli tidak disertakan; kontrol simulasi tetap tersedia di bawah. |
| siswa/02-beranda | Avatar dan logo asli; skala greeting/hero/teks/kartu, navigasi asli dan palet. | 28.610 / 14.784 | [sebelum/sesudah](before-after/siswa/02-beranda.png) / [sejajar](comparison/siswa/02-beranda-side-by-side.png) / [overlay](comparison/siswa/02-beranda-overlay.png) / [diff](diff/siswa/02-beranda.png) | Data judul, durasi dan hasil belajar mengikuti data aktual; tidak diisi angka desain. |
| siswa/03-daftar-latihan | Hero dua area sesuai referensi, filter persegi, glyph dan kartu lebih besar. | 27.554 / 14.685 | [sebelum/sesudah](before-after/siswa/03-daftar-latihan.png) / [sejajar](comparison/siswa/03-daftar-latihan-side-by-side.png) / [overlay](comparison/siswa/03-daftar-latihan-overlay.png) / [diff](diff/siswa/03-daftar-latihan.png) | Deskripsi tetap terbaca; kategori/urutan materi existing dipertahankan. |
| siswa/04-kenali-huruf | Glyph memakai metrik Arial-compatible, apel asli 2x, ukuran stage/teks/spacing dan palet. | 38.142 / 13.362 | [sebelum/sesudah](before-after/siswa/04-kenali-huruf.png) / [sejajar](comparison/siswa/04-kenali-huruf-side-by-side.png) / [overlay](comparison/siswa/04-kenali-huruf-overlay.png) / [diff](diff/siswa/04-kenali-huruf.png) | Font asli tidak tersedia. MP3, controller, fingerprint dan single playback tetap identik. |
| siswa/05-pengerjaan-latihan | Tipografi, kepadatan tombol, logo fokus dan palet diperbaiki. | 16.246 / 13.396 | [sebelum/sesudah](before-after/siswa/05-pengerjaan-latihan.png) / [sejajar](comparison/siswa/05-pengerjaan-latihan-side-by-side.png) / [overlay](comparison/siswa/05-pengerjaan-latihan-overlay.png) / [diff](diff/siswa/05-pengerjaan-latihan.png) | Bank soal existing berisi tiga pilihan dan stimulus wajib; desain berisi empat pilihan tanpa gambar. |
| siswa/06-kemajuan | Palet banner, font/panel/toggle/navigasi; filter dipindahkan ke bagian yang dapat dibuka. | 15.980 / 11.970 | [sebelum/sesudah](before-after/siswa/06-kemajuan.png) / [sejajar](comparison/siswa/06-kemajuan-side-by-side.png) / [overlay](comparison/siswa/06-kemajuan-overlay.png) / [diff](diff/siswa/06-kemajuan.png) | Data demo belum memiliki baseline/durasi desain; skor tidak diubah menjadi waktu belajar. |
| siswa/07-profil | Metrik profil, switch, label dan panel; logo/ikon navigasi asli. | 10.774 / 7.179 | [sebelum/sesudah](before-after/siswa/07-profil.png) / [sejajar](comparison/siswa/07-profil-side-by-side.png) / [overlay](comparison/siswa/07-profil-overlay.png) / [diff](diff/siswa/07-profil.png) | Informasi akun/pengaturan tambahan tetap dapat dibuka. |

## Seluruh route

| Role | Route | Screenshot full-page aktual |
|---|---|---|
| public | `/welcome` | [Pembuka](implementation/public/akun/01-pembuka.png) |
| guru | `/guru/login` | [Login Guru](implementation/guru/akun/01-login-guru.png) |
| guru | `/guru` | [Dashboard](implementation/guru/ringkasan/02-ringkasan.png) |
| guru | `/guru/siswa` | [Data Siswa](implementation/guru/siswa/03-data-siswa.png) |
| guru | `/guru/kelas` | [Data Kelas](implementation/guru/kelas/04-data-kelas.png) |
| guru | `/guru/materi` | [Bank Materi](implementation/guru/materi/05-bank-materi.png) |
| guru | `/guru/rekaman` | [Evaluasi Rekaman](implementation/guru/evaluasi/06-evaluasi-rekaman.png) |
| guru | `/guru` | [Dashboard](implementation/guru/ringkasan/07-menu-lainnya.png) |
| guru | `/guru/profil` | [Profil](implementation/guru/akun/08-profil-guru.png) |
| guru | `/guru/siswa/form` | [Tambah/Ubah Siswa](implementation/guru/siswa/09-formulir.png) |
| siswa | `/siswa/login` | [Login Siswa](implementation/siswa/akun/01-login-siswa.png) |
| siswa | `/siswa` | [Beranda](implementation/siswa/beranda/02-beranda.png) |
| siswa | `/siswa/latihan` | [Latihan Membaca](implementation/siswa/belajar/03-daftar-latihan.png) |
| siswa | `/siswa/latihan/kenali-huruf` | [Kenali Huruf](implementation/siswa/belajar/04-kenali-huruf.png) |
| siswa | `/siswa/latihan/kerjakan` | [Pengerjaan Latihan](implementation/siswa/belajar/05-pengerjaan-latihan.png) |
| siswa | `/siswa/perkembangan` | [Perkembangan Saya](implementation/siswa/perkembangan/06-kemajuan.png) |
| siswa | `/siswa/profil` | [Profil](implementation/siswa/akun/07-profil.png) |
| guru | `/guru/materi/tambah` | [Tambah Materi](implementation/guru/materi/g7-additional-route.png) |
| guru | `/guru/materi/generator` | [Generator Materi AI](implementation/guru/materi/g8-additional-route.png) |
| guru | `/guru/soal` | [Bank Soal](implementation/guru/soal/g9-additional-route.png) |
| guru | `/guru/soal/generator` | [Generator Soal AI](implementation/guru/soal/g10-additional-route.png) |
| guru | `/guru/diagnostik` | [Tes Diagnostik](implementation/guru/diagnostik/g11-additional-route.png) |
| guru | `/guru/diagnostik/hasil` | [Hasil Diagnostik](implementation/guru/diagnostik/g12-additional-route.png) |
| guru | `/guru/siswa/detail` | [Detail Siswa](implementation/guru/siswa/g14-additional-route.png) |
| guru | `/guru/perkembangan` | [Grafik Perkembangan](implementation/guru/laporan/g15-additional-route.png) |
| guru | `/guru/laporan` | [Laporan](implementation/guru/laporan/g16-additional-route.png) |
| guru | `/guru/kelas/form` | [Tambah Kelas](implementation/guru/kelas/g18-additional-route.png) |
| guru | `/guru/diagnostik/tambah` | [Buat Tes Diagnostik](implementation/guru/diagnostik/g19-additional-route.png) |
| siswa | `/siswa/diagnostik` | [Tes Diagnostik](implementation/siswa/belajar/s3-additional-route.png) |
| siswa | `/siswa/latihan/materi` | [Detail Materi](implementation/siswa/belajar/s5-additional-route.png) |
| siswa | `/siswa/rekaman` | [Rekaman Suara](implementation/siswa/belajar/s7-additional-route.png) |
| siswa | `/siswa/evaluasi` | [Hasil Evaluasi](implementation/siswa/perkembangan/s8-additional-route.png) |

## Verifikasi

- Analyzer: bersih. Automated tests: **105 lulus**, dilanjutkan **15 tes UI ulang dan 3 tes kemajuan** setelah penyesuaian akhir. Cakupan termasuk seluruh route 320/390/1280, text scaling, keyboard, reduced motion, filter/replay/cleanup, auth demo dan alur latihan.
- Build web utama, target screenshot release, dan APK debug berhasil. Log tersedia di folder ini.
- 52 SHA-256 MP3 identik pada source, bundle web, dan APK: `audio-verification.json`.
- Capture seluruh 31 route: 32 halaman/state, nol error render/network; screenshot panjang merupakan scroll aktual dengan header/footer sekali.
- Pengujian playback aktual tercatat pada `audio-ui-test.json`; bukan validasi naturalitas suara baru.
- Tidak ada perangkat fisik yang tersedia. Build iOS dan pengujian Android/iOS fisik tidak dijalankan.

## Kendala spesifik

Folder `designbaru` hanya berisi 48 PNG, README dan manifest. `design-pages` juga berisi PNG; source Figma/HTML/CSS/SVG/font tidak ditemukan. Ikon navigasi dan artwork terisolasi dapat dipakai dari raster asli, tetapi source font dan vector aslinya tidak tersedia. Arimo memiliki [lisensi OFL](https://github.com/googlefonts/Arimo); salinan lisensi disertakan pada `assets/fonts/Arimo-OFL.txt`.

State navigasi, role, tab awal, viewport dan huruf A sama. Isi data 13 halaman dinamis berbeda dari ilustrasi desain: skor, histori, kelas, status, jumlah pilihan soal dan retensi mengikuti aplikasi. Tidak ada data ilustratif yang disisipkan ke produksi. Empat halaman statis dapat dibandingkan tanpa perbedaan data. Field wajib dan kontrol existing tetap tersedia.

Teks sekunder memakai `#566D72` dan label kecil pada hero memakai warna lebih terang untuk mempertahankan kontras pengujian. Warna utama/kanvas/panel memakai sampling PNG. Header panjang dapat mengecilkan wordmark/label secara proporsional agar teks lengkap tetap terbaca tanpa overflow.

Hasil tidak dinyatakan pixel-perfect. Tabel mencatat selisih aktual; source font/vector dan data referensi yang tidak tersedia tidak diganti dengan klaim kesamaan.

## File terkait

- Tema dan komponen: `lib/core/theme/app_theme.dart`, `app_tokens.dart`, `lib/core/components/reference_*.dart`, dan `baca_tepat_mark.dart`.
- Pembuka/login: `lib/app/role_selection_page.dart`, `lib/features/auth/login_page.dart`.
- Siswa: `student_shell.dart`, `dashboard/student_dashboard_page.dart`, `practice/student_practice_pages.dart`, `progress/student_progress_page.dart`, `alphabet/alphabet_page.dart`, dan `alphabet_widgets.dart`.
- Guru: `teacher_shell.dart`, `teacher_widgets.dart`, `dashboard/dashboard_page.dart`, `classes/classes_page.dart`, `students/students_pages.dart`, `materials/materials_pages.dart`, dan `audio_review/audio_review_page.dart`.
- Aset: `assets/images/reference/` (25 ekstraksi sumber), `assets/fonts/Arimo-Variable.ttf`, `Arimo-OFL.txt`, `pubspec.yaml`, launcher/splash web/Android/iOS.
- Automation: `tool/extract_reference_assets.py`, `export_reference_brand.py`, `capture_redesign.py`, `check_redesign_audio_ui.py`, dan `finalize_refinement_review.py`.
- Tes UI diperbarui untuk font referensi dan lokasi filter baru tanpa menghapus asersi skor/data: `test/alphabet_test.dart`, `adaptive_learning_pages_test.dart`, dan `widget_test.dart`.

Jalankan dari `mobile/`: `flutter run -d chrome`. Reproduksi capture: build `tool/screenshot_app.dart`, jalankan server lokal existing port 8767, lalu `BACATEPAT_REVIEW_DIR=review/redesign/final` dan `python tool/capture_redesign.py`.
