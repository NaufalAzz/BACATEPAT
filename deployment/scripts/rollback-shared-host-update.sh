#!/usr/bin/env bash
set -Eeuo pipefail

BACKUP="${1:-}"
PHP_BIN="${PHP_BIN:-php}"
API_DEFAULT="${BACATEPAT_API_PATH:-/home/bacatepa/bacatepat-private/api}"
ROLLBACK_ROOT="${BACATEPAT_ROLLBACK_ROOT:-$(dirname "$API_DEFAULT")/rollback}"
[[ -n "$BACKUP" && -d "$BACKUP" && "$BACKUP" == "$ROLLBACK_ROOT"/* ]] || {
  printf 'Berikan folder backup sah di bawah %s.\n' "$ROLLBACK_ROOT" >&2; exit 2;
}
API="$(cat "$BACKUP/api-path")"
WEB="$(cat "$BACKUP/web-path")"
[[ -f "$BACKUP/web/index.html" && -f "$BACKUP/api/bootstrap/app.php" ]] || {
  printf 'Backup tidak lengkap; rollback dibatalkan.\n' >&2; exit 3;
}
cp -a "$BACKUP/web/index.html" "$WEB/index.html"
for file in AttemptQuestions.php DemoWorkspace.php DemoExhibitionSeeder.php AdaptiveLearning.php; do
  cp -a "$BACKUP/api/app/Services/$file" "$API/app/Services/$file"
done
cp -a "$BACKUP/api/app/Http/Controllers/MaterialLibraryController.php" "$API/app/Http/Controllers/MaterialLibraryController.php"
cp -a "$BACKUP/api/bootstrap/app.php" "$API/bootstrap/app.php"
if [[ -f "$BACKUP/api/app/Http/Middleware/PrivateApiResponses.was-absent" ]]; then
  rm -f "$API/app/Http/Middleware/PrivateApiResponses.php"
else
  cp -a "$BACKUP/api/app/Http/Middleware/PrivateApiResponses.php" "$API/app/Http/Middleware/PrivateApiResponses.php"
fi
if [[ -f "$BACKUP/bundle-added" ]]; then
  BUNDLE="$(cat "$BACKUP/bundle-name")"
  [[ "$BUNDLE" =~ ^src-[0-9a-f]{16}$ ]] || { printf 'Nama bundle tidak valid; tidak dihapus.\n' >&2; exit 4; }
  rm -rf -- "$WEB/$BUNDLE"
fi
(cd "$API" && "$PHP_BIN" artisan optimize:clear >/dev/null && "$PHP_BIN" artisan config:cache >/dev/null)
printf 'Rollback selesai dari backup %s\n' "$BACKUP"
