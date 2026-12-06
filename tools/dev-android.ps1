function Resolve-Adb([string]$projectRoot) {
    $command = Get-Command adb -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }
    $sdkPaths = @($env:ANDROID_SDK_ROOT, $env:ANDROID_HOME)
    $properties = Join-Path $projectRoot 'mobile/android/local.properties'
    if (Test-Path $properties) {
        $line = Get-Content $properties | Where-Object { $_ -match '^sdk\.dir=' } | Select-Object -First 1
        if ($line) { $sdkPaths += $line.Substring(8).Replace('\\','\').Replace('\:',':') }
    }
    if ($env:LOCALAPPDATA) { $sdkPaths += Join-Path $env:LOCALAPPDATA 'Android/sdk' }
    foreach ($sdk in $sdkPaths) {
        if ([string]::IsNullOrWhiteSpace($sdk)) { continue }
        $candidate = Join-Path $sdk 'platform-tools/adb.exe'
        if (Test-Path -LiteralPath $candidate) { return (Resolve-Path -LiteralPath $candidate).Path }
    }
    throw 'ADB tidak ditemukan pada PATH, Android SDK, atau local.properties. Pasang Android SDK Platform-Tools.'
}
function Invoke-Adb([string]$adbPath, [string[]]$arguments) {
    $preference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $output = & $adbPath @arguments 2>&1
        $code = $LASTEXITCODE
    } finally { $ErrorActionPreference = $preference }
    if ($code -ne 0) { throw "ADB gagal ($code): $($output -join ' ')" }
    return ($output | ForEach-Object { "$_" }) -join "`n"
}
function ConvertFrom-AdbDevices([string]$text) {
    foreach ($line in $text -split "`r?`n") {
        if ($line -match '^(\S+)\s+(device|unauthorized|offline)\b(.*)$' -and $Matches[1] -notmatch '^emulator-') {
            [pscustomobject]@{serial=$Matches[1];state=$Matches[2];description=$Matches[3].Trim()}
        }
    }
}
function Select-AndroidDevice($devices, [string]$requested) {
    $devices = @($devices)
    if ($requested) {
        $selected = $devices | Where-Object { $_.serial -eq $requested } | Select-Object -First 1
        if (!$selected) { throw "HP $requested tidak terhubung melalui ADB." }
    } else {
        $ready = @($devices | Where-Object { $_.state -eq 'device' })
        if ($ready.Count -gt 1) { throw "Beberapa HP terhubung. Pilih dengan -DeviceId: $(($ready.serial) -join ', ')" }
        $selected = if ($ready.Count) { $ready[0] } else { $devices | Select-Object -First 1 }
        if (!$selected) { throw 'HP Android belum terhubung. Sambungkan kabel USB data dan aktifkan USB debugging.' }
    }
    if ($selected.state -eq 'unauthorized') { throw 'USB debugging belum diizinkan. Buka kunci HP dan setujui dialog Allow USB debugging.' }
    if ($selected.state -ne 'device') { throw 'HP berstatus offline. Sambungkan ulang kabel USB dan buka kunci HP.' }
    return $selected.serial
}
function Resolve-LanAddress([string]$requested) {
    $addresses = @(Get-NetIPAddress -AddressFamily IPv4 | Where-Object {
        $_.AddressState -eq 'Preferred' -and $_.IPAddress -match '^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.)'
    })
    if ($requested) {
        if ($requested -notin $addresses.IPAddress) { throw 'LanAddress harus alamat IPv4 privat yang terpasang pada komputer ini.' }
        return $requested
    }
    $routes = @(Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue)
    $candidates = @($addresses | Where-Object { $_.InterfaceIndex -in $routes.InterfaceIndex } | Select-Object -ExpandProperty IPAddress -Unique)
    if ($candidates.Count -ne 1) { throw "Alamat LAN ambigu/tidak tersedia. Pilih -LanAddress dari: $($addresses.IPAddress -join ', ')" }
    return $candidates[0]
}
function Get-ReverseTarget([string]$listing, [int]$port) {
    foreach ($line in $listing -split "`r?`n") {
        if ($line -match "^\S+\s+tcp:$port\s+(\S+)\s*$") { return $Matches[1] }
    }
    return $null
}
function Remove-OwnedReverse($reverse) {
    if (!$reverse -or !$reverse.owned) { return }
    try {
        $listing = Invoke-Adb $reverse.adb @('-s',$reverse.device,'reverse','--list')
        if ((Get-ReverseTarget $listing $reverse.port) -eq "tcp:$($reverse.port)") {
            Invoke-Adb $reverse.adb @('-s',$reverse.device,'reverse','--remove',"tcp:$($reverse.port)") | Out-Null
        }
    } catch { [Console]::Error.WriteLine('HP terputus; mapping reverse milik startup tidak dapat diperiksa. Mapping lain tidak disentuh.') }
}
