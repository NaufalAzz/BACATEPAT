$ErrorActionPreference = 'Stop'
Set-Location (Resolve-Path "$PSScriptRoot/../..")
$env:APP_ENV = 'testing'
$env:APP_DEBUG = 'false'
$env:DB_HOST = '127.0.0.1'
$env:DB_PORT = '3308'
$env:DB_DATABASE = 'bacatepat_qa_20261203'
$env:DB_USERNAME = 'root'
$env:DB_PASSWORD = ''
$env:CACHE_STORE = 'file'
$env:RECORDING_RETENTION_APPROVED = 'false'
$env:RECORDING_RETENTION_DELETE_ENABLED = 'false'
$env:RECORDING_RETENTION_NOTIFY_ENABLED = 'false'
$probeDirectory = Join-Path (Get-Location) 'mobile/.dart_tool/final-qa-ffmpeg'
if (Test-Path "$probeDirectory/ffprobe.exe") { $env:PATH = "$probeDirectory;$env:PATH" }
php -S 127.0.0.1:8009 web/tool/qa_router.php
