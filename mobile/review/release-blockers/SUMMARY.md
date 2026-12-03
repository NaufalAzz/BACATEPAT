# Resolve Release Blockers - BACATEPAT

3 Desember 2026. **Belum dinyatakan siap rilis lintas platform.** Integrasi web/backend lulus pemeriksaan yang dijalankan; verifikasi recording native dan iOS masih terhalang lingkungan.

Gate fungsional: **11 PASS / 0 FAIL / 7 SKIP** ([rincian](gate-results.json)). Terpisah dari gate aplikasi, **dua percobaan boot emulator gagal sebelum aplikasi dijalankan**. SKIP tidak dihitung sebagai PASS.

| Blocker QA sebelumnya | Perbaikan dan hasil |
| --- | --- |
| H01: administrasi hanya store lokal | Form dan mutasi produksi memakai API, refresh cache, validasi server, loading/error, serta perlindungan submit ganda. Simpan siswa terbukti bertahan setelah reload/login ulang. PASS web/API. |
| H02: diagnostik aktif tidak muncul | UI memakai endpoint aktif, snapshot soal, jawaban, dan penyelesaian server. Tidak membutuhkan kunci jawaban di client. PASS web/API. |
| H03: rekaman/evaluasi simulasi | Capture mikrofon nyata, WAV lokal sementara, replay, upload privat, dan penilaian guru aktual. PASS Chrome/Edge dengan input sintetis; native SKIP. |

- Flutter **130 PASS / 0 FAIL**, termasuk 248 render (31 route x 8 konfigurasi) dan 12 sampel guideline semantics. Analyzer bersih; PHP lint 10/10.
- UI Chrome **22 PASS**, Edge **5 PASS**. Kontrak API **39 PASS**; transaksi/ownership tambahan **17 PASS**; alur HTTP existing PASS dengan 93 request tercatat (termasuk respons negatif yang diharapkan/retry).
- Web release aplikasi utama dan APK debug QA berhasil. APK adalah bukti kompilasi, belum bukti runtime Android.
- **52 SHA-256 Sofia identik** pada source, web utama, web E2E, dan APK. Logo, Arimo, ilustrasi, token, dan definisi 31 route tetap.
- Satu migrasi minimal: `students.teacher_support_required`, default false. Hanya diterapkan ke database QA port 3308; database pengguna dan `.env` tidak diubah. Jalankan migrasi pada DB tujuan sebelum memakai backend baru.

Bukti: [Integrasi](INTEGRATION-RESULTS.md), [Recording](RECORDING-TESTS.md), [Regresi](REGRESSION-RESULTS.md). Screenshot [recording aktual](evidence/recording-actual.png) memakai input WAV sintetis melalui mikrofon browser, bukan rekaman suara manusia.
