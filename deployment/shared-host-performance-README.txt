BACATEPAT shared-host performance update
Build date: 2026-12-17

Contents: the current standalone web bundle, targeted Laravel source updates,
an idempotent bootstrap helper, automatic backup/rollback scripts, and the
previous shared-host caching example. This ZIP was not deployed.

Target hosting paths:
  API: /home/bacatepa/bacatepat-private/api
  Web: /home/bacatepa/public_html

Install in cPanel Terminal (replace the upload filename if renamed):
  cd /home/bacatepa/bacatepat-private
  umask 077
  STAGE="$HOME/.bacatepat-performance-stage"
  mkdir -p "$STAGE"
  unzip -q "$HOME/bacatepat-shared-host-performance-2026-12-17-v2.zip" -d "$STAGE"
  PHP_BIN=php83 bash "$STAGE/install-shared-host-update.sh"

The installer checks PHP 8.3, required extensions, Laravel files and .env/key
presence without printing secrets, MySQL 8 or MariaDB 10.2.7+, database access,
and migration status (read-only). It makes a private timestamped backup before
copying files, preserves .env/config.json/.htaccess/storage/cron/APKs, safely
adds API no-store middleware while preserving LF or CRLF, refreshes Laravel
caches, sets only the new public bundle/index to readable static-file modes,
and runs automatic rollback if an install step fails. Set PHP_BIN to
the cPanel PHP 8.3 executable name available on the account.

Manual rollback, if needed:
  bash "$STAGE/rollback-shared-host-update.sh" \
    /home/bacatepa/bacatepat-private/rollback/performance-<UTC timestamp>

Post-install checks:
  curl -fsSI https://bacatepat.web.id/ | grep -i cache-control
  curl -fsSI https://api.bacatepat.web.id/api/v1/health | grep -i cache-control
  curl -fsS https://api.bacatepat.web.id/api/v1/health
Confirm the frontend references the new src-... directory. Run authenticated
checks only on staging. Do not enable shared/CDN caching for API responses,
tokens, private media, recordings, or personalized routes.

No database migration, TTS activation/generation, provider configuration,
production deploy, or APK change is included. Existing Supertonic activation,
Studio Kreasi/provider settings, MariaDB records, release v1.0.1 links and audio
files remain out of scope and must remain unchanged on hosting.
