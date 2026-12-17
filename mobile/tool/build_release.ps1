param(
    [ValidateSet('web', 'apk', 'appbundle')][string]$Target = 'web',
    [string]$Config = 'config/production.local.json',
    [string]$BuildName,
    [int]$BuildNumber = 0,
    [switch]$Arm64,
    [switch]$CheckOnly
)
$ErrorActionPreference = 'Stop'
$mobileRoot = Split-Path $PSScriptRoot -Parent
$configFile = if ([IO.Path]::IsPathRooted($Config)) { $Config } else { Join-Path $mobileRoot $Config }
if (!(Test-Path -LiteralPath $configFile -PathType Leaf)) { throw 'Production build blocked: copy production.example.json to a private production.local.json and configure the actual HTTPS API.' }
$settings = Get-Content -LiteralPath $configFile -Raw | ConvertFrom-Json
$apiUri = $null
if (![Uri]::TryCreate([string]$settings.API_BASE_URL, [UriKind]::Absolute, [ref]$apiUri) -or
    $apiUri.Scheme -ne 'https' -or $apiUri.IsLoopback -or $apiUri.Host -eq '10.0.2.2' -or
    $apiUri.Host.EndsWith('.localhost') -or $apiUri.UserInfo -or $apiUri.Query -or $apiUri.Fragment -or
    !$apiUri.AbsolutePath.TrimEnd('/').EndsWith('/api/v1') -or
    ([string]$settings.BACATEPAT_DEMO).ToLowerInvariant() -eq 'true') {
    throw 'Production build blocked: configure a live HTTPS API ending /api/v1 and disable demo mode.'
}
if ($Target -ne 'web' -and !$env:BACATEPAT_APPLICATION_ID -and !$env:ORG_GRADLE_PROJECT_BACATEPAT_APPLICATION_ID) {
    throw 'Production build blocked: the owner-approved application ID is required.'
}
if ($Arm64 -and $Target -ne 'apk') { throw '-Arm64 hanya berlaku untuk target apk.' }
if ($Target -ne 'web') {
    try {
        $probe = Invoke-RestMethod -Method Get -Uri ($apiUri.ToString().TrimEnd('/') + '/health') -TimeoutSec 10
        if ($probe.service -ne 'bacatepat' -or $probe.status -ne 'ok') { throw 'respons health tidak sesuai' }
    } catch {
        throw 'Production APK blocked: API HTTPS belum terverifikasi pada /api/v1/health.'
    }
}
if ($CheckOnly) { Write-Output 'Production build input validation passed. Signing, hosting and device readiness require separate verification.'; exit 0 }
$arguments = @('build', $Target, '--release', "--dart-define-from-file=$configFile")
if ($Arm64) { $arguments += @('--split-per-abi', '--target-platform', 'android-arm64') }
if ($BuildName) { $arguments += "--build-name=$BuildName" }
if ($BuildNumber -gt 0) { $arguments += "--build-number=$BuildNumber" }
Push-Location $mobileRoot
try {
    & flutter @arguments
    if ($LASTEXITCODE -ne 0) { throw "Release build failed with exit code $LASTEXITCODE" }
} finally { Pop-Location }
