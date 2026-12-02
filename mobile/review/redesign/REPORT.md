# BACATEPAT - implementasi referensi mobile

> Laporan ini menyimpan baseline sebelum refinement lanjutan. Hasil terbaru dan perbandingan sebelum/sesudah tersedia pada [final/REPORT.md](final/REPORT.md).

Desain diterapkan pada 17 halaman/state referensi. Seluruh 31 route existing tetap tersedia: 19 Guru, 11 Siswa, dan pembuka. Tidak ada halaman referensi yang belum dipetakan. Hasil belum dinyatakan pixel-perfect; selisih yang tersisa tercatat di bawah.

## Sumber dan bukti

- `designbaru`: 48 PNG, terdiri dari 17 halaman penuh, 17 ekspor viewport, 12 detail komponen, dan 2 contact sheet. Tidak terdapat source Figma, font, SVG, logo, atau ilustrasi terpisah.
- `reference/`: salinan referensi asli. `baseline/`: 116 screenshot aplikasi sebelum perubahan.
- `implementation/`: 32 screenshot halaman/state yang mencakup seluruh 31 route; 19 screenshot viewport pendamping. PNG aktual dari Flutter Web release, Chrome, 390 x 844 logical pixels, DPR 2. Halaman panjang disusun dari potongan hasil scroll aktual.
- `interaction/`: filter vokal, filter konsonan, dan dialog kata sandi Guru.
- `comparison/`: 17 side-by-side, 17 overlay, contact sheet final, dan metrik. `diff/`: 17 difference images.
- Screenshot memakai akun demo existing. Tidak ada data produksi, perubahan database, atau UI tiruan. Konten statistik demo tidak semuanya sama dengan angka ilustratif pada desain.

## Implementasi dan batas kesamaan visual

Palet siswa: `#197468`, `#0D5750`, `#FBF8EF`, `#193E44`, `#DCEFE7`, `#F4B934`. Palet Guru: `#315F92`, `#F4F7FC`, `#F49A43`. Teks sekunder/placeholder memakai `#566E73`, sedikit lebih gelap daripada referensi untuk kontras minimal 4.5:1 pada kanvas dan mint. Label kuning kecil pada hero beranda diperterang menjadi `#FFEAA7` untuk kontras.

Header utama 88 logical pixels; navigasi bawah 80; padding halaman 20/28; panel memakai radius 8/28/8/8. Komponen merek, navigasi, panel, filter, tombol, baris materi, siswa, kelas, dan profil dipakai bersama. Nunito Sans dan Andika memakai aset terbundel existing. Font asli desain tidak disertakan sehingga bentuk dan metrik huruf belum identik. Ikon outline memakai dependency Material existing; source icon set referensi tidak tersedia.

Logo buku direkonstruksi dengan CustomPainter berdasarkan PNG referensi, bukan ikon generik. Ilustrasi buku, avatar, dan gambar stimulus menggunakan painter/widget nyata. Ikon launcher web/Android/iOS dan splash memakai bentuk merek yang sama; ekspor ulang melalui `tool/export_reference_brand.py`. Detail kurva/ilustrasi masih dapat berbeda karena source vector asli tidak tersedia.

Login, beranda, daftar latihan, Kenali Huruf, latihan, kemajuan, profil, ringkasan Guru, siswa, kelas, materi, evaluasi, menu lainnya, serta formulir menggunakan komposisi baru. Halaman tanpa referensi memakai tema, header, navigasi, dan panel yang sama.

Perbedaan yang sengaja dipertahankan untuk menjaga fungsi:

- Kontrol pengelolaan lama, rekomendasi, riwayat, dan profil lengkap tersedia dalam bagian tambahan yang dapat dibuka. Karena itu tinggi halaman penuh dapat melebihi referensi.
- Formulir siswa tetap memuat username, kata sandi, wali, dan persetujuan; tidak diganti menjadi tiga field generik. Validasi dan penyimpanan tetap memakai implementasi existing.
- Evaluasi tetap menyediakan ketepatan, kelancaran 0-100, komentar, saran, dan persetujuan. Pilihan kelancaran 1-4 mengisi field existing menjadi 25/50/75/100. Kontrol rekaman Guru tetap simulasi sebagaimana implementasi sebelumnya, dan diberi label yang jelas.
- Retensi rekaman tetap mengikuti batas existing 90-180 hari; contoh 30 hari pada desain tidak diterapkan dengan mengubah aturan bisnis.
- Skor, status dukungan, jumlah soal, isi pilihan, kategori, dan hasil belajar mengikuti data sebenarnya. Durasi materi, tanggal pengiriman, nilai contoh, dan waktu belajar tidak dikarang untuk menyerupai screenshot.
- Stimulus gambar dan feedback latihan tetap tersedia. Judul, subtitle, dan posisi elemen menyesuaikan panjang data, ukuran layar, dan text scaling.
- Filter suku kata dan kontrol navigasi existing dipertahankan. Halaman fokus huruf/latihan dan formulir menggunakan tombol kembali tanpa navigasi bawah, sesuai referensi; route dan alur kembali tetap sama.
- Kembali/Batal memiliki tujuan cadangan ke route induk ketika halaman dibuka langsung. Header latihan tetap tersedia saat materi kosong, loading, atau gagal dimuat.

