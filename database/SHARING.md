# Menyalin data lokal ke komputer teman

Commit migration, seeder, script ekspor, dan schema SQL ke GitHub. Snapshot berisi data pribadi dan hash password; folder `database/private/` diabaikan Git. Kirim snapshot hanya melalui saluran privat kepada teman yang berwenang, bukan repository publik.

## Membuat snapshot baru

Dari folder `api`, jalankan `php bin/export-shared-data.php`. Target koneksi mengikuti `.env`. Script tidak mengubah database dan menolak menimpa snapshot lama. Hasil: `database/private/shared-data.json`. Token, sesi, cache, antrean pekerjaan, dan riwayat migrasi tidak disalin. Password akun tetap berupa hash existing.

## Komputer teman

1. Clone repository lengkap, nyalakan MySQL 8, dan buat database kosong khusus proyek ini.
2. Dari folder `api`: `composer install`, lalu `Copy-Item .env.example .env` jika `.env` belum ada.
3. Atur `APP_ENV=local` dan koneksi database kosong pada `.env`.
4. Jalankan `php artisan key:generate` dan `php artisan config:clear`.
5. Salin snapshot yang diterima secara privat ke `database/private/shared-data.json` (folder di luar `api`).
6. Jalankan `php artisan migrate --seed --seeder=SharedDataSeeder`.
7. Jalankan `php artisan serve --host=127.0.0.1 --port=8000`.

Jangan jalankan seeder demo setelah impor ini. Seeder snapshot menolak database yang telah berisi data pengguna. Untuk perubahan schema berikutnya, cukup `php artisan migrate`; jangan memakai `migrate:fresh` pada database berisi data.

## File rekaman

Database hanya menyimpan metadata dan path, bukan berkas suara. Berkas yang masih tersedia harus disalin secara privat dari `api/storage/app/private/` ke lokasi yang sama pada komputer teman dengan mempertahankan subfolder. Jangan menyalin secret atau token, jangan menaruh rekaman di folder public, dan jangan menganggap metadata demo sebagai rekaman yang tersedia. File yang sudah tidak ada di sumber tidak dapat dipulihkan oleh seeder.

Snapshot bukan sinkronisasi langsung: perubahan setelah ekspor tidak ikut. Akun dan role mengikuti keadaan database saat ekspor; ekspor tidak mengubah Daffy menjadi guru.
