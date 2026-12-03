# Migrasi database pengguna: prosedur belum dieksekusi

**Jangan menjalankan pada DB pengguna sebelum persetujuan pemilik.** Hanya rehearsal clone QA pada port 3308 dijalankan dalam tugas ini.

## Perubahan dan risiko

Migrasi `2026_12_03_000001_persist_teacher_support_flag.php` menambah `students.teacher_support_required`, boolean NOT NULL default false. Tidak mengubah identitas, kelas, consent, nilai, atau path rekaman existing. Default false aman untuk row existing; status pendampingan otomatis tetap berasal dari data existing.

`down()` menghapus kolom tersebut: **semua nilai pendampingan manual baru hilang**. Menjalankan `migrate` kembali hanya mengembalikan false, bukan nilai true lama. Backup penuh atau ekspor `id,teacher_support_required` wajib sebelum rollback. DDL MySQL dapat commit otomatis dan mengunci/rebuild tabel; jangan mengandalkan `DB::transaction` untuk membatalkan schema, dan jangan menjanjikan downtime nol.

## Bukti QA

Clone tetap: `bacatepat_qa_readiness_20261203`, MySQL 127.0.0.1:3308. Skrip menolak nama/port selain itu; tidak menggunakan port DB pengguna 3306. Backup sumber → restore clone → fixture flag true → backup → `migrate:rollback --path ... --step=1` → migrate ulang → restore backup.

**7 PASS:** existing data sama sesudah down; sama sesudah up; default false; restore semua data existing; restore nilai flag true; sumber QA tidak berubah; DB pengguna tidak diakses. Hash 30 tabel diperiksa selain ledger `migrations` dan kolom baru. Kehilangan flag saat down dibuktikan, bukan diabaikan. [JSON](migration-results.json).

Backup QA privat berada pada `mobile/.dart_tool/release-readiness/`, diabaikan Git dan tidak dimasukkan APK. Dump berisi data/tokens QA: jangan publish folder `.dart_tool`, dump, atau server tooling. Path/hash backup tercatat tanpa menyalin isi dump ke laporan.

## Runbook setelah persetujuan

1. Identifikasi target host/port/database dan Laravel environment dengan dua pemeriksaan independen. Periksa `php artisan migrate:status`, versi MySQL, kapasitas disk dan hak user DB. Jangan memakai koneksi QA atau root tanpa password di production.
2. Jadwalkan maintenance. Hentikan job/scheduler/worker yang menulis data, aktifkan `php artisan down`, lalu backup dengan user berhak minimum yang sesuai. Simpan password interaktif atau secret manager; jangan argumen plaintext/log. Gunakan output file native agar PowerShell tidak mengubah SQL ke UTF-16:

```powershell
# Ganti seluruh nilai target. Contoh ini prosedur, belum dijalankan pada DB pengguna.
mysqldump --host=HOST --port=PORT --user=BACKUP_USER --password --single-transaction --no-tablespaces --result-file=C:/BACKUP-PRIVAT/bacatepat-before.sql NAMA_DB
```

3. Backup juga `api/storage/app/private` dan konfigurasi/kunci secara terenkripsi di luar webroot. Snapshot DB saja tidak memulihkan file rekaman. Batasi akses, tentukan retensi backup, simpan SHA-256, dan uji restore ke DB **terpisah** terlebih dahulu.
4. Periksa daftar pending. Bila hanya migrasi ini yang disetujui, dari `api/` gunakan `php artisan migrate --path=database/migrations/2026_12_03_000001_persist_teacher_support_flag.php --force`. Jangan `migrate:fresh`, `refresh`, atau seed demo. Bila migrasi prasyarat masih pending, hentikan dan audit dahulu.
5. Verifikasi ledger, tipe/default kolom, row count dan data sampling/hash sebelum/sesudah. Login guru/siswa staging pada deployment terkontrol, uji flag pendampingan simpan → login ulang, diagnostik/upload/evaluasi. Jalankan config cache dan restart worker sesuai prosedur deploy. Pulihkan trafik hanya sesudah smoke test dan scheduler/worker aktif.

## Rollback

1. Aktifkan maintenance dan hentikan writes. Backup terbaru serta ekspor nilai flag sebelum menghapus schema. Jangan melakukan rollback umum yang dapat membatalkan migrasi lain dalam batch.
2. Pastikan migrasi ini masih migration terakhir. Hanya pada kondisi itu: `php artisan migrate:rollback --path=database/migrations/2026_12_03_000001_persist_teacher_support_flag.php --step=1 --force`. Jika ada migrasi sesudahnya, rencanakan rollback dependency terlebih dahulu.
3. Backend baru membaca kolom ini; deploy versi kode yang kompatibel **bersama** rollback schema. Jangan membiarkan backend baru berjalan ketika kolom hilang.
4. Full restore mengembalikan flag tetapi juga menimpa writes setelah snapshot. Untuk rollback schema saja, simpan ekspor flag dan kembalikan berdasarkan student ID setelah migrasi ulang; jangan menimpa data baru tanpa persetujuan. Restore file privat harus konsisten dengan DB.
5. Periksa integritas/authorization dan alur penilaian lagi sebelum `php artisan up`. Catat pelaksana, waktu, migration batch, checksum backup dan hasil aktual.
