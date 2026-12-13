$ErrorActionPreference='Stop'
. "$PSScriptRoot/dev-processes.ps1"
. "$PSScriptRoot/dev-android.ps1"
$script:passed=0
function Assert($condition, $name) { if(!$condition){throw "FAIL: $name"}; $script:passed++; Write-Output "PASS: $name" }
function Reject($block, $pattern, $name) {
    $errorText=''
    try { & $block | Out-Null } catch { $errorText=$_.Exception.Message }
    Assert ($errorText -match $pattern) $name
}
Assert ($null -eq (Get-ProcessIdentity $null)) 'null process'
Assert ($null -eq (Get-ProcessIdentity ([pscustomobject]@{Id=1;StartTime=$null}))) 'inaccessible StartTime'
Assert (!(Test-OwnedProcess $null)) 'null saved identity'
Assert (!(Test-OwnedProcess @{id=$PID;started='0'})) 'reused PID not owned'
$own=Get-ProcessIdentity (Get-Process -Id $PID)
Assert (Test-OwnedProcess $own) 'current process identity'
$devices=@(ConvertFrom-AdbDevices "List of devices attached`nRRGYA005T1Y device product:a model:SM_A366B`nemulator-5554 device model:sdk`nother unauthorized")
Assert ($devices.Count -eq 2) 'physical device parser excludes emulator'
Assert ((Select-AndroidDevice $devices '') -eq 'RRGYA005T1Y') 'single authorized phone selected'
Reject { Select-AndroidDevice @() '' } 'belum terhubung' 'missing phone error'
Reject { Select-AndroidDevice $devices 'other' } 'belum diizinkan' 'USB authorization error'
Reject { Select-AndroidDevice @(ConvertFrom-AdbDevices 'phone offline') '' } 'offline' 'offline phone error'
Reject { Select-AndroidDevice @(ConvertFrom-AdbDevices "a device`nb device") '' } 'DeviceId' 'multiple phones require explicit selection'
Assert ((Select-AndroidDevice @(ConvertFrom-AdbDevices "a device`nb device") 'b') -eq 'b') 'explicit phone selection'
Assert ((Get-AndroidTransport '192.168.44.18:37123') -eq 'Wi-Fi') 'wireless ADB transport recognized'
Assert ((Get-AndroidTransport 'RRGYA005T1Y') -eq 'USB') 'USB ADB transport recognized'
Assert ((Select-AndroidDevice @(ConvertFrom-AdbDevices '192.168.44.18:37123 device model:phone') '') -eq '192.168.44.18:37123') 'single wireless phone selected'
Reject { Select-AndroidDevice @(ConvertFrom-AdbDevices "RRGYA005T1Y device`n192.168.44.18:37123 device") '' } 'DeviceId' 'USB and wireless connections require explicit selection'
Assert ((Get-ReverseTarget 'UsbFfs tcp:8000 tcp:8000' 8000) -eq 'tcp:8000') 'matching reverse mapping'
Assert ((Get-ReverseTarget 'UsbFfs tcp:8000 tcp:9999' 8000) -eq 'tcp:9999') 'conflicting reverse mapping detectable'
Assert ($null -eq (Get-ReverseTarget 'UsbFfs tcp:8001 tcp:8001' 8000)) 'unrelated mapping ignored'
$script:adbCalls=@(); $script:listing='UsbFfs tcp:8000 tcp:8000'
function Invoke-Adb([string]$adbPath,[string[]]$arguments) { $script:adbCalls+=($arguments -join ' '); if($arguments -contains '--list'){return $script:listing} }
Remove-OwnedReverse @{owned=$false;adb='mock';device='phone';port=8000}
Assert ($script:adbCalls.Count -eq 0) 'preexisting reverse preserved'
Remove-OwnedReverse @{owned=$true;adb='mock';device='phone';port=8000}
Assert ($script:adbCalls -contains '-s phone reverse --remove tcp:8000') 'only owned reverse removed'
$script:adbCalls=@(); $script:listing='UsbFfs tcp:8000 tcp:9000'
Remove-OwnedReverse @{owned=$true;adb='mock';device='phone';port=8000}
Assert ($script:adbCalls.Count -eq 1) 'changed reverse mapping preserved'
function Get-LanCandidates { $script:lanCandidates }
function Get-NetConnectionProfile { [pscustomobject]@{NetworkCategory=$script:profileCategory} }
$script:lanCandidates=@([pscustomobject]@{IPAddress='192.168.44.5';InterfaceIndex=4;InterfaceAlias='Wi-Fi'})
$script:profileCategory='Private'
Assert ((Resolve-LanAddress '') -eq '192.168.44.5') 'LAN address discovered from active interface'
Assert ((Resolve-LanAddress '192.168.44.5') -eq '192.168.44.5') 'explicit assigned LAN address accepted'
Reject { Resolve-LanAddress '8.8.8.8' } 'privat' 'unassigned public address rejected'
$script:lanCandidates=@([pscustomobject]@{IPAddress='192.168.44.7';InterfaceIndex=4;InterfaceAlias='Wi-Fi'})
Assert ((Resolve-LanAddress '') -eq '192.168.44.7') 'changed LAN IP rediscovered'
Reject { Resolve-LanAddress '192.168.44.5' } 'terpasang|aktif' 'stale LAN IP rejected'
$script:lanCandidates+=([pscustomobject]@{IPAddress='10.10.1.4';InterfaceIndex=7;InterfaceAlias='Ethernet'})
Reject { Resolve-LanAddress '' } 'ambigu' 'multiple active LAN addresses require selection'
Assert ((Resolve-LanAddress '10.10.1.4') -eq '10.10.1.4') 'explicit LAN address selects one interface'
$script:lanCandidates=@([pscustomobject]@{IPAddress='192.168.44.5';InterfaceIndex=4;InterfaceAlias='Wi-Fi'})
Test-PrivateLanProfile '192.168.44.5'
Assert $true 'private LAN profile accepted'
$script:profileCategory='Public'
Reject { Test-PrivateLanProfile '192.168.44.5' } 'bukan profil Private' 'public LAN profile rejected'
Write-Output "$script:passed startup checks PASS"
