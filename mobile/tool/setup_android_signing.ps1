param(
    [string]$KeystorePath = (Join-Path $env:LOCALAPPDATA 'BACATEPAT\signing\bacatepat-release.p12')
)

$ErrorActionPreference = 'Stop'
$androidRoot = Join-Path (Split-Path $PSScriptRoot -Parent) 'android'
$propertiesPath = Join-Path $androidRoot 'key.properties'
$keytool = (Get-Command keytool -ErrorAction Stop).Source
$alias = 'bacatepat'

if (Test-Path -LiteralPath $propertiesPath) {
    throw 'android/key.properties sudah ada. Periksa konfigurasi yang ada; skrip ini tidak menimpanya.'
}

$KeystorePath = [IO.Path]::GetFullPath($KeystorePath)
if (-not (Test-Path -LiteralPath $KeystorePath -PathType Leaf)) {
    $parent = Split-Path $KeystorePath -Parent
    [IO.Directory]::CreateDirectory($parent) | Out-Null
    Write-Host 'Membuat keystore baru. keytool akan meminta kata sandi dan data sertifikat secara interaktif.'
    & $keytool -genkeypair -v -keystore $KeystorePath -storetype PKCS12 -keyalg RSA -keysize 3072 -validity 10000 -alias $alias
    if ($LASTEXITCODE -ne 0) { throw 'Pembuatan keystore gagal. Periksa berkas yang mungkin telah dibuat sebelum mengulangi.' }
} else {
    $alias = Read-Host 'Alias private key pada keystore yang sudah ada'
    if ([string]::IsNullOrWhiteSpace($alias)) { throw 'Alias tidak boleh kosong.' }
}

$securePassword = Read-Host 'Masukkan ulang kata sandi keystore untuk konfigurasi Gradle' -AsSecureString
$bstr = [IntPtr]::Zero
$plainPassword = $null
try {
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
    $plainPassword = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
    if ([string]::IsNullOrEmpty($plainPassword)) { throw 'Kata sandi tidak boleh kosong.' }

    $env:BACATEPAT_SIGNING_VERIFY_PASSWORD = $plainPassword
    try {
        $keyDetails = & $keytool -list -v -keystore $KeystorePath -storepass:env BACATEPAT_SIGNING_VERIFY_PASSWORD -alias $alias 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0 -or $keyDetails -notmatch 'PrivateKeyEntry') {
            throw 'Keystore, kata sandi, atau alias tidak valid; key.properties tidak dibuat.'
        }
    } finally {
        Remove-Item Env:BACATEPAT_SIGNING_VERIFY_PASSWORD -ErrorAction SilentlyContinue
    }

    function Escape-Property([string]$value) {
        $out = [Text.StringBuilder]::new()
        foreach ($char in $value.ToCharArray()) {
            $code = [int]$char
            if ($char -eq '\') { [void]$out.Append('\\') }
            elseif ($char -eq ' ') { [void]$out.Append('\ ') }
            elseif ($char -eq "`n") { [void]$out.Append('\n') }
            elseif ($char -eq "`r") { [void]$out.Append('\r') }
            elseif ($char -eq "`t") { [void]$out.Append('\t') }
            elseif ($char -in @('=', ':', '#', '!')) { [void]$out.Append('\' + $char) }
            elseif ($code -lt 32 -or $code -gt 126) { [void]$out.Append(('\u{0:X4}' -f $code)) }
            else { [void]$out.Append($char) }
        }
        return $out.ToString()
    }

    $stream = [IO.File]::Open($propertiesPath, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
    try {
        $writer = [IO.StreamWriter]::new($stream, [Text.UTF8Encoding]::new($false))
        try {
            $writer.WriteLine('storeFile=' + (Escape-Property ($KeystorePath.Replace('\', '/'))))
            $writer.WriteLine('storePassword=' + (Escape-Property $plainPassword))
            $writer.WriteLine('keyAlias=' + (Escape-Property $alias))
            $writer.WriteLine('keyPassword=' + (Escape-Property $plainPassword))
        } finally { $writer.Dispose() }
    } finally { $stream.Dispose() }
    Write-Host 'Keystore tervalidasi dan android/key.properties dibuat (diabaikan Git). Cadangkan keystore dan kata sandinya secara terpisah dan aman.'
} finally {
    if ($bstr -ne [IntPtr]::Zero) { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
    $plainPassword = $null
    $securePassword = $null
}
