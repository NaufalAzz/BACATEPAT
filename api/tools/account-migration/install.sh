#!/usr/bin/env bash
set -euo pipefail
MODE="${1:---dry-run}"
API_ROOT="${BCT_API_ROOT:-$(cd "$(dirname "$0")/../.." && pwd)}"
PHP_BIN="${PHP_BIN:-php83}"
[[ "$MODE" == "--dry-run" || "$MODE" == "--apply" ]] || { echo 'Gunakan --dry-run atau --apply.' >&2; exit 2; }
cd "$API_ROOT"
[[ -f artisan && -f .env ]] || { echo 'Pastikan skrip dijalankan dari API Laravel yang sudah dikonfigurasi.' >&2; exit 1; }
"$PHP_BIN" -r 'if(PHP_VERSION_ID<80300||!extension_loaded("openssl")||!extension_loaded("pdo_mysql")){fwrite(STDERR,"PHP 8.3, OpenSSL, dan PDO MySQL wajib.\n");exit(1);}'
read -r -s -p 'Kunci arsip privat: ' BCT_MIGRATION_KEY; echo
export BCT_MIGRATION_KEY
if [[ "$MODE" == "--dry-run" ]]; then "$PHP_BIN" tools/account-migration/import.php --dry-run; exit $?; fi
"$PHP_BIN" tools/account-migration/import.php --dry-run
read -r -p 'Ketik APPLY untuk membuat backup dan mengimpor dua akun: ' CONFIRM
[[ "$CONFIRM" == 'APPLY' ]] || { echo 'Dibatalkan; belum ada perubahan.'; exit 1; }
"$PHP_BIN" tools/account-migration/backup.php
read -r -s -p 'Kata sandi production guru (min. 12 karakter): ' BCT_TEACHER_PASSWORD; echo
read -r -s -p 'Ulangi kata sandi guru: ' TEACHER_CHECK; echo
[[ "$BCT_TEACHER_PASSWORD" == "$TEACHER_CHECK" ]] || { echo 'Konfirmasi kata sandi guru tidak cocok.' >&2; exit 1; }
read -r -s -p 'Kata sandi production siswa (min. 12 karakter): ' BCT_STUDENT_PASSWORD; echo
read -r -s -p 'Ulangi kata sandi siswa: ' STUDENT_CHECK; echo
[[ "$BCT_STUDENT_PASSWORD" == "$STUDENT_CHECK" ]] || { echo 'Konfirmasi kata sandi siswa tidak cocok.' >&2; exit 1; }
export BCT_TEACHER_PASSWORD BCT_STUDENT_PASSWORD
"$PHP_BIN" tools/account-migration/import.php --apply
unset BCT_MIGRATION_KEY BCT_TEACHER_PASSWORD BCT_STUDENT_PASSWORD TEACHER_CHECK STUDENT_CHECK
