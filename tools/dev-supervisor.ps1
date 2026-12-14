$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$runtime = Join-Path $root '.runtime'
. (Join-Path $PSScriptRoot 'dev-processes.ps1')
. (Join-Path $PSScriptRoot 'dev-android.ps1')
$settings = Get-Content (Join-Path $runtime 'settings.json') -Raw | ConvertFrom-Json
$services = [Collections.Generic.List[object]]::new()
$state = @{owner=(Get-ProcessIdentity (Get-Process -Id $PID));status='starting';generation=$settings.generation;services=@();reverse=$null}
function Save-State {
    $state.services = @($services.ToArray())
    $state | ConvertTo-Json -Depth 5 | Set-Content (Join-Path $runtime 'services.tmp')
    Move-Item -LiteralPath (Join-Path $runtime 'services.tmp') -Destination (Join-Path $runtime 'services.json') -Force
}
function Start-ServiceProcess($name,$file,$arguments,$directory,$url) {
    $process = Start-Process -FilePath $file -ArgumentList $arguments -WorkingDirectory $directory -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $runtime "$name.out.log") -RedirectStandardError (Join-Path $runtime "$name.err.log")
    $identity = Get-ProcessIdentity $process
    if (!$identity) { throw "Proses $name berhenti sebelum identitasnya dapat diperiksa. Periksa .runtime/$name.err.log." }
    $identity.name=$name; $identity.url=$url
    $services.Add($identity); Save-State
}
function Wait-Http($url) {
    $deadline=(Get-Date).AddSeconds(40)
    do {
        if (Test-Path (Join-Path $runtime 'stop')) { throw 'Startup dibatalkan.' }
        try { $response=Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 2; if($response.StatusCode -eq 200){return} } catch {}
        Start-Sleep -Milliseconds 300
    } while((Get-Date) -lt $deadline)
    throw "Layanan belum siap: $url"
}
try {
    Save-State
    $api="http://$($settings.apiBind):$($settings.apiPort)"
    $env:APP_DEBUG='false'
    foreach ($kind in @('ffmpeg','ffprobe')) {
        $binary = if ($kind -eq 'ffmpeg') { [string]$settings.ffmpegPath } else { [string]$settings.ffprobePath }
        if ([string]::IsNullOrWhiteSpace($binary) -or !(Test-Path -LiteralPath $binary -PathType Leaf)) {
            throw "$($kind.ToUpperInvariant()) tidak tersedia untuk layanan backend: $binary"
        }
        & $binary -version 2>$null | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "$($kind.ToUpperInvariant()) tidak dapat dijalankan oleh layanan backend: $binary" }
    }
    $audioToolsDirectories = @($settings.audioToolsDirectories | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Container) })
    if (!$audioToolsDirectories.Count) { throw 'Folder FFmpeg/FFprobe tidak tersedia untuk layanan backend.' }
    $inheritedPath = if ($env:PATH) { $env:PATH } else { '' }
    $env:PATH = (@($audioToolsDirectories) + @($inheritedPath -split ';' | Where-Object { $_ })) -join ';'
    if ($settings.mobile -in @('chrome','edge')) { $env:WEB_ORIGINS=(@($settings.origins)+"http://127.0.0.1:$($settings.mobilePort)" | Select-Object -Unique) -join ',' }
    $env:API_UPSTREAM=$api; $env:PUBLIC_API_BASE='/api/v1'; $env:PORT="$($settings.webPort)"; $env:HOST='127.0.0.1'
    Start-ServiceProcess 'api' $settings.php @('artisan','serve',"--host=$($settings.apiBind)","--port=$($settings.apiPort)",'--tries=1','--no-reload') (Join-Path $root 'api') $api
    Wait-Http "$api/api/v1/health"
    if ((Invoke-RestMethod "$api/api/v1/health").service -ne 'bacatepat') { throw 'API yang merespons bukan BACATEPAT.' }
    if ($settings.generation -eq 'ENABLED') {
        Start-ServiceProcess 'worker' $settings.php @('artisan','queue:work','learning_audio','--queue=learning-audio','--timeout=210','--tries=0') (Join-Path $root 'api') 'learning_audio:learning-audio (generation ENABLED)'
    } else {
        Start-ServiceProcess 'worker' $settings.php @('bin/dev-services.php','worker') (Join-Path $root 'api') 'learning_audio:learning-audio (HOLD)'
    }
    if ($settings.studio -eq 'ENABLED') {
        Start-ServiceProcess 'studio' $settings.php @('artisan','queue:work','database','--queue=studio','--timeout=75','--tries=1') (Join-Path $root 'api') 'database:studio (DeepSeek)'
    }
    Start-ServiceProcess 'scheduler' $settings.php @('artisan','schedule:work') (Join-Path $root 'api') 'Laravel schedule:work'
    Start-ServiceProcess 'web' $settings.node @('tool/server.mjs') (Join-Path $root 'web') "http://127.0.0.1:$($settings.webPort)"
    Wait-Http "http://127.0.0.1:$($settings.webPort)/config.json"
    if ($settings.mobile -eq 'android') {
        $device=$settings.device; $adb=$settings.adb; $port=[int]$settings.apiPort
        if ($settings.connection -eq 'usb') {
            $listing=Invoke-Adb $adb @('-s',$device,'reverse','--list')
            $target=Get-ReverseTarget $listing $port
            if ($target -and $target -ne "tcp:$port") { throw "Port reverse $port pada HP sudah dipakai untuk $target. Mapping tidak ditimpa." }
            if (!$target) {
                try { Invoke-Adb $adb @('-s',$device,'reverse','--no-rebind',"tcp:$port","tcp:$port") | Out-Null }
                catch {
                    if ((Get-AndroidTransport $device) -eq 'Wi-Fi') { throw 'ADB reverse tidak didukung pada koneksi Wi-Fi ini. Gunakan .\bacatepat.ps1 start -LAN -Mobile android pada jaringan Private tepercaya.' }
                    throw
                }
                $state.reverse=@{adb=$adb;device=$device;port=$port;owned=$true}; Save-State
            }
            if ((Get-ReverseTarget (Invoke-Adb $adb @('-s',$device,'reverse','--list')) $port) -ne "tcp:$port") { throw 'ADB reverse belum aktif.' }
        }
        $mobileApi="http://$($settings.mobileHost):$port/api/v1"
        $probe="(printf 'GET /api/v1/health HTTP/1.0\r\nHost: $($settings.mobileHost)\r\n\r\n'; sleep 2) | toybox nc -W 5 -w 5 $($settings.mobileHost) $port"
        $reply=Invoke-Adb $adb @('-s',$device,'shell',$probe)
        if ($reply -notmatch '"service"\s*:\s*"bacatepat"') { throw 'HP belum dapat menjangkau API. Periksa ADB reverse atau izin firewall khusus jaringan Private untuk mode LAN.' }
        Start-ServiceProcess 'flutter' $settings.flutter @('run','--debug','-d',$device,"--dart-define=API_BASE_URL=$mobileApi") (Join-Path $root 'mobile') "Android $device -> $mobileApi (compiling)"
    } elseif ($settings.mobile -ne 'none') {
        Start-ServiceProcess 'flutter' $settings.flutter @('run','-d',$settings.mobile,"--web-port=$($settings.mobilePort)",'--web-hostname=127.0.0.1',"--dart-define=API_BASE_URL=$api/api/v1") (Join-Path $root 'mobile') "http://127.0.0.1:$($settings.mobilePort) (compiling)"
    }
    Start-Sleep -Seconds 1
    foreach ($service in $services) { if(!(Test-OwnedProcess $service)){throw "Layanan berhenti: $($service.name). Periksa log di .runtime."} }
    $state.status='ready'; Save-State
    while (!(Test-Path (Join-Path $runtime 'stop'))) {
        foreach ($service in $services) { if(!(Test-OwnedProcess $service)){throw "Layanan berhenti: $($service.name). Periksa log di .runtime."} }
        foreach ($service in $services) {
            if ($service.name -eq 'flutter' -and $service.url.EndsWith(' (compiling)') -and
                (Select-String -LiteralPath (Join-Path $runtime 'flutter.out.log') -Pattern 'Flutter run key commands' -Quiet)) {
                $service.url=$service.url.Replace(' (compiling)',''); Save-State
            }
        }
        Start-Sleep -Milliseconds 500
    }
} catch { [Console]::Error.WriteLine($_.Exception.Message) }
finally {
    for ($i=$services.Count-1; $i -ge 0; $i--) { Stop-OwnedTree $services[$i] }
    Remove-OwnedReverse $state.reverse
    $state.status='stopped'; Save-State
}
