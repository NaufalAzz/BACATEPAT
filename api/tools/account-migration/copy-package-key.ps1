param([string]$KeyFile=(Join-Path $PSScriptRoot '..\..\..\deployment\private\bacatepat-account-migration-20261217.key.dpapi'))
$ErrorActionPreference='Stop'
$KeyFile=[IO.Path]::GetFullPath($KeyFile)
if(!(Test-Path -LiteralPath $KeyFile)){throw 'Protected package key is not present on this machine/user.'}
$secure=ConvertTo-SecureString -String ([IO.File]::ReadAllText($KeyFile).Trim())
$bstr=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
try{$key=[Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr);Set-Clipboard -Value $key}
finally{$key=$null;[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr);$secure.Dispose()}
Write-Output 'Kunci paket disalin ke clipboard tanpa ditampilkan. Tempelkan hanya ke prompt tersembunyi installer cPanel; kosongkan clipboard setelahnya.'
