# Hasil integrasi

Database: `bacatepat_qa_20261203`, MySQL localhost:3308; API localhost:8008. Semua fixture sintetis. Tidak ada layanan AI berbayar dipanggil; worker AI diuji dengan fake HTTP existing.

## Akar masalah dan implementasi

Administrasi sebelumnya mengubah `TeacherDemoStore`/`StudentDemoStore` saja. `AdminApi` kini mengirim mutasi sebelum memuat ulang akun. `apiAction` menyediakan loading, membatasi submit ganda, mempertahankan form pada kegagalan, dan hanya menutup form setelah sukses. Respons mutasi yang sudah dikonfirmasi dipertahankan selama retry refresh pada sesi yang sama.

Mutasi yang dihubungkan: kelas tambah/edit/hapus; siswa tambah/edit/pindah kelas/status/persetujuan/reset password; materi tambah/edit/arsip/publikasi; soal tambah/edit/review/hapus; pembuatan/aktivasi diagnostik; profil/password/retensi; rekomendasi/pendampingan; generator melalui antrean server existing; evaluasi/revisi rekaman; ekspor PDF privat. Preferensi tampilan perangkat tetap memakai mekanisme existing.

Halaman `const` di dalam listener juga menahan refresh tampilan. Factory halaman kini membuat widget baru dengan state yang tetap dipertahankan. Guard role mencegah halaman lama membaca sesi siswa setelah pergantian akun. `AccountRefresh` memuat data saat masuk halaman dan menyediakan pull-to-refresh/error/retry.

Diagnostik siswa sebelumnya memerlukan soal lokal dengan kunci, sedangkan API sengaja tidak membagikan kunci kepada siswa. UI kini memakai kontrak `/siswa/diagnostik/aktif`, `/mulai`, `/hasil/{id}/jawaban`, `/selesai`; nilai/status berasal dari server. Soal lisan memakai konteks attempt/soal aktual. `waiting_teacher` tidak diubah menjadi nilai buatan.

## Backend minimal

- Siswa, kelas, dan consent dari satu form disimpan atomik; kegagalan pemindahan me-rollback perubahan profil. Pergantian nama wali mengosongkan checkbox izin pada UI untuk dikonfirmasi kembali.
- Metadata stimulus, hint, explanation, AI-generated, evaluation ID/revision dan penanda pendampingan masuk katalog akun. Revisi soal yang sudah dirujuk membuat versi baru, menjaga soal dan opsi lama.
- Endpoint snapshot baca-saja `GET /siswa/{kind}/hasil/{id}/soal` memverifikasi kepemilikan dan membantu konfirmasi upload saat respons hilang; tidak membocorkan kunci.
- Audio privat ditolak setelah consent wali dicabut. Authorization role/kelas tetap server-side.
- Migrasi tunggal `2026_12_03_000001_persist_teacher_support_flag.php` menambah boolean pada students; tidak membuat tabel skor/audio baru. Diperlukan karena penanda manual sebelumnya tidak mempunyai penyimpanan server.

## Bukti

| Suite | Hasil |
| --- | --- |
| [Kontrak API](api-contract-results.json) | 39 PASS / 0 FAIL |
| [Transaksi/versi/password/role](logs/backend-atomic.log) | 17 PASS / 0 FAIL; rollback setelah tes |
| [Alur HTTP existing](api-http-results.json) | PASS, 93 request tercatat |
| [Chrome UI](ui-e2e-results.json) | 22 PASS / 0 FAIL |
| [Ownership](logs/ownership.log), [retensi](logs/retention.log), [worker AI](logs/ai-worker.log), [FFprobe](logs/probe.log) | 4 suite PASS |

Chrome menguji login, form kosong, offline, retry, simpan, reload/login ulang, diagnostik server, recording/upload, playback privat guru, penilaian 85/80 pada fixture QA, dan unduhan PDF dengan header `%PDF-`. Nilai fixture menguji persistensi, bukan kemampuan membaca atau akurasi AI.

File utama: `core/api/admin_api.dart`, `bacatepat_api.dart`, `learning_session.dart`, `core/components/api_action.dart`, `account_refresh.dart`, handler form teacher, factory teacher/student, DTO store, serta controller API terkait. Rute mobile tidak ditambah/dihapus.

## Menjalankan

Terapkan `php artisan migrate` dari folder `api` pada DB tujuan yang benar. Jalankan backend Laravel dan Flutter dengan `--dart-define=API_BASE_URL=<alamat API>/api/v1`. Web release memakai API same-origin jika URL tidak diberikan; Android membutuhkan alamat server yang dapat dijangkau perangkat. Release tidak memakai store demo kecuali dibangun eksplisit dengan `BACATEPAT_DEMO=true`.

Tool QA: `tool/release_blockers_api.py`, `tool/release_blockers_e2e.py`, `tool/release_blockers_edge.py`; `api/tests/release_blockers.php` menolak database non-QA. Gunakan API/DB QA yang disebutkan di atas, bukan DB pengguna. Generator AI membutuhkan konfigurasi/worker existing; tanpa konfigurasi UI menampilkan error 503, bukan draf simulasi produksi.
