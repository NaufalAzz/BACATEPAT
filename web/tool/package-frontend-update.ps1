param(
  [string]$Dist = (Join-Path $PSScriptRoot '..\dist'),
  [string]$Output = (Join-Path $PSScriptRoot '..\..\deployment\artifacts\bacatepat-frontend-correction.zip')
)
$ErrorActionPreference = 'Stop'
$Dist = (Resolve-Path -LiteralPath $Dist).Path
$Output = [IO.Path]::GetFullPath($Output)
$indexPath = Join-Path $Dist 'index.html'
$html = [IO.File]::ReadAllText($indexPath)
$bundles = @([regex]::Matches($html, '(?:src|href)=["'']/(src-[a-f0-9]{16})/') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
if (@($bundles).Count -ne 1) { throw "index.html must reference exactly one hashed bundle; found $(@($bundles).Count)." }
$bundle = $bundles[0]
node (Join-Path $PSScriptRoot 'validate-dist.mjs') $Dist
if ($LASTEXITCODE -ne 0) { throw 'Frontend reference/dependency validation failed.' }
$artifactDir = Split-Path -Parent $Output
New-Item -ItemType Directory -Path $artifactDir -Force | Out-Null
$stage = Join-Path $artifactDir ('.frontend-patch-' + [guid]::NewGuid().ToString('N'))
$tempZip = $Output + '.tmp'
New-Item -ItemType Directory -Path $stage | Out-Null
try {
  foreach ($name in @('index.html','asset-version.json')) {
    $source = Join-Path $Dist $name
    if (!(Test-Path -LiteralPath $source -PathType Leaf)) { throw "Required frontend file missing: $name" }
    Copy-Item -LiteralPath $source -Destination (Join-Path $stage $name)
  }
  Copy-Item -LiteralPath (Join-Path $Dist $bundle) -Destination $stage -Recurse
  Copy-Item -LiteralPath (Join-Path $Dist 'assets') -Destination $stage -Recurse
  Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'install-frontend-correction.sh') -Destination (Join-Path $stage 'install.sh')
  @(
    'Paket ini hanya memperbarui frontend BACATEPAT. Jalankan dari direktori hasil ekstrak:',
    'bash install.sh --dry-run /home/bacatepa/public_html',
    'bash install.sh --install /home/bacatepa/public_html',
    'bash install.sh --rollback /home/bacatepa/public_html',
    'Backup otomatis disimpan di /home/bacatepa/bacatepat-private/backups/frontend.',
    'config.json, .htaccess, api/, .well-known/, dan media privat tidak diganti.'
  ) | Set-Content -LiteralPath (Join-Path $stage 'DEPLOY.txt') -Encoding utf8
  node (Join-Path $PSScriptRoot 'validate-dist.mjs') $stage
  if ($LASTEXITCODE -ne 0) { throw 'Packaged frontend references/dependencies failed validation.' }
  $checksumLines = @(Get-ChildItem -LiteralPath $stage -File -Recurse | Where-Object Name -ne 'SHA256SUMS' | ForEach-Object {
    $relative = $_.FullName.Substring($stage.Length).TrimStart('\','/').Replace('\','/')
    $hash = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    "$hash  $relative"
  })
  [IO.File]::WriteAllText((Join-Path $stage 'SHA256SUMS'), (($checksumLines -join "`n") + "`n"), [Text.Encoding]::ASCII)
  if (Test-Path -LiteralPath $tempZip) { Remove-Item -LiteralPath $tempZip -Force }
  Add-Type -AssemblyName System.IO.Compression
  $file = [IO.File]::Open($tempZip, [IO.FileMode]::CreateNew)
  $archive = [IO.Compression.ZipArchive]::new($file, [IO.Compression.ZipArchiveMode]::Create)
  try {
    Get-ChildItem -LiteralPath $stage -File -Recurse | ForEach-Object {
      $relative = $_.FullName.Substring($stage.Length).TrimStart('\','/').Replace('\','/')
      $entry = $archive.CreateEntry($relative, [IO.Compression.CompressionLevel]::Optimal)
      $input = [IO.File]::OpenRead($_.FullName)
      $outputStream = $entry.Open()
      try { $input.CopyTo($outputStream) } finally { $outputStream.Dispose(); $input.Dispose() }
    }
  } finally { $archive.Dispose(); $file.Dispose() }
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $verify = [IO.Compression.ZipFile]::OpenRead($tempZip)
  try {
    $names = @($verify.Entries | ForEach-Object FullName)
    if (@($names | Where-Object { $_ -match '\\' }).Count -gt 0) { throw 'ZIP entries must use forward-slash paths.' }
    $verifyRoot = Join-Path $artifactDir ('.frontend-verify-' + [guid]::NewGuid().ToString('N'))
    [IO.Compression.ZipFile]::ExtractToDirectory($tempZip, $verifyRoot)
    try {
      node (Join-Path $PSScriptRoot 'validate-dist.mjs') $verifyRoot
      if ($LASTEXITCODE -ne 0) { throw 'Final ZIP content validation failed.' }
      if (Test-Path -LiteralPath (Join-Path $verifyRoot 'config.json')) { throw 'Frontend patch must preserve the live config.json.' }
      foreach ($relative in @('install.sh','SHA256SUMS','DEPLOY.txt')) {
        if (!(Test-Path -LiteralPath (Join-Path $verifyRoot $relative) -PathType Leaf)) { throw "Package metadata missing: $relative" }
      }
    } finally { Remove-Item -LiteralPath $verifyRoot -Recurse -Force }
  } finally { $verify.Dispose() }
  Move-Item -LiteralPath $tempZip -Destination $Output -Force
  $hash = (Get-FileHash -LiteralPath $Output -Algorithm SHA256).Hash
  $size = (Get-Item -LiteralPath $Output).Length
  Write-Output "Frontend correction ZIP: $Output"
  Write-Output "Bundle: $bundle; bytes: $size; SHA-256: $hash"
} finally {
  if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
  if (Test-Path -LiteralPath $tempZip) { Remove-Item -LiteralPath $tempZip -Force }
}