## Verifikasi

- Flutter analyzer: **No issues found** (`analyze.log`).
- Flutter automated tests: **105 passed** (`tests.log`). Termasuk role/auth demo, seluruh route pada lebar 320/390/1280, soal/diagnostik/progres, A-Z, filter, navigasi, keyboard, text scaling 200%, reduced motion, error audio, replay, klik cepat, cleanup, dan kembali dari halaman fokus yang dibuka langsung. Render formulir diperiksa pada seluruh route; tidak semua aksi CRUD diuji melalui UI.
- Build screenshot release: berhasil (`build-capture.log`). Status build utama/native dicatat pada hasil akhir di bawah.
- Pemutaran melalui tombol aplikasi aktual: MP3 huruf dan kata selesai diputar, tidak autoplay, maksimal satu audio aktif, rate/volume tetap 1, dan berhenti setelah pindah halaman. Tidak ada media error (`audio-ui-test.json`). Pengujian ini membuktikan playback teknis, bukan validasi pendengaran baru.
- SHA-256 **52/52 identik** (`audio-before.json`, `audio-after.json`). Tidak ada perubahan aset, katalog/fingerprint, generator, controller, atau player alfabet. Tidak ada perubahan backend/API/database.
- Semua screenshot utama dan dialog tambahan berhasil diambil; manifest mencatat nol kegagalan capture/Flutter error.
- `adb devices -l`: tidak ada perangkat. Pengujian fisik Android/iOS dan build iOS belum dijalankan. Auth ke backend nyata tidak diuji ulang; pengujian login menggunakan mode demo existing.

## Cara memeriksa

Buka [contact sheet](comparison/contact-sheet-final.png), lalu side-by-side dan overlay per halaman pada tabel berikut. MAE adalah rata-rata selisih kanal RGB pada skala 0-255. Kolom piksel berbeda menghitung piksel dengan selisih maksimum kanal >16. Ini **bukan persentase kesamaan**. Empat halaman statis memiliki kondisi data setara; halaman lain mengandung data demo yang berbeda sehingga angka tidak boleh dianggap ukuran fidelitas layout semata. Metrik mentah tersedia di [metrics.json](comparison/metrics.json).

Jalankan aplikasi seperti biasa dari `mobile/` dengan `flutter run -d chrome`. Untuk reproduksi dokumentasi, build target `tool/screenshot_app.dart` dengan base href `/build/visual-capture/`, jalankan server lokal existing pada port 8767, lalu `python tool/capture_redesign.py` dan `python tool/check_redesign_audio_ui.py` memakai environment Python existing.

<!-- GENERATED_RESULTS -->

## Hasil akhir

- Analyzer bersih; **105 tes penuh dan 15 tes UI ulang lulus**. Tes UI ulang dijalankan setelah perubahan visual terakhir.
- Build web utama, target screenshot release, dan APK debug berhasil (`build-web.log`, `build-capture.log`, `build-android.log`). APK tersedia pada `build/app/outputs/flutter-apk/app-debug.apk` dan diperiksa sebagai arsip valid dengan 52 aset audio identik.
- Pemeriksaan Chrome aktual: tidak autoplay; MP3 huruf/kata selesai; replay/klik cepat tidak bertumpuk; cleanup perpindahan halaman; kembali dari route fokus; navigasi menu Guru.
- Build Android sebelumnya sempat berhenti karena DartWorker tidak dapat membuat thread. Pengulangan dilakukan dengan pembatasan worker Gradle. Peringatan kompatibilitas Kotlin dari flutter_tts existing tidak diatasi dengan mengganti dependency audio.
- Cakupan: **31 route, 32 screenshot halaman/state, 19 viewport pendamping, 3 state interaksi tambahan**. Tidak ada route yang belum berhasil dicapture. Semua screenshot memakai viewport yang sama dan tidak mencatat error render/network.
- **52/52 MP3 identik** dengan baseline pada source, bundle web, dan APK. Playback teknis diuji; tidak ada klaim validasi pendengaran baru.

