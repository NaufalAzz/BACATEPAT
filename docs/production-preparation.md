# BACATEPAT production preparation — release HOLD

This is a deployment checklist, not authorization to deploy or to migrate user data. Keep Gemini generation and recording deletion disabled until separately approved.

## Package and hosting

- Serve `api/public` as the PHP document root. Keep `api/.env`, `vendor`, `storage/app/private`, backups, and recordings outside every public document root. Run Composer with `--no-dev` from the pinned `api/composer.lock`; never publish the entire repository.
- Serve the **production-configured** `web/dist` at the website root over HTTPS. The current local `dist/config.json` is a development build and must not be deployed. Build only after `PUBLIC_SITE_URL` and `PUBLIC_API_BASE` are set to owner-controlled HTTPS URLs. The API base must reach `/api/v1`; configure backend `WEB_ORIGINS` to the exact website origin.
- Cache `index.html` and `config.json` with `no-cache` (or a short lifetime with revalidation). Fingerprinted `src-*` files and immutable approved assets may use a long cache lifetime. Serve `.js`, `.css`, `.json`, `.ttf`, `.png`, `.mp3`, and `.wav` with correct MIME types. Preserve hash routing (`/#/...`) and the existing CSP, including `youtube-nocookie.com` frames; validate playback manually before release.
- Do not package `.git`, `node_modules`, Flutter `build`/`.dart_tool`, QA databases, `.runtime`, local logs/caches, development backups, or `audio-soal-preview`. Copy approved private learning media through an access-controlled migration step; never put student recordings in the static web bundle.
- PHP is constrained by `api/composer.json` to `^8.2` and the lock platform to **8.2.30**. Required locked extensions: DOM, fileinfo, filter, hash, iconv, JSON, libxml, OpenSSL, PCRE, session, tokenizer; ctype and mbstring may be provided by polyfills, but install native extensions where possible. The application additionally needs PDO MySQL, MySQL/MariaDB, FFmpeg and FFprobe on the service PATH, Composer 2 for installation, writable Laravel `storage` and `bootstrap/cache`, HTTPS, a private media backup, and a restricted DB user.
- Run one durable queue worker for the default queue and one for `learning_audio` (the latter only after generation approval), plus Laravel scheduler every minute. Shared hosting is suitable only if it provides the necessary long-running workers or reliable cron, FFmpeg/FFprobe, private storage, and PHP extensions. A VPS or managed application platform can work if those capabilities are explicitly provided. No provider has been selected or verified.

## Environment and data gate

- Start from `api/.env.production.example` and `web/.env.production.example`; supply real values privately. Required API values include `APP_KEY` (preserve an existing valid key when migrating encrypted data), `APP_URL`, `DB_HOST`, `DB_PORT`, `DB_DATABASE`, restricted `DB_USERNAME`/`DB_PASSWORD`, `WEB_ORIGINS`, and the configured mail settings if notifications are ever approved. Use `APP_ENV=production`, `APP_DEBUG=false`, `FILESYSTEM_DISK=local`, `QUEUE_CONNECTION=database`, and `SESSION_SECURE_COOKIE=true`. `GEMINI_TTS_ENABLED=false` and both retention execution flags remain false.
- The Android release requires an owner-approved application ID, signing key outside Git, version decision, and an HTTPS `API_BASE_URL` ending `/api/v1`. Debug-only cleartext configuration is isolated to the Android debug manifest. Neither a signing key nor an official ID has been supplied.
- Do not clone the development database into production unchanged: it contains weak development-account passwords and sensitive student records. Obtain an owner-approved account/data migration plan, verify guardian consent directly, review recording transfer and retention, and import only authorized content and accounts. Keep the existing 72 materials, five integrated video blocks, questions, and relationships intact in any approved migration.
- Before any migration, create and verify a **database dump and private-media backup** in an isolated restore environment. Record counts and checksums, apply pending migrations to a restored copy first, then require a separate production change window and rollback plan. Rollback requires restoring both the matching database snapshot and private media; do not assume that reversing a migration preserves data.

## Release blockers

- HOLD: real HTTPS domain/origin and production DB credentials/configuration are absent; successful production build and end-to-end deployment tests remain pending.
- HOLD: development accounts with weak passwords must not be promoted unchanged; guardian consent must be verified rather than fabricated.
- HOLD: Sofia model/voice/output redistribution rights remain unresolved; five video candidates still require manual educational-content and playback verification.
- HOLD: dependency vulnerability audit could not reach the registry; rerun from an approved environment with access before release.
- HOLD: authenticated Chrome production-site checks and physical Android checks are pending; Android application ID and release signing are not approved/configured.
- HOLD: recording privacy, backup/restore, HTTPS proxy behavior, and retention approval must be verified in the chosen hosting environment. Automatic deletion remains disabled.
