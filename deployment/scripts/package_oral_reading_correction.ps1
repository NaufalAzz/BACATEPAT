$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$dist = Join-Path $root 'web\dist'
$output = Join-Path $root 'deployment\artifacts\bacatepat-oral-reading-demo-local-recording.zip'
$stage = Join-Path (Split-Path $output -Parent) ('.oral-reading-stage-' + [guid]::NewGuid().ToString('N'))
$temp = $output + '.tmp'
New-Item -ItemType Directory -Path $stage -Force | Out-Null
try {
  foreach ($dir in @('frontend','api\app\Services','api\app\Http\Controllers','api\config')) {
    New-Item -ItemType Directory -Path (Join-Path $stage $dir) -Force | Out-Null
  }
  node (Join-Path $root 'web\tool\validate-dist.mjs') $dist
  if ($LASTEXITCODE -ne 0) { throw 'Production frontend validation failed.' }
  $html = [IO.File]::ReadAllText((Join-Path $dist 'index.html'))
  $bundles = @([regex]::Matches($html, '(?:src|href)=["'']/(src-[a-f0-9]{16})/') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
  if ($bundles.Count -ne 1) { throw "Expected one referenced bundle; found $($bundles.Count)." }
  foreach ($name in @('index.html', 'config.json', 'asset-version.json')) {
    Copy-Item -LiteralPath (Join-Path $dist $name) -Destination (Join-Path $stage ('frontend\' + $name)) -Force
  }
  Copy-Item -LiteralPath (Join-Path $dist $bundles[0]) -Destination (Join-Path $stage 'frontend') -Recurse -Force
  Copy-Item -LiteralPath (Join-Path $dist 'assets') -Destination (Join-Path $stage 'frontend') -Recurse -Force
  Copy-Item -LiteralPath (Join-Path $root 'api\app\Services\AudioProbe.php') -Destination (Join-Path $stage 'api\app\Services\AudioProbe.php') -Force
  Copy-Item -LiteralPath (Join-Path $root 'api\app\Http\Controllers\RecordingController.php') -Destination (Join-Path $stage 'api\app\Http\Controllers\RecordingController.php') -Force
  Copy-Item -LiteralPath (Join-Path $root 'api\config\recordings.php') -Destination (Join-Path $stage 'api\config\recordings.php') -Force
  Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'cpanel_oral_reading_install.sh') -Destination (Join-Path $stage 'install.sh') -Force
  Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'cpanel_oral_reading_rollback.sh') -Destination (Join-Path $stage 'rollback.sh') -Force
  @'
BACATEPAT oral-reading correction

Contents: production web assets (includes local temporary oral-reading capture) and the three-file FFprobe configuration patch. No .env, database, credentials, recordings, APK, or generated audio is included.

Install (after extracting this ZIP to a private temporary directory):
  cd /path/to/extracted-package
  export PHP_BIN=/opt/cpanel/ea-php83/root/usr/bin/php
  bash install.sh --dry-run
  bash install.sh

The installer validates PHP 8.3 and frontend references, creates a mode-700 timestamped backup under $HOME/bacatepat-deploy-backups, installs only packaged files, and refreshes Laravel config cache. It intentionally keeps the existing public config.json (including API and release gate) and does not replace .env, .htaccess, .well-known, private media or database. It prints the exact rollback path.

Rollback:
  bash rollback.sh /home/CPANEL_USER/bacatepat-deploy-backups/oral-reading-TIMESTAMP

Optional FFprobe config (only when the executable is installed):
  Add RECORDINGS_FFPROBE_BINARY=/absolute/path/to/ffprobe to the existing private API .env, then run:
  cd /home/bacatepa/bacatepat-private/api
  /opt/cpanel/ea-php83/root/usr/bin/php artisan config:cache

No FFprobe binary is bundled. Server-side audio validation remains mandatory; if unavailable, real recording submission reports service unavailable. Demo oral-reading now uses the device microphone only after a separate parent/guardian confirmation and the operating-system permission. Captures remain local and temporary, are deleted on finish/navigation/session expiry, and are never uploaded or scored.
'@ | Set-Content -LiteralPath (Join-Path $stage 'README.txt') -Encoding utf8
  node (Join-Path $root 'web\tool\validate-dist.mjs') (Join-Path $stage 'frontend')
  if ($LASTEXITCODE -ne 0) { throw 'Packaged frontend validation failed.' }
  Add-Type -AssemblyName System.IO.Compression
  if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
  $file = [IO.File]::Open($temp, [IO.FileMode]::CreateNew)
  $archive = [IO.Compression.ZipArchive]::new($file, [IO.Compression.ZipArchiveMode]::Create)
  try {
    Get-ChildItem -LiteralPath $stage -File -Recurse | ForEach-Object {
      $rel = $_.FullName.Substring($stage.Length).TrimStart('\','/').Replace('\','/')
      $entry = $archive.CreateEntry($rel, [IO.Compression.CompressionLevel]::Optimal)
      $input = [IO.File]::OpenRead($_.FullName); $stream = $entry.Open()
      try { $input.CopyTo($stream) } finally { $stream.Dispose(); $input.Dispose() }
    }
  } finally { $archive.Dispose(); $file.Dispose() }
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $check = [IO.Compression.ZipFile]::OpenRead($temp)
  try {
    $entryNames = @($check.Entries | ForEach-Object FullName)
    if ($entryNames -contains 'api/.env' -or $entryNames -match '(^|/)(node_modules|\.dart_tool|build)/') { throw 'Unexpected private/development content in package.' }
    $verify = Join-Path (Split-Path $output -Parent) ('.oral-reading-verify-' + [guid]::NewGuid().ToString('N'))
    [IO.Compression.ZipFile]::ExtractToDirectory($temp, $verify)
    try {
      node (Join-Path $root 'web\tool\validate-dist.mjs') (Join-Path $verify 'frontend')
      if ($LASTEXITCODE -ne 0) { throw 'ZIP extraction validation failed.' }
    } finally { Remove-Item -LiteralPath $verify -Recurse -Force }
  } finally { $check.Dispose() }
  Move-Item -LiteralPath $temp -Destination $output -Force
  $item = Get-Item -LiteralPath $output
  $hash = (Get-FileHash -LiteralPath $output -Algorithm SHA256).Hash
  "ZIP=$($item.FullName)`nBYTES=$($item.Length)`nSHA256=$hash`nBUNDLE=$($bundles[0])"
} finally {
  if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
  if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
}
