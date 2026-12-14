param(
    [ValidateSet('start','stop','status','check','restart')][string]$Action = 'start',
    [ValidateSet('none','chrome','edge','android')][string]$Mobile = 'none',
    [ValidateSet('usb','lan')][string]$Connection = 'usb',
    [switch]$LAN,
    [string]$DeviceId,
    [string]$LanAddress,
    [ValidateRange(1024,65535)][int]$ApiPort = 8000,
    [ValidateRange(1024,65535)][int]$WebPort = 5174,
    [ValidateRange(1024,65535)][int]$MobilePort = 5175,
    [string]$Ffmpeg,
    [switch]$HoldGeneration
)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$runtime = Join-Path $root '.runtime'
New-Item -ItemType Directory -Path $runtime -Force | Out-Null
. (Join-Path $root 'tools/dev-processes.ps1')
. (Join-Path $root 'tools/dev-android.ps1')
$lock = $null
try {
    try { $lock = [IO.File]::Open((Join-Path $runtime 'control.lock'), 'OpenOrCreate', 'ReadWrite', 'None') }
    catch { throw 'Perintah startup lain sedang berjalan. Coba lagi sebentar.' }
    $statePath = Join-Path $runtime 'services.json'
    $state = if (Test-Path $statePath) { Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json } else { $null }
    if ($Action -eq 'restart' -and (Test-Path (Join-Path $runtime 'settings.json'))) {
        $previousSettings = Get-Content -LiteralPath (Join-Path $runtime 'settings.json') -Raw | ConvertFrom-Json
        if ($Mobile -eq 'none' -and $previousSettings.mobile) { $Mobile = $previousSettings.mobile }
        if (!$DeviceId -and $previousSettings.device) { $DeviceId = $previousSettings.device }
        if ($Connection -eq 'usb' -and $previousSettings.connection) { $Connection = $previousSettings.connection }
        if ($ApiPort -eq 8000 -and $previousSettings.apiPort) { $ApiPort = [int]$previousSettings.apiPort }
        if ($WebPort -eq 5174 -and $previousSettings.webPort) { $WebPort = [int]$previousSettings.webPort }
        if ($MobilePort -eq 5175 -and $previousSettings.mobilePort) { $MobilePort = [int]$previousSettings.mobilePort }
    }
    if ($LAN) { $Connection = 'lan' }
    $running = $state -and (Test-OwnedProcess $state.owner)
    if ($Action -eq 'status') {
        if (!$running) { Write-Output 'BACATEPAT: STOPPED'; exit 0 }
        Write-Output "BACATEPAT: $($state.status); Gemini $($state.generation)"
        foreach ($service in $state.services) { Write-Output "$($service.name): $(if(Test-OwnedProcess $service){'RUNNING'}else{'STOPPED'}) $($service.url)" }
        $savedSettings=Get-Content -LiteralPath (Join-Path $runtime 'settings.json') -Raw -ErrorAction SilentlyContinue | ConvertFrom-Json
        if ($savedSettings.connection -eq 'lan') { Write-Output "LAN APK API: http://$($savedSettings.mobileHost):$($savedSettings.apiPort)/api/v1" }
        exit 0
    }
    if ($Action -eq 'stop') {
        if (!$running) {
            if ($state) { foreach ($service in $state.services) { Stop-OwnedTree $service } }
            if ($state) { Remove-OwnedReverse $state.reverse }
            Write-Output 'Tidak ada supervisor aktif; sisa proses milik startup dibersihkan jika ada. Proses lain tidak disentuh.'; exit 0
        }
        Set-Content -LiteralPath (Join-Path $runtime 'stop') -Value 'stop'
        $deadline = (Get-Date).AddSeconds(30)
        while ((Test-OwnedProcess $state.owner) -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 250 }
        if (Test-OwnedProcess $state.owner) { throw 'Shutdown belum selesai; proses lain tidak dihentikan. Periksa .runtime/supervisor.err.log.' }
        Write-Output 'Seluruh layanan milik startup BACATEPAT dihentikan.'; exit 0
    }
    if (($Action -eq 'start' -and !$running) -or $Action -eq 'restart') {
        $ownedProcessIds = if ($running) { @($state.services | Where-Object { Test-OwnedProcess $_ } | ForEach-Object { [int]$_.id }) } else { @() }
        $existing = @(Get-CimInstance Win32_Process -Filter "Name = 'php.exe'" | Where-Object {
            $_.ProcessId -notin $ownedProcessIds -and $_.CommandLine -match '(artisan\s+(schedule:work|schedule:run)|dev-services\.php["\s]+worker|artisan\s+queue:work.*learning.audio)'
        })
        if ($existing.Count) { throw "Worker/scheduler PHP di luar supervisor masih aktif (PID $($existing.ProcessId -join ', ')). Startup dibatalkan tanpa menghentikan layanan lain." }
    }
    if ($Action -eq 'restart' -and $running) {
        Set-Content -LiteralPath (Join-Path $runtime 'stop') -Value 'restart'
        $deadline = (Get-Date).AddSeconds(30)
        while ((Test-OwnedProcess $state.owner) -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 250 }
        if (Test-OwnedProcess $state.owner) { throw 'Restart dibatalkan: layanan lama belum berhenti. Proses lain tidak dihentikan.' }
        $state = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json
        foreach ($service in $state.services) { if (Test-OwnedProcess $service) { throw 'Restart dibatalkan karena masih ada proses layanan lama.' } }
        $running = $false
        Write-Output 'Layanan lama berhenti; menyalakan konfigurasi terbaru.'
    }
    if ($running) { Write-Output 'BACATEPAT sudah berjalan. Gunakan .\bacatepat.ps1 status atau stop sebelum mengganti konfigurasi.'; exit 0 }
    if ($state) { foreach ($service in $state.services) { if(Test-OwnedProcess $service){throw 'Sisa layanan startup masih aktif. Jalankan .\bacatepat.ps1 stop terlebih dahulu.'} } }
    foreach ($file in @('api/vendor/autoload.php','api/.env','web/tool/server.mjs')) {
        if (!(Test-Path (Join-Path $root $file))) { throw "Dependency belum tersedia: $file" }
    }
    $php = (Get-Command php -ErrorAction Stop).Source
    $node = (Get-Command node -ErrorAction Stop).Source
    $ffmpegBinDirectory = [IO.Path]::GetFullPath((Join-Path $root 'tools/ffmpeg/bin'))
    $bundledFfmpeg = Join-Path $ffmpegBinDirectory 'ffmpeg.exe'
    $bundledFfprobe = Join-Path $ffmpegBinDirectory 'ffprobe.exe'
    if (!(Test-Path -LiteralPath $bundledFfmpeg -PathType Leaf)) { throw "FFmpeg tidak ditemukan: $bundledFfmpeg" }
    if (!(Test-Path -LiteralPath $bundledFfprobe -PathType Leaf)) { throw "FFprobe tidak ditemukan: $bundledFfprobe" }
    $nodeVersion = & $node --version
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($nodeVersion) -or $nodeVersion -notmatch '^v(\d+)\.') { throw 'Node.js tidak dapat dijalankan atau respons versi tidak valid.' }
    if ([int]$Matches[1] -lt 20) { throw 'Node.js minimal versi 20.' }
    $flutter = ''
    if ($Mobile -ne 'none') {
        $flutterCommand = Get-Command flutter -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($flutterCommand) { $flutter=$flutterCommand.Source }
        else {
            $properties=Join-Path $root 'mobile/android/local.properties'
            $sdkLine=if(Test-Path $properties){Get-Content $properties | Where-Object {$_ -match '^flutter\.sdk='} | Select-Object -First 1}else{$null}
            if($sdkLine){$candidate=Join-Path ($sdkLine.Substring(12).Replace('\\','\').Replace('\:',':')) 'bin/flutter.bat'; if(Test-Path -LiteralPath $candidate){$flutter=$candidate}}
            if(!$flutter){throw 'Flutter SDK tidak ditemukan pada PATH atau mobile/android/local.properties.'}
        }
        if (!(Test-Path (Join-Path $root 'mobile/.dart_tool/package_config.json'))) {
            Push-Location (Join-Path $root 'mobile')
            try { & $flutter pub get; if($LASTEXITCODE -ne 0){throw 'Dependency Flutter gagal dipasang.'} } finally { Pop-Location }
        }
    }
    $adb = ''; $device = ''; $apiBind = '127.0.0.1'; $mobileHost = '127.0.0.1'
    if ($Connection -eq 'lan') {
        $mobileHost=Resolve-LanAddress $LanAddress
        Test-PrivateLanProfile $mobileHost
        $apiBind=$mobileHost
        Write-Output "LAN: $mobileHost; API hanya di antarmuka ini. MySQL tetap lokal."
    } elseif ($LanAddress) { throw '-LanAddress hanya berlaku bersama -LAN atau -Connection lan.' }
    if ($Mobile -eq 'android') {
        $adb = Resolve-Adb $root
        $devices = @(ConvertFrom-AdbDevices (Invoke-Adb $adb @('devices','-l')))
        $device = Select-AndroidDevice $devices $DeviceId
        Write-Output "Android: $device via $(Get-AndroidTransport $device); API $(if($Connection -eq 'lan'){'LAN'}else{'ADB reverse'})"
    }
    $ports = @($ApiPort,$WebPort)
    if ($Mobile -in @('chrome','edge')) { $ports += $MobilePort }
    if (@($ports | Select-Object -Unique).Count -ne $ports.Count) { throw 'Port API, website, dan Flutter harus berbeda.' }
    foreach ($port in $ports) {
        $listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,$port)
        try { $listener.Start() } catch { throw "Port $port sedang digunakan. Tidak ada proses yang dihentikan." } finally { $listener.Stop() }
    }
    $oldHold = $env:BACATEPAT_FORCE_HOLD; $oldFfmpeg = $env:GEMINI_TTS_FFMPEG; $oldPath = $env:PATH
    try {
        $env:BACATEPAT_FORCE_HOLD = if ($HoldGeneration) { '1' } else { '0' }
        $env:PATH = "$ffmpegBinDirectory;$oldPath"
        if ($Ffmpeg) { $env:GEMINI_TTS_FFMPEG = $Ffmpeg }
        $preflight = & $php -d display_errors=stderr -d zend.exception_ignore_args=1 (Join-Path $root 'api/bin/dev-services.php') check
        if ($LASTEXITCODE -ne 0) { throw 'Pemeriksaan awal gagal; tidak ada layanan baru yang dijalankan.' }
        $ready = $preflight | ConvertFrom-Json
        if (!$ready -or !$ready.ok -or [string]::IsNullOrWhiteSpace($ready.ffmpeg)) { throw 'Preflight backend tidak menghasilkan konfigurasi valid.' }
        $audioBinaries = @{}
        foreach ($kind in @('ffmpeg','ffprobe')) {
            $value = [string]$ready.$kind
            if (Test-Path -LiteralPath $value -PathType Leaf) { $binary = [IO.Path]::GetFullPath($value) }
            else {
                $command = Get-Command $value -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
                if (!$command) { throw "$($kind.ToUpperInvariant()) tidak ditemukan atau tidak dapat dijalankan: $value" }
                $binary = [IO.Path]::GetFullPath($command.Source)
            }
            if (!(Test-Path -LiteralPath $binary -PathType Leaf)) { throw "$($kind.ToUpperInvariant()) tidak tersedia: $binary" }
            & $binary -version 2>$null | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "$($kind.ToUpperInvariant()) ditemukan tetapi gagal dijalankan: $binary" }
            $audioBinaries[$kind] = $binary
        }
        Write-Output "Database/schema/dependency/FFmpeg: READY; Gemini $($ready.generation); catatan kuota $($ready.quota_day): $($ready.quota_used)/10."
        if ($Action -eq 'check') { exit 0 }
        $env:GEMINI_TTS_FFMPEG = $ready.ffmpeg
        $audioToolsDirectories = @(@($audioBinaries.ffmpeg,$audioBinaries.ffprobe) | ForEach-Object { Split-Path -Parent $_ } | Select-Object -Unique)
        $settings = @{php=$php;node=$node;flutter=$flutter;mobile=$Mobile;apiPort=$ApiPort;webPort=$WebPort;mobilePort=$MobilePort;generation=$ready.generation;studio=$ready.studio;origins=@($ready.origins);adb=$adb;device=$device;connection=$Connection;apiBind=$apiBind;mobileHost=$mobileHost;ffmpegPath=$audioBinaries.ffmpeg;ffprobePath=$audioBinaries.ffprobe;audioToolsDirectories=$audioToolsDirectories}
        $settings | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $runtime 'settings.json')
        Remove-Item -LiteralPath (Join-Path $runtime 'stop') -Force -ErrorAction SilentlyContinue
        $supervisor = Start-Process -FilePath (Get-Process -Id $PID).Path -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',('"'+(Join-Path $root 'tools/dev-supervisor.ps1')+'"')) -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $runtime 'supervisor.out.log') -RedirectStandardError (Join-Path $runtime 'supervisor.err.log')
        $deadline = (Get-Date).AddSeconds(60)
        do {
            Start-Sleep -Milliseconds 300
            if ($supervisor.HasExited) { $detail=Get-Content (Join-Path $runtime 'supervisor.err.log') -Tail 3 -ErrorAction SilentlyContinue; throw "Startup gagal: $($detail -join ' ')" }
            $started = if(Test-Path $statePath){Get-Content $statePath -Raw | ConvertFrom-Json}else{$null}
            if ($started -and $started.owner.id -eq $supervisor.Id -and $started.status -eq 'ready') {
                foreach ($service in $started.services) { Write-Output "$($service.name): RUNNING $($service.url)" }
                if ($Connection -eq 'lan') {
                    $lanApi="http://$($mobileHost):$ApiPort/api/v1"
                    Write-Output "APK LAN API: $lanApi"
                    Write-Output "Debug APK: flutter build apk --debug --dart-define=API_BASE_URL=$lanApi (jalankan dari mobile; build ulang bila IP berubah)."
                }
                Write-Output 'Shutdown: .\bacatepat.ps1 stop'; exit 0
            }
        } while ((Get-Date) -lt $deadline)
        Set-Content -LiteralPath (Join-Path $runtime 'stop') -Value 'stop'
        throw 'Startup timeout; shutdown diminta. Periksa .runtime/supervisor.err.log.'
    } finally { $env:BACATEPAT_FORCE_HOLD=$oldHold; $env:GEMINI_TTS_FFMPEG=$oldFfmpeg; $env:PATH=$oldPath }
} catch { [Console]::Error.WriteLine($_.Exception.Message); [Console]::Error.WriteLine($_.ScriptStackTrace); exit 1 }
finally { if ($lock) { $lock.Dispose() } }
