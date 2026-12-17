$ErrorActionPreference = 'Stop'
$mobileRoot = Split-Path $PSScriptRoot -Parent
$propertiesPath = Join-Path $mobileRoot 'android\key.properties'
if (-not (Test-Path -LiteralPath $propertiesPath -PathType Leaf)) {
    throw 'Build LAN diblokir: jalankan tool/setup_android_signing.ps1 secara interaktif terlebih dahulu.'
}

Push-Location $mobileRoot
$pubspecPath = Join-Path $mobileRoot 'pubspec.yaml'
$lockPath = Join-Path $mobileRoot 'pubspec.lock'
$originalPubspec = [IO.File]::ReadAllText($pubspecPath)
$originalLock = [IO.File]::ReadAllBytes($lockPath)
$releasePubspec = $originalPubspec -replace '(?m)^  integration_test:\r?\n    sdk: flutter\r?\n', ''
$stagedReleaseDependencies = $releasePubspec -ne $originalPubspec
try {
    if ($stagedReleaseDependencies) {
        [IO.File]::WriteAllText($pubspecPath, $releasePubspec, [Text.UTF8Encoding]::new($false))
        & flutter pub get --offline | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Dependensi rilis lokal tidak dapat disiapkan.' }
    }
    & flutter build apk --release --no-pub --split-per-abi --target-platform android-arm64 `
        '--dart-define=API_BASE_URL=http://192.168.18.49:8000/api/v1' `
        '--dart-define=BACATEPAT_LAN_BUILD=true'
    if ($LASTEXITCODE -ne 0) { throw 'Build LAN ARM64 gagal; artefak sebelumnya tidak diubah.' }

    $apk = Join-Path $mobileRoot 'build\app\outputs\flutter-apk\app-arm64-v8a-release.apk'
    if (-not (Test-Path -LiteralPath $apk -PathType Leaf)) { throw 'APK rilis tidak ditemukan setelah build.' }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [IO.Compression.ZipFile]::OpenRead($apk)
    try {
        $abis = @($archive.Entries |
            Where-Object { $_.FullName -match '^lib/([^/]+)/[^/]+\.so$' } |
            ForEach-Object { [regex]::Match($_.FullName, '^lib/([^/]+)/').Groups[1].Value } |
            Sort-Object -Unique)
        if ($abis.Count -ne 1 -or $abis[0] -ne 'arm64-v8a') {
            throw ('APK bukan ARM64 tunggal: ' + ($abis -join ', '))
        }
    } finally { $archive.Dispose() }
    $sdkProperties = Get-Content (Join-Path $mobileRoot 'android\local.properties') | Where-Object { $_ -match '^sdk.dir=' } | Select-Object -First 1
    if (-not $sdkProperties) { throw 'Android SDK tidak ditemukan di android/local.properties.' }
    $sdkRoot = $sdkProperties.Substring('sdk.dir='.Length).Replace('\:', ':').Replace('\\', '\')
    $apksigner = Get-ChildItem -LiteralPath (Join-Path $sdkRoot 'build-tools') -Filter apksigner.bat -File -Recurse |
        Sort-Object { [version]$_.Directory.Name } -Descending | Select-Object -First 1 -ExpandProperty FullName
    if (-not $apksigner) { throw 'apksigner tidak tersedia; APK belum disalin ke artifacts.' }
    $aapt = Join-Path (Split-Path $apksigner -Parent) 'aapt.exe'
    if (-not (Test-Path -LiteralPath $aapt -PathType Leaf)) { throw 'aapt tidak tersedia; identitas APK belum dapat diverifikasi.' }
    $packageLine = & $aapt dump badging $apk | Select-Object -First 1
    if ($packageLine -notmatch "^package: name='id\.bacatepat\.lantest'") {
        throw 'Identitas APK bukan varian LAN terisolasi; APK belum disalin ke artifacts.'
    }
    & $apksigner verify --verbose --print-certs $apk
    if ($LASTEXITCODE -ne 0) { throw 'Verifikasi tanda tangan APK gagal; APK belum disalin ke artifacts.' }

    $destination = Join-Path $mobileRoot ('artifacts\app-lan-arm64-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.apk')
    if (Test-Path -LiteralPath $destination) { throw 'Nama APK tujuan sudah ada; artefak sebelumnya tidak ditimpa.' }
    Copy-Item -LiteralPath $apk -Destination $destination -ErrorAction Stop
    $sourceHash = (Get-FileHash -LiteralPath $apk -Algorithm SHA256).Hash
    $copyHash = (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash
    if ($sourceHash -ne $copyHash) { throw 'Salinan APK tidak identik dengan hasil build.' }
    Write-Host ('APK LAN ARM64: ' + $destination)
    Write-Host ('Ukuran byte: ' + (Get-Item -LiteralPath $destination).Length)
} finally {
    if ($stagedReleaseDependencies) {
        [IO.File]::WriteAllText($pubspecPath, $originalPubspec, [Text.UTF8Encoding]::new($false))
        [IO.File]::WriteAllBytes($lockPath, $originalLock)
        & flutter pub get --offline | Out-Null
        if ($LASTEXITCODE -ne 0) { Write-Warning 'Dependensi pengujian belum pulih; jalankan flutter pub get --offline.' }
    }
    Pop-Location
}
