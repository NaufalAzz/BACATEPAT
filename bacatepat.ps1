param(
    [ValidateSet('start','stop','status','check')][string]$Action = 'start',
    [ValidateSet('none','chrome','edge')][string]$Mobile = 'none',
    [ValidateRange(1024,65535)][int]$ApiPort = 8000,
    [ValidateRange(1024,65535)][int]$WebPort = 5174,
    [ValidateRange(1024,65535)][int]$MobilePort = 5175,
    [string]$Ffmpeg,
    [switch]$EnableGeneration
)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$runtime = Join-Path $root '.runtime'
New-Item -ItemType Directory -Path $runtime -Force | Out-Null
. (Join-Path $root 'tools/dev-processes.ps1')
$lock = $null
try {
    try { $lock = [IO.File]::Open((Join-Path $runtime 'control.lock'), 'OpenOrCreate', 'ReadWrite', 'None') }
    catch { throw 'Perintah startup lain sedang berjalan. Coba lagi sebentar.' }
    $statePath = Join-Path $runtime 'services.json'
    $state = if (Test-Path $statePath) { Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json } else { $null }
    $running = $state -and (Test-OwnedProcess $state.owner)
    if ($Action -eq 'status') {
        if (!$running) { Write-Output 'BACATEPAT: STOPPED'; exit 0 }
        Write-Output "BACATEPAT: $($state.status); Gemini $($state.generation)"
        foreach ($service in $state.services) { Write-Output "$($service.name): $(if(Test-OwnedProcess $service){'RUNNING'}else{'STOPPED'}) $($service.url)" }
        exit 0
    }
    if ($Action -eq 'stop') {
        if (!$running) {
            if ($state) { foreach ($service in $state.services) { Stop-OwnedTree $service } }
            Write-Output 'Tidak ada supervisor aktif; sisa proses milik startup dibersihkan jika ada. Proses lain tidak disentuh.'; exit 0
        }
        Set-Content -LiteralPath (Join-Path $runtime 'stop') -Value 'stop'
        $deadline = (Get-Date).AddSeconds(30)
        while ((Test-OwnedProcess $state.owner) -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 250 }
        if (Test-OwnedProcess $state.owner) { throw 'Shutdown belum selesai; proses lain tidak dihentikan. Periksa .runtime/supervisor.err.log.' }
        Write-Output 'Seluruh layanan milik startup BACATEPAT dihentikan.'; exit 0
    }
    if ($running) { Write-Output 'BACATEPAT sudah berjalan. Gunakan .\bacatepat.ps1 status atau stop sebelum mengganti konfigurasi.'; exit 0 }
    if ($state) { foreach ($service in $state.services) { if(Test-OwnedProcess $service){throw 'Sisa layanan startup masih aktif. Jalankan .\bacatepat.ps1 stop terlebih dahulu.'} } }
    $existing = @(Get-CimInstance Win32_Process -Filter "Name = 'php.exe'" | Where-Object {
        $_.CommandLine -match '(artisan\s+(schedule:work|schedule:run)|dev-services\.php["\s]+worker|artisan\s+queue:work.*learning.audio)'
    })
    if ($existing.Count) { throw 'Worker/scheduler PHP sudah berjalan di luar supervisor. Hentikan melalui terminal asal sebelum startup; proses tersebut tidak disentuh.' }
    foreach ($file in @('api/vendor/autoload.php','api/.env','web/tool/server.mjs')) {
        if (!(Test-Path (Join-Path $root $file))) { throw "Dependency belum tersedia: $file" }
    }
    $php = (Get-Command php -ErrorAction Stop).Source
    $node = (Get-Command node -ErrorAction Stop).Source
    $nodeVersion = & $node --version
    if ([int]($nodeVersion.TrimStart('v').Split('.')[0]) -lt 20) { throw 'Node.js minimal versi 20.' }
    $flutter = ''
    if ($Mobile -ne 'none') {
        $flutter = (Get-Command flutter -ErrorAction Stop).Source
        if (!(Test-Path (Join-Path $root 'mobile/.dart_tool/package_config.json'))) { throw 'Jalankan flutter pub get dari folder mobile terlebih dahulu.' }
    }
    $ports = @($ApiPort,$WebPort)
    if ($Mobile -ne 'none') { $ports += $MobilePort }
    if (@($ports | Select-Object -Unique).Count -ne $ports.Count) { throw 'Port API, website, dan Flutter harus berbeda.' }
    foreach ($port in $ports) {
        $listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,$port)
        try { $listener.Start() } catch { throw "Port $port sedang digunakan. Tidak ada proses yang dihentikan." } finally { $listener.Stop() }
    }
    $oldApproval = $env:BACATEPAT_ENABLE_GENERATION; $oldFfmpeg = $env:GEMINI_TTS_FFMPEG
    try {
        $env:BACATEPAT_ENABLE_GENERATION = if ($EnableGeneration) { '1' } else { '0' }
        if ($Ffmpeg) { $env:GEMINI_TTS_FFMPEG = $Ffmpeg }
        $preflight = & $php -d display_errors=stderr -d zend.exception_ignore_args=1 (Join-Path $root 'api/bin/dev-services.php') check
        if ($LASTEXITCODE -ne 0) { throw 'Pemeriksaan awal gagal; tidak ada layanan baru yang dijalankan.' }
        $ready = $preflight | ConvertFrom-Json
        Write-Output "Database/schema/dependency/FFmpeg: READY; Gemini $($ready.generation); catatan kuota $($ready.quota_day): $($ready.quota_used)/10."
        if ($Action -eq 'check') { exit 0 }
        $env:GEMINI_TTS_FFMPEG = $ready.ffmpeg
        $settings = @{php=$php;node=$node;flutter=$flutter;mobile=$Mobile;apiPort=$ApiPort;webPort=$WebPort;mobilePort=$MobilePort;generation=$ready.generation;origins=@($ready.origins)}
        $settings | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $runtime 'settings.json')
        Remove-Item -LiteralPath (Join-Path $runtime 'stop') -Force -ErrorAction SilentlyContinue
        $supervisor = Start-Process -FilePath (Get-Process -Id $PID).Path -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',('"'+(Join-Path $root 'tools/dev-supervisor.ps1')+'"')) -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $runtime 'supervisor.out.log') -RedirectStandardError (Join-Path $runtime 'supervisor.err.log')
        $deadline = (Get-Date).AddSeconds(60)
        do {
            Start-Sleep -Milliseconds 300
            if ($supervisor.HasExited) { throw 'Startup gagal. Periksa .runtime/supervisor.err.log; layanan yang dibuat dibersihkan.' }
            $started = if(Test-Path $statePath){Get-Content $statePath -Raw | ConvertFrom-Json}else{$null}
            if ($started -and $started.owner.id -eq $supervisor.Id -and $started.status -eq 'ready') {
                foreach ($service in $started.services) { Write-Output "$($service.name): RUNNING $($service.url)" }
                Write-Output 'Shutdown: .\bacatepat.ps1 stop'; exit 0
            }
        } while ((Get-Date) -lt $deadline)
        Set-Content -LiteralPath (Join-Path $runtime 'stop') -Value 'stop'
        throw 'Startup timeout; shutdown diminta. Periksa .runtime/supervisor.err.log.'
    } finally { $env:BACATEPAT_ENABLE_GENERATION=$oldApproval; $env:GEMINI_TTS_FFMPEG=$oldFfmpeg }
} catch { [Console]::Error.WriteLine($_.Exception.Message); exit 1 }
finally { if ($lock) { $lock.Dispose() } }
