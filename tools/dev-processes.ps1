function Get-ProcessIdentity($process) {
    if (!$process) { return $null }
    try { $started = $process.StartTime } catch { return $null }
    if ($started -isnot [DateTime]) { return $null }
    @{ id=$process.Id; started=$started.ToUniversalTime().Ticks.ToString() }
}
function Test-OwnedProcess($identity) {
    if (!$identity -or !$identity.id -or !$identity.started) { return $false }
    $process = Get-Process -Id $identity.id -ErrorAction SilentlyContinue
    $actual = Get-ProcessIdentity $process
    return $null -ne $actual -and $actual.started -eq $identity.started
}
function Stop-OwnedTree($identity) {
    if (!(Test-OwnedProcess $identity)) { return }
    $children = @(Get-CimInstance Win32_Process -Filter "ParentProcessId = $($identity.id)" -ErrorAction SilentlyContinue)
    foreach ($child in $children) {
        $process = Get-Process -Id $child.ProcessId -ErrorAction SilentlyContinue
        $actual = Get-ProcessIdentity $process
        if ($actual -and [long]$actual.started -ge [long]$identity.started) { Stop-OwnedTree $actual }
    }
    if (Test-OwnedProcess $identity) { Stop-Process -Id $identity.id -Force -ErrorAction SilentlyContinue }
}
