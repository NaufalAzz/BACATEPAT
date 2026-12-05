$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$runtime = Join-Path $root '.runtime'
. (Join-Path $PSScriptRoot 'dev-processes.ps1')
$settings = Get-Content (Join-Path $runtime 'settings.json') -Raw | ConvertFrom-Json
$services = [Collections.Generic.List[object]]::new()
$state = @{owner=(Get-ProcessIdentity (Get-Process -Id $PID));status='starting';generation=$settings.generation;services=@()}
function Save-State {
    $state.services = @($services.ToArray())
    $state | ConvertTo-Json -Depth 5 | Set-Content (Join-Path $runtime 'services.tmp')
    Move-Item -LiteralPath (Join-Path $runtime 'services.tmp') -Destination (Join-Path $runtime 'services.json') -Force
}
function Start-ServiceProcess($name,$file,$arguments,$directory,$url) {
    $process = Start-Process -FilePath $file -ArgumentList $arguments -WorkingDirectory $directory -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $runtime "$name.out.log") -RedirectStandardError (Join-Path $runtime "$name.err.log")
    $identity = Get-ProcessIdentity $process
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
    $api="http://127.0.0.1:$($settings.apiPort)"
    $env:APP_DEBUG='false'
    if ($settings.mobile -ne 'none') { $env:WEB_ORIGINS=(@($settings.origins)+"http://127.0.0.1:$($settings.mobilePort)" | Select-Object -Unique) -join ',' }
    $env:API_UPSTREAM=$api; $env:PUBLIC_API_BASE='/api/v1'; $env:PORT="$($settings.webPort)"; $env:HOST='127.0.0.1'
    Start-ServiceProcess 'api' $settings.php @('artisan','serve','--host=127.0.0.1',"--port=$($settings.apiPort)",'--tries=1','--no-reload') (Join-Path $root 'api') $api
    Wait-Http "$api/up"
    Start-ServiceProcess 'worker' $settings.php @('bin/dev-services.php','worker') (Join-Path $root 'api') ''
    Start-ServiceProcess 'scheduler' $settings.php @('artisan','schedule:work') (Join-Path $root 'api') ''
    Start-ServiceProcess 'web' $settings.node @('tool/server.mjs') (Join-Path $root 'web') "http://127.0.0.1:$($settings.webPort)"
    Wait-Http "http://127.0.0.1:$($settings.webPort)/config.json"
    if ($settings.mobile -ne 'none') {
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
    $state.status='stopped'; Save-State
}
