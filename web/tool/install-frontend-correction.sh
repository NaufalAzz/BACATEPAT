#!/usr/bin/env bash
set -eu

MODE=${1:-}
WEB_ROOT=${2:-}
BACKUP_ROOT=${BACATEPAT_BACKUP_DIR:-/home/bacatepa/bacatepat-private/backups/frontend}
PACKAGE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

fail() { printf 'GAGAL: %s\n' "$1" >&2; exit 1; }
[ -n "$WEB_ROOT" ] || fail 'Berikan direktori public_html.'
[ -d "$WEB_ROOT" ] || fail "Direktori web tidak ditemukan: $WEB_ROOT"
WEB_ROOT=$(CDPATH= cd -- "$WEB_ROOT" && pwd)
[ -f "$WEB_ROOT/config.json" ] || fail 'config.json produksi tidak ditemukan; hentikan agar konfigurasi live tidak terganggu.'
[ -f "$WEB_ROOT/asset-version.json" ] || fail 'asset-version.json live tidak ditemukan; periksa target cPanel.'
[ -f "$WEB_ROOT/.htaccess" ] || fail '.htaccess produksi tidak ditemukan; periksa target cPanel.'
[ -d "$WEB_ROOT/.well-known" ] || fail 'Direktori .well-known tidak ditemukan; periksa target cPanel.'
[ -d "$WEB_ROOT/api" ] || fail 'Direktori api tidak ditemukan; target tidak tampak seperti public_html BACATEPAT.'

verify_package() {
  [ -f "$PACKAGE_DIR/SHA256SUMS" ] || fail 'SHA256SUMS tidak ada.'
  (cd "$PACKAGE_DIR" && sha256sum -c SHA256SUMS >/dev/null) || fail 'Checksum paket tidak cocok.'
  [ -f "$PACKAGE_DIR/index.html" ] || fail 'index.html paket tidak ada.'
  [ -f "$PACKAGE_DIR/asset-version.json" ] || fail 'asset-version.json paket tidak ada.'
  [ -d "$PACKAGE_DIR/assets" ] || fail 'Direktori assets paket tidak ada.'
  [ "$(grep -oE '/src-[a-f0-9]{16}/' "$PACKAGE_DIR/index.html" | sort -u | wc -l | tr -d ' ')" = 1 ] || fail 'index.html tidak menunjuk tepat ke satu bundle.'
  NEW_BUNDLE=$(grep -oE '/src-[a-f0-9]{16}/' "$PACKAGE_DIR/index.html" | sort -u | sed 's#^/##;s#/$##')
  [ -d "$PACKAGE_DIR/$NEW_BUNDLE" ] || fail "Bundle yang dirujuk tidak ada: $NEW_BUNDLE"
  find "$PACKAGE_DIR/$NEW_BUNDLE" -maxdepth 1 -type f \( -name '*.js' -o -name '*.css' \) -print | grep -q . || fail 'Bundle tidak berisi modul JS/CSS.'
}

latest_backup() {
  ls -1t "$BACKUP_ROOT"/bacatepat-frontend-*.tar.gz 2>/dev/null | head -n 1
}

restore_on_failure() {
  status=$?
  trap - ERR INT TERM
  if [ -n "${BACKUP:-}" ] && [ -f "$BACKUP" ]; then
    tar -xzf "$BACKUP" -C "$WEB_ROOT" || printf 'Rollback otomatis gagal; gunakan arsip %s secara manual.\n' "$BACKUP" >&2
  fi
  exit "$status"
}

case "$MODE" in
  --dry-run|--install)
    verify_package
    OLD_BUNDLE=$(grep -oE '/src-[a-f0-9]{16}/' "$WEB_ROOT/index.html" | sort -u | sed 's#^/##;s#/$##' | head -n 1)
    [ -n "$OLD_BUNDLE" ] && [ -d "$WEB_ROOT/$OLD_BUNDLE" ] || fail 'Bundle aktif di website tidak ditemukan; berhenti tanpa perubahan.'
    case "$BACKUP_ROOT/" in "$WEB_ROOT/"*) fail 'Lokasi backup harus berada di luar public_html.';; esac
    printf 'Target: %s\nBundle aktif: %s\nBundle baru: %s\nKonfigurasi dan aturan server: dipertahankan\n' "$WEB_ROOT" "$OLD_BUNDLE" "$NEW_BUNDLE"
    if [ "$MODE" = '--dry-run' ]; then
      printf 'DRY-RUN PASS: tidak ada file yang diubah.\n'
      exit 0
    fi
    mkdir -p "$BACKUP_ROOT"
    STAMP=$(date '+%Y%m%d-%H%M%S')
    BACKUP="$BACKUP_ROOT/bacatepat-frontend-$STAMP.tar.gz"
    tar -czf "$BACKUP" -C "$WEB_ROOT" index.html asset-version.json assets "$OLD_BUNDLE" || fail 'Backup gagal; instalasi dibatalkan.'
    trap restore_on_failure ERR INT TERM
    cp -a "$PACKAGE_DIR/$NEW_BUNDLE" "$WEB_ROOT/"
    cp -a "$PACKAGE_DIR/assets/." "$WEB_ROOT/assets/"
    cp -a "$PACKAGE_DIR/asset-version.json" "$WEB_ROOT/asset-version.json.new"
    mv -f "$WEB_ROOT/asset-version.json.new" "$WEB_ROOT/asset-version.json"
    cp -a "$PACKAGE_DIR/index.html" "$WEB_ROOT/index.html.new"
    mv -f "$WEB_ROOT/index.html.new" "$WEB_ROOT/index.html"
    trap - ERR INT TERM
    printf 'INSTAL PASS. Backup: %s\nRollback: bash %s --rollback %s %s\n' "$BACKUP" "$PACKAGE_DIR/install.sh" "$WEB_ROOT" "$BACKUP"
    ;;
  --rollback)
    BACKUP=${3:-$(latest_backup)}
    [ -n "$BACKUP" ] && [ -f "$BACKUP" ] || fail 'Arsip backup rollback tidak ditemukan.'
    tar -tzf "$BACKUP" >/dev/null || fail 'Arsip backup rusak; tidak ada file yang diubah.'
    tar -xzf "$BACKUP" -C "$WEB_ROOT" || fail 'Pemulihan backup tidak selesai.'
    printf 'ROLLBACK PASS dari %s\n' "$BACKUP"
    ;;
  *) fail 'Pemakaian: bash install.sh --dry-run|--install|--rollback /home/bacatepa/public_html [arsip-backup]';;
esac
