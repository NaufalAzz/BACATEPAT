#!/usr/bin/env bash
set -Eeuo pipefail

STAGE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PHP_BIN="${PHP_BIN:-php}"
API="${BACATEPAT_API_PATH:-/home/bacatepa/bacatepat-private/api}"
WEB="${BACATEPAT_WEB_PATH:-/home/bacatepa/public_html}"
ROLLBACK_ROOT="${BACATEPAT_ROLLBACK_ROOT:-$(dirname "$API")/rollback}"
BUNDLE='src-966eee93010865de'
TIMESTAMP="$(date -u +%Y%m%dT%H%M%SZ)"
BACKUP="$ROLLBACK_ROOT/performance-$TIMESTAMP"

die() { printf 'GAGAL: %s\n' "$*" >&2; exit 1; }
[[ -d "$API" && -d "$WEB" ]] || die 'Target API or public_html directory not found.'
[[ -f "$API/.env" && -f "$API/vendor/autoload.php" ]] || die 'Private Laravel .env/vendor files are missing; no files changed.'
[[ -d "$STAGE/frontend/$BUNDLE" && -f "$STAGE/frontend/index.html" ]] || die 'Frontend bundle is incomplete.'
for file in \
  backend/api/app/Services/AttemptQuestions.php \
  backend/api/app/Services/DemoWorkspace.php \
  backend/api/app/Services/DemoExhibitionSeeder.php \
  backend/api/app/Services/AdaptiveLearning.php \
  backend/api/app/Http/Controllers/MaterialLibraryController.php \
  backend/api/app/Http/Middleware/PrivateApiResponses.php; do
  [[ -f "$STAGE/$file" ]] || die "Package file missing: $file"
  "$PHP_BIN" -l "$STAGE/$file" >/dev/null || die "PHP syntax check failed: $file"
done
"$PHP_BIN" "$STAGE/install-helpers/check-shared-host-runtime.php" "$API"
(cd "$API" && "$PHP_BIN" artisan migrate:status --no-ansi >/dev/null) || die 'Laravel/database compatibility check failed; no files changed.'

# Avoid overwriting a hash-named bundle if its contents differ.
if [[ -e "$WEB/$BUNDLE" ]] && ! diff -qr "$STAGE/frontend/$BUNDLE" "$WEB/$BUNDLE" >/dev/null; then
  die "Existing $BUNDLE differs; refusing a hash collision overwrite."
fi

umask 077
mkdir -p "$BACKUP" "$ROLLBACK_ROOT"
mkdir -p "$BACKUP/web" "$BACKUP/api/app/Services" "$BACKUP/api/app/Http/Controllers" \
  "$BACKUP/api/app/Http/Middleware" "$BACKUP/api/bootstrap"
cp -a "$WEB/index.html" "$BACKUP/web/index.html"
cp -a "$API/app/Services/AttemptQuestions.php" "$BACKUP/api/app/Services/"
cp -a "$API/app/Services/DemoWorkspace.php" "$BACKUP/api/app/Services/"
cp -a "$API/app/Services/DemoExhibitionSeeder.php" "$BACKUP/api/app/Services/"
cp -a "$API/app/Services/AdaptiveLearning.php" "$BACKUP/api/app/Services/"
cp -a "$API/app/Http/Controllers/MaterialLibraryController.php" "$BACKUP/api/app/Http/Controllers/"
if [[ -f "$API/app/Http/Middleware/PrivateApiResponses.php" ]]; then
  cp -a "$API/app/Http/Middleware/PrivateApiResponses.php" "$BACKUP/api/app/Http/Middleware/"
else
  touch "$BACKUP/api/app/Http/Middleware/PrivateApiResponses.was-absent"
fi
cp -a "$API/bootstrap/app.php" "$BACKUP/api/bootstrap/app.php"
printf '%s\n' "$API" > "$BACKUP/api-path"
printf '%s\n' "$WEB" > "$BACKUP/web-path"
printf '%s\n' "$BUNDLE" > "$BACKUP/bundle-name"
if [[ ! -e "$WEB/$BUNDLE" ]]; then touch "$BACKUP/bundle-added"; fi

rollback_on_error() {
  status=$?
  trap - ERR
  printf 'Instalasi gagal; mencoba rollback otomatis dari %s\n' "$BACKUP" >&2
  bash "$STAGE/rollback-shared-host-update.sh" "$BACKUP" || printf 'Rollback otomatis gagal; gunakan script rollback manual.\n' >&2
  exit "$status"
}
trap rollback_on_error ERR

mkdir -p "$API/app/Http/Middleware"
cp -a "$STAGE/backend/api/app/Services/AttemptQuestions.php" "$API/app/Services/"
cp -a "$STAGE/backend/api/app/Services/DemoWorkspace.php" "$API/app/Services/"
cp -a "$STAGE/backend/api/app/Services/DemoExhibitionSeeder.php" "$API/app/Services/"
cp -a "$STAGE/backend/api/app/Services/AdaptiveLearning.php" "$API/app/Services/"
cp -a "$STAGE/backend/api/app/Http/Controllers/MaterialLibraryController.php" "$API/app/Http/Controllers/"
cp -a "$STAGE/backend/api/app/Http/Middleware/PrivateApiResponses.php" "$API/app/Http/Middleware/"
"$PHP_BIN" "$STAGE/install-helpers/ensure-api-cache-middleware.php" "$API/bootstrap/app.php"
"$PHP_BIN" -l "$API/bootstrap/app.php" >/dev/null
cp -a "$STAGE/frontend/$BUNDLE" "$WEB/"
cp -a "$STAGE/frontend/index.html" "$WEB/index.html"
find "$WEB/$BUNDLE" -type d -exec chmod 0755 {} +
find "$WEB/$BUNDLE" -type f -exec chmod 0644 {} +
chmod 0644 "$WEB/index.html"
(cd "$API" && "$PHP_BIN" artisan optimize:clear >/dev/null && "$PHP_BIN" artisan config:cache >/dev/null)
trap - ERR
printf 'Selesai. Backup otomatis: %s\n' "$BACKUP"
printf 'Bundle frontend terpasang: %s/%s\n' "$WEB" "$BUNDLE"
printf 'Periksa HTTPS health dan Cache-Control; database, .env, config.json, .htaccess, storage, cron, APK, dan Supertonic tidak diubah.\n'
