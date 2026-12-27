param(
  [string]$Output = (Join-Path $PSScriptRoot '..\..\..\deployment\artifacts\bacatepat-private-account-migration.zip'),
  [string]$KeyFile = (Join-Path $PSScriptRoot '..\..\..\deployment\private\bacatepat-account-migration-20261217.key.dpapi')
)
$ErrorActionPreference='Stop'
$repo=(Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$Output=[IO.Path]::GetFullPath($Output);$KeyFile=[IO.Path]::GetFullPath($KeyFile)
$privateDir=Split-Path -Parent $KeyFile;New-Item -ItemType Directory -Path $privateDir -Force|Out-Null
if(!(Test-Path -LiteralPath $KeyFile)){
  $legacy=Join-Path $privateDir 'bacatepat-account-migration-20261217.key'
  if(Test-Path -LiteralPath $legacy){$plainKey=[IO.File]::ReadAllText($legacy).Trim();Remove-Item -LiteralPath $legacy -Force}
  else{$bytes=New-Object byte[] 32;[Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes);$plainKey=[Convert]::ToBase64String($bytes).TrimEnd('=').Replace('+','-').Replace('/','_');[Array]::Clear($bytes,0,$bytes.Length)}
  $secure=ConvertTo-SecureString -String $plainKey -AsPlainText -Force
  [IO.File]::WriteAllText($KeyFile,(ConvertFrom-SecureString -SecureString $secure),[Text.UTF8Encoding]::new($false))
  $plainKey=$null;$secure.Dispose()
}
$secure=ConvertTo-SecureString -String ([IO.File]::ReadAllText($KeyFile).Trim())
$bstr=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
try{$key=[Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)}finally{[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr);$secure.Dispose()}
if($key.Length -lt 24){throw 'Local package key is invalid.'}
$artifactDir=Split-Path -Parent $Output;New-Item -ItemType Directory -Path $artifactDir -Force|Out-Null
$stage=Join-Path $privateDir ('.account-migration-stage-'+[guid]::NewGuid().ToString('N'))
$tempZip=$Output+'.tmp';New-Item -ItemType Directory -Path $stage|Out-Null
try{
  $plain=Join-Path $stage '.private-payload.json';$encrypted=Join-Path $stage 'payload.enc'
  $env:BCT_MIGRATION_PAYLOAD_OUT=$plain
  $exportResult=php (Join-Path $PSScriptRoot 'export.php') 2>&1
  if($LASTEXITCODE -ne 0){throw 'Selective local export failed; no package was created.'}
  $summaryLine=@($exportResult|Where-Object{$_ -match '^\s*\{"package_id"'})|Select-Object -Last 1
  if(!$summaryLine){throw 'Exporter did not return a valid record-count summary.'}
  $summary=$summaryLine|ConvertFrom-Json
  $env:BCT_MIGRATION_KEY=$key
  php (Join-Path $PSScriptRoot 'crypto-cli.php') encrypt $plain $encrypted
  if($LASTEXITCODE -ne 0){throw 'Private payload encryption failed.'}
  $roundtrip=Join-Path $stage '.roundtrip.json'
  php (Join-Path $PSScriptRoot 'crypto-cli.php') decrypt $encrypted $roundtrip
  if($LASTEXITCODE -ne 0 -or (Get-FileHash -LiteralPath $plain -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $roundtrip -Algorithm SHA256).Hash){throw 'Encrypted payload round-trip verification failed.'}
  Remove-Item -LiteralPath $roundtrip -Force
  Remove-Item -LiteralPath $plain -Force
  $env:BCT_MIGRATION_PAYLOAD_OUT=$null
  $files=@('AccountMigrationImporter.php','PackageCrypto.php','import.php','backup.php','rollback.php','install.sh','rollback.sh','README.txt')
  foreach($name in $files){Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination (Join-Path $stage $name)}
  $manifest=[ordered]@{schema_version=1;package_id=$summary.package_id;counts=$summary.counts;payload_encrypted=$true;production_passwords_included=$false;secrets_included=$false}
  [IO.File]::WriteAllText((Join-Path $stage 'manifest.json'),($manifest|ConvertTo-Json -Depth 8))
  $sumLines=Get-ChildItem -LiteralPath $stage -File|Sort-Object Name|ForEach-Object{(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant()+'  '+$_.Name}
  [IO.File]::WriteAllLines((Join-Path $stage 'SHA256SUMS.txt'),$sumLines,[Text.UTF8Encoding]::new($false))
  if(Test-Path -LiteralPath $tempZip){Remove-Item -LiteralPath $tempZip -Force}
  Add-Type -AssemblyName System.IO.Compression
  $fs=[IO.File]::Open($tempZip,[IO.FileMode]::CreateNew);$archive=[IO.Compression.ZipArchive]::new($fs,[IO.Compression.ZipArchiveMode]::Create)
  try{Get-ChildItem -LiteralPath $stage -File|ForEach-Object{$entry=$archive.CreateEntry($_.Name,[IO.Compression.CompressionLevel]::Optimal);$input=[IO.File]::OpenRead($_.FullName);$outputStream=$entry.Open();try{$input.CopyTo($outputStream)}finally{$outputStream.Dispose();$input.Dispose()}}}finally{$archive.Dispose();$fs.Dispose()}
  Add-Type -AssemblyName System.IO.Compression.FileSystem;$zip=[IO.Compression.ZipFile]::OpenRead($tempZip)
  try{$rd=[IO.StreamReader]::new($zip.GetEntry('SHA256SUMS.txt').Open());$lines=$rd.ReadToEnd()-split "`r?`n";$rd.Dispose();$index=@{};foreach($entry in $zip.Entries){$index[$entry.FullName]=$entry};$pass=0;foreach($line in $lines){if($line -match '^([a-f0-9]{64})  (.+)$'){$hash=$Matches[1].ToUpperInvariant();$name=$Matches[2];if(!$index.ContainsKey($name)){throw "Archive file absent: $name"};$s=$index[$name].Open();$sha=[Security.Cryptography.SHA256]::Create();try{$actual=([BitConverter]::ToString($sha.ComputeHash($s))).Replace('-','')}finally{$s.Dispose();$sha.Dispose()};if($hash -ne $actual){throw "Archive integrity mismatch: $name"};$pass++}};if($pass -ne 10){throw "Expected 10 manifest entries; verified $pass."};if($index.ContainsKey('.private-payload.json')){throw 'Plaintext payload is forbidden in package.'}}finally{$zip.Dispose()}
  Move-Item -LiteralPath $tempZip -Destination $Output -Force
  $f=Get-Item -LiteralPath $Output;$hash=(Get-FileHash -LiteralPath $Output -Algorithm SHA256).Hash
  Write-Output (ConvertTo-Json -Compress ([ordered]@{package=(Resolve-Path $Output).Path;bytes=$f.Length;sha256=$hash;counts=$summary.counts;encrypted=$true;manifest_files_verified=10;key_file=$KeyFile}))
}finally{
  Remove-Item Env:BCT_MIGRATION_PAYLOAD_OUT,Env:BCT_MIGRATION_KEY -ErrorAction SilentlyContinue
  if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}
  if(Test-Path -LiteralPath $tempZip){Remove-Item -LiteralPath $tempZip -Force}
}