## Perbandingan 17 halaman/state

| Role / halaman | Route | Bukti | MAE | Piksel berbeda >16 | Selisih tersisa |
|---|---|---|---:|---:|---|
| public / 01-pembuka | `/welcome` | [aktual](implementation/public/akun/01-pembuka.png) / [sejajar](comparison/public/01-pembuka-side-by-side.png) / [overlay](comparison/public/01-pembuka-overlay.png) / [diff](diff/public/01-pembuka.png) | 25.258 | 18.51% | Proporsi ilustrasi buku, lingkaran, dan metrik font belum identik. |
| guru / 01-login-guru | `/guru/login` | [aktual](implementation/guru/akun/01-login-guru-viewport.png) / [sejajar](comparison/guru/01-login-guru-side-by-side.png) / [overlay](comparison/guru/01-login-guru-overlay.png) / [diff](diff/guru/01-login-guru.png) | 24.308 | 16.77% | Metrik font/jarak; kontrol login existing tetap tersedia di bagian bawah. |
| guru / 02-ringkasan | `/guru` | [aktual](implementation/guru/ringkasan/02-ringkasan-viewport.png) / [sejajar](comparison/guru/02-ringkasan-side-by-side.png) / [overlay](comparison/guru/02-ringkasan-overlay.png) / [diff](diff/guru/02-ringkasan.png) | 14.246 | 18.21% | Nilai/status aktual berbeda; jarak panel dan tipografi masih berbeda. |
| guru / 03-data-siswa | `/guru/siswa` | [aktual](implementation/guru/siswa/03-data-siswa.png) / [sejajar](comparison/guru/03-data-siswa-side-by-side.png) / [overlay](comparison/guru/03-data-siswa-overlay.png) / [diff](diff/guru/03-data-siswa.png) | 12.663 | 13.28% | Status mengikuti riwayat sebenarnya; pengelolaan tambahan tetap tersedia. |
| guru / 04-data-kelas | `/guru/kelas` | [aktual](implementation/guru/kelas/04-data-kelas.png) / [sejajar](comparison/guru/04-data-kelas-side-by-side.png) / [overlay](comparison/guru/04-data-kelas-overlay.png) / [diff](diff/guru/04-data-kelas.png) | 14.351 | 9.37% | Rata-rata kelas memakai data sebenarnya; jarak dan bentuk baris belum identik. |
| guru / 05-bank-materi | `/guru/materi` | [aktual](implementation/guru/materi/05-bank-materi-viewport.png) / [sejajar](comparison/guru/05-bank-materi-side-by-side.png) / [overlay](comparison/guru/05-bank-materi-overlay.png) / [diff](diff/guru/05-bank-materi.png) | 17.762 | 17.80% | Filter suku kata dan isi/urutan materi existing dipertahankan. |
| guru / 06-evaluasi-rekaman | `/guru/rekaman` | [aktual](implementation/guru/evaluasi/06-evaluasi-rekaman-viewport.png) / [sejajar](comparison/guru/06-evaluasi-rekaman-side-by-side.png) / [overlay](comparison/guru/06-evaluasi-rekaman-overlay.png) / [diff](diff/guru/06-evaluasi-rekaman.png) | 16.393 | 15.59% | Player Guru masih simulasi existing; field ketepatan/saran/persetujuan menambah tinggi. |
| guru / 07-menu-lainnya | `/guru` | [aktual](implementation/guru/ringkasan/07-menu-lainnya.png) / [sejajar](comparison/guru/07-menu-lainnya-side-by-side.png) / [overlay](comparison/guru/07-menu-lainnya-overlay.png) / [diff](diff/guru/07-menu-lainnya.png) | 10.349 | 9.59% | Ikon Material dan jarak baris berbeda; badge memakai jumlah rekaman aktual. |
| guru / 08-profil-guru | `/guru/profil` | [aktual](implementation/guru/akun/08-profil-guru-viewport.png) / [sejajar](comparison/guru/08-profil-guru-side-by-side.png) / [overlay](comparison/guru/08-profil-guru-overlay.png) / [diff](diff/guru/08-profil-guru.png) | 11.501 | 9.91% | Email dan retensi 90-180 hari mengikuti aplikasi; pengeditan profil tetap tersedia. |
| guru / 09-formulir | `/guru/siswa/form` | [aktual](implementation/guru/siswa/09-formulir-viewport.png) / [sejajar](comparison/guru/09-formulir-side-by-side.png) / [overlay](comparison/guru/09-formulir-overlay.png) / [diff](diff/guru/09-formulir.png) | 18.693 | 18.20% | Field wajib username/kata sandi/wali/persetujuan dipertahankan; bukan formulir tiga field contoh. |
| siswa / 01-login-siswa | `/siswa/login` | [aktual](implementation/siswa/akun/01-login-siswa-viewport.png) / [sejajar](comparison/siswa/01-login-siswa-side-by-side.png) / [overlay](comparison/siswa/01-login-siswa-overlay.png) / [diff](diff/siswa/01-login-siswa.png) | 25.617 | 16.72% | Metrik font/jarak; kontrol login existing tetap tersedia di bagian bawah. |
| siswa / 02-beranda | `/siswa` | [aktual](implementation/siswa/beranda/02-beranda-viewport.png) / [sejajar](comparison/siswa/02-beranda-side-by-side.png) / [overlay](comparison/siswa/02-beranda-overlay.png) / [diff](diff/siswa/02-beranda.png) | 28.610 | 20.71% | Judul materi/data aktual dan ilustrasi avatar berbeda; durasi contoh tidak dikarang. |
| siswa / 03-daftar-latihan | `/siswa/latihan` | [aktual](implementation/siswa/belajar/03-daftar-latihan-viewport.png) / [sejajar](comparison/siswa/03-daftar-latihan-side-by-side.png) / [overlay](comparison/siswa/03-daftar-latihan-overlay.png) / [diff](diff/siswa/03-daftar-latihan.png) | 27.554 | 20.57% | Deskripsi hero ditata agar terbaca; filter suku kata dan detail tambahan dipertahankan. |
| siswa / 04-kenali-huruf | `/siswa/latihan/kenali-huruf` | [aktual](implementation/siswa/belajar/04-kenali-huruf.png) / [sejajar](comparison/siswa/04-kenali-huruf-side-by-side.png) / [overlay](comparison/siswa/04-kenali-huruf-overlay.png) / [diff](diff/siswa/04-kenali-huruf.png) | 38.142 | 28.14% | Font Andika, ilustrasi apel, tinggi stage, dan jarak kontrol belum identik. |
| siswa / 05-pengerjaan-latihan | `/siswa/latihan/kerjakan` | [aktual](implementation/siswa/belajar/05-pengerjaan-latihan.png) / [sejajar](comparison/siswa/05-pengerjaan-latihan-side-by-side.png) / [overlay](comparison/siswa/05-pengerjaan-latihan-overlay.png) / [diff](diff/siswa/05-pengerjaan-latihan.png) | 16.246 | 12.88% | Materi kata Buku memiliki tiga pilihan/satu soal; stimulus gambar existing dipertahankan. |
| siswa / 06-kemajuan | `/siswa/perkembangan` | [aktual](implementation/siswa/perkembangan/06-kemajuan-viewport.png) / [sejajar](comparison/siswa/06-kemajuan-side-by-side.png) / [overlay](comparison/siswa/06-kemajuan-overlay.png) / [diff](diff/siswa/06-kemajuan.png) | 15.980 | 28.39% | Baseline/streak aktual kosong, bukan nilai ilustratif; filter dan riwayat dipertahankan. |
| siswa / 07-profil | `/siswa/profil` | [aktual](implementation/siswa/akun/07-profil-viewport.png) / [sejajar](comparison/siswa/07-profil-side-by-side.png) / [overlay](comparison/siswa/07-profil-overlay.png) / [diff](diff/siswa/07-profil.png) | 10.774 | 9.37% | Data akun dan pengaturan tambahan dipertahankan; metrik font/jarak berbeda. |

