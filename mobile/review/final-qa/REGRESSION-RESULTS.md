# Regresi final dan perlindungan aset

| Pemeriksaan final | Hasil | Bukti |
| --- | --- | --- |
| Analyzer | PASS | analyze-final.log |
| Suite Flutter | 117 PASS,0 FAIL | tests-final.log |
| UI setelah pembatasan flex khusus teks besar | 18 PASS,0 FAIL (overlap) | visual-protection-regression.log |
| Matriks route/responsive | 248 PASS,0 FAIL | responsive-results.json |
| API HTTP suite | PASS | api-http-final.log / api-http-results.json |
| Ownership/retention/AI/FFprobe | 4 suite PASS | log final masing-masing |
| Web release | PASS build | build-web.log |
| APK debug | PASS build | build-apk.log |
| Audio | 52 SHA identik source/web/APK | protection-results.json / audio-sha256.json |
| Fonts/art/tokens/schema/inventory | Tidak ada diff tracked | protection-results.json |
| Native device / release signing | SKIP runtime; konfigurasi signing debug tetap | devices.log; tidak siap publikasi APK produksi |

Perubahan aplikasi: `login_page.dart`, `student_diagnostic_page.dart`, `student_practice_pages.dart`, `student_progress_page.dart`, `question_audio_button.dart`, `student_demo_store.dart`, `dashboard_page.dart`, `teacher_widgets.dart`, `reports_page.dart`. Perubahan backend terbatas `RecordingController.php` (penemuan executable FFprobe). Test tambahan: `final_qa_responsive_test.dart`, `final_qa_accessibility_test.dart`, `final_qa_reports_test.dart`, regresi pada widget/account_load, dan `api/tests/recording_probe.php`. Tooling QA ada di `tool/final_qa_*.py/php`; capture harness kini menerima URL build yang dikonfigurasi.

Tidak ada regenerasi/penggantian MP3, perubahan provider/model/pitch/rate/volume, SQL/schema/migrasi baru, logo/ilustrasi/font/token desain, atau route yang dihapus. Konfigurasi `.env` pengguna tidak diedit; seluruh override backend hanya environment proses QA. Private recording sintetis yang dibuat pengujian bukan audio Sofia dan hanya terkait database QA.

Bugfixed tidak sama dengan seluruh produk selesai: gate persistensi administrasi dan diagnostik UI/API tetap gagal, dan pipeline perekaman native belum tersedia. Sebelum rilis operasional, hubungkan ketiga alur, ulang uji dua perangkat/role pada database uji, selesaikan kontras state hasil, dan jalankan screen reader serta runtime Android/iOS. Tidak ada klaim regression-free terhadap state yang berstatus SKIP.
