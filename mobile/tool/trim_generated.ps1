param([switch]$Execute)

$ErrorActionPreference = 'Stop'
$mobileRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$projectRoot = (Resolve-Path (Join-Path $mobileRoot '..')).Path
$builtApk = Join-Path $mobileRoot 'build/app/outputs/flutter-apk/app-debug.apk'
$savedApk = Join-Path $mobileRoot 'artifacts/app-debug-latest.apk'

if (Get-Process -Name flutter, dart -ErrorAction SilentlyContinue) {
    throw 'Flutter/Dart masih berjalan; hentikan build terlebih dahulu.'
}

if (Test-Path -LiteralPath $builtApk) {
    if ($Execute) {
        New-Item -ItemType Directory -Path (Split-Path $savedApk -Parent) -Force | Out-Null
        Copy-Item -LiteralPath $builtApk -Destination $savedApk -Force
        if ((Get-FileHash -LiteralPath $builtApk -Algorithm SHA256).Hash -ne
            (Get-FileHash -LiteralPath $savedApk -Algorithm SHA256).Hash) {
            throw 'Salinan APK tidak cocok; build tidak dibersihkan.'
        }
    }
} elseif (!(Test-Path -LiteralPath $savedApk)) {
    throw 'APK debug belum tersedia; build tidak dibersihkan.'
}

foreach ($relative in @('build', '.dart_tool/flutter_build', '.dart_tool/hooks_runner')) {
    $candidate = Join-Path $mobileRoot $relative
    if (!(Test-Path -LiteralPath $candidate -PathType Container)) { continue }
    $target = (Resolve-Path -LiteralPath $candidate).Path
    if ($target -ne [IO.Path]::GetFullPath($candidate) -or
        !$target.StartsWith($mobileRoot + [IO.Path]::DirectorySeparatorChar,
            [StringComparison]::OrdinalIgnoreCase) -or
        !$target.StartsWith($projectRoot + [IO.Path]::DirectorySeparatorChar,
            [StringComparison]::OrdinalIgnoreCase)) {
        throw "Target tidak aman: $relative"
    }
    if (!$Execute) { Write-Output "Dapat dibersihkan: $relative"; continue }
    try {
        [IO.Directory]::Delete('\\?\' + $target, $true)
        Write-Output "Dibersihkan: $relative"
    } catch {
        if ($_.Exception.InnerException -is [UnauthorizedAccessException] -or
            $_.Exception -is [UnauthorizedAccessException]) {
            Write-Warning "Sebagian $relative masih dikunci proses lain; jalankan ulang setelah build selesai."
        } else { throw }
    }
}

Write-Output "APK dipertahankan: $savedApk"