## Route tambahan tanpa referensi khusus

| Role | Route | Screenshot aktual |
|---|---|---|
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

## State interaksi tambahan

- [alphabet-vowels](interaction/siswa/belajar/alphabet-vowels.png) - `/siswa/latihan/kenali-huruf`
- [alphabet-consonants](interaction/siswa/belajar/alphabet-consonants.png) - `/siswa/latihan/kenali-huruf`
- [teacher-password-dialog](interaction/guru/akun/teacher-password-dialog.png) - `/guru/profil`

## File implementasi

Komponen reusable memusatkan merek, panel, navigasi, baris pembelajaran, profil, dan gambar soal. Halaman memakai komponen tersebut; pemuatan data, API, sesi, dan katalog audio tetap menggunakan implementasi existing.

- [lib/app/app.dart](../../lib/app/app.dart)
- [lib/app/role_selection_page.dart](../../lib/app/role_selection_page.dart)
- [lib/core/components/baca_button.dart](../../lib/core/components/baca_button.dart)
- [lib/core/components/baca_tepat_mark.dart](../../lib/core/components/baca_tepat_mark.dart)
- [lib/core/components/reference_design.dart](../../lib/core/components/reference_design.dart)
- [lib/core/components/reference_learning.dart](../../lib/core/components/reference_learning.dart)
- [lib/core/components/reference_navigation.dart](../../lib/core/components/reference_navigation.dart)
- [lib/core/components/reference_profile.dart](../../lib/core/components/reference_profile.dart)
- [lib/core/components/reference_question_picture.dart](../../lib/core/components/reference_question_picture.dart)
- [lib/core/components/reference_teacher_rows.dart](../../lib/core/components/reference_teacher_rows.dart)
- [lib/core/theme/app_theme.dart](../../lib/core/theme/app_theme.dart)
- [lib/core/theme/app_tokens.dart](../../lib/core/theme/app_tokens.dart)
- [lib/features/auth/login_page.dart](../../lib/features/auth/login_page.dart)
- [lib/features/student/alphabet/alphabet_page.dart](../../lib/features/student/alphabet/alphabet_page.dart)
- [lib/features/student/audio/student_audio_page.dart](../../lib/features/student/audio/student_audio_page.dart)
- [lib/features/student/dashboard/student_dashboard_page.dart](../../lib/features/student/dashboard/student_dashboard_page.dart)
- [lib/features/student/practice/student_practice_pages.dart](../../lib/features/student/practice/student_practice_pages.dart)
- [lib/features/student/progress/student_progress_page.dart](../../lib/features/student/progress/student_progress_page.dart)
- [lib/features/student/question_audio_button.dart](../../lib/features/student/question_audio_button.dart)
- [lib/features/student/student_shell.dart](../../lib/features/student/student_shell.dart)
- [lib/features/student/student_widgets.dart](../../lib/features/student/student_widgets.dart)
- [lib/features/teacher/audio_review/audio_review_page.dart](../../lib/features/teacher/audio_review/audio_review_page.dart)
- [lib/features/teacher/classes/classes_page.dart](../../lib/features/teacher/classes/classes_page.dart)
- [lib/features/teacher/dashboard/dashboard_page.dart](../../lib/features/teacher/dashboard/dashboard_page.dart)
- [lib/features/teacher/materials/materials_pages.dart](../../lib/features/teacher/materials/materials_pages.dart)
- [lib/features/teacher/profile/profile_page.dart](../../lib/features/teacher/profile/profile_page.dart)
- [lib/features/teacher/students/students_pages.dart](../../lib/features/teacher/students/students_pages.dart)
- [lib/features/teacher/teacher_shell.dart](../../lib/features/teacher/teacher_shell.dart)
- [lib/features/teacher/teacher_widgets.dart](../../lib/features/teacher/teacher_widgets.dart)
- [test/adaptive_learning_pages_test.dart](../../test/adaptive_learning_pages_test.dart)
- [test/alphabet_test.dart](../../test/alphabet_test.dart)
- [test/student_practice_integration_test.dart](../../test/student_practice_integration_test.dart)
- [test/widget_test.dart](../../test/widget_test.dart)
- [tool/capture_mobile_screens.py](../../tool/capture_mobile_screens.py)
- [tool/capture_redesign.py](../../tool/capture_redesign.py)
- [tool/check_redesign_audio_ui.py](../../tool/check_redesign_audio_ui.py)
- [tool/export_reference_brand.py](../../tool/export_reference_brand.py)
- [tool/screenshot_app.dart](../../tool/screenshot_app.dart)

Aset merek turunan diperbarui pada `web/icons`, `web/favicon.png`, `web/manifest.json`, resource launcher/splash Android, AppIcon/LaunchImage iOS, dan `LaunchScreen.storyboard`. Tidak ada dependency baru.

Batas akhir: belum pixel-perfect karena font/vector asli tidak tersedia dan beberapa geometri/jarak masih berbeda. Perangkat fisik, browser Edge, build iOS, serta autentikasi backend nyata belum diuji pada tahap ini.
