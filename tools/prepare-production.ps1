param([string]$Output = 'deployment/artifacts')

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$destination = if ([IO.Path]::IsPathRooted($Output)) { [IO.Path]::GetFullPath($Output) } else { [IO.Path]::GetFullPath((Join-Path $root $Output)) }
if (!$destination.StartsWith($root + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Output harus berada di dalam proyek.'
}
$webDist = Join-Path $root 'web/dist'
$webConfig = Get-Content -LiteralPath (Join-Path $webDist 'config.json') -Raw | ConvertFrom-Json
if ($webConfig.environment -ne 'production' -or $webConfig.apiBase -ne 'https://api.bacatepat.web.id/api/v1') {
    throw 'Build web production belum menggunakan API tujuan yang benar.'
}
$index = Get-Content -LiteralPath (Join-Path $webDist 'index.html') -Raw
$bundle = [regex]::Match($index, '/(src-[a-f0-9]{16})/')
if (!$bundle.Success -or !(Test-Path -LiteralPath (Join-Path $webDist $bundle.Groups[1].Value) -PathType Container)) {
    throw 'Bundle web aktif tidak ditemukan.'
}
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
New-Item -ItemType Directory -Path $destination -Force | Out-Null
$apiZip = Join-Path $destination "bacatepat-api-source-$stamp.zip"
$webZip = Join-Path $destination "bacatepat-web-$stamp.zip"

function Write-Package([string]$zipPath, [array]$entries) {
    $file = [IO.File]::Open($zipPath, [IO.FileMode]::CreateNew)
    try {
        $zip = [IO.Compression.ZipArchive]::new($file, [IO.Compression.ZipArchiveMode]::Create, $false)
        try {
            foreach ($item in $entries) {
                $entry = $zip.CreateEntry($item.Name.Replace('\', '/'), [IO.Compression.CompressionLevel]::Optimal)
                $source = [IO.File]::OpenRead($item.FullName)
                try {
                    $target = $entry.Open()
                    try { $source.CopyTo($target) } finally { $target.Dispose() }
                } finally { $source.Dispose() }
            }
        } finally { $zip.Dispose() }
    } finally { $file.Dispose() }
    $read = [IO.Compression.ZipFile]::OpenRead($zipPath)
    try {
        if ($read.Entries.Count -ne $entries.Count) { throw "Paket $zipPath tidak lengkap." }
        foreach ($entry in $read.Entries) {
            $stream = $entry.Open()
            try { $stream.CopyTo([IO.Stream]::Null) } finally { $stream.Dispose() }
        }
    } finally { $read.Dispose() }
}

$apiRoot = Join-Path $root 'api'
$apiFiles = foreach ($directory in @('app', 'bootstrap', 'config', 'database/data', 'database/migrations', 'public', 'resources', 'routes')) {
    Get-ChildItem -LiteralPath (Join-Path $apiRoot $directory) -File -Recurse | Where-Object {
        $_.FullName -notmatch '[\\/](cache|node_modules|vendor|tests)[\\/]'
    } | ForEach-Object {
        @{ FullName = $_.FullName; Name = $_.FullName.Substring($apiRoot.Length + 1) }
    }
}
$apiFiles += foreach ($name in @('artisan', 'composer.json', 'composer.lock', '.env.production.example')) {
    $file = Join-Path $apiRoot $name
    @{ FullName = $file; Name = $name }
}
$webFiles = foreach ($directory in @('assets', $bundle.Groups[1].Value)) {
    Get-ChildItem -LiteralPath (Join-Path $webDist $directory) -File -Recurse | ForEach-Object {
        @{ FullName = $_.FullName; Name = $_.FullName.Substring($webDist.Length + 1) }
    }
}
$webFiles += foreach ($name in @('index.html', 'config.json', 'asset-version.json')) {
    $file = Join-Path $webDist $name
    @{ FullName = $file; Name = $name }
}
$webFiles += @{ FullName = (Join-Path $root 'web/tool/production.htaccess'); Name = '.htaccess' }
Write-Package $apiZip $apiFiles
Write-Package $webZip $webFiles
foreach ($package in @($apiZip, $webZip)) {
    $item = Get-Item -LiteralPath $package
    Write-Output "$($item.FullName) | $($item.Length) bytes | SHA256 $((Get-FileHash -LiteralPath $package -Algorithm SHA256).Hash)"
}
Write-Output 'Paket tidak menyertakan .env, vendor, database, rekaman privat, atau aset pengembangan. Rilis tetap HOLD.'
