#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-install}"
if [[ "$MODE" != "install" && "$MODE" != "--dry-run" ]]; then
  echo "Usage: bash install.sh [--dry-run]" >&2; exit 2
fi
PACKAGE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
API_ROOT="${BACATEPAT_API_ROOT:-/home/bacatepa/bacatepat-private/api}"
WEB_ROOT="${BACATEPAT_WEB_ROOT:-/home/bacatepa/public_html}"
PHP_BIN="${PHP_BIN:-php}"

[[ -d "$API_ROOT" && -f "$API_ROOT/artisan" ]] || { echo "Laravel root tidak valid: $API_ROOT" >&2; exit 1; }
[[ -d "$WEB_ROOT" ]] || { echo "Document root tidak ditemukan: $WEB_ROOT" >&2; exit 1; }
[[ -x "$(command -v "$PHP_BIN" 2>/dev/null || true)" ]] || { echo "PHP CLI tidak ditemukan; set PHP_BIN ke PHP 8.3 cPanel." >&2; exit 1; }
PHP_VERSION="$($PHP_BIN -r 'echo PHP_MAJOR_VERSION.".".PHP_MINOR_VERSION;')"
[[ "$PHP_VERSION" == "8.3" ]] || { echo "PHP 8.3 diperlukan; terdeteksi $PHP_VERSION." >&2; exit 1; }

for file in \
  "$PACKAGE_DIR/frontend/index.html" \
  "$PACKAGE_DIR/frontend/config.json" \
  "$PACKAGE_DIR/frontend/asset-version.json" \
  "$PACKAGE_DIR/api/app/Services/AudioProbe.php" \
  "$PACKAGE_DIR/api/app/Http/Controllers/RecordingController.php" \
  "$PACKAGE_DIR/api/config/recordings.php"; do
  [[ -f "$file" ]] || { echo "File paket tidak lengkap: $file" >&2; exit 1; }
done

mapfile -t frontend_files < <(cd "$PACKAGE_DIR/frontend" && find . -type f -print | sed 's#^\./##' | LC_ALL=C sort)
[[ ${#frontend_files[@]} -gt 4 ]] || { echo "Bundle frontend tidak lengkap." >&2; exit 1; }
grep -Eq '"apiBase":"https://api\.bacatepat\.web\.id/api/v1"' "$PACKAGE_DIR/frontend/config.json" || {
  echo "API production pada config.json tidak cocok." >&2; exit 1;
}
bundle_refs="$(grep -oE 'src-[a-f0-9]{16}' "$PACKAGE_DIR/frontend/index.html" | sort -u)"
[[ -n "$bundle_refs" && "$(printf '%s\n' "$bundle_refs" | wc -l)" -eq 1 ]] || { echo "index.html harus menunjuk tepat satu bundle." >&2; exit 1; }
[[ -d "$PACKAGE_DIR/frontend/$bundle_refs" ]] || { echo "Bundle yang dirujuk tidak ada: $bundle_refs" >&2; exit 1; }
for file in \
  "$PACKAGE_DIR/api/app/Services/AudioProbe.php" \
  "$PACKAGE_DIR/api/app/Http/Controllers/RecordingController.php" \
  "$PACKAGE_DIR/api/config/recordings.php"; do
  "$PHP_BIN" -l "$file" >/dev/null
done

if [[ "$MODE" == "--dry-run" ]]; then
  echo "DRY-RUN PASS: PHP $PHP_VERSION, bundle valid (${#frontend_files[@]} files), API patch lint valid. Tidak ada file production diubah."
  exit 0
fi

BACKUP_ROOT="${BACATEPAT_BACKUP_ROOT:-$HOME/bacatepat-deploy-backups}"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
BACKUP_DIR="$BACKUP_ROOT/oral-reading-$STAMP"
mkdir -p "$BACKUP_DIR/public" "$BACKUP_DIR/api"
chmod 700 "$BACKUP_ROOT" "$BACKUP_DIR"
public_manifest="$BACKUP_DIR/public.manifest"
api_manifest="$BACKUP_DIR/api.manifest"
: > "$public_manifest"; : > "$api_manifest"

backup_one() {
  local root="$1" relative="$2" backup="$3" manifest="$4"
  [[ "$relative" != /* && "$relative" != *".."* ]] || { echo "Path tidak aman." >&2; exit 1; }
  if [[ -f "$root/$relative" ]]; then
    printf '1\t%s\n' "$relative" >> "$manifest"
    mkdir -p "$backup/$(dirname -- "$relative")"
    cp -a "$root/$relative" "$backup/$relative"
  else
    printf '0\t%s\n' "$relative" >> "$manifest"
  fi
}

for relative in "${frontend_files[@]}"; do
  [[ "$relative" == "config.json" ]] && continue
  backup_one "$WEB_ROOT" "$relative" "$BACKUP_DIR/public" "$public_manifest"
done
api_files=(app/Services/AudioProbe.php app/Http/Controllers/RecordingController.php config/recordings.php)
for relative in "${api_files[@]}"; do backup_one "$API_ROOT" "$relative" "$BACKUP_DIR/api" "$api_manifest"; done
if [[ -f "$API_ROOT/bootstrap/cache/config.php" ]]; then
  backup_one "$API_ROOT" bootstrap/cache/config.php "$BACKUP_DIR/api" "$api_manifest"
else
  printf '0\tbootstrap/cache/config.php\n' >> "$api_manifest"
fi

rollback_on_error() {
  local code=$?
  trap - ERR
  echo "Pemasangan gagal; memulihkan file dari backup $BACKUP_DIR" >&2
  while IFS=$'\t' read -r present relative; do
    if [[ "$present" == "1" ]]; then mkdir -p "$WEB_ROOT/$(dirname -- "$relative")"; cp -a "$BACKUP_DIR/public/$relative" "$WEB_ROOT/$relative"; else rm -f -- "$WEB_ROOT/$relative"; fi
  done < "$public_manifest"
  while IFS=$'\t' read -r present relative; do
    if [[ "$present" == "1" ]]; then mkdir -p "$API_ROOT/$(dirname -- "$relative")"; cp -a "$BACKUP_DIR/api/$relative" "$API_ROOT/$relative"; else rm -f -- "$API_ROOT/$relative"; fi
  done < "$api_manifest"
  exit "$code"
}
trap rollback_on_error ERR

for relative in "${frontend_files[@]}"; do
  [[ "$relative" == "config.json" ]] && continue
  mkdir -p "$WEB_ROOT/$(dirname -- "$relative")"
  install -m 0644 "$PACKAGE_DIR/frontend/$relative" "$WEB_ROOT/$relative"
done
for relative in "${api_files[@]}"; do
  mkdir -p "$API_ROOT/$(dirname -- "$relative")"
  install -m 0644 "$PACKAGE_DIR/api/$relative" "$API_ROOT/$relative"
done
(
  cd "$API_ROOT"
  "$PHP_BIN" artisan config:cache
  "$PHP_BIN" artisan --version >/dev/null
)
trap - ERR
echo "INSTALL PASS. Backup privat: $BACKUP_DIR"
echo "Rollback: bash $PACKAGE_DIR/rollback.sh '$BACKUP_DIR'"
