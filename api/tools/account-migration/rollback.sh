#!/usr/bin/env bash
set -euo pipefail
API_ROOT="${BCT_API_ROOT:-$(cd "$(dirname "$0")/../.." && pwd)}"
PHP_BIN="${PHP_BIN:-php83}"
cd "$API_ROOT"
BACKUP="${1:-}"
[[ -n "$BACKUP" ]] || { echo 'Berikan path backup SQL privat.' >&2; exit 2; }
echo 'PERINGATAN: pemulihan penuh mengganti seluruh database dengan snapshot dan menghapus perubahan setelah waktu backup.' >&2
read -r -p 'Ketik RESTORE untuk melanjutkan: ' CONFIRM
[[ "$CONFIRM" == 'RESTORE' ]] || { echo 'Dibatalkan.'; exit 1; }
"$PHP_BIN" tools/account-migration/rollback.php "$BACKUP"
