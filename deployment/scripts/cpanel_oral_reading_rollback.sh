#!/usr/bin/env bash
set -euo pipefail
BACKUP_DIR="${1:-}"
[[ -n "$BACKUP_DIR" && -d "$BACKUP_DIR" ]] || { echo "Usage: bash rollback.sh /home/USER/bacatepat-deploy-backups/oral-reading-TIMESTAMP" >&2; exit 2; }
API_ROOT="${BACATEPAT_API_ROOT:-/home/bacatepa/bacatepat-private/api}"
WEB_ROOT="${BACATEPAT_WEB_ROOT:-/home/bacatepa/public_html}"
PHP_BIN="${PHP_BIN:-php}"
restore_manifest() {
  local manifest="$1" root="$2" backup="$3" present relative
  [[ -f "$manifest" ]] || { echo "Manifest backup hilang: $manifest" >&2; exit 1; }
  while IFS=$'\t' read -r present relative; do
    [[ -n "$relative" && "$relative" != /* && "$relative" != *".."* ]] || { echo "Manifest tidak valid." >&2; exit 1; }
    if [[ "$present" == "1" ]]; then
      [[ -f "$backup/$relative" ]] || { echo "Salinan backup hilang: $relative" >&2; exit 1; }
      mkdir -p "$root/$(dirname -- "$relative")"
      cp -a "$backup/$relative" "$root/$relative"
    else
      rm -f -- "$root/$relative"
    fi
  done < "$manifest"
}
restore_manifest "$BACKUP_DIR/public.manifest" "$WEB_ROOT" "$BACKUP_DIR/public"
restore_manifest "$BACKUP_DIR/api.manifest" "$API_ROOT" "$BACKUP_DIR/api"
echo "ROLLBACK PASS: frontend dan patch API dikembalikan dari $BACKUP_DIR."
